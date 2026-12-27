// "Leren van je omvormer": the lifetime counter as each reader finds it,
// and how the live service asks for it: only with the switch on, only once
// the sun is down, and not more often than every ten minutes.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/panel_counter.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/modbus/sunspec_map.dart';
import 'package:sunmoment/devices/readers/echonet_lite.dart';
import 'package:sunmoment/devices/readers/fenecon.dart';
import 'package:sunmoment/devices/readers/fronius_solar_api.dart';
import 'package:sunmoment/devices/readers/home_assistant.dart';
import 'package:sunmoment/devices/readers/opendtu.dart';
import 'package:sunmoment/devices/readers/sunspec_reader.dart';
import 'package:sunmoment/devices/readers/sunstrong_pvs.dart';

import 'review_reader_test_support.dart' show allowTestLoopback;

final at = DateTime.utc(2027, 5, 20, 21);

Map<String, dynamic> fixture(String name) =>
    jsonDecode(File('test/fixtures/devices/$name').readAsStringSync())
        as Map<String, dynamic>;

/// Answers with [counter] when asked, as a reader with its own question.
class _Counting implements DeviceReader {
  _Counting(this.log, {this.held = false});
  final List<bool> log;
  final bool held;
  @override
  String get source => 'Fronius';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    log.add(askPanelCounter);
    return LiveReading(
        at: clock.now().toUtc(),
        source: 'Fronius',
        pvW: 0,
        counter: PanelCounter(5000000, heldBack: held));
  }
}

