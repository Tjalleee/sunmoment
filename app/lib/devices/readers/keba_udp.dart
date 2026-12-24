// KEBA P30 (20 December 2026; devices an installer has to switch on count too):
// a KEBA KeContact P30 c-/x-series car charger over its UDP interface, read
// only. The installer has to switch it on once (DIP switch DSW1.3 inside the
// box); the app never asks for installer codes.
// [P] KEBA's own "UDP Programmers Guide V2.05" (a.storyblok.com/f/40131/
// x/4aab015706/kecontactp30udp_pgen.pdf, linked from keba.com, read 20 Dec
// 2026):
//   "For the majority of UDP commands, the DIP switch DSW1.3 has to be set
//   to "ON"" (report 2 and report 3 included; "firmware version 3.9.24 or
//   higher").
//   "Send port = UDP 7090 / Receive port = UDP 7090"; "Always use direct
//   addressing"; "t_UDP_pause = 100 ms" between commands; "t_COM_pause =
//   5 s" between repetitions of a command: poll every 5 s or slower.
//   report 2: State 0 start-up, 1 "not ready for charging", 2 "Ready for
//   charging and waiting for reaction from vehicle", 3 "Charging", 4
//   "Error is present", 5 "temporarily interrupted"; Plug 0 "No cable is
//   plugged", 1 / 3 plugged into the station only, 5 "plugged into
//   charging station and vehicle but not locked", 7 "plugged into
//   charging station and vehicle, furthermore the cable is locked".
//   report 3: P "Power in mW (effective power)"; E pres "Energy
//   transferred in the current charging session in 0.1 Wh"; E total (not
//   kept).
//   An error answer starts with "TCH-ERR" (e.g. "Incorrect setting of the
//   DIP switch"): reported as the interface being off.
//   "The UDP interface must not be used together with the Modbus TCP
//   interface".
// Sign: a charger only takes power (≥ 0). Sends only the two texts
// "report 2" and "report 3", only to one home-network address, never a
// broadcast and never "i" (discovery). Not kept: Serial, Sec, RFID, the
// firmware string.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

/// KEBA's UDP port, for sending and for the answer.
const kKebaUdpPort = 7090;

/// The only texts this reader sends.
const kKebaReport2 = 'report 2';
const kKebaReport3 = 'report 3';

/// What the charger says about the car. Null: not said.
typedef KebaUdpState = ({
  bool? carConnected,
  bool? charging,
  double? sessionWh,
});

class KebaUdpReader implements DeviceReader {
  final String host;
  final int port;

  /// The local port the answer comes back to (7090 per KEBA; 0 in tests).
  final int localPort;
  final DateTime Function() now;

  /// The car's state at the last successful [read]; null before.
  KebaUdpState? lastState;
  /// Verbeteringen B25: also read the car's state ([lastState]); null:
  /// only in the link screen's test ([inDeviceTest]), so a live round
  /// sends only what Today uses.
  final bool? withState;

  KebaUdpReader(
    this.host, {
    int? port,
    int? localPort,
    this.withState,
    DateTime Function()? now,
  }) : port = port ?? kKebaUdpPort,
       localPort = localPort ?? kKebaUdpPort,
       now = now ?? clock.now;

  @override
  String get source => 'KEBA';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final ip = InternetAddress(await lanAddress(host));
    final b = ip.rawAddress;
    if (ip.type != InternetAddressType.IPv4 || b[3] == 255 || b[3] == 0) {
      throw const DeviceException(DeviceFault.notPrivate);
    }
    final RawDatagramSocket sock;
    try {
      sock = await RawDatagramSocket.bind(InternetAddress.anyIPv4, localPort);
    } on SocketException catch (e) {
      throw socketFault(e);
    }
    sock.broadcastEnabled = false;
    final state = withState ?? inDeviceTest;
    final reports = <int, Map>{};
    final done = Completer<void>();
    var refused = false;
    sock.listen((e) {
      if (e != RawSocketEvent.read) return;
      final d = sock.receive();
      if (d == null || d.address != ip || d.port != port) return;
      if (d.data.length > kMaxAnswerBytes) return;
      final String text;
      try {
        text = utf8.decode(d.data).trim();
      } on FormatException {
        return;
      }
      if (text.startsWith('TCH-ERR')) {
        refused = true;
        if (!done.isCompleted) done.complete();
        return;
      }
      try {
        final j = jsonDecode(text);
        final id = j is Map ? _num(j['ID'])?.toInt() : null;
        if (id == 2 || id == 3) reports[id!] = j as Map;
      } on FormatException {
        return;
      }
      // Without the state, report 3 (the power) is all a round needs.
      if ((reports.length == 2 || (!state && reports.containsKey(3))) &&
          !done.isCompleted) {
        done.complete();
      }
    });
    try {
      try {
        if (state) {
          sock.send(utf8.encode(kKebaReport2), ip, port);
          await Future<void>.delayed(const Duration(milliseconds: 100));
        }
        sock.send(utf8.encode(kKebaReport3), ip, port);
      } on SocketException catch (e) {
        throw socketFault(e);
      }
      try {
        await done.future.timeout(timeout);
      } on TimeoutException {
        // report 3 alone is still a power reading.
      }
      if (refused) {
        throw const DeviceException(DeviceFault.apiOff, 'TCH-ERR');
      }
      final r3 = reports[3];
      if (r3 == null) {
        throw const DeviceException(DeviceFault.unreachable, 'timeout');
      }
      final r = parse(r3, now().toUtc());
      if (state) lastState = parseState(reports[2], r3);
      return r;
    } finally {
      sock.close();
    }
  }

  /// [report3]: the JSON answer to "report 3".
  static LiveReading parse(Map report3, DateTime atUtc) {
    final mw = _num(report3['P']);
    // Group AM: a few watts below 0 with no car is 0 W (evOrZero).
    final w = mw == null ? null : evOrZero(mw / 1000);
    if (w == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'KEBA', evChargeW: w);
  }

  /// [report2], [report3]: the JSON answers (either may be missing).
  static KebaUdpState parseState(Map? report2, Map? report3) {
    final plug = _num(report2?['Plug'])?.toInt();
    final state = _num(report2?['State'])?.toInt();
    final bool? connected = switch (plug) {
      0 || 1 || 3 => false,
      5 || 7 => true,
      _ => null,
    };
    final bool? charging = switch (state) {
      3 => true,
      0 || 1 || 2 || 5 => false,
      _ => null, // 4: an error is present
    };
    final e = _num(report3?['E pres']);
    return (
      carConnected: connected,
      charging: charging,
      sessionWh: e == null || e < 0 ? null : e / 10,
    );
  }

  /// A number, also when KEBA sends it as text ("ID": "3").
  static double? _num(Object? v) {
    final d = v is String ? double.tryParse(v.trim()) : numOrNull(v);
    return d != null && d.isFinite ? d : null;
  }
}
