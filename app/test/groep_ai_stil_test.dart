// Why an appliance has no moment in the cheap hours: the user's own quiet
// hours to the minute, the block that is really in the way, one line for
// one reason. And the button under "Zet je hem nu aan".
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';
import 'package:sunmoment/ui/today/tariff_day.dart';

void main() {
  final half = quietHalfHoursEnabled;
  tearDown(() => quietHalfHoursEnabled = half);
  setUp(() {
    quietHalfHoursEnabled = true;
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  Future<String> why(WidgetTester t, Set<String> ids, HourBlock cheap,
      {bool second = false}) async {
    t.view.physicalSize = const Size(1200, 4000);
    addTearDown(t.view.reset);
    final s = Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: false,
        applianceIds: ids,
        timersConfirmed: true,
        washerTimerKind: TimerKind.readyIn,
        dishwasherTimerKind: TimerKind.readyIn,
        quietHours: true,
        quietFromHour: 22,
        quietToHour: 7,
        contract: Contract(kind: ContractKind.timeOfUse, blocks: [cheap]))
      ..quietFromMinute = 30
      ..quietToMinute = 15
      ..quiet2 = second
      ..quiet2FromHour = 12
      ..quiet2ToHour = 15;
    var text = '';
    await withClock(
        Clock.fixed(placeToUtc(DateTime(2026, 11, 18, 8, 5))), () async {
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: buildTheme(Brightness.light),
        home: Scaffold(
            body: SingleChildScrollView(
                child: TariffDayCard(
                    settings: s,
                    day: DateTime(2026, 11, 18),
                    isToday: true,
                    onOpenPrices: () {}))),
      ));
      await t.pump(const Duration(milliseconds: 200));
      text = t
          .widget<Text>(find.byKey(const ValueKey('prijs_past_niet')))
          .data!
          .split('\n')
          .first;
    });
    return text;
  }

  const night = HourBlock(23 * 60, 7 * 60), noon = HourBlock(12 * 60, 15 * 60);
  final washer = S.applianceName('wasmachine');

  testWidgets('the quiet hours to the minute', (t) async {
    expect(await why(t, {'wasmachine'}, night),
        S.prijsNietStil(washer, '22:30', '07:15'));
  });

  testWidgets('two appliances, one reason: one line', (t) async {
    expect(
        await why(t, {'wasmachine', 'vaatwasser'}, night),
        S.aiStilSamen(S.joinNames([washer, S.applianceName('vaatwasser')]),
            '22:30', '07:15',
            isToday: true));
  });

  testWidgets('a midday rest in the way is named, not the night', (t) async {
    expect(await why(t, {'wasmachine'}, noon, second: true),
        S.prijsNietStil(washer, '12:00', '15:00'));
  });

  test('"Zet je hem nu aan" with a timer: the button is switching on', () {
    DateTime at(int h, [int m = 0]) => placeDateUtc(2027, 6, 15, h, m);
    final plan = buildDayPlan(
        steps: [
          for (var h = 0; h < 24; h++)
            WeatherStep(
                startUtc: at(h),
                duration: const Duration(hours: 1),
                ghi: 0,
                dni: 0,
                dhi: 0,
                temperatureC: 15,
                windMs: 2),
        ],
        acKw: [for (var h = 0; h < 24; h++) h >= 9 && h < 17 ? 3.5 : 0.0],
        appliances: [Appliance.washer.copyWith(timerKind: TimerKind.endTime)],
        someoneHome: true,
        capacityKw: 4);
    final now = at(15, 45);
    final row = PlanRows.of(
            plan: plan,
            runs: [runView(staggeredRuns(plan, now).single, now)],
            nowUtc: now,
            today: true)
        .rows
        .single;
    expect(row.lateNowPct, isNotNull);
    expect(row.timer, isFalse);
    expect(row.logStartUtc, now);
  });
}
