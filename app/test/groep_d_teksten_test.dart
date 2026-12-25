// Improvement round of 24 December 2026, group D: German, Danish,
// Norwegian and Swedish texts that said something else than the Dutch
// source, or that a native reader would stumble over.
//
// Each test pins one fault that was fixed; the old wording is named so
// the fault cannot come back unnoticed.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('off-grid "tight": the reserve is the app\'s own, not the user\'s', () {
    // Dutch: "Zo veel houdt de app zelf over als reserve." The four
    // languages said "your reserve", as if the user had set it.
    const yours = {
      AppLanguage.de: 'deine Reserve',
      AppLanguage.da: 'din reserve',
      AppLanguage.nb: 'reserven din',
      AppLanguage.sv: 'din reserv',
    };
    const app = {
      AppLanguage.de: 'hält die App selbst',
      AppLanguage.da: 'holder appen selv',
      AppLanguage.nb: 'holder appen selv',
      AppLanguage.sv: 'håller appen själv',
    };
    for (final l in yours.keys) {
      useLanguage(l);
      final t = S.ogSomKrap('2');
      expect(t, isNot(contains(yours[l]!)), reason: '$l');
      expect(t, contains(app[l]!), reason: '$l');
      expect(t, contains('kWh'), reason: '$l');
    }
  });

  test('all free: "nothing to unlock", not "nothing to lock"', () {
    const unlock = {
      AppLanguage.de: 'nichts freizuschalten',
      AppLanguage.da: 'intet at låse op',
      AppLanguage.nb: 'ingenting å låse opp',
      AppLanguage.sv: 'inget att låsa upp',
    };
    for (final e in unlock.entries) {
      useLanguage(e.key);
      for (final t in [
        S.gratisVoorJou(21),
        S.gratisVoorJou(21, zelf: true),
        S.gratisVoorJouProefAl,
      ]) {
        expect(t, contains(e.value), reason: '${e.key}');
      }
    }
  });

  test('German: meaning follows the Dutch', () {
    useLanguage(AppLanguage.de);
    // The number stands on the other phone, not on this one.
    expect(S.uitnodigingVerzoek('Tablet'), contains('auf dem anderen Handy'));
    expect(S.uitnodigingVerzoekZonderNaam, contains('auf dem anderen Handy'));
    // "een hele beurt": a whole run.
    expect(S.momentVoorbij, contains('ganzen Durchgang'));
    // "hoogste": the highest value, not "at most".
    expect(S.grafiekSemZon('2,1 kW', '13:00'), contains('Höchstwert'));
    expect(S.grafiekSemZon('2,1 kW', '13:00'), isNot(contains('höchstens')));
    expect(
      S.grafiekSemApparaat('Auto', '7 kW', '12 kWh'),
      isNot(contains('höchstens')),
    );
    // "Cheapest of the day" read as "cheapest by day"; the last sentence
    // was cut off after a colon.
    for (final t in [
      S.prijsNegatief('12:00', '14:00', isToday: true),
      S.prijsNegatiefNu('14:00'),
      S.prijsNegatiefVerwacht('12:00', '14:00', isToday: false),
      S.prijsNegatiefNuVerwacht('14:00'),
      S.prijsEigenNegatief('12:00', '14:00', isToday: true),
      S.prijsKansNegatief('12:00', '14:00', isToday: true),
    ]) {
      expect(t, isNot(contains('am günstigsten am Tag')));
      expect(t, isNot(contains('muss: ')));
      expect(t, contains('am besten'));
    }
    // One word for the phone.
    expect(S.huisQrLabel, contains('Handy'));
    expect(S.huisCameraUit, isNot(contains('Telefons')));
  });

  test(
    'Danish: highest, the button by its own name, one word for contract',
    () {
      useLanguage(AppLanguage.da);
      // "højst" is "at most"; the highest value is "højest".
      expect(S.grafiekSemZon('2,1 kW', '13:00'), contains('højest'));
      expect(S.grafiekSemApparaat('Bil', '7 kW', '12 kWh'), contains('højest'));
      // The button "Afbryd" is quoted, not used as a bare verb.
      final knop = '»${S.koppelOntkoppel}«';
      expect(S.koppelGarantieBosch, contains(knop));
      expect(S.koppelModbusWaarschuwing, contains('$knop i SunMoment'));
      expect(S.koppelOpenWaarschuwing, contains('$knop i SunMoment'));
      expect(S.contractCheckNogNiet(2, 8), contains('Aftaletjekket'));
    },
  );

  test('Norwegian: the weekly and monthly overview, word order, gender', () {
    useLanguage(AppLanguage.nb);
    final t = S.kanaalOverzichtUitleg;
    expect(t, contains('Søndag kveld: ukens beste vaskedag.'));
    expect(t, contains('Den 1. i måneden: forrige måned'));
    for (final stap in [
      S.koppelStapBosch,
      S.koppelStapSunStrong,
      S.koppelStapSolarAssistant,
    ]) {
      expect(stap, endsWith('Appen leser bare.'));
    }
    expect(S.fooiAantalInPlay, startsWith('Mer enn én?'));
    expect(S.contractCheckNogNiet(2, 8), contains('Avtalesjekken'));
    expect(S.terugleverGrensUitleg, startsWith('Tomt = '));
  });

  test('Swedish: the tab by its own name, measured, real words', () {
    useLanguage(AppLanguage.sv);
    // The tab is "I dag".
    expect(S.voorbeeldUitleg, contains('Så ser ${S.vandaag} ut.'));
    expect(S.kleineApparatenUitleg, startsWith('${S.vandaag} visar'));
    // "mätt" also means "full up"; the app says "uppmätt" elsewhere.
    expect(S.grafiekNietGemeten, 'Inte uppmätt');
    expect(S.liveGemetenDoor('mätare', '13:00'), startsWith('Uppmätt av'));
    expect(S.schattingGemetenOp('taket'), startsWith('Uppmätt på'));
    expect(S.allInZonderNettarief, startsWith('Nätavgiften'));
    expect(S.schattingBronnenUitleg, contains('dessa data'));
    // A number ("tal"), as in the other invitation texts; not a digit.
    expect(S.uitnodigingGeenGetal, contains('inget tal'));
  });

  test('no-break space before the unit symbol', () {
    const nb = '\u00A0';
    useLanguage(AppLanguage.de);
    expect(S.timerBereikHint, contains('24${nb}Std.'));
    useLanguage(AppLanguage.da);
    expect(S.timerBereikHint, contains('24${nb}t.'));
    expect(S.boilerVoetZonderPanelen, contains('60$nb°C'));
    useLanguage(AppLanguage.nb);
    expect(S.boilerVoetZonderPanelen, contains('60$nb°C'));
  });
}
