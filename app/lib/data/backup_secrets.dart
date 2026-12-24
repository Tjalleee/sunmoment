// Back-up koppelsleutels (21 December 2026, [kBackupSecrets], test
// versions only): the device keys (devices/device_secrets.dart, a Home
// Assistant token, a FRITZ!Box login, a HomeWizard key) may come along in
// the move file, and so in the automatic backup, so a new phone does not
// need every device linked again. Off by default.
//
// Never in plain text. On, the app suggests a passphrase of five random
// words (data/passphrase_strength.dart, about 64 bits); the user may type
// one of their own instead (at least [backupSecretsMinLength] characters
// and about 50 bits by a rough estimate, review of 23 December 2026). PBKDF2-HMAC-SHA-256
// (devices/lan_hash.dart, plain Dart; a key derivation, nothing is
// encrypted there) makes a 256-bit key of it with a random 16-byte salt
// and [backupSecretsIterations] rounds. Only that key and the salt are
// kept, in this phone's secure storage under [backupSecretsKey], so the
// automatic backup can write the section without asking; the passphrase
// itself is never stored.
//
// The encryption itself (AES-256-GCM) is the system's, through the one
// door of the household sync (sync/crypto.dart, SyncCrypto: CryptoKit on
// iOS, javax.crypto on Android; product decisions of 13 November and 14
// December 2026, internal notes). The
// salt comes from the system's secure random source by the same door.
//
// The passphrase is taken without spaces at its ends and in Unicode NFC
// (by the system, over the same channel: an accent typed as one sign or
// as a letter plus a mark gives the same key); a file of before that is
// opened with the passphrase as typed when that form does not open it.
//
// The section in the file ([backupSecretsSection]):
//   {"v":1,"kdf":"pbkdf2-sha256","iter":N,"salt":b64,"nonce":b64,"ct":b64,
//    "fp":b64}
// ct is the ciphertext with its 16-byte tag; the plaintext is a JSON map
// of the device keys, by the name they are stored under (without
// [kDeviceSecretsPrefix]). fp (optional) is an HMAC-SHA-256 of the
// plaintext with a key made from the derived key (never the key itself,
// never a device key): the automatic backup sees by it that a key changed
// although the length stayed ([backupSecretsHashPart]). An older version skips the section (it reads
// only the parts it knows); a file without it reads as before. The
// household key and the purchase never come along.
library;

import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config.dart' show backupSecretsOn;
import '../devices/device_secrets.dart';
import '../devices/lan_hash.dart' show lanPbkdf2Sha256;
import '../feedback/error_log.dart';
import '../sync/crypto.dart'
    show AppleSyncCrypto, SyncCrypto, kGcmNonceLength, kGcmTagLength;
import 'passphrase_strength.dart'
    show backupPassphraseMinBits, passphraseBits;

/// Where this phone keeps the derived key and its salt (secure storage,
/// never the preferences): not a device key, so outside
/// [kDeviceSecretsPrefix] and never in the section itself.
const backupSecretsKey = 'backup_secrets_v1';

/// The section's name in the move file.
const backupSecretsSection = 'deviceSecrets';

/// The owner (21 December 2026): every link must work after a restore, or
/// say plainly which needs its sign-in again. The names the device keys
/// are stored under (a device's serial or address, [DeviceConfig.secretKey],
/// both already in the file's settings; never a key itself), also without
/// the passphrase, so the new phone can name the links whose key did not
/// come back. The whole [kDeviceSecretsPrefix] namespace, never a list per
/// brand: a new connector's key is in it without a change here.
const backupSecretNamesSection = 'deviceKeyNames';

const backupSecretsVersion = 1;
const backupSecretsKdf = 'pbkdf2-sha256';

/// OWASP Password Storage Cheat Sheet (checked 21 December 2026):
/// "PBKDF2-HMAC-SHA256: 600,000 iterations".
const backupSecretsIterations = 600000;

/// A file asking for more rounds than this is not ours (it would keep the
/// phone busy for long). This app writes [backupSecretsIterations].
const _maxIterations = 2000000;

/// The fewest characters (Unicode characters, not UTF-16 units: an emoji
/// counts once) of a passphrase.
const backupSecretsMinLength = 10;

/// The fewest different characters of a passphrase ("1111111111" is not
/// one).
const backupSecretsMinDistinct = 4;

