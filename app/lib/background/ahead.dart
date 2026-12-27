import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/day_inputs.dart';
import '../core/day_plan.dart';
import '../core/nudge_budget.dart';
import '../core/place_clock.dart';
import '../core/price_plan.dart';
import '../core/pv_system.dart';
import '../core/week_ahead.dart';
import '../data/settings.dart';
import '../feedback/morning_why.dart';
import '../l10n/strings.dart';
import 'notifications.dart';
import 'nudge_log.dart';
import 'scheduler/common.dart' show morningCarLine, noSunPlan, withSteadyOpener;
import 'scheduler/message_policy.dart'
    show
        cheapNowFor,
        cheapNowOn,
        eveningOutOfReach,
        priceMorningMessageFor,
        quietKeepsNightFree,
        springMessagePossible,
        startNudgeFor;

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
/// the sun; not on quiet days, not after the trial. Where the plan is on the
/// price: only with fixed cheap hours (exchange prices are published a day
/// ahead only, so for the days after the next one there are none yet to
/// set a message on).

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
  // The plan is on the price ([noSunPlan]: no panels, or exporting pays
  // more than own use): never a message about the sun, but one on the
  // fixed cheap hours, which are known days ahead.
  if (noSunPlan(s)) {
    // Hourly prices are published a day ahead: nothing true to say yet.
    if (s.dynamicContract || s.tariffSchedule == null) return const [];
    if (s.notifyWhen == NotifyWhen.moment && cheapNowOn(s)) {
      return _cheapNowAhead(s,
          now: now,
          lockAtUtc: lockAtUtc,
          decided: decided,
          plannedAt: plannedAt);
    }
    if (eveningOnly) {
      return _priceEveningsAhead(s,
          now: now,
          eveningFrom: eveningFrom,
          lockAtUtc: lockAtUtc,
          nudgedBefore: nudgedBefore,
          nudgedDays: nudgedDays,
          decided: decided,
          plannedAt: plannedAt);
    }
    return _priceMessagesAhead(s,
        now: now,
        firstDay: firstDay,
        lockAtUtc: lockAtUtc,
        nudgedBefore: nudgedBefore,
        nudgedDays: nudgedDays,
        decided: decided,
        plannedAt: plannedAt);
  }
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
              unknownAll: timerUnknown(s),
              byHand: handStartsFor(s, plan, day, fromUtc: deliveryUtc)
                  .isNotEmpty);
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
      final leave =
          msg == null ? buildLeaveMessage(s, plan, day, notifyUtc) : null;
      if (leave != null) {
        why(day, MorningWhy.planned);
        out.add(AheadMessage(
            day: day,
            title: leave.title,
            body: opener(leave.body),
            expiresUtc: plan.windowStartUtc,
            steady: streak));
        continue;
      }
      if (msg == null) {
        why(day, MorningWhy.noGoodMoment);
        continue;
      }
      final body = morningBodyWithPlan(msg.body, plan, notifyUtc,
          unknownIds: s.timerUnknownIds,
          unknownAll: timerUnknown(s),
          byHand: handStartsFor(s, plan, day, fromUtc: notifyUtc));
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

