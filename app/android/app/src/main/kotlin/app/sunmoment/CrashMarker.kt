package app.sunmoment

import android.content.Context
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * A crash of the Android side, remembered for the next start (review 4,
 * nr. 3). The handler writes one short line to a file in the app's own
 * storage: the time (UTC, minutes), the kind of exception and the first
 * place in the app's own code ("2026-11-08T05:31Z android.crash
 * IllegalStateException @ SunMomentWidgetViews.render"). No message text
 * (it can hold anything), no line numbers. Dart takes the line once
 * (SystemChannel "takeCrashMarker") and puts it in the error log, which
 * only leaves the phone in a feedback message the user sends
 * (lib/feedback/crash_report.dart). Android's own crash handling (and
 * Play's Android vitals) go on as before.
 */
object CrashMarker {
    private const val FILE = "crash_marker.txt"

    fun install(context: Context) {
        val app = context.applicationContext
        val previous = Thread.getDefaultUncaughtExceptionHandler()
        Thread.setDefaultUncaughtExceptionHandler { thread, e ->
            try {
                File(app.filesDir, FILE).writeText(line(e, Date()))
            } catch (_: Throwable) {
                // Never stand in the way of the crash itself.
            }
            previous?.uncaughtException(thread, e)
        }
    }

    /** The marker, removed: null when there is none. */
    fun take(context: Context): String? {
        val f = File(context.filesDir, FILE)
        if (!f.exists()) return null
        return try {
            f.readText().take(200)
        } catch (_: Exception) {
            null
        } finally {
            f.delete()
        }
    }

    internal fun line(e: Throwable, now: Date): String {
        val time = SimpleDateFormat("yyyy-MM-dd'T'HH:mm", Locale.US)
            .apply { timeZone = TimeZone.getTimeZone("UTC") }
            .format(now)
        val root = generateSequence(e) { it.cause }.take(5).last()
        val frames = (e.stackTrace.asSequence() + root.stackTrace.asSequence())
        val own = frames.firstOrNull { it.className.startsWith("app.sunmoment") }
            ?: e.stackTrace.firstOrNull()
        val at = own?.let { " @ ${it.className.substringAfterLast('.')}.${it.methodName}" } ?: ""
        val kind = if (root === e) e.javaClass.simpleName
            else "${e.javaClass.simpleName} < ${root.javaClass.simpleName}"
        return "${time}Z android.crash $kind$at"
    }
}
