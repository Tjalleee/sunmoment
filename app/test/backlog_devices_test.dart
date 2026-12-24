// BACKLOG-DEVICES agent (16 November 2026,
// internal notes): seven backlog items behind
// switches that are off in 1.0, each tested with the switch on and off.
// K3 (find a device again), B6 (two batteries), L21 (Huawei without
// LUNA2000), B3 (battery in the evening message), M7 (ongoing run), M10
// (shortcut "Wanneer moet de wasmachine aan?"). The device simulator
// (tool/device_sim.py) plays the devices.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/backlog_devices_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/feedback/error_log.dart' show recentErrors;
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/scheduler/common.dart' show planFor;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/ui/devices_screen.dart' show DeviceBrand;
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/run_log.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/discovery.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/readers/huawei_modbus.dart';
import 'package:sunmoment/devices/refind.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/live_line.dart';

import 'acties_2710_test.dart' as acties;

Process? _sim;

/// Starts tool/device_sim.py on 127.0.0.1 with free ports.
Future<Map<String, int>> _startSim([List<String> args = const []]) async {
  final p = await Process.start('python3', [
    '-I', 'tool/device_sim.py', '--bind', '127.0.0.1', //
    '--http-port', '0', '--modbus-port', '0', '--quiet',
    '--apsystems-port', '0', '--marstek-port', '0',
    ...args,
  ]);
  _sim = p;
  final got = <String, int>{};
  await for (final l
      in p.stdout.transform(utf8.decoder).transform(const LineSplitter())) {
    final parts = l.split(' ');
    got[parts[0]] = int.parse(parts[1]);
    if (got.length == 4) break;
  }
  return got;
}

/// The simulator's ids (tool/device_sim.py HW_BASIC, MARSTEK_DEVICE,
/// test/fixtures/devices/shelly_info.json).
const _hwSerial = '0000000000a1';
const _marstekMac = '0000000000b2';
const _shellyMac = '000000000000';

DeviceConfig _dev(DeviceProtocol p, String host,
        {int? port, String? serial}) =>
    DeviceConfig(
        protocol: p,
        host: host,
        port: port,
        serial: serial,
        label: p.brand,
        addedAt: '2026-11-16');

LiveReading _r(String source,
        {double? w, double? soc, double? wh, double? pv, double? grid}) =>
    LiveReading(
        at: DateTime.utc(2026, 11, 16, 12),
        source: source,
        batteryW: w,
        batterySocPct: soc,
        batteryWh: wh,
        pvW: pv,
        gridW: grid);

