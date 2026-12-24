package app.sunmoment

import android.content.Context
import android.os.Build
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray

/**
 * What the widget shows, read from the texts widget_sync.dart wrote, and
 * how it is drawn at each size. Kept apart from SunMomentWidgetProvider
 * (no intents, no alarms) so it can be rendered on its own.
 *
 * Every line is short and on its own view: a small label ("Vandaag
 * zonnig"), the window big ("10:00–15:00"), then one row per run with the
 * name and the time in separate views, so a long name ("Geschirrspül…")
 * is cut and the time always shows. Each view has maxLines and "…"; the
 * big line shrinks to fit its room (Android 8+).
 */
data class WidgetContent(
    val label: String = "",
    val head: String = "",
    /** Head is a title (little sun), not a window: it may take 2 lines. */
    val headIsTitle: Boolean = false,
    /**
     * Ronde 7, groep AN (AN14): the window as a screen reader says it
     * ("van 10:00 tot 15:00"), not "10:00 dash 15:00"; empty: [head].
     */
    val headSpoken: String = "",
    val note: String = "",
    val runs: List<Pair<String, String>> = emptyList(),
    /** The appliance of each of [runs], where known (null in an older list). */
    val runIds: List<String?> = emptyList(),
    /**
     * Ronde 7, groep AN (AN12): the end of each of [runs]' names that is
     * the share of sun (" (ongeveer 70% zon)"), empty when none. The row
     * shows it after the name; the tile's one line leaves it out.
     */
    val runShares: List<String> = emptyList(),
    /** What a screen reader says for a row's "✓" and "–" (from Dart; empty in an older app). */
    val markDone: String = "",
    val markSkipped: String = "",
    /** What a screen reader says before the "+2" of runs that did not fit (from Dart). */
    val moreRuns: String = "",
    val updated: String = "",
    /** "Open SunMoment …" / "Proef voorbij · open SunMoment": no plan shown. */
    val message: String? = null,
    val icon: String? = null,
    val theme: String? = null,
    /** Off-grid "Batterij vanavond ±60%", or the cheapest moment for what does not fit in the sun. */
    val extra: String = "",
    /** The button for the next run ("Timer gezet: Wasmachine"), while it asks for a tap. */
    val action: WidgetAction? = null,
    /** "Ongedaan maken" for the run just logged with the button, for a short while (r4-w, #31). */
    val undo: WidgetUndo? = null,
    /**
     * The app language's direction (u2widget: "zn_rtl"), not the phone's:
     * true for Arabic or Hebrew in the app. Null when Dart wrote none.
     */
    val rtl: Boolean? = null,
    /**
     * V3 (Quick Settings tile): false while the shown day has not begun
     * yet (the evening before, "Morgen …"); true on the day itself.
     */
    val onDay: Boolean = true,
    /**
     * P047-0: the plan is old (Dart's "zn_updated_old_at", 18 h after the
     * last update): the label line says how old ("bijgewerkt …"), as on iOS.
     */
    val old: Boolean = false,
)

/**
 * "Ongedaan maken" on the widget right after its button logged a run
 * (review 4, #31; r4-w): no question before the tap, a way back after
 * it. Written by Dart once the run is logged (widget_sync.dart,
 * offerWidgetUndo, "zn_undo"); shown for [SunMomentWidgetViews.UNDO_MS].
 * A tap takes the run back as "Ongedaan maken" on Today does
 * (WidgetActionReceiver.kt, notification_actions.dart).
 */
data class WidgetUndo(
    /** "Ongedaan maken", in the app's language. */
    val label: String,
    /** "Wasmachine: Ongedaan maken", for a screen reader. */
    val spoken: String,
    val day: String,
    val applianceId: String,
)

/**
 * "Timer gezet: Wasmachine" / "Wasmachine aangezet" on the widget: logs
 * the run of [day] ('yyyy-mm-dd') for [applianceId] as the button in the
 * morning message does (WidgetActionReceiver.kt). Dart writes when each
 * label holds (widget_sync.dart, "zn_actions").
 */
