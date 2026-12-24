package app.sunmoment

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Base64
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.security.KeyStore
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec

/**
 * The household key on Android, behind the switch kAndroidKeystoreVault
 * (lib/config.dart): the same channel as the iOS Keychain
 * (`app.sunmoment/keychain`, lib/sync/household.dart `KeychainVault`).
 * Each value is sealed with AES-GCM under a key that lives in the Android
 * Keystore and never leaves it; only the sealed text goes into the app's
 * own preferences file. A copy of the app's files without the Keystore
 * (root, a debug backup) then holds no usable household key.
 */
object KeystoreVault {
    private const val ALIAS = "sunmoment_household_vault_v1"
    private const val PREFS = "household_vault_v1"

    fun register(context: Context, messenger: BinaryMessenger) {
        val app = context.applicationContext
        MethodChannel(messenger, "app.sunmoment/keychain").setMethodCallHandler { call, result ->
            try {
                val prefs = app.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
                when (call.method) {
                    "read" -> {
                        val sealed = prefs.getString(call.argument<String>("name"), null)
                        result.success(sealed?.let { open(it) })
                    }
                    "write" -> {
                        val name = call.argument<String>("name")
                        val value = call.argument<String>("value")
                        if (name == null || value == null) {
                            result.success(false)
                        } else {
                            result.success(prefs.edit().putString(name, seal(value)).commit())
                        }
                    }
                    "delete" -> {
                        prefs.edit().remove(call.argument<String>("name")).commit()
                        result.success(null)
                    }
                    "deleteAll" -> {
                        prefs.edit().clear().commit()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("vault", e.javaClass.simpleName, null)
            }
        }
    }

    private fun key(): SecretKey {
        val ks = KeyStore.getInstance("AndroidKeyStore").apply { load(null) }
        (ks.getKey(ALIAS, null) as? SecretKey)?.let { return it }
        val gen = KeyGenerator.getInstance(KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore")
        gen.init(
            KeyGenParameterSpec.Builder(
                ALIAS,
                KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
            )
                .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                .setKeySize(256)
                .build(),
        )
        return gen.generateKey()
    }

    private fun seal(value: String): String {
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.ENCRYPT_MODE, key())
        val out = c.iv + c.doFinal(value.toByteArray(Charsets.UTF_8))
        return Base64.encodeToString(out, Base64.NO_WRAP)
    }

    /** Null when the sealed text no longer opens (Keystore key gone). */
    private fun open(sealed: String): String? = try {
        val raw = Base64.decode(sealed, Base64.NO_WRAP)
        val c = Cipher.getInstance("AES/GCM/NoPadding")
        c.init(Cipher.DECRYPT_MODE, key(), GCMParameterSpec(128, raw, 0, 12))
        String(c.doFinal(raw, 12, raw.size - 12), Charsets.UTF_8)
    } catch (e: AEADBadTagException) {
        null
    }
}
