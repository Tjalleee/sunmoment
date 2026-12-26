// A second load on a sunny day, and what is still to come of the day's
// yield (core/also_good.dart anotherRunOnSun, core/day_plan.dart
// kwhStillToCome, and their lines on Today).
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/also_good.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

List<WeatherStep> _hours(double Function(int h) ghiAt) => [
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

DayPlan _plan(List<WeatherStep> steps, List<Appliance> appliances) {
  final roof = PvSystem(
      planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 6)]);
  return buildDayPlan(
    steps: steps,
    acKw: acPowerSeries(roof, steps, 52.1, 5.1),
    appliances: appliances,
    someoneHome: true,
  );
}

final _day = DateTime(2027, 6, 14);

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('anotherRunOnSun', () {
    final sunny = _hours((h) => h >= 6 && h <= 16 ? 750.0 : 0.0);
    final first = DateTime.utc(2027, 4, 10, 8);

    test('after the first wash, and every start in it runs mostly on sun', () {
      final plan = _plan(sunny, const [Appliance.washer]);
      final a = Appliance.washer;
      final found = anotherRunOnSun(plan, a,
          firstStartUtc: first, notBeforeUtc: first, others: const [])!;
      expect(found.fromUtc.isBefore(first.add(a.programDuration)), isFalse);
      expect(found.lastUtc.difference(found.fromUtc),
          greaterThanOrEqualTo(kAnotherRunMinSpan));
      for (var t = found.fromUtc;
          !t.isAfter(found.lastUtc);
          t = t.add(const Duration(minutes: 30))) {
        expect(sunShareAfter(a, t, plan.gain!.sun, const []),
            greaterThanOrEqualTo(kAlsoGoodMinSunShare));
      }
    });

    test('the dryer that heats first is waited for', () {
      final plan = _plan(sunny, const [Appliance.washer]);
      final free = first.add(Appliance.washer.programDuration);
      final dryer = PlannedRun(appliance: Appliance.dryer, startUtc: free);
      final found = anotherRunOnSun(plan, Appliance.washer,
          firstStartUtc: first, notBeforeUtc: first, others: [dryer]);
      if (found != null) {
        expect(found.fromUtc.isBefore(nextStartAfter(dryer)), isFalse);
      }
      final alone = anotherRunOnSun(plan, Appliance.washer,
          firstStartUtc: first, notBeforeUtc: first, others: const [])!;
      expect(found?.fromUtc, isNot(alone.fromUtc));
    });

    test('too late in the day, and on a grey day: nothing', () {
      final plan = _plan(sunny, const [Appliance.washer]);
      expect(
          anotherRunOnSun(plan, Appliance.washer,
              firstStartUtc: first,
              notBeforeUtc: DateTime.utc(2027, 4, 10, 17),
              others: const []),
          isNull);
      expect(
          anotherRunOnSun(_plan(_hours((_) => 40), const [Appliance.washer]),
              Appliance.washer,
              firstStartUtc: first, notBeforeUtc: first, others: const []),
          isNull);
    });
  });

  test('kwhStillToCome: the running hour counts for what is left of it', () {
    final steps = _hours((_) => 0).take(3).toList(); // 04, 05, 06 UTC
    const kw = [1.0, 2.0, 4.0];
    DateTime at(int h, int m) => DateTime.utc(2027, 4, 10, h, m);
    expect(kwhStillToCome(steps, kw, at(3, 0)), closeTo(7, 1e-9));
    expect(kwhStillToCome(steps, kw, at(5, 30)), closeTo(5, 1e-9));
    expect(kwhStillToCome(steps, kw, at(7, 0)), 0);
  });

  group('on Today', () {
    setUp(() {
      useLanguage(AppLanguage.nl);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    Future<void> open(WidgetTester t, {double cloud = 1.0}) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          settings: Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              hasPanels: true,
              panels: 14,
              someoneHome: true,
              timersConfirmed: true,
              washerTimerKind: TimerKind.none,
              applianceIds: {'wasmachine'}),
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(_day.year, _day.month, _day.day),
              cloudFactorPerDay: List.filled(5, cloud)),
        ),
      ));
      await _settle(t);
    }

    testWidgets('the line comes with the tap and goes with "Ongedaan maken"',
        (t) => atRoofTime(11, 0, () async {
              await open(t);
              final line = find.byKey(const ValueKey('nog_een_was'));
              expect(line, findsNothing);
              await t.tap(find.text(S.gedaan).first);
              await _settle(t);
              expect(line, findsOneWidget);
              expect(
                  find.textContaining('Heb je nog een was?'), findsOneWidget);
              await t.tap(find.text(S.ongedaanMaken).first);
              await _settle(t);
              expect(line, findsNothing);
            }, date: _day));

    testWidgets('during the day "Nog te komen", early in the morning not',
        (t) async {
      for (final (h, shown) in [(5, false), (14, true)]) {
        await atRoofTime(h, 0, () async {
          await open(t);
          await t.tap(find.text(S.meerDetails).first);
          await _settle(t);
          expect(find.textContaining('Vandaag verwacht'), findsOneWidget);
          expect(find.textContaining('Nog te komen'),
              shown ? findsOneWidget : findsNothing);
          await t.pumpWidget(const SizedBox());
        }, date: _day);
      }
    });
  });
}
