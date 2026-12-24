// Group AP (round 7, 23 December 2026): accessibility and layout, the
// fixes found by the round-7 sweeps (extra_v7ap_grote_tekst_test.dart,
// extra_v7ap_klein_scherm_tik_test.dart, extra_v7ap_toetsenbord_test.dart)
// pinned one by one.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v7ap_toegankelijk_test.dart
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show priceStripHourTapEnabled, kPriceStripHourTap;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/adaptive.dart';
import 'package:sunmoment/ui/bar_action.dart';
import 'package:sunmoment/ui/focus_ring.dart';
import 'package:sunmoment/ui/modal_motion.dart';
import 'package:sunmoment/ui/price_strip.dart';
import 'package:sunmoment/ui/settings/grid_hours_screen.dart';
import 'package:sunmoment/ui/theme.dart';

import 'helpers_a11y_screens.dart' show a11ySettings, a11ySettle;

final _scale = ValueNotifier(1.0);
final _still = ValueNotifier(false);

Widget _app(AppLanguage l, Widget home, {bool dark = false}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(l.languageCode, l.countryCode),
      builder: (c, child) => MediaQuery(
          data: MediaQuery.of(c).copyWith(
              textScaler: TextScaler.linear(_scale.value),
              disableAnimations: _still.value),
          child: child!),
      home: home,
    );

void _small(WidgetTester t) {
  t.view.devicePixelRatio = 2.0;
  t.view.physicalSize = const Size(320, 640) * 2.0;
  addTearDown(t.view.reset);
}

/// Layout errors (an overflow) while [body] runs.
Future<List<String>> _errors(Future<void> Function() body) async {
  final out = <String>[];
  final previous = FlutterError.onError;
  FlutterError.onError = (d) => out.add(d.exceptionAsString().split('\n').first);
  try {
    await body();
  } finally {
    FlutterError.onError = previous;
  }
  return out;
}

