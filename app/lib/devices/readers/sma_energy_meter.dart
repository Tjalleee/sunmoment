// SMA Energy Meter (20 December 2026; every device with a documented local
// interface that adds value): an SMA Energy Meter (EMETER-10/20) or a Sunny
// Home Manager 2.0 (meter built in) as the grid meter, by listening to the
// telegrams it sends on the home network by itself. Read only: this reader
// never sends anything, not even a discovery query.
// [P] SMA's own "SMA ENERGY METER Meter Protocol", EMETER-Protocol-TI-en-10,
// Version 1.0, developer.sma.de/fileadmin/content/www.developer.sma.de/
// internal notes (read 20 Dec 2026):
//   "The protocol has the protocol ID 0x6069." "Speedwire sends and
//   receives UDP telegrams to the IANA registered Port 9522." "The order
//   is based on the Network Byte Order (Big-Endian)." Example telegram
//   (§4): offset 0 "SMA",0; 4: length 0x0004, tag 0x02A0; 8: group 1;
//   12: data length (0x002C), tag 0x0010 "SMA Net 2"; 16: 0x6069; 18–23:
//   SUSy-ID (2 bytes) + serial (4 bytes); 24–27: "Ticker measuring time
//   in ms (with overflow)"; from 28: OBIS identifier (4 bytes: channel B,
//   index C, type D, tariff E) + value; ends with length 0 and tag 0.
//   "Energy meters always use measuring type 8 … transmitted with a data
//   length of 8 bytes"; current average (type 4): 4 bytes; "Manufacturer
//   specific codes can only be 4 byte long" → a value is 8 bytes when D is
//   8, otherwise 4.
//   §3.1 "Defined Channels": 1:1.4.0 "Active power/energy +" (= from the
//   grid), 1:2.4.0 "Active power/energy −" (= fed in). Both are positive
//   numbers: gridW = (1.4.0) − (2.4.0), the sign LiveReading uses.
//   §4.1: "SMA Solar Technology AG uses the channel identifier 0 for the
//   internal measurements" (channels 1–10 for extra circuits), while the
//   §4 example writes 0x01 "default channel". So channel 0 is used, and
//   channel 1 only when a telegram has no channel 0 at all.
//   UNIT: §3.3 "Resolution of the Measured Values": "0.1 W · 1 Ws · 1 mA ·
//   1 mV". The §4 example ("only exemplary values") says 0x2CBB = "11.451
//   kW are equivalent to 11451 W", i.e. 1 W. The PDF contradicts itself;
//   the normative §3.3 is the default (wattsPerUnit 0.1) and the
//   constructor takes another value. To be confirmed in the device test
//   against the inverter's display.
// [P] SMA's "Speedwire Device Discovery", SpeedwireDD-TI-en-10.pdf (same
//   folder, read 20 Dec 2026): "the multicast address 239.12.255.254 via
//   port 9522". The EMETER PDF itself does not name the group; that the
//   meter sends there (about once a second) is community knowledge, to be
//   confirmed in the device test.
// Only telegrams whose sender is the configured home-network address are
// read (and, optionally, only from one serial number, for a home with
// several meters). The SUSy-ID and serial number are never kept.
// Platform: Android needs a WifiManager.MulticastLock while listening and
// the CHANGE_WIFI_MULTICAST_STATE permission; iOS needs the
// com.apple.developer.networking.multicast entitlement (Apple's approval).
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../multicast_lock.dart';

/// Speedwire's port (IANA registered).
const kSmaPort = 9522;

/// The Speedwire multicast group (SpeedwireDD-TI-en-10).
const kSmaGroup = '239.12.255.254';

/// The energy meter protocol id (EMETER-Protocol-TI-en-10 §2).
const kSmaEmeterProtocol = 0x6069;

/// §3.3: "Resolution … 0.1 W".
const kSmaWattsPerUnit = 0.1;

/// A real telegram is some hundreds of bytes; anything larger is skipped.
const kSmaMaxDatagram = 2048;

/// Tests only: listen without joining the multicast group (unicast from
/// 127.0.0.1), because a test machine may have no multicast route.
@visibleForTesting
bool debugSmaSkipJoin = false;

class SmaEnergyMeterReader implements DeviceReader {
  final String host;

  /// Only telegrams of this meter serial number (several meters on one
  /// network); null: any meter at [host].
  final int? serial;
  final double wattsPerUnit;
  final int port;
  final DateTime Function() now;
  SmaEnergyMeterReader(
    this.host, {
    this.serial,
    double? wattsPerUnit,
    int? port,
    DateTime Function()? now,
  }) : wattsPerUnit = wattsPerUnit ?? kSmaWattsPerUnit,
       port = port ?? kSmaPort,
       now = now ?? clock.now;

