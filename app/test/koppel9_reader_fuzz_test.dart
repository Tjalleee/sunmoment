// Koppel-9 D (23 Dec 2026): one shared, deterministic "fuzz" test that
// feeds every reader of app/lib/devices (local and cloud, HomeWizard left
// out on purpose) a long series of broken answers: invalid JSON, empty
// bodies, HTTP errors, an answer that never comes (time-out), an answer
// over the size cap, Modbus exceptions, cut-off and garbage frames,
// registers full of 0xFFFF / 0x8000 / random words, and JSON built from
// the reader's own field names with poison values (NaN, Infinity, 1e999,
// text where a number belongs, lists where a map belongs, huge numbers).
// Every reader must either reject with a DeviceException or give a
// reading that is sane (finite, within ±100 kW, PV ≥ 0, SoC 0–100): never
// a crash (TypeError, RangeError, FormatException, …) and never a
// nonsense value for the timer.
//
// The random parts use a fixed-seed generator: every run feeds exactly the
// same answers, so a failure can be reproduced.
//
// No reader works out power from the difference of two energy counters
// (checked 23 Dec 2026: none keeps a previous counter value), so a counter
// that resets cannot produce a jump; counters sent with impossible values
// are part of the poison below.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/p1_telegram.dart';
import 'package:sunmoment/devices/readers/ams_reader.dart';
import 'package:sunmoment/devices/readers/anker_solix.dart';
import 'package:sunmoment/devices/readers/apsystems_ez1.dart';
import 'package:sunmoment/devices/readers/bluetti_modbus.dart';
import 'package:sunmoment/devices/readers/bosch_k40.dart';
import 'package:sunmoment/devices/readers/cfos.dart';
import 'package:sunmoment/devices/readers/echonet_lite.dart';
import 'package:sunmoment/devices/readers/ecoflow_modbus.dart';
import 'package:sunmoment/devices/readers/ecotracker.dart';
import 'package:sunmoment/devices/readers/cozify_han.dart';
import 'package:sunmoment/devices/readers/go_e_controller.dart';
import 'package:sunmoment/devices/readers/iometer.dart';
import 'package:sunmoment/devices/readers/open_evse.dart';
import 'package:sunmoment/devices/readers/p1_http.dart';
import 'package:sunmoment/devices/readers/smart_evse.dart';
import 'package:sunmoment/devices/readers/stromleser.dart';
import 'package:sunmoment/devices/readers/esphome_p1.dart';
import 'package:sunmoment/devices/readers/evcc.dart';
import 'package:sunmoment/devices/readers/fenecon.dart';
import 'package:sunmoment/devices/readers/fox_ess_cloud.dart';
import 'package:sunmoment/devices/readers/fritz_smart_energy.dart';
import 'package:sunmoment/devices/readers/fronius_solar_api.dart';
import 'package:sunmoment/devices/readers/go_e.dart';
import 'package:sunmoment/devices/readers/goodwe_modbus.dart';
import 'package:sunmoment/devices/readers/home_assistant.dart';
import 'package:sunmoment/devices/readers/homevolt.dart';
import 'package:sunmoment/devices/readers/huawei_modbus.dart';
import 'package:sunmoment/devices/readers/iammeter.dart';
import 'package:sunmoment/devices/readers/indevolt.dart';
import 'package:sunmoment/devices/readers/iotawatt.dart';
import 'package:sunmoment/devices/readers/keba_modbus.dart';
import 'package:sunmoment/devices/readers/keba_udp.dart';
import 'package:sunmoment/devices/readers/kostal_ksem.dart';
import 'package:sunmoment/devices/readers/marstek_udp.dart';
import 'package:sunmoment/devices/readers/mennekes_amtron.dart';
import 'package:sunmoment/devices/readers/neurio.dart';
import 'package:sunmoment/devices/readers/nrgkick.dart';
import 'package:sunmoment/devices/readers/opendtu.dart';
import 'package:sunmoment/devices/readers/peblar.dart';
import 'package:sunmoment/devices/readers/powerfox_local.dart';
import 'package:sunmoment/devices/readers/senec_connect.dart';
import 'package:sunmoment/devices/readers/sessy.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'package:sunmoment/devices/readers/sma_energy_meter.dart';
import 'package:sunmoment/devices/readers/smart_gateways.dart';
import 'package:sunmoment/devices/readers/solakon_one.dart';
import 'package:sunmoment/devices/readers/solar_assistant.dart';
import 'package:sunmoment/devices/readers/sparky_local.dart';
import 'package:sunmoment/devices/readers/sunenergyxt_local.dart';
import 'package:sunmoment/devices/readers/sungrow_modbus.dart';
import 'package:sunmoment/devices/readers/sunspec_reader.dart';
import 'package:sunmoment/devices/readers/sunstrong_pvs.dart';
import 'package:sunmoment/devices/readers/tasmota.dart';
import 'package:sunmoment/devices/readers/victron_modbus.dart';
import 'package:sunmoment/devices/readers/victron_vrm.dart';
import 'package:sunmoment/devices/readers/warp.dart';
import 'package:sunmoment/devices/readers/wattwaechter.dart';
import 'package:sunmoment/devices/readers/youless.dart';
import 'package:sunmoment/devices/readers/zendure_local.dart';

