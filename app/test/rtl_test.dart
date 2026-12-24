// Right to left (Arabic, Hebrew) and the digits of every language.
//
// Choices (November 2026):
//  - The app follows the language: Arabic and Hebrew get a mirrored layout
//    (Directionality.rtl through flutter_localizations), the others not.
//  - Numbers stay Western (0-9) in every language: common in Gulf apps and
//    standard in Hebrew; the app formats its numbers itself (no intl).
//  - The production chart keeps time running left to right (a clock scale,
//    like a media timeline); the rest of Today mirrors.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/rtl_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart';

/// The same locale set-up as SunMomentApp in main.dart.
Widget _app(AppLanguage l, Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values)
          Locale(l.languageCode, l.countryCode),
      ],
      locale: Locale(l.languageCode, l.countryCode),
      home: home,
    );

final _easternDigits = RegExp('[٠-٩۰-۹]');

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('only Arabic and Hebrew are written right to left', () {
    expect([for (final l in AppLanguage.values) if (l.isRtl) l],
        [AppLanguage.ar, AppLanguage.he]);
  });

  for (final l in AppLanguage.values) {
    testWidgets('direction follows the language (${l.name})', (t) async {
      useLanguage(l);
      late TextDirection dir;
      await t.pumpWidget(_app(
          l,
          Builder(builder: (context) {
            dir = Directionality.of(context);
            return const SizedBox();
          })));
      expect(dir, l.isRtl ? TextDirection.rtl : TextDirection.ltr);
      expect(t.takeException(), isNull);
    });

    test('numbers in Western digits (${l.name})', () {
      useLanguage(l);
      final texts = [
        S.decimal(1234.5),
        S.decimal(0.25, digits: 2),
        S.perKwhInput(0.25, 'EUR'),
        S.proefNog(21),
        S.stapVan(2, 4),
        S.wp(400),
        S.urenKort(3),
      ];
      for (final s in texts) {
        expect(s, isNot(contains(_easternDigits)), reason: s);
        expect(s, contains(RegExp('[0-9]')), reason: s);
      }
    });
  }

  test('the device locale picks the new languages', () {
    expect(AppLanguage.fromCode('tr', 'TR'), AppLanguage.tr);
    expect(AppLanguage.fromCode('ar', 'SA'), AppLanguage.ar);
    expect(AppLanguage.fromCode('ar', 'MA'), AppLanguage.ar);
    expect(AppLanguage.fromCode('he', 'IL'), AppLanguage.he);
    expect(AppLanguage.fromCode('iw', 'IL'), AppLanguage.he);
  });

  test('country to suggest and country names for the new languages', () {
    expect(suggestedCountryCode(AppLanguage.tr, null), 'TR');
    expect(suggestedCountryCode(AppLanguage.he, null), 'IL');
    // Arabic: the phone's country when Arabic is spoken there, else Saudi
    // Arabia.
    expect(suggestedCountryCode(AppLanguage.ar, null), 'SA');
    expect(suggestedCountryCode(AppLanguage.ar, 'eg'), 'EG');
    expect(suggestedCountryCode(AppLanguage.ar, 'AE'), 'AE');
    expect(suggestedCountryCode(AppLanguage.ar, 'NL'), 'SA');
    useLanguage(AppLanguage.tr);
    expect(worldCountryName('SA'), 'Suudi Arabistan');
    useLanguage(AppLanguage.ar);
    expect(worldCountryName('SA'), 'المملكة العربية السعودية');
    useLanguage(AppLanguage.he);
    expect(worldCountryName('IL'), 'ישראל');
  });
}
