import '../core/ev_charge.dart' show evChargeEfficiency, kEvMaxAmps;
import 'dart:convert';
import 'dart:math' show cos, max, min, pi, pow;

import 'package:flutter/widgets.dart' show StringCharacters;

import '../devices/device_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart'
    show
        ownEvMinAmpsEnabled,
        secondCarEnabled,
        answerFadeEnabled,
        attendedRunsEnabled,
        dryerAwayChoiceEnabled,
        coolingLoadEnabled,
        customHeavyMinutesEnabled,
        dryerLabelKwhEnabled,
        evReadyQuarterEnabled,
        outageWindowsEnabled,
        plugBatteryEstimateEnabled,
        readyByEnabled,
        seasonalShadeEnabled,
        specialWindowEnabled;
import '../core/nudge_budget.dart';
import '../feedback/error_log.dart';
import '../core/place_clock.dart';
import '../core/appliance_spec.dart';
import '../core/home_connect_logic.dart' show HomeConnectConfig;
import '../core/day_plan.dart';
import '../core/dk_grid.dart';
import '../core/flex_load.dart';
import '../core/off_grid.dart';
import '../core/battery.dart'
    show batteryLevel, BatteryHouse;
import '../core/pv_model.dart' show typicalYearKwh;
import '../core/price_advice.dart'
    show AllInFormula, QuietHours, kSunFeedInWeight;
import '../core/outage_windows.dart' show OutageSlot, OutageWindows;
import '../core/quiet_hours.dart' show setAwakeHours;
import '../core/plan_context.dart';
import '../core/pv_system.dart';
import '../core/tariff.dart';
import '../core/sun_week.dart' show sunShareOf;
import '../core/small_devices.dart' show SmallDevice;
import '../l10n/language.dart';
import '../l10n/strings.dart' show S, useApplianceNames, useRegion;
import 'appliance_settings.dart';
import 'home_rhythm.dart';
import 'countries.dart';
import 'day_prices.dart'
    show
        energinetPricesStopped,
        offersDynamicPrices,
        hasHourlyPriceSource,
        priceZoneFor,
        usesPriceEstimate;
import 'own_price.dart' show ownPriceActive, ownPriceFormula;
import 'dk_grid_store.dart';
import 'places.dart';
import 'profiles.dart' show Houses;
import '../core/regelboek.dart';
import 'savings.dart';
import 'settings_registry.dart' show settingsKeyInfo;
import 'world_savings.dart' show worldRegionOf, worldRegionNets;
import 'your_system.dart'
    show YourSystem, storedDay, storedMachineNotes;


export 'appliance_settings.dart' show ApplianceSettings;
export 'home_rhythm.dart' show HomeRhythm;
export 'your_system.dart' show YourSystem;
/// Which battery stores the household's solar power. Both is possible.
enum BatteryKind {
  none,
  home,
  plug,
  both;

  bool get hasHome => this == home || this == both;
  bool get hasPlug => this == plug || this == both;

  static BatteryKind of({required bool home, required bool plug}) =>
      home && plug ? both : home ? BatteryKind.home : plug ? BatteryKind.plug : none;
}

/// Light or dark screens, or as the phone is set (the default).
enum AppTheme { system, light, dark }

/// Review-N161: the own inverter limit against the panels ([Settings.inverterCheck]).
enum InverterCheck { muchMore, muchLess }

/// Kernflow B4 (§4): "Wanneer wil je het horen?" One message a day, at
/// one of three moments. [both] is only for people who had the morning
/// and the evening message on before (§7.2); nobody new can pick it.
enum NotifyWhen { morning, evening, moment, both }

/// Kernflow B10 (§5): when the car stands home in the daytime: every day,
/// only in the weekend (Saturday and Sunday), or it varies.
enum EvHome { daily, weekend, varies }

/// Kernflow B4 with the [SIM] of 14 November 2026: the evening before
/// only helps when the timer reaches the next day's sun from 21:00
/// (15–19.5 hours ahead); from this reach on it is a default.
const kEveningDefaultMinTimerHours = 20;

/// An appliance the user added: a name, how much power, how long, whether
/// the heavy part is at the start, its timer, and whether it may run while
/// nobody is home (no by default, fire safety).
class CustomAppliance {
  static const idPrefix = 'eigen_';
  static final _ownId = RegExp(r'^eigen_[0-9]{1,6}$');
  static const minWatt = 50, maxWatt = 3500;
  static const minMinutes = 15, maxMinutes = 480;

  /// The longest name, in characters as the eye counts them (an emoji is
  /// one): the field allows no more (custom_appliance_screen.dart), and
  /// a name from a file or a housemate is cut to it (group J, 94).
  static const maxNameLength = 20;

  /// [name] as it may stand in a sentence, a message title, the widget
  /// and the CSV: without control characters (a line break, a tab) and
  /// without characters that change the writing direction (U+202A–202E,
  /// U+2066–2069, marks), which could turn the rest of a message around;
  /// spaces folded; at most [maxNameLength] characters, never half an
  /// emoji. Group J (94). a25fix7 (robust-3): [max] for other names with
  /// their own length (a house name, data/profiles.dart).
  static String cleanName(String name, {int max = maxNameLength}) {
    final plain = name
        .replaceAll(
            RegExp('[\u0000-\u001F\u007F-\u009F\u061C\u200E\u200F'
                '\u202A-\u202E\u2066-\u2069]'),
            ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final chars = plain.characters;
    return chars.length <= max ? plain : chars.take(max).toString().trim();
  }

  final String id;
  final String name;
  final int watt;
  final int minutes;
  final bool heavyAtStart;

  /// How long the heavy part at the start lasts, in minutes (15 up to
  /// [minutes], in quarters); only with [heavyAtStart] and
  /// [customHeavyMinutesEnabled], otherwise 15.
  final int heavyMinutes;
  final TimerKind timerKind;
  final int maxAheadHours;
  final bool mayRunAway;

  /// The steps its timer goes in, in minutes (see
  /// [Settings.timerStepChoices]).
  final int timerStepMinutes;

  const CustomAppliance({
    required this.id,
    required this.name,
    this.watt = 1000,
    this.minutes = 60,
    this.heavyAtStart = false,
    this.heavyMinutes = 15,
    this.timerKind = TimerKind.none,
    this.maxAheadHours = 12,
    this.mayRunAway = false,
    this.timerStepMinutes = Settings.defaultTimerStepMinutes,
  });

  CustomAppliance copyWith({
    String? name,
    int? watt,
    int? minutes,
    bool? heavyAtStart,
    int? heavyMinutes,
    TimerKind? timerKind,
    int? maxAheadHours,
    bool? mayRunAway,
    int? timerStepMinutes,
  }) =>
      CustomAppliance(
        id: id,
        name: name ?? this.name,
        watt: watt ?? this.watt,
        minutes: minutes ?? this.minutes,
        heavyAtStart: heavyAtStart ?? this.heavyAtStart,
        heavyMinutes: heavyMinutes ?? this.heavyMinutes,
        timerKind: timerKind ?? this.timerKind,
        maxAheadHours: maxAheadHours ?? this.maxAheadHours,
        mayRunAway: mayRunAway ?? this.mayRunAway,
        timerStepMinutes: timerStepMinutes ?? this.timerStepMinutes,
      );

  /// As the planner sees it. A load without a heating phase is heavy for
  /// its whole run, so the next appliance waits for all of it.
  Appliance toAppliance() => Appliance(
        id: id,
        peakKw: watt / 1000,
        programDuration: Duration(minutes: minutes),
        peakDuration: Duration(minutes: heavyAtStart ? heavyPart : minutes),
        timerKind: timerKind,
        maxTimerAhead: Duration(hours: maxAheadHours),
        needsSomeoneHome: !mayRunAway,
        timerStep: Duration(minutes: timerStepMinutes),
      );

  /// The heavy part at the start in minutes, never longer than the run.
  int get heavyPart {
    final h = customHeavyMinutesEnabled ? heavyMinutes : 15;
    return h < minutes ? h : minutes;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'watt': watt,
        'minutes': minutes,
        'heavyAtStart': heavyAtStart,
        // Only when not the default (older settings stay byte for byte).
        if (heavyMinutes != 15) 'heavyMinutes': heavyMinutes,
        'timerKind': timerKind.name,
        'maxAheadHours': maxAheadHours,
        'mayRunAway': mayRunAway,
        'timerStepMinutes': timerStepMinutes,
      };

  /// Null for anything that is not a sensible appliance.
  static CustomAppliance? fromJson(Object? j) {
    if (j is! Map) return null;
    final id = j['id'], name = j['name'];
    final watt = _finiteInt(j['watt']);
    final minutes = _finiteInt(j['minutes']);
    // Review-042: only the form newCustomApplianceId gives ('eigen_12'):
    // the id goes into iOS message categories joined by '|' and ':'.
    if (id is! String || !_ownId.hasMatch(id) || name is! String) {
      return null;
    }
    final clean = cleanName(name);
    if (clean.isEmpty || watt == null || minutes == null) return null;
    return CustomAppliance(
      id: id,
      name: clean,
      watt: watt.clamp(minWatt, maxWatt),
      minutes: minutes.clamp(minMinutes, maxMinutes),
      heavyAtStart: j['heavyAtStart'] == true,
      heavyMinutes: switch (_finiteInt(j['heavyMinutes'])) {
        final int h => (h ~/ 15 * 15).clamp(minMinutes, maxMinutes),
        _ => 15,
      },
      timerKind: TimerKind.values
              .where((k) => k.name == j['timerKind'])
              .firstOrNull ??
          TimerKind.none,
      maxAheadHours:
          (_finiteInt(j['maxAheadHours']) ?? 12).clamp(1, 24),
      mayRunAway: j['mayRunAway'] == true,
      timerStepMinutes: Settings._storedStep(j['timerStepMinutes']) ??
          Settings.defaultTimerStepMinutes,
    );
  }
}

/// A whole number from stored JSON, or null when it is not a finite
/// number (a string, null, Infinity or NaN would otherwise throw).
int? _finiteInt(Object? v) => v is num && v.isFinite ? v.toInt() : null;

/// One roof part in the extended roof setup: its own direction, tilt and
/// number of panels (e.g. a flat garage roof next to a pitched roof), or
/// plug-in (balcony) panels next to the roof ([plugIn]).
class RoofPart {
  final double azimuthDeg;
  final double tiltDeg;
  final int panels;

  /// Plug-in panels with their own micro-inverter: together capped at the
  /// set's inverter power ([Settings.plugInCapWatts], never above the
  /// country's plug-in limit); the roof is not.
  final bool plugIn;
  const RoofPart({
    required this.azimuthDeg,
    required this.tiltDeg,
    required this.panels,
    this.plugIn = false,
  });

  /// Upright, as on a balcony railing.
  static const uprightTiltDeg = 90.0;

  /// A new set of plug-in panels: two, upright, facing the sun's side
  /// ([azimuthDeg]).
  static RoofPart newPlugIn(double azimuthDeg) => RoofPart(
      azimuthDeg: azimuthDeg,
      tiltDeg: uprightTiltDeg,
      panels: 2,
      plugIn: true);

  RoofPart copyWith(
          {double? azimuthDeg, double? tiltDeg, int? panels, bool? plugIn}) =>
      RoofPart(
        azimuthDeg: azimuthDeg ?? this.azimuthDeg,
        tiltDeg: tiltDeg ?? this.tiltDeg,
        panels: panels ?? this.panels,
        plugIn: plugIn ?? this.plugIn,
      );

  Map<String, dynamic> toJson() => {
        'azimuthDeg': azimuthDeg,
        'tiltDeg': tiltDeg,
        'panels': panels,
        if (plugIn) 'plugIn': true,
      };

