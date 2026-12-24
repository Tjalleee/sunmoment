// Grafieken (21 Dec 2026): the measured history of the charts
// (core/measure_history.dart) and its store (data/measure_log.dart):
// 5-minute bins with means, gaps kept as gaps, 48 h and 35 days kept,
// the kWh per day integrated reading by reading, damaged data read as far
// as it goes.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measure_history.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/measure_log.dart';
import 'package:sunmoment/data/phone_move.dart';

LiveReading _r(DateTime at,
        {double? grid,
        double? pv,
        double? bat,
        double? soc,
        double? ev,
        double? hp}) =>
    LiveReading(
        at: at,
        source: 'Test',
        gridW: grid,
        pvW: pv,
        batteryW: bat,
        batterySocPct: soc,
        evChargeW: ev,
        heatPumpW: hp);

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  // 21 Dec 2026, 12:00 in Amsterdam (11:00 UTC).
  final t0 = DateTime.utc(2026, 12, 21, 11);

  group('bins', () {
    test('readings in one 5-minute bin are averaged per series', () {
      final h = MeasureHistory();
      h.add(_r(t0, pv: 1000, grid: 200), atUtc: t0);
      h.add(_r(t0, pv: 2000), atUtc: t0.add(const Duration(seconds: 10)));
      h.add(_r(t0, pv: 3000, grid: -400),
          atUtc: t0.add(const Duration(seconds: 20)));
      expect(h.bins, hasLength(1));
      final b = h.bins.single;
      expect(b.mean(MeasureSeries.pv), 2000);
      // The grid only from the two readings that had it.
      expect(b.mean(MeasureSeries.grid), -100);
      expect(b.startUtc, t0);
    });

    test('the battery keeps its last charge; a new bin after 5 minutes', () {
      final h = MeasureHistory();
      h.add(_r(t0, soc: 40), atUtc: t0);
      h.add(_r(t0, soc: 42), atUtc: t0.add(const Duration(minutes: 4)));
      h.add(_r(t0, soc: 45), atUtc: t0.add(const Duration(minutes: 5)));
      expect(h.bins.map((b) => b.soc), [42, 45]);
    });

    test('the house is grid + sun + battery, only when all are known', () {
      expect(houseW(_r(t0, grid: 300, pv: 2000, bat: -500)), 1800);
      expect(houseW(_r(t0, grid: 300, pv: 2000)), 2300);
      // A battery whose power is not said: not known.
      expect(houseW(_r(t0, grid: 300, pv: 2000, soc: 50)), isNull);
      expect(houseW(_r(t0, grid: 300)), isNull);
      // Never below zero.
      expect(houseW(_r(t0, grid: -3000, pv: 2000)), 0);
    });

    test('a gap of more than 15 minutes cuts the line', () {
      final h = MeasureHistory();
      for (final m in [0, 5, 10, 25, 30, 50]) {
        h.add(_r(t0, pv: 100.0 + m), atUtc: t0.add(Duration(minutes: m)));
      }
      final segs = measureSegments(h.bins, s: MeasureSeries.pv);
      // 10 → 25 is 15 minutes: joined; 30 → 50 is 20: cut.
      expect(segs.map((s) => s.length), [5, 1]);
    });

    test('a bin without the series cuts its line too', () {
      final h = MeasureHistory();
      h.add(_r(t0, pv: 1), atUtc: t0);
      h.add(_r(t0, grid: 1), atUtc: t0.add(const Duration(minutes: 5)));
      h.add(_r(t0, pv: 1), atUtc: t0.add(const Duration(minutes: 10)));
      expect(measureSegments(h.bins, s: MeasureSeries.pv).length, 2);
      expect(measureSegments(h.bins, soc: true), isEmpty);
    });

    test('a reading that says nothing adds no bin', () {
      final h = MeasureHistory()..add(_r(t0), atUtc: t0);
      expect(h.isEmpty, isTrue);
    });
  });

  group('kWh per day', () {
    test('hand-computed: 1000 W for a minute, 2000 W for a minute', () {
      // 1000 W × 60 s = 16,67 Wh; 2000 W × 60 s = 33,33 Wh; together
      // 50 Wh = 0,05 kWh. The grid: 600 W taken for a minute (10 Wh),
      // then 1200 W fed in for a minute (20 Wh).
      final h = MeasureHistory();
      h.add(_r(t0, pv: 1000, grid: 600), atUtc: t0);
      h.add(_r(t0, pv: 2000, grid: -1200),
          atUtc: t0.add(const Duration(minutes: 1)));
      h.add(_r(t0, pv: 0, grid: 0), atUtc: t0.add(const Duration(minutes: 2)));
      final d = h.days['2026-12-21']!;
      expect(d.sun, closeTo(0.05, 1e-9));
      expect(d.gridIn, closeTo(0.010, 1e-9));
      expect(d.gridOut, closeTo(0.020, 1e-9));
      expect(d.hasSun && d.hasGrid, isTrue);
      expect(d.hasEv, isFalse);
    });

    test('readings every 10 s for an hour at 1,2 kW give 1,2 kWh', () {
      final h = MeasureHistory();
      for (var s = 0; s <= 3600; s += 10) {
        h.add(_r(t0, pv: 1200, ev: 7400, hp: 2000),
            atUtc: t0.add(Duration(seconds: s)));
      }
      final d = h.days['2026-12-21']!;
      expect(d.sun, closeTo(1.2, 1e-9));
      expect(d.ev, closeTo(7.4, 1e-9));
      expect(d.heatPump, closeTo(2.0, 1e-9));
      // An hour of 5-minute bins (and the one the last reading starts).
      expect(h.bins, hasLength(13));
    });

    test('a pause of more than 2 minutes is not counted', () {
      final h = MeasureHistory();
      h.add(_r(t0, pv: 1000), atUtc: t0);
      h.add(_r(t0, pv: 1000), atUtc: t0.add(const Duration(minutes: 3)));
      expect(h.days['2026-12-21']?.sun ?? 0, 0);
    });

    test('a reading back in time adds to its bin but no kWh', () {
      final h = MeasureHistory();
      h.add(_r(t0, pv: 1000), atUtc: t0.add(const Duration(minutes: 10)));
      h.add(_r(t0, pv: 1000), atUtc: t0);
      expect(h.bins.map((b) => b.startUtc),
          [t0, t0.add(const Duration(minutes: 10))]);
      expect(h.days['2026-12-21']?.sun ?? 0, 0);
    });

    test('the day is the town\'s day (after midnight in Amsterdam)', () {
      // 23:30 UTC on the 21st is 00:30 on the 22nd in Amsterdam.
      final late = DateTime.utc(2026, 12, 21, 23, 30);
      final h = MeasureHistory();
      h.add(_r(late, grid: 3600), atUtc: late);
      h.add(_r(late, grid: 3600), atUtc: late.add(const Duration(minutes: 1)));
      expect(h.days.keys, ['2026-12-22']);
      expect(h.days['2026-12-22']!.gridIn, closeTo(0.06, 1e-9));
    });
  });

  group('kept', () {
    test('48 hours of bins and 35 days of totals', () {
      final h = MeasureHistory();
      for (var d = 40; d >= 0; d--) {
        final at = t0.subtract(Duration(days: d));
        h.add(_r(at, pv: 500), atUtc: at);
        h.add(_r(at, pv: 500), atUtc: at.add(const Duration(minutes: 1)));
      }
      // Bins: only those of the last 48 hours (today and yesterday).
      expect(h.bins.every((b) =>
          t0.difference(b.startUtc) < kMeasureKeepBins), isTrue);
      expect(h.bins.length, 2);
      // Days: today and the 34 before.
      expect(h.days.length, kMeasureKeepDays);
      expect((h.days.keys.toList()..sort()).first, '2026-11-17');
    });

    test('a bin far in the future (a clock that was ahead) goes', () {
      final h = MeasureHistory();
      h.add(_r(t0, pv: 1), atUtc: t0.add(const Duration(days: 2)));
      h.prune(t0);
      expect(h.bins, isEmpty);
    });

    test('round trip through JSON', () {
      final h = MeasureHistory();
      h.add(_r(t0, pv: 1234.4, grid: -50, soc: 61.25, bat: -800), atUtc: t0);
      h.add(_r(t0, pv: 1234.4, grid: -50, soc: 61.25, bat: -800),
          atUtc: t0.add(const Duration(minutes: 1)));
      final back = MeasureHistory.fromJson(jsonDecode(jsonEncode(h.toJson())));
      expect(back.bins.single.mean(MeasureSeries.pv), 1234);
      expect(back.bins.single.mean(MeasureSeries.house), 384);
      expect(back.bins.single.soc, 61.3);
      expect(back.days['2026-12-21']!.sun, closeTo(0.021, 1e-9));
      expect(back.days['2026-12-21']!.hasEv, isFalse);
    });

    test('damaged parts are left out, the rest is read', () {
      var damaged = 0;
      final h = MeasureHistory.fromJson({
        'bins': [
          [5893620, null, 'p', 100, 1],
          [5893621, 50, 'p', 'x', 1], // no number
          [5893622, 150, 'p', 1, 1], // a charge above 100 %
          [5893623, null, 'z', 1, 1], // no series
          [5893620, null, 'g', 1, 1], // the same bin twice
          'nonsense',
          [5893624, 20.5, 'g', -300, 3, 'e', 7000, 3],
        ],
        'days': {
          '2026-12-20': {'s': 4.2, 'i': 1.0, 'o': 2.0},
          '2026-12-19': {'s': -1}, // below zero
          'gisteren': {'s': 1},
          '2026-12-18': {'s': 1, 'q': 2}, // a field the app never wrote
          '2026-12-17': {'s': 5000}, // more than a day can hold
        },
      }, () => damaged++);
      expect(h.bins.map((b) => b.slot), [5893620, 5893624]);
      expect(h.bins.last.mean(MeasureSeries.ev), 7000);
      expect(h.days.keys, ['2026-12-20']);
      expect(damaged, 9);
      expect(() => MeasureHistory.fromJson('nonsense'), throwsFormatException);
    });
  });

  group('the store', () {
    setUp(MeasureLog.debugReset);

    test('records in memory, writes once a new bin starts', () async {
      _prefs();
      await withClock(Clock.fixed(t0), () async {
        await MeasureLog.record(_r(t0, pv: 1000), atUtc: t0);
        await MeasureLog.record(_r(t0, pv: 1000),
            atUtc: t0.add(const Duration(seconds: 10)));
        expect(await SharedPreferencesAsync().getString(MeasureLog.binsKey),
            isNull,
            reason: 'not every 10 s');
        expect(MeasureLog.history.value.bins, hasLength(1));
        await MeasureLog.record(_r(t0, pv: 1000),
            atUtc: t0.add(const Duration(minutes: 5)));
      });
      final raw = await SharedPreferencesAsync().getString(MeasureLog.binsKey);
      expect(raw, isNotNull);
      final j = jsonDecode(raw!) as Map;
      expect(j['v'], 1);
      expect(j['data'], hasLength(2));
      final days = jsonDecode(
          (await SharedPreferencesAsync().getString(MeasureLog.daysKey))!);
      expect((days as Map)['data'], contains('2026-12-21'));

      // A new start reads it back.
      MeasureLog.debugReset();
      await withClock(Clock.fixed(t0.add(const Duration(minutes: 6))),
          MeasureLog.load);
      expect(MeasureLog.history.value.bins, hasLength(2));
    });

    test('flush writes what is not stored yet', () async {
      _prefs();
      await withClock(Clock.fixed(t0), () async {
        await MeasureLog.record(_r(t0, soc: 55), atUtc: t0);
        await MeasureLog.flush();
      });
      expect(await SharedPreferencesAsync().getString(MeasureLog.binsKey),
          contains('55'));
    });

    test('an unreadable store starts empty and is kept aside once',
        () async {
      _prefs({
        MeasureLog.binsKey: '{"v":1,"data":"nonsense',
        MeasureLog.daysKey: '{"v":1,"data":[1]}',
        MeasureLog.matesKey: '[',
      });
      await withClock(Clock.fixed(t0), MeasureLog.load);
      expect(MeasureLog.history.value.isEmpty, isTrue);
      final prefs = SharedPreferencesAsync();
      expect(await prefs.getString(MeasureLog.binsBackupKey),
          '{"v":1,"data":"nonsense');
      expect(await prefs.getString(MeasureLog.daysBackupKey),
          '{"v":1,"data":[1]}');
      expect(await prefs.getString(MeasureLog.matesBackupKey), '[');
    });

    test('days stored meanwhile (a backup read in) are merged, not lost',
        () async {
      _prefs();
      await withClock(Clock.fixed(t0), () async {
        await MeasureLog.record(_r(t0, pv: 1200), atUtc: t0);
        await MeasureLog.record(_r(t0, pv: 1200),
            atUtc: t0.add(const Duration(minutes: 1)));
      });
      // A file read in writes yesterday and a larger today.
      await SharedPreferencesAsync().setString(
          MeasureLog.daysKey,
          jsonEncode({
            'v': 1,
            'data': {
              '2026-12-20': {'s': 4.5},
              '2026-12-21': {'s': 3.0, 'i': 1.0, 'o': 0.0},
            }
          }));
      await withClock(Clock.fixed(t0.add(const Duration(minutes: 5))),
          MeasureLog.flush);
      final days = MeasureLog.history.value.days;
      expect(days['2026-12-20']!.sun, 4.5);
      expect(days['2026-12-21']!.sun, 3.0);
      expect(days['2026-12-21']!.hasGrid, isTrue);
    });

    test('the days are in the backup, the 5-minute bins are not', () {
      expect(phoneMoveKeys, contains(MeasureLog.daysKey));
      expect(phoneMoveKeys, isNot(contains(MeasureLog.binsKey)));
      expect(phoneMoveKeys, isNot(contains(MeasureLog.matesKey)));
      expect(phoneMoveLeftOut[MeasureLog.binsKey], startsWith('(c) '));
      expect(phoneMoveLeftOut[MeasureLog.matesKey], startsWith('(d) '));
    });
  });

  group('shared with the housemates', () {
    MeasureHistory full() {
      final h = MeasureHistory();
      // 48 hours, a reading per minute: grid, sun, battery, car, charge.
      final start = t0.subtract(const Duration(hours: 48));
      for (var m = 1; m <= 48 * 60; m++) {
        final at = start.add(Duration(minutes: m));
        h.add(
            _r(at,
                grid: -1234.0 + m % 7,
                pv: 2345.0,
                bat: -456.0,
                soc: 50.0 + m % 40,
                ev: 7400.0),
            atUtc: at);
      }
      return h;
    }

    test('the wire form round trip: tens of watts, gaps stay gaps', () {
      final h = MeasureHistory()
        ..add(_r(t0, grid: 1234, pv: 0, bat: 0, soc: 61.6), atUtc: t0)
        ..add(_r(t0, ev: 7400),
            atUtc: t0.add(const Duration(minutes: 20)));
      final w = h.toWire()!;
      expect(w['f'], MeasureHistory.slotOf(t0));
      expect(w['g'], '123');
      expect(w['e'], ',,,,740');
      expect(w.containsKey('h'), isFalse, reason: 'worked out again');
      final back = MeasureHistory.fromWire(jsonDecode(jsonEncode(w)))!;
      expect(back.bins, hasLength(2));
      expect(back.bins.first.mean(MeasureSeries.grid), 1230);
      expect(back.bins.first.mean(MeasureSeries.house), 1230);
      expect(back.bins.first.soc, 62);
      expect(back.bins.last.mean(MeasureSeries.ev), 7400);
      expect(back.bins.last.mean(MeasureSeries.house), isNull);
      expect(measureSegments(back.bins, s: MeasureSeries.ev), hasLength(1));
      expect(back.days.keys, h.days.keys);
    });

    test('a damaged wire form: what cannot be a measurement is left out',
        () {
      expect(MeasureHistory.fromWire('x'), isNull);
      final back = MeasureHistory.fromWire({
        'f': 100,
        'g': '1,x,99999999,-5',
        'p': '-3,4',
        'c': '101,50',
        'd': {'2026-12-21': {'s': -1}, 'nope': {'s': 1}, '2026-12-20': {'s': 2}},
      })!;
      expect([for (final b in back.bins) b.slot], [100, 101, 103]);
      expect(back.bins[0].mean(MeasureSeries.pv), isNull, reason: 'negative');
      expect(back.bins[1].mean(MeasureSeries.pv), 40);
      expect(back.bins[1].soc, 50);
      expect(back.bins[2].mean(MeasureSeries.grid), -50);
      expect(back.days.keys, ['2026-12-20']);
      // Far too long: not read.
      expect(
          MeasureHistory.fromWire(
                  {'f': 1, 'g': List.filled(2000, '1').join(',')})!
              .bins,
          isEmpty);
    });

    test('48 full hours stay small in the wire form', () {
      final w = full().toWire()!;
      expect(utf8.encode(jsonEncode(w)).length, lessThan(20 * 1024));
    });

    test('with the housemates: own bins first, days by the larger value',
        () {
      final own = MeasureHistory()
        ..add(_r(t0, pv: 1000), atUtc: t0)
        ..add(_r(t0, pv: 1000), atUtc: t0.add(const Duration(minutes: 1)));
      final mate = MeasureHistory.fromWire({
        'f': MeasureHistory.slotOf(t0),
        'p': '50,60',
        'e': '700',
        'd': {
          '2026-12-21': {'s': 0.001, 'e': 2.5},
          '2026-12-20': {'s': 7.0},
        },
      })!;
      final both = own.withMates([mate], nowUtc: t0);
      expect(both.bins, hasLength(2));
      expect(both.bins.first.mean(MeasureSeries.pv), 1000, reason: 'own');
      expect(both.bins.last.mean(MeasureSeries.pv), 600, reason: 'theirs');
      expect(both.days['2026-12-21']!.sun, closeTo(1000 / 60 / 1000, 1e-6));
      expect(both.days['2026-12-21']!.ev, 2.5);
      expect(both.days['2026-12-20']!.sun, 7.0);
      // Own stays own.
      expect(own.bins, hasLength(1));
      expect(own.days.keys, ['2026-12-21']);
    });

    test('with the housemates per series: panels here, meter there; the '
        'house from both', () {
      // This phone reads the inverter, the housemate's the P1 meter.
      final own = MeasureHistory()..add(_r(t0, pv: 2400), atUtc: t0);
      final mate = MeasureHistory.fromWire({
        'f': MeasureHistory.slotOf(t0),
        'g': '-80',
        'p': '10',
      })!;
      final both = own.withMates([mate], nowUtc: t0);
      final b = both.bins.single;
      expect(b.mean(MeasureSeries.pv), 2400, reason: 'own value first');
      expect(b.mean(MeasureSeries.grid), -800, reason: 'theirs');
      expect(b.mean(MeasureSeries.house), 1600);
      // Neither phone's own bin changed.
      expect(own.bins.single.mean(MeasureSeries.grid), isNull);
      expect(own.bins.single.mean(MeasureSeries.house), isNull);
      expect(mate.bins.single.mean(MeasureSeries.pv), 100);
      // A battery known by its charge only: no house without its power.
      final withSoc = MeasureHistory.fromWire({
        'f': MeasureHistory.slotOf(t0),
        'g': '-80',
        'c': '60',
      })!;
      final b2 = own.withMates([withSoc], nowUtc: t0).bins.single;
      expect(b2.mean(MeasureSeries.grid), -800);
      expect(b2.soc, 60);
      expect(b2.mean(MeasureSeries.house), isNull);
    });
  });
}
