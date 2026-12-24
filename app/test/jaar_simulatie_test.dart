// Logic cycle 3, round 1 (16 November 2026), angle B: a whole year of
// days, one after the other, through the real morning pipeline
// (runMorningPipeline: fetch, plan, messages, widget), for four homes:
//
//   NL   panels, dynamic contract (no hourly file in NL: the plan is sun)
//   DE   no panels, hourly prices
//   DK   panels, home battery, hourly prices with the grid company's tariff
//   AU   panels facing north, Sydney (southern hemisphere, world weather)
//
// The weather and the prices are made up per date (the same date always
// gives the same sky and prices, so a forecast agrees with the one of the
// day before). The phone is a small fake: it keeps what is planned,
// delivers it when its time has come, and the "user" taps "Aangezet" on
// some mornings and opens the app on some days. The year runs over 1
// January 2028, 29 February 2028 and both clock changes.
//
// What must hold every day (internal notes):
// - nothing throws, nothing lands in the error log but expected offline
//   lines;
// - at most two messages reach the phone per day, and never two morning
//   messages about the same day;
// - nothing after the trial without a purchase; after the purchase the
//   app stays unlocked;
// - what is kept does not grow without end (every stored key compared
//   between day 120 and the last day);
// - the savings only go up, and the kWh per year add up to the total.
//
// Run alone (about a minute per home):
//   cd app && TZ=Europe/Amsterdam flutter test test/jaar_simulatie_test.dart
// SIM_DAYS=60 shortens the year for a quick look; SIM_START=2028-04-20
// starts elsewhere.
//
// GROUP-R (angle 176): tagged "slow" (dart_test.yaml). Measured on 17
// November 2026: 695 s of the suite's 2540 s of test work, of which the
// home with the battery takes 515 s (its two years; the home battery's
// plan costs most on long sunny days). Nothing was cut: every day and
// every check still runs in a full run.
@Tags(['slow'])
library;

import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math';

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
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/l10n/language.dart';
import 'package:timezone/timezone.dart' as tz;

/// One home of the simulation.
class SimHome {
  final String name;
  final Settings Function() settings;

  /// The day (counted from the start) the user buys; null: never.
  final int? buyOnDay;
  const SimHome(this.name, this.settings, {this.buyOnDay = 25});
}

Settings _nl() => Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.09,
      lon: 5.12,
      dynamicContract: true,
    )
      ..morningNotification = true
      ..eveningNotification = true
      ..notifyHour = 7
      ..notifyMinute = 30;

Settings _de() => Settings(
      language: AppLanguage.de,
      country: Country.de,
      placeName: 'Köln',
      lat: 50.94,
      lon: 6.96,
      hasPanels: false,
      dynamicContract: true,
      cheapNowNotification: true,
    )
      ..morningNotification = true
      ..notifyHour = 8
      ..notifyMinute = 0;

Settings _dk() => Settings(
      language: AppLanguage.da,
      country: Country.dk,
      placeName: 'Aarhus',
      lat: 56.16,
      lon: 10.2,
      dynamicContract: true,
      battery: BatteryKind.home,
      homeBatteryKwh: 10,
      dkGridId: '5790000000000',
      dkGridName: 'Net A',
      dkGridZone: 'DK1',
      cheapNowNotification: true,
    )
      ..morningNotification = true
      ..eveningNotification = true
      ..notifyHour = 7
      ..notifyMinute = 0;

Settings _au() => Settings(
      language: AppLanguage.en,
      country: Country.world,
      placeName: 'Sydney',
      placeCc: 'AU',
      placeTz: 'Australia/Sydney',
      lat: -33.87,
      lon: 151.21,
      azimuthDeg: 0,
    )
      ..morningNotification = true
      ..notifyHour = 7
      ..notifyMinute = 0;

final homes = [
  SimHome('NL panels, dynamic contract', _nl),
  SimHome('DE no panels, hourly prices', _de),
  SimHome('DK battery, grid tariff', _dk, buyOnDay: 40),
  SimHome('AU Sydney, southern hemisphere', _au),
];

/// A made-up but steady number in [0, 1) for a date and a salt.
double _noise(DateTime d, int salt) {
  var h = (d.year * 10007 + d.month * 373 + d.day * 31 + salt) & 0x7fffffff;
  h = (h ^ (h >> 13)) * 0x5bd1e995 & 0x7fffffff;
  h ^= h >> 15;
  return (h % 10000) / 10000;
}

