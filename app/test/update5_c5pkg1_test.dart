// c5pkg1 (concurrentie round, 21 November 2026, package 1, design p2 part
// C): the welcome screen names the electric car and the boiler in one
// sentence, in all 23 languages; the core line (own sun and cheap hours,
// decision D2 of 15 November) stays.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  test('nl and en name the car and the boiler after the core line', () {
    final nl = Strings.of(AppLanguage.nl).welkomUitleg;
    expect(Strings.of(AppLanguage.nl).welkomAutoBoiler,
        'De app helpt ook bij je elektrische auto en je boiler.');
    expect(nl, contains('eigen zon'));
    expect(nl, contains('goedkope uren'));
    final en = Strings.of(AppLanguage.en).welkomUitleg;
    expect(Strings.of(AppLanguage.en).welkomAutoBoiler,
        'The app also helps with your electric car and water heater.');
    expect(en, contains('own sun'));
    expect(en, contains('cheap hours'));
  });

  test('every language has the extra sentence (one more sentence)', () {
    // The car word per language, as the app's own car card names it.
    const car = {
      AppLanguage.ar: 'سيارتك الكهربائية',
      AppLanguage.cs: 'elektromobil',
      AppLanguage.da: 'elbil',
      AppLanguage.de: 'Elektroauto',
      AppLanguage.el: 'ηλεκτρικό σου αυτοκίνητο',
      AppLanguage.en: 'electric car',
      AppLanguage.es: 'coche eléctrico',
      AppLanguage.et: 'elektriauto',
      AppLanguage.fi: 'sähköauto',
      AppLanguage.fr: 'voiture électrique',
      AppLanguage.he: 'הרכב החשמלי',
      AppLanguage.hu: 'elektromos autó',
      AppLanguage.it: 'auto elettrica',
      AppLanguage.ja: '電気自動車',
      AppLanguage.lt: 'elektromobil',
      AppLanguage.nb: 'elbil',
      AppLanguage.nl: 'elektrische auto',
      AppLanguage.pl: 'auta elektrycznego',
      AppLanguage.pt: 'carro elétrico',
      AppLanguage.ptBR: 'carro elétrico',
      AppLanguage.ro: 'mașina ta electrică',
      AppLanguage.sv: 'elbil',
      AppLanguage.tr: 'elektrikli aracınız',
    };
    expect(car.length, AppLanguage.values.length);
    for (final l in AppLanguage.values) {
      // Its own line under the panels question (so "Nee" stays above the
      // fold); the core line on top no longer names the car.
      final text = Strings.of(l).welkomAutoBoiler;
      expect(text, contains(car[l]!), reason: l.name);
      expect(Strings.of(l).welkomUitleg, isNot(contains(car[l]!)),
          reason: l.name);
      // No amount or percentage in the welcome text (store rule).
      expect(text, isNot(matches(RegExp(r'%|€'))), reason: l.name);
    }
  });
}
