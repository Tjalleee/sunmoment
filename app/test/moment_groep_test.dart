// moment group (internal notes §2): N3 "Het tijdstip
// maakt weinig uit" on a long sunny stretch (kTimeMattersLittle), E2 the
// words "Goed moment" / "Heel goed moment" (kMomentWord) and E1 "De
// prijzen voor morgen staan vast" (kTomorrowPriceFixed).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/moment_groep_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/also_good.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

const lat = 52.1, lon = 5.1;

/// A spring day in Utrecht, per hour (UTC 04–21), with [ghiAt] per UTC
/// hour (as test/ook_goed_test.dart).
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

DayPlan planFor(List<WeatherStep> steps, List<Appliance> appliances,
        {PvSystem? system}) =>
    buildDayPlan(
      steps: steps,
      acKw: acPowerSeries(system ?? bigRoof, steps, lat, lon),
      appliances: appliances,
      someoneHome: true,
    );

double shareOf(DayPlan plan, PlannedRun run, DateTime t) => min1(
    sunShareAfter(run.appliance, t, plan.gain!.sun, [
      for (final r in plan.runs)
        if (r.appliance.id != run.appliance.id) r,
    ]),
    plan.gain!.caps[run.appliance.id] ?? 1);

double min1(double a, double b) => a < b ? a : b;

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

String _texts(WidgetTester t) => t
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
    .join('\n');

/// Today for [s] at [local] on clear days; [body] runs with that clock.
Future<void> _today(WidgetTester t, Settings s, DateTime local,
    Future<void> Function() body,
    {List<double> clouds = const [1, 1, 1],
    String zone = 'Europe/Amsterdam'}) async {
  usePlaceZone(zone);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  t.view.physicalSize = const Size(1080, 12000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await withClock(Clock.fixed(placeToUtc(local)), () async {
    await Access.startTrialIfNeeded();
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: TodayScreen(
          key: UniqueKey(),
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(local.year, local.month, local.day),
              cloudFactorPerDay: clouds)),
    ));
    await _settle(t);
    await body();
  });
}

