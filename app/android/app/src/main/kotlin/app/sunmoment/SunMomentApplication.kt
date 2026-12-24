package app.sunmoment

import android.app.Application
import android.content.Context
import android.content.SharedPreferences

/**
 * Redraws the home-screen widget when a background isolate (the morning
 * task, a tap on "… aangezet" in a message) changed its texts. Such an
 * isolate has no "app.sunmoment/widget" channel; it writes a stamp in the
 * shared_preferences file instead (widget_sync.dart, widgetRedrawKey), and
 * this listener in the app's process sees it.
 */
class SunMomentApplication : Application() {
    // Android keeps listeners weakly: hold it here.
    private val redraw = SharedPreferences.OnSharedPreferenceChangeListener { prefs, key ->
        if (key == "flutter.zn_redraw") SunMomentWidgetProvider.refreshAll(this)
        // Group K (angle 106): the app's theme for the splash (AppNightMode.kt).
        if (key == AppNightMode.KEY) AppNightMode.apply(this, prefs.getString(key, null))
        // A-10: a step of the background backup (FolderBackup.onRequest).
        if (key == FolderBackup.REQUEST_KEY) FolderBackup.onRequest(this, prefs)
    }

    override fun onCreate() {
        super.onCreate()
        // A crash leaves a short marker for the next start (CrashMarker.kt).
        CrashMarker.install(this)
        AppNightMode.onStart(this)
        getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .registerOnSharedPreferenceChangeListener(redraw)
    }
}
