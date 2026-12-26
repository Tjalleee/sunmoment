/// Background registration: the WorkManager chain tasks (Android), the
/// BGAppRefresh task (iOS) and the time-zone/clock-change listener. Split
/// from scheduler.dart (review 4, nr. 53); import that file, it re-exports
/// this one. [callbackDispatcher] itself stays in scheduler.dart: the
/// engine finds a background entry point by its library and name.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'dart:io' show Platform;
import 'dart:math';

import 'package:workmanager/workmanager.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/single_flight.dart';
import '../../core/place_clock.dart';
import '../../data/day_prices.dart' show kTomorrowPricesFromHour;
import '../../data/access.dart';
import '../../data/settings.dart';
import '../../feedback/error_log.dart';
import '../notifications.dart' show Notifications;
import 'common.dart';
import 'message_policy.dart' show offGridWarns, priceMorningPossible;
import 'pipeline.dart';

const _fetchTask = 'app.sunmoment.fetch';

/// Update 1 (u1msg, C10): how long before the evening message the evening
/// run comes at the latest (with its jitter), in minutes: time to fetch and
/// to plan, also when the phone wakes a little late.
const kEveningRunLead = 15;

/// The largest jitter a run gets (minutes; [scheduleNextFetch] rolls 0–29).
const kMaxJitter = 29;
const _eveningTask = 'app.sunmoment.fetch_evening';

/// iOS: the background refresh. The same name is in Info.plist
/// (BGTaskSchedulerPermittedIdentifiers) and AppDelegate.swift.
const iosRefreshTask = 'app.sunmoment.refresh';

/// Android: the task that ClockChangeReceiver.kt enqueues when the phone's
/// time zone or clock changes (a flight, a manual change). It runs the
/// same pipeline as the chain tasks ([callbackDispatcher]) and plans the
/// next chain runs again; a burst of changes is one task (unique work,
/// kept while it waits).
const clockChangeTask = 'app.sunmoment.clock_changed';

/// iOS: AppDelegate.swift calls "changed" here when the phone's time zone
/// (NSSystemTimeZoneDidChange) or clock (significant time change) changes
/// while the app runs, also when it comes back from the background.
const clockChannel = MethodChannel('app.sunmoment/clock');

/// Listens on [clockChannel] (the app's own isolate). Without it, the
/// messages stay planned for the old zone until the next background run:
/// after a flight up to about 12 hours wrong or gone (review 4, nr. 14).
void listenForClockChanges() {
  clockChannel.setMethodCallHandler((call) async {
    if (call.method == 'changed') await clockChanged();
    return null;
  });
}

/// What a change of time zone or clock runs: the morning pipeline, one at
/// a time ([SingleFlight]: a burst of changes is at most one more run).
@visibleForTesting
Future<void> Function() clockChangeRun = () => runMorningPipeline();

/// Re-plans after a change of time zone or clock. Never throws.
Future<void> clockChanged() async {
  try {
    await clockChangeRun();
  } catch (e) {
    await logError('fg.clock', e);
  }
}

