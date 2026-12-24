import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sunmoment/core/single_flight.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/os_http.dart';

void main() {
  test('SingleFlight: the queued run does the last joined job', () async {
    final sf = SingleFlight();
    final gate = Completer<void>();
    final ran = <String>[];
    final a = sf.run(() async {
      ran.add('a');
      await gate.future;
    });
    final b = sf.run(() async => ran.add('b'));
    final c = sf.run(() async => ran.add('c'));
    gate.complete();
    await Future.wait([a, b, c]);
    expect(ran, ['a', 'c']);
  });

  test('User-Agent names the real platform', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(appUserAgent, 'SunMoment (Linux app)');
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(appUserAgent, 'SunMoment (iOS app)');
    debugDefaultTargetPlatformOverride = null;
  });

  test('fetchDayPrices never throws on a store that cannot be read',
      () async {
    final store = PriceFileStore(
        () async => throw StateError('disk'), (_) async {});
    final client = MockClient((_) async => http.Response('', 404));
    final p = await fetchDayPrices(PriceZone.values.first, '2026-12-04',
        client: client, store: store, baseUrl: 'https://example.invalid');
    expect(p, isNull);
  });
}
