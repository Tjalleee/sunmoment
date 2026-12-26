import 'dart:convert';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:shared_preferences/shared_preferences.dart';

import '../feedback/error_log.dart';
import '../config.dart' show kSafePair;
import '../data/settings.dart';
import '../data/settings_registry.dart' show registeredSharedKeys;
import '../devices/device_config.dart';
import 'household.dart';

/// r4-m1 (review 4, #36): the settings that travel with the household link.
///
/// Every phone puts the household's part of its settings in its encrypted
/// block (sync.dart `buildPayload`, key 'settings'), next to its runs: the
/// same key, so the server sees nothing new. A housemate's phone keeps the
/// latest one per phone ([SharedSettingsStore]); on the household screen
/// "Neem instellingen over van huisgenoot" copies them over this phone's
/// own, after the user confirms. Nothing is copied by itself.
///
/// Only what belongs to the house: the place and roof, the appliances and
/// their timers, how the power is paid (contract and prices), the Danish
/// grid company and the car. Never the purchase or trial (not in the
/// settings), the household key (not in the settings), the notifications
/// and their times, the language and look, the week schedule, a pause or
/// an away period, or what this phone learned (calibration).
///
/// In the block one level deeper, with its own version 'sv', so an older
/// app (that knows no 'settings') ignores it and a newer format can be
/// recognised.
const kSharedSettingsVersion = 1;

/// The JSON keys of [Settings.toJson] that travel (see above). Review 5,
/// §8.1 (r5-e): derived from the one register of settings
/// (data/settings_registry.dart, `shared: true`).
final List<String> kSharedSettingsKeys = registeredSharedKeys();

/// What this phone shares of [s]: {'sv': 1, 'data': {…}}.
///
/// Update 1 (audit 30, dim. 18/19), additive ('sv' stays 1):
/// - 'keys': the shared keys this app version knows, so a take-over on a
///   phone with a newer version keeps what this one cannot say
///   ([takeOverSettings]);
/// - 'wire' (C25): per own appliance the key its runs travel under
///   ([ownWireKey]: 'eigen_1@1a2b3c4d', or the key it got at a take-over),
///   so a take-over gives the same appliance the same key on both phones.
///   [tag]: this install's tag; [ownKeys]: [OwnApplianceKeys.forSettings].
Map<String, dynamic> sharedSettingsOf(Settings s,
    {String? tag, Map<String, String> ownKeys = const {}}) {
  final j = s.toJson();
  // SAFE-PAIR: the linked devices without those that need a token (the
  // token never travels; without it the housemate could not read them).
  final devices = DevicesConfig([
    for (final d in s.devices.items)
      if (!_needsToken(d)) d
  ]).toJson();
  return {
    'sv': kSharedSettingsVersion,
    'data': {
      for (final k in kSharedSettingsKeys)
        if (!_safePairOnly.contains(k) && j[k] != null) k: j[k],
      if (kSafePair && j['yourSystem'] != null) 'yourSystem': j['yourSystem'],
      if (kSafePair && !s.devices.readOnly && devices != null)
        'devices': devices,
    },
    'keys': kSharedSettingsKeys,
    if (tag != null)
      'wire': {
        for (final c in s.customAppliances) c.id: ownWireKey(c.id, tag, ownKeys),
      },
  };
}

/// Meta keys [sharedDataOf] keeps next to the data (never settings).
const _metaKeys = '~keys', _metaWire = '~wire';

bool _isMeta(String k) => k.startsWith('~');

/// The data of a shared block, or null when it is missing, broken or of
/// another version. With the block's 'keys' and 'wire' (see
/// [sharedSettingsOf]) under '~keys' and '~wire' when it has them; they
/// never count as a change ([SharedSettingsStore.changedFrom]).
Map<String, dynamic>? sharedDataOf(Object? block) {
  if (block is! Map || block['sv'] != kSharedSettingsVersion) return null;
  final d = block['data'];
  if (d is! Map) return null;
  final keys = block['keys'], wire = block['wire'];
  return {
    for (final e in d.entries)
      if (kSharedSettingsKeys.contains(e.key)) '${e.key}': e.value,
    if (keys is List) _metaKeys: [for (final k in keys) if (k is String) k],
    if (wire is Map)
      _metaWire: {
        for (final e in wire.entries)
          if (e.value is String &&
              _wireKeyPattern.hasMatch(e.value as String))
            '${e.key}': e.value as String
      },
  };
}

/// Whether [shared] ([sharedDataOf]) comes from an app of 1.0.34 or
/// before: its list of shared keys has no 'gridFeeId' yet.
bool _fromOlderApp(Map<String, dynamic> shared) {
  final known = shared[_metaKeys];
  return known is! List || !known.contains('gridFeeId');
}

/// Timer steps an app of 1.0.34 or before does not know: it reads them as
/// its default.
const _newTimerSteps = {120, 180};