/// What is wrong with a new passphrase, or null when it can be used.
/// [tooWeak] (security review of 23 December 2026, §2.1): long and varied
/// enough, but easy to guess by the estimate of
/// data/passphrase_strength.dart (under [backupPassphraseMinBits]).
enum BackupPassphraseProblem { tooShort, tooSimple, tooWeak }

/// Whether [passphrase] (as it will be used: [backupPassphraseForm]) is
/// long, varied and strong enough for a NEW key. Opening a file never
/// asks this: a file made with an older, weaker passphrase still opens.
BackupPassphraseProblem? backupPassphraseProblem(String passphrase) {
  final runes = passphrase.trim().runes;
  if (runes.length < backupSecretsMinLength) {
    return BackupPassphraseProblem.tooShort;
  }
  if (runes.toSet().length < backupSecretsMinDistinct) {
    return BackupPassphraseProblem.tooSimple;
  }
  if (passphraseBits(passphrase) < backupPassphraseMinBits) {
    return BackupPassphraseProblem.tooWeak;
  }
  return null;
}

/// The form a passphrase is used in: without spaces at its ends, in
/// Unicode NFC by the system ("nfc" on the channel of sync/crypto.dart:
/// iOS precomposedStringWithCanonicalMapping, Android's
/// java.text.Normalizer). Where the system does not answer (tests, an
/// older build) the trimmed text as it is.
Future<String> backupPassphraseForm(String passphrase) async {
  final t = passphrase.trim();
  try {
    final n = await AppleSyncCrypto.channel
        .invokeMethod<String>('nfc', {'text': t});
    return n == null || n.isEmpty ? t : n;
  } catch (_) {
    return t;
  }
}

/// How the switch stands on this phone.
enum BackupSecretsState {
  /// No key stored (or the build does not have it).
  off,

  /// A key is stored and the device keys can be read.
  on,

  /// The secure storage cannot be read now (locked, broken): whether it
  /// is on is not known.
  unreadable,
}

const _saltLength = 16;

/// Binds the ciphertext to its use.
final _aad = utf8.encode('sunmoment-device-secrets-v1');

/// A device key's name and value as they may be written back.
final _name = RegExp(r'^[A-Za-z0-9_.:@-]{1,200}$');
const _maxValue = 16 * 1024;

String _b64(List<int> b) => base64Encode(b);

/// The encrypted section of a file, checked for its form only.
class BackupSecretsBox {
  final int iter;
  final Uint8List salt;
  final Uint8List nonce;

  /// Ciphertext and tag.
  final Uint8List ct;

  const BackupSecretsBox(
      {required this.iter,
      required this.salt,
      required this.nonce,
      required this.ct});

  Map<String, Object> toJson() => {
        'v': backupSecretsVersion,
        'kdf': backupSecretsKdf,
        'iter': iter,
        'salt': _b64(salt),
        'nonce': _b64(nonce),
        'ct': _b64(ct),
      };

  /// The section of a file; null when there is none or it is not one this
  /// version can open (a newer one, a damaged one). Never throws: the rest
  /// of the file still reads.
  static BackupSecretsBox? fromJson(Object? j) {
    if (j is! Map) return null;
    try {
      final iter = j['iter'];
      if (j['v'] != backupSecretsVersion ||
          j['kdf'] != backupSecretsKdf ||
          iter is! int ||
          iter < 1 ||
          iter > _maxIterations) {
        return null;
      }
      final salt = base64Decode(j['salt'] as String);
      final nonce = base64Decode(j['nonce'] as String);
      final ct = base64Decode(j['ct'] as String);
      if (salt.length < 8 ||
          nonce.length != kGcmNonceLength ||
          ct.length < kGcmTagLength) {
        return null;
      }
      return BackupSecretsBox(iter: iter, salt: salt, nonce: nonce, ct: ct);
    } catch (_) {
      return null;
    }
  }
}

/// PBKDF2-HMAC-SHA-256 of [passphrase], 32 bytes; off the screen's
/// thread (some seconds on a phone). Tests set a quicker one.
@visibleForTesting
Future<Uint8List> Function(String passphrase, List<int> salt, int iter)
    backupSecretsDerive = _derive;

Future<Uint8List> _derive(String passphrase, List<int> salt, int iter) {
  final pw = utf8.encode(passphrase);
  final s = Uint8List.fromList(salt);
  return Isolate.run(() => lanPbkdf2Sha256(pw, s, iter));
}

