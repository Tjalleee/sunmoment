// Audit of 9 December 2026, error 3 (internal notes
// §1, §3): where exporting pays more than the price, "the time does not
// matter" is only honest when all generation is sold (gross: Hong Kong,
// Taiwan, Israel's old scheme). Where only what is left over is paid (net:
// Qatar, the 44 c in Queensland and South Australia), each kWh used in the
// sun misses the feed-in: Today says to run the appliances when the sun is
// off the panels, after sunset. Unknown (Malta, Macau, Germany's old EEG
// payment): the sentence as before.
//
//   cd app && TZ=UTC flutter test test/bruto_netto_vandaag_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/regelboek.dart' show ExportBasis;
import 'package:sunmoment/core/solar_position.dart' show sunDownAfter;
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

Settings _world(String cc, String town, double lat, double lon, String tz,
        {String? adm, bool legacy = false}) =>
    Settings(
        country: Country.world,
        placeName: town,
        lat: lat,
        lon: lon,
        placeCc: cc,
        placeAdm: adm,
        placeTz: tz,
        hasPanels: true,
        panels: 10,
        legacyNetting: legacy,
        applianceIds: {'wasmachine'});

Settings _hk() => _world('HK', 'Hong Kong', 22.3, 114.2, 'Asia/Hong_Kong');
Settings _doha() => _world('QA', 'Doha', 25.3, 51.5, 'Asia/Qatar');
Settings _malta() => _world('MT', 'Valletta', 35.9, 14.5, 'Europe/Malta');

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  group('the rule book', () {
    test('gross, net and per month where a source says it', () {
      expect(_hk().exportBasis, ExportBasis.gross);
      expect(_world('TW', 'Taipei', 25.0, 121.5, 'Asia/Taipei').exportBasis,
          ExportBasis.gross);
      expect(_world('UA', 'Kyiv', 50.4, 30.5, 'Europe/Kyiv').exportBasis,
          ExportBasis.monthlyNet);
      expect(_doha().exportBasis, ExportBasis.net);
      expect(
          _world('IL', 'Haifa', 32.8, 35.0, 'Asia/Jerusalem', legacy: true)
              .exportBasis,
          ExportBasis.gross);
      for (final adm in ['AU-QLD', 'AU-SA']) {
        expect(
            _world('AU', 'X', -27.5, 153.0, 'Australia/Brisbane',
                    adm: adm, legacy: true)
                .exportBasis,
            ExportBasis.net,
            reason: adm);
      }
    });

    test('unknown stays unknown: Malta, Macau, Germany', () {
      expect(_malta().exportBasis, isNull);
      expect(_world('MO', 'Macau', 22.2, 113.5, 'Asia/Macau').exportBasis,
          isNull);
      expect(
          Settings(
                  country: Country.de,
                  placeName: 'Berlin',
                  lat: 52.5,
                  lon: 13.4,
                  legacyNetting: true)
              .exportBasis,
          isNull);
    });

    test('Australia without the old scheme: no basis', () {
      expect(
          _world('AU', 'Brisbane', -27.5, 153.0, 'Australia/Brisbane',
                  adm: 'AU-QLD')
              .exportBasis,
          isNull);
    });

    test('sunset in Doha in December lies in the late afternoon', () {
      usePlaceZone('Asia/Qatar');
      addTearDown(() => usePlaceZone(null));
      final down = sunDownAfter(
          placeDateUtc(2026, 12, 10, 12), 25.3, 51.5)!;
      final local = placeFields(down);
      expect(local.hour, 16);
      expect(local.minute, inInclusiveRange(30, 59));
    });
  });

  group('what Today shows with one price', () {
    setUp(() {
      useLanguage(AppLanguage.nl);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });
    tearDown(() => usePlaceZone(null));

    Future<String> line(WidgetTester t, Settings s, String zone) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
      final now = roofToday(zone);
      await t.pumpWidget(_app(TodayScreen(
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(now.year, now.month, now.day),
            cloudFactorPerDay: List.filled(5, 1.0)),
      )));
      await _settle(t);
      final f = find.descendant(
          of: find.byKey(const ValueKey('zelf_gebruik_geen_winst')),
          matching: find.byType(Text));
      expect(f, findsOneWidget);
      return t.widget<Text>(f).data!;
    }

    testWidgets(
        'gross (Hong Kong): all is sold, the time does not matter',
        (t) => atRoofTime(9, 0, () async {
              expect(await line(t, _hk(), 'Asia/Hong_Kong'),
                  S.zonAllesVerkocht);
            }, zone: 'Asia/Hong_Kong'));

    testWidgets(
        'net (Qatar): better when the sun is off the panels, with a time',
        (t) => atRoofTime(9, 0, () async {
              final text = await line(t, _doha(), 'Asia/Qatar');
              expect(text, startsWith(S.zonNettoLiever().split(',').first));
              expect(text, isNot(S.zelfGebruikGeenWinst));
              expect(RegExp(r'rond \d\d:\d\d').hasMatch(text), isTrue,
                  reason: text);
            }, zone: 'Asia/Qatar'));

    testWidgets('unknown (Malta): the sentence as before',
        (t) => atRoofTime(9, 0, () async {
              expect(await line(t, _malta(), 'Europe/Malta'),
                  S.zelfGebruikGeenWinst);
            }, zone: 'Europe/Malta'));
  });
}
