// The timers machines really have: steps longer than an hour, half hours
// that turn into whole hours, maxima of 8 and 10 hours, the brand list and
// the examples for an own appliance.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/timer_brands.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/custom_appliance_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/timer_help.dart';

DateTime utc(int h, [int m = 0]) => DateTime.utc(2027, 6, 15, h, m);

List<WeatherStep> steps() => [
      for (var h = 4; h < 22; h++)
        WeatherStep(
            startUtc: utc(h),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 20,
            windMs: 2),
    ];

Widget app(Widget child) => MaterialApp(home: child);

void tall(WidgetTester t) {
  t.view.physicalSize = const Size(900, 6000);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

TimerBrandEntry entry(String brand, TimerMachine a, [String? model]) =>
    timerBrandEntries.firstWhere((e) =>
        e.brand == brand &&
        e.appliance == a &&
        (model == null || e.model == model));

void main() {
  setUp(() {
    usePlaceZone('UTC');
    useLanguage(AppLanguage.nl);
    timerBrandsEnabled = true;
  });
  tearDown(() => usePlaceZone(null));

  group('the timer value fits the machine', () {
    test('a step of 2 or 3 hours is kept, another falls back', () {
      Settings read(int m) => Settings.fromJson({
            'placeName': 'Utrecht',
            'lat': 52.09,
            'lon': 5.12,
            'washerTimerKind': 'startIn',
            'washerTimerStepMinutes': m,
          });
      expect(read(120).washerTimerStepMinutes, 120);
      expect(read(180).washerTimerStepMinutes, 180);
      expect(read(45).washerTimerStepMinutes, 60);
    });

    for (final (step, reach) in [
      (30, 10),
      (60, 8),
      (60, 10),
      (120, 12),
      (180, 9),
      (180, 10),
    ]) {
      for (final kind in [TimerKind.startIn, TimerKind.readyIn]) {
        test('$kind in steps of $step up to $reach h: only settable values',
            () {
          final a = Appliance.washer.copyWith(
              timerKind: kind,
              timerStep: Duration(minutes: step),
              maxTimerAhead: Duration(hours: reach));
          var seen = 0;
          for (var from = 8; from <= 13; from++) {
            final ac = [
              for (var h = 4; h < 22; h++) h >= from && h < from + 6 ? 3.0 : 0.0
            ];
            for (var now = 5; now < 13; now++) {
              final at = utc(now, 20);
              final plan = buildDayPlan(
                  steps: steps(),
                  acKw: ac,
                  appliances: [a],
                  someoneHome: true);
              for (final run in plan.runs) {
                final t = timerInstruction(run, at);
                if (t.startNow || t.beyondTimerRange) continue;
                final ahead = t.delay!;
                seen++;
                expect(ahead.inMinutes % step, 0, reason: '$from $now');
                expect(ahead, lessThanOrEqualTo(Duration(hours: reach)),
                    reason: '$from $now');
              }
            }
          }
          expect(seen, greaterThan(0));
        });
      }
    }

    testWidgets('chips for 2 and 3 hours, and for 8 and 10 hours', (t) async {
      tall(t);
      int? step, reach;
      await t.pumpWidget(app(Scaffold(
          body: SingleChildScrollView(
              child: TimerFields(
                  question: 'q',
                  kind: TimerKind.startIn,
                  maxAheadHours: 12,
                  stepMinutes: 60,
                  onStep: (m) => step = m,
                  onKind: (_) {},
                  onMaxAhead: (h) => reach = h)))));
      expect(find.text(S.timerStapVraag), findsOneWidget);
      expect(find.text(S.timerStapHint('1\u00A0uur')), findsOneWidget);
      await t.tap(find.text(S.halveUren(180)).first);
      expect(step, 180);
      for (final h in [8, 10]) {
        await t.tap(find.widgetWithText(ChoiceChip, S.urenKort(h)).last);
        expect(reach, h);
      }
    });
  });

  group('brands', () {
    test('every step can be chosen in the app, also after half hours', () {
      for (final e in timerBrandEntries) {
        if (e.halfHoursUpTo case final m?) {
          expect(e.stepMinutes, isNull, reason: e.brand);
          expect(m, lessThan(e.maxHours! * 60), reason: e.brand);
          expect(m % 30, 0);
        }
      }
      expect(entry('Candy', TimerMachine.washer).stepMinutes, 180);
    });

    test('the lines say the steps and that the maximum differs', () {
      expect(timerBrandLines(entry('Candy', TimerMachine.washer)),
          contains(S.timerMerkStapVan('3\u00A0uur')));
      expect(
          timerBrandLines(entry('Gorenje', TimerMachine.washer)),
          contains(S.timerMerkStapEerstHalf('6\u00A0uur', '1\u00A0uur')));
      expect(timerBrandLines(entry('Whirlpool', TimerMachine.washer)),
          contains(S.timerMerkMaxVerschilt));
      expect(timerBrandLines(entry('Beko', TimerMachine.washer)),
          isNot(contains(S.timerMerkMaxVerschilt)));
    });

    testWidgets('a dryer is called a dryer', (t) async {
      tall(t);
      await t.pumpWidget(app(const Scaffold(
          body: SingleChildScrollView(child: TimerBrandTile(brand: 'Beko')))));
      await t.tap(find.text('Beko'));
      await t.pumpAndSettle();
      expect(find.text(S.wasmachine), findsOneWidget);
      expect(find.text(S.wasdroger), findsOneWidget);
    });
  });

  testWidgets('the timer help says what to check when it does not wait',
      (t) async {
    tall(t);
    await t.pumpWidget(app(const TimerHelpScreen()));
    for (final line in [
      S.timerLetOpKop,
      S.timerLetOpStart,
      S.timerLetOpMeteen,
      S.timerLetOpUit,
      S.timerLetOpSlot,
      S.timerLetOpWasmiddel,
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
  });

  group('own appliance examples', () {
    test('kWh as measured or on the label', () {
      final by = {for (final e in customApplianceExamples('eigen_1')) e.$1: e.$2};
      double kwh(String n) => by[n]!.watt * by[n]!.minutes / 60000;
      expect(kwh(S.voorbeeldBroodbakmachine), closeTo(0.35, 0.03));
      expect(kwh(S.voorbeeldSlowcooker), closeTo(1.17, 0.05));
      expect(kwh(S.voorbeeldWasDroog), closeTo(3.06, 0.1));
      expect(kwh(S.voorbeeldStep), closeTo(0.275, 0.03));
      expect(kwh(S.voorbeeldScooter), closeTo(3.6, 0.1));
      expect(by[S.voorbeeldAirco]!.watt, 950);
      // Batteries and what cooks or cools: only with someone at home.
      for (final n in [
        S.voorbeeldEbike,
        S.voorbeeldStep,
        S.voorbeeldScooter,
        S.voorbeeldSlowcooker,
        S.voorbeeldBroodbakmachine,
      ]) {
        expect(by[n]!.mayRunAway, isFalse, reason: n);
      }
    });

    test('names fit the field and differ, in every language', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final ex = customApplianceExamples('eigen_1');
        expect({for (final e in ex) e.$1}, hasLength(ex.length));
        for (final e in ex) {
          expect(CustomAppliance.cleanName(e.$1), e.$1, reason: l.name);
        }
        expect({for (final e in ex) exampleIcon(e.$1)}, hasLength(ex.length),
            reason: l.name);
      }
    });

    testWidgets('each has its icon, and the battery advice shows', (t) async {
      tall(t);
      await t.pumpWidget(app(const CustomApplianceScreen(
          appliance: CustomAppliance(id: 'eigen_1', name: ''), isNew: true)));
      for (final e in customApplianceExamples('eigen_1')) {
        expect(
            find.descendant(
                of: find.widgetWithText(ActionChip, e.$1),
                matching: find.byIcon(exampleIcon(e.$1))),
            findsOneWidget,
            reason: e.$1);
      }
      expect(find.text(S.accuVeilig), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