  /// Null for anything that is not a sensible roof part.
  static RoofPart? fromJson(Object? j) {
    if (j is! Map) return null;
    final ra = j['azimuthDeg'], rt = j['tiltDeg'], rn = j['panels'];
    if (ra is! num || rt is! num || rn is! num) return null;
    if (!ra.isFinite || !rt.isFinite || !rn.isFinite) return null;
    final a = ra.toDouble(), t = rt.toDouble(), n = rn.toInt();
    if (n < 1) return null;
    return RoofPart(
      azimuthDeg: (a % 360 + 360) % 360,
      tiltDeg: t.clamp(0.0, 90.0),
      panels: n.clamp(1, Settings.maxPanels),
      plugIn: j['plugIn'] == true,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RoofPart &&
      other.azimuthDeg == azimuthDeg &&
      other.tiltDeg == tiltDeg &&
      other.panels == panels &&
      other.plugIn == plugIn;

  @override
  int get hashCode => Object.hash(azimuthDeg, tiltDeg, panels, plugIn);

  /// Also the roof's fingerprint ([Settings.baselineFingerprint]): a roof
  /// part without plug-in panels reads as before.
  @override
  String toString() =>
      '${azimuthDeg.round()}/${tiltDeg.round()}/$panels${plugIn ? '/P' : ''}';
}

/// Everything the app knows. Stays on the device (shared_preferences);
/// auto-backup is disabled in the Android manifest, per the product plan.
class Settings {
  AppLanguage language;
  Country country;
  AppTheme appTheme;

  String placeName;

  /// The region of the chosen place, where a country's rules differ
  /// (Belgium's regions, Northern Ireland); null elsewhere.
  Region? get region {
    // DORP: a village is in no country list: its region is stored.
    if (placeRegion != null) return placeRegion;
    for (final p in country.places) {
      if (p.name == placeName) return p.region;
    }
    return null;
  }
  double lat;
  double lon;

  /// For a place from the world list: its country code and time zone.
  String? placeCc;
  String? placeTz;

  /// For a world town in a country with regions (US, CA, AU): its state or
  /// province ("US-CA", data/world_regions.dart), stored when the place is
  /// picked. Settings from before have none: then it is looked up by name.
  String? placeAdm;

  /// DORP (14 November 2026): the region of the chosen place as picked
  /// (a village of Belgium or Northern Ireland is in no country list, so
  /// [region] cannot look it up by name), and a village's province or
  /// state (GeoNames admin1, e.g. "Zealand": the Danish price zone).
  /// Null for settings from before and for places without one.
  Region? placeRegion;
  String? placeArea;

  /// The roof's time zone: the place's own, or the country's.
  String get tzName => placeTz ?? country.tzName;

  /// Sets the place, with its country code and time zone if it has them.
  /// A place with another old net-metering scheme (or none) clears the
  /// answer to that question: it was about the other one.
  void setPlace(Place p) {
    final scheme = legacyScheme;
    // Logic cycle 2, round 2 (decision E2, 16 November 2026): the grid
    // company is where the meter is. Another place is another meter, and
    // the list of companies knows no places (only their price zones), so
    // the company cannot be derived for the new place: it is asked again
    // (Settings, ui/settings/place_group.dart). Until then "Weet ik niet"
    // (17–21 duur) holds, never the old company's tariff and zone.
    if (dkGridId != null &&
        (p.name != placeName ||
            roundToCell(p.lat) != lat ||
            roundToCell(p.lon) != lon)) {
      dkGridId = null;
      dkGridName = null;
      dkGridZone = null;
      dkGridTariff = null;
    }
    placeName = p.name;
    // Only the 0.1° cell is kept (the villages come at 0.01°).
    lat = roundToCell(p.lat);
    lon = roundToCell(p.lon);
    placeCc = p.cc;
    placeTz = p.tz;
    placeAdm = worldRegionOf(p.cc, p.name, p.area);
    placeRegion = p.region;
    placeArea = p.area;
    if (legacyScheme != scheme) legacyNetting = false;
    // Logica-ronde 4: hourly prices follow the place, as in the setup
    // (onboarding: "Elk uur een andere prijs" and prices offered here).
    // Moved to where the app has none: off, so Today says so
    // (contractUurGeen) instead of "not in yet" for ever, and a home
    // without panels is free again. Moved back: on again.
    if (dynamicContract && !hasHourlyPriceSource(this)) {
      dynamicContract = false;
    } else if (!dynamicContract &&
        contract?.kind == ContractKind.dynamic &&
        offGrid == null &&
        offersDynamicPrices(this)) {
      dynamicContract = true;
    }
  }

  int panels;
  int wpPerPanel;

  /// Core batch (P009-0): the − and + of the Wp per panel in Settings.
  /// Off-grid sets (a van, a shed) have small panels of 50–200 Wp; a
  /// house roof at 100 (fixer 10, r35: was 250, but an older roof can
  /// carry smaller panels).
  int get minWpPerPanel => offGrid != null ? 50 : 100;
  static const maxWpPerPanel = 700; // large modern panels reach 600-700 Wp

  /// Verbeteringen I: what the start fills in until the user says
  /// otherwise: the power per panel and the tilt of a roof (one place, so
  /// the setup, "Waar rekent de app mee?" and a stored file without them
  /// agree).
  static const defaultWpPerPanel = 430;
  static const defaultPanels = 10;
  static const defaultTiltDeg = 35.0;

  /// The extended roof setup: up to [maxRoofParts] parts, each with its own
  /// direction, tilt and panels. Null (the default) = the simple setup with
  /// [panels], [azimuthDeg], [twoSided] and [tiltDeg].
  List<RoofPart>? roofParts;
  static const maxRoofParts = 4;
  // 150 (owner, 30 Nov 2026; was 30): large roofs, farms and small
  // businesses. The slider keeps its +/- buttons for single steps.
  static const maxPanels = 150;

  /// Compass direction from north (90=O, 180=Z, 270=W).
  double azimuthDeg;

  /// True when the panels lie on two roof sides (e.g. east and west).
  bool twoSided;

  /// The second side's direction, when it is not simply opposite the first
  /// (null = opposite, as on a gable roof). See [side2AzimuthDeg].
  double? azimuth2Deg;

  /// How many of the [panels] lie on the second side (null = half). See
  /// [side2Panels].
  int? panelsSide2;
  double tiltDeg;

  /// Only plug-in / balcony solar, no roof: the micro-inverter caps the
  /// whole output at [plugInCapWatts]. Plug-in panels next to a roof are a
  /// [RoofPart.plugIn] part instead.
  bool plugInSolar;

  /// What the plug-in set's micro-inverter may deliver, in watts, as the
  /// user chose it ([plugInWattChoices]); null = the country's limit. One
  /// value for all plug-in panels: one set per household.
  int? plugInWatts;

  /// The most a plug-in set may deliver in this place: the rule of the
  /// town's state or country (app/regels/plug_in.json), else the usual
  /// 800 W ([plugInMaxWattsFor]).
  int get plugInMaxWatts =>
      plugInMaxWattsFor(country, cc: placeCc, adm: placeAdm, region: region);

  /// Whether the app knows the limit here from a source: else the text
  /// says that it differs per country.
  bool get plugInLimitKnown =>
      plugInRuleFor(country, cc: placeCc, adm: placeAdm, region: region) != null;

  /// Masterplan batch 4: the set must stay below [plugInMaxWatts] here
  /// (Austria: "weniger als 800 W").
  bool get plugInLimitBelow =>
      plugInLimitBelowFor(country, cc: placeCc, adm: placeAdm, region: region);

  /// Fixer 58 (review 146): the limit is where registration starts, not a
  /// ban (Flanders) ([PlugInRule.register]).
  bool get plugInRegister =>
      plugInRuleFor(country, cc: placeCc, adm: placeAdm, region: region)
          ?.register ??
      false;

  /// Review 16 (plug-dk): false where a plug-in set may not go into a
  /// socket with a plug (only fixed, by an installer).
  bool get plugInByPlug =>
      plugInByPlugAllowed(country, cc: placeCc, adm: placeAdm, region: region);

  /// The cap on all plug-in panels together: the set's inverter, never
  /// above the place's limit ([plugInMaxWatts]).
  int get plugInCapWatts {
    final max = plugInMaxWatts;
    final w = plugInWatts;
    return w == null || w > max ? max : w;
  }

  /// Usual inverter powers of plug-in sets, in watts.
  /// 350 and 700 W: common micro-inverter sizes too (e.g. 1 or 2 panels
  /// on a 350/700 W model).
  static const plugInWattSteps = [300, 350, 400, 600, 700, 800];

  /// The choices for [plugInWatts] up to the limit [maxWatts]: the usual
  /// steps below it, and the limit itself.
  static List<int> plugInWattChoices(int maxWatts) =>
      [for (final w in plugInWattSteps) if (w < maxWatts) w, maxWatts];

  /// True when plug-in panels are in use: only plug-in panels, or plug-in
  /// panels next to the roof.
  bool get usesPlugIn => plugInSolar || hasPlugInParts;

  /// Still on an older, closed net-metering scheme ([legacyScheme]): then
  /// the app shows no savings amount.
  bool legacyNetting;

  /// P002-1 (open findings, 30 Nov 2026): the panel count the start
  /// filled in after "Weet ik niet" (null: the user gave a count). Any
  /// later change of the count ends the guess ([panelsGuessed]).
  int? guessedPanels;

  /// The panel count is still the start's guess ("Weet ik niet").
  bool get panelsGuessed =>
      hasPanels && guessedPanels != null && guessedPanels == totalPanels;

  /// The local name of that scheme here, or null when there is none to ask
  /// about ([legacySchemeFor]).
  String? get legacyScheme =>
      legacySchemeFor(country, placeCc, region,
          adm: placeAdm, town: ruleTown);

  /// Whether that question applies to this roof at all.
  bool get asksLegacyNetting => legacyScheme != null;

  /// Why a good day has nothing to plan: no appliances chosen, or only
  /// ones that wait until someone is home. The same words on Today and on
  /// the widget.
  /// c5pkg6 (p3-A): the dryer's words only when the dryer is the one
  /// that waits by choice; with a washing machine or dishwasher set to
  /// "Alleen als er iemand thuis is" too, the words for several.
  /// a25fix6 (home-3): as the planner waits ([Appliance.needsSomeoneHome],
  /// or no timer while nobody is home, core/day_plan.dart): a washing
  /// machine without a timer, or an own appliance that may not run away,
  /// waits too, so then the words for several.
  String get emptyPlanText {
    if (applianceIds.isEmpty && customAppliances.isEmpty) {
      return S.geenApparaten;
    }
    if (!applianceIds.contains(Appliance.dryer.id)) return S.alleenAlsThuis;
    final away = awaySomeDay;
    final othersWait = toAppliances().any((a) =>
        a.id != Appliance.dryer.id &&
        (a.needsSomeoneHome || (away && a.timerKind == TimerKind.none)));
    return othersWait ? S.alleenAlsThuis : S.drogerNaThuiskomst;
  }

  /// What a kWh used at home is worth more than one exported, for this
  /// roof; null where the app shows no amount ([savingsGapFor]).
  SavingsGap? get savingsGap => savings.gap;

  /// The user's own price per kWh and export pay, once entered (Settings
  /// "Je stroomprijs", or the setup's savings card); null until then.
  OwnTariff? ownTariff;

  /// E8 (prijs1, [priceChangeEnabled]): a new price per kWh from a date
  /// on ("Nieuwe prijs vanaf …"), or null. Only counts with an own tariff
  /// in the same currency ([ownTariffOn]). JSON `priceChange`.
  PriceChange? priceChange;

  /// Review 3-5: changes that came before the one in [priceChange], each
  /// [PriceChange.done] with the old amounts for the days before its
  /// date, oldest first. A second planned price moves the done one here
  /// ([planPriceChange]), so the money of earlier years keeps its price.
  /// At most [kMaxPriceHistory]. JSON `priceHistory`, only when not empty.
  List<PriceChange> priceHistory = [];

  static const kMaxPriceHistory = 8;

  /// Review 3-5: sets the planned change [c] (null: take it away). A done
  /// change in [priceChange] is kept in [priceHistory], never lost; taking
  /// a planned one away brings the last done one back.
  void planPriceChange(PriceChange? c) {
    final old = priceChange;
    if (c == null) {
      if (old != null && !old.done && priceHistory.isNotEmpty) {
        priceChange = priceHistory.last;
        priceHistory = priceHistory.sublist(0, priceHistory.length - 1);
      } else {
        priceChange = null;
      }
      return;
    }
    if (old != null && old.done && !c.done) {
      final h = [...priceHistory, old];
      priceHistory = h.length > kMaxPriceHistory
          ? h.sublist(h.length - kMaxPriceHistory)
          : h;
    }
    priceChange = c;
  }

  /// The first day a new price can start on: the day after the last change
  /// that came (the changes stay in order), else 1 January of last year.
  DateTime firstPriceChangeDay(DateTime today) {
    final c = priceChange;
    final last = c != null && c.done ? c : priceHistory.lastOrNull;
    return last == null
        ? DateTime(today.year - 1, 1, 1)
        : DateTime(last.from.year, last.from.month, last.from.day + 1);
  }

  /// The day a new price most likely starts, seen from [today]: the day
  /// after the contract's end ([contractEnd]); in January and February the
  /// 1 January just past; else the coming 1 January. Never before
  /// [firstPriceChangeDay].
  DateTime likelyPriceChangeDay(DateTime today) {
    final first = firstPriceChangeDay(today);
    final next = DateTime(today.year + 1, 1, 1);
    if (contractEnd case final end?) {
      final day = DateTime(end.year, end.month, end.day + 1);
      if (!day.isBefore(first) && !day.isAfter(next)) return day;
    }
    final newYear = DateTime(today.year, 1, 1);
    return today.month <= 2 && !newYear.isBefore(first) ? newYear : next;
  }

  /// Takes the new price [c]: planned when its day is still to come, in
  /// force at once when that day has come (the old price stays for the
  /// days before it).
  void takePriceChange(PriceChange c, DateTime today) {
    planPriceChange(c);
    applyPriceChange(today);
  }

  // Cluster epsilon (29 Nov 2026): A-25, typed by the user, for later.

  /// E19 ([contractEndCardEnabled]): the day the energy contract ends
  /// ("Contract loopt tot"), a local date, or null. About six weeks
  /// before it, Today shows one calm card to look the contract over
  /// (ui/today/contract_end_card.dart). JSON `contractEnd`.
  DateTime? contractEnd;

  /// N16 ([machineNotesEnabled]): one note line per appliance id
  /// (built-in or own), shown in "Bij de machine" (ui/machine_screen.dart)
  /// and under Settings → Apparaten. JSON `machineNotes`, stored only
  /// when not empty.
  Map<String, String> machineNotes = {};

  /// E20 ([systemCardEnabled]): "Jouw systeem" (installer, install date,
  /// warranty end), or null. JSON `yourSystem`.
  YourSystem? yourSystem;

  /// [machineNotes] without those of own appliances no longer here.
  Map<String, String> get _machineNotesKept {
    final own = {for (final c in customAppliances) c.id};
    return {
      for (final e in machineNotes.entries)
        if (!e.key.startsWith(CustomAppliance.idPrefix) || own.contains(e.key))
          e.key: e.value,
    };
  }
  // end cluster epsilon

  /// E8: [priceChange] where it counts: with an own tariff in its
  /// currency (a move to another currency leaves it aside).
  PriceChange? get priceChangeHere {
    final c = priceChange, own = ownTariff;
    return c != null && own != null && own.currency == c.currency ? c : null;
  }

  /// E8: the own tariff as it holds on [day] (a local date): before a
  /// planned change the amounts of now, from its date on the new ones;
  /// after the change came, the old amounts for the days before it.
  OwnTariff? ownTariffOn(DateTime day) {
    final own = ownTariff, c = priceChangeHere;
    if (own == null || c == null) return own;
    if (!c.done && !c.before(day)) return c.applyTo(own);
    // Review 3-5: back through every change that came, newest first.
    var t = own;
    for (final d in [if (c.done) c, ...priceHistory.reversed]) {
      if (!d.done || d.currency != own.currency || !d.before(day)) break;
      t = d.applyTo(t);
    }
    return t;
  }

  /// E8: once [today] reaches a planned change, the own tariff takes the
  /// new amounts and the change keeps the old ones for the days before
  /// it ([PriceChange.done]). Called on every read of the settings; the
  /// money never depends on it ([ownTariffOn] reads both forms).
  void applyPriceChange(DateTime today) {
    final own = ownTariff, c = priceChangeHere;
    if (own == null || c == null || c.done || c.before(today)) return;
    ownTariff = c.applyTo(own);
    priceChange = PriceChange(
        from: c.from,
        price: c.price == null ? null : own.price,
        export: c.export == null ? null : own.export,
        currency: c.currency,
        done: true);
  }

  /// Kernflow B9 (§3.6): the answer to "In {plaats} saldeer je meestal"
  /// where every household nets (`everyone_nets`): true "Klopt", false
  /// "Bij mij is het anders", null not asked yet. JSON `nettingSaid`,
  /// stored only once answered.
  bool? nettingSaid;

  /// Kernflow B8 (§5): the answers to the country questions
  /// (app/regels/questions.json), by question id: "yes", "no" or
  /// "unknown" ("Weet ik niet") and the day ('yyyy-mm-dd'). An answer
  /// holds [kQuestionAnswerMonths] months, then the question may come
  /// again. JSON `countryAnswers`, stored only once one is answered.
  Map<String, ({String answer, String day})> countryAnswers = {};

  /// KOPPEL-1 (internal notes §3.1): the linked meter
  /// and inverter (devices/device_config.dart), JSON `devices`, stored only
  /// when one is linked. A house key, never shared; never a token.
  DevicesConfig devices = DevicesConfig.empty;

  /// WITGOED (21 Dec 2026): the Home Connect appliances and which one is
  /// which (core/home_connect_logic.dart), JSON `homeConnect`, stored only
  /// once linked. A house key, not shared (a housemate logs in with their
  /// own account); never a token (device_secrets_v1).
  HomeConnectConfig homeConnect = HomeConnectConfig.empty;

  /// SCEN #7: after a move to another country the answers about the old
  /// country's contract no longer hold: the country questions, "saldeer
  /// je" and a tariff preset that does not exist here. Today's question
  /// card asks again.
  void forgetCountryAnswers() {
    countryAnswers = {};
    nettingSaid = null;
    contract = contractKeptAt(contract, tariffPlace);
  }

  /// Another country: what was entered about the contract and the system
  /// there. A price planned for a day to come would else replace the new
  /// country's price on that day, and "Contract loopt tot" would remind of
  /// a contract that is over. The past years keep their worth
  /// ([frozenWorth]).
  void forgetCountryContract() {
    priceChange = null;
    priceHistory = [];
    contractEnd = null;
    exportHourly = false;
    allInFormula = null;
    gridCheapBlocks = const [];
    gridFeeId = null;
    deNewSystem = null;
    deFrom2027 = false;
  }

  /// Kernflow B8: [id] was answered less than [kQuestionAnswerMonths]
  /// months before [today] ('yyyy-mm-dd').
  bool countryAnswered(String id, String today) {
    final a = countryAnswers[id];
    if (a == null) return false;
    final d = DateTime.tryParse(a.day);
    final t = DateTime.tryParse(today);
    if (d == null || t == null) return false;
    final until = DateTime(d.year, d.month + kQuestionAnswerMonths, d.day);
    return t.isBefore(until);
  }

  /// Cluster kappa (29 November 2026): the town for the rule book's rules
  /// of some towns only ([PlaceRule.holdsIn]): the place name of a world
  /// town ("Las Vegas (Nevada)", "Henderson, NV"); null for the ten
  /// countries, whose rules hold per country or region. Every lookup of
  /// a world town's scheme, amount, old scheme or capacity rule passes it,
  /// so they all agree.
  String? get ruleTown => country == Country.world ? placeName : null;

  /// The state for the rule book: a world town's ([placeAdm]), or the
  /// Austrian state where that has rules of its own ([austrianState]).
  String? get ruleAdm => switch (country) {
        Country.world => placeAdm,
        Country.at => austrianState(placeName, placeArea, lon),
        _ => null,
      };

  /// The codes of the place for the rule book: the state or region, then
  /// the country ("US-CA", "US"; "BE-WAL", "BE"; "AT-2", "AT"; "ES").
  List<String> get rulePlaces => country == Country.world
      ? [?placeAdm, ?placeCc]
      : [?ruleAdm, ?ruleWhere(country, region), ?ruleWhere(country)];

  /// A capacity rule asks not to stack runs here ([peakChargeRuleFor]):
  /// the ten countries by region, a world town by its state or country
  /// (research of 29 November 2026).
  CapacityRule? get peakChargeRule => peakChargeRuleFor(country,
      region: region,
      cc: country == Country.world ? placeCc : null,
      adm: ruleAdm,
      town: ruleTown);

  bool get hasPeakCharge => peakChargeRule != null;

  /// Two machines at once may cost money or trip the supply.
  bool get oneMachineAtATime => hasPeakCharge || powerLimitKw != null;

  /// Kernflow B9 (§3.6): the place is in a region where every household
  /// with panels nets ([worldRegionNets]): the first sentence is the
  /// honest one, with [Klopt] / [Bij mij is het anders].
  bool get everyoneNetsHere =>
      hasPanels &&
      offGrid == null &&
      worldRegionNets(placeAdm, cc: placeCc, town: ruleTown);

  /// Kernflow B9 (§3.6): after "Klopt" the time of day changes little on
  /// the bill: no plan, no daily message.
  ///
  /// F15 (persona audit, 6 December 2026): not with a time-of-use
  /// contract chosen ([timeOfUseChosen]): its cheap hours still count per
  /// hour (Maharashtra: MSEDCL's daytime discount with net metering), so
  /// "Klopt" leaves that plan on.
  bool get nettingQuiet =>
      nettingSaid == true && everyoneNetsHere && !timeOfUseChosen;

  /// A contract with cheaper fixed hours is chosen.
  bool get timeOfUseChosen => contract?.kind == ContractKind.timeOfUse;

  /// F15: the netting question ("Klopt" / "Bij mij is het anders") is
  /// still open: everyone nets here, not answered, and no time-of-use
  /// contract chosen (then the hours matter whatever the answer).
  bool get nettingAsked =>
      everyoneNetsHere && nettingSaid == null && !timeOfUseChosen;

  /// Kernflow B9 (§1, "Geen beter moment"): the own tariff pays as much or
  /// more for an exported kWh than one from the grid costs: using it at
  /// home saves no money and the time does not matter.
  ///
  /// a25fix6 (e2e-1): the same answer as the money ([savingsAt] through
  /// [_tariffChoice]: the own tariff with the cheap band's price and
  /// feed-in costs only where they are asked), so Today, the widget, the
  /// messages and Je besparing read one gap.
  ///
  /// 9 December 2026 (owner's question about the car): also where the rule
  /// book says a kWh exported pays more than one bought
  /// ([NoMoney.exportMore]: Malta, Hong Kong, Qatar …; decision 9 in
  /// internal notes). Before, Today still planned the machines and the
  /// car on the sun there, while each kWh used at home lost money. A chosen
  /// price that changes in the day (a day/night contract, fixed cheap
  /// hours, hourly prices) keeps the plan: its hours still matter, and
  /// going quiet there lost the cheap hours (audit of 9 December 2026). An
  /// own tariff that says otherwise wins, as [_tariffChoice] reads it
  /// first.
  ///
  /// Audit of 9 December 2026, error 4 (10 December 2026): an own tariff
  /// that pays as much or more ([NoMoney.noGain]) follows the same rule. A
  /// price that changes in the day keeps the plan, on the price alone
  /// ([planOnPriceOnly]); before, a dynamic contract, fixed cheap hours or
  /// day/night without band prices went quiet here and lost the cheap
  /// hours.
  bool get ownUseSavesNothing {
    if (!hasPanels || offGrid != null) return false;
    final none = _tariffChoice(null).none;
    if (none != NoMoney.exportMore && none != NoMoney.noGain) return false;
    return !_priceVariesInDay;
  }

  /// A chosen price that changes in the day: a day/night contract, fixed
  /// cheap hours ([tariffSchedule], §14a hours too) or hourly prices.
  bool get priceVariesInDay => _priceVariesInDay;

  bool get _priceVariesInDay =>
      timeOfUseChosen || dynamicContract || tariffSchedule != null;

  /// No daily sentence about the time: netting said ([nettingQuiet]) or
  /// a tariff where timing saves nothing ([ownUseSavesNothing]).
  bool get timingQuiet =>
      nettingQuiet || ownUseSavesNothing || legacyNettingOn;

  /// Audit of 9 December 2026, error 2 (internal notes
  /// §3): exporting pays more than a kWh from the grid costs
  /// ([NoMoney.exportMore]: Taiwan, an old 44 c in Queensland or South
  /// Australia, an old EEG payment in Germany …) and the price changes in
  /// the day (a day/night contract, fixed cheap hours, hourly prices). A
  /// plan on the sun was the dearest choice there: each kWh used at home
  /// loses the feed-in, and the midday is often the dear band. The plan
  /// then goes on the price alone, as for a home without panels (the
  /// machines, the boiler and the car in the cheapest hours); the sun,
  /// the yield and the weather stay on Today.
  ///
  /// Audit error 4 (10 December 2026): also an own tariff whose feed-in is
  /// at least the price ([NoMoney.noGain]). With a day/night contract that
  /// price is the cheap band's ([_ownForBands]), so the cheap hours cost
  /// no more than a kWh of own sun there: the plan on the price is never
  /// dearer than the sun plan, whatever the dear band costs.
  bool get planOnPriceOnly {
    if (!hasPanels || offGrid != null) return false;
    if (!_priceVariesInDay) return false;
    final none = _tariffChoice(null).none;
    return none == NoMoney.exportMore || none == NoMoney.noGain;
  }

  /// Audit of 9 December 2026, error 3: how the place pays the feed-in that
  /// is worth more than the price ([ExportBasis]: all generation, or only
  /// what is left over); null where the rule book does not know it, or
  /// exporting does not pay more here.
  ExportBasis? get exportBasis {
    if (!hasPanels || offGrid != null) return null;
    final choice = _tariffChoice(null);
    if (choice.none != NoMoney.exportMore) return null;
    // An own tariff that pays more says nothing about gross or net.
    if (choice.own) return null;
    return exportBasisFor(country, placeCc, region,
        adm: placeAdm, town: ruleTown, legacyNetting: legacyNetting);
  }

  /// 10 December 2026 (open punten A7): the plan goes on the price alone
  /// ([planOnPriceOnly]) and the feed-in is paid on what is left over
  /// ([ExportBasis.net]: the 44 c in Queensland and South Australia,
  /// Qatar). Each kWh used while the sun is on the panels then misses a
  /// feed-in worth more than the price, so the cheapest moments go outside
  /// the sun (core/price_advice.dart, [kSunFeedInWeight]); with Solar
  /// Sharer's free midday or the NEM's low midday prices the plan pointed
  /// at the sun, the dearest moment there. Gross and unknown: as before.
  bool get sunCostsFeedIn =>
      planOnPriceOnly && exportBasis == ExportBasis.net;

  /// Update 2 (u2settings, D54): still on this place's closed net-metering
  /// scheme ([legacyNetting] said yes, and [legacyScheme] names one): it
  /// nets, as an own tariff that nets with no end. Then the time of day
  /// changes little on the bill ([timingQuiet]: no plan, no daily
  /// message, as after "Klopt"), and those days do not count for the
  /// trial ([nettingFreeOn]). Before, only the money line knew it.
  ///
  /// Decision of 29 November 2026 (the owner left it to the coordinator):
  /// where the old scheme has no amount to hide ([legacyHidesAmount]
  /// false: Croatia, Cyprus, Georgia, Sri Lanka …), a yes pauses only the
  /// money advice ([chooseSavings] gives no amount and no invitation);
  /// the sun times stay, so this is false there.
  ///
  /// Audit of 9 December 2026, error 2: not for an old scheme that pays a
  /// fixed feed-in above the price ([legacyFeedInOn]: Israel, the 44 c in
  /// Queensland and South Australia, an old EEG payment): that one does
  /// not net. [NoMoney.exportMore] covers it ([ownUseSavesNothing] with one
  /// price, [planOnPriceOnly] with cheap hours); before, it kept the plan
  /// on the sun, the dearest moment there.
  bool get legacyNettingOn =>
      legacyNetting &&
      hasPanels &&
      offGrid == null &&
      legacyScheme != null &&
      legacyHidesAmount &&
      !legacyPaysFeedIn(country, placeCc, region,
          adm: placeAdm, town: ruleTown);

  /// Still on an old scheme that pays a fixed feed-in above the price
  /// ([legacyPaysFeedIn]); the counterpart of [legacyNettingOn].
  bool get legacyFeedInOn =>
      legacyNetting &&
      hasPanels &&
      offGrid == null &&
      legacyScheme != null &&
      legacyPaysFeedIn(country, placeCc, region,
          adm: placeAdm, town: ruleTown);

  /// Whether the place has an amount a yes to its old scheme hides
  /// ([savingsGapFor] without the old scheme).
  bool get legacyHidesAmount => legacyHidesAmountFor(country, placeCc,
      region: region,
      adm: placeAdm,
      town: ruleTown,
      plugIn: hasPanels && plugInSolar);

  /// Kernflow B9 (§7.3): [day] is a day this household nets without feed-in
  /// costs per kWh, so it does not count for the trial (Android): where
  /// everyone nets (until "Bij mij is het anders"), or the own tariff says
  /// it nets (until its last year; in the Netherlands until the end of
  /// netting) and no feed-in costs were entered.
  bool nettingFreeOn(DateTime day) {
    if (!hasPanels || offGrid != null) return false;
    // Update 2 (u2settings, D54): the old scheme nets, own tariff or not
    // (as [chooseSavings] reads it: no money at all).
    if (legacyNettingOn || legacyFeedInOn) return true;
    final own = ownTariff;
    if (own != null && (own.gapWhileNetting != null || own.exportCostFixed)) {
      return false;
    }
    if (everyoneNetsHere && nettingSaid != false) return true;
    if (own == null || !own.netMetering) return false;
    final ends = country.nettingEnds;
    if (country == Country.nl && ends != null) return day.isBefore(ends);
    return own.nettingEndsYear == null || day.year <= own.nettingEndsYear!;
  }

  /// "Ik heb een dynamisch contract": on grey days (and for runs that do
  /// not fit in the sun) the plan names the cheapest hours of the
  /// exchange price (core/price_advice.dart). Only offered where a price
  /// zone is known ([offersDynamicPrices]). Stays on the phone.
  bool dynamicContract;

  /// R3-C (review 6, §1.11, E-11; Germany and Denmark, where the app has
  /// hourly prices): "Ik word per uur betaald voor wat ik teruglever".
  /// What a kWh fed in is worth then follows the exchange price of the
  /// hour, so one fixed feed-in price would be a guess. Only asked with
  /// [dynamicContract]. JSON `exportHourly`, stored only when true.
  bool exportHourly;

  /// Whether "Ik word per uur betaald voor wat ik teruglever" is asked:
  /// an hourly contract, with panels, on the grid. EIGEN-PRIJS: with an
  /// own price (Tibber, evcc, an AMS reader) only where the place has a
  /// price zone in the user's own currency (or DKK, at the peg), whose file
  /// then gives the exchange price of the hour for what goes back
  /// (today_controller.dart); else the switch is not shown and counts as
  /// off.
  bool get exportHourlyAsked =>
      dynamicContract &&
      hasPanels &&
      offGrid == null &&
      (!ownPriceActive(this) || _exchangeInOwnMoney);

  bool get _exchangeInOwnMoney {
    final z = priceZoneFor(this)?.currency;
    return z != null && (z == currency || z == 'EUR' && currency == 'DKK');
  }

  /// [exportHourly] where it counts ([exportHourlyAsked]).
  bool get exportHourlyHere => exportHourly && exportHourlyAsked;

  /// R3-C (§1.11): what a kWh used at home was worth more than one fed in
  /// on [hourlyGapDay] ('yyyy-mm-dd'), in [currency]: the own all-in
  /// price of each hour of that day's sun window minus the exchange price
  /// of that hour, averaged ([hourlyGapOf]). Set by Today once the day's
  /// prices are in; never stored (it holds for one day), so another day,
  /// or a process without the prices, shows kWh and no amount.
  double? hourlyGap;
  String? hourlyGapDay;

  /// r4-m3 (review 4, #44): the user's own price formula for hourly
  /// prices (taxes and markup per kWh, VAT), from the bill. Without it
  /// the hourly plan shows no money. JSON `allIn`.
  AllInFormula? allInFormula;

  /// The formula where it counts: hourly prices, in the current currency:
  /// EUR (the exchange prices are in EUR), or DKK in Denmark with a picked
  /// grid company (review 5, §2.18, r5-e): the exchange price at the peg
  /// plus that company's tariff of the hour. Without the tariff a Danish
  /// price would be far too low, so then none.
  AllInFormula? get allInHere {
    // EIGEN-PRIJS: an own price (Tibber, evcc, an AMS reader;
    // data/own_price.dart) stands where the exchange price goes, so the
    // formula adds nothing: no tax, no markup, no VAT on top.
    if (ownPriceActive(this)) return ownPriceFormula(currency);
    final f = allInFormula;
    if (f == null || f.currency != currency) return null;
    // Our own price ESTIMATE ([kPriceEstimate]): never an amount of what
    // a kWh costs with everything on top (taxes, markup, VAT) on a price
    // that is not the exchange price; the plan shows kWh and the ranking.
    if (usesPriceEstimate(this)) return null;
    if (currency == 'EUR') return f;
    final g = currency == 'DKK' ? dkGridFor : null;
    if (g == null) return null;
    return f.forPlace(
        // a25fix6 (time-1): the town's fields, not a phone-local wall time
        // (the hour the phone's clock skips at summer time).
        exchangeRate: kDkkPerEur, gridAt: (u) => g.priceAt(placeFields(u)));
  }

  /// EIGEN-PRIJS (21 December 2026, test builds only, [tibberOn]): the
  /// Tibber home whose own prices the plan uses (data/tibber_prices.dart),
  /// after the user logged in with their own Tibber account. Not a
  /// secret; the tokens are in the secure store (device_secrets_v1), never
  /// here. Per phone: not shared with housemates (they have no token).
  /// JSON `tibberHome`.
  String? tibberHomeId;

  /// UURPRIJS THUIS (27 December 2026): the linked box at home whose
  /// electricity prices the plan uses (data/home_prices.dart), as its
  /// [DeviceProtocol.code] ('evcc', 'ams_reader'); null: off, as it is
  /// until the user turns it on. Per phone, as the linked devices. JSON
  /// `homePrice`.
  String? homePriceFrom;

  /// r4-m3 (review 4, #41, NL only): kWh exported last year, from the
  /// yearly bill; optional. JSON `exportedKwh`.
  int? exportedKwhLastYear;

  /// "Heb je zonnepanelen?" No: the plan goes on the price only
  /// (core/tariff.dart); the roof fields keep their values but are not
  /// used. JSON `noPanels`, stored only when false.
  bool hasPanels;

  /// "Hoe betaal je je stroom?" (core/tariff.dart); null = not answered
  /// ("Weet ik niet"). JSON `priceContract`.
  Contract? contract;

  /// SLOT-LOGICA-2 (group N, angle 136): the local day ('yyyy-mm-dd') the
  /// way of paying last changed on this phone (its kind, its hours or
  /// hourly prices on or off; [save] sets it, not a change of prices).
  /// "Past je contract bij je?" counts only the runs since
  /// (core/contract_check.dart): the runs before were made on other
  /// hours. Null: never changed since this was kept. JSON `contractSince`,
  /// only when set.
  String? contractSince;

  /// Where the roof is, for the tariff presets.
  TariffPlace get tariffPlace => TariffPlace(country,
      cc: placeCc,
      adm: placeAdm ?? ruleAdm,
      region: region,
      placeName: placeName,
      area: placeArea,
      lat: lat,
      lon: lon);

  /// What a moment costs here, or null where the hour makes no difference
  /// (one price), for a dynamic contract, and off-grid.
  TariffSchedule? get tariffSchedule => dynamicContract
      ? null
      : (scheduleFor(contract, tariffPlace,
                  currency: currency,
                  offGrid: offGrid != null,
                  dkGrid: dkGridFor) ??
              _gridHoursSchedule)
          // E3 (prijs1): today's own window, if any.
          ?.withSpecial(specialToday);

  /// Review 21 (21.6.1): the tariff rule the advice follows, for the
  /// rule book: the contract's, or Denmark's common grid hours (`dk_net`)
  /// with hourly prices and no grid company, as rankHours uses them.
  String? get ruleTariffId =>
      tariffSchedule?.preset?.rule?.id ??
      (tariffPlace.iso == 'DK' &&
              dynamicContract &&
              dkGridFor == null &&
              dkGridShown()
          ? dkGridSchedule.rule?.id
          : null);

  /// Persona audit F3 (6 December 2026; facts.json
  /// de-14a-time-variable-grid, § 14a EnWG Modul 3): in Germany the grid
  /// operator's cheap hours for a heat pump, wallbox or home battery,
  /// typed by the user from the operator's price sheet. No default hours:
  /// they differ per grid area and no central list exists. Used next to
  /// a fixed price or "Weet ik niet" ([gridHoursOffered]); a time-of-use
  /// contract has its own hours, an hourly contract its prices. JSON
  /// `gridCheapBlocks`, stored only when not empty.
  List<HourBlock> gridCheapBlocks;

  /// The grid company whose hours of § 14a EnWG Modul 3 count: the id of
  /// a rule with [TariffRule.gridFee], picked by the user in the same
  /// screen and used instead of [gridCheapBlocks]. Null: not picked. JSON
  /// `gridFeeId`, only when set.
  String? gridFeeId;

  /// The picked grid fee ([gridFeeId]) while its rule holds or is about to
  /// start ([gridFeesFor]), else null.
  TouPreset? get gridFee => gridFeeId == null || !gridHoursOffered
      ? null
      : gridFeesFor(tariffPlace).where((t) => t.id == gridFeeId).firstOrNull;

  /// Whether the picked [gridFee] has not begun yet: until then the typed
  /// [gridCheapBlocks] count.
  bool get gridFeeAhead => gridFee?.startsAfter(placeNow()) ?? false;

  /// Whether [gridCheapBlocks] can be typed and count here.
  bool get gridHoursOffered =>
      country == Country.de &&
      offGrid == null &&
      !dynamicContract &&
      contract?.kind != ContractKind.timeOfUse &&
      contract?.kind != ContractKind.dynamic &&
      factInForce('DE', FactKind.timeVariableGridFee);

  TariffSchedule? get _gridHoursSchedule {
    if (gridFee case final fee?) {
      if (gridFeeVaries(fee, placeNow())) {
        return TariffSchedule(preset: fee, currency: currency);
      }
      // The same fee all day in this quarter: one price. Not begun yet: the
      // typed hours still count.
      if (!gridFeeAhead) return null;
    }
    return gridCheapBlocks.isEmpty || !gridHoursOffered
        ? null
        : TariffSchedule(
            blocks: gridCheapBlocks, currency: currency, restMid: true);
  }

  /// E3 (prijs1, [specialWindowEnabled]): the own window the user typed
  /// for one day ("Speciale uren vandaag"), or null. JSON
  /// `specialWindow`; a window of an earlier day is dropped on reading.
  SpecialWindow? specialWindow;

  /// E3: [specialWindow] when it is for today (the town's clock) and the
  /// switch is on; else null. Only where the price can say something
  /// about the time ([specialOffered]).
  SpecialWindow? get specialToday {
    final w = specialWindow;
    if (w == null || !specialWindowEnabled || offGrid != null) return null;
    final now = placeNow();
    return w.day.year == now.year &&
            w.day.month == now.month &&
            w.day.day == now.day
        ? w
        : null;
  }

  /// E3: whether "Speciale uren vandaag" is offered: hourly prices, or
  /// fixed hours (also Denmark's grid tariff). With one price all day the
  /// plan does not look at the price at all, so a window would change
  /// nothing.
  bool get specialOffered =>
      specialWindowEnabled &&
      offGrid == null &&
      (dynamicContract ||
          scheduleFor(contract, tariffPlace,
                  currency: currency, dkGrid: dkGridFor) !=
              null);

  /// "Wanneer was je meestal?" (Settings, optional): the savings on the
  /// price are counted against these hours ("vergeleken met je
  /// gewoonte"). Null ("Wisselt", the default): 07:00–22:00. JSON `habit`.
  WashHabit? habit;

  /// Denmark: the grid company the user picked (GLN number and name, from
  /// prijs/v1/net/index.json). Null: "Weet ik niet" (17–21 duur). JSON
  /// `dkGrid`.
  String? dkGridId;
  String? dkGridName;

  /// The price zone of that company ("DK1" or "DK2"), when the list gives
  /// it one (prijs/v1/net/index.json, `zones`; grid areas from Energi Data
  /// Service). The grid company is where the meter is: its zone wins over
  /// the town's ([priceZoneFor]). JSON `dkGrid.zone`.
  String? dkGridZone;

  /// That company's tariff file, as last fetched (data/dk_grid_store.dart);
  /// not part of the settings JSON, read by [load].
  GridTariff? dkGridTariff;

  /// The grid tariff that counts here: only in Denmark, only the picked
  /// company's.
  GridTariff? get dkGridFor => tariffPlace.iso == 'DK' &&
          dkGridId != null &&
          dkGridTariff?.id == dkGridId
      ? dkGridTariff
      : null;

  /// What a run of [applianceId] from [startUtc] saves on the price, as
  /// Today and the buttons count it ([runSaving]): over its whole program
  /// (REFIT shape) and against the own [habit]. Null without prices.
  double? runSavingOf(String applianceId, DateTime startUtc) {
    final t = tariffSchedule;
    if (t == null) return null;
    final a = toAppliances().where((a) => a.id == applianceId).firstOrNull;
    final kwh = planContext().runKwh(applianceId);
    return runSaving(t, startUtc, kwh,
        applianceId: a == null ? null : applianceId,
        length: a?.programDuration,
        habit: habit);
  }

  /// "Melding als het goedkoop wordt" (off by default): one message when
  /// the cheap moment for a planned appliance begins and it has not been
  /// started (background/scheduler.dart).
  bool cheapNowNotification;

  /// FLAGS agent (backlog M1, behind [weekMessageEnabled]): "Zondag: beste
  /// wasdag van de week", one message on Sunday evening, only when the
  /// user chose it (off by default) and messages are on. JSON
  /// `weekMessage`, stored only when true.
  bool weekMessage;

  /// FLAGS agent (backlog M8, behind [priceAlertEnabled]): "Melding bij
  /// een lage prijs" with hourly prices, off by default. With
  /// [priceAlertBelow] (in [priceAlertCurrency] per kWh) and the own
  /// price formula: when the own price drops under it; else when the
  /// exchange price drops under 0 ([priceAlertLimit]). JSON `priceAlert`.
  bool priceAlert;
  double? priceAlertBelow;
  String? priceAlertCurrency;

  /// The own-price limit the price message uses, or null: the exchange
  /// price under 0. Only while the own formula holds here
  /// ([allInHere]) and the limit was set in the current currency.
  double? get priceAlertLimit =>
      priceAlertBelow != null &&
              priceAlertCurrency == currency &&
              allInHere != null
          ? priceAlertBelow
          : null;

  /// Review 6, §5.6 (R3-A): "Seintje op het startmoment" for an appliance
  /// without a timer: one quiet message when it is time to switch it on
  /// (background/scheduler/message_policy.dart, [startNudgeFor]). Null:
  /// not chosen yet (off; Settings asks once, see [wantsStartNudgeAsk]).
  bool? startNudge;

  /// Whether a chosen appliance has no timer ("Geen timer / weet ik
  /// niet"): only then the start-moment message has something to say.
  bool get hasNoTimerAppliance =>
      toAppliances().any((a) => a.timerKind == TimerKind.none);

  /// The currency of this roof's country ([currencyFor]).
  String? get currency => currencyFor(country, placeCc);

  /// The one savings answer for this roof ([chooseSavings]): the own
  /// tariff, else the country's range, else none.
  SavingsChoice get savings => savingsAt(null);

  /// [savings] as it holds at [now] (null: now): before the end of
  /// netting the feed-in costs, after it the whole gap. For the money of
  /// kWh saved in an earlier year (data/earn_back.dart).
  SavingsChoice savingsAt(DateTime? now) => offGrid != null
      ? const SavingsChoice.none(NoMoney.offGrid)
      // R6-C (review 6, §1.11): an hourly contract without hourly prices.
      : noMoneyOnHourly(country,
              hourlyContract: contract?.kind == ContractKind.dynamic,
              // u2price (D50): any country without hourly prices.
              hasHourlyPrices: hasHourlyPriceSource(this))
          ? const SavingsChoice.none(NoMoney.hourly)
      // R3-C (review 6, §1.11): paid per hour for what goes back: the gap
      // of that day's hours, or (another day, no prices, no own formula)
      // kWh only.
      : exportHourlyHere
          ? (!batteryNeedsSize &&
                  hourlyGap != null &&
                  currency != null &&
                  hourlyGapDay == isoDay(now ?? placeNow())
              ? (hourlyGap! > 0
                  ? SavingsChoice.gap(
                      SavingsGap(hourlyGap!, hourlyGap!, currency!),
                      own: true)
                  : const SavingsChoice.none(NoMoney.noGain))
              : SavingsChoice.none(batteryNeedsSize
                  ? NoMoney.battery
                  : NoMoney.hourly))
      // R6-B (review 6, §1.3): a home battery without its size: no amount.
      // c5pkg5: a plug-in battery without its size too.
      : batteryNeedsSize
          ? const SavingsChoice.none(NoMoney.battery)
      : _touSavings(_tariffChoice(now));

  /// a25fix6 (e2e-1): the own tariff as every money answer counts it on
  /// [now] (E8: [ownTariffOn]; null: today): feed-in costs only where they
  /// are asked (moved abroad), and with a day/night contract the cheap
  /// band's price ([_ownForBands]).
  OwnTariff? _ownAsCountedOn(DateTime? now) {
    final own = ownTariffOn(now ?? placeNow());
    return _ownForBands(
        asksExportCost(country) ? own : own?.withoutExportCost);
  }

  /// a25fix6: what the tariff says a kWh on the sun is worth on [now]
  /// ([chooseSavings]), the one answer behind [savingsAt] and
  /// [ownUseSavesNothing].
  /// a25fix6 (e2e-3): where everyone nets and the user said "Klopt"
  /// ([nettingSaid]) on that day, it nets: no amount, or the feed-in costs
  /// alone, own tariff or not (as the switch "Ik saldeer" shows).
  SavingsChoice _tariffChoice(DateTime? now) {
    if (nettingSaid == true &&
        hasPanels &&
        offGrid == null &&
        worldRegionNets(placeAdm,
            cc: placeCc, now: now ?? placeNow(), town: ruleTown)) {
      final own = _ownAsCountedOn(now);
      final cost = own?.currency == currency ? own?.gapWhileNetting : null;
      final cur = currency;
      return cost != null && cur != null
          ? SavingsChoice.gap(SavingsGap(cost, cost, cur, whileNetting: cost),
              own: true)
          : const SavingsChoice.none(NoMoney.netting);
    }
    return chooseSavings(country, placeCc,
        region: region,
        adm: placeAdm,
        town: ruleTown,
        legacyNetting: legacyNetting,
        plugIn: hasPanels && plugInSolar,
        own: _ownAsCountedOn(now),
        now: now);
  }

  /// What a kWh from the grid costs more than one fed in on [day]: the own
  /// tariff's, else the country's range. Null when it is not known, or
  /// while the household nets.
  SavingsGap? ownUseGapOn(DateTime day) {
    final g = _tariffChoice(day).gap;
    return g == null || g.fromYear != null || g.whileNetting != null
        ? null
        : g;
  }

  /// R11B (review 11, #1): the price of a kWh in the band a run would
  /// otherwise fall in. With a day/night contract that is the cheap band:
  /// without the app the dishwasher runs at night (timer, cheap hours).
  /// Null when this is no day/night contract or it has no price in
  /// [currency] for a cheap period of its current hours
  /// ([contractBands]); a dear price alone is no "otherwise" price.
  double? get otherwiseBandPrice {
    final c = contract;
    if (c == null || c.kind != ContractKind.timeOfUse || c.prices.isEmpty) {
      return null;
    }
    if ((c.currency ?? currency) != currency) return null;
    final bands = contractBands(c, tariffPlace);
    final cheap = [
      for (final e in c.prices.entries)
        if (e.key.cheap && bands.contains(e.key)) e.value,
    ];
    return cheap.isEmpty ? null : cheap.reduce((a, b) => a < b ? a : b);
  }

  /// [own] with the cheap band's price when this is a day/night contract
  /// with band prices ([otherwiseBandPrice]).
  OwnTariff? _ownForBands(OwnTariff? own) {
    final band = otherwiseBandPrice;
    if (own == null || band == null || own.currency != currency) return own;
    return own.withPrice(band);
  }

  /// A day/night contract without band prices: the one price would count
  /// the gap to the expensive hours, while a run without the app often
  /// falls in the cheap ones. No amount then, kWh only.
  SavingsChoice _touSavings(SavingsChoice c) {
    final k = contract;
    if (k == null ||
        k.kind != ContractKind.timeOfUse ||
        otherwiseBandPrice != null) {
      return c;
    }
    final g = c.gap;
    if (g == null) return c;
    // update 4 (a50 #22): while it nets, the feed-in costs alone (they do
    // not depend on the band); no "vanaf 2027 …" from the one price, which
    // counts the gap to the expensive hours and was gone on 1 January.
    final w = g.whileNetting;
    if (w != null) {
      return g.fromYear == null
          ? c
          : SavingsChoice.gap(SavingsGap(w, w, g.currency, whileNetting: w),
              own: true);
    }
    return const SavingsChoice.none(NoMoney.timeOfUse);
  }

  /// No grid connection: panels and a battery only (core/off_grid.dart).
  /// Null (the default) = on the grid. Off-grid, the app speaks of kWh and
  /// battery percent, never of money or net metering.
  OffGrid? offGrid;

  /// Shade on the roof (Settings → je dak, optional): the sun is blocked
  /// until about [shadeUntilMin] and from about [shadeFromMin], minutes
  /// after midnight on the roof's clock ([RoofShade]). Null = no shade then.
  /// JSON `shade`, stored only when set.
  int? shadeUntilMin;
  int? shadeFromMin;

  /// schaduw (MG, werklijst-later-2026-11 §6): the day each shade time
  /// was filled in, 'yyyy-mm-dd' on the roof's clock, or null (a time
  /// from before this was kept). Kept also with [seasonalShadeEnabled]
  /// off, so the day is there when it goes on ([ShadeSky]). JSON in
  /// `shade`: `untilOn`, `fromOn`.
  String? shadeUntilOn;
  String? shadeFromOn;

  /// Sets the shade times as the user chose them on [today] (the roof's
  /// clock): a time that changed gets [today] as its day, an empty one
  /// none, an unchanged one keeps its day.
  void setShade(int? untilMin, int? fromMin, DateTime today) {
    if (untilMin != shadeUntilMin) {
      shadeUntilOn = untilMin == null ? null : isoDay(today);
    }
    if (fromMin != shadeFromMin) {
      shadeFromOn = fromMin == null ? null : isoDay(today);
    }
    shadeUntilMin = untilMin;
    shadeFromMin = fromMin;
  }

  /// No shade at all (a new roof or place).
  void clearShade() => setShade(null, null, DateTime(2000));

  /// R11B (review 11, #11): days the user said the panels lay under snow
  /// ("Panelen onder sneeuw" in the plan's menu), as 'yyyy-mm-dd' on the
  /// roof's clock. That day the plan does not count on the sun (the plan
  /// on the price, or "weinig zon"), and the day does not teach the
  /// yield factor ([learnedYieldFactor]). No threshold of its own: only
  /// what the user says. Kept [snowKeepDays] days. JSON `snowDays`.
  Set<String> snowDays = {};

  /// Update 2 (u2settings, D89): per year, what a kWh of the own sun was
  /// worth and in which currency, frozen when the country changed
  /// (data/earn_back.dart, freezeSunWorth). The sun log keeps kWh only, so
  /// the years before a move were valued at the new country's gap and
  /// currency: Dutch netting kWh at the Belgian gap, euros as pounds.
  /// JSON `frozenWorth`: {"2026": [0.05, "EUR"]}.
  Map<int, ({double? perKwh, String? currency})> frozenWorth = {};

  /// How long a snow day is kept: the watchdog's window
  /// ([watchdogDays], data/yield_log.dart), which also leaves snow days
  /// out (cycle 3, group D, angle 31); the learning window (60) lies
  /// inside it.
  static const snowKeepDays = 120;

  /// Whether the user said the panels lay under snow on [day].
  bool snowOn(DateTime day) => snowDays.contains(isoDay(day));

  /// Marks [day] as a snow day ([on]) or not, and forgets old ones.
  void markSnow(DateTime day, {bool on = true}) {
    final key = isoDay(day);
    if (on) {
      snowDays.add(key);
    } else {
      snowDays.remove(key);
    }
    final cut = DateTime(day.year, day.month, day.day - snowKeepDays);
    snowDays.removeWhere((d) => DateTime.tryParse(d)?.isBefore(cut) ?? true);
  }

  /// The shade as the model takes it, or null without any.
  /// schaduw: with [seasonalShadeEnabled] the times follow the sun's
  /// place on the day they were filled in ([ShadeSky]).
  RoofShade? get roofShade => shadeUntilMin == null && shadeFromMin == null
      ? null
      : RoofShade(
          untilMin: shadeUntilMin,
          fromMin: shadeFromMin,
          sky: seasonalShadeEnabled
              ? ShadeSky.of(
                  lat: lat,
                  lon: lon,
                  untilMin: shadeUntilMin,
                  untilOn: shadeUntilOn,
                  fromMin: shadeFromMin,
                  fromOn: shadeFromOn)
              : null);

  /// Last year's yield in kWh, if the user knows it. Used for calibration.
  /// GROUP-N (angle 134): it counts only for the panels it was entered for
  /// ([yearlyKwhKwp]); setting it notes the panels of now.
  double? get yearlyKwh => _yearlyKwh;
  set yearlyKwh(double? v) {
    _yearlyKwh = v;
    _yearlyKwhKwp = v == null ? null : _kwpKey;
    _yearlyKwhAt = v == null ? null : [lat, lon];
  }

  double? _yearlyKwh;

  /// Fixer 11 (review r28): [yearlyKwh] put back as it was, with the
  /// panels and the place it was entered for ([yearlyKwhKwp],
  /// [yearlyKwhAt]), for "Ongedaan maken". The setter would note the
  /// panels and place of now, and a yield set aside for other panels
  /// would count again.
  void restoreYearlyKwh(double? v, double? kwp, List<double>? at) {
    _yearlyKwh = v;
    _yearlyKwhKwp = v == null ? null : kwp;
    _yearlyKwhAt = v == null ? null : at;
  }

  /// GROUP-N (angle 134): the panels' kWp when [yearlyKwh] was entered.
  /// With more (or other) panels since, last year's yield says nothing
  /// about them: 10 panels' yield over 16 panels' model pinned every
  /// forecast near the 0.6 floor. Then [yearlyFactor] leaves it out (the
  /// model's own year counts) until a yield for these panels is entered.
  /// Null: for the panels of now (a yield given to the constructor, as in
  /// the setup); settings from before this note the panels of their first
  /// read ([fromJson]).
  double? get yearlyKwhKwp => _yearlyKwhKwp;
  double? _yearlyKwhKwp;

  /// [totalKwp] to the watt, so a stored value reads back the same.
  double get _kwpKey => (totalKwp * 1000).roundToDouble() / 1000;

  /// Update 2 (u2settings, D89): the place ([lat], [lon]) [yearlyKwh] was
  /// entered for. The model divides it by its own year at the place of
  /// now, so after a real move the old place's sunshine scaled every
  /// forecast (Utrecht's yield in Sevilla: 38% too low, for good). Null:
  /// the place of now (as [yearlyKwhKwp]); settings from before this note
  /// the place of their first read ([fromJson]).
  List<double>? get yearlyKwhAt => _yearlyKwhAt;
  List<double>? _yearlyKwhAt;

  /// Within this many degrees (about 110 km) the model's typical year
  /// changes only a few percent: a corrected town keeps the yield.
  static const yearlyKwhPlaceDeg = 1.0;

  /// Whether [yearlyKwh] was entered here ([yearlyKwhAt]).
  bool get yearlyKwhForThisPlace {
    final at = _yearlyKwhAt;
    if (at == null) return true;
    final dLat = at[0] - lat;
    final dLon = (at[1] - lon) * cos(lat * pi / 180);
    return dLat * dLat + dLon * dLon <=
        yearlyKwhPlaceDeg * yearlyKwhPlaceDeg + 1e-9;
  }

  /// Whether [yearlyKwh] was entered for the panels of now, and (update
  /// 2, D89) at this place.
  bool get yearlyKwhForThesePanels =>
      _yearlyKwh != null &&
      (_yearlyKwhKwp == null || (_yearlyKwhKwp! - _kwpKey).abs() < 0.0005) &&
      yearlyKwhForThisPlace;
  BatteryKind battery;

  /// r4-p (review 4, #55): the home battery's size in kWh, for the
  /// estimate "uit je batterij" on Today ([homeBatterySpec]). Null: not
  /// filled in, then only the note. JSON `homeBattery`, stored only when
  /// set.
  double? homeBatteryKwh;

  /// The part of [homeBatteryKwh] that may be used, percent.
  int homeBatteryUsablePct;

  /// How fast the home battery charges and discharges, kW.
  double homeBatteryKw;

  /// 7.6.1: [homeBatteryKw] was set by the user (the kW stepper), also
  /// when it is the default 2,5 kW. False: the app's own assumption
  /// ([Battery.powerAssumed]). A kW other than the default always counts
  /// as set. JSON `homeBattery.kwSet`; older files: from the kW.
  bool get homeBatteryKwSet =>
      _homeBatteryKwSet ||
      (homeBatteryKw - defaultHomeBatteryKw).abs() >= 1e-9;
  set homeBatteryKwSet(bool v) => _homeBatteryKwSet = v;
  bool _homeBatteryKwSet;

  /// [kOwnBatteryRoundTrip]: the home battery's own round trip, percent
  /// (from its datasheet); null: the app's [kBatteryRoundTrip]. The
  /// estimate reads it through [homeBatterySpec] ([Battery.roundTrip]).
  int? homeBatteryRoundTripPct;
  static const minHomeBatteryRoundTripPct = 70,
      maxHomeBatteryRoundTripPct = 98; // as read back in fromJson
  static const defaultHomeBatteryUsablePct = 90;
  static const defaultHomeBatteryKw = 2.5;
  // Up to 60 kWh: three or four stacked home batteries (e.g. 3 × 13.5
  // kWh) went above the old 40.
  static const minHomeBatteryKwh = 1.0, maxHomeBatteryKwh = 60.0;
  static const minHomeBatteryKw = 0.5, maxHomeBatteryKw = 15.0;

  /// The home battery for the estimate, or null: no home battery, its
  /// size not filled in, or off-grid (the off-grid model counts there).
  /// r5-d: the one [Battery] type (core/battery.dart), as off-grid.
  Battery? get homeBatterySpec {
    final kwh = homeBatteryKwh;
    // 7.12.2: without panels a home battery still counts (it charges from
    // the grid in the cheap hours); the plan gives it no sun
    // (core/day_inputs.dart).
    if (!battery.hasHome || offGrid != null || kwh == null) return null;
    return Battery(
        capacityKwh: kwh,
        usablePct: homeBatteryUsablePct,
        powerKw: homeBatteryKw,
        // Core batch (P004-1): the 2.5 kW nobody filled in is the app's
        // own assumption; 7.6.1: a chosen 2,5 kW is not.
        powerAssumed: !homeBatteryKwSet,
        roundTrip: homeBatteryRoundTripPct == null
            ? null
            : homeBatteryRoundTripPct! / 100);
  }

  /// r5-d: a home battery is set but its size is not: the estimate waits
  /// for it ("Vul de grootte in, dan schat de app de avond").
  bool get homeBatteryNeedsSize =>
      battery.hasHome && offGrid == null && homeBatteryKwh == null;

  // c5pkg5 (concurrentie p7, [kPlugBatteryEstimate]): the plug-in
  // battery's size, for the same estimate as the home battery. Nothing is
  // read from the battery (decision of 18 November): only what the user
  // types in.

  /// The plug-in battery's size in kWh; null: not filled in (then only
  /// the note on Today, and no amount, [plugBatteryNeedsSize]). JSON
  /// `plugBattery`, stored only when set.
  double? plugBatteryKwh;

  /// How fast the plug-in battery charges and gives back, kW. The default
  /// [defaultPlugBatteryKw] is the app's own assumption (the app already
  /// says such a battery "geeft meestal hooguit 800 watt terug"); the
  /// why sheet names it as such.
  double plugBatteryKw;
  static const defaultPlugBatteryKw = 0.8;
  static const minPlugBatteryKwh = 0.5, maxPlugBatteryKwh = 10.0;
  static const minPlugBatteryKw = 0.3, maxPlugBatteryKw = 3.0;

  /// The plug-in battery for the estimate, or null: the switch is off,
  /// no plug-in battery alone ("both": only the home battery counts, as
  /// before), off-grid, or its size not filled in. The usable part is the
  /// home battery's default ([defaultHomeBatteryUsablePct]).
  Battery? get plugBatterySpec {
    final kwh = plugBatteryKwh;
    if (!plugBatteryEstimateEnabled ||
        !hasPanels ||
        battery != BatteryKind.plug ||
        offGrid != null ||
        kwh == null) {
      return null;
    }
    return Battery(
        capacityKwh: kwh,
        usablePct: defaultHomeBatteryUsablePct,
        powerKw: plugBatteryKw);
  }

  /// The one battery of the day's estimate (core/day_inputs.dart, Today):
  /// the home battery, else the plug-in battery.
  Battery? get estimateBattery => homeBatterySpec ?? plugBatterySpec;

  /// Whether [estimateBattery] is the plug-in battery (no level reading,
  /// its own words on Today).
  bool get estimateIsPlug => homeBatterySpec == null && plugBatterySpec != null;

  /// A plug-in battery alone whose size is not filled in (switch on, not
  /// off-grid): no amount, one grey line in "Je besparing".
  bool get plugBatteryNeedsSize =>
      plugBatteryEstimateEnabled &&
      hasPanels &&
      battery == BatteryKind.plug &&
      offGrid == null &&
      plugBatteryKwh == null;

  /// A battery the money waits for: its size is not known (R6-B for the
  /// home battery, c5pkg5 for the plug-in battery): kWh only.
  bool get batteryNeedsSize => homeBatteryNeedsSize || plugBatteryNeedsSize;

  // R3-B (review 6, §25.7, product decision of 12 November 2026): detail
  // fields under "Meer details" for who knows them. Null = the app's own
  // assumption, as before. All shown on the reading screen "Waar rekent
  // de app mee?" (ui/assumptions_screen.dart).

  /// The most the inverter delivers, kW (12 panels on a 3.6 kW inverter is
  /// common); null = no limit but the panels'. Not for a balcony set (its
  /// own limit, [plugInCapWatts]). JSON `inverterKw`.
  double? inverterKw;
  static const minInverterKw = 0.3, maxInverterKw = 30.0;

  /// Review-N161 (15 December 2026): the panels' total the inverter field is
  /// about, kWp: the roof without plug-in parts (their own limit is
  /// [plugInCapWatts]).
  double get inverterPanelsKwp => hasRoofParts
      ? roofParts!
              .where((p) => !p.plugIn)
              .fold(0, (sum, p) => sum + p.panels) *
          wpPerPanel /
          1000.0
      : totalKwp;

  /// Review-N161: whether [inverterKw] is far from the panels' total
  /// ([inverterPanelsKwp]): more than 1.5 times it (often watts typed as
  /// kW, or a slip of the comma: 36 for 3,6), or less than half of it.
  /// Common is 0.8 to 1.2 times. Null: nothing to say (no own number,
  /// no panels, a balcony set or off-grid). Only a question to the user;
  /// the number is used as typed.
  InverterCheck? get inverterCheck {
    final inv = inverterKw;
    final kwp = inverterPanelsKwp;
    if (inv == null || plugInSolar || offGrid != null || !(kwp > 0)) {
      return null;
    }
    if (inv > kwp * 1.5) return InverterCheck.muchMore;
    if (inv < kwp * 0.5) return InverterCheck.muchLess;
    return null;
  }

  /// What the house always uses (fridge, standby), watts; null = the
  /// app's assumption ([houseLoadKw] with nobody home, 250 W). With
  /// someone home the plans count the same difference more as before.
  /// JSON `baseLoadW`.
  int? baseLoadW;
  static const minBaseLoadW = 50, maxBaseLoadW = 2000;

  /// What the house uses in the evening without sun, watts, for the home
  /// battery's "genoeg tot"; null = the app's assumption (§6.9). JSON
  /// `eveningLoadW`.
  int? eveningLoadW;
  static const minEveningLoadW = 50, maxEveningLoadW = 5000;

  /// E14 (schaduw group, `kExportLimitBattery`): the most the inverter
  /// may feed into the grid, watts, as the user knows it from the grid
  /// company or the installer; null = no limit. Only for the home
  /// battery's sentence "Laat je batterij pas rond … laden"
  /// (core/export_limit_charge.dart); the planner uses it only with
  /// `kExportLimitPlan` (A-12, buildDayPlan `exportLimitKw`). The
  /// range is an own choice (up to [maxInverterKw]). JSON `exportLimitW`.
  int? exportLimitW;
  static const minExportLimitW = 100, maxExportLimitW = 30000;

  /// Persona audit F1/F2 (6 December 2026): Germany only, "Anlage seit dem
  /// 25. Februar 2025 in Betrieb?" (the Solarspitzengesetz, facts.json
  /// de-negative-price-no-payment and de-export-cap-60): true yes, false
  /// no, null not answered. Yes words Today's negative-price notice for a
  /// new system and suggests 60 % of the panels' power as the feed-in
  /// limit ([deCapLimitW]); no leaves both out. JSON `deNewSystem`.
  bool? deNewSystem;

  /// Persona audit F3: at most this many typed grid-hour blocks.
  static const kMaxGridBlocks = 4;

  /// Germany, asked from 1 January 2027 under a yes to [deNewSystem]: the
  /// system started in 2027 or later, so 50 % instead of 60 % (EEG 2027
  /// § 9 Abs. 2 and 2b, facts.json de-export-cap-50). False: not said, so
  /// a yes from before 2027 keeps its 60 %. JSON `deFrom2027`.
  bool deFrom2027 = false;

  /// Whether Settings asks [deFrom2027]: not before such a system can
  /// exist (the date on the phone), and always once it is a yes.
  bool get asksDeFrom2027 =>
      deNewSystem == true &&
      (deFrom2027 || factInForce('DE', FactKind.exportCapHalf));

  /// The part of the panels' power, in percent, that a German system may
  /// be held to: 60 (since 25 February 2025), 50 (since 2027), or null
  /// where no limit is known: elsewhere, for a plug-in set, without
  /// panels, from 100 kWp (the rules' upper bound), and up to 2 kWp for a
  /// system from 2027.
  int? get deCapPercent {
    if (country != Country.de ||
        deNewSystem != true ||
        !hasPanels ||
        plugInSolar ||
        offGrid != null ||
        !(totalKwp > 0) ||
        totalKwp >= 100) {
      return null;
    }
    if (deFrom2027) {
      return totalKwp > 2 && factInForce('DE', FactKind.exportCapHalf)
          ? 50
          : null;
    }
    return factInForce('DE', FactKind.exportCap) ? 60 : null;
  }

  /// From 20 kWp the limit of a system from 2027 stays with a smart meter
  /// and control box too (EEG 2027 § 9 Abs. 2b).
  bool get deCapStays => deFrom2027 && totalKwp >= 20;

  /// [deCapPercent] of the panels' power in watts: the most a new system
  /// may feed in until it has a smart meter ("may": the app does not know
  /// whether there is one). Null without a limit.
  int? get deCapLimitW {
    final percent = deCapPercent;
    if (percent == null) return null;
    return (totalKwp * percent * 10)
        .round()
        .clamp(minExportLimitW, maxExportLimitW);
  }

  /// The answer to [deNewSystem]: a yes fills an empty feed-in limit with
  /// [deCapLimitW], shown and editable in "Teruglevergrens"; a limit the
  /// user typed is never changed. A no after a yes clears the limit only
  /// when it still is the suggested [deCapLimitW] (area 17: the suggestion
  /// must not stay once the rule no longer applies).
  void answerDeNewSystem(bool yes) => _answerDe(() {
        deNewSystem = yes;
        if (!yes) deFrom2027 = false;
      });

  /// The answer to [deFrom2027]: the suggestion becomes that of the other
  /// rule; a limit the user typed stays.
  void answerDeFrom2027(bool yes) => _answerDe(() => deFrom2027 = yes);

  void _answerDe(void Function() answer) {
    final suggested = deCapLimitW;
    answer();
    if (exportLimitW == null || exportLimitW == suggested) {
      exportLimitW = deCapLimitW;
    }
  }

  /// The suggested limit follows the panels: with more or fewer of them
  /// (or other watts) an [exportLimitW] that still was the suggestion
  /// [before] becomes the one of now. A limit the user typed stays. A
  /// system from 2027 gets its limit above 2 kWp and loses it below.
  void followDeCap(int? before) {
    if (exportLimitW != before) return;
    final now = deCapLimitW;
    if (deFrom2027 || (before != null && now != null)) exportLimitW = now;
  }

  /// A-14 (cluster gamma, `kOwnPowerLimit`): the most the house may draw
  /// at once, kW, as the user knows it (a main fuse, or an agreed power
  /// in the contract); null = none entered. Only the user's own number:
  /// the app warns when the planned runs and the car come above it
  /// together (core/power_limit.dart) and lets the car wait for the heavy
  /// runs. The range is an own choice. JSON `powerLimitKw`.
  double? powerLimitKw;
  static const minPowerLimitKw = 1.0, maxPowerLimitKw = 100.0;

  /// The boiler's own power (kW) and heat-up hours per day (§8.4); null =
  /// [boilerProfile]'s assumption for its kind. JSON `boilerKw`,
  /// `boilerHours`.
  double? boilerKw;
  double? boilerHours;

  /// Another kind of boiler starts from its own assumption: the own power
  /// and hours belonged to the old one.
  void chooseBoiler(BoilerKind kind) {
    if (kind == boiler) return;
    boilerKw = null;
    boilerHours = null;
    boiler = kind;
  }
  static const minBoilerKw = 0.3, maxBoilerKw = 6.0;
  static const minBoilerHours = 1.0, maxBoilerHours = 12.0;

  /// The user's base load minus the app's, kW (0 when not given). The
  /// plans count it with the heat pump's load ([extraLoadKwOn]).
  double get houseDeltaKw => baseLoadW == null
      ? 0
      : baseLoadW! / 1000 - houseLoadKw(someoneHome: false);

  /// What the plans take off the sun besides the app's own base load: the
  /// heat pump this month ([heatingLoadKwOn]) and [houseDeltaKw].
  double extraLoadKwOn(DateTime day) => heatingLoadKwOn(day) + houseDeltaKw;

  /// The house for the home battery's sum (core/battery.dart).
  BatteryHouse get batteryHouse => BatteryHouse(
      eveningKw: eveningLoadW == null ? null : eveningLoadW! / 1000,
      deltaKw: houseDeltaKw);

  /// The boiler's power and heat-up time: the user's own numbers over
  /// [boilerProfile]'s.
  ({double kw, Duration duration}) get boilerProfileNow =>
      boilerProfile(boiler, kw: boilerKw, hours: boilerHours);

  /// r5-d: "Hoe vol is hij nu?": the home battery's level as its own app
  /// shows it (percent of the whole battery), and when it was read; null
  /// when not given. Counts for [kBatteryLevelValidFor]. Stays on this
  /// phone (JSON `homeBatteryLevel`, not shared with housemates).
  int? homeBatteryLevelPct;
  DateTime? homeBatteryLevelAtUtc;

  /// The level as stored kWh for the estimate, or null (none, too old, or
  /// no size).
  ({double kwh, DateTime atUtc})? homeBatteryLevelAt(DateTime nowUtc) {
    final b = homeBatterySpec;
    if (b == null) return null;
    return batteryLevel(b, homeBatteryLevelPct, homeBatteryLevelAtUtc, nowUtc);
  }

  /// Who is home and when, the away period, the pause and the quiet hours
  /// as one value (review 5, §8.3, data/home_rhythm.dart), with the rules
  /// that read them. The getters, setters and methods below keep the old
  /// names for the call sites.
  HomeRhythm rhythm;

  bool get someoneHome => rhythm.someoneHome;
  set someoneHome(bool v) => rhythm = rhythm.copyWith(someoneHome: v);

  /// Which appliances to plan, by core id.
  Set<String> applianceIds;

  /// Appliances the user added (at most [maxCustomAppliances]); always
  /// planned, after the washer, dishwasher and dryer.
  List<CustomAppliance> customAppliances;
  static const maxCustomAppliances = 5;

  /// An electric car charged at home: 0 = none, else 1 or 3 phases, and the
  /// highest current the charger allows per phase.
  int evPhases;
  int evMaxAmps;

  /// Review (car): the lowest current the car charges at, per phase (6, 8
  /// or 10 A; some cars start only at 8-10 A; [evMaxAmps] when the current
  /// cannot be changed). Read through
  /// [evMinAmpsUsed]. JSON `evMinAmps`, stored only when not 6.
  int evMinAmps;

  /// [evMinAmps] (at most [evMaxAmps]) with [ownEvMinAmpsEnabled] and a
  /// car line, else [kEvMinAmps].
  int get evMinAmpsUsed => ownEvMinAmpsEnabled && evPhases > 0
      ? evMinAmps.clamp(kEvMinAmps, evMaxAmps)
      : kEvMinAmps;

  /// R3-C (review 6, §8.3, E-23): "Ja, mijn lader regelt het zelf": the
  /// charger picks the hours itself (cheapest hours, or the sun that is
  /// left), so Today gives no car line. [evPhases] is 0 then (the phases
  /// are not asked). JSON `evSelf`, stored only when true.
  bool evSelf;

  /// update 4 (#15): the car as a load on the sun, for the sums only
  /// (the home battery's evening and the boiler's "genoeg zon"): review 6
  /// §8.3 asked for no car line with [evSelf], but the car still as a
  /// load. Such a charger is assumed on 1 phase at its lowest current
  /// ([kEvMinAmps], ± 1.4 kW): the least it takes when it charges on sun.
  int get evLoadPhases => evPhases > 0 ? evPhases : (evSelf ? 1 : 0);
  int get evLoadAmps => evPhases > 0 ? evMaxAmps : kEvMinAmps;

  /// "Hoe laat moet de auto vol zijn?" (hour on the town's clock) and
  /// "Hoeveel laad je meestal?" (kWh; null = not said): for charging in
  /// the cheap hours (core/ev_charge.dart). JSON `evReadyHour` (only when
  /// not 7) and `evKwh`.
  int evReadyHour;
  int? evKwh;
  static const defaultEvReadyHour = 7;

  /// What the car takes from the socket in a usual charge, kWh ([evKwh] is
  /// what ends up in the battery); null when not said, or when the charger
  /// picks its own hours.
  double? get evNeedKwh => evPhases > 0 && evKwh != null
      ? evKwh! / evChargeEfficiency
      : null;

  /// Whether the car's window on [day] may count on some power from the
  /// grid. Where the highest peak costs money ([hasPeakCharge]) a cloud over
  /// a charging car can cost more than the sun saves. There only where a
  /// year played back in 10-minute steps never cost more than waiting for
  /// full sun: a measured monthly peak, a car on one phase whose usual
  /// charge is known, no home battery, one price all day, and a feed-in of
  /// at most half that price. Else the sun carries the whole current.
  bool evPartGridOn(DateTime day) {
    final rule = peakChargeRule;
    if (rule == null) return true;
    final own = ownTariffOn(day);
    return rule.form == CapacityForm.measuredPeak &&
        evPhases == 1 &&
        evKwh != null &&
        !battery.hasHome &&
        estimateBattery == null &&
        !dynamicContract &&
        tariffSchedule == null &&
        (own == null ||
            !own.netMetering &&
                2 * ((own.export ?? 0) - (own.exportCost ?? 0)) <=
                    (own.price ?? 0));
  }

  /// [evNeedKwh] for the car's window on [day] ([evAdvice]'s `needKwh`):
  /// null where the sun carries the whole current ([evPartGridOn]).
  double? evWindowKwhOn(DateTime day) =>
      evPartGridOn(day) ? evNeedKwh : null;

  /// The least part of every extra kWh for the car that must be own sun on
  /// [day] ([evAdvice]'s `sunShare`). A car has to charge anyway: at one
  /// price all day every bit of own sun is better than none, so half is
  /// enough ([kEvLeastSunShare]), or a third when the usual charge is known
  /// ([kEvKnownSunShare]). With cheaper hours: at least what makes up for
  /// them, `(dear − cheap) / (dear − feed-in)`, the feed-in as the user
  /// entered it (else 0); 1 when those prices are not known. A home battery
  /// changes nothing: on a day with sun for the car it still fills, and a
  /// year played back takes less from the grid this way. 1 for a charger
  /// that picks its own hours, and where the highest peak counts unless
  /// [evPartGridOn]. [second]: for the second car, whose usual charge is not
  /// asked.
  double evSunShareOn(DateTime day, {bool second = false}) {
    if (evPhases <= 0) return 1;
    // A balcony set alone never gives half of the least current.
    if (plugInSolar) return 1;
    if (hasPeakCharge && (second || !evPartGridOn(day))) return 1;
    final least =
        evKwh != null && !dynamicContract && !second
            ? kEvKnownSunShare
            : kEvLeastSunShare;
    if (tariffSchedule == null) return least;
    final price = boilerBandPriceAt;
    if (price == null) return 1;
    final all = [
      for (var h = 0; h < 24; h++)
        price(DateTime(day.year, day.month, day.day, h, 30))
    ];
    if (all.any((p) => p == null || p <= 0)) return 1;
    final prices = all.cast<double>();
    final dear = prices.sublist(10, 16).reduce((a, b) => a + b) / 6;
    final cheap = prices.reduce((a, b) => a < b ? a : b);
    final own = ownTariffOn(day);
    final feedIn = own == null || own.netMetering || own.currency != currency
        ? 0.0
        : (own.export ?? 0) - (own.exportCost ?? 0);
    if (feedIn >= cheap) return cheap < dear ? 1 : least;
    return ((dear - cheap) / (dear - feedIn)).clamp(least, 1.0);
  }

  /// [evSunShareOn] at one price all day, when the usual charge is not
  /// known: the car may be full before the sunniest hours are over.
  static const kEvLeastSunShare = 0.5;

  /// [evSunShareOn] at one price all day with the usual charge known
  /// ([evKwh]): the window is then no longer than that charge, on the best
  /// hours, and less sun per kWh still means less from the grid in all.
  static const kEvKnownSunShare = 1 / 3;

  /// Whether every bit of own sun helps the car on [day]: one price all day
  /// no home battery and no highest peak that counts ([evSunShareOn]).
  /// Then a day with little sun still
  /// has better and worse hours to charge ([kEvLittleSunShare] at least).
  bool evAnySunOn(DateTime day) =>
      evPhases > 0 &&
      !dynamicContract &&
      tariffSchedule == null &&
      estimateBattery == null &&
      !battery.hasHome &&
      !hasPeakCharge &&
      !plugInSolar;
  static const kEvLittleSunShare = 0.2;

  /// Minutes past [evReadyHour] (0, 15, 30 or 45; JSON `evReadyMinute`,
  /// only when not 0). Used only with [kEvReadyQuarter] on
  /// ([evReadyMinuteUsed]).
  int evReadyMinute;
  int get evReadyMinuteUsed => evReadyQuarterEnabled ? evReadyMinute : 0;

  /// Kernflow B10 (§5): "Wanneer staat de auto overdag thuis?". JSON
  /// `evHome`, stored only when not [EvHome.daily].
  EvHome evHome;

  /// Whether the car stands home in the daytime on [day]: only then does
  /// Today plan its sun window ([EvHome.weekend]: the country's weekend,
  /// [weekendDaysFor]; u2price, D26: Friday and Saturday in Israel).
  bool carHomeOn(DateTime day) =>
      evHome != EvHome.weekend || isWeekendIn(day, tariffPlace.iso);

  /// A second car ([secondCarEnabled], 18 Dec 2026): its phases (0 = no
  /// second car, 1 or 3), its highest current and its days at home. It
  /// gets the sun the first car leaves ([secondEvAdvice]); only with a
  /// first car. JSON `ev2Phases`, `ev2MaxAmps` (stored with a second car)
  /// and `ev2Home` (only when not [EvHome.daily]).
  int ev2Phases;
  int ev2MaxAmps;
  EvHome ev2Home;

  /// The second car's phases as the plan uses them: 0 without the switch
  /// or without a first car.
  int get ev2LoadPhases =>
      secondCarEnabled && evLoadPhases > 0 ? ev2Phases : 0;

  /// Whether the second car stands home in the daytime on [day].
  bool car2HomeOn(DateTime day) =>
      ev2Home != EvHome.weekend || isWeekendIn(day, tariffPlace.iso);

  /// A hot-water boiler that can run on a time switch.
  BoilerKind boiler;

  /// Logic cycle 2, round 2: the time switch the boiler card last showed
  /// or the user set ([BoilerClockMemory], [boilerClockKey]); not part of
  /// the settings JSON, read by [load] and kept up to date by the card.
  BoilerClockMemory? boilerClockMemory;

  /// The block to keep for [boiler] ([boilerClock]'s `keep`): the
  /// remembered one when it is for this kind of boiler.
  /// Audit of 9 December 2026, error 8: the price of a kWh at a wall time
  /// for the boiler's choice between the sun block and the cheap hours
  /// ([boilerClock]): the fixed hours' prices (a day/night contract with
  /// band prices, or a preset's), never Denmark's grid tariff alone (its
  /// other part is the same every hour, so the share of the sun would be
  /// weighed against too small a price). Null: not known.
  double? Function(DateTime wall)? get boilerBandPriceAt {
    final t = tariffSchedule;
    if (t == null || t.grid != null) return null;
    return t.priceAt;
  }

  /// Whether the boiler card shows a sun block (the same rule as its
  /// `grid`): panels, on the grid, the time matters and not planned on the
  /// price alone. Otherwise no sum counts the boiler in a sun block.
  bool get boilerSunBlockActive =>
      boiler != BoilerKind.none &&
      hasPanels &&
      offGrid == null &&
      !timingQuiet &&
      !planOnPriceOnly;

  /// The boiler as the card shows it (on the sun or on the price);
  /// [BoilerKind.none] where the card leaves it out.
  BoilerKind get boilerInPlan =>
      (hasPanels && offGrid == null) || planOnPriceOnly
          ? boiler
          : BoilerKind.none;

  /// Improvement round of 24 December 2026 (group A): no panels, on the
  /// grid, and a price that changes in the day (fixed cheap hours, a
  /// day/night contract or hourly prices). The boiler is then asked too,
  /// and the boiler card names the cheap hours to heat it in
  /// (core/boiler_price.dart). Before, a home without panels was never
  /// asked about its boiler: the boiler only followed the sun. Not part
  /// of [boilerInPlan]: no sum counts this boiler in a block.
  bool get boilerOnPriceNoPanels =>
      !hasPanels && offGrid == null && _priceVariesInDay;

  /// Whether exporting pays at least as much as the price, not more
  /// ([NoMoney.noGain]): the price plan then says "at least as much".
  bool get exportPaysSame =>
      planOnPriceOnly && _tariffChoice(null).none == NoMoney.noGain;

  /// The remembered block, only while the card shows a sun block (the
  /// memory itself stays stored).
  BoilerClock? get boilerClockKept =>
      boilerSunBlockActive && boilerClockMemory?.kind == boiler
          ? boilerClockMemory!.clock
          : null;

  /// Whether the boiler takes any sun it can get: one price all day, so the
  /// night is no better than a weak sun ([boilerClock]'s `anySun`). Not for
  /// a balcony set alone, which gives a boiler next to nothing.
  bool get boilerAnySun =>
      contract?.kind == ContractKind.single &&
      !dynamicContract &&
      tariffSchedule == null &&
      !plugInSolar;

  /// The boiler's block for [today] as the card works it out now (the
  /// remembered block while it still holds, else the new best, or null
  /// at night or in the cheap hours). The sums use this, not the raw
  /// memory, so they agree with the card.
  BoilerClock? boilerClockNow(DateTime today, double heatingKw) {
    if (!boilerSunBlockActive) return null;
    return boilerClock(
        system: toPvSystem(),
        latitude: lat,
        longitude: lon,
        kind: boiler,
        someoneHome: homeMostDays,
        today: today,
        keep: boilerClockKept,
        heatingKw: heatingKw,
        profile: boilerProfileNow,
        anySun: boilerAnySun,
        off: outageWindows,
        priceAt: boilerBandPriceAt);
  }

  /// The boiler's block as the boiler card (ui/today/flex_card.dart) and
  /// the sums show it, on every day's tab: the time switch is set for
  /// weeks from today, so the heat pump counts by the month
  /// ([extraLoadKwOn]) and not by one day's temperature. Before, a cold or
  /// warm today said "too little sun these weeks" while tomorrow's tab
  /// gave a block for the coming weeks.
  BoilerClock? get boilerClockShown {
    final now = placeNow();
    return boilerClockNow(
        DateTime(now.year, now.month, now.day), extraLoadKwOn(now));
  }

  /// The user's answers for each built-in appliance (review 5, §8.3): its
  /// program, timer, step and kWh as one [ApplianceSettings], written as
  /// the same flat JSON keys as before ([applianceSettingsToJson]). Every
  /// built-in appliance has an entry. The getters and setters below keep
  /// the old field names for the call sites.
  final Map<ApplianceId, ApplianceSettings> applianceSettings;

  /// [id]'s answers.
  ApplianceSettings settingsOf(ApplianceId id) =>
      applianceSettings[id] ?? ApplianceSettings.defaults(id);

  void _update(ApplianceId id, ApplianceSettings Function(ApplianceSettings) f) =>
      applianceSettings[id] = f(settingsOf(id));

  TimerKind get washerTimerKind =>
      settingsOf(ApplianceId.washer).timerKind ?? TimerKind.readyIn;
  set washerTimerKind(TimerKind v) =>
      _update(ApplianceId.washer, (a) => a.copyWith(timerKind: v));
  int get timerMaxAheadHours =>
      settingsOf(ApplianceId.washer).maxAheadHours ??
      ApplianceSettings.defaultMaxAheadHours;
  set timerMaxAheadHours(int v) =>
      _update(ApplianceId.washer, (a) => a.copyWith(maxAheadHours: v));

  /// The dishwasher's own timer, when it differs from the washing machine's
  /// (null = the same). Many dishwashers only have "start in".
  TimerKind? get dishwasherTimerKind =>
      settingsOf(ApplianceId.dishwasher).timerKind;
  set dishwasherTimerKind(TimerKind? v) =>
      _update(ApplianceId.dishwasher, (a) => a.copyWith(timerKind: v));
  int? get dishwasherMaxAheadHours =>
      settingsOf(ApplianceId.dishwasher).maxAheadHours;
  set dishwasherMaxAheadHours(int? v) =>
      _update(ApplianceId.dishwasher, (a) => a.copyWith(maxAheadHours: v));

  /// The dryer's timer: "Klaar in" by default, as on Bosch dryers (the
  /// largest brand in NL). Settings saved before the dryer had a timer
  /// question keep clock times only (none); [dryerSameAsWasher] uses the
  /// washing machine's timer.
  TimerKind get dryerTimerKind =>
      settingsOf(ApplianceId.dryer).timerKind ?? TimerKind.readyIn;
  set dryerTimerKind(TimerKind v) =>
      _update(ApplianceId.dryer, (a) => a.copyWith(timerKind: v));
  int get dryerMaxAheadHours =>
      settingsOf(ApplianceId.dryer).maxAheadHours ??
      ApplianceSettings.defaultMaxAheadHours;
  set dryerMaxAheadHours(int v) =>
      _update(ApplianceId.dryer, (a) => a.copyWith(maxAheadHours: v));
  bool get dryerSameAsWasher => settingsOf(ApplianceId.dryer).sameAsWasher;
  set dryerSameAsWasher(bool v) =>
      _update(ApplianceId.dryer, (a) => a.copyWith(sameAsWasher: v));

  /// The steps a "ready in" or "start in" timer goes in, in minutes: 30 or
  /// 60 ([timerStepChoices]). Whole hours by default, for everyone: many
  /// machines only set whole hours, and a whole hour can be set on every
  /// machine. Null for the dishwasher = the same as the washing machine;
  /// with "same timer" ([dishwasherTimerKind] null, [dryerSameAsWasher])
  /// the washing machine's step counts.
  int get washerTimerStepMinutes =>
      settingsOf(ApplianceId.washer).timerStepMinutes ??
      defaultTimerStepMinutes;
  set washerTimerStepMinutes(int v) =>
      _update(ApplianceId.washer, (a) => a.copyWith(timerStepMinutes: v));
  int? get dishwasherTimerStepMinutes =>
      settingsOf(ApplianceId.dishwasher).timerStepMinutes;
  set dishwasherTimerStepMinutes(int? v) =>
      _update(ApplianceId.dishwasher, (a) => a.copyWith(timerStepMinutes: v));
  int get dryerTimerStepMinutes =>
      settingsOf(ApplianceId.dryer).timerStepMinutes ??
      defaultTimerStepMinutes;
  set dryerTimerStepMinutes(int v) =>
      _update(ApplianceId.dryer, (a) => a.copyWith(timerStepMinutes: v));
  static const timerStepChoices = [30, 60, 120, 180];
  static const defaultTimerStepMinutes =
      ApplianceSettings.defaultTimerStepMinutes;

  /// How long the program the user uses runs, in minutes. An eco program
  /// takes much longer: with "ready in" the machine then starts earlier.
  int get washerProgramMinutes =>
      settingsOf(ApplianceId.washer).programMinutes;
  set washerProgramMinutes(int v) =>
      _update(ApplianceId.washer, (a) => a.copyWith(programMinutes: v));
  int get dishwasherProgramMinutes =>
      settingsOf(ApplianceId.dishwasher).programMinutes;
  set dishwasherProgramMinutes(int v) =>
      _update(ApplianceId.dishwasher, (a) => a.copyWith(programMinutes: v));
  int get dryerProgramMinutes => settingsOf(ApplianceId.dryer).programMinutes;
  set dryerProgramMinutes(int v) =>
      _update(ApplianceId.dryer, (a) => a.copyWith(programMinutes: v));

  /// The choices for the program length, with the defaults (the calibrated
  /// [Appliance] values: about 2 and 2½ hours).
  static const washerProgramChoices = [90, 112, 180, 210, 240];
  static const dishwasherProgramChoices = [90, 150, 210, 270];
  static const dryerProgramChoices = [90, 150, 210, 270];

  // r4-b2 (review 4, #12): the program length is free, in quarters of an
  // hour (an eco program of 3½ hours), between these bounds.
  static const programStepMinutes = 15;
  static const minProgramMinutes = 30;
  static const maxProgramMinutes = 480;

  /// [m] one step of [programStepMinutes] longer ([up]) or shorter, on the
  /// quarter-hour grid, within [minProgramMinutes]..[maxProgramMinutes].
  /// Off the grid, [m] first rounds to the half hour the stepper shows
  /// (halveUren; 112, the default washing machine, shows as 2 hours):
  /// so 112 goes to 135 or 105, and every tap changes what is shown.
  static int programStep(int m, {required bool up}) {
    const q = programStepMinutes;
    final base = m % q == 0 ? m : (m + q) ~/ (2 * q) * (2 * q);
    final next = up ? base + q : base - q;
    return next.clamp(minProgramMinutes, maxProgramMinutes);
  }

  /// What one run uses, kWh, when the user says so (r4-b2, review 4,
  /// #12); null: the app's own figure ([kWasherRunKwh],
  /// [kDishwasherRunKwh]; the dryer 0.8 kW for its whole program). Used
  /// the same way by the planner, the sun log and the price advice
  /// ([PlanContext.runKwhOverrides], [Appliance.runKwh]).
  double? get washerRunKwh => settingsOf(ApplianceId.washer).runKwh;
  set washerRunKwh(double? v) =>
      _update(ApplianceId.washer, (a) => a.copyWith(runKwh: v));
  double? get dishwasherRunKwh => settingsOf(ApplianceId.dishwasher).runKwh;
  set dishwasherRunKwh(double? v) =>
      _update(ApplianceId.dishwasher, (a) => a.copyWith(runKwh: v));
  double? get dryerRunKwh => settingsOf(ApplianceId.dryer).runKwh;
  set dryerRunKwh(double? v) =>
      _update(ApplianceId.dryer, (a) => a.copyWith(runKwh: v));
  static const minRunKwh = 0.1, maxRunKwh = 6.0;

  /// A heat-pump dryer, as a choice next to the condenser dryer (the
  /// app's own 2.0 kWh for 150 minutes). An estimate (users' review 4:
  /// "our heat-pump dryer does about 1 kWh"), said as one in the app; the
  /// user can enter their own number. GROUP-L (angle 120): it fits the EU
  /// energy label (Regulation (EU) No 392/2012, Annex VII: 160 runs a year
  /// against 140 × c^0.8 kWh): a heat-pump dryer of 7 kg in class A+++
  /// uses at most 0.99 kWh a run, in A++ 0.99 to 1.33; at 8 kg 1.11 and
  /// 1.11 to 1.48 ([kCondenserDryerLabelKwh] for the other kinds).
  static const heatPumpDryerKwh = 1.0;

  /// The dryer's own number is that of a heat-pump dryer: up to what the
  /// label figures above give for 8 kg in class A++ (1.48 kWh).
  bool get hasHeatPumpDryer => (dryerRunKwh ?? double.infinity) <= 1.5;

  /// r4-m2 (review 4, #35): a heat pump for space heating, as about this
  /// many kW in the daytime in the depth of winter; null: none (default).
  /// An estimate from the user; the planner takes it off the sun, less in
  /// spring and autumn and nothing in summer ([heatingLoadKwOn]). JSON
  /// `heatPumpKw`, stored only when set.
  double? heatPumpKw;
  static const minHeatPumpKw = 0.5, maxHeatPumpKw = 5.0;

  /// r5-a (review 5, §6.3): the user said there is NO heat pump for
  /// heating ("Nee"). The default is "Weet ik niet" ([heatPumpKw] null
  /// and this false): both plan without one; only the answer shown in
  /// Settings differs. JSON `heatPumpNone`, stored only when true.
  bool heatPumpNone;

  /// R3-C (review 6, §8.6, E-28): the heat pump's daytime load on a day
  /// with a forecast: [heatPumpKw] scaled by the day's expected
  /// temperature ([heatingTempShare] of the mean over the daylight
  /// [steps]) instead of by the month, so a mild November day of 12 °C
  /// takes less off the sun than a day of frost. Without a real
  /// temperature in [steps]: the month ([heatingLoadKwOn]).
  double heatingLoadKwFor(DateTime day, List<WeatherStep> steps) {
    final kw = heatPumpKw;
    if (kw == null || offGrid != null) return 0;
    final t = daytimeMeanTemp(steps);
    if (t == null) return heatingLoadKwOn(day);
    return kw *
        (heatingTempShare(t) + (coolingLoadEnabled ? coolingTempShare(t) : 0));
  }

  /// The heat pump's daytime load on [day] (a date on the town's clock),
  /// kW: [heatPumpKw] scaled by the month's heating need
  /// ([heatingMonthShare]); 0 without one or off-grid.
  double heatingLoadKwOn(DateTime day) {
    final kw = heatPumpKw;
    if (kw == null || offGrid != null) return 0;
    return kw * heatingMonthShare(day.month, southern: lat < 0);
  }

  /// "Niet plannen tussen … en …" (r4-b2, review 4, #5): no run on the
  /// price (cheap hours, hourly prices) lies in these hours, on the town's
  /// clock. Off by default (product decision, 8 November 2026: the night is
  /// often cheapest); switched on it starts at 22:00–07:00. JSON
  /// `quietHours`, stored only once changed.
  bool get quietHours => rhythm.quietHours;
  set quietHours(bool v) => rhythm = rhythm.copyWith(quietHours: v);
  int get quietFromHour => rhythm.quietFromHour;
  set quietFromHour(int v) => rhythm = rhythm.copyWith(quietFromHour: v);
  int get quietToHour => rhythm.quietToHour;
  set quietToHour(int v) => rhythm = rhythm.copyWith(quietToHour: v);
  int get quietFromMinute => rhythm.quietFromMinute;
  set quietFromMinute(int v) =>
      rhythm = rhythm.copyWith(quietFromMinute: v);
  int get quietToMinute => rhythm.quietToMinute;
  set quietToMinute(int v) => rhythm = rhythm.copyWith(quietToMinute: v);

  /// The second quiet block ([kSecondQuietBlock], [HomeRhythm.quiet2]).
  bool get quiet2 => rhythm.quiet2;
  set quiet2(bool v) => rhythm = rhythm.copyWith(quiet2: v);
  int get quiet2FromHour => rhythm.quiet2FromHour;
  set quiet2FromHour(int v) => rhythm = rhythm.copyWith(quiet2FromHour: v);
  int get quiet2ToHour => rhythm.quiet2ToHour;
  set quiet2ToHour(int v) => rhythm = rhythm.copyWith(quiet2ToHour: v);

  /// Own awake hours ([kOwnAwakeHours]): hand starts and the dryer only
  /// from [awakeFromHour] up to [awakeUntilHour] (24: midnight). JSON
  /// `awakeHours`, only when not 07:00–22:00. Setting them hands them to
  /// core/quiet_hours.dart ([setAwakeHours]), which keeps 07:00–22:00
  /// for hours it does not take.
  int get awakeFromHour => _awakeFromHour;
  int get awakeUntilHour => _awakeUntilHour;
  int _awakeFromHour = 7, _awakeUntilHour = 22;
  void setAwake(int from, int until) {
    if (setAwakeHours(from, until)) {
      _awakeFromHour = from;
      _awakeUntilHour = until;
    }
  }

  static int? _storedAwake(Object? raw, String key, int max) {
    if (raw is! Map) return null;
    final v = raw[key];
    return v is int && v >= 0 && v <= max ? v : null;
  }
  static const defaultQuietFromHour = HomeRhythm.defaultQuietFromHour;
  static const defaultQuietToHour = HomeRhythm.defaultQuietToHour;

  /// The quiet hours as the price advice takes them, or null when off.
  QuietHours? get quietRange => rhythm.quietRange;

  /// The hours in which the power is cut on a schedule (load shedding), as
  /// typed under "Thuis en weg"; a fact about the house, so shared with
  /// the housemates. JSON `outages`, stored only when not empty.
  List<OutageSlot> outages;

  /// [outages] as the plans read them; null without any, with the switch
  /// off ([kOutageWindows]) and off-grid (there is no grid to fail).
  OutageWindows? get outageWindows =>
      outageWindowsEnabled && outages.isNotEmpty && offGrid == null
          ? OutageWindows(outages)
          : null;

  /// The hours no plan may use: the quiet hours and the hours without
  /// power. [quietRange] alone is about when people sleep (messages).
  QuietHours? get noRunHours {
    final cuts = outageWindows, quiet = quietRange;
    if (cuts == null) return quiet;
    return quiet?.withOutages(cuts) ?? QuietHours.outages(cuts);
  }

  /// The step the dishwasher and the dryer really use (see above).
  // u1plan (C51): without a washing machine "the same as the washing
  // machine" has no washer to follow: the dishwasher's own step counts,
  // so the step chip it shows does something.
  int get dishwasherTimerStep =>
      dishwasherTimerKind == null &&
              applianceIds.contains(ApplianceId.washer.id)
          ? washerTimerStepMinutes
          : dishwasherTimerStepMinutes ?? washerTimerStepMinutes;
  int get dryerTimerStep =>
      dryerSameAsWasher && applianceIds.contains(ApplianceId.washer.id)
          ? washerTimerStepMinutes
          : dryerTimerStepMinutes;

  /// The timer questions were answered. New users get them under their
  /// first plan instead of in the setup, where they are easier to answer
  /// with the advice in front of them.
  bool timersConfirmed;

  /// update 4 (#13): the timer's reach (how far ahead it can be set) was
  /// chosen in Settings. The timer card on Today asks only the kind, so
  /// until then "Waarom?" says the reach is what the app assumes, with
  /// where to change it. Missing in stored data: true (as before).
  bool timerReachConfirmed;

  /// Kernflow B2: the machines for which the user answered "Weet ik niet"
  /// to the timer question (stored as [TimerKind.none], which an older
  /// version reads as "no timer"). Their act is a clock time ("laat hem
  /// rond 12:30 starten"), which fits every machine. JSON
  /// `timerUnknown`, stored only when not empty.
  Set<String> timerUnknownIds;

  /// c5pkg6 (concurrentie p3-A): the built-in appliances that may only
  /// run while someone is home ("Alleen als er iemand thuis is", Settings
  /// → Apparaten): only the washing machine and the dishwasher (the dryer
  /// always waits for someone, [Appliance.dryer]). Empty by default: a
  /// timer may run while nobody is home, as before. Read only with
  /// [attendedRunsEnabled] ([attendedOn]). JSON `attendedOnly`, stored
  /// only when not empty; travels with the housemates' settings and the
  /// move to a new phone (data/settings_registry.dart).
  Set<String> attendedOnly;

  /// The appliances without a timer the user said may run while nobody is
  /// home ("Mag hij aan als er niemand thuis is?", on Today and in
  /// Settings → Apparaten): only these get "zet aan vlak voor je weggaat"
  /// (core/when_away.dart). "Nee" is kept in [attendedOnly], which wins;
  /// in neither: not answered, so no such advice. Only [awayChoices]; an
  /// own appliance has its own answer ([CustomAppliance.mayRunAway]).
  /// JSON `awayAllowed`, stored only when not empty; shared like
  /// [attendedOnly].
  Set<String> awayAllowed;

  /// The appliances [awayAllowed] can hold: never the dryer, nor the
  /// washing machine (the laundry would lie wet until the evening).
  static final awayChoices = {ApplianceId.dishwasher.id};

  /// Whether built-in appliance [id] may run in an empty house without a
  /// timer, or null while the user has not said.
  bool? awayAnswer(String id) => attendedOnly.contains(id)
      ? false
      : awayAllowed.contains(id)
          ? true
          : null;

  /// Keeps the user's answer for [id] ([awayAnswer]); null: no answer.
  void setAwayAnswer(String id, bool? yes) {
    yes == false ? attendedOnly.add(id) : attendedOnly.remove(id);
    yes == true ? awayAllowed.add(id) : awayAllowed.remove(id);
  }

  /// 9 December 2026 (Settings → "Kleine apparaten"): the small things the
  /// user charges on the sun (e-bike, laptop, phone, tool batteries, robot
  /// mower; [SmallDevice] ids). Today names the ones the panels give
  /// enough for, and when. JSON `smallDevices`, stored only when not
  /// empty; an unknown id is dropped.
  Set<String> smallDevices;

  /// Review round 3 ([dryerAwayChoiceEnabled]): the user switched "Alleen
  /// als er iemand thuis is" off for the dryer, so with a timer it may run
  /// while nobody is home. False by default (the dryer waits, as
  /// [Appliance.dryer]). JSON `dryerAway`, stored only when true.
  bool dryerMayRunAway;

  /// Whether the dryer is planned only while someone is home: always,
  /// unless [dryerAwayChoiceEnabled] and [dryerMayRunAway] with a timer.
  bool dryerAttended(TimerKind kind) =>
      !(dryerAwayChoiceEnabled && dryerMayRunAway && kind != TimerKind.none);

  /// A-15 (cluster gamma, `kReadyBy`): "Klaar vóór …" per appliance: the
  /// appliance id (built-in or own) → the latest time the run must be
  /// done, minutes after midnight on the town's clock. Empty by default.
  /// Read only with [readyByEnabled] ([toAppliances]). JSON `readyBy`,
  /// stored only when not empty.
  Map<String, int> readyBy;

  /// The appliances [attendedOnly] can hold.
  static final attendedChoices = {
    ApplianceId.washer.id,
    ApplianceId.dishwasher.id,
  };

  /// Whether built-in appliance [id] is planned only while someone is
  /// home because the user said so ([attendedOnly]; off with
  /// [attendedRunsEnabled] off).
  bool attendedOn(String id) =>
      attendedRunsEnabled &&
      attendedChoices.contains(id) &&
      attendedOnly.contains(id);

  /// R8 #9: "Meld toch, op de tijd thuis": the phone's offset from UTC in
  /// minutes when the user chose it on the time-zone note. While the
  /// phone is in that zone the messages go out on the home clock; in any
  /// other zone they stop again (the default). JSON `notifyAbroadMin`.
  int? notifyAbroadOffsetMin;

  /// Questions the short start leaves to Today, each asked once at the
  /// moment it matters (product decision, 7 November 2026): which
  /// appliances ([askAppliances]), whether someone is home ([askHome]),
  /// and the notifications ([askNotify]). Until then the defaults hold.
  /// JSON `openAsks`, stored only while one is open: settings from before
  /// have none (the setup asked them).
  Set<String> openAsks;
  static const askAppliances = 'apparaten';
  static const askHome = 'thuis';
  static const askNotify = 'melding';

  /// R3-B (review 6, §25.5, product decision of 12 November 2026): "Heb je
  /// een thuisbatterij?" as a card on Today in the first week, only with
  /// panels, after the appliances card. The short start leaves it open.
  static const askBattery = 'batterij';

  /// Review 6, §2.2 (R6-D1): "Nee, geen meldingen" was tapped on Today's
  /// card. The question comes back once, after the first run that is
  /// marked as done; then never again.
  static const askNotifyRetry = 'melding_later';

  /// c5pkg2 (concurrentie p2-A, flag kBigUsersAsk): "Heb je een
  /// elektrische auto of een boiler?" on Today, from day 8 of use, after
  /// the timer question ([bigUsersAskDue], today/ask_cards.dart). The
  /// short start leaves it open; an older setup gets it once, only when
  /// no car or boiler is set ([migrateBigUsersAsk]).
  static const askBigUsers = 'groot';

  /// advies N7 (flag kAssumptionChips): the row "De app neemt aan:" with
  /// the panels' side, tilt and power under the day's card on Today, in
  /// the first week, until "Klopt" ([assumptionChipsDue] in
  /// ui/today/assumption_chips.dart). The short start leaves it open.
  static const askAssumptions = 'aannames';

  bool morningNotification;

  /// Kernflow B4: the message comes at the start moment ("Op het moment
  /// zelf"), JSON `notifyWhen: "moment"`. Only read through [notifyWhen].
  bool notifyMoment;

  /// Kernflow B4 (§4, §7.2): when the one message comes. Derived from the
  /// switches that already existed, so a setting from before reads as it
  /// was: only morning → morning, only evening → evening, both → both.
  NotifyWhen get notifyWhen => morningNotification && eveningNotification
      ? NotifyWhen.both
      : eveningNotification
          ? NotifyWhen.evening
          : notifyMoment && morningNotification
              ? NotifyWhen.moment
              : NotifyWhen.morning;

  /// Picks [w] (messages on). The moment rides on the morning switch and
  /// the start-moment message (background/scheduler/message_policy.dart).
  set notifyWhen(NotifyWhen w) {
    notifyWhenOff = null;
    morningNotification = w != NotifyWhen.evening;
    eveningNotification = w == NotifyWhen.evening || w == NotifyWhen.both;
    notifyMoment = w == NotifyWhen.moment;
    if (w == NotifyWhen.moment) {
      startNudge = true;
    } else if (startNudge == true) {
      // Review 9 #5 (R9B): "Startsein" has no switch of its own any more;
      // another moment ends it.
      startNudge = false;
    }
  }

  /// GROUP-P (angles 151, 158): the moment ([notifyWhen]) the user had
  /// when the messages were switched off ([messagesOff]). Switching them
  /// on again brings it back ([notifyWhenOn]) instead of the household's
  /// default; before, "'s avonds" or "Op het moment zelf" quietly became
  /// "'s ochtends". JSON `notifyWhenOff`, stored only while set.
  NotifyWhen? notifyWhenOff;

  /// The moment for messages switched on again: the user's own earlier
  /// choice ([notifyWhenOff]), else [defaultNotifyWhen].
  NotifyWhen get notifyWhenOn => notifyWhenOff ?? defaultNotifyWhen;

  /// The morning and evening messages off, the chosen moment remembered
  /// ([notifyWhenOff]).
  void messagesOff() {
    if (morningNotification || eveningNotification) {
      notifyWhenOff = notifyWhen;
    }
    morningNotification = false;
    eveningNotification = false;
  }

  /// Review 9 #5 (R9B): the two switches from before "Wanneer?" become
  /// the choice "Op het moment zelf", once (a second call changes
  /// nothing). "Startsein" (with panels, an appliance without a timer,
  /// the morning message only) and "Nu goedkoop" without panels beside
  /// another moment. The stored keys stay as they were (`startNudge`,
  /// `cheapNow`, `morningNotification`, `notifyWhen`), so an older
  /// version reads the same setup.
  /// Review 10 #18 (R10B): the newest migration step. Stored as
  /// `schema` in settings_v1; a setup without it is 0 (before any step).
  /// A new migration: raise this and add one step to [runMigrations].
  ///
  /// c5pkg2: step 2 opens the big-users question ([migrateBigUsersAsk]).
  static const kSettingsSchema = 2;

  /// The migration steps this setup has had ([kSettingsSchema] for a new
  /// one: it never needs the old steps).
  int settingsSchema = kSettingsSchema;

  /// Review 10 #18: each migration step once, in order, from
  /// [settingsSchema] on. True when a step ran (then [load] stores the
  /// result once). Old keys are never removed: an older version still
  /// reads the setup.
  bool runMigrations() {
    if (settingsSchema >= kSettingsSchema) return false;
    if (settingsSchema < 1) migrateOldMessageSwitches();
    if (settingsSchema < 2) migrateBigUsersAsk();
    settingsSchema = kSettingsSchema;
    return true;
  }

  /// c5pkg2 (concurrentie p2-A): an older setup gets the big-users
  /// question once, only when nothing is set yet: no car (nor a charger
  /// that picks its own hours) and no boiler. There is no "no" for the
  /// car, so a setup that has one set never sees it.
  void migrateBigUsersAsk() {
    if (offGrid != null) return;
    if (evPhases > 0 || evSelf || boiler != BoilerKind.none) return;
    openAsks.add(askBigUsers);
  }

  void migrateOldMessageSwitches() {
    if (notifyMoment && morningNotification) return;
    final noPanels = !hasPanels && offGrid == null;
    if (!noPanels &&
        startNudge == true &&
        hasNoTimerAppliance &&
        morningNotification &&
        !eveningNotification) {
      notifyWhen = NotifyWhen.moment;
    } else if (noPanels && cheapNowNotification) {
      notifyWhen = NotifyWhen.moment;
    }
  }

  /// Kernflow B4 (§4, with the [SIM]): the moment for someone who did
  /// not choose. Nobody home in the daytime and a timer that reaches 20
  /// hours: the evening before. Only appliances without a timer and
  /// someone home: the moment itself. Else the morning.
  NotifyWhen get defaultNotifyWhen {
    final apps = toAppliances();
    final noTimers =
        apps.isNotEmpty && apps.every((a) => a.timerKind == TimerKind.none);
    // a25fix6 (home-1): the week schedule's answer ([homeMostDays]; the
    // flat [someoneHome] without one), not the flag alone.
    final home = homeMostDays;
    if (noTimers) return home ? NotifyWhen.moment : NotifyWhen.morning;
    // Cycle 3, group Q (from group P's review): the chosen appliances'
    // own timers, every one that has a timer, not the washing machine's
    // reach ([timerMaxAheadHours]) whether it is chosen or not: with only
    // a dishwasher of 12 hours the evening before asked for a timer it
    // does not have. An appliance that only runs while someone is home
    // (the dryer) is not set from the evening before, so not counted.
    const reach = Duration(hours: kEveningDefaultMinTimerHours);
    final timed = [
      for (final a in apps)
        if (a.timerKind != TimerKind.none && !a.needsSomeoneHome) a
    ];
    if (!home &&
        timed.isNotEmpty &&
        timed.every((a) => (a.maxTimerAhead ?? Duration.zero) >= reach)) {
      return NotifyWhen.evening;
    }
    return NotifyWhen.morning;
  }

  int notifyHour;
  int notifyMinute;

  /// Evening heads-up about tomorrow, for people away during the day.
  bool eveningNotification;

  /// How many days a week a nudge may come (core/nudge_budget.dart).
  NudgeRhythm nudgeRhythm;

  /// "Even geen meldingen": the last day without messages ('yyyy-mm-dd',
  /// the roof's clock). Null or past: no pause. The widget keeps working.
  String? get quietUntil => rhythm.quietUntil;
  set quietUntil(String? v) => rhythm = rhythm.copyWith(quietUntil: v);

  /// Whether messages about [localDay] stay away ([quietUntil], or a day
  /// of the away period, [awayOn]).
  bool quietOn(DateTime localDay) => rhythm.quietOn(localDay);

  // r4-m1 (review 4, #42): "Ik ben weg van … tot …", an extension of "Even
  // geen meldingen". The first and last day away ('yyyy-mm-dd', the roof's
  // clock; both set or both null). On those days no message comes (also
  // [quietOn]), Today shows one calm line instead of the plan, the widget
  // and the week proposal are quiet; off-grid only the battery forecast
  // stays. Ends by itself after [awayUntil]. JSON `away`, only when set.
  String? get awayFrom => rhythm.awayFrom;
  set awayFrom(String? v) => rhythm = rhythm.copyWith(awayFrom: v);
  String? get awayUntil => rhythm.awayUntil;
  set awayUntil(String? v) => rhythm = rhythm.copyWith(awayUntil: v);

  /// Whether [localDay] lies in the away period.
  bool awayOn(DateTime localDay) => rhythm.awayOn(localDay);

  /// u1plan (C18): whether a plan for [localDay] may start runs in the
  /// next day's daytime (hourly prices, `nextDaytime`): not when that
  /// next day lies in the away period, where nobody empties the machine.
  /// One rule for the price card, the hourly plan and the cheap-run list.
  bool planIntoNextDay(DateTime localDay) =>
      !awayOn(DateTime(localDay.year, localDay.month, localDay.day + 1));

  /// u1plan (dim 24): the last day of a pause of [days] days from
  /// [localToday] on, today included. The stored day is inclusive
  /// ([awayOn], [quietOn]), so "3 dagen" from Friday ends on Sunday, not
  /// Monday (that was 4 days, "1 week" 8 and "2 weken" 15).
  static DateTime pauseLastDay(DateTime localToday, int days) => DateTime(
      localToday.year,
      localToday.month,
      localToday.day + (days < 1 ? 1 : days) - 1);

  /// The away period while it is still to come or running on
  /// [localToday], else null (past: ended by itself).
  ({DateTime from, DateTime until})? awayPeriod(DateTime localToday) =>
      rhythm.awayPeriod(localToday);

  /// The pause's last day while it still holds on [localToday], else null.
  DateTime? quietLastDay(DateTime localToday) =>
      rhythm.quietLastDay(localToday);

  /// When the evening heads-up comes (local time), 21:00 by default.
  int eveningHour;
  int eveningMinute;
  static const eveningEarliestHour = 16;

  /// Zonwekker: hour (local) the user usually comes home; the planner then
  /// lets the last appliance finish just before this. null = off.
  int? get homecomingHour => rhythm.homecomingHour;
  set homecomingHour(int? v) => rhythm = rhythm.copyWith(homecomingHour: v);

  // r4-m1 (review 4, #34): a week schedule, only in Settings. Seven
  // entries, Monday first: [homeAllDay], [awayNoHour] ("weg, wisselt"),
  // or the hour someone is home again ("weg, thuis vanaf 17:00"). Null
  // (the default, and every setting from before): each day follows
  // [someoneHome] and [homecomingHour], so nothing changes. JSON
  // `weekHome`, only when set. The getter gives a copy to change and set
  // back; the value itself is never changed in place.
  List<int>? get weekHome =>
      rhythm.weekHome == null ? null : List.of(rhythm.weekHome!);
  set weekHome(List<int>? v) => rhythm = rhythm.copyWith(weekHome: v);
  static const homeAllDay = HomeRhythm.homeAllDay;
  static const awayNoHour = HomeRhythm.awayNoHour;

  /// The entry of one day as it holds without a schedule.
  int get usualDayHome => rhythm.usualDayHome;

  /// The schedule's entry for [localDay] (the usual answer without one).
  int dayHome(DateTime localDay) => rhythm.dayHome(localDay);

  /// Whether someone is home in the daytime on [localDay].
  bool homeOn(DateTime localDay) => rhythm.homeOn(localDay);

  /// The hour someone comes home on [localDay], or null (home all day, or
  /// the time varies).
  int? homecomingOn(DateTime localDay) => rhythm.homecomingOn(localDay);

  /// r5-a (review 5, §2.6): whether someone is home in the daytime on
  /// most days of the week (four or more); the one answer for what is
  /// judged per season, not per day ([PlanContext.sunShares], the winter
  /// card).
  bool get homeMostDays => rhythm.homeMostDays;

  /// Whether some day of the week is away in the daytime.
  bool get awaySomeDay => rhythm.awaySomeDay;

  /// Correction factor, nudged by "Klopte de voorspelling van gisteren?".
  /// 0.6..1.2, on top of the factor from last year's yield.
  double calibration;

  /// The day ('yyyy-mm-dd') that question was last answered: once a day.
  String? calibrationAnsweredDay;

  /// What the entered day yields teach (actual ÷ expected,
  /// data/yield_log.dart [learnedYieldFactor]), on top of the factor from
  /// last year's yield. Replaces [calibration] while it counts. Null: too
  /// few days yet.
  double? yieldFactor;

  /// The [baselineFingerprint] [yieldFactor] was learned for: another roof
  /// or yearly yield, and it no longer counts.
  String? yieldFactorFor;

  /// On how many days [yieldFactor] rests (for the text).
  int yieldFactorDays;

  /// "Leren van je omvormer" (data/device_yield.dart): this phone may make
  /// whole days' yields of a linked device's counter and learn from them.
  /// Off until the user turns it on. JSON `learnFromDevice`, only when true.
  bool learnFromDevice = false;

  /// The learned [yieldFactor] when it is for this roof, else null.
  /// update 4 (a50 #35): never off-grid. There the inverter throttles the
  /// roof once the battery is full, so the day's yield is what the house
  /// took, not what the roof could give: it taught a forecast up to 30 %
  /// too low.
  double? get activeYieldFactor =>
      yieldFactor != null &&
              yieldFactorFor == baselineFingerprint &&
              !yieldThrottled
          ? yieldFactor
          : null;

  /// The day's yield says what the house could use, not what the roof can
  /// give: off-grid, or with a feed-in limit below half of the roof's power
  /// (own choice; a higher limit cuts little of a day). Such days, and
  /// answers about them, must not teach the forecast a weaker roof.
  bool get yieldThrottled {
    if (offGrid != null) return true;
    final limit = exportLimitW;
    return limit != null &&
        limit < 500 * _pvSystem(calibration: 1.0).ratedAcKw;
  }

  /// How many times a week an appliance runs, as the user set it on the
  /// week card (core/habits.dart). Missing: learned, or the default. 0: no
  /// proposal for it.
  Map<String, int> runsPerWeek;

  Settings({
    this.language = AppLanguage.nl,
    this.country = Country.nl,
    this.appTheme = AppTheme.system,
    required this.placeName,
    required this.lat,
    required this.lon,
    this.placeCc,
    this.placeTz,
    String? placeAdm,
    this.placeRegion,
    this.placeArea,
    this.panels = 10,
    this.wpPerPanel = defaultWpPerPanel,
    this.azimuthDeg = 180,
    this.twoSided = false,
    this.azimuth2Deg,
    this.panelsSide2,
    this.roofParts,
    this.tiltDeg = defaultTiltDeg,
    this.plugInSolar = false,
    this.plugInWatts,
    this.legacyNetting = false,
    this.guessedPanels,
    this.ownTariff,
    this.nettingSaid,
    this.offGrid,
    this.dynamicContract = false,
    this.allInFormula,
    this.tibberHomeId,
    this.homePriceFrom,
    this.exportedKwhLastYear,
    this.hasPanels = true,
    this.contract,
    this.contractSince,
    this.habit,
    this.dkGridId,
    this.dkGridName,
    this.dkGridZone,
    this.dkGridTariff,
    this.cheapNowNotification = false,
    this.weekMessage = false,
    this.priceAlert = false,
    this.priceAlertBelow,
    this.priceAlertCurrency,
    this.startNudge,
    this.shadeUntilMin,
    this.shadeFromMin,
    this.shadeUntilOn,
    this.shadeFromOn,
    double? yearlyKwh,
    double? yearlyKwhKwp,
    List<double>? yearlyKwhAt,
    this.battery = BatteryKind.none,
    this.homeBatteryKwh,
    this.homeBatteryUsablePct = defaultHomeBatteryUsablePct,
    this.homeBatteryKw = defaultHomeBatteryKw,
    bool? homeBatteryKwSet,
    this.homeBatteryRoundTripPct,
    this.homeBatteryLevelPct,
    this.homeBatteryLevelAtUtc,
    this.plugBatteryKwh,
    this.plugBatteryKw = defaultPlugBatteryKw,
    this.inverterKw,
    this.baseLoadW,
    this.eveningLoadW,
    this.exportLimitW,
    this.deNewSystem,
    this.deFrom2027 = false,
    this.gridCheapBlocks = const [],
    this.gridFeeId,
    this.powerLimitKw,
    this.boilerKw,
    this.boilerHours,
    bool someoneHome = true,
    Set<String>? applianceIds,
    List<CustomAppliance>? customAppliances,
    this.evPhases = 0,
    this.evHome = EvHome.daily,
    this.evMaxAmps = 16,
    this.evMinAmps = kEvMinAmps,
    this.evSelf = false,
    this.exportHourly = false,
    this.evReadyHour = defaultEvReadyHour,
    this.evReadyMinute = 0,
    this.evKwh,
    this.ev2Phases = 0,
    this.ev2MaxAmps = 16,
    this.ev2Home = EvHome.daily,
    this.boiler = BoilerKind.none,
    TimerKind washerTimerKind = TimerKind.readyIn,
    int timerMaxAheadHours = 12,
    TimerKind? dishwasherTimerKind,
    int? dishwasherMaxAheadHours,
    TimerKind dryerTimerKind = TimerKind.readyIn,
    int dryerMaxAheadHours = 12,
    bool dryerSameAsWasher = false,
    int washerTimerStepMinutes = defaultTimerStepMinutes,
    int? dishwasherTimerStepMinutes,
    int dryerTimerStepMinutes = defaultTimerStepMinutes,
    int? washerProgramMinutes,
    int? dishwasherProgramMinutes,
    int? dryerProgramMinutes,
    double? washerRunKwh,
    double? dishwasherRunKwh,
    double? dryerRunKwh,
    this.heatPumpKw,
    this.heatPumpNone = false,
    bool quietHours = false,
    int quietFromHour = defaultQuietFromHour,
    int quietToHour = defaultQuietToHour,
    this.timersConfirmed = true,
    this.timerReachConfirmed = true,
    Set<String>? timerUnknownIds,
    Set<String>? attendedOnly,
    Set<String>? awayAllowed,
    Set<String>? smallDevices,
    this.dryerMayRunAway = false,
    this.outages = const [],
    Map<String, int>? readyBy,
    this.notifyAbroadOffsetMin,
    Set<String>? openAsks,
    this.morningNotification = true,
    this.notifyMoment = false,
    this.notifyWhenOff,
    this.notifyHour = 7,
    this.notifyMinute = 30,
    this.eveningNotification = false,
    this.nudgeRhythm = NudgeRhythm.some,
    String? quietUntil,
    this.eveningHour = 21,
    this.eveningMinute = 0,
    int? homecomingHour,
    List<int>? weekHome,
    String? awayFrom,
    String? awayUntil,
    this.calibration = 1.0,
    this.calibrationAnsweredDay,
    this.yieldFactor,
    this.yieldFactorFor,
    this.yieldFactorDays = 0,
    Map<String, int>? runsPerWeek,
    this.lastCustomApplianceNo = 0,
  })  : _homeBatteryKwSet = homeBatteryKwSet ?? false,
        _yearlyKwh = yearlyKwh,
        _yearlyKwhKwp = yearlyKwh == null ? null : yearlyKwhKwp,
        _yearlyKwhAt = yearlyKwh == null ? null : yearlyKwhAt,
        // update 4 (a50 #29): the region table wins over a stored one: it
        // had Queanbeyan in the ACT, Echuca and Goondiwindi in NSW and
        // Fort Smith (NWT) in Alberta. Stored again on the next save.
        placeAdm = worldRegionOf(placeCc, placeName, placeArea) ?? placeAdm,
        runsPerWeek = runsPerWeek ?? {},
        openAsks = openAsks ?? {},
        timerUnknownIds = timerUnknownIds ?? {},
        awayAllowed = {
          for (final id in awayAllowed ?? const <String>{})
            if (awayChoices.contains(id)) id
        },
        attendedOnly = {
          for (final id in attendedOnly ?? const <String>{})
            if (attendedChoices.contains(id)) id,
        },
        smallDevices = {
          for (final id in smallDevices ?? const <String>{})
            if (SmallDevice.byId(id) != null) id,
        },
        readyBy = readyBy ?? {},
        applianceIds = applianceIds ?? ApplianceSpec.defaultSelection(),
        customAppliances = customAppliances ?? [],
        rhythm = HomeRhythm(
          someoneHome: someoneHome,
          homecomingHour: homecomingHour,
          weekHome: weekHome,
          awayFrom: awayFrom,
          awayUntil: awayUntil,
          quietUntil: quietUntil,
          quietHours: quietHours,
          quietFromHour: quietFromHour,
          quietToHour: quietToHour,
        ),
        applianceSettings = {
          ApplianceId.washer: ApplianceSettings(
            programMinutes: washerProgramMinutes ??
                Appliance.washer.programDuration.inMinutes,
            timerKind: washerTimerKind,
            maxAheadHours: timerMaxAheadHours,
            timerStepMinutes: washerTimerStepMinutes,
            runKwh: washerRunKwh,
          ),
          ApplianceId.dishwasher: ApplianceSettings(
            programMinutes: dishwasherProgramMinutes ??
                Appliance.dishwasher.programDuration.inMinutes,
            timerKind: dishwasherTimerKind,
            maxAheadHours: dishwasherMaxAheadHours,
            timerStepMinutes: dishwasherTimerStepMinutes,
            runKwh: dishwasherRunKwh,
          ),
          ApplianceId.dryer: ApplianceSettings(
            programMinutes:
                dryerProgramMinutes ?? Appliance.dryer.programDuration.inMinutes,
            timerKind: dryerTimerKind,
            maxAheadHours: dryerMaxAheadHours,
            timerStepMinutes: dryerTimerStepMinutes,
            runKwh: dryerRunKwh,
            sameAsWasher: dryerSameAsWasher,
          ),
        };

  /// A fresh id for a new own appliance.
  /// A new id that was never used before: the sun log keeps the days of a
  /// removed appliance under its id, so a new one with the same id would
  /// inherit its tick and its kWh (review of 25 October 2026).
  String newCustomApplianceId() {
    var n = lastCustomApplianceNo;
    for (final c in customAppliances) {
      final k = int.tryParse(c.id.substring(CustomAppliance.idPrefix.length));
      if (k != null && k > n) n = k;
    }
    lastCustomApplianceNo = n + 1;
    return '${CustomAppliance.idPrefix}${n + 1}';
  }

  /// The highest number ever given to an own appliance ([newCustomApplianceId]).
  int lastCustomApplianceNo;

  /// Remembers a removed appliance's number, also for settings from before
  /// [lastCustomApplianceNo] existed.
  void retireCustomApplianceId(String id) {
    final k = int.tryParse(id.substring(CustomAppliance.idPrefix.length));
    if (k != null && k > lastCustomApplianceNo) lastCustomApplianceNo = k;
  }

  /// True when the extended roof setup is in use.
  bool get hasRoofParts => roofParts?.isNotEmpty ?? false;

  /// True when plug-in panels lie next to the roof ([RoofPart.plugIn]).
  bool get hasPlugInParts =>
      hasRoofParts && roofParts!.any((p) => p.plugIn);

  /// The direction of the sun at noon here: south (180) north of the
  /// equator, north (0) south of it. Where a new roof part or plug-in set
  /// faces until the user says otherwise.
  double get equatorAzimuthDeg => lat < 0 ? 0 : 180;

  /// Adds a set of plug-in panels next to the roof: the roof becomes the
  /// extended setup (as it is), with two upright panels facing the sun.
  void addPlugInPart() {
    if (hasPlugInParts) return;
    final parts = currentRoofParts();
    if (parts.length >= maxRoofParts) return;
    // [twoSided] stays: the parts count, and taking the plug-in panels
    // away again restores the same roof (and its yardstick).
    roofParts = [...parts, RoofPart.newPlugIn(equatorAzimuthDeg)];
  }

  /// Takes the plug-in panels away again. When the roof that is left is
  /// the simple setup, that setup returns.
  void removePlugInParts() {
    if (!hasRoofParts) return;
    final rest = [for (final p in roofParts!) if (!p.plugIn) p];
    roofParts = rest.isEmpty ||
            rest.join(',') == _simpleRoofParts().join(',')
        ? null
        : rest;
  }

  /// All panels on the roof, in either setup.
  int get totalPanels => hasRoofParts
      ? roofParts!.fold(0, (sum, p) => sum + p.panels)
      : panels;

  double get totalKwp => totalPanels * wpPerPanel / 1000.0;

  /// The roof as parts: the extended setup, or the simple one written out
  /// (one side, or two). Where the extended setup starts from.
  List<RoofPart> currentRoofParts() =>
      hasRoofParts ? List.of(roofParts!) : _simpleRoofParts();

  /// [twoSides]: written out as if [twoSided] were that (null = as set).
  List<RoofPart> _simpleRoofParts({bool? twoSides}) {
    if ((twoSides ?? twoSided) && side2Panels > 0) {
      return [
        RoofPart(
            azimuthDeg: azimuthDeg,
            tiltDeg: tiltDeg,
            panels: panels - side2Panels),
        RoofPart(
            azimuthDeg: side2AzimuthDeg, tiltDeg: tiltDeg, panels: side2Panels),
      ];
    }
    return [RoofPart(azimuthDeg: azimuthDeg, tiltDeg: tiltDeg, panels: panels)];
  }

  /// The second side's direction: opposite the first unless the user chose
  /// another (never the first side's own direction).
  double get side2AzimuthDeg => side2Azimuth(azimuthDeg, azimuth2Deg);

  /// Panels on the second side: at least one on each side, half by default
  /// (rounded down). 0 when there are too few panels for two sides.
  int get side2Panels => side2PanelCount(panels, panelsSide2);

  /// The rules behind [side2AzimuthDeg] and [side2Panels], also for the
  /// onboarding before any settings exist.
  static double side2Azimuth(double azimuthDeg, double? azimuth2Deg) =>
      azimuth2Deg == null || azimuth2Deg == azimuthDeg
          ? (azimuthDeg + 180) % 360
          : azimuth2Deg;

  static int side2PanelCount(int panels, int? panelsSide2) =>
      panels < 2 ? 0 : (panelsSide2 ?? panels ~/ 2).clamp(1, panels - 1);

  /// True when the panels really lie on two sides.
  bool get hasTwoSides => twoSided && side2Panels > 0;

  /// The zonwekker anchor for a given local day, as a UTC instant.
  /// Only for people who are away in the daytime: someone at home can
  /// empty the machine any time.
  DateTime? anchorEndUtcFor(DateTime localDay) {
    // r4-m1: the day's entry of the week schedule.
    final h = homecomingOn(localDay);
    if (h == null) return null;
    return placeDateUtc(localDay.year, localDay.month, localDay.day, h);
  }

  /// The latest time of day (minutes) the timers are taken to be set on a
  /// day nobody is home, and the usual time of leaving.
  static const kSetByMinute = 8 * 60;

  /// About when the timers of [localDay] are set when nobody is home that
  /// day: the time of the morning message, 08:00 at the latest. Null with
  /// someone home: then a timer can be set at any time.
  DateTime? timersSetUtcFor(DateTime localDay) {
    if (homeOn(localDay)) return null;
    final m = min(notifyHour * 60 + notifyMinute, kSetByMinute);
    return placeDateUtc(
        localDay.year, localDay.month, localDay.day, m ~/ 60, m % 60);
  }

  /// What the forecast model expects of this roof in a typical year, kWh
  /// ([typicalYearKwh]: the model itself over a PVGIS-fitted typical year,
  /// so direction, tilt, both sides and a plug-in limit count as in the
  /// forecasts). Without any calibration.
  ///
  /// Update 2 (u2money, D22): of the panels the entered yields measure
  /// ([yieldYardstick]): a roof with a balcony set next to it is the roof
  /// alone, as its inverter app counts it.
  double expectedYearlyKwh() =>
      typicalYearKwh(yieldYardstick(1.0), lat, lon);

  /// Update 2 (u2money, D22): the panels the yields the user enters
  /// measure, with [calibration]: the forecasts' own system
  /// ([toPvSystem]), but a roof with plug-in panels next to it (a balcony
  /// set on its own micro-inverter) without those: the texts ask for the
  /// figure of the inverter app ([S.jaarOpbrengst], the day yield), which
  /// leaves the set out. One yardstick for the yearly factor, the frozen
  /// daily yardstick of the watchdog and the learned factor
  /// (background/scheduler/common.dart frozenYardstick).
  PvSystem yieldYardstick(double calibration) {
    final all = _pvSystem(calibration: calibration);
    if (!hasPlugInParts) return all;
    final roof = [for (final p in all.planes) if (!p.plugIn) p];
    if (roof.isEmpty) return all;
    return PvSystem(
      planes: roof,
      calibration: calibration,
      inverterLimitKw: all.inverterLimitKw,
      systemEfficiency: all.systemEfficiency,
      shade: all.shade,
    );
  }

  /// Calibration from last year's yield, with on top what the entered day
  /// yields teach ([activeYieldFactor]) or else the user's daily answers
  /// ([calibration]), clamped as in the product plan. Last year's yield
  /// over what the model expects: a roof that really gives 10% less than
  /// the model gets forecasts 10% lower.
  ///
  /// Never counted twice: the learned factor is measured against forecasts
  /// that already carry the yearly factor ([yearlyFactor], the watchdog's
  /// yardstick), so it is only what is left over after it.
  ///
  /// GROUP-X (angle 231): the daily answers as they count on [today]
  /// ([answerCalibration]).
  double computedCalibration({DateTime? today}) {
    final extra = activeYieldFactor ?? answerCalibration(today: today);
    // The clamped yearly factor: the one the learned factor was measured
    // against.
    return (yearlyFactor() * extra).clamp(0.6, 1.2);
  }

  /// GROUP-X (angle 231): the answers count in full for this many days
  /// after the last one (the window the entered day yields are learned
  /// over, data/yield_log.dart), then half of what is left every
  /// [answerHalfLifeDays] (the same half-life as there).
  static const answerKeepDays = 60;
  static const answerHalfLifeDays = 30;

  /// GROUP-X (angle 231): what the answers to "Klopte gisteren?" count
  /// for on [today] (the place's date; now by default): [calibration],
  /// and once the last answer is more than [answerKeepDays] days old, a
  /// fading part of it, back towards 1.0.
  ///
  /// Why: the answers only ever moved by an answer. Three times "Te
  /// zonnig voorspeld" in a grey November (low sun, a shadow that is gone
  /// in spring) kept every forecast 14 % lower all summer, unseen, unless
  /// the user answered the other way as often; a user who stopped
  /// answering never got it back. The entered day yields already forget
  /// after 60 days. A fresh answer (also "Klopte") makes it count in full
  /// again. Without a known day of the last answer it stays as it is.
  double answerCalibration({DateTime? today}) {
    if (!answerFadeEnabled) return calibration;
    final c = calibration.clamp(0.6, 1.2).toDouble();
    final last = DateTime.tryParse(calibrationAnsweredDay ?? '');
    if (last == null || c == 1.0) return c;
    final t = today ?? placeNow();
    // Whole calendar days, also over a summer-time switch.
    final age = DateTime.utc(t.year, t.month, t.day)
        .difference(DateTime.utc(last.year, last.month, last.day))
        .inDays;
    // An answer day in the future (a clock that was wrong, a moved
    // file): not a correction that never fades.
    if (age < 0) return 1.0;
    if (age <= answerKeepDays) return c;
    return 1 +
        (c - 1) * pow(0.5, (age - answerKeepDays) / answerHalfLifeDays);
  }

  /// Last year's yield over what the model expects, or null without one.
  double? _yearRatio() {
    final y = yearlyKwh;
    if (y == null || y <= 0 || !yearlyKwhForThesePanels) return null;
    final expected = expectedYearlyKwh();
    if (expected <= 0) return null;
    return y / expected;
  }

  PvSystem toPvSystem() => _pvSystem(calibration: computedCalibration());

  PvSystem _pvSystem({required double calibration}) {
    final kwpPerPanel = wpPerPanel / 1000.0;
    final planes = hasRoofParts
        ? [
            for (final p in roofParts!)
              RoofPlane(
                  azimuthDeg: p.azimuthDeg,
                  tiltDeg: p.tiltDeg,
                  kwp: p.panels * kwpPerPanel,
                  plugIn: p.plugIn),
          ]
        : hasTwoSides
        ? [
            RoofPlane(
                azimuthDeg: azimuthDeg,
                tiltDeg: tiltDeg,
                kwp: (panels - side2Panels) * kwpPerPanel),
            RoofPlane(
                azimuthDeg: side2AzimuthDeg,
                tiltDeg: tiltDeg,
                kwp: side2Panels * kwpPerPanel),
          ]
        : [RoofPlane(azimuthDeg: azimuthDeg, tiltDeg: tiltDeg, kwp: totalKwp)];
    return PvSystem(
      planes: planes,
      calibration: calibration,
      // R3-B (§25.7): the inverter's own limit when the user gave it.
      // u2plan (D72): not off-grid, where the grid inverter's field is
      // hidden ("off-grid has its own inverter") and a stale value would
      // clip every forecast unseen.
      inverterLimitKw: plugInSolar
          ? plugInCapWatts / 1000
          : (offGrid == null ? inverterKw : null),
      // Plug-in panels next to a roof: the limit counts for them alone,
      // all together (one limit per household).
      plugInLimitKw: hasPlugInParts ? plugInCapWatts / 1000 : null,
      shade: roofShade,
    );
  }

  /// The chosen appliances as the planner gets them: the built-in ones in
  /// their order (core/appliance_spec.dart), each with the user's own
  /// answers over its defaults, then the own ones. No side effects (review
  /// 5, §8.2): what else the plans need from the settings is in
  /// [planContext].
  /// u2plan (D14): each with the timer it can really use
  /// ([Appliance.withUsableTimer]), decided here once for every plan,
  /// message, widget and "Waarom?" text.
  List<Appliance> toAppliances() => [
        for (final a in ApplianceId.values)
          if (applianceIds.contains(a.id))
            _withReadyBy(
                _attendedNeedsTimer(_builtInAppliance(a).withUsableTimer())),
        for (final c in customAppliances)
          _withReadyBy(c.toAppliance().withUsableTimer()),
      ];

  /// A-15 ([readyByEnabled]): [a] with its own end time ([readyBy]).
  Appliance _withReadyBy(Appliance a) {
    final m = readyBy[a.id];
    if (!readyByEnabled || m == null) return a;
    return a.copyWith(readyBy: Duration(minutes: m));
  }

  /// What the plans, the sun log and the price advice need from these
  /// settings besides the roof and the appliances ([PlanContext], review
  /// 5, §8.2): the heat pump's daytime load on the town's clock now
  /// ([heatingLoadKwOn]), the kWh per run the user entered (r4-b2), the
  /// dryer's program, what the panels can give each run ([PlanContext.sunShares]) and
  /// the kWh of own appliances. Made fresh on each call, without side
  /// effects: another [Settings] object (a housemate's settings, a
  /// phone-move file) changes nothing for these.
  PlanContext planContext({List<Appliance>? appliances}) {
    final base = PlanContext(
      // r4-m2 (#35): for every surplus the plans use ([baseLoadKw]).
      // R3-B (§25.7): with the user's own base load ([houseDeltaKw]).
      heatingLoadKw: extraLoadKwOn(placeNow()),
      houseDeltaKw: houseDeltaKw,
      runKwhOverrides: {
        Appliance.washer.id: ?washerRunKwh,
        Appliance.dishwasher.id: ?dishwasherRunKwh,
        Appliance.dryer.id: ?dryerRunKwh,
      },
      dryerMinutes: dryerProgramMinutes,
      ownKwh: {
        for (final c in customAppliances)
          c.id: ownApplianceRunKwh(
              watt: c.watt,
              minutes: c.minutes,
              heavyAtStart: c.heavyAtStart,
              heavyMinutes: c.heavyPart),
      },
    );
    return base.withSunShares(_sunShares(appliances ?? toAppliances(), base));
  }

  /// Fixer 16: "Alleen als er iemand thuis is" ([attendedOnly]) is for a
  /// machine with a timer; Settings hides the switch without a usable one
  /// (setup_fields.dart). A machine switched on by hand is not held to it
  /// then: the hidden switch can no longer change the plan.
  static Appliance _attendedNeedsTimer(Appliance a) =>
      a.needsSomeoneHome &&
              a.timerKind == TimerKind.none &&
              attendedChoices.contains(a.id)
          ? a.copyWith(needsSomeoneHome: false)
          : a;

  /// The built-in appliance [a] as the planner gets it: its defaults
  /// ([ApplianceSpec.defaults]) with the user's own answers. A new
  /// built-in appliance gets its case here (the compiler asks for it).
  Appliance _builtInAppliance(ApplianceId a) => switch (a) {
        ApplianceId.washer => Appliance(
            id: a.id,
            peakKw: Appliance.washer.peakKw,
            programDuration: Duration(minutes: washerProgramMinutes),
            peakDuration: Appliance.washer.peakDuration,
            timerKind: washerTimerKind,
            maxTimerAhead: Duration(hours: timerMaxAheadHours),
            timerStep: Duration(minutes: washerTimerStepMinutes),
            runKwh: washerRunKwh,
            // c5pkg6 (p3-A): "Alleen als er iemand thuis is".
            needsSomeoneHome: attendedOn(a.id),
          ),
        ApplianceId.dishwasher => Appliance(
            id: a.id,
            peakKw: Appliance.dishwasher.peakKw,
            programDuration: Duration(minutes: dishwasherProgramMinutes),
            peakDuration: Appliance.dishwasher.peakDuration,
            timerKind: dishwasherTimerKind ?? washerTimerKind,
            maxTimerAhead: Duration(
                hours: dishwasherMaxAheadHours ?? timerMaxAheadHours),
            timerStep: Duration(minutes: dishwasherTimerStep),
            runKwh: dishwasherRunKwh,
            // c5pkg6 (p3-A): "Alleen als er iemand thuis is".
            needsSomeoneHome: attendedOn(a.id),
          ),
        ApplianceId.dryer => _dryer(),
      };

  Appliance _dryer() {
    final same =
        dryerSameAsWasher && applianceIds.contains(ApplianceId.washer.id);
    return Appliance(
      id: ApplianceId.dryer.id,
      // It heats its whole program: the kWh entered spread over it.
      // GROUP-L (angle 120): without a number of the user's own, the
      // label's kWh with [dryerLabelKwhEnabled] ([condenserDryerKwh]).
      // u2plan (D87): the user's own kWh is capped like the label's
      // ([kDryerMaxElementKw]): 3.5 kWh over 60 minutes is not a 3.5 kW
      // element (off-grid skipped it on a 3 kW inverter every day).
      peakKw: dryerProgramMinutes <= 0 ||
              (dryerRunKwh == null && !dryerLabelKwhEnabled)
          ? Appliance.dryer.peakKw
          : dryerPeakKw(dryerRunKwh ?? condenserDryerKwh(dryerProgramMinutes),
              dryerProgramMinutes),
      programDuration: Duration(minutes: dryerProgramMinutes),
      // The dryer heats for its whole run.
      peakDuration: Duration(minutes: dryerProgramMinutes),
      needsSomeoneHome: dryerAttended(same ? washerTimerKind : dryerTimerKind),
      timerKind: same ? washerTimerKind : dryerTimerKind,
      maxTimerAhead:
          Duration(hours: same ? timerMaxAheadHours : dryerMaxAheadHours),
      timerStep: Duration(minutes: dryerTimerStep),
    );
  }

  /// What the panels can give each run at most ([PlanContext.sunShares],
  /// for the sun log's kWh and money): their full power after losses and
  /// the inverter ([PvSystem.ratedAcKw]), minus the house's base load
  /// (with the heat pump of [ctx]). Not off-grid or with a battery (a
  /// battery can give the rest of the heating), and not without panels (no
  /// sun log).
  Map<String, double> _sunShares(List<Appliance> appliances, PlanContext ctx) {
    final out = <String, double>{};
    // R3-B (review 6, §1.45): a plug-in battery does not give the heating
    // power; only a home battery lifts the cap.
    if (!hasPanels || offGrid != null || battery.hasHome) {
      return out;
    }
    // r5-a (review 5, §2.6): the week schedule's usual answer.
    final avail = _pvSystem(calibration: 1.0).ratedAcKw -
        ctx.baseLoadKwFor(someoneHome: homeMostDays);
    for (final a in appliances) {
      final share = sunShareOf(
          kwh: ctx.runKwh(a.id),
          peakKw: a.peakKw,
          peak: a.peakDuration,
          program: a.programDuration,
          availKw: avail);
      if (share < 1) out[a.id] = share;
    }
    return out;
  }

  /// Logic cycle 2, round 2: top-level keys of `settings_v1` this version
  /// does not know (not in data/settings_registry.dart), as read. A newer
  /// version wrote them; after a step back (a TestFlight build, a phone
  /// set up from a newer copy) this version writes them back unchanged,
  /// so going forward again finds them. Without this the first save of
  /// the older version wiped every newer setting.
  Map<String, Object?> unknownKeys = const {};

  /// The format version read ('v'), at least 1; written back unchanged.
  int formatVersion = 1;

  Map<String, dynamic> toJson() => {
        ...unknownKeys,
        // r4-b2 (review 4, #16): the format's version, for a future
        // change that older readers cannot take. Readers ignore it now,
        // but keep a higher number they read, so an older version never
        // lowers the version of data a newer one wrote.
        'v': formatVersion,
        // Review 10 #18: the migration steps done ([runMigrations]).
        'schema': settingsSchema,
        'language': language.name,
        'country': country.name,
        'appTheme': appTheme.name,
        'placeName': placeName,
        'lat': lat,
        'lon': lon,
        if (placeCc != null) 'placeCc': placeCc,
        if (placeTz != null) 'placeTz': placeTz,
        if (placeAdm != null) 'placeAdm': placeAdm,
        if (placeRegion != null) 'placeRegion': placeRegion!.name,
        if (placeArea != null) 'placeArea': placeArea,
        'panels': panels,
        'wpPerPanel': wpPerPanel,
        'azimuthDeg': azimuthDeg,
        'twoSided': twoSided,
        'azimuth2Deg': azimuth2Deg,
        'panelsSide2': panelsSide2,
        'roofParts': roofParts?.map((p) => p.toJson()).toList(),
        'tiltDeg': tiltDeg,
        'plugInSolar': plugInSolar,
        if (plugInWatts != null) 'plugInWatts': plugInWatts,
        'legacyNetting': legacyNetting,
        if (guessedPanels != null) 'guessedPanels': guessedPanels,
        if (ownTariff != null) 'ownTariff': ownTariff!.toJson(),
        if (priceChange != null) 'priceChange': priceChange!.toJson(),
        if (priceHistory.isNotEmpty)
          'priceHistory': [for (final c in priceHistory) c.toJson()],
        // Cluster epsilon (E19): only when set.
        if (contractEnd case final d?) 'contractEnd': isoDay(d),
        if (specialWindow != null) 'specialWindow': specialWindow!.toJson(),
        if (nettingSaid != null) 'nettingSaid': nettingSaid,
        if (countryAnswers.isNotEmpty)
          'countryAnswers': {
            for (final e in countryAnswers.entries)
              e.key: {'a': e.value.answer, 'd': e.value.day},
          },
        if (offGrid != null) 'offGrid': offGrid!.toJson(),
        if (dynamicContract) 'dynamicContract': true,
        if (exportHourly) 'exportHourly': true,
        if (allInFormula != null) 'allIn': allInFormula!.toJson(),
        if (tibberHomeId != null) 'tibberHome': tibberHomeId,
        if (homePriceFrom != null) 'homePrice': homePriceFrom,
        if (exportedKwhLastYear != null) 'exportedKwh': exportedKwhLastYear,
        if (!hasPanels) 'noPanels': true,
        if (contract != null) 'priceContract': contract!.toJson(),
        if (contractSince != null) 'contractSince': contractSince,
        // Core batch (P053-2): the wash habit is off for 1.0 (owner,
        // internal notes): not written, so no file carries it on.
        if (dkGridId != null)
          'dkGrid': {
            'id': dkGridId,
            if (dkGridName != null) 'name': dkGridName,
            if (dkGridZone != null) 'zone': dkGridZone,
          },
        if (cheapNowNotification) 'cheapNow': true,
        if (weekMessage) 'weekMessage': true,
        if (priceAlert)
          'priceAlert': {
            if (priceAlertBelow != null) 'below': priceAlertBelow,
            if (priceAlertCurrency != null) 'c': priceAlertCurrency,
          },
        if (startNudge != null) 'startNudge': startNudge,
        if (snowDays.isNotEmpty) 'snowDays': (snowDays.toList()..sort()),
        if (frozenWorth.isNotEmpty)
          'frozenWorth': {
            for (final e in frozenWorth.entries)
              '${e.key}': [e.value.perKwh, e.value.currency]
          },
        if (roofShade != null)
          'shade': {
            if (shadeUntilMin != null) 'until': shadeUntilMin,
            if (shadeFromMin != null) 'from': shadeFromMin,
            if (shadeUntilMin != null && shadeUntilOn != null)
              'untilOn': shadeUntilOn,
            if (shadeFromMin != null && shadeFromOn != null)
              'fromOn': shadeFromOn,
          },
        'yearlyKwh': yearlyKwh,
        if (yearlyKwhKwp != null) 'yearlyKwhKwp': yearlyKwhKwp,
        if (yearlyKwhAt != null) 'yearlyKwhAt': yearlyKwhAt,
        'battery': battery.name,
        // 7.4.1: also without the size ("Weet ik niet"), when the
        // usable part, the power or the round trip was set: those stay.
        if (homeBatteryKwh != null ||
            homeBatteryUsablePct != defaultHomeBatteryUsablePct ||
            homeBatteryKwSet ||
            homeBatteryRoundTripPct != null)
          'homeBattery': {
            if (homeBatteryKwh != null) 'kwh': homeBatteryKwh,
            'usable': homeBatteryUsablePct,
            'kw': homeBatteryKw,
            // 7.6.1: only where the kW cannot say it (a chosen default).
            if (_homeBatteryKwSet &&
                (homeBatteryKw - defaultHomeBatteryKw).abs() < 1e-9)
              'kwSet': true,
            if (homeBatteryRoundTripPct != null)
              'roundTrip': homeBatteryRoundTripPct,
          },
        if (plugBatteryKwh != null)
          'plugBattery': {'kwh': plugBatteryKwh, 'kw': plugBatteryKw},
        if (homeBatteryLevelPct != null && homeBatteryLevelAtUtc != null)
          'homeBatteryLevel': {
            'pct': homeBatteryLevelPct,
            'at': homeBatteryLevelAtUtc!.toUtc().toIso8601String(),
          },
        if (inverterKw != null) 'inverterKw': inverterKw,
        if (baseLoadW != null) 'baseLoadW': baseLoadW,
        if (eveningLoadW != null) 'eveningLoadW': eveningLoadW,
        if (exportLimitW != null) 'exportLimitW': exportLimitW,
        if (deNewSystem != null) 'deNewSystem': deNewSystem,
        if (deFrom2027) 'deFrom2027': true,
        if (gridCheapBlocks.isNotEmpty)
          'gridCheapBlocks': [for (final b in gridCheapBlocks) b.toJson()],
        if (gridFeeId != null) 'gridFeeId': gridFeeId,
        if (powerLimitKw != null) 'powerLimitKw': powerLimitKw,
        // Cluster epsilon (E20): only when something is filled in.
        if (yourSystem case final y? when !y.isEmpty)
          'yourSystem': y.toJson(),
        if (boilerKw != null) 'boilerKw': boilerKw,
        if (boilerHours != null) 'boilerHours': boilerHours,
        'someoneHome': someoneHome,
        'applianceIds': applianceIds.toList(),
        'customAppliances': [for (final c in customAppliances) c.toJson()],
        'evPhases': evPhases,
        if (evHome != EvHome.daily) 'evHome': evHome.name,
        'evMaxAmps': evMaxAmps,
        if (evMinAmps != kEvMinAmps) 'evMinAmps': evMinAmps,
        if (evSelf && evPhases == 0) 'evSelf': true,
        if (evReadyHour != defaultEvReadyHour) 'evReadyHour': evReadyHour,
        if (evReadyMinute != 0) 'evReadyMinute': evReadyMinute,
        if (evKwh != null) 'evKwh': evKwh,
        if (ev2Phases > 0) 'ev2Phases': ev2Phases,
        if (ev2Phases > 0) 'ev2MaxAmps': ev2MaxAmps,
        if (ev2Phases > 0 && ev2Home != EvHome.daily) 'ev2Home': ev2Home.name,
        'boiler': boiler.name,
        // Review 5, §8.3: the per-appliance answers, the same flat keys
        // in the same order as before.
        ...applianceSettingsToJson(applianceSettings),
        if (heatPumpKw != null) 'heatPumpKw': heatPumpKw,
        if (heatPumpNone && heatPumpKw == null) 'heatPumpNone': true,
        if (rhythm.quietHoursChanged)
          'quietHours': {
            'on': quietHours,
            'from': quietFromHour,
            'to': quietToHour,
            if (quietFromMinute != 0) 'fromMin': quietFromMinute,
            if (quietToMinute != 0) 'toMin': quietToMinute,
          },
        if (rhythm.quiet2Changed)
          'quietHours2': {
            'on': quiet2,
            'from': quiet2FromHour,
            'to': quiet2ToHour,
          },
        if (awakeFromHour != 7 || awakeUntilHour != 22)
          'awakeHours': {'from': awakeFromHour, 'to': awakeUntilHour},
        // Only when not empty (older settings stay byte for byte).
        if (outages.isNotEmpty)
          'outages': [for (final o in outages) o.toJson()],
        'timersConfirmed': timersConfirmed,
        // Stored only when false: saving an older user's settings
        // unchanged stays byte for byte the same.
        if (!timerReachConfirmed) 'timerReachConfirmed': false,
        if (timerUnknownIds.isNotEmpty)
          'timerUnknown': timerUnknownIds.toList(),
        // c5pkg6: only when not empty (older settings stay byte for byte).
        if (attendedOnly.isNotEmpty) 'attendedOnly': attendedOnly.toList(),
        if (awayAllowed.isNotEmpty) 'awayAllowed': awayAllowed.toList(),
        // 9 December 2026: only when not empty (older settings stay byte
        // for byte).
        if (smallDevices.isNotEmpty)
          'smallDevices': [
            for (final d in SmallDevice.values)
              if (smallDevices.contains(d.id)) d.id,
          ],
        // Review round 3: only when true (older settings stay byte for byte).
        if (dryerMayRunAway) 'dryerAway': true,
        // A-15: only when not empty (older settings stay byte for byte).
        if (readyBy.isNotEmpty) 'readyBy': Map<String, int>.of(readyBy),
        // Cluster epsilon (N16): only when not empty. Tester (30 Nov
        // 2026): not the note of an own appliance that was removed (its
        // id never comes back), so old notes never crowd out live ones
        // ([maxMachineNotes] on reading).
        if (_machineNotesKept case final notes when notes.isNotEmpty)
          'machineNotes': notes,
        if (notifyAbroadOffsetMin != null)
          'notifyAbroadMin': notifyAbroadOffsetMin,
        if (openAsks.isNotEmpty) 'openAsks': openAsks.toList(),
        'morningNotification': morningNotification,
        if (notifyMoment) 'notifyWhen': 'moment',
        if (notifyWhenOff case final w?) 'notifyWhenOff': w.name,
        'notifyHour': notifyHour,
        'notifyMinute': notifyMinute,
        'eveningNotification': eveningNotification,
        'nudgeRhythm': nudgeRhythm.name,
        if (quietUntil != null) 'quietUntil': quietUntil,
        'eveningHour': eveningHour,
        'eveningMinute': eveningMinute,
        'homecomingHour': homecomingHour,
        if (weekHome != null) 'weekHome': weekHome,
        if (rhythm.homeDays.isNotEmpty)
          'homeDays': rhythm.homeDays.toList()..sort(),
        if (awayFrom != null && awayUntil != null)
          'away': {'from': awayFrom, 'until': awayUntil},
        'calibration': calibration,
        'calibrationAnsweredDay': calibrationAnsweredDay,
        'calibrationV2': true,
        if (yieldFactor != null) 'yieldFactor': yieldFactor,
        if (yieldFactorFor != null) 'yieldFactorFor': yieldFactorFor,
        if (yieldFactorDays > 0) 'yieldFactorDays': yieldFactorDays,
        if (learnFromDevice) 'learnFromDevice': true,
        if (runsPerWeek.isNotEmpty) 'runsPerWeek': runsPerWeek,
        'lastCustomApplianceNo': lastCustomApplianceNo,
        'devices': ?devices.toJson(),
        'homeConnect': ?homeConnect.toJson(),
      };

  static T _byName<T extends Enum>(List<T> values, Object? name, T fallback) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return fallback;
  }

  /// Settings saved before the international version have no language or
  /// country: those users are Dutch.
  ///
  /// GROUP-V (angles 212 and 216): a number too large for a double
  /// ("1e999" in a move file made by hand, or from a housemate's phone)
  /// reads as infinity. It passed every "is it a number" check and could
  /// never be stored again (JSON has no infinity): every later save
  /// failed. Such a value counts as not there.
  static Settings fromJson(Map<String, dynamic> j) =>
      _fromFinite(_finiteOnly(j) as Map<String, dynamic>);

  static Object? _finiteOnly(Object? v) => switch (v) {
        final double d when !d.isFinite => null,
        final Map<dynamic, dynamic> m => <String, dynamic>{
            for (final e in m.entries) '${e.key}': _finiteOnly(e.value)
          },
        final List<dynamic> l => [for (final e in l) _finiteOnly(e)],
        _ => v,
      };

  /// GROUP-V (angle 216): a place's name or area as stored, at most
  /// [maxPlaceText] characters (the longest in the app's lists is far
  /// shorter). A move file made by hand with a name of a million
  /// characters made every screen that shows it stall.
  static const maxPlaceText = 120;
  static String _placeText(String s) =>
      s.length <= maxPlaceText ? s : s.substring(0, maxPlaceText);

  static Settings _fromFinite(Map<String, dynamic> j) => _read(j)
    ..unknownKeys = {
      for (final e in j.entries)
        if (!settingsKeyInfo.containsKey(e.key)) e.key: e.value
    }
    ..countryAnswers = _storedCountryAnswers(j['countryAnswers'])
    ..devices = DevicesConfig.fromJson(j['devices'])
    ..learnFromDevice = j['learnFromDevice'] == true
    ..homeConnect = HomeConnectConfig.fromJson(j['homeConnect'])
    // Review 10 #18: a setup from before the number had no steps yet.
    ..settingsSchema = j['schema'] is num ? (j['schema'] as num).toInt() : 0
    ..formatVersion =
        j['v'] is num ? max(1, (j['v'] as num).toInt()) : 1
    ..snowDays = {
      if (j['snowDays'] case final List l)
        for (final d in l)
          if (d is String && DateTime.tryParse(d) != null) d
    }
    ..frozenWorth = {
      if (j['frozenWorth'] case final Map m)
        for (final e in m.entries)
          if (int.tryParse('${e.key}') case final y?)
            if (e.value case [final p, final c]
                when (p == null || (p is num && p.isFinite && p >= 0)) &&
                    (c == null || c is String))
              y: (perKwh: (p as num?)?.toDouble(), currency: c as String?)
    }
    .._mergeOldPlugInParts()
    ..priceChange = PriceChange.fromJson(j['priceChange'])
    ..priceHistory = [
      if (j['priceHistory'] case final List l)
        for (final c in l.map(PriceChange.fromJson).take(kMaxPriceHistory))
          if (c != null && c.done) c,
    ]
    // Cluster epsilon (E19, N16, E20).
    ..contractEnd = storedDay(j['contractEnd'])
    ..machineNotes = storedMachineNotes(j['machineNotes'])
    ..yourSystem = YourSystem.fromJson(j['yourSystem'])
    // E3 (prijs1): one day only; an earlier day's window is gone.
    ..specialWindow = switch (SpecialWindow.fromJson(j['specialWindow'])) {
      final w? when !w.day.isBefore(_today()) => w,
      _ => null,
    }
    .._mergeOnePrice()
    .._pinYearlyKwh()
    // E8 (prijs1): a planned price whose day has come.
    ..applyPriceChange(placeNow());

  /// GROUP-N (angle 134): a stored yield without its panels (stored before
  /// they were kept, or by a housemate's older app) is for the panels as
  /// read. Not in the constructor: the setup adds plug-in panels after it,
  /// and the yield typed there is for all of them.
  /// Today's date on the town's clock.
  static DateTime _today() {
    final n = placeNow();
    return DateTime(n.year, n.month, n.day);
  }

  void _pinYearlyKwh() {
    if (_yearlyKwh != null) _yearlyKwhKwp ??= _kwpKey;
    // Update 2 (u2settings, D89): and for the place as read.
    if (_yearlyKwh != null) _yearlyKwhAt ??= [lat, lon];
  }

  /// Kernflow B8: the stored answers to the country questions; a broken
  /// entry is left out (the question may come again).
  static Map<String, ({String answer, String day})> _storedCountryAnswers(
      Object? raw) {
    if (raw is! Map) return {};
    return {
      for (final e in raw.entries)
        if (e.value case {'a': final String a, 'd': final String d}
            when const {'yes', 'no', 'unknown'}.contains(a) &&
                DateTime.tryParse(d) != null)
          '${e.key}': (answer: a, day: d),
    };
  }

  /// One price per kWh in one place (product decision, 7 November 2026).
  /// Before, "Hoe betaal je je stroom?" had its own field for one price
  /// all day (one price or "Weet ik niet"), next to the own tariff's price
  /// in "Je stroomprijs". That price now lives in [ownTariff] only; where
  /// both were filled in, the own tariff's stays. The comparison price of
  /// fixed cheap hours (and Solar Sharer's) means something else and stays
  /// with the contract.
  void _mergeOnePrice() {
    final c = contract;
    final one = c?.price;
    if (c == null || one == null) return;
    if (c.kind != ContractKind.single && c.kind != ContractKind.unknown) {
      return;
    }
    final cur = c.currency ?? currency;
    final own = ownTariff;
    final same = own != null && own.currency == cur;
    // Only what was in use moves: an own tariff in another currency stays
    // unless the contract's price is in this place's currency (each read
    // only amounts in [currency]), so a netting answer is never lost.
    if (cur != null &&
        (same ? own.price == null : own == null || cur == currency)) {
      ownTariff = OwnTariff(
        price: one,
        export: same ? own.export : null,
        netMetering: same && own.netMetering,
        nettingEndsYear: same ? own.nettingEndsYear : null,
        exportCost: same ? own.exportCost : null,
        exportCostFixed: same && own.exportCostFixed,
        currency: cur,
      );
    }
    contract = c.copyWith(clearPrice: true);
  }

  /// The price of a kWh all day the user entered ("Je stroomprijs", or
  /// without panels under "Hoe betaal je je stroom?"), in this place's
  /// currency; null without one.
  double? get ownPrice {
    final t = ownTariff;
    return t?.price != null && t!.currency == currency ? t.price : null;
  }

  /// Stores [price] as the one price per kWh, keeping the rest of the own
  /// tariff ([_mergeOnePrice]).
  void setOwnPrice(double? price) {
    final cur = currency;
    if (cur == null) return;
    final own = ownTariff?.currency == cur ? ownTariff : null;
    final t = OwnTariff(
      price: price,
      export: own?.export,
      netMetering: own?.netMetering ?? false,
      nettingEndsYear: own?.nettingEndsYear,
      exportCost: own?.exportCost,
      exportCostFixed: own?.exportCostFixed ?? false,
      currency: cur,
    );
    ownTariff = t.isEmpty ? null : t;
  }

  static Settings _read(Map<String, dynamic> j) => Settings(
        // Missing: settings from before the international version (Dutch).
        // Unknown (a language of a newer version): English.
        language: _byName(AppLanguage.values, j['language'],
            j['language'] == null ? AppLanguage.nl : AppLanguage.en),
        country: _byName(Country.values, j['country'], Country.nl),
        appTheme: _byName(AppTheme.values, j['appTheme'], AppTheme.system),
        placeName: _placeText(j['placeName'] as String),
        // R12 #5: a latitude outside the globe is a broken file (the safe
        // start, as for any broken field).
        lat: switch ((j['lat'] as num).toDouble()) {
          final l when l >= -90 && l <= 90 => l,
          _ => throw const FormatException('lat'),
        },
        // Logica-ronde 5: so is a longitude outside the globe.
        lon: switch ((j['lon'] as num).toDouble()) {
          final l when l >= -180 && l <= 180 => l,
          _ => throw const FormatException('lon'),
        },
        placeCc: j['placeCc'] as String?,
        // update 4 (a50 #29): Kaltukatjara (Northern Territory) had
        // Perth's clock in the town list; it keeps Darwin's.
        placeTz: j['placeCc'] == 'AU' && j['placeName'] == 'Kaltukatjara'
            ? 'Australia/Darwin'
            // A shared file's zone is only taken when it reads as an IANA
            // name; anything else is no zone (the phone's clock).
            : switch (j['placeTz']) {
                final String z
                    when z.length <= 64 &&
                        RegExp(r'^[A-Za-z0-9_+\-]+(/[A-Za-z0-9_+\-]+)*$')
                            .hasMatch(z) =>
                  z,
                _ => null,
              },
        placeAdm: j['placeAdm'] is String ? j['placeAdm'] as String : null,
        placeRegion: Region.values
            .where((r) => r.name == j['placeRegion'])
            .firstOrNull,
        placeArea: j['placeArea'] is String
            ? _placeText(j['placeArea'] as String)
            : null,
        // R12 #5/#6: numbers as num (10.0 from a shared file), within
        // sense (never a negative kWp).
        panels: ((j['panels'] as num?)?.toInt() ?? 10).clamp(0, Settings.maxPanels),
        wpPerPanel:
            ((j['wpPerPanel'] as num?)?.toInt() ?? Settings.defaultWpPerPanel)
                .clamp(50, Settings.maxWpPerPanel),
        // R12 #9: without a stored direction, towards the equator (as the
        // onboarding): north on the southern half of the globe.
        // Review (import): a direction from a shared file is brought
        // within 0-360, as the roof parts are.
        azimuthDeg: _storedAzimuth(j['azimuthDeg']) ??
            ((j['lat'] as num) < 0 ? 0 : 180),
        twoSided: j['twoSided'] as bool? ?? false,
        azimuth2Deg: _storedAzimuth(j['azimuth2Deg']),
        panelsSide2:
            (j['panelsSide2'] as num?)?.toInt().clamp(0, Settings.maxPanels),
        roofParts: _storedRoofParts(j['roofParts']),
        tiltDeg:
            ((j['tiltDeg'] as num?)?.toDouble() ?? Settings.defaultTiltDeg)
                .clamp(0.0, 90.0),
        plugInSolar: j['plugInSolar'] as bool? ?? false,
        plugInWatts: _storedPlugInWatts(j['plugInWatts']),
        legacyNetting: j['legacyNetting'] as bool? ?? false,
        guessedPanels:
            (j['guessedPanels'] as num?)?.toInt().clamp(0, Settings.maxPanels),
        ownTariff: OwnTariff.fromJson(j['ownTariff']),
        nettingSaid: j['nettingSaid'] is bool ? j['nettingSaid'] as bool : null,
        offGrid: OffGrid.fromJson(j['offGrid']),
        // Only this key: the old 'contract' answer (below) stays ignored.
        dynamicContract: j['dynamicContract'] == true,
        exportHourly: j['exportHourly'] == true,
        allInFormula: AllInFormula.fromJson(j['allIn']),
        tibberHomeId: switch (j['tibberHome']) {
          final String id when id.isNotEmpty && id.length <= 200 => id,
          _ => null,
        },
        homePriceFrom: switch (j['homePrice']) {
          final String c when c.isNotEmpty && c.length <= 40 => c,
          _ => null,
        },
        exportedKwhLastYear: switch (j['exportedKwh']) {
          final num k when k >= 1 && k <= 100000 => k.round(),
          _ => null,
        },
        hasPanels: j['noPanels'] != true,
        // Cluster kappa (A-19): a preset split by state since.
        contract: withMovedPreset(
            Contract.fromJson(j['priceContract']),
            worldRegionOf(
                    j['placeCc'] as String?,
                    j['placeName'] is String ? j['placeName'] as String : null,
                    j['placeArea'] is String ? j['placeArea'] as String : null) ??
                (j['placeAdm'] is String ? j['placeAdm'] as String : null)),
        contractSince: switch (j['contractSince']) {
          final String d when _isoDayPattern.hasMatch(d) => d,
          _ => null,
        },
        // Core batch (P053-2): not read either: an old 'habit' (an earlier
        // test build, a backup, a housemate's settings) no longer moves
        // the comparison away from "Wisselt" (07:00–22:00).
        habit: null,
        dkGridId: j['dkGrid'] is Map && (j['dkGrid'] as Map)['id'] is String
            ? (j['dkGrid'] as Map)['id'] as String
            : null,
        dkGridName:
            j['dkGrid'] is Map && (j['dkGrid'] as Map)['name'] is String
                ? (j['dkGrid'] as Map)['name'] as String
                : null,
        dkGridZone: j['dkGrid'] is Map &&
                const ['DK1', 'DK2'].contains((j['dkGrid'] as Map)['zone'])
            ? (j['dkGrid'] as Map)['zone'] as String
            : null,
        cheapNowNotification: j['cheapNow'] == true,
        weekMessage: j['weekMessage'] == true,
        priceAlert: j['priceAlert'] is Map,
        priceAlertBelow: _storedPriceAlertBelow(j['priceAlert']),
        priceAlertCurrency: j['priceAlert'] is Map &&
                (j['priceAlert'] as Map)['c'] is String
            ? (j['priceAlert'] as Map)['c'] as String
            : null,
        startNudge: j['startNudge'] is bool ? j['startNudge'] as bool : null,
        shadeUntilMin: _storedShadeMin(j['shade'], 'until'),
        shadeFromMin: _storedShadeMin(j['shade'], 'from'),
        shadeUntilOn: _storedShadeDay(j['shade'], 'untilOn'),
        shadeFromOn: _storedShadeDay(j['shade'], 'fromOn'),
        yearlyKwh: _storedYearlyKwh(j['yearlyKwh']),
        yearlyKwhKwp: _storedKwp(j['yearlyKwhKwp']),
        yearlyKwhAt: _storedAt(j['yearlyKwhAt']),
        battery: _byName(BatteryKind.values, j['battery'], BatteryKind.none),
        homeBatteryKwh: _storedHomeBattery(j['homeBattery'], 'kwh',
            minHomeBatteryKwh, maxHomeBatteryKwh),
        homeBatteryUsablePct:
            _storedHomeBattery(j['homeBattery'], 'usable', 10, 100)
                    ?.round() ??
                defaultHomeBatteryUsablePct,
        homeBatteryKw: _storedHomeBattery(j['homeBattery'], 'kw',
                minHomeBatteryKw, maxHomeBatteryKw) ??
            defaultHomeBatteryKw,
        // 7.6.1: older files have no `kwSet` (null: from the kW).
        homeBatteryKwSet: switch (j['homeBattery']) {
          {'kwSet': final bool set} => set,
          _ => null,
        },
        homeBatteryRoundTripPct: _storedHomeBattery(j['homeBattery'],
                'roundTrip', 70, 98)
            ?.round(),
        homeBatteryLevelPct: _storedHomeBattery(
                j['homeBatteryLevel'], 'pct', 0, 100)
            ?.round(),
        homeBatteryLevelAtUtc: _storedLevelAt(j['homeBatteryLevel']),
        plugBatteryKwh: _storedHomeBattery(j['plugBattery'], 'kwh',
            minPlugBatteryKwh, maxPlugBatteryKwh),
        plugBatteryKw: _storedHomeBattery(j['plugBattery'], 'kw',
                minPlugBatteryKw, maxPlugBatteryKw) ??
            defaultPlugBatteryKw,
        inverterKw: _storedDetail(j['inverterKw'], minInverterKw, maxInverterKw),
        baseLoadW: _storedDetail(j['baseLoadW'], minBaseLoadW.toDouble(),
                maxBaseLoadW.toDouble())
            ?.round(),
        eveningLoadW: _storedDetail(j['eveningLoadW'],
                minEveningLoadW.toDouble(), maxEveningLoadW.toDouble())
            ?.round(),
        exportLimitW: _storedDetail(j['exportLimitW'],
                minExportLimitW.toDouble(), maxExportLimitW.toDouble())
            ?.round(),
        deNewSystem:
            j['deNewSystem'] is bool ? j['deNewSystem'] as bool : null,
        deFrom2027: j['deNewSystem'] == true && j['deFrom2027'] == true,
        gridCheapBlocks: [
          if (j['gridCheapBlocks'] case final List l)
            for (final b in l.take(Settings.kMaxGridBlocks)) ?HourBlock.fromJson(b),
        ],
        gridFeeId: j['gridFeeId'] is String ? j['gridFeeId'] as String : null,
        powerLimitKw: _storedDetail(
            j['powerLimitKw'], minPowerLimitKw, maxPowerLimitKw),
        boilerKw: _storedDetail(j['boilerKw'], minBoilerKw, maxBoilerKw),
        boilerHours:
            _storedDetail(j['boilerHours'], minBoilerHours, maxBoilerHours),
        // 'contract' (fixed or dynamic tariff) was asked once and never
        // used: an old value is ignored.
        applianceIds:
            ((j['applianceIds'] as List?)?.whereType<String>().toSet() ??
                ApplianceSpec.defaultSelection()),
        // Group J (94): an id twice (a file made by hand) keeps the
        // first: one tap would mark both.
        customAppliances: () {
          final seen = <String>{};
          return [
            for (final c in (j['customAppliances'] as List?) ?? const [])
              if (CustomAppliance.fromJson(c) case final CustomAppliance a
                  when seen.add(a.id))
                a,
          ].take(maxCustomAppliances).toList();
        }(),
        evPhases: switch (j['evPhases']) { 1 => 1, 3 => 3, _ => 0 },
        evHome: _byName(EvHome.values, j['evHome'], EvHome.daily),
        evSelf: j['evSelf'] == true &&
            switch (j['evPhases']) { 1 || 3 => false, _ => true },
        evMaxAmps: ((j['evMaxAmps'] as num?)?.toInt() ?? 16).clamp(6, kEvMaxAmps),
        evMinAmps: switch (j['evMinAmps']) {
          final int a when a >= kEvMinAmps && a <= kEvMaxAmps => a,
          _ => kEvMinAmps
        },
        evReadyHour: ((j['evReadyHour'] as num?)?.toInt() ??
                defaultEvReadyHour)
            .clamp(0, 23),
        evReadyMinute: switch (j['evReadyMinute']) {
          final num m when m == 15 || m == 30 || m == 45 => m.toInt(),
          _ => 0,
        },
        evKwh: switch (j['evKwh']) {
          final num k when k >= 1 && k <= 200 => k.round(),
          _ => null,
        },
        ev2Phases: switch (j['ev2Phases']) { 1 => 1, 3 => 3, _ => 0 },
        ev2MaxAmps:
            ((j['ev2MaxAmps'] as num?)?.toInt() ?? 16).clamp(6, kEvMaxAmps),
        ev2Home: _byName(EvHome.values, j['ev2Home'], EvHome.daily),
        boiler: _byName(BoilerKind.values, j['boiler'], BoilerKind.none),
        heatPumpKw: _storedHeatPumpKw(j['heatPumpKw']),
        heatPumpNone: j['heatPumpNone'] == true,
        // Older setups asked about the timers already.
        timersConfirmed: j['timersConfirmed'] as bool? ?? true,
        timerReachConfirmed: j['timerReachConfirmed'] as bool? ?? true,
        timerUnknownIds: {
          for (final a in (j['timerUnknown'] as List?) ?? const [])
            if (a is String) a,
        },
        // c5pkg6: an unknown id (or the dryer's) is dropped.
        attendedOnly: {
          for (final a in (j['attendedOnly'] as List?) ?? const [])
            if (a is String) a,
        },
        awayAllowed: {
          for (final a in (j['awayAllowed'] as List?) ?? const [])
            if (a is String) a,
        },
        outages: OutageWindows.listFromJson(j['outages']),
        smallDevices: {
          for (final a in (j['smallDevices'] as List?) ?? const [])
            if (a is String) a,
        },
        dryerMayRunAway: j['dryerAway'] == true,
        // A-15: a time outside the day is dropped.
        readyBy: {
          for (final e in ((j['readyBy'] as Map?) ?? const {}).entries)
            if (e.key is String &&
                e.value is num &&
                (e.value as num).toInt() >= 0 &&
                (e.value as num).toInt() < 24 * 60)
              e.key as String: (e.value as num).toInt(),
        },
        notifyAbroadOffsetMin: (j['notifyAbroadMin'] as num?)?.toInt(),
        openAsks: {
          for (final a in (j['openAsks'] as List?) ?? const [])
            if (a is String) a,
        },
        morningNotification: j['morningNotification'] as bool? ?? true,
        notifyMoment: j['notifyWhen'] == 'moment',
        notifyWhenOff: NotifyWhen.values.asNameMap()[j['notifyWhenOff']],
        // Logica-ronde 5: a time of day that cannot be (99:263 from a
        // broken or shared file) is the default, as for any broken field.
        notifyHour: switch (j['notifyHour']) {
          final num h when h >= 0 && h <= 23 => h.toInt(),
          _ => 7,
        },
        notifyMinute: switch (j['notifyMinute']) {
          final num m when m >= 0 && m <= 59 => m.toInt(),
          _ => 30,
        },
        eveningNotification: j['eveningNotification'] as bool? ?? false,
        nudgeRhythm: NudgeRhythm.fromName(j['nudgeRhythm'] as String?),
        eveningHour: ((j['eveningHour'] as num?)?.toInt() ?? 21)
            .clamp(eveningEarliestHour, 23),
        eveningMinute:
            ((j['eveningMinute'] as num?)?.toInt() ?? 0).clamp(0, 59),
        // Before v0.8 the answers were ignored once a yearly yield was set,
        // so a stored value may have drifted without effect: start fresh.
        // Also fresh when the stored yield was implausible (< 100 kWh): the
        // answers given while forecasts were pinned had no effect.
        calibration: j['yearlyKwh'] != null &&
                (j['calibrationV2'] != true ||
                    j['yearlyKwh'] is! num ||
                    (j['yearlyKwh'] as num) < 100)
            ? 1.0
            // GROUP-X (angle 232): within the bounds the answers keep it
            // in (a value changed by hand counted until the next answer).
            : ((j['calibration'] as num?)?.toDouble() ?? 1.0)
                .clamp(0.6, 1.2)
                .toDouble(),
        calibrationAnsweredDay: _isoDayOrNull(j['calibrationAnsweredDay']),
        yieldFactor: switch ((j['yieldFactor'] as num?)?.toDouble()) {
          final f? when f.isFinite => f.clamp(0.7, 1.3).toDouble(),
          _ => null,
        },
        yieldFactorFor: j['yieldFactorFor'] as String?,
        yieldFactorDays: (j['yieldFactorDays'] as num?)?.toInt() ?? 0,
        runsPerWeek: {
          for (final e in (j['runsPerWeek'] as Map? ?? const {}).entries)
            if (e.value is num)
              '${e.key}': (e.value as num).toInt().clamp(0, 7),
        },
        lastCustomApplianceNo:
            // The ids have at most six digits ([CustomAppliance._ownId]);
            // a number beyond them would give an id that does not read back.
            switch ((j['lastCustomApplianceNo'] as num?)?.toInt() ?? 0) {
          final n when n >= 0 && n < 900000 => n,
          _ => 0,
        },
      )
        // Review 5, §8.3: the per-appliance answers and who is home, away,
        // the pause and the quiet hours, read from the same flat keys by
        // their value objects.
        ..applianceSettings.addAll(applianceSettingsFromJson(j))
        ..rhythm = HomeRhythm.fromJson(j)
        ..setAwake(_storedAwake(j['awakeHours'], 'from', 23) ?? 7,
            _storedAwake(j['awakeHours'], 'to', 24) ?? 22);

  /// Versions 0.12 and 0.13 could save several plug-in parts, or only
  /// plug-in parts, which the roof setup cannot take away again: several
  /// become one set (one set per household, the first one's direction and
  /// tilt), and a roof of only plug-in panels becomes "only plug-in". The
  /// learned factor stays when the panels themselves stay the same.
  void _mergeOldPlugInParts() {
    final parts = roofParts;
    if (parts == null) return;
    final plugIn = [for (final p in parts) if (p.plugIn) p];
    final roof = [for (final p in parts) if (!p.plugIn) p];
    if (plugIn.isEmpty || (plugIn.length == 1 && roof.isNotEmpty)) return;
    final before = baselineFingerprint;
    final set = plugIn.first.copyWith(
        panels: plugIn
            .fold(0, (sum, p) => sum + p.panels)
            .clamp(1, maxPanels));
    if (roof.isEmpty) {
      plugInSolar = true;
      panels = set.panels;
      azimuthDeg = set.azimuthDeg;
      tiltDeg = set.tiltDeg;
      twoSided = false;
      roofParts = null;
    } else {
      roofParts = [...roof, set];
    }
    // One set of plug-in panels on its own is capped the same way as
    // "only plug-in": the same panels, so what was learned still counts.
    if (plugIn.length == 1 && yieldFactorFor == before) {
      yieldFactorFor = baselineFingerprint;
    }
  }

  /// A stored timer step, or null when there is none (or it is not one of
  /// [timerStepChoices]).
  static int? _storedStep(Object? raw) {
    final v = (raw as num?)?.toInt();
    return timerStepChoices.contains(v) ? v : null;
  }

  /// R3-B (§25.7): a stored detail field, or null when it is missing or
  /// outside [lo]..[hi] (then the app's assumption counts).
  static double? _storedDetail(Object? raw, double lo, double hi) {
    if (raw is! num) return null;
    final d = raw.toDouble();
    return d.isFinite && d >= lo && d <= hi ? d : null;
  }

  /// r4-p: one number of the stored home battery, or null when it is
  /// missing or outside [lo]..[hi].
  static double? _storedHomeBattery(
      Object? raw, String key, double lo, double hi) {
    if (raw is! Map) return null;
    final v = raw[key];
    if (v is! num) return null;
    final d = v.toDouble();
    return d.isFinite && d >= lo && d <= hi ? d : null;
  }

  /// r5-d: when the stored home battery level was read, or null.
  static DateTime? _storedLevelAt(Object? raw) {
    if (raw is! Map) return null;
    final v = raw['at'];
    return v is String ? DateTime.tryParse(v)?.toUtc() : null;
  }

  /// A stored [heatPumpKw], or null (r4-m2). A value outside the bounds
  /// (an older or edited file) is kept at the nearest bound rather than
  /// dropped, so the user's heat pump is not silently forgotten.
  static double? _storedHeatPumpKw(Object? raw) {
    if (raw is! num) return null;
    final v = raw.toDouble();
    if (!v.isFinite || v <= 0) return null;
    return v.clamp(minHeatPumpKw, maxHeatPumpKw).toDouble();
  }

  /// A stored compass direction within 0-360; null when absent or not
  /// a finite number.
  static double? _storedAzimuth(Object? raw) {
    if (raw is! num || !raw.isFinite) return null;
    return (raw.toDouble() % 360 + 360) % 360;
  }

  static List<RoofPart>? _storedRoofParts(Object? raw) {
    if (raw is! List) return null;
    final parts = [
      for (final p in raw)
        if (RoofPart.fromJson(p) case final RoofPart part) part,
    ].take(maxRoofParts).toList();
    return parts.isEmpty ? null : parts;
  }

  /// A stored shade time ([shadeUntilMin], [shadeFromMin]), or null.
  static int? _storedShadeMin(Object? raw, String key) {
    if (raw is! Map) return null;
    final v = raw[key];
    if (v is! num) return null;
    final m = v.round();
    return m <= 0 || m >= 1440 ? null : m;
  }

  /// schaduw: a stored day of a shade time ([shadeUntilOn]), or null.
  static String? _storedShadeDay(Object? raw, String key) {
    if (raw is! Map) return null;
    final v = raw[key];
    if (v is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v)) {
      return null;
    }
    return DateTime.tryParse(v) == null ? null : v;
  }

