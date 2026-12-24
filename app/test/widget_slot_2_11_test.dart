// Widget op het startscherm (ronde 2, gebied 11): saveWidgetDays and a
// tap in one queue, today's sun slot ends at midnight, and the price
// widget without appliances says so.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/widget_slot_2_11_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('a tap during saveWidgetDays is not written away', () async {
    SharedPreferences.setMockInitialValues({});
    final day = DateTime(2026, 6, 10);
    final start = placeToUtc(day);
    final w = WidgetDay(
        titleBefore: 'a',
        titleOnDay: 'b',
        line: 'x',
        dayStartUtc: start,
        untilUtc: start.add(const Duration(hours: 23)),
        runs: const [
          WidgetRun('wasmachine', 'Wasmachine 10:00', '10:00'),
          WidgetRun('vaatwasser', 'Vaatwasser 12:00', '12:00'),
        ]);
    final save = saveWidgetDays(
        today: w,
        tomorrow: null,
        nowLocal: DateTime(2026, 6, 10, 8),
        todayLocal: day);
    final tap = markWidgetRunDone(day, 'wasmachine');
    await Future.wait([save, tap]);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('zn_done'), contains('2026-06-10|wasmachine'));
    final ids = [
      for (final r in jsonDecode(prefs.getString('zn_today_items')!) as List)
        (r as Map)['id']
    ];
    expect(ids, ['vaatwasser']);
  });

  test("today's sun slot ends at midnight", () {
    final day = DateTime(2026, 6, 10);
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: placeToUtc(DateTime(2026, 6, 10, 10)),
        windowEndUtc: placeToUtc(DateTime(2026, 6, 10, 15)),
        maxSurplusKw: 3,
        runs: [
          PlannedRun(
              appliance: Appliance.washer,
              startUtc: placeToUtc(DateTime(2026, 6, 10, 23, 30)))
        ]);
    final midnight = placeToUtc(DateTime(2026, 6, 11));
    expect(plan.doneByUtc!.isAfter(midnight), isTrue);
    final today = widgetDay(plan, day,
        nowUtc: placeToUtc(DateTime(2026, 6, 10, 9)))!;
    expect(today.untilUtc.isAfter(midnight), isFalse);
    // The evening before: the slot is tomorrow's, kept as it was.
    final before = widgetDay(plan, day,
        nowUtc: placeToUtc(DateTime(2026, 6, 9, 20)))!;
    expect(before.untilUtc, plan.doneByUtc);
  });

  test('price widget without appliances: "geen apparaten"', () {
    final s = Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.09,
        lon: 5.12,
        applianceIds: const {})
      ..contract = const Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(23 * 60, 7 * 60)],
          currency: 'EUR')
      ..hasPanels = false;
    final w = priceWidgetDay(const PricePlan(), s, DateTime(2026, 11, 20),
        isToday: true, nowUtc: placeToUtc(DateTime(2026, 11, 20, 15)))!;
    expect(w.titleOnDay, S.geenApparaten);
  });
}
