// KNMI for the Netherlands (kKnmiForecastNl, 21 November 2026): the
// KNMI hours of our own weather pack ("k", weer/knmi_harmonie.py) replace
// those hours of the forecast, only with the switch on and only in the
// Netherlands; the source line then says KNMI, and only then.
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
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/knmi_nl.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/today.dart';

final _run = DateTime.utc(2026, 11, 21, 12);
const _hour = Duration(hours: 1);

/// Hourly steps from [first]: [n] hours of [ghi] W/m², all diffuse.
List<WeatherStep> _steps(DateTime first, int n,
        {double ghi = 100, bool knmi = false, double temp = 8}) =>
    [
      for (var i = 0; i < n; i++)
        WeatherStep(
            startUtc: first.add(_hour * i),
            duration: _hour,
            ghi: ghi,
            dni: 0,
            dhi: ghi,
            temperatureC: temp,
            windMs: 3,
            knmi: knmi)
    ];

/// A station-like source (MOSMIX via Bright Sky in the app).
class _Stations implements WeatherSource {
  int asked = 0;
  @override
  String get attribution => 'Deutscher Wetterdienst (DWD) via Bright Sky';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude, required double longitude, int days = 2}) async {
    asked++;
    return _steps(DateTime.utc(2026, 11, 21), 96);
  }
}

/// A v2 pack around Utrecht (cell 208_20) with [k] as its KNMI field.
String _pack({Map<String, Object>? k}) => jsonEncode({
      'v': 2,
      'res': 4,
      'run': '2026-11-21T12:00Z',
      'first': '2026-11-21T12:00Z',
      'hours': 120,
      'cells': {
        '208_20': {
          'b': List.filled(120, 0),
          'd': List.filled(120, 50),
          't': List.filled(120, 60),
          'k': ?k,
        }
      },
    });

Map<String, Object> _k({int n = 48, int d = 300}) => {
      'f': '2026-11-21T14:00Z',
      'b': List.filled(n, 0),
      'd': List.filled(n, d),
      't': List.filled(n, 40),
    };

WorldTileSource _world(String pack, List<Uri> asked) => WorldTileSource(
      baseUrl: 'https://weer.example.dev',
      now: () => _run.add(const Duration(hours: 4)),
      store: WorldPackStore.memory(),
      client: MockClient((r) async {
        asked.add(r.url);
        return http.Response(pack, 200);
      }),
    );

