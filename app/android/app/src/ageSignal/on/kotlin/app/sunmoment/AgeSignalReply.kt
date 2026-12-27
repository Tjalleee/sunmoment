package app.sunmoment

/**
 * What goes to Dart (lib/data/age_signal.dart): plain values, no store
 * types, so the JVM tests reach it (AgeSignalReplyTest).
 */
object AgeSignalReply {
    /** The store shares the range: the bounds, null where it has none. */
    fun shared(lower: Int?, upper: Int?): Map<String, Any?> =
        mapOf("state" to "shared", "lower" to lower, "upper" to upper)

    /** No range: not shared, or the store has not checked the age yet. */
    fun without(needsCheck: Boolean): Map<String, Any?> =
        mapOf("state" to if (needsCheck) "verificationRequired" else "notShared")

    /**
     * The library's error codes (developer.android.com, "Play Age Signals
     * API error code reference"): -9 not installed by Google Play, -10 this
     * library is too old, -11 this kind of device is not supported. Asking
     * again does not help there; for every other code it may.
     */
    fun errorCode(code: Int?): String =
        if (code == -9 || code == -10 || code == -11) "unsupported" else "retry"
}