  /// FLAGS agent (backlog M8): a stored own-price limit, or null: a
  /// number from 0 up to 10 per kWh (any currency's sane range).
  static double? _storedPriceAlertBelow(Object? raw) {
    if (raw is! Map) return null;
    final v = raw['below'];
    if (v is! num || !v.isFinite || v < 0 || v > 10) return null;
    return v.toDouble();
  }

  /// A sensible inverter power, or null (= the country's limit).
  static int? _storedPlugInWatts(Object? raw) {
    if (raw is! num) return null;
    final w = raw.round();
    return w < 100 || w > 5000 ? null : w;
  }

  /// Builds before v0.8 saved '3.500' (thousands, as written in NL/DE) as
  /// 3.5 kWh, which pinned every forecast at the 0.6 floor. A non-integer
  /// below 100 can only come from such a separator: restore it. Any other
  /// value below 100 is never a real yield (same rule as parseYearlyKwh).
  static double? _storedYearlyKwh(Object? raw) {
    final v = raw is num && raw.isFinite ? raw.toDouble() : null;
    if (v == null || v >= 100) return v;
    final k = (v * 1000).roundToDouble();
    return v != v.roundToDouble() && k >= 100 ? k : null;
  }

  /// Update 2 (u2settings, D89): a stored [yearlyKwhAt], or null.
  static List<double>? _storedAt(Object? raw) {
    if (raw is! List || raw.length != 2) return null;
    final la = raw[0], lo = raw[1];
    if (la is! num || lo is! num || !la.isFinite || !lo.isFinite) return null;
    if (la.abs() > 90 || lo.abs() > 180) return null;
    return [la.toDouble(), lo.toDouble()];
  }

