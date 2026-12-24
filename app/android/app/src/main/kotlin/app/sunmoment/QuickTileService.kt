package app.sunmoment

import android.app.PendingIntent
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService
import androidx.annotation.RequiresApi

/**
 * V3 (internal notes): the tile
 * "Wanneer aan?" in Android's Quick Settings (swipe down from the top).
 * It shows today's best moment under its label, read from the texts the
 * home-screen widget already gets (SunMomentWidgetViews.read, written by
 * widget_sync.dart), and a tap opens the app on that day. There only when
 * the user adds it; no message, no question, nothing in the background:
 * the text is read each time the panel opens (onStartListening).
 *
 * Off by default in the manifest; the Dart flag kQuickTile switches the
 * component on or off at each start (SystemChannel "quickTile").
 */
@RequiresApi(Build.VERSION_CODES.N)
class QuickTileService : TileService() {

    override fun onStartListening() {
        super.onStartListening()
        val tile = qsTile ?: return
        val text = QuickTileText.of(SunMomentWidgetViews.read(this))
        // P048-0: in the app language, as the line under it.
        val label = QuickTileText.label(
            getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                .getString("flutter.zn_tile_label", null),
            getString(R.string.quick_tile_label),
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            tile.label = label
            tile.subtitle = text.line
        } else {
            // No second line before Android 10: the moment is the label.
            tile.label = text.line.ifEmpty { label }
        }
        // Read out in full ("Wanneer aan?, Vandaag zonnig · 10:00–15:00. …");
        // the state says the moment instead of "on" / "off".
        tile.contentDescription = "$label, ${text.spoken}"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            tile.stateDescription = text.spoken
        }
        tile.state = if (text.hasPlan) Tile.STATE_ACTIVE else Tile.STATE_INACTIVE
        tile.updateTile()
    }

    override fun onClick() {
        super.onClick()
        val text = QuickTileText.of(SunMomentWidgetViews.read(this))
        // As the app icon's shortcuts: Today, or tomorrow the evening
        // before (MainActivity.takeAction, today.dart _takeLaunchAction).
        val intent = Intent(this, MainActivity::class.java)
            .setAction(Intent.ACTION_VIEW)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            .putExtra(ShortcutSync.EXTRA, text.action)
            .putExtra(ShortcutSync.SECRET, ShortcutSync.secret(this))
        val open = Runnable { openApp(intent) }
        if (isLocked) unlockAndRun(open) else open.run()
    }

    private fun openApp(intent: Intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            // Android 14+: only a PendingIntent may be started from a tile.
            startActivityAndCollapse(
                PendingIntent.getActivity(
                    this, REQUEST_OPEN, intent,
                    PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
                ),
            )
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }

    companion object {
        private const val REQUEST_OPEN = 0x7173

        /**
         * The Dart flag kQuickTile: the tile is offered (on) or not.
         * Turning it off removes a tile the user had added.
         */
        fun setEnabled(context: Context, on: Boolean) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
            val component = ComponentName(context, QuickTileService::class.java)
            val want = if (on) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
            } else {
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
            }
            val pm = context.packageManager
            if (pm.getComponentEnabledSetting(component) != want) {
                pm.setComponentEnabledSetting(component, want, PackageManager.DONT_KILL_APP)
            }
        }

        /**
         * The widget's texts changed (SunMomentWidgetProvider.refreshAll).
         * P048-3 (open findings, 30 Nov 2026): requestListeningState only
         * works for a tile with META_DATA_ACTIVE_TILE, which this tile is
         * not (it reads its texts in onStartListening, each time the
         * panel opens), so this call usually does nothing: the new texts
         * show the next time the panel opens.
         */
        fun requestUpdate(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
            try {
                requestListeningState(context, ComponentName(context, QuickTileService::class.java))
            } catch (e: Exception) {
                // Disabled component, or not allowed right now: the panel
                // reads the texts anyway the next time it opens.
            }
        }
    }
}
