import 'dart:math';

import '../config.dart' show cheapEdgeMarginEnabled, ownBatteryRoundTripEnabled;
import '../core/battery.dart';
import '../core/day_plan.dart';
import '../core/dk_grid.dart' show kDkkPerEur;
import '../core/place_clock.dart';
import '../core/pv_system.dart' show WeatherStep;
import '../core/price_advice.dart';
import '../core/run_clock.dart' show runTimerUnknownIn;
import '../core/run_view.dart';
import '../core/sun_gain.dart';
import '../core/tariff.dart';
import '../core/week_ahead.dart';
import '../core/why.dart';
import '../data/brightsky.dart' show mostlyEstimated;
import '../data/day_prices.dart'
    show
        PriceMarket,
        PriceZone,
        kNlPriceSource,
        priceZoneFor,
        pricesFetchedAt;
import '../data/own_price.dart' show ownPriceSourceOf;
import '../data/earn_back.dart'
    show hourlyKeptHere, shownAmount, sunWorthRows;
import '../data/savings.dart';
import '../data/settings.dart';
import 'own_price_text.dart';
import 'settings_screen.dart' show SettingsSpot;
import '../l10n/strings.dart';
import 'savings_screen.dart' show moneyText;
import 'detail_number_field.dart' show trimmedDecimal;
import 'why_sheet.dart';
import 'today/live_line.dart' show liveMeasuredWhyLine;
import 'today/tariff_day.dart' show trivialMoney;

// The words of "Waarom dit moment?" and "Zo rekenen we" (internal notes
// iedereen-besparen.md §0b), built from the same figures the card shows:
// the plan's own facts (core/why.dart) and the savings the card counted.

/// kWh with two decimals ("0,65"): the sums are checked by hand.
String whyKwh(double kwh) => S.decimal(kwh, digits: 2);

/// An amount per kWh in [iso]: cents, or a tenth of a cent for small
/// exchange prices ("€0,045"); whole units for a currency without cents.
String perKwhText(String iso, double v) =>
    S.moneyEstimate(iso, v, digits: perKwhDigits(iso, v));

/// A price per kWh the user typed, with the decimals it was typed with
/// ("€0,2649", "¥8.5"): a sum that shows the parts of an own tariff can
/// then be checked by hand. As [perKwhText] when that already says it all.
String typedPerKwh(String iso, double v) {
  bool holds(int digits) =>
      (double.parse(v.toStringAsFixed(digits)) - v).abs() < 1e-9;
  return holds(perKwhDigits(iso, v)) || !holds(4)
      ? perKwhText(iso, v)
      : S.moneyIso(iso, S.perKwhInput(v, iso));
}

/// The decimals [perKwhText] writes [v] with (update 1, C50, u1money:
/// none for a currency without decimals, "VND 2500").
int perKwhDigits(String iso, double v) {
  final own = currencyDecimals(iso);
  if (own == 0) return 0;
  if (own > 2) return own;
  // update 4 (a50 #42): a third digit only when it says something:
  // €0,07 stays "€0,07" (as Settings and the price strip write it), not
  // "€0,070"; €0,045 keeps "€0,045".
  if (v.abs() >= 0.1 || ((v * 100).round() / 100 - v).abs() < 1e-9) {
    return 2;
  }
  return 3;
}

/// An amount as the cards write it ([moneyText]), never empty. A small
/// amount above zero that rounds to nothing gets one more digit
/// ("€0,004", as [perKwhText] writes small prices), so a sum never ends
/// in "€0,00" while it is more.
String amountText(String iso, double v) {
  final card = moneyText(iso, v);
  if (card != null) return card;
  final own = currencyDecimals(iso);
  final cents = own == 0 ? 0 : max(own, 2);
  if (v <= 0 || !v.isFinite) return S.moneyEstimate(iso, 0, digits: cents);
  // Update 1 (u1money, dim 28): a currency without decimals drops them
  // in [Strings.moneyEstimate]; the one extra digit is written here, so
  // 0,3 yen is not "0 yen".
  if (own == 0) return S.moneyIso(iso, S.decimal(v, digits: 1));
  return S.moneyEstimate(iso, v, digits: cents + 1);
}

/// A clock hour as the app writes times ("07:00").
String hourText(int h) => hhmm(DateTime(2000, 1, 1, h));

/// Group W (round 5): the total under a sum per year ("In 2026: …",
/// "In 2027: …"), as the card writes it ([amountText]). When the parts
/// as written do not add up to it (€0,49 + €0,49 under €0,99, each
/// rounded on its own), "≈" goes before it, as [kwhTimes] does.
String yearsTotal(String iso, List<double> parts) {
  final total = parts.fold<double>(0, (a, v) => a + v);
  final text = amountText(iso, total);
  final shownParts =
      parts.fold<double>(0, (a, v) => a + shownAmount(iso, v));
  return (shownAmount(iso, shownParts) - shownAmount(iso, total)).abs() < 1e-9
      ? text
      : '≈ $text';
}

/// "0,62 kWh × €0,22 = €0,14".
///
/// GROUP-F (persona 52, an engineer with a calculator): the sum adds up
/// with the numbers as written. "2,27 kWh × €0,23 = €0,53" was 2,27 ×
/// 0,2349 rounded (2,27 × 0,23 is 0,52): the price then gets one or two
/// more digits ("€0,235"); a sum that still does not add up says "≈".
String kwhTimes(double kwh, String iso, double perKwh, double result) {
  final total = amountText(iso, result);
  final shownKwh = double.parse(kwh.toStringAsFixed(2));
  final base = perKwhDigits(iso, perKwh);
  // A currency without decimals never gets extra digits (they would not
  // be written: [Strings.moneyEstimate]).
  final most = currencyDecimals(iso) == 0 ? 0 : max(base, 4);
  for (var digits = base; digits <= most; digits++) {
    final shownPer = double.parse(perKwh.toStringAsFixed(digits));
    if (amountText(iso, shownKwh * shownPer) != total) continue;
    final per = digits == base
        ? perKwhText(iso, perKwh)
        : S.moneyEstimate(iso, perKwh, digits: digits);
    return '${S.withKwh(whyKwh(kwh))} × $per = $total';
  }
  return '${S.withKwh(whyKwh(kwh))} × ${perKwhText(iso, perKwh)} ≈ $total';
}

