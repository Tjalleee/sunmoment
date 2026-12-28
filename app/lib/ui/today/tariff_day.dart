// Everyone saves (internal notes): the plan on the
// price for households without panels, the cheap hours for what does not
// fit in the sun, one tip at a time, and the week's figure.
library;

import 'dart:async';
import 'dart:math';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../../background/notification_actions.dart' show shiftTapStartUtc;
import '../../config.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/place_clock.dart';
import '../../core/price_plan.dart' show cheapMomentOf, cheapSpanAtNight;
import '../../core/price_advice.dart';
import '../../background/notifications.dart'
    show Notifications;
import '../../core/day_plan.dart';
import '../../core/outage_text.dart';
import '../../core/day_sentence.dart' show endTimeClock, smallAfterColon;
import '../../core/run_view.dart';
import '../../core/also_good.dart';
import '../../core/tariff.dart';
import '../../core/tips.dart';
import '../../core/regelboek.dart' show CapacityForm;
import '../../data/countries.dart' show Country, europeCodes;
import '../../data/day_prices.dart'
    show
        energinetPricesStopped,
        hourlyPricesOldSince,
        pricesOnTheDayOnly,
        hourlyPricesUnreached;
import '../../data/own_price.dart' show homePriceActive;
import '../../data/places.dart' show Region;
import '../../data/day_skips.dart';
import '../../data/savings.dart' show currencyDecimals;
import '../../data/settings.dart';
import '../../data/run_log.dart';
import '../../data/shift_log.dart';
import '../../l10n/strings.dart';
import '../announce.dart';
import '../appliance_icons.dart';
import '../price_strip.dart' show PriceStrip;
import '../../core/run_clock.dart' show priceDryerWaits, runClock;
import '../run_calendar.dart' show addRunToCalendar;
import 'run_button.dart' show runTapFeel;
import '../savings_screen.dart';
import '../setup_fields.dart';
import '../theme.dart';
import '../icon_scale.dart';
import '../contract_fields.dart' show cheapHoursMissing, cheapHoursMissingText;
import '../kwh_info.dart';
import '../why_sheet.dart';
import '../why_text.dart';
import '../bar_action.dart' show BarAction;
import '../whole_words.dart';
import '../../core/why.dart';
import 'banners.dart' show sinceLabel;
import 'day_cards.dart';
import 'hints.dart';
import 'one_price_ways.dart';
import 'plan_row_model.dart' show loggedRunLine;
import 'plan_timeline.dart'
    show PlanRow, PlanTimeline, RunStatus, SkipMenu, WhyIcon, kPlanTextStart;
import 'sky_card.dart';
import 'timer_reminder.dart';
import '../../feedback/error_log.dart';
import '../app_icon.dart';
import '../retry_button.dart';
import '../section_heading.dart';

/// The price of a kWh the user entered for all day (tips count money
/// only with it, research §4): the contract's one price, else the own
/// tariff's.
double? ownAllDayPrice(Settings s) {
  final c = s.contract;
  if (c?.price != null && c!.currency == s.currency) return c.price;
  final t = s.ownTariff;
  if (t?.price != null && t!.currency == s.currency) return t.price;
  return null;
}

/// r5-b (review 5, §5.2): an amount too small to be worth saying ("Dit
/// plan scheelt je zo'n € 0,02"): below 0,10 of a currency with cents,
/// below 10 of one without; then the kWh line says it. Null or zero: no
/// amount. u1price (S5): the one money floor of the app ([kMoneyFloor],
/// [kMoneyFloorWhole]): Today and the savings screen's week and month.
bool trivialMoney(String? currency, double? amount) {
  if (amount == null || amount <= 0) return true;
  if (currency == null) return false;
  final own = kMoneyFloorOwn[currency];
  if (own != null) return amount < own;
  return amount <
      (currencyDecimals(currency) == 0 ? kMoneyFloorWhole : kMoneyFloor);
}

/// The floor in a currency whose unit is worth far less than a euro, so
/// the same few cents of value are hidden everywhere (about € 0,10; round
/// numbers, no exchange rate is followed): 0,10 kr. would be some 1 cent.
const kMoneyFloorOwn = <String, double>{
  'DKK': 1, 'SEK': 1, 'NOK': 1, 'CZK': 2, 'PLN': 0.5, 'RON': 0.5,
  'HUF': 40, 'MXN': 2, 'TRY': 4, 'JPY': 20,
};

/// u1price (S5): below this an amount is not said (a currency with
/// cents); [kMoneyFloorWhole] for a currency without.
const kMoneyFloor = 0.10;
const kMoneyFloorWhole = 10;

/// Shown once (on one day), until "Niet nu": the way to the prices.
const _priceInviteDayKey = 'price_invite_day_v1';
const _priceInviteClosedKey = 'price_invite_closed_v1';

/// One appliance's cheapest moment: what to do now, and "Aangezet" /
/// "Timer gezet" that counts it (data/shift_log.dart).
/// update 3 (u3today): what a row in the cheap hours says and whether
/// its button reads "Timer gezet" ([_CheapRunRow.lineOf]), for tests.
@visibleForTesting
({String line, bool timer, bool later, DateTime shownUtc}) cheapRowLine(
        Settings settings, Appliance appliance, DateTime startUtc,
        {required bool isToday, required DateTime nowUtc}) =>
    _CheapRunRow.lineOf(settings, appliance, startUtc,
        isToday: isToday, nowUtc: nowUtc);

class _CheapRunRow extends StatelessWidget {
  final Settings settings;
  final Appliance appliance;

  /// Null only for a [logged] run whose start is not known (logged by an
  /// older version).
  final DateTime? startUtc;

  /// The room around [startUtc] ([CheapRun.room]).
  final RunRoom? room;

  /// The cheaper side of [startUtc] ([CheapRun.stepWorth]).
  final StepWorth? stepWorth;
  final bool isToday;
  final bool logged;

  /// u2widget (D87): the card's day (local date), for the calendar UID.
  final DateTime? day;

  /// "Timer gezet" / "Aangezet", with the start the row showed.
  final ValueChanged<DateTime>? onLog;
  final VoidCallback? onUnlog;

  /// "Waarom dit moment?" (design §0b).
  final Why Function()? why;

  /// r5-b (review 5, §3.3): "Vandaag niet" / "Al gedaan" for this run
  /// (null: not left alone), and the way to set or undo it.
  final SkipKind? skip;
  final ValueChanged<SkipKind?>? onSkip;

  /// A [logged] run that a housemate's phone marked: the name of that
  /// phone ('' without one); null for a run marked here. Then the row says
  /// who, and only that phone can take it back, as on the sunny card.
  final String? mate;

  /// r4-m3 (review 4, #44): what the run costs with the user's own price
  /// formula for hourly prices ("± € 0,08 met jouw prijs"); null without.
  final String? cost;

  /// R3-D (review 6, §3.4): without panels the rows stand in the same
  /// card and the same build as the sunny plan ([PlanRow]); with panels
  /// (the small card under the sun plan) they stay plain.
  final bool timeline;
  final bool isLast;

  /// The first run to act on now: the row with the soft field.
  final bool loud;

  /// The day's card above says this row's act already: here small.
  final bool quietAct;
  const _CheapRunRow(
      {required this.settings,
      this.timeline = false,
      this.isLast = true,
      this.loud = false,
      this.quietAct = false,
      required this.appliance,
      required this.startUtc,
      this.room,
      this.stepWorth,
      required this.isToday,
      required this.logged,
      this.day,
      this.onLog,
      this.onUnlog,
      this.why,
      this.cost,
      this.skip,
      this.onSkip,
      this.mate});

