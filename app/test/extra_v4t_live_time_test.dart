// Group T (250 verbeteringen, ronde 4): linked devices over time, not one
// answer. Fake devices on a fake clock: a device whose clock runs behind,
// a cloud upload minutes old, a device that goes away mid-day and one that
// never answers, a device unlinked while its read fails, two devices that
// count the same panels. Each test here failed on the code before this
// round, except where it says "regression".
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart'
    show chartsEnabled, deviceLinkBrands, kCharts, kDeviceLinkBrands;
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/measure_history.dart';
import 'package:sunmoment/data/measure_log.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/ui/devices_screen.dart';

/// A fake device: what it says at the phone's time (may throw).
class _Sim implements DeviceReader {
  _Sim(this.source, this.say);
  @override
  final String source;
  LiveReading Function(DateTime now) say;
  var reads = 0;
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    reads++;
    return say(clock.now().toUtc());
  }
}

/// A device that never answers.
class _Hangs implements DeviceReader {
  @override
  String get source => 'Fronius';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) =>
      Completer<LiveReading>().future;
}

/// A device whose answer the test hands over.
class _Gate implements DeviceReader {
  _Gate(this.source);
  @override
  final String source;
  Completer<LiveReading>? pending;
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) =>
      (pending = Completer<LiveReading>()).future;
}

DeviceConfig _dev(DeviceProtocol p, String host) =>
    DeviceConfig(protocol: p, host: host, label: p.brand, addedAt: '2026-12-22');

final _p1 = _dev(DeviceProtocol.youless, '192.168.1.2');
final _inv = _dev(DeviceProtocol.froniusSolarApi, '192.168.1.3');
final _vrm = DeviceConfig(
    protocol: DeviceProtocol.victronVrm,
    host: 'vrmapi.victronenergy.com',
    label: 'Victron VRM',
    addedAt: '2026-12-22');

/// Runs [body] with the phone's clock at [t] (the test moves it).
class _Day {
  _Day(this.t);
  DateTime t;
  Future<T> run<T>(Future<T> Function() body) =>
      withClock(Clock(() => t), body);
  Future<void> round(LiveService svc, [Duration step = kLiveEvery]) {
    t = t.add(step);
    return run(svc.pollOnce);
  }
}

