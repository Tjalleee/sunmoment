package app.sunmoment

import java.time.Instant
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** Messages whose time passed while the phone was off. */
class BootMessagesTest {
    private val zone = "Europe/Amsterdam"
    private val hour = 3_600_000L
    private fun ms(utc: String) = Instant.parse(utc).toEpochMilli()

    @Test
    fun fridaysMessageIsOverOnMonday() {
        val left = BootMessagesReceiver.timeLeft(
            "2027-06-11T07:30:00", zone, 8 * hour, ms("2027-06-14T07:00:00Z"))
        assertTrue(left!! <= 0)
    }

    @Test
    fun aLateMessageKeepsItsOwnEnd() {
        // 07:30 for 8 hours, the phone on again at 09:30: 6 hours left.
        assertEquals(
            6 * hour,
            BootMessagesReceiver.timeLeft(
                "2027-06-14T07:30:00", zone, 8 * hour, ms("2027-06-14T07:30:00Z")),
        )
    }

    @Test
    fun aMessageStillToComeIsLeftAlone() {
        assertNull(
            BootMessagesReceiver.timeLeft(
                "2027-06-14T07:30:00", zone, 8 * hour, ms("2027-06-14T05:00:00Z")),
        )
    }

    @Test
    fun withoutAnEndOrUnreadableIsLeftAlone() {
        val now = ms("2027-06-14T07:30:00Z")
        assertNull(BootMessagesReceiver.timeLeft("2027-06-11T07:30:00", zone, 0L, now))
        assertNull(BootMessagesReceiver.timeLeft("", zone, hour, now))
        assertNull(BootMessagesReceiver.timeLeft("2027-06-11T07:30:00", "", hour, now))
    }
}
