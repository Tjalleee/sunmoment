import 'package:flutter/material.dart';

import '../config.dart'
    show
        deviceLinkOn,
        exportYearMoneyEnabled,
        kBatteryCheck,
        lastMonthOverviewEnabled,
        measuredSavingsEnabled;
import '../core/contract_check.dart';
import '../core/place_clock.dart';
import '../core/sun_gain.dart'
    show kOrdinaryFromHour, kOrdinaryUntilHour; // fixer 47
import '../core/season.dart' show monthSunShares, windowSunShare; // c5pkg4
import '../core/price_advice.dart'
    show PriceHour, allInCurrencies, allInMean, rankHours;
import '../core/sun_week.dart';
import '../data/earn_back.dart'
    show HourlyWorth, hourlyKeptHere, sunMoneyByYear;
import '../data/log_damage.dart';
import '../data/measured_log.dart';
import '../data/countries.dart';
import '../data/day_prices.dart';
import '../data/prices_reminder.dart';
import '../data/savings.dart';
import '../data/settings.dart';
import '../data/own_price.dart' show ownPriceActive;
import '../data/shift_log.dart';
import '../data/sun_log.dart';
import '../l10n/strings.dart';
import 'calm_column.dart';
import 'settings/price_change.dart' show canTakeNewPrice, takeNewPrice;
import 'settings_screen.dart';
import 'balcony_trial.dart';
import 'contract_fields.dart'
    show AllInFormulaScreen, ExportedKwhField, perKwhMoney;
import 'content_width.dart';
import 'counted_list.dart';
import 'setup_fields.dart'
    show
        LabelAbove,
        OwnAmountKind,
        OwnTariffAmount,
        UnitSuffix,
        ownTariffAmount,
        priceUnitOf,
        unitLtr;
import 'kwh_info.dart';
import 'whole_words.dart';
import 'why_sheet.dart';
import 'why_text.dart';
import 'today/extras.dart' show enterYesterdayYield;
import 'today/tariff_day.dart'
    show missingHourlyPricesNote, trivialMoney; // u1price (S5)
import 'latin_digits.dart';
import 'month_history_screen.dart';
import 'app_icon.dart';
import 'battery_check_card.dart';
import 'today/today_model.dart' show DayData;
import 'theme.dart' show kExpandCurve, kExpandDuration;

/// About [kwh], as the app writes it: one decimal below 10 kWh.
///
/// GROUP-X (angle 238): what rounds up to 10 (9.96) is written whole, as
/// 10 is ("10", it was "10,0"), the way [moneyText] writes amounts.
String kwhText(double kwh) => S.decimal(kwh, digits: kwh < 9.95 ? 1 : 0);

/// An estimated amount: cents below 10 units, whole units above (none for
/// a currency without cents in daily use). Null when it rounds to nothing.
/// A currency with three decimals (the Kuwaiti dinar) keeps its three; an
/// amount that rounds up to 10 (9.996) is written whole, as 10 is.
String? moneyText(String iso, double amount) {
  if (!amount.isFinite) return null;
  final own = currencyDecimals(iso);
  final cents = own > 2 ? own : 2;
  final whole = own == 0 ||
      amount >= 10 ||
      double.parse(amount.toStringAsFixed(cents)) >= 10;
  final digits = whole ? 0 : cents;
  var half = 0.5;
  for (var i = 0; i < digits; i++) {
    half /= 10;
  }
  if (amount < half) return null;
  return S.moneyEstimate(iso, amount, digits: digits);
}

/// Update 4 (u4money, a50 #23): the last year before [today]'s with own
/// sun kWh in [byYear] in which the household still netted (the gap of
/// that year's last day has a later [SavingsGap.fromYear]), and whether
/// its feed-in costs counted then; null when there is none, or that year
/// is kept from before a move ([Settings.frozenWorth]).
({int year, bool costs})? nettedYearBefore(
    Settings s, Map<int, double> byYear, DateTime today) {
  ({int year, bool costs})? last;
  for (final y in byYear.keys.toList()..sort()) {
    if (y >= today.year || !(byYear[y]! > 0)) continue;
    if (s.frozenWorth.containsKey(y)) continue;
    final g = s.savingsAt(DateTime(y, 12, 31, 12)).gap;
    final from = g?.fromYear;
    if (g != null && from != null && y < from) {
      last = (year: y, costs: g.whileNetting != null);
    }
  }
  return last;
}

/// What [kwh] on the own sun is worth now with [choice], as a money text;
/// null without an amount, or while the household still nets without
/// feed-in costs ([worthNow]).
String? moneyNow(SavingsChoice choice, double kwh, DateTime today) {
  final g = choice.gap;
  final v = worthNow(choice, kwh, today);
  if (g == null || v == null) return null;
  return moneyText(g.currency, v);
}

/// The two amounts of "Past je contract bij je?" as the card writes them,
/// and whether they count as about the same (no verdict then).
@visibleForTesting
({String own, String one, bool same}) contractCheckTexts(ContractCheck c) {
  // Group W (round 5): an amount that rounds to nothing as zero with
  // the cents the other one has ("€0,00" beside "€0,04", not "€0").
  final zero = S.moneyEstimate(c.currency, 0,
      digits: currencyDecimals(c.currency) == 0 ? 0 : 2);
  var own = moneyText(c.currency, c.own) ?? zero;
  var one = moneyText(c.currency, c.single) ?? zero;
  // Two different amounts that round to the same text ("€12" and "€12"
  // with "one price was cheaper"): then with cents, so the line is true.
  if (own == one && c.own != c.single && currencyDecimals(c.currency) > 0) {
    own = S.moneyEstimate(c.currency, c.own, digits: 2);
    one = S.moneyEstimate(c.currency, c.single, digits: 2);
  }
  // Still the same text (a currency without cents, "¥312" twice), or a
  // difference too small to mean anything: about the same, no verdict.
  final same = own == one || c.aboutEqual;
  return (own: own, one: one, same: same);
}

/// "Op eigen zon": this week, this month and since the start, in kWh,
/// with money where the app knows it ([Settings.savings]). Netting
/// households see the kWh and, with a known end, what they are worth
/// after it; without an amount the tariff is one tap away.
class SavingsScreen extends StatefulWidget {
  final Settings settings;
  final SunLog log;

  /// Linked with housemates: week and month count their runs too.
  final bool together;

  /// Afgewezen-A: Today's days, for the battery check (none: no check).
  final List<DayData> days;

  /// Group BR: the full version is closed, so no run can be noted.
  final bool locked;
  const SavingsScreen(
      {super.key,
      required this.settings,
      required this.log,
      this.together = false,
      this.days = const [],
      this.locked = false});