data class WidgetAction(
    val label: String,
    val day: String,
    val applianceId: String,
    /** "Timer gezet" / "Aangezet": the button sits under the run's own row, so it fits any width. */
    val short: String = "",
)

enum class WidgetLayout(val res: Int, val slots: Int) {
    /** Very narrow (2×1, 2 cells wide): label and window, no icon (the sky shows the day). */
    TINY(R.layout.sunmoment_widget, 0),

    /** One row of cells, narrow (3×1): icon, label, window. */
    SMALL(R.layout.sunmoment_widget, 0),

    /** One row of cells, wide (4×1, 5×1): the runs on the right. */
    WIDE(R.layout.sunmoment_widget_wide, 2),

    /** Two rows: window and up to two runs. */
    MEDIUM(R.layout.sunmoment_widget_medium, 2),

    /** Two rows, tall enough for the "Timer gezet" button under one run. */
    MEDIUM_TALL(R.layout.sunmoment_widget_medium, 2),

    /** Three rows or more: window, up to three runs, when updated. */
    LARGE(R.layout.sunmoment_widget_large, 3),
    ;

    /** The smallest size (dp) this layout is made for. */
    val minSize: Pair<Float, Float>
        get() = when (this) {
            TINY -> 100f to 40f
            SMALL -> 180f to 40f
            WIDE -> 270f to 40f
            MEDIUM -> 100f to 130f
            // P011-3: 12 dp more than before (150), for the 48 dp button
            // (was 36), so the window line keeps its room.
            MEDIUM_TALL -> 100f to 162f
            LARGE -> 100f to 190f
        }

    companion object {
        /** The layout for a widget of [width] × [height] dp (before Android 12). */
        fun forSize(width: Float, height: Float): WidgetLayout = when {
            height >= LARGE.minSize.second -> LARGE
            height >= MEDIUM_TALL.minSize.second -> MEDIUM_TALL
            height >= MEDIUM.minSize.second -> MEDIUM
            width >= WIDE.minSize.first -> WIDE
            width >= SMALL.minSize.first -> SMALL
            else -> TINY
        }
    }
}

object SunMomentWidgetViews {
    private val runRows = arrayOf(
        intArrayOf(R.id.widget_run1, R.id.widget_run1_name, R.id.widget_run1_time, R.id.widget_more1),
        intArrayOf(R.id.widget_run2, R.id.widget_run2_name, R.id.widget_run2_time, R.id.widget_more2),
        intArrayOf(R.id.widget_run3, R.id.widget_run3_name, R.id.widget_run3_time, R.id.widget_more3),
    )

    /** Written by WidgetActionReceiver at a tap ("day|id|ms"), cleared by Dart once logged. */
    const val PENDING_KEY = "zn_pending"

    /** A tap Dart never answered (no engine) stops hiding the button after this. */
    private const val PENDING_MS = 2 * 60 * 1000L

    /** Written by Dart when the button logged a run (JSON: day, id, at, label, spoken). */
    const val UNDO_KEY = "zn_undo"

    /** How long "Ongedaan maken" stays on the widget after the button logged a run. */
    const val UNDO_MS = 60 * 1000L

