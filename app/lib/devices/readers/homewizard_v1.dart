// KOPPEL-1: HomeWizard P1 meter, local API v1 [P]
// (api-documentation.homewizard.com/docs/v1/measurement, read 14 Nov 2026):
// GET http://<ip>/api/v1/data. `active_power_w` is "the total active usage
// in watt"; the v2 page of the same meter says the phase values "will be
// negative when exporting" and the total is their sum, and both pages show
// the same negative example (-678 W): + taken from the grid, − fed in,
// which is LiveReading's convention as it is. Fields can be missing.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

class HomeWizardV1Reader implements DeviceReader, DeviceInfoSource {
  /// KOPPEL-4: meter model and DSMR version of the last answer, for the
  /// test report (fields of /api/v1/data in the v1 documentation [P]).
  @override
  Map<String, String> info = const {};

  final String host;
  final int? port;
  final DateTime Function() now;
  HomeWizardV1Reader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'HomeWizard';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port, '/api/v1/data'),
        timeout: timeout);
    // [P] api-documentation.homewizard.com/docs/v1/error-handling (read 25
    // Dec 2026): 403 with error 202 "API not enabled".
    if (status == 403) throw const DeviceException(DeviceFault.apiOff);
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    info = {
      if (json['meter_model'] case final String m) 'meter_model': m,
      if (json['smr_version'] case final num v) 'smr_version': '$v',
    };
    return parse(json, now().toUtc());
  }

  /// [json]: the body of /api/v1/data.
  static LiveReading parse(Map json, DateTime atUtc) {
    // Logic cycle 2, round 7: an Energy Socket or kWh meter answers on the
    // same path with its own `active_power_w` (a washing machine, the
    // panels), which is not the home's connection. [P] the v1 measurement
    // page: `smr_version`, `meter_model` and `unique_id` are in the P1
    // table only; `active_voltage_v`, `active_current_a`,
    // `active_apparent_power_va`, `active_reactive_power_var` and
    // `active_power_factor` only in the socket and kWh meter tables.
    if (!_p1Keys.any(json.containsKey) && _notP1Keys.any(json.containsKey)) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'not a P1 meter');
    }
    final w = numOrNull(json['active_power_w']);
    if (w == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'HomeWizard', gridW: w);
  }
}

const _p1Keys = ['smr_version', 'meter_model', 'unique_id'];
const _notP1Keys = [
  'active_voltage_v',
  'active_current_a',
  'active_apparent_power_va',
  'active_reactive_power_var',
  'active_power_factor',
];
