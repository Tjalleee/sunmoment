import 'dart:convert';
import 'dart:math' show max;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart' show backupSecretsOn, housesEnabled;
import '../core/place_clock.dart' show isoWithZone, phoneDayIso, utcNow;
import '../feedback/error_log.dart';
import 'backup_secrets.dart';
import 'earn_back.dart' show HourlyWorth, earnedBackKey, hourlyWorthKey;
import 'measure_log.dart';
import 'measured_log.dart';
import 'profiles.dart' show Houses, houseKeys;
import 'savings.dart' show currencyDecimals;
import 'settings.dart';
import '../l10n/strings.dart' show S;
import 'shift_log.dart';
import 'high_contrast.dart' show loadHighContrast;
import 'simple_view.dart' show loadSimpleView;
import 'sun_log.dart';
import '../sync/shared_settings.dart' show renewInstallTagKeepingKeys;

/// "Naar een nieuwe telefoon" (top 10, number 5 in
/// internal notes §4.5): everything the user set and
/// logged, as one readable JSON file that the user shares and opens on the
/// new phone. It is also the answer to "download my data".
///
/// Never in the file: the household's key (the new phone pairs again), the
/// purchase or the trial (the store restores the purchase), and what a
/// housemate's phone shared (it comes back with the next sync).
/// [phoneMoveLeftOut] names every stored key that is not in the file, and
/// why.
///
/// The format is versioned ([phoneMoveVersion]); an import checks every
/// part before anything is written.
///
/// r4-p (review 4, #54): with more than one house (data/profiles.dart)
/// the file holds the house in use only, and a file read in replaces the
/// house in use only; the other houses stay as they are. One house per
/// file keeps the format as it was (older versions read it) and a file
/// from a phone with one house fits every house.
///
/// A-09 (cluster delta, 29 November 2026; internal notes
/// "Meerdere huizen in de back-up"): with more than one house the file
/// also has a separate section `houses` with the other houses, each with
/// its name and its own values (the logs and settings of [houseKeys] in
/// [phoneMoveHouseCarried]; never the caches). The house in use stays
/// where it always was, so an older version still reads the file (it
/// skips the section) and the format stays [phoneMoveVersion] 1. Read on
/// a phone with one house (and the houses on), the other houses are
/// added next to it; on a phone with more houses only the house in use
/// is replaced, as before.
///
/// A-11 H3 (cluster delta): reading a file in is done in one go. The
/// checked file goes first to [phoneMoveIncomingKey] (the "half af"
/// mark); then it is written; the mark goes last. A start that finds the
/// mark ([finishPhoneMove], main.dart) writes the file again, so a phone
/// stopped half-way never stays half old, half new.

const phoneMoveFormat = 'sunmoment-export';
const phoneMoveVersion = 1;

/// A file larger than this is not ours (a year of logs is far smaller).
const phoneMoveMaxBytes = 2 * 1024 * 1024;

/// Stored as they are (small strings), under these names in the file.
const _extraKeys = {
  'earnedBack': earnedBackKey,
  'hourlyWorth': hourlyWorthKey,
  'boilerClock': 'boiler_klok_v1',
  // Update 2 (u2house, audit 100 dim. 36): no longer the clock style
  // (clock_style_v1). It follows the phone's own 24-hour switch and
  // language, not a choice of the user; the old phone's style overwrote
  // this phone's and the background messages kept it until a cold start.
  // An older file's 'clockStyle' is ignored.
  //
  // Update 2 (u2house, dim. 36/78/100): the day the app was first used
  // (ui/today/ask_cards.dart firstUseDayKey): a moved, experienced user
  // got the first-week help again. The prices typed for the contract
  // comparison (core/contract_check.dart ComparePrices) and this phone's
  // name for the housemates (sync/phone_name.dart PhoneNames.ownKey):
  // things the user typed.
  'firstUseDay': 'first_use_day_v1',
  'comparePrices': 'contract_compare_v1',
  'phoneName': 'sync_phone_name_v1',
  // C25 (update 1, u1house): this install's tag on its own appliances in
  // the household sync (Household.installTag), and the keys of appliances
  // taken over from a housemate (OwnApplianceKeys). The new phone sends
  // the old phone's runs under the same keys, so housemates (and this
  // phone, while the old one's block is still on the server) count them
  // once.
  'syncTag': 'sync_tag_v1',
  'ownKeys': 'sync_own_keys_v1',
  // Backup check (19 Dec 2026, "worden al deze koppelingen meegenomen in
  // de back-up?"): the smart plug per appliance (devices/smart_plug.dart),
  // home-network addresses the user typed, as the linked devices in
  // settings_v1 are. Never in the household sync.
  'smartPlugs': 'smartPlugHosts',
  // Grafieken (owner, 21 Dec 2026: the measurements "tot op zekere
  // hoogte" in the backup): the measured kWh per day of 35 days
  // (data/measure_log.dart), a few kB. The 5-minute bins stay out.
  'measureDays': 'measure_days_v1',
};

/// a25fix5 (asks-3): answers that are kept as a bool, a number or a
/// list, not as a string: in the file as text ([_typedText]), under these
/// names. "Woon je niet alleen?" closed (ui/today/household_ask.dart
/// householdAskKey), the rating steps asked (feedback/review_ask.dart
/// reviewAskedKey) and the hints closed (ui/today/hints.dart hintsKey):
/// each promises "once", and the runs that make them due come along.
///
/// Backup audit (24 November 2026, "komt alles wat je kiest in de
/// back-up?"): three more of the user's own choices, outside settings_v1.
/// "Niet meer tonen" under the yield link (ui/today/extras.dart
/// yieldLinkOffKey), the tips answered "Niet voor mij" or "Doe ik"
/// (ui/today/tariff_day.dart, core/tips.dart TipState) and "Eenvoudige
/// weergave" (data/simple_view.dart) and "Meer contrast"
/// (data/high_contrast.dart): a look the person chose, as the
/// language and the theme in settings_v1 (still never shared with the
/// housemates). Like the others here, a file without them (made before
/// they were carried) leaves this phone's as they are, so the format
/// stays [phoneMoveVersion] 1 and older files still read.
const _typedKeys = {
  'householdAskClosed': 'household_ask_closed_v1',
  'reviewAsked': 'review_asked_v1',
  'hints': 'hints_v1',
  'yieldLinkOff': 'yield_link_off_v1',
  'simpleView': 'simple_view_v1',
  'highContrast': 'high_contrast_v1',
  'tips': 'tips_v1',
};

/// What a typed extra must look like in the file ([_typedKeys]).
bool _typedValid(String name, String v) {
  switch (name) {
    case 'householdAskClosed':
    case 'yieldLinkOff':
      return v == 'true';
    case 'simpleView':
    case 'highContrast':
      return v == 'true' || v == 'false';
    case 'reviewAsked':
      return RegExp(r'^[0-9]{1,4}$').hasMatch(v);
    case 'tips':
      // TipState.toJson: 'never' a list of tip names, 'done' a name per
      // day, the tip shown and its day.
      try {
        final j = jsonDecode(v);
        if (j is! Map || v.length > 4096) return false;
        final never = j['never'], done = j['done'];
        return (never == null ||
                never is List && never.every((e) => e is String)) &&
            (done == null ||
                done is Map && done.values.every((e) => e is String)) &&
            (j['shown'] == null || j['shown'] is String) &&
            (j['shownDay'] == null || j['shownDay'] is String);
      } catch (_) {
        return false;
      }
    default:
      // A JSON list of hint ids, each closed for good or first shown on
      // one day ('nacht', 'balkon@2026-11-07').
      try {
        final j = jsonDecode(v);
        final id = RegExp(r'^[A-Za-z0-9_.:-]{1,64}(@\d{4}-\d{2}-\d{2})?$');
        return j is List &&
            j.length <= 200 &&
            j.every((e) => e is String && id.hasMatch(e));
      } catch (_) {
        return false;
      }
  }
}

