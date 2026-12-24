// Review 6, §25.2 (r6-f): how many "usable days" did a roof of 10 panels
// have between 15 December and 15 February? Counted with the app's own
// planner and the app's own rule for a usable day ([canHelpOn]: a plan
// with a sunny slot and at least one run, not "weinig zon"), on the
// weather of past winters. Not part of the test suite (it lives in tool/
// and needs downloaded data); the result is in
// internal notes.
//
// Data: hourly radiation of past winters from the Open-Meteo Historical
// Weather API (ERA5 reanalysis, CC BY 4.0), one file per town per winter:
//
//   curl "https://archive-api.open-meteo.com/v1/archive?latitude=52.09&longitude=5.12\
//     &start_date=2024-12-14&end_date=2025-02-16&hourly=shortwave_radiation,\
//     direct_normal_irradiance,diffuse_radiation,temperature_2m,wind_speed_10m\
//     &wind_speed_unit=ms&timezone=UTC" -o utrecht-2024.json
//
// (also hamburg-<year>.json at 53.55, 9.99 and kopenhagen-<year>.json at
// 55.68, 12.57). Then:
//
//   WINTERS=/path/to/files TZ=Europe/Amsterdam flutter test tool/bruikbare_dagen_test.dart
//
// A value in the file is the mean of the hour BEFORE its time stamp, so a
// step starts an hour earlier. The plan is made at 05:30 on the town's
// clock, when the morning task runs.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/common.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';

const _towns = {
  'utrecht': (Country.nl, 'Utrecht', 52.09, 5.12, 'Europe/Amsterdam'),
  'hamburg': (Country.de, 'Hamburg', 53.55, 9.99, 'Europe/Berlin'),
  'kopenhagen': (Country.dk, 'København', 55.68, 12.57, 'Europe/Copenhagen'),
};

void main() {
  final dir = Platform.environment['WINTERS'];
  test('usable days, 15 December to 15 February', () async {
    if (dir == null) {
      markTestSkipped('Set WINTERS to the folder with the downloaded files.');
      return;
    }
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final lines = <String>[];
    for (final t in _towns.entries) {
      final (country, name, lat, lon, zone) = t.value;
      usePlaceZone(zone);
      final s = Settings(
          country: country,
          placeName: name,
          lat: lat,
          lon: lon,
          placeTz: zone,
          panels: 10);
      for (final f in Directory(dir).listSync().whereType<File>().toList()
        ..sort((a, b) => a.path.compareTo(b.path))) {
        final m = RegExp('${t.key}-(\\d{4})\\.json\$').firstMatch(f.path);
        if (m == null) continue;
        final year = int.parse(m.group(1)!);
        final h = (jsonDecode(f.readAsStringSync()) as Map)['hourly'] as Map;
        final times = (h['time'] as List).cast<String>();
        double v(String k, int i) => ((h[k] as List)[i] as num?)?.toDouble() ?? 0;
        final steps = [
          for (var i = 0; i < times.length; i++)
            WeatherStep(
              startUtc: DateTime.parse('${times[i]}:00Z')
                  .subtract(const Duration(hours: 1)),
              duration: const Duration(hours: 1),
              ghi: v('shortwave_radiation', i),
              dni: v('direct_normal_irradiance', i),
              dhi: v('diffuse_radiation', i),
              temperatureC: v('temperature_2m', i),
              windMs: v('wind_speed_10m', i),
            ),
        ];
        final byDay = groupByLocalDay(steps);
        var usable = 0, sunny = 0, mixed = 0, days = 0, first60 = 0;
        int? day14;
        final perWeek = <int>[];
        var week = 0;
        for (var d = DateTime(year, 12, 15);
            !d.isAfter(DateTime(year + 1, 2, 15));
            d = DateTime(d.year, d.month, d.day + 1)) {
          final plan = withClock(
              Clock.fixed(placeToUtc(DateTime(d.year, d.month, d.day, 5, 30))),
              () => planFor(s, byDay, d));
          expect(plan, isNotNull, reason: '$name $d: no data');
          final ok = canHelpOn(sunPlan: plan, day: d);
          days++;
          if (ok) {
            usable++;
            week++;
            if (usable == 14) day14 = days;
            if (days <= 60) first60++;
            if (plan!.verdict.name == 'zonnig') sunny++;
            if (plan.verdict.name == 'wisselend') mixed++;
          }
          if (days % 7 == 0) {
            perWeek.add(week);
            week = 0;
          }
        }
        lines.add('$name $year-${(year + 1) % 100}: $usable of $days days '
            'usable (zonnig $sunny, wisselend $mixed); in the first 60 days '
            '$first60; the 14th usable day is day ${day14 ?? '-'}; per week '
            '${perWeek.join(' ')}');
      }
    }
    usePlaceZone(null);
    // ignore: avoid_print
    print(lines.join('\n'));
    final out = Platform.environment['OUT'];
    if (out != null) File(out).writeAsStringSync('${lines.join('\n')}\n');
  });
}
