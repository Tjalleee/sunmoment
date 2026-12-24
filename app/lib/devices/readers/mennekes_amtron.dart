// MENNEKES AMTRON (21 December 2026, internal notes
// H-regio-nieuw.md §5): a MENNEKES AMTRON 4You 500 / 4Business 700 car
// charger over Modbus TCP, function 0x03 (Read Holding Registers) only,
// read only.
// [P] MENNEKES's own "AMTRON 4You 500 / 4Business 700 - Modbus TCP Server -
// Data Points" (www.mennekes.de/fileadmin/MEN-Deutschland/emobility/
// 01_documents/04_installer/AMTRON-4You500-4Business700-Modbus-TCP-
// Register-v1.5.pdf, read 21 Dec 2026):
//   "Protocol Version 1.5 · Modbus TCP Server on Port 502 · Unit Id 1 ·
//   Register Type All Holding-Registers"
//   104 "OCPP Status" uint16 "Undefined = 0, Available = 1, Preparing = 2,
//     Charging = 3, SuspendedEVSE = 4, SuspendedEV = 5, Finishing = 6,
//     Reserved = 7, Unavailable = 8, Faulted = 9"
//   122 "Vehicle State" int16 "A = 1, B = 2, C = 3, D = 4, E = 5" — "A = no
//     EV connected, B = EV connected but not charging, C = EV charging, D =
//     ventilation required, E = error."
//   220 "Meter Total Power" int32 [W] "Total Power from primary meter"
//   716 "Charged Energy" uint32 [Wh] "Sum of charged energy for the
//     current charging session."
// [P] "Aktivieren der Modbus TCP Server Schnittstelle" (same site, read for
// the research file): "Kurzanleitung für die Elektrofachkraft"; "Die
// Tätigkeit in diesem Kapitel dürfen nur von einer Elektrofachkraft
// durchgeführt werden." — the installer turns the server on.
// The document states no word order for int32: the Modbus default, high
// word first (configurable per link). evChargeW is the meter's total
// power while the car charges (C or D) and 0 otherwise, so a meter's idle
// noise is not shown as charging; with no vehicle state, the power as it
// is. A charger only takes power: below 0 is taken as 0.
// Only 104, 122, 220 and 716 are read. 131/132 (fail-safe current and
// timeout for a controlling HEMS) and 1000+ (HEMS limits) are never
// touched. The AMTRON Professional / ECU register set ("ECU modbus tcp
// server spec rev 1.07") is different and not read by this reader.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';

const kAmtronPort = 502;
const kAmtronUnit = 1;

const kAmtronRegOcpp = 104;
const kAmtronRegVehicle = 122;
const kAmtronRegPower = 220;
const kAmtronRegSession = 716;

/// What the charger says about the car. Null: not said.
typedef AmtronState = ({
  bool? carConnected,
  bool? charging,
  int? ocppStatus,
  double? sessionWh,
});

class MennekesAmtronReader implements DeviceReader, DeviceUnitSource {
  final String host;
  final int port;
  final int unit;
  final WordOrder order;
  final DateTime Function() now;

  /// The car's state at the last successful [read]; null before.
  AmtronState? lastState;
  /// Verbeteringen B25: also read the car's state ([lastState]); null:
  /// only in the link screen's test ([inDeviceTest]), so a live round
  /// sends only what Today uses.
  final bool? withState;

  MennekesAmtronReader(
    this.host, {
    int? port,
    int? unit,
    WordOrder? order,
    this.withState,
    DateTime Function()? now,
  }) : port = port ?? kAmtronPort,
       unit = unit ?? kAmtronUnit,
       order = order ?? WordOrder.highFirst,
       now = now ?? clock.now;

  @override
  String get source => 'MENNEKES';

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

    final power = await opt(kAmtronRegPower, 2);
    final vehicle = await opt(kAmtronRegVehicle, 1);
    final state = withState ?? inDeviceTest;
    final ocpp = state ? await opt(kAmtronRegOcpp, 1) : null;
    final session = state ? await opt(kAmtronRegSession, 2) : null;
    final v = vehicle == null || vehicle.isEmpty ? null : _s16(vehicle[0]);
    final r = parse(
      power == null || power.length < 2 ? null : s32(power, 0, order),
      v,
      now().toUtc(),
    );
    foundUnit = unit;
    if (!state) return r;
    lastState = parseState(
      vehicle: v,
      ocpp: ocpp == null || ocpp.isEmpty ? null : ocpp[0],
      sessionWh: session == null || session.length < 2
          ? null
          : u32(session, 0, order),
    );
    return r;
  }

  /// [powerW]: register 220 (int32 W); [vehicle]: register 122 (1–5).
  static LiveReading parse(int? powerW, int? vehicle, DateTime atUtc) {
    if (powerW == null || powerW.abs() > kLiveMaxW) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    // Verbeteringen B27: only the documented "not charging" states hide
    // the power; an unknown value (0 before the state machine runs, a
    // firmware's own) counts as no state: the power decides.
    final charging = switch (vehicle) {
      3 || 4 => true,
      1 || 2 || 5 => false,
      _ => powerW > 0,
    };
    final w = charging && powerW > 0 ? powerW.toDouble() : 0.0;
    return LiveReading(at: atUtc, source: 'MENNEKES', evChargeW: w);
  }

  /// Registers 122, 104 and 716 (any may be missing).
  static AmtronState parseState({int? vehicle, int? ocpp, int? sessionWh}) {
    final bool? connected = switch (vehicle) {
      1 => false,
      2 || 3 || 4 => true,
      _ => null, // E: an error
    };
    final bool? charging = switch (vehicle) {
      3 || 4 => true,
      1 || 2 => false,
      _ => null,
    };
    return (
      carConnected: connected,
      charging: charging,
      ocppStatus: ocpp == null || ocpp > 9 ? null : ocpp,
      sessionWh: sessionWh?.toDouble(),
    );
  }

  static int _s16(int v) => v >= 0x8000 ? v - 0x10000 : v;
}
