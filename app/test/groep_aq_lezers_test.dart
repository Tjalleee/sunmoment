// The readers added on 25 December 2026, checked against the answers and the
// rules in the makers' own documents (named in each reader). Numbers marked
// "example" are the document's own.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/devices/p1_telegram.dart';
import 'package:sunmoment/devices/readers/cozify_han.dart';
import 'package:sunmoment/devices/readers/go_e_controller.dart';
import 'package:sunmoment/devices/readers/iometer.dart';
import 'package:sunmoment/devices/readers/open_evse.dart';
import 'package:sunmoment/devices/readers/p1_http.dart';
import 'package:sunmoment/devices/readers/shelly_em.dart';
import 'package:sunmoment/devices/readers/smart_evse.dart';
import 'package:sunmoment/devices/readers/stromleser.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

final _at = DateTime.utc(2026, 12, 25, 12);

Matcher _fault(String? detail, [DeviceFault f = DeviceFault.unknownAnswer]) =>
    throwsA(isA<DeviceException>()
        .having((e) => e.fault, 'fault', f)
        .having((e) => e.detail, 'detail', detail));

/// A web server that answers per path; [auth]: the login it wants.
Future<(int, List<HttpRequest>)> _serve(
    Map<String, (int, String)> answers, {String? auth}) async {
  HttpOverrides.global = null;
  debugAllowLoopback = true;
  addTearDown(() => debugAllowLoopback = false);
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  final asked = <HttpRequest>[];
  server.listen((q) async {
    asked.add(q);
    final sent = q.headers.value('authorization');
    final (status, body) = auth != null && sent != auth
        ? (401, '')
        : answers[q.uri.path] ?? (404, 'Not Found');
    q.response.statusCode = status;
    q.response.write(body);
    await q.response.close();
  });
  return (server.port, asked);
}

