// Household sync (lib/sync) under stress: leaving while a sync runs,
// joining again, taps during a sync, errors from the server, no network
// while leaving, taking a run back, and logs saved by older versions.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';

/// The server's job, in memory: one block per phone, per household, and
/// the write token of every slot (as sync/edge.ts).
class FakeServer {
  final store = <String, Map<String, String>>{};
  final tokens = <String, String>{};
  final seen = <String>[];
  late final client = MockClient(handle);

  Future<http.Response> handle(http.Request r) async {
    seen.add('${r.method} ${r.url.path}');
    final p = r.url.pathSegments; // v1, household, [device]
    if (r.method == 'GET' && p.length == 2) {
      return http.Response(jsonEncode({'devices': store[p[1]] ?? {}}), 200);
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
  }
}

/// Storage that answers a little later, as on a real phone: other work
/// gets in between a read and a write.
base class SlowPrefs extends InMemorySharedPreferencesAsync {
  SlowPrefs() : super.empty();
  @override
  Future<String?> getString(
      String key, SharedPreferencesOptions options) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    return super.getString(key, options);
  }

  @override
  Future<bool> setString(
      String key, String value, SharedPreferencesOptions options) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    return super.setString(key, value, options);
  }
}

/// One phone: its own settings and its own storage.
class Phone {
  final InMemorySharedPreferencesAsync async;
  final Map<String, Object> legacy;
  Phone(Settings s, {bool slow = false})
      : async = slow ? SlowPrefs() : InMemorySharedPreferencesAsync.empty(),
        legacy = {'settings_v1': jsonEncode(s.toJson())};

  void use() {
    SharedPreferencesAsyncPlatform.instance = async;
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues(legacy);
  }
}

Settings _settings([List<CustomAppliance> custom = const []]) =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..customAppliances.addAll(custom);

const _pump = CustomAppliance(id: 'eigen_1', name: 'Pomp', watt: 600);
const url = 'https://sync.example.dev';

DateTime _today() {
  final n = placeNow();
  return DateTime(n.year, n.month, n.day);
}

String day(int back) {
  final t = _today();
  return SunLog.dayKey(DateTime(t.year, t.month, t.day - back));
}

/// A client that holds [method] requests until [gate] opens.
MockClient gated(FakeServer server, String method, Completer<void> gate) =>
    MockClient((r) async {
      if (r.method == method) await gate.future;
      return server.handle(r);
    });

Future<SyncResult?> sync(FakeServer s) {
  resetSyncThrottle();
  return syncHousehold(client: s.client, url: url);
}

