import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../feedback/error_log.dart';
import 'day_skips.dart';
import 'earn_back.dart' show HourlyWorth;
import 'json_store.dart';
import 'settings.dart';
import 'settings_registry.dart';

/// r4-p (review 4, #54): more than one house ("Thuis", "Vakantiehuis").
///
/// How it is kept: the house in use (the active one) keeps its data where
/// the app always kept it, under the usual keys ([houseKeys]). Every other
/// house is one copy of those keys under [Houses.copyKey]. Switching
/// copies the active house away, then puts the other house's copy in the
/// usual keys, and the app starts over. So:
/// - nothing moves for a user with one house: their data is house 1 as it
///   is (no migration step, nothing to lose), and an older app version
///   reads the house in use as before;
/// - every store (settings, sun log, shift log, yield log, off-grid
///   battery state in the settings) keeps working on its own key.
///
/// Per house: everything in [houseKeys]. For the whole app (never in a
/// house's copy): the household link and its sync, the purchase and the
/// trial, error and crash logs, the notification bookkeeping, which cards
/// were closed, and these settings fields ([appWideFields]): language,
/// look, and the notifications (on/off, times, rhythm, quiet hours, "even
/// geen meldingen", and since review 5 §3.5 the away period too: a pause
/// is about the person, not about a house). A switch carries them over
/// into the other house.
///
/// Review 5, §2.5 (r5-c): a switch holds the [StoreLock] of every house
/// key, in the order of [houseKeys], around the snapshot and the restore,
/// so a tap on "Aangezet" or a sync merge in another isolate waits
/// instead of landing in the wrong house or being lost. The background
/// pipeline also compares the house in use at its start and before it
/// writes (background/scheduler/pipeline.dart).
///
/// Safe against a stop half-way: the active house's copy is written and
/// read back first; then a marker ([Houses.switchingKey]) says which house
/// comes next; then its keys are written; the marker goes last. A start
/// that finds the marker finishes the switch ([Houses.finishSwitch]), the
/// copy of the house left is complete by then.

/// Where a key lives: the older store (SharedPreferences, as Settings and
/// DaySkips use it) or the newer one (SharedPreferencesAsync).
typedef HouseKey = ({String key, bool legacy});

/// The keys that belong to one house.
const List<HouseKey> houseKeys = [
  (key: 'settings_v1', legacy: true),
  // Review 5, §3.13 (r5-e): the skips moved to the async store; v1 is
  // still read when v2 is missing, so it travels with its house too.
  (key: 'day_skips_v2', legacy: false),
  (key: 'day_skips_v1', legacy: true),
  (key: 'dk_grid_file_v1', legacy: false),
  (key: 'sun_log_v2', legacy: false),
  // The sun log's older keys: read when sun_log_v2 is missing, so they
  // must travel with their house too.
  (key: 'sun_log_v1', legacy: false),
  (key: 'sun_log_starts_v1', legacy: false),
  (key: 'sun_log_kwh_v1', legacy: false),
  (key: 'sun_log_foreign_kwh_v1', legacy: false),
  (key: 'sun_log_lifetime_v1', legacy: false),
  (key: 'shift_log_v1', legacy: false),
  (key: 'yield_log_v1', legacy: false),
  // GROUP-X (angle 233): what a linked meter measured belongs to the
  // house it was measured in (data/measured_log.dart).
  (key: 'measured_sun_v1', legacy: false),
  // The charts' measurements of the house's own meter and panels, and what
  // its housemates measured (data/measure_log.dart).
  (key: 'measure_bins_v1', legacy: false),
  (key: 'measure_days_v1', legacy: false),
  (key: 'measure_mates_v1', legacy: false),
  (key: 'net_log_v1', legacy: false),
  (key: 'earned_back_v1', legacy: false),
  // Update 1, C22 (u1money): the hourly-export worth per year.
  (key: 'hourly_worth_v1', legacy: false),
  (key: 'boiler_klok_v1', legacy: false),
  (key: 'contract_compare_v1', legacy: false),
  // Fetched for the house's place: a copy for its own place.
  (key: 'forecast_cache_v1', legacy: false),
  (key: 'price_files_v1', legacy: false),
  // EIGEN-PRIJS (21 Dec 2026): the own Tibber prices of the house's home.
  (key: 'tibber_prices_v1', legacy: false),
  (key: 'home_prices_v1', legacy: false),
  (key: 'world_pack_v1', legacy: false),
  // kFineWeather: the cell memo of the v3 packs (data/world_weather.dart).
  (key: 'world_pack_v3', legacy: false),
  // Tester kHouses / backlog L12 (30 Nov 2026): every key the app stores
  // was looked at (test/houses_stress_test.dart lists the app-wide ones
  // with their reason). These were app-wide but belong to a house: the
  // settings of before "Instellingen overnemen" (offered back for 24
  // hours: in another house they would put this house's place and roof
  // there), the prices last seen for the yearly "Zijn je prijzen
  // veranderd?" and the notice "uurprijzen ... nog niet" (each house has
  // its own prices and place), the run of grey days of the house's
  // place, today's advised start Today saw last (else another house's
  // start reads as "verschoven"), and the safe start's note about a
  // setting of this house's settings put back.
  (key: 'settings_before_take_v1', legacy: true),
  (key: 'prices_seen_v1', legacy: false),
  (key: 'uur_geen_prijzen_gezien_v1', legacy: false),
  (key: 'grey_run_v1', legacy: false),
  (key: 'advice_shift_v1', legacy: false),
  // Ronde 6, groep AC: the window and starts this house was advised.
  (key: 'plan_anchor_v1', legacy: false),
  (key: 'settings_reset_field_v1', legacy: true),
  (key: 'settings_reset_seen_v1', legacy: true),
  // Review-N3188 (19 Dec 2026): the smart plug per appliance is an address in
  // this house's network (devices/smart_plug.dart); in another house it
  // would switch whatever has that address there.
  (key: 'smartPlugHosts', legacy: false),
];

