/// Saving without a time advantage (internal notes §4),
/// only with figures from a source (internal notes
/// contracten-zonder-panelen-2026-11.md §4): Milieu Centraal (washing
/// machine and dishwasher pages, changed 29-06-2026) and ENERGY STAR
/// (clothes dryers). One tip at a time, only for appliances the user
/// has; "Doe ik" counts it once.
library;

import 'appliance_spec.dart';

enum TipId {
  /// "2 tot 3 keer goedkoper dan een wasje op 40 graden" (Milieu Centraal).
  /// No kWh: the app does not know what a 40 °C wash uses.
  wash30,

  /// Eco 40-60: "gemiddeld 25%" less than cotton at the same temperature
  /// (Milieu Centraal): 25% of 0.65 kWh = 0.16 kWh (research §4). A
  /// programme European law asks for (Regulation (EU) 2019/2023, from 1
  /// March 2021; Great Britain, S.I. 2021/745): only in Europe
  /// ([allTips]' eco4060), machines sold elsewhere need not have it.
  washEco,

  /// "Was altijd met een volle trommel" (Milieu Centraal, no figure).
  washFull,

  /// Dishwasher eco: "meer dan 25% stroom" (Milieu Centraal): 25% of
  /// 0.9 kWh = 0.22 kWh (research §4).
  dishEco,

  /// Only start the dishwasher when it is completely full, so it runs
  /// less often. Milieu Centraal, vaatwasser page (last changed 15 December
  /// 2026, checked 24 December 2026,
  /// https://www.milieucentraal.nl/energie-besparen/apparaten-in-huis/vaatwasser/):
  /// "zet je de vaatwasmachine pas aan als deze helemaal vol zit; dan
  /// scheelt dat een flink aantal afwasbeurten per jaar." and "Altijd vol in
  /// plaats van driekwart vol laten draaien bespaart daardoor bijna 20
  /// procent op het stroomgebruik." 20% of 0.9 kWh = 0.18 kWh (research §4).
  dishFull,

  /// No pre-rinsing with warm water: "ongeveer een derde" of the water
  /// and energy of rinsing (Milieu Centraal); no kWh figure.
  noPrerinse,

  /// On a sunny day: the line instead of the dryer saves the whole run
  /// (the dryer's kWh as the app counts it, sun_week.dart runKwh).
  lineDry,

  /// A heat-pump dryer: "around 70% less energy than a conventional
  /// clothes dryers" (ENERGY STAR). A purchase, not counted per run.
  heatPumpDryer,
}

class Tip {
  final TipId id;

  /// The appliance it is for.
  final ApplianceId kind;

  /// Its stored id ('wasmachine', …).
  String get appliance => kind.id;

  /// The source, shown with the tip.
  final String source;

  /// kWh one "Doe ik" saves, or null (no figure in the source).
  final double? kwh;
  const Tip(this.id, this.kind, this.source, this.kwh);
}

const _mc = 'Milieu Centraal';

/// The source the tips quote that readers outside the Netherlands and
/// Belgium do not know (review 6, §15.4).
const dutchTipSource = _mc;

/// [dryerKwh]: one dryer run as the app counts it. [eco4060]: washing
/// machines here have the programme "eco 40-60" (Europe).
/// [heatPumpDryer]: the dryer at home is one already: no tip to buy it.
List<Tip> allTips(
        {required double dryerKwh,
        bool eco4060 = true,
        bool heatPumpDryer = false}) =>
    [
      const Tip(TipId.wash30, ApplianceId.washer, _mc, null),
      if (eco4060) const Tip(TipId.washEco, ApplianceId.washer, _mc, 0.16),
      const Tip(TipId.washFull, ApplianceId.washer, _mc, null),
      const Tip(TipId.dishEco, ApplianceId.dishwasher, _mc, 0.22),
      const Tip(TipId.dishFull, ApplianceId.dishwasher, _mc, 0.18),
      const Tip(TipId.noPrerinse, ApplianceId.dishwasher, _mc, null),
      Tip(TipId.lineDry, ApplianceId.dryer, '', dryerKwh),
      if (!heatPumpDryer)
        const Tip(TipId.heatPumpDryer, ApplianceId.dryer, 'ENERGY STAR', null),
    ];

/// How long a tip rests after "Doe ik" before it may come back.
const kTipRestDays = 7;

/// "Doe ik" on something to buy is not asked again every week.
const kPurchaseTipRestDays = 365;

