package app.sunmoment.os

import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.io.InputStream
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors
import java.util.zip.GZIPInputStream

/**
 * The app's own HTTP requests, done by Android (HttpURLConnection), so
 * HTTPS is the system's TLS too. The twin of `OsHttp` in
 * ios/Runner/AppDelegate.swift (Dart side: lib/data/os_http.dart): nothing
 * kept on the phone (no cache; Android keeps no cookies for it), gzip
 * undone here.
 *
 * Review R1 (16 Dec 2026): a redirect is followed only when Dart asked for it
 * ("follow"; netLogged never does), only for GET and HEAD, and only to the
 * same https origin (scheme, host, port: [sameOrigin]), at most
 * "maxRedirects" times. Otherwise the 3xx itself is the answer, so a
 * write token or body never goes to another host. Same rule as iOS.
 *
 * Review R2: the answer is read up to "maxBytes" (after gzip is undone, and
 * a Content-Length above it is refused before reading: [readLimited]);
 * past it the connection is closed and Dart gets "tooLarge".
 */
class OsHttp {
    private val pool = Executors.newCachedThreadPool()
    private val main = Handler(Looper.getMainLooper())

    /** The running requests by the id Dart gave them ("cancel"). */
    private val running = ConcurrentHashMap<Int, HttpURLConnection>()

    /** Review R5: ids Dart gave up on (its time-out). A request still waiting
     *  in the pool, or between two redirects, never starts after that, so
     *  a late PUT or DELETE cannot reach the server. */
    private val cancelled = ConcurrentHashMap.newKeySet<Int>()

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "cancel" -> {
                call.argument<Int>("id")?.let { id ->
                    cancelled.add(id)
                    running.remove(id)?.let { c -> pool.execute { c.disconnect() } }
                }
                result.success(null)
            }
            "send" -> send(call, result)
            else -> result.notImplemented()
        }
    }

    fun cancelAll() {
        for (c in running.values) pool.execute { c.disconnect() }
        running.clear()
    }

    private fun send(call: MethodCall, result: MethodChannel.Result) {
        val text = call.argument<String>("url")
        val method = call.argument<String>("method")
        val url = try {
            text?.let { URL(it) }
        } catch (e: Exception) {
            null
        }
        if (url == null || method == null || (url.protocol != "https" && url.protocol != "http")) {
            result.error("args", "send", null)
            return
        }
        val headers = call.argument<Map<String, String>>("headers") ?: emptyMap()
        val body = call.argument<ByteArray>("body")
        val id = call.argument<Int>("id")
        val start: URL = url
        val follow = call.argument<Boolean>("follow") == true &&
            (method == "GET" || method == "HEAD")
        val maxRedirects = call.argument<Int>("maxRedirects") ?: 5
        val maxBytes = (call.argument<Number>("maxBytes")?.toLong() ?: DEFAULT_MAX_BYTES)
            .coerceIn(1L, DEFAULT_MAX_BYTES)
        pool.execute {
            var conn: HttpURLConnection? = null
            val answer: Any = try {
                var at: URL = start
                var hops = 0
                var c: HttpURLConnection
                while (true) {
                    c = at.openConnection() as HttpURLConnection
                    conn = c
                    if (id != null) {
                        running[id] = c
                        // After the put: a "cancel" either finds c or is seen here.
                        if (id in cancelled) throw IOException("cancelled")
                    }
                    c.requestMethod = method
                    c.useCaches = false
                    c.instanceFollowRedirects = false
                    c.connectTimeout = 60_000
                    c.readTimeout = 60_000
                    for ((name, value) in headers) {
                        // The connection sets these itself (and then undoes gzip).
                        if (name.equals("accept-encoding", true) ||
                            name.equals("content-length", true) ||
                            name.equals("host", true)
                        ) continue
                        c.setRequestProperty(name, value)
                    }
                    // P032-2: nothing about the user's languages, as on iOS.
                    if (c.getRequestProperty("Accept-Language") == null) {
                        c.setRequestProperty("Accept-Language", "*")
                    }
                    if (body != null && body.isNotEmpty()) {
                        c.doOutput = true
                        c.setFixedLengthStreamingMode(body.size)
                        c.outputStream.use { it.write(body) }
                    }
                    val code = c.responseCode
                    val next = if (follow && hops < maxRedirects && code in REDIRECTS) {
                        redirectTarget(at, c.getHeaderField("Location"))
                    } else null
                    if (next == null) break
                    hops++
                    c.disconnect()
                    at = next
                }
                val status = c.responseCode
                val said = c.contentLengthLong
                if (said > maxBytes) throw TooLarge()
                val gzip = c.contentEncoding?.contains("gzip", true) == true
                val raw = if (status >= 400) c.errorStream else c.inputStream
                val data = raw?.use {
                    readLimited(if (gzip) GZIPInputStream(it) else it, maxBytes)
                } ?: ByteArray(0)
                val out = HashMap<String, String>()
                for ((name, values) in c.headerFields) {
                    if (name != null) out[name.lowercase()] = values.joinToString(", ")
                }
                if (gzip) {
                    out.remove("content-encoding")
                    out.remove("content-length")
                }
                mapOf("status" to status, "headers" to out, "body" to data)
            } catch (e: TooLarge) {
                Failure("tooLarge", "answer too big")
            } catch (e: Exception) {
                // Only the kind of error, never the address.
                Failure("network", "HttpURLConnection ${e.javaClass.simpleName}")
            } finally {
                if (id != null) {
                    running.remove(id)
                    cancelled.remove(id)
                }
                try {
                    conn?.disconnect()
                } catch (_: Exception) {
                }
            }
            main.post {
                if (answer is Failure) result.error(answer.code, answer.message, null)
                else result.success(answer)
            }
        }
    }

    private class Failure(val code: String, val message: String)

    /** Thrown by [readLimited] past its limit. */
    class TooLarge : IOException("answer too big")

    companion object {
        /** The largest answer any of the app's services may give
         *  (lib/data/net_log.dart, netMaxBytes: 4 MiB). */
        const val DEFAULT_MAX_BYTES = 4L shl 20

        private val REDIRECTS = setOf(301, 302, 303, 307, 308)

        /** The same origin: https on both, the same host and port. */
        fun sameOrigin(a: URL, b: URL): Boolean =
            a.protocol == "https" && b.protocol == "https" &&
                a.host.equals(b.host, ignoreCase = true) &&
                (if (a.port == -1) a.defaultPort else a.port) ==
                (if (b.port == -1) b.defaultPort else b.port)

        /** Where a redirect from [from] to [location] may go, or null when
         *  it may not be followed (another origin, no or a broken address). */
        fun redirectTarget(from: URL, location: String?): URL? {
            if (location.isNullOrEmpty()) return null
            val to = try {
                URL(from, location)
            } catch (e: Exception) {
                return null
            }
            return if (sameOrigin(from, to)) to else null
        }

        /** [input] read whole, but never more than [max] bytes: past it
         *  [TooLarge], before the rest is read. */
        fun readLimited(input: InputStream, max: Long): ByteArray {
            val out = ByteArrayOutputStream()
            val buf = ByteArray(16 * 1024)
            var total = 0L
            while (true) {
                val n = input.read(buf)
                if (n < 0) break
                total += n
                if (total > max) throw TooLarge()
                out.write(buf, 0, n)
            }
            return out.toByteArray()
        }
    }
}
