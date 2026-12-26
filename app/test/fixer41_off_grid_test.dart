// Fixer 41: off-grid review findings (r109, r114, r116).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/scheduler/widget_texts.dart'
    show awayWidgetDay;
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/off_grid_fields.dart';

import 'off_grid_model_test.dart' show sunDay, day, at, kwhOf, zone;

void main() {
  setUp(() => usePlaceZone(zone));
  tearDown(() => usePlaceZone(null));

  group('r109 a run read on a grey day is not counted twice', () {
    test('set the evening before, read after midday: holds the run', () {
      const base = OffGrid(batteryKwh: 10, baseKwhPerDay: 4);
      final planned = base.withGenerator(day(1), const GeneratorRun(2, 2),
          today: day(0), atUtc: at(0, 20));
      final g = planned.withLevel(50, at(1, 13));
      final plain = base.withLevel(50, at(1, 13));
      final o = offGridOutlook(g, [sunDay(1, 0.5)],
          nowUtc: at(1, 13, 5), kwhOf: kwhOf);
      final p = offGridOutlook(plain, [sunDay(1, 0.5)],
          nowUtc: at(1, 13, 5), kwhOf: kwhOf);
      // Before: the 4 kWh were added on top of the reading again.
      expect(o.days[0].generatorKwh, 0);
      expect(o.days[0].endKwh, closeTo(p.days[0].endKwh, 0.01));
    });

    test('read in the morning, before the run: still counted', () {
      const base = OffGrid(batteryKwh: 10, baseKwhPerDay: 4);
      final g = base
          .withGenerator(day(1), const GeneratorRun(2, 2),
              today: day(0), atUtc: at(0, 20))
          .withLevel(50, at(1, 8));
      final o = offGridOutlook(g, [sunDay(1, 0.5)],
          nowUtc: at(1, 8, 5), kwhOf: kwhOf);
      expect(o.days[0].generatorKwh, greaterThan(3));
    });
  });

  group('r116 lead-acid takes the generator at the absorption rate', () {
    // Hour 1: up to 80% (bulk) and one hour of absorption (20% / 4 h);
    // hour 2: one more: 90%, the same rule as for the sun.
    test('5 kWh at 50%, 2 h x 3 kW: about 90%, not full', () {
      const base = OffGrid(
          batteryKwh: 5,
          baseKwhPerDay: 0.01,
          usablePct: 100,
          chem: BatteryChem.leadAcid);
      final g = base
          .withLevel(50, at(0, 0))
          .withGenerator(day(0), const GeneratorRun(2, 3),
              today: day(0), atUtc: at(0, 0));
      final o = offGridOutlook(g, [sunDay(0, 0)],
          nowUtc: at(0, 0, 1), kwhOf: kwhOf);
      final pct = o.pct(o.days[0].endKwh);
      expect(pct, inInclusiveRange(89, 91));
    });

    test('lithium: as before, up to full', () {
      const base = OffGrid(batteryKwh: 5, baseKwhPerDay: 0.01, usablePct: 100);
      final g = base
          .withLevel(50, at(0, 0))
          .withGenerator(day(0), const GeneratorRun(2, 3),
              today: day(0), atUtc: at(0, 0));
      final o = offGridOutlook(g, [sunDay(0, 0)],
          nowUtc: at(0, 0, 1), kwhOf: kwhOf);
      expect(o.pct(o.days[0].endKwh), greaterThanOrEqualTo(99));
    });
  });

  group('r109 the widget gives no guessed battery percentage', () {
    DayInputs inputs(OffGridOutlook o) => DayInputs(
        day: day(0),
        steps: const [],
        acKw: const [],
        plan: const DayPlan(
            verdict: DayVerdict.weinigZon,
            windowStartUtc: null,
            windowEndUtc: null,
            maxSurplusKw: 0,
            runs: []),
        hasForecast: true,
        offGrid: o);

    test('estimated: no battery line; read: the line', () {
      useLanguage(AppLanguage.nl);
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 2);
      final guess =
          offGridOutlook(og, [sunDay(0, 3)], nowUtc: at(0, 8), kwhOf: kwhOf);
      expect(guess.estimated, isTrue);
      expect(awayWidgetDay(day(0), inputs(guess)).extraOnDay, isEmpty);
      final read = offGridOutlook(og.withLevel(60, at(0, 7)), [sunDay(0, 3)],
          nowUtc: at(0, 8), kwhOf: kwhOf);
      expect(awayWidgetDay(day(0), inputs(read)).extraOnDay, isNotEmpty);
    });
  });

  group('r114 the off-grid warning after the trial', () {
    testWidgets('greyed out with the full-version note', (t) async {
      useLanguage(AppLanguage.nl);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: OffGridFields(
                      value: const OffGrid(),
                      onChanged: (_) {},
                      showWarn: true,
                      withSwitch: false,
                      allDetails: true,
                      locked: true)))));
      final tile = t.widget<ListTile>(find.descendant(
          of: find.byKey(const ValueKey('offgrid_waarschuw')),
          matching: find.byType(ListTile)));
      expect(tile.enabled, isFalse);
      expect(find.textContaining(S.meldingenVolledig), findsOneWidget);
    });
  });
}
