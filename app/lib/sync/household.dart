import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart' show androidKeystoreVaultEnabled;
import '../feedback/error_log.dart';
import 'crypto.dart';
import 'shared_settings.dart' show renewInstallTagKeepingKeys;
import '../core/place_clock.dart' show utcNow;

/// [text] with the dashes some chat apps and keyboards put in place of
/// '-' (hyphen, non-breaking hyphen, figure, en and em dash, minus sign)
/// turned back into '-': a pasted code then still reads.
String normalizeCodeDashes(String text) =>
    text.replaceAll(RegExp('[\u2010-\u2015\u2212]'), '-');

/// A household of phones that share their sun log (lib/sync/sync.dart).
///
/// [id] names the household on the server; [key] encrypts everything, and
/// never leaves the phones (it travels only inside the pairing code, which
/// the user shares). Both are random. Kept apart from the settings, so a
/// feedback mail with the settings never carries the key.
///
/// On iPhone and iPad the app's data goes into the iCloud or computer
/// backup, but the key does not: it lives in the Keychain, "this device
/// only" ([KeyVault]); the rest of the record stays in the preferences.
/// After a backup is restored the record is there without its key: the
/// phone then counts as not linked, and [keyLost] says why. On Android
/// the key stays in the record (backup is off there).
class Household {
  /// 16 random bytes, hex: the household's name on the server.
  final String id;

  /// 32 random bytes: the AES-256 key.
  final Uint8List key;

  /// 16 random bytes, hex: this phone's own slot in the household.
  final String deviceId;

  /// When this phone last synced (UTC), for the screen.
  final DateTime? lastSyncUtc;

  /// How many other phones were in the household at the last sync.
  final int others;

  /// Whether, at the last sync, a housemate had left a note that it made a
  /// new pairing code ([moveNote]): this phone should get the new code.
  final bool moved;

  /// Review 5, §2.4 (r5-c): the house (data/profiles.dart, `House.id`)
  /// this link was made in. The link is app-wide, but the runs and the
  /// settings it shares belong to one house: the sync only runs while
  /// that house is in use, and the household screen says so. Null: a
  /// record from before 9 November 2026; the next sync binds it to the
  /// house in use then ([withHouse]).
  final String? houseId;

  const Household({
    required this.id,
    required this.key,
    required this.deviceId,
    this.lastSyncUtc,
    this.others = 0,
    this.moved = false,
    this.houseId,
  });

  static const _prefsKey = 'household_v1';
  static const codePrefix = 'SM1-';

  static final _rnd = Random.secure();
  static Uint8List _bytes(int n) =>
      Uint8List.fromList(List.generate(n, (_) => _rnd.nextInt(256)));
  static String _hex(Uint8List b) =>
      b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

  /// A new household with this phone in it. [entropy]: 64 random bytes to
  /// use (id 16, key 32, slot 16); without it Dart's own secure random.
  factory Household.create({Uint8List? entropy}) {
    final e = entropy != null && entropy.length == 64 ? entropy : _bytes(64);
    return Household(
        id: _hex(Uint8List.sublistView(e, 0, 16)),
        key: Uint8List.fromList(e.sublist(16, 48)),
        deviceId: _hex(Uint8List.sublistView(e, 48, 64)));
  }

  /// [Household.create] for the app: the random bytes come from
  /// [SyncCrypto] (on iOS SecRandomCopyBytes, so iOS itself).
  static Future<Household> createNew() async =>
      Household.create(entropy: await SyncCrypto.instance.randomBytes(64));

  /// [join] for the app: the new slot's random bytes come from
  /// [SyncCrypto], as in [createNew].
  static Future<Household?> joinNew(String code) async {
    if (join(code) == null) return null;
    return join(code, slot: await SyncCrypto.instance.randomBytes(16));
  }

