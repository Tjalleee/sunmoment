/// Message policy: which morning, evening, weekly and "Nu goedkoop"
/// messages go out and when ([planMessages]). Split from scheduler.dart
/// (review 4, nr. 53); import that file, it re-exports this one.
library;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config.dart'
    show eveningBatteryEnabled, priceAlertEnabled, weekMessageEnabled;
import '../../core/appliance_spec.dart';
import '../../core/headline.dart';
import '../../core/day_inputs.dart';
import '../../core/place_clock.dart';
import '../../core/day_plan.dart';
import '../../core/day_sentence.dart';
import '../../core/pv_system.dart';
import '../../core/week_ahead.dart';
import '../../core/nudge_budget.dart';
import '../../core/off_grid.dart';
import '../../core/price_advice.dart';
import '../../core/price_plan.dart';
import '../../core/run_clock.dart';
import '../../core/run_view.dart';
import '../../core/season.dart'
    show kTropicLatitudeDeg, lowSunHalfYear, springStart;
import '../../data/access.dart';
import '../../data/settings.dart';
import '../../data/yield_log.dart';
import '../../feedback/error_log.dart';
import '../../feedback/morning_why.dart';
import '../../l10n/strings.dart';
import '../ahead.dart';
import '../notifications.dart';
import '../nudge_log.dart';
import 'common.dart';
import 'flag_messages.dart';
import 'widget_texts.dart';

/// Whether a household without panels gets a morning message: only when
/// the time matters for its price ([priceTimeMatters]). Settings says so
/// too (no switch that claims a message that never comes).
bool priceMorningPossible(Settings s) =>
    noSunPlan(s) && priceTimeMatters(s, hourly: hourlyOffered(s));

/// r5-a (review 5, §2.7): the quiet hours ("Niet plannen tussen")
/// cover the whole night of the evening message, from [kAwakeUntilHour]
/// to [kAwakeFromHour]: then no plan on the price runs at night, and the
/// message about a cheap night ([buildPriceEveningMessage]) never comes.
/// Settings says so at its switch.
bool quietKeepsNightFree(Settings s) {
  final q = s.quietRange;
  if (q == null) return false;
  for (var h = kAwakeUntilHour % 24; h != kAwakeFromHour; h = (h + 1) % 24) {
    if (!q.containsWall(DateTime(2026, 1, 1, h))) return false;
  }
  return true;
}

/// Update 1 (u1msg, C4): whether "Nu goedkoop" may go out. Without panels
/// it is the choice "Op het moment zelf" (or beside another moment) and
/// rides on the messages being on: "Liever geen meldingen" turns off the
/// morning and the evening, and then "Nu goedkoop", whose switch Settings
/// no longer shows, stops too. With panels it has its own switch.
bool cheapNowOn(Settings s) =>
    s.cheapNowNotification &&
    (!noSunPlan(s) || s.morningNotification || s.eveningNotification);

/// Update 1 (u1msg, C4): whether any message is on, as Settings shows it
/// (its "anyOn"): the morning or the evening message (not when without
/// panels the time does not matter for the price), or "Nu goedkoop". The
/// low-price message ([schedulePriceAlert]) only comes then: its switch is
/// shown only then.
bool messagesOn(Settings s) {
  final silent = dailyMessagesSilent(s);
  return ((s.morningNotification || s.eveningNotification) && !silent) ||
      cheapNowOn(s);
}

/// Update 2 (u2settings, D7): no morning, evening, start or Sunday message
/// is sent, whatever their switches say: without panels where the time
/// does not matter for the price, and (Kernflow B9) where the time does
/// not matter for the bill ([Settings.timingQuiet]: netting said, a
/// tariff where own use saves nothing, an old netting scheme). The one
/// rule of the scheduler ([_scheduleMorning], the evening, the start and
/// the week message), [messagesOn] and Settings' switches.
bool dailyMessagesSilent(Settings s) =>
    (noSunPlan(s) && !priceMorningPossible(s)) || s.timingQuiet;

/// Update 2 (u2msg, D7): "Liever geen meldingen" (the card after the
/// messages went quiet by themselves): every message the app sends by
/// itself goes off, not only the morning and the evening one: also "Nu
/// goedkoop" (with panels it has its own switch) and the low-price
/// message, which [messagesOn] would keep. The chosen moment is kept for
/// a later "on" ([Settings.messagesOff]).
void allMessagesOff(Settings s) {
  s.messagesOff();
  s.cheapNowNotification = false;
  s.priceAlert = false;
}

/// [plan] without the runs in [skipped]: the morning message about today
/// neither names nor offers a button for a run left alone. Update 2
/// (u2msg, D2): also a run from the home battery, and every other field
/// kept ([DayPlan.withoutAppliances]); before, the battery, the heat pump
/// and the house were dropped and a skipped battery run stayed.
@visibleForTesting
DayPlan planWithoutSkipped(DayPlan plan, Set<String> skipped) =>
    plan.withoutAppliances(skipped);

/// Schedules (or cancels) the morning, evening and weekly messages, seen
/// from [now] (the roof's clock). No message goes out at or after
/// [lockAtUtc], the end of the trial: the widget closes then too. Called
/// by the pipeline (scheduler/pipeline.dart) and by tests.
Future<void> planMessages(Settings settings,
    Map<DateTime, List<WeatherStep>> byDay, DateTime now, WeekOutlook week,
    {required DateTime? lockAtUtc,
    required bool inRoofZone,
    List<List<PriceHour>> prices = const [[], []],
    DateTime? fetchedUtc,
    DateTime? runUtc}) async {
  // a25fix4 (background-1): the messages set ahead that came count as
  // messages about their day: for the weekly rhythm, "quiet after five
  // untapped messages" below and the steady sun ([AheadLog]).
  // M7 (verbeteringen ronde 3): Android may allow the app while the
  // daily channel ('ochtend', every daily message) is switched off: those
  // messages are not shown either.
  final allowed = await Notifications.areEnabled();
  final shown = allowed == false ||
          await Notifications.isMorningChannelOn() == false
      ? false
      : allowed;
  await noteMessagesBlocked(shown == false);
  await AheadLog.countCame(shown: shown);
  // Kernflow B5 (§4, "Vanzelf stil"): five messages without a tap and
  // without opening the app: quiet until the app is opened again. M7
  // (verbeteringen ronde 3): messages the phone does not show do not
  // count.
  if (inRoofZone && await NudgeLog.autoQuiet(now, shown: shown)) {
    await MorningWhyLog.record(
        await morningTarget(settings, now), MorningWhy.quiet);
    // The silence's one spring message whose moment has come but that the
    // phone still holds (late) is not taken away.
    final springAt = await NudgeLog.springAt();
    final springLate = springAt != null &&
        !springAt.isAfter(utcNow()) &&
        await Notifications.morningWaiting(now);
    // Update 1 (u1msg, C3): only what still waits; a shown one stays.
    await _withdrawAll(now, keepMorning: springLate);
    // Update 2 (u2msg, low of D4): the days those messages were about no
    // longer count for the budget, as for a phone abroad below.
    await _release(settings, now, await morningTarget(settings, now));
    await _release(settings, now,
        _eveningAbout(await _eveningDelivery(settings, now)));
    try {
      await _scheduleQuietSpring(settings, byDay, now, week, lockAtUtc,
          fetchedUtc: fetchedUtc, runUtc: runUtc);
    } catch (e) {
      await logError('bg.quietspring', e);
    }
    return;
  }
  if (inRoofZone) {
    // Fixer 28: an error in one message must not stop the others (on
    // iOS the messages set ahead below are the main ones).
    var morning = (day: null as DateTime?, atStart: false);
    try {
      morning = await _scheduleMorning(
          settings, byDay, now, week, lockAtUtc,
          prices: prices, fetchedUtc: fetchedUtc, runUtc: runUtc);
    } catch (e) {
      await logError('bg.morning', e);
    }
    final morningDay = morning.day;
    // On an error: as if an evening message comes tonight, so nothing
    // else is added on top (at most one message an evening).
    var eveningTonight = true;
    try {
      eveningTonight = await _scheduleEvening(
          settings, byDay, now, week, lockAtUtc,
          morningDay: morningDay,
          prices: prices,
          fetchedUtc: fetchedUtc,
          runUtc: runUtc);
    } catch (e) {
      await logError('bg.evening', e);
    }
    // FLAGS agent (backlog M3, [kMonthMessage]): the month on the 1st goes
    // before a Sunday message on the same evening.
    final monthTonight = await scheduleMonthMessage(
        settings, now, lockAtUtc,
        eveningTonight: eveningTonight);
    var weekTonight = false;
    try {
      weekTonight = await _scheduleWeek(settings, week, now, lockAtUtc,
          eveningTonight: eveningTonight || monthTonight);
    } catch (e) {
      await logError('bg.week', e);
    }
    try {
      await _scheduleCheapNow(settings, byDay, now, lockAtUtc, prices);
    } catch (e) {
      await logError('bg.cheapnow', e);
    }
    // Review 6, §5.6 (R3-A): the start moment of a run without a timer.
    try {
      await _scheduleStartNudge(settings, byDay, now, lockAtUtc,
          fetchedUtc: fetchedUtc, runUtc: runUtc);
    } catch (e) {
      await logError('bg.startnudge', e);
    }
    // FLAGS agent (backlog M8, [kPriceAlert]): "Melding bij een lage prijs".
    // Logic cycle 3, round 1: last, so it knows the day's other messages
    // (at most two a day; never next to "Nu goedkoop").
    await schedulePriceAlert(settings, now, lockAtUtc, prices,
        tonight: eveningTonight || monthTonight || weekTonight);
    // iOS: the mornings after the next one, set ahead (ahead.dart).
    try {
      final next = morningDay ?? await morningTarget(settings, now);
      // Update 1 (u1msg, C9): "Op het moment zelf" about a later day: that
      // day's start message is only set by a run on the day itself, so it
      // is set ahead too (iOS without a refresh that day got nothing).
      final today = DateTime(now.year, now.month, now.day);
      final firstDay = morning.atStart && !sameDate(next, today)
          ? next
          : DateTime(next.year, next.month, next.day + 1);
      // Update 2 (u2msg, D10): evening messages set ahead start the
      // evening after the regular one ([_scheduleEvening]).
      final eveningNext = await _eveningDelivery(settings, now);
      await planAhead(settings, byDay, now, week,
          firstDay: firstDay,
          fetchedUtc: fetchedUtc ?? utcNow(),
          runUtc: runUtc,
          lockAtUtc: lockAtUtc,
          eveningFrom: DateTime(
              eveningNext.year, eveningNext.month, eveningNext.day + 1));
    } catch (e) {
      await logError('bg.ahead', e);
    }
  } else {
    // A phone abroad would get "klaar over 4 uur" at the wrong moment.
    // No notification beats a wrong one; the app itself stays consistent.
    await MorningWhyLog.record(
        await morningTarget(settings, now), MorningWhy.otherZone);
    // Update 1 (u1msg, C3): only what still waits; a shown one stays.
    await _withdrawAll(now);
    // The days those messages were about no longer count for the budget.
    await _release(settings, now, await morningTarget(settings, now));
    await _release(settings, now,
        _eveningAbout(await _eveningDelivery(settings, now)));
  }
}

/// Update 1 (u1msg, C3): no messages planned from here on (quiet by
/// themselves, a phone abroad). Only what still waits goes; a message the
/// phone already shows stays until its own end.
/// [keepMorning]: the morning message is late and must still come.
Future<void> _withdrawAll(DateTime now, {bool keepMorning = false}) async {
  if (!keepMorning) {
    await Notifications.withdrawMorning();
    await NudgeLog.forgetFutureSpring();
  }
  await Notifications.withdrawEvening();
  await Notifications.withdrawWeekly();
  await _withdrawCheapNow();
  await _withdrawStartNudge();
  await withdrawFlagMessages();
  // Update 2 (u2msg, low of D5): the start messages set ahead that were
  // just taken away leave no record that says they came.
  await dropFutureStartsAhead();
}