void main() {
  setUp(resetSyncThrottle);

  test('leaving and joining again: own appliances still count once',
      () async {
    final server = FakeServer();
    final a = Phone(_settings([_pump])), b = Phone(_settings());
    a.use();
    final ha = await startHousehold();
    await SunLog([]).logDone(_today().subtract(const Duration(days: 1)),
        'eigen_1');
    await sync(server);
    b.use();
    await joinHousehold(ha.pairingCode);
    expect((await sync(server))!.added, 1);

    a.use();
    await leaveHousehold(client: server.client, url: url);
    await joinHousehold(ha.pairingCode);
    expect((await Household.load())!.deviceId, isNot(ha.deviceId));
    await sync(server);
    final logA = await SunLog.load();
    expect(logA.entries, ['${day(1)}|eigen_1'],
        reason: 'B never hands A its own pump back with another tag');

    b.use();
    await sync(server);
    final logB = await SunLog.load();
    final kwh = logB.entries.fold<double>(
        0,
        (a, e) =>
            a + PlanContext.none.runKwh(e.split('|').last, logB.foreignKwh));
    expect(logB.entries.where((e) => e.contains('eigen_1')), hasLength(1));
    expect(kwh, closeTo(0.6, 1e-9), reason: 'the pump once, not twice');
  });

  test('leaving while a sync runs: the phone stays out', () async {
    final server = FakeServer();
    final gate = Completer<void>();
    final a = Phone(_settings());
    a.use();
    final h = await startHousehold();
    final running = syncHousehold(client: gated(server, 'GET', gate), url: url);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    final leaving = leaveHousehold(client: server.client, url: url);
    gate.complete();
    await running;
    expect(await leaving, isTrue);
    expect(await Household.load(), isNull);
    expect(server.store[h.id], isEmpty, reason: 'no block left behind');
  });

  test('a lower-case prefix still joins the same household', () async {
    final h = await startHousehold();
    final code = h.pairingCode;
    final lower = 'sm1-${code.substring(Household.codePrefix.length)}';
    expect(Household.join(lower)?.id, h.id);
    expect(Household.join('Code: $lower')?.id, h.id);
  });

  test('a tap on "Aangezet" during a sync is never lost', () async {
    final server = FakeServer();
    final a = Phone(_settings(), slow: true);
    a.use();
    final h = await startHousehold();
    // A housemate published a dishwasher run.
    final b = Household.join(h.pairingCode)!;
    server.store[h.id] = {
      b.deviceId: await seal(h, b.deviceId, {
        'v': 1,
        'entries': ['${day(0)}|vaatwasser'],
        'kwh': {},
      })
    };
    final syncing = sync(server);
    final tapping = () async {
      await Future<void>.delayed(const Duration(milliseconds: 12));
      final log = await SunLog.load();
      return log.logDone(_today(), 'wasmachine',
          kwhOf: (id) => PlanContext.none.runKwh(id));
    }();
    final results = await Future.wait([syncing, tapping]);
    expect(results[1], 1);
    final log = await SunLog.load();
    expect(log.entries.toSet(),
        {'${day(0)}|wasmachine', '${day(0)}|vaatwasser'});
    // Only the own run counts for "since you started" and milestones.
    expect(log.lifetimeRuns, 1);
    expect(log.lifetimeKwh, closeTo(0.65, 1e-9));
  });

  test('"Aangezet" while a sync is publishing: one more sync follows',
      () async {
    final server = FakeServer();
    final gate = Completer<void>();
    final a = Phone(_settings());
    a.use();
    final h = await startHousehold();
    final slow = gated(server, 'PUT', gate);
    final first = syncHousehold(client: slow, url: url);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await SunLog([]).logDone(_today(), 'wasmachine');
    final second = syncHousehold(force: true, client: slow, url: url);
    expect(identical(first, second), isFalse);
    gate.complete();
    await first;
    expect((await second)!.ok, isTrue);
    final p = await open(h, h.deviceId, server.store[h.id]![h.deviceId]!);
    expect(p!['entries'], ['${day(0)}|wasmachine']);
  });

  test('a housemate block of another form does not stop the sync',
      () async {
    final server = FakeServer();
    Phone(_settings()).use();
    final h = await startHousehold();
    final b = Household.join(h.pairingCode)!;
    final c = Household.join(h.pairingCode)!;
    server.store[h.id] = {
      // Lists and maps in another form (a newer version, a broken block).
      b.deviceId: await seal(h, b.deviceId, {
        'v': 1,
        'entries': {'${day(0)}|wasmachine': true},
        'kwh': ['vaatwasser'],
      }),
      c.deviceId: await seal(h, c.deviceId, {
        'v': 1,
        'entries': ['${day(0)}|vaatwasser'],
        'kwh': {},
      }),
    };
    final r = await sync(server);
    expect(r!.ok, isTrue);
    // This phone published, and the other housemate's run came in.
    expect(server.store[h.id]!.containsKey(h.deviceId), isTrue);
    expect((await SunLog.load()).entries, ['${day(0)}|vaatwasser']);
  });

  test('a full household, a block too big, no network: said so', () async {
    final a = Phone(_settings());
    a.use();
    await startHousehold();
    Future<SyncResult?> withPut(int status) {
      resetSyncThrottle();
      return syncHousehold(
          url: url,
          client: MockClient((r) async => r.method == 'GET'
              ? http.Response('{"devices":{}}', 200)
              : http.Response('', status)));
    }

    expect((await withPut(409))!.status, SyncStatus.full);
    expect((await withPut(413))!.status, SyncStatus.tooBig);
    expect((await withPut(502))!.status, SyncStatus.unreachable);
    resetSyncThrottle();
    final off = await syncHousehold(
        url: url,
        client: MockClient((_) async => throw http.ClientException('offline')));
    expect(off!.status, SyncStatus.unreachable);
    expect((await Household.load())!.lastSyncUtc, isNull,
        reason: 'no success: no time of the last sync');
    expect((await withPut(204))!.ok, isTrue);
    expect((await Household.load())!.lastSyncUtc, isNotNull);
  });

  test('leaving without network: the block goes at a later sync', () async {
    final server = FakeServer();
    final a = Phone(_settings());
    a.use();
    final h = await startHousehold();
    await sync(server);
    expect(server.store[h.id], hasLength(1));
    final offline =
        MockClient((_) async => throw http.ClientException('offline'));
    expect(await leaveHousehold(client: offline, url: url), isFalse);
    expect(await Household.load(), isNull, reason: 'left at once');
    final pending = await Household.pendingLeaves();
    expect(pending.single.device, h.deviceId);
    final stored = await SharedPreferencesAsync().getString('household_leave_v1');
    expect(stored, isNot(contains(base64.encode(h.key))), reason: 'no key');
    // Next time the app opens, with network.
    await sync(server);
    expect(server.store[h.id], isEmpty);
    expect(await Household.pendingLeaves(), isEmpty);
  });

  test('someone with only the household number cannot remove a block',
      () async {
    final server = FakeServer();
    final a = Phone(_settings());
    a.use();
    final h = await startHousehold();
    await sync(server);
    final r = await server.client.delete(
        Uri.parse('$url/v1/${h.id}/${h.deviceId}'),
        headers: {'X-Write-Token': '0' * 64});
    expect(r.statusCode, 403);
    expect(server.store[h.id], hasLength(1));
  });

  test('taking a run back reaches the other phone', () async {
    final server = FakeServer();
    final a = Phone(_settings()), b = Phone(_settings());
    a.use();
    final h = await startHousehold();
    double kwhOf(String id) => PlanContext.none.runKwh(id);
    await SunLog([]).logDone(_today(), 'wasmachine', kwhOf: kwhOf);
    await sync(server);
    b.use();
    await joinHousehold(h.pairingCode);
    await sync(server);
    expect((await SunLog.load()).isLogged(_today(), 'wasmachine'), isTrue);

    a.use();
    final log = await SunLog.load();
    expect(await log.unlogDone(_today(), 'wasmachine', kwhOf: kwhOf), 0);
    expect(log.isLogged(_today(), 'wasmachine'), isFalse);
    expect(log.lifetimeKwh, closeTo(0, 1e-9));
    await sync(server);

    b.use();
    final r = (await sync(server))!;
    expect(r.removed, 1);
    expect(r.changed, isTrue, reason: 'the screen redraws');
    expect((await SunLog.load()).isLogged(_today(), 'wasmachine'), isFalse);

    // Switched on after all: back on both phones.
    a.use();
    await log.logDone(_today(), 'wasmachine', kwhOf: kwhOf);
    await sync(server);
    b.use();
    await sync(server);
    expect((await SunLog.load()).isLogged(_today(), 'wasmachine'), isTrue);
  });

  test('housemates do not count in "since you started"', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await SunLog(['${day(3)}|wasmachine']).save();
    final added = await SunLog.mergeHousemates({
      'b' * 32: [
        '${day(1)}|vaatwasser',
        '${day(2)}|eigen_2@0a0b0c0d',
        '${day(3)}|wasmachine', // the same run: once
        'kapot',
        '${day(0)}|Eigen 1',
        '${day(1)}|eigen_1@xyz',
        '${day(90)}|wasdroger', // too old
      ]
    }, {
      'eigen_2@0a0b0c0d': 1.5,
    }, localToday: _today());
    expect(added, (added: 2, removed: 0));
    final log = await SunLog.load();
    expect(log.own, ['${day(3)}|wasmachine']);
    expect(log.entries, hasLength(3));
    expect(log.lifetimeRuns, isNull);
    expect(log.lifetimeKwh, isNull);
    expect(log.foreignKwh, {'eigen_2@0a0b0c0d': 1.5});
    // Nothing new: nothing written.
    expect(
        await SunLog.mergeHousemates({
          'b' * 32: ['${day(1)}|vaatwasser', '${day(2)}|eigen_2@0a0b0c0d']
        }, {
          'eigen_2@0a0b0c0d': 1.5
        }, localToday: _today()),
        (added: 0, removed: 0));
  });

  test('a log saved by an older version still loads', () async {
    final prefs = InMemorySharedPreferencesAsync.empty();
    SharedPreferencesAsyncPlatform.instance = prefs;
    final p = SharedPreferencesAsync();
    await p.setString('sun_log_v1',
        jsonEncode(['2027-06-15|wasmachine', '2027-06-15|eigen_1@0a0b0c0d']));
    await p.setString('sun_log_starts_v1',
        jsonEncode({'2027-06-15|wasmachine': '2027-06-15T10:30:00.000Z'}));
    await p.setDouble('sun_log_kwh_v1', 12.5);
    await p.setInt('sun_log_lifetime_v1', 17);
    await p.setString(
        'sun_log_foreign_kwh_v1', jsonEncode({'eigen_1@0a0b0c0d': 0.4}));
    var log = await SunLog.load();
    expect(log.own, ['2027-06-15|wasmachine']);
    expect(log.entries, hasLength(2));
    expect(log.shownStart(DateTime(2027, 6, 15), 'wasmachine'),
        DateTime.utc(2027, 6, 15, 10, 30));
    expect(log.lifetimeKwh, 12.5);
    expect(log.lifetimeRuns, 17);
    expect(log.foreignKwh['eigen_1@0a0b0c0d'], 0.4);
    // The next run continues the count, and all of it is stored in one go.
    expect(await log.logDone(DateTime(2027, 6, 16), 'vaatwasser'), 18);
    log = await SunLog.load();
    expect(log.lifetimeRuns, 18);
    expect(log.entries, hasLength(3));
    expect(await p.getString('sun_log_v2'), isNotNull);
  });

  test('a busy phone stays far below the server limit', () async {
    final h = Household.create();
    final custom = [
      for (var i = 1; i <= 7; i++)
        CustomAppliance(id: 'eigen_$i', name: 'A$i', watt: 500)
    ];
    final ids = ['wasmachine', 'vaatwasser', 'wasdroger', ...custom.map((c) => c.id)];
    // Every appliance every day, for longer than the 70 days kept.
    final own = [
      for (var d = 0; d < 100; d++)
        for (final id in ids) '${day(d)}|$id'
    ];
    final blob = await seal(
        h, h.deviceId, buildPayload(
            SunLog(own),
            PlanContext(ownKwh: {for (final c in custom) c.id: 0.5}),
            '1a2b3c4d',
            _today()));
    // 10 runs a day for 70 days: about 30 kB, the limit is 64 kB.
    expect(blob.length, lessThan(40 * 1024));
    final p = (await open(h, h.deviceId, blob))!;
    expect((p['entries'] as List).length, lessThanOrEqualTo(71 * ids.length));
  });

  test('a new phone gets a tag once and keeps it', () async {
    Phone(_settings()).use();
    final t = await Household.installTag();
    expect(t, matches(RegExp(r'^[0-9a-f]{8}$')));
    await startHousehold();
    await leaveHousehold(url: '');
    await startHousehold();
    expect(await Household.installTag(), t);
  });
}