    /** Reads the day the widget shows at [now] (today's, or tomorrow's after today's window). */
    fun read(context: Context, now: Long = System.currentTimeMillis()): WidgetContent {
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        fun get(key: String): String? = prefs.getString("flutter.$key", null)

        for (day in arrayOf("today", "tomorrow")) {
            val until = get("zn_${day}_until")?.toLongOrNull() ?: continue
            if (now >= until) continue
            // From local midnight of that day on, "Morgen …" becomes "Vandaag …".
            val from = get("zn_${day}_from")?.toLongOrNull()
            val onDay = from != null && now >= from
            fun pick(key: String) =
                (if (onDay) get("zn_${day}_${key}_on_day") else null) ?: get("zn_${day}_$key")
            val head = pick("head")
            val label: String
            val shownHead: String
            val note: String
            val runs: List<Pair<String, String>>
            if (head != null) {
                label = pick("label") ?: ""
                shownHead = head
                note = get("zn_${day}_note") ?: ""
                runs = parseRuns(get("zn_${day}_items"))
            } else {
                // Written by an app version before the split lines: the
                // whole title big, the joined runs as a note.
                label = ""
                shownHead = pick("title") ?: ""
                note = get("zn_${day}_line") ?: ""
                runs = emptyList()
            }
            // A tap on the widget's button just now: that run shows its
            // check mark and the button goes, until Dart has logged it.
            val pending = get(PENDING_KEY)?.split('|')?.takeIf {
                it.size == 3 && (it[2].toLongOrNull()?.let { at -> now - at in 0 until PENDING_MS } ?: false)
            }?.let { "${it[0]}|${it[1]}" }
            val date = get("zn_${day}_date")
            val ids = if (head != null) parseRunIds(get("zn_${day}_items")) else emptyList()
            val shares = if (head != null) parseRunShares(get("zn_${day}_items")) else emptyList()
            val shownRuns = runs.mapIndexed { i, r ->
                val id = ids.getOrNull(i)
                if (id != null && date != null && "$date|$id" == pending) r.first to "✓" else r
            }
            val dayEnd = get("zn_updated_day_end")?.toLongOrNull()
            // u2widget (D13): from the second midnight on, the weekday
            // ("bijgewerkt maandag 05:15"), not "gisteren".
            val ydayEnd = get("zn_updated_yday_end")?.toLongOrNull()
            val updated = when {
                ydayEnd != null && now >= ydayEnd -> get("zn_updated_older") ?: get("zn_updated_yday")
                dayEnd != null && now >= dayEnd -> get("zn_updated_yday")
                else -> get("zn_updated")
            } ?: ""
            return WidgetContent(
                label = label,
                head = shownHead,
                headIsTitle = label.isEmpty(),
                headSpoken = if (head != null && label.isNotEmpty()) get("zn_${day}_head_spoken") ?: "" else "",
                note = note,
                runs = shownRuns,
                runIds = ids,
                runShares = shares,
                markDone = get("zn_mark_done") ?: "",
                markSkipped = get("zn_mark_skipped") ?: "",
                moreRuns = get("zn_more_runs") ?: "",
                updated = updated,
                icon = get("zn_${day}_icon"),
                theme = get("zn_theme"),
                extra = pick("extra") ?: "",
                action = if (date == null) null else nextAction(get("zn_actions"), date, now, prefs, pending),
                undo = if (date == null) null else undoFor(get(UNDO_KEY), date, now, prefs),
                rtl = rtlOf(get("zn_rtl")),
                onDay = onDay,
                old = get("zn_updated_old_at")?.toLongOrNull()?.let { now >= it } ?: false,
            )
        }
        return WidgetContent(
            message = get("zn_stale") ?: context.getString(R.string.widget_open_app),
            theme = get("zn_theme"),
            rtl = rtlOf(get("zn_rtl")),
        )
    }

    /**
     * "Ongedaan maken" from [json] ([UNDO_KEY]) when it is about [date],
     * written less than [UNDO_MS] before [now], and its run is still
     * marked done (not taken back in the app since).
     */
    fun undoFor(
        json: String?,
        date: String,
        now: Long,
        prefs: android.content.SharedPreferences,
    ): WidgetUndo? = try {
        val o = org.json.JSONObject(json ?: "")
        val day = o.getString("day")
        val id = o.getString("id")
        val at = o.getLong("at")
        val done = (prefs.getString("flutter.zn_done_flat", null) ?: "")
            .split(',').toSet()
        if (day == date && now - at in 0 until UNDO_MS && "$day|$id" in done) {
            WidgetUndo(o.optString("label"), o.optString("spoken"), day, id)
        } else {
            null
        }
    } catch (e: Exception) {
        null
    }

    /**
     * Fixer 30 (r75): "Ongedaan maken" takes the button's place, so a
     * second tap of the same hand (a shaky or unsure double tap) would
     * take back the run just logged. A tap on it this soon after it was
     * stored is ignored.
     */
    const val UNDO_GUARD_MS = 2_500L

