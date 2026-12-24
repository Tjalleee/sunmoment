// Review review of 14 December 2026, second round: the input checks built
// after the first round (Review-033, 035/036, 037, 039-041, 091/092, 096).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/dk_grid.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/sync/household.dart';

WeatherStep _step(DateTime startUtc,
        {Duration duration = const Duration(hours: 1), double ghi = 300}) =>
    WeatherStep(
      startUtc: startUtc,
      duration: duration,
      ghi: ghi,
      dni: 100,
      dhi: 100,
      temperatureC: 15,
      windMs: 2,
    );

void main() {
  group('Review-035/036: the best stretch never crosses a gap', () {
    test('two hours either side of a hole are not one stretch', () {
      final steps = [
        _step(DateTime.utc(2026, 7, 1, 10)),
        _step(DateTime.utc(2026, 7, 1, 11)),
        // 12 and 13 missing.
        _step(DateTime.utc(2026, 7, 1, 14)),
        _step(DateTime.utc(2026, 7, 1, 15)),
      ];
      final b = bestBlock(steps, [1, 5, 5, 1])!;
      // 11 + 14 would give 10 kWh, but they are not two hours in a row.
      expect(b.kwh, closeTo(6, 1e-9));
      expect(b.startUtc, DateTime.utc(2026, 7, 1, 10));
    });

    test('a step of another length is not part of a stretch', () {
      final steps = [
        _step(DateTime.utc(2026, 7, 1, 10)),
        _step(DateTime.utc(2026, 7, 1, 11),
            duration: const Duration(minutes: 30)),
        _step(DateTime.utc(2026, 7, 1, 12)),
      ];
      // Both two-step windows hold the half hour: no stretch at all.
      expect(bestBlock(steps, [4, 4, 1]), isNull);
    });
  });

  group('Review-033: a day with a hole is not a whole day', () {
    final day = DateTime(2026, 10, 23);
    List<WeatherStep> hours(bool Function(int h) keep) => [
          for (var h = 0; h < 24; h++)
            if (keep(h)) _step(DateTime(2026, 10, 23, h).toUtc()),
        ];
    test('whole day: covered', () {
      expect(coversDaylight(hours((_) => true), day), isTrue);
    });
    test('the middle of the day missing: not covered', () {
      expect(coversDaylight(hours((h) => h < 11 || h > 14), day), isFalse);
    });
    test('a hole in the night does not matter', () {
      expect(coversDaylight(hours((h) => h < 2 || h > 4), day), isTrue);
    });
  });

  group('Review-037: the unit of a price file', () {
    String de({String? unit}) => jsonEncode({
          'v': 1,
          'zone': 'DE',
          'day': '2026-12-08',
          'start': '2026-12-07T23:00:00Z',
          'step': 60,
          'unit': ?unit,
          'p': List.filled(24, 80),
          'src': 'test',
        });
    test('EUR/MWh or none: read', () {
      expect(DayPrices.parse(de(unit: 'EUR/MWh')).prices, hasLength(24));
      expect(DayPrices.parse(de()).prices, hasLength(24));
    });
    test('another unit: refused', () {
      expect(() => DayPrices.parse(de(unit: 'AUD/MWh')),
          throwsFormatException);
      expect(() => DayPrices.parse(de(unit: 'EUR/kWh')),
          throwsFormatException);
    });
  });

  group('Review-039/040/041: grid tariff periods and prices', () {
    final body = File('test/fixtures/prijs_net_5790000705689_2026-11-03.json')
        .readAsStringSync();
    Map<String, dynamic> j() => jsonDecode(body) as Map<String, dynamic>;
    String changed(void Function(Map<String, dynamic>) change) {
      final m = j();
      change(m);
      return jsonEncode(m);
    }

    List<dynamic> periods(Map<String, dynamic> m) => m['periods'] as List;

    test('the mirror file reads', () {
      expect(GridTariff.parse(body).periods, hasLength(2));
    });
    test('a day that does not exist: refused', () {
      expect(
          () => GridTariff.parse(
              changed((m) => periods(m)[1]['to'] = '2027-02-30')),
          throwsFormatException);
    });
    test('from after to: refused', () {
      expect(
          () => GridTariff.parse(
              changed((m) => periods(m)[1]['from'] = '2027-01-03')),
          throwsFormatException);
    });
    test('overlapping periods: refused', () {
      expect(
          () => GridTariff.parse(
              changed((m) => periods(m)[1]['from'] = '2026-12-01')),
          throwsFormatException);
    });
    test('a price no company charges: refused', () {
      expect(
          () => GridTariff.parse(changed((m) => periods(m)[0]['p'][3] = 120)),
          throwsFormatException);
      expect(
          () => GridTariff.parse(changed((m) => periods(m)[0]['p'][3] = -9)),
          throwsFormatException);
    });
  });

  group('Review-091/092: the first hour of a world pack', () {
    final run = DateTime.utc(2026, 11, 9, 0);
    Map<String, dynamic> cell(String first) => {
          'run': run.toIso8601String(),
          'first': first,
          'b': List<num>.filled(120, 100),
          'd': List<num>.filled(120, 50),
          't': List<num>.filled(120, 8),
        };
    final now = run.add(const Duration(hours: 2));
    test('a whole UTC hour: read', () {
      expect(
          cellStepsRun(cell('2026-11-09T00:00:00Z'), 52.1, 5.1, nowUtc: now)
              .steps,
          isNotEmpty);
      expect(
          cellStepsRun(cell('2026-11-09T00:00:00+00:00'), 52.1, 5.1,
                  nowUtc: now)
              .steps,
          isNotEmpty);
    });
    test('with minutes, or without a UTC mark: refused', () {
      expect(
          () => cellStepsRun(cell('2026-11-09T00:30:00Z'), 52.1, 5.1,
              nowUtc: now),
          throwsA(isA<WeatherUnavailable>()));
      expect(
          () => cellStepsRun(cell('2026-11-09T00:00:00'), 52.1, 5.1,
              nowUtc: now),
          throwsA(isA<WeatherUnavailable>()));
    });
  });

  group('Review-096: a stored forecast with an impossible hour', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });
    ForecastCache cache(double ghi) => ForecastCache(
          fetchedUtc: DateTime.utc(2026, 7, 1, 6),
          lat: 52,
          lon: 5,
          steps: [
            for (var h = 0; h < 24; h++)
              _step(DateTime.utc(2026, 7, 1, h), ghi: h == 12 ? ghi : 200),
          ],
        );
    test('sound copy: read back', () async {
      await cache(600).save();
      expect((await ForecastCache.load())?.steps, hasLength(24));
    });
    test('negative sunlight in one hour: no copy', () async {
      await cache(-50).save();
      expect(await ForecastCache.load(), isNull);
    });
  });

  group('Review-082: one damaged leave entry', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });
    test('is skipped; the sound ones stay', () async {
      final a = 'a' * 32, b = 'b' * 32, c = 'c' * 32;
      await SharedPreferencesAsync().setString(
          'household_leave_v1',
          jsonEncode([
            {'id': a, 'device': b, 'token': 't1'},
            'not an entry',
            {'id': a, 'device': 7, 'token': 't2'},
            {'id': 'short', 'device': c, 'token': 't3'},
            {'id': c, 'device': a, 'token': 't4', 'note': 'n'},
          ]));
      final list = await Household.pendingLeaves();
      expect(list.map((p) => p.token), ['t1', 't4']);
      expect(list.last.note, 'n');
    });
    test('unreadable text: empty, not a crash', () async {
      await SharedPreferencesAsync().setString('household_leave_v1', '{x');
      expect(await Household.pendingLeaves(), isEmpty);
    });
  });

  group('Review-042: an own appliance id from a file', () {
    Map<String, Object?> j(String id) =>
        {'id': id, 'name': 'Boiler', 'watt': 2000, 'minutes': 60};
    test('the form the app gives: read', () {
      expect(CustomAppliance.fromJson(j('eigen_12'))?.id, 'eigen_12');
    });
    test('separators, letters or no number: dropped', () {
      for (final id in ['eigen_1|x', 'eigen_1:2', 'eigen_x', 'eigen_',
          'eigen_1@1a2b3c4d', 'eigen_1234567']) {
        expect(CustomAppliance.fromJson(j(id)), isNull, reason: id);
      }
    });
  });

  group('Review-046: the stored list of houses', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });
    test('odd ids and a second copy are left out; names cleaned', () async {
      await SharedPreferencesAsync().setString(
          Houses.listKey,
          jsonEncode({
            'list': [
              {'id': '1', 'name': 'Thuis\u202e'},
              {'id': '1', 'name': 'Dubbel'},
              {'id': 'x|y', 'name': 'Raar'},
              {'id': '2', 'name': 'Zomerhuis'},
            ],
            'active': '1',
            'next': 3,
          }));
      final h = await Houses.load();
      expect(h.list.map((x) => x.id), ['1', '2']);
      expect(h.list.first.name, 'Thuis');
    });
  });
}