/// [data] (as [sharedDataOf]) as an app of 1.0.34 or before keeps it: a
/// timer in steps of two or three hours becomes one of an hour, and a
/// lowest current of the car other than 6, 8 or 10 A becomes 6 A. Without
/// this such a housemate always seemed to have changed that answer, and
/// taking over its settings put it back.
Map<String, dynamic> _asOlderAppKeeps(Map<String, dynamic> data) {
  final out = Map<String, dynamic>.of(data);
  for (final k in const ['washerTimerStepMinutes', 'dryerTimerStepMinutes']) {
    if (_newTimerSteps.contains(out[k])) {
      out[k] = Settings.defaultTimerStepMinutes;
    }
  }
  if (_newTimerSteps.contains(out['dishwasherTimerStepMinutes'])) {
    out.remove('dishwasherTimerStepMinutes');
  }
  if (!const {null, 8, 10}.contains(out['evMinAmps'])) out.remove('evMinAmps');
  if (out['customAppliances'] case final List own) {
    out['customAppliances'] = [
      for (final c in own)
        c is Map && _newTimerSteps.contains(c['timerStepMinutes'])
            ? {...c, 'timerStepMinutes': Settings.defaultTimerStepMinutes}
            : c,
    ];
  }
  return out;
}

final _wireKeyPattern =
    RegExp('^${CustomAppliance.idPrefix}[0-9]+@[0-9a-f]{8}\$');

/// C25: the key under which the runs of own appliance [id] travel: the
/// key it got at a take-over ([ownKeys]), else [id] with this install's
/// [tag] ('eigen_1@1a2b3c4d'; sync.dart toWire).
String ownWireKey(String id, String tag, Map<String, String> ownKeys) =>
    ownKeys[id] ?? '$id@$tag';

/// C25 (update 1, u1house): own appliances that came from a housemate
/// ([takeOverSettings]) keep the housemate's key on the wire, so a run
/// of "Boiler" logged on either phone is the same run everywhere: shown
/// as done on both, silenced by "Al gedaan" on both, counted once.
/// Stored per local id with the appliance's name: a removed appliance
/// whose id comes back for another one (after "Ongedaan maken") is not
/// matched.
class OwnApplianceKeys {
  static const key = 'sync_own_keys_v1';

  /// The stored keys; {} when none are stored. 16.4.1: null when they
  /// could not be read (storage fails, broken data), so a writer does not
  /// put an empty list over keys that are there.
  static Future<Map<String, ({String wire, String name})>?> _all() async {
    try {
      final raw = await SharedPreferencesAsync().getString(key);
      if (raw == null) return {};
      final j = jsonDecode(raw);
      if (j is! Map) return null;
      return {
        for (final e in j.entries)
          if (e.value is Map &&
              (e.value as Map)['w'] is String &&
              _wireKeyPattern.hasMatch((e.value as Map)['w'] as String) &&
              (e.value as Map)['n'] is String)
            '${e.key}': (
              wire: (e.value as Map)['w'] as String,
              name: (e.value as Map)['n'] as String
            ),
      };
    } catch (_) {
      return null;
    }
  }

  /// 16.4.1: keys not read; nothing is written over them.
  static Future<void> _unread() =>
      logError('sync.keys', StateError('unread'), typeOnly: true);

  /// Local id → key on the wire, for the own appliances of [s] that still
  /// have the name they had when the key was given.
  static Future<Map<String, String>> forSettings(Settings s) async {
    final all = await _all() ?? const {};
    return {
      for (final c in s.customAppliances)
        if (all[c.id] case final k? when k.name == c.name) c.id: k.wire,
    };
  }

  /// Update 2 (u2house, D79): the stored keys as they are (null: none),
  /// kept with the settings of before a take-over so an undo puts back
  /// these too ([putRaw]).
  static Future<String?> raw() async {
    try {
      return await SharedPreferencesAsync().getString(key);
    } catch (_) {
      return null;
    }
  }

  /// Puts back what [raw] gave (null: none).
  static Future<void> putRaw(String? raw) async {
    try {
      if (raw == null) {
        await SharedPreferencesAsync().remove(key);
      } else {
        await SharedPreferencesAsync().setString(key, raw);
      }
    } catch (e) {
      await logError('sync.keys', e, typeOnly: true);
    }
  }

