// Review 5, build agent r5-a: the card when the trial starts (§2.3), the
// heat pump with the car and the boiler (§6.3), the evening switch with
// quiet hours (§2.7).
import 'helpers_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/top10_cards.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: Scaffold(body: SingleChildScrollView(child: home)),
    );

void _freshPrefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  testWidgets('§2.3 one calm card when the trial started; closed for good',
      (t) async {
    _freshPrefs({Access.trialStartedNoticeKey: '2026-12-01'});
    await t.pumpWidget(_app(const OneNoticeCard()));
    await _settle(t);
    expect(find.byKey(const ValueKey('proef_begonnen')), findsOneWidget);
    expect(find.text(S.proefBegonnenTekst(21, 3, S.instellingen)), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('proef_begonnen_ok')));
    await _settle(t);
    expect(find.byKey(const ValueKey('proef_begonnen')), findsNothing);
    expect(await Access.trialStartedNoticeDue(), isNull);
  });

  testWidgets('§6.3 the heat pump under the car: "Weet ik niet" first',
      (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    _freshPrefs();
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: SettingsScreen(settings: s)));
    await t.pumpAndSettle();
    expect(find.text(S.autoBoilerWarmtepompTitel), findsOneWidget);
    await openPart(t, 'groep4');
    await t.pumpAndSettle();
    final unknown = find.byKey(const ValueKey('warmtepomp_weet_niet'));
    await t.ensureVisible(unknown);
    expect(t.widget<ChoiceChip>(unknown).selected, isTrue);
    // LAUNCH-FLAGS: with the new look the order is "Ja · Nee · Weet ik
    // niet" (backlog-ui §4, A3); "Weet ik niet" is still the start.
    await t.ensureVisible(find.byKey(const ValueKey('warmtepomp_nee')));
    await t.tap(find.byKey(const ValueKey('warmtepomp_nee')));
    await t.pumpAndSettle();
    expect(s.heatPumpNone, isTrue);
    expect(s.heatPumpKw, isNull);
    await t.tap(find.byKey(const ValueKey('warmtepomp_ja')));
    await t.pumpAndSettle();
    expect(s.heatPumpKw, 1.0);
    expect(s.heatPumpNone, isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('§2.7 the evening switch says what quiet hours do',
      (t) async {
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    _freshPrefs();
    final s = Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        hasPanels: false,
        quietHours: true,
        // Kernflow B4: the evening before, the one message's choice.
        eveningNotification: true,
        morningNotification: false,
        contract: const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(23 * 60, 7 * 60)]));
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: SettingsScreen(settings: s)));
    await t.pumpAndSettle();
    await openPart(t, 'groep5');
    await t.pumpAndSettle();
    expect(find.text(S.avondNachtStil(clockHour(22), clockHour(7))),
        findsOneWidget);
  });
}
