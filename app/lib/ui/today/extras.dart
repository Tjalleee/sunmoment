// Below the plan: the week on your own sun, the yield watchdog, the
// widget hint and yesterday's check.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../config.dart' show yieldMarginEnabled;
import '../../core/place_clock.dart';
import '../../background/widget_sync.dart';
import '../../core/habits.dart';
import '../../core/month_sums.dart' show MonthHistory;
import '../../core/season_normal.dart' show MonthSun, monthSunText;
import '../../core/sun_week.dart';
import '../../core/week_ahead.dart';
import '../../data/earn_back.dart' show hourlyKeptHere, sunMoneyByYear;
import '../../data/savings.dart';
import '../../data/settings.dart';
import '../../data/sun_log.dart';
import '../../data/yield_log.dart';
import 'tariff_day.dart' show kMoneyFloor, kMoneyFloorOwn, kMoneyFloorWhole;
import '../../l10n/strings.dart';
import '../faq_screen.dart';
import '../icon_scale.dart';
import '../savings_screen.dart';
import '../setup_fields.dart';
import '../../data/countries.dart' show Country;
import '../theme.dart';
import '../../sync/household.dart';
import '../month_share.dart';
import '../why_sheet.dart';
import '../why_text.dart';
import '../whole_words.dart';
import '../../feedback/error_log.dart';
import '../latin_digits.dart';
import '../app_icon.dart';
import '../announce.dart';
import '../modal_motion.dart';
import '../save_or_say.dart';
import '../section_heading.dart';
import '../bar_action.dart';

/// "This week on your own sun": the days with a run, the runs, and one
/// figure: what that saved since the start where the app knows the
/// prices, else about how many kWh. A tap opens the overview ([SavingsScreen]).
class ZonweekCard extends StatelessWidget {
  final Settings settings;
  final SunLog log;
  final Household? household;

  /// To the overview.
  final VoidCallback? onOpen;
  const ZonweekCard(
      {super.key, required this.settings,
      required this.log,
      required this.household,
      this.onOpen});

  /// Whether the card shows (r5-g, card_budget.dart): something done on
  /// the sun this week, or the money saved since the start.
  static bool shows(Settings settings, SunLog log) {
    final ctx = settings.planContext();
    final w = SunWeek.of(log.entries, placeNow(), settings.savingsGap, ctx,
        log.foreignKwh);
    // Group I (angle 82): a week without a run (often a grey week)
    // showed "Deze week nog niet op eigen zon" with seven empty days on
    // Today, unasked. Now such a week shows only the money since the
    // start (gain, not a gap), or nothing; the overview keeps the line.
    return w.runs > 0 || zonweekMoneyLine(settings, log, placeNow()) != null;
  }

  @override
  Widget build(BuildContext context) {
    final today = placeNow();
    final ctx = settings.planContext();
    final w = SunWeek.of(
        log.entries, today, settings.savingsGap, ctx, log.foreignKwh);
    // Linked with housemates, or their runs still count this week
    // (kept after leaving the household): the card says "samen".
    final together = (household?.others ?? 0) > 0 ||
        w.runs >
            SunWeek.of(log.own, today, settings.savingsGap, ctx,
                    log.foreignKwh)
                .runs;
    // "Since you started" is this phone's own runs only.
    double kwhOf(String id) => ctx.sunRunKwh(id, log.foreignKwh);
    final total = log.lifetimeKwhOr(kwhOf);
    // The money: only what the runs saved over an ordinary moment
    // ([SunLog.lifetimeSavedOr]).
    final saved = log.lifetimeSavedOr(kwhOf);
    // Nothing done on the sun yet, ever: say nothing.
    final started = w.runs > 0 || total > 0;
    if (!started) return const SizedBox.shrink();
    final dayCount = w.days.where((d) => d).length;
    // Group I (angle 82): no run this week: no empty week, only the money.
    final emptyWeek = w.runs == 0;
    final theme = Theme.of(context);
    // Logic round 3: each year at what a kWh was worth then, as the
    // overview's "Sinds je begon" and the earned-back card count it.
    final byYear = log.lifetimeSavedByYear(kwhOf, todayYear: today.year);
    final moneyLine = zonweekMoneyLine(settings, log, today);
    // R8 #12: no kWh on Today (review 7 #1): without money the card says
    // the count only; the kWh live in "Je besparing" (a tap away).
    const String? kwhLine = null;
    return Card(
      key: const ValueKey('zonweek_kaart'),
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: Semantics(button: onOpen != null, child: InkWell(
        onTap: onOpen,
        child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!emptyWeek) ...[
            Row(children: [
              AppIcon(Icons.wb_sunny,
                  size: scaledIconSize(context, 20),
                  color: _sunIcon(context)),
              const SizedBox(width: 8),
              Expanded(
                // A dot is a day; with more runs than days the title says
                // both, so the count and the dots agree.
                child: WholeWords(child: Text(
                    w.runs > dayCount
                        ? S.zonweekDagen(w.runs, dayCount, samen: together)
                        : together && w.runs > 0
                            ? S.zonweekSamen(w.runs)
                            : S.zonweek(w.runs),
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600))),
              ),
              if (onOpen != null)
                AppIcon(Icons.chevron_right,
                    semanticLabel: S.overzichtTitel,
                    color: theme.colorScheme.onSurfaceVariant),
            ]),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Flexible: with large text the seven days share the
                // width and a day name shrinks, never runs off.
                // u2a11y (dim 64): from the week's first day in the app
                // language, as [SunWeek.days].
                for (final (i, wd) in weekdaysInOrder().indexed)
                  Flexible(
                    child: _WeekDot(
                      label: S.weekdagKort(wd),
                      // P013-4: spoken as the whole day name.
                      spoken: S.weekdagLang(wd),
                      done: w.days[i],
                      isToday: today.weekday == wd,
                    ),
                  ),
              ],
            ),
            ],
            if (moneyLine != null) ...[
              if (!emptyWeek) const SizedBox(height: 12),
              Row(children: [
                if (emptyWeek) ...[
                  AppIcon(Icons.wb_sunny,
                      size: scaledIconSize(context, 20),
                      color: _sunIcon(context)),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(moneyLine,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ),
                // How it is counted (design §0b).
                SumInfoButton(
                    key: const ValueKey('som_week'),
                    why: () => sunSavingWhy(
                        settings: settings,
                        savedKwh: saved,
                        logged: true,
                        byYear: byYear)),
                if (emptyWeek && onOpen != null) ...[
                  const Spacer(),
                  AppIcon(Icons.chevron_right,
                      semanticLabel: S.overzichtTitel,
                      color: theme.colorScheme.onSurfaceVariant),
                ],
              ]),
            ] else if (kwhLine != null) ...[
              const SizedBox(height: 12),
              Text(kwhLine, style: theme.textTheme.bodyMedium),
            ],
          ],
        ),
      ),
      )),
    );
  }
}

/// The week card's money "since you started" ([ZonweekCard]), or null.
///
/// Logic round 3 (15 November 2026): each year's kWh at what a kWh was
/// worth that year ([sunMoneyByYear], lenient as the overview counts it).
/// Before, every kWh counted at today's value: from 1 January 2027 a
/// Dutch card said the kWh of 2026 (netting, nothing saved then) were
/// worth the whole gap, and the overview's "Sinds je begon" said less.
@visibleForTesting
String? zonweekMoneyLine(Settings settings, SunLog log, DateTime today) {
  final ctx = settings.planContext();
  double kwhOf(String id) => ctx.sunRunKwh(id, log.foreignKwh);
  final choice = settings.savings;
  final g = choice.gap;
  final byYear = log.lifetimeSavedByYear(kwhOf, todayYear: today.year);
  if (_keptHere(settings)) {
    return _keptLine(settings, byYear, today, S.zonweekBespaard);
  }
  // Group W (round 5): no amount for today (the rule book's ran out, no
  // own tariff), but earlier years had one: their money, as the
  // overview's "Sinds je begon" shows it.
  final cur = settings.currency;
  if (g == null && choice.none == NoMoney.unknown && cur != null) {
    final amount = sunMoneyByYear(settings, byYear, today, cur, lenient: true);
    if (amount == null || amount < todayMoneyFloor(cur)) return null;
    final money = moneyText(cur, amount);
    return money == null ? null : S.zonweekBespaard(money);
  }
  return _savedLine(
      choice, log.lifetimeSavedOr(kwhOf), today, S.zonweekBespaard,
      vanaf: S.zonweekBespaardVanaf,
      amount: g == null
          ? null
          : sunMoneyByYear(settings, byYear, today, g.currency,
              lenient: true));
}

