// A new pairing code (lib/sync/sync.dart, newPairingCode): the old code
// stops working, the others are told to ask for the new one, and whoever
// still has the old code learns nothing new. Also without network.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/phone_name.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'helpers_clock.dart';

/// The server's job, in memory, with the write token of every slot (as
/// sync/edge.ts). [down]: no network.
class FakeServer {
  final store = <String, Map<String, String>>{};
  final tokens = <String, String>{};
  bool down = false;
  late final client = MockClient((r) async {
    if (down) throw http.ClientException('offline');
    final p = r.url.pathSegments; // v1, household, [device]
    if (r.method == 'GET' && p.length == 2) {
      final except = r.url.queryParameters['except'];
      return http.Response(
          jsonEncode({
            'devices': {
              for (final e in (store[p[1]] ?? {}).entries)
                if (e.key != except) e.key: e.value
            }
          }),
          200);
    }
    final token = r.headers['X-Write-Token'] ?? r.headers['x-write-token'];
    if (p.length != 3) return http.Response('', 404);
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
  });
}

/// One phone: its own settings and its own storage.
class Phone {
  final async = InMemorySharedPreferencesAsync.empty();
  final Map<String, Object> legacy = {
    'settings_v1':
        jsonEncode(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson())
  };

  void use() {
    SharedPreferencesAsyncPlatform.instance = async;
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues(legacy);
    resetSyncThrottle();
  }
}

