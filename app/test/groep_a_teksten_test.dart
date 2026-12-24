// Improvement round of 24 December 2026, group A: texts that said
// something else than the Dutch source.
//
// contractOnbekend: the app does not know yet how the user pays for
// power ("De app weet nog niet hoe je voor stroom betaalt"). In thirteen
// languages it read "you do not know yet how you pay", which tells the
// user they do not know their own contract.
//
// "Klaar vóór" in Spanish, Italian and Portuguese: "Lavadora listo",
// "Lavatrice pronto", "Máquina de lavar pronto": the adjective did not
// agree with the (mostly feminine) appliance names. Now without one:
// "Lavadora, para terminar antes de las 07:00: …". The Spanish dryer line
// ended "Ponlo cuando te venga bien" (lo: masculine) after "Secadora".
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_a_teksten_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

/// The word for the app (its subject) in the first sentence.
const _app = {
  AppLanguage.da: 'Appen ved endnu ikke',
  AppLanguage.de: 'Die App weiß noch nicht',
  AppLanguage.el: 'Η εφαρμογή δεν ξέρει',
  AppLanguage.fr: 'L’app ne sait pas',
  AppLanguage.it: 'L’app non sa',
  AppLanguage.lt: 'Programėlė dar nežino',
  AppLanguage.nb: 'Appen vet ennå ikke',
  AppLanguage.pl: 'Aplikacja nie wie',
  AppLanguage.pt: 'A app ainda não sabe',
  AppLanguage.ptBR: 'O app ainda não sabe',
  AppLanguage.ro: 'Aplicația nu știe',
  AppLanguage.tr: 'Uygulama',
  AppLanguage.ar: 'لا يعرف التطبيق',
  AppLanguage.nl: 'De app weet nog niet',
  AppLanguage.en: 'The app does not know',
};

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test(
    'contractOnbekend: the app does not know the contract, not the user',
    () {
      for (final e in _app.entries) {
        useLanguage(e.key);
        expect(S.contractOnbekend, startsWith(e.value), reason: '${e.key}');
      }
      // The old wording, "you do not know yet", is gone.
      for (final (l, you) in [
        (AppLanguage.de, 'Du weißt'),
        (AppLanguage.fr, 'Vous ne savez'),
        (AppLanguage.it, 'Non sai'),
        (AppLanguage.da, 'Du ved'),
        (AppLanguage.nb, 'Du vet'),
        (AppLanguage.pl, 'Nie wiesz'),
        (AppLanguage.ro, 'Încă nu știi'),
        (AppLanguage.ptBR, 'Você ainda não sabe'),
      ]) {
        useLanguage(l);
        expect(S.contractOnbekend, isNot(contains(you)), reason: '$l');
      }
    },
  );

  test('klaar vóór: no adjective that must agree with the name', () {
    const words = {
      AppLanguage.es: ['listo', 'lista'],
      AppLanguage.it: ['pronto', 'pronta'],
      AppLanguage.pt: ['pronto', 'pronta'],
      AppLanguage.ptBR: ['pronto', 'pronta'],
    };
    for (final e in words.entries) {
      useLanguage(e.key);
      for (final id in ['wasmachine', 'vaatwasser', 'wasdroger']) {
        final name = S.applianceName(id);
        for (final line in [
          S.klaarVoorPastNiet(name, '07:00'),
          S.klaarVoorKost(name, '07:00', '1 kWh'),
          S.klaarVoorPrijsDuurder(name, '07:00'),
          S.klaarVoorPrijsPastNiet(name, '07:00'),
        ]) {
          expect(line, startsWith('$name, '), reason: '${e.key}: $line');
          for (final w in e.value) {
            expect(
              RegExp('\\b$w\\b').hasMatch(line),
              isFalse,
              reason: '${e.key}: $line',
            );
          }
          expect(line, contains('07:00'), reason: '${e.key}: $line');
        }
      }
    }
  });

  test('the Spanish dryer line has no masculine "lo" after "Secadora"', () {
    useLanguage(AppLanguage.es);
    final name = S.applianceName('wasdroger');
    for (final today in [true, false]) {
      final line = S.prijsNietWakker(name, '07:00', '22:00', isToday: today);
      expect(line, isNot(contains('Ponlo')), reason: line);
      expect(line, startsWith('$name: '));
    }
  });

  // Pronouns after the appliance's name that did not agree with it:
  // "Lavadora: … para encenderlo", "Waschmaschine: …, der es einschaltet",
  // "Lavatrice: fallo partire", "Uscător de rufe: pornește-o",
  // "Lavavajillas: ponla". Now the appliance noun, or no pronoun.
  test('nobody home: the appliance noun, not a pronoun', () {
    const noun = {
      AppLanguage.es: 'el electrodoméstico',
      AppLanguage.it: 'l’elettrodomestico',
      AppLanguage.pt: 'o aparelho',
      AppLanguage.de: 'das Gerät',
      AppLanguage.ar: 'الجهاز',
      AppLanguage.he: 'המכשיר',
      AppLanguage.ro: 'aparatul',
    };
    const gone = {
      AppLanguage.es: 'encenderlo',
      AppLanguage.it: 'accenderlo',
      AppLanguage.pt: 'o ligar',
      AppLanguage.de: 'der es ',
      AppLanguage.ar: 'لتشغيله',
      AppLanguage.he: 'אותו',
      AppLanguage.ro: 'să-l',
    };
    for (final e in noun.entries) {
      useLanguage(e.key);
      for (final today in [true, false]) {
        final line = S.prijsNietNiemand(
          S.applianceName('wasmachine'),
          isToday: today,
        );
        expect(line, contains(e.value), reason: '${e.key}: $line');
        expect(line, isNot(contains(gone[e.key]!)), reason: '${e.key}: $line');
      }
    }
  });

  test('evening and example lines: no pronoun that must agree', () {
    useLanguage(AppLanguage.it);
    expect(
      S.avondLaatRond('Lavatrice', '10:00'),
      'Lavatrice: avvio domani verso le 10:00.',
    );
    useLanguage(AppLanguage.ro);
    expect(
      S.avondLaatRond('Uscător de rufe', '10:00'),
      'Uscător de rufe: pornire mâine pe la 10:00.',
    );
    useLanguage(AppLanguage.es);
    final line = S.voorbeeldRegel(S.vaatwasser, '13:00');
    expect(line, isNot(contains('ponla')));
    expect(line, contains('13:00'));
  });

  // A half hour in words, as most languages already did: Finnish,
  // Estonian, Polish, Hungarian, Romanian and Japanese said "0,5 tuntia".
  // Lithuanian keeps "0,5 val.": the word would need a case per sentence.
  test('a half hour in words', () {
    const want = {
      AppLanguage.fi: 'puoli tuntia',
      AppLanguage.et: 'pool tundi',
      AppLanguage.pl: 'pół godziny',
      AppLanguage.hu: 'fél óra',
      AppLanguage.ro: 'o jumătate de oră',
      AppLanguage.ja: '30分',
    };
    for (final e in want.entries) {
      useLanguage(e.key);
      expect(S.uren(const Duration(minutes: 30)), e.value);
    }
    for (final l in AppLanguage.values) {
      if (l == AppLanguage.lt) continue;
      useLanguage(l);
      final half = S.uren(const Duration(minutes: 30));
      expect(half, isNot(startsWith('0')), reason: '$l: $half');
      expect(S.uren(const Duration(minutes: 90)), isNot(half), reason: '$l');
    }
  });

  // The same in Polish, Czech, Hebrew and Arabic ("Pralka gotowe",
  // "Pračka hotovo", "מכונת כביסה מוכן", "غسالة الملابس جاهز"): the end
  // time now stands as a label in brackets.
  test('klaar vóór: the end time in brackets, no adjective', () {
    const words = {
      AppLanguage.pl: 'gotowe',
      AppLanguage.cs: 'hotovo',
      AppLanguage.he: 'מוכן',
      AppLanguage.ar: 'جاهز',
    };
    for (final e in words.entries) {
      useLanguage(e.key);
      final name = S.applianceName('wasmachine');
      for (final line in [
        S.klaarVoorPastNiet(name, '07:00'),
        S.klaarVoorKost(name, '07:00', '1 kWh'),
        S.klaarVoorPrijsDuurder(name, '07:00'),
        S.klaarVoorPrijsPastNiet(name, '07:00'),
      ]) {
        expect(line, startsWith('$name ('), reason: '${e.key}: $line');
        expect(line, contains('07:00): '), reason: '${e.key}: $line');
        expect(line, isNot(contains(e.value)), reason: '${e.key}: $line');
      }
    }
  });
}