/// The sky per date: mostly sunny in summer, grey weeks in winter.
double cloudOn(DateTime utcDay, double lat) {
  final doy = utcDay.difference(DateTime.utc(utcDay.year)).inDays;
  final summer = cos((doy - 172) / 365 * 2 * pi) * (lat >= 0 ? 1 : -1);
  final base = 0.55 + 0.25 * summer;
  return (base + (_noise(utcDay, 1) - 0.5) * 0.9).clamp(0.08, 1.0);
}

/// The forecast the "network" gives: kOutlookDays + 1 days from yesterday
/// (UTC), each date its own steady sky.
class SimWeather implements WeatherSource {
  @override
  String get attribution => 'Sim';

  @override
  Future<List<WeatherStep>> forecast(
      {required double latitude,
      required double longitude,
      int days = 2}) async {
    final now = utcNow();
    final first = DateTime.utc(now.year, now.month, now.day - 1);
    final clouds = [
      for (var d = 0; d < days + 1; d++)
        cloudOn(DateTime.utc(first.year, first.month, first.day + d), latitude)
    ];
    final temps = [
      for (var d = 0; d < days + 1; d++)
        12 + 10 * cos((first.month - 7) / 12 * 2 * pi) * (latitude >= 0 ? 1 : -1)
    ];
    return FakeWeatherSource(
            firstDayUtc: first,
            cloudFactorPerDay: clouds,
            tempPerDay: temps.map((t) => t.toDouble()).toList())
        .forecast(latitude: latitude, longitude: longitude, days: days + 1);
  }
}

/// The price mirror: a file per zone and market day (CET), 23, 24 or 25
/// hours; sunny spring and summer days dip under 0 around noon.
http.Response priceFile(Uri url) {
  final parts = url.pathSegments;
  // prijs/v1/net/<id>.json: the grid company's tariff.
  if (parts.length == 4 && parts[2] == 'net') {
    final id = parts[3].replaceAll('.json', '');
    return http.Response(
        jsonEncode({
          'v': 1,
          'id': id,
          'name': 'Net A',
          'periods': [
            {
              'from': '2026-01-01',
              'to': '2030-01-01',
              'p': [
                for (var h = 0; h < 24; h++)
                  h >= 17 && h < 21 ? 1.2 : (h < 6 ? 0.15 : 0.4)
              ],
            }
          ],
        }),
        200);
  }
  if (parts.length != 4) return http.Response('', 404);
  final zone = parts[2];
  final day = DateTime.parse(parts[3].replaceAll('.json', ''));
  // Not yet published: tomorrow's file before 13:00 CET.
  final cet = tz.getLocation('Europe/Brussels');
  final nowCet = tz.TZDateTime.from(utcNow(), cet);
  final publishedAt = tz.TZDateTime(cet, day.year, day.month, day.day - 1, 13);
  if (nowCet.isBefore(publishedAt)) return http.Response('', 404);
  final start = tz.TZDateTime(cet, day.year, day.month, day.day);
  final end = tz.TZDateTime(cet, day.year, day.month, day.day + 1);
  final hours = end.difference(start).inHours;
  final sunny = cloudOn(DateTime.utc(day.year, day.month, day.day), 52);
  final p = <double>[];
  for (var i = 0; i < hours; i++) {
    final h = tz.TZDateTime.from(start.add(Duration(hours: i)), cet).hour;
    var v = 90 + 40 * sin((h - 12) / 24 * 2 * pi).abs();
    if (h >= 17 && h <= 20) v += 80;
    if (h >= 11 && h <= 15) v -= 120 * sunny;
    v += (_noise(day, h) - 0.5) * 20;
    p.add(double.parse(v.toStringAsFixed(2)));
  }
  return http.Response(
      jsonEncode({
        'v': 1,
        'zone': zone,
        'day': parts[3].replaceAll('.json', ''),
        'start': start.toUtc().toIso8601String(),
        'step': 60,
        'p': p,
      }),
      200);
}

/// The phone: what waits, what was delivered (per wall day of the roof).
class SimPhone {
  final pending = <int, Map<Object?, Object?>>{};
  final delivered = <String, List<int>>{};
  final morningDays = <String, int>{};

  Future<Object?> handle(MethodCall call) async {
    final a = call.arguments;
    switch (call.method) {
      case 'initialize':
        return true;
      case 'zonedSchedule':
        pending[(a as Map)['id'] as int] = Map.of(a);
      case 'cancel':
        final id = a is Map ? a['id'] as int : a as int;
        pending.remove(id);
      case 'cancelAll':
        pending.clear();
      case 'pendingNotificationRequests':
        return [
          for (final e in pending.entries)
            {
              'id': e.key,
              'title': e.value['title'],
              'body': e.value['body'],
              'payload': e.value['payload'],
            }
        ];
      case 'getActiveNotifications':
        return [];
      case 'getNotificationAppLaunchDetails':
        return null;
    }
    return null;
  }

