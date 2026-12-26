import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/day_inputs.dart';
import '../core/day_plan.dart';
import '../core/place_clock.dart';
import 'nudge_log.dart';
import '../core/price_advice.dart';
import '../core/price_plan.dart';
import '../core/run_view.dart';
import '../core/run_clock.dart' show namedStartUtc, runTimerUnknownIn;
import '../core/tariff.dart';
import '../data/clock_style_store.dart';
import '../data/access.dart';
import '../data/day_skips.dart';
import '../data/brightsky.dart';
import '../data/hour_prices.dart';
import '../data/forecast_cache.dart';
import '../data/plan_anchor_store.dart';
import '../data/settings.dart';
import '../data/run_log.dart';
import '../data/shift_log.dart';
import '../data/sun_log.dart';
import '../data/typical_year_store.dart';
import '../feedback/error_log.dart';
import '../l10n/strings.dart';
import '../sync/sync.dart';
import 'notifications.dart';
import 'scheduler.dart' show awaitsReplan, rankedPrices, replanAfterTap;
import 'scheduler/common.dart' show noSunPlan;
import 'scheduler/widget_texts.dart' show rowAnchorFor;
import 'widget_sync.dart';

// Taps on the morning and evening messages: the "Wasmachine aangezet"
// button logs the run without opening the app (as "Aangezet" on Today
// does), and a tap on the text opens the app on the day it is about.

/// What a message carries for a tap: which day it is about and, for the
/// morning message, its "Aangezet" buttons and its own text (to show it
/// again with one button less).
class MessagePayload {
  static const morning = 'ochtend';
  static const evening = 'avond';

  /// Not a message: the "Timer gezet" button on the home-screen widget
  /// (WidgetActionReceiver.kt). Its tap logs as the morning message's
  /// button does, but there is no message to show again.
  static const widget = 'widget';

  /// The test message from Settings (review 6, §5.1): a tap only opens
  /// the app.
  static const test = 'proef';

  /// Review 6, §5.6 (R3-A): the message at the start moment of an
  /// appliance without a timer ("Wasdroger: Zet nu aan"). Its button logs
  /// as the morning message's; it has a place of its own on the phone.
  static const startNudge = 'start';

  /// Review 6, §3.6 (R4-A): the reminder the user asked for ("Herinner
  /// me om 13:00"), with the button "Timer gezet". Its own place on the
  /// phone, as [startNudge].
  static const reminder = 'herinner';

  /// The mark in [undo] for "Vandaag niet" (no single appliance).
  static const undoSkip = '*';

  /// [morning], [evening], [widget], [test] or [startNudge].
  final String kind;

  /// The day the message is about, 'yyyy-mm-dd' on the roof's clock.
  final String day;

  /// The appliances with an "Aangezet" button, in order.
  final List<String> runs;

  /// Those of [runs] whose button says "Timer gezet" (decided when the
  /// message was made: [morningActionRuns]). Null in a message from an
  /// older version: then by whether the appliance has a timer.
  final List<String>? timers;
  final String title;
  final String body;

  /// When the message goes away by itself (ms since epoch), if it does.
  final int? untilMs;

  /// Review 6, §5.4 (R3-A): the message has a last button "Vandaag niet"
  /// for the runs still open ([runs]).
  final bool skip;

  /// Review 6, §5.3 (R3-A): what "Ongedaan maken" in this message takes
  /// back: the appliance whose run was just noted, or [undoSkip] for
  /// "Vandaag niet" (then [runs] are the runs it left alone). Null: no
  /// such button.
  final String? undo;

  /// Update 2 (u2msg, D4): the place on the phone of a message set ahead
  /// (its id); null: the kind's own place.
  final int? id;

  const MessagePayload({
    required this.kind,
    required this.day,
    this.runs = const [],
    this.timers,
    this.title = '',
    this.body = '',
    this.untilMs,
    this.skip = false,
    this.undo,
    this.id,
  });

  MessagePayload withRuns(List<String> r) => MessagePayload(
      kind: kind,
      day: day,
      runs: r,
      timers: timers,
      title: title,
      body: body,
      untilMs: untilMs,
      skip: skip,
      undo: undo,
      id: id);

  /// This payload with [t] as its title (with the house name, as shown).
  MessagePayload withTitle(String t) => MessagePayload(
      kind: kind,
      day: day,
      runs: runs,
      timers: timers,
      title: t,
      body: body,
      untilMs: untilMs,
      skip: skip,
      undo: undo,
      id: id);

  /// This payload with "Ongedaan maken" for [what] (null: without).
  MessagePayload withUndo(String? what) => MessagePayload(
      kind: kind,
      day: day,
      runs: runs,
      timers: timers,
      title: title,
      body: body,
      untilMs: untilMs,
      skip: skip,
      undo: what,
      id: id);