  /// update 4 (a50 #34): own appliances taken over under an older
  /// version (1.0.14 and before) never got the housemate's key, so their
  /// runs travelled under two keys and counted twice. For each own
  /// appliance of [mine] without a key that has the same name as exactly
  /// one own appliance of a housemate ([housemates]: [sharedDataOf]
  /// blocks with their '~wire' keys), both phones agree on one key: the
  /// smallest of the two. The phone with the larger key takes the other
  /// one; the other phone keeps its own, so they never swap. [tag]: this
  /// install's tag. True when a key was added (it travels from the next
  /// sync on).
  static Future<bool> healByName(Settings mine, String tag,
      Iterable<Map<String, dynamic>> housemates) async {
    try {
      final all = await _all();
      if (all == null) {
        await _unread();
        return false;
      }
      final theirs = <String, Set<String>>{};
      for (final h in housemates) {
        final wire = h[_metaWire];
        final list = h['customAppliances'];
        if (wire is! Map || list is! List) continue;
        final names = <String, int>{};
        for (final c in list) {
          if (c is Map && c['name'] is String) {
            names[c['name'] as String] = (names[c['name']] ?? 0) + 1;
          }
        }
        for (final c in list) {
          if (c is! Map || c['id'] is! String || c['name'] is! String) {
            continue;
          }
          final name = c['name'] as String;
          final w = wire[c['id']];
          if (names[name] != 1 || w is! String || w.endsWith('@$tag')) {
            continue;
          }
          (theirs[name] ??= {}).add(w);
        }
      }
      final mineNames = <String, int>{};
      for (final c in mine.customAppliances) {
        mineNames[c.name] = (mineNames[c.name] ?? 0) + 1;
      }
      var changed = false;
      for (final c in mine.customAppliances) {
        if (all[c.id]?.name == c.name || mineNames[c.name] != 1) continue;
        final other = theirs[c.name];
        if (other == null || other.isEmpty) continue;
        final smallest = other.reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
        if (smallest.compareTo(ownWireKey(c.id, tag, const {})) >= 0) continue;
        all[c.id] = (wire: smallest, name: c.name);
        changed = true;
      }
      if (!changed) return false;
      await SharedPreferencesAsync().setString(
          key,
          jsonEncode({
            for (final e in all.entries) e.key: {'w': e.value.wire, 'n': e.value.name}
          }));
      return true;
    } catch (e) {
      await logError('sync.keys', e, typeOnly: true);
      return false;
    }
  }

  /// a25fix5 (sync-3): this install got a new tag
  /// ([Household.renewInstallTag]) while its own appliances came from the
  /// install that keeps [oldTag] (a restored backup, a move file). Each
  /// own appliance of [s] without a key keeps the old one
  /// ('eigen_1@oldTag'), as after a take-over: the runs of both phones on
  /// "Boiler" stay one appliance, and an appliance added later gets the
  /// new tag.
  static Future<void> keepOldTag(Settings s, String oldTag) async {
    try {
      final all = await _all();
      if (all == null) {
        await _unread();
        return;
      }
      for (final c in s.customAppliances) {
        if (all[c.id]?.name == c.name) continue;
        final w = '${c.id}@$oldTag';
        if (!_wireKeyPattern.hasMatch(w)) continue;
        all[c.id] = (wire: w, name: c.name);
      }
      await SharedPreferencesAsync().setString(
          key,
          jsonEncode({
            for (final e in all.entries) e.key: {'w': e.value.wire, 'n': e.value.name}
          }));
    } catch (e) {
      await logError('sync.keys', e, typeOnly: true);
    }
  }

  /// Adds the keys a take-over gave ([takeOverSettings] on [taken]).
  static Future<void> keep(Settings taken) async {
    final given = _takenKeys[taken];
    if (given == null || given.isEmpty) return;
    try {
      final all = await _all();
      if (all == null) {
        await _unread();
        return;
      }
      for (final c in taken.customAppliances) {
        final w = given[c.id];
        if (w != null) all[c.id] = (wire: w, name: c.name);
      }
      await SharedPreferencesAsync().setString(
          key,
          jsonEncode({
            for (final e in all.entries) e.key: {'w': e.value.wire, 'n': e.value.name}
          }));
    } catch (e) {
      await logError('sync.keys', e, typeOnly: true);
    }
  }
}

/// The keys a take-over gave its own appliances, until [OwnApplianceKeys.keep].
final _takenKeys = Expando<Map<String, String>>('ownKeys');

/// [takeOverSettings] with this phone's tag and keys; call
/// [OwnApplianceKeys.keep] with the result once it is saved.
Future<Settings?> takeOverHere(
    Settings mine, Map<String, dynamic> shared) async {
  String? tag;
  var keys = const <String, String>{};
  try {
    tag = await Household.installTag();
    keys = await OwnApplianceKeys.forSettings(mine);
  } catch (e) {
    await logError('sync.keys', e, typeOnly: true);
  }
  return takeOverSettings(mine, shared, tag: tag, ownKeys: keys);
}

