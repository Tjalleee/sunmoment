// Sentences that said something else than the Dutch ones, by language.

import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings_es.dart';
import 'package:sunmoment/l10n/strings_pt.dart';
import 'package:sunmoment/l10n/strings_pt_br.dart';

String _app(String lang) => File('lib/l10n/strings_$lang.dart')
    .readAsLinesSync()
    .where((l) => !l.trimLeft().startsWith('//'))
    .join('\n');

String _help(String lang) =>
    File('../docs/hulp/vragen-$lang.md').readAsStringSync();

void main() {
  test('one o’clock takes the singular article', () {
    final es = StringsEs(), pt = StringsPt(), br = StringsPtBr();
    expect(es.timerStapZelfAan('X', '2 h', '01:00'), contains('a la 01:00'));
    expect(es.voorbeeldRegel('X', '01:00'), contains('a la 01:00'));
    expect(es.voorbeeldDag('01:00', '02:00'),
        contains('entre la 01:00 y las 02:00'));
    expect(es.timerStapZelfAan('X', '2 h', '13:00'), contains('a las 13:00'));
    expect(pt.timerStapZelfAan('X', '2 h', '01:00'), contains('à 01:00'));
    expect(br.timerStapZelfAan('X', '2 h', '01:00'), contains('à 01:00'));
    expect(br.timerStapZelfAan('X', '2 h', '13:00'), contains('às 13:00'));
  });

  test('Brazilian: your own solar power saves, not all power you use', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    for (final t in [_app('pt_br'), _help('pt-BR')]) {
      expect(t, isNot(contains('kWh que você usa')));
      expect(t, isNot(contains('energia que você usa')));
    }
  });

  test('the time is when to set the timer, not the time to set it to', () {
    final es = StringsEs(), pt = StringsPt(), br = StringsPtBr();
    expect(es.aiStapPrecies('10:00'), isNot(contains('temporizador a')));
    expect(pt.aiStapPrecies('10:00'), isNot(contains('temporizador às')));
    expect(br.aiStapPrecies('10:00'), isNot(contains('timer às')));
  });

  test('no sentence takes the reader for a man', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    for (final (lang, words) in [
      ('es', ['en casa y despierto']),
      ('fr', ['satisfait', 'et réveillé']),
      ('it', ['attivarlo da solo']),
      ('pt', ['satisfeito', 'que o ajude', 'o pode ajudar']),
      ('pt_br', ['satisfeito', 'em casa e acordado']),
    ]) {
      for (final w in words) {
        expect(_app(lang), isNot(contains(w)), reason: '$lang: $w');
      }
    }
    expect(_help('es'), isNot(contains('estoy conectado')));
    expect(_help('fr'), isNot(contains('suis pas raccordé')));
    expect(_help('it'), isNot(contains('sono collegato')));
    expect(_help('pt'), isNot(contains('estou ligado')));
    expect(_help('pt-BR'), isNot(contains('stou ligado')));
    expect(_help('pt-BR'), isNot(contains('stou atrasado')));
  });

  test('the app plans the next appliance, it does not start it', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    for (final (lang, words) in [
      ('de', 'startet die App'),
      ('da', 'starter appen på egen sol'),
      ('sv', 'startar appen'),
      ('nb', 'starter appen det'),
      ('fi', 'sovellus käynnistää'),
      ('fr', 'l’app ne lance'),
      ('it', 'l’app fa partire'),
      ('es', 'la app no pone'),
      ('pt', 'a app só faz arrancar'),
      ('pt-BR', 'o app só começa'),
    ]) {
      expect(_help(lang), isNot(contains(words)), reason: lang);
    }
  });

  test('the help names things as the app does', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    expect(_help('pt'), isNot(contains('período experimental')));
    // Another maker's app keeps the long word.
    expect(
        RegExp('[lL]’application(?! de votre (onduleur|fournisseur))')
            .allMatches(_help('fr')),
        isEmpty);
  });
}
