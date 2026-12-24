// SLOT-TAAL (final round, 18 November 2026): the last walk through the
// language. One word per term per language, the register per language, the
// RTL convention and the neutral watchdog sentences. Each check failed
// before the round's wording fixes.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

String _source(String code) =>
    File('lib/l10n/strings_$code.dart').readAsStringSync();

/// The file without its comment lines: the texts a user can meet.
String _texts(String code) => _source(code)
    .split('\n')
    .where((l) => !l.trimLeft().startsWith('//'))
    .join('\n');

void main() {
  group('one word per term', () {
    // The second word that had slipped in, per language file.
    const second = <String, List<String>>{
      // run: "Durchgang", as the German help pages and store text say.
      'de': ['Durchlauf', 'Durchläuf'],
      'da': ['omgang'],
      'sv': ['omgång', 'fullständiga versionen'],
      'nb': ['Prøvetid'],
      'es': ['paneles', 'ningún lavado', 'ningún uso'],
      'pt': ['nenhuma utilização'],
      'lt': ['plokšt'],
      'hu': ['paneljei', 'futtatást'],
      'fr': ['minuteur'],
      'ja': ['完全版', '見積もりを'],
      'cs': ['Zkušební verze'],
      'he': ['קוט"ש'],
    };
    second.forEach((code, words) {
      test(code, () {
        final t = _texts(code);
        for (final w in words) {
          expect(t.contains(w), isFalse, reason: '$code: "$w"');
        }
      });
    });

    test('nb: "runde" is no longer a run (only inside other words)', () {
      expect(RegExp(r'\brunde(r|ne)?\b').hasMatch(_texts('nb')), isFalse);
    });
  });

  group('register', () {
    test('el: informal throughout; "σας" only where several people are meant',
        () {
      final s = Strings.of(AppLanguage.el);
      for (final t in [
        s.accuBijnaGeenZon,
        s.buurTekst,
        s.uurWilIk,
        s.tariefStaatOp,
        s.tariefKostenHoe,
        s.omvormerGrens,
        s.basisVerbruik,
        s.controleTitel,
        s.accuVolRond('14:00'),
        s.accuNietVol('2'),
      ]) {
        expect(RegExp(r'(^|[^α-ωά-ώ])[Σσ]ας([^α-ωά-ώ]|$)').hasMatch(t), isFalse,
            reason: t);
      }
    });

    test('pl: "twój", "ci", "ciebie" in lower case inside a sentence', () {
      expect(
          RegExp(r'[a-ząćęłńóśźż,:] (Twoj|Twój|Twoi|Ci|Cię|Ciebie)\b')
              .hasMatch(_texts('pl')),
          isFalse);
    });

    test('lt and tr: the polite form in the price comparison and the '
        'purchase card', () {
      final lt = Strings.of(AppLanguage.lt);
      expect(lt.gratisVoorJou(21), startsWith('Neturite'));
      expect(lt.vergelijkEenUitleg, contains('mokate'));
      expect(Strings.of(AppLanguage.tr).nooitVanzelf, contains('yapmanız'));
    });

    test('he: an instruction is an infinitive, not a plural imperative', () {
      final he = Strings.of(AppLanguage.he);
      // Since Dec 2026 the line opens with a question ("Wil je meldingen
      // blijven krijgen?", every language); the instruction after it is
      // still the infinitive.
      expect(he.laatsteVoorStil, contains('יש להקיש'));
      expect(he.urenKiezen, startsWith('לבחור'));
      expect(he.buurDelen, startsWith('לספר'));
    });
  });

  group('the watchdog does not say "your roof" to a balcony set', () {
    const roof = <AppLanguage, String>{
      AppLanguage.nl: 'dak',
      AppLanguage.en: 'roof',
      AppLanguage.de: 'Dach',
      AppLanguage.fr: 'toit',
      AppLanguage.da: 'tag ',
      AppLanguage.sv: 'tak ',
      AppLanguage.nb: 'Taket',
      AppLanguage.fi: 'Kattosi',
      AppLanguage.et: 'katus',
      AppLanguage.lt: 'stogas',
      AppLanguage.pl: 'dach',
      AppLanguage.cs: 'střecha',
      AppLanguage.hu: 'tetőd',
      AppLanguage.it: 'tetto',
      AppLanguage.es: 'tejado',
      AppLanguage.pt: 'telhado',
      AppLanguage.ptBR: 'telhado',
      AppLanguage.el: 'στέγη',
      AppLanguage.ro: 'coperișul',
      AppLanguage.ja: '屋根',
      AppLanguage.tr: 'atınız',
      AppLanguage.ar: 'سطحك',
      AppLanguage.he: 'הגג',
    };
    for (final l in AppLanguage.values) {
      test(l.name, () {
        final s = Strings.of(l);
        for (final t in [
          s.waakhondUnknown,
          s.waakhondHealthy(98),
          s.waakhondSlightlyLow(88),
          s.waakhondCheck(70),
        ]) {
          expect(t.contains(roof[l]!), isFalse, reason: '${l.name}: $t');
        }
      });
    }
  });

  group('numbers and marks', () {
    test('a percentage without a space where the language writes "94%"', () {
      for (final l in [
        AppLanguage.en,
        AppLanguage.et,
        AppLanguage.pl,
        AppLanguage.hu,
        AppLanguage.it,
        AppLanguage.ptBR,
        AppLanguage.el,
        AppLanguage.ro,
      ]) {
        final s = Strings.of(l);
        expect(s.accuStand(50, '12:00'), contains('50%'), reason: l.name);
        expect(s.accuWhySpec('10', 90, '5'), contains('90%'), reason: l.name);
      }
    });

    test('ar and he: the window in the reason of a notification is isolated '
        'left to right, as in the title', () {
      for (final l in [AppLanguage.ar, AppLanguage.he]) {
        expect(Strings.of(l).redenZon('10:30–14:30'),
            contains('\u206610:30–14:30\u2069'),
            reason: l.name);
      }
    });

    test('he: "and 2 tips" takes the hyphen before a number', () {
      expect(Strings.of(AppLanguage.he).proefResultaat(2, 2, '3', null),
          contains('ו-2 '));
    });
  });

  group('a sentence names a button by the label of that button', () {
    test('pt-BR: "Já feito"', () {
      final s = Strings.of(AppLanguage.ptBR);
      expect(s.huisAlleenZon, contains(s.alGedaan));
      expect(s.alGedaanNietOpZon, startsWith(s.alGedaan));
      expect(s.geldBatterijOnbekend, contains(s.instellingen));
    });
    test('fr: "Paramètres"', () {
      final s = Strings.of(AppLanguage.fr);
      expect(s.geldBatterijOnbekend, contains(s.instellingen));
      expect(s.resetTekst(null), contains(s.instellingen));
    });
    test('sv: "I dag"', () {
      final s = Strings.of(AppLanguage.sv);
      expect(s.gemetenAlleenOpen, contains(s.vandaag));
    });
    test('en: one word for the notification, the water heater and the '
        'balcony kit', () {
      final s = Strings.of(AppLanguage.en);
      expect(s.kanaalDag, 'Daily notification');
      expect(s.boilerVermogen, contains('water heater'));
      expect(s.balkonsetKnop, 'Balcony kit');
      expect(s.tariefPrijsVraag, contains("supplier's app"));
    });
  });
  // SLOT-TAAL-2 (final round, second walk): what the second reading
  // unified. Each check failed before its wording fix.
  group('second walk', () {
    const roof = <AppLanguage, String>{
      AppLanguage.nl: 'dak',
      AppLanguage.en: 'roof',
      AppLanguage.de: 'Dach',
      AppLanguage.fr: 'toit',
      AppLanguage.da: 'tag',
      AppLanguage.sv: ' tak',
      AppLanguage.nb: 'taket',
      AppLanguage.fi: 'kattoosi',
      AppLanguage.et: 'katus',
      AppLanguage.lt: 'stog',
      AppLanguage.pl: 'dach',
      AppLanguage.cs: 'střeše',
      AppLanguage.hu: 'tető',
      AppLanguage.it: 'tetto',
      AppLanguage.es: 'tejado',
      AppLanguage.pt: 'telhado',
      AppLanguage.ptBR: 'telhado',
      AppLanguage.el: 'στέγη',
      AppLanguage.ro: 'acoperiș',
      AppLanguage.ja: '屋根',
      AppLanguage.tr: 'çatı',
      AppLanguage.ar: 'سطح',
      AppLanguage.he: 'גג',
    };
    test('saving a day yield does not say "your roof" to a balcony set', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        for (final n in [1, 2, 5]) {
          expect(s.opbrengstNogDagen(n).contains(roof[l]!), isFalse,
              reason: '${l.name}: ${s.opbrengstNogDagen(n)}');
        }
        expect(s.opbrengstLeert.contains(roof[l]!), isFalse,
            reason: '${l.name}: ${s.opbrengstLeert}');
      }
    });

    test('he: one person is addressed, never "you" in the plural', () {
      final plural = RegExp(
          '(^|[^א-ת])(ש?אתם|שלכם|לכם|אתכם|אצלכם|איתכם|כולכם|בעצמכם|משלכם|'
          'תראו|תקבלו|ראיתם|רציתם|השתמשו|הדביקו|כתבו|שלחו|השוו|הסתכלו)'
          r'([^א-ת]|$)');
      final hits = [
        for (final line in _texts('he').split('\n'))
          if (plural.hasMatch(line)) line.trim()
      ];
      expect(hits, isEmpty);
    });

    test('ar: a run is "تشغيل"; two days after a preposition or as a '
        'duration is "يومين"', () {
      expect(_texts('ar').contains('دورة'), isFalse);
      expect(_texts('ar').contains('دورات'), isFalse);
      final ar = Strings.of(AppLanguage.ar);
      expect(ar.proefStartTitel(2), contains('لمدة يومين'));
      expect(ar.proefStartKnop(2), contains('يومين'));
      expect(ar.proefNog(2), contains('يومان'));
    });

    test('the new link code is named as the code in the invitation', () {
      const word = <AppLanguage, String>{
        AppLanguage.de: 'Verbindungscode',
        AppLanguage.da: 'forbindelseskode',
        AppLanguage.nb: 'tilkoblingskode',
        AppLanguage.et: 'ühenduskood',
        AppLanguage.pl: 'kod do połączenia',
        AppLanguage.cs: 'kód k propojení',
        AppLanguage.hu: 'összekapcsolási kód',
        AppLanguage.ro: 'de conectare',
        AppLanguage.tr: 'bağlantı kodu',
        AppLanguage.ja: '接続コード',
        AppLanguage.he: 'קוד קישור',
        AppLanguage.ptBR: 'código de conexão',
        AppLanguage.es: 'para conectar',
      };
      word.forEach((l, w) {
        final s = Strings.of(l);
        expect(s.huisBerichtOnderwerp, contains(w), reason: l.name);
        expect(s.huisNieuweCode, contains(w), reason: l.name);
      });
    });

    test('a notification is not a "message" in one place and a '
        '"notification" in the next', () {
      const second = <AppLanguage, String>{
        AppLanguage.de: 'itteilung',
        AppLanguage.fr: 'essage',
        AppLanguage.it: 'essaggi',
        AppLanguage.ro: 'esaj',
        AppLanguage.sv: 'eddelande',
        AppLanguage.he: 'הודע',
      };
      second.forEach((l, w) {
        final s = Strings.of(l);
        for (final t in [s.wanneerMomentUitleg, s.kanaalDag, s.stilGeen]) {
          expect(t.contains(w), isFalse, reason: '${l.name}: $t');
        }
      });
      expect(_texts('cs').toLowerCase().contains('upozornění'), isFalse);
      expect(_texts('et').toLowerCase().contains('teavitus'), isFalse);
    });

    test('one word per term, second walk', () {
      const second = <String, List<String>>{
        'de': ['Logbuch', 'Heimbatterie', 'Kopplungscode'],
        'fr': ['stuce', 'prix de la bourse', 'prix du marché'],
        'da': ['elleverandør', 'koblingskode'],
        'it': ['il boiler', 'tuo boiler'],
        'lt': ['Boileris', 'boileris', 'boilerio'],
        'ja': ['給湯器', 'パワーコンディショナの', 'パワーコンディショナ：'],
        'pl': ['Wskazówki', 'bateria domowa'],
        'cs': ['Záznam jako', 'záznamem'],
        'hu': ['tthoni akkumulátor', 'párosít'],
        'pt_br': ['bateria doméstica', 'pareamento'],
        'el': ['οικιακή μπαταρία'],
      };
      second.forEach((code, words) {
        final t = _texts(code);
        for (final w in words) {
          expect(t.contains(w), isFalse, reason: '$code: "$w"');
        }
      });
      expect(RegExp(r'[^A-Za-z]inverter').hasMatch(_texts('nb')), isFalse);
      // Dutch: "startscherm" (Android's word), except in the one
      // sentence that only an iPhone shows: Apple says "beginscherm".
      useLanguage(AppLanguage.nl);
      expect(S.widgetPinUitlegIos, contains('beginscherm'));
      expect(
          'beginscherm'.allMatches(_texts('nl')).length, 1,
          reason: 'only widgetPinUitlegIos');
    });
  });
}
