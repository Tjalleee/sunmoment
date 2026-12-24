// Review 4, nr. 14 (r4-c): a change of the phone's time zone or clock plans
// the messages again: iOS calls "changed" on app.sunmoment/clock, Android
// enqueues the pipeline task (ClockChangeReceiver.kt).
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/single_flight.dart';
import 'package:sunmoment/feedback/error_log.dart';

Future<void> _send(String method) async {
  final bytes = const StandardMethodCodec()
      .encodeMethodCall(MethodCall(method));
  final done = Completer<void>();
  await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .handlePlatformMessage(clockChannel.name, bytes, (_) => done.complete());
  await done.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Future<void> Function() original;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    original = clockChangeRun;
  });
  tearDown(() => clockChangeRun = original);

  test('"changed" on the clock channel runs the pipeline', () async {
    var runs = 0;
    clockChangeRun = () async => runs++;
    listenForClockChanges();
    await _send('changed');
    expect(runs, 1);
    // Anything else on the channel: nothing.
    await _send('other');
    expect(runs, 1);
  });

  test('a burst of changes is one run at a time (single flight)', () async {
    final flight = SingleFlight();
    var started = 0;
    var running = 0;
    var most = 0;
    final gate = Completer<void>();
    clockChangeRun = () => flight.run(() async {
          started++;
          running++;
          most = most < running ? running : most;
          if (started == 1) await gate.future;
          running--;
        });
    final all = [clockChanged(), clockChanged(), clockChanged()];
    gate.complete();
    await Future.wait(all);
    expect(most, 1, reason: 'never side by side');
    expect(started, 2, reason: 'the busy run, then one more for the rest');
  });

  test('a failing run is logged, never thrown', () async {
    clockChangeRun = () async => throw StateError('no settings');
    await clockChanged();
    expect((await recentErrors()).single, contains('fg.clock StateError'));
  });

  test('Android: the receiver enqueues the task Dart knows', () {
    // The Kotlin side names the same task (any task runs the pipeline in
    // callbackDispatcher; the name is for WorkManager's unique work).
    final kotlin = File(
            'android/app/src/main/kotlin/app/sunmoment/ClockChangeReceiver.kt')
        .readAsStringSync();
    expect(kotlin, contains('const val TASK = "$clockChangeTask"'));
    expect(kotlin, contains('ExistingWorkPolicy.KEEP'));
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:name=".ClockChangeReceiver"'));
    expect(manifest, contains('android.intent.action.TIMEZONE_CHANGED'));
    expect(manifest, contains('android.intent.action.TIME_SET'));
    // The task is not one of the chain tasks: those are planned again
    // after it, in their usual order.
    final runs = (morning: DateTime(2026, 11, 9, 5, 15),
        evening: DateTime(2026, 11, 8, 17, 45));
    expect(taskOrder(clockChangeTask, runs).map((t) => t.$2),
        [runs.morning, runs.evening]);
  });

  test('Android: a restart also enqueues the run that clears expired messages',
      () {
    // A message missed while the phone was off is shown at boot by the
    // plugin; only a Dart run removes it once its window is over.
    final kotlin = File(
            'android/app/src/main/kotlin/app/sunmoment/ClockChangeReceiver.kt')
        .readAsStringSync();
    final restore = kotlin.substring(kotlin.indexOf('in RESTORE_ACTIONS'));
    final branch = restore.substring(0, restore.indexOf('return'));
    expect(branch, contains('enqueueRun(context, RESTORE_DELAY_SECONDS)'));
    expect(kotlin, contains('RESTORE_DELAY_SECONDS = 60L'));
  });

  test('iOS: the app listens for zone and clock changes', () {
    final swift = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    expect(swift, contains('name: "${clockChannel.name}"'));
    expect(swift, contains('.NSSystemTimeZoneDidChange'));
    expect(swift, contains('significantTimeChangeNotification'));
    expect(swift, contains('invokeMethod("changed"'));
  });
}
