// "Leren van je omvormer" (data/device_yield.dart, core/panel_counter.dart):
// a day's yield from a linked device's lifetime counter, only when it
// really is the whole day of all the panels.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/common.dart' show frozenYardstick;
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/panel_counter.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/solar_position.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart' show priceFilesUrl;
import 'package:sunmoment/data/device_yield.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/settings_registry.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/ui/settings/place_group.dart';

DeviceConfig dev(DeviceProtocol p, [String host = '192.168.1.5']) =>
    DeviceConfig(
        protocol: p, host: host, label: p.brand, addedAt: '2027-05-01');

Settings home([DeviceProtocol p = DeviceProtocol.froniusSolarApi]) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10)
  ..devices = DevicesConfig([dev(p)])
  ..learnFromDevice = true;

/// Day [n] of the test: 'yyyy-mm-dd', from 1 May 2027.
String d(int n) => isoDay(DateTime(2027, 5, 1 + n));

PanelRound round(double kwh,
        {DeviceProtocol p = DeviceProtocol.froniusSolarApi,
        bool total = false,
        double step = 1,
        DateTime? at}) =>
    PanelRound(at ?? DateTime.utc(2027, 5, 1, 22), [
      (
        code: p.code,
        total: total,
        counter: PanelCounter(kwh * 1000, stepWh: step)
      )
    ]);

YieldLog fresh(Settings s, {int days = 60, double kwh = 20}) {
  final log = YieldLog(baselineK: 1, baselineFor: s.baselineFingerprint);
  for (var n = 0; n < days; n++) {
    log.expected[d(n)] = log.shown[d(n)] = kwh;
  }
  return log;
}

