// The questions the short start leaves to Today (product decision, 7
// November 2026; internal notes §6): one small card at
// a time, at the moment it matters, each asked once. Until then the
// defaults hold (washing machine and dishwasher, someone home, no
// notifications). Settings keeps every question.
library;

import '../../config.dart';
import 'dart:async';
import 'dart:math' show max;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/place_clock.dart';
import '../../background/notifications.dart'
    show Notifications;
import '../../background/scheduler.dart';
import '../../core/appliance_spec.dart';
import '../../core/day_plan.dart';
import '../../core/flex_load.dart' show BoilerKind;
import '../../core/price_plan.dart' show priceTimeMatters;
import '../../core/regelboek.dart';
import '../../core/season.dart' show lowSunHalfYear;
import '../../core/tariff.dart';
import '../../core/week_ahead.dart';
import '../../data/access.dart';
import '../../data/settings.dart';
import '../../feedback/error_log.dart' show logError;
import '../../feedback/system.dart';
import '../../l10n/strings.dart';
import '../contract_fields.dart' show weekendDaysText;
import '../leave_time.dart';
import '../setup_fields.dart';
import '../test_message.dart';
import '../icon_scale.dart';
import '../whole_words.dart';
import 'card_budget.dart' show BoxState;
import 'timer_question_card.dart';
import '../app_icon.dart';
import '../announce.dart';
import '../save_or_say.dart';
import '../choice_mark.dart';
import '../safe_start_card.dart' show settingsPath;
import '../theme.dart' show kExpandDuration, kExpandCurve;
import '../settings/car_boiler_group.dart' show boilerAsked, carAssumption, carBoilerTitle;
import '../bar_action.dart';
export '../settings/car_boiler_group.dart' show carAssumption;

/// Which question Today asks now.
enum TodayAsk { appliances, timers, home, notify, battery, country, bigUsers }

/// The day of use ([dayOfUse], 0 = the first) from which "Iemand thuis"
/// can be asked in the first week: the third day.
const kHomeAskDay = 2;

/// The next open question for [s], or null. [timeMatters]: the moment of
/// a run changes something (panels, or cheap hours or hourly prices);
/// with one price all day only the appliances are asked (the tips depend
/// on them).
///
/// [greyDay] (review 4, nr. 4): a day without a sun plan, with panels.
/// Only the notifications are asked then: in winter the Sunday message
/// ("beste wasdag") is the reason to say yes, before the sun is back.
///
/// [firstWeek] (review 4, nr. 25): at most two ask cards in the first
/// week, the appliances and the notifications. The timer question is not
/// one of them: it is part of the plan (its timer settings depend on it)
/// and has no cross. "Iemand thuis" waited until day 8 for this; it now
/// comes from the third day ([kHomeAskDay]): with the default "someone is
/// home" the plan of a home nobody is in by day is wrong all week. In the
/// first week it goes behind every other question that is due (battery,
/// notifications, country), so it pushes none of them back.
///
/// Review 6, §1.8 (R6-D1): where the time matters the timer question
/// comes first, and while the appliances are still open it asks them on
/// the same card ("Welke apparaten, en welke timer?"): no advice with a
/// guessed timer before the answer.
///
/// [anyDone] (review 6, §2.2): a run was marked as done today. After
/// "Nee, geen meldingen" the notifications are asked once more then
/// ([Settings.askNotifyRetry]), while they are still off.
///
/// [sunnyMessages] false: no day ahead has a sunny moment for the
/// appliances ([setTooSmallAhead]), so no question about a message on
/// sunny days that would not come.
TodayAsk? nextAsk(Settings s,
    {required bool timeMatters,
    bool greyDay = false,
    bool firstWeek = false,
    bool anyDone = false,
    bool countryReady = true,
    bool sunnyMessages = true,
    int useDay = 0,
    String? today}) {
  final asks = s.openAsks;
  // KF (kernflow B8, §5): a country question, last in line, one at a time.
  // SCEN #8: with panels only after the first run marked as done
  // ([countryReady]): one thing at a time.
  final country = countryReady &&
          countryQuestionDue(s, useDay: useDay) != null
      ? TodayAsk.country
      : null;
  // a25fix5 (today-1): where the time of day saves nothing
  // ([Settings.timingQuiet]: netting said, an own tariff without a gap,
  // an old netting scheme) there is no plan and no daily message: no
  // timer or notification question for it. Only the country question,
  // which can lift the quiet.
  if (s.timingQuiet) return country;
  // a25fix5 (today-3): one question card a day. On the day the timer
  // question was answered ([timersAnsweredDay]) no other card follows it
  // (the appliances it asks with it excepted; ronde 8, AD18: and the
  // notification question on the first day of use).
  final timersToday = timersAnsweredDay != null &&
      timersAnsweredDay == (today ?? isoDay(placeNow()));
  final retry = notifyRetryDue(s, anyDone: anyDone);
  final notifyNow = sunnyMessages &&
      (asks.contains(Settings.askNotify) || retry) &&
      (!_noSunPlanFor(s) || priceMorningPossible(s));
  // Ronde 8 (AD18): the one exception: on the first day of use the
  // notification question follows the timer answer the same day, so the
  // first morning can already bring its message. Only this pair.
  final notifyAfterTimers = timersToday &&
      useDay == 0 &&
      timeMatters &&
      asks.contains(Settings.askNotify) &&
      notifyNow;
  if (greyDay) {
    if (timersToday) {
      return notifyAfterTimers && !_noSunPlanFor(s) ? TodayAsk.notify : null;
    }
    return timeMatters && notifyNow && !_noSunPlanFor(s)
        ? TodayAsk.notify
        : country;
  }
  if (timeMatters && timerUnknown(s)) return TodayAsk.timers;
  if (asks.contains(Settings.askAppliances)) return TodayAsk.appliances;
  if (timersToday) return notifyAfterTimers ? TodayAsk.notify : null;
  // One price all day: a country question may still find cheap hours.
  if (!timeMatters) return country;
  // The questions still open, in their order. One that had its day and
  // was left alone goes behind the others: the battery question, never
  // answered, kept the messages from ever being asked again.
  final now = today ?? isoDay(placeNow());
  final homeDue = asks.contains(Settings.askHome) &&
      (!firstWeek || useDay >= kHomeAskDay);
  final open = [
    // R3-B (review 6, §25.5): "Heb je een thuisbatterij?" in the first
    // week, after the appliances card, only with panels. a25fix5
    // (today-2): also after the first week while it is still open (a
    // first week of grey days never asked it); before the car and boiler.
    if (batteryAskDue(s)) TodayAsk.battery,
    // c5pkg2 (concurrentie p2-A): the car and the boilers, after the timer
    // question, from day 8 of use (never in the first week beside the
    // timer and battery cards, review 4 nr. 25).
    if (!firstWeek && bigUsersAskDue(s, today: today)) TodayAsk.bigUsers,
    if (homeDue && !firstWeek) TodayAsk.home,
    // When the first useful message would come: with panels on a day with
    // a plan; without panels where the scheduler sends one
    // ([priceMorningPossible]).
    if (notifyNow) TodayAsk.notify,
    if (homeDue && firstWeek) TodayAsk.home,
  ];
  if (open.isEmpty) return country;
  // Today's own question stays all day; then the ones never shown.
  for (final a in open) {
    if (askedDays[a.name] == now) return a;
  }
  final countrySeen = [
    for (final e in askedDays.entries)
      if (e.key.startsWith('country:')) e.value
  ];
  for (final a in open) {
    if (askedDays[a.name] != null) continue;
    // In the first week the country question keeps its day.
    if (a == TodayAsk.home &&
        firstWeek &&
        country != null &&
        (countrySeen.isEmpty || countrySeen.contains(now))) {
      return country;
    }
    return a;
  }
  if (country != null && countrySeen.isEmpty) {
    return country;
  }
  return open.reduce(
      (a, b) => askedDays[b.name]!.compareTo(askedDays[a.name]!) < 0 ? b : a);
}

