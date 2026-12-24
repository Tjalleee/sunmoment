// Update 3, build agent u3today: the widget's grey line when the time does
// not matter (D35, widget part), the bar for a phone clock that is clearly
// wrong, tonight's cheap run on the widget and on Today, and the word on
// the button ("Timer gezet" / "Aangezet") against the first-week hint.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/update3_u3today_test.dart
import 'package:sunmoment/config.dart';
import 'dart:io' show HttpDate;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart' show syncWidgetForTest;
import 'package:sunmoment/background/scheduler/common.dart' show cheapLine;
import 'package:sunmoment/background/scheduler/widget_texts.dart'
    show tonightCheapLine;
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show CheapRun;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart'
    show
        debugResetPhoneClock,
        groupByLocalDay,
        kPhoneClockNote,
        notePhoneClock;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/savings.dart' show OwnTariff;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/banners.dart';
import 'package:sunmoment/ui/today/tariff_day.dart' show cheapRowLine;

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  resetForecastFetch();
}

Settings _utrecht({int panels = 10}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    applianceIds: const {'wasmachine', 'vaatwasser'},
    timersConfirmed: true)
  ..panels = panels;

/// The widget's stored keys after the task's run at [wall], from a
/// forecast with [clouds] per day from the day before [wall] on.
Future<Map<String, Object?>> _widget(
    Settings s, DateTime wall, List<double> clouds) async {
  _prefs();
  return withClock(Clock.fixed(placeToUtc(wall)), () async {
    await Access.startTrialIfNeeded();
    final steps = await FakeWeatherSource(
            firstDayUtc: DateTime.utc(wall.year, wall.month, wall.day - 1),
            cloudFactorPerDay: clouds)
        .forecast(latitude: s.lat, longitude: s.lon, days: clouds.length);
    await ForecastCache(
            fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
        .save();
    await syncWidgetForTest(s, groupByLocalDay(steps), wall);
    final p = await SharedPreferences.getInstance();
    return {
      for (final k in p.getKeys()) k.replaceFirst('flutter.', ''): p.get(k)
    };
  });
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Future<void> _settle(WidgetTester t, [int n = 14]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _today(WidgetTester t, Settings s, DateTime wall) =>
    withClock(Clock.fixed(placeToUtc(wall)), () async {
      await Access.startTrialIfNeeded();
      t.view.physicalSize = const Size(1080, 7000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(TodayScreen(
          key: UniqueKey(),
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(wall.year, wall.month, wall.day),
              cloudFactorPerDay: const [1, 1, 1, 1, 1]))));
      await _settle(t);
    });

void main() {
  // These tests were written for the times without E4's margin at the
  // edge of the cheap hours (on since 29 November 2026; its own tests are
  // in prijs_groep_test.dart).
  setUpAll(() => cheapEdgeMarginEnabled = false);
  tearDownAll(() => cheapEdgeMarginEnabled = kEdgeMargin);
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    debugResetPhoneClock();
  });
  tearDown(debugResetPhoneClock);

  group('1. D35 (widget part): the grey line when the time does not matter',
      () {
    test('the synced widget says "Het tijdstip maakt niet uit", no day to wait for',
        () async {
      // A grey today, sunny days after it: Today would say "Wacht tot …".
      const clouds = [0.05, 0.05, 1.0, 1.0, 1.0, 1.0];
      final wall = DateTime(2026, 11, 18, 10);
      final plain = await _widget(_utrecht(), wall, clouds);
      expect('${plain['zn_today_line']}', isNot(S.widgetTijdMaaktNietUit),
          reason: 'the gate must matter in this scenario');
      final quiet = _utrecht()
        ..ownTariff =
            const OwnTariff(price: 0.30, export: 0.30, currency: 'EUR');
      expect(quiet.timingQuiet, isTrue);
      final p = await _widget(quiet, wall, clouds);
      expect(p['zn_today_title_on_day'], S.widgetWeinigZon(isToday: true));
      expect(p['zn_today_line'], S.widgetTijdMaaktNietUit);
      expect('${p['zn_today_extra']}', isEmpty);
    });
  });

  group('2. the bar for a phone clock that is clearly wrong', () {
    test('only past kPhoneClockNote, either way', () {
      expect(phoneClockWrong(), isFalse);
      expect(phoneClockWrong(const Duration(minutes: 5)), isFalse);
      expect(phoneClockWrong(kPhoneClockNote), isFalse);
      expect(
          phoneClockWrong(kPhoneClockNote + const Duration(minutes: 1)), isTrue);
      expect(phoneClockWrong(const Duration(hours: -2)), isTrue);
      expect(phoneClockWrong(const Duration(days: 400)), isTrue);
    });

    test('read from the weather server\'s Date header', () {
      final phone = DateTime.utc(2026, 11, 21, 10);
      notePhoneClock(
          HttpDate.format(phone.add(const Duration(minutes: 3))), phone);
      expect(phoneClockWrong(), isFalse);
      notePhoneClock(HttpDate.format(phone.add(const Duration(hours: 2))),
          phone);
      expect(phoneClockWrong(), isTrue);
    });

    test('a real sentence in every language', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.telefoonKlokFout.trim(), isNotEmpty, reason: l.name);
        if (l != AppLanguage.en) {
          useLanguage(AppLanguage.en);
          final en = S.telefoonKlokFout;
          useLanguage(l);
          expect(S.telefoonKlokFout, isNot(en), reason: l.name);
        }
      }
    });

    testWidgets('on top of Today when the clock is off, not otherwise',
        (t) async {
      _prefs();
      final wall = DateTime(2027, 6, 15, 9);
      await _today(t, _utrecht(), wall);
      expect(find.byKey(const ValueKey('klok_balk')), findsNothing);

      _prefs();
      final phone = placeToUtc(wall);
      notePhoneClock(
          HttpDate.format(phone.add(const Duration(hours: 1))), phone);
      await _today(t, _utrecht(), wall);
      expect(find.byKey(const ValueKey('klok_balk')), findsOneWidget);
      expect(find.text(S.telefoonKlokFout), findsOneWidget);
    });
  });

  group('3. tonight\'s cheap run: the same words on the widget and Today',
      () {
    test('the names joined as Today\'s price lines join them', () {
      final r = CheapRun(const ['vaatwasser', 'wasdroger'],
          placeToUtc(DateTime(2026, 11, 20, 23)),
          placeToUtc(DateTime(2026, 11, 21, 0, 50)));
      final seen = placeToUtc(DateTime(2026, 11, 20, 20));
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final names = S.joinNames([
          S.applianceName('vaatwasser'),
          S.applianceName('wasdroger')
        ]);
        expect(tonightCheapLine(r, seen), contains(names), reason: l.name);
        expect(cheapLine(r), contains(names), reason: l.name);
      }
      useLanguage(AppLanguage.ja);
      expect(tonightCheapLine(r, seen), contains('、'));
    });

    test('in the evening the widget names tonight\'s run Today shows',
        () async {
      // Too few panels: the dishwasher goes on tonight's cheap hours.
      final s = _utrecht(panels: 1)
        ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'}
        ..contract = const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(23 * 60, 7 * 60)],
            currency: 'EUR');
      final p = await _widget(
          s, DateTime(2026, 11, 18, 20), List.filled(6, 1.0));
      final tonight = '${p['zn_tomorrow_extra']}';
      expect(tonight, contains(S.vandaagTijd('23:00')));
      expect(tonight, contains(S.applianceName('vaatwasser')));
      // On its own day the slot does not say "vandaag" for last night.
      expect('${p['zn_tomorrow_extra_on_day']}',
          isNot(contains(S.vandaagTijd('23:00'))));
    });
  });

  group('4. the button\'s word agrees with the first-week hint', () {
    const own = Appliance(
      id: 'eigen_1',
      peakKw: 0.7,
      programDuration: Duration(minutes: 120),
      peakDuration: Duration(minutes: 10),
      timerKind: TimerKind.readyIn,
    );
    const washer = Appliance(
      id: 'wasmachine',
      peakKw: 2,
      programDuration: Duration(minutes: 112),
      peakDuration: Duration(minutes: 12),
      timerKind: TimerKind.readyIn,
    );
    // Read inside the tests: the place zone is set in setUp, after the
    // group body runs (a phone in UTC would otherwise read 23:00 as UTC).
    late final now = placeToUtc(DateTime(2026, 11, 20, 20));
    late final start = placeToUtc(DateTime(2026, 11, 20, 23));

    test('a row in the cheap hours: "Aangezet" while the timer is not known',
        () {
      final s = _utrecht()..timersConfirmed = false;
      expect(timerUnknown(s), isTrue);
      // The hint names "Aangezet" then (earn_back.dart: timer false).
      for (final a in [washer, own]) {
        final l = cheapRowLine(s, a, start, isToday: true, nowUtc: now);
        expect(l.timer, isFalse, reason: a.id);
        // update 4 (u4today, a50 #49): the hand wording, an act.
        expect(l.line, S.laatRondStarten('23:00'), reason: a.id);
      }
      // Known: "Timer gezet", as the hint says.
      s.timersConfirmed = true;
      final known = cheapRowLine(s, own, start, isToday: true, nowUtc: now);
      expect(known.timer, isTrue);
    });

    test('the widget\'s button and the app icon: "aangezet" while not known',
        () {
      final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: placeToUtc(DateTime(2026, 11, 20, 10)),
        windowEndUtc: placeToUtc(DateTime(2026, 11, 20, 15)),
        maxSurplusKw: 3,
        runs: [
          PlannedRun(
              appliance: washer,
              startUtc: placeToUtc(DateTime(2026, 11, 20, 12)))
        ],
      );
      final at = placeToUtc(DateTime(2026, 11, 20, 8));
      final known = runActionsFor(
          today: plan, localToday: DateTime(2026, 11, 20), nowUtc: at);
      expect(known.any((a) => a.timer), isTrue);
      final unknown = runActionsFor(
          today: plan,
          localToday: DateTime(2026, 11, 20),
          nowUtc: at,
          unknownAll: true);
      expect(unknown, isNotEmpty);
      expect(unknown.every((a) => !a.timer), isTrue);
      // From now on: the row on Today has its button now.
      expect(unknown.first.fromUtc, isNull);
      final shortcuts = shortcutsFor(
          today: plan,
          localToday: DateTime(2026, 11, 20),
          nowUtc: at,
          unlocked: true,
          unknownAll: true);
      final aan = shortcuts.where((x) => x.id == 'aan_wasmachine').toList();
      expect(aan, isNotEmpty);
      expect(aan.first.longLabel, S.actieAangezet(S.applianceName('wasmachine')));
    });

    test('the hint\'s word is one a button on that path shows', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.eersteWeek(panelen: true, timer: false), contains(S.gedaan),
            reason: l.name);
        expect(S.eersteWeek(panelen: true), contains(S.timerGezet),
            reason: l.name);
      }
    });
  });
}
