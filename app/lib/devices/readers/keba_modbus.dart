// KEBA P40 (20 December 2026; every device with a documented local interface
// that adds value): a KEBA KeContact P40 / P40 Pro car charger over Modbus TCP,
// function 0x03 (Read Holding Registers) only, read only.
// [P] KEBA's own "Modbus TCP Programmers Guide V1.04" (a.storyblok.com/f/
// 40131/x/4c7b56ae59/kecontactp40modbustcp_pgen.pdf, linked from
// www.keba.com/emobility-downloads, read 20 Dec 2026):
//   "The Modbus TCP control interface must be enabled on the charging
//   station. In standard cases it is turned off. This can be done via the
//   KEBA eMobility App or via OCPP."
//   "The default port for Modbus is 502." "The default Unit ID for
//   communication is 255." "Supported function codes are FC 03 (Read) and
//   FC 06 (Write)" (06 is never sent: the client cannot). "It is not
//   possible to read several registers at once." "The maximum reading
//   length is 2 words, as the return values for a single register are
//   UINT32." "Starting register address count is 0." "The recommended
//   interval for reading registers is >0,5 seconds."
//   1000 State: 0 start-up, 1 "not ready for charging … not connected to
//     an electric vehicle", 2 "ready for charging and waits for a
//     reaction from the electric vehicle", 3 "A charging process is
//     active", 4 "An error has occurred", 5 "temporarily interrupted".
//   1004 Cable State: cable variants 3 "connected to the charging station
//     (not to the electric vehicle)", 7 "connected to the charging
//     station and the electric vehicle"; socket variants 0, 1, 3 not to
//     the vehicle, 5 and 7 to the vehicle.
//   1018 Firmware "without the dots … Two digits are reserved for each
//     version" (10000 = 1.0.0).
//   1020 Active Power UINT32 "Unit: mW".
//   1502 E pres "transferred energy of the current charging session.
//     Unit: 0.1 Wh".
//   "Known bugs section: In software versions below 1.2.1 the registers
//   1502 and 1036 falsely report the value in "Wh" instead of "0.1 Wh"."
//   So below 10201 in register 1018 the session energy is taken as Wh.
// The guide does not state the word order of a UINT32: taken as the
// Modbus default, high word first (configurable per link). Sign: a
// charger only takes power (≥ 0). Not kept: serial (1014), product code,
// RFID (1500), the firmware number (only used for the bug above).
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';

const kKebaModbusUnit = 255;
const kKebaRegState = 1000;
const kKebaRegCable = 1004;
const kKebaRegFirmware = 1018;
const kKebaRegPower = 1020;
const kKebaRegSession = 1502;

/// Firmware 1.2.1 in register 1018's form: below it 1502 is in Wh.
const kKebaFirmwareFixed = 10201;

/// What the charger says about the car. Null: not said.
typedef KebaModbusState = ({
  bool? carConnected,
  bool? charging,
  double? sessionWh,
});

class KebaModbusReader implements DeviceReader, DeviceUnitSource {
  final String host;
  final int port;
  final int unit;
  final WordOrder order;
  final DateTime Function() now;

  /// The car's state at the last successful [read]; null before.
  KebaModbusState? lastState;

  KebaModbusReader(
    this.host, {
    int? port,
    int? unit,
    WordOrder? order,
    DateTime Function()? now,
  }) : port = port ?? 502,
       unit = unit ?? kKebaModbusUnit,
       order = order ?? WordOrder.highFirst,
       now = now ?? clock.now;

  @override
  String get source => 'KEBA';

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
    // One register (2 words) per request, as the guide demands.
    Future<int?> one(int a) async {
      try {
        return u32(await c.readHoldingRegisters(unit, a, 2), 0, order);
      } on ModbusException catch (e) {
        if (e.code == 0x02) return null;
        rethrow;
      }
    }

    final power = await one(kKebaRegPower);
    final state = await one(kKebaRegState);
    final cable = await one(kKebaRegCable);
    final session = await one(kKebaRegSession);
    final fw = await one(kKebaRegFirmware);
    final r = parse(power, now().toUtc());
    foundUnit = unit;
    lastState = parseState(
      state: state,
      cable: cable,
      session: session,
      firmware: fw,
    );
    return r;
  }

  /// [powerMw]: register 1020 (mW).
  static LiveReading parse(int? powerMw, DateTime atUtc) {
    if (powerMw == null || powerMw < 0 || powerMw / 1000 > 100000) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'KEBA', evChargeW: powerMw / 1000);
  }

  /// Registers 1000, 1004, 1502 and 1018 (any may be missing).
  static KebaModbusState parseState({
    int? state,
    int? cable,
    int? session,
    int? firmware,
  }) {
    final bool? connected = switch (cable) {
      0 || 1 || 3 => false,
      5 || 7 => true,
      _ => null,
    };
    final bool? charging = switch (state) {
      3 => true,
      0 || 1 || 2 || 5 => false,
      _ => null, // 4: an error
    };
    double? wh;
    if (session != null && session >= 0) {
      final oldUnit = firmware != null && firmware < kKebaFirmwareFixed;
      wh = oldUnit ? session.toDouble() : session / 10;
    }
    return (carConnected: connected, charging: charging, sessionWh: wh);
  }
}