/// The typed extra [name] as text, or null when it is not set.
Future<String?> _typedText(SharedPreferencesAsync prefs, String name) async {
  final key = _typedKeys[name]!;
  switch (name) {
    case 'householdAskClosed':
    case 'yieldLinkOff':
      return await prefs.getBool(key) == true ? 'true' : null;
    case 'simpleView':
    case 'highContrast':
      // Absent is "off": the file says so too, so a backup made with the
      // simple view off turns it off again when read back.
      return await prefs.getBool(key) == true ? 'true' : 'false';
    case 'reviewAsked':
      return (await prefs.getInt(key))?.toString();
    case 'tips':
      return prefs.getString(key);
    default:
      final list = await prefs.getStringList(key);
      return list == null ? null : jsonEncode(list);
  }
}

/// Writes the typed extra [name] from its text [v] (null: removes it).
Future<void> _writeTyped(
    SharedPreferencesAsync prefs, String name, String? v) async {
  final key = _typedKeys[name]!;
  if (v == null) return prefs.remove(key);
  switch (name) {
    case 'householdAskClosed':
    case 'yieldLinkOff':
      return prefs.setBool(key, true);
    case 'simpleView':
    case 'highContrast':
      // As data/simple_view.dart stores it: off is no value.
      return v == 'true' ? prefs.setBool(key, true) : prefs.remove(key);
    case 'reviewAsked':
      return prefs.setInt(key, int.parse(v));
    case 'tips':
      return prefs.setString(key, v);
    default:
      return prefs.setStringList(
          key, (jsonDecode(v) as List).cast<String>().toList());
  }
}

/// What an extra must look like to be written ([_extraKeys]); others any
/// string.
final _extraPatterns = {
  'syncTag': RegExp(r'^[0-9a-f]{8}$'),
  'firstUseDay': RegExp(r'^\d{4}-\d{2}-\d{2}$'),
  // No control characters; PhoneNames.clean trims it on use.
  'phoneName': RegExp(r'^[^\x00-\x1f\x7f]{1,64}$'),
  // A JSON object; SmartPlugs.load keeps home-network hosts only.
  'smartPlugs': RegExp(r'^\{[^\x00-\x1f\x7f]{0,4000}\}$'),
  // A JSON object; MeasureLog leaves out what is no measured day.
  'measureDays': RegExp(r'^\{[^\x00-\x1f\x7f]{0,20000}\}$'),
};

/// Update 2 (u2house): extras this phone keeps when a file does not have
/// them: its own install tag (a file without one comes from before C25;
/// the tag is this install's, not the house's) and its name for the
/// housemates (a name given here is not undone by an older file). Every
/// other extra the
/// file lacks is removed, as the logs are ("none in the file: none on this
/// phone"), so a phone already in use does not mix its own leftovers
/// (an hourly worth, a closed "terugverdiend", an own appliance's
/// housemate key) with the file's house.
const _keptWhenMissing = {'syncTag', 'phoneName', 'measureDays'};

/// Far in the past: the first week of use long over (as ask_cards.dart).
const _usedBefore = '2000-01-01';

/// Update 2 (u2house): the first-use day for a file that has none (made
/// before it was carried): the earliest day in its logs, or [_usedBefore]
/// when only the cheap-hours log has runs; null for a file without runs
/// (a new phone's first week is still to come).
String? _firstUseFromLogs(PhoneMoveData d) {
  String? first;
  for (final e in d.sunLog?.own ?? const <String>[]) {
    final day = e.length >= 10 ? e.substring(0, 10) : null;
    if (day != null && (first == null || day.compareTo(first) < 0)) {
      first = day;
    }
  }
  if (first != null) return first;
  final shift = d.shiftLog?['e'];
  if (shift is List && shift.isNotEmpty) return _usedBefore;
  return null;
}

const _settingsKey = 'settings_v1'; // Settings._key
const _yieldKey = 'yield_log_v1';

/// Why a file cannot be read in.
enum PhoneMoveError {
  /// Not JSON, or not a JSON object.
  notJson,

  /// JSON, but not a SunMoment file.
  notOurs,

  /// Made by a newer version of the app.
  newer,

  /// A SunMoment file whose settings or logs are damaged.
  damaged,

  /// Too large to be ours.
  tooBig,
}

class PhoneMoveException implements Exception {
  final PhoneMoveError error;
  const PhoneMoveException(this.error);
  @override
  String toString() => 'PhoneMoveException(${error.name})';
}

/// A checked file, ready to be written ([apply]).
class PhoneMoveData {
  final Settings settings;
  final Map<String, dynamic> settingsJson;
  final SunLog? sunLog;
  final Map<String, dynamic>? yieldLog;
  final Map<String, dynamic>? shiftLog;

  /// GROUP-X (angle 236): what a linked meter measured (data/
  /// measured_log.dart), when the file has it. Files made before 17
  /// November 2026 have none.
  final MeasuredLog? measuredLog;
  final Map<String, String> extras;

  /// When the file was made (UTC), if it says.
  final DateTime? createdUtc;

  /// A-09: the file's own name for its house in use, and its other
  /// houses (none for a file from a phone with one house, or made before
  /// 29 November 2026).
  final String? houseName;
  final List<PhoneMoveHouse> houses;

  /// A-11 H3: the file's text as read (kept under [phoneMoveIncomingKey]
  /// while it is written).
  final String? text;

  /// P045-2 (honderd perspectieven): the one setting of the file this
  /// version could not read; it went back to its default. Said once on
  /// Today after the move, as at a safe start ([Settings.resetFieldKey]).
  final String? rescuedField;

  /// Back-up koppelsleutels ([kBackupSecrets]): the file's encrypted
  /// device keys (data/backup_secrets.dart), when it has them in a form
  /// this version can open. [applyPhoneMove] never writes them: after the
  /// move the screen asks for the passphrase (ui/move_and_shade.dart).
  final BackupSecretsBox? deviceSecrets;

  /// The names the old phone kept device keys under
  /// ([backupSecretNamesSection]), also without the passphrase: after the
  /// move the screen names the links whose key did not come back.
  final List<String> deviceKeyNames;

  const PhoneMoveData({
    required this.settings,
    required this.settingsJson,
    this.sunLog,
    this.yieldLog,
    this.shiftLog,
    this.measuredLog,
    this.extras = const {},
    this.createdUtc,
    this.houseName,
    this.houses = const [],
    this.text,
    this.rescuedField,
    this.deviceSecrets,
    this.deviceKeyNames = const [],
  });
}

/// A-09: another house of the file: its name and its stored values (the
/// keys of [phoneMoveHouseCarried], with their types as stored).
class PhoneMoveHouse {
  final String name;
  final Map<String, Object> values;
  const PhoneMoveHouse(this.name, this.values);
}

/// A-09 (cluster delta, 29 Nov 2026): what the `houses` section carries
/// of another house ([houseKeys]): what the user set and logged there.
/// Every house key is in this set or in [phoneMoveHouseNotCarried], never
/// in both (test/backup_scope_test.dart), so a new house key cannot
/// silently miss the backup.
const Set<String> phoneMoveHouseCarried = {
  'settings_v1',
  'sun_log_v2',
  // The sun log's older forms: a house not opened since that update has
  // only these, so they are its log.
  'sun_log_v1',
  'sun_log_starts_v1',
  'sun_log_kwh_v1',
  'sun_log_foreign_kwh_v1',
  'sun_log_lifetime_v1',
  'shift_log_v1',
  'yield_log_v1',
  'measured_sun_v1',
  'measure_days_v1',
  'earned_back_v1',
  'hourly_worth_v1',
  'boiler_klok_v1',
  'contract_compare_v1',
  // Review-N3188 (19 Dec 2026): each house's smart plugs, as the house in use
  // carries its own ([_extraKeys] 'smartPlugs').
  'smartPlugHosts',
};