/// The last day ('yyyy-mm-dd') each question had the place below the plan
/// ([BoxState.seen]), read with [loadFirstUseDay].
Map<String, String> askedDays = const {};

/// KF (kernflow B8, §5): the day of use, counted from the start of the
/// trial (0 = the first day); before the trial 0, after a purchase
/// without a trial far on.
///
/// Update 1, C44 (u1today): a home that never gets a trial (one price
/// without panels, or the store cannot sell here) counts from
/// the day the app was first used ([firstUseDay]), not "far on": the
/// day-3 question no longer comes on day 0.
int dayOfUse(Access a, DateTime nowUtc) {
  final start = a.trialStartUtc;
  if (start == null) {
    if (a.trialNotStarted) return 0;
    final first = _firstUseDate;
    if (!_freeHome(a) || first == null) return 365;
    return max(0, daysBetween(first, placeTime(nowUtc)));
  }
  // u2a11y (D90): calendar days on the town's clock, as the trial counter
  // (access.dart) and the free homes count: the day-3 question came at
  // the hour the trial started (21:30), not at midnight.
  return max(0, daysBetween(placeFields(start), placeFields(nowUtc)));
}

/// Update 1, E6 (u1today): the essence for [s], the line at the top of
/// Today in the first week: the own sun (panels or off-grid) and/or the
/// cheap hours (fixed hours with more than one price, or hourly prices).
/// Null with neither (one price without panels: the time does not
/// matter).
String? essenceText(Settings s) {
  // a25fix5 (today-1): not where the time of day saves nothing: Today
  // says so itself ([Settings.timingQuiet]).
  if (s.timingQuiet) return null;
  final sun = (s.hasPanels && !s.planOnPriceOnly) || s.offGrid != null;
  final cheap =
      s.offGrid == null && priceTimeMatters(s, hourly: s.dynamicContract);
  if (!sun && !cheap) return null;
  return S.essentieRegel(zon: sun, goedkoop: cheap);
}

/// Update 1, C44 (u1today): the day ('yyyy-mm-dd', town's clock) the app
/// was first used, read once per load ([loadFirstUseDay]); null before
/// that, or for an install from before this was kept (then "far on").
String? firstUseDay;

/// A home that never gets a trial: free because there is nothing to lock
/// (one price, no panels) or because the store cannot sell here.
bool _freeHome(Access a) => a.freeNothingToLock || a.freeHere;

DateTime? get _firstUseDate =>
    firstUseDay == null ? null : DateTime.tryParse(firstUseDay!);

/// Where [firstUseDay] is kept.
const firstUseDayKey = 'first_use_day_v1';

/// The far-past mark for an install that used Today before the day of use
/// was kept: its first week is long over.
const _usedBefore = '2000-01-01';

/// Reads [firstUseDay], and keeps today as that day on the first look. An
/// install that showed Today before (the box has a state) is far on.
Future<void> loadFirstUseDay({String? boxStateKey}) async {
  try {
    final prefs = SharedPreferencesAsync();
    var day = await prefs.getString(firstUseDayKey);
    if (day == null) {
      final before = boxStateKey != null &&
          await prefs.getString(boxStateKey) != null;
      day = before ? _usedBefore : isoDay(placeNow());
      await prefs.setString(firstUseDayKey, day);
    }
    firstUseDay = day;
    // c5pkg2: the day the timer question was answered.
    timersAnsweredDay = await prefs.getString(timersAnsweredDayKey);
    askedDays = {
      for (final e in (await BoxState.load()).seen.entries)
        if (e.key.startsWith('ask:')) e.key.substring(4): e.value,
    };
  } catch (_) {
    // Not kept: as before ("far on").
  }
}

/// KF (kernflow B8, §5): the country question for [s] on day [useDay] of
/// use, or null. The rule book picks it (core/regelboek.dart,
/// app/regels/questions.json); the household's side: not off-grid, no
/// hourly prices, no contract with fixed hours chosen yet, a tariff
/// question only while that tariff is shown for the place, the dear
/// hours only after "Bij mij is het anders". An answer holds six months.
QuestionRule? countryQuestionDue(Settings s,
    {required int useDay, DateTime? now}) {
  if (s.offGrid != null || s.dynamicContract) return null;
  final c = s.contract;
  if (c != null && c.kind != ContractKind.unknown) return null;
  final day = ruleDay(now);
  return nextQuestion(
    places: s.rulePlaces,
    day: day,
    useDay: useDay,
    schemes: {if (s.everyoneNetsHere) SchemeKind.everyoneNets},
    nettingDifferent: s.nettingSaid == false,
    answered: (q) => s.countryAnswered(q.meta.id, day),
    applies: (q) => q.ask != QuestionAsk.tariff ||
        countryQuestionTariff(s, q, now: now) != null,
  );
}

/// The tariff a tariff question asks about, as shown for the place now
/// (its dates and shelf life), or null.
TouPreset? countryQuestionTariff(Settings s, QuestionRule q, {DateTime? now}) {
  for (final p in presetsFor(s.tariffPlace, now: now)) {
    if (q.tariffs.contains(p.id)) return p;
  }
  return null;
}

