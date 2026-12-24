// KOPPEL-WERELD: lib/devices/lan_hash.dart against published vectors and
// the `cryptography` package (allowed in tests).
import 'dart:convert';
import 'dart:math';

import 'package:cryptography/cryptography.dart' as dc;
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/lan_hash.dart';

String _hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

void main() {
  test('SHA-1: FIPS 180-4 vectors and the RFC 6455 handshake example', () {
    expect(_hex(lanSha1(utf8.encode('abc'))),
        'a9993e364706816aba3e25717850c26c9cd0d89d');
    expect(_hex(lanSha1(const [])),
        'da39a3ee5e6b4b0d3255bfef95601890afd80709');
    expect(
        _hex(lanSha1(utf8.encode(
            'abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'))),
        '84983e441c3bd26ebaae4aa1f95129e5e54670f1');
    // RFC 6455 §1.3.
    expect(
        base64.encode(lanSha1(utf8.encode(
            'dGhlIHNhbXBsZSBub25jZQ==258EAFA5-E914-47DA-95CA-C5AB0DC85B11'))),
        's3pPLMBiTxaQ9kYGzzhZRbK+xOo=');
  });

  test('SHA-256: FIPS 180-4 vectors', () {
    expect(_hex(lanSha256(utf8.encode('abc'))),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad');
    expect(_hex(lanSha256(const [])),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855');
  });

  test('HMAC-SHA-256: RFC 4231 case 2', () {
    expect(
        _hex(lanHmacSha256(
            utf8.encode('Jefe'), utf8.encode('what do ya want for nothing?'))),
        '5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843');
  });

  test('PBKDF2-HMAC-SHA-256: RFC 7914 §11 (first 32 bytes)', () {
    expect(
        _hex(lanPbkdf2Sha256(utf8.encode('passwd'), utf8.encode('salt'), 1)),
        '55ac046e56e3089fec1691c22544b605f94185216dde0465e68b9d57c20dacbc');
  });

  test('PBKDF2 with the midstate: RFC 7914 §11 with 80 000 rounds, and '
      'the 600 000 rounds of the key backup', () {
    expect(
        _hex(lanPbkdf2Sha256(
            utf8.encode('Password'), utf8.encode('NaCl'), 80000)),
        '4ddcd8f60b98be21830cee5ef22701f9641a4418d04c0414aeff08876b34ab56');
    expect(
        _hex(lanPbkdf2Sha256(
            utf8.encode('password'), utf8.encode('salt'), 4096)),
        'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a');
    expect(
        _hex(lanPbkdf2Sha256(utf8.encode('wachtwoordzin-\u00e9'),
            List.generate(16, (i) => i), 600000)),
        '6733c95055585e5aaa44f228b1cd6b878930fc28655b89ec17f0baeb62a7aaa1');
  });

  test('PBKDF2 with the midstate: the same bytes as the plain way, every '
      'key length', () {
    final rnd = Random(11);
    for (final n in [0, 1, 31, 32, 63, 64, 65, 100, 200]) {
      final key = [for (var i = 0; i < n; i++) rnd.nextInt(256)];
      final salt = [for (var i = 0; i < 1 + n % 40; i++) rnd.nextInt(256)];
      for (final iter in [1, 2, 3, 50]) {
        expect(lanPbkdf2Sha256(key, salt, iter),
            lanPbkdf2Sha256Plain(key, salt, iter),
            reason: '$n/$iter');
      }
    }
  });

  test('the same bytes as the cryptography package, every length', () async {
    final rnd = Random(7);
    for (var n = 0; n < 200; n += 7) {
      final data = [for (var i = 0; i < n; i++) rnd.nextInt(256)];
      expect(lanSha1(data), (await dc.Sha1().hash(data)).bytes);
      expect(lanSha256(data), (await dc.Sha256().hash(data)).bytes);
    }
    final key = [for (var i = 0; i < 100; i++) rnd.nextInt(256)];
    final salt = [for (var i = 0; i < 16; i++) rnd.nextInt(256)];
    final want = await (await dc.Pbkdf2(
      macAlgorithm: dc.Hmac.sha256(),
      iterations: 1000,
      bits: 256,
    ).deriveKey(secretKey: dc.SecretKey(key), nonce: salt))
        .extractBytes();
    expect(lanPbkdf2Sha256(key, salt, 1000), want);
  });
}
