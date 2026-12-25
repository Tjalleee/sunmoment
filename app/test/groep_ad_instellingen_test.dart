// Helps in Settings: the house's usual use from two meter readings, and
// the time of the morning message from when the user starts something.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/night_meter.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/usual_start.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/detail_number_field.dart';
import 'package:sunmoment/ui/night_meter_dialog.dart';
import 'package:sunmoment/ui/settings/notifications_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'helpers_settings.dart';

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

/// Taps at 9:40 on the town's clock on the ten days before 1 July, each
/// day also a later one.
SunLog _log(TapVia via) => SunLog([
      for (var d = 20; d < 30; d++) ...[
        '2026-06-$d|vaatwasser',
        '2026-06-$d|wasmachine',
      ]
    ], null, null, null, null, null, {
      for (var d = 20; d < 30; d++) ...{
        '2026-06-$d|vaatwasser':
            '${via.name} ${DateTime.utc(2026, 6, d, 7, 40).toIso8601String()}',
        '2026-06-$d|wasmachine':
            '${via.name} ${DateTime.utc(2026, 6, d, 11).toIso8601String()}',
      }
    });

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() => usePlaceZone(null));

  test('two readings give the watts; an impossible night gives none', () {
    int? w(double a, double b, double h) =>
        wattsBetweenReadings(a, b, h, min: 50, max: 2000);
    expect(w(1234.5, 1236.1, 8), 200);
    expect(w(1236.1, 1234.5, 8), isNull);
    expect(w(1234.5, 1234.5, 8), isNull);
    expect(w(1234.5, 1236.1, 0), isNull);
    expect(w(1234, 1334, 8), isNull);
  });

  test('the usual start: the first tap of the day, only taps in the app',
      () {
    final now = DateTime.utc(2026, 7, 1, 10);
    expect(usualStartMinutes(_log(TapVia.app).appTaps, now), 9 * 60 + 40);
    expect(usualStartMinutes(_log(TapVia.melding).appTaps, now), isNull);
    // Seven days are not a habit yet.
    expect(
        usualStartMinutes([
          for (var d = 20; d < 27; d++) DateTime.utc(2026, 6, d, 7, 40)
        ], now),
        isNull);
    // Long ago does not count.
    expect(
        usualStartMinutes(
            _log(TapVia.app).appTaps, DateTime.utc(2026, 9, 20)),
        isNull);
  });

  test('a time is offered only when it differs, before the start', () {
    expect(betterMorningTime(9 * 60 + 40, 7 * 60 + 30), 9 * 60 + 15);
    expect(betterMorningTime(9 * 60 + 40, 9 * 60), isNull);
    expect(betterMorningTime(18 * 60, 7 * 60 + 30), isNull);
    expect(betterMorningTime(null, 7 * 60 + 30), isNull);
  });

  testWidgets('the tip puts the message at the offered time', (t) async {
    await t.runAsync(_log(TapVia.app).save);
    int? picked;
    await withClock(Clock.fixed(DateTime.utc(2026, 7, 1, 10)), () async {
      await t.pumpWidget(_app(Scaffold(
          body: UsualStartTip(now: 7 * 60 + 30, onPick: (m) => picked = m))));
      for (var i = 0; i < 4; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump();
      }
    });
    expect(find.textContaining('rond 09:45'), findsOneWidget);
    await t.tap(find.text('Zet de melding op 09:15'));
    expect(picked, 9 * 60 + 15);
  });

  testWidgets('in Settings one tap moves the message', (t) async {
    t.view.physicalSize = const Size(500, 9000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(_log(TapVia.app).save);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..morningNotification = true
      ..notifyWhen = NotifyWhen.morning
      ..notifyHour = 7
      ..notifyMinute = 30;
    await withClock(Clock.fixed(DateTime.utc(2026, 7, 1, 10)), () async {
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openPart(t, 'groep5');
      await t.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump();
      }
      await t.tap(find.byKey(const ValueKey('meldtijd_zet')));
      await t.pumpAndSettle();
      expect((s.notifyHour, s.notifyMinute), (9, 15));
      // Done: nothing left to offer.
      expect(find.byKey(const ValueKey('meldtijd_zet')), findsNothing);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    });
  });

  testWidgets('the readings fill in "Je huis gebruikt altijd ongeveer"',
      (t) async {
    t.view.physicalSize = const Size(500, 9000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await t.pumpWidget(_app(
        SettingsScreen(settings: s, openAt: SettingsSpot.panelDetails)));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('nacht_meten')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('nacht_avond')), '1234,5');
    // Half typed is not wrong yet.
    await t.enterText(find.byKey(const ValueKey('nacht_ochtend')), '12');
    await t.pump();
    expect(find.text(S.nachtKanNiet), findsNothing);
    await t.enterText(find.byKey(const ValueKey('nacht_ochtend')), '1230');
    await t.pump();
    expect(find.text(S.nachtKanNiet), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('nacht_ochtend')), '1236,9');
    await t.pump();
    expect(find.text(S.nachtUitkomst(S.watt(300))), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('nacht_opslaan')));
    await t.pumpAndSettle();
    expect(s.baseLoadW, 300);
    expect(find.widgetWithText(TextField, '300'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('not with a home battery: the meter stands still at night',
      (t) async {
    t.view.physicalSize = const Size(500, 9000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..battery = BatteryKind.home;
    await t.pumpWidget(_app(
        SettingsScreen(settings: s, openAt: SettingsSpot.panelDetails)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('nacht_meten')), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('the dialog fits 320 dp with large text in every language',
      (t) async {
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(() => useLanguage(AppLanguage.nl));
    for (final l in AppLanguage.values) {
      useLanguage(l);
      await t.pumpWidget(_app(NightMeterDialog(key: UniqueKey()),
          textScale: 2));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull, reason: l.name);
    }
  });

  testWidgets('a number field is not red while the number is being typed',
      (t) async {
    double? value;
    await t.pumpWidget(_app(Scaffold(
        body: DetailNumberField(
            label: 'x',
            helper: '',
            suffix: 'W',
            value: null,
            min: 50,
            max: 2000,
            whole: true,
            onChanged: (v) => value = v))));
    final error = find.text(S.detailBereik('50', '2000', 'W'));
    await t.showKeyboard(find.byType(TextField));
    await t.enterText(find.byType(TextField), '3');
    await t.pumpAndSettle();
    expect(error, findsNothing);
    expect(value, isNull);
    // Too much cannot become right: said at once.
    await t.enterText(find.byType(TextField), '3000');
    await t.pumpAndSettle();
    expect(error, findsOneWidget);
    // Left with too little: said.
    await t.enterText(find.byType(TextField), '30');
    await t.pumpAndSettle();
    expect(error, findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    expect(error, findsOneWidget);
    await t.enterText(find.byType(TextField), '300');
    await t.pumpAndSettle();
    expect(error, findsNothing);
    expect(value, 300);
  });
}
