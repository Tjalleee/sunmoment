// Shortcuts on the app icon (research of 28 October 2026, §3.3): which
// ones, their words, what the widget data holds, and what a tap does.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

Settings _utrecht() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'});

/// Today's plan on a sunny day (the fake forecast).
Future<DayPlan> _plan(Settings s, DateTime today, {double cloud = 1.0}) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(today.year, today.month, today.day),
          cloudFactorPerDay: [cloud, cloud])
      .forecast(latitude: s.lat, longitude: s.lon, days: 2);
  return planDay(s, groupByLocalDay(steps), today).plan;
}

const _system = MethodChannel('app.sunmoment/system');

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('shortcutsFor', () {
    test('a run first while it asks for a tap, then Morgen and Delen',
        () async {
      await atRoofTime(9, 40, () async {
        final s = _utrecht();
        final today = roofToday();
        final plan = await _plan(s, today);
        final now = utcNow();
        final list = shortcutsFor(
            today: plan, localToday: today, nowUtc: now, unlocked: true);
        expect(list.last.id, 'delen');
        expect(list[list.length - 2].id, 'morgen');
        final runs = list.where((x) => x.id.startsWith('aan_')).toList();
        expect(runs, isNotEmpty);
        // At most two appliances.
        expect(runs.map((x) => x.id).toSet().length, lessThanOrEqualTo(2));
        final views = runViews(plan, now);
        for (final x in runs) {
          final id = x.id.substring(4);
          final v = views.singleWhere((v) => v.applianceId == id);
          expect(x.action, 'aan|${isoDay(today)}|$id');
          expect(x.untilUtc!.isAfter(plan.windowEndUtc!), isFalse);
          // The words follow the card: "Timer gezet" while its timer is to
          // be set, "aangezet" from its start.
          final timerNow = !v.instr.startNow &&
              v.instr.kind != TimerKind.none &&
              (x.fromUtc == null || !x.fromUtc!.isAfter(now));
          if (x.fromUtc == null || !x.fromUtc!.isAfter(now)) {
            expect(
                x.longLabel,
                timerNow
                    ? S.actieTimerGezet(S.applianceName(id))
                    : S.actieAangezet(S.applianceName(id)));
          } else {
            expect(x.longLabel, S.actieAangezet(S.applianceName(id)));
          }
        }
        // A machine with a timer: "Timer gezet" until its start, then
        // "aangezet" until the end of the window.
        final washer = runs.where((x) => x.id == 'aan_wasmachine').toList();
        if (washer.length == 2) {
          expect(washer.first.longLabel, S.actieTimerGezet(S.wasmachine));
          expect(washer.last.fromUtc, washer.first.untilUtc);
          expect(washer.last.untilUtc, plan.windowEndUtc);
        }
      });
    });

    test('not for a run marked done, nor after the window', () async {
      await atRoofTime(9, 40, () async {
        final s = _utrecht();
        final today = roofToday();
        final plan = await _plan(s, today);
        final started = {for (final r in plan.runs) r.appliance.id: null};
        final list = shortcutsFor(
            today: plan,
            localToday: today,
            nowUtc: utcNow(),
            started: started,
            unlocked: true);
        expect(list.map((x) => x.id), ['morgen', 'delen', 'vraag']);
        final late = shortcutsFor(
            today: plan,
            localToday: today,
            nowUtc: plan.windowEndUtc!.add(const Duration(minutes: 1)),
            unlocked: true);
        expect(late.map((x) => x.id), ['morgen', 'delen', 'vraag']);
      });
    });

    test('a grey day: no run; nothing to share: no Delen', () async {
      await atRoofTime(9, 40, () async {
        final s = _utrecht();
        final today = roofToday();
        final plan = await _plan(s, today, cloud: 0.05);
        expect(plan.verdict, DayVerdict.weinigZon);
        final list = shortcutsFor(
            today: plan,
            localToday: today,
            nowUtc: utcNow(),
            unlocked: true,
            canShare: false);
        expect(list.map((x) => x.id), ['morgen', 'vraag']);
      });
    });

    test('after the trial: none; nothing past its end', () async {
      await atRoofTime(9, 40, () async {
        final s = _utrecht();
        final today = roofToday();
        final plan = await _plan(s, today);
        expect(
            shortcutsFor(
                today: plan,
                localToday: today,
                nowUtc: utcNow(),
                unlocked: false),
            isEmpty);
        final lock = utcNow().add(const Duration(hours: 1));
        for (final x in shortcutsFor(
            today: plan,
            localToday: today,
            nowUtc: utcNow(),
            unlocked: true,
            lockAtUtc: lock)) {
          expect(x.untilUtc!.isAfter(lock), isFalse, reason: x.id);
        }
      });
    });

    test('labels fit in every language', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final list = shortcutsFor(
            today: null,
            localToday: DateTime(2026, 10, 28),
            nowUtc: DateTime.utc(2026, 10, 28, 8),
            unlocked: true);
        for (final x in list) {
          expect(x.shortLabel.length, lessThanOrEqualTo(10),
              reason: '${l.name} ${x.shortLabel}');
          expect(x.longLabel.length, lessThanOrEqualTo(25),
              reason: '${l.name} ${x.longLabel}');
        }
      }
    });
  });

  group('next to the widget data', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('stored as JSON with its times', () async {
      final until = DateTime.utc(2026, 10, 28, 15);
      await saveShortcuts([
        AppShortcut(
            id: 'aan_wasmachine',
            shortLabel: 'Wasmachine',
            longLabel: 'Wasmachine aangezet',
            action: 'aan|2026-10-28|wasmachine',
            untilUtc: until),
      ]);
      final prefs = await SharedPreferences.getInstance();
      final j = jsonDecode(prefs.getString(shortcutsKey)!) as List;
      expect(j.single['until'], until.millisecondsSinceEpoch);
      expect(j.single.containsKey('from'), isFalse);
      expect(j.single['action'], 'aan|2026-10-28|wasmachine');
    });

    test('a run marked done is in the plain list ShortcutSync reads',
        () async {
      await markWidgetRunDone(DateTime(2026, 10, 28), 'wasmachine');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('zn_done_flat'), '2026-10-28|wasmachine');
      await markWidgetRunDone(DateTime(2026, 10, 28), 'wasmachine',
          done: false);
      expect(prefs.getString('zn_done_flat'), '');
    });

    test('after the trial the list is empty', () async {
      await saveShortcuts([
        const AppShortcut(
            id: 'morgen', shortLabel: 'M', longLabel: 'M', action: 'morgen'),
      ]);
      await lockWidget();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(shortcutsKey), '[]');
    });
  });

  group('a tap on a shortcut', () {
    String? pending;
    String? copied;

    Future<void> open(WidgetTester t,
        {Map<String, Object>? prefs, List<double>? clouds}) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance = prefs == null
          ? InMemorySharedPreferencesAsync.empty()
          : InMemorySharedPreferencesAsync.withData(prefs);
      copied = null;
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_system, (call) async {
        if (call.method == 'takeLaunchAction') {
          final a = pending;
          pending = null;
          return a;
        }
        return null;
      });
      messenger.setMockMethodCallHandler(SystemChannels.platform,
          (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(_system, null);
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
      final today = roofToday();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: TodayScreen(
          settings: _utrecht(),
          weather: clouds == null
              ? FakeWeatherSource(
                  firstDayUtc:
                      DateTime.utc(today.year, today.month, today.day))
              : FakeWeatherSource(
                  firstDayUtc:
                      DateTime.utc(today.year, today.month, today.day),
                  cloudFactorPerDay: clouds),
        ),
      ));
      await _settle(t);
    }

    testWidgets('"Wasmachine aangezet": logged, with a way back',
        (t) async {
      await atRoofTime(9, 40, () async {
        pending = 'aan|${isoDay(roofToday())}|wasmachine';
        await open(t);
        final today = roofToday();
        expect((await t.runAsync(SunLog.load))!.isLogged(today, 'wasmachine'),
            isTrue);
        expect(find.byType(SnackBar), findsOneWidget);
        expect(
            find.descendant(
                of: find.byType(SnackBar),
                matching: find.textContaining(S.wasmachine)),
            findsOneWidget);
        await t.tap(find.descendant(
            of: find.byType(SnackBar), matching: find.text(S.ongedaanMaken)));
        await _settle(t);
        expect((await t.runAsync(SunLog.load))!.isLogged(today, 'wasmachine'),
            isFalse);
      });
    });

    testWidgets(
        'on a grey day it is logged but saves nothing (the honest rule, '
        'as the message and the widget)', (t) async {
      await atRoofTime(9, 40, () async {
        pending = 'aan|${isoDay(roofToday())}|wasmachine';
        await open(t, clouds: const [0.05, 0.05]);
        final log = (await t.runAsync(SunLog.load))!;
        expect(log.isLogged(roofToday(), 'wasmachine'), isTrue);
        expect(log.lifetimeSavedOr((_) => 0.65), 0.0);
        expect(log.savedOf('${isoDay(roofToday())}|wasmachine', (_) => 0.65),
            0.0);
      });
    });

    testWidgets("group AL: Android's link to the messages opens them in "
        'Settings', (t) async {
      await atRoofTime(9, 40, () async {
        pending = 'meldingen';
        await open(t);
        await t.pump(const Duration(seconds: 1));
        final screen =
            t.widget<SettingsScreen>(find.byType(SettingsScreen));
        expect(screen.openAt, SettingsSpot.messages);
        expect(find.byKey(const ValueKey('groep5')), findsOneWidget);
      });
    });

    testWidgets('a shortcut of yesterday logs nothing', (t) async {
      await atRoofTime(9, 40, () async {
        final today = roofToday();
        final yesterday = DateTime(today.year, today.month, today.day - 1);
        pending = 'aan|${isoDay(yesterday)}|wasmachine';
        await open(t);
        final log = (await t.runAsync(SunLog.load))!;
        expect(log.isLogged(today, 'wasmachine'), isFalse);
        expect(log.isLogged(yesterday, 'wasmachine'), isFalse);
        expect(find.byType(SnackBar), findsNothing);
      });
    });

    testWidgets('after the trial nothing is logged', (t) async {
      await atRoofTime(9, 40, () async {
        pending = 'aan|${isoDay(roofToday())}|wasmachine';
        await open(t, prefs: {
          'access_trial_start_utc': utcNow()
              .subtract(const Duration(days: 30))
              .toIso8601String(),
        });
        expect(
            (await t.runAsync(SunLog.load))!
                .isLogged(roofToday(), 'wasmachine'),
            isFalse);
      });
    });

    testWidgets('"Morgen" opens tomorrow', (t) async {
      await atRoofTime(9, 40, () async {
        pending = 'morgen';
        await open(t);
        final seg = t.widget<SegmentedButton<int>>(
            find.byType(SegmentedButton<int>));
        expect(seg.selected, {1});
      });
    });

    testWidgets('"Plan delen" hands over today\'s plan', (t) async {
      await atRoofTime(9, 40, () async {
        pending = 'delen';
        await open(t);
        expect(copied, isNotNull);
        expect(copied, contains(S.deelVoet));
      });
    });
  });
}
