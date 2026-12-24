// RES-KOPPEL-2 (internal notes §2.6): a
// Marstek Venus home battery over its Open API (JSON over UDP), read only.
// [P] Marstek's draft "Device Open API" PDF (eu.hamedata.com) and [S]
// github.com/taurgis/has-marstek-local-api (README and pymarstek/
// data_parser.py, read 15 Nov 2026):
//   UDP port 30000 (changeable in the Marstek app; Open API switched on
//   there). Request {"id": n, "method": "ES.GetStatus", "params":
//   {"id": 0}}; answer {"id": n, "result": {"bat_soc", "bat_power",
//   "pv_power", "ongrid_power", "offgrid_power", …}}.
//   bat_power: "API sign: + charging" (the integration negates it for
//   "positive = discharging") → batteryW = -bat_power. Some firmware
//   leaves bat_power out: then bat_power = pv_power - ongrid_power -
//   offgrid_power (same source). ongrid_power is the battery's own AC
//   port, not the home's connection: not used as the grid value.
//   ES.GetStatus often does not answer at once: asked twice at most.
// The user can turn the battery sign around (DeviceConfig.flipSign).
// Only to one home-network address, never a broadcast: finding the
// battery by broadcast (Marstek.GetDevice) is not built; the user types
// the address. Never ES.SetMode or any other *.Set.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';

const kMarstekPort = 30000;

/// The only request this reader builds.
const kMarstekMethod = 'ES.GetStatus';

class MarstekUdpReader implements DeviceReader {
  final String host;
  final int port;
  final bool flip;
  final Duration attempt;
  final DateTime Function() now;
  MarstekUdpReader(this.host,
      {int? port,
      this.flip = false,
      this.attempt = const Duration(milliseconds: 2400),
      DateTime Function()? now})
      : port = port ?? kMarstekPort,
        now = now ?? clock.now;

  @override
  String get source => 'Marstek';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final ip = InternetAddress(await lanAddress(host));
    final b = ip.rawAddress;
    // Never a broadcast address, also not a /24 one typed by hand.
    if (ip.type != InternetAddressType.IPv4 || b[3] == 255 || b[3] == 0) {
      throw const DeviceException(DeviceFault.notPrivate);
    }
    final RawDatagramSocket sock;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    } on SocketException catch (e) {
      throw socketFault(e);
    }
    sock.broadcastEnabled = false;
    final id = Random().nextInt(1 << 30) + 1;
    final ask = utf8.encode(jsonEncode({
      'id': id,
      'method': kMarstekMethod,
      'params': {'id': 0},
    }));
    final answers = StreamController<Map>.broadcast();
    sock.listen((e) {
      if (e != RawSocketEvent.read) return;
      final d = sock.receive();
      if (d == null || d.address != ip || d.port != port) return;
      if (d.data.length > kMaxAnswerBytes) return;
      try {
        final j = jsonDecode(utf8.decode(d.data));
        if (j is Map && j['id'] == id) answers.add(j);
      } on FormatException {
        // not JSON: not an answer
      }
    });
    final until = now().add(timeout);
    try {
      for (var i = 0; i < 2; i++) {
        final left = until.difference(now());
        if (left <= Duration.zero) break;
        try {
          sock.send(ask, ip, port);
        } on SocketException catch (e) {
          throw socketFault(e);
        }
        try {
          final j = await answers.stream.first
              .timeout(left < attempt ? left : attempt);
          return parse(j, now().toUtc(), flip: flip);
        } on TimeoutException {
          continue;
        } on StateError {
          continue;
        }
      }
      throw const DeviceException(DeviceFault.unreachable, 'timeout');
    } finally {
      sock.close();
      unawaited(answers.close());
    }
  }

  static LiveReading parse(Map json, DateTime atUtc, {bool flip = false}) {
    final r = json['result'];
    if (r is! Map) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no result');
    }
    // Verbeteringen E (E31): a term that is not finite or larger than any
    // home is no value, checked before deriving: 1e300 − 1e300 would
    // otherwise be a believable 0 W.
    double? ok(Object? v) {
      final n = numOrNull(v);
      return n == null || !n.isFinite || n.abs() > kLiveMaxW ? null : n;
    }

    final soc = numOrNull(r['bat_soc']);
    final pv = ok(r['pv_power']);
    var bat = ok(r['bat_power']);
    // A bat_power that is there but no value: not derived from the rest
    // (the device said something else than the terms would give).
    final batBad = numOrNull(r['bat_power']) != null && bat == null;
    final on = ok(r['ongrid_power']);
    final offRaw = r['offgrid_power'];
    final off = ok(offRaw);
    final offBad = numOrNull(offRaw) != null && off == null;
    if (bat == null && !batBad && pv != null && on != null && !offBad) {
      bat = pv - on - (off ?? 0);
    }
    if (soc == null && bat == null && pv == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    final w = bat == null ? null : -bat;
    return LiveReading(
      at: atUtc,
      source: 'Marstek',
      // AM1: a few watts below 0 (the panels' input at night) is 0 W.
      pvW: pvOrZero(pv),
      batteryW: w == null ? null : (flip ? -w : w),
      batterySocPct: soc == null || soc < 0 || soc > 100 ? null : soc,
    );
  }
}
