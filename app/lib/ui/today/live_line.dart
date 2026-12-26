// KOPPEL-1 (internal notes §1.4): what a linked meter or
// inverter measures now, as one line in the day's card (no new block on
// Today), and "Gemeten door je … om …" in the why sheet. Only a reading of
// at most two minutes old is "nu"; older or none: nothing is shown, and
// the plan stays the forecast's.
library;

import 'dart:math' show max, min;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';

import '../../core/appliance_spec.dart' show ApplianceId;
import '../../core/live_reading.dart';
import '../../core/place_clock.dart';
import '../../core/price_advice.dart' show PriceHour, PriceRank;
import '../../core/pv_system.dart' show WeatherStep;
import '../../devices/live_service.dart';
import '../../l10n/strings.dart';
import '../app_icon.dart';
import '../faq_screen.dart' show faqLowYieldQuestion;
import '../icon_scale.dart';
import '../theme.dart' show startEdgeLink;
import '../why_sheet.dart' show WhyLine;

/// K9 (advice step 5.10, "genoeg voor de wasmachine"): one of the user's
/// own appliances, by its name and its heating draw (kW, the value the
/// plans use: Appliance.peakKw).
typedef LiveFit = ({String name, double kw});

/// The words for [r] at [nowUtc]; null when nothing fresh is known.
/// KOPPEL-2: [batteryKwh] the home battery's whole size, kWh (null: not
/// known); with it a charging battery says when it is full.
/// Review 10 #4: [advise] false (the head says to wait or to start later):
/// power to spare is only stated ("Nu 1,8 kW over."), no "goed moment".
/// Review r8: [steps] the day's forecast: "vol om" only when that is
/// before the sun is gone ([sunEndAfter]).
/// Verbeteringen E: [adviseMinKw] (E4) the lightest heating draw of the
/// user's own appliances (null: [kLiveAdviseMinKw]); [rankNow] (E23) the
/// price rank of the hour now (null: no hourly prices).
/// K9 (advice step 5.10): [adviseFits] the user's own appliances: power
/// to spare then names the ones whose heating draw it covers ("Nu 2,1 kW
/// over, genoeg voor: Wasmachine.") instead of "een goed moment om iets
/// aan te zetten"; none covered: only the power. Null or empty: as
/// before, with [adviseMinKw].
String? liveLineText(LiveReading? r, DateTime nowUtc,
    {double? batteryKwh,
    bool advise = true,
    List<WeatherStep>? steps,
    double? adviseMinKw,
    List<LiveFit>? adviseFits,
    PriceRank? rankNow}) {
  final l = liveLine(r, nowUtc);
  if (l == null) return null;
  final kw = S.decimal(l.kw, digits: 1);
  final power = switch (l.power) {
    // Fixer 3 (review 8): "een goed moment" only when the power to spare
    // is at least the lightest appliance's heating draw; below it most of
    // a run's heating would still come from the grid. E4: the user's own
    // appliances, not the lightest built-in one they may not have.
    LivePower.surplus => !advise
        ? S.liveOverKort(kw)
        : adviseFits != null && adviseFits.isNotEmpty
            ? _liveFits(l.kw, kw, adviseFits)
            : l.kw >= (adviseMinKw ?? kLiveAdviseMinKw)
                ? S.liveOver(kw)
                : S.liveOverKort(kw),
    LivePower.fromGrid => S.liveVanNet(kw),
    LivePower.panels => S.livePanelen(kw),
    null => null,
  };
  final soc = l.socPct;
  // Power to spare now already says "now"; "after hh:mm" would contradict it.
  final fullAt = r == null || l.power == LivePower.surplus
      ? null
      // E3: the size a linked battery says itself, when Settings has none.
      : batteryFullAt(
          r,
          batteryKwh ?? (r.batteryWh == null ? null : r.batteryWh! / 1000),
          sunEndUtc: steps == null ? null : sunEndAfter(steps, nowUtc));
  final pair = r?.batterySocs;
  final battery = soc == null
      // BACKLOG-DEVICES (B6): two batteries of unknown size: both named.
      ? (pair == null
          ? null
          : S.liveTweeBatterijen(pair[0].round(), pair[1].round()))
      // Review 10 #2: "wat je nu aanzet, komt van de zon" only while the
      // sun gives more than the house takes; else the plain charge.
      // Fixer 3 (review 8): with the grid near 0 a battery that is
      // emptying into the house looks the same; so without feed-in the
      // battery must be known not to discharge (under 100 W).
      // Verbeteringen E (E2): not under a head that says to wait or to
      // start later ([advise] false): "wat je nu aanzet" invites now.
      : advise &&
              soc >= 95 &&
              (l.power == LivePower.surplus ||
              (l.power != LivePower.fromGrid &&
                  (r?.pvW ?? 0) >= 100 &&
                  (r?.batteryW ?? double.infinity) < 100))
          ? S.liveBatterijVol
          : fullAt != null
              ? S.liveBatterijVolOm(clockAt(fullAt))
              : S.liveBatterij(soc.round());
  // Owner, 19 Dec 2026: what the car chargers draw now (evcc), from
  // 100 W (below that it is a charger waiting, not a car charging).
  final evW = r?.evChargeW;
  final carKw = evW == null ? '' : S.decimal(evW / 1000, digits: 1);
  // E29: two chargers or more (evcc's loadpoints, cFos): plural.
  final car = evW != null && evW >= 100
      ? ((r?.evChargers ?? 1) >= 2
          ? S.liveAutosLaden(carKw)
          : S.liveAutoLaadt(carKw))
      : null;
  // E23 (owner: informational, never steers): the car charges from the
  // grid in an hour the day's prices call dear.
  final dear = car != null &&
          evW != null &&
          evW >= kLiveCarDearMinW &&
          (r?.gridW ?? 0) >= kLiveCarDearGridW &&
          rankNow == PriceRank.expensive
      ? S.liveAutoDuurUur
      : null;
  return [?power, ?battery, ?car, ?dear].join(S.zinTussen);
}

