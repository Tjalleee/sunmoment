// Top 10, items 5, 7 and 8 (internal notes): the move
// to a new phone (data/phone_move.dart), shade on the roof (RoofShade in
// core/pv_system.dart) and the car in the cheap hours (core/ev_charge.dart).
import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';

import 'helpers_clock.dart';

Settings _utrecht() => Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);

/// A clear day's steps (Haurwitz, split by Erbs) on the roof's clock,
/// [minutes] long each.
List<WeatherStep> _clearDay(DateTime day, {int minutes = 60}) {
  final out = <WeatherStep>[];
  for (var m = 0; m < 24 * 60; m += minutes) {
    final start =
        placeToUtc(DateTime(day.year, day.month, day.day, m ~/ 60, m % 60));
    final mid = start.add(Duration(minutes: minutes ~/ 2));
    final sun = solarPosition(mid, 52.09, 5.12);
    final cosZ = cos(sun.zenithDeg * pi / 180);
    final ghi = !sun.isUp || cosZ <= 0.01 ? 0.0 : 1098 * cosZ * exp(-0.059 / cosZ);
    final split = erbsSplit(ghi, sun.zenithDeg);
    out.add(WeatherStep(
        startUtc: start,
        duration: Duration(minutes: minutes),
        ghi: ghi,
        dni: split.dni,
        dhi: split.dhi,
        temperatureC: 18,
        windMs: 3));
  }
  return out;
}

List<double> _power(PvSystem system, List<WeatherStep> steps) =>
    acPowerSeries(system, steps, 52.09, 5.12);

PvSystem _withShade(PvSystem p, RoofShade? shade) => PvSystem(
    planes: p.planes,
    calibration: p.calibration,
    inverterLimitKw: p.inverterLimitKw,
    plugInLimitKw: p.plugInLimitKw,
    systemEfficiency: p.systemEfficiency,
    shade: shade);

