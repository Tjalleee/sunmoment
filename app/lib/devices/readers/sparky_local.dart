// P1-TELEGRAM (internal notes): the
// local API v1 of a Chargee Sparky or Flint, read only.
// [P] Chargee, github.com/chargee-energy/chargee-homeassistant (MIT),
// custom_components/chargee/api/client.py and README (read 18 December
// 2026): plain HTTP on port 80, on by default from firmware Sparky 95 /
// Flint 105 (in the Chargee app: Profile → your Address → My House →
// Local API); mDNS `_chargee_p1._tcp`.
//   GET /api              → product_type, product_name, firmware, "v1"
//   GET /api/v1/telegram  → the most recent raw DSMR telegram (text)
// The app reads only /api/v1/telegram and takes the power from the
// telegram itself (p1_telegram.dart), checked by its CRC. The telegram's
// meter id is never kept.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../p1_telegram.dart';

/// Chargee's mDNS type.
const kSparkyType = '_chargee_p1._tcp';

class SparkyLocalReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;
  SparkyLocalReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'Sparky';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, text) = await getLanText(
        lanUri('http', host, port, '/api/v1/telegram'),
        timeout: timeout);
    // An older firmware has no local API v1 at this path.
    if (status == 404) {
      throw const DeviceException(DeviceFault.apiOff, 'no v1');
    }
    if (status != 200 || text == null) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    // Group T: the same telegram again keeps its first time.
    return p1Reading(
        text, P1Seen.at('$host:${port ?? ''}', text, now().toUtc()), source);
  }
}