    /** True while the stored "Ongedaan maken" ([json], at [now]) is younger than [UNDO_GUARD_MS]. */
    fun undoTooSoon(json: String?, now: Long): Boolean = try {
        now - org.json.JSONObject(json ?: "").getLong("at") in 0 until UNDO_GUARD_MS
    } catch (e: Exception) {
        false
    }

    /**
     * A tap on "Ongedaan maken" for [id] on [date] at [now] still counts:
     * the stored undo is for that run and less than [UNDO_MS] old (as
     * [undoFor] shows it). The switch alarm may come late, so the arrow
     * can still be on the widget after its minute.
     */
    fun undoValid(json: String?, date: String, id: String, now: Long, prefs: android.content.SharedPreferences): Boolean =
        undoFor(json, date, now, prefs)?.applianceId == id

    /** When the stored "Ongedaan maken" goes (ms), for the switch alarm; null without one. */
    fun undoEnd(prefs: android.content.SharedPreferences): Long? = try {
        org.json.JSONObject(prefs.getString("flutter.$UNDO_KEY", null) ?: "").getLong("at") + UNDO_MS
    } catch (e: Exception) {
        null
    }

    /** When the pending tick's check mark goes (null: none); the button returns then. */
    fun pendingEnd(prefs: android.content.SharedPreferences): Long? =
        prefs.getString("flutter.$PENDING_KEY", null)?.split('|')
            ?.takeIf { it.size == 3 }?.get(2)?.toLongOrNull()?.plus(PENDING_MS)

    private fun rtlOf(flag: String?): Boolean? = when (flag) {
        "1" -> true
        "0" -> false
        else -> null
    }

    /** The appliance id of each row of [json] (null in an older list without ids). */
    private fun parseRunIds(json: String?): List<String?> = try {
        val arr = JSONArray(json ?: "[]")
        (0 until arr.length()).map { arr.getJSONObject(it).optString("id").ifEmpty { null } }
    } catch (e: Exception) {
        emptyList()
    }

    /** AN12: the share of sun of each row of [json] ("" when none). */
    private fun parseRunShares(json: String?): List<String> = try {
        val arr = JSONArray(json ?: "[]")
        (0 until arr.length()).map { arr.getJSONObject(it).optString("share") }
    } catch (e: Exception) {
        emptyList()
    }

    /**
     * The first action of [json] for [date] that holds at [now] and whose
     * run is not marked done (also by a housemate at the last sync) or
     * just tapped ([pending]).
     */
    fun nextAction(
        json: String?,
        date: String,
        now: Long,
        prefs: android.content.SharedPreferences,
        pending: String?,
    ): WidgetAction? = try {
        val done = (prefs.getString("flutter.zn_done_flat", null) ?: "")
            .split(',').filter { it.isNotEmpty() }.toSet()
        val arr = JSONArray(json ?: "[]")
        (0 until arr.length()).asSequence()
            .map { arr.getJSONObject(it) }
            .filter { it.optString("day") == date }
            .filter { o -> o.optLong("from", 0L).let { it == 0L || now >= it } }
            .filter { o -> o.optLong("until", 0L).let { it == 0L || now < it } }
            .filter { o -> "$date|${o.optString("id")}".let { it !in done && it != pending } }
            .map { WidgetAction(it.getString("label"), date, it.getString("id"), it.optString("short")) }
            .firstOrNull()
    } catch (e: Exception) {
        null
    }

    private fun parseRuns(json: String?): List<Pair<String, String>> = try {
        val arr = JSONArray(json ?: "[]")
        (0 until arr.length()).map {
            val o = arr.getJSONObject(it)
            o.optString("name") to o.optString("time")
        }
    } catch (e: Exception) {
        emptyList()
    }

    /** One size of the Android 12+ map: its layout, and the button with "✓" only. */
    data class SizeBucket(val width: Float, val height: Float, val layout: WidgetLayout, val narrow: Boolean)

