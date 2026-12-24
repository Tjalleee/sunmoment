// SM-027: a linked meter's reading (core/live_reading.dart) and the own
// sun measured from it (core/measured_sun.dart) at their edges, next to
// review_live_measured_sun_test.dart (which covers the freshness bounds,
// 0→50 kW with a quiet grid, negative panels alone, and one missing
// value). Here: what a stale or future reading does to "vol om", jumps
// on the grid and the battery, negative sun next to other values, and a
// whole series with gaps as the live service adds it up.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measured_sun.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/ui/today/live_line.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  final now = DateTime.utc(2027, 6, 10, 11);
  LiveReading reading(DateTime at,
          {double? pv,
          double? grid,
          double? battery,
          double? soc}) =>
      LiveReading(
          at: at,
          source: 'Test',
          pvW: pv,
          gridW: grid,
          batteryW: battery,
          batterySocPct: soc);

  group('an old or a future reading', () {
    test('an hour old, charging: no line, so no "vol om" in the past', () {
      final r = reading(now.subtract(const Duration(hours: 1)),
          pv: 4000, grid: 0, battery: -2000, soc: 50);
      // The sum itself counts from the reading's moment: in the past.
      final full = batteryFullAt(r, 10);
      expect(full, isNotNull);
      expect(full!.isBefore(now.add(const Duration(hours: 2))), isTrue);
      // What reaches the user is gated on freshness.
      expect(liveLine(r, now), isNull);
      expect(liveLineText(r, now, batteryKwh: 10), isNull);
      expect(lessSunThanExpected(r, now, 3.0), isFalse);
    });

    test('an hour in the future: no line and no measured sun', () {
      final r = reading(now.add(const Duration(hours: 1)),
          pv: 4000, grid: -3000, soc: 50, battery: -1000);
      expect(liveLine(r, now), isNull);
      expect(liveLineText(r, now, batteryKwh: 10), isNull);
      // From a reading now to one an hour ahead: too far apart.
      expect(ownSunWh(reading(now, pv: 4000, grid: 0), r, now, r.at), 0);
      // Out of order (the future one first): nothing.
      expect(ownSunWh(r, reading(now, pv: 4000, grid: 0), now, r.at), 0);
    });

    test('two readings at the same moment: nothing, never a division', () {
      final a = reading(now, pv: 3000, grid: 0);
      final b = reading(now, pv: 3000, grid: 0);
      expect(ownSunWh(a, b, now, now.add(const Duration(hours: 1))), 0);
    });

    test('a reading inside the window counts only the part inside it', () {
      final a = reading(now, pv: 3600, grid: 0);
      final b = reading(now.add(const Duration(minutes: 2)), pv: 3600, grid: 0);
      final half = now.add(const Duration(minutes: 1));
      expect(ownSunWh(a, b, half, half.add(const Duration(hours: 1))),
          closeTo(60, 1e-9));
      // A window that ended before the readings: nothing.
      expect(ownSunWh(a, b, now.subtract(const Duration(hours: 2)), now), 0);
    });
  });

  group('a jump from 0 to 50 kW', () {
    test('feed-in jumps to 50 kW: stated, no measured sun from export', () {
      final a = reading(now, pv: 0, grid: 300);
      final b = reading(now.add(const Duration(minutes: 1)),
          pv: 50000, grid: -50000);
      expect(ownSunW(b), 0);
      expect(ownSunWh(a, b, now, b.at), 0);
      final l = liveLine(b, b.at)!;
      expect(l.power, LivePower.surplus);
      expect(l.kw, 50);
      expect(l.kw.isFinite, isTrue);
    });

    test('beyond 100 kW the value is dropped, not shown', () {
      final r = reading(now, pv: 150000, grid: -150000);
      expect(r.pvW, isNull);
      expect(r.gridW, isNull);
      expect(liveLine(r, now), isNull);
      expect(ownSunW(r), isNull);
    });

    test('the battery jumps to 50 kW charging: a "vol om" in the future',
        () {
      final r = reading(now, pv: 52000, grid: 0, battery: -50000, soc: 10);
      final full = batteryFullAt(r, 10)!;
      expect(full.isAfter(now), isTrue);
      expect(full.difference(now), lessThanOrEqualTo(const Duration(minutes: 15)));
      // All of the sun went into the battery: not used at home.
      expect(ownSunW(r), 2000);
    });

    test('a battery that charges with the grid is not own sun', () {
      final r = reading(now, pv: 0, grid: 50000, battery: -50000, soc: 40);
      expect(ownSunW(r), 0);
    });
  });

  group('negative sun', () {
    test('negative panels with a grid and a battery: never above 0 W', () {
      for (final grid in [-2000.0, 0.0, 2000.0]) {
        for (final battery in [-1500.0, 0.0, 1500.0]) {
          final r = reading(now, pv: -800, grid: grid, battery: battery);
          // Verbeteringen E (E32): −800 W is no panels value at all now
          // (null: not known), never positive sun.
          expect(r.pvW, isNull);
          expect(ownSunW(r) ?? 0, 0, reason: 'grid $grid battery $battery');
        }
      }
    });

    test('negative panels never become "panelen geven nu"', () {
      final r = reading(now, pv: -5000);
      expect(liveLine(r, now), isNull);
      expect(liveLineText(r, now), isNull);
    });

    test('negative panels with feed-in: the line is about the grid only',
        () {
      final r = reading(now, pv: -500, grid: -1200);
      final l = liveLine(r, now)!;
      expect(l.power, LivePower.surplus);
      expect(l.kw, closeTo(1.2, 1e-9));
    });

    test('a battery charge above 100 % or below 0 % is not a charge', () {
      for (final soc in [-5.0, 100.5, 250.0, double.nan, double.infinity]) {
        final r = reading(now, pv: 3000, battery: -2000, soc: soc);
        expect(r.batterySocPct, isNull, reason: '$soc');
        expect(batteryFullAt(r, 10), isNull, reason: '$soc');
      }
      // No size, a size of 0 or below: no "vol om".
      final r = reading(now, pv: 3000, battery: -2000, soc: 50);
      expect(batteryFullAt(r, null), isNull);
      expect(batteryFullAt(r, 0), isNull);
      expect(batteryFullAt(r, -10), isNull);
    });
  });

  group('missing readings between real ones', () {
    test('a series with gaps adds up to a finite, bounded amount', () {
      // Every 30 s for an hour; every other reading lacks the panels or
      // the grid, every fifth is skipped (a missed round).
      final rs = <LiveReading>[];
      for (var i = 0; i <= 120; i++) {
        if (i % 5 == 4) continue;
        final at = now.add(Duration(seconds: 30 * i));
        rs.add(i.isEven
            ? reading(at, pv: 3000, grid: -500)
            : i % 3 == 0
                ? reading(at, grid: -500)
                : reading(at, pv: 3000));
      }
      final end = now.add(const Duration(hours: 1));
      var wh = 0.0;
      for (var i = 1; i < rs.length; i++) {
        final add = ownSunWh(rs[i - 1], rs[i], now, end);
        expect(add.isFinite, isTrue);
        expect(add, greaterThanOrEqualTo(0));
        wh += add;
      }
      // Never more than the own sun all hour long (2500 W for an hour).
      expect(wh, lessThanOrEqualTo(2500 + 1e-9));
      expect(wh, greaterThan(0));
    });

    test('a gap longer than two minutes is not filled in', () {
      final a = reading(now, pv: 3000, grid: 0);
      final b = reading(now.add(const Duration(minutes: 2, seconds: 1)),
          pv: 3000, grid: 0);
      expect(ownSunWh(a, b, now, b.at), 0);
    });

    test('an empty reading between two real ones: the line drops out', () {
      final a = reading(now, pv: 3000, grid: -1500);
      final gap = LiveReading(
          at: now.add(const Duration(seconds: 30)),
          source: 'Test',
          pvW: double.nan,
          gridW: double.nan);
      final c = reading(now.add(const Duration(minutes: 1)),
          pv: 3000, grid: -1500);
      expect(liveLine(a, a.at)!.power, LivePower.surplus);
      expect(gap.isEmpty, isTrue);
      expect(liveLine(gap, gap.at), isNull);
      expect(liveLine(c, c.at)!.power, LivePower.surplus);
      // Through the empty one: nothing counted for its half.
      expect(ownSunWh(gap, c, now, c.at), 0);
      expect(ownSunWh(a, gap, now, c.at), closeTo(1500 / 120, 1e-9));
    });

    test('a meter of only the grid never claims own sun', () {
      final a = reading(now, grid: -2000);
      final b = reading(now.add(const Duration(minutes: 1)), grid: 3000);
      expect(ownSunW(a), isNull);
      expect(ownSunWh(a, b, now, b.at), 0);
      expect(lessSunThanExpected(a, now, 3.0), isFalse);
    });
  });
}
