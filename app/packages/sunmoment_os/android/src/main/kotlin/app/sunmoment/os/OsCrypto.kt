package app.sunmoment.os

import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.math.BigInteger
import java.security.GeneralSecurityException
import java.security.KeyFactory
import java.security.KeyPairGenerator
import java.security.MessageDigest
import java.security.SecureRandom
import java.security.interfaces.ECPrivateKey
import java.security.interfaces.ECPublicKey
import java.security.spec.ECGenParameterSpec
import java.security.spec.ECParameterSpec
import java.security.spec.ECPoint
import java.security.spec.ECPrivateKeySpec
import java.security.spec.ECPublicKeySpec
import javax.crypto.Cipher
import javax.crypto.KeyAgreement
import javax.crypto.Mac
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec

/**
 * The household sync's cryptographic steps, done by Android itself
 * (javax.crypto, java.security). The twin of `SyncCrypto` in
 * ios/Runner/AppDelegate.swift, with the same messages and bytes:
 *  - seal: AES-256-GCM, answer `nonce (12) | ciphertext | tag (16)`;
 *  - open: the same layout in; null when it is not authentic;
 *  - hmacSha256, sha256: 32 bytes;
 *  - random: bytes from SecureRandom;
 *  - ecdhKeyPair, ecdh: P-256 (secp256r1, KeyAgreement "ECDH", there
 *    since API 11; X25519 only from API 33), the secret is the 32-byte X
 *    coordinate, as CryptoKit's SharedSecret.
 * The Ed25519 check of the rule list is not here: it encrypts nothing, and
 * the Dart side does it (lib/sync/crypto.dart, AndroidSyncCrypto).
 */