/// A-09: the house keys the `houses` section leaves out, as the file
/// leaves them out of the house in use ([phoneMoveLeftOut]): caches that
/// are fetched again, today only, and this phone's network log.
const Set<String> phoneMoveHouseNotCarried = {
  'measure_bins_v1',
  'measure_mates_v1',
  'day_skips_v2',
  'day_skips_v1',
  'dk_grid_file_v1',
  'net_log_v1',
  'forecast_cache_v1',
  'price_files_v1',
  'tibber_prices_v1',
  'home_prices_v1',
  'world_pack_v1',
  'world_pack_v3',
  // Tester kHouses / L12 (30 Nov 2026): house keys since then, left out of
  // the file for the house in use too ([phoneMoveLeftOut]).
  'settings_before_take_v1',
  'prices_seen_v1',
  'uur_geen_prijzen_gezien_v1',
  'grey_run_v1',
  'advice_shift_v1',
  'plan_anchor_v1',
  'settings_reset_field_v1',
  'settings_reset_seen_v1',
};

/// A-09: at most this many other houses are read from a file.
const _maxFileHouses = 20;

/// A-09: a stored value as the file holds it: its type and the value
/// (as a house's copy keeps it, data/profiles.dart).
Object _tagged(Object v) => switch (v) {
      String() => ['s', v],
      bool() => ['b', v],
      int() => ['i', v],
      double() => ['d', v],
      List() => ['l', [for (final x in v) '$x']],
      _ => ['s', '$v'],
    };

/// A-09: the value of a tagged pair from a file; null when it is not one.
Object? _untagged(Object? t) {
  if (t is! List || t.length != 2) return null;
  final v = t[1];
  return switch (t[0]) {
    's' when v is String => v,
    'b' when v is bool => v,
    'i' when v is int => v,
    'd' when v is num => v.toDouble(),
    'l' when v is List && v.every((x) => x is String) =>
      v.cast<String>().toList(),
    _ => null,
  };
}

/// 17.17.2: the other houses part of [buildPhoneMoveFile]; tests set one
/// that throws.
@visibleForTesting
Future<Map<String, dynamic>?> Function() phoneMoveHousesPart = _housesPart;

/// A-09: the other houses of this phone for the file; null with one
/// house. A house whose copy cannot be read is left out (logged).
Future<Map<String, dynamic>?> _housesPart() async {
  final hs = await Houses.load();
  if (!hs.several) return null;
  final others = <Map<String, dynamic>>[];
  for (final h in hs.list) {
    if (h.id == hs.activeId) continue;
    final copy = await Houses.copyOf(h.id);
    if (copy == null) continue;
    others.add({
      'name': h.name,
      'values': {
        for (final e in copy.entries)
          if (phoneMoveHouseCarried.contains(e.key)) e.key: _tagged(e.value),
      },
    });
  }
  return {
    'inUse': ?hs.active?.name,
    'others': others,
  };
}

/// A-09: the `houses` section of a file, checked. What is not right is
/// left out (a house without readable settings, a value of the wrong
/// type, a key that is no house key); the rest of the file is not
/// affected.
(String?, List<PhoneMoveHouse>) _readHouses(Object? part) {
  if (part is! Map) return (null, const []);
  final inUse = part['inUse'];
  final houses = <PhoneMoveHouse>[];
  final others = part['others'];
  if (others is List) {
    for (final o in others.take(_maxFileHouses)) {
      if (o is! Map || o['name'] is! String || o['values'] is! Map) continue;
      final values = <String, Object>{};
      for (final e in (o['values'] as Map).entries) {
        if (!phoneMoveHouseCarried.contains(e.key)) continue;
        final v = _untagged(e.value);
        if (v != null && _houseValueFits('${e.key}', v)) {
          values['${e.key}'] = v;
        }
      }
      final settings = values['settings_v1'];
      if (settings is! String) continue;
      try {
        final j = jsonDecode(settings);
        if (j is! Map<String, dynamic> || Settings.readOrRescue(j) == null) {
          continue;
        }
      } catch (_) {
        continue;
      }
      houses.add(PhoneMoveHouse(o['name'] as String, values));
    }
  }
  return (inUse is String ? inUse : null, houses);
}

/// Review 17.8.1: a value of another house only with the type its key is
/// stored as (the two sun log totals are numbers, every other carried key
/// is text), and the two logs with the light checks of the house in use
/// ([readPhoneMoveFile]). What does not fit stays out; the house still
/// comes.
bool _houseValueFits(String key, Object v) {
  switch (key) {
    case 'sun_log_kwh_v1':
      return v is double;
    case 'sun_log_lifetime_v1':
      return v is int;
  }
  if (v is! String) return false;
  if (key != 'yield_log_v1' && key != 'shift_log_v1') return true;
  final Object? j;
  try {
    j = jsonDecode(v);
  } catch (_) {
    return false;
  }
  if (j is! Map) return false;
  if (key == 'shift_log_v1') return j['e'] == null || j['e'] is List;
  for (final k in ['expected', 'actual', 'shown']) {
    final m = j[k];
    if (m != null && (m is! Map || m.values.any((x) => x is! num))) {
      return false;
    }
  }
  return true;
}

/// The file's name: "sunmoment-2026-11-07.json", by the phone's own date
/// as the backup files ([autoBackupDay]; P045-5, honderd perspectieven:
/// it was the UTC date, a day off late in the evening).
String phoneMoveFileName(DateTime utc) => 'sunmoment-${phoneDayIso(utc)}.json';

/// The file as text, from what is stored on this phone. [note] is a line
/// for whoever opens the file (in the app's language). [onHousesMissing]
/// (17.17.2) is called when this phone has more houses but they could not
/// be put in the file, so the user can be told. [onKeysMissing]: the
/// backup of device keys is on (or the secure storage could not say), but
/// the keys could not be put in this time.
Future<String> buildPhoneMoveFile(
    {required String note,
    void Function()? onHousesMissing,
    void Function()? onKeysMissing}) async {
  final prefs = SharedPreferencesAsync();
  // Settings live in the older store (Settings.load).
  final settingsRaw =
      (await SharedPreferences.getInstance()).getString(_settingsKey);
  Map<String, dynamic>? settings;
  if (settingsRaw != null) {
    settings = jsonDecode(settingsRaw) as Map<String, dynamic>;
    // C46 (update 1, u1house): settings with one field this version cannot
    // read run fine here (the safe start, Settings.load) but are stored
    // as they were: the file gets them as the app runs with them.
    if (Settings.readOrRescue(settings) case (final s, final String _)?) {
      settings = s.toJson();
    }
  }
  final sun = await SunLog.load();
  Map<String, dynamic>? map(String? raw) {
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw);
      return j is Map<String, dynamic> ? j : null;
    } catch (_) {
      return null;
    }
  }

  final yields = map(await prefs.getString(_yieldKey));
  final shift = _readableShift(map(await ShiftLog.read()));
  // GROUP-X (angle 236): the measured own sun is shown in "Je besparing"
  // (with its switch on), so it is in the file too.
  Map<String, double>? measured;
  try {
    final m = (await MeasuredLog.load()).toJson();
    if (m.isNotEmpty) measured = m;
  } catch (_) {
    // A log that cannot be read is left out of the move.
  }
  final extras = <String, String>{};
  for (final e in _extraKeys.entries) {
    try {
      final v = await prefs.getString(e.value);
      if (v != null) extras[e.key] = v;
    } catch (_) {
      // A key that cannot be read is left out of the move.
    }
  }
  // a25fix5 (asks-3): the answers kept as a bool, number or list.
  for (final name in _typedKeys.keys) {
    try {
      final v = await _typedText(prefs, name);
      if (v != null) extras[name] = v;
    } catch (_) {
      // A key that cannot be read is left out of the move.
    }
  }
  // A-09: the other houses, when there are more.
  Map<String, dynamic>? houses;
  try {
    houses = await phoneMoveHousesPart();
  } catch (e) {
    await logError('move.houses', e, typeOnly: true);
    onHousesMissing?.call();
  }
  // Back-up koppelsleutels: the names of the device keys, and the keys
  // themselves encrypted only when the user turned it on.
  final deviceParts =
      await BackupSecrets.fileParts(onUnreadable: onKeysMissing);
  return phoneMoveText(
    note: note,
    createdUtc: utcNow(),
    settings: settings,
    sunLog: sun.ownPart(),
    yieldLog: yields,
    shiftLog: shift,
    measuredLog: measured,
    extras: extras,
    houses: houses,
    deviceParts: deviceParts,
  );
}