/// R3-B (review 6, §25.5, product decision of 12 November 2026): the
/// battery question is still open for a home with panels on the grid
/// that has no battery set. The short start leaves it open
/// ([Settings.askBattery]); Settings keeps the question
/// ("Panelen en batterij").
bool batteryAskDue(Settings s) =>
    // Kernflow §7.1: on at launch ([kBatteryAsk]).
    batteryAskEnabled &&
    s.openAsks.contains(Settings.askBattery) &&
    s.hasPanels &&
    s.offGrid == null &&
    s.battery == BatteryKind.none;

/// c5pkg2 (concurrentie p2-A, flag [kBigUsersAsk]): "Heb je een
/// elektrische auto of een boiler?" is still open: on the grid, with
/// panels or where the time matters for the price (the car can charge in
/// the cheap hours), the timer question answered, and nothing set yet (a
/// car, a charger that picks its own hours, a boiler; set in Settings in
/// the meantime, the card is not needed). Not on the day the timer
/// question was answered ([timersAnsweredDay], [today] 'yyyy-mm-dd' on
/// the town's clock): one question card a day. [nextAsk] adds the rest:
/// not in the first week, not on a grey day.
bool bigUsersAskDue(Settings s, {String? today}) =>
    bigUsersAskEnabled &&
    s.openAsks.contains(Settings.askBigUsers) &&
    s.offGrid == null &&
    (s.hasPanels || priceTimeMatters(s, hourly: s.dynamicContract)) &&
    !timerUnknown(s) &&
    s.evPhases == 0 &&
    !s.evSelf &&
    s.boiler == BoilerKind.none &&
    (timersAnsweredDay == null ||
        timersAnsweredDay != (today ?? isoDay(placeNow())));

/// c5pkg2: the day ('yyyy-mm-dd', town's clock) the timer question was
/// answered on Today ([noteTimersAnswered]); read with [loadFirstUseDay].
/// That day no other question card follows it.
String? timersAnsweredDay;

/// Where [timersAnsweredDay] is kept.
const timersAnsweredDayKey = 'timers_answered_day_v1';

/// c5pkg2: the timer question was answered just now.
Future<void> noteTimersAnswered() async {
  final day = isoDay(placeNow());
  timersAnsweredDay = day;
  try {
    await SharedPreferencesAsync().setString(timersAnsweredDayKey, day);
  } catch (_) {
    // Not kept: only this run of the app knows it.
  }
}

/// The second and last time the notifications are asked (review 6, §2.2):
/// after "Nee, geen meldingen", once a run is marked as done, and only
/// while the messages are still off.
bool notifyRetryDue(Settings s, {required bool anyDone}) =>
    anyDone &&
    s.openAsks.contains(Settings.askNotifyRetry) &&
    !s.openAsks.contains(Settings.askNotify) &&
    !s.morningNotification &&
    !s.eveningNotification;

/// a25fix5 (asks-1): the notification question is answered (Settings →
/// Meldingen, or the card on Today): neither the first ask
/// ([Settings.askNotify]) nor its second chance ([Settings.askNotifyRetry])
/// comes back. One place for every surface that answers it.
void notifyAnswered(Settings s) {
  s.openAsks
    ..remove(Settings.askNotify)
    ..remove(Settings.askNotifyRetry);
}

/// a25fix5 (appliances-4): whether the message the evening before helps
/// a day away: every chosen appliance with a timer (not one that only
/// runs while someone is home) reaches [kEveningDefaultMinTimerHours],
/// as [Settings.defaultNotifyWhen] decides it for nobody home. One rule
/// for the home card on Today and for "Thuis en weg" in Settings.
bool eveningHelpsWhenAway(Settings s) {
  const reach = Duration(hours: kEveningDefaultMinTimerHours);
  final timed = [
    for (final a in s.toAppliances())
      if (a.timerKind != TimerKind.none && !a.needsSomeoneHome) a
  ];
  return timed.isNotEmpty &&
      timed.every((a) => (a.maxTimerAhead ?? Duration.zero) >= reach);
}

/// The first seven days of use (review 4, nr. 18 and 25): from the start
/// of the trial; on iOS before the App Store's trial, the first day. Not
/// for a purchase without a trial, nor when the start is unknown.
bool firstWeekOfUse(Access a, DateTime nowUtc) {
  final start = a.trialStartUtc;
  // Update 1, C44: without a trial, from the first day of use.
  if (start == null) {
    if (a.trialNotStarted) return true;
    if (!_freeHome(a) || _firstUseDate == null) return false;
    return dayOfUse(a, nowUtc) < 7;
  }
  // u2a11y (D90): the same calendar days as [dayOfUse].
  return dayOfUse(a, nowUtc) < 7;
}

/// The first later day with enough sun after day [ref], or null (review
/// 4, nr. 4): a forecast with a window, not "weinig zon", and at least
/// the floor a wash needs. Null when the day's advice already names a
/// day to wait for ("Bewaar de was voor …"): never the same thing twice.
DayOutlook? nextSunDay(WeekOutlook week, int ref, DateTime nowUtc) {
  if (week.lowSunAdvice(ref, nowUtc).kind == LowSun.waitFor) return null;
  for (final d in week.days) {
    if (d.index <= ref || !d.usable) continue;
    // u1today (dim 15 low): kernflow B6, "Wacht tot [dag]" only within
    // [kWaitMaxDays], as the advice itself (bestAfter).
    // V14 (ronde 6, AC): counted from the forecast's own day.
    if (!withinWait(d, ref)) break;
    // u2plan (grey-day low): the owner's 0.2 kWh rule too, as the shared
    // advice ([waitGainTooSmall]); the widget and messages refuse such a
    // day.
    if (ref < week.days.length && waitGainTooSmall(week.days[ref], d)) {
      continue;
    }
    if (d.verdict != DayVerdict.weinigZon && d.blockKwh >= week.floorKwh) {
      return d;
    }
  }
  return null;
}

/// No panels on the grid: the plan goes on the price only.
bool _noSunPlanFor(Settings s) => !s.hasPanels && s.offGrid == null;

