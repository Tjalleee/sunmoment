// P1-TELEGRAM (internal notes): the
// smart meter's own telegram (DSMR, Dutch Smart Meter Requirements; the
// Belgian eMUCS uses the same lines), as a Homey Energy Dongle or a
// Chargee Sparky/Flint passes it on in the home wifi. Read only.
//
// [P] A telegram starts with `/`, ends with `!` and, from DSMR 4, four hex
// characters: a CRC16 (polynomial 0xA001 reflected, start 0) over every
// byte from `/` up to and including `!`, with CRLF line ends. DSMR 2.2/3
// has no CRC. Lines used: 1-0:1.7.0 (power taken from the grid, kW) and
// 1-0:2.7.0 (power given back, kW); without them the phases 21/41/61.7.0
// minus 22/42/62.7.0. Checked against Athom's test telegrams
// (github.com/athombv/node-dsmr-parser, ISC licence).
//
// Privacy: a telegram also carries the meter's equipment id (0-0:96.1.1),
// the gas meter's id and readings. Only the power lines are read; the
// telegram is never stored, logged or sent anywhere.
library;

import 'dart:convert' show latin1;

import '../core/live_reading.dart';
import 'device_reader.dart';

/// The largest telegram kept while waiting for its end (a DSMR 5
/// telegram with a long text message stays far below this).
const kMaxTelegramChars = 16 * 1024;

/// CRC16/ARC over [bytes], as DSMR 4 and 5 use it.
int dsmrCrc16(List<int> bytes) {
  var crc = 0;
  for (final b in bytes) {
    crc ^= b & 0xff;
    for (var i = 0; i < 8; i++) {
      crc = (crc & 1) != 0 ? (crc >> 1) ^ 0xA001 : crc >> 1;
    }
  }
  return crc & 0xffff;
}

/// Whether [telegram] (from `/` to `!XXXX`) carries a CRC that matches.
/// True when it has no CRC (DSMR 2.2/3). The line ends are tried as they
/// came and as CRLF (a gateway may hand the text on with LF only).
bool dsmrCrcOk(String telegram) {
  final bang = telegram.lastIndexOf('!');
  if (bang < 0) return false;
  final tail = telegram.substring(bang + 1).trim();
  if (tail.isEmpty) return true;
  if (!RegExp(r'^[0-9A-Fa-f]{4}$').hasMatch(tail)) return false;
  final want = int.parse(tail, radix: 16);
  final body = telegram.substring(0, bang + 1);
  bool ok(String t) {
    try {
      return dsmrCrc16(latin1.encode(t)) == want;
    } on ArgumentError {
      return false;
    }
  }

  if (ok(body)) return true;
  final crlf = body.replaceAll('\r\n', '\n').replaceAll('\n', '\r\n');
  return crlf != body && ok(crlf);
}

/// Cuts a stream of text into whole telegrams.
class P1TelegramSplitter {
  final StringBuffer _buf = StringBuffer();

  /// Adds [chunk]; returns the telegrams it completed (with their CRC
  /// when there is one). Text before a `/` is dropped.
  List<String> add(String chunk) {
    _buf.write(chunk);
    var s = _buf.toString();
    final out = <String>[];
    while (true) {
      final start = s.indexOf('/');
      if (start < 0) {
        s = '';
        break;
      }
      if (start > 0) s = s.substring(start);
      final bang = s.indexOf('!');
      if (bang < 0) break;
      // After `!`: four hex characters, or none (DSMR 2.2/3), then a line
      // end or the next telegram.
      final rest = s.substring(bang + 1);
      final m = RegExp(r'^([0-9A-Fa-f]{4})?(\r?\n|(?=/))').firstMatch(rest);
      if (m == null) {
        if (rest.length >= 6) {
          // Not a telegram's end: skip this start.
          s = s.substring(1);
          continue;
        }
        break;
      }
      out.add(s.substring(0, bang + 1 + (m.group(1)?.length ?? 0)));
      s = rest.substring(m.end);
    }
    if (s.length > kMaxTelegramChars) s = '';
    _buf
      ..clear()
      ..write(s);
    return out;
  }
}

