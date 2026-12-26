// The starts of a day by the money of the own sun and the price together,
// and a timer in steps of hours beside a second machine.
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/money_starts.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';

final _day = DateTime(2027, 6, 17);
DateTime _at(int h, [int m = 0]) => placeToUtc(DateTime(2027, 6, 17, h, m));

/// A June day with [clear] of the clear sky's sun in each hour.
List<WeatherStep> _sky(double Function(int hour) clear) => [
      for (var h = 0; h < 24; h++)
        () {
          final ghi = max(0.0, sin((h + .5 - 5.5) / 16 * pi)) * 850 * clear(h);
          return WeatherStep(
              startUtc: _at(h),
              duration: const Duration(hours: 1),
              ghi: ghi,
              dni: ghi * .5,
              dhi: ghi * .4,
              temperatureC: 18,
              windMs: 2);
        }()
    ];

/// A free midday, 11:00 to 14:00, and 0.35 in the other hours.
Settings _free({int panels = 4, bool dryer = true, int step = 60}) => Settings(
      placeName: 'x',
      country: Country.world,
      placeCc: 'AU',
      placeAdm: 'AU-NSW',
      placeTz: 'Europe/Amsterdam',
      lat: 52.1,
      lon: 5.1,
      hasPanels: panels > 0,
      panels: panels == 0 ? 10 : panels,
      applianceIds: {'wasmachine', 'vaatwasser', if (dryer) 'wasdroger'},
      contract: const Contract(
          kind: ContractKind.timeOfUse,
          preset: 'au_sharer_nsw',
          currency: 'AUD',
          price: .35),
      ownTariff: const OwnTariff(price: .35, export: .04, currency: 'AUD'),
      washerTimerKind: TimerKind.readyIn,
      washerTimerStepMinutes: step,
      timerMaxAheadHours: 24,
      dryerTimerKind: TimerKind.readyIn,
      dryerTimerStepMinutes: step,
      dryerMaxAheadHours: 24,
      someoneHome: true,
    );

/// One price all day.
Settings _one() => Settings(
      placeName: 'x',
      country: Country.nl,
      lat: 52.1,
      lon: 5.1,
      panels: 10,
      applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
      contract: const Contract(kind: ContractKind.single),
      ownTariff: const OwnTariff(price: .25, export: .05, currency: 'EUR'),
      someoneHome: true,
    );

DayPlan _plan(Settings s, List<WeatherStep> sky) =>
    planDay(s, {_day: sky}, _day).plan;

double _freeKwh(DayPlan p) {
  var sum = 0.0;
  for (final r in p.runs) {
    final load = runLoadPer5Min(r.appliance);
    for (final (i, kw) in load.indexed) {
      final t = placeFields(r.startUtc.add(Duration(minutes: 5 * i)));
      if (t.hour >= 11 && t.hour < 14) sum += kw / 12;
    }
  }
  return sum;
}

