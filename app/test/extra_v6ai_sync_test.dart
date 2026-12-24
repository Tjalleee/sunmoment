// Group AI, round 6 (23 December 2026): household sync, backup and
// restore. Two phones on one in-memory server, lost and refused writes, a
// Wi-Fi login page in the server's place, a phone whose own crypto fails,
// and what a phone leaves behind when it leaves a household.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v6ai_sync_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/auto_backup.dart' show backupDayText;
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/crypto.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/invite.dart';
import 'package:sunmoment/sync/phone_name.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart'
    show newCodeNoteWaiting, pollForHousemate, syncProblemText;
import 'package:sunmoment/ui/invite_card.dart' show busyServerText;

const url = 'https://sync.example.dev';

/// The server's job, in memory (as sync/edge.ts): one block per slot,
/// the slot's token, 204 on a write.
class FakeServer {
  final store = <String, Map<String, String>>{};
  final tokens = <String, String>{};
  final seen = <String>[];
  late final client = MockClient(handle);

  Future<http.Response> handle(http.Request r) async {
    seen.add('${r.method} ${r.url.path}');
    final p = r.url.pathSegments;
    if (r.method == 'GET' && p.length == 2) {
      final except = r.url.queryParameters['except'];
      return http.Response(
          jsonEncode({
            'devices': {
              for (final e in (store[p[1]] ?? const {}).entries)
                if (e.key != except) e.key: e.value
            }
          }),
          200,
          headers: {'content-type': 'application/json'});
    }
    if (p.length != 3) return http.Response('', 404);
    final token = r.headers['X-Write-Token'] ?? r.headers['x-write-token'];
    final slot = '${p[1]}/${p[2]}';
    if (token == null) return http.Response('', 401);
    if (tokens[slot] != null && tokens[slot] != token) {
      return http.Response('', 403);
    }
    if (r.method == 'PUT') {
      tokens[slot] = token;
      (store[p[1]] ??= {})[p[2]] = r.body;
      return http.Response('', 204);
    }
    if (r.method == 'DELETE') {
      store[p[1]]?.remove(p[2]);
      tokens.remove(slot);
      return http.Response('', 204);
    }
    return http.Response('', 405);
  }
}

/// A Wi-Fi login page: every request gets its web page, with 200.
http.Response _loginPage() => http.Response('<html>Log in to the Wi-Fi</html>',
    200, headers: {'content-type': 'text/html; charset=utf-8'});

/// Reads go to [server], writes (PUT, DELETE) to a login page.
MockClient _writesToLoginPage(FakeServer server) => MockClient((r) async =>
    r.method == 'GET' ? server.handle(r) : _loginPage());

/// Storage that counts the writes per key and can fail a read of [failKey].
base class CountingPrefs extends InMemorySharedPreferencesAsync {
  CountingPrefs() : super.empty();
  final writes = <String, int>{};
  String? failKey;

  @override
  Future<bool> setString(
      String key, String value, SharedPreferencesOptions options) {
    writes[key] = (writes[key] ?? 0) + 1;
    return super.setString(key, value, options);
  }

  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) {
    if (key == failKey) throw PlatformException(code: 'io');
    return super.getBool(key, options);
  }
}

/// One phone: its own settings and its own storage.
class Phone {
  final CountingPrefs async = CountingPrefs();
  final Map<String, Object> legacy;
  Phone()
      : legacy = {
          'settings_v1': jsonEncode(
              Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson())
        };

  void use() {
    SharedPreferencesAsyncPlatform.instance = async;
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues(legacy);
  }
}

DateTime _today() {
  final n = placeNow();
  return DateTime(n.year, n.month, n.day);
}

Future<SyncResult?> _sync(http.Client c, {bool force = false}) {
  resetSyncThrottle();
  return syncHousehold(client: c, url: url, force: force);
}

/// The crypto of the app, but opening a block fails as iOS can fail it
/// (a PlatformException: not "this block is not valid").
class _FailingOpen extends DartSyncCrypto {
  const _FailingOpen();
  @override
  Future<Uint8List?> open(
          {required List<int> key,
          required List<int> sealed,
          required List<int> aad}) =>
      throw PlatformException(code: 'crypto');
}