  @override
  State<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends State<SavingsScreen> {
  /// Runs in the cheap hours and tips done (data/shift_log.dart).
  final Future<ShiftLog> _shift = ShiftLog.load();

  @override
  void initState() {
    super.initState();
    // Update 1, C22 (u1money): paid per hour for export, each year's
    // kWh count at the figure kept for that year.
    if (widget.settings.exportHourlyHere) {
      HourlyWorth.load().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  /// "Goedkope uren en tips": this week, this month, since the start; one
  /// figure each (money only when every entry has it).
  List<Widget> _shiftPart(ShiftLog log, ThemeData theme, TextStyle? muted,
      {bool sunMonths = false}) {
    final s = widget.settings;
    final today = placeNow();
    final cur = s.currency;
    final week = log.week(today, cur);
    final month = log.month(today, cur);
    final life = log.life(cur);
    if (life.runs == 0) return const [];
    Widget period(Key key, String title, ShiftTotal t,
        {bool life = false, bool weekLine = false}) {
      // u1price (S5): the same floor as Today ([trivialMoney]).
      final m = !trivialMoney(cur, t.money) && cur != null
          ? moneyText(cur, t.money!)
          : null;
      // One run from before the price was filled in hid the money of every
      // later one for good.
      final known = m == null && cur != null && !trivialMoney(cur, t.knownMoney)
          ? moneyText(cur, t.knownMoney!)
          : null;
      final text = m != null ? S.maandBespaard(m) : S.approxKwh(kwhText(t.kwh));
      return Card(
        key: key,
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(title,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600))),
              if (weekLine && t.runs > 0) ...[
                const SizedBox(height: 4),
                Text(S.goedkoopWeek(t.runs),
                    style: theme.textTheme.bodyMedium),
              ],
              if (!life && t.tips > 0) ...[
                const SizedBox(height: 4),
                Text(S.tipsAantal(t.tips), style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: 4),
              Row(children: [
                Flexible(
                  // Fixer 46 (r120): the amount a step larger than the
                  // title, so it stands out (size only).
                  child: Text(text,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ),
                // How it is counted (design §0b).
                if (m != null)
                  SumInfoButton(
                      key: ValueKey('som_${(key as ValueKey<String>).value}'),
                      why: () => Why(
                            title: S.zoRekenenWe,
                            lines: [
                              WhyLine(text, strong: true),
                              WhyLine(S.somGoedkoopBeurt),
                              if (t.tips > 0) WhyLine(S.somTip),
                              WhyLine(priceComparison(s)),
                              WhyLine(S.somAlleenGemarkeerd(
                                  S.gedaan, S.timerGezet)),
                              // Fixer 47 (review 122): a tip is counted
                              // on „Doe ik”, not on those two buttons.
                              if (t.tips > 0) WhyLine(S.somTipDoeIk(S.doeIk)),
                            ],
                            sources: [
                              if (s.tariffSchedule case final ts?)
                                ...tariffSources(ts),
                            ],
                          )),
              ]),
              if (known != null) ...[
                const SizedBox(height: 4),
                Text(S.bespaardBekend(known),
                    key: ValueKey(
                        'bekend_${(key as ValueKey<String>).value}'),
                    style: theme.textTheme.bodyMedium),
              ],
            ],
          ),
        ),
      );
    }

    return [
      Padding(
        // Spacing standard (21 Nov 2026): a section title, 24 above and
        // 8 below; 0 above where it is the first thing on the screen
        // (no panels: the own-sun part is not there).
        padding: EdgeInsets.only(top: s.hasPanels ? 24 : 0, bottom: 8),
        child: Semantics(
            header: true,
            child: Text(S.goedkoopTitel, style: theme.textTheme.titleMedium)),
      ),
      if (!week.isEmpty)
        period(const ValueKey('dal_week'), S.dezeWeek, week, weekLine: true),
      // Review 6, §5.5 (R3-A): a wrong tap of the last days can go out.
      CountedList(
          // Animation implementer 5: keyed, so the list keeps its place
          // (and stays open) when the week card above it comes or goes.
          key: const ValueKey('telde_mee_dal_lijst'),
          keyName: 'telde_mee_dal',
          items: countedShiftRuns(log, today),
          kwhText: kwhText,
          onChanged: () {
            if (mounted) setState(() {});
          }),
      if (!month.isEmpty)
        period(const ValueKey('dal_maand'), S.dezeMaand, month),
      period(const ValueKey('dal_begin'), S.sindsBegin, life, life: true),
      // Without panels only: with them the button in the own-sun part
      // opens the same screen, unless that part has no two months.
      if (log.monthHistory() case final cheap
          when cheap.months.length > 1 && !sunMonths)
        _fillButton(const ValueKey('dal_per_maand'),
            Icons.calendar_month_outlined, S.perMaand, () async {
          await Navigator.of(context).push<void>(MaterialPageRoute(
              builder: (_) => MonthHistoryScreen(cheap: cheap)));
        }),
      if (contractCheck(s, log, today) case final ContractCheck c)
        _contractCard(c, theme, muted)
      // Not enough runs yet: say how many, so the card's absence is not
      // a riddle (review: "nog x/3 beurten").
      else if (contractCheck(s, log, today, minRuns: 0)
          case final ContractCheck c)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(S.contractCheckNogNiet(c.runs, contractCheckMinRuns),
              key: const ValueKey('contract_check_nog'), style: muted),
        )
      // Round C1 (A8): a contract the check cannot count says so.
      else if (contractCheckCannot(s))
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(S.contractCheckKanNiet,
              key: const ValueKey('contract_check_kan_niet'), style: muted),
        ),
      // 8 Dec 2026: own cheap hours, with panels: the export part of
      // "Past je contract bij je?" one tap away (no new card).
      if (_exportOnlyHere) _exportCompareButton(),
      Text(
          s.habit == null
              ? S.goedkoopUitleg
              : S.goedkoopUitlegGewoonte(
                  '${_hh(s.habit!.fromHour)}–${_hh(s.habit!.toHour)}'),
          key: const ValueKey('dal_uitleg'),
          style: muted),
      // What kWh is, once (with panels: above, in the own-sun part).
      if (!s.hasPanels) KwhInfoLink(washerRunKwh: s.washerRunKwh),
    ];
  }

  static String _hh(int h) => clockHour(h);

  /// 8 Dec 2026: a home with own cheap hours ([compareKindFor] null) that
  /// has the export part of "Past je contract bij je?"
  /// ([showsExportCompare]); the others reach it in [ContractCompareCard].
  bool get _exportOnlyHere =>
      compareKindFor(widget.settings) == null &&
      showsExportCompare(widget.settings);

  /// "Teruglevering vergelijken": opens the export part.
  Widget _exportCompareButton() => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey('terug_vergelijk_open'),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            icon: const AppIcon(Icons.compare_arrows),
            label: Text(S.contractKijkTerugOpen),
            onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                    builder: (_) => ContractCompareScreen(
                        settings: widget.settings, toExport: true))),
          ),
        ),
      );

  /// "Past je contract bij je?": last month's runs with the own cheap
  /// hours and with one price; which was cheaper; for which appliances.
  Widget _contractCard(ContractCheck c, ThemeData theme, TextStyle? muted) {
    final (:own, :one, :same) = contractCheckTexts(c);
    return Card(
      key: const ValueKey('contract_check'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        // Spacing standard (21 Nov 2026): the title row holds the 48 dp
        // (i), which adds 14 above the title; 2 + 14 reads as 16.
        padding: EdgeInsets.fromLTRB(16, c.kwh > 0 ? 2 : 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(S.contractCheckTitel,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ),
              ),
              // The two sums behind the amounts (design §0b).
              if (c.kwh > 0)
                SumInfoButton(
                    key: const ValueKey('som_contract'),
                    why: () => Why(
                          title: S.zoRekenenWe,
                          lines: [
                            WhyLine(S.somMetUren(ltrPart(kwhTimes(c.kwh,
                                c.currency, c.own / c.kwh, c.own)))),
                            WhyLine(S.somMetEenPrijs(ltrPart(kwhTimes(
                                c.kwh, c.currency, c.singlePrice, c.single)))),
                            // Review 975: the scope and the lean towards
                            // the own contract are on the card itself; not
                            // said twice (once for screen readers too).
                            WhyLine(S.somAlleenGemarkeerd(
                                S.gedaan, S.timerGezet)),
                          ],
                          sources: [S.somPrijzenEigen],
                        )),
            ]),
            const SizedBox(height: 4),
            Text(
                c.since == null
                    ? S.contractCheckTekst(c.runs, own, one)
                    : S.contractCheckTekstSinds(
                        c.runs, S.datumKort(c.since!), own, one),
                style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            Text(
                same
                    ? S.vergelijkGelijk
                    : c.singleCheaper
                        ? S.contractCheckNiet
                        : S.contractCheckPast,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(S.contractCheckScope, style: muted),
            // Only the price per kWh: fixed costs a month (standing charge,
            // capacity tariff) are not in this sum (review 975, #1).
            const SizedBox(height: 4),
            Text(S.vergelijkGrens,
                key: const ValueKey('contract_check_grens'), style: muted),
            // Fixer 47 (review 122): the verdict "past" leans on runs the
            // app itself put in these cheap hours; say so on the card, not
            // only in the (i) sheet.
            if (!c.singleCheaper && !same) ...[
              const SizedBox(height: 4),
              Text(S.contractCheckGunstig,
                  key: const ValueKey('contract_check_gunstig'),
                  style: muted),
            ],
            // R3-C (review 6, §7.7, E-19): the car is the largest load
            // that can move, and it is not in this sum.
            // Also without the car's kWh, and when the charger picks its
            // own hours: the car is still not in this sum.
            if (widget.settings.evPhases > 0 || widget.settings.evSelf) ...[
              const SizedBox(height: 4),
              Text(S.contractCheckAuto,
                  key: const ValueKey('contract_check_auto'), style: muted),
            ],
            if (contractCheckNamesBigLoads(widget.settings)) ...[
              const SizedBox(height: 4),
              Text(S.contractCheckGroot,
                  key: const ValueKey('contract_check_groot'), style: muted),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openTariff() async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) =>
            SettingsScreen(settings: widget.settings, openTariff: true)));
    if (mounted) setState(() {});
  }

  // Fixer 46 (r119, r120): the battery size, one tap from the line that
  // asks for it ("Plaats en panelen" open, as Today does).
  Future<void> _openBattery() async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) =>
            SettingsScreen(settings: widget.settings, openBattery: true)));
    if (mounted) setState(() {});
  }

  // Fixer 46: a plain button under a line that asks to fill something in.
  Widget _fillButton(Key key, IconData icon, String label,
          VoidCallback onPressed) =>
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: key,
          style: TextButton.styleFrom(padding: EdgeInsets.zero),
          icon: AppIcon(icon),
          label: Text(label),
          onPressed: onPressed,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final log = widget.log;
    final today = placeNow();
    final ctx = s.planContext();
    double kwhOf(String id) => ctx.sunRunKwh(id, log.foreignKwh);
    // GROUP-X (angle 235): each own run with the kWh it counted when it
    // was logged, so the week, the month and "Sinds je begon" agree after
    // a change of an appliance, the roof or the battery.
    double? usedOf(String e) => log.used[e];
    final week =
        SunWeek.of(log.entries, today, null, ctx, log.foreignKwh, usedOf);
    final weekOwn =
        SunWeek.of(log.own, today, null, ctx, log.foreignKwh, usedOf);
    final month = monthTally(
        log.entries, log.own, today.year, today.month, kwhOf,
        usedOf: usedOf);
    final total = log.lifetimeKwhOr(kwhOf);
    // Nothing counted yet: how a run gets here, and no explanation of
    // figures that are not on the screen.
    final empty = total <= 0 && log.entries.isEmpty;
    // The own runs per month, for "Per maand" and the first run's month.
    final sunMonths = log.monthHistory(kwhOf);
    final firstMonth = sunMonths.complete && sunMonths.months.isNotEmpty
        ? S.eersteBeurt(S.maandMetJaar(
            sunMonths.months.last.month, sunMonths.months.last.year))
        : null;
    // The money counts only what the runs saved over an ordinary moment
    // ([SunLog.savedOf]); the lines keep the own-sun kWh.
    // Core batch (P040-0): the same first day as the runs' week
    // ([SunWeek.of]: Sunday in Hebrew, Saturday in Arabic), so the money
    // and the battery count the same seven days as the runs beside them.
    final monday = weekStartOf(today);
    final nextMonday = DateTime(monday.year, monday.month, monday.day + 7);
    double savedWhere(bool Function(DateTime day) keep) {
      var sum = 0.0;
      for (final e in log.entries.toSet()) {
        final d = DateTime.tryParse(e.split('|').first);
        if (d != null && keep(d)) sum += log.savedOf(e, kwhOf);
      }
      return sum;
    }

    // r5-d: what the runs "uit je batterij" took from the home battery
    // (an estimate with the round trip), one line per period.
    final weekBattery = log.batteryKwhWhere(
        (d) => !d.isBefore(monday) && d.isBefore(nextMonday));
    final monthBattery = log.batteryKwhWhere(
        (d) => d.year == today.year && d.month == today.month);
    List<String> batteryLine(({double kwh, int runs}) b) =>
        b.runs > 0 && b.kwh >= 0.05 ? [S.accuOverzicht(kwhText(b.kwh))] : [];
    final weekSaved = savedWhere(
        (d) => !d.isBefore(monday) && d.isBefore(nextMonday));
    // Cycle 3, group D (angle 40): a week over New Year holds days of two
    // years. In the Netherlands a kWh of 30 December 2026 saved only the
    // feed-in costs, one of 1 January 2027 the whole gap: each part at
    // its own year's value, as "sinds je begon" counts them.
    final weekByYear = monday.year == today.year
        ? null
        : {
            monday.year: savedWhere(
                (d) => !d.isBefore(monday) && d.year == monday.year),
            today.year: savedWhere(
                (d) => d.year == today.year && d.isBefore(nextMonday)),
          };
    final monthSaved =
        savedWhere((d) => d.year == today.year && d.month == today.month);
    // P036-4 (open findings, 30 Nov 2026; [kLastMonthOverview]): the month
    // that just ended, from the log (it always holds the whole month).
    final prevFirst = DateTime(today.year, today.month - 1);
    bool inPrev(DateTime d) =>
        d.year == prevFirst.year && d.month == prevFirst.month;
    final prevMonth = monthTally(
        log.entries, log.own, prevFirst.year, prevFirst.month, kwhOf,
        usedOf: usedOf);
    final prevSaved = savedWhere(inPrev);
    final prevBattery = log.batteryKwhWhere(inPrev);
    final totalSaved = log.lifetimeSavedOr(kwhOf);
    // Since the start: each year's kWh at what a kWh was worth that year
    // (data/earn_back.dart), not all at today's value.
    final savedByYear =
        log.lifetimeSavedByYear(kwhOf, todayYear: today.year);
    final choice = s.savings;
    final hourlyKept = hourlyKeptHere(s);
    // Update 4 (u4money, a50 #23): a past year that still netted counts
    // at that year's value (nothing, or only the feed-in costs), so the
    // kWh of then do not carry the amount "Vanaf 2027 …" named. Say so
    // under "Sinds je begon", once that year is over.
    final netted = hourlyKept ? null : nettedYearBefore(s, savedByYear, today);
    // Whether the cards can carry money: today's gap, or (update 4,
    // u4money) the hourly figures kept per year.
    final moneyBasis =
        choice.gap != null || (hourlyKept && s.currency != null);
    // Fixer 47 (review 121): as [sunSavingWhy] counts the money.
    final batteryCounted =
        s.homeBatterySpec != null || s.estimateBattery != null;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);

    /// The money under a period: saved now, or (only since the start,
    /// [after]) what it is worth once netting ends; with the own tariff it
    /// says so. While it nets with feed-in costs both: what they saved,
    /// and since the start what it is worth after.
    // Fixer 46 (r119): set by [money] when its only line is what the own
    // sun is worth once netting ends (nothing saved yet): that line is not
    // shown as a saved amount (plain weight, not the large bold).
    var onlyLater = false;
    // Group W (round 5): the same floor as the cheap hours below and the
    // purchase card ([trivialMoney]: a few cents' worth, "€0,04", is not
    // said); the kWh say it then.
    String? said(String iso, double? v) =>
        v == null || trivialMoney(iso, v) ? null : moneyText(iso, v);
    String? money(double kwh, {bool after = false, Map<int, double>? byYear}) {
      onlyLater = false;
      // Update 2 (u2money, D32): paid per hour for export with figures
      // kept per year: the week, the month and "Sinds je begon" all at
      // those figures ([sunWorthRows]), also on a day without today's
      // gap, so the total never comes out below the month inside it.
      final cur = s.currency;
      if (hourlyKept && cur != null) {
        final amount = sunMoneyByYear(
            s, after ? savedByYear : (byYear ?? {today.year: kwh}), today, cur,
            lenient: true);
        final m = kwh <= 0 ? null : said(cur, amount);
        return m == null ? null : S.eigenTarief(S.maandBespaard(m));
      }
      final w = worthOf(choice, kwh);
      if (w == null) {
        // Group W (round 5): no amount for a kWh of today (the rule
        // book's amount ran out, no own tariff yet), but the years before
        // had one: "Sinds je begon" keeps their money, each year at its
        // value, as the purchase card counts it ([savedSinceStart]).
        if (!after || choice.none != NoMoney.unknown || cur == null) {
          return null;
        }
        final m = said(
            cur, sunMoneyByYear(s, savedByYear, today, cur, lenient: true));
        return m == null ? null : S.maandBespaard(m);
      }
      final later = w.fromYear != null && today.year < w.fromYear!;
      final nowAmount = after
          ? sunMoneyByYear(s, savedByYear, today, w.currency, lenient: true)
          : byYear != null
              ? sunMoneyByYear(s, byYear, today, w.currency, lenient: true)
              : later
                  ? w.before
                  : w.amount;
      final m = said(w.currency, nowAmount);
      final then = later && after ? said(w.currency, w.amount) : null;
      onlyLater = m == null && then != null;
      final lines = [
        if (m != null)
          w.own ? S.eigenTarief(S.maandBespaard(m)) : S.maandBespaard(m),
        if (then != null)
          m == null && w.own
              ? S.eigenTarief(S.waardVanaf(then, w.fromYear!))
              : S.waardVanaf(then, w.fromYear!),
      ];
      return lines.isEmpty ? null : lines.join('\n');
    }

    // A period: its lines, and the money (bold) when there is any.
    Widget period(Key key, String title, List<String> lines, double kwh,
        {bool after = false,
        int? runs,
        bool firstStrong = true,
        Map<int, double>? byYear}) {
      // Update 4 (u4money, a50 #23): after a move this year, the week
      // and the month count this year's kWh at its frozen value too
      // ([sunWorthRows]), as "Sinds je begon" and Today do; never more
      // in a month than since the start.
      byYear ??= !after && s.frozenWorth.containsKey(today.year)
          ? {today.year: kwh}
          : null;
      final m = money(kwh, after: after, byYear: byYear);
      final plain = onlyLater;
      return Card(
        key: key,
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(title,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600))),
              // Aesthetic round (16 Nov 2026): the first line is what was
              // done ("3× op eigen zon, op 2 dagen"): a step larger, so
              // the progress reads at a glance (competence feedback in
              // facts, no points); the lines under it stay plain. Not
              // "nog niet op eigen zon": nothing to show off, no shame.
              for (final (i, l) in lines.indexed) ...[
                const SizedBox(height: 4),
                Text(l,
                    style: i == 0 && firstStrong
                        ? theme.textTheme.titleMedium
                        : theme.textTheme.bodyMedium),
              ],
              if (m != null) ...[
                const SizedBox(height: 4),
                Row(children: [
                  Flexible(
                    // Fixer 46 (r120): the money at least as large as
                    // the first line, not the smallest text on the card.
                    // Fixer 47 (review 124): only the amount bold; the
                    // "worth from …" line under it reads as plain text.
                    child: WholeWords(child: Text(m.split('\n').first,
                        style: plain
                            ? theme.textTheme.bodyMedium
                            : theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.w600))),
                  ),
                  // How it is counted (design §0b).
                  SumInfoButton(
                      key: ValueKey('som_${(key as ValueKey<String>).value}'),
                      why: () => sunSavingWhy(
                          settings: s,
                          savedKwh: kwh,
                          logged: true,
                          // Update 1, C47 (u1today): the period's own
                          // years, as the amount beside it (a week over
                          // New Year counts each year at its value).
                          byYear: after ? savedByYear : byYear,
                          head: [
                            if (runs != null)
                              WhyLine(S.somBeurten(runs, whyKwh(kwh))),
                          ])),
                ]),
                for (final l in m.split('\n').skip(1))
                  Text(l, style: theme.textTheme.bodyMedium),
              ],
            ],
          ),
        ),
      );
    }

    // R6-B (review 6, §1.16, §9.1, §9.2): the fixed word "van je dak" (a
    // balcony set: "van je balkonset"); off-grid all power is from the
    // own panels, so there the old words stay.
    String sunKwhText(double kwh) => s.offGrid != null
        ? S.zonKwh(kwhText(kwh))
        : S.dakKwh(kwhText(kwh), balkon: s.plugInSolar);
    // R5-B (user test, 2): one run, three numbers that add up. What
    // the runs used (not "van je dak": that figure is what the sun gave
    // at the run's own moment, in "Waarom dit moment?"), of which the
    // extra through the time of day; the money under it counts that
    // extra ("Zo rekenen we": extra kWh × the price difference).
    String usedKwhText(double kwh) => s.offGrid != null || s.plugInSolar
        ? sunKwhText(kwh)
        : S.gebruiktKwh(kwhText(kwh));
    // Not where the extra was never kept apart (runs logged by an older
    // version count whole, [SunLog.savedOf]): the line would repeat the
    // one above it.
    List<String> extraLine(double kwh, double saved) => [
          if (s.offGrid == null && saved >= 0.005 && saved < kwh - 0.05)
            // From 10 kWh whole, as the line above it: not "27,00" below
            // "40".
            S.extraTijdstipKwh(
                S.approxKwh(saved < 10 ? whyKwh(saved) : kwhText(saved))),
        ];
    List<String> linesOf(int runs, int days, double kwh, bool samen,
            double saved) =>
        [
          S.maandBeurten(runs, days, samen: samen),
          usedKwhText(kwh),
          ...extraLine(kwh, saved),
        ];

    final weekDays = week.days.where((d) => d).length;
    final ownDays = {for (final e in log.own) e.split('|').first};
    final runsEver = log.lifetimeRuns ?? log.own.length;
    // P036-3 (open findings, 30 Nov 2026): once the first runs have left
    // the 70-day log the days are unknown, but the count is not.
    final String? lifeRuns = runsEver <= 0
        ? null
        : runsEver == log.own.length
            ? S.maandBeurten(runsEver, ownDays.length, samen: false)
            : S.totaalBeurten(runsEver);
    final mates = widget.together ||
        log.entries.length > log.own.length;
    // Why there is no money, or how to get it.
    final gapNow = choice.gap;
    final String? why = switch (choice.none) {
      NoMoney.netting => S.tariefSaldeert,
      NoMoney.noGain => S.tariefGeenVerschil,
      // The rule book: export pays more than power costs here.
      NoMoney.exportMore => S.terugleverenLoontMeer,
      // The price depends on the month's total, not on the hour.
      NoMoney.unknown
          when monthlyBlocksHere(s.country, s.placeCc,
              adm: s.placeAdm, town: s.ruleTown) =>
        S.maandBlokken,
      // Research of 29 November 2026: export earns nothing, or less.
      NoMoney.unknown
          when exportEarnsNothingHere(s.country, s.placeCc,
              adm: s.placeAdm, town: s.ruleTown) =>
        S.terugleverenLevertNiets,
      // Persona audit F10: the buyback rate is in the own contract.
      NoMoney.unknown
          when buybackOwnHere(s.country, s.placeCc,
              adm: s.placeAdm, town: s.ruleTown) =>
        S.terugkoopEigen,
      NoMoney.unknown
          when netBillingHere(s.country, s.placeCc,
              adm: s.placeAdm, town: s.ruleTown) =>
        S.terugleverenMinder,
      // Cluster kappa (29 November 2026): netting per time block (Kerala).
      NoMoney.unknown
          when zoneNettingHere(s.country, s.placeCc,
              adm: s.placeAdm, town: s.ruleTown) =>
        S.salderenPerTijdvak,
      // R6-C (review 6, §1.11): why there is no amount, in one sentence.
      // R3-C (§1.11): paid per hour for what goes back, without the
      // day's own gap (another day, or no own price formula).
      // Update 2 (u2money, D32): not while the kept figures give amounts.
      NoMoney.hourly when hourlyKept => null,
      NoMoney.hourly => s.exportHourlyHere
          ? S.uurTerugGeenBedrag
          : S.uurprijsGeenBedrag,
      // R6-B (review 6, §1.3): a home battery of unknown size.
      // c5pkg5 (p7): a plug-in battery of unknown size: the grey line at
      // the top says it ('zonder_stekkerbatterij').
      NoMoney.battery when s.plugBatteryNeedsSize => null,
      NoMoney.battery => S.geldBatterijOnbekend,
      // R11B (review 11, #1): day/night contract without band prices.
      NoMoney.timeOfUse => S.geldDalprijsOnbekend,
      // While it nets, feed-in costs are money (strategie-nl-2026-11.md
      // §4.4): say what a kWh saves now.
      _ when gapNow?.whileNetting != null &&
              (gapNow!.fromYear == null || today.year < gapNow.fromYear!) =>
        S.tariefSaldeertKosten(
            perKwhText(gapNow.currency, gapNow.whileNetting!)),
      _ when gapNow?.fromYear != null && today.year < gapNow!.fromYear! =>
        // Feed-in costs can be entered here: ask for them.
        asksExportCost(s.country) ? S.tariefSaldeertVraag : S.tariefSaldeert,
      _ => null,
    };
    final invite = choice.invite && s.currency != null;
    return Scaffold(
      appBar: ContentAppBar(AppBar(
          title: appBarTitle(savingsTitle(s)))),
      body: ContentWidth(child: FutureBuilder<ShiftLog>(
        future: _shift,
        builder: (context, snap) => ListView(
        padding: EdgeInsets.fromLTRB(
            16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
        children: [
          const LogDamageCard(),
          if (s.hasPanels) ...[
          // Kernflow B11 (§5): the figure is without a home battery until
          // one is filled in; one grey line says so, at the top.
          if (s.battery == BatteryKind.none && s.offGrid == null) ...[
            if (!empty) ...[
            Text(
                // "←" in paths where the text reads from the right.
                S.batterijNietGerekend('${S.instellingen} '
                    '${Directionality.of(context) == TextDirection.rtl ? '←' : '→'}'
                    ' ${S.grpPlaatsPanelen}'),
                key: const ValueKey('zonder_thuisbatterij'),
                style: muted),
            // 14 Dec 2026: says what is filled in, as "Stroomprijs
            // invullen" a few lines below.
            _fillButton(const ValueKey('zonder_thuisbatterij_invullen'),
                Icons.battery_charging_full_outlined, S.accuInvullen,
                _openBattery),
            const SizedBox(height: 12),
            ],
          ],
          // c5pkg5 (concurrentie p7): a plug-in battery without its size:
          // counted without it, so no amount, and one grey line says so.
          if (s.plugBatteryNeedsSize) ...[
            Text(
                S.stekkerNietGerekend('${S.instellingen} '
                    '${Directionality.of(context) == TextDirection.rtl ? '←' : '→'}'
                    ' ${S.grpPlaatsPanelen}'),
                key: const ValueKey('zonder_stekkerbatterij'),
                style: muted),
            _fillButton(const ValueKey('zonder_stekkerbatterij_invullen'),
                Icons.battery_charging_full_outlined, S.invullen,
                _openBattery),
            const SizedBox(height: 12),
          ],
          // R3-D (review 6, §3.30): what the numbers below are worth, as
          // the one head line (it stood under them and took them back).
          if (why != null) ...[
            Text(why,
                key: const ValueKey('overzicht_waarom'),
                style: theme.textTheme.titleMedium),
            // Fixer 46 (r119): the head line asks to fill something in:
            // the way there, one tap (not while the invite below has it).
            if (!invite &&
                (why == S.tariefSaldeertVraag ||
                    why == S.geldDalprijsOnbekend))
              _fillButton(const ValueKey('overzicht_waarom_tarief'),
                  Icons.savings_outlined, S.tariefInvullen, _openTariff)
            else if (why == S.geldBatterijOnbekend)
              _fillButton(const ValueKey('overzicht_waarom_batterij'),
                  Icons.battery_charging_full_outlined, S.accuInvullen,
                  _openBattery),
            const SizedBox(height: 12),
          ],
          period(
              const ValueKey('overzicht_week'),
              S.dezeWeek,
              week.runs == 0
                  ? [
                      S.zonweek(0),
                      // GROUP-O (angle 143): nothing counted yet, ever:
                      // say how a run gets here, in the buttons' words.
                      // Group BR: after the trial those buttons are not
                      // there, and why the week stays empty is said.
                      if (widget.locked)
                        S.beurtenVolledig
                      else if (empty)
                        S.zonweekLeegUitleg(S.timerGezet, S.gedaan),
                    ]
                  : [
                      ...linesOf(week.runs, weekDays, week.kwh,
                          week.runs > weekOwn.runs, weekSaved),
                      ...batteryLine(weekBattery),
                    ],
              weekSaved,
              byYear: weekByYear,
              runs: week.runs,
              firstStrong: week.runs > 0),
          // Review 6, §5.5 (R3-A): "Wat telde mee", with "Weghalen".
          CountedList(
              key: const ValueKey('telde_mee_lijst'),
              items: countedSunRuns(log, today, kwhOf),
              kwhText: kwhText,
              onChanged: () {
                if (mounted) setState(() {});
              }),
          if (month.runs > 0)
            period(const ValueKey('overzicht_maand'), S.dezeMaand,
                [
                  ...linesOf(month.runs, month.days, month.kwh,
                      month.together, monthSaved),
                  ...batteryLine(monthBattery),
                ],
                monthSaved,
                runs: month.runs),
          if (lastMonthOverviewEnabled && prevMonth.runs > 0)
            period(const ValueKey('overzicht_vorige_maand'),
                S.maandTitel(prevFirst.month),
                [
                  ...linesOf(prevMonth.runs, prevMonth.days, prevMonth.kwh,
                      prevMonth.together, prevSaved),
                  ...batteryLine(prevBattery),
                ],
                prevSaved,
                // Round C1 (A1): in January the month before is December
                // of the year before: at that year's value (in the
                // Netherlands it still netted), as the week over New
                // Year and the month card on Today count it.
                byYear: prevFirst.year != today.year
                    ? {prevFirst.year: prevSaved}
                    : null,
                runs: prevMonth.runs),
          // Review 9 #11 (R9B): small to large: the week, the month, then
          // "sinds je begon" (it stood on top, Kernflow B12).
          if (total > 0)
            period(const ValueKey('overzicht_begin'), S.sindsBegin,
                [
                  // Review 15 A12: the count as on the week and the month,
                  // while every own run is still in the log.
                  ?lifeRuns,
                  usedKwhText(total),
                  ?firstMonth,
                  ...extraLine(total, totalSaved),
                  if (netted != null)
                    S.gesaldeerdTelt(netted.year, kosten: netted.costs),
                ],
                totalSaved,
                after: true,
                firstStrong: lifeRuns != null),
          if (sunMonths.months.length > 1)
            _fillButton(const ValueKey('overzicht_per_maand'),
                Icons.calendar_month_outlined, S.perMaand, () async {
              await Navigator.of(context).push<void>(MaterialPageRoute(
                  builder: (_) => MonthHistoryScreen(
                      sun: sunMonths, cheap: snap.data?.monthHistory())));
            }),
          // Masterplan batch 8 (P3): what a linked meter measured, next to
          // the estimate above; off in 1.0 (config.dart).
          if (measuredSavingsEnabled &&
              deviceLinkOn &&
              s.devices.usable.isNotEmpty)
            const _MeasuredLine(),
          if (invite) ...[
            Text(S.tariefUitnodiging, style: theme.textTheme.bodyMedium),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('overzicht_tarief'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: const AppIcon(Icons.savings_outlined),
                label: Text(S.tariefInvullen),
                onPressed: _openTariff,
              ),
            ),
          ],
          // r4-m3 (review 4, #41): last year's export and what the runs
          // on the own sun take off it (NL: feed-in costs per kWh from
          // 2027, by some suppliers in steps).
          if (s.country == Country.nl)
            _ExportPreviewCard(
                settings: s,
                log: log,
                kwhOf: kwhOf,
                today: today,
                onOpenTariff: _openTariff),
          // Below what the user's own runs did: that is what the screen is
          // opened for, a battery they do not have comes after it.
          if (s.battery == BatteryKind.none &&
              s.offGrid == null &&
              kBatteryCheck &&
              widget.days.isNotEmpty) ...[
            BatteryCheckCard(settings: s, days: widget.days),
            const SizedBox(height: 12),
          ],
          // R3-D (review 6, §3.15): the way to enter yesterday's yield
          // lives here; Today shows it at most once a month.
          if (s.hasPanels && s.offGrid == null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('overzicht_opbrengst'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: const AppIcon(Icons.edit_note),
                label: Text(S.opbrengstLink),
                onPressed: () => enterYesterdayYield(context, s),
              ),
            ),
          const SizedBox(height: 12),
          // Update 4 (u4money, a50 #23): the kept hourly figures give
          // amounts on a day without today's gap: say how money counts.
          // Fixer 47 (review 121): with a battery of a known size the
          // money is what the house takes less from the grid
          // ([sunSavingWhy]); the "Geld: …" half does not hold then.
          if (!empty) ...[
            Text(S.overzichtUitleg(geld: moneyBasis && !batteryCounted),
                style: muted),
            KwhInfoLink(washerRunKwh: s.washerRunKwh),
            // R3-B (review 6, §10.2): which number you can check yourself.
            SelfCheckLines(offGrid: s.offGrid != null),
          ],
          // What "saved" is compared with (product decision, 6 November
          // 2026): only the extra own sun over an ordinary moment.
          if (moneyBasis && !empty) ...[
            const SizedBox(height: 4),
            Text(
                s.homeBatterySpec != null
                    ? S.accuBesparing(hourText(kOrdinaryFromHour),
                        hourText(kOrdinaryUntilHour))
                    : s.estimateBattery != null
                        ? S.accuStekkerBesparing(hourText(kOrdinaryFromHour),
                            hourText(kOrdinaryUntilHour))
                        : S.zonVergelijk,
                key: const ValueKey('overzicht_vergelijk'), style: muted),
          ],
          if (mates) ...[
            const SizedBox(height: 4),
            Text(S.overzichtSamen, style: muted),
          ],
          // R6-B (review 6, §1.3): the sentence "je echte besparing is
          // waarschijnlijk kleiner" (review-4 #55) is gone. With the
          // battery's size the saving is counted with the battery; without
          // it there is no amount, and [why] says so (NoMoney.battery).
          ],
          // Read a moment after the page: what stands under it gives way
          // calmly.
          CalmColumn(key: const ValueKey('overzicht_uren'), children: [
            if (snap.data case final ShiftLog shift)
              ..._shiftPart(shift, theme, muted,
                  sunMonths: s.hasPanels && sunMonths.months.length > 1),
          ]),
          // r4-m3 (review 4, #51): what a balcony set would give, as a
          // trial that changes no settings.
          // Not where a plug-in set may not use a plug (review 16, DK).
          if (!s.hasPanels && s.offGrid == null && s.plugInByPlug) ...[
            // Spacing standard (21 Nov 2026): 12 after the cheap-hours
            // part only; as the first block the list's own 12 is enough.
            if ((snap.data?.life(s.currency).runs ?? 0) > 0)
              const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('balkon_proef_open'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: const AppIcon(Icons.solar_power_outlined),
                label: Text(S.balkonTitel(balconyStartWatts(s))),
                onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                        builder: (_) => BalconyTrialScreen(settings: s))),
              ),
            ),
          ],
          // One price or hourly prices, without panels: the comparison
          // with the user's own numbers (review-4 #2).
          if (showsContractCompare(s)) ...[
            if ((snap.data?.life(s.currency).runs ?? 0) > 0 ||
                (s.offGrid == null && s.plugInByPlug))
              const SizedBox(height: 12),
            ContractCompareCard(settings: s, onOpenTariff: _openTariff),
          ]
          // 8 Dec 2026: no runs in the cheap hours yet, so no cheap-hours
          // part to hold the button: it stands here.
          else if (_exportOnlyHere &&
              snap.data?.life(s.currency).runs == 0) ...[
            const SizedBox(height: 12),
            _exportCompareButton(),
          ],
        ],
      ),
      )),
    );
  }
}


