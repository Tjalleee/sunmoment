package app.sunmoment

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import org.json.JSONArray
import org.json.JSONObject

/**
 * "Automatische back-up" (lib/data/auto_backup.dart): the user picks a
 * folder once with the system's folder picker (Storage Access Framework,
 * no storage permission); the app keeps its access to that one folder and
 * writes the move file there. It only ever writes, lists and deletes files
 * named sunmoment-backup-YYYY-MM-DD.json in that folder, and writes the
 * copy sunmoment-voor-overzetten-YYYY-MM-DD.json made just before a file
 * is read in (never deleted). It reads back only those two kinds of file,
 * right after writing one (vertrouwen1 N5). Nothing is sent anywhere by
 * the app itself.
 */
object FolderBackup {
    const val PICK_REQUEST = 4712
    private val NAME = Regex("^sunmoment-backup-\\d{4}-\\d{2}-\\d{2}\\.json$")

    /** The copy before "Bestand openen" (AutoBackup.copyBeforeImport):
     * written and read back, never deleted. */
    private val BEFORE_IMPORT =
        Regex("^sunmoment-voor-overzetten-\\d{4}-\\d{2}-\\d{2}\\.json$")

    /** The largest file read back: the move file's own limit
     * (phoneMoveMaxBytes in lib/data/phone_move.dart). */
    private const val MAX_READ_BYTES = 2 * 1024 * 1024
    private const val FLAGS =
        Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION
    private var pending: MethodChannel.Result? = null
    private val main = Handler(Looper.getMainLooper())

    fun register(activity: Activity, messenger: BinaryMessenger) {
        val context = activity.applicationContext
        MethodChannel(messenger, "app.sunmoment/backup").setMethodCallHandler { call, result ->
            val folder = call.argument<String>("folder")?.let { Uri.parse(it) }
            when (call.method) {
                "pickFolder" -> pick(activity, result)
                "release" -> {
                    try {
                        if (folder != null) context.contentResolver.releasePersistableUriPermission(folder, FLAGS)
                    } catch (_: Exception) {
                    }
                    result.success(true)
                }
                "list" -> io(result) { folder?.let { list(context, it)?.map { e -> e.first } } }
                "write" -> {
                    val name = call.argument<String>("name") ?: ""
                    val text = call.argument<String>("text") ?: ""
                    io(result) { if (folder == null) "access" else write(context, folder, name, text) }
                }
                "delete" -> {
                    val name = call.argument<String>("name") ?: ""
                    io(result) { folder != null && delete(context, folder, name) }
                }
                "read" -> {
                    val name = call.argument<String>("name") ?: ""
                    io(result) { folder?.let { read(context, it, name) } }
                }
                else -> result.notImplemented()
            }
        }
    }

    /** A-10 (kBackgroundBackup in lib/config.dart): the background task's
     * isolate has no "app.sunmoment/backup" channel (it is registered in
     * the activity). It puts one question in the shared_preferences file
     * instead (lib/data/auto_backup.dart PrefsBackupFolder);
     * SunMomentApplication hands it here, and the answer goes back the
     * same way. The same four steps as the channel, with the same name
     * checks; never the picker. */
    const val REQUEST_KEY = "flutter.auto_backup_request_v1"
    private const val ANSWER_KEY = "flutter.auto_backup_answer_v1"

    /** Review R3 (16 Dec 2026): one step at a time, on one thread, instead
     * of a new thread per step. */
    private val steps = Executors.newSingleThreadExecutor()

    /** Whether the step [id] (until [until], epoch ms; 0: no end) is still
     * the one Dart waits for: Dart takes the question away when it stops
     * waiting (time-out or end of the run). */
    internal fun stillAsked(prefs: SharedPreferences, id: String, until: Long, nowMs: Long): Boolean {
        if (until > 0 && nowMs > until) return false
        val now = prefs.getString(REQUEST_KEY, null) ?: return false
        return try {
            JSONObject(now).optString("id") == id
        } catch (_: Exception) {
            false
        }
    }

