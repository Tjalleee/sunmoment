// Ronde 6, groep AG (batterij): een huissync zonder nieuws schrijft zijn
// boekhouding niet opnieuw weg. Eigen bestand: een sync in een andere
// test zou zich bij de volgende aansluiten.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/sync/phone_name.dart';
import 'package:sunmoment/sync/sync.dart';

final class _Counting extends InMemorySharedPreferencesAsync {
  _Counting() : super.empty();
  final writes = <String>[];

  @override
  Future<bool> setString(String key, String value, SharedPreferencesOptions o) {
    writes.add(key);
    return super.setString(key, value, o);
  }

  @override
  Future<bool> clear(ClearPreferencesParameters p, SharedPreferencesOptions o) {
    writes.add('-${p.filter.allowList?.join(',')}');
    return super.clear(p, o);
  }
}

void main() {
  test('AG11: a sync with nothing new writes no names, times or settings',
      () async {
    final store = _Counting();
    SharedPreferencesAsyncPlatform.instance = store;
    SharedPreferences.setMockInitialValues({
      'settings_v1': jsonEncode(
          Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson())
    });
    resetSyncThrottle();
    await startHousehold();
    const url = 'https://sync.example.dev';
    final now = DateTime.utc(2026, 11, 12, 10);
    final server = MockClient((r) async => r.method == 'GET'
        ? http.Response('{"devices":{}}', 200)
        : http.Response('', 204));
    Future<SyncResult?> at(Duration later) => withClock(
        Clock.fixed(now.add(later)),
        () => syncHousehold(url: url, client: server, force: true));
    expect((await at(Duration.zero))!.ok, isTrue);
    store.writes.clear();
    expect((await at(const Duration(minutes: 5)))!.ok, isTrue);
    expect(store.writes, isNot(contains(syncMateAtKey)));
    expect(store.writes, isNot(contains(PhoneNames.othersKey)));
    expect(store.writes.where((k) => k.startsWith('-')), isEmpty);
    // What is left: the record with its time of the last sync (shown on
    // the household screen) and the network log.
    expect(store.writes.toSet(), {'household_v1', 'net_log_v1'});
  });
}