/// Settings fields that stay with the app, not with a house: on a switch
/// the other house takes them from the house in use (top-level JSON keys
/// of Settings.toJson).
///
/// Review 5, §8.1 (r5-e): derived from the one register of settings
/// (data/settings_registry.dart, [KeyScope.app]).
final List<String> appWideFields = registeredAppWideKeys();

/// One house: an id that never changes and the name the user gave it.
class House {
  final String id;
  final String name;
  const House(this.id, this.name);

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

/// The houses and which one is in use.
class Houses {
  final List<House> list;
  final String activeId;

  /// Tester kHouses (30 Nov 2026): the lowest number never given to a
  /// house on this phone. An id is never given twice: the household link
  /// remembers the id of its house (sync/household.dart `houseId`), and a
  /// new house under the id of a removed one would get the link, and
  /// share its place and settings with the housemates of the old one.
  final int nextId;
  const Houses(this.list, this.activeId, {this.nextId = 1});

  /// One house only (or none named yet): the "Huizen" group stays hidden.
  bool get several => list.length > 1;

  House? get active {
    for (final h in list) {
      if (h.id == activeId) return h;
    }
    return null;
  }

  /// Review 5, §4.6 (r5-c): the name of the house in use when there is
  /// more than one (and the houses are on), for the title of Today and
  /// the notifications; null otherwise.
  /// A house without a name (review 17.1.2) gives none.
  String? get labelName {
    final name = active?.name;
    return housesEnabled && several && name != null && name.isNotEmpty
        ? name
        : null;
  }

  static const listKey = 'houses_v1';
  static const switchingKey = 'houses_switching_v1';
  static String copyKey(String id) => 'house_${id}_v1';

  /// The longest name kept.
  static const maxName = 40;

  /// Review 17.3.2: the id of the house in use, or null while a switch
  /// is half-way. A file built between two equal answers holds one house.
  static Future<String?> steadyActiveId() async {
    if (await SharedPreferencesAsync().getString(switchingKey) != null) {
      return null;
    }
    return (await load()).activeId;
  }

