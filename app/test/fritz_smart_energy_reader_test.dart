// 20 December 2026: the FRITZ!Smart Energy 250 through a FRITZ!Box, read
// only, with the login vectors of FRITZ!'s own Technical Note (Session ID)
// and unit shapes from its Smart Home REST API (SmarthomeRestApiFRITZOS85.yaml).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/fritz_smart_energy.dart';

final _at = DateTime.utc(2026, 12, 20, 12);

// The Technical Note's PBKDF2 example, verbatim.
const _challenge = r'2$10000$5A1711$2000$5A1722';
const _password = '1example!';
const _response =
    r'5A1722$1798a1672bca7c6463d6b245f82b53703b0f50813401b03e4045a5861e689adb';

Map<String, Object?> _unit(
  String type,
  int mW, {
  String parent = 'p1',
  String state = 'valid',
  bool connected = true,
  List<String>? meterStates,
}) => {
  'UID': 'x-1',
  'ain': 'x-1',
  'name': 'Zähler',
  'unitType': type,
  'isConnected': connected,
  'isGroupUnit': false,
  'parentUid': parent,
  'interfaces': {
    'multimeterInterface': {
      'state': state,
      'power': mW,
      'lastInfoTimePower': 1697440931,
      'voltage': 230000,
      'energy': 50,
    },
    if (meterStates != null)
      'smartmeterInterface': {'state': 'valid', 'smartmeterState': meterStates},
  },
};

