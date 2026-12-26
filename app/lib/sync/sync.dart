import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../background/scheduler/common.dart' show noSunPlan;
import '../background/widget_sync.dart';
import '../config.dart';
import '../core/appliance_spec.dart';
import '../core/measure_history.dart';
import '../core/place_clock.dart';
import '../core/plan_context.dart';
import '../data/day_skips.dart';
import '../data/measure_log.dart';
import '../data/net_log.dart';
import '../data/os_http.dart';
import '../data/profiles.dart';
import '../data/settings.dart';
import '../data/shift_log.dart';
import '../data/sun_log.dart';
import '../feedback/error_log.dart';
import 'crypto.dart';
import 'household.dart';
import 'phone_name.dart';

import 'shared_settings.dart';

/// Household sync: the phones of one household share their sun log, so the
/// week card counts the runs of everyone ("samen bespaard") and a run one
/// housemate switched on shows as done on the other phone too.
///
/// No account and nothing readable on the server: every phone encrypts its
/// log with the household key (AES-256-GCM) before it leaves the phone. The
/// server (sync/edge.ts, a Bunny.net Edge Script in the EU) only keeps one
/// encrypted block per phone under random numbers, and hands a household's
/// blocks to whoever knows its number. Every phone publishes only its OWN
/// runs ("yyyy-mm-dd|appliance", the last 70 days); the others keep a copy
/// per phone and replace it at every sync, so a run taken back ("Ongedaan
/// maken") goes everywhere. The screen shows the union, so the same run
/// logged on two phones counts once.
///
/// Only one sync, join or leave runs at a time in this isolate. The
/// morning task runs in another isolate: before it writes, a sync checks
/// that the phone is still in the same household.

/// The built-in appliances keep their id on the wire (every phone knows
/// them and work out their kWh themselves); own appliances get a tag and
/// their kWh. An older app version on a housemate's phone does not know a
/// new built-in appliance: no name and no kWh there until it is updated.
bool _core(String id) => ApplianceSpec.isBuiltIn(id);

/// An entry or id as it goes out: own appliances get this install's tag
/// ([Household.installTag]), so 'eigen_1' of two phones stay apart.
///
/// C25 (update 1, u1house): an own appliance taken over from a housemate
/// keeps that housemate's key ([ownKeys], [OwnApplianceKeys]), so both
/// phones send its runs under the same key.
@visibleForTesting
String toWire(String entryOrId, String tag,
    [Map<String, String> ownKeys = const {}]) {
  final i = entryOrId.lastIndexOf('|');
  final id = i < 0 ? entryOrId : entryOrId.substring(i + 1);
  if (_core(id) || id.contains('@')) return entryOrId;
  return '${entryOrId.substring(0, i + 1)}${ownWireKey(id, tag, ownKeys)}';
}

/// C25 (update 1, u1house): a housemate's entry or id as this phone keeps
/// it; null when it is to be skipped.
/// - With this phone's [tag]: one of this phone's own appliances. From
///   another install ([otherInstall]: its block names another tag) that
///   is a housemate's run on an appliance it took over from here: kept
///   under the local id, so the same run counts once and shows as done.
///   From a block without a tag (an older app passing on what it got) or
///   with this tag (the phone this one moved from): skipped, as before.
/// - A key this phone took over ([byWire]: wire key → local id): the
///   local id.
@visibleForTesting
String? fromMate(String entryOrId, String tag, Map<String, String> byWire,
    {required bool otherInstall}) {
  final i = entryOrId.lastIndexOf('|');
  final id = i < 0 ? entryOrId : entryOrId.substring(i + 1);
  final head = entryOrId.substring(0, i + 1);
  if (id.endsWith('@$tag')) {
    return otherInstall ? fromWire(entryOrId, tag) : null;
  }
  final local = byWire[id];
  return local == null ? entryOrId : '$head$local';
}

/// An entry or id as it comes in: this phone's own appliances lose the tag
/// again (an older app version passed on what it got from us).
@visibleForTesting
String fromWire(String entryOrId, String tag) {
  final suffix = '@$tag';
  return entryOrId.endsWith(suffix)
      ? entryOrId.substring(0, entryOrId.length - suffix.length)
      : entryOrId;
}

/// What this phone publishes: its own runs of the last 70 days, and the
/// kWh of its appliances that are not one of the three built in. About
/// 30 bytes a run: five runs a day for 70 days stay under 16 kB, far below
/// the server's 48 kB (sync/edge.ts).
///
/// Also inside (so the server never sees them): 'at', when this block was
/// written (UTC ms; [kActiveDays]), and 'starts', the start the plan
/// showed for a run of today or yesterday (UTC ms), so the dryer on the
/// other phone waits for the washer that really started later; and
/// 'saved', what each run saved (kWh, two decimals; [SunLog.saved]), so
/// the money of the week counts a housemate's run as honestly as an own.
///
/// r4-m1 (review 4, #36): and 'settings', the house's part of this phone's
/// settings ([sharedSettingsOf]; about 2–4 kB), so a housemate can take
/// them over. Still format 'v': 1: an older app reads only the keys it
/// knows and ignores this one.
///
/// Review 5, §3.4 (r5-c): and 'done', the appliances this phone marked
/// "Al gedaan (niet op zon)" today ([doneToday], 'yyyy-mm-dd|appliance'
/// on the wire), so the other phone stops saying "Zet de timer". Today
/// only; it counts as no saving anywhere. "Vandaag niet" stays personal.
/// Additive: 'v' stays 1.
///
/// And 'cheap', the runs this phone started in the cheap hours today and
/// yesterday ([ShiftLog.shareable]: entry -> start in UTC ms, 0 when not
/// known), so two phones in a home without panels know each other's runs.
/// Today's also go into 'done': an app version that does not know 'cheap'
/// ignores it and shows the run as "Al gedaan". Never the kWh or money.
/// Additive: 'v' stays 1.
///
/// Grafieken (21 Dec 2026): and 'measure', what this phone's linked
/// devices measured, added after the block is fitted ([withMeasure]).
@visibleForTesting
Map<String, dynamic> buildPayload(SunLog log, PlanContext ctx,
    String tag, DateTime localToday,
    {DateTime? nowUtc,
    Map<String, dynamic>? settings,
    List<String> doneToday = const [],
    Map<String, DateTime?> cheap = const {},
    String name = '',
    Map<String, String> ownKeys = const {}}) {
  final own = log.ownWithin(localToday);
  final dayKey = SunLog.dayKey(localToday);
  final done = {
    for (final id in doneToday) '$dayKey|$id',
    for (final e in cheap.keys)
      if (e.startsWith('$dayKey|')) e,
  };
  final kwh = <String, double>{};
  String w(String e) => toWire(e, tag, ownKeys);
  for (final e in own) {
    final id = e.split('|').last;
    if (_core(id)) continue;
    kwh[w(id)] = ctx.sunRunKwh(id);
  }
  return {
    'v': 1,
    // C25: this install's tag, so a housemate can tell its runs on an
    // appliance taken over from there ([fromMate]) from passed-on ones.
    'tag': tag,
    'entries': [for (final e in own) w(e)],
    'kwh': kwh,
    'at': (nowUtc ?? utcNow()).millisecondsSinceEpoch,
    'starts': {
      for (final e in log.ownStartsWithin(localToday).entries)
        w(e.key): e.value.millisecondsSinceEpoch
    },
    'saved': {
      for (final e in log.ownSavedWithin(localToday).entries)
        w(e.key): (e.value * 100).round() / 100
    },
    'settings': ?settings,
    // Review 6, §13.4 (R3-F): the name the user gave this phone, when
    // there is one (sync/phone_name.dart).
    if (name.isNotEmpty) 'name': name,
    if (done.isNotEmpty) 'done': [for (final e in done) w(e)],
    if (cheap.isNotEmpty)
      'cheap': {
        for (final e in cheap.entries)
          w(e.key): e.value?.millisecondsSinceEpoch ?? 0
      },
  };
}

/// The appliance ids a housemate's block says are done on [localToday]
/// ('done', review 5 §3.4), with this phone's own tag taken off again.
@visibleForTesting
Set<String> doneTodayOf(Object? raw, DateTime localToday, String tag,
    [Map<String, String> byWire = const {}]) {
  if (raw is! List) return const {};
  final day = SunLog.dayKey(localToday);
  return {
    for (final e in raw)
      if (e is String && SunLog.entryPattern.hasMatch(e) && e.startsWith('$day|'))
        fromMate(e.substring(day.length + 1), tag, byWire, otherInstall: true)!
  };
}