  /// The row's frame: plain (icon, name, [body]) or, with [timeline], a
  /// row of the plan's card ([PlanRow], review 6, §3.4).
  Widget _frame(BuildContext context,
      {required RunStatus status,
      required List<Widget> body,
      List<Widget> trailing = const [],
      Widget? why}) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final name = S.applianceName(appliance.id);
    if (timeline) {
      return PlanRow(
        key: ValueKey('goedkoop_${appliance.id}'),
        status: status,
        chip: false,
        loud: loud,
        tone: theme.colorScheme.primary,
        time: null,
        icon: applianceIcon(appliance.id),
        name: name,
        trailing: why,
        isLast: isLast,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            ...body,
            if (trailing.isNotEmpty)
              Wrap(children: trailing),
          ],
        ),
      );
    }
    return Padding(
      key: ValueKey('goedkoop_${appliance.id}'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: AppIcon(applianceIcon(appliance.id), color: muted),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WholeWords(child: Text(name, style: theme.textTheme.bodyMedium)),
                ...body,
              ],
            ),
          ),
          ...trailing,
          ?why,
        ],
      ),
    );
  }

  /// Today's card, a run tomorrow in the daytime (hourly prices, when
  /// tomorrow's midday is cheaper than tonight): "Start morgen rond …".
  /// SLOT-LOGICA-3: and, seen in the night, a run in the night after
  /// ([nightAfter]): at 05:30 "Start rond 05:00" is tomorrow's.
  static bool _startsTomorrow(DateTime startUtc, DateTime nowUtc) {
    final wall = placeTime(startUtc);
    return (!sameDate(wall, placeTime(nowUtc)) &&
            wall.hour >= kOvernightUntilHour) ||
        nightAfter(startUtc, nowUtc);
  }

  /// What the row says to do now, and whether that is setting a timer
  /// ([timer]) or cannot be done yet ([later]).
  static ({String line, bool timer, bool later, DateTime shownUtc}) lineOf(
      Settings settings, Appliance appliance, DateTime startUtc,
      {required bool isToday, required DateTime nowUtc,
      RunRoom? room,
      StepWorth? stepWorth}) {
    final run = PlannedRun(
        appliance: appliance,
        startUtc: startUtc,
        room: room,
        stepWorth: stepWorth);
    // update 3 (u3today): the rule of the sun's rows, the widget, the
    // message and the first-week hint: the household's [timerUnknown],
    // for an appliance with a timer. Before, only a built-in appliance
    // counted here: an own appliance said "Timer gezet" in the cheap
    // hours while the sun's rows and the hint said "Aangezet".
    final unknown = isToday &&
        appliance.timerKind != TimerKind.none &&
        timerUnknown(settings);
    // u1surf (C5): with the timer not known, the planned start while it
    // is ahead ("Start rond 23:00", as the title and the plan), not the
    // start a guessed timer would give ([runClock]).
    final shownUtc = isToday
        ? runClock(runView(LateRun(run, over: false), nowUtc),
                nowUtc: nowUtc, unknownTimer: unknown)
            .startUtc
        : run.startUtc;
    final start = clockAt(shownUtc);
    final String line;
    var timer = false;
    var later = false;
    if (unknown) {
      // update 4 (a50 #49): an act, as the sun's rows say it.
      line = S.laatRondStarten(start);
    } else if (!isToday || appliance.timerKind == TimerKind.none) {
      // Fixer 36 (r91) let a run started by hand go to tomorrow's
      // daytime (someone home then): on today's card that start says
      // "morgen" ([_startsTomorrow]), not a bare "Start om 11:00".
      line = !isToday
          ? S.startRond(start)
          : _startsTomorrow(shownUtc, nowUtc)
              ? S.startMorgenRond(start)
              : S.startOm(start);
    } else {
      final i = timerInstruction(run, nowUtc);
      timer = !i.startNow && !i.beyondTimerRange;
      later = i.beyondTimerRange;
      line = i.beyondTimerRange &&
              handStartInMorning(i.settableFromUtc!, run.startUtc, nowUtc)
          ? S.aiMorgenAan(start)
          : i.beyondTimerRange
          // The night is further than the timer reaches: set it later.
          ? timerFromText(i.settableFromUtc!, nowUtc,
              nextMorning: () => S.timerMorgenochtend,
              from: (t, {required otherDay}) =>
                  S.timerVanaf(t, morgen: otherDay))
          : i.startNow
          ? S.zetNuAan
          : switch (i.kind) {
              TimerKind.readyIn ||
              TimerKind.startIn =>
                S.zetTimerOp(S.uren(i.delay!)),
              TimerKind.endTime => S.eindtijd(endTimeClock(i)),
              TimerKind.none => S.startOm(start),
            };
    }
    return (line: line, timer: timer, later: later, shownUtc: shownUtc);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final nowUtc = utcNow();
    final name = S.applianceName(appliance.id);
    if (logged) return _loggedRow(context, name);
    if (skip case final k?) return _skippedRow(context, name, k);
    // r5-b (review 5, §2.11): the start the timer set now really gives, as
    // on the sunny card (core/run_view.dart): a relative timer rounds up.
    // Review 6, §1.8 (R6-D1): until the timer question is answered the
    // kind of timer is a guess: the moment only, no timer setting.
    final l = lineOf(settings, appliance, this.startUtc!,
        isToday: isToday, nowUtc: nowUtc, room: room, stepWorth: stepWorth);
    final shownUtc = l.shownUtc;
    // P053-0: without a timer, tapped well before the cheap start: the
    // tap's time (as the sunny card, [tapStartUtc]).
    DateTime logAt() =>
        shiftTapStartUtc(appliance.timerKind, shownUtc, utcNow());
    final startUtc = shownUtc;
    final start = clockAt(startUtc);
    // Today's card, a run tomorrow in the daytime (hourly prices, when
    // tomorrow's midday is cheaper than tonight): "Start morgen rond …".
    final nextDay = isToday && _startsTomorrow(startUtc, nowUtc);
    final line = l.line;
    final timer = l.timer;
    // The timer cannot be set yet: nothing to mark now.
    final later = l.later;
    // Review 6, §3.6 (R4-A): the timer cannot be set yet: "Herinner me om
    // 13:00", from this moment.
    // Group P (round 4): in the awake hours, as the sunny rows ask it
    // ([wakeSettableFrom]): "Stel hem morgenochtend in" stood above
    // "Herinner me morgen om 00:00" (hourly prices, a cheap midday
    // tomorrow seen in the evening).
    final settableFrom = isToday && later
        ? timerInstruction(
                PlannedRun(
                    appliance: appliance,
                    startUtc: this.startUtc!,
                    room: room,
                    stepWorth: stepWorth),
                nowUtc)
            .settableFromUtc
        : null;
    final remindFrom = settableFrom == null
        ? null
        : wakeSettableFrom(settableFrom, this.startUtc!);
    final skipMenu = isToday && onSkip != null
        ? SkipMenu(
            key: ValueKey('keuzes_goedkoop_${appliance.id}'),
            // Alignment round (30 Nov 2026): a line of its own under the
            // row when the timer cannot be set yet (and under the
            // reminder, 14 Dec 2026).
            atStart: later && (timeline || remindFrom != null),
            applianceId: appliance.id,
            sun: false,
            onPick: onSkip!,
            // GROUP-W (angle 225): the run in the user's own calendar,
            // as a run on the sun (ui/today.dart): from the start the
            // row shows, for the program's length.
            onCalendar: () => addRunToCalendar(context,
                applianceId: appliance.id,
                startUtc: startUtc,
                endUtc: startUtc.add(appliance.programDuration),
                startLocal: placeTime(startUtc),
                nowUtc: utcNow(),
                // u1surf (C5): one entry per run, however often shared.
                plannedStartUtc: this.startUtc,
                // u2widget (D87): by the card's day, not the start's date.
                planDay: day))
        : null;
    return _frame(
      context,
      status: !isToday || later ? RunStatus.later : RunStatus.now,
      body: [
        // Only the act bold, not its reason (review 4, #24). R8 #10 (as
        // review 7, fix 4): the day's card above says it already: only
        // the name and the button.
        if (!quietAct)
        ActionText(line,
            style: quietAct
                ? theme.textTheme.bodyMedium
                : theme.textTheme.bodyLarge,
            actStyle: quietAct
                ? theme.textTheme.bodyMedium
                : theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
        if (!quietAct &&
            line != S.startOm(start) &&
            line != S.startRond(start) &&
            line != S.aiMorgenAan(start) &&
            line != S.laatRondStarten(start) &&
            line != S.startMorgenRond(start))
          Text(nextDay ? S.startMorgenRond(start) : S.startRond(start),
              style: theme.textTheme.bodyMedium?.copyWith(
                  color: timeline && loud
                      ? theme.colorScheme.onSurface
                      : muted)),
        if (cost != null)
          Text(S.beurtKost(cost!),
              key: ValueKey('goedkoop_kost_${appliance.id}'),
              style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
        // Review 6, §3.6 (R4-A): the timer cannot be set yet: "Herinner
        // me om 13:00".
        if (remindFrom case final from?) ...[
          TimerReminderButton(
              run: PlannedRun(appliance: appliance, startUtc: this.startUtc!),
              noTimer: line == S.aiMorgenAan(start),
              settableFromUtc: from),
          // 14 Dec 2026: "Andere tijd" under the reminder, as on the
          // sunny rows; at the row's end it narrowed the column and
          // broke "Herinner me om 14:00" over two lines.
          ?skipMenu,
        ],
        // Fixer 4 (review r9): no timer, the cheap start later today
        // ("Start om 23:00"): "Herinner me om 23:00", as on the sun's
        // rows. The button shows only from 5 minutes ahead, on today.
        // Also for a start tomorrow in the daytime ("Start morgen rond
        // 12:00"): that is the one to forget.
        if (isToday &&
            appliance.timerKind == TimerKind.none &&
            line == (nextDay ? S.startMorgenRond(start) : S.startOm(start)))
          TimerReminderButton(
              key: ValueKey('goedkoop_herinner_${appliance.id}'),
              run: PlannedRun(appliance: appliance, startUtc: startUtc),
              settableFromUtc: startUtc,
              noTimer: true),
        // Review 6, §1.26 (R6-D2): nothing to mark yet (the timer
        // cannot be set): no row for a lonely menu; it stands at
        // the row's end, next to the "?".
        if (isToday && !later) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                // Owner items 17 Nov: a button is its own node (WhyButton).
                container: true,
                label:
                    timer ? S.markeerTimerGezet(name) : S.markeerAangezet(name),
                button: true,
                // Cycle 2, round 6: excludeSemantics drops the button's
                // own tap action; without onTap a screen reader cannot
                // press it.
                enabled: onLog != null,
                onTap: onLog == null ? null : () => onLog!(logAt()),
                excludeSemantics: true,
                // Review 6, §4.1 (R6-D1): no check mark before the
                // tap; filled, 48 high.
                child: FilledButton(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(64, 48)),
                    onPressed: onLog == null ? null : () => onLog!(logAt()),
                    child: Text(timer ? S.timerGezet : S.gedaan)),
              ),
              // "Vandaag niet" / "Al gedaan", as on the sunny card
              // (r5-b, review 5, §3.3).
              ?skipMenu,
            ],
          ),
        ],
      ],
      trailing: [
        if (later && remindFrom == null) ?skipMenu,
      ],
      // Why this moment: the small icon at the row's end, as on the
      // sunny card (r5-b, review 5, §3.3).
      why: why == null
          ? null
          : WhyIcon(
              key: ValueKey('waarom_goedkoop_${appliance.id}'),
              label: S.waaromVan(name),
              why: why!),
    );
  }

  /// Left alone today: quiet, nothing counted, and the way back.
  Widget _skippedRow(BuildContext context, String name, SkipKind k) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return _frame(context, status: RunStatus.skipped, body: [
      IconLine(
          size: 18,
          icon: (size) => AppIcon(
              k == SkipKind.notToday
                  ? Icons.do_not_disturb_on_outlined
                  : Icons.check,
              size: size,
              color: muted),
          style: theme.textTheme.bodyMedium,
          child: Text(
              k == SkipKind.notToday ? S.vandaagNiet : S.alGedaanNietGeteld,
              key: ValueKey('goedkoop_overgeslagen_${appliance.id}'),
              style: theme.textTheme.bodyMedium?.copyWith(color: muted))),
      if (isToday && onSkip != null)
        TextButton.icon(
            key: ValueKey('goedkoop_terug_${appliance.id}'),
            onPressed: () => onSkip!(null),
            icon: AppIcon(Icons.undo, size: scaledIconSize(context, 18)),
            label: Text(S.ongedaanMaken)),
    ]);
  }

  /// Marked "Aangezet" / "Timer gezet": calm, as on the sunny card, with
  /// the start it was given then, and the way back.
  Widget _loggedRow(BuildContext context, String name) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    // Group AK (round 7): the sunny card's line ([loggedRunLine]): never
    // "Timer gezet" for a tap "now" whose start rounds up, and once
    // started, when it is done.
    final mark = startUtc == null
        ? null
        : loggedRunLine(startUtc!, appliance, utcNow());
    final timer = mark?.timer ?? false;
    final line = mark?.text ?? S.gedaan;
    final by = mate;
    final who = by == null
        ? ''
        : '${by.isEmpty ? S.eenHuisgenoot : by}${S.zinPunt}${S.zinTussen}'
            '${S.terugOpDieTelefoon}';
    final text = by == null ? line : '$line · $who';
    return _frame(context, status: RunStatus.logged, body: [
      IconLine(
          size: 18,
          icon: (size) => AppIcon(Icons.check_circle,
              size: size,
              color: SunColors.of(context).good,
              semanticLabel:
                  timer ? S.isTimerGezet(name) : S.isAangezet(name)),
          style: theme.textTheme.bodyMedium,
          child: Text(text,
              // A screen reader says a comma, not "dot" for the "·".
              semanticsLabel: by == null
                  ? null
                  : '${line.replaceAll(' · ', S.listSeparator)}'
                      '${S.listSeparator}$who',
              key: ValueKey('goedkoop_gedaan_${appliance.id}'),
              style: theme.textTheme.bodyMedium?.copyWith(color: muted))),
      if (isToday && onUnlog != null) ...[
        const SizedBox(height: 8),
        Semantics(
          label: S.veld(name, S.ongedaanMaken),
          button: true,
          enabled: onUnlog != null,
          onTap: onUnlog,
          excludeSemantics: true,
          child: TextButton.icon(
              onPressed: onUnlog,
              icon: AppIcon(Icons.undo, size: scaledIconSize(context, 18)),
              label: Text(S.ongedaanMaken)),
        ),
      ],
    ]);
  }
}

/// alsogood1 (V4, [kAlsoGood]): "Ook goed: starten om 13:30" for [a] on hourly
/// prices ([hours]): a second start on the same day, wholly in cheap hours
/// and about as cheap as its planned run in [runs] ([alsoGoodOnPrice]).
/// Null without hourly prices, for a run tonight or tomorrow, when
/// nobody is home for an appliance that needs someone (without a
/// homecoming hour), or when there is no such moment.
String? alsoGoodOnPriceLine(Settings s, DateTime day, Appliance a,
    List<CheapRun> runs, List<PriceHour> hours, DateTime nowUtc) {
  if (!alsoGoodEnabled || hours.isEmpty) return null;
  final run = runs.where((r) => r.applianceIds.contains(a.id)).firstOrNull;
  if (run == null || run.overnight || run.nextDay) return null;
  var from = nowUtc;
  if (!s.homeOn(day) &&
      (a.needsSomeoneHome || a.timerKind == TimerKind.none)) {
    final h = s.homecomingOn(day);
    if (h == null) return null;
    final home = placeDateUtc(day.year, day.month, day.day, h);
    if (home.isAfter(from)) from = home;
  }
  final byId = {for (final x in s.toAppliances()) x.id: x};
  final found = alsoGoodOnPrice(hours, a, run.startUtc,
      notBeforeUtc: from,
      quiet: s.noRunHours,
      // As the plan itself ([Settings.sunCostsFeedIn]).
      sunCost: s.sunCostsFeedIn ? sunUpAt(s.lat, s.lon) : null,
      others: [
        for (final r in runs)
          for (final id in r.applianceIds)
            if (id != a.id)
              if (byId[id] case final Appliance x)
                PlannedRun(appliance: x, startUtc: r.startUtc),
      ]);
  return found == null ? null : S.ookGoed(clockAt(found.startUtc));
}

/// R3-D (review 6, §3.4): the day's card of a home without panels, in the
/// form of [DayHero] but compact: a neutral evening sky, when it is cheap
/// as the small title and what to do as the large line.
class _CheapDayHero extends StatelessWidget {
  final String? title;