/// GROUP-X (angle 239): the cheap-hours log as the file holds it: each
/// start as ISO 8601 in UTC, not as milliseconds since 1970
/// ([ShiftEntry.toFileJson]). What is no entry stays as it is (the import
/// checks it).
Map<String, dynamic>? _readableShift(Map<String, dynamic>? log) {
  // The housemates' runs come back with the next sync.
  log?.remove(ShiftLog.matesField);
  final es = log?['e'];
  if (log == null || es is! List) return log;
  return {
    ...log,
    'e': [for (final e in es) ShiftEntry.fromJson(e)?.toFileJson() ?? e],
  };
}

/// The file's text from its parts (pretty-printed, readable).
String phoneMoveText({
  required String note,
  required DateTime createdUtc,
  required Map<String, dynamic>? settings,
  Map<String, dynamic>? sunLog,
  Map<String, dynamic>? yieldLog,
  Map<String, dynamic>? shiftLog,
  Map<String, double>? measuredLog,
  Map<String, String> extras = const {},
  Map<String, dynamic>? houses,
  Map<String, Object> deviceParts = const {},
}) =>
    const JsonEncoder.withIndent('  ').convert({
      'format': phoneMoveFormat,
      'version': phoneMoveVersion,
      'createdUtc': createdUtc.toUtc().toIso8601String(),
      'note': note,
      // Plain words for whoever reads the file.
      'notIncluded': const [
        'household key (pair the new phone again)',
        'purchase and trial (restore the purchase in the store)',
        "housemates' runs (they come back after pairing)",
      ],
      'settings': ?settings,
      'sunLog': ?sunLog,
      'yieldLog': ?yieldLog,
      'shiftLog': ?shiftLog,
      'measuredLog': ?measuredLog,
      if (extras.isNotEmpty) 'other': extras,
      // Back-up koppelsleutels (data/backup_secrets.dart): the key names,
      // and the keys only encrypted; an older version skips both.
      ...deviceParts,
      // A-09: last, and only with more than one house.
      'houses': ?houses,
    });

/// Reads and checks a file; throws [PhoneMoveException] when it cannot be
/// used. Nothing is written.
PhoneMoveData readPhoneMoveFile(String text) {
  // Cycle 2, round 6: a file saved again by an editor (Windows Notepad,
  // some mail apps) can start with a byte-order mark, which jsonDecode
  // refuses: "Dit is geen SunMoment-bestand" for our own file.
  if (text.startsWith('\uFEFF')) text = text.substring(1);
  if (utf8.encode(text).length > phoneMoveMaxBytes) {
    throw const PhoneMoveException(PhoneMoveError.tooBig);
  }
  Object? j;
  try {
    j = jsonDecode(text);
  } catch (_) {
    throw const PhoneMoveException(PhoneMoveError.notJson);
  }
  if (j is! Map<String, dynamic>) {
    throw const PhoneMoveException(PhoneMoveError.notJson);
  }
  if (j['format'] != phoneMoveFormat) {
    throw const PhoneMoveException(PhoneMoveError.notOurs);
  }
  final version = j['version'];
  if (version is! int || version < 1) {
    throw const PhoneMoveException(PhoneMoveError.notOurs);
  }
  if (version > phoneMoveVersion) {
    throw const PhoneMoveException(PhoneMoveError.newer);
  }
  final settingsJson = j['settings'];
  if (settingsJson is! Map<String, dynamic>) {
    throw const PhoneMoveException(PhoneMoveError.damaged);
  }
  // C46 (update 1, u1house): as the safe start reads stored settings:
  // one field this version cannot read goes back to its default, and the
  // rest of the file still comes along.
  final read = Settings.readOrRescue(settingsJson);
  if (read == null) throw const PhoneMoveException(PhoneMoveError.damaged);
  final settings = read.$1;
  final file = j;
  Map<String, dynamic>? part(String key) {
    final v = file[key];
    if (v == null) return null;
    if (v is! Map<String, dynamic>) {
      throw const PhoneMoveException(PhoneMoveError.damaged);
    }
    return v;
  }

  SunLog? sun;
  final sunJson = part('sunLog');
  if (sunJson != null) {
    try {
      sun = SunLog.fromOwnPart(sunJson);
    } catch (_) {
      throw const PhoneMoveException(PhoneMoveError.damaged);
    }
  }
  final yields = part('yieldLog');
  if (yields != null) {
    // c5pkg3: 'shown', what the app expected as the user saw it.
    for (final k in ['expected', 'actual', 'shown']) {
      final m = yields[k];
      if (m != null && (m is! Map || m.values.any((v) => v is! num))) {
        throw const PhoneMoveException(PhoneMoveError.damaged);
      }
    }
  }
  final shift = part('shiftLog');
  if (shift != null && shift['e'] != null && shift['e'] is! List) {
    throw const PhoneMoveException(PhoneMoveError.damaged);
  }
  // A number such as 1e999 reads as Infinity and cannot be written
  // again: say the file is damaged now, not 'could not save' later.
  try {
    jsonEncode(yields);
    jsonEncode(shift);
  } catch (_) {
    throw const PhoneMoveException(PhoneMoveError.damaged);
  }
  // GROUP-X: optional; what cannot be a measured day is left out.
  final measuredJson = part('measuredLog');
  final measured =
      measuredJson == null ? null : MeasuredLog.fromJson(measuredJson);
  final extras = <String, String>{};
  final other = j['other'];
  if (other is Map) {
    for (final k in _extraKeys.keys) {
      final v = other[k];
      if (v is String && (_extraPatterns[k]?.hasMatch(v) ?? true)) {
        extras[k] = v;
      }
    }
    // a25fix5 (asks-3): only in the exact form they are written in.
    for (final k in _typedKeys.keys) {
      final v = other[k];
      if (v is String && _typedValid(k, v)) extras[k] = v;
    }
  }
  final created = j['createdUtc'];
  final (houseName, houses) = _readHouses(j['houses']);
  return PhoneMoveData(
    settings: settings,
    settingsJson: settingsJson,
    sunLog: sun,
    yieldLog: yields,
    shiftLog: shift,
    measuredLog: measured,
    extras: extras,
    createdUtc: created is String ? DateTime.tryParse(created) : null,
    houseName: houseName,
    houses: houses,
    text: text,
    rescuedField: read.$2,
    // Optional: a section this version cannot open is left out, the rest
    // of the file still comes.
    deviceSecrets: BackupSecretsBox.fromJson(j[backupSecretsSection]),
    deviceKeyNames: backupSecretNamesFrom(j[backupSecretNamesSection]),
  );
}

/// Thrown by [applyPhoneMove] when this phone could not store the file
/// (a full phone): the file itself is fine. What was there before is put
/// back.
class PhoneMoveWriteError implements Exception {
  final Object cause;
  const PhoneMoveWriteError(this.cause);
  @override
  String toString() => 'PhoneMoveWriteError($cause)';
}

/// The stored values [applyPhoneMove] writes, in the async store.
const _moveKeys = ['sun_log_v2', _yieldKey, 'shift_log_v1', 'measured_sun_v1'];

/// Backup audit (24 November 2026): every stored key the file carries
/// (the automatic backup, data/auto_backup.dart, writes this same file).
/// test/backup_scope_test.dart checks that every stored key of the app
/// (internal notes §4 and the key constants in lib) is here or in
/// [phoneMoveLeftOut], so a new setting cannot silently miss the backup.
final Set<String> phoneMoveKeys = {
  _settingsKey,
  ..._moveKeys,
  ..._extraKeys.values,
  ..._typedKeys.values,
};