/// [mine] with the house's part of [shared] (see [sharedDataOf]) taken
/// over; null when the result is not valid settings. Everything else of
/// [mine] stays: language, notifications and their times, the week
/// schedule, pause and away, calibration (back to 1.0 when the roof,
/// yearly yield or place changes). The housemate's own appliances
/// get ids of this phone (a removed appliance's id is never reused here,
/// [Settings.newCustomApplianceId]); one with the same name as an own
/// keeps that id.
///
/// Update 1 (audit 30, dim. 18/19): only the keys the housemate's app
/// knows ('~keys', [sharedDataOf]) are replaced; a key it does not know
/// keeps this phone's value. A block without that list (an older app):
/// all shared keys, as before. Each local id is given out once (two own
/// appliances with one name stay two). C25: an appliance whose key on
/// the wire ('~wire') is this phone's own ([tag]) or one it already
/// shares ([ownKeys]) keeps that local id; every other one keeps the
/// housemate's key ([OwnApplianceKeys.keep]).
Settings? takeOverSettings(Settings mine, Map<String, dynamic> shared,
    {String? tag, Map<String, String> ownKeys = const {}}) {
  try {
    final merged = mine.toJson();
    final known = shared[_metaKeys];
    for (final k in kSharedSettingsKeys) {
      if (known is List && !known.contains(k)) continue;
      // SAFE-PAIR: this phone's own links stay (merged below); without
      // [kSafePair] "Jouw systeem" stays this phone's too.
      if (k == 'devices' || (!kSafePair && _safePairOnly.contains(k))) {
        continue;
      }
      merged.remove(k);
    }
    merged.addAll({
      for (final e in shared.entries)
        if (!_isMeta(e.key) &&
            e.key != 'devices' &&
            (kSafePair || !_safePairOnly.contains(e.key)))
          e.key: e.value,
    });
    // An older app could not keep this phone's answer: what it made of it
    // is no answer of the housemate.
    final older = _fromOlderApp(shared);
    if (older) {
      final own = mine.toJson(), kept = _asOlderAppKeeps(own);
      for (final k in own.keys) {
        if (k != 'customAppliances' &&
            own[k] != kept[k] &&
            shared[k] == kept[k]) {
          merged[k] = own[k];
        }
      }
    }
    final wire = shared[_metaWire] is Map
        ? (shared[_metaWire] as Map).cast<String, String>()
        : const <String, String>{};
    final out = Settings.fromJson(jsonDecode(jsonEncode(merged)) as Map<String, dynamic>);
    // SAFE-PAIR: a housemate's meter, inverter or battery is added when
    // this phone has none of that kind; its own links always stay.
    out.devices = kSafePair
        ? mergeHousemateDevices(mine.devices, shared['devices'])
        : mine.devices;
    // Fresh ids for the housemate's own appliances.
    out.lastCustomApplianceNo = mine.lastCustomApplianceNo;
    for (final c in mine.customAppliances) {
      out.retireCustomApplianceId(c.id);
    }
    final mineIds = {for (final c in mine.customAppliances) c.id};
    final byKey = {for (final e in ownKeys.entries) e.value: e.key};
    final byName = <String, List<String>>{};
    for (final c in mine.customAppliances) {
      (byName[c.name] ??= []).add(c.id);
    }
    final used = <String>{};
    final given = <String, String>{};
    // Cluster epsilon tester (30 Nov 2026): the housemate's id of each of
    // their own appliances → the id it gets here (for the notes below).
    final idHere = <String, String>{};
    // Tester gamma (30 Nov 2026): the housemate's own-appliance id → the
    // local id it gets here, for the per-appliance maps keyed by id.
    final localOf = <String, String>{};
    final incoming = List.of(out.customAppliances);
    out.customAppliances.clear();
    for (final c in incoming) {
      // c.id is still the housemate's own id here.
      final w = wire[c.id];
      String? id;
      if (w != null && tag != null && w.endsWith('@$tag')) {
        final local = w.substring(0, w.length - tag.length - 1);
        if (mineIds.contains(local) && !used.contains(local)) id = local;
      }
      if (id == null && w != null) {
        final local = byKey[w];
        if (local != null && !used.contains(local)) id = local;
      }
      id ??= (byName[c.name] ?? const <String>[])
          .where((x) => !used.contains(x))
          .firstOrNull;
      id ??= out.newCustomApplianceId();
      used.add(id);
      idHere[c.id] = id;
      localOf[c.id] = id;
      if (w != null && !(tag != null && w == '$id@$tag')) given[id] = w;
      final step = mine.customAppliances
          .where((o) => o.id == id)
          .firstOrNull
          ?.timerStepMinutes;
      out.customAppliances.add(CustomAppliance.fromJson({
        ...c.toJson(),
        'id': id,
        if (older &&
            _newTimerSteps.contains(step) &&
            c.timerStepMinutes == Settings.defaultTimerStepMinutes)
          'timerStepMinutes': step,
      })!);
    }
    // Cluster epsilon tester (30 Nov 2026), N16 (kMachineNotes): a note
    // on one of the housemate's own appliances follows that appliance to
    // its id here; one whose appliance did not come along is dropped.
    // Before, it kept the housemate's id and so stood under another own
    // appliance of this phone, or under none.
    if (shared.containsKey('machineNotes')) {
      out.machineNotes = {
        for (final e in out.machineNotes.entries)
          if (!e.key.startsWith(CustomAppliance.idPrefix))
            e.key: e.value
          else
            ?idHere[e.key]: e.value,
      };
    }
    _takenKeys[out] = given;
    // A-15 (kReadyBy, tester gamma 30 Nov 2026): "Klaar vóór" is keyed by
    // appliance id, and an own appliance has another id on each phone:
    // its end time follows the appliance to its local id, never to
    // another own appliance that happens to have the housemate's id.
    // Only when the housemate sent it: else it is this phone's own map,
    // already keyed by local ids.
    if (shared.containsKey('readyBy')) {
      final ready = Map<String, int>.of(out.readyBy);
      out.readyBy
        ..clear()
        ..addAll({
          for (final e in ready.entries)
            if (!e.key.startsWith(CustomAppliance.idPrefix))
              e.key: e.value
            else if (localOf[e.key] != null)
              localOf[e.key]!: e.value,
        });
    }
    // The grid company's tariff file is fetched again for the new one.
    out.dkGridTariff = mine.dkGridId == out.dkGridId ? mine.dkGridTariff : null;
    // Fixer 54 (r143): the "Klopte gisteren?" correction was learned for
    // this phone's old roof, yield and place. Another one starts it over,
    // as "Ja, ander dak" does (place_group.dart startRoofOver): never an
    // old correction on top of a new starting point.
    if (out.baselineFingerprint != mine.baselineFingerprint) {
      out.calibration = 1.0;
    }
    return out;
  } catch (_) {
    return null;
  }
}

