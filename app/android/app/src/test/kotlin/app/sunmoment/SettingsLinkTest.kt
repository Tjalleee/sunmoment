package app.sunmoment

import org.junit.Assert.assertEquals
import org.junit.Test

class SettingsLinkTest {
    @Test
    fun notificationPageOpensMessagesAppPageOpensSettings() {
        assertEquals("instellingen", SettingsLinkActivity.actionFor("android.intent.action.APPLICATION_PREFERENCES"))
        assertEquals("meldingen", SettingsLinkActivity.actionFor("android.intent.action.MAIN"))
        assertEquals("meldingen", SettingsLinkActivity.actionFor(null))
    }
}