/// Backup audit (24 November 2026): the stored keys that are not in the
/// file, each with why. `*` and `<id>` stand for any text. The letter
/// says what it is: (b) learned or derived on this phone, (c) technical
/// or a cache (fetched or worked out again), (d) per phone by design.
/// A new key that holds something the user chose or typed belongs in the
/// file ([_extraKeys], [_typedKeys] or settings_v1), not here.
const Map<String, String> phoneMoveLeftOut = {
  // (d) The purchase and the trial: the store restores the purchase.
  'access_*': '(d) purchase and trial; the store restores the purchase',
  'access_v2': '(d) purchase and trial; the store restores the purchase',
  'refund_notice_v1': '(d) about the purchase on this phone',
  'trial_soon_notice_v1': '(d) about the trial on this phone',
  'trial_result_v1': '(d) the trial\'s result, with the trial',
  'free_on_request_v1': '(d) owner, 23 Nov 2026: "Gratis gebruiken" is '
      'chosen per phone, never in the file (one tap on the new phone)',
  'free_ask_v1': '(d) owner, 19 Dec 2026: the monthly question after '
      '"Gratis gebruiken", per phone like that choice',
  // (d) The household: the new phone pairs again; housemates' data comes
  // back with the next sync.
  'household_v1': '(d) the household key: pair the new phone again',
  'phone_move_keys_v1': '(d) a move\'s encrypted device keys, until their '
      'passphrase was asked on this phone',
  'household_leave_v1': '(d) household sync state of this phone',
  'household_relink_v1': '(d) household sync state of this phone',
  'sync_last_put_v1': '(d) household sync state of this phone',
  'household_share_settings_v1': '(d) whether this phone shares its '
      'settings in the household; the new phone pairs again',
  'household_share_measure_v1': '(d) whether this phone shares its '
      'measurements in the household; the new phone pairs again',
  'household_shared_settings_v1': '(d) from a housemate; comes back by sync',
  'household_settings_changed_v1': '(d) a housemate\'s change (card)',
  'household_settings_what_v1': '(d) a housemate\'s change (card)',
  'household_settings_mate_keys_v1': '(d) a housemate\'s change (card)',
  'household_settings_by_them_v1': '(d) a housemate\'s change (card)',
  'sync_other_names_v1': '(d) the housemates\' names; come back by sync',
  'sync_moved_by_v1': '(d) who made a new pairing code (card); comes back by sync',
  // (d) Other houses (r4-p; kHouses off for 1.0). A-09 (29 Nov 2026):
  // not as stored keys; the names and the carried values of the other
  // houses are in the file's own `houses` section (phoneMoveHouseCarried).
  'houses_v1': '(d) the list of houses; the names are in the section '
      '"houses" of the file',
  'house_<id>_v1': '(d) another house\'s copy as stored; its values '
      '(without caches) are in the section "houses" of the file',
  'houses_switching_v1': '(c) a switch of house half-way on this phone',
  'houses_v1_corrupt': '(c) a copy of a list of houses that could not be '
      'read',
  'house_<id>_v1_corrupt': '(c) a copy of a house that could not be read',
  // A-11 H3 (29 Nov 2026): the file being read in.
  'phone_move_incoming_v1': '(c) a file being read in on this phone, '
      'finished at the next start',
  // A-11 H5 (29 Nov 2026).
  'sync_mate_at_v1': '(d) household sync state of this phone: the newest '
      'block seen per housemate',
  // Battery review (Dec 2026): the battery card answers this phone's own
  // battery setting; the new phone asks again.
  'battery_advice_closed_v1': '(d) a card about this phone\'s battery '
      'setting, closed on this phone',
  // The app's own pipeline run: when this phone last tried it.
  'pipeline_tried_v1': '(c) when this phone last ran the pipeline itself',
  // A-10 (29 Nov 2026): the background backup's hand-off to Android.
  'auto_backup_request_v1': '(c) a question of the background backup to '
      'the folder, gone once answered',
  'auto_backup_answer_v1': '(c) the folder\'s answer to the background '
      'backup, gone once read',
  // Batch UI (P071-0): a rating to ask once on this phone, the next time
  // the app comes to the front.
  'review_after_earned_v1': '(c) a rating question still to come on this '
      'phone (feedback/review_ask.dart); gone once asked',
  // (d) This phone itself.
  'auto_backup_v1': '(d) the folder permission is this phone\'s; switch '
      'it on again on the new phone',
  'device_secrets_v1.*': '(d) device tokens: secrets, never in plain text; '
      'only encrypted and optional, in the section "deviceSecrets" '
      '(data/backup_secrets.dart, test versions); their names (no key) in '
      '"deviceKeyNames", so the new phone names the links to sign in again',
  'backup_secrets_v1': '(d) this phone\'s key for that section, made from '
      'the passphrase; in the secure storage, never in a file',
  // EIGEN-PRIJS (21 Dec 2026): the Tibber login, stored as
  // device_secrets_v1.tibber.oauth (the key constant names the part
  // after the prefix).
  'tibber.oauth': '(d) the own Tibber login: a secret in device_secrets_v1, '
      'never in plain text; only encrypted and optional in "deviceSecrets", '
      'else log in again',
  'phone_move_todo_v1': '(d) what is still to do on this phone',
  'phone_move_was_linked_v1':
      '(d) whether the old phone was linked, for what is still to do here',
  'settings_before_take_v1': '(d) undo of "instellingen overnemen" here',
  'device_trial_notice_seen_v1': '(d) test builds only',
  // K9 (advice step 5.3): the hint before the first link was read here.
  'device_own_notice_seen_v1': '(d) the hint before linking, read on this '
      'phone',
  'widget_pin_hint_dismissed': '(d) the widget is placed per phone',
  'log_damage_seen_v1': '(c) the note about a damaged log on this phone was '
      'read',
  // (b) Derived from the phone, not chosen.
  'clock_style_v1': '(b) follows the phone\'s own 12/24 h setting',
  // (c) Logs and safe start of this phone.
  'error_log_v1': '(c) this phone\'s error log',
  'error_counts_v1': '(c) this phone\'s error log',
  'net_log_v1': '(c) this phone\'s network log',
  'crash_report_due_v1': '(c) this phone\'s crash card',
  'crash_report_offered_v1': '(c) this phone\'s crash card',
  'app_migrations_v1': '(c) migration steps done on this phone',
  'settings_reset_field_v1': '(c) safe start on this phone',
  'settings_reset_seen_v1': '(c) safe start on this phone',
  '*_corrupt_backup': '(c) a copy of a value that could not be read',
  'pipeline_ran_v1': '(c) background bookkeeping',
  'last_background_run': '(c) background bookkeeping',
  'registered_for_v1': '(c) background bookkeeping',
  // (c) Caches: fetched or worked out again.
  'forecast_cache_v1': '(c) cache, fetched again',
  'world_pack_v1': '(c) cache, fetched again',
  'world_pack_v3': '(c) cache, fetched again',
  'price_files_v1': '(c) cache, fetched again',
  'tibber_prices_v1': '(c) cache of the own Tibber prices, fetched again',
  'home_prices_v1': '(c) cache of the prices of evcc or an AMS reader at home, read again',
  'dk_grid_file_v1': '(c) cache, fetched again',
  'typical_year_v1': '(c) cache, worked out again',
  'rule_revocations_v1': '(c) signed list, fetched again',
  'rule_revocations_checked_v1': '(c) time of the last ask, asked again',
  'brand_off_v1': '(c) the list of brands switched off, fetched again',
  'brand_off_checked_v1': '(c) time of the last ask, asked again',
  'price_quality_v1': '(c) quality file of the price estimate, fetched '
      'again',
  'price_history_v1': '(c) means of fetched prices, built up again',
  'zn_*': '(c) widget and shortcut texts, written again from the plan',
  // (c) The sun log's older form, taken into sun_log_v2 once.
  'sun_log_v1': '(c) older form of sun_log_v2',
  'sun_log_starts_v1': '(c) older form of sun_log_v2',
  'sun_log_kwh_v1': '(c) older form of sun_log_v2',
  'sun_log_foreign_kwh_v1': '(c) older form of sun_log_v2',
  'sun_log_lifetime_v1': '(c) older form of sun_log_v2',
  // (b) Today only: "Vandaag niet" and "Al gedaan" of today.
  'day_skips_v2': '(b) about today only',
  'day_skips_v1': '(b) about today only (older form)',
  // wijziging (N8, kAdviceShiftLine): what Today advised last today.
  'advice_shift_v1':
      '(b) about today and tomorrow only: the starts Today saw last',
  // Ronde 6, groep AC (kStickyPlan): the window and starts advised.
  'plan_anchor_v1':
      '(b) about today and tomorrow only: the window and starts advised',
  // (c) Message bookkeeping: the messages set on this phone.
  'morning_at_v1': '(c) messages set on this phone',
  'morning_sent_v1': '(c) messages set on this phone',
  'evening_at_v1': '(c) messages set on this phone',
  'evening_sent_v1': '(c) messages set on this phone',
  'message_until_v1': '(c) messages set on this phone',
  'weekly_for_v1': '(c) messages set on this phone',
  'ios_categories_v1': '(c) messages set on this phone',
  'avond_channel_removed_v1': '(c) the old evening channel was removed '
      'on this phone',
  'start_ahead_v1': '(c) messages set on this phone',
  'start_nudge_args_v1': '(c) messages set on this phone',
  'start_nudge_at_v1': '(c) messages set on this phone',
  'cheap_now_at_v1': '(c) messages set on this phone',
  'price_alert_v1': '(c) messages set on this phone',
  'month_for_v1': '(c) messages set on this phone',
  'sun_back_msg_v1': '(c) messages set on this phone',
  'timer_reminder_v1': '(c) a reminder set on this phone',
  'nudge_days_v1': '(c) messages set on this phone (weekly budget)',
  'nudge_at_v1': '(c) messages set on this phone (weekly budget)',
  'ahead_set_v1': '(c) messages set on this phone',
  'missed_messages_v1': '(c) messages set on this phone that never showed',
  'messages_blocked_v1': '(c) whether this phone blocked the messages',
  'morning_why_v1': '(c) why a message was (not) set here',
  // Grafieken (21 Dec 2026, data/measure_log.dart): the charts' 5-minute
  // means of 48 hours; the kWh per day are in the file ('measureDays').
  'measure_bins_v1': '(c) 48 hours of 5-minute measurements; measured '
      'again, too large for the file',
  'measure_mates_v1': '(d) what housemates measured; comes back by sync',
  // (b) Learned from the use of this phone.
  'opened_at_v1': '(b) when the app was last opened here',
  'auto_quiet_v1': '(b) messages stopped by themselves here',
  'quiet_spring_v1': '(b) the one spring message while messages are '
      'stopped here',
  'steady_sun_v1': '(b) learned streak on this phone',
  'steady_quiet_days_v1': '(b) learned streak on this phone',
  'timers_answered_day_v1': '(b) one ask card a day',
  // (b) One-off cards and notices: at most shown once more on a new
  // phone. (Those that promise "never again" are in the file:
  // hints_v1, household_ask_closed_v1, review_asked_v1,
  // yield_link_off_v1, tips_v1.)
  'first_week_card_closed_v1':
      '(b) first week follows first_use_day_v1, which is in the file',
  'grey_run_v1': '(b) today\'s card memory',
  'hint_of_day_v1': '(b) today\'s card memory',
  'record_day_v1': '(b) today\'s card memory',
  'today_box_v1': '(b) today\'s card memory',
  'month_card_closed_v1': '(b) one month\'s card closed',
  'morning_missed_closed_v1': '(b) card away for a week',
  'netting_soon_seen_v1': '(b) one-off notice seen',
  // Cluster epsilon (E19): "Begrepen" on the contract-end card.
  'contract_end_seen_v1': '(b) one-off notice seen',
  'winter_card_seen_v1': '(b) one season\'s card seen',
  'yesterday_ask_shown_v1': '(b) one-off question shown',
  'yield_link_shown_v1': '(b) the days the yield link was shown',
  'price_invite_closed_v1': '(b) one-off invitation',
  'price_invite_day_v1': '(b) one-off invitation',
  'tariff_invite_closed_v1': '(b) one-off invitation',
  'tariff_invite_day_v1': '(b) one-off invitation',
  'prices_seen_v1': '(b) the yearly "Zijn je prijzen veranderd?"',
  'salderen_gestopt_gezien_v1': '(b) one-off notice seen',
  'uur_geen_prijzen_gezien_v1': '(b) one-off notice seen',
  // Product decision of 5 December 2026: the German price below zero
  // (data/german_proxy.dart), closed for one delivery day.
  'de_negatief_gezien_v1': '(b) one-off notice seen',
  'sun_back_v1': '(b) one-off notice seen',
  'whats_new_seen_v1': '(b) "Wat is nieuw" seen in this version',
};