    fun onRequest(context: Context, prefs: SharedPreferences) {
        val raw = prefs.getString(REQUEST_KEY, null) ?: return
        steps.execute {
            val answer = JSONObject()
            try {
                val j = JSONObject(raw)
                val id = j.optString("id")
                val until = j.optLong("until", 0L)
                // Review R3: a step Dart no longer waits for (it timed out, or
                // the run ended) never starts afterwards: no late write or
                // delete. A step already writing ends as "outcome unknown"
                // for Dart, which reads the folder again on the next run.
                if (!stillAsked(prefs, id, until, System.currentTimeMillis())) return@execute
                answer.put("id", id)
                val folder = j.optString("folder").takeIf { it.isNotEmpty() }?.let { Uri.parse(it) }
                val name = j.optString("name")
                val value: Any? = when (j.optString("method")) {
                    "list" -> folder?.let { list(context, it)?.map { e -> e.first } }?.let { JSONArray(it) }
                    "write" -> if (folder == null) "access" else write(context, folder, name, j.optString("text"))
                    "delete" -> folder != null && delete(context, folder, name)
                    "read" -> folder?.let { read(context, it, name) }
                    else -> null
                }
                answer.put("value", value ?: JSONObject.NULL)
            } catch (_: Exception) {
                // No value: the Dart side counts the step as failed.
            }
            prefs.edit().putString(ANSWER_KEY, answer.toString()).apply()
        }
    }

    /** Off the main thread; the answer on it. */
    private fun io(result: MethodChannel.Result, work: () -> Any?) {
        Thread {
            val v = try {
                work()
            } catch (_: Exception) {
                null
            }
            main.post { result.success(v) }
        }.start()
    }

    private fun pick(activity: Activity, result: MethodChannel.Result) {
        pending?.success(null)
        pending = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(FLAGS or Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            // Fixer 56: the privacy statement says "a folder on your
            // phone": ask the picker for folders on this device only, not
            // those of cloud apps (Intent.EXTRA_LOCAL_ONLY, a hint).
            putExtra(Intent.EXTRA_LOCAL_ONLY, true)
        }
        try {
            activity.startActivityForResult(intent, PICK_REQUEST)
        } catch (_: Exception) {
            pending = null
            result.success(null)
        }
    }