/// K9 (advice step 5.10): the power to spare [spareKw] (shown as [kw])
/// with the names of [fits] whose heating draw it covers, each name once,
/// in the user's order; none: the power alone.
String _liveFits(double spareKw, String kw, List<LiveFit> fits) {
  final names = <String>[];
  for (final f in fits) {
    if (f.kw > 0 && f.kw <= spareKw && !names.contains(f.name)) {
      names.add(f.name);
    }
  }
  return names.isEmpty
      ? S.liveOverKort(kw)
      : S.liveOverGenoeg(kw, S.joinNames(names));
}

/// Verbeteringen E (E24, owner): what a linked heat pump draws now (kW)
/// in a fresh reading [r] at [nowUtc], from 100 W; null otherwise (the
/// line then keeps the estimate alone).
double? measuredHeatPumpKw(LiveReading? r, DateTime nowUtc) {
  final w = r?.heatPumpW;
  if (r == null || w == null || w < 100 || !r.freshAt(nowUtc)) return null;
  return w / 1000;
}

/// E23: the car's draw (W) from which a dear hour is worth a word.
const kLiveCarDearMinW = 1400.0;

/// E23: what the house takes from the grid (W) from which the car counts
/// as charging from the grid.
const kLiveCarDearGridW = 1000.0;

/// E23: the rank of the price hour that holds [nowUtc]; null when
/// [hours] has none.
PriceRank? priceRankAt(List<PriceHour>? hours, DateTime nowUtc) {
  for (final h in hours ?? const <PriceHour>[]) {
    if (!nowUtc.isBefore(h.startUtc) && nowUtc.isBefore(h.endUtc)) {
      return h.rank;
    }
  }
  return null;
}

/// Review r8: the end of the sunlit steps from [nowUtc] on (the first
/// step after now without any sun, so about sunset); [nowUtc] itself when
/// the sun is already down, null without steps (not known).
DateTime? sunEndAfter(List<WeatherStep> steps, DateTime nowUtc) {
  if (steps.isEmpty) return null;
  DateTime? end;
  for (final st in steps) {
    final stEnd = st.startUtc.add(st.duration);
    if (!stEnd.isAfter(nowUtc)) continue;
    if (st.ghi <= 0) break;
    end = stEnd;
  }
  return end ?? nowUtc;
}

/// Fixer 3 (review 8): power to spare below this (kW) is only stated,
/// without "een goed moment": the lightest built-in appliance's heating
/// draw (the dryer's 0.8 kW, core/day_plan.dart, product plan §6).
final double kLiveAdviseMinKw = ApplianceId.values
    .map((a) => a.spec.defaults.peakKw)
    .reduce(min);

/// SCEN #14: the panels' output the forecast expects in an hour of sun
/// below which a measurement is not compared (dawn, dusk, a grey day).
const kLessSunMinKw = 0.2;

