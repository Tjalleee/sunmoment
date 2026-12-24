// Improvement round of 24 December 2026, group A: the boiler's sun line
// under its time switch on Today counts the sun that is LEFT for the
// boiler after the runs and the car (core/flex_load.dart, boilerSunOn).
// It read "Vandaag weinig zon" under "Zonnige dag" at the top of the same
// screen; it now says the sun is short for the boiler, not for the day.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_a_boiler_zon_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

/// The word for the boiler in each language, as its line uses it.
const _boiler = {
  AppLanguage.nl: 'boiler',
  AppLanguage.en: 'water heater',
  AppLanguage.de: 'warmwasserspeicher',
  AppLanguage.fr: 'ballon',
  AppLanguage.es: 'termo',
  AppLanguage.it: 'scaldabagno',
  AppLanguage.pt: 'termoacumulador',
  AppLanguage.ptBR: 'boiler',
  AppLanguage.da: 'varmtvandsbeholderen',
  AppLanguage.nb: 'berederen',
  AppLanguage.sv: 'beredaren',
  AppLanguage.fi: 'varaajalle',
  AppLanguage.et: 'boilerile',
  AppLanguage.lt: 'vandens šildytuvui',
  AppLanguage.pl: 'bojlera',
  AppLanguage.cs: 'bojler',
  AppLanguage.hu: 'bojlerre',
  AppLanguage.ro: 'boiler',
  AppLanguage.el: 'θερμοσίφωνα',
  AppLanguage.tr: 'termosifona',
  AppLanguage.ar: 'للسخان',
  AppLanguage.he: 'לדוד',
  AppLanguage.ja: '温水器',
};

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('the Dutch lines name the boiler, not the day', () {
    useLanguage(AppLanguage.nl);
    expect(
      S.boilerKlokWeinig(today: true),
      'Vandaag weinig zon over voor de boiler: hij warmt op met stroom van het net.',
    );
    expect(
      S.boilerKlokDeels(today: false),
      'Morgen deels zon voor de boiler: de rest komt van het net.',
    );
  });

  test('in every language both lines name the boiler, today and tomorrow', () {
    expect(_boiler.keys.toSet(), AppLanguage.values.toSet());
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final today in [true, false]) {
        for (final line in [
          S.boilerKlokWeinig(today: today),
          S.boilerKlokDeels(today: today),
        ]) {
          expect(
            line.toLowerCase(),
            contains(_boiler[l]),
            reason: '$l, today: $today: $line',
          );
        }
      }
      expect(
        S.boilerKlokWeinig(today: true),
        isNot(S.boilerKlokWeinig(today: false)),
        reason: '$l',
      );
    }
  });
}
