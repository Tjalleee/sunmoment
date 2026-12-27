package app.sunmoment

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import android.os.Build
import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        /**
         * What a shortcut on the app icon asked for (ShortcutSync.EXTRA),
         * until Dart takes it ("takeLaunchAction" on app.sunmoment/system).
         */
        var pendingAction: String? = null
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // A recreated activity carries its old intent: never act twice.
        if (savedInstanceState == null) takeAction(intent)
        super.onCreate(savedInstanceState)
        // Edge to edge on every Android version, as Android 15+ does by
        // default for apps that target SDK 35: transparent system bars,
        // drawn into the camera cutout (FlutterActivity's own grey veil
        // behind the status bar goes). FlutterActivity is no
        // ComponentActivity, so androidx.core's window variant of
        // enableEdgeToEdge() (core 1.17). Flutter passes the bars' insets
        // to the screens (Scaffold, SafeArea, lib/ui/system_bars.dart), so
        // nothing hides behind the bars. After super.onCreate, which
        // switches to NormalTheme and paints that grey veil.
        WindowCompat.enableEdgeToEdge(window)
        // 24-12-2026 (Play warning "rand tot rand" on 1.0.33): no own call
        // of the deprecated Window.setNavigationBarColor any more. Before
        // Android 8 the navigation buttons are always white; the veil
        // behind them is now painted by Flutter (lib/ui/system_bars.dart,
        // NavigationScrim). The calls that remain sit in androidx.core
        // (enableEdgeToEdge) and Flutter's embedding, both behind
        // SDK checks or without effect on Android 15+ (internal notes).
        // Group K (angle 106): before Android 12, the window behind the
        // first frame in the app's own theme (AppNightMode.kt).
        AppNightMode.paintWindow(this)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        takeAction(intent)
    }

    @Deprecated("The file picker of FileTransfer.kt uses the classic result")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (FileTransfer.onResult(this, requestCode, resultCode, data)) return
        if (FolderBackup.onResult(this, requestCode, resultCode, data)) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        // P033-1: a pairing code whose 5 minutes ended while the app was
        // in the background leaves the clipboard now (SecretClip.kt).
        if (hasFocus) SecretClip.check(applicationContext, focused = true)
    }

    override fun onPause() {
        super.onPause()
        // Leaving the app: the shortcuts match this moment for the next
        // long press on the icon.
        ShortcutSync.update(applicationContext)
    }

    private fun takeAction(intent: Intent?) {
        val action = intent?.getStringExtra(ShortcutSync.EXTRA) ?: return
        // Opened again from the list of recent apps after Back: Android then
        // gives the task's first intent once more, with its extras. The tap
        // it was is long done: no second share sheet, no run logged again
        // (the notification plugin looks at the same flag).
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) return
        // Logic cycle 2, round 7: only the app's own shortcuts (they carry
        // this install's secret); another app opening this exported
        // activity with the extra only opens the app.
        val own = ShortcutSync.carriesSecret(applicationContext, intent)
        intent.removeExtra(ShortcutSync.EXTRA)
        intent.removeExtra(ShortcutSync.SECRET)
        if (own) pendingAction = action
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SystemChannel.register(this, flutterEngine.dartExecutor.binaryMessenger)
        // "Automatische back-up" (FolderBackup.kt): the folder the user chose.
        FolderBackup.register(this, flutterEngine.dartExecutor.binaryMessenger)
        // The household key in the Android Keystore (kAndroidKeystoreVault).
        KeystoreVault.register(this, flutterEngine.dartExecutor.binaryMessenger)
        // The store's age signal; an empty function while kAgeSignal
        // (lib/config.dart) is off (src/ageSignal/off).
        AgeSignalChannel.register(this, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.sunmoment/widget")
            .setMethodCallHandler { call, result ->
                val manager = AppWidgetManager.getInstance(applicationContext)
                val provider = ComponentName(applicationContext, SunMomentWidgetProvider::class.java)
                when (call.method) {
                    "update" -> {
                        SunMomentWidgetProvider.refreshAll(applicationContext)
                        result.success(null)
                    }
                    "status" -> result.success(
                        when {
                            manager.getAppWidgetIds(provider).isNotEmpty() -> "placed"
                            Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                                manager.isRequestPinAppWidgetSupported -> "available"
                            else -> "unsupported"
                        },
                    )
                    "pin" -> result.success(
                        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            manager.isRequestPinAppWidgetSupported &&
                            manager.requestPinAppWidget(provider, null, null),
                    )
                    else -> result.notImplemented()
                }
            }
    }
}
