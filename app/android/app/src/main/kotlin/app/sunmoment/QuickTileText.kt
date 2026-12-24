package app.sunmoment

/**
 * V3 (internal notes): what the Quick
 * Settings tile "Wanneer aan?" says, made from the very texts the
 * home-screen widget shows (SunMomentWidgetViews.read). Plain Kotlin, no
 * Android calls, so it is tested on the JVM (QuickTileTextTest).
 *
 * The tile has one short line under its label, so it says one thing:
 * - on the day, the first run still to do: "Wasmachine · klaar 11:30";
 * - with every run done, or no runs: the sun window ("10:00–15:00");
 * - the evening before (the widget's "Morgen …"): the day's label and
 *   window, "Morgen zonnig · 10:00–15:00", so it is never read as today;
 * - a day with little sun: its title ("Vandaag weinig zon");
 * - no plan (not opened yet, trial over): the widget's message.
 */
object QuickTileText {
    /** The marks a done (or left alone) run has instead of a time. */
    private val DONE_MARKS = setOf("✓", "–")

    /** What the tile shows: [line] under the label, [spoken] for a screen reader. */
    data class Text(
        val line: String,
        val spoken: String,
        /** True when a plan is shown (the tile is drawn active). */
        val hasPlan: Boolean,
        /** The launch action for a tap (ShortcutSync.EXTRA): "vandaag", "morgen" or "beste". */
        val action: String,
    )

    /**
     * P048-0: the tile's label in the app language ("zn_tile_label",
     * written by widget_sync.dart), so it matches the line under it;
     * [fallback] (Android's resource, the phone's language) before the
     * app wrote one.
     */
    fun label(stored: String?, fallback: String): String =
        stored?.trim()?.takeIf { it.isNotEmpty() } ?: fallback

    fun of(content: WidgetContent): Text {
        // Ronde 7, groep AN (AN11): no plan shown ("Open SunMoment …"):
        // the day the app picks itself ("beste": Morgen once today's sun
        // is over), not always Today.
        content.message?.let {
            return Text(line = it, spoken = it, hasPlan = false, action = "beste")
        }
        val action = if (content.onDay) "vandaag" else "morgen"
        val head = content.head.trim()
        val label = content.label.trim()
        val openAt = content.runs.indexOfFirst { (name, time) ->
            name.isNotBlank() && time.trim() !in DONE_MARKS
        }
        // AN12: the row's name carries the share of sun after it; the
        // tile's one line puts the time right after the bare name (the
        // share comes after the time when spoken).
        val share = content.runShares.getOrNull(openAt)?.trim().orEmpty()
        val open = content.runs.getOrNull(openAt)?.let { (name, time) ->
            name.trim().removeSuffix(share).trim() to time
        }
        val line = when {
            // Little sun: the title is the whole message.
            content.headIsTitle -> head
            !content.onDay -> join(label, head)
            open != null -> join(open.first.trim(), open.second.trim())
            else -> head
        }.ifEmpty { label }
        // Fixer 94 (review r246, as the widget since P047-0): an old plan
        // says how old it is ("bijgewerkt …") first, so it is not read as
        // today's sure answer.
        val age = if (content.old && line.isNotEmpty()) content.updated.trim() else ""
        // A screen reader gets the day's label, the window and the run;
        // fixer 94 (review r251): also the widget's note on a day without
        // runs ("Vandaag goedkoop: 13:00–15:00") and its extra line
        // (tonight's cheap run, the battery), as the widget shows them.
        val spoken = listOf(
            age,
            // AN14: the window in words ("van 10:00 tot 15:00").
            if (content.headIsTitle) head else join(label, content.headSpoken.trim().ifEmpty { head }),
            open?.let { join(it.first.trim(), "${it.second.trim()} $share".trim()) } ?: "",
            if (content.runs.isEmpty()) content.note.trim() else "",
            content.extra.trim(),
        ).filter { it.isNotEmpty() }.distinct().joinToString(". ")
        return Text(
            line = if (line.isEmpty()) line else join(age, line),
            spoken = spoken.ifEmpty { line },
            // P048-4 (open findings, 30 Nov 2026): a day with little sun
            // has nothing to start; the tile is drawn neutral, not lit.
            hasPlan = line.isNotEmpty() && !content.headIsTitle,
            action = action,
        )
    }

    private fun join(a: String, b: String) =
        listOf(a, b).filter { it.isNotEmpty() }.joinToString(" · ")
}
