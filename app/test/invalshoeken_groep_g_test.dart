// Cycle 3, group G (angles 61–70: time and rhythm), 16 November 2026.
// Scenario tests on the real morning pipeline (runMorningPipeline: fetch,
// plan, messages, widget) with a small fake phone, as the year simulation
// (jaar_simulatie_test.dart) does, but with the days a person really has:
// a first day on a Sunday or a holiday, "Vandaag niet", a power cut, a
// month of fog, the first sunny day after it, six months away, a phone
// whose date is a year off, timers of 12 and 24 hours and long eco
// programmes. internal notes.
import 'dart:io' show File, HttpDate;
import 'dart:io' as export_io;

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/appliance_spec.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/habits.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/day_skips.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_weather.dart' show parseWorldPack;
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/l10n/language.dart';

import 'jaar_simulatie_test.dart' show priceFile;

/// The sky per date for a scenario: 1.0 clear, 0.05 thick fog.
typedef Sky = double Function(DateTime utcDay);

class _Weather implements WeatherSource {
  final Sky sky;
  _Weather(this.sky);

  @override
  String get attribution => 'Sim';

  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async {
    final now = utcNow();
    final first = DateTime.utc(now.year, now.month, now.day - 1);
    return FakeWeatherSource(
      firstDayUtc: first,
      cloudFactorPerDay: [
        for (var d = 0; d < days + 1; d++)
          sky(DateTime.utc(first.year, first.month, first.day + d)),
      ],
    ).forecast(latitude: latitude, longitude: longitude, days: days + 1);
  }
}

/// One message as the phone showed it.
class Shown {
  final int id;
  final DateTime postedUtc;
  final int? timeoutMs;
  final String title, body;
  final MessagePayload? payload;
  Shown(
    this.id,
    this.postedUtc,
    this.timeoutMs,
    this.title,
    this.body,
    this.payload,
  );

  bool goneBy(DateTime utc) =>
      timeoutMs != null &&
      !utc.isBefore(postedUtc.add(Duration(milliseconds: timeoutMs!)));
}

/// An Android phone: it keeps what is planned, shows it when its time has
/// come (also late, after it was switched off: the plugin's boot receiver
/// posts a missed message at once, flutter_local_notifications
/// ScheduledNotificationBootReceiver), takes a message away after its
/// timeoutAfter (counted from when it was shown, as Android does), and
/// answers getActiveNotifications.
class GPhone {
  final pending = <int, Map<Object?, Object?>>{};
  final active = <int, Shown>{};
  final shown = <Shown>[];
  bool _on = true;
  DateTime? _onSince;

  bool get on => _on;

  /// Switched off and on again: what was missed meanwhile shows at once.
  set on(bool v) {
    if (v && !_on) _onSince = utcNow();
    _on = v;
  }

  static int? _timeout(Map<Object?, Object?> a) =>
      ((a['platformSpecifics'] as Map?)?['timeoutAfter'] as num?)?.toInt();

  Future<Object?> handle(MethodCall call) async {
    final a = call.arguments;
    switch (call.method) {
      case 'initialize':
        return true;
      case 'zonedSchedule':
        pending[(a as Map)['id'] as int] = Map.of(a);
      case 'show':
        final m = a as Map;
        final id = m['id'] as int;
        active[id] = Shown(
          id,
          utcNow(),
          _timeout(m),
          '${m['title']}',
          '${m['body']}',
          MessagePayload.decode(m['payload'] as String?),
        );
      case 'cancel':
        final id = a is Map ? a['id'] as int : a as int;
        pending.remove(id);
        active.remove(id);
      case 'cancelAll':
        pending.clear();
        active.clear();
      case 'pendingNotificationRequests':
        return [
          for (final e in pending.entries)
            {
              'id': e.key,
              'title': e.value['title'],
              'body': e.value['body'],
              'payload': e.value['payload'],
            },
        ];
      case 'getActiveNotifications':
        // Android gives no payload of a shown message.
        tidy();
        return [
          for (final s in active.values)
            {'id': s.id, 'title': s.title, 'body': s.body},
        ];
      case 'getNotificationAppLaunchDetails':
        return null;
    }
    return null;
  }

  static DateTime whenOf(Map<Object?, Object?> a) =>
      DateTime.parse(a['scheduledDateTimeISO8601'] as String).toUtc();

  /// Takes away what timed out.
  void tidy() {
    final now = utcNow();
    active.removeWhere((_, s) => s.goneBy(now));
  }

  /// Shows what is due by now (nothing while switched off), each at its
  /// own time ([at] steps through the day).
  List<Shown> deliverDue() {
    if (!on) {
      tidy();
      return const [];
    }
    final now = utcNow();
    final out = <Shown>[];
    for (final id in pending.keys.toList()..sort()) {
      final a = pending[id]!;
      if (whenOf(a).isAfter(now)) continue;
      pending.remove(id);
      // Shown at its time, or when the phone came back on.
      var posted = whenOf(a);
      final since = _onSince;
      if (since != null && posted.isBefore(since)) posted = since;
      final s = Shown(
        id,
        posted,
        _timeout(a),
        '${a['title']}',
        '${a['body']}',
        MessagePayload.decode(a['payload'] as String?),
      );
      active[id] = s;
      shown.add(s);
      out.add(s);
    }
    tidy();
    return out;
  }

