import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/ui/today/today_controller.dart';

void main() {
  final older = DateTime.utc(2026, 12, 11, 8);
  final newer = DateTime.utc(2026, 12, 11, 9);

  test('a late older forecast does not replace a newer one', () {
    expect(
        TodayController.lateForecastWins(
            lastFetchedAt: newer, lastTypical: false, lateFetchedAt: older),
        isFalse);
    expect(
        TodayController.lateForecastWins(
            lastFetchedAt: newer, lastTypical: false, lateFetchedAt: newer),
        isFalse);
  });

  test('a late newer forecast replaces the cache or the typical day', () {
    expect(
        TodayController.lateForecastWins(
            lastFetchedAt: older, lastTypical: false, lateFetchedAt: newer),
        isTrue);
    expect(
        TodayController.lateForecastWins(
            lastFetchedAt: newer, lastTypical: true, lateFetchedAt: older),
        isTrue);
    expect(
        TodayController.lateForecastWins(
            lastFetchedAt: null, lastTypical: false, lateFetchedAt: older),
        isTrue);
  });
}
