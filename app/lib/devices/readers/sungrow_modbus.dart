// RES-KOPPEL-2 (internal notes §2.2): a
// Sungrow SH (hybrid) or SG inverter over Modbus TCP, function 0x04
// (Read Input Registers) only, read only.
// [S] modbus_sungrow.yaml of github.com/mkaiser/Sungrow-SHx-Inverter-
// Modbus-Home-Assistant (read 15 Nov 2026), input registers, addresses
// 0-based ("reg" in Sungrow's document = address + 1):
//   4999  Sungrow device type code  uint16
//   5016  Total DC power            uint32 W  → pvW
//   5213  Battery power             int32 W  "positive: Battery
//         discharging, negative: Battery charging" → batteryW as it is
//   5600  Meter active power        int32 W  "> 0 buy from grid; < 0 sell
//         to grid", nan_value 0x7FFFFFFF → gridW as it is
//   13022 Battery level             uint16 ×0.1 %
// All 32-bit values "swap: word": low word first (WordOrder.lowFirst,
// configurable per link). Unit id: "Default is '1'" (secrets.yaml of the
// same repository). An SG without battery or meter answers exception 0x02
// for those registers: left out, nothing made up.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../../core/panel_counter.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';

const kSungrowUnit = 1;

class SungrowModbusReader
    implements DeviceReader, DeviceInfoSource, DeviceUnitSource {
  final String host;
  final int port;
  final int unit;
  final WordOrder order;
  final DateTime Function() now;
  SungrowModbusReader(this.host,
      {int? port, int? unit, WordOrder? order, DateTime Function()? now})
      : port = port ?? 502,
        unit = unit ?? kSungrowUnit,
        order = order ?? WordOrder.lowFirst,
        now = now ?? clock.now;

  @override
  String get source => 'Sungrow';

  @override
  int? foundUnit;

  @override
  final Map<String, String> info = {};

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final c = await ModbusTcpClient.connect(host, port);
    try {
      return await _read(c).timeout(timeout,
          onTimeout: () =>
              throw const DeviceException(DeviceFault.unreachable, 'timeout'));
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

    final type = await opt(4999, 1);
    if (type != null) {
      info['model'] = '0x${type.first.toRadixString(16).padLeft(4, '0')}';
    }
    final pv = await opt(5016, 2);
    final bat = await opt(5213, 2);
    final grid = await opt(5600, 2);
    final soc = await opt(13022, 1);
    // "Total PV generation" (0.1 kWh, the panels only), same source,
    // read again on 26 December 2026. Not 5003: that one counts the
    // battery's discharging too.
    final total = askPanelCounter ? await opt(13002, 2) : null;
    if (pv == null && bat == null && grid == null && soc == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    foundUnit = unit;
    final g = grid == null || u32(grid, 0, order) == 0x7FFFFFFF
        ? null
        : s32(grid, 0, order).toDouble();
    return LiveReading(
      at: now().toUtc(),
      source: 'Sungrow',
      pvW: pv == null ? null : u32(pv, 0, order).toDouble(),
      gridW: g,
      batteryW: bat == null ? null : s32(bat, 0, order).toDouble(),
      batterySocPct: soc == null ? null : soc.first / 10,
      counter: total == null || u32(total, 0, order) >= 0x7FFFFFFF
          ? null
          : PanelCounter.of(u32(total, 0, order) * 100.0,
              stepWh: 100, atPanels: true),
    );
  }
}
