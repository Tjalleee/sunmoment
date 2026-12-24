// SOLAKON ONE (21 December 2026, internal notes
// H-regio-nieuw.md §2): a Solakon ONE balcony battery with inverter over
// Modbus TCP, function 0x03 (Read Holding Registers) only, read only.
// [P] Solakon's own "Solakon ONE Modbus Protokoll v.02/26" (www.solakon.de/
// cdn/shop/files/Solakon_ONE_Modbus_Protokoll_02_26.pdf, read 21 Dec 2026):
//   "Dieses Dokument beschreibt die Implementierung des Modbus-Protokolls
//   für den Solakon ONE Speicher und dient der Standardisierung der
//   Integration durch Drittanbieter."
//   "Da der Solakon ONE Speicher der offiziellen Modbus-Spezifikation
//   entspricht, beschränkt sich dieses Dokument auf die für den Solakon
//   ONE Speicher spezifischen Informationen." (no word order, no function
//   code stated: the Modbus default, high word first, and holding
//   registers; the user can change the word order per link.)
//   Table 2-4: 39118 "Total PV input power" RO I32 kW factor 1000 (the
//   value / 1000 is kW, so the value is W);
//   39162 "[Energy storage module 1] Charge and discharge power" RO I32 W
//   "> 0: Laden / < 0: Entladen" → batteryW = −value;
//   39168 "[Meter collection] Active power" RO I32 W "> 0: Einspeisung ins
//   Netz / < 0: Strombezug aus dem Netz" → gridW = −value (only with a
//   Solakon meter or CT);
//   37612 "BMS1 SoC" RO U16 %.
//   46xxx are RW (control): never read here, never written.
// [P] Solakon's own MIT-licensed Home Assistant integration
// (github.com/solakon-de/solakon-one-homeassistant, README as quoted in
// the research file): "Default Modbus TCP port is 502", "Modbus Device ID:
// Usually 1". How the owner turns Modbus TCP on is not documented.
// Koppel-9 D (23 Dec 2026), checked against Solakon's own integration
// (MIT, commit e9fbce3 of 19 Dec 2026): 32-bit values high word first
// (modbus.py `(registers[0] << 16) | registers[1]`); 39118 "total_pv_power"
// scale 1, W; 39168 "positive = exporting to the grid, negative =
// importing from the grid" (README); the battery register they read is
// 39230 (+ charging), see [kSolakonRegBattery1Power].
// Uncertain until the real-device test: whether 39168 is 0
// or absent without a meter (0 cannot be told from "nothing flows", so
// the grid is only kept when the register answers and the user did not
// say there is no meter: [hasMeter]); and the signs, which are taken from
// the PDF but not yet seen on a device. The user can turn the grid sign
// around ([flipGrid]) as with other readers. 39237 "Battery Combined
// Power" has no sign in the PDF and is not read.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';

const kSolakonPort = 502;
const kSolakonUnit = 1;

const kSolakonRegPv = 39118;
const kSolakonRegBattery = 39162;

/// Koppel-9 D: "Battery 1 Power" (PDF row 203, I32 W, no sign in the
/// PDF). Solakon's own MIT integration (github.com/solakon-de/solakon-
/// one-homeassistant, commit e9fbce3, const.py "battery_power" 39230;
/// binary_sensor.py battery_charging `val > 0`; sensor.py shows `-val`)
/// reads this one, with + charging: the same sign as 39162. Read first;
/// 39162 when the device does not have it.
const kSolakonRegBattery1Power = 39230;
const kSolakonRegMeter = 39168;
const kSolakonRegSoc = 37612;

/// Verbeteringen B8: [DeviceConfig.field] of a Solakon link when the
/// user says no Solakon meter or clamp is connected.
const kSolakonNoMeter = 'nometer';

class SolakonOneReader implements DeviceReader, DeviceUnitSource {
  final String host;
  final int port;
  final int unit;
  final WordOrder order;

  /// Turns the meter's sign around (the PDF's sign is not yet tested).
  final bool flipGrid;

  /// False: the user said there is no Solakon meter/CT; 39168 is not read.
  final bool hasMeter;
  final DateTime Function() now;
  SolakonOneReader(
    this.host, {
    int? port,
    int? unit,
    WordOrder? order,
    this.flipGrid = false,
    this.hasMeter = true,
    DateTime Function()? now,
  }) : port = port ?? kSolakonPort,
       unit = unit ?? kSolakonUnit,
       order = order ?? WordOrder.highFirst,
       now = now ?? clock.now;

  @override
  String get source => 'Solakon';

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
    // One value per request: the reserved registers between them are not
    // asked for.
    Future<List<int>?> opt(int a, int n) async {
      try {
        return await c.readHoldingRegisters(unit, a, n);
      } on ModbusException catch (e) {
        if (e.code == 0x02) return null;
        rethrow;
      }
    }

    final pv = await opt(kSolakonRegPv, 2);
    final bat =
        await opt(kSolakonRegBattery1Power, 2) ??
        await opt(kSolakonRegBattery, 2);
    final soc = await opt(kSolakonRegSoc, 1);
    final meter = hasMeter ? await opt(kSolakonRegMeter, 2) : null;
    final r = parse(
      now().toUtc(),
      pv: pv,
      battery: bat,
      soc: soc,
      meter: meter,
      order: order,
      flipGrid: flipGrid,
    );
    foundUnit = unit;
    return r;
  }

  /// The registers as read (each null when the device did not have it):
  /// [pv] 39118–39119, [battery] 39230–39231 or else 39162–39163 (both
  /// + charging), [soc] 37612, [meter]
  /// 39168–39169.
  static LiveReading parse(
    DateTime atUtc, {
    List<int>? pv,
    List<int>? battery,
    List<int>? soc,
    List<int>? meter,
    WordOrder order = WordOrder.highFirst,
    bool flipGrid = false,
  }) {
    double? i32(List<int>? r) {
      if (r == null || r.length < 2) return null;
      final v = s32(r, 0, order).toDouble();
      return v.abs() <= kLiveMaxW ? v : null;
    }

    final p = i32(pv); // the value / 1000 is kW: W as it is
    final b = i32(battery); // + charging
    final m = i32(meter); // + fed in
    final s = soc == null || soc.isEmpty || soc[0] > 100 ? null : soc[0];
    if (p == null && b == null && m == null && s == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    final g = m == null ? null : -m;
    return LiveReading(
      at: atUtc,
      source: 'Solakon',
      pvW: pvOrZero(p), // Verbeteringen B9
      batteryW: b == null ? null : -b,
      batterySocPct: s?.toDouble(),
      gridW: g == null ? null : (flipGrid ? -g : g),
    );
  }
}
