// Grafieken (owner, 21 Dec 2026): the measurements go to the housemates
// inside the encrypted household block, as compact as fits, at most one
// write per half hour for them; the kWh per day travel in the backup, the
// 5-minute bins do not.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/grafieken_delen_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measure_history.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/measure_log.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/sync/shared_settings.dart' show MeasureSharePref;
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/sync/household.dart';

const _url = 'https://sync.example.dev';

/// The server in memory: one opaque block per phone (as sync/edge.ts).
class _Server {
  final store = <String, Map<String, String>>{};
  var puts = 0;
  late final client = MockClient((r) async {
    final p = r.url.pathSegments;
    if (r.method == 'GET' && p.length == 2) {
      return http.Response(jsonEncode({'devices': store[p[1]] ?? {}}), 200);
    }
    if (r.method == 'PUT' && p.length == 3) {
      puts++;
      (store[p[1]] ??= {})[p[2]] = r.body;
      return http.Response('', 204);
    }
    return http.Response('', 404);
  });
}

class _Phone {
  final async = InMemorySharedPreferencesAsync.empty();
  final Map<String, Object> legacy;
  _Phone(Settings s) : legacy = {'settings_v1': jsonEncode(s.toJson())};
  void use() {
    SharedPreferencesAsyncPlatform.instance = async;
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues(legacy);
    // Another phone: its own history in memory.
    MeasureLog.debugReset();
    resetSyncThrottle();
  }
}

Settings _nl() =>
    Settings(country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);

