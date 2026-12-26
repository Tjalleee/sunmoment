// 300 verbeteringen, ronde 6, groep AH (vertaalkwaliteit, 23 Dec 2026):
// typography and fixed words per language, measured over every text of
// all 23 languages (the ARB export in app/l10n_arb and the Dart sources in
// lib/l10n), so a text no screen test opens is covered too.
//
// 1. A percentage is written as the language's own [Strings.percent]
//    writes it: "60%" in Dutch, Italian, Polish …, "60 %" (no-break
//    space) in German, Spanish, Danish, Portuguese … (woordenlijst.md,
//    "Getallen"). A text with the other form is a text typed by hand.
// 2. Quotation marks: each language its own pair, never a straight ' used
//    as quotation marks ('Onbeperkt' was in seven languages).
// 3. French guillemets with a no-break space inside.
// 4. Greek writes the elision apostrophe as ’ ("Βάλ’ το").
// 5. One word per concept within a language (English "electricity
//    price", never "power price" or "yield"; Norwegian "vekselretter";
//    Spanish "batería doméstica" …).
// 6. "Until and including": the away and pause texts name the last day as
//    included in every language that has a word for it, as Dutch "t/m"
//    does; in Polish, Czech, Portuguese … a bare "do 5 mar" / "até 5 mar."
//    leaves open whether the 5th is still quiet.
// 7. A date at the end of a sentence keeps one full stop: "Laatste
//    back-up: 5 mrt.. Nagekeken" was in 13 languages ([Strings.datumEind]).
//
//   cd app && flutter test test/extra_v6ah_typografie_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';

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

/// Every plain text of [arb], by key (the dart-only ones have none).
Map<String, String> _texts(Map<String, dynamic> arb) => {
      for (final e in arb.entries)
        if (!e.key.startsWith('@') && e.value is String && e.value != '')
          e.key: e.value as String
    };

/// The ARB code of [l] ("pt_BR"), the Dart file's suffix ("pt_br").
String _code(AppLanguage l) => switch (l) {
      AppLanguage.ptBR => 'pt_BR',
      _ => l.name,
    };

/// The lines of lib/l10n/strings_xx.dart that hold text: not a comment.
List<String> _dartLines(AppLanguage l) {
  final f = File('lib/l10n/strings_${_code(l).toLowerCase()}.dart');
  return [
    for (final line in f.readAsLinesSync())
      if (!line.trimLeft().startsWith('//') &&
          (line.contains('"') || line.contains("'")))
        line
  ];
}

