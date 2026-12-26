import 'dart:convert';

import 'day_plan.dart' show PlannedRun;

// wijziging (N8 in internal notes,
// "Wijzigingen met tijd en reden, alleen in de app"; werklijst-later
// §2): when today's advised start for the appliance Today leads with
// moves because a new forecast came in, Today says so in one quiet line:
// "Nieuw weerbericht: de start is nu 13:00 (was 09:40)". Never as a
// message (V19 in succesvolle-apps-lessen-2026-11.md stays "niet").
//
// The reason is only named when the app can see it: the forecast the
// plan came from was fetched again ([AdviceMark.fetchedMs] differs) and
// nothing else that feeds the plan changed (the settings, [inputs]). A
// change after a change of settings, or without a new forecast, is not
// shown at all: then there is no reason the app can name (N8: "alleen
// als de voorspellingsgegevens hem echt laten zien").

/// The smallest move worth a line. The same slack as "Vaste zon"
/// (kernflow B5, core/nudge_budget.dart [steadyWindow]): windows that
/// start within an hour of each other count as the same there.
const kAdviceShiftMin = Duration(minutes: 60);

/// What Today saw last for one day: the appliance it led with, the start
/// the plan gave, the forecast's fetch time and the settings' fingerprint
/// ([settingsPrint]); [wasMs] the start before the last move, when a
/// new forecast moved it (else null).
///
/// Ronde 5, groep V (V2): [baseMs] the start before new forecasts moved
/// it by less than [kAdviceShiftMin] each time, so moves that add up to
/// an hour or more (09:40, 10:20, 11:00) still get their line.
class AdviceMark {
  /// 'yyyy-mm-dd' on the town's clock.
  final String day;
  final String applianceId;
  final int startMs;
  final int? fetchedMs;
  final String inputs;
  final int? wasMs;
  final int? baseMs;

  const AdviceMark({
    required this.day,
    required this.applianceId,
    required this.startMs,
    required this.fetchedMs,
    required this.inputs,
    this.wasMs,
    this.baseMs,
  });

  Map<String, dynamic> toJson() => {
        'd': day,
        'a': applianceId,
        's': startMs,
        if (fetchedMs != null) 'f': fetchedMs,
        'k': inputs,
        if (wasMs != null) 'w': wasMs,
        if (baseMs != null) 'b': baseMs,
      };

  /// Null for anything that is not such a mark.
  static AdviceMark? fromJson(Object? j) {
    if (j is! Map) return null;
    final d = j['d'], a = j['a'], s = j['s'], f = j['f'], k = j['k'];
    final w = j['w'], b = j['b'];
    if (d is! String || a is! String || s is! int || k is! String) {
      return null;
    }
    if ((f != null && f is! int) ||
        (w != null && w is! int) ||
        (b != null && b is! int)) {
      return null;
    }
    return AdviceMark(
        day: d,
        applianceId: a,
        startMs: s,
        fetchedMs: f as int?,
        inputs: k,
        wasMs: w as int?,
        baseMs: b as int?);
  }

  /// The start before the move, when [now] is still the advice that move
  /// gave; else null.
  DateTime? shiftedFrom(AdviceMark now) {
    final w = wasMs;
    if (w == null ||
        now.day != day ||
        now.applianceId != applianceId ||
        now.startMs != startMs ||
        now.inputs != inputs) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(w, isUtc: true);
  }
}

/// The mark to keep after Today saw [now], with [old] the one kept
/// before. A new day, another appliance or other settings start afresh
/// (no line). The same start keeps the move it had. Another start with a
/// new forecast, at least [kAdviceShiftMin] away from the start before
/// the forecasts began to move it ([AdviceMark.baseMs], else the last
/// start), is a move; a smaller one keeps that start to compare with
/// (V2: small moves that add up). Any other change forgets the old move.
AdviceMark nextAdviceMark(AdviceMark? old, AdviceMark now) {
  AdviceMark fresh({int? was, int? base}) => AdviceMark(
      day: now.day,
      applianceId: now.applianceId,
      startMs: now.startMs,
      fetchedMs: now.fetchedMs,
      inputs: now.inputs,
      wasMs: was,
      baseMs: base);
  if (old == null ||
      old.day != now.day ||
      old.applianceId != now.applianceId ||
      old.inputs != now.inputs) {
    return fresh();
  }
  if (old.startMs == now.startMs) {
    return fresh(was: old.wasMs, base: old.baseMs);
  }
  final newForecast = now.fetchedMs != null && now.fetchedMs != old.fetchedMs;
  if (!newForecast) return fresh();
  final from = old.baseMs ?? old.startMs;
  // Back where it was before the small moves: nothing moved.
  if (from == now.startMs) return fresh();
  final far = (now.startMs - from).abs() >= kAdviceShiftMin.inMilliseconds;
  return far ? fresh(was: from) : fresh(base: from);
}

/// A short fingerprint of the settings' JSON (FNV-1a, 32 bits): equal
/// settings give the same text on every run of the app (Dart's own
/// String.hashCode is not promised to).
String settingsPrint(Map<String, dynamic> json) {
  var h = 0x811c9dc5;
  for (final b in utf8.encode(jsonEncode(json))) {
    h ^= b;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h.toRadixString(16);
}

/// The build of this app: another version may plan the same day otherwise.
const _appBuild = String.fromEnvironment('FLUTTER_BUILD_NUMBER');

/// [AdviceMark.inputs]: everything but the forecast that feeds the plan,
/// the settings ([json]) and the [build] of the app. Without the build, the
/// first forecast after an app update got the blame for a start that the
/// new version moved ("Nieuw weerbericht: de start is nu 13:00").
String adviceInputs(Map<String, dynamic> json, {String build = _appBuild}) =>
    '$build|${settingsPrint(json)}';

/// The run the line is about: of [runs] (today's sun plan), the one with
/// the head's appliance [actId], or without a head the one run still to
/// start. Never a run in [settled] (started, "Vandaag niet", "Al gedaan")
/// or one whose start is not after [nowUtc].
PlannedRun? shiftLead(List<PlannedRun> runs,
    {required Set<String> settled,
    required DateTime nowUtc,
    String? actId}) {
  final open = [
    for (final r in runs)
      if (!settled.contains(r.appliance.id) && r.startUtc.isAfter(nowUtc)) r
  ];
  if (actId == null) return open.length == 1 ? open.first : null;
  return open.where((r) => r.appliance.id == actId).firstOrNull;
}