  /// GROUP-N (angle 134): a stored [yearlyKwhKwp], or null.
  static double? _storedKwp(Object? raw) {
    if (raw is! num || !raw.isFinite || raw <= 0 || raw > 1000) return null;
    return raw.toDouble();
  }

  /// The calibration from last year's yield alone, without the daily
  /// answers and without what the entered yields teach: the frozen
  /// yardstick for the yield watchdog (a defect is never learned away).
  double yearlyFactor() => (_yearRatio() ?? 1.0).clamp(0.6, 1.2);

  /// Everything the watchdog's yardstick depends on. When this changes (a
  /// new yearly yield, panels, roof), the yardstick is set again.
  String get baselineFingerprint {
    // Two sides from the setup become parts on the first change in the
    // parts editor ([twoSided] off): while those parts are still the same
    // two sides, the roof reads as before (yardstick and learned factor
    // stay). Plug-in panels next to them count as they did.
    if (!twoSided && hasRoofParts && side2Panels > 0) {
      final asTwo = _simpleRoofParts(twoSides: true);
      final roof = [for (final p in roofParts!) if (!p.plugIn) p];
      if (roof.join(',') == asTwo.join(',')) return _fingerprint(twoSides: true);
    }
    return _fingerprint(twoSides: twoSided);
  }

