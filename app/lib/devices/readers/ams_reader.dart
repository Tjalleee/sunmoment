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
// can stay on. The meter ids, Wi-Fi and device fields of the answer are
// never kept.
// UURPRIJS THUIS (27 Dec 2026): the prices. [P] the same wiki page (read 27
// Dec 2026): GET /importprice.json (auth level 2, as /data.json) "Returns
// the day-ahead electricity import price series from the configured price
// service": "currency", "resolution" 15 or 60 (minutes), "cursor" "Zero-based
// index of the price point that is currently active", "prices" per kWh,
// "null for periods where no price is available"; "HTTP 404 when no price
// service is configured or no price data is currently available".
// [P] the firmware (github.com/UtilitechAS/amsreader-firmware,
// src/PriceService.cpp and LocalDay.h, read 27 Dec 2026): point 0 is
// midnight in Central European time, whatever the reader's own time zone,
// and the points count elapsed time (23 or 25 hours on a clock-change day).
// Kept only while the user has "plan with this price" on
// (data/home_prices.dart).
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../../data/day_prices.dart' show cetMidnightUtc;
import '../device_reader.dart';
import '../home_price_page.dart';

/// A home connection is never above this ([IammeterReader] uses the same).
const kAmsMaxW = 100000.0;

class AmsReaderReader implements DeviceReader, HomePriceSource {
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

  @override
  Future<HomePricePage?> readPrices({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/importprice.json'),
        timeout: timeout);
    if (status == 404) return null;
    if (status == 401 || status == 403) {
      throw const DeviceException(DeviceFault.expired, 'login');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parsePrices(json, now().toUtc());
  }

  /// [json]: the body of /importprice.json, read at [atUtc]. Null: no price
  /// in it. The reader does not say which day its list is about, so the
  /// point it calls "now" (cursor) must be the one [atUtc] lies in, or the
  /// one beside it (read just as the point changed): otherwise its clock is
  /// off, and every price would stand at the wrong hour.
  static HomePricePage? parsePrices(Map json, DateTime atUtc) {
    final cur = json['currency'];
    final res = json['resolution'];
    final cursor = json['cursor'];
    final prices = json['prices'];
    if (cur is! String ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(cur) ||
        (res != 15 && res != 60) ||
        cursor is! int ||
        prices is! List) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'prices');
    }
    final step = (res as int) * 60;
    final now = atUtc.millisecondsSinceEpoch ~/ 1000;
    // The Central European day that holds [atUtc].
    var day = DateTime.utc(atUtc.year, atUtc.month, atUtc.day + 1);
    while (cetMidnightUtc(day).isAfter(atUtc)) {
      day = DateTime.utc(day.year, day.month, day.day - 1);
    }
    final start = cetMidnightUtc(day).millisecondsSinceEpoch ~/ 1000;
    if (((now - start) ~/ step - cursor).abs() > 1) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'clock');
    }
    final slots = <PriceSlot>[
      for (final (i, v) in prices.indexed)
        if (v is num && v.isFinite)
          (
            from: start + i * step,
            to: start + (i + 1) * step,
            value: v.toDouble()
          ),
    ];
    final per = quartersOf(slots, atUtc);
    return per.isEmpty
        ? null
        : HomePricePage(
            currency: cur,
            perKwh: per,
            flat: samePrice(slots.map((s) => s.value)));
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