void main() {
  // c5pkg8: these tests read HomeWizard and Marstek devices, which a build
  // with linking no longer reads ([kDeviceLinkBrands]); the green list is
  // covered in update5_c5pkg8_test.dart.
  setUp(() =>
      deviceLinkBrands = {for (final b in DeviceBrand.values) b.key});
  tearDown(() => deviceLinkBrands = kDeviceLinkBrands);
  setUp(() {
    debugAllowLoopback = true;
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    _sim?.kill();
    _sim = null;
    debugAllowLoopback = false;
    deviceRefindEnabled = kDeviceRefind;
    batteryPairEnabled = kBatteryPair;
    huaweiBatteryCheckEnabled = kHuaweiBatteryCheck;
    eveningBatteryEnabled = kEveningBattery;
    runOngoingEnabled = kRunOngoing;
    whenShortcutEnabled = kWhenShortcut;
  });

  // LAUNCH-FLAGS (16 November 2026): all six are on at the launch; the
  // "off" tests below switch their own off.
  test('all six switches are on at the launch', () {
    expect(kDeviceRefind, isTrue);
    expect(kBatteryPair, isTrue);
    expect(kHuaweiBatteryCheck, isTrue);
    expect(kEveningBattery, isTrue);
    expect(kRunOngoing, isTrue);
    expect(kWhenShortcut, isTrue);
  });

  group('K3: a device found again at a new address', () {
    test('moved keeps everything else, also a later app\'s fields', () {
      final d = DeviceConfig.fromJson({
        'protocol': 'homewizard_v2',
        'host': '192.168.1.20',
        'serial': 'aabbccddeeff',
        'label': 'HomeWizard',
        'addedAt': '2026-11-01',
        'later': {'x': 1},
      })!;
      final m = d.moved(host: '192.168.1.31');
      expect(m.host, '192.168.1.31');
      expect(m.serial, 'aabbccddeeff');
      // The API v2 key and certificate stay tied to the serial.
      expect(m.secretKey, d.secretKey);
      expect(m.toJson()['later'], {'x': 1});
      final all = DevicesConfig([
        _dev(DeviceProtocol.froniusSolarApi, '192.168.1.5'),
        d,
        _dev(DeviceProtocol.marstekUdp, '192.168.1.9'),
      ]);
      final back = DevicesConfig.fromJson(
          jsonDecode(jsonEncode(all.toJson())));
      final now = back.replaced(back.items[1], m);
      expect([for (final x in now.items) x.host],
          ['192.168.1.5', '192.168.1.31', '192.168.1.9']);
    });

    test('ids: only 12 hex characters count', () {
      expect(normalId('3C:39:E7:AA:BB:CC'), '3c39e7aabbcc');
      expect(normalId('3c39e7aabbcc'), '3c39e7aabbcc');
      expect(normalId('shellypro3em-000000000000'), isNull);
      expect(normalId(12), isNull);
      expect(DeviceRefinder.canRefind(_dev(
              DeviceProtocol.froniusSolarApi, '10.0.0.2',
              serial: 'aabbccddeeff')),
          isFalse, reason: 'Fronius has no documented way to be found');
      expect(
          DeviceRefinder.canRefind(
              _dev(DeviceProtocol.homewizardV1, '10.0.0.2')),
          isFalse);
    });

    test('HomeWizard by its serial over mDNS; API v2 looks for v2 first',
        () async {
      final asked = <String>[];
      final f = DeviceRefinder(browse: (t) async {
        asked.add(t);
        return [
          const FoundService('192.168.1.40', 80, {'serial': 'ffffffffffff'}),
          const FoundService('192.168.1.41', 443, {'serial': 'AABBCCDDEEFF'}),
          const FoundService('8.8.8.8', 443, {'serial': 'aabbccddeeff'}),
        ];
      });
      final v2 = _dev(DeviceProtocol.homewizardV2, '192.168.1.20',
          serial: 'aabbccddeeff');
      expect(await f.find(v2), (host: '192.168.1.41', port: null));
      expect(asked, [kHwV2Type]);
      // Still at its own address: nothing "found".
      expect(
          await f.find(v2.moved(host: '192.168.1.41')), isNull);
      // Not found at all.
      final none = DeviceRefinder(browse: (_) async => const []);
      expect(await none.find(v2), isNull);
    });

    test('learn the id from the simulator: HomeWizard, Shelly, Marstek',
        () async {
      final got = await _startSim();
      final http = got['HTTP']!, marstek = got['MARSTEK']!;
      final f = DeviceRefinder(broadcast: '127.0.0.1', ios: false);
      expect(
          await f.identify(_dev(DeviceProtocol.homewizardV1, '127.0.0.1',
              port: http)),
          _hwSerial);
      expect(
          await f.identify(
              _dev(DeviceProtocol.shellyEm, '127.0.0.1', port: http)),
          _shellyMac);
      expect(
          await f.identify(
              _dev(DeviceProtocol.marstekUdp, '127.0.0.1', port: marstek)),
          _marstekMac);
      // Nothing listens: null, never a throw.
      expect(
          await f.identify(_dev(DeviceProtocol.homewizardV1, '127.0.0.2',
              port: http)),
          isNull);
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('find Shelly (MAC checked) and Marstek (UDP answer) again',
        () async {
      final got = await _startSim();
      final http = got['HTTP']!, marstek = got['MARSTEK']!;
      final f = DeviceRefinder(
          browse: (t) async => t == kShellyType
              ? [FoundService('127.0.0.1', http)]
              : const [],
          broadcast: '127.0.0.1',
          ios: false);
      final shelly = _dev(DeviceProtocol.shellyEm, '127.0.0.2',
          port: http, serial: _shellyMac);
      expect(await f.find(shelly), (host: '127.0.0.1', port: http));
      // Another Shelly at that address: not ours.
      expect(await f.find(shelly.moved(serial: 'aaaaaaaaaaaa')), isNull);
      final venus = _dev(DeviceProtocol.marstekUdp, '127.0.0.2',
          port: marstek, serial: _marstekMac);
      expect(await f.find(venus), (host: '127.0.0.1', port: marstek));
      // iOS: no broadcast (no multicast entitlement).
      final ios = DeviceRefinder(broadcast: '127.0.0.1', ios: true);
      expect(await ios.find(venus), isNull);
    }, timeout: const Timeout(Duration(seconds: 30)));

    Future<
        (
          LiveService,
          List<(DeviceConfig, DeviceConfig)>,
          List<String>
        )> liveWith(int http) async {
      final relinked = <(DeviceConfig, DeviceConfig)>[];
      final browsed = <String>[];
      final svc = LiveService(
          inForeground: () => true,
          refinder: DeviceRefinder(browse: (t) async {
            browsed.add(t);
            return [FoundService('127.0.0.1', http, {'serial': _hwSerial})];
          }));
      svc.onRelink = (a, b) async => relinked.add((a, b));
      return (svc, relinked, browsed);
    }

    Future<void> settle() async {
      for (var i = 0; i < 40; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 25));
      }
    }

    test('on: a meter that moved is found, read and stored; once per 10 min',
        () async {
      deviceRefindEnabled = true;
      final http = (await _startSim())['HTTP']!;
      final (svc, relinked, browsed) = await liveWith(http);
      final d = _dev(DeviceProtocol.homewizardV1, '127.0.0.2',
          port: http, serial: _hwSerial);
      final t0 = DateTime.utc(2026, 11, 16, 12);
      await withClock(Clock.fixed(t0), () async {
        svc.start(DevicesConfig([d]));
        await settle();
        expect(relinked, hasLength(1));
        expect(relinked.single.$1, same(d));
        expect(relinked.single.$2.host, '127.0.0.1');
        expect(relinked.single.$2.serial, _hwSerial);
        expect(svc.lastFault.containsKey(d.linkKey), isFalse);
        // The next round reads it at the new address.
        await settle();
        await svc.pollOnce();
        expect(svc.reading.value?.source, 'HomeWizard');
        expect(svc.lastSeen.containsKey(relinked.single.$2.linkKey), isTrue);
        svc.stop();
      });
      // A device that stays away is looked for at most once in 10 min.
      final (svc2, relinked2, browsed2) = await liveWith(http);
      final away = _dev(DeviceProtocol.homewizardV1, '127.0.0.3',
          port: http, serial: 'aaaaaaaaaaaa');
      await withClock(Clock.fixed(t0), () async {
        svc2.start(DevicesConfig([away]));
        await settle();
        // It sits out one round, then fails again: not looked for again.
        await svc2.pollOnce();
        await svc2.pollOnce();
        await settle();
        expect(svc2.lastFault[away.linkKey], DeviceFault.refused);
        expect(browsed2, [kHwV1Type]);
        expect(relinked2, isEmpty);
      });
      await withClock(Clock.fixed(t0.add(const Duration(minutes: 11))),
          () async {
        for (var i = 0; i < 3; i++) {
          await svc2.pollOnce();
        }
        await settle();
        expect(browsed2, [kHwV1Type, kHwV1Type]);
      });
      svc2.stop();
      expect(browsed, [kHwV1Type]);
    }, timeout: const Timeout(Duration(seconds: 40)));

    test('on: a meter linked by typed address learns its serial once',
        () async {
      deviceRefindEnabled = true;
      final http = (await _startSim())['HTTP']!;
      final (svc, relinked, _) = await liveWith(http);
      final d = _dev(DeviceProtocol.homewizardV1, '127.0.0.1', port: http);
      svc.start(DevicesConfig([d]));
      await settle();
      expect(relinked, hasLength(1));
      expect(relinked.single.$2.serial, _hwSerial);
      expect(relinked.single.$2.host, '127.0.0.1');
      await svc.pollOnce();
      await settle();
      expect(relinked, hasLength(1), reason: 'asked once');
      svc.stop();
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('off: as in 1.0, no search and nothing stored', () async {
      deviceRefindEnabled = false;
      final http = (await _startSim())['HTTP']!;
      final (svc, relinked, browsed) = await liveWith(http);
      svc.start(DevicesConfig([
        _dev(DeviceProtocol.homewizardV1, '127.0.0.2',
            port: http, serial: _hwSerial),
        _dev(DeviceProtocol.shellyEm, '127.0.0.1', port: http),
      ]));
      await settle();
      expect(browsed, isEmpty);
      expect(relinked, isEmpty);
      svc.stop();
    }, timeout: const Timeout(Duration(seconds: 30)));
  });

  group('B6: two batteries', () {
    final huawei = _r('Huawei', w: -800, soc: 60, wh: 10000, pv: 3000);
    final marstek = _r('Marstek', w: -400, soc: 90, wh: 5000);

    test('off: one battery, as in 1.0', () {
      batteryPairEnabled = false;
      final m = LiveService.merge([huawei, marstek]);
      expect(m.batterySocPct, 90);
      expect(m.batteryW, -400);
      expect(m.batterySocs, isNull);
    });

    test('on, both sizes known: the charge weighted by size, power summed',
        () {
      batteryPairEnabled = true;
      final m = LiveService.merge([huawei, marstek]);
      expect(m.batterySocPct, closeTo((60 * 10000 + 90 * 5000) / 15000, 1e-9));
      expect(m.batteryW, -1200);
      expect(m.batteryWh, 15000);
      expect(m.batterySocs, isNull);
      expect(m.pvW, 3000);
    });

    test('on, a size not known: both named, no made-up average', () {
      batteryPairEnabled = true;
      final m = LiveService.merge(
          [huawei, _r('Marstek', w: -400, soc: 80)]);
      expect(m.batterySocPct, isNull);
      expect(m.batterySocs, [80, 60]);
      expect(m.batteryW, -1200);
      expect(liveLineText(m, m.at), endsWith(' Je batterijen zijn 80% en 60% vol.'));
      // One battery says no power: no sum (it would be too low).
      final n = LiveService.merge([huawei, _r('Marstek', soc: 80)]);
      expect(n.batteryW, isNull);
      // One says no charge: no charge at all.
      final o = LiveService.merge([huawei, _r('Marstek', w: -100)]);
      expect(o.batterySocPct, isNull);
      expect(o.batterySocs, isNull);
      expect(liveLineText(o, o.at), isNot(contains('batterij')));
    });

    test('the sentence in all 23 languages names both numbers', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final t = S.liveTweeBatterijen(64, 81);
        expect(t, contains('64'), reason: l.name);
        expect(t, contains('81'), reason: l.name);
      }
    });
  });

  group('L21: Huawei without LUNA2000 (simulator)', () {
    test('off: the inverter\'s 0 reads as "batterij 0%", as in 1.0', () async {
      huaweiBatteryCheckEnabled = false;
      final m = (await _startSim(['--huawei-battery', 'none']))['MODBUS']!;
      final r = await HuaweiModbusReader('127.0.0.1',
              port: m, settle: Duration.zero)
          .read();
      expect(r.batterySocPct, 0);
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('on: product model 0 → no battery at all; LUNA2000 → its size',
        () async {
      huaweiBatteryCheckEnabled = true;
      var m = (await _startSim(['--huawei-battery', 'none']))['MODBUS']!;
      var r = await HuaweiModbusReader('127.0.0.1',
              port: m, settle: Duration.zero)
          .read();
      expect(r.batterySocPct, isNull);
      expect(r.batteryW, isNull);
      expect(r.pvW, 3200);
      expect(liveLineText(r, r.at), isNot(contains('batterij')));
      _sim!.kill();
      m = (await _startSim())['MODBUS']!;
      HuaweiModbusReader.forgetStorage();
      r = await HuaweiModbusReader('127.0.0.1', port: m, settle: Duration.zero)
          .read();
      expect(r.batterySocPct, 64.5);
      expect(r.batteryW, -800);
      expect(r.batteryWh, 10000);
    }, timeout: const Timeout(Duration(seconds: 40)));

    // LAUNCH-FLAGS: the storage questions are asked once per address, and
    // a refusal of them (busy, 0x06) never costs the reading.
    test('on: the answer is kept per address and unit', () async {
      huaweiBatteryCheckEnabled = true;
      HuaweiModbusReader.forgetStorage();
      final m = (await _startSim(['--huawei-battery', 'none']))['MODBUS']!;
      await HuaweiModbusReader('127.0.0.1', port: m, settle: Duration.zero)
          .read();
      final known = HuaweiModbusReader.storageKnown;
      expect(known.length, 1);
      expect(known.values.single.$1, isTrue, reason: 'no storage');
      final r = await HuaweiModbusReader('127.0.0.1',
              port: m, settle: Duration.zero)
          .read();
      expect(r.batterySocPct, isNull);
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('on: storage registers refused (0x06) → reading as in 1.0',
        () async {
      huaweiBatteryCheckEnabled = true;
      HuaweiModbusReader.forgetStorage();
      final m = (await _startSim(['--attack', 'huawei-storage-busy']))[
          'MODBUS']!;
      final r = await HuaweiModbusReader('127.0.0.1',
              port: m, settle: Duration.zero)
          .read();
      expect(r.pvW, 3200);
      expect(r.batterySocPct, 64.5);
      expect(r.batteryW, -800);
      expect(r.batteryWh, isNull);
      expect(HuaweiModbusReader.storageKnown, isEmpty,
          reason: 'asked again next round');
    }, timeout: const Timeout(Duration(seconds: 30)));
  });

  group('B3: the battery in the evening message', () {
    final d = DateTime(2026, 6, 10);
    DayPlan plan() {
      final steps = <WeatherStep>[];
      final ac = <double>[];
      for (var h = 0; h < 24; h++) {
        steps.add(WeatherStep(
            startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
            duration: const Duration(hours: 1),
            ghi: 0,
            dni: 0,
            dhi: 0,
            temperatureC: 15,
            windMs: 2));
        ac.add(h >= 10 && h < 16 ? 3.0 : 0);
      }
      final p = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: placeToUtc(DateTime(d.year, d.month, d.day, 10)),
        windowEndUtc: placeToUtc(DateTime(d.year, d.month, d.day, 16)),
        maxSurplusKw: 2.6,
        runs: const [],
        skipped: const {'wasdroger': SkipReason.noRoom},
      );
      final b = simulateBatteryDay(
          const Battery(capacityKwh: 10, usablePct: 90, powerKw: 2.5),
          (day: d, steps: steps, acKw: ac, plan: p, someoneHome: true, homeEvening: true),
          startKwh: 0,
          startFrom: BatteryStart.assumedEmpty,
          appliances: {'wasdroger': Appliance.dryer});
      return p.withBattery(b);
    }

    test('one line for tonight\'s run from the battery, only if still to come',
        () {
      final p = plan();
      final start = p.battery!.runs.single.startUtc;
      final line = eveningBatteryLine(p, start);
      expect(line,
          'Wasdroger: vanavond uit je batterij, vanaf ${clockAt(start)}');
      expect(withEveningBattery('Morgen zonnig.', line),
          'Morgen zonnig.\n$line.');
      // Fixer 23: the way to the plan stays last.
      expect(withEveningBattery('Morgen zonnig. Tik voor je hele plan.', line),
          'Morgen zonnig.\n$line.\nTik voor je hele plan.');
      // Already under way at the evening time: nothing.
      expect(eveningBatteryLine(p, start.add(const Duration(minutes: 1))),
          isNull);
      // No estimate (no size, off-grid, no forecast): nothing.
      expect(eveningBatteryLine(p.withBattery(null), start), isNull);
      expect(eveningBatteryLine(null, start), isNull);
      expect(withEveningBattery('Morgen zonnig.', null), 'Morgen zonnig.');
    });
  });

  group('B3: through the scheduler (planMessages)', () {

    // The battery's plan counts its days from the clock's today.
    Future<String?> bodyAt({required bool on}) async {
      eveningBatteryEnabled = on;
      await acties.setUpPhone();
      final s = acties.settings()
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10
        ..applianceIds = {'wasmachine', 'vaatwasser', 'wasdroger'}
        ..eveningHour = 15
        ..eveningMinute = 0;
      await s.save();
      final now = DateTime(2027, 6, 14, 5, 15);
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2027, 6, 13),
              cloudFactorPerDay: List.filled(10, 1.0))
          .forecast(latitude: s.lat, longitude: s.lon, days: 10);
      final byDay = groupByLocalDay(steps);
      final week = buildWeekOutlook(s, byDay, DateTime(2027, 6, 14));
      await planMessages(s, byDay, now, week,
          lockAtUtc: null, inRoofZone: true);
      final evening = acties.callsOf('zonedSchedule', 2);
      if (evening.isEmpty) return null;
      final body = evening.single['body'] as String?;
      // What the scheduler adds is exactly the pure line, or nothing (on
      // this sunny June day everything fits in the sun: nothing; the line
      // itself is tested above with a plan that has a battery run).
      final tonight = planFor(s, byDay, DateTime(2027, 6, 14));
      final line = eveningBatteryLine(
          tonight, placeToUtc(DateTime(2027, 6, 14, 15)));
      if (on) {
        expect(body, endsWith(line == null ? '' : '\n$line'));
      }
      return body;
    }

    Future<String?> eveningBody({required bool on}) {
      // The roof's clock before the moment is made, not the phone's.
      usePlaceZone('Europe/Amsterdam');
      addTearDown(() => usePlaceZone(null));
      return withClock(
          Clock.fixed(placeToUtc(DateTime(2027, 6, 14, 5, 15))),
          () => bodyAt(on: on));
    }

    test('off: the body as in 1.0; on: that body plus at most one line',
        () async {
      final off = await eveningBody(on: false);
      final on = await eveningBody(on: true);
      expect(off, isNotNull);
      expect(off, isNot(contains('uit je batterij')));
      expect(on == off || on!.startsWith('$off\n'), isTrue);
      expect('\n'.allMatches(on!).length - '\n'.allMatches(off!).length,
          lessThanOrEqualTo(1));
    });
  });

  group('M7: the ongoing run', () {
    test('text, how long it stays, a stable id per appliance', () {
      final ready = placeToUtc(DateTime(2027, 10, 27, 15));
      expect(runOngoingText('wasmachine', ready), 'Wasmachine klaar rond 15:00');
      final now = placeToUtc(DateTime(2027, 10, 27, 13));
      expect(ongoingTimeout(ready, now), const Duration(hours: 2, minutes: 1));
      expect(ongoingTimeout(ready, ready), isNull);
      expect(ongoingTimeout(ready.add(const Duration(hours: 25)), now), isNull);
      final ids = {
        for (final id in ['wasmachine', 'vaatwasser', 'wasdroger'])
          ongoingIdOf(id)
      };
      expect(ids, hasLength(3));
      expect(ids.every((i) => i >= 100 && i < ongoingIdEnd), isTrue);
      expect(ongoingIdOf('wasmachine'), ongoingIdOf('wasmachine'));
    });

    test('Android: quiet, ongoing, gone by itself after the ready time',
        () async {
      await acties.setUpPhone();
      final now = acties.at(13, 0);
      await Notifications.showRunOngoing(
          'wasmachine', acties.at(15, 0), nowUtc: now);
      final show = acties.calls.where((c) => c.method == 'show').single;
      final args = Map<String, Object?>.from(show.arguments as Map);
      expect(args['id'], ongoingIdOf('wasmachine'));
      expect(args['title'], 'Wasmachine klaar rond 15:00');
      final a = Map<String, Object?>.from(args['platformSpecifics'] as Map);
      expect(a['channelId'], 'lopend');
      expect(a['ongoing'], isTrue);
      expect(a['silent'], isTrue);
      expect(a['timeoutAfter'],
          const Duration(hours: 2, minutes: 1).inMilliseconds);
      acties.calls.clear();
      await Notifications.showRunOngoing('wasmachine', now, nowUtc: now);
      expect(acties.calls.where((c) => c.method == 'show'), isEmpty);
    });

    // LAUNCH-FLAGS: iOS has no Live Activity in 1.0; the call must not
    // fill the error log (it would be in every feedback).
    test('iOS: no native side → nothing in the error log', () async {
      await acties.setUpPhone();
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final now = acties.at(13, 0);
        await Notifications.showRunOngoing(
            'wasmachine', acties.at(15, 0), nowUtc: now);
        await Notifications.cancelRunOngoing('wasmachine');
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
      expect(await recentErrors(), isEmpty);
    });

    test('logRun: on shows it with the program\'s ready time; off nothing',
        () async {
      final shown = <(String, DateTime)>[];
      final starts = <DateTime?>[];
      final cancelled = <String>[];
      showRunOngoing = (id, ready, {startUtc}) async {
        shown.add((id, ready));
        starts.add(startUtc);
      };
      cancelRunOngoing = (id) async => cancelled.add(id);
      addTearDown(() {
        showRunOngoing = Notifications.showRunOngoing;
        cancelRunOngoing = Notifications.cancelRunOngoing;
      });
      final start = acties.at(11, 30);
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        final program = s
            .toAppliances()
            .firstWhere((a) => a.id == 'wasmachine')
            .programDuration;
        runOngoingEnabled = false;
        await logRun(acties.today, 'wasmachine', RunSource.card,
            shownStartUtc: start);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(shown, isEmpty, reason: 'off');
        await unlogRun(acties.today, 'wasmachine', RunSource.card);
        expect(cancelled, isEmpty, reason: 'off');

        runOngoingEnabled = true;
        await logRun(acties.today, 'wasmachine', RunSource.message,
            shownStartUtc: start);
        expect(shown.single.$1, 'wasmachine');
        expect(shown.single.$2, round5(start.add(program)));
        // N6 (kStartCountdown): the start goes with it.
        expect(starts.single, start);
        await unlogRun(acties.today, 'wasmachine', RunSource.card);
        expect(cancelled, ['wasmachine']);
        // A tip in the cheap hours: no appliance, nothing shown.
        shown.clear();
        await logRun(acties.today, 'tip:oven', RunSource.message,
            shownStartUtc: start);
        expect(shown, isEmpty);
        // Fixer 26: "Liever geen meldingen": no line in the status bar.
        allMessagesOff(s);
        await s.save();
        await logRun(acties.today, 'wasmachine', RunSource.message,
            shownStartUtc: start);
        expect(shown, isEmpty, reason: 'messages off');
      });
    });

    test('the channel and the text exist in all 23 languages', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.kanaalLopend, isNotEmpty, reason: l.name);
        expect(S.kanaalLopendUitleg, isNotEmpty, reason: l.name);
        final t = S.lopendKlaarRond(S.wasmachine, '15:00');
        expect(t, contains('15:00'), reason: l.name);
        expect(t, contains(S.wasmachine), reason: l.name);
      }
    });
  });

  group('M10: "Wanneer moet de wasmachine aan?"', () {
    List<String> ids() => [
          for (final s in shortcutsFor(
              today: null,
              localToday: DateTime(2026, 11, 16),
              nowUtc: DateTime.utc(2026, 11, 16, 9),
              unlocked: true))
            s.id
        ];

    test('off: as in 1.0', () {
      whenShortcutEnabled = false;
      expect(ids(), ['morgen', 'delen']);
    });

    // u1surf (dim 29): last, so that "Plan delen" never falls off.
    test('on: after Plan delen; opens Today; short label fits', () {
      whenShortcutEnabled = true;
      expect(ids(), ['morgen', 'delen', 'vraag']);
      final s = shortcutsFor(
              today: null,
              localToday: DateTime(2026, 11, 16),
              nowUtc: DateTime.utc(2026, 11, 16, 9),
              unlocked: true)
          .last;
      // Ronde 7, AN11: the day the app picks itself.
      expect(s.action, 'beste');
      expect(s.longLabel, 'Wasmachine: wanneer aan?');
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.snelWanneerKort.length, lessThanOrEqualTo(10),
            reason: l.name);
        expect(S.snelWanneerLang.length, lessThanOrEqualTo(25),
            reason: '${l.name}: Android long label'); // LAUNCH-FLAGS
      }
      // Not after the trial (nothing is, as before).
      expect(
          shortcutsFor(
              today: null,
              localToday: DateTime(2026, 11, 16),
              nowUtc: DateTime.utc(2026, 11, 16, 9),
              unlocked: false),
          isEmpty);
    });
  });

  test('the shortcut icon and the launcher limit are in the Android code',
      () {
    final kt = File('android/app/src/main/kotlin/app/sunmoment/ShortcutSync.kt')
        .readAsStringSync();
    expect(kt, contains('id == "vraag" -> R.drawable.ic_shortcut_vraag'));
    expect(kt, contains('maxShortcutCountPerActivity'));
    expect(
        File('android/app/src/main/res/drawable/ic_shortcut_vraag.xml')
            .existsSync(),
        isTrue);
    // The Bonjour types follow kDeviceLinkForAll: tool/ios_koppelen.py
    // --apply puts them in the shop Info.plist when linking is public, and
    // they stay out when it is not (tool/koppelen_platform.py checks the
    // same).
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    for (final key in [
      '<key>NSBonjourServices</key>',
      '<key>NSLocalNetworkUsageDescription</key>',
    ]) {
      expect(plist.contains(key), kDeviceLinkForAll, reason: key);
    }
    final linking =
        File('ios/koppelen/local_network.json').readAsStringSync();
    // Verbeteringen G (G17): HomeWizard refused permission (register):
    // its service types are not declared at all.
    expect(linking, isNot(contains('_homewizard._tcp')));
    expect(linking, isNot(contains('_hwenergy._tcp')));
    expect(linking, contains('"_shelly._tcp"'));
  });
}