  @override
  String get source => 'SMA Energy Meter';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final ip = InternetAddress(await lanAddress(host));
    if (ip.type != InternetAddressType.IPv4) {
      throw const DeviceException(DeviceFault.notPrivate);
    }
    // Verbeteringen B5: Android filters multicast without the lock.
    if (debugSmaSkipJoin) return _listen(ip, timeout);
    return withMulticastLock(() => _listen(ip, timeout));
  }

  Future<LiveReading> _listen(InternetAddress ip, Duration timeout) async {
    final RawDatagramSocket sock;
    try {
      sock = await RawDatagramSocket.bind(
        InternetAddress.anyIPv4,
        port,
        reuseAddress: true,
      );
    } on SocketException catch (e) {
      throw socketFault(e);
    }
    final group = InternetAddress(kSmaGroup);
    var joined = false;
    final done = Completer<LiveReading>();
    DeviceException? last;
    try {
      if (!debugSmaSkipJoin) {
        try {
          sock.joinMulticast(group);
          joined = true;
        } on SocketException catch (e) {
          throw socketFault(e);
        } on OSError {
          throw const DeviceException(DeviceFault.unreachable, 'multicast');
        }
      }
      sock.listen((e) {
        if (e != RawSocketEvent.read || done.isCompleted) return;
        final d = sock.receive();
        if (d == null || d.address != ip) return;
        if (d.data.length > kSmaMaxDatagram) return;
        final sn = serialOf(d.data);
        if (sn == null) return; // not an energy meter telegram
        if (serial != null && sn != serial) return;
        try {
          done.complete(
            parse(d.data, now().toUtc(), wattsPerUnit: wattsPerUnit),
          );
        } on DeviceException catch (x) {
          last = x;
        }
      });
      return await done.future.timeout(
        timeout,
        onTimeout: () =>
            throw last ??
                const DeviceException(DeviceFault.unreachable, 'timeout'),
      );
    } finally {
      if (joined) {
        try {
          sock.leaveMulticast(group);
        } on Object catch (_) {}
      }
      sock.close();
    }
  }

  /// The serial number of an energy meter telegram (§4 offsets 20–23), or
  /// null when [d] is not one (no "SMA" header, no "SMA Net 2" tag or
  /// another protocol id). Only for filtering; never kept.
  static int? serialOf(Uint8List d) {
    if (!_isEmeter(d)) return null;
    return ByteData.sublistView(d).getUint32(20);
  }

  static bool _isEmeter(Uint8List d) {
    if (d.length < 28) return false;
    if (d[0] != 0x53 || d[1] != 0x4D || d[2] != 0x41 || d[3] != 0) {
      return false;
    }
    final b = ByteData.sublistView(d);
    return b.getUint16(14) == 0x0010 && b.getUint16(16) == kSmaEmeterProtocol;
  }

  /// The values of [d] by OBIS identifier "B:C.D.E" (§3), unsigned. 8-byte
  /// values for type D 8 (energy in Ws), 4-byte values otherwise.
  static Map<String, int> channels(Uint8List d) {
    if (!_isEmeter(d)) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'not emeter');
    }
    final b = ByteData.sublistView(d);
    // §4: the data length at 12 counts from the protocol id at 16.
    final end = 16 + b.getUint16(12);
    if (end > d.length) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'short');
    }
    final out = <String, int>{};
    var i = 28;
    while (i + 4 <= end) {
      final ch = d[i], c = d[i + 1], t = d[i + 2], e = d[i + 3];
      final n = t == 8 ? 8 : 4;
      if (i + 4 + n > end) {
        throw const DeviceException(DeviceFault.unknownAnswer, 'short');
      }
      final v = n == 8
          ? b.getUint32(i + 4) * 0x100000000 + b.getUint32(i + 8)
          : b.getUint32(i + 4);
      out.putIfAbsent('$ch:$c.$t.$e', () => v);
      i += 4 + n;
    }
    return out;
  }

  /// [d]: one energy meter datagram. gridW = active power + (1.4.0) minus
  /// active power − (2.4.0), times [wattsPerUnit].
  static LiveReading parse(
    Uint8List d,
    DateTime atUtc, {
    double wattsPerUnit = kSmaWattsPerUnit,
  }) {
    final m = channels(d);
    // §4.1: channel 0 for the meter itself; channel 1 only without it.
    final ch = m.containsKey('0:1.4.0') || m.containsKey('0:2.4.0') ? 0 : 1;
    final plus = m['$ch:1.4.0'];
    final minus = m['$ch:2.4.0'];
    if (plus == null || minus == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    final w = (plus - minus) * wattsPerUnit;
    if (!w.isFinite || w.abs() > 100000) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
    }
    return LiveReading(at: atUtc, source: 'SMA Energy Meter', gridW: w);
  }
}
