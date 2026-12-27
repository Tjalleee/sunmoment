// ECHONET LITE (19 December 2026; all connectors with a documented local
// interface): the Japanese home energy standard. The app is a controller that
// only reads (ESV Get), one home-network address at a time.
// [P] the specifications, as the ECHONET Consortium publishes them
// (echonet.jp, read 19 Dec 2026). Their use: the Japanese notice on
// echonet.jp/spec_g/ says anyone may view them and develop products in
// line with them, and that legal compliance, certification and licences
// are the developer's own task; the English notice: "established without
// regard to industrial property rights". The owner asked the Consortium
// about a controller app on 19 Dec 2026 (no answer yet).
// [P] ECHONET Lite Specification Ver.1.14, Part II:
//   §3.1 (UDP): "The destination port number of a UDP packet is always
//   3610, irrespective of the type, such as request, response, or
//   notification." So the answer comes to port 3610 on the phone.
//   Frame: EHD1 0x10 (b7..b4 = 0001: ECHONET Lite), EHD2 0x81 (Format 1),
//   TID (2 bytes), SEOJ (3), DEOJ (3), ESV, OPC, then EPC PDC EDT.
//   ESV 0x62 Get, 0x72 Get_Res, 0x52 Get_SNA. Instance code 0x00 = all.
// [P] APPENDIX Detailed Requirements for ECHONET Device objects,
//   Release R rev.4 (26 Sep 2025):
//   controller class group 0x05, class 0xFF → SEOJ 05 FF 01;
//   household solar power generation 0x02 0x79, EPC 0xE0 "Measured
//     instantaneous amount of electricity generated", unsigned 2 bytes,
//     W, 0x0000–0xFFFD (0xFFFF overflow, 0xFFFE underflow);
//   storage battery 0x02 0x7D, EPC 0xD3 "Measured instantaneous
//     charging/discharging electric power", signed 4 bytes, W, + for
//     charging and − for discharging (0x7FFFFFFF / 0x80000000 over- and
//     underflow); EPC 0xE4 "Remaining stored electricity 3", 0–100 %;
//   low-voltage smart electric energy meter 0x02 0x88, EPC 0xE7
//     "Measured instantaneous electric power", signed 4 bytes, W
//     (0x80000000 underflow, 0x7FFFFFFF overflow, 0x7FFFFFFE no data).
//   The appendix gives no words for the sign of 0xE7; its "normal
//   direction" example is the "actual usage amount", so + is taken as
//   from the grid [NV]. The test report shows the sign.
//   Koppel-9 D (23 Dec 2026), Appendix Release R (English, 26 May 2023),
//   §3.3.25 low-voltage smart electric energy meter class (0x88), EPC 0xE7:
//   still no direction words; range "from -2,147,483,647 to 2,147,483,645
//   W", "No data: 0x7FFFFFFE" (handled below). The same appendix, for the
//   sub-metering meter's 0xE7, warns: "There are some meters that can
//   only output absolute values (positive numbers), even in cases where
//   the measured instantaneous electric power should be negative
//   numbers." Such a meter shows feeding in as taking: only a real
//   meter's test report can tell (it is listed in internal notes
//   zekerheid.md). No recorded real frame with a sign was found in open
//   source (pychonet's tests use made-up bytes).
// The app's battery sign is + discharging, so batteryW = −0xD3.
// Never a Set (0x60/0x61), never a multicast or broadcast: the user types
// the address of the controller, battery or power conditioner.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import '../../core/live_reading.dart';
import '../../core/panel_counter.dart';
import '../device_reader.dart';

const kEchonetPort = 3610;

/// The objects asked, with the properties asked of each.
const kEchonetAsks = <(int, int, List<int>)>[
  (0x02, 0x79, [0xE0]), // household solar power generation
  (0x02, 0x7D, [0xD3, 0xE4]), // storage battery
  (0x02, 0x88, [0xE7]), // low-voltage smart electric energy meter
];

/// Tests only: the port the phone listens on (the spec says 3610).
@visibleForTesting
int debugEchonetListenPort = kEchonetPort;

