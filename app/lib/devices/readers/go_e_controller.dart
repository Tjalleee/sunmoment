// 25 December 2026: the go-e Controller, the meter go-e sells next to its
// charger, read only.
// [P] go-e's own GitHub, github.com/goecharger/go-eController-API (read
// that day):
//   http-en.md: "the HTTP API (v2) has to be enabled from the app"; the
//   example /api/status?filter=ccn,ccp,cec shows the categories in order:
//   Home, Grid, Car, Relais, Solar, Akku, …, with null for one without a
//   sensor;
//   apikeys-en.md: ccp "controller category powers"; modbus-en.md gives the
//   same categories' power in W.
// The categories can be renamed (ccn is writable), so the place counts, not
// the name. The key table states no sign: + is taken as from the grid, as
// evcc's template does (MIT, read that day); the user can turn it around.
// The battery's sign is not stated either, so it is not read.
// Only GET, always filtered; never /api/set.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

const kGoEControllerFilter = 'filter=ccp';
const _grid = 1, _solar = 4;

class GoEControllerReader implements DeviceReader {
  final String host;
  final int? port;
  final bool flip;
  final DateTime Function() now;
  GoEControllerReader(this.host,
      {this.port, this.flip = false, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'go-e Controller';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/api/status')
            .replace(query: kGoEControllerFilter),
        timeout: timeout);
    if (status == 401 || status == 403) {
      throw const DeviceException(DeviceFault.apiOff, 'login');
    }
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return parse(json, now().toUtc(), flip: flip);
  }

  /// [json]: the body of /api/status?filter=ccp.
  static LiveReading parse(Map json, DateTime atUtc, {bool flip = false}) {
    final ccp = json['ccp'];
    double? at(int i) {
      final v = ccp is List && i < ccp.length ? numOrNull(ccp[i]) : null;
      return v != null && v.isFinite && v.abs() <= kLiveMaxW ? v : null;
    }

    final grid = at(_grid), solar = pvOrZero(at(_solar));
    if (grid == null && solar == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(
        at: atUtc,
        source: 'go-e Controller',
        gridW: grid == null || !flip ? grid : -grid,
        pvW: solar);
  }
}
