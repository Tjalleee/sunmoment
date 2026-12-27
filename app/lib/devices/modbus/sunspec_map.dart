// KOPPEL-2 (internal notes §2.3): the SunSpec model
// chain and the points this app reads. Offsets are from the official
// model definitions, github.com/sunspec/models json/model_N.json (read 14
// Nov 2026), counted from the model's first register (ID at 0, L at 1):
//   1   Common      Mn @2 string16, Md @18 string16, Vr @42 string8,
//                   SN @50 string16
//   101/102/103     W @14 int16 (W_SF @15), WH @24 acc32 (WH_SF @26),
//                   St @38 enum16 (1 OFF … 4 MPPT … 7 FAULT, 8 STANDBY;
//                   symbols re-read in model_101.json on 18 Dec 2026)
//   201–204 meter   W @18 int16 (W_SF @22), TotWhExp @38 acc32,
//                   TotWhImp @46 acc32 (TotWh_SF @54)
//   124 storage     ChaState @8 uint16 % (ChaState_SF @22), ChaSt @11
//   802 battery     SoC @11 uint16 % (SoC_SF @56), ChaSt @16 enum16,
//                   W @47 int16 (W_SF @63)
//   Read on 25 December 2026, same source:
//   111/112/113 inverter in float32: W @22, St @48 (@38 is DCW)
//   211–214 meter in float32: W @28
//   160 MPPT    DCW_SF @4, N @8, then N blocks of 20 from @10: DCW @11
//   Read on 26 December 2026, same source (the lifetime counter):
//   111/112/113 WH @32 float32; 701 TotWhInj @19 uint64 (TotWh_SF @120)
//   701 DER AC  InvSt @4 (0 OFF, 1 SLEEPING, 2 STARTING, 3 RUNNING,
//               4 THROTTLED, 5 SHUTTING_DOWN, 6 FAULT, 7 STANDBY),
//               W @10 int16 ("positive for DER generation"), W_SF @116
//   713 storage SoC @4 uint16 % (Pct_SF @8)
//   714 DER DC  NPrt @4, DCW_SF @17, then ports of 25 from @20: PrtTyp @0
//               (0 PV, 1 ESS, …), DCW @12 int16
//   ChaSt (124, 802): 1 OFF, 2 EMPTY, 3 DISCHARGING, 4 CHARGING, 5 FULL,
//                   6 HOLDING, 7 TESTING.
// "Not implemented": int16 0x8000, uint16 0xFFFF, acc32 0, sunssf 0x8000.
// The chain starts with "SunS" (0x5375 0x6E53) at 40000 (SMA SunSpec
// profile: register 40001 = protocol address 40000 [P]); 0 and 50000 are
// tried too. Pure: no I/O.
library;

import 'dart:math' show max;
import 'dart:typed_data' show ByteData;

/// "SunS".
const kSunSpecMarker = [0x5375, 0x6E53];

/// Where the chain may start, in the order tried.
const kSunSpecBases = [40000, 0, 50000];

/// The end of the chain.
const kSunSpecEnd = 0xFFFF;

/// A chain longer than this is not a real device.
const kSunSpecMaxModels = 64;

/// The most blocks read of a model that repeats (160, 714).
const kSunSpecMaxBlocks = 8;

/// How many registers of each model this app needs (ID and L included).
///
/// [counter]: also model 701's lifetime counter, four registers further
/// (the other inverter models hold theirs in what is read anyway).
int sunSpecNeeded(int id, {bool counter = false}) => switch (id) {
      701 when counter => 121,
      1 => 66,
      101 || 102 || 103 => 39,
      111 || 112 || 113 => 49,
      >= 201 && <= 204 => 55,
      >= 211 && <= 214 => 30,
      124 => 23,
      160 => 10 + 20 * kSunSpecMaxBlocks,
      701 => 117,
      713 => 9,
      714 => 20 + 25 * kSunSpecMaxBlocks,
      802 => 64,
      _ => 0,
    };

/// One model in the chain: its id, where it starts (its ID register) and
/// its length L (registers after ID and L).
class SunSpecModel {
  final int id;
  final int start;
  final int length;
  const SunSpecModel(this.id, this.start, this.length);
}

int? int16(int r) => r == 0x8000 ? null : (r >= 0x8000 ? r - 0x10000 : r);
int? uint16(int r) => r == 0xFFFF ? null : r;
int? enum16(int r) => r == 0xFFFF ? null : r;

/// SunSpec St (models 101–103): FAULT.
const kSunSpecStFault = 7;