  /// The houses as stored; one unnamed house when none were added.
  static Future<Houses> load() async {
    String? raw;
    try {
      raw = await SharedPreferencesAsync().getString(listKey);
      if (raw == null) return const Houses([], '1');
      final j = jsonDecode(raw) as Map<String, dynamic>;
      // Review-046: the rules of addHouse and rename also when reading: an
      // id as _newId gives one, once; the name cleaned as there.
      final seen = <String>{};
      final list = [
        for (final h in j['list'] as List)
          if (h is Map &&
              h['id'] is String &&
              h['name'] is String &&
              RegExp(r'^[0-9]{1,6}$').hasMatch(h['id'] as String) &&
              seen.add(h['id'] as String))
            House(h['id'] as String, _clean(h['name'] as String)),
      ];
      final active = j['active'];
      final next = j['next'];
      if (list.isNotEmpty &&
          active is String &&
          list.any((h) => h.id == active)) {
        return Houses(list, active,
            nextId: _nextAfter(list, next is int ? next : 1));
      }
    } catch (e) {
      await logError('houses.load', e, typeOnly: true);
    }
    if (raw == null) return const Houses([], '1');
    try {
      return await _recover(raw);
    } catch (e) {
      await logError('houses.load.recover', e, typeOnly: true);
      return const Houses([], '1');
    }
  }

  /// Review 17.1.2: a list of houses that cannot be read. The text is
  /// kept once under its own key, and the list is built again from the
  /// copies of the other houses (their names fall back to the default),
  /// so they are not lost and their ids are never given again.
  static Future<Houses> _recover(String raw) async {
    final prefs = SharedPreferencesAsync();
    const keep = '${listKey}_corrupt';
    if (await prefs.getString(keep) == null) {
      await prefs.setString(keep, raw);
    }
    Object? active;
    Object? next;
    try {
      final j = jsonDecode(raw);
      if (j is Map) {
        active = j['active'];
        next = j['next'];
      }
    } catch (_) {
      // Not JSON at all: no hints.
    }
    final pattern = RegExp(r'^house_(\d+)_v1$');
    final found = <int>[
      for (final k in await prefs.getKeys())
        if (pattern.firstMatch(k) case final m?) int.parse(m.group(1)!),
    ]..sort();
    final ids = {for (final i in found) '$i'};
    var activeId = active is String && !ids.contains(active) ? active : null;
    if (activeId == null) {
      var n = 1;
      while (ids.contains('$n')) {
        n++;
      }
      activeId = '$n';
    }
    final list = [
      House(activeId, ''),
      for (final i in ids) House(i, ''),
    ];
    final h = Houses(list, activeId,
        nextId: _nextAfter(list, next is int ? next : 1));
    await logError('houses.load.recover', StateError('houses list unreadable'),
        typeOnly: true);
    await h._save();
    return h;
  }

  Future<void> _save() => SharedPreferencesAsync().setString(
      listKey,
      jsonEncode({
        'active': activeId,
        'list': [for (final h in list) h.toJson()],
        'next': _nextAfter([...list, House(activeId, '')], nextId),
      }));

  /// [next], or above the highest numbered id of [houses].
  static int _nextAfter(Iterable<House> houses, int next) {
    var n = next < 1 ? 1 : next;
    for (final h in houses) {
      final i = int.tryParse(h.id);
      if (i != null && i >= n) n = i + 1;
    }
    return n;
  }

  /// The id for a new house: never one given before ([nextId]).
  String _newId(Iterable<String> taken) {
    var n = nextId < 1 ? 1 : nextId;
    while (taken.contains('$n')) {
      n++;
    }
    return '$n';
  }

  // a25fix7 (robust-3): the one rule for a name (cleanName): by
  // characters as people see them (never half an emoji), without control
  // or direction characters, at most [maxName].
  static String _clean(String name) =>
      CustomAppliance.cleanName(name, max: maxName);

  /// Saves the house in use as [currentName] and adds a new house
  /// [newName] that starts as a copy of its settings, without its logs and
  /// without what belongs to this address alone ([onlyThisHouse]).
  /// The new house is then in use: the caller starts the app over.
  static Future<Houses> addHouse(
      {required String currentName, required String newName}) async {
    final now = await load();
    final current = House(now.activeId, _clean(currentName));
    final list = [
      for (final h in now.list)
        if (h.id == now.activeId) current else h,
      if (!now.list.any((h) => h.id == now.activeId)) current,
    ];
    final added =
        House(now._newId({for (final h in list) h.id}), _clean(newName));
    // The new house: this house's settings (its place and roof to change
    // next), no logs, no fetched files.
    final settings = await _read(houseKeys.first);
    await _writeCopy(added.id, {
      houseKeys.first.key: ?(settings is String
          ? _withoutOwn(settings)
          : settings),
    });
    await Houses([...list, added], now.activeId, nextId: now.nextId)._save();
    return switchTo(added.id);
  }

