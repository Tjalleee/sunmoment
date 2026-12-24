// Audit of 9 December 2026, error 8 (internal notes
// §3): the boiler's sun block on a day/night contract in December and
// January. boilerClock chose the block when a clear day gives half a
// heat-up, without the tariff or the chance of a grey day; on a grey day
// the boiler then heated in the dear band. With band prices the block now
// has to beat the cheap hours on an ordinary day of the season: the sun's
// share of a clear day times typical / clear, against dear − cheap.
//
//   cd app && TZ=UTC flutter test test/boiler_dagnacht_winter_test.dart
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
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

const _zone = 'Europe/Brussels';

Contract _dayNight({Map<Band, double> prices = const {}}) => Contract(
    kind: ContractKind.timeOfUse,
    blocks: const [HourBlock(22 * 60, 7 * 60)],
    prices: prices,
    currency: 'EUR');

/// Brussels, 10 panels, an electric boiler, a day/night contract where
/// the night costs half.
Settings _brussels({Map<Band, double> prices = const {
  Band.peak: 0.40,
  Band.offPeak: 0.20,
}}) =>
    Settings(
        country: Country.be,
        placeName: 'Brussel / Bruxelles',
        lat: 50.85,
        lon: 4.35,
        hasPanels: true,
        panels: 10,
        boiler: BoilerKind.electric)
      ..contract = _dayNight(prices: prices);

BoilerClock? _clock(Settings s, DateTime day) => boilerClock(
    system: s.toPvSystem(),
    latitude: s.lat,
    longitude: s.lon,
    kind: s.boiler,
    someoneHome: false,
    today: day,
    priceAt: s.boilerBandPriceAt);

void main() {
  setUp(() => usePlaceZone(_zone));
  tearDown(() => usePlaceZone(null));

  group('the choice', () {
    test('January, the night at half price: the cheap hours', () {
      expect(_clock(_brussels(), DateTime(2027, 1, 12)), isNull);
    });

    test('June: the sun block stays', () {
      expect(_clock(_brussels(), DateTime(2027, 6, 10)), isNotNull);
    });

    test('a small difference between day and night: the block stays', () {
      final s = _brussels(prices: {Band.peak: 0.40, Band.offPeak: 0.36});
      expect(_clock(s, DateTime(2027, 1, 12)), isNotNull);
    });

    test('6.11.1: a cheap band shorter than the heat-up is no night win',
        () {
      // A heat-pump boiler heats 6 hours; only 2 of them are cheap. The
      // check takes the cheapest 6-hour window, not the cheapest hour.
      final s = _brussels()..boiler = BoilerKind.heatPump;
      BoilerClock? at(double? Function(DateTime) price) => boilerClock(
          system: s.toPvSystem(),
          latitude: s.lat,
          longitude: s.lon,
          kind: s.boiler,
          someoneHome: false,
          today: DateTime(2027, 6, 10),
          priceAt: price);
      expect(at((_) => null), isNotNull);
      expect(at((w) => w.hour == 2 || w.hour == 3 ? 0.05 : 0.40), isNotNull);
    });

    test('no band prices: as before, the clear-day rule alone', () {
      final s = _brussels(prices: const {});
      expect(s.boilerBandPriceAt?.call(DateTime(2027, 1, 12, 12, 30)),
          isNull);
      expect(_clock(s, DateTime(2027, 1, 12)), isNotNull);
    });
  });

  testWidgets(
      'Today in January: the boiler in the cheap hours, no time switch',
      (t) => atRoofTime(9, 0, zone: _zone, date: DateTime(2027, 1, 12),
              () async {
            useLanguage(AppLanguage.nl);
            SharedPreferences.setMockInitialValues({});
            SharedPreferencesAsyncPlatform.instance =
                InMemorySharedPreferencesAsync.empty();
            t.view.physicalSize = const Size(1080, 6000);
            t.view.devicePixelRatio = 2.5;
            addTearDown(t.view.reset);
            await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
            await t.pumpWidget(MaterialApp(
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                supportedLocales: const [Locale('nl')],
                locale: const Locale('nl'),
                home: TodayScreen(
                    settings: _brussels(),
                    weather: FakeWeatherSource(
                        firstDayUtc: DateTime.utc(2027, 1, 12),
                        cloudFactorPerDay: List.filled(5, 1.0)))));
            for (var i = 0; i < 6; i++) {
              await t.runAsync(() =>
                  Future<void>.delayed(const Duration(milliseconds: 30)));
              await t.pump(const Duration(milliseconds: 50));
            }
            expect(find.text(S.boilerKlokSeizoenDal), findsOneWidget);
            expect(find.textContaining('tijdschakelaar op'), findsNothing);
          }));

  testWidgets(
      '6.2.1: only a balcony set in June: no "too little sun in these weeks"',
      (t) => atRoofTime(9, 0, zone: _zone, date: DateTime(2027, 6, 10),
              () async {
            useLanguage(AppLanguage.nl);
            SharedPreferences.setMockInitialValues({});
            SharedPreferencesAsyncPlatform.instance =
                InMemorySharedPreferencesAsync.empty();
            t.view.physicalSize = const Size(1080, 6000);
            t.view.devicePixelRatio = 2.5;
            addTearDown(t.view.reset);
            await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
            await t.pumpWidget(MaterialApp(
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                supportedLocales: const [Locale('nl')],
                locale: const Locale('nl'),
                home: TodayScreen(
                    settings: _brussels()
                      ..plugInSolar = true
                      ..panels = 2,
                    weather: FakeWeatherSource(
                        firstDayUtc: DateTime.utc(2027, 6, 10),
                        cloudFactorPerDay: List.filled(5, 1.0)))));
            for (var i = 0; i < 6; i++) {
              await t.runAsync(() =>
                  Future<void>.delayed(const Duration(milliseconds: 30)));
              await t.pump(const Duration(milliseconds: 50));
            }
            expect(find.text(S.boilerBalkonDal), findsOneWidget);
            expect(find.textContaining('deze weken'), findsNothing);
          }));
}