/// SunSpec St THROTTLED: the inverter gives less than the panels could.
const kSunSpecStThrottled = 5;

/// AM25: SunSpec St OFF and STANDBY: the inverter is not producing.
const kSunSpecStOff = 1;
const kSunSpecStStandby = 8;

/// SLEEPING: the state at night (SolarEdge: "Sleeping (auto-shutdown) –
/// Night mode"; Fronius lists it too).
const kSunSpecStSleeping = 2;

/// The states in which an inverter produces nothing.
const kSunSpecIdleStates = {
  kSunSpecStOff,
  kSunSpecStSleeping,
  kSunSpecStStandby,
};

/// Model 701's InvSt in the numbers of the older models' St, so that one
/// rule decides; null: a state this app does not use.
int? _stateOf701(int? s) => switch (s) {
      0 => kSunSpecStOff,
      1 => kSunSpecStSleeping,
      6 => kSunSpecStFault,
      7 => kSunSpecStStandby,
      _ => null,
    };

/// float32, high word first; "not implemented" is NaN.
double? float32(int hi, int lo) {
  final d = ByteData(4)
    ..setUint16(0, hi)
    ..setUint16(2, lo);
  final v = d.getFloat32(0);
  return v.isFinite ? v : null;
}

int? acc32(int hi, int lo) {
  final v = (hi << 16) | lo;
  return v == 0 ? null : v;
}

/// uint64, high word first; "not implemented" is all ones.
double? uint64(List<int?> r) {
  if (r.any((x) => x == null) || r.every((x) => x == 0xFFFF)) return null;
  var v = 0.0;
  for (final x in r) {
    v = v * 65536 + x!;
  }
  return v;
}

/// A scale factor: a power of ten, −10…10.
int? sunssf(int r) {
  final v = int16(r);
  return v == null || v < -10 || v > 10 ? null : v;
}

double? scaled(int? v, int? sf) {
  if (v == null || sf == null) return null;
  var x = v.toDouble();
  for (var i = 0; i < sf.abs(); i++) {
    x = sf > 0 ? x * 10 : x / 10;
  }
  return x;
}

/// A string point: two ASCII characters per register, NULs and spaces at
/// the end dropped. Null when empty or not printable.
String? sunSpecString(List<int> regs) {
  final b = <int>[];
  for (final r in regs) {
    b
      ..add(r >> 8)
      ..add(r & 0xFF);
  }
  final end = b.indexOf(0);
  final chars = end < 0 ? b : b.sublist(0, end);
  if (chars.any((c) => c < 0x20 || c > 0x7E)) return null;
  final s = String.fromCharCodes(chars).trim();
  return s.isEmpty ? null : s;
}

/// What the chain says, after reading the models this app knows.
class SunSpecValues {
  String? manufacturer, model, serial;

  /// KOPPEL-4: the firmware version (model 1 `Vr`), for the test report.
  String? version;

  /// KOPPEL-4: the model ids in the chain, in order.
  List<int>? models;

  /// Inverter AC power (W), ≥ 0 when producing.
  double? inverterW;
  int? inverterState;

  /// AC energy over the inverter's whole life (Wh) and its smallest step.
  double? inverterWh;
  double inverterWhStep = 1;

  /// St/InvSt THROTTLED: held back at the moment of reading.
  bool throttled = false;

  /// The meter's total power. Its sign differs per device and is not
  /// verified [NV], so it is kept here but not used as the grid value,
  /// except for a maker whose sign is known ([gridMeterW]).
  double? meterW;

  /// The power of the first meter that its own Common block calls
  /// "Export+Import" (SolarEdge's option text): the one at the grid
  /// connection, not a production or consumption meter. Sign as read.
  double? gridMeterW;

  /// The options text (Opt) of the last Common block after the first: a
  /// meter behind the inverter has its own.
  String? _meterOption;
  bool _hasCommon = false;

  /// DC power per tracker (model 160), in the device's order.
  List<double?> trackersW = const [];

  /// The panels' DC power from model 714's ports of type PV.
  double? pvPortsW;

  /// Battery charge (%), from 802 or else 124.
  double? socPct;

  /// The battery: + discharging, − charging (802 W with the direction of
  /// ChaSt; the model text does not say a sign). Null when not known.
  double? batteryW;

  bool hasStorage = false;
}

