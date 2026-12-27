// What people already have on their phone, read by this version: some
// fifteen homes stored by the released builds themselves
// (tool/upgrade_homes_gen.dart), with what those builds read from them.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/measure_log.dart';
import 'package:sunmoment/data/migrations.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/shared_settings.dart';

const _builds = [92, 93];

/// The first start of the new version: the evening after the fixtures.
final _now = DateTime.utc(2026, 12, 25, 18);

final _files = {
  for (final b in _builds)
    b: (jsonDecode(File('test/fixtures/upgrade/homes_$b.json')
        .readAsStringSync()) as Map)['homes'] as Map,
};

Future<void> _install(Map h) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues(
      (h['legacy'] as Map).cast<String, Object>());
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  // ignore: invalid_use_of_visible_for_testing_member
  FlutterSecureStorage.setMockInitialValues(
      (h['secure'] as Map).cast<String, String>());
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
}

/// main.dart's steps before the first screen.
Future<Settings> _start() async {
  await wipeSecretsOnFreshInstall();
  await Houses.finishSwitch();
  await finishPhoneMove();
  final s = (await Settings.load())!;
  usePlaceZone(s.tzName);
  await runAppMigrationsAtStart(s, unreadable: false);
  await Access.startTrialIfNeeded(settings: s);
  return s;
}

Future<Map<String, Object?>> _says(Settings s) async {
  final t = s.tariffSchedule;
  final a = await Access.load(settings: s);
  final sun = await SunLog.load();
  final shift = await ShiftLog.load();
  await MeasureLog.reloadFromStore();
  final measured = await MeasureLog.own();
  return {
    'bands': {
      for (final d in [
        DateTime(2026, 12, 30), DateTime(2027, 1, 2),
        DateTime(2027, 4, 14), DateTime(2027, 6, 6),
      ])
        isoDay(d): t == null
            ? null
            : [
                for (var h = 0; h < 24; h++)
                  t.bandAt(DateTime(d.year, d.month, d.day, h, 30)).name,
              ],
    },
    'price': s.boilerBandPriceAt == null
        ? null
        : [
            for (var h = 0; h < 24; h++)
              s.boilerBandPriceAt!(DateTime(2026, 12, 30, h, 30)),
          ],
    'trialStart': a.trialStartUtc?.toIso8601String(),
    'usableDays': a.usableDays.length,
    'purchased': a.purchased,
    'runs': sun.own.length,
    'lifetimeKwh': sun.lifetimeKwhOr((_) => 0.8),
    'shift': [for (final e in shift.entries) '${e.day} ${e.id} ${e.money}'],
    'yieldDays': (await YieldLog.load()).actual.length,
    'measuredDays': measured.days.length,
    'house': (await Household.load())?.id,
    'houses': [for (final h in (await Houses.load()).list) h.name],
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final b in _builds) {
    for (final name in _files[b]!.keys.cast<String>()) {
      test('build $b, $name: everything is still there and means the same',
          () async {
        final h = _files[b]![name] as Map;
        await _install(h);
        await withClock(Clock.fixed(_now), () async {
          final s = await _start();
          final prefs = SharedPreferencesAsync();
          expect((await prefs.getKeys()).where((k) => k.contains('corrupt')),
              isEmpty);
          expect(await Settings.resetField(), isNull);
          final old = jsonDecode(h['legacy']['settings_v1'] as String) as Map;
          final now = jsonDecode(jsonEncode(s.toJson())) as Map;
          final differ = {
            for (final k in {...old.keys, ...now.keys})
              if (jsonEncode(old[k]) != jsonEncode(now[k]))
                k: '${jsonEncode(old[k])} -> ${jsonEncode(now[k])}',
          };
          // From 1.0.35 (93) on the state of a Brazilian town is known; an
          // older build's home gets it at the first start.
          expect(differ.keys.toSet().difference({'placeAdm'}), isEmpty,
              reason: '$differ');
          expect(differ, hasLength(name == 'br_open' && b < 93 ? 1 : 0));
          final says = await _says(s);
          final was = jsonDecode(jsonEncode(h['says'])) as Map;
          if (name == 'us_arizona') {
            // Read from the tariff again: cheaper still on winter weekdays
            // from ten to three. Its price is not typed yet; the off-peak
            // price stands for it, so no sum loses its amount.
            for (var i = 10; i < 15; i++) {
              was['bands']['2026-12-30'][i] = 'low';
            }
          }
          expect(says, was);

          // A housemate's phone that updates did not change anything.
          final before = sharedDataOf(jsonDecode(jsonEncode({
            'sv': 1,
            'data': {
              for (final k in kSharedSettingsKeys)
                if (old[k] != null) k: old[k],
            },
          })))!;
          final after = sharedDataOf(jsonDecode(jsonEncode(
              sharedSettingsOf(s))))!;
          expect(SharedSettingsStore.changesBetween(before, after), isEmpty,
              reason: 'the housemate is told of a change nobody made');
          // Saved again: the same bytes.
          await s.save();
          expect(
              jsonDecode((await SharedPreferences.getInstance())
                  .getString('settings_v1')!),
              now);
        });
      });
    }
  }

  test('two homes: what was measured before the update is still there after '
      'looking at the other home', () async {
    final homes = _files[92]!;
    final h = jsonDecode(jsonEncode(homes['nl_twee_huizen'])) as Map;
    final measured = homes['nl_twee_kanten']['async']['measure_bins_v1'];
    expect(measured, isA<String>());
    h['async']['measure_bins_v1'] = measured;
    await _install(h);
    await withClock(Clock.fixed(_now), () async {
      await _start();
      final [home, caravan] = (await Houses.load()).list;
      Future<String?> bins() =>
          SharedPreferencesAsync().getString('measure_bins_v1');
      await Houses.switchTo(caravan.id);
      expect((await Settings.load())!.placeName, 'Den Helder');
      expect(await bins(), isNot(measured));
      await Houses.switchTo(home.id);
      expect(await bins(), measured);
      expect((await _says((await Settings.load())!))['runs'], 3);
    });
  });
}