/// Fixer 48 (r118): paid per hour for export, with the figures kept per
/// year ([hourlyKeptHere]): Today counts as the overview does
/// ([SavingsScreen]), also on a day without today's gap, and a month at
/// its year's figure, not at today's gap.
bool _keptHere(Settings s) => hourlyKeptHere(s) && s.currency != null;

/// Fixer 48 (r118): [byYear] at the kept figures; null under one whole
/// unit, as [_savedLine].
String? _keptLine(Settings s, Map<int, double> byYear, DateTime today,
    String Function(String money) phrase) {
  final cur = s.currency!;
  final amount = sunMoneyByYear(s, byYear, today, cur, lenient: true);
  if (amount == null || amount < todayMoneyFloor(cur)) return null;
  final money = moneyText(cur, amount);
  return money == null ? null : S.eigenTarief(phrase(money));
}

/// What [kwh] on the sun saved, as one line made by [phrase], or null:
/// no amount known, under one whole unit, or only from a later year (the
/// end of net metering; [vanaf] says it from that year on) unless feed-in
/// costs make it money now. The low end of
/// the range; with the own tariff it says so ([Strings.eigenTarief]).
String? _savedLine(SavingsChoice choice, double kwh, DateTime today,
    String Function(String money) phrase,
    {String Function(String money, int year)? vanaf, double? amount}) {
  final gap = choice.gap;
  if (gap == null) return null;
  final from = gap.fromYear;
  // While it nets with feed-in costs, those are saved now
  // ([SavingsGap.whileNetting]).
  final costsNow =
      from != null && today.year < from && gap.whileNetting != null;
  // [amount]: counted per year by the caller ([zonweekMoneyLine]).
  amount ??= kwh * (costsNow ? gap.whileNetting! : gap.low);
  // Under about one euro's worth it says nothing yet ([todayMoneyFloor]).
  // Written as the overview writes the same amount ([moneyText]), so the
  // two never differ.
  if (amount < todayMoneyFloor(gap.currency)) return null;
  final money = moneyText(gap.currency, amount);
  if (money == null) return null;
  final String line;
  if (from == null || costsNow) {
    line = phrase(money);
  } else if (today.year >= from && vanaf != null) {
    line = vanaf(money, from);
  } else {
    return null;
  }
  return choice.own ? S.eigenTarief(line) : line;
}

/// Group W (round 5): the least the week and month cards on Today say as
/// money: one whole unit where a unit is worth about a euro, else ten
/// times the floor of the plan line ([kMoneyFloorOwn]: 10 kr., 200 yen,
/// 400 forint; 100 in another currency without cents). "Under one unit"
/// let "¥3 bespaard" and "2 kr. bespaard" through, a few cents' worth.
double todayMoneyFloor(String currency) {
  final own = kMoneyFloorOwn[currency];
  if (own != null) return 10 * own;
  return currencyDecimals(currency) == 0
      ? 10.0 * kMoneyFloorWhole
      : 10 * kMoneyFloor;
}

/// "Vul je stroomprijs in, dan zie je wat je bespaart." with a button to
/// the tariff fields, and "Niet nu" that hides it for good ([onClose]).
class TariffInvite extends StatelessWidget {
  final VoidCallback? onTap;
  final VoidCallback onClose;
  const TariffInvite({super.key, required this.onTap, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.tariefUitnodiging,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        Wrap(
          spacing: 8,
          children: [
            if (onTap != null)
              TextButton.icon(
                key: const ValueKey('tarief_invullen'),
                icon: const AppIcon(Icons.savings_outlined),
                label: Text(S.tariefInvullen),
                onPressed: onTap,
              ),
            TextButton(
              key: const ValueKey('tarief_niet_nu'),
              onPressed: onClose,
              child: Text(S.nietNu),
            ),
          ],
        ),
      ],
    );
  }
}

/// "2027: 184× op eigen zon · ± 160 kWh" on December's card, or null: for
/// another month, with housemates' runs (the year is kept per phone), when
/// December is all there was, or when runs of that year were lost.
String? yearLineFor(SunMonth month, MonthHistory history) {
  if (month.month != 12 || month.together) return null;
  final first = history.months.lastOrNull;
  if (first == null) return null;
  if (first.year == month.year && (first.month == 12 || !history.complete)) {
    return null;
  }
  if (first.year > month.year) return null;
  final sum = history.yearSum(month.year);
  if (sum.runs <= month.runs) return null;
  return S.veld('${month.year}',
      '${S.totaalBeurten(sum.runs)} · ${S.approxKwh(kwhText(sum.kwh))}');
}

/// "Oktober op eigen zon": last month, in the first days of a month
/// (research of 28 October 2026, §3.1). No comparison; money only where
/// the app knows the gap ([Settings.savings], as on the week card), closed
/// for that month with the cross.
class MonthCard extends StatelessWidget {
  final SunMonth month;
  final VoidCallback onClose;
  final SavingsChoice? savings;

  /// For "Zo rekenen we" (the tariff behind the money).
  final Settings? settings;

  /// To the overview.
  final VoidCallback? onOpen;

  /// Group "seizoen" (N12 with N2, [kMonthWeatherLine]): the month's sun
  /// against an ordinary month (core/season_normal.dart); null for no
  /// line. It compares the weather, never the household's runs.
  final MonthSun? weather;

  /// The whole year, on December's card ([yearLineFor]); null for no line.
  final String? year;
  const MonthCard(
      {super.key,
      this.year,
      required this.month,
      required this.onClose,
      this.savings,
      this.settings,
      this.weather,
      this.onOpen});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    // Per appliance, most first; only names this phone knows (a
    // housemate's own appliance has none here).
    final known = [
      for (final e in month.perAppliance.entries)
        if (S.applianceName(e.key) != e.key) e
    ]..sort((a, b) => b.value.compareTo(a.value));
    final kwh = month.wholeKwh;
    // Group C, angle 30: "van je balkonset" for a balcony kit alone.
    final balkon = settings?.plugInSolar ?? false;
    final today = placeNow();
    final money = savings == null
        ? null
        : monthMoneyLine(month, savings!, settings, today);
    // GROUP-X (angle 234): December seen in January: "Zo rekenen we"
    // with December's worth too.
    final otherYear = month.year != today.year;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      // G26 (23 Dec 2026): the card's tap is a button of its own AFTER
      // the heading and its two buttons. As one button around everything,
      // a screen reader read the runs first and the month's heading after
      // them.
      child: InkWell(
        onTap: onOpen,
        excludeFromSemantics: true,
        child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 4, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              AppIcon(Icons.wb_sunny,
                  size: scaledIconSize(context, 20),
                  color: _sunIcon(context)),
              const SizedBox(width: 8),
              Expanded(
                child: SectionHeading(child: Text(S.maandTitel(month.month),
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w600))),
              ),
              // As a picture, only on a tap (brainstorm-2-2026-11.md
              // §4.10): no name, no place, no money.
              IconButton(
                key: const ValueKey('maand_delen'),
                icon: AppIcon(shareIcon),
                tooltip: S.maandDelenTip,
                onPressed: () => shareMonth(context, month, balkon: balkon),
              ),
              // Fixer 3 (review 3): room between "delen" and the X.
              const SizedBox(width: 8),
              IconButton(
                icon: const AppIcon(Icons.close),
                // P013-5 (open findings, 30 Nov 2026): which card it closes.
                tooltip: S.kaartSluitenVan(S.maandTitel(month.month)),
                onPressed: onClose,
              ),
            ]),
            Semantics(
              container: true,
              button: onOpen != null,
              onTap: onOpen,
              child: Padding(
              padding: const EdgeInsetsDirectional.only(end: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      S.maandBeurten(month.runs, month.days,
                          samen: month.together),
                      style: theme.textTheme.bodyLarge),
                  if (kwh != null) ...[
                    const SizedBox(height: 2),
                    Text(S.maandKwh(kwh, balkon: balkon),
                        style: theme.textTheme.bodyMedium),
                  ],
                  if (money != null) ...[
                    const SizedBox(height: 2),
                    Row(children: [
                      Flexible(
                        child: Text(money,
                            style: theme.textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600)),
                      ),
                      if (settings case final st?)
                        SumInfoButton(
                            key: const ValueKey('som_maand'),
                            why: () => sunSavingWhy(
                                settings: st,
                                savedKwh: month.saved,
                                logged: true,
                                byYear: otherYear
                                    ? {month.year: month.saved}
                                    : null,
                                head: [
                                  WhyLine(S.somBeurten(
                                      month.runs, whyKwh(month.saved))),
                                ])),
                    ]),
                  ],
                  if (known.length > 1) ...[
                    const SizedBox(height: 8),
                    Text(
                        [
                          for (final e in known)
                            '${S.applianceName(e.key)} ${e.value}×'
                        ].join(' · '),
                        style:
                            theme.textTheme.bodySmall?.copyWith(color: muted)),
                  ],
                  if (year case final y?) ...[
                    const SizedBox(height: 8),
                    Text(y,
                        key: const ValueKey('maand_jaar'),
                        style: theme.textTheme.bodyMedium),
                  ],
                  if (weather case final w?) ...[
                    const SizedBox(height: 8),
                    Text(monthSunText(w),
                        key: const ValueKey('maand_weer'),
                        style: theme.textTheme.bodyMedium),
                  ],
                ],
              ),
            ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

