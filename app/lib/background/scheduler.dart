import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../core/place_clock.dart';
import '../feedback/diagnostics.dart';
import '../data/auto_backup.dart' show AutoBackup;
import '../data/settings.dart';
import '../feedback/error_log.dart';
import 'notifications.dart';
import 'nudge_log.dart' show AheadLog, NudgeLog, messagesWereBlocked;
import 'scheduler/pipeline.dart';
import 'scheduler/common.dart' show hourlyOffered;
import 'scheduler/message_policy.dart' show dayMessageRecords;
import 'scheduler/registration.dart';

// The scheduler in four files (review 4, nr. 53): registration (tasks,
// channels), the morning pipeline, the message policy and the widget's
// texts. This file keeps their public API in one import; the helpers they
// share (scheduler/common.dart) stay internal.
export 'scheduler/message_policy.dart';
export 'scheduler/pipeline.dart';
export 'scheduler/registration.dart';
export 'scheduler/flag_messages.dart';
export 'scheduler/widget_texts.dart' hide syncWidget;
export 'scheduler/common.dart' show deliveryDayFor;

// Moved to core; still importable from here.
export '../core/day_inputs.dart' show buildWeekOutlook;

/// Background work: two chains of one-off tasks (productplan §9), one early
/// in the morning and one in the evening. Each run fetches the forecast (or
/// uses the cached one), stores it, schedules the notifications and plans
/// the next runs. Periodic tasks drift; one-off chains do not. The evening
/// run already plans the next morning's message, so a morning run that
/// comes late (a phone in deep sleep) no longer means no message; the
/// morning run then refreshes it. On iOS there are no chains: one
/// periodic background refresh that iOS times ([scheduleNextFetch]).
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    lastRunTomorrowMissing = false;
    try {
      await runMorningPipeline(background: true);
    } catch (e) {
      // Swallow: next app open or chain run self-heals. Never crash the task.
      await logError('bg.pipeline', e);
    }
    // Review 8.9.1: tomorrow's hourly prices not in yet: one more run
    // later this evening (Android; iOS picks its own moments).
    try {
      final s = await Settings.load();
      final wait = priceRetryDelay(
          tomorrowMissing: lastRunTomorrowMissing,
          hourly: s != null && hourlyOffered(s),
          placeNow: placeNow(),
          isRetry: task == kPriceRetryTask);
      if (wait != null && defaultTargetPlatform == TargetPlatform.android) {
        await Workmanager().registerOneOffTask(
          kPriceRetryTask,
          kPriceRetryTask,
          initialDelay: wait,
          existingWorkPolicy: ExistingWorkPolicy.keep,
          constraints: Constraints(networkType: NetworkType.connected),
        );
      }
    } catch (e) {
      await logError('bg.retry', e, typeOnly: true);
    }
    // A-10 (cluster delta, 29 Nov 2026; kBackgroundBackup, off): the
    // automatic backup also from here, on Android. Never throws.
    // With its own limit: the next runs are planned after it, and an OS
    // that stops a slow worker would break the chain until the app opens.
    try {
      await AutoBackup.runInBackground()
          .timeout(AutoBackup.backgroundTaskLimit);
    } catch (e) {
      await logError('backup.bg', e, typeOnly: true);
    }
    try {
      await recordBackgroundRun(utcNow());
    } catch (e) {
      await logError('keep.bgrun', e, typeOnly: true);
    }
    try {
      // This task last: replacing a running worker may stop it.
      await scheduleNextFetch(running: task);
    } catch (e) {
      await logError('bg.schedule', e);
    }
    return true;
  });
}

Future<void> initBackground() async {
  await Workmanager().initialize(callbackDispatcher);
  listenForClockChanges();
}

/// Self-healing from the app (productplan §9): at a start and each time
/// the app comes back to the front (review 6, §1.4: Android and iOS keep
/// the app in memory for days, and on iOS "whenever the app runs" is the
/// main moment to plan). Plans the background fetch and the messages
/// again, but not when the pipeline ran through less than an hour ago for
/// the same settings, app version and day ([pipelineRanRecently]), nor
/// when a run that did not get through started less than
/// [kPipelineRetryAfter] ago ([pipelineTriedRecently]).
/// iOS: delivered messages whose time is over go away first (§1.5), also
/// when nothing is planned again. Never throws.
///
/// Also within the hour when the messages were quiet by themselves, or the
/// next one says it is the last before that ([_noteOpened]): opening the
/// app is what that message asked for.
Future<void> replanFromApp(Settings? s) async {
  if (s == null) return;
  // The app is open: noted before anything is planned. It was noted only
  // once Today had its data, so a run that got there first still saw
  // untapped messages and left the messages quiet, now with the app open.
  final wasNear = await _noteOpened();
  final allowedAgain = await _allowedAgain();
  try {
    await Notifications.clearExpired();
    // M9 (verbeteringen ronde 3): a message on record that the phone no
    // longer holds (the app was stopped by force): plan again, also
    // within the hour. The ten minutes below still hold, so a run that
    // cannot plan it (offline) is not repeated on every resume.
    if (!wasNear &&
        !allowedAgain &&
        await pipelineRanRecently(s) &&
        !await Notifications.plannedButGone(dayRecords: dayMessageRecords)) {
      return;
    }
    // Offline, a failing API or tomorrow's prices not in yet: the run
    // does not count as through, but is not tried again on every resume.
    if (!allowedAgain && await pipelineTriedRecently(s)) return;
    await markPipelineTried(s);
    // Update 1 (u1msg): planning the messages does not hang on the
    // background tasks: a failing registration is logged on its own.
    try {
      await scheduleNextFetch();
    } catch (e) {
      await logError('fg.schedule', e);
    }
    await runMorningPipeline();
  } catch (e) {
    await logError('fg.pipeline', e);
  }
}

/// Whether the phone lets SunMoment show messages again, while the last plan
/// was made with them blocked: back from the phone's settings. iOS held
/// none of that plan's messages, so waiting for the next hour could mean no
/// message at all.
Future<bool> _allowedAgain() async =>
    await messagesWereBlocked() &&
    await Notifications.areEnabled() != false &&
    await Notifications.isMorningChannelOn() != false;

/// Notes that the app is open ([NudgeLog.opened]). First whether the
/// messages were quiet by themselves, for Today's card about it. True
/// when they were, or when the next message was to be the last before
/// that. Never throws.
Future<bool> _noteOpened() async {
  try {
    final now = placeNow();
    final shown = await Notifications.areEnabled() == false ||
            await Notifications.isMorningChannelOn() == false
        ? false
        : null;
    await AheadLog.countCame(shown: shown);
    final near = shown != false &&
        (await NudgeLog.lastBeforeQuiet(now) || await NudgeLog.autoQuiet(now));
    await NudgeLog.opened(now);
    return near;
  } catch (e) {
    await logError('fg.opened', e, typeOnly: true);
    return false;
  }
}
