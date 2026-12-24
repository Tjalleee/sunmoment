package app.sunmoment.os

import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.net.URL
import java.util.zip.GZIPInputStream
import java.util.zip.GZIPOutputStream
import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNull
import kotlin.test.assertTrue

/** Review R1/R2: the same rules as ios/RunnerTests/RunnerTests.swift. */
class OsHttpTest {
    private val from = URL("https://sync.example.org/v1/abc")

    @Test
    fun redirectOnlyToTheSameOrigin() {
        // toString: URL.equals would ask DNS.
        assertEquals(
            "https://sync.example.org/v2/abc",
            OsHttp.redirectTarget(from, "/v2/abc").toString()
        )
        assertEquals(
            "https://SYNC.example.org:443/x",
            OsHttp.redirectTarget(from, "https://SYNC.example.org:443/x").toString()
        )
        assertNull(OsHttp.redirectTarget(from, "https://evil.example.net/v1/abc"))
        assertNull(OsHttp.redirectTarget(from, "http://sync.example.org/v1/abc"))
        assertNull(OsHttp.redirectTarget(from, "https://sync.example.org:8443/v1/abc"))
        assertNull(OsHttp.redirectTarget(from, null))
        assertNull(OsHttp.redirectTarget(from, ""))
    }

    @Test
    fun readLimitedStopsPastTheLimit() {
        val small = ByteArray(1000) { 7 }
        assertContentEquals(small, OsHttp.readLimited(ByteArrayInputStream(small), 1000))
        assertFailsWith<OsHttp.TooLarge> {
            OsHttp.readLimited(ByteArrayInputStream(ByteArray(1001)), 1000)
        }
    }

    @Test
    fun aGzipBombStopsAtTheLimitAfterUnpacking() {
        // 8 MiB of zeros packs into a few kB; unpacked it is past 4 MiB.
        val packed = ByteArrayOutputStream().also { b ->
            GZIPOutputStream(b).use { it.write(ByteArray(8 shl 20)) }
        }.toByteArray()
        assertTrue(packed.size < 64 * 1024)
        assertFailsWith<OsHttp.TooLarge> {
            OsHttp.readLimited(
                GZIPInputStream(ByteArrayInputStream(packed)), OsHttp.DEFAULT_MAX_BYTES
            )
        }
    }
}