void main() {
  T at<T>(T Function() f) => withClock(Clock.fixed(_at(7, 15)), f);
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    debugNoMoneyStarts = false;
    debugCoarseTimersApart = false;
  });

  test('a free midday on a sunny day: the machines go into it', () {
    at(() {
      final sky = _sky((_) => .9);
      debugNoMoneyStarts = true;
      final sun = _plan(_free(), sky);
      debugNoMoneyStarts = false;
      final money = _plan(_free(), sky);
      expect(sun.windowStartUtc, isNotNull);
      expect(sun.cheapest, isEmpty);
      expect(_freeKwh(money), greaterThan(_freeKwh(sun) + .5));
      expect(money.cheapest, isNotEmpty);
      // The rules of the plan on the sun still hold.
      final byId = {for (final r in money.runs) r.appliance.id: r};
      final wash = byId['wasmachine']!, dry = byId['wasdroger']!;
      expect(dry.startUtc.isBefore(washerDoneAt(wash)), isFalse);
      expect(
          dry.startUtc
              .isAfter(washerDoneAt(wash).add(kMaxWetLaundryWait)),
          isFalse);
      for (var i = 1; i < money.runs.length; i++) {
        expect(
            money.runs[i].startUtc.isBefore(nextStartAfter(money.runs[i - 1])),
            isFalse);
      }
      // The row says why.
      final rows = PlanRows.of(
          plan: money,
          runs: runViews(money, _at(7, 15)),
          nowUtc: _at(7, 15),
          today: true);
      expect([for (final r in rows.rows) if (r.sunAndPrice) r.applianceId],
          unorderedEquals(money.cheapest));
    });
  });

  test('the advice of before stays while it costs about the same', () {
    at(() {
      final s = _free();
      final first = _plan(s, _sky((_) => .9));
      final again = planDay(s, {_day: _sky((h) => h.isEven ? .88 : .91)}, _day)
          .plan;
      final kept = withCheapestStarts(again,
          steps: _sky((h) => h.isEven ? .88 : .91),
          acKw: planDay(s, {_day: _sky((h) => h.isEven ? .88 : .91)}, _day)
              .acKw,
          appliances: s.toAppliances(),
          someoneHome: true,
          rates: moneyRatesFor(s, _day)!,
          earliestUtc: _at(7, 45),
          keep: PlanAnchor.of(first));
      expect([for (final r in kept.runs) (r.appliance.id, r.startUtc)],
          [for (final r in first.runs) (r.appliance.id, r.startUtc)]);
    });
  });

  test('one price, clouds that move: the dryer gets a place in the sun', () {
    at(() {
      // Sun from nine to three, a cloud at noon.
      final sky = _sky((h) => h < 9 || h >= 15
          ? .1
          : h == 12
              ? .25
              : .95);
      debugNoMoneyStarts = true;
      final before = _plan(_one(), sky);
      debugNoMoneyStarts = false;
      final after = _plan(_one(), sky);
      double kwh(DayPlan p) => p.runs.fold(
          0.0,
          (a, r) =>
              a +
              planRunKwh(r.appliance) *
                  sunShareAfter(r.appliance, r.startUtc, p.gain!.sun,
                      earlierRuns(p.runs, r.appliance.id, r.startUtc),
                      refit: true));
      expect(kwh(after), greaterThan(kwh(before) + .3));
      // One price: nothing about the price under it.
      expect(after.cheapest, isEmpty);
    });
  });

  test('no money that depends on the moment: the plan of the sun', () {
    at(() {
      MoneyRates? of(void Function(Settings s) change) {
        final s = _free();
        change(s);
        return moneyRatesFor(s, _day);
      }

      expect(of((_) {}), isNotNull);
      expect(of((s) => s.hasPanels = false), isNull);
      expect(of((s) => s.battery = BatteryKind.home), isNull);
      expect(of((s) => s.ownTariff = null), isNull,
          reason: 'the feed-in price is not known');
      expect(
          of((s) => s.ownTariff = const OwnTariff(
              price: .35, export: .04, netMetering: true, currency: 'AUD')),
          isNull);
    });
  });

  test('a timer in steps of three hours: the second machine stays free', () {
    at(() {
      List<DateTime> starts() => [
            for (final r in pricePlan(
                    _free(panels: 0, dryer: false, step: 180), _day,
                    nowUtc: _at(7, 15), isToday: true)!
                .runs)
              for (final _ in r.applianceIds) r.startUtc
          ];
      debugCoarseTimersApart = true;
      expect(starts().any((t) => t.isBefore(_at(10))), isTrue);
      debugCoarseTimersApart = false;
      final now = starts();
      expect(now, hasLength(2));
      for (final t in now) {
        expect(t.isBefore(_at(11)), isFalse);
        expect(t.isBefore(_at(14)), isTrue);
      }
    });
  });

  test('where two at once cost money, that timer keeps them apart', () {
    at(() {
      List<DateTime> starts(double? limit) => [
            for (final r in pricePlan(
                    _free(panels: 0, dryer: false, step: 180)
                      ..powerLimitKw = limit,
                    _day,
                    nowUtc: _at(7, 15),
                    isToday: true)!
                .runs)
              r.startUtc
          ];
      final free = starts(null), limited = starts(5);
      debugCoarseTimersApart = true;
      expect(limited, starts(5));
      expect(limited, isNot(free));
    });
  });

  test('nobody home that day: the plan of the sun stays', () {
    at(() {
      final sky = _sky((_) => .9);
      final s = _free()..someoneHome = false;
      final plan = _plan(s, sky);
      debugNoMoneyStarts = true;
      expect([for (final r in plan.runs) r.startUtc],
          [for (final r in _plan(s, sky).runs) r.startUtc]);
    });
  });

  test('a timer in steps of three hours knows the money of its steps', () {
    at(() {
      final plan = _plan(_free(step: 180),
          _sky((h) => h >= 11 && h < 14 ? .9 : .95));
      final dry =
          plan.runs.firstWhere((r) => r.appliance.id == 'wasdroger');
      // A step later misses the free hours, a step earlier gets a part.
      final worth = dry.stepWorth!;
      const step = Duration(hours: 3);
      expect(worth.at(dry.startUtc), greaterThan(1));
      expect(worth.at(dry.startUtc.subtract(step)),
          greaterThan(worth.at(dry.startUtc.add(step)) + 1));
    });
  });

  test('the line under it in every language', () {
    addTearDown(() => useLanguage(AppLanguage.nl));
    final seen = <String>{};
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.bwZonEnPrijs.trim(), isNotEmpty, reason: '$l');
      seen.add(S.bwZonEnPrijs);
    }
    expect(seen.length, greaterThan(20));
  });
}
