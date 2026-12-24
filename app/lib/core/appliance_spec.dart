/// The appliances built into the app, each described once (review 4, #48).
///
/// Before this file a new built-in appliance touched 15 Dart files (plus
/// the 23 translations): every place had its own switch or set of the
/// three string ids. Now the planner, the sun log, the price advice, the
/// habits, the sync and the screens look an appliance up here, and the
/// few places with settings of their own switch over [ApplianceId], so
/// the compiler names them. How to add one: internal notes §6.
///
/// Own appliances ([CustomAppliance], ids 'eigen_1', …) are not in here:
/// [ApplianceSpec.of] gives null for them and every caller keeps its own
/// rule for them.
library;

import 'dart:math' show max, min;

import 'package:flutter/widgets.dart' show IconData;
import 'package:material_symbols_icons/symbols.dart';

import '../config.dart' show dryerLabelKwhEnabled;
import '../l10n/strings.dart' show Strings;
import 'day_plan.dart';
import 'sun_gain.dart' show kDishwasherRunKwh, kWasherRunKwh;

/// A built-in appliance, typed. [id] is the string stored everywhere
/// (settings JSON `applianceIds`, the sun and shift logs, sync blocks,
/// notification payloads, widget and shortcut texts, phone moves): it
/// never changes, or stored data stops matching. The order is the order
/// on every screen and in the planner.
enum ApplianceId {
  washer('wasmachine', ApplianceSpec(
    defaults: Appliance.washer,
    runKwh: kWasherRunKwh,
    defaultRunsPerWeek: 3,
    laundry: true,
    selectedByDefault: true,
    inContractCheck: true,
    // Heating the water early on.
    runShape: [0.12, 0.43, 0.28, 0.05, 0.03, 0.03, 0.02, 0.04],
    icon: Symbols.local_laundry_service,
    name: _washerName,
  )),
  dishwasher('vaatwasser', ApplianceSpec(
    defaults: Appliance.dishwasher,
    runKwh: kDishwasherRunKwh,
    defaultRunsPerWeek: 5,
    selectedByDefault: true,
    inContractCheck: true,
    // Heating for the wash, then again for the rinse and drying.
    runShape: [0.08, 0.22, 0.06, 0.03, 0.18, 0.12, 0.16, 0.15],
    // Review 10 #22: a wide box with a drop, unlike the washing machine's
    // tall box with its round door (dishwasher_gen looked the same).
    icon: Symbols.dishwasher,
    name: _dishwasherName,
  )),
  dryer('wasdroger', ApplianceSpec(
    defaults: Appliance.dryer,
    laundry: true,
    inContractCheck: true,
    // Most at the start, less as the laundry dries.
    runShape: [0.20, 0.19, 0.17, 0.16, 0.14, 0.09, 0.03, 0.02],
    // A shirt over warm air, so it never looks like the washing machine.
    icon: Symbols.laundry,
    name: _dryerName,
  ));

  const ApplianceId(this.id, this.spec);

  /// The stored id ('wasmachine', 'vaatwasser', 'wasdroger').
  final String id;
  final ApplianceSpec spec;

  static final _byId = {for (final a in values) a.id: a};

  /// The built-in appliance with stored id [id], or null (an own
  /// appliance, a housemate's own appliance, or anything unknown).
  static ApplianceId? tryParse(String id) => _byId[id];
}

String _washerName(Strings s) => s.wasmachine;
String _dishwasherName(Strings s) => s.vaatwasser;
String _dryerName(Strings s) => s.wasdroger;

/// What the app knows of one built-in appliance.
class ApplianceSpec {
  /// The planner's defaults: peak power, program and heavy phase, timer
  /// kind, whether someone must be home ([Appliance.needsSomeoneHome]).
  /// The user's own answers replace some of them
  /// ([Settings.toAppliances]). Its id is [ApplianceId.id].
  final Appliance defaults;

  /// kWh per run with a source (the washer and dishwasher: Milieu
  /// Centraal yearly use), or null: the appliance heats for its heavy
  /// phase (the dryer): with [dryerLabelKwhEnabled] its run is
  /// [condenserDryerKwh] (label 3.0 kWh, at most [kDryerMaxElementKw]),
  /// without it [Appliance.peakKw] for its whole program. A number the user entered comes first
  /// ([Appliance.runKwh], [PlanContext.runKwhOverrides]).
  final double? runKwh;

  /// Runs a week the habits start from before anything is learned
  /// (core/habits.dart), or null: no proposal until learned or set.
  final int? defaultRunsPerWeek;

  /// Laundry: two days in a row only when no other good day is left
  /// (core/habits.dart).
  final bool laundry;

  /// Chosen for a new user (and for settings stored without a choice).
  final bool selectedByDefault;

