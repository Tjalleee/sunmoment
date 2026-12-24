// impl3-4: own appliance kWh counts its set heavy part; a step under
// "Meer details" does not confirm the guessed timer; a dryer with
// "Zelfde timer" follows the washer's "Weet ik niet".

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart' show TimerKind;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart' show TimerFields;

import 'helpers_settings.dart' show openApplianceDetails, openPart;

Future<Settings> _open(WidgetTester t, Settings s) async {
  s.washerTimerKind = TimerKind.readyIn;
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: [
      for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
    ],
    locale: const Locale('nl'),
    home: SettingsScreen(settings: s),
  ));
  await t.pumpAndSettle();
  await openPart(t, 'groep3');
  await t.pumpAndSettle();
  return s;
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  test('own appliance: heavy part of 60 min counts 60 min', () {
    expect(
        ownApplianceRunKwh(
            watt: 2000, minutes: 120, heavyAtStart: true, heavyMinutes: 60),
        closeTo(2.0, 1e-9));
    expect(ownApplianceRunKwh(watt: 2000, minutes: 120, heavyAtStart: true),
        closeTo(0.5, 1e-9));
  });

  testWidgets('step change keeps the timer question open', (t) async {
    final s = await _open(
        t,
        Settings(
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            applianceIds: {'wasmachine'},
            timersConfirmed: false));
    await openApplianceDetails(t);
    final before = s.washerTimerStepMinutes;
    final chip = find
        .widgetWithText(ChoiceChip, S.halveUren(before == 30 ? 60 : 30))
        .first;
    await t.ensureVisible(chip);
    await t.tap(chip);
    await t.pumpAndSettle();
    expect(s.washerTimerStepMinutes, isNot(before));
    expect(s.timersConfirmed, isFalse);
  });

  testWidgets('dryer with same timer follows washer unknown', (t) async {
    final s = await _open(
        t,
        Settings(
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            applianceIds: {'wasmachine', 'wasdroger'},
            timersConfirmed: false));
    s.dryerSameAsWasher = true;
    await t.pumpWidget(const SizedBox());
    await _open(t, s);
    final unknown = find.descendant(of: find.byType(TimerFields).first, matching: find.text(S.tariefWeetNiet)).first;
    await t.ensureVisible(unknown);
    await t.tap(unknown);
    await t.pumpAndSettle();
    expect(s.washerTimerKind, TimerKind.none);
    expect(s.dryerSameAsWasher, isTrue);
    expect(s.timerUnknownIds, containsAll(['wasmachine', 'wasdroger']));
  });
}