/// Schedules the next morning and evening runs, replacing pending ones,
/// with jitter to spread load on the free API ([nextRunTimes]).
///
/// No network constraint: offline, the pipeline uses the cached forecast,
/// and a run that waits for a network can come after the message time.
/// No battery constraint (requiresBatteryNotLow) either, for the same
/// reason: a run held back on a low battery would miss the morning
/// message, and one run is a single short fetch.
///
/// [running] is the task that calls this from the background, if any. It
/// is registered last: WorkManager may stop a running worker that is
/// replaced, and then the other task must already be in place.
Future<void> scheduleNextFetch({String? running}) async {
  final s = await Settings.load();
  // On the roof's clock: the forecast must be in before its morning.
  // update7 (tz): no stored settings keep the zone in use; from the app
  // (replanFromApp) a null here put Today on the phone's clock.
  keepPlaceZone(s?.tzName);
  final random = Random();
  // Update 1 (u1msg, C10): an evening message (or the off-grid warning)
  // is built by the evening run just before its time.
  final evening = s != null && (s.eveningNotification || offGridWarns(s));
  final runs = nextRunTimes(placeNow(), s?.notifyHour ?? 7,
      s?.notifyMinute ?? 30,
      morningJitter: random.nextInt(kMaxJitter + 1),
      eveningJitter: random.nextInt(kMaxJitter + 1),
      eveningHour: evening ? s.eveningHour : null,
      eveningMinute: evening ? s.eveningMinute : 0,
      latePrices: s != null && _latePrices(s));
  // iOS: no task at a set time (internal notes, 2c). One background refresh
  // task (BGAppRefreshTask, [iosRefreshTask]), registered as periodic, no
  // earlier than the next run. The 6 hours are only a lower bound: iOS
  // picks the moment and runs it far less often (its own budget, Low
  // Power Mode, Background App Refresh). The messages are set ahead
  // instead (ahead.dart), so a run is a refresh, not a must.
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    final next = runs.morning.isBefore(runs.evening) ? runs.morning : runs.evening;
    await Workmanager().registerPeriodicTask(
      iosRefreshTask,
      iosRefreshTask,
      frequency: const Duration(hours: 6),
      initialDelay: delayUntil(placeToUtc(next)),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
    );
    await _noteRegistered(s);
    return;
  }
  final (:locked, :dormant) = await _lockState(s);
  // P034-0 (honderd perspectieven): after the trial without a purchase
  // the morning run has nothing to do (no message, no widget day): not
  // registered again, one wake-up and one forecast fetch a day less. The
  // evening run stays for a while ([kLockedEveningDays]): it keeps the
  // expected yield and the lock. After that the phone is no longer woken
  // at all; the app registers the runs again at each start
  // ([replanFromApp]) and after a purchase ([reRegisterIfChanged]:
  // [_registeredFor] holds the lock).
  for (final task in [_fetchTask, if (dormant) _eveningTask]) {
    if (!locked || task == running) continue;
    try {
      await Workmanager().cancelByUniqueName(task);
    } catch (e) {
      await logError('bg.schedule', e, typeOnly: true);
    }
  }
  for (final (task, at) in taskOrder(running, runs,
      locked: locked, dormant: dormant)) {
    // Update 1 (u1msg): REPLACE stops a task that is running right now in
    // another background engine (two overdue tasks started together, the
    // clock-change task, an app start during a run): mid-pipeline, its
    // lock left behind. A running one plans its own next run at its end.
    if (task != running && await _isRunning(task)) continue;
    await Workmanager().registerOneOffTask(
      task,
      task,
      initialDelay: delayUntil(placeToUtc(at)),
      existingWorkPolicy: ExistingWorkPolicy.replace,
    );
  }
  await _noteRegistered(s, locked: locked, dormant: dormant);
}

/// 11.19.1: a one-off catch-up run on Android, only while there is no
/// usable forecast for this place (a new user offline, a forecast too
/// old, or one for a place left while offline): it waits for a network, so the
/// first advice comes as soon as there is one. The fixed runs keep no
/// network constraint (see [scheduleNextFetch]). [callbackDispatcher]
/// runs the pipeline for it as for any task. KEEP: one at a time.
const catchUpTask = 'app.sunmoment.catch_up';

/// Registers [catchUpTask]; replaceable in tests. Under `flutter test`
/// nothing by default: there the plugin would start a real process.
@visibleForTesting
Future<void> Function() registerCatchUp = () async {
  if (_inFlutterTest) return;
  await Workmanager().registerOneOffTask(
    catchUpTask,
    catchUpTask,
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingWorkPolicy.keep,
  );
};

/// A run marked done, left alone or taken back outside the app (the
/// widget, a button in a message) while a message about today still has to
/// come: one more run on Android, so that message no longer asks for it.
/// After the minute of "Ongedaan maken" on the widget; a next tap starts
/// the wait again (REPLACE).
const afterTapTask = 'app.sunmoment.after_tap';
const afterTapDelay = Duration(seconds: 90);

/// Registers [afterTapTask]; replaceable in tests, as [registerCatchUp].
@visibleForTesting
Future<void> Function() registerAfterTap = () async {
  if (_inFlutterTest) return;
  await Workmanager().registerOneOffTask(
    afterTapTask,
    afterTapTask,
    initialDelay: afterTapDelay,
    existingWorkPolicy: ExistingWorkPolicy.replace,
  );
};