/// The card for [ask]. After an answer the next card comes in softly
/// (the answered one is gone at once, as the run button does).
Widget askCard(TodayAsk ask, Settings s, VoidCallback onChanged,
        {bool greyDay = false,
        int useDay = 0,
        VoidCallback? onOpenPrices,
        VoidCallback? onOpenBattery}) =>
    _AskIn(
      ask: ask,
      child: switch (ask) {
        TodayAsk.timers =>
          TimerQuestionCard(settings: s, onChanged: onChanged),
        TodayAsk.appliances =>
          _AppliancesAskCard(settings: s, onChanged: onChanged),
        TodayAsk.home => _HomeAskCard(settings: s, onChanged: onChanged),
        TodayAsk.notify => _NotifyAskCard(
            settings: s, onChanged: onChanged, greyDay: greyDay),
        TodayAsk.battery => _BatteryAskCard(
            settings: s, onChanged: onChanged, onOpenBattery: onOpenBattery),
        TodayAsk.bigUsers =>
          _BigUsersAskCard(settings: s, onChanged: onChanged),
        TodayAsk.country => switch (countryQuestionDue(s, useDay: useDay)) {
            final q? => _CountryAskCard(
                settings: s,
                question: q,
                onChanged: onChanged,
                onOpenPrices: onOpenPrices),
            null => const SizedBox.shrink(),
          },
      },
    );

/// Fades and slides the next question in; still when the phone asks for
/// no animations.
class _AskIn extends StatelessWidget {
  final TodayAsk ask;
  final Widget child;
  const _AskIn({required this.ask, required this.child});

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final keyed = KeyedSubtree(key: ValueKey(ask), child: child);
    if (still) return keyed;
    // Lux-6: the height follows on the same clock as the fade, so what
    // lies below moves calmly instead of jumping in one frame; the new
    // card starts at 35 % (as the day switch), never from an empty frame,
    // and moves a fixed 8 dp whatever its height.
    return AnimatedSize(
      duration: kExpandDuration,
      curve: kExpandCurve,
      alignment: AlignmentDirectional.topStart,
      child: AnimatedSwitcher(
        duration: kExpandDuration,
        switchInCurve: Curves.easeOutCubic,
        layoutBuilder: (current, previous) =>
            current ?? const SizedBox.shrink(),
        transitionBuilder: (child, animation) => AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, child) => Opacity(
            opacity: 0.35 + 0.65 * animation.value,
            child: Transform.translate(
                offset: Offset(0, 8 * (1 - animation.value)), child: child),
          ),
        ),
        child: keyed,
      ),
    );
  }
}

/// A small card with a question, its answers, "Opslaan" (or another main
/// button) and a second button in words that keeps the default (not a
/// bare cross: review 4, nr. 25). Review 6, §2.2 (R6-D1): the second
/// button says what it does ([closeLabel]: "Zo laten", "Nee, geen
/// meldingen"), not "Later": the card does not come back. Settings keeps
/// every question.
class _AskFrame extends StatelessWidget {
  final String keyName;
  final List<Widget> children;
  final Widget action;
  final String closeLabel;
  final VoidCallback? onClose;

  /// The close button after [action] instead of before it: the country
  /// question reads "Ja · Nee · Weet ik niet".
  final bool closeLast;
  const _AskFrame(
      {required this.keyName,
      required this.children,
      required this.action,
      required this.closeLabel,
      required this.onClose,
      this.closeLast = false});

