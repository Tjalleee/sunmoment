// SunMoment reader robustness review — base 5d2f11c4; not run in this environment.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/readers/homewizard_cert.dart';

void main() {
  test('malformed, incomplete and wrong-type PEM text fails closed', () {
    for (final value in ['', 'null', '[]', '{}', 'NaN',
        '-----BEGIN CERTIFICATE-----@@@@-----END CERTIFICATE-----',
        '-----BEGIN CERTIFICATE-----A-----END CERTIFICATE-----',
        '-----BEGIN CERTIFICATE-----AAAA']) {
      expect(pemToDer(value), isNull);
    }
    expect(pemToDer(kHomeWizardCaPem), isNotNull);
  });

  test('truncated leaf or CA DER cannot escape the certificate parser', () async {
    final ca = pemToDer(kHomeWizardCaPem)!;
    final now = DateTime.utc(2026, 12, 19);
    for (final length in [0, 1, 2, 3, 4, 8, 32, 127, 255, ca.length - 1]) {
      final cut = Uint8List.sublistView(ca, 0, length);
      expect(await checkHomeWizardP1Cert(cut, now: now), isNull);
      expect(await checkHomeWizardP1Cert(ca, caDer: cut, now: now), isNull);
    }
  });

  test('invalid DER tag, length, indefinite length and garbage fail closed', () async {
    for (final bytes in <List<int>>[
      [0x30, 0x80], [0x30, 0x84, 0xff, 0xff, 0xff, 0xff],
      [0x31, 0], [0x30, 0], [0, 0, 0, 0], [255, 255, 255]
    ]) {
      expect(await checkHomeWizardP1Cert(Uint8List.fromList(bytes),
          now: DateTime.utc(2026, 12, 19)), isNull);
    }
  });
}
