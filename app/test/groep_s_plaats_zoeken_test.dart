// The ways people type a town or country in the setup and in Settings.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/world_countries.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await loadWorldPlaces();
    for (final c in ['US', 'CA', 'AU', 'IE', 'IN', 'FI']) {
      await loadWorldVillages(c);
    }
    for (final c in [
      Country.nl,
      Country.de,
      Country.dk,
      Country.ch,
      Country.gb,
      Country.at,
      Country.fr,
    ]) {
      await loadVillages(codeOf(c));
    }
  });

  List<String> world(String cc, String q) =>
      [for (final p in searchWorldPlaces(q, cc: cc)) p.name];
  List<Place> here(Country c, String q) => searchCountryPlaces(c, q);

  test('a town with its state, province or country behind it', () {
    expect(world('US', 'Portland, Oregon').first, 'Portland (Oregon)');
    expect(world('US', 'Portland, OR').first, 'Portland (Oregon)');
    expect(world('US', 'Los Angeles CA').first, 'Los Angeles');
    expect(world('US', 'San Diego, CA').first, 'San Diego');
    expect(world('AU', 'Perth, Australia'), ['Perth']);
    expect(here(Country.nl, 'Utrecht, Nederland').single.name, 'Utrecht');
    expect(here(Country.gb, 'Edinburgh, Scotland').single.name, 'Edinburgh');
    useLanguage(AppLanguage.nl);
    expect([for (final p in here(Country.nl, 'Bergen, Limburg')) p.area],
        ['Limburg']);
    expect([for (final p in here(Country.nl, 'Bergen (NH)')) p.area],
        ['North Holland']);
    // Nothing that is a town: still nothing.
    expect(here(Country.nl, 'Xyzstad Nederland'), isEmpty);
  });

  test('ae, oe and ue for the letters with dots or a stroke', () {
    expect(here(Country.de, 'Muenchen').first.lat, 48.1);
    expect(here(Country.de, 'Koeln').first.name, 'Köln');
    expect(here(Country.de, 'Duesseldorf').first.name, 'Düsseldorf');
    expect(here(Country.ch, 'Zuerich').first.name, 'Zürich');
    expect(here(Country.dk, 'Koebenhavn').first.name, 'København');
    expect(here(Country.at, 'St Poelten').first.name, 'St. Pölten');
    // A real oe stays one.
    expect(here(Country.nl, 'Goes').first.name, 'Goes');
  });

  test('short forms of Saint, Mount and Fort, both ways', () {
    expect(world('US', 'Saint Louis').first, 'St. Louis');
    expect(world('US', 'St Louis').first, 'St. Louis');
    expect(world('AU', 'Mt Gambier'), ['Mount Gambier']);
    expect(world('US', 'Fort Worth').first, startsWith('Ft.'));
    expect(here(Country.fr, 'Ste Foy').first.name, 'Sainte-Foy');
  });

  test('an apostrophe left out', () {
    expect(here(Country.gb, 'Kings Lynn').first.name, "King's Lynn");
    expect(world('CA', 'St Johns').first, "St. John's");
    expect(world('US', 'Coeur dAlene').first, "Coeur d'Alene");
  });

  test('shortened words in a name', () {
    expect(here(Country.nl, 'Capelle a/d IJssel').single.name,
        'Capelle aan den IJssel');
    expect(here(Country.nl, 'Alphen ad Rijn').single.name,
        'Alphen aan den Rijn');
    expect(here(Country.de, 'Frankfurt a. M.').single.name,
        'Frankfurt am Main');
    expect(here(Country.de, 'Frankfurt/Main').first.name,
        'Frankfurt am Main');
  });

  test('a postcode or number beside the town', () {
    expect(here(Country.de, '10115 Berlin').first.name, 'Berlin');
    expect(here(Country.de, 'Berlin 10115').first.name, 'Berlin');
    expect(here(Country.nl, '3701 AB Zeist').first.name, 'Zeist');
    expect(here(Country.fr, 'Paris 15e').first.name, 'Paris');
    expect(world('IE', 'Dublin 4').first, 'Dublin');
  });

  test('earlier and local names of towns outside the ten countries', () {
    expect(world('IN', 'Bombay'), ['Mumbai']);
    expect(world('IN', 'Bangal').first, 'Bengaluru');
    expect(world('FI', 'Åbo').first, 'Turku');
    expect(world('FI', 'Esbo').first, 'Espoo');
    for (final (cc, typed, name) in const [
      ('IN', 'Bangalore', 'Bengaluru'),
      ('IN', 'Calcutta', 'Kolkata'),
      ('IN', 'Madras', 'Chennai'),
      ('IN', 'Cochin', 'Kochi'),
      ('IN', 'Baroda', 'Vadodara'),
      ('IN', 'Poona', 'Pune'),
      ('VN', 'Saigon', 'Ho Chi Minh City'),
      ('RS', 'Beograd', 'Belgrade'),
      ('MX', 'Ciudad de México', 'Mexico City'),
      ('ZA', 'Kaapstad', 'Cape Town'),
      ('MA', 'Marrakech', 'Marrakesh'),
      ('MA', 'Tanger', 'Tangier'),
      ('CY', 'Lefkosia', 'Nicosia'),
      ('FI', 'Tammerfors', 'Tampere'),
      ('FI', 'Vanda', 'Vantaa'),
    ]) {
      expect(world(cc, typed).first, name, reason: typed);
    }
  });

  test('a postcode that starts with letters is one too', () {
    for (final q in [
      'SW1A 1AA',
      'M5V 3L9',
      'D04 X4H7',
      'D-10115',
      'LV-1010',
      '10115',
    ]) {
      expect(looksLikePostcode(q), isTrue, reason: q);
    }
    for (final q in ['Utrecht', 'Dublin 4', 'Hoofdstraat 12']) {
      expect(looksLikePostcode(q), isFalse, reason: q);
    }
  });

  group('the country list', () {
    List<String> find(String q) {
      useLanguage(AppLanguage.nl);
      return [
        for (final e in countryFilter([
          for (final c in Country.values)
            if (c != Country.world)
              DropdownMenuEntry(value: codeOf(c), label: S.countryName(c)),
          for (final c in worldCountryNames.keys)
            DropdownMenuEntry(value: c, label: worldCountryName(c)),
        ], q))
          e.value
      ];
    }

    test('a country by its name in another language of the app', () {
      expect(find('Schweiz'), ['CH']);
      expect(find('Deutschland'), ['DE']);
      expect(find('Polska'), ['PL']);
      expect(find('España'), ['ES']);
      expect(find('Ελλάδα'), ['GR']);
      expect(find('日本'), ['JP']);
      expect(find('Xyz'), isEmpty);
    });

    test('everyday names that no list has', () {
      expect(find('Great Britain'), ['GB']);
      expect(find('Schotland'), ['GB']);
      expect(find('UAE'), ['AE']);
      expect(find('Czech Republic'), ['CZ']);
    });

    test('a code or short name comes first', () {
      expect(find('US').first, 'US');
      expect(find('America').first, 'US');
      expect(find('U.S.').first, 'US');
    });
  });

  group('the search key of the keyboard', () {
    Future<List<Place>> submit(WidgetTester t, String typed) async {
      useLanguage(AppLanguage.nl);
      final picked = <Place>[];
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: PlacePicker(
                      country: Country.nl,
                      selected: null,
                      onSelected: picked.add)))));
      await t.enterText(find.byType(TextField), typed);
      await t.pump();
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pumpAndSettle();
      return picked;
    }

    testWidgets('picks the one town it can be', (t) async {
      expect((await submit(t, 'Capelle a/d IJssel')).single.name,
          'Capelle aan den IJssel');
    });
    testWidgets('picks the town with exactly that name', (t) async {
      expect((await submit(t, 'zeist')).single.name, 'Zeist');
    });
    testWidgets('leaves a choice between namesakes to the user', (t) async {
      expect(await submit(t, 'Bergen'), isEmpty);
      expect(find.byType(ListTile), findsWidgets);
    });
    testWidgets('does nothing without a town', (t) async {
      expect(await submit(t, 'Qqq'), isEmpty);
    });
  });

  testWidgets('the towns found are not behind the keyboard', (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(400, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: Column(children: [
      const SizedBox(height: 400),
      PlacePicker(country: Country.nl, selected: null, onSelected: (_) {}),
      const SizedBox(height: 1000),
    ])))));
    await t.tap(find.byType(TextField));
    t.view.viewInsets = const FakeViewPadding(bottom: 340);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Zeis');
    await t.pumpAndSettle();
    final hit = t.getRect(find.widgetWithText(ListTile, 'Zeist').first);
    expect(hit.bottom, lessThan(800 - 340));
    expect(t.getRect(find.byType(TextField)).top, greaterThanOrEqualTo(0));
  });

  testWidgets('a British postcode says that a town is asked', (t) async {
    useLanguage(AppLanguage.en);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: PlacePicker(
                country: Country.gb, selected: null, onSelected: (_) {}))));
    await t.enterText(find.byType(TextField), 'SW1A 1AA');
    await t.pump();
    expect(find.byKey(const ValueKey('plaats_geen_postcode')), findsOneWidget);
    useLanguage(AppLanguage.nl);
  });
}
