// r5-d (review 5, the home battery developed further): what Today shows of
// the home battery's estimate (core/battery.dart, [DayPlan.battery]).
// Today's layout (lib/ui/today.dart) places these; this file only says
// what they say.
library;

import 'package:flutter/material.dart';

import '../../core/battery.dart' show BatteryDay;
import '../../core/day_plan.dart';
import '../../core/export_limit_charge.dart';
import '../../core/live_reading.dart' show LiveReading;
import '../../core/place_clock.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../why_sheet.dart';
import '../why_text.dart';
import '../app_icon.dart';
import '../icon_scale.dart' show scaledIconSize;

/// Below this, kWh for the evening is not worth a line.
const kBatteryLineMinKwh = 0.5;

/// Below this, what the sun puts in the battery reads "0" ("± 0 kWh"):
/// "bijna geen zon" instead ([BatteryPlanLine.timingText]).
const kBatteryNoSunKwh = 0.05;

/// Below this, the car card does not mention the battery.
const kBatteryCarMinKwh = 1.0;

/// The row of a run "uit je batterij" ([PlannedRun.fromBattery]):
/// "Wasdroger: vanavond uit je batterij, vanaf 19:00"; null when
/// [applianceId] has no such run on [plan]. One advice per appliance
/// (design review 5, §3.0 #1): Today shows this instead of the "past niet
/// in de zon" line and instead of "morgen om 14:00" for that appliance.
///
/// u2today (low, dim 57): [isToday] false (the Morgen tab): "morgenavond",
/// not "vanavond".
String? batteryRowText(DayPlan plan, String applianceId,
    {bool isToday = true}) {
  final run = plan.batteryRunOf(applianceId);
  if (run == null) return null;
  final name = S.applianceName(applianceId), at = clockAt(run.startUtc);
  // In winter the sun is off the panels at noon: such a run starts at 14:00,
  // which is no evening.
  if (placeFields(run.startUtc).hour < 17) {
    return S.aiAccuRijDag(name, at, isToday: isToday);
  }
  return isToday ? S.accuRij(name, at) : S.accuRijMorgen(name, at);
}

/// "Schatting: ongeveer 4,8 kWh uit je batterij. …"
/// ([BatteryDay.carFromBatteryKwh]); null without enough. R6-B (review 6,
/// §6.3): no longer on the car card (it read as an offer); kept for the
/// warning of a later version.
String? batteryCarText(DayPlan plan) {
  final kwh = plan.battery?.carFromBatteryKwh ?? 0;
  if (kwh < kBatteryCarMinKwh) return null;
  return S.accuAuto(S.decimalShort(kwh));
}

/// The one quiet line under the plan: what is in the battery for the
/// evening and how long it lasts, with its (i) ([batteryWhy]). Nothing
/// when the plan has no battery estimate or too little for the evening.
/// The runs "uit je batterij" are said in their own rows
/// ([batteryRowText]), the car in the car card ([batteryCarText]).
class BatteryEveningLine extends StatelessWidget {
  final DayPlan plan;
  const BatteryEveningLine({super.key, required this.plan});

  /// The line's text, or null when it shows nothing.
  static String? textOf(DayPlan plan) {
    final b = plan.battery;
    if (b == null || b.eveningKwh < kBatteryLineMinKwh) return null;
    final until = b.untilMorning
        ? S.accuTotOchtend
        : b.emptyAtUtc == null
            ? null
            : S.accuTot(clockAt(roundQuarter(b.emptyAtUtc!)));
    return [S.batterijAvond(S.decimalShort(b.eveningKwh)), ?until].join(S.zinTussen);
  }

  @override
  Widget build(BuildContext context) {
    final text = textOf(plan);
    final b = plan.battery;
    if (text == null || b == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(text,
                  key: const ValueKey('batterij_avond'),
                  style: Theme.of(context).textTheme.bodySmall),
            ),
          ),
          SumInfoButton(
              why: () => batteryWhy(b, heatingKw: plan.heatPumpKw)),
        ],
      ),
    );
  }
}

/// 7.6.2: today's home-battery estimate as Today last made it (null:
/// none, or the "gewone dag"); "Hoe vol is hij nu?" in Settings starts
/// from it too.
BatteryDay? lastHomeBatteryToday;

