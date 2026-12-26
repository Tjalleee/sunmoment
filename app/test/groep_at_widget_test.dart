// The widget on a grey day with cheap hours, for a house with panels: it
// names every run left today, as Today's rows do, and stays until the last
// one has ended.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart' show syncWidgetForTest;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  Future<Map<String, Object?>> widget(Set<String> ids,
      {List<ShiftEntry> log = const []}) async {
    final wall = DateTime(2026, 11, 18, 9);
    final s = Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.09,
        lon: 5.12,
        applianceIds: ids)
      ..contract =
          const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');
    return withClock(Clock.fixed(placeToUtc(wall)), () async {
      await Access.startTrialIfNeeded();
      await ShiftLog([...log]).save();
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(2026, 11, 17),
              cloudFactorPerDay: List.filled(5, 0.05))
          .forecast(latitude: s.lat, longitude: s.lon, days: 5);
      await syncWidgetForTest(s, groupByLocalDay(steps), wall);
      final p = await SharedPreferences.getInstance();
      return {for (final k in p.getKeys()) k: p.get(k)};
    });
  }

  test('two runs: both on the line, until the last one ends', () async {
    final p = await widget({'wasmachine', 'vaatwasser'});
    final line = '${p['zn_today_note']}';
    expect(line, startsWith('Goedkoopste moment'));
    expect(line, contains('Vaatwasser'));
    expect(line, contains('Wasmachine'));
    expect(jsonDecode('${p['zn_today_items'] ?? '[]'}'), isEmpty);
  });

  test('one run: the line as it was', () async {
    final p = await widget({'vaatwasser'});
    expect('${p['zn_today_note']}', isNot(contains(' · ')));
    expect('${p['zn_today_note']}', contains('(Vaatwasser)'));
  });

  test('a run marked already is not named', () async {
    final p = await widget({'wasmachine', 'vaatwasser'}, log: [
      ShiftEntry('2026-11-18', 'vaatwasser', 1.0,
          startUtc: placeToUtc(DateTime(2026, 11, 18, 23)))
    ]);
    expect('${p['zn_today_note']}', isNot(contains('Vaatwasser')));
    expect('${p['zn_today_note']}', contains('Wasmachine'));
  });
}
