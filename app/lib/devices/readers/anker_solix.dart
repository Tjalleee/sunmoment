// Anker SOLIX (20 December 2026; every device with a documented local interface
// that adds value): an Anker SOLIX Solarbank Max AC / Max / XE AC / XE /
// Solarbank 4 E5000 Pro home battery, or an Anker SOLIX Smart Meter Gen 2, over
// local Modbus TCP, read only.
// [P] Anker's own MIT-licensed Home Assistant integration
// github.com/anker-charging/ha-anker-solix-official ("Copyright (c) 2026
// Anker Innovations"; Anker's page anker-webview-eu.anker.com/home-assistant:
// "based on the Home Assistant integration officially supported by Anker"),
// commit 4fc7535 (24 Nov 2026), read 20 Dec 2026:
//   README: in the Anker app, device → gear → "Three-Party Control
//   Settings" → "Modbus TCP" on; port 502 ("standard Modbus port").
//   custom_components/anker_solix_official/config/
//   8fcbb87c….yaml (Solarbank Max AC / XE AC), 482b2e95….yaml (Max / XE),
//   3c176e10….yaml (XE), 58f01327….yaml (4 E5000 Pro), all the same
//   addresses: "input: read_input_registers (function code 04) - for RO
//   registers", batch range input 10000-10050, and
//     10002 pv_power             INT32 W  "PV power = sum of PCS PV
//                                         power(10002) + third-party PV
//                                         power(10004)"
//     10004 third_party_pv_power INT32 W
//     10008 battery power        INT32 W  "discharging power (positive
//           values from register)", "charging power (negative values
//           from register become positive)" → batteryW as it is
//     10012 grid power           INT32 W  "Grid import power - shows power
//           imported from grid (positive values from register)" → gridW
//           as it is
//     10014 battery_soc          UINT16 %
//     32768 device_model         STRING, 5 registers
//   config/42bcf12f….yaml (Smart Meter Gen 2): batch 10620-10647 (legacy
//   format = input), 10644 primary_total_active_power INT32 W. The sign is
//   NOT stated there: + is taken as from the grid and the user can turn
//   it around (flip), as IAMMETER; the test report shows the sign.
//   modbus_client.py: "Big-endian: registers[0] is high 16-bit,
//   registers[1] is low 16-bit" → WordOrder.highFirst. No unit id is
//   passed (pymodbus default 1). const.py: SCAN_INTERVAL = 5 (s).
// Anker's Modbus PDF on support.ankersolix.com did not render (JavaScript
// portal), so the addresses come from Anker's code, not the PDF.
// Function 0x04 only, through ModbusTcpClient; never a write (Anker's
// README: "Avoid changing the same parameter in both places"). The serial
// number (10100, 10702) is never read; only the model text is kept for the
// test report. The Smart Plug Gen 2 (30030) is not read: plug power has no
// field in LiveReading.
library;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';

const kAnkerSolixPort = 502;
const kAnkerSolixUnit = 1;

/// The first storage register read (pv_power) and how many: 10002–10014.
const kAnkerStorageStart = 10002;
const kAnkerStorageCount = 13;

/// Smart Meter Gen 2: primary_total_active_power, INT32.
const kAnkerMeterPower = 10644;

/// device_model, STRING of 5 registers.
const kAnkerModel = 32768;

/// Which Anker device: a battery (Solarbank / XE) or the Smart Meter Gen 2.
/// Null in the reader: try the battery first, then the meter.
enum AnkerSolixKind { storage, meter }