/// What one kWh of own sun is worth here, and where that comes from:
/// the own tariff (price − export + feed-in costs) or the country's
/// estimate (its low end). While it nets with feed-in costs: those, and
/// what it is worth after ([today]'s year against [SavingsGap.fromYear]).
List<WhyLine> moneyBasis(SavingsChoice choice, Settings s, {DateTime? today}) {
  final g = choice.gap;
  if (g == null) return const [];
  // The prices of the day the sum counts: around a price that changes on
  // a date, the sum and its parts are of the same tariff.
  final own = s.ownTariffOn(today ?? placeNow());
  String per(double v) => perKwhText(g.currency, v);
  String typed(double v) => typedPerKwh(g.currency, v);
  // R3-C (review 6, §1.11): paid per hour for what goes back: the day's
  // own gap, not one fixed feed-in price.
  if (choice.own && s.exportHourlyHere) {
    return [WhyLine(S.somUurTerug(per(g.low)))];
  }
  final year = (today ?? placeNow()).year;
  final cost = g.whileNetting;
  if (choice.own && cost != null) {
    final nettingNow = g.fromYear == null || year < g.fromYear!;
    return [
      if (nettingNow) WhyLine(S.somSalderenKosten(per(cost))),
      if (g.fromYear != null) ...[
        if (nettingNow)
          WhyLine(S.besparingEigenKosten(per(cost), per(g.low), g.fromYear!)),
        if (own != null && own.price != null && own.export != null)
          WhyLine(S.somEigenTariefKosten(typed(s.otherwiseBandPrice ?? own.price!),
              typed(own.export!), typed(cost), per(g.low))),
      ],
      // update 4 (a50 #22): no "Rekent je leverancier in blokken?": the
      // user chose "Per kWh" (a fixed amount or tiers never get here).
    ];
  }
  if (choice.own && own != null && own.price != null && own.export != null) {
    final c = asksExportCost(s.country) ? own.exportCost : null;
    if (c != null && c > 0) {
      return [
        WhyLine(S.somEigenTariefKosten(
            typed(s.otherwiseBandPrice ?? own.price!),
            typed(own.export!), typed(c), per(g.low))),
      ];
    }
    return [
      WhyLine(S.somEigenTarief(
          typed(s.otherwiseBandPrice ?? own.price!),
          typed(own.export!), per(g.low))),
    ];
  }
  return [
    WhyLine(S.somSchatting(S.gapText(g), perKwhText(g.currency, g.low))),
  ];
}

/// The sources behind an own-sun saving: the weather, the country's
/// estimate when that is what it counts with, and the feed-in costs when
/// they are in it ([settings]' own tariff).
List<String> sunSources(SavingsChoice? choice, [Settings? settings]) => [
      S.weerdata,
      if (choice != null && choice.gap != null && !choice.own) S.bronSchatting,
      if (choice != null &&
          choice.own &&
          choice.gap != null &&
          (choice.gap!.whileNetting != null ||
              (settings != null &&
                  asksExportCost(settings.country) &&
                  settings.ownTariff?.gapWhileNetting != null)))
        S.bronTerugleverkosten,
    ];

/// "Zo rekenen we" for an own-sun saving of [savedKwh] (what counted as
/// extra over an ordinary moment) worth [money]: the sum, the price, the
/// comparison, what is not counted. [head]: lines before the sum (per run,
/// or the runs of a period). [logged]: from the log ("Aangezet").
Why sunSavingWhy(
    {required Settings settings,
    required double savedKwh,
    List<WhyLine> head = const [],
    bool logged = false,
    DateTime? today,
    Map<int, double>? byYear}) {
  // P053-4: the choice as it holds on [today] (a plan for 1 January
  // counts at the new year's worth).
  final choice = today == null ? settings.savings : settings.savingsAt(today);
  final g = choice.gap;
  final day = today ?? placeNow();
  // While it nets, the feed-in costs are what counts now.
  final per = g?.lowIn(day.year);
  // Update 2 (u2money, D32): paid per hour for export with figures kept
  // per year: the sum at those, as every card counts it, also without
  // today's gap; not "Vandaag is dat …" nor "met je prijzen van nu".
  // Only for runs already counted ([logged]); a plan is today's.
  final kept =
      logged && hourlyKeptHere(settings) && settings.currency != null;
  // Group W (round 5): years with an amount while today has none (the
  // rule book's amount ran out): their sum, in the place's currency.
  final cur = kept
      ? settings.currency
      : g?.currency ??
          (byYear != null && choice.none == NoMoney.unknown
              ? settings.currency
              : null);
  // Since the start over more than one year ([byYear]): each year at what
  // a kWh was worth then, as the card counts it ([sunWorthRows]).
  final rows = (byYear == null && !kept) || cur == null
      ? const <({int year, double kwh, double per})>[]
      : [
          for (final r in sunWorthRows(
              settings, byYear ?? {day.year: savedKwh}, day))
            if (r.perKwh != null && r.currency == cur)
              (year: r.year, kwh: r.kwh, per: r.perKwh!)
        ];
  // Update 2 (u2money, low of dim. 31): a past year that counts at
  // another value than a kWh of now (it netted then): its own basis, as
  // that year's choice gives it, and not "met je prijzen van nu".
  final pastOther = [
    for (final r in rows)
      if (r.year < day.year && (per == null || (r.per - per).abs() > 1e-9))
        r.year
  ];
  return Why(
    title: S.zoRekenenWe,
    lines: [
      ...head,
      if (rows.length > 1) ...[
        for (final r in rows)
          WhyLine(S.somInJaar(r.year,
              ltrPart(kwhTimes(r.kwh, cur!, r.per, r.kwh * r.per)))),
        WhyLine.sum(yearsTotal(cur!, [for (final r in rows) r.kwh * r.per]),
            strong: true),
      ] else if (rows.length == 1)
        WhyLine.sum(
            kwhTimes(rows.single.kwh, cur!, rows.single.per,
                rows.single.kwh * rows.single.per),
            strong: true)
      else if (g != null && per != null)
        WhyLine.sum(kwhTimes(savedKwh, g.currency, per, savedKwh * per),
            strong: true)
      // Logic round 3: nothing counts yet (it nets without feed-in
      // costs), but the card says what the kWh are worth once netting
      // ends ([Strings.waardVanaf]): that sum, so it can be checked.
      else if (g != null && g.fromYear != null && g.low > 0)
        WhyLine.sum(
            kwhTimes(savedKwh, g.currency, g.low, savedKwh * g.low),
            strong: true),
      if (!kept)
        ...() {
          final seen = <String>{};
          return [
            for (final y in pastOther)
              ...moneyBasis(settings.savingsAt(DateTime(y, 12, 31, 12)),
                  settings,
                  today: DateTime(y, 12, 31, 12)),
            ...moneyBasis(choice, settings, today: day),
          ].where((l) => seen.add(l.text));
        }(),
      // R6-B (review 6, §1.3): with a home battery of a known size every
      // run counts as what the house takes less from the grid.
      if (settings.homeBatterySpec != null)
        WhyLine(S.accuBesparing(
            hourText(kOrdinaryFromHour), hourText(kOrdinaryUntilHour)))
      // c5pkg5 (p7): the plug-in battery of a known size counts the same.
      else if (settings.estimateBattery != null)
        WhyLine(S.accuStekkerBesparing(
            hourText(kOrdinaryFromHour), hourText(kOrdinaryUntilHour)))
      else
        WhyLine(S.zonVergelijk),
      if (logged) WhyLine(S.somAlleenGemarkeerd(S.gedaan, S.timerGezet)),
      // Group M (126): no price history is kept ([sunMoneyByYear]): runs
      // counted earlier are valued at the prices of now, so a new tariff
      // moves this total. Said, so the change is no surprise.
      if (logged && g != null && !kept && pastOther.isEmpty)
        WhyLine(S.somPrijsVanNu),
      // R6-B (§1.3): "…en wat een thuisbatterij doet" no longer holds
      // once the battery is counted.
      if (settings.estimateBattery == null) WhyLine(S.somNietGeteld),
    ],
    sources: sunSources(choice, settings),
  );
}

