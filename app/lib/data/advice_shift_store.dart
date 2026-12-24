import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/advice_shift.dart';

/// wijziging (N8, [kAdviceShiftLine]): the [AdviceMark]s Today keeps, on
/// this phone only (not in the backup: they say nothing after tomorrow;
/// data/phone_move.dart, phoneMoveLeftOut).
///
/// Ronde 5, groep V (V8): one mark per day, at most two (today and
/// tomorrow), so the Morgen tab gets its line too ("Nieuw weerbericht: de
/// start is nu 13:00 (was 11:00)" after the evening message said 11:00)
/// and switching between the tabs does not wipe either day's move. A
/// value of one mark (before V8) still reads.
class AdviceShiftStore {
  static const key = 'advice_shift_v1';

  /// The most marks kept: today and tomorrow.
  static const maxMarks = 2;

  static Future<String?> Function() read =
      () => SharedPreferencesAsync().getString(key);
  static Future<void> Function(String) write =
      (v) => SharedPreferencesAsync().setString(key, v);

  /// The marks in a stored value: a list of marks, or one mark (before
  /// V8). Anything unreadable is left out.
  static List<AdviceMark> marksOf(String? raw) {
    if (raw == null) return const [];
    try {
      final j = jsonDecode(raw);
      final items = j is List ? j : [j];
      return [
        for (final i in items)
          ?AdviceMark.fromJson(i)
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Keeps what Today saw now ([nextAdviceMark], against the mark kept for
  /// the same day) and returns the start before the last move by a new
  /// forecast, or null. Never throws: a line on Today must not stop the
  /// screen.
  static Future<DateTime?> note(AdviceMark now) async {
    try {
      final raw = await read();
      final kept = marksOf(raw);
      final old = kept.where((m) => m.day == now.day).firstOrNull;
      final next = nextAdviceMark(old, now);
      final marks = [
        next,
        ...kept.where((m) => m.day != now.day),
      ].take(maxMarks);
      final text = jsonEncode([for (final m in marks) m.toJson()]);
      if (text != raw) await write(text);
      return next.shiftedFrom(now);
    } catch (_) {
      return null;
    }
  }
}