/// Update 2 (u2house, D39 and D79): the settings to put back after a
/// take-over ("Ongedaan maken", "Vorige instellingen terugzetten"):
/// [current] with only the house's part (the shared keys) of [before],
/// the settings of just before the take-over. What this phone changed
/// since in its own part (an away period, the message times, quiet hours,
/// language, answered questions) stays, as the take-over promised ("blijft
/// van jou"). The contract's start date comes back with the contract.
///
/// The own-appliance numbers handed out at the take-over stay used
/// ([Settings.lastCustomApplianceNo] never goes down; the ids of the
/// appliances now present are retired): a run logged under one of them
/// in the meantime must not attach to a later, other appliance. Null when
/// the result is not valid settings.
Settings? restoreHouseFrom(Settings current, Settings before) {
  try {
    final merged = current.toJson();
    final old = before.toJson();
    for (final k in kSharedSettingsKeys) {
      merged.remove(k);
      if (old[k] != null) merged[k] = old[k];
    }
    final out = Settings.fromJson(
        jsonDecode(jsonEncode(merged)) as Map<String, dynamic>);
    out.contractSince = before.contractSince;
    out.lastCustomApplianceNo = before.lastCustomApplianceNo >
            current.lastCustomApplianceNo
        ? before.lastCustomApplianceNo
        : current.lastCustomApplianceNo;
    for (final c in current.customAppliances) {
      out.retireCustomApplianceId(c.id);
    }
    // Fixer 54 (r143): the old roof is back, so is its correction
    // (the take-over set it to 1.0 for the other roof).
    if (out.baselineFingerprint == before.baselineFingerprint &&
        current.baselineFingerprint != before.baselineFingerprint) {
      out.calibration = before.calibration;
    }
    return out;
  } catch (_) {
    return null;
  }
}

/// One housemate's shared settings, as the last sync brought them.
class HousemateSettings {
  /// The housemate's slot (only to tell them apart).
  final String device;
  final Map<String, dynamic> data;
  const HousemateSettings(this.device, this.data);

  /// The place, for the button's line ("Utrecht").
  String? get placeName => data['placeName'] is String
      ? data['placeName'] as String
      : null;
}

/// Finding 25 ([kShareSettingsChoice], off): whether this phone sends its
/// part of the settings to the housemates. On unless the user turned it
/// off; with the switch off in config.dart it is not read at all.
class SettingsSharePref {
  static const key = 'household_share_settings_v1';

  /// Group AI (round 6): a choice that cannot be read now counts as off
  /// for this time: a "no" the user gave must never turn into sharing
  /// because the storage failed once. Never chosen: on.
  static Future<bool> on() async {
    try {
      return await SharedPreferencesAsync().getBool(key) ?? true;
    } catch (e) {
      await logError('sync.shareSettings', e, typeOnly: true);
      return false;
    }
  }

  static Future<void> set(bool on) async {
    try {
      await SharedPreferencesAsync().setBool(key, on);
    } catch (e) {
      await logError('sync.shareSettings', e, typeOnly: true);
    }
  }
}

/// Grafieken (product decision, 21 December 2026): whether this phone sends
/// what it measured (the 5-minute power of 48 hours, the kWh of 35 days)
/// to its housemates. Per phone, on by default; off, the household block
/// has no measurements (lib/sync/sync.dart [withMeasure]). The
/// housemates' measurements still show here.
class MeasureSharePref {
  static const key = 'household_share_measure_v1';

  /// Group AI (round 6): as [SettingsSharePref.on], a choice that cannot
  /// be read counts as off for this time (no measurements go out).
  static Future<bool> on() async {
    try {
      return await SharedPreferencesAsync().getBool(key) ?? true;
    } catch (e) {
      await logError('sync.shareMeasure', e, typeOnly: true);
      return false;
    }
  }

  static Future<void> set(bool on) async {
    try {
      await SharedPreferencesAsync().setBool(key, on);
    } catch (e) {
      await logError('sync.shareMeasure', e, typeOnly: true);
    }
  }
}

/// The housemates' shared settings, kept on this phone between syncs.
class SharedSettingsStore {
  static const _key = 'household_shared_settings_v1';

  /// Replaces what is kept with [byDevice] (slot → data).
  static Future<void> save(Map<String, Map<String, dynamic>> byDevice) async {
    try {
      final prefs = SharedPreferencesAsync();
      // Group AG (round 6): only when it changed: every sync (each
      // return to the app, each background run) wrote the same text.
      final text = byDevice.isEmpty ? null : jsonEncode(byDevice);
      if (await prefs.getString(_key) == text) return;
      if (text == null) {
        await prefs.remove(_key);
      } else {
        await prefs.setString(_key, text);
      }
    } catch (e) {
      // Review 6, §21.8: storage that fails is counted (type only).
      await logError('sync.shared.save', e, typeOnly: true);
    }
  }

