// POWERFOX-LOCAL (20 December 2026; every device with a documented local
// interface that adds value): a powerfox poweropti (PA201901, PA201902) or
// poweropti+ (PB202001) on a German modern meter, as the grid meter, over its
// local REST interface, read only.
// [P] the maker's PDF "Dokumentation Lokale Schnittstelle poweropti,
//   Ver. 1.01 / 06.11.2025" (support.powerfox.energy/hc/de/
//   article_attachments/40686230224401, as quoted in the research report
//   of 20 Dec 2026):
//   "Diese Dokumentation beschreibt die lokale REST-API („Lokale
//   Schnittstelle") der poweropti-Module PA201901, PA201902 und PB202001
//   (poweropti+)." GET http://<ip>/value with header "X-API-KEY"; "Der
//   initiale Wert ist die Geräte-ID des poweropti". "1.7.0" in W:
//   "Momentanleistung (positiv = Bezug, negativ = Einspeisung)"; 1.8.x and
//   2.8.0 in Wh. 401: "Falscher oder fehlender API-Key bzw. Schnittstelle
//   nicht freigeschaltet". "Die lokale Schnittstelle ist nur in Verbindung
//   mit dem powerfox PRO Service freigeschaltet." "Empfohlenes
//   Polling-Intervall: 1–2 s für Live-Anzeigen, ≥5 s für
//   Energiesteuerungen." Firmware "v2.02.07 oder höher".
// So + is from the grid, as the maker says: no turning around. The key
// (the device id from the label, or the key the owner set) is a secret of
// the link: it is sent only in the header, never logged or shown. A 401
// is "key wrong or PRO not active". The counters are not kept; the
// timestamp (Unix seconds: "timestamp": 1757053304 in the PDF's example;
// datetime.fromtimestamp(x, tz=UTC) in github.com/klaasnicolaas/
// python-powerfox, MIT, read 25 Dec 2026) says how old the value is. Discovery: the PDF names the host name "poweropti"
// (a plain name, not an mDNS service type); the user types the IP.
library;

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// A home connection is never above this ([IammeterReader] uses the same).
const kPowerfoxMaxW = 100000.0;

/// A value older than this is not shown (as with the other meters).
const kPowerfoxStaleAfter = Duration(minutes: 15);

/// A key the app will send: printable ASCII without spaces, 1–64 long (the
/// maker's key has 12 characters; this only keeps a header clean).
bool powerfoxKeyOk(String key) => RegExp(r'^[!-~]{1,64}$').hasMatch(key);

class PowerfoxLocalReader implements DeviceReader {
  final String host;
  final int? port;

  /// The X-API-KEY: at first the poweropti's device id.
  final String apiKey;
  final DateTime Function() now;
  PowerfoxLocalReader(
    this.host, {
    required this.apiKey,
    this.port,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'powerfox';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final key = apiKey.trim();
    if (!powerfoxKeyOk(key)) {
      throw const DeviceException(DeviceFault.apiOff, 'key');
    }
    final (status, json) = await getLanJson(
      lanUri('http', host, port, '/value'),
      timeout: timeout,
      headers: {'X-API-KEY': key},
    );
    if (status == 401 || status == 403) {
      throw const DeviceException(DeviceFault.apiOff, 'key or PRO');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /value: {"timestamp": …, "values": [{"obis":
  /// "1.7.0", "value": W}, …]}.
  static LiveReading parse(Map json, DateTime atUtc) {
    final values = json['values'];
    double? w;
    if (values is List) {
      for (final v in values) {
        if (v is Map && v['obis'] == '1.7.0') {
          w = numOrNull(v['value']);
          break;
        }
      }
    }
    if (w == null || !w.isFinite || w.abs() > kPowerfoxMaxW) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no 1.7.0');
    }
    var at = atUtc;
    final s = numOrNull(json['timestamp']);
    // Only with a clock that is set (after 2020).
    if (s != null && s > 1577836800 && s < 1e11) {
      final own =
          DateTime.fromMillisecondsSinceEpoch((s * 1000).round(), isUtc: true);
      if (atUtc.difference(own) > kPowerfoxStaleAfter) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'stale');
      }
      if (own.isBefore(atUtc)) at = own;
    }
    return LiveReading(at: at, source: 'powerfox', gridW: w);
  }
}