/// "Dit plan scheelt je …": per run its extra own sun, then the sum.
/// [starts]: the start each row shows ([DayPlan.gainKwhAt]); null: the
/// planned starts.
///
/// [day]: the plan's day (P053-4), so tomorrow's plan on 31 December is
/// valued at the new year's worth, as its runs count once logged.
///
/// The lines add up to the figure above them: runs moved to a later start
/// share the sun as the total counts it ([DayPlan.gainKwhAt]), and with a
/// home battery of a known size the runs from the battery are in both.
Why planSavingWhy(DayPlan plan, Settings settings,
    {Map<String, DateTime>? starts, DateTime? day}) {
  final shown = plan.runsAt(starts ?? const {});
  final perRun = [
    for (final r in shown)
      (
        id: r.appliance.id,
        kwh: plan.savedKwhOf(r.appliance.id, r.startUtc, runs: shown)
      ),
    if (settings.estimateBattery != null)
      for (final e in (plan.battery?.runSavedKwh ?? const {}).entries)
        (id: e.key, kwh: e.value),
  ];
  return sunSavingWhy(
    settings: settings,
    today: day == null ? null : DateTime(day.year, day.month, day.day, 12),
    savedKwh: perRun.fold(0.0, (a, r) => a + r.kwh),
    head: [
      for (final r in perRun)
        WhyLine(S.veld(
            S.applianceName(r.id), S.approxKwh(whyKwh(r.kwh)))),
    ],
  );
}

/// How old the forecast is, and whether its sun is estimated from clouds.
/// update 4 (u4infra, a50 #31): on the typical day ([typical]: no
/// forecast at all) that it is an ordinary day for the time of year, never
/// "we estimate the sun from the clouds" (no cloud cover is known then).
List<String> forecastUncertainty(String? since, List<WeatherStep> steps,
        {bool typical = false}) =>
    typical
        ? [S.gewoneDagLabel]
        : [
            if (since != null) S.waaromSchatting(since),
            if (mostlyEstimated(steps)) S.schattingBewolking,
          ];

/// "Je timer kan hooguit 12 uur vooruit. Daarom zet je hem vanaf morgen
/// 07:00.": always a clock time in this sentence, in the awake hours where
/// the run allows it ([wakeSettableFrom]), as the row's reminder.
String _reachFrom(
    Duration max, DateTime fromUtc, DateTime startUtc, DateTime nowUtc) {
  final from = wakeSettableFrom(fromUtc, startUtc);
  final t = clockAt(from);
  return S.regelTimerVanaf(
      S.uren(max),
      sameDate(placeFields(from), placeFields(nowUtc)) ? t : S.morgenTijd(t));
}

/// Why the machine starts well before or after the best moment: its timer
/// goes in steps of hours ([timerStepShift]); and when setting it does give
/// that moment. Null when the timer is not known: the row then names the
/// planned time itself.
WhyLine? timerStepLine(Settings settings, RunView view, DateTime nowUtc) {
  if (runTimerUnknownIn(settings, view)) return null;
  final d = timerStepShift(view, nowUtc);
  if (d == null) return null;
  final at = d.setAtUtc;
  final step = view.run.appliance.timerStep.inMinutes;
  return WhyLine([
    step == 60
        ? S.timerMerkStapUur
        : oneStop(S.timerMerkStapVan(S.halveUren(step))),
    S.aiStapGevolg(clockAt(round5(d.realUtc)), clockAt(d.bestUtc)),
    if (at != null) S.aiStapPrecies(clockAt(at)),
  ].join(S.zinTussen));
}

/// The timer's reach for [view]'s appliance, or null without a timer or
/// without a limit.
///
/// [assumed] (R5-B, user test: "dat heb ik nooit gezegd"): the timers
/// were never confirmed by the user, so the line ends with where to
/// change them.
WhyLine? timerReachLine(RunView view, DateTime nowUtc,
    {bool assumed = false, Settings? settings}) {
  final a = view.run.appliance;
  final max = a.maxTimerAhead;
  if (a.timerKind == TimerKind.none || max == null) return null;
  final from = view.settableFromUtc;
  final where = assumed
      ? ' ${S.kloptNietPad(S.instellingen, S.grpApparaten)}'
      : '';
  final fix = assumed && settings != null
      ? (settings: settings, spot: SettingsSpot.appliances)
      : null;
  if (view.instr.beyondTimerRange && from != null) {
    return WhyLine(_reachFrom(max, from, view.run.startUtc, nowUtc) + where,
        fix: fix);
  }
  // R5-B / kernflow: a default the user never chose is not "Je timer
  // reikt …" but what the app assumes.
  return WhyLine((assumed
          ? S.regelTimerAanname(S.uren(max))
          : S.regelTimerPast(S.uren(max))) +
      where,
      fix: fix);
}

/// The date on the town's clock of [utc].
DateTime _localDay(DateTime utc) {
  final w = placeTime(utc);
  return DateTime(w.year, w.month, w.day);
}

/// "0,27 kWh × € 0,22 = € 0,06" for the extra kWh of one run, at what a
/// kWh used at home saves now ([SavingsGap.lowIn]); null without an
/// amount (netting, an unknown battery, hourly prices).
WhyLine? _runMoneyLine(Settings settings, double savedKwh, DateTime day) {
  // P053-4: at the run's own day, as it counts once logged.
  final choice = settings.savingsAt(day);
  final g = choice.gap;
  final per = g?.lowIn(day.year);
  if (g == null || per == null || per <= 0 || savedKwh < 0.005) return null;
  // Core batch (P052-1): the app's one money floor, as the plan's figure
  // on Today (no half-cent sums).
  if (trivialMoney(g.currency, savedKwh * per)) return null;
  return WhyLine.sum(kwhTimes(savedKwh, g.currency, per, savedKwh * per));
}