void main() {
  group('login [P] Technical Note - Session ID', () {
    test('PBKDF2: the note\'s own example', () async {
      expect(
        await FritzSmartEnergyReader.loginResponse(_challenge, _password),
        _response,
      );
    });
    test('MD5 fallback: the note\'s own example with an umlaut', () async {
      expect(
        await FritzSmartEnergyReader.loginResponse('1234567z', 'äbc'),
        '1234567z-9e224a41eeefa284df7bb0f26c2913e2',
      );
    });
    test('MD5: a code point above 255 counts as "."', () {
      expect(
        FritzSmartEnergyReader.md5Response('1234567z', 'a€'),
        FritzSmartEnergyReader.md5Response('1234567z', 'a.'),
      );
    });
    test('an odd PBKDF2 challenge is refused', () async {
      for (final c in [
        r'2$x$5A$1$5A',
        r'2$10$5A',
        r'2$10$zz$10$5A',
        r'2$99999999$5A$1$5A',
      ]) {
        await expectLater(
          FritzSmartEnergyReader.loginResponse(c, 'p'),
          throwsA(isA<DeviceException>()),
        );
      }
    });
    test('SessionInfo: the note\'s example; all zeros is no session', () {
      const xml =
          '<SessionInfo><SID>8b4994376ab804ca</SID>'
          '<Challenge>a0fa42bb</Challenge><BlockTime>0</BlockTime>'
          '<Users><User last=1>fritz1337</User></Users></SessionInfo>';
      final s = FritzSmartEnergyReader.parseSessionInfo(xml)!;
      expect(s.sid, '8b4994376ab804ca');
      expect(s.challenge, 'a0fa42bb');
      expect(s.blockTime, 0);
      expect(
        FritzSmartEnergyReader.parseSessionInfo(
          '<SessionInfo><SID>0000000000000000</SID><BlockTime>12</BlockTime></SessionInfo>',
        )!.sid,
        isNull,
      );
      expect(FritzSmartEnergyReader.parseSessionInfo('<html>'), isNull);
    });
  });

  group('FSE250 units [P] Smart Home REST API', () {
    test('supply − feed-in, mW to W; flip on request', () {
      final units = [
        _unit('avmPlugSocket', 99000),
        _unit('avmMeter', 1250000),
        _unit('avmMeterFeedIn', 0),
      ];
      final r = FritzSmartEnergyReader.parse(units, _at);
      expect(r.gridW, 1250);
      expect(r.source, 'FRITZ!');
      expect(r.pvW, isNull);
      final out = [_unit('avmMeter', 0), _unit('avmMeterFeedIn', 830000)];
      expect(FritzSmartEnergyReader.parse(out, _at).gridW, -830);
      expect(FritzSmartEnergyReader.parse(out, _at, flip: true).gridW, 830);
    });
    test('pairs the feed-in unit of the same device', () {
      final units = [
        _unit('avmMeterFeedIn', 500000, parent: 'other'),
        _unit('avmMeter', 1000000),
        _unit('avmMeterFeedIn', 200000),
      ];
      expect(FritzSmartEnergyReader.parse(units, _at).gridW, 800);
    });
    test('no meter, no feed-in unit, bad state or nonsense: no reading', () {
      for (final bad in [
        <Object?>[],
        [_unit('avmPlugSocket', 1000)],
        [_unit('avmMeter', 1000)],
        [
          _unit('avmMeter', 1000, state: 'notConnected'),
          _unit('avmMeterFeedIn', 0),
        ],
        [_unit('avmMeter', 1000, connected: false), _unit('avmMeterFeedIn', 0)],
        [
          _unit('avmMeter', 1000, meterStates: ['scatteredLight']),
          _unit('avmMeterFeedIn', 0),
        ],
        [
          _unit('avmMeter', 1000, meterStates: ['temporaryNoData']),
          _unit('avmMeterFeedIn', 0),
        ],
        [_unit('avmMeter', 200000000), _unit('avmMeterFeedIn', 0)],
        [
          {
            'unitType': 'avmMeter',
            'interfaces': {
              'multimeterInterface': {'power': 'x'},
            },
          },
          _unit('avmMeterFeedIn', 0),
        ],
        ['garbage', 3],
      ]) {
        expect(
          () => FritzSmartEnergyReader.parse(bad, _at),
          throwsA(isA<DeviceException>()),
          reason: '$bad',
        );
      }
    });
    test('B4: stray light and no data say what the meter head does', () {
      expect(
        () => FritzSmartEnergyReader.parse([
          _unit('avmMeter', 1000, meterStates: ['scatteredLight']),
          _unit('avmMeterFeedIn', 0),
        ], _at),
        throwsA(
          isA<FritzMeterStateException>()
              .having((e) => e.strayLight, 'strayLight', isTrue)
              .having((e) => e.detail, 'detail', 'meter: scatteredLight'),
        ),
      );
      expect(
        () => FritzSmartEnergyReader.parse([
          _unit('avmMeter', 1000, meterStates: ['noData']),
          _unit('avmMeterFeedIn', 0),
        ], _at),
        throwsA(
          isA<FritzMeterStateException>()
              .having((e) => e.strayLight, 'strayLight', isFalse),
        ),
      );
    });
    test('a reduced resolution still reads', () {
      final units = [
        _unit('avmMeter', 400000, meterStates: ['reducedResolution']),
        _unit('avmMeterFeedIn', 0),
      ];
      expect(FritzSmartEnergyReader.parse(units, _at).gridW, 400);
    });
  });

  group('read(): login, units, logout', () {
    late HttpServer server;
    late List<String> log;
    late int unitsStatus;
    late int blockTime;

    late List<int> unitsQueue;

    setUp(() async {
      debugAllowLoopback = true;
      FritzSmartEnergyReader.resetSessions();
      log = [];
      unitsQueue = [];
      unitsStatus = 200;
      blockTime = 0;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((rq) async {
        final body = await utf8.decoder.bind(rq).join();
        final form = body.isEmpty
            ? <String, String>{}
            : Uri.splitQueryString(body);
        if (rq.uri.path == '/login_sid.lua') {
          expect(rq.uri.queryParameters['version'], '2');
          var sid = '0000000000000000';
          if (rq.method == 'POST' && form.containsKey('logout')) {
            log.add('logout ${form['sid']}');
          } else if (rq.method == 'POST') {
            log.add('login ${form['username']}');
            if (form['username'] == 'sm' && form['response'] == _response) {
              sid = '0123456789abcdef';
            }
          } else {
            log.add('challenge');
          }
          rq.response
            ..headers.contentType = ContentType('text', 'xml')
            ..write(
              '<?xml version="1.0" encoding="utf-8"?><SessionInfo>'
              '<SID>$sid</SID><Challenge>$_challenge</Challenge>'
              '<BlockTime>$blockTime</BlockTime><Rights></Rights></SessionInfo>',
            );
        } else if (rq.uri.path == '/api/v0/smarthome/overview/units') {
          log.add('units ${rq.headers.value('authorization')}');
          rq.response.statusCode =
              unitsQueue.isEmpty ? unitsStatus : unitsQueue.removeAt(0);
          rq.response.write(
            jsonEncode([
              _unit('avmMeter', 2000000),
              _unit('avmMeterFeedIn', 500000),
            ]),
          );
        } else {
          rq.response.statusCode = 404;
        }
        await rq.response.close();
      });
    });
    tearDown(() async {
      debugAllowLoopback = false;
      await server.close(force: true);
    });

    FritzSmartEnergyReader reader(String user, String pw) =>
        FritzSmartEnergyReader(
          '127.0.0.1',
          port: server.port,
          user: user,
          password: pw,
          now: () => _at,
        );

    test('reads the net grid power; the session stays open', () async {
      final r = await reader('sm', _password).read();
      expect(r.gridW, 1500);
      expect(log, [
        'challenge',
        'login sm',
        'units AVM-SID 0123456789abcdef',
      ]);
    });
    test('B1: two reads, one login (a new reader each round)', () async {
      await reader('sm', _password).read();
      await reader('sm', _password).read();
      expect(log, [
        'challenge',
        'login sm',
        'units AVM-SID 0123456789abcdef',
        'units AVM-SID 0123456789abcdef',
      ]);
    });
    test('B1: a kept session the box refuses: one new login', () async {
      await reader('sm', _password).read();
      unitsQueue = [401];
      final r = await reader('sm', _password).read();
      expect(r.gridW, 1500);
      expect(log.where((l) => l == 'login sm'), hasLength(2));
      expect(log.last, 'units AVM-SID 0123456789abcdef');
    });
    test('B1: unlinking ends the kept session', () async {
      await reader('sm', _password).read();
      await FritzSmartEnergyReader.endSessions('127.0.0.1', port: server.port);
      expect(log.last, 'logout 0123456789abcdef');
      await reader('sm', _password).read();
      expect(log.where((l) => l == 'login sm'), hasLength(2));
    });
    test('a wrong password: expired (B7), nothing else asked', () async {
      await expectLater(
        reader('sm', 'wrong').read(),
        throwsA(
          isA<DeviceException>()
              .having((e) => e.fault, 'fault', DeviceFault.expired)
              .having((e) => e.detail, 'detail', 'login'),
        ),
      );
      expect(log, ['challenge', 'login sm']);
    });
    test('B1: after a refused login the next round sends nothing', () async {
      await expectLater(
        reader('sm', 'wrong').read(),
        throwsA(isA<DeviceException>()),
      );
      await expectLater(
        reader('sm', 'wrong').read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.expired,
          ),
        ),
      );
      expect(log, ['challenge', 'login sm']);
      // Another password is tried at once; so is the user's own Test.
      await reader('sm', _password).read();
      expect(log.where((l) => l == 'login sm'), hasLength(2));
      await expectLater(
        runAsDeviceTest(() => reader('sm', 'wrong').read()),
        throwsA(isA<DeviceException>()),
      );
      expect(log.where((l) => l == 'login sm'), hasLength(3));
    });
    test('no Smart Home right (403): apiOff, and still logs out', () async {
      unitsStatus = 403;
      await expectLater(
        reader('sm', _password).read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.apiOff,
          ),
        ),
      );
      expect(log.last, 'logout 0123456789abcdef');
    });
    test('401 on the units: apiOff', () async {
      unitsStatus = 401;
      await expectLater(
        reader('sm', _password).read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.apiOff,
          ),
        ),
      );
    });
    test('a BlockTime: no login attempt', () async {
      blockTime = 8;
      await expectLater(
        reader('sm', _password).read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.apiOff,
          ),
        ),
      );
      expect(log, ['challenge']);
    });
    test('an internet address is never asked', () async {
      await expectLater(
        FritzSmartEnergyReader('8.8.8.8', user: 'a', password: 'b').read(),
        throwsA(
          isA<DeviceException>().having(
            (e) => e.fault,
            'fault',
            DeviceFault.notPrivate,
          ),
        ),
      );
    });
  });
}
