// Android 7.0 and 7.1 do not know the root ISRG Root X1 (Let's Encrypt), so
// the app brings it along for those two versions only
// (android/app/src/*/res/xml/network_security_config.xml). This test holds
// the certificate file and the four configuration files to that.
//
//   cd app && flutter test test/android_root_certificate_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';

const _src = 'android/app/src';
const _pem = '$_src/main/res/raw/isrg_root_x1.pem';

/// SHA-256 of the certificate (DER) that Let's Encrypt offers as "ISRG Root
/// X1, self-signed" on https://letsencrypt.org/certificates/ (the files
/// /certs/isrgrootx1.pem and /certs/isrgrootx1.der, read 24 December 2026).
/// The same certificate is in the root list of a current Linux system.
const _sha256 =
    '96bcec06264976f37460779acf28c5a7cfe8a3c0aae11a8ffcee05c0bddf08c6';

/// The certificate's own dates (its "Validity" field).
final _notBefore = DateTime.utc(2015, 6, 4, 11, 4, 38);
final _notAfter = DateTime.utc(2035, 6, 4, 11, 4, 38);

/// One DER element: its tag, and where its content starts and ends.
class _Der {
  final int tag, start, end;
  const _Der(this.tag, this.start, this.end);
}

_Der _element(Uint8List b, int at) {
  final tag = b[at];
  var len = b[at + 1];
  var p = at + 2;
  if (len & 0x80 != 0) {
    final n = len & 0x7f;
    len = 0;
    for (var i = 0; i < n; i++) {
      len = (len << 8) | b[p++];
    }
  }
  return _Der(tag, p, p + len);
}

List<_Der> _children(Uint8List b, _Der parent) {
  final out = <_Der>[];
  var at = parent.start;
  while (at < parent.end) {
    final e = _element(b, at);
    out.add(e);
    at = e.end;
  }
  expect(at, parent.end, reason: 'the elements fill their parent exactly');
  return out;
}

/// UTCTime (YYMMDDHHMMSSZ) or GeneralizedTime (YYYYMMDDHHMMSSZ).
DateTime _time(Uint8List b, _Der e) {
  final s = ascii.decode(b.sublist(e.start, e.end));
  expect(s, endsWith('Z'));
  int n(int from, int to) => int.parse(s.substring(from, to));
  if (e.tag == 0x17) {
    final yy = n(0, 2);
    return DateTime.utc(
      yy < 50 ? 2000 + yy : 1900 + yy,
      n(2, 4),
      n(4, 6),
      n(6, 8),
      n(8, 10),
      n(10, 12),
    );
  }
  expect(e.tag, 0x18);
  return DateTime.utc(
    n(0, 4),
    n(4, 6),
    n(6, 8),
    n(8, 10),
    n(10, 12),
    n(12, 14),
  );
}

/// The certificate in the file, as DER.
Uint8List _der() {
  final text = File(_pem).readAsStringSync();
  const begin = '-----BEGIN CERTIFICATE-----';
  const end = '-----END CERTIFICATE-----';
  // Android: "the file must not contain extra non-PEM data such as
  // comments" (developer.android.com/privacy-and-security/security-config).
  expect(text.trim(), startsWith(begin));
  expect(text.trim(), endsWith(end));
  expect(begin.allMatches(text), hasLength(1), reason: 'one certificate');
  final body = text.trim().substring(
    begin.length,
    text.trim().length - end.length,
  );
  return base64.decode(body.replaceAll(RegExp(r'\s'), ''));
}

String _withoutComments(String xml) =>
    xml.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');

String _oneLine(String xml) =>
    _withoutComments(xml).replaceAll(RegExp(r'\s+'), ' ').trim();