void main() {
  // KNMI's hours ride in the v2 cells ("k"); a v3 point has none yet (its
  // KNMI bit is reserved, weer/fine_tiles.py). These tests are about the
  // v2 packs, so v3 (kFineWeather) is off here.
  setUp(() => fineWeatherEnabled = false);
  tearDown(() {
    knmiForecastNlEnabled = kKnmiForecastNl;
    fineWeatherEnabled = kFineWeather;
  });

  test('the switch is off by default', () {
    expect(kKnmiForecastNl, isFalse);
    expect(knmiForecastNlEnabled, isFalse);
  });

  group('splice', () {
    test('KNMI hours replace the same hours, blend at the end', () {
      final base = _steps(DateTime.utc(2026, 11, 21), 72);
      final knmi = _steps(DateTime.utc(2026, 11, 21, 14), 48, ghi: 300, knmi: true);
      final out = spliceKnmi(base, knmi);
      expect(out.length, base.length);
      expect(out[13].ghi, 100); // before KNMI
      expect(out[13].knmi, isFalse);
      expect(out[14].ghi, 300);
      expect(out[14].knmi, isTrue);
      // The last 6 KNMI hours step down evenly to the base.
      final seam = [for (var h = 14 + 41; h <= 14 + 48; h++) out[h].ghi];
      expect(seam.first, 300);
      expect(seam.last, 100);
      for (var i = 1; i < seam.length; i++) {
        expect(seam[i - 1] - seam[i], closeTo(200 / 7, 1e-9));
      }
      expect(out[14 + 47].knmi, isTrue); // blended: partly KNMI
      expect(out[14 + 48].knmi, isFalse);
      expect(identical(spliceKnmi(base, const []), base), isTrue);
    });

    test('which source the hours with sun come from', () {
      final from = DateTime.utc(2026, 11, 21, 8);
      final to = DateTime.utc(2026, 11, 23);
      final none = _steps(DateTime.utc(2026, 11, 21), 72);
      expect(knmiUseOf(none, from, to), KnmiUse.none);
      final all = _steps(DateTime.utc(2026, 11, 21), 72, knmi: true);
      expect(knmiUseOf(all, from, to), KnmiUse.all);
      final mixed = spliceKnmi(
          none, _steps(DateTime.utc(2026, 11, 21, 14), 10, ghi: 300, knmi: true));
      expect(knmiUseOf(mixed, from, to), KnmiUse.mixed);
      // Hours without sun do not count.
      final dark = [
        ..._steps(DateTime.utc(2026, 11, 21, 8), 40, knmi: true),
        ..._steps(DateTime.utc(2026, 11, 22, 23), 1, ghi: 0),
      ];
      expect(knmiUseOf(dark, from, to), KnmiUse.all);
    });
  });

  group('pack field "k"', () {
    test('read only when asked; bad numbers give no KNMI hours', () {
      final body = _pack(k: _k());
      expect(pickWorldCell(body, 52.1, 5.1).containsKey('k'), isFalse);
      final cell = pickWorldCell(body, 52.1, 5.1, knmi: true);
      final steps = knmiCellSteps(cell, 52.1, 5.1);
      expect(steps.length, 48);
      expect(steps.first.startUtc, DateTime.utc(2026, 11, 21, 14));
      expect(steps.first.ghi, 300);
      expect(steps.first.temperatureC, 4);
      expect(steps.every((s) => s.knmi), isTrue);
      expect(knmiCellSteps({'k': _k(d: 5000)}, 52.1, 5.1), isEmpty);
      expect(knmiCellSteps({'k': 'x'}, 52.1, 5.1), isEmpty);
      expect(knmiCellSteps(const {}, 52.1, 5.1), isEmpty);
    });

    test('an old pack without "k" and the switch off: as before', () async {
      final asked = <Uri>[];
      final world = _world(_pack(k: _k()), asked);
      final steps = await world.forecast(latitude: 52.1, longitude: 5.1);
      expect(world.lastKnmiSteps, isEmpty); // switch off: "k" not read
      expect(steps.any((s) => s.knmi), isFalse);
    });
  });

  group('the source', () {
    test('off: the base forecast exactly, no extra request', () async {
      final asked = <Uri>[];
      final stations = _Stations();
      final src = KnmiNlWeatherSource(stations, _world(_pack(k: _k()), asked));
      final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(asked, isEmpty);
      expect(steps.any((s) => s.knmi), isFalse);
      expect(src.attribution, stations.attribution);
    });

    test('on: KNMI hours from our own pack, nothing from KNMI itself',
        () async {
      knmiForecastNlEnabled = true;
      final asked = <Uri>[];
      final src =
          KnmiNlWeatherSource(_Stations(), _world(_pack(k: _k()), asked));
      final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
      // One request, to our own files (Bunny in the app); never to KNMI.
      expect(asked.map((u) => u.host), ['weer.example.dev']);
      expect(steps.where((s) => s.knmi).length, 48);
      expect(steps[14].ghi, 300);
      expect(steps[13].knmi, isFalse);
      expect(src.usedKnmi, isTrue);
      expect(src.attribution, startsWith('KNMI'));
    });

    test('on, but the pack has no KNMI or cannot be had: the base', () async {
      knmiForecastNlEnabled = true;
      for (final pack in [_pack(), 'not json']) {
        final src = KnmiNlWeatherSource(_Stations(), _world(pack, []));
        final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
        expect(steps.any((s) => s.knmi), isFalse);
        expect(steps.length, 96);
      }
    });

    test('the world files as the base (iPhone): asked once', () async {
      knmiForecastNlEnabled = true;
      final asked = <Uri>[];
      final world = _world(_pack(k: _k()), asked);
      final src = KnmiNlWeatherSource(world, world);
      final steps = await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(asked.length, 1);
      expect(steps.where((s) => s.knmi).length, 48);
    });

    test('only in the Netherlands, only with the switch', () {
      // Without world files (tests: no WEATHER_TILES_URL) never KNMI.
      knmiForecastNlEnabled = true;
      expect(weatherSourceFor(detailedCountry: true, netherlands: true),
          isNot(isA<KnmiNlWeatherSource>()));
      knmiForecastNlEnabled = false;
      expect(weatherSourceFor(detailedCountry: true, netherlands: true),
          isNot(isA<KnmiNlWeatherSource>()));
      expect(weatherSourceFor(detailedCountry: true, netherlands: false),
          isNot(isA<KnmiNlWeatherSource>()));
    });
  });

  group('the cache', () {
    test('keeps the KNMI hours; without them the same JSON as before', () {
      final plain = ForecastCache(
          fetchedUtc: _run, lat: 52.1, lon: 5.1, steps: _steps(_run, 3));
      expect(plain.toJson().containsKey('k'), isFalse);
      final steps = [..._steps(_run, 1), ..._steps(_run.add(_hour), 2, knmi: true)];
      final back = ForecastCache.fromJson(jsonDecode(jsonEncode(
          ForecastCache(fetchedUtc: _run, lat: 52.1, lon: 5.1, steps: steps)
              .toJson())) as Map<String, dynamic>);
      expect([for (final s in back.steps) s.knmi], [false, true, true]);
    });
  });

  group('texts', () {
    test('Dutch exactly; every language names KNMI', () {
      final nl = Strings.of(AppLanguage.nl);
      expect(nl.weerKortKnmi, 'Weer: KNMI');
      expect(nl.weerKortKnmiDwd, 'Weer: KNMI en Duitse weerdienst (DWD)');
      expect(nl.knmiBron, 'Bron: KNMI, CC BY 4.0, bewerkt');
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.weerKortKnmi, contains('KNMI'), reason: l.name);
        expect(s.weerKortKnmiDwd, allOf(contains('KNMI'), contains('DWD')),
            reason: l.name);
        expect(s.knmiBron, allOf(contains('KNMI'), contains('CC BY 4.0')),
            reason: l.name);
      }
    });

    test('the source line per use', () {
      expect(weerKortFor(KnmiUse.none), S.weerKort);
      expect(weerKortFor(KnmiUse.all), S.weerKortKnmi);
      expect(weerKortFor(KnmiUse.mixed), S.weerKortKnmiDwd);
    });
  });

  group('screens', () {
    void prefs() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    }

    Widget app(Widget home) => MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: home,
        );

    Future<void> settle(WidgetTester t) async {
      for (var i = 0; i < 12; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    final day = DateTime(2026, 11, 3);

    Future<void> today(WidgetTester t, WeatherSource weather) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      String? stored;
      ShiftLog.read = () async => stored;
      ShiftLog.write = (v) async => stored = v;
      await t.pumpWidget(app(TodayScreen(
        key: UniqueKey(),
        settings: Settings(
            country: Country.nl,
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            hasPanels: true,
            panels: 12,
            applianceIds: {'wasmachine'},
            timerMaxAheadHours: 24,
            timersConfirmed: true),
        weather: weather,
      )));
      await settle(t);
    }

    Future<void> at(Future<void> Function() body) => withClock(
        Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 9))),
        body);

    WeatherSource marked(bool Function(DateTime) isKnmi) => _Marked(
        FakeWeatherSource(
            firstDayUtc: DateTime.utc(day.year, day.month, day.day),
            cloudFactorPerDay: const [1.0, 1.0, 1.0]),
        isKnmi);

    for (final on in [false, true]) {
      testWidgets('Today, all hours from KNMI, switch ${on ? 'on' : 'off'}',
          (t) async {
        prefs();
        knmiForecastNlEnabled = on;
        await at(() async {
          await today(t, marked((_) => true));
          expect(find.text(on ? 'Weer: KNMI' : S.weerKort), findsOneWidget);
          if (!on) expect(find.text('Weer: KNMI'), findsNothing);
        });
      });
    }

    testWidgets('Today, KNMI first, DWD later: both named', (t) async {
      prefs();
      knmiForecastNlEnabled = true;
      await at(() async {
        final cut = placeToUtc(DateTime(day.year, day.month, day.day + 1, 12));
        await today(t, marked((h) => h.isBefore(cut)));
        expect(find.text('Weer: KNMI en Duitse weerdienst (DWD)'), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('weer_bron')));
        await t.pumpAndSettle();
        expect(find.textContaining('Bron: KNMI, CC BY 4.0, bewerkt'), findsOneWidget);
      });
    });

    testWidgets('Today without KNMI hours, switch on: DWD, no KNMI credit',
        (t) async {
      prefs();
      knmiForecastNlEnabled = true;
      await at(() async {
        await today(t, marked((_) => false));
        expect(find.text(S.weerKort), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('weer_bron')));
        await t.pumpAndSettle();
        expect(find.textContaining('KNMI'), findsNothing);
      });
    });

    testWidgets('KNMI credit on Privacy & sources only when used',
        (t) async {
      Future<void> show(List<WeatherStep> steps) async {
        await t.pumpWidget(app(Scaffold(
            body: KnmiCredit(
                load: () async => ForecastCache(
                    fetchedUtc: _run, lat: 52.1, lon: 5.1, steps: steps)))));
        await t.pumpAndSettle();
      }

      await show(_steps(_run, 3));
      expect(find.byKey(const ValueKey('bron_knmi')), findsNothing);
      await show(_steps(_run, 3, knmi: true));
      expect(find.text('Bron: KNMI, CC BY 4.0, bewerkt'), findsOneWidget);
    });

    testWidgets('Privacy & sources: no KNMI line with the switch off',
        (t) async {
      prefs();
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await ForecastCache(
              fetchedUtc: _run,
              lat: 52.1,
              lon: 5.1,
              steps: _steps(_run, 3, knmi: true))
          .save();
      await t.pumpWidget(app(const PrivacyScreen(languageCode: 'nl')));
      await t.pumpAndSettle();
      expect(find.byType(KnmiCredit), findsNothing);
      knmiForecastNlEnabled = true;
      await t.pumpWidget(app(PrivacyScreen(key: UniqueKey(), languageCode: 'nl')));
      await settle(t);
      expect(find.byType(KnmiCredit), findsOneWidget);
    });
  });
}

/// [inner]'s steps, marked as KNMI where [isKnmi] says so (as a forecast
/// spliced by [KnmiNlWeatherSource]).
class _Marked implements WeatherSource {
  final WeatherSource inner;
  final bool Function(DateTime) isKnmi;
  _Marked(this.inner, this.isKnmi);
  @override
  String get attribution => inner.attribution;
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude, required double longitude, int days = 2}) async {
    final steps =
        await inner.forecast(latitude: latitude, longitude: longitude, days: days);
    return [
      for (final s in steps)
        WeatherStep(
            startUtc: s.startUtc,
            duration: s.duration,
            ghi: s.ghi,
            dni: s.dni,
            dhi: s.dhi,
            temperatureC: s.temperatureC,
            windMs: s.windMs,
            knmi: isKnmi(s.startUtc))
    ];
  }
}
