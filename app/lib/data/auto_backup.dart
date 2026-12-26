import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart'
    show autoBackupEnabled, backgroundBackupEnabled, backupReadBackEnabled;
import '../core/place_clock.dart' show phoneDayIso, utcNow;
import '../feedback/error_log.dart';
import '../l10n/strings.dart';
import 'phone_move.dart'
    show PhoneMoveException, buildPhoneMoveFile, readPhoneMoveFile;
import 'backup_secrets.dart'
    show
        BackupSecrets,
        BackupSecretsState,
        backupSecretNamesSection,
        backupSecretsHashPart,
        backupSecretsSection;
import 'profiles.dart' show Houses;
import 'settings.dart' show Settings;
import 'shift_log.dart' show ShiftLog;
import 'sun_log.dart' show SunLog;
import 'yield_log.dart' show YieldLog;

/// "Automatische back-up" (owner, 23 November 2026; internal notes):
/// off unless the user turns it on in Settings → "Je gegevens". Android
/// only: the user picks a folder once (the system's folder picker, the
/// Storage Access Framework); the app then writes the same file as
/// "Bestand maken en delen" (data/phone_move.dart) into that folder by
/// itself:
///
///   * once a week, and at most once a day after the data changed;
///   * as `sunmoment-backup-YYYY-MM-DD.json`, the newest [autoBackupKeep]
///     kept; nothing else in the folder is ever touched;
///   * when the app opens or comes back ([startAutoBackup]); the
///     background runs have no folder access (the channel lives in the
///     activity), and a backup that waits for the next open is fine.
///     A-10 (cluster delta, 29 November 2026, [kBackgroundBackup], off):
///     also from the background task, through [PrefsBackupFolder]
///     ([AutoBackup.runInBackground]).
///
/// No account, nothing to us, no cloud: the app writes only into the
/// folder the user chose. Android's own cloud backup stays off
/// (allowBackup="false", data_extraction_rules.xml). Restoring is the
/// ordinary "Bestand openen", pointed at a file in that folder.
///
/// iOS has no such switch: iOS already puts the app's data in the
/// device's own backup (iCloud or a computer), when that is on.

/// The one stored value (newer store): [AutoBackupState] as JSON. On this
/// phone only: not in the move file, never shared; "Alles wissen" wipes
/// it (the switch is then off).
const autoBackupKey = 'auto_backup_v1';

/// How many backup files stay in the folder.
const autoBackupKeep = 2;

/// A backup at least this often while the switch is on.
const autoBackupEvery = Duration(days: 7);

/// After a failed try, the next try waits this long (a resume does not
/// try again and again).
const autoBackupRetry = Duration(hours: 6);

/// The names the app writes, and the only names it ever deletes.
final autoBackupFilePattern =
    RegExp(r'^sunmoment-backup-\d{4}-\d{2}-\d{2}\.json$');

/// The phone's own calendar day of [utc], as "2026-11-23".
String autoBackupDay(DateTime utc) => phoneDayIso(utc);

/// Group AI (round 6): the day of a backup or a move file as a screen
/// shows it, [local] on the same clock as [nowLocal]: "23 dec", with the
/// year when that is not this year ("23 dec 2025"). Before, a file of a
/// year ago read as one of this year, also where the passphrase "you had
/// then" is asked.
String backupDayText(DateTime local, DateTime nowLocal) =>
    local.year == nowLocal.year ? S.datumKort(local) : S.datumMetJaar(local);

/// "sunmoment-backup-2026-11-23.json".
String autoBackupFileName(DateTime utc) =>
    'sunmoment-backup-${autoBackupDay(utc)}.json';

/// "sunmoment-voor-overzetten-2026-11-23.json": the copy made just before
/// a file is read in (P045-0); never deleted by the app.
String autoBackupBeforeImportName(DateTime utc) =>
    'sunmoment-voor-overzetten-${autoBackupDay(utc)}.json';

/// Why the last try did not write.
enum AutoBackupProblem {
  /// The folder is gone or the app may no longer write in it.
  access,

  /// Writing failed (a full card, a folder that said no).
  write,

  /// vertrouwen1 N5 (kBackupReadBack): the file was written, but reading
  /// it back gave other text or a file "Bestand openen" cannot read. The
  /// older backups stay.
  unreadable,
}

/// What is stored under [autoBackupKey].
class AutoBackupState {
  final bool on;

  /// The folder (a tree URI) and its name for the screen.
  final String? folder;
  final String? folderName;

  /// When the last backup was written, its file and its content's
  /// fingerprint (the file without its creation time).
  final DateTime? lastUtc;
  final String? lastFile;
  final String? lastHash;

