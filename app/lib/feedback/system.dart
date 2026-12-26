import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';

/// Thin Dart side of the native "app.sunmoment/system" channel (MainActivity).
/// Every call degrades gracefully: in tests, on other platforms or in the
/// background isolate there is no receiver, and the app must not care.
class SystemInfo {
  final String versionName;
  final int versionCode;
  final String android;
  final int sdk;
  final String device;
  const SystemInfo({
    required this.versionName,
    required this.versionCode,
    required this.android,
    required this.sdk,
    required this.device,
  });

  static const unknown = SystemInfo(
    versionName: '?',
    versionCode: 0,
    android: '?',
    sdk: 0,
    device: '?',
  );
}

class SystemChannel {
  static const _channel = MethodChannel('app.sunmoment/system');

  static Future<T?> _call<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static Future<SystemInfo> appInfo() async {
    final m = await _call<Map<Object?, Object?>>('appInfo');
    if (m == null) return SystemInfo.unknown;
    return SystemInfo(
      versionName: '${m['versionName'] ?? '?'}',
      versionCode: (m['versionCode'] as num?)?.toInt() ?? 0,
      android: '${m['android'] ?? '?'}',
      sdk: (m['sdk'] as num?)?.toInt() ?? 0,
      device: '${m['device'] ?? '?'}',
    );
  }

  /// Masterplan P11: the phone's region (Android: mobile network or SIM
  /// country; iOS: Settings → Region), no permission. Null when unknown.
  static Future<String?> phoneRegion() => _call<String>('phoneRegion');

  /// Null when unknown.
  static Future<bool?> batteryUnrestricted() =>
      _call<bool>('batteryUnrestricted');

  /// Which of the planned messages [ids] Android still holds an alarm for
  /// (none after a forced stop). Null when unknown: iOS, the background.
  static Future<Set<int>?> heldMessages(Iterable<int> ids) async {
    if (defaultTargetPlatform != TargetPlatform.android) return null;
    final held =
        await _call<List<Object?>>('heldMessages', {'ids': ids.toList()});
    return held?.whereType<int>().toSet();
  }

  static Future<bool> openAppSettings() async =>
      await _call<bool>('openAppSettings') ?? false;

  /// Android's notification page for this app, or with [channel] the
  /// page of that category; the app's settings page where neither exists.
  static Future<bool> openNotificationSettings({String? channel}) async =>
      await _call<bool>('openNotificationSettings', {'channel': channel}) ??
      false;

  /// Android's list of apps with battery optimisation.
  static Future<bool> openBatterySettings() async =>
      await _call<bool>('openBatterySettings') ?? false;

  /// Opens the Android share sheet (mail, messengers, …). With [email], mail
  /// apps get the recipient filled in.
  static Future<bool> share({
    required String subject,
    required String text,
    String? email,
  }) async =>
      await _call<bool>('share', {
        'subject': subject,
        'text': text,
        'email': email,
      }) ??
      false;

  /// Opens the share sheet with a PNG picture ([png]) and [text] (the
  /// month card as a picture, ui/month_share.dart). The picture is kept
  /// only in the app's own cache. False when it could not be shared.
  static Future<bool> shareImage({
    required Uint8List png,
    required String subject,
    required String text,
  }) async =>
      await _call<bool>('shareImage', {
        'png': png,
        'subject': subject,
        'text': text,
      }) ??
      false;

  /// Group A, angle 9: [text] on the clipboard, marked as sensitive.
  /// False when there is no native side for it ([copySecretText]).
  static Future<bool> copySecret(String text) async =>
      await _call<bool>('copySecret', {'text': text}) ?? false;

  /// P033-1: takes the clipboard away when it still holds [text] (the
  /// pairing code, after a successful join). Android only (SecretClip.kt):
  /// it reads the clipboard without asking. iOS would show a paste
  /// question, so there it does nothing; a code this app copied is gone
  /// after five minutes there anyway. Never throws.
  static Future<bool> clearSecret(String text) async =>
      await _call<bool>('clearSecret', {'text': text}) ?? false;

  /// Group A, angle 8: removes the files the app made for the share
  /// sheet (the move file, a calendar entry or CSV, the month picture) from
  /// its own cache ("Alles wissen en opnieuw beginnen"). Never throws.
  static Future<void> clearSharedFiles() => _call<bool>('clearSharedFiles');

  /// Google Play's own rating dialog. Play decides whether it actually shows
  /// (quota), and it only works for installs from the Play Store.
  static Future<bool> requestReview() async =>
      await _call<bool>('requestReview') ?? false;

  static Future<bool> openStoreListing() async =>
      await _call<bool>('openStoreListing') ?? false;

  /// What a shortcut on the app icon asked for ("morgen", "delen",
  /// "aan|yyyy-mm-dd|id"; ShortcutSync.kt), once: null when the app was
  /// opened another way, or the action was taken already.
  static Future<String?> takeLaunchAction() =>
      _call<String>('takeLaunchAction');