  String encode() => jsonEncode({
        'k': kind,
        'd': day,
        if (runs.isNotEmpty) 'r': runs,
        if (timers != null) 'tm': timers,
        if (title.isNotEmpty) 't': title,
        if (body.isNotEmpty) 'b': body,
        if (untilMs != null) 'u': untilMs,
        if (skip) 'n': true,
        if (undo != null) 'z': undo,
        if (id != null) 'i': id,
      });

  /// Null for anything that is not such a payload (an old message, none).
  static MessagePayload? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final day = j['d'];
      final kind = j['k'];
      if (day is! String || kind is! String) return null;
      // The actions parse the day only after logging and dismissing: a
      // payload with a broken day is refused here, before anything runs.
      if (DateTime.tryParse(day) == null) return null;
      return MessagePayload(
        kind: kind,
        day: day,
        runs: [
          for (final r in (j['r'] as List? ?? const []))
            if (r is String) r
        ],
        timers: j['tm'] is List
            ? [
                for (final r in j['tm'] as List)
                  if (r is String) r
              ]
            : null,
        title: j['t'] is String ? j['t'] as String : '',
        body: j['b'] is String ? j['b'] as String : '',
        untilMs: (j['u'] as num?)?.toInt(),
        skip: j['n'] == true,
        undo: j['z'] is String ? j['z'] as String : null,
        id: j['i'] is int ? j['i'] as int : null,
      );
    } catch (e) {
      // A button that does nothing leaves a trace (type only: the payload
      // holds the message text).
      unawaited(logError('payload.decode', e, typeOnly: true));
      return null;
    }
  }
}

/// The words on the button for [applianceId] in the morning message, as
/// the button on Today says them: "Wasmachine: timer gezet" when the act
/// is setting a timer ([MorningAction.timer]), else "Wasmachine aangezet".
String runActionLabel(String applianceId, {required bool timer}) => timer
    ? S.actieTimerGezet(S.applianceName(applianceId))
    : S.actieAangezet(S.applianceName(applianceId));

/// The chosen appliances that have a timer, from the stored settings: the
/// labels of a message from an older version ([MessagePayload.timers]
/// null).
Future<Set<String>> timerRunIds() async {
  try {
    final s = await Settings.load();
    if (s == null) return const {};
    return {
      for (final a in s.toAppliances())
        if (a.timerKind != TimerKind.none) a.id
    };
  } catch (e) {
    await logError('timers.read', e, typeOnly: true);
    return const {};
  }
}

const _actionPrefix = 'aangezet:';

/// The id of the "Aangezet" button for [applianceId].
String actionIdFor(String applianceId) => '$_actionPrefix$applianceId';

/// The appliance of an "Aangezet" button, or null for another tap.
String? applianceOfAction(String? actionId) =>
    actionId != null && actionId.startsWith(_actionPrefix)
        ? actionId.substring(_actionPrefix.length)
        : null;

const _undoPrefix = 'ongedaan:';

/// The id WidgetActionReceiver.kt sends for "Ongedaan maken" on the
/// widget (review 4, #31; r4-w).
String widgetUndoActionId(String applianceId) => '$_undoPrefix$applianceId';

/// The appliance of an "Ongedaan maken" tap on the widget, or null.
String? applianceOfUndo(String? actionId) =>
    actionId != null && actionId.startsWith(_undoPrefix)
        ? actionId.substring(_undoPrefix.length)
        : null;

/// R8 #15: in [MessagePayload.timers], the mark before an appliance whose
/// button says "Geregeld" (the head is a clock time, the timer unknown).
const clockMark = '~';

/// The button's words for [applianceId] with the [timers] of a payload:
/// "Geregeld" for a clock-time head, else as [runActionLabel].
String runActionLabelIn(String applianceId, Set<String> timers) =>
    timers.contains('$clockMark$applianceId')
        ? S.actieGeregeld(S.applianceName(applianceId))
        : runActionLabel(applianceId, timer: timers.contains(applianceId));

/// The id of the button "Vandaag niet" in a message (review 6, §5.4).
const skipActionId = 'vandaagniet';

/// iOS: the id of the button set for a message with "Aangezet" buttons
/// for [runs] (in order; "Timer gezet" for those in [timers]): iOS shows
/// buttons from a set (category) the app declares beforehand, and the
/// words differ per run. Example: `sm|wasmachine:t|vaatwasser:a`.
/// With [skip] a last button "Vandaag niet" (`|!n`), with [undo]
/// "Ongedaan maken" for that appliance (`|wasmachine:u`).
String darwinCategoryId(List<String> runs, Set<String> timers,
        {bool skip = false, String? undo}) =>
    [
      'sm',
      for (final r in runs)
        '$r:${timers.contains('$clockMark$r') ? 'g' : timers.contains(r) ? 't' : 'a'}',
      if (skip) '!n',
      if (undo != null) '$undo:u',
    ].join('|');

