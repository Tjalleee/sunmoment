// Koppel-onderzoek F (20 Dec 2026), route A: a GoodWe hybrid inverter
// over Modbus TCP, read only. Only function 0x03 (Read Holding Registers,
// the read function GoodWe's document names: "03H: read") through the
// existing ModbusTcpClient; never 0x10 (GoodWe's write function).
//
// Source, the maker's own document (read 20 Dec 2026):
//   "【Simplified Version】Third-Party EMS Protocol MODBUS_V0.1.13"
//   (version log: V0.1.13, 2026-11-30),
//   https://en.goodwe.com/Ftp/EN/Downloads/GW_Third-Party-EMS-Protocol_MODBUS-EN.pdf
// [P] "This MODBUS RTU protocol applies to the communication between
//     GoodWe hybrid inverters series and the monitoring device. The
//     protocol can be used to read real-time operating data and fault
//     status of the inverter"
// [P] "Modbus TCP connection settings": "Port 502"; "Slave ID: Same as the
//     Modbus RTU slave address; default is 247"; "Noted: When using Modbus
//     TCP for access, the Modbus TCP function needs to be enabled via
//     SEMS+." (The owner can switch it on; confirmed by the maker, Dec 2026.)
// [P] §3.1.1: the request carries "The address of first register": the
//     register numbers below are sent as they are (no −1).
// [P] §2: a double word is sent in "Two separate forwarding, from the most
//     significant bit to the least significant bit" → high word first
//     (WordOrder.highFirst). The text is short, so the word order can be
//     set per link (`order`).
//
// Registers used (§8 "Read-only data (for monitoring)", No. / address /
// name / type / size / SF / unit):
//   117  35301  PV Total Power           U32 2 1 W    → pvW
//   107  35182  Battery1 Power           S32 2 1 W    "200ms Average"
//   108  35184  Battery1 Mode            U16 1        "0: No Battery, or
//                battery disconnected / 1: Standby, no discharging or
//                charging / 2: Discharging / 3: Charging"
//   142  37007  BMS1 SOC                 U16 1 1 %    → batterySocPct
//   123  36025  Meter Total Active Power S32 2 1 W    → gridW
//
// Signs:
//   - Battery: GoodWe does not state the sign of 35182, but it does give
//     the mode in 35184. So batteryW = |35182| with the sign from the
//     mode: Discharging → +, Charging → −, Standby → 0. Mode 0 (no
//     battery) → no battery values at all. Any other mode → batteryW left
//     out (nothing guessed).
//   - Grid: the document does not state the sign of 36025. Koppel-9 D
//     (23 Dec 2026) checked it against recorded answers of real inverters
//     in the MIT-licensed `goodwe` library (github.com/marcelblijleven/
//     goodwe, tests/sample/et/GW20K-ET_*.hex and tests/test_et.py): there
//     36025 = +1556 W while the library calls the same moment "Exporting"
//     and house load = PV 2095 + battery −153 − 1556 = 386 W. So + is FED
//     IN, − is taken from the grid: the reader turns it round. `flip`
//     turns it round once more for a meter mounted the other way
//     (GoodWe's own "meter test status 2: reverse").
//
// Left out on purpose: 35139 "AC Active Power" (it is the inverter's own
// on-grid power when the meter connection fails, so not always the grid),
// BMS2 (39005, …), energy totals, serial number, model name, safety
// country, error codes. Nothing that identifies the device is kept.
// Absent registers (exception 0x02, e.g. no meter or no battery) are left
// out; nothing is made up.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';

/// GoodWe's default slave id: "default is 247".
const kGoodWeUnit = 247;

/// The register addresses from GoodWe's document (sent as they are).
const kGoodWePvTotalPower = 35301;
const kGoodWeBattery1Power = 35182; // + 35184 Battery1 Mode: one block of 3
const kGoodWeBattery1Mode = 35184;
const kGoodWeBms1Soc = 37007;
const kGoodWeMeterTotalActivePower = 36025;

class GoodWeModbusReader implements DeviceReader, DeviceUnitSource {
  final String host;
  final int port;
  final int unit;
  final WordOrder order;

  /// The meter is mounted the other way round: turn its sign round once
  /// more.
  final bool flip;
  final DateTime Function() now;

  GoodWeModbusReader(
    this.host, {
    int? port,
    int? unit,
    WordOrder? order,
    this.flip = false,
    DateTime Function()? now,
  }) : port = port ?? 502,
       unit = unit ?? kGoodWeUnit,
       order = order ?? WordOrder.highFirst,
       now = now ?? clock.now;

  @override
  String get source => 'GoodWe';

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

    final pv = await opt(kGoodWePvTotalPower, 2);
    final bat = await opt(kGoodWeBattery1Power, 3);
    final soc = await opt(kGoodWeBms1Soc, 1);
    final meter = await opt(kGoodWeMeterTotalActivePower, 2);
    final r = parse(
      pv: pv,
      battery: bat,
      soc: soc,
      meter: meter,
      order: order,
      flip: flip,
      at: now(),
    );
    foundUnit = unit;
    return r;
  }

  /// Pure: the reading from the raw registers. [pv]: 35301–35302;
  /// [battery]: 35182–35184 (power, power, mode); [soc]: 37007; [meter]:
  /// 36025–36026. A null list: that register was not there. Throws
  /// [DeviceException] (unknownAnswer) when nothing usable is there.
  static LiveReading parse({
    List<int>? pv,
    List<int>? battery,
    List<int>? soc,
    List<int>? meter,
    WordOrder order = WordOrder.highFirst,
    bool flip = false,
    required DateTime at,
  }) {
    if (pv != null && pv.length != 2) pv = null;
    if (battery != null && battery.length != 3) battery = null;
    if (soc != null && soc.length != 1) soc = null;
    if (meter != null && meter.length != 2) meter = null;
    if (pv == null && battery == null && soc == null && meter == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }

    final pvW = pv == null ? null : u32(pv, 0, order).toDouble();

    double? gridW;
    if (meter != null) {
      // + = fed in on GoodWe's meter (see the header): our + is taken.
      final g = -s32(meter, 0, order).toDouble();
      gridW = flip ? -g : g;
    }

    double? batteryW;
    var noBattery = false;
    if (battery != null) {
      final p = s32(battery, 0, order).abs().toDouble();
      switch (battery[2]) {
        case 0:
          noBattery = true;
        case 1:
          batteryW = 0;
        case 2:
          batteryW = p;
        case 3:
          batteryW = -p;
      }
    }

    final socPct = noBattery || soc == null ? null : soc.first.toDouble();

    final r = LiveReading(
      at: at.toUtc(),
      source: 'GoodWe',
      pvW: pvW,
      gridW: gridW,
      batteryW: batteryW,
      batterySocPct: socPct,
    );
    if (r.isEmpty) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    return r;
  }
}