void main() {
  group('the counter', () {
    test('Fronius: E_Total of the site, not with a battery', () {
      final plain =
          FroniusSolarApiReader.parse(fixture('fronius_powerflow_non_hybrid.json'), at);
      expect(plain.counter!.wh, 11197297.625);
      expect(plain.counter!.atPanels, isFalse);
      final gen24 =
          FroniusSolarApiReader.parse(fixture('fronius_powerflow_gen24_primo.json'), at);
      expect(gen24.counter?.wh, anyOf(isNull, closeTo(410303.56, 0.01)));
      expect(
          FroniusSolarApiReader.parse(fixture('fronius_powerflow_hybrid.json'), at)
              .counter,
          isNull);
      final asleep = fixture('fronius_powerflow_non_hybrid.json');
      ((asleep['Body'] as Map)['Data'] as Map)['Site']['E_Total'] = null;
      expect(FroniusSolarApiReader.parse(asleep, at).counter, isNull);
      final hundreds = fixture('fronius_powerflow_non_hybrid.json');
      ((hundreds['Body'] as Map)['Data'] as Map)['Site']['E_Total'] = 11197300;
      expect(FroniusSolarApiReader.parse(hundreds, at).counter!.stepWh, 100);
    });

    test('OpenDTU: YieldTotal, as old as the inverter heard longest ago', () {
      Map<String, dynamic> dtu(List<Map> inv, {Object? unit = 'kWh'}) =>
          fixture('opendtu_livedata_status.json')
            ..['inverters'] = inv
            ..['total']['YieldTotal']['u'] = unit;
      Map inv(int age, {num rel = 100, num abs = 800, bool poll = true}) => {
            'data_age': age,
            'limit_relative': rel,
            'limit_absolute': abs,
            'poll_enabled': poll
          };
      expect(OpenDtuReader.parse(dtu([]), at).counter, isNull);
      final c = OpenDtuReader.parse(dtu([inv(30), inv(1800)]), at).counter!;
      expect(c.wh, 412500);
      expect(c.stepWh, 1);
      expect(c.at, at.subtract(const Duration(minutes: 30)));
      expect(c.limitW, isNull);
      expect(
          OpenDtuReader.parse(dtu([inv(30), inv(99999, poll: false)]), at)
              .counter!
              .at,
          at.subtract(const Duration(seconds: 30)));
      expect(
          OpenDtuReader.parse(dtu([inv(3, rel: 50, abs: 400)]), at)
              .counter!
              .limitW,
          400);
      expect(
          OpenDtuReader.parse(dtu([inv(3)], unit: 'Wh'), at).counter, isNull);
      expect(
          OpenDtuReader.parse(dtu([{'poll_enabled': true}]), at).counter,
          isNull,
          reason: 'nobody knows how old it is');
    });

    test('SunSpec: 103 (scaled), 113 (float), 701 (64 bits); not hybrids', () {
      SunSpecValues read(int id, int length, Map<int, int> at) {
        final v = SunSpecValues();
        final r = List<int>.filled(length + 2, 0x8000);
        r[0] = id;
        r[1] = length;
        at.forEach((i, x) => r[i] = x);
        readSunSpecModel(SunSpecModel(id, 40070, length), r, v);
        return v;
      }

      final v103 = read(103, 50, {24: 0x0007, 25: 0xA120, 26: 1, 38: 5});
      expect(v103.inverterWh, 5000000);
      expect(v103.inverterWhStep, 10);
      final r = SunSpecReader.toReading(v103, at, 'SMA');
      expect(r.counter!.wh, 5000000);
      expect(r.counter!.heldBack, isTrue);
      v103.hasStorage = true;
      expect(SunSpecReader.toReading(v103, at, 'SMA').counter, isNull);

      final f = ByteData(4)..setFloat32(0, 40000000);
      final v113 =
          read(113, 60, {32: f.getUint16(0), 33: f.getUint16(2), 38: 4});
      expect(v113.inverterWh, 40000000);
      expect(v113.inverterWhStep, inInclusiveRange(2, 5));

      final v701 = read(701, 153,
          {4: 4, 19: 0, 20: 0, 21: 0x0007, 22: 0xA120, 120: 0xFFFF});
      expect(v701.inverterWh, closeTo(50000, 0.01));
      expect(v701.throttled, isTrue);
      final none = read(701, 153, {
        for (var i = 19; i < 23; i++) i: 0xFFFF,
        120: 0,
      });
      expect(none.inverterWh, isNull);
      // Four registers more, and only when the counter is asked for.
      expect(sunSpecNeeded(701), 117);
      expect(sunSpecNeeded(701, counter: true), 121);
      expect(sunSpecNeeded(103, counter: true), sunSpecNeeded(103));
    });

    test('SunStrong: pv_en in kWh', () {
      final r = SunStrongPvsReader.parse({
        '/sys/livedata/pv_p': '0',
        '/sys/livedata/pv_en': '40747.87',
      }, at);
      expect(r.counter!.wh, closeTo(40747870, 1));
      expect(r.counter!.stepWh, closeTo(10, 0.001));
      expect(r.counter!.atPanels, isTrue);
    });

    test('ECHONET Lite: 0xE1 of every solar unit, or none', () {
      LiveReading of(Map<int, List<int>> e1) => EchonetLiteReader.fromInstances({
            for (final i in [1, 2]) (0x02, 0x79, i, 0xE0): [0, 0],
            for (final e in e1.entries)
              (0x02, 0x79, e.key, kEchonetGenerated): e.value,
          }, at);
      expect(of({1: [0, 0x4C, 0x4B, 0x40], 2: [0, 0, 0x03, 0xE8]}).counter!.wh,
          5001000);
      expect(of({1: [0, 0x4C, 0x4B, 0x40]}).counter, isNull);
      expect(
          of({1: [0, 0x4C, 0x4B, 0x40], 2: [0xFF, 0xFF, 0xFF, 0xFE]}).counter,
          isNull);
    });

    test('Home Assistant: what the owner put under solar production', () {
      LiveReading of(Object state,
              {String unit = 'kWh', String? to = 'sensor.pv_total'}) =>
          HomeAssistantReader.parse({
            'energy_sources': [
              {
                'type': 'solar',
                'stat_rate': 'sensor.pv',
                'stat_energy_from': ?to,
              }
            ]
          }, [
            {
              'entity_id': 'sensor.pv',
              'state': '0',
              'attributes': {'unit_of_measurement': 'W'}
            },
            {
              'entity_id': 'sensor.pv_total',
              'state': state,
              'last_updated': '2027-05-20T19:00:00.000000+00:00',
              'last_reported': '2027-05-20T19:20:00.000000+00:00',
              'attributes': {'unit_of_measurement': unit}
            },
          ], at);
      final c = of('5012.34').counter!;
      expect(c.wh, closeTo(5012340, 0.01));
      expect(c.stepWh, closeTo(10, 0.001));
      expect(c.at, DateTime.utc(2027, 5, 20, 19, 20));
      expect(of('5.01234', unit: 'MWh').counter!.wh, closeTo(5012340, 0.01));
      expect(of('unavailable').counter, isNull);
      expect(of('5012', unit: 'm³').counter, isNull);
      expect(of('5012', to: null).counter, isNull);
    });

    test('FENECON: one question more, only when asked; without it as before',
        () async {
      allowTestLoopback();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      final asked = <String>[];
      var status = 200;
      server.listen((rq) async {
        final ch = rq.uri.path.replaceFirst('/rest/channel/', '');
        asked.add(ch);
        final energy = ch == kFeneconEnergyChannel;
        if (energy) rq.response.statusCode = status;
        rq.response.write(jsonEncode({
          'address': ch,
          'unit': energy ? 'Wh_Σ' : 'W',
          'value': energy ? 5012340 : 10
        }));
        await rq.response.close();
      });
      FeneconReader reader() => FeneconReader('127.0.0.1', port: server.port);
      expect((await reader().read()).counter, isNull);
      expect(asked, kFeneconChannels);
      askPanelCounter = true;
      addTearDown(() => askPanelCounter = false);
      final r = await reader().read();
      expect(r.counter!.wh, 5012340);
      expect(r.counter!.atPanels, isTrue);
      status = 500;
      final without = await reader().read();
      expect(without.counter, isNull);
      expect(without.pvW, 10);
    });
  });

  group('the live service', () {
    final fronius = DeviceConfig(
        protocol: DeviceProtocol.froniusSolarApi,
        host: '192.168.1.5',
        label: 'Fronius',
        addedAt: '2027-05-01');
    late List<bool> asked;
    late List<PanelRound> rounds;
    setUp(() {
      deviceLinkOn = true;
      asked = [];
      rounds = [];
    });

    Future<void> polls(LiveService live, List<DateTime> when) async {
      for (final t in when) {
        await withClock(Clock.fixed(t), () async {
          if (live.running) {
            await live.pollOnce();
          } else {
            live.start(DevicesConfig([fronius]),
                panelKwp: 4, place: (52.1, 5.1));
            await pumpEventQueue();
          }
        });
      }
      live.stop();
    }

    LiveService service({bool on = true, bool held = false}) => LiveService(
        readers: (_) => _Counting(asked, held: held), inForeground: () => true)
      ..onPanelRound = () => on ? (r) async => rounds.add(r) : null;

    testWidgets('off: nothing asked and nothing handed over', (t) async {
      await t.runAsync(() => polls(service(on: false), [at, at]));
      expect(asked, [false, false]);
      expect(rounds, isEmpty);
    });

    testWidgets('on: after sunset, at most every ten minutes', (t) async {
      await t.runAsync(() => polls(service(), [
            DateTime.utc(2027, 5, 20, 12),
            at,
            at.add(const Duration(seconds: 10)),
            at.add(const Duration(minutes: 9)),
            at.add(const Duration(minutes: 11)),
          ]));
      expect(asked, [false, true, false, false, true]);
      expect(rounds.length, 2);
      expect(rounds.first.counters.single.counter.wh, 5000000);
      expect(askPanelCounter, isFalse);
    });

    testWidgets('by day only an inverter that is held back, once', (t) async {
      final noon = DateTime.utc(2027, 5, 20, 12);
      await t.runAsync(() => polls(service(held: true),
          [noon, noon.add(const Duration(seconds: 10))]));
      expect(asked, [false, false]);
      expect(rounds.single.heldBack, isTrue);
    });
  });
}