/// Evenings 0, 1, 2 …: day n gives [made][n - 1].
void run(YieldLog log, Settings s, List<double> made,
    {double start = 5000, int from = 0, double step = 1}) {
  var c = start;
  applyPanelRound(log, s, d(from), round(c, step: step), held: false);
  for (final (i, k) in made.indexed) {
    c += k;
    applyPanelRound(log, s, d(from + i + 1), round(c, step: step), held: false);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    deviceYieldEnabled = true;
    deviceLinkOn = true;
  });
  tearDown(() => deviceYieldEnabled = kDeviceYield);

  group('a day', () {
    test('the sun decides which day is over', () {
      // Utrecht, 21 June 2027: sunset near 22:00 on the clock (20:00 UTC).
      const lat = 52.1, lon = 5.1;
      String? at(int day, int h, [int m = 0]) =>
          dayDoneAt(DateTime.utc(2027, 6, day, h, m), lat, lon);
      expect(at(21, 12), isNull);
      expect(at(21, 18), isNull, reason: '20:00 on the clock: still sun');
      expect(at(21, 20, 30), '2027-06-21');
      expect(at(21, 23), '2027-06-21', reason: '01:00 on the clock');
      expect(at(22, 2), '2027-06-21', reason: 'before sunrise: yesterday');
      expect(at(22, 8), isNull, reason: 'late in the morning: too late');
    });

    test('what lies outside is under 2 % of a clear day, on any roof', () {
      for (final (lat, month) in [(52.1, 6), (52.1, 3), (60.0, 6), (37.0, 6)]) {
        for (final az in [90.0, 180.0, 270.0]) {
          for (final tilt in [15.0, 35.0, 90.0]) {
            final s = home()
              ..lat = lat
              ..azimuthDeg = az
              ..tiltDeg = tilt;
            final pv = s.toPvSystem();
            final steps = typicalDaySteps(
                lat, 5.1, DateTime.utc(2027, month, 21),
                hours: 24);
            final kw = acPowerSeries(pv, steps, lat, 5.1);
            var all = 0.0, low = 0.0;
            for (final (i, w) in steps.indexed) {
              for (var m = 0; m < 60; m += 5) {
                final sun = solarPosition(
                    w.startUtc.add(Duration(minutes: m)), lat, 5.1);
                if (!sun.isUp) continue;
                all += kw[i];
                if (sun.elevationDeg < kSunDoneDeg) low += kw[i];
              }
            }
            // The hour's mean stands in for its lowest minutes: too high.
            expect(low / all, lessThan(0.02),
                reason: '$lat, month $month, $az°, $tilt°');
          }
        }
      }
    });

    test('both nights of a clock change count as one day each', () {
      const lat = 52.1, lon = 5.1;
      // 28 March 2027 and 31 October 2027, evening before and after.
      for (final (y, m, day) in [(2027, 3, 28), (2027, 10, 31)]) {
        String? eve(int back) =>
            dayDoneAt(DateTime.utc(y, m, day - back, 21), lat, lon);
        expect(eve(0), isoDay(DateTime(y, m, day)));
        expect(dayBefore(eve(0)!), eve(1));
      }
    });

    test('evening to evening is the day; an evening missed is no day', () {
      final s = home(), log = fresh(s);
      run(log, s, [18, 21]);
      expect(log.measured, {d(1): 18, d(2): 21});
      // Evening 3 missed: neither day 3 nor day 4.
      applyPanelRound(log, s, d(4), round(5080), held: false);
      expect(log.measured.keys, [d(1), d(2)]);
      applyPanelRound(log, s, d(5), round(5099), held: false);
      expect(log.measured[d(5)], 19);
      expect(log.counters.length, lessThanOrEqualTo(3));
    });

    test('read twice the same evening: the last of the day, one day', () {
      final s = home(), log = fresh(s);
      run(log, s, [18]);
      applyPanelRound(log, s, d(1), round(5018.05), held: false);
      expect(log.measured, {d(1): 18.05});
      applyPanelRound(log, s, d(2), round(5038.05), held: false);
      expect(log.measured[d(2)], 20, reason: 'nothing counted twice');
    });
  });

  group('no day when in doubt', () {
    test('the counter goes on at night: a battery behind the inverter', () {
      final s = home(), log = fresh(s);
      run(log, s, [18]);
      applyPanelRound(log, s, d(1), round(5020), held: false);
      expect(log.measured, isEmpty);
      applyPanelRound(log, s, d(2), round(5040), held: false);
      expect(log.measured, isEmpty, reason: 'nor the day after it');
    });

    test('the counter starts again, or another inverter', () {
      for (final next in [3.0, 900.0, 60000.0]) {
        final s = home(), log = fresh(s);
        run(log, s, [18, 20, 19, 21, 20, 18]);
        expect(log.measuredProven, isTrue);
        applyPanelRound(log, s, d(7), round(next), held: false);
        expect(log.measured.containsKey(d(7)), isFalse, reason: '$next');
        expect(log.measuredProven, isFalse);
        expect(log.yieldOf(d(3)), 19, reason: 'what was proved stays');
      }
    });

    test('a counter of one day, or in the wrong unit', () {
      // 18 kWh today, 20 tomorrow: a day counter, never a lifetime.
      final s = home(), log = fresh(s);
      applyPanelRound(log, s, d(0), round(2), held: false);
      applyPanelRound(log, s, d(1), round(20), held: false);
      expect(log.measured, isEmpty);
      // kWh read as MWh and as Wh.
      for (final f in [1000.0, 0.001]) {
        final log = fresh(s);
        run(log, s, [for (var i = 0; i < 12; i++) 18 * f], start: 5000 * f);
        expect(log.yieldDays, isEmpty, reason: '×$f');
        expect(learnedYieldFactor(log, today: DateTime(2027, 5, 20), ratedKw: 3),
            isNull);
      }
    });

    test('the same number every evening is no day without sun', () {
      final s = home(), log = fresh(s);
      run(log, s, [0, 0, 0]);
      expect(log.measured, isEmpty);
    });

    test('a counter in too coarse steps', () {
      final s = home(), log = fresh(s, kwh: 5);
      run(log, s, [5, 5], step: 1000);
      expect(log.measured, isEmpty);
      final fine = fresh(s, kwh: 5);
      run(fine, s, [5, 5], step: 100);
      expect(fine.measured.length, 2);
    });

    test('one of two devices missing, or another set of devices', () {
      final s = home(), log = fresh(s);
      PanelRound two(double a, double b) => PanelRound(DateTime.utc(2027), [
            (code: 'a', total: false, counter: PanelCounter(a * 1000)),
            (code: 'b', total: false, counter: PanelCounter(b * 1000)),
          ]);
      applyPanelRound(log, s, d(0), two(5000, 3000), held: false);
      applyPanelRound(log, s, d(1), two(5010, 3009), held: false);
      expect(log.measured, {d(1): 19});
      applyPanelRound(
          log,
          s,
          d(2),
          PanelRound(DateTime.utc(2027), [
            (code: 'a', total: false, counter: const PanelCounter(5020000)),
          ]),
          held: false);
      expect(log.measured.containsKey(d(2)), isFalse);
    });

    test('a device that counts the whole system counts alone', () {
      final s = home();
      PanelRound both(double all, double one) => PanelRound(DateTime.utc(2027), [
            (code: 'ha', total: true, counter: PanelCounter(all * 1000)),
            (code: 'one', total: false, counter: PanelCounter(one * 1000)),
          ]);
      final log = fresh(s);
      applyPanelRound(log, s, d(0), both(5000, 3000), held: false);
      applyPanelRound(log, s, d(1), both(5020, 3012), held: false);
      expect(log.measured, {d(1): 20});
      // The inverter gave more than "the whole": it does not know them all.
      applyPanelRound(log, s, d(2), both(5030, 3026), held: false);
      expect(log.measured.containsKey(d(2)), isFalse);
    });

    test('what one round must bring', () {
      final s = home();
      final at = DateTime.utc(2027, 5, 20, 21);
      PanelRound r(PanelCounter c,
              {bool complete = true, bool battery = false, bool dark = false}) =>
          PanelRound(at, [(code: 'x', total: false, counter: c)],
              complete: complete, battery: battery, nightPower: dark);
      const c = PanelCounter(5000000);
      const day = '2027-05-20';
      expect(panelRoundCounts(s, r(c), day), isTrue);
      expect(panelRoundCounts(s, r(c, complete: false), day), isFalse);
      expect(panelRoundCounts(s, r(c, dark: true), day), isFalse);
      // A battery behind the same inverter: only a counter at the panels.
      expect(panelRoundCounts(s, r(c, battery: true), day), isFalse);
      const atPanels = PanelCounter(5000000, atPanels: true);
      expect(panelRoundCounts(s, r(atPanels, battery: true), day), isTrue);
      s.battery = BatteryKind.home;
      expect(panelRoundCounts(s, r(c), day), isFalse);
      s.battery = BatteryKind.none;
      // The gateway heard its inverters for the last time at 15:00.
      final old = PanelCounter(5000000, at: DateTime.utc(2027, 5, 20, 13));
      expect(panelRoundCounts(s, r(old), day), isFalse);
      final dusk = PanelCounter(5000000, at: DateTime.utc(2027, 5, 20, 19));
      expect(panelRoundCounts(s, r(dusk), day), isTrue);
      // Heard the evening before, still answering now.
      final before = PanelCounter(5000000, at: DateTime.utc(2027, 5, 19, 20));
      expect(panelRoundCounts(s, r(before), day), isFalse);
    });

    test('devices that do not all answer, or without a counter', () {
      final now = DateTime.utc(2027, 5, 20, 21);
      const place = (52.1, 5.1);
      final f = dev(DeviceProtocol.froniusSolarApi),
          p1 = dev(DeviceProtocol.youless, '192.168.1.6'),
          bat = dev(DeviceProtocol.solakonOne, '192.168.1.7'),
          ha = dev(DeviceProtocol.homeAssistant, '192.168.1.8');
      final good = LiveReading(
          at: now, source: 'Fronius', pvW: 0, counter: const PanelCounter(5e6));
      final meter = LiveReading(at: now, source: 'YouLess', gridW: 300);
      PanelRound of(Map<DeviceConfig, LiveReading?> m) => LiveService.panelRound(
          [...m.keys],
          {for (final e in m.entries) e.key.linkKey: ?e.value},
          now,
          place);
      expect(of({f: good, p1: meter}).complete, isTrue);
      expect(of({f: good, p1: null}).complete, isTrue,
          reason: 'a meter does not make sun');
      expect(of({f: good, bat: null}).complete, isFalse);
      final b = of({
        f: good,
        bat: LiveReading(at: now, source: 'Solakon', batteryW: 200, pvW: 0)
      });
      expect((b.complete, b.battery), (false, true));
      // Its own inverter without a counter, but Home Assistant has them all.
      final none = LiveReading(at: now, source: 'Fronius', pvW: 0);
      expect(of({f: none}).complete, isFalse);
      final all = of({
        f: none,
        ha: LiveReading(
            at: now,
            source: 'Home Assistant',
            pvW: 0,
            counter: const PanelCounter(5e6, atPanels: true))
      });
      expect(all.complete, isTrue);
      expect(all.counters.single.total, isTrue);
      // 300 W "of sun" in the dark.
      final night = LiveService.panelRound(
          [f],
          {
            f.linkKey: LiveReading(
                at: now,
                source: 'Fronius',
                pvW: 300,
                counter: const PanelCounter(5e6))
          },
          DateTime.utc(2027, 5, 20, 23),
          place);
      expect(night.nightPower, isTrue);
    });
  });

  group('held back is not a weak sun', () {
    test('seen held back, a limit in the inverter, a feed-in limit', () async {
      final s = home();
      Future<double?> second(Settings s,
          {double? limitW, bool heldByDay = false}) async {
        await YieldLog().save();
        await fresh(s).save();
        PanelRound r(int day, double kwh) =>
            PanelRound(DateTime.utc(2027, 5, day, 21), [
              (
                code: 'opendtu',
                total: false,
                counter: PanelCounter(kwh * 1000, limitW: limitW)
              )
            ]);
        await recordPanelRound(s, r(2, 5000));
        if (heldByDay) {
          await recordPanelRound(
              s,
              PanelRound(DateTime.utc(2027, 5, 3, 11),
                  [(code: 'opendtu', total: false, counter: const PanelCounter(5e6))],
                  heldBack: true));
        }
        await recordPanelRound(s, r(3, 5012));
        // The evening of a held day still starts the next one.
        await recordPanelRound(s, r(4, 5030));
        final log = await YieldLog.load();
        if (limitW == null) expect(log.measured['2027-05-04'], 18);
        return log.measured['2027-05-03'];
      }

      expect(await second(s), 12);
      expect(await second(s, heldByDay: true), isNull);
      expect(await second(s, limitW: 1500), isNull);
      expect(await second(s, limitW: 6000), 12);
      // 2.5 kW: over half the roof, so typed days would count; here not.
      final limit = home()..exportLimitW = 2500;
      expect(limit.yieldThrottled, isFalse);
      await fresh(limit).save();
      for (final (i, k) in [5000.0, 5012.0].indexed) {
        await recordPanelRound(limit,
            round(k, at: DateTime.utc(2027, 5, 2 + i, 21)));
      }
      expect((await YieldLog.load()).measured, isEmpty);
    });

    test('a balcony set at its own 800 W is expected so, and learns', () {
      final s = home()
        ..plugInSolar = true
        ..panels = 2;
      expect(deviceYieldOffered(s), isTrue);
    });

    test('a balcony set beside a roof: which one is measured? not offered', () {
      final s = home()..addPlugInPart();
      expect(s.hasPlugInParts, isTrue);
      expect(deviceYieldOffered(s), isFalse);
      s.roofParts = null;
      expect(deviceYieldOffered(s), isTrue);
      s.offGrid = const OffGrid();
      expect(deviceYieldOffered(s), isFalse, reason: 'off grid');
      s.offGrid = null;
      s.exportLimitW = 0;
      expect(deviceYieldOffered(s), isFalse, reason: 'no feeding in');
    });

    test('an hour with sun at a price of nothing, or prices not known', () {
      List<PriceHour> day(double Function(int h) price) => [
            for (var h = 0; h < 24; h++)
              PriceHour(
                  startUtc: DateTime.utc(2027, 5, 20, h),
                  endUtc: DateTime.utc(2027, 5, 20, h + 1),
                  mean: price(h),
                  rank: PriceRank.normal)
          ];
      expect(sunAtNoPrice(day((h) => 50), 52.1, 5.1), isFalse);
      expect(sunAtNoPrice(day((h) => h == 12 ? -3 : 50), 52.1, 5.1), isTrue);
      expect(sunAtNoPrice(day((h) => h == 12 ? 0 : 50), 52.1, 5.1), isTrue);
      expect(sunAtNoPrice(day((h) => h == 1 ? -3 : 50), 52.1, 5.1), isFalse,
          reason: 'at night nothing is held back');
      expect(sunAtNoPrice(const [], 52.1, 5.1), isTrue);
    });

    test('an hourly contract without prices on this phone: no day', () async {
      final s = home()
        ..country = Country.de
        ..lat = 50.94
        ..lon = 6.96
        ..dynamicContract = true;
      final files = priceFilesUrl;
      priceFilesUrl = 'https://prices.invalid';
      addTearDown(() => priceFilesUrl = files);
      expect(deviceYieldOn(s), isTrue);
      await fresh(s).save();
      for (final (i, k) in [5000.0, 5012.0].indexed) {
        await recordPanelRound(
            s, round(k, at: DateTime.utc(2027, 5, 2 + i, 21)));
      }
      expect((await YieldLog.load()).measured, isEmpty);
      // The Netherlands has no hourly prices here: not offered at all.
      expect(deviceYieldOffered(home()..dynamicContract = true), isFalse);
    });
  });

  group('typed and measured', () {
    test('a typed yield wins and both stay apart in storage', () async {
      final s = home(), log = fresh(s);
      run(log, s, [16, 16, 16, 16, 16, 16]);
      log.actual[d(2)] = 11;
      await log.save();
      final back = await YieldLog.load();
      expect(back.yieldOf(d(2)), 11);
      expect(back.measured[d(2)], 16);
      expect(back.yieldOf(d(3)), 16);
      back.actual.remove(d(2));
      expect(back.yieldOf(d(2)), 16, reason: 'typed one gone: measured again');
      expect(back.counters, isNotEmpty);
      back.forgetMeasured();
      expect(back.yieldDays, isEmpty);
    });

    test('five days first show that all the panels are measured', () {
      final s = home(), log = fresh(s);
      run(log, s, [17, 17, 17, 17]);
      expect(log.yieldDays, isEmpty);
      expect(deviceYieldStatus(log, s, DateTime(2027, 5, 7)),
          (state: DeviceYieldState.proving, days: 4));
      expect(updateYieldFactor(s, log, DateTime(2027, 5, 6)), isFalse);
      run(log, s, [17, 17, 17, 17, 17]);
      expect(log.yieldDays.length, 5);
      expect(deviceYieldStatus(log, s, DateTime(2027, 5, 7)).state,
          DeviceYieldState.learning);
      expect(updateYieldFactor(s, log, DateTime(2027, 5, 6)), isTrue);
      expect(s.yieldFactor, inInclusiveRange(0.85, 0.93));
    });

    test('a device on half the panels teaches nothing, and says so', () {
      final s = home(), log = fresh(s);
      run(log, s, [for (var i = 0; i < 20; i++) 10]);
      expect(log.measured.length, 20);
      expect(log.yieldDays, isEmpty);
      expect(updateYieldFactor(s, log, DateTime(2027, 5, 22)), isFalse);
      expect(watchdogStatus(log, today: DateTime(2027, 5, 22)).state,
          WatchdogState.unknown);
      expect(deviceYieldStatus(log, s, DateTime(2027, 5, 22)).state,
          DeviceYieldState.mismatch);
    });
  });

  test('a roof that loses 30 %: the watchdog says it, learning or not', () {
    final s = home(), log = fresh(s);
    DateTime day(int n) => DateTime(2027, 5, 1 + n);
    final ratedKw = s.toPvSystem().ratedAcKw;
    // Twenty healthy days, then thirty at 70 %.
    run(log, s, [
      for (var i = 0; i < 20; i++) 20,
      for (var i = 0; i < 30; i++) 14,
    ]);
    WatchdogState state(int n) {
      final past = YieldLog(
          baselineK: 1,
          baselineFor: log.baselineFor,
          expected: {...log.expected},
          measured: {
            for (final e in log.measured.entries)
              if (e.key.compareTo(d(n)) < 0) e.key: e.value
          },
          measuredFor: log.measuredFor);
      return watchdogStatus(past, today: day(n), ratedKw: ratedKw).state;
    }

    expect(state(21), WatchdogState.healthy);
    expect(state(33), WatchdogState.slightlyLow);
    expect(state(51), isIn([WatchdogState.slightlyLow, WatchdogState.check]));
    // The forecast follows; the yardstick the watchdog uses does not.
    final before = frozenYardstick(s, log.baselineK!).calibration;
    expect(updateYieldFactor(s, log, day(51)), isTrue);
    expect(s.yieldFactor, lessThan(0.8));
    expect(log.baselineK, 1);
    expect(frozenYardstick(s, log.baselineK!).calibration, before);
    expect(log.baselineFor, s.baselineFingerprint);
    expect(watchdogStatus(log, today: day(51), ratedKw: ratedKw).state,
        isNot(WatchdogState.healthy));
    expect(watchdogStatus(log, today: day(51), ratedKw: ratedKw).ratioPct, 70);
  });

  group('storage', () {
    const old =
        '{"baselineK":1.0,"baselineFor":"x","expected":{"2027-05-01":12.0},'
        '"actual":{"2027-05-01":11.0}}';

    test('without a linked device not a byte more', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({'yield_log_v1': old});
      final prefs = SharedPreferencesAsync();
      await (await YieldLog.load()).save();
      expect(await prefs.getString('yield_log_v1'), old);
      final s = home()
        ..devices = DevicesConfig.empty
        ..learnFromDevice = false;
      expect(s.toJson().keys, isNot(contains('learnFromDevice')));
      expect(deviceYieldOffered(s), isFalse);
      expect(await recordPanelRound(s, round(5000)), isFalse);
      expect(await prefs.getString('yield_log_v1'), old);
      // Linked, but the switch is off: the same.
      expect(await recordPanelRound(home()..learnFromDevice = false, round(5000)),
          isFalse);
      expect(await prefs.getString('yield_log_v1'), old);
    });

    test('off by default, and kept once on', () {
      expect(
          Settings(country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
              .learnFromDevice,
          isFalse);
      final j = home().toJson();
      expect(j['learnFromDevice'], true);
      expect(Settings.fromJson(j).learnFromDevice, isTrue);
      expect(kDeviceYield, isTrue);
    });

    test('a choice of this phone and this house; never sent to housemates', () {
      final info = settingsKeyInfo['learnFromDevice']!;
      expect(info.shared, isFalse);
      expect(Houses.onlyThisHouse, contains('learnFromDevice'));
    });

    test('a damaged part is left out, the rest stays', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
        'yield_log_v1': jsonEncode({
          'expected': {'2027-05-01': 12},
          'actual': {},
          'measured': {'2027-05-01': 11, 'x': 3, '2027-05-02': 'y'},
          'measuredSince': 5,
          'counters': {
            '2027-05-01': {'a': [1, 2, 3]},
            '2027-05-02': {'a': [1, 'b', 3]},
            '2027-05-03': 7
          }
        })
      });
      final log = await YieldLog.load();
      expect(log.measured, {'2027-05-01': 11});
      expect(log.measuredSince, isNull);
      expect(log.counters.keys, ['2027-05-01']);
    });

    test('moves to a new phone and back', () async {
      final s = home(), log = fresh(s, days: 8);
      run(log, s, [17, 17, 17, 17, 17]);
      await log.save();
      await s.save();
      final file = await buildPhoneMoveFile(note: 'n');
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({});
      await withClock(Clock.fixed(DateTime.utc(2027, 5, 8)),
          () => applyPhoneMove(readPhoneMoveFile(file)));
      final back = await YieldLog.load();
      expect(back.measured, log.measured);
      expect(back.measuredProven, isTrue);
      expect((await Settings.load())!.learnFromDevice, isTrue);
    });

    test('another place: measured days go, and come back with undo', () {
      final s = home(), log = fresh(s, days: 8);
      run(log, s, [17, 17, 17, 17, 17]);
      log.actual[d(1)] = 16;
      final before = forgetLearnedYield(log);
      expect(log.measured, isEmpty);
      expect(log.counters, isEmpty);
      expect(log.measuredFor, isNull);
      expect(log.actual, {d(1): 16});
      restoreLearnedYield(log, before);
      expect(log.measured.length, 5);
      expect(log.measuredProven, isTrue);
    });

    test('another roof: the old days no longer speak', () {
      final s = home(), log = fresh(s);
      run(log, s, [17, 17, 17, 17, 17]);
      s.panels = 16;
      log
        ..baselineFor = s.baselineFingerprint
        ..expected.clear();
      expect(log.measuredProven, isFalse);
      expect(log.yieldDays, isEmpty);
    });
  });
}