  /// vertrouwen1 N5 (kBackupReadBack): when the last backup was read back
  /// from the folder and found right ("Nagekeken"); equal to [lastUtc]
  /// when that backup was checked.
  final DateTime? checkedUtc;

  /// The last try that failed, and why; null after a good one.
  final DateTime? triedUtc;
  final AutoBackupProblem? problem;

  /// P044-0: the last backup made before the settings could not be read.
  /// The rotation never deletes it, so a fresh set-up after that cannot
  /// push the last good copy out. At most one such file.
  final String? keepFile;

  /// The last backup made before a log (runs, generation)
  /// was found damaged and started empty: it still has what the log lost,
  /// so the rotation never deletes it either. One file next to [keepFile].
  final String? keepLogFile;

  /// The damaged copies ([damagedLogKeys]) known already, so one damage
  /// keeps one file and not a newer one at every backup after it.
  final Set<String> damagedSeen;

  /// Back-up koppelsleutels: whether the last backup holds the device
  /// keys (encrypted); null when not known (written before this was kept).
  final bool? lastWithKeys;

  const AutoBackupState({
    this.on = false,
    this.folder,
    this.folderName,
    this.lastUtc,
    this.lastFile,
    this.lastHash,
    this.checkedUtc,
    this.triedUtc,
    this.problem,
    this.keepFile,
    this.keepLogFile,
    this.damagedSeen = const {},
    this.lastWithKeys,
  });

  /// The files the rotation never deletes.
  Set<String> get kept => {?keepFile, ?keepLogFile};

  /// Whether the last backup was read back and found right.
  bool get lastChecked =>
      lastUtc != null && checkedUtc != null && checkedUtc == lastUtc;

  static const off = AutoBackupState();

  AutoBackupState copyWith({
    DateTime? lastUtc,
    String? lastFile,
    String? lastHash,
    DateTime? checkedUtc,
    bool clearChecked = false,
    DateTime? triedUtc,
    AutoBackupProblem? problem,
    bool clearProblem = false,
    String? keepFile,
    String? keepLogFile,
    Set<String>? damagedSeen,
    bool? lastWithKeys,
    bool clearWithKeys = false,
  }) =>
      AutoBackupState(
        on: on,
        folder: folder,
        folderName: folderName,
        lastUtc: lastUtc ?? this.lastUtc,
        lastFile: lastFile ?? this.lastFile,
        lastHash: lastHash ?? this.lastHash,
        checkedUtc: clearChecked ? null : (checkedUtc ?? this.checkedUtc),
        triedUtc: clearProblem ? null : (triedUtc ?? this.triedUtc),
        problem: clearProblem ? null : (problem ?? this.problem),
        keepFile: keepFile ?? this.keepFile,
        keepLogFile: keepLogFile ?? this.keepLogFile,
        damagedSeen: damagedSeen ?? this.damagedSeen,
        lastWithKeys:
            clearWithKeys ? null : (lastWithKeys ?? this.lastWithKeys),
      );

  Map<String, dynamic> toJson() => {
        'on': on,
        'folder': ?folder,
        'folderName': ?folderName,
        'lastUtc': ?lastUtc?.toUtc().toIso8601String(),
        'lastFile': ?lastFile,
        'lastHash': ?lastHash,
        'checkedUtc': ?checkedUtc?.toUtc().toIso8601String(),
        'triedUtc': ?triedUtc?.toUtc().toIso8601String(),
        'problem': ?problem?.name,
        'keepFile': ?keepFile,
        'keepLogFile': ?keepLogFile,
        if (damagedSeen.isNotEmpty) 'damagedSeen': damagedSeen.toList(),
        'withKeys': ?lastWithKeys,
      };

  /// Tolerant: what cannot be read is left out (a broken value is off).
  static AutoBackupState fromJson(Object? j) {
    if (j is! Map) return off;
    String? str(String k) => j[k] is String ? j[k] as String : null;
    DateTime? time(String k) {
      final s = str(k);
      return s == null ? null : DateTime.tryParse(s)?.toUtc();
    }

    final folder = str('folder');
    final file = str('lastFile');
    final keep = str('keepFile');
    final keepLog = str('keepLogFile');
    final seen = j['damagedSeen'];
    return AutoBackupState(
      on: j['on'] == true && folder != null,
      folder: folder,
      folderName: str('folderName'),
      lastUtc: time('lastUtc'),
      lastFile:
          file != null && autoBackupFilePattern.hasMatch(file) ? file : null,
      lastHash: str('lastHash'),
      checkedUtc: time('checkedUtc'),
      triedUtc: time('triedUtc'),
      problem: AutoBackupProblem.values
          .where((p) => p.name == str('problem'))
          .firstOrNull,
      keepFile:
          keep != null && autoBackupFilePattern.hasMatch(keep) ? keep : null,
      keepLogFile: keepLog != null && autoBackupFilePattern.hasMatch(keepLog)
          ? keepLog
          : null,
      damagedSeen: {
        if (seen is List)
          for (final k in seen)
            if (k is String) k
      },
      lastWithKeys: j['withKeys'] is bool ? j['withKeys'] as bool : null,
    );
  }
}