  String _fingerprint({required bool twoSides}) {
    // '|k2': the yearly yardstick is the model's own typical year since
    // 27 October 2026 (it was a rough table that read 6-29% low): a yield
    // entered before then gets its yardstick set again, once.
    // A plug-in set below the country's limit counts too; at the limit
    // (as before there was a choice) it reads as before.
    final watts = plugInSolar && plugInCapWatts != plugInMaxWatts
        ? '|W$plugInCapWatts'
        : '';
    // Shade changes what the model expects: only when set, so a roof
    // without shade reads as before.
    // R3-B (§25.7): the inverter's limit, only when set.
    // schaduw: the two times only (RoofShade.clockKey), so the seasonal
    // switch does not start the learned yield over.
    final shade = (roofShade == null ? '' : '|shade:${roofShade!.clockKey}') +
        (inverterKw == null || plugInSolar || offGrid != null
            ? ''
            : '|inv:$inverterKw');
    // Update 2 (u2money, D21): '|y2' once for the roofs whose yardstick
    // changed in update 1 (C1: the shade; C2: a balcony set next to the
    // roof, now also left out of it, D22): the kept expectations and the
    // learned factor were made with the old one and start over, once.
    final y2 = roofShade != null || (hasRoofParts && hasPlugInParts)
        ? '|y2'
        : '';
    // 25 December 2026: '|z' from 56 degrees north or south on. The light
    // of a low sun counts better since then ([directFromFlat]): in winter
    // 9% more there on a south roof at 60 degrees, 30% at 67. A factor
    // learned to make up for that would now count it twice, so those roofs
    // learn again, once.
    final low = lat.abs() >= 56 ? '|z' : '';
    final base = '$yearlyKwh|$panels|$wpPerPanel|$azimuthDeg|$twoSides|'
        '$tiltDeg|$plugInSolar$watts|$lat|$lon'
        '${yearlyKwh == null ? '' : '|k2'}$shade$y2$low';
    // The second side only counts when it differs from the old fixed rule
    // (opposite side, half the panels): an update alone sets nothing again.
    final oldRule = side2AzimuthDeg == (azimuthDeg + 180) % 360 &&
        side2Panels * 2 == panels;
    // Switching to the extended setup without changing the roof keeps the
    // yardstick (and the watchdog history).
    if (hasRoofParts &&
        roofParts!.join(',') !=
            _simpleRoofParts(twoSides: twoSides).join(',')) {
      // Plug-in panels next to the roof: their limit counts too.
      final limit = hasPlugInParts ? '|P$plugInCapWatts' : '';
      return '$base|parts:${roofParts!.join(',')}$limit';
    }
    return twoSides && !oldRule
        ? '$base|$side2AzimuthDeg|$side2Panels'
        : base;
  }

