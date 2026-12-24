package app.sunmoment

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** V3: the Quick Settings tile's line, from the widget's texts. */
class QuickTileTextTest {
    private val sunny = WidgetContent(
        label = "Vandaag zonnig",
        head = "10:00–15:00",
        runs = listOf("Wasmachine" to "klaar 11:30", "Vaatwasser" to "start 12:00"),
    )

    @Test
    fun firstOpenRunOnTheDay() {
        val t = QuickTileText.of(sunny)
        assertEquals("Wasmachine · klaar 11:30", t.line)
        assertEquals("Vandaag zonnig · 10:00–15:00. Wasmachine · klaar 11:30", t.spoken)
        assertTrue(t.hasPlan)
        assertEquals("vandaag", t.action)
    }

    @Test
    fun doneRunsAreSkipped() {
        val t = QuickTileText.of(
            sunny.copy(runs = listOf("Wasmachine" to "✓", "Vaatwasser" to "start 12:00")),
        )
        assertEquals("Vaatwasser · start 12:00", t.line)
    }

    @Test
    fun allDoneShowsTheWindow() {
        val t = QuickTileText.of(
            sunny.copy(runs = listOf("Wasmachine" to "✓", "Vaatwasser" to "–")),
        )
        assertEquals("10:00–15:00", t.line)
        assertEquals("Vandaag zonnig · 10:00–15:00", t.spoken)
    }

    @Test
    fun noRunsShowsTheWindow() {
        assertEquals("10:00–15:00", QuickTileText.of(sunny.copy(runs = emptyList())).line)
    }

    @Test
    fun theEveningBeforeSaysTheDay() {
        val t = QuickTileText.of(sunny.copy(label = "Morgen zonnig", onDay = false))
        assertEquals("Morgen zonnig · 10:00–15:00", t.line)
        assertEquals("morgen", t.action)
    }

    @Test
    fun littleSunShowsTheTitle() {
        val t = QuickTileText.of(
            WidgetContent(head = "Vandaag weinig zon", headIsTitle = true, note = "Donderdag beter"),
        )
        assertEquals("Vandaag weinig zon", t.line)
        // Fixer 94 (r251): the note is read out too.
        assertEquals("Vandaag weinig zon. Donderdag beter", t.spoken)
        // P048-4: nothing to start, so not drawn lit.
        assertFalse(t.hasPlan)
    }

    // Fixer 94 (review r246): an old plan says how old it is first.
    @Test
    fun anOldPlanSaysItsAge() {
        val t = QuickTileText.of(sunny.copy(old = true, updated = "bijgewerkt gisteren 07:10"))
        assertEquals("bijgewerkt gisteren 07:10 · Wasmachine · klaar 11:30", t.line)
        assertEquals(
            "bijgewerkt gisteren 07:10. Vandaag zonnig · 10:00–15:00. Wasmachine · klaar 11:30",
            t.spoken,
        )
        assertTrue(t.hasPlan)
        // Not old: no age, even when the time of the update is known.
        assertEquals(
            "Wasmachine · klaar 11:30",
            QuickTileText.of(sunny.copy(updated = "bijgewerkt 07:10")).line,
        )
    }

    // Fixer 94 (review r251): the extra line (tonight's cheap run, the
    // battery) is read out, as the widget shows it.
    @Test
    fun theExtraLineIsReadOut() {
        val t = QuickTileText.of(
            sunny.copy(label = "Morgen zonnig", onDay = false, extra = "Batterij vanavond ±60%"),
        )
        assertEquals("Morgen zonnig · 10:00–15:00", t.line)
        assertEquals(
            "Morgen zonnig · 10:00–15:00. Wasmachine · klaar 11:30. Batterij vanavond ±60%",
            t.spoken,
        )
    }

    @Test
    fun noPlanShowsTheMessage() {
        val t = QuickTileText.of(WidgetContent(message = "Open SunMoment"))
        assertEquals("Open SunMoment", t.line)
        assertFalse(t.hasPlan)
        // AN11: the day the app picks itself.
        assertEquals("beste", t.action)
    }

    @Test
    fun emptyContentIsNoPlan() {
        val t = QuickTileText.of(WidgetContent())
        assertEquals("", t.line)
        assertFalse(t.hasPlan)
    }

    @Test
    fun labelFollowsTheAppLanguage() {
        // P048-0: an English phone with the app in Dutch.
        assertEquals("Wanneer aan?", QuickTileText.label("Wanneer aan?", "When to run?"))
        // Before the app wrote one: Android's own resource.
        assertEquals("When to run?", QuickTileText.label(null, "When to run?"))
        assertEquals("When to run?", QuickTileText.label("  ", "When to run?"))
    }

    /** Ronde 7, AN12: the share of sun follows the name in the row; the tile puts the time first. */
    @Test
    fun shareOfSunComesAfterTheTime() {
        val t = QuickTileText.of(
            WidgetContent(
                label = "Vandaag zonnig",
                head = "10:00–15:00",
                runs = listOf("Wasdroger (ongeveer 90% zon)" to "start 14:30"),
                runShares = listOf(" (ongeveer 90% zon)"),
            ),
        )
        assertEquals("Wasdroger · start 14:30", t.line)
        assertTrue(t.spoken.endsWith("Wasdroger · start 14:30 (ongeveer 90% zon)"))
    }

    @Test
    fun withoutSharesAsBefore() {
        val t = QuickTileText.of(sunny.copy(runShares = listOf("", "")))
        assertEquals("Wasmachine · klaar 11:30", t.line)
    }

    /** Ronde 7, AN14: a screen reader hears the window in words. */
    @Test
    fun windowSpokenInWords() {
        val t = QuickTileText.of(sunny.copy(headSpoken = "van 10:00 tot 15:00"))
        assertTrue(t.spoken.startsWith("Vandaag zonnig · van 10:00 tot 15:00"))
        // The line stays short, with the times as they are shown.
        assertEquals("Wasmachine · klaar 11:30", t.line)
    }
}
