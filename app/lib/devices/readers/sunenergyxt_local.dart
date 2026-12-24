// SUNENERGYXT (21 December 2026, internal notes
// H-regio-nieuw.md §3): a SunEnergyXT BK215 / BK215 Plus balcony battery
// (formerly Sunlit) over its local API: JSON over TCP, read only, and
// only by listening — this reader never sends a byte.
// [P] SunEnergyXT's own "SunEnergyXT Batterie Lokale API v1.1, Stand:
// 2026-03-16" (d1skj1m2vbh93t.cloudfront.net/Balcony+energy+storage/
// Head+storage+BK215/SunEnergyXT_Batterie_Lokale_API_v1.1.pdf, the link
// the maker's site uses, read 21 Dec 2026):
//   "Diese API ermöglicht die Integration eines lokalen Systems im LAN,
//   zum Beispiel Home Assistant oder eines kundenseitigen Gateways, mit
//   einem SunEnergyXT-Batteriesystem."
//   "Voraussetzung für die Nutzung ist, dass in der App der lokale Modus
//   der Batterie aktiviert wurde." "Fernsteuerbefehle aus der App sowie
//   cloudbasierte Strategieänderungen bleiben jedoch gesperrt, bis der
//   lokale Modus wieder deaktiviert wird." (the help text must say so)
//   "Transportprotokoll: `TCP/IP`", "Standardport: `8000`",
//   "Nutzlastformat: `JSON`", "Empfohlenes Sitzungsmodell: dauerhafte
//   TCP-Verbindung".
//   "Empfangsseitig sollten Nachrichten zeilenbasiert oder anhand der
//   Klammerstruktur geparst werden." → split by brace structure.
//   Frame {"code": 24658, "data": {"t211": 88, …}}; 0x6052 / 24658
//   "5-Sekunden-Rundsendung"; 0x6055 / 24661 "Abfrageantwort für
//   5-Sekunden-Daten" (same fields; also accepted).
//   "In Rundsendedaten kennzeichnet `-1` in der Regel, dass ein Wert nicht
//   verfügbar, ungültig oder in der aktuellen Konfiguration nicht
//   unterstützt ist."
//   t211 "Batterie-SOC" R INT % "Angezeigter Gesamt-SOC des
//     Batteriesystems."
//   t33 "Gesamte Eingangsleistung" R INT W "entspricht dieser Wert der
//     gesamten MPPT-Eingangsleistung." → pvW
//   t34 "Gesamte Ausgangsleistung" R INT W "gesamten wechselrichterseitigen
//     Ausgangsleistung."
//   t711 "Netzeingangsleistung" R INT W "Momentane Leistung, die aktuell
//     aus dem Netz bezogen wird." "Nützlich zur Erkennung, ob das Gerät
//     derzeit über das AC-Netz geladen wird."
// t711 is what the battery itself takes from the grid to charge, not the
// home's connection: it is NOT the grid value (gridW stays null, as with
// Marstek's ongrid_power); it is kept in [lastState] with t34. The API has
// no battery power field, so batteryW stays null (no derived guess).
// Never code 24660 (a query), 24662 (write) or t598 (local mode): the
// reader only waits for the battery's own broadcast and closes.
// Discovery: the IP from the maker's app (the mDNS name is not given).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';

import '../../core/live_reading.dart';
import '../device_reader.dart';

const kSunEnergyXtPort = 8000;

/// "5-Sekunden-Rundsendung" and "Abfrageantwort für 5-Sekunden-Daten".
const kSunEnergyXtBroadcast = 24658;
const kSunEnergyXtQueryAnswer = 24661;

/// The battery sends every 5 s, so one read waits a little longer than
/// two periods (as the Homey dongle reader).
const kSunEnergyXtWait = Duration(seconds: 11);

/// What else the battery says, for the test report. Null: not said.
typedef SunEnergyXtState = ({double? outputW, double? gridChargeW});

class SunEnergyXtLocalReader implements DeviceReader {
  final String host;
  final int port;
  final DateTime Function() now;

  /// t34 and t711 at the last successful [read]; null before.
  SunEnergyXtState? lastState;

  SunEnergyXtLocalReader(this.host, {int? port, DateTime Function()? now})
    : port = port ?? kSunEnergyXtPort,
      now = now ?? clock.now;

