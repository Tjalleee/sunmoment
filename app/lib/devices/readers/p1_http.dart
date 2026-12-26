// 25 December 2026: two P1 readers on a Dutch or Belgian smart meter that
// hand on the meter's own telegram as text, read only:
// - Smartstuff P1 Dongle [P docs.smart-stuff.nl/dsmr-api/geavanceerd/
//   api-overzicht, read that day]: GET /api/v2/sm/telegram, "Ruw P1 telegram
//   zoals ontvangen van de slimme meter"; "Als Basic Auth is ingesteld,
//   geldt deze beveiliging ook voor de API's";
// - DSMR-logger with the DSMRloggerAPI firmware [P mrwheel-docs.gitbook.io/
//   dsmrloggerapi, "Slimme Meter gerelateerde restAPI's", MIT, read that
//   day]: GET /api/v1/sm/telegram, "precies zo als de Slimme Meter die ook
//   afgeeft", with line ends and checksum; no login.
// The power, its sign and its unit come from the telegram itself
// (p1_telegram.dart), checked by its CRC. The meter ids in it are never
// kept.
library;

import 'dart:convert' show base64, utf8;

import 'package:clock/clock.dart';
import '../../core/live_reading.dart';
import '../device_reader.dart';
import '../p1_telegram.dart';

const kSmartstuffPath = '/api/v2/sm/telegram';
const kDsmrLoggerPath = '/api/v1/sm/telegram';

class P1HttpReader implements DeviceReader {
  final String host;
  final int? port;
  final String path;
  @override
  final String source;

  /// Basic Auth, only when the owner switched it on.
  final String? user;
  final String? password;
  final DateTime Function() now;

  P1HttpReader(this.host,
      {required this.path,
      required this.source,
      this.port,
      this.user,
      this.password,
      DateTime Function()? now})
      : now = now ?? clock.now;

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final u = user;
    final (status, text) = await getLanText(lanUri('http', host, port, path),
        timeout: timeout,
        headers: u == null || u.isEmpty
            ? null
            : {
                'Authorization':
                    'Basic ${base64.encode(utf8.encode('$u:${password ?? ''}'))}',
              });
    if (status == 401 || status == 403) {
      // With a login the device refuses it; without one it wants one.
      throw u == null || u.isEmpty
          ? const DeviceException(DeviceFault.apiOff, 'login')
          : const DeviceException(DeviceFault.expired);
    }
    if (status != 200 || text == null) {
      throw DeviceException(DeviceFault.unknownAnswer, 'status $status');
    }
    return p1Reading(
        text, P1Seen.at('$host:${port ?? ''}', text, now().toUtc()), source);
  }
}
