import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/day_inputs.dart';
import '../core/day_plan.dart';
import '../core/nudge_budget.dart';
import '../core/place_clock.dart';
import '../core/pv_system.dart';
import '../core/week_ahead.dart';
import '../data/settings.dart';
import '../feedback/morning_why.dart';
import '../l10n/strings.dart';
import 'notifications.dart';
import 'nudge_log.dart';
import 'scheduler/common.dart' show morningCarLine, withSteadyOpener;
import 'scheduler/message_policy.dart' show eveningOutOfReach, startNudgeFor;

/// iOS (internal notes, 2c) and, as a safety net, Android (R11B, review 11,
/// #3). iOS has no exact background moment for an app: a background
/// refresh comes when iOS decides, maybe not for days. On Android a
/// strict maker's battery saver can stop the background tasks for days;
/// messages already set survive that. (A forced stop in the phone's
/// settings wipes both, the tasks and the messages set, until the app is
/// opened again: Android cancels every alarm of a stopped app. A restart
/// of the phone keeps both: WorkManager and the notification plugin's boot
/// receiver set them again. Logic cycle 2, round 2.)
/// So whenever the app runs (opened, or a background refresh), it sets the
/// morning messages of the days after the next one ahead, and replaces
/// them at the next run. The next morning message itself stays the
/// regular one (scheduler.dart).
///
/// A message whose forecast will be older than [aheadFreshFor] when it
/// comes says no times: "Vandaag misschien zon" + "Open SunMoment voor
/// het plan van vandaag". Only days the user's rhythm would pick
/// ([worthNudge], the same budget as the regular messages), with a plan in
/// the sun; not on quiet days, not after the trial, not without panels
/// (the plan is then on the price, and exchange prices are published a
/// day ahead only, so for the days after the next one there are no
/// prices yet to set a message on).

/// How old a forecast may be for a message with times in it, counted from
/// when it was fetched.
const aheadFreshFor = Duration(hours: 30);

/// Update 2 (u2msg, D3): how far a world pack's model run may lie before
/// a message with times, on top of [aheadFreshFor]: the normal age of a
/// pack when it is fetched. Packs are uploaded at about 12Z (06Z run) and
/// 21Z (12Z run, weer.yml), so the newest one is up to about 24 h past
/// its run; 18 h on top gives 48 h. C41 counted the 30 h from the run, so
/// an ordinary pack fetched in the morning lost that evening's message and
/// the next morning's times (Tokyo, Sydney, every iPhone). A pack that
/// was already old when fetched still loses its times soon: from 48 h
/// after its run, never 30 h after the fetch.
const aheadRunLag = Duration(hours: 18);

/// Update 2 (u2msg, D3): whether a message at [atUtc] would carry times
/// from a forecast that is too old by then. Two limits, both must hold:
/// [aheadFreshFor] since it was fetched ([fetchedUtc]; a pack already
/// stale when fetched counts from its run there, data/world_weather.dart
/// forecastStamp), and [aheadFreshFor] + [aheadRunLag] since the model
/// run ([runUtc], world packs only; null for the stations). Without a
/// known fetch: never too old. One rule for the morning, the evening, the
/// start message and the messages set ahead.
bool forecastTooOldAt(DateTime atUtc,
    {required DateTime? fetchedUtc, DateTime? runUtc}) {
  if (fetchedUtc != null && atUtc.difference(fetchedUtc) > aheadFreshFor) {
    return true;
  }
  return runUtc != null &&
      atUtc.difference(runUtc) > aheadFreshFor + aheadRunLag;
}

