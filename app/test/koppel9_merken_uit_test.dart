// K9 (koppeladvies stap 5.9): a linking brand can be turned off from afar,
// without a store update (data/brand_revocations.dart). Fail-open: no list
// means nothing is off.
import 'dart:convert';
import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/data/brand_revocations.dart';
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_config.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/device_secrets.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/devices_screen.dart';

const _base = 'https://cdn.test';
const _url = '$_base/$kBrandOffPath';

String _list(List<String> off) => jsonEncode({'v': 1, 'off': off});

/// Answers each request with the next of [answers] (status, body) and
/// counts the requests.
class _Server {
  final List<(int, String)> answers;
  int asked = 0;
  final urls = <String>[];
  _Server(this.answers);
  http.Client get client => MockClient((r) async {
        urls.add(r.url.toString());
        final (st, body) = answers[asked < answers.length ? asked : answers.length - 1];
        asked++;
        return http.Response(body, st);
      });
}

class _Counting extends DeviceReader {
  int reads = 0;
  @override
  String get source => 'Fronius';
  @override
  Future<LiveReading> read({Duration timeout = kReadTimeout}) async {
    reads++;
    return LiveReading(at: DateTime.now().toUtc(), source: source, pvW: 500);
  }
}

DeviceConfig _fronius() => DeviceConfig(
    protocol: DeviceProtocol.froniusSolarApi,
    host: '192.168.1.5',
    label: 'Fronius',
    addedAt: '2026-12-23');

