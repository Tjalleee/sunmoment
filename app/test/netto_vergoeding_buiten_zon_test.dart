// 10 December 2026 (open punten A7; audit of 9 December 2026, error 3):
// a net feed-in above the price (the old 44 c in Queensland and South
// Australia) with a price that changes in the day. The plan on the price
// pointed at Solar Sharer's free midday, where each kWh used at home
// misses 44 c of feed-in. Now the cheapest moments lie outside the sun
// ([Settings.sunCostsFeedIn], core/price_advice.dart kSunFeedInWeight):
// the appliances' rows, the widget and the messages (pricePlan) and the
// car's line.
//
//   cd app && TZ=UTC flutter test test/netto_vergoeding_buiten_zon_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

const _zone = 'Australia/Brisbane';
const _sharer =
    Contract(kind: ContractKind.timeOfUse, preset: 'au_sharer_qld');
final _day = DateTime(2026, 12, 10); // a Thursday, summer

/// Brisbane, still on the old 44 c (net), on Solar Sharer.
Settings _brisbane() => Settings(
    country: Country.world,
    placeName: 'Brisbane',
    lat: -27.5,
    lon: 153.0,
    placeCc: 'AU',
    placeAdm: 'AU-QLD',
    placeTz: _zone,
    hasPanels: true,
    panels: 10,
    legacyNetting: true,
    applianceIds: {'wasmachine', 'vaatwasser'},
    evPhases: 1,
    evKwh: 20)
  ..contract = _sharer;

bool _sunUp(DateTime utc) =>
    solarPosition(utc, -27.5, 153.0).elevationDeg > 0;

void main() {
  group('the flags', () {
    test('Queensland 44 c on Solar Sharer: net, outside the sun', () {
      final s = _brisbane();
      expect(s.planOnPriceOnly, isTrue);
      expect(s.sunCostsFeedIn, isTrue);
    });

    test('Taiwan (gross) with a day/night contract: as before', () {
      final s = Settings(
          country: Country.world,
          placeName: 'Taipei',
          lat: 25.0,
          lon: 121.5,
          placeCc: 'TW',
          placeTz: 'Asia/Taipei',
          hasPanels: true,
          panels: 10)
        ..contract = const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(22 * 60, 6 * 60)]);
      expect(s.planOnPriceOnly, isTrue);
      expect(s.sunCostsFeedIn, isFalse);
    });

    test('one price: not on the price, so not this rule either', () {
      final s = _brisbane()..contract = null;
      expect(s.sunCostsFeedIn, isFalse);
    });
  });

  test('pricePlan (widget, messages): no run while the sun is up', () =>
      atRoofTime(8, 0, zone: _zone, date: _day, () async {
        final now = clock.now().toUtc();
        final p = pricePlan(_brisbane(), _day, nowUtc: now, isToday: true)!;
        expect(p.runs, isNotEmpty);
        for (final r in p.runs) {
          expect(_sunUp(r.startUtc), isFalse,
              reason: '${r.applianceIds} at ${placeTime(r.startUtc)}');
        }
        // The same contract without panels goes to the free midday.
        final bare = pricePlan(_brisbane()..hasPanels = false, _day,
            nowUtc: now, isToday: true)!;
        expect(bare.runs.any((r) => _sunUp(r.startUtc)), isTrue);
      }));

  testWidgets(
      'Today: the rows and the car outside the sun',
      (t) => atRoofTime(8, 0, zone: _zone, date: _day, () async {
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
                    settings: _brisbane(),
                    // From the day before in UTC: Brisbane's morning.
                    weather: FakeWeatherSource(
                        firstDayUtc: DateTime.utc(2026, 12, 9),
                        cloudFactorPerDay: List.filled(6, 1.0)))));
            for (var i = 0; i < 6; i++) {
              await t.runAsync(() =>
                  Future<void>.delayed(const Duration(milliseconds: 30)));
              await t.pump(const Duration(milliseconds: 50));
            }
            expect(find.byKey(const ValueKey('plan_op_prijs')),
                findsOneWidget);
            final clockRe = RegExp(r'(\d\d):(\d\d)');
            DateTime at(String hhmm) {
              final m = clockRe.firstMatch(hhmm)!;
              var d = placeDateUtc(_day.year, _day.month, _day.day,
                  int.parse(m[1]!), int.parse(m[2]!));
              // A night time belongs to the next morning.
              if (int.parse(m[1]!) < 7) d = d.add(const Duration(days: 1));
              return d;
            }

            final starts = [
              for (final w in t.widgetList<Text>(find.byType(Text)))
                if (w.data case final String d when d.startsWith('Start rond'))
                  d
            ];
            expect(starts, hasLength(2));
            for (final d in starts) {
              expect(_sunUp(at(d)), isFalse, reason: d);
            }
            final car = [
              for (final w in t.widgetList<Text>(find.byType(Text)))
                if (w.data case final String d
                    when d.startsWith('Auto: laad van'))
                  d
            ];
            expect(car, hasLength(1));
            expect(_sunUp(at(car.single)), isFalse, reason: car.single);
          }));
}