/// The button set behind [id] ([darwinCategoryId]), with the words in the
/// current language; null for any other id. The buttons log in the
/// background, as on Android (no "open the app" option).
DarwinNotificationCategory? darwinCategory(String id) {
  final parts = id.split('|');
  if (parts.length < 2 || parts.first != 'sm') return null;
  final actions = <DarwinNotificationAction>[];
  // As on Android: "not today (all)" when the message holds more runs.
  final runCount =
      parts.skip(1).where((p) => p != '!n' && !p.endsWith(':u')).length;
  for (final p in parts.skip(1)) {
    if (p == '!n') {
      actions.add(DarwinNotificationAction.plain(skipActionId,
          runCount > 1 ? S.vandaagNietAlle : S.vandaagNiet));
      continue;
    }
    final i = p.lastIndexOf(':');
    if (i <= 0) return null;
    final run = p.substring(0, i);
    if (p.substring(i + 1) == 'u') {
      actions.add(DarwinNotificationAction.plain(
          widgetUndoActionId(run), S.ongedaanMaken));
      continue;
    }
    final code = p.substring(i + 1);
    actions.add(DarwinNotificationAction.plain(
        actionIdFor(run),
        code == 'g'
            ? S.actieGeregeld(S.applianceName(run))
            : runActionLabel(run, timer: code == 't')));
  }
  return DarwinNotificationCategory(id, actions: actions);
}

/// Update 2 (u2settings, D8): the words on every button of the sets
/// [ids], in the current language. iOS keeps a set's words from when it
/// was declared; when these change (another language, a renamed own
/// appliance) the sets are declared again (Notifications._useCategory).
String darwinCategoryWords(List<String> ids) => [
      for (final id in ids)
        for (final a in darwinCategory(id)?.actions ??
            const <DarwinNotificationAction>[])
          a.title
    ].join('\u0001');

enum ActionOutcome {
  /// Logged now.
  logged,

  /// Already logged that day (on this phone or a housemate's): nothing
  /// changes, as a second tap must not count twice.
  alreadyLogged,

  /// The message is about another day than today (tapped after
  /// midnight): nothing is logged. "Aangezet" means now, and a run of
  /// yesterday no longer helps any plan.
  otherDay,

  /// After the trial without a purchase: messages are a paid part.
  locked,

  /// Left alone today ("Vandaag niet" or "Al gedaan (niet op zon)",
  /// data/day_skips.dart; r4-w): nothing is logged, as on Today, where
  /// a skipped run never counts as a saving. The message says
  /// "Genoteerd" as for a run already logged.
  skipped,

  /// No setup, or the appliance is no longer chosen.
  unknown,
}

/// Logs [applianceId] for [day] ('yyyy-mm-dd', the day the message is
/// about) as "Aangezet" on Today does: with the start the card shows at
/// this moment ([runView]), so a dryer waits for it. Only for today on the
/// roof's clock (set the roof's zone first), and only while unlocked.
///
/// Without panels the plan is on the price: the run goes to the log of
/// runs in the cheap hours ([ShiftLog]), as on Today's card.
///
/// [named] (group BL): the button said "Timer gezet" in the morning
/// message or on the widget: the start behind the finish named there
/// ([namedStartUtc]), when that is still to come.
Future<ActionOutcome> logRunFromMessage(
    Settings? settings, String day, String applianceId,
    {RunSource source = RunSource.message, bool named = false}) async {
  if (settings == null) return ActionOutcome.unknown;
  final now = placeNow();
  final today = DateTime(now.year, now.month, now.day);
  if (isoDay(today) != day) return ActionOutcome.otherDay;
  if (!(await Access.load()).unlocked(utcNow())) return ActionOutcome.locked;
  final appliances = settings.toAppliances();
  if (!appliances.any((a) => a.id == applianceId)) {
    return ActionOutcome.unknown;
  }
  // "Vandaag niet" / "Al gedaan (niet op zon)": the others plan around
  // it as on Today (no start, pushes nothing).
  final skips = await _skipsOf(today);
  if (onPricePlan(settings)) {
    return _logShift(settings, today, applianceId, skips, source, named);
  }
  final log = await SunLog.load();
  if (log.isLogged(today, applianceId)) return ActionOutcome.alreadyLogged;
  if (skips.contains(applianceId)) return ActionOutcome.skipped;
  final started = <String, DateTime?>{
    for (final id in skips) id: null,
    for (final a in appliances)
      if (log.isLogged(today, a.id)) a.id: log.shownStart(today, a.id),
  };
  final (start, plan) =
      await _shownStart(settings, today, applianceId, started,
          named: named, widget: source == RunSource.widget);
  // The log and the widget, as every "Aangezet" (data/run_log.dart).
  await logRun(today, applianceId, source,
      shownStartUtc: start,
      kwhOf: settings.planContext().sunRunKwh,
      // What it saves at that start; without a forecast the plan does not
      // know, and nothing counts as saved (never more than it was).
      savedKwh: loggedSavedKwh(settings, plan, applianceId, start));
  return ActionOutcome.logged;
}

