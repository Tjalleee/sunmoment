import 'package:shared_preferences/shared_preferences.dart';

import '../feedback/error_log.dart';
import 'auto_backup.dart' show AutoBackup;

/// Whether a log of this phone was found damaged (data/json_store.dart
/// keeps the unreadable text aside) and the user has not read it yet: the
/// totals then miss what the log held, and only this says why.
abstract final class LogDamage {
  static const seenKey = 'log_damage_seen_v1';

  static Future<Set<String>> _damaged() =>
      SharedPreferencesAsync().getKeys(allowList: AutoBackup.damagedLogKeys);

  /// Never throws: storage that cannot be read says nothing.
  static Future<bool> unread() async {
    try {
      final damaged = await _damaged();
      if (damaged.isEmpty) return false;
      final seen =
          await SharedPreferencesAsync().getStringList(seenKey) ?? const [];
      return damaged.difference(seen.toSet()).isNotEmpty;
    } catch (e) {
      await logError('log.damage', e, typeOnly: true);
      return false;
    }
  }

  static Future<void> read() async {
    try {
      await SharedPreferencesAsync()
          .setStringList(seenKey, (await _damaged()).toList());
    } catch (e) {
      // Shown once more the next time.
      await logError('log.damage', e, typeOnly: true);
    }
  }
}