/// "Waarom dit moment?" for a run on the sun plan: the own sun it gets,
/// an ordinary moment's, the difference; the rules that placed it; how
/// sure it is; the weather source.
Why sunRunWhy(
    {required DayPlan plan,
    required RunView view,
    required Settings settings,
    required DateTime nowUtc,
    required List<WeatherStep> steps,
    String? forecastSince,
    bool homecoming = false,
    DateTime? startUtc,
    DateTime? readyUtc,
    bool typical = false}) {
  final id = view.applianceId;
  // Logic round 3: at the start the row shows, as "Aangezet" counts it.
  // update 4 (a50 #4): [startUtc] is that start (a hand start while the
  // timer is not known); without it the timer's start.
  final at = startUtc ?? view.shownStartUtc;
  final f = sunRunFacts(plan, id, atUtc: at);
  final offGrid = settings.offGrid != null;
  final battery = plan.battery?.gain;
  final idx = plan.runs.indexWhere((r) => r.appliance.id == id);
  final after = plan.afterSunPct(id);
  final reach =
      // update 4 (#13): the card on Today does not ask the reach.
      timerReachLine(view, nowUtc,
          assumed: timerReachAssumed(settings, id), settings: settings);
  // R5-B (user test): "Je zei …" only for what the user answered. While
  // the question "is er overdag iemand thuis?" is still open, the app
  // says that it assumes so, and where to change it.
  final homeAssumed = settings.openAsks.contains(Settings.askHome);
  // SLOT-LOGICA (backlog L5): on a day nobody is home, a run that needs
  // someone (the dryer) starts when they come home (buildDayPlan,
  // `homeAt`). Standing right at that moment it waits for the people, not
  // for the run before it: "Twee apparaten warmen nooit tegelijk op" named
  // the wrong reason. The line "… de droger draait alleen als er iemand
  // thuis is" below says the right one.
  final ownRun = idx < 0 ? null : plan.runs[idx];
  final homeAnchor = ownRun == null
      ? null
      : settings.anchorEndUtcFor(_localDay(ownRun.startUtc));
  final atHomecoming = ownRun != null &&
      ownRun.appliance.needsSomeoneHome &&
      homeAnchor != null &&
      !settings.homeOn(_localDay(ownRun.startUtc)) &&
      ownRun.startUtc == roundToHalfHour(homeAnchor, up: true);
  // A long steady load lies around the sunniest hours, beside the others:
  // no place after the window, and not one after the other.
  final longLoad = ownRun != null && isLongLoad(ownRun.appliance);
  final rules = <WhyLine>[
    if (longLoad)
      WhyLine(S.regelBesteStart)
    // Update 1, C47 (u1today): one share per sheet. The run's own share
    // ([waaromDak], the planner's model) stands above; the gate's share
    // (another model) is not repeated next to it.
    else if (after != null && f != null)
      WhyLine(S.regelNaVensterZon)
    else if (after != null)
      WhyLine(S.regelNaVenster(after, (kAfterSunMinShare * 100).round()))
    else if (dryerWaitsForWasher(plan, id))
      WhyLine(S.regelNaWas)
    else if (homecoming && readyUtc != null)
      WhyLine(S.regelThuiskomst(clockAt(readyUtc)))
    else if (idx == 0 && plan.anchoredRun == null)
      WhyLine(S.regelBesteStart)
    else if (idx > 0 && !atHomecoming)
      WhyLine(S.regelNaElkaar),
    ?reach,
    ?timerStepLine(settings, view, nowUtc),
    // r5-a (review 5, §2.6): the day's entry of the week schedule, as
    // the plan used it.
    if (homeAssumed && settings.homeOn(_localDay(at)))
      WhyLine('${S.aannameThuis} '
          '${S.kloptNietPad(S.instellingen, S.grpMeldingenThuis)}',
          fix: (settings: settings, spot: SettingsSpot.home))
    else
      WhyLine(S.regelThuis(
          thuis: settings.homeOn(_localDay(at)))),
    if (offGrid) WhyLine(S.regelOffGrid),
  ];
  final plain =
      f != null && (after == null || longLoad) && !offGrid && f.sunPct >= 50;
  // Core batch (P052-1): a money sum comes with its basis (where the
  // price per kWh comes from) and its source.
  // The basis and the sources are those of the run's own day too: on
  // 31 December tomorrow's sum counts at the new year's worth.
  final runDay = _localDay(at).add(const Duration(hours: 12));
  final money = f != null && battery == null && !offGrid && f.savedShownKwh > 0
      ? _runMoneyLine(settings, f.savedShownKwh, runDay)
      : null;
  return Why(
    title: S.waaromMoment,
    // A-23 (cluster epsilon): the own sun of the moment is the sun model's
    // and the planner's; with money, the battery or off-grid it is not.
    inPackage: money == null && battery == null && !offGrid,
    lines: [
      if (f != null) ...[
        // R6-B (review 6, §1.16, E-32): three fixed words for the three
        // kWh of one run: "gebruikt", "van je dak" (here), "extra door
        // het tijdstip" (the saving, below).
        // R3-D (review 6, §4.9): first one plain sentence, then the
        // figures under "Zo rekenen we". Only where it is true: a run in
        // the sunny window that the sun covers for half or more.
        if (plain) ...[
          WhyLine(S.waaromEenvoudig(bijnaAlles: f.sunPct >= 85),
              strong: true),
          WhyLine.heading(S.zoRekenenWe),
        ],
        // R5-B (user test, 2): the first of the three words, with its
        // number, so the three add up on one screen.
        WhyLine(S.waaromGebruikt(S.approxKwh(whyKwh(f.runKwh)))),
        // P052-3 (open findings, 30 Nov 2026): without the user's own
        // kWh per run the figure above is a usual run, not a measurement;
        // the sheet says so and where it can be changed.
        if (view.run.appliance.runKwh == null &&
            view.run.appliance.id != Appliance.dryer.id)
          WhyLine('${S.gebruiktAanname} '
              '${S.kloptNietPad(S.instellingen, S.grpApparaten)}',
              fix: (settings: settings, spot: SettingsSpot.appliances)),
        WhyLine(
            S.waaromDak(whyKwh(f.sunKwh), f.sunPct,
                balkon: settings.plugInSolar),
            strong: !plain),
        if (battery == null) ...[
          // With its kWh, so the difference below can be checked by hand.
          WhyLine(S.waaromGewoon(whyKwh(f.ordinaryKwh), f.ordinaryPct,
              hourText(kOrdinaryFromHour), hourText(kOrdinaryUntilHour))),
          // a25fix1 (texts-2): the difference of the two numbers as
          // written ([SunRunFacts.savedShownKwh]), and its money from
          // the same number, so every sum on the sheet adds up by hand.
          if (!offGrid && f.savedShownKwh > 0) ...[
            WhyLine(S.waaromTijdstip(whyKwh(f.savedShownKwh))),
            // R5-B (user test, 2): how kWh becomes money: the extra kWh
            // × what a kWh used at home saves now, as "Zo rekenen we" in
            // the overview counts it. Only where the app has an amount.
            if (money != null) ...[
              money,
              ...moneyBasis(settings.savingsAt(runDay), settings,
                  today: runDay),
            ],
          ],
        ] else ...[
          // R6-B (§1.3): with a home battery of a known size the saving is
          // what the house takes less from the grid, not the difference
          // in own sun (the battery had kept that sun too).
          if (f.savedKwh >= 0.005)
            WhyLine(S.waaromTijdstip(whyKwh(f.savedKwh))),
          WhyLine(S.accuBesparing(
              hourText(kOrdinaryFromHour), hourText(kOrdinaryUntilHour))),
        ],
      ],
      ...rules,
      // KOPPEL-1 (koppelen §1.4): next to the expectation, what the
      // linked meter or inverter measured, only while it is fresh.
      ?liveMeasuredWhyLine(nowUtc, steps: steps),
    ],
    uncertain: forecastUncertainty(forecastSince, steps, typical: typical),
    sources:
        money != null
            ? sunSources(settings.savingsAt(runDay), settings)
            : [S.weerdata],
  );
}

