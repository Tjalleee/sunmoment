// Switching to another house on a phone with no storage left.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';

import 'jaar_simulatie_test.dart' as sim;

class _Store extends InMemorySharedPreferencesStore {
  _Store() : super.empty();
  bool full = false;
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      full ? false : super.setValue(valueType, key, value);
}

void main() {
  test('the settings of the other house are not lost', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final store = _Store();
    SharedPreferences.resetStatic();
    SharedPreferencesStorePlatform.instance = store;

    // As after a restart of the app: only what the phone really kept.
    Future<Settings?> restarted() {
      SharedPreferences.resetStatic();
      return Settings.load();
    }

    final first = sim.homes[0].settings()..placeName = 'Utrecht';
    await first.save();
    final houses =
        await Houses.addHouse(currentName: 'Thuis', newName: 'Opa');
    await (sim.homes[0].settings()..placeName = 'Zwolle').save();
    final opa = houses.activeId;
    final home = houses.list.firstWhere((h) => h.id != opa).id;

    store.full = true;
    await expectLater(Houses.switchTo(home), throwsStateError);

    store.full = false;
    expect((await restarted())!.placeName, 'Utrecht');
    expect((await Houses.load()).activeId, home);
    await Houses.switchTo(opa);
    expect((await restarted())!.placeName, 'Zwolle');
  });
}