/// The month card's money ([MonthCard]), or null: only the extra own sun
/// over an ordinary moment counts, as in the overview ([SunMonth.saved]).
///
/// GROUP-X (angle 234): the card about December shows in the first week
/// of January. Its kWh were valued at what a kWh is worth in the NEW year:
/// in the Netherlands on 3 January 2027 "December: € 3 bespaard" for runs
/// that saved nothing while the house still netted (and the overview's
/// "Sinds je begon" said so). Now a month of another year counts at what
/// a kWh was worth in its own year ([sunMoneyByYear]), as the week over
/// New Year and "since you started" do.
@visibleForTesting
String? monthMoneyLine(
    SunMonth month, SavingsChoice savings, Settings? settings, DateTime today) {
  if (settings != null && _keptHere(settings)) {
    return _keptLine(
        settings, {month.year: month.saved}, today, S.maandBespaard);
  }
  final g = savings.gap;
  // Group W (round 5): also a month of this year at its year's value
  // ([sunWorthRows]): after a move this year that is the kept, lower
  // value ([Settings.frozenWorth]), as the overview's month card counts
  // it. Today's gap said more here than "Je besparing" did.
  return _savedLine(savings, month.saved, today, S.maandBespaard,
      amount: settings != null &&
              g != null &&
              (month.year != today.year ||
                  settings.frozenWorth.containsKey(month.year))
          ? sunMoneyByYear(settings, {month.year: month.saved}, today,
              g.currency,
              lenient: true)
          : null);
}

/// The proposal for the rest of the week (core/habits.dart), with the
/// counts it uses; null when there are no appliances or no forecast for
/// that week.
(WeekProposal, Map<String, Habit>)? weekProposalFor(
    Settings settings, SunLog log, WeekOutlook week) {
  final ids = [for (final a in settings.toAppliances()) a.id];
  if (ids.isEmpty) return null;
  final now = placeNow();
  final today = DateTime(now.year, now.month, now.day);
  final habits = weeklyHabits(log.entries, today, ids, settings.runsPerWeek);
  final nowUtc = utcNow();
  final p = weekProposal(week, habits,
      done: doneInWeek(log.entries, mondayOf(today)),
      nowLocal: now,
      nowUtc: nowUtc,
      grabToday: week.grabDay(0, nowUtc: nowUtc) != null);
  return p.anyForecast ? (p, habits) : null;
}

/// "Hoe vaak per week?": a step down and up per appliance. Only a number
/// the user changed (or set before) is kept as theirs; the rest stays
/// learned or the default.
Future<void> adjustHabits(BuildContext context, Map<String, Habit> habits,
    Settings settings, VoidCallback onChanged) async {
  final values = {for (final h in habits.values) h.applianceId: h.perWeek};
  // R5-B (user test): "niet" only for a zero the user chose; an
  // appliance without any number yet (the dryer) shows a dash.
  String count(String id) {
    final v = values[id]!;
    if (v > 0) return '$v×';
    final h = habits[id];
    return h != null && h.perWeek == 0 && h.source != HabitSource.user
        ? '–'
        : S.nietPerWeek;
  }

  final saved = await showDialog<bool>(
    context: context,
    animationStyle: stillDialogStyle(context),
    builder: (context) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        scrollable: true,
        title: WholeWords(child: Text(S.hoeVaakPerWeek)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(S.perWeekUitleg,
                key: const ValueKey('per_week_uitleg'),
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            for (final id in values.keys)
              ValueStepper(
                text: S.veld(S.applianceName(id), count(id)),
                // Review 6, §14.7 (R3-E): a sentence for a screen reader.
                minusTip: S.keerMinderPerWeek(S.applianceName(id)),
                plusTip: S.keerMeerPerWeek(S.applianceName(id)),
                onMinus: values[id]! > 0
                    ? () => setDialog(() => values[id] = values[id]! - 1)
                    : null,
                onPlus: values[id]! < 7
                    ? () => setDialog(() => values[id] = values[id]! + 1)
                    : null,
              ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(S.annuleren)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(S.opslaan)),
        ],
      ),
    ),
  );
  if (saved != true) return;
  var changed = false;
  for (final h in habits.values) {
    final v = values[h.applianceId]!;
    if (v != h.perWeek || h.source == HabitSource.user) {
      changed |= settings.runsPerWeek[h.applianceId] != v;
      settings.runsPerWeek[h.applianceId] = v;
    }
  }
  if (!changed || !context.mounted) return;
  await keepOrSay(context, settings, 'today.habits');
  onChanged();
}

class _WeekDot extends StatelessWidget {
  final String label;
  final String spoken;
  final bool done;
  final bool isToday;
  const _WeekDot(
      {required this.label,
      required this.spoken,
      required this.done,
      required this.isToday});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      // P013-4: "maandag, Vandaag, gedaan": the whole day name, and
      // which day is today (the ring says it to the eye).
      label: [spoken, if (isToday) S.vandaag, if (done) S.gedaan]
          .join(S.listSeparator),
      excludeSemantics: true,
      child: Column(
      children: [
        // P011-5: the dot and its check grow with the text, as the
        // other marks do.
        Container(
          width: scaledIconSize(context, 26),
          height: scaledIconSize(context, 26),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done
                ? SunColors.of(context).sun
                : scheme.surfaceContainerHighest,
            border: isToday
                ? Border.all(color: scheme.onSurface, width: 1.5)
                : null,
          ),
          child: done
              ? AppIcon(Icons.check,
                  size: scaledIconSize(context, 16), color: Colors.black87)
              : null,
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label,
              // Fixer 3 (review 3): 12 points, not 11.
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: isToday ? FontWeight.w700 : null)),
        ),
      ],
      ),
    );
  }
}

/// r5-b (review 5, §5.4): below this expected yield yesterday, the app
/// does not ask whether its estimate was right. Only without settings;
/// with them the floor scales with the roof ([yesterdayMinKwh]).
const kYesterdayMinKwh = 1.0;

/// The expected kWh below which "Klopte gisteren?" does not ask: the
/// same floor the learning uses ([minComparableDayKwh]: 0.35 × the
/// roof's kW, at least 0.5 kWh), so a balcony set is asked too.
double yesterdayMinKwh(Settings? s) => s == null
    ? kYesterdayMinKwh
    : minComparableDayKwh(s.toPvSystem().ratedAcKw);

/// Whether a yield was entered within the watchdog's window
/// ([watchdogDays]) before [today] ('yyyy-mm-dd'). An entry from long
/// ago must not keep the question about yesterday away for a year.
bool recentYieldEntered(YieldLog log, String today) {
  final t = DateTime.parse(today);
  final from = isoDay(DateTime(t.year, t.month, t.day - watchdogDays));
  return log.yieldDays.any((d) => d.compareTo(from) >= 0);
}

/// Whether "Klopte gisteren?" (or the quiet way to enter yesterday's
/// yield) shows today (review 4, nr. 18: not an evergreen card): on the
/// day it was shown already, after a day with a run on the sun, or when
/// it was last shown seven or more days ago (or never). Days are
/// 'yyyy-mm-dd'.
bool yesterdayAskDue(
    {required String? lastShown,
    required String today,
    required bool ranYesterday,
    bool snowYesterday = false}) {
  // Group D (angle 31): the user said the panels lay under snow
  // yesterday. The forecast was not wrong, so "te zonnig" must not teach
  // it (the yield factor leaves such days out too).
  if (snowYesterday) return false;
  if (lastShown == null || lastShown == today || ranYesterday) return true;
  final t = DateTime.parse(today);
  final weekAgo = isoDay(DateTime(t.year, t.month, t.day - 7));
  return lastShown.compareTo(weekAgo) <= 0;
}

/// R3-D (review 6, §3.15): the quiet way to enter yesterday's yield shows
/// on Today at most once in [kYieldLinkDays] days (it asks for something
/// not everyone has: the inverter's app), and never after "Niet voor
/// mij". It stays in the overview ("Je besparing"). Days: 'yyyy-mm-dd'.
const kYieldLinkDays = 30;
const yieldLinkShownKey = 'yield_link_shown_v1';
const yieldLinkOffKey = 'yield_link_off_v1';

