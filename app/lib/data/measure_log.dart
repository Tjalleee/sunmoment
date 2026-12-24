// Grafieken (owner, 21 Dec 2026): the measured history of the charts
// (core/measure_history.dart). The live readings come every 10 s while
// Today is open (devices/live_service.dart); they go into the history in
// memory at once and are written when a bin is full (every 5 minutes) and
// when Today stops reading, so the store is not written every 10 s.
//
// Three stored parts (owner, 21 Dec 2026: the measurements "tot op zekere
// hoogte" in the backup, and shared with the housemates):
// - [daysKey], the kWh per day of 35 days: small, in the move file and the
//   automatic backup (data/phone_move.dart _extraKeys 'measureDays').
// - [binsKey], the 5-minute means of 48 hours: on this phone only, a
//   cache that is measured again (phoneMoveLeftOut).
// - [matesKey], what the housemates' phones measured in the same house,
//   from the household sync (lib/sync/sync.dart, encrypted): comes back
//   by sync, never in the file.
// The charts show this phone's history with the housemates' ([history]).
library;

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../core/live_reading.dart';
import '../core/measure_history.dart';
import 'json_store.dart';

class MeasureLog {
  MeasureLog._();

  static const binsKey = 'measure_bins_v1';
  static const daysKey = 'measure_days_v1';
  static const matesKey = 'measure_mates_v1';
  static const binsBackupKey = 'measure_bins_corrupt_backup';
  static const daysBackupKey = 'measure_days_corrupt_backup';
  static const matesBackupKey = 'measure_mates_corrupt_backup';

  static final _bins = JsonStore<List<MeasureBin>>(
    key: binsKey,
    empty: () => [],
    decode: (j, damaged) {
      if (j is! List) throw const FormatException('measure bins');
      return MeasureHistory.fromJson({'bins': j}, damaged).bins;
    },
    encode: (b) => MeasureHistory(b).binsToJson(),
    backupKey: binsBackupKey,
    errorTag: 'measure.bins',
    version: 1,
  );

  static final _days = JsonStore<Map<String, MeasureDay>>(
    key: daysKey,
    empty: () => {},
    decode: (j, damaged) {
      if (j is! Map) throw const FormatException('measure days');
      return MeasureHistory.fromJson({'days': j}, damaged).days;
    },
    encode: (d) => MeasureHistory(null, d).daysToJson(),
    backupKey: daysBackupKey,
    errorTag: 'measure.days',
    version: 1,
  );

  /// Housemate's slot → its part as sent ([MeasureHistory.toWire]).
  static final _mates = JsonStore<Map<String, Map<String, Object?>>>(
    key: matesKey,
    empty: () => {},
    decode: (j, damaged) {
      if (j is! Map) throw const FormatException('measure mates');
      final out = <String, Map<String, Object?>>{};
      for (final MapEntry(:key, :value) in j.entries) {
        if (key is String &&
            value is Map &&
            MeasureHistory.fromWire(value) != null) {
          out[key] = value.cast<String, Object?>();
        } else {
          damaged();
        }
      }
      return out;
    },
    encode: (m) => m,
    backupKey: matesBackupKey,
    errorTag: 'measure.mates',
    version: 1,
  );

  /// What the charts show: this phone's history with the housemates'
  /// ([MeasureHistory.withMates]). Empty until [load] (or the first
  /// [record]) read the store.
  static final history = ValueNotifier<MeasureHistory>(MeasureHistory());

  /// This phone's own history: what is stored and sent.
  static MeasureHistory _own = MeasureHistory();
  static Map<String, Map<String, Object?>> _mateWire = {};
  static List<MeasureHistory> _mateHistories = [];

  /// Round 7 (group AJ): whether a housemate's phone measured something
  /// still in the charts (the note under them names it).
  static bool get hasMates => _mateHistories.any((m) => !m.isEmpty);

  static Future<void>? _loading;
  static int? _savedSlot;
  static bool _dirty = false;

  /// The store could not be read: nothing is written over it this run.
  static bool _unreadable = false;

  /// [load] is done: memory holds the store.
  static bool _ready = false;

  /// Counts [forgetAll]: a read or write that began before it was called
  /// keeps its hands off memory and the store.
  static int _gen = 0;

  /// Reads the store once (later calls wait for the same read). A part
  /// that cannot be read starts empty (JsonStore keeps the text aside).
  static Future<void> load() => _loading ??= () async {
        final gen = _gen;
        try {
          // [record] waits for this read, so nothing is in memory yet.
          final bins = await _bins.load();
          final days = await _days.load();
          if (gen != _gen) return;
          _own = MeasureHistory(bins, days)..prune(clock.now().toUtc());
        } catch (_) {
          // Storage itself failed: the charts show what comes in now,
          // and the stored history is not written over.
          if (gen == _gen) _unreadable = true;
        }
        try {
          final mates = await _mates.load();
          if (gen == _gen) _setMates(mates);
        } catch (_) {
          // The housemates' part comes back with the next sync.
        }
        if (gen != _gen) return;
        _ready = true;
        _publish();
      }();