/// Update 1 (u1msg, C3, C8): "Nu goedkoop" that still waits goes; then
/// its record ([cheapNowAtKey]) goes too, so neither the once-a-day rule
/// nor the low-price message ([priceAlertGivesWay]) counts one that never
/// came. A shown one, and its record, stay.
Future<void> _withdrawCheapNow() async {
  if (await Notifications.withdrawCheapNow()) {
    await forgetFutureRecord(cheapNowAtKey);
  }
}

/// Update 1 (u1msg): as [_withdrawCheapNow], for the start message
/// ([startNudgeAtKey]).
Future<void> _withdrawStartNudge() async {
  if (await Notifications.pendingStartNudgeRun() != null) {
    await Notifications.cancelStartNudge();
    await forgetFutureRecord(startNudgeAtKey);
  }
}

/// Update 1 (u1msg, C8, C9): whether the message recorded under [key]
/// ('yyyy-mm-dd|UTC') was about [day] and its moment has come.
@visibleForTesting
Future<bool> cameOn(String key, DateTime day) async {
  final v = await SharedPreferencesAsync().getString(key);
  final at = dayRecordAt(v);
  return at != null &&
      v!.split('|').first == isoDay(day) &&
      !at.isAfter(utcNow());
}

/// Update 1 (u1msg, C9): whether today's start message already came: the
/// regular one ([startNudgeAtKey]) or one set ahead ([startAheadKey]).
/// Then "Op het moment zelf" sends nothing more that day.
Future<bool> _startCameToday(DateTime today) async =>
    await cameOn(startNudgeAtKey, today) || await cameAheadOn(today);

/// Kernflow B4 (§4): whether the evening message about [day] (delivered
/// the evening before, at the evening time) cannot set the first run's
/// timer: the timer does not reach that far ([RunView.settableFromUtc]).
/// Then "De avond ervoor" sends nothing that evening and the morning
/// message comes instead. Also iOS's mornings set ahead (ahead.dart).
bool eveningOutOfReach(Settings settings, DayPlan? plan, DateTime day) {
  if (plan == null ||
      plan.verdict == DayVerdict.weinigZon ||
      plan.windowStartUtc == null ||
      plan.runs.isEmpty) {
    return false;
  }
  final deliveryUtc = placeDateUtc(day.year, day.month, day.day - 1,
      settings.eveningHour, settings.eveningMinute);
  // update 4 (a50 #9): the run the evening message leads with.
  final first = leadFirst(runViews(plan, deliveryUtc),
          unknownAll: timerUnknown(settings))
      .first;
  // With the timer not known the message says a clock time ("laat hem
  // rond 10:00 starten"), as for a machine without one: no reach to go by.
  return !runTimerUnknownIn(settings, first) && first.settableFromUtc != null;
}

/// Kernflow B4 (§4): without panels, "Op het moment zelf" is the message
/// "Nu goedkoop" at the cheap moment; the morning message stays away.
bool cheapNowIsTheMoment(Settings settings) =>
    settings.notifyWhen == NotifyWhen.moment && settings.cheapNowNotification;

/// Review 6, §5.6 (R3-A): today's message at the start moment of an
/// appliance without a timer, when [startNudgeFor] finds one; else none.
Future<void> _scheduleStartNudge(Settings settings,
    Map<DateTime, List<WeatherStep>> byDay, DateTime now,
    DateTime? lockAtUtc,
    {DateTime? fetchedUtc,
    DateTime? runUtc}) async {
  final today = DateTime(now.year, now.month, now.day);
  // At most one a day: once today's has come (also one set ahead), a
  // later plan sends no second one (a run that was not started gets a new
  // start on Today). Update 1 (u1msg): one that came late and still waits
  // under its id is today's: left alone.
  if (await _startCameToday(today)) return;
  final on = settings.startNudge == true &&
      settings.morningNotification &&
      !noSunPlan(settings);
  final planned = on ? planFor(settings, byDay, today) : null;
  // Update 2 (u2msg, D5): a day whose start message was set ahead is a
  // day with a message: a run before that start (the app opened at 09:00
  // for a start at 10:00) plans it again on its own id, and the day then
  // counts as one with a message ([NudgeLog]), as a regular one.
  final aheadDay = !await NudgeLog.has(today) && await startAheadSetFor(today);
  final msg0 = planned == null
      ? null
      : startNudgeFor(settings,
          planWithoutSkipped(planned, await skipsOn(today)), today,
          nowUtc: utcNow(),
          lockAtUtc: lockAtUtc,
          started: await sunStarted(settings, today),
          // Only on a day that has (or had) its message: within the
          // rhythm in Settings, never an extra day.
          nudgedDay: aheadDay || await NudgeLog.has(today));
  // Update 1 (u1msg): a forecast older than [aheadFreshFor] at the start
  // moment gives no precise "zet hem nu aan", as the morning message.
  // Update 2 (u2msg, D3): one rule for every message ([forecastTooOldAt]).
  final msg = msg0 != null &&
          forecastTooOldAt(msg0.atUtc, fetchedUtc: fetchedUtc, runUtc: runUtc)
      ? null
      : msg0;
  // "Herinner me" was tapped for this run at this same moment: that
  // reminder says it already, so not two messages at once.
  final reminded = msg != null &&
      (await Notifications.timerReminders()).any((r) =>
          r.run == msg.run &&
          r.atUtc.difference(msg.atUtc).inMinutes.abs() < 1);
  if (msg == null || reminded) {
    // One that already shows stays until its own end; only a waiting
    // one is taken away (the same id), and its record with it.
    await _withdrawStartNudge();
    return;
  }
  // M10 (verbeteringen ronde 3): planned first; not planned (the phone's
  // night abroad with "Meld toch, op de tijd thuis") leaves no record of
  // a message that never comes (it read as came: no other start message
  // that day, and an untapped message toward "Vanzelf stil"), and an
  // older one that still waits goes.
  // "Op het moment zelf": this is the day's one message, so it also says
  // when it is the last before the messages go quiet by themselves.
  if (!await Notifications.scheduleStartNudge(
      title: msg.title,
      body: settings.notifyWhen == NotifyWhen.moment
          ? await withClosingLine(msg.body, msg.atUtc, lockAtUtc,
              springAfter:
                  springMessagePossible(settings, lockAtUtc: lockAtUtc))
          : msg.body,
      atUtc: msg.atUtc,
      run: msg.run,
      expiresUtc: msg.untilUtc)) {
    await _withdrawStartNudge();
    return;
  }
  final prefs = SharedPreferencesAsync();
  await onRecord(() => prefs.setString(startNudgeAtKey,
      '${isoDay(today)}|${msg.atUtc.toUtc().toIso8601String()}'));
  if (aheadDay) {
    await NudgeLog.mark(today, nudged: true);
    await NudgeLog.plannedAt(today, placeTime(msg.atUtc));
  }
}

/// Ronde 6, groep AE (AE2): the messages kept as 'yyyy-mm-dd|UTC', with
/// their ids, for [Notifications.plannedButGone] (the app start after a
/// forced stop).
final dayMessageRecords = {
  startNudgeAtKey: Notifications.startNudgeId,
  cheapNowAtKey: Notifications.cheapNowId,
  priceAlertKey: Notifications.priceAlertId,
};

/// How long the start-moment message stays: "zet nu aan" is true around
/// the start, not for the rest of the day (own choice).
const startNudgeStays = Duration(hours: 1);

/// Review 6, §5.6 (R3-A): the message at the start moment of the first
/// run of [plan] (today's sun plan on [day]) whose appliance has no timer
/// ("Geen timer / weet ik niet": the morning message says "Start om
/// 11:10" and then nothing came): "Wasdroger: Zet hem nu aan", with the
/// button "Wasdroger aangezet". Null when there is none to send:
/// - switched off ("Seintje op het startmoment", off until chosen), the
///   morning message off (it rides on it), or no plan on the sun;
/// - not a day with a morning message ([nudgedDay]: the rhythm), a paused
///   or away day, nobody home in the daytime that day;
/// - after the trial ([lockAtUtc]);
/// - no run without a timer still ahead (already started or left alone:
///   [started]; over; its start has passed).
/// At most one a day: the first such run still to start only. Also set ahead (ahead.dart,
/// update 1, u1msg, C9).
({String title, String body, DateTime atUtc, DateTime untilUtc, String run})?
    startNudgeFor(Settings settings, DayPlan plan, DateTime day,
        {required DateTime nowUtc,
        required DateTime? lockAtUtc,
        Map<String, DateTime?> started = const {},
        bool nudgedDay = true}) {
  // Kernflow B4: "Op het moment zelf" is about every run, timer or not.
  final moment = settings.notifyWhen == NotifyWhen.moment;
  if (settings.startNudge != true ||
      !settings.morningNotification ||
      noSunPlan(settings) ||
      settings.timingQuiet ||
      !nudgedDay ||
      settings.quietOn(day) ||
      settings.awayOn(day) ||
      !settings.homeOn(day)) {
    return null;
  }
  if (plan.verdict == DayVerdict.weinigZon ||
      plan.windowStartUtc == null ||
      plan.runs.isEmpty) {
    return null;
  }
  // Logic cycle 2, round 5: the morning message comes first. A run that
  // starts at or before its time (a later morning time, 09:00, and a start
  // at 08:00) is in the morning message itself ("zet hem nu aan"); the
  // start message is for the next run without a timer. Not with "Op het
  // moment zelf": there the start message is the day's one message.
  final morningUtc = placeDateUtc(day.year, day.month, day.day,
      settings.notifyHour, settings.notifyMinute);
  for (final v in runViews(plan, nowUtc, started: started)) {
    if (v.over ||
        started.containsKey(v.applianceId) ||
        (!moment && v.run.appliance.timerKind != TimerKind.none)) {
      continue;
    }
    final at = v.run.startUtc;
    if (!moment && !at.isAfter(morningUtc)) continue;
    // Its start has passed: the next run may still get its message.
    if (!at.isAfter(nowUtc.add(const Duration(minutes: 1))) ||
        !sameDate(placeTime(at), day) ||
        !beforeLock(lockAtUtc, at)) {
      continue;
    }
    // Kernflow B1: the title is the act, the text when it is done and
    // the one reason.
    final act = S.zetNuAan;
    final ready = round5(at.add(v.run.appliance.programDuration));
    return (
      title: DaySentence(
              applianceId: v.applianceId,
              act: smallAfterColon(
                  act.endsWith('.') ? act.substring(0, act.length - 1) : act),
              after: '')
          .head
          .replaceFirst(RegExp(r'[.。]$'), ''),
      // update 4: S.zinTussen joins sentences (no space in Japanese).
      body: '${S.klaarRondZin(clockAt(ready))}${S.zinTussen}${sunReason(plan)}',
      atUtc: at,
      untilUtc: at.add(startNudgeStays),
      run: v.applianceId,
    );
  }
  return null;
}

/// Review 6, §5.7 (R3-A): the day the "De zon is terug" message was
/// planned for ('yyyy-mm-dd'), so it comes once ([sunBackQuietDays]).
const sunBackMessageKey = 'sun_back_msg_v1';

/// Review 6, §5.7 (R3-A): whether the morning message about [target] is
/// the one "De zon is terug": the first usable day after a grey stretch.
/// By the yardsticks of the line on Today ([sunBackSince]), without the
/// date that line needs:
/// - [target] is a sunny day with at least 1.5 kWh per kW of panels
///   ([brightEnoughDay], the same yardstick as the line);
/// - none of the [sunBackMinGapDays] (21) days before it had
///   [sunBackShare] (80%) of that sun, and at least
///   [sunBackMinStoredDays] (14) of them are on record (else the app was
///   not there, or the morning task did not run: no claim).
/// The day's kWh is the model's own, with the stored days' frozen
/// yardstick ([frozenExpectedKwh]). Not again within [sunBackQuietDays]
/// days of the day it was last planned for ([lastPlanned]). Not without
/// panels, nor off-grid (there the battery is the story).
@visibleForTesting
bool sunBackMessageDue(Settings settings,
    Map<DateTime, List<WeatherStep>> byDay, DateTime target, DayPlan plan,
    YieldLog log,
    {DateTime? lastPlanned}) {
  if (noSunPlan(settings) || settings.offGrid != null) return false;
  if (plan.verdict != DayVerdict.zonnig) return false;
  final kwh = frozenExpectedKwh(settings, byDay, target, log);
  final rated = settings.toPvSystem().ratedAcKw;
  if (kwh == null || !brightEnoughDay(kwh, rated)) return false;
  final t = DateTime.utc(target.year, target.month, target.day);
  int ageOf(DateTime d) =>
      t.difference(DateTime.utc(d.year, d.month, d.day)).inDays;
  if (lastPlanned != null) {
    final age = ageOf(lastPlanned);
    if (age > 0 && age < sunBackQuietDays) return false;
  }
  var stored = 0;
  for (final e in log.expected.entries) {
    final d = DateTime.tryParse(e.key);
    if (d == null) continue;
    final age = ageOf(d);
    if (age < 1 || age > sunBackMinGapDays) continue;
    if (e.value >= sunBackShare * kwh) return false;
    stored++;
  }
  return stored >= sunBackMinStoredDays;
}

