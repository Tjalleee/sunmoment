// Review 6, §21.6 (R4-B): one place that notes a run as started
// ("Aangezet"), for the card on Today, the shortcut on the app icon, the
// button in a message and the button on the widget.
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../background/notifications.dart';
import '../background/scheduler/message_policy.dart' show cheapNowOn;
import '../background/widget_sync.dart' show markWidgetRunDone;
import '../config.dart' show runOngoingEnabled;
import '../core/place_clock.dart' show isoDay, round5;
import '../feedback/error_log.dart';
import '../sync/sync.dart';
import 'settings.dart';
import 'shift_log.dart';
import 'sun_log.dart';

/// Where "Aangezet" was tapped.
enum RunSource {
  /// The card on Today.
  card,

  /// "… aangezet" under the app icon (the app opens).
  shortcut,

  /// The button in a message (a background isolate).
  message,

  /// The button on the widget (the same background isolate).
  widget;

  /// Tapped outside the app: nothing may be left running when the isolate
  /// ends, so every step is waited for.
  bool get background => this == message || this == widget;

  /// How the log remembers the tap ([SunLog.tapOf]): in the app, or
  /// outside it (the widget's button counts as a message, as before).
  TapVia get via => background ? TapVia.melding : TapVia.app;
}

/// What [logRun] did.
class LogResult {
  /// How many own runs were ever logged ([SunLog.logDone]); 0 for a run
  /// in the cheap hours (no count there).
  final int total;

  /// The log of runs in the cheap hours as it is now; null for a run on
  /// the sun.
  final ShiftLog? shiftLog;

  /// a25fix7 (logs-2): whether this log call reached a milestone not
  /// cheered before ([SunLog.cheered]); null: judged on [total] alone.
  final bool? cheer;

  const LogResult({this.total = 0, this.shiftLog, this.cheer});

  /// A soft milestone is reached ("your 25th time"): cheer once. A run
  /// taken back and logged again does not cheer the same count twice.
  bool get milestone =>
      (cheer ?? true) && SunLog.milestones.contains(total);

}

/// Notes [applianceId] as started on [day] (local date, the roof's
/// clock), the same from every [source]:
///
/// * into the [SunLog] with the start the card shows ([shownStartUtc])
///   and what it saves, or with [shift] into the [ShiftLog] (a household
///   on the price plan; "Nu goedkoop" is then cancelled);
/// * off the widget's run list at once ([markWidgetRunDone]);
/// * in the app: housemates see the run at once ([syncHousehold]; no
///   network, no harm), one in the cheap hours too ([ShiftLog.shareable]).
///
/// In the app the widget and the sync do not hold up the screen. In a
/// background isolate ([RunSource.background]) the widget is waited for
/// (a failure goes to the error log), and the caller syncs last, once
/// the widget is settled (background/notification_actions.dart).
///
/// The caller checks first whether the run may be logged (today,
/// unlocked, not logged yet, not left alone today).
Future<LogResult> logRun(
  DateTime day,
  String applianceId,
  RunSource source, {
  DateTime? shownStartUtc,
  double Function(String id)? kwhOf,
  double? savedKwh,
  double? batteryKwh,
  ShiftEntry? shift,
}) async {
  final LogResult result;
  if (shift != null) {
    final log = await ShiftLog.load();
    await log.add(shift);
    // Started: no "Nu goedkoop" for it any more (the next plan has the
    // rest).
    if (source.background) {
      try {
        await Notifications.cancelCheapNow();
      } catch (_) {
        // No notification plugin (or none planned): nothing to cancel.
      }
    } else {
      unawaited(Notifications.cancelCheapNow().catchError((Object _) {}));
    }
    result = LogResult(shiftLog: log);
  } else {
    final log = await SunLog.load();
    final total = await log.logDone(day, applianceId,
        shownStartUtc: shownStartUtc,
        kwhOf: kwhOf,
        savedKwh: savedKwh,
        batteryKwh: batteryKwh,
        via: source.via);
    result = LogResult(total: total, cheer: log.justCheered);
  }
  await _markWidget(day, applianceId, source, done: true);
  if (!source.background) {
    unawaited(syncHousehold(force: true).catchError((Object _) => null));
  }
  // BACKLOG-DEVICES (M7, off in 1.0): "Wasmachine klaar rond 15:00" until
  // it is ready.
  final start = shownStartUtc ?? shift?.startUtc;
  if (runOngoingEnabled && start != null) {
    final f = _showOngoing(applianceId, start);
    source.background ? await f : unawaited(f);
  }
  return result;
}

/// M7: tests put their own here.
@visibleForTesting
Future<void> Function(String applianceId, DateTime readyUtc,
    {DateTime? startUtc}) showRunOngoing = Notifications.showRunOngoing;
@visibleForTesting
Future<void> Function(String applianceId) cancelRunOngoing =
    Notifications.cancelRunOngoing;

/// M7: the run's ready time is its start plus the appliance's program
/// (the user's own, from the settings), to five minutes as Today says it.
/// An appliance the settings do not know (a tip): nothing. N6
/// (kStartCountdown): the start goes with it, so a timer set for later
/// first counts down to the start (Notifications.showRunOngoing).
Future<void> _showOngoing(String applianceId, DateTime startUtc) async {
  try {
    final s = await Settings.load();
    final a = s?.toAppliances().where((a) => a.id == applianceId).firstOrNull;
    if (a == null) return;
    // Fixer 26: no line in the status bar after "Liever geen meldingen" or
    // with every message switch off: the user asked for no notifications.
    if (!s!.morningNotification &&
        !s.eveningNotification &&
        !cheapNowOn(s)) {
      return;
    }
    await showRunOngoing(
        applianceId, round5(startUtc.add(a.programDuration)),
        startUtc: round5(startUtc));
  } catch (_) {
    // A courtesy line; the run is logged all the same.
  }
}

/// Takes back a run noted with [logRun] ("Ongedaan maken"): out of the
/// [SunLog] and its totals (or with [shift] out of the [ShiftLog]), back
/// on the widget, and the housemates hear it.
Future<LogResult> unlogRun(
  DateTime day,
  String applianceId,
  RunSource source, {
  double Function(String id)? kwhOf,
  bool shift = false,
}) async {
  final LogResult result;
  if (shift) {
    final log = await ShiftLog.load();
    await log.remove(isoDay(day), applianceId);
    result = LogResult(shiftLog: log);
  } else {
    final log = await SunLog.load();
    result = LogResult(
        total: await log.unlogDone(day, applianceId, kwhOf: kwhOf),
        cheer: false);
  }
  // A housemate started it too: it stays done on the widget.
  if (result.shiftLog?.isStarted(isoDay(day), applianceId) != true) {
    await _markWidget(day, applianceId, source, done: false);
  }
  if (runOngoingEnabled) {
    try {
      await cancelRunOngoing(applianceId);
    } catch (_) {}
  }
  if (!source.background) {
    unawaited(syncHousehold(force: true).catchError((Object _) => null));
  }
  return result;
}

Future<void> _markWidget(DateTime day, String id, RunSource source,
    {required bool done}) async {
  if (!source.background) {
    // Off the widget at once; the screen does not wait for it.
    unawaited(
        markWidgetRunDone(day, id, done: done).catchError((Object _) {}));
    return;
  }
  try {
    await markWidgetRunDone(day, id, done: done);
  } catch (e) {
    await logError('notif.widget', e);
  }
}
