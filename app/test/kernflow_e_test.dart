// Kernflow round B, the loose ends and B7 (KE, 14 November 2026;
// internal notes §8): no buy card where the time of day
// saves nothing (§7.3), iOS's mornings set ahead fall back from "De avond
// ervoor" as Android does (B4), and sun and price in one plan (B7).
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/ahead.dart';
import 'package:sunmoment/background/notifications.dart' show AheadMessage;
import 'package:sunmoment/core/day_inputs.dart' show buildWeekOutlook;
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/data/savings.dart' show OwnTariff;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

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
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('§7.3: no buy card where the time saves nothing', () {
    const offer = ValueKey('proef_voorbij_grijs');
    Future<void> after(WidgetTester t, Settings s, {int days = 30}) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await Access.startTrialIfNeeded(
          nowUtc: clock.now().toUtc().subtract(Duration(days: days)));
      final now = roofToday();
      await t.pumpWidget(_app(TodayScreen(
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: List.filled(5, 1.0)),
      )));
      await _settle(t);
    }

    testWidgets('a tariff without gain: the sentence, no buy card',
        (t) => atRoofTime(8, 0, () async {
              await after(
                  t,
                  Settings(
                      placeName: 'Utrecht',
                      lat: 52.1,
                      lon: 5.1,
                      applianceIds: {'wasmachine'})
                    ..ownTariff = const OwnTariff(
                        price: 0.25, export: 0.25, currency: 'EUR'));
              expect(find.byType(PaywallCard), findsNothing);
              expect(find.byKey(const ValueKey('zelf_gebruik_geen_winst')),
                  findsOneWidget);
              // The full version stays on offer, in one calm line.
              expect(find.byKey(offer), findsOneWidget);
              expect(find.text(S.volledigTitel), findsWidgets);
            }));

    for (final (days, shown) in [(30, 1), (5, 0)]) {
      testWidgets('net metering confirmed, day $days: the sentence, the '
          'offer only after the trial',
          (t) => atRoofTime(8, 0, () async {
                await after(
                    t,
                    Settings(
                        placeName: 'Utrecht',
                        lat: 52.1,
                        lon: 5.1,
                        placeCc: 'US',
                        placeAdm: 'US-FL',
                        applianceIds: {'wasmachine'})
                      ..nettingSaid = true,
                    days: days);
                expect(find.byKey(const ValueKey('salderen_zin')),
                    findsOneWidget);
                expect(find.byType(PaywallCard), findsNothing);
                expect(find.byKey(offer), findsNWidgets(shown));
              }));
    }

    testWidgets('the same day with a gain: the buy card stays',
        (t) => atRoofTime(8, 0, () async {
              await after(
                  t,
                  Settings(
                      placeName: 'Utrecht',
                      lat: 52.1,
                      lon: 5.1,
                      applianceIds: {'wasmachine'}));
              expect(find.byType(PaywallCard), findsOneWidget);
            }));
  });

  group('B4 on iOS: "De avond ervoor" falls back on the morning', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    Future<List<AheadMessage>> ahead(Settings s) async {
      final now = DateTime(2027, 6, 14, 18);
      final today = DateTime(2027, 6, 14);
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2027, 6, 13),
              cloudFactorPerDay: List.filled(10, 1.0))
          .forecast(latitude: s.lat, longitude: s.lon, days: 10);
      final byDay = groupByLocalDay(steps);
      return aheadMessages(s, byDay, buildWeekOutlook(s, byDay, today),
          now: now,
          firstDay: DateTime(2027, 6, 16),
          fetchedUtc: placeToUtc(now),
          lockAtUtc: null,
          nudgedBefore: const {});
    }

    Settings evening({int timer = 12}) => Settings(
        placeName: 'Utrecht', lat: 52.1, lon: 5.1,
        applianceIds: {'wasmachine'})
      ..nudgeRhythm = NudgeRhythm.every
      ..notifyHour = 7
      ..notifyMinute = 30
      ..eveningHour = 21
      ..eveningMinute = 0
      ..timerMaxAheadHours = timer
      ..notifyWhen = NotifyWhen.evening;

    test('a timer that cannot reach from the evening: mornings set ahead',
        () async {
      final s = evening();
      expect(s.morningNotification, isFalse);
      final list = await ahead(s);
      expect(list, isNotEmpty);
      expect(list.first.day, DateTime(2027, 6, 16));
    });

    test('a timer that reaches: the evening message, nothing ahead',
        () async {
      expect(await ahead(evening(timer: 24)), isEmpty);
    });

    test('after "Klopt" or without gain: nothing ahead', () async {
      final s = evening()
        ..notifyWhen = NotifyWhen.morning
        ..ownTariff =
            const OwnTariff(price: 0.25, export: 0.25, currency: 'EUR');
      expect(await ahead(s), isEmpty);
      s.ownTariff = null;
      expect(await ahead(s), isNotEmpty);
    });
  });

  group('B7: one advice on a grey day with hourly prices', () {
    setUp(() => usePlaceZone('Europe/Copenhagen'));
    tearDown(() => usePlaceZone(null));

    List<PriceHour> day(DateTime d, Set<int> cheap) => [
          for (var h = 0; h < 24; h++)
            PriceHour(
                startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
                endUtc: placeToUtc(DateTime(d.year, d.month, d.day, h + 1)),
                mean: cheap.contains(h) ? 50 : 100,
                rank: cheap.contains(h) ? PriceRank.cheap : PriceRank.normal),
        ];

    test('the cheap hours still to come, never "wacht" above them', () {
      final s = Settings(
          placeName: 'Aarhus', lat: 56.1, lon: 10.2)
        ..dynamicContract = true;
      final d = DateTime(2026, 11, 3);
      withClock(Clock.fixed(placeToUtc(DateTime(2026, 11, 3, 9, 40))), () {
        expect(greyCheapLine(s, 0, hours: day(d, {1, 2, 13, 14})),
            S.weinigZonGoedkoop('13:00–15:00', isToday: true));
        // Only past cheap hours: no cheap line (the wait advice stays).
        expect(greyCheapLine(s, 0, hours: day(d, {1, 2})), isNull);
        // Cheap all day: the time does not matter.
        expect(greyCheapLine(s, 0, hours: day(d, {for (var h = 0; h < 24; h++) h})),
            isNull);
        expect(greyCheapLine(s, 0), isNull);
      });
    });
  });
}