  /// Joins the household of [code] ([pairingCode] of another phone), with
  /// a new slot for this phone. Null when the code is not valid. The
  /// whole shared message may be pasted: the code is taken out of it.
  static Household? join(String code, {Uint8List? slot}) {
    var t = codeIn(code) ??
        normalizeCodeDashes(code).trim().replaceAll(RegExp(r'\s'), '');
    // A keyboard that capitalises differently: 'sm1-' is the same prefix.
    if (t.toUpperCase().startsWith(codePrefix)) {
      t = codePrefix + t.substring(codePrefix.length);
    }
    if (!t.startsWith(codePrefix)) return null;
    // The check after the 64 characters (codes from 4 December 2026 on):
    // a code with one wrong character is refused instead of joining an
    // empty household. Older codes without it are still taken.
    String? check;
    final body = codePrefix.length + 64;
    if (t.length == body + 5 && t[body] == '-') {
      check = t.substring(body + 1);
      t = t.substring(0, body);
    }
    final Uint8List raw;
    try {
      raw = base64Url.decode(base64Url.normalize(t.substring(codePrefix.length)));
    } catch (_) {
      return null;
    }
    if (raw.length != 48) return null;
    if (check != null && check != _check(raw)) return null;
    return Household(
        id: _hex(Uint8List.sublistView(raw, 0, 16)),
        key: Uint8List.fromList(raw.sublist(16)),
        deviceId: _hex(slot != null && slot.length == 16 ? slot : _bytes(16)));
  }

  /// The pairing code in [text] (for example the whole message from
  /// "Code delen", pasted at once; a messenger may break it over lines),
  /// or null when there is none.
  static String? codeIn(String text) => RegExp(
          '${RegExp.escape(codePrefix)}[A-Za-z0-9_-]{64}(?:-[A-Za-z0-9_-]{4})?',
          caseSensitive: false)
      .firstMatch(normalizeCodeDashes(text).replaceAll(RegExp(r'\s'), ''))
      ?.group(0);

  /// What another phone needs to join: the household and its key.
  String get pairingCode {
    final idBytes = Uint8List.fromList([
      for (var i = 0; i < 32; i += 2) int.parse(id.substring(i, i + 2), radix: 16)
    ]);
    final raw = Uint8List.fromList([...idBytes, ...key]);
    return '$codePrefix${base64Url.encode(raw).replaceAll('=', '')}-${_check(raw)}';
  }

  /// Four characters that check [raw] (FNV-1a, 24 bits, base64url). An
  /// older app reads only the 64 characters before it ([codeIn]), so a
  /// code with the check still works there.
  static String _check(Uint8List raw) {
    var h = 0x811c9dc5;
    for (final b in raw) {
      h = ((h ^ b) * 0x01000193) & 0xffffffff;
    }
    return base64Url.encode([(h >> 16) & 0xff, (h >> 8) & 0xff, h & 0xff]);
  }

  Household withSync(DateTime atUtc, int others, {bool moved = false}) =>
      Household(
          id: id,
          key: key,
          deviceId: deviceId,
          lastSyncUtc: atUtc,
          others: others,
          moved: moved,
          houseId: houseId);

  /// This link bound to house [houseId] (review 5, §2.4).
  Household withHouse(String houseId) => Household(
      id: id,
      key: key,
      deviceId: deviceId,
      lastSyncUtc: lastSyncUtc,
      others: others,
      moved: moved,
      houseId: houseId);

  /// Whether this link syncs while house [activeHouseId] is in use: its
  /// own house, or not bound yet (an older record).
  bool activeIn(String activeHouseId) =>
      houseId == null || houseId == activeHouseId;

  /// What a phone leaves in its old slot when it makes a new pairing code
  /// (`newPairingCode` in sync.dart): no runs, only that it moved. The
  /// others then ask for the new code. Encrypted like any block, so the
  /// server cannot tell it apart; and it holds no new code, so whoever
  /// still has the old one learns nothing new.
  static Map<String, dynamic> moveNote(DateTime nowUtc) => {
        'v': 1,
        'moved': true,
        'entries': const <String>[],
        'kwh': const <String, double>{},
        'at': nowUtc.toUtc().millisecondsSinceEpoch,
      };

  Map<String, dynamic> _toJson() => {
        'id': id,
        'key': base64.encode(key),
        'device': deviceId,
        if (lastSyncUtc != null) 'last': lastSyncUtc!.toIso8601String(),
        'others': others,
        if (moved) 'moved': true,
        if (houseId != null) 'house': houseId,
      };

