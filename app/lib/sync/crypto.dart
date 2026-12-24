import 'dart:io' show Platform;
import 'dart:math';

import 'package:cryptography/cryptography.dart' as dc;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'p256.dart';

/// The few cryptographic steps of the household sync (lib/sync/sync.dart,
/// household.dart), behind one door.
///
/// Product decision of 14 December 2026 (internal notes
/// encryptie-beoordeling-2026-12-14.md): on Android too, every step that
/// encrypts is done by the system ([AndroidSyncCrypto]: javax.crypto
/// through the app's own plugin, app/packages/sunmoment_os). Only the
/// tests (and a desktop build) still run the Dart code below.
///
/// Product decision of 13 November 2026: on iPhone and iPad every step is
/// done by iOS itself ([AppleSyncCrypto]: Apple CryptoKit and
/// SecRandomCopyBytes, through the app's own channel in
/// ios/Runner/AppDelegate.swift, `SyncCrypto`). So the iOS app only uses
/// the encryption of the system, and the Dart code below is never run
/// there. Android and the tests use [DartSyncCrypto] (the `cryptography`
/// package).
///
/// Both give the same bytes for the same input, so an iPhone and an Android
/// phone in one household read each other's blocks:
///  * a sealed block is `nonce (12) | ciphertext | tag (16)`, AES-256-GCM
///    (the layout of CryptoKit's `AES.GCM.SealedBox.combined`);
///  * HMAC-SHA-256 and SHA-256 have one answer per input.
/// test/sync_crypto_test.dart pins fixed vectors for the Dart side;
/// ios/RunnerTests/RunnerTests.swift holds the same vectors for CryptoKit.
abstract class SyncCrypto {
  const SyncCrypto();

  /// Tests: another implementation (null: by platform).
  @visibleForTesting
  static SyncCrypto? debugOverride;

  static SyncCrypto get instance =>
      debugOverride ??
      switch (defaultTargetPlatform) {
        TargetPlatform.iOS => const AppleSyncCrypto(),
        TargetPlatform.android when useAndroidSystemCrypto =>
          const AndroidSyncCrypto(),
        _ => const DartSyncCrypto(),
      };

  /// AES-256-GCM: `nonce | ciphertext | tag`. [nonce] (12 bytes) only for
  /// the test vectors; without it a new random one is made each time.
  Future<Uint8List> seal(
      {required List<int> key,
      required List<int> plaintext,
      required List<int> aad,
      List<int>? nonce});

  /// The plaintext of [sealed] (`nonce | ciphertext | tag`), or null when
  /// it is not authentic (wrong key, wrong [aad], changed or too short).
  Future<Uint8List?> open(
      {required List<int> key,
      required List<int> sealed,
      required List<int> aad});

  Future<Uint8List> hmacSha256(
      {required List<int> key, required List<int> data});

  Future<Uint8List> sha256(List<int> data);

  /// [count] bytes from the system's secure random source.
  Future<Uint8List> randomBytes(int count);

  /// Masterplan R4 (data/rule_revocations.dart): whether [signature] is a
  /// valid Ed25519 signature of [data] under [publicKey] (32 bytes).
  Future<bool> verifyEd25519(
      {required List<int> publicKey,
      required List<int> data,
      required List<int> signature});

  /// SAFE-PAIR (sync/invite.dart): a new key pair on the curve P-256, for
  /// one pairing only: the private scalar (32 bytes) and the uncompressed
  /// public key (`04 | X | Y`, 65 bytes, X9.63).
  Future<EcdhKeyPair> ecdhKeyPair();

  /// SAFE-PAIR: the 32-byte ECDH secret of [privateKey] (from
  /// [ecdhKeyPair]) and a peer's public key; null when the peer's key is
  /// not a point of P-256 (or either key is malformed).
  Future<Uint8List?> ecdh(
      {required List<int> privateKey, required List<int> peerPublicKey});
}

/// SAFE-PAIR: a P-256 key pair ([SyncCrypto.ecdhKeyPair]).
typedef EcdhKeyPair = ({Uint8List privateKey, Uint8List publicKey});

const kGcmNonceLength = 12;
const kGcmTagLength = 16;

/// In Dart (the `cryptography` package): Android and the tests.
class DartSyncCrypto extends SyncCrypto {
  const DartSyncCrypto();

  static final _aes = dc.AesGcm.with256bits();
  static final _rnd = Random.secure();

  @override
  Future<Uint8List> seal(
      {required List<int> key,
      required List<int> plaintext,
      required List<int> aad,
      List<int>? nonce}) async {
    final box = await _aes.encrypt(plaintext,
        secretKey: dc.SecretKey(key), nonce: nonce, aad: aad);
    return Uint8List.fromList(
        [...box.nonce, ...box.cipherText, ...box.mac.bytes]);
  }

  @override
  Future<Uint8List?> open(
      {required List<int> key,
      required List<int> sealed,
      required List<int> aad}) async {
    if (sealed.length < kGcmNonceLength + kGcmTagLength) return null;
    final raw = Uint8List.fromList(sealed);
    final box = dc.SecretBox(
        Uint8List.sublistView(raw, kGcmNonceLength, raw.length - kGcmTagLength),
        nonce: Uint8List.sublistView(raw, 0, kGcmNonceLength),
        mac: dc.Mac(Uint8List.sublistView(raw, raw.length - kGcmTagLength)));
    try {
      return Uint8List.fromList(
          await _aes.decrypt(box, secretKey: dc.SecretKey(key), aad: aad));
    } on dc.SecretBoxAuthenticationError {
      return null;
    }
  }