/// SCEN #14: a fresh measurement of the panels ([LiveReading.pvW]) gives
/// less than 30 % of what the plan expects now ([expectedKw]): one line,
/// "Je panelen geven nu minder dan verwacht", so the plan and the meter
/// do not contradict each other without a word. Only where the panels
/// are measured (a meter alone cannot tell).
///
/// Cycle 3, group D (angles 31, 33): the line names the panels, not the
/// sky: snow, Sahara dust, an inverter that stayed off after a power cut
/// or a fault all look the same here. With [panelKwp] (the panels' peak
/// power) the floor is at most a quarter of it: a 200 W panel never
/// expects [kLessSunMinKw], so it never compared.
bool lessSunThanExpected(
    LiveReading? r, DateTime nowUtc, double? expectedKw,
    {double? panelKwp, int? exportLimitW}) {
  final pv = r?.pvW;
  final floor = panelKwp == null || panelKwp <= 0
      ? kLessSunMinKw
      : min(kLessSunMinKw, 0.25 * panelKwp);
  if (pv == null || expectedKw == null || expectedKw < floor) {
    return false;
  }
  if (liveLine(r, nowUtc) == null) return false;
  // Fixer 3 (review 8): a full battery while the house takes nothing
  // from the grid: the inverter may cut the panels back on purpose, so
  // less than expected says nothing about the panels.
  final soc = r!.batterySocPct;
  final g = r.gridW;
  if (soc != null && soc >= 95 && (g == null || g < 100)) return false;
  // Group V: the same at the feed-in limit the user filled in (within 10 %
  // or 100 W of it; the grid not measured: it may be). The limit, not the
  // panels, is then why there is less.
  if (exportLimitW != null &&
      (g == null || g <= max(100 - exportLimitW, -0.9 * exportLimitW))) {
    return false;
  }
  return pv / 1000 < 0.3 * expectedKw;
}

/// What the plan's forecast expects of the panels at [nowUtc] (kW AC),
/// from the day's steps; null outside them.
double? expectedKwAt(
    List<WeatherStep> steps,
    List<double> acKw,
    DateTime nowUtc) {
  for (var i = 0; i < steps.length && i < acKw.length; i++) {
    final st = steps[i];
    if (!nowUtc.isBefore(st.startUtc) &&
        nowUtc.isBefore(st.startUtc.add(st.duration))) {
      return acKw[i];
    }
  }
  return null;
}

/// "Gemeten door je Fronius om 12:04", with the live line, for the why
/// sheet; null when nothing fresh is known.
WhyLine? liveMeasuredWhyLine(DateTime nowUtc, {List<WeatherStep>? steps}) {
  final svc = LiveService.instance;
  final r = svc.reading.value;
  final text =
      liveLineText(r, nowUtc, batteryKwh: svc.batteryKwh, steps: steps);
  if (r == null || text == null) return null;
  // E28: every device that measured it, not only the grid meter.
  return WhyLine(
      '$text ${S.liveGemetenDoor(S.joinNames(r.allSources), clockAt(r.at))}.',
      key: const ValueKey('waarom_gemeten'));
}

/// The line in the day's card. Listens to [LiveService]; the clock is
/// looked at on every reading and every rebuild of Today (once a minute),
/// so a stale reading goes away by itself.
class LiveLine extends StatelessWidget {
  const LiveLine(
      {super.key,
      this.service,
      this.expectedKw,
      this.advise = true,
      this.steps,
      this.onCharts,
      this.onLowHelp,
      this.adviseMinKw,
      this.adviseFits,
      this.prices});

  /// Verbeteringen E (E4): the lightest heating draw of the user's own
  /// appliances (kW); null: [kLiveAdviseMinKw].
  final double? adviseMinKw;

  /// K9 (advice step 5.10): the user's own appliances, for "genoeg voor:
  /// …" ([liveLineText]); null: [adviseMinKw] as before.
  final List<LiveFit>? adviseFits;

  /// E23: today's ranked price hours; null or empty: no hourly prices.
  final List<PriceHour>? prices;

  /// Grafieken ([kCharts]): a small link to the charts under the line;
  /// null: none.
  final VoidCallback? onCharts;

  /// "Mijn panelen leveren te weinig" in the help pages, under the line
  /// that says so; null: none.
  final VoidCallback? onLowHelp;

  /// Review r8: the day's forecast, for when the sun is gone.
  final List<WeatherStep>? steps;

  /// Review 10 #4: false under a head that says to wait or start later.
  final bool advise;

  /// Tests pass their own.
  final LiveService? service;

  /// SCEN #14: what the forecast expects of the panels at a moment (kW);
  /// null: nothing to compare with.
  final double? Function(DateTime utc)? expectedKw;

