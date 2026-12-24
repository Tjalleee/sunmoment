// a25fix3 (25-expert logic audit, 22 Nov 2026): prices, battery, trial.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update6_a25fix3_test.dart
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/scheduler.dart' show priceAlertFor;
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart' show Contract, ContractKind;
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'off_grid_model_test.dart' as og show sunDay, day, at, kwhOf, zone;

// --- battery helpers -------------------------------------------------------

/// One local day of hourly steps with [kw] from [from] to [to].
BatteryDayInput _input(DateTime day, double kw,
    {int from = 10,
    int to = 16,
    Map<String, SkipReason> skipped = const {},
    bool someoneHome = true}) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= from && h < to ? kw : 0);
  }
  final sunny = kw > 0;
  return (
    day: day,
    steps: steps,
    acKw: ac,
    plan: DayPlan(
      verdict: sunny ? DayVerdict.zonnig : DayVerdict.weinigZon,
      windowStartUtc: sunny
          ? placeToUtc(DateTime(day.year, day.month, day.day, from))
          : null,
      windowEndUtc:
          sunny ? placeToUtc(DateTime(day.year, day.month, day.day, to)) : null,
      maxSurplusKw: kw,
      runs: const [],
      skipped: skipped,
    ),
    someoneHome: someoneHome, homeEvening: someoneHome,
  );
}

const _big = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);

Settings _ulo() => Settings(
    country: Country.world,
    placeName: 'Toronto',
    placeCc: 'CA',
    placeAdm: 'CA-ON',
    lat: 43.7,
    lon: -79.4,
    hasPanels: false,
    contract: const Contract(kind: ContractKind.timeOfUse, preset: 'on_ulo'),
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
    timersConfirmed: true);

