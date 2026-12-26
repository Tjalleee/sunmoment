// A run "uit je batterij" tonight says what to do for it now: the timer's
// setting, or from when it can be set; nothing to mark done before that.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/battery.dart' show BatteryDay;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/battery_line.dart';

import 'helpers_clock.dart';

class _Battery implements BatteryDay {
  final PlannedRun run;
  _Battery(this.run);
  @override
  PlannedRun? runOf(String applianceId) => run;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

DayPlan _plan(DateTime startUtc) => DayPlan(
    verdict: DayVerdict.zonnig,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 1,
    runs: const [],
    battery: _Battery(
        PlannedRun(appliance: Appliance.dishwasher, startUtc: startUtc)));

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  Future<List<String>> row(WidgetTester t, TimerKind kind, int reach) async {
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final day = DateTime(2027, 5, 18);
    var out = <String>[];
    await atRoofTime(8, 5, date: day, () async {
      await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: TodayScreen(
              settings: Settings(
                  country: Country.nl,
                  placeName: 'Utrecht',
                  lat: 52.1,
                  lon: 5.1,
                  panels: 12,
                  battery: BatteryKind.home,
                  homeBatteryKwh: 5,
                  applianceIds: {'wasmachine', 'vaatwasser'},
                  washerProgramMinutes: 240,
                  dishwasherTimerKind: kind,
                  dishwasherMaxAheadHours: reach,
                  dishwasherTimerStepMinutes: 60,
                  quietHours: true,
                  quietFromHour: 8,
                  quietToHour: 16,
                  timerReachConfirmed: true,
                  timersConfirmed: true),
              weather: FakeWeatherSource(
                  firstDayUtc: DateTime.utc(2027, 5, 18),
                  cloudFactorPerDay: List.filled(5, 1.0)))));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 30)));
        await t.pump(const Duration(milliseconds: 50));
      }
      out = [
        for (final e in find
            .descendant(
                of: find.byKey(const ValueKey('batterij_rij_vaatwasser')),
                matching: find.byType(RichText))
            .evaluate())
          (e.widget as RichText).text.toPlainText()
      ];
    });
    return out;
  }

  testWidgets('beyond the reach: from when, and a reminder', (t) async {
    final texts = await row(t, TimerKind.startIn, 3);
    expect(texts, isNot(contains(S.timerGezet)), reason: '$texts');
    expect(texts.join(' '), contains(S.timerVanaf('17:00', morgen: false)));
    expect(texts, contains(S.herinnerMeOm('17:00')));
  });

  testWidgets('within reach: the setting and the start it gives', (t) async {
    final texts = await row(t, TimerKind.startIn, 24);
    expect(texts, contains(S.zetTimerOp(S.uren(const Duration(hours: 12)))),
        reason: '$texts');
    expect(texts, contains(S.startZelfRond('20:05')));
    expect(texts, contains(S.timerGezet));
  });

  test('a start in the afternoon is not called the evening', () {
    final p = _plan(DateTime.utc(2027, 5, 18, 12));
    usePlaceZone('Europe/Amsterdam');
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final name = S.applianceName('vaatwasser');
      expect(batteryRowText(p, 'vaatwasser'),
          S.aiAccuRijDag(name, '14:00', isToday: true));
      expect(S.aiAccuRijDag(name, '14:00', isToday: true),
          isNot(S.accuRij(name, '14:00')), reason: '$l');
      expect(S.aiAccuRijDag(name, '14:00', isToday: false),
          isNot(S.accuRijMorgen(name, '14:00')), reason: '$l');
      // Today cuts the name off in front of the first colon.
      expect(S.aiAccuRijDag(name, '14:00', isToday: true),
          matches('^${RegExp.escape(name)}[\\s\u00A0]*[:：]'), reason: '$l');
    }
    useLanguage(AppLanguage.nl);
    expect(batteryRowText(_plan(DateTime.utc(2027, 5, 18, 17)), 'vaatwasser'),
        S.accuRij(S.applianceName('vaatwasser'), '19:00'));
  });
}
