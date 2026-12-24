// 11 December 2026: small devices count together, the balcony and
// small-devices line only on a home day, the Settings question only where
// Today uses it, and the balcony trial (daylight check, spoken result).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/balkon_kleine_apparaten_2026_12_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart' show usePlaceZone;
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/small_devices.dart';
import 'package:sunmoment/core/small_surplus.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/balcony_trial.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

final _day = DateTime(2027, 6, 14);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _balcony() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    plugInSolar: true,
    panels: 2,
    applianceIds: {});

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('smallDevicesFitting counts the chargers together', () {
    test('300 W: e-bike, not the laptop as well', () {
      expect(smallDevicesFitting({'ebike', 'laptop'}, 300), [SmallDevice.ebike]);
    });
    test('350 W: both', () {
      expect(smallDevicesFitting({'ebike', 'laptop'}, 350),
          [SmallDevice.ebike, SmallDevice.laptop]);
    });
    test('120 W: the laptop, the phone no longer fits', () {
      expect(smallDevicesFitting({'ebike', 'laptop', 'phone'}, 120),
          [SmallDevice.laptop]);
    });
    test('300 W: laptop and phone together', () {
      expect(smallDevicesFitting({'laptop', 'phone'}, 300),
          [SmallDevice.laptop, SmallDevice.phone]);
    });
  });

  group('balconyDayKwh needs the daylight', () {
    // Group U: the hours are Amsterdam's (as the comments say), not the
    // machine's: in Auckland 04:00 UTC is already 16:00.
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));
    final system = balconySystem(watts: 800, azimuthDeg: 180, tiltDeg: 90);
    final day = DateTime(2026, 6, 21);
    WeatherStep step(DateTime utc) => WeatherStep(
        startUtc: utc,
        duration: const Duration(hours: 1),
        ghi: 500,
        dni: 400,
        dhi: 150,
        temperatureC: 20,
        windMs: 2);
    test('13 steps from 11:00: no figure', () {
      // 11:00 in Amsterdam (summer) is 09:00 UTC.
      final steps = [
        for (var h = 0; h < 13; h++)
          step(DateTime.utc(2026, 6, 21, 9).add(Duration(hours: h)))
      ];
      expect(balconyDayKwh(system, steps, day, 52.1, 5.1), isNull);
    });
    test('06:00 to 20:00: a figure', () {
      final steps = [
        for (var h = 0; h <= 14; h++)
          step(DateTime.utc(2026, 6, 21, 4).add(Duration(hours: h)))
      ];
      expect(balconyDayKwh(system, steps, day, 52.1, 5.1), isNotNull);
    });
  });

  testWidgets('the trial screen says the new year figure after a choice',
      (t) async {
    final said = <String>[];
    debugAnnounced = said;
    addTearDown(() => debugAnnounced = null);
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(BalconyTrialScreen(settings: _balcony())));
    await _settle(t);
    final dir = find.byKey(const ValueKey('balkon_richting_2'));
    await t.ensureVisible(dir);
    await t.pump();
    await t.tap(dir);
    await t.pump();
    final year = t.widget<Text>(find.byKey(const ValueKey('balkon_jaar'))).data;
    expect(said, [year]);
    expect(find.text(S.stekkerStand), findsOneWidget);
  });

  // 11 December 2026: the year figure is what the panels make; only own
  // use saves. And the trial reckons without shade.
  testWidgets('the trial screen says only own use saves', (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(BalconyTrialScreen(settings: _balcony())));
    await _settle(t);
    expect(find.byKey(const ValueKey('balkon_zelf_gebruik')), findsOneWidget);
    expect(find.text(S.balkonZelfGebruik), findsOneWidget);
    expect(S.balkonNietOpgeslagen, contains('schaduw'));
  });

  group('smallSurplusWindow with needW', () {
    final start = DateTime.utc(2027, 6, 14, 6);
    final steps = [
      for (var i = 0; i < 12; i++)
        WeatherStep(
            startUtc: start.add(Duration(hours: i)),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 20,
            windMs: 0),
    ];
    test('a 4 kW roof and 350 W needed: a wide stretch', () {
      // 06:00 … 17:00 UTC: 0.5 kW mornings and evenings, 4 kW at noon.
      final surplus = [0.2, 0.5, 1, 2, 3, 4, 4, 3, 2, 1, 0.5, 0.2]
          .map((v) => v.toDouble())
          .toList();
      final narrow = smallSurplusWindow(steps, surplus)!;
      final wide = smallSurplusWindow(steps, surplus, needW: 350)!;
      expect(wide.toUtc.difference(wide.fromUtc),
          greaterThan(narrow.toUtc.difference(narrow.fromUtc)));
      expect(wide.fromUtc, start.add(const Duration(hours: 1)));
      expect(wide.watts >= 350, isTrue);
    });
    test('a cloud dip above needW keeps the stretch', () {
      final surplus = [0.0, 0.0, 2, 3, 0.6, 3, 2, 0, 0, 0, 0, 0]
          .map((v) => v.toDouble())
          .toList();
      final w = smallSurplusWindow(steps, surplus, needW: 350)!;
      expect(w.fromUtc, start.add(const Duration(hours: 2)));
      expect(w.toUtc, start.add(const Duration(hours: 7)));
    });
  });

  Future<void> openToday(WidgetTester t, Settings s) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
    await t.pumpWidget(_app(TodayScreen(
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(_day.year, _day.month, _day.day),
          cloudFactorPerDay: List.filled(5, 1.0)),
    )));
    await _settle(t);
  }

  testWidgets('a home day: the line is there',
      (t) => atRoofTime(7, 0, () async {
            await openToday(t, _balcony()..smallDevices.add('phone'));
            expect(find.byKey(const ValueKey('kleine_apparaten')),
                findsOneWidget);
          }, date: _day));

  testWidgets('nobody home in the daytime: no balcony or devices line',
      (t) => atRoofTime(7, 0, () async {
            await openToday(t, _balcony()
              ..smallDevices.add('phone')
              ..someoneHome = false);
            expect(find.byKey(const ValueKey('kleine_apparaten')),
                findsNothing);
            expect(find.byKey(const ValueKey('balkon_moment')), findsNothing);
          }, date: _day));

  for (final quiet in [true, false]) {
    testWidgets(
        'Settings: no small-devices question when Today leaves it out '
        '(${quiet ? 'timingQuiet' : 'planOnPriceOnly'})', (t) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      // An own tariff that pays more back than a kWh costs: with one
      // price the time does not matter, with day/night the plan goes on
      // the price alone.
      final s = Settings(
          country: Country.de,
          placeName: 'Frankfurt am Main',
          lat: 50.1,
          lon: 8.7,
          hasPanels: true,
          plugInSolar: true,
          panels: 2,
          applianceIds: {'vaatwasser'},
          ownTariff:
              const OwnTariff(price: 0.30, export: 0.40, currency: 'EUR'));
      if (!quiet) {
        s.contract = const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(22 * 60, 6 * 60)]);
      }
      expect(quiet ? s.timingQuiet : s.planOnPriceOnly, isTrue);
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('groep3')));
      await t.pumpAndSettle();
      await openPart(t, 'groep3');
      await t.pumpAndSettle();
      expect(find.text(S.kleineApparatenVraag), findsNothing);
      expect(find.byKey(const ValueKey('klein_ebike')), findsNothing);
    });
  }

  // 11 December 2026: where the hour does not matter for the bill, no
  // balcony line at all (paywall.dart _smallLine counts on that).
  for (final quiet in [true, false]) {
    testWidgets(
        'Today: no balcony line '
        '(${quiet ? 'timingQuiet' : 'planOnPriceOnly'})',
        (t) => atRoofTime(7, 0, () async {
              final s = _balcony()
                ..ownTariff = const OwnTariff(
                    price: 0.30, export: 0.40, currency: 'EUR');
              if (!quiet) {
                s.contract = const Contract(
                    kind: ContractKind.timeOfUse,
                    blocks: [HourBlock(22 * 60, 6 * 60)]);
              }
              expect(quiet ? s.timingQuiet : s.planOnPriceOnly, isTrue);
              await openToday(t, s);
              expect(find.byKey(const ValueKey('balkon_moment')),
                  findsNothing);
              expect(find.byKey(const ValueKey('balkon_zelf')), findsNothing);
            }, date: _day));
  }
}