bool yieldLinkDue({required String? lastShown, required String today}) {
  if (lastShown == null || lastShown == today) return true;
  final t = DateTime.parse(today);
  final ago = isoDay(DateTime(t.year, t.month, t.day - kYieldLinkDays));
  return lastShown.compareTo(ago) <= 0;
}

/// Asks yesterday's yield in kWh and stores it (data/yield_log.dart);
/// the forecast learns from it. From the card on Today and from the
/// overview. Returns whether a yield was stored.
Future<bool> enterYesterdayYield(BuildContext context, Settings s) async {
  // Without panels there is no yield to learn from.
  if (!s.hasPanels) return false;
  // A quick second tap (card, overview, Settings) opens no second dialog
  // that could overwrite the kWh just saved with its older value.
  if (_yieldDialogOpen) return false;
  _yieldDialogOpen = true;
  try {
    return await _enterYesterdayYield(context, s);
  } finally {
    _yieldDialogOpen = false;
  }
}

/// Whether [enterYesterdayYield] is busy.
bool _yieldDialogOpen = false;

Future<bool> _enterYesterdayYield(BuildContext context, Settings s) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  // Batch UI (P040-1): the day the dialog asks about, fixed when it
  // opens: confirmed after midnight, the kWh still go to that day.
  final asked = placeNow();
  final yesterday = DateTime(asked.year, asked.month, asked.day - 1);
  // The kWh already kept for yesterday shows in the field: entering
  // again must not lose it without a word.
  final YieldLog before;
  try {
    before = await YieldLog.load();
  } catch (e) {
    await logError('yield.load', e, typeOnly: true);
    if (context.mounted) _notSaved(context, messenger);
    return false;
  }
  if (!context.mounted) return false;
  final entry = await showDialog<_YieldEntry>(
    context: context,
    animationStyle: stillDialogStyle(context),
    builder: (context) => _YieldDialog(
        yesterday: yesterday,
        log: before,
        ratedKw: s.toPvSystem().ratedAcKw,
        lowIsNormal: s.yieldThrottled),
  );
  if (entry == null) return false;
  final kwh = entry.kwh;
  final enteredDay = entry.day;
  final now = placeNow();
  // Read again and stored under one lock (the morning task may write
  // the expected kWh at the same time).
  final YieldLog log;
  try {
    log = await YieldLog.change((log) {
      if (kwh == null) {
        log.actual.remove(isoDay(enteredDay));
      } else {
        log.actual[isoDay(enteredDay)] = kwh;
      }
    });
  } catch (e) {
    await logError('yield.change', e, typeOnly: true);
    if (context.mounted) _notSaved(context, messenger);
    return false;
  }
  // The forecast learns from it (data/yield_log.dart).
  final today = DateTime(now.year, now.month, now.day);
  final calibrationBefore = s.computedCalibration();
  if (entry.snow) s.markSnow(enteredDay);
  if (updateYieldFactor(s, log, today) || entry.snow) {
    try {
      await s.save();
    } catch (e) {
      // The kWh are kept; what the forecast learned from them is worked
      // out again at the next one.
      await logError('yield.learn', e, typeOnly: true);
    }
  }
  final String said;
  final usableDays = usableYieldDays(log,
      today: today,
      ratedKw: s.toPvSystem().ratedAcKw,
      skipDays: s.snowDays);
  // Does the day just entered count for the forecast? Off grid it never
  // does ([Settings.activeYieldFactor]); nor a day without an
  // expectation, a dark day or an outlier.
  final enteredAge = DateTime.utc(today.year, today.month, today.day)
      .difference(
          DateTime.utc(enteredDay.year, enteredDay.month, enteredDay.day))
      .inDays;
  final counts =
      !s.yieldThrottled && usableDays.any((d) => d.age == enteredAge);
  if (kwh == null) {
    said = S.weggehaald;
  } else if (s.activeYieldFactor != null) {
    // Only "it adjusts" when the forecast really changed.
    said = s.computedCalibration() != calibrationBefore
        ? S.opbrengstLeert
        : S.opbrengstBedankt;
  } else if (counts && log.baselineFor == s.baselineFingerprint) {
    said = S.opbrengstNogDagen(max(1, kLearnMinDays - usableDays.length));
  } else {
    // The roof just changed: its yardstick is set at the next morning.
    said = S.opbrengstBedankt;
  }
  // u2a11y: said on iOS too (VoiceOver skips a SnackBar).
  if (context.mounted) announce(context, said, alsoShown: true);
  messenger?.showSnackBar(SnackBar(
            duration: barTime(said),
            content: Text(said)));
  return true;
}

/// An entered yield or an answer that could not be saved: said and shown.
void _notSaved(BuildContext context, ScaffoldMessengerState? messenger) {
  announce(context, S.nietBewaard, alsoShown: true);
  messenger?.showSnackBar(SnackBar(
            duration: barTime(S.nietBewaard),
            content: Text(S.nietBewaard)));
}

/// FLAGS agent (backlog V1): yesterday's expectation next to what it
/// really was. [expected] is the kWh the app really expected that day,
/// as the morning task stored it ([YieldLog.shown], c5pkg3: never the
/// watchdog's frozen yardstick, which the user never saw; a past day is
/// never rewritten),
/// [actual] the kWh the user entered from the inverter (the only real
/// figure the app has: a linked meter measures only while Today is open,
/// [kMeasuredSavings]). Without [actual] the line says the app does not
/// know; without [expected] (no forecast that day, or a new roof) none.
String? yesterdayCompareLine({double? expected, double? actual}) {
  if (expected == null) return null;
  // update 4 (a50 #42): the expectation as the day line wrote it the day
  // before (kwhText: one decimal below 10, whole above). The entered
  // figure stays as the user typed it.
  final x = S.approxKwh(kwhText(expected));
  return actual == null
      ? S.gisterenAlleenVerwacht(x)
      : S.gisterenVergeleken(x, S.withKwh(S.decimalShort(actual)));
}

/// One card about yesterday (review of 28 October 2026):
/// - no real yield entered yet, and the app had a plan for yesterday:
///   "Klopte gisteren?" with three answers (each moves future forecasts by
///   5%, once a day) and a link to enter the exact kWh;
/// - no plan for yesterday: a quiet way to enter yesterday's yield;
/// - once yields are entered: the yield watchdog.
/// update 4 (a50 #35): the line about what the entered days changed, from
/// what the forecast really applies: the learned factor within the
/// forecast's limits (0.6–1.2 with the yearly yield,
/// [Settings.computedCalibration]), not the learned factor alone. Shown
/// whenever a factor counts, also before the watchdog has enough days and
/// with "Controleer je installatie". Null when none counts, or when the
/// limits leave the forecast as it was while the days say otherwise.
/// [measured]: a linked device measured (some of) the days, so "die je
/// invulde" is not true.
String? learnedLine(Settings s, int days, {bool measured = false}) {
  final f = s.activeYieldFactor;
  if (f == null) return null;
  final applied = s.computedCalibration() / s.yearlyFactor();
  if (applied < 0.97 || applied > 1.03) {
    if (measured) {
      return S.ilFactor(((applied - 1).abs() * 100).round(),
          lager: applied < 1);
    }
    return S.leerFactor(((applied - 1).abs() * 100).round(), days,
        lager: applied < 1);
  }
  if (f < 0.97 || f > 1.03) return null;
  return measured ? S.ilFactorGoed : S.leerFactorGoed(days);
}

/// What the answers to "Klopte gisteren?" changed in the forecast, as
/// [learnedLine] says it for the entered days. Null when those count
/// instead, or when the answers leave the forecast as good as it was.
String? answerLine(Settings s) {
  if (s.activeYieldFactor != null) return null;
  final applied = s.computedCalibration() / s.yearlyFactor();
  if (applied >= 0.97 && applied <= 1.03) return null;
  return S.antwoordFactor(((applied - 1).abs() * 100).round(), S.kloptGisteren,
      lager: applied < 1);
}

/// From this share down the answers together say "too sunny" often enough
/// (three times more than the other way) to point at the panels.
const kAnswersLowShare = 0.87;

/// Whether the answers say again and again that the panels give less.
bool answersSayLow(Settings s) =>
    s.activeYieldFactor == null &&
    s.computedCalibration() / s.yearlyFactor() <= kAnswersLowShare;