object OsCrypto {
    const val NONCE = 12
    const val TAG_BITS = 128
    private val rng = SecureRandom()

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        fun bytes(name: String): ByteArray? = call.argument<ByteArray>(name)
        fun bad() = result.error("args", call.method, null)
        try {
            when (call.method) {
                "seal" -> {
                    val key = bytes("key")
                    val plaintext = bytes("plaintext")
                    val aad = bytes("aad")
                    val out = if (key == null || plaintext == null || aad == null) null
                    else seal(key, bytes("nonce"), plaintext, aad)
                    if (out == null) bad() else result.success(out)
                }
                "open" -> {
                    val key = bytes("key")
                    val sealed = bytes("sealed")
                    val aad = bytes("aad")
                    if (key == null || key.size != 32 || sealed == null || aad == null) bad()
                    // null: not authentic (wrong key or household, changed, too short).
                    else result.success(open(key, sealed, aad))
                }
                "hmacSha256" -> {
                    val key = bytes("key")
                    val data = bytes("data")
                    if (key == null || data == null) bad() else result.success(hmacSha256(key, data))
                }
                "sha256" -> {
                    val data = bytes("data")
                    if (data == null) bad() else result.success(sha256(data))
                }
                "nfc" -> {
                    // Back-up koppelsleutels (lib/data/backup_secrets.dart):
                    // the passphrase in Unicode NFC before its key is
                    // derived. Encrypts nothing.
                    val text = call.argument<String>("text")
                    if (text == null) bad()
                    else result.success(java.text.Normalizer.normalize(text, java.text.Normalizer.Form.NFC))
                }
                "random" -> {
                    val count = call.argument<Int>("count")
                    val out = count?.let { random(it) }
                    if (out == null) bad() else result.success(out)
                }
                "ecdhKeyPair" -> {
                    // SAFE-PAIR (lib/sync/invite.dart): one key pair per pairing.
                    val (priv, pub) = ecdhKeyPair()
                    result.success(mapOf("private" to priv, "public" to pub))
                }
                "ecdh" -> {
                    val priv = bytes("private")
                    val pub = bytes("public")
                    // null: the peer's key is not a point of P-256.
                    if (priv == null || pub == null) bad() else result.success(ecdh(priv, pub))
                }
                else -> result.notImplemented()
            }
        } catch (e: Exception) {
            // Only the kind of error: never a key or a text.
            result.error("crypto", "${call.method}: ${e.javaClass.simpleName}", null)
        }
    }

    /** `nonce | ciphertext | tag`. Without [nonce] a new random one.
     *  null: a key that is not 32 bytes or a nonce that is not 12. */
    fun seal(key: ByteArray, nonce: ByteArray?, plaintext: ByteArray, aad: ByteArray): ByteArray? {
        if (key.size != 32 || (nonce != null && nonce.size != NONCE)) return null
        val n = nonce ?: random(NONCE)!!
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, SecretKeySpec(key, "AES"), GCMParameterSpec(TAG_BITS, n))
        c.updateAAD(aad)
        return n + c.doFinal(plaintext)
    }

    fun open(key: ByteArray, sealed: ByteArray, aad: ByteArray): ByteArray? {
        if (key.size != 32 || sealed.size < NONCE + TAG_BITS / 8) return null
        return try {
            val c = Cipher.getInstance("AES/GCM/NoPadding")
            c.init(
                Cipher.DECRYPT_MODE, SecretKeySpec(key, "AES"),
                GCMParameterSpec(TAG_BITS, sealed, 0, NONCE)
            )
            c.updateAAD(aad)
            c.doFinal(sealed, NONCE, sealed.size - NONCE)
        } catch (e: GeneralSecurityException) {
            null
        }
    }

    fun hmacSha256(key: ByteArray, data: ByteArray): ByteArray {
        val mac = Mac.getInstance("HmacSHA256")
        // HMAC pads a short key with zeros, so an empty key is 64 zero
        // bytes (SecretKeySpec refuses an empty one).
        mac.init(SecretKeySpec(if (key.isEmpty()) ByteArray(64) else key, "HmacSHA256"))
        return mac.doFinal(data)
    }

    fun sha256(data: ByteArray): ByteArray = MessageDigest.getInstance("SHA-256").digest(data)

    fun random(count: Int): ByteArray? {
        if (count <= 0 || count > 1024) return null
        return ByteArray(count).also { rng.nextBytes(it) }
    }

    // SAFE-PAIR: the curve P-256 (SEC 2, secp256r1).
    private val P = BigInteger("ffffffff00000001000000000000000000000000ffffffffffffffffffffffff", 16)
    private val B = BigInteger("5ac635d8aa3a93e7b3ebbd55769886bc651d06b0cc53b0f63bce3c3e27d2604b", 16)
    private val N = BigInteger("ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551", 16)

    private val p256: ECParameterSpec by lazy {
        val g = KeyPairGenerator.getInstance("EC")
        g.initialize(ECGenParameterSpec("secp256r1"))
        (g.generateKeyPair().public as ECPublicKey).params
    }

    /** [v] as exactly 32 bytes, big-endian. */
    private fun fixed32(v: BigInteger): ByteArray {
        val b = v.toByteArray()
        return when {
            b.size == 32 -> b
            b.size > 32 -> b.copyOfRange(b.size - 32, b.size)
            else -> ByteArray(32 - b.size) + b
        }
    }

    /** Whether ([x], [y]) is a point of P-256: y² = x³ − 3x + b (mod p). */
    fun onCurve(x: BigInteger, y: BigInteger): Boolean {
        if (x.signum() < 0 || x >= P || y.signum() < 0 || y >= P) return false
        val left = y.multiply(y).mod(P)
        val right = x.pow(3).subtract(x.multiply(BigInteger.valueOf(3))).add(B).mod(P)
        return left == right
    }

    /** A new key pair: the private scalar (32 bytes) and the public key
     *  `04 | X | Y` (65 bytes). */
    fun ecdhKeyPair(): Pair<ByteArray, ByteArray> {
        val g = KeyPairGenerator.getInstance("EC")
        g.initialize(ECGenParameterSpec("secp256r1"), rng)
        val kp = g.generateKeyPair()
        val w = (kp.public as ECPublicKey).w
        return fixed32((kp.private as ECPrivateKey).s) to
            (byteArrayOf(4) + fixed32(w.affineX) + fixed32(w.affineY))
    }

    /** The 32-byte secret of [priv] and the peer's [pub]; null when a key
     *  is not valid (the peer's point is checked to lie on the curve). */
    fun ecdh(priv: ByteArray, pub: ByteArray): ByteArray? {
        if (priv.size != 32 || pub.size != 65 || pub[0] != 4.toByte()) return null
        val d = BigInteger(1, priv)
        if (d.signum() == 0 || d >= N) return null
        val x = BigInteger(1, pub.copyOfRange(1, 33))
        val y = BigInteger(1, pub.copyOfRange(33, 65))
        if (!onCurve(x, y)) return null
        return try {
            val kf = KeyFactory.getInstance("EC")
            val ka = KeyAgreement.getInstance("ECDH")
            ka.init(kf.generatePrivate(ECPrivateKeySpec(d, p256)))
            ka.doPhase(kf.generatePublic(ECPublicKeySpec(ECPoint(x, y), p256)), true)
            fixed32(BigInteger(1, ka.generateSecret()))
        } catch (e: GeneralSecurityException) {
            null
        }
    }
}