    /**
     * The sizes (dp) of the Android 12+ map. Every layout at its own
     * minimum; the layouts with the button again from
     * BUTTON_TEXT_MIN_WIDTH on (with its words); and the layouts of two
     * rows or more again at SMALL's and WIDE's width. Android picks the size that
     * fits with the smallest distance to the widget's own size
     * (RemoteViews.findBestFitLayout), not the biggest: without that last
     * group a wide widget of two or three rows got the one-row layout
     * (300 x 150 dp: WIDE, not MEDIUM; 250 x 150: SMALL). 14 sizes,
     * below Android's 16.
     */
    fun sizeBuckets(): List<SizeBucket> =
        WidgetLayout.values().map {
            SizeBucket(it.minSize.first, it.minSize.second, it, narrow = hasButton(it))
        } + WidgetLayout.values().filter { showsButton(it) }.map {
            SizeBucket(BUTTON_TEXT_MIN_WIDTH, it.minSize.second, it, narrow = false)
        } + WidgetLayout.values().filter { hasButton(it) }.flatMap {
            listOf(WidgetLayout.SMALL, WidgetLayout.WIDE).map { w ->
                val width = w.minSize.first
                SizeBucket(width, it.minSize.second, it, narrow = narrowButton(width))
            }
        }

    /**
     * The size Android 12+ draws for a widget of [widthDp] x [heightDp]
     * (as RemoteViews.findBestFitLayout): of the sizes that fit, the one
     * closest to it; none fits: the smallest.
     */
    fun bestFit(buckets: List<SizeBucket>, widthDp: Float, heightDp: Float): SizeBucket {
        val fits = buckets.filter { it.width <= widthDp + 0.5f && it.height <= heightDp + 0.5f }
        return fits.minByOrNull {
            val dx = widthDp - it.width
            val dy = heightDp - it.height
            dx * dx + dy * dy
        } ?: buckets.minBy { it.width * it.height }
    }