  static DateTime whenOf(Map<Object?, Object?> a) =>
      DateTime.parse(a['scheduledDateTimeISO8601'] as String).toUtc();

  /// Delivers what is due by now; returns the payloads of the morning
  /// messages (ids 1 and the ones set ahead) that came.
  List<MessagePayload> deliverDue(List<String> problems,
      {required int notifyMinuteOfDay}) {
    final now = utcNow();
    final out = <MessagePayload>[];
    for (final id in pending.keys.toList()..sort()) {
      final a = pending[id]!;
      if (whenOf(a).isAfter(now)) continue;
      pending.remove(id);
      // The quiet ongoing line (M7; N6 swaps it at the start) is silent
      // and low importance: not a message (ids 100 up to ongoingIdEnd, ongoingIdOf).
      if (id >= 100 && id < ongoingIdEnd) continue;
      final at = whenOf(a);
      // A message whose moment is long gone: Android delivers it when it
      // can, but the app should not have left one hours late.
      final day = isoDay(placeTime(at));
      (delivered[day] ??= []).add(id);
      final p = MessagePayload.decode(a['payload'] as String?);
      // "Nu goedkoop" (4) and the low price (8) are choices of their own
      // next to the morning message (Settings → Meldingen), on its
      // channel; they are not a second morning message.
      if (p != null && p.kind == MessagePayload.morning && id != 4 && id != 8) {
        final n = morningDays[p.day] = (morningDays[p.day] ?? 0) + 1;
        if (n > 1) problems.add('$day: a second morning message about ${p.day} (id $id)');
        out.add(p);
        // A clock change must never move the morning by an hour.
        final w = placeTime(at);
        final off = w.hour * 60 + w.minute - notifyMinuteOfDay;
        if (off.abs() == 60) {
          problems.add('$day: morning message at ${w.hour}:${w.minute} (id $id)');
        }
      }
    }
    return out;
  }
}

/// All that is kept, key → length of its stored text.
Future<Map<String, int>> storedSizes() async {
  final out = <String, int>{};
  final all = await SharedPreferencesAsync().getAll();
  for (final e in all.entries) {
    out['async:${e.key}'] = jsonEncode(e.value).length;
  }
  final legacy = await SharedPreferences.getInstance();
  await legacy.reload();
  for (final k in legacy.getKeys()) {
    out['legacy:$k'] = jsonEncode(legacy.get(k)).length;
  }
  return out;
}

/// Kept on purpose for longer than the 120 days before the comparison,
/// with a fixed end: the most they may hold.
const knownCaps = {
  // 400 days of expected and entered kWh ('yyyy-mm-dd': 12.34).
  'async:yield_log_v1': 401 * 2 * 22,
};

int get simDays =>
    int.tryParse(Platform.environment['SIM_DAYS'] ?? '') ?? 400;

/// The start: 10 November 2027, so the year crosses New Year 2028, the
/// leap day, both clock changes and comes back into the next winter.
final simStartWall =
    DateTime.tryParse(Platform.environment['SIM_START'] ?? '') ??
        DateTime(2027, 11, 10);