  /// Puts house [id] in use (see the file's comment for the order).
  static Future<Houses> switchTo(String id) async {
    final now = await load();
    if (!now.list.any((h) => h.id == id)) {
      throw ArgumentError('no house $id');
    }
    if (id == now.activeId) return now;
    await withHouseLocks(() async {
      // 1. The house in use, copied away and checked.
      final mine = await _snapshot();
      await _writeCopy(now.activeId, mine);
      final back = await _readCopy(now.activeId);
      if (back == null || jsonEncode(back) != jsonEncode(mine)) {
        throw StateError('house copy not kept');
      }
      // 2. Which house comes next, with the app-wide fields of now.
      await SharedPreferencesAsync().setString(
          switchingKey,
          jsonEncode({
            'from': now.activeId,
            'to': id,
            'app': _appWide(mine),
          }));
      // 3 and 4.
      await _finishSwitchLocked();
    });
    final after = await load();
    if (after.activeId != id) throw StateError('house not switched');
    return after;
  }

  /// Runs [f] holding the lock of every house key (data/json_store.dart),
  /// taken in the order of [houseKeys] and released in reverse: two
  /// switches never wait for each other crosswise, and a store's own
  /// `update` in another isolate waits for the switch to end. Review 5,
  /// §2.5 (r5-c).
  static Future<T> withHouseLocks<T>(Future<T> Function() f) {
    Future<T> nest(int i) => i >= houseKeys.length
        ? f()
        : StoreLock.run(houseKeys[i].key, () => nest(i + 1));
    return nest(0);
  }

  /// A switch that was stopped half-way is finished (at every start,
  /// from Settings.load); otherwise nothing. Never fails.
  ///
  /// Without a marker it takes no lock (the usual case, every start):
  /// a store that reads the settings inside its own `update` can never
  /// wait for itself here.
  static Future<void> finishSwitch() async {
    // Review 6, §21.7: with the houses off in a release build no switch
    // was ever started, so every Settings.load saves this read.
    if (kReleaseBuild && !kHouses) return;
    try {
      if (await SharedPreferencesAsync().getString(switchingKey) == null) {
        return;
      }
      await withHouseLocks(_finishSwitchLocked);
    } catch (e) {
      await logError('houses.switch', e, typeOnly: true);
    }
  }

  /// [finishSwitch] with the house locks held by the caller. Throws when
  /// the switch did not finish: an unreadable copy (or marker) is kept
  /// once under its own key and the marker removed, so it is not tried
  /// again at every start (review 17.1.1); after a write error the marker
  /// stays, to finish next time.
  static Future<void> _finishSwitchLocked() async {
    final prefs = SharedPreferencesAsync();
    final raw = await prefs.getString(switchingKey);
    if (raw == null) return;
    final String to;
    final Map<String, dynamic> app;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      to = j['to'] as String;
      app = (j['app'] as Map?)?.cast<String, dynamic>() ?? const {};
    } on Object catch (e) {
      if (e is! FormatException && e is! TypeError) rethrow;
      await prefs.remove(switchingKey);
      throw StateError('house switch marker unreadable');
    }
    final Map<String, Object>? copy;
    try {
      copy = await _readCopy(to);
    } on Object catch (e) {
      if (e is! FormatException && e is! TypeError) rethrow;
      final bad = await prefs.getString(copyKey(to));
      final keep = '${copyKey(to)}_corrupt';
      if (bad != null && await prefs.getString(keep) == null) {
        await prefs.setString(keep, bad);
      }
      await prefs.remove(switchingKey);
      throw StateError('house copy unreadable');
    }
    if (copy == null) {
      // Nothing to put in place (finished before, or never written):
      // leave the house in use as it is.
      await prefs.remove(switchingKey);
      return;
    }
    final settings = copy[houseKeys.first.key];
    final withApp = Map<String, Object>.of(copy);
    if (settings is String) {
      withApp[houseKeys.first.key] = _withAppWide(settings, app);
    }
    await _restore(withApp);
    final now = await load();
    await Houses(now.list, to, nextId: now.nextId)._save();
    // Done: the marker first, then the copy of the house now in use (it
    // lives in the usual keys). Stopped in between, the copy only stays.
    await prefs.remove(switchingKey);
    await prefs.remove(copyKey(to));
  }

