// The car's advice: prices that begin later than now, a gap in the
// prices, a day of only dear grid-tariff quarters, runs on the price, the
// "te kort" amount, US 120 V on the sun and the sentence joint in Japanese.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/ev_charge_impl2_4_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/flex_card.dart' show evRestLineText;

List<PriceHour> _slots(DateTime from, int hours,
    {required double Function(int h) price,
    bool peak = false,
    int? skip}) {
  final start = placeToUtc(from);
  return [
    for (var i = 0; i < hours; i++)
      if (i != skip)
        PriceHour(
            startUtc: start.add(Duration(hours: i)),
            endUtc: start.add(Duration(hours: i + 1)),
            mean: price((from.hour + i) % 24),
            rank: price((from.hour + i) % 24) < 50
                ? PriceRank.cheap
                : PriceRank.normal,
            tariffPeak: peak),
  ];
}

double _night(int h) => h >= 22 || h < 6 ? 10 : 100;

void main() {
  tearDown(() {
    gridVoltsByCountryEnabled = kGridVoltsByCountry;
    useLanguage(AppLanguage.nl);
  });

  test('only tomorrow\'s prices at 20:00: no advice, prices not yet', () {
    final now = placeToUtc(DateTime(2026, 12, 10, 20));
    final slots = _slots(DateTime(2026, 12, 11), 24, price: _night);
    final by = evReadyBy(now, 7);
    expect(
        evCheapAdvice(
            slots: slots,
            nowUtc: now,
            readyByUtc: by,
            need: const Duration(hours: 2)),
        isNull);
    expect(evNoAdviceReason(slots: slots, nowUtc: now, readyByUtc: by),
        EvNoAdvice.noPricesYet);
  });

  test('a gap in the prices is a gap, not "prices later"', () {
    final from = DateTime(2026, 12, 10, 20);
    final now = placeToUtc(from);
    final slots = _slots(from, 14, price: _night, skip: 6);
    expect(
        evNoAdviceReason(
            slots: slots, nowUtc: now, readyByUtc: evReadyBy(now, 7)),
        EvNoAdvice.gap);
  });

  test('every quarter a dear grid quarter: more than one quarter', () {
    final from = DateTime(2026, 12, 10, 20);
    final now = placeToUtc(from);
    final a = evCheapAdvice(
        slots: _slots(from, 14, price: _night, peak: true),
        nowUtc: now,
        readyByUtc: evReadyBy(now, 7));
    if (a != null) {
      expect(a.toUtc.difference(a.fromUtc),
          greaterThan(const Duration(minutes: 15)));
    }
  });

  test('with kWh the window goes next to a run in the cheapest hours', () {
    final from = DateTime(2026, 12, 10, 20);
    final now = placeToUtc(from);
    // Cheap 22-06, all one price; a run at 22-00, the earliest stretch.
    final slots = _slots(from, 14, price: _night);
    final run = CheapRun(const ['wasmachine'],
        placeToUtc(DateTime(2026, 12, 10, 22)),
        placeToUtc(DateTime(2026, 12, 11)));
    final by = evReadyBy(now, 7);
    final plain = evCheapAdvice(
        slots: slots,
        nowUtc: now,
        readyByUtc: by,
        need: const Duration(hours: 2))!;
    expect(evOverlapsRuns(plain, [run]), isTrue);
    final a = evCheapAdvice(
        slots: slots,
        nowUtc: now,
        readyByUtc: by,
        need: const Duration(hours: 2),
        avoid: [run])!;
    expect(evOverlapsRuns(a, [run]), isFalse);
    expect(a.toUtc.difference(a.fromUtc), const Duration(hours: 2));
  });

  test('"te kort": what fits is shown below the amount asked', () {
    // 10 kWh, 3 x 16 A for 60 minutes: about 9.9 kWh fits.
    final fits = evKwhIn(const Duration(minutes: 60), evChargeKw(3, 16));
    expect(fits, closeTo(9.9, 0.1));
    expect(evFitsShown(fits, 10), lessThan(10));
    expect(evFitsShown(fits, 10), 9);
    expect(evFitsShown(0.4, 1), 0);
  });

  test('US, 1 phase, at most 16 A: the sun window at 120 V', () {
    gridVoltsByCountryEnabled = true;
    final start = placeToUtc(DateTime(2026, 6, 14, 10));
    final steps = [
      for (var i = 0; i < 4; i++)
        WeatherStep(
            startUtc: start.add(Duration(hours: i)),
            duration: const Duration(hours: 1),
            ghi: 800,
            dni: 700,
            dhi: 100,
            temperatureC: 20,
            windMs: 2),
    ];
    final ev = evAdvice(
        steps: steps,
        residual: const [5, 5, 5, 5],
        verdict: DayVerdict.zonnig,
        phases: 1,
        maxAmps: 16,
        cc: 'US')!;
    expect(ev.amps, 16);
    final hours = ev.toUtc.difference(ev.fromUtc).inMinutes / 60;
    expect(ev.kwh, closeTo(evChargeKw(1, 16, cc: 'US') * hours, 1e-6));
    final left = residualAfterEv(steps, const [5, 5, 5, 5], ev, 1, cc: 'US');
    expect(left.first, closeTo(5 - evChargeKw(1, 16, cc: 'US'), 1e-6));
  });

  test('Japanese: no space between the car\'s rest sentences', () {
    useLanguage(AppLanguage.ja);
    final from = DateTime(2026, 12, 10, 6);
    final now = placeToUtc(from);
    final line = evRestLineText(30,
        slots: _slots(from, 4, price: _night),
        nowUtc: now,
        readyHour: 7,
        chargeKw: 3.7);
    expect(line, contains(S.zinTussen.isEmpty ? '。' : ''));
    expect(line.contains('。 '), isFalse);
  });
}
