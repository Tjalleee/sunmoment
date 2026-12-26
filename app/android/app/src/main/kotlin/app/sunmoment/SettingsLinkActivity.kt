package app.sunmoment

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/**
 * The link to an app's own settings that Android shows: "More settings in
 * the app" on its notification page
 * (Notification.INTENT_CATEGORY_NOTIFICATION_PREFERENCES) and the settings
 * row on its App info page (Intent.ACTION_APPLICATION_PREFERENCES).
 *
 * Android opens it inside its own Settings task. This screen without a
 * window hands over to the app in the app's own task, as the widget and
 * the Quick Settings tile do, so there is never a second copy of the app.
 */
class SettingsLinkActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val action = actionFor(intent?.action)
        startActivity(
            Intent(this, MainActivity::class.java)
                .setAction(Intent.ACTION_VIEW)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                .putExtra(ShortcutSync.EXTRA, action)
                .putExtra(ShortcutSync.SECRET, ShortcutSync.secret(this)),
        )
        // Theme.NoDisplay: finished before onResume, or Android stops it.
        finish()
    }

    companion object {
        /** The launch action (today.dart _takeLaunchAction) for [intentAction]. */
        fun actionFor(intentAction: String?): String =
            if (intentAction == Intent.ACTION_APPLICATION_PREFERENCES) "instellingen" else "meldingen"
    }
}