void main() {
  group('IOmeter', () {
    Map answer(Map<String, (Object?, String)> regs, {String? time}) => {
          '__typename': 'iometer.reading.v1',
          'installationId': 'x',
          'meter': {
            'number': '1ISK0000000000',
            'reading': {
              'time': time ?? '2026-12-25T11:59:50Z',
              'registers': [
                for (final e in regs.entries)
                  {'obis': e.key, 'value': e.value.$1, 'unit': e.value.$2},
              ],
            },
          },
        };
    const total = '01-00:10.07.00*ff';
    const l1 = '01-00:24.07.00*ff',
        l2 = '01-00:38.07.00*ff',
        l3 = '01-00:4c.07.00*ff';
    double? w(Map j) => IometerReader.parse(j, _at).gridW;

    test('the power now, with its sign and its own time', () {
      final r = IometerReader.parse(
          answer({
            '01-00:01.08.00*ff': (3000.1, 'Wh'),
            total: (-412.5, 'W'),
          }),
          _at);
      expect(r.gridW, -412.5);
      expect(r.at, DateTime.utc(2026, 12, 25, 11, 59, 50));
      expect(w(answer({total: (1.2, 'kW')})), 1200);
    });
    test('without the total: the first phase alone, or all three', () {
      expect(w(answer({l1: (250, 'W')})), 250);
      expect(w(answer({l1: (100, 'W'), l2: (-30, 'W'), l3: (5, 'W')})), 75);
      expect(w(answer({total: (9, 'W'), l1: (100, 'W')})), 9);
      expect(() => w(answer({l1: (100, 'W'), l3: (5, 'W')})),
          _fault('no power'));
    });
    test('another unit, no registers or an old reading: no value', () {
      expect(() => w(answer({total: (9, 'Wh')})), _fault('no power'));
      expect(() => w({}), _fault('no power'));
      expect(() => w({'meter': {'reading': {'registers': 'x'}}}),
          _fault('no power'));
      expect(
          () => w(answer({total: (9, 'W')}, time: '2026-12-25T11:44:59Z')),
          _fault('stale'));
    });
  });

  group('stromleser.one', () {
    // Example of the maker's page, its timestamp moved to this test's day.
    Map example() => {
          'device_id': 'STROM_ONE_7211674295',
          'timestamp': '${_at.millisecondsSinceEpoch ~/ 1000 - 4}',
          '1.8.0': '22641332.800 Wh',
          '2.8.0': '37307808.400 Wh',
          '16.7.0': '3.000 W',
          '36.7.0': '0.000 W',
          '76.7.0': '3.000 W',
          'RSSI': '-54dBm',
        };
    test("the maker's example", () {
      final r = StromleserReader.parse(example(), _at);
      expect(r.gridW, 3);
      expect(r.at, _at.subtract(const Duration(seconds: 4)));
    });
    test('the unit comes with the value; the alias; import and export', () {
      double? w(Map j) => StromleserReader.parse(j, _at).gridW;
      expect(w({'16.7.0': '-1.250 kW'}), -1250);
      expect(w({'16.7': '77 W'}), 77);
      expect(w({'1.7.0': '0.000 W', '2.7.0': '640.000 W'}), -640);
      expect(w({'1.7.0': '640.000 W'}), 640);
    });
    test('no guess: absolute power, zero import alone, no unit, old', () {
      for (final j in [
        {'15.7.0': '640.000 W'},
        {'1.7.0': '0.000 W'},
        {'16.7.0': '640.000'},
        {'16.7.0': 640},
        {'16.7.0': '640 VA'},
        <String, Object?>{},
      ]) {
        expect(() => StromleserReader.parse(j, _at), _fault('no power'),
            reason: '$j');
      }
      expect(
          () => StromleserReader.parse(
              {'16.7.0': '3 W', 'timestamp': '1761908828'}, _at),
          _fault('stale'));
    });
    test('too many requests is "busy", not an unknown device', () async {
      final (port, asked) = await _serve({'/v1/data': (429, '')});
      final r = StromleserReader('127.0.0.1', port: port);
      await expectLater(r.read(), _fault('status 429'));
      expect(asked.single.method, 'GET');
      S = Strings.of(AppLanguage.nl);
      expect(
          deviceFaultText(DeviceBrand.stromleser,
              const DeviceException(DeviceFault.unknownAnswer, 'status 429')),
          S.vKoppelDruk);
    });
  });

  group('the P1 telegram over HTTP', () {
    // The power lines of the DSMR-logger page's example telegram.
    const body = '/XMX5LABCDE2410065447\r\n\r\n'
        '0-0:1.0.0(210610104031S)\r\n'
        '1-0:1.7.0(00.037*kW)\r\n'
        '1-0:2.7.0(00.000*kW)\r\n!';
    final crc = dsmrCrc16(latin1.encode(body))
        .toRadixString(16)
        .toUpperCase()
        .padLeft(4, '0');
    final telegram = '$body$crc\r\n';
    setUp(P1Seen.reset);

    test('Smartstuff and DSMR-logger, each at its own path', () async {
      final (port, asked) = await _serve({
        '/api/v2/sm/telegram': (200, telegram),
        '/api/v1/sm/telegram': (200, telegram.replaceAll('00.000', '01.500')
            .replaceAll(crc, '')),
      });
      final a = await P1HttpReader('127.0.0.1',
          path: kSmartstuffPath, source: 'Smartstuff', port: port).read();
      expect((a.gridW, a.source), (37.0, 'Smartstuff'));
      final b = await P1HttpReader('127.0.0.1',
          path: kDsmrLoggerPath, source: 'DSMR-logger', port: port).read();
      expect(b.gridW, closeTo(-1463, 0.001));
      expect([for (final q in asked) '${q.method} ${q.uri.path}'],
          ['GET /api/v2/sm/telegram', 'GET /api/v1/sm/telegram']);
    });
    test('a damaged telegram is no reading', () async {
      final (port, _) = await _serve(
          {kSmartstuffPath: (200, telegram.replaceAll('00.037', '09.037'))});
      await expectLater(
          P1HttpReader('127.0.0.1',
              path: kSmartstuffPath, source: 'Smartstuff', port: port).read(),
          _fault('crc'));
    });
    test('Basic Auth: asked for, right and wrong', () async {
      final (port, _) = await _serve({kSmartstuffPath: (200, telegram)},
          auth: 'Basic ${base64.encode(utf8.encode('jan:geheim'))}');
      P1HttpReader r([String? u, String? p]) => P1HttpReader('127.0.0.1',
          path: kSmartstuffPath, source: 'Smartstuff', port: port,
          user: u, password: p);
      await expectLater(r().read(), _fault('login', DeviceFault.apiOff));
      await expectLater(r('jan', 'fout').read(),
          _fault(null, DeviceFault.expired));
      expect((await r('jan', 'geheim').read()).gridW, 37);
    });
  });

  group('Cozify HAN', () {
    // Example values of the maker's specification.
    Map example({Object? pi, Object? pe, int? ts}) => {
          'type': 'HAN_METER_MESSAGE',
          'ts': ts ?? _at.millisecondsSinceEpoch - 2500,
          'ic': 1000, 'ec': 10,
          'p': [1000, 300, 400, 300],
          'pi': pi ?? [1000, 300, 400, 300],
          'pe': pe ?? [0, 0, 0, 0],
        };
    test("the maker's example; feeding in; its own time", () {
      final r = CozifyHanReader.parse(example(), _at);
      expect(r.gridW, 1000);
      expect(r.at, _at.subtract(const Duration(milliseconds: 2500)));
      expect(
          CozifyHanReader.parse(
              example(pi: [0, 0, 0, 0], pe: [2300, 0, 0, 2300]), _at).gridW,
          -2300);
    });
    test('half an answer or an old one is no reading', () {
      for (final j in [
        example(pi: <num>[]),
        example(pe: 'x'),
        example(pi: [-5]),
        {'p': [1000]},
      ]) {
        expect(() => CozifyHanReader.parse(j, _at), _fault('no power'));
      }
      expect(
          () => CozifyHanReader.parse(
              example(ts: _at.millisecondsSinceEpoch - 16 * 60000), _at),
          _fault('stale'));
    });
    test('503: the meter has sent nothing yet, in words', () async {
      final (port, _) = await _serve({'/meter': (503, '')});
      await expectLater(CozifyHanReader('127.0.0.1', port: port).read(),
          _fault('no meter data'));
      S = Strings.of(AppLanguage.nl);
      for (final d in ['no meter data', 'stale']) {
        expect(
            deviceFaultText(DeviceBrand.cozifyHan,
                DeviceException(DeviceFault.unknownAnswer, d)),
            S.amKoppelGeenMeterData);
      }
    });
  });

  group('go-e Controller', () {
    test("grid and panels by their place; the maker's example", () {
      // Example: Home -5.15487, Grid -5.939109, the others null.
      final r = GoEControllerReader.parse(
          {'ccp': [-5.15487, -5.939109, null, null, null, null]}, _at);
      expect(r.gridW, -5.939109);
      expect(r.pvW, isNull);
      expect(r.batteryW, isNull);
      final s = GoEControllerReader.parse(
          {'ccp': [900, -1200, 0, null, 2100.5, 300]}, _at);
      expect((s.gridW, s.pvW, s.batteryW), (-1200, 2100.5, null));
      expect(
          GoEControllerReader.parse({'ccp': [900, -1200]}, _at, flip: true)
              .gridW,
          1200);
    });
    test('no grid and no panels: no reading', () {
      for (final j in [
        <String, Object?>{},
        {'ccp': null},
        {'ccp': [500]},
        {'ccp': [500, null, null, null, null]},
      ]) {
        expect(() => GoEControllerReader.parse(j, _at), _fault('no power'));
      }
    });
    test('asks only the one key, only reading', () async {
      final (port, asked) =
          await _serve({'/api/status': (200, '{"ccp":[1,2]}')});
      expect(
          (await GoEControllerReader('127.0.0.1', port: port).read()).gridW, 2);
      expect('${asked.single.method} ${asked.single.uri}',
          'GET /api/status?filter=ccp');
    });
  });

  group('OpenEVSE', () {
    test('the power in W; without it no reading', () {
      expect(OpenEvseReader.parse({'power': 7210, 'amp': 30000}, _at).evChargeW,
          7210);
      expect(OpenEvseReader.parse({'power': 0, 'vehicle': 0}, _at).evChargeW, 0);
      expect(() => OpenEvseReader.parse({'amp': 0, 'pilot': 32}, _at),
          _fault('no power'));
    });
    test('the password, when the owner set one', () async {
      final (port, asked) = await _serve({'/status': (200, '{"power":1400}')},
          auth: 'Basic ${base64.encode(utf8.encode('admin:x'))}');
      await expectLater(OpenEvseReader('127.0.0.1', port: port).read(),
          _fault('login', DeviceFault.apiOff));
      await expectLater(
          OpenEvseReader('127.0.0.1', port: port, user: 'admin', password: 'y')
              .read(),
          _fault(null, DeviceFault.expired));
      expect(
          (await OpenEvseReader('127.0.0.1',
                  port: port, user: 'admin', password: 'x').read()).evChargeW,
          1400);
      expect(asked.every((q) => q.method == 'GET'), isTrue);
    });
  });

  test('SmartEVSE: the EV meter; without one the steps say so', () async {
    Map j(String d, Object? w) =>
        {'ev_meter': {'description': d, 'import_active_power': w}};
    expect(SmartEvseReader.parse(j('Eastron3P', 3680), _at).evChargeW, 3680);
    expect(() => SmartEvseReader.parse(j('Disabled', 0), _at),
        _fault('no ev meter'));
    expect(() => SmartEvseReader.parse({'mode': 'OFF'}, _at),
        _fault('no power'));
    for (final l in AppLanguage.values) {
      S = Strings.of(l);
      expect(
          deviceFaultText(DeviceBrand.smartEvse,
              const DeviceException(DeviceFault.unknownAnswer, 'no ev meter')),
          allOf(contains('EV METER'), contains('Disabled')));
    }
    S = Strings.of(AppLanguage.nl);
    final (port, asked) =
        await _serve({'/settings': (200, jsonEncode(j('API', 11000)))});
    expect((await SmartEvseReader('127.0.0.1', port: port).read()).evChargeW,
        11000);
    expect(asked.single.method, 'GET');
  });

  group('Shelly of the first generation (no /rpc)', () {
    Map m(num w, {bool ok = true}) =>
        {'power': w, 'is_valid': ok, 'total': 0, 'total_returned': 0};
    Future<ShellyEmReader> on(List<Map> meters,
        {bool flip = false, bool all = false}) async {
      final (port, _) =
          await _serve({'/status': (200, jsonEncode({'emeters': meters}))});
      return ShellyEmReader('127.0.0.1',
          port: port, flip: flip, allChannels: all);
    }

    test('3EM: the three phases together, with their signs', () async {
      final r = await on([m(500), m(-1200.5), m(30)]);
      expect((await r.read()).gridW, -670.5);
      expect(r.moreChannels, isFalse);
      expect((await (await on([m(1), m(2), m(3)], flip: true)).read()).gridW,
          -6);
    });
    test('EM: the first clamp; both only when the owner says so', () async {
      final r = await on([m(800), m(-2000)]);
      expect((await r.read()).gridW, 800);
      expect(r.moreChannels, isTrue);
      expect((await (await on([m(800), m(200)], all: true)).read()).gridW,
          1000);
    });
    test('a phase that is not valid is not left out quietly', () async {
      await expectLater(
          (await on([m(500), m(0, ok: false), m(30)])).read(),
          _fault('meter fault'));
    });
    test('a password, or a Shelly without a meter', () async {
      final (a, _) = await _serve({'/status': (401, '')});
      await expectLater(ShellyEmReader('127.0.0.1', port: a).read(),
          _fault('login', DeviceFault.apiOff));
      final (b, _) = await _serve({'/status': (200, '{"relays":[]}')});
      await expectLater(
          ShellyEmReader('127.0.0.1', port: b).read(), _fault('no EM'));
    });
    test('a plug without EM or EM1 (error -105): no meter, not "status 500"',
        () async {
      const no = '{"code":-105,"message":"Argument \'id\', value 0 not found!"}';
      final (p, _) = await _serve({
        '/rpc/EM.GetStatus': (500, no),
        '/rpc/EM1.GetStatus': (500, no),
      });
      await expectLater(
          ShellyEmReader('127.0.0.1', port: p).read(), _fault('no EM'));
    });

    test('found by its name', () {
      expect(deviceBrandMatches(DeviceBrand.shelly, 'shelly 3em'), isTrue);
    });
  });

  test('the new brands: stored, offered, read by their own reader', () {
    const readers = {
      DeviceBrand.iometer: (IometerReader, DeviceKind.p1),
      DeviceBrand.stromleser: (StromleserReader, DeviceKind.p1),
      DeviceBrand.smartstuff: (null, DeviceKind.p1),
      DeviceBrand.dsmrLogger: (P1HttpReader, DeviceKind.p1),
      DeviceBrand.cozifyHan: (CozifyHanReader, DeviceKind.p1),
      DeviceBrand.goEController: (GoEControllerReader, DeviceKind.p1),
      DeviceBrand.openEvse: (null, DeviceKind.charger),
      DeviceBrand.smartEvse: (SmartEvseReader, DeviceKind.charger),
    };
    readers.forEach((b, want) {
      final d = DeviceConfig.fromJson(DeviceConfig(
              protocol: b.protocol,
              host: '192.168.1.40',
              label: b.label,
              addedAt: '2026-12-25')
          .toJson())!;
      expect(d.protocol, b.protocol);
      expect(d.protocol!.kind, want.$2, reason: b.name);
      expect(deviceBrandKey(d), b.key);
      expect(deviceBrandAllowed(d), isTrue, reason: b.name);
      expect(DeviceBrand.offered, contains(b));
      final r = readerFor(d)!;
      // The live merge knows a meter by this name.
      expect(r.source, d.protocol!.brand);
      if (want.$1 case final t?) {
        expect(r.runtimeType, t);
      } else {
        expect(d.protocol!.needsSecret, isTrue);
        expect(b.secretKind, DeviceSecretKind.optionalLogin);
      }
    });
    expect(deviceBrandMatches(DeviceBrand.dsmrLogger, 'aandewiel'), isTrue);
    expect(deviceBrandMatches(DeviceBrand.stromleser, 'energieleser'), isTrue);
    expect(deviceBrandAdvanced(DeviceBrand.goEController), isTrue);
  });
}
