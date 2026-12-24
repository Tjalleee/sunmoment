import 'dart:convert';

import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:shared_preferences/shared_preferences.dart';

import '../feedback/error_log.dart';

/// Review 6, §13.4 (R3-F): the name the user gave this phone for the
/// household ("Anna"), and the names the housemates' phones gave
/// themselves. No account: the name is typed on the household screen,
/// travels inside the encrypted block (sync.dart, 'name') and is shown
/// only on the phones of the same household ("Gekoppeld met: Anna").
/// Without a name everything is as before ("1 andere telefoon").
class PhoneNames {
  static const ownKey = 'sync_phone_name_v1';
  static const othersKey = 'sync_other_names_v1';

  /// The longest name kept, in characters.
  static const maxLength = 24;

  /// [n] as shown between other text: isolated (FSI … PDI), so an
  /// Arabic or Hebrew name keeps its order in any sentence. [clean]
  /// takes the marks out again.
  static String display(String n) => '\u2068$n\u2069';

  /// [raw] as a name: one line, no control or bidi characters, at most
  /// [maxLength] characters; '' when nothing is left. Also applied to
  /// what a housemate's block holds (never trusted as typed).
  static String clean(Object? raw) {
    if (raw is! String) return '';
    final one = raw
        .replaceAll(RegExp(r'[\u0000-\u001f\u007f  ]'), ' ')
        // Direction overrides/isolates, marks and zero-width spaces
        // (U+200B, U+200E/F, U+202A-E, U+2066-9, U+FEFF) could make a
        // name look reversed, misleading or empty. ZWNJ/ZWJ stay: some
        // scripts and emoji need them.
        .replaceAll(RegExp(r'[\u200b\u200e\u200f\u202a-\u202e\u2066-\u2069\ufeff]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    // Counted as the eye counts them: never half an emoji or an accent.
    final chars = one.characters;
    return chars.length <= maxLength
        ? one
        : chars.take(maxLength).toString().trim();
  }

  /// This phone's name; '' when none was given.
  static Future<String> own() async {
    try {
      return clean(await SharedPreferencesAsync().getString(ownKey));
    } catch (_) {
      return '';
    }
  }

  static Future<void> setOwn(String name) async {
    final n = clean(name);
    try {
      final prefs = SharedPreferencesAsync();
      if (n.isEmpty) {
        await prefs.remove(ownKey);
      } else {
        await prefs.setString(ownKey, n);
      }
    } catch (e) {
      await logError('sync.name', e, typeOnly: true);
    }
  }

  /// The names of the housemates' phones still in use, as the last sync
  /// read them, sorted; phones without a name are not in it.
  static Future<List<String>> others() async {
    try {
      final raw = await SharedPreferencesAsync().getString(othersKey);
      if (raw == null) return const [];
      final j = jsonDecode(raw);
      if (j is! Map) return const [];
      return [
        for (final v in j.values)
          if (clean(v).isNotEmpty) clean(v)
      ]..sort();
    } catch (_) {
      return const [];
    }
  }

  /// The name of the housemate's phone in [slot], or '' (review 6,
  /// §13.3: "Anna: aantal panelen 10 → 12").
  static Future<String> otherIn(String slot) async {
    try {
      final raw = await SharedPreferencesAsync().getString(othersKey);
      final j = raw == null ? null : jsonDecode(raw);
      return j is Map ? clean(j[slot]) : '';
    } catch (_) {
      return '';
    }
  }

  /// Kept after each sync: [byDevice] is slot → name, of phones in use.
  static Future<void> saveOthers(Map<String, String> byDevice) async {
    try {
      final prefs = SharedPreferencesAsync();
      // Group AG (round 6): only when the names changed (every sync).
      final text = byDevice.isEmpty ? null : jsonEncode(byDevice);
      if (await prefs.getString(othersKey) == text) return;
      if (text == null) {
        await prefs.remove(othersKey);
      } else {
        await prefs.setString(othersKey, text);
      }
    } catch (e) {
      await logError('sync.names', e, typeOnly: true);
    }
  }

  /// Leaving the household: the others' names go; this phone's own stays.
  static Future<void> forgetOthers() => saveOthers(const {});
}

/// P031-0: a housemate made a new pairing code ([Household.moved]). Once
/// on Today, with the name of that phone when it had one, so the user
/// knows whom to ask for the new code. Kept until closed; a later move
/// (after this phone joined again) is said again.
class MovedNotice {
  static const key = 'sync_moved_by_v1';

  static Future<Map<String, dynamic>?> _read() async {
    try {
      final raw = await SharedPreferencesAsync().getString(key);
      final j = raw == null ? null : jsonDecode(raw);
      return j is Map<String, dynamic> ? j : null;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _write(Map<String, dynamic>? j) async {
    try {
      final prefs = SharedPreferencesAsync();
      if (j == null) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, jsonEncode(j));
      }
    } catch (e) {
      await logError('sync.moved', e, typeOnly: true);
    }
  }

  /// From the sync: a housemate's note says it moved; [by] is the name
  /// its phone had here ('' without one). A notice that is there already
  /// keeps whether it was closed.
  static Future<void> note(String by) async {
    final j = await _read();
    if (j == null) {
      await _write({'by': PhoneNames.clean(by), 'seen': false});
    } else if (PhoneNames.clean(j['by']).isEmpty &&
        PhoneNames.clean(by).isNotEmpty) {
      await _write({...j, 'by': PhoneNames.clean(by)});
    }
  }

  /// From the sync: no move (any more): the next one is said again.
  static Future<void> clear() async {
    if (await _read() != null) await _write(null);
  }

  /// The name of the phone that made the new code ('' when it had none),
  /// whether the card was closed or not; null without a move.
  static Future<String?> by() async {
    final j = await _read();
    return j == null ? null : PhoneNames.clean(j['by']);
  }

  /// The card is due: a move that was not closed yet. Returns the name.
  static Future<String?> due() async {
    final j = await _read();
    if (j == null || j['seen'] == true) return null;
    return PhoneNames.clean(j['by']);
  }

  /// Closed ("Niet nu", or the code screen opened): not again.
  static Future<void> close() async {
    final j = await _read();
    if (j != null) await _write({...j, 'seen': true});
  }
}