/// Whether the move file [text] holds the encrypted device keys: true,
/// false when it names device keys but holds none of them, null when it
/// names none (nothing to hold).
bool? autoBackupHasKeys(String text) {
  try {
    final j = jsonDecode(text);
    if (j is! Map) return null;
    if (j[backupSecretsSection] is Map) return true;
    final names = j[backupSecretNamesSection];
    return names is List && names.isNotEmpty ? false : null;
  } catch (_) {
    return null;
  }
}

/// How long a due backup waits for a secure storage that cannot be read,
/// when the last backup held the device keys: two such runs (the rotation
/// keeps two) would push every backup with the keys out. After this a
/// backup without them is better than none.
const autoBackupKeysWait = Duration(days: 7);

/// The fingerprint of a move file's content, without its creation time,
/// so the same data gives the same fingerprint on another day.
String autoBackupHash(String fileText) {
  var text = fileText;
  try {
    final j = jsonDecode(fileText);
    if (j is Map<String, dynamic>) {
      j.remove('createdUtc');
      // Back-up koppelsleutels: a new nonce each time; the section counts
      // by what changes with the keys only (data/backup_secrets.dart).
      if (j.containsKey(backupSecretsSection)) {
        j[backupSecretsSection] =
            backupSecretsHashPart(j[backupSecretsSection]);
      }
      text = jsonEncode(j);
    }
  } catch (_) {
    // Not JSON (never ours): the text as it is.
  }
  // Only "did the data change since the last backup?", nothing secret,
  // so no cryptography here (that stays behind the one door,
  // lib/sync/crypto.dart): the length and a 64-bit FNV-1a of the bytes.
  final bytes = utf8.encode(text);
  var h = 0xcbf29ce484222325;
  for (final b in bytes) {
    h = (h ^ b) * 0x100000001b3;
  }
  String hex(int v) => v.toRadixString(16).padLeft(8, '0');
  return '${bytes.length.toRadixString(16)}-'
      '${hex(h >>> 32)}${hex(h & 0xffffffff)}';
}

/// Whether a backup is due at [nowUtc] for content with fingerprint
/// [hash]: never one yet; the last one a week ago or more; or the data
/// changed and the last one was not today. After a failed try, not
/// before [autoBackupRetry] has passed.
bool autoBackupDue(AutoBackupState s,
    {required DateTime nowUtc, required String hash}) {
  if (!s.on || s.folder == null) return false;
  final tried = s.triedUtc;
  if (s.problem != null &&
      tried != null &&
      nowUtc.difference(tried) < autoBackupRetry &&
      !nowUtc.isBefore(tried)) {
    return false;
  }
  final last = s.lastUtc;
  if (last == null) return true;
  // A clock set back: write, so the dates are right again.
  if (nowUtc.isBefore(last)) return true;
  if (nowUtc.difference(last) >= autoBackupEvery) return true;
  return hash != s.lastHash && autoBackupDay(nowUtc) != autoBackupDay(last);
}

/// What to delete after [written] was written into a folder with [names]:
/// the backup files (only names of [autoBackupFilePattern]) beyond the
/// newest [autoBackupKeep], and [replaced] (the previous backup with the
/// same content, so a week without changes does not push out the last
/// different one). Never [written], never [keep] (P044-0: the last copy
/// from before the settings or a log broke, not counted), never another
/// file.
List<String> autoBackupToDelete(List<String> names,
    {required String written,
    String? replaced,
    Set<String> keep = const {}}) {
  final ours = {
    for (final n in names)
      if (autoBackupFilePattern.hasMatch(n) && !keep.contains(n)) n,
    written,
  };
  final delete = <String>{};
  if (replaced != null &&
      replaced != written &&
      !keep.contains(replaced) &&
      autoBackupFilePattern.hasMatch(replaced) &&
      ours.contains(replaced)) {
    delete.add(replaced);
    ours.remove(replaced);
  }
  // P044-7 (open findings, 30 Nov 2026): files dated after [written]
  // (the phone's clock was ahead once) take no keep place, so the real
  // backups after it keep theirs. The newest of them stays (it holds what
  // was written then); older ones of them go. Names of one pattern sort
  // by date.
  final later = ours.where((n) => n.compareTo(written) > 0).toList()
    ..sort((a, b) => b.compareTo(a));
  for (final (i, n) in later.indexed) {
    ours.remove(n);
    if (i > 0) delete.add(n);
  }
  // The date is in the name: newest first. [written] always stays.
  final sorted = ours.toList()..sort((a, b) => b.compareTo(a));
  final newest = <String>{written};
  for (final n in sorted) {
    if (newest.length >= autoBackupKeep) break;
    newest.add(n);
  }
  delete.addAll(sorted.where((n) => !newest.contains(n)));
  return delete.toList()..sort();
}

