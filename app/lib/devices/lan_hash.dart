// KOPPEL-WERELD (20 December 2026): the few hashes two device logins need,
// in plain Dart, so the `cryptography` package stays behind the one door of
// the household sync (lib/sync/crypto.dart; product decisions of 13 November
// and 14 December 2026, internal notes).
//
// Nothing here encrypts: these are one-way hashes used to log in to a device
// in the home network (authentication only).
//  * SHA-1: the websocket handshake check of Home Assistant (RFC 6455 §4.2.2).
//  * PBKDF2-HMAC-SHA-256: the FRITZ!Box login of FRITZ!OS 7.24 and newer
//    (AVM Technical Note "Session ID").
//  * MD5 (RFC 1321): the request signature of the Fox ESS Open API (a
//    cloud route with the user's own key, test builds only;
//    devices/readers/fox_ess_cloud.dart). A signature, not encryption.
// test/lan_hash_test.dart pins the FIPS 180-4 / RFC 7914 / RFC 1321
// vectors and compares with the `cryptography` package.
import 'dart:typed_data';

const _mask = 0xFFFFFFFF;

int _rotl(int x, int n) => ((x << n) | (x >> (32 - n))) & _mask;
int _rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & _mask;

/// The message padded to whole 64-byte blocks (big-endian bit length).
Uint8List _pad(List<int> data) {
  final len = data.length;
  final total = ((len + 8) ~/ 64 + 1) * 64;
  final out = Uint8List(total)..setRange(0, len, data);
  out[len] = 0x80;
  final bits = len * 8;
  final bd = ByteData.sublistView(out);
  bd.setUint32(total - 8, (bits ~/ 0x100000000) & _mask);
  bd.setUint32(total - 4, bits & _mask);
  return out;
}