class BackupSecrets {
  /// The secure storage; tests set one with mock values.
  @visibleForTesting
  static FlutterSecureStorage store = DeviceSecrets.storage;

  /// The rounds for a new key; tests set fewer.
  @visibleForTesting
  static int iterations = backupSecretsIterations;

  /// Whether the switch is on: a key is stored (and the build has it).
  /// Null when the secure storage cannot be read now: the screen then
  /// does not show it off (a tap would replace the key, and older backups
  /// would need the old passphrase).
  static Future<bool?> isOn() async => switch (await state()) {
        BackupSecretsState.off => false,
        BackupSecretsState.on => true,
        BackupSecretsState.unreadable => null,
      };

  /// How the switch stands; [BackupSecretsState.on] only when the device
  /// keys can be read too (the automatic backup waits otherwise).
  static Future<BackupSecretsState> state() async {
    if (!backupSecretsOn) return BackupSecretsState.off;
    try {
      if (await store.read(key: backupSecretsKey) == null) {
        return BackupSecretsState.off;
      }
      await store.readAll();
      return BackupSecretsState.on;
    } catch (_) {
      return BackupSecretsState.unreadable;
    }
  }

  /// Turns it on with [passphrase]: a new salt, the derived key stored.
  /// Throws when the key cannot be made or stored (the switch stays off).
  static Future<void> turnOn(String passphrase) async {
    if (backupPassphraseProblem(passphrase) != null) {
      throw ArgumentError('passphrase too short or too simple');
    }
    final salt = await SyncCrypto.instance.randomBytes(_saltLength);
    final iter = iterations;
    final key = await backupSecretsDerive(
        await backupPassphraseForm(passphrase), salt, iter);
    await store.write(
        key: backupSecretsKey,
        value: jsonEncode({
          'v': backupSecretsVersion,
          'kdf': backupSecretsKdf,
          'iter': iter,
          'salt': _b64(salt),
          'key': _b64(key),
        }));
  }

  /// Turns it off: the stored key goes. The next file has no section.
  static Future<void> turnOff() async {
    try {
      await store.delete(key: backupSecretsKey);
    } catch (e) {
      await logError('backup.secrets', e, typeOnly: true);
    }
  }

  /// The section for a new file, or null: off, no device keys, or
  /// anything failed (logged by type only; the file is made without it,
  /// as before). Never throws, never logs a key. [onUnreadable] hears
  /// when the switch may be on but the keys could not be put in.
  static Future<Map<String, Object>?> section(
      {void Function()? onUnreadable}) async {
    if (!backupSecretsOn) return null;
    final String? raw;
    try {
      raw = await store.read(key: backupSecretsKey);
    } catch (_) {
      // A store that cannot be read now (locked, or none at all): the file
      // is made without the section, as with the switch off. Not logged:
      // with the switch off this is no fault.
      onUnreadable?.call();
      return null;
    }
    if (raw == null) return null;
    try {
      final stored = jsonDecode(raw) as Map;
      final iter = stored['iter'] as int;
      final salt = base64Decode(stored['salt'] as String);
      final key = base64Decode(stored['key'] as String);
      final all = await store.readAll();
      final secrets = <String, String>{
        for (final e in all.entries)
          if (e.key.startsWith(kDeviceSecretsPrefix) && e.value.isNotEmpty)
            e.key.substring(kDeviceSecretsPrefix.length): e.value,
      };
      if (secrets.isEmpty) return null;
      final plain = utf8.encode(jsonEncode(secrets));
      final sealed =
          await SyncCrypto.instance.seal(key: key, plaintext: plain, aad: _aad);
      // The fingerprint: a key of its own made from the derived key, so
      // the key that encrypts is used for nothing else.
      final fpKey = await SyncCrypto.instance
          .hmacSha256(key: key, data: utf8.encode(_fpLabel));
      final fp = await SyncCrypto.instance.hmacSha256(key: fpKey, data: plain);
      return {
        ...BackupSecretsBox(
          iter: iter,
          salt: salt,
          nonce: Uint8List.sublistView(sealed, 0, kGcmNonceLength),
          ct: Uint8List.sublistView(sealed, kGcmNonceLength),
        ).toJson(),
        'fp': _b64(fp),
      };
    } catch (e) {
      await logError('backup.secrets', e, typeOnly: true);
      onUnreadable?.call();
      return null;
    }
  }

