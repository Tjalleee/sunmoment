// Improvement round 2 of 24 December 2026, group F: European Portuguese,
// Brazilian Portuguese, Polish and Czech read against the Dutch source.
// A handful of the faults that were fixed, one or two per kind:
//
// - "nothing to lock" for "er valt niets te ontgrendelen" (pt, pt-BR, pl,
//   cs): the paywall text said the opposite of the Dutch.
// - One o'clock takes the singular article in Portuguese: "à 01:30",
//   "da 01:00" (pt had "às 01:30" everywhere; pt-BR in some texts).
// - Polish addressed the user with a capital "Twoje" in some texts and a
//   small "twoje" in most, and with masculine forms ("Wpisałeś", "sam").
// - Czech had four texts in the informal "ty" among the formal "vy".
// - "B replaces A" read the other way round in Czech, and with a
//   masculine participle after any device name in Polish and Portuguese.
// - The help pages and store texts: an informal form in a formal text, a
//   line quoted differently from the app, and hourly prices for European
//   countries that the app no longer has.
//
//   cd app && flutter test test/groep_f_teksten_test.dart
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

String _source(String code) =>
    File('lib/l10n/strings_$code.dart').readAsStringSync();

/// The listing itself: the text above the translator's notes.
String _listing(String path) =>
    File(path).readAsStringSync().split('## Translator notes').first;

