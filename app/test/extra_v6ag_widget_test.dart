// Ronde 6, groep AG (prestaties en batterij): de widget wordt alleen
// opnieuw getekend en weggeschreven als er iets veranderde.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/background/widget_sync.dart';

class _CountingStore extends InMemorySharedPreferencesStore {
  _CountingStore() : super.empty();
  final keys = <String>[];

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    keys.add(key);
    return super.setValue(valueType, key, value);
  }

  @override
  Future<bool> remove(String key) {
    keys.add('-$key');
    return super.remove(key);
  }
}

final _day = WidgetDay(
    titleBefore: 'Morgen zonnig',
    titleOnDay: 'Vandaag zonnig',
    line: 'Wasmachine 10:00',
    dayStartUtc: DateTime.utc(2026, 12, 14, 23),
    untilUtc: DateTime.utc(2026, 12, 15, 15));
final _now = DateTime(2026, 12, 15, 5, 23);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _CountingStore store;
  var redraws = 0;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = _CountingStore();
    SharedPreferencesStorePlatform.instance = store;
    redraws = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('app.sunmoment/widget'),
            (call) async {
      if (call.method == 'update') redraws++;
      return null;
    });
  });

  test('AG3: the same texts again: no redraw of the widget', () async {
    await saveWidgetDays(today: _day, tomorrow: _day, nowLocal: _now);
    expect(redraws, 1);
    await saveWidgetDays(today: _day, tomorrow: _day, nowLocal: _now);
    expect(redraws, 1);
    // A new forecast moment is shown: drawn again.
    await saveWidgetDays(
        today: _day,
        tomorrow: _day,
        nowLocal: _now.add(const Duration(minutes: 30)));
    expect(redraws, 2);
  });

  test('AG3: new shortcuts or a new button list still reach the widget',
      () async {
    await saveWidgetDays(today: _day, tomorrow: _day, nowLocal: _now);
    expect(redraws, 1);
    // ShortcutSync.kt sets them at the next redraw.
    await saveShortcuts(const [
      AppShortcut(
          id: 'morgen', shortLabel: 'Morgen', longLabel: 'Morgen', action: 'morgen')
    ]);
    await saveWidgetDays(today: _day, tomorrow: _day, nowLocal: _now);
    expect(redraws, 2);
    await saveWidgetActions(const []);
    await saveWidgetDays(today: _day, tomorrow: _day, nowLocal: _now);
    // An empty list that was not there yet is a write too.
    expect(redraws, 3);
    await saveWidgetDays(today: _day, tomorrow: _day, nowLocal: _now);
    expect(redraws, 3);
  });

  test('AG4: no day for tomorrow: its end is not removed again and again',
      () async {
    await saveWidgetDays(today: _day, tomorrow: null, nowLocal: _now);
    store.keys.clear();
    await saveWidgetDays(today: _day, tomorrow: null, nowLocal: _now);
    expect(store.keys, isNot(contains('-flutter.zn_tomorrow_until')));
    expect(store.keys, isEmpty);
  });

  test('AG5: the locked widget is not written again at every run', () async {
    await lockWidget();
    expect(redraws, 1);
    store.keys.clear();
    await lockWidget();
    expect(store.keys, isEmpty);
    expect(redraws, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(widgetActionsKey), '[]');
    // From locked before the trial to over: written and drawn.
    await lockWidget(notStarted: true);
    expect(store.keys, isNotEmpty);
    expect(redraws, 2);
  });
}