  @override
  Widget build(BuildContext context) {
    return Card(
      key: ValueKey(keyName),
      child: Padding(
        // Button spacing (13 Dec 2026): the filled answer 16 dp from the
        // card's edges and 12 under the question, not against them.
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BigQuestions(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
            const SizedBox(height: 12),
            // The two answers side by side; under each other when the
            // words do not fit (large text).
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                if (closeLast) action,
                TextButton(
                  key: ValueKey('${keyName}_sluiten'),
                  onPressed: onClose,
                  child: WholeWords(child: Text(closeLabel)),
                ),
                if (!closeLast) action,
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Closes [ask] for good: the answer (or the default) stays.
///
/// Group AK (round 7): when the phone cannot store it, that is said with
/// "Opnieuw" ([saveOrSay]) and the card stays; before, the error went
/// unseen and the question came back at the next start.
Future<void> _closeAsk(Settings s, String ask, VoidCallback onChanged,
    BuildContext? context) async {
  s.openAsks.remove(ask);
  bool kept;
  if (context != null && context.mounted) {
    kept = await saveOrSay(context, s,
        where: 'ask.close',
        retry: () => _closeAsk(s, ask, onChanged, context));
  } else {
    try {
      await s.save();
      kept = true;
    } catch (e) {
      await logError('ask.close', e, typeOnly: true);
      kept = false;
    }
  }
  if (kept) onChanged();
}

/// "Welke apparaten gebruik je?" before the first plan: washing machine
/// and dishwasher are on; each tap updates the plan at once.
class _AppliancesAskCard extends StatefulWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const _AppliancesAskCard({required this.settings, required this.onChanged});

  @override
  State<_AppliancesAskCard> createState() => _AppliancesAskCardState();
}

class _AppliancesAskCardState extends State<_AppliancesAskCard> {
  Settings get s => widget.settings;

  Future<void> _toggle(String id, bool on) async {
    setState(() => on ? s.applianceIds.add(id) : s.applianceIds.remove(id));
    await keepOrSay(context, s, 'ask.save');
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final none = !s.applianceIds.any(ApplianceSpec.isBuiltIn) &&
        s.customAppliances.isEmpty;
    return _AskFrame(
      keyName: 'vraag_apparaten',
      closeLabel: S.zoLaten,
      // Not with nothing chosen either: "Zo laten" would close the
      // question for good with no appliances while "Opslaan" is off.
      onClose: none ? null : _close,
      action: FilledButton(
        onPressed: none ? null : _close,
        child: Text(S.opslaan),
      ),
      children: [
        QuestionText(_noSunPlanFor(s) ? S.apparatenVraag : S.stap3Titel),
        for (final id in ApplianceSpec.builtInIds)
          ApplianceBox(
            id: id,
            value: s.applianceIds.contains(id),
            onChanged: (v) => _toggle(id, v),
          ),
        if (none)
          Text(S.kiesMinstensEen,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        // Kernflow B10 (§5): the car, the boiler and the heat pump in the
        // same question, each one box with the defaults of Settings.
        if (s.offGrid == null) ..._flexBoxes(context),
      ],
    );
  }

  Future<void> _edit(VoidCallback f) async {
    setState(f);
    await keepOrSay(context, s, 'ask.save');
    widget.onChanged();
  }

  /// What was set when the card came up (Settings may have been open
  /// before it): a box tapped by mistake and tapped back brings the
  /// phases, the heat pump's power or the heat-pump boiler back.
  late final ({
    int phases,
    bool self,
    EvHome home,
    BoilerKind boiler,
    double? boilerKw,
    double? boilerHours,
    double? heatPumpKw,
  }) _before;

  @override
  void initState() {
    super.initState();
    _before = (
      phases: s.evPhases,
      self: s.evSelf,
      home: s.evHome,
      boiler: s.boiler,
      boilerKw: s.boilerKw,
      boilerHours: s.boilerHours,
      heatPumpKw: s.heatPumpKw,
    );
  }

  void _car(bool on) {
    final had = _before.phases > 0 || _before.self;
    s
      ..evSelf = on && had && _before.self
      ..evPhases = !on ? 0 : had ? _before.phases : 1
      ..evHome = on && had ? _before.home : EvHome.daily;
  }

  void _boiler(bool electric) {
    final kind = electric
        ? BoilerKind.electric
        : _before.boiler == BoilerKind.electric
            ? BoilerKind.none
            : _before.boiler;
    s.chooseBoiler(kind);
    if (kind == _before.boiler) {
      s
        ..boilerKw = _before.boilerKw
        ..boilerHours = _before.boilerHours;
    }
  }

  /// "Opslaan" or "Zo laten". a25fix5 (asks-4): with the car and the
  /// boiler on this card ([_flexBoxes], on the grid), the later "Heb je
  /// een elektrische auto of een boiler?" is answered too.
  Future<void> _close() {
    if (s.offGrid == null) s.openAsks.remove(Settings.askBigUsers);
    return _closeAsk(s, Settings.askAppliances, widget.onChanged, context);
  }

  List<Widget> _flexBoxes(BuildContext context) {
    final car = s.evPhases > 0 || s.evSelf;
    Widget box(String key, String label, bool value, ValueChanged<bool> on) =>
        CheckboxListTile(
          key: ValueKey(key),
          contentPadding: EdgeInsets.zero,
          checkboxScaleFactor: ScaledControl.scaleOf(context),
          title: Text(label),
          value: value,
          onChanged: (v) => on(v!),
        );
    return [
      box('vraag_auto', S.autoBoilerTitel(car: true, boiler: false), car,
          (v) => _edit(() => _car(v))),
      // The same assumption as on the big-users card, with its way
      // (only while it is still the assumption: one phase).
      if (s.evPhases == 1)
        Text(carAssumption(s),
            key: const ValueKey('vraag_auto_aanname'),
            style: Theme.of(context).textTheme.bodySmall),
      // u2price (D26): a daytime question (the sun window): not without
      // panels, where the car only charges in the cheap hours.
      if (s.evPhases > 0 && s.hasPanels) ...[
        QuestionText(S.autoThuisVraag),
        const SizedBox(height: 4),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (h, label) in [
            (EvHome.daily, S.ritmeElkeDag),
            (
              EvHome.weekend,
              '${S.autoAlleenWeekend} (${weekendDaysText(s.tariffPlace.iso)})'
            ),
            (EvHome.varies, S.thuiskomWisselt),
          ])
            ChoiceChip(
              key: ValueKey('auto_thuis_${h.name}'),
              label: Text(label),
              avatar: ChoiceMark(selected: s.evHome == h),
              selected: s.evHome == h,
              onSelected: (_) => _edit(() => s.evHome = h),
            ),
        ]),
        const SizedBox(height: 4),
      ],
      // Also without panels on a price that changes in the day.
      if (boilerAsked(s))
        // update 4 (#17): the box sets an electric boiler, so it says so;
        // a heat-pump boiler (its own program) is chosen in Settings.
        box('vraag_boiler', S.boilerElektrisch,
            s.boiler == BoilerKind.electric,
            (v) => _edit(() => _boiler(v))),
      if (s.hasPanels)
        box('vraag_warmtepomp', S.warmtepompVraag, s.heatPumpKw != null,
            (v) => _edit(() {
                  s.heatPumpKw = v
                      ? _before.heatPumpKw ?? HeatPumpFields.startKw
                      : null;
                  s.heatPumpNone = !v;
                })),
    ];
  }
}

/// c5pkg2 (concurrentie p2-A): "Heb je een elektrische auto of een
/// boiler?" The car first, then the heat pump's boiler (Milieu Centraal:
/// its tank on a time switch gives the most), then the electric boiler;
/// the two boilers exclude each other. Without panels both go on the
/// cheap hours ([boilerAsked]). No "auto thuis" chips (decision of 12
/// November 2026, §25.8: the week schedule first) and no heat pump for
/// heating (Settings keeps both). The boxes are written on "Opslaan"
/// only: the card does not change under the finger. "Zo laten" keeps
/// nothing set. Either way the question is closed for good.
class _BigUsersAskCard extends StatefulWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const _BigUsersAskCard({required this.settings, required this.onChanged});

  @override
  State<_BigUsersAskCard> createState() => _BigUsersAskCardState();
}

class _BigUsersAskCardState extends State<_BigUsersAskCard> {
  Settings get s => widget.settings;
  bool _car = false;
  BoilerKind _boiler = BoilerKind.none;

  Future<void> _save() async {
    if (_car) {
      s.evSelf = false;
      s.evPhases = 1;
    }
    if (boilerAsked(s) && _boiler != BoilerKind.none) {
      s.chooseBoiler(_boiler);
    }
    await _closeAsk(s, Settings.askBigUsers, widget.onChanged, context);
  }

  @override
  Widget build(BuildContext context) {
    final boilers = boilerAsked(s);
    Widget box(String key, String label, bool value, ValueChanged<bool> on) =>
        CheckboxListTile(
          key: ValueKey(key),
          contentPadding: EdgeInsets.zero,
          checkboxScaleFactor: ScaledControl.scaleOf(context),
          title: Text(label),
          value: value,
          onChanged: (v) => setState(() => on(v!)),
        );
    final small = Theme.of(context).textTheme.bodySmall;
    return _AskFrame(
      keyName: 'vraag_groot',
      closeLabel: S.zoLaten,
      onClose: () =>
          _closeAsk(s, Settings.askBigUsers, widget.onChanged, context),
      action: FilledButton(
        key: const ValueKey('vraag_groot_opslaan'),
        onPressed: _save,
        child: Text(S.opslaan),
      ),
      children: [
        QuestionText(S.grootVraag(boiler: boilers, panels: s.hasPanels)),
        box('vraag_groot_auto', S.autoBoilerTitel(car: true, boiler: false),
            _car, (v) => _car = v),
        // Fixer 40 (r101): what the app assumes until Settings says more.
        // With the way to it in Settings (owner, December 2026).
        if (_car)
          Text(carAssumption(s),
              key: const ValueKey('vraag_groot_aanname'), style: small),
        if (boilers) ...[
          box('vraag_groot_wpboiler', S.boilerWarmtepomp,
              _boiler == BoilerKind.heatPump,
              (v) => _boiler = v ? BoilerKind.heatPump : BoilerKind.none),
          box('vraag_groot_eboiler', S.boilerElektrisch,
              _boiler == BoilerKind.electric,
              (v) => _boiler = v ? BoilerKind.electric : BoilerKind.none),
          // Hourly prices without panels: another time every day.
          if (s.hasPanels || !s.dynamicContract)
            Text(S.grootTijdschakelaar, style: small),
        ],
        const SizedBox(height: 4),
        Text(
            // P051-3: with the main group, which Settings shows first.
            S.kanAltijdBij(settingsPath(S.grpApparaten, carBoilerTitle(s))),
            style: small),
      ],
    );
  }
}

/// "Is er overdag meestal iemand thuis …?" once the plan has its
/// appliances and timers.
class _HomeAskCard extends StatefulWidget {
  final Settings settings;
  final VoidCallback onChanged;
  const _HomeAskCard({required this.settings, required this.onChanged});