void main() {
  final pt = Strings.of(AppLanguage.pt);
  final br = Strings.of(AppLanguage.ptBR);
  final pl = Strings.of(AppLanguage.pl);
  final cs = Strings.of(AppLanguage.cs);

  test('with one price all day there is nothing to unlock, not to lock', () {
    for (final (s, word) in [
      (pt, 'desbloquear'),
      (br, 'desbloquear'),
      (pl, 'odblokowywać'),
      (cs, 'odemykat'),
    ]) {
      for (final text in [
        s.gratisVoorJou(21),
        s.gratisVoorJou(21, zelf: true),
        s.gratisVoorJouProefAl,
      ]) {
        expect(text, contains(word));
      }
    }
  });

  test('Portuguese: one o\'clock takes the singular article', () {
    expect(pt.startOm('13:30'), 'Ligue às 13:30');
    expect(pt.startOm('01:30'), 'Ligue à 01:30');
    expect(pt.startZelfRond('01:10'), contains('da 01:10'));
    expect(pt.startZelfRond('11:10'), contains('das 11:10'));
    expect(br.startZelfRond('01:10'), contains('da 01:10'));
    expect(br.proefEindigtOm('01:30'), endsWith('à 01:30'));
    expect(br.proefEindigtOm('12:30'), endsWith('às 12:30'));
  });

  test('Portuguese: spoken units in the singular and the plural', () {
    for (final s in [pt, br]) {
      expect(s.ampSpoken(1), '1 ampere');
      expect(s.ampSpoken(16), '16 amperes');
      expect(s.kwhSpoken(1), '1 quilowatt-hora');
      expect(s.kwhSpoken(7), '7 quilowatts-hora');
    }
  });

  test('Portuguese: each country its own words, and the app\'s own terms', () {
    // "Solarengo" is a manor house; a sunny day is "soalheiro".
    expect(_source('pt'), isNot(contains('solareng')));
    expect(pt.teZonnig, 'Previsão demasiado soalheira');
    // The late-start line named a masculine "o" for any appliance.
    for (final n in [95, 60, 20]) {
      expect(pt.nuNogZon(n), startsWith('Se ligar agora, funciona '));
      expect(br.nuNogZon(n), startsWith('Se ligar agora, funciona '));
    }
    // Linking is "conectar" in Brazilian Portuguese, not "vincular".
    expect(_source('pt_br').toLowerCase(), isNot(contains('vincul')));
    expect(br.ampVraag, isNot(contains('ampères')));
    // The message with the link code warns not to pass it on.
    expect(pt.huisBericht('SM1-X'), contains('Não partilhe este código'));
    expect(br.huisBericht('SM1-X'), contains('Não compartilhe este código'));
    expect(br.duurKort(45), '45\u00A0min');
    expect(br.duurKort(150), '2\u00A0h 30\u00A0min');
  });

  test('Polish: a small "twoje" inside a sentence, as in most texts', () {
    final inside = RegExp(r'[a-ząćęłńóśźż,;] (Tw[oó][ji]\w*|Ty)(?!\w)');
    final hits = [
      for (final line in _source('pl').split('\n'))
        if (!line.trimLeft().startsWith('//') && inside.hasMatch(line))
          line.trim(),
    ];
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('Polish: no masculine forms for the user or for any device', () {
    final src = _source('pl');
    for (final word in [
      'Wpisałeś',
      'wymieniłeś',
      'włączyłeś',
      'Przeprowadziłeś',
      'Włącz urządzenie sam.',
      'widziany',
    ]) {
      expect(src, isNot(contains(word)), reason: word);
    }
    expect(pl.frAchtUren('8 godz.'), contains('Wpisano 8 godz.'));
    expect(
      pl.koppelVervangt('Homey', 'Shelly'),
      startsWith('Shelly zastąpi Homey.'),
    );
    expect(pl.koppelLaatstGezien('12:04'), 'ostatnio widziano o 12:04');
    expect(pl.startZelfRond('11:00'), 'Włączy się samoczynnie około 11:00.');
  });

  test('Polish: one word for a run and for the home battery', () {
    expect(pl.verhuisHuisgenoten, contains('cykle'));
    expect(pl.huisTeGroot, contains('nowych cykli'));
    expect(pl.accuZonderPanelen, contains('magazyn energii'));
    expect(pl.accuNetPct('30', '50'), contains('magazynu energii'));
  });

  test('Czech: the formal "vy" throughout', () {
    expect(cs.regelPiekAfschakelen, startsWith('Máte sjednaný příkon.'));
    expect(cs.piekNotitieAfschakelen, contains('zůstanete'));
    expect(cs.koppelStapSmartGateways, startsWith('Připojte bránu'));
    expect(cs.backupTelefoonKwijt, contains('ztratíte'));
    // The message a user sends to a housemate stays informal throughout.
    expect(cs.huisBericht('SM1-X'), contains('nesdílej s nikým'));
    expect(cs.huisBericht('SM1-X'), isNot(contains('nesdílejte')));
  });

  test('Czech: the new device replaces the old one, and the last day '
      'counts', () {
    expect(
      cs.koppelVervangt('Homey', 'Shelly'),
      startsWith('Shelly nahradí Homey.'),
    );
    expect(cs.gelijkeDagen('proměnlivo', 4), endsWith('čtvrtka včetně.'));
    expect(_source('cs'), isNot(contains('instalatér')));
    for (final n in [95, 60, 20]) {
      expect(cs.nuNogZon(n), startsWith('Když spotřebič zapnete teď, '));
    }
  });

  test('the reserve line says what the Dutch says: the end of the day, '
      'and the app\'s own reserve', () {
    expect(pt.ogSomKrap('2'), contains('ao fim do dia'));
    expect(br.ogSomKrap('2'), contains('termina o dia'));
    expect(pl.ogSomKrap('2'), contains('na koniec dnia'));
    expect(cs.ogSomKrap('2'), contains('na konci dne'));
    for (final s in [pt, br, pl, cs]) {
      // Two sentences, as in Dutch.
      expect(RegExp(r'\. ').allMatches(s.ogSomKrap('2')), hasLength(1));
    }
  });

  test('help pages: the formal form, and the app\'s own lines', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    String page(String code) =>
        File('../docs/hulp/vragen-$code.md').readAsStringSync();
    expect(page('pt'), isNot(contains('Os teus')));
    expect(page('pt'), isNot(contains('toques')));
    expect(page('cs'), isNot(contains('Tvá ')));
    expect(page('cs'), isNot(contains('Nesahej ')));
    expect(page('pt-BR'), isNot(contains('"')));
    expect(page('pt-BR'), isNot(contains('vincul')));
    String late(Strings s) => s.nuNogZon(95).split(' ').take(3).join(' ');
    expect(page('pt'), contains(late(pt)));
    expect(page('pt-BR'), contains(late(br)));
    expect(page('cs'), contains(late(cs)));
  });

  test('store texts: no hourly prices for Europe, the purchase belongs '
      'to the account, and "cheap today" as the app writes it', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    for (final code in ['pt', 'pt-BR', 'pl', 'cs']) {
      for (final dir in ['store-teksten', 'app-store-teksten']) {
        final text = _listing('../docs/$dir/$code.md');
        for (final gone in [
          'Hodinové ceny',
          'každou hodinu jiná cena',
          'preço diferente a cada hora',
          'inna cena co godzinę',
          'vale para um',
          'dotyczy jednego telefonu',
          'platí pro jeden telefon',
        ]) {
          expect(text, isNot(contains(gone)), reason: '$dir/$code: $gone');
        }
      }
    }
    for (final (code, s, hours) in [
      ('pt', pt, '22:00–08:00'),
      ('pt-BR', br, '23:00–07:00'),
      ('pl', pl, '23:00–07:00'),
      ('cs', cs, '23:00–07:00'),
    ]) {
      final line = s.prijsGoedkoopTitel(hours, isToday: true);
      for (final dir in ['store-teksten', 'app-store-teksten']) {
        expect(
          _listing('../docs/$dir/$code.md'),
          contains(line),
          reason: '$dir/$code',
        );
      }
    }
  });
}
