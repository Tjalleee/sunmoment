// KOPPEL-1: Fronius Solar API V1 [P], from Fronius's own "Fronius Solar
// API V1" operating instructions (42,0410,2012,EN 021-15052025, §4.11,
// read 14 Nov 2026): GET /solar_api/v1/GetPowerFlowRealtimeData.fcgi.
//   Body.Data.Site.P_Grid  "+ from grid, − to grid", null without a meter
//   Body.Data.Site.P_PV    production, null if the inverter is not running
//   Body.Data.Site.P_Akku  "− charge, + discharge", null if no battery
//   Body.Data.Inverters.<id>.SOC  % (optional); on GEN24 without a battery
//     falsely 0 until 1.17.x, so it is only used when P_Akku is not null.
//   Body.Data.Site.E_Total  "AC Energy [Wh] ever since" (edition 017 of
//     26 August 2021, read 26 December 2026; on GEN24 since 1.14, null
//     before). With a battery behind the same inverter it holds what the
//     battery gave too. E_Day is not used: always null on GEN24.
// Head.Status.Code 0 is OK. §3: on GEN24 a disabled Solar API answers 404.
// The Solar API is read-only; only GET.
library;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../../core/panel_counter.dart';
import '../device_reader.dart';

class FroniusSolarApiReader implements DeviceReader, DeviceInfoSource {
  /// KOPPEL-4: `Body.Data.Version` of the last answer (Listing 57), for
  /// the test report.
  @override
  Map<String, String> info = const {};

  final String host;
  final int? port;
  final DateTime Function() now;
  FroniusSolarApiReader(this.host, {this.port, DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'Fronius';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final (status, json) = await getLanJson(
        lanUri('http', host, port,
            '/solar_api/v1/GetPowerFlowRealtimeData.fcgi'),
        timeout: timeout);
    if (status == 404) throw const DeviceException(DeviceFault.apiOff);
    if (status != 200 || json is! Map) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    info = {
      if (json['Body'] case {'Data': {'Version': final Object v}})
        'powerflow_version': '$v',
    };
    return parse(json, now().toUtc());
  }

  /// [json]: the whole reply (Head and Body).
  static LiveReading parse(Map json, DateTime atUtc) {
    final code = switch (json['Head']) {
      {'Status': {'Code': final num c}} => c,
      _ => null,
    };
    final site = switch (json['Body']) {
      {'Data': {'Site': final Map s}} => s,
      _ => null,
    };
    if (code != 0 || site == null) {
      throw DeviceException(DeviceFault.unknownAnswer, 'code $code');
    }
    final akku = numOrNull(site['P_Akku']);
    double? soc;
    if (akku != null) {
      if (json['Body']['Data']['Inverters'] case final Map inv) {
        for (final v in inv.values) {
          final s = v is Map ? numOrNull(v['SOC']) : null;
          if (s != null) {
            soc = s;
            break;
          }
        }
      }
    }
    final pv = numOrNull(site['P_PV']);
    return LiveReading(
      at: atUtc,
      source: 'Fronius',
      gridW: numOrNull(site['P_Grid']),
      // SM-011: LiveReading turns a few watts below 0 into 0 and drops
      // more (E32); clamping here first made -1e300 a real-looking 0.
      pvW: pv,
      batteryW: akku,
      batterySocPct: soc,
      counter:
          akku != null ? null : _counter(numOrNull(site['E_Total'])),
    );
  }

  /// E_Total comes in whole tens, hundreds or thousands of Wh from some
  /// inverters: the round end is taken as the step.
  static PanelCounter? _counter(double? wh) => PanelCounter.of(wh,
      stepWh: wh == null || wh % 10 != 0
          ? 1
          : wh % 1000 == 0
              ? 1000
              : wh % 100 == 0
                  ? 100
                  : 10);
}
