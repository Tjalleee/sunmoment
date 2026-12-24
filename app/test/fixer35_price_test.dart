// Fixer 35: reviewer findings on the price advice and the widget without
// panels (r91, r94, r95, r97). Each test failed before its fix.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

/// A day of quarter-hour prices: [quarter] gives the price of each step.
DayPrices _quarters(double Function(int q) quarter, String day) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: 'DE',
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [for (var q = 0; q < 96; q++) quarter(q)]);
}

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

PriceAdvice _advice(List<PriceHour> hours, DateTime day, DateTime now,
        {List<PriceHour> next = const []}) =>
    priceAdvice(
        hours: hours,
        nextHours: next,
        plan: _grey,
        appliances: [Appliance.washer, Appliance.dishwasher],
        day: day,
        nowUtc: placeToUtc(now),
        isToday: true,
        someoneHome: true,
        noticeable: kNoticeableSpread,
        timers: false);

Settings _noPanels(Contract contract) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    applianceIds: const {'wasmachine', 'vaatwasser'})
  ..contract = contract
  ..hasPanels = false;

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('r97: a quarter-hour stretch below zero', () {
    final day = DateTime(2026, 11, 23);
    // 11:15-11:45 below zero: no whole hour starts inside it.
    bool fragment(int q) => q == 45 || q == 46;

    test('is not "the cheapest of the day" when another moment is', () {
      final hours = rankHours(_quarters(
          (q) => fragment(q) ? -1.0 : (q >= 60 && q < 64 ? -20.0 : 40.0),
          '2026-11-23'));
      final a = _advice(hours, day, DateTime(2026, 11, 23, 9));
      final frag = a.negative.firstWhere(
          (n) => n.fromUtc == placeToUtc(DateTime(2026, 11, 23, 11, 15)));
      expect(a.negativeNotLowest, contains(frag));
    });

    test('is the cheapest when nothing costs less', () {
      final hours = rankHours(
          _quarters((q) => fragment(q) ? -1.0 : 40.0, '2026-11-23'));
      final a = _advice(hours, day, DateTime(2026, 11, 23, 9));
      expect(a.negative, hasLength(1));
      expect(a.negativeNotLowest, isEmpty);
    });
  });

  test('r91: not "het tijdstip scheelt weinig" above a much cheaper night',
      () {
    final day = DateTime(2026, 11, 23);
    final hours = rankHours(_quarters((q) => 80.0, '2026-11-23'));
    // Tonight 00:00-07:00 costs 0, 8 cent per kWh less.
    final next = rankHours(
        _quarters((q) => q < 28 ? 0.0 : 80.0, '2026-11-24'));
    final a = _advice(hours, day, DateTime(2026, 11, 23, 22, 30), next: next);
    expect(a.cheapest, isNotEmpty);
    expect(a.flat, isFalse);
  });

  group('the widget without panels', () {
    final today = DateTime(2026, 11, 20);
    final seen = placeToUtc(DateTime(2026, 11, 20, 15));

    test('r95: "Weet ik niet" never says the time does not matter', () {
      final s = _noPanels(const Contract(kind: ContractKind.unknown));
      for (final isToday in [true, false]) {
        expect(
            priceWidgetDay(const PricePlan(flat: true), s, today,
                isToday: isToday, nowUtc: seen),
            isNull);
      }
      // One known price all day: still the calm fact.
      final single = _noPanels(const Contract(kind: ContractKind.single));
      expect(
          priceWidgetDay(const PricePlan(flat: true), single, today,
                  isToday: true, nowUtc: seen)!
              .titleOnDay,
          S.widgetTijdMaaktNietUit);
    });

    PricePlan cheapAt(int fromHour, int toHour, {bool overnight = false}) {
      final from = placeToUtc(DateTime(2026, 11, 20, fromHour));
      final to = placeToUtc(
          DateTime(2026, 11, 20 + (toHour <= fromHour ? 1 : 0), toHour));
      return PricePlan(
          runs: [
            CheapRun(const ['wasmachine'], from,
                from.add(const Duration(hours: 2)),
                overnight: overnight)
          ],
          cheapWindow: (fromUtc: from, toUtc: to));
    }

    test('r94: a stretch from 22:00 is "Vannacht goedkoop", as on Today',
        () {
      final s = _noPanels(const Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(23 * 60, 7 * 60)],
          currency: 'EUR'));
      final w = priceWidgetDay(cheapAt(23, 7), s, today,
          isToday: true, nowUtc: seen)!;
      final window = windowText(placeToUtc(DateTime(2026, 11, 20, 23)),
          placeToUtc(DateTime(2026, 11, 21, 7)));
      expect(w.titleOnDay, S.prijsVannachtTitel(window));
      // The evening before it is tomorrow's night: as before.
      expect(w.titleBefore, S.prijsGoedkoopTitel(window, isToday: false));
      // A daytime stretch keeps "Vandaag goedkoop".
      final day = priceWidgetDay(cheapAt(13, 15), s, today,
          isToday: true, nowUtc: placeToUtc(DateTime(2026, 11, 20, 9)))!;
      expect(
          day.titleOnDay,
          S.prijsGoedkoopTitel(
              windowText(placeToUtc(DateTime(2026, 11, 20, 13)),
                  placeToUtc(DateTime(2026, 11, 20, 15))),
              isToday: true));
    });
  });
}
