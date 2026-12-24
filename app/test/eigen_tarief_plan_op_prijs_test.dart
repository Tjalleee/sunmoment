// Audit of 9 December 2026, error 4 (internal notes
// §3): an own tariff whose feed-in is at least the price (NoMoney.noGain)
// and a price that changes in the day (hourly prices, fixed cheap hours,
// day/night without band prices) made Today quiet: no plan, and the cheap
// hours were lost. Now the plan goes on the price alone
// ([Settings.planOnPriceOnly]), as for exporting that pays more.
//
//   cd app && TZ=UTC flutter test test/eigen_tarief_plan_op_prijs_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/common.dart' show noSunPlan;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart' show PlanRow;
import 'package:sunmoment/ui/today/tariff_day.dart' show TariffDayCard;

import 'helpers_clock.dart';

const _night = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(22 * 60, 6 * 60)]);

/// Frankfurt with an own tariff that pays more for a kWh back than one
/// from the grid costs.
Settings _frankfurt() => Settings(
    country: Country.de,
    placeName: 'Frankfurt am Main',
    lat: 50.1,
    lon: 8.7,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser'},
    ownTariff: const OwnTariff(price: 0.30, export: 0.40, currency: 'EUR'));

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
    test('one price: still quiet, the time does not matter', () {
      final s = _frankfurt();
      expect(s.savings.none, NoMoney.noGain);
      expect(s.ownUseSavesNothing, isTrue);
      expect(s.planOnPriceOnly, isFalse);
    });

    test('day/night without band prices: on the price, not quiet', () {
      final s = _frankfurt()..contract = _night;
      expect(s.savings.none, NoMoney.noGain);
      expect(s.ownUseSavesNothing, isFalse);
      expect(s.timingQuiet, isFalse);
      expect(s.planOnPriceOnly, isTrue);
      expect(noSunPlan(s), isTrue);
    });

    test('hourly prices: on the price, not quiet', () {
      final s = _frankfurt()..dynamicContract = true;
      expect(s.savings.none, NoMoney.noGain);
      expect(s.ownUseSavesNothing, isFalse);
      expect(s.planOnPriceOnly, isTrue);
    });

    test('fixed cheap hours of the grid (§14a): on the price', () {
      final s = _frankfurt()
        ..gridCheapBlocks = const [HourBlock(0, 6 * 60)];
      expect(s.tariffSchedule, isNotNull);
      expect(s.ownUseSavesNothing, isFalse);
      expect(s.planOnPriceOnly, isTrue);
    });

    test('an own tariff that gains on the sun keeps the sun plan', () {
      final s = _frankfurt()
        ..ownTariff =
            const OwnTariff(price: 0.30, export: 0.08, currency: 'EUR')
        ..contract = _night;
      expect(s.planOnPriceOnly, isFalse);
      expect(s.ownUseSavesNothing, isFalse);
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
      final now = roofToday('Europe/Berlin');
      await t.pumpWidget(_app(TodayScreen(
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: List.filled(5, 1.0)),
      )));
      await _settle(t);
    }

    testWidgets(
        'day/night without band prices: the cheap hours, not "the time '
        'does not matter"',
        (t) => atRoofTime(8, 0, zone: 'Europe/Berlin', () async {
              await open(t, _frankfurt()..contract = _night);
              expect(find.byKey(const ValueKey('plan_op_prijs')),
                  findsOneWidget);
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
            }));

    testWidgets(
        'one price: the quiet sentence stays',
        (t) => atRoofTime(8, 0, zone: 'Europe/Berlin', () async {
              await open(t, _frankfurt());
              expect(find.byKey(const ValueKey('plan_op_prijs')),
                  findsNothing);
              expect(find.byKey(const ValueKey('zelf_gebruik_geen_winst')),
                  findsOneWidget);
            }));
  });
}
