// Cycle 3, group T (future & resilience, angles 191–200):
// internal notes.
import 'dart:convert';

import 'dart:io' as export_io;
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/rule_revocations.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/today_controller.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _nov3 = DateTime(2026, 11, 3); // a Tuesday

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _today(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: [
      for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
    ],
    locale:
        Locale(appLanguage.value.languageCode, appLanguage.value.countryCode),
    home: TodayScreen(
      key: UniqueKey(),
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(_nov3.year, _nov3.month, _nov3.day)),
    ),
  ));
  await _settle(t);
}

void main() {
  if (!export_io.File('tool/noodrem.py').existsSync()) {
    test('skipped in the open export',
        () => markTestSkipped('needs tool/noodrem.py, which is not in the open export'));
    return;
  }
  group('191: the price files are gone (CDN down, pipeline stopped)', () {
    // Today's day-ahead prices are published the day before. When they
    // are missing on Today it is an outage or no internet, not "they come
    // in the afternoon or evening": that line (about tomorrow's) made a
    // user wait all day, for a week, for prices that would not come.
    testWidgets('Today says today\'s prices are not in, not when tomorrow\'s come',
        (t) async {
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 11, 3, 9, 40))), () async {
        await _today(
            t,
            Settings(
                country: Country.dk,
                placeName: 'København',
                lat: 55.7,
                lon: 12.6,
                hasPanels: false,
                contract: const Contract(kind: ContractKind.dynamic),
                timerMaxAheadHours: 24,
                timersConfirmed: true)
              ..dynamicContract = true);
        final line = find.byKey(const ValueKey('uurprijzen_nog_niet'));
        expect(line, findsOneWidget);
        expect((t.widget(line) as Text).data, S.uurprijzenVandaagNiet);
        expect(find.text(S.uurprijzenNogNiet), findsNothing);
        // Review 8.16.1: and a way to try again.
        final retry = find.byKey(const ValueKey('uurprijzen_opnieuw'));
        expect(retry, findsOneWidget);
        expect(find.text(S.opnieuw), findsWidgets);
        await t.tap(retry);
        await _settle(t);
        expect(find.byKey(const ValueKey('uurprijzen_nog_niet')),
            findsOneWidget);
        expect(t.takeException(), isNull);
      });
    });

    test('review 8.3.1: recompute asks no price file again', () async {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({});
      final before = priceFilesUrl;
      final beforeClient = priceHttpClient;
      addTearDown(() {
        priceFilesUrl = before;
        priceHttpClient = beforeClient;
      });
      priceFilesUrl = 'https://example.test';
      var asked = 0;
      priceHttpClient = () => MockClient((req) async {
            if (req.url.path.contains('/prijs/')) asked++;
            return http.Response('', 503);
          });
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2026, 11, 3, 9, 40))), () async {
        final c = TodayController(
            settings: Settings(
                country: Country.dk,
                placeName: 'København',
                lat: 55.7,
                lon: 12.6,
                hasPanels: false,
                contract: const Contract(kind: ContractKind.dynamic),
                timersConfirmed: true)
              ..dynamicContract = true,
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(2026, 11, 3)));
        c.start();
        await c.future;
        final first = asked;
        expect(first, greaterThan(0));
        c.recompute();
        await c.future;
        expect(asked, first);
        c.dispose();
      });
    });

    test('the new line exists in every language, and says nothing about tomorrow',
        () {
      final before = appLanguage.value;
      addTearDown(() => useLanguage(before));
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.uurprijzenVandaagNiet.trim(), isNotEmpty, reason: '$l');
        expect(S.uurprijzenVandaagNiet, isNot(S.uurprijzenNogNiet),
            reason: '$l');
      }
    });
  });

  group('197: the emergency brake file from app/tool/noodrem.py', () {
    // Made with the tool (RFC 8032 test key 1, seq 7, plug-nl); the same
    // bytes are in app/tool/noodrem_test.py. The app must accept exactly
    // what the tool signs, or the brake fails when it is needed.
    const pub = '11qYAYKxCrfVS/7TyWQHOg7hcvPapiMlrwIaaPcHURo=';
    const file =
        '{"payload":"eyJzZXEiOjcsInJldm9rZWQiOlsicGx1Zy1ubCJdfQ==",'
        '"sig":"rUayN87AHyyOk06WecqsuJEKeZ13ivvdyr+mdbSOkPJmNiKI/9abb85T3+'
        'hodw+A4iZMbggzXNsnZrsZxA01Ag=="}';

    test('the app verifies the tool\'s signature', () async {
      final j = jsonDecode(file) as Map<String, dynamic>;
      final got = await verifyRevocations(
          j['payload'] as String, j['sig'] as String, pub);
      expect(got, isNotNull);
      expect(got!.seq, 7);
      expect(got.ids, {'plug-nl'});
    });

    test('a changed payload is refused', () async {
      final j = jsonDecode(file) as Map<String, dynamic>;
      final other = base64.encode(utf8.encode('{"seq":8,"revoked":["plug-nl"]}'));
      expect(await verifyRevocations(other, j['sig'] as String, pub), isNull);
    });
  });
}