/// "Past je contract bij je?" on its own screen: for homes without logged
/// runs in cheap hours (one price, hourly prices), opened from Today.
class ContractCompareScreen extends StatelessWidget {
  final Settings settings;

  /// Round C2 (B1): opened from the contract-end card's export point:
  /// the export part is scrolled into view.
  final bool toExport;
  const ContractCompareScreen(
      {super.key, required this.settings, this.toExport = false});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: ContentAppBar(AppBar(title: appBarTitle(S.contractCheckTitel))),
        body: ContentWidth(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
                16, 12, 16, 16 + MediaQuery.viewPaddingOf(context).bottom),
            children: [
              ContractCompareCard(
                  settings: settings,
                  showTitle: false,
                  scrollToExport: toExport,
                  onOpenTariff: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                          builder: (_) => SettingsScreen(
                              settings: settings, openTariff: true)))),
            ],
          ),
        ),
      );
}

/// "Past je contract bij je?" for one price all day and for hourly prices
/// (core/contract_check.dart, [compareKindFor]): only with prices the user
/// typed, kept on the phone. No supplier is named and no switch advised.
class ContractCompareCard extends StatefulWidget {
  final Settings settings;
  final bool showTitle;

  /// Opens the own price per kWh (Settings); done when it is closed.
  final Future<void> Function() onOpenTariff;