/// The morning messages on the price ([buildPriceMorningMessage]) set
/// ahead, as the regular one (_schedulePriceMorning), on the fixed cheap
/// hours. The same rhythm as [priceNudgeAllowed], with the days chosen
/// here counted too.
List<AheadMessage> _priceMessagesAhead(
  Settings s, {
  required DateTime now,
  required DateTime firstDay,
  required DateTime? lockAtUtc,
  required Map<String, int> nudgedBefore,
  required Set<String> nudgedDays,
  Map<DateTime, MorningWhy>? decided,
  Map<DateTime, DateTime>? plannedAt,
}) {
  final perWeek = s.nudgeRhythm.perWeek;
  final unknownAll = timerUnknown(s);
  final chosen = {...nudgedDays};
  final out = <AheadMessage>[];
  for (var index = 1; index <= aheadMaxDays; index++) {
    final day = DateTime(now.year, now.month, now.day + index);
    if (day.isBefore(DateTime(firstDay.year, firstDay.month, firstDay.day))) {
      continue;
    }
    void why(MorningWhy w) => decided?[day] = w;
    if (s.quietOn(day)) {
      why(MorningWhy.quiet);
      continue;
    }
    final notifyUtc = placeDateUtc(
        day.year, day.month, day.day, s.notifyHour, s.notifyMinute);
    // As that morning sees it: some grid hours hold for a season only.
    final (:price, :plan, :atUtc) = priceMorningPlan(
        s,
        notifyUtc,
        (at) => withClock(
            Clock.fixed(at),
            () => s.tariffSchedule == null
                ? null
                : pricePlan(s, day, nowUtc: at, isToday: true)));
    if (lockAtUtc != null && !atUtc.isBefore(lockAtUtc)) {
      why(MorningWhy.trialOver);
      continue;
    }
    final msg = plan == null
        ? null
        : priceMorningMessageFor(s, price!, plan, atUtc);
    if (msg == null) {
      why(MorningWhy.noGoodMoment);
      continue;
    }
    if (!_priceRhythm(day, perWeek, nudgedBefore, chosen, out)) {
      why(MorningWhy.rhythm);
      continue;
    }
    chosen.add(isoDay(day));
    why(MorningWhy.planned);
    // At the message time, or later the same day when the timer reaches
    // the cheap hours only then.
    final later = atUtc == notifyUtc ? null : atUtc;
    if (later != null) plannedAt?[day] = placeTime(later);
    out.add(AheadMessage(
        day: day,
        title: msg.title,
        body: morningBodyWithPlan(msg.body, plan!, atUtc,
            unknownIds: s.timerUnknownIds, unknownAll: unknownAll),
        runs: morningActionRuns(plan, atUtc,
            unknownIds: s.timerUnknownIds, unknownAll: unknownAll),
        expiresUtc: plan.windowEndUtc,
        atUtc: later));
  }
  return out;
}

/// The rule of [priceNudgeAllowed] for a [day] ahead: [chosen] are the days
/// with a message, [out] the ones chosen here.
bool _priceRhythm(DateTime day, int perWeek, Map<String, int> nudgedBefore,
    Set<String> chosen, List<AheadMessage> out) {
  if (perWeek >= 7 || chosen.contains(isoDay(day))) return true;
  DateTime back(int i) => DateTime(day.year, day.month, day.day - i);
  final before = (nudgedBefore[isoDay(day)] ?? 0) +
      out.where((m) => !m.day.isBefore(back(6))).length;
  return before < perWeek &&
      ![for (var i = 1; i < 7 ~/ perWeek; i++) isoDay(back(i))]
          .any(chosen.contains);
}

/// "Op het moment zelf" on the price: "Nu goedkoop" ([cheapNowFor]) for
/// the days after today, as the morning run of each day would set it. The
/// regular one is about today only.
List<AheadMessage> _cheapNowAhead(
  Settings s, {
  required DateTime now,
  required DateTime? lockAtUtc,
  Map<DateTime, MorningWhy>? decided,
  Map<DateTime, DateTime>? plannedAt,
}) {
  final out = <AheadMessage>[];
  for (var index = 1; index <= aheadMaxDays; index++) {
    final day = DateTime(now.year, now.month, now.day + index);
    final fromUtc = placeDateUtc(day.year, day.month, day.day, 5, 15);
    // Some grid hours hold for a season only.
    final msg = withClock(Clock.fixed(fromUtc),
        () => cheapNowFor(s, day, nowUtc: fromUtc, lockAtUtc: lockAtUtc));
    if (msg == null) {
      decided?[day] = s.quietOn(day)
          ? MorningWhy.quiet
          : lockAtUtc != null && !fromUtc.isBefore(lockAtUtc)
              ? MorningWhy.trialOver
              : MorningWhy.noGoodMoment;
      continue;
    }
    decided?[day] = MorningWhy.planned;
    plannedAt?[day] = placeTime(msg.atUtc);
    out.add(AheadMessage(
        day: day,
        title: msg.title,
        body: msg.body,
        expiresUtc: msg.untilUtc,
        atUtc: msg.atUtc,
        cheapNow: true));
  }
  return out;
}

