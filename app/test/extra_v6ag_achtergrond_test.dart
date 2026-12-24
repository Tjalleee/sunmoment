// Ronde 6, groep AG (prestaties en batterij): wat een achtergrondronde
// aan de telefoon vraagt, geteld.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'invalshoeken_groep_g_test.dart' show Scenario, nlSun, sunny;

Settings _full() => nlSun()
  ..eveningNotification = true
  ..startNudge = true;

/// Runs [runs] pipelines after the install and gives the platform calls
/// of each run (method name → count; 'n.' notifications, 'w.' widget).
Future<List<Map<String, int>>> _callsPerRun(int runs,
    {Future<void> Function()? between}) async {
  final sc = Scenario(_full, sunny, DateTime(2027, 6, 10, 6, 0));
  await sc.setUp();
  final counts = <String, int>{};
  final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  m.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      (call) async {
    counts['n.${call.method}'] = (counts['n.${call.method}'] ?? 0) + 1;
    return sc.phone.handle(call);
  });
  m.setMockMethodCallHandler(const MethodChannel('app.sunmoment/widget'),
      (call) async {
    counts['w.${call.method}'] = (counts['w.${call.method}'] ?? 0) + 1;
    return null;
  });
  final out = <Map<String, int>>[];
  try {
    await sc.run(() async {
      await sc.install();
      for (var k = 0; k < runs; k++) {
        counts.clear();
        if (k > 0) await between?.call();
        await runMorningPipeline();
        out.add(Map.of(counts));
      }
    });
  } finally {
    sc.tearDown();
  }
  return out;
}

void main() {
  test('AG2: the channels are made once per isolate, not at every message',
      () async {
    Notifications.debugForgetChannels();
    final runs = await _callsPerRun(2);
    // Made at the install already: a run asks Android nothing for them
    // (it asked twice per message planned: 4 calls a run).
    expect(runs[0]['n.createNotificationChannel'], isNull);
    expect(runs[1]['n.createNotificationChannel'], isNull);
    // The messages themselves are still planned at every run.
    expect(runs[1]['n.zonedSchedule'], greaterThan(0));
  });

  test('AG2: another language renames them (made again)', () async {
    Notifications.debugForgetChannels();
    final runs = await _callsPerRun(2, between: () async {
      final s = (await Settings.load())!..language = AppLanguage.de;
      await s.save();
    });
    expect(runs[1]['n.createNotificationChannel'], 2);
    useLanguage(AppLanguage.nl);
  });
}