  /// Fixer 77 (r200): [title] read aloud with the window as words ("van
  /// 01:00 tot 06:00"), as on the sunny hero (day_cards.dart); null: as
  /// shown.
  final String? spokenTitle;
  final String? act;
  final String? note;

  /// alsogood1 (V4, [kAlsoGood]): "Ook goed: starten om 13:30", a second good start
  /// on the hourly prices, one calm line under the act; null: none.
  final String? also;

  /// SLOT-LOGICA-2 (group W, open): "Deel met huisgenoot", in the head's
  /// first line as on [DayHero]; null: no button.
  final VoidCallback? onShare;
  const _CheapDayHero(
      {super.key,
      this.title,
      this.spokenTitle,
      this.act,
      this.note,
      this.also,
      this.onShare});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tones = SkyTones.of(SkyMood.grey, theme.brightness);
    final muted = theme.colorScheme.onSurfaceVariant;
    // The head's first line with the share button beside it (kernflow
    // §7.1: [dayShareEnabled]).
    Widget withShare(Widget first) => onShare == null || !dayShareEnabled
        ? first
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              IconButton(
                icon: AppIcon(shareIcon),
                tooltip: S.deelKnop,
                onPressed: onShare,
              ),
            ],
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: tones.gradient,
        borderRadius: BorderRadius.circular(SunRadii.l),
        border: Border.all(color: tones.edge),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 96),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (title != null)
                withShare(Semantics(
                  // C49 (u1taal): the heading is a node of its own.
                  container: true,
                  header: act == null,
                  child: Text(title!,
                      key: const ValueKey('dal_kop_titel'),
                      semanticsLabel: spokenTitle,
                      style: act == null
                          ? theme.textTheme.titleLarge
                          : theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600, color: muted)),
                )),
              if (act != null) ...[
                if (title != null) const SizedBox(height: 4),
                if (title != null)
                  Semantics(
                    container: true,
                    header: true,
                    child: WholeWordsText(act!,
                        textKey: const ValueKey('dal_kop_doe'),
                        style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700, height: 30 / 24)),
                  )
                else
                  withShare(Semantics(
                    container: true,
                    header: true,
                    child: WholeWordsText(act!,
                        textKey: const ValueKey('dal_kop_doe'),
                        style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w700, height: 30 / 24)),
                  )),
              ],
              if (note != null) ...[
                const SizedBox(height: 8),
                Text(note!,
                    key: const ValueKey('dal_kop_melding'),
                    style: theme.textTheme.bodyLarge),
              ],
              // alsogood1 (V4): small and muted, under the advice.
              if (also != null) ...[
                const SizedBox(height: 4),
                Text(also!,
                    key: const ValueKey('ook_goed'),
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The note for a day with hourly prices where they are not here. Today's
/// are published the day before: an outage or no internet. Another day's
/// usually come in the afternoon or evening; group AB (round 5): unless
/// the ask for them got no answer, then it says so (and how to try again),
/// instead of "not in yet" while they may well be. New Zealand's only come
/// on the day itself ([pricesOnTheDayOnly]): until noon that is why
/// today's are missing, and tomorrow's are never "later today".
String missingHourlyPricesNote(Settings s, DateTime day,
    {required bool isToday}) {
  // UURPRIJS THUIS: only the phone at home can fetch them.
  if (homePriceActive(s)) {
    return S.zinnen(isToday ? S.thuisPrijsDagNiet : S.uurprijzenNogNiet,
        S.thuisPrijsOpen);
  }
  if (pricesOnTheDayOnly(s) && (!isToday || placeNow().hour < 12)) {
    return isToday && hourlyPricesUnreached(s, isoDay(day))
        ? S.uurprijzenVandaagNiet
        : S.uurprijzenNzOpDeDag;
  }
  if (isToday) return S.uurprijzenVandaagNiet;
  return hourlyPricesUnreached(s, isoDay(day))
      ? S.zinnen(S.abUurprijzenGeenVerbinding, S.trekOmlaag)
      : S.uurprijzenNogNiet;
}

/// The day without panels (or what does not fit in the sun, with
/// [sunPlan]): when each appliance is cheapest, one figure, the source of
/// the hours; with one price all day, honestly that the time does not
/// matter, and a tip.
class TariffDayCard extends StatefulWidget {
  final Settings settings;
  final DateTime day;
  final bool isToday;

  /// With panels: the sun plan goes first.
  final DayPlan? sunPlan;

  /// Kernflow B7 (§3, KE): with panels, the rows stand inside the day's
  /// one plan, under the sun's rows: no card of their own.
  final bool inPlan;

  /// KF (B7): with panels, no cheap hours left that day: the rows stand on
  /// the least dear moment. Their heading then says "Minst duur", not
  /// "Goedkope uren" (each row has its own time).
  final bool leastDear;

  /// Sunny (for the line instead of the dryer).
  final bool sunny;

  /// "Elk uur een andere prijs" (a day-ahead zone): the ranked hours of this day
  /// and the next, from data/day_prices.dart.
  final List<PriceHour> dynamicHours;
  final List<PriceHour> nextDynamicHours;
  final Map<String, DateTime?> started;

  /// The log of the cheap hours as Today read it, so the first build
  /// already knows what was marked (the card reads it again itself).
  final ShiftLog? shiftLog;
  final VoidCallback onOpenPrices;

  /// Review 8.16.1: "Opnieuw" under "today's hourly prices are not in";
  /// null: no button.
  final FutureOr<void> Function()? onRetryPrices;

  /// The timer question while the timers are not chosen yet.
  final Widget? timerQuestion;

  /// Without panels: the sun and the temperature ([SkyCard]), shown only
  /// with one price all day (no cheap hours, no hourly prices), under
  /// "the time does not matter".
  final Widget? sky;

  /// r5-b (review 5, §3.3): today's runs left alone ("Vandaag niet", "Al
  /// gedaan"); also in [started], so they are not planned again.
  final Map<String, SkipKind> skipped;

  /// The runs a housemate's phone marked, with that phone's name ('' when
  /// it has none).
  final Map<String, String> byMate;

  /// Sets or (null) undoes a run's skip; null: no menu (tests, tomorrow).
  final void Function(String id, SkipKind? kind)? onSkip;

  /// The first week of use: standing explanations still show in full
  /// (review 5, §5.5); after it they live in "Waarom?".
  final bool firstWeek;

  /// Review 6, §3.3 (R6-D2): after the night hint changed the settings
  /// (and kept them): plan again.
  final VoidCallback? onSettingsChanged;

  /// A run was marked done or taken back: a message still to come today
  /// must know, as after a tap on the sunny card.
  final VoidCallback? onRunsChanged;

  /// SLOT-LOGICA-2 (group W, open): without panels, "Deel met huisgenoot"
  /// in the day's head, as with panels; null: none (nothing to hand over,
  /// after the trial, with panels).
  final VoidCallback? onShare;

  /// No appliances chosen: "Apparaten kiezen" opens Settings; null: no
  /// button.
  final VoidCallback? onChooseAppliances;
  const TariffDayCard(
      {super.key,
      required this.settings,
      required this.day,
      required this.isToday,
      this.sunPlan,
      this.inPlan = false,
      this.leastDear = false,
      this.sunny = false,
      this.dynamicHours = const [],
      this.nextDynamicHours = const [],
      this.started = const {},
      this.shiftLog,
      required this.onOpenPrices,
      this.onRetryPrices,
      this.timerQuestion,
      this.sky,
      this.skipped = const {},
      this.byMate = const {},
      this.onSkip,
      this.firstWeek = true,
      this.onSettingsChanged,
      this.onRunsChanged,
      this.onShare,
      this.onChooseAppliances});

  @override
  State<TariffDayCard> createState() => _TariffDayState();
}

class _TariffDayState extends State<TariffDayCard> {
  ShiftLog? _log;
  bool _inviteShown = false;

  // Review 6, §3.2 (R6-D2): the hints share one place a day
  // (hints.dart, [pickHintOfDay]): the closed hints, the hint that has
  // today's place, and its day.
  String? _hintKept;
  String? _hintDay;
  bool _hintsRead = false;

  // Review 6, §3.5 (R6-D2): the morning message waits until the timer
  // can be set, and Android holds it.
  bool _messageLater = false;

  @override
  void initState() {
    super.initState();
    _read();
    // The tip card and the notification buttons write the log too.
    ShiftLog.changes.addListener(_reloadLog);
    noticeShowing.addListener(_noticeChanged);
    if (widget.isToday) _todayCards++;
  }

  @override
  void didUpdateWidget(TariffDayCard old) {
    super.didUpdateWidget(old);
    if (old.isToday == widget.isToday) return;
    if (widget.isToday) {
      _todayCards++;
    } else {
      _leftToday();
    }
  }

  @override
  void dispose() {
    ShiftLog.changes.removeListener(_reloadLog);
    noticeShowing.removeListener(_noticeChanged);
    if (widget.isToday) _leftToday();
    super.dispose();
  }

  /// Today's price cards on screen. Group R, finding 177-1: the card
  /// sets [nightRunToday] and nothing cleared it when the card went
  /// away (panels switched on, one price), so "Liever niet 's nachts?"
  /// stayed until the app restarted.
  static int _todayCards = 0;

  void _leftToday() {
    _todayCards--;
    // After the frame: a notifier must not fire while the tree changes,
    // and a card that replaces this one counts first.
    scheduleMicrotask(() {
      if (_todayCards <= 0 && nightRunToday.value) {
        nightRunToday.value = false;
      }
    });
  }

  void _noticeChanged() {
    if (mounted) setState(() {});
  }

  /// [id] has today's place from now on.
  Future<void> _keepHint(String day, String id) async {
    await keepHintOfDay(day, id);
    if (id == HintId.prices) {
      try {
        await SharedPreferencesAsync().setString(_priceInviteDayKey, day);
      } catch (e) {
        await logError('keep.hint', e, typeOnly: true);
      }
    }
  }

  Future<void> _reloadLog() async {
    final log = await ShiftLog.load();
    if (mounted) setState(() => _log = log);
  }

  Future<void> _read() async {
    final log = await ShiftLog.load();
    var invite = false;
    try {
      final prefs = SharedPreferencesAsync();
      if (!(await prefs.getBool(_priceInviteClosedKey) ?? false)) {
        final today = isoDay(placeNow());
        final shown = await prefs.getString(_priceInviteDayKey);
        // Its day is kept when it gets today's place ([_keepHint]).
        invite = shown == null || shown == today;
      }
    } catch (_) {
      // Unreadable: no invitation today.
    }
    final day = isoDay(placeNow());
    final kept = await hintOfDay(day);
    var later = false;
    if (widget.isToday && widget.sunPlan == null) {
      try {
        later = await Notifications.morningLaterToday(placeNow());
      } catch (_) {
        // No plugin answer: no line about a later message.
      }
    }
    if (mounted) {
      setState(() {
        _log = log;
        _inviteShown = invite;
        _hintKept = kept;
        _hintDay = day;
        _hintsRead = true;
        _messageLater = later;
      });
    }
  }

  Settings get s => widget.settings;
  String get _dayKey => isoDay(widget.day);

  /// Prices would turn the kWh into money (not for Denmark's grid tariff
  /// or hourly prices: no own prices there).
  bool get _wantsPrices {
    final t = s.tariffSchedule;
    return t != null && !t.isDkGrid && normalPrice(t, widget.day) == null;
  }

  Future<void> _closeInvite() async {
    setState(() => _inviteShown = false);
    try {
      await SharedPreferencesAsync().setBool(_priceInviteClosedKey, true);
    } catch (e) {
      await logError('keep.seen', e, typeOnly: true);
    }
  }

  Future<void> _logRun(Appliance a, DateTime startUtc, double? money) async {
    // GROUP-O (angle 145): felt as on the sunny card.
    runTapFeel();
    final w = placeTime(startUtc);
    // Into the log, no "Nu goedkoop" for it any more, off the widget at
    // once, as on the sunny card (data/run_log.dart).
    final LogResult done;
    try {
      done = await logRun(widget.day, a.id, RunSource.card,
          shift: ShiftEntry(_dayKey, a.id, s.planContext().runKwh(a.id),
              money: money,
              currency: money == null ? null : s.currency,
              startMin: w.hour * 60 + w.minute,
              startUtc: startUtc,
              minutes: a.programDuration.inMinutes));
    } catch (e) {
      _notSaved(e);
      return;
    }
    widget.onRunsChanged?.call();
    if (mounted) setState(() => _log = done.shiftLog);
  }

  /// SLOT-LOGICA-2: [day]: the day the run was marked on, for a run of
  /// last night shown on today's card ([ShiftLog.runsFor]).
  Future<void> _unlogRun(String id, {DateTime? day}) async {
    runTapFeel();
    final LogResult undone;
    try {
      undone =
          await unlogRun(day ?? widget.day, id, RunSource.card, shift: true);
    } catch (e) {
      _notSaved(e);
      return;
    }
    widget.onRunsChanged?.call();
    if (mounted) setState(() => _log = undone.shiftLog);
  }

  /// Not kept (a full phone): the row stays as it was and the user hears
  /// it, as on the sunny card.
  void _notSaved(Object e) {
    unawaited(logError('today.run', e, typeOnly: true));
    if (!mounted) return;
    announce(context, S.nietBewaard, alsoShown: true);
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(
            duration: barTime(S.nietBewaard),
            content: Text(S.nietBewaard)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final note = theme.textTheme.bodyMedium
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final small = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final schedule = s.tariffSchedule;
    final hourly = widget.dynamicHours.isNotEmpty;
    final nowUtc = utcNow();
    final withPanels = widget.sunPlan != null;
    final children = <Widget>[];
    // Where the card's title stands (review 6, §3.5 may replace it).
    var titleAt = -1;
    if (!withPanels) {
      if (widget.timerQuestion != null && widget.isToday) {
        children.add(widget.timerQuestion!);
        children.add(const SizedBox(height: 12));
      }
      titleAt = children.length;
      children.add(Padding(
        // Spacing standard (21 Nov 2026): 24 above the title (the block
        // above carries 12), 8 below.
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: SectionHeading(
            child: Text(S.planVoor(isToday: widget.isToday),
                style: theme.textTheme.titleMedium)),
      ));
    }
    // Prices that are a forecast of more than a day ago: said, so an old
    // forecast does not read as today's prices.
    final oldSince =
        hourly ? hourlyPricesOldSince(s, isoDay(widget.day)) : null;
    final oldPrices = oldSince == null
        ? null
        : S.prijsVerwachtingOud(sinceLabel(placeFields(oldSince)));
    if (!withPanels && oldPrices != null) {
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(oldPrices,
            key: const ValueKey('uurprijzen_oud'), style: note),
      ));
    }
    final appliances = s.toAppliances();
    final byId = {for (final a in appliances) a.id: a};
    // Started today: in the sun (from Today) and here in the cheap hours,
    // at the start the plan gave then. They keep that time, are not
    // planned again, and a dryer waits for a washing machine started here.
    final log = _log ?? widget.shiftLog;
    // SLOT-LOGICA-2: with the runs marked yesterday for today's daytime
    // ([ShiftLog.startedFor]).
    final cheapStarted = widget.isToday && log != null
        ? log.startedFor(widget.day, byId.keys)
        : const <String, DateTime?>{};
    // SLOT-LOGICA-3: a run of last evening or night (it runs now, or did)
    // gets no new start before 07:00, and is planned as usual from then
    // on: tonight's run stays on the plan ([ShiftLog.lastNightFor]).
    final lastNight = widget.isToday && log != null
        ? log.lastNightFor(widget.day, byId.keys)
        : const <String, DateTime>{};
    final started = widget.isToday
        ? {
            ...widget.started,
            // A run left alone has no start; one marked here has.
            for (final e in cheapStarted.entries)
              e.key: widget.started[e.key] ?? e.value,
          }
        : const <String, DateTime?>{};
    // 10 December 2026 ([Settings.sunCostsFeedIn]): a net feed-in above
    // the price: the cheapest moments outside the sun, as pricePlan.
    final sunCost = s.sunCostsFeedIn ? sunUpAt(s.lat, s.lon) : null;
    // When to run, from the contract's hours or the hourly prices.
    // r5-b (review 5, §2.10): also without the quiet hours, to say why an
    // appliance does not fit.
    ({
      List<CheapRun> runs,
      Span? expensive,
      bool? flatCheap,
      Span? restFlat,
      Span? nextCheap,
      Map<String, ReadyByPrice> readyBy
    }) planWith(QuietHours? quiet) {
    List<CheapRun> runs = const [];
    // A-15 ([readyByEnabled]): what the own end times do here.
    var readyBy = const <String, ReadyByPrice>{};
    Span? expensive;
    bool? flatCheap;
    // R8 #4: the rest of the day has one price (the span: tomorrow's
    // cheap stretch, or an empty one).
    Span? restFlat;
    Span? nextCheap;
    if (hourly) {
      final advice = priceAdvice(
        hours: widget.dynamicHours,
        nextHours: widget.nextDynamicHours,
        nextDaytime: s.planIntoNextDay(widget.day), // u1plan (C18)
        plan: widget.sunPlan ??
            const DayPlan(
                verdict: DayVerdict.weinigZon,
                windowStartUtc: null,
                windowEndUtc: null,
                maxSurplusKw: 0,
                runs: []),
        appliances: appliances,
        day: widget.day,
        nowUtc: nowUtc,
        isToday: widget.isToday,
        someoneHome: s.homeOn(widget.day),
        homecomingHour: s.homecomingOn(widget.day),
        oneAtATime: s.oneMachineAtATime,
        // fixer 36 (r91): as pricePlan, someone home tomorrow.
        nextDayHome: s.homeOn(DateTime(
            widget.day.year, widget.day.month, widget.day.day + 1)),
        started: started,
        lastNight: lastNight,
        quiet: quiet,
        // R3-C (review 6, §7.4a): "duur" only when it is felt.
        noticeable: kNoticeableSpread,
        // R12 #1: the timer's reach is no hard limit (as fixed hours).
        timers: false,
        // 10 December 2026: as pricePlan ([Settings.sunCostsFeedIn]).
        sunCost: sunCost,
      );
      runs = advice.cheapest;
      expensive = advice.expensive;
      readyBy = advice.readyBy;
      // u1price (C15, S2): the one flat-day rule ([priceDayFlat]), as
      // the widget, the messages and sharing: no times from price noise.
      if (advice.timeFree) flatCheap = false;
    } else if (schedule != null) {
      final from = widget.isToday
          ? nowUtc
          : placeDateUtc(widget.day.year, widget.day.month,
              widget.day.day, kAwakeFromHour);
      final t = planTariffDay(schedule, widget.day,
          nowUtc: from,
          appliances: appliances,
          someoneHome: s.homeOn(widget.day),
          homecomingHour: s.homecomingOn(widget.day),
          sunPlan: widget.sunPlan,
          started: started,
          lastNight: lastNight,
          // The cheap night may lie beyond the timer's reach now: the row
          // then says from when the timer can be set.
          timers: false,
          quiet: quiet,
          // u2price (D53): as pricePlan, tomorrow's daytime when it is
          // cheap all day.
          oneAtATime: s.oneMachineAtATime,
          nextDayOk: s.planIntoNextDay(widget.day),
          tomorrowHome: s.homeOn(DateTime(
              widget.day.year, widget.day.month, widget.day.day + 1)),
          sunCost: sunCost);
      runs = t.runs;
      expensive = t.expensive;
      readyBy = t.readyBy;
      nextCheap = t.nextCheap;
      if (t.flat) flatCheap = t.flatBand?.cheap ?? false;
      if (t.restFlat) {
        restFlat = t.nextCheap ?? (fromUtc: from, toUtc: from);
      }
    }
    return (
      runs: runs,
      expensive: expensive,
      flatCheap: flatCheap,
      restFlat: restFlat,
      nextCheap: nextCheap,
      readyBy: readyBy
    );
    }

    final planned = planWith(s.noRunHours);
    // SLOT-LOGICA-3: until 07:00 a run of last night has its own row here
    // ("Aangezet om 23:00", with the way back, [ShiftLog.runsFor]); the
    // appliance's next run (tonight's) comes on the card when that row
    // goes, at 07:00. One row per appliance, as always.
    final nightShown = <String, DateTime?>{
      if (widget.isToday && log != null)
        for (final e in log.runsFor(widget.day, nowUtc))
          if (lastNight.containsKey(e.id) &&
              byId.containsKey(e.id) &&
              !started.containsKey(e.id))
            e.id: e.startAt,
    };
    final marked = {...cheapStarted, ...nightShown};
    final runs = nightShown.isEmpty
        ? planned.runs
        : [
            for (final r in planned.runs)
              if (r.applianceIds.any((id) => !nightShown.containsKey(id)))
                CheapRun([
                  for (final id in r.applianceIds)
                    if (!nightShown.containsKey(id)) id
                ], r.startUtc, r.endUtc,
                    overnight: r.overnight,
                    nextDay: r.nextDay,
                    room: r.room,
                    stepWorth: r.stepWorth),
          ];
    final expensive = planned.expensive;
    final flatCheap = planned.flatCheap;
    final restFlat = planned.restFlat;
    final timeMatters = (hourly && flatCheap == null) ||
        (schedule != null && flatCheap == null && restFlat == null);
    if (!withPanels && hourly && !timeMatters) {
      // u1price (C15): hourly prices that hardly differ: the time does
      // not matter today (the widget: "Het tijdstip maakt niet uit").
      children.add(Text(S.prijsVlak(isToday: widget.isToday),
          key: const ValueKey('prijs_vlak'),
          style: theme.textTheme.bodyLarge));
    } else if (!withPanels && !timeMatters && cheapHoursMissing(s.contract, s.tariffPlace)) {
      // "Goedkoper op vaste uren" without the hours: not "one price", but
      // the way to the hours (no dead end).
      children.add(Text(cheapHoursMissingText(s.contract, s.tariffPlace),
          key: const ValueKey('uren_ontbreken'),
          style: theme.textTheme.bodyLarge));
      children.add(Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
            style: startEdgeLink(),
            key: const ValueKey('uren_kiezen'),
            icon: const AppIcon(Icons.schedule),
            label: Text(S.urenKiezen),
            onPressed: widget.onOpenPrices),
      ));
    } else if (!withPanels && !timeMatters && s.dynamicContract) {
      // Hourly prices, but none for this day yet (tomorrow's come in the
      // afternoon; offline): never "the time does not matter".
      // Group T (angle 191): today's prices come out the day before; when
      // they are missing it is an outage or no internet, so not the line
      // about when tomorrow's usually come.
      children.add(Text(
          missingHourlyPricesNote(s, widget.day, isToday: widget.isToday),
          key: const ValueKey('uurprijzen_nog_niet'),
          style: theme.textTheme.bodyLarge));
      // Review 8.16.1: today's missing prices are an outage or no
      // internet: a way to try again.
      final retry = widget.onRetryPrices;
      if (widget.isToday && retry != null) {
        children.add(Align(
          alignment: AlignmentDirectional.centerStart,
          child: RetryButton(
              style: startEdgeLink(),
              buttonKey: const ValueKey('uurprijzen_opnieuw'),
              onPressed: retry,
              label: S.opnieuw),
        ));
      }
    } else if (!withPanels &&
        !timeMatters &&
        s.contract?.kind == ContractKind.dynamic) {
      // "Elk uur een andere prijs" where the app has no hourly prices: what
      // the setup said (one price until then).
      children.add(Text(
          energinetPricesStopped(s) ? S.contractUurGestopt : S.contractUurGeen,
          key: const ValueKey('een_prijs'),
          style: theme.textTheme.bodyLarge));
      // R6-C (review 6, §7.1): where to look, and a way on: own cheap
      // hours ("Mijn eigen uren" in the contract question).
      children.add(Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(S.uurGeenLeverancier,
              style: theme.textTheme.bodyMedium)));
      if (widget.isToday) {
        children.add(Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
              key: const ValueKey('uur_kies_zelf'),
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              icon: const AppIcon(Icons.schedule),
              label: Text(S.uurKiesZelf),
              onPressed: widget.onOpenPrices),
        ));
      }
    } else if (!withPanels && restFlat != null && widget.isToday) {
      // R8 #4: after the cheap hours every hour costs the same: no hour
      // picked as "the least dear", but tomorrow's cheap stretch.
      children.add(Text(S.prijsRestVlak,
          key: const ValueKey('prijs_rest_vlak'),
          style: theme.textTheme.bodyLarge));
      if (restFlat.toUtc.isAfter(restFlat.fromUtc)) {
        children.add(Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
                keepRanges(S.prijsMorgenGoedkoop(
                    windowText(restFlat.fromUtc, restFlat.toUtc))),
                key: const ValueKey('prijs_morgen_goedkoop'),
                style: theme.textTheme.bodyMedium)));
      }
    } else if (!withPanels && !timeMatters) {
      // One price all day (or a whole cheap day): no time advice.
      // u2price (owner wording): the user's own low rate, today or on
      // the Morgen tab.
      // Core batch (P001-0): "Weet ik niet" is not "one price": say that
      // the app does not know yet, not a fact it does not have.
      final unknown = flatCheap != true &&
          (s.contract?.kind ?? ContractKind.unknown) == ContractKind.unknown;
      children.add(Text(
          flatCheap == true
              ? (widget.isToday
                  ? S.heleDagGoedkoop
                  : S.heleDagGoedkoopMorgen)
              : unknown
                  ? S.contractOnbekend
                  : S.eenPrijs,
          key: ValueKey(unknown ? 'contract_onbekend' : 'een_prijs'),
          style: theme.textTheme.bodyLarge));
      // A picked grid company whose fee is the same all day now: from
      // which day it differs, so the choice does not seem to do nothing.
      if (s.gridFee case final fee? when widget.isToday && flatCheap != true) {
        if (gridFeeVariesFrom(fee, widget.day) case final from?) {
          children.add(Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(S.netUrenVanafDag(S.datumKort(from)),
                  key: const ValueKey('net_uren_vanaf'),
                  style: theme.textTheme.bodyMedium)));
        }
      }
      // Review 7, fix 16 (kernflow §3, block 2): what to do when that
      // changes, with the way to it.
      if (schedule == null && flatCheap != true && widget.isToday) {
        children.add(Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
              key: const ValueKey('een_prijs_aanpassen'),
              style: TextButton.styleFrom(
                  padding: EdgeInsets.zero, minimumSize: const Size(48, 48)),
              onPressed: widget.onOpenPrices,
              // Not told yet how the power is paid: the question itself,
              // not "another contract?".
              child: Text(unknown ? S.contractVraag : S.eenPrijsAnders,
                  textAlign: TextAlign.start)),
        ));
      }
      // Kernflow A3: "Fijn voor het net" and "Past je contract bij je?"
      // live in Settings → Stroom en prijs.
      // One price all day (not a whole cheap day of a tariff with hours):
      // the weather, so the day is not bare (owner, November 2026).
      // Kernflow §7.1: off for 1.0 ([kSkyCardNoPanels]).
      if (schedule == null && widget.sky != null && skyCardNoPanelsEnabled) {
        children.add(widget.sky!);
      }
      // BACKLOG-UI (kNewLook, on at launch): one price all day is not a
      // bare page: the brand's horizon above the title, and the ways on
      // the app already has (one_price_ways.dart).
      if (newLookEnabled &&
          schedule == null &&
          flatCheap != true &&
          widget.isToday &&
          titleAt >= 0) {
        children[titleAt] = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [const OnePriceHorizon(), children[titleAt]],
        );
        children.add(OnePriceWays(settings: s));
      }
    }
    var kwhCheap = 0.0;
    double? money = 0;
    var anyNight = false;
    var realNight = false;
    // Review 6, §3.2 (R6-D2): the one hint of the day ([pickHintOfDay]):
    // the prices, the night or the balcony; never two at once, and none
    // while the one notice below the plan speaks.
    final hintDay = isoDay(placeNow());
    String? hintOf(List<String> open) {
      if (!widget.isToday || !_hintsRead) return null;
      final kept = _hintDay == hintDay ? _hintKept : null;
      final pick = pickHintOfDay(open, kept, notice: noticeShowing.value);
      if (pick != null && kept == null) {
        _hintKept = pick;
        _hintDay = hintDay;
        unawaited(_keepHint(hintDay, pick));
      }
      return pick;
    }

    String? hint;
    // "Zo rekenen we" under the figure: each run's sum (design §0b).
    final sums = <WhyLine>[];
    final washerHere = runs.any((r) => r.applianceIds.contains(Appliance.washer.id)) ||
        (widget.sunPlan?.runs.any((r) => r.appliance.id == Appliance.washer.id) ??
            false) ||
        started.containsKey(Appliance.washer.id) ||
        nightShown.containsKey(Appliance.washer.id);
    if (timeMatters) {
      // The plan's runs, and the runs already marked here (at the start
      // they were given), in order of their start.
      // R3-D (review 6, §3.4): built once their order is known (the last
      // row ends the line; the first to act on is the loud one).
      final items = <(
        DateTime?,
        Appliance?,
        Widget Function({bool isLast, bool loud, bool quietAct})
      )>[];
      final timeline = !withPanels;
      bool cheapAt(DateTime t) => hourly
          ? widget.dynamicHours.followedBy(widget.nextDynamicHours).any((h) =>
              !t.isBefore(h.startUtc) &&
              t.isBefore(h.endUtc) &&
              h.rank == PriceRank.cheap)
          : schedule!.bandAt(placeTime(t)).cheap;
      void night(DateTime t, {bool overnight = false}) {
        final h = placeTime(t).hour;
        if (overnight || h >= kAwakeUntilHour || h < kAwakeFromHour) {
          anyNight = true;
        }
        // Review 7, fix 10: "Liever niet 's nachts?" only for a run in
        // the real night (23:00–06:00, or over midnight); a wash at 06:50
        // is the advice itself.
        if (overnight || h >= 23 || h < 6) realNight = true;
      }

      // r5-b (review 5, §5.5): after the first week the safety sentence
      // lives in each night run's "Waarom?" instead of under the plan.
      bool nightAt(DateTime t, {bool overnight = false}) {
        final h = placeTime(t).hour;
        return overnight || h >= kAwakeUntilHour || h < kAwakeFromHour;
      }
      final away = !s.homeOn(widget.day);
      Why withSafety(Why w, bool atNight) => widget.firstWeek ||
              !(atNight || away)
          ? w
          : Why(
              title: w.title,
              lines: [...w.lines, WhyLine(S.brandveilig)],
              uncertain: w.uncertain,
              sources: w.sources);
      void skip(String id, SkipKind? k) => widget.onSkip?.call(id, k);
      final canSkip = widget.isToday && widget.onSkip != null;

      // A dryer whose laundry is still being washed (or not washed yet):
      // its row says the clock time, as on the sunny card.
      final dryerWaits =
          priceDryerWaits(runs, byId, started, widget.sunPlan, nowUtc);
      final ctx = s.planContext();
      for (final r in runs) {
        night(r.startUtc, overnight: r.overnight);
        final atNight = nightAt(r.startUtc, overnight: r.overnight);
        for (final id in r.applianceIds) {
          final own = byId[id];
          if (own == null) continue;
          final a = dryerWaits && id == Appliance.dryer.id
              ? own.copyWith(timerKind: TimerKind.none)
              : own;
          final kwh = ctx.runKwh(id);
          final saved = hourly || schedule == null
              ? null
              : s.runSavingOf(id, r.startUtc);
          // Hourly prices: cents per run only with the own formula
          // (r4-m3, review 4, #44); else cheap and dear only.
          final f = hourly ? s.allInHere : null;
          final cost = f == null
              ? null
              : allInRunCost(id, r.startUtc, a.programDuration, kwh,
                  widget.dynamicHours.followedBy(widget.nextDynamicHours), f);
          final costText = cost == null || s.currency == null
              ? null
              : moneyText(s.currency!, cost);
          if (cheapAt(r.startUtc)) kwhCheap += kwh;
          money = saved == null || money == null ? null : money + saved;
          final cur = s.currency;
          if (saved != null && cur != null && schedule != null) {
            final f = priceRunFacts(schedule, id, r.startUtc, kwh,
                length: a.programDuration, habit: s.habit);
            if (f != null) {
              sums.add(WhyLine(S.applianceName(id)));
              sums.add(priceSumLine(f, cur));
            }
          }
          items.add((
            r.startUtc,
            a,
            ({bool isLast = true, bool loud = false, bool quietAct = false}) =>
                _CheapRunRow(
              settings: s,
              timeline: timeline,
              isLast: isLast,
              loud: loud,
              quietAct: quietAct,
              appliance: a,
              startUtc: r.startUtc,
              room: r.room[id],
              stepWorth: r.stepWorth[id],
              isToday: widget.isToday,
              day: widget.day,
              logged: false,
              // P053-0: the money of the logged start (none in a dear
              // hour when it was switched on early).
              onLog: (at) => _logRun(
                  a, at, saved == null ? null : s.runSavingOf(id, at)),
              onUnlog: () => _unlogRun(id),
              onSkip: canSkip ? (k) => skip(id, k) : null,
              cost: costText == null ? null : S.approx(costText),
              why: () => withSafety(
                  priceRunWhy(
                      settings: s,
                      appliance: a,
                      startUtc: r.startUtc,
                      room: r.room[id],
                      stepWorth: r.stepWorth[id],
                      nowUtc: utcNow(),
                      isToday: widget.isToday,
                      schedule: hourly ? null : schedule,
                      hours: hourly
                          ? [
                              ...widget.dynamicHours,
                              ...widget.nextDynamicHours
                            ]
                          : const [],
                      washerPlanned: washerHere),
                  atNight),
            )
          ));
        }
      }
      for (final e in marked.entries) {
        final a = byId[e.key];
        // Marked in the sun (Today's other card) as well: shown there.
        // Not when it is only left alone too (a housemate's "Al gedaan").
        if (a == null ||
            widget.started.containsKey(e.key) &&
                !widget.skipped.containsKey(e.key)) {
          continue;
        }
        final at = e.value;
        final entry = log!
            .runsFor(widget.day, nowUtc)
            .firstWhere((x) => x.id == e.key);
        // SLOT-LOGICA-2: a run of last night was counted on its own day:
        // not in today's kWh and money again.
        final mate = log.mateOf(entry.day, entry.id) != null;
        // Nor a housemate's: it counts on that phone.
        final own = entry.day == _dayKey && !mate;
        if (at != null && own) {
          night(at);
          if (cheapAt(at)) kwhCheap += entry.kwh;
        }
        if (own) {
          money = entry.money == null || money == null
              ? null
              : money + entry.money!;
        }
        final cur = s.currency;
        if (own && entry.money != null && cur != null && entry.currency == cur) {
          sums.add(WhyLine(S.veld(
              S.applianceName(a.id), amountText(cur, entry.money!))));
        }
        items.add((
          at,
          null,
          ({bool isLast = true, bool loud = false, bool quietAct = false}) =>
              _CheapRunRow(
            settings: s,
            timeline: timeline,
            isLast: isLast,
            appliance: a,
            startUtc: at,
            isToday: true,
            logged: true,
            mate: mate ? widget.byMate[a.id] ?? '' : null,
            onUnlog: mate
                ? null
                : () => _unlogRun(a.id,
                    day: own ? null : DateTime.tryParse(entry.day)),
          )
        ));
      }
      // No panels here, but a housemate's phone plans on the sun: its run
      // has no other card to show it.
      if (widget.isToday && !withPanels) {
        for (final e in widget.started.entries) {
          final a = byId[e.key];
          if (a == null ||
              marked.containsKey(e.key) ||
              widget.skipped.containsKey(e.key)) {
            continue;
          }
          items.add((
            e.value,
            null,
            ({bool isLast = true, bool loud = false, bool quietAct = false}) =>
                _CheapRunRow(
              settings: s,
              timeline: timeline,
              isLast: isLast,
              appliance: a,
              startUtc: e.value,
              isToday: true,
              logged: true,
              mate: widget.byMate[a.id],
            )
          ));
        }
      }
      // The runs that belong on this card but were left alone today
      // (r5-b, review 5, §3.3): quiet, with the way back, after the rest.
      final sunGrey = widget.sunPlan == null ||
          widget.sunPlan!.verdict == DayVerdict.weinigZon ||
          widget.sunPlan!.windowStartUtc == null;
      final here = sunGrey
          ? byId.keys.toSet()
          : widget.sunPlan!.noRoomForPrice.toSet();
      final last = DateTime.utc(9999);
      if (widget.isToday) {
        for (final e in widget.skipped.entries) {
          final a = byId[e.key];
          if (a == null || !here.contains(e.key)) continue;
          if (marked.containsKey(e.key)) continue;
          items.add((
            last,
            null,
            ({bool isLast = true, bool loud = false, bool quietAct = false}) =>
                _CheapRunRow(
              settings: s,
              timeline: timeline,
              isLast: isLast,
              appliance: a,
              startUtc: null,
              isToday: true,
              logged: false,
              skip: e.value,
              onSkip: canSkip ? (k) => skip(e.key, k) : null,
            )
          ));
        }
      }
      items.sort((x, y) => (x.$1 ?? DateTime(0)).compareTo(y.$1 ?? DateTime(0)));
      // The first run to act on now (today, its timer within reach): the
      // day's card says its act, its row is the loud one.
      ({Appliance appliance, String line, String after})? heroAct;
      var heroAt = -1;
      if (timeline && widget.isToday) {
        for (var n = 0; n < items.length && heroAt < 0; n++) {
          final a = items[n].$2;
          final at = items[n].$1;
          if (a == null || at == null) continue;
          final run =
              runs.where((r) => r.applianceIds.contains(a.id)).firstOrNull;
          final l = _CheapRunRow.lineOf(s, a, at,
              isToday: true,
              nowUtc: nowUtc,
              room: run?.room[a.id],
              stepWorth: run?.stepWorth[a.id]);
          if (l.later || dryerWaits && a.id == Appliance.dryer.id) continue;
          heroAt = n;
          // Review 7, fix 9: the head's clock time after it, as with
          // panels ("Klaar rond 13:50." / "Hij start zelf rond 10:50.").
          final kind = a.timerKind;
          final after = !l.timer && kind != TimerKind.none
              ? ''
              : kind == TimerKind.startIn
                  ? S.startZelfRond(clockAt(l.shownUtc))
                  : kind == TimerKind.endTime
                      ? ''
                      : S.klaarRondZin(clockAt(
                          round5(l.shownUtc.add(a.programDuration))));
          heroAct = (appliance: a, line: l.line, after: after);
        }
      }
      final rows = [
        for (var n = 0; n < items.length; n++)
          items[n].$3(
              isLast: n == items.length - 1,
              loud: n == heroAt,
              quietAct: n == heroAt),
      ];
      // r5-b (review 5, §2.10): an appliance never drops out silently: one
      // line per appliance that has no moment, with the reason. Hourly
      // prices plan today only.
      final missing = <String>[];
      // No moment left outside the dear hours today: when tomorrow is
      // cheap, so the line is no dead end.
      var waitForNext = false;
      if (schedule != null || (hourly && widget.isToday)) {
        final inRuns = {for (final r in runs) ...r.applianceIds};
        final quiet = s.quietRange;
        // The hours without power on a schedule are in the way: named
        // before the quiet hours.
        final cuts = s.outageWindows;
        final cutOut = cuts == null
            ? const <String>{}
            : {for (final r in planWith(quiet).runs) ...r.applianceIds};
        final withoutQuiet = quiet == null
            ? const <String>{}
            : {
                for (final r in planWith(cuts == null
                        ? null
                        : QuietHours.outages(cuts))
                    .runs)
                  ...r.applianceIds
              };
        // With a second block (a midday rest) the line names the block
        // that is in the way: the second one for what fits beside the
        // first alone.
        final besideFirst = quiet?.also == null
            ? const <String>{}
            : {
                for (final r in planWith(QuietHours(
                        quiet!.fromHour, quiet.toHour,
                        fromMinute: quiet.fromMinute,
                        toMinute: quiet.toMinute,
                        outages: cuts))
                    .runs)
                  ...r.applianceIds
              };
        // Several appliances with one reason: one line with their names,
        // not the same sentence under itself.
        final byReason = <String,
            ({List<String> names, String Function(List<String>) line})>{};
        void add(String reason, String name,
            String Function(List<String> names) line) {
          final at = byReason[reason];
          if (at == null) {
            byReason[reason] = (names: [name], line: line);
          } else {
            at.names.add(name);
          }
        }
        final homeFrom = s.homeOn(widget.day)
            ? kAwakeFromHour
            : s.homecomingOn(widget.day);
        for (final a in appliances) {
          if (!here.contains(a.id) ||
              inRuns.contains(a.id) ||
              started.containsKey(a.id) ||
              nightShown.containsKey(a.id) ||
              widget.skipped.containsKey(a.id)) {
            continue;
          }
          final name = S.applianceName(a.id);
          final byHand = a.timerKind == TimerKind.none || a.needsSomeoneHome;
          // update 4 (a50 #7): "morgen" on the Morgen tab.
          final isToday = widget.isToday;
          // A-15: it would have a moment without its own end time.
          final by = s.readyBy[a.id];
          if (planned.readyBy[a.id] == ReadyByPrice.noRoom && by != null) {
            add('by ${a.id}', name,
                (_) => S.klaarVoorPrijsPastNiet(name, _readyByClock(by)));
            continue;
          }
          if (!withoutQuiet.contains(a.id) &&
              !cutOut.contains(a.id) &&
              !byHand) {
            waitForNext = true;
          }
          if (cutOut.contains(a.id)) {
            final hours = outageDayText(s.outageWindows, widget.day);
            add(
                'cut',
                name,
                (names) => S.uitvalPastNiet(S.joinNames(names), hours,
                    isToday: isToday));
          } else if (withoutQuiet.contains(a.id)) {
            final q = besideFirst.contains(a.id) ? quiet!.also! : quiet!;
            final from = hhmm(DateTime(2000, 1, 1, q.fromHour, q.fromMinute));
            final to = hhmm(DateTime(2000, 1, 1, q.toHour, q.toMinute));
            add(
                'quiet $from',
                name,
                (names) => names.length == 1
                    ? S.prijsNietStil(name, from, to, isToday: isToday)
                    : S.aiStilSamen(S.joinNames(names), from, to,
                        isToday: isToday));
          } else if (byHand && homeFrom == null) {
            add('away ${a.id}', name,
                (_) => S.prijsNietNiemand(name, isToday: isToday));
          } else if (byHand) {
            add(
                'awake ${a.id}',
                name,
                (_) => S.prijsNietWakker(
                    name,
                    hhmm(DateTime(2000, 1, 1, max(homeFrom!, kAwakeFromHour))),
                    hhmm(DateTime(2000, 1, 1, kAwakeUntilHour)),
                    isToday: isToday));
          } else {
            add(
                'dear',
                name,
                (names) =>
                    S.prijsNietDuur(S.joinNames(names), isToday: isToday));
          }
        }
        missing.addAll([for (final r in byReason.values) r.line(r.names)]);
      }
      final nextCheap = planned.nextCheap;
      if (waitForNext && widget.isToday && nextCheap != null) {
        missing.add(S.prijsMorgenGoedkoop(
            windowText(nextCheap.fromUtc, nextCheap.toUtc)));
      }
      // A-15 ([readyByEnabled]): an own end time that moves a run to a
      // dearer moment says so, as in the sun ([S.klaarVoorKost]).
      for (final e in planned.readyBy.entries) {
        final by = s.readyBy[e.key];
        if (e.value != ReadyByPrice.dearer ||
            by == null ||
            !here.contains(e.key) ||
            !runs.any((r) => r.applianceIds.contains(e.key))) {
          continue;
        }
        missing.add(S.klaarVoorPrijsDuurder(
            S.applianceName(e.key), _readyByClock(by)));
      }
      // The power goes off before a start: the timer may lose its setting.
      if (widget.isToday && !timerUnknown(s)) {
        missing.addAll(timerCutLines([
          for (final r in runs)
            for (final id in r.applianceIds)
              if (byId[id] case final a?)
                runView(LateRun(r.runOf(a), over: false), nowUtc),
        ], nowUtc, s.outageWindows, except: {
          ...started.keys,
          ...widget.skipped.keys,
          ...s.timerUnknownIds,
        }));
      }
      if (missing.isNotEmpty) {
        rows.add(Padding(
          // Alignment round (30 Nov 2026): under the runs' words, not
          // under their dots ([kPlanTextStart]); alone in the card, at
          // its edge.
          padding: EdgeInsetsDirectional.only(
              start: rows.isEmpty ? 0 : kPlanTextStart, bottom: 8),
          child: Text(missing.join('\n'),
              key: const ValueKey('prijs_past_niet'), style: note),
        ));
      }
      if (withPanels && rows.isEmpty) return const SizedBox.shrink();
      // Review 6, §3.5 (R6-D2): every run still beyond the timer's reach
      // (a cheap night, seen in the morning): the card opened with "Nog
      // te ver weg voor je timer". A head as on sunny days: when it is
      // cheap and from when the timer can be set; and that the message
      // waits until then, when it does.
      // The cheap stretch around the first run, in quarters of an hour.
      Span? cheapAround(DateTime at) {
        const step = Duration(minutes: 15);
        var from = DateTime.fromMillisecondsSinceEpoch(
            at.millisecondsSinceEpoch -
                at.millisecondsSinceEpoch % step.inMilliseconds,
            isUtc: true);
        if (!cheapAt(from)) return null;
        // A day cheap at two prices: the stretch of the run's own price,
        // as the message and the widget ([pricePlan]).
        final band = hourly ? null : schedule!.bandAt(placeFields(from));
        // The power is cut on a schedule: the stretch ends there.
        final cuts = s.outageWindows;
        bool same(DateTime t) =>
            cheapAt(t) &&
            !(cuts?.touches(t, t.add(step)) ?? false) &&
            (band == null || schedule!.bandAt(placeFields(t)) == band);
        var to = from;
        for (var n = 0; n < 96 && same(from.subtract(step)); n++) {
          from = from.subtract(step);
        }
        var n = 0;
        for (; n < 96 && same(to); n++) {
          to = to.add(step);
        }
        // R3-I: cheap for a whole day or more (the night before a cheap
        // weekend): "23:00–23:00" reads as nothing. Then up to the next
        // morning ([kOvernightUntilHour]), as the message and the widget
        // say it (core/price_plan.dart).
        if (n >= 96) {
          final w = placeTime(from);
          var morning = placeDateUtc(w.year, w.month, w.day, kOvernightUntilHour);
          if (!morning.isAfter(from)) {
            morning = placeDateUtc(w.year, w.month, w.day + 1, kOvernightUntilHour);
          }
          if (!morning.isAfter(at)) return null;
          to = morning;
        }
        return (fromUtc: from, toUtc: to);
      }

      final cheapSpan = withPanels || !widget.isToday || hourly || runs.isEmpty
          ? null
          : cheapAround(cheapMomentOf(runs, cheapAt));
      // R3-D (review 6, §3.4): the day's card of a home without panels,
      // in the form of the sunny one: when it is cheap, and what to do.
      String? heroTitle;
      String? heroSpoken;
      String? heroDo;
      String? heroNote;
      String? heroAfter;
      var laterHead = false;
      if (timeline && rows.isNotEmpty) {
        final span = cheapSpan ??
            (runs.isEmpty
                ? null
                : cheapAround(hourly
                    ? runs.first.startUtc
                    : cheapMomentOf(runs, cheapAt)));
        if (span != null) {
          final w = windowText(span.fromUtc, span.toUtc);
          final atNight = widget.isToday &&
              cheapSpanAtNight(runs.first, span);
          // SLOT-LOGICA: the cheapest moment is tomorrow in the daytime
          // (hourly prices, seen in the evening; [CheapRun.nextDay]): the
          // head says "Morgen goedkoop", as the widget does
          // (priceWidgetDay, `tomorrowFirst`). Before, "Vandaag goedkoop:
          // 11:00–15:00" stood at 20:30 above "Start morgen rond 11:00".
          heroTitle = atNight
              ? S.prijsVannachtTitel(w)
              : S.prijsGoedkoopTitel(w,
                  isToday: widget.isToday && !runs.first.nextDay);
          // Fixer 77 (r200): spoken as words, not two times and a dash.
          final said =
              S.tijdVanTot(clockAt(span.fromUtc), clockAt(span.toUtc));
          heroSpoken = atNight
              ? S.prijsVannachtTitel(said)
              : S.prijsGoedkoopTitel(said,
                  isToday: widget.isToday && !runs.first.nextDay);
        }
        if (heroAct case final act?) {
          heroDo = S
              .ochtendRegel(S.applianceName(act.appliance.id),
                  smallAfterColon(act.line), '')
              .trim();
          // Review 7, fix 9: the reason after the clock time, as with
          // panels. With a cheap stretch the title says it; without one
          // (hourly prices outside the cheap hours) the honest reason.
          heroAfter = [
            act.after,
            if (heroTitle == null) S.prijsRedenMinstDuur,
          ].where((t) => t.isNotEmpty).join(S.zinTussen);
        }
      }
      if (cheapSpan != null && titleAt >= 0) {
        DateTime? settable;
        // SLOT-LOGICA (group U, open): whose timer [settable] is about.
        String? settableId;
        var allLater = true;
        for (final r in runs) {
          for (final id in r.applianceIds) {
            final a = byId[id];
            if (a == null) continue;
            // Waits for the laundry: not a timer to set, nor to do now.
            if (id == Appliance.dryer.id &&
                priceDryerWaits(runs, byId, started, widget.sunPlan, nowUtc)) {
              continue;
            }
            // With the timer not known the rows say a clock time, no
            // timer setting: neither does the head.
            final i = a.timerKind == TimerKind.none || timerUnknown(s)
                ? null
                : timerInstruction(
                    r.runOf(a), nowUtc);
            if (i == null || !i.beyondTimerRange) {
              allLater = false;
            } else {
              // SLOT-LOGICA-2: the timer that can be set first, whatever
              // the order of the runs (two timers with another reach):
              // the time and the name are of the same appliance.
              final from = i.settableFromUtc;
              if (from != null &&
                  (settable == null || from.isBefore(settable))) {
                settable = from;
                settableId = id;
              }
            }
          }
        }
        if (allLater &&
            settable != null &&
            settable.isAfter(nowUtc) &&
            sameDate(placeTime(settable), placeTime(nowUtc))) {
          final from = clockAt(settable);
          laterHead = true;
          // SLOT-LOGICA (group U, open): the head names the appliance,
          // as the head of a run that can be set now does ("Vaatwasser:
          // zet de timer op 6 uur"). Before, "Zet de timer vanaf 13:30."
          // did not say whose timer; the washing machine's could be set
          // only hours later.
          final act = S.timerZetVanaf(from);
          heroDo = settableId == null
              ? act
              : S
                  .ochtendRegel(
                      S.applianceName(settableId),
                      smallAfterColon(act.endsWith('.') || act.endsWith('。')
                          ? act.substring(0, act.length - 1)
                          : act),
                      '')
                  .trim();
          if (_messageLater && s.morningNotification) {
            heroNote = S.nuNietsMelding(from);
          }
        }
      }
      if (titleAt >= 0 && (heroTitle != null || heroDo != null)) {
        children[titleAt] = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CheapDayHero(
                key: ValueKey(laterHead ? 'dal_kop' : 'dal_dagkaart'),
                title: heroTitle,
                spokenTitle: heroSpoken,
                act: heroDo,
                onShare: widget.onShare,
                also: heroAct == null || laterHead
                    ? null
                    : alsoGoodOnPriceLine(s, widget.day, heroAct.appliance,
                        runs, widget.dynamicHours, nowUtc),
                note: heroNote ??
                    (laterHead || (heroAfter?.isEmpty ?? true)
                        ? null
                        : heroAfter)),
            const SizedBox(height: 12),
            children[titleAt],
          ],
        );
      }
      if (rows.isEmpty && !withPanels) {
        final none = widget.settings.applianceIds.isEmpty &&
            widget.settings.customAppliances.isEmpty;
        if (none) {
          // No appliances chosen: not "no cheap moment" (the car may have
          // one), but one tap to the place to choose them.
          children.add(Text(S.geenApparaten,
              key: const ValueKey('dal_geen_apparaten'), style: note));
          if (widget.onChooseAppliances != null) {
            children.add(Container(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                    padding: const EdgeInsetsDirectional.only(end: 12),
                    minimumSize: const Size(48, 48)),
                icon: const AppIcon(Icons.tune),
                label: Text(S.apparatenKiezen),
                onPressed: widget.onChooseAppliances,
              ),
            ));
          }
        } else {
          children.add(Text(S.geenGoedkoopMoment, style: note));
        }
      }
      if (withPanels) {
        children.add(Text(
            widget.leastDear ? S.minstDuur : S.bandDal,
            key: ValueKey(widget.leastDear ? 'minst_duur_kopje' : 'dal_kopje'),
            style: theme.textTheme.titleSmall));
        children.add(const SizedBox(height: 8));
      }
      if (timeline && rows.isNotEmpty) {
        // R3-D (review 6, §3.4): the rows in the plan's own card.
        // Spacing standard (21 Nov 2026): the card carries its 12 below.
        children.add(PlanTimeline(
            key: const ValueKey('dal_plan_kaart'), rows: rows));
      } else {
        children.addAll(rows);
      }
      // Hourly prices without panels: the day's hours as small bars
      // (r4-m3, review 4, #51b).
      if (hourly && !withPanels) {
        // Spacing standard (21 Nov 2026): 12 above, unless the plan's card
        // right above carries it.
        if (!(timeline && rows.isNotEmpty)) {
          children.add(const SizedBox(height: 12));
        }
        children.add(PriceStrip(
            settings: s,
            hours: widget.dynamicHours,
            isToday: widget.isToday,
            onFormulaChanged: () {
              if (mounted) setState(() {});
            }));
      }
      // With runs to do, the dear hours and where the hours come from are
      // small print behind "Meer details" (one figure under the plan).
      final details = <String>[];
      // P021-3 (open findings, 30 Nov 2026): the capacity tariff holds
      // for every connection, not only with panels; without panels the
      // runs are staggered here too, so this card says why.
      if (!s.hasPanels && s.hasPeakCharge && rows.length > 1) {
        details.add(peakChargeNote(s));
      }
      if (expensive != null && rows.isNotEmpty) {
        details.add(S.prijsDuur(
            windowText(expensive.fromUtc, expensive.toUtc),
            isToday: widget.isToday));
      } else if (expensive != null) {
        children.add(Text(
            S.prijsDuur(windowText(expensive.fromUtc, expensive.toUtc),
                isToday: widget.isToday),
            style: note));
      }
      // One figure: money with known prices, else the kWh in cheap hours.
      // Below a trivial amount the kWh say more (r5-b, review 5, §5.2).
      final m = money != null && !trivialMoney(s.currency, money) && s.currency != null
          ? moneyText(s.currency!, money)
          : null;
      final figure = m != null
          ? (s.habit != null ? S.planScheeltGewoonte(m) : S.planScheelt(m))
          : kwhCheap > 0
              ? S.dalKwh(kwhText(kwhCheap))
              : null;
      if (figure != null) {
        children.add(Padding(
          // Spacing standard (21 Nov 2026): the card or the rows above
          // carry 12; no more air (it was 20 under the card).
          padding: EdgeInsets.zero,
          child: Row(children: [
            Flexible(
                child: Text(figure,
                    key: const ValueKey('tarief_figuur'), style: note)),
            // kWh, not money: what it means, after a tap; money: how
            // it is counted (design §0b).
            if (m == null)
              KwhInfoButton(washerRunKwh: s.washerRunKwh)
            else
              SumInfoButton(
                  key: const ValueKey('som_tarief'),
                  why: () => Why(
                        title: S.zoRekenenWe,
                        lines: [
                          ...sums,
                          WhyLine(figure, strong: true),
                          WhyLine(priceComparison(s)),
                          WhyLine(S.somNietGeteld),
                        ],
                        sources: [
                          if (schedule != null) ...tariffSources(schedule),
                        ],
                      )),
          ]),
        ));
      }
      // Review 7, fix 10 (R7C): "Liever niet 's nachts?" is a card of
      // the one box ([BoxCard.night]); this card only says whether today
      // has a run in the real night.
      hint = hintOf([
        if (m == null && _inviteShown && _wantsPrices && rows.isNotEmpty)
          HintId.prices,
      ]);
      if (hint == HintId.prices) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.prijsUitnodiging, style: theme.textTheme.bodyMedium),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    key: const ValueKey('prijzen_invullen'),
                    icon: const AppIcon(Icons.savings_outlined),
                    label: Text(S.prijzenInvullen),
                    onPressed: widget.onOpenPrices,
                  ),
                  TextButton(
                      onPressed: _closeInvite, child: Text(S.nietNu)),
                ],
              ),
            ],
          ),
        ));
      }
      // r5-b (review 5, §5.5): after the first week in the run's "Waarom?".
      if (widget.firstWeek && (anyNight || !s.homeOn(widget.day))) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(S.brandveilig, style: small),
        ));
      }
      // Where the hours come from.
      final source = hourly
          ? null
          : schedule?.preset?.source;
      if (source != null) details.add(S.bron(source));
      if (withPanels && oldPrices != null) {
        if (runs.isEmpty) {
          details.insert(0, oldPrices);
        } else {
          children.add(Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(oldPrices,
                key: const ValueKey('uurprijzen_oud'), style: small),
          ));
        }
      }
      // With panels the sun plan stays on top; the day's hourly prices
      // are behind "Meer details": the evening and the night (car,
      // boiler) still come from the grid at those prices.
      children.add(DetailsLink(
          lines: details,
          label: withPanels ? S.stroomEnPrijs : null,
          extras: [
        if (hourly && withPanels)
          PriceStrip(
              settings: s,
              hours: widget.dynamicHours,
              isToday: widget.isToday,
              onFormulaChanged: () {
                if (mounted) setState(() {});
              }),
      ]));
    }
    // Kernflow §7.1: the tip card is off for 1.0 ([kTipCard]); the tips
    // are under "Meer". Logic cycle 3, round 1: with the switch on it
    // comes through Today's one box (today.dart, [BoxCard.tip]), never
    // here beside another card.
    if (widget.isToday && nightRunToday.value != realNight) {
      // A notifier must not fire while the tree is built.
      WidgetsBinding.instance.addPostFrameCallback(
          (_) => nightRunToday.value = realNight);
    }
    // Spacing standard (21 Nov 2026): without panels this is the day's
    // block: 12 below it, unless "Meer details" at its end carries them.
    final last = children.isEmpty ? null : children.last;
    if (!withPanels &&
        !(last is DetailsLink &&
            (last.lines.isNotEmpty || last.extras.isNotEmpty))) {
      children.add(const SizedBox(height: 12));
    }
    final body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
    if (!withPanels) return body;
    if (widget.inPlan) {
      if (children.isEmpty) return const SizedBox.shrink();
      return Padding(
        key: const ValueKey('dal_in_plan'),
        // Spacing standard (21 Nov 2026): the block above carries 12; the
        // rows and the link here carry their own 12 below.
        padding: EdgeInsets.zero,
        child: body,
      );
    }
    return Padding(
      // Spacing standard (21 Nov 2026): 12 below, as every card.
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        key: const ValueKey('dal_kaart'),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: body,
        ),
      ),
    );
  }
}

