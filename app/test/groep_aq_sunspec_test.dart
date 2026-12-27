// The SunSpec models read since 25 December 2026 (sunspec_map.dart): float
// inverters and meters, 160, 701, 713 and 714, a meter's own Common block,
// SolarEdge's meter at the grid connection and the state at night.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/modbus/sunspec_map.dart';
import 'package:sunmoment/devices/readers/sunspec_reader.dart';
import 'package:sunmoment/ui/devices_screen.dart';

import 'review_reader_test_support.dart';

const _na = 0x8000;
int _i(int v) => v & 0xFFFF;
List<int> _f(double v) {
  final d = ByteData(4)..setFloat32(0, v);
  return [d.getUint16(0), d.getUint16(2)];
}

List<int> _text(String s, int regs) => [
      for (var i = 0; i < regs; i++)
        ((i * 2 < s.length ? s.codeUnitAt(i * 2) : 0) << 8) |
            (i * 2 + 1 < s.length ? s.codeUnitAt(i * 2 + 1) : 0),
    ];

/// A model of [length] registers after ID and L, with [at] filled in.
List<int> _model(int id, int length, Map<int, List<int>> at) {
  final r = List<int>.filled(length + 2, 0)
    ..[0] = id
    ..[1] = length;
  at.forEach((o, v) => r.setAll(o, v));
  return r;
}

List<int> _common(String maker, String model, {String option = ''}) =>
    _model(1, 65, {
      2: _text(maker, 16),
      18: _text(model, 16),
      34: _text(option, 8),
      50: _text('serial of $model', 16),
    });

Map<int, int> _chain(List<List<int>> models) {
  final r = [...kSunSpecMarker, for (final m in models) ...m, 0xFFFF, 0];
  return {for (var i = 0; i < r.length; i++) 40000 + i: r[i]};
}

Future<(LiveReading, SunSpecReader)> _read(List<List<int>> models,
    {String? brand, bool flip = false, void Function(Map<int, int>)? edit}) async {
  final regs = _chain(models);
  edit?.call(regs);
  final port = await fakeRegisters(regs);
  final r = SunSpecReader('127.0.0.1',
      ports: [port], unitIds: [1], brand: brand, flip: flip);
  return (await r.read(), r);
}

// SE3500H as printed in the README of github.com/nmakel/solaredge_modbus
// (read 25 December 2026): power_ac 21413, scale -1, status 4.
final _se = _model(103, 50, {
  14: [21413, _i(-1)],
  38: [4],
});

List<int> _meter(int w, {int id = 203}) => _model(id, 105, {
      18: [_i(w)],
      22: [0],
    });

