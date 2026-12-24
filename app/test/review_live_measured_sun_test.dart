// Review review: copy to app/test/ before running flutter test.
// Source: beginnings, the work branch
// Fixed UTC clock; no network or device required.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measured_sun.dart';

void main() {
  final now = DateTime.utc(2026, 12, 19, 12);
  LiveReading reading(DateTime at, {double? pv, double? grid}) =>
      LiveReading(at: at, source: 'Review fixture', pvW: pv, gridW: grid);

  test('hour-old reading cannot produce live advice', () {
    final r = reading(now.subtract(const Duration(hours: 1)), pv: 3000, grid: -2000);
    expect(r.freshAt(now), isFalse);
    expect(liveLine(r, now), isNull);
    expect(ownSunWh(r, reading(now, pv: 3000, grid: 0), r.at, now), 0);
  });

  test('wrong device clock: future reading is not live', () {
    final r = reading(now.add(const Duration(minutes: 5)), pv: 3000, grid: -2000);
    expect(r.freshAt(now), isFalse);
    expect(liveLine(r, now), isNull);
    expect(ownSunWh(r, reading(now, pv: 1000, grid: 0), now, r.at), 0);
  });

  test('freshness boundaries include two minutes old and one minute ahead', () {
    expect(reading(now.subtract(const Duration(minutes: 2))).freshAt(now), isTrue);
    expect(reading(now.subtract(const Duration(minutes: 2, seconds: 1))).freshAt(now), isFalse);
    expect(reading(now.add(const Duration(minutes: 1))).freshAt(now), isTrue);
    expect(reading(now.add(const Duration(minutes: 1, seconds: 1))).freshAt(now), isFalse);
  });

  test('0 to 50 kW: finite units and bounded measured interval', () {
    final a = reading(now, pv: 0, grid: 0);
    final b = reading(now.add(const Duration(minutes: 1)), pv: 50000, grid: 0);
    expect(ownSunW(a), 0);
    expect(ownSunW(b), 50000);
    final wh = ownSunWh(a, b, now, b.at);
    expect(wh.isFinite, isTrue);
    expect(wh, closeTo(50000 / 120, 0.001));
    expect(liveLine(a, now), isNull);
    expect(liveLine(b, b.at), isNull); // grid is known and quiet
    final panelsOnly = reading(b.at, pv: 50000);
    expect(liveLine(panelsOnly, b.at)?.kw, 50);
  });

  test('negative PV never becomes positive measured sun', () {
    final a = reading(now, pv: -500, grid: 0);
    final b = reading(now.add(const Duration(minutes: 1)), pv: -500, grid: 0);
    // E32: −500 W is no value at all now (null), never positive sun.
    expect(ownSunW(a) ?? 0, 0);
    expect(ownSunWh(a, b, now, b.at), 0);
    expect(liveLine(a, now), isNull);
  });

  test('negative PV should be rejected as invalid, not treated as known', () {
    final r = reading(now, pv: -500);
    expect(r.pvW, isNull);
    expect(r.isEmpty, isTrue);
  });

  test('alternating missing and valid measurements do not invent a zero', () {
    final a = reading(now, pv: 1200, grid: 0);
    final b = reading(now.add(const Duration(minutes: 1)), grid: 0);
    final c = reading(now.add(const Duration(minutes: 2)), pv: 2400, grid: 0);
    final d = reading(now.add(const Duration(minutes: 3)), pv: 2400);
    expect(ownSunW(b), isNull);
    expect(ownSunW(d), isNull);
    expect(ownSunWh(a, b, now, d.at), closeTo(20, 0.001));
    expect(ownSunWh(b, c, now, d.at), 0);
    expect(ownSunWh(c, d, now, d.at), closeTo(40, 0.001));
  });

  test('missing readings should not be reported as fully measured energy', () {
    final a = reading(now, pv: 1200, grid: 0);
    final b = reading(now.add(const Duration(minutes: 1)), grid: 0);
    expect(ownSunWh(a, b, now, b.at), 0);
  }, skip: 'Review policy: current documented hold-last-value estimates 20 Wh; decide whether measured label permits this.');

  test('nonfinite and out-of-range values are discarded', () {
    for (final value in [double.nan, double.infinity, double.negativeInfinity, 100001.0]) {
      final r = reading(now, pv: value, grid: value);
      expect(r.isEmpty, isTrue);
      expect(liveLine(r, now), isNull);
      expect(ownSunW(r), isNull);
    }
  });
}
