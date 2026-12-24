import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../feedback/error_log.dart';

/// One stored JSON value (a log) under one key, read and changed the same
/// way everywhere (review 4, nr. 37).
///
/// * **One change at a time, in every isolate.** The app, the morning task
///   (WorkManager / BGAppRefresh) and the notification-action isolate all
///   change the logs. [update] reads the stored value, changes it and
///   writes it back while holding a [StoreLock] for the key, so a tap on
///   "Aangezet" in the message never overwrites, or is overwritten by, the
///   morning task.
/// * **Tolerant reading.** A value that is partly off keeps what can be
///   read ([decode] reports the rest through `damaged`); one that cannot
///   be read at all starts empty. Either way the stored text is kept
///   aside ONCE under [backupKey] before a later write replaces it.
/// * **A schema envelope** for new stores: with [version], the value is
///   stored as `{"v": version, "data": …}`, and an older value goes
///   through [migrate] first. The logs that existed before keep their own
///   format (the version is in the key's `_vN` suffix), so an older app
///   version, and the copies of a house (data/profiles.dart), still read
///   them: they pass no [version].
///
/// The stored text itself goes through [readRaw]/[writeRaw]; by default
/// SharedPreferencesAsync under [key].
class JsonStore<T> {
  /// The storage key; also names the lock.
  final String key;

  /// What a missing or unreadable value reads as.
  final T Function() empty;

  /// The value from decoded JSON. Calls `damaged` for anything it had to
  /// leave out (the stored text is then kept aside); may throw when the
  /// value cannot be read at all (then: [empty], kept aside too).
  final T Function(Object? json, void Function() damaged) decode;

  /// The JSON form of a value (as stored, without the envelope).
  final Object? Function(T value) encode;

  /// Where an unreadable or partly bad stored text is kept, once.
  final String? backupKey;

  /// The place for the error log ([logError], type only) when the text
  /// could not be read; null: not logged.
  final String? errorTag;

  /// The schema version for a store with an envelope; null: the value is
  /// stored as it is (the format of the existing logs).
  final int? version;

  /// Brings a stored value of version `from` (0: stored without an
  /// envelope) to [version]. Only with [version].
  final Object? Function(int from, Object? json)? migrate;

  /// The value when nothing is stored under [key] (e.g. an older layout
  /// under other keys); null: [empty].
  final Future<T?> Function()? whenMissing;

  final Future<String?> Function() _readRaw;
  final Future<void> Function(String raw) _writeRaw;

  JsonStore({
    required this.key,
    required this.empty,
    required this.decode,
    required this.encode,
    this.backupKey,
    this.errorTag,
    this.version,
    this.migrate,
    this.whenMissing,
    Future<String?> Function()? readRaw,
    Future<void> Function(String raw)? writeRaw,
  })  : _readRaw = readRaw ?? (() => SharedPreferencesAsync().getString(key)),
        _writeRaw =
            writeRaw ?? ((v) => SharedPreferencesAsync().setString(key, v));

  /// The stored value. Waits for changes this isolate started before; a
  /// read is one step, so it needs no lock across isolates. Throws when
  /// storage itself fails (not when the value is bad).
  Future<T> load() => StoreLock.local(key, _load);

  Future<T> _load() async => _parse(await _readRaw());

  /// Reads the stored value, lets [change] change it (in place, or by
  /// returning nothing new: [change] works on the object it gets) and
  /// writes it back when its text changed, all under the lock for [key].
  /// Returns what [change] returns. A failing read throws before anything
  /// is written (an empty value written over it would wipe the log).
  /// [change] must not call [load], [update] or [save] of this store (it
  /// would wait for itself).
  ///
  /// Right before writing it checks that the lock is still its own (review
  /// 5, §2.17): when the whole process was frozen (Android's cached-app
  /// freezer, iOS suspending a background task), a waiting isolate may
  /// have taken the lock as left behind. Then it reads again and applies
  /// [change] once more (so [change] may run twice) before it writes.
  Future<R> update<R>(FutureOr<R> Function(T value) change) async {
    for (var attempt = 0;; attempt++) {
      final out = await StoreLock.runOwned(key, (owned) async {
        final raw = await _readRaw();
        final value = await _parse(raw);
        final r = await change(value);
        final text = _text(value);
        if (text != raw) {
          if (attempt == 0 && !await owned()) return (false, null);
          await _writeRaw(text);
        }
        return (true, r);
      });
      if (out.$1) return out.$2 as R;
    }
  }

  /// Replaces the stored value with [value] (under the lock).
  Future<void> save(T value) =>
      StoreLock.run(key, () => _writeRaw(_text(value)));

