// The car and the boiler.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/place_clock.dart';
import '../../core/day_inputs.dart' show carRoomFor, carWaitFor;
import '../../core/flex_load.dart';
import '../../core/outage_windows.dart' show OutageWindows;
import '../../core/day_plan.dart';
import '../../core/ev_charge.dart';
import '../../core/outage_text.dart';
import '../../core/price_advice.dart' show CheapRun, PriceHour;
import '../../core/tariff.dart' show ContractKind;
import '../../data/settings.dart';
import '../calm_column.dart';
import '../safe_start_card.dart' show carSettingsPath;
import '../../l10n/strings.dart';
import '../icon_scale.dart';
import 'today_model.dart';
import '../../feedback/error_log.dart';
import '../app_icon.dart';

/// The car and the boiler: a window on the sun that is left after the
/// washer, dishwasher and dryer. An estimate; the night stays the back-up.
///
/// The car gets a window per day (charging is started by hand). The boiler
/// gets one time-switch setting for the coming weeks, with the day's sun
/// under it, and a notice only when the setting should change.
class FlexCard extends StatefulWidget {
  final DayData data;
  final Settings settings;

  /// The car on the cheap hours (top 10, 8): shown when the sun gives no
  /// window, and always without panels. Null: nothing to say.
  final String? evPrice;

  /// R3-C (review 6, §8.1, E-22): the line for what the sun does not
  /// give of the usual charge ([Settings.evKwh]): "De rest (± 31 kWh):
  /// van 01:00 tot 06:00", from the kWh left. Null: no such line.
  /// [afterUtc] (u1price, C17): the end of the sun's window; the rest
  /// is searched from then on, so it never lies in the sun's hours.
  final String? Function(double restKwh, DateTime afterUtc)? evRest;

  /// Group A (24 Dec 2026): the boiler in a home without panels on a
  /// price that changes in the day ([Settings.boilerOnPriceNoPanels]):
  /// its line with the cheap hours (today.dart, core/boiler_price.dart).
  /// Null: the hours are not known, and the line says "the cheapest
  /// hours" without them.
  final String? boilerPrice;
  const FlexCard(
      {super.key,
      required this.data,
      required this.settings,
      this.evPrice,
      this.evRest,
      this.boilerPrice,
      this.typical = false});

  /// 6.5.1: the ordinary day without a forecast: no sun status.
  final bool typical;

  @override
  State<FlexCard> createState() => _FlexCardState();
}

/// The boiler setting the user last saw or set, with the clock's offset
/// from UTC then (summer or winter time).
typedef _ClockMemory = BoilerClockMemory;