/// A grey day: why no time ("te weinig zon", [DayPlan.tooLittleKwh]) or
/// why wait ("bewaar de was voor …", [kWaitMinKwh]). Null when the day's
/// advice has no figure behind it.
/// [text] with its first letter as a capital (review 9 #3).
String sentenceStart(String text) =>
    S.capitalFirst(text);

Why? greyDayWhy(
    {required DayPlan plan,
    required WeekOutlook week,
    required int tab,
    required DateTime nowUtc,
    required List<WeatherStep> steps,
    String? forecastSince,
    bool typical = false,
    // Fixer 7 (r11): without a washing machine or dryer the advice is
    // "wacht met je apparaten" (today.dart), so no "was" or "bewaar".
    bool laundry = true}) {
  final advice = week.lowSunAdvice(tab, nowUtc);
  final lines = <WhyLine>[];
  if (plan.tooLittleSun &&
      plan.tooLittleKwh != null &&
      advice.kind != LowSun.waitFor) {
    // A few watt-hours: three decimals, so it never reads "0,00".
    lines.add(WhyLine(S.waaromTeWeinig(
        // u1today (dim 25 low): floored, so a gain just under the
        // threshold never reads as the threshold itself.
        S.decimal(max(0.0, (plan.tooLittleKwh! * 1000).floor() / 1000),
            digits: 3),
        S.decimal(kTooLittleSunKwh, digits: 2))));
  } else if (advice.kind == LowSun.waitFor && tab < week.days.length) {
    final d = advice.day!;
    final r = week.days[tab];
    final dw = d.washKwh, rw = r.washKwh;
    if (dw == null || rw == null) return null;
    // Review 9 #3 (R9B): the day in its case ("w środę", "hétfőn"), with
    // a capital: the sentence starts with it.
    final dag = sentenceStart(S.opDag(d.day.weekday));
    // Update 1, C47 (u1today): the 0,2 kWh rule ([kWaitMinKwh]) is only
    // checked from a "weinig zon" day (bestWashDay). From a day without a
    // window the later day was named for its better word: then say that,
    // not a rule its own figures may break.
    lines.add(WhyLine(r.verdict == DayVerdict.weinigZon
        ? (laundry ? S.waaromBewaar : S.waaromWacht)(dag, whyKwh(dw),
            whyKwh(rw), S.decimal(kWaitMinKwh, digits: 1),
            isToday: tab == 0)
        : (laundry ? S.waaromBewaarZonniger : S.waaromWachtZonniger)(
            dag, whyKwh(dw), whyKwh(rw),
            isToday: tab == 0)));
  } else {
    return null;
  }
  return Why(
    title: S.waarom,
    lines: lines,
    uncertain: forecastUncertainty(forecastSince, steps, typical: typical),
    sources: [S.weerdata],
    // A-23 (cluster epsilon): the sun of the day, the sun model's and
    // the planner's (day_plan.dart, kTooLittleSunKwh). Tester (30 Nov
    // 2026): not "bewaar de was voor …": that rule (kWaitMinKwh) and the
    // days' kWh are core/week_ahead.dart, which is not in the package
    // (app/tool/export_rekenregels.sh).
    inPackage: advice.kind != LowSun.waitFor,
  );
}

/// Where the hours and prices of a fixed-hours contract come from.
List<String> tariffSources(TariffSchedule t) {
  final p = t.preset;
  return [
    // Under the heading "Bronnen": the name alone, no "Bron:".
    if (p != null) p.source,
    if (t.ownPrices.isNotEmpty || t.ownPrice != null)
      S.somPrijzenEigen
    else if (p?.priceSource case final String src)
      S.somPrijzenVast(src),
  ];
}

/// The comparison of a price saving: 07:00–22:00, or the own habit.
String priceComparison(Settings s) => s.habit == null
    ? S.goedkoopUitleg
    : S.goedkoopUitlegGewoonte(
        '${hourText(s.habit!.fromHour)}–${hourText(s.habit!.toHour)}');

/// "0,65 kWh × (€0,31 − €0,12) = €0,12".
///
/// Update 1, C50 (u1money): the sum adds up with the numbers as written,
/// as [kwhTimes] does: both prices get more digits until it does, else
/// "≈" instead of "=" ("0,65 kWh × (€0,31 − €0,12)" is €0,12, not the
/// €0,13 of the unrounded prices).
String priceSum(PriceRunFacts f, String iso) {
  final total = amountText(iso, f.saved);
  final kwh = S.withKwh(whyKwh(f.kwh));
  final shownKwh = double.parse(f.kwh.toStringAsFixed(2));
  double shown(double v, int digits) =>
      double.parse(v.toStringAsFixed(digits));
  String sum(String normal, String at, String eq) =>
      '$kwh × ($normal − $at) $eq $total';
  final dn = perKwhDigits(iso, f.normal), da = perKwhDigits(iso, f.at);
  if (amountText(iso, shownKwh * (shown(f.normal, dn) - shown(f.at, da))) ==
      total) {
    return sum(perKwhText(iso, f.normal), perKwhText(iso, f.at), '=');
  }
  if (currencyDecimals(iso) != 0) {
    for (var digits = max(dn, da) + 1; digits <= 4; digits++) {
      if (amountText(iso,
              shownKwh * (shown(f.normal, digits) - shown(f.at, digits))) !=
          total) {
        continue;
      }
      return sum(S.moneyEstimate(iso, f.normal, digits: digits),
          S.moneyEstimate(iso, f.at, digits: digits), '=');
    }
  }
  return sum(perKwhText(iso, f.normal), perKwhText(iso, f.at), '≈');
}

/// The sum of [f] ([priceSum]), or in words when the moment is not
/// cheaper than an ordinary one: [runSaving] counts nothing then, and a
/// sum with a negative difference that ends in "= €0,00" would not add up.
///
/// SM-035: a price that ends in a full stop of its own (Danish "kr.")
/// before the sentence's stop gave "0,25 kr.. Dat is …"; one stop then.
WhyLine priceSumLine(PriceRunFacts f, String iso) => f.saved > 0
    ? WhyLine.sum(priceSum(f, iso))
    : WhyLine(oneStop(
        S.somNietGoedkoper(perKwhText(iso, f.at), perKwhText(iso, f.normal))));

/// SM-035: [t] with a doubled full stop made one, where an amount that
/// ends in a stop of its own (Danish "kr.") ends the sentence too. An
/// ellipsis stays.
String oneStop(String t) => t.replaceAll(RegExp(r'(?<!\.)\.\.(?!\.)'), '.');

