// PLACES (precision work, 27 November 2026): the villages of every other
// country (assets/places_world_villages.tsv, tool/places_build.py
// --world), read per country, found after the towns, with the state of
// a US, Canadian or Australian village read from its name.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_savings.dart';
import 'package:sunmoment/ui/place_picker.dart';

void main() {
  final tsv = File(worldVillagesAsset).readAsStringSync();
  tearDown(() => debugSetWorldVillages(const {}));

  test('the file parses per country, with time zone and province', () {
    final ke = parseWorldVillages(tsv, 'KE');
    expect(ke.villages, isNotEmpty);
    expect(ke.keys, hasLength(ke.villages.length));
    for (final p in ke.villages) {
      expect(p.cc, 'KE');
      expect(p.tz, startsWith('Africa/'));
      expect(p.region, isNull);
    }
    expect(ke.villages.where((p) => p.area != null), isNotEmpty);
    expect(parseWorldVillages(tsv, 'NL').villages, isEmpty,
        reason: 'the detailed countries have their own list');
    expect(() => parseWorldVillages('a\t1\t2\n', 'KE'),
        throwsFormatException);
  });

  test('every US, CA and AU village has a state the app knows', () {
    for (final cc in const ['US', 'CA', 'AU']) {
      final vs = parseWorldVillages(tsv, cc).villages;
      expect(vs.length, greaterThan(100), reason: cc);
      for (final p in vs) {
        final adm = worldRegionOf(cc, p.name);
        expect(adm, isNotNull, reason: p.name);
        expect(p.name, endsWith(', ${adm!.substring(3)}'));
      }
    }
    expect(worldRegionOf('US', 'Ansonia, CT'), 'US-CT');
    expect(worldRegionOf('AU', 'Mudgee, NSW'), 'AU-NSW');
    // A town of the list keeps its own region; no suffix, no region.
    expect(worldRegionOf('US', 'Phoenix'), 'US-AZ');
    expect(worldRegionOf('US', 'Nowhere, ZZ'), isNull);
    expect(worldRegionOf('KE', 'Kiambu'), isNull);
  });

  test('no village takes a town name a lookup by name needs', () {
    final towns = {for (final p in placesWorld) '${p.cc}|${p.name}'};
    for (final line in tsv.split('\n')) {
      if (line.isEmpty) continue;
      final [name, _, _, cc, ...] = line.split('\t');
      expect(towns, isNot(contains('$cc|$name')));
      expect(nordicTownZones.containsKey('$cc|$name'), isFalse);
    }
  });

  test('a village is found after the towns, only in its own country', () {
    debugSetWorldVillages({
      'KE': const [
        Place('Nairobi Hill', -1.1, 36.9, null, 'KE', 'Africa/Nairobi',
            null, null, 'Kiambu'),
        Place('Ruiru', -1.15, 36.96, null, 'KE', 'Africa/Nairobi', null,
            null, 'Kiambu'),
        Place('Ruiru', -0.5, 37.0, null, 'KE', 'Africa/Nairobi', null,
            null, 'Nyeri'),
      ],
    });
    final hits = searchWorldPlaces('nairobi', cc: 'KE');
    expect(hits.first.name, 'Nairobi');
    expect(hits.map((p) => p.name), contains('Nairobi Hill'));
    expect(searchWorldPlaces('ruiru', cc: 'KE'), hasLength(2));
    // "name province" picks the namesake.
    final nyeri = searchWorldPlaces('ruiru nye', cc: 'KE');
    expect(nyeri.map((p) => p.area), ['Nyeri']);
    // Without a country only the towns.
    expect(searchWorldPlaces('ruiru'), isEmpty);
    // Nothing typed: still the largest towns only.
    expect(searchWorldPlaces('', cc: 'KE', limit: 5).map((p) => p.name),
        isNot(contains('Ruiru')));
  });

  test('a picked US village keeps its state, also after a restart', () {
    final s = Settings(
        country: Country.world, placeName: 'Elders', lat: 0, lon: 0);
    s.setPlace(const Place('Ansonia, CT', 41.35, -73.08, null, 'US',
        'America/New_York', null, null, 'Connecticut'));
    expect(s.placeAdm, 'US-CT');
    expect(s.lat, 41.4);
    expect(s.lon, -73.1);
    final again = Settings(
        country: Country.world,
        placeName: 'Ansonia, CT',
        lat: 41.4,
        lon: -73.1,
        placeCc: 'US',
        placeTz: 'America/New_York');
    expect(again.placeAdm, 'US-CT');
  });

  testWidgets('the picker reads the villages of its country', (t) async {
    final loader = debugWorldVillageAssetLoader;
    var fail = true;
    addTearDown(() => debugWorldVillageAssetLoader = loader);
    debugWorldVillageAssetLoader = (path) async {
      if (fail) throw const FormatException('broken');
      return ByteData.sublistView(File(path).readAsBytesSync());
    };
    final picked = <Place>[];
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: WorldPlacePicker(
            selected: null, countryCode: 'KE', onSelected: picked.add),
      ),
    ));
    Future<void> settle() async {
      for (var i = 0;
          i < 100 &&
              (worldVillagesLoading('KE') ||
                  !worldVillagesByCc.containsKey('KE'));
          i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await t.pump();
        if (fail && !worldVillagesLoading('KE')) break;
      }
      await t.pumpAndSettle();
    }

    await settle();
    // A failed read leaves the towns; a tap in the field tries again.
    expect(worldVillagesByCc.containsKey('KE'), isFalse);
    fail = false;
    await t.tap(find.byType(TextField));
    await settle();
    expect(worldVillagesByCc['KE'], isNotEmpty);
    final village = worldVillagesByCc['KE']!.first;
    await t.enterText(find.byType(TextField), village.name);
    await t.pumpAndSettle();
    expect(find.text(village.name), findsWidgets);
    if (village.area != null) expect(find.text(village.area!), findsWidgets);
    await t.tap(find.widgetWithText(ListTile, village.name).first);
    await t.pumpAndSettle();
    expect(picked.single.cc, 'KE');
    expect(picked.single.tz, village.tz);
    // Only the 0.1° cell is passed on.
    expect(picked.single.lat, roundToCell(village.lat));
    expect(picked.single.lon, roundToCell(village.lon));
  });
}