String _day(int back) {
  final t = roofToday();
  final d = DateTime(t.year, t.month, t.day - back);
  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

void main() {
  const url = 'https://sync.example.dev';

  test('the move note: no runs, and it survives a restart of the household',
      () async {
    final note = Household.moveNote(DateTime.utc(2027, 6, 1));
    expect(note['moved'], isTrue);
    expect(note['entries'], isEmpty);
    expect(note['kwh'], isEmpty);
    expect(note.keys, isNot(contains('starts')));
    Phone().use();
    final h = Household.create();
    await h.withSync(DateTime.utc(2027, 6, 1), 2, moved: true).save();
    expect((await Household.load())!.moved, isTrue);
    await h.save();
    expect((await Household.load())!.moved, isFalse);
  });

  test(
      'a new code: the old one stops working, the others are told, and '
      'they move over with the new code', () async {
    final server = FakeServer();
    final a = Phone(), b = Phone(), leak = Phone();

    // A and B share a household; both have a run.
    a.use();
    final old = Household.create();
    await old.save();
    await SunLog(['${_day(2)}|wasmachine', '${_day(0)}|wasmachine']).save();
    await syncHousehold(client: server.client, url: url);
    b.use();
    await Household.join(old.pairingCode)!.save();
    await SunLog(['${_day(1)}|vaatwasser']).save();
    expect((await syncHousehold(client: server.client, url: url))!.others, 1);
    a.use();
    expect((await syncHousehold(client: server.client, url: url))!.added, 1);
    // Someone else also got the old code (an old phone, a wrong chat).
    leak.use();
    await Household.join(old.pairingCode)!.save();
    await syncHousehold(client: server.client, url: url);
    expect(server.store[old.id], hasLength(3));

    // A makes a new code.
    a.use();
    final fresh = (await newPairingCode(client: server.client, url: url))!;
    expect(fresh.id, isNot(old.id));
    expect(fresh.key, isNot(old.key));
    expect(fresh.deviceId, isNot(old.deviceId));
    expect(fresh.pairingCode, isNot(old.pairingCode));
    expect((await Household.load())!.id, fresh.id);
    expect(await Household.pendingLeaves(), isEmpty, reason: 'note is out');
    // A keeps its own run. Update 2 (u2house, D79): B's copy goes: A never
    // reads the old household again, so a run B takes back after joining
    // the new code stayed here; B publishes its runs there anew.
    expect((await SunLog.load()).entries, contains('${_day(0)}|wasmachine'));
    expect((await SunLog.load()).entries,
        isNot(contains('${_day(1)}|vaatwasser')));
    // In A's old slot: only the note, readable with the old key.
    final note =
        await open(old, old.deviceId, server.store[old.id]![old.deviceId]!);
    expect(note!['moved'], isTrue);
    expect(note['entries'], isEmpty);
    expect(jsonEncode(note), isNot(contains(fresh.id)));
    await syncHousehold(client: server.client, url: url);
    expect(server.store[fresh.id], hasLength(1));

    // B sees the note: ask for the new code. A no longer counts as a
    // housemate, but A's runs up to the day of the note stay on B.
    // Update 2 (u2house, audit 100 dim. 77): including that day (they
    // were published before the note; update 1 dropped them, and a washer
    // run of this morning showed as not done).
    b.use();
    final rb = (await syncHousehold(client: server.client, url: url))!;
    expect(rb.ok, isTrue);
    final hb = (await Household.load())!;
    expect(hb.moved, isTrue);
    expect(hb.others, 1, reason: 'the other phone with the old code');
    expect((await SunLog.load()).entries, contains('${_day(2)}|wasmachine'));
    expect((await SunLog.load()).entries, contains('${_day(0)}|wasmachine'));

    // Whoever has only the old code: the note, and nothing of A's new
    // household (the new blocks do not open with the old key).
    leak.use();
    await syncHousehold(client: server.client, url: url);
    expect((await Household.load())!.moved, isTrue);
    final newBlock = server.store[fresh.id]!.values.single;
    expect(await open(old, fresh.deviceId, newBlock), isNull);

    // B enters the new code: its old block goes, it is with A again.
    b.use();
    await leaveHousehold(client: server.client, url: url);
    await joinHousehold(fresh.pairingCode);
    final rb2 = (await syncHousehold(client: server.client, url: url))!;
    expect(rb2.others, 1);
    expect((await Household.load())!.moved, isFalse);
    expect(server.store[old.id], hasLength(2), reason: 'the note and leak');
    expect(server.store[old.id]!.keys, isNot(contains(hb.deviceId)));
    a.use();
    expect((await syncHousehold(client: server.client, url: url))!.others, 1);
    // Update 2 (u2house, D79): B's runs are back on A through the new
    // household, and A's on B.
    expect((await SunLog.load()).entries, contains('${_day(1)}|vaatwasser'));
    b.use();
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: url, force: true);
    expect((await SunLog.load()).entries,
        containsAll(['${_day(2)}|wasmachine', '${_day(0)}|wasmachine']));
  });

  test('P031-0: the others hear once on Today who made the new code',
      () async {
    final server = FakeServer();
    final a = Phone(), b = Phone();
    a.use();
    final old = Household.create();
    await old.save();
    await PhoneNames.setOwn('Anna');
    await syncHousehold(client: server.client, url: url);
    b.use();
    await Household.join(old.pairingCode)!.save();
    await syncHousehold(client: server.client, url: url);
    expect(await MovedNotice.due(), isNull);
    a.use();
    final fresh = (await newPairingCode(client: server.client, url: url))!;
    b.use();
    await syncHousehold(client: server.client, url: url, force: true);
    expect((await Household.load())!.moved, isTrue);
    expect(await MovedNotice.due(), 'Anna');
    // A second sync (the name is no longer in the list): still Anna.
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: url, force: true);
    expect(await MovedNotice.due(), 'Anna');
    await MovedNotice.close();
    expect(await MovedNotice.due(), isNull);
    expect(await MovedNotice.by(), 'Anna');
    // B enters the new code: the notice is gone, a later move is said again.
    await leaveHousehold(client: server.client, url: url);
    await joinHousehold(fresh.pairingCode);
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: url, force: true);
    expect(await MovedNotice.by(), isNull);
  });

  testWidgets('P031-0: the card names the phone and leads to the code',
      (t) async {
    useLanguage(AppLanguage.nl);
    var closed = 0;
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: Scaffold(
            body: HouseholdMovedCard(by: 'Anna', onClose: () => closed++))));
    expect(find.text(S.huisNieuweCodeKaart(PhoneNames.display('Anna'))), findsOneWidget);
    expect(S.huisNieuweCodeKaart('Anna'), contains('Anna'));
    expect(S.huisNieuweCodeKaart(''), isNot(contains('Anna')));
    await t.tap(find.byKey(const ValueKey('huis_nieuwe_code_niet')));
    await t.pump();
    expect(closed, 1);
  });

  test('without network: the new code is there at once, the note follows',
      () async {
    final server = FakeServer();
    final a = Phone();
    a.use();
    final old = Household.create();
    await old.save();
    await syncHousehold(client: server.client, url: url);
    server.down = true;
    final fresh = (await newPairingCode(client: server.client, url: url))!;
    expect((await Household.load())!.id, fresh.id);
    final pending = await Household.pendingLeaves();
    expect(pending, hasLength(1));
    expect(pending.single.id, old.id);
    expect(pending.single.note, isNotNull);
    // The old key is not kept for it: only the encrypted note.
    final raw = await SharedPreferencesAsync().getString('household_leave_v1');
    expect(raw, isNot(contains(base64.encode(old.key))));
    // The block of the old slot is still the old one.
    expect(await open(old, old.deviceId, server.store[old.id]![old.deviceId]!),
        isNot(containsPair('moved', true)));

    server.down = false;
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: url);
    expect(await Household.pendingLeaves(), isEmpty);
    final note =
        await open(old, old.deviceId, server.store[old.id]![old.deviceId]!);
    expect(note!['moved'], isTrue);
    expect(server.store[fresh.id], hasLength(1));
  });

  test('a note that cannot be placed any more is dropped, not retried',
      () async {
    final server = FakeServer();
    Phone().use();
    final old = Household.create();
    await old.save();
    await syncHousehold(client: server.client, url: url);
    server.down = true;
    await newPairingCode(client: server.client, url: url);
    // Meanwhile the slot was removed and taken with another token.
    server.down = false;
    server.tokens['${old.id}/${old.deviceId}'] = 'f' * 64;
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: url);
    expect(await Household.pendingLeaves(), isEmpty);
  });

  // R11B (review 11, #2): entering a new code without leaving first
  // removes the own old block (with the shared settings) at the next sync.
  test('joining a new code removes the own old slot, with the old token',
      () async {
    final server = FakeServer();
    final a = Phone(), b = Phone();
    a.use();
    final old = Household.create();
    await old.save();
    await syncHousehold(client: server.client, url: url);
    b.use();
    final hb = Household.join(old.pairingCode)!;
    await hb.save();
    await syncHousehold(client: server.client, url: url);
    expect(server.store[old.id]!.keys, contains(hb.deviceId));
    final oldToken = server.tokens['${old.id}/${hb.deviceId}'];
    expect(oldToken, isNotNull);

    a.use();
    final fresh = (await newPairingCode(client: server.client, url: url))!;

    b.use();
    final deletes = <String>[];
    final watched = MockClient((r) async {
      if (r.method == 'DELETE') {
        deletes.add('${r.url.path}|${r.headers['X-Write-Token']}');
      }
      final copy = http.Request(r.method, r.url)
        ..headers.addAll(r.headers)
        ..bodyBytes = r.bodyBytes;
      return http.Response.fromStream(await server.client.send(copy));
    });
    await joinHousehold(fresh.pairingCode, url: url);
    final pending = await Household.pendingLeaves();
    expect(pending.single.id, old.id);
    expect(pending.single.device, hb.deviceId);
    expect(pending.single.note, isNull);
    resetSyncThrottle();
    await syncHousehold(client: watched, url: url);
    expect(deletes, ['/v1/${old.id}/${hb.deviceId}|$oldToken']);
    expect(server.store[old.id]!.keys, isNot(contains(hb.deviceId)));
    expect(await Household.pendingLeaves(), isEmpty);
    expect((await Household.load())!.id, fresh.id);
  });

  test('no household: nothing to renew', () async {
    Phone().use();
    expect(await newPairingCode(client: FakeServer().client, url: url), isNull);
  });

  Widget app() => MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: const HouseholdScreen(),
      );

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('screen: a new code after one question', (t) async {
    Phone().use();
    final old = Household.create();
    await t.runAsync(old.save);
    await t.pumpWidget(app());
    await settle(t);
    // R3-F (review 6, §13.4): the name field stands above the code now.
    await t.scrollUntilVisible(find.text(old.pairingCode), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(old.pairingCode), findsOneWidget);
    await t.scrollUntilVisible(find.text(S.huisNieuweCode), 200,
        // R3-F: the name field is a scrollable too.
        scrollable: find.byType(Scrollable).first);
    // Lux round: the code block is one item of the list now (it grows as
    // a whole), so built is not yet on screen: bring the button in view.
    await t.ensureVisible(find.text(S.huisNieuweCode));
    await t.pump();
    await t.tap(find.text(S.huisNieuweCode));
    await settle(t);
    expect(find.text(S.huisNieuweCodeVraag), findsOneWidget);
    // Cancel: nothing changes.
    await t.tap(find.text('Annuleren'));
    await settle(t);
    expect((await t.runAsync(Household.load))!.id, old.id);
    await t.tap(find.text(S.huisNieuweCode));
    await settle(t);
    await t.tap(find.text(S.huisNieuweCodeKnop));
    await settle(t);
    final h = (await t.runAsync(Household.load))!;
    expect(h.id, isNot(old.id));
    expect(find.text(S.huisNieuweCodeGemaakt), findsOneWidget);
    await t.scrollUntilVisible(find.text(h.pairingCode), -200,
        // R3-F: the name field is a scrollable too.
        scrollable: find.byType(Scrollable).first);
    expect(find.text(h.pairingCode), findsOneWidget);
    expect(find.text(old.pairingCode), findsNothing);
  });

  testWidgets('screen: after a housemate made a new code, ask and enter it',
      (t) async {
    Phone().use();
    final old = Household.create();
    await t.runAsync(
        () => old.withSync(DateTime.utc(2027, 6, 1), 1, moved: true).save());
    final fresh = Household.create();
    await t.pumpWidget(app());
    await settle(t);
    expect(find.text(S.huisVerhuisd), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.text(S.huisNieuweCode), findsNothing,
        reason: 'not a second new household');
    await t.enterText(find.byType(TextField), fresh.pairingCode);
    await t.tap(find.text(S.huisKoppelen));
    await settle(t);
    final h = (await t.runAsync(Household.load))!;
    expect(h.id, fresh.id);
    expect(h.moved, isFalse);
    expect(find.text(S.huisVerhuisd), findsNothing);
  });

  // impl3-15: a code of another household, with no network: the shared
  // settings and names of the old household are gone at once.
  test('joining another household forgets the old settings and names',
      () async {
    Phone().use();
    await Household.create().save();
    await SharedSettingsStore.save({
      '0123': {'x': 1}
    });
    await PhoneNames.saveOthers({'d1': 'Piet'});
    final other = Household.create();
    expect(await joinHousehold(other.pairingCode, url: ''), isNotNull);
    expect(await SharedSettingsStore.load(), isEmpty);
    expect(await PhoneNames.others(), isEmpty);
  });
}
