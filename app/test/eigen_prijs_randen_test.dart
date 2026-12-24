// Job 8 (own checks, 20 December 2026): edge cases of the price files
// (DayPrices.parse in lib/data/day_prices.dart). The clock changes in
// 2027 in Central Europe: 28 March (23 hours) and 31 October (25 hours).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/day_prices.dart';

String _file(String zone, String day, String start, int step, List<num> p,
        {String? unit}) =>
    jsonEncode({
      'v': 1,
      'zone': zone,
      'day': day,
      'start': start,
      'step': step,
      'p': p,
      'unit': ?unit,
    });

void main() {
  test('short day 28-3-2027: 92 quarter hours from 23:00 UTC', () {
    final d = DayPrices.parse(_file('DK1', '2027-03-28',
        '2027-03-27T23:00:00Z', 15, List.filled(92, 50)));
    expect(d.endUtc, DateTime.utc(2027, 3, 28, 22));
  });
  test('short day with 96 quarter hours is no whole day', () {
    expect(
        () => DayPrices.parse(_file('DK1', '2027-03-28',
            '2027-03-27T23:00:00Z', 15, List.filled(96, 50))),
        throwsFormatException);
  });
  test('long day 31-10-2027: 100 quarter hours from 22:00 UTC', () {
    final d = DayPrices.parse(_file('DK1', '2027-10-31',
        '2027-10-30T22:00:00Z', 15, List.filled(100, 50)));
    expect(d.endUtc, DateTime.utc(2027, 10, 31, 23));
  });
  test('the day after the switch starts at 23:00 UTC again', () {
    expect(
        () => DayPrices.parse(_file('DK1', '2027-11-01',
            '2027-10-31T22:00:00Z', 15, List.filled(96, 50))),
        throwsFormatException);
    DayPrices.parse(_file(
        'DK1', '2027-11-01', '2027-10-31T23:00:00Z', 15, List.filled(96, 50)));
  });
  test('negative prices and a price at the plausible limit are prices', () {
    final p = List<num>.filled(24, -500);
    p[3] = -kMaxPlausiblePrice;
    final d = DayPrices.parse(
        _file('DE-LU', '2027-05-01', '2027-04-30T22:00:00Z', 60, p));
    expect(d.prices[3], -kMaxPlausiblePrice);
    expect(d.prices.first, -500);
  });
  test('beyond the plausible limit is a broken file', () {
    final p = List<num>.filled(24, 10);
    p[0] = kMaxPlausiblePrice + 1;
    expect(
        () => DayPrices.parse(
            _file('DE-LU', '2027-05-01', '2027-04-30T22:00:00Z', 60, p)),
        throwsFormatException);
  });
  test('NEM keeps no summer time: 48 half hours from 14:00 UTC all year', () {
    for (final day in ['2027-01-15', '2027-07-15']) {
      final prev = DateTime.parse(day).subtract(const Duration(days: 1));
      final start =
          '${prev.toIso8601String().substring(0, 10)}T14:00:00Z';
      DayPrices.parse(_file('NSW1', day, start, 30, List.filled(48, 80),
          unit: 'AUD/MWh'));
    }
  });
  test('a NEM file in EUR is refused', () {
    expect(
        () => DayPrices.parse(_file('NSW1', '2027-01-15',
            '2027-01-14T14:00:00Z', 30, List.filled(48, 80),
            unit: 'EUR/MWh')),
        throwsFormatException);
  });
}
