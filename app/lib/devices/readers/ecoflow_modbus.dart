// ECOFLOW STREAM (20 December 2026; every device with a documented local
// interface that adds value): an EcoFlow STREAM 5000 / STREAM AC 5000 over
// Modbus TCP, function 0x03 (Read Holding Registers) only, read only.
// [P] EcoFlow's own integration, github.com/ecoflow-oasis-official/
//   ha-ecoflow-official (MIT, "Copyright (c) 2025 EcoFlow Inc.", commit
//   7744eb1 of 17 Nov 2026, read 20 Dec 2026). README: "connects to
//   EcoFlow inverters via Modbus TCP"; "the Modbus TCP switch is enabled
//   in the EcoFlow App. This switch is disabled by default."
//   const.py: DEFAULT_PORT = 502, DEFAULT_UNIT_ID = 1,
//   DEFAULT_ADDRESS_OFFSET = 40001; modbus_client.py
//   `_pdu_address(offset)`: "return offset + self.address_offset", read
//   with read_holding_registers. So the address on the wire is
//   40001 + the schema offset ([addressOffset], configurable as in their
//   config flow).
//   registers_schema.py, region "S2. System Energy Flow", products
//   "PowerOcean", "STREAM 5000", "STREAM AC 5000":
//     0x0206 "System consumption power" FLOAT W (not used)
//     0x0208 "System grid power"        FLOAT W → gridW
//     0x020A "System PV power"          FLOAT W → pvW
//     0x020C "System battery power"     FLOAT W → batteryW
//     0x020E "System SOC"               UINT16 % → batterySocPct
//   0x1001 "System master flag" UINT16 (D1. Device Info, STREAM only);
//   system.py: the system values are "fed by whichever member is
//   currently master" (_stream_role == 1). A member that says 0 is not
//   the master: its system values are not used (unknownAnswer
//   'not master'); a device without the register (0x02) is read as is.
//   FLOAT: modbus_client.py `struct.unpack(">f", struct.pack(">HH",
//   words[0], words[1]))`: IEEE-754, high word first.
// SIGNS: the repository documents none, but EcoFlow's own "Local API ·
// Modbus Integration Guide" does (cdn-fe.ecoflow.com/69dc953de3f384f942
// 57f6a2/20261117/local-api.html, read 23 Dec 2026 for Koppel-9 D):
//   "System grid power + Import / − Export"; register 40521 "System grid
//   power": "Positive for grid import; negative for grid export."
//   "System battery power + Charge / − Discharge"; register 40525:
//   "Positive for charging; negative for discharging."
// (40521 = 40001 + 0x0208 and 40525 = 40001 + 0x020C: the address offset
// above is right.) So grid is used as it is, and the battery is turned
// round (the app's battery + is discharging). Until 23 Dec 2026 this
// reader took battery + as discharging: wrong, fixed. The user can still
// turn either around ([flipGrid], [flipBattery]); the test report shows
// them. The same guide: "FLOAT … IEEE 754 single precision, high word
// first". A negative PV value is no value.
// Their integration also writes a heartbeat register (0x025F) every 20 s
// for control; this reader never writes anything, and only reads. Not
// kept: the serial, the system group id. Discovery: mDNS
// `_ecoflow._tcp` (TXT model, serial) per the repo; not done here.
library;

import 'dart:typed_data';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';

const kEcoflowUnit = 1;
const kEcoflowAddressOffset = 40001;

/// The schema offsets read (added to the address offset).
const kEcoflowMasterFlag = 0x1001;
const kEcoflowFlowStart = 0x0206; // through 0x020E: 9 registers
const kEcoflowFlowCount = 9;

class EcoflowModbusReader implements DeviceReader, DeviceUnitSource {
  final String host;
  final int port;
  final int unit;
  final int addressOffset;
  final bool flipGrid;
  final bool flipBattery;
  final DateTime Function() now;
  EcoflowModbusReader(
    this.host, {
    int? port,
    int? unit,
    int? addressOffset,
    this.flipGrid = false,
    this.flipBattery = false,
    DateTime Function()? now,
  }) : port = port ?? 502,
       unit = unit ?? kEcoflowUnit,
       addressOffset = addressOffset ?? kEcoflowAddressOffset,
       now = now ?? clock.now;

  @override
  String get source => 'EcoFlow';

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
    List<int>? master;
    try {
      master = await c.readHoldingRegisters(
        unit,
        addressOffset + kEcoflowMasterFlag,
        1,
      );
    } on ModbusException catch (e) {
      if (e.code != 0x02) rethrow;
    }
    if (master != null && master.first == 0) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'not master');
    }
    final regs = await c.readHoldingRegisters(
      unit,
      addressOffset + kEcoflowFlowStart,
      kEcoflowFlowCount,
    );
    final r = parse(
      regs,
      now().toUtc(),
      flipGrid: flipGrid,
      flipBattery: flipBattery,
    );
    foundUnit = unit;
    return r;
  }

  /// [regs]: the 9 registers from schema offset 0x0206 through 0x020E.
  static LiveReading parse(
    List<int> regs,
    DateTime atUtc, {
    bool flipGrid = false,
    bool flipBattery = false,
  }) {
    if (regs.length < kEcoflowFlowCount) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'short');
    }
    // Index in [regs] = schema offset − 0x0206.
    final grid = _f32(regs, 0x0208 - kEcoflowFlowStart);
    final pv = _f32(regs, 0x020A - kEcoflowFlowStart);
    final bat = _f32(regs, 0x020C - kEcoflowFlowStart);
    final soc = regs[0x020E - kEcoflowFlowStart].toDouble();
    final r = LiveReading(
      at: atUtc,
      source: 'EcoFlow',
      gridW: grid == null ? null : (flipGrid ? -grid : grid),
      pvW: pvOrZero(pv), // Verbeteringen B9
      // EcoFlow: + charging; ours: + discharging (see the header).
      batteryW: bat == null ? null : (flipBattery ? bat : -bat),
      batterySocPct: soc,
    );
    if (r.gridW == null &&
        r.pvW == null &&
        r.batteryW == null &&
        r.batterySocPct == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    return r;
  }

  /// IEEE-754 float32 at [i], high word first; null when not finite.
  static double? _f32(List<int> r, int i) {
    final b = ByteData(4)
      ..setUint16(0, r[i] & 0xFFFF)
      ..setUint16(2, r[i + 1] & 0xFFFF);
    final v = b.getFloat32(0);
    return v.isFinite ? v : null;
  }
}
