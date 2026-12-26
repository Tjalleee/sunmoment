// Broken or old data is named: a price forecast of more than a day ago, a
// log that was damaged, and the backup from before the damage.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/auto_backup.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings/auto_backup_tile.dart';
import 'package:sunmoment/ui/today/banners.dart' show sinceLabel;
import 'package:sunmoment/ui/today/tariff_day.dart';

import 'auto_backup_test.dart' show FakeFolder;

Settings _sydney() => Settings(
    country: Country.world,
    placeName: 'Sydney',
    lat: -33.9,
    lon: 151.2,
    placeCc: 'AU',
    placeTz: 'Australia/Sydney',
    placeAdm: 'AU-NSW',
    hasPanels: false,
    applianceIds: {'wasmachine'},
    dynamicContract: true,
    contract: Contract(kind: ContractKind.dynamic));

String _file(int d, Object? made) => jsonEncode({
      'v': 1,
      'zone': 'NSW1',
      'day': '2026-12-0$d',
      'start': '2026-12-0${d - 1}T14:00:00Z',
      'step': 30,
      'unit': 'AUD/MWh',
      'p': [for (var i = 0; i < 48; i++) i < 20 ? 40 : 300],
      'made': ?made,
    });

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    priceFilesUrl = '';
    nemPricesEnabled = kNemPrices;
  });

  group('hourly prices that are a forecast', () {
    // 8 December 2026, 08:00 in Sydney.
    final now = DateTime.utc(2026, 12, 7, 21);

    Future<DateTime?> since(Object? made) =>
        withClock(Clock.fixed(now), () async {
          await SharedPreferencesAsync().clear();
          priceFilesUrl = 'https://example.test';
          nemPricesEnabled = true;
          usePlaceZone('Australia/Sydney');
          final s = _sydney();
          final p = await fetchPlaceDayPrices(priceZoneFor(s)!, '2026-12-08',
              client: MockClient((r) async => http.Response(
                  _file(r.url.path.contains('-07') ? 7 : 8, made), 200)),
              store: PriceFileStore.prefs);
          expect(p, isNotNull);
          return hourlyPricesOldSince(s, '2026-12-08');
        });

    test('old after a day; not when recent, unknown or nonsense', () async {
      expect(await since('2026-12-06T20:00:00Z'),
          DateTime.utc(2026, 12, 6, 20));
      expect(await since('2026-12-07T04:00:00Z'), isNull);
      expect(await since(null), isNull);
      expect(await since('nonsense'), isNull);
      expect(await since(12), isNull);
    });

    testWidgets('the card says so, and not with a recent one', (t) async {
      for (final (made, old) in [
        ('2026-12-06T20:00:00Z', true),
        ('2026-12-07T04:00:00Z', false),
      ]) {
        await t.runAsync(() => since(made));
        await withClock(Clock.fixed(now), () async {
          final s = _sydney();
          final from = placeDateUtc(2026, 12, 8);
          await t.pumpWidget(MaterialApp(
              key: UniqueKey(),
              home: Scaffold(
                  body: SingleChildScrollView(
                      child: TariffDayCard(
                          settings: s,
                          day: DateTime(2026, 12, 8),
                          isToday: true,
                          dynamicHours: rankHours(DayPrices(
                              zone: 'NSW1',
                              day: '2026-12-08',
                              startUtc: from,
                              step: const Duration(minutes: 30),
                              prices: [
                                for (var i = 0; i < 48; i++) i < 20 ? 40 : 300
                              ])),
                          onOpenPrices: () {})))));
          await t.pump(const Duration(milliseconds: 200));
          final said = S.prijsVerwachtingOud(
              sinceLabel(placeFields(DateTime.utc(2026, 12, 6, 20))));
          expect(find.text(said), old ? findsOneWidget : findsNothing);
          await t.pumpWidget(const SizedBox());
        });
      }
    });
  });

  testWidgets('the overview says once that a log was damaged', (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final card = find.byKey(const ValueKey('log_beschadigd'));
    Future<void> open() async {
      await t.pumpWidget(MaterialApp(
          key: UniqueKey(),
          home: SavingsScreen(
              settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
              log: SunLog(const []))));
      for (var i = 0; i < 5; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
    }

    await open();
    expect(card, findsNothing);
    await t.runAsync(() async {
      await SharedPreferencesAsync().setString('sun_log_v2', '{"own":["202');
      await SunLog.load();
    });
    await open();
    expect(find.text(S.logBeschadigd), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('log_beschadigd_ok')));
    await open();
    expect(card, findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('the backup from before the damage is named', (t) async {
    final folder = FakeFolder();
    AutoBackup.folder = folder;
    AutoBackup.buildFile = () async => '{}';
    AutoBackup.settingsUnreadable = () => false;
    const file = 'sunmoment-backup-2026-11-20.json';
    await t.runAsync(() => SharedPreferencesAsync().setString(
        autoBackupKey,
        jsonEncode({
          'on': true,
          'folder': 'content://tree/docs',
          'folderName': 'Documents',
          'keepLogFile': file,
        })));
    await t.pumpWidget(const MaterialApp(
        home:
            Scaffold(body: SingleChildScrollView(child: AutoBackupTile()))));
    await t.runAsync(() => Future<void>.delayed(Duration.zero));
    await t.pump();
    expect(find.text(S.backupLogBestand(file)), findsOneWidget);
  });
}