/// What the user did with the tips (kept in the preferences).
class TipState {
  /// "Niet voor mij": never again.
  final Set<TipId> never;

  /// The last day ('yyyy-mm-dd') each tip was ticked "Doe ik".
  final Map<TipId, String> done;

  /// The tip shown on [shownDay], so it stays the same all day.
  final TipId? shown;
  final String? shownDay;

  const TipState(
      {this.never = const {}, this.done = const {}, this.shown, this.shownDay});

  Map<String, dynamic> toJson() => {
        'never': [for (final t in never) t.name],
        'done': {for (final e in done.entries) e.key.name: e.value},
        if (shown != null) 'shown': shown!.name,
        if (shownDay != null) 'shownDay': shownDay,
      };

  static TipState fromJson(Object? j) {
    if (j is! Map) return const TipState();
    TipId? id(Object? n) => TipId.values.where((t) => t.name == n).firstOrNull;
    return TipState(
      never: {
        if (j['never'] is List)
          for (final n in j['never'] as List)
            if (id(n) case final TipId t) t,
      },
      done: {
        if (j['done'] is Map)
          for (final e in (j['done'] as Map).entries)
            if (id(e.key) case final TipId t)
              if (e.value is String) t: e.value as String,
      },
      shown: id(j['shown']),
      shownDay: j['shownDay'] is String ? j['shownDay'] as String : null,
    );
  }
}

int _daysBetween(String a, String b) {
  final x = DateTime.tryParse(a), y = DateTime.tryParse(b);
  if (x == null || y == null) return 1 << 20;
  return DateTime.utc(y.year, y.month, y.day)
      .difference(DateTime.utc(x.year, x.month, x.day))
      .inDays;
}

/// Today's one tip, or null. [today] is 'yyyy-mm-dd'; [appliances] the
/// chosen ones; [sunny]: today is a sunny day (the line instead of the
/// dryer). The tip of the day stays all day (also after "Doe ik": then it
/// shows as counted); the next day the next one in turn.
///
/// [onlyLineDry]: only the line instead of the dryer, or nothing (with
/// panels on a warm sunny day, review 4 item 8; the other tips stay for
/// grey days).
Tip? tipFor({
  required String today,
  required Set<String> appliances,
  required bool sunny,
  required TipState state,
  required double dryerKwh,
  bool onlyLineDry = false,
  bool eco4060 = true,
  bool heatPumpDryer = false,
}) {
  final tips = [
    for (final t in allTips(
        dryerKwh: dryerKwh, eco4060: eco4060, heatPumpDryer: heatPumpDryer))
      if (appliances.contains(t.appliance) &&
          !state.never.contains(t.id) &&
          (t.id != TipId.lineDry || sunny) &&
          (!onlyLineDry || t.id == TipId.lineDry))
        t,
  ];
  if (tips.isEmpty) return null;
  if (state.shownDay == today) {
    return tips.where((t) => t.id == state.shown).firstOrNull;
  }
  bool resting(Tip t) {
    final d = state.done[t.id];
    return d != null &&
        _daysBetween(d, today) <
            (t.id == TipId.heatPumpDryer ? kPurchaseTipRestDays : kTipRestDays);
  }

  // A sunny day: the line first, it saves the most.
  final line = tips.where((t) => t.id == TipId.lineDry && !resting(t));
  if (line.isNotEmpty) return line.first;
  final free = [
    for (final t in tips)
      if (!resting(t) && t.id != TipId.lineDry) t
  ];
  if (free.isEmpty) return null;
  // The next one after the last shown, so it is not always the same.
  final last = state.shown;
  if (last != null) {
    final i = TipId.values.indexOf(last);
    for (final t in free) {
      if (TipId.values.indexOf(t.id) > i) return t;
    }
  }
  return free.first;
}

/// r5-b (review 5, §3.1): whether today's tip is the line instead of the
/// dryer ([tipFor] with [onlyLineDry], as the tip card asks it on a warm
/// sunny day with panels). Then that tip is the dryer's one advice: the
/// plan says nothing else about the dryer that day.
bool lineDryTipToday({
  required String today,
  required Set<String> appliances,
  required TipState state,
  required double dryerKwh,
}) =>
    tipFor(
            today: today,
            appliances: appliances,
            sunny: true,
            state: state,
            dryerKwh: dryerKwh,
            onlyLineDry: true)
        ?.id ==
    TipId.lineDry;