  static void _setMates(Map<String, Map<String, Object?>> wire) {
    _mateWire = wire;
    _mateHistories = [
      for (final w in wire.values) ?MeasureHistory.fromWire(w),
    ];
  }

  static void _publish() {
    history.value =
        _own.withMates(_mateHistories, nowUtc: clock.now().toUtc());
  }

  /// Adds the round's reading [r] (read at [atUtc]); writes the store when
  /// a new bin starts.
  static Future<void> record(LiveReading r, {DateTime? atUtc}) async {
    final gen = _gen;
    await load();
    // "Alles wissen" came meanwhile: a reading from before it is dropped.
    if (gen != _gen) return;
    final at = (atUtc ?? clock.now()).toUtc();
    _own.add(r, atUtc: at);
    _dirty = true;
    // A new object for the listeners (the history itself changed in
    // place).
    _publish();
    final slot = MeasureHistory.slotOf(at);
    if (_savedSlot == null) {
      _savedSlot = slot;
    } else if (slot != _savedSlot) {
      _savedSlot = slot;
      await flush();
    }
  }

  /// Writes what is not stored yet. Days stored meanwhile (a backup read
  /// in) are kept: merged ([MeasureHistory.mergeDays]), never written
  /// over.
  static Future<void> flush() async {
    if (!_dirty || _unreadable) return;
    _dirty = false;
    final gen = _gen;
    try {
      final stored = await _days.load();
      // "Alles wissen" came meanwhile: the old history is not written
      // back over the wiped store.
      if (gen != _gen) return;
      final merged = MeasureHistory.mergeDays(_own.days, stored);
      _own.days
        ..clear()
        ..addAll(merged);
      await _bins.save(_own.bins);
      if (gen != _gen) return;
      await _days.save(_own.days);
    } catch (_) {
      // Not stored this time: a measurement is never worth a crash.
      if (gen == _gen) _dirty = true;
    }
  }

  /// This phone's own history, without the housemates': what it sends
  /// them (lib/sync/sync.dart [MeasureHistory.toWire]). From memory once
  /// [load] is done, else from the store (the sync never waits for the
  /// screen's read).
  static Future<MeasureHistory> own() async {
    final now = clock.now().toUtc();
    if (_ready) return _own..prune(now);
    return MeasureHistory(await _bins.load(), await _days.load())..prune(now);
  }

  /// The housemates' parts after a sync: slot → part as it came. Only
  /// parts that can be read are kept.
  static Future<void> saveMates(Map<String, Map<String, Object?>> wire) async {
    // A read under way would put the older stored parts in memory after
    // this: wait for it first.
    final loading = _loading;
    if (loading != null) await loading;
    final kept = {
      for (final MapEntry(:key, :value) in wire.entries)
        if (MeasureHistory.fromWire(value) != null) key: value
    };
    // Nothing before, nothing now: no write.
    if (kept.isEmpty && (await mates()).isEmpty) return;
    if (_ready) {
      _setMates(kept);
      _publish();
    }
    try {
      await _mates.save(kept);
    } catch (_) {
      // Comes back with the next sync.
    }
  }

  /// The housemates' parts as kept ([saveMates]).
  static Future<Map<String, Map<String, Object?>>> mates() async {
    if (_ready) return _mateWire;
    try {
      return await _mates.load();
    } catch (_) {
      return const {};
    }
  }

  /// "Alles wissen en opnieuw beginnen" (data/start_over.dart): forgets
  /// everything in memory, as if the store were empty, and keeps a read
  /// or write that is under way (Today's last flush when it goes away)
  /// from putting the old history back after the wipe. Memory then stands
  /// for the empty store: a later [record] starts a new history.
  static void forgetAll() {
    _gen++;
    _own = MeasureHistory();
    _mateWire = {};
    _mateHistories = [];
    _loading = Future.value();
    _savedSlot = null;
    _dirty = false;
    _unreadable = false;
    _ready = true;
    history.value = MeasureHistory();
  }

  /// A move file was read in (data/phone_move.dart), or put back after a
  /// failed one: memory is read again from the store, so the charts show
  /// the moved days now and a later [flush] does not merge this phone's
  /// old days into them. Readings not stored yet are dropped with it.
  static Future<void> reloadFromStore() async {
    _gen++;
    _loading = null;
    _ready = false;
    _dirty = false;
    _unreadable = false;
    _savedSlot = null;
    await load();
  }

  /// Tests: forget what is in memory (the store stays).
  @visibleForTesting
  static void debugReset() {
    history.value = MeasureHistory();
    _own = MeasureHistory();
    _mateWire = {};
    _mateHistories = [];
    _loading = null;
    _savedSlot = null;
    _dirty = false;
    _unreadable = false;
    _ready = false;
    _gen++;
  }
}
