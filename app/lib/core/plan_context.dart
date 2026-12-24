/// What the plans need from the settings besides the roof and the
/// appliances, as one explicit value (review 5, §8.2).
///
/// Before, `Settings.toAppliances()` set five process globals as a side
/// effect (the heat pump's load, the kWh per run the user entered, the
/// dryer's program, what the panels can give each run and the names of
/// own appliances), so a second `Settings` object (a housemate's settings
/// taken over, a phone-move file) changed them for the whole isolate.
/// Now `Settings.planContext()` makes this value, without side effects,
/// and the planner, the sun log, the price advice, off-grid and the home
/// battery get it (or what they need of it) as a parameter. Only the
/// names of own appliances stay a registry, for the ~40 texts that name a
/// run ([useApplianceNames] in `l10n/strings.dart`); it is seeded from the
/// active settings only (`Settings.load`, `Settings.save`, Today's load).
library;

import 'appliance_spec.dart';
import 'day_plan.dart';

class PlanContext {
  /// A heat pump's daytime load for heating this month, kW
  /// ([Settings.heatingLoadKwOn]); 0 without one. Every surplus the plans
  /// use counts it ([baseLoadKw]).
  final double heatingLoadKw;

  /// R3-B (review 6, §25.7): the part of [heatingLoadKw] that is the
  /// user's own base load minus the app's ([Settings.houseDeltaKw]); 0
  /// when not given.
  final double houseDeltaKw;

  /// The kWh per run the user entered for a built-in appliance, by id
  /// (r4-b2, review 4, #12); missing: the app's own figure. The planner
  /// gets the same numbers on its [Appliance]s ([Appliance.runKwh]).
  final Map<String, double> runKwhOverrides;

  /// The dryer's program, minutes: its kWh in the sun log when the user
  /// entered none ([runKwh]).
  final int dryerMinutes;

  /// The most of a run's kWh the own panels can give, per appliance id
  /// (0..1); missing: the whole run counts. See
  /// internal notes.
  final Map<String, double> sunShares;

  /// kWh per run of each own appliance (`eigen_N`), as the sun log counts
  /// it ([ownApplianceRunKwh]).
  final Map<String, double> ownKwh;

  const PlanContext({
    this.heatingLoadKw = 0,
    this.houseDeltaKw = 0,
    this.runKwhOverrides = const {},
    this.dryerMinutes = defaultDryerMinutes,
    this.sunShares = const {},
    this.ownKwh = const {},
  });

  /// This context with [shares] as its [sunShares].
  PlanContext withSunShares(Map<String, double> shares) => PlanContext(
      heatingLoadKw: heatingLoadKw,
      houseDeltaKw: houseDeltaKw,
      runKwhOverrides: runKwhOverrides,
      dryerMinutes: dryerMinutes,
      sunShares: shares,
      ownKwh: ownKwh);

  /// The built-in dryer's program, minutes.
  static const defaultDryerMinutes = 150;

  /// No heat pump, no own numbers, no caps: the app's own figures.
  static const none = PlanContext();

  /// The house's base load plus the heat pump ([baseLoadKw]).
  double baseLoadKwFor({required bool someoneHome}) =>
      baseLoadKw(someoneHome: someoneHome, heatingKw: heatingLoadKw);

  /// About how much power one run of [applianceId] uses, kWh: [foreign]
  /// (a housemate's own appliances, synced in) first, then the user's own
  /// number, the built-in figure (the dryer: 0.8 kW for its whole program,
  /// [dryerMinutes] or this context's), an own appliance's [ownKwh];
  /// unknown: 0.
  double runKwh(String applianceId,
      [Map<String, double> foreign = const {}, int? dryerMinutes]) {
    final f = foreign[applianceId];
    if (f != null) return f;
    // The user's own number (r4-b2): the same as the planner counts.
    final own = runKwhOverrides[applianceId];
    if (own != null) return own;
    switch (ApplianceId.tryParse(applianceId)) {
      // It heats its whole program, which the user sets.
      case ApplianceId.dryer:
        // GROUP-L (angle 120): as the label counts it with the switch on.
        return condenserDryerKwh(dryerMinutes ?? this.dryerMinutes);
      case final ApplianceId a:
        final spec = a.spec;
        return spec.runKwh ??
            spec.defaults.peakKw * spec.defaults.peakDuration.inMinutes / 60;
      case null:
        break;
    }
    return ownKwh[applianceId] ?? 0;
  }

  /// [runKwh] for a run on the own sun: never more than the panels can
  /// give it ([sunShares]).
  double sunRunKwh(String applianceId,
          [Map<String, double> foreign = const {}, int? dryerMinutes]) =>
      runKwh(applianceId, foreign, dryerMinutes) *
      (sunShares[applianceId] ?? 1.0);
}

/// One run of an own appliance, kWh: its watts for its time, only the
/// heavy part ([heavyMinutes], 15 by default) when only the start is
/// heavy, the same time the planner looks for sun for.
double ownApplianceRunKwh(
    {required int watt,
    required int minutes,
    required bool heavyAtStart,
    int heavyMinutes = 15}) {
  final m = heavyAtStart && minutes > heavyMinutes ? heavyMinutes : minutes;
  return watt / 1000 * m / 60;
}
