// r4-n (review 4, #11 and #32): one way to write numbers, per language,
// and the Dutch terms from internal notes.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';

Strings s(AppLanguage l) => Strings.of(l);

void main() {
  group('estimates (approx)', () {
    // Review 6, §3.18 (R3-D): Dutch says "ongeveer", not "±".
    test('Dutch says "ongeveer" with a no-break space', () {
      final nl = s(AppLanguage.nl);
      expect(nl.approxKwh('22'), 'ongeveer\u00A022\u00A0kWh');
      expect(nl.approxPercent(94), 'ongeveer\u00A094%');
      expect(nl.dektMetZon(70), 'Dekt ongeveer\u00A070% met zon.');
    });

    test('English never shows "±": "about"', () {
      final en = s(AppLanguage.en);
      expect(en.approxKwh('22'), 'about\u00A022\u00A0kWh');
      expect(en.approxPercent(94), 'about\u00A094%');
      expect(en.tipScheelt(en.withKwh('2')), 'Saves about\u00A02 kWh each time.');
      expect(en.dalKwh('2.0'), startsWith('About\u00A02.0'));
    });

    test('no language writes "±" in a number text', () {
      for (final l in AppLanguage.values) {
        final t = s(l);
        final texts = [
          t.approxKwh('1,6'),
          t.approxPercent(70),
          t.dektMetZon(70),
          t.dektKort(70),
          t.zonKwh('1,6'),
          t.dakSchuin,
          t.terugverdienNog(3, '€2,99'),
          t.ogNu(60),
        ];
        for (final x in texts) {
          expect(x, isNot(contains('±')), reason: '$l: $x');
        }
      }
    });

    test('a line that starts with an estimate starts with a capital', () {
      expect(s(AppLanguage.de).approxStart('2×'), 'Ca. 2×');
      expect(s(AppLanguage.en).terugverdienNog(3, '€2.99'),
          startsWith('About\u00A03 more runs'));
      // No case: unchanged.
      expect(s(AppLanguage.ja).approxStart('2'), '約2');
      expect(s(AppLanguage.nl).approxStart('2'), 'Ongeveer\u00A02');
    });
  });

  group('percent per language', () {
    test('each language its own convention', () {
      expect(s(AppLanguage.en).percent(94), '94%');
      expect(s(AppLanguage.nl).percent(94), '94%');
      expect(s(AppLanguage.de).percent(94), '94 %');
      expect(s(AppLanguage.fr).percent(94), '94 %');
      expect(s(AppLanguage.fr).approxPercent(94), 'environ 94 %');
      expect(s(AppLanguage.tr).percent(94), '%94');
      expect(s(AppLanguage.ja).approxPercent(94), '約94%');
      expect(s(AppLanguage.ja).approxKwh('22'), '約22 kWh');
    });

    test('Arabic and Hebrew keep the number left-to-right', () {
      for (final l in [AppLanguage.ar, AppLanguage.he]) {
        final t = s(l);
        expect(t.percent(94), '\u206694%\u2069', reason: '$l');
        expect(t.withKwh('1.6'), '\u20661.6 kWh\u2069', reason: '$l');
        // The word for "about" stays outside the isolate.
        expect(t.approxPercent(94), endsWith('\u206694%\u2069'));
        expect(t.approxPercent(94).startsWith('\u2066'), isFalse);
      }
      expect(s(AppLanguage.ar).approxKwh('1.6'), 'نحو \u20661.6 kWh\u2069');
      expect(s(AppLanguage.he).approxKwh('1.6'), 'כ־\u20661.6 kWh\u2069');
    });
  });

  group('money and short numbers', () {
    test('Dutch money: "€ 0,19"', () {
      expect(s(AppLanguage.nl).money(Currency.eur, '0,19'), '€ 0,19');
      expect(s(AppLanguage.en).money(Currency.eur, '0.19'), '€0.19');
    });

    test('decimalShort drops a zero decimal part only', () {
      expect(s(AppLanguage.nl).decimalShort(2.0), '2');
      expect(s(AppLanguage.nl).decimalShort(1.6), '1,6');
      expect(s(AppLanguage.en).decimalShort(2.04), '2');
      expect(s(AppLanguage.en).decimalShort(10.0, digits: 0), '10');
    });
  });

  group('wording (#11 English, #32 Dutch)', () {
    test('English: no "yield", "Not set", hours written out', () {
      final en = s(AppLanguage.en);
      for (final t in [
        en.voerOpbrengstIn,
        en.opbrengstVeld,
        en.jaarOpbrengstKort,
        en.waakhond,
      ]) {
        expect(t.toLowerCase(), isNot(contains('yield')), reason: t);
      }
      expect(en.timerKlaarOver, 'Ready in … hours');
    });

    test('Dutch: "en" in titles, "Zet … aan" in notifications', () {
      final nl = s(AppLanguage.nl);
      expect(nl.privacyBronnen, 'Privacy en bronnen');
      expect(nl.feedbackTitel, 'Vragen en hulp');
      expect(nl.gedaan, 'Aangezet');
    });
  });
}