/// The runs a housemate's block says it started in the cheap hours
/// ('cheap', [buildPayload]), as this phone keeps them (entry -> start,
/// null when not known). Anything of another form is left out.
@visibleForTesting
Map<String, DateTime?> cheapRunsOf(
    Object? raw, String? Function(String entry) mate) {
  if (raw is! Map) return const {};
  final out = <String, DateTime?>{};
  for (final e in raw.entries) {
    if (e.key is! String || !SunLog.entryPattern.hasMatch(e.key as String)) {
      continue;
    }
    final key = mate(e.key as String);
    // An own appliance of that phone that is not here: nothing to plan.
    if (key == null || key.contains('@')) continue;
    out[key] = _startsOf({key: e.value == 0 ? null : e.value}, [key])[key];
  }
  return out;
}

/// A phone counts as a housemate when it wrote its block within this many
/// days. An old install's block stays on the server for 90 days (after
/// a reinstall, say); its runs still count, but it is no "other phone".
const kActiveDays = 30;

/// Whether a block written at [atMs] (UTC ms; null: an older app that does
/// not say) is from a phone still in use at [nowUtc].
@visibleForTesting
bool activeBlock(Object? atMs, DateTime nowUtc) {
  if (atMs is! num) return true;
  final at = DateTime.fromMillisecondsSinceEpoch(atMs.toInt(), isUtc: true);
  // abs: a block stamped in the future (a phone whose clock runs ahead)
  // would otherwise stay "in use" until that date plus 30 days.
  return nowUtc.difference(at).abs() <= const Duration(days: kActiveDays);
}

/// A-11 H5 (cluster delta, 29 Nov 2026; backlog H5, review 6 §13.9): the
/// newest 'at' this phone saw per housemate's slot, for one household
/// ({"h": household id, "at": {slot: ms}}). A block older than that (an
/// old copy the server or a cache sent back) is skipped: that housemate's
/// runs, settings and "Al gedaan" stay as they were here, so an older
/// state never comes back. On this phone only, never in the file.
const syncMateAtKey = 'sync_mate_at_v1';

/// A remembered time further than this past this phone's clock is not
/// used: a housemate's clock that ran ahead and is right again must not
/// get its new blocks skipped until it catches up.
const kMateAtSlack = Duration(hours: 1);

/// Whether a block written at [at] is older than [newest], the newest
/// block seen from that slot before (UTC ms; null: none seen). A block or
/// a memory without a time is never older.
@visibleForTesting
bool olderBlock(Object? at, int? newest, DateTime nowUtc) {
  if (at is! num || newest == null) return false;
  if (newest > nowUtc.add(kMateAtSlack).millisecondsSinceEpoch) return false;
  return at < newest;
}

Future<Map<String, int>> _loadMateAt(String household) async {
  try {
    final raw = await SharedPreferencesAsync().getString(syncMateAtKey);
    if (raw == null) return {};
    final j = jsonDecode(raw);
    if (j is! Map || j['h'] != household || j['at'] is! Map) return {};
    return {
      for (final e in (j['at'] as Map).entries)
        if (e.value is num) '${e.key}': (e.value as num).toInt(),
    };
  } catch (_) {
    return {};
  }
}

Future<void> _saveMateAt(String household, Map<String, int> at) async {
  try {
    // Group AG (round 6): only when a time changed (every sync wrote it).
    final prefs = SharedPreferencesAsync();
    final text = jsonEncode({'h': household, 'at': at});
    if (await prefs.getString(syncMateAtKey) == text) return;
    await prefs.setString(syncMateAtKey, text);
  } catch (e) {
    await logError('sync.mateat', e, typeOnly: true);
  }
}

/// C45 (update 1, u1house): what the server takes per block (sync/edge.ts
/// MAX_BLOCK, the sealed block in base64) and what a block aims to stay
/// under, leaving room for a larger settings part.
const kBlockLimit = 48 * 1024;
const kBlockAim = 40 * 1024;

/// The size of [payload] once sealed and in base64: 12 bytes nonce and
/// 16 bytes tag around the JSON ([seal]).
@visibleForTesting
int sealedSize(Map<String, dynamic> payload) {
  final n = utf8.encode(jsonEncode(payload)).length + 12 + 16;
  return 4 * ((n + 2) ~/ 3);
}

/// How many steps [shrinkPayload] has.
const kShrinkSteps = 4;

/// [payload] made smaller, step by step: 1, 'saved' only for the last 7
/// days (older runs still count, each at its appliance's kWh); 2, runs
/// of the last 35 days only; 3, the last 14 days only; 4, also no shared
/// settings (the last resort: a housemate can no longer take them over).
/// Today's runs and 'done' always stay.
@visibleForTesting
Map<String, dynamic> shrinkPayload(
    Map<String, dynamic> payload, DateTime localToday, int step) {
  if (step <= 0) return payload;
  String from(int days) => SunLog.dayKey(DateTime(
      localToday.year, localToday.month, localToday.day - days));
  final keepFrom = from(step >= 3 ? 13 : step >= 2 ? 34 : 69);
  final savedFrom = from(6);
  bool keep(String e) => e.compareTo(keepFrom) >= 0;
  final entries = [
    for (final e in payload['entries'] as List? ?? const [])
      if (e is String && keep(e)) e
  ];
  final ids = {for (final e in entries) e.split('|').last};
  Map<String, dynamic> part(Object? m, bool Function(String) ok) => {
        if (m is Map)
          for (final e in m.entries)
            if (ok('${e.key}')) '${e.key}': e.value
      };
  final out = {
    ...payload,
    'entries': entries,
    'kwh': part(payload['kwh'], ids.contains),
    'starts': part(payload['starts'], keep),
    'saved': part(payload['saved'], (e) => e.compareTo(savedFrom) >= 0),
  };
  if (step >= 4) out.remove('settings');
  return out;
}

/// [payload], or the first [shrinkPayload] step that fits [kBlockAim].
@visibleForTesting
Map<String, dynamic> fitPayload(
    Map<String, dynamic> payload, DateTime localToday) {
  var out = payload;
  for (var step = 1;
      sealedSize(out) > kBlockAim && step <= kShrinkSteps;
      step++) {
    out = shrinkPayload(payload, localToday, step);
  }
  return out;
}

/// Grafieken (21 Dec 2026): [payload] with 'measure', what this phone
/// measured ([MeasureHistory.toWire]): the 5-minute bins of 48 hours, or
/// of 24 or 6 when the block would grow past [kBlockAim], else the days
/// only, else nothing (the runs and settings come first). 'k' marks the
/// half hour of the newest bin: [payloadHash] counts the measurements by
/// it, so a block is written for them at most every half hour.
@visibleForTesting
Map<String, dynamic> withMeasure(
    Map<String, dynamic> payload, MeasureHistory own, DateTime nowUtc) {
  final now = MeasureHistory.slotOf(nowUtc);
  final perHour = 60 ~/ kMeasureBin.inMinutes;
  final mark = own.bins.isEmpty ? 0 : own.bins.last.slot ~/ (perHour ~/ 2);
  for (final hours in const [48, 24, 6, 0]) {
    final m = hours == 0
        ? (own.days.isEmpty ? null : {'d': own.daysToJson()})
        : own.toWire(fromSlot: now - hours * perHour + 1);
    if (m == null) continue;
    final out = {
      ...payload,
      'measure': {...m, 'k': mark},
    };
    if (sealedSize(out) <= kBlockAim) return out;
  }
  return payload;
}

/// The starts a housemate's block shares, for its runs in [entries] only.
Map<String, DateTime> _startsOf(Object? raw, List<String> entries) {
  if (raw is! Map) return const {};
  final out = <String, DateTime>{};
  for (final e in raw.entries) {
    final v = e.value;
    // Review-017/074: a number outside DateTime's range would throw.
    if (v is! num || !v.isFinite || v.abs() > 8.64e15 ||
        !entries.contains(e.key)) {
      continue;
    }
    final t = DateTime.fromMillisecondsSinceEpoch(v.toInt(), isUtc: true);
    // The start of a run on that day, give or take a day (time zones).
    final day = DateTime.tryParse('${e.key}'.substring(0, 10));
    if (day == null || t.difference(DateTime.utc(day.year, day.month, day.day))
        .inHours.abs() > 48) {
      continue;
    }
    out['${e.key}'] = t;
  }
  return out;
}