LiveReading _r(DateTime at,
        {double? grid, double? pv, double? bat, double? soc}) =>
    LiveReading(
        at: at,
        source: 'Test',
        gridW: grid,
        pvW: pv,
        batteryW: bat,
        batterySocPct: soc);

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  // An hour ago, on a bin's start: the store prunes by the real clock
  // when it is read. [tf]: a fixed time for the pure parts.
  const bin = 5 * 60 * 1000;
  final t0 = DateTime.fromMillisecondsSinceEpoch(
      DateTime.now().millisecondsSinceEpoch ~/ bin * bin - 3600 * 1000,
      isUtc: true);
  final tf = DateTime.utc(2026, 12, 21, 11);
  double sun(MeasureHistory h) =>
      h.days.values.fold(0.0, (a, d) => a + d.sun);

  Future<void> measure(DateTime from, int minutes) async {
    for (var m = 0; m <= minutes; m++) {
      final at = from.add(Duration(minutes: m));
      await MeasureLog.record(_r(at, grid: -800, pv: 2400, bat: 0, soc: 70),
          atUtc: at);
    }
    await MeasureLog.flush();
  }

  test('through the server: the housemate sees the same measurements',
      () async {
    final server = _Server();
    final a = _Phone(_nl()), b = _Phone(_nl());
    a.use();
    final ha = await startHousehold();
    await withClock(Clock.fixed(t0), () => measure(t0, 30));
    await syncHousehold(client: server.client, url: _url);
    final blob = server.store[ha.id]![ha.deviceId]!;
    final sent = (await open(ha, ha.deviceId, blob))!;
    expect(sent['measure'], isA<Map>());
    expect((sent['measure'] as Map)['g'], startsWith('-80,'));

    b.use();
    await joinHousehold(ha.pairingCode);
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: _url);
    // The charts read the store (Today and the screen load it).
    await MeasureLog.load();
    final seen = MeasureLog.history.value;
    expect(seen.has(MeasureSeries.pv), isTrue);
    expect(seen.bins.first.mean(MeasureSeries.house), 1600);
    expect(seen.bins.first.soc, 70);
    expect(sun(seen), closeTo(1.2, 0.01));
    expect((await MeasureLog.mates()).keys, [ha.deviceId]);
    // A sync while the charts are loaded: they follow at once.
    final before = MeasureLog.history.value;
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: _url);
    expect(MeasureLog.history.value, isNot(same(before)));
    expect(MeasureLog.history.value.has(MeasureSeries.pv), isTrue);
    // B measured nothing: its block carries no measurements, and B's own
    // history stays empty (theirs is never sent on).
    final hb = (await Household.load())!;
    final pb = (await open(hb, hb.deviceId, server.store[ha.id]![hb.deviceId]!))!;
    expect(pb.containsKey('measure'), isFalse);
    expect((await MeasureLog.own()).isEmpty, isTrue);
    // Kept across a restart of B.
    MeasureLog.debugReset();
    await MeasureLog.load();
    expect(MeasureLog.history.value.has(MeasureSeries.pv), isTrue);
  });

  test('"Metingen delen met huisgenoten" off: this phone sends none, and '
      'still sees theirs', () async {
    final server = _Server();
    final a = _Phone(_nl()), b = _Phone(_nl());
    a.use();
    final ha = await startHousehold();
    expect(await MeasureSharePref.on(), isTrue, reason: 'on by default');
    await MeasureSharePref.set(false);
    await withClock(Clock.fixed(t0), () => measure(t0, 30));
    await syncHousehold(client: server.client, url: _url);
    final sent = (await open(ha, ha.deviceId, server.store[ha.id]![ha.deviceId]!))!;
    expect(sent.containsKey('measure'), isFalse);
    // Turned on again: sent with the next sync.
    await MeasureSharePref.set(true);
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: _url);
    final again = (await open(ha, ha.deviceId, server.store[ha.id]![ha.deviceId]!))!;
    expect(again['measure'], isA<Map>());
    // B turned it off: it still sees what A measured.
    b.use();
    await joinHousehold(ha.pairingCode);
    await MeasureSharePref.set(false);
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: _url);
    await MeasureLog.load();
    expect(MeasureLog.history.value.has(MeasureSeries.pv), isTrue);
  });

  test('the block stays within the aim: fewer hours, then days, then none',
      () {
    final h = MeasureHistory();
    final start = tf.subtract(const Duration(hours: 48));
    for (var m = 1; m <= 48 * 60; m++) {
      final at = start.add(Duration(minutes: m));
      h.add(_r(at, grid: -1234.0 - m % 9, pv: 2345.0 + m % 11, soc: 55),
          atUtc: at);
    }
    String pad(int n) => 'x' * n;
    int binsIn(Map<String, dynamic> p) =>
        ((p['measure'] as Map)['g'] as String).split(',').length;

    final roomy = withMeasure({'v': 1}, h, tf);
    expect(binsIn(roomy), 576);
    expect(sealedSize(roomy), lessThan(kBlockAim));
    final size48 = sealedSize(roomy);

    // Little room left by the runs: 24 or 6 hours.
    var p = withMeasure({'v': 1, 'pad': pad(kBlockAim * 3 ~/ 4 - size48 ~/ 2 - 1000)}, h, tf);
    expect(binsIn(p), lessThan(576));
    expect(sealedSize(p), lessThanOrEqualTo(kBlockAim));
    // Almost none: the days only.
    p = withMeasure({'v': 1, 'pad': pad(kBlockAim * 3 ~/ 4 - 400)}, h, tf);
    expect((p['measure'] as Map).keys, unorderedEquals(['d', 'k']));
    // None: the block as it was.
    final full = {'v': 1, 'pad': pad(kBlockAim * 3 ~/ 4)};
    expect(withMeasure(full, h, tf), same(full));
    // Nothing measured: nothing added.
    expect(withMeasure({'v': 1}, MeasureHistory(), tf).containsKey('measure'),
        isFalse);
  });

  test('new measurements alone write at most once per half hour', () async {
    final h = MeasureHistory()..add(_r(tf, pv: 100), atUtc: tf);
    final first = await payloadHash(withMeasure({'v': 1}, h, tf));
    h.add(_r(tf, pv: 900), atUtc: tf.add(const Duration(minutes: 10)));
    final later = tf.add(const Duration(minutes: 10));
    expect(await payloadHash(withMeasure({'v': 1}, h, later)), first);
    h.add(_r(tf, pv: 900), atUtc: tf.add(const Duration(minutes: 31)));
    final halfHour = tf.add(const Duration(minutes: 31));
    expect(await payloadHash(withMeasure({'v': 1}, h, halfHour)),
        isNot(first));
  });

  test('a code given away gets no measurements; leaving forgets theirs',
      () async {
    final server = _Server();
    final a = _Phone(_nl()), b = _Phone(_nl());
    a.use();
    final ha = await startHousehold();
    await withClock(Clock.fixed(t0), () => measure(t0, 5));
    await syncHousehold(client: server.client, url: _url);
    // What the server holds is sealed: no measurement in plain text.
    expect(server.store[ha.id]![ha.deviceId], isNot(contains('"measure"')));
    b.use();
    await joinHousehold(ha.pairingCode);
    await withClock(Clock.fixed(t0), () => measure(t0, 5));
    resetSyncThrottle();
    await syncHousehold(client: server.client, url: _url);
    expect(await MeasureLog.mates(), isNotEmpty);
    // A makes a new code: the old one counts as given away for B.
    a.use();
    await newPairingCode(client: server.client, url: _url);
    b.use();
    await syncHousehold(client: server.client, url: _url);
    final hb = (await Household.load())!;
    final pb =
        (await open(hb, hb.deviceId, server.store[ha.id]![hb.deviceId]!))!;
    expect(pb.containsKey('measure'), isFalse);
    expect(pb.containsKey('settings'), isFalse, reason: 'as the settings');
    // B leaves: A's measurements go with the household.
    await leaveHousehold(client: server.client, url: _url);
    expect(await MeasureLog.mates(), isEmpty);
    MeasureLog.debugReset();
    expect(await MeasureLog.mates(), isEmpty, reason: 'also stored');
  });

  test('a housemate who left: a read under way does not bring them back',
      () async {
    SharedPreferences.setMockInitialValues({});
    final mate = MeasureHistory()..add(_r(t0, pv: 1000), atUtc: t0);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
      MeasureLog.matesKey: jsonEncode({
        'v': 1,
        'data': {'abc': mate.toWire()}
      }),
    });
    MeasureLog.debugReset();
    expect(await MeasureLog.mates(), isNotEmpty);
    // The screen starts its read; the sync hears the housemate left.
    final reading = MeasureLog.load();
    await MeasureLog.saveMates(const {});
    await reading;
    expect(await MeasureLog.mates(), isEmpty);
    expect(MeasureLog.history.value.isEmpty, isTrue);
  });

  group('the backup', () {
    void prefs([Map<String, Object> data = const {}]) {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData(data);
      MeasureLog.debugReset();
    }

    test('the days go in the file and come back; the bins stay out',
        () async {
      prefs();
      await _nl().save();
      await withClock(Clock.fixed(t0), () => measure(t0, 10));
      final file = await buildPhoneMoveFile(note: 'n');
      final other = (jsonDecode(file) as Map)['other'] as Map;
      expect(other['measureDays'], contains(isoDay(placeTime(t0))));
      expect(file, isNot(contains(MeasureLog.binsKey)));
      expect(other.values.any((v) => '$v'.contains('"bins"')), isFalse);

      prefs();
      await applyPhoneMove(readPhoneMoveFile(file));
      await MeasureLog.load();
      final h = MeasureLog.history.value;
      expect(h.bins, isEmpty);
      expect(sun(h), closeTo(0.4, 0.01));
    });

    test('a move read in while the charts are loaded: shown at once, and '
        'the old days are not merged back in', () async {
      prefs();
      await _nl().save();
      await withClock(Clock.fixed(t0), () => measure(t0, 10));
      final file = await buildPhoneMoveFile(note: 'n');

      // The new phone measured its own day before, and has it in memory.
      prefs();
      await _nl().save();
      final other = t0.subtract(const Duration(days: 3));
      await withClock(Clock.fixed(other), () => measure(other, 10));
      expect(MeasureLog.history.value.days.keys,
          contains(isoDay(placeTime(other))));
      await applyPhoneMove(readPhoneMoveFile(file));
      final h = MeasureLog.history.value;
      expect(h.days.keys, [isoDay(placeTime(t0))]);
      // Today goes away: nothing of the old memory is written back.
      await MeasureLog.record(_r(t0, pv: 1000), atUtc: t0);
      await MeasureLog.flush();
      MeasureLog.debugReset();
      await MeasureLog.load();
      expect(MeasureLog.history.value.days.keys,
          isNot(contains(isoDay(placeTime(other)))));
    });

    test('"Alles wissen": Today\'s last flush does not write the old '
        'history back', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      prefs();
      await _nl().save();
      await withClock(Clock.fixed(t0), () async {
        for (var m = 0; m <= 7; m++) {
          final at = t0.add(Duration(minutes: m));
          await MeasureLog.record(_r(at, grid: -800, pv: 2400), atUtc: at);
        }
      });
      expect(await SharedPreferencesAsync().getString(MeasureLog.binsKey),
          isNotNull);
      // A reading after the last write: only in memory.
      await MeasureLog.record(_r(t0, pv: 2000),
          atUtc: t0.add(const Duration(minutes: 8)));
      await wipeForStartOver();
      // Today goes away after the wipe: LiveService.stop -> flush.
      await MeasureLog.flush();
      expect(await SharedPreferencesAsync().getString(MeasureLog.binsKey),
          isNull);
      expect(await SharedPreferencesAsync().getString(MeasureLog.daysKey),
          isNull);
      expect(MeasureLog.history.value.isEmpty, isTrue);
      expect((await MeasureLog.own()).isEmpty, isTrue);
    });

    test('an older file without them leaves this phone\'s days; damaged '
        'values are not written', () async {
      prefs();
      await _nl().save();
      final file = await buildPhoneMoveFile(note: 'n');
      final j = jsonDecode(file) as Map<String, dynamic>;
      expect((j['other'] as Map).containsKey('measureDays'), isFalse);
      const mine = '{"v":1,"data":{"2026-12-20":{"s":3.5}}}';
      prefs({MeasureLog.daysKey: mine});
      await applyPhoneMove(readPhoneMoveFile(file));
      expect(await SharedPreferencesAsync().getString(MeasureLog.daysKey),
          mine);

      (j['other'] as Map)['measureDays'] = 'not json';
      expect(
          readPhoneMoveFile(jsonEncode(j)).extras.containsKey('measureDays'),
          isFalse);
    });
  });
}
