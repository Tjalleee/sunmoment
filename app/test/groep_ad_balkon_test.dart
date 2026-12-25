// The balcony trial: one to four panels, and "Ik heb deze set" that takes
// the trial over as the household's own panels.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/balcony_trial.dart';
import 'package:sunmoment/ui/settings_screen.dart';

Settings _none() => Settings(
    country: Country.de,
    placeName: 'Berlin',
    lat: 52.5,
    lon: 13.4,
    hasPanels: false);

Widget _app(Widget home, {double textScale = 1}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values)
          Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!),
      home: home,
    );

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });

  test('one panel gives about half of two', () {
    double year(int n) => typicalYearKwh(
        balconySystem(
            watts: 800, azimuthDeg: 180, tiltDeg: 90, panels: n),
        52.5,
        13.4);
    expect(year(1) / year(2), closeTo(0.5, 0.05));
    expect(year(4), greaterThan(year(2)));
  });

  testWidgets('"Ik heb deze set" stores the trial as the own panels',
      (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final old = replanAfterSettings;
    var replans = 0;
    replanAfterSettings = () async => replans++;
    addTearDown(() => replanAfterSettings = old);
    final s = _none();
    final heard = settingsReplanned.value;
    await t.pumpWidget(_app(Builder(
        builder: (context) => Scaffold(
            body: TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                        builder: (_) => BalconyTrialScreen(settings: s))),
                child: const Text('open'))))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await _tap(t, 'balkon_panelen_3');
    await _tap(t, 'balkon_richting_2');
    await _tap(t, 'balkon_schuin');
    // "Annuleren" leaves everything as it was.
    await _tap(t, 'balkon_overnemen');
    await t.tap(find.text(S.annuleren));
    await t.pumpAndSettle();
    expect(s.hasPanels, isFalse);
    await _tap(t, 'balkon_overnemen');
    await _tap(t, 'plan_verandert_ja');
    expect(find.byType(BalconyTrialScreen), findsNothing);
    expect(find.byKey(const ValueKey('balkon_overgenomen')), findsOneWidget);
    expect(replans, 1);
    expect(settingsReplanned.value, heard + 1);
    final stored = (await Settings.load())!;
    expect(stored.hasPanels, isTrue);
    expect(stored.plugInSolar, isTrue);
    expect(stored.panels, 3);
    expect(stored.plugInWatts, 800);
    expect(stored.azimuthDeg, 90);
    expect(stored.tiltDeg, balconyTiltedTilt);
  });

  testWidgets('with panels already: no button', (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(BalconyTrialScreen(
        settings: Settings(placeName: 'Berlin', lat: 52.5, lon: 13.4))));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('balkon_overnemen')), findsNothing);
  });

  testWidgets('every language fits 320 dp with large text', (t) async {
    t.view.physicalSize = const Size(320, 6000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(() => useLanguage(AppLanguage.nl));
    for (final l in AppLanguage.values) {
      useLanguage(l);
      await t.pumpWidget(_app(BalconyTrialScreen(key: UniqueKey(), settings: _none()),
          textScale: 2));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: l.name);
      expect(find.byKey(const ValueKey('balkon_overnemen')), findsOneWidget);
    }
  });
}
