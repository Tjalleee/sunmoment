// Group T (250 verbeteringen, ronde 4): the phone's clock set back (by
// hand, or corrected by the network after it ran ahead). What a reader or
// the live service kept "until 10 minutes from then" was kept until the
// clock passed that moment again: an hour, or a day.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/cloud_http.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';

void main() {
  final t0 = DateTime.utc(2026, 6, 21, 12);

  test('keptWithin: only from the moment kept, never before it', () {
    const span = Duration(minutes: 10);
    expect(keptWithin(t0, t0, span), isTrue);
    expect(keptWithin(t0.add(const Duration(minutes: 9)), t0, span), isTrue);
    expect(keptWithin(t0.add(span), t0, span), isFalse);
    expect(keptWithin(t0.subtract(const Duration(hours: 1)), t0, span),
        isFalse, reason: 'the clock was set back an hour');
  });

  group('the cloud throttle', () {
    setUp(CloudThrottle.reset);
    tearDown(CloudThrottle.reset);

    Future<LiveReading> ask(DateTime at, List<DateTime> fetched) =>
        withClock(
            Clock.fixed(at),
            () => CloudThrottle.run('fox|h||k', () async {
                  fetched.add(at);
                  return LiveReading(at: at, source: 'Fox ESS', pvW: 1000);
                }));

    test('within the minute: the last answer (regression)', () async {
      final fetched = <DateTime>[];
      await ask(t0, fetched);
      await ask(t0.add(const Duration(seconds: 30)), fetched);
      expect(fetched, [t0]);
    });

    test('the clock set back an hour: asked again at once', () async {
      final fetched = <DateTime>[];
      await ask(t0, fetched);
      final back = t0.subtract(const Duration(hours: 1));
      final r = await ask(back, fetched);
      expect(fetched, [t0, back]);
      expect(r.at, back);
    });
  });

  test('a frozen meter is still seen after the clock was set back', () {
    final svc = LiveService(readers: (_) => null);
    LiveReading at(DateTime t) =>
        LiveReading(at: t, source: 'HomeWizard', gridW: 1500);
    var t = t0;
    withClock(Clock(() => t), () {
      svc.unfreeze('m', at(t));
      t = t0.subtract(const Duration(hours: 2)); // the clock set back
      svc.unfreeze('m', at(t));
      t = t.add(kLiveFrozenAfter + const Duration(seconds: 10));
      expect(svc.unfreeze('m', at(t)).gridW, isNull,
          reason: 'the same value for 10 minutes by the clock now');
    });
  });
}
