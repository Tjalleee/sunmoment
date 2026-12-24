// Cluster A-33 MeteoSwiss (30 November 2026): the v3 flag 64 of
// weer/icon_ch.py (ICON-CH1/CH2 in the Alps) and MeteoSwiss's credit,
// only with kMeteoSwissWeather (internal notes).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/knmi_nl.dart' show KnmiUse;
import 'package:sunmoment/data/world_weather.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/today.dart' show weerBronFor, weerKortFor;

void main() {
  const alps = FineSource.iconD2 | FineSource.iconEu | FineSource.meteoSwiss;

  setUp(() => fineWeatherEnabled = true);
  tearDown(() {
    fineWeatherEnabled = kFineWeather;
    meteoSwissWeatherEnabled = kMeteoSwissWeather;
    useLanguage(AppLanguage.nl);
  });

  test('the flag as weer/fine_tiles.py writes it (SRC_CH = 64)', () {
    expect(FineSource.meteoSwiss, 64);
    // No other flag uses it.
    for (final f in [
      FineSource.iconGlobal, FineSource.iconEu, FineSource.iconD2,
      FineSource.knmi, FineSource.ecmwfIfs, FineSource.noaaHrrr,
      FineSource.dmiDini,
    ]) {
      expect(f & FineSource.meteoSwiss, 0);
    }
  });

  test('off: MeteoSwiss is not named, as in every older version', () {
    meteoSwissWeatherEnabled = false;
    expect(weatherServicesOf(alps), ['DWD']);
    expect(weerKortFor(KnmiUse.none, alps), S.weerKort);
    expect(weerBronFor(KnmiUse.none, alps, noPanels: false), S.weerdataKort);
  });

  test('on: named where its data is, with its credit', () {
    meteoSwissWeatherEnabled = true;
    useLanguage(AppLanguage.nl);
    expect(weatherServicesOf(alps), ['DWD', 'MeteoSwiss']);
    expect(weatherServicesOf(FineSource.iconD2), ['DWD']);
    expect(weerKortFor(KnmiUse.none, alps), 'Weer: DWD, MeteoSwiss');
    expect(weerBronFor(KnmiUse.none, alps, noPanels: false),
        '${S.weerdataKort}\n\n${S.meteoSwissBron}');
    expect(
        weerBronFor(KnmiUse.none, alps | FineSource.dmiDini, noPanels: true),
        '${S.weerdataKortZonder}\n\n${S.dmiBron}\n\n${S.meteoSwissBron}');
    final src = WorldTileSource(
        baseUrl: 'https://weer.example.dev',
        store: WorldPackStore.memory(),
        fineStore: WorldPackStore.memory())
      ..lastFineSource = alps;
    expect(src.attribution,
        'Deutscher Wetterdienst (DWD), ICON; MeteoSwiss, ICON-CH');
  });

  test('every language: the name MeteoSwiss asks for, the licence, changed',
      () {
    for (final l in AppLanguage.values) {
      final name = switch (l) {
        AppLanguage.de => 'MeteoSchweiz',
        AppLanguage.fr => 'MétéoSuisse',
        AppLanguage.it => 'MeteoSvizzera',
        _ => 'MeteoSwiss',
      };
      final s = Strings.of(l).meteoSwissBron;
      expect(s, allOf(contains(name), contains('ICON-CH'), contains('CC BY 4.0')),
          reason: l.name);
      expect(s, isNot(equals(Strings.of(l).dmiBron)), reason: l.name);
    }
  });

  for (final on in [false, true]) {
    testWidgets('"Privacy en bronnen": the credit only when on ($on)',
        (t) async {
      meteoSwissWeatherEnabled = on;
      useLanguage(AppLanguage.nl);
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl', 'NL')],
        locale: const Locale('nl', 'NL'),
        home: const PrivacyScreen(languageCode: 'nl'),
      ));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('bron_meteoswiss')),
          on ? findsOneWidget : findsNothing);
      expect(find.byKey(const ValueKey('bron_ecmwf')), findsOneWidget);
    });
  }
}
