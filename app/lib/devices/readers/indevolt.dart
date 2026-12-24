// INDEVOLT (20 December 2026; every device with a documented local interface
// that adds value): an INDEVOLT SolidFlex / PowerFlex (PG1000/2000/3000 series)
// or BK1600 over its OpenData local HTTP API, read only.
// [P] docs.indevolt.com/docs/hardware/open-data/introduction (read 20 Dec
//   2026): "Without relying on the INDEVOLT Server, users can still access
//   micro storage device functions directly through local interfaces";
//   "Integrate with third-party systems: such as Home Assistant or cloud
//   platforms".
// [P] …/open-data/http: "Device APIs are disabled by default and must be
//   enabled before use" (INDEVOLT app: Cloud Configuration, or Local
//   Bluetooth Configuration). "Request Address
//   http://{IP_ADDRESS}:8080/rpc/{API}"; example (retrieve battery SOC):
//   curl -g -X POST -H "Content-Type: application/json"
//   "http://192.168.1.75:8080/rpc/Indevolt.GetData?config={\"t\":[6002]}".
//   "Recommended request interval ≥ 5 seconds; Minimum Request Interval
//   1 second".
// [P] …/open-data/http-api: answer { "1664" : 100 , "1665" : 251 } ("Key:
//   cJSON Point. Value: Current value of the corresponding data point.";
//   "The supported cJSON Points vary by device model"). Points:
//   6000 BatteryPower W "Total Battery Pack Charge/Discharge Power.
//     Positive = Discharging; Negative = Charging" → batteryW as it is;
//   6001 BatteryState "1000: Static, 1001: Charging, 1002: Discharging";
//   6002 "Battery SOC Total" % → batterySocPct.
// A POST, because the maker's only read call (Indevolt.GetData) is a POST
// with the points in the query; it changes nothing. Never
// Indevolt.SetData, never User.SetConfig. Mode "HTTP" only (no login);
// "HTTP Digest" mode is not supported in this version (a 401 says so:
// DeviceFault.apiOff). Same guards as getLanJson: only a home-network
// address, no redirects, at most kMaxAnswerBytes, timeouts. Discovery
// (UDP broadcast) is not used: a manual IP. Not kept: nothing else of the
// answer.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// The OpenData HTTP port [P].
const kIndevoltPort = 8080;

/// The points asked for: battery power, battery state, battery SoC.
const kIndevoltPoints = [6000, 6001, 6002];

class IndevoltReader implements DeviceReader {
  final String host;
  final int port;
  final DateTime Function() now;
  IndevoltReader(this.host, {int? port, DateTime Function()? now})
    : port = port ?? kIndevoltPort,
      now = now ?? clock.now;

  @override
  String get source => 'Indevolt';

  /// The request URI (the config query is URL-encoded by [Uri]).
  Uri get uri => lanUri('http', host, port, '/rpc/Indevolt.GetData', {
    'config': jsonEncode({'t': kIndevoltPoints}),
  });

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await _lanPostJson(uri, timeout: timeout);
    if (status == 401 || status == 403) {
      throw const DeviceException(DeviceFault.apiOff, 'digest');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc());
  }

  /// [json]: the answer of Indevolt.GetData, point → value.
  static LiveReading parse(Map json, DateTime atUtc) {
    double? p(int point) {
      final d = numOrNull(json['$point']);
      return d == null || !d.isFinite ? null : d;
    }

    final w = p(6000);
    final soc = p(6002);
    final bw = w == null || w.abs() > kLiveMaxW ? null : w;
    final s = soc == null || soc < 0 || soc > 100 ? null : soc;
    if (bw == null && s == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    return LiveReading(
      at: atUtc,
      source: 'Indevolt',
      batteryW: bw,
      batterySocPct: s,
    );
  }
}

/// A POST with an empty JSON body and the guards of getLanJson: only a
/// home-network host, no redirects, at most [kMaxAnswerBytes], [timeout]
/// in all.
Future<(int, Object?)> _lanPostJson(
  Uri uri, {
  Duration timeout = kReadTimeout,
}) async {
  if (!isPrivateHost(uri.host)) {
    throw const DeviceException(DeviceFault.notPrivate);
  }
  if (InternetAddress.tryParse(uri.host) == null) {
    uri = uri.replace(host: await lanAddress(uri.host));
  }
  final client = HttpClient()
    ..connectionTimeout = kConnectTimeout
    ..findProxy = ((_) => 'DIRECT')
    ..userAgent = 'SunMoment';
  try {
    return await () async {
      final rq = await client.postUrl(uri);
      rq.followRedirects = false;
      rq.headers.contentType = ContentType.json;
      rq.contentLength = 0;
      final rs = await rq.close();
      final bytes = <int>[];
      await for (final chunk in rs) {
        bytes.addAll(chunk);
        if (bytes.length > kMaxAnswerBytes) {
          throw const DeviceException(DeviceFault.unknownAnswer, 'too big');
        }
      }
      Object? json;
      try {
        json = jsonDecode(utf8.decode(bytes));
      } on FormatException {
        json = null;
      }
      return (rs.statusCode, json);
    }().timeout(timeout);
  } on DeviceException {
    rethrow;
  } on TimeoutException {
    throw const DeviceException(DeviceFault.unreachable, 'timeout');
  } on SocketException catch (e) {
    throw socketFault(e);
  } on HttpException catch (e) {
    throw DeviceException(DeviceFault.unknownAnswer, e.message);
  } finally {
    client.close(force: true);
  }
}
