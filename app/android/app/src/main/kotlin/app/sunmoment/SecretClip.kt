package app.sunmoment

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock

/**
 * P033-1 (2026-11): the pairing code (it holds the household key) leaves
 * the clipboard after [KEEP_MS], the same rule as iOS (AppDelegate.swift,
 * "copySecret": localOnly, 5 minutes). Only while the clipboard still
 * holds the code: something the user copied after it stays.
 *
 * Android 10+ lets an app read the clipboard only while it has focus. When
 * the 5 minutes end with the app in the background, the check waits until
 * the app has focus again (MainActivity.onWindowFocusChanged). If the app
 * process ends before that, the code stays (as before this change).
 */
object SecretClip {
    const val KEEP_MS = 5 * 60 * 1000L

    private val handler = Handler(Looper.getMainLooper())
    private var pending: String? = null
    private var dueAt = 0L

    /** [text] was just put on the clipboard. */
    fun copied(context: Context, text: String) {
        if (text.isEmpty()) return
        pending = text
        dueAt = SystemClock.elapsedRealtime() + KEEP_MS
        handler.removeCallbacksAndMessages(null)
        handler.postDelayed({ check(context, focused = false) }, KEEP_MS)
    }

    /** When due, and each time the app gets focus again. */
    fun check(context: Context, focused: Boolean) {
        val text = pending ?: return
        if (SystemClock.elapsedRealtime() < dueAt) return
        when (holds(context, text, focused)) {
            true -> {
                clear(context)
                pending = null
            }
            false -> pending = null
            null -> Unit // cannot read it now: at the next focus
        }
    }

    /** Clears the clipboard when it holds [text]; true when it did. */
    fun clearIfHolds(context: Context, text: String): Boolean {
        if (text.isEmpty()) return false
        if (holds(context, text, focused = true) != true) return false
        clear(context)
        if (pending == text) pending = null
        return true
    }

    /** Null: the clipboard cannot be read now (in the background). */
    private fun holds(context: Context, text: String, focused: Boolean): Boolean? = try {
        val manager = context.getSystemService(ClipboardManager::class.java)
        val clip = manager?.primaryClip
        if (clip == null || clip.itemCount == 0) {
            if (focused) false else null
        } else {
            clip.getItemAt(0).coerceToText(context)?.toString()?.contains(text) == true
        }
    } catch (e: Exception) {
        null
    }

    private fun clear(context: Context) {
        try {
            val manager = context.getSystemService(ClipboardManager::class.java) ?: return
            if (Build.VERSION.SDK_INT >= 28) {
                manager.clearPrimaryClip()
            } else {
                manager.setPrimaryClip(ClipData.newPlainText("", ""))
            }
        } catch (e: Exception) {
            // Nothing to do: the code stays, as before.
        }
    }
}
