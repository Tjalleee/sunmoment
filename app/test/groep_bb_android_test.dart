// The messages and the widget on Android after a restart and after a
// forced stop.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';

import 'nep_meldingen.dart';

String _kotlin(String name) =>
    File('android/app/src/main/kotlin/app/sunmoment/$name.kt')
        .readAsStringSync();

/// The source of the notification plugin this app is built with.
String _plugin(String file) {
  final config = jsonDecode(
          File('.dart_tool/package_config.json').readAsStringSync())
      as Map<String, dynamic>;
  final root = (config['packages'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((p) => p['name'] == 'flutter_local_notifications')['rootUri']
      as String;
  final base = Uri.base.resolve('.dart_tool/').resolve('$root/');
  return File.fromUri(base.resolve(
          'android/src/main/java/com/dexterous/flutterlocalnotifications/$file'))
      .readAsStringSync();
}

void main() {
  const system = MethodChannel('app.sunmoment/system');
  late FakeNotificationStore phone;

  /// The ids Android still has an alarm for.
  late Set<int> held;

  setUp(() async {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    phone = FakeNotificationStore()..install();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    held = {};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(system, (call) async {
      if (call.method != 'heldMessages') return null;
      return [
        for (final id in (call.arguments as Map)['ids'] as List)
          if (held.contains(id)) id
      ];
    });
  });

  test('after a forced stop the plugin still lists the message, the alarm is '
      'gone: it counts as gone', () async {
    await withClock(Clock.fixed(placeDateUtc(2027, 6, 15, 9)), () async {
      await SharedPreferencesAsync().setString(startNudgeAtKey,
          '2027-06-15|${placeDateUtc(2027, 6, 15, 11).toIso8601String()}');
      phone.pending[Notifications.startNudgeId] = {'id': 6};
      held = {Notifications.startNudgeId};
      expect(await Notifications.plannedButGone(dayRecords: dayMessageRecords),
          isFalse);
      held = {};
      expect(await Notifications.plannedButGone(dayRecords: dayMessageRecords),
          isTrue);
    });
  });

  test('a lost morning message is not waited for as if it were only late',
      () async {
    Future<void> planned() => Notifications.scheduleMorning(
        title: 't', body: 'b', hour: 7, minute: 30);
    await withClock(
        Clock.fixed(placeDateUtc(2027, 6, 15, 6)), () async => planned());
    expect(phone.pending.keys, contains(1));
    final now = placeDateUtc(2027, 6, 15, 7, 50);
    await withClock(Clock.fixed(now), () async {
      held = {1};
      expect(await Notifications.morningWaiting(placeTime(now)), isTrue);
      held = {};
      expect(await Notifications.morningWaiting(placeTime(now)), isFalse);
    });
  });

  test('the native check asks for the very PendingIntent the plugin makes', () {
    final native = _kotlin('SystemChannel');
    expect(native, contains('ScheduledNotificationReceiver::class.java'));
    expect(native, contains('FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE'));
    final plugin = _plugin('FlutterLocalNotificationsPlugin.java');
    expect(plugin,
        contains('new Intent(context, ScheduledNotificationReceiver.class)'));
    expect(plugin,
        contains('PendingIntent.getBroadcast(context, id, intent, flags)'));
  });

  test('after a restart, messages that were over while the phone was off are '
      'dropped before the plugin shows them', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:name=".BootMessagesReceiver"'));
    expect(
        manifest,
        isNot(contains('android:name="com.dexterous.flutterlocalnotifications.'
            'ScheduledNotificationBootReceiver"')));
    final receiver = _kotlin('BootMessagesReceiver');
    expect(receiver.indexOf('dropPassed(context'),
        lessThan(receiver.indexOf('super.onReceive(')));
    // The plugin's own list, by the names it has now.
    final plugin = _plugin('FlutterLocalNotificationsPlugin.java');
    expect(
        plugin,
        contains(
            'String SCHEDULED_NOTIFICATIONS = "scheduled_notifications"'));
    expect(
        plugin,
        contains('context.getSharedPreferences(SCHEDULED_NOTIFICATIONS, '
            'Context.MODE_PRIVATE)'));
    final details = _plugin('models/NotificationDetails.java');
    for (final field in [
      'public Long timeoutAfter',
      'public String scheduledDateTime',
      'public String timeZoneName',
    ]) {
      expect(details, contains(field));
    }
  });

  test('after a restart or a forced stop the widget is drawn again, so its '
      'tap works', () {
    final kotlin = _kotlin('ClockChangeReceiver');
    final restore = kotlin.substring(kotlin.indexOf('in RESTORE_ACTIONS'));
    expect(restore.substring(0, restore.indexOf('return')),
        contains('SunMomentWidgetProvider.refreshAll(context)'));
  });

  test('a week with the phone off: the missed messages do not make the '
      'messages go quiet', () async {
    final opened = DateTime(2027, 6, 13, 20);
    final back = placeDateUtc(2027, 6, 20, 9);
    Future<bool> quietAfter({required bool phoneOff}) =>
        withClock(Clock.fixed(back), () async {
          SharedPreferencesAsyncPlatform.instance =
              InMemorySharedPreferencesAsync.empty();
          await NudgeLog.opened(opened);
          final at = [
            for (var d = 14; d <= 19; d++) placeDateUtc(2027, 6, d, 7, 30)
          ];
          await NudgeLog.plannedAt(
              DateTime(2027, 6, 14), DateTime(2027, 6, 14, 7, 30));
          await NudgeLog.mark(DateTime(2027, 6, 14), nudged: true);
          await SharedPreferencesAsync().setString(
              AheadLog.aheadKey,
              jsonEncode({
                for (final m in at.skip(1))
                  isoDay(placeTime(m)): {
                    'k': aheadMorning,
                    'at': m.toIso8601String()
                  }
              }));
          SharedPreferences.setMockInitialValues({
            if (phoneOff)
              AheadLog.missedKey:
                  at.map((m) => m.millisecondsSinceEpoch).join(',')
          });
          await AheadLog.countCame();
          return NudgeLog.autoQuiet(placeNow());
        });
    expect(await quietAfter(phoneOff: false), isTrue);
    expect(await quietAfter(phoneOff: true), isFalse);
    expect(await NudgeLog.has(DateTime(2027, 6, 14)), isFalse);
    // The Kotlin side writes the key Dart reads.
    expect(_kotlin('BootMessagesReceiver'),
        contains('"flutter.${AheadLog.missedKey}"'));
  });
}