/// Writes a checked file over what this phone has. The household and the
/// purchase stay as they are on this phone.
///
/// Update 1 (audit 30, dim. 20): all or nothing. What was stored is read
/// first; when a write fails half-way, it is put back and
/// [PhoneMoveWriteError] follows (the screen says the phone could not
/// store it, not that the file is damaged).
///
/// A-11 H3: the file's text is kept under [phoneMoveIncomingKey] before
/// the first write and removed after the last; see [finishPhoneMove].
/// A-09: on a phone with one house (and the houses on) the file's other
/// houses are added; that is decided here, once, before anything is
/// written, and kept with the mark.
Future<void> applyPhoneMove(PhoneMoveData d) => _applyPhoneMove(d);

/// Review R4: tests make the step after the houses fail with this.
@visibleForTesting
Future<void> Function()? phoneMoveAfterHousesForTest;

Future<void> _applyPhoneMove(PhoneMoveData d,
    {bool resume = false, List<String>? resumeHouseIds}) async {
  final prefs = SharedPreferencesAsync();
  final legacy = await SharedPreferences.getInstance();
  final before = <String, String?>{};
  final typedBefore = <String, String?>{};
  String? settingsBefore;
  var houseIds = resumeHouseIds;
  // Review R4 (16 Dec 2026): the houses are part of the same all or nothing:
  // the list as it was, and each added house's copy as it was (normally
  // none: the ids are free ones).
  String? housesBefore;
  final copiesBefore = <String, String?>{};
  // Review-N2105 (18 Dec 2026): the one-off "went back to its default" note
  // as it was, so a failed move does not leave the file's note behind.
  String? resetFieldBefore;
  String? resetSeenBefore;
  try {
    settingsBefore = legacy.getString(_settingsKey);
    resetFieldBefore = legacy.getString(Settings.resetFieldKey);
    resetSeenBefore = legacy.getString(Settings.resetSeenKey);
    housesBefore = await prefs.getString(Houses.listKey);
    for (final k in [
      ..._moveKeys,
      ..._extraKeys.values,
      phoneMoveTodoKey,
      phoneMoveWasLinkedKey,
      phoneMoveKeysKey,
    ]) {
      before[k] = await prefs.getString(k);
    }
    for (final name in _typedKeys.keys) {
      typedBefore[name] = await _typedText(prefs, name);
    }
    if (!resume) {
      if (housesEnabled &&
          d.houses.isNotEmpty &&
          d.houseName != null &&
          !(await Houses.load()).several) {
        houseIds = await Houses.freeIds(d.houses.length);
      }
      // A-11 H3: the "half af" mark, with everything needed to finish.
      if (d.text != null) {
        await prefs.setString(
            phoneMoveIncomingKey,
            jsonEncode({
              'text': d.text,
              'houseIds': ?houseIds,
              'at': utcNow().toIso8601String(),
            }));
      }
    }
    for (final id in houseIds ?? const <String>[]) {
      copiesBefore[id] = await prefs.getString(Houses.copyKey(id));
    }
  } catch (e) {
    await logError('move.apply', e);
    throw PhoneMoveWriteError(e);
  }
  try {
    // SLOT-LOGICA-2: the day the contract last changed is the file's (the
    // old phone's), not the day of the move ([Settings.save] sets it when
    // this phone had another contract).
    final since = d.settings.contractSince;
    await d.settings.save();
    if (d.settings.contractSince != since) {
      d.settings.contractSince = since;
      await d.settings.save();
    }
    // P045-2: which setting of the file went back to its default.
    final rescued = d.rescuedField;
    if (rescued != null) {
      final legacy = await SharedPreferences.getInstance();
      await legacy.setString(Settings.resetFieldKey, rescued);
      await legacy.remove(Settings.resetSeenKey);
    }
    await SunLog.replaceWith(d.sunLog ?? SunLog([]));
    if (d.yieldLog != null) {
      await prefs.setString(_yieldKey, jsonEncode(d.yieldLog));
    } else {
      await prefs.remove(_yieldKey);
    }
    // No cheap-hour log in the file: none on this phone either (as the
    // sun and yield logs), not this phone's own runs mixed in.
    await ShiftLog.write(jsonEncode({...?d.shiftLog}
      ..remove(ShiftLog.matesField)));
    ShiftLog.changes.value++;
    // GROUP-X: as the other logs: none in the file, none on this phone.
    await MeasuredLog.replaceWith(d.measuredLog ?? MeasuredLog());
    for (final e in _extraKeys.entries) {
      var v = d.extras[e.key];
      if (e.key == 'firstUseDay') v ??= _firstUseFromLogs(d);
      if (v != null) {
        await prefs.setString(e.value, v);
      } else if (!_keptWhenMissing.contains(e.key)) {
        await prefs.remove(e.value);
      }
    }
    // a25fix5 (asks-3): the answers that promise "once". A file without
    // them (made before they were carried) leaves this phone's as they
    // are.
    for (final name in _typedKeys.keys) {
      final v = d.extras[name];
      if (v != null) await _writeTyped(prefs, name, v);
    }
    // The screen follows the simple view read in (no restart after a
    // move: ui/move_and_shade.dart).
    if (d.extras['simpleView'] != null) await loadSimpleView();
    // contrast1: the same for the own high-contrast choice.
    if (d.extras['highContrast'] != null) await loadHighContrast();
    // a25fix5 (sync-3): the file's install tag is the old phone's, which
    // may stay in the household: this install gets its own, and the own
    // appliances keep the old key on the wire (as D41 wanted: their runs
    // count once).
    if (d.extras['syncTag'] != null) {
      await renewInstallTagKeepingKeys(d.settings);
    }
    // A-09: the file's other houses next to the house in use. After the
    // house in use is written, before the mark goes.
    final ids = houseIds;
    if (ids != null && ids.length == d.houses.length && d.houseName != null) {
      await Houses.addFromFile(activeName: d.houseName!, added: [
        for (var i = 0; i < ids.length; i++)
          (id: ids[i], name: d.houses[i].name, values: d.houses[i].values),
      ]);
    }
    await phoneMoveAfterHousesForTest?.call();
    // Back-up koppelsleutels: what the device keys need after the move
    // (the encrypted section, still encrypted, and the key names), kept
    // until the passphrase was asked or skipped. A move finished at the
    // start has no screen to ask; Today's card "Nog te doen op deze
    // telefoon" offers it then (ui/new_phone_todo.dart).
    if (backupSecretsOn &&
        (d.deviceSecrets != null || d.deviceKeyNames.isNotEmpty)) {
      await prefs.setString(
          phoneMoveKeysKey,
          jsonEncode({
            'box': ?d.deviceSecrets?.toJson(),
            'names': d.deviceKeyNames,
            if (d.createdUtc case final at?) 'at': at.toIso8601String(),
          }));
    } else {
      await prefs.remove(phoneMoveKeysKey);
    }
    // Review 6, §13.7 (R3-F): Today says once what did not come along.
    await prefs.setString(phoneMoveTodoKey, utcNow().toIso8601String());
    // Ronde 8 (AI22): whether the old phone was ever linked (the file
    // carries its install tag, made only by the household link): only
    // then the card asks about the household.
    if (d.extras['syncTag'] != null) {
      await prefs.setString(phoneMoveWasLinkedKey, '1');
    } else {
      await prefs.remove(phoneMoveWasLinkedKey);
    }
    // A-11 H3: done; the mark goes last.
    await prefs.remove(phoneMoveIncomingKey);
    await _reloadMeasured();
  } catch (e) {
    await logError('move.apply', e);
    // Every step on its own: one that fails too (a full phone) must not
    // keep the others from putting back what was there.
    Future<bool> undo(Future<void> Function() step) async {
      try {
        await step();
        return true;
      } catch (e2) {
        await logError('move.undo', e2);
        return false;
      }
    }

    Future<void> text(String k, String? v) async =>
        v == null ? await prefs.remove(k) : await prefs.setString(k, v);
    Future<void> old(String k, String? v) async {
      final kept =
          v == null ? await legacy.remove(k) : await legacy.setString(k, v);
      if (!kept) throw StateError('not put back');
    }

    // A-11 H3: the screen says it did not work and what was there is
    // put back: the next start must not write the file after all. A
    // finish at the start keeps its mark (it tries again next time).
    Future<void> unmark() => prefs.remove(phoneMoveIncomingKey);
    final unmarked = resume || await undo(unmark);
    await undo(() => old(_settingsKey, settingsBefore));
    await undo(() => old(Settings.resetFieldKey, resetFieldBefore));
    await undo(() => old(Settings.resetSeenKey, resetSeenBefore));
    for (final b in before.entries) {
      await undo(() => text(b.key, b.value));
    }
    for (final b in typedBefore.entries) {
      await undo(() => _writeTyped(prefs, b.key, b.value));
    }
    // Review R4: the houses list and the added copies as they were.
    await undo(() => text(Houses.listKey, housesBefore));
    for (final c in copiesBefore.entries) {
      await undo(() => text(Houses.copyKey(c.key), c.value));
    }
    ShiftLog.changes.value++;
    // Review-N2105: the screen follows the restored simple view and
    // contrast choice again (they may have been read from the file).
    if (d.extras['simpleView'] != null) await undo(loadSimpleView);
    if (d.extras['highContrast'] != null) await undo(loadHighContrast);
    // What was put back may have made room.
    if (!unmarked) await undo(unmark);
    await _reloadMeasured();
    throw PhoneMoveWriteError(e);
  }
}

