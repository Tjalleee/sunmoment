// Logica-ronde 4 (16 November 2026): every user situation, end to end
// (internal notes). One group per finding; each
// test failed before its fix. The last group walks situations that were
// fine, so they stay fine.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/logica_ronde_4_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show weatherTilesUrl;
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart' show CountryPicker;
import 'package:sunmoment/ui/settings_screen.dart';

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
  });

  group('1. hourly prices follow a move (country or town)', () {
    setUp(() => priceFilesUrl = 'https://cdn.example');
    tearDown(() => priceFilesUrl = weatherTilesUrl);

    Settings hourlyInGermany({bool panels = false}) => Settings(
        country: Country.de, placeName: 'Kassel', lat: 51.3, lon: 9.5)
      ..hasPanels = panels
      ..contract = const Contract(kind: ContractKind.dynamic)
      ..dynamicContract = true;

    test('Germany to the Netherlands: no hourly prices there, so the home '
        'without panels is free again (no trial for nothing)', () {
      final s = hourlyInGermany();
      expect(Access.nothingToLockFor(s), isFalse);
      s.country = Country.nl;
      s.setPlace(Country.nl.defaultPlace);
      expect(priceZoneFor(s), isNull);
      expect(s.dynamicContract, isFalse);
      // What the setup said stays: Today says "no hourly prices here".
      expect(s.contract?.kind, ContractKind.dynamic);
      expect(Access.nothingToLockFor(s), isTrue);
    });

    test('and back: the hourly prices come back', () {
      final s = hourlyInGermany();
      s.country = Country.nl;
      s.setPlace(Country.nl.defaultPlace);
      s.country = Country.de;
      s.setPlace(Country.de.defaultPlace);
      expect(s.dynamicContract, isTrue);
    });

    test('Stockholm (SE3) to Kiruna (no zone) and back', () {
      final s = Settings(
          country: Country.world,
          placeName: 'Stockholm',
          lat: 59.3,
          lon: 18.1,
          placeCc: 'SE',
          placeTz: 'Europe/Stockholm')
        ..hasPanels = false
        ..contract = const Contract(kind: ContractKind.dynamic)
        ..dynamicContract = true;
      expect(priceZoneFor(s), PriceZone.se3);
      s.setPlace(
          const Place('Kiruna', 67.9, 20.2, null, 'SE', 'Europe/Stockholm'));
      expect(s.dynamicContract, isFalse);
      s.setPlace(
          const Place('Malmö', 55.6, 13.0, null, 'SE', 'Europe/Stockholm'));
      expect(priceZoneFor(s), PriceZone.se4);
      expect(s.dynamicContract, isTrue);
    });

    test('no hourly contract: a move never switches hourly prices on', () {
      final s = Settings(
          country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..contract = const Contract(kind: ContractKind.single);
      s.country = Country.de;
      s.setPlace(Country.de.defaultPlace);
      expect(s.dynamicContract, isFalse);
    });

    testWidgets('Settings: "Ongedaan maken" after the move puts the hourly '
        'prices back', (t) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async => call.method == 'initialize' ? true : null);
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final s = hourlyInGermany();
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.grpPlaats));
      await t.tap(find.text(S.grpPlaats));
      await t.pumpAndSettle();
      t.widget<CountryPicker>(find.byType(CountryPicker).first).onChanged('NL');
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('plan_verandert_ja')));
      await t.pumpAndSettle();
      expect(s.country, Country.nl);
      expect(s.dynamicContract, isFalse);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.country, Country.de);
      expect(s.dynamicContract, isTrue);
      expect(t.takeException(), isNull);
    });

    test('without the price files (no URL) a move keeps what was chosen',
        () {
      priceFilesUrl = '';
      final s = hourlyInGermany();
      s.setPlace(const Place('Hamburg', 53.6, 10.0));
      expect(s.dynamicContract, isTrue);
    });
  });

  group('2. the first evening: a day already over does not count', () {
    final today = DateTime(2026, 11, 4);
    final sunny = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: DateTime.utc(2026, 11, 4, 10),
        windowEndUtc: DateTime.utc(2026, 11, 4, 14),
        maxSurplusKw: 2,
        runs: [
          PlannedRun(
              appliance: Appliance.washer,
              startUtc: DateTime.utc(2026, 11, 4, 10))
        ]);

    test('the sun: in the morning yes, at 21:00 no', () {
      expect(
          canHelpOn(
              sunPlan: sunny,
              day: today,
              nowUtc: placeToUtc(DateTime(2026, 11, 4, 9))),
          isTrue);
      expect(
          canHelpOn(
              sunPlan: sunny,
              day: today,
              nowUtc: placeToUtc(DateTime(2026, 11, 4, 21))),
          isFalse);
      // The planned start is past, but a late start still gets sun (the
      // row says "Zet hem nu aan"): that still counts.
      expect(
          canHelpOn(
              sunPlan: sunny,
              day: today,
              nowUtc: DateTime.utc(2026, 11, 4, 11, 30)),
          isTrue);
    });

    test('cheap hours tonight still count at 21:00; a cheap morning that '
        'is over does not', () {
      // Day/night: 23:00–07:00 cheap.
      const night = TariffSchedule(blocks: [HourBlock(23 * 60, 7 * 60)]);
      final at21 = placeToUtc(DateTime(2026, 11, 4, 21));
      expect(canHelpOn(schedule: night, day: today, nowUtc: at21), isTrue);
      // Only 00:00–06:00 cheap.
      const early = TariffSchedule(blocks: [HourBlock(0, 6 * 60)]);
      expect(canHelpOn(schedule: early, day: today, nowUtc: at21), isFalse);
      expect(
          canHelpOn(
              schedule: early,
              day: today,
              nowUtc: placeToUtc(DateTime(2026, 11, 4, 3))),
          isTrue);
    });

    test('hourly prices: only a cheap hour still to come', () {
      PriceHour hour(int h, PriceRank r) => PriceHour(
          startUtc: placeToUtc(DateTime(2026, 11, 4, h)),
          endUtc: placeToUtc(DateTime(2026, 11, 4, h + 1)),
          mean: 50,
          rank: r);
      final prices = [
        hour(3, PriceRank.cheap),
        hour(12, PriceRank.normal),
        hour(22, PriceRank.normal),
      ];
      expect(
          canHelpOn(
              prices: prices,
              day: today,
              nowUtc: placeToUtc(DateTime(2026, 11, 4, 21))),
          isFalse);
      expect(
          canHelpOn(
              prices: prices,
              day: today,
              nowUtc: placeToUtc(DateTime(2026, 11, 4, 2))),
          isTrue);
    });

    test('end to end: set up at 21:00 on a sunny day, the day is not '
        'one of the 14', () async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final at21 = placeToUtc(DateTime(2026, 11, 4, 21));
      await withClock(Clock.fixed(at21), () async {
        await Access.startTrialIfNeeded();
        final a = await Access.load();
        expect(a.inTrial(at21), isTrue);
        expect(
            await markUsableIfHelped(a, day: today, sunPlan: () => sunny),
            isFalse);
        expect((await Access.load()).usableDays, isEmpty);
      });
      // The next morning the app helps: that day counts.
      final next = DateTime(2026, 11, 5);
      final at8 = placeToUtc(DateTime(2026, 11, 5, 8));
      final sunnyNext = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: placeToUtc(DateTime(2026, 11, 5, 11)),
          windowEndUtc: placeToUtc(DateTime(2026, 11, 5, 15)),
          maxSurplusKw: 2,
          runs: [
            PlannedRun(
                appliance: Appliance.washer,
                startUtc: placeToUtc(DateTime(2026, 11, 5, 11)))
          ]);
      await withClock(Clock.fixed(at8), () async {
        final a = await Access.load();
        expect(
            await markUsableIfHelped(a, day: next, sunPlan: () => sunnyNext),
            isTrue);
        expect((await Access.load()).usableDays, {'2026-11-05'});
      });
    });
  });

  group('situations walked and fine (kept as they are)', () {
    for (final (name, lat, lon, tz, cc) in [
      ('Tromsø', 69.6, 19.0, 'Europe/Oslo', 'NO'),
      ('Ushuaia', -54.8, -68.3, 'America/Argentina/Ushuaia', 'AR'),
      ('Hobart', -42.9, 147.3, 'Australia/Hobart', 'AU'),
    ]) {
      test('$name: polar night, midnight sun and the clock change days '
          'plan within the day', () async {
        usePlaceZone(tz);
        final s = Settings(
            country: Country.world,
            placeName: name,
            lat: lat,
            lon: lon,
            placeCc: cc,
            placeTz: tz)
          ..azimuthDeg = lat < 0 ? 0 : 180;
        for (final date in [
          DateTime(2027, 6, 21),
          DateTime(2027, 12, 15),
          DateTime(2027, 3, 28),
          DateTime(2027, 10, 3),
        ]) {
          final w = FakeWeatherSource(
              firstDayUtc: DateTime.utc(date.year, date.month, date.day - 1),
              cloudFactorPerDay: const [1, 1, 1, 1]);
          final steps = await w.forecast(latitude: lat, longitude: lon, days: 4);
          final d = planDay(s, groupByLocalDay(steps), date);
          expect(d.hasForecast, isTrue, reason: '$name $date');
          if (name == 'Tromsø' && date.month == 12) {
            // Polar night: no window, no run, never a timer.
            expect(d.plan.verdict, DayVerdict.weinigZon);
            expect(d.plan.runs, isEmpty);
            continue;
          }
          expect(d.plan.windowStartUtc, isNotNull, reason: '$name $date');
          for (final r in d.plan.runs) {
            expect(sameDate(placeTime(r.startUtc), date), isTrue,
                reason: '$name $date ${r.appliance.id}');
          }
          expect(sameDate(placeTime(d.plan.windowEndUtc!), date), isTrue,
              reason: '$name $date');
        }
      });
    }
  });
}
