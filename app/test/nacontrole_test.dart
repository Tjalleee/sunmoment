// Regression tests for the follow-up review of 16 October 2026
// (internal notes, "Nacontrole"). Each failed before the fix.
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart' show LabelAbove;
import 'package:sunmoment/ui/share_text.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_settings.dart';
import 'helpers_clock.dart';
import 'helpers_icon.dart';
import 'helpers_start.dart';

Appliance app(String id, TimerKind kind, {int minutes = 120}) => Appliance(
      id: id,
      peakKw: 2,
      programDuration: Duration(minutes: minutes),
      peakDuration: const Duration(minutes: 15),
      timerKind: kind,
    );

// A long sunny window, 09:00–17:00 UTC.
DayPlan longPlan(List<Appliance> apps) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: DateTime.utc(2027, 6, 15, 9),
      windowEndUtc: DateTime.utc(2027, 6, 15, 17),
      maxSurplusKw: 3,
      runs: [
        for (var i = 0; i < apps.length; i++)
          PlannedRun(
              appliance: apps[i],
              startUtc: DateTime.utc(2027, 6, 15, 9 + i)),
      ],
    );

void setUpPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget wrap(Widget home, {double textScale = 1}) => MaterialApp(
      theme: ThemeData(fontFamily: 'Roboto'),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    );

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  // update7 (tz): a Dutch roof's clock, as the app sets it, whatever the
  // phone's zone (without one, a phone in Kathmandu put the roof on
  // quarter hours).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  tearDown(() => useLanguage(AppLanguage.nl));

  group('a passed start is "start now", not "voorbij"', () {
    final late = DateTime.utc(2027, 6, 15, 10); // an hour after the start
    for (final kind in TimerKind.values) {
      test('$kind', () {
        final p = longPlan([app('wasmachine', kind)]);
        final run = p.runs.single;
        expect(isRunOver(run, late, windowEndUtc: p.windowEndUtc), isFalse);
        final i = timerInstruction(run, late);
        if (kind == TimerKind.startIn || kind == TimerKind.none) {
          expect(i.startNow, isTrue);
        }
        final msg = buildMorningMessage(p, late)!;
        expect(msg.body, isNot(contains('over 0')));
        expect(msg.body, isNot(contains('om 09:00')));
      });
    }

    test('the dryer too', () {
      final p = longPlan([Appliance.dryer]);
      expect(isRunOver(p.runs.single, late, windowEndUtc: p.windowEndUtc),
          isFalse);
      expect(buildMorningMessage(p, late)!.title,
          'Wasdroger: zet hem nu aan');
    });

    test('but not when it can no longer finish in the sun', () {
      final p = longPlan([app('wasmachine', TimerKind.startIn)]);
      expect(
          isRunOver(p.runs.single, DateTime.utc(2027, 6, 15, 16),
              windowEndUtc: p.windowEndUtc),
          isTrue);
    });
  });

  group('opening the app late', () {
    DateTime realStart(LateRun l, DateTime now) {
      final i = timerInstruction(l.run, now);
      return readyAtUtc(l.run, i, now)
          .subtract(l.run.appliance.programDuration);
    }

    test('two late runs never heat up together', () {
      final p = longPlan([
        app('wasmachine', TimerKind.readyIn),
        app('vaatwasser', TimerKind.endTime, minutes: 150),
      ]);
      final now = DateTime.utc(2027, 6, 15, 12, 13);
      final runs = staggeredRuns(p, now);
      expect(runs.every((r) => !r.over), isTrue);
      final gap = realStart(runs[1], now).difference(realStart(runs[0], now));
      expect(gap, greaterThanOrEqualTo(runs[0].run.appliance.peakDuration));
    });

    test('runs still ahead stay where they were planned', () {
      final p = longPlan([
        app('wasmachine', TimerKind.readyIn),
        app('vaatwasser', TimerKind.startIn),
      ]);
      final runs = staggeredRuns(p, DateTime.utc(2027, 6, 15, 6));
      expect(runs.map((r) => r.run.startUtc), p.runs.map((r) => r.startUtc));
    });

    test('a run marked as started never pushes the next one', () {
      final p = longPlan([
        app('wasmachine', TimerKind.readyIn),
        app('vaatwasser', TimerKind.startIn),
        Appliance.dryer,
      ]);
      for (final h in [10, 11, 12, 13]) {
        final now = DateTime.utc(2027, 6, 15, h, 15);
        final runs = staggeredRuns(p, now, started: {'wasmachine': null});
        // The dishwasher keeps its slot (or is simply late), never moved
        // further than the washer would have pushed it.
        expect(runs[1].run.startUtc, p.runs[1].startUtc, reason: '$h:15');
      }
    });

    test('nothing is ever moved out of the sun', () {
      // Window 09:00–12:00 UTC, three runs at 09/10/11, opened at 09:50.
      final p = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: DateTime.utc(2027, 6, 15, 9),
        windowEndUtc: DateTime.utc(2027, 6, 15, 12),
        maxSurplusKw: 3,
        runs: [
          PlannedRun(
              appliance: app('vaatwasser', TimerKind.startIn, minutes: 150),
              startUtc: DateTime.utc(2027, 6, 15, 9)),
          PlannedRun(
              appliance: app('wasmachine', TimerKind.readyIn),
              startUtc: DateTime.utc(2027, 6, 15, 10)),
          PlannedRun(
              appliance: Appliance.dryer,
              startUtc: DateTime.utc(2027, 6, 15, 11)),
        ],
      );
      for (var m = 0; m <= 180; m += 5) {
        final now = DateTime.utc(2027, 6, 15, 9).add(Duration(minutes: m));
        for (final l in staggeredRuns(p, now)) {
          if (l.over) continue;
          expect(l.run.startUtc.isBefore(p.windowEndUtc!), isTrue,
              reason: '${l.run.appliance.id} at +$m min');
        }
      }
    });
  });

  test('notifications carry a clock time next to a relative setting', () {
    final p = longPlan([app('wasmachine', TimerKind.readyIn)]);
    final morning = buildMorningMessage(p, DateTime.utc(2027, 6, 15, 5, 30))!;
    expect(morning.body, contains('Klaar rond '));
    final evening = buildEveningMessage(p, DateTime.utc(2027, 6, 14, 19))!;
    // The evening's clock time is tomorrow's: it says so.
    expect(evening.body, contains('Dan is hij morgen rond '));
  });

  test('the grey-day line offers something to do: the eco program', () {
    for (final l in AppLanguage.values) {
      final t = Strings.of(l).bewaarDeWas.toLowerCase();
      expect(
          ['eco', 'éco', 'öko', 'eko', 'إيكو', 'אקו', 'エコ'].any(t.contains), isTrue,
          reason: '$l: $t');
    }
  });

  test('the neutral grey-day line promises no sunnier day', () {
    for (final l in AppLanguage.values) {
      final t = Strings.of(l).bewaarDeWas;
      for (final w in ['zonnigere', 'sonnigeren', 'sunnier']) {
        expect(t, isNot(contains(w)));
      }
    }
  });

  test('the onboarding button no longer promises "every morning"', () {
    for (final l in AppLanguage.values) {
      final t = Strings.of(l).meldingKnop;
      for (final w in ['elke ochtend', 'jeden Morgen', 'every morning']) {
        expect(t, isNot(contains(w)));
      }
    }
  });

  group('stored data from older builds', () {
    test("'3.500' saved as 3.5 becomes 3500 again, with a fresh calibration",
        () {
      final s = Settings.fromJson({
        'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1,
        'yearlyKwh': 3.5, 'calibration': 1.2, 'calibrationV2': true,
      });
      expect(s.yearlyKwh, 3500);
      expect(s.calibration, 1.0);
      expect(s.computedCalibration(), greaterThan(0.6));
    });

    test('a normal yearly yield and calibration stay as they are', () {
      final s = Settings.fromJson({
        'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1,
        'yearlyKwh': 3500, 'calibration': 1.1, 'calibrationV2': true,
      });
      expect(s.yearlyKwh, 3500);
      expect(s.calibration, 1.1);
    });
  });

  group('watchdog yardstick', () {
    setUp(setUpPrefs);
    Future<Map<DateTime, List<WeatherStep>>> week(Settings s) async {
      final now = roofToday(s.tzName);
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day))
          .forecast(latitude: s.lat, longitude: s.lon);
      return groupByLocalDay(steps);
    }

    test('follows a yearly yield entered later, not the daily answers',
        () async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      final byDay = await week(s);
      await recordExpectedYield(s, byDay, placeNow());
      expect((await YieldLog.load()).baselineK, 1.0);

      s.yearlyKwh = 2600;
      s.calibration = 1.15; // daily answers must not enter the yardstick
      await recordExpectedYield(s, byDay, placeNow());
      final log = await YieldLog.load();
      expect(log.baselineK, closeTo(s.yearlyFactor(), 1e-9));
      expect(log.baselineK, lessThan(0.8));
    });

    test('an old log keeps its yardstick and its days', () async {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, yearlyKwh: 2600);
      final k = s.yearlyFactor() + 0.02;
      await YieldLog(baselineK: k, expected: {'2026-10-01': 10}).save();
      await recordExpectedYield(s, await week(s), placeNow());
      final log = await YieldLog.load();
      expect(log.baselineK, k);
      expect(log.expected['2026-10-01'], 10);
      expect(log.baselineFor, s.baselineFingerprint);
    });
  });

  group('one morning message a day', () {
    setUp(setUpPrefs);
    test('a message due earlier today counts as sent', () async {
      final now = DateTime(2026, 10, 27, 8);
      await SharedPreferencesAsync().setString('morning_at_v1',
          placeToUtc(DateTime(2026, 10, 27, 7, 30)).toIso8601String());
      expect(await Notifications.morningSentToday(now), isTrue);
      expect(
          await Notifications.morningSentToday(DateTime(2026, 10, 28, 6)),
          isFalse);
    });
  });

  test('share text uses home time, also from abroad', () {
    tzdata.initializeTimeZones();
    final t = DateTime.utc(2026, 10, 20, 8);
    expect(hhmmIn(t, 'Europe/Amsterdam'), '10:00');
    expect(hhmmIn(t, 'Europe/London'), '09:00');
    final p = longPlan([app('wasmachine', TimerKind.readyIn)]);
    final txt = buildShareText(
        plan: p,
        nowUtc: DateTime.utc(2027, 6, 15, 5),
        isToday: true,
        lowSunLine: '',
        roofTz: 'Europe/Amsterdam');
    expect(txt, contains('start 11:00'));
  });

  group('Today screen', () {
    setUp(setUpPrefs);
    Future<void> pumpToday(WidgetTester t, Settings s,
        {double textScale = 1, double width = 1080}) async {
      t.view.physicalSize = Size(width, 9000);
      t.view.devicePixelRatio = 2.75;
      addTearDown(t.view.reset);
      final now = roofToday(s.tzName);
      await t.pumpWidget(wrap(
        TodayScreen(
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day),
              cloudFactorPerDay: const [1.0, 1.0]),
        ),
        textScale: textScale,
      ));
      await settle(t);
    }

    // Pinned in the morning on the roof's clock: there is a run to log.
    testWidgets('a check mark stays with its appliance', (t) => atRoofTime(8, 0, () async {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1,
          applianceIds: {'wasmachine'});
      await pumpToday(t, s);
      // A timer to set now: the button says "Timer gezet".
      await t.tap(find.text(S.timerGezet));
      await settle(t);
      expect(findIcon(Icons.check_circle), findsOneWidget);
      // Another appliance in the same place on the screen.
      s.applianceIds = {'vaatwasser'};
      final refresh = t.state<RefreshIndicatorState>(
          find.byType(RefreshIndicator));
      unawaited(refresh.show());
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 400));
        await settle(t);
      }
      expect(find.textContaining(S.vaatwasser), findsWidgets);
      expect(find.text(S.timerGezet), findsOneWidget);
      expect(findIcon(Icons.check_circle), findsNothing);
    }));

    testWidgets('no appliances chosen: the screen says so', (t) async {
      await pumpToday(t,
          Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, applianceIds: {}));
      expect(find.text(S.geenApparaten), findsOneWidget);
    });

    testWidgets('largest font on a narrow phone: nothing overflows', (t) async {
      // Real Roboto metrics, as on a phone (the test font measures
      // differently and hides the overflow).
      await t.runAsync(() async {
        final root = Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter';
        final loader = FontLoader('Roboto');
        for (final w in ['Regular', 'Medium', 'Bold']) {
          final bytes = File('$root/bin/cache/artifacts/material_fonts/'
                  'Roboto-$w.ttf')
              .readAsBytesSync();
          loader.addFont(Future.value(ByteData.view(bytes.buffer)));
        }
        await loader.load();
      });
      await pumpToday(t, Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
          textScale: 2.0, width: 320 * 2.75);
      expect(t.takeException(), isNull);
    });
  });

  group('onboarding', () {
    setUp(setUpPrefs);
    Future<void> toStep3(WidgetTester t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      await t.pumpWidget(wrap(OnboardingScreen(onFinished: (_) {})));
      await answerPanelsYesIfOpen(t);
      await t.tap(find.text('Verder'));
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField).first);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Utrecht');
      await t.pumpAndSettle();
      await t.tap(find.text('Utrecht').last);
      await t.pumpAndSettle();
    }

    testWidgets("Android's back gesture goes one step back", (t) async {
      await toStep3(t);
      // Kernflow B3: two steps with panels: the question, then the place
      // with the panels.
      expect(find.bySemanticsLabel(S.stapVan(2, 2)), findsOneWidget);
      final handled = await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(handled, isTrue);
      expect(find.bySemanticsLabel(S.stapVan(1, 2)), findsOneWidget);
    });

    testWidgets('plug-in solar on and off again keeps the panels', (t) async {
      await toStep3(t);
      final before = find.text(S.panelenAantal(10));
      expect(before, findsOneWidget);
      // Review 7, fix 7: no roof details in the start; two chips.
      expect(find.byKey(const ValueKey('dak_details')), findsNothing);
      expect(find.byKey(const ValueKey('plek_roofAndPlugIn')), findsNothing);
      expect(find.text(S.alleenStekker), findsNothing);
      await t.tap(find.byKey(const ValueKey('plek_plugInOnly')));
      await t.pump();
      expect(find.text(S.panelenAantal(2)), findsOneWidget);
      // Kernflow B3: [Op het dak] stands on the screen itself too.
      await t.tap(find.byKey(const ValueKey('plek_roof')));
      await t.pump();
      expect(find.text(S.panelenAantal(10)),
          findsOneWidget);
    });
  });

  testWidgets('typing the yearly yield back keeps the learned correction',
      (t) async {
    setUpPrefs();
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final s = Settings(
        placeName: 'Utrecht', lat: 52.1, lon: 5.1, yearlyKwh: 3500)
      ..calibration = 1.2;
    await t.pumpWidget(wrap(SettingsScreen(settings: s)));
    await openSettingsGroups(t);
    // The name above the field (review 5, §7, r5-f).
    final field = find.descendant(
        of: find.widgetWithText(LabelAbove, S.jaarOpbrengstKort),
        matching: find.byType(TextField));
    await t.enterText(field, '35000');
    expect(s.calibration, 1.0);
    await t.enterText(field, '3500');
    expect(s.calibration, 1.2);
  });

  group('last review', () {
    setUp(setUpPrefs);

    test('opening the app after the message does not erase that it went out',
        () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      // The real plugin code, with Android's side answered by the test.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('dexterous.com/flutter/local_notifications'),
              (call) async => call.method == 'initialize' ? true : null);
      await Notifications.useTimeZone('Europe/Amsterdam');
      // Pinned at 10:00 on the roof's clock, so "an hour ago" is always
      // today (between 00:00 and 01:00 it used to fall on yesterday).
      await atRoofTime(10, 0, () async {
        final now = placeNow();
        // Today's message was due an hour ago.
        final dueUtc = utcNow().subtract(const Duration(hours: 1));
        final due = placeTime(dueUtc);
        await SharedPreferencesAsync()
            .setString('morning_at_v1', dueUtc.toIso8601String());
        // The app opens: the pipeline schedules tomorrow's message.
        await Notifications.scheduleMorning(
          title: 't',
          body: 'b',
          hour: due.hour,
          minute: due.minute,
          day: DateTime(now.year, now.month, now.day + 1),
        );
        expect(await Notifications.morningSentToday(now), isTrue);
      });
    });

    test('an old log with a 0.6 yardstick from "3.500" is set again',
        () async {
      final s = Settings.fromJson({
        'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1,
        'yearlyKwh': 3.5, 'calibrationV2': true,
      });
      await YieldLog(baselineK: 0.6, expected: {'2026-10-01': 6}).save();
      final now = roofToday(s.tzName);
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day))
          .forecast(latitude: s.lat, longitude: s.lon);
      await recordExpectedYield(s, groupByLocalDay(steps), now);
      final log = await YieldLog.load();
      expect(log.baselineK, closeTo(s.yearlyFactor(), 1e-9));
      expect(log.expected.containsKey('2026-10-01'), isFalse);
    });

    test('the dryer hint names no day', () {
      for (final l in AppLanguage.values) {
        final t = Strings.of(l).drogerNaThuiskomst;
        for (final w in ['Vandaag', 'Heute', 'Today']) {
          expect(t, isNot(contains(w)));
        }
      }
    });
  });
}