import 'review_reader_test_support.dart';

final _at = DateTime.utc(2026, 12, 23, 12);

/// A small fixed-seed generator (Numerical Recipes LCG): the same numbers
/// on every run and every machine.
class _Rng {
  int _s;
  _Rng(int seed) : _s = seed & 0x7FFFFFFF;
  int next(int n) {
    _s = (1103515245 * _s + 12345) & 0x7FFFFFFF;
    return (_s >> 8) % n;
  }

  T pick<T>(List<T> xs) => xs[next(xs.length)];
}

/// Number tokens written into JSON text as they are (1e999 decodes to
/// Infinity in Dart).
const _numTokens = [
  '0', '-0', '1', '-1', '3.5', '2500', '-2500', '99999', '100001',
  '-100001', '1e6', '-1e6', '1e15', '-1e15', '1e999', '-1e999',
  '0.000001', '65535', '-32768', '4294967295', '-2147483648',
  '18446744073709551615', '123456789012345678901234567890',
];

const _strTokens = [
  '""', '"NaN"', '"Infinity"', '"-Infinity"', '"abc"', '"12.5"',
  '"-3000"', '"1e999"', '" 42 "', '"0x7FFF"', '"null"', '"true"',
  '"2026-12-23T12:00:00Z"', '"NOT_SYNCHRONIZED"', '"1,5"',
];

/// The string literals in a reader's source: the field names it looks for.
List<String> _vocab(String file) {
  final src = File('lib/devices/readers/$file').readAsStringSync();
  final out = <String>{};
  for (final m
      in RegExp(r"'([A-Za-z_/][A-Za-z0-9_./:\- ]{0,40})'").allMatches(src)) {
    out.add(m.group(1)!);
  }
  for (final m in RegExp(r'"([A-Za-z_/][A-Za-z0-9_./:\- ]{0,40})"')
      .allMatches(src)) {
    out.add(m.group(1)!);
  }
  return out.toList()..sort();
}

/// One random JSON text from [vocab] keys and poison values.
String _json(_Rng r, List<String> vocab, int depth) {
  final k = r.next(10);
  if (depth <= 0 || k < 3) {
    switch (r.next(5)) {
      case 0:
      case 1:
        return r.pick(_numTokens);
      case 2:
        return r.pick(_strTokens);
      case 3:
        return r.pick(['null', 'true', 'false']);
      default:
        return jsonEncode(vocab.isEmpty ? 'x' : r.pick(vocab));
    }
  }
  if (k < 8) {
    final n = 1 + r.next(8);
    final keys = <String>{for (var i = 0; i < n; i++) r.pick(vocab)};
    return '{${keys.map((key) => '${jsonEncode(key)}:${_json(r, vocab, depth - 1)}').join(',')}}';
  }
  final n = r.next(5);
  return '[${List.generate(n, (_) => _json(r, vocab, depth - 1)).join(',')}]';
}