/// c5pkg3 (concurrentie p4, step 3): "Op 4 van de 5 dagen gaven je
/// panelen hooguit 15% meer of minder dan verwacht. …", only from the
/// user's own entered days ([yieldMargin], at least [kMarginMinDays]),
/// never a general figure. Null without that basis, with the switch off
/// ([yieldMarginEnabled]), or right after a change of roof (its figures
/// go at the next morning run).
String? marginLine(Settings s, YieldLog log, {DateTime? today}) {
  if (!yieldMarginEnabled) return null;
  if (log.baselineFor != s.baselineFingerprint) return null;
  final m = yieldMargin(log,
      today: today ?? placeNow(),
      ratedKw: s.toPvSystem().ratedAcKw,
      skipDays: s.snowDays);
  if (m == null) return null;
  return log.measured.isEmpty
      ? S.margeEigenDagen(m.pct, m.days)
      : S.ilMarge(m.pct);
}

class YesterdayCard extends StatefulWidget {
  final Settings settings;
  final VoidCallback onChanged;

  /// The first week of use: no question about yesterday yet (r5-b,
  /// review 5, §5.4).
  final bool firstWeek;

  /// FLAGS agent (backlog V1, only on Today through
  /// [yesterdayOnTodayEnabled], off in 1.0): the card opens with
  /// "Gisteren: verwacht …, echt …" ([yesterdayCompareLine]).
  /// c5pkg3 (concurrentie p4, step 2a): also in Settings
  /// ([yesterdayInSettingsEnabled]), there in both forms; on Today only
  /// with a real yield entered for yesterday. With it, the watchdog view
  /// adds [marginLine].
  final bool compare;

  /// update 4 (a50 #35): in Settings, where the user goes on purpose: the
  /// way to enter kWh always shows, outside Today's once-a-month limit
  /// and without "Niet voor mij" (which is about Today).
  final bool alwaysEntry;
  const YesterdayCard(
      {super.key,
      required this.settings,
      required this.onChanged,
      this.firstWeek = false,
      this.compare = false,
      this.alwaysEntry = false});

  /// Whether the card shows today (r5-g, card_budget.dart), as its
  /// state decides it but without keeping the day it was shown: the
  /// watchdog once yields are entered; else the question when due
  /// ([yesterdayAskDue]), not in the first week, not about a day the app
  /// expected less than [yesterdayMinKwh] from. Yields entered long ago
  /// only ([recentYieldEntered] false): the question when due, else the
  /// watchdog.
  static Future<bool> due({required bool firstWeek, Settings? settings}) async {
    final log = await YieldLog.load();
    if (recentYieldEntered(log, _YesterdayCardState._key(0)) &&
        !(settings != null && _needsMore(log, settings))) {
      return true;
    }
    return await _askDue(log, firstWeek: firstWeek, settings: settings) ||
        log.yieldDays.isNotEmpty;
  }

  /// Yields were entered, but too few to teach the forecast anything, and
  /// none for yesterday: the question stays. One entered day kept it away
  /// for [watchdogDays] days, in which the app learned nothing at all.
  static bool _needsMore(YieldLog log, Settings s) =>
      s.activeYieldFactor == null &&
      !s.yieldThrottled &&
      log.yieldOf(_YesterdayCardState._key(-1)) == null;

  static Future<bool> _askDue(YieldLog log,
      {required bool firstWeek, Settings? settings}) async {
    if (firstWeek) return false;
    final expected = log.expected[_YesterdayCardState._key(-1)];
    if (expected != null && expected < yesterdayMinKwh(settings)) {
      return false;
    }
    final last = await SharedPreferencesAsync()
        .getString(_YesterdayCardState._shownKey);
    // R3-D (review 6, §3.15): without the question (answered today, or
    // no plan for yesterday) only the entry line is left: once a month,
    // and not after "Niet voor mij".
    // Off grid the inverter throttles once the battery is full, and at a
    // low feed-in limit ([Settings.yieldThrottled]): an answer about such
    // a day would teach the forecast wrong (as
    // [Settings.activeYieldFactor]), so no question.
    final question = settings != null &&
        !settings.yieldThrottled &&
        settings.calibrationAnsweredDay != _YesterdayCardState._key(0) &&
        log.expected.containsKey(_YesterdayCardState._key(-1));
    if (settings != null && !question) {
      final prefs = SharedPreferencesAsync();
      if (await prefs.getBool(yieldLinkOffKey) ?? false) return false;
      if (!yieldLinkDue(
          lastShown: await prefs.getString(yieldLinkShownKey),
          today: _YesterdayCardState._key(0))) {
        return false;
      }
    }
    final sun = await SunLog.load();
    final yesterday = _YesterdayCardState._key(-1);
    return yesterdayAskDue(
        lastShown: last,
        today: _YesterdayCardState._key(0),
        ranYesterday: sun.entries.any((e) => e.startsWith('$yesterday|')),
        snowYesterday: settings?.snowDays.contains(yesterday) ?? false);
  }

  @override
  State<YesterdayCard> createState() => _YesterdayCardState();
}

class _YesterdayCardState extends State<YesterdayCard> {
  YieldLog? _log;

  /// Whether the question about yesterday belongs here today
  /// ([yesterdayAskDue]).
  bool _due = false;

  /// R3-D (review 6, §3.15): the entry line may show (once a month, not
  /// after "Niet voor mij").
  bool _link = false;

  /// Where the day the question was last shown is kept.
  static const _shownKey = 'yesterday_ask_shown_v1';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() => _load().then((r) async {
        final link = await _linkDue();
        if (!mounted) return;
        setState(() {
          _log = r.$1;
          _due = r.$2;
          _link = link;
        });
        // Nothing to read (no storage): the card stays empty.
      }, onError: (Object _) {});

  Future<bool> _linkDue() async {
    if (widget.alwaysEntry) return true;
    try {
      final prefs = SharedPreferencesAsync();
      if (await prefs.getBool(yieldLinkOffKey) ?? false) return false;
      return yieldLinkDue(
          lastShown: await prefs.getString(yieldLinkShownKey),
          today: _key(0));
    } catch (_) {
      return false;
    }
  }

  /// The entry line is on screen today: its month starts now.
  void _linkSeen() {
    // Settings does not use up Today's month.
    if (widget.alwaysEntry) return;
    SharedPreferencesAsync()
        .setString(yieldLinkShownKey, _key(0))
        .catchError((Object _) {});
  }

  /// "Niet voor mij": the line never comes back on Today (the overview
  /// keeps the way in).
  Future<void> _linkOff() async {
    setState(() => _link = false);
    try {
      await SharedPreferencesAsync().setBool(yieldLinkOffKey, true);
    } catch (e) {
      await logError('keep.seen', e, typeOnly: true);
    }
    widget.onChanged();
  }

  Future<(YieldLog, bool)> _load() async {
    final log = await YieldLog.load();
    // Yields entered lately: the watchdog, which the user asked for.
    if (_showsWatchdog(log)) return (log, true);
    try {
      final prefs = SharedPreferencesAsync();
      final last = await prefs.getString(_shownKey);
      final sun = await SunLog.load();
      final yesterday = _key(-1);
      final due = yesterdayAskDue(
          lastShown: last,
          today: _key(0),
          ranYesterday: sun.entries.any((e) => e.startsWith('$yesterday|')),
          snowYesterday: widget.settings.snowDays.contains(yesterday));
      if (due && last != _key(0)) await prefs.setString(_shownKey, _key(0));
      return (log, due);
    } catch (_) {
      return (log, false);
    }
  }

  /// Entered yields lead the card: in Settings always, on Today once they
  /// teach the forecast ([YesterdayCard._needsMore]).
  bool _showsWatchdog(YieldLog log) =>
      recentYieldEntered(log, _key(0)) &&
      (widget.alwaysEntry || !YesterdayCard._needsMore(log, widget.settings));

  static String _key(int dayOffset) {
    final now = placeNow();
    return isoDay(DateTime(now.year, now.month, now.day + dayOffset));
  }