  @override
  Future<Uint8List> hmacSha256(
      {required List<int> key, required List<int> data}) async {
    final mac =
        await dc.Hmac.sha256().calculateMac(data, secretKey: dc.SecretKey(key));
    return Uint8List.fromList(mac.bytes);
  }

  @override
  Future<Uint8List> sha256(List<int> data) async =>
      Uint8List.fromList((await dc.Sha256().hash(data)).bytes);

  @override
  Future<Uint8List> randomBytes(int count) async =>
      Uint8List.fromList(List.generate(count, (_) => _rnd.nextInt(256)));

  @override
  Future<bool> verifyEd25519(
      {required List<int> publicKey,
      required List<int> data,
      required List<int> signature}) async {
    if (publicKey.length != 32 || signature.length != 64) return false;
    return dc.Ed25519().verify(data,
        signature: dc.Signature(signature,
            publicKey:
                dc.SimplePublicKey(publicKey, type: dc.KeyPairType.ed25519)));
  }

  @override
  Future<EcdhKeyPair> ecdhKeyPair() async {
    final d = await p256NewPrivate(randomBytes);
    return (privateKey: d, publicKey: p256PublicKey(d)!);
  }

  @override
  Future<Uint8List?> ecdh(
          {required List<int> privateKey,
          required List<int> peerPublicKey}) async =>
      p256Ecdh(privateKey, peerPublicKey);
}

/// By iOS itself: CryptoKit (AES.GCM, HMAC with SHA256, SHA256) and
/// SecRandomCopyBytes, in ios/Runner/AppDelegate.swift (`SyncCrypto`).
///
/// No way back to the Dart code: when the channel fails, the call fails
/// (a [PlatformException] or [MissingPluginException]) and the sync counts
/// as not done this time. Only "not authentic" is an answer ([open]: null).
class AppleSyncCrypto extends SyncCrypto {
  const AppleSyncCrypto();

  static const channel = MethodChannel('app.sunmoment/crypto');

  static Uint8List _b(List<int> x) => x is Uint8List ? x : Uint8List.fromList(x);

  Future<Uint8List> _need(String method, Map<String, Object?> args) async {
    final out = await channel.invokeMethod<Uint8List>(method, args);
    if (out == null) {
      throw PlatformException(code: 'crypto', message: '$method: no answer');
    }
    return out;
  }

  @override
  Future<Uint8List> seal(
          {required List<int> key,
          required List<int> plaintext,
          required List<int> aad,
          List<int>? nonce}) =>
      _need('seal', {
        'key': _b(key),
        'plaintext': _b(plaintext),
        'aad': _b(aad),
        'nonce': ?(nonce == null ? null : _b(nonce)),
      });

  @override
  Future<Uint8List?> open(
          {required List<int> key,
          required List<int> sealed,
          required List<int> aad}) =>
      channel.invokeMethod<Uint8List>(
          'open', {'key': _b(key), 'sealed': _b(sealed), 'aad': _b(aad)});

  @override
  Future<Uint8List> hmacSha256(
          {required List<int> key, required List<int> data}) =>
      _need('hmacSha256', {'key': _b(key), 'data': _b(data)});

  @override
  Future<Uint8List> sha256(List<int> data) => _need('sha256', {'data': _b(data)});

  @override
  Future<bool> verifyEd25519(
          {required List<int> publicKey,
          required List<int> data,
          required List<int> signature}) async =>
      await channel.invokeMethod<bool>('verifyEd25519', {
        'publicKey': _b(publicKey),
        'data': _b(data),
        'signature': _b(signature),
      }) ??
      false;

  @override
  Future<EcdhKeyPair> ecdhKeyPair() async {
    final m = await channel.invokeMapMethod<String, Object?>('ecdhKeyPair');
    final d = m?['private'], q = m?['public'];
    if (d is! Uint8List || d.length != 32 || q is! Uint8List || q.length != 65) {
      throw PlatformException(code: 'crypto', message: 'ecdhKeyPair: no answer');
    }
    return (privateKey: d, publicKey: q);
  }

  @override
  Future<Uint8List?> ecdh(
      {required List<int> privateKey,
      required List<int> peerPublicKey}) async {
    final out = await channel.invokeMethod<Uint8List>('ecdh',
        {'private': _b(privateKey), 'public': _b(peerPublicKey)});
    return out != null && out.length == 32 ? out : null;
  }

  @override
  Future<Uint8List> randomBytes(int count) async {
    final out = await _need('random', {'count': count});
    if (out.length != count) {
      throw PlatformException(code: 'crypto', message: 'random: wrong length');
    }
    return out;
  }
}

/// Whether Android uses the system's cryptography and HTTPS
/// ([AndroidSyncCrypto], os_http.dart). Off in `flutter test`, where no
/// plugin answers: tests switch it on with a fake channel.
bool useAndroidSystemCrypto = !_inFlutterTest;

final bool _inFlutterTest = () {
  try {
    return Platform.environment.containsKey('FLUTTER_TEST');
  } catch (_) {
    return false;
  }
}();

/// Android: the steps of [AppleSyncCrypto], answered by Android itself
/// (app/packages/sunmoment_os, OsCrypto.kt: javax.crypto, SecureRandom)
/// over the same channel and with the same bytes. The Ed25519 check of the
/// rule list encrypts nothing (a signature check only) and stays in Dart.
class AndroidSyncCrypto extends AppleSyncCrypto {
  const AndroidSyncCrypto();

  @override
  Future<bool> verifyEd25519(
          {required List<int> publicKey,
          required List<int> data,
          required List<int> signature}) =>
      const DartSyncCrypto().verifyEd25519(
          publicKey: publicKey, data: data, signature: signature);
}
