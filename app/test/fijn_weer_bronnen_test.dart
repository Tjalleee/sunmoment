// Finer weather on (kFineWeather, 28 November 2026): which weather services
// a forecast holds (the v3 point's source flags, weer/fine_tiles.py), how
// that reaches Today's source line and its credit, and the credits the
// licences ask for (DMI, ECMWF, NOAA; internal notes).
import 'dart:io';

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
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/knmi_nl.dart' show KnmiUse;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/today.dart' show weerBronFor, weerKortFor;

void main() {
  final fine = File('test/fixtures/weer_v3_p_50_0.bin').readAsBytesSync();
  final morning = DateTime.utc(2026, 10, 23, 6);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    fineWeatherEnabled = true;
  });
  tearDown(() => fineWeatherEnabled = kFineWeather);

  group('the services of a v3 point', () {
    test('the flags as weer/fine_tiles.py writes them', () {
      expect(FineSource.ecmwfIfs, 16);
      expect(FineSource.noaaHrrr, 32);
      expect(FineSource.dmiDini, 128);
      expect(weatherServicesOf(null), ['DWD']);
      expect(weatherServicesOf(0), ['DWD']);
      // KNMI is marked per hour, not here.
      expect(weatherServicesOf(FineSource.knmi), ['DWD']);
      expect(weatherServicesOf(FineSource.iconD2 | FineSource.iconEu), ['DWD']);
      expect(
          weatherServicesOf(
              FineSource.iconD2 | FineSource.dmiDini | FineSource.iconEu),
          ['DWD', 'DMI']);
      expect(weatherServicesOf(FineSource.iconGlobal | FineSource.ecmwfIfs),
          ['DWD', 'ECMWF']);
      expect(weatherServicesOf(FineSource.noaaHrrr | FineSource.ecmwfIfs),
          ['ECMWF', 'NOAA']);
    });

    test('the world source says which services, as the v3 index does',
        () async {
      final src = WorldTileSource(
        baseUrl: 'https://weer.example.dev',
        now: () => morning,
        store: WorldPackStore.memory(),
        fineStore: WorldPackStore.memory(),
        client: MockClient((r) async => http.Response.bytes(fine, 200)),
      );
      expect(src.attribution, 'Deutscher Wetterdienst (DWD), ICON');
      await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(src.attribution, 'Deutscher Wetterdienst (DWD), ICON');
      expect(forecastModelsOf(src), FineSource.iconD2 | FineSource.iconEu);
      src.lastFineSource =
          FineSource.iconGlobal | FineSource.ecmwfIfs | FineSource.noaaHrrr;
      expect(src.attribution,
          'Deutscher Wetterdienst (DWD), ICON; ECMWF IFS open data; NOAA HRRR');
      // Through the fallback: what it delivered.
      final both = FallbackWeatherSource(src, _Stations());
      await both.forecast(latitude: 52.1, longitude: 5.1);
      expect(forecastModelsOf(both), FineSource.iconD2 | FineSource.iconEu);
      final stationsFirst = FallbackWeatherSource(_Stations(), src);
      await stationsFirst.forecast(latitude: 52.1, longitude: 5.1);
      expect(forecastModelsOf(stationsFirst), isNull);
    });

    test('kept with the forecast, and read back', () async {
      final s = Settings(
          country: Country.world, placeName: 'X', lat: 52.1, lon: 5.1);
      final src = WorldTileSource(
        baseUrl: 'https://weer.example.dev',
        now: () => morning,
        store: WorldPackStore.memory(),
        fineStore: WorldPackStore.memory(),
        client: MockClient((r) async => http.Response.bytes(fine, 200)),
      );
      final got = await fetchForecast(s, source: src);
      expect(got.models, FineSource.iconD2 | FineSource.iconEu);
      final kept = await ForecastCache.load();
      expect(kept!.models, FineSource.iconD2 | FineSource.iconEu);
      final again = ForecastCache.fromJson(kept.toJson());
      expect(again.models, kept.models);
      // A cache from before: no field, DWD.
      final old = kept.toJson()..remove('m');
      expect(ForecastCache.fromJson(old).models, isNull);
    });
  });

  group('Today: the source line and its credit', () {
    test('DWD alone: as before', () {
      for (final m in [null, 0, FineSource.iconD2 | FineSource.iconEu]) {
        expect(weerKortFor(KnmiUse.none, m), S.weerKort);
        expect(weerKortFor(KnmiUse.mixed, m), S.weerKortKnmiDwd);
        expect(weerKortFor(KnmiUse.all, m), S.weerKortKnmi);
        expect(weerBronFor(KnmiUse.none, m, noPanels: false), S.weerdataKort);
        expect(weerBronFor(KnmiUse.none, m, noPanels: true),
            S.weerdataKortZonder);
        expect(weerBronFor(KnmiUse.mixed, m, noPanels: false),
            '${S.weerdataKort}\n\n${S.knmiBron}');
      }
    });

    test('other services named only when their data is in it', () {
      useLanguage(AppLanguage.nl);
      expect(weerKortFor(KnmiUse.none, FineSource.iconEu | FineSource.dmiDini),
          'Weer: DWD, DMI');
      expect(
          weerKortFor(KnmiUse.none, FineSource.iconGlobal | FineSource.ecmwfIfs),
          'Weer: DWD, ECMWF');
      expect(weerKortFor(KnmiUse.none, FineSource.noaaHrrr | FineSource.ecmwfIfs),
          'Weer: ECMWF, NOAA');
      expect(weerKortFor(KnmiUse.mixed, FineSource.iconD2 | FineSource.dmiDini),
          'Weer: KNMI, DWD, DMI');
      expect(
          weerBronFor(KnmiUse.none, FineSource.iconGlobal | FineSource.ecmwfIfs,
              noPanels: false),
          '${S.weerdataKort}\n\n${S.ecmwfBron}');
      expect(
          weerBronFor(KnmiUse.none, FineSource.noaaHrrr | FineSource.ecmwfIfs,
              noPanels: false),
          '${S.ecmwfBron}\n\n${S.noaaBron}');
      expect(
          weerBronFor(KnmiUse.none, FineSource.iconD2 | FineSource.dmiDini,
              noPanels: true),
          '${S.weerdataKortZonder}\n\n${S.dmiBron}');
    });

    test('in Arabic and Japanese, the language\'s own list', () {
      useLanguage(AppLanguage.ja);
      expect(weerKortFor(KnmiUse.none, FineSource.iconEu | FineSource.dmiDini),
          '天気：DWD、DMI');
      useLanguage(AppLanguage.ar);
      expect(weerKortFor(KnmiUse.none, FineSource.iconEu | FineSource.dmiDini),
          'الطقس: \u2068DWD\u2069، \u2068DMI\u2069');
      useLanguage(AppLanguage.nl);
    });
  });

  group('the credits the licences ask for', () {
    test('every language: the services, the licence, changed', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.weerdata,
            allOf(contains('DWD'), contains('DMI'), contains('ECMWF'),
                contains('NOAA'), contains('CC BY 4.0')),
            reason: l.name);
        // ECMWF's Terms of Use: its full name, the source, the licence.
        expect(
            s.ecmwfBron,
            allOf(
                contains('European Centre for Medium-Range Weather Forecasts'),
                contains('ECMWF)'.replaceAll(')', l == AppLanguage.ja ? '）' : ')')),
                contains('www.ecmwf.int'),
                contains('CC BY 4.0'),
                contains('SunMoment')),
            reason: l.name);
        expect(s.dmiBron, allOf(contains('DMI'), contains('CC BY 4.0')),
            reason: l.name);
        expect(s.noaaBron, contains('NOAA'), reason: l.name);
        // Not CC BY: NOAA's own terms (internal notes-...).
        expect(s.noaaBron, isNot(contains('CC BY')), reason: l.name);
        expect(s.weerKortVan('DWD, ECMWF'), contains('DWD, ECMWF'),
            reason: l.name);
        // The v3 point: about 10 km, no longer 25-30.
        expect(s.privacyTekst, isNot(contains('25')), reason: l.name);
      }
      final en = Strings.of(AppLanguage.en);
      expect(
          en.ecmwfBron,
          startsWith('This service is based on data and products of the '
              'European Centre for Medium-Range Weather Forecasts (ECMWF).'));
      expect(en.ecmwfBron, contains('ECMWF does not accept any liability'));
    });

    testWidgets('"Privacy en bronnen" shows the ECMWF credit', (t) async {
      useLanguage(AppLanguage.nl);
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl', 'NL')],
        locale: const Locale('nl', 'NL'),
        home: const PrivacyScreen(languageCode: 'nl'),
      ));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('bron_ecmwf')), findsOneWidget);
      expect(find.text(S.ecmwfBron), findsOneWidget);
      expect(find.text(S.weerdata), findsOneWidget);
    });
  });
}

/// A station source that always answers (Bright Sky's place in the
/// fallback).
class _Stations implements WeatherSource {
  @override
  String get attribution => 'Deutscher Wetterdienst (DWD) via Bright Sky';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    final start = DateTime.utc(2026, 10, 23);
    return [
      for (var h = 0; h < 48; h++)
        WeatherStep(
          startUtc: start.add(Duration(hours: h)),
          duration: const Duration(hours: 1),
          ghi: 100,
          dni: 50,
          dhi: 50,
          temperatureC: 10,
          windMs: 2,
        ),
    ];
  }
}
