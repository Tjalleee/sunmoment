// "Melding komt niet?" with the exact reason per day (werklijst B1,
// 2 November 2026): what the scheduler records, how a day reads, the one
// main problem with its fix, and the card.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show forceStopHintEnabled, kForceStopHint;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/theme.dart';

import 'kern_2610_test.dart' as k;

DateTime d(int day, [int h = 0, int m = 0]) => DateTime(2027, 6, day, h, m);

Settings utrecht() => Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      language: AppLanguage.nl,
      country: Country.nl,
    );

Diagnostics diag({
  Settings? settings,
  bool? allowed = true,
  bool? channel = true,
  bool? battery = false,
  DateTime? lastRun,
  bool? unlocked = true,
  Map<String, MorningRecord> days = const {},
  String? pending,
  String device = 'samsung SM-S911B',
}) =>
    Diagnostics(
      app: SystemInfo(
          versionName: '1',
          versionCode: 1,
          android: '15',
          sdk: 35,
          device: device),
      settings: settings ?? utrecht(),
      notificationsAllowed: allowed,
      morningChannelOn: channel,
      batteryUnrestricted: battery,
      morningScheduled: true,
      lastForecastUtc: null,
      lastBackgroundRunUtc: lastRun ?? clock.now().toUtc(),
      unlocked: unlocked,
      morningDays: days,
      morningPendingDay: pending,
    );

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('a day reads as one reason', () {
    final now = d(15, 12);
    test('planned ahead, sent, held back', () {
      final lines = dayLines({
        '2027-06-14': (why: MorningWhy.planned, at: d(14, 7, 30)),
        '2027-06-15': (why: MorningWhy.planned, at: d(15, 7, 30)),
        '2027-06-16': (why: MorningWhy.planned, at: d(16, 7, 30)),
      }, now, pendingDay: '2027-06-15');
      expect([for (final l in lines) l.note],
          [DayNote.sent, DayNote.heldBack, DayNote.planned]);
      // Just after its time Android may still be on its way: planned.
      expect(
          dayLines({'2027-06-15': (why: MorningWhy.planned, at: d(15, 7, 30))},
                  d(15, 7, 50), pendingDay: '2027-06-15')
              .single
              .note,
          DayNote.planned);
    });

    test('the reasons pass through; a gap means the app did not run', () {
      final lines = dayLines({
        '2027-06-10': (why: MorningWhy.rhythm, at: null),
        '2027-06-12': (why: MorningWhy.quiet, at: null),
        '2027-06-14': (why: MorningWhy.otherZone, at: null),
        '2027-06-15': (why: MorningWhy.noGoodMoment, at: null),
      }, now);
      // Three days back up to tomorrow; tomorrow has no record yet.
      expect([for (final l in lines) (l.day.day, l.note)], [
        (12, DayNote.quiet),
        (13, DayNote.notRun),
        (14, DayNote.otherZone),
        (15, DayNote.noGoodMoment),
      ]);
    });

    test('days before the first record are left out', () {
      final lines = dayLines(
          {'2027-06-15': (why: MorningWhy.off, at: null)}, now);
      expect([for (final l in lines) l.note], [DayNote.off]);
      expect(dayLines(const {}, now), isEmpty);
    });

    test('the record survives a round trip and keeps a week', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await MorningWhyLog.record(d(1), MorningWhy.rhythm);
      await MorningWhyLog.record(d(15), MorningWhy.planned, at: d(15, 7, 30));
      await MorningWhyLog.record(d(16), MorningWhy.noForecast);
      // The last decision for a day counts.
      await MorningWhyLog.record(d(16), MorningWhy.trialOver);
      final map = await MorningWhyLog.load();
      expect(map.keys.toList()..sort(), ['2027-06-15', '2027-06-16']);
      expect(map['2027-06-15']!.at, d(15, 7, 30));
      expect(map['2027-06-16']!.why, MorningWhy.trialOver);
      expect(MorningWhyLog.decode(['x', '2027-06-01|nope|']), isEmpty);
    });
  });

  group('the scheduler records why', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    Future<MorningRecord?> tomorrow() async =>
        (await MorningWhyLog.load())['2027-06-16'];

    test('a planned message, with its time', () async {
      await k.setUpNotifications();
      await k.plan(k.settings(), d(15, 17, 50));
      expect(k.scheduled(1), hasLength(1));
      expect(await tomorrow(), (why: MorningWhy.planned, at: d(16, 7, 30)));
    });

    test('switched off', () async {
      await k.setUpNotifications();
      // Kernflow B4: with the usual 12-hour timer an evening-only
      // setting falls back on the morning; a timer that reaches does not.
      // P046-2 (honderd perspectieven): then the evening message about
      // tomorrow is the day's message, and the record says so.
      await k.plan(k.settings(morning: false)..timerMaxAheadHours = 24,
          d(15, 17, 50));
      expect(await tomorrow(), (why: MorningWhy.planned, at: d(15, 21, 0)));
      // Both off: the morning message is off.
      await k.setUpNotifications();
      await k.plan(k.settings(morning: false, evening: false), d(15, 17, 55));
      expect((await tomorrow())!.why, MorningWhy.off);
    });

    test('paused', () async {
      await k.setUpNotifications();
      await k.plan(k.settings()..quietUntil = '2027-06-20', d(15, 17, 50));
      expect((await tomorrow())!.why, MorningWhy.quiet);
    });

    test('after the trial', () async {
      await k.setUpNotifications();
      await k.plan(k.settings(), d(15, 17, 50),
          lockAtUtc: placeToUtc(d(16, 7)));
      expect((await tomorrow())!.why, MorningWhy.trialOver);
    });

    test('another time zone', () async {
      await k.setUpNotifications();
      await k.plan(k.settings(), d(15, 17, 50), inRoofZone: false);
      expect((await tomorrow())!.why, MorningWhy.otherZone);
    });

    test('a grey day', () async {
      await k.setUpNotifications();
      await k.plan(k.settings(), d(15, 17, 50),
          clouds: List.filled(10, 0.0));
      expect((await tomorrow())!.why, MorningWhy.noGoodMoment);
    });
  });

  group('one main problem, with one fix', () {
    final now = clock.now().toUtc();
    test('the pause first, with "Weer aan"', () {
      final today = placeNow();
      final s = utrecht()
        ..quietUntil = isoDay(DateTime(today.year, today.month, today.day + 2));
      final p = notificationProblem(diag(settings: s, allowed: false),
          nowUtc: now)!;
      expect(p.fix, NotificationFix.resume);
      expect(p.text, startsWith('Je meldingen staan stil'));
    });

    test('trial over, switched off: the way to each', () {
      expect(notificationProblem(diag(unlocked: false), nowUtc: now)!.fix,
          NotificationFix.full);
      final off = notificationProblem(
          diag(settings: utrecht()..morningNotification = false),
          nowUtc: now)!;
      expect(off.text, S.checkGeplandUit);
      expect(off.fix, NotificationFix.messages);
    });

    test('Android: notifications, then the morning category', () {
      expect(notificationProblem(diag(allowed: false), nowUtc: now)!.fix,
          NotificationFix.notifications);
      expect(notificationProblem(diag(channel: false), nowUtc: now)!.fix,
          NotificationFix.morningChannel);
    });

    test('battery saving only with a sign that it held the app', () {
    // The battery text alone (kForceStopHint, on since 5 December 2026,
    // adds the forced stop; its own test covers that).
    forceStopHintEnabled = false;
    addTearDown(() => forceStopHintEnabled = kForceStopHint);
      // Restricted, but the app runs and messages come: nothing to fix.
      expect(notificationProblem(diag(), nowUtc: now), isNull);
      final old = notificationProblem(
          diag(lastRun: now.subtract(const Duration(days: 2))),
          nowUtc: now)!;
      expect(old.fix, NotificationFix.battery);
      expect(old.battery, isTrue);
      final today = placeNow();
      final held = notificationProblem(
          diag(days: {
            isoDay(today): (
              why: MorningWhy.planned,
              at: today.subtract(const Duration(hours: 1))
            ),
          }, pending: isoDay(today)),
          nowUtc: now)!;
      expect(held.text, S.checkBatterij(false));
      // Already unrestricted: only the maker's own settings are left.
      expect(
          notificationProblem(
                  diag(
                      battery: true,
                      lastRun: now.subtract(const Duration(days: 2))),
                  nowUtc: now)!
              .fix,
          isNull);
    });

    test('the maker pages that were checked', () {
      expect(dontKillMyAppUrl('samsung SM-S911B'),
          'https://dontkillmyapp.com/samsung');
      expect(dontKillMyAppUrl('Xiaomi 2201117TG'),
          'https://dontkillmyapp.com/xiaomi');
      expect(dontKillMyAppUrl('HUAWEI P30'), 'https://dontkillmyapp.com/huawei');
      expect(dontKillMyAppUrl('OnePlus 12'), 'https://dontkillmyapp.com/oneplus');
      expect(dontKillMyAppUrl('OPPO CPH2581'), 'https://dontkillmyapp.com/oppo');
      expect(dontKillMyAppUrl('Google Pixel 8'), isNull);
      expect(makerName('OPPO CPH2581'), 'OPPO');
    });
  });

  group('the card', () {
    Future<void> pump(WidgetTester tester, Diagnostics d,
        {VoidCallback? onResume}) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildTheme(Brightness.light),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: Scaffold(
          body: SingleChildScrollView(
              child: NotificationCheckCard(diagnostics: d, onResume: onResume)),
        ),
      ));
    }

    testWidgets('all well: one line, no button, the days', (tester) async {
      final today = placeNow();
      final day = DateTime(today.year, today.month, today.day);
      await pump(
          tester,
          diag(days: {
            isoDay(day): (why: MorningWhy.rhythm, at: null),
          }));
      expect(find.text(S.checkAllesGoed), findsOneWidget);
      expect(find.byKey(const ValueKey('check_fix')), findsNothing);
      expect(find.text(S.meldingPerDag), findsOneWidget);
      expect(
          find.textContaining(S.meldingDag(DayNote.rhythm, ''),
              findRichText: true),
          findsOneWidget);
    });

    testWidgets('held back: battery button and the maker\'s page',
        (tester) async {
      await pump(
          tester, diag(lastRun: clock.now().toUtc().subtract(
              const Duration(days: 3))));
      expect(find.text(S.fixBatterij), findsOneWidget);
      expect(find.text(S.fixUitleg('Samsung')), findsOneWidget);
    });

    testWidgets('paused: "Weer aan" only where it can be done',
        (tester) async {
      final today = placeNow();
      final s = utrecht()
        ..quietUntil = isoDay(DateTime(today.year, today.month, today.day + 2));
      var resumed = false;
      await pump(tester, diag(settings: s), onResume: () => resumed = true);
      await tester.tap(find.text(S.pauzeWeerAan));
      expect(resumed, isTrue);
      await pump(tester, diag(settings: s));
      expect(find.text(S.pauzeWeerAan), findsNothing);
    });
  });

  test('every language fills in the new lines', () {
    for (final lang in AppLanguage.values) {
      final s = Strings.of(lang);
      for (final n in DayNote.values) {
        final t = s.meldingDag(n, 'QQt');
        expect(t, isNotEmpty);
        final timed = n == DayNote.planned ||
            n == DayNote.sent ||
            n == DayNote.heldBack;
        expect(t.contains('QQt'), timed, reason: '${lang.name} $n');
      }
      expect(s.fixUitleg('QQm'), contains('QQm'));
      for (final t in [
        s.meldingPerDag,
        s.checkAllesGoed,
        s.fixMeldingen,
        s.fixBatterij,
      ]) {
        expect(t, isNotEmpty);
      }
      if (lang != AppLanguage.en) {
        expect(s.checkAllesGoed, isNot(Strings.of(AppLanguage.en).checkAllesGoed),
            reason: lang.name);
      }
    }
  });
}