/// One tip at a time, only for the appliances chosen (core/tips.dart).
/// "Doe ik" counts it once (kWh; money only with the own price);
/// "Niet voor mij": that tip never again.
class TipCard extends StatefulWidget {
  final Settings settings;
  final bool sunny;

  /// With panels on a warm sunny day (review 4, item 8; r4-a1): only the
  /// line instead of the dryer, in kWh (the dryer might have run on the
  /// own sun, so no money is claimed).
  final bool lineDryOnly;

  /// r5-b (review 5, §3.1): "Doe ik" on the line instead of the dryer:
  /// the dryer is "Vandaag niet" (the screen marks it).
  final VoidCallback? onLineDry;

  /// "Niet voor mij" was tapped, or taken back.
  final VoidCallback? onNeverChanged;
  const TipCard(
      {super.key,
      this.onNeverChanged,
      required this.settings,
      required this.sunny,
      this.lineDryOnly = false,
      this.onLineDry});

  /// Whether the card has a tip today (r5-g, card_budget.dart), as its
  /// state picks it; reads only.
  static Future<bool> due(Settings settings,
      {required bool sunny, bool lineDryOnly = false}) async {
    final st = await loadTipState();
    return tipFor(
            today: isoDay(placeNow()),
            appliances: settings.applianceIds,
            sunny: sunny,
            state: st,
            dryerKwh: settings.planContext().runKwh(Appliance.dryer.id),
            onlyLineDry: lineDryOnly,
            eco4060: hasEco4060(settings),
            heatPumpDryer: settings.hasHeatPumpDryer) !=
        null;
  }

