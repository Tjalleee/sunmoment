package app.sunmoment

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.os.Bundle
import android.widget.RemoteViews

/**
 * Home-screen widget with today's (or, after today's window, tomorrow's)
 * plan. The Dart side writes the texts, already in the user's language, to
 * the shared_preferences file; SunMomentWidgetViews picks the right day and
 * the layout per size, this class sets the tap, the redraws and the alarm.
 */
class SunMomentWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, buildViews(context, appWidgetManager, id))
        }
        scheduleNextSwitch(context)
    }

    /** Resized (or rotated, before Android 12): the layout for the new size. */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        appWidgetManager.updateAppWidget(appWidgetId, buildViews(context, appWidgetManager, appWidgetId))
    }

    override fun onDisabled(context: Context) {
        // The app icon shortcuts may still need the alarm.
        scheduleNextSwitch(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        // Also without a widget on the home screen (no ids, so no
        // onUpdate): the shortcuts come and go at their times.
        if (intent.action == AppWidgetManager.ACTION_APPWIDGET_UPDATE) {
            ShortcutSync.update(context)
            scheduleNextSwitch(context)
        }
    }

    companion object {
        /**
         * Every moment the widget's text changes: a day starts ("Morgen …"
         * becomes "Vandaag …"), a window ends, and the midnight after the
         * last update ("bijgewerkt" becomes "gisteren"). With these and the
         * shortcuts' times the alarm covers every switch, so the system's
         * periodic update (updatePeriodMillis) is only a 6-hour safety net
         * (it was hourly: 24 wake-ups a day).
         */
        private val KEYS = arrayOf(
            "zn_today_from", "zn_today_until", "zn_tomorrow_from", "zn_tomorrow_until",
            "zn_updated_day_end", "zn_updated_yday_end",
            // P047-0: the moment the plan turns old (the label says so).
            "zn_updated_old_at",
        )

        private fun switchIntent(context: Context): PendingIntent {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, SunMomentWidgetProvider::class.java))
            val intent = Intent(context, SunMomentWidgetProvider::class.java)
                .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            return PendingIntent.getBroadcast(
                context, 0, intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        }

        /**
         * The periodic widget update is anchored to when the widget was
         * placed, not to the clock. An inexact, non-waking alarm at the next
         * stored boundary (local midnight, window end, a shortcut's time)
         * makes the text switch at most ~10 minutes late once the phone
         * is awake (a window: a plain set() may come hours late); no
         * exact-alarm permission is needed. Without a widget it still runs
         * for the shortcuts (onDisabled, onReceive).
         */
        fun scheduleNextSwitch(context: Context) {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val now = System.currentTimeMillis()
            val next = (
                KEYS.mapNotNull { prefs.getString("flutter.$it", null)?.toLongOrNull() } +
                    // "Ongedaan maken" goes after a minute (r4-w, #31).
                    listOfNotNull(SunMomentWidgetViews.undoEnd(prefs)) +
                    // The pending tick's check mark goes after 2 minutes,
                    // also when Dart was stopped before clearing it.
                    listOfNotNull(SunMomentWidgetViews.pendingEnd(prefs)) +
                    ShortcutSync.boundaries(context) +
                    ShortcutSync.boundaries(context, "zn_actions")
                )
                .filter { it > now }
                .minOrNull()
            val alarms = context.getSystemService(AlarmManager::class.java) ?: return
            if (next == null) {
                alarms.cancel(switchIntent(context))
            } else {
                alarms.setWindow(AlarmManager.RTC, next + 1_000, SWITCH_WINDOW_MS, switchIntent(context))
            }
        }

        /** How late the switch alarm may come (Android 12+ takes 10 minutes at least). */
        const val SWITCH_WINDOW_MS = 10 * 60 * 1000L

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, SunMomentWidgetProvider::class.java),
            )
            if (ids.isNotEmpty()) {
                SunMomentWidgetProvider().onUpdate(context, manager, ids)
            } else {
                scheduleNextSwitch(context)
            }
            ShortcutSync.update(context)
            // V3: the Quick Settings tile reads the same texts.
            QuickTileService.requestUpdate(context)
        }

        /**
         * The widget for [id]: on Android 12+ a layout per size bucket
         * (SunMomentWidgetViews.build); before that the layout for the size
         * the launcher reports (portrait: min width × max height,
         * landscape: max width × min height), or the 4×1 layout (WIDE, as
         * initialLayout) before it reports one.
         */
        private fun buildViews(context: Context, manager: AppWidgetManager, id: Int): RemoteViews {
            val options = manager.getAppWidgetOptions(id)
            val portrait = context.resources.configuration.orientation !=
                Configuration.ORIENTATION_LANDSCAPE
            fun dp(key: String) = options?.getInt(key, 0) ?: 0
            var width = dp(
                if (portrait) AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH else AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH,
            ).toFloat()
            var height = dp(
                if (portrait) AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT else AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT,
            ).toFloat()
            if (width <= 0f || height <= 0f) {
                width = WidgetLayout.WIDE.minSize.first
                height = WidgetLayout.WIDE.minSize.second
            }
            val content = SunMomentWidgetViews.read(context)
            // Fixer 30 (r81): a tap opens the day the widget shows, as the
            // Quick Settings tile does: Today (or tomorrow the evening
            // before), with screens on top of it closed
            // (MainActivity.takeAction, today.dart _takeLaunchAction).
            val open = Intent(context, MainActivity::class.java)
                .setAction(Intent.ACTION_VIEW)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                .putExtra(ShortcutSync.EXTRA, QuickTileText.of(content).action)
                .putExtra(ShortcutSync.SECRET, ShortcutSync.secret(context))
            val tap = PendingIntent.getActivity(
                context, 0, open,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
            // "Timer gezet: Wasmachine": logged in the background
            // (WidgetActionReceiver), one PendingIntent per run.
            val action = content.action?.let {
                val intent = Intent(context, WidgetActionReceiver::class.java)
                    .putExtra(WidgetActionReceiver.EXTRA_DAY, it.day)
                    .putExtra(WidgetActionReceiver.EXTRA_ID, it.applianceId)
                PendingIntent.getBroadcast(
                    context, "${it.day}|${it.applianceId}".hashCode(), intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                )
            }
            // Right after a tap: "Ongedaan maken" takes the run back.
            val undo = content.undo?.let {
                val intent = Intent(context, WidgetActionReceiver::class.java)
                    .putExtra(WidgetActionReceiver.EXTRA_DAY, it.day)
                    .putExtra(WidgetActionReceiver.EXTRA_ID, it.applianceId)
                    .putExtra(WidgetActionReceiver.EXTRA_UNDO, true)
                PendingIntent.getBroadcast(
                    context, "undo|${it.day}|${it.applianceId}".hashCode(), intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                )
            }
            val button = undo ?: action
            return SunMomentWidgetViews.build(context, content, width, height) { views, layout ->
                views.setOnClickPendingIntent(android.R.id.background, tap)
                if (button != null && SunMomentWidgetViews.hasButton(layout)) {
                    views.setOnClickPendingIntent(R.id.widget_action, button)
                }
            }
        }
    }
}
