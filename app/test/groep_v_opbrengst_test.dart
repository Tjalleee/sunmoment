// Group V: the yield watchdog (how far the count is, a yield far too
// high, a feed-in limit), the share of the sun used at home, and the
// export and import of files.
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/measure_history.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/move_and_shade.dart';
import 'package:sunmoment/ui/today/extras.dart';

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

/// The watchdog's card after [days] days of [actual] kWh where 10 were
/// expected.
Future<void> _card(WidgetTester t, double actual,
    {int days = 8, Settings? settings}) async {
  t.view.physicalSize = const Size(800, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final now = placeNow();
  final log = YieldLog();
  for (var n = 1; n <= days; n++) {
    final key = YieldLog.dayKey(DateTime(now.year, now.month, now.day - n));
    log.expected[key] = 10;
    log.actual[key] = actual;
  }
  await t.runAsync(log.save);
  await t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(
              child: YesterdayCard(
                  settings: settings ?? _home(),
                  onChanged: () {},
                  alwaysEntry: true)))));
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

MeasureBin _bin(int slot, {double? pv, double? grid, double? battery}) =>
    MeasureBin(slot, {
      if (pv != null) MeasureSeries.pv: (mean: pv, n: 1),
      if (grid != null) MeasureSeries.grid: (mean: grid, n: 1),
      if (battery != null) MeasureSeries.battery: (mean: battery, n: 1),
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('app.sunmoment/system');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  group('the watchdog', () {
    testWidgets('too few days: how many count so far', (t) async {
      await _card(t, 9, days: 3);
      expect(find.textContaining(S.vWaakhondTeller(3, 5)), findsOneWidget);
      expect(find.textContaining(S.waakhondUnknown), findsOneWidget);
    });

    testWidgets('far above the forecast is not "healthy"', (t) async {
      await _card(t, 18);
      expect(find.text(S.vWaakhondHoog(180)), findsOneWidget);
      expect(find.text(S.waakhondHealthy(180)), findsNothing);
      expect(find.byIcon(Icons.verified_user), findsNothing);
    });

    testWidgets('a good year stays healthy', (t) async {
      await _card(t, 12);
      expect(find.text(S.waakhondHealthy(120)), findsOneWidget);
    });

    testWidgets('a feed-in limit is named under a low yield only', (t) async {
      final limited = _home()..exportLimitW = 800;
      await _card(t, 6, settings: limited);
      expect(find.text(S.vWaakhondGrens), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await _card(t, 10, settings: limited);
      expect(find.text(S.vWaakhondGrens), findsNothing);
      await t.pumpWidget(const SizedBox());
      await _card(t, 6);
      expect(find.text(S.vWaakhondGrens), findsNothing);
    });
  });

  group('the share of the sun used at home', () {
    test('only over the hours with both the panels and the grid', () {
      final bins = [
        // Two hours of sun without a meter, then one hour with it.
        for (var i = 0; i < 24; i++) _bin(i, pv: 3000),
        for (var i = 24; i < 36; i++) _bin(i, pv: 2000, grid: -1500),
        // The evening: the meter only.
        for (var i = 36; i < 48; i++) _bin(i, grid: 400),
      ];
      expect(selfUsedShare(bins), closeTo(0.25, 1e-9));
      expect(selfUsedShare(bins.take(24)), isNull);
      expect(selfUsedShare(const []), isNull);
    });

    test('what the battery fed in is not sun sent away', () {
      final bins = [
        for (var i = 0; i < 12; i++)
          _bin(i, pv: 1000, grid: -1200, battery: 1200),
      ];
      expect(selfUsedShare(bins), 1);
    });
  });

  group('files', () {
    testWidgets('an empty log: said, no file with column names only',
        (t) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(_home().toJson())});
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (c) async {
        calls.add(c.method);
        return c.method == 'shareFile' ? true : null;
      });
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => shareRunsCsv(context),
                      child: const Text('csv'))))));
      await t.tap(find.text('csv'));
      await t.pumpAndSettle();
      expect(find.text(S.vCsvLeeg), findsOneWidget);
      expect(calls, isNot(contains('shareFile')));
    });

    testWidgets('the import question names the place and the panels',
        (t) async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final home = (jsonDecode(
              File('test/fixtures/move/build_64.json').readAsStringSync())
          as Map)['homes']['nl_panelen'] as Map;
      messenger.setMockMethodCallHandler(channel,
          (c) async => c.method == 'pickTextFile' ? jsonEncode(home) : null);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () =>
                          openPhoneMoveFile(context, onDone: (_) {}),
                      child: const Text('open'))))));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      expect(find.textContaining(S.veld(S.grpPlaats, '\u2068')),
          findsOneWidget);
      expect(find.textContaining('${S.aantalPanelen}: '), findsOneWidget);
    });
  });
}
