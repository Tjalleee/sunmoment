// r5-b (review 5): one advice per appliance, skips on the price plan,
// trivial money, whole words, the car on 3 phases, the widget's ready
// time and "–" for a run left alone.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tips.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show trivialMoney;
import 'package:sunmoment/ui/whole_words.dart';

import 'helpers_clock.dart';

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(nlZone);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  group('§5.2 trivial money', () {
    test('below 0,10 (or 10 without cents) the kWh say it', () {
      expect(trivialMoney('EUR', 0.02), isTrue);
      expect(trivialMoney('EUR', 0.09), isTrue);
      expect(trivialMoney('EUR', 0.10), isFalse);
      expect(trivialMoney('EUR', 0.42), isFalse);
      expect(trivialMoney('EUR', null), isTrue);
      expect(trivialMoney('EUR', 0), isTrue);
      expect(trivialMoney('HUF', 8), isTrue);
      expect(trivialMoney('HUF', 40), isFalse);
    });
  });

  group('§3.1 the line-dry tip as the dryer\'s one advice', () {
    test('only while the tip has its turn today', () {
      bool due(TipState st) => lineDryTipToday(
          today: '2026-11-08',
          appliances: {'wasmachine', 'wasdroger'},
          state: st,
          dryerKwh: 2);
      expect(due(const TipState()), isTrue);
      // "Niet voor mij": the dryer gets its other advice again.
      expect(due(const TipState(never: {TipId.lineDry})), isFalse);
      // Rests after "Doe ik" yesterday.
      expect(due(const TipState(done: {TipId.lineDry: '2026-11-07'})), isFalse);
      // Another tip was today's already.
      expect(
          due(const TipState(shown: TipId.dishEco, shownDay: '2026-11-08')),
          isFalse);
    });
  });

  group('§2.14 whole words', () {
    test('a word wider than the line makes the font smaller', () {
      const style = TextStyle(fontSize: 48);
      final size = wholeWordsFontSize('Wasmachine: Klaar rond 12:40', style, 150,
          scaler: TextScaler.noScaling, direction: TextDirection.ltr)!;
      expect(size, lessThan(48));
      // Fits: unchanged.
      expect(
          wholeWordsFontSize('Klaar', style, 1000,
              scaler: TextScaler.noScaling, direction: TextDirection.ltr),
          48);
      // Japanese breaks anywhere: never smaller.
      expect(
          wholeWordsFontSize('洗濯機：タイマーを2時間に設定。', style, 50,
              scaler: TextScaler.noScaling, direction: TextDirection.ltr),
          48);
    });
  });

  group('§2.19 the car on 3 phases', () {
    test('3 kW of sun: no 3-phase window, but one on 1 phase', () {
      final steps = [
        for (var h = 9; h < 15; h++)
          WeatherStep(
              startUtc: DateTime.utc(2027, 6, 10, h),
              duration: const Duration(hours: 1),
              ghi: 600,
              dni: 600,
              dhi: 100,
              temperatureC: 20,
              windMs: 2),
      ];
      final residual = List.filled(steps.length, 3.0);
      FlexAdvice? ev(int phases) => evAdvice(
          steps: steps,
          residual: residual,
          verdict: DayVerdict.zonnig,
          phases: phases,
          maxAmps: 16);
      expect(kEvMinAmps * kEvKwPerAmpPhase * 3, greaterThan(3));
      expect(ev(3), isNull);
      expect(ev(1), isNotNull);
      // Fixer 40 (r105): the 1-phase line names the current, and that
      // current follows the sun left over (3 kW / 0.23 kW per A), not the
      // charger's maximum.
      final one = evAdvice(
          steps: steps,
          residual: residual,
          verdict: DayVerdict.zonnig,
          phases: 1,
          maxAmps: 32)!;
      expect(one.amps, 13);
      expect(S.autoOp1FaseStroom(one.amps!), contains('13'));
      expect(S.autoTeWeinig3Fasen('4,1 kW'), contains('4,1'));
    });
  });

  group('§3.7 / §2.12 the widget', () {
    test('a run left alone shows "–", a done run "✓"', () async {
      final day = DateTime(2026, 11, 8, 9);
      final start = placeToUtc(DateTime(2026, 11, 8));
      final w = WidgetDay(
        titleBefore: 'Morgen zonnig',
        titleOnDay: 'Vandaag zonnig',
        line: '',
        dayStartUtc: start,
        untilUtc: start.add(const Duration(hours: 20)),
        runs: [
          WidgetRun('wasmachine', 'Wasmachine x', S.widgetKlaar('11:40')),
          WidgetRun('vaatwasser', 'Vaatwasser y', S.widgetKlaar('13:00')),
        ],
      );
      await DaySkips.set(day, 'wasmachine', SkipKind.notToday);
      await saveWidgetDays(
          today: w,
          tomorrow: null,
          nowLocal: day,
          doneToday: const ['vaatwasser']);
      final prefs = await SharedPreferences.getInstance();
      final items = [
        for (final i in jsonDecode(prefs.getString('zn_today_items')!) as List)
          (i as Map)['time']
      ];
      expect(items, ['–', '✓']);
      expect(prefs.getString('zn_today_line'), 'Wasmachine – · Vaatwasser ✓');
    });

    test('the run\'s time is when it is ready', () {
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: placeToUtc(DateTime(2026, 11, 9, 10)),
          windowEndUtc: placeToUtc(DateTime(2026, 11, 9, 15)),
          maxSurplusKw: 3,
          runs: [
            PlannedRun(
                appliance: Appliance.washer,
                startUtc: placeToUtc(DateTime(2026, 11, 9, 10)))
          ]);
      final w = widgetDay(plan, DateTime(2026, 11, 9),
          nowUtc: placeToUtc(DateTime(2026, 11, 9, 6)))!;
      final ready = placeTime(round5(placeToUtc(DateTime(2026, 11, 9, 10))
          .add(Appliance.washer.programDuration)));
      expect(w.runs.single.time, S.widgetKlaar(hhmm(ready)));
      expect(w.runs.single.time, startsWith('klaar '));
    });
  });

  group('§3.9 the skip menu says what each choice does', () {
    testWidgets('on the price plan: "Al gedaan" without "niet op zon"',
        (tester) async {
      SkipKind? picked;
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SkipMenu(
                  applianceId: 'wasmachine',
                  sun: false,
                  onPick: (k) => picked = k))));
      await tester.tap(find.byType(SkipMenu));
      await tester.pumpAndSettle();
      expect(find.text(S.vandaagNietUitleg), findsOneWidget);
      expect(find.text(S.alGedaan), findsOneWidget);
      expect(find.text(S.alGedaanNietOpZon), findsNothing);
      expect(find.text(S.alGedaanUitleg), findsOneWidget);
      await tester.tap(find.text(S.vandaagNiet));
      await tester.pumpAndSettle();
      expect(picked, SkipKind.notToday);
    });
  });

  group('§3.9 strings', () {
    test('"Telt niet mee" is "Niet als besparing geteld" in every language',
        () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.alGedaanTeltNiet, endsWith(S.alGedaanUitleg),
            reason: l.name);
        expect(S.welkomUitleg, isNotEmpty);
        expect(S.eersteWeek(panelen: true), contains(S.timerGezet),
            reason: l.name);
      }
    });
  });
}