Future<List<String>> simulate(SimHome home,
    {void Function(Settings s)? choose, void Function(String)? log}) async {
  final problems = <String>[];
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  SharedPreferences.setMockInitialValues({});
  TestWidgetsFlutterBinding.ensureInitialized();
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  final phone = SimPhone();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      phone.handle);
  messenger.setMockMethodCallHandler(
      const MethodChannel('app.sunmoment/widget'), (_) async => null);
  resetForecastFetch();
  debugForecastSource = (_) => SimWeather();
  final oldUrl = priceFilesUrl;
  final oldClient = priceHttpClient;
  priceFilesUrl = 'https://prices.invalid';
  priceHttpClient = () => MockClient((r) async => priceFile(r.url));
  final s0 = home.settings();
  usePlaceZone(s0.tzName);
  await Notifications.useTimeZone(s0.tzName);
  var now = placeToUtc(simStartWall.add(const Duration(hours: 9)));
  try {
    await withClock(Clock(() => now), () async {
      // The user went through the introduction this morning.
      final s = home.settings();
      choose?.call(s);
      if (!phoneInPlaceZone()) s.notifyAbroadOffsetMin = phoneOffsetMin();
      await s.save();
      await Access.startTrialIfNeeded(settings: s);
      await NudgeLog.opened(placeNow());
      var lastSaved = 0.0;
      var bought = false;
      Map<String, int>? sizesEarly;
      final rnd = Random(7);
      for (var d = 0; d < simDays; d++) {
        final day = DateTime(
            simStartWall.year, simStartWall.month, simStartWall.day + d);
        Future<void> at(int h, int m) async {
          final t = placeToUtc(DateTime(day.year, day.month, day.day, h, m));
          // Step through the time in between, delivering on the way.
          if (t.isAfter(now)) now = t;
        }

        // "Meld toch, op de tijd thuis": a phone outside the roof's zone
        // (the test machine's clock) follows its offset, as a user would.
        Future<void> keepAbroad() async {
          if (phoneInPlaceZone()) return;
          final cur = (await Settings.load())!;
          if (cur.notifyAbroadOffsetMin != phoneOffsetMin()) {
            cur.notifyAbroadOffsetMin = phoneOffsetMin();
            await cur.save();
          }
        }

        Future<void> deliver() async {
          final cur = (await Settings.load())!;
          for (final p in phone.deliverDue(problems,
              notifyMinuteOfDay: cur.notifyHour * 60 + cur.notifyMinute)) {
            // The user taps "Aangezet" on about half of the mornings.
            if (p.runs.isNotEmpty && rnd.nextDouble() < 0.5) {
              try {
                await handleRunAction(p, p.runs.first,
                    syncTimeout: const Duration(milliseconds: 10));
              } catch (e, st) {
                problems.add('${isoDay(day)}: tap threw $e\n$st');
              }
            }
          }
        }

        for (final (h, m, open) in [
          (0, 20, false),
          (5, 10, false),
          (9, 0, d % 3 == 0),
          (13, 30, false),
          (16, 0, d % 5 == 1),
          (19, 30, false),
          (22, 40, false),
        ]) {
          await at(h, m);
          await deliver();
          await keepAbroad();
          if (open) {
            await NudgeLog.opened(placeNow());
            await NudgeLog.clearQuiet();
          }
          try {
            await runMorningPipeline(background: !open);
          } catch (e, st) {
            problems.add('${isoDay(day)} $h:$m: pipeline threw $e\n$st');
          }
        }
        await at(23, 59);
        await deliver();

        // The budget: at most two messages on the phone a day.
        final got = phone.delivered[isoDay(day)] ?? const [];
        if (got.length > 2) {
          problems.add('${isoDay(day)}: ${got.length} messages $got');
        }

        // Trial and purchase.
        final s = (await Settings.load())!;
        final access = await Access.load(settings: s);
        if (home.buyOnDay != null && d == home.buyOnDay) {
          await Access.setPurchased(true);
          bought = true;
        }
        if (bought && !(await Access.load(settings: s)).unlocked(utcNow())) {
          problems.add('${isoDay(day)}: locked after the purchase');
        }
        if (!access.unlocked(utcNow()) && got.isNotEmpty) {
          problems.add('${isoDay(day)}: messages $got while locked');
        }

        // Savings only go up; the years add up to the total.
        final sun = await SunLog.load();
        final kwhOf = s.planContext().sunRunKwh;
        final total = sun.lifetimeSavedOr(kwhOf);
        if (total + 1e-9 < lastSaved) {
          problems.add('${isoDay(day)}: savings went down $lastSaved → $total');
        }
        lastSaved = total;
        final years = sun.lifetimeSavedByYear(kwhOf, todayYear: day.year);
        final sum = years.values.fold<double>(0, (a, v) => a + v);
        if ((sum - total).abs() > 1e-6) {
          problems.add('${isoDay(day)}: years $years ≠ total $total');
        }
        if (d == 120) sizesEarly = await storedSizes();
        if (problems.length > 40) break;
      }
      // Nothing kept grows without end.
      final late = await storedSizes();
      final early = sizesEarly ?? const <String, int>{};
      for (final e in late.entries) {
        final before = early[e.key] ?? 0;
        // The yield log keeps 400 days by design (data/yield_log.dart).
        final cap = knownCaps[e.key];
        if (cap != null ? e.value > cap : e.value > 4000 && e.value > before * 1.6) {
          problems.add('grows: ${e.key} $before → ${e.value}');
        }
      }
      final total = late.values.fold<int>(0, (a, v) => a + v);
      log?.call('${home.name}: ${late.length} keys, $total chars; '
          'saved ${lastSaved.toStringAsFixed(1)} kWh; '
          '${phone.delivered.values.fold<int>(0, (a, l) => a + l.length)} '
          'messages on ${phone.delivered.length} days; ids '
          '${phone.delivered.values.expand((l) => l).toSet()}');
      final errors = await recentErrors();
      for (final e in errors) {
        if (!e.contains('fetch') && !e.contains('bg.prices')) {
          problems.add('error log: $e');
        }
      }
    });
  } finally {
    debugForecastSource = null;
    priceFilesUrl = oldUrl;
    priceHttpClient = oldClient;
    resetForecastFetch();
  }
  return problems;
}