/// 7.6.2: where "Hoe vol is hij nu?" starts: the estimate of now from
/// [today] (else [lastHomeBatteryToday]), else the last reading, else 50.
/// A quick OK then does not keep a reading of days ago as one of now.
///
/// Group AF (round 6): first what a linked battery measures now ([live],
/// fresh, its percent of the whole battery as the sheet asks it): before,
/// the sheet started from the estimate while the battery's own percent
/// stood in the live line above it, so a quick OK stored the estimate.
int homeBatteryStartPct(Settings s, DateTime nowUtc,
    {BatteryDay? today, LiveReading? live}) {
  final soc = live?.batterySocPct;
  if (live != null && soc != null && soc.isFinite && live.freshAt(nowUtc)) {
    return soc.round().clamp(0, 100);
  }
  final b = s.homeBatterySpec;
  final day = today ?? lastHomeBatteryToday;
  final kwh = b == null || day == null || day.battery != b
      ? null
      : day.kwhAt(nowUtc);
  if (b != null && kwh != null) return b.pctOf(kwh);
  return s.homeBatteryLevelPct ?? 50;
}

/// R3-B (review 6, §6.6, P-22/23, UX-27, E-53): for a home with a battery
/// of a known size the battery line is the one line under the plan (in
/// place of the kWh line): "Je batterij: vanavond ± 6 kWh, genoeg tot
/// ± 02:00", with "Hoe vol is hij nu?" beside it (the same sheet as
/// off-grid) and one (i). Under it, small, what the timing means today
/// (§6.5, §6.7): when it is full, that it does not fill, or that it takes
/// everything.
class BatteryPlanLine extends StatelessWidget {
  final DayPlan plan;

  /// A grey day (no sun plan): §6.7.
  final bool lowSun;

  /// "Hoe vol is hij nu?"; null: no button (a day other than today).
  final VoidCallback? onLevel;

  /// What the plan saves, said in the (i) sheet ("Dit plan scheelt je
  /// …", or the kWh): the one figure this line replaces.
  final String? saving;

  /// Review 10 #5: the day's head gives a timer or a later start. Then
  /// "Het tijdstip maakt dan weinig uit" would contradict it: left out.
  final bool headLater;

  /// u2today (low, dim 57): the plan of today; false on the Morgen tab
  /// ("morgenavond", not "vanavond").
  final bool isToday;

  /// c5pkg5 (concurrentie p7): the estimate is of the plug-in battery
  /// ([Settings.estimateIsPlug]): its own "vol" line and the app's
  /// assumption in the (i).
  final bool plug;

  /// E14 (schaduw group, `kExportLimitBattery`): the inverter's feed-in
  /// limit, kW, or null: then "Laat je batterij pas rond … laden" can
  /// take the timing line's place ([timingText]).
  final double? limitKw;

  /// 7.19.1: the "gewone dag" without a forecast. Then no timing line
  /// (no clock times, no charging tip): they would rest on a made-up day.
  final bool typical;

  /// Now, for today's plan ([timingText]); null on another day.
  final DateTime? nowUtc;
  const BatteryPlanLine(
      {super.key,
      required this.plan,
      this.isToday = true,
      this.plug = false,
      this.limitKw,
      this.typical = false,
      this.lowSun = false,
      this.headLater = false,
      this.onLevel,
      this.saving,
      this.nowUtc});

  /// "Je batterij: vanavond ± 6 kWh, genoeg tot ± 02:00"; null without an
  /// estimate or with too little for the evening.
  static String? eveningText(DayPlan plan, {bool isToday = true}) {
    final b = plan.battery;
    if (b == null || b.eveningKwh < kBatteryLineMinKwh) return null;
    final kwh = S.decimalShort(b.eveningKwh);
    // Group AF (round 6): to the quarter, as the (i) sheet says it
    // (why_text.dart, S.accuTot) and the evening line did. After midnight
    // the estimate's empty moment falls on any minute ("tot ± 03:49" on 70
    // of 145 such days of a made-up year) while the sheet said 03:45.
    final tot = b.untilMorning || b.emptyAtUtc == null
        ? null
        : clockAt(roundQuarter(b.emptyAtUtc!));
    return isToday
        ? S.accuRegel(kwh, tot: tot, ochtend: b.untilMorning)
        : S.accuRegelMorgen(kwh, tot: tot, ochtend: b.untilMorning);
  }