  @override
  Widget build(BuildContext context) {
    final svc = service ?? LiveService.instance;
    return ValueListenableBuilder<LiveReading?>(
      valueListenable: svc.reading,
      builder: (context, r, _) {
        final now = clock.now().toUtc();
        final text = liveLineText(r, now,
            batteryKwh: svc.batteryKwh,
            advise: advise,
            steps: steps,
            adviseMinKw: adviseMinKw,
            adviseFits: adviseFits,
            rankNow: priceRankAt(prices, now));
        // Afgewezen-B: the inverter's own FAULT shows even when there is
        // no power sentence (a stopped inverter often gives no power).
        final fault = r != null &&
            r.inverterFault == true &&
            r.freshAt(now);
        if (text == null && !fault) return const SizedBox.shrink();
        final theme = Theme.of(context);
        final style = theme.textTheme.bodySmall
            ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
        // With a fault the inverter's own message says more than "less
        // than expected": one line, not two.
        final less = !fault &&
            lessSunThanExpected(r, now, expectedKw?.call(now),
                panelKwp: svc.panelKwp,
                exportLimitW: svc.exportLimitW);
        return Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (text != null)
                Text(text, key: const ValueKey('live_regel'), style: style),
              if (fault)
                Text(S.liveOmvormerStoring,
                    key: const ValueKey('live_omvormer_storing'),
                    style: style?.copyWith(color: theme.colorScheme.error)),
              if (less)
                Text(S.liveMinderZon,
                    key: const ValueKey('live_minder_zon'), style: style),
              if (less && onLowHelp != null)
                TextButton.icon(
                  key: const ValueKey('live_minder_hulp'),
                  style: startEdgeLink(),
                  icon: AppIcon(Icons.help_outline,
                      size: scaledIconSize(context, 18)),
                  label: Text(faqLowYieldQuestion()),
                  onPressed: onLowHelp,
                ),
              if (onCharts != null)
                TextButton.icon(
                  key: const ValueKey('live_grafieken'),
                  style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact),
                  icon: AppIcon(Icons.show_chart,
                      size: scaledIconSize(context, 18)),
                  label: Text(S.grafiekTitel),
                  onPressed: onCharts,
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Verbeteringen E (E19, owner): how long trouble must last before the
/// line under the day's act says to wait: two readings this far apart.
const kLiveTroubleFor = Duration(minutes: 10);

/// E19: remembers since when a fresh reading has said trouble: the
/// inverter's own FAULT, or much less sun than the forecast expects
/// ([lessSunThanExpected]). One per [LiveService] ([troubleWatchOf]),
/// fed by [LiveHeadNote] on every reading.
class LiveTroubleWatch {
  DateTime? _since;

  /// Whether [r] (at [nowUtc]) has said trouble for [kLiveTroubleFor] or
  /// longer, counted by the readings' own times. A fresh reading without
  /// trouble, or none fresh, starts over.
  bool lasted(LiveReading? r, DateTime nowUtc,
      {double? expectedKw, double? panelKwp, int? exportLimitW}) {
    if (r == null || !r.freshAt(nowUtc)) {
      _since = null;
      return false;
    }
    final trouble = r.inverterFault == true ||
        lessSunThanExpected(r, nowUtc, expectedKw,
            panelKwp: panelKwp, exportLimitW: exportLimitW);
    if (!trouble) {
      _since = null;
      return false;
    }
    final since = _since ??= r.at;
    if (r.at.isBefore(since)) _since = r.at;
    return r.at.difference(_since!) >= kLiveTroubleFor;
  }
}

final _troubleWatches = Expando<LiveTroubleWatch>('trouble');

/// E19: the watch of [svc] (made on first use).
LiveTroubleWatch troubleWatchOf(LiveService svc) =>
    _troubleWatches[svc] ??= LiveTroubleWatch();

/// E19 (owner: keep the head): one line under the day's act while a fresh
/// fault or much less sun than expected has lasted [kLiveTroubleFor]:
/// "Je panelen leveren nu veel minder dan verwacht. Wacht als het kan."
/// Nothing otherwise (no device linked, or all well).
class LiveHeadNote extends StatelessWidget {
  const LiveHeadNote({super.key, this.service, this.expectedKw});

  /// Tests pass their own.
  final LiveService? service;

  /// What the forecast expects of the panels at a moment (kW).
  final double? Function(DateTime utc)? expectedKw;

  @override
  Widget build(BuildContext context) {
    final svc = service ?? LiveService.instance;
    return ValueListenableBuilder<LiveReading?>(
      valueListenable: svc.reading,
      builder: (context, r, _) {
        final now = clock.now().toUtc();
        final show = troubleWatchOf(svc).lasted(r, now,
            expectedKw: expectedKw?.call(now), panelKwp: svc.panelKwp,
                exportLimitW: svc.exportLimitW);
        if (!show) return const SizedBox.shrink();
        final theme = Theme.of(context);
        return Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(S.liveWachtAlsHetKan,
              key: const ValueKey('live_wacht'),
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        );
      },
    );
  }
}
