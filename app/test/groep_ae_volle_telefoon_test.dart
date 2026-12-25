// A phone with no storage left still gets the day's messages.
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/l10n/strings.dart';

import 'jaar_simulatie_test.dart' as sim;

base class _Phone extends InMemorySharedPreferencesAsync {
  bool full = false;
  _Phone() : super.empty();

  void _write() {
    if (full) throw PlatformException(code: 'IOException', message: 'ENOSPC');
  }

  @override
  Future<bool> setString(
      String key, String value, SharedPreferencesOptions options) async {
    _write();
    return super.setString(key, value, options);
  }

  @override
  Future<bool> setBool(
      String key, bool value, SharedPreferencesOptions options) async {
    _write();
    return super.setBool(key, value, options);
  }

  @override
  Future<bool> setStringList(
      String key, List<String> value, SharedPreferencesOptions options) async {
    _write();
    return super.setStringList(key, value, options);
  }

  @override
  Future<bool> clear(ClearPreferencesParameters parameters,
      SharedPreferencesOptions options) async {
    _write();
    return super.clear(parameters, options);
  }
}

Future<Set<Object?>> _messages(int home, {required bool full}) async {
  final s = sim.homes[home].settings();
  usePlaceZone(s.tzName);
  useLanguage(AppLanguage.nl);
  SharedPreferences.setMockInitialValues({});
  final store = _Phone();
  SharedPreferencesAsyncPlatform.instance = store;
  debugForecastSource = (_) => sim.SimWeather();
  resetForecastFetch();
  priceFilesUrl = 'https://prices.invalid';
  priceHttpClient =
      () => MockClient((r) async => sim.priceFile(r.url));
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  final phone = sim.SimPhone();
  final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  m.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      phone.handle);
  m.setMockMethodCallHandler(
      const MethodChannel('app.sunmoment/widget'), (_) async => null);
  await withClock(Clock.fixed(placeToUtc(DateTime(2027, 5, 12, 5, 30))),
      () async {
    if (!phoneInPlaceZone()) s.notifyAbroadOffsetMin = phoneOffsetMin();
    await s.save();
    await Notifications.useTimeZone(s.tzName);
    await Access.startTrialIfNeeded(settings: s);
    store.full = full;
    await runMorningPipeline(background: true);
  });
  return phone.pending.keys.toSet();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() {
    debugForecastSource = null;
    usePlaceZone(null);
  });

  for (final home in [0, 1]) {
    test('home $home: the same messages with and without storage left',
        () async {
      final normal = await _messages(home, full: false);
      expect(normal, contains(1), reason: 'the morning message');
      expect(await _messages(home, full: true), containsAll(normal));
    });
  }
}