  /// The messages shown on [wallDay] (the roof's clock).
  List<Shown> on_(DateTime wallDay) => [
    for (final s in shown)
      if (isoDay(placeTime(s.postedUtc)) == isoDay(wallDay)) s,
  ];
}

/// One run of days through the pipeline.
class Scenario {
  final Settings Function() settings;
  final Sky sky;
  final DateTime startWall;
  final GPhone phone = GPhone();
  final problems = <String>[];
  late DateTime now;

  /// Days without a network (wall dates 'yyyy-mm-dd').
  final Set<String> offline;

  Scenario(this.settings, this.sky, this.startWall, {this.offline = const {}});

  Future<void> setUp() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SharedPreferences.setMockInitialValues({});
    TestWidgetsFlutterBinding.ensureInitialized();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      phone.handle,
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('app.sunmoment/widget'),
      (_) async => null,
    );
    resetForecastFetch();
    debugForecastSource = (_) {
      final day = isoDay(placeNow());
      if (offline.contains(day)) return _Offline();
      return _Weather(sky);
    };
    priceFilesUrl = 'https://prices.invalid';
    priceHttpClient = () => MockClient((r) async {
      if (offline.contains(isoDay(placeNow()))) {
        throw http.ClientException('offline');
      }
      return priceFile(r.url);
    });
    final s0 = settings();
    usePlaceZone(s0.tzName);
    await Notifications.useTimeZone(s0.tzName);
    now = placeToUtc(startWall);
  }

  void tearDown() {
    debugForecastSource = null;
    resetForecastFetch();
  }

  /// Runs [body] on the scenario's clock.
  Future<T> run<T>(Future<T> Function() body) =>
      withClock(Clock(() => now), body);

  /// The user finishes the introduction now.
  Future<Settings> install({void Function(Settings s)? choose}) async {
    final s = settings();
    choose?.call(s);
    if (!phoneInPlaceZone()) s.notifyAbroadOffsetMin = phoneOffsetMin();
    await s.save();
    await Access.startTrialIfNeeded(settings: s);
    await NudgeLog.opened(placeNow());
    await runMorningPipeline();
    return s;
  }

  /// Moves the clock to [wall] (the roof's clock) and lets the phone show
  /// what is due.
  List<Shown> at(DateTime wall) {
    final t = placeToUtc(wall);
    if (t.isAfter(now)) now = t;
    return phone.deliverDue();
  }

  /// A background run (or, with [open], the app opened) at [wall].
  Future<List<Shown>> step(DateTime wall, {bool open = false}) async {
    final got = at(wall);
    if (open) {
      await NudgeLog.opened(placeNow());
      await NudgeLog.clearQuiet();
    }
    try {
      await runMorningPipeline(background: !open);
    } catch (e, st) {
      problems.add('${isoDay(wall)}: pipeline threw $e\n$st');
    }
    return got;
  }

  /// A plain day: the background runs of the chain (05:15, 17:45) and the
  /// moments messages come; [open]: the app is opened at 09:00.
  Future<List<Shown>> day(DateTime d, {bool open = false}) async {
    final got = <Shown>[];
    for (final (h, m) in [
      (0, 20),
      (5, 15),
      (9, 0),
      (13, 30),
      (17, 45),
      (22, 40),
    ]) {
      got.addAll(
        await step(
          DateTime(d.year, d.month, d.day, h, m),
          open: open && h == 9,
        ),
      );
    }
    got.addAll(at(DateTime(d.year, d.month, d.day, 23, 59)));
    if (phone.on_(d).length > 2) {
      problems.add('${isoDay(d)}: ${phone.on_(d).length} messages');
    }
    return got;
  }

  Future<void> errorsOnlyOffline() async {
    for (final e in await recentErrors()) {
      if (!e.contains('fetch') && !e.contains('bg.prices')) {
        problems.add('error log: $e');
      }
    }
  }
}

class _Offline implements WeatherSource {
  @override
  String get attribution => 'Sim';
  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async => throw http.ClientException('offline');
}

Settings nlSun() =>
    Settings(country: Country.nl, placeName: 'Utrecht', lat: 52.09, lon: 5.12)
      ..morningNotification = true
      ..notifyHour = 7
      ..notifyMinute = 30;

double sunny(DateTime _) => 1.0;
double fog(DateTime _) => 0.05;