void main() {
  setUp(() {
    deviceLinkBrands = {for (final b in DeviceBrand.values) b.key};
    chartsEnabled = false;
  });
  tearDown(() {
    deviceLinkBrands = kDeviceLinkBrands;
    chartsEnabled = kCharts;
  });

  group('one stale part no longer hides the fresh ones', () {
    test('a cloud upload 5 minutes old next to a fresh meter', () async {
      final day = _Day(DateTime.utc(2026, 6, 21, 10));
      final svc = LiveService(
          readers: (d) => d.protocol == DeviceProtocol.victronVrm
              ? _Sim('Victron', (n) => LiveReading(
                  at: n.subtract(const Duration(minutes: 5)),
                  source: 'Victron',
                  pvW: 2500,
                  batterySocPct: 60))
              : _Sim('YouLess',
                  (n) => LiveReading(at: n, source: 'YouLess', gridW: -1200)),
          inForeground: () => true);
      await day.run(() async {
        svc.start(DevicesConfig([_p1, _vrm]));
        await pumpEventQueue();
      });
      await day.round(svc);
      final r = svc.reading.value!;
      expect(r.freshAt(day.t), isTrue,
          reason: 'the meter answered now; the merged time was the oldest');
      expect(r.gridW, -1200);
      expect(r.pvW, isNull, reason: 'the upload is not "nu"');
      expect(liveLine(r, day.t)?.power, LivePower.surplus);
      svc.stop();
    });

    test('nothing fresh at all: a reading, but no line (regression)',
        () async {
      final day = _Day(DateTime.utc(2026, 6, 21, 10));
      final svc = LiveService(
          readers: (_) => _Sim('Victron', (n) => LiveReading(
              at: n.subtract(const Duration(minutes: 5)),
              source: 'Victron',
              pvW: 2500)),
          inForeground: () => true);
      await day.run(() async {
        svc.start(DevicesConfig([_vrm]));
        await pumpEventQueue();
      });
      await day.round(svc);
      expect(svc.reading.value, isNotNull);
      expect(liveLine(svc.reading.value, day.t), isNull);
      svc.stop();
    });

    test('a device that went away is carried only while it stays fresh',
        () async {
      final day = _Day(DateTime.utc(2026, 6, 21, 12));
      var invUp = true;
      final svc = LiveService(
          readers: (d) => d.protocol == DeviceProtocol.froniusSolarApi
              ? _Sim('Fronius', (n) {
                  if (!invUp) {
                    throw const DeviceException(DeviceFault.unreachable);
                  }
                  return LiveReading(at: n, source: 'Fronius', pvW: 3000);
                })
              : _Sim('YouLess',
                  (n) => LiveReading(at: n, source: 'YouLess', gridW: -900)),
          inForeground: () => true);
      await day.run(() async {
        svc.start(DevicesConfig([_p1, _inv]));
        await pumpEventQueue();
      });
      invUp = false; // the inverter goes off mid-day
      // Every round until the inverter's last reading would be stale
      // before the next one: the line keeps the meter's fresh value, and
      // is fresh for the whole time to the next round.
      for (var i = 0; i < 15; i++) {
        await day.round(svc);
        final r = svc.reading.value!;
        final next = day.t.add(kLiveEvery - const Duration(seconds: 1));
        expect(r.freshAt(next), isTrue,
            reason: 'round $i: the line vanished before the next round');
        expect(r.gridW, -900);
      }
      expect(svc.reading.value!.pvW, isNull,
          reason: 'after two minutes the panels are no longer "nu"');
      svc.stop();
    });
  });

  group('a device clock that runs behind', () {
    test('a meter 3 minutes behind is "nu" from its second answer', () async {
      final day = _Day(DateTime.utc(2026, 6, 21, 10));
      final svc = LiveService(
          readers: (_) => _Sim('YouLess', (n) => LiveReading(
              at: n.subtract(const Duration(minutes: 3)),
              source: 'YouLess',
              gridW: 1500)),
          inForeground: () => true);
      await day.run(() async {
        svc.start(DevicesConfig([_p1]));
        await pumpEventQueue();
      });
      expect(liveLine(svc.reading.value, day.t), isNull,
          reason: 'one answer: nothing to compare yet');
      for (var i = 0; i < 30; i++) {
        await day.round(svc);
        expect(liveLine(svc.reading.value, day.t)?.power, LivePower.fromGrid,
            reason: 'round $i');
      }
      svc.stop();
    });

    test('a sample that does not change still goes stale', () async {
      final day = _Day(DateTime.utc(2026, 6, 21, 10));
      final stuck = day.t.subtract(const Duration(seconds: 50));
      final svc = LiveService(
          readers: (_) => _Sim('YouLess',
              (n) => LiveReading(at: stuck, source: 'YouLess', gridW: 1500)),
          inForeground: () => true);
      await day.run(() async {
        svc.start(DevicesConfig([_p1]));
        await pumpEventQueue();
      });
      var lastLine = day.t;
      for (var i = 0; i < 20; i++) {
        await day.round(svc);
        if (liveLine(svc.reading.value, day.t) != null) lastLine = day.t;
      }
      expect(lastLine.difference(stuck), lessThanOrEqualTo(kLiveFreshFor),
          reason: 'the same sample ages from its own time');
      expect(liveLine(svc.reading.value, day.t), isNull);
      svc.stop();
    });

    test('a cloud upload keeps its own time', () async {
      final day = _Day(DateTime.utc(2026, 6, 21, 10));
      final svc = LiveService(
          readers: (_) => _Sim('Victron', (n) => LiveReading(
              at: n.subtract(const Duration(minutes: 4)),
              source: 'Victron',
              pvW: 2000)),
          inForeground: () => true);
      await day.run(() async {
        svc.start(DevicesConfig([_vrm]));
        await pumpEventQueue();
      });
      for (var i = 0; i < 5; i++) {
        await day.round(svc, const Duration(minutes: 1));
      }
      expect(svc.reading.value!.freshAt(day.t), isFalse,
          reason: 'an upload 4 minutes old is 4 minutes old');
      svc.stop();
    });

    test('readAt keeps every value', () {
      final r = LiveReading(
          at: DateTime.utc(2026, 1, 1),
          source: 'X',
          gridW: 1,
          pvW: 2,
          batteryW: 3,
          batterySocPct: 40,
          batteryWh: 5000,
          inverterFault: true,
          evChargeW: 1500,
          evChargers: 2,
          heatPumpW: 700,
          dhwTempC: 50,
          sources: ['X', 'Y']);
      final t = DateTime.utc(2026, 1, 2);
      final m = r.readAt(t);
      expect(m.at, t);
      expect([
        m.gridW,
        m.pvW,
        m.batteryW,
        m.batterySocPct,
        m.batteryWh,
        m.inverterFault,
        m.evChargeW,
        m.evChargers,
        m.heatPumpW,
        m.dhwTempC,
        m.sources
      ], [
        1,
        2,
        3,
        40,
        5000,
        true,
        1500,
        2,
        700,
        50,
        ['X', 'Y']
      ]);
    });
  });

  group('the charts', () {
    setUp(() {
      chartsEnabled = true;
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      MeasureLog.debugReset();
    });
    tearDown(MeasureLog.debugReset);

    test('a stale answer is not stored as the round\'s time', () async {
      final day = _Day(DateTime.utc(2026, 6, 21, 10));
      final svc = LiveService(
          readers: (_) => _Sim('Victron', (n) => LiveReading(
              at: n.subtract(const Duration(minutes: 6)),
              source: 'Victron',
              pvW: 2500)),
          inForeground: () => true);
      await day.run(() async {
        svc.start(DevicesConfig([_vrm]));
        await pumpEventQueue();
      });
      for (var i = 0; i < 3; i++) {
        await day.round(svc);
      }
      await day.run(() async => pumpEventQueue());
      expect(MeasureLog.history.value.has(MeasureSeries.pv), isFalse);
      svc.stop();
    });

    test('a day with the inverter away for half an hour: a gap, no guess',
        () async {
      final day = _Day(DateTime.utc(2026, 6, 21, 11, 30));
      var invUp = true;
      final svc = LiveService(
          readers: (d) => d.protocol == DeviceProtocol.froniusSolarApi
              ? _Sim('Fronius', (n) {
                  if (!invUp) {
                    throw const DeviceException(DeviceFault.unreachable);
                  }
                  return LiveReading(at: n, source: 'Fronius', pvW: 3000);
                })
              // The meter's clock runs 3 minutes behind; its value moves a
              // little (one that stays the same is a meter that stopped).
              : _Sim('YouLess', (n) => LiveReading(
                  at: n.subtract(const Duration(minutes: 3)),
                  source: 'YouLess',
                  gridW: n.second % 20 == 0 ? -990 : -1000)),
          inForeground: () => true);
      await day.run(() async {
        svc.start(DevicesConfig([_p1, _inv]));
        await pumpEventQueue();
      });
      // 11:30-12:00 both, 12:00-12:30 the inverter away, then both.
      while (day.t.isBefore(DateTime.utc(2026, 6, 21, 13))) {
        invUp = day.t.isBefore(DateTime.utc(2026, 6, 21, 12)) ||
            !day.t.isBefore(DateTime.utc(2026, 6, 21, 12, 30));
        await day.round(svc);
      }
      await day.run(() async => pumpEventQueue());
      final h = MeasureLog.history.value;
      final away = h.binsBetween(DateTime.utc(2026, 6, 21, 12, 5),
          DateTime.utc(2026, 6, 21, 12, 30));
      expect(away, isNotEmpty, reason: 'the meter went on (its clock behind)');
      expect(away.every((b) => b.mean(MeasureSeries.pv) == null), isTrue);
      expect(
          away.every((b) => (b.mean(MeasureSeries.grid)! + 997).abs() < 5),
          isTrue);
      final day0 = h.days.values.single;
      // 1 hour of 3 kW (11:30-12:00 and 12:30-13:00), plus at most the two
      // minutes the inverter's last reading was carried; 1.5 hours of
      // about 1 kW fed in.
      expect(day0.sun, inInclusiveRange(2.99, 3.1));
      expect(day0.gridOut, inInclusiveRange(1.47, 1.5));
      svc.stop();
    });
  });

  test('a device that never answers no longer stops every device',
      () async {
    var meterReads = 0;
    final svc = LiveService(
        readers: (d) => d.protocol == DeviceProtocol.froniusSolarApi
            ? _Hangs()
            : _Sim('YouLess', (n) {
                meterReads++;
                return LiveReading(at: n, source: 'YouLess', gridW: 500);
              }),
        inForeground: () => true,
        readGuard: const Duration(milliseconds: 50));
    svc.start(DevicesConfig([_p1, _inv]));
    expect(meterReads, 1);
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(svc.running, isTrue);
    expect(svc.lastFault[_inv.linkKey], DeviceFault.unreachable,
        reason: 'the hanging read held the first round for ever');
    expect(svc.reading.value?.gridW, 500);
    // The next round reads the meter again.
    await svc.pollOnce();
    expect(meterReads, 2);
    svc.stop();
  });

  test('a test that never ends no longer stops the rounds', () async {
    final svc = LiveService(
        readers: (_) => _Sim(
            'Fronius', (n) => LiveReading(at: n, source: 'Fronius', pvW: 1)),
        inForeground: () => true,
        readGuard: const Duration(milliseconds: 50));
    await expectLater(
        svc.hold(() => Completer<LiveReading>().future),
        throwsA(isA<DeviceException>()
            .having((e) => e.fault, 'fault', DeviceFault.unreachable)));
    // The rounds read again.
    svc.start(DevicesConfig([_inv]));
    await pumpEventQueue();
    expect(svc.reading.value?.pvW, 1);
    svc.stop();
  });

  test('unlinked while its read failed: no fault comes back', () async {
    final g = _Gate('Fronius');
    final svc = LiveService(readers: (_) => g, inForeground: () => true);
    svc.start(DevicesConfig([_inv]));
    // "Ontkoppel": the screen forgets the device, the service stops.
    svc.stop();
    svc.lastFault.remove(_inv.linkKey);
    g.pending!.completeError(const DeviceException(DeviceFault.refused));
    await pumpEventQueue();
    expect(svc.lastFault, isEmpty);
  });

  group('two devices that count the same panels', () {
    for (final hub in ['SolarAssistant', 'FENECON']) {
      test('$hub next to the inverter: the larger, not the sum', () {
        final at = DateTime.utc(2026, 6, 21, 12);
        final r = LiveService.merge([
          LiveReading(at: at, source: 'GoodWe', pvW: 3000),
          LiveReading(at: at, source: hub, pvW: 3100, batterySocPct: 50),
        ]);
        expect(r.pvW, 3100);
      });
    }

    for (final hub in ['evcc', 'Home Assistant', 'SolarAssistant']) {
      test('$hub and the inverter report one battery: not two', () {
        final at = DateTime.utc(2026, 6, 21, 12);
        final r = LiveService.merge([
          LiveReading(
              at: at,
              source: 'Huawei',
              pvW: 4000,
              batteryW: -2000,
              batterySocPct: 50,
              batteryWh: 10000),
          LiveReading(
              at: at,
              source: hub,
              batteryW: -1990,
              batterySocPct: 51,
              batteryWh: 10000),
        ]);
        expect(r.batteryW, -2000, reason: 'the power was added up');
        expect(r.batterySocPct, 50);
        expect(r.batteryWh, 10000);
        expect(r.batterySocs, isNull);
      });
    }

    test('only the hub knows the battery: its values (regression)', () {
      final at = DateTime.utc(2026, 6, 21, 12);
      final r = LiveService.merge([
        LiveReading(at: at, source: 'Fronius', pvW: 4000),
        LiveReading(at: at, source: 'evcc', batteryW: -800, batterySocPct: 70),
      ]);
      expect(r.batteryW, -800);
      expect(r.batterySocPct, 70);
    });

    test('a battery with its own solar input still adds up (regression)', () {
      final at = DateTime.utc(2026, 6, 21, 12);
      final r = LiveService.merge([
        LiveReading(at: at, source: 'Fronius', pvW: 2500),
        LiveReading(at: at, source: 'Marstek', pvW: 400, batterySocPct: 50),
      ]);
      expect(r.pvW, 2900);
    });
  });
}
