// Afgewezen-C (18 Dec 2026, kSmartPlugSwitch off): a Shelly plug per
// appliance, switched on only by the user's tap. Shelly Gen2 Switch.Set.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/devices/device_reader.dart' show debugAllowLoopback;
import 'package:sunmoment/devices/smart_plug.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/smart_plug_screen.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });

  test('off by default in every build', () {
    expect(kSmartPlugSwitch, isFalse);
  });

  test('never for the dryer', () {
    expect(smartPlugAllowedFor(Appliance.dryer), isFalse);
    expect(smartPlugAllowedFor(Appliance.washer), isTrue);
    expect(smartPlugAllowedFor(Appliance.dishwasher), isTrue);
  });

  test('a host outside the home network is refused', () async {
    expect(await SmartPlugs.set('wasmachine', '8.8.8.8'), isFalse);
    expect(await SmartPlugs.set('wasmachine', '192.168.1.40'), isTrue);
    expect(SmartPlugs.hosts.value['wasmachine'], '192.168.1.40');
    expect(await SmartPlugs.set('wasmachine', ''), isTrue);
    expect(SmartPlugs.hosts.value.containsKey('wasmachine'), isFalse);
  });

  test('hostFor is null while the switch is off', () async {
    await SmartPlugs.set('wasmachine', '192.168.1.40');
    smartPlugSwitchEnabled = false;
    expect(SmartPlugs.hostFor('wasmachine'), isNull);
  });

  group('Switch.Set on a fake plug', () {
    late HttpServer server;
    final asked = <Uri>[];
    setUp(() async {
      HttpOverrides.global = null;
      debugAllowLoopback = true;
      asked.clear();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((r) async {
        asked.add(r.uri);
        r.response
          ..headers.contentType = ContentType.json
          // Stekker-simulatie: /shelly first (the generation), then the
          // switch, then its status.
          ..write(jsonEncode(switch (r.uri.path) {
            '/shelly' => {'id': 'shellyplusplugs-1', 'gen': 2},
            '/rpc/Switch.GetStatus' => {'id': 0, 'output': true},
            _ => {'was_on': false},
          }));
        await r.response.close();
      });
    });
    tearDown(() async {
      debugAllowLoopback = false;
      await server.close(force: true);
    });

    test('GET /rpc/Switch.Set?id=0&on=true, only on', () async {
      expect((await smartPlugOn('127.0.0.1', port: server.port)).ok, isTrue);
      final set = asked[1];
      expect(set.path, '/rpc/Switch.Set');
      expect(set.queryParameters, {'id': '0', 'on': 'true'});
    });
  });

  testWidgets('the screen lists no dryer', (t) async {
    await t.pumpWidget(const MaterialApp(
        home: SmartPlugScreen(
            appliances: [Appliance.washer, Appliance.dishwasher,
              Appliance.dryer])));
    await t.pump();
    expect(find.byKey(const ValueKey('stekker_wasmachine')), findsOneWidget);
    expect(find.byKey(const ValueKey('stekker_vaatwasser')), findsOneWidget);
    expect(find.byKey(const ValueKey('stekker_wasdroger')), findsNothing);
    expect(find.text(S.stekkerUitleg), findsOneWidget);
  });

  test('every language says: only on your tap, not for the dryer', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.stekkerUitleg.trim(), isNotEmpty, reason: '$l');
      expect(S.stekkerAdres('X'), contains('X'), reason: '$l');
    }
  });

  // Review-N2192 (review repo, 18 Dec 2026).
test('Switch.Set without the answer Shelly documents is no success', () async {
  HttpOverrides.global = null;
  debugAllowLoopback = true;
  addTearDown(() => debugAllowLoopback = false);
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  var reply = (401, '{"code":401}');
  server.listen((rq) async {
    if (rq.uri.path == '/shelly') {
      rq.response.write('{"id":"shellyplusplugs-1","gen":2}');
    } else {
      rq.response.statusCode = reply.$1;
      rq.response.write(reply.$2);
    }
    await rq.response.close();
  });
  plugSleep = (_) async {};
  addTearDown(() => plugSleep = Future<void>.delayed);
  Future<bool> on() async =>
      (await smartPlugOn('127.0.0.1', port: server.port)).ok;
  expect(await on(), isFalse);
  reply = (200, 'OK');
  expect(await on(), isFalse);
  reply = (200, '{"id":0}');
  expect(await on(), isFalse);
  reply = (200, '{"was_on":true}');
  expect(await on(), isTrue);
});
}