/// "De zon is terug" around the regular morning message [built].
({String title, String body}) sunBackMessage(Settings settings,
        ({String title, String body}) built, DayPlan plan, DateTime notifyUtc,
        {required Map<String, DateTime> byHand}) =>
    (
      title: S.zonTerugTitel,
      // Kernflow B1: the act is the regular title; here it leads the text.
      body: morningBodyWithPlan(
          // update 4: the language's own full stop and gap.
          '${built.title}${S.zinPunt}${S.zinTussen}${built.body}',
          plan, notifyUtc,
          unknownIds: settings.timerUnknownIds,
          unknownAll: timerUnknown(settings),
          byHand: byHand)
    );

/// Whether this home can get the one message in a silence ("De zon is
/// terug" in spring, [_scheduleQuietSpring]): panels with a plan on the
/// sun, not off-grid, daily messages on and useful, a place with a spring,
/// and no trial that ends before. The last message before the silence
/// promises it only then ([lastBeforeQuietLine]).
bool springMessagePossible(Settings s, {required DateTime? lockAtUtc}) =>
    lockAtUtc == null &&
    !noSunPlan(s) &&
    s.offGrid == null &&
    (s.morningNotification || s.eveningNotification) &&
    !dailyMessagesSilent(s) &&
    s.lat.abs() >= kTropicLatitudeDeg;

/// Whether [target] is the really sunny spring day for the one message in
/// a silence: spring at the roof's place ([springStart]), sunny and bright
/// ([brightEnoughDay]), and the sun was away: by the days on record
/// ([sunBackMessageDue]), or because the last message ([lastCame]) came
/// before this spring and at least [sunBackMinGapDays] days ago. Without
/// the second a sunny February day would block the whole spring; without
/// a gap at all, someone who ignored sunny April days would hear in April
/// that the sun is back.
@visibleForTesting
bool quietSpringDue(Settings settings,
    Map<DateTime, List<WeatherStep>> byDay, DateTime target, DayPlan plan,
    YieldLog log,
    {required DateTime? lastCame, DateTime? lastPlanned}) {
  final spring = springStart(target, settings.lat);
  if (spring == null || plan.verdict != DayVerdict.zonnig) return false;
  final kwh = frozenExpectedKwh(settings, byDay, target, log);
  if (kwh == null || !brightEnoughDay(kwh, settings.toPvSystem().ratedAcKw)) {
    return false;
  }
  final longAgo = lastCame != null &&
      lastCame.isBefore(spring) &&
      DateTime.utc(target.year, target.month, target.day)
              .difference(
                  DateTime.utc(lastCame.year, lastCame.month, lastCame.day))
              .inDays >=
          sunBackMinGapDays;
  return longAgo ||
      sunBackMessageDue(settings, byDay, target, plan, log,
          lastPlanned: lastPlanned);
}

/// The one message while the messages are quiet by themselves: "De zon is
/// terug", on the first really sunny day in spring ([quietSpringDue]), at
/// the morning time. Never a second one in the same silence
/// ([NudgeLog.springAt]); it does not count as a message without a tap, so
/// the silence goes on after it until the app is opened. Looks as far
/// ahead as a forecast may be for times ([forecastTooOldAt]), for phones
/// that seldom run the app in the background; a later run plans it anew.
Future<void> _scheduleQuietSpring(Settings settings,
    Map<DateTime, List<WeatherStep>> byDay, DateTime now, WeekOutlook week,
    DateTime? lockAtUtc,
    {DateTime? fetchedUtc,
    DateTime? runUtc}) async {
  if (!springMessagePossible(settings, lockAtUtc: null)) return;
  // One came in this silence (one still ahead was just taken away).
  if (await NudgeLog.springAt() != null) return;
  final first = await morningTarget(settings, now);
  if (springStart(first, settings.lat) == null) return;
  final log = await YieldLog.load();
  final prefs = SharedPreferencesAsync();
  final lastPlanned =
      DateTime.tryParse(await prefs.getString(sunBackMessageKey) ?? '');
  final lastCame = await NudgeLog.lastCameSinceOpened(now);
  for (var i = 0; i < aheadMaxDays; i++) {
    final target = DateTime(first.year, first.month, first.day + i);
    final notifyUtc = placeDateUtc(target.year, target.month, target.day,
        settings.notifyHour, settings.notifyMinute);
    if (forecastTooOldAt(notifyUtc, fetchedUtc: fetchedUtc, runUtc: runUtc) ||
        !beforeLock(lockAtUtc, notifyUtc)) {
      return;
    }
    if (settings.quietOn(target)) continue;
    // The morning time is hidden with only "De avond ervoor": then not
    // inside "Niet 's nachts plannen".
    if (!settings.morningNotification &&
        (settings.quietRange?.containsWall(placeTime(notifyUtc)) ?? false)) {
      return;
    }
    final plan = planFor(settings, byDay, target);
    if (plan == null) return;
    if (!quietSpringDue(settings, byDay, target, plan, log,
        lastCame: lastCame, lastPlanned: lastPlanned)) {
      continue;
    }
    final built = buildMorningMessage(plan, notifyUtc,
        greyAfter:
            week.grabDay(dayIndex(now, target), nowUtc: notifyUtc) != null,
        unknownIds: settings.timerUnknownIds,
        unknownAll: timerUnknown(settings));
    if (built == null) continue;
    final msg = sunBackMessage(settings, built, plan, notifyUtc,
        byHand: handStartsFor(settings, plan, target, fromUtc: notifyUtc));
    // On record first: without it a second one could follow.
    await NudgeLog.springPlanned(target, notifyUtc);
    if (!await Notifications.scheduleMorning(
      title: msg.title,
      body: msg.body,
      hour: settings.notifyHour,
      minute: settings.notifyMinute,
      expiresUtc: plan.doneByUtc,
      day: target,
      runs: morningActionRuns(plan, notifyUtc,
          unknownIds: settings.timerUnknownIds,
          unknownAll: timerUnknown(settings)),
    )) {
      await NudgeLog.forgetFutureSpring();
      return;
    }
    await prefs.setString(sunBackMessageKey, isoDay(target));
    await MorningWhyLog.record(target, MorningWhy.planned,
        at: DateTime(target.year, target.month, target.day,
            settings.notifyHour, settings.notifyMinute));
    return;
  }
}

/// [sunBackMessageDue] with the stored record; when due, the day is kept.
/// A plan that no longer earns it frees the day again (a new forecast).
Future<bool> _sunBackMessage(Settings settings,
    Map<DateTime, List<WeatherStep>> byDay, DateTime target,
    DayPlan plan) async {
  try {
    final prefs = SharedPreferencesAsync();
    final stored = await prefs.getString(sunBackMessageKey);
    final due = sunBackMessageDue(
        settings, byDay, target, plan, await YieldLog.load(),
        lastPlanned: stored == null ? null : DateTime.tryParse(stored));
    final key = isoDay(target);
    if (due && stored != key) {
      await prefs.setString(sunBackMessageKey, key);
    } else if (!due && stored == key) {
      await prefs.remove(sunBackMessageKey);
    }
    return due;
  } catch (e) {
    await logError('bg.sunback', e);
    return false;
  }
}

/// "Nu goedkoop" for today, when [cheapNowFor] finds a moment; else
/// none.
Future<void> _scheduleCheapNow(
    Settings settings,
    Map<DateTime, List<WeatherStep>> byDay,
    DateTime now,
    DateTime? lockAtUtc,
    List<List<PriceHour>> prices) async {
  final today = DateTime(now.year, now.month, now.day);
  // Update 1 (u1msg, C8): at most once a day. Once today's has come, a
  // later run (the app opened at 12:05 after the 12:00 message) plans no
  // second one at the next half hour; a late one that still waits under
  // its id is today's: left alone.
  // One set ahead for today (ahead.dart) is today's too.
  if (await cameOn(cheapNowAtKey, today) ||
      await AheadLog.cameToday(now, aheadCheapNow)) {
    return;
  }
  // Logic cycle 3, round 1: not the same news twice: no "Nu goedkoop"
  // after the low-price message reached the phone today.
  final alertCame = priceAlertEnabled && await cameOn(priceAlertKey, today);
  // Review 11.6.1: on a day without use of the sun, a message about today
  // ([NudgeLog]) is the one on the price, with this cheap moment: not the
  // same news twice.
  final sunToday = settings.hasPanels && !noSunPlan(settings)
      ? planFor(settings, byDay, today)
      : null;
  if (sunToday != null &&
      sunToday.windowStartUtc == null &&
      await NudgeLog.firstPlannedAt(today) != null) {
    await _withdrawCheapNow();
    return;
  }
  final msg = cheapNowOn(settings) && !alertCame
      ? cheapNowFor(settings, today,
          nowUtc: utcNow(),
          lockAtUtc: lockAtUtc,
          // The plan on the price alone ([noSunPlan]), as Today's card:
          // nothing is left to the sun there.
          sunPlan: settings.hasPanels && !noSunPlan(settings)
              ? planFor(settings, byDay, today)
              : null,
          hours: pricesOf(prices, now, today),
          nextHours: pricesOf(
              prices, now, DateTime(today.year, today.month, today.day + 1)),
          lastNight: await shiftLastNight(settings, today),
          started: await shiftStarted(settings, today,
              sun: settings.hasPanels
                  ? await sunStarted(settings, today)
                  : const {}))
      : null;
  if (msg == null) {
    // Update 1 (u1msg, C3): only a waiting one goes; a shown "Nu
    // goedkoop" stays until the end of its cheap stretch.
    await _withdrawCheapNow();
    return;
  }
  // Update 1 (u1msg, C8): always kept, for the once-a-day rule; the
  // low-price message ([kPriceAlert]) also stays away on a day with "Nu
  // goedkoop" ([schedulePriceAlert]).
  // M10 (verbeteringen ronde 3): only for one that was planned: one in the
  // phone's night abroad never comes, and must not hold back the low-price
  // message nor a later "Nu goedkoop" as if it came.
  if (!await Notifications.scheduleCheapNow(
      title: msg.title, body: msg.body, atUtc: msg.atUtc,
      expiresUtc: msg.untilUtc)) {
    await _withdrawCheapNow();
    return;
  }
  await onRecord(() => SharedPreferencesAsync().setString(cheapNowAtKey,
      '${isoDay(today)}|${msg.atUtc.toUtc().toIso8601String()}'));
}

