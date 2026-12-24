// Battery review: a run time just past gives no negative WorkManager
// delay, and SingleFlight.idle (pipelineIdle) waits without polling.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/single_flight.dart';

void main() {
  test('delayUntil is never negative', () {
    final now = DateTime.utc(2027, 3, 1, 4);
    expect(delayUntil(now.add(const Duration(minutes: 5)), nowUtc: now),
        const Duration(minutes: 5));
    expect(delayUntil(now.subtract(const Duration(seconds: 3)), nowUtc: now),
        Duration.zero);
  });

  test('SingleFlight.idle ends after the running and the queued job',
      () async {
    final flight = SingleFlight();
    await flight.idle;
    final first = Completer<void>();
    final second = Completer<void>();
    unawaited(flight.run(() => first.future));
    unawaited(flight.run(() => second.future).catchError((Object _) {}));
    var idle = false;
    unawaited(flight.idle.then((_) => idle = true));
    first.complete();
    await pumpEventQueue();
    expect(idle, isFalse);
    second.completeError('x');
    await pumpEventQueue();
    expect(idle, isTrue);
  });
}