/// "De avond ervoor" on the price: the messages about a cheap night
/// ([buildPriceEveningMessage]) set ahead, as _schedulePriceEvening makes
/// them, from the evening [eveningFrom] on. The day of such a message is
/// its own evening.
List<AheadMessage> _priceEveningsAhead(
  Settings s, {
  required DateTime now,
  required DateTime? eveningFrom,
  required DateTime? lockAtUtc,
  required Map<String, int> nudgedBefore,
  required Set<String> nudgedDays,
  Map<DateTime, MorningWhy>? decided,
  Map<DateTime, DateTime>? plannedAt,
}) {
  if (quietKeepsNightFree(s)) return const [];
  final chosen = {...nudgedDays};
  final out = <AheadMessage>[];
  for (var index = 1; index <= aheadMaxDays; index++) {
    final day = DateTime(now.year, now.month, now.day + index);
    // The regular evening message speaks for the evenings before that.
    if (eveningFrom != null && day.isBefore(eveningFrom)) continue;
    void why(MorningWhy w) => decided?[day] = w;
    if (s.quietOn(day)) {
      why(MorningWhy.quiet);
      continue;
    }
    final atUtc = placeDateUtc(
        day.year, day.month, day.day, s.eveningHour, s.eveningMinute);
    if (lockAtUtc != null && !atUtc.isBefore(lockAtUtc)) {
      why(MorningWhy.trialOver);
      continue;
    }
    final msg = withClock(Clock.fixed(atUtc), () {
      final price = pricePlan(s, day, nowUtc: atUtc, isToday: true);
      return price == null || price.runs.isEmpty
          ? null
          : buildPriceEveningMessage(price, pricePlanAsDay(price, s), atUtc,
              unknownIds: s.timerUnknownIds, unknownAll: timerUnknown(s));
    });
    if (msg == null) {
      why(MorningWhy.noGoodMoment);
      continue;
    }
    if (!_priceRhythm(
        day, s.nudgeRhythm.perWeek, nudgedBefore, chosen, out)) {
      why(MorningWhy.rhythm);
      continue;
    }
    chosen.add(isoDay(day));
    why(MorningWhy.planned);
    plannedAt?[day] = placeTime(atUtc);
    out.add(AheadMessage(
        day: day,
        title: msg.title,
        body: msg.body,
        atUtc: atUtc,
        evening: true));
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
    // Also the last days: the price rhythm looks back ([priceNudgeAllowed]).
    for (var i = -6; i <= aheadMaxDays; i++)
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
      if (!m.cheapNow)
        isoDay(m.day): placeTime(m.atUtc ??
          placeDateUtc(m.day.year, m.day.month, m.day.day,
              s.notifyHour, s.notifyMinute)),
  });
  final messages = [
    for (final m in messages0)
      // Group BR: the last day of the trial says so, instead.
      if (trialEndLine(
              m.atUtc ??
                  placeDateUtc(m.day.year, m.day.month, m.day.day,
                      s.notifyHour, s.notifyMinute),
              lockAtUtc)
          case final line?)
        m.withBody('${m.body}\n$line')
      else
        isoDay(m.day) == last
            ? m.withBody('${m.body}\n${lastBeforeQuietLine(
                spring: springMessagePossible(s, lockAtUtc: lockAtUtc))}')
            : m,
  ];
  final set = await scheduleAheadMessages(messages,
      hour: s.notifyHour, minute: s.notifyMinute);
  // a25fix4 (background-1): the record of what was set ahead, so the
  // ones that came count as messages ([AheadLog.countCame]).
  // A start message has its own moment ([AheadMessage.atUtc]); a morning
  // one goes at the message time.
  final startDays = {
    for (final m in messages)
      if (!m.evening && !m.cheapNow && m.atUtc != null) isoDay(m.day)
  };
  await AheadLog.keep([
    for (final m in set)
      (
        day: isoDay(m.day),
        kind: m.cheapNow
            ? aheadCheapNow
            : m.evening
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
        if (m.atUtc != null && !m.evening && !m.cheapNow)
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

/// Whether a message set ahead for [day] at its own moment is still to
/// come: a run on that day takes it away with the others set ahead, so the
/// day's regular message must take its place.
Future<bool> aheadLaterOn(DateTime day) async =>
    await startAheadSetFor(day) && !await cameAheadOn(day);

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