/// The "Nu goedkoop" message for [day] (today), or null: switched off
/// (the caller checks), a paused day ("Even geen meldingen"), after the
/// trial ([lockAtUtc]), off-grid, or no cheap moment still to come. The
/// moment is the first run of the plan on the price ([pricePlan], as the
/// card on Today shows it, without the runs already marked started), when
/// it starts in a cheap stretch, later than [nowUtc], and while people are
/// awake (07:00–22:00, or outside the quiet hours when those are on:
/// review 5, §3.6; a night run is set with the timer in the morning
/// message). Off-grid and one price: never.
({String title, String body, DateTime atUtc, DateTime untilUtc})? cheapNowFor(
    Settings settings, DateTime day,
    {required DateTime nowUtc,
    required DateTime? lockAtUtc,
    DayPlan? sunPlan,
    List<PriceHour> hours = const [],
    List<PriceHour> nextHours = const [],
    Map<String, DateTime?> started = const {},
    Map<String, DateTime> lastNight = const {}}) {
  if (settings.offGrid != null || settings.quietOn(day)) return null;
  if (settings.hasPanels && !noSunPlan(settings) && sunPlan == null) {
    return null;
  }
  final plan = pricePlan(settings, day,
      nowUtc: nowUtc,
      isToday: true,
      sunPlan: sunPlan,
      hours: hours,
      nextHours: nextHours,
      started: started,
      lastNight: lastNight);
  final window = plan?.cheapWindow;
  if (plan == null || plan.runs.isEmpty || window == null) return null;
  final first = plan.runs.first;
  final at = first.startUtc;
  // A run that begins before the cheap stretch: not "cheap now".
  if (at.isBefore(window.fromUtc)) return null;
  // Update 1 (u1msg): only its fields are read (R12 #21, [placeFields]).
  final w = placeFields(at);
  // r5-a (review 5, §3.6): with the quiet hours on, those hours are the
  // night; else the fixed 07:00–22:00.
  final q = settings.quietRange;
  final asleep = q != null
      ? q.containsWall(w)
      // u2price (D51): a start at exactly 22:00 counts as awake, as the
      // planner's hand start ([kAwakeUntilHour]).
      : w.hour < kAwakeFromHour ||
          w.hour * 60 + w.minute > kAwakeUntilHour * 60;
  if (!at.isAfter(nowUtc.add(const Duration(minutes: 1))) ||
      !sameDate(w, day) ||
      asleep ||
      !beforeLock(lockAtUtc, at)) {
    return null;
  }
  final names = [
    for (final r in plan.runs)
      if (r.startUtc == at) ...r.applianceIds.map(S.applianceName),
  ];
  if (names.isEmpty) return null;
  return (
    title: S.nuGoedkoopTitel,
    // update 4: the language's own list separator (、 in Japanese).
    body: S.nuGoedkoopTekst(S.joinNames(names), clockAt(window.toUtc)),
    atUtc: at,
    untilUtc: window.toUtc,
  );
}

/// When the winter "beste wasdag" message goes out: Sunday 19:00 in the
/// low-sun half year ([lowSunHalfYear]: October to March in the north,
/// April to September in the south, never near the equator), and only
/// while that moment is still ahead. Null otherwise.
/// It names Monday to Wednesday, and only when Thursday and Friday are
/// not better ([WeekOutlook.weekBest]); Saturday would be six days out, too
/// uncertain.
///
/// FLAGS agent (backlog M1): [allYear] for the Sunday message as a choice
/// (besluiten 12 November: "buiten de winter in 1.1"): every Sunday.
DateTime? weeklySlotFor(DateTime nowLocal,
    {double latitude = 52, bool allYear = false}) {
  if (nowLocal.weekday != DateTime.sunday) return null;
  if (allYear) {
    final slot = DateTime(nowLocal.year, nowLocal.month, nowLocal.day, 19);
    return nowLocal.isBefore(slot) ? slot : null;
  }
  // The low-sun half year: October to March in the north, April to
  // September in the south. Near the equator there is no such season.
  if (!lowSunHalfYear(nowLocal, latitude)) return null;
  final slot = DateTime(nowLocal.year, nowLocal.month, nowLocal.day, 19);
  return nowLocal.isBefore(slot) ? slot : null;
}

/// True when the Sunday message is planned for tonight.
Future<bool> _scheduleWeek(
    Settings settings, WeekOutlook week, DateTime now, DateTime? lockAtUtc,
    {required bool eveningTonight}) async {
  // Kernflow B5: off for 1.0 ([kWeekMessage]); the safety net in
  // [worthNudge] covers the quiet weeks. FLAGS agent (backlog M1): with
  // the switch on, a choice of its own in Settings ([Settings.weekMessage],
  // off by default), all year, while messages are on.
  if (!weekMessageEnabled ||
      !settings.weekMessage ||
      !(settings.morningNotification || settings.eveningNotification) ||
      noSunPlan(settings) ||
      // Update 1 (u1msg): after "Klopt" (timing quiet) Settings hides its
      // switch: no Sunday message either.
      settings.timingQuiet) {
    await Notifications.cancelWeekly();
    return false;
  }
  final slot = weeklySlotFor(now, latitude: settings.lat, allYear: true);
  // Not Sunday before 19:00: leave a delivered message alone. Update 1
  // (u1msg): one that went out at 19:00 today still counts for tonight,
  // so a run after 19:00 plans no third message (the low-price one).
  if (slot == null) {
    return now.weekday == DateTime.sunday &&
        await Notifications.weeklyScheduledFor() == isoDay(now);
  }
  // "Even geen meldingen" on this Sunday. a25fix4 (background-5): nor
  // inside the quiet hours ("Niet plannen tussen"), as the month message
  // at the same hour ([scheduleMonthMessage]).
  if (settings.quietOn(now) ||
      (settings.quietRange?.containsWall(slot) ?? false)) {
    await Notifications.cancelWeekly();
    return false;
  }
  // At most two messages a day: the evening one already speaks for Monday.
  final best = week.weekBest();
  final msg = eveningTonight ||
          !beforeLock(lockAtUtc, placeToUtc(slot)) ||
          // r4-m1 (#42): not a best day while away.
          (best != null && settings.awayOn(best.day))
      ? null
      : buildWeekMessage(best,
          laundry: ApplianceSpec.anyLaundry(settings.applianceIds));
  if (msg == null) {
    await Notifications.cancelWeekly();
    return false;
  }
  // M10 (verbeteringen ronde 3): left out in the phone's night abroad: no
  // message tonight, so it holds back nothing else.
  if (!await Notifications.scheduleWeekly(
    title: msg.title,
    body: msg.body,
    atLocal: slot,
    // Group BL: gone when the sunny hours it names are over, as the
    // morning message; before, "Beste wasdag: maandag" stood there until
    // Monday night.
    expiresUtc: best!.toUtc ??
        placeDateUtc(best.day.year, best.day.month, best.day.day + 1),
  )) {
    await Notifications.cancelWeekly();
    return false;
  }
  return true;
}

/// Off-grid on a grey day, when the battery gets tight on [tight]
/// ([batteryBeforeWaiting]): the day with the most sun before it, if it
/// has more than today ("Doe de was liever op zondag"); otherwise only
/// that the battery gets tight (no "do it sooner" without a when; UX
/// review 3, idea 6).
///
/// R8 #13: [readUtc] is when the line is read; a tight day that is the
/// next day then is "morgen", not its weekday.
///
/// update 4 (#18): [laundry] false (no washing machine or dryer): no
/// "doe de was", only that the battery gets tight (GROUP-L).
String batteryTightLine(OffGridOutlook outlook, DateTime tight,
    {DateTime? readUtc, bool laundry = true}) {
  final better = laundry ? sunnierDayBefore(outlook, tight) : null;
  if (readUtc != null) {
    final r = placeTime(readUtc);
    if (sameDate(DateTime(r.year, r.month, r.day + 1), tight)) {
      return S.ogKrapMorgen(washToday: better != null);
    }
  }
  return better == null
      ? S.ogKrapVanaf(tight.weekday)
      : S.ogWachtNietDag(tight.weekday, better.weekday);
}

/// The first-week message's text on a grey day [index] (0 = today), as
/// Today's day card says it ([widgetLowSunLine] in full words).
@visibleForTesting
String greyMorningBody(WeekOutlook week, int index, DateTime notifyUtc,
    {bool tooLittle = false, OffGridOutlook? offGrid, bool laundry = true}) {
  // Review 10 #12: the same decision as Today's head and the widget.
  final h = greyHeadline(week, index, notifyUtc,
      tooLittle: tooLittle, offGrid: offGrid);
  final d = h.day;
  return switch (h.kind) {
    HeadKind.batteryTight =>
      batteryTightLine(offGrid!, h.tight!,
          readUtc: notifyUtc, laundry: laundry),
    HeadKind.tooLittle => S.teWeinigZon(isToday: true),
    // Read on the day it is about.
    // GROUP-L (angle 119): no "de was" without a laundry appliance.
    HeadKind.waitFor => laundry
        ? S.bewaarVoor(
            weekday: d!.day.weekday,
            isTomorrow: h.isTomorrowFor(index),
            venster: outlookWindow(d),
            onzeker: d.uncertain,
          )
        : S.wachtVoor(
            weekday: d!.day.weekday,
            isTomorrow: h.isTomorrowFor(index),
            venster: outlookWindow(d),
            onzeker: d.uncertain,
          ),
    HeadKind.bestChance => laundry
        ? S.besteKans(outlookWindow(d!), isToday: true)
        : S.besteKansApparaten(outlookWindow(d!), isToday: true),
    // update 4 (a50 #12): off-grid has no grid to fall back on.
    HeadKind.generic => greyGenericLine(offGrid: offGrid != null),
  };
}

/// Whether [day] may get a nudge: the user's rhythm (a few of the sunniest
/// days a week) and the days already nudged. A day that already got one
/// (the evening before) may get its morning message too.
///
/// Update 2 (u2msg, D70): [onSteady] is called when the steady sun keeps
/// the day quiet (not the rhythm): "Melding komt niet?" then says so
/// ([MorningWhy.steady]) instead of "niet een van je zonnigste dagen".
/// With "Elke zonnige dag" there is no steady quiet: the store texts and
/// the choice itself promise a message every sunny day.
Future<bool> _nudgeAllowed(
    Settings settings, WeekOutlook week, DateTime now, DateTime day,
    {void Function()? onSteady}) async {
  if (await NudgeLog.has(day)) return true;
  final today = DateTime(now.year, now.month, now.day);
  final index = DateTime.utc(day.year, day.month, day.day)
      .difference(DateTime.utc(today.year, today.month, today.day))
      .inDays;
  // Kernflow B5 (§4, "Vaste zon"): a streak of the same sunny window had
  // its one message; quiet until the window changes. Such a day does not
  // count for the trial either ([NudgeLog.silentDay]).
  final stored = await NudgeLog.steadyStreak();
  if (settings.nudgeRhythm != NudgeRhythm.every &&
      steadyQuiet(week, index, stored: stored, today: isoDay(day)) &&
      !steadyEnds(week, index, stored: stored, today: isoDay(day))) {
    await NudgeLog.markSteadyQuiet(day);
    onSteady?.call();
    return false;
  }
  final before = await NudgeLog.countBefore(day);
  final ok = worthNudge(week, index,
      perWeek: settings.nudgeRhythm.perWeek,
      nudgedLastSixDays: before,
      // Kernflow B5: the safety net after seven days without a message.
      quietWeek: before == 0 &&
          !await NudgeLog.has(DateTime(day.year, day.month, day.day - 7)));
  if (ok) {
    await NudgeLog.mark(day, nudged: true);
    final steady = steadyWindow(week, index);
    if (steady != null) await NudgeLog.setSteadyStreak('${isoDay(day)}|$steady');
  }
  return ok;
}

/// A nudge for [day] was planned (and counted) but is cancelled now, for
/// example because a new forecast made the day grey. Then the day no longer
/// counts for the weekly budget, unless a message about it has already
/// reached the phone (review of 25 October 2026).
Future<void> _release(Settings settings, DateTime now, DateTime day) async {
  if (!nudgeMayHaveReached(await NudgeLog.firstPlannedAt(day), now)) {
    await NudgeLog.mark(day, nudged: false);
    // The cancelled time never came: a later plan starts afresh.
    await NudgeLog.clearPlanned(day);
  }
}

/// Whether a message planned at [firstPlanned] (the earliest one about the
/// day, wall time) may have reached the phone by [now]. It looks at what
/// was really planned, not at today's settings: a time moved later after
/// the message came must not free the day again.
@visibleForTesting
bool nudgeMayHaveReached(DateTime? firstPlanned, DateTime now) =>
    firstPlanned != null && !firstPlanned.isAfter(now);

