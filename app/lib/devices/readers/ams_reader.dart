// AMS-READER (19 December 2026): an "AMS reader" of amsleser.no
// (Utilitech AS: Pow-K, Pow-U, Pow-P1) on the meter's HAN or P1 port, as
// the grid meter, read only.
// [P] the maker's written answer to the owner, 19 December 2026: reading
//   the local JSON endpoints of the owner's own device on the owner's
//   request is fine, no separate terms; the web interface can have a
//   password; no HTTPS on the device; use a parser that tolerates new
//   fields. The answer is kept by the owner in Gmail; no name or address
//   of the sender is in the repo.
// [P] wiki.amsleser.no/en/api/http-json (read 19 Dec 2026):
//   GET /data.json (auth level 2: any login, or none when security is
//   off): "i" active import power W, "e" active export power W, "w" net
//   import − export W (negative when exporting); "hm" the meter link:
//   1 ok, 2 waiting or stale (15–30 s), 3 error (> 30 s or an error code).
//   GET /realtime.json (no auth): a ring buffer of 360 samples, 10 s
//   apart, net active power in W (negative = net export), "ordered from
//   oldest to newest within the requested window"; size is capped at 360.
// So with a password on the reader the app needs no login: it reads the
// newest sample of the whole buffer (offset 0, size 360) and the password
// can stay on. The meter ids, prices, Wi-Fi and device fields of the
// answer are never kept.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

/// A home connection is never above this ([IammeterReader] uses the same).
const kAmsMaxW = 100000.0;

class AmsReaderReader implements DeviceReader {
  final String host;
  final int? port;
  final DateTime Function() now;
  AmsReaderReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'AMS reader';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/data.json'),
        timeout: timeout);
    if (status == 200 && json is Map) return parseData(json, now().toUtc());
    if (status != 401 && status != 403) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    // A password on the reader: the ring buffer needs no login [P wiki].
    final (rs, rj) = await getLanJson(
        lanUri('http', host, port, '/realtime.json',
            const {'offset': '0', 'size': '360'}),
        timeout: timeout);
    if (rs != 200 || rj is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'realtime $rs');
    }
    return parseRealtime(rj, now().toUtc());
  }

  /// [json]: the body of /data.json. Import − export; "w" when those two
  /// are missing. A meter link in error ("hm" 3) is no reading.
  static LiveReading parseData(Map json, DateTime atUtc) {
    if (json['hm'] == 3) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'meter link');
    }
    final i = _w(json['i']);
    final e = _w(json['e']);
    double? w;
    if (i != null && e != null && i >= 0 && e >= 0) {
      w = i - e;
    } else {
      w = _w(json['w']);
    }
    if (w == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'AMS reader', gridW: w);
  }

  /// [json]: the body of /realtime.json for the whole buffer: the last
  /// value is the newest 10-second sample.
  static LiveReading parseRealtime(Map json, DateTime atUtc) {
    final data = json['data'];
    final w = data is List && data.isNotEmpty ? _w(data.last) : null;
    if (w == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'AMS reader', gridW: w);
  }

  static double? _w(Object? v) {
    final d = numOrNull(v);
    return d != null && d.isFinite && d.abs() <= kAmsMaxW ? d : null;
  }
}