/// Today's skipped runs ([DaySkips]); none when they cannot be read.
Future<Set<String>> _skipsOf(DateTime today) async {
  try {
    return (await DaySkips.load(today)).keys.toSet();
  } catch (e) {
    await logError('skips.read', e, typeOnly: true);
    return const {};
  }
}

/// Takes back [applianceId]'s run of [day] ('yyyy-mm-dd') that the
/// widget's button logged, as "Ongedaan maken" on Today does: out of the
/// sun log (and its totals), or without panels out of the cheap-hours
/// log. Only today on the roof's clock. True when a run was taken back.
Future<bool> unlogRunFromWidget(
    Settings? settings, String day, String applianceId) async {
  if (settings == null) return false;
  final now = placeNow();
  final today = DateTime(now.year, now.month, now.day);
  if (isoDay(today) != day) return false;
  if (onPricePlan(settings)) {
    final log = await ShiftLog.load();
    if (!log.has(day, applianceId)) return false;
    await log.remove(day, applianceId);
    return true;
  }
  final log = await SunLog.load();
  if (!log.isLogged(today, applianceId)) return false;
  await log.unlogDone(today, applianceId,
      kwhOf: settings.planContext().sunRunKwh);
  return true;
}

/// A household without panels (on the grid): its plan is on the price
/// (core/price_plan.dart), its runs go to the [ShiftLog].
bool onPricePlan(Settings s) => noSunPlan(s);

/// "Aangezet" on the price plan, as the row on Today does it: the kWh and,
/// with fixed hours and known prices, what it saves at the start the plan
/// gives now ([runSaving]); no money for hourly prices.
Future<ActionOutcome> _logShift(Settings s, DateTime today,
    String applianceId, Set<String> skips, RunSource source, bool named) async {
  final key = isoDay(today);
  final log = await ShiftLog.load();
  // A housemate's phone may plan on the sun: its run is in that log.
  if (log.isStarted(key, applianceId) ||
      (await SunLog.load()).isLogged(today, applianceId)) {
    return ActionOutcome.alreadyLogged;
  }
  if (skips.contains(applianceId)) return ActionOutcome.skipped;
  final kwh = s.planContext().runKwh(applianceId);
  double? money;
  DateTime? startUtc;
  // The plan as the card shows it now (the hourly prices as Today reads
  // them; offline the copy of today), with the runs already marked.
  final prices = await rankedPrices(s, today,
      timeout: const Duration(seconds: 5));
  final marked = {
    for (final id in skips) id: null,
    // SLOT-LOGICA-2: with the runs marked yesterday for today's
    // daytime (not the run marked here itself).
    ...log.startedFor(today, s.toAppliances().map((a) => a.id))
      ..remove(applianceId),
  };
  final plan = pricePlan(s, today,
      nowUtc: utcNow(),
      isToday: true,
      hours: prices.first,
      nextHours: prices.length > 1 ? prices[1] : const [],
      // SLOT-LOGICA-3: last night's runs as the card's plan has them (no
      // new start before 07:00), also of the appliance marked here.
      lastNight: log.lastNightFor(today, s.toAppliances().map((a) => a.id)),
      started: marked);
  final kind = s
      .toAppliances()
      .where((a) => a.id == applianceId)
      .firstOrNull
      ?.timerKind;
  for (final r in plan?.runs ?? const <CheapRun>[]) {
    if (r.applianceIds.contains(applianceId)) {
      // P053-0: without a timer, tapped well before the cheap start, it
      // was switched on now: the tap's time and its money.
      final at = kind == null
          ? r.startUtc
          : (named && !r.nextDay
                  ? _namedStart(s, today, pricePlanAsDay(plan!, s),
                      applianceId, marked,
                      widget: source == RunSource.widget)
                  : null) ??
              shiftTapStartUtc(kind, r.startUtc, utcNow());
      startUtc = at;
      // Money only with the fixed hours' own prices, as on the card.
      if (s.tariffSchedule != null && prices.first.isEmpty) {
        money = s.runSavingOf(applianceId, at);
      }
    }
  }
  // a25fix4 (time-1): fields only ([placeFields]): the town's hour also
  // when the phone is in another zone.
  final w = startUtc == null ? null : placeFields(startUtc);
  // Into the log, no "Nu goedkoop" for it any more, off the widget
  // (data/run_log.dart).
  await logRun(today, applianceId, source,
      shift: ShiftEntry(key, applianceId, kwh,
          money: money,
          currency: money == null ? null : s.currency,
          startMin: w == null ? null : w.hour * 60 + w.minute,
          startUtc: startUtc,
          minutes: [
            for (final a in s.toAppliances())
              if (a.id == applianceId) a.programDuration.inMinutes
          ].firstOrNull));
  return ActionOutcome.logged;
}

