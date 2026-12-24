// Group 22 (review 4.6.1, 4.9.1, 4.8.1): the timer's cost weighs the
// run's measured shape; a tap on the program length shows a change; the
// program length is read out in words.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/timer_duur_22_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/setup_fields.dart';

void main() {
  test('4.6.1: a dear hour on the heating part moves the start later', () {
    usePlaceZone('Europe/Amsterdam');
    DayPrices mk(DateTime d, double Function(int h) f) => DayPrices(
        zone: 'NL',
        day: isoDay(d),
        startUtc: cetMidnightUtc(DateTime.utc(d.year, d.month, d.day)),
        step: const Duration(hours: 1),
        prices: [for (var h = 0; h < 24; h++) f(h)]);
    // 22:00 heats at 60 and rinses at 40 (a plain mean of 50); 23:00
    // heats at 40 and rinses at 65 (a plain mean of 52.5). Most of a
    // wash's kWh goes in its first hour, so 23:00 costs least.
    final today = rankHours(mk(DateTime(2026, 11, 25),
        (h) => h == 22 ? 60.0 : h == 23 ? 40.0 : 70.0));
    final tomorrow = rankHours(
        mk(DateTime(2026, 11, 26), (h) => h == 0 ? 65.0 : 70.0));
    final s = Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: false,
        dynamicContract: true,
        applianceIds: {'wasmachine'},
        timersConfirmed: true);
    final now = placeToUtc(DateTime(2026, 11, 25, 16));
    withClock(Clock.fixed(now), () {
      final p = pricePlan(s, DateTime(2026, 11, 25),
          nowUtc: now, isToday: true, hours: today, nextHours: tomorrow)!;
      expect(placeTime(p.runs.single.startUtc).hour, 23);
    });
  });

  test('4.9.1: a step from the default always changes what is shown', () {
    expect(Settings.programStep(112, up: true), 135);
    expect(Settings.programStep(112, up: false), 105);
    expect(Settings.programStep(120, up: true), 135);
    expect(Settings.programStep(120, up: false), 105);
    expect(Settings.programStep(100, up: true), 105);
    expect(Settings.programStep(30, up: false), 30);
  });

  test('4.8.1: the program length in words in every language', () {
    for (final l in AppLanguage.values) {
      final t = Strings.of(l).duurVoluit(135);
      expect(t, isNotEmpty);
      expect(t, isNot(contains('min ')), reason: l.name);
    }
    expect(Strings.of(AppLanguage.nl).duurVoluit(135), '2 uur en 15 minuten');
    expect(Strings.of(AppLanguage.en).duurVoluit(60), '1 hour');
  });

  testWidgets('4.8.1 + 4.9.1: one tap changes the value; it is read in words',
      (tester) async {
    useLanguage(AppLanguage.nl);
    var m = 112;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: StatefulBuilder(
                builder: (c, set) => Column(
                    children: TimerFields.programRow(
                        m, (v) => set(() => m = v)))))));
    final value = find.descendant(
        of: find.byKey(const ValueKey('programma_duur')),
        matching: find.text('2 uur'));
    expect(value, findsOneWidget);
    await tester.tap(find.byTooltip('+${S.duurKort(15)}'));
    await tester.pump();
    expect(m, 135);
    expect(find.text('2 uur 15 min'), findsOneWidget);
    expect(find.bySemanticsLabel('2 uur en 15 minuten'),
        findsOneWidget);
  });
}