/// The messages to set ahead, seen at [now] (the roof's clock), for the
/// days from [firstDay] on (the day after the next regular message), at
/// most [aheadMaxDays] days after today. [nudgedBefore] gives the nudged
/// days in the six days before a day, as [NudgeLog.countBefore] (the days
/// chosen here are added to it).
@visibleForTesting
List<AheadMessage> aheadMessages(
  Settings s,
  Map<DateTime, List<WeatherStep>> byDay,
  WeekOutlook week, {
  required DateTime now,
  required DateTime firstDay,
  required DateTime fetchedUtc,
  DateTime? runUtc,
  required DateTime? lockAtUtc,
  required Map<String, int> nudgedBefore,
  Map<DateTime, MorningWhy>? decided,
  Set<String> nudgedDays = const {},
  Map<DateTime, DateTime>? plannedAt,
  DateTime? eveningFrom,
  String? steadyStreak,
}) {
  // Kernflow KE (B4, §4): "De avond ervoor" sets no mornings ahead,
  // except on a day its timer cannot reach from the evening: then that
  // day's message comes in the morning, as on Android
  // ([eveningOutOfReach]).
  final eveningOnly =
      !s.morningNotification && s.notifyWhen == NotifyWhen.evening;
  if (!s.morningNotification && !eveningOnly) return const [];
  // Kernflow B9 (§3.6): after "Klopt", no daily message.
  if (s.timingQuiet) return const [];
  // No panels (on the grid): the plan is on the price.
  if (!s.hasPanels && s.offGrid == null) return const [];
  // Review 5, §2.13 (r5-e): what was decided per day, for "Melding komt
  // niet?" (feedback/morning_why.dart); a planned day is [MorningWhy.planned].
  void why(DateTime day, MorningWhy w) => decided?[day] = w;
  // Update 1 (u1msg, C9): "Op het moment zelf": each day's message is its
  // start message ([startNudgeFor]), at the start; the morning message
  // only on a day without a run still to start, as on Android.
  final moment = s.notifyWhen == NotifyWhen.moment;
  final nowUtc = placeToUtc(now);
  final today = DateTime(now.year, now.month, now.day);
  final first = DateTime(firstDay.year, firstDay.month, firstDay.day);
  final out = <AheadMessage>[];
  // a25fix4 (background-2): Kernflow B5 (§4, "Vaste zon") for the days set
  // ahead too, as [_nudgeAllowed] does for the regular message: one
  // message per streak of the same sunny window, then quiet until the
  // window changes; the streak a chosen day starts counts for the days
  // after it. Not with "Elke zonnige dag" (a message every sunny day).
  var stored = steadyStreak;
  final steadyOn = s.nudgeRhythm != NudgeRhythm.every;
  for (var index = 1; index <= aheadMaxDays; index++) {
    final day = DateTime(today.year, today.month, today.day + index);
    if (day.isBefore(first)) continue;
    if (s.quietOn(day)) {
      why(day, MorningWhy.quiet);
      continue;
    }
    final notifyUtc = placeDateUtc(day.year, day.month, day.day, s.notifyHour, s.notifyMinute);
    // The earliest message this day can get: with "De avond ervoor" the
    // evening before, else the morning. A later message for it is checked
    // against the trial's end where it is planned.
    final firstUtc = eveningOnly
        ? (() {
            final before = DateTime(day.year, day.month, day.day - 1);
            return placeDateUtc(before.year, before.month, before.day,
                s.eveningHour, s.eveningMinute);
          })()
        : notifyUtc;
    if (lockAtUtc != null && !firstUtc.isBefore(lockAtUtc)) {
      for (var d = day;
          !d.isAfter(DateTime(today.year, today.month, today.day + aheadMaxDays));
          d = DateTime(d.year, d.month, d.day + 1)) {
        // A quiet day stays quiet, whatever the trial.
        why(d, s.quietOn(d) ? MorningWhy.quiet : MorningWhy.trialOver);
      }
      break;
    }
    final inputs = planDay(s, byDay, day);
    if (!inputs.hasForecast) {
      why(day, MorningWhy.noForecast);
      continue;
    }
    final plan = inputs.plan;
    if (plan.verdict == DayVerdict.weinigZon ||
        plan.windowStartUtc == null ||
        plan.runs.isEmpty) {
      why(day, MorningWhy.noGoodMoment);
      continue;
    }
    // Update 2 (u2msg, D10): "De avond ervoor": the evening message about
    // this day is set ahead too, from the evening [eveningFrom] on (the
    // one after the regular evening message). Before, nothing was set
    // ahead, and without background runs (Low Power Mode, a strict
    // battery saver) one evening message came per app opening.
    final evening = eveningOnly && !eveningOutOfReach(s, plan, day);
    final delivery = DateTime(day.year, day.month, day.day - 1);
    // P046-2 (honderd perspectieven): the regular evening message speaks
    // for this day and records it ([_scheduleEvening]); "the morning
    // message is off" here overwrote its "planned".
    if (evening && (eveningFrom == null || delivery.isBefore(eveningFrom))) {
      continue;
    }
    final chosenBefore = out
        .where((m) =>
            m.day.isBefore(day) &&
            !m.day.isBefore(DateTime(day.year, day.month, day.day - 6)))
        .length;
    // A day the regular plan already counted (update 1, u1msg: the next
    // day of "Op het moment zelf") keeps its message.
    final counted = nudgedDays.contains(isoDay(day));
    if (!counted &&
        steadyOn &&
        steadyQuiet(week, index, stored: stored, today: isoDay(day)) &&
        !steadyEnds(week, index, stored: stored, today: isoDay(day))) {
      why(day, MorningWhy.steady);
      continue;
    }
    if (!counted &&
        !worthNudge(week, index,
            perWeek: s.nudgeRhythm.perWeek,
            nudgedLastSixDays:
                (nudgedBefore[isoDay(day)] ?? 0) + chosenBefore)) {
      why(day, MorningWhy.rhythm);
      continue;
    }
    // The streak this day starts, as [_nudgeAllowed] stores it; and the
    // streak's closing day says "Morgen minder zon." first.
    final closing = steadyOn &&
        steadyEnds(week, index, stored: stored, today: isoDay(day));
    final window = counted ? null : steadyWindow(week, index);
    final streak = window == null ? null : '${isoDay(day)}|$window';
    // P038-0: the first message of a quiet sunny streak says so.
    String open(String body) => streak != null && steadyOn && !closing
        ? withSteadyOpener(body, week, index)
        : body;
    // Kept for the vague message below: it starts no streak.
    final storedBefore = stored;
    // A day message (start or morning, with or without times) on the
    // streak's closing day says so first; the evening message is about
    // the day itself and keeps [open] only.
    String opener(String body) =>
        closing ? '${S.morgenMinderZon}${S.zinTussen}$body' : open(body);
    if (streak != null) stored = streak;
    if (evening) {
      final deliveryUtc = placeDateUtc(delivery.year, delivery.month,
          delivery.day, s.eveningHour, s.eveningMinute);
      if (lockAtUtc != null && !deliveryUtc.isBefore(lockAtUtc)) {
        why(day, MorningWhy.trialOver);
        continue;
      }
      // Never times from a forecast too old by then; no evening message
      // without them (the regular evening message does the same).
      final tooOld = forecastTooOldAt(deliveryUtc,
          fetchedUtc: fetchedUtc, runUtc: runUtc);
      final msg = tooOld
          ? null
          : buildEveningMessage(plan, deliveryUtc,
              greyAfter: week.grabDay(index) != null,
              unknownAll: timerUnknown(s));
      if (msg == null) {
        // P046-2: not "off": the evening message is on.
        why(day, tooOld ? MorningWhy.noForecast : MorningWhy.noGoodMoment);
        continue;
      }
      why(day, MorningWhy.planned);
      plannedAt?[day] = placeTime(deliveryUtc);
      out.add(AheadMessage(
          day: day,
          title: msg.title,
          body: open(msg.body),
          atUtc: deliveryUtc,
          evening: true,
          steady: streak));
      continue;
    }
    // Planned is set where a message is added: a start that falls back
    // to the morning message, or finds none, is not hidden behind it.
    final start = moment
        ? startNudgeFor(s, plan, day, nowUtc: nowUtc, lockAtUtc: lockAtUtc)
        : null;
    if (start != null &&
        !forecastTooOldAt(start.atUtc,
            fetchedUtc: fetchedUtc, runUtc: runUtc)) {
      why(day, MorningWhy.planned);
      plannedAt?[day] = placeTime(start.atUtc);
      out.add(AheadMessage(
          day: day,
          title: start.title,
          // Review r3: the start message is this day's message: the
          // streak's opener and closing line, as the morning message.
          body: opener(start.body),
          runs: [(id: start.run, timer: false, clock: false)],
          expiresUtc: start.untilUtc,
          atUtc: start.atUtc,
          steady: streak));
      continue;
    }
    // "De avond ervoor" with this day's message in the morning: the
    // check above was for the evening before.
    if (lockAtUtc != null && !notifyUtc.isBefore(lockAtUtc)) {
      why(day, MorningWhy.trialOver);
      continue;
    }
    if (!forecastTooOldAt(notifyUtc,
        fetchedUtc: fetchedUtc, runUtc: runUtc)) {
      final greyAfter = week.grabDay(index, nowUtc: notifyUtc) != null;
      final msg = buildMorningMessage(plan, notifyUtc,
          greyAfter: greyAfter,
          // c5pkg2 (concurrentie p2-B): the car's line, as on Android.
          carLine: greyAfter ? null : morningCarLine(s, inputs, notifyUtc),
          unknownIds: s.timerUnknownIds,
          unknownAll: timerUnknown(s));
      if (msg == null) {
        why(day, MorningWhy.noGoodMoment);
        continue;
      }
      final body = morningBodyWithPlan(msg.body, plan, notifyUtc,
          unknownIds: s.timerUnknownIds, unknownAll: timerUnknown(s));
      why(day, MorningWhy.planned);
      out.add(AheadMessage(
          day: day,
          title: msg.title,
          // a25fix4 (background-2): the streak's closing day, as the
          // regular message ([_scheduleMorning]).
          body: opener(body),
          runs: morningActionRuns(plan, notifyUtc,
              unknownIds: s.timerUnknownIds, unknownAll: timerUnknown(s)),
          // Over when the plan is (review 6, §1.5), as the regular one.
          expiresUtc: plan.doneByUtc,
          steady: streak));
    } else {
      // A message without times starts no steady streak: the user never
      // saw the times, so the days after must not stay quiet as "the
      // same sun" ([MorningWhy.steady]). It still counts for the rhythm:
      // it is a message all the same.
      stored = storedBefore;
      why(day, MorningWhy.planned);
      out.add(AheadMessage(
          day: day,
          title: S.vooruitTitel,
          body: opener(S.vooruitTekst),
          // It says "today": over at the end of that day, not still
          // there the evening or the day after.
          expiresUtc: _endOfDayUtc(day)));
    }
  }
  return out;
}