  /// Round C2 (B1): bring the export part into view once it is built.
  final bool scrollToExport;
  const ContractCompareCard(
      {super.key,
      required this.settings,
      required this.onOpenTariff,
      this.showTitle = true,
      this.scrollToExport = false});

  @override
  State<ContractCompareCard> createState() => _ContractCompareCardState();
}

class _ContractCompareCardState extends State<ContractCompareCard> {
  ComparePrices? _prices;
  final _a = TextEditingController();
  final _b = TextEditingController();

  /// Round C2 (B1): the other offer's export pay and feed-in costs per
  /// kWh, its feed-in costs a year, and the own ones a year (only when
  /// the own tariff has them as a fixed amount or bands).
  final _xPay = TextEditingController();
  final _xCost = TextEditingController();
  final _xFixed = TextEditingController();
  final _ownFixed = TextEditingController();
  final _exportKey = GlobalKey();

  Settings get s => widget.settings;

  @override
  void initState() {
    super.initState();
    _read();
  }

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    _xPay.dispose();
    _xCost.dispose();
    _xFixed.dispose();
    _ownFixed.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    final cur = s.currency;
    if (cur == null) return;
    final p = await ComparePrices.load(cur);
    if (!mounted) return;
    String text(double? v) => v == null ? '' : S.perKwhInput(v, cur);
    final hourly = compareKindFor(s) == CompareKind.hourly;
    // Not the own price as a stand-in for the average: the field is what
    // the bill says, and the outcome would read as fact (review: prefill).
    _a.text = text(hourly ? p.averageAllIn : p.cheap);
    _b.text = text(hourly ? p.fixed : p.dear);
    _xPay.text = text(p.exportPay);
    _xCost.text = text(p.exportCost);
    _xFixed.text = text(p.exportFixed);
    _ownFixed.text = text(p.ownExportFixed);
    setState(() => _prices = p);
    if (widget.scrollToExport) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final c = _exportKey.currentContext;
        if (c != null && c.mounted) Scrollable.ensureVisible(c);
      });
    }
  }

  // As the contract's price fields (contract_fields, P023-4): for pounds
  // also in pence without the "p" ("24.5" is 0.245), and AUD in cents.
  double? _parse(TextEditingController c) {
    final cur = s.currency ?? '';
    return parsePerKwh(c.text, cur) ??
        (centsOnBill.contains(cur) ? perKwhFromCents(c.text, cur) : null);
  }

  /// B1: as [_parse], but 0 is an answer (no export pay, no costs).
  double? _parseZero(TextEditingController c) => _readExport(c).value;

  /// Group S (round 4): the export pay and costs read as the own
  /// tariff's fields read them ([ownTariffAmount]): "7" (cents) is no
  /// longer €7 per kWh export pay without a word, and pence count in
  /// pence for export too.
  OwnTariffAmount _readExport(TextEditingController c) =>
      ownTariffAmount(c.text, s.currency ?? '',
          kind: identical(c, _xCost) ? OwnAmountKind.cost : OwnAmountKind.export);

  /// r4-m3 (review 4, #44): how many hours the average from the own
  /// formula was taken over; null until it was filled in, 0: no hours.
  int? _formulaHours;

  /// Fixer 20 (r50): the text the formula put in the average field; while
  /// the field still holds it, the outcome is an estimate ("zou"), not
  /// what the bill says the user paid.
  String? _formulaText;

  /// The average of the hours the app has (today and, from
  /// [kTomorrowPricesFromHour], tomorrow) with the own formula, in the
  /// average field. Logic cycle 2, round 3: tomorrow's file was asked for
  /// at any hour, unlike Today and the privacy statement ("vanaf 15:00").
  /// P035-4: the price files are being fetched.
  bool _formulaBusy = false;

  Future<void> _fillFromFormula() async {
    final f = s.allInHere;
    final cur = s.currency;
    if (f == null || hourlySourceCode(s) == null || cur == null) return;
    final today = placeNow();
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    final hours = <PriceHour>[];
    // P035-4: both days at once (as Today fetches them), and no second
    // tap while it waits.
    setState(() => _formulaBusy = true);
    var files = const <DayPrices?>[];
    try {
      files = await Future.wait([
        for (final d in [
          today,
          if (today.hour >= tomorrowPricesFromHour(s)) tomorrow,
        ])
          // EIGEN-PRIJS: the own price when linked.
          fetchHourlyDayPrices(s, isoDay(d)),
      ]);
    } finally {
      if (mounted) setState(() => _formulaBusy = false);
    }
    for (final p in files) {
      if (p != null) hours.addAll(rankHours(p));
    }
    if (!mounted) return;
    final mean = allInMean(hours, f);
    if (mean != null) {
      _a.text = S.perKwhInput((mean * 10000).round() / 10000, cur);
      _formulaText = _a.text;
      _changed();
    }
    setState(() => _formulaHours = hours.length);
  }

  /// "Je eigen prijs per kWh" (only in EUR, as the exchange prices).
  Future<void> _openFormula() async {
    await Navigator.of(context).push<void>(MaterialPageRoute(
        builder: (_) => AllInFormulaScreen(settings: s)));
    if (mounted) setState(() {});
  }

  void _changed() {
    final cur = s.currency;
    if (cur == null) return;
    final kind = compareKindFor(s);
    final hourly = kind == CompareKind.hourly;
    final a = _parse(_a), b = _parse(_b);
    // B1: the export amounts go with the prices, in the same value.
    final xPay = _parseZero(_xPay), xCost = _parseZero(_xCost);
    final xFixed = parseYearAmount(_xFixed.text);
    final ownFixed = parseYearAmount(_ownFixed.text);
    // 8 Dec 2026: only the export part (own cheap hours): the prices
    // kept as they were.
    final p = kind == null
        ? ComparePrices(
            cheap: _prices?.cheap,
            dear: _prices?.dear,
            averageAllIn: _prices?.averageAllIn,
            fixed: _prices?.fixed,
            exportPay: xPay,
            exportCost: xCost,
            exportFixed: xFixed,
            ownExportFixed: ownFixed,
            currency: cur)
        : hourly
        ? ComparePrices(
            cheap: _prices?.cheap,
            dear: _prices?.dear,
            averageAllIn: a,
            fixed: b,
            exportPay: xPay,
            exportCost: xCost,
            exportFixed: xFixed,
            ownExportFixed: ownFixed,
            currency: cur)
        : ComparePrices(
            cheap: a,
            dear: b,
            averageAllIn: _prices?.averageAllIn,
            fixed: _prices?.fixed,
            exportPay: xPay,
            exportCost: xCost,
            exportFixed: xFixed,
            ownExportFixed: ownFixed,
            currency: cur);
    setState(() => _prices = p);
    p.save();
  }

  Widget _field(TextEditingController c, String label, String key,
      {bool zeroOk = false}) {
    final cur = s.currency!;
    final export = zeroOk ? _readExport(c) : null;
    final bad = c.text.trim().isNotEmpty &&
        (export != null ? export.bad : _parse(c) == null);
    final meant = export != null
        ? export.meant
        : bad
            ? perKwhFromCents(c.text, cur)
            : null;
    // Group S (round 4): pence typed without the "p" count ([_parse]);
    // say how, as the contract's price fields do.
    final pence = export != null
        ? (export.pence ? export.value : null)
        : !bad &&
                centsOnBill.contains(cur) &&
                parsePerKwh(c.text, cur) == null
            ? perKwhFromCents(c.text, cur)
            : null;
    // The name above the box, the unit always in view (review 5, §3.2,
    // r5-f): "Gemiddeld betaald per kWh, alles erbij" was cut off in the
    // border.
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: LabelAbove(
        label: label,
        unit: unitLtr('${priceUnitOf(cur)}/kWh'),
        child: TextField(
          textInputAction: TextInputAction.done,
          // The number pad has no return key on iOS, and Flutter does not
          // close the keyboard on a tap beside a field on phones: do so here.
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          key: ValueKey(key),
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [latinDigitsFormatter],
          decoration: InputDecoration(
            // P061-0: left to right in Arabic and Hebrew too.
            // Group S (round 4): the unit as every other price field
            // writes it ("€/kWh", not "EUR/kWh"; [priceUnitOf]).
            suffixIcon: UnitSuffix(unitLtr('${priceUnitOf(cur)}/kWh')),
            suffixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            // Typed in cents ("32.5" from a bill in c/kWh): say what is
            // meant, as the contract's price fields do (u2price, D86).
            errorText: bad
                ? (meant != null
                    ? S.tariefBedoelJe(S.perKwhInput(meant, cur))
                    : S.tariefFout)
                : null,
            helperText:
                pence == null ? null : S.geteldAls(S.perKwhInput(pence, cur)),
          ),
          onChanged: (_) => _changed(),
        ),
      ),
    );
  }

  /// B1: an amount a year ([parseYearAmount]); the currency stands in
  /// the field, "per jaar" in the label.
  Widget _yearField(TextEditingController c, String label, String key) {
    final cur = s.currency!;
    final bad = c.text.trim().isNotEmpty && parseYearAmount(c.text) == null;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: LabelAbove(
        label: label,
        unit: unitLtr(priceUnitOf(cur)),
        child: TextField(
          textInputAction: TextInputAction.done,
          // The number pad has no return key on iOS, and Flutter does not
          // close the keyboard on a tap beside a field on phones: do so here.
          onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
          key: ValueKey(key),
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: const [latinDigitsFormatter],
          decoration: InputDecoration(
            suffixIcon: UnitSuffix(unitLtr(priceUnitOf(cur))),
            suffixIconConstraints:
                const BoxConstraints(minWidth: 0, minHeight: 0),
            // Group S (round 4): an amount a year, not "per kWh" (it
            // said the price fields' sentence).
            errorText: bad ? S.sJaarBedragFout : null,
          ),
          onChanged: (_) => _changed(),
        ),
      ),
    );
  }

  /// B1: feed-in costs count where the own tariff asks for them.
  bool get _withCosts => asksExportCost(s.country);

  /// The own tariff, when it is in the card's currency.
  OwnTariff? get _own {
    final o = s.ownTariff;
    return o != null && o.currency == s.currency ? o : null;
  }

  /// B1: the export outcome in words, or why there is none.
  String _exportOutcome() {
    final cur = s.currency!;
    if (_own?.export == null) return S.terugVergelijkEigenNodig;
    final r = exportCompare(
        exportedKwh: s.exportedKwhLastYear,
        own: _own,
        currency: cur,
        otherPay: _parseZero(_xPay),
        otherCost: _parseZero(_xCost),
        otherFixedPerYear: parseYearAmount(_xFixed.text),
        ownFixedPerYear: parseYearAmount(_ownFixed.text),
        withCosts: _withCosts);
    if (r == null) return S.terugVergelijkNodig;
    final d = r.difference;
    final amount = S.moneyEstimate(cur, d.abs(), digits: 0);
    // Less than a whole unit a year either way: about the same.
    if (d.abs() < 1 || amount == S.moneyEstimate(cur, 0, digits: 0)) {
      return S.vergelijkGelijk;
    }
    final kwh = S.decimal(r.kwh.toDouble(), digits: 0);
    return d > 0
        ? S.terugVergelijkAnder(kwh, amount)
        : S.terugVergelijkEigen(kwh, amount);
  }

  /// The export part's title. Not "Teruglevering per jaar": that card
  /// can stand on the same screen.
  Widget _exportTitle(ThemeData theme) => Semantics(
        header: true,
        child: Text(S.contractKijkTerugOpen,
            key: _exportKey,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w600)),
      );

  /// B1: the export part, under the price part; alone ([first]) for
  /// homes with own cheap hours (8 Dec 2026).
  /// [buttonAbove]: the button to the own prices already stands above.
  List<Widget> _exportPart(ThemeData theme, TextStyle? muted,
      {bool first = false, bool buttonAbove = false}) {
    final cur = s.currency!;
    final own = _own;
    final costs = _withCosts;
    final ownFixed = costs && (own?.exportCostFixed ?? false);
    return [
      if (!first) const SizedBox(height: 16),
      _exportTitle(theme),
      const SizedBox(height: 4),
      Text(S.terugVergelijkUitleg, style: theme.textTheme.bodyMedium),
      if (own?.export != null) ...[
        const SizedBox(height: 4),
        Text(S.terugVergelijkJouw(typedPerKwh(cur, own!.export!)),
            key: const ValueKey('terug_vergelijk_jouw'),
            style: theme.textTheme.bodyMedium),
      ],
      if (costs && !ownFixed && own?.exportCost != null) ...[
        const SizedBox(height: 4),
        Text(S.terugVergelijkJouwKosten(typedPerKwh(cur, own!.exportCost!)),
            key: const ValueKey('terug_vergelijk_jouw_kosten'),
            style: theme.textTheme.bodyMedium),
      ],
      // As the price part: no fields before the own export pay is known.
      if (own?.export != null) ...[
        if (ownFixed)
          _yearField(
              _ownFixed, S.terugVergelijkJouwVast, 'terug_vergelijk_eigen_vast'),
        _field(_xPay, S.terugVergelijkVergoeding, 'terug_vergelijk_vergoeding',
            zeroOk: true),
        if (costs) ...[
          _field(_xCost, S.terugVergelijkKosten, 'terug_vergelijk_kosten',
              zeroOk: true),
          _yearField(_xFixed, S.terugVergelijkVast, 'terug_vergelijk_vast'),
        ],
        // Last year's export from the bill: the field of Settings, here too
        // (the same stored value).
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: ExportedKwhField(
              key: const ValueKey('terug_vergelijk_kwh'),
              settings: s,
              onChanged: () {
                if (mounted) setState(() {});
              }),
        ),
      ],
      const SizedBox(height: 8),
      Semantics(
        liveRegion: true,
        child: Text(_exportOutcome(),
            key: const ValueKey('terug_vergelijk_uitkomst'),
            style: theme.textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600)),
      ),
      if (own?.export == null && !buttonAbove)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            key: const ValueKey('terug_vergelijk_tarief'),
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            icon: const AppIcon(Icons.savings_outlined),
            label: Text(S.tariefInvullen),
            onPressed: () async {
              await widget.onOpenTariff();
              if (mounted) setState(() {});
            },
          ),
        ),
      if (own?.export != null) ...[
        const SizedBox(height: 4),
        Text(S.terugVergelijkGrens, style: muted),
      ],
    ];
  }

  /// The outcome in words, or why there is none.
  String _outcome(CompareKind kind) {
    final cur = s.currency!;
    if (kind == CompareKind.hourly) {
      final d = hourlyCompare(averageAllIn: _parse(_a), fixed: _parse(_b));
      if (d == null) return S.vergelijkZonderPrijzen;
      // A difference below a twentieth of a cent: about the same. Money
      // as money is written (r4-m3: "€ 0,05", not "€ 0,050").
      final text = perKwhMoney(cur, d.abs());
      if (d.abs() < 0.0005 || text == perKwhMoney(cur, 0)) {
        return S.vergelijkGelijk;
      }
      if (_formulaText != null && _a.text == _formulaText) {
        return d > 0
            ? S.vergelijkUurGoedkoperSchatting(text)
            : S.vergelijkVastGoedkoperSchatting(text);
      }
      return d > 0 ? S.vergelijkUurGoedkoper(text) : S.vergelijkVastGoedkoper(text);
    }
    final one = s.ownPrice;
    if (one == null) return S.vergelijkEigenPrijsNodig;
    // fixer 45 (r123): both prices typed, the cheap one above the dear one
    // (onePriceCompare gives null): say so, not "without your prices".
    final cheap = _parse(_a), dear = _parse(_b);
    if (cheap != null && dear != null && cheap > dear) {
      return S.vergelijkGoedkoopHoger;
    }
    return switch (onePriceCompare(one: one, cheap: _parse(_a), dear: _parse(_b))) {
      null => S.vergelijkZonderPrijzen,
      OnePriceSame() => S.vergelijkGelijk,
      OnePriceAlwaysCheaper() => S.vergelijkEenAltijd,
      CheapHoursAlwaysCheaper() => S.vergelijkUrenAltijd,
      CheapHoursAbove(:final share) =>
        // Rounded down, so "more than" stays true (a third: more
        // than 33%, not 34%).
        S.vergelijkDrempel((share * 100).floor().clamp(0, 99)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final kind = compareKindFor(s);
    if ((kind == null && !showsExportCompare(s)) ||
        s.currency == null ||
        _prices == null) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    // 8 Dec 2026: own cheap hours have no price part here (they get the
    // runs-based check), only the export part.
    if (kind == null) {
      return Card(
        key: const ValueKey('contract_vergelijk'),
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: _exportPart(theme, muted, first: true),
          ),
        ),
      );
    }
    final hourly = kind == CompareKind.hourly;
    final needsOwn = !hourly && s.ownPrice == null;
    final outcome = <Widget>[
            const SizedBox(height: 8),
            // Read out when it changes while typing (TalkBack, VoiceOver).
            Semantics(
              liveRegion: true,
              child: Text(_outcome(kind),
                  key: const ValueKey('vergelijk_uitkomst'),
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
            ),
            if (needsOwn)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const ValueKey('vergelijk_tarief'),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  icon: const AppIcon(Icons.savings_outlined),
                  label: Text(S.tariefInvullen),
                  onPressed: () async {
                    await widget.onOpenTariff();
                    if (mounted) setState(() {});
                  },
                ),
              ),
    ];
    return Card(
      key: const ValueKey('contract_vergelijk'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: CalmColumn(
          stretch: false,
          children: [
            if (widget.showTitle) ...[
              Semantics(header: true, child: Text(S.contractCheckTitel,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600))),
              const SizedBox(height: 4),
            ],
            Text(hourly ? S.vergelijkUurUitleg : S.vergelijkEenUitleg,
                style: theme.textTheme.bodyMedium),
            // A-20 (cluster gamma, kContractCheckAll): with panels the sum
            // is about the power from the grid only.
            if (s.hasPanels) ...[
              const SizedBox(height: 4),
              Text(S.vergelijkMetPanelen,
                  key: const ValueKey('vergelijk_panelen'),
                  style: theme.textTheme.bodyMedium),
            ],
            if (!hourly && s.ownPrice != null) ...[
              const SizedBox(height: 4),
              Text(
                  S.vergelijkJouwPrijs(
                      typedPerKwh(s.currency!, s.ownPrice!)),
                  style: theme.textTheme.bodyMedium),
            ],
            // Without the own price nothing can be compared: that line and
            // its button only; the fields come once the price is there.
            if (needsOwn) ...outcome else ...[
              _field(_a, hourly ? S.vergelijkGemiddeld : S.vergelijkGoedkoop,
                  'vergelijk_a'),
              _field(_b, hourly ? S.vergelijkVast : S.vergelijkDuur,
                  'vergelijk_b'),
            ],
            // EIGEN-PRIJS: not with the own price (all in).
            if (hourly &&
                allInCurrencies.contains(s.currency) &&
                !ownPriceActive(s))
              Wrap(spacing: 8, children: [
                TextButton.icon(
                  key: const ValueKey('vergelijk_formule_open'),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  icon: const AppIcon(Icons.euro_outlined),
                  label: Text(S.allInTitel),
                  onPressed: _openFormula,
                ),
                // Tester gamma (30 Nov 2026, kContractCheckAll): not with
                // panels. Every hour counts the same in that average, but a
                // home with panels buys its power mostly in the evening and
                // at night, not in the cheap sunny hours: the average would
                // promise a saving the app cannot know.
                if (s.allInHere != null && !s.hasPanels)
                  TextButton.icon(
                    key: const ValueKey('vergelijk_formule'),
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    icon: const AppIcon(Icons.calculate_outlined),
                    label: Text(S.vergelijkFormule),
                    onPressed: _formulaBusy ? null : _fillFromFormula,
                  ),
              ]),
            if (hourly && _formulaHours != null)
              Text(
                  // P035-4: no hours at all means today's file is
                  // missing too: an outage or no internet, not "later
                  // today" (as Today says it, group T).
                  _formulaHours == 0
                      ? missingHourlyPricesNote(s, placeNow(), isToday: true)
                      : S.vergelijkFormuleUitleg(_formulaHours!),
                  key: const ValueKey('vergelijk_formule_uitleg'),
                  style: muted),
            if (!needsOwn) ...outcome,
            if (!needsOwn) ...[
              const SizedBox(height: 4),
              Text(S.vergelijkGrens, style: muted),
            ],
            // Round C2 (B1): the export side, with panels.
            if (showsExportCompare(s))
              ..._exportPart(theme, muted, buttonAbove: needsOwn),
            // 8 Dec 2026: paid the hourly price for export: no sum with
            // one export pay per kWh, one line instead.
            if (showsExportHourlyLine(s)) ...[
              const SizedBox(height: 16),
              _exportTitle(theme),
              const SizedBox(height: 4),
              Text(S.terugVergelijkUurprijs,
                  key: const ValueKey('terug_vergelijk_uurprijs'),
                  style: theme.textTheme.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}

/// Said once at the top: a log was damaged, so older entries may be missing
/// from the totals below ([LogDamage]).
class LogDamageCard extends StatefulWidget {
  const LogDamageCard({super.key});

  @override
  State<LogDamageCard> createState() => _LogDamageCardState();
}

class _LogDamageCardState extends State<LogDamageCard> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    LogDamage.unread().then((v) {
      if (mounted && v) setState(() => _show = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    return Card(
      key: const ValueKey('log_beschadigd'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(S.logBeschadigd),
            EndButtons(children: [
              TextButton(
                  key: const ValueKey('log_beschadigd_ok'),
                  onPressed: () {
                    setState(() => _show = false);
                    LogDamage.read();
                  },
                  child: Text(S.begrepen)),
            ]),
          ],
        ),
      ),
    );
  }
}

/// "Zijn je prijzen veranderd?" (review-4 #27): once in January and twelve
/// months after the prices were entered (data/prices_reminder.dart). One
/// notice at a time on Today ([OneNoticeCard] decides whether it is due).
class PricesChangedCard extends StatefulWidget {
  final Settings settings;
  const PricesChangedCard({super.key, required this.settings});

  @override
  State<PricesChangedCard> createState() => _PricesChangedCardState();
}

class _PricesChangedCardState extends State<PricesChangedCard> {
  bool _closed = false;

  Future<void> _done() async {
    // First the confirmation, then the fold: the card can be gone after
    // a long visit to Settings, and a setState then threw before the
    // prices counted as checked.
    await confirmPrices(widget.settings);
    if (mounted) setState(() => _closed = true);
  }

  Future<void> _look() async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) =>
            SettingsScreen(settings: widget.settings, openTariff: true)));
    // Looked at (changed or not): the prices count as checked today.
    await _done();
  }

  /// The new price from its own day on: the savings of the days before
  /// keep the old one.
  Future<void> _newPrice() async {
    if (!await takeNewPrice(context, widget.settings)) return;
    settingsReplanned.value++;
    await _done();
  }

  @override
  Widget build(BuildContext context) {
    // Animation implementer 5: once closed, its room closes in the calm
    // 300 ms of a fold-out instead of Today jumping up; at once when the
    // phone asks for no animations (no AnimatedSize then: a zero
    // duration asserts).
    final child = _closed ? const SizedBox.shrink() : _card(context);
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    return AnimatedSize(
      duration: kExpandDuration,
      curve: kExpandCurve,
      alignment: AlignmentDirectional.topStart,
      child: child,
    );
  }

  Widget _card(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: const ValueKey('prijzen_veranderd'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppIcon(Icons.price_change_outlined),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(S.prijzenVeranderdTitel,
                          style: theme.textTheme.titleSmall),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(S.prijzenVeranderdTekst, style: theme.textTheme.bodyMedium),
              if (canTakeNewPrice(widget.settings))
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TextButton(
                      key: const ValueKey('prijzen_nieuw'),
                      onPressed: _newPrice,
                      child: Text(S.prijsVanafKnop)),
                ),
              EndButtons(
                children: [
                  TextButton(
                      key: const ValueKey('prijzen_klopt'),
                      onPressed: _done,
                      child: Text(S.prijzenKloppen)),
                  TextButton(
                      key: const ValueKey('prijzen_nakijken'),
                      onPressed: _look,
                      child: Text(S.prijzenNakijken)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// r4-m3 (review 4, #41): "Je levert ± 2600 kWh per jaar terug. Met 4
/// beurten per week op eigen zon ≈ −120 kWh per jaar." From the user's own
/// bill and the logged runs of the last [exportPreviewDays] days; an
/// estimate. No supplier and no amount is named.
class _ExportPreviewCard extends StatefulWidget {
  final Settings settings;
  final SunLog log;
  final double Function(String id) kwhOf;
  final DateTime today;

  /// R3-D (review 6, §3.31): the field itself is only in Settings
  /// ("Stroom en prijs"); here one line with the way to it.
  final VoidCallback onOpenTariff;
  const _ExportPreviewCard(
      {required this.settings,
      required this.log,
      required this.kwhOf,
      required this.today,
      required this.onOpenTariff});

  @override
  State<_ExportPreviewCard> createState() => _ExportPreviewCardState();
}

/// The runs and their own-sun kWh in the last [exportPreviewDays] days up
/// to [today], and over how many days (fewer when the log starts later).
/// c5pkg4: [full] is those runs' whole kWh ([kwhOf]), the cap of
/// [exportPreview]'s seasonal year.
({int runs, double kwh, int days, double full}) recentSunRuns(
    Iterable<String> entries, DateTime today, double Function(String) kwhOf,
    {double? Function(String entry)? usedOf}) {
  final end = DateTime.utc(today.year, today.month, today.day);
  final first = end.subtract(const Duration(days: exportPreviewDays - 1));
  DateTime? earliest;
  var runs = 0;
  var kwh = 0.0;
  var full = 0.0;
  for (final e in entries.toSet()) {
    final parts = e.split('|');
    if (parts.length != 2) continue;
    final d = DateTime.tryParse('${parts[0]}T00:00:00Z');
    if (d == null) continue;
    if (earliest == null || d.isBefore(earliest)) earliest = d;
    if (d.isBefore(first) || d.isAfter(end)) continue;
    runs++;
    // Update 1 (u1money, low of dim 5): as the run counted when it was
    // logged ([SunLog.usedOf]), as every other total does.
    kwh += usedOf?.call(e) ?? kwhOf(parts[1]);
    full += kwhOf(parts[1]);
  }
  final start =
      earliest == null || earliest.isBefore(first) ? first : earliest;
  final days = start.isAfter(end) ? 0 : end.difference(start).inDays + 1;
  return (runs: runs, kwh: kwh, days: days, full: full);
}

class _ExportPreviewCardState extends State<_ExportPreviewCard> {
  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final r = recentSunRuns(widget.log.entries, widget.today, widget.kwhOf,
        usedOf: (e) => widget.log.used[e]);
    // c5pkg4 (concurrentie p5-A, [kExportYearMoney]): the year weighted by
    // this roof's sun per month, and what it is worth with the own
    // tariff. Off: the card as before (28 days times 365/28, kWh only).
    final money = exportYearMoneyEnabled;
    final p = exportPreview(
        exportedKwh: s.exportedKwhLastYear,
        runs: r.runs,
        kwh: r.kwh,
        days: r.days,
        windowShare: money && s.hasPanels && r.days > 0
            ? windowSunShare(
                monthSunShares(s.toPvSystem(), s.lat, s.lon), widget.today,
                r.days)
            : null,
        fullKwh: r.full);
    final worth = money && p != null && p.runsPerWeek > 0
        ? exportPreviewWorth(p, s.savings)
        : null;
    final worthText = worth == null
        ? null
        : S.moneyEstimate(worth.currency, worth.amount.toDouble(),
            digits: 0);
    final from = worth?.fromYear;
    final own = s.ownTariff;
    final noCosts = own != null && own.exportCost == null && !own.exportCostFixed;
    // Fixer 46 (r120): with a figure, "Aanpassen" comes after the lines it
    // changes (it stood right under the title, before any context).
    final button = Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        key: const ValueKey('voorproef_invullen'),
        style: TextButton.styleFrom(
            padding: const EdgeInsetsDirectional.only(end: 12),
            minimumSize: const Size(48, 48)),
        onPressed: widget.onOpenTariff,
        child: Text(p == null ? S.invullen : S.voorstelAanpassen),
      ),
    );
    return Card(
      key: const ValueKey('voorproef'),
      // Spacing standard (21 Nov 2026): 12 below, as every card here; a
      // top margin as well gave 24 above and 0 below.
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        // Ends with the 48 dp "Invullen"/"Aanpassen" link: less padding
        // under it, so the card does not look empty at the bottom.
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        child: CalmColumn(
          children: [
            Semantics(header: true, child: Text(S.voorproefTitel,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600))),
            if (p == null) ...[
              const SizedBox(height: 4),
              Text(S.exportWeetJe,
                  key: const ValueKey('voorproef_vraag'),
                  style: theme.textTheme.bodyMedium),
              button,
            ],
            if (p != null) ...[
              const SizedBox(height: 8),
              Text(
                  S.voorproefTekst(S.decimal(p.exportedKwh.toDouble(),
                      digits: 0)),
                  key: const ValueKey('voorproef_tekst'),
                  style: theme.textTheme.bodyMedium),
              if (p.runsPerWeek > 0) ...[
                const SizedBox(height: 4),
                Text(
                    S.voorproefMinder(p.runsPerWeek,
                        S.decimal(p.lessKwhPerYear, digits: 0)),
                    key: const ValueKey('voorproef_minder'),
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
              ],
              // c5pkg4 (concurrentie p5-A): the amount a year, with the
              // own tariff only; a grey line when no feed-in costs were
              // entered (the button below opens "Je stroomprijs").
              if (worthText != null) ...[
                const SizedBox(height: 4),
                Text(
                    from != null && from > widget.today.year
                        ? S.voorproefGeldVanaf(worthText, from)
                        : S.voorproefGeld(worthText),
                    key: const ValueKey('voorproef_geld'),
                    style: theme.textTheme.bodyMedium),
                if (noCosts) ...[
                  const SizedBox(height: 4),
                  Text(S.voorproefZonderKosten,
                      key: const ValueKey('voorproef_zonder_kosten'),
                      style: muted),
                ],
              ],
              const SizedBox(height: 4),
              Text(S.voorproefStaffels,
                  key: const ValueKey('voorproef_staffels'), style: muted),
              button,
            ],
          ],
        ),
      ),
    );
  }
}