/// How a write went.
enum FolderWrite { ok, access, failed }

/// A folder the user picked.
typedef PickedFolder = ({String uri, String name});

/// The folder on the phone (Android: FolderBackup.kt); tests use a fake.
abstract class BackupFolder {
  /// The system's folder picker; null when nothing was picked.
  Future<PickedFolder?> pick();

  /// Gives up the app's access to [folder] (switch off, other folder).
  Future<void> release(String folder);

  /// The file names in [folder]; null when the app cannot read it.
  Future<List<String>?> list(String folder);

  /// Writes [text] as [name] into [folder] (replacing a file of that
  /// name).
  Future<FolderWrite> write(String folder, String name, String text);

  /// Deletes [name] from [folder] (only backup file names).
  Future<bool> delete(String folder, String name);

  /// vertrouwen1 N5: the text of [name] in [folder], read back without
  /// changing it; null when it cannot be read.
  Future<String?> read(String folder, String name);
}

/// The Android side, channel "app.sunmoment/backup" (FolderBackup.kt).
/// Without it (iOS, tests) nothing is picked and nothing is written.
class ChannelBackupFolder implements BackupFolder {
  /// Review 17.5.1: how long one step in the folder may take. A step
  /// with no answer by then failed (a late answer is ignored), so one
  /// hanging cloud write never blocks every later backup. Not the
  /// folder picker: the user takes their time there.
  final Duration limit;
  const ChannelBackupFolder({this.limit = const Duration(seconds: 30)});
  static const _channel = MethodChannel('app.sunmoment/backup');

  Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      final f = _channel.invokeMethod<T>(method, args);
      return await (method == 'pickFolder' ? f : f.timeout(limit));
    } on TimeoutException {
      return null;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<PickedFolder?> pick() async {
    final m = await _call<Map<Object?, Object?>>('pickFolder');
    final uri = m?['uri'];
    if (uri is! String) return null;
    final name = m?['name'];
    return (uri: uri, name: name is String && name.isNotEmpty ? name : uri);
  }

  @override
  Future<void> release(String folder) =>
      _call<bool>('release', {'folder': folder});

  @override
  Future<List<String>?> list(String folder) async =>
      (await _call<List<Object?>>('list', {'folder': folder}))
          ?.whereType<String>()
          .toList();

  @override
  Future<FolderWrite> write(String folder, String name, String text) async =>
      switch (await _call<String>(
          'write', {'folder': folder, 'name': name, 'text': text})) {
        'ok' => FolderWrite.ok,
        'access' => FolderWrite.access,
        _ => FolderWrite.failed,
      };

  @override
  Future<bool> delete(String folder, String name) async =>
      await _call<bool>('delete', {'folder': folder, 'name': name}) ?? false;

  @override
  Future<String?> read(String folder, String name) =>
      _call<String>('read', {'folder': folder, 'name': name});
}

/// A-10 (cluster delta, 29 Nov 2026): the background task's question to
/// Android, and its answer, in the older store (the shared_preferences
/// file that SunMomentApplication.kt listens to). Each lives only for one
/// step: the question goes once answered, the answer once read.
const autoBackupRequestKey = 'auto_backup_request_v1';
const autoBackupAnswerKey = 'auto_backup_answer_v1';

/// A-10 ([kBackgroundBackup]): the folder as the background task's
/// isolate reaches it. That isolate has no "app.sunmoment/backup" channel
/// (it lives in the activity). Each step is one question in the
/// shared_preferences file ({id, method, folder, name, text}); the app's
/// process (SunMomentApplication.kt) hands it to FolderBackup.kt, which
/// does what the channel does and writes {id, value} back. No answer in
/// [wait]: the step failed (nothing is written, deleted or counted). The
/// folder picker and giving up the folder stay with the app itself.
class PrefsBackupFolder implements BackupFolder {
  final Duration wait;
  final Duration poll;

