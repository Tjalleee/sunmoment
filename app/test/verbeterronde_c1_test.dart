// Round C1 (7 December 2026): the contract summary shows the own weekend
// and season hours (A3), the contract screen says when season hours do
// nothing or the weekend comes first (A6), the French season note goes
// once those hours are filled in (A7), "Past je contract bij je?" says
// where it cannot count (A8), and "Panelen onder sneeuw" is offered for
// tomorrow too (A4).
//
//   cd app && TZ=UTC flutter test test/verbeterronde_c1_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/today.dart';

const _gb = TariffPlace(Country.gb, placeName: 'London');
const _fr = TariffPlace(Country.fr, placeName: 'Lyon');

const _week = Contract(
    kind: ContractKind.timeOfUse,
    blocks: [HourBlock(23 * 60, 7 * 60)],
    currency: 'GBP');

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(const {});
}

Future<void> _fields(WidgetTester t, Contract c, TariffPlace place) async {
  await t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(
              child: ContractFields(
                  value: c,
                  place: place,
                  currency: 'EUR',
                  offersDynamic: false,
                  showPrices: false,
                  onChanged: (_) {})))));
}

Future<void> _settle(WidgetTester t, [int n = 14]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    weekendBlocksEnabled = true;
    seasonBlocksEnabled = true;
  });
  tearDown(() {
    weekendBlocksEnabled = kWeekendBlocks;
    seasonBlocksEnabled = kSeasonBlocks;
  });

  group('A3 the summary shows the weekend and season hours', () {
    test('none: no second line', () {
      expect(contractSummaryMore(_week, _gb), isNull);
      expect(contractSummaryMore(null, _gb), isNull);
      expect(
          contractSummaryMore(
              const Contract(kind: ContractKind.single), _gb),
          isNull);
    });

    test('the whole weekend, or its own hours', () {
      expect(contractSummaryMore(_week.copyWith(weekendCheap: true), _gb),
          S.weekendGoedkoop);
      final line = contractSummaryMore(
          _week.copyWith(weekendBlocks: const [HourBlock(11 * 60, 17 * 60)]),
          _gb)!;
      expect(line, contains(weekendDaysText('GB')));
      expect(line, contains('11:00–17:00'));
    });

    test('season hours with their months, over New Year too', () {
      final summer = contractSummaryMore(
          _week.copyWith(
              seasonBlocks: const [HourBlock(11 * 60, 15 * 60)],
              seasonMonths: const [6, 7, 8, 9]),
          _gb)!;
      expect(summer, 'Juni – september: 11:00–15:00');
      final winter = contractSummaryMore(
          _week.copyWith(
              seasonBlocks: const [HourBlock(1 * 60, 6 * 60)],
              seasonMonths: const [1, 2, 3, 11, 12]),
          _gb)!;
      expect(winter, startsWith('November – maart'));
      final apart = contractSummaryMore(
          _week.copyWith(
              seasonBlocks: const [HourBlock(1 * 60, 6 * 60)],
              seasonMonths: const [1, 5]),
          _gb)!;
      expect(apart, startsWith('Januari${S.listSeparator}mei'));
    });

    test('season hours without a month hold nowhere: left out', () {
      expect(
          contractSummaryMore(
              _week.copyWith(
                  seasonBlocks: const [HourBlock(11 * 60, 15 * 60)]),
              _gb),
          isNull);
    });

    test('both on one line, in every language', () {
      final c = _week.copyWith(
          weekendCheap: true,
          seasonBlocks: const [HourBlock(11 * 60, 15 * 60)],
          seasonMonths: const [6, 7]);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final line = contractSummaryMore(c, _gb)!;
        expect(line, contains(S.weekendGoedkoop), reason: l.name);
        expect(line, contains(' · '), reason: l.name);
      }
    });
  });

  group('A6 and A7 notes under the season hours', () {
    testWidgets('no month chosen: say so', (t) async {
      await _fields(
          t,
          _week.copyWith(seasonBlocks: const [HourBlock(11 * 60, 15 * 60)]),
          _gb);
      expect(find.byKey(const ValueKey('seizoen_geen_maand')), findsOneWidget);
      expect(find.text(S.seizoenGeenMaand), findsOneWidget);
      expect(find.byKey(const ValueKey('seizoen_weekend_voorrang')),
          findsNothing);
    });

    testWidgets('weekend and season hours: the weekend comes first',
        (t) async {
      for (final c in [
        _week.copyWith(weekendCheap: true),
        _week.copyWith(weekendBlocks: const [HourBlock(10 * 60, 16 * 60)]),
      ]) {
        await _fields(
            t,
            c.copyWith(
                seasonBlocks: const [HourBlock(11 * 60, 15 * 60)],
                seasonMonths: const [6, 7]),
            _gb);
        expect(find.byKey(const ValueKey('seizoen_weekend_voorrang')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('seizoen_geen_maand')), findsNothing);
      }
      // As the schedule does: Saturday 12 June 2027 at 10:30 follows the
      // weekend's hours, not the season's.
      final s = scheduleFor(
          _week.copyWith(
              weekendBlocks: const [HourBlock(10 * 60, 11 * 60)],
              seasonBlocks: const [HourBlock(12 * 60, 13 * 60)],
              seasonMonths: const [6]),
          _gb,
          currency: 'GBP')!;
      expect(s.bandAt(DateTime(2027, 6, 12, 10, 30)), Band.offPeak);
      expect(s.bandAt(DateTime(2027, 6, 12, 12, 30)), Band.peak);
      expect(s.bandAt(DateTime(2027, 6, 10, 12, 30)), Band.offPeak);
    });

    testWidgets('only season hours: no note', (t) async {
      await _fields(
          t,
          _week.copyWith(
              seasonBlocks: const [HourBlock(11 * 60, 15 * 60)],
              seasonMonths: const [6, 7]),
          _gb);
      expect(find.byKey(const ValueKey('seizoen_geen_maand')), findsNothing);
      expect(find.byKey(const ValueKey('seizoen_weekend_voorrang')),
          findsNothing);
    });

    testWidgets('France: the season note goes once season hours are set',
        (t) async {
      const own = Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(22 * 60, 6 * 60)],
          currency: 'EUR');
      await _fields(t, own, _fr);
      expect(find.byKey(const ValueKey('fr_seizoen')), findsOneWidget);
      await _fields(
          t,
          own.copyWith(
              seasonBlocks: const [HourBlock(23 * 60, 7 * 60)],
              seasonMonths: const [4, 5, 6, 7, 8, 9, 10]),
          _fr);
      expect(find.byKey(const ValueKey('fr_seizoen')), findsNothing);
      // Hours without a month change nothing: the note stays.
      await _fields(
          t,
          own.copyWith(seasonBlocks: const [HourBlock(23 * 60, 7 * 60)]),
          _fr);
      expect(find.byKey(const ValueKey('fr_seizoen')), findsOneWidget);
    });
  });

  group('A8 the contract check says where it cannot count', () {
    test('own cheap hours: it can (no line)', () {
      final s = Settings(
          country: Country.gb,
          placeName: 'London',
          lat: 51.5,
          lon: -0.1,
          contract: _week);
      expect(contractCheckCannot(s), isFalse);
    });

    test('cheap hours with hourly prices', () {
      final s = Settings(
          country: Country.gb,
          placeName: 'London',
          lat: 51.5,
          lon: -0.1,
          contract: _week)
        ..dynamicContract = true;
      expect(contractCheckCannot(s), isTrue);
    });

    test('Danish grid tariffs', () {
      final s = Settings(
          country: Country.dk,
          placeName: 'København',
          lat: 55.68,
          lon: 12.57,
          contract: const Contract(
              kind: ContractKind.timeOfUse, preset: 'dk_net', currency: 'DKK'));
      expect(s.tariffSchedule?.isDkGrid, isTrue);
      expect(contractCheckCannot(s), isTrue);
    });

    test('no contract, one price or hourly: not this card', () {
      for (final c in [
        null,
        const Contract(kind: ContractKind.single),
        const Contract(kind: ContractKind.dynamic),
      ]) {
        final s = Settings(
            country: Country.nl,
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            contract: c);
        expect(contractCheckCannot(s), isFalse, reason: '$c');
      }
    });

    test('the line in every language, without an amount', () {
      final nl = Strings.of(AppLanguage.nl).contractCheckKanNiet;
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        for (final t in [
          s.contractCheckKanNiet,
          s.seizoenGeenMaand,
          s.seizoenWeekendVoorrang,
        ]) {
          expect(t.trim(), isNotEmpty, reason: l.name);
        }
        // No amount, nothing counted.
        expect(RegExp(r'\d').hasMatch(s.contractCheckKanNiet), isFalse,
            reason: l.name);
        if (l != AppLanguage.nl) {
          expect(s.contractCheckKanNiet, isNot(nl), reason: l.name);
        }
      }
    });
  });

  group('A4 snow for tomorrow', () {
    Settings utrecht() => Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: true,
        panels: 10,
        applianceIds: {'wasmachine', 'vaatwasser'});

    // Snow round (23 December 2026): the choice needs a cold hour in the
    // forecast (core/snow_chance.dart); [temps]: °C per day.
    Future<void> tomorrow(WidgetTester t, Settings s, DateTime day,
        {List<double> temps = const [0.5, 0.5, 0.5],
        bool tomorrowTab = true,
        int hour = 19}) async {
      await withClock(
          Clock.fixed(
              placeToUtc(DateTime(day.year, day.month, day.day, hour))),
          () async {
        await Access.startTrialIfNeeded();
        t.view.physicalSize = const Size(1080, 7000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('nl', 'NL')],
            locale: const Locale('nl', 'NL'),
            home: TodayScreen(
                key: UniqueKey(),
                settings: s,
                autoTomorrow: tomorrowTab,
                weather: FakeWeatherSource(
                    firstDayUtc: DateTime.utc(day.year, day.month, day.day),
                    cloudFactorPerDay: const [1.0, 1.0, 1.0],
                    tempPerDay: temps))));
        await _settle(t);
      });
    }

    testWidgets('marked from the Tomorrow tab; the plan of tomorrow follows',
        (t) async {
      _prefs();
      usePlaceZone('Europe/Amsterdam');
      addTearDown(() => usePlaceZone(null));
      final s = utrecht();
      final today = DateTime(2027, 3, 9);
      final next = DateTime(2027, 3, 10);
      await tomorrow(t, s, today);
      final button = find.byKey(const ValueKey('sneeuw_morgen'));
      expect(button, findsOneWidget);
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2027, 3, 9, 19))), () async {
        await t.ensureVisible(button);
        await t.tap(button);
        await _settle(t, 6);
      });
      expect(s.snowOn(next), isTrue);
      expect(s.snowOn(today), isFalse);
      // The way back, and the snackbar says no "vandaag".
      expect(find.byKey(const ValueKey('sneeuw_regel')), findsOneWidget);
      expect(find.text(S.sneeuwGezet), findsNothing);
      // Tomorrow's plan no longer counts on the sun: its button is gone
      // with the plan (the evening message and the widget plan the same
      // day with [Settings.snowOn], core/day_inputs.dart).
      expect(find.byKey(const ValueKey('sneeuw_morgen')), findsNothing);
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2027, 3, 9, 19))), () async {
        await t.tap(find.byKey(const ValueKey('sneeuw_ongedaan')));
        await _settle(t, 6);
      });
      expect(s.snowOn(next), isFalse);
    });

    testWidgets('not without a cold hour, even in May', (t) async {
      _prefs();
      usePlaceZone('Europe/Amsterdam');
      addTearDown(() => usePlaceZone(null));
      await tomorrow(t, utrecht(), DateTime(2027, 5, 9),
          temps: const [14, 15, 15]);
      expect(find.byKey(const ValueKey('sneeuw_morgen')), findsNothing);
    });

    testWidgets('a mild December: no snow choice for tomorrow', (t) async {
      _prefs();
      usePlaceZone('Europe/Amsterdam');
      addTearDown(() => usePlaceZone(null));
      await tomorrow(t, utrecht(), DateTime(2026, 12, 23),
          temps: const [9, 10, 9]);
      expect(find.byKey(const ValueKey('sneeuw_morgen')), findsNothing);
    });

    testWidgets('frost forecast for tomorrow: offered', (t) async {
      _prefs();
      usePlaceZone('Europe/Amsterdam');
      addTearDown(() => usePlaceZone(null));
      await tomorrow(t, utrecht(), DateTime(2026, 12, 23),
          temps: const [7, 1, 3]);
      expect(find.byKey(const ValueKey('sneeuw_morgen')), findsOneWidget);
    });

    testWidgets('a cold today counts for tomorrow (snow stays)', (t) async {
      _prefs();
      usePlaceZone('Europe/Amsterdam');
      addTearDown(() => usePlaceZone(null));
      await tomorrow(t, utrecht(), DateTime(2026, 12, 23),
          temps: const [-1, 6, 6]);
      expect(find.byKey(const ValueKey('sneeuw_morgen')), findsOneWidget);
    });

    // The plan row's menu on Today: the same rule.
    Future<bool> menuOffersSnow(WidgetTester t, List<double> temps) async {
      _prefs();
      usePlaceZone('Europe/Amsterdam');
      addTearDown(() => usePlaceZone(null));
      final day = DateTime(2026, 12, 23);
      await tomorrow(t, utrecht(), day,
          temps: temps, tomorrowTab: false, hour: 8);
      final menu = find.byKey(const ValueKey('keuzes_wasmachine'));
      expect(menu, findsOneWidget);
      await withClock(Clock.fixed(placeToUtc(DateTime(2026, 12, 23, 8))),
          () async {
        await t.ensureVisible(menu);
        await t.tap(menu);
        await _settle(t, 6);
      });
      return find
          .byKey(const ValueKey('sneeuw_wasmachine'))
          .evaluate()
          .isNotEmpty;
    }

    testWidgets('Today, mild December: not in the menu', (t) async {
      expect(await menuOffersSnow(t, const [9, 10, 9]), isFalse);
    });

    testWidgets('Today, frost forecast: in the menu', (t) async {
      expect(await menuOffersSnow(t, const [0, 4, 4]), isTrue);
    });

    testWidgets('today marked as snow: offered for tomorrow, mild or not',
        (t) async {
      _prefs();
      usePlaceZone('Europe/Amsterdam');
      addTearDown(() => usePlaceZone(null));
      final s = utrecht()..markSnow(DateTime(2026, 12, 23));
      await tomorrow(t, s, DateTime(2026, 12, 23), temps: const [9, 10, 9]);
      expect(find.byKey(const ValueKey('sneeuw_morgen')), findsOneWidget);
    });
  });
}
