// Hundred perspectives, native batch (internal notes
// honderd-perspectieven-2026-11/batch-native.json): the checks that can
// run without a phone.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/net_log.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('P032-0: HTTPS only, no redirects', () {
    test('an http:// URL is refused before it goes out, and noted', () async {
      var sent = 0;
      final c = netLogged(MockClient((_) async {
        sent++;
        return http.Response('{}', 200);
      }), NetService.prices, NetSent.priceZone);
      await expectLater(c.get(Uri.parse('http://cdn.example/p.json')),
          throwsA(isA<http.ClientException>()));
      expect(sent, 0);
      final log = await recentNetLog();
      expect(log, hasLength(1));
      expect(log.single.status, isNull, reason: 'noted as failed');
    });

    test('a redirect is not followed: the 302 comes back as the answer',
        () async {
      final follow = <bool>[];
      final c = netLogged(MockClient((req) async {
        follow.add(req.followRedirects);
        return http.Response('', 302,
            headers: {'location': 'http://cdn.example/p.json'});
      }), NetService.weatherFiles, NetSent.bigArea);
      final res = await c.get(Uri.parse('https://cdn.example/p.json'));
      expect(res.statusCode, 302);
      expect(follow, [false]);
    });

    test('the Android shop build allows no plain HTTP and asks no '
        'multicast permission; only the linking builds do', () {
      final shop = File('android/app/src/main/res/xml/network_security_config.xml')
          .readAsStringSync();
      expect(shop, contains('cleartextTrafficPermitted="false"'));
      expect(shop, isNot(contains('cleartextTrafficPermitted="true"')));
      final link = File('android/app/src/link/res/xml/network_security_config.xml')
          .readAsStringSync();
      expect(link, contains('cleartextTrafficPermitted="true"'));
      final manifest =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest,
          isNot(contains('android:name="android.permission.CHANGE_WIFI_MULTICAST_STATE"')));
      for (final f in [
        'android/app/src/debug/AndroidManifest.xml',
        'android/app/src/profile/AndroidManifest.xml',
        'android/app/src/link/AndroidManifest.xml',
      ]) {
        expect(File(f).readAsStringSync(),
            contains('android.permission.CHANGE_WIFI_MULTICAST_STATE'),
            reason: f);
      }
      final gradle =
          File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('src/link/res'));
      expect(File('tool/release.sh').readAsStringSync(),
          contains('--android-project-arg=deviceLink=true'));
    });
  });

  test('P033-0: Flutter deep linking is off (the app has no routes)', () {
    final m =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(
        RegExp(r'flutter_deeplinking_enabled"\s+android:value="false"')
            .hasMatch(m),
        isTrue);
  });
}
