import 'package:shared_preferences/shared_preferences.dart';

import '../core/place_clock.dart';
import 'json_store.dart';

// "Vandaag niet" and "Al gedaan (niet op zon)" per appliance (review 4,
// item 1; r4-a1): the run's card and the widget go quiet for the rest of
// the day. Nothing goes into the sun log or the cheap-hours log: no run
// that did not happen on the sun counts as a saving.
//
// Review 5, §3.13 (r5-e): a JsonStore on the async API under
// day_skips_v2 (data/json_store.dart), read and changed the same way as
// the logs, in every isolate (the widget sync reads it with [load] too).
// It holds only today, so the older day_skips_v1 (the plugin's legacy
// preferences file) is read once when v2 is missing, and never written.

/// Why a run of today is left alone.
enum SkipKind {
  /// "Vandaag niet": not today.
  notToday,

  /// "Al gedaan (niet op zon)": it ran already, outside the sun.
  doneOffSun,

  /// Review 5, §3.4 (r5-c): a housemate said "Al gedaan" today (lib/sync).
  /// Shown and treated as [doneOffSun]; never shared on again by this
  /// phone, and replaced at every sync by what the housemates say now.
  doneByHousemate,
}

/// The runs of a day the user left alone, by appliance id.
class DaySkips {
  /// 'yyyy-mm-dd|applianceId|kind' per entry; only today's are kept.
  static const key = 'day_skips_v2';

  /// The older store (SharedPreferences, the legacy file), read only when
  /// [key] is missing.
  static const legacyKey = 'day_skips_v1';

  /// a25fix5 (sync-2): a housemate's "Al gedaan" undone here today; not
  /// a skip ([parse] ignores it), only kept against the next sync.
  static const _dismissed = 'huisgenoot-weg';

  static const _codes = {
    SkipKind.notToday: 'niet',
    SkipKind.doneOffSun: 'gedaan',
    SkipKind.doneByHousemate: 'gedaan-huisgenoot',
  };

  static final _store = JsonStore<List<String>>(
    key: key,
    version: 1,
    empty: () => [],
    decode: (v, damaged) {
      final out = <String>[];
      for (final e in v as List) {
        if (e is String) {
          out.add(e);
        } else {
          damaged();
        }
      }
      return out;
    },
    encode: (list) => list,
    whenMissing: _legacy,
  );

  static Future<List<String>?> _legacy() async {
    if (_noLegacy) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      try {
        await prefs.reload();
      } catch (_) {
        // Only to see what another isolate wrote; without it the values read
        // before.
      }
      final list = prefs.getStringList(legacyKey)?.toList();
      _noLegacy = list == null;
      return list;
    } catch (_) {
      return null;
    }
  }

  /// Group N (round 3): the older key was absent once in this isolate.
  /// No version since day_skips_v2 writes it (it held today only), so it
  /// is not looked for again. Before, every read of a phone that never
  /// tapped "Vandaag niet" (no [key] yet) read the whole older store
  /// again from disk (a reload of every legacy value, the widget texts
  /// included): Today, the widget, the sync and the morning run each do
  /// that a few times.
  static bool _noLegacy = false;

  /// Look for the older key again: a house switch (data/profiles.dart)
  /// may bring it back with another house's copy; tests.
  static void lookForLegacyAgain() => _noLegacy = false;

  /// Whether the entry [e] stays at a write on [day]: today and
  /// tomorrow (another isolate's clock may just have passed midnight).
  /// Cycle 3, group G (angle 68): before, every later day stayed too, so
  /// a "Vandaag niet" tapped while the phone's date was a year ahead came
  /// back by itself a year later.
  static bool _keep(String e, DateTime day) =>
      e.compareTo(isoDay(day)) >= 0 &&
      e.compareTo(isoDay(DateTime(day.year, day.month, day.day + 2))) < 0;

  /// The stored entries (all days still kept).
  static Future<List<String>> entries() => _store.load();

  /// The skips of [day] ('yyyy-mm-dd') in the stored entries [raw].
  static Map<String, SkipKind> parse(List<String>? raw, String day) {
    final out = <String, SkipKind>{};
    for (final e in raw ?? const <String>[]) {
      final parts = e.split('|');
      if (parts.length != 3 || parts[0] != day) continue;
      for (final c in _codes.entries) {
        if (c.value == parts[2]) out[parts[1]] = c.key;
      }
    }
    return out;
  }

  /// The appliance ids this phone itself marked "Al gedaan (niet op
  /// zon)" on [day]: what it shares with its housemates (sync.dart).
  static Future<List<String>> ownDoneOn(DateTime day) async => [
        for (final e in (await load(day)).entries)
          if (e.value == SkipKind.doneOffSun) e.key
      ]..sort();

  /// Replaces what the housemates say is done on [day] with [ids]
  /// (review 5, §3.4): their "Al gedaan" of today, nothing else. An own
  /// mark on the same appliance stays as it is, and so does one undone
  /// here today (a25fix5, sync-2: it is not put back). Returns the appliance ids
  /// that came in and went out, for the widget (sync.dart).
  static Future<({Set<String> added, Set<String> gone})> setFromHousemates(
          DateTime day, Set<String> ids) =>
      _store.update((list) {
        final date = isoDay(day);
        final code = _codes[SkipKind.doneByHousemate]!;
        final own = <String>{}, before = <String>{};
        final kept = <String>[];
        for (final e in list) {
          if (!_keep(e, day)) continue;
          final parts = e.split('|');
          if (e.endsWith('|$code')) {
            if (parts.length == 3 && parts[0] == date) before.add(parts[1]);
            continue;
          }
          kept.add(e);
          if (parts.length == 3 && parts[0] == date) own.add(parts[1]);
        }
        final now = {
          for (final id in ids)
            if (!own.contains(id)) id
        };
        for (final id in now) {
          kept.add('$date|$id|$code');
        }
        kept.sort();
        list
          ..clear()
          ..addAll(kept);
        return (
          added: now.difference(before),
          gone: before.difference(now).difference(own),
        );
      });

  /// The skips of [day] (a wall date). Read fresh: another isolate (the
  /// widget's buttons, a message action) may have written.
  static Future<Map<String, SkipKind>> load(DateTime day) async {
    try {
      return parse(await _store.load(), isoDay(day));
    } catch (_) {
      return const {};
    }
  }

  /// Leaves [applianceId] alone on [day] ([kind]), or (null) undoes it.
  /// Entries of earlier days go.
  ///
  /// Read fresh and written under one lock across the app's isolates
  /// (data/json_store.dart): the widget's buttons write here too.
  ///
  /// a25fix5 (sync-2): undoing a housemate's "Al gedaan"
  /// ([SkipKind.doneByHousemate]) leaves a mark for the day
  /// ('date|id|huisgenoot-weg', [_dismissed]), so the next sync does not
  /// put it back ([setFromHousemates] skips that appliance today). It
  /// goes at midnight as every entry; a new mark here replaces it.
  static Future<void> set(DateTime day, String applianceId, SkipKind? kind) =>
      _store.update((list) {
        final date = isoDay(day);
        final mate =
            list.contains('$date|$applianceId|${_codes[SkipKind.doneByHousemate]}');
        final kept = [
          for (final e in list)
            if (_keep(e, day) && !e.startsWith('$date|$applianceId|'))
              e,
          if (kind != null) '$date|$applianceId|${_codes[kind]}',
          if (kind == null && mate) '$date|$applianceId|$_dismissed',
        ]..sort();
        list
          ..clear()
          ..addAll(kept);
      });
}
