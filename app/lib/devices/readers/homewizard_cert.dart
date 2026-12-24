// KOPPEL-3 (internal notes §10c): our own check of a
// HomeWizard device certificate (API v2, HTTPS).
//
// [P] api-documentation.homewizard.com/docs/v2/authorization §HTTPS (read
// 14 Nov 2026): "The device certificate can be validated against the
// HomeWizard CA certificate"; the name in it is
// `appliance/<product type>/<serial>`, for a P1 meter `appliance/
// p1dongle/<serial>`, checked against the common name (their example sets
// `hostname_checks_common_name`). [P] internal notes: the serial is 12
// hexadecimal characters.
//
// Why our own check: Dart/BoringSSL cannot match that name as a host name,
// and its bad-certificate callback does not say whether the chain was
// good. So the app makes the TLS handshake (which proves the device holds
// the private key of the certificate it shows), then, BEFORE it sends a
// single byte of HTTP, checks that certificate here:
//   1. its signature algorithm is sha256WithRSAEncryption, inside and out;
//   2. its issuer is byte for byte the CA's subject;
//   3. its RSA PKCS#1 v1.5 signature verifies with the CA's public key
//      (the one in kHomeWizardCaPem, from HomeWizard's own page);
//   4. now lies inside its validity;
//   5. it has exactly one common name, `appliance/p1dongle/<12 hex>`, and,
//      once linked, the same serial as before.
// Anything else: refused. Any parse error: refused (fail closed).
// Pure Dart, no I/O; SHA-256 through the app's one crypto door
// (lib/sync/crypto.dart: CryptoKit on iOS, the `cryptography` package
// elsewhere).
library;

import 'dart:convert';
import 'dart:typed_data';

import '../../sync/crypto.dart';

/// HomeWizard's "Appliance Access CA" [P]: downloaded 14 Nov 2026 from
/// api-documentation.homewizard.com/assets/files/homewizard-ca-cert-
/// 56d062ef8e71d1038f464ea905d42fc6.pem (linked from internal notes).
/// Valid until 16 Dec 2031.
const kHomeWizardCaPem = '''
-----BEGIN CERTIFICATE-----
MIIDITCCAgkCFDn7cwYLioTM3VxdAygLl/Px9ovFMA0GCSqGSIb3DQEBCwUAME0x
CzAJBgNVBAYTAk5MMQswCQYDVQQIDAJaSDETMBEGA1UECgwKSG9tZVdpemFyZDEc
MBoGA1UEAwwTQXBwbGlhbmNlIEFjY2VzcyBDQTAeFw0yMTEyMTgxOTEyMTJaFw0z
MTEyMTYxOTEyMTJaME0xCzAJBgNVBAYTAk5MMQswCQYDVQQIDAJaSDETMBEGA1UE
CgwKSG9tZVdpemFyZDEcMBoGA1UEAwwTQXBwbGlhbmNlIEFjY2VzcyBDQTCCASIw
DQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBAPBIvW8NRffqdvzHZY0M32fQHiGm
pJgNGhiaQmpJfRDhT9yihM0S/hYcN8IqnfrMqoCQb/56Ub0+dZizmtfcGsE+Lpm1
K1znkWqSDlpnuTNOb70TrsxBmbFuNOZQEi/xOjzT2j98wT0GSfxz1RVq6lZhDRRz
xoe08+Xo4+ttUGanfOggJi0BXygeFEVBpbctVVJ9EgqeEE9itjcMlcxMe1QN14f8
hCcOnId+9PSsdmyUCLrTB0FVYrbNfbJPk/vMU57fu6swBjWhYBxPx9ZhFy+7WnPR
9BFg4seHNVQIqZNrf1YwBXlmZQIL32SRPaiH/+AVNMrYGXBvncY0Km6ZHIMCAwEA
ATANBgkqhkiG9w0BAQsFAAOCAQEA6ybM8xm0PCXg8Rr/q0v1vPxQy44PmwXTDj0e
r2vW4ZMiEwXZCp0Kk2K16KJYz4iJyfiQk8ikAIMiRSbyXzmyQ7XmL1O4l4d8E1Pg
8EImvcyoBxFhd0Lq7VKriLc8Bw8SXbahPMGT+Y8Yz0uIsLAYVwlkLfgppVPmBaLD
QautcQnI8WxPvCIQf5anyzgAyJC5ac6/CkB+iyPcuWcG3RMYvXnC0QoTlRa5YMlE
FweVDlT2C/MdDyOxiAD/H1EP/eaySnU0zsxyD0yNFRKsQfQ+UJEPd2GS1AGA1lTy
CGdyYj/Gghrusw0hM4rYXQSERWGF0mpEnuJ+7bHDolHu0rzgTQ==
-----END CERTIFICATE-----
''';

