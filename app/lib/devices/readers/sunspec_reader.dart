// KOPPEL-2 (internal notes §2.3, §2.4): any inverter or
// battery that speaks SunSpec over Modbus TCP (SMA, SolarEdge, others).
// Finds "SunS" (40000, then 0 and 50000), walks the model chain and reads
// models 1, 101–103, 111–113, 160, 201–204, 211–214, 124, 701, 713, 714
// and 802 (sunspec_map.dart). Only
// function 0x03; the connection is closed after every round (§4: many
// inverters allow one client, so Home Assistant or a HEMS is not blocked).
//
// Ports and unit ids: Modbus TCP's port is 502. SolarEdge [S]: 1502 on
// newer firmware, 502 on older (their technical note was not readable
// here), so both are tried. Read on 25 December 2026 in their "SunSpec
// Implementation Technical Note" v3.3: 1502, or 502 on an inverter with an
// LCD. SMA [P] (SunSpec Modbus TI, "SunSpecModbus-
// TI-en-11"): the SunSpec unit id is preset to 126. Others: unit 1. The
// combination that answered is kept ([found]) so the saved link uses it.
library;

import 'package:clock/clock.dart';
import 'dart:async';

import '../../core/live_reading.dart';
import '../../core/panel_counter.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';
import '../modbus/sunspec_map.dart';

const kModbusPort = 502;
const kSolarEdgePort = 1502;
const kSmaSunSpecUnit = 126;

/// KOPPEL-3, KOSTAL PLENTICORE [P] (documents.kostal.com, PLENTICORE G3
/// manual, "Modbus/SunSpec (TCP)", read 14 Nov 2026): port 1502, unit id
/// 71. The byte order is a setting there (little-endian by default); with
/// the wrong one "SunS" is not found and the test says so (no guessing).
const kKostalPort = 1502;
const kKostalUnit = 71;

class SunSpecReader implements DeviceReader, DeviceInfoSource {
  final String host;

  /// Tried in this order until one answers with "SunS".
  final List<int> ports;
  final List<int> unitIds;

  /// The brand for "Gemeten door je …"; null: the Common model's
  /// manufacturer.
  final String? brand;

  /// The user turned the sign of the grid meter around.
  final bool flip;
  final DateTime Function() now;

  SunSpecReader(this.host,
      {this.ports = const [kModbusPort, kSolarEdgePort],
      this.unitIds = const [1, kSmaSunSpecUnit],
      this.brand,
      this.flip = false,
      DateTime Function()? now})
      : now = now ?? clock.now;

  /// The port and unit that answered last, and the chain's base.
  ({int port, int unit, int base})? found;

  /// The values of the last reading (manufacturer, meter, …).
  SunSpecValues? last;

  /// KOPPEL-4: maker, model and firmware from the Common model (1), and
  /// the models found, for the test report (never the serial).
  @override
  Map<String, String> get info => {
        'manufacturer': ?last?.manufacturer,
        'model': ?last?.model,
        'firmware': ?last?.version,
        if (last?.models case final ms? when ms.isNotEmpty)
          'models': ms.join(' '),
      };

