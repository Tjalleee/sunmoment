package app.sunmoment.os

import kotlin.test.Test
import kotlin.test.assertContentEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull

/** The vectors of app/test/sync_crypto_test.dart and
 *  ios/RunnerTests/RunnerTests.swift: the same bytes on every phone. */
class OsCryptoTest {
    private fun unhex(s: String) =
        ByteArray(s.length / 2) { s.substring(it * 2, it * 2 + 2).toInt(16).toByte() }

    private val key = unhex("000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f")
    private val nonce = unhex("a0a1a2a3a4a5a6a7a8a9aaab")
    private val aadText =
        "sunmoment-sync-v1|00112233445566778899aabbccddeeff|ffeeddccbbaa99887766554433221100"
    private val aad = aadText.toByteArray()
    private val writeMessage =
        "sunmoment-write-v1|00112233445566778899aabbccddeeff|ffeeddccbbaa99887766554433221100"
    private val plain = unhex(
        "7b2276223a312c226174223a313739343532383030303030302c2272" +
            "756e73223a5b22323032362d31312d31337c7761736d616368696e65225d2c226e6161" +
            "6d223a225a6fc3ab20e29880227d"
    )
    private val sealedV = unhex(
        "a0a1a2a3a4a5a6a7a8a9aaab9d3a0a0f7ffa2e9d0311a5e9364df9ea459e" +
            "6120a287725cac2204f40ac50623e82d65cd9f1065106ead29f93a06f4983476272b0a" +
            "b9741b6303277cca11e4dd9686a7355f664fc0167a7f3af2e95acb886186298214030c" +
            "f42089b402"
    )
    private val sealedEmpty = unhex("a0a1a2a3a4a5a6a7a8a9aaab5c699625af4b93a0f8220a2a6119c5d0")
    private val hmac = unhex("9ace8dc8beddab6ecdd382bfc7bc321487dff6897a6e91ac8e88ab1a12af924c")
    private val sha = unhex("2d76fa306caf64b19126e58334fc1d082da0386d5874a58f7abdd5f9892e1ddc")

    @Test
    fun sealAndOpenGiveTheVectors() {
        assertContentEquals(sealedV, OsCrypto.seal(key, nonce, plain, aad))
        assertContentEquals(sealedEmpty, OsCrypto.seal(key, nonce, ByteArray(0), ByteArray(0)))
        assertContentEquals(plain, OsCrypto.open(key, sealedV, aad))
        assertContentEquals(ByteArray(0), OsCrypto.open(key, sealedEmpty, ByteArray(0)))
    }

    @Test
    fun notAuthenticIsNull() {
        assertNull(OsCrypto.open(key, sealedV, "$aadText!".toByteArray()))
        for (at in listOf(0, 12, sealedV.size - 1)) {
            val changed = sealedV.copyOf().also { it[at] = (it[at].toInt() xor 0x80).toByte() }
            assertNull(OsCrypto.open(key, changed, aad), "byte $at changed")
        }
        assertNull(OsCrypto.open(key, sealedV.copyOf(27), aad))
        val other = key.copyOf().also { it[0] = 1 }
        assertNull(OsCrypto.open(other, sealedV, aad))
    }

    @Test
    fun hmacAndHash() {
        assertContentEquals(
            hmac, OsCrypto.hmacSha256(key, writeMessage.toByteArray())
        )
        assertContentEquals(sha, OsCrypto.sha256(plain))
    }

    // SAFE-PAIR: P-256 ECDH, the vectors of RunnerTests.swift (OpenSSL).
    private val privA = unhex("c88f01f510d9ac3f70a292daa2316de544e9aab8afe84049c62a9c57862d1433")
    private val pubA = unhex(
        "04dad0b65394221cf9b051e1feca5787d098dfe637fc90b9ef945d0c3772581180" +
            "5271a0461cdb8252d61f1c456fa3e59ab1f45b33accf5f58389e0577b8990bb3"
    )
    private val privB = unhex("0a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20212223242526272829")
    private val pubB = unhex(
        "0424ac923b7211ddd1da58d1a1bac605dc9060b4da5542c8432f1bd42c45953271" +
            "6a81b1e71d07038e36f4100fb1d7bc5a0e5df22cbb25cc98c0791c04d3c5ac86"
    )
    private val shared = unhex("2ad26671ca5433abe013c2af1ef52c4362a8ba3b47c697b08804b3608c52e6b9")

    @Test
    fun ecdhP256() {
        assertContentEquals(shared, OsCrypto.ecdh(privA, pubB))
        assertContentEquals(shared, OsCrypto.ecdh(privB, pubA))
        val bad = pubB.copyOf().also { it[64] = (it[64].toInt() xor 1).toByte() }
        assertNull(OsCrypto.ecdh(privA, bad))
        val (priv, pub) = OsCrypto.ecdhKeyPair()
        assertContentEquals(OsCrypto.ecdh(priv, pubA), OsCrypto.ecdh(privA, pub))
    }

    @Test
    fun randomNonceAndLimits() {
        val a = OsCrypto.seal(key, null, plain, aad)!!
        val b = OsCrypto.seal(key, null, plain, aad)!!
        assertFalse(a.contentEquals(b))
        assertContentEquals(plain, OsCrypto.open(key, a, aad))
        assertNull(OsCrypto.seal(ByteArray(16), null, plain, aad))
        assertNull(OsCrypto.seal(key, ByteArray(8), plain, aad))
        assertNull(OsCrypto.random(0))
        assertNull(OsCrypto.random(1025))
    }
}