  /// 17.14.1: the end of the whole background run. A step never waits
  /// past it, so the run ends before the task's own limit; null: only
  /// [wait] per step.
  final DateTime? deadline;
  const PrefsBackupFolder(
      {this.wait = const Duration(seconds: 20),
      this.poll = const Duration(milliseconds: 200),
      this.deadline});

  /// This folder with [end] as the end of the run.
  PrefsBackupFolder until(DateTime end) =>
      PrefsBackupFolder(wait: wait, poll: poll, deadline: end);

  static var _count = 0;

  Future<Object?> _ask(String method, Map<String, Object?> args) async {
    final id = '${DateTime.now().microsecondsSinceEpoch}-${_count++}';
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
      await prefs.remove(autoBackupAnswerKey);
      var end = DateTime.now().add(wait);
      final last = deadline;
      if (last != null && last.isBefore(end)) end = last;
      // Review R3 (16 Dec 2026): "until" goes along. FolderBackup.kt starts
      // no step after it, nor once this question is taken away (finally
      // below), so a late write or delete cannot happen after the run.
      await prefs.setString(
          autoBackupRequestKey,
          jsonEncode({
            'id': id,
            'method': method,
            'until': end.millisecondsSinceEpoch,
            ...args
          }));
      while (DateTime.now().isBefore(end)) {
        await Future<void>.delayed(poll);
        // Android writes the answer in its own process: read it again.
        await prefs.reload();
        final raw = prefs.getString(autoBackupAnswerKey);
        if (raw == null) continue;
        final j = jsonDecode(raw);
        if (j is Map && j['id'] == id) return j['value'];
      }
      return null;
    } catch (e) {
      await logError('backup.bg', e, typeOnly: true);
      return null;
    } finally {
      try {
        await prefs?.remove(autoBackupRequestKey);
        await prefs?.remove(autoBackupAnswerKey);
      } catch (_) {
        // Written over by the next question.
      }
    }
  }

  @override
  Future<PickedFolder?> pick() async => null;

  @override
  Future<void> release(String folder) async {}

  @override
  Future<List<String>?> list(String folder) async {
    final v = await _ask('list', {'folder': folder});
    return v is List ? v.whereType<String>().toList() : null;
  }

  @override
  Future<FolderWrite> write(String folder, String name, String text) async =>
      switch (await _ask(
          'write', {'folder': folder, 'name': name, 'text': text})) {
        'ok' => FolderWrite.ok,
        'access' => FolderWrite.access,
        _ => FolderWrite.failed,
      };

  @override
  Future<bool> delete(String folder, String name) async =>
      await _ask('delete', {'folder': folder, 'name': name}) == true;

  @override
  Future<String?> read(String folder, String name) async {
    final v = await _ask('read', {'folder': folder, 'name': name});
    return v is String ? v : null;
  }
}

/// vertrouwen1 N5 (kBackupReadBack): whether [name] in [folder] reads back
/// as exactly [written], and as a file "Bestand openen" accepts. Never
/// throws.
Future<bool> autoBackupReadsBack(
    BackupFolder folder, String dir, String name, String written) async {
  try {
    final back = await folder.read(dir, name);
    if (back == null || back != written) return false;
    readPhoneMoveFile(back);
    return true;
  } catch (_) {
    return false;
  }
}

/// The result of [AutoBackup.run].
enum AutoBackupRun { notDue, written, failed }

class AutoBackup {
  /// The folder access; tests set a fake.
  static BackupFolder folder = const ChannelBackupFolder();

  /// P044-0: true while the stored settings cannot be read (main.dart
  /// points it at settingsUnreadable). Then nothing is written, and the
  /// last backup is kept for good ([AutoBackupState.keepFile]).
  static bool Function() settingsUnreadable = () => false;

  /// The file's text; tests set a fake. The same as "Bestand maken en
  /// delen".
  static Future<String> Function() buildFile =
      () => buildPhoneMoveFile(note: S.verhuisNotitie);

  /// Whether this phone can have the switch (Android).
  static bool get available =>
      autoBackupEnabled && defaultTargetPlatform == TargetPlatform.android;

  static Future<AutoBackupState> load() async {
    try {
      final raw = await SharedPreferencesAsync().getString(autoBackupKey);
      if (raw == null) return AutoBackupState.off;
      return AutoBackupState.fromJson(jsonDecode(raw));
    } catch (_) {
      return AutoBackupState.off;
    }
  }

