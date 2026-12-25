// DORP (14 November 2026): villages and Dutch postcodes as a place
// (internal notes).
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart';

void main() {
  final villages =
      parseVillages(File('assets/places_villages.tsv').readAsStringSync());
  final postcodes =
      parsePostcodesNl(File('assets/postcodes_nl.tsv').readAsStringSync());
  setUp(() => debugSetVillages(villages, postcodes));
  tearDown(() => debugSetVillages(const {}));

  test('the asset files read; every detailed country has villages', () {
    for (final c in Country.values) {
      if (c == Country.world) continue;
      expect(villages[codeOf(c)], isNotEmpty, reason: c.name);
    }
    expect(postcodes.length, greaterThan(4000));
    expect(postcodes['3701'], isNotNull);
  });

  test('P026-3: German and Luxembourgish names find Luxembourg towns', () {
    for (final (typed, name) in [
      ('Düdelingen', 'Dudelange'),
      ('Diddeleng', 'Dudelange'),
      ('Differdingen', 'Differdange'),
      ('Ettelbrück', 'Ettelbruck'),
      ('Esch an der Alzette', 'Esch-sur-Alzette'),
      ('Esch-Uelzecht', 'Esch-sur-Alzette'),
      ('Bad Mondorf', 'Mondorf-les-Bains'),
      ('Wolz', 'Wiltz'),
      ('Veianen', 'Vianden'),
      ('Clerf', 'Clervaux'),
    ]) {
      expect(searchCountryPlaces(Country.lu, typed).map((p) => p.name),
          contains(name), reason: typed);
    }
  });

  // Review 16 A1: no village where its country's rules do not apply.
  // Corsica is left out of placesFr (own feed-in regime, ZNI); the British
  // sovereign base areas on Cyprus are not Great Britain.
  test('no village outside the area where its country\'s rules apply', () {
    final fr = villages['FR']!;
    expect(fr.where((p) => p.area == 'Corsica'), isEmpty);
    expect(fr.where((p) => p.lon > 8.5 && p.lat < 43.1), isEmpty);
    expect(searchCountryPlaces(Country.fr, 'Ajaccio'), isEmpty);
    expect(searchCountryPlaces(Country.fr, 'Bastia'), isEmpty);
    // Masterplan P8: Büsingen am Hochrhein is on the Swiss grid.
    // (Names one letter away may show.)
    expect(
        searchCountryPlaces(Country.de, 'Büsingen')
            .where((p) => p.name.startsWith('Büsingen')),
        isEmpty);
    for (final p in villages['GB']!) {
      expect(p.lat > 49.8 && p.lat < 61 && p.lon > -8.7 && p.lon < 2,
          isTrue, reason: p.name);
      expect(['England', 'Scotland', 'Wales', 'Northern Ireland'],
          contains(p.area), reason: p.name);
    }
    // The listed towns too.
    for (final p in Country.fr.places) {
      expect(p.lon > 8.5 && p.lat < 43.1, isFalse, reason: p.name);
    }
  });

  // Review 16 A5: a postcode nearest to a listed town (no province of its
  // own) takes the province of the nearest village, never "Nederland".
  test('a postcode next to a listed town gets a real province', () {
    final p = nlPostcodePlace('3511');
    expect(p, isNotNull);
    expect(p!.area, 'Utrecht');
    for (final pc in postcodes.keys) {
      final q = nlPostcodePlace(pc)!;
      expect(q.area, isNot('Nederland'), reason: pc);
      expect(q.area, isNotNull, reason: pc);
    }
  });

  // Review 16 B1: the province in the language of the interface.
  test('province names follow the interface language', () {
    addTearDown(() => useLanguage(AppLanguage.nl));
    useLanguage(AppLanguage.de);
    expect(areaName('Bavaria'), 'Bayern');
    expect(areaName('North Holland'), 'Nordholland');
    useLanguage(AppLanguage.fr);
    expect(areaName('Brittany'), 'Bretagne');
    useLanguage(AppLanguage.nl);
    expect(areaName('Lower Saxony'), 'Nedersaksen');
    useLanguage(AppLanguage.en);
    expect(areaName('Bavaria'), 'Bavaria');
    useLanguage(AppLanguage.ja);
    expect(areaName('Bavaria'), 'Bavaria');
  });

  test('Zeist, zeist and small villages are found; case and accents', () {
    expect(searchCountryPlaces(Country.nl, 'Zeist').first.name, 'Zeist');
    expect(searchCountryPlaces(Country.nl, 'zeist').first.name, 'Zeist');
    for (final v in ['Bunnik', 'Doorn', 'Werkhoven']) {
      expect(searchCountryPlaces(Country.nl, v).map((p) => p.name),
          contains(v));
    }
    // The listed town first; no village twice with the town's name.
    final u = searchCountryPlaces(Country.nl, 'Utrecht');
    expect(u.first.name, 'Utrecht');
    expect(u.where((p) => p.name == 'Utrecht'), hasLength(1));
    expect(searchCountryPlaces(Country.de, 'munchen').first.name, 'München');
  });

  test('a name that occurs twice shows its province or state', () {
    final bergen = searchCountryPlaces(Country.de, 'Bergen')
        .where((p) => p.name == 'Bergen')
        .toList();
    expect(bergen.length, greaterThan(1));
    final lines = {for (final p in bergen) villageAreaLine(Country.de, p)};
    expect(lines.length, bergen.length);
    final zeist = searchCountryPlaces(Country.nl, 'Zeist').first;
    expect(villageAreaLine(Country.nl, zeist), isNull);
  });

  // Masterplan P7 (review 16, B5): a village with the name of a listed
  // town, in another province, shows too, each with its province; the
  // town's own twin close by stays out.
  test('a village named like a listed town, in another province', () {
    final hof = searchCountryPlaces(Country.de, 'Hof')
        .where((p) => p.name == 'Hof')
        .toList();
    // Since 20 Nov 2026 every hamlet is on the list, so more than one Hof
    // in other states; the town comes first, each twin shows its state.
    expect(hof.length, greaterThanOrEqualTo(2));
    expect(hof.first.area, isNull, reason: 'the listed town first');
    final lines = [for (final p in hof) villageAreaLine(Country.de, p)];
    expect(lines.first, areaName('Bavaria'));
    expect(lines, contains(areaName('Rheinland-Pfalz')));
    // Bremerhaven (Bremen) has no twin in Lower Saxony on the list.
    expect(
        searchCountryPlaces(Country.de, 'Bremerhaven')
            .where((p) => p.name == 'Bremerhaven'),
        hasLength(1));
    final u = searchCountryPlaces(Country.nl, 'Utrecht');
    expect(u.where((p) => p.name == 'Utrecht'), hasLength(1));
    expect(villageAreaLine(Country.nl, u.first), isNull);
  });

  // Masterplan P6 (review 16, B3): the two files on their own; a file
  // that cannot be read loses only itself, and a next call tries again.
  test('villages and postcodes load on their own', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final old = debugVillageAssetLoader;
    addTearDown(() => debugVillageAssetLoader = old);
    debugSetVillages(const {});
    var failVillages = true;
    debugVillageAssetLoader = (path) async {
      if (path == villagesAsset && failVillages) {
        throw const FormatException('broken');
      }
      final bytes = File(path).readAsBytesSync();
      return ByteData.sublistView(Uint8List.fromList(bytes));
    };
    await loadVillages();
    expect(villagesByCc, isEmpty);
    expect(postcodesNl['3701'], isNotNull, reason: 'postcodes kept');
    failVillages = false;
    await loadVillages();
    expect(villagesByCc['NL'], isNotEmpty, reason: 'read again');
  });

  test('a Dutch postcode finds its place, also with letters', () {
    for (final t in ['3701', '3701 AB', '3701ab', ' 3701 ']) {
      final p = nlPostcodePlace(t);
      expect(p?.name, 'Zeist', reason: t);
    }
    expect(nlPostcodePlace('0999'), isNull);
    expect(nlPostcodePlace('37011'), isNull);
    expect(nlPostcodePlace('Zeist'), isNull);
  });

  test('a Belgian village keeps its region after saving and loading', () {
    final p = villages['BE']!.firstWhere((p) => p.region == Region.wallonia);
    final s = Settings(country: Country.be, placeName: 'x', lat: 50, lon: 4)
      ..setPlace(p);
    expect(s.region, Region.wallonia);
    final back = Settings.fromJson(s.toJson());
    expect(back.region, Region.wallonia);
    expect(back.placeArea, p.area);
    // A listed town still gets its region by name (older settings).
    final old = Settings(
        country: Country.be, placeName: 'Gent', lat: 51.1, lon: 3.7);
    expect(old.region, Region.flanders);
  });

  test('only the 0.1° cell is kept', () {
    final s = Settings(placeName: 'x', lat: 52, lon: 5)
      ..setPlace(const Place('Zeist', 52.09, 5.23));
    expect(s.lat, 52.1);
    expect(s.lon, 5.2);
  });

  test('a Danish village gets its price zone from its region', () {
    Settings dk(String area, double lon) =>
        Settings(country: Country.dk, placeName: 'Landsby', lat: 55, lon: 5)
          ..setPlace(Place('Landsby', 55.0, lon, null, null, null, null,
              null, area));
    // On the Great Belt, where the longitude is unsure.
    expect(townZoneFor(dk('South Denmark', 10.9)), PriceZone.dk1);
    expect(townZoneFor(dk('Zealand', 11.1)), PriceZone.dk2);
    expect(townZoneFor(dk('Capital Region', 14.9)), PriceZone.dk2);
  });

  testWidgets('the picker: a postcode shows "3701 · Utrecht" and picks '
      'Zeist at 0.1°', (t) async {
    Place? picked;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PlacePicker(
                country: Country.nl,
                selected: null,
                onSelected: (p) => picked = p))));
    await t.enterText(find.byType(TextField), '3701 AB');
    await t.pump();
    expect(find.text('3701 · Utrecht'), findsOneWidget);
    await t.tap(find.text('Zeist'));
    await t.pump(const Duration(milliseconds: 400));
    expect(picked?.name, 'Zeist');
    expect(picked?.lat, 52.1);
  });

  testWidgets('elsewhere a postcode still says postcodes cannot', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PlacePicker(
                country: Country.de, selected: null, onSelected: (_) {}))));
    await t.enterText(find.byType(TextField), '10115');
    await t.pump();
    expect(find.text(S.plaatsGeenPostcode), findsOneWidget);
  });
}
