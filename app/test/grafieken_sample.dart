// Grafieken: sample data for the chart tests (test/grafieken_screen_test.dart)
// and the screenshots (test_screenshots/grafieken_screens_test.dart). Not a
// test itself. Times on Amsterdam's clock ([usePlaceZone] first).
import 'dart:math' as math;

import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measure_history.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/today/today_model.dart';

/// 21 December 2026, 14:30 in Amsterdam.
final grafiekNow = DateTime.utc(2026, 12, 21, 13, 30);

/// Midnight of [day] December 2026 in Amsterdam (UTC+1 in winter).
DateTime grafiekMidnight(int day) => DateTime.utc(2026, 12, day - 1, 23);

/// The sun of a winter day in W at [minuteOfDay] (local): highest
/// (3000 W) at 13:10.
double grafiekSun(int minuteOfDay) {
  const peak = 13 * 60 + 10;
  final x = (minuteOfDay - peak) / 200;
  return math.max(0, 3000 * (1 - x * x));
}

/// Readings every minute from yesterday 07:00 to now, with a gap of half
/// an hour today (11:00–11:30, the app closed), a car charging today
/// 09:00–10:00 and a heat pump running in cycles; days of totals for the
/// last 12 days.
MeasureHistory grafiekHistory(
    {bool battery = true, bool devices = true, bool days = true}) {
  final h = MeasureHistory();
  for (final day in [20, 21]) {
    final midnight = grafiekMidnight(day);
    for (var m = 7 * 60; m <= 20 * 60; m++) {
      final at = midnight.add(Duration(minutes: m));
      if (at.isAfter(grafiekNow)) break;
      if (day == 21 && m >= 11 * 60 && m < 11 * 60 + 30) continue;
      final pv = grafiekSun(m) * (day == 20 ? 0.7 : 1);
      final ev = devices && day == 21 && m >= 9 * 60 && m < 10 * 60
          ? 7400.0
          : 0.0;
      final hp = devices && (m ~/ 20).isEven ? 1500.0 : 0.0;
      final bat = battery ? (pv > 1500 ? -800.0 : 300.0) : null;
      final soc = battery
          ? (20 + (m - 7 * 60) / (13 * 60) * 70).clamp(0.0, 100.0)
          : null;
      final house = 400 + ev + hp;
      final grid = house - pv - (bat ?? 0);
      h.add(
          LiveReading(
              at: at,
              source: 'Test',
              gridW: grid,
              pvW: pv,
              batteryW: bat,
              batterySocPct: soc,
              evChargeW: devices ? ev : null,
              heatPumpW: devices ? hp : null),
          atUtc: at);
    }
  }
  if (days) {
    for (var d = 9; d <= 19; d++) {
      h.days['2026-12-${d.toString().padLeft(2, '0')}'] = MeasureDay(
          sun: 2 + (d % 4) * 1.5,
          gridIn: 6 - (d % 3),
          gridOut: (d % 4) * 0.8,
          seen: {'sun', 'grid'});
    }
  } else {
    h.days.clear();
  }
  return h;
}

/// The hourly prices of [day] December, cheap at night, dear in the
/// evening, below zero at 13:00. [quarters]: each hour in four steps.
/// Group K (round 3): ranked by the app's own [rankHours] (the cheapest
/// quarter cheap, the dearest quarter expensive, below zero cheap), not
/// by hand: the hand-made ranks called 12:00 and 14:00 cheap at about
/// € 0,33, above the day's mean, so the demo painted a dear hour in the
/// cheap colour.
List<PriceHour> grafiekPrices(int day, {bool quarters = false}) {
  final start = grafiekMidnight(day);
  double mean(int i) =>
      i == 13 ? -12 : 60 + 70 * math.sin((i - 9) / 24 * 2 * math.pi);
  final ranked = rankHours(DayPrices(
      zone: PriceZone.nl.code,
      day: '2026-12-${day.toString().padLeft(2, '0')}',
      startUtc: start,
      step: const Duration(hours: 1),
      prices: [for (var i = 0; i < 24; i++) mean(i)]));
  return [
    for (var i = 0; i < 24; i++)
      PriceHour(
        startUtc: start.add(Duration(hours: i)),
        endUtc: start.add(Duration(hours: i + 1)),
        mean: mean(i),
        rank: ranked[i].rank,
        steps: quarters
            ? [for (var k = 0; k < 4; k++) 50.0 + i * 3 + k * 2]
            : const [],
      ),
  ];
}

/// Today's forecast (a little more than measured) and the plan's best
/// hours, 12:00–14:30.
DayData grafiekToday() {
  final midnight = grafiekMidnight(21);
  final steps = [
    for (var i = 0; i < 96; i++)
      WeatherStep(
          startUtc: midnight.add(Duration(minutes: 15 * i)),
          duration: const Duration(minutes: 15),
          ghi: 100,
          dni: 0,
          dhi: 100,
          temperatureC: 5,
          windMs: 2),
  ];
  return DayData(
      DateTime(2026, 12, 21),
      steps,
      [for (var i = 0; i < 96; i++) grafiekSun(15 * i + 7) * 1.15 / 1000],
      DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: midnight.add(const Duration(hours: 12)),
          windowEndUtc: midnight.add(const Duration(hours: 14, minutes: 30)),
          maxSurplusKw: 2,
          runs: const []),
      null);
}

Settings grafiekSettings({AllInFormula? allIn}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    dynamicContract: true,
    allInFormula: allIn);