  static const _key = 'settings_v1';

  /// update 4 (u4infra, a50 #43): where the settings are stored, for the
  /// check "stored but not readable" (ui/settings_unreadable.dart).
  static const storageKey = _key;

  static Future<Settings?> load() async {
    // r4-p (#54): a switch between houses stopped half-way is finished
    // first (data/profiles.dart); otherwise one quick read.
    await Houses.finishSwitch();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    Settings? s;
    // Update 3 (u3msg, D78 rest): settings read without one broken field
    // are written back once, so the next load reads them whole and the
    // error log does not get "settings.parse" on every start. Only once
    // the broken text is kept ([corruptBackupKey]).
    var rescued = false;
    try {
      s = fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (e) {
      // Safe start (top10-a, brainstorm-2-2026-11.md §4.3): one value this
      // version cannot read must not cost the whole setup. Without that
      // one field it takes its default. Nothing readable at all: the
      // caller shows the introduction, which writes new settings over
      // these. Either way the broken text is kept first, once (the first
      // copy is the one that still holds the user's setup).
      final fixed = _withoutOneField(raw);
      s = fixed?.$1;
      try {
        if (prefs.getString(corruptBackupKey) == null) {
          await prefs.setString(corruptBackupKey, raw);
        } else if (prefs.getString(corruptBackupKey) != raw) {
          // a25fix6 (settings-4): an older copy is kept already: this text
          // under its own key too, before it is written back without the
          // field.
          await prefs.setString(lastCorruptBackupKey, raw);
        }
        // Written back only once this very text is kept.
        rescued = s != null &&
            (prefs.getString(corruptBackupKey) == raw ||
                prefs.getString(lastCorruptBackupKey) == raw);
        // Said once on Today which setting went back (r4-b2, review 4,
        // #16): remembered until seen, and not again for the same field.
        final field = fixed?.$2;
        if (field != null && prefs.getString(resetSeenKey) != field) {
          await prefs.setString(resetFieldKey, field);
        }
      } catch (e) {
        await logError('keep.settings', e, typeOnly: true);
      }
      await logError('settings.parse', e, typeOnly: true);
    }
    if (s == null) return null;
    // Review 10 #18: each migration once; the step reached is stored.
    if (s.runMigrations() || rescued) {
      try {
        await prefs.setString(_key, jsonEncode(s.toJson()));
      } catch (e) {
        await logError('settings.migrate', e, typeOnly: true);
      }
    }
    // 24 December 2026 ([kEnerginetPrices] off): a home that had hourly
    // prices from Energinet has none now. Off in memory only (not
    // written), so Today plans on its own tariff and says why
    // ([energinetPricesStopped]) instead of "not in yet" for ever; once a
    // licensed source switches the prices on again, the stored answer
    // holds again.
    if (s.dynamicContract && energinetPricesStopped(s)) {
      s.dynamicContract = false;
      s._hourlyOnHold = true;
    }
    // The active settings name the own appliances in every text (review 5,
    // §8.2: seeded here, not by any Settings object's toAppliances()).
    s.useOwnNames();
    // The picked grid company's tariff, as last fetched. A broken copy
    // only loses the tariff (fetched again), never the settings.
    if (s.dkGridId != null) {
      try {
        s.dkGridTariff = await DkGridStore.load();
      } catch (e) {
        await logError('settings.dkgrid', e, typeOnly: true);
      }
    }
    // Logic cycle 2, round 2: the boiler's time switch as the card keeps
    // it, so the battery's sum (also in the background) uses that block.
    if (s.boiler != BoilerKind.none) {
      try {
        s.boilerClockMemory = parseBoilerClockMemory(
            await SharedPreferencesAsync().getString(boilerClockKey));
      } catch (e) {
        await logError('settings.boiler', e, typeOnly: true);
      }
    }
    return s;
  }

  /// C46 (update 1, u1house): [j] read as the safe start reads stored
  /// settings ([load]): whole, or else without the one field that keeps
  /// it from being read (then with that field's key). Null when neither
  /// works. The move file (data/phone_move.dart) reads its settings so,
  /// so a phone that runs fine makes a file its new phone accepts.
  static (Settings, String?)? readOrRescue(Map<String, dynamic> j) {
    try {
      return (fromJson(j), null);
    } catch (_) {
      // One broken field: try without it, as the safe start does.
    }
    // Infinity (from '1e999') cannot be encoded again: leave it out first.
    final fixed = _withoutOneField(jsonEncode(_finiteOnly(j)));
    return fixed == null ? null : (fixed.$1, fixed.$2);
  }

  /// The settings in [raw] without the one field that keeps them from
  /// being read, with that field's key; with more than one such field,
  /// every field that reads ([_fieldByField], with the first key left
  /// out); or null (not JSON, or not even the place reads).
  static (Settings, String)? _withoutOneField(String raw) {
    try {
      final j = jsonDecode(raw);
      if (j is! Map<String, dynamic>) return null;
      for (final k in j.keys.toList()) {
        try {
          return (fromJson(Map.of(j)..remove(k)), k);
        } catch (_) {
          // Not this field: try without the next one.
        }
      }
      // P068-0: more than one field broken (a downgrade, a file from a
      // newer build). Field by field from the place: each field that
      // reads is kept, each that does not goes back to its default.
      return _fieldByField(j);
    } catch (_) {
      // Not JSON at all: nothing to rescue.
    }
    return null;
  }

  /// [j] rebuilt from its place (name, lat, lon) one field at a time; the
  /// key of the first field left out. Null when even the place does not
  /// read. Two rounds, so a field that reads only next to a later one is
  /// still kept.
  static (Settings, String)? _fieldByField(Map<String, dynamic> j) {
    const placeKeys = ['placeName', 'lat', 'lon'];
    final kept = <String, dynamic>{
      for (final k in placeKeys)
        if (j.containsKey(k)) k: j[k],
    };
    try {
      fromJson(kept);
    } catch (_) {
      return null;
    }
    var left = [
      for (final k in j.keys)
        if (!placeKeys.contains(k)) k
    ];
    for (var round = 0; round < 2 && left.isNotEmpty; round++) {
      final dropped = <String>[];
      for (final k in left) {
        try {
          fromJson({...kept, k: j[k]});
          kept[k] = j[k];
        } catch (_) {
          dropped.add(k);
        }
      }
      if (dropped.length == left.length) break;
      left = dropped;
    }
    if (left.isEmpty) return null;
    // The original order, so the stored text looks as before.
    final ordered = {
      for (final k in j.keys)
        if (kept.containsKey(k)) k: kept[k]
    };
    return (fromJson(ordered), left.first);
  }

  /// The key of the setting the safe start put back to its default, until
  /// Today has said so once ([resetField], [markResetSeen]).
  static const resetFieldKey = 'settings_reset_field_v1';
  static const resetSeenKey = 'settings_reset_seen_v1';

  /// The setting the safe start put back and Today has not said yet, or
  /// null.
  static Future<String?> resetField() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(resetFieldKey);
    } catch (_) {
      return null;
    }
  }