/// Reads the points of model [m] from [r] (its registers from its ID on,
/// at least [sunSpecNeeded] of them, or fewer when the model is shorter)
/// into [v].
void readSunSpecModel(SunSpecModel m, List<int> r, SunSpecValues v) {
  int? at(int i) => i < r.length && i < m.length + 2 ? r[i] : null;
  int? i16(int i) => at(i) == null ? null : int16(at(i)!);
  int? u16(int i) => at(i) == null ? null : uint16(at(i)!);
  int? sf(int i) => at(i) == null ? null : sunssf(at(i)!);
  void energy(double? wh, double step) {
    if (v.inverterWh != null || wh == null) return;
    v.inverterWh = wh;
    v.inverterWhStep = step;
  }

  double? f32(int i) =>
      at(i) == null || at(i + 1) == null ? null : float32(at(i)!, at(i + 1)!);
  void meter(double? w) {
    v.meterW ??= w;
    final opt = v._meterOption?.replaceAll(' ', '').toLowerCase();
    if (opt == 'export+import') v.gridMeterW ??= w;
  }

  switch (m.id) {
    case 1:
      // A meter behind the inverter brings its own Common block in the same
      // chain (SolarEdge): the first one is the inverter's.
      if (v._hasCommon) {
        v._meterOption =
            r.length >= 42 ? sunSpecString(r.sublist(34, 42)) : null;
      } else if (r.length >= 66) {
        v._hasCommon = true;
        v.manufacturer = sunSpecString(r.sublist(2, 18));
        v.model = sunSpecString(r.sublist(18, 34));
        v.version = sunSpecString(r.sublist(42, 50));
        v.serial = sunSpecString(r.sublist(50, 66));
      }
    // Some devices put the whole-number and the float model of the same
    // inverter in one chain: the first with a value counts, never both.
    case 101 || 102 || 103:
      v.inverterW ??= scaled(i16(14), sf(15));
      v.inverterState ??= at(38) == null ? null : enum16(at(38)!);
      if (at(38) == kSunSpecStThrottled) v.throttled = true;
      final wh = at(24) == null || at(25) == null
          ? null
          : acc32(at(24)!, at(25)!);
      energy(scaled(wh, sf(26)), scaled(1, sf(26)) ?? 1);
    case 111 || 112 || 113:
      v.inverterW ??= f32(22);
      v.inverterState ??= at(48) == null ? null : enum16(at(48)!);
      if (at(48) == kSunSpecStThrottled) v.throttled = true;
      final wh = f32(32);
      // A float32 holds 24 bits: above 16.8 MWh its step is over 1 Wh.
      energy(wh, wh == null ? 1 : max(1.0, wh / (1 << 23)));
    case 701:
      v.inverterW ??= scaled(i16(10), sf(116));
      v.inverterState ??= _stateOf701(at(4) == null ? null : enum16(at(4)!));
      if (at(4) == 4) v.throttled = true;
      final tot = uint64([for (var i = 19; i < 23; i++) at(i)]);
      final step = scaled(1, sf(120));
      if (tot != null && step != null) energy(tot * step, step);
    case >= 201 && <= 204:
      meter(scaled(i16(18), sf(22)));
    case >= 211 && <= 214:
      meter(f32(28));
    case 160:
      final n = u16(8);
      if (n == null || n > kSunSpecMaxBlocks) return;
      v.trackersW = [
        for (var i = 0; i < n; i++) scaled(u16(10 + 20 * i + 11), sf(4)),
      ];
    case 713:
      v.hasStorage = true;
      v.socPct ??= scaled(u16(4), sf(8));
    case 714:
      final n = u16(4);
      if (n == null || n > kSunSpecMaxBlocks) return;
      double? sum;
      for (var i = 0; i < n; i++) {
        final p = 20 + 25 * i;
        if (at(p) == 1) v.hasStorage = true;
        if (at(p) != 0) continue;
        final w = scaled(i16(p + 12), sf(17));
        // One port without a value: the sum would be too low.
        if (w == null) return;
        sum = (sum ?? 0) + w;
      }
      v.pvPortsW = sum;
    case 124:
      v.hasStorage = true;
      v.socPct ??= scaled(u16(8), sf(22));
    case 802:
      v.hasStorage = true;
      final soc = scaled(u16(11), sf(56));
      if (soc != null) v.socPct = soc;
      final w = scaled(i16(47), sf(63));
      final st = at(16) == null ? null : enum16(at(16)!);
      if (w != null) {
        // Logic cycle 2, round 7: 0 W is 0 W in any state (FULL, HOLDING):
        // the battery stands still, which is known.
        v.batteryW = w == 0 ? 0.0 : switch (st) {
          3 => w.abs(), // DISCHARGING
          4 => -w.abs(), // CHARGING
          _ => null,
        };
      }
  }
}
