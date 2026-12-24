// Review 5, §8.5 (r5-e): ClockChangeReceiver.kt enqueues the workmanager
// plugin's own worker with the plugin's internal input keys. Nothing in
// the plugin's API promises those names, so this test pins them: it reads
// the plugin's Kotlin source as pub resolved it (.dart_tool) and fails
// when an upgrade renames the worker class or a key, before a phone that
// changes time zone silently stops planning again.
//
// The workmanager packages were checked on 12 Nov 2026: workmanager
// 0.10.10 and workmanager_android 0.10.9 are the newest on pub.dev (no
// release without the Kotlin Gradle Plugin yet), so there was nothing to
// upgrade to; this test is the guard for the upgrade that comes.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler/registration.dart'
    show clockChangeTask;

String _pluginRoot() {
  final config = jsonDecode(
      File('.dart_tool/package_config.json').readAsStringSync()) as Map;
  final pkg = (config['packages'] as List).cast<Map>().firstWhere(
      (p) => p['name'] == 'workmanager_android');
  final uri = Uri.parse(pkg['rootUri'] as String);
  return uri.isAbsolute
      ? uri.toFilePath()
      : File('.dart_tool/${pkg['rootUri']}').absolute.path;
}

void main() {
  final receiver = File(
          'android/app/src/main/kotlin/app/sunmoment/ClockChangeReceiver.kt')
      .readAsStringSync();
  final src = '${_pluginRoot()}/android/src/main/kotlin/dev/fluttercommunity/'
      'workmanager';

  test('the worker class the receiver enqueues still exists', () {
    expect(receiver,
        contains('import dev.fluttercommunity.workmanager.BackgroundWorker'));
    final worker = File('$src/BackgroundWorker.kt').readAsStringSync();
    expect(worker, contains('package dev.fluttercommunity.workmanager'));
    expect(worker, contains('class BackgroundWorker('));
  });

  test('the task key: the plugin reads the Dart task name from it', () {
    final worker = File('$src/BackgroundWorker.kt').readAsStringSync();
    expect(worker, contains('const val DART_TASK_KEY'));
    expect(worker, contains('inputData.getString(DART_TASK_KEY)'));
    expect(receiver, contains('BackgroundWorker.DART_TASK_KEY'));
  });

  test('the unique-name key: same text in the plugin and the receiver', () {
    final utils = File('$src/InputDataUtils.kt').readAsStringSync();
    final key = RegExp(r'const val UNIQUE_NAME_KEY = "([^"]+)"')
        .firstMatch(utils)
        ?.group(1);
    expect(key, isNotNull);
    expect(receiver, contains('UNIQUE_NAME_KEY = "$key"'));
  });

  test('the task name is the one Dart dispatches on', () {
    expect(receiver, contains('const val TASK = "$clockChangeTask"'));
  });
}