/// One ECHONET Lite Get frame (Format 1) for all instances (0x00) of the
/// class [group]/[cls].
Uint8List echonetGet(int tid, int group, int cls, List<int> epcs) =>
    Uint8List.fromList([
      0x10, 0x81, (tid >> 8) & 0xFF, tid & 0xFF,
      0x05, 0xFF, 0x01, // SEOJ: controller, instance 1
      group, cls, 0x00, // DEOJ: all instances
      0x62, epcs.length, // ESV Get, OPC
      for (final e in epcs) ...[e, 0x00],
    ]);

/// The properties of an answer to [tid] (Get_Res or Get_SNA), keyed by
/// (class group, class, instance, EPC); null when [data] is not such an
/// answer. Verbeteringen B13: the instance (SEOJ's third byte) is kept,
/// so two power conditioners or two batteries no longer overwrite each
/// other.
Map<(int, int, int, int), List<int>>? echonetParse(List<int> data, int tid) {
  if (data.length < 12 || data[0] != 0x10 || data[1] != 0x81) return null;
  if (((data[2] << 8) | data[3]) != tid) return null;
  final esv = data[10];
  if (esv != 0x72 && esv != 0x52) return null;
  final g = data[4], c = data[5], inst = data[6];
  final opc = data[11];
  final out = <(int, int, int, int), List<int>>{};
  var i = 12;
  for (var n = 0; n < opc; n++) {
    if (i + 2 > data.length) return null;
    final epc = data[i], pdc = data[i + 1];
    i += 2;
    if (i + pdc > data.length) return null;
    if (pdc > 0) out[(g, c, inst, epc)] = data.sublist(i, i + pdc);
    i += pdc;
  }
  return out;
}

/// "Measured cumulative amount of electric energy generated" of the solar
/// class, 0.001 kWh in 4 bytes (Appendix Release R, read 26 December
/// 2026). Asked only for the panels' counter ([askPanelCounter]).
const kEchonetGenerated = 0xE1;

class EchonetLiteReader implements DeviceReader {
  final String host;
  final int port;
  final DateTime Function() now;
  EchonetLiteReader(this.host, {int? port, DateTime Function()? now})
      : port = port ?? kEchonetPort,
        now = now ?? clock.now;