void main() {
  test('the file is ISRG Root X1 as Let\'s Encrypt publishes it', () async {
    final der = _der();
    final hash = await Sha256().hash(der);
    final hex = hash.bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    expect(hex, _sha256);
  });

  test('the certificate names itself, and its dates are the known ones', () {
    final der = _der();
    final cert = _element(der, 0);
    expect(cert.tag, 0x30);
    expect(cert.end, der.length);
    final tbs = _children(der, cert).first;
    final fields = _children(der, tbs);
    // version [0], serial, signature, issuer, validity, subject, key, ...
    expect(fields[0].tag, 0xa0);
    final issuer = der.sublist(fields[3].start, fields[3].end);
    final subject = der.sublist(fields[5].start, fields[5].end);
    expect(subject, issuer, reason: 'a root signs itself');
    expect(latin1.decode(subject), contains('ISRG Root X1'));
    expect(
      latin1.decode(subject),
      contains('Internet Security Research Group'),
    );
    final validity = _children(der, fields[4]);
    expect(validity, hasLength(2));
    expect(_time(der, validity[0]), _notBefore);
    expect(_time(der, validity[1]), _notAfter);
  });

  test('the certificate does not end within a year', () {
    final der = _der();
    final tbs = _children(der, _element(der, 0)).first;
    final notAfter = _time(der, _children(der, _children(der, tbs)[4])[1]);
    expect(
      DateTime.now().toUtc().isBefore(
        notAfter.subtract(const Duration(days: 365)),
      ),
      isTrue,
      reason:
          'the root certificate ends on $notAfter: look up which '
          'root Let\'s Encrypt uses now and replace or remove the file',
    );
  });

  group('network_security_config.xml', () {
    String read(String part, String folder) =>
        File('$_src/$part/res/$folder/network_security_config.xml')
            .readAsStringSync();
    const system = '<certificates src="system" />';
    const root = '<certificates src="@raw/isrg_root_x1" />';

    for (final part in ['main', 'link']) {
      test('$part: Android 7 trusts the system store and this one root', () {
        final old = _oneLine(read(part, 'xml'));
        expect(old, contains('<trust-anchors> $system $root </trust-anchors>'));
        // No other source of certificates: not the ones the user added,
        // no second file.
        expect(
          RegExp(r'<certificates\b[^>]*>').allMatches(old).map((m) => m[0]),
          [system, root],
        );
        expect(old, isNot(contains('debug-overrides')));
        expect(old, isNot(contains('domain-config')));
      });

      test('$part: Android 8 and later get the same file without the root', () {
        final old = _oneLine(read(part, 'xml'));
        final now = _oneLine(read(part, 'xml-v26'));
        expect(now, isNot(contains('@raw/')));
        expect(now, old.replaceFirst(' $root', ''));
        expect(
          RegExp(r'<certificates\b[^>]*>').allMatches(now).map((m) => m[0]),
          [system],
        );
      });
    }

    test(
      'plain HTTP: never in the shop files, always in the linking files',
      () {
        for (final folder in ['xml', 'xml-v26']) {
          expect(
            _withoutComments(read('main', folder)),
            contains('<base-config cleartextTrafficPermitted="false">'),
            reason: folder,
          );
          expect(
            _withoutComments(read('link', folder)),
            contains('<base-config cleartextTrafficPermitted="true">'),
            reason: folder,
          );
        }
      },
    );

    test('no other version folder holds a third variant', () {
      for (final part in ['main', 'link']) {
        final folders =
            Directory('$_src/$part/res')
                .listSync()
                .whereType<Directory>()
                .where(
                  (d) =>
                      File('${d.path}/network_security_config.xml')
                          .existsSync(),
                )
                .map((d) => d.uri.pathSegments.lastWhere((s) => s.isNotEmpty))
                .toList()
              ..sort();
        expect(folders, ['xml', 'xml-v26'], reason: part);
      }
    });

    test(
      'the manifest uses the file, and the certificate is not shrunk away',
      () {
        expect(
          File('$_src/main/AndroidManifest.xml').readAsStringSync(),
          contains(
            'android:networkSecurityConfig="@xml/network_security_config"',
          ),
        );
        expect(
          File('$_src/main/res/raw/keep.xml').readAsStringSync(),
          contains('@raw/isrg_root_x1'),
        );
      },
    );
  });
}