/// Decoded random JSON; on the rare text Dart cannot decode, an empty map.
Object? _decoded(_Rng r, List<String> vocab) {
  try {
    return jsonDecode(_json(r, vocab, 4));
  } on FormatException {
    return <String, Object?>{};
  }
}

/// The verdict on one answer: a controlled rejection or a sane reading.
void _check(String who, FutureOr<LiveReading> Function() f) {
  try {
    final v = f();
    if (v is LiveReading) _sane(who, v);
  } on DeviceException {
    // controlled
  } catch (e, st) {
    fail('$who: ${e.runtimeType}: $e\n$st');
  }
}

Future<void> _checkAsync(String who, Future<LiveReading> Function() f) async {
  try {
    _sane(who, await f());
  } on DeviceException {
    // controlled
  } catch (e, st) {
    fail('$who: ${e.runtimeType}: $e\n$st');
  }
}

void _sane(String who, LiveReading r) {
  for (final (name, w) in [
    ('grid', r.gridW),
    ('pv', r.pvW),
    ('battery', r.batteryW),
    ('ev', r.evChargeW),
    ('heatpump', r.heatPumpW),
  ]) {
    if (w == null) continue;
    expect(w.isFinite, isTrue, reason: '$who $name $w');
    expect(w.abs(), lessThanOrEqualTo(kLiveMaxW), reason: '$who $name $w');
  }
  if (r.pvW != null) expect(r.pvW, greaterThanOrEqualTo(0), reason: who);
  if (r.evChargeW != null) {
    expect(r.evChargeW, greaterThanOrEqualTo(0), reason: who);
  }
  final soc = r.batterySocPct;
  if (soc != null) expect(soc, inInclusiveRange(0, 100), reason: '$who soc');
  for (final s in r.batterySocs ?? const <double>[]) {
    expect(s, inInclusiveRange(0, 100), reason: '$who socs');
  }
}

// ---------------------------------------------------------------- HTTP

/// What the loopback server answers next.
class _Reply {
  final int status;
  final String body;
  final bool hang;
  const _Reply(this.status, this.body, {this.hang = false});
}

typedef _Make = DeviceReader Function(int port);

