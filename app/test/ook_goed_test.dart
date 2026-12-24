// alsogood1 (V4 "Ook goed: 13:30", kAlsoGood): the second good start
// under the day's main advice (core/also_good.dart) and its one line on
// the day's card (DayHero).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/also_good.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_en.dart';
import 'package:sunmoment/l10n/strings_nl.dart';
import 'package:sunmoment/ui/today/day_cards.dart';
import 'package:sunmoment/ui/today/tariff_day.dart';
import 'package:sunmoment/ui/today/today_model.dart';

const lat = 52.1, lon = 5.1;

/// A spring day in Utrecht, per hour (UTC 04–21), with [ghiAt] per UTC
/// hour.
List<WeatherStep> springDay(double Function(int h) ghiAt) => [
  for (var h = 4; h < 22; h++)
    WeatherStep(
      startUtc: DateTime.utc(2027, 4, 10, h),
      duration: const Duration(hours: 1),
      ghi: ghiAt(h),
      dni: ghiAt(h) * 1.1,
      dhi: ghiAt(h) * 0.25,
      temperatureC: 15,
      windMs: 3,
    ),
];

final bigRoof = PvSystem(
  planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 6)],
);

DayPlan planFor(
  List<WeatherStep> steps,
  List<Appliance> appliances, {
  PvSystem? system,
}) => buildDayPlan(
  steps: steps,
  acKw: acPowerSeries(system ?? bigRoof, steps, lat, lon),
  appliances: appliances,
  someoneHome: true,
);

/// The sun share of [run] at [t] as [alsoGoodOnSun] counts it.
double shareOf(DayPlan plan, PlannedRun run, DateTime t) =>
    sunShareAfter(run.appliance, t, plan.gain!.sun, [
      for (final r in plan.runs)
        if (r.appliance.id != run.appliance.id) r,
    ]);

/// A price hour on the town's clock of 10 April 2027.
PriceHour hourAt(int h, double mean, PriceRank rank) => PriceHour(
  startUtc: placeDateUtc(2027, 4, 10, h),
  endUtc: placeDateUtc(2027, 4, 10, h + 1),
  mean: mean,
  rank: rank,
);

