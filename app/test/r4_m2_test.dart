// r4-m2 (review 4): roof parts with their own tilt and direction (owner,
// 9 November 2026), a heat pump for heating as a daytime load (#35), the
// planner's O(1) step lookup and planning off the UI isolate (#40), and
// the evening message without panels about a cheap night (#43).
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/step_index.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/week_ahead.dart' show kOutlookDays;
import 'package:sunmoment/data/brightsky.dart'
    show WeatherUnavailable, groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart' show priceFilesUrl;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/setup_fields.dart';

import 'acties_2710_test.dart' as acties;

const lat = 52.1, lon = 5.1;

Future<List<WeatherStep>> weather(DateTime firstDayUtc,
        {int days = 3, List<double> clouds = const [1.0, 0.6, 0.3]}) =>
    FakeWeatherSource(firstDayUtc: firstDayUtc, cloudFactorPerDay: clouds)
        .forecast(latitude: lat, longitude: lon, days: days);

Settings home({List<RoofPart>? parts}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: lat,
    lon: lon,
    panels: parts == null ? 10 : parts.fold(0, (s, p) => s + p.panels),
    roofParts: parts);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
  });

  group('roof parts with their own tilt and direction (owner, 9 Nov)', () {
    const flatSouth = RoofPlane(azimuthDeg: 180, tiltDeg: 3, kwp: 2.0);
    const tiltedNorth = RoofPlane(azimuthDeg: 0, tiltDeg: 35, kwp: 2.15);

    test('flat south + tilted north is the sum of the two parts', () async {
      final steps = await weather(DateTime.utc(2027, 6, 14));
      final both = acPowerSeries(
          const PvSystem(planes: [flatSouth, tiltedNorth]), steps, lat, lon);
      final south =
          acPowerSeries(const PvSystem(planes: [flatSouth]), steps, lat, lon);
      final north =
          acPowerSeries(const PvSystem(planes: [tiltedNorth]), steps, lat, lon);
      for (var i = 0; i < steps.length; i++) {
        expect(both[i], closeTo(south[i] + north[i], 1e-9));
      }
      final year = typicalYearKwh(
          const PvSystem(planes: [flatSouth, tiltedNorth]), lat, lon);
      final parts =
          typicalYearKwh(const PvSystem(planes: [flatSouth]), lat, lon) +
              typicalYearKwh(const PvSystem(planes: [tiltedNorth]), lat, lon);
      expect(year, closeTo(parts, 1e-6 * parts));
      // Each part with its own tilt: tilted to the north gives less per
      // kWp than lying flat in the same town, and the south flat less than
      // the south tilted.
      final perKwpNorth = typicalYearKwh(
              const PvSystem(planes: [tiltedNorth]), lat, lon) /
          tiltedNorth.kwp;
      final perKwpFlat = typicalYearKwh(
              const PvSystem(planes: [flatSouth]), lat, lon) /
          flatSouth.kwp;
      final perKwpSouth35 = typicalYearKwh(
              const PvSystem(planes: [
                RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 1)
              ]),
              lat,
              lon);
      expect(perKwpNorth, lessThan(perKwpFlat));
      expect(perKwpFlat, lessThan(perKwpSouth35));
    });

    test('Settings: each part keeps its tilt, in the model, the cache key '
        'and the fingerprint', () {
      final s = home(parts: const [
        RoofPart(azimuthDeg: 180, tiltDeg: 3, panels: 5),
        RoofPart(azimuthDeg: 0, tiltDeg: 35, panels: 5),
      ]);
      final planes = s.toPvSystem().planes;
      expect([for (final p in planes) (p.azimuthDeg, p.tiltDeg)],
          [(180.0, 3.0), (0.0, 35.0)]);
      final other = home(parts: const [
        RoofPart(azimuthDeg: 180, tiltDeg: 12, panels: 5),
        RoofPart(azimuthDeg: 0, tiltDeg: 35, panels: 5),
      ]);
      expect(other.baselineFingerprint, isNot(s.baselineFingerprint));
      expect(other.expectedYearlyKwh(), isNot(s.expectedYearlyKwh()));
      // Kept through a save.
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.roofParts, s.roofParts);
    });

    test('a flat part splits into an east-west setup', () {
      const parts = [
        RoofPart(azimuthDeg: 180, tiltDeg: 12, panels: 9),
        RoofPart(azimuthDeg: 0, tiltDeg: 35, panels: 4),
      ];
      expect(RoofPartsEditor.splitsEastWest(parts, 0), isTrue);
      // Only a flat roof part.
      expect(RoofPartsEditor.splitsEastWest(parts, 1), isFalse);
      final split = RoofPartsEditor.eastWest(parts, 0);
      expect(split, const [
        RoofPart(azimuthDeg: 90, tiltDeg: 12, panels: 5),
        RoofPart(azimuthDeg: 270, tiltDeg: 12, panels: 4),
        RoofPart(azimuthDeg: 0, tiltDeg: 35, panels: 4),
      ]);
      // Already east-west, or no room for one more part.
      expect(RoofPartsEditor.splitsEastWest(split, 0), isFalse);
      expect(
          RoofPartsEditor.splitsEastWest(
              [...split, const RoofPart(azimuthDeg: 180, tiltDeg: 3, panels: 2)],
              3),
          isFalse);
    });

    testWidgets('the editor offers "Plat liggend" and the east-west split',
        (t) async {
      var parts = const [RoofPart(azimuthDeg: 180, tiltDeg: 35, panels: 8)];
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SingleChildScrollView(
              child: RoofPartsEditor(
                parts: parts,
                onChanged: (p) => setState(() => parts = p),
              ),
            ),
          ),
        ),
      ));
      expect(find.text(S.dakOostWest), findsNothing);
      await t.tap(find.text(S.dakPlatLiggend));
      await t.pump();
      expect(parts.single.tiltDeg, RoofTypeChips.lyingFlatTiltDeg);
      await t.ensureVisible(find.text(S.dakOostWest));
      await t.tap(find.text(S.dakOostWest));
      await t.pump();
      expect([for (final p in parts) p.azimuthDeg], [90.0, 270.0]);
      expect([for (final p in parts) p.panels], [4, 4]);
    });
  });

  group('a heat pump for heating (#35)', () {
    test('the month shape: winter 1, summer 0, mirrored in the south', () {
      expect(heatingMonthShare(1), 1.0);
      expect(heatingMonthShare(7), 0.0);
      expect(heatingMonthShare(7, southern: true), 1.0);
      expect(heatingMonthShare(1, southern: true), 0.0);
      for (var m = 1; m <= 12; m++) {
        expect(heatingMonthShare(m), inInclusiveRange(0, 1));
      }
    });

    test('stored only when set, and checked when read', () {
      final s = home();
      expect(s.toJson().containsKey('heatPumpKw'), isFalse);
      s.heatPumpKw = 2.0;
      expect(Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>).heatPumpKw,
          2.0);
      expect(
          Settings.fromJson({...s.toJson(), 'heatPumpKw': 99}).heatPumpKw,
          Settings.maxHeatPumpKw);
      expect(
          Settings.fromJson({...s.toJson(), 'heatPumpKw': 0.2}).heatPumpKw,
          Settings.minHeatPumpKw);
      expect(
          Settings.fromJson({...s.toJson(), 'heatPumpKw': -1}).heatPumpKw,
          isNull);
      // None, winter and summer.
      expect(home().heatingLoadKwOn(DateTime(2027, 1, 10)), 0);
      expect((home()..heatPumpKw = 2).heatingLoadKwOn(DateTime(2027, 1, 10)),
          2.0);
      expect((home()..heatPumpKw = 2).heatingLoadKwOn(DateTime(2027, 7, 10)),
          0.0);
    });

    test('in winter it takes the sun first: less surplus, never a better plan',
        () async {
      final day = DateTime(2027, 1, 12);
      final steps = await weather(DateTime.utc(2027, 1, 11),
          clouds: const [1.0, 1.0, 1.0]);
      final byDay = groupByLocalDay(steps);
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 1, 12, 6))),
          () async {
        final plain = home()..panels = 16;
        final without = planDay(plain, byDay, day);
        expect(plain.planContext().heatingLoadKw, 0);
        expect(without.plan.heatingKw, 0);
        final base = baseLoadKw(someoneHome: plain.someoneHome);
        final s1 = surplusSeries(without.acKw, someoneHome: true);

        final hp = home()
          ..panels = 16
          ..heatPumpKw = 1.5;
        final withHp = planDay(hp, byDay, day);
        final ctx = hp.planContext();
        expect(ctx.heatingLoadKw, 1.5);
        // R3-C (review 6, §8.6): the day's plan by the expected
        // temperature of that day, not by the month.
        final share = heatingTempShare(daytimeMeanTemp(byDay[day]!)!);
        expect(share, inExclusiveRange(0, 1));
        expect(withHp.plan.heatingKw, closeTo(1.5 * share, 1e-9));
        expect(ctx.baseLoadKwFor(someoneHome: hp.someoneHome), base + 1.5);
        // The roof's output itself is the same: only the surplus shrinks.
        expect(withHp.acKw, without.acKw);
        final s2 = surplusSeries(withHp.acKw,
            someoneHome: true, heatingKw: ctx.heatingLoadKw);
        for (var i = 0; i < s1.length; i++) {
          expect(s2[i], lessThanOrEqualTo(s1[i]));
        }
        double sum(List<double> v) => v.fold(0.0, (a, b) => a + b);
        expect(sum(s2), lessThan(sum(s1)));
        // R3-C (review 6, §8.6): the gain against an ordinary moment is
        // no longer compared: with the smaller load of a mild day (0.5 kW
        // at 12 °C, was 1.5 kW by the month) an ordinary moment loses
        // more sun than the window does, so the gain can be a little
        // higher. The surplus itself is always smaller (above, below).
        expect(withHp.plan.maxSurplusKw, lessThan(without.plan.maxSurplusKw));
        // Back to none: the plans are as before. Planning with the heat
        // pump left nothing behind (review 5, §8.2: no process global).
        expect(planDay(plain, byDay, day).plan.maxSurplusKw,
            without.plan.maxSurplusKw);
      });
    });
  });

  group('the planner, faster (#40)', () {
    test('the step lookup gives what a scan over all steps gives', () async {
      final even = await weather(DateTime.utc(2027, 6, 14));
      // Not even: a gap and a quarter-hour step.
      final odd = [
        ...even.take(10),
        ...even.skip(12).take(5),
        WeatherStep(
            startUtc: even[17].startUtc,
            duration: const Duration(minutes: 15),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 10,
            windMs: 1),
      ];
      int scan(List<WeatherStep> steps, DateTime t) {
        for (var i = 0; i < steps.length; i++) {
          final s = steps[i];
          if (!t.isBefore(s.startUtc) &&
              t.isBefore(s.startUtc.add(s.duration))) {
            return i;
          }
        }
        return -1;
      }

      for (final steps in [even, odd, const <WeatherStep>[]]) {
        final index = StepIndex(steps);
        final from = DateTime.utc(2027, 6, 13, 22);
        for (var m = 0; m < 60 * 24 * 4; m += 7) {
          final t = from.add(Duration(minutes: m, seconds: m % 60));
          expect(index.indexOf(t), scan(steps, t), reason: '$t');
        }
      }
    });

    test('a week of plans: the same plans off the UI isolate, and fast',
        () async {
      final today = DateTime(2027, 6, 14);
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2027, 6, 13),
              cloudFactorPerDay: const [1, 0.9, 0.6, 1, 0.3, 0.8, 1, 0.5, 1])
          .forecast(latitude: lat, longitude: lon, days: 9);
      final byDay = groupByLocalDay(steps);
      final s = home()..panels = 12;
      await withClock(Clock.fixed(placeToUtc(DateTime(2027, 6, 14, 6))),
          () async {
        final watch = Stopwatch()..start();
        const rounds = 5;
        late List<DayInputs> here;
        for (var r = 0; r < rounds; r++) {
          here = planDays(s, byDay, today);
        }
        watch.stop();
        // ignore: avoid_print
        print('planDays, ${kOutlookDays + 1} days: '
            '${(watch.elapsedMicroseconds / rounds / 1000).toStringAsFixed(1)}'
            ' ms per round (VM, debug)');
        // A generous bound: only a return to the old O(n²) scan in a slow
        // machine would come near it.
        expect(watch.elapsedMilliseconds / rounds, lessThan(1500));

        String describe(List<DayInputs> days) => [
              for (final d in days)
                ('${d.day} ${d.plan.verdict} ${d.plan.windowStartUtc} '
                    '${d.plan.windowEndUtc} '
                    '${[for (final r in d.plan.runs) '${r.appliance.id}@${r.startUtc}']} '
                    '${d.plan.gainKwh.toStringAsFixed(6)}')
            ].join('\n');
        expect(here.where((d) => d.plan.runs.isNotEmpty), isNotEmpty);
        final away = await planDaysInBackground(s, byDay, today, force: true);
        expect(describe(away), describe(here));
        // In a test it plans here by default (a widget test's fake clock
        // never hears from an isolate): the same again.
        expect(describe(await planDaysInBackground(s, byDay, today)),
            describe(here));
      });
    });

    test('the world pack: one cell picked on another core, the same', () async {
      final cells = <String, Object>{};
      for (var i = 200; i < 215; i++) {
        for (var j = 15; j < 25; j++) {
          cells['${i}_$j'] = {
            'b': List.filled(120, i + j),
            'd': List.filled(120, 20),
            't': List.filled(120, 80),
          };
        }
      }
      final body = jsonEncode({
        'v': 2,
        'res': 4,
        'run': '2026-10-23T00:00Z',
        'first': '2026-10-23T00:00Z',
        'hours': 120,
        'cells': cells,
      });
      expect(body.length, greaterThan(16 * 1024));
      final here = pickWorldCell(body, 52.1, 5.1);
      final away = await pickWorldCellInBackground(body, 52.1, 5.1, force: true);
      expect(jsonEncode(away), jsonEncode(here));
      // Its errors come back as they are.
      final bad = jsonEncode({'v': 9, 'cells': cells});
      await expectLater(pickWorldCellInBackground(bad, 52.1, 5.1, force: true),
          throwsA(isA<WeatherUnavailable>()));
    });
  });

  group('the evening message without panels (#43)', () {
    final day = DateTime(2027, 11, 3), next = DateTime(2027, 11, 4);
    DateTime wall(int h, [int d = 3]) => DateTime(2027, 11, d, h);

    // Hourly prices: the night 02–05 cheapest, the evening dear. [midday]:
    // tomorrow 12–15 cheaper than the night.
    List<PriceHour> hours(DateTime d, {bool midday = false}) => [
          for (var h = 0; h < 24; h++)
            PriceHour(
              startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
              endUtc: placeToUtc(DateTime(d.year, d.month, d.day, h + 1)),
              mean: midday && h >= 12 && h < 15
                  ? 10
                  : h >= 2 && h < 5
                      ? (midday ? 60 : 40)
                      : h >= 17 && h < 21
                          ? 150
                          : 100,
              rank: midday && h >= 12 && h < 15
                  ? PriceRank.cheap
                  : !midday && h >= 2 && h < 5
                      ? PriceRank.cheap
                      : h >= 17 && h < 21
                          ? PriceRank.expensive
                          : PriceRank.normal,
            ),
        ];

    Settings hourly() => Settings(
        country: Country.de,
        placeName: 'Berlin',
        lat: 52.5,
        lon: 13.4,
        hasPanels: false,
        timerMaxAheadHours: 24,
        timersConfirmed: true)
      ..dynamicContract = true;

    ({String title, String body})? evening(Settings s,
        {bool midday = false}) {
      final at = placeToUtc(wall(21));
      final p = pricePlan(s, day,
          nowUtc: at,
          isToday: true,
          hours: hours(day),
          nextHours: hours(next, midday: midday));
      if (p == null || p.runs.isEmpty) return null;
      return buildPriceEveningMessage(p, pricePlanAsDay(p, s), at);
    }

    test('a cheap night: "Vannacht goedkoop", and what to set', () {
      final m = evening(hourly())!;
      expect(m.title, 'Vannacht goedkoop: 02:00–05:00');
      expect(m.body, startsWith('${S.applianceName('wasmachine')}:'));
      expect(m.body, contains('timer'));
      expect('${m.title} ${m.body}', isNot(contains('€')));
    });

    test('not when tomorrow\'s daytime is cheaper, nor in the quiet hours',
        () {
      expect(evening(hourly(), midday: true), isNull);
      expect(
          evening(hourly()
            ..quietHours = true
            ..quietFromHour = 22
            ..quietToHour = 7),
          isNull);
    });

    test('planned at the evening time; not when paused, nor when the '
        'morning message went', () async {
      const night = Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(23 * 60, 7 * 60)],
          prices: {Band.peak: 0.30, Band.offPeak: 0.20},
          currency: 'EUR');
      Settings s() => Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: lat,
          lon: lon,
          hasPanels: false,
          contract: night,
          timerMaxAheadHours: 24,
          timersConfirmed: true)
        ..morningNotification = false
        ..eveningNotification = true
        ..eveningHour = 21
        ..eveningMinute = 0
        ..nudgeRhythm = NudgeRhythm.every;
      List<Map> evenings() => acties.callsOf('zonedSchedule', 2);

      await acties.setUpPhone();
      await withClock(Clock.fixed(placeToUtc(wall(18))), () async {
        final home = s();
        final byDay = await acties.storeForecast(home, day);
        await planMessages(home, byDay, wall(18),
            buildWeekOutlook(home, byDay, day),
            lockAtUtc: null, inRoofZone: true);
        expect(evenings().single['title'], 'Vannacht goedkoop: 23:00–07:00');
        // Review 6, §4.7 (R3-D): the dishwasher goes first; the washing
        // machine is done just before getting up.
        expect(evenings().single['body'] as String,
            startsWith('${S.applianceName('vaatwasser')}:'));
        // "Melding komt niet?" has the reason (11.12.1).
        expect((await MorningWhyLog.load())[isoDay(day)]?.why,
            MorningWhy.planned);
      });

      // "Even geen meldingen" today: none.
      await acties.setUpPhone();
      await withClock(Clock.fixed(placeToUtc(wall(18))), () async {
        final home = s()..quietUntil = '2027-11-03';
        final byDay = await acties.storeForecast(home, day);
        await planMessages(home, byDay, wall(18),
            buildWeekOutlook(home, byDay, day),
            lockAtUtc: null, inRoofZone: true);
        expect(evenings(), isEmpty);
        expect((await MorningWhyLog.load())[isoDay(day)]?.why,
            MorningWhy.quiet);
      });

      // The morning message about today went: its plan had the night.
      await acties.setUpPhone();
      await withClock(Clock.fixed(placeToUtc(wall(6))), () async {
        final home = s()..morningNotification = true;
        final byDay = await acties.storeForecast(home, day);
        await planMessages(home, byDay, wall(6),
            buildWeekOutlook(home, byDay, day),
            lockAtUtc: null, inRoofZone: true);
        expect(acties.callsOf('zonedSchedule', 1), isNotEmpty);
        expect(evenings(), isEmpty);
      });
    });

    // Fixer 29 (review 71): without tomorrow's file (most of the night)
    // no cheap night is named from half a night.
    test('hourly prices: only with the night\'s own prices', () async {
      Settings s() => hourly()
        ..applianceIds = {'wasmachine'}
        ..morningNotification = false
        ..eveningNotification = true
        ..eveningHour = 21
        ..eveningMinute = 0
        ..nudgeRhythm = NudgeRhythm.every;
      List<Map> evenings() => acties.callsOf('zonedSchedule', 2);
      final url = priceFilesUrl;
      priceFilesUrl = 'https://cdn.example';
      addTearDown(() => priceFilesUrl = url);
      for (final withNight in [true, false]) {
        await acties.setUpPhone();
        await withClock(Clock.fixed(placeToUtc(wall(18))), () async {
          final home = s();
          final byDay = await acties.storeForecast(home, day);
          await planMessages(home, byDay, wall(18),
              buildWeekOutlook(home, byDay, day),
              lockAtUtc: null,
              inRoofZone: true,
              prices: [
                [
                  // Today's late evening the cheapest of today's file.
                  for (final p in hours(day))
                    placeFields(p.startUtc).hour >= 22
                        ? PriceHour(
                            startUtc: p.startUtc,
                            endUtc: p.endUtc,
                            mean: 70,
                            rank: PriceRank.cheap)
                        : p,
                ],
                if (withNight) hours(next) else [],
              ]);
          if (withNight) {
            expect(evenings().single['title'],
                'Vannacht goedkoop: 02:00–05:00');
          } else {
            expect(evenings(), isEmpty);
            expect((await MorningWhyLog.load())[isoDay(day)]?.why,
                MorningWhy.noGoodMoment);
          }
        });
      }
    });
  });
}