void main() {
  test("a meter's own Common block does not replace the inverter's", () async {
    final (r, reader) = await _read([
      _common('SolarEdge ', 'SE3500H'),
      _se,
      _common('WattNode', 'WNC-3Y-400', option: 'Export+Import'),
      _meter(0),
    ]);
    expect(reader.info['manufacturer'], 'SolarEdge');
    expect(reader.info['model'], 'SE3500H');
    expect(r.source, 'SolarEdge');
    expect(r.pvW, closeTo(2141.3, 0.01));
  });

  group('SolarEdge: the meter at the grid connection', () {
    List<List<int>> chain(int w, String option) => [
          _common('SolarEdge ', 'SE3500H'),
          _se,
          _common('SolarEdge', 'SE-MTR-3Y', option: option),
          _meter(w),
        ];
    test('plus is feeding in; the user can turn it around', () async {
      final c = chain(1200, 'Export+Import');
      expect((await _read(c, brand: 'SolarEdge')).$1.gridW, -1200);
      expect((await _read(c, brand: 'SolarEdge', flip: true)).$1.gridW, 1200);
      final from = chain(-350, 'Export+Import');
      expect((await _read(from, brand: 'SolarEdge')).$1.gridW, 350);
      expect((await _read(chain(0, 'Export+Import'), brand: 'SolarEdge'))
          .$1.gridW, 0);
      expect(DeviceBrand.solarEdge.canFlip, isTrue);
      final d = DeviceConfig(
          protocol: DeviceProtocol.sunspecTcp,
          host: '192.168.1.9',
          label: 'SolarEdge',
          flipSign: true,
          addedAt: '2026-12-25');
      expect((readerFor(d)! as SunSpecReader).flip, isTrue);
    });
    test('a production or consumption meter is not the grid', () async {
      for (final o in ['Production', 'consumption', '']) {
        expect((await _read(chain(1200, o), brand: 'SolarEdge')).$1.gridW,
            isNull, reason: o);
      }
    });
    test("another maker's meter has no known sign: no value", () async {
      expect((await _read(chain(1200, 'Export+Import'), brand: 'KOSTAL'))
          .$1.gridW, isNull);
    });
    test('the second meter counts when the first is a production meter',
        () async {
      final (r, _) = await _read([
        _common('SolarEdge ', 'SE3500H'),
        _se,
        _common('SolarEdge', 'M1', option: 'Production'),
        _meter(2100),
        _common('SolarEdge', 'M2', option: 'Export+Import'),
        _meter(900),
      ], brand: 'SolarEdge');
      expect(r.gridW, -900);
    });
  });

  test('SLEEPING without a power value is 0 W', () async {
    final (r, _) = await _read([
      _common('SolarEdge ', 'SE3500H'),
      _model(103, 50, {14: [_na, _na], 38: [2]}),
    ]);
    expect(r.pvW, 0);
    expect(r.inverterFault, isFalse);
  });

  // 0x42F6CCCD = 123.4 W: the float example in APsystems' "SunSpec Modbus"
  // Rev 3.3 (read 25 December 2026).
  test('float inverters 111-113; NaN is no value', () async {
    for (final id in [111, 112, 113]) {
      final (r, _) = await _read([
        _common('Fronius', 'GEN24'),
        _model(id, 60, {22: [0x42F6, 0xCCCD], 48: [4]}),
      ]);
      expect(r.pvW, closeTo(123.4, 0.001), reason: '$id');
    }
    final (r, _) = await _read([
      _common('Fronius', 'GEN24'),
      _model(113, 60, {22: [0x7FC0, 0], 48: [4]}),
    ]);
    expect(r.pvW, isNull);
  });

  // model_111.json: St @48; @38 is the DC power, whose first register is
  // never a state.
  test('float inverters: the state stands at 48, after the DC power', () async {
    for (final (st, fault) in [(4, false), (7, true)]) {
      final (r, _) = await _read([
        _common('Fronius', 'GEN24'),
        _model(113, 60, {22: _f(900), 38: _f(950), 48: [st]}),
      ]);
      expect(r.pvW, 900);
      expect(r.inverterFault, fault, reason: '$st');
    }
    final (night, _) = await _read([
      _common('Fronius', 'GEN24'),
      _model(113, 60, {22: [0x7FC0, 0], 38: [0x7FC0, 0], 48: [2]}),
    ]);
    expect(night.pvW, 0, reason: 'asleep');
  });

  test('both forms of one inverter in a chain are never added', () async {
    final (r, _) = await _read([
      _common('APsystems', 'DS3'),
      _model(101, 50, {14: [123, 0], 38: [4]}),
      _model(111, 60, {22: [0x42F6, 0xCCCD], 48: [4]}),
    ]);
    expect(r.pvW, 123);
  });

  test('a float meter (211-214) counts like a whole-number one', () async {
    for (final id in [211, 212, 213, 214]) {
      final (r, _) = await _read([
        _common('SolarEdge', 'SE'),
        _common('SolarEdge', 'M', option: 'Export + Import'),
        _model(id, 124, {28: _f(-640.5)}),
      ], brand: 'SolarEdge');
      expect(r.gridW, 640.5, reason: '$id');
    }
  });

  group('model 701', () {
    List<int> m701(int w, int state) => _model(701, 153, {
          4: [state],
          10: [_i(w)],
          116: [1],
        });
    test('power and state', () async {
      expect((await _read([m701(321, 3)])).$1.pvW, 3210);
      expect((await _read([m701(_na, 1)])).$1.pvW, 0);
      expect((await _read([m701(_na, 7)])).$1.pvW, 0);
      expect((await _read([m701(_na, 3)])).$1.pvW, isNull);
      expect((await _read([m701(0, 6)])).$1.inverterFault, isTrue);
      expect((await _read([m701(0, 3)])).$1.inverterFault, isNot(true));
    });
    test('with storage: charge from 713, panels from the PV ports of 714',
        () async {
      List<int> port(int type, int w) => [
            type, ...List.filled(11, 0), _i(w), ...List.filled(12, 0),
          ];
      List<int> m714(List<List<int>> ports) =>
          _model(714, 18 + 25 * ports.length, {
            4: [ports.length],
            17: [0],
            20: [for (final p in ports) ...p],
          });
      final m713 = _model(713, 7, {4: [655], 7: [0, _i(-1)]});
      final (r, _) = await _read([
        m701(100, 3),
        m713,
        m714([port(0, 1500), port(0, 700), port(1, -1200)]),
      ]);
      expect(r.pvW, 2200);
      expect(r.batterySocPct, 65.5);
      expect(r.batteryW, isNull);
      // A port without a value: no sum that is too low.
      final (h, _) = await _read([
        m701(100, 3), m713, m714([port(0, 1500), port(0, _na)]),
      ]);
      expect(h.pvW, isNull);
    });
  });

  group('Fronius with a battery: model 160', () {
    List<int> m160(List<int> w) => _model(160, 8 + 20 * w.length, {
          4: [0],
          8: [w.length],
          for (var i = 0; i < w.length; i++) 10 + 20 * i + 11: [w[i]],
        });
    final m124 = _model(124, 24, {8: [80], 22: [0]});
    final inv = _model(113, 60, {22: _f(900), 48: [4]});
    test('panels, charging and discharging apart', () async {
      final (r, _) = await _read(
          [_common('Fronius', 'GEN24'), inv, m160([1500, 800, 1300, 0]), m124]);
      expect(r.pvW, 2300);
      expect(r.batteryW, -1300);
      expect(r.batterySocPct, 80);
      final (d, _) = await _read(
          [_common('Fronius', 'GEN24'), inv, m160([0, 0, 0, 950]), m124]);
      expect(d.pvW, 0);
      expect(d.batteryW, 950);
    });
    test('another maker or number of blocks: no guess', () async {
      for (final c in [
        [_common('Other', 'X'), inv, m160([1500, 800, 1300, 0]), m124],
        [_common('Fronius', 'X'), inv, m160([1500, 800]), m124],
        [_common('Fronius', 'X'), inv, m160([1500, 0xFFFF, 0, 0]), m124],
      ]) {
        expect((await _read(c)).$1.pvW, isNull);
      }
    });
  });

  test('one model the device refuses does not cost the others', () async {
    final (r, _) = await _read([
      _common('Other', 'X'),
      _se,
      _meter(5),
    ], edit: (regs) => regs.remove(40002 + 67 + 52 + 30));
    expect(r.pvW, closeTo(2141.3, 0.01));
    final regs = _chain([_se])..remove(40002 + 20);
    final port = await fakeRegisters(regs);
    await expectLater(
        SunSpecReader('127.0.0.1', ports: [port], unitIds: [1]).read(),
        throwsA(isA<DeviceException>()));
  });
}