/// The charts' memory follows the measured days now in the store
/// ([MeasureLog.reloadFromStore]). Never throws. Group W (round 5): so do
/// the per-year hourly figures ([HourlyWorth], read again: after the file,
/// or after an undo).
Future<void> _reloadMeasured() async {
  try {
    await MeasureLog.reloadFromStore();
  } catch (e) {
    await logError('move.measure', e, typeOnly: true);
  }
  await HourlyWorth.load();
}

/// A-11 H3 (cluster delta, 29 Nov 2026): the "half af" mark: the checked
/// file (its text), and the ids of the houses it adds (A-09), while it is
/// written ([applyPhoneMove]).
const phoneMoveIncomingKey = 'phone_move_incoming_v1';

/// A-11 H3: a file read in that was stopped half-way (the app was closed
/// or the phone went off) is written again, whole: the user said yes to
/// it. From main.dart, before the settings are read. A mark whose file
/// cannot be read any more goes (logged); one that cannot be written now
/// (a full phone) stays for the next start. True when a file was
/// finished. Never throws.
Future<bool> finishPhoneMove() async {
  final prefs = SharedPreferencesAsync();
  String? raw;
  try {
    raw = await prefs.getString(phoneMoveIncomingKey);
  } catch (e) {
    await logError('move.finish', e, typeOnly: true);
    return false;
  }
  if (raw == null) return false;
  try {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final ids = j['houseIds'];
    final d = readPhoneMoveFile(j['text'] as String);
    await _applyPhoneMove(d,
        resume: true,
        resumeHouseIds: ids is List ? ids.whereType<String>().toList() : null);
    return true;
  } on PhoneMoveWriteError {
    return false;
  } catch (e) {
    await logError('move.finish', e, typeOnly: true);
    try {
      await prefs.remove(phoneMoveIncomingKey);
    } catch (_) {
      // Tried again at the next start.
    }
    return false;
  }
}

/// Back-up koppelsleutels: what a move left for the device keys, until
/// the passphrase was asked or skipped ([applyPhoneMove]).
const phoneMoveKeysKey = 'phone_move_keys_v1';

