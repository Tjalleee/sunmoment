package app.sunmoment

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.SystemClock
import androidx.work.Data
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequest
import androidx.work.WorkInfo
import androidx.work.WorkManager
import dev.fluttercommunity.workmanager.BackgroundWorker
import java.util.TimeZone
import java.util.concurrent.TimeUnit

/**
 * The phone's time zone or clock changed (a flight, a manual change):
 * plan the messages again now, not at the next background run up to about
 * 12 hours later (review 4, nr. 14). Both broadcasts may still be declared
 * in the manifest since Android 8 (implicit-broadcast exceptions).
 *
 * It enqueues one run of the Dart pipeline through the workmanager
 * plugin's own worker, as Workmanager().registerOneOffTask would: the
 * task name lib/background/scheduler.dart calls clockChangeTask. Unique
 * work with a short delay: a burst of broadcasts (the network time and
 * the zone often change together) is one run (KEEP while it waits), a run
 * that is busy is never stopped, and a change during it gets one more run
 * after it (APPEND_OR_REPLACE). In Dart the pipeline runs one at a time
 * (SingleFlight). Before the app has started once there is no Dart
 * callback yet: then the worker ends without doing anything.
 *
 * After a restart (BOOT_COMPLETED) or an app update (MY_PACKAGE_REPLACED)
 * the alarms are gone: the widget, its next switch and the shortcuts are
 * set again first. The notification plugin's own boot receiver shows a
 * message whose time passed while the phone was off at once, and its
 * timeout counts from that moment, so a message with a window that is
 * already over could stay for hours. So the same Dart run is enqueued too,
 * a bit later (RESTORE_DELAY_SECONDS, after the plugin's receiver): the
 * pipeline clears expired messages (Notifications.clearExpired) and plans
 * again, with the forecast from the cache when it is fresh.
 */
class ClockChangeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action in RESTORE_ACTIONS) {
            // The whole widget, not only its next switch: Android 15 also
            // cancels every PendingIntent of a stopped app and sends
            // BOOT_COMPLETED once it is opened again; until it was drawn
            // again, a tap on the widget did nothing.
            try {
                SunMomentWidgetProvider.refreshAll(context)
            } catch (_: Exception) {
            }
            enqueueRun(context, RESTORE_DELAY_SECONDS)
            return
        }
        if (intent.action !in ACTIONS) return
        // Area 26 (battery): the network time sends TIME_SET for a
        // correction of a few seconds too, some phones several times a
        // day. Such a step changes nothing in the plan: no Dart run then.
        if (intent.action == Intent.ACTION_TIME_CHANGED && !clockJumped(context)) {
            return
        }
        // The widget, its next switch and the shortcuts at once, from the
        // texts already there: the clock may have gone past a switch, or
        // back before one, and the Dart run may have to wait.
        try {
            SunMomentWidgetProvider.refreshAll(context)
        } catch (_: Exception) {
        }
        enqueueRun(context, DELAY_SECONDS)
    }

    /** One unique run of the Dart pipeline (task [TASK]) after [delaySeconds]. */
    private fun enqueueRun(context: Context, delaySeconds: Long) {
        try {
            val input = Data.Builder()
                .putString(BackgroundWorker.DART_TASK_KEY, TASK)
                .putString(UNIQUE_NAME_KEY, TASK)
                .build()
            val request = OneTimeWorkRequest.Builder(BackgroundWorker::class.java)
                .setInitialDelay(delaySeconds, TimeUnit.SECONDS)
                .setInputData(input)
                .addTag(TASK)
                .build()
            val work = WorkManager.getInstance(context.applicationContext)
            // Update 1 (u1msg): KEEP also kept a RUNNING task, so a second
            // change during that run (TIME_SET, then TIMEZONE_CHANGED more
            // than 20 s later) was dropped, and the run may have read the
            // old offset. Now: one that still waits takes the burst (KEEP);
            // one that runs gets exactly one more run after it (APPEND).
            // The state is read off the main thread.
            val pending = goAsync()
            Thread {
                try {
                    val states = try {
                        work.getWorkInfosForUniqueWork(TASK).get().map { it.state }
                    } catch (_: Exception) {
                        emptyList()
                    }
                    val waits = states.any {
                        it == WorkInfo.State.ENQUEUED || it == WorkInfo.State.BLOCKED
                    }
                    val runs = states.any { it == WorkInfo.State.RUNNING }
                    if (!waits) {
                        work.enqueueUniqueWork(
                            TASK,
                            if (runs) ExistingWorkPolicy.APPEND_OR_REPLACE
                            else ExistingWorkPolicy.KEEP,
                            request,
                        )
                    }
                } catch (_: Exception) {
                    // As below.
                } finally {
                    pending.finish()
                }
            }.start()
        } catch (_: Exception) {
            // No WorkManager (should not happen): the next chain run or app
            // start plans the messages.
        }
    }

    /** Whether the wall clock moved by more than [MIN_JUMP_MS] (or the
     *  zone offset changed) since the last TIME_SET; the new state is
     *  kept for the next one. True when it cannot be read. */
    private fun clockJumped(context: Context): Boolean = try {
        val now = System.currentTimeMillis()
        val base = now - SystemClock.elapsedRealtime()
        val offset = TimeZone.getDefault().getOffset(now)
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val jumped = isClockJump(
            if (prefs.contains(BASE_KEY)) prefs.getLong(BASE_KEY, 0L) else null,
            prefs.getInt(OFFSET_KEY, offset),
            base,
            offset,
        )
        prefs.edit().putLong(BASE_KEY, base).putInt(OFFSET_KEY, offset).apply()
        jumped
    } catch (_: Exception) {
        true
    }

    companion object {
        /** A smaller step of the clock is a network-time correction. */
        const val MIN_JUMP_MS = 60_000L
        private const val PREFS = "clock_change"
        private const val BASE_KEY = "base_ms"
        private const val OFFSET_KEY = "offset_ms"

        /** [lastBase] and [base] are wall time minus time since boot: they
         *  differ only when the clock was set. Null: never seen, so a run. */
        fun isClockJump(lastBase: Long?, lastOffset: Int, base: Long, offset: Int): Boolean =
            lastBase == null || offset != lastOffset ||
                kotlin.math.abs(base - lastBase) > MIN_JUMP_MS

        /** scheduler.dart: clockChangeTask. */
        const val TASK = "app.sunmoment.clock_changed"
        private const val DELAY_SECONDS = 20L

        /** After a restart: after the plugin's boot receiver has shown its messages. */
        private const val RESTORE_DELAY_SECONDS = 60L

        /** The plugin's key for the unique name (InputDataUtils.kt). */
        private const val UNIQUE_NAME_KEY = "dev.fluttercommunity.workmanager.UNIQUE_NAME"

        private val ACTIONS = setOf(
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
        )

        private val RESTORE_ACTIONS = setOf(
            Intent.ACTION_BOOT_COMPLETED,
            // Fast boot on some phones sends these instead of BOOT_COMPLETED.
            "android.intent.action.QUICKBOOT_POWERON",
            "com.htc.intent.action.QUICKBOOT_POWERON",
            Intent.ACTION_MY_PACKAGE_REPLACED,
        )
    }
}
