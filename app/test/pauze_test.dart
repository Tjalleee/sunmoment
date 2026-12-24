// "Even geen meldingen" (research of 28 October 2026, §3.2): a few days
// without messages, then they come back by themselves. The roof's clock is
// set explicitly, so this runs the same in any time zone.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

import 'achtergrond_2710_test.dart'
    show
        setUpNotifications,
        scheduled,
        cancelled,
        scheduledAt,
        settings,
        plan,
        pendingIds;
import 'helpers_clock.dart';
import 'helpers_settings.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  group('the setting', () {
    test('quietOn: the day before, on and after the last quiet day', () {
      final s = settings()..quietUntil = '2027-06-20';
      expect(s.quietOn(DateTime(2027, 6, 19)), isTrue);
      expect(s.quietOn(DateTime(2027, 6, 20)), isTrue);
      expect(s.quietOn(DateTime(2027, 6, 21)), isFalse);
      expect(s.quietLastDay(DateTime(2027, 6, 18)), DateTime(2027, 6, 20));
      expect(s.quietLastDay(DateTime(2027, 6, 21)), isNull);
      expect((settings()).quietOn(DateTime(2027, 6, 19)), isFalse);
    });

    test('saved and read back; older settings have none', () {
      final s = settings()..quietUntil = '2027-06-20';
      expect(Settings.fromJson(s.toJson()).quietUntil, '2027-06-20');
      expect(settings().toJson().containsKey('quietUntil'), isFalse);
      expect(
          Settings.fromJson({'placeName': 'Utrecht', 'lat': 52.1, 'lon': 5.1})
              .quietUntil,
          isNull);
      // Something that is not a date counts as no pause.
      expect(
          Settings.fromJson({
            'placeName': 'Utrecht',
            'lat': 52.1,
            'lon': 5.1,
            'quietUntil': 'morgen',
          }).quietUntil,
          isNull);
    });
  });

  group('the messages', () {
    test('paused: no morning or evening message, and the days do not count',
        () async {
      await setUpNotifications();
      final s = settings()..quietUntil = '2027-06-20';
      // A morning message planned before the pause still waits. Update 1
      // (C3): only a waiting one is taken away; one already shown stays.
      pendingIds = [1];
      await plan(s, DateTime(2027, 6, 15, 5, 20));
      expect(scheduled(1), isEmpty);
      expect(scheduled(2), isEmpty);
      expect(cancelled(1), isNotEmpty);
      expect(await NudgeLog.has(DateTime(2027, 6, 15)), isFalse);
      expect(await NudgeLog.has(DateTime(2027, 6, 16)), isFalse);
    });

    // Update 3 (u3msg): the evening message is about tomorrow; on the last
    // quiet day it comes for the first day back (as before update 2).
    test('the last quiet day: the evening message about the day after comes',
        () async {
      await setUpNotifications();
      // Ronde 8 (AE9): with confirmed timers that cannot be set tonight,
      // "Beide" leaves the evening message to the morning one; with the
      // timer not known the evening message has its own act, so it is
      // the one that shows the pause ends.
      final s = settings()
        ..quietUntil = '2027-06-16'
        ..timersConfirmed = false;
      await plan(s, DateTime(2027, 6, 16, 17, 50));
      expect(scheduledAt(scheduled(2).single), '2027-06-16T21:00:00');
      expect(scheduledAt(scheduled(1).single), '2027-06-17T07:30:00');

      await setUpNotifications();
      final confirmed = settings()..quietUntil = '2027-06-16';
      await plan(confirmed, DateTime(2027, 6, 16, 17, 50));
      expect(scheduled(2), isEmpty);
      expect(scheduledAt(scheduled(1).single), '2027-06-17T07:30:00');
    });

    test('pausing cancels the morning message already planned', () async {
      await setUpNotifications();
      final s = settings(evening: false);
      await plan(s, DateTime(2027, 6, 15, 18));
      expect(scheduledAt(scheduled(1).single), '2027-06-16T07:30:00');
      expect(await NudgeLog.has(DateTime(2027, 6, 16)), isTrue);
      await setUpNotifications();
      // The 07:30 message planned at 18:00 still waits on the phone
      // (update 1, C3: only waiting messages are cancelled).
      pendingIds = [1];
      s.quietUntil = '2027-06-18';
      await plan(s, DateTime(2027, 6, 15, 18, 5));
      expect(scheduled(1), isEmpty);
      expect(cancelled(1), isNotEmpty);
      // The budget gets the day back: after the pause it is full.
      expect(await NudgeLog.has(DateTime(2027, 6, 16)), isFalse);
    });

    test('no weekly message on a quiet Sunday', () async {
      // Sunday 3 October 2027; Thursday stands out (as in
      // achtergrond_2710_test, where the weekly message does come).
      final clouds = [0.5, 0.5, 0.5, 0.5, 0.5, 1.0, 0.5, 0.5, 0.5, 0.5];
      await setUpNotifications();
      final s = settings()
        ..eveningHour = 17
        ..eveningMinute = 0
        ..quietUntil = '2027-10-03';
      await plan(s, DateTime(2027, 10, 3, 17, 50), clouds: clouds);
      expect(scheduled(3), isEmpty);
    });
  });

  test('"Melding komt niet?" names the pause first', () {
    final today = roofToday();
    final last = DateTime(today.year, today.month, today.day + 5);
    final s = settings()..quietUntil = isoDay(last);
    final d = Diagnostics(
      app: SystemInfo.unknown,
      settings: s,
      notificationsAllowed: true,
      batteryUnrestricted: true,
      morningScheduled: false,
      lastForecastUtc: null,
      lastBackgroundRunUtc: null,
    );
    final items = notificationCheck(d, nowUtc: utcNow());
    expect(items.first.ok, isFalse);
    expect(items.first.text, S.pauzeCheck(S.datumMetDag(last)));
    // Batch UI (P073-0): whether a pause is set, never its dates.
    expect(diagnosticsText(d), contains('paused yes'));
    expect(diagnosticsText(d), isNot(contains(isoDay(last))));
    // Over: not named.
    s.quietUntil = isoDay(DateTime(today.year, today.month, today.day - 1));
    expect(notificationCheck(d, nowUtc: utcNow()).first.text,
        isNot(contains(S.datumMetDag(last))));
  });

  test('the dates read well in every language', () {
    final d = DateTime(2026, 11, 8); // a Sunday
    final expected = {
      AppLanguage.nl: 'zo 8 nov.',
      AppLanguage.en: 'Sun 8 Nov',
      AppLanguage.de: 'So., 8. Nov.',
      AppLanguage.fr: 'dim. 8 nov.',
      AppLanguage.da: 'søn 8. nov.',
    };
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      if (expected.containsKey(l)) {
        expect(s.datumMetDag(d), expected[l], reason: l.name);
      } else {
        // Newer languages: the day number and the short weekday, and a
        // different text for another day.
        expect(s.datumMetDag(d), contains('8'), reason: l.name);
        // The weekday is in it: the same date a year on (a Monday) reads
        // differently.
        final nextYear = DateTime(2027, 11, 8);
        expect(s.datumKort(nextYear), s.datumKort(d), reason: l.name);
        expect(s.datumMetDag(nextYear), isNot(s.datumMetDag(d)),
            reason: l.name);
        expect(s.datumKort(d), contains('8'), reason: l.name);
        expect(s.datumMetDag(DateTime(2026, 12, 9)), isNot(s.datumMetDag(d)),
            reason: l.name);
      }
      expect(s.pauzeTot('x'), contains('x'), reason: l.name);
      expect(s.pauzeKort('x'), contains('x'), reason: l.name);
    }
    expect(Strings.of(AppLanguage.fr).datumKort(DateTime(2026, 11, 1)),
        '1er nov.');
  });

  testWidgets('Settings: pick a week, then "Weer aan"', (t) async {
    t.view.physicalSize = const Size(1080, 14000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: SettingsScreen(settings: s),
    ));
    await _settle(t);
    await openSettingsGroups(t);
    // Review 5, §3.5: one tile "Pauze" for the pause and the away period.
    await t.scrollUntilVisible(find.text(S.pauzeSamenTitel), 300,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text(S.pauzeSamenTitel));
    await t.pumpAndSettle();
    expect(find.text(S.pauze3Dagen), findsOneWidget);
    expect(find.text(S.pauze2Weken), findsOneWidget);
    expect(find.text(S.pauzeDatum), findsOneWidget);
    await t.tap(find.text(S.pauzeWeek));
    await t.pumpAndSettle();
    final today = roofToday();
    // u1plan: a week is 7 days with today, the last one included.
    final last = DateTime(today.year, today.month, today.day + 6);
    expect(s.quietUntil, isoDay(last));
    expect(find.text(S.pauzeTot(S.datumMetDag(last))), findsOneWidget);
    // The group's summary says it too.
    // Kernflow A5: under the heading of the part "Meldingen", and once in
    // the summary of the group "Meldingen en thuis".
    expect(find.text(S.pauzeKort(S.datumKort(last))), findsOneWidget);
    expect(find.textContaining(S.pauzeKort(S.datumKort(last))), findsNWidgets(3));
    final group = t.widgetList<Text>(find.descendant(
        of: find.byKey(const ValueKey('hoofd4')),
        matching: find.textContaining(S.pauzeKort(S.datumKort(last))))).first;
    expect(S.pauzeKort(S.datumKort(last)).allMatches(group.data!), hasLength(1));
    await t.ensureVisible(find.text(S.pauzeWeerAan));
    await t.pump();
    await t.tap(find.text(S.pauzeWeerAan));
    await t.pump();
    expect(s.quietUntil, isNull);
    expect(find.text(S.pauzeTot(S.datumMetDag(last))), findsNothing);
  });

  // Review 5, §3.5: no longer greyed out (the pause can also stop the
  // plan and the widget); with every message off the box "Ook geen plan
  // en widget" starts ticked.
  testWidgets('Settings: every message off, the box starts ticked', (t) async {
    t.view.physicalSize = const Size(1080, 14000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final s = Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        morningNotification: false);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: SettingsScreen(settings: s),
    ));
    await _settle(t);
    await openSettingsGroups(t);
    final tile = t.widget<ListTile>(find.byKey(const ValueKey('pauze')));
    expect(tile.enabled, isNot(isFalse));
    await t.ensureVisible(find.byKey(const ValueKey('pauze')));
    await t.tap(find.byKey(const ValueKey('pauze')));
    await t.pumpAndSettle();
    final box =
        t.widget<CheckboxListTile>(find.byKey(const ValueKey('pauze_ook_plan')));
    expect(box.value, isTrue);
  });

  testWidgets('Today: a quiet line at the foot, with "Weer aan"', (t) async {
    await atRoofTime(9, 40, () async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final today = roofToday();
      final last = DateTime(today.year, today.month, today.day + 3);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..quietUntil = isoDay(last);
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
      expect(find.text(S.pauzeVandaag(S.datumMetDag(last))), findsOneWidget);
      await t.tap(find.text(S.pauzeWeerAan));
      await _settle(t);
      expect(s.quietUntil, isNull);
      expect(find.text(S.pauzeVandaag(S.datumMetDag(last))), findsNothing);
    });
  });
}