/// The day the next evening message goes out on. As for the morning: once
/// tonight's message went out, a later evening time waits for tomorrow.
Future<DateTime> _eveningDelivery(Settings settings, DateTime now) async {
  final delivery =
      deliveryDayFor(now, settings.eveningHour, settings.eveningMinute);
  if (delivery.day == now.day && await Notifications.eveningSentToday(now)) {
    return DateTime(now.year, now.month, now.day + 1);
  }
  return delivery;
}

/// The day an evening message delivered on [delivery] is about.
DateTime _eveningAbout(DateTime delivery) =>
    DateTime(delivery.year, delivery.month, delivery.day + 1);

/// The day a morning message is planned for, or null; [atStart]: "Op het
/// moment zelf", that day's message is the start message (update 1,
/// u1msg, C9: then iOS and Android set it ahead, [planAhead]).
Future<({DateTime? day, bool atStart})> _scheduleMorning(
    Settings settings,
    Map<DateTime, List<WeatherStep>> byDay,
    DateTime now,
    WeekOutlook week,
    DateTime? lockAtUtc,
    {List<List<PriceHour>> prices = const [[], []],
    DateTime? fetchedUtc,
    DateTime? runUtc}) async {
  var atStart = false;
  final day = await _scheduleMorningDay(settings, byDay, now, week, lockAtUtc,
      prices: prices,
      fetchedUtc: fetchedUtc,
      runUtc: runUtc,
      onAtStart: () => atStart = true);
  return (day: day, atStart: atStart);
}

Future<DateTime?> _scheduleMorningDay(
    Settings settings,
    Map<DateTime, List<WeatherStep>> byDay,
    DateTime now,
    WeekOutlook week,
    DateTime? lockAtUtc,
    {List<List<PriceHour>> prices = const [[], []],
    DateTime? fetchedUtc,
    DateTime? runUtc,
    required void Function() onAtStart}) async {
  final target = await morningTarget(settings, now);
  // No panels and the time does not matter for the price: nothing to say.
  // Kernflow B9 (§3.6): after "Klopt" to netting, no daily message.
  final silent = dailyMessagesSilent(settings);
  // Kernflow B4 (§4): "De avond ervoor" with a timer that cannot reach
  // the day's sun from the evening: no evening message that brings
  // nothing; that day the message comes in the morning.
  final eveningFallback = !silent &&
      !settings.morningNotification &&
      settings.notifyWhen == NotifyWhen.evening &&
      !noSunPlan(settings) &&
      eveningOutOfReach(settings, planFor(settings, byDay, target), target);
  // Kernflow B4 (§4): without panels "Op het moment zelf" is "Nu
  // goedkoop" ([_scheduleCheapNow]): no morning message on top.
  final cheapMoment = noSunPlan(settings) && cheapNowIsTheMoment(settings);
  final today = DateTime(now.year, now.month, now.day);
  // Update 2 (u2msg, D4): today's message still waits under the morning
  // id (late, or held for later today). Before, a paused or away
  // TOMORROW took it away (the quiet return came before the guards below)
  // and today kept counting for the budget although nothing came.
  final todayLate = await Notifications.morningWaiting(now);
  final todayLater = !todayLate &&
      !sameDate(target, now) &&
      (await Notifications.morningLaterToday(now) ||
          // Today's price message set ahead for the moment its timer
          // reaches the cheap hours (ahead.dart).
          noSunPlan(settings) && await aheadLaterOn(today));
  if ((!settings.morningNotification && !eveningFallback) ||
      silent ||
      cheapMoment) {
    // P046-2 (honderd perspectieven): with only "De avond ervoor" the
    // evening message speaks for its day ([_scheduleEvening] records it);
    // "the morning message is off" pointed at the wrong switch.
    if (silent || !_eveningSpeaks(settings)) {
      await MorningWhyLog.record(
          target, silent ? MorningWhy.noGoodMoment : MorningWhy.off);
    }
    await Notifications.withdrawMorning();
    // Switched off: the day no longer counts for the weekly budget.
    await _release(settings, now, target);
    // Nor today, when its message still waited (switched off on purpose:
    // it goes too).
    if ((todayLate || todayLater) && !sameDate(target, today)) {
      await _release(settings, now, today);
    }
    return null;
  }
  // Today's message is late (inexact, the phone sleeps): rescheduling the
  // same id for tomorrow would lose it. A later run plans tomorrow. Not
  // on a day that is quiet itself (paused or away after it was planned).
  if (todayLate && !settings.quietOn(today)) return today;
  // A message still waits for later today while the next one would be for
  // tomorrow (the message time today has passed, or was moved to a time
  // that has). Review 6, §1.1 and its open edge (R3-A): it is never left
  // as it is. Before, a time moved at 06:00 from 07:30 to 05:30 still sent
  // the 07:30 message with last night's plan. Now it is taken away, and
  // - with panels nothing more comes today: the chosen time has passed,
  //   as on any day the app is set up after its message time;
  // - without panels today's message is made again from the price plan as
  //   it is now: it stays only when it waits on purpose for the moment
  //   the timer can be set ([priceMorningAt]), with today's appliances
  //   and skips; when its time has passed too, nothing comes today.
  // Then the plan goes on to tomorrow's message, at the time in Settings.
  // Update 2 (u2msg, D4): before the quiet return below, so an away
  // period that starts tomorrow keeps tonight's message about today.
  if (todayLater) {
    await Notifications.withdrawMorning();
    if (settings.quietOn(today)) {
      // Update 1 (u1msg): today set to "weg" or paused after its message
      // was planned: not made again; the day is free again.
      await _release(settings, now, today);
    } else if (noSunPlan(settings)) {
      final kept = await _schedulePriceMorning(
          settings, now, today, lockAtUtc, prices);
      // Same id as tomorrow's: a later run plans that one.
      if (kept != null) return kept;
    } else {
      // Never reached the phone: the day is free for the weekly rhythm.
      await _release(settings, now, today);
    }
  }
  // "Even geen meldingen": as off for the paused days, and the day no
  // longer counts for the weekly budget (also no first-week hint).
  if (settings.quietOn(target)) {
    await MorningWhyLog.record(target, MorningWhy.quiet);
    await Notifications.withdrawMorning();
    await _release(settings, now, target);
    // A late message of a day that is quiet itself went with it.
    if (todayLate && !sameDate(target, today)) {
      await _release(settings, now, today);
    }
    return null;
  }
  if (noSunPlan(settings)) {
    return _schedulePriceMorning(settings, now, target, lockAtUtc, prices);
  }
  final planned = planFor(settings, byDay, target);
  // Today's message: not about a run left alone today (r4-w), nor
  // (update 4, a50 #9) about one already marked "Aangezet" / "Timer
  // gezet" on Today: that run is done, as on Today and the widget.
  final plan = planned != null && sameDate(target, now)
      ? planWithoutSkipped(planned, {
          ...await skipsOn(target),
          ...(await sunStarted(settings, target)).keys,
        })
      : planned;
  if (plan == null) {
    // Forecast does not reach the delivery day: no notification beats a
    // notification about the wrong day.
    await MorningWhyLog.record(target, MorningWhy.noForecast);
    await Notifications.withdrawMorning();
    await _release(settings, now, target);
    return null;
  }
  // Group AA (round 5): the moment through placeDateUtc, not
  // placeToUtc(DateTime(...)): that DateTime is on the phone's clock,
  // which cannot hold a time the phone (not the town) skips.
  final notifyUtc = placeDateUtc(target.year, target.month, target.day,
      settings.notifyHour, settings.notifyMinute);
  // The clock time as fields, for the logs.
  final notifyLocal = DateTime(target.year, target.month, target.day,
      settings.notifyHour, settings.notifyMinute);
  // After the trial: nothing (the app and the widget close then too).
  // "Pak vandaag": grey days follow the day the message is about.
  final greyAfter =
      week.grabDay(dayIndex(now, target), nowUtc: notifyUtc) != null;
  // With a price contract: the cheapest moment for what does not fit in
  // the sun, as the price card on Today says it.
  final started = await shiftStarted(settings, target,
      // Review 64: also for tomorrow (runs marked tonight).
      sun: await sunStarted(settings, target));
  final cheapRuns = hourlyOffered(settings) || settings.tariffSchedule != null
      ? pricePlan(settings, target,
              nowUtc: notifyUtc,
              isToday: true,
              sunPlan: plan,
              hours: pricesOf(prices, now, target),
              nextHours: pricesOf(
                  prices, now, DateTime(target.year, target.month, target.day + 1)),
              lastNight: sameDate(target, now)
                  ? await shiftLastNight(settings, target)
                  : const {},
              started: started)
          ?.runs
      : null;
  final cheapPlanned = cheapRuns?.firstOrNull;
  // At the start the timer gives when set at this message, as Today's rows.
  final cheap = cheapPlanned == null
      ? null
      : cheapRunAsSet(cheapPlanned, settings, notifyUtc,
          dryerByHand: priceDryerWaits(
              cheapRuns!,
              {for (final a in settings.toAppliances()) a.id: a},
              started,
              plan,
              notifyUtc));
  // A forecast that will be older than [aheadFreshFor] when the message
  // comes (a cache after failed fetches, an old world pack): no times, as
  // the messages set ahead on iOS (ahead.dart). Times from a forecast of
  // two days ago would read as today's plan.
  // Update 2 (u2msg, D3): one rule ([forecastTooOldAt]).
  final old =
      forecastTooOldAt(notifyUtc, fetchedUtc: fetchedUtc, runUtc: runUtc);
  final built = beforeLock(lockAtUtc, notifyUtc)
      ? buildMorningMessage(plan, notifyUtc,
          greyAfter: greyAfter,
          cheapLine:
              cheap == null ? null : cheapLine(cheap, seenUtc: notifyUtc),
          // c5pkg2 (concurrentie p2-B): the car's line, as Today's card.
          carLine: greyAfter || cheap != null
              ? null
              : morningCarLine(
                  settings, planDay(settings, byDay, target), notifyUtc),
          unknownIds: settings.timerUnknownIds,
          unknownAll: timerUnknown(settings))
      : null;
  // Review 6, §5.7 (R3-A): the first usable day after a grey stretch says
  // "De zon is terug", once, and comes whatever the rhythm.
  final sunBack = built != null &&
      !old &&
      await _sunBackMessage(settings, byDay, target, plan);
  // Kernflow B5 (§4): the last day of a quiet sunny streak closes it.
  final closing = built != null &&
      !old &&
      !sunBack &&
      steadyEnds(week, dayIndex(now, target),
          stored: await NudgeLog.steadyStreak(), today: isoDay(target));
  // The machine whose timer cannot reach the sun: when to switch it on
  // by hand, as Today says it; not one started or left alone today.
  final byHand = handStartsFor(settings, plan, target,
      fromUtc: notifyUtc,
      except: sameDate(target, now)
          ? {
              ...await skipsOn(target),
              ...(await sunStarted(settings, target)).keys,
            }
          : const {});
  final msg0 = built != null && old
      ? (title: S.vooruitTitel, body: S.vooruitTekst)
      : sunBack
          ? sunBackMessage(settings, built, plan, notifyUtc, byHand: byHand)
          : built == null
              // Nobody home and nothing on a timer: what to switch on
              // before leaving.
              ? (old || !beforeLock(lockAtUtc, notifyUtc)
                  ? null
                  : buildLeaveMessage(settings, plan, target, notifyUtc,
                      except: sameDate(target, now)
                          ? {
                              ...await skipsOn(target),
                              ...(await sunStarted(settings, target)).keys,
                            }
                          : const {}))
              // R5-B (user test): every run's hours, and the way to the
              // plan, under the first line.
              : (
                  title: built.title,
                  body: morningBodyWithPlan(built.body, plan, notifyUtc,
                      unknownIds: settings.timerUnknownIds,
                      unknownAll: timerUnknown(settings),
                      byHand: byHand)
                );
  // Review 65: with "Daarna minder zon." at the end ([greyAfter]) the
  // closing line in front would say it twice.
  final msg = msg0 != null && closing && !greyAfter
      ? (title: msg0.title, body: '${S.morgenMinderZon}${S.zinTussen}${msg0.body}')
      : msg0;
  // Review 11.6.1: no use of the sun today (grey, or the heat pump took
  // it), but a price contract with a cheap moment: that moment is the
  // whole advice. The message on the price, as without panels (its own
  // time, rhythm, trial and withdrawal).
  if (msg == null && cheap != null) {
    // Ronde 6, groep AE (AE1): "Op het moment zelf" hides the morning
    // time in Settings. When "Nu goedkoop" comes at the cheap moment of
    // that day, that message is the day's one, as without panels
    // ([cheapNowIsTheMoment]); before, a grey day also sent the price
    // message at the hidden morning time.
    if (await momentCoversGreyDay(settings, target, plan,
        notifyUtc: notifyUtc, lockAtUtc: lockAtUtc, now: now, prices: prices)) {
      await MorningWhyLog.record(target, MorningWhy.noGoodMoment);
      await Notifications.withdrawMorning();
      await _release(settings, now, target);
      return null;
    }
    return _schedulePriceMorning(settings, now, target, lockAtUtc, prices,
        sunPlan: plan);
  }
  if (msg == null) {
    await _release(settings, now, target);
    if (!await _firstWeekMorning(
        settings, week, now, target, notifyUtc, lockAtUtc,
        // Batch 23 (#2): a day the heat pump took the sun is no grey
        // day (the widget and Today show the weather, widget_sync.dart);
        // no grey-day advice for it, and no message: without a price
        // contract there is nothing to plan.
        grey: plan.verdict == DayVerdict.weinigZon ||
            (plan.windowStartUtc == null && !plan.heatingTookTheSun),
        tooLittle: plan.tooLittleSun,
        offGrid: planDay(settings, byDay, target).offGrid,
        hours: pricesOf(prices, now, target))) {
      await MorningWhyLog.record(
          target,
          beforeLock(lockAtUtc, notifyUtc)
              ? MorningWhy.noGoodMoment
              : MorningWhy.trialOver);
      await Notifications.withdrawMorning();
    } else {
      await MorningWhyLog.record(target, MorningWhy.planned, at: notifyLocal);
    }
    return null;
  }
  // Kernflow B4: "Op het moment zelf". When a run is still ahead, the
  // message comes at its start ([_scheduleStartNudge]) instead of now:
  // one message a day. The day counts for the rhythm as a morning would.
  // Update 1 (u1msg, C9): with the same "now" as [_scheduleStartNudge]
  // (before, the hidden morning time: a run at 09:30 with that time at
  // 10:00 sent the start message at 09:30 AND the morning message at
  // 10:00). Once today's start message came, no morning message after it.
  if (settings.notifyWhen == NotifyWhen.moment && !old && !sunBack) {
    final isToday = sameDate(target, now);
    if (isToday && await _startCameToday(target)) {
      await Notifications.withdrawMorning();
      return target;
    }
    final atStart0 = startNudgeFor(settings, plan, target,
        nowUtc: utcNow(),
        lockAtUtc: lockAtUtc,
        started: isToday ? await sunStarted(settings, target) : const {});
    // Update 2 (u2msg, low of D4): the start message must not be too old
    // at its own moment either ([_scheduleStartNudge] drops it then);
    // else the regular morning message comes, not nothing.
    final atStart = atStart0 != null &&
            forecastTooOldAt(atStart0.atUtc,
                fetchedUtc: fetchedUtc, runUtc: runUtc)
        ? null
        : atStart0;
    if (atStart != null) {
      onAtStart();
      await Notifications.withdrawMorning();
      var steady = false;
      if (!await _nudgeAllowed(settings, week, now, target,
          onSteady: () => steady = true)) {
        await MorningWhyLog.record(
            target, steady ? MorningWhy.steady : MorningWhy.rhythm);
        return null;
      }
      await NudgeLog.plannedAt(target, placeTime(atStart.atUtc));
      await MorningWhyLog.record(target, MorningWhy.planned,
          at: placeTime(atStart.atUtc));
      return target;
    }
  }
  // A button "… aangezet" per run the message can still be about (none
  // in a message without times).
  final runs = old
      ? const <MorningAction>[]
      : morningActionRuns(plan, notifyUtc,
          unknownIds: settings.timerUnknownIds,
          unknownAll: timerUnknown(settings));
  var steady = false;
  var allowed = await _nudgeAllowed(settings, week, now, target,
      onSteady: () => steady = true);
  if (!allowed && sunBack) {
    // It counts for the week, as any morning message.
    await NudgeLog.mark(target, nudged: true);
    allowed = true;
  }
  if (!allowed) {
    if (!await _firstWeekMorning(
        settings, week, now, target, notifyUtc, lockAtUtc,
        regular: msg, expiresUtc: plan.doneByUtc, runs: runs)) {
      await MorningWhyLog.record(
          target, steady ? MorningWhy.steady : MorningWhy.rhythm);
      await Notifications.withdrawMorning();
    } else {
      await MorningWhyLog.record(target, MorningWhy.planned, at: notifyLocal);
    }
    return null;
  }
  // P038-0: the first message of a quiet sunny streak says so.
  final opens = !old && !closing && await startsSteadyStreak(settings, target);
  final body = !old &&
          eveningNamedTimer(settings, plan, target, notifyUtc) &&
          await Notifications.eveningOn(
              DateTime(target.year, target.month, target.day - 1))
      ? underFirstLine(msg.body, S.gisterenAlGezet)
      : msg.body;
  final scheduled = await Notifications.scheduleMorning(
    springAfter: springMessagePossible(settings, lockAtUtc: lockAtUtc),
    lockAtUtc: lockAtUtc,
    title: msg.title,
    body: opens
        ? withSteadyOpener(body, week, dayIndex(now, target))
        : body,
    hour: settings.notifyHour,
    minute: settings.notifyMinute,
    expiresUtc:
        old ? null : (built == null ? plan.windowStartUtc : plan.doneByUtc),
    day: target,
    runs: runs,
  );
  // Its time has passed: nothing planned, nothing to record. P028-1: or
  // it would come in the phone's night abroad ([phoneNightAbroad]).
  if (!scheduled) {
    await _release(settings, now, target);
    if (phoneNightAbroad(notifyUtc)) {
      await MorningWhyLog.record(target, MorningWhy.otherZone);
    }
    return null;
  }
  await NudgeLog.plannedAt(target, notifyLocal);
  await MorningWhyLog.record(target, MorningWhy.planned, at: notifyLocal);
  return target;
}