  Future<void> _answer(double factor) async {
    final settings = widget.settings;
    // Once a day: a quick second tap must not move the forecast again.
    if (settings.calibrationAnsweredDay == _key(0)) return;
    final before = settings.computedCalibration();
    // GROUP-P (angle 158): what a mis-tap takes back.
    final oldCalibration = settings.calibration;
    final oldDay = settings.calibrationAnsweredDay;
    // GROUP-X (angle 231): from what the earlier answers still count for
    // today ([Settings.answerCalibration]), not from a value that faded.
    settings.calibration =
        (settings.answerCalibration() * factor).clamp(0.6, 1.2);
    settings.calibrationAnsweredDay = _key(0);
    setState(() {}); // the question goes at once
    final onChanged = widget.onChanged;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await settings.save();
    } catch (e) {
      // Not kept: the old values back, the question returns, and a word.
      settings.calibration = oldCalibration;
      settings.calibrationAnsweredDay = oldDay;
      await logError('calibration.save', e, typeOnly: true);
      if (mounted) {
        setState(() {});
        _notSaved(context, messenger);
      }
      onChanged();
      return;
    }
    // Only say "it adjusts" when it really did (not at the clamp).
    // Group I (angle 81): else a word of thanks that the forecast stays,
    // so "Klopte" does not make the question vanish without a word.
    if (mounted) {
      final said = settings.computedCalibration() != before
          ? S.bedanktKalibratie
          : S.bedanktKlopte;
      // VoiceOver skips a SnackBar, and the card is gone at once.
      announce(context, '$said ${S.ongedaanMaken}.', alsoShown: true);
      messenger.showSnackBar(SnackBar(
          persist: keepBar(context),
          // Group C, angle 25: ten seconds for an undo, not four.
          duration: const Duration(seconds: 10),
          content: Text(said),
          // GROUP-P (angle 158): a shaky finger on "Te zonnig" moved the
          // forecast 5 % with no way back (the question was gone for the
          // day). One tap restores it and asks again. The card itself is
          // gone by then ([YesterdayCard.due]): Today is told through
          // [onChanged] and the words through the messenger's context.
          action: BarAction(
              label: S.ongedaanMaken,
              onPressed: () async {
                if (settings.calibrationAnsweredDay != _key(0)) return;
                final answered = settings.calibration;
                final answeredDay = settings.calibrationAnsweredDay;
                settings.calibration = oldCalibration;
                settings.calibrationAnsweredDay = oldDay;
                if (mounted) setState(() {});
                try {
                  await settings.save();
                } catch (e) {
                  settings.calibration = answered;
                  settings.calibrationAnsweredDay = answeredDay;
                  await logError('calibration.save', e, typeOnly: true);
                  if (mounted) setState(() {});
                  if (messenger.mounted) {
                    _notSaved(messenger.context, messenger);
                  }
                  onChanged();
                  return;
                }
                if (messenger.mounted) {
                  announce(messenger.context, S.ongedaanGemaakt);
                }
                onChanged();
              })));
    }
    widget.onChanged();
  }

  /// The three answers to "Klopte gisteren?" (owner, 9 December 2026:
  /// the wrapped buttons sat cramped). Three equal buttons side by side,
  /// each label on at most two lines and no word broken; when a label
  /// needs more (long words, large text), one full-width button per line,
  /// 8 apart, so no row ends half full.
  Widget _answers(BuildContext context) {
    final answers = [
      (0.95, S.teZonnig),
      (1.0, S.klopte),
      (1.05, S.teSomber),
    ];
    const gap = 8.0;
    const pad = 8.0;
    final style = OutlinedButton.styleFrom(
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: pad, vertical: 8),
        // A two-line label in a pill looks squeezed; soft corners fit both.
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)));
    final textStyle = Theme.of(context).textTheme.labelLarge;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    Widget button((double, String) a) => OutlinedButton(
        style: style,
        onPressed: () => _answer(a.$1),
        child: Text(a.$2, textAlign: TextAlign.center));
    double width(String text, [double max = double.infinity]) {
      final painter = TextPainter(
          text: TextSpan(text: text, style: textStyle),
          textDirection: direction,
          textScaler: scaler)
        ..layout(maxWidth: max);
      final w = painter.width;
      painter.dispose();
      return w;
    }

    int lines(String text, double max) {
      final painter = TextPainter(
          text: TextSpan(text: text, style: textStyle),
          textDirection: direction,
          textScaler: scaler)
        ..layout(maxWidth: max);
      final n = painter.computeLineMetrics().length;
      painter.dispose();
      return n;
    }

    return LayoutBuilder(builder: (context, box) {
      final room = (box.maxWidth - 2 * gap) / 3 - 2 * pad - 2;
      final fits = room > 0 &&
          answers.every((a) =>
              a.$2.split(' ').every((word) => width(word) <= room) &&
              lines(a.$2, room) <= 2);
      if (fits) {
        return IntrinsicHeight(
          child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < answers.length; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  Expanded(child: button(answers[i])),
                ],
              ]),
        );
      }
      return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < answers.length; i++) ...[
              if (i > 0) const SizedBox(height: gap),
              button(answers[i]),
            ],
          ]);
    });
  }

  /// "Klopte gisteren?": three answers and the precise way.
  Widget _question(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ..._compareLine(context),
            SectionHeading(child: Text(S.kloptGisteren, style: theme.textTheme.titleSmall)),
            ..._expectedLine(context),
            const SizedBox(height: 12),
            _answers(context),
            ..._answerEffect(context),
            const SizedBox(height: 4),
            // R3-D (review 6, §3.15): the precise way at most once a
            // month; else only the three answers. Whoever entered a yield
            // before has the inverter's app: always.
            if (_link || (_log?.actual.isNotEmpty ?? false))
              TextButton(
                style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    alignment: AlignmentDirectional.centerStart),
                onPressed: _enterYield,
                child: Text(S.weetJePrecies),
              )
            else
              const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  /// What the answers changed so far ([answerLine]), and once they keep
  /// saying "too sunny", the help page about panels that yield too little.
  List<Widget> _answerEffect(BuildContext context) {
    final line = answerLine(widget.settings);
    if (line == null) return const [];
    return [
      const SizedBox(height: 8),
      Text(line,
          key: const ValueKey('antwoord_factor'),
          style: Theme.of(context).textTheme.bodySmall),
      if (answersSayLow(widget.settings)) _lowYieldHelp(context),
    ];
  }

  Widget _lowYieldHelp(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const ValueKey('waakhond_hulp'),
          style: startEdgeLink(),
          icon: const AppIcon(Icons.help_outline),
          label: Text(faqLowYieldQuestion()),
          onPressed: () => openLowYieldHelp(context, widget.settings.country),
        ),
      );

  /// FLAGS agent (backlog V1): the line about yesterday where the card
  /// has [YesterdayCard.compare]; nothing elsewhere.
  /// c5pkg3 (concurrentie p4): from what the app really expected
  /// ([YieldLog.shown]; a day before the update has none, so no line).
  /// On Today ([YesterdayCard.alwaysEntry] off) only with a real yield for
  /// yesterday: no "weet de app niet" that nags most users; in Settings
  /// both forms, right above the way to enter the kWh.
  List<Widget> _compareLine(BuildContext context) {
    final log = _log;
    if (!widget.compare || log == null) return const [];
    final actual = log.yieldOf(_key(-1));
    if (actual == null && !widget.alwaysEntry) return const [];
    final line =
        yesterdayCompareLine(expected: log.shown[_key(-1)], actual: actual);
    if (line == null) return const [];
    return [
      Text(line,
          key: const ValueKey('gisteren_vergeleken'),
          style: Theme.of(context).textTheme.bodyMedium),
      const SizedBox(height: 8),
    ];
  }

  /// On Today, under "Klopte gisteren?": what the app expected yesterday
  /// ([YieldLog.shown]), so the answer is not a guess. Nothing without
  /// that figure, and nothing in Settings ([_compareLine] there).
  List<Widget> _expectedLine(BuildContext context) {
    final log = _log;
    if (!widget.compare || widget.alwaysEntry || log == null) {
      return const [];
    }
    final shown = log.shown[_key(-1)];
    if (shown == null) return const [];
    return [
      const SizedBox(height: 4),
      Text(S.gisterenVerwachtte(S.approxKwh(kwhText(shown))),
          key: const ValueKey('gisteren_verwachtte'),
          style: Theme.of(context).textTheme.bodyMedium),
    ];
  }

  Future<void> _enterYield() async {
    if (!await enterYesterdayYield(context, widget.settings)) return;
    _reload();
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final log = _log;
    if (log == null) return const SizedBox.shrink();
    // Yields entered long ago only: the question again when due, else
    // the watchdog ([recentYieldEntered]).
    final old = log.yieldDays.isNotEmpty;
    if (!_showsWatchdog(log)) {
      // r5-b (review 5, §5.4): not in the first week, and not about a day
      // the app expected little from (below [yesterdayMinKwh]: nothing
      // to check there).
      final expected = log.expected[_key(-1)];
      final ask = _due &&
          !widget.firstWeek &&
          !(expected != null &&
              expected < yesterdayMinKwh(widget.settings));
      // Answered today: nothing more to ask, only the quiet way in to
      // yesterday's kWh. No plan for yesterday: the same.
      if (ask &&
          !widget.settings.yieldThrottled &&
          widget.settings.calibrationAnsweredDay != _key(0) &&
          log.expected.containsKey(_key(-1))) {
        if (_link) _linkSeen();
        // 12 below, as every card of Today: the trial's card touched it.
        return Padding(
            padding: EdgeInsets.only(bottom: widget.alwaysEntry ? 0 : 12),
            child: _question(context));
      }
      if (old) return _watchdog(context, log);
      // Not every day (review 4, nr. 18): weekly, or after a run.
      // update 4 (a50 #35): in Settings the way in to the kWh stays.
      if (!ask && !widget.alwaysEntry) return const SizedBox.shrink();
      // R3-D (review 6, §3.15): at most once a month, with a way to
      // switch it off for good.
      if (!_link) return const SizedBox.shrink();
      _linkSeen();
      // c5pkg3 (concurrentie p4, step 2a): in Settings the line about
      // yesterday sits right above the way to enter its kWh.
      final compare = [
        ..._compareLine(context),
        if (widget.alwaysEntry) ..._answerEffect(context),
      ];
      return Card(
        key: const ValueKey('opbrengst_regel'),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (compare.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: compare),
              ),
            ListTile(
              // Three lines of text stood 8 from the card's edge, less
              // than in every other card.
              minVerticalPadding: 12,
              // P015-5: with large text the sentence gets the room of the
              // decorative icon; the chevron stays (it opens something).
              leading: MediaQuery.textScalerOf(context).scale(1) > 1.3
                  ? null
                  : const AppIcon(Icons.edit_note),
              title: Text(S.opbrengstLink),
              trailing: const AppIcon(Icons.chevron_right),
              onTap: _enterYield,
            ),
            if (!widget.alwaysEntry)
              Padding(
                padding:
                    const EdgeInsetsDirectional.only(start: 8, bottom: 4),
                child: TextButton(
                    key: const ValueKey('opbrengst_niet_voor_mij'),
                    onPressed: _linkOff,
                    child: Text(S.nietVoorMij)),
              ),
          ],
        ),
      );
    }
    return _watchdog(context, log);
  }

  /// The yield watchdog with what the entered days taught.
  Widget _watchdog(BuildContext context, YieldLog log) {
    // Group D (angles 31, 33): the floor by the roof's size, and the
    // days under snow left out.
    final status = watchdogStatus(log,
        today: placeNow(),
        ratedKw: widget.settings.toPvSystem().ratedAcKw,
        skipDays: widget.settings.snowDays);
    // What the entered days changed in the forecast.
    final days = widget.settings.yieldFactorDays;
    final learned = learnedLine(widget.settings, days,
        measured: log.measured.isNotEmpty);
    // c5pkg3 (concurrentie p4, step 3): the margin from the user's own
    // days, where the card compares (Settings; Today with the switch).
    final margin = widget.compare ? marginLine(widget.settings, log) : null;
    final c = SunColors.of(context);
    final (icon, color, text) = switch (status.state) {
      WatchdogState.unknown => (
          Icons.shield_outlined,
          c.cloud,
          // Group V: how far the count is: days entered that expect too
          // little (dark, snow) do not count, and nothing said so.
          status.samples == 0
              ? S.waakhondUnknown
              : S.zinnen(S.waakhondUnknown,
                  S.vWaakhondTeller(status.samples, watchdogMinSamples))
        ),
      // Group V: far above the forecast is no healthy roof but an entry
      // (panels, watts) that does not match it.
      WatchdogState.healthy when status.ratioPct! >= watchdogHighPct => (
          Icons.gpp_maybe,
          c.warn,
          S.vWaakhondHoog(status.ratioPct!)
        ),
      WatchdogState.healthy => (
          Icons.verified_user,
          c.good,
          S.waakhondHealthy(status.ratioPct!)
        ),
      // P014-1: each state its own sign (check, !, ×), not only a colour
      // that deuteranopes can barely tell apart.
      WatchdogState.slightlyLow => (
          Icons.gpp_maybe,
          c.warn,
          S.waakhondSlightlyLow(status.ratioPct!)
        ),
      WatchdogState.check => (
          Icons.gpp_bad,
          c.bad,
          S.waakhondCheck(status.ratioPct!)
        ),
    };
    return Card(
      child: Padding(
        // Alignment round (30 Nov 2026): 16 at the sides, as the other
        // cards (the text started 4 dp further out than in the card above).
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppIcon(icon, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: SectionHeading(child: Text(S.waakhond,
                      style: Theme.of(context).textTheme.titleSmall)),
                ),
                IconButton(
                  icon: const AppIcon(Icons.info_outline),
                  tooltip: S.waakhondUitlegTitel,
                  onPressed: () => showDialog<void>(
                    context: context,
                    animationStyle: stillDialogStyle(context),
                    builder: (context) => AlertDialog(
                      title: WholeWordsText(S.waakhondUitlegTitel, maxWidth: dialogTitleWidth(context)),
                      content: SingleChildScrollView(
                          child: FirstThenMore(widget.settings.learnFromDevice
                              ? '${S.waakhondUitleg}\n\n${S.ilWaakhond(S.ilTitel)}'
                              : S.waakhondUitleg)),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(S.begrepen),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ..._compareLine(context),
            Text(text, style: Theme.of(context).textTheme.bodySmall),
            if (learned != null) ...[
              const SizedBox(height: 4),
              Text(learned, style: Theme.of(context).textTheme.bodySmall),
            ] else if (answerLine(widget.settings) case final line?) ...[
              const SizedBox(height: 4),
              Text(line,
                  key: const ValueKey('antwoord_factor'),
                  style: Theme.of(context).textTheme.bodySmall),
            ],
            if (margin != null) ...[
              const SizedBox(height: 4),
              Text(margin,
                  key: const ValueKey('marge_eigen_dagen'),
                  style: Theme.of(context).textTheme.bodySmall),
            ],
            // Group V: with a feed-in limit the forecast is the roof's, the
            // meter's yield what the limit let through.
            if (widget.settings.exportLimitW != null &&
                (status.state == WatchdogState.slightlyLow ||
                    status.state == WatchdogState.check)) ...[
              const SizedBox(height: 4),
              Text(S.vWaakhondGrens,
                  key: const ValueKey('waakhond_grens'),
                  style: Theme.of(context).textTheme.bodySmall),
            ],
            // Panels that lag: what to look at, in the help pages.
            if (status.state == WatchdogState.slightlyLow ||
                status.state == WatchdogState.check)
              _lowYieldHelp(context),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _enterYield,
                child: Text(S.voerOpbrengstIn),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The help page "Mijn panelen leveren te weinig".
void openLowYieldHelp(BuildContext context, Country country) =>
    Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) =>
            FaqScreen(country: country, query: faqLowYieldQuestion())));

/// Invites the user once to put the widget on the home screen, using the
/// launcher's own dialog. Hidden when already placed, unsupported or
/// dismissed.
class PinWidgetCard extends StatefulWidget {
  const PinWidgetCard({super.key});

  /// Whether the card shows (r5-g, card_budget.dart): the launcher can
  /// take the widget (or the user can add it by hand), not dismissed.
  static Future<bool> due() async {
    final status = await widgetPinStatus();
    if (status != WidgetPinStatus.available &&
        status != WidgetPinStatus.manual) {
      return false;
    }
    return !(await SharedPreferencesAsync()
            .getBool(_PinWidgetCardState._dismissedKey) ??
        false);
  }

  @override
  State<PinWidgetCard> createState() => _PinWidgetCardState();
}

class _PinWidgetCardState extends State<PinWidgetCard> {
  static const _dismissedKey = 'widget_pin_hint_dismissed';
  bool _show = false;

  /// iOS: no button, the card says how to add it by hand.
  bool _manual = false;

  /// X8 (ronde 5): back in the app after placing the widget by hand (on
  /// iOS the only way, the steps on this card), the card goes at once,
  /// not only at the next start of Today.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _recheck);
    _check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _recheck() async {
    if (!_show) return;
    final status = await widgetPinStatus();
    if (status == WidgetPinStatus.placed && mounted) {
      setState(() => _show = false);
    }
  }

  Future<void> _check() async {
    final status = await widgetPinStatus();
    if (status != WidgetPinStatus.available &&
        status != WidgetPinStatus.manual) {
      return;
    }
    final dismissed =
        await SharedPreferencesAsync().getBool(_dismissedKey) ?? false;
    if (!dismissed && mounted) {
      setState(() {
        _show = true;
        _manual = status == WidgetPinStatus.manual;
      });
    }
  }

  Future<void> _dismiss() async {
    setState(() => _show = false);
    await SharedPreferencesAsync().setBool(_dismissedKey, true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          // Alignment round (30 Nov 2026): 16 at the sides, as the other
          // cards (the text started 4 dp further out than in the card above).
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppIcon(Icons.widgets_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SectionHeading(child: Text(S.widgetPinTitel,
                        style: Theme.of(context).textTheme.titleSmall)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(S.widgetPinUitleg,
                  style: Theme.of(context).textTheme.bodySmall),
              if (_manual) ...[
                const SizedBox(height: 4),
                Text(S.widgetPinUitlegIos,
                    style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                      onPressed: _dismiss, child: Text(S.begrepen)),
                ),
              ] else ...[
              // Room between the text and the buttons (owner, 8 November:
              // "Widget toevoegen" touched the text).
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    // P047-2: it says what it does: the card does not
                    // come back ("Niet nu" promised a later that never
                    // came). The widget stays findable in Settings, App.
                    TextButton(
                        onPressed: _dismiss, child: Text(S.nietMeerTonen)),
                    FilledButton.tonal(
                      style: tonalButtonStyle(context),
                      onPressed: () async {
                        final asked = await requestPinWidget();
                        // The launcher can refuse: then say how by hand,
                        // instead of a silent goodbye.
                        if (!asked && context.mounted) {
                          // Group J (v2): said on iPhone too (VoiceOver skips the bar).
                          announce(context, S.widgetHandmatig,
                              alsoShown: true);
                          // Ronde 7, groep AN (AN5): steps to follow by
                          // hand stay, as the same text does in Settings
                          // (lux-4): with TalkBack or VoiceOver ten
                          // seconds were not enough to reach and read it.
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                  persist: keepBar(context),
                                  duration: const Duration(seconds: 10),
                                  content: Text(S.widgetHandmatig)));
                        }
                        // P047-2: the launcher's dialog opened, which is
                        // not yet a placed widget ("Annuleren" there). Gone
                        // for now; once placed, [PinWidgetCard.due] keeps
                        // it away. Only a refusal ends it for good.
                        if (asked) {
                          if (mounted) setState(() => _show = false);
                        } else {
                          await _dismiss();
                        }
                      },
                      child: Text(S.widgetPinKnop),
                    ),
                  ],
                ),
              ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// How many days back a yield can be entered, corrected or taken out.
const kYieldBackDays = 7;

/// What the yield dialog gives back: the [day], its [kwh] (null: taken
/// out), and whether the panels lay under [snow] that day.
typedef _YieldEntry = ({DateTime day, double? kwh, bool snow});

/// "Voer opbrengst in": the day's kWh. Its own state, so the text
/// field's controller is disposed once the dialog has gone.
class _YieldDialog extends StatefulWidget {
  /// The day it opens with; the days before it are a tap away.
  final DateTime yesterday;

  /// The kWh kept per day, and what the app expected.
  final YieldLog log;

  /// The roof's kW: a day gives at most ten times that.
  final double ratedKw;

  /// A low day says nothing here ([Settings.yieldThrottled]).
  final bool lowIsNormal;
  const _YieldDialog(
      {required this.yesterday,
      required this.log,
      required this.ratedKw,
      required this.lowIsNormal});

  @override
  State<_YieldDialog> createState() => _YieldDialogState();
}

class _YieldDialogState extends State<_YieldDialog> {
  /// Days before [_YieldDialog.yesterday].
  int back = 0;

  DateTime _day(int back) => DateTime(widget.yesterday.year,
      widget.yesterday.month, widget.yesterday.day - back);
  DateTime get day => _day(back);
  double? get kept => widget.log.actual[isoDay(day)];

  /// What the app expected that day, when that is enough to compare with.
  double? get expected {
    final x = widget.log.shown[isoDay(day)] ?? widget.log.expected[isoDay(day)];
    return x != null && x >= minComparableDayKwh(widget.ratedKw) ? x : null;
  }

  late final controller = TextEditingController(text: _written(kept));
  String? error;

  /// The number is far from what was expected: asked once.
  String? doubt;
  bool doubtLow = false;
  bool typed = false;

  static String _written(double? kwh) => kwh == null
      ? ''
      : S
          .decimalShort(kwh, digits: (kwh * 10) % 1 == 0 ? 1 : 2)
          .replaceAll('\u066b', ',');

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _go(int to) {
    setState(() {
      back = to;
      error = doubt = null;
      // A number already typed goes along to the day it is for.
      if (!typed) controller.text = _written(kept);
    });
    announce(context, S.datumMetDag(day));
  }

  @override
  Widget build(BuildContext context) {
    // Not a number (or not a day's yield): say so and stay open.
    void save({bool snow = false}) {
      final v = parseDayKwh(controller.text, max: double.infinity);
      // A number, but more than the panels can give in a day (often Wh
      // typed as kWh): say that, not "Vul een getal in".
      final tooHigh = v != null &&
          v > 0 &&
          (v > YieldLog.maxDayKwh || v > widget.ratedKw * 10);
      if (v == null || tooHigh) {
        final e = tooHigh ? S.opbrengstTeHoog : S.opbrengstFout;
        setState(() {
          error = e;
          doubt = null;
        });
        // Heard on both platforms: the error sits only under the field.
        announce(context, e);
        return;
      }
      final x = expected;
      final low = x != null && v < x;
      if (doubt == null &&
          x != null &&
          unlikelyYield(v, x) &&
          !(low && widget.lowIsNormal)) {
        final q = S.opbrengstKlopt(S.approxKwh(kwhText(x)), S.opslaan);
        setState(() {
          doubt = q;
          doubtLow = low;
        });
        announce(context, q);
        return;
      }
      Navigator.pop<_YieldEntry>(context, (day: day, kwh: v, snow: snow));
    }

    Widget step(int to, IconData icon) => IconButton(
          key: ValueKey(to > back ? 'opbrengst_eerder' : 'opbrengst_later'),
          icon: AppIcon(icon),
          tooltip: to < 0 || to >= kYieldBackDays
              ? null
              : S.datumMetDag(_day(to)),
          onPressed: to < 0 || to >= kYieldBackDays ? null : () => _go(to),
        );

    return AlertDialog(
      // Scrolls above the keyboard, also with large fonts.
      scrollable: true,
      title: WholeWords(
          child: Text(back == 0 ? S.voerOpbrengstIn : S.opbrengstTitelDag)),
      // The question as text, not as the field's label: a label is one
      // line and was cut off.
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The day, with the days before it: a wrong number of last week
          // can be put right, and a few days entered at once.
          Row(children: [
            step(back + 1, Icons.chevron_left),
            Expanded(
                child: Text(S.datumMetDag(day),
                    key: const ValueKey('opbrengst_dag'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleSmall)),
            step(back - 1, Icons.chevron_right),
          ]),
          const SizedBox(height: 8),
          Text(back == 0 ? S.opbrengstVraag : S.opbrengstVraagDag),
          const SizedBox(height: 12),
          TextField(
            textInputAction: TextInputAction.done,
            // The number pad has no return key on iOS, and Flutter does not
            // close the keyboard on a tap beside a field on phones: do so here.
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            controller: controller,
            autofocus: true,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [latinDigitsFormatter],
            onChanged: (_) {
              typed = true;
              if (error != null || doubt != null) {
                setState(() => error = doubt = null);
              }
            },
            onSubmitted: (_) => save(),
            decoration: InputDecoration(
                labelText: back == 0 ? S.opbrengstVeld : S.datumMetDag(day),
                suffixText: 'kWh',
                errorText: error),
          ),
          if (doubt case final q?) ...[
            const SizedBox(height: 12),
            Text(q, key: const ValueKey('opbrengst_klopt')),
            // Snow explains a day like this: kept, but not learned from.
            if (doubtLow && !widget.lowIsNormal)
              TextButton.icon(
                key: const ValueKey('opbrengst_sneeuw'),
                style: startEdgeLink(),
                icon: const AppIcon(Icons.ac_unit),
                label: Text(S.sneeuwKeuze),
                onPressed: () => save(snow: true),
              ),
          ],
        ],
      ),
      actions: [
        if (kept != null)
          TextButton(
              key: const ValueKey('opbrengst_wissen'),
              onPressed: () => Navigator.pop<_YieldEntry>(
                  context, (day: day, kwh: null, snow: false)),
              child: Text(S.tariefWissen)),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(S.annuleren)),
        FilledButton(
          onPressed: save,
          child: Text(S.opslaan),
        ),
      ],
    );
  }
}

/// Accessibility review: the sun icon in the light theme in its darker
/// rim colour (3.5:1 on white, WCAG 1.4.11); the amber itself is 2.1:1.
Color _sunIcon(BuildContext context) {
  final c = SunColors.of(context);
  return c.sunEdge ?? c.sun;
}