/// Sets the messages of [aheadMessages] (iOS and Android; not on other
/// platforms). Never fails: the regular messages are already set.
Future<void> planAhead(
  Settings s,
  Map<DateTime, List<WeatherStep>> byDay,
  DateTime now,
  WeekOutlook week, {
  required DateTime firstDay,
  required DateTime fetchedUtc,
  DateTime? runUtc,
  required DateTime? lockAtUtc,
  DateTime? eveningFrom,
}) async {
  if (defaultTargetPlatform != TargetPlatform.iOS &&
      defaultTargetPlatform != TargetPlatform.android) {
    return;
  }
  final today = DateTime(now.year, now.month, now.day);
  // Read once for the week, not twice a day (the same days either way).
  final log = await NudgeLog.snapshot();
  final nudged = <String, int>{
    for (var i = 1; i <= aheadMaxDays; i++)
      isoDay(DateTime(today.year, today.month, today.day + i)):
          NudgeLog.countBeforeIn(
              log, DateTime(today.year, today.month, today.day + i)),
  };
  final decided = <DateTime, MorningWhy>{};
  final plannedAt = <DateTime, DateTime>{};
  final nudgedDays = <String>{
    for (var i = 1; i <= aheadMaxDays; i++)
      if (log.contains(isoDay(DateTime(today.year, today.month, today.day + i))))
        isoDay(DateTime(today.year, today.month, today.day + i)),
  };
  final messages0 = aheadMessages(s, byDay, week,
      now: now,
      firstDay: firstDay,
      fetchedUtc: fetchedUtc,
      runUtc: runUtc,
      lockAtUtc: lockAtUtc,
      nudgedBefore: nudged,
      decided: decided,
      nudgedDays: nudgedDays,
      plannedAt: plannedAt,
      eveningFrom: eveningFrom,
      steadyStreak: await NudgeLog.steadyStreak());
  // a25fix4 (background-1): "Tik hierop of open de app …" on the message
  // set ahead that is the last before the messages go quiet by
  // themselves, counted with the messages before it ([withLastBeforeQuiet]
  // for the regular ones).
  final last = await NudgeLog.lastBeforeQuietAmong({
    for (final m in messages0)
      isoDay(m.day): placeTime(m.atUtc ??
          placeDateUtc(m.day.year, m.day.month, m.day.day,
              s.notifyHour, s.notifyMinute)),
  });
  final messages = [
    for (final m in messages0)
      isoDay(m.day) == last ? m.withBody('${m.body}\n${S.laatsteVoorStil}') : m,
  ];
  final set = await scheduleAheadMessages(messages,
      hour: s.notifyHour, minute: s.notifyMinute);
  // a25fix4 (background-1): the record of what was set ahead, so the
  // ones that came count as messages ([AheadLog.countCame]).
  // A start message has its own moment ([AheadMessage.atUtc]); a morning
  // one goes at the message time.
  final startDays = {
    for (final m in messages)
      if (!m.evening && m.atUtc != null) isoDay(m.day)
  };
  await AheadLog.keep([
    for (final m in set)
      (
        day: isoDay(m.day),
        kind: m.evening
            ? aheadEvening
            : startDays.contains(isoDay(m.day))
                ? aheadStart
                : aheadMorning,
        atUtc: m.atUtc!,
        steady: m.steady,
      ),
  ], today: today);
  await recordAhead(s, decided, plannedAt: plannedAt);
  await keepStartsAhead(messages, today: today, firstDay: firstDay);
}

