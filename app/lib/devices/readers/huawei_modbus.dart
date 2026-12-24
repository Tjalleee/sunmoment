// RES-KOPPEL-2 (internal notes §2.1): a
// Huawei SUN2000 inverter (with LUNA2000 battery) over Modbus TCP,
// function 0x03 only, read only.
// [S] Register addresses, types and scales from registers.py of
// github.com/wlcrs/huawei-solar-lib (read 15 Nov 2026):
//   30000 model_name                     string, 15 registers
//   32064 INPUT_POWER                    I32 W   (PV DC) → pvW
//   37113 POWER_METER_ACTIVE_POWER       I32 W
//   37760 STORAGE_STATE_OF_CAPACITY      U16 ÷10 %
//   37765 STORAGE_CHARGE_DISCHARGE_POWER I32 W
// 32-bit values high word first (big-endian). Port 502.
// BACKLOG-DEVICES (L21, behind kHuaweiBatteryCheck), same source
// (registers.py and register_values.py, read 16 Nov 2026):
//   47000 STORAGE_UNIT_1_PRODUCT_MODEL   U16, 0 NONE, 1 LG-RESU, 2 LUNA2000
//   47089 STORAGE_UNIT_2_PRODUCT_MODEL   U16, same values
//   37758 STORAGE_RATED_CAPACITY         U32 Wh
//   37762 STORAGE_RUNNING_STATUS         U16, 0 OFFLINE ... 4 SLEEP MODE
// The library itself decides "no battery" from 47000/47089 = NONE
// (bridge.py, battery_1_type). Here: both read as 0 -> no battery, so no
// "batterij 0%"; running status OFFLINE -> no charge or power (a value
// of a battery that does not talk is not "nu"). A model register the
// inverter does not have (exception 0x02) changes nothing: then the
// charge is read as before.
// Signs [S, community, not from a Huawei document]: 37113 positive =
// export to the grid (TapHome's Huawei template, taphome.com/en/
// compatibility/huawei-sun2000-rtu), so gridW = -value; 37765 positive =
// charging (TapHome's SUN2000 TCP template), so batteryW = -value. The
// user can turn the grid sign around (DeviceConfig.flipSign).
// Unit id: huawei-solar-lib's default is 0 (SDongle), TapHome's 1 (the
// inverter directly): both are tried, 1 first; a saved link keeps the
// unit that answered. The SDongle needs ~1 s after connecting (the
// library's DEFAULT_WAIT = 1). Registers are asked in small blocks, as
// the dongle refuses reads across gaps.
library;

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import '../../config.dart' show huaweiBatteryCheckEnabled;
import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../modbus/modbus_tcp_client.dart';

const kHuaweiUnits = [1, 0];