    /** From MainActivity.onActivityResult; true when it was the picker's. */
    fun onResult(activity: Activity, requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_REQUEST) return false
        val result = pending ?: return true
        pending = null
        val tree = data?.data
        if (resultCode != Activity.RESULT_OK || tree == null) {
            result.success(null)
            return true
        }
        try {
            activity.contentResolver.takePersistableUriPermission(tree, FLAGS)
        } catch (_: Exception) {
            // A folder the app cannot keep: as if nothing was picked.
            result.success(null)
            return true
        }
        val name = try {
            val doc = DocumentsContract.buildDocumentUriUsingTree(
                tree, DocumentsContract.getTreeDocumentId(tree))
            activity.contentResolver.query(
                doc, arrayOf(DocumentsContract.Document.COLUMN_DISPLAY_NAME), null, null, null,
            )?.use { if (it.moveToFirst()) it.getString(0) else null }
        } catch (_: Exception) {
            null
        }
        result.success(mapOf("uri" to tree.toString(), "name" to (name ?: "")))
        return true
    }

    /** Whether the app still holds write access to [tree]. */
    private fun allowed(context: Context, tree: Uri) =
        context.contentResolver.persistedUriPermissions.any {
            it.uri == tree && it.isWritePermission
        }

    /** The folder's files as (name, document id); null without access. */
    private fun list(context: Context, tree: Uri): List<Pair<String, String>>? {
        if (!allowed(context, tree)) return null
        return try {
            val children = DocumentsContract.buildChildDocumentsUriUsingTree(
                tree, DocumentsContract.getTreeDocumentId(tree))
            val out = mutableListOf<Pair<String, String>>()
            context.contentResolver.query(
                children,
                arrayOf(
                    DocumentsContract.Document.COLUMN_DISPLAY_NAME,
                    DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                ),
                null, null, null,
            )?.use { c ->
                while (c.moveToNext()) {
                    val n = c.getString(0) ?: continue
                    val id = c.getString(1) ?: continue
                    out.add(n to id)
                }
            } ?: return null
            out
        } catch (_: Exception) {
            null
        }
    }

    /** "ok", "access" (no folder or no access) or "failed". */
    private fun write(context: Context, tree: Uri, name: String, text: String): String {
        if (!NAME.matches(name) && !BEFORE_IMPORT.matches(name)) return "failed"
        val files = list(context, tree) ?: return "access"
        // A file made here that could not be filled goes again: an empty or
        // half file would stand there as today's back-up.
        var made: Uri? = null
        fun dropMade() {
            try {
                made?.let { DocumentsContract.deleteDocument(context.contentResolver, it) }
            } catch (_: Exception) {
            }
        }
        // A second copy on one day replaces that day's file. "wt" empties it
        // first: when the new text then does not fit (a full phone), the
        // earlier one is put back, or the good copy would be gone.
        val before = read(context, tree, name)
        fun putBack() {
            if (before == null) return
            try {
                val id = files.firstOrNull { it.first == name }?.second ?: return
                context.contentResolver.openOutputStream(
                    DocumentsContract.buildDocumentUriUsingTree(tree, id), "wt",
                )?.use { it.write(before.toByteArray(Charsets.UTF_8)) }
            } catch (_: Exception) {
            }
        }
        return try {
            val existing = files.firstOrNull { it.first == name }?.second
            val doc = if (existing != null) {
                DocumentsContract.buildDocumentUriUsingTree(tree, existing)
            } else {
                val parent = DocumentsContract.buildDocumentUriUsingTree(
                    tree, DocumentsContract.getTreeDocumentId(tree))
                DocumentsContract.createDocument(
                    context.contentResolver, parent, "application/json", name,
                )?.also { made = it } ?: return "failed"
            }
            // "wt": the whole file is replaced.
            context.contentResolver.openOutputStream(doc, "wt")?.use {
                it.write(text.toByteArray(Charsets.UTF_8))
            } ?: run {
                dropMade()
                return "failed"
            }
            "ok"
        } catch (_: SecurityException) {
            dropMade()
            "access"
        } catch (_: java.io.FileNotFoundException) {
            dropMade()
            "access"
        } catch (_: Exception) {
            dropMade()
            putBack()
            "failed"
        }
    }

    /** The text of [name] (a backup or the copy before a file is read in),
     * read without changing it; null when it cannot be read or is larger
     * than [MAX_READ_BYTES]. */
    private fun read(context: Context, tree: Uri, name: String): String? {
        if (!NAME.matches(name) && !BEFORE_IMPORT.matches(name)) return null
        val id = list(context, tree)?.firstOrNull { it.first == name }?.second ?: return null
        return try {
            context.contentResolver.openInputStream(
                DocumentsContract.buildDocumentUriUsingTree(tree, id),
            )?.use { input ->
                val out = java.io.ByteArrayOutputStream()
                val buffer = ByteArray(64 * 1024)
                while (true) {
                    val n = input.read(buffer)
                    if (n < 0) break
                    out.write(buffer, 0, n)
                    if (out.size() > MAX_READ_BYTES) return null
                }
                String(out.toByteArray(), Charsets.UTF_8)
            }
        } catch (_: Exception) {
            null
        }
    }

    /** Deletes [name] when it is one of the app's backup files. */
    private fun delete(context: Context, tree: Uri, name: String): Boolean {
        if (!NAME.matches(name)) return false
        val id = list(context, tree)?.firstOrNull { it.first == name }?.second ?: return false
        return try {
            DocumentsContract.deleteDocument(
                context.contentResolver, DocumentsContract.buildDocumentUriUsingTree(tree, id))
        } catch (_: Exception) {
            false
        }
    }
}