/// Every reader that asks a device in the home over plain HTTP (JSON or
/// text), built directly so no secret store is needed. HomeWizard is not
/// here on purpose (it stays off). HTTPS readers (SunStrong, Bosch,
/// FRITZ!) and WebSocket readers (Home Assistant, Homey) are fed through
/// their parse functions below.
final Map<String, (String, _Make)> _http = {
  'Fronius': ('fronius_solar_api.dart',
      (p) => FroniusSolarApiReader('127.0.0.1', port: p)),
  'Zendure': ('zendure_local.dart',
      (p) => ZendureLocalReader('127.0.0.1', port: p)),
  'Shelly': ('shelly_em.dart', (p) => ShellyEmReader('127.0.0.1', port: p)),
  'OpenDTU': ('opendtu.dart', (p) => OpenDtuReader('127.0.0.1', port: p)),
  'APsystems': ('apsystems_ez1.dart',
      (p) => ApsystemsEz1Reader('127.0.0.1', port: p)),
  'Sparky': ('sparky_local.dart',
      (p) => SparkyLocalReader('127.0.0.1', port: p)),
  'EcoTracker': ('ecotracker.dart',
      (p) => EcoTrackerReader('127.0.0.1', port: p)),
  'IOmeter': ('iometer.dart', (p) => IometerReader('127.0.0.1', port: p)),
  'stromleser.one': ('stromleser.dart',
      (p) => StromleserReader('127.0.0.1', port: p)),
  'Smartstuff': ('p1_http.dart', (p) => P1HttpReader('127.0.0.1',
      path: kSmartstuffPath, source: 'Smartstuff', port: p)),
  'Cozify HAN': ('cozify_han.dart',
      (p) => CozifyHanReader('127.0.0.1', port: p)),
  'go-e Controller': ('go_e_controller.dart',
      (p) => GoEControllerReader('127.0.0.1', port: p)),
  'OpenEVSE': ('open_evse.dart', (p) => OpenEvseReader('127.0.0.1', port: p)),
  'SmartEVSE': ('smart_evse.dart',
      (p) => SmartEvseReader('127.0.0.1', port: p)),
  'Smart Gateways': ('smart_gateways.dart',
      (p) => SmartGatewaysReader('127.0.0.1', port: p)),
  'evcc': ('evcc.dart', (p) => EvccReader('127.0.0.1', port: p)),
  'IAMMETER': ('iammeter.dart', (p) => IammeterReader('127.0.0.1', port: p)),
  'IoTaWatt': ('iotawatt.dart', (p) => IotawattReader('127.0.0.1', port: p)),
  'AMS reader': ('ams_reader.dart',
      (p) => AmsReaderReader('127.0.0.1', port: p)),
  'YouLess': ('youless.dart', (p) => YoulessReader('127.0.0.1', port: p)),
  'ESPHome': ('esphome_p1.dart',
      (p) => EsphomeP1Reader('127.0.0.1', port: p)),
  'powerfox': ('powerfox_local.dart',
      (p) => PowerfoxLocalReader('127.0.0.1', apiKey: 'k', port: p)),
  'WattWächter': ('wattwaechter.dart',
      (p) => WattwaechterReader('127.0.0.1', port: p)),
  'Tasmota': ('tasmota.dart',
      (p) => TasmotaReader.forField('127.0.0.1', port: p)),
  'Peblar': ('peblar.dart',
      (p) => PeblarReader('127.0.0.1', token: 't', port: p)),
  'go-e': ('go_e.dart', (p) => GoEReader('127.0.0.1', port: p)),
  'NRGkick': ('nrgkick.dart', (p) => NrgkickReader('127.0.0.1', port: p)),
  'cFos': ('cfos.dart', (p) => CfosReader('127.0.0.1', port: p)),
  'WARP': ('warp.dart', (p) => WarpReader('127.0.0.1', port: p)),
  'Sessy': ('sessy.dart',
      (p) => SessyReader('127.0.0.1', username: 'u', password: 'p', port: p)),
  'Sessy P1': ('sessy.dart', (p) => SessyReader('127.0.0.1',
      username: 'u', password: 'p', port: p, kind: SessyKind.p1)),
  'FENECON': ('fenecon.dart', (p) => FeneconReader('127.0.0.1', port: p)),
  'Indevolt': ('indevolt.dart',
      (p) => IndevoltReader('127.0.0.1', port: p)),
  'Homevolt': ('homevolt.dart',
      (p) => HomevoltReader('127.0.0.1', password: 'p', port: p)),
  'Neurio': ('neurio.dart', (p) => NeurioReader('127.0.0.1', port: p)),
  'SolarAssistant': ('solar_assistant.dart',
      (p) => SolarAssistantReader('127.0.0.1', token: 't', port: p)),
};

List<_Reply> _httpReplies(String file, int seed) {
  final vocab = _vocab(file);
  final r = _Rng(seed);
  return [
    for (final b in malformedJson) _Reply(200, b),
    const _Reply(200, '<html><body>Login</body></html>'),
    const _Reply(200, '\u0000\u0001\u0002'),
    for (final s in [204, 301, 400, 401, 403, 404, 429, 500, 502, 503])
      _Reply(s, '{}'),
    _Reply(200, '{"x":"${'a' * 70000}"}'), // over the 64 KB cap
    _Reply(200, '${'[' * 300}${']' * 300}'), // very deep
    for (var i = 0; i < 40; i++) _Reply(200, _json(r, vocab, 4)),
  ];
}

