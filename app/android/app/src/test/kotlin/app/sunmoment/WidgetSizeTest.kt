package app.sunmoment

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * The Android 12+ size map, picked as RemoteViews.findBestFitLayout does
 * (the closest size that fits, not the biggest).
 */
class WidgetSizeTest {
    private val buckets = SunMomentWidgetViews.sizeBuckets()

    @Test
    fun wideTwoRowsGetsTheTwoRowLayout() {
        val b = SunMomentWidgetViews.bestFit(buckets, 300f, 150f)
        assertEquals(WidgetLayout.MEDIUM, b.layout)
        assertFalse(b.narrow)
    }

    @Test
    fun threeCellsTwoRowsGetsTheTwoRowLayout() {
        assertEquals(WidgetLayout.MEDIUM, SunMomentWidgetViews.bestFit(buckets, 250f, 150f).layout)
    }

    @Test
    fun wideThreeRowsGetsTheLargeLayout() {
        val b = SunMomentWidgetViews.bestFit(buckets, 600f, 200f)
        assertEquals(WidgetLayout.LARGE, b.layout)
        assertFalse(b.narrow)
    }

    @Test
    fun oneRowStaysOneRow() {
        assertEquals(WidgetLayout.WIDE, SunMomentWidgetViews.bestFit(buckets, 300f, 60f).layout)
        assertEquals(WidgetLayout.SMALL, SunMomentWidgetViews.bestFit(buckets, 200f, 60f).layout)
    }

    @Test
    fun atMostSixteenSizes() {
        assertTrue(buckets.size <= 16)
        assertEquals(buckets.size, buckets.map { it.width to it.height }.toSet().size)
    }

    @Test
    fun fallbackBeforeASizeIsTheWideLayout() {
        val w = WidgetLayout.WIDE.minSize
        assertEquals(WidgetLayout.WIDE, WidgetLayout.forSize(w.first, w.second))
    }
}