class HuaweiModbusReader
    implements DeviceReader, DeviceInfoSource, DeviceUnitSource {
  final String host;
  final int port;
  final List<int> units;
  final bool flipGrid;
  final WordOrder order;
  final Duration settle;
  final DateTime Function() now;
  HuaweiModbusReader(this.host,
      {int? port,
      int? unit,
      this.flipGrid = false,
      WordOrder? order,
      this.settle = const Duration(seconds: 1),
      DateTime Function()? now})
      : port = port ?? 502,
        units = unit != null ? [unit] : kHuaweiUnits,
        order = order ?? WordOrder.highFirst,
        now = now ?? clock.now;

  @override
  String get source => 'Huawei';

  @override
  int? foundUnit;

  @override
  final Map<String, String> info = {};

  /// LAUNCH-FLAGS ([huaweiBatteryCheckEnabled]): per "host:port/unit",
  /// whether the inverter said it has no storage, and its rated capacity
  /// registers (null: not given). Kept for the app's run.
  static final Map<String, (bool, List<int>?)> _storage = {};

  /// Tests start from nothing known.
  @visibleForTesting
  static void forgetStorage() => _storage.clear();

  /// Tests: what is known, per "host:port/unit".
  @visibleForTesting
  static Map<String, (bool, List<int>?)> get storageKnown =>
      Map.unmodifiable(_storage);

  /// Logic cycle 2, round 7: each unit id gets its own connection and its
  /// own time. A unit that does not answer at all (a timeout closes the
  /// connection, Modbus client) used to end the reading, so unit 0 (the
  /// SDongle's) was never tried after a silent unit 1.
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    DeviceException? last;
    for (final u in units) {
      final c = await ModbusTcpClient.connect(host, port);
      try {
        return await _read(c, u).timeout(timeout,
            onTimeout: () =>
                throw const DeviceException(DeviceFault.unreachable, 'timeout'));
      } on DeviceException catch (e) {
        last = e;
        // Refused or not reachable: the device itself, not the unit.
        if (e.fault == DeviceFault.refused ||
            e.fault == DeviceFault.notPrivate) {
          rethrow;
        }
      } finally {
        c.close();
      }
    }
    throw last ?? const DeviceException(DeviceFault.unknownAnswer, 'no unit');
  }

  Future<LiveReading> _read(ModbusTcpClient c, int u) async {
    if (settle > Duration.zero) await Future<void>.delayed(settle);
    final pv = await c.readHoldingRegisters(u, 32064, 2);
    foundUnit = u;
    Future<List<int>?> opt(int a, int n) async {
      try {
        return await c.readHoldingRegisters(u, a, n);
      } on ModbusException catch (e) {
        if (e.code == 0x02) return null; // no meter / no battery
        rethrow;
      }
    }

    final model = await opt(30000, 15);
    if (model != null) {
      final s = String.fromCharCodes([
        for (final r in model) ...[r >> 8, r & 0xFF],
      ].where((b) => b >= 0x20 && b < 0x7F)).trim();
      if (s.isNotEmpty) info['model'] = s;
    }
    final grid = await opt(37113, 2);
    // BACKLOG-DEVICES (L21): is there a battery at all, and does it talk?
    var hasBattery = true;
    List<int>? rated;
    if (huaweiBatteryCheckEnabled) {
      // LAUNCH-FLAGS: what the inverter says about its storage does not
      // change while it runs, so it is asked once per address and unit
      // (a reader is made anew every round; the SDongle is slow, and four
      // more questions every 10 s could push a round past its timeout).
      // Any Modbus refusal of these extra questions (not only 0x02: some
      // firmware answers 0x04 or 0x06 for a register it does not serve)
      // counts as "not known": the reading goes on as in 1.0 and the
      // question is asked again next round.
      Future<List<int>?> extra(int a, int n) async {
        try {
          return await c.readHoldingRegisters(u, a, n);
        } on ModbusException {
          return null;
        }
      }

      final key = '$host:$port/$u';
      var known = _storage[key];
      if (known == null) {
        final m1 = await extra(47000, 1);
        final m2 = m1 == null ? null : await extra(47089, 1);
        if (m1 != null) {
          final none = m1.first == 0 && (m2 == null || m2.first == 0);
          known = (none, none ? null : await extra(37758, 2));
          _storage[key] = known;
        }
      }
      if (known != null) {
        if (known.$1) hasBattery = false;
        rated = known.$2;
      }
      if (hasBattery) {
        final st = await extra(37762, 1);
        if (st != null && st.first == 0) hasBattery = false;
      }
    }
    final soc = hasBattery ? await opt(37760, 1) : null;
    final bat = soc == null ? null : await opt(37765, 2);
    final g = grid == null ? null : -s32(grid, 0, order).toDouble();
    final wh = rated == null ? null : u32(rated, 0, order).toDouble();
    return LiveReading(
      at: now().toUtc(),
      source: 'Huawei',
      // SM-011: no clamp here; LiveReading turns a small minus into 0 and
      // drops a large one (E32) instead of showing it as a real 0.
      pvW: s32(pv, 0, order).toDouble(),
      gridW: g == null ? null : (flipGrid ? -g : g),
      batteryW: bat == null ? null : -s32(bat, 0, order).toDouble(),
      batterySocPct: soc == null ? null : soc.first / 10,
      batteryWh: wh,
    );
  }
}