/// "Waarom dit moment?" for a run on the price ([CheapRun]): the price
/// then against an ordinary moment (fixed hours with prices, or the
/// hourly exchange prices), the rules, the sources.
Why priceRunWhy(
    {required Settings settings,
    required Appliance appliance,
    required DateTime startUtc,
    RunRoom? room,
    StepWorth? stepWorth,
    required DateTime nowUtc,
    required bool isToday,
    TariffSchedule? schedule,
    List<PriceHour> hours = const [],
    bool washerPlanned = false}) {
  final id = appliance.id;
  final name = S.applianceName(id);
  final lines = <WhyLine>[];
  final sources = <String>[];
  final cur = settings.currency;
  if (hours.isNotEmpty) {
    final end = startUtc.add(appliance.programDuration);
    final w = placeTime(startUtc);
    final day = DateTime(w.year, w.month, w.day);
    final f = hourlyRunFacts(hours, startUtc, end, day);
    // A NEM region's file is in AUD per MWh ([PriceZone.isNem]); New
    // Zealand, Japan and Ontario in their own currency
    // ([PriceZone.currency]).
    final zone = priceZoneFor(settings);
    final nem = zone?.isNem ?? false;
    // EIGEN-PRIJS: with the user's own price the hours hold what
    // the user pays (all in), no exchange price: no "Beursprijs" line.
    final ownSource = ownPriceSourceOf(settings);
    if (f != null) {
      // R6-C (review 6, §1.17): in the user's own currency (Denmark:
      // kroner at the fixed rate, as the own formula counts), and with the
      // own formula filled in the all-in price first, the exchange price
      // behind it.
      final dkk = cur == 'DKK';
      final iso = dkk ? 'DKK' : (zone?.currency ?? 'EUR');
      final rate = dkk ? kDkkPerEur : 1.0;
      final own = settings.allInHere;
      final from = placeDateUtc(day.year, day.month, day.day, kOrdinaryFromHour);
      final until = placeDateUtc(day.year, day.month, day.day, kOrdinaryUntilHour);
      // SLOT-LOGICA (backlog L4): the row says what the run costs
      // ("± € 0,12", [allInRunCost]: each piece of the run at the price
      // of its hour, weighed by what the machine uses then). The price
      // here was the mean per minute, without the kWh: multiplied by hand
      // it gave another amount than the row. Now the price is the row's
      // own (its cost per kWh) and the kWh stand under it, so kWh × price
      // is the row's amount. Without a cost (an hour without a price): the
      // mean per minute, as before.
      final ownKwh = settings.planContext().runKwh(id);
      final ownCost = own == null || ownKwh <= 0
          ? null
          : allInRunCost(
              id, startUtc, appliance.programDuration, ownKwh, hours, own);
      final ownAt = own == null
          ? null
          : ownCost != null
              ? ownCost / ownKwh
              : allInMean(hours, own,
                  // Logic round 1: as long as the run lies in each hour,
                  // as [hourlyRunFacts].
                  weight: (h) => runOverlapMinutes(h, startUtc, end));
      final ownNormal = own == null
          ? null
          : allInMean(
              hours.where((h) =>
                  !h.startUtc.isBefore(from) && h.startUtc.isBefore(until)),
              own);
      final withOwn = own != null && ownAt != null && ownNormal != null;
      if (withOwn) {
        lines.add(WhyLine(
            oneStop(S.allInBeurt(
                perKwhText(own.currency, ownAt),
                perKwhText(own.currency, ownNormal),
                hourText(kOrdinaryFromHour),
                hourText(kOrdinaryUntilHour))),
            strong: true));
        // P052-2: the sum behind the row's "± € 0,12", right under its
        // price, as every other sheet gives it.
        if (ownCost != null) {
          lines.add(WhyLine.sum(
              kwhTimes(ownKwh, own.currency, ownAt, ownCost)));
        }
      }
      // Our own estimate ([kPriceEstimate]): "geschatte prijs" with its
      // band ("waarschijnlijk tussen ... en ..."), never "Beursprijs".
      // Without a band (an older file) no estimated amount at all.
      final lo = f.loEurKwh, hi = f.hiEurKwh;
      if (ownSource == null && (zone?.estimate ?? false)) {
        if (lo != null && hi != null) {
          lines.add(WhyLine(
              oneStop(S.schattingBeurt(
                  perKwhText(iso, f.atEurKwh * rate),
                  perKwhText(iso, lo * rate),
                  perKwhText(iso, hi * rate),
                  perKwhText(iso, f.normalEurKwh * rate),
                  hourText(kOrdinaryFromHour),
                  hourText(kOrdinaryUntilHour))),
              strong: !withOwn));
          lines.add(WhyLine(S.beursZonder(net: f.withGrid)));
        }
      } else if (ownSource == null) {
        // Legal review 23-12-2026, section 3.5: New Zealand's hours are a
        // forecast: "Verwachte groothandelsprijs tijdens de beurt".
        lines.add(WhyLine(
            oneStop(((zone?.forecastPrices ?? false)
                    ? S.beursBeurtVerwacht
                    : S.beursBeurt)(
                perKwhText(iso, f.atEurKwh * rate),
                perKwhText(iso, f.normalEurKwh * rate),
                hourText(kOrdinaryFromHour),
                hourText(kOrdinaryUntilHour))),
            strong: !withOwn));
        lines.add(WhyLine(S.beursZonder(net: f.withGrid)));
      }
    }
    // E3 (prijs1): today's own window, as the plan used it.
    if (settings.specialToday case final w?) {
      lines.add(WhyLine(S.specialWaarom(
          w.avoid, clockAt(w.startUtc), clockAt(w.endUtc))));
    }
    // AEMO's credit for a NEM region ("Bron: AEMO"), the Dutch prices'
    // own source behind [kNlPrices] ([kNlPriceSource]), else Energinet's.
    // EIGEN-PRIJS: "Bron: Tibber (je eigen contract)", "Bron: evcc (bij
    // je thuis)".
    // New Zealand, Japan, Ontario: "Bron: Electricity Authority", "Bron:
    // JEPX", "Bron: IESO" ([PriceZone.creditName]).
    final credit = zone?.creditName;
    sources.add(ownSource != null
        ? ownPriceSourceText(ownSource)
        : nem
            ? S.prijsBronAemo
            // Our own estimate ([kPriceEstimate]): "geschatte prijs".
            : (zone?.estimate ?? false)
                ? S.prijsSchattingBron
                // Legal review 23-12-2026, section 1.9: New Zealand's
                // line with "CC BY 4.0" and that the app ranks them.
                : zone?.market == PriceMarket.nz
                    ? S.prijsBronNz
                    // Its review (E2): the IESO's copyright notice.
                    : zone?.market == PriceMarket.ieso
                        ? S.prijsBronIeso
                        : zone?.market == PriceMarket.pse
                            ? psePriceSource()
                            : credit != null
                                ? S.bron(credit)
                                : zone == PriceZone.nl
                                    ? S.bron(kNlPriceSource)
                                    : S.prijsBron);
  } else if (schedule != null) {
    final kwh = settings.planContext().runKwh(id);
    final f = cur == null
        ? null
        : priceRunFacts(schedule, id, startUtc, kwh,
            length: appliance.programDuration, habit: settings.habit);
    if (f != null && cur != null) {
      lines.add(WhyLine(S.somOpMoment(name, perKwhText(cur, f.at)),
          strong: true));
      final h = settings.habit;
      lines.add(WhyLine(h == null
          ? S.somGewoonMoment(hourText(kOrdinaryFromHour),
              hourText(kOrdinaryUntilHour), perKwhText(cur, f.normal))
          : S.somGewoonte('${hourText(h.fromHour)}–${hourText(h.toHour)}',
              perKwhText(cur, f.normal))));
      lines.add(priceSumLine(f, cur));
    } else {
      lines.add(WhyLine(
          // a25fix1 (time-1): the hour from the town's own fields.
          S.veld(S.bandNaam(schedule.bandAt(placeFields(startUtc))),
              clockAt(startUtc)),
          strong: true));
      // A short cheap night: the run begins before it, under "Vannacht
      // goedkoop: 02:00–05:00".
      if (cheapPartOf(schedule, startUtc, appliance.programDuration)
          case final part?) {
        lines.add(WhyLine(S.waaromDeelsGoedkoop(
            windowText(part.fromUtc, part.toUtc))));
      }
      // SLOT-LOGICA (group U, open): without prices there is no sum,
      // so no "Vergeleken met de gemiddelde prijs van 07:00 tot 22:00"
      // either: a comparison without a number under "Goedkope uren:
      // 23:00" compared nothing. With prices the sum above says it.
    }
    // E4 (prijs1): the margin at the edge of the cheap hours, an own
    // choice; and honestly when the program did not fit with it.
    if (cheapEdgeMarginEnabled &&
        schedule.bandAt(placeFields(startUtc)).cheap) {
      final min = kCheapEdgeMargin.inMinutes;
      lines.add(WhyLine(
          runAtCheapEdge(schedule, startUtc, appliance.programDuration)
              ? S.margeRandPastNiet(min)
              : S.margeRand(min)));
    }
    // E3 (prijs1): today's own window, as the plan used it.
    if (schedule.special case final w?) {
      lines.add(WhyLine(S.specialWaarom(
          w.avoid, clockAt(w.startUtc), clockAt(w.endUtc))));
    }
    sources.addAll(tariffSources(schedule));
  }
  final view = isToday && appliance.timerKind != TimerKind.none
      ? runView(
          LateRun(
              PlannedRun(
                  appliance: appliance,
                  startUtc: startUtc,
                  room: room,
                  stepWorth: stepWorth),
              over: false),
          nowUtc)
      : null;
  final i = view?.instr;
  final max = appliance.maxTimerAhead;
  // Logic round 3: a timer the user never confirmed is what the app
  // assumes, with where to change it, as in [timerReachLine] on the sun
  // plan. Before, "Waarom?" here said "Je timer reikt …" while the row
  // said "Laat hem rond … starten".
  final assumed = timerReachAssumed(settings, id); // update 4 (#13)
  final where = assumed
      ? ' ${S.kloptNietPad(S.instellingen, S.grpApparaten)}'
      : '';
  final fix = assumed
      ? (settings: settings, spot: SettingsSpot.appliances)
      : null;
  lines.addAll([
    WhyLine(S.regelGoedkoopst),
    if (id == Appliance.dryer.id && washerPlanned) WhyLine(S.regelNaWas),
    if (appliance.timerKind == TimerKind.none || appliance.needsSomeoneHome)
      WhyLine(S.regelWakker(
          hourText(kAwakeFromHour), hourText(kAwakeUntilHour))),
    if (i != null && max != null)
      i.beyondTimerRange && i.settableFromUtc != null
          ? WhyLine(
              _reachFrom(max, i.settableFromUtc!, startUtc, nowUtc) + where,
              fix: fix)
          : WhyLine((assumed
                  ? S.regelTimerAanname(S.uren(max))
                  : S.regelTimerPast(S.uren(max))) +
              where, fix: fix),
    if (view != null) ?timerStepLine(settings, view, nowUtc),
  ]);
  return Why(title: S.waaromMoment, lines: lines, sources: sources);
}

