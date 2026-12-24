// KOPPEL-2 (internal notes §2.4): a Victron GX device
// (Cerbo GX, Venus GX, CCGX) over Modbus TCP, read only.
// [P] Victron's Modbus TCP FAQ (victronenergy.com/live/ccgx:modbustcp_faq,
// read 14 Nov 2026): system data under unit id 100; enable it under
// Settings → Services → Modbus TCP; a register that does not exist
// answers exception 0x02, so every register is asked on its own.
// [P] Victron's register list "CCGX-Modbus-TCP-register-list.xlsx"
// (github.com/victronenergy/dbus_modbustcp, read 14 Nov 2026),
// com.victronenergy.system:
//   808–810 PV AC-coupled on output L1–L3  uint16 W
//   811–813 PV AC-coupled on input L1–L3   uint16 W
//   820–822 Grid L1–L3  int16 W  "Power supplied by Grid to system"
//   842 Battery Power (System) int16 W "Positive: battery being charged.
//       Negative: battery being discharged" → negated for LiveReading
//   843 Battery State of Charge (System) uint16 %
//   850 PV DC-coupled power uint16 W
// Port 502 (Modbus TCP's own port).
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';

const kVictronSystemUnit = 100;

class VictronModbusReader implements DeviceReader {
  final String host;
  final int port;
  final int unit;
  final DateTime Function() now;
  VictronModbusReader(this.host,
      {int? port, int? unit, DateTime Function()? now})
      : port = port ?? 502,
        unit = unit ?? kVictronSystemUnit,
        now = now ?? clock.now;

  @override
  String get source => 'Victron';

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
    Future<int?> reg(int a) async {
      try {
        return (await c.readHoldingRegisters(unit, a, 1)).first;
      } on ModbusException catch (e) {
        if (e.code == 0x02) return null; // not in this system
        rethrow;
      }
    }

    int s16(int r) => r >= 0x8000 ? r - 0x10000 : r;
    final values = <int, int?>{};
    for (final a in [808, 809, 810, 811, 812, 813, 820, 821, 822, 842, 843, 850]) {
      values[a] = await reg(a);
    }
    double? sum(List<int> as, {bool signed = false}) {
      double? t;
      for (final a in as) {
        final v = values[a];
        if (v != null) t = (t ?? 0) + (signed ? s16(v) : v);
      }
      return t;
    }

    final pv = sum([808, 809, 810, 811, 812, 813, 850]);
    final grid = sum([820, 821, 822], signed: true);
    final bat = values[842];
    final soc = values[843];
    if (pv == null && grid == null && bat == null && soc == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no system data');
    }
    return LiveReading(
      at: now().toUtc(),
      source: 'Victron',
      gridW: grid,
      pvW: pv,
      batteryW: bat == null ? null : -s16(bat).toDouble(),
      batterySocPct: soc?.toDouble(),
    );
  }
}
