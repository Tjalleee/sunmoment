import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/diagnostics.dart';
import 'package:sunmoment/feedback/error_log.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('foutlogboek', () {
    test('haalt adressen, cijfers en regeleinden weg, hooguit 80 tekens', () {
      final line = errorLine(
        'fetch',
        Exception('Failed for https://api.example.org/x?lat=52.0907&lon=5.12 '
            'household 1a2b3c4d slot 7\nmore ${'x' * 200}'),
        DateTime.utc(2026, 10, 27, 5, 31, 42),
      );
      expect(line, startsWith('2026-10-27T05:31Z fetch _Exception: '));
      final msg = line.substring(line.indexOf(': ') + 2);
      expect(msg, isNot(contains('http')));
      expect(msg, isNot(contains('52')));
      expect(msg, isNot(contains('5.12')));
      expect(msg, isNot(contains('\n')));
      expect(msg.length, lessThanOrEqualTo(80));
      expect(msg, contains('<url>'));
    });

    test('bewaart alleen de laatste 30, en gooit nooit', () async {
      for (var i = 0; i < 33; i++) {
        await logError('w$i', StateError('fout $i'));
      }
      final all = await recentErrors();
      expect(errorLogSize, 30);
      expect(all, hasLength(30));
      expect(all.first, contains(' w3 StateError'));
      expect(all.last, contains(' w32 StateError'));
    });

    // Review 6, §21.8 (round 3).
    test('telt per plek, met de laatste datum en zonder tekst', () async {
      expect(await errorCounts(), isEmpty);
      expect(errorCountsLine(const {}), '-');
      await logErrorLine('2026-11-01T05:00Z bg.prices SocketException');
      await logErrorLine('2026-11-02T05:00Z fetch TimeoutException');
      // More than the log keeps: the count goes on.
      for (var i = 0; i < 40; i++) {
        await logError('bg.prices', StateError('lat 52.09 geheim'));
      }
      final counts = await errorCounts();
      expect(counts.keys.toList(), ['bg.prices', 'fetch']);
      expect(counts['bg.prices']!.n, 41);
      expect(counts['fetch'], (n: 1, last: '2026-11-02'));
      expect(counts['bg.prices']!.last, matches(RegExp(r'^\d{4}-\d\d-\d\d$')));
      final raw = await SharedPreferencesAsync().getString(errorCountsKey);
      expect(raw, isNot(contains('geheim')));
      expect(raw, isNot(contains('StateError')));
      expect(errorCountsLine(counts), startsWith('bg.prices 41× ('));
      expect(errorCountsLine(counts), endsWith('fetch 1× (2026-11-02)'));
    });

    test('kapotte telling: leeg, en de volgende fout telt opnieuw', () async {
      await SharedPreferencesAsync().setString(errorCountsKey, '{kapot');
      expect(await errorCounts(), isEmpty);
      await logError('x', 'oeps');
      expect((await errorCounts())['x']!.n, 1);
    });

    test('kapot logboek: leeg, en de volgende fout schrijft het opnieuw',
        () async {
      await SharedPreferencesAsync().setString(errorLogKey, '{kapot');
      expect(await recentErrors(), isEmpty);
      await logError('x', 'oeps');
      expect(await recentErrors(), hasLength(1));
    });

    test('staat in de technische informatie', () {
      final d = Diagnostics(
        app: const SystemInfo(
            versionName: '1', versionCode: 1, android: '15', sdk: 35,
            device: 'd'),
        settings: null,
        notificationsAllowed: true,
        batteryUnrestricted: true,
        morningScheduled: true,
        lastForecastUtc: null,
        lastBackgroundRunUtc: null,
        recentErrors: const ['2026-10-27T05:31Z sync TimeoutException: x'],
      );
      expect(diagnosticsText(d),
          contains('recent errors: 2026-10-27T05:31Z sync TimeoutException'));
      final empty = Diagnostics(
        app: d.app,
        settings: null,
        notificationsAllowed: true,
        batteryUnrestricted: true,
        morningScheduled: true,
        lastForecastUtc: null,
        lastBackgroundRunUtc: null,
      );
      expect(diagnosticsText(empty), contains('recent errors: -'));
    });
  });

  group('kapotte gegevens worden bewaard', () {
    test('instellingen: kopie, één keer, en een regel in het foutlogboek',
        () async {
      SharedPreferences.setMockInitialValues({'settings_v1': '{"lat": 52,'});
      expect(await Settings.load(), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(Settings.corruptBackupKey), '{"lat": 52,');
      expect((await recentErrors()).single, contains('settings.parse'));

      // A second broken text does not replace the first copy.
      await prefs.setString('settings_v1', 'ook kapot');
      expect(await Settings.load(), isNull);
      expect(prefs.getString(Settings.corruptBackupKey), '{"lat": 52,');
    });

    test('goede instellingen: geen kopie', () async {
      final s = Settings(
          placeName: 'Utrecht', lat: 52.1, lon: 5.1, country: Country.nl);
      SharedPreferences.setMockInitialValues(
          {'settings_v1': jsonEncode(s.toJson())});
      expect(await Settings.load(), isNotNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(Settings.corruptBackupKey), isNull);
      expect(await recentErrors(), isEmpty);
    });

    test('logboek: kopie, leeg verder, niet terug naar de oude sleutels',
        () async {
      final p = SharedPreferencesAsync();
      await p.setString('sun_log_v2', '{"own": [kapot');
      await p.setString('sun_log_v1', jsonEncode(['2026-10-01|washer']));
      final log = await SunLog.load();
      expect(log.own, isEmpty);
      expect(await p.getString(SunLog.corruptBackupKey), '{"own": [kapot');
      expect((await recentErrors()).single, contains('sunlog.parse'));

      // The next write replaces the broken log; the copy stays.
      await log.logDone(DateTime(2026, 10, 27), 'washer');
      expect((await SunLog.load()).own, ['2026-10-27|washer']);
      expect(await p.getString(SunLog.corruptBackupKey), '{"own": [kapot');
    });

    test('logboek zonder nieuwe sleutel: de oude sleutels tellen nog',
        () async {
      final p = SharedPreferencesAsync();
      await p.setString('sun_log_v1', jsonEncode(['2026-10-01|washer']));
      expect((await SunLog.load()).own, ['2026-10-01|washer']);
      expect(await p.getString(SunLog.corruptBackupKey), isNull);
    });
  });

  tearDown(() => useLanguage(AppLanguage.nl));
}
