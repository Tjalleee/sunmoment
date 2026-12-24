import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/day_inputs.dart';
import '../core/day_plan.dart';
import '../core/flex_load.dart' show FlexAdvice;
import '../core/place_clock.dart';
import '../data/settings.dart';

/// Ronde 6, groep AC (V13): what the app advised for today and tomorrow
/// ([PlanAnchor]), on this phone only (not in the backup: it says nothing
/// after tomorrow). Today, the messages and the widget load it before
/// they plan ([load], into [keptPlanAnchors]), so they keep the same
/// window and starts while a new forecast does not make others clearly
/// better; and keep what they planned ([remember]).
class PlanAnchorStore {
  static const key = 'plan_anchor_v1';

  /// The most days kept: today and tomorrow.
  static const maxDays = 2;

  static Future<String?> Function() read =
      () => SharedPreferencesAsync().getString(key);
  static Future<void> Function(String) write =
      (v) => SharedPreferencesAsync().setString(key, v);

  /// The anchors in a stored value, per day. Anything unreadable is left
  /// out.
  static Map<String, PlanAnchor> anchorsOf(String? raw) {
    if (raw == null) return const {};
    try {
      final j = jsonDecode(raw);
      if (j is! List) return const {};
      final out = <String, PlanAnchor>{};
      for (final e in j) {
        if (e is! Map) continue;
        final d = e['d'], ws = e['ws'], we = e['we'], r = e['r'];
        final cf = e['cf'], ct = e['ct'];
        final car = cf is int && ct is int && ct > cf
            ? (
                fromUtc: DateTime.fromMillisecondsSinceEpoch(cf, isUtc: true),
                toUtc: DateTime.fromMillisecondsSinceEpoch(ct, isUtc: true)
              )
            : null;
        // A grey day keeps no window, only its moments.
        if (d is! String || (ws == null) != (we == null)) continue;
        if (ws != null && (ws is! int || we is! int || we <= ws)) continue;
        final starts = <String, DateTime>{};
        if (r is Map) {
          for (final x in r.entries) {
            if (x.key is String && x.value is int) {
              starts[x.key as String] = DateTime.fromMillisecondsSinceEpoch(
                  x.value as int,
                  isUtc: true);
            }
          }
        }
        if (ws == null && starts.isEmpty && car == null) continue;
        out[d] = PlanAnchor(
            windowStartUtc: ws == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(ws as int, isUtc: true),
            windowEndUtc: we == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(we as int, isUtc: true),
            starts: starts,
            car: car);
      }
      return out;
    } catch (_) {
      return const {};
    }
  }

  static String _encode(Map<String, PlanAnchor> anchors) => jsonEncode([
        for (final e in anchors.entries)
          {
            'd': e.key,
            if (e.value.windowStartUtc case final ws?)
              'ws': ws.millisecondsSinceEpoch,
            if (e.value.windowEndUtc case final we?)
              'we': we.millisecondsSinceEpoch,
            'r': {
              for (final r in e.value.starts.entries)
                r.key: r.value.millisecondsSinceEpoch
            },
            if (e.value.car case final c?) ...{
              'cf': c.fromUtc.millisecondsSinceEpoch,
              'ct': c.toUtc.millisecondsSinceEpoch,
            },
          }
      ]);

  /// Reads the kept anchors into [keptPlanAnchors] (the days before
  /// today left out). Never throws: without them the plan is made afresh.
  static Future<void> load() async {
    try {
      final today = isoDay(placeNow());
      final all = anchorsOf(await read());
      keptPlanAnchors = {
        for (final e in all.entries)
          if (e.key.compareTo(today) >= 0) e.key: e.value
      };
    } catch (_) {
      keptPlanAnchors = const {};
    }
  }

  /// Keeps what [days] (from today on, [planDays] or [planDay]) advise for
  /// today and tomorrow, in [keptPlanAnchors] and on the phone. A day
  /// without a forecast, or one that advises nothing, keeps nothing (its
  /// anchor goes). [cars]: the car's window advised per day (local date;
  /// null: none); a day not in it keeps the car's window it had.
  /// Never throws.
  static Future<void> remember(Settings s, List<DayInputs> days,
      {Map<DateTime, FlexAdvice?> cars = const {}}) async {
    try {
      if (!sticksToAdvice(s)) return;
      final today = isoDay(placeNow());
      final next = <String, PlanAnchor>{
        for (final e in keptPlanAnchors.entries)
          if (e.key.compareTo(today) >= 0) e.key: e.value
      };
      for (final d in days) {
        final day = isoDay(d.day);
        if (day.compareTo(today) < 0) continue;
        final c = cars.containsKey(d.day)
            ? switch (cars[d.day]) {
                final FlexAdvice ev => (fromUtc: ev.fromUtc, toUtc: ev.toUtc),
                null => null,
              }
            : next[day]?.car;
        final plan = d.hasForecast ? PlanAnchor.of(d.plan) : null;
        final a = plan?.withCar(c) ??
            (d.hasForecast && c != null ? PlanAnchor(car: c) : null);
        if (a == null) {
          next.remove(day);
        } else {
          next[day] = a;
        }
      }
      final keys = next.keys.toList()..sort();
      final kept = {for (final k in keys.take(maxDays)) k: next[k]!};
      keptPlanAnchors = kept;
      final text = _encode(kept);
      if (text != await read()) await write(text);
    } catch (_) {
      // A plan that is not kept is made afresh next time.
    }
  }
}
