// The boiler's block in the sums agrees with the boiler card (6.1.1,
// 6.16.1), the heat pump keeps its own program on the price (6.20.1),
// "at least as much" where exporting pays no more (6.17.1), the price
// check on a working day (6.18.1), no sun status on the ordinary day
// (6.5.1) and a detail label over more lines (6.14.1).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/boiler_samenhang_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/detail_number_field.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

const _night = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(22 * 60, 6 * 60)]);

/// Berlin with an old EEG payment above the price and a day/night
/// contract: the plan on the price.
Settings _berlin({BoilerKind boiler = BoilerKind.electric}) => Settings(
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
    boiler: boiler)
  ..contract = _night;

/// Frankfurt with an own tariff whose feed-in pays at least the price.
Settings _frankfurt() => Settings(
    country: Country.de,
    placeName: 'Frankfurt am Main',
    lat: 50.1,
    lon: 8.7,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser'},
    boiler: BoilerKind.electric,
    ownTariff: const OwnTariff(price: 0.30, export: 0.40, currency: 'EUR'))
  ..contract = _night;

Settings _brussels() => Settings(
    country: Country.be,
    placeName: 'Brussel / Bruxelles',
    lat: 50.85,
    lon: 4.35,
    hasPanels: true,
    panels: 10,
    boiler: BoilerKind.electric)
  ..contract = const Contract(
      kind: ContractKind.timeOfUse,
      blocks: [HourBlock(22 * 60, 7 * 60)],
      prices: {Band.peak: 0.40, Band.offPeak: 0.20},
      currency: 'EUR');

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

const _noon = BoilerClock(11, 14);

void main() {
  group('the block in the sums', () {
    test('6.1.1: on the price, a kept block counts nowhere', () {
      final s = _berlin()
        ..boilerClockMemory =
            (kind: BoilerKind.electric, clock: _noon, offset: 60);
      expect(s.planOnPriceOnly, isTrue);
      expect(s.boilerSunBlockActive, isFalse);
      expect(s.boilerClockKept, isNull);
      expect(s.boilerClockNow(DateTime(2027, 6, 10), 0), isNull);
      // The card shows the boiler on the price: heated at night.
      expect(s.boilerInPlan, BoilerKind.electric);
    });

    test('6.1.1: without panels no boiler load in the plan', () {
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: false,
          boiler: BoilerKind.heatPump);
      expect(s.boilerInPlan, BoilerKind.none);
      expect(s.boilerClockNow(DateTime(2027, 6, 10), 0), isNull);
    });

    test('6.16.1: a summer block in memory, December in Brussels: none',
        () {
      usePlaceZone('Europe/Brussels');
      addTearDown(() => usePlaceZone(null));
      final s = _brussels()
        ..boilerClockMemory =
            (kind: BoilerKind.electric, clock: _noon, offset: 60);
      expect(s.boilerClockKept, _noon);
      expect(s.boilerClockNow(DateTime(2027, 12, 15), 0), isNull);
      // In June the kept block still holds.
      expect(s.boilerClockNow(DateTime(2027, 6, 15), 0), isNotNull);
    });
  });

  test('6.18.1: a weekend cheap all day does not flip the clock', () {
    usePlaceZone('Europe/Brussels');
    addTearDown(() => usePlaceZone(null));
    final s = _brussels();
    double? priceAt(DateTime w) =>
        w.weekday >= DateTime.saturday || w.hour >= 22 || w.hour < 7
            ? 0.20
            : 0.40;
    BoilerClock? on(DateTime d) => boilerClock(
        system: s.toPvSystem(),
        latitude: s.lat,
        longitude: s.lon,
        kind: s.boiler,
        someoneHome: false,
        today: d,
        priceAt: priceAt);
    // Saturday 18 and Monday 20 December 2027.
    expect(on(DateTime(2027, 12, 18)), on(DateTime(2027, 12, 20)));
    expect(on(DateTime(2027, 12, 19)), on(DateTime(2027, 12, 20)));
  });

  group('the boiler card on the price', () {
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

    testWidgets('6.20.1: a heat pump keeps its own program',
        (t) => atRoofTime(8, 0, () async {
              await open(t, _berlin(boiler: BoilerKind.heatPump));
              expect(find.textContaining(S.warmtepompBoilerSeizoen),
                  findsOneWidget);
              expect(find.text(S.boilerOpPrijs), findsNothing);
            }));

    testWidgets('6.17.1: feed-in at least the price: no "more"',
        (t) => atRoofTime(8, 0, () async {
              final s = _frankfurt();
              expect(s.savings.none, NoMoney.noGain);
              expect(s.exportPaysSame, isTrue);
              await open(t, s);
              expect(find.text(S.boilerOpPrijs), findsNothing);
              expect(find.text(S.zonVerkochtPrijsTelt), findsNothing);
              expect(find.text(S.boilerOpPrijsGelijk), findsOneWidget);
              expect(find.text(S.zonGelijkPrijsTelt), findsOneWidget);
            }));
  });

  testWidgets('6.14.1: a long label is shown whole at 200%', (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    const label = 'Opwarmtijd (van koud tot warm), een lang label';
    await t.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: const MediaQueryData(
                size: Size(360, 800), textScaler: TextScaler.linear(2)),
            child: Scaffold(
                body: DetailNumberField(
                    label: label,
                    helper: '',
                    suffix: 'u',
                    value: null,
                    min: 0,
                    max: 10,
                    onChanged: (_) {})))));
    final text = t.widget<Text>(find.text(label));
    // 14 Dec 2026: a label this long stands above the field, unlimited.
    expect(text.maxLines, anyOf(isNull, greaterThanOrEqualTo(3)));
    expect(text.overflow, isNot(TextOverflow.ellipsis));
    expect(t.getSize(find.text(label)).height, greaterThan(40));
  });
}