void main() {
  for (final home in homes) {
    test('a year: ${home.name}', () async {
      final problems = await simulate(home, log: print);
      expect(problems, isEmpty, reason: problems.take(15).join('\n'));
    }, timeout: const Timeout(Duration(minutes: 30)));
  }

  // Every switch on, and every message the switches add chosen: the
  // Sunday message, the low price (the exchange under 0, and with the own
  // formula a limit), the start moment.
  for (final (home, choose) in <(SimHome, void Function(Settings))>[
    (
      homes[2],
      (s) => s
        ..weekMessage = true
        ..priceAlert = true
        ..startNudge = true
    ),
    (
      homes[1],
      (s) => s
        ..priceAlert = true
        ..eveningNotification = true
    ),
    (homes[0], (s) => s..weekMessage = true..startNudge = true),
  ]) {
    test('a year with every switch on: ${home.name}', () async {
      final keep = _flags();
      _setAllFlags(true);
      try {
        final problems = await simulate(home, choose: choose, log: print);
        expect(problems, isEmpty, reason: problems.take(15).join('\n'));
      } finally {
        _restoreFlags(keep);
      }
    }, timeout: const Timeout(Duration(minutes: 30)));
  }
}

List<bool> _flags() => [
      housesEnabled,
      dayShareEnabled,
      tipCardEnabled,
      skyCardNoPanelsEnabled,
      batteryAskEnabled,
      factsEnabled,
      weekMessageEnabled,
      yesterdayOnTodayEnabled,
      rulesScreenEnabled,
      phoneRegionEnabled,
      ruleRevocationsEnabled,
      measuredSavingsEnabled,
      recordDayEnabled,
      priceAlertEnabled,
      monthMessageEnabled,
      newLookEnabled,
      deviceRefindEnabled,
      batteryPairEnabled,
      huaweiBatteryCheckEnabled,
      eveningBatteryEnabled,
      runOngoingEnabled,
      whenShortcutEnabled,
      startNudgeSkipEnabled,
    ];

void _setAllFlags(bool on) {
  housesEnabled = on;
  dayShareEnabled = on;
  tipCardEnabled = on;
  skyCardNoPanelsEnabled = on;
  batteryAskEnabled = on;
  factsEnabled = on;
  weekMessageEnabled = on;
  yesterdayOnTodayEnabled = on;
  rulesScreenEnabled = on;
  phoneRegionEnabled = on;
  ruleRevocationsEnabled = on;
  measuredSavingsEnabled = on;
  recordDayEnabled = on;
  priceAlertEnabled = on;
  monthMessageEnabled = on;
  newLookEnabled = on;
  deviceRefindEnabled = on;
  batteryPairEnabled = on;
  huaweiBatteryCheckEnabled = on;
  eveningBatteryEnabled = on;
  runOngoingEnabled = on;
  whenShortcutEnabled = on;
  startNudgeSkipEnabled = on;
}

void _restoreFlags(List<bool> v) {
  var i = 0;
  housesEnabled = v[i++];
  dayShareEnabled = v[i++];
  tipCardEnabled = v[i++];
  skyCardNoPanelsEnabled = v[i++];
  batteryAskEnabled = v[i++];
  factsEnabled = v[i++];
  weekMessageEnabled = v[i++];
  yesterdayOnTodayEnabled = v[i++];
  rulesScreenEnabled = v[i++];
  phoneRegionEnabled = v[i++];
  ruleRevocationsEnabled = v[i++];
  measuredSavingsEnabled = v[i++];
  recordDayEnabled = v[i++];
  priceAlertEnabled = v[i++];
  monthMessageEnabled = v[i++];
  newLookEnabled = v[i++];
  deviceRefindEnabled = v[i++];
  batteryPairEnabled = v[i++];
  huaweiBatteryCheckEnabled = v[i++];
  eveningBatteryEnabled = v[i++];
  runOngoingEnabled = v[i++];
  whenShortcutEnabled = v[i++];
  startNudgeSkipEnabled = v[i++];
}