/// [s] kept left to right inside a sentence (a sum in Arabic or Hebrew).
String ltrPart(String s) => '\u2066${plainLtr(s)}\u2069';

/// "Zo rekenen we" for a total of own-sun runs and cheap hours/tips (the
/// purchase card's trial result, "SunMoment heeft zich terugverdiend"):
/// the own-sun sum, the cheap hours' and tips' money as counted then,
/// and [total] as the card says it.
///
/// [sunByYear]: the own-sun kWh per year they were saved in; each year
/// counts at what a kWh was worth then (data/earn_back.dart
/// [sunWorthRows]), so the sum adds up to the total. Null: all this year.
Why totalSavingWhy(
    {required Settings settings,
    required String currency,
    required double sunSavedKwh,
    required double cheapMoney,
    required String total,
    Map<int, double>? sunByYear}) {
  final choice = settings.savings;
  final today = placeNow();
  final rows = [
    for (final r in sunWorthRows(
        settings, sunByYear ?? {today.year: sunSavedKwh}, today))
      if (r.perKwh != null && r.currency == currency)
        (year: r.year, kwh: r.kwh, per: r.perKwh!)
  ];
  // Update 2 (u2money, D32): the rows carry their own value: also on a
  // day without today's gap (the kept hourly figures), so the parts add
  // up to the total shown.
  final kept = hourlyKeptHere(settings);
  final sun = (choice.gap != null || kept) &&
      rows.isNotEmpty &&
      sunSavedKwh > 0;
  return Why(
    title: S.zoRekenenWe,
    lines: [
      // One year: the sum itself. More: each year at its value, then
      // what they add up to.
      if (sun && rows.length == 1)
        WhyLine(S.somOpZon(ltrPart(kwhTimes(rows.single.kwh, currency,
            rows.single.per, rows.single.kwh * rows.single.per)))),
      if (sun && rows.length > 1) ...[
        for (final r in rows)
          WhyLine(S.somInJaar(r.year,
              ltrPart(kwhTimes(r.kwh, currency, r.per, r.kwh * r.per)))),
        // Group W (round 5): "≈" when the years as written do not add
        // up to it ([yearsTotal]).
        WhyLine(S.somOpZon(ltrPart(yearsTotal(
            currency, [for (final r in rows) r.kwh * r.per])))),
      ],
      if (cheapMoney > 0)
        WhyLine(S.somGoedkoopTips(amountText(currency, cheapMoney))),
      WhyLine(total, strong: true),
      if (sun) ...[
        if (!kept) ...moneyBasis(choice, settings),
        WhyLine(S.zonVergelijk),
      ],
      if (cheapMoney > 0) ...[
        WhyLine(S.somGoedkoopBeurt),
        WhyLine(S.somTip),
      ],
      WhyLine(S.somAlleenGemarkeerd(S.gedaan, S.timerGezet)),
    ],
    sources: [
      if (sun) ...sunSources(choice, settings),
    ],
  );
}

// r5-d (review 5, the home battery developed further).

/// kW as the battery explanation writes it ("0,4").
String _kw(double v) => S.decimalShort(v);