/// P053-0 (honderd perspectieven): the start a tap on "Aangezet" logs
/// on the price plan (Today's cheap-hours card and the message's button),
/// with the rule of [tapStartUtc]: an appliance without a timer tapped
/// more than 15 minutes before its cheap start [plannedUtc] was switched
/// on now, in a dear hour perhaps; the log and its money follow [nowUtc].
DateTime shiftTapStartUtc(
        TimerKind kind, DateTime plannedUtc, DateTime nowUtc) =>
    kind == TimerKind.none &&
            nowUtc.isBefore(plannedUtc.subtract(const Duration(minutes: 15)))
        ? nowUtc
        : plannedUtc;

/// R8 #2: the start a tap on "Aangezet" logs for [v]. A run without a
/// timer tapped well before its planned start was switched on now: log
/// the tap, so the sun and the saving count for the real time.
/// One rule with [shiftTapStartUtc]; a "start now" run keeps its start.
DateTime tapStartUtc(RunView v, DateTime nowUtc) => v.instr.startNow
    ? v.shownStartUtc
    : shiftTapStartUtc(v.instr.kind, v.shownStartUtc, nowUtc);

/// u2today (D15): the start a tap on "Aangezet" / "Geregeld" logs for [v]
/// on every surface (Today's row and head, the app-icon shortcut, the
/// message's button): with the timer not known ([unknownTimer]) the
/// planned start, or now once it has passed ([RunView.handStartUtc]);
/// else [tapStartUtc].
DateTime loggedStartUtc(RunView v, DateTime nowUtc,
        {required bool unknownTimer}) =>
    unknownTimer && !v.instr.startNow ? v.handStartUtc : tapStartUtc(v, nowUtc);

/// The start the card on Today shows now for [applianceId]: the plan from
/// the last forecast, with the runs already started. Null without a
/// forecast for this place, or when the plan has no such run any more.
Future<(DateTime?, DayPlan?)> _shownStart(Settings s, DateTime today,
    String applianceId, Map<String, DateTime?> started,
    {bool named = false, bool widget = false}) async {
  final cache = await ForecastCache.load();
  // P058-3 (honderd perspectieven): nor from a cache too old to use (as
  // Today and the morning pipeline): its plan would count as saved.
  if (cache == null ||
      cache.lat != s.lat ||
      cache.lon != s.lon ||
      !cache.isUsable) {
    return (null, null);
  }
  // Ronde 6, groep AC: the advice as Today keeps it.
  await PlanAnchorStore.load();
  await loadKnownHourPrices(s);
  final plan = planDay(s, groupByLocalDay(cache.steps), today).plan;
  final now = utcNow();
  if (named) {
    final at =
        _namedStart(s, today, plan, applianceId, started, widget: widget);
    if (at != null) return (at, plan);
  }
  for (final v in runViews(plan, now, started: started)) {
    if (v.applianceId != applianceId) continue;
    // A timer not known (R8 #15): a timer may be set; the planned start.
    // u2today (D15): that start itself ([RunView.handStartUtc], now once
    // it has passed), as Today logs it; not the start a guessed timer
    // would give.
    return (loggedStartUtc(v, now, unknownTimer: runTimerUnknownIn(s, v)),
        plan);
  }
  return (null, plan);
}

/// [namedStartUtc] for the morning message and the [widget] of [today]:
/// their times are read at the same moment ([rowAnchorFor]).
DateTime? _namedStart(Settings s, DateTime today, DayPlan plan,
    String applianceId, Map<String, DateTime?> started,
    {required bool widget}) {
  var anchor = rowAnchorFor(s, today, plan);
  if (anchor == null) return null;
  if (onPricePlan(s)) {
    anchor = priceMorningAt(plan, anchor,
        unknownIds: s.timerUnknownIds,
        unknownAll: timerUnknown(s),
        quiet: s.quietRange);
  }
  return namedStartUtc(plan, applianceId,
      nowUtc: utcNow(),
      anchorUtc: anchor,
      started: started,
      unknownIds: s.timerUnknownIds,
      unknownAll: timerUnknown(s),
      plannedAhead: widget);
}