  @override
  State<TipCard> createState() => _TipCardState();
}

/// Whether the washing machines where [s] is have "eco 40-60"
/// (core/tips.dart): in Europe.
bool hasEco4060(Settings s) =>
    s.country != Country.world || europeCodes.contains(s.placeCc);

const _tipsKey = 'tips_v1';

/// What the user did with the tips ([TipCard]); empty when unreadable.
Future<TipState> loadTipState() async {
  try {
    final raw = await SharedPreferencesAsync().getString(_tipsKey);
    return raw == null ? const TipState() : TipState.fromJson(jsonDecode(raw));
  } catch (_) {
    return const TipState();
  }
}

class _TipCardState extends State<TipCard> {
  TipState? _state;
  Tip? _tip;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  double get _dryerKwh =>
      widget.settings.planContext().runKwh(Appliance.dryer.id);

  Future<void> _read() async {
    TipState st;
    try {
      final raw = await SharedPreferencesAsync().getString(_tipsKey);
      st = raw == null ? const TipState() : TipState.fromJson(jsonDecode(raw));
    } catch (_) {
      st = const TipState();
    }
    final today = isoDay(placeNow());
    final tip = tipFor(
        today: today,
        appliances: widget.settings.applianceIds,
        sunny: widget.sunny,
        state: st,
        dryerKwh: _dryerKwh,
        onlyLineDry: widget.lineDryOnly,
        eco4060: hasEco4060(widget.settings),
        heatPumpDryer: widget.settings.hasHeatPumpDryer);
    if (tip != null && st.shownDay != today) {
      st = TipState(
          never: st.never, done: st.done, shown: tip.id, shownDay: today);
      await _write(st);
    }
    if (mounted) {
      setState(() {
        _state = st;
        _tip = tip;
        _done = tip != null && st.done[tip.id] == today;
      });
    }
  }

