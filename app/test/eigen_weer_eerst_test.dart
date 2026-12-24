// Own weather first (kOwnWeatherFirst, on since 10 December 2026, version
// 1.0.26; internal notes): in the ten detailed countries an Android
// phone now asks our own weather packs at Bunny.net first, and Bright Sky
// only when those fail or are too old, as everywhere else. What the user
// sees: which service is asked first, the fallback when the CDN fails,
// Today's source line, the list "Wat deed de app online?" and the privacy
// texts.
//
//   cd app && TZ=UTC flutter test test/eigen_weer_eerst_test.dart
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/knmi_nl.dart' show KnmiUse;
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/today.dart' show weerKortFor;

/// One fake network for both services: what was asked, in order.
class _Net {
  final asked = <Uri>[];
  final Uint8List pack;
  final String stations;

  /// The CDN answers (a v3 pack) or fails with [cdnStatus].
  int cdnStatus = 200;
  _Net(this.pack, this.stations);

  http.Client get cdn => MockClient((r) async {
        asked.add(r.url);
        if (cdnStatus != 200) return http.Response('', cdnStatus);
        return http.Response.bytes(pack, 200);
      });

  http.Client get brightSky => MockClient((r) async {
        asked.add(r.url);
        return http.Response(stations, 200);
      });

  List<String> get hosts => [for (final u in asked) u.host];
}