/// What a move left for its device keys ([phoneMoveKeysKey]); null when
/// nothing is left (or it cannot be read).
Future<({BackupSecretsBox? box, List<String> names, DateTime? createdUtc})?>
    pendingMoveKeys() async {
  try {
    final raw = await SharedPreferencesAsync().getString(phoneMoveKeysKey);
    if (raw == null) return null;
    final j = jsonDecode(raw);
    if (j is! Map) return null;
    final box = BackupSecretsBox.fromJson(j['box']);
    final names = backupSecretNamesFrom(j['names']);
    if (box == null && names.isEmpty) return null;
    final at = j['at'];
    return (
      box: box,
      names: names,
      createdUtc: at is String ? DateTime.tryParse(at)?.toUtc() : null,
    );
  } catch (_) {
    return null;
  }
}

/// The passphrase was asked (or skipped): what the move left goes.
Future<void> clearPendingMoveKeys() async {
  try {
    await SharedPreferencesAsync().remove(phoneMoveKeysKey);
  } catch (e) {
    await logError('move.keys', e, typeOnly: true);
  }
}

/// Review 6, §13.7 (R3-F): set when a move file was read in on this
/// phone, until Today's card "Nog te doen op deze telefoon" is closed
/// (ui/new_phone_todo.dart). The file never holds the notification
/// permission, the purchase or the household link: the card names what
/// is still missing here, each with its button.
const phoneMoveTodoKey = 'phone_move_todo_v1';

/// Ronde 8 (AI22): set with [phoneMoveTodoKey] when the move file showed
/// that the old phone was linked to a household (its install tag,
/// `syncTag`); the card's household row comes only then.
const phoneMoveWasLinkedKey = 'phone_move_was_linked_v1';

/// Ronde 8 (AI22): whether the last move file came from a linked phone.
Future<bool> phoneMoveWasLinked() async {
  try {
    return await SharedPreferencesAsync().getString(phoneMoveWasLinkedKey) !=
        null;
  } catch (_) {
    return false;
  }
}

Future<bool> phoneMoveTodoDue() async {
  try {
    return await SharedPreferencesAsync().getString(phoneMoveTodoKey) != null;
  } catch (_) {
    return false;
  }
}

Future<void> closePhoneMoveTodo() async {
  try {
    await SharedPreferencesAsync().remove(phoneMoveTodoKey);
    await SharedPreferencesAsync().remove(phoneMoveWasLinkedKey);
  } catch (e) {
    await logError('move.todo', e, typeOnly: true);
  }
}

// r4-m5 (review 4 #50d): the runs as a spreadsheet file, next to the move
// file. Only this phone's own runs (as the move file), the last 70 days
// the logs keep.

/// The CSV file's name: "sunmoment-runs-2026-11-07.csv".
String runsCsvFileName(DateTime utc) =>
    phoneMoveFileName(utc).replaceFirst('sunmoment-', 'sunmoment-runs-')
        .replaceFirst('.json', '.csv');

/// The runs as CSV (comma-separated, dot decimals, one header line):
/// date, appliance, kwh, saved and its unit, source, start.
/// - kwh: what the run counted, the figure in "Wat telde mee" (GROUP-X,
///   angle 236: a run on the sun with the kWh kept when it was logged,
///   SunLog.usedOf; it was the appliance's kWh of now, which changed old
///   rows after a new kWh per run and differed from the screen where the
///   panels cannot give a whole run).
/// - start (GROUP-X, angle 239): the start the plan showed when the run
///   was marked, ISO 8601 on the town's clock with its zone offset
///   ("2026-11-07T13:30:00+01:00"); empty when not known. The last
///   column, so a sheet made for the first six still reads.
/// - source "sun": runs marked "Aangezet" on the plan (SunLog); saved is
///   the extra own-sun kWh against an ordinary moment of that day, as the
///   app counts it (unit "kWh").
/// - source "cheap": runs started in the cheap hours (ShiftLog); saved is
///   the money against a normal moment in its currency, empty without a
///   known price.
/// A run in both logs (a home without panels marks it on the plan too)
/// is written once, as "cheap". Off-grid and panel homes' plan runs are
/// "sun"; a home without panels and without a cheap-hours entry: "plan".
///
/// [decimalComma]: semicolons between the columns and a comma in the
/// numbers. Excel opens a file the way the country writes numbers: with a
/// decimal comma it put a whole line of a comma file in one cell, and read
/// "1.50" as a date or as text.
String runsCsv({
  required Settings settings,
  required SunLog sun,
  required ShiftLog shift,
  required String Function(String id) nameOf,
  bool decimalComma = false,
}) {
  final sep = decimalComma ? ';' : ',';
  // Open points 16 Nov (backlog H1): a text that starts with =, +, -, @,
  // tab or CR would run as a formula in a spreadsheet (an own appliance
  // name is free text); an apostrophe in front keeps it plain text.
  String field(String s) {
    // Group J (94): the direction isolates a name gets in a sentence
    // (isolateOwnName) have no use in a cell.
    s = s.replaceAll(RegExp('[\u2066-\u2069]'), '');
    if (RegExp(r'^[=+\-@\t\r]').hasMatch(s)) s = "'$s";
    return RegExp(r'[",;\r\n]').hasMatch(s)
        ? '"${s.replaceAll('"', '""')}"'
        : s;
  }
  String n(double v, int digits) =>
      v.isFinite
          ? v.toStringAsFixed(digits).replaceAll('.', decimalComma ? ',' : '.')
          : '';
  String start(DateTime? t) => t == null ? '' : isoWithZone(t);
  final rows = <(String, String, String)>[];
  final cheap = <String>{};
  for (final e in shift.entries) {
    if (!e.isRun) continue;
    cheap.add('${e.day}|${e.id}');
    final money = e.money;
    rows.add((
      e.day,
      e.id,
      [
        e.day,
        field(nameOf(e.id)),
        n(e.kwh, 2),
        // A currency with three decimals (the dinar) keeps them.
        money == null
            ? ''
            : n(money, max(2, currencyDecimals(e.currency ?? ''))),
        money == null ? '' : field(e.currency ?? ''),
        'cheap',
        start(e.startAt),
      ].join(sep),
    ));
  }
  final ctx = settings.planContext();
  double sunKwh(String id) => ctx.sunRunKwh(id, sun.foreignKwh);
  final source =
      settings.hasPanels || settings.offGrid != null ? 'sun' : 'plan';
  for (final entry in sun.own) {
    if (cheap.contains(entry)) continue;
    final parts = entry.split('|');
    if (parts.length != 2) continue;
    final (day, id) = (parts[0], parts[1]);
    rows.add((
      day,
      id,
      [
        day,
        field(nameOf(id)),
        n(sun.usedOf(entry, sunKwh), 2),
        n(sun.savedOf(entry, sunKwh), 2),
        'kWh',
        source,
        start(DateTime.tryParse(sun.starts[entry] ?? '')),
      ].join(sep),
    ));
  }
  rows.sort((a, b) {
    final d = a.$1.compareTo(b.$1);
    return d != 0 ? d : a.$2.compareTo(b.$2);
  });
  // Group J (94): a byte order mark first, so Excel reads the file as
  // UTF-8 ("Sèche-linge", "Πλυντήριο", an emoji) instead of garbling it;
  // Numbers, LibreOffice and Google Sheets skip it.
  return [
    '\uFEFF${[
      'date', 'appliance', 'kwh', 'saved', 'saved_unit', 'source', 'start',
    ].join(sep)}',
    for (final r in rows) r.$3,
    '',
  ].join('\r\n');
}

/// [runsCsv] from what is stored on this phone.
Future<String> buildRunsCsv(Settings settings,
        {required String Function(String id) nameOf}) async =>
    runsCsv(
        settings: settings,
        sun: await SunLog.load(),
        shift: await ShiftLog.load(),
        nameOf: nameOf,
        // As the app itself writes numbers in the chosen language.
        decimalComma: S.decimal(0.5).contains(','));