Future<void> _fuzzHttp(String brand, String file, _Make make, int seed) async {
  allowTestLoopback();
  var next = const _Reply(200, '{}');
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  server.listen((rq) async {
    final reply = next;
    if (reply.hang) return; // never answers
    try {
      rq.response.statusCode = reply.status;
      rq.response.headers.contentType = ContentType.json;
      if (reply.status != 204) rq.response.write(reply.body);
      await rq.response.close();
    } catch (_) {
      // the reader gave up first
    }
  });
  for (final reply in _httpReplies(file, seed)) {
    next = reply;
    await _checkAsync('$brand ${reply.status} '
        '${reply.body.length > 60 ? reply.body.substring(0, 60) : reply.body}',
        () => make(server.port).read());
  }
  // An answer that never comes: a DeviceException in time, not a hang.
  next = const _Reply(200, '', hang: true);
  final sw = Stopwatch()..start();
  await expectLater(
    make(server.port).read(timeout: const Duration(milliseconds: 300)),
    throwsA(isA<DeviceException>()),
  );
  expect(sw.elapsed, lessThan(const Duration(seconds: 8)), reason: brand);
}

// --------------------------------------------------------------- Modbus

/// A Modbus TCP server that answers every holding/input register read
/// according to [mode]: a constant word, fixed-seed random words, an
/// exception, a cut-off or garbage frame, or a closed socket.
Future<int> _fakeModbus(String mode, int seed) async {
  allowTestLoopback();
  final r = _Rng(seed);
  final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
  final clients = <Socket>{};
  addTearDown(() async {
    for (final c in clients.toList()) {
      c.destroy();
    }
    await server.close();
  });
  server.listen((s) {
    clients.add(s);
    if (mode == 'close') {
      s.destroy();
      return;
    }
    var pending = <int>[];
    s.listen((data) {
      pending.addAll(data);
      while (pending.length >= 12) {
        final b = Uint8List.fromList(pending.sublist(0, 12));
        pending = pending.sublist(12);
        final q = ByteData.sublistView(b);
        final fc = b[7], n = q.getUint16(10);
        List<int> pdu;
        if (mode.startsWith('exc:')) {
          pdu = [fc | 0x80, int.parse(mode.substring(4))];
        } else if (mode == 'short') {
          pdu = [fc, n * 2, 0x12];
        } else if (mode == 'garbage') {
          final g = Uint8List(1 + r.next(20));
          for (var i = 0; i < g.length; i++) {
            g[i] = r.next(256);
          }
          s.add(g);
          continue;
        } else {
          final word = switch (mode) {
            'ffff' => () => 0xFFFF,
            '8000' => () => 0x8000,
            '7fff' => () => 0x7FFF,
            'zero' => () => 0,
            _ => () => r.next(0x10000),
          };
          pdu = [
            fc,
            (n * 2) & 0xFF,
            for (var i = 0; i < n; i++) ...() {
              final v = word();
              return [v >> 8, v & 0xFF];
            }(),
          ];
        }
        final reply = Uint8List(7 + pdu.length);
        ByteData.sublistView(reply)
          ..setUint16(0, q.getUint16(0))
          ..setUint16(2, 0)
          ..setUint16(4, pdu.length + 1);
        reply[6] = b[6];
        reply.setRange(7, reply.length, pdu);
        s.add(reply);
      }
    }, onError: (Object _) {}, onDone: () => clients.remove(s));
  });
  return server.port;
}

final Map<String, _Make> _modbus = {
  'Victron GX': (p) => VictronModbusReader('127.0.0.1', port: p),
  'Huawei': (p) => HuaweiModbusReader('127.0.0.1', port: p),
  'Sungrow': (p) => SungrowModbusReader('127.0.0.1', port: p),
  'SunSpec': (p) =>
      SunSpecReader('127.0.0.1', ports: [p], unitIds: const [1]),
  'GoodWe': (p) => GoodWeModbusReader('127.0.0.1', port: p),
  'Anker SOLIX': (p) => AnkerSolixReader('127.0.0.1', port: p),
  'KEBA P40': (p) => KebaModbusReader('127.0.0.1', port: p),
  'EcoFlow': (p) => EcoflowModbusReader('127.0.0.1', port: p),
  'BLUETTI': (p) => BluettiModbusReader('127.0.0.1', port: p),
  'BLUETTI S Meter': (p) =>
      BluettiModbusReader('127.0.0.1', port: p, kind: BluettiKind.meter),
  'KOSTAL KSEM': (p) => KostalKsemReader('127.0.0.1', port: p),
  'Solakon': (p) => SolakonOneReader('127.0.0.1', port: p),
  'MENNEKES': (p) => MennekesAmtronReader('127.0.0.1', port: p),
};