DateTime d0(int y, int m, int d) => DateTime(y, m, d);
DateTime plus(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

void main() {
  late String? oldUrl;
  late http.Client Function() oldClient;
  setUp(() {
    oldUrl = priceFilesUrl;
    oldClient = priceHttpClient;
  });
  tearDown(() {
    priceFilesUrl = oldUrl ?? '';
    priceHttpClient = oldClient;
  });

  group('61 the first day is a Sunday or a holiday', () {
    for (final (name, start) in [
      ('Sunday evening', DateTime(2027, 11, 14, 20, 30)),
      ('Christmas Day', DateTime(2027, 12, 25, 10, 0)),
      ('Easter Monday', DateTime(2028, 4, 17, 11, 0)),
    ]) {
      test(name, () async {
        final sc = Scenario(nlSun, (d) => d.day.isEven ? 0.9 : 0.3, start);
        await sc.setUp();
        try {
          await sc.run(() async {
            await sc.install();
            final first = dateOf(start);
            var morning = 0;
            for (var i = 0; i < 6; i++) {
              final got = await sc.day(plus(first, i), open: i == 2);
              morning += got
                  .where((s) => s.payload?.kind == MessagePayload.morning)
                  .length;
            }
            // Something came within the first days (the first-week hint at
            // the latest), and never more than two a day.
            expect(morning, greaterThan(0));
            final access = await Access.load(
              settings: (await Settings.load())!,
            );
            expect(access.unlocked(utcNow()), isTrue);
            await sc.errorsOnlyOffline();
          });
          expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
        } finally {
          sc.tearDown();
        }
      });
    }
  });

  group('64 the day after a power cut', () {
    for (final (name, offDays, backHour) in [
      ('off overnight, back after the sunny window', 1, 19),
      ('off for two days', 2, 16),
    ]) {
      test('a missed message shown at the restart goes once the app runs: $name', () async {
        final start = DateTime(2028, 5, 8, 9, 0);
        final sc = Scenario(nlSun, (d) => d.day.isEven ? 0.95 : 0.6, start);
        await sc.setUp();
        try {
          await sc.run(() async {
            await sc.install();
            final first = dateOf(start);
            await sc.day(first, open: true);
            await sc.day(plus(first, 1));
            // The power goes at 23:00; the phone (charging, battery flat)
            // is off until 16:00 [offDays] later; the router too.
            sc.at(DateTime(first.year, first.month, first.day + 1, 23, 0));
            sc.phone.on = false;
            final back = DateTime(
              first.year,
              first.month,
              first.day + 1 + offDays,
              backHour,
            );
            sc.at(back.subtract(const Duration(minutes: 1)));
            sc.phone.on = true;
            final late = sc.at(back);
            // The plugin's boot receiver posts the missed morning message
            // at once, hours after its time.
            final missed = late
                .where((s) => s.payload?.kind == MessagePayload.morning)
                .toList();
            expect(missed, isNotEmpty);
            // The app's first run after the restart (the boot hook, or the
            // overdue chain task).
            await sc.step(back.add(const Duration(minutes: 1)));
            for (final s in sc.phone.shown.reversed.take(3)) {
              // ignore: avoid_print
              print(
                'shown ${placeTime(s.postedUtc)} id ${s.id} ${s.payload?.kind} ${s.payload?.day} until ${s.payload?.untilMs == null ? null : placeTime(DateTime.fromMillisecondsSinceEpoch(s.payload!.untilMs!, isUtc: true))} t=${s.timeoutMs} ${s.title} | ${s.body}',
              );
            }
            final stale = [
              for (final s in sc.phone.active.values)
                if (s.payload?.untilMs case final int u
                    when u <= utcNow().millisecondsSinceEpoch)
                  '${s.id} ${s.payload!.day} ${s.title}',
            ];
            expect(
              stale,
              isEmpty,
              reason: 'a message whose time is over still shows',
            );
            // And the next morning's message is about that day.
            final nextDay = DateTime(back.year, back.month, back.day + 1);
            final next = await sc.day(nextDay);
            for (final s in next) {
              expect(s.payload?.day, isoDay(nextDay));
            }
            await sc.errorsOnlyOffline();
          });
          expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
        } finally {
          sc.tearDown();
        }
      });
    }
  });

  group('68 the phone date is a year off', () {
    final sample = File('test/fixtures/brightsky_sample.json')
        .readAsStringSync();
    final phone = DateTime.utc(2026, 10, 13, 9);
    Future<List<WeatherStep>> askWith(DateTime? served) => withClock(
      Clock.fixed(phone),
      () => BrightSkyWeatherSource(
        client: MockClient(
          (_) async => http.Response(
            sample,
            200,
            headers: {if (served != null) 'date': HttpDate.format(served)},
          ),
        ),
      ).forecast(latitude: 52.1, longitude: 5.1),
    );

    test(
      'Bright Sky: weather of a year ago is not taken as a forecast',
      () async {
        // The phone says 13 October 2026, the server 2027: Bright Sky
        // answers the date asked with what was measured then.
        await expectLater(
          askWith(DateTime.utc(2027, 10, 13, 9)),
          throwsA(isA<WeatherUnavailable>()),
        );
        // The phone a year ahead: no forecast for then either.
        await expectLater(
          askWith(DateTime.utc(2025, 10, 13, 9)),
          throwsA(isA<WeatherUnavailable>()),
        );
        // Minutes or hours off (a clock not set by the network), or no date
        // in the answer: as before.
        expect(await askWith(phone.add(const Duration(hours: 3))), isNotEmpty);
        expect(
          await askWith(phone.subtract(const Duration(hours: 5))),
          isNotEmpty,
        );
        expect(await askWith(null), isNotEmpty);
      },
    );

    test('a world pack made after the phone\'s now is no forecast for it', () {
      if (!export_io.File('test/fixtures/wereldweer_p_50_0.json').existsSync()) {
        markTestSkipped('needs test/fixtures/wereldweer_p_50_0.json, which is not in the open export');
        return;
      }
      final pack = File('test/fixtures/wereldweer_p_50_0.json')
          .readAsStringSync();
      // The pack's run: 23 October 2026, 00 UTC.
      expect(
        parseWorldPack(pack, 52.1, 5.1, nowUtc: DateTime.utc(2026, 10, 23, 6)),
        isNotEmpty,
      );
      expect(
        () => parseWorldPack(
          pack,
          52.1,
          5.1,
          nowUtc: DateTime.utc(2025, 10, 23, 6),
        ),
        throwsA(isA<WeatherUnavailable>()),
      );
    });

    test('"Vandaag niet" on a date a year ahead does not come back a year '
        'later', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      SharedPreferences.setMockInitialValues({});
      // The phone's date is a year ahead; the user taps "Vandaag niet".
      final wrong = DateTime(2027, 11, 16);
      await DaySkips.set(wrong, 'wasmachine', SkipKind.notToday);
      // The date is put right; the next tap, on another appliance.
      final right = DateTime(2026, 11, 17);
      await DaySkips.set(right, 'vaatwasser', SkipKind.doneOffSun);
      // A year later the washing machine is not left alone by itself.
      expect(await DaySkips.load(wrong), isEmpty);
      expect(await DaySkips.load(right), {'vaatwasser': SkipKind.doneOffSun});
    });

    test(
      'nudged days from a date a year ahead do not count a year later',
      () async {
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.empty();
        SharedPreferences.setMockInitialValues({});
        final wrong = DateTime(2027, 11, 16);
        await NudgeLog.mark(wrong, nudged: true);
        await NudgeLog.plannedAt(wrong, DateTime(2027, 11, 16, 7, 30));
        final right = DateTime(2026, 11, 17);
        await NudgeLog.mark(right, nudged: true);
        await NudgeLog.plannedAt(right, DateTime(2026, 11, 17, 7, 30));
        expect(await NudgeLog.has(wrong), isFalse);
        expect(await NudgeLog.firstPlannedAt(wrong), isNull);
        expect(await NudgeLog.has(right), isTrue);
      },
    );
  });

  group('68 the phone date is a year off, through the pipeline', () {
    for (final years in [1, -1]) {
      test('the date jumps ${years > 0 ? 'ahead' : 'back'} a year for two '
          'days and is put right', () async {
        final start = DateTime(2028, 3, 6, 9, 0);
        final sc = Scenario(nlSun, (d) => d.day.isEven ? 0.95 : 0.5, start);
        await sc.setUp();
        try {
          await sc.run(() async {
            await sc.install();
            final first = dateOf(start);
            for (var i = 0; i < 3; i++) {
              await sc.day(plus(first, i), open: i == 0);
            }
            // Wrong by a year: the user opens the app on both days and
            // taps the morning message's buttons.
            final real = sc.now;
            final skew = DateTime(
              start.year + years,
              3,
              9,
            ).difference(DateTime(start.year, 3, 9));
            sc.now = real.add(skew);
            for (var i = 3; i < 5; i++) {
              final wrongDay = DateTime(start.year + years, 3, 6 + i);
              final got = await sc.day(wrongDay, open: true);
              for (final m in got) {
                if (m.payload?.runs.isNotEmpty ?? false) {
                  await handleSkipAction(m.payload!);
                }
              }
            }
            // Put right: the clock jumps back to the real date. Android
            // fires at once what was set for a date now past; the clock
            // change runs the pipeline (ClockChangeReceiver.kt), after
            // which nothing about another year shows.
            sc.now = placeToUtc(DateTime(2028, 3, 11, 0, 5));
            await sc.step(DateTime(2028, 3, 11, 0, 6));
            for (final m in sc.phone.active.values) {
              expect(m.payload?.day.substring(0, 4), '2028', reason: m.title);
            }
            final shown = <Shown>[];
            for (var i = 5; i < 12; i++) {
              shown.addAll(await sc.day(plus(first, i), open: i == 7));
            }
            // Messages again, each about its own day, and no skip left
            // over from the wrong dates.
            expect(
              shown.where((m) => m.payload?.kind == MessagePayload.morning),
              isNotEmpty,
            );
            for (final m in shown) {
              expect(m.payload?.day.substring(0, 4), '2028', reason: m.title);
            }
            final access = await Access.load(
              settings: (await Settings.load())!,
            );
            expect(access.unlocked(utcNow()), isTrue);
            await sc.errorsOnlyOffline();
          });
          expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
        } finally {
          sc.tearDown();
        }
      });
    }
  });

  group('69 a timer that reaches 12 hours, or 24', () {
    for (final reach in [3, 12, 24]) {
      test(
        'the evening before, washing machine "klaar over", up to $reach h',
        () async {
          final start = DateTime(2028, 6, 5, 9, 0);
          final sc = Scenario(
            () => nlSun()
              ..morningNotification = false
              ..eveningNotification = true
              ..eveningHour = 21
              ..eveningMinute = 0
              ..washerTimerKind = TimerKind.readyIn
              ..timerMaxAheadHours = reach
              ..applianceIds = {ApplianceId.washer.id},
            (d) => d.day.isEven ? 0.95 : 0.25,
            start,
          );
          await sc.setUp();
          try {
            await sc.run(() async {
              await sc.install();
              final first = dateOf(start);
              final all = <Shown>[];
              for (var i = 0; i < 8; i++) {
                all.addAll(await sc.day(plus(first, i), open: i % 3 == 0));
              }
              for (final m in all) {
                // ignore: avoid_print
                print(
                  '$reach h: ${placeTime(m.postedUtc)} ${m.payload?.kind} '
                  '${m.payload?.day} ${m.title} | ${m.body}',
                );
                // Never a timer the machine cannot set: "op 16 uur" with a
                // reach of 12.
                final hours = RegExp(r'op (\d+)(?:,5)? uur')
                    .allMatches('${m.title} ${m.body}')
                    .map((x) => int.parse(x.group(1)!));
                for (final h in hours) {
                  expect(h, lessThanOrEqualTo(reach), reason: m.title);
                }
              }
              final evening = all.where(
                (m) => m.payload?.kind == MessagePayload.evening,
              );
              final morning = all.where(
                (m) => m.payload?.kind == MessagePayload.morning,
              );
              if (reach == 24) {
                // From 21:00 the timer reaches the next day's sun.
                expect(evening, isNotEmpty);
              } else {
                // It does not: the morning message comes instead.
                expect(evening, isEmpty);
                expect(morning, isNotEmpty);
              }
              await sc.errorsOnlyOffline();
            });
            expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
          } finally {
            sc.tearDown();
          }
        },
      );
    }
  });

  group('62 a rest day: "Vandaag niet"', () {
    for (final (timer, flag) in [
      (TimerKind.readyIn, false),
      (TimerKind.none, true),
      (TimerKind.none, false),
    ]) {
      test(
        '${timer.name}, "Vandaag niet" at the start moment ${flag ? 'on' : 'off'}: '
        'after "Vandaag niet" nothing more about it that day; the next day '
        'it is offered again without a word about it',
        () async {
          final keep = startNudgeSkipEnabled;
          startNudgeSkipEnabled = flag;
          addTearDown(() => startNudgeSkipEnabled = keep);
          final start = DateTime(2028, 6, 5, 9, 0);
          final sc = Scenario(
            () => nlSun()
              ..startNudge = true
              ..washerTimerKind = timer
              ..applianceIds = {
                ApplianceId.washer.id,
                ApplianceId.dishwasher.id,
              },
            (d) => 0.6 + (d.day % 3) * 0.15,
            start,
          );
          await sc.setUp();
          try {
            await sc.run(() async {
              await sc.install();
              final first = dateOf(start);
              final skipped = <String, List<String>>{};
              final after = <Shown>[];
              for (var i = 0; i < 14; i++) {
                final d = plus(first, i);
                for (final (h, m) in [
                  (0, 20),
                  (5, 15),
                  (7, 31),
                  (9, 0),
                  (11, 0),
                  (13, 30),
                  (17, 45),
                  (22, 40),
                ]) {
                  final got = await sc.step(
                    DateTime(d.year, d.month, d.day, h, m),
                    open: h == 9 && i % 4 == 0,
                  );
                  for (final g in got) {
                    if (skipped[isoDay(d)] != null) after.add(g);
                    // Saturday is a rest day: "Vandaag niet" in the morning
                    // message, every week.
                    if (d.weekday == DateTime.saturday &&
                        (g.payload?.skip ?? false) &&
                        skipped[isoDay(d)] == null) {
                      skipped[isoDay(d)] = await handleSkipAction(g.payload!);
                      expect(await DaySkips.load(d), {
                        for (final r in skipped[isoDay(d)]!)
                          r: SkipKind.notToday,
                      });
                    }
                  }
                }
                sc.at(DateTime(d.year, d.month, d.day, 23, 59));
              }
              // A timer: "Vandaag niet" in the morning message. Without one:
              // only in the start-moment message, with the switch on.
              if (timer == TimerKind.none && !flag) {
                expect(skipped, isEmpty);
                expect(
                  sc.phone.shown.where((g) => g.payload?.skip ?? false),
                  isEmpty,
                );
              } else {
                expect(
                  skipped,
                  isNotEmpty,
                  reason: 'no Saturday "Vandaag niet"',
                );
                if (timer == TimerKind.none) {
                  expect(
                    sc.phone.shown.where(
                      (g) =>
                          g.payload?.kind == MessagePayload.startNudge &&
                          !g.payload!.skip,
                    ),
                    isEmpty,
                  );
                }
              }
              // The Saturday after: offered again.
              final sat2 = skipped.keys.isEmpty
                  ? null
                  : DateTime.parse(skipped.keys.first)
                        .add(const Duration(days: 7));
              if (sat2 != null && sat2.isBefore(plus(first, 14))) {
                expect(await DaySkips.load(sat2), isEmpty);
              }
              // Nothing more about a run left alone, that day.
              for (final g in after) {
                final day = isoDay(placeTime(g.postedUtc));
                final left = skipped[day];
                if (left == null) continue;
                for (final r in left) {
                  expect(
                    g.payload?.runs ?? const [],
                    isNot(contains(r)),
                    reason: '${g.title} after "Vandaag niet"',
                  );
                }
              }
              // Kindly forgotten: no message speaks of a skipped day.
              for (final g in sc.phone.shown) {
                expect(
                  '${g.title} ${g.body}'.toLowerCase(),
                  isNot(contains('gisteren')),
                );
              }
              await sc.errorsOnlyOffline();
            });
            expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
          } finally {
            sc.tearDown();
          }
        },
      );
    }
  });

  group('65 and 66 a month of fog, then the sun', () {
    for (final (name, s0, startWall) in [
      ('Utrecht, November fog', nlSun, DateTime(2027, 11, 1, 9, 0)),
      (
        'Tromsø, polar night',
        () =>
            Settings(
                language: AppLanguage.en,
                country: Country.world,
                placeName: 'Tromsø',
                placeCc: 'NO',
                placeTz: 'Europe/Oslo',
                lat: 69.65,
                lon: 18.96,
              )
              ..morningNotification = true
              ..notifyHour = 7
              ..notifyMinute = 30,
        DateTime(2027, 11, 25, 9, 0),
      ),
    ]) {
      test(
        '$name: quiet, kind, and one message when the sun is back',
        () async {
          // Weeks of fog after a sunny start, then a clear day.
          final clearFrom = DateTime.utc(
            startWall.year,
            startWall.month,
            startWall.day + 50,
          );
          double sky(DateTime d) =>
              d.isBefore(
                DateTime.utc(
                  startWall.year,
                  startWall.month,
                  startWall.day + 4,
                ),
              )
              ? 0.95
              : d.isBefore(clearFrom)
              ? 0.04
              : 1.0;
          final sc = Scenario(s0, sky, startWall);
          await sc.setUp();
          try {
            await sc.run(() async {
              await sc.install();
              // Bought in both places. Before 28 November 2026 Utrecht ran
              // on the trial here: fog extended it past day 50 (review 15
              // A1). The trial is 21 calendar days now (internal notes),
              // so after 50 days only a purchase (or "free on request")
              // keeps the messages; that is what this scenario is about.
              await Access.setPurchased(true);
              final first = dateOf(startWall);
              final fogDays = <Shown>[];
              for (var i = 0; i < 50; i++) {
                final got = await sc.day(plus(first, i), open: i % 7 == 0);
                if (i >= 6) fogDays.addAll(got);
              }
              // A month of fog: no nagging. At most the one quiet first-week
              // hint and nothing that says "zon" as a promise.
              expect(fogDays.length, lessThanOrEqualTo(2));
              final sunDays = <Shown>[];
              for (var i = 50; i < 53; i++) {
                sunDays.addAll(await sc.day(plus(first, i), open: i == 52));
              }
              if (s0().lat < 60) {
                // The first clear day after the fog gets its message.
                expect(
                  sunDays.where(
                    (m) =>
                        isoDay(placeTime(m.postedUtc)) ==
                        isoDay(plus(first, 50)),
                  ),
                  isNotEmpty,
                );
              }
              await sc.errorsOnlyOffline();
            });
            expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
          } finally {
            sc.tearDown();
          }
        },
      );
    }
  });

  group('67 back after six months', () {
    for (final bought in [true, false]) {
      test('${bought ? 'bought' : 'trial only'}: quiet while away, a calm '
          'return', () async {
        final start = DateTime(2028, 3, 1, 9, 0);
        final sc = Scenario(nlSun, (d) => d.day.isEven ? 0.95 : 0.4, start);
        await sc.setUp();
        try {
          await sc.run(() async {
            await sc.install();
            if (bought) await Access.setPurchased(true);
            final first = dateOf(start);
            var away = 0;
            // Six months: the background still runs twice a day; the app is
            // never opened and no button is tapped.
            for (var i = 0; i < 183; i++) {
              final d = plus(first, i);
              for (final (h, m) in [(5, 15), (17, 45)]) {
                away += (await sc.step(DateTime(d.year, d.month, d.day, h, m)))
                    .length;
              }
              away += sc.at(DateTime(d.year, d.month, d.day, 23, 59)).length;
            }
            // The messages went quiet by themselves after a handful
            // (kAutoQuietAfter untapped), not one every sunny day.
            expect(away, lessThanOrEqualTo(kAutoQuietAfter + 2));
            // Back: the app is opened.
            final back = plus(first, 183);
            // Also without a purchase (Today shows that card only when
            // the app is open again).
            expect(await NudgeLog.wasQuiet(), isTrue);
            final got = <Shown>[];
            for (var i = 0; i < 4; i++) {
              got.addAll(await sc.day(plus(back, i), open: i == 0));
            }
            final access = await Access.load(
              settings: (await Settings.load())!,
            );
            if (bought) {
              expect(access.unlocked(utcNow()), isTrue);
              expect(got, isNotEmpty, reason: 'messages again after opening');
            } else {
              expect(access.unlocked(utcNow()), isFalse);
              expect(got, isEmpty);
            }
            for (final m in got) {
              expect(m.payload?.day, isoDay(placeTime(m.postedUtc)));
            }
            await sc.errorsOnlyOffline();
          });
          expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
        } finally {
          sc.tearDown();
        }
      }, timeout: const Timeout(Duration(minutes: 10)));
    }
  });

  group('63 the weekly rhythm', () {
    // The log "op eigen zon" per week (core/habits.dart): what the week
    // proposal (Settings → Apparaten) reads.
    List<String> weeks(DateTime monday, List<int> perWeek) => [
      for (var w = 0; w < perWeek.length; w++)
        for (var i = 0; i < perWeek[w]; i++)
          ('${isoDay(DateTime(monday.year, monday.month, monday.day + 7 * w + i))}'
              '|${ApplianceId.washer.id}'),
    ];
    int learned(List<int> perWeek) {
      final monday = DateTime(2028, 1, 3);
      final today = DateTime(2028, 1, 5 + 7 * perWeek.length);
      return weeklyHabits(weeks(monday, perWeek), today, [
        ApplianceId.washer.id,
      ], const {})[ApplianceId.washer.id]!.perWeek;
    }

    test('it follows a household up at once, and down within weeks', () {
      expect(learned([5, 5, 5, 5, 5, 5, 5, 5]), 5);
      expect(learned([2, 2, 2, 2, 5, 5, 5]), 5);
      // A grey or holiday week (nothing on the sun) does not count.
      expect(learned([5, 0, 5, 0, 5, 0, 5, 0]), 5);
      // Fewer runs: the best three of the last eight weeks (the log only
      // has the runs someone tapped), so it comes down step by step and
      // is there once the busier weeks are eight weeks back.
      expect(learned([5, 5, 5, 5, 2, 2, 2, 2]), 5);
      expect(learned([5, 5, 2, 2, 2, 2, 2, 2]), 4);
      expect(learned([5, 2, 2, 2, 2, 2, 2, 2]), 3);
      expect(learned([5, 2, 2, 2, 2, 2, 2, 2, 2]), 2);
      // Far below the usual number mostly means few taps: the usual one.
      expect(
        learned([1, 1, 1, 1, 1, 1, 1, 1]),
        defaultRunsPerWeek(ApplianceId.washer.id),
      );
    });
  });

  group('70 eco programmes of three hours and more', () {
    test('a sun run never reaches into the night (22:00), even with a west '
        'roof and long programmes, from the Netherlands to Tromsø', () async {
      for (final (lat, lon, zone) in [
        (52.09, 5.12, 'Europe/Amsterdam'),
        (59.9, 10.75, 'Europe/Oslo'),
        (69.65, 18.96, 'Europe/Oslo'),
      ]) {
        for (final az in [180.0, 240.0, 270.0]) {
          final s = Settings(
            country: Country.world,
            placeName: 'X',
            placeCc: 'NO',
            placeTz: zone,
            lat: lat,
            lon: lon,
            azimuthDeg: az,
            washerProgramMinutes: 240,
            dishwasherProgramMinutes: 270,
            dryerProgramMinutes: 180,
            quietHours: true,
          )..applianceIds = {for (final a in ApplianceId.values) a.id};
          usePlaceZone(s.tzName);
          for (final month in [5, 6, 7, 8]) {
            final day = DateTime(2027, month, 21);
            await withClock(
              Clock.fixed(placeToUtc(DateTime(2027, month, 21, 6))),
              () async {
                final steps = await FakeWeatherSource(
                  firstDayUtc: DateTime.utc(2027, month, 20),
                  cloudFactorPerDay: const [1, 1, 1],
                ).forecast(latitude: lat, longitude: lon, days: 3);
                final plan = planDay(s, groupByLocalDay(steps), day).plan;
                expect(plan.runs, isNotEmpty);
                for (final r in plan.runs) {
                  expect(
                    s.quietRange!.touches(
                      r.startUtc,
                      r.endUtc.add(timerSlackOf(r.appliance)),
                    ),
                    isFalse,
                    reason:
                        '$lat $az $month ${r.appliance.id} '
                        '${clockAt(r.startUtc)}–${clockAt(r.endUtc)}',
                  );
                }
              },
            );
          }
        }
      }
      usePlaceZone('Europe/Amsterdam');
    });
  });

  group('54/70 quiet hours keep the sun runs out too (coordinator)', () {
    Settings sleeper({int from = 9, int to = 16}) => Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.09,
      lon: 5.12,
      quietHours: true,
      quietFromHour: from,
      quietToHour: to,
    )..applianceIds = {for (final a in ApplianceId.values) a.id};

    Future<DayPlan> planOn(Settings s, DateTime day) async {
      usePlaceZone(s.tzName);
      return withClock(
        Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 6))),
        () async {
          final steps = await FakeWeatherSource(
            firstDayUtc: DateTime.utc(day.year, day.month, day.day - 1),
            cloudFactorPerDay: const [1, 1, 1],
          ).forecast(latitude: s.lat, longitude: s.lon, days: 3);
          return planDay(s, groupByLocalDay(steps), day).plan;
        },
      );
    }

    test('a night-shift worker (asleep 09–16): the best sun outside those '
        'hours, never a run in them', () async {
      final s = sleeper();
      for (final month in [4, 5, 6, 7, 8]) {
        final plan = await planOn(s, DateTime(2027, month, 15));
        expect(plan.windowStartUtc, isNotNull, reason: 'month $month');
        expect(plan.runs, isNotEmpty, reason: 'month $month');
        expect(
          s.quietRange!.touches(plan.windowStartUtc!, plan.windowEndUtc!),
          isFalse,
          reason:
              'window ${clockAt(plan.windowStartUtc!)}–'
              '${clockAt(plan.windowEndUtc!)}',
        );
        for (final r in plan.runs) {
          expect(
            s.quietRange!.touches(
              r.startUtc,
              r.endUtc.add(timerSlackOf(r.appliance)),
            ),
            isFalse,
            reason:
                '$month ${r.appliance.id} ${clockAt(r.startUtc)}–'
                '${clockAt(r.endUtc)}',
          );
        }
      }
    });

    test('when the sun only shines while they sleep: no run, said '
        'honestly, and the day still looks like its weather', () async {
      final s = sleeper(from: 8, to: 18);
      final plan = await planOn(s, DateTime(2027, 12, 15));
      expect(plan.runs, isEmpty);
      expect(plan.verdict, isNot(DayVerdict.weinigZon));
      expect(plan.windowStartUtc, isNotNull);
      // Every appliance gets the line "Vandaag geen zonnig moment over
      // voor: …" (and the price, where it counts).
      expect(plan.noRoomInSun.toSet(), s.applianceIds);
    });

    test(
      'without quiet hours, or at night only, the plan is as before',
      () async {
        for (final month in [3, 6, 9, 12]) {
          final day = DateTime(2027, month, 15);
          final none = await planOn(sleeper()..quietHours = false, day);
          final night = await planOn(sleeper(from: 22, to: 7), day);
          String key(DayPlan p) => [
            p.verdict,
            p.windowStartUtc,
            p.windowEndUtc,
            for (final r in p.runs) '${r.appliance.id}@${r.startUtc}',
          ].join(',');
          expect(key(night), key(none), reason: 'month $month');
        }
      },
    );

    test('through the pipeline: no message sends anyone to the machine '
        'while they sleep', () async {
      final start = DateTime(2028, 6, 5, 9, 0);
      final sc = Scenario(
        () => nlSun()
          ..quietHours = true
          ..quietFromHour = 9
          ..quietToHour = 16
          ..startNudge = true
          ..applianceIds = {for (final a in ApplianceId.values) a.id},
        (d) => d.day.isEven ? 0.95 : 0.6,
        start,
      );
      await sc.setUp();
      try {
        await sc.run(() async {
          await sc.install();
          final first = dateOf(start);
          final all = <Shown>[];
          for (var i = 0; i < 8; i++) {
            all.addAll(await sc.day(plus(first, i), open: i % 3 == 0));
          }
          expect(all, isNotEmpty);
          final q = (await Settings.load())!.quietRange!;
          for (final m in all) {
            // A start-moment message in the quiet hours never comes.
            if (m.payload?.kind == MessagePayload.startNudge) {
              expect(
                q.containsWall(placeTime(m.postedUtc)),
                isFalse,
                reason: m.title,
              );
            }
          }
          await sc.errorsOnlyOffline();
        });
        expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
      } finally {
        sc.tearDown();
      }
    });
  });
}