  static Future<void> _save(AutoBackupState s) => SharedPreferencesAsync()
      .setString(autoBackupKey, jsonEncode(s.toJson()));

  /// Turns the switch on with [picked] (the previous folder given up),
  /// and writes the first backup at once.
  static Future<AutoBackupState> turnOn(PickedFolder picked) async {
    final before = await load();
    if (before.folder != null && before.folder != picked.uri) {
      await folder.release(before.folder!);
    }
    // P044-0: the same folder again keeps its kept copy. A folder whose
    // backup files this install does not know (another phone's, or from
    // before the switch went off) keeps its newest one: the first backups
    // here must not write over it or rotate it out.
    final same = before.folder == picked.uri;
    var keep = same ? before.keepFile : null;
    if (keep == null && !(same && before.lastFile != null)) {
      final names = (await folder.list(picked.uri) ?? const <String>[])
          .where(autoBackupFilePattern.hasMatch)
          .toList()
        ..sort((a, b) => b.compareTo(a));
      keep = names.firstOrNull;
    }
    await _save(AutoBackupState(
        on: true,
        folder: picked.uri,
        folderName: picked.name,
        keepFile: keep,
        keepLogFile: same ? before.keepLogFile : null,
        damagedSeen: same ? before.damagedSeen : const {}));
    await run(force: true);
    return load();
  }

  /// Turns the switch off: the folder's access is given up. The files
  /// already in it stay (they are the user's). P044-0: a kept copy is
  /// remembered (switch off, nothing else), so switching on again with
  /// the same folder still keeps it.
  static Future<void> turnOff() async {
    final before = await load();
    if (before.folder != null) await folder.release(before.folder!);
    if (before.kept.isNotEmpty && before.folder != null) {
      await _save(AutoBackupState(
          folder: before.folder,
          keepFile: before.keepFile,
          keepLogFile: before.keepLogFile,
          damagedSeen: before.damagedSeen));
    } else {
      await SharedPreferencesAsync().remove(autoBackupKey);
    }
  }

  static Future<AutoBackupRun>? _running;

  /// Writes a backup when one is due ([force]: "Nu een back-up maken",
  /// always). Never throws; one at a time.
  /// [deadline] (17.14.1, background only): the old files are only
  /// deleted until then; the new backup is stored first.
  static Future<AutoBackupRun> run({bool force = false, DateTime? deadline}) {
    final busy = _running;
    if (busy != null) {
      // Review 17.3.1: a forced run (a new folder, "Nu een back-up
      // maken") does not end in the run that is busy, with the folder of
      // before: it waits for it and then runs itself.
      if (!force) return busy;
      return busy
          .then((_) => null, onError: (Object _) => null)
          .then((_) => run(force: true, deadline: deadline));
    }
    final f = _run(force, deadline).catchError((Object e) async {
      await logError('backup.run', e, typeOnly: true);
      // P044-5: a file that could not even be made is a failed try too:
      // the tile says so, and the pause before the next try holds.
      try {
        final s = await load();
        if (s.on) {
          await _save(s.copyWith(
              triedUtc: utcNow(), problem: AutoBackupProblem.write));
        }
      } on Object catch (e2) {
        await logError('backup.run.save', e2, typeOnly: true);
      }
      return AutoBackupRun.failed;
    }).whenComplete(() => _running = null);
    return _running = f;
  }

  /// A second backup on one day writes over that day's file. When that
  /// fails (cut off, or it does not read back and is deleted), the last
  /// backup is gone: the tile must not show it as there and checked.
  static AutoBackupState _forgetSameName(AutoBackupState s, String name) =>
      s.lastFile != name
          ? s
          : AutoBackupState(
              on: s.on,
              folder: s.folder,
              folderName: s.folderName,
              triedUtc: s.triedUtc,
              problem: s.problem,
              keepFile: s.keepFile,
              keepLogFile: s.keepLogFile,
              damagedSeen: s.damagedSeen);

  /// The logs in a backup, by the copy kept when one was found damaged
  /// (data/json_store.dart).
  static const damagedLogKeys = {
    SunLog.corruptBackupKey,
    ShiftLog.corruptBackupKey,
    YieldLog.corruptBackupKey,
  };