  /// Where the key lives outside the preferences: the iOS Keychain, or on
  /// Android the Keystore (KeystoreVault.kt, same channel) when
  /// [androidKeystoreVaultEnabled]; null elsewhere (the key stays in the
  /// record).
  static KeyVault? get _vault => defaultTargetPlatform == TargetPlatform.iOS ||
          (defaultTargetPlatform == TargetPlatform.android &&
              androidKeystoreVaultEnabled)
      ? (debugVault ?? const KeychainVault())
      : null;

  /// Tests: a stand-in for the Keychain (used only when the platform is
  /// iOS, or Android with the Keystore switch on, as in the app).
  @visibleForTesting
  static KeyVault? debugVault;

  /// The Keychain item of household [id]'s key. One per household, so a
  /// new pairing code never mixes up an old key with a new household.
  static String _vaultName(String id) => 'household_key_v1.$id';

  /// R13B (review 13 #2/#3): removes every household key this app ever
  /// put in the Keychain ("Opnieuw beginnen", or a first start after the
  /// app was removed: iOS keeps Keychain items then). Never throws.
  /// Review R9 (16 Dec 2026): false when the store could not be cleared
  /// (locked or broken), so the caller can say so and try again.
  static Future<bool> wipeVault() async {
    final v = _vault;
    try {
      if (v is ClearableVault) await (v as ClearableVault).deleteAll();
      return true;
    } catch (e) {
      await logError('secrets.vault', e, typeOnly: true);
      return false;
    }
  }

  static const _lostKey = 'household_relink_v1';

  static Uint8List? _keyOf(String? b64) {
    if (b64 == null) return null;
    try {
      final k = base64.decode(b64);
      return k.length == 32 ? k : null;
    } catch (_) {
      return null;
    }
  }

  static Future<Household?> load() async {
    try {
      final prefs = SharedPreferencesAsync();
      final raw = await prefs.getString(_prefsKey);
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final id = j['id'] as String, dev = j['device'] as String;
      if (!_validId(id) || !_validId(dev)) return null;
      final vault = _vault;
      final Uint8List key;
      if (j['key'] != null) {
        key = base64.decode(j['key'] as String);
        if (key.length != 32) return null;
        // iOS, a record from before 7 November 2026 (or a save that could
        // not reach the Keychain): move the key out of the backup now.
        if (vault != null) await _moveToVault(prefs, vault, raw, j, id, key);
      } else {
        if (vault == null) return null;
        final String? stored;
        try {
          stored = await vault.read(_vaultName(id));
        } catch (_) {
          // Not readable now (before the first unlock after a restart):
          // not linked for this run, nothing is lost.
          return null;
        }
        final k = _keyOf(stored);
        if (k == null) {
          // The record came back from a backup without its key (or the
          // Keychain item is damaged): not linked, and say so.
          if (await prefs.getString(_prefsKey) == raw) {
            await prefs.setBool(_lostKey, true);
            await prefs.remove(_prefsKey);
            // a25fix5 (sync-3): a backup restored on another iPhone brings
            // the install tag along, while the first phone may stay in the
            // household: this install gets its own tag now.
            await renewInstallTagKeepingKeys();
          }
          return null;
        }
        key = k;
      }
      return Household(
        id: id,
        key: key,
        deviceId: dev,
        lastSyncUtc: DateTime.tryParse('${j['last']}'),
        others: (j['others'] as num?)?.toInt() ?? 0,
        moved: j['moved'] == true,
        houseId: j['house'] is String ? j['house'] as String : null,
      );
    } catch (e) {
      // Damaged record: not linked, but leave a trace (type only, the
      // record holds the key).
      await logError('sync.household.load', e, typeOnly: true);
      return null;
    }
  }

  /// Puts [key] in the [vault] and takes it out of the stored record
  /// [raw]; on any failure the record keeps it, for a next try.
  static Future<void> _moveToVault(SharedPreferencesAsync prefs, KeyVault vault,
      String raw, Map<String, dynamic> j, String id, Uint8List key) async {
    try {
      final b64 = base64.encode(key);
      if (!await vault.write(_vaultName(id), b64)) return;
      if (await vault.read(_vaultName(id)) != b64) return;
      // Only when no one wrote the record in between.
      if (await prefs.getString(_prefsKey) != raw) return;
      await prefs.setString(_prefsKey, jsonEncode({...j}..remove('key')));
    } catch (e) {
      // Review 6, §21.8: storage that fails is counted (type only).
      await logError('sync.vault.move', e, typeOnly: true);
    }
  }

