// World mode (step 1, 19-20 October 2026): "other country" with a world
// list of towns, a time zone per town, the southern hemisphere, and the
// sun estimated from clouds where Bright Sky has no radiation.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_countries.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'helpers_start.dart';

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('world towns', () {
    test('valid time zone, country name and rounded location', () {
      tzdata.initializeTimeZones();
      for (final p in placesWorld) {
        expect(() => tz.getLocation(p.tz!), returnsNormally, reason: p.name);
        expect(worldCountryNames[p.cc], hasLength(AppLanguage.values.length),
            reason: '${p.name} ${p.cc}');
        expect((p.lat * 10).round() / 10, p.lat, reason: p.name);
        expect((p.lon * 10).round() / 10, p.lon, reason: p.name);
      }
    });

    test('no towns of the countries the app knows in detail', () {
      const detailed = {'NL', 'BE', 'DE', 'AT', 'CH', 'LI', 'LU', 'GB', 'FR', 'DK'};
      for (final p in placesWorld) {
        expect(detailed, isNot(contains(p.cc)), reason: p.name);
      }
    });

    test('search finds towns with or without accents', () {
      expect(searchWorldPlaces('sao paulo').first.name, 'São Paulo');
      expect(searchWorldPlaces('Sydney').first.cc, 'AU');
      expect(searchWorldPlaces('x'), isEmpty);
      expect(searchWorldPlaces('qqqzzz'), isEmpty);
      expect(searchWorldPlaces('a').length, 0);
      expect(searchWorldPlaces('san').length, lessThanOrEqualTo(8));
    });

    test('flags', () {
      expect(flagOf('JP'), '🇯🇵');
      expect(flagOf(null), '🌍');
    });

    // The towns are an asset (app size, 2 November 2026), read the first
    // time the picker opens; test/flutter_test_config.dart reads them
    // beforehand for the other tests.
    testWidgets('the picker reads the towns from the assets', (t) async {
      final before = placesWorld;
      addTearDown(() => debugSetPlacesWorld(before));
      debugSetPlacesWorld(const []);
      expect(searchWorldPlaces('tokyo'), isEmpty);
      useLanguage(AppLanguage.en);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: WorldPlacePicker(
              selected: null, countryCode: 'JP', onSelected: (_) {}),
        ),
      ));
      // P066-1: decoded and parsed on another isolate, which runs in real
      // time.
      for (var i = 0; i < 100 && placesWorld.isEmpty; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
      }
      await t.pumpAndSettle();
      expect(placesWorld, hasLength(before.length));
      expect(placesWorld.first.name, 'Tokyo');
      expect(placesWorld.first.otherNames, ['東京都', 'Τόκιο']);
      expect(find.text('Tokyo'), findsOneWidget);
      expect(searchWorldPlaces('東京').first.name, 'Tokyo');
      for (var i = 0; i < before.length; i++) {
        final (a, b) = (placesWorld[i], before[i]);
        expect([a.name, a.lat, a.lon, a.cc, a.tz, a.ascii, a.otherNames],
            [b.name, b.lat, b.lon, b.cc, b.tz, b.ascii, b.otherNames]);
      }
    });

    test('a device in another country starts in world mode', () {
      expect(Country.fromLocale('US', 'en'), Country.world);
      expect(Country.fromLocale('AU', 'en'), Country.world);
      expect(Country.fromLocale('NL', 'nl'), Country.nl);
      expect(Country.world.savingsGap, isNull);
    });
  });

  group('time zone and hemisphere', () {
    test('the town time zone wins, and survives a restart', () {
      final s = Settings(
          country: Country.world, placeName: 'Tokyo', lat: 35.7, lon: 139.7)
        ..setPlace(const Place('Sydney', -33.9, 151.2, null, 'AU',
            'Australia/Sydney'));
      expect(s.tzName, 'Australia/Sydney');
      expect(s.lat, lessThan(0));
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.tzName, 'Australia/Sydney');
      expect(back.placeCc, 'AU');
      // A town in a detailed country uses that country's zone.
      back
        ..country = Country.nl
        ..setPlace(Country.nl.defaultPlace);
      expect(back.tzName, 'Europe/Amsterdam');
    });

    test('panels do best facing the equator', () {
      double year(double lat, double lon, double azimuth) =>
          Settings(placeName: 'x', lat: lat, lon: lon, azimuthDeg: azimuth)
              .expectedYearlyKwh();
      expect(year(52, 5, 180), greaterThan(year(52, 5, 0) * 1.4));
      expect(year(-34, 151, 0), greaterThan(year(-34, 151, 180) * 1.4));
    });

    test('the Sunday message follows the low-sun half year', () {
      // 19 October 2026 and 19 April 2026 are no Sundays; take the 18th/19th.
      final octSunday = DateTime(2026, 10, 18, 9);
      final aprSunday = DateTime(2026, 4, 19, 9);
      expect(weeklySlotFor(octSunday, latitude: 52), isNotNull);
      expect(weeklySlotFor(aprSunday, latitude: 52), isNull);
      expect(weeklySlotFor(octSunday, latitude: -34), isNull);
      expect(weeklySlotFor(aprSunday, latitude: -34), isNotNull);
      expect(weeklySlotFor(octSunday, latitude: 1.3), isNull);
    });
  });

  group('sun from clouds', () {
    test('clear sky is bright, overcast dim, night zero', () {
      final clear = cloudEstimatedGhi(30, 0);
      expect(clear, inInclusiveRange(800, 1000));
      expect(cloudEstimatedGhi(30, 100), closeTo(clear * 0.25, 1));
      expect(cloudEstimatedGhi(30, 50), greaterThan(clear * 0.8));
      expect(cloudEstimatedGhi(95, 0), 0);
    });

    test('rows without radiation are estimated and flagged', () {
      final body = jsonEncode({
        'weather': [
          for (var h = 0; h < 24; h++)
            {
              'timestamp':
                  '2026-10-20T${h.toString().padLeft(2, '0')}:00:00+00:00',
              'solar': null,
              'cloud_cover': 20,
              'temperature': 22,
              'wind_speed': 10,
            }
        ]
      });
      // Sydney: midday is around 01-02 UTC.
      final steps = parseBrightSky(body, -33.9, 151.2);
      expect(steps.every((s) => s.estimated), isTrue);
      final best = steps.reduce((a, b) => a.ghi > b.ghi ? a : b);
      expect(best.ghi, greaterThan(600));
      expect(best.startUtc.hour, inInclusiveRange(0, 3));
      // The flag survives the cache.
      final cache = ForecastCache(
          fetchedUtc: DateTime.utc(2026, 10, 20),
          lat: -33.9,
          lon: 151.2,
          steps: steps);
      final back = ForecastCache.fromJson(
          jsonDecode(jsonEncode(cache.toJson())) as Map<String, dynamic>);
      expect(back.steps.every((s) => s.estimated), isTrue);
    });

    test('measured rows are not flagged', () {
      final body = jsonEncode({
        'weather': [
          {
            'timestamp': '2026-10-20T12:00:00+00:00',
            'solar': 0.4,
            'cloud_cover': 20,
          }
        ]
      });
      expect(parseBrightSky(body, 52.1, 5.1).single.estimated, isFalse);
    });
  });

  group('review 23 October', () {
    test('today needs no forecast for hours already past', () {
      // Outside Europe the forecast starts a few hours before now.
      final day = DateTime(2026, 10, 23);
      final steps = [
        for (var h = 11; h < 24; h++)
          WeatherStep(
            startUtc: DateTime(2026, 10, 23, h).toUtc(),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 20,
            windMs: 2,
          ),
      ];
      expect(coversDaylight(steps, day), isFalse);
      expect(
          coversDaylight(steps, day, nowLocal: DateTime(2026, 10, 23, 12, 40)),
          isTrue);
      // Tomorrow still needs its morning.
      expect(
          coversDaylight(steps, day, nowLocal: DateTime(2026, 10, 22, 12)),
          isFalse);
    });

    test('the sun is estimated per hour, also between measured hours', () {
      final body = jsonEncode({
        'weather': [
          {'timestamp': '2026-06-20T11:00:00+00:00', 'solar': 0.5, 'cloud_cover': 10},
          {'timestamp': '2026-06-20T12:00:00+00:00', 'solar': null, 'cloud_cover': 10},
        ]
      });
      final steps = parseBrightSky(body, 52.1, 5.1);
      expect(steps.first.estimated, isFalse);
      expect(steps.last.estimated, isTrue);
      expect(steps.last.ghi, greaterThan(300), reason: 'not 0 any more');
      expect(mostlyEstimated(steps), isTrue);
      expect(mostlyEstimated([steps.first]), isFalse);
    });

    test('time zones follow the real borders', () {
      Place town(String name) => placesWorld.firstWhere((p) => p.name == name);
      expect(town('Odessa').tz, 'Europe/Kyiv');
      expect(town('Tulsa').tz, 'America/Chicago');
      expect(town('Coffs Harbour').tz, 'Australia/Sydney');
      expect(town('Uelen').tz, 'Asia/Anadyr');
    });

    test('search with plain letters', () {
      expect(searchWorldPlaces('nam dinh').map((p) => p.name),
          contains('Nam Định'));
      expect(searchWorldPlaces('santa cruz bo').first.cc, 'BO');
    });

    test('no watt limit claimed for other countries', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        // The first paragraph names no legal limit; the app's own cap may stay.
        expect(s.infoStekker(800, general: true).split('\n\n').first,
            isNot(contains('800')));
      }
    });
  });

  group('the town\'s clock', () {
    tearDown(() => usePlaceZone(null));

    test('Sydney\'s sun peaks around Sydney\'s noon, on Sydney\'s day',
        () async {
      usePlaceZone('Australia/Sydney');
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2026, 12, 1),
              cloudFactorPerDay: const [1.0, 1.0, 1.0])
          .forecast(latitude: -33.9, longitude: 151.2, days: 3);
      final byDay = groupByLocalDay(steps);
      final day = byDay[DateTime(2026, 12, 2)]!;
      final peak = day.reduce((a, b) => a.ghi > b.ghi ? a : b);
      final local = placeTime(peak.startUtc);
      expect(local.hour, inInclusiveRange(11, 13));
      // Night in Sydney is dark, whatever the phone's clock says.
      for (final s in day) {
        final h = placeTime(s.startUtc).hour;
        if (h < 4 || h > 21) expect(s.ghi, 0, reason: 'hour $h');
      }
    });

    test('wall times go back to the same moment', () {
      usePlaceZone('America/Los_Angeles');
      final wall = DateTime(2026, 7, 1, 9, 30);
      final utc = placeToUtc(wall);
      expect(utc, DateTime.utc(2026, 7, 1, 16, 30));
      expect(placeTime(utc), wall);
    });

    test('search within one country', () {
      final jp = searchWorldPlaces('', cc: 'JP');
      expect(jp, isNotEmpty);
      expect(jp.every((p) => p.cc == 'JP'), isTrue);
      expect(jp.first.name, 'Tokyo');
      // Fixer 10 (r19): in one country one letter finds towns.
      expect(searchWorldPlaces('t', cc: 'JP'), isNotEmpty);
      expect(searchWorldPlaces('t'), isEmpty);
      expect(searchWorldPlaces('san', cc: 'CL').every((p) => p.cc == 'CL'),
          isTrue);
      expect(worldCountryNames.keys, contains('XK'));
    });
  });

  testWidgets('onboarding: search a town abroad, panels turn north',
      (t) async {
    t.view.physicalSize = const Size(1080, 4000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    t.platformDispatcher.localeTestValue = const Locale('en', 'AU');
    addTearDown(t.platformDispatcher.clearLocaleTestValue);
    useLanguage(AppLanguage.en);
    Settings? done;
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)],
      locale: const Locale('en'),
      home: OnboardingScreen(onFinished: (s) => done = s),
    ));
    // An Australian phone starts with Australia chosen (one line).
    expect(find.textContaining('Australia · English'), findsOneWidget);
    await answerPanelsYesIfOpen(t);
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
    // The town field comes after the country field.
    await t.enterText(find.byType(TextField).last, 'Perth');
    await t.pumpAndSettle();
    await t.tap(find.text('Perth').last);
    await t.pumpAndSettle();
    // Review 7, fix 7: the roof's direction is in Settings (north by
    // default south of the equator, kept from the town); the start shows
    // two chips. Fix 17: Australia has no word for a balcony set in the
    // rules: the neutral "Plug-in panels".
    expect(find.byKey(const ValueKey('dak_details')), findsNothing);
    expect(
        find.descendant(
            of: find.byKey(const ValueKey('plek_plugInOnly')),
            matching: find.text(S.stekkerDeel)),
        findsOneWidget);
    expect(find.text(S.balkonsetKnop), findsNothing);
    expect(done, isNull);
  });
}