/// Whether a message still to come today may name what is tapped now
/// ([Notifications.awaitsToday]); [price]: the plan is on the price. Asked
/// before the tap is handled: that may take such a message away. Android
/// only: iOS has no run after a tap. Never throws.
Future<bool> awaitsReplan({required bool price}) async =>
    defaultTargetPlatform == TargetPlatform.android &&
    await Notifications.awaitsToday(placeNow(), price: price);

/// [registerAfterTap] on Android only. Never throws.
Future<void> replanAfterTap() async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await registerAfterTap();
  } catch (e) {
    await logError('bg.schedule', e, typeOnly: true);
  }
}

final bool _inFlutterTest = () {
  try {
    return Platform.environment.containsKey('FLUTTER_TEST');
  } catch (_) {
    return false;
  }
}();

/// [registerCatchUp] on Android only. Never throws.
Future<void> catchUpWhenOnline() async {
  if (defaultTargetPlatform != TargetPlatform.android) return;
  try {
    await registerCatchUp();
  } catch (e) {
    await logError('bg.schedule', e, typeOnly: true);
  }
}

/// The delay until [atUtc], never negative: a run time that lies (just)
/// in the past, after a slow start or a clock that jumped, runs at once
/// instead of handing WorkManager a negative delay.
@visibleForTesting
Duration delayUntil(DateTime atUtc, {DateTime? nowUtc}) {
  final d = atUtc.difference(nowUtc ?? utcNow());
  return d.isNegative ? Duration.zero : d;
}

/// How many days after the end of the trial without a purchase the
/// evening run still wakes the phone (the lock on the widget and the
/// messages is in place after the first one; the expected yield of a
/// week stays on record). After that no background run until the app is
/// opened again.
const kLockedEveningDays = 7;

/// P034-0: whether the trial is over without a purchase, and whether that
/// is longer ago than [kLockedEveningDays] (no stored settings, or no
/// answer: not locked, so nothing is left out).
Future<({bool locked, bool dormant})> _lockState(Settings? s) async {
  const open = (locked: false, dormant: false);
  if (s == null) return open;
  try {
    final access = await Access.load(settings: s);
    final now = utcNow();
    if (access.unlocked(now)) return open;
    return (locked: true, dormant: lockedDormant(access.lockAtUtc, now));
  } catch (_) {
    return open;
  }
}

/// Whether a lock that began at [lockAtUtc] is older than
/// [kLockedEveningDays] at [nowUtc]. No lock time: no.
@visibleForTesting
bool lockedDormant(DateTime? lockAtUtc, DateTime nowUtc) =>
    lockAtUtc != null &&
    !nowUtc.isBefore(lockAtUtc.add(const Duration(days: kLockedEveningDays)));

/// Update 2 (u2msg, D28): an evening message about a cheap night on
/// hourly prices: tomorrow's prices often come out late in the afternoon
/// or the evening (prijzen.yml: about 12:30–19:30), so the evening run
/// comes as late as the lead allows ([nextRunTimes] latePrices).
bool _latePrices(Settings s) =>
    s.eveningNotification && priceMorningPossible(s) && hourlyOffered(s);

/// Update 2 (u2msg, D78): what the registered runs depend on, so a change
/// in Settings registers them again ([reRegisterIfChanged]).
const _registeredForKey = 'registered_for_v1';

String _registeredFor(Settings? s,
    {bool locked = false, bool dormant = false}) {
  if (s == null) return '-';
  final evening = s.eveningNotification || offGridWarns(s);
  return [
    s.tzName,
    s.notifyHour,
    s.notifyMinute,
    if (evening) '${s.eveningHour}:${s.eveningMinute}' else '-',
    _latePrices(s),
    // P034-0: locked registers the evening run only; unlocked again, the
    // morning run comes back.
    if (locked) 'locked',
    if (dormant) 'dormant',
  ].join('|');
}

Future<void> _noteRegistered(Settings? s,
    {bool locked = false, bool dormant = false}) async {
  try {
    await SharedPreferencesAsync().setString(_registeredForKey,
        _registeredFor(s, locked: locked, dormant: dormant));
  } catch (_) {
    // Not kept: the next change simply registers again.
  }
}