/// The house's kW in the battery explanation: the app's own assumptions
/// as before ("0,4"); the user's own numbers (R3-B, §25.7) to the watt
/// ("0,35").
String _houseKw(BatteryHouse house, double v) =>
    house.eveningKw == null && house.deltaKw == 0
        ? _kw(v)
        : trimmedDecimal(v);

/// "Zo schatten we je batterij" for one day of the home battery
/// ([BatteryDay], core/battery.dart): the battery as set, where the day's
/// first level comes from, what the sun puts in, what comes out for the
/// evening (with the round trip), the house and the runs "uit je
/// batterij", how long it lasts; the assumptions and the source.
///
/// c5pkg5 (concurrentie p7): [plug]: the plug-in battery, with its own
/// "vol" line and the app's own assumption about it ([S.accuStekkerAanname]).
Why batteryWhy(BatteryDay d,
    {double heatingKw = 0, String? saving, bool plug = false}) {
  final b = d.battery;
  final start = S.decimalShort(d.startKwh);
  return Why(
    title: S.batterijWhyTitel,
    lines: [
      WhyLine(S.accuWhySpec(
          S.decimalShort(b.capacityKwh), b.usablePct, _kw(b.powerKw))),
      // Update 1, C24 (u1money): a level read today does not set the
      // midnight figure: midnight comes from yesterday's estimate (or is
      // assumed empty), and the reading gets its own line with its time.
      WhyLine(switch (d.levelToday != null && d.startFrom == BatteryStart.level
          ? (d.midnightFrom ?? BatteryStart.assumedEmpty)
          : d.startFrom) {
        BatteryStart.level => S.accuWhyStartStand(start),
        BatteryStart.carried => S.accuWhyStartGisteren(start),
        BatteryStart.assumedEmpty => S.accuWhyStartLeeg,
      }),
      // Ronde 8 (AF19): a linked battery's live charge says so.
      if (d.levelToday case final l?)
        WhyLine((d.levelMeasured ? S.accuWhyGemetenOm : S.accuWhyStandOm)(
            clockAt(l.atUtc), S.decimalShort(l.kwh.clamp(0, b.usableKwh)))),
      // R3-B (review 6, §1.38): the car and the boiler took their sun
      // first; it is not in the battery too.
      if (d.loadsSunKwh >= 0.1)
        // update 4 (#16): only what took the sun: car, boiler or both.
        WhyLine(S.accuAutoBoiler(S.decimalShort(d.loadsSunKwh),
            car: d.loadsSunCarKwh >= 0.05,
            boiler: d.loadsSunKwh - d.loadsSunCarKwh >= 0.05)),
      WhyLine(S.accuWhyLaden(S.decimalShort(d.storedFromSunKwh))),
      // R3-B (§6.5): when it is full.
      // update 4 (#16): or when it cannot take all the sun.
      if (d.exportsFromUtc case final at?)
        WhyLine(S.accuTeTraag(clockAt(at)))
      else if (d.fullAtUtc case final at?)
        WhyLine(plug
            ? S.accuStekkerVolRond(clockAt(at))
            : S.accuVolRond(clockAt(at))),
      WhyLine.sum(S.batterijAvond(S.decimalShort(d.eveningKwh))),
      if (d.houseEveningKwh > 0)
        WhyLine(S.accuWhyHuis(S.decimalShort(d.houseEveningKwh))),
      for (final r in d.runs)
        WhyLine(S.accuWhyRun(S.applianceName(r.appliance.id),
            S.decimalShort(d.runBatteryKwh[r.appliance.id] ?? 0))),
      if (d.untilMorning)
        WhyLine(S.accuTotOchtend)
      else if (d.emptyAtUtc case final at?)
        WhyLine(S.accuTot(clockAt(roundQuarter(at)))),
      // R3-B (§6.6): the plan's one figure, which the battery line
      // replaced under the plan.
      if (saving != null) WhyLine(saving),
    ],
    uncertain: [
      // R6-B (review 6, §1.15a): the heat pump counts after the sun too.
      // R3-B (§25.7): with the user's own numbers when given.
      // Group Z (round 5): an evening use the user filled in is theirs.
      (d.house.eveningKw != null ? S.zAccuAannamesEigen : S.accuAannames)(
          _houseKw(d.house, d.house.shownEveningKw),
          _houseKw(d.house, d.house.shownNightKw),
          heatingKw > 0.05 ? _kw(heatingKw) : null),
      // Group Z (round 5): the battery's own round trip, as counted.
      if (ownRoundTripPct(b) case final pct?) S.zAccuRendementEigen(pct),
      // c5pkg5 (p7): the plug-in battery's power is the app's own
      // assumption unless the user changed it; nothing is read from it.
      if (plug)
        S.accuStekkerAanname((b.powerKw - Settings.defaultPlugBatteryKw).abs() <
                1e-9
            ? _kw(b.powerKw)
            : null),
      S.batterijWhyOnzeker,
    ],
    // Group Z (round 5): one maker's 89 % is no source of a figure the
    // estimate does not use.
    sources: [if (ownRoundTripPct(b) == null) S.batterijWhyRendement],
  );
}

/// Group Z (round 5): the round trip in percent the user typed in for
/// [b] ([Settings.homeBatteryRoundTripPct]) when the estimate uses it
/// ([Battery.roundTripEff], [ownBatteryRoundTripEnabled]); null: the
/// app's [kBatteryRoundTrip].
int? ownRoundTripPct(Battery? b) {
  final own = b?.roundTrip;
  return ownBatteryRoundTripEnabled && own != null
      ? (own * 100).round()
      : null;
}

/// The explanation sheet of the battery settings: how the app estimates,
/// with its assumptions and the source of the round trip.
/// 7.2.1: with [plugKw] (the plug-in battery) it adds that its power is
/// the app's assumption, as the Today explanation does.
String batteryExplanation(
    [BatteryHouse house = BatteryHouse.none,
    double? plugKw,
    int? ownRoundTrip]) {
  var text = S.accuUitleg(
      (kBatteryRoundTrip * 100).round(),
      _houseKw(house, house.shownEveningKw),
      _houseKw(house, house.shownNightKw));
  // Group Z (round 5): what the user filled in themselves is said, so
  // "(gekozen door de app)" and one maker's 89 % do not stand alone.
  if (house.eveningKw != null) {
    text = '$text ${S.zAccuAannamesEigen(_houseKw(house, house.shownEveningKw), _houseKw(house, house.shownNightKw), null)}';
  }
  if (ownRoundTrip != null) text = '$text ${S.zAccuRendementEigen(ownRoundTrip)}';
  if (plugKw == null) return text;
  final assumed = (plugKw - Settings.defaultPlugBatteryKw).abs() < 1e-9;
  return '$text ${S.accuStekkerAanname(assumed ? _kw(plugKw) : null)}';
}

/// Poland's source line ([Strings.prijsBronPse]) with the day our mirror
/// fetched the prices shown. No prices yet, so no day: only PSE's name.
String psePriceSource() {
  final at = pricesFetchedAt(PriceZone.pl);
  return at == null
      ? S.bron(PriceZone.pl.creditName!)
      : S.prijsBronPse(S.datumMetJaar(placeTime(at)));
}