void main() {
  late SharedPreferencesAsync prefs;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    prefs = SharedPreferencesAsync();
    debugResetBrandOff();
    deviceLinkOn = true;
    deviceLinkBrands = kDeviceLinkBrands;
  });
  tearDown(() {
    debugResetBrandOff();
    deviceLinkOn = kDeviceLink;
    deviceLinkBrands = kDeviceLinkBrands;
    useLanguage(AppLanguage.nl);
  });

  Future<void> refresh(_Server s, {Duration? every}) => refreshBrandOff(
      client: s.client,
      prefs: prefs,
      baseUrl: '$_base/',
      minInterval: every ?? Duration.zero);

  group('the file', () {
    test('a valid list; anything else is no list', () {
      expect(parseBrandOff(_list(['fronius_solar_api', 'openDtu'])),
          {'fronius_solar_api', 'openDtu'});
      expect(parseBrandOff('{"_comment": "x", "v": 1, "off": []}'), isEmpty);
      for (final bad in [
        '',
        'not json',
        '[]',
        '{"off": ["shelly"]}', // no version
        '{"v": 2, "off": ["shelly"]}', // a later format
        '{"v": 1, "off": "shelly"}',
        '{"v": 1, "off": [3]}',
        '{"v": 1, "off": ["../x"]}',
        '{"v": 1, "off": ["${'a' * 41}"]}',
        jsonEncode({'v': 1, 'off': [for (var i = 0; i < 201; i++) 'b$i']}),
      ]) {
        expect(parseBrandOff(bad), isNull, reason: bad);
      }
    });

    test('the file in the repo is the format the app reads', () {
      // app/cdn/koppelen/v1/merken-uit.json, uploaded by prijzen.yml.
      final raw = File('cdn/koppelen/v1/merken-uit.json').readAsStringSync();
      final keys = parseBrandOff(raw);
      expect(keys, isNotNull);
      expect(kDeviceLinkBrands.containsAll(keys!), isTrue);
      expect(kBrandOffPath, 'koppelen/v1/merken-uit.json');
    });
  });

  group('fetch', () {
    test('a brand on the list leaves the choice and is not read', () async {
      final s = _Server([(200, _list(['fronius_solar_api']))]);
      await refresh(s);
      expect(s.urls, [_url]);
      expect(deviceLinkBrands.contains('fronius_solar_api'), isFalse);
      expect(deviceLinkBrands.contains('shelly'), isTrue);
      expect(deviceBrandAllowed(_fronius()), isFalse);
      expect(deviceBrandOffRemote(_fronius()), isTrue);
    });

    test('fail-open: offline, an error or a broken file keep the last list; '
        '404 means nothing is off', () async {
      await refresh(_Server([(200, _list(['shelly']))]));
      expect(deviceBrandsOffRemote, {'shelly'});
      await refresh(_Server([(500, 'oops')]));
      expect(deviceBrandsOffRemote, {'shelly'});
      await refresh(_Server([(200, '<html>login</html>')]));
      expect(deviceBrandsOffRemote, {'shelly'});
      await refreshBrandOff(
          client: MockClient((_) async => throw http.ClientException('off')),
          prefs: prefs,
          baseUrl: _base,
          minInterval: Duration.zero);
      expect(deviceBrandsOffRemote, {'shelly'});
      await refresh(_Server([(404, '')]));
      expect(deviceBrandsOffRemote, isEmpty);
      // And the stored list is gone too.
      debugResetBrandOff();
      await loadBrandOff(prefs: prefs);
      expect(deviceBrandsOffRemote, isEmpty);
    });

    test('a new list replaces the old one; an empty list turns all back on',
        () async {
      await refresh(_Server([(200, _list(['shelly', 'victron']))]));
      expect(deviceBrandsOffRemote, {'shelly', 'victron'});
      await refresh(_Server([(200, _list([]))]));
      expect(deviceBrandsOffRemote, isEmpty);
      expect(deviceLinkBrands, kDeviceLinkBrands);
    });

    test('the list is kept: the next start reads it without the network',
        () async {
      await refresh(_Server([(200, _list(['openDtu']))]));
      debugResetBrandOff();
      expect(deviceBrandsOffRemote, isEmpty);
      await brandOffReady();
      expect(deviceBrandsOffRemote, {'openDtu'});
    });

    test('at most once per 6 hours', () async {
      final s = _Server([(200, _list(['shelly']))]);
      await refresh(s, every: kBrandOffMinInterval);
      await refresh(s, every: kBrandOffMinInterval);
      expect(s.asked, 1);
    });

    test('nothing is asked without a URL or without linking', () async {
      final s = _Server([(200, _list(['shelly']))]);
      await refreshBrandOff(
          client: s.client, prefs: prefs, baseUrl: '', minInterval: Duration.zero);
      deviceLinkOn = false;
      await refresh(s);
      expect(s.asked, 0);
      expect(deviceBrandsOffRemote, isEmpty);
    });

    test('a key of a brand the build does not offer is not "turned off"',
        () async {
      await refresh(_Server([(200, _list(['huawei', 'shelly']))]));
      expect(deviceBrandTurnedOff('shelly'), isTrue);
      expect(deviceBrandTurnedOff('huawei'), isFalse);
    });

    test('logged as a public list that sends nothing about the user', () {
      expect(netMaxBytes(NetService.brandList),
          greaterThanOrEqualTo(kBrandOffMaxBytes));
      expect(NetService.fromCode(NetService.brandList.code),
          NetService.brandList);
    });
  });

  group('reading', () {
    test('a brand turned off while Today is open is not read from the next '
        'round', () async {
      final reader = _Counting();
      final svc =
          LiveService(readers: (_) => reader, inForeground: () => true);
      svc.start(DevicesConfig([_fronius()]));
      await Future<void>.delayed(Duration.zero);
      await svc.pollOnce();
      final before = reader.reads;
      expect(before, greaterThan(0));
      deviceBrandsOffRemote = {'fronius_solar_api'};
      await svc.pollOnce();
      expect(reader.reads, before);
      expect(svc.reading.value, isNull);
      // Started again with the brand still off: not read either.
      svc.start(DevicesConfig([_fronius()]));
      await svc.pollOnce();
      expect(reader.reads, before);
      svc.stop();
    });
  });

  group('devices screen', () {
    Future<void> open(WidgetTester t) async {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..devices = DevicesConfig([_fronius()]);
      await t.pumpWidget(MaterialApp(
        home: DevicesScreen(
          s: s,
          edit: (c) => c(),
          discover: () async => const [],
          reader: (_) => null,
          secrets: const DeviceSecrets(),
          live: LiveService(readers: (_) => null),
        ),
      ));
      await t.pump();
    }

    testWidgets('a linked brand turned off says why; the brand is not '
        'offered', (t) async {
      deviceBrandsOffRemote = {'fronius_solar_api'};
      await open(t);
      expect(find.textContaining(S.koppelMerkTijdelijkUit), findsOneWidget);
      expect(find.textContaining(S.koppelMerkNietInProef), findsNothing);
      expect(find.byKey(const ValueKey('merk_fronius_solar_api')),
          findsNothing);
      expect(DeviceBrand.offered.any((b) => b.key == 'fronius_solar_api'),
          isFalse);
    });

    testWidgets('without the list: the brand is back, no line', (t) async {
      await open(t);
      expect(find.textContaining(S.koppelMerkTijdelijkUit), findsNothing);
      expect(DeviceBrand.offered.any((b) => b.key == 'fronius_solar_api'),
          isTrue);
    });
  });

  group('texts', () {
    test('every language explains it and names the request', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.koppelMerkTijdelijkUit.trim(), isNotEmpty, reason: '$l');
        expect(S.onlineMerkenUit, contains('Bunny.net'), reason: '$l');
      }
    });
  });
}