  static Future<List<HousemateSettings>> load() async {
    try {
      final raw = await SharedPreferencesAsync().getString(_key);
      if (raw == null) return const [];
      final j = jsonDecode(raw);
      if (j is! Map) return const [];
      return [
        for (final e in j.entries)
          if (e.value is Map)
            HousemateSettings(
                '${e.key}', (e.value as Map).cast<String, dynamic>()),
      ]..sort((a, b) => a.device.compareTo(b.device));
    } catch (_) {
      return const [];
    }
  }

  /// Forgets them (leaving the household, a new pairing code), and the
  /// notice that one changed.
  static Future<void> clear() async {
    await save(const {});
    await clearChanged();
    try {
      await SharedPreferencesAsync().remove(mateKeysKey);
    } catch (_) {}
  }

  /// Review 5, §2.15 (r5-c): a housemate's shared settings differ from
  /// what this phone kept of that phone before (not the first time they
  /// come in): Today says it once ("Je huisgenoot veranderde iets.
  /// Overnemen?", [HousemateChangedCard] in ui/top10_cards.dart). Set by
  /// the sync, cleared when the card is closed or the household screen
  /// opened. Keeps the slot of the phone that changed.
  static const changedKey = 'household_settings_changed_v1';

  /// 11 December 2026: per housemate's slot the shared keys that phone
  /// changed and this phone did not take over ([noteChanges]).
  static const mateKeysKey = 'household_settings_mate_keys_v1';

  static Future<Map<String, Set<String>>> _mateKeys() async {
    try {
      final raw = await SharedPreferencesAsync().getString(mateKeysKey);
      final j = raw == null ? null : jsonDecode(raw);
      if (j is! Map) return {};
      return {
        for (final e in j.entries)
          if (e.value is List)
            '${e.key}': {for (final k in e.value as List) '$k'},
      };
    } catch (_) {
      return {};
    }
  }

  /// Compares [byDevice] (the new blocks) with what is kept, and notes a
  /// change of a phone that was already known. Called by the sync before
  /// [save].
  ///
  /// Group J (91): with [mine] (this phone's own shared data,
  /// [sharedDataOf] of [sharedSettingsOf]) only what differs from this
  /// phone counts: when the housemate took over THIS phone's settings
  /// ("Overnemen" there), its new block is ours and there is nothing to
  /// take over here, so no card "Je huisgenoot veranderde iets".
  static Future<void> noteChanges(
      Map<String, Map<String, dynamic>> byDevice,
      {Map<String, dynamic>? mine}) async {
    try {
      final before = {for (final h in await load()) h.device: h.data};
      // Update 2 (u2house, D79): the card goes by itself once the phone
      // it names no longer differs from this one (it changed back, or
      // this phone took it over elsewhere).
      final flagged = await changedDevice();
      final flaggedNow = flagged == null ? null : byDevice[flagged];
      var hold = flaggedNow != null;
      if (mine != null &&
          flaggedNow != null &&
          differencesFrom(mine, flaggedNow).isEmpty) {
        await clearChanged();
        hold = false;
      }
      if (before.isEmpty) return;
      // 11 December 2026: per housemate the keys that phone changed, so
      // the card never names (and "Overnemen" never undoes) a change this
      // phone made itself. A key leaves the set once it no longer differs
      // (taken over, or changed back); a change not taken over stays (D79).
      final changed = await _mateKeys();
      var noted = false;
      for (final e in byDevice.entries) {
        // Fix 24.15.1: an unread card about one housemate that still
        // differs is not replaced by another one (it may still be
        // brought up to date itself).
        if (hold && e.key != flagged) continue;
        final old = before[e.key];
        final keys = <String>{...?changed[e.key]};
        if (old != null && changedFrom(old, e.value)) {
          keys.addAll(changesBetween(old, e.value).keys);
          // A key the block did not have before (a setting left at its
          // default is not stored) counts too, once something changed.
          keys.addAll(e.value.keys
              .where((k) => !_isMeta(k) && !old.containsKey(k)));
        }
        if (mine != null) {
          keys.retainAll(differencesFrom(mine, e.value).keys);
        }
        if (keys.isEmpty) {
          changed.remove(e.key);
        } else {
          changed[e.key] = keys;
        }
        if (noted || old == null || !changedFrom(old, e.value)) continue;
        // Update 2 (u2house, D79): with [mine], what differs from this
        // phone now (this phone's value → the housemate's), not only the
        // last step: an earlier change never taken over stays on the card.
        final what = mine == null
            ? changesBetween(old, e.value)
            : {
                for (final d in differencesFrom(mine, e.value).entries)
                  if (keys.contains(d.key)) d.key: d.value,
              };
        if (what.isEmpty) continue;
        final prefs = SharedPreferencesAsync();
        await prefs.setString(changedKey, e.key);
        // Review 6, §13.3 (R4-A): and what changed, for the card.
        await prefs.setString(whatKey, jsonEncode(what));
        // 25.15.1: which of these the housemate changed itself. With the
        // keys above that is all of them: a change of this phone is left
        // out of the card (D79).
        await prefs.setString(changedByThemKey, jsonEncode(what.keys.toList()));
        noted = true;
      }
      await SharedPreferencesAsync().setString(mateKeysKey,
          jsonEncode({for (final e in changed.entries) e.key: e.value.toList()}));
    } catch (e) {
      // Review 6, §21.8: storage that fails is counted (type only).
      await logError('sync.shared.changed', e, typeOnly: true);
    }
  }