  @override
  State<_HomeAskCard> createState() => _HomeAskCardState();
}

class _HomeAskCardState extends State<_HomeAskCard> {
  Settings get s => widget.settings;

  /// "Wisselt per dag" chosen (review 5, §4.3): the days below.
  bool _varies = false;

  /// a25fix5 (asks-2): when the messages came before this card moved them
  /// to the evening (an answer "Nee", a day away). Put back once the
  /// answer is "someone home" on every day again.
  NotifyWhen? _whenBefore;

  /// The evening moment for a day away (as Settings), remembering the
  /// moment from before ([_whenBefore]).
  void _eveningForAway({required bool only}) {
    final before = s.notifyWhen;
    if (only) {
      if (before == NotifyWhen.evening) return;
      _whenBefore ??= before;
      s.notifyWhen = NotifyWhen.evening;
    } else {
      if (s.eveningNotification) return;
      _whenBefore ??= before;
      s.eveningNotification = true;
    }
  }

  /// The days as they were before an answer for every day.
  List<int>? _week;

  /// Every day home again: the moment from before this card ([_whenBefore]).
  void _restoreWhen() {
    final w = _whenBefore;
    if (w == null) return;
    _whenBefore = null;
    if (s.morningNotification || s.eveningNotification) s.notifyWhen = w;
  }

  @override
  void initState() {
    super.initState();
    _varies = s.weekHome != null;
  }

  Future<void> _set(bool home) async {
    if (home == s.someoneHome && !_varies) return;
    setState(() {
      _varies = false;
      // An answer for every day replaces the week schedule (as Settings);
      // "Wisselt per dag" tapped again brings the days back.
      _week = s.weekHome ?? _week;
      s.weekHome = null;
      s.someoneHome = home;
      // Away in the daytime: the washing done when someone comes home
      // (17:00 unless changed in Settings), as Settings does.
      if (!home) s.homecomingHour ??= 17;
      // Messages already on: the evening before, but only with a timer
      // that reaches the next day's sun (kernflow B4, [SIM];
      // [eveningHelpsWhenAway], a25fix5 appliances-4).
      if (!home && s.morningNotification && !_noSunPlanFor(s) &&
          eveningHelpsWhenAway(s)) {
        _eveningForAway(only: true);
      }
      // a25fix5 (asks-2): "Ja" after "Nee" puts the moment back.
      if (home) _restoreWhen();
    });
    await keepOrSay(context, s, 'ask.save');
    widget.onChanged();
  }

  /// "Wisselt per dag": the week schedule (Settings.weekHome) starts as
  /// the answer so far; a day tapped below turns home all day or away
  /// until the usual homecoming (17:00 unless set). Settings has more
  /// choices per day.
  Future<void> _vary() async {
    if (_varies) return;
    setState(() {
      _varies = true;
      s.weekHome ??= _week ?? List.filled(7, s.usualDayHome);
    });
    await keepOrSay(context, s, 'ask.save');
    widget.onChanged();
  }