  /// The text [save] stores for [value].
  String _text(T value) {
    final j = encode(value);
    return jsonEncode(version == null ? j : {'v': version, 'data': j});
  }

  Future<T> _parse(String? raw) async {
    if (raw == null) return await whenMissing?.call() ?? empty();
    var bad = false, newer = false;
    void damaged() => bad = true;
    T value;
    try {
      var j = jsonDecode(raw);
      if (version != null) j = _unwrap(j);
      value = decode(j, damaged);
    } on _NewerVersion catch (e) {
      bad = newer = true;
      value = empty();
      if (errorTag != null) {
        await logError(errorTag!, e, typeOnly: true).catchError((Object _) {});
      }
    } catch (e) {
      bad = true;
      value = empty();
      if (errorTag != null) {
        // The type only: the message can quote the stored text.
        await logError(errorTag!, e, typeOnly: true).catchError((Object _) {});
      }
    }
    if (bad) await _backup(raw, newer: newer);
    return value;
  }

  /// The data of an envelope, brought to [version]; a value without an
  /// envelope is version 0.
  Object? _unwrap(Object? j) {
    final enveloped = j is Map && j['v'] is int && j.containsKey('data');
    final from = enveloped ? j['v'] as int : 0;
    final data = enveloped ? j['data'] : j;
    if (from == version) return data;
    // Data of a newer app version (a downgrade): not damaged, so it is
    // kept apart from the first damaged copy ([_backup]).
    if (from > version!) throw _NewerVersion();
    if (migrate == null) {
      throw FormatException('$key: version $from, expected $version');
    }
    return migrate!(from, data);
  }

  /// Keeps [raw] under [backupKey] when that is still free. Data of a newer
  /// version is always kept, under its own key (`<backupKey>_newer`), so a
  /// downgrade loses it neither to an earlier damaged copy nor silently.
  Future<void> _backup(String raw, {bool newer = false}) async {
    final k = backupKey;
    if (k == null) return;
    try {
      final prefs = SharedPreferencesAsync();
      if (newer) {
        await prefs.setString('${k}_newer', raw);
      } else if (await prefs.getString(k) == null) {
        await prefs.setString(k, raw);
      }
    } catch (_) {
      // A courtesy copy. Not logged: the error log is such a store too, and
      // could loop.
    }
  }
}

/// [JsonStore.new]'s `readRaw` and `writeRaw` for a value kept as a plain
/// string list under [key] (SharedPreferencesAsync, the format of older
/// keys that an older app version still reads): the store sees it as a
/// JSON list of strings (review 5, §2.17: the nudge and morning-why logs).
({Future<String?> Function() read, Future<void> Function(String) write})
    stringListRaw(String key) => (
          read: () async {
            final l = await SharedPreferencesAsync().getStringList(key);
            return l == null ? null : jsonEncode(l);
          },
          write: (raw) => SharedPreferencesAsync().setStringList(key, [
                for (final e in jsonDecode(raw) as List)
                  if (e is String) e
              ]),
        );

/// A lock by name that holds across the isolates of the app.
///
/// Within an isolate: a queue (a free lock holds no future, so it also
/// works across test zones). Across isolates: a lock file in
/// [directory], made with an atomic create (a symbolic link whose target
/// names the holder: `pid:millis:random`).
///
/// Why not `RandomAccessFile.lock`: on Android and iOS that is an fcntl
/// lock, held per PROCESS. The app, the WorkManager task and the
/// notification-action isolate run in one process, so it would not keep
/// them apart (checked: a second isolate gets the same lock at once). An
/// exclusive create is atomic on every file system, across isolates and
/// processes. A single writer (one isolate that owns the logs) does not
/// work either: the background isolates run when the app does not.
///
/// A holder that died (the system ended the background task, the app was
/// killed) leaves its file behind. It counts as left behind when it names
/// another process that no longer runs (no `/proc/<pid>`; on iOS another
/// pid is always an earlier run), or when it is older than [staleAfter]
/// (a change takes milliseconds). Such a file is removed, if it still
/// names the same holder, and the lock taken. When the directory cannot
/// be used, the lock holds within the isolate only (as before).
class StoreLock {
  StoreLock._();

  /// The directory for the lock files. Android: the app's code cache
  /// (the engine sets Dart's temp dir to it, the same for every engine
  /// of the app); iOS: the app's tmp directory.
  static Directory Function() directory =
      () => Directory('${Directory.systemTemp.path}/store_locks');

