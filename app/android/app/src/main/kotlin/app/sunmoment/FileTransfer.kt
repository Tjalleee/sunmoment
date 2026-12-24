package app.sunmoment

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import java.nio.charset.CodingErrorAction

/**
 * "Naar een nieuwe telefoon" (lib/data/phone_move.dart): the user's own
 * settings and log as one file. The file is written to the app's own cache
 * and handed to the share sheet; on the new phone the system's file picker
 * opens it. Nothing is sent anywhere by the app itself.
 */
object FileTransfer {
    const val PICK_REQUEST = 4711

    /** The only kinds of file the app shares. */
    private val MIMES = setOf("application/json", "text/csv", "text/calendar")
    private var pending: MethodChannel.Result? = null
    private var pendingMax = 0

    /**
     * Writes [text] to cache/move/[name] and opens the share sheet with it,
     * as [mime] (the move file JSON; the runs as text/csv, a calendar entry
     * as text/calendar).
     */
    fun share(
        activity: Activity,
        name: String,
        text: String,
        subject: String?,
        mime: String = "application/json",
    ): Boolean {
        // Only a plain file name: nothing can point outside the folder.
        val safe = name.filter { it.isLetterOrDigit() || it == '-' || it == '.' }
            .ifEmpty { "sunmoment.json" }
        // A failed write (a full phone) answers false, as on iOS: an
        // IOException is not caught by the MethodChannel and would stop
        // the app (fixer 94, review r249).
        return try {
            val dir = File(activity.cacheDir, "move")
            dir.mkdirs()
            // Only the newest file stays.
            dir.listFiles()?.forEach { it.delete() }
            val file = File(dir, safe)
            file.writeText(text, Charsets.UTF_8)
            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.files", file)
            val send = Intent(Intent.ACTION_SEND).apply {
                type = if (mime in MIMES) mime else "application/json"
                putExtra(Intent.EXTRA_STREAM, uri)
                if (!subject.isNullOrEmpty()) putExtra(Intent.EXTRA_SUBJECT, subject)
                clipData = ClipData.newRawUri(safe, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            activity.startActivity(Intent.createChooser(send, null))
            true
        } catch (e: Exception) {
            false
        }
    }

    /** Opens the system's file picker; the text comes back in [onResult]. */
    fun pick(activity: Activity, maxBytes: Int, result: MethodChannel.Result) {
        // A picker that is still open: its caller gets nothing.
        pending?.success(null)
        pending = result
        pendingMax = maxBytes
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            // Mail apps and drives name a JSON file in many ways.
            type = "*/*"
        }
        try {
            activity.startActivityForResult(intent, PICK_REQUEST)
        } catch (e: Exception) {
            pending = null
            result.success(null)
        }
    }

    /** From MainActivity.onActivityResult; true when it was the picker's. */
    fun onResult(activity: Activity, requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_REQUEST) return false
        val result = pending ?: return true
        pending = null
        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return true
        }
        val max = pendingMax
        Thread {
            // Open points 16 Nov (cycle 2 round 6, open 2): a file that is
            // too big, cannot be read or is not UTF-8 text answers with the
            // error "unreadable", so the app can say so; cancelling stays
            // null (nothing to say).
            // A-11 H4 (29 Nov 2026): a file larger than [max] answers
            // "tooBig" instead, so the app can say which of the two it is.
            var tooBig = false
            val text = try {
                activity.contentResolver.openInputStream(uri)?.use { input ->
                    val bytes = input.readNBytesCompat(max + 1)
                    if (bytes.size > max) {
                        tooBig = true
                        null
                    } else Charsets.UTF_8.newDecoder()
                        .onMalformedInput(CodingErrorAction.REPORT)
                        .onUnmappableCharacter(CodingErrorAction.REPORT)
                        .decode(ByteBuffer.wrap(bytes))
                        .toString()
                }
            } catch (e: Exception) {
                null
            }
            activity.runOnUiThread {
                if (text != null) result.success(text)
                else result.error(if (tooBig) "tooBig" else "unreadable", null, null)
            }
        }.start()
        return true
    }

    /** Up to [n] bytes (InputStream.readNBytes needs Android 13). */
    private fun java.io.InputStream.readNBytesCompat(n: Int): ByteArray {
        val out = java.io.ByteArrayOutputStream()
        val buf = ByteArray(8192)
        while (out.size() < n) {
            val r = read(buf, 0, minOf(buf.size, n - out.size()))
            if (r < 0) break
            out.write(buf, 0, r)
        }
        return out.toByteArray()
    }
}
