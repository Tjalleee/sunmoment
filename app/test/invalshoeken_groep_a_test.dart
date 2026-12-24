// Cycle 3, group A (security and privacy, angles 1–10):
// internal notes. Each test failed before its
// fix, except the ones marked "guard" (they pin what was already right).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/dk_grid.dart';
import 'package:sunmoment/data/brightsky.dart' show WeatherUnavailable;
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/dk_grid_store.dart';
import 'package:sunmoment/data/net_log.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/marstek_udp.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/feedback/system.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('angle 3: a file from the CDN that cannot be right', () {
    http.Client big(int bytes, {bool sayLength = false}) =>
        MockClient.streaming((rq, _) async => http.StreamedResponse(
            Stream.fromIterable(
                [for (var i = 0; i < bytes ~/ 1024; i++) List.filled(1024, 32)]),
            200,
            contentLength: sayLength ? bytes : null));

    test('an answer far larger than the file can be is not read on',
        () async {
      for (final say in [false, true]) {
        final c = netLogged(
            big(2 * 1024 * 1024, sayLength: say), NetService.prices,
            NetSent.priceZone);
        await expectLater(c.get(Uri.parse('https://cdn.example/p.json')),
            throwsA(isA<http.ClientException>()),
            reason: 'content-length given: $say');
      }
      // A normal file passes.
      final ok = netLogged(big(8 * 1024), NetService.prices, NetSent.priceZone);
      expect((await ok.get(Uri.parse('https://cdn.example/p.json'))).bodyBytes,
          hasLength(8 * 1024));
      // Every service has a cap, and the weather pack (up to ~180 kB) fits.
      for (final s in NetService.values) {
        expect(netMaxBytes(s), greaterThanOrEqualTo(64 * 1024), reason: s.name);
      }
      expect(netMaxBytes(NetService.weatherFiles),
          greaterThanOrEqualTo(1024 * 1024));
    });

    String prices({String day = '2026-11-20', String? start, num p = 50}) =>
        jsonEncode({
          'v': 1,
          'zone': 'DK1',
          'day': day,
          'start': start ?? '2026-11-19T23:00:00Z',
          'step': 60,
          'p': [for (var i = 0; i < 24; i++) i == 5 ? p : 50],
        });

    test('a price file whose start is not its day is refused', () {
      expect(DayPrices.parse(prices()).prices, hasLength(24));
      // Summer time: 22:00 UTC the evening before.
      expect(
          DayPrices.parse(
                  prices(day: '2026-07-01', start: '2026-06-30T22:00:00Z'))
              .day,
          '2026-07-01');
      // The right day's label, a start a day (or a week) off.
      expect(() => DayPrices.parse(prices(start: '2026-11-20T23:00:00Z')),
          throwsFormatException);
      expect(() => DayPrices.parse(prices(start: '2026-11-12T23:00:00Z')),
          throwsFormatException);
      expect(() => DayPrices.parse(prices(day: '20-11-2026')),
          throwsFormatException);
    });

    test('a price no market can have is refused; spikes and negatives stay',
        () {
      expect(DayPrices.parse(prices(p: -500)).prices[5], -500);
      expect(DayPrices.parse(prices(p: 4000)).prices[5], 4000);
      expect(() => DayPrices.parse(prices(p: 1e9)), throwsFormatException);
      expect(() => DayPrices.parse(prices(p: -1e7)), throwsFormatException);
    });

    test('a weather cell without its model run is judged by its first hour',
        () {
      final now = DateTime.utc(2026, 11, 16, 12);
      Map<String, dynamic> cell(DateTime first) => {
            'first': first.toIso8601String(),
            'b': List.filled(48, 0),
            'd': List.filled(48, 0),
            't': List.filled(48, 80),
          };
      expect(
          cellStepsRun(cell(now.subtract(const Duration(hours: 6))), 52, 5,
                  nowUtc: now)
              .steps,
          hasLength(48));
      expect(
          () => cellStepsRun(cell(now.subtract(const Duration(days: 9))), 52, 5,
              nowUtc: now),
          throwsA(isA<WeatherUnavailable>()));
    });

    test('a grid company id from the list is only letters, digits, - and _',
        () async {
      final list = GridCompany.parseIndex(jsonEncode({
        'v': 1,
        'companies': [
          {'id': '5790000610099', 'name': 'Radius', 'zones': ['DK2']},
          {'id': '../../sync/v1/x', 'name': 'Bad'},
          {'id': '1?x=y', 'name': 'Bad'},
          {'id': '', 'name': 'Bad'},
        ],
      }));
      expect(list.map((c) => c.id), ['5790000610099']);
      final asked = <Uri>[];
      final oldUrl = priceFilesUrl, oldClient = priceHttpClient;
      priceFilesUrl = 'https://cdn.example';
      priceHttpClient = () => MockClient((rq) async {
            asked.add(rq.url);
            return http.Response('{}', 404);
          });
      addTearDown(() {
        priceFilesUrl = oldUrl;
        priceHttpClient = oldClient;
      });
      expect(await DkGridStore.refresh('../x'), isNull);
      expect(asked, isEmpty);
    });
  });

  group('angle 5: the error log keeps nothing of the person', () {
    test('host names without .local go too', () {
      final m = redactErrorMessage(
          'SocketException: Failed host lookup: homeassistant.fritz.box '
          'and myhouse.duckdns.org (OS Error)');
      expect(m, isNot(contains('fritz')));
      expect(m, isNot(contains('duckdns')));
      expect(m, contains('<host>'));
      expect(m, startsWith('SocketException: Failed host lookup'));
    });
    test('guillemet quotes hide their value too', () {
      final m = redactErrorMessage(
          'StateError: no appliance «Lave-linge de Marie» or ‹Ofen›');
      expect(m, isNot(contains('Marie')));
      expect(m, isNot(contains('Ofen')));
      expect(m, startsWith('StateError: no appliance'));
    });
    test('no source text, mail, device names, quoted values or ids', () {
      final m = redactErrorMessage(
          'FormatException: Unexpected character (at character 12)\n'
          '{"place":{"name":"Amersfoort","lat":52.15}}\n           ^');
      expect(m, isNot(contains('Amersfoort')));
      expect(m, isNot(contains('place')));
      expect(m, startsWith('FormatException: Unexpected character'));
      final n = redactErrorMessage(
          "Invalid argument(s): 'Wasmachine van Ans' for jan@example.nl "
          'at homewizard-p1.local serial 5c2fafabcdef token AB12CD34EF');
      for (final s in [
        'Ans',
        'jan',
        'example',
        'homewizard',
        'fafabcdef',
        'AB',
        'CD',
      ]) {
        expect(n, isNot(contains(s)), reason: s);
      }
      expect(n, startsWith('Invalid argument(s):'));
      expect(n.length, lessThanOrEqualTo(80));
    });

    test('no debugPrint reaches the device log in a release build', () {
      // debugPrint writes to logcat in release builds too (L1, 6 Nov).
      for (final f in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final l = lines[i];
          if (l.trimLeft().startsWith('//') || !l.contains('debugPrint(')) {
            continue;
          }
          final guarded = l.contains('kDebugMode') ||
              (i > 0 && lines[i - 1].contains('if (kDebugMode)'));
          expect(guarded, isTrue, reason: '${f.path}:${i + 1} $l');
        }
      }
    });
  });

  group('angle 2: a spoofed answer in the home wifi (guard)', () {
    test('Marstek: another port or another request id is not the answer',
        () async {
      debugAllowLoopback = true;
      addTearDown(() => debugAllowLoopback = false);
      final dev = await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
      final spoof =
          await RawDatagramSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() {
        dev.close();
        spoof.close();
      });
      List<int> answer(Object? id, num soc) => utf8.encode(jsonEncode({
            'id': id,
            'result': {'bat_soc': soc, 'bat_power': 0, 'pv_power': 0},
          }));
      dev.listen((e) async {
        if (e != RawSocketEvent.read) return;
        final d = dev.receive();
        if (d == null) return;
        final id = (jsonDecode(utf8.decode(d.data)) as Map)['id'];
        // First a "right" answer from another port, then a wrong id from
        // the right port, then the real one.
        spoof.send(answer(id, 11), d.address, d.port);
        dev.send(answer((id as int) + 1, 22), d.address, d.port);
        await Future<void>.delayed(const Duration(milliseconds: 50));
        dev.send(answer(id, 77), d.address, d.port);
      });
      final r = await MarstekUdpReader('127.0.0.1', port: dev.port)
          .read(timeout: const Duration(seconds: 3));
      expect(r.batterySocPct, 77);
    });
  });

  group('angle 8 and 9: what stays behind on the phone', () {
    final calls = <MethodCall>[];
    setUp(() {
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('app.sunmoment/system'),
              (c) async {
        calls.add(c);
        return true;
      });
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/system'), null);
    });

    test('"Alles wissen" also removes the shared files in the cache',
        () async {
      await wipeForStartOver();
      expect(calls.map((c) => c.method), contains('clearSharedFiles'));
    });

    test('the pairing code goes on the clipboard marked as sensitive',
        () async {
      final clip = <Object?>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (c) async {
        if (c.method == 'Clipboard.setData') clip.add(c.arguments);
        return null;
      });
      addTearDown(() => TestDefaultBinaryMessengerBinding
          .instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));
      await copySecretText('SM1-abc');
      expect(calls.single.method, 'copySecret');
      expect(calls.single.arguments, {'text': 'SM1-abc'});
      expect(clip, isEmpty);
      // No native side (iOS, tests): the ordinary clipboard.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/system'), null);
      await copySecretText('SM1-def');
      expect(clip, hasLength(1));
    });
  });

  group('angle 7: supply chain (guard + fix)', () {
    test('the Gradle wrapper checks the checksum of what it downloads', () {
      final p = File('android/gradle/wrapper/gradle-wrapper.properties')
          .readAsStringSync();
      expect(p, matches(RegExp(r'distributionSha256Sum=[0-9a-f]{64}')));
    });

    test('every pub package is pinned to one version', () {
      final spec = File('pubspec.yaml').readAsStringSync();
      final deps = spec
          .substring(spec.indexOf('\ndependencies:'),
              spec.indexOf('\ndev_dependencies:'))
          .split('\n')
          .where((l) => RegExp(r'^  [a-z_]+: ').hasMatch(l));
      for (final l in deps) {
        expect(l, matches(RegExp(r'^  [a-z_]+: \d+\.\d+\.\d+(\+\d+)?$')),
            reason: l);
      }
    });
  });
}
