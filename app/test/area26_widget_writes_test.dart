// Area 26 (performance): a widget update writes only the texts that
// changed. On Android each preferences write commits the whole file again.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/background/widget_sync.dart';

class _CountingStore extends InMemorySharedPreferencesStore {
  _CountingStore() : super.empty();
  int writes = 0;

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    writes++;
    return super.setValue(valueType, key, value);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a second update with the same texts writes almost nothing',
      () async {
    SharedPreferences.setMockInitialValues({});
    final store = _CountingStore();
    SharedPreferencesStorePlatform.instance = store;
    final day = WidgetDay(
        titleBefore: 'Morgen zonnig',
        titleOnDay: 'Vandaag zonnig',
        line: 'Wasmachine 10:00',
        dayStartUtc: DateTime.utc(2026, 12, 14, 23),
        untilUtc: DateTime.utc(2026, 12, 15, 15));
    final now = DateTime(2026, 12, 15, 5, 23);
    await saveWidgetDays(today: day, tomorrow: day, nowLocal: now);
    final first = store.writes;
    expect(first, greaterThan(20));
    store.writes = 0;
    await saveWidgetDays(today: day, tomorrow: day, nowLocal: now);
    // Only the lists written whole (the marked runs) go again.
    expect(store.writes, lessThan(5));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('zn_today_title'), 'Morgen zonnig');
  });
}
