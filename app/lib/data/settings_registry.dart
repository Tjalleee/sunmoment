// Review 5, §8.1 (r5-e): one register of every top-level key of
// `settings_v1` (Settings.toJson), with per key where it belongs. Before,
// five lists lived apart and drifted (review 5, §2.15: the home battery's
// size, the heat pump, the own price formula and the exported kWh did not
// travel with the housemates while the battery kind did). The lists that
// other code reads are derived from here:
//
//   * kSharedSettingsKeys (sync/shared_settings.dart): [SettingsKeyInfo.shared];
//   * appWideFields (data/profiles.dart): [KeyScope.app];
//   * resetGroupName (ui/safe_start_card.dart): [SettingsKeyInfo.group].
//
// test/r5e_registry_test.dart fails when Settings.toJson writes a key that
// is not in [settingsRegistry]. A new setting: add one line here and say
// where it belongs; the rest follows.
library;

/// Where a setting belongs.
enum KeyScope {
  /// A fact about the house (place, roof, contract, appliances, people's
  /// rhythm): it goes with the house's copy (data/profiles.dart).
  house,

  /// About the person or this phone (language, look, messages, pause): a
  /// switch of house carries it over (`appWideFields`).
  app,

  /// Learned or bookkeeping on this phone (calibration, open questions,
  /// the format's version): per house, never shared, never asked.
  learned,
}

/// The group in Settings where the user finds it (the safe-start card names
/// it: ui/safe_start_card.dart); [none]: no setting the user sees.
enum ResetGroup {
  place,
  roof,
  offGrid,
  price,
  appliances,

  /// "Thuis en weg" (review 5, §7, r5-f): who is home, per weekday, the
  /// pause and the quiet hours.
  home,
  carBoiler,
  heatPump,
  messages,
  language,
  none,
}

/// One key of `settings_v1`.
class SettingsKeyInfo {
  /// The top-level JSON key (Settings.toJson).
  final String key;
  final KeyScope scope;

  /// Shared with the housemates as "de instellingen van je huis"
  /// (sync/shared_settings.dart). Only house keys.
  final bool shared;
  final ResetGroup group;

  /// Read by the spreadsheet export (data/phone_move.dart: the `source`
  /// column). Every key moves with "Naar een nieuwe telefoon" (the whole
  /// `settings_v1`), so that needs no flag.
  final bool csv;

  const SettingsKeyInfo(this.key, this.scope, this.group,
      {this.shared = false, this.csv = false});
}

const _h = KeyScope.house, _a = KeyScope.app, _l = KeyScope.learned;

