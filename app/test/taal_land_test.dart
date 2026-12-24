// Choosing a language suggests its country (owner's wish, 27 October 2026).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/world_countries.dart';
import 'package:sunmoment/ui/place_picker.dart';

import 'helpers_land.dart';

Widget _app(Widget home) => ValueListenableBuilder<AppLanguage>(
      valueListenable: appLanguage,
      builder: (context, lang, _) => MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)],
        locale: Locale(lang.languageCode, lang.countryCode),
        home: home,
      ),
    );

String? _shownCode(WidgetTester t) =>
    t.widget<CountryPicker>(find.byType(CountryPicker)).code;

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('each language suggests its home country', () {
    expect(suggestedCountryCode(AppLanguage.nl, null), 'NL');
    expect(suggestedCountryCode(AppLanguage.de, null), 'DE');
    expect(suggestedCountryCode(AppLanguage.en, null), 'GB');
    expect(suggestedCountryCode(AppLanguage.fr, null), 'FR');
    expect(suggestedCountryCode(AppLanguage.da, null), 'DK');
    expect(suggestedCountryCode(AppLanguage.sv, null), 'SE');
    expect(suggestedCountryCode(AppLanguage.nb, null), 'NO');
    expect(suggestedCountryCode(AppLanguage.fi, null), 'FI');
    expect(suggestedCountryCode(AppLanguage.et, null), 'EE');
    expect(suggestedCountryCode(AppLanguage.lt, null), 'LT');
    expect(suggestedCountryCode(AppLanguage.pl, null), 'PL');
    expect(suggestedCountryCode(AppLanguage.cs, null), 'CZ');
    expect(suggestedCountryCode(AppLanguage.hu, null), 'HU');
    expect(suggestedCountryCode(AppLanguage.it, null), 'IT');
    expect(suggestedCountryCode(AppLanguage.es, null), 'ES');
    expect(suggestedCountryCode(AppLanguage.pt, null), 'PT');
    expect(suggestedCountryCode(AppLanguage.el, null), 'GR');
    expect(suggestedCountryCode(AppLanguage.ro, null), 'RO');
    expect(suggestedCountryCode(AppLanguage.ja, null), 'JP');
  });

  test('every suggestion is a country the list knows', () {
    const phones = [null, 'NL', 'BE', 'CH', 'FI', 'BR', 'MX', 'US', 'CY',
        'MD', 'AX', 'SJ', 'VA', 'SM', 'XX'];
    for (final l in AppLanguage.values) {
      for (final phone in phones) {
        final cc = suggestedCountryCode(l, phone);
        expect(
            countryForCode(cc) != Country.world ||
                worldCountryNames.containsKey(cc),
            isTrue,
            reason: '${l.name} on a $phone phone: $cc');
      }
    }
  });

  test('the phone\'s own country wins where the language is spoken', () {
    expect(suggestedCountryCode(AppLanguage.nl, 'be'), 'BE');
    expect(suggestedCountryCode(AppLanguage.fr, 'BE'), 'BE');
    expect(suggestedCountryCode(AppLanguage.de, 'AT'), 'AT');
    expect(suggestedCountryCode(AppLanguage.de, 'CH'), 'CH');
    expect(suggestedCountryCode(AppLanguage.en, 'AU'), 'AU');
    expect(suggestedCountryCode(AppLanguage.en, 'IE'), 'IE');
    // English stands in for every language the app lacks: Thailand.
    expect(suggestedCountryCode(AppLanguage.en, 'TH'), 'TH');
    // Not spoken there: the home country.
    expect(suggestedCountryCode(AppLanguage.da, 'NL'), 'DK');
    expect(suggestedCountryCode(AppLanguage.nl, 'DE'), 'NL');
    // The new languages.
    expect(suggestedCountryCode(AppLanguage.sv, 'FI'), 'FI');
    expect(suggestedCountryCode(AppLanguage.it, 'CH'), 'CH');
    expect(suggestedCountryCode(AppLanguage.pt, 'BR'), 'BR');
    expect(suggestedCountryCode(AppLanguage.es, 'MX'), 'MX');
    expect(suggestedCountryCode(AppLanguage.el, 'CY'), 'CY');
    expect(suggestedCountryCode(AppLanguage.ro, 'MD'), 'MD');
    expect(suggestedCountryCode(AppLanguage.ja, 'US'), 'JP');
    expect(suggestedCountryCode(AppLanguage.pl, 'DE'), 'PL');
  });

  testWidgets('tapping a language moves the country along', (t) async {
    t.view.physicalSize = const Size(1080, 3600);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
    await t.pumpAndSettle();

    await pickLanguage(t, 'Deutsch');
    expect(_shownCode(t), suggestedCountryCode(AppLanguage.de,
        WidgetsBinding.instance.platformDispatcher.locale.countryCode));

    await pickLanguage(t, 'Dansk');
    expect(_shownCode(t), 'DK');

    // A country picked by hand stays when the language changes again.
    t.widget<CountryPicker>(find.byType(CountryPicker)).onChanged('LU');
    await t.pumpAndSettle();
    await pickLanguage(t, 'Français');
    expect(_shownCode(t), 'LU');
  });

  testWidgets('a new language moves to its own (world) country', (t) async {
    t.view.physicalSize = const Size(1080, 3600);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
    await t.pumpAndSettle();
    await pickLanguage(t, 'Polski');
    expect(_shownCode(t), 'PL');
    await pickLanguage(t, '日本語');
    expect(_shownCode(t), 'JP');
    await pickLanguage(t, 'Italiano');
    expect(_shownCode(t), suggestedCountryCode(AppLanguage.it,
        WidgetsBinding.instance.platformDispatcher.locale.countryCode));
    expect(t.takeException(), isNull);
  });

  testWidgets('a phone without a region: its language picks the country',
      (t) async {
    t.platformDispatcher.localeTestValue = const Locale('sv');
    addTearDown(t.platformDispatcher.clearLocaleTestValue);
    useLanguage(AppLanguage.sv);
    t.view.physicalSize = const Size(1080, 3600);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
    await t.pumpAndSettle();
    // One line first ("Sverige · Svenska"), the fields after "Ändra".
    expect(find.textContaining('Sverige · Svenska'), findsOneWidget);
    await openLangCountry(t);
    expect(_shownCode(t), 'SE');
  });
}
