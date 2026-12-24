// The "… aangezet" button in the morning message (27 October 2026): it
// logs the run as "Aangezet" on Today does (same start), once, only for
// the message's own day and only while unlocked; a tap on the text opens
// the right day. Runs the same in any time zone of the test machine (the
// roof's clock is set explicitly).
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:timezone/timezone.dart' as tz;

final calls = <MethodCall>[];

List<Map> callsOf(String method, int id) => [
      for (final c in calls)
        if (c.method == method && (c.arguments as Map)['id'] == id)
          c.arguments as Map
    ];

List<String> actionIds(Map args) => [
      for (final a in ((args['platformSpecifics'] as Map)['actions'] as List?) ??
          const [])
        (a as Map)['id'] as String
    ];

Settings settings() => Settings.fromJson({
      'placeName': 'Utrecht',
      'lat': 52.1,
      'lon': 5.1,
      'morningNotification': true,
      'eveningNotification': true,
      'nudgeRhythm': 'every',
    })
      ..notifyHour = 7
      ..notifyMinute = 30
      ..eveningHour = 21
      ..eveningMinute = 0;

/// A clean phone: storage, the notification plugin, the roof's clock.
Future<void> setUpPhone() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  SharedPreferences.setMockInitialValues({});
  TestWidgetsFlutterBinding.ensureInitialized();
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  calls.clear();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async {
    calls.add(call);
    if (call.method == 'pendingNotificationRequests') return [];
    return call.method == 'initialize' ? true : null;
  });
  await Notifications.useTimeZone('Europe/Amsterdam');
  useLanguage(AppLanguage.nl);
}

/// Sunny days from yesterday on, stored as the last forecast.
Future<Map<DateTime, List<WeatherStep>>> storeForecast(
    Settings s, DateTime today) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(today.year, today.month, today.day - 1),
          cloudFactorPerDay: List.filled(5, 1.0))
      .forecast(latitude: s.lat, longitude: s.lon, days: 5);
  await ForecastCache(
          fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
      .save();
  return groupByLocalDay(steps);
}

/// Today 27 October 2027 on the roof's clock, at [h]:[m].
/// Amsterdam's clock even before the test chose the zone, whatever the
/// phone's own zone.
DateTime at(int h, int m, {int day = 27}) {
  ensureTzLoaded();
  final t =
      placeMoment(tz.getLocation('Europe/Amsterdam'), 2027, 10, day, h, m);
  // A plain DateTime, as placeToUtc gives (not a TZDateTime).
  return DateTime.fromMicrosecondsSinceEpoch(t.microsecondsSinceEpoch,
      isUtc: true);
}

final today = DateTime(2027, 10, 27);

MessagePayload morningPayload(List<String> runs, {DateTime? day}) =>
    MessagePayload(
      kind: MessagePayload.morning,
      day: isoDay(day ?? today),
      runs: runs,
      title: 'Zonnig: 10:00–15:00',
      body: 'Zet de wasmachine op klaar over 6 uur.',
    );

