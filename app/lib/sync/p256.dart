// SAFE-PAIR (19 December 2026): ECDH on the NIST curve P-256, in Dart,
// for [DartSyncCrypto] only: the tests and a desktop build. On iPhone and
// iPad CryptoKit does it (P256.KeyAgreement), on Android the system
// (KeyAgreement "ECDH", secp256r1); neither ever runs this file. P-256 and
// not X25519 because Android's own X25519 ("XDH") comes only with API 33
// [P developer.android.com/reference/javax/crypto/KeyAgreement], while
// ECDH on P-256 is there from API 11 and the app starts at API 24.
//
// Plain affine arithmetic with BigInt: correct, not constant time. Fine
// for tests and a desktop build, never for a phone (see above). The
// curve's numbers are those of SEC 2 / FIPS 186 (secp256r1);
// test/veilig_koppelen_test.dart checks the result against vectors made
// with OpenSSL.
library;

import 'dart:typed_data';

final BigInt _p = BigInt.parse(
    'ffffffff00000001000000000000000000000000ffffffffffffffffffffffff',
    radix: 16);
final BigInt _a = _p - BigInt.from(3);
final BigInt _b = BigInt.parse(
    '5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b',
    radix: 16);
final BigInt _n = BigInt.parse(
    'ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551',
    radix: 16);
final BigInt _gx = BigInt.parse(
    '6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296',
    radix: 16);
final BigInt _gy = BigInt.parse(
    '4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5',
    radix: 16);

typedef _Pt = (BigInt, BigInt)?; // null: the point at infinity

_Pt _add(_Pt p, _Pt q) {
  if (p == null) return q;
  if (q == null) return p;
  final (x1, y1) = p;
  final (x2, y2) = q;
  BigInt l;
  if (x1 == x2) {
    if ((y1 + y2) % _p == BigInt.zero) return null;
    l = (BigInt.from(3) * x1 * x1 + _a) *
        (BigInt.two * y1).modInverse(_p) %
        _p;
  } else {
    l = (y2 - y1) * ((x2 - x1) % _p).modInverse(_p) % _p;
  }
  final x3 = (l * l - x1 - x2) % _p;
  return (x3, (l * (x1 - x3) - y1) % _p);
}

_Pt _mul(BigInt k, _Pt pt) {
  _Pt r;
  var q = pt;
  while (k > BigInt.zero) {
    if (k.isOdd) r = _add(r, q);
    q = _add(q, q);
    k >>= 1;
  }
  return r;
}

BigInt _int(List<int> b) =>
    b.fold(BigInt.zero, (v, x) => (v << 8) | BigInt.from(x));

Uint8List _bytes32(BigInt v) {
  final out = Uint8List(32);
  for (var i = 31; i >= 0; i--) {
    out[i] = (v & BigInt.from(0xff)).toInt();
    v >>= 8;
  }
  return out;
}

/// Whether ([x], [y]) is a point of P-256 (both below p).
bool p256OnCurve(BigInt x, BigInt y) =>
    x >= BigInt.zero &&
    x < _p &&
    y >= BigInt.zero &&
    y < _p &&
    (y * y - (x * x * x + _a * x + _b)) % _p == BigInt.zero;

/// The uncompressed public key (`04 | X | Y`, 65 bytes, X9.63) of the
/// private scalar [priv] (32 bytes, 1 ≤ d < n); null when it is not one.
Uint8List? p256PublicKey(List<int> priv) {
  if (priv.length != 32) return null;
  final d = _int(priv);
  if (d == BigInt.zero || d >= _n) return null;
  final q = _mul(d, (_gx, _gy))!;
  return Uint8List.fromList([4, ..._bytes32(q.$1), ..._bytes32(q.$2)]);
}

/// The 32-byte shared secret (the X coordinate of d·Q, as CryptoKit's
/// SharedSecret and Android's KeyAgreement give it) of private scalar
/// [priv] and the peer's uncompressed public key [peer]. Null when either
/// is not valid (the peer's point is checked to lie on the curve).
Uint8List? p256Ecdh(List<int> priv, List<int> peer) {
  if (priv.length != 32 || peer.length != 65 || peer[0] != 4) return null;
  final d = _int(priv);
  if (d == BigInt.zero || d >= _n) return null;
  final x = _int(peer.sublist(1, 33)), y = _int(peer.sublist(33));
  if (!p256OnCurve(x, y)) return null;
  final s = _mul(d, (x, y));
  return s == null ? null : _bytes32(s.$1);
}

/// A random private scalar from [random] bytes (32 at a time) in 1..n-1.
Future<Uint8List> p256NewPrivate(Future<Uint8List> Function(int) random) async {
  for (;;) {
    final b = await random(32);
    final d = _int(b);
    if (d > BigInt.zero && d < _n) return b;
  }
}