const _modbusModes = [
  'ffff', '8000', '7fff', 'zero', 'rand', 'exc:1', 'exc:2', 'exc:4',
  'exc:11', 'short', 'garbage', 'close',
];

// ---------------------------------------------------------- parse only

/// Readers whose answer does not come over plain HTTP or Modbus TCP
/// (UDP, HTTPS with a pinned certificate, WebSocket, the cloud), and the
/// HTTP parsers once more with deeper random JSON: their own parse
/// function with random JSON from their own field names.
final Map<String, (String, LiveReading Function(Object?))> _parsers = {
  'Marstek': ('marstek_udp.dart',
      (j) => MarstekUdpReader.parse(j is Map ? j : {}, _at)),
  'KEBA P30': ('keba_udp.dart',
      (j) => KebaUdpReader.parse(j is Map ? j : {}, _at)),
  'SunEnergyXT': ('sunenergyxt_local.dart',
      (j) => SunEnergyXtLocalReader.parse(j is Map ? j : {}, _at)),
  'EcoTracker': ('ecotracker.dart',
      (j) => EcoTrackerReader.parse(j is Map ? j : {}, _at)),
  'IOmeter': ('iometer.dart',
      (j) => IometerReader.parse(j is Map ? j : {}, _at)),
  'stromleser.one': ('stromleser.dart',
      (j) => StromleserReader.parse(j is Map ? j : {}, _at)),
  'Cozify HAN': ('cozify_han.dart',
      (j) => CozifyHanReader.parse(j is Map ? j : {}, _at)),
  'go-e Controller': ('go_e_controller.dart',
      (j) => GoEControllerReader.parse(j is Map ? j : {}, _at)),
  'OpenEVSE': ('open_evse.dart',
      (j) => OpenEvseReader.parse(j is Map ? j : {}, _at)),
  'SmartEVSE': ('smart_evse.dart',
      (j) => SmartEvseReader.parse(j is Map ? j : {}, _at)),
  'Smart Gateways': ('smart_gateways.dart',
      (j) => SmartGatewaysReader.parse(j is Map ? j : {}, _at)),
  'SunStrong': ('sunstrong_pvs.dart',
      (j) => SunStrongPvsReader.parse(j ?? {}, _at)),
  'Bosch K 40': ('bosch_k40.dart', (j) => BoschK40Reader.parse(
      j is Map ? j.map((k, v) => MapEntry('$k', v)) : {}, _at)),
  'FRITZ!': ('fritz_smart_energy.dart',
      (j) => FritzSmartEnergyReader.parse(j is List ? j : [j], _at)),
  'Home Assistant': ('home_assistant.dart', (j) => HomeAssistantReader.parse(
      j is Map ? j['prefs'] ?? j : j, j is List ? j : [j], _at)),
  'Fox ESS': ('fox_ess_cloud.dart', (j) => FoxEssCloudReader.parse(j, _at)),
  'SENEC': ('senec_connect.dart', (j) => SenecConnectReader.parse(j, _at)),
  'Victron VRM': ('victron_vrm.dart', (j) => VictronVrmReader.parse(j, _at)),
  'Fronius': ('fronius_solar_api.dart',
      (j) => FroniusSolarApiReader.parse(j is Map ? j : {}, _at)),
  'OpenDTU': ('opendtu.dart', (j) => OpenDtuReader.parse(j is Map ? j : {}, _at)),
  'Zendure': ('zendure_local.dart',
      (j) => ZendureLocalReader.parse(j is Map ? j : {}, _at)),
  'APsystems': ('apsystems_ez1.dart',
      (j) => ApsystemsEz1Reader.parse(j is Map ? j : {}, _at)),
  'evcc': ('evcc.dart', (j) => EvccReader.parse(j is Map ? j : {}, _at)),
  'IAMMETER': ('iammeter.dart',
      (j) => IammeterReader.parse(j is Map ? j : {}, _at)),
  'AMS data': ('ams_reader.dart',
      (j) => AmsReaderReader.parseData(j is Map ? j : {}, _at)),
  'AMS realtime': ('ams_reader.dart',
      (j) => AmsReaderReader.parseRealtime(j is Map ? j : {}, _at)),
  'powerfox': ('powerfox_local.dart',
      (j) => PowerfoxLocalReader.parse(j is Map ? j : {}, _at)),
  'WattWächter': ('wattwaechter.dart',
      (j) => WattwaechterReader.parse(j is Map ? j : {}, _at)),
  'Peblar': ('peblar.dart', (j) => PeblarReader.parse(j is Map ? j : {}, _at)),
  'go-e': ('go_e.dart', (j) => GoEReader.parse(j is Map ? j : {}, _at)),
  'NRGkick': ('nrgkick.dart', (j) => NrgkickReader.parse(j is Map ? j : {}, _at)),
  'cFos': ('cfos.dart', (j) => CfosReader.parse(j is Map ? j : {}, _at)),
  'WARP': ('warp.dart', (j) => WarpReader.parse(j is Map ? j : {}, _at)),
  'Sessy P1': ('sessy.dart', (j) => SessyReader.parseP1(j is Map ? j : {}, _at)),
  'FENECON': ('fenecon.dart', (j) => FeneconReader.parse(
      j is Map ? j.map((k, v) => MapEntry('$k', v)) : {}, _at)),
  'Indevolt': ('indevolt.dart',
      (j) => IndevoltReader.parse(j is Map ? j : {}, _at)),
  'Homevolt': ('homevolt.dart',
      (j) => HomevoltReader.parse(j is Map ? j : {}, _at)),
  'Neurio': ('neurio.dart', (j) => NeurioReader.parse(j ?? {}, _at)),
  'SolarAssistant': ('solar_assistant.dart',
      (j) => SolarAssistantReader.parse(j ?? {}, _at)),
  'Shelly': ('shelly_em.dart', (j) => ShellyEmReader.parse(
      j is Map ? j : {}, 'total_act_power', _at)),
  'YouLess': ('youless.dart', (j) => YoulessReader.parse(j ?? {}, _at)),
  'YouLess S0': ('youless.dart',
      (j) => YoulessReader.parse(j ?? {}, _at, s0IsSolar: true)),
  'ESPHome': ('esphome_p1.dart', (j) => EsphomeP1Reader.parse(
      j is Map ? j : {}, j is Map ? j : {}, _at)),
  'IoTaWatt': ('iotawatt.dart', (j) => IotawattReader.parse(
      j is Map ? j : {}, hasGrid: true, hasSolar: true, atUtc: _at)),
  'Tasmota': ('tasmota.dart', (j) => TasmotaReader.parse(
      j is Map ? j : {}, _at, path: 'SML.Power_curr')),
  'Sessy battery': ('sessy.dart', (j) => SessyReader.parseBattery(
      j is Map ? j : {}, _at, withPv: true)),
};

