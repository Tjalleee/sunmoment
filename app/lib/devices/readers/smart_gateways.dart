// SMART-GATEWAYS (18 December 2026): the Smart Meter Gateway of Smart
// Gateways (Connectix), read only.
// [P] the maker's own written answer to the owner, 18 December 2026: no
// objection to the app reading the gateway ("Hier is de gateway juist
// voor bedoeld"), the address `http://[gateway-ip]:82/smartmeter/api/read`
// and an example answer: every value is a JSON string, e.g.
//   "PowerDelivered_total": "3.556", "PowerReturned_total": "0.000",
//   "PowerDelivered_l1": "2077" … "PowerDeliveredNetto": "3555".
// The totals follow the meter's DSMR lines 1-0:1.7.0 / 1-0:2.7.0 (kW; the
// example's 3.556 kW equals its phases 2077 + 298 + 1180 W). The app takes
// only those two totals: delivered − returned, in W. The meter ids, MAC
// address, gas and MQTT fields of the answer are never kept.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

/// The port of the maker's answer.
const kSmartGatewaysPort = 82;

class SmartGatewaysReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;
  SmartGatewaysReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'Smart Gateways';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port ?? kSmartGatewaysPort,
            '/smartmeter/api/read'),
        timeout: timeout);
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /smartmeter/api/read.
  static LiveReading parse(Map json, DateTime atUtc) {
    final inKw = _kw(json['PowerDelivered_total']);
    final outKw = _kw(json['PowerReturned_total']);
    if (inKw == null || outKw == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    // SM-011: a term above a home's [kLiveMaxW] is no value; before, 999 kW
    // in and 999 kW out made a plausible 0 W.
    final impossible = inKw * 1000 > kLiveMaxW || outKw * 1000 > kLiveMaxW;
    return LiveReading(
        at: atUtc,
        source: 'Smart Gateways',
        gridW: impossible ? null : ((inKw - outKw) * 1000).roundToDouble());
  }

  /// A value as the gateway sends it (text), or a number; never negative,
  /// never above 1000 kW (a home connection).
  static double? _kw(Object? v) {
    final d = v is num
        ? v.toDouble()
        : (v is String ? double.tryParse(v.trim()) : null);
    return d != null && d.isFinite && d >= 0 && d <= 1000 ? d : null;
  }
}