  /// What the moment of a run means with this battery today; null without
  /// an estimate. Full: "rond 13:00 vol, daarna gaat je zon naar het
  /// net". A grey day, or hardly anything for the evening: "raakt niet
  /// vol (± 2 kWh)": direct sun counts. Else: it takes everything.
  ///
  /// c5pkg5 (p7): [plug]: "Je stekkerbatterij is rond 12:30 vol. Wat je
  /// daarna aanzet, draait op zon die anders naar het net gaat."
  /// [nowUtc] (today): nothing about the sun's hours once they are over.
  static String? timingText(DayPlan plan,
      {bool lowSun = false,
      bool headLater = false,
      bool isToday = true,
      bool plug = false,
      double? limitKw,
      DateTime? nowUtc}) {
    final b = plan.battery;
    if (b == null) return null;
    // E14 (schaduw group): with a feed-in limit, charging later can keep
    // the sun above it (core/export_limit_charge.dart). Not for the
    // plug-in battery, and today not once that time has passed.
    // Review (Dec 2026): the advice rests on how fast the battery charges;
    // not on the assumed power (P004-1). It names what it keeps and the
    // limit it is about.
    if (limitKw != null && !plug && !b.battery.powerAssumed) {
      final advice = limitChargeStart(b, limitKw);
      if (advice != null &&
          (!isToday || advice.startUtc.isAfter(utcNow()))) {
        final at = clockAt(advice.startUtc);
        return [
          isToday ? S.accuLaadPas(at) : S.accuLaadPasMorgen(at),
          S.accuLaadPasWinst(S.decimalShort(advice.keptKwh),
              '${(limitKw * 1000).round()}'),
        ].join(S.zinTussen);
      }
    }
    // Today's sun is over: "full around 11:30, after that is the best
    // moment" is no advice any more.
    final end = plan.windowEndUtc;
    if (nowUtc != null && end != null && !nowUtc.isBefore(end)) return null;
    // update 4 (#16): it charges slower than the roof gives: from then
    // part of the sun goes to the grid, so the moment does matter.
    if (b.exportsFromUtc case final at?) return S.accuTeTraag(clockAt(at));
    if (b.fullAtUtc case final at?) {
      return plug
          ? S.accuStekkerVolRond(clockAt(at))
          : S.accuVolRond(clockAt(at));
    }
    if (lowSun || b.eveningKwh < kBatteryCarMinKwh) {
      // Logic cycle 2, round 4: a dark day puts nothing in it; "± 0 kWh"
      // read oddly, so the plain words.
      // update 4 (a50 #7): "morgen" on the Morgen tab.
      if (b.chargedKwh < kBatteryNoSunKwh) {
        return isToday ? S.accuBijnaGeenZon : S.accuBijnaGeenZonMorgen;
      }
      // P010-2 (open findings, 30 Nov 2026): a plug-in battery (often
      // with a balcony set, no roof) has its own words, as when it is full.
      // Split efficiency (30 Nov 2026): what the sun actually stores.
      return plug
          ? S.accuStekkerNietVol(S.decimalShort(b.storedFromSunKwh))
          : S.accuNietVol(S.decimalShort(b.storedFromSunKwh));
    }
    // Fixer 38 (review 104): "vangt alles" rests on how fast the battery
    // charges; on the assumed power (P004-1) the app does not know that.
    if (b.battery.powerAssumed) return null;
    return headLater ? null : S.accuVangtAlles;
  }

  @override
  Widget build(BuildContext context) {
    final b = plan.battery;
    if (b == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final evening = eveningText(plan, isToday: isToday);
    final timing = typical
        ? null
        : timingText(plan,
        lowSun: lowSun,
        headLater: headLater,
        isToday: isToday,
        plug: plug,
        limitKw: limitKw,
        nowUtc: nowUtc);
    return Padding(
      // Spacing standard (21 Nov 2026): under the plan's card (which
      // carries 12): 12 below, as every block.
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Flexible(
              child: Text(evening ?? timing ?? '',
                  key: const ValueKey('plan_batterij'),
                  style:
                      theme.textTheme.bodyMedium?.copyWith(color: muted)),
            ),
            SumInfoButton(
                key: const ValueKey('som_batterij'),
                why: () => batteryWhy(b,
                    heatingKw: plan.heatPumpKw, saving: saving, plug: plug)),
          ]),
          if (evening != null && timing != null)
            Text(timing,
                key: const ValueKey('plan_batterij_moment'),
                // Review (Dec 2026): the action (when to start charging)
                // reads at the size of the line above, not as fine print.
                style: theme.textTheme.bodyMedium?.copyWith(color: muted)),
          if (onLevel != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                key: const ValueKey('plan_batterij_stand'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                icon: AppIcon(Icons.edit_outlined, size: scaledIconSize(context, 18)),
                label: Text(S.accuStandVraag),
                onPressed: onLevel,
              ),
            ),
        ],
      ),
    );
  }
}
