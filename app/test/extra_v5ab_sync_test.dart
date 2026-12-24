// Group AB, round 5 (22 December 2026): the household sync and a Wi-Fi
// login page. Its own file: Today in another test starts a sync that the
// next sync would join.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v5ab_sync_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/sync/sync.dart';

void main() {
  test('AB10: a Wi-Fi login page in place of the household server counts '
      'as no connection: a tap still tries', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SharedPreferences.setMockInitialValues({
      'settings_v1': jsonEncode(
          Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson())
    });
    resetSyncThrottle();
    await startHousehold();
    const url = 'https://sync.example.dev';
    final now = DateTime.utc(2026, 11, 12, 10);
    var calls = 0;
    final portal = MockClient((_) async {
      calls++;
      return http.Response('<html>log in</html>', 200,
          headers: {'content-type': 'text/html'});
    });
    final up = MockClient((r) async {
      calls++;
      return r.method == 'GET'
          ? http.Response('{"devices":{}}', 200)
          : http.Response('', 204);
    });
    Future<SyncResult?> at(Duration later, http.Client c) => withClock(
        Clock.fixed(now.add(later)),
        () => syncHousehold(url: url, client: c, force: true));
    for (var i = 0; i < 3; i++) {
      expect((await at(Duration(seconds: i), portal))!.status,
          SyncStatus.unreachable);
    }
    // Logged in to the Wi-Fi: the next tap goes out at once (before, the
    // odd answers made a pause that held taps back too).
    final before = calls;
    expect((await at(const Duration(seconds: 10), up))!.ok, isTrue);
    expect(calls, greaterThan(before));
  });
}