/// A tap on "Wasmachine aangezet" in the morning message. Runs in a
/// background isolate of its own (the app need not be open), started by
/// flutter_local_notifications; that engine can stay alive between taps.
@pragma('vm:entry-point')
Future<void> notificationActionTapped(NotificationResponse response) async {
  final undo = applianceOfUndo(response.actionId);
  final skip = response.actionId == skipActionId;
  final id = applianceOfAction(response.actionId) ?? undo;
  final payload = MessagePayload.decode(response.payload);
  if ((id == null && !skip) || payload == null) return;
  try {
    WidgetsFlutterBinding.ensureInitialized();
    final settings = await Settings.load();
    // Update 1 (u1msg): its own isolate starts on the phone's clock; the
    // moment of the tap is kept on the roof's, as Today keeps it.
    keepPlaceZone(settings?.tzName);
    // Kernflow B5: a tap keeps the messages from going quiet.
    await NudgeLog.opened(placeNow());
    // Its own isolate: 12 or 24 hours as the app last saw on the phone
    // (nothing kept yet: as the language writes them).
    final lang = settings?.language;
    await loadClockStyle(
        locale: lang == null ? null : Locale(lang.languageCode, lang.countryCode));
    final awaits = settings != null &&
        await awaitsReplan(price: onPricePlan(settings));
    if (skip) {
      await handleSkipAction(payload);
    } else if (undo != null && payload.kind != MessagePayload.widget) {
      await handleMessageUndo(payload, undo);
    } else if (undo != null) {
      await handleWidgetUndo(payload, undo);
    } else {
      await handleRunAction(payload, id!);
    }
    // A run taken back is in today's messages again.
    if (awaits || (settings != null && undo != null)) await replanAfterTap();
  } catch (e) {
    await logError('notif.action', e);
    // A tap on the widget that failed half-way: no check mark for a run
    // that was not logged; the button comes back at once.
    if (payload.kind == MessagePayload.widget) {
      try {
        await clearWidgetPending();
      } catch (_) {}
    }
  }
}

/// The work behind [notificationActionTapped]: log the run, take it off
/// the widget, tell the housemates, then show the message again with one
/// button less, or a short "Genoteerd".
@visibleForTesting
Future<ActionOutcome> handleRunAction(MessagePayload payload, String id,
    {Duration syncTimeout = const Duration(seconds: 15)}) async {
  // The engine may have been started for an earlier tap: read what the
  // app changed since (settings, the widget's texts).
  try {
    await (await SharedPreferences.getInstance()).reload();
  } catch (_) {
    // Only to see what another isolate wrote; without it the values read
    // before.
  }
  final settings = await Settings.load();
  if (settings != null) {
    // As the morning task: the user's language, the roof's clock.
    useLanguage(settings.language);
    await Notifications.useTimeZone(settings.tzName);
    // The plan behind "the start the card shows" with the same model as
    // the app: the clear-sky mix per town (assets/clear_share.bin) sets
    // the calibration from last year's yield. Without it this isolate
    // would plan with the coarser grid and log another start.
    await loadTypicalYears();
  }
  final fromWidget = payload.kind == MessagePayload.widget;
  final ActionOutcome outcome;
  try {
    outcome = await logRunFromMessage(settings, payload.day, id,
        source: fromWidget ? RunSource.widget : RunSource.message,
        named: fromWidget ||
            (payload.kind == MessagePayload.morning &&
                (payload.timers?.contains(id) ?? false)));
  } catch (_) {
    // Not stored: the message says so (the widget gets its button back).
    if (!fromWidget) await Notifications.showNotSavedNotice(payload);
    rethrow;
  }
  // A run left alone today: nothing logged, nothing to sync; the message
  // says "Genoteerd" with one button less, the widget shows what it had.
  final skipped = outcome == ActionOutcome.skipped;
  if (outcome != ActionOutcome.logged &&
      outcome != ActionOutcome.alreadyLogged &&
      !skipped) {
    if (fromWidget) {
      await clearWidgetPending();
    } else if (outcome == ActionOutcome.locked) {
      // Review 11.19.1: say why nothing happens, not just take it away.
      await Notifications.showLockedNotice(payload);
    } else {
      await Notifications.dismissMessage(payload);
    }
    return outcome;
  }
  // Started: no "zet nu aan" for it at its start moment any more (§5.6).
  if (payload.kind != MessagePayload.startNudge) {
    try {
      await Notifications.cancelStartNudge(forRun: id);
    } catch (_) {
      // None planned, or no notification plugin here: nothing to cancel.
    }
  }
  // Nor "Nu goedkoop" about it alone (without panels [logRun] took it away).
  try {
    await Notifications.cancelCheapNowFor(S.applianceName(id));
  } catch (_) {
    // None planned, or no notification plugin here: nothing to cancel.
  }
  final day = DateTime.parse(payload.day);
  // A run just logged is off the widget already ([logRun]); one logged
  // before (in the app, by a housemate) leaves it here.
  if (outcome == ActionOutcome.alreadyLogged) {
    try {
      await markWidgetRunDone(day, id);
    } catch (e) {
      await logError('notif.widget', e);
    }
  }
  // Just logged from the widget: "Ongedaan maken" there for a minute
  // (review 4, #31), shown by the redraw below.
  if (fromWidget && outcome == ActionOutcome.logged) {
    try {
      await offerWidgetUndo(payload.day, id);
    } catch (e) {
      await logError('notif.widget', e);
    }
  }
  // Only once the run is marked done: else the widget would show the
  // button again for a moment.
  if (fromWidget) await clearWidgetPending();
  final share = outcome == ActionOutcome.logged;
  Future<void> sync() async {
    if (!share) return;
    try {
      await syncHousehold(force: true).timeout(syncTimeout);
    } catch (e) {
      // No network: the next sync takes it along.
      await logError('notif.sync', e, typeOnly: true);
    }
  }

  if (fromWidget) {
    await sync();
    return outcome;
  }
  final shift = settings != null && onPricePlan(settings);
  final sun = shift ? null : await SunLog.load();
  final cheap = shift ? await ShiftLog.load() : null;
  final skips = await _skipsOf(day);
  final rest = [
    for (final r in payload.runs)
      if (r != id &&
          !skips.contains(r) &&
          !(sun?.isLogged(day, r) ?? false) &&
          !(cheap?.isStarted(payload.day, r) ?? false))
        r
  ];
  // "Ongedaan maken" only for a run this tap really noted (§5.3).
  // The message first: the run is saved here already, so it need not
  // wait for the network (little time in the background on iOS).
  await Notifications.confirmMorningAction(payload.withRuns(rest), id,
      undo: outcome == ActionOutcome.logged);
  await sync();
  return outcome;
}

