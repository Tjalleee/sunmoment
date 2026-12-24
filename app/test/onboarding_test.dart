import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/language_picker.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'helpers_land.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'helpers_settings.dart';
import 'helpers_start.dart';

Widget app(Widget home) => ValueListenableBuilder<AppLanguage>(
      valueListenable: appLanguage,
      builder: (context, lang, _) => MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)],
        locale: Locale(lang.languageCode, lang.countryCode),
        home: home,
      ),
    );

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  testWidgets('welcome screen switches language live and filters places',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(OnboardingScreen(onFinished: (_) {})));
    // Kernflow A1: the core line is the title.
    expect(find.text('Het beste moment voor je apparaten'), findsOneWidget);
    // Language and country as one line, from the phone (7 November
    // 2026); "Wijzig" opens the fields.
    expect(find.byKey(const ValueKey('taal_land_regel')), findsOneWidget);
    expect(find.byType(LanguagePicker), findsNothing);
    await openLangCountry(tester);
    // One compact language field instead of a chip per language.
    expect(find.text('Taal / Language'), findsOneWidget);
    expect(find.byType(LanguagePicker), findsOneWidget);
    expect(find.text('Nederlands'), findsOneWidget);
    expect(find.text('Deutsch'), findsNothing);

    await pickLanguage(tester, 'Deutsch');
    expect(find.text('Der beste Moment für deine Geräte'), findsOneWidget);
    // One country list with every country (ui/place_picker.dart).
    await pickCountry(tester, 'Österreich');
    await answerPanelsYesIfOpen(tester);
    await tester.tap(find.text('Weiter'));
    await tester.pumpAndSettle();
    expect(find.text('Wo sind deine Solarmodule?'), findsOneWidget);

    // Kernflow B3: place and panels on one screen, the last with panels.
    // Review 7, fix 6: its button is never grey; without a town a tap
    // puts the cursor in the search field with "Kies eerst je plaats".
    final start = Strings.of(AppLanguage.de).zonderMelding;
    FilledButton last() => tester.widget<FilledButton>(find.ancestor(
        of: find.text(start), matching: find.byWidgetPredicate((w) => w is FilledButton)));
    expect(last().onPressed, isNotNull);
    expect(find.text('Weiter'), findsNothing);
    expect(find.byKey(const ValueKey('kies_eerst_plaats')), findsNothing);
    await tester.tap(find.text(start));
    await tester.pumpAndSettle();
    expect(find.text(Strings.of(AppLanguage.de).kiesEerstPlaats),
        findsOneWidget);
    expect(
        tester
            .widget<EditableText>(find.byType(EditableText).first)
            .focusNode
            .hasFocus,
        isTrue);

    expect(find.text('Utrecht'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Gra');
    await tester.pumpAndSettle();
    expect(find.text('Graz'), findsWidgets);
    await tester.tap(find.text('Graz').last);
    await tester.pumpAndSettle();
    expect(find.text('Ungefähr wie viele Module?'), findsOneWidget);
    // Review 7, fix 7: the roof's details are in Settings.
    expect(find.byKey(const ValueKey('dak_details')), findsNothing);
    // No contract question with panels; the appliances are asked on Today.
    expect(find.text('Wie bezahlst du deinen Strom?'), findsNothing);
    expect(last().onPressed, isNotNull);
    expect(find.text('Welche Geräte sollen mit Sonnenstrom laufen?'),
        findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('settings screen renders in every language', (tester) async {
    tester.view.physicalSize = const Size(1080, 3600);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);

    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      await tester.pumpWidget(app(SettingsScreen(settings: s)));
      await openSettingsGroups(tester);
      await tester.pumpAndSettle();
      // Language; then country and town together under one heading.
      expect(find.text(Strings.of(lang).taalEnWeergave), findsOneWidget);
      expect(find.text(Strings.of(lang).grpPlaats), findsWidgets);
      expect(find.byType(CountryPicker), findsOneWidget);
      expect(find.byType(LanguagePicker), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('the language list shows every language in its own name',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(OnboardingScreen(onFinished: (_) {})));
    await openLangCountry(tester);
    await tester.tap(find.byKey(const ValueKey('taalkeuze')));
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    final seen = <String>{};
    for (final l in languagesInListOrder('nl')) {
      final entry = find.descendant(
          of: find.byType(ListTile), matching: find.text(l.nativeName));
      await tester.scrollUntilVisible(entry, 100,
          scrollable: find.descendant(
              of: sheet, matching: find.byType(Scrollable)));
      seen.add(l.nativeName);
    }
    expect(seen, hasLength(AppLanguage.values.length));
    expect(tester.takeException(), isNull);

    // Choosing one in Settings saves it and switches the app.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await tester.pumpWidget(app(SettingsScreen(settings: s)));
    await openSettingsGroups(tester);
    await pickLanguage(tester, '日本語');
    expect(s.language, AppLanguage.ja);
    expect(appLanguage.value, AppLanguage.ja);
    expect(find.text(Strings.of(AppLanguage.ja).taalEnWeergave),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('the phone\'s language heads the list, the rest by name', () {
    final order = languagesInListOrder('pl');
    expect(order.first, AppLanguage.pl);
    expect(order, hasLength(AppLanguage.values.length));
    expect(order.toSet(), hasLength(AppLanguage.values.length));
    // Owner's list 27 Nov, item 4: the five checked languages come next,
    // by name.
    expect(order.sublist(1, 6).map((l) => l.nativeName),
        ['Dansk', 'Deutsch', 'English', 'Français', 'Nederlands']);
    // Latin names alphabetically, accents ignored; then Greek, Hebrew,
    // Arabic and Japanese (by script).
    final rest = order.skip(6).map((l) => l.nativeName).toList();
    expect(rest.indexOf('Čeština'), lessThan(rest.indexOf('Eesti')));
    expect(rest.indexOf('Svenska'), lessThan(rest.indexOf('Türkçe')));
    expect(rest.sublist(rest.length - 4),
        ['Ελληνικά', 'עברית', 'العربية', '日本語']);
    // Norwegian phones say "no" or "nn"; an untranslated one gets English.
    expect(languagesInListOrder('no').first, AppLanguage.nb);
    expect(languagesInListOrder('zh').first, AppLanguage.en);
  });

  // Fixer 9 (review 25): the steps share one scroll view; "Verder" opens
  // the next step at its top, not at the offset of the step before.
  testWidgets('a new step opens at its top', (tester) async {
    tester.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    tester.view.physicalSize = const Size(1080, 1400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(OnboardingScreen(onFinished: (_) {})));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('panelen_ja')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('panelen_ja')));
    await tester.pumpAndSettle();
    final scroll = find.byType(SingleChildScrollView).first;
    ScrollController controller() =>
        tester.widget<SingleChildScrollView>(scroll).controller!;
    await tester.drag(scroll, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(controller().offset, greaterThan(0));
    await tester.tap(find.text(S.verder));
    await tester.pumpAndSettle();
    expect(find.text(S.stap1Uitleg), findsOneWidget);
    expect(controller().offset, 0);
  });
}