  /// The marker an Android crash left (CrashMarker.kt), once: null when
  /// there is none (and always on iOS). Folded into the error log by
  /// feedback/crash_report.dart.
  static Future<String?> takeCrashMarker() =>
      _call<String>('takeCrashMarker');

  /// V3 (kQuickTile): offers the Quick Settings tile "Wanneer aan?"
  /// (QuickTileService.kt) or takes it away. False when the call did not
  /// reach Android.
  static Future<bool> quickTile(bool on) async =>
      await _call<bool>('quickTile', {'on': on}) ?? false;

  /// N1 machine1 (kMachineScreen): keeps the screen on ([on]) or lets it
  /// sleep again, for "Bij de machine". False when the call did not reach
  /// the phone (a test, the background).
  static Future<bool> keepScreenOn(bool on) async =>
      await _call<bool>('keepScreenOn', {'on': on}) ?? false;

  /// Review-001 (18 December 2026): blocks screenshots, recordings and the
  /// recent-apps thumbnail of this window ([on]) while the pairing code is
  /// on screen, or allows them again. Android only (FLAG_SECURE); false on
  /// iOS, which cannot block a screenshot, and when the call did not reach
  /// the phone.
  static Future<bool> secureScreen(bool on) async =>
      await _call<bool>('secureScreen', {'on': on}) ?? false;

  /// Opens an https page in the browser.
  static Future<bool> openUrl(String url) async =>
      await _call<bool>('openUrl', {'url': url}) ?? false;

  /// Writes [text] to a file called [name] in the app's own cache and
  /// opens the share sheet with it (mail, a cloud drive, "save to Files"):
  /// "Naar een nieuwe telefoon" (data/phone_move.dart). False when there
  /// is no share sheet.
  ///
  /// [mime]: the kind of file on Android ('application/json', 'text/csv'
  /// or 'text/calendar'; r4-m5). iOS goes by the name's extension.
  static Future<bool> shareFile({
    required String name,
    required String text,
    required String subject,
    String mime = 'application/json',
  }) async =>
      await _call<bool>('shareFile', {
        'name': name,
        'text': text,
        'subject': subject,
        'mime': mime,
      }) ??
      false;

  /// "Toevoegen aan agenda" (r4-m5): Android opens the calendar app with
  /// the entry filled in (no permission; the user saves it there). False
  /// on iOS and without a calendar app: then share an .ics file.
  static Future<bool> addToCalendar({
    required DateTime beginUtc,
    required DateTime endUtc,
    required String title,
    required String note,
  }) async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    return await _call<bool>('addToCalendar', {
          'beginMs': beginUtc.millisecondsSinceEpoch,
          'endMs': endUtc.millisecondsSinceEpoch,
          'title': title,
          'note': note,
        }) ??
        false;
  }

  /// Lets the user pick a file (the system's file picker) and returns its
  /// text; null when nothing was picked. Open points 16 Nov (cycle 2
  /// round 6, open 2): a file that was picked but is larger than
  /// [maxBytes], cannot be read or is not UTF-8 text throws
  /// [PickedFileUnreadable] (the native side answers "unreadable"; A-11
  /// H4: "tooBig" for a file larger than [maxBytes]).
  static Future<String?> pickTextFile({required int maxBytes}) async {
    try {
      return await _channel
          .invokeMethod<String>('pickTextFile', {'maxBytes': maxBytes});
    } on MissingPluginException {
      return null;
    } on PlatformException catch (e) {
      if (e.code == 'tooBig') {
        throw const PickedFileUnreadable(tooBig: true);
      }
      if (e.code == 'unreadable') throw const PickedFileUnreadable();
      return null;
    }
  }
}

/// A picked file that cannot be used: too big, unreadable or not text
/// ([SystemChannel.pickTextFile]).
class PickedFileUnreadable implements Exception {
  /// A-11 H4 (cluster delta, 29 Nov 2026): larger than the limit, so the
  /// screen can say "te groot" instead of "kan niet lezen".
  final bool tooBig;
  const PickedFileUnreadable({this.tooBig = false});
}

/// Cycle 3, group A, angle 9: puts a secret (the pairing code, which holds
/// the household key) on the clipboard. On Android it is marked as
/// sensitive (Android 13+ then shows dots in its clipboard preview, and
/// keyboards with a clipboard history leave it out; SystemChannel.kt
/// "copySecret"), and it leaves the clipboard after five minutes when it is
/// still there (P033-1, SecretClip.kt). On iOS it stays on this device
/// (localOnly, no Universal Clipboard) and expires after five minutes
/// (AppDelegate.swift "copySecret"). Without a native side (tests, an old
/// app side) the ordinary clipboard.
Future<void> copySecretText(String text) async {
  if (await SystemChannel.copySecret(text)) return;
  await Clipboard.setData(ClipboardData(text: text));
}