  /// Today said it: not again for this field.
  static Future<void> markResetSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final f = prefs.getString(resetFieldKey);
      if (f != null) await prefs.setString(resetSeenKey, f);
      await prefs.remove(resetFieldKey);
    } catch (e) {
      await logError('keep.settings', e, typeOnly: true);
    }
  }

  /// Where [load] keeps settings it could not read, before the
  /// introduction overwrites them.
  static const corruptBackupKey = 'settings_corrupt_backup';

  /// a25fix6 (settings-4): the latest text [load] could not read whole
  /// while [corruptBackupKey] already holds an older one (start over
  /// clears it with the other `*_corrupt_backup` keys).
  static const lastCorruptBackupKey = 'settings_last_corrupt_backup';

  static final _isoDayPattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

  /// What of the stored settings [j] decides when power is cheap: the
  /// contract's kind and hours (not its prices) and hourly prices on or
  /// off.
  static String _payingOf(Map<dynamic, dynamic> j) {
    final c = j['priceContract'];
    return jsonEncode([
      if (c is Map) ...[c['kind'], c['preset'], c['blocks'], c['weekend'] == true],
      // kWeekendBlocks, kSeasonBlocks: the weekend's and the season's own
      // hours decide too (absent: null, as in a file from before them).
      if (c is Map) ...[c['weekendBlocks'], c['seasonBlocks'], c['seasonMonths']],
      j['dynamicContract'] == true,
    ]);
  }

  /// [load] switched the hourly prices off in memory only
  /// ([energinetPricesStopped]): [save] keeps the stored answer.
  bool _hourlyOnHold = false;

  /// [toJson] as [save] stores it: with the answer "hourly prices" that
  /// [load] put on hold, as long as the contract is still that one and
  /// the prices are still stopped here.
  Map<String, dynamic> _toStore() => {
        ...toJson(),
        if (_hourlyOnHold &&
            contract?.kind == ContractKind.dynamic &&
            energinetPricesStopped(this))
          'dynamicContract': true,
      };

  /// The way of paying at the start of the day it was changed on, with its
  /// [contractSince]; null when nothing changed since the app started.
  ({String day, String paying, String? since})? _payingBefore;

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    // SLOT-LOGICA-2: another way of paying than the stored one (never on
    // the first save, the setup): from today ([contractSince]).
    try {
      final before = prefs.getString(_key);
      final old = before == null ? null : jsonDecode(before);
      if (old is Map) {
        final was = _payingOf(old), now = _payingOf(_toStore());
        final today = isoDay(placeNow());
        if (was != now) {
          final since = old['contractSince'];
          if (_payingBefore?.day != today) {
            _payingBefore = (
              day: today,
              paying: was,
              since: since is String ? since : null
            );
          }
          // Back to the way of paying this day began with (an undo, a
          // try): nothing changed, so neither did its first day.
          final first = _payingBefore!;
          contractSince = first.paying == now ? first.since : today;
        }
      }
    } catch (_) {
      // Unreadable: nothing to compare with.
    }
    // A full phone can answer false without an error: then nothing is
    // stored, and the caller must say so (onboarding _saved).
    if (!await prefs.setString(_key, jsonEncode(_toStore()))) {
      throw StateError('settings not stored');
    }
    // What is saved is the active setup: its own appliances' names.
    useOwnNames();
  }

  /// Seeds the names of [customAppliances] for every text that names a
  /// run ([useApplianceNames]); only for the active settings ([load],
  /// [save], Today's load). Also the country's way of writing
  /// ([useRegion]: Swiss German and Italian, P024-0).
  void useOwnNames() {
    useApplianceNames({for (final c in customAppliances) c.id: c.name});
    useRegion(country, iso: tariffPlace.iso);
  }
}