/// The DER bytes inside a PEM certificate; null when it is not one.
Uint8List? pemToDer(String pem) {
  final m = RegExp(
          r'-----BEGIN CERTIFICATE-----([A-Za-z0-9+/=\s]+)-----END CERTIFICATE-----')
      .firstMatch(pem);
  if (m == null) return null;
  try {
    return base64.decode(m.group(1)!.replaceAll(RegExp(r'\s'), ''));
  } on FormatException {
    return null;
  }
}

/// One DER element: its tag, and where its content is in the bytes.
class _El {
  final Uint8List b;
  final int tag, start, end, headerStart;
  _El(this.b, this.tag, this.headerStart, this.start, this.end);
  Uint8List get content => Uint8List.sublistView(b, start, end);

  /// The whole element, header included.
  Uint8List get raw => Uint8List.sublistView(b, headerStart, end);

  List<_El> children() {
    final out = <_El>[];
    var at = start;
    while (at < end) {
      final e = _read(b, at, end);
      out.add(e);
      at = e.end;
    }
    return out;
  }
}

class _Bad implements Exception {
  const _Bad();
}

/// Reads one DER element at [at]; throws [_Bad] on anything odd
/// (indefinite or over-long lengths, running past [limit]).
_El _read(Uint8List b, int at, int limit) {
  if (at + 2 > limit) throw const _Bad();
  final tag = b[at];
  if (tag & 0x1F == 0x1F) throw const _Bad(); // no high tag numbers here
  var len = b[at + 1];
  var p = at + 2;
  if (len & 0x80 != 0) {
    final n = len & 0x7F;
    if (n == 0 || n > 3 || p + n > limit) throw const _Bad();
    len = 0;
    for (var i = 0; i < n; i++) {
      len = (len << 8) | b[p + i];
    }
    p += n;
  }
  if (p + len > limit) throw const _Bad();
  return _El(b, tag, at, p, p + len);
}

_El _top(Uint8List der) {
  final e = _read(der, 0, der.length);
  if (e.end != der.length || e.tag != 0x30) throw const _Bad();
  return e;
}

/// sha256WithRSAEncryption, 1.2.840.113549.1.1.11.
const _sha256WithRsa = [0x2A, 0x86, 0x48, 0x86, 0xF7, 0x0D, 0x01, 0x01, 0x0B];

/// rsaEncryption, 1.2.840.113549.1.1.1.
const _rsaEncryption = [0x2A, 0x86, 0x48, 0x86, 0xF7, 0x0D, 0x01, 0x01, 0x01];

/// commonName, 2.5.4.3.
const _commonName = [0x55, 0x04, 0x03];

/// The DigestInfo prefix for SHA-256 (RFC 8017 §9.2, note 1).
const _sha256DigestInfo = [
  0x30, 0x31, 0x30, 0x0d, 0x06, 0x09, 0x60, 0x86, 0x48, 0x01, //
  0x65, 0x03, 0x04, 0x02, 0x01, 0x05, 0x00, 0x04, 0x20,
];

bool _same(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var d = 0;
  for (var i = 0; i < a.length; i++) {
    d |= a[i] ^ b[i];
  }
  return d == 0;
}