/// Ronde 6, groep AE (AE1): whether, with "Op het moment zelf" and "Nu
/// goedkoop" on, the grey [target] (its sun [plan]) gets "Nu goedkoop"
/// after the hidden morning time [notifyUtc] ([cheapNowFor], as
/// [_scheduleCheapNow] plans it): then no price message at that time.
@visibleForTesting
Future<bool> momentCoversGreyDay(
    Settings settings, DateTime target, DayPlan plan,
    {required DateTime notifyUtc,
    required DateTime? lockAtUtc,
    required DateTime now,
    List<List<PriceHour>> prices = const [[], []]}) async {
  if (settings.notifyWhen != NotifyWhen.moment || !cheapNowOn(settings)) {
    return false;
  }
  final isToday = sameDate(target, now);
  return cheapNowFor(settings, target,
          nowUtc: notifyUtc,
          lockAtUtc: lockAtUtc,
          sunPlan: plan,
          hours: pricesOf(prices, now, target),
          nextHours: pricesOf(
              prices, now, DateTime(target.year, target.month, target.day + 1)),
          lastNight:
              isToday ? await shiftLastNight(settings, target) : const {},
          started: await shiftStarted(settings, target,
              sun: isToday ? await sunStarted(settings, target) : const {})) !=
      null;
}

/// The morning message without panels: the plan on the price for
/// [target] as Today's card will show it at the message's time, with its
/// "Aangezet" / "Timer gezet" buttons. Not on a day the time does not
/// matter, nor when nothing is left to do. As often as the rhythm in
/// Settings asks, spread over the week ([priceNudgeAllowed]): a price plan
/// is much the same every day, so not every day by default. [sunPlan]:
/// with panels, on a day without a run on the sun: only what that plan
/// leaves to the price, as Today's rows. Before, a machine Today ran
/// "vanavond uit je batterij" got the cheap night in the message.
Future<DateTime?> _schedulePriceMorning(Settings settings, DateTime now,
    DateTime target, DateTime? lockAtUtc, List<List<PriceHour>> prices,
    {DayPlan? sunPlan}) async {
  // Group AA (round 5): placeDateUtc, as the morning message with panels.
  final notifyUtc = placeDateUtc(target.year, target.month, target.day,
      settings.notifyHour, settings.notifyMinute);
  final isToday = sameDate(target, now);
  final lastNight = isToday
      ? await shiftLastNight(settings, target)
      : const <String, DateTime>{};
  // Review 64: also for tomorrow ("Start morgen rond 11:00", marked
  // tonight): [ShiftLog.startedFor] takes those for its daytime.
  final started = await shiftStarted(settings, target,
      sun: sunPlan == null ? const {} : await sunStarted(settings, target));
  // When the timer cannot be set yet at the usual time (a cheap night
  // with a 12-hour timer): at the moment it can, the same day.
  // u1surf (C5): with the timer not known the act is a clock time: no
  // waiting for a guessed timer's reach, and no guessed setting.
  final (:price, :plan, :atUtc) = priceMorningPlan(
      settings,
      notifyUtc,
      (at) => pricePlan(settings, target,
          nowUtc: at,
          isToday: true,
          sunPlan: sunPlan,
          hours: pricesOf(prices, now, target),
          nextHours: pricesOf(prices, now,
              DateTime(target.year, target.month, target.day + 1)),
          lastNight: lastNight,
          started: started));
  final atLocal = placeTime(atUtc);
  final msg = plan != null && beforeLock(lockAtUtc, atUtc)
      ? priceMorningMessageFor(settings, price!, plan, atUtc)
      : null;
  if (msg == null) {
    await _release(settings, now, target);
    await MorningWhyLog.record(
        target,
        beforeLock(lockAtUtc, notifyUtc)
            ? MorningWhy.noGoodMoment
            : MorningWhy.trialOver);
    await Notifications.withdrawMorning();
    return null;
  }
  if (!await priceNudgeAllowed(settings, target)) {
    await MorningWhyLog.record(target, MorningWhy.rhythm);
    await Notifications.withdrawMorning();
    return null;
  }
  final scheduled = await Notifications.scheduleMorning(
    springAfter: springMessagePossible(settings, lockAtUtc: lockAtUtc),
    lockAtUtc: lockAtUtc,
    title: msg.title,
    // Fixer 26: as the sun message ([morningBodyWithPlan]): every run
    // with a button has its setting in the text, not only the first.
    body: morningBodyWithPlan(msg.body, plan!, atUtc,
        unknownIds: settings.timerUnknownIds,
        unknownAll: timerUnknown(settings)),
    hour: atLocal.hour,
    minute: atLocal.minute,
    expiresUtc: plan.windowEndUtc,
    day: target,
    runs: morningActionRuns(plan, atUtc,
        unknownIds: settings.timerUnknownIds,
        unknownAll: timerUnknown(settings)),
  );
  // Its time has passed: nothing planned, nothing to record. P028-1: or
  // it would come in the phone's night abroad ([phoneNightAbroad]).
  if (!scheduled) {
    await _release(settings, now, target);
    if (phoneNightAbroad(atUtc)) {
      await MorningWhyLog.record(target, MorningWhy.otherZone);
    }
    return null;
  }
  final plannedLocal = DateTime(
      target.year, target.month, target.day, atLocal.hour, atLocal.minute);
  await NudgeLog.plannedAt(target, plannedLocal);
  await MorningWhyLog.record(target, MorningWhy.planned, at: plannedLocal);
  return target;
}

/// The morning message on the price ([buildPriceMorningMessage]) as
/// [_schedulePriceMorning] sends it. Ronde 8 (AE8): "Op het moment zelf"
/// hides the morning time in Settings; on a price day without a cheap
/// stretch ([PricePlan.cheapWindow] null: "Plan voor vandaag") nothing
/// comes at that hidden time, so null.
({String title, String body})? priceMorningMessageFor(
    Settings settings, PricePlan price, DayPlan plan, DateTime atUtc) {
  if (settings.notifyWhen == NotifyWhen.moment && price.cheapWindow == null) {
    return null;
  }
  return buildPriceMorningMessage(price, plan, atUtc,
      unknownIds: settings.timerUnknownIds,
      unknownAll: timerUnknown(settings));
}

