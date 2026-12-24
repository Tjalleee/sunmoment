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
//   ChaSt (124, 802): 1 OFF, 2 EMPTY, 3 DISCHARGING, 4 CHARGING, 5 FULL,
//                   6 HOLDING, 7 TESTING.
// "Not implemented": int16 0x8000, uint16 0xFFFF, acc32 0, sunssf 0x8000.
// The chain starts with "SunS" (0x5375 0x6E53) at 40000 (SMA SunSpec
// profile: register 40001 = protocol address 40000 [P]); 0 and 50000 are
// tried too. Pure: no I/O.
library;

/// "SunS".
const kSunSpecMarker = [0x5375, 0x6E53];

/// Where the chain may start, in the order tried.
const kSunSpecBases = [40000, 0, 50000];

/// The end of the chain.
const kSunSpecEnd = 0xFFFF;

/// A chain longer than this is not a real device.
const kSunSpecMaxModels = 64;

/// How many registers of each model this app needs (ID and L included).
int sunSpecNeeded(int id) => switch (id) {
      1 => 66,
      101 || 102 || 103 => 39,
      >= 201 && <= 204 => 55,
      124 => 23,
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

/// AM25: SunSpec St OFF and STANDBY: the inverter is not producing.
const kSunSpecStOff = 1;
const kSunSpecStStandby = 8;
int? acc32(int hi, int lo) {
  final v = (hi << 16) | lo;
  return v == 0 ? null : v;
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

  /// The meter's total power. Its sign differs per device and is not
  /// verified [NV], so it is kept here but not used as the grid value.
  double? meterW;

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
  switch (m.id) {
    case 1:
      if (r.length >= 66) {
        v.manufacturer = sunSpecString(r.sublist(2, 18));
        v.model = sunSpecString(r.sublist(18, 34));
        v.version = sunSpecString(r.sublist(42, 50));
        v.serial = sunSpecString(r.sublist(50, 66));
      }
    case 101 || 102 || 103:
      v.inverterW = scaled(i16(14), sf(15));
      v.inverterState = at(38) == null ? null : enum16(at(38)!);
    case >= 201 && <= 204:
      v.meterW = scaled(i16(18), sf(22));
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