/// Update 2 (u2msg, D78): registers the background runs again when what
/// they depend on changed since the last registration (a new message
/// time, the evening message on, another zone). The app's own pipeline
/// after a change in Settings did not: its run marks the pipeline as ran,
/// so the next return to the app skipped the registration too, and the
/// evening run stayed at the old time (C10's first evening). Before any
/// registration on record: nothing (the start does that). Never throws.
Future<void> reRegisterIfChanged(Settings s) async {
  try {
    final stored =
        await SharedPreferencesAsync().getString(_registeredForKey);
    if (stored == null ||
        stored == await _lockState(s).then((l) =>
            _registeredFor(s, locked: l.locked, dormant: l.dormant))) {
      return;
    }
    await scheduleNextFetch();
  } catch (e) {
    await logError('fg.schedule', e);
  }
}

/// Whether the chain task [task] runs right now (Android). Unknown: no.
Future<bool> _isRunning(String task) async {
  try {
    return (await Workmanager().getWorkInfo(task))?.state == WorkState.running;
  } catch (_) {
    return false;
  }
}

/// The two tasks with their next run, the [running] one last. [locked]
/// (P034-0): after the trial without a purchase, the evening one only;
/// [dormant] ([kLockedEveningDays] later): none.
@visibleForTesting
List<(String, DateTime)> taskOrder(
    String? running, ({DateTime morning, DateTime evening}) runs,
    {bool locked = false, bool dormant = false}) {
  final all = [
    if (!locked) (_fetchTask, runs.morning),
    if (!(locked && dormant)) (_eveningTask, runs.evening),
  ];
  return [
    for (final t in all)
      if (t.$1 != running) t,
    for (final t in all)
      if (t.$1 == running) t,
  ];
}

/// The next morning and evening background runs (wall times on the roof's
/// clock) seen from [now].
///
/// Morning: 05:15, or 60 min before an early notification; never before
/// 02:00. Evening: 17:45, or 30 min after a late notification time (so it
/// plans the NEXT morning's message, see [deliveryDayFor]); at the latest
/// 23:30. Update 1 (u1msg, C10): with an evening message at
/// [eveningHour]:[eveningMinute], the evening run with its jitter comes
/// at least [kEveningRunLead] before it, so it builds that message with
/// a fresh forecast and tomorrow's prices; never before
/// [kTomorrowPricesFromHour] (15:00), when those are asked for. Each plus
/// its jitter (minutes). A slot already past today
/// (checked without jitter, so a fresh jitter roll can never schedule a
/// second run the same day) moves to tomorrow. Day arithmetic by fields: a
/// local day is not always 24 h (DST).
@visibleForTesting
({DateTime morning, DateTime evening}) nextRunTimes(
    DateTime now, int notifyHour, int notifyMinute,
    {int morningJitter = 0,
    int eveningJitter = 0,
    int? eveningHour,
    int eveningMinute = 0,
    bool latePrices = false}) {
  final notifyMin = notifyHour * 60 + notifyMinute;
  final morningMin = min(5 * 60 + 15, max(2 * 60, notifyMin - 60));
  var eveningMin = min(23 * 60 + 30, max(17 * 60 + 45, notifyMin + 30));
  if (eveningHour != null) {
    // The slot itself does not depend on the jitter roll (see below).
    final latest = eveningHour * 60 + eveningMinute - kEveningRunLead;
    const earliest = kTomorrowPricesFromHour * 60;
    if (eveningMin + kMaxJitter > latest) {
      eveningMin = max(earliest, min(eveningMin, latest - kMaxJitter));
      eveningJitter = max(0, min(eveningJitter, latest - eveningMin));
    } else if (latePrices) {
      // Update 2 (u2msg, D28): as late as the lead allows, so tomorrow's
      // hourly prices are in (they often come after 17:45).
      eveningMin = min(23 * 60 + 30, latest - kMaxJitter);
    }
  }
  DateTime next(int baseMin, int jitter) {
    final todaySlot = DateTime(now.year, now.month, now.day, 0, baseMin);
    return now.isBefore(todaySlot)
        ? DateTime(now.year, now.month, now.day, 0, baseMin + jitter)
        : DateTime(now.year, now.month, now.day + 1, 0, baseMin + jitter);
  }

  return (
    morning: next(morningMin, morningJitter),
    evening: next(eveningMin, eveningJitter),
  );
}
