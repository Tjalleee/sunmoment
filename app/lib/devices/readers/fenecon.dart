// FENECON / FEMS (20 December 2026; every device with a documented local
// interface that adds value): a FENECON Home (or any FEMS / OpenEMS Edge) over
// the "REST/JSON read access" app, read only.
// [P] docs.fenecon.de/en/fems/fems-app/interfaces/App_REST-JSON_read_
//   access.html (read 20 Dec 2026): base address
//   "http://<USER>:<PASSWORD>@<IP>:80/rest"; example request
//   "http://x:user@192.168.0.23:80/rest/channel/_sum/EssSoc"; example
//   answer {"address":"_sum/EssSoc","type":"INTEGER","accessMode":"RO",
//   "text":"","unit":"%","value":99}; "This app is included in the FEMS
//   standard scope of delivery." The user name is free, only the password
//   counts; the guest password is "user" by default. The page says header
//   authentication is needed ("Simple Authentication Requests" are not
//   supported), so the login goes in an Authorization: Basic header.
// [P] OpenEMS (EPL-2.0), io.openems.edge.common/.../sum/Sum.java
//   (develop, read 20 Dec 2026):
//   ESS_SOC "Range 0..100" → batterySocPct;
//   ESS_DISCHARGE_POWER "Actual AC-side battery discharge power of Energy
//     Storage System. Negative values for charge; positive for discharge"
//     → batteryW as it is;
//   GRID_ACTIVE_POWER "Grid exchange power. Negative values for
//     sell-to-grid; positive for buy-from-grid" → gridW as it is;
//   PRODUCTION_ACTIVE_POWER "Total production; always positive" → pvW.
// OpenEMS's REST controller allows 5 connections at once
// ("connectionlimit" default 5): this reader asks the four channels one
// after the other, each on its own connection that is closed before the
// next (one round per read). A channel the system does not have (no
// meter, no battery) answers 404 or "value": null and is left out. A 401
// is a changed password (DeviceFault.expired; apiOff with the default). The password is never
// logged. Never a write (the write app is a separate, paid app and is
// never used). Discovery: none documented, so a manual IP; FEMS listens
// on port 80, a DIY OpenEMS Edge usually on 8084 ([port]).
library;

import 'dart:convert';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../../core/panel_counter.dart';
import '../device_reader.dart';

/// The FEMS guest password ("user" by default).
const kFeneconDefaultPassword = 'user';

/// The four channels, in the order read.
const kFeneconChannels = [
  '_sum/EssSoc',
  '_sum/EssDischargePower',
  '_sum/GridActivePower',
  '_sum/ProductionActivePower',
];

/// Asked only for the panels' counter ([askPanelCounter]): Sum.java's
/// PRODUCTION_ACTIVE_ENERGY, "Accumulated electrical energy of DC- and
/// AC-side generators, e.g. photovoltaics", in Wh (read 26 December 2026).
const kFeneconEnergyChannel = '_sum/ProductionActiveEnergy';

class FeneconReader implements DeviceReader {
  final String host;
  final int? port;
  final String password;
  final DateTime Function() now;
  FeneconReader(
    this.host, {
    this.port,
    this.password = kFeneconDefaultPassword,
    DateTime Function()? now,
  }) : now = now ?? clock.now;

  @override
  String get source => 'FENECON';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final auth = base64.encode(utf8.encode('x:$password'));
    final values = <String, Object?>{};
    final sw = Stopwatch()..start();
    for (final ch in [
      ...kFeneconChannels,
      if (askPanelCounter) kFeneconEnergyChannel,
    ]) {
      final left = timeout - sw.elapsed;
      if (left <= Duration.zero) {
        throw const DeviceException(DeviceFault.unreachable, 'timeout');
      }
      final (status, json) = await getLanJson(
        lanUri('http', host, port, '/rest/channel/$ch'),
        timeout: left,
        headers: {'Authorization': 'Basic $auth'},
      );
      if (status == 401 || status == 403) {
        // Verbeteringen B7: a password the user typed is refused: the
        // login (expired); the guest default refused: still apiOff.
        throw DeviceException(
            password == kFeneconDefaultPassword
                ? DeviceFault.apiOff
                : DeviceFault.expired,
            'login');
      }
      // The counter is an extra: without it the reading stands.
      if (ch == kFeneconEnergyChannel && (status != 200 || json is! Map)) {
        continue;
      }
      if (status == 404) continue; // no such channel on this system
      if (status != 200 || json is! Map) {
        throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
      }
      values[ch] = json;
    }
    return parse(values, now().toUtc());
  }

  /// [answers]: channel address → its JSON answer (absent: not there).
  static LiveReading parse(Map<String, Object?> answers, DateTime atUtc) {
    double? v(String ch) {
      final a = answers[ch];
      if (a is! Map) return null;
      // The answer must be the channel asked for.
      if (a['address'] != null && a['address'] != ch) return null;
      final d = numOrNull(a['value']);
      return d == null || !d.isFinite ? null : d;
    }

    final soc = v('_sum/EssSoc');
    final bat = v('_sum/EssDischargePower');
    final grid = v('_sum/GridActivePower');
    final pv = v('_sum/ProductionActivePower');
    final wh = answers[kFeneconEnergyChannel];
    final energy = wh is Map && (wh['unit'] == 'Wh' || wh['unit'] == 'Wh_Σ')
        ? v(kFeneconEnergyChannel)
        : null;
    final r = LiveReading(
      at: atUtc,
      source: 'FENECON',
      batterySocPct: soc,
      batteryW: bat,
      gridW: grid,
      pvW: pvOrZero(pv), // Verbeteringen B9
      counter: PanelCounter.of(energy, atPanels: true),
    );
    if (r.batterySocPct == null &&
        r.batteryW == null &&
        r.gridW == null &&
        r.pvW == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    return r;
  }
}
