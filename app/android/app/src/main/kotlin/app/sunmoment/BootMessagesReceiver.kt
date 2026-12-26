package app.sunmoment

import android.content.Context
import android.content.Intent
import com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver
import java.time.LocalDateTime
import java.time.ZoneId
import org.json.JSONArray

/**
 * After a restart or an app update the notification plugin sets its
 * messages again from its own list. One whose time passed while the phone
 * was off then comes at once, with its full timeout counted from that
 * moment: a phone that was off for a weekend rang once for every day it
 * missed. So first, from that list: a message whose end has passed goes,
 * and one that is late but still holds ends when it should have. Then the
 * plugin does its work. When the list cannot be read, only that.
 */
class BootMessagesReceiver : ScheduledNotificationBootReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        try {
            dropPassed(context, System.currentTimeMillis())
        } catch (_: Exception) {
        }
        super.onReceive(context, intent)
    }

    private fun dropPassed(context: Context, nowMs: Long) {
        // The plugin's own file and key (FlutterLocalNotificationsPlugin).
        val prefs = context.getSharedPreferences(PLUGIN_LIST, Context.MODE_PRIVATE)
        val list = JSONArray(prefs.getString(PLUGIN_LIST, null) ?: return)
        val kept = JSONArray()
        var changed = false
        val missed = mutableListOf<Long>()
        for (i in 0 until list.length()) {
            val message = list.getJSONObject(i)
            val left = timeLeft(
                message.optString("scheduledDateTime"),
                message.optString("timeZoneName"),
                message.optLong("timeoutAfter", 0L),
                nowMs,
            )
            if (left != null) {
                changed = true
                if (left <= 0L) {
                    missed += nowMs + left - message.optLong("timeoutAfter")
                    continue
                }
                message.put("timeoutAfter", left)
            }
            kept.put(message)
        }
        if (changed) prefs.edit().putString(PLUGIN_LIST, kept.toString()).apply()
        if (missed.isEmpty()) return
        // For Dart: these never reached the user (nudge_log.dart, MissedLog).
        val app = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val before = app.getString(MISSED_KEY, null)?.split(',').orEmpty()
        app.edit().putString(MISSED_KEY, (before + missed.map { "$it" }).joinToString(",")).apply()
    }

    companion object {
        private const val PLUGIN_LIST = "scheduled_notifications"
        private const val MISSED_KEY = "flutter.missed_messages_v1"

        /**
         * How long a message set for [at] (wall clock in [zone]) that shows
         * for [timeoutMs] still has at [nowMs]; zero or less: over. Null:
         * leave it as it is (still to come, without an end, or not read).
         */
        fun timeLeft(at: String, zone: String, timeoutMs: Long, nowMs: Long): Long? {
            if (timeoutMs <= 0L) return null
            val atMs = try {
                LocalDateTime.parse(at).atZone(ZoneId.of(zone)).toInstant().toEpochMilli()
            } catch (_: Exception) {
                return null
            }
            return if (atMs > nowMs) null else atMs + timeoutMs - nowMs
        }
    }
}