  /// A log found damaged since the last backup: that backup is the last
  /// one with what the log held, so it is kept for good. Before, two
  /// weekly backups with the emptied log deleted it.
  static Future<AutoBackupState> _keepBeforeDamage(AutoBackupState s) async {
    // Read once: a damaged log is only found (and kept aside) by reading.
    await SunLog.load();
    await ShiftLog.load();
    await YieldLog.load();
    final have = await SharedPreferencesAsync().getKeys(
        allowList: damagedLogKeys);
    final fresh = have.difference(s.damagedSeen);
    if (fresh.isEmpty) return s;
    final next = s.copyWith(
        keepLogFile: s.keepLogFile ?? s.lastFile,
        damagedSeen: {...s.damagedSeen, ...fresh});
    await _save(next);
    return next;
  }

  static Future<AutoBackupRun> _run(bool force, DateTime? deadline) async {
    var s = await load();
    final dir = s.folder;
    if (!s.on || dir == null) return AutoBackupRun.notDue;
    // P044-0: settings that cannot be read are not a backup; and the last
    // good one must survive the new set-up that follows.
    if (settingsUnreadable()) {
      final last = s.lastFile;
      if (s.keepFile == null && last != null) {
        await _save(s.copyWith(keepFile: last));
      }
      // 17.4.1: "Nu een back-up maken" then says it did not work.
      return force ? AutoBackupRun.failed : AutoBackupRun.notDue;
    }
    final now = utcNow();
    // Not due even if the data changed (a backup today, a failed try just
    // now): the file is not even made.
    if (!force && !autoBackupDue(s, nowUtc: now, hash: '')) {
      return AutoBackupRun.notDue;
    }
    // Back-up koppelsleutels: the secure storage cannot be read now (the
    // switch may be on), and the last backup held the keys: wait for the
    // next run rather than write one without them (autoBackupKeysWait).
    if (!force &&
        s.lastWithKeys == true &&
        (s.lastUtc == null ||
            now.difference(s.lastUtc!) < autoBackupKeysWait) &&
        await BackupSecrets.state() == BackupSecretsState.unreadable) {
      return AutoBackupRun.notDue;
    }
    // Review 17.3.2: never a file built while the house was switched.
    final house = await Houses.steadyActiveId();
    if (house == null) return AutoBackupRun.notDue;
    final text = await buildFile();
    if (await Houses.steadyActiveId() != house) return AutoBackupRun.notDue;
    // After the file was made: that read every log.
    s = await _keepBeforeDamage(s);
    final hash = autoBackupHash(text);
    if (!force && !autoBackupDue(s, nowUtc: now, hash: hash)) {
      return AutoBackupRun.notDue;
    }
    // Only a file that "Bestand openen" can read again may push an older
    // one out (P044-0).
    // A file that fails its own check (too big, say) is a failed try,
    // not "nothing due": the tile then says so, and it is tried again.
    try {
      readPhoneMoveFile(text);
    } on PhoneMoveException catch (e) {
      await logError('backup.check', e, typeOnly: true);
      final current = await load();
      if (!current.on || current.folder != dir) return AutoBackupRun.notDue;
      await _save(current.copyWith(
          triedUtc: now, problem: AutoBackupProblem.write));
      return AutoBackupRun.failed;
    }
    final name = autoBackupFileName(now);
    // The kept copy is never written over, also not by "Nu een back-up
    // maken" (P044-0); the next day's backup gets its own name.
    if (s.kept.contains(name)) return AutoBackupRun.notDue;
    final result = await folder.write(dir, name, text);
    // The switch may have gone off (or "Alles wissen") meanwhile: then
    // nothing is stored again.
    final current = await load();
    if (!current.on || current.folder != dir) return AutoBackupRun.notDue;
    if (result != FolderWrite.ok) {
      await _save(_forgetSameName(current, name).copyWith(
          triedUtc: now,
          problem: result == FolderWrite.access
              ? AutoBackupProblem.access
              : AutoBackupProblem.write));
      return AutoBackupRun.failed;
    }
    // vertrouwen1 N5: read the file back before an older one may go. A
    // file that does not read back right deletes nothing and is not the
    // "last backup" (the older ones stay the way back).
    final checked = backupReadBackEnabled;
    if (checked && !await autoBackupReadsBack(folder, dir, name, text)) {
      // fixer 97: the file that failed goes, so a later rotation never
      // counts it as one of the newest and pushes a good one out. Not the
      // kept copy (P044-0), which is never written over by a due backup.
      if (!current.kept.contains(name)) await folder.delete(dir, name);
      await _save(_forgetSameName(current, name).copyWith(
          triedUtc: now, problem: AutoBackupProblem.unreadable));
      return AutoBackupRun.failed;
    }
    // 17.14.1: the new backup is stored before any old file goes, so a
    // run that is stopped during the clean-up still counts it.
    final replaced = hash == current.lastHash ? current.lastFile : null;
    final withKeys = autoBackupHasKeys(text);
    await _save(current.copyWith(
        lastUtc: now,
        lastFile: name,
        lastHash: hash,
        checkedUtc: checked ? now : null,
        clearChecked: !checked,
        clearProblem: true,
        lastWithKeys: withKeys,
        clearWithKeys: withKeys == null));
    bool late() => deadline != null && !DateTime.now().isBefore(deadline);
    if (late()) return AutoBackupRun.written;
    // Only the app's own files go; a list that cannot be read: nothing.
    final names = await folder.list(dir) ?? const <String>[];
    for (final n in autoBackupToDelete(
        names.contains(name) ? names : [...names, name],
        written: name,
        replaced: names.contains(replaced) ? replaced : null,
        keep: current.kept)) {
      if (late()) break;
      await folder.delete(dir, n);
    }
    return AutoBackupRun.written;
  }