/// SHA-1 (FIPS 180-4).
Uint8List lanSha1(List<int> data) {
  final m = _pad(data);
  final bd = ByteData.sublistView(m);
  var h0 = 0x67452301, h1 = 0xEFCDAB89, h2 = 0x98BADCFE;
  var h3 = 0x10325476, h4 = 0xC3D2E1F0;
  final w = List<int>.filled(80, 0);
  for (var o = 0; o < m.length; o += 64) {
    for (var i = 0; i < 16; i++) {
      w[i] = bd.getUint32(o + i * 4);
    }
    for (var i = 16; i < 80; i++) {
      w[i] = _rotl(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
    }
    var a = h0, b = h1, c = h2, d = h3, e = h4;
    for (var i = 0; i < 80; i++) {
      int f, k;
      if (i < 20) {
        f = (b & c) | ((~b & _mask) & d);
        k = 0x5A827999;
      } else if (i < 40) {
        f = b ^ c ^ d;
        k = 0x6ED9EBA1;
      } else if (i < 60) {
        f = (b & c) | (b & d) | (c & d);
        k = 0x8F1BBCDC;
      } else {
        f = b ^ c ^ d;
        k = 0xCA62C1D6;
      }
      final t = (_rotl(a, 5) + f + e + k + w[i]) & _mask;
      e = d;
      d = c;
      c = _rotl(b, 30);
      b = a;
      a = t;
    }
    h0 = (h0 + a) & _mask;
    h1 = (h1 + b) & _mask;
    h2 = (h2 + c) & _mask;
    h3 = (h3 + d) & _mask;
    h4 = (h4 + e) & _mask;
  }
  final out = ByteData(20);
  for (final (i, h) in [h0, h1, h2, h3, h4].indexed) {
    out.setUint32(i * 4, h);
  }
  return out.buffer.asUint8List();
}

const _k256 = [
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, //
  0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
  0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
  0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
  0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
  0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
  0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
  0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
  0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
];

/// SHA-256 (FIPS 180-4).
Uint8List lanSha256(List<int> data) {
  final m = _pad(data);
  final bd = ByteData.sublistView(m);
  final h = [
    0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, //
    0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
  ];
  final w = List<int>.filled(64, 0);
  for (var o = 0; o < m.length; o += 64) {
    for (var i = 0; i < 16; i++) {
      w[i] = bd.getUint32(o + i * 4);
    }
    for (var i = 16; i < 64; i++) {
      final s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
      final s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & _mask;
    }
    var a = h[0], b = h[1], c = h[2], d = h[3];
    var e = h[4], f = h[5], g = h[6], hh = h[7];
    for (var i = 0; i < 64; i++) {
      final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final ch = (e & f) ^ ((~e & _mask) & g);
      final t1 = (hh + s1 + ch + _k256[i] + w[i]) & _mask;
      final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final t2 = (s0 + maj) & _mask;
      hh = g;
      g = f;
      f = e;
      e = (d + t1) & _mask;
      d = c;
      c = b;
      b = a;
      a = (t1 + t2) & _mask;
    }
    h[0] = (h[0] + a) & _mask;
    h[1] = (h[1] + b) & _mask;
    h[2] = (h[2] + c) & _mask;
    h[3] = (h[3] + d) & _mask;
    h[4] = (h[4] + e) & _mask;
    h[5] = (h[5] + f) & _mask;
    h[6] = (h[6] + g) & _mask;
    h[7] = (h[7] + hh) & _mask;
  }
  final out = ByteData(32);
  for (var i = 0; i < 8; i++) {
    out.setUint32(i * 4, h[i]);
  }
  return out.buffer.asUint8List();
}

/// HMAC-SHA-256 (RFC 2104) with the key's pads made once.
class _Hmac256 {
  _Hmac256(List<int> key) {
    final List<int> k = key.length > 64 ? lanSha256(key) : key;
    final block = Uint8List(64)..setRange(0, k.length, k);
    _ipad = Uint8List.fromList([for (final b in block) b ^ 0x36]);
    _opad = Uint8List.fromList([for (final b in block) b ^ 0x5c]);
  }
  late final Uint8List _ipad, _opad;

  Uint8List mac(List<int> data) {
    final inner = lanSha256([..._ipad, ...data]);
    return lanSha256([..._opad, ...inner]);
  }
}

/// HMAC-SHA-256 (RFC 2104).
Uint8List lanHmacSha256(List<int> key, List<int> data) =>
    _Hmac256(key).mac(data);

const _sha256Iv = [
  0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, //
  0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
];

/// One SHA-256 compression (FIPS 180-4 §6.2.2) of the 16 words [m] onto
/// the state [h]; the new state goes into [out] ([w]: 64 words of room).
/// No allocation: the PBKDF2 rounds below call it millions of times.
void _compress(Uint32List h, Uint32List m, Uint32List w, Uint32List out) {
  for (var i = 0; i < 16; i++) {
    w[i] = m[i];
  }
  for (var i = 16; i < 64; i++) {
    final x = w[i - 15], y = w[i - 2];
    final s0 = _rotr(x, 7) ^ _rotr(x, 18) ^ (x >> 3);
    final s1 = _rotr(y, 17) ^ _rotr(y, 19) ^ (y >> 10);
    w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & _mask;
  }
  var a = h[0], b = h[1], c = h[2], d = h[3];
  var e = h[4], f = h[5], g = h[6], hh = h[7];
  for (var i = 0; i < 64; i++) {
    final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
    final ch = (e & f) ^ ((~e & _mask) & g);
    final t1 = (hh + s1 + ch + _k256[i] + w[i]) & _mask;
    final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
    final maj = (a & b) ^ (a & c) ^ (b & c);
    final t2 = (s0 + maj) & _mask;
    hh = g;
    g = f;
    f = e;
    e = (d + t1) & _mask;
    d = c;
    c = b;
    b = a;
    a = (t1 + t2) & _mask;
  }
  out[0] = h[0] + a;
  out[1] = h[1] + b;
  out[2] = h[2] + c;
  out[3] = h[3] + d;
  out[4] = h[4] + e;
  out[5] = h[5] + f;
  out[6] = h[6] + g;
  out[7] = h[7] + hh;
}

/// PBKDF2-HMAC-SHA-256 (RFC 8018), one 32-byte block (all FRITZ! needs,
/// and the 32-byte key of the backup of device keys,
/// data/backup_secrets.dart).
///
/// The same bytes as the plain HMAC each round ([_Hmac256.mac]), with
/// less work: the SHA-256 state after the key's inner and outer pad is
/// worked out once (the "midstate"), so a round is two compressions
/// instead of four, on fixed word buffers without a new list per round.
/// test/lan_hash_test.dart checks it against the RFC 7914 vectors and the
/// plain way.
Uint8List lanPbkdf2Sha256(List<int> password, List<int> salt, int iterations) {
  if (iterations < 1) throw ArgumentError.value(iterations, 'iterations');
  final prf = _Hmac256(password);
  final first = prf.mac([...salt, 0, 0, 0, 1]);
  final w = Uint32List(64);
  final iv = Uint32List.fromList(_sha256Iv);
  Uint32List words(Uint8List bytes, int count) {
    final bd = ByteData.sublistView(bytes);
    return Uint32List.fromList(
        [for (var i = 0; i < count; i++) bd.getUint32(i * 4)]);
  }

  final inner = Uint32List(8), outer = Uint32List(8);
  _compress(iv, words(prf._ipad, 16), w, inner);
  _compress(iv, words(prf._opad, 16), w, outer);
  // The second block of each hash: 32 bytes of data after the 64-byte
  // pad, then 0x80 and the length in bits (96 bytes: 768).
  final block = Uint32List(16)
    ..[8] = 0x80000000
    ..[15] = 768;
  final u = words(first, 8);
  final t = Uint32List.fromList(u);
  final mid = Uint32List(8);
  for (var i = 1; i < iterations; i++) {
    block.setRange(0, 8, u);
    _compress(inner, block, w, mid);
    block.setRange(0, 8, mid);
    _compress(outer, block, w, u);
    for (var j = 0; j < 8; j++) {
      t[j] ^= u[j];
    }
  }
  final out = ByteData(32);
  for (var i = 0; i < 8; i++) {
    out.setUint32(i * 4, t[i]);
  }
  return out.buffer.asUint8List();
}

/// The plain PBKDF2 of before (an HMAC each round), for the test that
/// pins [lanPbkdf2Sha256] to it.
Uint8List lanPbkdf2Sha256Plain(
    List<int> password, List<int> salt, int iterations) {
  if (iterations < 1) throw ArgumentError.value(iterations, 'iterations');
  final prf = _Hmac256(password);
  var u = prf.mac([...salt, 0, 0, 0, 1]);
  final t = Uint8List.fromList(u);
  for (var i = 1; i < iterations; i++) {
    u = prf.mac(u);
    for (var j = 0; j < t.length; j++) {
      t[j] ^= u[j];
    }
  }
  return t;
}

/// MD5 per-round shift amounts (RFC 1321 §3.4).
const _md5S = [
  7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, //
  5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 5, 9, 14, 20, //
  4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23, //
  6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21,
];

/// MD5's table T[i] = floor(abs(sin(i + 1)) * 2^32) (RFC 1321 §3.4),
/// written out so no floating point is involved.
const _md5K = [
  0xd76aa478, 0xe8c7b756, 0x242070db, 0xc1bdceee, 0xf57c0faf, 0x4787c62a,
  0xa8304613, 0xfd469501, 0x698098d8, 0x8b44f7af, 0xffff5bb1, 0x895cd7be,
  0x6b901122, 0xfd987193, 0xa679438e, 0x49b40821, 0xf61e2562, 0xc040b340,
  0x265e5a51, 0xe9b6c7aa, 0xd62f105d, 0x02441453, 0xd8a1e681, 0xe7d3fbc8,
  0x21e1cde6, 0xc33707d6, 0xf4d50d87, 0x455a14ed, 0xa9e3e905, 0xfcefa3f8,
  0x676f02d9, 0x8d2a4c8a, 0xfffa3942, 0x8771f681, 0x6d9d6122, 0xfde5380c,
  0xa4beea44, 0x4bdecfa9, 0xf6bb4b60, 0xbebfbc70, 0x289b7ec6, 0xeaa127fa,
  0xd4ef3085, 0x04881d05, 0xd9d4d039, 0xe6db99e5, 0x1fa27cf8, 0xc4ac5665,
  0xf4292244, 0x432aff97, 0xab9423a7, 0xfc93a039, 0x655b59c3, 0x8f0ccc92,
  0xffeff47d, 0x85845dd1, 0x6fa87e4f, 0xfe2ce6e0, 0xa3014314, 0x4e0811a1,
  0xf7537e82, 0xbd3af235, 0x2ad7d2bb, 0xeb86d391,
];

/// MD5 (RFC 1321). Only for a signature a maker's API prescribes (Fox
/// ESS); never to keep anything secret.
Uint8List lanMd5(List<int> data) {
  final ml = data.length;
  final padded = BytesBuilder(copy: false)
    ..add(data)
    ..addByte(0x80);
  while (padded.length % 64 != 56) {
    padded.addByte(0);
  }
  final bits = ByteData(8)..setUint64(0, ml * 8, Endian.little);
  padded.add(bits.buffer.asUint8List());
  final m = ByteData.sublistView(padded.toBytes());
  var a0 = 0x67452301, b0 = 0xefcdab89, c0 = 0x98badcfe, d0 = 0x10325476;
  final w = List<int>.filled(16, 0);
  for (var off = 0; off < m.lengthInBytes; off += 64) {
    for (var j = 0; j < 16; j++) {
      w[j] = m.getUint32(off + 4 * j, Endian.little);
    }
    var a = a0, b = b0, c = c0, d = d0;
    for (var i = 0; i < 64; i++) {
      int f, g;
      if (i < 16) {
        f = (b & c) | ((~b & _mask) & d);
        g = i;
      } else if (i < 32) {
        f = (d & b) | ((~d & _mask) & c);
        g = (5 * i + 1) % 16;
      } else if (i < 48) {
        f = b ^ c ^ d;
        g = (3 * i + 5) % 16;
      } else {
        f = c ^ (b | (~d & _mask));
        g = (7 * i) % 16;
      }
      f = (f + a + _md5K[i] + w[g]) & _mask;
      a = d;
      d = c;
      c = b;
      b = (b + _rotl(f, _md5S[i])) & _mask;
    }
    a0 = (a0 + a) & _mask;
    b0 = (b0 + b) & _mask;
    c0 = (c0 + c) & _mask;
    d0 = (d0 + d) & _mask;
  }
  final out = ByteData(16)
    ..setUint32(0, a0, Endian.little)
    ..setUint32(4, b0, Endian.little)
    ..setUint32(8, c0, Endian.little)
    ..setUint32(12, d0, Endian.little);
  return out.buffer.asUint8List();
}
