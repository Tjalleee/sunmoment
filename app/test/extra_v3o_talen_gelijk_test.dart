// 200 verbeteringen, ronde 3, groep O (uitleg en talen, 22 Dec 2026): do
// all 23 languages say the same thing? Measured on the ARB export of the
// texts (app/l10n_arb, written by tool/l10n_arb.py from lib/l10n), so
// every text the app has is covered, also the ones no screen test opens.
//
// 0. Every value slot ({tijd}, {name}) of the Dutch text is in every
//    translation.
// 1. A number in the Dutch text (2 and up: "6 uur", "25 °C", "21 dagen")
//    is in every translation. A number dropped in translation is a fact
//    dropped. Arabic and Hebrew may say 2 as a dual and 7 as a word; the
//    VAT example names each country's own rates.
// 2. A translation does not lose a part of the text: when the Dutch and
//    the English have N sentences, a translation with two or more fewer
//    is a text that was updated in Dutch and English only (as the timer
//    help in 11 languages, the off-grid voltage tip in 21).
// 3. The help list has the same questions with the same number of answers
//    in every language, and the numbers of each Dutch answer (21 days of
//    trial, 14 days money back, 07:00–22:00 for the dryer, ...) are in the
//    same answer in every language.
//
//   cd app && flutter test test/extra_v3o_talen_gelijk_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';

Map<String, Map<String, dynamic>> _arbs() {
  final out = <String, Map<String, dynamic>>{};
  for (final f in Directory('l10n_arb').listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    if (!name.startsWith('app_') || !name.endsWith('.arb')) continue;
    out[name.substring(4, name.length - 4)] =
        jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  }
  return out;
}

/// The plain text of an ICU message: placeholders and plural forms out.
String _plain(String s) {
  var t = s;
  // Innermost braces first, until none are left.
  final inner = RegExp(r'\{[^{}]*\}');
  while (inner.hasMatch(t)) {
    t = t.replaceAll(inner, ' ');
  }
  return t;
}

