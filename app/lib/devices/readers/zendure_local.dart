// KOPPEL-2 (internal notes §2.4): a Zendure SolarFlow
// over its local API (zenSDK), read only.
// [P] Zendure's own zenSDK (github.com/Zendure/zenSDK, README, docs/
// openapi.yaml 1.0.2 and internal notes, read 14 Nov 2026):
//   GET http://<ip>/properties/report → JSON with `properties`:
//     electricLevel    "Average state of charge across all packs (%)"
//     packInputPower   "Battery discharge power (W)"
//     outputPackPower  "Battery charge power (W)"
//     solarInputPower  "Total PV input power (W)"
//   "Unless otherwise specified, all int values are non-negative."
//   "Under EN 18031, HTTP requests are not supported by default. To enable
//   the local API, add HEMS and then exit to apply."
// Supported (README): SolarFlow 800 / 800 Plus / 800 Pro, 1600 AC+,
// 2400 AC / AC+ / Pro. `gridInputPower` is what the device takes from the
// grid, not the home's connection: not used as the grid value. Only GET
// (never /properties/write).
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

class ZendureLocalReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;
  ZendureLocalReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'Zendure';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/properties/report'),
        timeout: timeout);
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  static LiveReading parse(Map json, DateTime atUtc) {
    final p = json['properties'];
    if (p is! Map) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no properties');
    }
    double? nonNeg(Object? v) {
      final n = numOrNull(v);
      // Above kLiveMaxW is not a reading: two such channels would
      // otherwise cancel into a believable 0 W (Review review, 20 Dec 2026).
      return n == null || !n.isFinite || n < 0 || n > kLiveMaxW ? null : n;
    }

    final out = nonNeg(p['packInputPower']);
    final into = nonNeg(p['outputPackPower']);
    final soc = nonNeg(p['electricLevel']);
    final pv = nonNeg(p['solarInputPower']);
    if (out == null && into == null && soc == null && pv == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    // Verbeteringen E (E5): a channel that is there but not a reading
    // (absurd, negative, not a number) next to a valid 0 would still give
    // a believable 0 W; then the battery's power is not known at all.
    final outBad = p.containsKey('packInputPower') && out == null;
    final inBad = p.containsKey('outputPackPower') && into == null;
    return LiveReading(
      at: atUtc,
      source: 'Zendure',
      pvW: pv,
      batteryW: outBad || inBad || (out == null && into == null)
          ? null
          : (out ?? 0) - (into ?? 0),
      batterySocPct: soc,
    );
  }
}
