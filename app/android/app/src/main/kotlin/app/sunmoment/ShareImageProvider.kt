package app.sunmoment

import android.content.ContentProvider
import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.MatrixCursor
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.OpenableColumns
import java.io.File

/**
 * Hands one shared picture (the month card, lib/ui/month_share.dart) to the
 * app the user picks in the share sheet, read-only. Without a support
 * library: one file in the app's cache, replaced by the next share. Not
 * exported; the share intent grants read access to this one address.
 */
class ShareImageProvider : ContentProvider() {
    companion object {
        private const val NAME = "sunmoment.png"

        private fun file(context: Context): File =
            File(File(context.cacheDir, "share").apply { mkdirs() }, NAME)

        private fun authority(context: Context) = "${context.packageName}.share"

        /** Writes [png] and returns its content:// address, or null. */
        fun save(context: Context, png: ByteArray): Uri? = try {
            file(context).writeBytes(png)
            Uri.parse("content://${authority(context)}/$NAME")
        } catch (e: Exception) {
            null
        }
    }

    override fun onCreate(): Boolean = true

    override fun getType(uri: Uri): String = "image/png"

    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor? {
        val ctx = context ?: return null
        if (uri.lastPathSegment != NAME || mode != "r") return null
        val f = file(ctx)
        if (!f.exists()) return null
        return ParcelFileDescriptor.open(f, ParcelFileDescriptor.MODE_READ_ONLY)
    }

    /** Name and size, as receiving apps ask for them. */
    override fun query(
        uri: Uri,
        projection: Array<out String>?,
        selection: String?,
        selectionArgs: Array<out String>?,
        sortOrder: String?,
    ): Cursor? {
        val ctx = context ?: return null
        if (uri.lastPathSegment != NAME) return null
        val f = file(ctx)
        val columns = projection ?: arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE)
        val values = columns.map {
            when (it) {
                OpenableColumns.DISPLAY_NAME -> NAME
                OpenableColumns.SIZE -> f.length()
                else -> null
            }
        }
        return MatrixCursor(columns, 1).apply { addRow(values) }
    }

    override fun insert(uri: Uri, values: ContentValues?): Uri? = null

    override fun delete(uri: Uri, selection: String?, selectionArgs: Array<out String>?): Int = 0

    override fun update(
        uri: Uri,
        values: ContentValues?,
        selection: String?,
        selectionArgs: Array<out String>?,
    ): Int = 0
}
