// SCEN-B: the fixes of internal notes (usage
// scenarios, 14 November 2026). Numbers are the list's numbers (1–17).
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/today/live_line.dart';
import 'package:sunmoment/ui/place_picker.dart' show CountryPicker;
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

Widget _app(Widget home, {AppLanguage l = AppLanguage.nl}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(l.languageCode, l.countryCode),
      home: home,
    );

void _freshPrefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _home() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser'})
  ..timersConfirmed = true;

class _Offline implements WeatherSource {
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      throw const SocketException('offline');
}

Future<void> _pumpToday(WidgetTester t, Settings s, WeatherSource w) async {
  t.view.physicalSize = const Size(420, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(TodayScreen(settings: s, weather: w)));
  for (var i = 0; i < 6; i++) {
    await _settle(t);
  }
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    _freshPrefs();
  });
  tearDown(() => usePlaceZone(null));

  group('#1 #2 offline in winter: one message, no source', () {
    testWidgets('no "gewone dag" banner and no "Weer: DWD" without a plan',
        (t) async {
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 12, 14, 8))), () async {
        await _pumpToday(t, _home(), _Offline());
        expect(find.byKey(const ValueKey('geen_weerbericht')), findsOneWidget);
        expect(find.byKey(const ValueKey('gewone_dag')), findsNothing);
        expect(find.byKey(const ValueKey('weer_bron')), findsNothing);
      });
    });

    testWidgets('offline in June: the banner stays, the source goes',
        (t) async {
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 6, 15, 8))), () async {
        await _pumpToday(t, _home(), _Offline());
        expect(find.byKey(const ValueKey('gewone_dag')), findsOneWidget);
        expect(find.byKey(const ValueKey('weer_bron')), findsNothing);
      });
    });

    // Fixer 2: the typical day is no forecast: never handed over to a
    // housemate as today's plan.
    testWidgets('offline in June: no "Deel met huisgenoot"', (t) async {
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 6, 15, 8))), () async {
        await _pumpToday(t, _home(), _Offline());
        expect(find.byKey(const ValueKey('gewone_dag')), findsOneWidget);
        expect(find.byTooltip(S.deelKnop), findsNothing);
      });
    });
  });

  group('#7 a move to another country', () {
    setUp(() {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('dexterous.com/flutter/local_notifications'),
              (call) async => call.method == 'initialize' ? true : null);
    });

    testWidgets('forgets the old country\'s contract answers; undo keeps them',
        (t) async {
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      final answers = {'q-x': (answer: 'yes', day: '2026-11-01')};
      const dubbel =
          Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');
      final s = Settings(
          country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..countryAnswers = answers
        ..nettingSaid = false
        ..contract = dubbel;
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await t.ensureVisible(find.text(S.grpPlaats));
      await t.tap(find.text(S.grpPlaats));
      await t.pumpAndSettle();
      t.widget<CountryPicker>(find.byType(CountryPicker).first).onChanged('AT');
      await t.pumpAndSettle();
      // update 4 (a50 #33): with panels a new country asks "Ook een
      // ander dak?" (the same question as a new town).
      await t.tap(find.byKey(const ValueKey('zelfde_panelen')));
      await t.pumpAndSettle();
      expect(s.country, Country.at);
      expect(s.countryAnswers, isEmpty);
      expect(s.nettingSaid, isNull);
      expect(s.contract, isNull);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.country, Country.nl);
      expect(s.countryAnswers, same(answers));
      expect(s.nettingSaid, isFalse);
      expect(s.contract, same(dubbel));
    });

    test('a contract that also holds in the new place stays', () {
      final s = Settings(
          country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..contract = const Contract(kind: ContractKind.single);
      s.forgetCountryAnswers();
      expect(s.contract?.kind, ContractKind.single);
    });
  });

  group('#11 off-grid on the days the clocks change', () {
    BudgetInput dark(DateTime d) {
      final steps = <WeatherStep>[];
      final from = placeToUtc(d);
      final to = placeToUtc(DateTime(d.year, d.month, d.day + 1));
      for (var t = from; t.isBefore(to); t = t.add(const Duration(hours: 1))) {
        steps.add(WeatherStep(
            startUtc: t,
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 10,
            windMs: 2));
      }
      return BudgetInput(d, steps, [for (final _ in steps) 0.0]);
    }

    double baseOn(DateTime d) {
      const og = OffGrid(batteryKwh: 20, baseKwhPerDay: 2.4);
      final o = offGridOutlook(og, [dark(d)],
          nowUtc: placeToUtc(d).add(const Duration(minutes: 5)),
          kwhOf: (_) => 0);
      return o.days.first.baseKwh;
    }

    test('23 hours in March, 25 in October, 24 otherwise (Amsterdam)', () {
      expect(baseOn(DateTime(2026, 6, 10)), closeTo(2.4, 1e-9));
      expect(baseOn(DateTime(2026, 3, 29)), closeTo(2.3, 1e-9));
      expect(baseOn(DateTime(2026, 10, 25)), closeTo(2.5, 1e-9));
    });
  });

  group('#12 the chart and a screen reader', () {
    testWidgets('the bars and "nu" are not read one by one', (t) async {
      final handle = t.ensureSemantics();
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 6, 15, 12))), () async {
        final d = placeNow();
        await _pumpToday(
            t,
            _home(),
            FakeWeatherSource(
                firstDayUtc: DateTime.utc(d.year, d.month, d.day),
                cloudFactorPerDay: const [1.0, 1.0]));
        expect(find.text(S.nuLabel), findsOneWidget);
        expect(find.bySemanticsLabel(S.nuLabel), findsNothing);
      });
      handle.dispose();
    });
  });

  group('#15 big text ×2.0, a grey week', () {
    testWidgets('the tabs Vandaag/Morgen can be scrolled to and tapped',
        (t) async {
      // A phone: 412 × 915 dp.
      t.view.physicalSize = const Size(1030, 2288);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 11, 16, 9))), () async {
        final d = placeNow();
        await t.pumpWidget(_app(Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: TodayScreen(
                settings: _home(),
                weather: FakeWeatherSource(
                    firstDayUtc: DateTime.utc(d.year, d.month, d.day),
                    cloudFactorPerDay: const [
                      0.1, 0.2, 0.2, 1.0, 0.6, 0.3, 0.3
                    ])),
          ),
        )));
        for (var i = 0; i < 6; i++) {
          await _settle(t);
        }
        final tomorrow = find.text(S.morgen);
        expect(tomorrow, findsOneWidget);
        await t.scrollUntilVisible(tomorrow, 200,
            scrollable: find.byType(Scrollable).first);
        await t.pump();
        await t.tap(tomorrow);
        await _settle(t);
        expect(t.takeException(), isNull);
      });
    });
  });

  group('#8 the tariff question waits for the first "Timer gezet"', () {
    test('with panels: not before a run was marked as done', () {
      final s = Settings(
          country: Country.world,
          placeName: 'Madrid',
          lat: 40,
          lon: -3,
          placeCc: 'ES')
        ..timersConfirmed = true;
      expect(nextAsk(s, timeMatters: true, useDay: 10), TodayAsk.country);
      expect(
          nextAsk(s, timeMatters: true, useDay: 10, countryReady: false),
          isNull);
    });
  });

  group('#14 a linked inverter and the forecast', () {
    final now = DateTime.utc(2026, 6, 15, 11);
    LiveReading pv(double w, {DateTime? at}) =>
        LiveReading(at: at ?? now, source: 'Fronius', pvW: w);

    test('below 30 % of the forecast in an hour of sun: one line', () {
      expect(lessSunThanExpected(pv(500), now, 2.0), isTrue);
      expect(lessSunThanExpected(pv(700), now, 2.0), isFalse);
      // Dawn, dusk or a grey hour: nothing to compare.
      expect(lessSunThanExpected(pv(0), now, 0.1), isFalse);
      expect(lessSunThanExpected(pv(0), now, null), isFalse);
      // A meter alone does not know the panels.
      expect(
          lessSunThanExpected(
              LiveReading(at: now, source: 'HomeWizard', gridW: -300),
              now,
              2.0),
          isFalse);
      // An old reading says nothing about now.
      expect(
          lessSunThanExpected(
              pv(100, at: now.subtract(const Duration(minutes: 10))),
              now,
              2.0),
          isFalse);
    });

    test('the forecast now, from the day\'s steps', () {
      final steps = [
        for (var h = 0; h < 3; h++)
          WeatherStep(
              startUtc: DateTime.utc(2026, 6, 15, 10 + h),
              duration: const Duration(hours: 1),
              ghi: 0,
              dni: 0,
              dhi: 0,
              temperatureC: 15,
              windMs: 2),
      ];
      expect(expectedKwAt(steps, [1.0, 2.0, 3.0], now.add(
          const Duration(minutes: 30))), 2.0);
      expect(expectedKwAt(steps, [1.0, 2.0, 3.0], DateTime.utc(2026, 6, 15, 20)),
          isNull);
    });

    test('the text in every language', () {
      for (final l in AppLanguage.values) {
        expect(Strings.of(l).liveMinderZon.trim(), isNotEmpty, reason: l.name);
        expect(Strings.of(l).meerOverKopen.trim(), isNotEmpty, reason: l.name);
      }
    });
  });

  group('#3 #10 #13 shorter words', () {
    test('Dutch at B1', () {
      expect(S.gewoneDagLabel,
          'Geen weerbericht: dit is een gewone dag in deze tijd van het jaar.');
      expect(S.andersMenu, 'Andere tijd');
      expect(S.gelijkeDagen('wisselend', 4),
          'Vanaf morgen: wisselend tot en met donderdag.');
    });
  });
}
