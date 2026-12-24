// A-44 (cluster theta, 29 Nov 2026; backlog T1 and T2, review 16 B1 and
// B2): provinces in every app language (kAreaNamesAllLanguages) and the
// sources GeoNames, REFIT and PVGIS in the own language on the privacy
// screen (kSourceCreditsOwnLanguage).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/area_names_gen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/place_picker.dart';

void main() {
  tearDown(() {
    areaNamesAllLanguagesEnabled = kAreaNamesAllLanguages;
    sourceCreditsOwnLanguageEnabled = kSourceCreditsOwnLanguage;
    useLanguage(AppLanguage.nl);
  });

  group('T1 provinces', () {
    test('off: English for the languages without the hand-made table', () {
      areaNamesAllLanguagesEnabled = false;
      useLanguage(AppLanguage.ja);
      expect(areaName('Bavaria'), 'Bavaria');
      useLanguage(AppLanguage.sv);
      expect(areaName('Vienna'), 'Vienna');
    });

    test('on: the CLDR name in the other languages', () {
      areaNamesAllLanguagesEnabled = true;
      useLanguage(AppLanguage.ja);
      expect(areaName('Hesse'), 'ヘッセン州');
      // Tester (30 Nov 2026): CLDR's "バイエルン自由州" is not the title of
      // the Japanese Wikipedia article ("バイエルン州"): left out.
      expect(areaName('Bavaria'), 'Bavaria');
      useLanguage(AppLanguage.sv);
      expect(areaName('Vienna'), 'Wien');
      useLanguage(AppLanguage.pl);
      expect(areaName('Lower Saxony'), 'Dolna Saksonia');
      useLanguage(AppLanguage.it);
      expect(areaName('North Holland'), 'Olanda Settentrionale');
    });

    test('on: the hand-made table still comes first; English stays', () {
      areaNamesAllLanguagesEnabled = true;
      useLanguage(AppLanguage.nl);
      // CLDR has "Vlaams Gewest"; review 16 B1 chose "Vlaanderen".
      expect(cldrAreaNames['Flanders']?['nl'], 'Vlaams Gewest');
      expect(areaName('Flanders'), 'Vlaanderen');
      useLanguage(AppLanguage.de);
      expect(areaName('Bavaria'), 'Bayern');
      useLanguage(AppLanguage.en);
      expect(areaName('Bavaria'), 'Bavaria');
      // Not in CLDR for this language: the GeoNames name.
      useLanguage(AppLanguage.ja);
      expect(areaName('Nowhere'), 'Nowhere');
    });

    test('no outdated French region and no Wikipedia leftovers', () {
      for (final MapEntry(:key, :value) in cldrAreaNames.entries) {
        for (final name in value.values) {
          expect(name, isNot(contains(':')), reason: key);
          expect(name, isNot(contains('(')), reason: key);
          expect(name, isNot(contains('Languedoc')), reason: key);
          expect(name, isNot(contains('Picardie')), reason: key);
        }
        for (final lang in value.keys) {
          expect(AppLanguage.values.map((l) => l.name), contains(lang),
              reason: '$key $lang');
        }
      }
    });
  });

  group('T2 sources in the own language', () {
    test('every language names GeoNames, REFIT and PVGIS with the licence',
        () {
      for (final l in AppLanguage.values) {
        final t = Strings.of(l).bronnenData;
        for (final w in ['GeoNames', 'REFIT', 'PVGIS', 'CC BY 4.0', '©']) {
          expect(t, contains(w), reason: '${l.name} $w');
        }
        expect(t.length, lessThan(320), reason: l.name);
      }
    });

    Future<void> open(WidgetTester t) async {
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: const PrivacyScreen(languageCode: 'nl'),
      ));
      await t.pumpAndSettle();
    }

    testWidgets('on: the line is on the privacy screen', (t) async {
      sourceCreditsOwnLanguageEnabled = true;
      await open(t);
      await t.scrollUntilVisible(
          find.byKey(const ValueKey('bron_data')), 200);
      expect(find.text(S.bronnenData), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('off: not there', (t) async {
      sourceCreditsOwnLanguageEnabled = false;
      await open(t);
      expect(find.byKey(const ValueKey('bron_data')), findsNothing);
    });
  });
}