class AnkerSolixReader
    implements DeviceReader, DeviceInfoSource, DeviceUnitSource {
  final String host;
  final int port;
  final int unit;
  final AnkerSolixKind? kind;

  /// Turns the Smart Meter's sign around (its sign is not documented).
  final bool flip;
  final DateTime Function() now;
  AnkerSolixReader(
    this.host, {
    int? port,
    int? unit,
    this.kind,
    this.flip = false,
    DateTime Function()? now,
  }) : port = port ?? kAnkerSolixPort,
       unit = unit ?? kAnkerSolixUnit,
       now = now ?? clock.now;

  @override
  String get source => 'Anker SOLIX';

  @override
  int? foundUnit;

  @override
  final Map<String, String> info = {};

  /// Verbeteringen B32: which kind answered, per device (host:port/unit).
  static final Map<String, AnkerSolixKind> _kindFor = {};

  /// Tests start every case clean.
  @visibleForTesting
  static void resetKnown() => _kindFor.clear();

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
        return await c.readInputRegisters(unit, a, n);
      } on ModbusException catch (e) {
        if (e.code == 0x02) return null;
        rethrow;
      }
    }

    // Verbeteringen B32: the model only for the test report, and the
    // kind that answered before first (per device), so a live round is
    // one request instead of up to three.
    if (inDeviceTest) {
      final model = await opt(kAnkerModel, 5);
      final m = model == null ? null : modelText(model);
      if (m != null) info['model'] = m;
    }
    final at = '$host:$port/$unit';
    final known = kind ?? _kindFor[at];
    final order = switch (known) {
      AnkerSolixKind.meter =>
        kind == null ? const [AnkerSolixKind.meter, AnkerSolixKind.storage]
            : const [AnkerSolixKind.meter],
      AnkerSolixKind.storage =>
        kind == null ? const [AnkerSolixKind.storage, AnkerSolixKind.meter]
            : const [AnkerSolixKind.storage],
      null => const [AnkerSolixKind.storage, AnkerSolixKind.meter],
    };
    List<int>? storage;
    List<int>? meter;
    for (final k in order) {
      if (k == AnkerSolixKind.storage) {
        storage = await opt(kAnkerStorageStart, kAnkerStorageCount);
        if (storage != null) break;
      } else {
        meter = await opt(kAnkerMeterPower, 2);
        if (meter != null) break;
      }
    }
    final r = parse(now().toUtc(), storage: storage, meter: meter, flip: flip);
    if (storage != null) _kindFor[at] = AnkerSolixKind.storage;
    if (meter != null) _kindFor[at] = AnkerSolixKind.meter;
    foundUnit = unit;
    return r;
  }

  /// [storage]: the 13 input registers 10002–10014 of a Solarbank / XE;
  /// [meter]: the 2 input registers 10644–10645 of a Smart Meter Gen 2.
  /// [flip] only turns the meter's grid value around (the battery's signs
  /// are documented by Anker).
  static LiveReading parse(
    DateTime atUtc, {
    List<int>? storage,
    List<int>? meter,
    bool flip = false,
  }) {
    if (storage != null && storage.length >= kAnkerStorageCount) {
      const o = WordOrder.highFirst;
      double? w(int i) => _w(s32(storage, i, o).toDouble());
      final pv1 = w(0); // 10002
      final pv2 = w(2); // 10004
      final pv = pv1 == null ? null : pv1 + (pv2 ?? 0);
      final soc = storage[12]; // 10014
      final r = LiveReading(
        at: atUtc,
        source: 'Anker SOLIX',
        pvW: pvOrZero(pv), // Verbeteringen B9
        batteryW: w(6), // 10008
        gridW: w(10), // 10012
        batterySocPct: soc > 100 ? null : soc.toDouble(),
      );
      if (r.pvW == null &&
          r.batteryW == null &&
          r.gridW == null &&
          r.batterySocPct == null) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
      }
      return r;
    }
    if (meter != null && meter.length >= 2) {
      final g = _w(s32(meter, 0, WordOrder.highFirst).toDouble());
      if (g == null) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
      }
      return LiveReading(
        at: atUtc,
        source: 'Anker SOLIX',
        gridW: flip ? -g : g,
      );
    }
    throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
  }

  /// The model text of [regs] (two ASCII bytes per register, high byte
  /// first), without spaces and NULs; null when not printable.
  static String? modelText(List<int> regs) {
    final b = <int>[
      for (final r in regs) ...[r >> 8, r & 0xFF],
    ].where((c) => c != 0).toList();
    if (b.isEmpty || b.any((c) => c < 0x20 || c > 0x7E)) return null;
    final s = String.fromCharCodes(b).trim();
    return s.isEmpty ? null : s;
  }

  static double? _w(double v) => v.isFinite && v.abs() <= 100000 ? v : null;
}