/// The price mirror: every day the same hourly means (EUR per MWh).
void _prices(List<double> means, {String zone = 'DE'}) {
  priceFilesUrl = 'https://cdn.example';
  priceHttpClient = () => MockClient((req) async {
        final m =
            RegExp(r'(\d{4}-\d{2}-\d{2})\.json').firstMatch(req.url.path);
        if (m == null) return http.Response('', 404);
        final d = DateTime.parse(m.group(1)!);
        return http.Response(
            jsonEncode({
              'v': 1,
              'zone': zone,
              'day': m.group(1),
              'start': placeToUtc(DateTime(d.year, d.month, d.day))
                  .toIso8601String(),
              'step': 60,
              'p': means,
            }),
            200);
      });
  addTearDown(() => priceFilesUrl = '');
}

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    applianceIds: const {'wasmachine'});

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    timeMattersLittleEnabled = kTimeMattersLittle;
    momentWordEnabled = kMomentWord;
    tomorrowPriceFixedEnabled = kTomorrowPriceFixed;
  });

  test('flags: N3 and E1 on, E2 off until the owner has looked', () {
    expect(kTimeMattersLittle, isTrue);
    expect(kTomorrowPriceFixed, isTrue);
    expect(kMomentWord, isFalse);
  });

  group('N3 wideSunStretch', () {
    final early = DateTime.utc(2027, 4, 10, 4);

    test('a long sunny day: a stretch of at least four hours, all full sun',
        () {
      final plan = planFor(springDay((h) => h >= 7 && h <= 16 ? 750.0 : 0.0),
          const [Appliance.washer]);
      final run = plan.runs.single;
      final wide = wideSunStretch(plan, run, notBeforeUtc: early);
      expect(wide, isNotNull);
      expect(wide!.lastUtc.difference(wide.fromUtc),
          greaterThanOrEqualTo(kWideSunMinSpan));
      for (var t = wide.fromUtc;
          !t.isAfter(wide.lastUtc);
          t = t.add(const Duration(minutes: 30))) {
        expect(shareOf(plan, run, t), greaterThanOrEqualTo(kWideSunShare),
            reason: '$t');
      }
      // The planned start is a full-sun moment too.
      expect(shareOf(plan, run, run.startUtc),
          greaterThanOrEqualTo(kWideSunShare));
    });

    test('the stretch holds the start the advice gives', () {
      final plan = planFor(springDay((h) => h >= 7 && h <= 16 ? 750.0 : 0.0),
          const [Appliance.washer]);
      final run = plan.runs.single;
      final wide = wideSunStretch(plan, run,
          notBeforeUtc: early, aroundUtc: run.startUtc)!;
      expect(!wide.fromUtc.isAfter(run.startUtc.add(const Duration(minutes: 30))),
          isTrue);
      expect(
          !wide.lastUtc
              .isBefore(run.startUtc.subtract(const Duration(minutes: 30))),
          isTrue);
      // An advice for the early morning, before the sun is full: no line
      // that would name later hours under it.
      expect(
          wideSunStretch(plan, run,
              notBeforeUtc: early, aroundUtc: DateTime.utc(2027, 4, 10, 5)),
          isNull);
    });

    test('a short sunny spell: nothing', () {
      final plan = planFor(springDay((h) => h >= 11 && h <= 12 ? 750.0 : 0.0),
          const [Appliance.washer]);
      expect(plan.runs, isNotEmpty);
      expect(wideSunStretch(plan, plan.runs.first, notBeforeUtc: early),
          isNull);
    });

    test('a weak sun all day (a small roof): nothing', () {
      final small = PvSystem(
          planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 0.8)]);
      final plan = planFor(springDay((h) => h >= 7 && h <= 16 ? 400.0 : 0.0),
          const [Appliance.washer],
          system: small);
      for (final r in plan.runs) {
        expect(wideSunStretch(plan, r, notBeforeUtc: early), isNull);
      }
    });

    test('late in the day: the stretch left is too short', () {
      final plan = planFor(springDay((h) => h >= 7 && h <= 16 ? 750.0 : 0.0),
          const [Appliance.washer]);
      expect(
          wideSunStretch(plan, plan.runs.single,
              notBeforeUtc: DateTime.utc(2027, 4, 10, 13)),
          isNull);
    });

    test('a grey day: nothing', () {
      final plan = planFor(springDay((h) => 40.0), const [Appliance.washer]);
      final run = PlannedRun(
          appliance: Appliance.washer,
          startUtc: DateTime.utc(2027, 4, 10, 11));
      expect(wideSunStretch(plan, run, notBeforeUtc: early), isNull);
    });
  });

  group('E2 momentGrade', () {
    test('a long sunny day: "Heel goed moment" at the planned start', () {
      final plan = planFor(springDay((h) => h >= 7 && h <= 16 ? 750.0 : 0.0),
          const [Appliance.washer]);
      final run = plan.runs.single;
      expect(momentGrade(plan, 'wasmachine', run.startUtc),
          MomentGrade.veryGood);
    });

    test('the boundaries follow the counted share', () {
      final plan = planFor(springDay((h) => h >= 7 && h <= 16 ? 750.0 : 0.0),
          const [Appliance.washer]);
      final g = plan.gain!;
      var seenGood = false, seenNone = false;
      for (var t = DateTime.utc(2027, 4, 10, 4);
          t.isBefore(DateTime.utc(2027, 4, 10, 20));
          t = t.add(const Duration(minutes: 30))) {
        final share = countedSunShare(g, Appliance.washer, t,
            earlierRuns(plan.runs, 'wasmachine', t));
        final grade = momentGrade(plan, 'wasmachine', t);
        if (share >= kWideSunShare) {
          expect(grade, MomentGrade.veryGood, reason: '$t');
        } else if (share >= kGoodMomentShare) {
          expect(grade, MomentGrade.good, reason: '$t');
          seenGood = true;
        } else {
          expect(grade, isNull, reason: '$t');
          seenNone = true;
        }
      }
      expect(seenGood, isTrue);
      expect(seenNone, isTrue);
    });

    test('no sun plan or no such run: no word', () {
      final grey = planFor(springDay((h) => 40.0), const [Appliance.washer]);
      expect(momentGrade(grey, 'wasmachine', DateTime.utc(2027, 4, 10, 11)),
          isNull);
      final sunny = planFor(springDay((h) => h >= 7 && h <= 16 ? 750.0 : 0.0),
          const [Appliance.washer]);
      expect(momentGrade(sunny, 'vaatwasser', DateTime.utc(2027, 4, 10, 11)),
          isNull);
    });
  });

  group('the texts', () {
    tearDown(() => useLanguage(AppLanguage.nl));

    test('Dutch', () {
      expect(S.tijdWeinigUit('09:00', '15:00'),
          'Het tijdstip maakt weinig uit: start tussen 09:00 en 15:00');
      expect(S.heelGoedMoment, 'Heel goed moment');
      expect(S.goedMoment, 'Goed moment');
      expect(S.prijsVastZonSchatting,
          'De prijzen voor morgen staan vast. Hoeveel zon er komt, is nog een schatting.');
    });

    test('every language: both times and the appliance, no full stop', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final one = S.tijdWeinigUit('09:00', '15:00');
        final two = S.tijdWeinigUitVoor('X', '09:00', '15:00');
        for (final t in [one, two]) {
          expect(t, contains('09:00'), reason: l.name);
          expect(t, contains('15:00'), reason: l.name);
          expect(t.endsWith('.'), isFalse, reason: '${l.name}: $t');
        }
        expect(two, startsWith('X'), reason: l.name);
        expect(S.heelGoedMoment, isNot(S.goedMoment), reason: l.name);
        expect(S.heelGoedMoment.endsWith('.'), isFalse, reason: l.name);
        expect(S.prijsVastZonSchatting, isNotEmpty, reason: l.name);
        // Never a percentage (E2).
        expect('${S.heelGoedMoment}${S.goedMoment}', isNot(contains('%')),
            reason: l.name);
      }
    });
  });

  group('Today', () {
    // A clear June day in Utrecht, 07:00: the sun is strong for hours.
    final june = DateTime(2026, 6, 16, 7);

    testWidgets('N3 on: the line replaces "Ook goed"', (t) async {
      timeMattersLittleEnabled = true;
      await _today(t, _utrecht(), june, () async {
        final text = _texts(t);
        expect(text, contains('Het tijdstip maakt weinig uit: start tussen'));
        expect(text, isNot(contains('Ook goed')));
        expect(find.byKey(const ValueKey('ook_goed')), findsOneWidget);
      });
    });

    testWidgets('N3 off: no such line', (t) async {
      timeMattersLittleEnabled = false;
      await _today(t, _utrecht(), june, () async {
        expect(_texts(t), isNot(contains('maakt weinig uit')));
      });
    });

    testWidgets('E2 on: one word under the act; off: none', (t) async {
      momentWordEnabled = true;
      await _today(t, _utrecht(), june, () async {
        expect(find.byKey(const ValueKey('moment_woord')), findsOneWidget);
        expect(find.text('Heel goed moment'), findsOneWidget);
      });
      momentWordEnabled = false;
      await _today(t, _utrecht(), june, () async {
        expect(find.byKey(const ValueKey('moment_woord')), findsNothing);
      });
    });

    testWidgets('E2 on a grey day: no word', (t) async {
      momentWordEnabled = true;
      await _today(t, _utrecht(), june, () async {
        expect(find.byKey(const ValueKey('moment_woord')), findsNothing);
      }, clouds: const [0.05, 0.05, 0.05]);
    });

    group('E1 with panels and hourly prices', () {
      Settings berlin() => Settings(
          country: Country.de,
          placeName: 'Berlin',
          lat: 52.5,
          lon: 13.4,
          applianceIds: const {'wasmachine', 'vaatwasser'})
        ..dynamicContract = true;
      final means = [for (var h = 0; h < 24; h++) h >= 11 && h < 15 ? 20.0 : 90.0];
      // Late afternoon: tomorrow's prices are in.
      final at = DateTime(2026, 6, 16, 17);

      testWidgets('tomorrow: the line above the price rows; today: none',
          (t) async {
        tomorrowPriceFixedEnabled = true;
        _prices(means);
        await _today(t, berlin(), at, () async {
          expect(find.byKey(const ValueKey('prijs_vast_zon_schatting')),
              findsNothing);
          await t.tap(find.text('Morgen').first);
          await _settle(t);
          expect(find.byKey(const ValueKey('prijs_vast_zon_schatting')),
              findsOneWidget);
          expect(find.text(S.prijsVastZonSchatting), findsOneWidget);
        }, zone: 'Europe/Berlin');
      });

      testWidgets('off: no line', (t) async {
        tomorrowPriceFixedEnabled = false;
        _prices(means);
        await _today(t, berlin(), at, () async {
          await t.tap(find.text('Morgen').first);
          await _settle(t);
          expect(find.byKey(const ValueKey('prijs_vast_zon_schatting')),
              findsNothing);
        }, zone: 'Europe/Berlin');
      });

      testWidgets('prices not in yet: the old line, not this one',
          (t) async {
        tomorrowPriceFixedEnabled = true;
        priceFilesUrl = 'https://cdn.example';
        priceHttpClient = () => MockClient((_) async => http.Response('', 404));
        addTearDown(() => priceFilesUrl = '');
        await _today(t, berlin(), at, () async {
          await t.tap(find.text('Morgen').first);
          await _settle(t);
          expect(find.byKey(const ValueKey('prijs_vast_zon_schatting')),
              findsNothing);
        }, zone: 'Europe/Berlin');
      });
    });
  });
}
