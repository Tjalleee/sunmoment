// r4-m1 (review 4, #34 and #42): the week schedule (home or away per
// weekday, only in Settings) and "Ik ben weg van … tot …". The roof's
// clock is set explicitly, so this runs the same in any time zone.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

import 'achtergrond_2710_test.dart'
    show setUpNotifications, scheduled, scheduledAt, settings, plan;
import 'helpers_clock.dart';
import 'helpers_settings.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _pumpSettings(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 16000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    home: SettingsScreen(settings: s),
  ));
  await _settle(t);
  await openSettingsGroups(t);
}

Future<Map<DateTime, List<WeatherStep>>> _sunny(DateTime first) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(first.year, first.month, first.day - 1),
          cloudFactorPerDay: List.filled(10, 1.0))
      .forecast(latitude: 52.1, longitude: 5.1, days: 10);
  return groupByLocalDay(steps);
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  // Monday 14 June 2027 .. Sunday 20 June 2027.
  final monday = DateTime(2027, 6, 14);
  DateTime wd(int weekday) =>
      DateTime(monday.year, monday.month, monday.day + weekday - 1);

  group('#34 the week schedule', () {
    test('without one every day follows the old answer: nothing changes', () {
      final home = settings();
      final away = settings()
        ..someoneHome = false
        ..homecomingHour = 17;
      for (var d = 1; d <= 7; d++) {
        expect(home.homeOn(wd(d)), isTrue);
        expect(home.homecomingOn(wd(d)), isNull);
        expect(home.anchorEndUtcFor(wd(d)), isNull);
        expect(away.homeOn(wd(d)), isFalse);
        expect(away.homecomingOn(wd(d)), 17);
        expect(away.anchorEndUtcFor(wd(d)),
            placeToUtc(DateTime(2027, 6, 13 + d, 17)));
      }
      expect(settings().toJson().containsKey('weekHome'), isFalse);
    });

    test('per day: home, away until a time, away with no fixed time', () {
      final s = settings()
        ..weekHome = [
          Settings.homeAllDay,
          Settings.homeAllDay,
          18,
          Settings.awayNoHour,
          Settings.homeAllDay,
          Settings.homeAllDay,
          Settings.homeAllDay,
        ];
      expect(s.homeOn(wd(1)), isTrue);
      expect(s.homeOn(wd(3)), isFalse);
      expect(s.homecomingOn(wd(3)), 18);
      expect(s.anchorEndUtcFor(wd(3)), placeToUtc(DateTime(2027, 6, 16, 18)));
      expect(s.homeOn(wd(4)), isFalse);
      expect(s.homecomingOn(wd(4)), isNull);
      expect(s.anchorEndUtcFor(wd(4)), isNull);
      expect(s.awaySomeDay, isTrue);
      final back = Settings.fromJson(s.toJson());
      expect(back.weekHome, s.weekHome);
    });

    test('a broken stored schedule is not guessed at', () {
      Settings read(Object? w) => Settings.fromJson(
          {...settings().toJson(), 'weekHome': w});
      expect(read([1, 2, 3]).weekHome, isNull);
      expect(read(List.filled(7, 30)).weekHome, isNull);
      expect(read(List.filled(7, 'thuis')).weekHome, isNull);
      expect(read('ma').weekHome, isNull);
      expect(read(List.filled(7, -1)).weekHome, List.filled(7, -1));
    });

    test('the dryer follows the day: planned at home, left out away',
        () async {
      final byDay = await _sunny(monday);
      final s = settings()
        ..applianceIds = {'wasmachine', 'wasdroger'}
        ..weekHome = [
          Settings.homeAllDay,
          Settings.awayNoHour,
          ...List.filled(5, Settings.homeAllDay),
        ];
      final home = planDay(s, byDay, wd(1)).plan;
      final away = planDay(s, byDay, wd(2)).plan;
      expect(home.skipped['wasdroger'], isNot(SkipReason.notHome));
      expect(away.skipped['wasdroger'], SkipReason.notHome);
    });

    test('the evening message is for the days away (morning on)', () async {
      // Wednesday 16 June 17:50: tonight's message is about Thursday.
      await setUpNotifications();
      final thursdayHome = settings()
        ..weekHome = List.filled(7, Settings.homeAllDay);
      expect(eveningSkipsHomeDay(thursdayHome, wd(4)), isTrue);
      await plan(thursdayHome, DateTime(2027, 6, 16, 17, 50));
      expect(scheduled(2), isEmpty);

      await setUpNotifications();
      // Ronde 8 (AE9): timer not known, so the evening message has its own
      // act and is not left to the morning one.
      final thursdayAway = settings()
        ..timersConfirmed = false
        ..weekHome = [
          ...List.filled(3, Settings.homeAllDay),
          17,
          ...List.filled(3, Settings.homeAllDay),
        ];
      expect(eveningSkipsHomeDay(thursdayAway, wd(4)), isFalse);
      await plan(thursdayAway, DateTime(2027, 6, 16, 17, 50));
      expect(scheduledAt(scheduled(2).single), '2027-06-16T21:00:00');

      // Without a schedule: as before, the evening message comes.
      expect(eveningSkipsHomeDay(settings(), wd(4)), isFalse);
      // Morning off: the evening message is the only one, so it stays.
      expect(
          eveningSkipsHomeDay(
              thursdayHome..morningNotification = false, wd(4)),
          isFalse);
    });
  });

  group('#42 away from … until …', () {
    test('the days, JSON, and the end by itself', () {
      final s = settings()
        ..awayFrom = '2027-06-15'
        ..awayUntil = '2027-06-18';
      expect(s.awayOn(DateTime(2027, 6, 14)), isFalse);
      expect(s.awayOn(DateTime(2027, 6, 15)), isTrue);
      expect(s.awayOn(DateTime(2027, 6, 18)), isTrue);
      expect(s.awayOn(DateTime(2027, 6, 19)), isFalse);
      expect(s.quietOn(DateTime(2027, 6, 16)), isTrue);
      expect(s.quietOn(DateTime(2027, 6, 19)), isFalse);
      // A pause that ended before is not "quiet until" while away.
      s.quietUntil = '2027-06-01';
      expect(s.quietLastDay(DateTime(2027, 6, 16)), isNull);
      s.quietUntil = null;
      expect(s.awayPeriod(DateTime(2027, 6, 10))!.from, DateTime(2027, 6, 15));
      expect(s.awayPeriod(DateTime(2027, 6, 18))!.until, DateTime(2027, 6, 18));
      expect(s.awayPeriod(DateTime(2027, 6, 19)), isNull);
      final back = Settings.fromJson(s.toJson());
      expect((back.awayFrom, back.awayUntil), ('2027-06-15', '2027-06-18'));
      expect(settings().toJson().containsKey('away'), isFalse);
      // The wrong way round, or not a date: none.
      for (final bad in [
        {'from': '2027-06-18', 'until': '2027-06-15'},
        {'from': 'morgen', 'until': '2027-06-15'},
        'weg',
      ]) {
        final r = Settings.fromJson({...settings().toJson(), 'away': bad});
        expect(r.awayFrom, isNull);
        expect(r.awayOn(DateTime(2027, 6, 16)), isFalse);
      }
    });

    test('no morning or evening message while away, and the days are free',
        () async {
      await setUpNotifications();
      final s = settings()
        ..awayFrom = '2027-06-15'
        ..awayUntil = '2027-06-20';
      await plan(s, DateTime(2027, 6, 15, 5, 20));
      expect(scheduled(1), isEmpty);
      expect(scheduled(2), isEmpty);
      expect(await NudgeLog.has(DateTime(2027, 6, 15)), isFalse);
    });

    test('the last day away: the evening message about the day after comes',
        () async {
      await setUpNotifications();
      // Ronde 8 (AE9): timer not known, so the evening message has its own
      // act and is not left to the morning one.
      final s = settings()
        ..timersConfirmed = false
        ..awayFrom = '2027-06-12'
        ..awayUntil = '2027-06-16';
      await plan(s, DateTime(2027, 6, 16, 17, 50));
      expect(scheduledAt(scheduled(2).single), '2027-06-16T21:00:00');
    });

    test('no "Nu goedkoop" while away', () {
      final s = settings()
        ..cheapNowNotification = true
        ..awayFrom = '2027-06-15'
        ..awayUntil = '2027-06-16';
      expect(
          cheapNowFor(s, DateTime(2027, 6, 15),
              nowUtc: placeToUtc(DateTime(2027, 6, 15, 8)), lockAtUtc: null),
          isNull);
    });

    test('the widget: "Je bent weg", no runs; off-grid only the battery',
        () async {
      useLanguage(AppLanguage.nl);
      final byDay = await _sunny(monday);
      final s = settings()
        ..awayFrom = '2027-06-14'
        ..awayUntil = '2027-06-20';
      final w = awayWidgetDay(wd(2), planDay(s, byDay, wd(2)));
      expect(w.titleOnDay, S.wegWidget);
      expect(w.runs, isEmpty);
      expect(w.line, isEmpty);
      expect(w.extraOnDay, isEmpty);
    });

    test('every language has the away texts', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.wegWidget, isNotEmpty);
        expect(S.wegVandaag('x', offGrid: true),
            isNot(S.wegVandaag('x', offGrid: false)));
        expect(S.wegVanTot('a', 'b'), allOf(contains('a'), contains('b')));
        expect(S.weekroosterWegTot('17:00'), contains('17:00'));
        expect(S.huisInstellingenOvernemen, isNotEmpty);
      }
      useLanguage(AppLanguage.nl);
    });
  });

  group('the screens', () {
    tearDown(() => useLanguage(AppLanguage.nl));

    testWidgets('Settings: Wednesday away until 18:00, then the same again',
        (t) async {
      useLanguage(AppLanguage.nl);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..morningNotification = false;
      await _pumpSettings(t, s);
      final tile = find.byKey(const ValueKey('weekrooster'));
      await t.scrollUntilVisible(tile, 300,
          scrollable: find.byType(Scrollable).first);
      await t.tap(find.text(S.weekroosterTitel));
      await t.pumpAndSettle();
      // Every day shows the answer above until a day is changed.
      expect(find.text(S.weekroosterThuis), findsNWidgets(7));
      await t.ensureVisible(find.byKey(const ValueKey('weekrooster_3')));
      await t.tap(find.byKey(const ValueKey('weekrooster_3')));
      await t.pumpAndSettle();
      await t.tap(find.text(S.weekroosterWegTot(clockHour(18))).last);
      await t.pumpAndSettle();
      expect(s.weekHome, [-1, -1, 18, -1, -1, -1, -1]);
      expect(find.text(S.weekroosterWegTot(clockHour(18))), findsOneWidget);
      await t.ensureVisible(find.byKey(const ValueKey('weekrooster_gelijk')));
      await t.tap(find.byKey(const ValueKey('weekrooster_gelijk')));
      await t.pumpAndSettle();
      expect(s.weekHome, isNull);
    });

    testWidgets('20.4.1: "Ander uur…" gives a homecoming hour of 14:00',
        (t) async {
      useLanguage(AppLanguage.nl);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..morningNotification = false
        ..someoneHome = false
        ..homecomingHour = 17;
      await _pumpSettings(t, s);
      final other = find.byKey(const ValueKey('thuiskom_ander'));
      await t.scrollUntilVisible(other, 300,
          scrollable: find.byType(Scrollable).first);
      await t.tap(other);
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('ander_uur_14')));
      await t.tap(find.byKey(const ValueKey('ander_uur_14')));
      await t.pumpAndSettle();
      expect(s.homecomingHour, 14);
      expect(
          find.widgetWithText(ChoiceChip, clockHour(14)), findsOneWidget);
    });

    testWidgets('20.4.1: one weekday home at 22:00 via "Ander uur…"',
        (t) async {
      useLanguage(AppLanguage.nl);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..morningNotification = false;
      await _pumpSettings(t, s);
      final tile = find.byKey(const ValueKey('weekrooster'));
      await t.scrollUntilVisible(tile, 300,
          scrollable: find.byType(Scrollable).first);
      await t.tap(find.text(S.weekroosterTitel));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('weekrooster_3')));
      await t.tap(find.byKey(const ValueKey('weekrooster_3')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('dag_ander_uur')));
      await t.tap(find.byKey(const ValueKey('dag_ander_uur')));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('ander_uur_22')));
      await t.tap(find.byKey(const ValueKey('ander_uur_22')));
      await t.pumpAndSettle();
      expect(s.weekHome, [-1, -1, 22, -1, -1, -1, -1]);
    });

    testWidgets('Settings: the away period with "Ik ben terug"', (t) async {
      useLanguage(AppLanguage.nl);
      final today = roofToday();
      final until = DateTime(today.year, today.month, today.day + 4);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..awayFrom = isoDay(today)
        ..awayUntil = isoDay(until);
      await _pumpSettings(t, s);
      final tile = find.byKey(const ValueKey('weg'));
      await t.scrollUntilVisible(tile, 300,
          scrollable: find.byType(Scrollable).first);
      expect(
          find.text(S.wegVanTot(S.datumMetDag(today), S.datumMetDag(until))),
          findsOneWidget);
      await t.tap(find.byKey(const ValueKey('weg_terug')));
      await t.pump();
      expect((s.awayFrom, s.awayUntil), (null, null));
      // Review 5, §3.5: back to the one pause tile.
      expect(find.text(S.pauzeSamenUitleg), findsOneWidget);
    });

    testWidgets('Today: one calm line instead of the plan, "Ik ben terug"',
        (t) async {
      await atRoofTime(9, 40, () async {
        useLanguage(AppLanguage.nl);
        t.view.physicalSize = const Size(1080, 9000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        final today = roofToday();
        final until = DateTime(today.year, today.month, today.day + 2);
        final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
          ..awayFrom = isoDay(today)
          ..awayUntil = isoDay(until);
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: TodayScreen(
            settings: s,
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(today.year, today.month, today.day)),
          ),
        ));
        await _settle(t);
        // SLOT-LOGICA: as the card writes it (one full stop after a date
        // such as "20 nov.", not two).
        final line = awayText(until, offGrid: false);
        expect(find.text(line), findsOneWidget);
        await t.tap(find.text(S.wegTerug));
        await _settle(t);
        expect(s.awayFrom, isNull);
        expect(find.text(line), findsNothing);
      });
    });
  });
}