    /**
     * The widget for every size: on Android 12+ one RemoteViews per size
     * bucket ([sizeBuckets]; the launcher picks the closest that fits,
     * also after a resize, without asking us); before that the layout for
     * [widthDp] x [heightDp].
     */
    fun build(
        context: Context,
        content: WidgetContent,
        widthDp: Float,
        heightDp: Float,
        decorate: (RemoteViews, WidgetLayout) -> Unit = { _, _ -> },
    ): RemoteViews {
        fun one(layout: WidgetLayout, narrow: Boolean, width: Float) =
            views(context, content, layout, narrow, width).also { decorate(it, layout) }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return RemoteViews(
                sizeBuckets().associate {
                    SizeF(it.width, it.height) to one(it.layout, it.narrow, it.width)
                },
            )
        }
        return one(WidgetLayout.forSize(widthDp, heightDp), narrowButton(widthDp), widthDp)
    }

    /**
     * Below this width (dp) the button shows only "✓": on two cells wide
     * "✓ Timer gezet" was cut at 130% letters ("Timer ge…"), and words
     * like "Temporizador" or "Zamanlayıcı" do not fit on a line there.
     * The run's own row is right above it; a screen reader hears
     * "Timer gezet: Wasmachine". At 200 dp every language fits.
     */
    const val BUTTON_TEXT_MIN_WIDTH = 200f

    /** The button shows only "✓" on a widget [widthDp] wide. */
    fun narrowButton(widthDp: Float) = widthDp < BUTTON_TEXT_MIN_WIDTH

    /** The layouts with the "Timer gezet" button: two rows of cells or more. */
    fun hasButton(layout: WidgetLayout) = layout == WidgetLayout.MEDIUM || layout == WidgetLayout.MEDIUM_TALL ||
        layout == WidgetLayout.LARGE

    /** The button is shown (MEDIUM only has the view, too low for it). */
    fun showsButton(layout: WidgetLayout) = layout == WidgetLayout.MEDIUM_TALL || layout == WidgetLayout.LARGE

    /**
     * X11 (ronde 5, measured with tool/widget_render): on two cells wide
     * and two rows (MEDIUM, under SMALL's width) with large letters
     * (font scale above [CROWDED_FONT_SCALE]), a day with little sun has
     * a two-line title, a two-line note and the extra line: the title,
     * the day's whole message, was cut in half ("Not much sun / tod…").
     * There the extra line gives way; it shows from three cells wide.
     */
    const val CROWDED_FONT_SCALE = 1.15f

    /** X12: letters this large (Android 14 goes to 2.0) take a line less per row. */
    const val HUGE_FONT_SCALE = 1.5f

    fun views(
        context: Context,
        c: WidgetContent,
        layout: WidgetLayout,
        narrow: Boolean = false,
        widthDp: Float = 0f,
    ): RemoteViews {
        val v = RemoteViews(context.packageName, layout.res)
        val texts = mutableListOf(R.id.widget_label, R.id.widget_head, R.id.widget_message)
        val secondary = mutableListOf<Int>()
        fun show(id: Int, on: Boolean) = v.setViewVisibility(id, if (on) View.VISIBLE else View.GONE)
        fun text(id: Int, s: String) {
            v.setTextViewText(id, s)
            show(id, s.isNotEmpty())
        }

        // X12 (ronde 5, measured with tool/widget_render at font scale 2.0,
        // Android 14's largest): on two rows of cells the label, the runs,
        // the note and the extra line took all the height, and the big
        // line, the window or the day's title, got none: it was gone.
        // From [HUGE_FONT_SCALE] on: the label on one line, one run fewer,
        // the note on one line and no extra line below three rows.
        val huge = context.resources.configuration.fontScale >= HUGE_FONT_SCALE
        if (huge && layout.slots > 0) v.setInt(R.id.widget_label, "setMaxLines", 1)
        val message = c.message
        text(R.id.widget_message, message ?: "")
        // P047-0 (R13B, as iOS): an old plan says how old it is, next to
        // the label: "Morgen zonnig · bijgewerkt 05:15" (fixer 31: the
        // label is the only line with the day). LARGE has its own
        // "bijgewerkt" line, but that gives way to the button and an
        // extra line: then the age goes next to the label, so an old
        // plan never looks current (set below, after extraShown).
        fun labelFor(extraShown: Boolean, button: Boolean): String {
            val oldLabel = c.old && c.updated.isNotEmpty() &&
                (layout != WidgetLayout.LARGE || (button && extraShown))
            return when {
                !oldLabel -> c.label
                c.label.isEmpty() -> c.updated
                else -> "${c.label} · ${c.updated}"
            }
        }
        text(R.id.widget_head, if (message == null) c.head else "")
        // AN14: words for the window, as Today's head says it.
        v.setContentDescription(
            R.id.widget_head,
            if (message == null && c.headSpoken.isNotEmpty()) c.headSpoken else null,
        )
        // A window stays on one line and shrinks; a title may wrap.
        v.setInt(R.id.widget_head, "setMaxLines", if (c.headIsTitle) 2 else 1)

        show(R.id.widget_icon, layout != WidgetLayout.TINY)
        // The button only where it fits with the window and a run above
        // it: two rows of cells or more. It takes the place of one run.
        // Right after a tap it is "Ongedaan maken" for a short while.
        val undo = if (message == null && showsButton(layout)) c.undo else null
        val action = if (undo == null && message == null && showsButton(layout)) c.action else null
        val button = action != null || undo != null
        var extraShown = false
        if (layout.slots > 0) {
            // With the button, its run comes first: the row above the
            // button is the run it is about.
            val runs = when {
                message != null -> emptyList()
                action == null -> c.runs
                else -> c.runs.withIndex()
                    .sortedBy { if (c.runIds.getOrNull(it.index) == action.applianceId) 0 else 1 }
                    .map { it.value }
            }
            val note = if (message == null && runs.isEmpty()) c.note else ""
            // X12: with the largest letters one run fewer (never the run
            // above the button), so the window keeps its room.
            val slots = (if (button) layout.slots - 1 else layout.slots)
                .let { if (huge && it > 1) it - 1 else it }
            val extra = if (message == null) c.extra else ""
            // The extra line where there is room: always on three rows of
            // cells; else on a row a run leaves free (two rows without the
            // button, or the right side of a wide row without a note).
            extraShown = extra.isNotEmpty() && !(huge && layout != WidgetLayout.LARGE) && when (layout) {
                WidgetLayout.LARGE -> true
                WidgetLayout.MEDIUM, WidgetLayout.MEDIUM_TALL -> !button && runs.size < slots &&
                    !(layout == WidgetLayout.MEDIUM && c.headIsTitle && note.isNotEmpty() &&
                        widthDp > 0f && widthDp < WidgetLayout.SMALL.minSize.first &&
                        context.resources.configuration.fontScale > CROWDED_FONT_SCALE)
                else -> note.isEmpty() && runs.size < slots
            }
            text(R.id.widget_note, note)
            if (huge && layout != WidgetLayout.LARGE) v.setInt(R.id.widget_note, "setMaxLines", 1)
            text(R.id.widget_extra, if (extraShown) extra else "")
            // Wide: the right side only when it has something to show,
            // else the label and window (or the message) get the room.
            if (layout == WidgetLayout.WIDE) {
                show(R.id.widget_side, runs.isNotEmpty() || note.isNotEmpty() || extraShown)
            }
            texts += R.id.widget_note
            texts += R.id.widget_extra
            for ((i, row) in runRows.withIndex()) {
                if (i >= layout.slots) break
                val run = if (i < slots) runs.getOrNull(i) else null
                show(row[0], run != null)
                v.setTextViewText(row[1], run?.first ?: "")
                v.setTextViewText(row[2], run?.second ?: "")
                show(row[2], !run?.second.isNullOrEmpty())
                // "✓" and "–" sound alike to a screen reader: the row says
                // "Wasmachine: Aangezet" or "Wasmachine: Vandaag niet".
                val mark = when (run?.second) {
                    "✓" -> c.markDone
                    "–" -> c.markSkipped
                    else -> ""
                }
                // AN15 (ronde 7): a run still ahead is said name first too,
                // "Wasmachine: klaar 11:40", as a ticked one; the views'
                // order read "klaar 11:40, Wasmachine" (or the name and
                // the time as two stops).
                v.setContentDescription(
                    row[0],
                    when {
                        run == null -> null
                        mark.isNotEmpty() -> "${run.first}: $mark"
                        run.second.isNotBlank() -> "${run.first}: ${run.second}"
                        else -> null
                    },
                )
                texts += row[1]
                texts += row[2]
                // More runs than rows: "+1" at the end of the last row shown.
                val more = runs.size - slots
                // LRM first: in an RTL widget the "+" stays before the number.
                val moreShown = i == slots - 1 && more > 0
                text(row[3], if (moreShown) "\u200E+$more" else "")
                // "More appliances: 2", not "plus two".
                v.setContentDescription(
                    row[3],
                    if (moreShown && c.moreRuns.isNotEmpty()) "${c.moreRuns}: $more" else null,
                )
                secondary += row[3]
            }
        }
        val hasButton = hasButton(layout)
        if (hasButton) {
            // Narrow: a sign only ("✓", or the undo arrow), the words from
            // BUTTON_TEXT_MIN_WIDTH on, the same rule for both buttons.
            val undoIcon = undo != null && (narrow || undo.label.isEmpty())
            text(
                R.id.widget_action,
                when {
                    undo != null -> if (undoIcon) "" else undo.label
                    // Fixer 30 (r74, review 6 §4.1): the words without a
                    // check mark, as Today's button; a "✓" before the tap
                    // read as "already done".
                    action != null -> if (narrow) "✓" else action.short.ifEmpty { action.label }
                    else -> ""
                },
            )
            // The undo arrow alone still needs the pill to tap.
            if (undoIcon) show(R.id.widget_action, true)
            show(R.id.widget_action_icon, undoIcon)
            // A screen reader hears which appliance.
            // An empty "spoken" (optString) falls back to the button's words.
            v.setContentDescription(
                R.id.widget_action,
                listOf(undo?.spoken, undo?.label, action?.label).firstOrNull { !it.isNullOrEmpty() },
            )
        }
        if (button) texts += R.id.widget_action
        text(R.id.widget_label, if (message != null) "" else labelFor(extraShown, button))
        if (layout == WidgetLayout.LARGE) {
            // With the button and an extra line, "bijgewerkt" gives way.
            val updated = message == null && !(button && extraShown)
            text(R.id.widget_updated, if (updated) c.updated else "")
            secondary += R.id.widget_updated
        }
        applyDay(context, v, c.icon, c.theme, texts, secondary, hasButton)
        // u2widget (low, dim 81): the rows (time, name) and alignment in
        // the app language's direction. Only when it differs from the
        // phone's own: otherwise the layout resolves it already.
        val rtl = c.rtl
        val phoneRtl = context.resources.configuration.layoutDirection == View.LAYOUT_DIRECTION_RTL
        if (rtl != null && rtl != phoneRtl) {
            v.setInt(
                android.R.id.background, "setLayoutDirection",
                if (rtl) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR,
            )
        }
        return v
    }

    /**
     * The day's sky and icon: sun, sun behind a cloud, or cloud, on the
     * sunny, mixed or grey sky of the day's card. With "light" or
     * "dark" chosen in the app the widget follows that; otherwise the
     * resources follow the phone's dark mode.
     */
    private fun applyDay(
        context: Context,
        views: RemoteViews,
        icon: String?,
        theme: String?,
        texts: List<Int>,
        secondary: List<Int>,
        hasButton: Boolean,
    ) {
        val dark = when (theme) {
            "dark" -> true
            "light" -> false
            else -> null
        }
        fun pick(auto: Int, light: Int, darkRes: Int) = when (dark) {
            null -> auto
            true -> darkRes
            false -> light
        }
        val (bg, image) = when (icon) {
            "cloud" -> pick(
                R.drawable.sunmoment_widget_bg_grey,
                R.drawable.sunmoment_widget_bg_grey_light,
                R.drawable.sunmoment_widget_bg_grey_dark,
            ) to pick(
                R.drawable.sunmoment_widget_cloud,
                R.drawable.sunmoment_widget_cloud_light,
                R.drawable.sunmoment_widget_cloud_dark,
            )
            "mixed" -> pick(
                R.drawable.sunmoment_widget_bg_mixed,
                R.drawable.sunmoment_widget_bg_mixed_light,
                R.drawable.sunmoment_widget_bg_mixed_dark,
            ) to pick(
                R.drawable.sunmoment_widget_mixed,
                R.drawable.sunmoment_widget_mixed_light,
                R.drawable.sunmoment_widget_mixed_dark,
            )
            else -> pick(
                R.drawable.sunmoment_widget_bg_sunny,
                R.drawable.sunmoment_widget_bg_sunny_light,
                R.drawable.sunmoment_widget_bg_sunny_dark,
            ) to R.drawable.sunmoment_widget_sun
        }
        views.setInt(android.R.id.background, "setBackgroundResource", bg)
        if (hasButton) {
            views.setInt(
                R.id.widget_action, "setBackgroundResource",
                pick(
                    R.drawable.sunmoment_widget_button,
                    R.drawable.sunmoment_widget_button_light,
                    R.drawable.sunmoment_widget_button_dark,
                ),
            )
        }
        views.setImageViewResource(R.id.widget_icon, image)
        if (dark == null) return
        val text = context.getColor(
            if (dark) R.color.sunmoment_widget_text_dark else R.color.sunmoment_widget_text_light,
        )
        val second = context.getColor(
            if (dark) R.color.sunmoment_widget_text_secondary_dark else R.color.sunmoment_widget_text_secondary_light,
        )
        for (id in texts) views.setTextColor(id, text)
        if (hasButton) views.setInt(R.id.widget_action_icon, "setColorFilter", text)
        views.setTextColor(R.id.widget_label, second)
        for (id in secondary) views.setTextColor(id, second)
    }
}