  Future<void> _write(TipState st) async {
    try {
      await SharedPreferencesAsync().setString(_tipsKey, jsonEncode(st.toJson()));
    } catch (e) {
      await logError('keep.hint', e, typeOnly: true);
    }
  }

  Future<void> _doIt() async {
    final tip = _tip, st = _state;
    if (tip == null || st == null) return;
    final today = isoDay(placeNow());
    final price =
        widget.lineDryOnly ? null : ownAllDayPrice(widget.settings);
    final kwh = tip.kwh;
    if (kwh != null) {
      final log = await ShiftLog.load();
      await log.add(ShiftEntry(today, 'tip:${tip.id.name}', kwh,
          money: price == null ? null : kwh * price,
          currency: price == null ? null : widget.settings.currency));
    }
    final next = TipState(
        never: st.never,
        done: {...st.done, tip.id: today},
        shown: st.shown,
        shownDay: st.shownDay);
    await _write(next);
    if (mounted) {
      setState(() {
        _state = next;
        _done = true;
      });
      // Review 6, §14.6 (R3-E): said aloud for a screen reader.
      announce(context, '${S.tipKop}: ${S.doeIk}');
    }
    if (tip.id == TipId.lineDry) widget.onLineDry?.call();
  }

  Future<void> _never() async {
    final tip = _tip, st = _state;
    if (tip == null || st == null) return;
    final next = TipState(
        never: {...st.never, tip.id},
        done: st.done,
        shown: st.shown,
        shownDay: st.shownDay);
    final messenger = ScaffoldMessenger.maybeOf(context);
    await _write(next);
    if (!mounted) return;
    setState(() {
      _tip = null;
      _state = next;
    });
    widget.onNeverChanged?.call();
    // The tip is gone for good, so a slip of the finger can go back.
    announce(context, '${S.weggehaald}. ${S.ongedaanMaken}.', alsoShown: true);
    messenger?.showSnackBar(SnackBar(
        persist: keepBar(context),
        duration: const Duration(seconds: 10),
        content: Text(S.weggehaald),
        action: BarAction(
            label: S.ongedaanMaken,
            onPressed: () async {
              await _write(st);
              if (!mounted) return;
              setState(() {
                _tip = tip;
                _state = st;
              });
              widget.onNeverChanged?.call();
            })));
  }

