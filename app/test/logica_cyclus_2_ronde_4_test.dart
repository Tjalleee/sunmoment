// Logic cycle 2, round 4 (16 November 2026): every user situation, deeper
// (internal notes). One group per
// finding; each failed on the code before its fix. The last group walks
// combinations that were fine, so they stay fine.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/logica_cyclus_2_ronde_4_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/battery_line.dart';
import 'package:sunmoment/ui/whole_words.dart';

import 'helpers_preset.dart';

final _day = DateTime(2026, 6, 10); // a Wednesday

/// Hourly steps for [_day], [kw] from 10:00 to 16:00.
(List<WeatherStep>, List<double>) _steps(double kw) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(_day.year, _day.month, _day.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= 10 && h < 16 ? kw : 0);
  }
  return (steps, ac);
}

DayPlan _sunny({Map<String, SkipReason> skipped = const {}}) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: placeToUtc(DateTime(2026, 6, 10, 10)),
      windowEndUtc: placeToUtc(DateTime(2026, 6, 10, 16)),
      maxSurplusKw: 2.6,
      runs: const [],
      skipped: skipped,
    );

const _battery = Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5);

/// A sunny day where the washing machine has no room in the sun, with a
/// home battery: the plan sends it "uit je batterij" tonight.
DayPlan _withBatteryRun() {
  final (steps, ac) = _steps(3.0);
  final plan = _sunny(skipped: const {'wasmachine': SkipReason.noRoom});
  final b = simulateBatteryDay(_battery,
      (day: _day, steps: steps, acKw: ac, plan: plan, someoneHome: true, homeEvening: true),
      startKwh: 0,
      startFrom: BatteryStart.assumedEmpty,
      appliances: {'wasmachine': Appliance.washer});
  return plan.withBattery(b);
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() => usePlaceZone(null));

  group('1. panels + home battery + cheap night: one advice per appliance',
      () {
    test('a run "uit je batterij" gets no cheap night as well', () {
      final plan = _withBatteryRun();
      expect(plan.batteryRunOf('wasmachine'), isNotNull,
          reason: 'the setup: the battery takes the washer tonight');
      expect(plan.noRoomInSun, ['wasmachine']);
      expect(plan.noRoomForPrice, isEmpty);
      final t = planTariffDay(
          TariffSchedule(preset: presetById('nl_dubbel')), _day,
          nowUtc: placeToUtc(DateTime(2026, 6, 10, 8)),
          appliances: [Appliance.washer],
          someoneHome: true,
          sunPlan: plan,
          timers: false);
      // Before: a second row "05:00" on the cheap night, and the same in
      // the morning message's cheap line.
      expect(t.runs, isEmpty);
    });

    test('without a battery run the cheap night still comes', () {
      final plan = _sunny(skipped: const {'wasmachine': SkipReason.noRoom});
      expect(plan.noRoomForPrice, ['wasmachine']);
      final t = planTariffDay(
          TariffSchedule(preset: presetById('nl_dubbel')), _day,
          nowUtc: placeToUtc(DateTime(2026, 6, 10, 8)),
          appliances: [Appliance.washer],
          someoneHome: true,
          sunPlan: plan,
          timers: false);
      expect(t.runs.map((r) => r.applianceIds.first), ['wasmachine']);
    });

    test('hourly prices: the same rule (priceAdvice)', () {
      final plan = _withBatteryRun();
      // 24 hours, the night cheap, the evening dear.
      final hours = [
        for (var h = 0; h < 24; h++)
          PriceHour(
            startUtc: placeToUtc(DateTime(2026, 6, 10, h)),
            endUtc: placeToUtc(DateTime(2026, 6, 10, h + 1)),
            mean: h < 6 || h >= 22 ? 0.05 : 0.30,
            rank: h < 6 || h >= 22 ? PriceRank.cheap : PriceRank.normal,
          ),
      ];
      final advice = priceAdvice(
        hours: hours,
        plan: plan,
        appliances: [Appliance.washer],
        day: _day,
        nowUtc: placeToUtc(DateTime(2026, 6, 10, 8)),
        isToday: true,
        someoneHome: true,
        homecomingHour: null,
        started: const {},
        timers: false,
      );
      expect(advice.cheapest, isEmpty);
    });
  });

  group('1b. "Niet \'s nachts plannen" holds for the battery runs too', () {
    BatteryDay day({QuietHours? quiet}) {
      final (steps, ac) = _steps(3.0);
      final plan = _sunny(skipped: const {'wasmachine': SkipReason.noRoom});
      return simulateBatteryDay(_battery,
          (day: _day, steps: steps, acKw: ac, plan: plan, someoneHome: true, homeEvening: true),
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          appliances: {'wasmachine': Appliance.washer},
          quiet: quiet);
    }

    test('a run that would reach into the quiet hours is not planned', () {
      final free = day();
      final run = free.runOf('wasmachine')!;
      // The setup: from 16:00, two hours or so.
      expect(placeTime(run.startUtc).hour, 16);
      // Quiet from 17:00: the washer would still run then.
      expect(day(quiet: const QuietHours(17, 7)).runOf('wasmachine'), isNull);
      // Quiet from 22:00 (the default): it is done long before.
      expect(day(quiet: const QuietHours(22, 7)).runOf('wasmachine'),
          isNotNull);
    });

    test('planHomeBattery passes them on', () {
      final (steps, ac) = _steps(3.0);
      final plan = _sunny(skipped: const {'wasmachine': SkipReason.noRoom});
      final days = planHomeBattery(_battery,
          [(day: _day, steps: steps, acKw: ac, plan: plan, someoneHome: true, homeEvening: true)],
          appliances: {'wasmachine': Appliance.washer},
          quiet: const QuietHours(17, 7));
      expect(days.single!.runOf('wasmachine'), isNull);
    });
  });

  group('2. a dark day with a battery: no "± 0 kWh"', () {
    test('nothing goes in: plain words', () {
      final (steps, ac) = _steps(0);
      final plan = _sunny();
      final b = simulateBatteryDay(_battery,
          (day: _day, steps: steps, acKw: ac, plan: plan, someoneHome: true, homeEvening: true),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(b.chargedKwh, lessThan(kBatteryNoSunKwh));
      final text =
          BatteryPlanLine.timingText(plan.withBattery(b), lowSun: true);
      expect(text, S.accuBijnaGeenZon);
      expect(text, isNot(contains('0 kWh')));
    });

    test('a little sun keeps its number', () {
      final (steps, ac) = _steps(0.8);
      final plan = _sunny();
      final b = simulateBatteryDay(_battery,
          (day: _day, steps: steps, acKw: ac, plan: plan, someoneHome: true, homeEvening: true),
          startKwh: 0, startFrom: BatteryStart.assumedEmpty);
      expect(b.chargedKwh, greaterThan(kBatteryNoSunKwh));
      final text =
          BatteryPlanLine.timingText(plan.withBattery(b), lowSun: true)!;
      expect(text, startsWith('Je batterij raakt niet vol'));
    });

    test('every language has the line, without a number', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.accuBijnaGeenZon, isNotEmpty, reason: l.name);
        expect(S.accuBijnaGeenZon, isNot(contains('0')), reason: l.name);
      }
    });
  });

  group('3. a battery with its own panels is no inverter', () {
    LiveReading pv(String source) =>
        LiveReading(at: DateTime.utc(2026, 6, 10, 10), source: source, pvW: 1200);

    test('Zendure and Marstek: "je panelen leveren nu"', () {
      for (final b in [DeviceBrand.zendure, DeviceBrand.marstek]) {
        final t = deviceSuccessText(pv(b.label), b);
        expect(t, 'Gelukt: je panelen leveren nu 1,2 kW.');
        expect(t, isNot(contains('omvormer')));
      }
    });

    test('an inverter still names itself', () {
      expect(deviceSuccessText(pv('Fronius'), DeviceBrand.fronius),
          contains('je omvormer zegt'));
    });

    test('every language: the battery line does not name the inverter', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.koppelGeluktPanelenNu('1,2'), contains('1,2'),
            reason: l.name);
        expect(S.koppelGeluktPanelenNu('1,2'),
            isNot(S.koppelGeluktPanelen('1,2')), reason: l.name);
      }
    });
  });

  group('4. "laatst gezien" names the day when it is not today', () {
    // Inside the test, after setUp chose Amsterdam: not on the phone's clock.
    DateTime now() => placeToUtc(DateTime(2026, 11, 16, 15, 0)); // a Monday

    String seen(DateTime local) =>
        withClock(Clock.fixed(now()), () => seenLabel(placeToUtc(local)));

    test('today: the time alone', () {
      expect(seen(DateTime(2026, 11, 16, 14, 2)), '14:02');
    });
    test('yesterday', () {
      expect(seen(DateTime(2026, 11, 15, 14, 2)), 'gisteren 14:02');
    });
    test('this week: the weekday', () {
      expect(seen(DateTime(2026, 11, 12, 14, 2)), 'donderdag 14:02');
    });
    test('a week or more back: the date (not "maandag" of last week)', () {
      expect(seen(DateTime(2026, 11, 9, 14, 2)), 'ma 9 nov. 14:02');
    });
  });

  group('5. bold text: the whole-word measure uses the bold letters', () {
    testWidgets('asShown follows the phone', (tester) async {
      TextStyle? plain, bold;
      Widget probe(bool b, void Function(TextStyle) out) => MediaQuery(
            data: MediaQueryData(boldText: b),
            child: Builder(builder: (c) {
              out(asShown(c, const TextStyle(fontSize: 20)));
              return const SizedBox();
            }),
          );
      await tester.pumpWidget(probe(false, (s) => plain = s));
      await tester.pumpWidget(probe(true, (s) => bold = s));
      expect(plain!.fontWeight, isNull);
      expect(bold!.fontWeight, FontWeight.bold);
      expect(bold!.fontSize, 20);
    });
  });

  group('6. plug-in panels in Belgium: "less than 800 W", as Austria', () {
    test('Flanders: below 800 W without registration', () {
      // Review of 4 December 2026: the Flemish rule is for Flanders only.
      expect(plugInMaxWattsFor(Country.be, region: Region.flanders), 800);
      expect(plugInLimitBelowFor(Country.be, region: Region.flanders),
          isTrue);
      expect(plugInLimitBelowFor(Country.be), isFalse);
      expect(plugInLimitBelowFor(Country.at), isTrue);
      expect(plugInLimitBelowFor(Country.de), isFalse,
          reason: 'EEG: "bis zu 800 Voltampere"');
    });
  });
}