  /// Counted in the monthly contract check (core/contract_check.dart),
  /// whose text names the appliances it speaks for.
  final bool inContractCheck;

  /// How a run spreads its kWh over 8 equal parts (core/run_shape.dart),
  /// or null: spread evenly, as for own appliances (update 4, #14).
  ///
  /// Source of the three shapes: REFIT: Electrical Load Measurements
  /// (Cleaned), D. Murray and L. Stankovic, University of Strathclyde,
  /// CC BY 4.0, https://doi.org/10.5281/zenodo.5063428. Derived once with
  /// app/tool/refit_shape.py from the start of the files of House 2 and
  /// House 3 (77 washing machine runs, 90 dishwasher runs, 63 dryer runs,
  /// British homes, 2013): each run cut into 8 equal parts, the share of
  /// its kWh per part averaged and rounded to 0.01. Coarse on purpose: one
  /// shape per kind of appliance, whatever the program.
  final List<double>? runShape;

  /// The icon, the same on every screen (ui/appliance_icons.dart).
  final IconData icon;

  /// The name in the current language ("Wasmachine"); the home-screen
  /// widgets, notifications and shortcuts get it from here too, through
  /// [Strings.applianceName] (the native widgets hold no appliance names).
  final String Function(Strings s) name;

  const ApplianceSpec({
    required this.defaults,
    this.runKwh,
    this.defaultRunsPerWeek,
    this.laundry = false,
    this.selectedByDefault = false,
    this.inContractCheck = false,
    this.runShape,
    required this.icon,
    required this.name,
  });

  /// The spec of the built-in appliance [id], or null.
  static ApplianceSpec? of(String id) => ApplianceId.tryParse(id)?.spec;

  /// Whether [id] is one of the built-in appliances.
  static bool isBuiltIn(String id) => ApplianceId.tryParse(id) != null;

  /// The built-in ids in their order.
  static final List<String> builtInIds = [
    for (final a in ApplianceId.values) a.id
  ];

  /// The ids chosen for a new user.
  static Set<String> defaultSelection() => {
        for (final a in ApplianceId.values)
          if (a.spec.selectedByDefault) a.id
      };

  /// GROUP-L (angle 119): whether [ids] hold a laundry appliance (the
  /// washing machine or the dryer). Without one (only a dishwasher, or own
  /// appliances) the texts of a grey day never speak of "de was".
  static bool anyLaundry(Iterable<String> ids) =>
      ids.any((id) => of(id)?.laundry ?? false);
}

/// GROUP-L (angle 120): one run of a condenser or vented dryer of 7 to 8
/// kg as the EU energy label counts it, kWh. Commission Delegated
/// Regulation (EU) No 392/2012, Annex VII: the label's yearly use is 160
/// runs of the cotton programme at full and half load, against a standard
/// of 140 × c^0.8 kWh a year (c: kg). The best class a dryer without a heat
/// pump reaches is B (EEI 65 to 76): 2.7 to 3.2 kWh a run at 7 kg, 3.0
/// to 3.5 at 8 kg. Vented dryers are class B or C, about the same.
const kCondenserDryerLabelKwh = 3.0;

/// u1plan (C38): the most a condenser or vented dryer's element draws,
/// kW. OWN CHOICE, not from a source: household dryers on a normal
/// socket have an element of about 2 to 2.5 kW. With the label's kWh
/// spread over a short programme, 30 minutes gave 6 kW, which no dryer
/// draws (and which no off-grid inverter of 3 kW would allow).
const kDryerMaxElementKw = 2.5;

/// The kWh of one run of a condenser or vented dryer of [programMinutes]
/// when the user entered none: with [dryerLabelKwhEnabled]
/// [kCondenserDryerLabelKwh], but never more than [kDryerMaxElementKw]
/// for the whole programme (so from 72 minutes on the label's 3.0 kWh);
/// without, the app's own 0.8 kW for the whole program (2.0 kWh for 150
/// minutes).
double condenserDryerKwh(int programMinutes) => dryerLabelKwhEnabled
    ? min(kCondenserDryerLabelKwh,
        kDryerMaxElementKw * max(0, programMinutes) / 60)
    : Appliance.dryer.peakKw * max(0, programMinutes) / 60;

/// u2plan (D87): the dryer's element power for [kwh] spread over
/// [programMinutes], never more than [kDryerMaxElementKw]: the user's own
/// kWh as well as the label's. A kWh that does not fit (3.5 kWh in 60
/// minutes) stays the run's kWh ([PlanContext.runKwhOverrides]); only the
/// power the planners ask of the sun or the inverter is capped.
double dryerPeakKw(double kwh, int programMinutes) => programMinutes <= 0
    ? kDryerMaxElementKw
    : min(kDryerMaxElementKw, kwh * 60 / programMinutes);