  /// Whether to lock across isolates. Off under `flutter test`, where
  /// every test file runs in its own process with its own in-memory
  /// storage, and widget tests run on a fake clock (waiting for a file
  /// would never end); tests of the lock itself switch it on.
  static bool acrossIsolates =
      !Platform.environment.containsKey('FLUTTER_TEST');

  /// After this long a lock file counts as left behind. A change takes
  /// milliseconds; 30 s (review 5, §2.17, was 8 s) leaves room for a
  /// short freeze of the process before a waiting isolate takes over.
  static Duration staleAfter = const Duration(seconds: 30);

  static final _queues = <String, _Queue>{};
  static final _random = Random();

  /// Runs [f] holding [name] in this isolate only (reads).
  static Future<R> local<R>(String name, Future<R> Function() f) =>
      _queues.putIfAbsent(name, _Queue.new).run(f);

  /// Runs [f] holding [name] in this isolate and across isolates.
  static Future<R> run<R>(String name, Future<R> Function() f) =>
      local(name, () async {
        final held = acrossIsolates ? await _acquire(name) : null;
        try {
          return await f();
        } finally {
          if (held != null) await _release(held);
        }
      });

  /// Like [run], but [f] gets `owned`: whether this isolate still holds
  /// the lock across isolates (always true when it does not lock across
  /// isolates). For a holder that wants to check before it writes.
  static Future<R> runOwned<R>(
          String name, Future<R> Function(Future<bool> Function() owned) f) =>
      local(name, () async {
        final held = acrossIsolates ? await _acquire(name) : null;
        try {
          return await f(() async => held == null || await _owns(held));
        } finally {
          if (held != null) await _release(held);
        }
      });

  static Future<bool> _owns(_Held h) async {
    try {
      return await h.link.target() == h.token;
    } on FileSystemException {
      return false; // taken over and released in between
    }
  }

  static Future<_Held?> _acquire(String name) async {
    final Link link;
    try {
      final dir = directory();
      if (!dir.existsSync()) await dir.create(recursive: true);
      link = Link('${dir.path}/${name.replaceAll(RegExp(r'[^\w.-]'), '_')}.lock');
    } catch (_) {
      return null; // no directory: within the isolate only
    }
    var wait = 2;
    while (true) {
      final token = '$pid:${DateTime.now().millisecondsSinceEpoch}:'
          '${_random.nextInt(1 << 32).toRadixString(16)}';
      try {
        await link.create(token);
        return _Held(link, token);
      } on PathExistsException {
        // Held: see whether its holder is gone.
      } on FileSystemException {
        return null; // the file system refuses: within the isolate only
      }
      String? holder;
      try {
        holder = await link.target();
      } on FileSystemException {
        continue; // released in between: try again at once
      }
      if (_stale(holder)) {
        try {
          // Only the file judged stale (a new holder may have come).
          if (await link.target() == holder) await link.delete();
        } on FileSystemException {
          // Gone already.
        }
        continue;
      }
      await Future<void>.delayed(Duration(milliseconds: wait));
      wait = min(wait * 2, 50);
    }
  }

  static bool _stale(String holder) {
    final parts = holder.split(':');
    final p = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
    final t = parts.length > 1 ? int.tryParse(parts[1]) : null;
    if (p == null || t == null) return true;
    // Only where /proc exists (Android, Linux): on iOS and macOS every
    // other process would read as gone, and a live lock would be taken
    // over; there the age below decides.
    if (p != pid &&
        Directory('/proc').existsSync() &&
        !Directory('/proc/$p').existsSync()) {
      return true;
    }
    final age = DateTime.now().millisecondsSinceEpoch - t;
    // A clock set back counts too.
    return age.abs() > staleAfter.inMilliseconds;
  }

  static Future<void> _release(_Held h) async {
    try {
      // Taken over as left behind: then it is someone else's now.
      if (await h.link.target() == h.token) await h.link.delete();
    } on FileSystemException {
      // Gone already.
    }
  }
}

class _Held {
  final Link link;
  final String token;
  _Held(this.link, this.token);
}

/// One at a time within an isolate, in order of arrival.
class _Queue {
  bool _busy = false;
  final _waiting = <Completer<void>>[];

  Future<R> run<R>(Future<R> Function() f) async {
    if (_busy) {
      final turn = Completer<void>();
      _waiting.add(turn);
      await turn.future;
    } else {
      _busy = true;
    }
    try {
      return await f();
    } finally {
      if (_waiting.isNotEmpty) {
        _waiting.removeAt(0).complete();
      } else {
        _busy = false;
      }
    }
  }
}

/// [JsonStore._unwrap]: the stored data comes from a newer app version.
class _NewerVersion implements Exception {}
