// The first plan after an update: the messages a released build had set on
// the phone (test/fixtures/upgrade/messages_NN.json) are replaced, not doubled, and
// none goes missing.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'nep_meldingen.dart';

/// Later that evening: the evening message has come, the morning has not.
final _now = DateTime.utc(2026, 12, 28, 20, 40);

DateTime _utc(Object? wall) {
  final d = DateTime.parse(wall as String);
  return placeDateUtc(d.year, d.month, d.day, d.hour, d.minute);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() {
    debugForecastSource = null;
    resetForecastFetch();
    usePlaceZone(null);
  });

  final homes = {
    for (final build in const [92, 93])
      for (final e in ((jsonDecode(
              File('test/fixtures/upgrade/messages_$build.json')
                  .readAsStringSync()) as Map)['homes'] as Map)
          .entries)
        '$build ${e.key}': e.value as Map,
  };
  for (final MapEntry(key: name, value: h) in homes.entries) {
    test('$name: every message once, at its own time', () async {
      ensureTzLoaded();
      SharedPreferences.setMockInitialValues(
          (h['legacy'] as Map).cast<String, Object>());
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final prefs = SharedPreferencesAsync();
      for (final e in (h['async'] as Map).entries) {
        final k = e.key as String;
        await switch (e.value) {
          final String v => prefs.setString(k, v),
          final bool v => prefs.setBool(k, v),
          final int v => prefs.setInt(k, v),
          final double v => prefs.setDouble(k, v),
          final List v => prefs.setStringList(k, v.cast<String>()),
          _ => throw StateError('unknown value for $k'),
        };
      }
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      final phone = FakeNotificationStore()..install();
      final waiting = <int, DateTime>{};
      final came = <int>{};
      for (final p in (h['pending'] as Map).entries) {
        final id = int.parse(p.key as String);
        final at = DateTime.parse(p.value['_at'] as String);
        if (at.isAfter(_now)) {
          phone.pending[id] = Map.of(p.value as Map);
          waiting[id] = at;
        } else {
          phone.active[id] = Map.of(p.value as Map);
          came.add(id);
        }
      }
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/widget'), (_) async => null);
      resetForecastFetch();
      debugForecastSource = (_) => FakeWeatherSource(
          firstDayUtc: DateTime.utc(2026, 12, 26),
          cloudFactorPerDay: List.filled(8, 1.0));
      await withClock(Clock.fixed(_now), () async {
        final s = (await Settings.load())!;
        usePlaceZone(s.tzName);
        useLanguage(s.language);
        await Notifications.useTimeZone(s.tzName);
        await replanFromApp(s);
        final now = {
          for (final p in phone.pending.entries)
            p.key: _utc(p.value['scheduledDateTime']),
        };
        // What waited still comes, at the same moment.
        for (final at in waiting.values) {
          expect(now.values, contains(at));
        }
        // No two at one moment, nothing in the past.
        expect(now.values.toSet(), hasLength(now.length));
        expect(now.values, everyElement(predicate<DateTime>(_now.isBefore)));
        // One that came today is not shown or planned a second time.
        for (final id in came) {
          expect(phone.count('show', id), 0);
          if (now[id] case final at?) {
            expect(at.difference(_now).inHours, greaterThanOrEqualTo(12));
          }
        }
      });
    });
  }
}
