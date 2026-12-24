package app.sunmoment

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/** Area 26: a network-time correction of seconds starts no Dart run. */
class ClockJumpTest {
    @Test
    fun firstTimeSetRuns() {
        assertTrue(ClockChangeReceiver.isClockJump(null, 3_600_000, 1_000L, 3_600_000))
    }

    @Test
    fun smallCorrectionDoesNotRun() {
        assertFalse(ClockChangeReceiver.isClockJump(1_000_000L, 3_600_000, 1_003_000L, 3_600_000))
    }

    @Test
    fun realChangeRuns() {
        assertTrue(ClockChangeReceiver.isClockJump(1_000_000L, 3_600_000, 1_000_000L + 3_600_000L, 3_600_000))
    }

    @Test
    fun offsetChangeRuns() {
        assertTrue(ClockChangeReceiver.isClockJump(1_000_000L, 3_600_000, 1_000_000L, 7_200_000))
    }
}
