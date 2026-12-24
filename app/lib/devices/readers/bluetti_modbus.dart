// BLUETTI (20 December 2026; every device with a documented local interface
// that adds value): a BLUETTI Balco (260/500, "BalcoXX (inverter+battery)"),
// EBOX or S Meter over Modbus TCP, function 0x03 (Read Holding Registers) only,
// read only.
// [P] BLUETTI's own repository github.com/bluetti-official/bluetti-modbus-
//   tcp-slave (commit cee4c98 of 3 Sep 2026, read 20 Dec 2026). README:
//   "The username is "admin", and the password is the Bluetti APP
//   password"; "Switch to the Settings→Modbus TCP page, turn on Enable,
//   and set the Port to 502"; "The device's slave address is 1 by
//   default. Use the Modbus register addresses provided in the table for
//   reading data." The addresses below are used as written in the table.
//   doc/Bluetti-Open-Modbus-TCP-register-list.xlsx ("Cassandra Protocol"
//   V1.2 2026.08.07), sheets BalcoXX and EBOX:
//     50004 2 "PV Power (Total)" uint "Total PV power" 1W → pvW
//     50006 2 "Grid Power (Total)" int "Total power of the grid" 1W
//       → gridW (no sign stated for the total)
//     51002 1 "Total Pack Voltage" uint 0.1V
//     51003 1 "Total Pack Current" uint 0.1A (unsigned)
//     51004 1 "Total Pack SOC" uint 0~100 % → batterySocPct
//     51006 1 "Total Pack Charging Status" enum "0:Idle 1:Charging
//       2:Discharging" → batteryW = V × I, + when 2, − when 1, 0 when 0.
//   Sheet Meter (S Meter): 55111 "Status" "bit2:Online status，0：offline；
//   1：online"; 55158 2 "Total active power" float32 kW → gridW × 1000.
//   Overview: "Register Data principle: Little-end storage; Modbus
//   Protocol transmission principle: Big-end transmission." Read as: each
//   register big-endian on the wire, a 32-bit value stored little end
//   first, i.e. low word first (WordOrder.lowFirst, the default); the
//   sheet does not spell the word order out, so it is configurable per
//   link ([order]). Koppel-9 D (23 Dec 2026): registers captured from a
//   real Balco 260 (Home Assistant core, tests/components/bluetti_modbus/
//   fixtures, Apache-2.0) have 50004 = 57, 50005 = 0 and HA shows "total
//   PV input power 57": low word first is right; grid 50006 = 90 is HA's
//   "grid input power 90" (+ taken). test/koppel9_real_answers_test.dart.
// SIGN of the grid: the per-phase registers 50235/50238/50241 say "For the
// devices which have feed-in function: pruchasing electricity is
// positive, and feeding electricity is negative"; the totals 50006 and
// 55158 state no sign. So + is taken as from the grid and the user can
// turn it around ([flipGrid]); the test report shows the sign.
// A register the model does not have (exception 0x02) is left out. Never a
// write (57001+ are Read/Write and are never touched). Not kept: the SN
// registers 50206/51206/53007, model strings, versions.
library;

import 'dart:typed_data';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';

const kBluettiUnit = 1;

/// What is at the address.
enum BluettiKind {
  /// Balco / EBOX: inverter and battery (50001+, 51001+).
  inverter,

  /// The S Meter (55101+): the grid meter.
  meter,
}

class BluettiModbusReader implements DeviceReader, DeviceUnitSource {
  final String host;
  final int port;
  final int unit;
  final BluettiKind kind;
  final WordOrder order;
  final bool flipGrid;
  final DateTime Function() now;
  BluettiModbusReader(
    this.host, {
    int? port,
    int? unit,
    this.kind = BluettiKind.inverter,
    WordOrder? order,
    this.flipGrid = false,
    DateTime Function()? now,
  }) : port = port ?? 502,
       unit = unit ?? kBluettiUnit,
       order = order ?? WordOrder.lowFirst,
       now = now ?? clock.now;

  @override
  String get source => 'BLUETTI';

  @override
  int? foundUnit;

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final c = await ModbusTcpClient.connect(host, port);
    try {
      return await _read(c).timeout(
        timeout,
        onTimeout: () =>
            throw const DeviceException(DeviceFault.unreachable, 'timeout'),
      );
    } finally {
      c.close();
    }
  }

  Future<LiveReading> _read(ModbusTcpClient c) async {
    Future<List<int>?> opt(int a, int n) async {
      try {
        return await c.readHoldingRegisters(unit, a, n);
      } on ModbusException catch (e) {
        if (e.code == 0x02) return null;
        rethrow;
      }
    }

    final LiveReading r;
    if (kind == BluettiKind.meter) {
      final status = await opt(55111, 1);
      final total = await opt(55158, 2);
      r = parseMeter(
        status,
        total,
        now().toUtc(),
        order: order,
        flipGrid: flipGrid,
      );
    } else {
      final inv = await opt(50004, 4);
      final pack = await opt(51002, 5);
      r = parseInverter(
        inv,
        pack,
        now().toUtc(),
        order: order,
        flipGrid: flipGrid,
      );
    }
    foundUnit = unit;
    return r;
  }

  /// [inv]: registers 50004–50007 (PV u32, grid s32), or null;
  /// [pack]: registers 51002–51006, or null.
  static LiveReading parseInverter(
    List<int>? inv,
    List<int>? pack,
    DateTime atUtc, {
    WordOrder order = WordOrder.lowFirst,
    bool flipGrid = false,
  }) {
    double? pv, grid, bat, soc;
    if (inv != null && inv.length >= 4) {
      pv = u32(inv, 0, order).toDouble();
      final g = s32(inv, 2, order).toDouble();
      grid = flipGrid ? -g : g;
    }
    if (pack != null && pack.length >= 5) {
      final v = pack[0] / 10, a = pack[1] / 10;
      soc = pack[2].toDouble();
      bat = switch (pack[4]) {
        0 => 0.0,
        1 => -(v * a),
        2 => v * a,
        _ => null,
      };
    }
    final r = LiveReading(
      at: atUtc,
      source: 'BLUETTI',
      pvW: pv,
      gridW: grid,
      batteryW: bat,
      batterySocPct: soc,
    );
    if (r.pvW == null &&
        r.gridW == null &&
        r.batteryW == null &&
        r.batterySocPct == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    return r;
  }

  /// [status]: register 55111; [total]: registers 55158–55159 (float32
  /// kW).
  static LiveReading parseMeter(
    List<int>? status,
    List<int>? total,
    DateTime atUtc, {
    WordOrder order = WordOrder.lowFirst,
    bool flipGrid = false,
  }) {
    if (status != null && status.isNotEmpty && status.first & 0x4 == 0) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'meter offline');
    }
    if (total == null || total.length < 2) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    final b = ByteData(4)..setUint32(0, u32(total, 0, order));
    final kw = b.getFloat32(0);
    final w = kw * 1000;
    if (!w.isFinite || w.abs() > kLiveMaxW) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'BLUETTI S Meter', gridW: flipGrid ? -w : w);
  }
}
