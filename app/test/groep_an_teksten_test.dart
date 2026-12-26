// Texts read language by language: who the app speaks to, clock times, units,
// and store texts that quote the app.

import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

/// Dart file code -> the strings without the comment lines.
String _source(String lang) => File('lib/l10n/strings_$lang.dart')
    .readAsLinesSync()
    .where((l) => !l.trimLeft().startsWith('//'))
    .join('\n');

/// The published parts of the store texts: file name -> text.
Map<String, String> _store() {
  final out = <String, String>{};
  final files = [
    File('../docs/store-teksten.md'),
    for (final d in ['store-teksten', 'store-teksten/eigen', 'app-store-teksten'])
      ...Directory('../docs/$d')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.md')),
  ];
  final part = RegExp(
      r'<!-- (LONG|DESC|NEW|SHORT|PROMO)[^>]*START -->(.*?)<!-- \1[^>]*END -->',
      dotAll: true);
  for (final f in files) {
    final t = f.readAsStringSync();
    final own = part.allMatches(t).map((m) => m[2]).join('\n');
    if (own.isNotEmpty) out[f.path.replaceFirst('../docs/', '')] = own;
  }
  return out;
}

void main() {
  if (!export_io.Directory('../docs').existsSync()) {
    test('skipped in the open export',
        () => markTestSkipped('needs internal notes that are not in the open export'));
    return;
  }
  final all = {for (final l in AppLanguage.values) l: Strings.of(l)};
  final store = _store();

  test('the user is not called a man', () {
    const markers = {
      'fr': [
        r'vous êtes (connecté|absent|payé|obligé|prêt)\b',
        r'Quand êtes-vous (absent|parti)\b',
        r"'Absent",
      ],
      'es': [r'tú mismo\b', r'estás (solo|conectado|dormido|despierto)\b'],
      'it': [r'\btu stesso\b', r'sei (pagato|connesso|sveglio|obbligato)\b'],
      'pt': [r'você mesmo\b', r'(?<!alguém )\bacordado\b', r'(é|está) obrigado\b'],
      'pt_br': [r'você mesmo\b', r'você está (acordado|conectado|sozinho)\b'],
    };
    markers.forEach((lang, list) {
      final text = _source(lang);
      for (final m in list) {
        expect(RegExp(m).firstMatch(text)?.group(0), isNull,
            reason: '$lang: $m');
      }
    });
  });

  test('one way to address the user per language', () {
    // Words that only exist in the other form of address.
    const wrong = {
      'nl': [r'\b(u|uw)\b(?! ?[=(])'],
      'de': [r'\b(Ihre?[nmrs]?)\b (App|Handy|Gerät|Strom|Waschmaschine)\b'],
      'fr': [r'(?<!\p{L})(tu|ton|tes|toi)(?!\p{L})'],
      'es': [r'\b(usted|ustedes|vosotros|vuestr[oa]s?)\b'],
      'it': [r'\b(Lei|Suo|Sua|Suoi)\b'],
      'pt': [r'\bvocê\b', r'\bteus?\b', r'\btuas?\b'],
      'cs': [r'\b(tvůj|tvoje|tvá|tvého|tvou)\b'],
      'lt': [r'\btavo\b'],
      'tr': [r'\b(senin|sana|seni|sende)\b'],
      'hu': [r'\b(Önnek|Önt|az Ön)\b'],
      'pl': [r'\b(Pana|Pani|Państwa|Państwo)\b'],
      'ro': [r'dumneavoastră'],
      'el': [r'(?<!\p{L})(εσείς|εσάς)(?!\p{L})'],
    };
    wrong.forEach((lang, list) {
      final text = _source(lang).split('\n').where((l) {
        final t = l.trimLeft();
        return t.contains("'") || t.contains('"');
      }).join('\n');
      for (final m in list) {
        final hit = RegExp(m, unicode: true).firstMatch(text);
        expect(
            hit == null
                ? null
                : text.substring(
                    (hit.start - 60).clamp(0, text.length), hit.end),
            isNull,
            reason: '$lang: $m');
      }
    });
  });

  test('one o\'clock takes the singular article', () {
    for (final l in [AppLanguage.es, AppLanguage.pt, AppLanguage.ptBR]) {
      final s = all[l]!;
      final bad = l == AppLanguage.es
          ? RegExp(r'\blas (0?1:\d\d)')
          : RegExp(r'\b(às|as|das) (0?1:\d\d)');
      for (final t in ['1:30', '01:00']) {
        for (final x in [
          s.meldTijdTip(t),
          s.meldTijdZet(t),
          s.autoGoedkoopHeleTijd(t),
        ]) {
          expect(x, contains(t));
          expect(bad.firstMatch(x), isNull, reason: '$l: $x');
        }
      }
    }
  });

  test('a clock time in a sentence has two digits for the hour', () {
    for (final lang in ['nl', 'de', 'es', 'it', 'pt', 'pt_br', 'da', 'sv']) {
      final hit = RegExp(r'(?<![\d:.–-])\b[1-9]:00\b').firstMatch(_source(lang)
          .split('\n')
          .where((l) => l.contains('23:00') || l.contains('22:00'))
          .join('\n'));
      expect(hit?.group(0), isNull, reason: lang);
    }
  });

  test('a later start is later than the advised time, in every language', () {
    const after = {
      AppLanguage.nl: 'na het advies',
      AppLanguage.en: 'after the advice',
      AppLanguage.de: 'nach der Empfehlung',
      AppLanguage.fr: 'après le conseil',
      AppLanguage.es: 'después del consejo',
      AppLanguage.it: 'dopo il consiglio',
    };
    after.forEach((l, words) =>
        expect(all[l]!.hcNaAdvies('2'), isNot(contains(words)), reason: '$l'));
  });

  test('the code that is sent is never called just a number of your phone', () {
    // It is random, and the sentence says that it is not the phone number.
    const random = {
      AppLanguage.nl: ['willekeurig', 'niet je telefoonnummer'],
      AppLanguage.en: ['random', 'not your phone number'],
      AppLanguage.de: ['zufällig', 'nicht deine Telefonnummer'],
      AppLanguage.fr: ['aléatoire', 'pas votre numéro de téléphone'],
      AppLanguage.es: ['aleatorio', 'no tu número de teléfono'],
      AppLanguage.it: ['casuale', 'non il tuo numero di telefono'],
      AppLanguage.pt: ['aleatório', 'não o seu número de telefone'],
      AppLanguage.ptBR: ['aleatório', 'não o seu número de telefone'],
      AppLanguage.da: ['tilfældig', 'ikke dit telefonnummer'],
      AppLanguage.sv: ['slumpad', 'inte ditt telefonnummer'],
      AppLanguage.nb: ['tilfeldig', 'ikke telefonnummeret ditt'],
      AppLanguage.fi: ['satunnainen', 'ei puhelinnumeroasi'],
      AppLanguage.et: ['juhuslik', 'mitte sinu telefoninumber'],
      AppLanguage.pl: ['losowy', 'nie twój numer telefonu'],
    };
    random.forEach((l, words) {
      for (final w in words) {
        expect(all[l]!.onlineStuurtHuis, contains(w), reason: '$l');
      }
    });
  });

  test('the step question is about the timer, not about the machine', () {
    const timer = {
      AppLanguage.nl: 'timer',
      AppLanguage.en: 'timer',
      AppLanguage.de: 'Timer',
      AppLanguage.es: 'temporizador',
      AppLanguage.it: 'timer',
      AppLanguage.pl: 'timer',
      AppLanguage.da: 'timer',
      AppLanguage.sv: 'timer',
    };
    timer.forEach((l, w) => expect(
        all[l]!.timerMerkStapEerstHalf('6', '1').toLowerCase(),
        contains(w.toLowerCase()),
        reason: '$l'));
  });

  test('a battery is a store of energy, a run is a start', () {
    // "magazyn" alone is a warehouse; "ciclu" a second word for "pornire".
    expect(
        RegExp(r"""['"][Mm]agazyn(y|u)?['".,]""").firstMatch(_source('pl')),
        isNull);
    expect(RegExp(r'\bciclu(l|ri|rile)?\b').firstMatch(_source('ro')), isNull);
  });

  test('Hebrew: a prefix joins a word without a hyphen', () {
    final s = all[AppLanguage.he]!;
    expect(s.leerFactor(10, 1, lager: true), contains('מיום אחד'));
    expect(s.leerFactor(10, 2, lager: true), contains('מיומיים'));
    expect(s.leerFactor(10, 5, lager: true), contains('מ-5'));
  });

  test('store texts quote the price notice as the app sends it', () {
    for (final l in AppLanguage.values) {
      final title = all[l]!.prijsGoedkoopTitel('#', isToday: true);
      final label = title.split('#').first.replaceAll(RegExp(r'[:\s]+$'), '');
      final code = switch (l) {
        AppLanguage.en => 'en-GB',
        AppLanguage.ptBR => 'pt-BR',
        _ => l.name,
      };
      expect(store['app-store-teksten/$code.md'], contains(label),
          reason: '$l');
      final play = store['store-teksten/$code.md'] ?? store['store-teksten.md'];
      expect(play, contains(label), reason: '$l');
    }
  });

  test('store texts: 10 km weather, a home battery, sunny days', () {
    expect(store.length, greaterThan(40));
    // "the sunniest days" would promise fewer notices than the app sends.
    final sunniest = RegExp(
        'sunniest|zonnigste|sonnigsten|más soleados|più soleggiati|'
        'aurinkoisimpina|kõige päikesepaistelisem');
    store.forEach((name, t) {
      expect(RegExp(r'\b2[ \u00A0]km').firstMatch(t), isNull, reason: name);
      expect(sunniest.firstMatch(t)?.group(0), isNull, reason: name);
      if (t.contains('🔌') && t.contains('📊')) {
        expect(t, contains('🔋'), reason: name);
      }
    });
    // The Spanish scheme pays less for what goes in, and is not "total".
    for (final f in ['store-teksten/es.md', 'app-store-teksten/es.md']) {
      expect(store[f], isNot(contains('compensación es total')));
    }
  });

  test('peak power is a test value, not the most a panel can give', () {
    all.forEach((l, s) {
      final text = [
        for (final (a, b) in s.woordenlijst)
          if (a.contains('kW')) b,
      ].join();
      // The conditions of the test are named in every language.
      expect(text, contains('W/m²'), reason: '$l');
      expect(text, contains('25'), reason: '$l');
    });
  });

  test('you got the notice, not the day', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    const wrong = {
      'nl': 'die al een melding kregen',
      'en': 'which already had a notification',
      'de': 'die schon einen Hinweis hatten',
      'fr': 'qui ont déjà eu une notification',
      'es': 'que ya tuvieron un aviso',
      'it': 'che hanno già avuto una notifica',
      'pt': 'que já tiveram uma notificação',
      'pt-BR': 'que já tiveram uma notificação',
      'da': 'der allerede fik en besked',
      'sv': 'som redan fick en notis',
      'nb': 'som allerede fikk et varsel',
      'fi': 'jotka jo saivat ilmoituksen',
      'et': 'mis juba said teate',
    };
    wrong.forEach((l, w) => expect(
        File('../docs/hulp/vragen-$l.md').readAsStringSync(),
        isNot(contains(w)),
        reason: l));
  });

  test('help page: a run is not called a program', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    // A program is what you pick on the machine; the app counts runs.
    const wrong = {
      'et': 'Igal programmil',
      'fi': 'Jokaisella ohjelmalla',
      'he': 'לכל תוכנית יש',
      'hu': 'Minden programnak',
      'ro': 'Fiecare program are',
      'sv': 'Varje program har',
      'tr': 'Her programın',
    };
    wrong.forEach((l, w) => expect(
        File('../docs/hulp/vragen-$l.md').readAsStringSync(),
        isNot(contains(w)),
        reason: l));
  });

  test('help page names the choice of waking hours as the app does', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    for (final l in AppLanguage.values) {
      final code = l == AppLanguage.ptBR ? 'pt-BR' : l.name;
      final page = File('../docs/hulp/vragen-$code.md')
          .readAsStringSync()
          .replaceAll(RegExp('[\u00A0\u202F]'), ' ');
      expect(page, contains(all[l]!.wakkerUrenTitel.replaceAll(RegExp('[\u00A0\u202F]'), ' ')),
          reason: '$l');
    }
  });

  test('Brazil: the hourly price comes from the supplier, not the grid', () {
    // The distribuidora runs the grid; the fornecedor sells the power.
    expect(
        RegExp('no app da sua distribuidora|o app da sua distribuidora mostra')
            .firstMatch(_source('pt_br')),
        isNull);
  });

  test('French has one word for the app', () {
    if (!export_io.Directory('../docs').existsSync()) {
      markTestSkipped('needs internal notes that are not in the open export');
      return;
    }
    // "Applis" stays: it is the name of a menu on some phones.
    final faq = File('../docs/hulp/vragen-fr.md').readAsStringSync();
    expect(RegExp(r'\bappli\b').hasMatch(faq), isFalse);
    expect(RegExp(r'\bappli\b').hasMatch(store['app-store-teksten/fr.md']!),
        isFalse);
  });
}