/// Whether [day] gets a morning message about the price plan: the rhythm
/// in Settings, spread evenly (own choice, no source): every day with
/// "every day"; else at most [NudgeRhythm.perWeek] in seven days and not
/// two days close together (three a week: every other day; two: every
/// third day). A day that already got one keeps it.
@visibleForTesting
Future<bool> priceNudgeAllowed(Settings settings, DateTime day) async {
  if (await NudgeLog.has(day)) return true;
  final perWeek = settings.nudgeRhythm.perWeek;
  var ok = perWeek >= 7;
  if (!ok && await NudgeLog.countBefore(day) < perWeek) {
    ok = true;
    for (var i = 1; i < 7 ~/ perWeek; i++) {
      if (await NudgeLog.has(DateTime(day.year, day.month, day.day - i))) {
        ok = false;
        break;
      }
    }
  }
  if (ok) await NudgeLog.mark(day, nudged: true);
  return ok;
}

/// Whether the one quiet first-week message is due for a morning message
/// at [notifyUtc]: from 48 up to 96 hours after the setup ([startUtc], the
/// start of the trial), so on the third morning after it.
@visibleForTesting
bool firstWeekHintDue(DateTime? startUtc, DateTime notifyUtc) {
  if (startUtc == null) return false;
  final d = notifyUtc.difference(startUtc);
  return d >= const Duration(hours: 48) && d < const Duration(hours: 96);
}

/// The one quiet first-week message on a grey day [index] (0 = today),
/// read at [notifyUtc] on [day]: Today's advice ([greyMorningBody]) under
/// "Vandaag geen goed moment voor grote apparaten."
///
/// GROUP-U (angles 207, 210): a home with fixed cheap hours still to come
/// that day hears those instead ("Vandaag goedkoop: 23:00–07:00", as the
/// head of Today's grey day says it). Before, its first message ever said
/// "geen goed moment" and "bewaar de was", while Today showed a plan on
/// the cheap hours.
@visibleForTesting
({String title, String body}) firstWeekGreyMessage(
    Settings settings, WeekOutlook week, int index, DateTime notifyUtc,
    {required DateTime day,
    bool tooLittle = false,
    OffGridOutlook? offGrid,
    List<PriceHour> hours = const []}) {
  // u2plan (D56): cheap hours inside "Niet plannen als je slaapt" are
  // left out by [greyCheapWindows] itself (before: any quiet hours, also
  // a day sleeper's, dropped the night).
  final cheap =
      // u2today (D77): with the day's hourly prices, as Today and the
      // widget lead with them (without, a dynamic contract had none).
      greyCheapWindows(settings, index,
          hours: hours, day: day, fromUtc: notifyUtc);
  if (cheap != null) {
    return (
      title: S.prijsGoedkoopTitel(cheap, isToday: true),
      body: S.tikVoorPlan.trim(),
    );
  }
  return (
    title: S.geenGoedMoment(isToday: true),
    body: greyMorningBody(week, index, notifyUtc,
        tooLittle: tooLittle,
        offGrid: offGrid,
        laundry: ApplianceSpec.anyLaundry(settings.applianceIds)),
  );
}

/// A new user in a grey week would hear nothing for days and wonder
/// whether notifications work. When no morning message has gone out by
/// the third morning after the setup, ONE quiet message goes then: on a
/// grey day ([grey]) the advice of Today ("Bewaar de was voor donderdag",
/// "Beste kans vandaag …"), on a day the budget skipped the [regular]
/// message. It does not count for the budget. True when scheduled.
Future<bool> _firstWeekMorning(Settings settings, WeekOutlook week,
    DateTime now, DateTime target, DateTime notifyUtc, DateTime? lockAtUtc,
    {bool grey = false,
    bool tooLittle = false,
    OffGridOutlook? offGrid,
    ({String title, String body})? regular,
    DateTime? expiresUtc,
    List<MorningAction> runs = const [],
    List<PriceHour> hours = const []}) async {
  if (regular == null && !grey) return false;
  if (!beforeLock(lockAtUtc, notifyUtc)) return false;
  if (!firstWeekHintDue((await Access.load()).trialStartUtc, notifyUtc)) {
    return false;
  }
  if (await Notifications.morningEverSent(placeToUtc(now))) return false;
  // Update 1 (u1msg): "Op het moment zelf" sends the start message, not a
  // morning one: one that came counts as well.
  final startAt = dayRecordAt(
      await SharedPreferencesAsync().getString(startNudgeAtKey));
  if (startAt != null && !startAt.isAfter(utcNow())) return false;
  var msg = regular;
  if (msg == null) {
    final index = DateTime.utc(target.year, target.month, target.day)
        .difference(DateTime.utc(now.year, now.month, now.day))
        .inDays;
    msg = firstWeekGreyMessage(settings, week, index, notifyUtc,
        day: target, tooLittle: tooLittle, offGrid: offGrid, hours: hours);
  }
  return Notifications.scheduleMorning(
    springAfter: springMessagePossible(settings, lockAtUtc: lockAtUtc),
    lockAtUtc: lockAtUtc,
    title: msg.title,
    body: msg.body,
    hour: settings.notifyHour,
    minute: settings.notifyMinute,
    // Gone at the end of the day (built by date fields: DST).
    expiresUtc: expiresUtc ??
        placeDateUtc(target.year, target.month, target.day + 1),
    day: target,
    // The regular message keeps its buttons; the grey-day advice has none.
    runs: regular == null ? const [] : runs,
  );
}

/// Off-grid with the warning on and messages not switched off. Also for
/// the evening run's time (registration.dart, update 1, u1msg, C10).
bool offGridWarns(Settings s) =>
    (s.offGrid?.warnEvening ?? false) &&
    (s.morningNotification || s.eveningNotification);

/// The heads-up the evening before a tight off-grid day [about]
/// ([buildOffGridWarning]), or null: on the grid, switched off, a quiet
/// day ("Even geen meldingen"), after the trial, or not tight.
@visibleForTesting
({String title, String body})? offGridEveningWarning(Settings settings,
    Map<DateTime, List<WeatherStep>> byDay, DateTime about,
    {required DateTime? lockAtUtc,
    required DateTime deliveryUtc,
    DateTime? fetchedUtc,
    DateTime? runUtc}) {
  if (!offGridWarns(settings) || settings.quietOn(about)) return null;
  if (!beforeLock(lockAtUtc, deliveryUtc)) return null;
  // Fixer 28: no battery figure for "morgen" from a forecast too old by
  // then (a cache after failed fetches), as the evening message
  // ([forecastTooOldAt]).
  if (forecastTooOldAt(deliveryUtc, fetchedUtc: fetchedUtc, runUtc: runUtc)) {
    return null;
  }
  final d = planDay(settings, byDay, about);
  final outlook = d.offGrid;
  if (outlook == null || !d.hasForecast) return null;
  return buildOffGridWarning(outlook, d.budget);
}

/// r4-m1 (review 4, #34): whether the evening message about [about] stays
/// away because the week schedule says someone is home that day and the
/// morning message is on. Without a schedule: never (as before).
@visibleForTesting
bool eveningSkipsHomeDay(Settings s, DateTime about) =>
    s.weekHome != null && s.morningNotification && s.homeOn(about);

/// Ronde 8 (AE9): with "Beide" (morning and evening message on), the
/// evening message about [about] stays away when all it would say is
/// "vanavond hoeft niets, zet de timer morgen" (the first run's timer
/// does not reach from the evening, and it can be set only on [about]
/// itself: [buildEveningMessage]'s "vanavond hoef je niets te doen" or
/// "Stel hem morgen in vanaf 09:00"); the morning message of that day
/// says it anyway. Not when the timer can still be set later tonight
/// ("Stel hem in vanaf 23:00": an act tonight), nor with the timer not
/// known (the evening message then says "laat hem rond 10:00 starten").
@visibleForTesting
bool eveningLeftToMorning(Settings settings, DayPlan? plan, DateTime about) {
  if (!settings.morningNotification ||
      !settings.eveningNotification ||
      timerUnknown(settings) ||
      plan == null ||
      plan.verdict == DayVerdict.weinigZon ||
      plan.windowStartUtc == null ||
      plan.runs.isEmpty) {
    return false;
  }
  final deliveryUtc = placeDateUtc(about.year, about.month, about.day - 1,
      settings.eveningHour, settings.eveningMinute);
  final from = leadFirst(runViews(plan, deliveryUtc)).first.settableFromUtc;
  return from != null &&
      !sameDate(placeFields(from), placeFields(deliveryUtc));
}

/// Group BL: with the evening before and the morning both on, whether the
/// evening message about [about] gave a setting for the timer of the run
/// the morning message at [notifyUtc] leads with. Whoever set it then
/// reads "zet de timer op 6 uur" again with another number of hours; one
/// line says to leave it ([Strings.gisterenAlGezet]).
@visibleForTesting
bool eveningNamedTimer(
    Settings settings, DayPlan plan, DateTime about, DateTime notifyUtc) {
  if (settings.notifyWhen != NotifyWhen.both ||
      settings.offGrid != null ||
      plan.verdict == DayVerdict.weinigZon ||
      plan.runs.isEmpty ||
      timerUnknown(settings)) {
    return false;
  }
  RunView? lead(DateTime at) => leadFirst([
        for (final v in runViews(plan, at))
          if (!v.over) v,
      ], unknownIds: settings.timerUnknownIds)
          .firstOrNull;
  final evening = lead(placeDateUtc(about.year, about.month, about.day - 1,
      settings.eveningHour, settings.eveningMinute));
  final morning = lead(notifyUtc);
  return evening != null &&
      morning?.applianceId == evening.applianceId &&
      evening.instr.kind != TimerKind.none &&
      evening.settableFromUtc == null &&
      !runTimerUnknownIn(settings, evening);
}