/// The OID bytes of an AlgorithmIdentifier.
List<int> _algOid(_El alg) {
  if (alg.tag != 0x30) throw const _Bad();
  final c = alg.children();
  if (c.isEmpty || c[0].tag != 0x06) throw const _Bad();
  // Parameters: absent or NULL only.
  if (c.length > 2 || (c.length == 2 && (c[1].tag != 0x05 || c[1].end != c[1].start))) {
    throw const _Bad();
  }
  return c[0].content;
}

BigInt _unsigned(Uint8List bytes) {
  var v = BigInt.zero;
  for (final x in bytes) {
    v = (v << 8) | BigInt.from(x);
  }
  return v;
}

/// The pieces of a certificate this check needs.
class _Cert {
  final Uint8List tbs, issuer, subject, signature;
  final DateTime notBefore, notAfter;
  final _El spki;
  _Cert(this.tbs, this.issuer, this.subject, this.signature, this.notBefore,
      this.notAfter, this.spki);

  static _Cert parse(Uint8List der) {
    final c = _top(der).children();
    if (c.length != 3) throw const _Bad();
    final tbs = c[0];
    if (tbs.tag != 0x30) throw const _Bad();
    if (!_same(_algOid(c[1]), _sha256WithRsa)) throw const _Bad();
    if (c[2].tag != 0x03) throw const _Bad();
    final sig = c[2].content;
    if (sig.isEmpty || sig[0] != 0) throw const _Bad(); // unused bits
    final t = tbs.children();
    var i = 0;
    if (t.isNotEmpty && t[0].tag == 0xA0) i++; // [0] version
    if (t.length < i + 6) throw const _Bad();
    if (t[i].tag != 0x02) throw const _Bad(); // serialNumber
    if (!_same(_algOid(t[i + 1]), _sha256WithRsa)) throw const _Bad();
    final issuer = t[i + 2], validity = t[i + 3], subject = t[i + 4];
    final spki = t[i + 5];
    if (issuer.tag != 0x30 || subject.tag != 0x30 || spki.tag != 0x30) {
      throw const _Bad();
    }
    final v = validity.children();
    if (validity.tag != 0x30 || v.length != 2) throw const _Bad();
    return _Cert(tbs.raw, issuer.raw, subject.raw,
        Uint8List.sublistView(sig, 1), _time(v[0]), _time(v[1]), spki);
  }

  /// The RSA key (n, e) of this certificate.
  (BigInt, BigInt) rsaKey() {
    final c = spki.children();
    if (c.length != 2 || !_same(_algOid(c[0]), _rsaEncryption)) {
      throw const _Bad();
    }
    if (c[1].tag != 0x03) throw const _Bad();
    final bits = c[1].content;
    if (bits.isEmpty || bits[0] != 0) throw const _Bad();
    final inner = Uint8List.sublistView(bits, 1);
    final k = _top(inner).children();
    if (k.length != 2 || k[0].tag != 0x02 || k[1].tag != 0x02) {
      throw const _Bad();
    }
    return (_unsigned(k[0].content), _unsigned(k[1].content));
  }

  /// The common names in the subject.
  List<String> commonNames() {
    final out = <String>[];
    final name = _read(subject, 0, subject.length);
    for (final rdn in name.children()) {
      if (rdn.tag != 0x31) throw const _Bad();
      for (final atv in rdn.children()) {
        final p = atv.children();
        if (atv.tag != 0x30 || p.length != 2 || p[0].tag != 0x06) {
          throw const _Bad();
        }
        if (_same(p[0].content, _commonName)) {
          // UTF8String, PrintableString or IA5String.
          if (p[1].tag != 0x0C && p[1].tag != 0x13 && p[1].tag != 0x16) {
            throw const _Bad();
          }
          out.add(utf8.decode(p[1].content));
        }
      }
    }
    return out;
  }
}