  /// Renames house [id].
  static Future<Houses> rename(String id, String name) async {
    final now = await load();
    final h = Houses([
      for (final x in now.list) x.id == id ? House(id, _clean(name)) : x,
    ], now.activeId, nextId: now.nextId);
    await h._save();
    return h;
  }

  /// Removes house [id] and all its data. Never the house in use.
  static Future<Houses> remove(String id) async {
    final now = await load();
    if (id == now.activeId) throw ArgumentError('house in use');
    await SharedPreferencesAsync().remove(copyKey(id));
    // The removed id is never given again ([nextId]).
    final h = Houses([for (final x in now.list) if (x.id != id) x],
        now.activeId,
        nextId: _nextAfter(now.list, now.nextId));
    await h._save();
    return h;
  }

  /// A-09 (cluster delta, 29 Nov 2026): the stored values of house
  /// [id]'s copy (a house not in use), as [switchTo] keeps them; null
  /// when it has none. For the move file (data/phone_move.dart).
  static Future<Map<String, Object>?> copyOf(String id) async {
    try {
      return await _readCopy(id);
    } catch (e) {
      await logError('houses.copy', e, typeOnly: true);
      return null;
    }
  }

  /// A-09: a house name as the app keeps one ([maxName], no control
  /// characters).
  static String cleanName(String name) => _clean(name);

  /// A-09: the ids for [count] houses added next to the house in use on
  /// a phone with one house: numbers never given to a house here ([nextId]).
  static Future<List<String>> freeIds(int count) async {
    final now = await load();
    final taken = {now.activeId, for (final h in now.list) h.id};
    final out = <String>[];
    while (out.length < count) {
      final id = now._newId({...taken, ...out});
      out.add(id);
    }
    return out;
  }

  /// A-09: the houses of a move file, added on a phone with one house
  /// (data/phone_move.dart decides that before anything is written). The
  /// house in use keeps its data (the file's house in use was written
  /// there) and is named [activeName]; each of [added] gets its copy
  /// under its own id. Copies first, the list last, so the list never
  /// names a copy that is not there. Writing it twice gives the same
  /// result (a move stopped half-way is finished at the next start).
  static Future<void> addFromFile(
      {required String activeName,
      required List<({String id, String name, Map<String, Object> values})>
          added}) async {
    final now = await load();
    for (final h in added) {
      await _writeCopy(h.id, h.values);
    }
    final ids = {for (final h in added) h.id};
    final list = [
      House(now.activeId, _clean(activeName)),
      for (final h in now.list)
        if (h.id != now.activeId && !ids.contains(h.id)) h,
      for (final h in added) House(h.id, _clean(h.name)),
    ];
    await Houses(list, now.activeId,
            nextId: _nextAfter(added.map((h) => House(h.id, '')), now.nextId))
        ._save();
  }

  // The usual keys of the house in use, with their values as stored.
  static Future<Map<String, Object>> _snapshot() async {
    final out = <String, Object>{};
    for (final k in houseKeys) {
      final v = await _read(k);
      if (v != null) out[k.key] = v;
    }
    return out;
  }

  static Future<Object?> _read(HouseKey k) async {
    if (k.legacy) {
      return (await SharedPreferences.getInstance()).get(k.key);
    }
    final all =
        await SharedPreferencesAsync().getAll(allowList: {k.key});
    return all[k.key];
  }