List<int> _aad(String householdId, String deviceId) =>
    utf8.encode('sunmoment-sync-v1|$householdId|$deviceId');

/// Encrypted with the household key; bound to this household and slot, so
/// the server cannot move a block to another phone's place. On iOS by
/// CryptoKit, elsewhere in Dart; the bytes are the same ([SyncCrypto]).
@visibleForTesting
Future<String> seal(Household h, String deviceId, Map<String, dynamic> payload) async {
  return base64.encode(await SyncCrypto.instance.seal(
      key: h.key,
      plaintext: utf8.encode(jsonEncode(payload)),
      aad: _aad(h.id, deviceId)));
}

/// The payload of a block, or null when it is not valid (wrong key, broken).
@visibleForTesting
Future<Map<String, dynamic>?> open(Household h, String deviceId, String blob) async {
  try {
    final raw = base64.decode(blob);
    if (raw.length < 12 + 16) return null;
    final clear = await SyncCrypto.instance
        .open(key: h.key, sealed: raw, aad: _aad(h.id, deviceId));
    if (clear == null) return null;
    final j = jsonDecode(utf8.decode(clear));
    return j is Map<String, dynamic> && j['v'] == 1 ? j : null;
  } on PlatformException {
    // iOS could not do the step itself (not: "this block is not valid"):
    // the caller's sync fails this time, no block is taken for broken.
    rethrow;
  } on MissingPluginException {
    rethrow;
  } catch (_) {
    return null;
  }
}

