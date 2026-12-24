// Cycle 3, group M (angles 121–130: money and value perception),
// 17 November 2026: internal notes. Read
// with the launch switches as config.dart has them (decision G1).
//
// 121: the purchase card after the trial says "once" next to the store
//      (the line under the price only said "nothing renews").
// 125: a trial result of a few cents ("± € 0,04", "nog 222 beurten")
//      is not shown as money; the kWh say it, as on Today.
// 126: "Zo rekenen we" of counted sun runs says that earlier runs count
//      at today's prices too (a tariff change moves the total).
// 127: the own price per kWh asks for VAT included, in every language.
// 128–130: the help pages: commercial use, sharing and gifts, the refund
//      window per store; the terms say what stays free as the app does.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_m_test.dart
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/why_text.dart';

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('121: "once" on the purchase card, next to the store', () {
    // The words for "one time" per language (as each language's own
    // "eenmalig" line says it).
    const once = {
      AppLanguage.nl: 'één keer',
      AppLanguage.en: 'once',
      AppLanguage.de: 'einmal',
      AppLanguage.da: 'én gang',
      AppLanguage.fr: 'une seule fois',
      AppLanguage.sv: 'en gång',
      AppLanguage.nb: 'én gang',
      AppLanguage.fi: 'kerran',
      AppLanguage.et: 'ühe korra',
      AppLanguage.lt: 'vieną kartą',
      AppLanguage.pl: 'jednorazowo',
      AppLanguage.cs: 'jednou',
      AppLanguage.hu: 'egyszer',
      AppLanguage.it: 'una sola volta',
      AppLanguage.es: 'una sola vez',
      AppLanguage.pt: 'uma única vez',
      AppLanguage.ptBR: 'uma única vez',
      AppLanguage.el: 'μία φορά',
      AppLanguage.ro: 'o singură dată',
      AppLanguage.ja: '一度',
      AppLanguage.tr: 'bir kez',
      AppLanguage.ar: 'مرة واحدة',
      AppLanguage.he: 'פעם אחת',
    };
    test('every language has a word', () {
      expect(once.keys.toSet(), AppLanguage.values.toSet());
    });
    for (final e in once.entries) {
      test(e.key.name, () {
        final line = Strings.of(e.key).koopVia('Google Play');
        expect(line.toLowerCase(), contains(e.value.toLowerCase()));
        expect(line, contains('Google Play'));
      });
    }
  });

  group('125: a few cents of a trial are not shown as money', () {
    test('below 0,10 nothing, above it the amount', () {
      expect(trialMoneyText('EUR', 0.04), isNull);
      expect(trialMoneyText('EUR', 0.099), isNull);
      expect(trialMoneyText('EUR', null), isNull);
      expect(trialMoneyText(null, 3.0), isNull);
      expect(trialMoneyText('EUR', 0.10), isNotNull);
      expect(trialMoneyText('EUR', 2.31), contains('2,31'));
      // A currency without cents: below 10 nothing.
      expect(trialMoneyText('JPY', 6), isNull);
      expect(trialMoneyText('JPY', 120), contains('120'));
    });
  });

  group('126: counted sun runs are valued at the prices of now', () {
    Settings own() => Settings(
        country: Country.de,
        placeName: 'Köln',
        lat: 50.94,
        lon: 6.96,
        hasPanels: true,
        panels: 10,
        ownTariff:
            const OwnTariff(price: 0.32, export: 0.08, currency: 'EUR'));
    test('said under the sum of counted runs', () {
      usePlaceZone('Europe/Berlin');
      final w = sunSavingWhy(settings: own(), savedKwh: 9, logged: true);
      expect([for (final l in w.lines) l.text], contains(S.somPrijsVanNu));
    });
    test('not under an expectation (nothing counted yet)', () {
      usePlaceZone('Europe/Berlin');
      final w = sunSavingWhy(settings: own(), savedKwh: 9);
      expect([for (final l in w.lines) l.text],
          isNot(contains(S.somPrijsVanNu)));
    });
    test('every language has it', () {
      for (final l in AppLanguage.values) {
        expect(Strings.of(l).somPrijsVanNu.trim(), isNotEmpty, reason: l.name);
      }
    });
  });

  group('127: the own price per kWh: taxes and VAT included', () {
    const vat = {
      AppLanguage.nl: 'btw',
      AppLanguage.en: 'VAT',
      AppLanguage.de: 'MwSt',
      AppLanguage.da: 'moms',
      AppLanguage.fr: 'TVA',
      AppLanguage.sv: 'moms',
      AppLanguage.nb: 'mva',
      AppLanguage.fi: 'alv',
      AppLanguage.et: 'käibemaks',
      AppLanguage.lt: 'PVM',
      AppLanguage.pl: 'VAT',
      AppLanguage.cs: 'DPH',
      // Hungarian spells it in lower case, with the suffix assimilated
      // ("áfával"), as the Hungarian editor pass (November 2026) does.
      AppLanguage.hu: 'áfá',
      AppLanguage.it: 'IVA',
      AppLanguage.es: 'IVA',
      AppLanguage.pt: 'IVA',
      AppLanguage.el: 'ΦΠΑ',
      AppLanguage.ro: 'TVA',
      AppLanguage.ja: '消費税',
      AppLanguage.tr: 'KDV',
      AppLanguage.ar: 'ضريبة القيمة المضافة',
      AppLanguage.he: 'מע״מ',
    };
    for (final e in vat.entries) {
      test(e.key.name, () {
        expect(Strings.of(e.key).tariefPrijsVraag, contains(e.value));
      });
    }
  });

  group('128–130: help pages', () {
    String all(List<FaqItem> faq) =>
        [for (final f in faq) '${f.$1} ${f.$2.join(' ')}'].join('\n');
    test('commercial use: a question of its own, in nl, en and de', () {
      expect(faqNl.map((f) => f.$1), contains('Mag ik SunMoment zakelijk gebruiken?'));
      expect(faqEn.map((f) => f.$1), contains('Can I use SunMoment for my business?'));
      expect(faqDe.map((f) => f.$1),
          contains('Darf ich SunMoment geschäftlich nutzen?'));
    });
    test('refund: Google Play itself in the first 48 hours, then us', () {
      expect(all(faqNl), contains('48 uur'));
      expect(all(faqEn), contains('48 hours'));
      expect(all(faqDe), contains('48 Stunden'));
    });
    test('sharing: Google Play Family Library does not share it either', () {
      expect(all(faqNl), contains('Gezinsbibliotheek'));
      expect(all(faqEn), contains('Family Library'));
      expect(all(faqDe), contains('Familienmediathek'));
    });
  });

  group('128 and 4: the terms say what the app does', () {
    if (!export_io.Directory('../docs').existsSync()) {
      test('skipped in the open export',
          () => markTestSkipped('needs internal notes that are not in the open export'));
      return;
    }
    for (final f in [
      '../docs/juridisch/voorwaarden-en.md',
      '../docs/juridisch/voorwaarden-nl.md',
      '../docs/privacy-site/terms.md',
      '../docs/privacy-site/voorwaarden.md',
    ]) {
      test(f, () {
        final t = File(f).readAsStringSync().split('<!-- END PUBLIC -->').first;
        // Before: "without solar panels nothing stays free" — the cheap
        // hours stay free, and one price all day has no trial at all.
        expect(t, isNot(contains('without solar panels nothing stays free')));
        expect(t, isNot(contains('Zonder zonnepanelen blijft er na de proef niets gratis')));
        // Commercial use said plainly (section 3).
        expect(t, contains(RegExp('(business premises|bedrijfspand)')));
      });
    }
  });
}