void main() {
  final arbs = _arbs();

  test('a percentage is written the way the language\'s percent() does', () {
    // A digit right before "%" (not the 0 of an escaped \u00A0), and a digit
    // with an escaped or real no-break space before "%".
    final bare = RegExp(r'(?<!\\u00[aA])(?<!\\u20[0-9a-fA-F])\d%');
    final spaced = RegExp(r'\d(\\u00[aA]0|\u00A0)%');
    final bad = <String>[];
    for (final l in AppLanguage.values) {
      if (l == AppLanguage.tr) continue; // "%94": checked in i18n tests
      final nbsp = Strings.of(l).percent(5).contains('\u00A0');
      for (final line in _dartLines(l)) {
        final wrong = nbsp ? bare.hasMatch(line) : spaced.hasMatch(line);
        if (wrong) bad.add('${l.name}: ${line.trim()}');
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('no straight apostrophes used as quotation marks', () {
    final quoted = RegExp(r"(^|[\s(:])'[^'\n]{2,60}'(?=[\s.,:;)!?]|$)");
    final bad = <String>[];
    for (final e in arbs.entries) {
      for (final t in _texts(e.value).entries) {
        if (quoted.hasMatch(t.value)) bad.add('${e.key} ${t.key}: ${t.value}');
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('each language keeps to its own pair of quotation marks', () {
    const pairs = {
      'nl': '„”', 'de': '„“', 'cs': '„“', 'lt': '„“', 'et': '„“',
      'pl': '„”', 'ro': '„”', 'hu': '„”', 'he': '„”',
      'fr': '«»', 'es': '«»', 'it': '«»', 'pt': '«»', 'el': '«»',
      'nb': '«»', 'ar': '«»', 'da': '»«',
      'en': '“”', 'tr': '“”', 'pt_BR': '“”', 'sv': '””', 'fi': '””',
      'ja': '「」',
    };
    const all = '„”“«»「」';
    final bad = <String>[];
    for (final e in arbs.entries) {
      final own = pairs[e.key]!;
      for (final t in _texts(e.value).entries) {
        final foreign = t.value.runes
            .map(String.fromCharCode)
            .where((c) => all.contains(c) && !own.contains(c));
        if (foreign.isNotEmpty) bad.add('${e.key} ${t.key}: ${t.value}');
        if (t.value.contains('"')) bad.add('${e.key} ${t.key}: straight "');
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('French guillemets hold a no-break space', () {
    final bad = <String>[];
    for (final t in _texts(arbs['fr']!).entries) {
      if (RegExp('« |«[^\u00A0\u202F]| »|[^\u00A0\u202F]»').hasMatch(t.value)) {
        bad.add('${t.key}: ${t.value}');
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('Greek writes the elision apostrophe as ’', () {
    final bad = [
      for (final t in _texts(arbs['el']!).entries)
        if (RegExp("[\u0370-\u03FF\u1F00-\u1FFF]'").hasMatch(t.value))
          '${t.key}: ${t.value}'
    ];
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('one word per concept within a language', () {
    // language -> the variant that is no longer used -> the word it uses.
    final banned = <AppLanguage, Map<RegExp, String>>{
      AppLanguage.en: {
        RegExp(r'\bpower prices?\b'): 'electricity price',
        RegExp(r'\byield\b'): 'how much your panels made',
        RegExp(r'\bwallbox', caseSensitive: false): 'EV charger',
        // British English, as "programme" in 30 other texts.
        RegExp(r'\bprogram\b'): 'programme',
      },
      AppLanguage.nb: {RegExp(r'\bomformer'): 'vekselretter'},
      AppLanguage.es: {
        RegExp(r'\bbatería de casa\b'): 'batería doméstica',
        RegExp(r'\bpanel de balcón|\bpanel pequeño'): 'placa',
      },
      AppLanguage.it: {
        RegExp(r'\bbatteri[ae] di casa\b'): 'batteria domestica',
        RegExp(r'\bcolonnina di ricarica'): 'wallbox',
      },
      AppLanguage.cs: {RegExp(r'\bwallbox', caseSensitive: false): 'nabíječka'},
      AppLanguage.sv: {RegExp(r'\belnäts(bolag|företag)'): 'nätbolag'},
      // Android's own menu names ("Infos sur l’appli →") stay as they are.
      AppLanguage.fr: {
        RegExp(r'[Ll]’appli(cation)?\b(?! →)'): 'l’app',
        // woordenlijst.md: "heures creuses", never "heures bon marché".
        RegExp(r'heures bon marché'): 'heures creuses',
      },
      AppLanguage.pt: {RegExp(r'\b[Aa] aplicação\b'): 'a app'},
      AppLanguage.ptBR: {RegExp(r'\baplicativo\b'): 'o app'},
    };
    final bad = <String>[];
    for (final e in banned.entries) {
      for (final line in _dartLines(e.key)) {
        for (final p in e.value.entries) {
          if (p.key.hasMatch(line)) {
            bad.add('${e.key.name}: "${p.value}", not: ${line.trim()}');
          }
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('away and pause texts include the last day in so many words', () {
    // French, Italian, Finnish, Hungarian and Japanese "jusqu’au", "fino
    // al", "asti", "-ig", "まで" are read as including the day.
    final marker = <AppLanguage, RegExp>{
      AppLanguage.nl: RegExp('t/\u2060?m'),
      AppLanguage.en: RegExp('inclusive|including'),
      AppLanguage.de: RegExp('einschließlich'),
      AppLanguage.da: RegExp('til og med'),
      AppLanguage.nb: RegExp('til og med|t\\.o\\.m\\.'),
      AppLanguage.sv: RegExp('till och med|t\\.o\\.m\\.'),
      AppLanguage.pl: RegExp('włącznie'),
      AppLanguage.lt: RegExp('imtinai'),
      AppLanguage.el: RegExp('έως και'),
      AppLanguage.cs: RegExp('včetně'),
      AppLanguage.es: RegExp('incluid'),
      AppLanguage.pt: RegExp('inclusive'),
      AppLanguage.ptBR: RegExp('inclusive'),
      AppLanguage.ro: RegExp('inclusiv'),
      AppLanguage.he: RegExp('כולל'),
      AppLanguage.et: RegExp(r'k\.a|kaasa arvatud'),
      AppLanguage.ar: RegExp('ضمنًا'),
      AppLanguage.tr: RegExp('dahil'),
    };
    final bad = <String>[];
    for (final e in marker.entries) {
      final s = Strings.of(e.key);
      final d = s.datumKort(DateTime(2027, 3, 5));
      final texts = {
        'wegKort': s.wegKort(d),
        'wegVanTot': s.wegVanTot(s.datumKort(DateTime(2027, 3, 1)), d),
        'wegVandaag': s.wegVandaag(d, offGrid: false),
        'pauzeTot': s.pauzeTot(d),
        'pauzeKort': s.pauzeKort(d),
        'pauzeVandaag': s.pauzeVandaag(d),
        'pauzeCheck': s.pauzeCheck(d),
      };
      for (final t in texts.entries) {
        if (!e.value.hasMatch(t.value)) {
          bad.add('${e.key.name} ${t.key}: ${t.value}');
        }
        // One full stop, never "5. 3.." (wegVandaag: awayText in
        // today.dart takes the second one out).
        if (t.key != 'wegVandaag' && t.value.contains('..')) {
          bad.add('${e.key.name} ${t.key}: ..');
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('Japanese: no space after 。, and one way to write a unit', () {
    final bad = <String>[];
    for (final t in _texts(arbs['ja']!).entries) {
      if (t.value.contains('。 ')) bad.add('${t.key}: space after 。');
      // "12 V × 200 Ah = 2.4kWh" wrote the units two ways in one sentence.
      final spaced = RegExp(r'\d[\u00A0 ](kWh|kW|Ah|A|V)\b').hasMatch(t.value);
      final glued = RegExp(r'\d(kWh|kW|Ah|A|V)\b').hasMatch(t.value);
      if (spaced && glued) bad.add('${t.key}: ${t.value}');
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('a short date in the middle of a backup text gets one full stop', () {
    final bad = <String>[];
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (var m = 1; m <= 12; m++) {
        final d = s.datumKort(DateTime(2027, m, 5));
        for (final t in [s.backupNagekeken(d), s.backupSleutelsDatum(d)]) {
          if (t.contains('..') || t.contains('.。')) bad.add('${l.name}: $t');
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('every other text around a date gets one full stop too', () {
    final bad = <String>[];
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (var m = 1; m <= 12; m++) {
        final day = DateTime(2027, m, 5);
        final short = s.datumKort(day), full = s.datumMetJaar(day);
        for (final t in [
          s.klokVerzetOp(short),
          s.recordSinds(short),
          s.netUrenVanafDag(short),
          s.contractLiepKop(full),
          s.contractEindeKop(full),
          s.regelUiterlijkVanaf(full),
          s.regelVanaf(full),
          s.regelTotEnMet(full),
          s.regelNagekeken(full),
          s.schattingBijgewerkt(full),
        ]) {
          if (t.contains('..') || t.contains('.。')) bad.add('${l.name}: $t');
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('Turkish puts no fixed suffix on a value it does not know', () {
    // "$at'te": right for 13:00 ("on üç'te"), wrong for 11:00 ("on bir'de").
    final suffix = RegExp(r"\$\{?[A-Za-z_.()]+\}?['’][a-zçğıöşü]");
    final bad = [
      for (final line in _dartLines(AppLanguage.tr))
        if (suffix.hasMatch(line)) line.trim()
    ];
    expect(bad, isEmpty, reason: bad.join('\n'));
    expect(Strings.of(AppLanguage.tr).voorbeeldRegel('Çamaşır makinesi', '11:00'),
        'Çamaşır makinesi: 11:00 saatinde açın');
  });

  test('Mexican Spanish writes a percentage as CLDR es-MX does', () {
    expect(Strings.of(AppLanguage.es, mexican: true).percent(94), '94%');
    expect(Strings.of(AppLanguage.es).percent(94), '94\u00A0%');
  });

  test('Arabic and Hebrew keep a number with a Latin unit left to right', () {
    final bad = <String>[];
    for (final lang in ['ar', 'he']) {
      for (final t in _texts(arbs[lang]!).entries) {
        // Each "17 kW" or "3 × 25 A" inside an isolate (U+2066 … U+2069).
        var depth = 0;
        final v = t.value;
        for (var i = 0; i < v.length; i++) {
          final c = v[i];
          if (c == '\u2066') depth++;
          if (c == '\u2069') depth--;
          if (depth > 0) continue;
          final m = RegExp(r'^\d+(?:[.,]\d+)?[\u00A0 ]?(?:kWh|kWp|kW|Wp|W|V|Ah|A)\b')
              .firstMatch(v.substring(i));
          if (m != null && (i == 0 || !RegExp(r'\d').hasMatch(v[i - 1]))) {
            bad.add('$lang ${t.key}: ${m[0]}');
          }
        }
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });
}