/// The kind of timer of the machines is not known yet (review 6, §1.8,
/// R6-D1): nobody answered the timer question. Until then Today shows no
/// timer setting, only the sun window: the default "Klaar over … uur"
/// would be a guess. While the appliances are still asked, the question
/// covers them too. R8 #3: the one definition for Today, the message
/// and the iOS messages set ahead.
bool timerUnknown(Settings s) =>
    !s.timersConfirmed &&
    (s.openAsks.contains(Settings.askAppliances) ||
        s.applianceIds.any(ApplianceSpec.isBuiltIn));

/// update 4 (#13): the reach of [applianceId]'s timer is what the app
/// assumes, not what the user chose: the timers were never answered, or
/// only on Today's card, which asks the kind and not the reach. An own
/// appliance's reach is asked on its own screen.
bool timerReachAssumed(Settings s, String applianceId) =>
    !s.timersConfirmed ||
    (ApplianceSpec.isBuiltIn(applianceId) && !s.timerReachConfirmed);

/// Whether the messages go out (R8 #9): the phone is in the home zone,
/// or the user chose "Meld toch, op de tijd thuis" in the zone it is in.
bool messagesOnHomeClock(Settings s) =>
    phoneInPlaceZone() || phoneZoneHasOffset(s.notifyAbroadOffsetMin);

/// [c], or null when its tariff preset does not exist at [place] (another
/// country or region): a preset from elsewhere gives no hours there.
Contract? contractKeptAt(Contract? c, TariffPlace place) =>
    c != null &&
            c.preset != null &&
            !presetsFor(place).any((p) => p.id == c.preset)
        ? null
        : c;

/// A stored ISO day ("2026-12-11"), or null when it is not one.
String? _isoDayOrNull(Object? v) =>
    v is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v) &&
            DateTime.tryParse(v) != null
        ? v
        : null;