/// The slot's write token: only phones with the key can make it, and the
/// server asks for it before it changes or removes that slot's block. So
/// knowing a household number is not enough to wipe a housemate's runs.
@visibleForTesting
Future<String> writeToken(Household h) async {
  final mac = await SyncCrypto.instance.hmacSha256(
      key: h.key,
      data: utf8.encode('sunmoment-write-v1|${h.id}|${h.deviceId}'));
  return mac.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

/// How a sync went.
enum SyncStatus {
  /// Fetched and published.
  ok,

  /// The household already has 8 phones; this one cannot publish.
  full,

  /// The server refused the block as too big.
  tooBig,

  /// The server refused the write token (should not happen).
  refused,

  /// No network, a time-out or a server error: it tries again later.
  unreachable,

  /// Review 5, §2.4 (r5-c): another house is in use than the one the
  /// link was made in; nothing was fetched or published.
  otherHouse,

  /// Group H (round 2): the server refused a new slot for now (HTTP 429,
  /// sync/edge.ts: at most 10 new slots an hour per network address).
  /// The runs came in; this phone's block waits ([syncBusyPause]).
  busy,
}

/// The result of one sync: how it went, how many runs came in or went
/// (a housemate took one back), and how many other phones there are.
class SyncResult {
  final SyncStatus status;
  final int added;
  final int removed;
  final int others;

  /// update 4 (a50 #32): today's "Al gedaan" marks of housemates that
  /// came in or went. They change Today and this phone's reminders too.
  final int doneChanged;

  /// Group AI (round 6): the failure was this phone having no connection
  /// (no network, a time-out, a Wi-Fi login page), not a server that
  /// answered wrongly; the household screen says which.
  final bool offline;

  /// Group AI (round 6): the housemates' blocks were read and merged
  /// before it failed (only this phone's own block did not go out).
  final bool fetched;
  const SyncResult(this.status,
      {this.added = 0,
      this.removed = 0,
      this.others = 0,
      this.doneChanged = 0,
      this.offline = false,
      this.fetched = false});
  bool get ok => status == SyncStatus.ok;

  /// Whether the runs on the screen changed: redraw (and plan again).
  bool get changed => added > 0 || removed > 0 || doneChanged > 0;
  @override
  String toString() =>
      'SyncResult($status, added: $added, removed: $removed, others: $others, '
      'doneChanged: $doneChanged, offline: $offline, fetched: $fetched)';
}

/// One at a time: sync, start, join and leave. (No chain of futures: a
/// free lock holds none, so it also works across test zones.)
class _Lock {
  bool _busy = false;
  final _waiting = <Completer<void>>[];
  Future<T> run<T>(Future<T> Function() f) async {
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

final _lock = _Lock();
DateTime? _lastSync;
Future<SyncResult?>? _running;
Future<SyncResult?>? _again;

/// Syncs this phone with its household, at most every two minutes unless
/// [force]. Safe to call often and without network. Null: nothing to do
/// (no household, no sync server, or just synced). When [force] comes
/// while a sync runs (a tap on "Aangezet"), one more sync follows it, so
/// the new run goes out.
///
/// Review 6, §13.1 (A-21): after a failed sync the next ones wait, so that
/// during an outage the phones ask less, not more. When the server did
/// not answer as it should: 2, 10, then 60 minutes ([syncPauseAfter]),
/// also for [force]. A full household, a refused token, a block too big
/// or no network on this phone (or a time-out): the calls without [force] (coming back
/// to the app) wait; a tap ([force]) still tries. [userAction] (the
/// button on the household screen) always tries and ends the pause.
Future<SyncResult?> syncHousehold(
    {bool force = false,
    bool userAction = false,
    http.Client? client,
    String? url}) {
  final u = url ?? syncUrl;
  if (userAction) {
    force = true;
    _clearPause();
  } else if (_running == null && _paused(force)) {
    return Future.value(null);
  }
  final running = _running;
  if (running != null) {
    if (!force) return running;
    return _again ??= running.then((_) => null, onError: (_) => null).then(
        (_) {
      _again = null;
      return _running ?? _launch(client, u);
    });
  }
  // A clock set back (by hand, or a bad network time) must not hold the
  // sync back until it reaches the old time again.
  final since = _lastSync == null ? null : utcNow().difference(_lastSync!);
  if (!force &&
      since != null &&
      !since.isNegative &&
      since < const Duration(minutes: 2)) {
    return Future.value(null);
  }
  return _launch(client, u);
}

Future<SyncResult?> _launch(http.Client? client, String url) {
  late final Future<SyncResult?> f;
  f = _lock.run(() async {
    _offline = false;
    final r = await _sync(client: client, url: url);
    _notePause(r);
    return r;
  }).whenComplete(() {
    if (identical(_running, f)) _running = null;
  });
  _running = f;
  return f;
}

@visibleForTesting
void resetSyncThrottle() {
  _lastSync = null;
  _clearPause();
}

/// Group H (round 2): this phone started, joined, left or moved to
/// another household. A pause or a hold of the household before (full, a
/// refused token, a block too big, a failing server) says nothing about
/// the new one: its first sync goes at once, also without a tap (after
/// a join on the welcome screen nobody taps "Nu bijwerken"). A left
/// slot is removed at the next sync instead of after the old pause.
void _linkChanged() {
  _lastSync = null;
  _clearPause();
}

/// Review 6, §13.1 (A-21): the pause after the [fails]-th failed sync in a
/// row where the server did not answer as it should.
@visibleForTesting
Duration syncPauseAfter(int fails) => fails <= 1
    ? const Duration(minutes: 2)
    : fails == 2
        ? const Duration(minutes: 10)
        : const Duration(minutes: 60);

/// Group H (round 2): how long the calls without a tap wait after a 429
/// ([SyncStatus.busy]): the server's Retry-After in seconds, between 2
/// and 60 minutes; 60 minutes when it gives none (sync/edge.ts sends
/// 3600).
@visibleForTesting
Duration syncBusyPause(String? retryAfter) {
  final s = int.tryParse(retryAfter?.trim() ?? '');
  if (s == null) return const Duration(minutes: 60);
  return Duration(seconds: s.clamp(120, 3600));
}

/// Set by [_sync] with a 429: the pause it asked for.
Duration _busyPause = const Duration(minutes: 60);

/// Group H (round 2): until when the server asked to wait after a 429,
/// in UTC; null when it gave no Retry-After (the screen then says "in
/// an hour") or when no 429 holds.
DateTime? _busyUntil;

/// Until when (UTC) the server's brake on new slots holds, as it said in
/// its Retry-After; null when it named no time or no brake holds.
DateTime? syncBusyUntil() => _busyUntil;

/// Failed syncs in a row where the server did not answer as it should,
/// the time of the last failed sync and how long to wait after it. In
/// memory only: the morning task runs in its own isolate, once a day.
int _fails = 0;
DateTime? _failedAt;
Duration _pause = Duration.zero;

/// Whether that pause also holds a tap ([syncHousehold] with force): only
/// when the server did not answer as it should.
bool _pauseForTaps = false;

/// Waits for the user: a full household, a refused token, a block too big.
bool _held = false;

/// Set by [_sync]: the failure was this phone having no network, or a
/// time-out (P035-3: on weak wifi that is the connection far more often
/// than the server). It does not make the pause longer and does not hold
/// a tap; only a real answer from the server (not 200, a bad body) does.
bool _offline = false;

void _clearPause() {
  _fails = 0;
  _failedAt = null;
  _pause = Duration.zero;
  _pauseForTaps = false;
  _held = false;
  _busyUntil = null;
}

bool _paused(bool force) {
  if (_held && !force) return true;
  final at = _failedAt;
  if (at == null || (force && !_pauseForTaps)) return false;
  final since = utcNow().difference(at);
  // A clock set back must not hold the sync back.
  return !since.isNegative && since < _pause;
}

void _notePause(SyncResult? r) {
  switch (r?.status) {
    case SyncStatus.full || SyncStatus.refused || SyncStatus.tooBig:
      _held = true;
    // Group H (round 2): not a failing server; its own wait, and a tap
    // still tries.
    case SyncStatus.busy:
      _failedAt = utcNow();
      _pauseForTaps = false;
      _pause = _busyPause;
    case SyncStatus.unreachable:
      if (!_offline) _fails++;
      _failedAt = utcNow();
      _pauseForTaps = !_offline;
      _pause = syncPauseAfter(_offline ? 1 : _fails);
    case SyncStatus.ok || SyncStatus.otherHouse || null:
      _clearPause();
  }
}

Map<String, String> get _agent => {'User-Agent': appUserAgent};
const _timeout = Duration(seconds: 15);

String _base(String url) => url.replaceAll(RegExp(r'/+$'), '');

/// Whether [h] is still the household on this phone (it may have been left
/// or swapped while the network was busy, also from the morning task).
Future<Household?> _still(Household h) async {
  final now = await Household.load();
  return now != null && now.id == h.id && now.deviceId == h.deviceId
      ? now
      : null;
}

Future<SyncResult?> _sync({http.Client? client, required String url}) async {
  if (url.isEmpty) return null;
  final c = netLogged(
      client ?? osHttpClient(), NetService.household, NetSent.household);
  try {
    await _retryLeaves(c, url);
    var h = await Household.load();
    final settings = await Settings.load();
    if (h == null || settings == null) return null;
    // Review 5, §2.4 (r5-c): the link belongs to one house. Another house
    // in use: nothing to do (its runs and settings are not this
    // household's). An older record (no house yet), or a house that no
    // longer exists: bound to the house in use now.
    // Tester kHouses (30 Nov 2026): with the houses on, a link whose
    // house was removed is not bound to the house in use: that would share
    // this house's place and runs with the other house's housemates
    // without a word. It waits, as in another house; "Ontkoppelen" ends
    // it.
    final houses = await Houses.load();
    final bound = h.houseId;
    if (bound == null ||
        !housesEnabled &&
            houses.list.isNotEmpty &&
            !houses.list.any((x) => x.id == bound)) {
      h = h.withHouse(houses.activeId);
      await h.save();
    }
    if (!h.activeIn(houses.activeId)) {
      return const SyncResult(SyncStatus.otherHouse);
    }
    final tag = await Household.installTag();
    final base = _base(url);
    final http.Response res;
    try {
      // Without our own block (we have it): less to send. A server from
      // before 28 October 2026 ignores the question and sends it anyway.
      final uri = Uri.parse('$base/v1/${h.id}?except=${h.deviceId}');
      res = await sendWithTimeout(c, 'GET', uri,
          headers: _agent, timeout: _timeout);
      // Group AB (round 5): a Wi-Fi login page in the server's place is
      // no connection, as for the weather and the prices
      // ([throwIfCaptivePortal]): no growing pause that holds a tap back
      // after the user has logged in to the Wi-Fi.
      throwIfCaptivePortal(res, uri);
    } catch (e) {
      // Debug builds only: the error names the URL, with the household
      // and slot numbers, and a release build's log is readable over USB.
      _offline = true;
      if (kDebugMode) debugPrint('sync: $e');
      await logError('sync', e, typeOnly: true);
      return const SyncResult(SyncStatus.unreachable, offline: true);
    }
    if (res.statusCode != 200) {
      // Review (household sync): the status code goes in the log (no URL:
      // it names the household), so a 404 or 429 is told from no network.
      await logErrorLine(errorLine(
          'sync', 'GET ${res.statusCode}', utcNow()));
      return const SyncResult(SyncStatus.unreachable);
    }
    final Map<String, dynamic> devices;
    // a25fix5 (sync-1): the answer names its blocks (a 'devices' map, also
    // an empty one): then a block that is not in it is gone.
    final bool devicesKnown;
    try {
      final body = jsonDecode(res.body) as Map;
      devicesKnown = body['devices'] is Map;
      devices = (body['devices'] as Map? ?? const {}).cast<String, dynamic>();
    } catch (e) {
      await logError('sync', e, typeOnly: true);
      return const SyncResult(SyncStatus.unreachable);
    }
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    var others = 0;
    var moved = false;
    // P031-0: the name of the phone that made a new code, as known here.
    String? movedBy;
    final nowUtc = utcNow();
    final byDevice = <String, List<String>>{};
    final startsBy = <String, Map<String, DateTime>>{};
    final savedBy = <String, Map<String, double>>{};
    final kwh = <String, double>{};
    final sharedBy = <String, Map<String, dynamic>>{};
    // Review 5, §3.4: what the housemates marked "Al gedaan" today.
    final doneByOthers = <String>{};
    // What the housemates started in the cheap hours ([ShiftLog.mates]).
    final cheapBefore = (await ShiftLog.load()).mates;
    final cheapBy = <String, Map<String, DateTime?>>{};
    // Without a plan on the sun such a run is shown with its start; with
    // one it (also) counts as "Al gedaan", which the sun's rows know.
    final priceOnly = noSunPlan(settings);
    // Review 6, §13.4 (R3-F): the names of the phones still in use.
    final names = <String, String>{};
    // Grafieken: what the housemates' phones measured ([withMeasure]).
    final measureBy = <String, Map<String, Object?>>{};
    // C25: own appliances taken over from a housemate keep its key.
    final ownKeys = await OwnApplianceKeys.forSettings(settings);
    final byWire = {for (final e in ownKeys.entries) e.value: e.key};
    SunLog? before;
    // A-11 H5: the newest block seen per slot, and the slots whose block
    // now is older than that.
    final mateAt = await _loadMateAt(h.id);
    final seenAt = <String, int>{};
    final stale = <String>{};
    for (final d in devices.entries) {
      if (d.key == h.deviceId || d.value is! String) continue;
      final p = await open(h, d.key, d.value as String);
      if (p == null) continue;
      // A-11 H5: an older block than one seen before: nothing of it is
      // used; what this phone kept of that slot stays (below).
      final pAt = p['at'];
      if (olderBlock(pAt, mateAt[d.key], nowUtc)) {
        stale.add(d.key);
        if (cheapBefore[d.key] case final kept?) cheapBy[d.key] = kept;
        final name = await PhoneNames.otherIn(d.key);
        final sameInstall = p['tag'] is String && p['tag'] == tag;
        if (!sameInstall &&
            p['moved'] != true &&
            activeBlock(mateAt[d.key], nowUtc)) {
          others++;
          if (name.isNotEmpty) names[d.key] = name;
        }
        continue;
      }
      if (pAt is num) seenAt[d.key] = pAt.toInt();
      // A housemate made a new pairing code: its note holds no runs. What
      // came in from that phone before the note stays here; what is from
      // the day of the note on goes (update 1, audit 30 dim. 18): that
      // phone publishes in its new household now, so a run it takes back
      // there must not stay here through this old copy.
      if (p['moved'] == true) {
        moved = true;
        // Of today and yesterday only: soon gone by itself.
        if (cheapBefore[d.key] case final kept?) cheapBy[d.key] = kept;
        if (movedBy == null || movedBy.isEmpty) {
          movedBy = await PhoneNames.otherIn(d.key);
        }
        final at = p['at'];
        if (at is num) {
          before ??= await SunLog.load();
          final day = SunLog.dayKey(placeTime(
              DateTime.fromMillisecondsSinceEpoch(at.toInt(), isUtc: true)));
          // Update 2 (u2house, audit 100 dim. 77): up to and including
          // the note's day. Those runs were published before the note
          // (a washer run this morning stays done here); the mover never
          // writes this household again, so nothing later can be in it.
          bool keep(String e) =>
              e.length >= 10 && e.substring(0, 10).compareTo(day) <= 0;
          final kept = [
            for (final e in before.mates[d.key] ?? const <String>[])
              if (keep(e)) e
          ];
          byDevice[d.key] = kept;
          startsBy[d.key] = {
            for (final e in (before.mateStarts[d.key] ?? const {}).entries)
              if (keep(e.key) && DateTime.tryParse(e.value) != null)
                e.key: DateTime.parse(e.value)
          };
          savedBy[d.key] = {
            for (final e in (before.mateSaved[d.key] ?? const {}).entries)
              if (keep(e.key)) e.key: e.value
          };
        }
        continue;
      }
      // C25: whether this block is another install's (it names its tag).
      final otherInstall = p['tag'] is String && p['tag'] != tag;
      String? mate(String e) =>
          fromMate(e, tag, byWire, otherInstall: otherInstall);
      // Only phones still in use count; an old block's runs still merge.
      final active = activeBlock(p['at'], nowUtc);
      // P031-1: this same install's earlier slot (the old phone, or before
      // a reinstall, with the moved tag) is no housemate: not counted,
      // not named, no settings to take over. Its runs still merge.
      final sameInstall = p['tag'] is String && p['tag'] == tag;
      final mateActive = active && !sameInstall;
      if (mateActive) others++;
      if (mateActive && PhoneNames.clean(p['name']).isNotEmpty) {
        names[d.key] = PhoneNames.clean(p['name']);
      }
      // r4-m1 (#36): the house's settings of a phone still in use.
      if (sharedDataOf(p['settings']) case final shared? when mateActive) {
        sharedBy[d.key] = shared;
      }
      final cheap = cheapRunsOf(p['cheap'], mate);
      // Not this install's own old slot: those runs are in the log here.
      if (cheap.isNotEmpty && p['tag'] != tag) cheapBy[d.key] = cheap;
      final todayKey = SunLog.dayKey(today);
      doneByOthers.addAll(doneTodayOf(p['done'], today, tag, byWire).where(
          (id) => !priceOnly || !cheap.containsKey('$todayKey|$id')));
      // Grafieken: a phone still in use, not this install's old slot
      // (that one measured here: it would count twice).
      if (p['measure'] case final Map m when mateActive) {
        measureBy[d.key] = m.cast<String, Object?>();
      }
      // A field of another form (a newer or broken block) counts as
      // empty: a cast here stopped the whole sync, publishing included,
      // for as long as that block was on the server.
      final entries = p['entries'];
      byDevice[d.key] = [
        if (entries is List)
          for (final e in entries)
            // Our own runs that an older app version passed on: skip
            // ([fromMate]).
            if (e is String && SunLog.entryPattern.hasMatch(e)) ?mate(e)
      ];
      final kwhOf = p['kwh'];
      for (final k in (kwhOf is Map ? kwhOf : const {}).entries) {
        final id = mate('${k.key}');
        // An appliance known here by a local id has its kWh here.
        if (k.value is num && id != null && id.contains('@')) {
          kwh[id] = (k.value as num).toDouble();
        }
      }
      final starts = p['starts'];
      startsBy[d.key] = _startsOf(
          starts is Map
              ? {
                  for (final e in starts.entries)
                    ?mate('${e.key}'): e.value
                }
              : null,
          byDevice[d.key]!);
      final saved = p['saved'];
      if (saved is Map) {
        savedBy[d.key] = {
          for (final e in saved.entries)
            if (e.value is num && (e.value as num).isFinite)
              ?mate('${e.key}'): (e.value as num).toDouble()
        };
      }
    }
    // update 4 (a50 #32): a phone whose block is gone from the server
    // (it left, was wiped, or joined again under a new slot): its runs
    // before today stay, today's go. A run it took back under its new
    // slot no longer stays "done" here through the old copy.
    // a25fix5 (sync-1): also when it was the last other phone (the server
    // answers ?except= with no blocks at all), as long as the answer names
    // its blocks ([devicesKnown]): the same event, the same result.
    if (devicesKnown) {
      before ??= await SunLog.load();
      final todayKey = SunLog.dayKey(today);
      for (final d in cheapBefore.entries) {
        if (devices.containsKey(d.key)) continue;
        cheapBy[d.key] = {
          for (final e in d.value.entries)
            if (!e.key.startsWith('$todayKey|')) e.key: e.value
        };
      }
      bool keep(String e) =>
          e.length >= 10 && e.substring(0, 10).compareTo(todayKey) < 0;
      for (final slot in before.mates.keys) {
        if (devices.containsKey(slot) || byDevice.containsKey(slot)) continue;
        final mine = before.mates[slot]!;
        if (mine.every(keep)) continue;
        byDevice[slot] = [for (final e in mine) if (keep(e)) e];
        startsBy[slot] = {
          for (final e in (before.mateStarts[slot] ?? const {}).entries)
            if (keep(e.key) && DateTime.tryParse(e.value) != null)
              e.key: DateTime.parse(e.value)
        };
        savedBy[slot] = {
          for (final e in (before.mateSaved[slot] ?? const {}).entries)
            if (keep(e.key)) e.key: e.value
        };
      }
    }
    final (:added, :removed) = await SunLog.mergeHousemates(byDevice, kwh,
        localToday: today, startsByDevice: startsBy, savedByDevice: savedBy);
    var doneChanged = 0;
    final log = await SunLog.load();
    final mergedAdded = added;
    List<String> ownDone = const [];
    try {
      ownDone = await DaySkips.ownDoneOn(today);
    } catch (_) {
      // Unreadable: no own runs marked done to tell the housemates.
    }
    final full = buildPayload(log, settings.planContext(), tag, today,
        settings: sharedSettingsOf(settings, tag: tag, ownKeys: ownKeys),
        doneToday: ownDone,
        cheap: (await ShiftLog.load()).shareable(today),
        name: await PhoneNames.own(),
        ownKeys: ownKeys);
    // Update 1 (audit 30, dim. 18): after a housemate's "new pairing
    // code" this household's code counts as given away: no place,
    // contract or phone name into it any more, only the runs.
    // Update 2 (u2house, D40): sticky. The note is written once and the
    // server drops it after 90 days; the code stays given away after
    // that, so [Household.moved] keeps counting until this phone joins
    // or starts another household.
    if (moved || h.moved) {
      full
        ..remove('settings')
        ..remove('name');
    }
    // Finding 25 (kShareSettingsChoice): the user chose not to share.
    if (shareSettingsChoiceEnabled && !await SettingsSharePref.on()) {
      full.remove('settings');
    }
    // C45: never more than the server takes ([fitPayload]).
    var payload = fitPayload(full, today);
    // Grafieken (owner, 21 Dec 2026: "De data zou wel ook met huisgenoten
    // gedeeld moeten worden"): what this phone measured, in the room the
    // runs and settings leave. Not into a code given away (as the place).
    // Off on this phone ("Metingen delen met huisgenoten"): none sent.
    if (chartsEnabled && !moved && !h.moved && await MeasureSharePref.on()) {
      try {
        payload = withMeasure(payload, await MeasureLog.own(), nowUtc);
      } catch (e) {
        await logError('sync.measure', e, typeOnly: true);
      }
    }
    // Left or switched in the meantime: write nothing.
    if (await _still(h) == null) return null;
    try {
      // Review 5, §3.4: the widget follows (a run a housemate did is off
      // it; one they took back returns, unless it was logged here).
      // A-11 H5: with an older block skipped, "Al gedaan" of the
      // housemates stays as it is this time (its marks are not known).
      final (:added, :gone) = stale.isNotEmpty
          ? (added: const <String>{}, gone: const <String>{})
          : await DaySkips.setFromHousemates(today, doneByOthers);
      doneChanged = added.length + gone.length;
      for (final id in added) {
        await markWidgetRunDone(today, id);
      }
      // A run a housemate logged for today, new in this merge, is off the
      // widget now for every caller ("Nu bijwerken" too), not only after
      // the next plan: or someone starts the machine twice.
      if (mergedAdded > 0) {
        final date = isoDay(today);
        final logged = {
          for (final runs in byDevice.values)
            for (final e in runs)
              if (e.startsWith('$date|')) e.substring(date.length + 1),
        }..removeAll(added);
        for (final id in logged) {
          if (!log.isLogged(today, id)) continue;
          await markWidgetRunDone(today, id);
          doneChanged++;
        }
      }
      // The same for a run they started in the cheap hours, or took back.
      final cheap = await ShiftLog.setMates(cheapBy, today);
      if (cheap.changed) {
        doneChanged += cheap.added.length + cheap.gone.length;
        // A new start, or a run of last evening, moves the plan too.
        if (cheap.added.isEmpty && cheap.gone.isEmpty) doneChanged++;
      }
      for (final id in cheap.added) {
        await markWidgetRunDone(today, id);
      }
      final left = {...gone, ...cheap.gone};
      if (left.isNotEmpty) {
        final skips = await DaySkips.load(today);
        final shift = await ShiftLog.load();
        for (final id in left) {
          if (!log.isLogged(today, id) &&
              !skips.containsKey(id) &&
              !shift.isStarted(SunLog.dayKey(today), id)) {
            await markWidgetRunDone(today, id, done: false);
          }
        }
      }
    } catch (e) {
      await logError('sync.done', e, typeOnly: true);
    }
    // update 4 (a50 #34): an own appliance taken over under an older
    // version gets one key with the housemate's (from the next sync on).
    if (sharedBy.isNotEmpty) {
      await OwnApplianceKeys.healByName(settings, tag, sharedBy.values);
    }
    // A-11 H5: a skipped slot keeps the settings kept of it, and the
    // newest block seen per slot is remembered (a slot gone from the
    // answer is forgotten).
    if (stale.isNotEmpty) {
      for (final kept in await SharedSettingsStore.load()) {
        if (stale.contains(kept.device)) sharedBy[kept.device] = kept.data;
      }
    }
    final ahead = nowUtc.add(kMateAtSlack).millisecondsSinceEpoch;
    final nextAt = {
      for (final e in mateAt.entries)
        if ((!devicesKnown || devices.containsKey(e.key)) && e.value <= ahead)
          e.key: e.value,
      for (final e in seenAt.entries)
        if (!mateAt.containsKey(e.key) ||
            mateAt[e.key]! > ahead ||
            mateAt[e.key]! < e.value)
          e.key: e.value,
    };
    // Group AI (round 6): written only when it changed (most syncs bring
    // no new block: one write less each time the app opens).
    if (!mapEquals(nextAt, mateAt)) await _saveMateAt(h.id, nextAt);
    // Group J (91): only what differs from this phone's own settings.
    await SharedSettingsStore.noteChanges(sharedBy,
        mine: sharedDataOf(sharedSettingsOf(settings, tag: tag, ownKeys: ownKeys)));
    await SharedSettingsStore.save(sharedBy);
    await PhoneNames.saveOthers(names);
    // Grafieken: a skipped slot keeps what was kept of it; a slot gone
    // from the answer is forgotten.
    if (chartsEnabled) {
      try {
        if (stale.isNotEmpty) {
          for (final e in (await MeasureLog.mates()).entries) {
            if (stale.contains(e.key)) measureBy[e.key] = e.value;
          }
        }
        await MeasureLog.saveMates(measureBy);
      } catch (e) {
        await logError('sync.measure', e, typeOnly: true);
      }
    }
    // P031-0: once on Today, with whom to ask for the new code.
    if (moved) {
      await MovedNotice.note(movedBy ?? '');
    } else if (!h.moved) {
      await MovedNotice.clear();
    }
    // Nothing new since the last write (only 'at' would differ): no PUT,
    // except once a day, so the others keep counting this phone
    // ([kActiveDays]).
    final slot = '${h.id}/${h.deviceId}';
    var hash = await payloadHash(payload);
    if (await _putStillCurrent(slot, hash, nowUtc)) {
      return await _done(h,
          added: added,
          removed: removed,
          others: others,
          moved: moved,
          doneChanged: doneChanged);
    }
    SyncStatus status;
    var smallest = false;
    while (true) {
      final blob = await seal(h, h.deviceId, payload);
      final http.Response put;
      try {
        put = await sendWithTimeout(
            c, 'PUT', Uri.parse('$base/v1/${h.id}/${h.deviceId}'),
            headers: {
              ..._agent,
              'Content-Type': 'text/plain',
              'X-Write-Token': await writeToken(h),
            },
            body: blob,
            timeout: _timeout);
      } catch (e) {
        _offline = true;
        if (kDebugMode) debugPrint('sync: $e');
        await logError('sync', e, typeOnly: true);
        await _noteOthers(h, others, moved: moved);
        return SyncResult(SyncStatus.unreachable,
            added: added,
            removed: removed,
            others: others,
            doneChanged: doneChanged,
            offline: true,
            fetched: true);
      }
      // Group AI (round 6): a Wi-Fi login page that took the PUT (200 with
      // a web page; the server answers 204 without a body) is no write.
      // Before, it counted as written: the block was remembered as sent
      // ([_rememberPut]) and not sent again for up to 20 hours, so the
      // housemates missed this phone's runs.
      if (isCaptivePortalAnswer(put)) {
        _offline = true;
        await logErrorLine(errorLine('sync', 'PUT login page', utcNow()));
        await _noteOthers(h, others, moved: moved);
        return SyncResult(SyncStatus.unreachable,
            added: added,
            removed: removed,
            others: others,
            doneChanged: doneChanged,
            offline: true,
            fetched: true);
      }
      status = switch (put.statusCode) {
        200 || 204 => SyncStatus.ok,
        409 => SyncStatus.full,
        413 => SyncStatus.tooBig,
        401 || 403 => SyncStatus.refused,
        429 => SyncStatus.busy,
        _ => SyncStatus.unreachable,
      };
      if (status == SyncStatus.busy) {
        final asked = put.headers['retry-after'];
        _busyPause = syncBusyPause(asked);
        _busyUntil = int.tryParse(asked?.trim() ?? '') == null
            ? null
            : utcNow().add(_busyPause);
      }
      // C45: still too big for this server (a smaller limit than
      // [kBlockLimit]): once more with the smallest block.
      if (status != SyncStatus.tooBig || smallest) break;
      smallest = true;
      payload = shrinkPayload(full, today, kShrinkSteps);
      hash = await payloadHash(payload);
    }
    if (status != SyncStatus.ok) {
      await _noteOthers(h, others, moved: moved);
      return SyncResult(status,
          added: added,
          removed: removed,
          others: others,
          doneChanged: doneChanged,
          fetched: true);
    }
    await _rememberPut(slot, hash, nowUtc);
    return await _done(h,
        added: added,
        removed: removed,
        others: others,
        moved: moved,
        doneChanged: doneChanged);
  } catch (e) {
    // Group AI (round 6): a step on this phone that failed (iOS could not
    // open a block, [open] rethrows it) is no server that answered
    // wrongly: no growing pause that also holds a tap back.
    if (e is PlatformException || e is MissingPluginException) {
      _offline = true;
    }
    if (kDebugMode) debugPrint('sync: $e');
    await logError('sync', e, typeOnly: true);
    return const SyncResult(SyncStatus.unreachable);
  } finally {
    if (client == null) c.close();
  }
}

/// Group AI (round 6): the housemates were read, but this phone's own
/// block did not go out (no connection, the server's brake on a new
/// slot, a full household): how many other phones there are, and a move
/// note seen, are still kept; the time of the last sync stays. Before, a
/// phone that had just joined showed "Nog niet gekoppeld. Deel de code
/// met de andere telefoon." while its housemate's runs were already in.
Future<void> _noteOthers(Household h, int others, {bool moved = false}) async {
  try {
    final cur = await _still(h);
    if (cur == null || (cur.others == others && (cur.moved || !moved))) {
      return;
    }
    await Household(
            id: cur.id,
            key: cur.key,
            deviceId: cur.deviceId,
            lastSyncUtc: cur.lastSyncUtc,
            others: others,
            moved: moved || cur.moved,
            houseId: cur.houseId)
        .save();
  } catch (e) {
    await logError('sync.others', e, typeOnly: true);
  }
}

/// A sync that went through: remembered, and the household's time of the
/// last sync.
Future<SyncResult?> _done(Household h,
    {required int added,
    required int removed,
    required int others,
    bool moved = false,
    int doneChanged = 0}) async {
  _lastSync = utcNow();
  final cur = await _still(h);
  if (cur == null) return null;
  // Update 2 (u2house, D40): once moved, moved until this phone joins,
  // starts or makes a household (a new record); never cleared by a sync.
  await cur.withSync(utcNow(), others, moved: moved || cur.moved).save();
  return SyncResult(SyncStatus.ok,
      added: added,
      removed: removed,
      others: others,
      doneChanged: doneChanged);
}

/// The last block this phone wrote: for which slot, a hash of its content
/// without 'at', and when (only on the phone).
const _lastPutKey = 'sync_last_put_v1';

/// At least this often the block is written, also when nothing changed: the
/// others count a phone as a housemate for [kActiveDays] after its last
/// write. Less than a day, so the daily morning task always writes.
const kPutAtLeastEvery = Duration(hours: 20);

/// A hash of what a block says, without the time it was written.
@visibleForTesting
Future<String> payloadHash(Map<String, dynamic> payload) async {
  final copy = Map<String, dynamic>.of(payload)..remove('at');
  // Grafieken: the measurements count by their mark ([withMeasure]), so
  // they alone cause a write at most every half hour.
  if (copy['measure'] case {'k': final k}) copy['measure'] = k;
  return base64.encode(
      await SyncCrypto.instance.sha256(utf8.encode(jsonEncode(copy))));
}

Future<bool> _putStillCurrent(String slot, String hash, DateTime nowUtc) async {
  try {
    final raw = await SharedPreferencesAsync().getString(_lastPutKey);
    if (raw == null) return false;
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final at = DateTime.fromMillisecondsSinceEpoch((j['at'] as num).toInt(),
        isUtc: true);
    final age = nowUtc.difference(at);
    return j['slot'] == slot &&
        j['hash'] == hash &&
        !age.isNegative &&
        age < kPutAtLeastEvery;
  } catch (_) {
    return false;
  }
}

Future<void> _rememberPut(String slot, String hash, DateTime nowUtc) async {
  try {
    await SharedPreferencesAsync().setString(
        _lastPutKey,
        jsonEncode({
          'slot': slot,
          'hash': hash,
          'at': nowUtc.millisecondsSinceEpoch,
        }));
  } catch (e) {
    // Review 6, §21.8: storage that fails is counted (type only).
    await logError('sync.lastput', e, typeOnly: true);
  }
}

/// Removes this phone's block; true when the server confirmed it.
Future<bool> _delete(http.Client c, String url, PendingLeave p) async {
  try {
    final r = await sendWithTimeout(
        c, 'DELETE', Uri.parse('${_base(url)}/v1/${p.id}/${p.device}'),
        headers: {..._agent, 'X-Write-Token': p.token}, timeout: _timeout);
    // Group AI (round 6): a Wi-Fi login page's 200 is no removal; the
    // leave stays queued, or the block (with the place and the settings)
    // stays readable for whoever has the code for 90 days.
    if (isCaptivePortalAnswer(r)) return false;
    // 403: the slot is not ours any more (removed and taken): nothing to do.
    return r.statusCode == 204 ||
        r.statusCode == 200 ||
        r.statusCode == 404 ||
        r.statusCode == 403;
  } catch (_) {
    return false;
  }
}

/// Puts the note of a new pairing code in the old slot; true when that
/// is done or can never be done (the slot is not ours any more).
Future<bool> _putNote(http.Client c, String url, PendingLeave p) async {
  try {
    final r = await sendWithTimeout(
        c, 'PUT', Uri.parse('${_base(url)}/v1/${p.id}/${p.device}'),
        headers: {
          ..._agent,
          'Content-Type': 'text/plain',
          'X-Write-Token': p.token,
        },
        body: p.note,
        timeout: _timeout);
    // Group AI (round 6): nor is it a note put in place: the housemates
    // would never hear that this phone made a new code.
    if (isCaptivePortalAnswer(r)) return false;
    // 403: taken by someone else; 409: not among the 8; 400/413: never.
    return r.statusCode == 204 ||
        r.statusCode == 200 ||
        r.statusCode == 400 ||
        r.statusCode == 403 ||
        r.statusCode == 409 ||
        r.statusCode == 413;
  } catch (_) {
    return false;
  }
}

Future<bool> _clearSlot(http.Client c, String url, PendingLeave p) =>
    p.note == null ? _delete(c, url, p) : _putNote(c, url, p);

/// Review-R8: one sync run spends at most this long on old slots (up to 20
/// of them, each up to [_timeout]); the rest waits for the next run, so
/// the house's own sync is never held up for minutes on a bad network.
@visibleForTesting
Duration leavesBudget = const Duration(seconds: 20);

Future<void> _retryLeaves(http.Client c, String url) async {
  final pending = await Household.pendingLeaves();
  if (pending.isEmpty) return;
  final watch = Stopwatch()..start();
  final cleared = <PendingLeave>{};
  for (final p in pending) {
    if (watch.elapsed >= leavesBudget) break;
    if (await _clearSlot(c, url, p)) cleared.add(p);
  }
  if (cleared.isEmpty) return;
  // Review-R7: read the list again before writing it, so a leave added
  // meanwhile (by the screen or the morning task) stays; only what was
  // cleared here goes.
  final now = await Household.pendingLeaves();
  await Household.setPendingLeaves(
      [for (final p in now) if (!cleared.contains(p)) p]);
}

/// Review 6, §13.6 (R4-A): the house's settings of a housemate, read
/// right after joining with a code on the welcome screen, before this
/// phone has settings of its own (the normal sync needs them, to send
/// this phone's block). Only a read: nothing is sent or stored. Of the
/// phones still in use, the one whose block is newest. Null: not linked,
/// no answer, or no housemate shares settings (an older app version).
/// 16.19.1: [offline] tells "no answer" (no network, a time-out, a
/// status other than 200) apart, so the app can say so.
typedef HousemateSettingsPeek = ({Map<String, dynamic>? data, bool offline});

Future<HousemateSettingsPeek> peekHousemateSettings(
    {http.Client? client, String? url}) async {
  const none = (data: null, offline: false);
  const noAnswer = (data: null, offline: true);
  final u = url ?? syncUrl;
  if (u.isEmpty) return none;
  final c = netLogged(
      client ?? osHttpClient(), NetService.household, NetSent.household);
  try {
    final h = await Household.load();
    if (h == null) return none;
    final res = await sendWithTimeout(
        c, 'GET', Uri.parse('${_base(u)}/v1/${h.id}?except=${h.deviceId}'),
        headers: _agent, timeout: _timeout);
    if (res.statusCode != 200) return noAnswer;
    final devices = ((jsonDecode(res.body) as Map)['devices'] as Map? ??
            const {})
        .cast<String, dynamic>();
    final nowUtc = utcNow();
    Map<String, dynamic>? best;
    num bestAt = -1;
    for (final d in devices.entries) {
      if (d.key == h.deviceId || d.value is! String) continue;
      final p = await open(h, d.key, d.value as String);
      if (p == null || p['moved'] == true) continue;
      if (!activeBlock(p['at'], nowUtc)) continue;
      final shared = sharedDataOf(p['settings']);
      final at = p['at'] is num ? p['at'] as num : 0;
      if (shared != null && at > bestAt) {
        best = shared;
        bestAt = at;
      }
    }
    return (data: best, offline: false);
  } catch (e) {
    await logError('sync.peek', e, typeOnly: true);
    return noAnswer;
  } finally {
    if (client == null) c.close();
  }
}

/// Starts a new household with this phone in it. 16.3.1: a phone that
/// is in one already keeps it (a second tap would make a second household
/// and the code just shared would stop working).
Future<Household> startHousehold() => _lock.run(() async {
      final cur = await Household.load();
      if (cur != null) return cur;
      await Household.installTag();
      _linkChanged();
      // Review 5, §2.4: made in the house in use, and bound to it.
      final h = (await Household.createNew()).withHouse((await Houses.load()).activeId);
      await h.save();
      return h;
    });

/// Joins the household of a pairing code; null when the code is not valid.
///
/// R11B (review 11, #2): a phone that was in a household already leaves
/// its old slot, as [leaveHousehold] does: the block (with the shared
/// settings, the place and the contract) is removed at the next sync,
/// instead of staying readable for whoever has the old code for 90 days.
Future<Household?> joinHousehold(String code, {String? url}) async {
  final joined = await Household.joinNew(code);
  return joined == null ? null : joinHouseholdWith(joined, url: url);
}

/// SAFE-PAIR (sync/invite.dart): joins [joined], the household an invite
/// handed over (its number and key, with a new slot for this phone), as
/// [joinHousehold] does with a code.
Future<Household> joinHouseholdWith(Household joined, {String? url}) =>
    _lock.run(() async {
      await Household.installTag();
      final old = await Household.load();
      if (old != null && (url ?? syncUrl).isNotEmpty) {
        final slot = (
          id: old.id,
          device: old.deviceId,
          token: await writeToken(old),
          note: null
        );
        // A note still waiting for the same slot gives way to the delete.
        await Household.setPendingLeaves([
          for (final p in await Household.pendingLeaves())
            if (p.device != slot.device || p.id != slot.id) p,
          slot,
        ]);
      }
      final h = joined.withHouse((await Houses.load()).activeId);
      await h.save();
      _linkChanged();
      // As in [leaveHousehold]: the settings and names of the old
      // household go, also when no sync reaches the new one for days.
      await SharedSettingsStore.clear();
      await _forgetMeasures();
      await PhoneNames.forgetOthers();
      // Update 2 (u2house, D79): the copies of an earlier household's
      // runs are never updated again (a run taken back there would stay
      // here); the housemates here publish theirs at the next sync.
      await _forgetMates();
      await _forgetHouseholdTraces();
      return h;
    });

/// Grafieken: the housemates' measurements go with the household (a
/// house they do not share any more). Never throws.
Future<void> _forgetMeasures() async {
  try {
    await MeasureLog.saveMates(const {});
  } catch (e) {
    await logError('sync.measure', e, typeOnly: true);
  }
}

/// [SunLog.forgetMates], never throwing (a log that cannot be written
/// keeps its copies; the link itself is made).
Future<void> _forgetMates() async {
  try {
    await SunLog.forgetMates();
  } catch (e) {
    await logError('sync.mates', e, typeOnly: true);
  }
}

/// Group AI (round 6): what only made sense in the household this phone
/// leaves (leave, join another, a new pairing code). Never throws.
///  * Today's "Al gedaan" of the housemates ([DaySkips.setFromHousemates]):
///    after leaving no sync takes them away, so Today and the widget kept
///    saying a housemate's machine was done until midnight; the widget
///    follows, unless the run is in the log.
///  * The card "ask for the new code" ([MovedNotice]): one closed in the
///    old household kept a later move in the new one silent.
///  * The newest block seen per slot and the last block written
///    ([syncMateAtKey], [_lastPutKey]): the old household's numbers.
Future<void> _forgetHouseholdTraces() async {
  try {
    final now = placeNow();
    final today = DateTime(now.year, now.month, now.day);
    final skips = await DaySkips.setFromHousemates(today, const {});
    // And what they started in the cheap hours ([ShiftLog.mates]).
    final cheap = await ShiftLog.setMates(const {}, today);
    final gone = {...skips.gone, ...cheap.gone};
    if (gone.isNotEmpty) {
      final log = await SunLog.load();
      final left = await DaySkips.load(today);
      for (final id in gone) {
        if (!log.isLogged(today, id) && !left.containsKey(id)) {
          await markWidgetRunDone(today, id, done: false);
        }
      }
    }
  } catch (e) {
    await logError('sync.done', e, typeOnly: true);
  }
  await MovedNotice.clear();
  try {
    final prefs = SharedPreferencesAsync();
    await prefs.remove(syncMateAtKey);
    await prefs.remove(_lastPutKey);
  } catch (e) {
    await logError('sync.forget', e, typeOnly: true);
  }
}

/// Leaves the household: this phone's block goes from the server, and the
/// key from the phone. The runs that came in stay in the log. Waits for a
/// sync that is running. Without network the phone still leaves at once,
/// and the block is removed at a later sync. Returns whether the server
/// confirmed it now.
Future<bool> leaveHousehold({http.Client? client, String? url}) =>
    _lock.run(() async {
      final h = await Household.load();
      if (h == null) return true;
      // Keep the tag: a later household must not see our runs twice.
      await Household.installTag();
      final slot = (
        id: h.id,
        device: h.deviceId,
        token: await writeToken(h),
        note: null
      );
      final u = url ?? syncUrl;
      // First the note, then forget the key: a cut-off never loses the slot.
      if (u.isNotEmpty) {
        await Household.setPendingLeaves(
            [...await Household.pendingLeaves(), slot]);
      }
      await Household.forget();
      _linkChanged();
      await SharedSettingsStore.clear();
      await _forgetMeasures();
      await PhoneNames.forgetOthers();
      await _forgetHouseholdTraces();
      if (u.isEmpty) return true;
      final c = netLogged(
          client ?? osHttpClient(), NetService.household, NetSent.household);
      try {
        final ok = await _delete(c, u, slot);
        if (ok) {
          await Household.setPendingLeaves([
            for (final p in await Household.pendingLeaves())
              if (p.device != slot.device || p.id != slot.id) p
          ]);
        }
        return ok;
      } finally {
        if (client == null) c.close();
      }
    });

/// Makes a new pairing code: a new household with a new key, so the old
/// code stops working, on old phones and wherever it was shared. This
/// phone moves over at once, with a new slot; its own runs stay. The
/// housemates' runs that came in through the old household go (update 2,
/// D79: they could never be updated again); those who enter the new code
/// publish theirs there.
///
/// The other phones cannot be moved along: anything this phone tells them
/// through the old household, whoever has the old code can read too. So in
/// its old slot this phone leaves only a note that it moved (encrypted,
/// without runs and without the new code). The others then show "ask for
/// the new code", and someone enters it once on each phone ([joinHousehold]
/// leaves the old household). A phone that is offline sees the note when
/// it comes back; after 90 days the server removes it with the old slot.
/// Without network the note waits, like a leave, for a later sync.
/// Null when this phone is in no household.
Future<Household?> newPairingCode({http.Client? client, String? url}) =>
    _lock.run(() async {
      final h = await Household.load();
      if (h == null) return null;
      await Household.installTag();
      final u = url ?? syncUrl;
      final slot = (
        id: h.id,
        device: h.deviceId,
        token: await writeToken(h),
        note: await seal(h, h.deviceId, Household.moveNote(utcNow())),
      );
      // First the note, then the new household: a cut-off never loses it.
      if (u.isNotEmpty) {
        await Household.setPendingLeaves(
            [...await Household.pendingLeaves(), slot]);
      }
      final fresh = (await Household.createNew()).withHouse(h.houseId ?? (await Houses.load()).activeId);
      await fresh.save();
      _linkChanged();
      await SharedSettingsStore.clear();
      await _forgetMeasures();
      await PhoneNames.forgetOthers();
      // Update 2 (u2house, D79): this phone never reads the old household
      // again, so its copies there would stay frozen (a run a housemate
      // takes back after joining the new code kept showing here). Those
      // who come along publish their runs in the new household.
      await _forgetMates();
      await _forgetHouseholdTraces();
      if (u.isEmpty) return fresh;
      final c = netLogged(
          client ?? osHttpClient(), NetService.household, NetSent.household);
      try {
        if (await _putNote(c, u, slot)) {
          await Household.setPendingLeaves([
            for (final p in await Household.pendingLeaves())
              if (p.device != slot.device || p.id != slot.id) p
          ]);
        }
      } finally {
        if (client == null) c.close();
      }
      return fresh;
    });
