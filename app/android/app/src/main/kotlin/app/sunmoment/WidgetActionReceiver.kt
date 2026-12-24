package app.sunmoment

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Handler
import android.os.Looper
import com.dexterous.flutterlocalnotifications.ActionBroadcastReceiver
import org.json.JSONArray
import org.json.JSONObject

/**
 * A tap on the widget's "Timer gezet: Wasmachine" button. It does what the
 * same button in the morning message does, without opening the app: the
 * notification plugin's background isolate runs notificationActionTapped
 * (lib/background/notification_actions.dart), which logs the run, takes
 * it off the widget and tells the housemates.
 *
 * Until Dart has done that, the widget shows the run ticked and no button
 * (SunMomentWidgetViews.PENDING_KEY), so the tap is seen at once. A plain
 * explicit broadcast: no exact alarm, no permission, Android 8 and up.
 *
 * Once logged, Dart offers "Ongedaan maken" on the widget for a minute
 * (SunMomentWidgetViews.UNDO_KEY; review 4, #31, r4-w): no question
 * before the tap, a way back after it. A tap on that ([EXTRA_UNDO]) goes
 * the same way, as "ongedaan:<id>", and takes the run back as the
 * card on Today does.
 */
class WidgetActionReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context, intent: Intent) {
        val day = intent.getStringExtra(EXTRA_DAY) ?: return
        val id = intent.getStringExtra(EXTRA_ID) ?: return
        val undo = intent.getBooleanExtra(EXTRA_UNDO, false)
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        // Fixer 30 (r75): the undo right where the button was; a double
        // tap must not take back the run it just logged.
        if (undo && SunMomentWidgetViews.undoTooSoon(
                prefs.getString("flutter.${SunMomentWidgetViews.UNDO_KEY}", null),
                System.currentTimeMillis(),
            )
        ) {
            return
        }
        // An "Ongedaan maken" still on the widget after its minute (the
        // switch alarm came late), or for another run: no undo, the
        // widget is drawn again without it.
        if (undo && !SunMomentWidgetViews.undoValid(
                prefs.getString("flutter.${SunMomentWidgetViews.UNDO_KEY}", null),
                day, id, System.currentTimeMillis(), prefs,
            )
        ) {
            SunMomentWidgetProvider.refreshAll(context)
            return
        }
        val pendingKey = "flutter.${SunMomentWidgetViews.PENDING_KEY}"
        // An undo: the arrow goes at once; a fourth part keeps the run
        // ticked (no "✓" mark from the pending tap) until Dart is done.
        val mark = "$day|$id|${System.currentTimeMillis()}" + if (undo) "|undo" else ""
        prefs.edit()
            .putString(pendingKey, mark)
            .apply { if (undo) remove("flutter.${SunMomentWidgetViews.UNDO_KEY}") }
            .commit()
        SunMomentWidgetProvider.refreshAll(context)

        // Keep the process alive while Dart works: until it clears the
        // mark, or at most [WAIT_MS]. Review 5, §8.6 (r5-e): Android wants
        // a receiver done within ~10 s (25 s risked an ANR). A tap Dart has
        // not answered by then stays "pending" (the run ticked, no button)
        // for up to SunMomentWidgetViews.PENDING_MS, while the plugin's
        // isolate may still finish and clear it; after that the button
        // comes back by itself at the next redraw.
        val result = goAsync()
        val main = Handler(Looper.getMainLooper())
        var finished = false
        lateinit var listener: SharedPreferences.OnSharedPreferenceChangeListener
        fun finish() {
            if (finished) return
            finished = true
            prefs.unregisterOnSharedPreferenceChangeListener(listener)
            main.removeCallbacksAndMessages(null)
            // Answered: the widget shows what Dart stored. Not answered
            // yet: it keeps the pending tick (see above).
            SunMomentWidgetProvider.refreshAll(context)
            result.finish()
        }
        listener = SharedPreferences.OnSharedPreferenceChangeListener { p, key ->
            if (key == pendingKey && p.getString(pendingKey, null) == null) finish()
        }
        prefs.registerOnSharedPreferenceChangeListener(listener)
        main.postDelayed({ finish() }, WAIT_MS)

        // The plugin's own receiver starts (or reuses) its background
        // isolate and hands it this "button tap"; the payload is a
        // MessagePayload of kind "widget" (no message to update).
        val payload = JSONObject()
            .put("k", "widget")
            .put("d", day)
            .put("r", JSONArray().put(id))
            .toString()
        val tap = Intent(context, ActionBroadcastReceiver::class.java)
            .setAction(ActionBroadcastReceiver.ACTION_TAPPED)
            .putExtra("notificationId", NOTIFICATION_ID)
            .putExtra("actionId", (if (undo) "ongedaan:" else "aangezet:") + id)
            .putExtra("payload", payload)
        try {
            ActionBroadcastReceiver().onReceive(context.applicationContext, tap)
        } catch (e: Exception) {
            // Dart never gets the tap: no check mark for a run not logged.
            prefs.edit().remove(pendingKey).commit()
            finish()
        }
    }

    companion object {
        const val EXTRA_DAY = "sunmoment.day"
        const val EXTRA_ID = "sunmoment.appliance"

        /** The tap is "Ongedaan maken": take the run back. */
        const val EXTRA_UNDO = "sunmoment.undo"
        private const val PREFS = "FlutterSharedPreferences"

        /** No message has this id: the plugin cancels nothing. */
        private const val NOTIFICATION_ID = 4711

        /** At most this long in onReceive (goAsync), below Android's ~10 s. */
        const val WAIT_MS = 9_000L
    }
}