  Future<void> _toggleDay(int weekday) async {
    final week = s.weekHome ?? List.filled(7, s.usualDayHome);
    final home = week[weekday - 1] == Settings.homeAllDay;
    setState(() {
      week[weekday - 1] =
          home ? (s.homecomingHour ?? 17) : Settings.homeAllDay;
      s.weekHome = week;
      // A day away: the heads-up the evening before (as for "Nee"),
      // with a timer that reaches that far (kernflow B4, [SIM];
      // [eveningHelpsWhenAway], a25fix5 appliances-4).
      if (home &&
          s.morningNotification &&
          !_noSunPlanFor(s) &&
          eveningHelpsWhenAway(s)) {
        _eveningForAway(only: false);
      }
      // a25fix5 (asks-2): no day away left: the moment from before.
      if (!home && week.every((h) => h == Settings.homeAllDay)) {
        _restoreWhen();
      }
    });
    await keepOrSay(context, s, 'ask.save');
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final week = s.weekHome;
    return _AskFrame(
      keyName: 'vraag_thuis',
      closeLabel: S.zoLaten,
      onClose: () => _closeAsk(s, Settings.askHome, widget.onChanged, context),
      action: FilledButton(
        onPressed: () =>
            _closeAsk(s, Settings.askHome, widget.onChanged, context),
        child: Text(S.opslaan),
      ),
      children: [
        SomeoneHomeField(
          someoneHome: s.someoneHome,
          withSun: !_noSunPlanFor(s),
          onChanged: _set,
          varies: _varies,
          onVaries: _vary,
        ),
        if (_varies && week != null) ...[
          const SizedBox(height: 12),
          Text(S.thuisWisseltDagen, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 8),
          // u2a11y: 8 apart as the same chips in Settings; the days from
          // the week's first day in the app language (dim 64).
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final d in weekdaysInOrder())
                FilterChip(
                  key: ValueKey('thuis_dag_$d'),
                  label: Text(S.weekdagKort(d)),
                  avatar: ChoiceMark(
                      selected: week[d - 1] == Settings.homeAllDay,
                      multi: true),
                  selected: week[d - 1] == Settings.homeAllDay,
                  onSelected: (_) => _toggleDay(d),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(S.thuisWisseltMeer,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
        if (leaveTimeMatters(s)) ...[
          const SizedBox(height: 12),
          LeaveTimeHint(
              settings: s,
              onChanged: () async {
                setState(() {});
                await keepOrSay(context, s, 'ask.save');
                widget.onChanged();
              }),
        ],
      ],
    );
  }
}

/// R3-B (review 6, §25.5): "Heb je een thuisbatterij?" Nee / Ja /
/// Stekkerbatterij, one tap: the answer is saved and the card is gone
/// for good. Without the answer the plan promises too much with a
/// battery (§1.3). "Ja" leaves the size to Settings (the plan says so
/// under itself until it is filled in).
class _BatteryAskCard extends StatelessWidget {
  final Settings settings;
  final VoidCallback onChanged;

  /// Core batch (P004-0): Settings, where the battery's size is filled in.
  final VoidCallback? onOpenBattery;
  const _BatteryAskCard(
      {required this.settings, required this.onChanged, this.onOpenBattery});

  Future<void> _answer(BatteryKind kind, [BuildContext? context]) async {
    // Core batch (P004-0): after "Thuisbatterij" one calm line on what
    // the estimate needs, with the way to its size.
    final messenger =
        context == null ? null : ScaffoldMessenger.maybeOf(context);
    settings.battery = kind;
    await _closeAsk(settings, Settings.askBattery, onChanged, context);
    if (messenger != null &&
        kind.hasHome &&
        settings.homeBatteryNeedsSize) {
      // Group J (v2): said on iPhone too (VoiceOver skips the bar).
      if (messenger.mounted) {
        announce(messenger.context, S.accuHint, alsoShown: true);
      }
      messenger.showSnackBar(SnackBar(
        key: const ValueKey('batterij_grootte_melding'),
        // Review r3: the way to the size stays long enough to reach.
        persist: keepBarOf(messenger),
        duration: const Duration(seconds: 10),
        content: Text(S.accuHint),
        action: onOpenBattery == null
            ? null
            : BarAction(label: S.invullen, onPressed: onOpenBattery!),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return _AskFrame(
      keyName: 'vraag_batterij',
      closeLabel: S.batterijNee,
      onClose: () => _answer(BatteryKind.none),
      action: Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          OutlinedButton(
            key: const ValueKey('vraag_batterij_stekker'),
            onPressed: () => _answer(BatteryKind.plug),
            child: Text(S.batterijStekker),
          ),
          FilledButton(
            key: const ValueKey('vraag_batterij_ja'),
            onPressed: () => _answer(BatteryKind.home, context),
            child: Text(S.batterijThuis),
          ),
        ],
      ),
      children: [
        QuestionText(S.batterijVraag),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// KF (kernflow B8, §5): a country question from the rule book, with
/// "Weet ik niet". A tariff: "Ja" chooses it (fixed hours from then on);
/// the dear hours after "Bij mij is het anders": "Ja" opens the own hours
/// under Stroom en prijs. Every answer is kept with its day.
class _CountryAskCard extends StatelessWidget {
  final Settings settings;
  final QuestionRule question;
  final VoidCallback onChanged;
  final VoidCallback? onOpenPrices;
  const _CountryAskCard(
      {required this.settings,
      required this.question,
      required this.onChanged,
      this.onOpenPrices});

  Future<void> _answer(BuildContext context, String a,
      {TouPreset? choose}) async {
    settings.countryAnswers[question.meta.id] =
        (answer: a, day: ruleDay());
    if (choose != null) {
      settings.contract =
          Contract(kind: ContractKind.timeOfUse, preset: choose.id);
    }
    await keepOrSay(context, settings, 'ask.save');
    onChanged();
    if (a == 'yes' && choose == null) onOpenPrices?.call();
  }

  @override
  Widget build(BuildContext context) {
    final tariff = question.ask == QuestionAsk.tariff
        ? countryQuestionTariff(settings, question)
        : null;
    return _AskFrame(
      keyName: 'vraag_land',
      closeLast: true,
      closeLabel: S.tariefWeetNiet,
      onClose: () => _answer(context, 'unknown'),
      action: Wrap(
        spacing: 8,
        runSpacing: 4,
        // BACKLOG-UI (review 6, §12.13, kNewLook): one order everywhere,
        // "Ja · Nee · Weet ik niet" (the last is the card's close).
        children: [
          if (!newLookEnabled)
            OutlinedButton(
              key: const ValueKey('vraag_land_nee'),
              onPressed: () => _answer(context, 'no'),
              child: Text(S.nee),
            ),
          FilledButton(
            key: const ValueKey('vraag_land_ja'),
            onPressed: () => _answer(context, 'yes', choose: tariff),
            child: Text(S.ja),
          ),
          if (newLookEnabled)
            OutlinedButton(
              key: const ValueKey('vraag_land_nee'),
              onPressed: () => _answer(context, 'no'),
              child: Text(S.nee),
            ),
        ],
      ),
      children: [
        QuestionText(tariff != null
            // T1, T3 (u1taal): the tariff in the app's language, its
            // hours in the phone's clock style.
            // u2price (D53): every Spanish bill names 2.0TD (the access
            // toll); what matters is a price of its own per period.
            ? tariff.id.startsWith('es_20td')
                ? S.landVraagPerioden
                : S.landVraagTarief(S.tariefNaam(tariff.id, tariff.name),
                    clockTexts(tariff.cheapHoursOn()))
            : S.landVraagDureUren),
        const SizedBox(height: 8),
      ],
    );
  }
}

/// When the messages come, chosen on the notification card (review 4,
/// nr. 9).
enum _NotifyWhen { morning, evening, moment }

/// "Stuur me een melding op zonnige dagen" when the first useful message
/// would come: the permission (Android 13+, iOS) is asked with "Zet aan",
/// where it is clear why. With panels: morning, evening or both, the
/// evening chosen beforehand when nobody is home in the daytime. On a grey
/// day in the low-sun half year ([greyDay]) the winter promise: the
/// Sunday message with the best laundry day (review 4, nr. 4).
class _NotifyAskCard extends StatefulWidget {
  final Settings settings;
  final VoidCallback onChanged;
  final bool greyDay;
  const _NotifyAskCard(
      {required this.settings, required this.onChanged, this.greyDay = false});

  @override
  State<_NotifyAskCard> createState() => _NotifyAskCardState();
}

class _NotifyAskCardState extends State<_NotifyAskCard> {
  Settings get s => widget.settings;
  bool _busy = false;

  /// The second chance, after the first run marked as done (review 6,
  /// §2.2): "Wil je hier 's ochtends een melding van?".
  bool get _retry => !s.openAsks.contains(Settings.askNotify);
  // Kernflow B4 with the [SIM]: the evening before only for a timer
  // that reaches the next day's sun; else the morning.
  // A getter, so the card follows the settings live, as [_turnOn] does;
  // "moment" (appliances without a timer, someone home) has its own line.
  _NotifyWhen get _when => switch (s.defaultNotifyWhen) {
        NotifyWhen.evening => _NotifyWhen.evening,
        NotifyWhen.moment => _NotifyWhen.moment,
        _ => _NotifyWhen.morning,
      };

  /// Review 6, §5.6 (R3-A): "Seintje op het startmoment", asked once,
  /// here: with a plan on the sun, an appliance without a timer, and not
  /// chosen before. Off until ticked.
  late final bool _askStartNudge = !_noSunPlanFor(s) &&
      s.startNudge == null &&
      s.hasNoTimerAppliance;
  Future<void> _turnOn() async {
    if (_busy) return;
    setState(() => _busy = true);
    // The card closes below: the line after it needs these now.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    bool granted;
    try {
      granted = await Notifications.requestPermission();
    } catch (_) {
      // No answer from the system (no plugin): not a no.
      granted = true;
    }
    if (granted) {
      if (_noSunPlanFor(s)) {
        // Without panels only the morning message about the price.
        s.morningNotification = true;
        s.eveningNotification = false;
      } else {
        // The second chance asks about the morning only.
        final when = _retry ? _NotifyWhen.morning : _when;
        s.morningNotification = when != _NotifyWhen.evening;
        // "Moment" rides on the morning switch (set below).
        s.eveningNotification = when == _NotifyWhen.evening;
      }
      // Review 7, fix 12: one button, the default of kernflow B4 (with
      // the [SIM]): the evening before only for a timer of 20 hours or
      // more and nobody home; appliances without a timer and someone home:
      // the moment itself (the start-moment message rides on it); else
      // the morning. The other choices are in Settings → Meldingen.
      if (!_retry && s.defaultNotifyWhen == NotifyWhen.moment) {
        if (_askStartNudge) s.startNudge = true;
        if (s.notifyWhen == NotifyWhen.morning) {
          s.notifyWhen = NotifyWhen.moment;
        }
      }
    }
    notifyAnswered(s);
    // Round 6 (AD11): a phone that cannot store says so ("Opnieuw"), and
    // the button comes back: it stayed grey for good.
    Future<void> store() async {
      if (!mounted) return;
      if (await saveOrSay(context, s, where: 'notify.save', retry: store)) {
        _turnOnSaved(granted, messenger: messenger, navigator: navigator);
      } else if (mounted) {
        setState(() => _busy = false);
      }
    }

    await store();
  }

  /// What follows a stored answer of [_turnOn]: the line after a no, the
  /// test message after a yes, and the card closes.
  void _turnOnSaved(bool granted,
      {required ScaffoldMessengerState messenger,
      required NavigatorState navigator}) {
    if (!mounted) return;
    if (!granted) {
      // u2a11y: said on iOS too (VoiceOver skips a SnackBar).
      announce(context, S.meldingenGeweigerd, alsoShown: true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        persist: keepBar(context),
        duration: const Duration(seconds: 10),
        content: Text(S.meldingenGeweigerd),
        action: BarAction(
          label: S.openAppInstellingen,
          onPressed: SystemChannel.openAppSettings,
        ),
      ));
    }
    // Review 6, §5.1 (R3-A): try one now, not on the first sunny day.
    if (granted) offerTestMessage(messenger, navigator, s);
    widget.onChanged();
  }

  /// "Nee, geen meldingen" (review 6, §2.2): the messages stay off, and
  /// one line says for ten seconds where they can be turned on. The
  /// first no leaves one second chance ([Settings.askNotifyRetry]); the
  /// no to that one is final.
  Future<void> _decline() async {
    final first = s.openAsks.remove(Settings.askNotify);
    if (first) {
      s.openAsks.add(Settings.askNotifyRetry);
    } else {
      s.openAsks.remove(Settings.askNotifyRetry);
    }
    final kept = await keepOrSay(context, s, 'ask.save');
    if (kept && mounted) {
      announce(context, S.meldingenLaterAan, alsoShown: true);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        key: const ValueKey('melding_later_aan'),
        persist: keepBar(context),
        // It names a path in Settings: as long as the other lines that
        // explain (10 s), to read in peace.
        duration: const Duration(seconds: 10),
        content: Text(S.meldingenLaterAan),
      ));
    }
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final panels = !_noSunPlanFor(s);
    final retry = _retry;
    // The Sunday message rides on the morning switch: promise it only
    // when the morning is chosen. FLAGS agent: and only when it can come
    // at all ([weekMessageEnabled], on at launch) and was chosen in
    // Settings ([Settings.weekMessage]); before, 1.0 promised a Sunday
    // message in winter that never came.
    final winter = weekMessageEnabled &&
        s.weekMessage &&
        panels &&
        widget.greyDay &&
        _when == _NotifyWhen.morning &&
        // The low-sun half year, by the rule of the message's own slot
        // (`weeklySlotFor`): [lowSunHalfYear].
        lowSunHalfYear(placeNow(), s.lat);
    final sub = !panels || retry
        ? null
        : winter
            ? S.meldingWinterSub
            : switch (_when) {
                _NotifyWhen.evening => S.meldingAvondSub,
                _NotifyWhen.moment => S.wanneerMomentUitleg,
                _NotifyWhen.morning => S.meldingSub,
              };
    return _AskFrame(
      keyName: 'vraag_melding',
      closeLabel: S.geenMeldingen,
      onClose: _decline,
      action: FilledButton.icon(
        key: const ValueKey('melding_aanzetten'),
        icon: const AppIcon(Icons.notifications_active_outlined),
        onPressed: _busy ? null : _turnOn,
        label: Text(S.jaMeldHetMe),
      ),
      children: [
        QuestionText(retry
            ? S.meldingHerkansing
            : panels
                ? S.meldingKnop
                : S.meldingGoedkoop),
        if (sub != null) ...[
          const SizedBox(height: 4),
          Text(sub,
              key: const ValueKey('melding_sub'),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        ],
        const SizedBox(height: 8),
      ],
    );
  }
}

/// "Kies nog welke uren goedkoper zijn …" with the button to them, for a
/// household with panels and "Goedkoper op vaste uren" without the hours
/// (without panels the price plan says it, today/tariff_day.dart).
class HoursMissingLine extends StatelessWidget {
  final VoidCallback onOpen;

  /// [cheapHoursMissingText].
  final String text;
  const HoursMissingLine(
      {super.key, required this.text, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      // Spacing standard (21 Nov 2026): 12 below, as every block.
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        key: const ValueKey('uren_ontbreken_panelen'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: theme.textTheme.bodyLarge),
          TextButton.icon(
              key: const ValueKey('uren_kiezen'),
              icon: const AppIcon(Icons.schedule),
              label: Text(S.urenKiezen),
              onPressed: onOpen),
        ],
      ),
    );
  }
}
