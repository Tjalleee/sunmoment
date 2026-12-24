// KOSTAL KSEM (21 December 2026, internal notes
// H-regio-nieuw.md §4): a KOSTAL Smart Energy Meter KSEM G1/G2 as the grid
// meter, over Modbus TCP, function 0x03 (Read Holding Registers) only,
// read only.
// [P] KOSTAL's own "KSEM G1/G2 Interface Description MODBUS", "Release
// date: 13.03.2025, Valid for SW version: 2.6.0" (www.kostal-solar-
// electric.com/fileadmin/downloadcenter/kse/BA_KOSTAL_Interface_KSEM_EN.pdf,
// read 21 Dec 2026):
//   "In slave mode, the KOSTAL Smart Energy Meter provides its measurement
//   data (Modbus register) via the LAN interface (TCP/IP). This setting is
//   used to allow the KSEM to be read out by third parties."
//   "Aktivate TCP Slave – Activated … Data can only be retrieved from the
//   KOSTAL Smart Energy Meter via the interface once the interface has
//   been activated and the settings have been saved." (in the KSEM's web
//   interface; who may log in there is not said).
//   "The Modbus slave can be accessed as standard at port number 502.
//   Encrypted connections must be made via port number 802." "When
//   encryption is activated, the Modbus slave can only be reached via
//   port number 802." (TLS is not built: Verbeteringen B31, the help text
//   says to leave encryption off.)
//   "both registers are transmitted in the network byte order (Big
//   Endian)"; "the registers with the lower address contain the
//   „mustsignificant“ bits" → WordOrder.highFirst.
//   Table: 0x0000 "Active power+" RO 0x03 uint32 0.1 W OBIS 1-0:1.4.0*255;
//   0x0002 "Active power-" RO 0x03 uint32 0.1 W OBIS 1-0:2.4.0*255.
//   "Active power+ [W] = ({register 0} · 2^16 + {register 1}) · 0.1 [W]".
// OBIS 1.4.0 is power taken from the grid, 2.4.0 power fed in, so the
// grid is (+) − (−): + from the grid, as LiveReading wants. No sign to
// guess. The unit id is not in the document: 1 by default, the user can
// set another one (DeviceConfig.unitId). Per-phase registers (0x0028 …)
// and the SunSpec block at 40000 are not read here. Never a write.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';

const kKsemPort = 502;

/// Not in KOSTAL's document; the user can change it.
const kKsemUnit = 1;

/// "Active power+" (0x0000) and "Active power-" (0x0002): 4 registers.
const kKsemPowerStart = 0x0000;
const kKsemPowerCount = 4;

class KostalKsemReader implements DeviceReader, DeviceUnitSource {
  final String host;
  final int port;
  final int unit;
  final DateTime Function() now;
  KostalKsemReader(this.host, {int? port, int? unit, DateTime Function()? now})
    : port = port ?? kKsemPort,
      unit = unit ?? kKsemUnit,
      now = now ?? clock.now;

  @override
  String get source => 'KOSTAL';

  @override
  int? foundUnit;

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final c = await ModbusTcpClient.connect(host, port);
    try {
      final regs = await c
          .readHoldingRegisters(unit, kKsemPowerStart, kKsemPowerCount)
          .timeout(
            timeout,
            onTimeout: () =>
                throw const DeviceException(DeviceFault.unreachable, 'timeout'),
          );
      final r = parse(regs, now().toUtc());
      foundUnit = unit;
      return r;
    } finally {
      c.close();
    }
  }

  /// [regs]: the 4 holding registers 0x0000–0x0003 (uint32 "Active
  /// power+", uint32 "Active power-", both 0.1 W, high word first).
  static LiveReading parse(List<int> regs, DateTime atUtc) {
    if (regs.length < kKsemPowerCount) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'short');
    }
    const o = WordOrder.highFirst;
    final plus = u32(regs, 0, o) / 10;
    final minus = u32(regs, 2, o) / 10;
    if (plus > kLiveMaxW || minus > kLiveMaxW) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'absurd');
    }
    return LiveReading(at: atUtc, source: 'KOSTAL', gridW: plus - minus);
  }
}
