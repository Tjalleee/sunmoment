// Review 5, §8.3 (architect §2.3, step 2): the user's answers for each
// built-in appliance as one value, instead of 16 loose fields on Settings.
// The JSON stays flat: the same top-level keys of `settings_v1`, in the
// same order, so older app versions, house copies (data/profiles.dart),
// sync blocks and phone moves read it as before. Settings keeps a getter
// and setter per old field name for the ~300 call sites.
library;

import '../core/appliance_spec.dart';
import '../core/day_plan.dart' show Appliance, TimerKind;
import 'settings.dart' show Settings;

/// What the user said about one built-in appliance ([ApplianceId]).
///
/// Some answers can follow the washing machine: the dishwasher's timer,
/// how far ahead it goes and its step are null then ("the same timer"),
/// and the dryer has [sameAsWasher]. The washing machine itself always
/// has a [timerKind], [maxAheadHours] and [timerStepMinutes].
class ApplianceSettings {
  /// How long the program the user uses runs, minutes (an eco program
  /// takes much longer: with "ready in" the machine then starts earlier).
  final int programMinutes;

  /// The kind of timer; null for the dishwasher: the washing machine's.
  final TimerKind? timerKind;

  /// How far ahead the timer can be set, hours; null for the dishwasher:
  /// the washing machine's.
  final int? maxAheadHours;

  /// The steps a relative timer goes in, minutes ([Settings.timerStepChoices]); null for the
  /// dishwasher: the washing machine's.
  final int? timerStepMinutes;

  /// What one run uses, kWh, when the user says so (r4-b2, review 4,
  /// #12); null: the app's own figure.
  final double? runKwh;

  /// The dryer only: it uses the washing machine's timer (when that is
  /// chosen too).
  final bool sameAsWasher;

  const ApplianceSettings({
    required this.programMinutes,
    this.timerKind,
    this.maxAheadHours,
    this.timerStepMinutes,
    this.runKwh,
    this.sameAsWasher = false,
  });

  /// Whole hours by default, for everyone: many machines only set whole
  /// hours, and a whole hour can be set on every machine.
  static const defaultTimerStepMinutes = 60;
  static const defaultMaxAheadHours = 12;

  /// The answers of a new user (and of settings from before a question).
  static ApplianceSettings defaults(ApplianceId id) => switch (id) {
        ApplianceId.washer => ApplianceSettings(
            programMinutes: Appliance.washer.programDuration.inMinutes,
            timerKind: TimerKind.readyIn,
            maxAheadHours: defaultMaxAheadHours,
            timerStepMinutes: defaultTimerStepMinutes),
        ApplianceId.dishwasher => ApplianceSettings(
            programMinutes: Appliance.dishwasher.programDuration.inMinutes),
        ApplianceId.dryer => ApplianceSettings(
            programMinutes: Appliance.dryer.programDuration.inMinutes,
            timerKind: TimerKind.readyIn,
            maxAheadHours: defaultMaxAheadHours,
            timerStepMinutes: defaultTimerStepMinutes),
      };

  /// This value with the given answers changed. A nullable answer is
  /// cleared by passing null explicitly.
  ApplianceSettings copyWith({
    int? programMinutes,
    Object? timerKind = _keep,
    Object? maxAheadHours = _keep,
    Object? timerStepMinutes = _keep,
    Object? runKwh = _keep,
    bool? sameAsWasher,
  }) =>
      ApplianceSettings(
        programMinutes: programMinutes ?? this.programMinutes,
        timerKind: identical(timerKind, _keep)
            ? this.timerKind
            : timerKind as TimerKind?,
        maxAheadHours: identical(maxAheadHours, _keep)
            ? this.maxAheadHours
            : maxAheadHours as int?,
        timerStepMinutes: identical(timerStepMinutes, _keep)
            ? this.timerStepMinutes
            : timerStepMinutes as int?,
        runKwh: identical(runKwh, _keep) ? this.runKwh : runKwh as double?,
        sameAsWasher: sameAsWasher ?? this.sameAsWasher,
      );

  @override
  bool operator ==(Object other) =>
      other is ApplianceSettings &&
      other.programMinutes == programMinutes &&
      other.timerKind == timerKind &&
      other.maxAheadHours == maxAheadHours &&
      other.timerStepMinutes == timerStepMinutes &&
      other.runKwh == runKwh &&
      other.sameAsWasher == sameAsWasher;

  @override
  int get hashCode => Object.hash(programMinutes, timerKind, maxAheadHours,
      timerStepMinutes, runKwh, sameAsWasher);
}

const Object _keep = Object();