  /// Update 2 (u2house, D79): the shared keys in which a housemate's data
  /// [theirs] differs from this phone's [mine] as the house sees them
  /// ([houseView]), each with [mine's value, theirs] (both null when not
  /// plain values, as in [changesBetween]). Only keys the housemate's
  /// block has, or its app knows ('~keys'): a key its older app does not
  /// share is no difference.
  static Map<String, List<Object?>> differencesFrom(
      Map<String, dynamic> mine, Map<String, dynamic> theirs) {
    bool plain(Object? v) => v == null || v is num || v is String || v is bool;
    final older = _fromOlderApp(theirs);
    final own = houseView(older ? _asOlderAppKeeps(mine) : mine),
        other = houseView(theirs);
    final known = theirs[_metaKeys];
    final keys = <String>{
      for (final k in theirs.keys)
        if (!_isMeta(k)) k,
      if (known is List)
        for (final k in known)
          if (k is String && kSharedSettingsKeys.contains(k)) k,
    };
    final out = <String, List<Object?>>{};
    for (final k in keys) {
      final a = own[k], b = other[k];
      if (_same(a, b)) continue;
      // Read from the town: an older app does not know every region.
      if (older && k == 'placeAdm' && b == null) continue;
      out[k] = plain(mine[k]) && plain(theirs[k])
          ? [mine[k], theirs[k]]
          : [null, null];
    }
    return out;
  }

  /// Group J (91): shared data as the house sees it, to compare two
  /// phones: each phone gives its own appliances its own ids
  /// ([takeOverSettings]), so those count by their name and settings
  /// (the plan takes every own appliance; in 'applianceIds' their ids are
  /// left out), and the order of the own appliances and of the chosen
  /// ids does not count.
  /// [houseView]: a map by appliance id, an own appliance's id replaced
  /// by 'name:' and its name ([names]; its id when unknown). Two own
  /// appliances with the same name keep both values, sorted, so neither
  /// is lost and their order does not count.
  static Map<String, dynamic> _byName(Map map, Map<String, String> names) {
    final out = <String, dynamic>{};
    final own = <String, List<dynamic>>{};
    for (final e in map.entries) {
      final k = '${e.key}';
      if (!k.startsWith(CustomAppliance.idPrefix)) {
        out[k] = e.value;
      } else {
        (own['name:${names[k] ?? k}'] ??= []).add(e.value);
      }
    }
    for (final e in own.entries) {
      out[e.key] = e.value.length == 1
          ? e.value.single
          : ([for (final v in e.value) jsonEncode(v)]..sort());
    }
    return out;
  }

  @visibleForTesting
  static Map<String, dynamic> houseView(Map<String, dynamic> data) {
    final own = data['customAppliances'];
    final out = Map<String, dynamic>.of(data);
    if (own is List) {
      final list = <Map<String, dynamic>>[];
      for (final c in own) {
        if (c is! Map) continue;
        final m = {for (final e in c.entries) '${e.key}': e.value}
          ..remove('id');
        list.add(m);
      }
      // By name, then by all its settings: two own appliances with the
      // same name sort the same way on every phone.
      list.sort((a, b) {
        final c = '${a['name']}'.compareTo('${b['name']}');
        return c != 0 ? c : jsonEncode(a).compareTo(jsonEncode(b));
      });
      out['customAppliances'] = list;
    }
    // Cluster epsilon tester (30 Nov 2026), N16: a note on an own
    // appliance counts by that appliance's name, as the appliance itself.
    final notes = data['machineNotes'];
    if (notes is Map) {
      final names = <String, String>{
        if (own is List)
          for (final c in own)
            if (c is Map && c['id'] is String) c['id'] as String: '${c['name']}',
      };
      out['machineNotes'] = _byName(notes, names);
    }
    // A-15 (tester gamma): an own appliance's end time by its name, as
    // its other settings above.
    final ready = data['readyBy'];
    if (ready is Map && own is List) {
      final names = <String, String>{
        for (final c in own)
          if (c is Map) '${c['id']}': '${c['name']}'
      };
      out['readyBy'] = _byName(ready, names);
    }
    final ids = data['applianceIds'];
    if (ids is List) {
      out['applianceIds'] = [
        for (final id in ids)
          if (!'$id'.startsWith(CustomAppliance.idPrefix)) id
      ]..sort((a, b) => '$a'.compareTo('$b'));
    }
    return out;
  }

  /// Whether [a] and [b] hold the same values, whatever the order of the
  /// keys in their (nested) maps.
  static bool _same(Object? a, Object? b) =>
      jsonEncode(_sorted(a)) == jsonEncode(_sorted(b));