/// Masterplan batch 8 (P3): "Gemeten door je meter, in de voorgestelde
/// uren: 3,2 kWh van je eigen zon", with how little that covers. Nothing
/// until something was measured.
class _MeasuredLine extends StatefulWidget {
  const _MeasuredLine();

  @override
  State<_MeasuredLine> createState() => _MeasuredLineState();
}

class _MeasuredLineState extends State<_MeasuredLine> {
  late final Future<MeasuredLog?> _log =
      MeasuredLog.load().then<MeasuredLog?>((l) => l, onError: (Object _) => null);

  @override
  Widget build(BuildContext context) => FutureBuilder<MeasuredLog?>(
        future: _log,
        // Animation implementer 5: the line comes after the page is
        // already shown; its room opens in the calm 300 ms of a fold-out
        // instead of the rest jumping down. At once with less movement
        // (no AnimatedSize then: a zero duration asserts).
        builder: (context, snap) =>
            (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
                ? _line(context, snap.data?.since())
                : AnimatedSize(
                    duration: kExpandDuration,
                    curve: kExpandCurve,
                    alignment: AlignmentDirectional.topStart,
                    child: _line(context, snap.data?.since()),
                  ),
      );

  Widget _line(BuildContext context, ({double kwh, int days})? m) {
          if (m == null || m.kwh < 0.05) {
            return const SizedBox.shrink();
          }
          final theme = Theme.of(context);
          return Padding(
            key: const ValueKey('overzicht_gemeten'),
            // Spacing standard (21 Nov 2026): under a card (its 12), 12
            // below as a card has.
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.gemetenEigenZon(S.withKwh(kwhText(m.kwh)))),
                Text(S.gemetenAlleenOpen,
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant)),
              ],
            ),
          );
  }
}

/// Review-100 #59: one name for this screen, on the button on Today and in
/// its own bar. P001-5: "Goedkope uren en tips" only without panels and
/// with cheap hours; else (panels, or one price all day) "Je besparing".
String savingsTitle(Settings s) =>
    !s.hasPanels &&
            s.offGrid == null &&
            (s.tariffSchedule != null || s.dynamicContract)
        ? S.goedkoopTitel
        : S.overzichtTitel;
