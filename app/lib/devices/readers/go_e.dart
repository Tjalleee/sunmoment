// GO-E (20 December 2026; every device with a documented local interface that
// adds value): a go-e Charger (V3/V4: Home+, Gemini, HOMEfix, PRO) over its
// local HTTP API v2, read only.
// [P] go-e's own GitHub, github.com/goecharger/go-eCharger-API-v2 (read
// 20 Dec 2026):
//   http-en.md: "the HTTP API (v2) has to be enabled from the app";
//   filter syntax since firmware 051.4: "/api/status?filter=rfb,alw,…"
//   (older firmware: filter=["…"], not built).
//   API_KEYS_FIRMWARE/apikeys-en.md, key table:
//   car  optional<uint8> "carState, null if internal error
//        (Unknown/Error=0, Idle=1, Charging=2, WaitCar=3, Complete=4,
//        Error=5)"
//   nrg  array "energy array, U (L1, L2, L3, N), I (L1, L2, L3), P (L1,
//        L2, L3, N, Total), pf (L1, L2, L3, N)" → index 11 is P Total.
//   wh   double "energy in Wh since car connected"
//   eto  uint64 "energy_total, measured in Wh" (asked, not kept)
//   hsa  bool "httpStaAuthentication" (how a login works is not
//        documented: a 401 is reported, the app does not log in).
// The key table gives NO unit for nrg's P. Taken as W (the energies are
// in Wh); a value above 100 kW is dropped as nonsense. Marked beta until
// a real device confirms it. Sign: a charger only takes power (≥ 0).
// Only GET, always filtered (the docs: unfiltered "shouldn't be used for
// productive setups"); never /api/set. Not kept: serial, eto, anything
// else.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// The only keys asked (go-e filter syntax ≥ 051.4, commas unescaped).
const kGoEFilter = 'filter=car,nrg,wh,eto';

/// Index of "P Total" in nrg (4 × U, 3 × I, then P L1, L2, L3, N, Total).
const kGoENrgTotal = 11;

/// What the charger says about the car. Null: not said.
typedef GoEState = ({bool? carConnected, bool? charging, double? sessionWh});

class GoEReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;

  /// The car's state at the last successful [read]; null before.
  GoEState? lastState;

  GoEReader(this.host, {this.port, DateTime Function()? now})
    : now = now ?? clock.now;

  @override
  String get source => 'go-e';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final uri = lanUri(
      'http',
      host,
      port,
      '/api/status',
    ).replace(query: kGoEFilter);
    final (status, json) = await getLanJson(uri, timeout: timeout);
    if (status == 401 || status == 403) {
      throw const DeviceException(DeviceFault.apiOff, 'login');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    final r = parse(json, now().toUtc());
    lastState = parseState(json);
    return r;
  }

  /// [json]: the body of /api/status?filter=car,nrg,wh,eto.
  static LiveReading parse(Map json, DateTime atUtc) {
    final nrg = json['nrg'];
    final w = nrg is List && nrg.length > kGoENrgTotal
        ? numOrNull(nrg[kGoENrgTotal])
        : null;
    // Group AM: a few watts below 0 with no car is 0 W (evOrZero).
    final ev = evOrZero(w);
    if (ev == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'go-e', evChargeW: ev);
  }

  static GoEState parseState(Map json) {
    final car = json['car'];
    final c = car is int ? car : (car is num ? car.toInt() : null);
    final (bool?, bool?) s = switch (c) {
      1 => (false, false),
      2 => (true, true),
      3 || 4 => (true, false),
      _ => (null, null), // 0, 5, null: error or unknown
    };
    final wh = numOrNull(json['wh']);
    return (
      carConnected: s.$1,
      charging: s.$2,
      sessionWh: wh == null || !wh.isFinite || wh < 0 ? null : wh,
    );
  }
}
