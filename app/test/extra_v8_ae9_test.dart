// AE9 (ronde 8): with "Beide" the evening message stays away when all it
// would say is "vanavond niets, zet de timer morgen": the morning message
// of that day says it anyway. With a timer that can still be set
// tonight, with the timer not known, or with only "De avond ervoor" the
// evening message stays as it was.
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

Settings _home(NotifyWhen when, {bool timersKnown = true}) => Settings(
      language: AppLanguage.nl,
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.09,
      lon: 5.12,
      timersConfirmed: timersKnown,
    )
      ..notifyWhen = when
      ..notifyHour = 7
      ..notifyMinute = 0
      ..eveningHour = 20
      ..eveningMinute = 0;

DayPlan _plan(int startHour, Duration reach) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: placeToUtc(DateTime(2027, 6, 16, 11)),
      windowEndUtc: placeToUtc(DateTime(2027, 6, 16, 16)),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(
            appliance: Appliance(
                id: 'wasmachine',
                peakKw: 2.0,
                programDuration: const Duration(minutes: 112),
                peakDuration: const Duration(minutes: 12),
                timerKind: TimerKind.startIn,
                maxTimerAhead: reach),
            startUtc: placeToUtc(DateTime(2027, 6, 16, startHour))),
      ],
    );

final _calls = <MethodCall>[];

List<MethodCall> _scheduled(int id) => [
      for (final c in _calls)
        if (c.method == 'zonedSchedule' && (c.arguments as Map)['id'] == id) c
    ];

Future<void> _phone() async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  TestWidgetsFlutterBinding.ensureInitialized();
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  _calls.clear();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('dexterous.com/flutter/local_notifications'),
          (call) async {
    _calls.add(call);
    return call.method == 'initialize' ? true : null;
  });
  await Notifications.useTimeZone('Europe/Amsterdam');
}

/// The messages planned at [now] with a week of clear sun.
Future<void> _planAt(Settings s, DateTime now, {DateTime? lockAtUtc}) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(now.year, now.month, now.day - 1),
          cloudFactorPerDay: List.filled(10, 1.0))
      .forecast(latitude: s.lat, longitude: s.lon, days: 10);
  final byDay = groupByLocalDay(steps);
  await planMessages(s, byDay, now,
      buildWeekOutlook(s, byDay, DateTime(now.year, now.month, now.day)),
      lockAtUtc: lockAtUtc, inRoofZone: true);
}

void main() {
  final about = DateTime(2027, 6, 16);
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('"Beide", timer set only tomorrow: no evening message', () {
    final s = _home(NotifyWhen.both);
    expect(s.notifyWhen, NotifyWhen.both);
    final plan = _plan(13, const Duration(hours: 3));
    // What it would have said: nothing to do tonight.
    final msg = buildEveningMessage(
        plan, placeToUtc(DateTime(2027, 6, 15, 20)))!;
    expect(msg.body, startsWith(S.fAvondVanafMorgen('Wasmachine', '10:00')));
    expect(eveningLeftToMorning(s, plan, about), isTrue);
    // Settable from 06:00 tomorrow: "vanavond hoef je niets te doen".
    final early = _plan(9, const Duration(hours: 3));
    expect(
        buildEveningMessage(early, placeToUtc(DateTime(2027, 6, 15, 20)))!
            .body,
        startsWith(S.avondHoeftNiets('Wasmachine')));
    expect(eveningLeftToMorning(s, early, about), isTrue);
  });

  test('a timer that can be set tonight: the evening message stays', () {
    final s = _home(NotifyWhen.both);
    // Within reach at 20:00.
    expect(eveningLeftToMorning(s, _plan(13, const Duration(hours: 24)), about),
        isFalse);
    // Settable from 22:00 tonight: an act tonight.
    final late = _plan(8, const Duration(hours: 10));
    expect(
        buildEveningMessage(late, placeToUtc(DateTime(2027, 6, 15, 20)))!.body,
        startsWith(S.avondVanaf('Wasmachine', '22:00')));
    expect(eveningLeftToMorning(s, late, about), isFalse);
  });

  test('only "De avond ervoor", or the timer not known: unchanged', () {
    final plan = _plan(13, const Duration(hours: 3));
    expect(eveningLeftToMorning(_home(NotifyWhen.evening), plan, about),
        isFalse);
    expect(eveningLeftToMorning(_home(NotifyWhen.morning), plan, about),
        isFalse);
    final unknown = _home(NotifyWhen.both, timersKnown: false);
    expect(timerUnknown(unknown), isTrue);
    expect(eveningLeftToMorning(unknown, plan, about), isFalse);
    expect(eveningLeftToMorning(_home(NotifyWhen.both), null, about), isFalse);
  });

  group('through the scheduler', () {
    Settings both({int reachHours = 3}) => Settings.fromJson({
          'placeName': 'Utrecht',
          'lat': 52.1,
          'lon': 5.1,
          'morningNotification': true,
          'eveningNotification': true,
          'nudgeRhythm': 'every',
        })
          ..timersConfirmed = true
          ..timerMaxAheadHours = reachHours
          ..notifyHour = 7
          ..notifyMinute = 30
          ..eveningHour = 21
          ..eveningMinute = 0;

    test('the morning message about tomorrow planned: no evening one',
        () async {
      await _phone();
      final s = both();
      await _planAt(s, DateTime(2027, 6, 15, 17, 50));
      expect(_scheduled(1), hasLength(1));
      expect(_scheduled(2), isEmpty);
    });

    test('the timer reaches from the evening: both come', () async {
      await _phone();
      await _planAt(both(reachHours: 24), DateTime(2027, 6, 15, 17, 50));
      expect(_scheduled(1), hasLength(1));
      expect(_scheduled(2), hasLength(1));
    });

    test('no morning message tomorrow (the trial ends): the evening one '
        'stays', () async {
      await _phone();
      await _planAt(both(), DateTime(2027, 6, 15, 17, 50),
          lockAtUtc: placeToUtc(DateTime(2027, 6, 16, 7)));
      expect(_scheduled(1), isEmpty);
      expect(_scheduled(2), hasLength(1));
    });
  });
}
