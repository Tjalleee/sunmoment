// 19 languages (29 October 2026): every language fills in what it is given.
// The five first languages have exact wording in their own tests; here only
// the structure, for every language: no empty text, every placeholder used.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';

const a = 'QQa', b = 'QQb', c = 'QQc';

/// (name, text, what it must contain).
List<(String, String, List<String>)> _cases(Strings s) => [
      ('deelRegel', s.deelRegel(a, b, c), [a, b, c]),
      ('besteKans', s.besteKans(a, isToday: true), [a]),
      ('widgetBesteKans', s.widgetBesteKans(a), [a]),
      ('weekTekst', s.weekTekst(a), [a]),
      ('verouderdeData', s.verouderdeData(a), [a]),
      ('verouderdeVerwachting', s.verouderdeVerwachting(a), [a]),
      ('teVeelVoorEenRichting', s.teVeelVoorEenRichting(37), ['37']),
      ('dakStekkerKort', s.dakStekkerKort(37, 41, a), ['37', '41', a]),
      ('panelenAantal', s.panelenAantal(37), ['37']),
      ('checkAchtergrondOud', s.checkAchtergrondOud(a), [a]),
      ('actieTimerGezet', s.actieTimerGezet(a), [a]),
      ('heroStraks', s.heroStraks(a, b), [a, b]),
      ('boilerKlok', s.boilerKlok(a, b), [a, b]),
      ('stapVan', s.stapVan(3, 4), ['3', '4']),
      ('besparingKop', s.besparingKop(a), [a]),
      ('avondmeldingAan', s.avondmeldingAan(a), [a]),
      ('gisterenOm', s.gisterenOm(a), [a]),
      ('eindtijd', s.eindtijd(a), [a]),
      ('startOm', s.startOm(a), [a]),
      ('timerVanaf', s.timerVanaf(a, morgen: true), [a]),
      ('urenKort', s.urenKort(37), ['37']),
      ('oudeRegelingVraag', s.oudeRegelingVraag(a), [a]),
      ('startRond', s.startRond(a), [a]),
      ('proefNog', s.proefNog(37), ['37']),
      ('koopKnop', s.koopKnop(a), [a]),
      ('huisLaatst', s.huisLaatst(a), [a]),
      ('huisBericht', s.huisBericht(a), [a]),
      ('verdeling', s.verdeling(a, 37, b, 41), [a, '37', b, '41']),
      ('watt', s.watt(737), ['737']),
      ('autoAdvies', s.autoAdvies(a, b, 16, c), [a, b, '16', c]),
      ('klaarRond', s.klaarRond(a), [a]),
      ('maandKwh', s.maandKwh(37), ['37']),
      ('pauzeTot', s.pauzeTot(a), [a]),
      ('pauzeKort', s.pauzeKort(a), [a]),
      ('pauzeVandaag', s.pauzeVandaag(a), [a]),
      ('pauzeCheck', s.pauzeCheck(a), [a]),
      ('zetTimerOp', s.zetTimerOp(a), [a]),
      ('klaarRondZin', s.klaarRondZin(a), [a]),
      ('startZelfRond', s.startZelfRond(a), [a]),
      ('voorstelLabel', s.voorstelLabel(a), [a]),
      ('heroTimerNu', s.heroTimerNu(a), [a]),
      ('heroAanNu', s.heroAanNu(a), [a]),
      ('timerGezetRond', s.timerGezetRond(a), [a]),
      ('markeerTimerGezet', s.markeerTimerGezet(a), [a]),
      ('dakVerwacht', s.dakVerwacht(a, isToday: true), [a]),
      ('actieAangezet', s.actieAangezet(a), [a]),
      ('meldingGenoteerd', s.meldingGenoteerd(a), [a]),
      ('aangezetOm', s.aangezetOm(a), [a]),
      ('markeerAangezet', s.markeerAangezet(a), [a]),
      ('andereTijdzone', s.andereTijdzone(a), [a]),
      ('zonweekBespaard', s.zonweekBespaard(a), [a]),
      ('waakhondHealthy', s.waakhondHealthy(37), ['37']),
      ('waakhondCheck', s.waakhondCheck(37), ['37']),
      ('avondKlaarOver', s.avondKlaarOver(a, b, c), [a, b, c]),
      ('avondStartOver', s.avondStartOver(a, b, c), [a, b, c]),
      ('avondEindtijd', s.avondEindtijd(a, b), [a, b]),
      ('avondVanaf', s.avondVanaf(a, b), [a, b]),
    ];

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  for (final l in AppLanguage.values) {
    group(l.name, () {
      final s = Strings.of(l);

      test('every placeholder is used', () {
        for (final (name, text, parts) in _cases(s)) {
          expect(text.trim(), isNotEmpty, reason: name);
          for (final p in parts) {
            // Case does not matter: a direction can start a sentence or not.
            expect(text.toLowerCase(), contains(p.toLowerCase()),
                reason: '$name: $text');
          }
        }
      });

      test('days, months and numbers', () {
        final days = [for (var d = 1; d <= 7; d++) s.weekdagKort(d)];
        final long = [for (var d = 1; d <= 7; d++) s.weekdagLang(d)];
        final months = [for (var m = 1; m <= 12; m++) s.maandNaam(m)];
        expect(days.toSet(), hasLength(7));
        expect(long.toSet(), hasLength(7));
        expect(months.toSet(), hasLength(12));
        for (final t in [...days, ...long, ...months]) {
          expect(t.trim(), isNotEmpty);
        }
        for (var m = 1; m <= 12; m++) {
          final d = DateTime(2026, m, 17);
          expect(s.datumKort(d), contains('17'));
          expect(s.maandTitel(m), isNotEmpty);
        }
        // A decimal sign of its own (3,5 or 3.5), never a thousands
        // separator or more digits than asked.
        expect(s.decimal(3.45), anyOf('3,5', '3.5'));
        expect(s.decimal(2.25, digits: 2), anyOf('2,25', '2.25'));
        expect(s.decimal(7, digits: 0), '7');
        // R11B (review 11, #18): Arabic says the half hour in words
        // ("ساعة ونصف"). The Hebrew editor pass (November 2026) does the
        // same for up to two and a half hours ("שעה וחצי"), on purpose:
        // that is how Hebrew says it.
        if (l != AppLanguage.ar && l != AppLanguage.he) {
          expect(s.uren(const Duration(minutes: 90)), contains('1'));
          expect(s.uren(const Duration(minutes: 90)), contains('5'));
        }
        for (final c in Country.values) {
          expect(s.besparingFeit(c), contains('⁠–⁠'));
        }
      });
    });
  }

  test('short lists of names: a comma, Japanese and Arabic their own mark',
      () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(
          s.joinNames(['A', 'B']),
          switch (l) {
            AppLanguage.ja => 'A、B',
            AppLanguage.ar => 'A، B',
            _ => 'A, B',
          },
          reason: l.name);
      expect(s.joinNames(['A']), 'A');
    }
  });

  testWidgets('Flutter has material texts for every language', (t) async {
    for (final l in AppLanguage.values) {
      final locale = Locale(l.languageCode, l.countryCode);
      expect(
          GlobalMaterialLocalizations.delegate.isSupported(locale), isTrue,
          reason: l.name);
      late MaterialLocalizations m;
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: [
          for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
        ],
        locale: locale,
        home: Builder(builder: (context) {
          m = MaterialLocalizations.of(context);
          return const SizedBox();
        }),
      ));
      await t.pumpAndSettle();
      // Not the English fallback (except for English itself).
      if (l != AppLanguage.en) {
        expect(m.cancelButtonLabel, isNot('Cancel'), reason: l.name);
      }
      expect(t.takeException(), isNull);
    }
  });
}
