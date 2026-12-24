// Review 6, §21.10 (round 3): the start time in the technical info.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/start_time.dart';
import 'package:sunmoment/feedback/system.dart';

String text() => diagnosticsText(const Diagnostics(
      app: SystemInfo(
          versionName: '1', versionCode: 1, android: '15', sdk: 35,
          device: 'd'),
      settings: null,
      notificationsAllowed: true,
      batteryUnrestricted: true,
      morningScheduled: true,
      lastForecastUtc: null,
      lastBackgroundRunUtc: null,
      errorCounts: {'bg.prices': (n: 2, last: '2026-11-13')},
    ));

void main() {
  test('no first frame yet: a dash', () {
    markAppStart();
    expect(startToFirstFrameMs, isNull);
    expect(text(), contains('start: -'));
    expect(text(), contains('errors per place: bg.prices 2× (2026-11-13)'));
  });

  test('after the first frame: the milliseconds, once', () async {
    markAppStart();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    markFirstFrame();
    final ms = startToFirstFrameMs!;
    expect(ms, greaterThanOrEqualTo(15));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    markFirstFrame();
    expect(startToFirstFrameMs, ms);
    expect(text(), contains('start: $ms ms from Dart start to first frame'));
  });
}
