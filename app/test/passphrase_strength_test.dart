// The suggested passphrase and the strength estimate of
// data/passphrase_strength.dart (security review 23 December 2026, §2).
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/eff_large_wordlist.dart';
import 'package:sunmoment/data/passphrase_strength.dart';

void main() {
  test('the EFF Large Wordlist as published: 7,776 different words', () {
    expect(effLargeWordlist, hasLength(7776));
    expect(effLargeWordlist.toSet(), hasLength(7776));
    expect(effLargeWordlist.first, 'abacus');
    expect(effLargeWordlist.last, 'zoom');
    expect(effLargeWordlist.every((w) => RegExp(r'^[a-z-]{3,9}$').hasMatch(w)),
        isTrue);
    expect(backupPassphraseWordlist.length, inInclusiveRange(7760, 7772));
    expect(backupPassphraseWordlist, isNot(contains('password')));
    expect(backupPassphraseWordlist.any((w) => w.contains('-')), isFalse);
  });

  test('a suggestion: five different words of the list, about 64 bits',
      () async {
    final rnd = Random(7);
    Future<Uint8List> bytes(int n) async =>
        Uint8List.fromList(List.generate(n, (_) => rnd.nextInt(256)));
    final seen = <String>{};
    for (var i = 0; i < 300; i++) {
      final p = await suggestBackupPassphrase(random: bytes);
      final words = p.split('-');
      expect(words, hasLength(backupPassphraseWords));
      expect(words.toSet(), hasLength(backupPassphraseWords));
      expect(words.every(backupPassphraseWordlist.contains), isTrue);
      expect(passphraseBits(p), greaterThanOrEqualTo(backupPassphraseMinBits),
          reason: p);
      seen.add(p);
    }
    expect(seen, hasLength(300));
    expect(5 * log(backupPassphraseWordlist.length) / ln2, closeTo(64.6, 0.1));
  });

  test('no bias: values above the largest multiple of the list are drawn '
      'again', () async {
    // First 0xFFFF (above the limit: skipped), then word 0, 1, 2, 3, 4.
    final queue = <int>[0xff, 0xff, 0, 0, 0, 1, 0, 2, 0, 3, 0, 4];
    Future<Uint8List> bytes(int n) async {
      final out = <int>[];
      while (out.length < n) {
        out.add(queue.isEmpty ? 0 : queue.removeAt(0));
      }
      return Uint8List.fromList(out);
    }

    final p = await suggestBackupPassphrase(random: bytes);
    expect(p, backupPassphraseWordlist.take(5).join('-'));
  });

  test('the five weakest words the model sees still make 50 bits', () {
    final bits = [
      for (final w in backupPassphraseWordlist) (w, passphraseBits(w))
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    final weakest = bits.take(5).map((e) => e.$1).join('-');
    expect(passphraseBits(weakest),
        greaterThanOrEqualTo(backupPassphraseMinBits),
        reason: weakest);
  });

  group('the estimate', () {
    void weak(String p) => expect(passphraseBits(p),
        lessThan(backupPassphraseMinBits),
        reason: '"$p": ${passphraseBits(p).toStringAsFixed(1)} bits');
    void strong(String p) => expect(passphraseBits(p),
        greaterThanOrEqualTo(backupPassphraseMinBits),
        reason: '"$p": ${passphraseBits(p).toStringAsFixed(1)} bits');

    test('the obvious ones are weak', () {
      for (final p in [
        'Zonnepaneel1!',
        'zonnige-dinsdag-42',
        'Wachtwoord2026!',
        'P@ssw0rd123456',
        'qwertyuiop123',
        'aaaaaaaaaaaaaaaa',
        'abcdefghijklmnop',
        '1234567890',
        'Welkom01Welkom01',
        'ZonZonZonZonZon!',
        'Marieke1985',
        'correct horse',
      ]) {
        weak(p);
      }
    });

    test('long, varied ones are strong', () {
      for (final p in [
        'correct horse battery staple',
        'zonnige-dinsdag-42-wolkje-boven-Gouda',
        'Mijn kat Pluis eet graag zure appels',
        'k8#Vq2!xL9@pZ4&w',
        'xqzvkjwpfhtgmrnbdlcsyuoae',
      ]) {
        strong(p);
      }
    });

    test('characters, not UTF-16 units; ends do not count', () {
      expect(passphraseBits('  abc  '), passphraseBits('abc'));
      expect(passphraseBits('🌞'), closeTo(log(100) / ln2, 1e-9));
      expect(passphraseBits(''), 0);
    });

    test('a long pasted text is quick and counts as strong', () {
      final long = List.filled(400, 'zon maan ster ').join();
      final sw = Stopwatch()..start();
      final b = passphraseBits('Xy7!$long');
      expect(sw.elapsedMilliseconds, lessThan(2000));
      expect(b, greaterThanOrEqualTo(backupPassphraseMinBits));
    });
  });
}