  /// Whether this phone was linked, but its key did not come back with a
  /// restored backup (iOS): the household screen asks to link again.
  /// Cleared by the next [save] (a new link).
  static Future<bool> keyLost() async {
    try {
      return await SharedPreferencesAsync().getBool(_lostKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> save() async {
    final prefs = SharedPreferencesAsync();
    final vault = _vault;
    var json = _toJson();
    if (vault != null) {
      final b64 = json['key'] as String;
      String? before;
      try {
        final old = await prefs.getString(_prefsKey);
        if (old != null) before = (jsonDecode(old) as Map)['id'] as String?;
      } catch (_) {
        // The old record cannot be read: no earlier key to clean up.
      }
      var inVault = false;
      try {
        inVault = await vault.read(_vaultName(id)) == b64 ||
            (await vault.write(_vaultName(id), b64) &&
                await vault.read(_vaultName(id)) == b64);
      } catch (e) {
        await logError('sync.vault', e, typeOnly: true);
      }
      // Without the Keychain the key stays in the record this time; a next
      // load moves it. Never lose the key.
      if (inVault) json = {...json}..remove('key');
      await prefs.setString(_prefsKey, jsonEncode(json));
      if (inVault && before != null && before != id && _validId(before)) {
        try {
          await vault.delete(_vaultName(before));
        } catch (e) {
          await logError('sync.vault', e, typeOnly: true);
        }
      }
    } else {
      await prefs.setString(_prefsKey, jsonEncode(json));
    }
    // Group AG (round 6): every sync saves the record (its time); the
    // mark is gone after the first.
    if (await prefs.containsKey(_lostKey)) await prefs.remove(_lostKey);
  }

  static Future<void> forget() async {
    final prefs = SharedPreferencesAsync();
    final vault = _vault;
    String? id;
    if (vault != null) {
      try {
        final raw = await prefs.getString(_prefsKey);
        if (raw != null) id = (jsonDecode(raw) as Map)['id'] as String?;
      } catch (_) {
        // The record cannot be read: only the record itself is removed.
      }
    }
    await prefs.remove(_prefsKey);
    if (vault != null && id != null && _validId(id)) {
      try {
        await vault.delete(_vaultName(id));
      } catch (e) {
        await logError('sync.vault', e, typeOnly: true);
      }
    }
  }

  static bool _validId(String s) => RegExp(r'^[0-9a-f]{32}$').hasMatch(s);

  static const _tagKey = 'sync_tag_v1';

  /// This install's short tag on its own appliances ('eigen_1@1a2b3c4d'),
  /// so that "eigen_1" on two phones stays apart. Made once and kept when
  /// the phone leaves and joins again (a new slot), so housemates never
  /// count its runs twice. Phones from before 26 October 2026 keep the tag
  /// they had: the start of their slot number.
  static Future<String> installTag() async {
    final prefs = SharedPreferencesAsync();
    try {
      final t = await prefs.getString(_tagKey);
      if (t != null && RegExp(r'^[0-9a-f]{8}$').hasMatch(t)) return t;
    } catch (_) {
      // No tag to read: a new one is made below.
    }
    final h = await load();
    final tag = h?.deviceId.substring(0, 8) ??
        _hex(await SyncCrypto.instance.randomBytes(4));
    await prefs.setString(_tagKey, tag);
    return tag;
  }

  /// a25fix5 (sync-3): a new tag for this install; returns the tag it had
  /// (null when it had none yet: then [installTag] makes one when needed).
  /// Call through [renewInstallTagKeepingKeys] (shared_settings.dart), so
  /// the own appliances keep their key on the wire.
  static Future<String?> renewInstallTag() async {
    final prefs = SharedPreferencesAsync();
    final old = await prefs.getString(_tagKey);
    if (old == null || !RegExp(r'^[0-9a-f]{8}$').hasMatch(old)) return null;
    // The random bytes come from [SyncCrypto], as in [createNew].
    var tag = _hex(await SyncCrypto.instance.randomBytes(4));
    while (tag == old) {
      tag = _hex(await SyncCrypto.instance.randomBytes(4));
    }
    await prefs.setString(_tagKey, tag);
    return old;
  }

  static const _leaveKey = 'household_leave_v1';

  /// Slots this phone left while the server could not be reached: the
  /// household and slot number and the slot's write token, never the key.
  /// Removed from the server at a later sync. With a [PendingLeave.note]
  /// (a new pairing code was made), that encrypted note replaces the block
  /// instead.
  static Future<List<PendingLeave>> pendingLeaves() async {
    try {
      final raw = await SharedPreferencesAsync().getString(_leaveKey);
      if (raw == null) return [];
      // Review-082: one damaged entry is skipped, not the whole queue (a
      // next leave would otherwise store only itself, and the other
      // slots would stay on the server until it drops them).
      final all = jsonDecode(raw) as List;
      final list = <PendingLeave>[
        for (final j in all)
          if (j is Map &&
              j['id'] is String &&
              j['device'] is String &&
              j['token'] is String &&
              _validId(j['id'] as String) &&
              _validId(j['device'] as String))
            (id: j['id'] as String, device: j['device'] as String,
                token: j['token'] as String,
                note: j['note'] is String ? j['note'] as String : null)
      ];
      if (list.length < all.length) {
        await logErrorLine(errorLine(
            'household',
            'pending leaves unreadable: ${all.length - list.length}',
            utcNow()));
      }
      return list;
    } catch (e) {
      await logError('household.leaves', e, typeOnly: true)
          .catchError((Object _) {});
      return [];
    }
  }

  static Future<void> setPendingLeaves(List<PendingLeave> list) async {
    final prefs = SharedPreferencesAsync();
    if (list.isEmpty) {
      await prefs.remove(_leaveKey);
      return;
    }
    // A few at most: older ones the server removes after 90 days anyway.
    // Review (household sync): 20, not 5, so a move note is not dropped
    // after a handful of re-pairings; a drop is logged.
    const cap = 20;
    final keep = list.length > cap ? list.sublist(list.length - cap) : list;
    if (keep.length < list.length) {
      await logErrorLine(errorLine('household',
          'pending leaves dropped: ${list.length - cap}', utcNow()));
    }
    await prefs.setString(
        _leaveKey,
        jsonEncode([
          for (final p in keep)
            {
              'id': p.id,
              'device': p.device,
              'token': p.token,
              if (p.note != null) 'note': p.note,
            }
        ]));
  }
}

/// A slot still to remove from the server ([Household.pendingLeaves]).
/// With a [note]: put that encrypted note in the slot instead of removing
/// it (a new pairing code was made).
typedef PendingLeave = ({String id, String device, String token, String? note});

/// A small store for the household key outside the app's preferences.
abstract class KeyVault {
  /// The text stored under [name]; null when there is none. Throws when it
  /// cannot be read now.
  Future<String?> read(String name);

  /// Stores [value] under [name]; whether that worked.
  Future<bool> write(String name, String value);

  Future<void> delete(String name);
}

/// R13B: a [KeyVault] that can remove all its items at once.
abstract class ClearableVault {
  Future<void> deleteAll();
}

/// The iOS Keychain, through the app's own channel (AppDelegate.swift,
/// `Keychain`): a generic password per name, readable after the first
/// unlock (also by the background refresh), on this device only, so never
/// in an iCloud or computer backup and never moved to another phone
/// (kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly).
class KeychainVault implements KeyVault, ClearableVault {
  const KeychainVault();
  static const _channel = MethodChannel('app.sunmoment/keychain');

  @override
  Future<String?> read(String name) =>
      _channel.invokeMethod<String>('read', {'name': name});

  @override
  Future<bool> write(String name, String value) async =>
      await _channel.invokeMethod<bool>('write', {'name': name, 'value': value}) ??
      false;

  @override
  Future<void> delete(String name) =>
      _channel.invokeMethod<void>('delete', {'name': name});

  /// R13B: every item of the app's household service.
  @override
  Future<void> deleteAll() => _channel.invokeMethod<void>('deleteAll');
}