  @override
  String get source => 'ECHONET Lite';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final ip = InternetAddress(await lanAddress(host));
    final b = ip.rawAddress;
    if (ip.type != InternetAddressType.IPv4 || b[3] == 255 || b[3] == 0) {
      throw const DeviceException(DeviceFault.notPrivate);
    }
    final RawDatagramSocket sock;
    try {
      sock = await RawDatagramSocket.bind(
          InternetAddress.anyIPv4, debugEchonetListenPort,
          reuseAddress: true);
    } on SocketException catch (e) {
      throw socketFault(e);
    }
    sock.broadcastEnabled = false;
    final base = Random().nextInt(0xFF00);
    final tids = [for (var i = 0; i < kEchonetAsks.length; i++) base + i];
    final got = <(int, int, int, int), List<int>>{};
    final answered = <int>{};
    sock.listen((e) {
      if (e != RawSocketEvent.read) return;
      final d = sock.receive();
      if (d == null || d.address != ip || d.data.length > 512) return;
      for (final t in tids) {
        final m = echonetParse(d.data, t);
        if (m == null) continue;
        got.addAll(m);
        answered.add(t);
      }
    });
    try {
      for (var i = 0; i < kEchonetAsks.length; i++) {
        final (g, c, asked) = kEchonetAsks[i];
        final epcs = [
          ...asked,
          if (askPanelCounter && c == 0x79) kEchonetGenerated,
        ];
        try {
          sock.send(echonetGet(tids[i], g, c, epcs), ip, port);
        } on SocketException catch (e) {
          throw socketFault(e);
        }
      }
      // A node without one of the classes may stay silent, and a node
      // with two units of a class answers once per unit (B13): listen
      // the whole wait, then take what came.
      final wait = timeout < const Duration(milliseconds: 2500)
          ? timeout
          : const Duration(milliseconds: 2500);
      await Future<void>.delayed(wait);
      if (answered.isEmpty) {
        throw const DeviceException(DeviceFault.unreachable, 'timeout');
      }
      return fromInstances(got, now().toUtc());
    } finally {
      sock.close();
    }
  }

  /// The reading from the properties of one unit per class (keyed by
  /// class group, class and EPC).
  static LiveReading fromProperties(
          Map<(int, int, int), List<int>> p, DateTime atUtc) =>
      fromInstances({
        for (final e in p.entries)
          (e.key.$1, e.key.$2, 1, e.key.$3): e.value,
      }, atUtc);

  /// Verbeteringen B13: the reading from the answers of every unit (keyed
  /// by class group, class, instance and EPC): the solar and battery
  /// power summed over the units, the battery charge only when one
  /// battery said it (two charges are not one number), the meter's power
  /// from its first unit.
  static LiveReading fromInstances(
      Map<(int, int, int, int), List<int>> p, DateTime atUtc) {
    List<List<int>> all(int g, int c, int epc) {
      final ks = [
        for (final k in p.keys)
          if (k.$1 == g && k.$2 == c && k.$4 == epc) k,
      ]..sort((a, b) => a.$3 - b.$3);
      return [for (final k in ks) p[k]!];
    }

    double? add(double? t, double? v) => v == null ? t : (t ?? 0) + v;
    // Group AM (round 7): with more than one instance (two power
    // conditioners, two batteries) one that says over- or underflow made
    // the sum of the others look like the whole; then it is not known
    // (as APsystems' channels, E31).
    double? pv;
    var pvBad = false;
    for (final e0 in all(0x02, 0x79, 0xE0)) {
      if (e0.length != 2) {
        pvBad = true;
        continue;
      }
      final v = (e0[0] << 8) | e0[1];
      if (v <= 0xFFFD) {
        pv = add(pv, v.toDouble());
      } else {
        pvBad = true;
      }
    }
    if (pvBad) pv = null;
    double? bat;
    var batBad = false;
    for (final d3 in all(0x02, 0x7D, 0xD3)) {
      if (d3.length != 4) {
        batBad = true;
        continue;
      }
      final v = _s32(d3);
      if (v != 0x7FFFFFFF && v != -0x80000000 && v.abs() <= 100000) {
        bat = add(bat, -v.toDouble());
      } else {
        batBad = true;
      }
    }
    if (batBad) bat = null;
    double? soc;
    final socs = [
      for (final e4 in all(0x02, 0x7D, 0xE4))
        if (e4.length == 1 && e4[0] <= 100) e4[0].toDouble(),
    ];
    if (socs.length == 1) soc = socs.single;
    double? grid;
    for (final e7 in all(0x02, 0x88, 0xE7)) {
      if (e7.length != 4) continue;
      final v = _s32(e7);
      if (v != 0x7FFFFFFF && v != 0x7FFFFFFE && v != -0x80000000 &&
          v.abs() <= 100000) {
        grid = v.toDouble();
        break;
      }
    }
    // Every unit's own counter, or none: a part is not the roof.
    double? wh;
    final made = all(0x02, 0x79, kEchonetGenerated);
    if (made.isNotEmpty && made.length == all(0x02, 0x79, 0xE0).length) {
      for (final e1 in made) {
        final v = e1.length != 4 ? null : _s32(e1) & 0xFFFFFFFF;
        if (v == null || v > 999999999) {
          wh = null;
          break;
        }
        wh = add(wh, v.toDouble());
      }
    }
    if (pv != null && pv > kLiveMaxW) pv = null;
    if (pv == null && bat == null && soc == null && grid == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'nothing');
    }
    return LiveReading(
        at: atUtc,
        source: 'ECHONET Lite',
        pvW: pv,
        batteryW: bat,
        batterySocPct: soc,
        gridW: grid,
        counter: PanelCounter.of(wh, atPanels: true));
  }

  static int _s32(List<int> b) =>
      ByteData.sublistView(Uint8List.fromList(b)).getInt32(0);
}