void main() {
  final pack = File('test/fixtures/weer_v3_p_50_0.bin').readAsBytesSync();
  final stations =
      File('test/fixtures/brightsky_sample.json').readAsStringSync();
  // The pack's morning (as test/fijn_weer_bronnen_test.dart), and a
  // moment in the Bright Sky sample (13 October 2026).
  final morning = DateTime.utc(2026, 10, 23, 6);
  final stationsDay = DateTime.utc(2026, 10, 13, 9);
  const cdnHost = 'weer.example.dev';
  const brightSkyHost = 'api.brightsky.dev';

  late _Net net;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    fineWeatherEnabled = true;
    net = _Net(pack, stations);
    resetForecastFetch();
  });
  tearDown(() {
    fineWeatherEnabled = kFineWeather;
    debugDefaultTargetPlatformOverride = null;
    debugForecastSource = null;
  });

  /// The source a phone uses for Utrecht, with the fake network.
  WeatherSource utrechtSource({DateTime? now, bool ownFirst = kOwnWeatherFirst}) =>
      weatherSourceFor(
        detailedCountry: true,
        netherlands: true,
        ownFirst: ownFirst,
        world: WorldTileSource(
          baseUrl: 'https://$cdnHost',
          now: () => now ?? morning,
          store: WorldPackStore.memory(),
          fineStore: WorldPackStore.memory(),
          client: net.cdn,
        ),
        stations: BrightSkyWeatherSource(client: net.brightSky),
      );

  group('the switch', () {
    test('is on in this version', () {
      expect(kOwnWeatherFirst, isTrue);
      expect(kKnmiForecastNl, isFalse,
          reason: 'KNMI stays off (owner, 10 December 2026)');
    });
  });

  group('Android in the ten countries', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);

    test('asks our own pack first; Bright Sky is not asked', () async {
      final src = utrechtSource();
      final steps = await src.forecast(latitude: 52.09, longitude: 5.12);
      expect(steps, isNotEmpty);
      expect(net.hosts, isNotEmpty);
      expect(net.hosts.toSet(), {cdnHost});
      // The pack holds ICON-D2 and ICON-EU here: Today says DWD.
      expect(forecastModelsOf(src), FineSource.iconD2 | FineSource.iconEu);
      useLanguage(AppLanguage.nl);
      expect(weerKortFor(KnmiUse.none, forecastModelsOf(src)),
          'Weer: Duitse weerdienst (DWD)');
    });

    test('the CDN fails: Bright Sky after it, with the place rounded',
        () async {
      net.cdnStatus = 503;
      final src = utrechtSource();
      final steps = await withClock(Clock.fixed(stationsDay),
          () => src.forecast(latitude: 52.137, longitude: 5.163));
      expect(steps, isNotEmpty);
      // First our files, then Bright Sky, once.
      expect(net.hosts.first, cdnHost);
      expect(net.hosts.last, brightSkyHost);
      expect(net.hosts.where((h) => h == brightSkyHost), hasLength(1));
      final asked = net.asked.last.queryParameters;
      expect(asked['lat'], '52.1');
      expect(asked['lon'], '5.2');
      // From Bright Sky: no pack services, Today says DWD as before.
      expect(forecastModelsOf(src), isNull);
      useLanguage(AppLanguage.nl);
      expect(weerKortFor(KnmiUse.none, forecastModelsOf(src)),
          'Weer: Duitse weerdienst (DWD)');
    });

    test('the CDN cannot be reached: Bright Sky after it', () async {
      final src = weatherSourceFor(
        detailedCountry: true,
        world: WorldTileSource(
          baseUrl: 'https://$cdnHost',
          now: () => morning,
          store: WorldPackStore.memory(),
          fineStore: WorldPackStore.memory(),
          client: MockClient((r) async {
            net.asked.add(r.url);
            throw const SocketException('no route');
          }),
        ),
        stations: BrightSkyWeatherSource(client: net.brightSky),
      );
      final steps = await withClock(Clock.fixed(stationsDay),
          () => src.forecast(latitude: 52.1, longitude: 5.1));
      expect(steps, isNotEmpty);
      expect(net.hosts.first, cdnHost);
      expect(net.hosts.last, brightSkyHost);
    });

    test('a pack older than 30 hours: Bright Sky is asked and used',
        () async {
      // The same pack, two days later.
      final src = utrechtSource(now: morning.add(const Duration(days: 2)));
      await withClock(Clock.fixed(stationsDay),
          () => src.forecast(latitude: 52.1, longitude: 5.1));
      expect(net.hosts.first, cdnHost);
      expect(net.hosts, contains(brightSkyHost));
      expect(forecastModelsOf(src), isNull);
    });

    test('"Wat deed de app online?" shows our weather files, not Bright Sky',
        () async {
      await utrechtSource().forecast(latitude: 52.1, longitude: 5.1);
      final services = {for (final e in await recentNetLog()) e.service};
      expect(services, contains(NetService.weatherFiles));
      expect(services, isNot(contains(NetService.brightSky)));
    });

    test('with the switch off it was Bright Sky first (as before 1.0.26)',
        () async {
      final src = utrechtSource(ownFirst: false);
      await withClock(Clock.fixed(stationsDay),
          () => src.forecast(latitude: 52.1, longitude: 5.1));
      expect(net.hosts.first, brightSkyHost);
    });

    test('a kept Bright Sky forecast is fetched again once', () async {
      // After the update the place's kind is 'w': the forecast kept from
      // Bright Sky ('st') is not used as fresh; the next one is.
      final s = Settings(
          country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      expect(forecastSourceKey(s), 'w');
      final now = DateTime.now().toUtc();
      final kept = [
        for (var h = 0; h < 48; h++)
          WeatherStep(
              startUtc: now.add(Duration(hours: h)),
              duration: const Duration(hours: 1),
              ghi: 100,
              dni: 0,
              dhi: 100,
              temperatureC: 10,
              windMs: 2),
      ];
      await ForecastCache(
              fetchedUtc: now.subtract(const Duration(minutes: 2)),
              lat: 52.1,
              lon: 5.1,
              steps: kept,
              source: 'st')
          .save();
      var calls = 0;
      debugForecastSource = (_) => _Counting(kept, () => calls++);
      await fetchForecast(s);
      expect(calls, 1);
      await fetchForecast(s);
      expect(calls, 1);
    });
  });

  group('iPhone and iPad: never Bright Sky', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);

    test('the CDN fails: no forecast from Bright Sky', () async {
      net.cdnStatus = 503;
      final src = utrechtSource();
      await expectLater(src.forecast(latitude: 52.1, longitude: 5.1),
          throwsA(isA<WeatherUnavailable>()));
      expect(net.hosts, isNot(contains(brightSkyHost)));
    });
  });

  group('the privacy texts say so', () {
    test('every language: our files first, Bright Sky after them', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final weather = s.privacyTekst.split('\n\n')[1];
        expect(weather.indexOf('Bunny.net'), greaterThanOrEqualTo(0),
            reason: l.name);
        expect(weather.indexOf('Bright Sky'),
            greaterThan(weather.indexOf('Bunny.net')),
            reason: '${l.name}: Bright Sky is named before our own files');
        expect(weather.toLowerCase(), contains('android'), reason: l.name);
        // The short points: our files, then Bright Sky as the fallback.
        final points = s.privacyPuntenWeer;
        expect(points, hasLength(3), reason: l.name);
        expect(points[1], contains('Bunny.net'), reason: l.name);
        expect(points[1], isNot(contains('Bright Sky')), reason: l.name);
        expect(points[2], contains('Bright Sky'), reason: l.name);
        expect(points[2].toLowerCase(), contains('android'), reason: l.name);
        expect(points[2], contains('iPad'), reason: l.name);
      }
    });

    test('no language still says "first in the ten countries"', () {
      for (final (l, words) in [
        (AppLanguage.nl, 'tien uitgewerkte'),
        (AppLanguage.en, 'ten detailed'),
        (AppLanguage.de, 'zehn ausführlichen'),
        (AppLanguage.fr, 'dix pays'),
        (AppLanguage.da, 'ti fuldt'),
      ]) {
        final s = Strings.of(l);
        expect(s.privacyTekst, isNot(contains(words)), reason: l.name);
        expect(s.privacyPuntenWeer.join(' '), isNot(contains(words)),
            reason: l.name);
      }
    });

    test('Arabic and Hebrew: the new numbers in an isolate', () {
      for (final l in [AppLanguage.ar, AppLanguage.he]) {
        final s = Strings.of(l);
        expect(s.privacyPuntenWeer[2], contains('\u206610\u2069'),
            reason: l.name);
        final weather = s.privacyTekst.split('\n\n')[1];
        final fallback = weather.substring(weather.indexOf('Bright Sky'));
        expect(fallback, contains('\u206610\u2069'), reason: l.name);
      }
    });

    testWidgets('"Privacy en bronnen": our files first, Bright Sky last',
        (t) async {
      useLanguage(AppLanguage.nl);
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(const MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [Locale('nl')],
        locale: Locale('nl'),
        home: PrivacyScreen(languageCode: 'nl', country: Country.nl),
      ));
      await t.pumpAndSettle();
      final own = find.textContaining('Je verwachting is gemaakt');
      final backup = find.textContaining('Bright Sky is alleen een reserve');
      expect(own, findsOneWidget);
      expect(backup, findsOneWidget);
      expect(t.getTopLeft(own).dy, lessThan(t.getTopLeft(backup).dy));
      expect(find.textContaining('tien uitgewerkte'), findsNothing);
    });
  });
}

class _Counting implements WeatherSource {
  final List<WeatherStep> steps;
  final void Function() onCall;
  _Counting(this.steps, this.onCall);
  @override
  String get attribution => 'test';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    onCall();
    return steps;
  }
}
