package app.sunmoment

import android.content.Context
import android.content.Intent
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.drawable.Icon
import android.os.Build
import org.json.JSONArray
import java.security.MessageDigest
import java.security.SecureRandom

/**
 * The shortcuts on the app icon (long press): "Morgen", "Plan delen" and,
 * while a run asks for a tap, "Wasmachine aangezet". The Dart side writes
 * them, already in the app's language, next to the widget's texts
 * (widget_sync.dart, "zn_shortcuts"); this only picks the ones of this
 * moment. Dynamic shortcuts follow the language chosen in the app, which
 * static XML shortcuts would not.
 */
object ShortcutSync {
    /** The intent extra MainActivity hands to Dart (takeLaunchAction). */
    const val EXTRA = "sunmoment.action"

    /**
     * Logic cycle 2, round 7: the extra with this install's own secret.
     * MainActivity is exported (the app icon), so any other app could open
     * it with EXTRA = "aan|<day>|<appliance>" and log a run. Only an
     * intent that carries the secret, which only this app's own shortcuts
     * do, is acted on.
     */
    const val SECRET = "sunmoment.secret"

    /** Own file: never in FlutterSharedPreferences (a phone move, Dart). */
    private const val SECRET_PREFS = "sunmoment_shortcut"

    /** This install's secret (32 hex), made once. */
    @Synchronized
    fun secret(context: Context): String {
        val prefs = context.getSharedPreferences(SECRET_PREFS, Context.MODE_PRIVATE)
        prefs.getString("secret", null)?.let { if (it.length == 32) return it }
        val bytes = ByteArray(16)
        SecureRandom().nextBytes(bytes)
        val made = bytes.joinToString("") { "%02x".format(it) }
        prefs.edit().putString("secret", made).commit()
        return made
    }

    /** True when [intent] carries this install's secret. */
    fun carriesSecret(context: Context, intent: Intent): Boolean {
        val got = intent.getStringExtra(SECRET) ?: return false
        return MessageDigest.isEqual(
            got.toByteArray(Charsets.UTF_8),
            secret(context).toByteArray(Charsets.UTF_8),
        )
    }

    private const val PREFS = "FlutterSharedPreferences"

    /** At most this many "… aangezet" shortcuts. */
    private const val MAX_ACTIONS = 2

    fun update(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N_MR1) return
        val manager = context.getSystemService(ShortcutManager::class.java) ?: return
        try {
            val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val arr = JSONArray(prefs.getString("flutter.zn_shortcuts", null) ?: "[]")
            // Runs marked done since (in the app, in a message, by a
            // housemate at the last sync): their shortcut goes at once.
            val done = (prefs.getString("flutter.zn_done_flat", null) ?: "")
                .split(',').filter { it.isNotEmpty() }.toSet()
            val now = System.currentTimeMillis()
            val seen = mutableSetOf<String>()
            val list = mutableListOf<ShortcutInfo>()
            var actions = 0
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                val id = o.getString("id")
                if (id in seen) continue
                val from = o.optLong("from", 0L)
                val until = o.optLong("until", 0L)
                if (from > 0 && now < from) continue
                if (until > 0 && now >= until) continue
                val action = o.getString("action")
                val isRun = action.startsWith("aan|")
                if (isRun) {
                    val p = action.split('|')
                    if (p.size == 3 && "${p[1]}|${p[2]}" in done) continue
                    if (actions >= MAX_ACTIONS) continue
                    actions++
                }
                seen += id
                val intent = Intent(context, MainActivity::class.java)
                    .setAction(Intent.ACTION_VIEW)
                    .putExtra(EXTRA, action)
                    .putExtra(SECRET, secret(context))
                val icon = when {
                    id == "morgen" -> R.drawable.ic_shortcut_morgen
                    id == "delen" -> R.drawable.ic_shortcut_delen
                    id == "vraag" -> R.drawable.ic_shortcut_vraag
                    else -> R.drawable.ic_shortcut_aan
                }
                list += ShortcutInfo.Builder(context, id)
                    .setShortLabel(o.getString("short"))
                    .setLongLabel(o.getString("long"))
                    .setIcon(Icon.createWithResource(context, icon))
                    .setIntent(intent)
                    .setRank(list.size)
                    .build()
            }
            // BACKLOG-DEVICES: never more than the launcher takes (more
            // throws, and then none would be set); the list is in order.
            val max = manager.maxShortcutCountPerActivity
            val wanted = if (list.size > max) list.take(max) else list
            // X4 (ronde 5): this runs at every widget redraw and alarm, and
            // Android rate-limits shortcut updates from the background: a
            // call that changes nothing could use up the room the next real
            // change (a run's "aangezet" at its time) needs. Same list: no call.
            if (signatures(manager.dynamicShortcuts) == signatures(wanted)) return
            if (wanted.isEmpty()) {
                manager.removeAllDynamicShortcuts()
            } else {
                manager.setDynamicShortcuts(wanted)
            }
        } catch (e: Exception) {
            // Rate limited in the background, or a broken list: the next
            // update (app in front, next redraw) sets them.
        }
    }

    /** What a shortcut shows and does, in order of rank (X4). */
    private fun signatures(list: List<ShortcutInfo>): List<String> =
        list.sortedBy { it.rank }.map {
            listOf(
                it.id,
                it.shortLabel?.toString() ?: "",
                it.longLabel?.toString() ?: "",
                it.intent?.getStringExtra(EXTRA) ?: "",
            ).joinToString("\u0000")
        }

    /**
     * The moments a shortcut comes or goes, for the widget's alarm; with
     * [key] "zn_actions" those of the widget's button.
     */
    fun boundaries(context: Context, key: String = "zn_shortcuts"): List<Long> = try {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val arr = JSONArray(prefs.getString("flutter.$key", null) ?: "[]")
        val out = mutableListOf<Long>()
        for (i in 0 until arr.length()) {
            val o = arr.getJSONObject(i)
            for (key in arrayOf("from", "until")) {
                val t = o.optLong(key, 0L)
                if (t > 0) out += t
            }
        }
        out
    } catch (e: Exception) {
        emptyList()
    }
}
