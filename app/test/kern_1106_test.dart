// Functional review of 6 November 2026: the plan on the price, the sun
// plan when nobody is home, and the cheap-hours total since the start.
// Each case failed before the fix.
import 'package:sunmoment/config.dart';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/shift_log.dart';

final _day = DateTime(2027, 6, 15); // a Tuesday

DateTime _w(int h, [int m = 0]) =>
    placeToUtc(DateTime(_day.year, _day.month, _day.day, h, m));

Appliance _a(Appliance base, TimerKind k, {int step = 60}) => Appliance(
    id: base.id,
    peakKw: base.peakKw,
    programDuration: base.programDuration,
    peakDuration: base.peakDuration,
    timerKind: k,
    maxTimerAhead: const Duration(hours: 12),
    needsSomeoneHome: base.needsSomeoneHome,
    timerStep: Duration(minutes: step));

/// Hourly prices: cheap from [cheapFrom] to [cheapTo], normal otherwise.
List<PriceHour> _hours(int cheapFrom, int cheapTo) => [
      for (var h = 0; h < 24; h++)
        PriceHour(
            startUtc: _w(h),
            endUtc: _w(h + 1),
            mean: h >= cheapFrom && h < cheapTo ? 10 : 100,
            rank: h >= cheapFrom && h < cheapTo
                ? PriceRank.cheap
                : PriceRank.normal),
    ];