  @override
  String get source => 'SunEnergyXT';

  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    final ip = await lanAddress(host);
    final wait = timeout < kSunEnergyXtWait ? kSunEnergyXtWait : timeout;
    final Socket s;
    try {
      s = await Socket.connect(ip, port, timeout: kConnectTimeout);
    } on SocketException catch (e) {
      throw socketFault(e);
    } on TimeoutException {
      throw const DeviceException(DeviceFault.unreachable, 'timeout');
    }
    try {
      final data = await _oneMessage(s).timeout(wait);
      final r = parse(data, now().toUtc());
      lastState = parseState(data);
      return r;
    } on TimeoutException {
      throw const DeviceException(DeviceFault.unreachable, 'timeout');
    } finally {
      s.destroy();
    }
  }

  /// The "data" of the first 5-second message on [s].
  static Future<Map> _oneMessage(Socket s) {
    final done = Completer<Map>();
    final split = SunEnergyXtSplitter();
    late final StreamSubscription<List<int>> sub;
    void fail(DeviceException e) {
      if (!done.isCompleted) done.completeError(e);
    }

    sub = s.listen(
      (bytes) {
        if (done.isCompleted) return;
        try {
          for (final o in split.add(bytes)) {
            final data = messageData(o);
            if (data != null) {
              done.complete(data);
              return;
            }
          }
        } on DeviceException catch (e) {
          fail(e);
        }
      },
      onError: (Object e) => fail(
        e is SocketException
            ? socketFault(e)
            : DeviceException(DeviceFault.unknownAnswer, '$e'),
      ),
      onDone: () =>
          fail(const DeviceException(DeviceFault.unreachable, 'closed')),
      cancelOnError: true,
    );
    return done.future.whenComplete(sub.cancel);
  }

  /// The "data" map of one JSON object [text] when it is a 5-second
  /// message (24658 or 24661); null for any other code. Throws when
  /// [text] is not JSON.
  static Map? messageData(String text) {
    final Object? j;
    try {
      j = jsonDecode(text);
    } on FormatException {
      throw const DeviceException(DeviceFault.unknownAnswer, 'not json');
    }
    if (j is! Map) return null;
    final code = j['code'];
    if (code != kSunEnergyXtBroadcast && code != kSunEnergyXtQueryAnswer) {
      return null;
    }
    final d = j['data'];
    return d is Map ? d : null;
  }

  /// [data]: the "data" of a 5-second message.
  static LiveReading parse(Map data, DateTime atUtc) {
    final soc = _v(data['t211']);
    final pv = _v(data['t33']);
    if (soc == null && pv == null) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'no values');
    }
    return LiveReading(
      at: atUtc,
      source: 'SunEnergyXT',
      pvW: pv,
      batterySocPct: soc,
    );
  }

  /// t34 (output) and t711 (taken from the grid to charge).
  static SunEnergyXtState parseState(Map data) =>
      (outputW: _v(data['t34']), gridChargeW: _v(data['t711']));

  /// A value, or null for -1 ("nicht verfügbar"), any negative or absurd
  /// number, or a non-number.
  static double? _v(Object? v) {
    final d = numOrNull(v);
    return d == null || !d.isFinite || d < 0 || d > kLiveMaxW ? null : d;
  }
}

/// Splits the TCP stream into whole JSON objects by their braces (the
/// API: "anhand der Klammerstruktur"), with strings and escapes respected.
/// Text between objects (the "\r\n") is skipped. Throws [DeviceException]
/// once more than [kMaxAnswerBytes] came in, or one object nests deeper
/// than any message of the API.
class SunEnergyXtSplitter {
  final _cur = <int>[];
  var _depth = 0;
  var _inString = false;
  var _escape = false;
  var _seen = 0;

  List<String> add(List<int> bytes) {
    _seen += bytes.length;
    if (_seen > kMaxAnswerBytes) {
      throw const DeviceException(DeviceFault.unknownAnswer, 'too big');
    }
    final out = <String>[];
    for (final b in bytes) {
      if (_depth == 0) {
        if (b == 0x7B) {
          // '{'
          _depth = 1;
          _cur
            ..clear()
            ..add(b);
        }
        continue;
      }
      _cur.add(b);
      if (_inString) {
        if (_escape) {
          _escape = false;
        } else if (b == 0x5C) {
          _escape = true;
        } else if (b == 0x22) {
          _inString = false;
        }
        continue;
      }
      if (b == 0x22) {
        _inString = true;
      } else if (b == 0x7B) {
        if (++_depth > 16) {
          throw const DeviceException(DeviceFault.unknownAnswer, 'nesting');
        }
      } else if (b == 0x7D) {
        if (--_depth == 0) {
          out.add(utf8.decode(_cur, allowMalformed: true));
          _cur.clear();
        }
      }
    }
    return out;
  }
}
