package app.sunmoment

import android.app.Activity
import android.app.UiModeManager
import android.content.Context
import android.graphics.drawable.ColorDrawable
import android.os.Build

/**
 * Cycle 3, group K (angle 106, the app at 23:00): the app's own choice of
 * light or dark also for the splash, so the start does not flash in the
 * phone's colour first. Dart writes the choice under
 * "flutter.zn_splash_theme" only while the flag kSplashTheme is on
 * (lib/ui/theme.dart, saveSplashTheme); without the key nothing changes.
 *
 * - Android 12+: UiModeManager.setApplicationNightMode keeps the app's
 *   night mode, and the system draws the splash with it from the next
 *   start on ("system": follow the phone again).
 * - Older Android: the window behind the first frame in the chosen page
 *   colour (values/colors.xml, values-night/colors.xml); the system's
 *   own starting window before the app runs cannot follow.
 */
object AppNightMode {
    const val KEY = "flutter.zn_splash_theme"

    private fun stored(context: Context): String? = try {
        context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getString(KEY, null)
    } catch (e: Exception) {
        null
    }

    /** Android 12+: hands [theme] (null: the key is gone) to the system. */
    fun apply(context: Context, theme: String?) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return
        try {
            val manager = context.getSystemService(UiModeManager::class.java) ?: return
            manager.setApplicationNightMode(
                when (theme) {
                    "dark" -> UiModeManager.MODE_NIGHT_YES
                    "light" -> UiModeManager.MODE_NIGHT_NO
                    else -> UiModeManager.MODE_NIGHT_AUTO
                },
            )
        } catch (e: Exception) {
            // Never in the way of the start.
        }
    }

    /** At the start (Android 12+): the stored choice again, harmless when unchanged. */
    fun onStart(context: Context) {
        val theme = stored(context) ?: return
        apply(context, theme)
    }

    /** Before Android 12: the window in the chosen page colour. */
    fun paintWindow(activity: Activity) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) return
        val colour = when (stored(activity)) {
            "dark" -> 0xFF121417.toInt()
            "light" -> 0xFFFAF8F4.toInt()
            else -> return
        }
        try {
            activity.window.setBackgroundDrawable(ColorDrawable(colour))
        } catch (e: Exception) {
            // The theme's colour stays.
        }
    }
}