void main() {
  group('HTTP readers: broken answers, errors, time-out', () {
    var seed = 1;
    for (final e in _http.entries) {
      final s = seed++;
      test(e.key, () => _fuzzHttp(e.key, e.value.$1, e.value.$2, s),
          timeout: const Timeout(Duration(minutes: 2)));
    }
  });

  group('Modbus readers: constant, random, exception, cut-off, garbage', () {
    var seed = 100;
    for (final e in _modbus.entries) {
      final s = seed++;
      test(e.key, () async {
        for (final mode in _modbusModes) {
          final port = await _fakeModbus(mode, s);
          await _checkAsync('${e.key} $mode', () => e.value(port)
              .read(timeout: const Duration(seconds: 2)));
        }
      }, timeout: const Timeout(Duration(minutes: 2)));
    }
  });

  group('parse functions: 300 random answers each from their own fields', () {
    var seed = 1000;
    for (final e in _parsers.entries) {
      final s = seed++;
      test(e.key, () {
        final vocab = _vocab(e.value.$1);
        final r = _Rng(s);
        for (var i = 0; i < 300; i++) {
          final j = _decoded(r, vocab);
          _check('${e.key} #$i ${jsonEncode(j, toEncodable: (o) => '$o')}',
              () => e.value.$2(j));
        }
        for (final j in <Object?>[null, '', 0, <Object?>[], <String, Object?>{}]) {
          _check('${e.key} $j', () => e.value.$2(j));
        }
      });
    }
  });

  test('ECHONET Lite: random frames and property bytes', () {
    final r = _Rng(7);
    for (var i = 0; i < 2000; i++) {
      final n = r.next(40);
      final b = [for (var k = 0; k < n; k++) r.next(256)];
      if (n > 4 && r.next(2) == 0) {
        b[0] = 0x10;
        b[1] = 0x81;
        b[2] = 0;
        b[3] = 1;
      }
      try {
        echonetParse(b, 1);
      } catch (e) {
        fail('echonetParse $b: $e');
      }
      final props = <(int, int, int, int), List<int>>{};
      for (final (g, c, epc) in [
        (0x02, 0x79, 0xE0),
        (0x02, 0x7D, 0xD3),
        (0x02, 0x7D, 0xE4),
        (0x02, 0x88, 0xE7),
      ]) {
        if (r.next(3) == 0) continue;
        props[(g, c, 1 + r.next(2), epc)] = [
          for (var k = 0, m = r.next(6); k < m; k++) r.next(256),
        ];
      }
      _check('ECHONET $props',
          () => EchonetLiteReader.fromInstances(props, _at));
    }
  });

  test('SMA Energy Meter: random and cut-off datagrams', () {
    final r = _Rng(8);
    for (var i = 0; i < 2000; i++) {
      final n = r.next(700);
      final d = Uint8List(n);
      for (var k = 0; k < n; k++) {
        d[k] = r.next(256);
      }
      if (n > 24 && r.next(2) == 0) {
        d.setRange(0, 4, ascii.encode('SMA\u0000'));
      }
      _check('SMA EM #$i', () => SmaEnergyMeterReader.parse(d, _at));
    }
  });

  test('DSMR telegrams (Homey, Sparky): random lines', () {
    final r = _Rng(9);
    const codes = [
      '1-0:1.7.0', '1-0:2.7.0', '1-0:21.7.0', '1-0:22.7.0', '0-0:96.1.4',
      '1-0:1.8.1', '1-0:1.8.2', '0-0:1.0.0',
    ];
    const vals = [
      '(00.123*kW)', '(-1*kW)', '(99999.999*kW)', '(abc*kW)', '()', '(',
      '(1e999*kW)', '(0.5*W)', '(123456*kW)', '(1.2)', '(NaN*kW)',
    ];
    for (var i = 0; i < 1500; i++) {
      final lines = [
        '/XMX5LGBBFG10',
        '',
        for (var k = 0, m = r.next(8); k < m; k++)
          '${r.pick(codes)}${r.pick(vals)}',
        '!${r.next(0x10000).toRadixString(16).toUpperCase().padLeft(4, '0')}',
      ];
      final t = lines.join('\r\n');
      _check('DSMR $t', () => p1Reading(t, _at, 'Homey'));
    }
  });

  test('KEBA P40 / MENNEKES: register values at the edges', () {
    for (final v in <int?>[null, 0, -1, 1 << 31, -(1 << 31), 0xFFFFFFFF,
        1000000000, 0x7FFFFFFF]) {
      _check('KEBA $v', () => KebaModbusReader.parse(v, _at));
      _check('MENNEKES $v', () => MennekesAmtronReader.parse(v, v, _at));
    }
  });

  // Found by this test (23 Dec 2026): a time stamp of Infinity or 1e15
  // threw UnsupportedError / RangeError instead of a reading.
  test('WattWächter and YouLess: impossible time stamps are no time', () {
    for (final t in [double.infinity, 1e15, 1e300, double.nan]) {
      final w = WattwaechterReader.parse({
        'timestamp': t,
        '16.7.0': {'value': 250, 'unit': 'W'},
      }, _at);
      expect((w.gridW, w.at), (250.0, _at));
      final y = YoulessReader.parse([
        {'tm': t, 'pwr': 300},
      ], _at);
      expect(y.at, _at);
    }
  });
}
