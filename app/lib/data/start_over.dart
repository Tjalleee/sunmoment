import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/place_clock.dart';
import '../devices/device_secrets.dart';
import '../feedback/error_log.dart';
import '../feedback/system.dart';
import '../sync/household.dart';
import 'backup_secrets.dart' show backupSecretsKey;
import 'measure_log.dart';
import 'settings.dart';

// Review 6 (R3-E): two ways back in "Instellingen".

/// Review 6, §12.3: the settings of before "Instellingen overnemen" from a
/// housemate, kept for [keep] so the household screen can offer "Vorige
/// instellingen terugzetten" (the message with "Ongedaan maken" is gone
/// after ten seconds). On this phone only.
class SettingsBefore {
  static const _key = 'settings_before_take_v1';
  static const keep = Duration(hours: 24);

  /// Keeps [before] (the settings as JSON), from now. Update 2 (u2house,
  /// D79): with [ownKeys], the own appliances' keys on the wire as they
  /// were (OwnApplianceKeys.raw in sync/shared_settings.dart).
  static Future<void> store(Map<String, dynamic> before,
      {({String? raw})? ownKeys}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key,
        jsonEncode({
          'at': utcNow().toIso8601String(),
          'settings': before,
          if (ownKeys != null) 'ownKeys': ownKeys.raw,
        }));
  }

  /// The own appliances' keys kept with [store] (raw null: there were
  /// none); null when they were not kept (an older snapshot) or nothing
  /// is kept. Read after [load] gave settings.
  static Future<({String? raw})?> ownKeys() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      if (!j.containsKey('ownKeys')) return null;
      final k = j['ownKeys'];
      return (raw: k is String ? k : null);
    } catch (_) {
      return null;
    }
  }

  /// The kept settings, or null: none, older than [keep], or unreadable.
  static Future<Settings?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final at = DateTime.parse(j['at'] as String);
      final age = utcNow().difference(at);
      if (age > keep) {
        await prefs.remove(_key);
        return null;
      }
      if (age.isNegative) {
        // A clock that was ahead: keep the copy, count from now.
        j['at'] = utcNow().toIso8601String();
        await prefs.setString(_key, jsonEncode(j));
      }
      return Settings.readOrRescue(j['settings'] as Map<String, dynamic>)?.$1;
    } catch (e) {
      await logError('settings.before', e, typeOnly: true);
      return null;
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

/// Review 6, §12.6: what "Alles wissen en opnieuw beginnen" keeps. The
/// purchase and the trial (`access_…`: wiping must not hand out a second
/// trial), and the note that this phone left its household, which the
/// server still has to hear.
///
/// Update 2 (u2house, D41): no longer the install's tag (sync_tag_v1).
/// Since C25 the move file takes the tag to the new phone; an old phone
/// wiped and handed on then had the same tag as the new one, and two
/// installs with one tag mix up their own appliances ('eigen_1@tag').
/// The logs go with the wipe, so a new tag cannot count a run twice.
bool keptOnStartOver(String key) =>
    key.startsWith('access_') || key == 'household_leave_v1';

/// Logic cycle 2, round 2: a key of the newer store (SharedPreferencesAsync)
/// that this app wrote. On Android that store holds only the app's own
/// keys; on iOS it is the app's whole UserDefaults, where the
/// notification plugin keeps its own ("callback_handle", …) and the older
/// store's keys start with "flutter.". The app's keys are lower case and
/// end in a version ("sun_log_v2", "house_…_v1", "access_v2_bad") or
/// are one of a few older names.
bool ownNewerStoreKey(String key) =>
    RegExp(r'^[a-z][a-z0-9_]*_v[0-9]+(_[a-z_]+)?$').hasMatch(key) ||
    key.endsWith('_corrupt_backup') && RegExp(r'^[a-z_]+$').hasMatch(key) ||
    // Group N (round 3): the smart plug per appliance
    // (devices/smart_plug.dart) has no version in its name; home-network
    // addresses the user typed stayed after "Alles wissen".
    const {'last_background_run', 'widget_pin_hint_dismissed', 'smartPlugHosts'}
        .contains(key);

/// Review 6, §12.6: removes the settings, the logs and the saving from
/// this phone; the app then starts with the introduction. Returns how
/// many values went. Review R9: [onSecrets] hears whether the secrets
/// ([wipeSecrets]) all went.
Future<int> wipeForStartOver({void Function(bool gone)? onSecrets}) async {
  // The charts' history in memory: Today's last flush (when it goes away
  // after the wipe) would write the old 48 hours and 35 days back.
  MeasureLog.forgetAll();
  final prefs = await SharedPreferences.getInstance();
  // Update 2 (u2house, audit 100 dim. 79): keys another isolate wrote
  // since this one read the store (the notification actions' zn_done,
  // the background run's widget keys) are in the list too.
  try {
    await prefs.reload();
  } catch (_) {
    // A store that cannot be read again: the keys known here go.
  }
  var n = 0;
  for (final k in prefs.getKeys().toList()) {
    if (keptOnStartOver(k)) continue;
    if (await prefs.remove(k)) n++;
  }
  // Logic cycle 2, round 2: the logs (the saving, the runs, the skips,
  // the network log) live in the newer store, which the loop above does
  // not see: they stayed, and the new setup showed the old saving.
  final newer = SharedPreferencesAsync();
  for (final k in await newer.getKeys()) {
    if (keptOnStartOver(k) || !ownNewerStoreKey(k)) continue;
    await newer.remove(k);
    n++;
  }
  // R13B (review 13 #2, F-DPO-1): the tokens of linked devices and the
  // household key live outside the preferences; with the list of devices
  // and the household gone they could never be wiped any more.
  // Not onSecrets?.call(await …): with no listener that skipped the wipe.
  final gone = await wipeSecrets();
  onSecrets?.call(gone);
  // Cycle 3, group A, angle 8: the last move file (all settings, with the
  // place) and the month picture stayed in the app's cache after a wipe.
  await SystemChannel.clearSharedFiles();
  return n;
}

/// R13B (review 13 #2/#3): removes every device token
/// ([kDeviceSecretsPrefix]) and the household key in the iOS Keychain.
/// Never throws. Review R9 (16 Dec 2026): true when all went (or there was
/// nothing); false when a store could not be read or cleared (the type
/// of error is logged, never a key or its name), so "Alles wissen" can
/// say so and try again.
Future<bool> wipeSecrets({FlutterSecureStorage? store}) async {
  final s = store ?? DeviceSecrets.storage;
  var ok = true;
  try {
    final all = await s.readAll();
    // A copy of the names: deleting while going through the store's own
    // map broke off half-way (where the map is live, as in tests).
    for (final k in all.keys.toList()) {
      // Back-up koppelsleutels: this phone's key for them goes too.
      if (k.startsWith(kDeviceSecretsPrefix) || k == backupSecretsKey) {
        await s.delete(key: k);
      }
    }
  } catch (e) {
    // A locked or broken keystore: nothing to read, nothing to wipe now.
    ok = false;
    await logError('secrets.wipe', e, typeOnly: true);
  }
  if (!await Household.wipeVault()) ok = false;
  return ok;
}

/// R13B (review 13 #3): iOS keeps Keychain items when the app is
/// removed. A start with empty preferences is a new install (or one
/// after "Opnieuw beginnen"): old tokens and keys then go. Returns
/// whether it wiped.
///
/// a25fix7 (settings-1): the older store alone is not enough. A phone that
/// joined a household during the introduction and was closed before it
/// finished has no settings yet, but the household record (household_v1)
/// and the run's other own keys are in the newer store; its key in the
/// Keychain belongs to this install. iOS removes both stores with the
/// app, so an own key there means this install started before. The logs
/// ([_notInstallKeys]) do not count: they may be written by this very
/// start before this check.
///
/// main() waits for this before the first screen: at most [limit], so a
/// phone whose key store does not answer still opens the app (the wipe
/// itself goes on).
Future<bool> wipeSecretsOnFreshInstall(
    {FlutterSecureStorage? store,
    SharedPreferencesAsync? newer,
    Duration limit = const Duration(seconds: 3)}) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getKeys().any((k) => !keptOnStartOver(k))) return false;
  try {
    final keys = await (newer ?? SharedPreferencesAsync()).getKeys();
    if (keys.any((k) =>
        ownNewerStoreKey(k) &&
        !keptOnStartOver(k) &&
        !_notInstallKeys.contains(k))) {
      return false;
    }
  } catch (_) {
    // The newer store cannot be read: keep the secrets (the careful side;
    // a later start checks again).
    return false;
  }
  await wipeSecrets(store: store).timeout(limit, onTimeout: () => false);
  return true;
}

/// Keys of the newer store that do not show an earlier start: the error
/// and network logs, which this start may already have written.
const _notInstallKeys = {'error_log_v1', 'error_counts_v1', 'net_log_v1'};