  static Object? _sorted(Object? v) => v is Map
      ? {
          for (final k in (v.keys.map((k) => '$k').toList()..sort()))
            k: _sorted(v[k])
        }
      : v is List
          ? [for (final e in v) _sorted(e)]
          : v;

  /// Whether [now] changed a value that [old] had (or dropped it). A key
  /// only [now] has does not count: after an update one app version may
  /// share a key the other did not, without anyone changing anything.
  static bool changedFrom(Map<String, dynamic> old, Map<String, dynamic> now) {
    for (final e in old.entries) {
      if (_isMeta(e.key)) continue;
      if (!_same(e.value, now[e.key])) return true;
    }
    return false;
  }

  /// Review 6, §13.3 (R4-A): what the housemate of [changedKey] changed,
  /// so the card can say it ("Aantal panelen: 10 → 12"): per changed key
  /// of the shared settings the value before and after. Only plain values
  /// (a number, a text, yes/no) are kept; for anything larger (a
  /// contract, the list of appliances) both are null: the card then names
  /// the part of Settings only.
  static const whatKey = 'household_settings_what_v1';

  /// The keys [now] changed against [old] (as [changedFrom] counts them),
  /// each with [before, after].
  static Map<String, List<Object?>> changesBetween(
      Map<String, dynamic> old, Map<String, dynamic> now) {
    bool plain(Object? v) => v == null || v is num || v is String || v is bool;
    final out = <String, List<Object?>>{};
    for (final e in old.entries) {
      if (_isMeta(e.key)) continue;
      final after = now[e.key];
      if (_same(e.value, after)) continue;
      out[e.key] =
          plain(e.value) && plain(after) ? [e.value, after] : [null, null];
    }
    return out;
  }

  /// What the housemate changed ([whatKey]); empty when not known (noted
  /// by an older version of the app).
  static Future<Map<String, List<Object?>>> changedWhat() async {
    try {
      final raw = await SharedPreferencesAsync().getString(whatKey);
      final j = raw == null ? null : jsonDecode(raw);
      if (j is! Map) return const {};
      return {
        for (final e in j.entries)
          if (e.value is List && (e.value as List).length == 2)
            '${e.key}': List<Object?>.of(e.value as List),
      };
    } catch (_) {
      return const {};
    }
  }

  /// 25.15.1: the keys of [whatKey] the housemate changed itself (its
  /// last step), as a JSON list.
  static const changedByThemKey = 'household_settings_by_them_v1';

  /// The keys of [changedKey]'s change the housemate made itself; null
  /// when not known (noted by an older version of the app).
  static Future<Set<String>?> changedByThem() async {
    try {
      final raw = await SharedPreferencesAsync().getString(changedByThemKey);
      final j = raw == null ? null : jsonDecode(raw);
      if (j is! List) return null;
      return {for (final k in j) '$k'};
    } catch (_) {
      return null;
    }
  }

  /// The slot of the housemate whose settings changed, or null.
  static Future<String?> changedDevice() async {
    try {
      return await SharedPreferencesAsync().getString(changedKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearChanged() async {
    try {
      await SharedPreferencesAsync().remove(changedKey);
      await SharedPreferencesAsync().remove(whatKey);
      await SharedPreferencesAsync().remove(changedByThemKey);
    } catch (e) {
      await logError('sync.shared.changed', e, typeOnly: true);
    }
  }
}

/// a25fix5 (sync-3): a new install tag ([Household.renewInstallTag]) for
/// an install whose tag another phone also has (a backup restored on a
/// second iPhone, a move file read in while the old phone stays in use).
/// Two installs with one tag drop each other's runs on their own
/// appliances ([fromMate]). The own appliances of the settings in use
/// keep the old key ([OwnApplianceKeys.keepOldTag]). Never fails.
Future<void> renewInstallTagKeepingKeys([Settings? settings]) async {
  try {
    final old = await Household.renewInstallTag();
    if (old == null) return;
    final s = settings ?? await Settings.load();
    if (s != null) await OwnApplianceKeys.keepOldTag(s, old);
  } catch (e) {
    await logError('sync.tag', e, typeOnly: true);
  }
}

/// SAFE-PAIR: the shared keys that travel only with [kSafePair] (the
/// privacy statement says so first).
const _safePairOnly = {'devices', 'yourSystem'};

/// SAFE-PAIR: whether [d] needs a token, password or login this phone
/// keeps in its secure store ([DeviceProtocol.needsSecret]): never shared.
bool _needsToken(DeviceConfig d) => d.protocol?.needsSecret ?? false;

/// SAFE-PAIR: [mine] with a housemate's linked devices ([theirs], the
/// JSON of [DevicesConfig]) of a kind [mine] has not got; one that needs a
/// token is never taken. A list written by a newer app is left alone.
DevicesConfig mergeHousemateDevices(DevicesConfig mine, Object? theirs) {
  if (mine.readOnly) return mine;
  var out = mine;
  for (final d in DevicesConfig.fromJson(theirs).usable) {
    if (_needsToken(d)) continue;
    if (out.items.any((o) => o.protocol?.kind == d.protocol?.kind)) continue;
    out = out.withDevice(d);
  }
  return out;
}
