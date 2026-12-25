// Store texts in step with the app (25 December 2026): what a listing
// quotes from the app is what the app says, in every language.
//
//   cd app && flutter test test/store_teksten_in_de_pas_test.dart
@Skip('needs internal notes that are not in the open export')
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/l10n/strings.dart';

String _plain(String s) => s
    .replaceAll('\u00A0', ' ')
    .replaceAll('\u202F', ' ')
    .replaceAll('\u200E', '')
    .replaceAll('\u200F', '')
    .replaceAll('\u2066', '')
    .replaceAll('\u2067', '')
    .replaceAll('\u2068', '')
    .replaceAll('\u2069', '')
    .replaceAll('’', "'");

String _code(AppLanguage l) => l == AppLanguage.ptBR ? 'pt-BR' : l.name;

/// The listing text of [l] in both stores: (file, description).
List<(String, String)> _texts(AppLanguage l) {
  final out = <(String, String)>[];
  final code = _code(l);
  final own = File('../docs/store-teksten/$code.md');
  final appCodes = l == AppLanguage.en ? ['en-GB', 'en-US'] : [code];
  if (own.existsSync()) {
    out.add((own.path, own.readAsStringSync()));
  } else {
    // The five first languages share a file, one part per heading.
    final all = File('../docs/store-teksten.md').readAsStringSync();
    final heads = {
      AppLanguage.nl: ['(nl-NL)'],
      AppLanguage.de: ['(de-DE)'],
      AppLanguage.en: ['(en-GB)', '(en-US)'],
      AppLanguage.da: ['(da-DK)'],
      AppLanguage.fr: ['(fr-FR)'],
    }[l]!;
    for (final part in all.split('\n## ')) {
      if (heads.any(part.split('\n').first.contains)) {
        out.add(('store-teksten.md ${part.split('\n').first}', part));
      }
    }
  }
  for (final c in appCodes) {
    final f = File('../docs/app-store-teksten/$c.md');
    out.add((f.path, f.readAsStringSync()));
  }
  return [
    for (final (file, text) in out)
      (
        file,
        _plain(RegExp(r'<!-- (?:LONG|DESC) START -->(.*?)<!-- (?:LONG|DESC) END -->',
                dotAll: true)
            .firstMatch(text)!
            .group(1)!)
      ),
  ];
}

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('linking a meter is in every listing, with the line and the menu '
      'as the app shows them', () {
    expect(kDeviceLinkForAll, isTrue,
        reason: 'without linking the listings must not promise it');
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final point = ['en', 'ar', 'he', 'ja'].contains(l.name);
      final line = _plain(S.liveOverKort(point ? '2.1' : '2,1'))
          .replaceFirst(RegExp(r'[.。]$'), '');
      for (final (file, text) in _texts(l)) {
        final part = text.split('\n').firstWhere((p) => p.startsWith('📈'),
            orElse: () => fail('$file: no 📈'));
        expect(part, contains(line), reason: file);
        expect(part, contains(_plain(S.meerKnop)), reason: file);
      }
    }
  });

  test('the morning message as the app sends it, in every language', () {
    final off = <String>[];
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final act = smallAfterColon(S.zetTimerOp(S.uren(const Duration(hours: 6))));
      final title = S
          .ochtendRegel(S.applianceName('wasmachine'), act, '')
          .replaceFirst(RegExp(r'\.$'), '');
      final message = _plain(S.zinnen('$title${l == AppLanguage.ja ? '' : '.'}',
          S.zinnen(S.klaarRondZin('15:00'), S.redenZon('11:00–15:30'))));
      for (final (file, text) in _texts(l)) {
        // The American text has 12-hour times.
        if (file.contains('en-US')) continue;
        if (!text.contains(message)) off.add('$file: $message');
      }
    }
    expect(off, isEmpty, reason: off.join('\n'));
  });

  test('a phone in the home joins with an invitation: no listing says '
      '"with a code"', () {
    expect(kSafePairForAll, isTrue);
    for (final l in AppLanguage.values) {
      for (final (file, text) in _texts(l)) {
        final part = text.split('\n').firstWhere((p) => p.startsWith('👥'));
        expect(
            part,
            isNot(contains(RegExp(
                r'\b(code|Code|kode|kod|kodem|kódem|kóddal|cod|código|codice|koodiga|koodilla|kodla)\b'
                r'|κωδικό|برمز|קוד|コード'))),
            reason: file);
      }
    }
  });

  test('every listing says the source code is public, and none says a '
      'purchase is for one phone', () {
    for (final l in AppLanguage.values) {
      for (final (file, text) in _texts(l)) {
        expect(text, contains('GitHub'), reason: file);
        final gift = text.split('\n').firstWhere((p) => p.startsWith('🎁'));
        expect(gift, contains(RegExp('Google|Apple')), reason: file);
        expect(gift.contains('Google'), !file.contains('app-store'),
            reason: file);
      }
    }
  });
}
