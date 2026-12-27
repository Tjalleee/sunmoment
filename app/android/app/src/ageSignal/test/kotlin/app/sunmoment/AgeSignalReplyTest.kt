package app.sunmoment

import org.junit.Assert.assertEquals
import org.junit.Test

/** Only in a build with the age signal (build.gradle.kts, ageSignal). */
class AgeSignalReplyTest {
    @Test
    fun aRangeKeepsItsMissingBounds() {
        assertEquals(
            mapOf("state" to "shared", "lower" to 0, "upper" to 12),
            AgeSignalReply.shared(0, 12),
        )
        assertEquals(
            mapOf("state" to "shared", "lower" to 18, "upper" to null),
            AgeSignalReply.shared(18, null),
        )
    }

    @Test
    fun withoutARangeOnlyTheReason() {
        assertEquals(mapOf("state" to "notShared"), AgeSignalReply.without(false))
        assertEquals(mapOf("state" to "verificationRequired"), AgeSignalReply.without(true))
    }

    @Test
    fun onlyFinalErrorsStopTheRetries() {
        for (code in listOf(-9, -10, -11)) {
            assertEquals("unsupported", AgeSignalReply.errorCode(code))
        }
        for (code in listOf(-1, -2, -3, -4, -5, -6, -7, -8, -100, null)) {
            assertEquals("retry", AgeSignalReply.errorCode(code))
        }
    }
}