DateTime _time(_El e) {
  final s = ascii.decode(e.content);
  final m = (e.tag == 0x17
          ? RegExp(r'^(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})Z$')
          : e.tag == 0x18
              ? RegExp(r'^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})Z$')
              : throw const _Bad())
      .firstMatch(s);
  if (m == null) throw const _Bad();
  var y = int.parse(m.group(1)!);
  if (e.tag == 0x17) y += y < 50 ? 2000 : 1900; // RFC 5280 §4.1.2.5.1
  return DateTime.utc(y, int.parse(m.group(2)!), int.parse(m.group(3)!),
      int.parse(m.group(4)!), int.parse(m.group(5)!), int.parse(m.group(6)!));
}

/// Is [signature] a valid RSASSA-PKCS1-v1_5 SHA-256 signature of [data]
/// under (n, e)? The whole encoded message is rebuilt and compared, so no
/// lenient parsing of the padding (RFC 8017 §8.2.2).
Future<bool> _rsaSha256Verify(
    BigInt n, BigInt e, Uint8List data, Uint8List signature) async {
  final k = (n.bitLength + 7) >> 3;
  if (k < 256 || signature.length != k) return false; // RSA 2048 or more
  final s = _unsigned(signature);
  if (s >= n) return false;
  var m = s.modPow(e, n);
  final em = Uint8List(k);
  for (var i = k - 1; i >= 0; i--) {
    em[i] = (m & BigInt.from(0xFF)).toInt();
    m = m >> 8;
  }
  final h = await SyncCrypto.instance.sha256(data);
  if (h.length != 32) return false;
  final t = [..._sha256DigestInfo, ...h];
  final want = Uint8List(k)
    ..[0] = 0
    ..[1] = 1;
  for (var i = 2; i < k - t.length - 1; i++) {
    want[i] = 0xFF;
  }
  want[k - t.length - 1] = 0;
  want.setRange(k - t.length, k, t);
  return _same(em, want);
}

/// The P1 meter's name in the certificate [P].
final _p1Name = RegExp(r'^appliance/p1dongle/([0-9a-f]{12})$');

/// Checks [leafDer] against the CA in [caDer] (HomeWizard's own by
/// default) at [now]. Returns the meter's serial (lower case) when every
/// step passes; null otherwise. With [serial] (a linked meter), only that
/// serial passes.
Future<String?> checkHomeWizardP1Cert(Uint8List leafDer,
    {Uint8List? caDer, required DateTime now, String? serial}) async {
  try {
    final ca = _Cert.parse(caDer ?? pemToDer(kHomeWizardCaPem)!);
    final leaf = _Cert.parse(leafDer);
    if (!_same(leaf.issuer, ca.subject)) return null;
    final (n, e) = ca.rsaKey();
    if (!await _rsaSha256Verify(n, e, leaf.tbs, leaf.signature)) return null;
    final t = now.toUtc();
    if (t.isBefore(leaf.notBefore) || t.isAfter(leaf.notAfter)) return null;
    if (t.isBefore(ca.notBefore) || t.isAfter(ca.notAfter)) return null;
    final cns = leaf.commonNames();
    if (cns.length != 1) return null;
    final m = _p1Name.firstMatch(cns.single.toLowerCase());
    if (m == null) return null;
    final got = m.group(1)!;
    if (serial != null && serial.toLowerCase() != got) return null;
    return got;
  } on _Bad {
    return null;
  } on FormatException {
    return null;
  } on RangeError {
    return null;
  }
}

/// Tests only: does the self-signature of [der] verify with its own key?
/// (Proves the parser and the RSA check work on HomeWizard's real CA.)
Future<bool> debugSelfSignatureOk(Uint8List der) async {
  try {
    final c = _Cert.parse(der);
    final (n, e) = c.rsaKey();
    return _same(c.issuer, c.subject) &&
        await _rsaSha256Verify(n, e, c.tbs, c.signature);
  } on _Bad {
    return false;
  }
}