void main() {
  setUp(() => usePlaceZone(nlZone));

  group('shade on the roof', () {
    final june = DateTime(2026, 6, 21);

    test('no shade gives exactly the same yield as before', () {
      final s = _utrecht();
      expect(s.roofShade, isNull);
      expect(s.toPvSystem().shade, isNull);
      final steps = _clearDay(june);
      final plain = _power(s.toPvSystem(), steps);
      final empty =
          _power(_withShade(s.toPvSystem(), const RoofShade()), steps);
      expect(empty, plain);
      // No key in the JSON, no change to the roof's fingerprint.
      expect(s.toJson().containsKey('shade'), isFalse);
      expect(s.baselineFingerprint.contains('shade'), isFalse);
      expect(
          typicalYearKwh(
              _withShade(s.toPvSystem(), const RoofShade()), 52.09, 5.12),
          typicalYearKwh(s.toPvSystem(), 52.09, 5.12));
    });

    test('shaded hours give less, but not nothing (diffuse light stays)', () {
      final s = _utrecht()..shadeUntilMin = 11 * 60;
      final steps = _clearDay(june);
      final shaded = _power(s.toPvSystem(), steps);
      final plain = _power(_utrecht().toPvSystem(), steps);
      var lower = 0;
      for (var i = 0; i < steps.length; i++) {
        final h = placeTime(steps[i].startUtc).hour;
        if (h < 11 && plain[i] > 0.05) {
          // Early on a June morning the sun is behind a south roof: no
          // beam to block there.
          expect(shaded[i], lessThanOrEqualTo(plain[i]), reason: 'hour $h');
          expect(shaded[i], greaterThan(0), reason: 'hour $h');
          if (shaded[i] < plain[i]) lower++;
        } else {
          expect(shaded[i], plain[i], reason: 'hour $h');
        }
      }
      expect(lower, greaterThan(3));
      double sum(List<double> l) => l.fold(0.0, (a, b) => a + b);
      expect(sum(shaded), lessThan(sum(plain)));
    });

    test('evening shade and a step that is half in the shade', () {
      final s = _utrecht()..shadeFromMin = 16 * 60 + 30;
      final steps = _clearDay(june);
      final shaded = _power(s.toPvSystem(), steps);
      final plain = _power(_utrecht().toPvSystem(), steps);
      final at16 = steps.indexWhere((w) => placeTime(w.startUtc).hour == 16);
      final at17 = at16 + 1;
      // 16:00–17:00: half shaded, so between full sun and full shade.
      final full = _power(
          _withShade(_utrecht().toPvSystem(), const RoofShade(fromMin: 960)),
          steps);
      expect(shaded[at16], lessThan(plain[at16]));
      expect(shaded[at16], greaterThan(full[at16]));
      expect(shaded[at17], lessThan(plain[at17]));
    });

    test('a lower yield moves the expected year down', () {
      final s = _utrecht();
      final before = s.expectedYearlyKwh();
      s
        ..shadeUntilMin = 10 * 60
        ..shadeFromMin = 17 * 60;
      expect(s.expectedYearlyKwh(), lessThan(before));
      // A new yardstick: what was learned without the shade stops counting.
      expect(s.baselineFingerprint.contains('shade'), isTrue);
    });

    test('stored, read back, and nonsense ignored', () {
      final s = _utrecht()
        ..shadeUntilMin = 630
        ..shadeFromMin = 990;
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.shadeUntilMin, 630);
      expect(back.shadeFromMin, 990);
      final j = _utrecht().toJson()
        ..['shade'] = {'until': 'x', 'from': 5000};
      final bad = Settings.fromJson(j);
      expect(bad.shadeUntilMin, isNull);
      expect(bad.shadeFromMin, isNull);
    });
  });

  group('car in the cheap hours', () {
    // Tuesday 10 November 2026, NL "dubbeltarief": cheap 23:00–07:00.
    final tuesday = DateTime(2026, 11, 10);
    TariffSchedule nlDouble() => (_utrecht()
          ..contract = const Contract(
              kind: ContractKind.timeOfUse, preset: 'nl_dubbel'))
        .tariffSchedule!;
    DateTime at(int day, int hour, [int minute = 0]) =>
        placeToUtc(DateTime(2026, 11, day, hour, minute));

    test('without kWh: the whole cheap block until the car must be full',
        () {
      final now = at(10, 18);
      final ready = evReadyBy(now, 7);
      expect(ready, at(11, 7));
      final a = evCheapAdvice(
          slots: evTariffSlots(nlDouble(), now),
          nowUtc: now,
          readyByUtc: ready)!;
      expect(a.fromUtc, at(10, 23));
      expect(a.toUtc, at(11, 7));
      expect(a.tooShort, isFalse);
    });

    test('with kWh: a stretch as long as charging takes, from the start', () {
      final now = at(10, 18);
      // 30 kWh at 3 × 16 A (11 kW), 90 % of it in the battery: 3 h 15 min.
      final need = evChargeTime(30, evChargeKw(3, 16));
      expect(need, const Duration(hours: 3, minutes: 15));
      final a = evCheapAdvice(
          slots: evTariffSlots(nlDouble(), now),
          nowUtc: now,
          readyByUtc: evReadyBy(now, 7),
          need: need)!;
      expect(a.fromUtc, at(10, 23));
      expect(a.toUtc, at(11, 2, 15));
    });

    test('too little time: all the time that is left, said so', () {
      final now = at(11, 3);
      final a = evCheapAdvice(
          slots: evTariffSlots(nlDouble(), now),
          nowUtc: now,
          readyByUtc: at(11, 7),
          need: const Duration(hours: 8))!;
      expect(a.tooShort, isTrue);
      expect(a.fromUtc, at(11, 3));
      expect(a.toUtc, at(11, 7));
    });

    test('ready-by: the next morning that leaves enough time', () {
      // Within the hour the time of today stays (the advice says the
      // time is too short); only from 06:45 on the next morning.
      expect(evReadyBy(at(10, 6, 30), 7), at(10, 7));
      expect(evReadyBy(at(10, 6, 50), 7), at(11, 7));
      expect(evReadyBy(at(10, 1), 7), at(10, 7));
      // u1price (C17): the coming morning stays; the advice says the
      // time is too short.
      expect(evReadyBy(at(10, 1), 7),
          at(10, 7));
    });

    test('hourly prices: the cheapest hours, and no advice past the prices',
        () {
      final start = at(10, 0);
      final prices = [
        for (var h = 0; h < 48; h++)
          PriceHour(
              startUtc: start.add(Duration(hours: h)),
              endUtc: start.add(Duration(hours: h + 1)),
              // Cheapest at 02:00 and 03:00 the next night.
              mean: h == 26 || h == 27 ? 10 : 80 + h % 5,
              rank: PriceRank.normal),
      ];
      final now = at(10, 20);
      final a = evCheapAdvice(
          slots: prices,
          nowUtc: now,
          readyByUtc: at(11, 7),
          need: const Duration(hours: 2))!;
      expect(a.fromUtc, at(11, 2));
      expect(a.toUtc, at(11, 4));
      // Only today's prices: tonight's hours are not known yet.
      final today = prices.sublist(0, 24);
      expect(
          evCheapAdvice(slots: today, nowUtc: now, readyByUtc: at(11, 7)),
          isNull);
      expect(evNoAdviceReason(slots: today, nowUtc: now, readyByUtc: at(11, 7)),
          EvNoAdvice.noPricesYet);
    });

    test('one price all day: no time advice', () {
      final now = at(10, 18);
      final flat = [
        for (var h = 0; h < 48; h++)
          PriceHour(
              startUtc: at(10, 0).add(Duration(hours: h)),
              endUtc: at(10, 0).add(Duration(hours: h + 1)),
              mean: 50,
              rank: PriceRank.normal),
      ];
      expect(evCheapAdvice(slots: flat, nowUtc: now, readyByUtc: at(11, 7)),
          isNull);
      expect(evNoAdviceReason(slots: flat, nowUtc: now, readyByUtc: at(11, 7)),
          EvNoAdvice.flat);
      expect(tuesday.weekday, DateTime.tuesday);
    });

    test('the questions are stored, and old settings read as before', () {
      final s = _utrecht();
      expect(s.evReadyHour, 7);
      expect(s.evKwh, isNull);
      expect(s.toJson().containsKey('evReadyHour'), isFalse);
      expect(s.toJson().containsKey('evKwh'), isFalse);
      s
        ..evPhases = 1
        ..evReadyHour = 6
        ..evKwh = 20;
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.evReadyHour, 6);
      expect(back.evKwh, 20);
      final bad = Settings.fromJson(
          {...s.toJson(), 'evReadyHour': 40, 'evKwh': -3});
      expect(bad.evReadyHour, 23);
      expect(bad.evKwh, isNull);
    });
  });

  group('move to a new phone', () {
    late InMemorySharedPreferencesAsync store;
    void freshPhone([Map<String, Object> legacy = const {}]) {
      store = InMemorySharedPreferencesAsync.empty();
      SharedPreferencesAsyncPlatform.instance = store;
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues(legacy);
    }

    Settings oldSettings() => _utrecht()
      ..panels = 14
      ..shadeUntilMin = 600
      ..evPhases = 3
      ..evKwh = 30
      ..customAppliances.add(const CustomAppliance(
          id: 'eigen_1', name: 'Boiler kelder', watt: 2000, minutes: 90));

    Future<String> exportFromOldPhone() async {
      freshPhone({'settings_v1': jsonEncode(oldSettings().toJson())});
      final prefs = SharedPreferencesAsync();
      await SunLog.replaceWith(SunLog(
          ['2026-11-05|wasmachine', '2026-11-06|vaatwasser'],
          {'2026-11-05|wasmachine': '2026-11-05T11:00:00.000Z'},
          12.5,
          {'eigen_1@1a2b3c4d': 1.2},
          {'abcd': ['2026-11-05|wasdroger']},
          40));
      // A year of entered yields, as the log keeps (400 days).
      final first = DateTime(2025, 11, 6);
      final year = {
        for (var d = 0; d < 365; d++)
          isoDay(DateTime(first.year, first.month, first.day + d)): 8.25,
      };
      await prefs.setString('yield_log_v1',
          jsonEncode({'expected': year, 'actual': year}));
      await prefs.setString(
          'shift_log_v1', jsonEncode({'e': [], 'lk': 3.0, 'ln': 2}));
      await prefs.setString('boiler_klok_v1', 'electric|11|13|60');
      // Must never leave the phone in the file.
      await prefs.setString('household_v1', '{"secret":"SECRET-KEY-123"}');
      await prefs.setString('access_paid_v1', 'paid');
      return buildPhoneMoveFile(note: 'note');
    }

    test('round trip: settings and own log arrive, nothing secret leaves',
        () async {
      final text = await exportFromOldPhone();
      expect(text, isNot(contains('SECRET-KEY-123')));
      expect(text, isNot(contains('household_v1')));
      expect(text, isNot(contains('access_paid')));
      // Housemates' runs stay behind (they come back with the sync).
      expect(text, isNot(contains('wasdroger')));
      expect(text, isNot(contains('1a2b3c4d')));
      // Readable: pretty-printed, versioned.
      final j = jsonDecode(text) as Map<String, dynamic>;
      expect(j['format'], phoneMoveFormat);
      expect(j['version'], phoneMoveVersion);
      expect(text, contains('\n  "settings"'));
      // A year of data is far too much for one QR code (at most 2953
      // bytes, version 40 with the lowest error correction).
      expect(utf8.encode(text).length, greaterThan(2953));

      freshPhone();
      final data = readPhoneMoveFile(text);
      await applyPhoneMove(data);
      final s = (await Settings.load())!;
      expect(jsonEncode(s.toJson()), jsonEncode(oldSettings().toJson()));
      final log = await SunLog.load();
      expect(log.own, ['2026-11-05|wasmachine', '2026-11-06|vaatwasser']);
      expect(log.starts['2026-11-05|wasmachine'], '2026-11-05T11:00:00.000Z');
      expect(log.lifetimeKwh, 12.5);
      expect(log.lifetimeRuns, 40);
      expect(log.mates, isEmpty);
      final prefs = SharedPreferencesAsync();
      expect(
          (jsonDecode((await prefs.getString('yield_log_v1'))!)['expected']
              as Map)['2026-11-05'],
          8.25);
      expect(jsonDecode((await prefs.getString('shift_log_v1'))!)['ln'], 2);
      expect(await prefs.getString('boiler_klok_v1'), 'electric|11|13|60');
      expect(await prefs.getString('household_v1'), isNull);
    });

    test('bad files are refused before anything is written', () async {
      final good = jsonDecode(await exportFromOldPhone()) as Map<String, dynamic>;
      PhoneMoveError? err(String text) {
        try {
          readPhoneMoveFile(text);
          return null;
        } on PhoneMoveException catch (e) {
          return e.error;
        }
      }

      expect(err('not json {'), PhoneMoveError.notJson);
      expect(err('[1, 2]'), PhoneMoveError.notJson);
      expect(err(jsonEncode({'format': 'other', 'version': 1})),
          PhoneMoveError.notOurs);
      expect(err(jsonEncode({...good, 'version': 'one'})),
          PhoneMoveError.notOurs);
      expect(err(jsonEncode({...good, 'version': phoneMoveVersion + 1})),
          PhoneMoveError.newer);
      expect(err(jsonEncode({...good}..remove('settings'))),
          PhoneMoveError.damaged);
      expect(err(jsonEncode({...good, 'settings': {'lat': 'x'}})),
          PhoneMoveError.damaged);
      expect(err(jsonEncode({...good, 'sunLog': [1]})), PhoneMoveError.damaged);
      expect(
          err(jsonEncode({
            ...good,
            'yieldLog': {
              'expected': {'2026-11-05': 'veel'}
            }
          })),
          PhoneMoveError.damaged);
      expect(err(jsonEncode({...good, 'shiftLog': {'e': 'x'}})),
          PhoneMoveError.damaged);
      expect(err(' ' * (phoneMoveMaxBytes + 1)), PhoneMoveError.tooBig);
      // The good one still reads.
      expect(err(jsonEncode(good)), isNull);
    });

    test('file name', () {
      // P045-5: the phone's own date, as the backup files.
      final utc = DateTime.utc(2026, 11, 7, 23);
      final l = utc.toLocal();
      String two(int n) => n.toString().padLeft(2, '0');
      expect(phoneMoveFileName(utc),
          'sunmoment-${l.year}-${two(l.month)}-${two(l.day)}.json');
      // Group U: noon on the phone's own clock, so also east of UTC
      // (12:00 UTC is already the 8th in Auckland).
      expect(phoneMoveFileName(DateTime(2026, 11, 7, 12).toUtc()),
          'sunmoment-2026-11-07.json');
    });
  });
}
