// Demo video (.github/workflows/demovideo.yml): the widget-test variant of
// integration_test/demo_video_test.dart, on Linux, with the same taps
// (integration_test/demo_flow.dart) and the same pretend meter answer
// (test/fixtures/devices/iammeter_demo_monitorjson.json, as
// tool/demo_meter.py serves it). Differences, all outside the app's own
// code: the meter listens on 127.0.0.1 ([debugAllowLoopback]; the
// simulator run uses the runner's home-network address), no connection
// leaves this machine, and no pauses.
//
//   cd app && flutter test test/demo_video_flow_test.dart --dart-define=STORE_PARITY=true
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/devices/device_reader.dart';
import 'package:sunmoment/devices/readers/iammeter.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/main.dart';

import '../integration_test/demo_flow.dart';

/// Real sockets only to the pretend meter on 127.0.0.1; anything else
/// (weather, prices) fails at once, as without a network.
class _OnlyLoopback extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)
        ..connectionFactory = (uri, proxyHost, proxyPort) {
          if (uri.host != '127.0.0.1') {
            throw const SocketException('no network in this test');
          }
          return Socket.startConnect(uri.host, uri.port);
        };
}

void main() {
  late HttpServer meter;
  final asked = <String>[];

  setUp(() async {
    final body = File('test/fixtures/devices/iammeter_demo_monitorjson.json')
        .readAsStringSync();
    meter = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    meter.listen((r) async {
      asked.add('${r.method} ${r.uri.path}');
      if (r.uri.path == '/api/monitorjson') {
        r.response
          ..headers.contentType = ContentType.json
          ..write(body);
      } else {
        r.response.statusCode = 404;
      }
      await r.response.close();
    });
    HttpOverrides.global = _OnlyLoopback();
    debugAllowLoopback = true;
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() async {
    debugAllowLoopback = false;
    HttpOverrides.global = null;
    await meter.close(force: true);
    useLanguage(AppLanguage.nl);
    usePlaceZone(null);
  });

  test('the pretend meter says 2.1 kW fed back, as the reader reads it', () {
    final json = jsonDecode(
      File('test/fixtures/devices/iammeter_demo_monitorjson.json')
          .readAsStringSync(),
    ) as Map;
    final r = IammeterReader.parse(json, DateTime.utc(2026, 12, 23, 12));
    expect(r.gridW, -2100);
    expect(r.source, 'IAMMETER');
  });

  testWidgets('link, live line, charts, unlink', (t) async {
    final s = demoSettings();
    await t.runAsync(s.save);
    final loaded = (await t.runAsync(Settings.load))!;
    expect(loaded.language, AppLanguage.en);
    useLanguage(AppLanguage.en);
    usePlaceZone(loaded.tzName);
    t.view.physicalSize = const Size(1179, 2556);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    await t.pumpWidget(SunMomentApp(settings: loaded, settingsLoaded: true));
    final steps = <String>[];
    await runDemoFlow(
      t,
      host: '127.0.0.1:${meter.port}',
      pause: Duration.zero,
      log: (x) {
        steps.add(x);
        debugPrint(x);
      },
      patience: const Duration(seconds: 30),
    );

    expect(steps.last, 'Done');
    expect(asked, contains('GET /api/monitorjson'));
    expect(asked.toSet(), {'GET /api/monitorjson'});
    // Nothing stays linked, and the parity of the run.
    final after = (await t.runAsync(Settings.load))!;
    expect(after.devices.usable, isEmpty);
    expect(kReleaseBuild, kStoreParity || kReleaseMode);
    LiveService.instance.stop();
    await t.pumpWidget(const SizedBox());
    // The devices screen's own wifi search (mDNS) ends its timers.
    await t.pump(const Duration(seconds: 5));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
  });
}