void main() {
  // Group U: also while main() runs: the groups below build their hours
  // (placeDateUtc) before any setUp, on the machine's clock otherwise
  // (in Auckland the price line found nothing).
  usePlaceZone('Europe/Amsterdam');
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('alsoGoodOnSun', () {
    final early = DateTime.utc(2027, 4, 10, 4);

    test('a long sunny day: a second start, apart and almost as good', () {
      final plan = planFor(
        springDay((h) => h >= 7 && h <= 16 ? 750.0 : 0.0),
        const [Appliance.washer],
      );
      expect(plan.runs, hasLength(1));
      final run = plan.runs.single;
      final found = alsoGoodOnSun(plan, run, notBeforeUtc: early);
      expect(found, isNotNull);
      expect(found!.applianceId, Appliance.washer.id);
      expect(
        found.startUtc.difference(run.startUtc).abs(),
        greaterThanOrEqualTo(kAlsoGoodMinApart),
      );
      expect(placeFields(found.startUtc).minute % 30, 0);
      final best = shareOf(plan, run, run.startUtc);
      final also = shareOf(plan, run, found.startUtc);
      expect(also, greaterThanOrEqualTo(kAlsoGoodMinSunShare));
      expect(also, greaterThanOrEqualTo(best - kAlsoGoodSunMargin));
      // Same day on the town's clock.
      expect(
        sameDate(placeFields(found.startUtc), placeFields(run.startUtc)),
        isTrue,
      );
    });

    test('a short sunny spell: no second moment', () {
      final plan = planFor(
        springDay((h) => h >= 11 && h <= 12 ? 750.0 : 0.0),
        const [Appliance.washer],
      );
      expect(plan.runs, isNotEmpty);
      expect(alsoGoodOnSun(plan, plan.runs.first, notBeforeUtc: early), isNull);
    });

    test('a grey day: nothing', () {
      final plan = planFor(springDay((h) => 40.0), const [Appliance.washer]);
      expect(plan.runs, isEmpty);
      final run = PlannedRun(
        appliance: Appliance.washer,
        startUtc: DateTime.utc(2027, 4, 10, 11),
      );
      expect(alsoGoodOnSun(plan, run, notBeforeUtc: early), isNull);
    });

    test('late in the day: no second moment left', () {
      final plan = planFor(
        springDay((h) => h >= 7 && h <= 16 ? 750.0 : 0.0),
        const [Appliance.washer],
      );
      final run = plan.runs.single;
      expect(
        alsoGoodOnSun(plan, run, notBeforeUtc: DateTime.utc(2027, 4, 10, 17)),
        isNull,
      );
    });

    test('the washing machine stays before the dryer', () {
      final plan = planFor(
        springDay((h) => h >= 6 && h <= 17 ? 800.0 : 0.0),
        const [Appliance.washer, Appliance.dryer],
      );
      final washer = plan.runs.where(
        (r) => r.appliance.id == Appliance.washer.id,
      );
      final dryer = plan.runs.where(
        (r) => r.appliance.id == Appliance.dryer.id,
      );
      expect(washer, isNotEmpty);
      expect(dryer, isNotEmpty);
      final found = alsoGoodOnSun(plan, washer.first, notBeforeUtc: early);
      // The washer starts early with the dryer after it: a second start
      // two hours away would run into the dryer.
      expect(found, isNull);
      final forDryer = alsoGoodOnSun(plan, dryer.first, notBeforeUtc: early);
      expect(forDryer, isNotNull);
      expect(!forDryer!.startUtc.isBefore(washer.first.endUtc), isTrue);
    });
  });

  group('alsoGoodOnPrice', () {
    // Cheap from 10:00 to 17:00 on the town's clock, normal otherwise.
    List<PriceHour> day({double Function(int h)? price}) => [
      for (var h = 0; h < 24; h++)
        h >= 10 && h < 17
            ? hourAt(h, price?.call(h) ?? 20, PriceRank.cheap)
            : hourAt(h, 90, PriceRank.normal),
    ];
    final from = placeDateUtc(2027, 4, 10, 6);

    test('a long cheap stretch: a second start in cheap hours', () {
      final hours = day(price: (h) => h == 10 ? 18 : 20);
      final best = placeDateUtc(2027, 4, 10, 10);
      final found = alsoGoodOnPrice(
        hours,
        Appliance.washer,
        best,
        notBeforeUtc: from,
      );
      expect(found, isNotNull);
      expect(
        found!.startUtc.difference(best),
        greaterThanOrEqualTo(kAlsoGoodMinApart),
      );
      // Wholly inside the cheap hours.
      expect(
        !found.startUtc
            .add(Appliance.washer.programDuration)
            .isAfter(placeDateUtc(2027, 4, 10, 17)),
        isTrue,
      );
    });

    test('a short cheap stretch: nothing', () {
      final hours = [
        for (var h = 0; h < 24; h++)
          h >= 12 && h < 14
              ? hourAt(h, 20, PriceRank.cheap)
              : hourAt(h, 90, PriceRank.normal),
      ];
      expect(
        alsoGoodOnPrice(
          hours,
          Appliance.washer,
          placeDateUtc(2027, 4, 10, 12),
          notBeforeUtc: from,
        ),
        isNull,
      );
    });

    test('cheap but clearly dearer than the best: nothing', () {
      // Every other cheap hour is 10 EUR/MWh dearer than 10–12.
      final hours = day(
        price: (h) => h < 12 ? 10 : 10 + kAlsoGoodPriceMargin * 2,
      );
      expect(
        alsoGoodOnPrice(
          hours,
          Appliance.washer,
          placeDateUtc(2027, 4, 10, 10),
          notBeforeUtc: from,
        ),
        isNull,
      );
    });

    test('not in the quiet hours', () {
      final hours = day();
      final best = placeDateUtc(2027, 4, 10, 10);
      final found = alsoGoodOnPrice(
        hours,
        Appliance.washer,
        best,
        notBeforeUtc: from,
        quiet: const QuietHours(12, 23),
      );
      expect(found, isNull);
    });

    test('P057-1: the dryer ends by 22:00, as the main price plan', () {
      // Cheap 16:00–23:00, cheapest in the evening.
      final hours = [
        for (var h = 0; h < 24; h++)
          h >= 16 && h < 23
              ? hourAt(h, h >= 20 ? 15 : 20, PriceRank.cheap)
              : hourAt(h, 90, PriceRank.normal),
      ];
      final found = alsoGoodOnPrice(
        hours,
        Appliance.dryer,
        placeDateUtc(2027, 4, 10, 16),
        notBeforeUtc: from,
      );
      expect(found, isNotNull);
      final end = placeTime(found!.startUtc.add(Appliance.dryer.programDuration));
      expect(end.hour * 60 + end.minute, lessThanOrEqualTo(22 * 60));
      // The washer has no such limit.
      final washer = alsoGoodOnPrice(
        hours,
        Appliance.washer,
        placeDateUtc(2027, 4, 10, 16),
        notBeforeUtc: from,
      );
      expect(placeTime(washer!.startUtc).hour, greaterThanOrEqualTo(20));
    });
  });

  group('the price line on Today', () {
    final day = DateTime(2027, 4, 10);
    final hours = [
      for (var h = 0; h < 24; h++)
        h >= 10 && h < 17
            ? hourAt(h, 20, PriceRank.cheap)
            : hourAt(h, 90, PriceRank.normal),
    ];
    final best = placeDateUtc(2027, 4, 10, 10);
    final runs = [
      CheapRun(
        const ['vaatwasser'],
        best,
        best.add(Appliance.dishwasher.programDuration),
      ),
    ];
    final now = placeDateUtc(2027, 4, 10, 9, 45);
    tearDown(() => alsoGoodEnabled = kAlsoGood);

    test('"Ook goed: …" with the flag on, nothing with it off', () {
      final s = Settings(placeName: 'Utrecht', lat: lat, lon: lon);
      alsoGoodEnabled = true;
      final line = alsoGoodOnPriceLine(
        s,
        day,
        Appliance.dishwasher,
        runs,
        hours,
        now,
      );
      expect(line, startsWith('Ook goed: starten om '));
      alsoGoodEnabled = false;
      expect(
        alsoGoodOnPriceLine(s, day, Appliance.dishwasher, runs, hours, now),
        isNull,
      );
    });

    test('a run tonight: nothing (same day only)', () {
      final s = Settings(placeName: 'Utrecht', lat: lat, lon: lon);
      alsoGoodEnabled = true;
      final tonight = [
        CheapRun(
          const ['vaatwasser'],
          best,
          best.add(Appliance.dishwasher.programDuration),
          overnight: true,
        ),
      ];
      expect(
        alsoGoodOnPriceLine(s, day, Appliance.dishwasher, tonight, hours, now),
        isNull,
      );
    });
  });

  group('DayHero line', () {
    DayData sunny() {
      final steps = springDay((h) => h >= 7 && h <= 16 ? 750.0 : 0.0);
      final ac = acPowerSeries(bigRoof, steps, lat, lon);
      return DayData(
        DateTime(2027, 4, 10),
        steps,
        ac,
        buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: const [Appliance.washer],
          someoneHome: true,
        ),
        null,
      );
    }

    Future<void> pumpHero(
      WidgetTester t, {
      String? also,
      double scale = 1,
    }) async {
      await t.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: const Size(360, 800),
              textScaler: TextScaler.linear(scale),
            ),
            child: Scaffold(
              body: SingleChildScrollView(
                child: DayHero(
                  data: sunny(),
                  act: const HeroAct(
                    applianceId: 'washer',
                    act: 'zet de timer op 4 uur',
                    after: 'Klaar rond 13:40.',
                  ),
                  also: also,
                ),
              ),
            ),
          ),
        ),
      );
    }

    tearDown(() => S = const StringsNl());

    testWidgets('one calm line under the advice', (t) async {
      await pumpHero(t, also: S.ookGoed('15:30'));
      expect(find.byKey(const ValueKey('ook_goed')), findsOneWidget);
      expect(find.text('Ook goed: starten om 15:30'), findsOneWidget);
      // Under the act, one line.
      final act = t.getRect(find.byKey(const ValueKey('hero_act')));
      final line = t.getRect(find.byKey(const ValueKey('ook_goed')));
      expect(line.top, greaterThan(act.bottom));
      expect(t.takeException(), isNull);
    });

    testWidgets('nothing without a second moment', (t) async {
      await pumpHero(t);
      expect(find.byKey(const ValueKey('ook_goed')), findsNothing);
    });

    testWidgets('large letters: no overflow', (t) async {
      S = const StringsEn();
      await pumpHero(
        t,
        also: S.ookGoedVoor(S.applianceName('washer'), '15:30'),
        scale: 2.0,
      );
      expect(find.byKey(const ValueKey('ook_goed')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  // The time is a START time (core/also_good.dart gives startUtc), shown
  // under "Klaar rond 11:30": the words must not read as a ready time.
  group('the line says it is a start time', () {
    tearDown(() => useLanguage(AppLanguage.nl));

    test('Dutch and English', () {
      useLanguage(AppLanguage.nl);
      expect(S.ookGoed('11:00'), 'Ook goed: starten om 11:00');
      expect(S.ookGoedVoor('Wasmachine', '11:00'),
          'Wasmachine: ook goed om 11:00 te starten');
      useLanguage(AppLanguage.en);
      expect(S.ookGoed('11:00'), 'Also good: start at 11:00');
      expect(S.ookGoedVoor('Washing machine', '11:00'),
          'Washing machine: also good to start at 11:00');
    });

    test('every language: the time and the appliance, short, no full stop',
        () {
      final seen = <String>{};
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final one = S.ookGoed('11:00');
        final two = S.ookGoedVoor('X', '11:00');
        expect(one, contains('11:00'), reason: l.name);
        expect(two, contains('11:00'), reason: l.name);
        expect(two, contains('X'), reason: l.name);
        expect(one.length, lessThan(45), reason: '${l.name}: $one');
        expect(one.endsWith('.'), isFalse, reason: l.name);
        expect(two.endsWith('.'), isFalse, reason: l.name);
        // More than the bare time after the colon: a word for "start".
        expect(one.split(RegExp(r'[:：]')).last.trim(), isNot('11:00'),
            reason: l.name);
        seen.add(one);
      }
      // Portugal and Brazil may share words; the rest is its own.
      expect(seen.length, greaterThanOrEqualTo(AppLanguage.values.length - 1));
    });
  });
}