void main() {
  setUp(() {
    ensureTzLoaded();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('tariff', () {
    test('tariff-1: ULO Saturday 07:30, the window holds the first run', () {
      usePlaceZone('America/Toronto');
      final s = _ulo();
      final now = placeToUtc(DateTime(2026, 11, 28, 7, 30));
      withClock(Clock.fixed(now), () {
        final p =
            pricePlan(s, DateTime(2026, 11, 28), nowUtc: now, isToday: true)!;
        final w = p.cheapWindow!;
        expect(placeTime(w.fromUtc).hour, isNot(0));
        // The first run lies in the window it names.
        final first = p.runs.first.startUtc;
        expect(!first.isBefore(w.fromUtc) && first.isBefore(w.toUtc), isTrue);
        // The window is the run's own band: off-peak 07:00–23:00.
        expect(placeTime(w.fromUtc), DateTime(2026, 11, 28, 7));
        expect(placeTime(w.toUtc), DateTime(2026, 11, 28, 23));
        final m = buildPriceMorningMessage(p, pricePlanAsDay(p, s), now);
        expect(m?.body ?? '', isNot(contains('00:00')));
      });
    });

    test('tariff-2: DK hourly without a grid company: night, not 22:00', () {
      usePlaceZone('Europe/Copenhagen');
      DayPrices mk(DateTime d, double Function(int h) f) => DayPrices(
          zone: 'DK1',
          day: isoDay(d),
          startUtc: cetMidnightUtc(DateTime.utc(d.year, d.month, d.day)),
          step: const Duration(minutes: 15),
          prices: [for (var h = 0; h < 24; h++) ...List.filled(4, f(h))]);
      final today = rankHours(
          mk(DateTime(2026, 11, 25), (h) => h >= 22 ? 50.0 : 100.0 + h));
      final tomorrow = rankHours(
          mk(DateTime(2026, 11, 26), (h) => h < 6 ? 55.0 : 100.0 + h));
      final s = Settings(
          country: Country.dk,
          placeName: 'Odense',
          lat: 55.4,
          lon: 10.4,
          hasPanels: false,
          dynamicContract: true,
          applianceIds: {'wasmachine', 'vaatwasser'},
          timersConfirmed: true);
      final now = placeToUtc(DateTime(2026, 11, 25, 16));
      withClock(Clock.fixed(now), () {
        final p = pricePlan(s, DateTime(2026, 11, 25),
            nowUtc: now, isToday: true, hours: today, nextHours: tomorrow)!;
        expect(p.runs, isNotEmpty);
        for (final r in p.runs) {
          final w = placeTime(r.startUtc);
          expect(w.day, 26, reason: '${r.applianceIds} at $w');
          expect(w.hour, lessThan(6), reason: '${r.applianceIds} at $w');
        }
        // In the low band and done before getting up (the latest such
        // start at the same price, R3-D).
        final washer =
            p.runs.firstWhere((r) => r.applianceIds.contains('wasmachine'));
        expect(placeTime(washer.endUtc).hour, lessThan(7));
      });
    });

    test('tariff-2: a much cheaper evening still wins (beyond the spread)', () {
      usePlaceZone('Europe/Copenhagen');
      DayPrices mk(DateTime d, double Function(int h) f) => DayPrices(
          zone: 'DK1',
          day: isoDay(d),
          startUtc: cetMidnightUtc(DateTime.utc(d.year, d.month, d.day)),
          step: const Duration(hours: 1),
          prices: [for (var h = 0; h < 24; h++) f(h)]);
      final today = rankHours(
          mk(DateTime(2026, 11, 25), (h) => h >= 22 ? -20.0 : 100.0 + h));
      final tomorrow = rankHours(
          mk(DateTime(2026, 11, 26), (h) => h < 6 ? 55.0 : 100.0 + h));
      final s = Settings(
          country: Country.dk,
          placeName: 'Odense',
          lat: 55.4,
          lon: 10.4,
          hasPanels: false,
          dynamicContract: true,
          applianceIds: {'wasmachine'},
          timersConfirmed: true);
      final now = placeToUtc(DateTime(2026, 11, 25, 16));
      withClock(Clock.fixed(now), () {
        final p = pricePlan(s, DateTime(2026, 11, 25),
            nowUtc: now, isToday: true, hours: today, nextHours: tomorrow)!;
        expect(placeTime(p.runs.single.startUtc).hour, 22);
      });
    });

    test('tariff-3: quarters below zero inside an hour are named', () {
      usePlaceZone('Europe/Berlin');
      final start = cetMidnightUtc(DateTime.utc(2026, 11, 25));
      final q = [
        for (var i = 0; i < 96; i++)
          i >= 48 && i < 52 ? (i.isEven ? -40.0 : 45.0) : 80.0 + i % 7
      ];
      final p = DayPrices(
          zone: 'DE',
          day: '2026-11-25',
          startUtc: start,
          step: const Duration(minutes: 15),
          prices: q);
      final hours = rankHours(p);
      // The planner keeps its hours.
      expect(hours, hasLength(24));
      final now = placeToUtc(DateTime(2026, 11, 25, 8));
      final a = priceAdvice(
          hours: hours,
          plan: const DayPlan(
              verdict: DayVerdict.weinigZon,
              windowStartUtc: null,
              windowEndUtc: null,
              maxSurplusKw: 0,
              runs: []),
          appliances: const [],
          day: DateTime(2026, 11, 25),
          nowUtc: now,
          isToday: true,
          someoneHome: true);
      expect(a.negative, hasLength(2));
      expect(placeTime(a.negative[0].fromUtc), DateTime(2026, 11, 25, 12));
      expect(placeTime(a.negative[0].toUtc), DateTime(2026, 11, 25, 12, 15));
      expect(placeTime(a.negative[1].fromUtc), DateTime(2026, 11, 25, 12, 30));
      // The price alert's steps: two low quarters.
      final low = [
        for (final h in priceSteps(hours))
          if (h.mean < 0) h
      ];
      expect(low, hasLength(2));
    });

    test('tariff-3: the price alert names the quarter below zero', () {
      usePlaceZone('Europe/Berlin');
      final saved = priceFilesUrl;
      priceFilesUrl = 'https://cdn.example';
      addTearDown(() => priceFilesUrl = saved);
      final start = cetMidnightUtc(DateTime.utc(2026, 11, 25));
      final p = DayPrices(
          zone: 'DE',
          day: '2026-11-25',
          startUtc: start,
          step: const Duration(minutes: 15),
          prices: [
            for (var i = 0; i < 96; i++)
              i >= 48 && i < 52 ? (i.isEven ? -40.0 : 45.0) : 80.0 + i % 7
          ]);
      final s = Settings(
          country: Country.de,
          placeName: 'Berlin',
          lat: 52.5,
          lon: 13.4,
          hasPanels: false,
          contract: const Contract(kind: ContractKind.dynamic),
          dynamicContract: true)
        ..priceAlert = true;
      final m = priceAlertFor(s, DateTime(2026, 11, 25),
          nowUtc: placeToUtc(DateTime(2026, 11, 25, 8)),
          lockAtUtc: null,
          hours: rankHours(p))!;
      expect(m.atUtc.isAtSameMomentAs(placeToUtc(DateTime(2026, 11, 25, 12))),
          isTrue);
      expect(
          m.untilUtc
              .isAtSameMomentAs(placeToUtc(DateTime(2026, 11, 25, 12, 15))),
          isTrue);
    });
  });

  group('off-grid', () {
    test('battery-1: a run set the evening before is not counted twice', () {
      usePlaceZone(og.zone);
      const base = OffGrid(batteryKwh: 10, baseKwhPerDay: 3);
      final planned = base.withGenerator(og.day(1), const GeneratorRun(3, 2),
          today: og.day(0), atUtc: og.at(0, 20));
      final g = planned.withLevel(40, og.at(1, 20));
      final plain = base.withLevel(40, og.at(1, 20));
      final wed = offGridOutlook(g, [og.sunDay(2, 0.5)],
          nowUtc: og.at(2, 7), kwhOf: og.kwhOf);
      final wedPlain = offGridOutlook(plain, [og.sunDay(2, 0.5)],
          nowUtc: og.at(2, 7), kwhOf: og.kwhOf);
      expect(wed.days[0].startKwh, closeTo(wedPlain.days[0].startKwh, 0.01));
    });

    test('battery-1: D30 kept: a morning reading before the run still counts',
        () {
      usePlaceZone(og.zone);
      const base = OffGrid(batteryKwh: 10, baseKwhPerDay: 3);
      // Monday 20:00: generator Tuesday; Tuesday 07:00 a reading, before it
      // could have run (3 h after it was set is long past, but in the
      // morning: before the day's run).
      final planned = base.withGenerator(og.day(1), const GeneratorRun(3, 2),
          today: og.day(0), atUtc: og.at(0, 20));
      final g = planned.withLevel(40, og.at(1, 7));
      final plain = base.withLevel(40, og.at(1, 7));
      final wed = offGridOutlook(g, [og.sunDay(2, 0.5)],
          nowUtc: og.at(2, 6), kwhOf: og.kwhOf);
      final wedPlain = offGridOutlook(plain, [og.sunDay(2, 0.5)],
          nowUtc: og.at(2, 6), kwhOf: og.kwhOf);
      expect(wed.days[0].startKwh,
          greaterThan(wedPlain.days[0].startKwh + 1));
    });
  });

  group('home battery', () {
    final d = DateTime(2026, 6, 10);
    setUp(() => usePlaceZone('Europe/Amsterdam'));

    test('battery-2: a dark day carried from yesterday has its evening', () {
      final day = simulateBatteryDay(_big, _input(d, 0),
          startKwh: 8, startFrom: BatteryStart.carried);
      expect(day.eveningFromUtc, placeToUtc(DateTime(2026, 6, 10, 17)));
      expect(day.eveningKwh, greaterThan(0.5));
      // Assumed empty: still nothing.
      final empty = simulateBatteryDay(_big, _input(d, 0),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(empty.eveningFromUtc, isNull);
    });

    test('battery-3: at 20:30 the battery run starts from now', () {
      final i = _input(d, 3.0, skipped: {'wasdroger': SkipReason.noRoom});
      final now = placeToUtc(DateTime(2026, 6, 10, 20, 30));
      final b = simulateBatteryDay(_big, i,
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          appliances: {'wasdroger': Appliance.dryer},
          nowUtc: now);
      for (final r in b.runs) {
        expect(r.startUtc.isBefore(now), isFalse);
      }
      // Without now (another day): from the end of the sun, as before.
      final plain = simulateBatteryDay(_big, i,
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          appliances: {'wasdroger': Appliance.dryer});
      expect(
          plain.runs.single.startUtc
              .isAtSameMomentAs(placeToUtc(DateTime(2026, 6, 10, 16))),
          isTrue);
      // Past the latest start: no run any more.
      final late = simulateBatteryDay(_big, i,
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          appliances: {'wasdroger': Appliance.dryer},
          nowUtc: placeToUtc(DateTime(2026, 6, 10, 21, 40)));
      expect(late.runs, isEmpty);
      // planHomeBattery passes it to today only.
      final days = planHomeBattery(_big, [i, _input(DateTime(2026, 6, 11), 3.0,
              skipped: {'wasdroger': SkipReason.noRoom})],
          appliances: {'wasdroger': Appliance.dryer}, nowUtc: now);
      for (final r in days[0]!.runs) {
        expect(r.startUtc.isBefore(now), isFalse);
      }
      expect(
          days[1]!.runs.single.startUtc
              .isAtSameMomentAs(placeToUtc(DateTime(2026, 6, 11, 16))),
          isTrue);
    });

    test('battery-4: a boiler heating at night shortens the evening', () {
      final dec = DateTime(2026, 12, 10);
      final i = _input(dec, 3.0);
      const profile = (kw: 2.0, duration: Duration(hours: 2));
      final loads = flexLoadsOn(
          steps: i.steps,
          acKw: i.acKw,
          plan: i.plan,
          day: dec,
          someoneHome: true,
          boiler: profile,
          boilerAtNight: true);
      expect(loads, isNotEmpty);
      final plain = simulateBatteryDay(_big, i,
          startKwh: 6, startFrom: BatteryStart.carried);
      final withBoiler = simulateBatteryDay(_big, i,
          startKwh: 6, startFrom: BatteryStart.carried, loads: loads);
      expect(plain.untilMorning, isTrue);
      expect(withBoiler.eveningHours, lessThan(plain.eveningHours));
    });

    test('battery-5: an away evening takes the away base load', () {
      final home = simulateBatteryDay(_big, _input(d, 3.0),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      final away = simulateBatteryDay(_big, _input(d, 3.0, someoneHome: false),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(away.houseEveningKwh, lessThan(home.houseEveningKwh));
    });
  });

  group('access', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));

    // access-1 and access-2 pinned the extended trial (a grey last day
    // already extended; the warning before the 60-day cap). Since 28
    // November 2026 there is no extension (internal notes): a grey
    // trial ends on day 21 and warns in its last two days.
    test('access-1/2: a grey trial warns on its last calendar days', () {
      final start = placeToUtc(DateTime(2027, 3, 1, 9));
      final a = Access(
          trialStartUtc: start,
          purchased: false,
          usableSince: '2027-03-01',
          usableDays: const {'2027-03-01'});
      final now = placeToUtc(DateTime(2027, 3, 21, 20));
      withClock(Clock.fixed(now), () {
        expect(a.trialDaysLeft(now), 1);
        expect(a.trialEndingSoon(now), isTrue);
        expect(a.lockAtUtc, start.add(const Duration(days: 21)));
      });
      final early = placeToUtc(DateTime(2027, 3, 14, 20));
      withClock(Clock.fixed(early), () {
        expect(a.trialEndingSoon(early), isFalse);
      });
    });

    test('access-3: store can sell again after a long while: a new trial', () {
      final t0 = placeToUtc(DateTime(2027, 3, 1, 9));
      var s = nextAccess(const AccessState.empty(), const AppStart('2027-03-01'),
          nowUtc: t0, nothingToLock: false);
      s = nextAccess(s, const StoreCannotSell(true),
          nowUtc: t0, nothingToLock: false);
      final t70 = t0.add(const Duration(days: 70));
      s = nextAccess(s, const StoreCannotSell(false),
          nowUtc: t70, nothingToLock: false);
      final a = Access.fromState(s);
      withClock(Clock.fixed(t70), () {
        expect(a.unlocked(t70), isTrue);
        expect(a.trialDaysLeft(t70), Access.trialDays);
      });
      // Again "false": nothing changes (no new trial at every start).
      final t71 = t70.add(const Duration(days: 1));
      final again = nextAccess(s, const StoreCannotSell(false),
          nowUtc: t71, nothingToLock: false);
      expect(again.trialStart, s.trialStart);
      // Bought: untouched.
      final bought = nextAccess(
          nextAccess(s.put(AccessState.cannotSellF, true), const Bought(true),
              nowUtc: t71, nothingToLock: false),
          const StoreCannotSell(false),
          nowUtc: t71,
          nothingToLock: false);
      expect(bought.trialStart, s.trialStart);
    });

    test('access-3: a short "cannot sell" keeps the trial and its days; '
        'an ended trial stays ended', () {
      final t0 = placeToUtc(DateTime(2027, 3, 1, 9));
      var s = nextAccess(const AccessState.empty(), const AppStart('2027-03-01'),
          nowUtc: t0, nothingToLock: false);
      s = s.put(AccessState.usableDaysF, ['2027-03-02', '2027-03-05']);
      final d14 = t0.add(const Duration(days: 14));
      final days = Access.fromState(s).trialDaysLeft(d14);
      var f = nextAccess(s, const StoreCannotSell(true),
          nowUtc: d14, nothingToLock: false);
      final later = d14.add(const Duration(minutes: 1));
      f = nextAccess(f, const StoreCannotSell(false),
          nowUtc: later, nothingToLock: false);
      expect(f.cannotSell, isFalse);
      expect(f.usableDays, s.usableDays);
      withClock(Clock.fixed(later), () {
        expect(Access.fromState(f).trialDaysLeft(later), days);
      });
      // Ended at day 21; "cannot sell" on day 40, then sells again.
      final d40 = t0.add(const Duration(days: 40));
      var e = nextAccess(s, const StoreCannotSell(true),
          nowUtc: d40, nothingToLock: false);
      final d41 = d40.add(const Duration(days: 1));
      e = nextAccess(e, const StoreCannotSell(false),
          nowUtc: d41, nothingToLock: false);
      expect(e.trialStart, s.trialStart);
      withClock(Clock.fixed(d41), () {
        expect(Access.fromState(e).unlocked(d41), isFalse);
      });
    });
  });
}
