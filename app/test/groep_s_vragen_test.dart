// The question cards on Today: a box ticked by mistake and ticked back
// changes nothing, and an answer the phone cannot store is said.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_s_vragen_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart' show SpecialWindow;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/ui/away_sheet.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/special_window_sheet.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';

import 'helpers_settings.dart';

class _FullStore extends InMemorySharedPreferencesStore {
  _FullStore() : super.empty();
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

/// A phone that cannot store anything.
void _full() {
  SharedPreferences.resetStatic();
  SharedPreferencesStorePlatform.instance = _FullStore();
  addTearDown(SharedPreferences.resetStatic);
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      home: home,
    );

Future<void> _card(WidgetTester t, TodayAsk ask, Settings s) async {
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(Scaffold(
      body: SingleChildScrollView(child: askCard(ask, s, () {})))));
  await t.pumpAndSettle();
}

Future<void> _settings(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(SettingsScreen(settings: s)));
  await t.pumpAndSettle();
  await openSettingsGroups(t);
  await t.pumpAndSettle();
}

Future<void> _tap(WidgetTester t, String k) async {
  await t.tap(find.byKey(ValueKey(k)));
  await t.pumpAndSettle();
}

Settings _home() => Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      panels: 10,
      applianceIds: {'wasmachine', 'vaatwasser'},
      openAsks: {Settings.askAppliances, Settings.askHome},
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });

  testWidgets('car, boiler and heat pump come back as they were', (t) async {
    final s = _home()
      ..evPhases = 3
      ..evHome = EvHome.weekend
      ..boiler = BoilerKind.electric
      ..boilerKw = 2.4
      ..boilerHours = 3
      ..heatPumpKw = 5.5;
    await _card(t, TodayAsk.appliances, s);
    for (final k in ['vraag_auto', 'vraag_boiler', 'vraag_warmtepomp']) {
      await _tap(t, k);
    }
    expect(s.evPhases, 0);
    expect(s.boiler, BoilerKind.none);
    expect(s.boilerKw, isNull);
    expect(s.heatPumpKw, isNull);
    expect(s.heatPumpNone, isTrue);
    for (final k in ['vraag_auto', 'vraag_boiler', 'vraag_warmtepomp']) {
      await _tap(t, k);
    }
    expect(s.evPhases, 3);
    expect(s.evHome, EvHome.weekend);
    expect(s.boiler, BoilerKind.electric);
    expect(s.boilerKw, 2.4);
    expect(s.boilerHours, 3);
    expect(s.heatPumpKw, 5.5);
    expect(s.heatPumpNone, isFalse);
  });

  testWidgets('a heat-pump boiler is not wiped by the electric box',
      (t) async {
    final s = _home()
      ..boiler = BoilerKind.heatPump
      ..boilerKw = 0.6;
    await _card(t, TodayAsk.appliances, s);
    await _tap(t, 'vraag_boiler');
    expect(s.boiler, BoilerKind.electric);
    expect(s.boilerKw, isNull, reason: '0.6 kW was the heat pump\'s');
    await _tap(t, 'vraag_boiler');
    expect(s.boiler, BoilerKind.heatPump);
    expect(s.boilerKw, 0.6);
  });

  testWidgets('the days come back after a tap on "Ja" by mistake',
      (t) async {
    const h = Settings.homeAllDay;
    final week = [h, 17, h, 15, h, h, h];
    final s = _home()..weekHome = [...week];
    await _card(t, TodayAsk.home, s);
    await t.tap(find.widgetWithText(ChoiceChip, S.ja));
    await t.pumpAndSettle();
    expect(s.weekHome, isNull);
    await _tap(t, 'thuis_wisselt');
    expect(s.weekHome, week);
  });

  testWidgets('an answer that cannot be stored is said', (t) async {
    _full();
    final s = _home();
    await _card(t, TodayAsk.appliances, s);
    await _tap(t, 'vraag_auto');
    expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await _card(t, TodayAsk.home, _home());
    await t.tap(find.text(S.nee));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
  });

  testWidgets('days away that cannot be stored are said', (t) async {
    _full();
    final s = _home();
    await t.pumpWidget(_app(Scaffold(
        body: Builder(
            builder: (c) => TextButton(
                onPressed: () => pickAway(c, s), child: const Text('go'))))));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await _tap(t, 'weg_7');
    expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
    expect(s.awayUntil, isNotNull);
  });

  testWidgets('special hours and "Weer aan" that cannot be stored are said',
      (t) async {
    _full();
    final now = placeNow();
    final s = _home()
      ..specialWindow = SpecialWindow(
          day: DateTime.utc(now.year, now.month, now.day),
          fromMin: 600,
          toMin: 720,
          avoid: false);
    await t.pumpWidget(_app(Scaffold(
        body: Builder(
            builder: (c) => TextButton(
                onPressed: () => pickSpecialWindow(c, s),
                child: const Text('go'))))));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    await _tap(t, 'speciaal_weg');
    expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(MeldingHulpScreen(settings: s)));
    await t.pump(const Duration(milliseconds: 100));
    t
        .widget<NotificationCheckCard>(
            find.byType(NotificationCheckCard, skipOffstage: false).first)
        .onResume!();
    await t.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('bewaren_mislukt')), findsOneWidget);
    // The diagnostics wait a while for a phone that does not answer.
    await t.pump(const Duration(seconds: 30));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 30));
  });

  testWidgets('what was answered in Settings is not asked again on Today',
      (t) async {
    final s = _home()
      ..openAsks = {
        Settings.askBattery,
        Settings.askBigUsers,
        Settings.askHome,
      };
    await t.pumpWidget(const SizedBox());
    await _settings(t, s);
    Future<void> tapIn(Finder key, String text) async {
      final f = find.descendant(of: key, matching: find.text(text));
      await t.ensureVisible(f.first);
      await t.pump();
      await t.tap(f.first);
      await t.pumpAndSettle();
    }

    await tapIn(find.byKey(const ValueKey('groep4')), S.autoGeen);
    await tapIn(find.byType(BatteryChips), S.batterijThuis);
    await tapIn(find.byType(BatteryChips), S.batterijNee);
    await tapIn(find.byType(SomeoneHomeField), S.nee);
    expect(s.battery, BatteryKind.none);
    expect(s.openAsks, isEmpty);
    await t.pump(const Duration(seconds: 15));
  });

  testWidgets('a charging limit from before a move keeps its chip',
      (t) async {
    final s = _home()
      ..evPhases = 1
      ..evMaxAmps = 40;
    expect(s.country, Country.nl);
    await _settings(t, s);
    // The first of two: the lowest current can be the highest one too (a
    // charger whose current cannot be changed).
    final chip = find.widgetWithText(ChoiceChip, '40\u00A0A').first;
    expect(t.widget<ChoiceChip>(chip).selected, isTrue);
  });
}
