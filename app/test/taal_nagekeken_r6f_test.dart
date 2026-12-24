// Review 6, §15.1 (r6-f): eighteen languages have not been checked by a
// native speaker. The language field says so in one calm line (a tap
// opens "Deze zin klopt niet"), and the list marks those languages.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/language_picker.dart';

Widget app(AppLanguage lang, {bool link = true}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values)
          Locale(l.languageCode, l.countryCode),
      ],
      locale: Locale(lang.languageCode, lang.countryCode),
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Directionality(
            textDirection: lang.isRtl ? TextDirection.rtl : TextDirection.ltr,
            child: LanguagePicker(
                value: lang,
                onChanged: (_) {},
                reviewNoteOpensFeedback: link),
          ),
        ),
      ),
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  test('the checked languages are those of app/languages.json', () {
    final json = jsonDecode(File('languages.json').readAsStringSync()) as Map;
    final checked = {
      for (final l in json['languages'] as List)
        if ((l as Map)['store_reviewed'] == true) l['enum'] as String
    };
    expect({for (final l in reviewedLanguages) l.name}, checked);
    expect(AppLanguage.values.length - reviewedLanguages.length, 18);
  });

  test('every language has both texts; Dutch as agreed', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.vertalingNietNagekeken.trim(), isNotEmpty, reason: l.name);
      expect(s.nogNietNagekeken.trim(), isNotEmpty, reason: l.name);
      expect(s.nogNietNagekeken.length, lessThan(30), reason: l.name);
    }
    expect(Strings.of(AppLanguage.nl).vertalingNietNagekeken,
        'Deze vertaling is nog niet nagekeken. Fout gezien? Meld het.');
    // Not a copy of the English in the other languages.
    final en = Strings.of(AppLanguage.en).vertalingNietNagekeken;
    for (final l in AppLanguage.values) {
      if (l == AppLanguage.en) continue;
      expect(Strings.of(l).vertalingNietNagekeken, isNot(en), reason: l.name);
    }
  });

  for (final lang in reviewedLanguages) {
    testWidgets('a checked language shows no line (${lang.name})',
        (tester) async {
      useLanguage(lang);
      await tester.pumpWidget(app(lang));
      expect(find.byKey(const ValueKey('taal_niet_nagekeken')), findsNothing);
    });
  }

  for (final lang in [AppLanguage.pl, AppLanguage.ja, AppLanguage.ar]) {
    testWidgets('an unchecked language: one line, in that language '
        '(${lang.name})', (tester) async {
      useLanguage(lang);
      await tester.pumpWidget(app(lang));
      expect(find.text(Strings.of(lang).vertalingNietNagekeken), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a tap on the line opens "Deze zin klopt niet"', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    useLanguage(AppLanguage.pl);
    await tester.pumpWidget(app(AppLanguage.pl));
    await tester.tap(find.byKey(const ValueKey('taal_niet_nagekeken')));
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(find.byType(FeedbackScreen), findsOneWidget);
    // The two questions of "Deze zin klopt niet" are filled in.
    expect(
        find.textContaining(
            Strings.of(AppLanguage.pl).feedbackZinSjabloon.split('\n').first),
        findsWidgets);
  });

  testWidgets('without the link (first start): text only', (tester) async {
    useLanguage(AppLanguage.pl);
    await tester.pumpWidget(app(AppLanguage.pl, link: false));
    await tester.tap(find.byKey(const ValueKey('taal_niet_nagekeken')));
    await tester.pumpAndSettle();
    expect(find.byType(FeedbackScreen), findsNothing);
  });

  testWidgets('the list marks the unchecked languages, small', (tester) async {
    tester.view.physicalSize = const Size(1080, 6000);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);
    useLanguage(AppLanguage.nl);
    await tester.pumpWidget(app(AppLanguage.nl));
    await tester.tap(find.byKey(const ValueKey('taalkeuze')));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey(('taal_niet_nagekeken', AppLanguage.de)),
            skipOffstage: false),
        findsNothing);
    expect(
        find.byKey(const ValueKey(('taal_niet_nagekeken', AppLanguage.es)),
            skipOffstage: false),
        findsOneWidget);
    expect(find.text('nog niet nagekeken', skipOffstage: false),
        findsAtLeastNWidgets(1));
  });
}