/// Western digits for Arabic-Indic and full-width ones.
String _digits(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x660 && r <= 0x669) {
      b.writeCharCode(0x30 + r - 0x660);
    } else if (r >= 0x6F0 && r <= 0x6F9) {
      b.writeCharCode(0x30 + r - 0x6F0);
    } else if (r >= 0xFF10 && r <= 0xFF19) {
      b.writeCharCode(0x30 + r - 0xFF10);
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

/// The numbers of 2 and up in [s], thousands groups joined ("1 000",
/// "1.000" and "1,000" are 1000).
Set<String> _numbers(String s) {
  final t = _digits(_plain(s)).replaceAllMapped(
      RegExp(r'(\d)[ \u00A0\u202F.,’](?=\d{3}\b)'), (m) => m[1]!);
  return {
    for (final m in RegExp(r'\d+').allMatches(t))
      if (int.parse(m[0]!) >= 2) m[0]!
  };
}

/// The number of sentences in [s] for language [lang]: a full stop,
/// question or exclamation mark before a space or the end (Greek writes
/// its question mark as ";"), or a Japanese 。？！.
int _sentences(String s, String lang) {
  var t = _plain(s);
  // Abbreviations and numbers with a full stop in them do not end one.
  t = t.replaceAll(RegExp(r'(\d)\.(\d)'), r'$1$2');
  // Greek "π.χ." (for example).
  t = t.replaceAll('π.χ.', 'πχ');
  t = t.replaceAll(RegExp(r'\b(\w{1,3})\.(?=\s*\w{1,3}\.)'), r'$1');
  t = t.replaceAll(
      RegExp(r'\b(bijv|z\.\s?B|bzw|ca|e\.g|i\.e|vs|etc|nr|Nr|np|tj|tzn|'
          r'p\.\s?ex|esim|pvz|t\.\s?ex|f\.\s?eks|m\.\s?fl|bl\.\s?a|vb|'
          r'ggf|usw|d\.\s?h|u\.\s?a|evt|kb|stb|örn|yak|ok)\.',
          caseSensitive: false),
      r'$1');
  final end = lang == 'el'
      ? RegExp(r'[.!?;\u037E]+(?=\s|$)')
      : RegExp(r'[.!?؟]+(?=\s|$)|[。？！]');
  return t
      .split(end)
      .where((p) => p.trim().length > 1)
      .length;
}

/// Reviewed differences: key → languages (or "*") where the number may
/// be missing.
const _numbersMayDiffer = <String, Set<String>>{
  // Each country's own VAT rates as the example.
  'btwFout': {'*'},
  // A dual or a number word.
  'koelkastTitel': {'ar'},
  'balkonUitleg': {'ar'},
  'backupUitleg': {'ar', 'fi'},
  'pauze2Weken': {'ar', 'he'},
  'tweeAutos': {'ar', 'he'},
  'auto3Fasen': {'en', 'ja'},
  // "Half to a third of the electricity" for "2 to 3 times cheaper".
  'tipWas30': {'en', 'ja'},
  // Japan: contract amperes at 100 V as the example (40 A, 60 A).
  'eigenGrensUitleg': {'ja'},
  // Japanese names the dishwasher and dryer heating, not the 2000 W.
  'infoBatterij': {'ja'},
};

/// Reviewed differences: key → languages that may have two or more
/// sentences fewer (joined with a colon or a semicolon, same content).
const _sentencesMayDiffer = <String, Set<String>>{
  // Privacy texts are reviewed on their own (not this test).
  'privacyTekst': {'*'},
  // "Dit is een schatting. De app ... niet" as one sentence with a colon.
  'accuNetLaden': {
    'cs', 'de', 'el', 'es', 'it', 'lt', 'pl', 'pt', 'pt_BR', 'ro', 'sv'
  },
  // A question and its answer as one sentence ("If ..., then ...").
  'instellingenOnleesbaarTekst': {'ar'},
  'zonweekLeegUitleg': {'it'},
  'timerAndersUitleg': {'ja'},
};

void main() {
  final arbs = _arbs();
  final nl = arbs['nl']!;
  final en = arbs['en']!;
  final keys = [
    for (final e in nl.entries)
      if (!e.key.startsWith('@') && e.value is String && e.value != '') e.key
  ];

  test('all 23 language files are there', () {
    expect(arbs.length, AppLanguage.values.length);
    expect(keys.length, greaterThan(1500));
  });

  test('every number in the Dutch text is in every translation', () {
    final problems = <String>[];
    for (final k in keys) {
      final want = _numbers(nl[k] as String);
      if (want.isEmpty) continue;
      for (final MapEntry(key: lang, value: arb) in arbs.entries) {
        final allowed = _numbersMayDiffer[k];
        if (allowed != null &&
            (allowed.contains('*') || allowed.contains(lang))) {
          continue;
        }
        final v = arb[k];
        if (v is! String || v.isEmpty) continue;
        final missing = want.difference(_numbers(v));
        if (missing.isNotEmpty) {
          problems.add('$k [$lang] misses ${missing.join(', ')}: $v');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('every value slot of the Dutch text is in every translation', () {
    // tool/l10n_arb.py --check refuses a slot the template does not
    // declare; a slot left out (a time, a name) passes it.
    final problems = <String>[];
    for (final k in keys) {
      final meta = nl['@$k'];
      final declared = meta is Map && meta['placeholders'] is Map
          ? (meta['placeholders'] as Map).keys.cast<String>().toSet()
          : <String>{};
      if (declared.isEmpty) continue;
      Set<String> slots(String v) => {
            for (final m in RegExp(r'\{(\w+)(?=[,}])').allMatches(v))
              if (declared.contains(m[1])) m[1]!
          };
      final want = slots(nl[k] as String);
      for (final MapEntry(key: lang, value: arb) in arbs.entries) {
        final v = arb[k];
        if (v is! String || v.isEmpty) continue;
        final missing = want.difference(slots(v));
        if (missing.isNotEmpty) {
          problems.add('$k [$lang] misses {${missing.join('}, {')}}: $v');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('no translation lost a part of its text', () {
    final problems = <String>[];
    for (final k in keys) {
      final n = _sentences(nl[k] as String, 'nl');
      if (n < 3) continue;
      final e = en[k];
      if (e is! String || _sentences(e, 'en') < n) continue;
      for (final MapEntry(key: lang, value: arb) in arbs.entries) {
        final allowed = _sentencesMayDiffer[k];
        if (allowed != null &&
            (allowed.contains('*') || allowed.contains(lang))) {
          continue;
        }
        final v = arb[k];
        if (v is! String || v.isEmpty) continue;
        final m = _sentences(v, lang);
        if (m <= n - 2) {
          problems.add('$k [$lang] $m sentences, nl $n: $v');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('the texts fixed in this round say the whole thing', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      // The timer check at the machine: 1 hour as the example, as a
      // question, and the end-time timer is not "the programme is
      // included" any more (review 173 reached all languages).
      expect(_sentences(s.timerHerkenStartOver, l.name), 3, reason: '$l');
      expect(_sentences(s.timerHerkenKlaarOver, l.name), 2, reason: '$l');
      // Off-grid: measure early in the morning, under load it looks
      // emptier (5 sentences in Dutch).
      expect(_sentences(s.ogVoltUitleg, l.name),
          greaterThanOrEqualTo(5), reason: '$l');
      // Says when to switch the old scheme on.
      expect(_sentences(s.oudeRegelingUitleg, l.name), 2, reason: '$l');
    }
  });

  test('the help list has the same questions and answers in every language',
      () {
    final base = faqByLanguage[AppLanguage.nl]!;
    // Group AL (round 7): found by its question, not by a number that a
    // new question before it shifts.
    final meter = base.indexWhere((q) => q.$1 == 'Zo lees je je meter');
    expect(meter, greaterThanOrEqualTo(0));
    final problems = <String>[];
    for (final MapEntry(key: lang, value: faq) in faqByLanguage.entries) {
      if (faq.length != base.length) {
        problems.add('$lang: ${faq.length} questions, nl ${base.length}');
        continue;
      }
      for (var i = 0; i < faq.length; i++) {
        final a = faq[i].$2.length, b = base[i].$2.length;
        // Reading the meter names each country's own codes: Germany's
        // two (1.8.0, 2.8.0) in German, the Dutch and Belgian ones in the
        // others.
        if (a != b && !(lang == AppLanguage.de && i == meter)) {
          problems.add('$lang: "${base[i].$1}" has $a answers, nl $b');
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });

  test('every number in a Dutch help answer is in the same answer in every '
      'language', () {
    final base = faqByLanguage[AppLanguage.nl]!;
    // "Zo lees je je meter": each language names its own countries' codes.
    final meter = base.indexWhere((q) => q.$1 == 'Zo lees je je meter');
    expect(meter, greaterThanOrEqualTo(0));
    final problems = <String>[];
    for (final MapEntry(key: lang, value: faq) in faqByLanguage.entries) {
      for (var i = 0; i < base.length && i < faq.length; i++) {
        if (i == meter || faq[i].$2.length != base[i].$2.length) continue;
        for (var j = 0; j < base[i].$2.length; j++) {
          final want = _numbers(base[i].$2[j]);
          final got = _numbers(faq[i].$2[j]);
          // Arabic: "2 for a balcony kit" as a dual (لوحان).
          if (lang == AppLanguage.ar) want.remove('2');
          final missing = want.difference(got);
          if (missing.isNotEmpty) {
            problems.add('$lang "${base[i].$1}" answer ${j + 1} misses '
                '${missing.join(', ')}: ${faq[i].$2[j]}');
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
