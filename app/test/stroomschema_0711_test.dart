// The decision flow (7 November 2026, internal notes):
// no question that does not matter for the branch, no dead end after
// "Goedkoper op vaste uren" without hours, never "the time does not
// matter" for hourly prices that are not in yet, and the off-grid
// battery details behind "Meer details" in the setup.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_start.dart';

Settings _noPanels(Contract? c,
        {Country country = Country.nl,
        String place = 'Utrecht',
        bool timers = true}) =>
    Settings(
        country: country,
        placeName: place,
        lat: country == Country.dk ? 55.7 : 52.1,
        lon: country == Country.dk ? 12.6 : 5.1,
        hasPanels: false,
        contract: c,
        timerMaxAheadHours: 24,
        timersConfirmed: timers);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

final _nov3 = DateTime(2026, 11, 3); // a Tuesday

Future<T> _at<T>(int h, int m, Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(_nov3.year, _nov3.month, _nov3.day, h, m))),
    body);

Future<void> _today(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  _freshPrefs();
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(_nov3.year, _nov3.month, _nov3.day)),
  )));
  await _settle(t);
}

/// The setup up to the contract step, without panels, in Utrecht.
Future<void> _setupToContract(WidgetTester t, {bool panels = false}) async {
  t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
  addTearDown(t.platformDispatcher.clearLocaleTestValue);
  t.view.physicalSize = const Size(1080, 4000);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  _freshPrefs();
  await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
  await t.pumpAndSettle();
  if (!panels) {
    await t.tap(find.byKey(const ValueKey('panelen_nee')));
    await t.pumpAndSettle();
  }
  await answerPanelsYesIfOpen(t);
  await t.tap(find.text(S.verder));
  await t.pumpAndSettle();
  await t.tap(find.byType(TextField).first);
  await t.pumpAndSettle();
  await t.enterText(find.byType(TextField).first, 'Utrecht');
  await t.pumpAndSettle();
  await t.tap(find.text('Utrecht').last);
  await t.pumpAndSettle();
  // Kernflow B3: with panels the place's screen is the last (no contract).
  if (panels) {
    expect(find.text(S.contractVraag), findsNothing);
    return;
  }
  // v1first: the contract stands under the town, on the same screen.
  expect(find.text(S.contractVraag), findsOneWidget);
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('cheap hours missing', () {
    const nl = TariffPlace(Country.nl, placeName: 'Utrecht');
    const dk = TariffPlace(Country.dk, placeName: 'København');
    test('only "vaste uren" without preset, block or cheap weekend', () {
      expect(cheapHoursMissing(null, nl), isFalse);
      expect(
          cheapHoursMissing(const Contract(kind: ContractKind.single), nl),
          isFalse);
      expect(
          cheapHoursMissing(const Contract(kind: ContractKind.timeOfUse), nl),
          isTrue);
      expect(
          cheapHoursMissing(
              const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
              nl),
          isFalse);
      expect(
          cheapHoursMissing(
              const Contract(
                  kind: ContractKind.timeOfUse,
                  blocks: [HourBlock(23 * 60, 7 * 60)]),
              nl),
          isFalse);
      expect(
          cheapHoursMissing(
              const Contract(kind: ContractKind.timeOfUse, weekendCheap: true),
              nl),
          isFalse);
      // Denmark: the grid tariff fills in.
      expect(
          cheapHoursMissing(const Contract(kind: ContractKind.timeOfUse), dk),
          isFalse);
    });
  });

  group('hourly prices not in yet', () {
    test('the price plan says nothing, not "the time does not matter"', () {
      final s = _noPanels(const Contract(kind: ContractKind.dynamic),
          country: Country.dk, place: 'København')
        ..dynamicContract = true;
      final now = placeToUtc(DateTime(2026, 11, 3, 9, 40));
      expect(
          pricePlan(s, DateTime(2026, 11, 4), nowUtc: now, isToday: false),
          isNull);
      // One price all day stays flat.
      final one = _noPanels(const Contract(kind: ContractKind.single));
      expect(
          pricePlan(one, DateTime(2026, 11, 3), nowUtc: now, isToday: true)
              ?.flat,
          isTrue);
    });
  });

  group('Today', () {
    testWidgets('"vaste uren" without hours: the way to the hours',
        (t) async {
      await _at(9, 40, () async {
        await _today(
            t, _noPanels(const Contract(kind: ContractKind.timeOfUse)));
        expect(find.byKey(const ValueKey('uren_ontbreken')), findsOneWidget);
        expect(find.byKey(const ValueKey('uren_kiezen')), findsOneWidget);
        expect(find.byKey(const ValueKey('een_prijs')), findsNothing);
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('hourly prices not in: never "one price"', (t) async {
      await _at(9, 40, () async {
        await _today(
            t,
            _noPanels(const Contract(kind: ContractKind.dynamic),
                country: Country.dk, place: 'København')
              ..dynamicContract = true);
        expect(
            find.byKey(const ValueKey('uurprijzen_nog_niet')), findsOneWidget);
        expect(find.text(S.eenPrijs), findsNothing);
      });
    });

    testWidgets('"elk uur" where the app has no prices: what the setup said',
        (t) async {
      await _at(9, 40, () async {
        await _today(t, _noPanels(const Contract(kind: ContractKind.dynamic)));
        expect(find.text(S.contractUurGeen), findsOneWidget);
        expect(find.text(S.eenPrijs), findsNothing);
      });
    });

    testWidgets('one price all day: no timer question', (t) async {
      await _at(9, 40, () async {
        await _today(
            t,
            _noPanels(const Contract(kind: ContractKind.single),
                timers: false));
        expect(find.text(S.eenPrijs), findsOneWidget);
        expect(find.text(S.timerVraag), findsNothing);
      });
    });

    testWidgets('cheap hours: the timer question stays', (t) async {
      await _at(9, 40, () async {
        await _today(
            t,
            _noPanels(
                const Contract(
                    kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
                timers: false));
        expect(find.text(S.timerVraag), findsOneWidget);
      });
    });
  });

  group('the setup', () {
    // Who is home is asked once on Today (7 November 2026), and only
    // where the moment of a run changes something.
    testWidgets('one price, no panels: no question about who is home',
        (t) async {
      final s = _noPanels(const Contract(kind: ContractKind.single))
        ..openAsks.addAll({Settings.askHome, Settings.askNotify});
      await _at(9, 0, () => _today(t, s));
      expect(find.text(S.eenPrijs), findsOneWidget);
      expect(find.byKey(const ValueKey('vraag_thuis')), findsNothing);
      expect(find.text(S.thuisVraag), findsNothing);
      expect(find.byKey(const ValueKey('vraag_melding')), findsNothing);
    });

    testWidgets('cheap hours: who is home is asked, and hours are needed',
        (t) async {
      await _setupToContract(t);
      await t.tap(find.byKey(const ValueKey('contract_timeOfUse')));
      await t.pumpAndSettle();
      // The Dutch hours are a proposal: until one is tapped, said.
      expect(find.byKey(const ValueKey('uren_ontbreken')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('preset_nl_dubbel')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('uren_ontbreken')), findsNothing);
      // The last step: who is home comes on Today.
      expect(find.text(S.thuisVraag), findsNothing);
      final s = _noPanels(
          const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'))
        ..openAsks.add(Settings.askHome);
      await _at(9, 0, () => _today(t, s));
      expect(find.byKey(const ValueKey('vraag_thuis')), findsOneWidget);
      expect(find.text(S.thuisVraag), findsOneWidget);
    });

    testWidgets('with panels: who is home is asked on Today', (t) async {
      await _setupToContract(t, panels: true);
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          timersConfirmed: true,
          openAsks: {Settings.askHome});
      await _at(9, 0, () => _today(t, s));
      expect(find.byKey(const ValueKey('vraag_thuis')), findsOneWidget);
      expect(find.textContaining(S.thuisVraag), findsWidgets);
    });

    testWidgets('off-grid: the battery size, the rest under "Meer details"',
        (t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      _freshPrefs();
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      // Kernflow B3: off-grid behind "Iets anders?".
      await t.ensureVisible(find.byKey(const ValueKey('iets_anders')));
      await t.tap(find.byKey(const ValueKey('iets_anders')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('panelen_offgrid')));
      await t.pumpAndSettle();
      // Review 6, §2.10 (R3-D): the battery is the last step, not a form
      // on the welcome step.
      expect(find.byKey(const ValueKey('offgrid_kwh')), findsNothing);
      await answerPanelsYesIfOpen(t);
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField).first);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Utrecht');
      await t.pumpAndSettle();
      await t.tap(find.text('Utrecht').last);
      await t.pumpAndSettle();
      while (find.text(S.verder).evaluate().isNotEmpty) {
        await answerPanelsYesIfOpen(t);
        await t.tap(find.text(S.verder));
        await t.pumpAndSettle();
      }
      expect(find.byKey(const ValueKey('offgrid_kwh')), findsOneWidget);
      expect(find.byKey(const ValueKey('offgrid_soort')), findsNothing);
      expect(find.byKey(const ValueKey('offgrid_verbruik')), findsNothing);
      await t.tap(find.byKey(const ValueKey('offgrid_details')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('offgrid_soort')), findsOneWidget);
      expect(find.byKey(const ValueKey('offgrid_verbruik')), findsOneWidget);
      expect(find.byKey(const ValueKey('offgrid_omvormer')), findsOneWidget);
    });
  });
}
