// Audit of 9 December 2026, error 2 (internal notes
// §3): where exporting pays more than a kWh from the grid costs and the
// price changes in the day (Taiwan with day/night, an old 44 c in
// Queensland with cheap hours, an old EEG payment in Germany with hourly
// prices or a day/night contract), the plan goes on the price alone, as
// for a home without panels: no sun rows, no sun block for the boiler, the
// car on the price. The sun, the yield and the weather stay on Today.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/plan_op_prijs_vandaag_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/common.dart' show noSunPlan;
import 'package:sunmoment/core/flex_load.dart' show BoilerKind;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/day_cards.dart' show DayHero;
import 'package:sunmoment/ui/today/plan_timeline.dart' show PlanRow;
import 'package:sunmoment/ui/today/tariff_day.dart' show TariffDayCard;

import 'helpers_clock.dart';

const _night = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(22 * 60, 6 * 60)]);

Settings _world(String cc, String town, double lat, double lon, String tz,
        {String? adm}) =>
    Settings(
        country: Country.world,
        placeName: town,
        lat: lat,
        lon: lon,
        placeCc: cc,
        placeAdm: adm,
        placeTz: tz,
        hasPanels: true,
        panels: 10,
        evPhases: 1);

/// Berlin with an old EEG payment above the price (legacy.json
/// old-de-eeg-fixed) and a day/night contract.
Settings _berlin() => Settings(
    country: Country.de,
    placeName: 'Berlin',
    lat: 52.5,
    lon: 13.4,
    hasPanels: true,
    panels: 10,
    legacyNetting: true,
    applianceIds: {'wasmachine', 'vaatwasser'},
    evPhases: 1,
    evKwh: 20,
    boiler: BoilerKind.electric)
  ..contract = _night;

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  group('the flags', () {
    test('Taiwan with a day/night contract: on the price, not quiet', () {
      final s = _world('TW', 'Taipei', 25.0, 121.5, 'Asia/Taipei')
        ..contract = _night;
      expect(s.savings.none, NoMoney.exportMore);
      expect(s.planOnPriceOnly, isTrue);
      expect(s.ownUseSavesNothing, isFalse);
      expect(s.timingQuiet, isFalse);
      // The messages and the widget follow the price, as without panels.
      expect(noSunPlan(s), isTrue);
    });

    test('Malta with one price: quiet, not on the price', () {
      final s = _world('MT', 'Valletta', 35.9, 14.5, 'Europe/Malta');
      expect(s.planOnPriceOnly, isFalse);
      expect(s.ownUseSavesNothing, isTrue);
      expect(noSunPlan(s), isFalse);
    });

    test('Queensland 44 c: no netting scheme, the exportMore route', () {
      final s = _world('AU', 'Brisbane', -27.5, 153.0, 'Australia/Brisbane',
          adm: 'AU-QLD')
        ..legacyNetting = true;
      expect(s.legacyNettingOn, isFalse);
      expect(s.legacyFeedInOn, isTrue);
      // One price: quiet, as before.
      expect(s.ownUseSavesNothing, isTrue);
      expect(s.timingQuiet, isTrue);
      // Cheap hours: the plan on the price, no longer the sun plan.
      s.contract = _night;
      expect(s.planOnPriceOnly, isTrue);
      expect(s.timingQuiet, isFalse);
      // Still a day that does not count for the trial, as before.
      expect(s.nettingFreeOn(DateTime(2027, 1, 4)), isTrue);
    });

    test('Germany, old EEG payment with hourly prices: on the price', () {
      final s = _berlin()
        ..contract = null
        ..dynamicContract = true;
      expect(s.savings.none, NoMoney.exportMore);
      expect(s.planOnPriceOnly, isTrue);
      expect(s.ownUseSavesNothing, isFalse);
    });

    test('a netting scheme keeps its quiet (Italy)', () {
      final s = _world('IT', 'Roma', 41.9, 12.5, 'Europe/Rome')
        ..legacyNetting = true
        ..contract = _night;
      expect(s.legacyNettingOn, isTrue);
      expect(s.planOnPriceOnly, isFalse);
    });

    test('elsewhere with a day/night contract nothing changes', () {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, hasPanels: true)
        ..contract = _night;
      expect(s.planOnPriceOnly, isFalse);
      expect(noSunPlan(s), isFalse);
    });
  });

  group('what Today shows', () {
    setUp(() {
      useLanguage(AppLanguage.nl);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    Future<void> open(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
      final now = roofToday();
      await t.pumpWidget(_app(TodayScreen(
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: List.filled(5, 1.0)),
      )));
      await _settle(t);
    }

    testWidgets(
        'old EEG payment and a day/night contract: the price plan, '
        'no sun rows, no sun advice',
        (t) => atRoofTime(8, 0, () async {
              await open(t, _berlin());
              expect(find.byKey(const ValueKey('plan_op_prijs')),
                  findsOneWidget);
              expect(find.text(S.zonVerkochtPrijsTelt), findsOneWidget);
              expect(find.byKey(const ValueKey('zelf_gebruik_geen_winst')),
                  findsNothing);
              expect(find.byType(TariffDayCard), findsOneWidget);
              // Every row of the plan is a row on the price.
              final rows = find.byType(PlanRow);
              expect(rows, findsWidgets);
              expect(
                  find.descendant(
                      of: find.byType(TariffDayCard),
                      matching: find.byType(PlanRow)),
                  findsNWidgets(rows.evaluate().length));
              // The day's card (sun, yield) stays, without an act.
              expect(find.byType(DayHero), findsOneWidget);
              final hero = t.widget<DayHero>(find.byType(DayHero));
              expect(hero.act, isNull);
              expect(hero.momentWord, isNull);
              // The boiler in the cheap hours, no sun block.
              expect(find.text(S.boilerOpPrijs), findsOneWidget);
            }));

    testWidgets(
        'the plan on the price asks the timer question once, not again '
        'inside the price card',
        (t) => atRoofTime(8, 0, () async {
              final s = _berlin()..timersConfirmed = false;
              expect(s.planOnPriceOnly, isTrue);
              expect(timerUnknown(s), isTrue);
              await open(t, s);
              expect(find.byKey(const ValueKey('plan_op_prijs')),
                  findsOneWidget);
              expect(find.byKey(const ValueKey('vraag_timers')),
                  findsOneWidget);
            }));

    testWidgets(
        'the same home without the old scheme: the sun plan as before',
        (t) => atRoofTime(8, 0, () async {
              await open(t, _berlin()..legacyNetting = false);
              expect(find.byKey(const ValueKey('plan_op_prijs')),
                  findsNothing);
              expect(find.text(S.boilerOpPrijs), findsNothing);
            }));
  });
}