/// The settings, language, clock and model an action's isolate needs
/// (as [handleRunAction] reads them).
Future<Settings?> _actionSettings() async {
  try {
    await (await SharedPreferences.getInstance()).reload();
  } catch (_) {
    // Only to see what another isolate wrote; without it the values read
    // before.
  }
  final settings = await Settings.load();
  if (settings != null) {
    useLanguage(settings.language);
    await Notifications.useTimeZone(settings.tzName);
  }
  return settings;
}

/// Review 6, §5.3 (R3-A): "Ongedaan maken" in the message, after a tap
/// on "… aangezet" / "Timer gezet" ([id]) or on "Vandaag niet"
/// ([MessagePayload.undoSkip]): takes it back as the widget's and Today's
/// "Ongedaan maken" do, and shows the message again with its buttons.
/// True when something was taken back.
@visibleForTesting
Future<bool> handleMessageUndo(MessagePayload payload, String id,
    {Duration syncTimeout = const Duration(seconds: 15)}) async {
  final settings = await _actionSettings();
  final now = placeNow();
  final today = DateTime(now.year, now.month, now.day);
  if (settings == null || isoDay(today) != payload.day) {
    await Notifications.dismissMessage(payload);
    return false;
  }
  var undone = false;
  var failed = false;
  final List<String> back;
  if (id == MessagePayload.undoSkip) {
    // "Vandaag niet" taken back: the runs it left alone are open again.
    back = payload.runs;
    try {
      final skips = await DaySkips.load(today);
      final sun = onPricePlan(settings) ? null : await SunLog.load();
      for (final r in payload.runs) {
        if (skips[r] != SkipKind.notToday) continue;
        await DaySkips.set(today, r, null);
        undone = true;
        if (!(sun?.isLogged(today, r) ?? false)) {
          await markWidgetRunDone(today, r, done: false);
        }
      }
    } catch (e) {
      failed = true;
      await logError('notif.undo', e);
    }
    // a25fix4 (widget-2): its start message back, as it was planned.
    if (undone) {
      try {
        await Notifications.restoreStartNudge(payload.runs);
      } catch (_) {
        // No notification plugin here: the next plan sets it.
      }
    }
  } else {
    var mateDid = false;
    try {
      undone = await unlogRunFromWidget(settings, payload.day, id);
      // A housemate logged it too: it stays done, no button back.
      mateDid = undone && await _stillLogged(settings, today, id);
      if (undone && !mateDid) {
        await markWidgetRunDone(today, id, done: false);
      }
    } catch (e) {
      failed = true;
      await logError('notif.undo', e);
    }
    back = [
      if (!mateDid) id,
      ...payload.runs.where((r) => r != id),
    ];
  }
  // Nothing was taken back (a full phone): the run still counts, so the
  // message does not come back as if it did not.
  if (failed && !undone) {
    await Notifications.showNotSavedNotice(payload);
    return false;
  }
  // The message first, then the housemates (see [handleRunAction]).
  await Notifications.restoreMessage(payload.withRuns(back).withUndo(null));
  if (undone && id != MessagePayload.undoSkip) {
    try {
      await syncHousehold(force: true).timeout(syncTimeout);
    } catch (e) {
      await logError('notif.sync', e, typeOnly: true);
    }
  }
  return undone;
}

