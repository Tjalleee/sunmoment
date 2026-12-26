package app.sunmoment

import android.app.Activity
import android.app.PendingIntent
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.CalendarContract
import android.provider.Settings
import com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver
import com.google.android.play.core.review.ReviewManagerFactory
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Small system services for the feedback screen, without extra plugins:
 * app/device info for the (user-visible) diagnostics, battery-optimisation
 * status, the app's settings page, a share sheet and Play's in-app review.
 * Nothing here sends data anywhere by itself.
 */
object SystemChannel {
    private var multicastLock: android.net.wifi.WifiManager.MulticastLock? = null

    private fun phoneRegion(activity: Activity): String? = try {
        val tm = activity.getSystemService(android.telephony.TelephonyManager::class.java)
        // LAUNCH-FLAGS: the SIM first (the home country; the network is
        // the one of the country you are in, abroad on holiday).
        listOf(tm?.simCountryIso, tm?.networkCountryIso)
            .firstOrNull { it != null && it.length == 2 }
            ?.uppercase(java.util.Locale.ROOT)
    } catch (e: Exception) {
        null
    }

    fun register(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, "app.sunmoment/system").setMethodCallHandler { call, result ->
            when (call.method) {
                "appInfo" -> result.success(appInfo(activity))
                // Masterplan P11: a hint for the country in onboarding.
                // The network/SIM country needs no permission.
                "phoneRegion" -> result.success(phoneRegion(activity))
                // KOPPEL-1: while "Koppel je meter of omvormer" looks for a
                // meter over mDNS (at most 5 s), Android must let multicast
                // in; released right after (lib/devices/discovery.dart).
                "multicastLock" -> {
                    val on = call.argument<Boolean>("on") ?: false
                    try {
                        if (on) {
                            if (multicastLock == null) {
                                val wifi = activity.applicationContext
                                    .getSystemService(android.net.wifi.WifiManager::class.java)
                                multicastLock = wifi?.createMulticastLock("sunmoment-mdns")?.apply {
                                    setReferenceCounted(false)
                                    acquire()
                                }
                            }
                        } else {
                            multicastLock?.release()
                            multicastLock = null
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                // N1 machine1 (kMachineScreen): "Bij de machine" keeps the
                // screen on while it is open (at most about two minutes,
                // lib/ui/machine_screen.dart). Only this window's flag, no
                // permission (WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON).
                "keepScreenOn" -> {
                    try {
                        val flag = android.view.WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                        if (call.argument<Boolean>("on") == true) {
                            activity.window.addFlags(flag)
                        } else {
                            activity.window.clearFlags(flag)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                // Review-001, Review-N1431/N1445 (18 December 2026): while the
                // pairing code or its QR is on screen, no screenshot, no
                // recording or casting, and a blank thumbnail in the recent
                // apps (the code holds the household key). Only this
                // window's flag (WindowManager.LayoutParams.FLAG_SECURE).
                "secureScreen" -> {
                    try {
                        val flag = android.view.WindowManager.LayoutParams.FLAG_SECURE
                        if (call.argument<Boolean>("on") == true) {
                            activity.window.addFlags(flag)
                        } else {
                            activity.window.clearFlags(flag)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                // V3 (kQuickTile): the Quick Settings tile offered or not.
                "quickTile" -> {
                    try {
                        QuickTileService.setEnabled(
                            activity.applicationContext,
                            call.argument<Boolean>("on") ?: false,
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                // Which of these messages Android still holds. The
                // notification plugin answers from its own list, which
                // survives a forced stop while the alarms do not; the
                // alarm's PendingIntent goes with it (as WorkManager's
                // ForceStopRunnable checks). The same intent as the
                // plugin's: its receiver, the message's id, no action.
                "heldMessages" -> {
                    val app = activity.applicationContext
                    result.success(
                        (call.argument<List<Int>>("ids") ?: emptyList()).filter { id ->
                            PendingIntent.getBroadcast(
                                app,
                                id,
                                Intent(app, ScheduledNotificationReceiver::class.java),
                                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
                            ) != null
                        },
                    )
                }
                "takeLaunchAction" -> {
                    result.success(MainActivity.pendingAction)
                    MainActivity.pendingAction = null
                }
                // A crash since the last start (CrashMarker.kt), once.
                "takeCrashMarker" -> result.success(CrashMarker.take(activity))
                // Cycle 3, group A, angle 9: the pairing code (it holds the
                // household key) on the clipboard, marked as sensitive:
                // Android 13+ hides it in its clipboard preview, and
                // keyboards with a clipboard history leave it out. The
                // extra's name is ClipDescription.EXTRA_IS_SENSITIVE; on
                // older versions the plain string does no harm.
                "copySecret" -> {
                    try {
                        val text = call.argument<String>("text") ?: ""
                        val clip = ClipData.newPlainText("SunMoment", text)
                        clip.description.extras = android.os.PersistableBundle().apply {
                            putBoolean("android.content.extra.IS_SENSITIVE", true)
                        }
                        val manager = activity.getSystemService(android.content.ClipboardManager::class.java)
                        if (manager == null) {
                            result.success(false)
                        } else {
                            manager.setPrimaryClip(clip)
                            // P033-1: gone after 5 minutes, as on iOS.
                            SecretClip.copied(activity.applicationContext, text)
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                // P033-1: after a successful join, the code (or the
                // message that holds it) leaves the clipboard. Only when
                // the clipboard still holds it; never anything else.
                "clearSecret" -> {
                    val text = call.argument<String>("text") ?: ""
                    result.success(SecretClip.clearIfHolds(activity.applicationContext, text))
                }
                // Cycle 3, group A, angle 8: "Alles wissen en opnieuw
                // beginnen" also removes the files made for the share sheet
                // (FileTransfer.kt: cache/move, ShareImageProvider.kt:
                // cache/share). Nothing else is in the cache.
                "clearSharedFiles" -> {
                    for (dir in listOf("move", "share")) {
                        try {
                            java.io.File(activity.cacheDir, dir).listFiles()?.forEach { it.delete() }
                        } catch (_: Exception) {
                        }
                    }
                    result.success(true)
                }
                "batteryUnrestricted" -> {
                    val power = activity.getSystemService(PowerManager::class.java)
                    result.success(power?.isIgnoringBatteryOptimizations(activity.packageName) ?: false)
                }
                "openAppSettings" -> {
                    val intent = Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", activity.packageName, null),
                    )
                    result.success(start(activity, intent))
                }
                "openNotificationSettings" -> {
                    // The app's notification page, or one category's page
                    // (Android 8+); otherwise the app's settings page.
                    val channel = call.argument<String>("channel")
                    val intent = when {
                        Build.VERSION.SDK_INT >= 26 && channel != null ->
                            Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
                                .putExtra(Settings.EXTRA_CHANNEL_ID, channel)
                        Build.VERSION.SDK_INT >= 26 ->
                            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                                .putExtra(Settings.EXTRA_APP_PACKAGE, activity.packageName)
                        else -> appDetails(activity)
                    }
                    result.success(start(activity, intent) || start(activity, appDetails(activity)))
                }
                "openBatterySettings" -> {
                    // Fixer 95 (review #245): the app's own page first, the
                    // screen the help describes (Apps → SunMoment → Battery →
                    // Unrestricted). The general optimisation list often
                    // hides SunMoment behind a filter; it stays as fallback.
                    // No direct "ignore" request: that needs a permission
                    // Play limits.
                    val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                    result.success(start(activity, appDetails(activity)) || start(activity, intent))
                }
                "share" -> {
                    val email = call.argument<String>("email")
                    // With an address (feedback, a security report): open a
                    // mail app directly with the address filled in, as on
                    // iOS. The share sheet let people pick a messenger and
                    // end up in a chat without a recipient (owner, 20 Nov
                    // 2026). No mail app: the share sheet as before.
                    if (!email.isNullOrEmpty()) {
                        // Update 2 (audit D42): the address, subject and
                        // text also in the mailto URI itself (as on iOS).
                        // Some mail apps read only the URI on SENDTO and
                        // opened an empty mail; the extras stay for the
                        // apps that read those.
                        val subject = call.argument<String>("subject") ?: ""
                        val text = call.argument<String>("text") ?: ""
                        val mail = Intent(Intent.ACTION_SENDTO, mailtoUri(email, subject, text)).apply {
                            putExtra(Intent.EXTRA_EMAIL, arrayOf(email))
                            putExtra(Intent.EXTRA_SUBJECT, subject)
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        if (start(activity, mail)) {
                            result.success(true)
                            return@setMethodCallHandler
                        }
                    }
                    val send = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_SUBJECT, call.argument<String>("subject"))
                        putExtra(Intent.EXTRA_TEXT, call.argument<String>("text"))
                        if (!email.isNullOrEmpty()) putExtra(Intent.EXTRA_EMAIL, arrayOf(email))
                    }
                    result.success(start(activity, Intent.createChooser(send, null)))
                }
                "shareImage" -> {
                    // The month card as a picture (lib/ui/month_share.dart):
                    // kept in the app's own cache, handed out read-only
                    // through ShareImageProvider for this one share.
                    val png = call.argument<ByteArray>("png")
                    val uri = png?.let { ShareImageProvider.save(activity, it) }
                    if (uri == null) {
                        result.success(false)
                    } else {
                        val send = Intent(Intent.ACTION_SEND).apply {
                            type = "image/png"
                            putExtra(Intent.EXTRA_STREAM, uri)
                            putExtra(Intent.EXTRA_SUBJECT, call.argument<String>("subject"))
                            putExtra(Intent.EXTRA_TEXT, call.argument<String>("text"))
                            clipData = ClipData.newRawUri(null, uri)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        val chooser = Intent.createChooser(send, null)
                            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        result.success(start(activity, chooser))
                    }
                }
                "requestReview" -> {
                    val manager = ReviewManagerFactory.create(activity)
                    manager.requestReviewFlow().addOnCompleteListener { request ->
                        if (request.isSuccessful) {
                            manager.launchReviewFlow(activity, request.result)
                                .addOnCompleteListener { result.success(true) }
                        } else {
                            result.success(false)
                        }
                    }
                }
                "openStoreListing" -> {
                    val market = Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=${activity.packageName}"))
                    val web = Intent(
                        Intent.ACTION_VIEW,
                        Uri.parse("https://play.google.com/store/apps/details?id=${activity.packageName}"),
                    )
                    result.success(start(activity, market) || start(activity, web))
                }
                "shareFile" -> result.success(
                    FileTransfer.share(
                        activity,
                        call.argument<String>("name") ?: "sunmoment.json",
                        call.argument<String>("text") ?: "",
                        call.argument<String>("subject"),
                        call.argument<String>("mime") ?: "application/json",
                    ),
                )
                "addToCalendar" -> {
                    // "Toevoegen aan agenda" (r4-m5): the phone's calendar
                    // app opens with the run filled in; the user saves it
                    // there. ACTION_INSERT needs no calendar permission, and
                    // the app reads nothing back. False without a calendar
                    // app (the caller then shares an .ics file).
                    val begin = call.argument<Number>("beginMs")?.toLong()
                    val end = call.argument<Number>("endMs")?.toLong()
                    if (begin == null || end == null) {
                        result.success(false)
                    } else {
                        val intent = Intent(Intent.ACTION_INSERT)
                            .setData(CalendarContract.Events.CONTENT_URI)
                            .putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, begin)
                            .putExtra(CalendarContract.EXTRA_EVENT_END_TIME, end)
                            .putExtra(CalendarContract.Events.TITLE, call.argument<String>("title") ?: "")
                            .putExtra(CalendarContract.Events.DESCRIPTION, call.argument<String>("note") ?: "")
                        result.success(start(activity, intent))
                    }
                }
                "pickTextFile" -> FileTransfer.pick(
                    activity,
                    call.argument<Int>("maxBytes") ?: (2 * 1024 * 1024),
                    result,
                )
                "openUrl" -> {
                    val url = call.argument<String>("url") ?: ""
                    // Only web pages: nothing else may be opened from Dart.
                    result.success(
                        url.startsWith("https://") &&
                            start(activity, Intent(Intent.ACTION_VIEW, Uri.parse(url))),
                    )
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun appDetails(activity: Activity) = Intent(
        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
        Uri.fromParts("package", activity.packageName, null),
    )

    private fun start(activity: Activity, intent: Intent): Boolean = try {
        activity.startActivity(intent)
        true
    } catch (e: ActivityNotFoundException) {
        false
    } catch (e: SecurityException) {
        // A page or app of the phone's maker that this app may not open:
        // as when there is none, so the caller tries its next way.
        false
    }

    private fun appInfo(activity: Activity): Map<String, Any> {
        val pm = activity.packageManager
        val info = if (Build.VERSION.SDK_INT >= 33) {
            pm.getPackageInfo(activity.packageName, PackageManager.PackageInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageInfo(activity.packageName, 0)
        }
        val code = if (Build.VERSION.SDK_INT >= 28) {
            info.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            info.versionCode.toLong()
        }
        return mapOf(
            "versionName" to (info.versionName ?: "?"),
            "versionCode" to code,
            "android" to Build.VERSION.RELEASE,
            "sdk" to Build.VERSION.SDK_INT,
            "device" to "${Build.MANUFACTURER} ${Build.MODEL}",
        )
    }
}

/**
 * A mailto: URI with [email] as the address and [subject] and [text] as
 * its fields (RFC 6068, percent-encoded; line breaks as %0D%0A), so a
 * mail app that reads only the URI still gets all three (audit D42).
 */
internal fun mailtoUri(email: String, subject: String, text: String): Uri {
    fun enc(v: String) = Uri.encode(v.replace("\r\n", "\n").replace("\n", "\r\n"))
    return Uri.parse("mailto:" + Uri.encode(email, "@") +
        "?subject=" + enc(subject) + "&body=" + enc(text))
}