  @override
  Widget build(BuildContext context) {
    final tip = _tip;
    if (tip == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final price =
        widget.lineDryOnly ? null : ownAllDayPrice(widget.settings);
    final cur = widget.settings.currency;
    String? saves;
    if (tip.kwh != null && tip.kwh! > 0) {
      final m = price != null && cur != null ? moneyText(cur, tip.kwh! * price) : null;
      saves = S.tipScheelt(
          m ?? S.withKwh(S.decimalShort(tip.kwh!, digits: tip.kwh! < 10 ? 1 : 0)));
    }
    return Card(
      key: const ValueKey('tip_kaart'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              AppIcon(Icons.lightbulb_outline,
                  size: scaledIconSize(context, 20), color: muted),
              const SizedBox(width: 8),
              Flexible(child: SectionHeading(child: Text(S.tipKop, style: theme.textTheme.titleSmall))),
            ]),
            const SizedBox(height: 8),
            Text(S.tipTekst(tip.id), style: theme.textTheme.bodyLarge),
            if (saves != null) ...[
              const SizedBox(height: 4),
              Text(saves, style: theme.textTheme.bodyMedium),
            ],
            if (tip.source.isNotEmpty) ...[
              const SizedBox(height: 4),
              // Review 6, §15.4 (R3-E): outside the Netherlands and
              // Belgium the reader does not know this source: what it is
              // goes with it.
              Text(S.bron(sourceForReader(tip.source, widget.settings.country)),
                  style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            ] else if (saves != null && tip.id == TipId.lineDry) ...[
              // R6-C (review 6, §1.22): no number without its source. The
              // kWh are the user's own dryer as the app counts it (its
              // program under "Apparaten", [PlanContext.runKwh]).
              const SizedBox(height: 4),
              Text(S.tipEigenDroger,
                  key: const ValueKey('tip_eigen_droger'),
                  style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            ],
            const SizedBox(height: 12),
            if (_done)
              IconLine(
                  size: 18,
                  icon: (size) => AppIcon(Icons.check_circle,
                      size: size, color: SunColors.of(context).good),
                  child: Text(S.tipGeteld))
            else
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  // Review 6, §4.1 (R6-D1): no check mark before the tap.
                  OutlinedButton(
                      key: const ValueKey('tip_doe_ik'),
                      onPressed: _doIt,
                      child: Text(S.doeIk)),
                  TextButton(
                      key: const ValueKey('tip_niet'),
                      onPressed: _never,
                      child: Text(S.nietVoorMij)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// This week in the cheap hours and the tips done: one figure (money only
/// when every entry has it), a tap opens the overview.
class ShiftWeekCard extends StatefulWidget {
  final Settings settings;
  final VoidCallback onOpen;
  const ShiftWeekCard({super.key, required this.settings, required this.onOpen});

  /// Whether the card shows (r5-g, card_budget.dart): something this
  /// week in the cheap hours or a tip done.
  static Future<bool> due(Settings settings) async =>
      !(await ShiftLog.load()).week(placeNow(), settings.currency).isEmpty;

  @override
  State<ShiftWeekCard> createState() => _ShiftWeekCardState();
}

class _ShiftWeekCardState extends State<ShiftWeekCard> {
  ShiftLog? _log;

  @override
  void initState() {
    super.initState();
    _read();
    ShiftLog.changes.addListener(_read);
  }

  @override
  void dispose() {
    ShiftLog.changes.removeListener(_read);
    super.dispose();
  }

  Future<void> _read() async {
    final l = await ShiftLog.load();
    if (mounted) setState(() => _log = l);
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    final onOpen = widget.onOpen;
    final l = _log;
    if (l == null) return const SizedBox.shrink();
    // P040-2 (open findings, 30 Nov 2026): one "now", so the week and
    // its kWh never mix two dates around midnight.
    final now = placeNow();
    final w = l.week(now, settings.currency);
    if (w.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    // Fixer 48 (r121): the same money floor as the overview's cards
    // ([trivialMoney]), so the two never differ on whether it is said.
    final m = !trivialMoney(settings.currency, w.money) &&
            settings.currency != null
        ? moneyText(settings.currency!, w.money!)
        : null;
    final runKwhSum = l
        .between(weekStartOf(now), now)
        .where((e) => e.isRun)
        .fold<double>(0, (a, e) => a + e.kwh);
    return Card(
      key: const ValueKey('dal_week_kaart'),
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Semantics(button: true, child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                AppIcon(Icons.savings_outlined,
                    size: scaledIconSize(context, 20), color: SunColors.of(context).sunText),
                const SizedBox(width: 8),
                Expanded(
                    child: SectionHeading(child: Text(S.goedkoopTitel,
                        style: theme.textTheme.titleSmall))),
                const AppIcon(Icons.chevron_right),
              ]),
              const SizedBox(height: 4),
              if (w.runs > 0) Text(S.goedkoopWeek(w.runs)),
              if (w.tips > 0) Text(S.tipsAantal(w.tips)),
              if (m != null)
                Row(children: [
                  Flexible(
                    child: Text(S.maandBespaard(m),
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(fontWeight: FontWeight.w600)),
                  ),
                  // Fixer 48 (r121): how it is counted, as the overview's
                  // "Deze week" card says it (design §0b).
                  SumInfoButton(
                      key: const ValueKey('som_dal_week_vandaag'),
                      why: () => Why(
                            title: S.zoRekenenWe,
                            lines: [
                              WhyLine(S.maandBespaard(m), strong: true),
                              WhyLine(S.somGoedkoopBeurt),
                              if (w.tips > 0) WhyLine(S.somTip),
                              WhyLine(priceComparison(settings)),
                              WhyLine(S.somAlleenGemarkeerd(
                                  S.gedaan, S.timerGezet)),
                            ],
                            sources: [
                              if (settings.tariffSchedule case final ts?)
                                ...tariffSources(ts),
                            ],
                          )),
                ])
              else if (runKwhSum > 0)
                Text(S.dalKwh(kwhText(runKwhSum))),
            ],
          ),
        ),
      )),
    );
  }
}

/// Review 6, §15.4 (R3-E): [source] as a reader in [country] needs it.
/// The tips quote Milieu Centraal; outside the Netherlands and Belgium
/// what that is goes with the name ("Milieu Centraal (niederländische
/// Verbraucherinformation)"). No other source is made up.
String sourceForReader(String source, Country country) =>
    source == dutchTipSource && country != Country.nl && country != Country.be
        ? '$source (${S.nlVoorlichting})'
        : source;

/// The capacity tariff's sentence under a plan with more than one run
/// (r5-b): Flanders' own, a measured monthly peak, or the general one.
/// Research of 24 November 2026: Liechtenstein's monthly peak
/// (capacity-li) is not the Flemish tariff. Research of 29 November
/// 2026: a peak measured otherwise (Norway per grid company, Slovenia per
/// time block) gets the general sentence. Spain's contracted power
/// (power_cut) is no fee but a cut: its own sentence.
String peakChargeNote(Settings s) => s.region == Region.flanders
    ? S.capaciteitNotitie
    : switch (s.peakChargeRule?.form) {
        CapacityForm.measuredPeak => S.piekNotitie,
        CapacityForm.powerCut => S.piekNotitieAfschakelen,
        _ => S.piekNotitieAlgemeen,
      };
/// A-15: an own end time ([Settings.readyBy], minutes after midnight) as
/// the clock reads it ("07:00"), as in Today's sun lines.
String _readyByClock(int minutes) =>
    hhmm(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));
