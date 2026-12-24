// P1-TELEGRAM (internal notes): the
// Homey Energy Dongle's local WebSocket, read only.
// [P] Athom, github.com/athombv/node-dsmr-parser (ISC), README and
// examples/homey-energy-dongle-ws.js (read 18 December 2026):
//   ws://<ip>:80/ws  → the meter's raw data, as it comes (no JSON);
//   mDNS `_energydongle._tcp`, TXT "p" (path; absent when the local API
//   is off) and "v" (version);
//   the local API is turned on in the dongle's settings in the Homey app;
//   at most two clients at once: close 1008 "Connection limit reached";
//   close 1008 "Local API disabled" when it is off.
// The app connects, waits for one whole telegram, and closes at once, so
// it holds one of the two places only for that moment. Only unencrypted
// DSMR (the Netherlands, Belgium): an encrypted meter (Luxembourg) or
// DLMS (the Nordics) gives no telegram, which says "unknownAnswer".
library;

import 'dart:async';
import 'dart:convert' show latin1;
import 'dart:io';

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../p1_telegram.dart';

/// The dongle's mDNS type (Athom's example).
const kHomeyDongleType = '_energydongle._tcp';

/// A DSMR 4 meter sends a telegram every 10 s (DSMR 5: every second), so
/// one read waits a little longer than that.
const kHomeyWait = Duration(seconds: 11);

class HomeyDongleReader implements DeviceReader {
  final String host;
  final int? port;
  final String path;
  final DateTime Function() now;
  HomeyDongleReader(this.host,
      {this.port, this.path = '/ws', DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  String get source => 'Homey';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final ip = await lanAddress(host);
    final uri = lanUri('ws', ip, port ?? 80, path);
    final wait = timeout < kHomeyWait ? kHomeyWait : timeout;
    final client = HttpClient()
      ..connectionTimeout = kConnectTimeout
      ..findProxy = ((_) => 'DIRECT')
      ..userAgent = 'SunMoment';
    WebSocket? ws;
    try {
      ws = await WebSocket.connect(uri.toString(), customClient: client)
          .timeout(kConnectTimeout + const Duration(seconds: 1));
      final telegram = await _oneTelegram(ws).timeout(wait);
      // Group T: the same telegram again keeps its first time.
      return p1Reading(telegram,
          P1Seen.at('$host:${port ?? ''}', telegram, now().toUtc()), source);
    } on DeviceException {
      rethrow;
    } on TimeoutException {
      throw const DeviceException(DeviceFault.unreachable, 'timeout');
    } on SocketException catch (e) {
      throw socketFault(e);
    } on WebSocketException catch (e) {
      throw DeviceException(DeviceFault.unknownAnswer, e.message);
    } on HttpException catch (e) {
      throw DeviceException(DeviceFault.unknownAnswer, e.message);
    } finally {
      unawaited(ws?.close(WebSocketStatus.normalClosure));
      client.close(force: true);
    }
  }

  /// The first whole telegram on [ws]; the dongle's own close as a fault.
  static Future<String> _oneTelegram(WebSocket ws) {
    final done = Completer<String>();
    final split = P1TelegramSplitter();
    var seen = 0;
    late final StreamSubscription<dynamic> sub;
    sub = ws.listen((data) {
      if (done.isCompleted) return;
      final text = data is String
          ? data
          : data is List<int>
              ? latin1.decode(data, allowInvalid: true)
              : '';
      seen += text.length;
      if (seen > kMaxAnswerBytes) {
        done.completeError(
            const DeviceException(DeviceFault.unknownAnswer, 'too big'));
        return;
      }
      for (final t in split.add(text)) {
        if (dsmrCrcOk(t)) {
          done.complete(t);
          return;
        }
      }
    }, onError: (Object e) {
      if (!done.isCompleted) {
        done.completeError(DeviceException(DeviceFault.unknownAnswer, '$e'));
      }
    }, onDone: () {
      if (!done.isCompleted) done.completeError(closeFault(ws.closeCode, ws.closeReason));
    }, cancelOnError: true);
    return done.future.whenComplete(sub.cancel);
  }

  /// What the dongle's close says: 1008 "Local API disabled" is an
  /// interface that is off; 1008 "Connection limit reached" means two
  /// other apps are reading it now.
  static DeviceException closeFault(int? code, String? reason) {
    final r = (reason ?? '').toLowerCase();
    if (code == 1008 && r.contains('disabled')) {
      return const DeviceException(DeviceFault.apiOff, 'local api');
    }
    if (code == 1008 && r.contains('limit')) {
      return const DeviceException(DeviceFault.unreachable, 'busy');
    }
    return DeviceException(DeviceFault.unknownAnswer, 'closed $code');
  }
}
