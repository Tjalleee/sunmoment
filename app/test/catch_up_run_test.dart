// 11.19.1: on Android, a pipeline without any forecast (offline, no
// cache yet) registers one catch-up run that waits for a network; with a
// cache it does not.

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler/registration.dart';
import 'package:sunmoment/data/forecast_cache.dart';

import 'invalshoeken_groep_g_test.dart' show Scenario, nlSun, sunny;

void main() {
  late Future<void> Function() old;
  var calls = 0;
  setUp(() {
    old = registerCatchUp;
    calls = 0;
    registerCatchUp = () async => calls++;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });
  tearDown(() {
    registerCatchUp = old;
    debugDefaultTargetPlatformOverride = null;
  });

  test('no forecast at all: one catch-up run', () async {
    final start = DateTime(2028, 5, 8, 9, 0);
    final sc = Scenario(nlSun, sunny, start, offline: {'2028-05-08'});
    await sc.setUp();
    try {
      await sc.run(() async {
        await sc.install();
        expect(await ForecastCache.load(), isNull);
      });
    } finally {
      sc.tearDown();
    }
    expect(calls, greaterThan(0));
  });

  test('with a cache: no catch-up run', () async {
    final start = DateTime(2028, 5, 8, 9, 0);
    final sc = Scenario(nlSun, sunny, start, offline: {'2028-05-09'});
    await sc.setUp();
    try {
      await sc.run(() async {
        await sc.install();
        await sc.step(DateTime(2028, 5, 9, 5, 15));
        expect(await ForecastCache.load(), isNotNull);
      });
    } finally {
      sc.tearDown();
    }
    expect(calls, 0);
  });

  test('a forecast too old to use: one catch-up run', () async {
    final start = DateTime(2028, 5, 8, 9, 0);
    final sc = Scenario(nlSun, sunny, start, offline: {
      '2028-05-09', '2028-05-10', '2028-05-11', '2028-05-12', '2028-05-13',
    });
    await sc.setUp();
    try {
      await sc.run(() async {
        await sc.install();
        calls = 0;
        await sc.step(DateTime(2028, 5, 12, 5, 15));
        final cache = await ForecastCache.load();
        expect(cache, isNotNull);
        expect(cache!.isUsable, isFalse);
      });
    } finally {
      sc.tearDown();
    }
    expect(calls, greaterThan(0));
  });
}