void main() {
  tearDown(() {
    _scale.value = 1.0;
    _still.value = false;
    useLanguage(AppLanguage.nl);
  });

  group('a bar\'s button (BarAction)', () {
    Future<void> show(WidgetTester t, AppLanguage l, String label,
        VoidCallback onPressed, {bool dark = false}) async {
      useLanguage(l);
      await t.pumpWidget(_app(
          l,
          Scaffold(
              body: Builder(
                  builder: (c) => TextButton(
                      onPressed: () => ScaffoldMessenger.of(c).showSnackBar(
                          SnackBar(
                              content: Text(S.ongedaanGemaakt),
                              action: BarAction(
                                  label: label, onPressed: onPressed))),
                      child: const Text('go')))),
          dark: dark));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
    }

    testWidgets('its words wrap at 200 % and 310 % on 320 dp, in every '
        'language (Flutter\'s own ran 254 px off the edge)', (t) async {
      _small(t);
      for (final scale in [2.0, 3.1]) {
        _scale.value = scale;
        for (final l in AppLanguage.values) {
          final errors = await _errors(() async {
            await t.pumpWidget(const SizedBox());
            useLanguage(l);
            await show(t, l, S.ongedaanMaken, () {});
          });
          expect(errors, isEmpty, reason: '${l.name} at $scale: $errors');
          // The whole word on the screen.
          final r = t.getRect(find.text(S.ongedaanMaken));
          expect(r.right, lessThanOrEqualTo(320), reason: l.name);
          expect(r.left, greaterThanOrEqualTo(0), reason: l.name);
        }
      }
    });

    testWidgets('one press: the action runs once and the bar closes',
        (t) async {
      var pressed = 0;
      await show(t, AppLanguage.nl, S.ongedaanMaken, () => pressed++);
      await t.tap(find.text(S.ongedaanMaken));
      await t.tap(find.text(S.ongedaanMaken), warnIfMissed: false);
      await t.pumpAndSettle();
      expect(pressed, 1);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('the colour of Flutter\'s own, light and dark', (t) async {
      for (final dark in [false, true]) {
        await t.pumpWidget(const SizedBox());
        await show(t, AppLanguage.nl, S.ongedaanMaken, () {}, dark: dark);
        final scheme = buildTheme(dark ? Brightness.dark : Brightness.light)
            .colorScheme;
        final style = DefaultTextStyle.of(
                t.element(find.text(S.ongedaanMaken)))
            .style;
        expect(style.color, scheme.inversePrimary, reason: 'dark: $dark');
        // A button the screen reader can press.
        expect(
            t.getSemantics(find.text(S.ongedaanMaken)),
            isSemantics(
                isButton: true, hasTapAction: true, label: S.ongedaanMaken,
                isEnabled: true, hasEnabledState: true, isFocusable: true));
      }
    });
  });

  group('time and date pickers on 320 x 640', () {
    Future<List<String>> open(WidgetTester t, AppLanguage l,
        Future<Object?> Function(BuildContext c) picker) async {
      useLanguage(l);
      return _errors(() async {
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(_app(
            l,
            Scaffold(
                body: Builder(
                    builder: (c) => TextButton(
                        onPressed: () => picker(c),
                        child: const Text('go'))))));
        await t.tap(find.text('go'));
        await t.pumpAndSettle();
      });
    }

    for (final still in [false, true]) {
      testWidgets('310 % text, every language, ${still ? 'without' : 'with'} '
          'animations: "OK" stays on the screen', (t) async {
        _small(t);
        _scale.value = 3.1;
        _still.value = still;
        for (final l in AppLanguage.values) {
          final time = await open(
              t,
              l,
              (c) => showStillTimePicker(
                  context: c,
                  initialTime: const TimeOfDay(hour: 9, minute: 30),
                  helpText: S.anderMoment));
          expect(time, isEmpty, reason: 'time ${l.name}: $time');
          final ok = find.text(MaterialLocalizations.of(
                  t.element(find.byType(TimePickerDialog)))
              .okButtonLabel);
          expect(t.getRect(ok).bottom, lessThanOrEqualTo(640), reason: l.name);
          final date = await open(
              t,
              l,
              (c) => showStillDatePicker(
                  context: c,
                  initialDate: DateTime(2026, 12, 23),
                  firstDate: DateTime(2026),
                  lastDate: DateTime(2027, 12, 31),
                  helpText: S.anderMoment));
          expect(date, isEmpty, reason: 'date ${l.name}: $date');
        }
      });
    }

    testWidgets('up to 200 % the picker\'s text grows with the phone\'s',
        (t) async {
      _scale.value = 1.6;
      await open(
          t,
          AppLanguage.nl,
          (c) => showStillTimePicker(
              context: c, initialTime: const TimeOfDay(hour: 9, minute: 0)));
      expect(
          MediaQuery.textScalerOf(t.element(find.byType(TimePickerDialog)))
              .scale(10),
          closeTo(16, 0.01));
      _scale.value = 3.1;
      await open(
          t,
          AppLanguage.nl,
          (c) => showStillTimePicker(
              context: c, initialTime: const TimeOfDay(hour: 9, minute: 0)));
      expect(
          MediaQuery.textScalerOf(t.element(find.byType(TimePickerDialog)))
              .scale(10),
          closeTo(20, 0.01));
    });

    testWidgets('with large text the cheap grid hours open the dial (the '
        'fields to type in cut off "OK")', (t) async {
      _small(t);
      _scale.value = 2.0;
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      for (final l in [AppLanguage.de, AppLanguage.nl, AppLanguage.ar]) {
        useLanguage(l);
        final errors = await _errors(() async {
          await t.pumpWidget(const SizedBox());
          await t.pumpWidget(_app(l,
              GridHoursScreen(settings: a11ySettings(), save: () async {})));
          await a11ySettle(t);
          final add = find.byKey(const ValueKey('net_uren_toevoegen'));
          await t.scrollUntilVisible(add, 200,
              scrollable: find.byType(Scrollable).first);
          await t.pump();
          await t.tap(add);
          await a11ySettle(t);
        });
        expect(errors, isEmpty, reason: '${l.name}: $errors');
        final dialog = t.widget<TimePickerDialog>(find.byType(TimePickerDialog));
        expect(dialog.initialEntryMode, TimePickerEntryMode.dial);
        expect(dialog.helpText, S.goedkoopVan);
      }
    });
  });

  testWidgets('a window\'s buttons: words grow up to 200 %, then stop',
      (t) async {
    for (final (scale, expected) in [(1.5, 15.0), (2.0, 20.0), (3.1, 20.0)]) {
      _scale.value = scale;
      await t.pumpWidget(_app(
          AppLanguage.nl,
          Builder(
              builder: (c) => Column(children: [
                    dialogAction(c, label: 'Nee', onPressed: () {}),
                    dialogAction(c,
                        label: 'Ja', primary: true, onPressed: () {}),
                  ]))));
      for (final label in ['Nee', 'Ja']) {
        final text = t.widget<Text>(find.text(label));
        expect(text.textScaler!.scale(10), closeTo(expected, 0.01),
            reason: '$label at $scale');
      }
    }
  });

  group('the keyboard\'s focus ring', () {
    Future<void> pump(WidgetTester t, {bool dark = false}) =>
        t.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: dark ? ThemeMode.dark : ThemeMode.light,
          builder: (c, child) => KeyboardFocusRing(child: child!),
          home: Scaffold(
              body: Column(children: [
            const SizedBox(height: 100),
            FilledButton(
                key: const ValueKey('een'),
                onPressed: () {},
                child: const Text('Een')),
            TextButton(
                key: const ValueKey('twee'),
                onPressed: () {},
                child: const Text('Twee')),
          ])),
        ));

    KeyboardFocusRingState ring(WidgetTester t) =>
        t.state<KeyboardFocusRingState>(find.byType(KeyboardFocusRing));

    testWidgets('Tab: a ring around the focused button, following it',
        (t) async {
      await pump(t);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      await t.pump();
      // Around the button (inside its 48 dp tap area), close to it.
      void around(String key) {
        final b = t.getRect(find.byKey(ValueKey(key)));
        final r = ring(t).ringRect;
        expect(r, isNotNull, reason: key);
        expect(r!.contains(b.center), isTrue, reason: '$key: $r on $b');
        expect((r.height - b.height).abs(), lessThanOrEqualTo(12),
            reason: key);
        expect((r.width - b.width).abs(), lessThanOrEqualTo(12), reason: key);
      }

      around('een');
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      await t.pump();
      around('twee');
    });

    testWidgets('after a touch: no ring (only for keyboards and switches)',
        (t) async {
      await pump(t);
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
      await t.pump();
      expect(ring(t).ringRect, isNotNull);
      await t.tap(find.text('Twee'));
      await t.pump();
      await t.pump();
      expect(ring(t).ringRect, isNull);
    });

    test('the ring stands out from the page: 3:1 or more, light and dark',
        () {
      for (final b in Brightness.values) {
        final scheme = buildTheme(b).colorScheme;
        for (final bg in [scheme.surface, scheme.surfaceContainerLow]) {
          final l1 = scheme.primary.computeLuminance();
          final l2 = bg.computeLuminance();
          final ratio = (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05);
          expect(ratio, greaterThanOrEqualTo(3), reason: '$b $bg');
        }
      }
    });
  });

  group('the price strip with a keyboard', () {
    List<PriceHour> hours() {
      final start = DateTime.utc(2026, 11, 8, 23);
      return [
        for (var i = 0; i < 24; i++)
          PriceHour(
              startUtc: start.add(Duration(hours: i)),
              endUtc: start.add(Duration(hours: i + 1)),
              mean: i * 5.0,
              rank: i < 6 ? PriceRank.cheap : PriceRank.normal),
      ];
    }

    setUp(() {
      usePlaceZone('Europe/Amsterdam');
      priceStripHourTapEnabled = true;
    });
    tearDown(() {
      usePlaceZone(null);
      priceStripHourTapEnabled = kPriceStripHourTap;
    });

    for (final l in [AppLanguage.nl, AppLanguage.he]) {
      testWidgets('${l.name}: Tab reaches it, the arrow in reading '
          'direction steps to a later hour, Escape hides it', (t) async {
        useLanguage(l);
        await t.pumpWidget(_app(
            l,
            Scaffold(
                body: PriceStrip(
                    settings: Settings(
                        country: Country.de,
                        placeName: 'Berlin',
                        lat: 52.5,
                        lon: 13.4,
                        hasPanels: false,
                        contract: const Contract(kind: ContractKind.dynamic),
                        dynamicContract: true),
                    hours: hours(),
                    isToday: false,
                    onFormulaChanged: () {}))));
        final strip = find.byKey(const ValueKey('stroomkaart_toets'));
        var reached = false;
        for (var k = 0; k < 10 && !reached; k++) {
          await t.sendKeyEvent(LogicalKeyboardKey.tab);
          await t.pump();
          reached = Focus.of(t.element(find.byKey(
                      const ValueKey('stroomkaart_tik'))))
                  .hasPrimaryFocus;
        }
        expect(strip, findsOneWidget);
        expect(reached, isTrue, reason: 'Tab never reaches the strip');
        String hour() =>
            t.widget<Text>(find.byKey(const ValueKey('stroomkaart_uur'))).data!;
        final later = l.isRtl
            ? LogicalKeyboardKey.arrowLeft
            : LogicalKeyboardKey.arrowRight;
        final earlier = l.isRtl
            ? LogicalKeyboardKey.arrowRight
            : LogicalKeyboardKey.arrowLeft;
        await t.sendKeyEvent(later);
        await t.pump();
        expect(hour(), contains('00:00'));
        await t.sendKeyEvent(later);
        await t.pump();
        expect(hour(), contains('01:00'));
        await t.sendKeyEvent(earlier);
        await t.pump();
        expect(hour(), contains('00:00'));
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pump();
        expect(find.byKey(const ValueKey('stroomkaart_uur')), findsNothing);
      });
    }
  });
}