/// Every top-level key of `settings_v1`, in the order of Settings.toJson.
const List<SettingsKeyInfo> settingsRegistry = [
  SettingsKeyInfo('v', _l, ResetGroup.none),
  // Review 10 #18: the migration steps done.
  SettingsKeyInfo('schema', _l, ResetGroup.none),
  // App: language and look.
  SettingsKeyInfo('language', _a, ResetGroup.language),
  SettingsKeyInfo('appTheme', _a, ResetGroup.language),
  // The place: the same house.
  SettingsKeyInfo('country', _h, ResetGroup.place, shared: true),
  SettingsKeyInfo('placeName', _h, ResetGroup.place, shared: true),
  SettingsKeyInfo('lat', _h, ResetGroup.place, shared: true),
  SettingsKeyInfo('lon', _h, ResetGroup.place, shared: true),
  SettingsKeyInfo('placeCc', _h, ResetGroup.place, shared: true),
  SettingsKeyInfo('placeTz', _h, ResetGroup.place, shared: true),
  SettingsKeyInfo('placeAdm', _h, ResetGroup.place, shared: true),
  SettingsKeyInfo('placeRegion', _h, ResetGroup.place, shared: true),
  SettingsKeyInfo('placeArea', _h, ResetGroup.place, shared: true),
  // The roof.
  SettingsKeyInfo('panels', _h, ResetGroup.roof, shared: true),
  // P009-0 (open findings, 30 Nov 2026): the panel count was a guess.
  SettingsKeyInfo('guessedPanels', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('wpPerPanel', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('azimuthDeg', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('twoSided', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('azimuth2Deg', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('panelsSide2', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('roofParts', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('tiltDeg', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('plugInSolar', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('plugInWatts', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('legacyNetting', _h, ResetGroup.place, shared: true),
  // Contract and prices.
  SettingsKeyInfo('ownTariff', _h, ResetGroup.price, shared: true),
  // E8 (prijs1): a new price per kWh from a date on.
  SettingsKeyInfo('priceChange', _h, ResetGroup.price, shared: true),
  // Review 3-5: the changes that came before it.
  SettingsKeyInfo('priceHistory', _h, ResetGroup.price, shared: true),
  // Cluster epsilon (29 Nov 2026): E19, the day the contract ends.
  SettingsKeyInfo('contractEnd', _h, ResetGroup.price, shared: true),
  // E3 (prijs1): an own window for one day ("Speciale uren vandaag").
  SettingsKeyInfo('specialWindow', _h, ResetGroup.price, shared: true),
  // Kernflow B9: "Klopt" to netting where everyone nets.
  SettingsKeyInfo('nettingSaid', _h, ResetGroup.price, shared: true),
  // Kernflow B8: the answers to the country questions, with their day.
  // Shared: they belong with the contract and netting they describe.
  SettingsKeyInfo('countryAnswers', _h, ResetGroup.price, shared: true),
  SettingsKeyInfo('offGrid', _h, ResetGroup.offGrid, shared: true, csv: true),
  SettingsKeyInfo('dynamicContract', _h, ResetGroup.price, shared: true),
  // R3-C (review 6, §1.11): paid per hour for what is fed in.
  SettingsKeyInfo('exportHourly', _h, ResetGroup.price, shared: true),
  SettingsKeyInfo('allIn', _h, ResetGroup.price, shared: true),
  // EIGEN-PRIJS (21 Dec 2026): the Tibber home of this phone's own login;
  // not shared (the token stays on this phone, a housemate has none).
  SettingsKeyInfo('tibberHome', _h, ResetGroup.price),
  SettingsKeyInfo('homePrice', _h, ResetGroup.price),
  SettingsKeyInfo('exportedKwh', _h, ResetGroup.price, shared: true),
  SettingsKeyInfo('noPanels', _h, ResetGroup.roof, shared: true, csv: true),
  SettingsKeyInfo('priceContract', _h, ResetGroup.price, shared: true),
  // SLOT-LOGICA-2: the day the way of paying last changed on this phone
  // (bookkeeping for "Past je contract bij je?"; each phone keeps its own).
  SettingsKeyInfo('contractSince', _l, ResetGroup.none),
  // 'habit': no longer written (core batch, P053-2; the wash habit is off
  // for 1.0).
  SettingsKeyInfo('dkGrid', _h, ResetGroup.price, shared: true),
  SettingsKeyInfo('cheapNow', _a, ResetGroup.messages),
  // FLAGS agent (backlog M1, M8; behind switches off in 1.0): the Sunday
  // message as a choice, and the low-price message with its limit.
  SettingsKeyInfo('weekMessage', _a, ResetGroup.messages),
  SettingsKeyInfo('priceAlert', _a, ResetGroup.messages),
  // Review 6, §5.6 (R3-A).
  SettingsKeyInfo('startNudge', _a, ResetGroup.messages),
  SettingsKeyInfo('shade', _h, ResetGroup.roof, shared: true),
  // R11B (review 11, #11): "Panelen onder sneeuw", per day.
  SettingsKeyInfo('snowDays', _h, ResetGroup.none, shared: true),
  SettingsKeyInfo('yearlyKwh', _h, ResetGroup.roof, shared: true),
  // GROUP-N (angle 134): the panels' kWp that yield was entered for.
  SettingsKeyInfo('yearlyKwhKwp', _h, ResetGroup.roof, shared: true),
  // Update 2 (u2settings, D89): the place that yield was entered at.
  SettingsKeyInfo('yearlyKwhAt', _h, ResetGroup.roof, shared: true),
  // Update 2 (u2settings, D89): a kWh's worth per year, frozen at a move.
  SettingsKeyInfo('frozenWorth', _h, ResetGroup.place, shared: true),
  SettingsKeyInfo('battery', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('homeBattery', _h, ResetGroup.roof, shared: true),
  // c5pkg5 (concurrentie p7): the plug-in battery's size.
  SettingsKeyInfo('plugBattery', _h, ResetGroup.roof, shared: true),
  // R3-B (review 6, §25.7): detail fields under "Meer details".
  SettingsKeyInfo('inverterKw', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('baseLoadW', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('eveningLoadW', _h, ResetGroup.roof, shared: true),
  // E14 (schaduw group): the inverter's feed-in limit, for the home
  // battery's charging sentence.
  SettingsKeyInfo('exportLimitW', _h, ResetGroup.roof, shared: true),
  // Persona audit F1/F2: Germany, system since 25 February 2025.
  SettingsKeyInfo('deNewSystem', _h, ResetGroup.roof, shared: true),
  // Germany: that system started in 2027 or later (50 %).
  SettingsKeyInfo('deFrom2027', _h, ResetGroup.roof, shared: true),
  // Persona audit F3: Germany, the grid operator's cheap hours (§ 14a).
  SettingsKeyInfo('gridCheapBlocks', _h, ResetGroup.price, shared: true),
  SettingsKeyInfo('gridFeeId', _h, ResetGroup.price, shared: true),
  SettingsKeyInfo('boilerKw', _h, ResetGroup.carBoiler, shared: true),
  SettingsKeyInfo('boilerHours', _h, ResetGroup.carBoiler, shared: true),
  // The battery's state as last told: a reading, not a setting.
  SettingsKeyInfo('homeBatteryLevel', _l, ResetGroup.none),
  // The people's rhythm: per house, not shared (each phone its own).
  SettingsKeyInfo('someoneHome', _h, ResetGroup.home),
  // The appliances.
  SettingsKeyInfo('applianceIds', _h, ResetGroup.appliances, shared: true),
  SettingsKeyInfo('customAppliances', _h, ResetGroup.appliances,
      shared: true),
  // The car and the boiler.
  SettingsKeyInfo('evPhases', _h, ResetGroup.carBoiler, shared: true),
  // Kernflow B10: the car's days at home.
  SettingsKeyInfo('evHome', _h, ResetGroup.carBoiler, shared: true),
  SettingsKeyInfo('evMaxAmps', _h, ResetGroup.carBoiler, shared: true),
  SettingsKeyInfo('evMinAmps', _h, ResetGroup.carBoiler, shared: true),
  // R3-C (review 6, §8.3): the charger picks its own hours.
  SettingsKeyInfo('evSelf', _h, ResetGroup.carBoiler, shared: true),
  SettingsKeyInfo('evReadyHour', _h, ResetGroup.carBoiler, shared: true),
  SettingsKeyInfo('evReadyMinute', _h, ResetGroup.carBoiler, shared: true),
  SettingsKeyInfo('evKwh', _h, ResetGroup.carBoiler, shared: true),
  // 18 Dec 2026: a second car (kSecondCar).
  SettingsKeyInfo('ev2Phases', _h, ResetGroup.carBoiler, shared: true),
  SettingsKeyInfo('ev2MaxAmps', _h, ResetGroup.carBoiler, shared: true),
  SettingsKeyInfo('ev2Home', _h, ResetGroup.carBoiler, shared: true),
  SettingsKeyInfo('boiler', _h, ResetGroup.carBoiler, shared: true),
  // The timers and programs.
  SettingsKeyInfo('washerTimerKind', _h, ResetGroup.appliances, shared: true),
  SettingsKeyInfo('timerMaxAheadHours', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('dishwasherTimerKind', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('dishwasherMaxAheadHours', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('dryerTimerKind', _h, ResetGroup.appliances, shared: true),
  SettingsKeyInfo('dryerMaxAheadHours', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('dryerSameAsWasher', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('washerTimerStepMinutes', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('dishwasherTimerStepMinutes', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('dryerTimerStepMinutes', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('washerProgramMinutes', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('dishwasherProgramMinutes', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('dryerProgramMinutes', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('washerRunKwh', _h, ResetGroup.appliances, shared: true),
  SettingsKeyInfo('dishwasherRunKwh', _h, ResetGroup.appliances,
      shared: true),
  SettingsKeyInfo('dryerRunKwh', _h, ResetGroup.appliances, shared: true),
  // The heat pump ("Nee" included): a fact about the house.
  SettingsKeyInfo('heatPumpKw', _h, ResetGroup.heatPump, shared: true),
  SettingsKeyInfo('heatPumpNone', _h, ResetGroup.heatPump, shared: true),
  // Quiet hours: about the person (app-wide), set under "Thuis en weg".
  SettingsKeyInfo('quietHours', _a, ResetGroup.home),
  // The second quiet block and the own awake hours: about the person too.
  SettingsKeyInfo('quietHours2', _a, ResetGroup.home),
  SettingsKeyInfo('awakeHours', _a, ResetGroup.home),
  // The hours without power on a schedule: about the house, so shared; a
  // phone that does not know the key does not undo it ('~keys').
  SettingsKeyInfo('outages', _h, ResetGroup.home, shared: true),
  // The timers were confirmed: travels with the timers.
  SettingsKeyInfo('timersConfirmed', _h, ResetGroup.none, shared: true),
  // update 4 (#13): the reach was chosen; travels with the timers.
  SettingsKeyInfo('timerReachConfirmed', _h, ResetGroup.none,
      shared: true),
  // Kernflow B2: "Weet ik niet" per machine travels with the timers.
  SettingsKeyInfo('timerUnknown', _h, ResetGroup.appliances, shared: true),
  // c5pkg6 (concurrentie p3-A): "Alleen als er iemand thuis is" per
  // washing machine and dishwasher: about the machines, so it travels with
  // them to the housemates (and with the whole file to a new phone).
  SettingsKeyInfo('attendedOnly', _h, ResetGroup.appliances, shared: true),
  // The yes to "Mag hij aan als er niemand thuis is?" without a timer.
  SettingsKeyInfo('awayAllowed', _h, ResetGroup.appliances, shared: true),
  // 9 December 2026: "Kleine apparaten", charged on the sun.
  SettingsKeyInfo('smallDevices', _h, ResetGroup.appliances, shared: true),
  SettingsKeyInfo('dryerAway', _h, ResetGroup.appliances, shared: true),
  // Cluster gamma (29 Nov 2026): A-15 "Klaar vóór …" and A-14 the own
  // power limit.
  SettingsKeyInfo('readyBy', _h, ResetGroup.appliances, shared: true),
  SettingsKeyInfo('powerLimitKw', _h, ResetGroup.carBoiler, shared: true),
  // Cluster epsilon (29 Nov 2026): N16, a note line per machine (for
  // whoever stands at it, so shared), and E20 "Jouw systeem" (the
  // installer and the dates of the house's system). SAFE-PAIR (19 Dec
  // 2026; all relevant data shared between housemates): the system is the
  // house's, so it travels too.
  SettingsKeyInfo('machineNotes', _h, ResetGroup.appliances, shared: true),
  SettingsKeyInfo('yourSystem', _h, ResetGroup.roof, shared: true),
  SettingsKeyInfo('openAsks', _l, ResetGroup.none),
  // The messages.
  SettingsKeyInfo('morningNotification', _a, ResetGroup.messages),
  // R8 #9: messages abroad on the home clock, for one zone.
  SettingsKeyInfo('notifyAbroadMin', _a, ResetGroup.messages),
  SettingsKeyInfo('notifyWhen', _a, ResetGroup.messages),
  // GROUP-P (158): the moment chosen before the messages went off.
  SettingsKeyInfo('notifyWhenOff', _a, ResetGroup.messages),
  SettingsKeyInfo('notifyHour', _a, ResetGroup.messages),
  SettingsKeyInfo('notifyMinute', _a, ResetGroup.messages),
  SettingsKeyInfo('eveningNotification', _a, ResetGroup.messages),
  SettingsKeyInfo('nudgeRhythm', _a, ResetGroup.messages),
  SettingsKeyInfo('quietUntil', _a, ResetGroup.home),
  SettingsKeyInfo('eveningHour', _a, ResetGroup.messages),
  SettingsKeyInfo('eveningMinute', _a, ResetGroup.messages),
  SettingsKeyInfo('homecomingHour', _h, ResetGroup.home),
  SettingsKeyInfo('weekHome', _h, ResetGroup.home),
  SettingsKeyInfo('homeDays', _h, ResetGroup.home),
  // Review 5, §3.5: the pause and the away period follow the person;
  // set under "Thuis en weg" (§7).
  SettingsKeyInfo('away', _a, ResetGroup.home),
  // Learned on this phone.
  SettingsKeyInfo('calibration', _l, ResetGroup.none),
  SettingsKeyInfo('calibrationAnsweredDay', _l, ResetGroup.none),
  SettingsKeyInfo('calibrationV2', _l, ResetGroup.none),
  SettingsKeyInfo('yieldFactor', _l, ResetGroup.none),
  SettingsKeyInfo('yieldFactorFor', _l, ResetGroup.none),
  SettingsKeyInfo('yieldFactorDays', _l, ResetGroup.none),
  // "Leren van je omvormer": a choice of this phone, about what it reads
  // itself; a housemate's phone has its own.
  SettingsKeyInfo('learnFromDevice', _l, ResetGroup.none),
  SettingsKeyInfo('runsPerWeek', _l, ResetGroup.appliances),
  // Never shared: a housemate's number would clash with this phone's.
  SettingsKeyInfo('lastCustomApplianceNo', _l, ResetGroup.none),
  // KOPPEL-1: the linked meter and inverter (addresses only, no token).
  // SAFE-PAIR (19 Dec 2026): shared, because a housemate is in the same
  // wifi and reads the same meter itself. Never a token (they live in
  // device_secrets_v1), never a reading; a device that needs a token
  // (HomeWizard API v2) stays out ([sharedSettingsOf]), and a take-over
  // only adds a kind this phone has not linked ([takeOverSettings]).
  SettingsKeyInfo('devices', _h, ResetGroup.roof, shared: true),
  // WITGOED (21 Dec 2026): the Home Connect appliances and picks, no
  // token (that is in device_secrets_v1). In the backup and a phone move;
  // not shared: a housemate links with their own Home Connect login.
  SettingsKeyInfo('homeConnect', _h, ResetGroup.roof),
];

/// The register by key.
final Map<String, SettingsKeyInfo> settingsKeyInfo = {
  for (final k in settingsRegistry) k.key: k,
};

/// The keys shared with the housemates, in register order.
List<String> registeredSharedKeys() => [
      for (final k in settingsRegistry)
        if (k.shared) k.key,
    ];

/// The keys that stay with the app on a switch of house.
List<String> registeredAppWideKeys() => [
      for (final k in settingsRegistry)
        if (k.scope == KeyScope.app) k.key,
    ];