  static const _fpLabel = 'sunmoment-device-secrets-fp-v1';

  /// The parts for a new file: [backupSecretNamesSection] whenever a
  /// device key is stored (test versions), and [backupSecretsSection]
  /// when the switch is on. Empty when there is nothing. Never throws.
  /// [onUnreadable]: the switch is on (or the store could not say), but
  /// the keys could not come along this time ("Bestand maken en delen"
  /// says so; the automatic backup waits, [AutoBackup]).
  static Future<Map<String, Object>> fileParts(
      {void Function()? onUnreadable}) async {
    if (!backupSecretsOn) return const {};
    List<String> names;
    try {
      names = [
        for (final k in (await store.readAll()).keys)
          if (k.startsWith(kDeviceSecretsPrefix))
            k.substring(kDeviceSecretsPrefix.length),
      ]..sort();
    } catch (_) {
      // No store here or locked now: the file goes without both parts.
      // Said only when the switch may be on (not with it off for sure).
      if (await state() != BackupSecretsState.off) onUnreadable?.call();
      return const {};
    }
    if (names.isEmpty) return const {};
    final box = await section(onUnreadable: onUnreadable);
    return {
      backupSecretNamesSection: names,
      backupSecretsSection: ?box,
    };
  }

  /// Of [names], those with no key on this phone (after a move: the links
  /// that need their sign-in again). A store that cannot be read now
  /// counts as none missing (nothing to say for sure).
  static Future<List<String>> missing(Iterable<String> names) async {
    final s = DeviceSecrets(store);
    final out = <String>[];
    try {
      for (final n in names) {
        final v = await s.read(n);
        if (v == null || v.isEmpty) out.add(n);
      }
    } on DeviceSecretsUnreadable {
      return const [];
    }
    return out;
  }

  /// The device keys in [box], with [passphrase]; null when the
  /// passphrase is wrong (or the section was changed). First in the form
  /// keys are made in now ([backupPassphraseForm]), then as typed (a file
  /// of a test version from before).
  static Future<Map<String, String>?> open(
      BackupSecretsBox box, String passphrase) async {
    final form = await backupPassphraseForm(passphrase);
    List<int>? plain;
    for (final p in {form, passphrase}) {
      final key = await backupSecretsDerive(p, box.salt, box.iter);
      plain = await SyncCrypto.instance
          .open(key: key, sealed: [...box.nonce, ...box.ct], aad: _aad);
      if (plain != null) break;
    }
    if (plain == null) return null;
    try {
      final j = jsonDecode(utf8.decode(plain));
      if (j is! Map) return null;
      return {
        for (final e in j.entries)
          if (e.key is String &&
              _name.hasMatch(e.key as String) &&
              e.value is String &&
              (e.value as String).isNotEmpty &&
              (e.value as String).length <= _maxValue)
            e.key as String: e.value as String,
      };
    } catch (_) {
      return null;
    }
  }

  /// Writes [secrets] back under their own names, only where this phone
  /// has none (or an empty one): a newer key here (a fresh token, a link
  /// made again) is never replaced by an older one from a file. True when
  /// all that were missing were stored.
  static Future<bool> restore(Map<String, String> secrets) async {
    final s = DeviceSecrets(store);
    try {
      for (final e in secrets.entries) {
        final have = await s.read(e.key);
        if (have != null && have.isNotEmpty) continue;
        await s.write(e.key, e.value);
      }
      return true;
    } catch (e) {
      await logError('backup.secrets', e, typeOnly: true);
      return false;
    }
  }
}

/// The names in a file's [backupSecretNamesSection]; empty when it has
/// none or it is not a list of names. Never throws.
List<String> backupSecretNamesFrom(Object? j) => j is List
    ? [
        for (final n in j.take(500))
          if (n is String && _name.hasMatch(n)) n,
      ]
    : const [];

/// For the automatic backup's "did the data change?" (data/auto_backup.dart
/// autoBackupHash): each file has a new nonce, so the section counts by
/// its salt, rounds and fingerprint ('fp', which changes with any key);
/// a section without one by the length of its ciphertext.
Object? backupSecretsHashPart(Object? section) => section is Map
    ? {
        'iter': section['iter'],
        'salt': section['salt'],
        if (section['fp'] is String)
          'fp': section['fp']
        else
          'n': section['ct'] is String ? (section['ct'] as String).length : 0,
      }
    : section;