class _FlexCardState extends State<FlexCard> {
  static const _key = boilerClockKey;
  _ClockMemory? _mem;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    _ClockMemory? mem;
    try {
      mem = parseBoilerClockMemory(
          await SharedPreferencesAsync().getString(_key));
    } catch (_) {
      // Unreadable: no remembered choice.
    }
    if (!mounted) return;
    // Logic cycle 2, round 2: the battery's sum uses the same block.
    widget.settings.boilerClockMemory = mem;
    setState(() {
      _mem = mem;
      _loaded = true;
    });
  }

  /// The day the clocks change within the four weeks the time switch's
  /// setting is said to fit; null when none does.
  static DateTime? _clockChangeSoon(DateTime today) {
    // At noon a day has the offset it keeps: the change is in the night.
    final offset = clockOffsetMinutes(today);
    for (var i = 1; i <= 28; i++) {
      final d = DateTime(today.year, today.month, today.day + i);
      if (clockOffsetMinutes(d) != offset) return d;
    }
    return null;
  }

  Future<void> _remember(BoilerKind kind, BoilerClock clock, int offset) async {
    final mem = (kind: kind, clock: clock, offset: offset);
    widget.settings.boilerClockMemory = mem;
    if (mounted) setState(() => _mem = mem);
    try {
      await SharedPreferencesAsync()
          .setString(_key, boilerClockMemoryText(mem));
    } catch (e) {
      await logError('keep.hint', e, typeOnly: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data, settings = widget.settings;
    final theme = Theme.of(context);
    String hour(int h) => hhmm(DateTime(2000, 1, 1, h));
    // Late in the day there is no advice because the sun is over, not
    // because there was too little of it.
    final end = data.plan.windowEndUtc;
    final over = end != null && !utcNow().isBefore(end);
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    // Without panels the boiler is not asked (it follows the sun).
    // update 4 (#17): nor off-grid (the screen does not show it then).
    // Batch UI (P007-0): nor when the time does not matter for the bill
    // ([Settings.timingQuiet]); the car's price line stays.
    // Audit of 9 December 2026, error 2 ([Settings.planOnPriceOnly]):
    // exporting pays more and the price changes in the day: no sun block
    // and no car on the sun; the boiler in the cheap hours.
    final priceOnly = settings.planOnPriceOnly;
    final grid = settings.hasPanels &&
        settings.offGrid == null &&
        !settings.timingQuiet &&
        !priceOnly;
    // Group A (24 Dec 2026): no panels, a price that changes in the day:
    // the boiler in the cheap hours ([FlexCard.boilerPrice]).
    final noPanels = settings.boilerOnPriceNoPanels;
    final kind =
        grid || priceOnly || noPanels ? settings.boiler : BoilerKind.none;
    final ev = grid ? data.ev : null;
    final evPrice = widget.evPrice;
    String? boilerLine;
    BoilerClock? clock;
    var notice = false;
    if (kind != BoilerKind.none) {
      final mem = _mem?.kind == kind ? _mem : null;
      final offset = clockOffsetMinutes(today);
      clock = priceOnly || noPanels ? null : boilerClock(
          system: settings.toPvSystem(),
          latitude: settings.lat,
          longitude: settings.lon,
          kind: kind,
          // r5-a (review 5, §2.6): a clock for the season, so the week
          // schedule's usual answer.
          someoneHome: settings.homeMostDays,
          today: today,
          keep: mem?.clock,
          // The heat pump by the month: one block on both tabs
          // ([Settings.boilerClockShown]).
          heatingKw: settings.extraLoadKwOn(now),
          // R3-B (review 6, §25.7): the boiler's own numbers.
          profile: settings.boilerProfileNow,
          anySun: settings.boilerAnySun,
          off: settings.outageWindows,
          // Audit of 9 December 2026, error 8: day/night band prices.
          priceAt: settings.boilerBandPriceAt);
      var clockChanged = false;
      if (_loaded && clock != null) {
        if (mem == null) {
          // The first setting shown: remember it, no notice.
          final c = clock;
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _remember(kind, c, offset));
        } else if (mem.clock != clock) {
          notice = true;
          // P039-3 (open findings, 30 Nov 2026): "De klok is een uur
          // verzet" only in the week after a change, not weeks later when
          // the kept block finally moves.
          clockChanged = mem.offset != offset &&
              clockOffsetMinutes(
                      DateTime(today.year, today.month, today.day - 7)) !=
                  offset;
        } else if (mem.offset != offset) {
          // Fixer 40 (r100): the same setting after summer or winter
          // time: keep the new offset, so a later move is not called a
          // clock change (and a real one is).
          final c = clock;
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _remember(kind, c, offset));
        }
      }
      if (clock == null) {
        // update 4 (#17): a heat pump keeps its own program (a night
        // block steers it to the coldest hours).
        // 6.20.1: a heat pump keeps its own program, on the price too.
        boilerLine = noPanels
            ? widget.boilerPrice ?? S.boilerZonderPanelen
            : kind == BoilerKind.heatPump
            ? S.warmtepompBoilerSeizoen
            : priceOnly
            ? settings.exportPaysSame
                ? S.boilerOpPrijsGelijk
                : S.boilerOpPrijs
            // Only a balcony set: too small for the boiler all year, so
            // no "too little sun in these weeks" (6.2.1).
            : settings.hasPanels && settings.plugInSolar
            ? switch (boilerTimeFor(settings)) {
                BoilerTime.cheapHours => S.boilerBalkonDal,
                BoilerTime.onePrice => S.boilerBalkonEenPrijs,
                BoilerTime.night => S.boilerBalkonNacht,
              }
            : switch (boilerTimeFor(settings)) {
                BoilerTime.cheapHours => S.boilerKlokSeizoenDal,
                BoilerTime.onePrice => S.boilerKlokSeizoenEenPrijs,
                BoilerTime.night => S.boilerKlokSeizoen,
              };
      } else {
        final from = hour(clock.fromHour), to = hour(clock.toHour);
        // R3-C (review 6, §8.5, E-27): a heat pump (boiler) has its own
        // hot-water program, no time switch.
        // Batch UI (P006-2): a moved block says "nu" for a heat pump too.
        boilerLine = kind == BoilerKind.heatPump
            ? notice
                ? S.warmtepompProgrammaNu(from, to,
                    clockChanged: clockChanged)
                : S.warmtepompProgramma(from, to)
            : notice
                ? S.boilerKlokNu(from, to, clockChanged: clockChanged)
                : S.boilerKlok(from, to);
        // Today only until the block is over: later the card does not
        // know the car's window any more and could say another thing.
        final blockOver = data.day == today &&
            !utcNow().isBefore(placeDateUtc(
                today.year, today.month, today.day, clock.toHour));
        if (data.hasForecast && !widget.typical && !blockOver) {
          // Group Q (round 4): the car weighted by how much of a step
          // its window covers ([residualAfterCar]), as the second car;
          // a window from 10:30 left the boiler the car's half hour.
          final residual = residualAfterCar(
              data.steps,
              residualAfterRuns(
                  data.steps,
                  // r5-a (review 5, §2.6): this day's entry.
                  surplusSeries(data.acKw,
                      someoneHome: settings.homeOn(data.day),
                      heatingKw: data.plan.heatingKw),
                  data.plan),
              data.ev,
              settings.evLoadPhases, // update 4 (#15)
              cc: settings.placeCc);
          // kSecondCar: the boiler also after the second car's window.
          final afterBoth = residualAfterCar(data.steps, residual,
              data.ev2, settings.ev2LoadPhases,
              cc: settings.placeCc);
          final isToday = data.day == today;
          final status = switch (boilerSunOn(
              steps: data.steps,
              residual: afterBoth,
              clock: clock,
              day: data.day,
              kind: kind,
              profile: settings.boilerProfileNow)) {
            BoilerSun.enough => S.boilerKlokGenoeg(today: isToday),
            BoilerSun.part => S.boilerKlokDeels(today: isToday),
            BoilerSun.little => S.boilerKlokWeinig(today: isToday),
          };
          boilerLine = '$boilerLine\n$status';
        }
        // Last: it is about later, the lines above about this day.
        if (_clockChangeSoon(today) case final change?) {
          boilerLine = '$boilerLine\n${S.klokVerzetOp(S.datumKort(change))}';
        }
      }
    }
    // r5-b (review 5, §2.19): 3 phases on a sunny day without a window:
    // why (the minimum current on 3 phases), and 1 phase when that fits.
    String? phases;
    if (ev == null &&
        grid &&
        settings.evPhases == 3 &&
        settings.carHomeOn(data.day) &&
        data.hasForecast &&
        data.plan.verdict == DayVerdict.zonnig &&
        !over &&
        // Update 1 (u1money, low of dim 23): only when 3 phases had too
        // little power all day; a stretch that is (nearly) over is time,
        // not power.
        evAdvice(
                steps: data.steps,
                residual: residualAfterRuns(
                    data.steps,
                    surplusSeries(data.acKw,
                        someoneHome: settings.homeOn(data.day),
                        heatingKw: data.plan.heatingKw),
                    data.plan),
                verdict: data.plan.verdict,
                phases: 3,
                maxAmps: settings.evMaxAmps,
                minAmps: settings.evMinAmpsUsed,
                sunShare: settings.evSunShareOn(data.day),
                busy: carWaitFor(settings, data.plan, data.day),
                room: carRoomFor(settings, data.plan, data.day,
                    steps: data.steps, acKw: data.acKw)) ==
            null) {
      // The second car's window takes that same sun: then not both.
      final second = settings.car2HomeOn(data.day) ? data.ev2 : null;
      final alone = data.evOnePhase;
      final one = alone != null &&
              second != null &&
              second.fromUtc.isBefore(alone.toUtc) &&
              second.toUtc.isAfter(alone.fromUtc)
          ? null
          : alone;
      phases = [
        S.autoTeWeinig3Fasen(
            // Group AF (round 6): at the voltage [evAdvice] counts with.
            '${S.decimal(evChargeKw(3, settings.evMinAmpsUsed, cc: settings.placeCc), digits: 1)}\u00A0kW',
            // update 4 (a50 #7): "morgen" on tomorrow's card.
            isToday: data.day == today),
        if (one != null) S.autoOp1Fase(clockAt(one.fromUtc), clockAt(one.toUtc)),
        // Fixer 40 (r105): the current that keeps 1 phase on the sun.
        if (one?.amps case final amps?) S.autoOp1FaseStroom(amps),
      ].join(S.zinTussen);
    }
    // R3-C (review 6, §1.39, E-20): a day on which nobody is home by the
    // week schedule: the car is probably away too. Then the cheap hours
    // first, and the sun window as "Staat de auto wel thuis?".
    final carAway = ev != null && !settings.homeOn(data.day);
    // The price line is a real advice (a window), not one of the two
    // "no advice" texts ([EvNoAdvice]) that stand in its place.
    final realPrice = evPrice != null &&
        evPrice != S.autoTijdMaaktNietUit &&
        evPrice != S.autoPrijzenNogNiet;
    String? sunLine;
    if (ev != null) {
      final from = clockAt(ev.fromUtc), to = clockAt(ev.toUtc);
      if (carAway) {
        // Home at a known hour with sun left: the advice from then on, and
        // the whole day's window for a car that did not leave.
        final late = data.evHome;
        final a = late == null ? null : clockAt(late.fromUtc);
        final b = late == null ? null : clockAt(late.toUtc);
        sunLine = [
          if (late != null)
            [
              S.autoAdvies(a!, b!, late.amps!, S.decimal(late.kwh, digits: 0)),
              if (late.partGrid || evPartGrid(data.plan.verdict)) S.autoDeelsNet,
            ].join(S.zinTussen),
          if (realPrice) evPrice,
          if (a != from || b != to) S.autoNietThuis(from, to, ev.amps!),
        ].join('\n');
      } else {
        // R3-C (§8.2): not a sunny day: part of it comes from the grid.
        final advice = [
          S.autoAdvies(from, to, ev.amps!, S.decimal(ev.kwh, digits: 0)),
          if (ev.partGrid || evPartGrid(data.plan.verdict)) S.autoDeelsNet,
          // 1 phase asks a third of the least power 3 phases do.
          if (onePhaseMore(ev, data.evOnePhase, data.ev2) case final one?) ...[
            S.autoOp1FaseMeer,
            S.autoOp1Fase(clockAt(one.fromUtc), clockAt(one.toUtc)),
            S.autoOp1FaseStroom(one.amps!),
          ],
        ].join(S.zinTussen);
        // R3-C (§8.1): what the sun does not give of the usual charge.
        // P005-3: what goes into the car in the window, not only its sun
        // part: the grid gives the rest of the current all through the
        // window, so that energy is in the car already. "± X kWh van je
        // dak" stays the sun part.
        final want = settings.evKwh;
        // With the charging losses and the country's voltage, as the
        // car's price line counts ([evKwhIn], [evChargeKw]).
        final intoCar = evKwhIn(ev.toUtc.difference(ev.fromUtc),
            evChargeKw(settings.evLoadPhases, ev.amps!,
                cc: settings.placeCc, maxAmps: ev.maxAmps));
        final rest = want == null
            ? 0.0
            : want -
                // Both in kWh in the car: ev.kwh is AC from the roof.
                (intoCar > ev.kwh * evChargeEfficiency
                        ? intoCar
                        : ev.kwh * evChargeEfficiency)
                    .roundToDouble();
        // P005-1: without a usual charge ("Weet ik niet") the night's
        // cheap hours stay in sight too: most of a charge happens there.
        sunLine = [
          advice,
          if (rest >= 1)
            ?widget.evRest?.call(rest, ev.toUtc)
          else if (want == null && realPrice)
            evPrice,
        ].join('\n');
      }
    }
    // Kernflow B10 (§4): the car only on its days at home.
    // u2price (D26): "only at the weekend" is about the daytime (the sun
    // window); the car is home at night, so its line on the cheap hours
    // stays on the other days too.
    final carDay = settings.carHomeOn(data.day);
    final ev2 = grid ? data.ev2 : null;
    final String? car2Line = !grid ||
            settings.ev2LoadPhases <= 0 ||
            !settings.car2HomeOn(data.day)
        ? null
        : ev2 != null
            // Group Q (round 4): as the first car, a day nobody is home
            // by the week schedule asks whether it is home at all, and a
            // day that is not sunny says part comes from the grid.
            ? !settings.homeOn(data.day)
                ? S.qAuto2NietThuis(
                    clockAt(ev2.fromUtc), clockAt(ev2.toUtc), ev2.amps!)
                : [
                    S.auto2Advies(clockAt(ev2.fromUtc), clockAt(ev2.toUtc),
                        ev2.amps!, S.decimal(ev2.kwh, digits: 0)),
                    if (ev2.partGrid || evPartGrid(data.plan.verdict))
                      S.autoDeelsNet,
                  ].join(S.zinTussen)
            : over
                ? null
                : S.auto2Niet(today: data.day == today);
    final carHere = settings.evPhases > 0 && (carDay || evPrice != null);
    // Too little sun for a plan, but at one price all day some hours still
    // give the car more of it than others.
    final some = over ? null : data.evLittle;
    final little = some == null || !settings.homeOn(data.day)
        ? null
        : [
            S.autoWeinigZon(clockAt(some.fromUtc), clockAt(some.toUtc),
                today: data.day == today),
            S.autoOp1FaseStroom(some.amps!),
          ].join(S.zinTussen);
    final lines = <(IconData, String)>[
      if (carHere &&
          (ev != null || evPrice != null || (grid && carDay)))
        (
          Icons.ev_station_outlined,
          sunLine ??
              [
                  phases ??
                      evPrice ??
                      little ??
                      (over
                          ? S.autoVoorbij
                          // u2today (D27): not "today" on tomorrow's card.
                          : data.day == today
                              ? S.autoNiet
                              : S.autoNietMorgen),
                  if (phases != null) ?evPrice,
                  // R6-B (review 6, §6.3, E-6): "± X kWh uit je batterij"
                  // is gone here: it read as an offer, and people set
                  // their system up so the home battery does NOT run
                  // empty into the car.
                ].join('\n'),
        ),
      // kSecondCar: the second car on the sun the first leaves, on its own
      // days at home; nothing once today's window time is over.
      if (car2Line != null) (Icons.electric_car_outlined, car2Line),
      if (boilerLine != null) (Icons.water_drop_outlined, boilerLine),
    ];
    if (lines.isEmpty) return const SizedBox.shrink();
    // A time on the price: the user sets it (we only advise).
    final carFoot = (ev == null || carAway) && realPrice && carHere;
    // The hours without power on a schedule: the lines above may name
    // "the night" or "cheap hours".
    final cuts = outageDayText(settings.outageWindows, data.day);
    return Card(
      // Spacing standard (21 Nov 2026): 12 below, as every card (24 above
      // and 0 below before).
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: CalmColumn(
          stretch: false,
          children: [
            Text(
                S.autoBoilerTitel(
                    car: carHere || car2Line != null,
                    boiler: kind != BoilerKind.none),
                style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final (icon, text) in lines) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppIcon(icon, size: scaledIconSize(context, 20)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(text)),
                  ],
                ),
              ),
              // Fixer 40 (r106): the car's footnote right under the car's
              // line, not after the boiler's.
              if (carFoot && icon == Icons.ev_station_outlined) ...[
                const SizedBox(height: 4),
                Text(S.autoZelfZetten, style: theme.textTheme.bodySmall),
              ],
            ],
            if (notice)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 24),
                child: TextButton(
                  onPressed: () => _remember(
                      kind, clock!, clockOffsetMinutes(today)),
                  child: Text(S.boilerKlokIngesteld),
                ),
              ),
            // The car's line itself says where the current is set.
            if (kind != BoilerKind.none) ...[
              const SizedBox(height: 4),
              // update 4 (#17): the 60 °C and the night block are for an
              // electric boiler; a heat pump keeps its own program.
              Text(
                  kind == BoilerKind.heatPump
                      ? S.warmtepompBoilerVoet
                      // Group A: no second block and no sun without panels.
                      : noPanels
                      ? S.boilerVoetZonderPanelen
                      : switch (boilerTimeFor(settings)) {
                          BoilerTime.cheapHours => S.boilerVoetDal,
                          BoilerTime.onePrice => S.boilerVoetEenPrijs,
                          BoilerTime.night => S.boilerVoet,
                        },
                  style: theme.textTheme.bodySmall),
            ],
            if (cuts.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(S.uitvalUren(cuts),
                  key: const ValueKey('flex_stroomuitval'),
                  style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

/// The 1-phase window [one] when it gives the car clearly more own sun than
/// [ev] on 3 phases (a tenth and 1 kWh more, own choice); null otherwise, or
/// when a second car ([second]) counts on the sun beside [ev].
FlexAdvice? onePhaseMore(
        FlexAdvice ev, FlexAdvice? one, FlexAdvice? second) =>
    one != null &&
            one.amps != null &&
            second == null &&
            one.kwh >= ev.kwh * 1.1 &&
            one.kwh >= ev.kwh + 1
        ? one
        : null;

/// R3-C (review 6, §8.1, E-22): the sun gives less than the car usually
/// charges: the cheapest window in [slots] for the [restKwh] left, until
/// [readyHour] (the hour the car must be full), at [chargeKw]. Without
/// cheaper hours (one price, a flat day, prices not known yet): only that
/// the rest comes from the grid. [runs]: the day's runs on the price
/// ([PricePlan.runs]). [afterUtc] (u1price, C17): the end of the sun's
/// window: the rest is searched from then on, never inside the window
/// the car already charges in on the sun.
String evRestLineText(double restKwh,
    {required List<PriceHour>? slots,
    required DateTime nowUtc,
    required int readyHour,
    int readyMinute = 0,
    required double chargeKw,
    DateTime? afterUtc,
    Iterable<CheapRun> runs = const [],
    OutageWindows? off,
    String? carPath}) {
  final kwh = S.decimal(restKwh, digits: 0);
  final need = evChargeTime(restKwh, chargeKw);
  if (slots == null || slots.isEmpty) return S.autoRest(kwh);
  final from =
      afterUtc != null && afterUtc.isAfter(nowUtc) ? afterUtc : nowUtc;
  final a = evCheapAdvice(
      off: off,
      slots: slots,
      nowUtc: from,
      // u2price (D25): the moment the car must be full after the search's
      // own start (the end of the sun window), not after now: at 05:30
      // the coming 07:00 lies before the window's end, and the rest lost
      // its cheap hours tonight.
      readyByUtc: evReadyBy(from, readyHour, minute: readyMinute),
      need: need,
      avoid: runs);
  if (a == null) return S.autoRest(kwh);
  // Update 2 (u2money, low of dim. 13): too little time before the ready
  // hour: say so, with the hours, as the car's line on the price does
  // (today.dart), not only "the rest comes from the grid".
  if (a.tooShort) {
    // As on Today: also how much fits in the time that is left.
    final fits = evKwhIn(a.toUtc.difference(a.fromUtc), chargeKw);
    return '${S.autoTeKort(clockAt(a.fromUtc), clockAt(a.toUtc), kwh)}${S.zinTussen}'
        '${S.autoTeKortPast(S.decimal(evFitsShown(fits, restKwh.roundToDouble()), digits: 0), carPath ?? carSettingsPath())}';
  }
  final line =
      S.autoRest(kwh, from: clockAt(a.fromUtc), to: clockAt(a.toUtc));
  // Cycle 3, group Q (angle 166): as the car's line on the price (R6-C,
  // review 6, §1.10): charging in the hours of a run on the price, not
  // at the same time (the month's peak, the main fuse).
  return evOverlapsRuns(a, runs) ? '$line${S.zinTussen}${S.autoNaApparaten}' : line;
}

/// Only a plug-in set ([Settings.plugInSolar]) whose inverter gives less
/// than the car's lowest current ([Settings.evMinAmpsUsed] on its phases):
/// the sun never charges the car.
///
/// Group AF (round 6): the car's lowest power at the voltage the sun's
/// window counts with ([evChargeKw]: 120 V up to 16 A on one phase in the
/// United States). Before, 240 V there: a 1 kW plug-in set was "too
/// small" for a car that [evAdvice] gives a window from 0,72 kW.
bool evPlugInTooSmall(Settings s) {
  final phases = s.evLoadPhases;
  return s.plugInSolar &&
      phases > 0 &&
      s.plugInCapWatts <
          evChargeKw(phases, s.evMinAmpsUsed,
                  cc: s.placeCc, maxAmps: s.evLoadAmps) *
              1000;
}

/// P007-3: when an electric boiler should warm up without enough sun.
enum BoilerTime { cheapHours, onePrice, night }

/// Fixed cheap hours ([Settings.tariffSchedule], Denmark's grid tariff
/// too): those; one price all day: the hour does not change the bill;
/// otherwise (contract unknown, hourly prices) the night, as before.
BoilerTime boilerTimeFor(Settings s) {
  if (s.tariffSchedule != null) return BoilerTime.cheapHours;
  if (!s.dynamicContract && s.contract?.kind == ContractKind.single) {
    return BoilerTime.onePrice;
  }
  return BoilerTime.night;
}
