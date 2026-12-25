// Sentences that contradicted another screen, or were wrong once a real value
// was filled in.

import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';

/// The strings of [lang] without the comment lines.
String _source(String lang) => File('lib/l10n/strings_$lang.dart')
    .readAsLinesSync()
    .where((l) => !l.trimLeft().startsWith('//'))
    .join('\n');

void main() {
  final all = {for (final l in AppLanguage.values) l: Strings.of(l)};

  test('a hint that sends you to Settings names the whole path', () {
    for (final e in all.entries) {
      final s = e.value;
      expect(s.geenApparaten, contains(s.grpApparaten), reason: '${e.key}');
      expect(s.geenApparaten, contains(s.instellingen), reason: '${e.key}');
      expect(s.geldDalprijsOnbekend, contains(s.stroomEnPrijs),
          reason: '${e.key}');
      expect(s.geldBatterijOnbekend, contains(s.grpPlaatsPanelen),
          reason: '${e.key}');
      expect(s.geldBatterijOnbekend, contains(s.grpDak), reason: '${e.key}');
      expect(s.thuisWisseltMeer, contains(s.grpThuisWeg), reason: '${e.key}');
      expect(s.allInNettariefKies, contains(s.instellingen),
          reason: '${e.key}');
    }
  });

  test('YouLess: the password stays on', () {
    expect(all[AppLanguage.nl]!.koppelStapYouless,
        allOf(contains('Laat het wachtwoord aan'), isNot(contains('Zet'))));
    expect(all[AppLanguage.en]!.koppelStapYouless,
        allOf(contains('Leave the password on'), isNot(contains('turn it off'))));
    expect(all[AppLanguage.de]!.koppelStapYouless,
        contains('Lass das Passwort an'));
  });

  test('the German rule starts on 25 February 2025 itself', () {
    expect(all[AppLanguage.nl]!.de51Mogelijk, contains('of later'));
    expect(all[AppLanguage.en]!.de51Mogelijk, contains('on or after'));
    expect(all[AppLanguage.en]!.deNieuwVraag, contains('on or after'));
    expect(all[AppLanguage.de]!.de51Mogelijk, contains('oder später'));
    expect(all[AppLanguage.fr]!.de51Mogelijk, contains('ou après'));
  });

  test('the bill hint asks for two different prices', () {
    expect(all[AppLanguage.nl]!.contractOnbekend, contains('verschillende'));
    expect(all[AppLanguage.en]!.contractOnbekend, contains('different prices'));
    expect(all[AppLanguage.de]!.contractOnbekend, contains('verschiedene'));
    expect(all[AppLanguage.fr]!.contractOnbekend, contains('différents'));
  });

  test('"earned back" is said as an estimate', () {
    expect(all[AppLanguage.nl]!.proefAlTerug('€ 5'), contains('naar schatting'));
    expect(all[AppLanguage.en]!.proefAlTerug('€5'), contains('estimate'));
    expect(all[AppLanguage.de]!.proefAlTerug('5 €'), contains('geschätzt'));
  });

  test('one name for the keys, the notification and the grid company', () {
    final en = _source('en');
    for (final wrong in [
      'link keys', 'counts with', 'counts in ', 'of own sun', 'own sun than',
      'Rather not', 'grid operator',
    ]) {
      expect(en, isNot(contains(wrong)));
    }
    expect(_source('nl'), isNot(matches(RegExp(r'\bnetbedrijf\b'))));
  });

  test('Spanish: "a la 1:00", but "a las 2:00"', () {
    final es = all[AppLanguage.es]!;
    final source = _source('es');
    expect(source, isNot(contains(r'termina hoy a las $tijd')));
    expect(source, isNot(contains(r'a las $tijd (según')));
    expect(source, isNot(contains('corriente de carga')));
    expect(es.kwhSpoken(1), '1 kilovatio hora');
    expect(es.kwhSpoken(2), '2 kilovatios hora');
  });

  test('Italian: the 8th and the 11th get an elided article', () {
    final it = all[AppLanguage.it]!;
    expect(it.schattingBijgewerkt('8 marzo'), contains('l’8 marzo'));
    expect(it.schattingBijgewerkt('11 marzo'), contains('l’11 marzo'));
    expect(it.schattingBijgewerkt('9 marzo'), contains('il 9 marzo'));
    expect(_source('it'), isNot(contains('sole proprio')));
    expect(_source('it'), isNot(contains('sole tuo')));
  });

  test('French: "soleil propre" is clean sun, not your own', () {
    final fr = all[AppLanguage.fr]!;
    expect(fr.accuOverzicht('2'),
        allOf(contains('votre propre soleil'), isNot(contains('soleil propre'))));
    expect(fr.regelPiekPerDag, contains('les font monter'));
    expect(fr.kwhSpoken(1), '1 kilowattheure');
    expect(fr.kwhSpoken(2), '2 kilowattheures');
  });

  test('Finnish and Estonian: one and several', () {
    expect(all[AppLanguage.fi]!.kwhSpoken(1), '1 kilowattitunti');
    expect(all[AppLanguage.fi]!.kwhSpoken(3), '3 kilowattituntia');
    expect(all[AppLanguage.et]!.kwhSpoken(1), '1 kilovatt-tund');
    expect(all[AppLanguage.et]!.kwhSpoken(3), '3 kilovatt-tundi');
    final et = _source('et');
    expect(et, contains("'mõni palju vähema päikesega päev'"));
    expect(et, isNot(contains('arvestab üht')));
  });

  test('the phase answer is about the car, not about the house', () {
    // The line below the question says it is not about the connection.
    const house = {
      AppLanguage.nl: 'aansluiting',
      AppLanguage.pt: 'ligação',
      AppLanguage.ptBR: 'ligação',
      AppLanguage.fi: 'liittymä',
      AppLanguage.et: 'liitumi',
      AppLanguage.el: 'παροχή',
      AppLanguage.ar: 'توصيل',
      AppLanguage.he: 'חיבור',
      AppLanguage.ja: '電源',
      AppLanguage.tr: 'bağlantı',
      AppLanguage.pl: 'przyłącz',
      AppLanguage.cs: 'přípoj',
      AppLanguage.hu: 'bekötés',
      AppLanguage.lt: 'įvad',
    };
    for (final e in house.entries) {
      final s = all[e.key]!;
      expect(s.auto1Fase, isNot(contains(e.value)));
      expect(s.auto3Fasen, isNot(contains(e.value)));
    }
  });

  test('the old scheme is not called the old installation', () {
    expect(all[AppLanguage.ptBR]!.regelOudeRegelingWaarde('X'),
        contains('regra antiga'));
    expect(all[AppLanguage.sv]!.regelOudeRegelingWaarde('X'),
        contains('gamla ordningen'));
    expect(all[AppLanguage.fi]!.regelOudeRegelingWaarde('X'),
        contains('vanha järjestely:'));
  });

  test('second names for the same thing are gone', () {
    const wrong = {
      'da': ['kontrakt', 'Kontrakt', 'opvaskeren'],
      'pt_br': ['Demasiado potente', 'corrente de recarga', 'bateria de tomada'],
      'sv': ['stickpropp-batteri'],
      'nb': ['Pluggbatteri'],
      'fi': ['Pistokeakku'],
      'et': ['pistikuaku'],
    };
    for (final e in wrong.entries) {
      final source = _source(e.key);
      for (final word in e.value) {
        expect(source, isNot(contains(word)), reason: '${e.key}: $word');
      }
    }
  });

  test('French: centime gets its plural from 2', () {
    final s = all[AppLanguage.fr]!;
    expect(s.schattingFout('1,9'), contains('1,9 centime par'));
    expect(s.schattingFout('2,3'), contains('2,3 centimes par'));
    expect(s.schattingFoutVergelijkbaar('0,1'), contains('0,1 centime par'));
    expect(s.schattingFoutVergelijkbaar('2,0'), contains('2,0 centimes par'));
  });

  test('a duration after "that is" does not need a plural verb', () {
    for (final (lang, verb) in [
      (AppLanguage.es, 'Son '),
      (AppLanguage.it, 'Sono '),
      (AppLanguage.pt, 'São '),
      (AppLanguage.ptBR, 'São '),
    ]) {
      final s = all[lang]!;
      expect(s.hcNaAdvies(s.duurKort(60)), isNot(startsWith(verb)));
      expect(s.hcVoorAdvies(s.duurKort(60)), isNot(startsWith(verb)));
    }
  });

  test('the power company of Liechtenstein is written out once', () {
    for (final e in all.entries) {
      final facts = e.value
          .weetjes(Country.li)
          .map((f) => f.toString())
          .where((f) => f.contains('LKW'));
      expect(facts.first, matches(RegExp('[(（]LKW')), reason: '${e.key}');
    }
  });

  test('the app and the help page use one name for one thing', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    const wrong = {
      'en': ['grid operator'],
      'fr': ['routeur', 'prix de gros'],
      'es': ['precio mayorista'],
      'it': ['all’ingrosso'],
      'pt': ['bateria de tomada', 'preço da bolsa'],
      'pt-BR': ['bateria de tomada', 'frase secreta', 'preço da bolsa'],
      'da': ['sikkerhedskopi', 'smartstik', 'uden sky.'],
      'sv': ['hemmabatteri', 'smart plugg', 'smart uttag', 'smarta uttag',
        'stickkontaktsbatteri', 'avisering '],
      'nb': ['smartplugg', 'pluggbatteri'],
      'fi': ['älypistorasia'],
      'et': ['pistikuga aku', 'ünaamiline leping'],
    };
    for (final e in wrong.entries) {
      final help = File('../docs/hulp/vragen-${e.key}.md').readAsStringSync();
      final source = _source(e.key.replaceAll('-', '_').toLowerCase());
      for (final word in e.value) {
        expect(help, isNot(contains(word)), reason: 'help ${e.key}: $word');
        // Facts about the market itself may name the wholesale price.
        if (word.contains('gros') ||
            word.contains('mayorista') ||
            word.contains('ingrosso') ||
            word.contains('bolsa')) {
          continue;
        }
        expect(source, isNot(contains(word)), reason: 'app ${e.key}: $word');
      }
    }
  });
}