/// Update 1 (u1msg, C9): the start messages set ahead, per day
/// ('yyyy-mm-dd' → UTC moment), so the day itself knows its start message
/// came ([cameAheadOn]) and sends no second one, nor a morning message.
const startAheadKey = 'start_ahead_v1';

/// Keeps the start messages among [messages] under [startAheadKey]: the
/// days from [firstDay] on are replaced, earlier days from [today] on
/// stay, older ones go. Update 2 (u2msg, D5): an earlier day stays only
/// when its moment has come; one still ahead was just taken away with the
/// waiting messages ([scheduleAheadMessages]) and never comes, so it must
/// not read as "came" once its time passes ([cameAheadOn]).
@visibleForTesting
Future<void> keepStartsAhead(List<AheadMessage> messages,
    {required DateTime today, required DateTime firstDay}) async {
  try {
    final prefs = SharedPreferencesAsync();
    final raw = await prefs.getString(startAheadKey);
    // A broken value must not block the new one: read it as empty.
    Map<String, dynamic> old = const {};
    if (raw != null) {
      try {
        final v = jsonDecode(raw);
        if (v is Map<String, dynamic>) old = v;
      } catch (_) {}
    }
    final from = isoDay(firstDay), since = isoDay(today);
    final nowUtc = utcNow();
    bool came(Object? v) {
      final at = v is String ? DateTime.tryParse(v) : null;
      return at != null && !at.isAfter(nowUtc);
    }

    final kept = <String, String>{
      for (final e in old.entries)
        if (e.value is String &&
            e.key.compareTo(since) >= 0 &&
            e.key.compareTo(from) < 0 &&
            came(e.value))
          e.key: e.value as String,
      for (final m in messages)
        if (m.atUtc != null && !m.evening)
          isoDay(m.day): m.atUtc!.toUtc().toIso8601String(),
    };
    if (kept.isEmpty) {
      await prefs.remove(startAheadKey);
    } else {
      await prefs.setString(startAheadKey, jsonEncode(kept));
    }
  } catch (_) {
    // Only a guard against a second message; without it as before.
  }
}

