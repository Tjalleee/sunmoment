// Review of the new logic of 7 November 2026: regression tests for the
// bugs found (car charging, winter card with shade, move to a new phone)
// and checks of the edge cases looked at (summer-time nights, another
// zone than the phone's).
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/error_log.dart';

import 'helpers_clock.dart';

Settings _utrecht() => Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);

/// Hourly prices from [fromUtc] for [hours] real hours: cheap from 23:00
/// to 07:00 on the town's clock, every day (also at the weekend).
List<PriceHour> _nights(DateTime fromUtc, int hours) => [
      for (var h = 0; h < hours; h++)
        () {
          final u = fromUtc.add(Duration(hours: h));
          final wall = placeFields(u).hour;
          final cheap = wall >= 23 || wall < 7;
          return PriceHour(
              startUtc: u,
              endUtc: u.add(const Duration(hours: 1)),
              mean: cheap ? 10 : 50,
              rank: cheap ? PriceRank.cheap : PriceRank.normal);
        }(),
    ];

TariffSchedule _nlDouble() => (_utrecht()
      ..contract =
          const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'))
    .tariffSchedule!;

void main() {
  tearDown(() => usePlaceZone(null));

  group('P021-0: slow charging with a capacity tariff', () {
    test('3 x 16 A, 30 kWh, cheap 22:00-07:00: the whole night, at most '
        '7 A', () {
      usePlaceZone('Europe/Brussels');
      final now = placeToUtc(DateTime(2026, 11, 10, 18));
      final ready = placeToUtc(DateTime(2026, 11, 11, 7));
      final slots = [
        for (var h = 0; h < 14; h++)
          () {
            final u = now.add(Duration(hours: h));
            final wall = placeFields(u).hour;
            final cheap = wall >= 22 || wall < 7;
            return PriceHour(
                startUtc: u,
                endUtc: u.add(const Duration(hours: 1)),
                mean: cheap ? 10 : 50,
                rank: cheap ? PriceRank.cheap : PriceRank.normal);
          }(),
      ];
      final fast = evCheapAdvice(
          slots: slots,
          nowUtc: now,
          readyByUtc: ready,
          need: evChargeTime(30, evChargeKw(3, 16)))!;
      // At full power: under three and a half hours (with the charging
      // loss), the first ones of the night.
      expect(fast.toUtc.difference(fast.fromUtc),
          lessThan(const Duration(hours: 3, minutes: 30)));
      final slow = evSlowCharge(
          slots: slots,
          nowUtc: now,
          readyByUtc: ready,
          kwh: 30,
          phases: 3,
          maxAmps: 16)!;
      expect(slow.window.fromUtc, placeToUtc(DateTime(2026, 11, 10, 22)));
      expect(slow.window.toUtc, ready);
      expect(slow.amps, lessThanOrEqualTo(7));
      // Still enough for the 30 kWh in that stretch.
      expect(evChargeKw(3, slow.amps) * 9, greaterThanOrEqualTo(30));
      // Already at the lowest current: nothing to gain.
      expect(
          evSlowCharge(
              slots: slots,
              nowUtc: now,
              readyByUtc: ready,
              kwh: 30,
              phases: 1,
              maxAmps: 6),
          isNull);
    });
  });

  group('car in the cheap hours', () {
    for (final zone in [nlZone, 'Pacific/Auckland']) {
      DateTime at(int y, int m, int d, int h) {
        usePlaceZone(zone);
        return placeToUtc(DateTime(y, m, d, h));
      }

      test('$zone: exactly as long as charging takes is not "too short"',
          () {
        usePlaceZone(zone);
        final now = at(2026, 11, 10, 23);
        final a = evCheapAdvice(
            slots: evTariffSlots(_nlDouble(), now),
            nowUtc: now,
            readyByUtc: at(2026, 11, 11, 7),
            need: const Duration(hours: 8))!;
        expect(a.fromUtc, now);
        expect(a.toUtc, at(2026, 11, 11, 7));
        expect(a.tooShort, isFalse);
      });
    }

    test('a slow charger and a large battery: advice, said too short, '
        'not "prices not yet" every day', () {
      usePlaceZone(nlZone);
      DateTime at(int d, int h) => placeToUtc(DateTime(2026, 11, d, h));
      // 60 kWh on one phase at 10 A: about 26 hours.
      final need = evChargeTime(60, evChargeKw(1, 10));
      expect(need, greaterThan(const Duration(hours: 24)));
      // Every hour of the day: hourly prices up to the end of the day
      // after (as after the afternoon publication) or of today (before:
      // from 7:00 tomorrow morning is not priced yet, rightly so).
      for (var h = 0; h < 24; h++) {
        final now = at(10, h);
        final ready = evReadyBy(now, 7);
        expect(ready.isAfter(now), isTrue);
        final slots = _nights(at(10, 0), h >= 14 ? 48 : 24);
        final a =
            evCheapAdvice(slots: slots, nowUtc: now, readyByUtc: ready, need: need);
        if (h < 7 || h >= 14) {
          expect(a, isNotNull, reason: 'at $h:00');
          expect(a!.tooShort, isTrue, reason: 'at $h:00');
          expect(a.toUtc, ready);
        }
      }
      // u1price (C17): the coming morning stays, also for a charge that
      // would fit a night: the advice says the time is too short.
      expect(evReadyBy(at(10, 1), 7),
          at(10, 7));
    });

    test('the night the clock goes back: 23:00–07:00 is nine hours', () {
      usePlaceZone(nlZone);
      DateTime at(int d, int h) => placeToUtc(DateTime(2026, 10, d, h));
      final now = at(24, 18);
      final ready = evReadyBy(now, 7);
      expect(ready, at(25, 7));
      expect(ready.difference(at(24, 23)), const Duration(hours: 9));
      final slots = _nights(at(24, 0), 60);
      final a = evCheapAdvice(
          slots: slots,
          nowUtc: now,
          readyByUtc: ready,
          need: const Duration(hours: 9))!;
      expect(a.fromUtc, at(24, 23));
      expect(a.toUtc, at(25, 7));
      expect(a.tooShort, isFalse);
      // Without kWh: the whole cheap block.
      final b = evCheapAdvice(
          slots: slots,
          nowUtc: now,
          readyByUtc: evReadyBy(now, 7))!;
      expect(b.fromUtc, at(24, 23));
      expect(b.toUtc, at(25, 7));
    });

    test('the night the clock goes forward: 23:00–07:00 is seven hours',
        () {
      usePlaceZone(nlZone);
      DateTime at(int d, int h) => placeToUtc(DateTime(2027, 3, d, h));
      final now = at(27, 23);
      final a = evCheapAdvice(
          slots: _nights(at(27, 0), 48),
          nowUtc: now,
          readyByUtc: at(28, 7),
          need: const Duration(hours: 8))!;
      // Less time than charging takes: all of it, said so.
      expect(a.tooShort, isTrue);
      expect(a.toUtc, at(28, 7));
      expect(a.fromUtc, now);
      expect(a.toUtc.difference(a.fromUtc), const Duration(hours: 7));
    });
  });

  test('winter card: shade on the roof is a new answer, not the kept one',
      () {
    usePlaceZone(nlZone);
    final s = _utrecht()
      ..panels = 10
      ..azimuthDeg = 180;
    final open = s.toPvSystem();
    final low = lowSunMonths(open, s.lat, s.lon, someoneHome: false);
    final shaded = PvSystem(
        planes: open.planes,
        calibration: open.calibration,
        inverterLimitKw: open.inverterLimitKw,
        plugInLimitKw: open.plugInLimitKw,
        systemEfficiency: open.systemEfficiency,
        // The sun blocked all day: only the rest of the sky.
        shade: const RoofShade(untilMin: 1439));
    final lowShaded = lowSunMonths(shaded, s.lat, s.lon, someoneHome: false);
    final peaksOpen = ordinaryDayPeakKw(open, s.lat, s.lon);
    final peaksShaded = ordinaryDayPeakKw(shaded, s.lat, s.lon);
    for (var m = 0; m < 12; m++) {
      expect(peaksShaded[m], lessThan(peaksOpen[m]));
    }
    expect(lowShaded.where((l) => l).length,
        greaterThan(low.where((l) => l).length));
  });

  test('move to a phone that has its own cheap-hour log: the file\'s, only',
      () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({});
    final prefs = SharedPreferencesAsync();
    // The new phone was used a little before the move.
    await prefs.setString(
        'shift_log_v1', jsonEncode({'e': [], 'lk': 9.0, 'ln': 7}));
    // A file from a phone that never logged a cheap-hour run.
    final text = phoneMoveText(
        note: 'note',
        createdUtc: DateTime.utc(2026, 11, 7),
        settings: _utrecht().toJson());
    await applyPhoneMove(readPhoneMoveFile(text));
    final log = await ShiftLog.load();
    expect(log.lifeCount, 0);
    expect(log.lifeKwh, 0);
    expect(log.entries, isEmpty);
  });

  test('a broken stored log or setup: only the kind of error is logged, '
      'never a piece of its text (the town)', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // A broken text that names the town early, where a FormatException
    // quotes it.
    const town = 'Zwartewaterland';
    const broken = '{"placeName":"$town","lat":52.6,"lon":'; // cut off
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({'settings_v1': broken});
    final prefs = SharedPreferencesAsync();
    await prefs.setString('sun_log_v2', broken);
    await prefs.setString('shift_log_v1', broken);
    await Settings.load();
    await SunLog.load();
    await ShiftLog.load();
    // The shift log logs without waiting.
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final errors = await recentErrors();
    expect(errors.where((e) => e.contains('.parse')), isNotEmpty);
    for (final e in errors) {
      expect(e, isNot(contains('Zwarte')), reason: e);
      expect(e, isNot(contains('placeName')), reason: e);
    }
  });
}
