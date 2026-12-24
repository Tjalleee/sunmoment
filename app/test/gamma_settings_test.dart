// Cluster gamma (29 Nov 2026): the Settings fields and Today's lines of
// A-12 (kExportLimitPlan), A-14 (kOwnPowerLimit), A-15 (kReadyBy) and
// A-17 (kBatteryGridAdvice), each only with its switch on.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/gamma_settings_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/place_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart' show batteryGridLine;
import 'package:sunmoment/ui/today/today_model.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

Settings _utrecht() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void _off() {
  exportLimitPlanEnabled = false;
  exportLimitBatteryEnabled = false;
  ownPowerLimitEnabled = false;
  italyLimitHintEnabled = false;
  readyByEnabled = false;
  batteryGridAdviceEnabled = false;
}

void main() {
  setUp(() {
    usePlaceZone(nlZone);
    useLanguage(AppLanguage.nl);
    _off();
  });
  tearDown(_off);

  Future<void> open(WidgetTester t, Settings s, String group) async {
    t.view.physicalSize = const Size(1080, 7000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: SettingsScreen(settings: s)));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump(const Duration(milliseconds: 50));
    }
    await openPart(t, group);
    await t.pumpAndSettle();
  }

  testWidgets('A-12: the feed-in limit under the roof only with the switch',
      (t) async {
    Future<void> roof() async {
      await open(t, _utrecht(), 'groep2');
      await t.ensureVisible(find.byKey(const ValueKey('panelen_details')));
      await t.tap(find.byKey(const ValueKey('panelen_details')));
      await t.pumpAndSettle();
    }

    await roof();
    expect(find.byKey(const ValueKey('detail_omvormer')), findsOneWidget);
    expect(find.byKey(const ValueKey('detail_teruglevergrens_plan')),
        findsNothing);
    exportLimitPlanEnabled = true;
    await roof();
    expect(find.byKey(const ValueKey('detail_teruglevergrens_plan')),
        findsOneWidget);
    expect(find.text(S.terugleverGrensUitlegPlan), findsOneWidget);
  });

  testWidgets('A-14: the own power limit only with the switch', (t) async {
    await open(t, _utrecht(), 'groep4');
    expect(find.byKey(const ValueKey('detail_eigen_grens')), findsNothing);
    ownPowerLimitEnabled = true;
    await open(t, _utrecht(), 'groep4');
    expect(find.byKey(const ValueKey('detail_eigen_grens')), findsOneWidget);
    expect(find.text(S.eigenGrens), findsOneWidget);
  });

  testWidgets('Italy: the 3 kW hint only with its switch, only in Italy',
      (t) async {
    ownPowerLimitEnabled = true;
    final rome = Settings(
        country: Country.world,
        placeCc: 'IT',
        placeName: 'Roma',
        lat: 41.9,
        lon: 12.5);
    expect(rome.tariffPlace.iso, 'IT');
    await open(t, rome, 'groep4');
    expect(find.textContaining(S.eigenGrensIt), findsNothing);
    italyLimitHintEnabled = true;
    await open(t, rome, 'groep4');
    expect(find.textContaining(S.eigenGrensIt), findsOneWidget);
    await open(t, _utrecht(), 'groep4');
    expect(find.textContaining(S.eigenGrensIt), findsNothing);
  });

  testWidgets('A-15: "klaar vóór" per appliance only with the switch',
      (t) async {
    final s = _utrecht()..applianceIds = {Appliance.washer.id};
    await open(t, s, 'groep3');
    expect(find.byKey(ValueKey('klaar_voor_${Appliance.washer.id}')),
        findsNothing);
    readyByEnabled = true;
    await open(t, s, 'groep3');
    final row = find.byKey(ValueKey('klaar_voor_${Appliance.washer.id}'));
    expect(row, findsOneWidget);
    expect(find.textContaining(S.klaarVoorGeen), findsOneWidget);
    s.readyBy[Appliance.washer.id] = 18 * 60;
    await open(t, s, 'groep3');
    // Only in the row: other hour fields (own awake hours, on since
    // 5 December 2026) also show 18:00 or so.
    expect(find.descendant(of: row, matching: find.text('18:00')),
        findsOneWidget);
    await t.tap(find.byKey(ValueKey('klaar_voor_weg_${Appliance.washer.id}')));
    await t.pumpAndSettle();
    expect(s.readyBy, isEmpty);
  });

  test('A-14: a move forgets the own power limit', () {
    final s = _utrecht()..powerLimitKw = 5.8;
    samePanelsNewPlace(s);
    expect(s.powerLimitKw, isNull);
  });

  group('A-17: the battery line on Today', () {
    final today = DateTime(2027, 1, 12);
    final tomorrow = DateTime(2027, 1, 13);
    const plan = DayPlan(
        verdict: DayVerdict.weinigZon,
        windowStartUtc: null,
        windowEndUtc: null,
        maxSurplusKw: 0,
        runs: []);
    Settings home() => _utrecht()
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 10
      // Tester gamma (30 Nov 2026): with prices, a night clearly cheaper
      // than the day after the battery's loss.
      ..contract = const Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(23 * 60, 7 * 60)],
          prices: {Band.offPeak: 0.20, Band.peak: 0.35},
          currency: 'EUR');
    List<DayData> days(Settings s, double charged) {
      final b = s.estimateBattery!;
      final bd = BatteryDay(
        day: tomorrow,
        battery: b,
        startKwh: 0,
        startFrom: BatteryStart.carried,
        chargedKwh: charged,
        sunEndUtc: null,
        sunsetKwh: 0,
        runs: const [],
        runBatteryKwh: const {},
        runSavedKwh: const {},
        houseEveningKwh: 0,
        emptyAtUtc: null,
        eveningHours: 0,
        untilMorning: false,
        carFromBatteryKwh: 0,
        endKwh: 0,
      );
      return [
        DayData(today, const [], const [], plan, null),
        DayData(tomorrow, const [], const [], plan.withBattery(bd), null),
      ];
    }

    String? at20(Settings s, List<DayData> d) => withClock(
        Clock.fixed(placeToUtc(DateTime(2027, 1, 12, 20))),
        () => batteryGridLine(s, d));

    test('off: nothing', () {
      final s = home();
      expect(s.tariffSchedule, isNotNull);
      expect(at20(s, days(s, 1)), isNull);
    });

    test('on: a range in the cheap night, said as an estimate', () {
      batteryGridAdviceEnabled = true;
      final s = home();
      final line = at20(s, days(s, 1));
      expect(line, isNotNull);
      expect(line, contains('23:00'));
      expect(line, contains('07:00'));
      expect(line, contains('Dit is een schatting'));
    });

    test('on: without cheap hours or with a plug-in battery: nothing', () {
      batteryGridAdviceEnabled = true;
      final one = home()..contract = const Contract(kind: ContractKind.single);
      expect(at20(one, days(home(), 1)), isNull);
      final plug = _utrecht()
        ..battery = BatteryKind.plug
        ..contract = home().contract;
      expect(at20(plug, days(home(), 1)), isNull);
    });
  });
}
