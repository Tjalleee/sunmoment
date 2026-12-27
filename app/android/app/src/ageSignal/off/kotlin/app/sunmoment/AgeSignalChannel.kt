package app.sunmoment

import android.app.Activity
import io.flutter.plugin.common.BinaryMessenger

/**
 * The build without the store's age signal (kAgeSignal off in
 * lib/config.dart): no channel, no library, nothing asked. The other half
 * is in src/ageSignal/on; build.gradle.kts picks one of the two.
 */
object AgeSignalChannel {
    @Suppress("UNUSED_PARAMETER")
    fun register(activity: Activity, messenger: BinaryMessenger) = Unit
}