/// The value of OBIS [code] (like `1-0:1.7.0`) in kW, or null.
double? _kw(String telegram, String code) {
  final m = RegExp('^${RegExp.escape(code)}\\(([0-9.]+)\\*(kW|W)\\)',
          multiLine: true)
      .firstMatch(telegram);
  if (m == null) return null;
  final v = double.tryParse(m.group(1)!);
  if (v == null) return null;
  return m.group(2) == 'W' ? v / 1000 : v;
}

/// The grid power in W of [telegram] (+ = from the grid), checked by its
/// CRC. Throws [DeviceException] (unknownAnswer) when it is not a whole,
/// valid telegram or has no power lines.
double p1GridW(String telegram) {
  final t = telegram.trimLeft();
  if (!t.startsWith('/') || !t.contains('!')) {
    throw const DeviceException(DeviceFault.unknownAnswer, 'no telegram');
  }
  if (!dsmrCrcOk(t)) {
    throw const DeviceException(DeviceFault.unknownAnswer, 'crc');
  }
  var imp = _kw(t, '1-0:1.7.0');
  var exp = _kw(t, '1-0:2.7.0');
  if (imp == null && exp == null) {
    double? sum(List<String> codes) {
      double? s;
      for (final c in codes) {
        final v = _kw(t, c);
        if (v != null) s = (s ?? 0) + v;
      }
      return s;
    }

    imp = sum(const ['1-0:21.7.0', '1-0:41.7.0', '1-0:61.7.0']);
    exp = sum(const ['1-0:22.7.0', '1-0:42.7.0', '1-0:62.7.0']);
  }
  if (imp == null && exp == null) {
    throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
  }
  // Verbeteringen E (E30): an impossible import or export alone is not a
  // reading; checked before subtracting, else two of them cancel into a
  // believable 0 W.
  if ((imp ?? 0) * 1000 > kLiveMaxW || (exp ?? 0) * 1000 > kLiveMaxW) {
    throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
  }
  final w = ((imp ?? 0) - (exp ?? 0)) * 1000;
  if (w.abs() > kLiveMaxW) {
    throw const DeviceException(DeviceFault.unknownAnswer, 'no power');
  }
  return w;
}

/// Group T (round 4): when a telegram was first read, per device. A
/// dongle that no longer gets telegrams from the meter (the cable came
/// loose) may keep handing on the last one; it then looked new on every
/// read, and Today showed its power as "nu" until the value had stood
/// still for 10 minutes ([LiveService.unfreeze], and never below 100 W).
/// Only a telegram with a time line (0-0:1.0.0): one with the very same
/// text, time line included, is the same telegram, and keeps the time it
/// was first read, so it ages as any reading. Without a time line (DSMR
/// 2.2) two telegrams of a quiet house may be alike: the time of now.
class P1Seen {
  P1Seen._();
  static final Map<String, (String, DateTime)> _seen = {};

  /// The time for [telegram] read from [device] at [nowUtc].
  static DateTime at(String device, String telegram, DateTime nowUtc) {
    final t = telegram.trim();
    if (!t.contains('\n0-0:1.0.0(')) {
      _seen.remove(device);
      return nowUtc;
    }
    final was = _seen[device];
    if (was != null && was.$1 == t && !nowUtc.isBefore(was.$2)) return was.$2;
    _seen[device] = (t, nowUtc);
    return nowUtc;
  }

  /// Tests start every case clean.
  static void reset() => _seen.clear();
}

/// [telegram] as a reading by [source].
LiveReading p1Reading(String telegram, DateTime atUtc, String source) =>
    LiveReading(at: atUtc, source: source, gridW: p1GridW(telegram));