void main() {
  // These tests were written for the times without E4's margin at the
  // edge of the cheap hours (on since 29 November 2026; its own tests are
  // in prijs_groep_test.dart).
  setUpAll(() => cheapEdgeMarginEnabled = false);
  tearDownAll(() => cheapEdgeMarginEnabled = kEdgeMargin);
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('the dryer on the price waits for the washing machine', () {
    test('also when the washing machine runs in the sun', () {
      // Sunny: the washing machine at 11:00 in the sun; the dryer does not
      // fit after it. Its cheapest moment was 07:00, before the laundry
      // was even washed.
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: _w(11),
          windowEndUtc: _w(14),
          maxSurplusKw: 3,
          runs: [PlannedRun(appliance: Appliance.washer, startUtc: _w(11))],
          skipped: {Appliance.dryer.id: SkipReason.heatsAfterSun});
      final a = priceAdvice(
          hours: _hours(7, 10),
          plan: plan,
          appliances: [Appliance.washer, Appliance.dryer],
          day: _day,
          nowUtc: _w(6),
          isToday: true,
          someoneHome: true);
      final dryer = a.cheapest.single;
      expect(dryer.applianceIds, [Appliance.dryer.id]);
      // Washed at 12:52, plus the timer's step, to the half hour.
      expect(dryer.startUtc, washerDoneAt(plan.runs.single));
      expect(dryer.startUtc.isBefore(_w(13)), isFalse);
    });

    test('with the timer step of the washing machine', () {
      // Grey day, cheap 7–22: the washing machine at 07:00 with a "klaar
      // over" timer in whole hours can be done at 09:52 instead of 08:52;
      // the dryer started at 09:00.
      final washer = _a(Appliance.washer, TimerKind.readyIn);
      final a = priceAdvice(
          hours: _hours(7, 22),
          plan: const DayPlan(
              verdict: DayVerdict.weinigZon,
              windowStartUtc: null,
              windowEndUtc: null,
              maxSurplusKw: 0,
              runs: []),
          appliances: [washer, Appliance.dryer],
          day: _day,
          nowUtc: _w(6),
          isToday: true,
          someoneHome: true);
      final w = a.cheapest.firstWhere((r) => r.applianceIds.contains(washer.id));
      final d = a.cheapest
          .firstWhere((r) => r.applianceIds.contains(Appliance.dryer.id));
      expect(w.startUtc, _w(7));
      expect(d.startUtc.isBefore(w.endUtc.add(washer.timerStep)), isFalse);
    });

    test('and for a washing machine already marked started', () {
      final washer = _a(Appliance.washer, TimerKind.readyIn);
      final a = priceAdvice(
          hours: _hours(7, 22),
          plan: const DayPlan(
              verdict: DayVerdict.weinigZon,
              windowStartUtc: null,
              windowEndUtc: null,
              maxSurplusKw: 0,
              runs: []),
          appliances: [washer, Appliance.dryer],
          day: _day,
          nowUtc: _w(10),
          isToday: true,
          someoneHome: true,
          started: {washer.id: _w(10)});
      // Done at 11:52: the dryer from 12:00, not at 10:00.
      expect(a.cheapest.single.startUtc, _w(12));
    });
  });

  group('a timer that rounds up stays out of the dear hours', () {
    test('the start leaves room for the timer step when there is room', () {
      // Own cheap hours 05:00–07:00 and 11:00–17:00. At 04:50 the washing
      // machine at 05:00 ends at 06:52; its "klaar over" timer in whole
      // hours can make that 07:51, in the dear hours. 11:00 has room.
      const t = TariffSchedule(blocks: [
        HourBlock(5 * 60, 7 * 60),
        HourBlock(11 * 60, 17 * 60),
      ]);
      final washer = _a(Appliance.washer, TimerKind.readyIn);
      final td = planTariffDay(t, _day,
          nowUtc: _w(4, 50),
          appliances: [washer],
          someoneHome: true,
          timers: true);
      final r = td.runs.single;
      expect(r.startUtc, _w(11));
      for (var u = r.startUtc;
          u.isBefore(r.endUtc.add(washer.timerStep));
          u = u.add(const Duration(minutes: 15))) {
        expect(t.bandAt(placeTime(u)).cheap, isTrue);
      }
    });

    test('a short cheap stretch still gets its moment', () {
      // 13:00–15:00 own cheap hours, a whole-hour timer: no start leaves
      // room for the step, so the start itself is given (as before).
      const t = TariffSchedule(blocks: [HourBlock(13 * 60, 15 * 60)]);
      final washer = _a(Appliance.washer, TimerKind.readyIn);
      final td = planTariffDay(t, _day,
          nowUtc: _w(9),
          appliances: [washer],
          someoneHome: true,
          timers: true);
      expect(td.runs.single.startUtc, _w(13));
    });
  });

  group('nobody home in the daytime', () {
    final from = _w(0);
    final steps = [
      for (var i = 0; i < 24; i++)
        WeatherStep(
            startUtc: from.add(Duration(hours: i)),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 15,
            windMs: 1),
    ];
    final ac = [
      for (var i = 0; i < 24; i++)
        max(0.0, 4 * cos((i + 0.5 - 13) / 6 * pi / 2)),
    ];
    final byHand = _a(Appliance.washer, TimerKind.none);
    final timer = _a(Appliance.dishwasher, TimerKind.readyIn);

    test('a washing machine without a timer is not planned by hand', () {
      // It was "zet aan om 09:00" while nobody is there to do it.
      final p = buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: [byHand, timer],
          someoneHome: false);
      expect([for (final r in p.runs) r.appliance.id], [timer.id]);
      expect(p.skipped[byHand.id], SkipReason.notHome);
    });

    test('with a homecoming: never before it', () {
      final home = _w(13);
      final p = buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: [byHand, timer],
          someoneHome: false,
          anchorEndUtc: home);
      for (final r in p.runs) {
        if (r.appliance.id == byHand.id) {
          expect(r.startUtc.isBefore(home), isFalse);
        }
      }
    });

    test('someone home: as before', () {
      final p = buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: [byHand, timer],
          someoneHome: true);
      expect(p.runs.map((r) => r.appliance.id), contains(byHand.id));
    });
  });

  group('cheap hours since the start', () {
    String? store;
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      store = null;
      ShiftLog.read = () async => store;
      ShiftLog.write = (v) async => store = v;
    });

    test('an undone run without money no longer hides the money', () async {
      final log = await ShiftLog.load();
      await log.add(const ShiftEntry('2026-11-05', 'wasmachine', 0.65));
      expect(log.life('EUR').money, isNull);
      await log.remove('2026-11-05', 'wasmachine');
      await log.add(const ShiftEntry('2026-11-05', 'vaatwasser', 0.9,
          money: 0.3, currency: 'EUR'));
      expect((await ShiftLog.load()).life('EUR').money, closeTo(0.3, 1e-9));
    });

    test('a run without money that stays: no money since the start',
        () async {
      final log = await ShiftLog.load();
      await log.add(const ShiftEntry('2026-11-05', 'wasmachine', 0.65));
      await log.add(const ShiftEntry('2026-11-05', 'vaatwasser', 0.9,
          money: 0.3, currency: 'EUR'));
      await log.remove('2026-11-05', 'vaatwasser');
      expect((await ShiftLog.load()).life('EUR').money, isNull);
    });

    test('an old log that had one keeps it (which one is not known)',
        () async {
      store = '{"e":[],"lk":1.5,"ln":2,"lm":{"EUR":0.2},"lc":false}';
      final log = await ShiftLog.load();
      expect(log.life('EUR').money, isNull);
      await log.add(const ShiftEntry('2026-11-05', 'vaatwasser', 0.9,
          money: 0.3, currency: 'EUR'));
      expect((await ShiftLog.load()).life('EUR').money, isNull);
    });
  });
}
