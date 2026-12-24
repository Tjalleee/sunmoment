// Update 2 (u2data): places, postcodes, DK zone of a village, stale world
// pack behind a fresh forecast, the phone's clock, one 'made at' moment
// (internal notes D46, D80, D81, D82).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart';

class _Fixed implements WeatherSource {
  final List<WeatherStep>? steps;
  int calls = 0;
  _Fixed(this.steps);
  @override
  String get attribution => 'fixed';
  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude, required double longitude, int days = 2}) async {
    calls++;
    if (steps == null) throw WeatherUnavailable('down');
    return steps!;
  }
}

List<WeatherStep> _steps({bool estimated = false}) => [
      for (var h = 0; h < 48; h++)
        WeatherStep(
            startUtc: DateTime.utc(2026, 11, 21).add(Duration(hours: h)),
            duration: const Duration(hours: 1),
            ghi: 100,
            dni: 0,
            dhi: 100,
            temperatureC: 10,
            windMs: 2,
            estimated: estimated),
    ];

/// A world pack of one cell at [lat], [lon], made at [run].
String _pack(DateTime run, double lat, double lon) {
  final (ci, cj) = cellOf(lat, lon, worldPackVersions.first.res);
  return jsonEncode({
    'v': 2,
    'res': worldPackVersions.first.res,
    'run': run.toIso8601String(),
    'first': run.toIso8601String(),
    'cells': {
      // Ronde 5, groep V (V12): as long as a real pack (ICON, 180 h),
      // so a pack of 45 h still has hours ahead of now.
      '${ci}_$cj': {
        'b': List.filled(120, 100),
        'd': List.filled(120, 50),
        't': List.filled(120, 100),
      }
    },
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final now = DateTime.utc(2026, 11, 21, 10);

  group('D81: a stale world pack waits behind a fresh forecast', () {
    WorldTileSource world(DateTime run) => WorldTileSource(
          baseUrl: 'https://weer.example.dev',
          now: () => now,
          store: WorldPackStore.memory(),
          client: MockClient(
              (_) async => http.Response(_pack(run, 40.4, -3.7), 200)),
        );

    test('world first, pack 45 h old: Bright Sky asked and used', () async {
      final fresh = _Fixed(_steps());
      final src = FallbackWeatherSource(
          world(now.subtract(const Duration(hours: 45))), fresh);
      final got = await src.forecast(latitude: 40.4, longitude: -3.7);
      expect(fresh.calls, 1);
      expect(got, same(fresh.steps));
      expect(src.runUtc, isNull);
    });

    test('world first, pack 10 h old: used, Bright Sky not asked', () async {
      final fresh = _Fixed(_steps());
      final src = FallbackWeatherSource(
          world(now.subtract(const Duration(hours: 10))), fresh);
      await src.forecast(latitude: 40.4, longitude: -3.7);
      expect(fresh.calls, 0);
      expect(src.runUtc, now.subtract(const Duration(hours: 10)));
    });

    test('stale pack kept when the other source is down', () async {
      final run = now.subtract(const Duration(hours: 45));
      final src = FallbackWeatherSource(world(run), _Fixed(null));
      final got = await src.forecast(latitude: 40.4, longitude: -3.7);
      expect(got, isNotEmpty);
      expect(src.runUtc, run);
    });

    test('stations first with clouds only beat a stale pack', () async {
      final clouds = _Fixed(_steps(estimated: true));
      final src = FallbackWeatherSource(
          clouds, world(now.subtract(const Duration(hours: 45))));
      expect(await src.forecast(latitude: 40.4, longitude: -3.7),
          same(clouds.steps));
      expect(src.runUtc, isNull);
    });
  });

  group('D82: the phone clock and one shown moment', () {
    setUp(debugResetPhoneClock);

    test('a CDN clock days away refuses the pack, with its own type',
        () async {
      final run = now.subtract(const Duration(hours: 6));
      final src = WorldTileSource(
        baseUrl: 'https://weer.example.dev',
        now: () => now,
        store: WorldPackStore.memory(),
        client: MockClient((_) async => http.Response(
            _pack(run, 52.1, 5.1), 200,
            headers: {
              'date': HttpDate.format(now.subtract(const Duration(days: 2)))
            })),
      );
      await expectLater(src.forecast(latitude: 52.1, longitude: 5.1),
          throwsA(isA<PhoneClockOff>()));
      expect(phoneClockSkew, const Duration(days: -2));
    });

    test('a CDN clock in step: served moment proves the clock', () async {
      final run = now.subtract(const Duration(hours: 6));
      final src = WorldTileSource(
        baseUrl: 'https://weer.example.dev',
        now: () => now,
        store: WorldPackStore.memory(),
        client: MockClient((_) async => http.Response(
            _pack(run, 52.1, 5.1), 200,
            headers: {'date': HttpDate.format(now)})),
      );
      await src.forecast(latitude: 52.1, longitude: 5.1);
      expect(forecastServedUtc(src), now);
      expect(phoneClockSkew, Duration.zero);
    });

    test('a small offset is noted, not refused', () {
      final off = notePhoneClock(
          HttpDate.format(now.add(const Duration(hours: 3))), now);
      expect(off, const Duration(hours: 3));
      expect(off!.abs() > kPhoneClockOff, isFalse);
    });

    test('shown moment: the model run when known, else the fetch', () {
      final fetched = DateTime.utc(2026, 11, 21, 7, 5);
      final run = DateTime.utc(2026, 11, 20, 12);
      expect(forecastShownAt(fetched, run), run);
      expect(forecastShownAt(fetched, null), fetched);
      final oldRun = DateTime.utc(2026, 11, 19, 12);
      expect(forecastShownAt(fetched, oldRun), oldRun);
    });
  });

  group('D46/D80: villages and postcodes', () {
    final v = parseVillagesFolded(
        File('assets/places_villages.tsv').readAsStringSync());
    final pc = parsePostcodesNlNamed(
        File('assets/postcodes_nl.tsv').readAsStringSync());
    setUp(() => debugSetVillages(v.villages, pc.at, pc.names));
    tearDown(() => debugSetVillages(const {}));

    test('a postcode names its own place, not a hamlet', () {
      expect(nlPostcodePlace('7964')!.name, 'Ansen');
      expect(nlPostcodePlace('7963')!.name, 'Ruinen');
      expect(nlPostcodePlace('1035')!.name, 'Amsterdam');
      expect(nlPostcodePlace('1041')!.name, 'Amsterdam');
      final hague = nlPostcodePlace('2511')!;
      expect(hague.name, 'Den Haag');
      expect(hague.area, 'South Holland');
      final utrecht = nlPostcodePlace('3523')!;
      expect(utrecht.name, 'Utrecht');
      expect(utrecht.lat, closeTo(52.07, 0.05));
      expect(nlPostcodePlace('3701')!.name, 'Zeist');
      expect(nlPostcodePlace('7964')!.area, 'Drenthe');
    });

    test('two Witteveens in Drenthe, each with its district', () {
      addTearDown(() => useLanguage(AppLanguage.nl));
      useLanguage(AppLanguage.nl);
      final w = searchCountryPlaces(Country.nl, 'Witteveen')
          .where((p) => p.name == 'Witteveen')
          .toList();
      expect(w, hasLength(2));
      final lines = {for (final p in w) villageAreaLine(Country.nl, p)};
      expect(lines, hasLength(2));
      expect(lines.every((l) => l!.endsWith(', Drenthe')), isTrue);
      expect(w.any((p) => (p.lon - 6.36).abs() < 0.02), isTrue);
    });

    test('the exonym copy of a listed town is gone', () {
      expect(
          searchCountryPlaces(Country.nl, 'The Hague')
              .where((p) => p.name == 'The Hague'),
          isEmpty);
      expect(
          searchCountryPlaces(Country.nl, 'Den Haag')
              .where((p) => p.name == 'Den Haag'),
          hasLength(1));
    });

    test('folded keys come with the file, one list per village', () {
      for (final e in v.villages.entries) {
        expect(v.keys[e.key]!.length, e.value.length);
      }
      final i = v.villages['DE']!.indexWhere((p) => p.name == 'München');
      expect(v.keys['DE']![i].first, 'munchen');
      final nl = parseVillagesFolded(
          File('assets/places_villages.tsv').readAsStringSync(), 'NL');
      expect(nl.villages.keys, ['NL']);
    });
  });

  group('D80: the Jutland Holbæk is DK1', () {
    test('placeArea goes before the town table', () {
      final s = Settings(
          country: Country.dk, placeName: 'Holbæk', lat: 56.6, lon: 10.3);
      s.placeArea = 'Central Jutland';
      expect(townZoneFor(s), PriceZone.dk1);
      s.placeArea = null;
      s.lat = 55.7;
      s.lon = 11.7;
      expect(townZoneFor(s), PriceZone.dk2);
    });
  });

  group('price files (audit lows, dims 20 and 46)', () {
    setUp(() => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty());

    test('two writes at once keep both files', () async {
      // A store whose read is slow, as SharedPreferences is: both
      // read-modify-writes saw the same old list.
      String? value;
      final store = PriceFileStore(() async {
        await Future<void>.delayed(const Duration(milliseconds: 5));
        return value;
      }, (v) async => value = v);
      await Future.wait([
        store.write('https://x/a.json', 'A'),
        store.write('https://x/b.json', 'B'),
      ]);
      expect((await store.read('https://x/a.json'))?['body'], 'A');
      expect((await store.read('https://x/b.json'))?['body'], 'B');
    });

    test('a refused price file goes to the error log', () async {
      final p = await fetchDayPrices(PriceZone.dk1, '2026-11-21',
          client: MockClient((_) async => http.Response('{"x":1}', 200)),
          store: PriceFileStore.memory(),
          baseUrl: 'https://cdn.example');
      expect(p, isNull);
      expect((await recentErrors()).any((l) => l.contains('prices.parse')),
          isTrue);
    });
  });

  testWidgets('D80: while the villages are read, a bar, not "not found"',
      (tester) async {
    debugSetVillages(const {});
    final old = debugVillageAssetLoader;
    addTearDown(() {
      debugVillageAssetLoader = old;
      debugSetVillages(const {});
    });
    debugVillageAssetLoader = (path) => Future.delayed(
        const Duration(seconds: 5), () => throw const FormatException('x'));
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PlacePicker(
                country: Country.de,
                selected: null,
                onSelected: (_) {}))));
    await tester.enterText(find.byType(TextField), 'Neuhof');
    await tester.pump();
    expect(find.byKey(const ValueKey('plaats_laden')), findsOneWidget);
    expect(find.text(S.geenPlaatsGevonden), findsNothing);
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    expect(find.byKey(const ValueKey('plaats_laden')), findsNothing);
  });

}