/// Review 6, §5.4 (R3-A): "Vandaag niet" in the message: the runs still
/// open in it ([MessagePayload.runs]) are left alone today, as "Vandaag
/// niet" in the ⋯ menu on Today does ([DaySkips], on this phone): off the
/// widget, no start-moment message, nothing counted. Android then shows
/// one line with "Ongedaan maken" for a minute; iOS takes the message
/// away. Only today on the roof's clock. Returns the runs left alone.
@visibleForTesting
Future<List<String>> handleSkipAction(MessagePayload payload) async {
  final settings = await _actionSettings();
  final now = placeNow();
  final today = DateTime(now.year, now.month, now.day);
  if (settings == null || isoDay(today) != payload.day) {
    await Notifications.dismissMessage(payload);
    return const [];
  }
  final skipped = <String>[];
  var failed = false;
  try {
    final had = await DaySkips.load(today);
    final shift = onPricePlan(settings);
    final sun = shift ? null : await SunLog.load();
    final cheap = shift ? await ShiftLog.load() : null;
    final chosen = settings.toAppliances().map((a) => a.id).toSet();
    for (final r in payload.runs) {
      if (!chosen.contains(r) ||
          had.containsKey(r) ||
          (sun?.isLogged(today, r) ?? false) ||
          (cheap?.isStarted(payload.day, r) ?? false)) {
        continue;
      }
      await DaySkips.set(today, r, SkipKind.notToday);
      skipped.add(r);
      try {
        await markWidgetRunDone(today, r);
      } catch (e) {
        await logError('notif.widget', e);
      }
    }
  } catch (e) {
    failed = true;
    await logError('notif.skip', e);
  }
  // a25fix4 (widget-2): only the start message of a run left alone; a
  // run without a button in the message (no timer) keeps its own.
  for (final r in skipped) {
    try {
      await Notifications.cancelStartNudge(forRun: r);
    } catch (_) {
      // None planned, or no notification plugin here: nothing to cancel.
    }
  }
  if (failed && skipped.isEmpty) {
    await Notifications.showNotSavedNotice(payload);
    return skipped;
  }
  await Notifications.confirmSkip(payload.withRuns(skipped));
  return skipped;
}

/// "Ongedaan maken" on the widget (WidgetActionReceiver.kt): takes the
/// run back as the card on Today does ([unlogRunFromWidget]), brings it
/// back on the widget, tells the housemates. True when a run was taken
/// back.
@visibleForTesting
Future<bool> handleWidgetUndo(MessagePayload payload, String id,
    {Duration syncTimeout = const Duration(seconds: 15)}) async {
  try {
    await (await SharedPreferences.getInstance()).reload();
  } catch (_) {
    // Only to see what another isolate wrote; without it the values read
    // before.
  }
  final settings = await Settings.load();
  if (settings != null) {
    useLanguage(settings.language);
    await Notifications.useTimeZone(settings.tzName);
  }
  var undone = false;
  var failed = false;
  try {
    undone = await unlogRunFromWidget(settings, payload.day, id);
    final day = DateTime.parse(payload.day);
    // A housemate logged it too: it stays done on the widget.
    if (undone && !await _stillLogged(settings, day, id)) {
      await markWidgetRunDone(day, id, done: false);
    }
  } catch (e) {
    failed = true;
    await logError('notif.undo', e);
  }
  // Not taken back (a full phone): the button stays, to try again.
  if (undone || !failed) await clearWidgetUndo();
  await clearWidgetPending();
  if (undone) {
    try {
      await syncHousehold(force: true).timeout(syncTimeout);
    } catch (e) {
      await logError('notif.sync', e, typeOnly: true);
    }
  }
  return undone;
}

/// Whether run [id] still counts as done on [day] after this phone's own
/// run was taken back: a housemate logged it too.
Future<bool> _stillLogged(Settings? settings, DateTime day, String id) async {
  if (settings != null && onPricePlan(settings)) {
    return (await ShiftLog.load()).isStarted(isoDay(day), id);
  }
  return (await SunLog.load()).isLogged(day, id);
}

/// The tab to open for a tap on a message: 0 (today) or 1 (tomorrow) for
/// the day it is about, seen at [nowLocal]; null when that day is neither.
int? tabForPayload(String? raw, DateTime nowLocal) {
  final p = MessagePayload.decode(raw);
  if (p == null || p.kind == MessagePayload.test) return null;
  final today = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
  if (p.day == isoDay(today)) return 0;
  if (p.day == isoDay(DateTime(today.year, today.month, today.day + 1))) {
    return 1;
  }
  return null;
}

/// The tab a tap on a message asks for (0 today, 1 tomorrow), set when the
/// app opens or comes back through a message. The Today screen shows that
/// tab and then sets it back to null.
final notificationTab = ValueNotifier<int?>(null);

/// A tap on the text of a message (main isolate).
void notificationTapped(NotificationResponse response) {
  if (response.notificationResponseType !=
      NotificationResponseType.selectedNotification) {
    return;
  }
  final tab = tabForPayload(response.payload, placeNow());
  if (tab != null) notificationTab.value = tab;
}
