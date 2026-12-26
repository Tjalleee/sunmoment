// Which grid companies work around a home (core/grid_areas.dart): first in
// the German list, never picked by themselves, and the Swiss regional
// suppliers only where they supply. Sources in data/grid_areas_gen.dart.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/grid_areas.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/settings/grid_hours_screen.dart';

final _winter = DateTime(2027, 1, 13, 12);

T _on<T>(DateTime day, T Function() body) => withClock(
    Clock.fixed(DateTime.utc(day.year, day.month, day.day, 11)), body);

Settings _home(String town, double lat, double lon,
        [Country country = Country.de]) =>
    Settings(
        placeName: town,
        country: country,
        lat: lat,
        lon: lon,
        hasPanels: true,
        contract: Contract(kind: ContractKind.single));

List<String> _names(String iso, double lat, double lon) =>
    [for (final c in gridCompaniesAt(iso, lat, lon)) c.name];

void main() {
  setUp(() {
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('large towns: their own company first', () {
    final towns = {
      (52.52, 13.41): 'de_m3_berlin',
      (48.14, 11.58): 'de_m3_swm',
      (50.94, 6.96): 'de_m3_rheinnetz',
      (51.51, 7.47): 'de_m3_donetz',
      (49.49, 8.47): 'de_m3_mannheim',
      (51.05, 13.74): 'de_m3_sachsen',
      (54.78, 9.43): 'de_m3_flensburg',
      (50.13, 8.92): 'de_m3_hanau',
      (52.39, 13.07): 'de_m3_potsdam',
    };
    for (final MapEntry(key: (lat, lon), value: id) in towns.entries) {
      expect(gridCompaniesAt('DE', lat, lon).first.ruleId, id);
    }
  });

  test('a company without hours in the app is known by name', () {
    expect(_names('DE', 53.55, 9.99).first, 'Hamburger Energienetze');
    expect(gridCompaniesAt('DE', 53.55, 9.99).first.ruleId, isNull);
    expect(_names('DE', 48.78, 9.18).first, 'Stuttgart Netze');
  });

  test('outside Germany and Switzerland, and without a place: nothing', () {
    expect(_names('DE', 40, -3), isEmpty);
    expect(_names('DE', 52.37, 4.9), isEmpty);
    expect(_names('NL', 52.52, 13.41), isEmpty);
    expect(gridCompaniesAt('DE', null, null), isEmpty);
  });

  test('each rule on the map exists', () {
    final ids = {for (final r in tariffRules) if (r.gridFee) r.id};
    var known = 0;
    final seen = <String>{};
    for (var lat = 47.25; lat < 55.1; lat += 0.02) {
      for (var lon = 5.85; lon < 15.1; lon += 0.03) {
        for (final c in gridCompaniesAt('DE', lat, lon)) {
          if (c.ruleId case final id?) {
            seen.add(id);
            known++;
          }
        }
      }
    }
    expect(ids.containsAll(seen), isTrue);
    expect(seen.length, greaterThan(150));
    expect(known, greaterThan(30000));
  });

  test('the companies around the home first in the list, none picked', () {
    // Dransfeld is in no rule; EAM Netz works there.
    final s = _home('Dransfeld', 51.50, 9.76);
    final near = gridCompaniesAt('DE', 51.50, 9.76);
    final fees = gridFeesFor(s.tariffPlace, now: _winter);
    expect(fees.first.id,
        near.firstWhere((c) => c.ruleId != null).ruleId);
    expect(fees.first.id, 'de_m3_eam');
    expect(fees.length,
        tariffRules.where((r) => r.gridFee).length, reason: 'none lost');
    expect(_on(_winter, () => s.gridFee), isNull);
    expect(_on(_winter, () => s.tariffSchedule), isNull);
  });

  testWidgets('the list: nearby first, search by name and by town',
      (tester) => _on(_winter, () async {
            final s = _home('Hamburg', 53.55, 9.99);
            await tester.pumpWidget(MaterialApp(
                home: GridHoursScreen(settings: s, save: () async {})));
            await tester.tap(find.byKey(const ValueKey('net_modul3')));
            await tester.pumpAndSettle();
            expect(find.text(S.netUrenOpRekening), findsOneWidget);
            expect(find.text(S.netUrenOmgeving), findsOneWidget);
            expect(find.text('Hamburger Energienetze'), findsOneWidget);
            expect(find.text(S.netUrenZelf), findsWidgets);

            // A town: its company, though the name has no town in it.
            final field = find.byKey(const ValueKey('net_modul3_zoek'));
            await tester.enterText(field, 'Potsdam');
            await tester.pump();
            expect(find.text(S.netUrenOmgeving), findsNothing);
            expect(
                find.byKey(const ValueKey('net_modul3_de_m3_potsdam')),
                findsOneWidget);
            await tester.enterText(field, 'Stuttgart');
            await tester.pump();
            expect(find.text('Stuttgart Netze'), findsOneWidget);
            await tester.enterText(field, 'Ravensburg');
            await tester.pump();
            expect(find.byKey(const ValueKey('net_modul3_de_m3_ravensburg')),
                findsOneWidget);

            await tester.tap(find.byKey(const ValueKey('net_modul3_wis')));
            await tester.pump();
            expect(find.text(S.netUrenOmgeving), findsOneWidget);
            await tester.enterText(field, 'xqzw');
            await tester.pump();
            expect(find.text(S.netbedrijfGeen), findsOneWidget);
          }));

  testWidgets('the sources of the map are named', (tester) async {
    for (final (country, name) in [
      (Country.de, 'Marktstammdatenregister'),
      (Country.ch, 'ElCom'),
      (Country.nl, null),
    ]) {
      await tester.pumpWidget(MaterialApp(
          home: PrivacyScreen(
              key: ValueKey(country), languageCode: 'nl', country: country)));
      await tester.pump();
      final line = find.byKey(const ValueKey('bron_netgebied'),
          skipOffstage: false);
      if (name == null) {
        expect(line, findsNothing);
        continue;
      }
      await tester.scrollUntilVisible(line, 300,
          scrollable: find.byType(Scrollable).first);
      expect(tester.widget<Text>(line).data,
          allOf(contains(name), endsWith('bewerkt')));
    }
  });

  group('Switzerland', () {
    List<String> regional(String town, double lat, double lon) => [
          for (final t in presetsFor(
              _home(town, lat, lon, Country.ch).tariffPlace,
              now: _winter))
            if (t.rule!.where.any((w) => w.gridArea != null)) t.id,
        ];

    test('a regional supplier only where it supplies', () {
      expect(regional('Liestal', 47.48, 7.73), ['ch_ebl_double']);
      expect(regional('Lausanne', 46.52, 6.63), isNot(contains('ch_ebl_double')));
      expect(regional('Fribourg', 46.80, 7.15), ['ch_groupee_double']);
      expect(regional('Morges', 46.51, 6.50), ['ch_romande_double']);
      expect(regional('Appenzell', 47.33, 9.41), isNot(contains('ch_groupee_double')));
      expect(regional('Reinach', 47.49, 7.59),
          containsAll(['ch_primeo_double', 'ch_primeo_aktiv']));
      expect(regional('Zermatt', 46.02, 7.75), isEmpty);
      expect(regional('Zürich', 47.37, 8.54), isEmpty);
    });

    test('a place without coordinates: shown, as before', () {
      expect(
          presetsFor(const TariffPlace(Country.ch, placeName: 'Liestal'),
                  now: _winter)
              .map((t) => t.id),
          containsAll(['ch_ebl_double', 'ch_sak_double']));
    });

  });
}