  /// P045-0: before "Bestand openen" replaces this phone's data, the data
  /// of now goes into the backup folder as [autoBackupBeforeImportName].
  /// That name is not a backup name, so the rotation never deletes it.
  /// Only while the switch is on; never throws. True when a copy of
  /// today is there (written now, or kept from an earlier import).
  static Future<bool> copyBeforeImport() async {
    try {
      final s = await load();
      final dir = s.folder;
      if (!s.on || dir == null || settingsUnreadable()) return false;
      final text = await buildFile();
      readPhoneMoveFile(text);
      final name = autoBackupBeforeImportName(utcNow());
      // A second "Bestand openen" on one day keeps the first copy: that one
      // holds the data from before any file was read in.
      if ((await folder.list(dir))?.contains(name) ?? false) {
        try {
          final kept = await folder.read(dir, name);
          if (kept != null) {
            readPhoneMoveFile(kept);
            return true;
          }
        } catch (_) {
          // A broken copy: written again below.
        }
      }
      if (await folder.write(dir, name, text) != FolderWrite.ok) return false;
      // vertrouwen1 N5: only a copy that reads back counts as kept.
      return !backupReadBackEnabled ||
          await autoBackupReadsBack(folder, dir, name, text);
    } catch (e) {
      await logError('backup.import', e, typeOnly: true);
      return false;
    }
  }

  /// A-10 (cluster delta, 29 Nov 2026; [kBackgroundBackup], off): from the
  /// background task (background/scheduler.dart), after the morning
  /// pipeline: a backup when one is due, with the same rules as [run],
  /// through [PrefsBackupFolder]. Android only; not without readable
  /// settings (P044-0: the app's own start keeps the last good copy then).
  /// Never throws.
  static Future<AutoBackupRun> runInBackground() async {
    if (!backgroundBackupEnabled || !available) return AutoBackupRun.notDue;
    try {
      final s = await load();
      if (!s.on || s.folder == null) return AutoBackupRun.notDue;
      if (await Settings.load() == null) return AutoBackupRun.notDue;
      // 17.14.1: one end for the whole run, within the task's own limit
      // (background/scheduler.dart).
      final deadline = DateTime.now().add(backgroundRunLimit);
      final bf = backgroundFolder;
      folder = bf is PrefsBackupFolder ? bf.until(deadline) : bf;
      return await run(deadline: deadline);
    } catch (e) {
      await logError('backup.bg', e, typeOnly: true);
      return AutoBackupRun.failed;
    }
  }

  /// 17.14.1: how long one background run may take in all; the task
  /// waits a little longer ([backgroundTaskLimit]) as a safety net.
  static Duration backgroundRunLimit = const Duration(seconds: 9);
  static const backgroundTaskLimit = Duration(seconds: 12);

  /// A-10: the folder the background task uses; tests set a fake.
  static BackupFolder backgroundFolder = const PrefsBackupFolder();

  static AppLifecycleListener? _listener;

  /// From main (after the first frame): a backup when due, now and each
  /// time the app comes back. Nothing when the switch is off.
  static void start() {
    if (!available || _listener != null) return;
    _listener = AppLifecycleListener(onResume: () => unawaited(run()));
    unawaited(run());
  }

  @visibleForTesting
  static void resetForTest() {
    folder = const ChannelBackupFolder();
    backgroundFolder = const PrefsBackupFolder();
    backgroundRunLimit = const Duration(seconds: 9);
    buildFile = () => buildPhoneMoveFile(note: S.verhuisNotitie);
    settingsUnreadable = () => false;
    _listener?.dispose();
    _listener = null;
    _running = null;
  }
}