/// Update 2 (u2msg, D5): whether a start message set ahead for [day] is
/// on record (due or still to come): that day was chosen for a message
/// by the rhythm, so it counts as a day with a message
/// ([NudgeLog.has]) for the start message planned on the day itself.
Future<bool> startAheadSetFor(DateTime day) async {
  try {
    final raw = await SharedPreferencesAsync().getString(startAheadKey);
    if (raw == null) return false;
    return (jsonDecode(raw) as Map<String, dynamic>)[isoDay(day)] is String;
  } catch (_) {
    return false;
  }
}

/// Update 2 (u2msg, low of D5): drops the start messages set ahead whose
/// moment is still to come: they were just taken away (the messages went
/// quiet by themselves, the phone is in another zone) and never come.
Future<void> dropFutureStartsAhead() async {
  try {
    final prefs = SharedPreferencesAsync();
    final raw = await prefs.getString(startAheadKey);
    if (raw == null) return;
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {}
    if (decoded is! Map<String, dynamic>) {
      await prefs.remove(startAheadKey);
      return;
    }
    final nowUtc = utcNow();
    final kept = <String, String>{
      for (final e in decoded.entries)
        if (e.value is String &&
            !(DateTime.tryParse(e.value as String)?.isAfter(nowUtc) ?? true))
          e.key: e.value as String,
    };
    if (kept.isEmpty) {
      await prefs.remove(startAheadKey);
    } else {
      await prefs.setString(startAheadKey, jsonEncode(kept));
    }
  } catch (_) {
    // Only a guard against a second message.
  }
}