  /// Writes [values] in the usual keys; a house key not in it is removed
  /// (the house had none).
  static Future<void> _restore(Map<String, Object> values) async {
    final legacy = await SharedPreferences.getInstance();
    final prefs = SharedPreferencesAsync();
    // Group N (round 3): another house may bring the older skips key.
    DaySkips.lookForLegacyAgain();
    for (final k in houseKeys) {
      final v = values[k.key];
      if (k.legacy) {
        // This store answers false on a failed write (a full phone): stop,
        // the marker and the copy stay to finish the switch later.
        final kept = switch (v) {
          null => await legacy.remove(k.key),
          String() => await legacy.setString(k.key, v),
          bool() => await legacy.setBool(k.key, v),
          int() => await legacy.setInt(k.key, v),
          double() => await legacy.setDouble(k.key, v),
          List() => await legacy.setStringList(k.key, v.cast<String>()),
          _ => true,
        };
        if (!kept) throw StateError('house value not kept');
      } else {
        if (v == null) {
          await prefs.remove(k.key);
        } else if (v is String) {
          await prefs.setString(k.key, v);
        } else if (v is bool) {
          await prefs.setBool(k.key, v);
        } else if (v is int) {
          await prefs.setInt(k.key, v);
        } else if (v is double) {
          await prefs.setDouble(k.key, v);
        } else if (v is List) {
          await prefs.setStringList(k.key, v.cast<String>());
        }
      }
    }
    // Group W (round 5): the per-year hourly figures are kept in memory
    // ([HourlyWorth]); read the new house's, so its cards never count at
    // the other house's figures until Today next reads them.
    await HourlyWorth.load();
  }

  // A copy keeps each value with its type: s(tring), b(ool), i(nt),
  // d(ouble), l(ist of strings).
  static Future<void> _writeCopy(String id, Map<String, Object> values) {
    Object tagged(Object v) => switch (v) {
          String() => ['s', v],
          bool() => ['b', v],
          int() => ['i', v],
          double() => ['d', v],
          List() => ['l', v],
          _ => ['s', '$v'],
        };
    return SharedPreferencesAsync().setString(copyKey(id),
        jsonEncode({for (final e in values.entries) e.key: tagged(e.value)}));
  }

  static Future<Map<String, Object>?> _readCopy(String id) async {
    final raw = await SharedPreferencesAsync().getString(copyKey(id));
    if (raw == null) return null;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final out = <String, Object>{};
    for (final e in j.entries) {
      final t = e.value;
      if (t is! List || t.length != 2) continue;
      final v = t[1];
      out[e.key] = switch (t[0]) {
        'b' => v as bool,
        'i' => (v as num).toInt(),
        'd' => (v as num).toDouble(),
        'l' => [for (final x in v as List) '$x'],
        _ => '$v',
      };
    }
    return out;
  }

  /// What of a house's settings belongs to that one address and does not
  /// go into a new house's copy: the linked devices and accounts, who
  /// installed the panels, what was measured or learned there, and the end
  /// of its contract.
  static const onlyThisHouse = {
    'devices',
    'homeConnect',
    'tibberHome',
    'homePrice',
    'yourSystem',
    'exportedKwh',
    'yearlyKwh',
    'yearlyKwhKwp',
    'yearlyKwhAt',
    'shade',
    'snowDays',
    'frozenWorth',
    'contractEnd',
    'contractSince',
    'powerLimitKw',
    'outages',
    'homeBatteryLevel',
    'machineNotes',
    'runsPerWeek',
    'calibration',
    'calibrationAnsweredDay',
    'yieldFactor',
    'yieldFactorFor',
    'yieldFactorDays',
    'learnFromDevice',
  };

  static String _withoutOwn(String settings) {
    try {
      final j = jsonDecode(settings) as Map<String, dynamic>;
      j.removeWhere((k, _) => onlyThisHouse.contains(k));
      return jsonEncode(j);
    } catch (_) {
      return settings;
    }
  }

  static Map<String, dynamic> _appWide(Map<String, Object> snapshot) {
    final raw = snapshot[houseKeys.first.key];
    if (raw is! String) return const {};
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final f in appWideFields) f: j[f],
      };
    } catch (_) {
      return const {};
    }
  }

  /// [settings] (JSON text) with the app-wide fields of [app]; a field
  /// the house in use did not have is removed (its default then).
  static String _withAppWide(String settings, Map<String, dynamic> app) {
    if (app.isEmpty) return settings;
    try {
      final j = jsonDecode(settings) as Map<String, dynamic>;
      for (final f in appWideFields) {
        if (!app.containsKey(f)) continue;
        final v = app[f];
        if (v == null) {
          j.remove(f);
        } else {
          j[f] = v;
        }
      }
      return jsonEncode(j);
    } catch (_) {
      return settings;
    }
  }
}
