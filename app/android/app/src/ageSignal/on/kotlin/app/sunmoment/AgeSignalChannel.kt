package app.sunmoment

import android.app.Activity
import com.google.android.play.agesignals.AgeSignalsAccessRequest
import com.google.android.play.agesignals.AgeSignalsException
import com.google.android.play.agesignals.AgeSignalsManager
import com.google.android.play.agesignals.AgeSignalsManagerFactory
import com.google.android.play.agesignals.AgeSignalsRequest
import com.google.android.play.agesignals.ApplicableAgeFeaturesRequest
import com.google.android.play.agesignals.model.AgeSignalsStatus
import com.google.android.play.agesignals.model.ApplicableAgeFeature
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Google Play's age signal, only in a build with kAgeSignal on
 * (lib/config.dart). Channel "app.sunmoment/age":
 * - "required": does the store say that sharing is mandatory for this
 *   user? Shows nothing.
 * - "signal": the age range. Dart calls it only after "required" said yes:
 *   elsewhere requestAgeSignalsAccess can show a question of the store.
 * Nothing is stored or logged here, and the install id and the source of
 * the age in the store's answer are not read.
 */
object AgeSignalChannel {
    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, "app.sunmoment/age").setMethodCallHandler { call, result ->
            when (call.method) {
                "required" -> guarded(result) { required(manager(activity), result) }
                "signal" -> guarded(result) { signal(activity, manager(activity), result) }
                else -> result.notImplemented()
            }
        }
    }

    private fun manager(activity: Activity): AgeSignalsManager =
        AgeSignalsManagerFactory.create(activity.applicationContext)

    private fun required(manager: AgeSignalsManager, result: MethodChannel.Result) {
        manager.getApplicableAgeFeatures(ApplicableAgeFeaturesRequest.builder().build())
            .addOnSuccessListener {
                result.success(
                    it.features().contains(ApplicableAgeFeature.MANDATORY_SHARING),
                )
            }
            .addOnFailureListener { failed(result, it) }
    }

    private fun signal(
        activity: Activity,
        manager: AgeSignalsManager,
        result: MethodChannel.Result,
    ) {
        manager.requestAgeSignalsAccess(
            AgeSignalsAccessRequest.builder().setActivity(activity).build(),
        )
            .addOnSuccessListener { access ->
                val status = access.ageSignalsStatus()
                if (status == AgeSignalsStatus.SHARED) {
                    guarded(result) { range(manager, result) }
                } else {
                    result.success(
                        AgeSignalReply.without(
                            needsCheck = status == AgeSignalsStatus.VERIFICATION_REQUIRED,
                        ),
                    )
                }
            }
            .addOnFailureListener { failed(result, it) }
    }

    private fun range(manager: AgeSignalsManager, result: MethodChannel.Result) {
        manager.checkAgeSignals(AgeSignalsRequest.builder().build())
            .addOnSuccessListener {
                result.success(AgeSignalReply.shared(it.ageLower(), it.ageUpper()))
            }
            .addOnFailureListener { failed(result, it) }
    }

    /** A library that throws at once must not take the app down. */
    private fun guarded(result: MethodChannel.Result, call: () -> Unit) {
        try {
            call()
        } catch (e: RuntimeException) {
            failed(result, e)
        }
    }

    private fun failed(result: MethodChannel.Result, error: Exception) =
        result.error(
            AgeSignalReply.errorCode((error as? AgeSignalsException)?.errorCode),
            null,
            null,
        )
}
