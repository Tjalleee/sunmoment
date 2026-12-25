// A second moment that respects the appliance's own end time and the
// laundry, price noise in yen, and a car in a weekend that is cheap all day.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/also_good.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/l10n/strings.dart';

DateTime _at(int h, [int m = 0]) => placeDateUtc(2027, 4, 10, h, m);

DayPlan _plan(List<Appliance> apps, {double kw = 3}) => buildDayPlan(
    steps: [
      for (var h = 0; h < 24; h++)
        WeatherStep(
            startUtc: _at(h),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 10,
            windMs: 3)
    ],
    acKw: [for (var h = 0; h < 24; h++) h >= 9 && h < 18 ? kw : 0.0],
    appliances: apps,
    someoneHome: true);

List<PriceHour> _prices(double Function(int h) price,
        {double scale = 1, PriceRank Function(int h)? rank}) =>
    [
      for (var h = 0; h < 48; h++)
        PriceHour(
            startUtc: _at(h),
            endUtc: _at(h + 1),
            mean: price(h % 24),
            rank: rank?.call(h % 24) ?? PriceRank.cheap,
            spreadScale: scale)
    ];

void main() {
  usePlaceZone('Europe/Amsterdam');
  setUp(() => usePlaceZone('Europe/Amsterdam'));

  final washer = Appliance.washer.copyWith(timerKind: TimerKind.none);
  final early = _at(7);

  group('a second moment on the sun', () {
    test('never past the own end time', () {
      final free = _plan([washer]);
      final by = _plan([washer.copyWith(readyBy: const Duration(hours: 13))]);
      expect(by.runs.single.startUtc, free.runs.single.startUtc);
      bool late(DateTime? t) =>
          t != null && t.add(washer.programDuration).isAfter(_at(13));
      expect(late(wideSunStretch(free, free.runs.single, notBeforeUtc: early)!.lastUtc),
          isTrue);
      expect(
          late(wideSunStretch(by, by.runs.single, notBeforeUtc: early)?.lastUtc),
          isFalse);
      expect(
          late(alsoGoodOnSun(by, by.runs.single, notBeforeUtc: early)?.startUtc),
          isFalse);
      QuickAnswers quick(DayPlan p) => quickAnswersOnSun(p, p.runs.single,
          nowUtc: early, notBeforeUtc: early)!;
      expect(late(quick(free).latestGoodUtc), isTrue);
      expect(late(quick(by).latestGoodUtc), isFalse);
    });

    test('the dryer is not sent hours after the wash is done', () {
      final p = _plan([washer, Appliance.dryer], kw: 5);
      final dry = p.runs.firstWhere((r) => r.appliance.id == 'wasdroger');
      final wash = p.runs.firstWhere((r) => r.appliance.id == 'wasmachine');
      final last = quickAnswersOnSun(p, dry, nowUtc: early, notBeforeUtc: early)!
          .latestGoodUtc!;
      expect(last.isAfter(washerDoneAt(wash).add(kMaxWetLaundryWait)), isFalse);
    });
  });

  group('a second moment on the price', () {
    test('never past the own end time, nor before the laundry is there', () {
      final hours = _prices((h) => h == 10 ? 10 : 11);
      final free =
          alsoGoodOnPrice(hours, washer, _at(10), notBeforeUtc: _at(9));
      expect(free, isNotNull);
      expect(
          alsoGoodOnPrice(
              hours, washer.copyWith(readyBy: const Duration(hours: 12)), _at(10),
              notBeforeUtc: _at(9)),
          isNull);
      // The dryer is planned at 12:00: the wash cannot be at that time.
      expect(
          alsoGoodOnPrice(hours, washer, _at(10),
              notBeforeUtc: _at(9),
              others: [PlannedRun(appliance: Appliance.dryer, startUtc: _at(12))]),
          isNull);
    });

    test('yen: the margin is in the prices\' own unit', () {
      double price(int h) => h < 12 ? 1000 : 1000 + kFlatDaySpread * 50;
      expect(
          alsoGoodOnPrice(_prices(price), washer, _at(10), notBeforeUtc: _at(10)),
          isNull);
      expect(
          alsoGoodOnPrice(_prices(price, scale: 100), washer, _at(10),
              notBeforeUtc: _at(10)),
          isNotNull);
    });
  });

  group('the car', () {
    test('yen: price noise gives no moment, as for the appliances', () {
      EvCheapAdvice? charge(double scale) => evCheapAdvice(
          slots: _prices((h) => 1000 + h * 10,
              scale: scale, rank: (_) => PriceRank.normal),
          nowUtc: _at(20),
          readyByUtc: _at(31),
          need: const Duration(hours: 3));
      expect(charge(1), isNotNull);
      expect(charge(100), isNull);
    });

    test('cheap all day: said as such, a night keeps its hours', () {
      // Cheap until the next evening, dear after it.
      final cheap = _prices((_) => 10), dear = _prices((_) => 100,
          rank: (_) => PriceRank.normal);
      final all = [...cheap.take(40), ...dear.skip(40)];
      final night = _prices((h) => h >= 22 || h < 7 ? 10 : 100,
          rank: (h) => h >= 22 || h < 7 ? PriceRank.cheap : PriceRank.normal);
      bool allAlong(List<PriceHour> slots, int now) {
        final a = evCheapAdvice(
            slots: slots, nowUtc: _at(now), readyByUtc: _at(31))!;
        return evCheapAllAlong(slots, a,
            nowUtc: _at(now), readyByUtc: _at(31));
      }

      expect(allAlong(all, 9), isTrue);
      expect(allAlong(all, 23), isFalse);
      expect(allAlong(night, 9), isFalse);
      expect(allAlong(night, 23), isFalse);
    });

    test('every language names the hour it ends', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.autoGoedkoopHeleTijd('07:00'), contains('07:00'),
            reason: l.name);
      }
      useLanguage(AppLanguage.nl);
    });
  });
}