/// True when an evening message is scheduled for tonight (or one already
/// went out tonight). [morningDay] is the day the morning message is
/// planned for: its count stays.
Future<bool> _scheduleEvening(
    Settings settings,
    Map<DateTime, List<WeatherStep>> byDay,
    DateTime now,
    WeekOutlook week,
    DateTime? lockAtUtc,
    {DateTime? morningDay,
    List<List<PriceHour>> prices = const [[], []],
    DateTime? fetchedUtc,
    DateTime? runUtc}) async {
  // Delivered at the next evening time; it describes the day AFTER it.
  final h = settings.eveningHour, m = settings.eveningMinute;
  // Tonight's message is late (inexact): leave it, it is tonight's one.
  if ((settings.eveningNotification || offGridWarns(settings)) &&
      await Notifications.eveningWaiting(now)) {
    return true;
  }
  final delivery = await _eveningDelivery(settings, now);
  // Tonight's message already went out (or was due), also when the time
  // has simply passed: the weekly message must not come on top of it.
  final sentTonight = await Notifications.eveningSentToday(now);
  final about = _eveningAbout(delivery);
  // Off-grid: a tight day ahead goes before the usual evening message
  // (one message an evening). It is a warning, not a nudge: it does not
  // count for the weekly rhythm.
  final warning = offGridEveningWarning(settings, byDay, about,
      lockAtUtc: lockAtUtc,
      deliveryUtc: placeDateUtc(delivery.year, delivery.month,
          delivery.day, settings.eveningHour, settings.eveningMinute),
      fetchedUtc: fetchedUtc,
      runUtc: runUtc);
  if (warning != null) {
    // Review 64: not planned (the phone's night abroad): none tonight.
    if (!await Notifications.scheduleEvening(
        springAfter: springMessagePossible(settings, lockAtUtc: lockAtUtc),
        lockAtUtc: lockAtUtc,
        title: warning.title,
        body: warning.body,
        hour: settings.eveningHour,
        minute: settings.eveningMinute,
        day: delivery)) {
      return sentTonight;
    }
    return sentTonight || delivery.day == now.day;
  }
  // r4-m2 (review 4, #43): without panels, a message about a cheap night.
  if (settings.eveningNotification && priceMorningPossible(settings)) {
    if (morningDay != about) await _release(settings, now, about);
    return _schedulePriceEvening(settings, now, delivery, lockAtUtc, prices,
        sentTonight: sentTonight, morningDay: morningDay);
  }
  if (!settings.eveningNotification ||
      noSunPlan(settings) ||
      settings.timingQuiet) {
    await Notifications.withdrawEvening();
    // Switched off: the day no longer counts for the weekly budget.
    if (morningDay != about) await _release(settings, now, about);
    return false;
  }
  // Paused or away: no message about a quiet day. Update 3 (u3msg): one
  // rule for a pause and an away period, gated on the day the message is
  // ABOUT (as the price evening message, whose night is its own day, and
  // the evening messages set ahead, ahead.dart): on the last quiet day the
  // evening message about the first day back comes, so tomorrow's advice
  // is there (internal notes, "rustige terugkeer"). Update 2 had
  // kept it away on the last day of a pause only.
  if (settings.quietOn(about)) {
    await _eveningWhy(settings, about, MorningWhy.quiet);
    await Notifications.withdrawEvening();
    if (morningDay != about) await _release(settings, now, about);
    return sentTonight;
  }
  // r4-m1 (review 4, #34): with a week schedule the heads-up the evening
  // before is for the days away; a day at home has the morning message.
  if (eveningSkipsHomeDay(settings, about)) {
    await Notifications.withdrawEvening();
    if (morningDay != about) await _release(settings, now, about);
    return sentTonight;
  }
  final plan = planFor(settings, byDay, about);
  // Kernflow B4 (§4): out of the timer's reach tonight, the morning
  // message takes this day ([_scheduleMorning]).
  // Ronde 8 (AE9): only when the morning message about that day is
  // planned ([morningDay]): after the trial, on a day the rhythm skips,
  // the evening message still comes.
  if ((settings.notifyWhen == NotifyWhen.evening &&
          eveningOutOfReach(settings, plan, about)) ||
      (morningDay == about && eveningLeftToMorning(settings, plan, about))) {
    await Notifications.withdrawEvening();
    if (morningDay != about) await _release(settings, now, about);
    return sentTonight;
  }
  final deliveryUtc =
      placeDateUtc(delivery.year, delivery.month, delivery.day, h, m);
  // After the trial: nothing (the app and the widget close then too).
  // Update 1 (u1msg): nor from a forecast older than [aheadFreshFor] by
  // then (a cache after failed fetches): tomorrow's times from a forecast
  // of two days ago would read as a plan; the morning says "open the app".
  // Update 2 (u2msg, D3): one rule ([forecastTooOldAt]).
  final stale =
      forecastTooOldAt(deliveryUtc, fetchedUtc: fetchedUtc, runUtc: runUtc);
  final msg = plan == null || stale || !beforeLock(lockAtUtc, deliveryUtc)
      ? null
      : buildEveningMessage(plan, deliveryUtc,
          greyAfter: week.grabDay(dayIndex(now, about)) != null,
          unknownAll: timerUnknown(settings),
          byHand: handStartsFor(settings, plan, about, fromUtc: deliveryUtc)
              .isNotEmpty);
  // A later run on Sunday evening: the weekly message has (or will have)
  // gone out today, so no evening message on top (at most two a day).
  // Update 1 (u1msg): the same for the month message on the 1st.
  final weeklyToday = delivery.day == now.day &&
      now.hour >= 19 &&
      (await Notifications.weeklyScheduledFor() == isoDay(now) ||
          await monthScheduledFor() == isoDay(now));
  if (msg == null || weeklyToday) {
    if (msg == null) {
      await _eveningWhy(
          settings,
          about,
          !beforeLock(lockAtUtc, deliveryUtc)
              ? MorningWhy.trialOver
              : plan == null || stale
                  ? MorningWhy.noForecast
                  : MorningWhy.noGoodMoment);
    }
    await Notifications.withdrawEvening();
    if (morningDay != about) await _release(settings, now, about);
    return sentTonight;
  }
  if (!await _nudgeAllowed(settings, week, now, about)) {
    await _eveningWhy(settings, about, MorningWhy.rhythm);
    await Notifications.withdrawEvening();
    return sentTonight;
  }
  // BACKLOG-DEVICES (B3, on in 1.0: kEveningBattery): tonight's run from
  // the home battery, one line under the message about tomorrow.
  // Update 1 (u1msg, C52): not about a run left alone today ("Vandaag
  // niet"), as the morning message ([planWithoutSkipped]); nor about a
  // run already started today ("Aangezet" / "Timer gezet").
  final tonightPlan =
      eveningBatteryEnabled ? planFor(settings, byDay, delivery) : null;
  final batteryLine = tonightPlan != null
      ? eveningBatteryLine(
          planWithoutSkipped(tonightPlan, {
            ...await skipsOn(delivery),
            ...(await sunStarted(settings, delivery)).keys,
          }),
          deliveryUtc)
      : null;
  // P038-0: the first message of a quiet sunny streak says so.
  final opens = await startsSteadyStreak(settings, about);
  // Review 64: not planned (the phone's night abroad): the day does not
  // count for the rhythm, nor as a message that was not tapped.
  if (!await Notifications.scheduleEvening(
      springAfter: springMessagePossible(settings, lockAtUtc: lockAtUtc),
      lockAtUtc: lockAtUtc,
      title: msg.title,
      body: withEveningBattery(
          opens
              ? withSteadyOpener(msg.body, week, dayIndex(now, about))
              : msg.body,
          batteryLine),
      hour: h,
      minute: m,
      day: delivery)) {
    if (morningDay != about) await _release(settings, now, about);
    return sentTonight;
  }
  await NudgeLog.plannedAt(
      about, DateTime(delivery.year, delivery.month, delivery.day, h, m));
  await _eveningWhy(settings, about, MorningWhy.planned,
      at: DateTime(delivery.year, delivery.month, delivery.day, h, m));
  return sentTonight || delivery.day == now.day;
}

/// P046-2 (honderd perspectieven): the evening message is the day's only
/// daily message ("De avond ervoor" alone).
bool _eveningSpeaks(Settings settings) =>
    !settings.morningNotification && settings.eveningNotification;

/// P046-2: what became of the evening message about [about], for "Melding
/// komt niet?", when it is the day's only daily message. With the morning
/// message on too, the morning keeps its own record.
Future<void> _eveningWhy(Settings settings, DateTime about, MorningWhy why,
    {DateTime? at}) async {
  if (!_eveningSpeaks(settings)) return;
  await MorningWhyLog.record(about, why, at: at);
}

/// Update 1 (u1msg, C52): whether a morning message about [delivery]
/// already speaks for its night, so the price evening message at [h]:[m]
/// stays away. Any morning message planned for that day counts, also one
/// moved past the evening time ([priceMorningAt] can move it to 19:00 or
/// later): before, only one planned before the evening time did, and two
/// messages came about one night. [morningDay]: the day this run planned
/// its morning message for.
///
/// Update 2 (u2msg, D6): only morning messages count: one this run
/// planned, one the phone still holds for that day, or today's that
/// already came ([Notifications.morningSentToday]). Before, any earlier
/// record of the day in [NudgeLog] counted, also the evening message's
/// own at an earlier evening time: moving the evening time from 21:00 to
/// 20:00 at 19:00 took tonight's message away for good. [h]:[m] is kept
/// for the callers; the evening's own record no longer matters.
@visibleForTesting
Future<bool> priceMorningCovers(DateTime delivery, int h, int m,
    {DateTime? morningDay}) async {
  if (morningDay != null && sameDate(morningDay, delivery)) return true;
  if (await Notifications.pendingMorningDay() == isoDay(delivery)) {
    return true;
  }
  final now = placeNow();
  return sameDate(delivery, now) && await Notifications.morningSentToday(now);
}

/// r4-m2 (review 4, #43): the evening message without panels, on
/// [delivery] at the evening time: only when the coming night really is
/// the cheapest moment ([buildPriceEveningMessage]: "Vannacht goedkoop
/// 02:00–05:00", and what to set). The plan on the price as Today's card
/// makes it from that moment, so the quiet hours ("Niet plannen tussen")
/// hold; not on a paused day ("Even geen meldingen"), nor on a day the
/// morning message already went about; and it counts for the rhythm in
/// Settings like the morning message on the price ([priceNudgeAllowed],
/// for [delivery]: the night is that day's plan).
Future<bool> _schedulePriceEvening(Settings settings, DateTime now,
    DateTime delivery, DateTime? lockAtUtc, List<List<PriceHour>> prices,
    {required bool sentTonight, DateTime? morningDay}) async {
  final h = settings.eveningHour, m = settings.eveningMinute;
  final deliveryUtc =
      placeDateUtc(delivery.year, delivery.month, delivery.day, h, m);
  Future<bool> none() async {
    await Notifications.withdrawEvening();
    if (morningDay != delivery) await _release(settings, now, delivery);
    return sentTonight;
  }

  // r5-a (review 5, §2.7): quiet hours over the whole night leave no
  // cheap night to tell; Settings says so at the switch.
  if (settings.quietOn(delivery) ||
      quietKeepsNightFree(settings) ||
      !beforeLock(lockAtUtc, deliveryUtc)) {
    // P046-2: why, for "Melding komt niet?" (as the sun route).
    await _eveningWhy(
        settings,
        delivery,
        !beforeLock(lockAtUtc, deliveryUtc)
            ? MorningWhy.trialOver
            : MorningWhy.quiet);
    return none();
  }
  // A morning message about this day (planned before the evening time)
  // already gave its plan, the night with it: one message a day is
  // enough. A fixed night tariff is cheap every night; this is for the
  // days without one (the rhythm) and for tomorrow's hourly prices, which
  // come in the afternoon.
  if (await priceMorningCovers(delivery, h, m, morningDay: morningDay)) {
    return none();
  }
  final nextHours = pricesOf(
      prices, now, DateTime(delivery.year, delivery.month, delivery.day + 1));
  // Fixer 29 (review 71): hourly prices, but the next day's file (most
  // of the night) not in yet (before kTomorrowPricesFromHour, or late):
  // the night cannot be compared, so no "Vannacht goedkoop" from half a
  // night. A later run with that file plans it.
  if (settings.dynamicContract && nextHours.isEmpty) {
    await _eveningWhy(settings, delivery, MorningWhy.noGoodMoment);
    return none();
  }
  final price = pricePlan(settings, delivery,
      nowUtc: deliveryUtc,
      isToday: true,
      hours: pricesOf(prices, now, delivery),
      nextHours: nextHours,
      lastNight: sameDate(delivery, now)
          ? await shiftLastNight(settings, delivery)
          : const {},
      started: sameDate(delivery, now)
          ? await shiftStarted(settings, delivery)
          : const {});
  final msg = price == null || price.runs.isEmpty
      ? null
      : buildPriceEveningMessage(
          price, pricePlanAsDay(price, settings), deliveryUtc,
          // u1surf (C5): a clock time while the timer is not known.
          unknownIds: settings.timerUnknownIds,
          unknownAll: timerUnknown(settings));
  if (msg == null) {
    await _eveningWhy(settings, delivery, MorningWhy.noGoodMoment);
    return none();
  }
  if (!await priceNudgeAllowed(settings, delivery)) {
    await _eveningWhy(settings, delivery, MorningWhy.rhythm);
    await Notifications.withdrawEvening();
    return sentTonight;
  }
  // Review 64: not planned (the phone's night abroad): as no message.
  if (!await Notifications.scheduleEvening(
      springAfter: springMessagePossible(settings, lockAtUtc: lockAtUtc),
      lockAtUtc: lockAtUtc,
      title: msg.title,
      body: msg.body,
      hour: h,
      minute: m,
      day: delivery,
      aboutTonight: true)) {
    return none();
  }
  await NudgeLog.plannedAt(
      delivery, DateTime(delivery.year, delivery.month, delivery.day, h, m));
  await _eveningWhy(settings, delivery, MorningWhy.planned,
      at: DateTime(delivery.year, delivery.month, delivery.day, h, m));
  return sentTonight || delivery.day == now.day;
}
