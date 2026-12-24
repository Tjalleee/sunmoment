// Review 8.9.1: one more background run when tomorrow's hourly prices
// were not in yet.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler.dart';

void main() {
  Duration? d(
          {bool missing = true,
          bool hourly = true,
          int hour = 18,
          bool retry = false}) =>
      priceRetryDelay(
          tomorrowMissing: missing,
          hourly: hourly,
          placeNow: DateTime(2026, 12, 11, hour, 5),
          isRetry: retry);

  test('missing at 18:05 with hourly prices: again in 90 minutes', () {
    expect(d(), const Duration(minutes: 90));
    expect(kPriceRetryTask, 'prices_retry');
  });

  test('no retry: prices in, no hourly prices, 21:00 or later, a retry', () {
    expect(d(missing: false), isNull);
    expect(d(hourly: false), isNull);
    expect(d(hour: 21), isNull);
    expect(d(hour: 23), isNull);
    expect(d(retry: true), isNull);
    expect(d(hour: 20), isNotNull);
  });
}