void main() {
  setUp(() {
    resetSyncThrottle();
    useLanguage(AppLanguage.nl);
    SyncCrypto.debugOverride = null;
  });

  group('AI1: a Wi-Fi login page that takes the PUT', () {
    test('is no write: the block goes out at the next sync', () async {
      final server = FakeServer();
      final a = Phone()..use();
      final h = await startHousehold();
      await SunLog([]).logDone(_today(), 'wasmachine');
      final r = await _sync(_writesToLoginPage(server));
      expect(r!.status, SyncStatus.unreachable);
      expect(r.offline, isTrue, reason: 'no connection, not the server');
      expect(r.fetched, isTrue, reason: 'the housemates were read');
      expect(server.store[h.id], isNull);
      // Logged in to the Wi-Fi, a minute later. Before, the login page's
      // 200 counted as written: no PUT for 20 hours.
      a.use();
      final ok = await _sync(server.client);
      expect(ok!.ok, isTrue);
      expect(server.store[h.id]?.keys, [h.deviceId],
          reason: 'the housemates now see this phone\'s run');
    });
  });

  group('AI2/AI3: leaving and a new code behind a login page', () {
    test('leaving stays queued until the server really removed the block',
        () async {
      final server = FakeServer();
      Phone().use();
      final h = await startHousehold();
      await _sync(server.client);
      expect(server.store[h.id], contains(h.deviceId));
      final confirmed =
          await leaveHousehold(client: _writesToLoginPage(server), url: url);
      expect(confirmed, isFalse, reason: 'the login page removed nothing');
      expect(await Household.pendingLeaves(), hasLength(1));
      expect(server.store[h.id], contains(h.deviceId));
      // Back on a real connection: the next sync removes it.
      await _sync(server.client);
      expect(server.store[h.id], isEmpty);
      expect(await Household.pendingLeaves(), isEmpty);
    });

    test('the note of a new code stays queued until it is on the server',
        () async {
      final server = FakeServer();
      Phone().use();
      final h = await startHousehold();
      await _sync(server.client);
      final before = server.store[h.id]![h.deviceId];
      await newPairingCode(client: _writesToLoginPage(server), url: url);
      expect(await Household.pendingLeaves(), hasLength(1));
      // AI19: the screen says the others hear it once connected.
      expect(await newCodeNoteWaiting(), isTrue);
      expect(server.store[h.id]![h.deviceId], before,
          reason: 'still the old block: the housemates were not told');
      await _sync(server.client);
      expect(await Household.pendingLeaves(), isEmpty);
      expect(await newCodeNoteWaiting(), isFalse);
      final note = await open(h, h.deviceId, server.store[h.id]![h.deviceId]!);
      expect(note?['moved'], isTrue);
    });
  });

  group('AI4: an invite behind a login page', () {
    test('is not opened as if it were on the server', () async {
      final host = await InviteHost.create(
          url: url, client: MockClient((_) async => _loginPage()));
      expect(host, isNull);
    });
  });

  group('AI5/AI6: the status says what went wrong', () {
    test('no connection at all: offline, nothing fetched', () async {
      Phone().use();
      await startHousehold();
      final r = await _sync(
          MockClient((_) async => throw http.ClientException('no network')));
      expect(r!.status, SyncStatus.unreachable);
      expect(r.offline, isTrue);
      expect(r.fetched, isFalse);
      expect(syncProblemText(r), S.aiSyncGeenVerbinding);
    });

    test('the housemates came in, this phone\'s block did not go out',
        () async {
      final server = FakeServer();
      final a = Phone()..use();
      final ha = await startHousehold();
      Phone().use();
      await joinHousehold(ha.pairingCode);
      await SunLog([]).logDone(_today(), 'vaatwasser');
      await _sync(server.client);
      a.use();
      final r = await _sync(MockClient((req) async => req.method == 'GET'
          ? server.handle(req)
          : http.Response('', 503)));
      expect(r!.status, SyncStatus.unreachable);
      expect(r.added, 1, reason: 'the dishwasher of the housemate is in');
      expect(r.fetched, isTrue);
      expect(r.offline, isFalse);
      expect(syncProblemText(r), S.aiSyncHalf);
      expect((await SunLog.load()).isLogged(_today(), 'vaatwasser'), isTrue);
    });

    test('a server that answers wrongly before anything came in', () {
      expect(syncProblemText(const SyncResult(SyncStatus.unreachable)),
          S.huisNietBijgewerkt);
      // A refused token is refused again next time: no promise there.
      expect(
          syncProblemText(
              const SyncResult(SyncStatus.refused, fetched: true)),
          S.huisNietBijgewerkt);
    });

    test('the three texts exist in every language, each its own', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final texts = {
          S.aiNieuweCodeLater,
          S.aiSyncGeenVerbinding,
          S.aiSyncHalf,
          S.aiWachttijdVoorbij,
          S.huisNietBijgewerkt
        };
        expect(texts, hasLength(5), reason: l.name);
        expect(texts.every((t) => t.trim().length > 10), isTrue,
            reason: l.name);
      }
      useLanguage(AppLanguage.nl);
    });
  });

  group('AI18: housemates read, own block refused', () {
    test('the phone counts its housemate (no "Nog niet gekoppeld")',
        () async {
      final server = FakeServer();
      final a = Phone()..use();
      final ha = await startHousehold();
      await _sync(server.client);
      Phone().use();
      await joinHousehold(ha.pairingCode);
      // The server's brake on new slots (429) for this phone's first block.
      final r = await _sync(MockClient((req) async => req.method == 'GET'
          ? server.handle(req)
          : http.Response('', 429, headers: {'retry-after': '600'})));
      expect(r!.status, SyncStatus.busy);
      expect(r.others, 1);
      final hb = (await Household.load())!;
      expect(hb.others, 1);
      expect(hb.lastSyncUtc, isNull, reason: 'not synced: no time');
      a.use();
      expect((await Household.load())!.others, 0);
    });
  });

  group('AI7: the server\'s wait is over', () {
    test('no "over 1 minuut" once the time it named has passed', () {
      final now = DateTime.utc(2026, 12, 23, 12);
      withClock(Clock.fixed(now), () {
        expect(busyServerText(now.add(const Duration(minutes: 5))),
            S.hTeVaakOver(5));
        expect(busyServerText(now.subtract(const Duration(minutes: 1))),
            S.aiWachttijdVoorbij);
        expect(busyServerText(now), S.aiWachttijdVoorbij);
      });
    });
  });

  group('AI8: a step on this phone that fails', () {
    test('does not hold a tap back as a failing server would', () async {
      final server = FakeServer();
      final a = Phone()..use();
      final ha = await startHousehold();
      Phone().use();
      await joinHousehold(ha.pairingCode);
      await _sync(server.client);
      a.use();
      SyncCrypto.debugOverride = const _FailingOpen();
      final t0 = DateTime.utc(2026, 12, 23, 10);
      resetSyncThrottle();
      for (var i = 0; i < 3; i++) {
        final r = await withClock(
            Clock.fixed(t0.add(Duration(seconds: i))),
            () => syncHousehold(client: server.client, url: url, force: true));
        expect(r!.status, SyncStatus.unreachable);
      }
      SyncCrypto.debugOverride = null;
      final calls = server.seen.length;
      // A tap ("Aangezet") ten seconds later still goes out.
      final r = await withClock(
          Clock.fixed(t0.add(const Duration(seconds: 10))),
          () => syncHousehold(client: server.client, url: url, force: true));
      expect(r, isNotNull);
      expect(r!.ok, isTrue);
      expect(server.seen.length, greaterThan(calls));
    });
  });

  group('AI9-AI11: leaving takes the household\'s traces along', () {
    test('a housemate\'s "Al gedaan" of today goes on leaving', () async {
      final server = FakeServer();
      Phone().use();
      await startHousehold();
      await DaySkips.setFromHousemates(_today(), {'wasmachine'});
      expect((await DaySkips.load(_today()))['wasmachine'],
          SkipKind.doneByHousemate);
      await leaveHousehold(client: server.client, url: url);
      expect((await DaySkips.load(_today())).containsKey('wasmachine'),
          isFalse);
    });

    test('an own "Al gedaan" stays', () async {
      final server = FakeServer();
      Phone().use();
      await startHousehold();
      await DaySkips.set(_today(), 'droger', SkipKind.doneOffSun);
      await leaveHousehold(client: server.client, url: url);
      expect((await DaySkips.load(_today()))['droger'], SkipKind.doneOffSun);
    });

    test('a closed "ask for the new code" card does not silence the next',
        () async {
      final server = FakeServer();
      Phone().use();
      await startHousehold();
      await MovedNotice.note('Anna');
      await MovedNotice.close();
      final other = Household.create();
      await joinHousehold(other.pairingCode, url: url);
      expect(await MovedNotice.by(), isNull);
      await MovedNotice.note('Bob');
      expect(await MovedNotice.due(), 'Bob');
      expect(server.seen, isEmpty);
    });

    test('the old household\'s sync memory goes', () async {
      final server = FakeServer();
      Phone().use();
      await startHousehold();
      await _sync(server.client);
      final prefs = SharedPreferencesAsync();
      await prefs.setString(syncMateAtKey, '{"h":"x","at":{}}');
      expect(await prefs.getString('sync_last_put_v1'), isNotNull);
      await leaveHousehold(client: server.client, url: url);
      expect(await prefs.getString(syncMateAtKey), isNull);
      expect(await prefs.getString('sync_last_put_v1'), isNull);
    });
  });

  group('AI12/AI13: a sharing choice that cannot be read', () {
    test('counts as off for this time, settings and measurements',
        () async {
      final p = Phone()..use();
      expect(await SettingsSharePref.on(), isTrue, reason: 'never chosen');
      p.async.failKey = SettingsSharePref.key;
      expect(await SettingsSharePref.on(), isFalse);
      p.async.failKey = MeasureSharePref.key;
      expect(await MeasureSharePref.on(), isFalse);
      p.async.failKey = null;
      expect(await MeasureSharePref.on(), isTrue);
    });
  });

  group('AI14/AI15: no writes when nothing changed', () {
    test('two syncs with the same blocks write the memories once',
        () async {
      final server = FakeServer();
      final a = Phone()..use();
      final ha = await startHousehold();
      Phone().use();
      await joinHousehold(ha.pairingCode);
      await PhoneNames.setOwn('Keuken');
      await _sync(server.client);
      a.use();
      await _sync(server.client);
      final mateAt = a.async.writes[syncMateAtKey] ?? 0;
      final names = a.async.writes[PhoneNames.othersKey] ?? 0;
      expect(mateAt, 1);
      expect(names, 1);
      for (var i = 0; i < 3; i++) {
        await _sync(server.client);
      }
      expect(a.async.writes[syncMateAtKey], mateAt);
      expect(a.async.writes[PhoneNames.othersKey], names);
      expect(await PhoneNames.others(), ['Keuken']);
    });
  });

  group('AI16: the screen checks for a new phone only with a code shown',
      () {
    test('pollForHousemate', () {
      final h = Household.create();
      expect(pollForHousemate(null, showCode: false), isFalse);
      expect(pollForHousemate(h, showCode: false), isTrue,
          reason: 'nobody yet: the code is on screen');
      final linked = h.withSync(DateTime.utc(2026, 12, 23), 1);
      expect(pollForHousemate(linked, showCode: false), isFalse);
      expect(pollForHousemate(linked, showCode: true), isTrue);
      final moved = h.withSync(DateTime.utc(2026, 12, 23), 0, moved: true);
      expect(pollForHousemate(moved, showCode: true), isFalse,
          reason: 'moved: no code shown');
    });
  });

  group('AI17: backup and move-file days with the year', () {
    test('this year without, another year with', () {
      final now = DateTime(2027, 1, 5);
      expect(backupDayText(DateTime(2027, 1, 2), now),
          S.datumKort(DateTime(2027, 1, 2)));
      expect(backupDayText(DateTime(2026, 12, 23), now),
          S.datumMetJaar(DateTime(2026, 12, 23)));
      expect(backupDayText(DateTime(2026, 12, 23), now), contains('2026'));
    });
  });
}