/// What "Aangezet" on Today would save now for [id].
DateTime? cardStart(Settings s, Map<DateTime, List<WeatherStep>> byDay,
    String id,
    {Map<String, DateTime?> started = const {}}) {
  final plan = planDay(s, byDay, today).plan;
  for (final v in runViews(plan, utcNow(), started: started)) {
    if (v.applianceId == id) return v.shownStartUtc;
  }
  return null;
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('the button logs the run as Today does', () {
    test('right run, the start of the card, a button less', () async {
      await withClock(Clock.fixed(at(8, 0)), () async {
        await setUpPhone();
        final s = settings();
        await s.save();
        await Access.startTrialIfNeeded();
        final byDay = await storeForecast(s, today);
        final expected = cardStart(s, byDay, 'wasmachine');
        expect(expected, isNotNull);

        final out = await handleRunAction(
            morningPayload(['wasmachine', 'vaatwasser']), 'wasmachine');
        expect(out, ActionOutcome.logged);
        final log = await SunLog.load();
        expect(log.isLogged(today, 'wasmachine'), isTrue);
        expect(log.isLogged(today, 'vaatwasser'), isFalse);
        expect(log.shownStart(today, 'wasmachine'), expected);
        expect(log.lifetimeRuns, 1);

        // Shown again, quietly, with only the dishwasher's button, and
        // "Ongedaan maken" for the run just noted (review 6, §5.3; a
        // message of before round 3 has no "Vandaag niet").
        final shown = callsOf('show', 1);
        expect(shown, hasLength(1));
        expect(actionIds(shown.single),
            ['aangezet:vaatwasser', 'ongedaan:wasmachine']);
        // "Genoteerd" is the title now, the plan's title opens the text
        // (review 11.12.1). The button said "Timer gezet" (review 6, §1.19).
        expect(shown.single['title'] as String,
            S.meldingGenoteerd(S.applianceName('wasmachine'), timer: true));
        final again = MessagePayload.decode(shown.single['payload'] as String);
        expect(again!.runs, ['vaatwasser']);
        expect(again.day, '2027-10-27');

        // Off the widget too.
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getStringList('zn_done'), contains('2027-10-27|wasmachine'));
      });
    });

    test('a late tap saves the later start the card shows then', () async {
      final s = settings();
      late Map<DateTime, List<WeatherStep>> byDay;
      await withClock(Clock.fixed(at(6, 0)), () async {
        await setUpPhone();
        await s.save();
        await Access.startTrialIfNeeded();
        byDay = await storeForecast(s, today);
      });
      await withClock(Clock.fixed(at(12, 40)), () async {
        final expected = cardStart(s, byDay, 'wasmachine');
        final planned = planDay(s, byDay, today)
            .plan
            .runs
            .firstWhere((r) => r.appliance.id == 'wasmachine')
            .startUtc;
        final out =
            await handleRunAction(morningPayload(['wasmachine']), 'wasmachine');
        expect(out, ActionOutcome.logged);
        final log = await SunLog.load();
        expect(log.shownStart(today, 'wasmachine'), expected);
        if (planned.isBefore(utcNow())) {
          expect(expected!.isAfter(planned), isTrue);
        }
      });
    });

    test('the second run waits as on the card', () async {
      await withClock(Clock.fixed(at(8, 0)), () async {
        await setUpPhone();
        final s = settings();
        await s.save();
        await Access.startTrialIfNeeded();
        final byDay = await storeForecast(s, today);
        await handleRunAction(
            morningPayload(['wasmachine', 'vaatwasser']), 'wasmachine');
        final log = await SunLog.load();
        final expected = cardStart(s, byDay, 'vaatwasser', started: {
          'wasmachine': log.shownStart(today, 'wasmachine'),
        });
        calls.clear();
        final out = await handleRunAction(
            morningPayload(['vaatwasser']), 'vaatwasser');
        expect(out, ActionOutcome.logged);
        expect((await SunLog.load()).shownStart(today, 'vaatwasser'),
            expected);
        // Nothing left: only "Genoteerd", gone by itself, with the one
        // button "Ongedaan maken" (review 6, §5.3).
        final shown = callsOf('show', 1).single;
        expect(actionIds(shown), ['ongedaan:vaatwasser']);
        expect(shown['title'],
            S.meldingGenoteerd(S.applianceName('vaatwasser'), timer: true));
        expect(
            (shown['platformSpecifics'] as Map)['timeoutAfter'], isNotNull);
      });
    });

    test('a double tap counts once', () async {
      await withClock(Clock.fixed(at(8, 0)), () async {
        await setUpPhone();
        final s = settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await storeForecast(s, today);
        final p = morningPayload(['wasmachine', 'vaatwasser']);
        expect(await handleRunAction(p, 'wasmachine'), ActionOutcome.logged);
        final first = (await SunLog.load()).shownStart(today, 'wasmachine');
        await withClock(Clock.fixed(at(8, 20)), () async {
          expect(await handleRunAction(p, 'wasmachine'),
              ActionOutcome.alreadyLogged);
        });
        final log = await SunLog.load();
        expect(log.own.where((e) => e.endsWith('|wasmachine')), hasLength(1));
        expect(log.lifetimeRuns, 1);
        expect(log.shownStart(today, 'wasmachine'), first);
      });
    });

    test('without a forecast it still logs, without a start', () async {
      await withClock(Clock.fixed(at(8, 0)), () async {
        await setUpPhone();
        await settings().save();
        await Access.startTrialIfNeeded();
        expect(
            await handleRunAction(morningPayload(['wasmachine']), 'wasmachine'),
            ActionOutcome.logged);
        final log = await SunLog.load();
        expect(log.isLogged(today, 'wasmachine'), isTrue);
        expect(log.shownStart(today, 'wasmachine'), isNull);
      });
    });
  });

  group('nothing is logged', () {
    test('after midnight: the message was about yesterday', () async {
      await withClock(Clock.fixed(at(0, 30, day: 28)), () async {
        await setUpPhone();
        final s = settings();
        await s.save();
        await Access.startTrialIfNeeded(nowUtc: at(8, 0));
        await storeForecast(s, today);
        final out =
            await handleRunAction(morningPayload(['wasmachine']), 'wasmachine');
        expect(out, ActionOutcome.otherDay);
        final log = await SunLog.load();
        expect(log.own, isEmpty);
        // The stale message goes.
        expect(callsOf('cancel', 1), isNotEmpty);
        expect(callsOf('show', 1), isEmpty);
      });
    });

    test('after the trial without a purchase', () async {
      await withClock(Clock.fixed(at(8, 0)), () async {
        await setUpPhone();
        final s = settings();
        await s.save();
        await Access.startTrialIfNeeded(
            nowUtc: utcNow().subtract(const Duration(days: 22)));
        await storeForecast(s, today);
        final out =
            await handleRunAction(morningPayload(['wasmachine']), 'wasmachine');
        expect(out, ActionOutcome.locked);
        expect((await SunLog.load()).own, isEmpty);
        // Review 11.19.1: a line that says why, without buttons.
        final shown = callsOf('show', 1);
        expect(shown, hasLength(1));
        expect(shown.single['title'], S.widgetProefVoorbij);
        expect(actionIds(shown.single), isEmpty);
        // Bought: it works again.
        await Access.setPurchased(true);
        expect(
            await handleRunAction(morningPayload(['wasmachine']), 'wasmachine'),
            ActionOutcome.logged);
      });
    });

    test('an appliance no longer chosen', () async {
      await withClock(Clock.fixed(at(8, 0)), () async {
        await setUpPhone();
        await settings().save();
        await Access.startTrialIfNeeded();
        expect(
            await handleRunAction(morningPayload(['wasdroger']), 'wasdroger'),
            ActionOutcome.unknown);
        expect((await SunLog.load()).own, isEmpty);
      });
    });
  });

  group('the morning message carries its buttons', () {
    test('one button per run, at most two, with the day', () async {
      await setUpPhone();
      final s = settings();
      // Stored: the buttons read which appliances have a timer.
      await s.save();
      final now = DateTime(2027, 10, 4, 5, 15);
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2027, 10, 3),
              cloudFactorPerDay: List.filled(10, 1.0))
          .forecast(latitude: s.lat, longitude: s.lon, days: 10);
      final byDay = groupByLocalDay(steps);
      final week = buildWeekOutlook(s, byDay, DateTime(2027, 10, 4));
      await planMessages(s, byDay, now, week,
          lockAtUtc: null, inRoofZone: true);
      final morning = callsOf('zonedSchedule', 1);
      expect(morning, hasLength(1));
      final all = actionIds(morning.single);
      // The last button is "Vandaag niet" (review 6, §5.4).
      expect(all.last, skipActionId);
      final ids = all.sublist(0, all.length - 1);
      expect(ids, isNotEmpty);
      expect(ids.length, lessThanOrEqualTo(maxMorningActions));
      expect(ids.first, startsWith('aangezet:'));
      final p = MessagePayload.decode(morning.single['payload'] as String)!;
      expect(p.kind, MessagePayload.morning);
      expect(p.day, '2027-10-04');
      expect([for (final r in p.runs) actionIdFor(r)], ids);
      // The buttons log in the background; the message stays until then.
      final first =
          ((morning.single['platformSpecifics'] as Map)['actions'] as List)
              .first as Map;
      expect(first['showsUserInterface'], isFalse);
      expect(first['cancelNotification'], isFalse);
      // In the words of the button on Today: a timer is "set".
      final timer = s
          .toAppliances()
          .any((a) => a.id == p.runs.first && a.timerKind != TimerKind.none);
      expect(first['title'], runActionLabel(p.runs.first, timer: timer));
      expect(timer, isTrue);
      // Group K (109): the appliance first, a watch cuts the end off.
      expect(first['title'], '${S.applianceName(p.runs.first)}: timer gezet');

      // The evening message (about tomorrow) has no buttons, but its day.
      final evening = callsOf('zonedSchedule', 2);
      expect(evening, hasLength(1));
      expect(actionIds(evening.single), isEmpty);
      expect(MessagePayload.decode(evening.single['payload'] as String)!.day,
          '2027-10-05');
    });

    test('the button says what Today says', () {
      useLanguage(AppLanguage.nl);
      expect(runActionLabel('wasmachine', timer: true),
          'Wasmachine: timer gezet');
      expect(runActionLabel('wasmachine', timer: false),
          'Wasmachine aangezet');
    });

    test('a grey day gets no buttons', () {
      final steps = <WeatherStep>[];
      final plan = buildDayPlan(
          steps: steps,
          acKw: const [],
          appliances: settings().toAppliances(),
          someoneHome: true);
      expect(morningActionRuns(plan, at(7, 30)), isEmpty);
    });
  });

  group('a tap on the text opens the right day', () {
    test('morning: today; evening: tomorrow; old: no choice', () {
      final now = DateTime(2027, 10, 27, 21, 5);
      String p(String day) =>
          MessagePayload(kind: MessagePayload.morning, day: day).encode();
      expect(tabForPayload(p('2027-10-27'), now), 0);
      expect(tabForPayload(p('2027-10-28'), now), 1);
      expect(tabForPayload(p('2027-10-25'), now), isNull);
      expect(tabForPayload(null, now), isNull);
      expect(tabForPayload('not json', now), isNull);
    });

    test('the tap sets the tab, a button tap does not', () {
      notificationTab.value = null;
      final evening = MessagePayload(
              kind: MessagePayload.evening, day: isoDay(placeNow().add(
                  const Duration(days: 1))))
          .encode();
      notificationTapped(NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotificationAction,
          actionId: 'aangezet:wasmachine',
          payload: evening));
      expect(notificationTab.value, isNull);
      notificationTapped(NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          payload: evening));
      expect(notificationTab.value, 1);
      notificationTab.value = null;
    });

    test('the button ids', () {
      expect(applianceOfAction(actionIdFor('eigen_1')), 'eigen_1');
      expect(applianceOfAction('iets'), isNull);
      expect(applianceOfAction(null), isNull);
    });
  });
}