  @override
  String get source => brand ?? last?.manufacturer ?? 'SunSpec';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final tries = [
      if (found case final f?) (f.port, f.unit),
      for (final p in ports)
        for (final u in unitIds)
          if (found == null || found!.port != p || found!.unit != u) (p, u),
    ];
    DeviceException? lastError;
    // Elapsed time, not the clock: a pinned test clock never moves.
    final total = timeout * tries.length;
    final watch = Stopwatch()..start();
    for (final (port, unit) in tries) {
      final left = total - watch.elapsed;
      if (left <= Duration.zero) break;
      // Logic cycle 2, round 7: the connection of a try that ran out of
      // time is closed at once. It used to stay open until its own
      // request timed out, so the next try (same port, other unit) was
      // refused by inverters that take one client at a time (SolarEdge)
      // and the test said "port closed" instead of "no answer".
      ModbusTcpClient? open;
      try {
        final v = await _readOnce(port, unit, (c) => open = c).timeout(
            left < timeout ? left : timeout, onTimeout: () {
          open?.close();
          throw const DeviceException(DeviceFault.unreachable, 'timeout');
        });
        last = v;
        return toReading(v, now().toUtc(), brand, flip: flip);
      } on DeviceException catch (e) {
        lastError = e;
        // No such unit or no SunSpec there: try the next combination.
      }
    }
    throw lastError ?? const DeviceException(DeviceFault.unreachable);
  }

  Future<SunSpecValues> _readOnce(
      int port, int unit, void Function(ModbusTcpClient) opened) async {
    final c = await ModbusTcpClient.connect(host, port);
    opened(c);
    try {
      final base = await findBase(c, unit);
      if (base == null) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'no SunS');
      }
      final models = await walkChain(c, unit, base);
      final v = SunSpecValues()..models = [for (final m in models) m.id];
      var read = 0;
      ModbusException? refused;
      for (final m in models) {
        final need = sunSpecNeeded(m.id, counter: askPanelCounter);
        if (need == 0) continue;
        var n = need < m.length + 2 ? need : m.length + 2;
        // Logic cycle 2, round 7: a model near the end of the register
        // space is read up to 0xFFFF, never past it (that was an
        // ArgumentError, not a DeviceException).
        if (m.start + n > 0x10000) n = 0x10000 - m.start;
        if (n < 2) continue;
        try {
          readSunSpecModel(m, await c.readMany(unit, m.start, n), v);
          read++;
        } on ModbusException catch (e) {
          // One model the device lists but does not give: the others count.
          refused = e;
        }
      }
      if (read == 0 && refused != null) throw refused;
      found = (port: port, unit: unit, base: base);
      return v;
    } finally {
      c.close();
    }
  }

  /// The base where "SunS" is, or null.
  static Future<int?> findBase(ModbusTcpClient c, int unit) async {
    for (final b in kSunSpecBases) {
      try {
        final r = await c.readHoldingRegisters(unit, b, 2);
        if (r[0] == kSunSpecMarker[0] && r[1] == kSunSpecMarker[1]) return b;
      } on ModbusException {
        // Nothing at this address: the next one.
      }
    }
    return null;
  }

  /// The models after the marker at [base], up to 0xFFFF.
  static Future<List<SunSpecModel>> walkChain(
      ModbusTcpClient c, int unit, int base) async {
    final out = <SunSpecModel>[];
    var at = base + 2;
    for (var i = 0; i < kSunSpecMaxModels && at + 2 <= 0x10000; i++) {
      final List<int> h;
      try {
        h = await c.readHoldingRegisters(unit, at, 2);
      } on ModbusException {
        break; // the chain ends without 0xFFFF on some devices
      }
      if (h[0] == kSunSpecEnd || h[0] == 0) break;
      out.add(SunSpecModel(h[0], at, h[1]));
      at += 2 + h[1];
    }
    return out;
  }

  /// [v] in LiveReading's signs. The AC power is the panels' only when no
  /// storage model is in the chain (a hybrid's AC power includes the
  /// battery), else the PV ports' or trackers' power.
  /// AM25: an inverter that says OFF, SLEEPING or STANDBY and gives no W
  /// value produces nothing: 0 W rather than no value (at night).
  static LiveReading toReading(SunSpecValues v, DateTime atUtc, String? brand,
      {bool flip = false}) {
    final idle = kSunSpecIdleStates.contains(v.inverterState);
    final w = v.inverterW ?? (idle ? 0.0 : null);
    final maker = (brand ?? v.manufacturer ?? '').toLowerCase();
    // Fronius GEN24 (operating manual, "Modbus", read 25 December 2026):
    // with a battery model 160 has two blocks more, the last but one for
    // charging and the last for discharging; the blocks before are panels.
    double? pv = v.pvPortsW, battery = v.batteryW;
    final t = v.trackersW;
    if (v.hasStorage && maker.startsWith('fronius') && t.length == 4) {
      if ((t[0], t[1]) case (final a?, final b?)) pv ??= a + b;
      if ((t[2], t[3]) case (final charge?, final discharge?)) {
        battery ??= discharge - charge;
      }
    }
    // SolarEdge's meter counts feeding in as plus; evcc's template for the
    // same registers turns it around too (scale -1, MIT, read 25 December
    // 2026). The maker's note does not say it in words, so the user can
    // turn it around ([flip]). Other makers' signs are not known: no value.
    final grid = maker.startsWith('solaredge') ? v.gridMeterW : null;
    return LiveReading(
      at: atUtc,
      source: brand ?? v.manufacturer ?? 'SunSpec',
      gridW: grid == null || grid == 0 ? grid : (flip ? grid : -grid),
      // SM-011: a negative value goes to LiveReading as it is: a small
      // minus becomes 0 there, a large one no value (E32).
      pvW: v.hasStorage ? pv : w,
      batteryW: battery,
      batterySocPct: v.socPct,
      inverterFault: v.inverterState == null
          ? null
          : v.inverterState == kSunSpecStFault,
      counter: v.hasStorage
          ? null
          : PanelCounter.of(v.inverterWh,
              stepWh: v.inverterWhStep, heldBack: v.throttled),
    );
  }
}