/// The flat keys of `settings_v1` that hold [id]'s answers. They never
/// change (older versions, house copies and phone moves read them).
({
  String timerKind,
  String maxAheadHours,
  String timerStep,
  String program,
  String runKwh,
  String? sameAsWasher,
}) applianceSettingsKeys(ApplianceId id) => switch (id) {
      ApplianceId.washer => (
          timerKind: 'washerTimerKind',
          maxAheadHours: 'timerMaxAheadHours',
          timerStep: 'washerTimerStepMinutes',
          program: 'washerProgramMinutes',
          runKwh: 'washerRunKwh',
          sameAsWasher: null,
        ),
      ApplianceId.dishwasher => (
          timerKind: 'dishwasherTimerKind',
          maxAheadHours: 'dishwasherMaxAheadHours',
          timerStep: 'dishwasherTimerStepMinutes',
          program: 'dishwasherProgramMinutes',
          runKwh: 'dishwasherRunKwh',
          sameAsWasher: null,
        ),
      ApplianceId.dryer => (
          timerKind: 'dryerTimerKind',
          maxAheadHours: 'dryerMaxAheadHours',
          timerStep: 'dryerTimerStepMinutes',
          program: 'dryerProgramMinutes',
          runKwh: 'dryerRunKwh',
          sameAsWasher: 'dryerSameAsWasher',
        ),
    };

/// Every built-in appliance's answers from the flat keys of `settings_v1`,
/// read as Settings always read them: a missing or unknown answer takes
/// [ApplianceSettings.defaults] (the dishwasher's timer answers stay null:
/// the same as the washing machine's); a step that is no
/// choice of the app, a
/// program outside 15..480 minutes (clamped) or an unbelievable kWh is not
/// taken. A value of the wrong type throws (the safe start then drops that
/// one key, `Settings._withoutOneField`).
Map<ApplianceId, ApplianceSettings> applianceSettingsFromJson(
    Map<String, dynamic> j) {
  TimerKind kindOf(Object? name, TimerKind fallback) {
    for (final k in TimerKind.values) {
      if (k.name == name) return k;
    }
    return fallback;
  }

  return {
    for (final id in ApplianceId.values)
      id: () {
        final k = applianceSettingsKeys(id);
        final d = ApplianceSettings.defaults(id);
        final rawKind = j[k.timerKind];
        return ApplianceSettings(
          // Settings from before these questions get the old fixed
          // program lengths and whole hours (any machine can set them).
          programMinutes: _storedProgram(j[k.program]) ?? d.programMinutes,
          timerKind: d.timerKind == null
              ? (rawKind == null ? null : kindOf(rawKind, TimerKind.readyIn))
              // A dryer saved before its timer question had clock times only.
              : kindOf(rawKind,
                  id == ApplianceId.dryer ? TimerKind.none : d.timerKind!),
          // R12 #6/#7: as num, and 1..24 h as for own appliances.
          maxAheadHours:
              _finiteInt(j[k.maxAheadHours])?.clamp(1, 24) ??
                  d.maxAheadHours,
          timerStepMinutes: _storedStep(j[k.timerStep]) ?? d.timerStepMinutes,
          runKwh: _storedRunKwh(j[k.runKwh]),
          sameAsWasher: k.sameAsWasher == null
              ? false
              : j[k.sameAsWasher!] as bool? ?? false,
        );
      }(),
  };
}

/// A stored timer step, or null when there is none (or it is not one of
/// [Settings.timerStepChoices]).
int? _storedStep(Object? raw) {
  final v = (raw as num?)?.toInt();
  return Settings.timerStepChoices.contains(v) ? v : null;
}

/// A stored kWh per run, or null (the app's own figure) when there is none
/// or it is not believable.
double? _storedRunKwh(Object? raw) {
  if (raw is! num) return null;
  final v = raw.toDouble();
  return v.isFinite && v >= Settings.minRunKwh && v <= Settings.maxRunKwh
      ? v
      : null;
}

/// A whole number from stored JSON, or null when it is not a finite number.
int? _finiteInt(Object? v) => v is num && v.isFinite ? v.toInt() : null;

/// A stored program length, or null (the default) when there is none.
/// P056-7 (honderd perspectieven): within the built-in appliances' own
/// range ([Settings.minProgramMinutes]..[Settings.maxProgramMinutes], as
/// the stepper), not the own appliances' 15 minutes.
int? _storedProgram(Object? raw) => _finiteInt(raw)
    ?.clamp(Settings.minProgramMinutes, Settings.maxProgramMinutes);

/// Every built-in appliance's answers as the flat keys of `settings_v1`,
/// in the order `Settings.toJson` always wrote them (timers, then steps,
/// programs and kWh): the same text as before for the same answers. The
/// dishwasher writes its "same as the washing machine" answers as null;
/// a kWh only when set.
Map<String, dynamic> applianceSettingsToJson(
    Map<ApplianceId, ApplianceSettings> all) {
  ApplianceSettings of(ApplianceId id) =>
      all[id] ?? ApplianceSettings.defaults(id);
  final ids = ApplianceId.values;
  return {
    for (final id in ids) ...{
      applianceSettingsKeys(id).timerKind: of(id).timerKind?.name,
      applianceSettingsKeys(id).maxAheadHours: of(id).maxAheadHours,
      if (applianceSettingsKeys(id).sameAsWasher case final String k)
        k: of(id).sameAsWasher,
    },
    for (final id in ids)
      applianceSettingsKeys(id).timerStep: of(id).timerStepMinutes,
    for (final id in ids)
      applianceSettingsKeys(id).program: of(id).programMinutes,
    for (final id in ids)
      if (of(id).runKwh case final double kwh)
        applianceSettingsKeys(id).runKwh: kwh,
  };
}