/// Whether a start message set ahead for [day] was due by now.
Future<bool> cameAheadOn(DateTime day) async {
  try {
    final raw = await SharedPreferencesAsync().getString(startAheadKey);
    if (raw == null) return false;
    final v = (jsonDecode(raw) as Map<String, dynamic>)[isoDay(day)];
    final at = v is String ? DateTime.tryParse(v) : null;
    return at != null && !at.isAfter(utcNow());
  } catch (_) {
    return false;
  }
}

/// Review 5, §2.13 (r5-e): records the mornings set ahead (and why the
/// other days have none) in [MorningWhyLog], as the regular scheduler does
/// for the next morning. Without it, a few days without opening the app
/// read as "kwam niet" and the missed-morning card is a false alarm. A
/// planned day gets its message time (the roof's clock); its time passed
/// and iOS no longer holding it reads as sent.
@visibleForTesting
Future<void> recordAhead(Settings s, Map<DateTime, MorningWhy> decided,
        {Map<DateTime, DateTime> plannedAt = const {}}) =>
    MorningWhyLog.recordAll({
      for (final e in decided.entries)
        e.key: (
          why: e.value,
          at: e.value == MorningWhy.planned
              ? plannedAt[e.key] ??
                  DateTime(e.key.year, e.key.month, e.key.day, s.notifyHour,
                      s.notifyMinute)
              : null
        ),
    });

/// The end of [day] on the place's clock (its next midnight), in UTC.
DateTime _endOfDayUtc(DateTime day) {
  final next = DateTime(day.year, day.month, day.day + 1);
  return placeDateUtc(next.year, next.month, next.day);
}
