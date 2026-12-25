// Improvement round of 24 December 2026, group A: the hot-water boiler in
// a home without panels, on the grid, with a price that changes in the day
// (core/boiler_price.dart, [Settings.boilerOnPriceNoPanels]). Before, such
// a home was never asked about its boiler and the boiler card stayed away.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_a_boiler_zonder_panelen_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/boiler_price.dart';
import 'package:sunmoment/core/flex_load.dart' show BoilerKind;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart'
    show priceFilesUrl, priceHttpClient;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/cheap_hours_note.dart' show workdayCheapText;
import 'package:sunmoment/ui/settings/car_boiler_group.dart'
    show boilerAsked, carBoilerTitle;
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';
import 'helpers_settings.dart';

const _night = Contract(
  kind: ContractKind.timeOfUse,
  blocks: [HourBlock(23 * 60, 7 * 60)],
);

Settings _home({
  bool panels = false,
  BoilerKind boiler = BoilerKind.electric,
}) => Settings(
  country: Country.nl,
  placeName: 'Utrecht',
  lat: 52.1,
  lon: 5.1,
  hasPanels: panels,
  panels: panels ? 10 : 0,
  applianceIds: {'wasmachine'},
  boiler: boiler,
)..contract = _night;

/// Hourly prices from [from], one per hour, with the given means.
List<PriceHour> _hours(DateTime from, List<double> means) => [
  for (var i = 0; i < means.length; i++)
    PriceHour(
      startUtc: from.add(Duration(hours: i)),
      endUtc: from.add(Duration(hours: i + 1)),
      mean: means[i],
      rank: PriceRank.normal,
      costValue: means[i],
    ),
];

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('the cheapest heat-up in hourly prices', () {
    final t0 = DateTime.utc(2026, 12, 24, 12);

    test('two hours at the cheapest two in a row', () {
      final slots = _hours(t0, [30, 28, 25, 10, 8, 20, 30, 31, 32, 33]);
      final w = boilerCheapWindow(
        slots: slots,
        nowUtc: t0,
        heatUp: const Duration(hours: 2),
      );
      expect(w, isNotNull);
      expect(w!.fromUtc, t0.add(const Duration(hours: 3)));
      expect(w.toUtc, t0.add(const Duration(hours: 5)));
    });

    test('never before now, and within 24 hours', () {
      final slots = _hours(t0, [
        1, 1, // over at "now" below
        for (var i = 0; i < 30; i++)
          i == 26 || i == 27 ? 0.5 : i == 9 || i == 10 ? 15.0 : 20.0,
      ]);
      final now = t0.add(const Duration(hours: 2));
      final w = boilerCheapWindow(
        slots: slots,
        nowUtc: now,
        heatUp: const Duration(hours: 2),
      );
      expect(w, isNotNull);
      expect(w!.fromUtc.isBefore(now), isFalse);
      // The two cheap hours 26 and 27 hours after now are beyond the
      // 24 hours: not advised.
      expect(w.toUtc.difference(now) <= const Duration(hours: 24), isTrue);
    });

    test('no advice when every hour costs the same', () {
      final slots = _hours(t0, List.filled(12, 20));
      expect(
        boilerCheapWindow(
          slots: slots,
          nowUtc: t0,
          heatUp: const Duration(hours: 2),
        ),
        isNull,
      );
    });

    test('no advice when the prices hold no whole heat-up', () {
      final slots = _hours(t0, [20, 10]);
      expect(
        boilerCheapWindow(
          slots: slots,
          nowUtc: t0,
          heatUp: const Duration(hours: 3),
        ),
        isNull,
      );
      expect(
        boilerCheapWindow(
          slots: const [],
          nowUtc: t0,
          heatUp: const Duration(hours: 2),
        ),
        isNull,
      );
    });
  });

  group('fixed cheap hours: one setting for weeks', () {
    test('a night contract names its night', () {
      final t = _home().tariffSchedule!;
      expect(workdayCheapText(t, DateTime(2026, 12, 24)), '23:00–07:00');
    });

    test('from a Saturday: a working day, not a cheap weekend', () {
      const weekend = Contract(
        kind: ContractKind.timeOfUse,
        blocks: [HourBlock(23 * 60, 7 * 60)],
        weekendCheap: true,
      );
      final t = (_home()..contract = weekend).tariffSchedule!;
      // Saturday 26 December 2026.
      expect(workdayCheapText(t, DateTime(2026, 12, 26)), '23:00–07:00');
    });
  });

  group('who is asked', () {
    test('no panels and a price that changes in the day', () {
      final s = _home();
      expect(s.boilerOnPriceNoPanels, isTrue);
      expect(boilerAsked(s), isTrue);
      expect(carBoilerTitle(s), S.autoBoilerTitel(car: true, boiler: true));
      // The battery's and the plan's sums keep counting no boiler here.
      expect(s.boilerInPlan, BoilerKind.none);
    });

    test('no panels and one price all day: not asked', () {
      final s = _home()..contract = null;
      expect(s.boilerOnPriceNoPanels, isFalse);
      expect(boilerAsked(s), isFalse);
    });

    test('with panels: asked as before, not on this route', () {
      final s = _home(panels: true);
      expect(s.boilerOnPriceNoPanels, isFalse);
      expect(boilerAsked(s), isTrue);
    });
  });

  group('Today', () {
    setUp(() {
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
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: TodayScreen(
            settings: s,
            weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day),
              cloudFactorPerDay: List.filled(5, 1.0),
            ),
          ),
        ),
      );
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    testWidgets(
      'no panels, a night contract and an electric boiler: heat it in '
      'the night hours, at 60 °C at least',
      (t) => atRoofTime(10, 0, () async {
        await open(t, _home());
        expect(
          find.text(S.boilerZonderPanelenDal('23:00–07:00')),
          findsOneWidget,
        );
        expect(find.text(S.boilerVoetZonderPanelen), findsOneWidget);
        // Nothing about the sun.
        expect(find.text(S.boilerKlokSeizoenDal), findsNothing);
        expect(find.text(S.boilerVoetDal), findsNothing);
      }),
    );

    testWidgets(
      'a heat-pump boiler: the same hours, its own footnote',
      (t) => atRoofTime(10, 0, () async {
        await open(t, _home(boiler: BoilerKind.heatPump));
        expect(
          find.text(S.boilerZonderPanelenDal('23:00–07:00')),
          findsOneWidget,
        );
        expect(find.text(S.warmtepompBoilerVoet), findsOneWidget);
      }),
    );

    testWidgets(
      'no panels, hourly prices: the cheapest two hours from now',
      (t) => atRoofTime(10, 0, date: DateTime(2026, 12, 24), () async {
        // A day of hourly prices (EUR/MWh): 13:00-15:00 cheapest,
        // as the mirror's file has it.
        final means = [
          for (var h = 0; h < 24; h++)
            h == 13 || h == 14
                ? 20.0
                : h >= 17 && h <= 20
                ? 180.0
                : 90.0,
        ];
        final file = jsonEncode({
          'v': 1,
          'zone': 'DE',
          'day': '2026-12-24',
          'start': placeToUtc(DateTime(2026, 12, 24)).toIso8601String(),
          'step': 15,
          'p': [for (final m in means) ...List.filled(4, m)],
        });
        final oldUrl = priceFilesUrl, oldClient = priceHttpClient;
        addTearDown(() {
          priceFilesUrl = oldUrl;
          priceHttpClient = oldClient;
        });
        priceFilesUrl = 'https://cdn.example';
        priceHttpClient = () => MockClient(
          (req) async => req.url.path.endsWith('/2026-12-24.json')
              ? http.Response(file, 200)
              : http.Response('', 404),
        );
        // Germany: a zone whose hourly prices the app has.
        final s = Settings(
          country: Country.de,
          language: AppLanguage.nl,
          placeName: 'Frankfurt am Main',
          lat: 50.1,
          lon: 8.7,
          hasPanels: false,
          panels: 0,
          applianceIds: {'wasmachine'},
          boiler: BoilerKind.electric,
        )..dynamicContract = true;
        await open(t, s);
        expect(
          find.text(S.boilerZonderPanelenVenster('13:00–15:00')),
          findsOneWidget,
        );
        expect(find.text(S.boilerVoetZonderPanelen), findsOneWidget);
      }),
    );

    testWidgets(
      'no panels, hourly prices: tomorrow midday is named as tomorrow',
      (t) => atRoofTime(19, 0, date: DateTime(2026, 12, 24), () async {
        // Both days: 13:00-15:00 cheapest; today's is over.
        final means = [
          for (var h = 0; h < 24; h++)
            h == 13 || h == 14
                ? 20.0
                : h >= 17 && h <= 20
                ? 180.0
                : 90.0,
        ];
        String file(int day) => jsonEncode({
          'v': 1,
          'zone': 'DE',
          'day': '2026-12-$day',
          'start': placeToUtc(DateTime(2026, 12, day)).toIso8601String(),
          'step': 15,
          'p': [for (final m in means) ...List.filled(4, m)],
        });
        final oldUrl = priceFilesUrl, oldClient = priceHttpClient;
        addTearDown(() {
          priceFilesUrl = oldUrl;
          priceHttpClient = oldClient;
        });
        priceFilesUrl = 'https://cdn.example';
        priceHttpClient = () => MockClient(
          (req) async => switch (req.url.pathSegments.last) {
            '2026-12-24.json' => http.Response(file(24), 200),
            '2026-12-25.json' => http.Response(file(25), 200),
            _ => http.Response('', 404),
          },
        );
        // Germany: a zone whose hourly prices the app has.
        final s = Settings(
          country: Country.de,
          language: AppLanguage.nl,
          placeName: 'Frankfurt am Main',
          lat: 50.1,
          lon: 8.7,
          hasPanels: false,
          panels: 0,
          applianceIds: {'wasmachine'},
          boiler: BoilerKind.electric,
        )..dynamicContract = true;
        await open(t, s);
        expect(
          find.text(S.boilerZonderPanelenVenster('morgen 13:00–15:00')),
          findsOneWidget,
        );
        expect(find.text(S.boilerVoetZonderPanelen), findsOneWidget);
      }),
    );

    testWidgets(
      'no boiler: no boiler line',
      (t) => atRoofTime(10, 0, () async {
        await open(t, _home(boiler: BoilerKind.none));
        expect(find.textContaining('Boiler:'), findsNothing);
      }),
    );
  });

  group('Settings', () {
    Future<void> open(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await t.pumpWidget(
        MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: Scaffold(body: SettingsScreen(settings: s)),
        ),
      );
      await t.pumpAndSettle();
      await openPart(t, 'groep4');
      await t.pumpAndSettle();
    }

    testWidgets('no panels with a night contract: the boiler is asked', (
      t,
    ) async {
      await open(t, _home(boiler: BoilerKind.none));
      expect(find.text(S.boilerVraag), findsOneWidget);
      expect(find.text(S.boilerElektrisch), findsOneWidget);
    });

    testWidgets('no panels with one price: the boiler is not asked', (t) async {
      await open(t, _home(boiler: BoilerKind.none)..contract = null);
      expect(find.text(S.boilerVraag), findsNothing);
    });
  });

  test('every language has the four new lines, with the hours in them', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(
        S.boilerZonderPanelenDal('23:00–07:00'),
        contains('23:00–07:00'),
        reason: l.name,
      );
      expect(
        S.boilerZonderPanelenVenster('02:00–04:00'),
        contains('02:00–04:00'),
        reason: l.name,
      );
      expect(S.boilerZonderPanelen, isNotEmpty, reason: l.name);
      expect(S.boilerVoetZonderPanelen, contains('60'), reason: l.name);
    }
  });
}
