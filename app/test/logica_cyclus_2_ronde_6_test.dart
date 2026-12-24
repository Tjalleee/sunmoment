// Logic review cycle 2, round 6 (16 November 2026): the extra bug round
// (internal notes).
//
//  F1  Numbers typed with Arabic, Persian or full-width digits.
//  F3  A move file that starts with a byte-order mark.
//  F2  Buttons a screen reader could not press (excludeSemantics without
//      onTap), and a "Waarom?" tap area of 40 dp.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/logica_cyclus_2_ronde_6_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/detail_number_field.dart';
import 'package:sunmoment/ui/language_picker.dart';
import 'package:sunmoment/ui/latin_digits.dart';
import 'package:sunmoment/ui/off_grid_fields.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/run_button.dart';
import 'package:sunmoment/ui/why_sheet.dart';

import 'helpers_a11y.dart';

Widget _app(Widget child) => MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  group('F1 other digits', () {
    test('latinDigits: Arabic, Persian, full-width; the rest stays', () {
      expect(latinDigits('٢٫٥'), '2,5');
      expect(latinDigits('١٬٢٠٠'), '1.200');
      expect(latinDigits('۳۵۰۰'), '3500');
      expect(latinDigits('１２．５'), '12.5');
      expect(latinDigits('3,6 kWh'), '3,6 kWh');
      const plain = '12.5';
      expect(identical(latinDigits(plain), plain), isTrue);
    });

    testWidgets('a detail field reads "٢٫٥" as 2.5', (t) async {
      double? got;
      await t.pumpWidget(_app(DetailNumberField(
          label: 'kWh',
          helper: '',
          suffix: 'kWh',
          value: null,
          min: 0,
          max: 100,
          onChanged: (v) => got = v)));
      await t.enterText(find.byType(TextField), '٢٫٥');
      expect(got, 2.5);
      expect(find.text('2,5'), findsOneWidget);
    });

    testWidgets('the off-grid inverter field (digits only) keeps "١٢٠٠"',
        (t) async {
      OffGrid? got;
      await t.pumpWidget(_app(SingleChildScrollView(
        child: OffGridFields(
            value: const OffGrid(),
            allDetails: true,
            withSwitch: false,
            onChanged: (v) => got = v),
      )));
      await t.enterText(find.byKey(const ValueKey('offgrid_omvormer')), '١٢٠٠');
      expect(got?.inverterW, 1200);
      await t.enterText(find.byKey(const ValueKey('offgrid_kwh')), '٧٫٥');
      expect(got?.batteryKwh, 7.5);
    });
  });

  test('F3 a move file with a byte-order mark is read', () {
    final text = phoneMoveText(
        note: 'x',
        createdUtc: DateTime.utc(2026, 11, 16, 9),
        settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson());
    expect(readPhoneMoveFile('\uFEFF$text').createdUtc,
        DateTime.utc(2026, 11, 16, 9));
  });

  group('F2 a screen reader can press every button', () {
    testWidgets('"Waarom?": a tap action and 48 dp to tap', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(WhyButton(
          label: 'Wasmachine: waarom?',
          why: () => const Why(title: 'Waarom?', lines: []))));
      expect((await buttonsCanBePressed.evaluate(t)).passed, isTrue);
      expect((await androidTapTargetGuideline.evaluate(t)).passed, isTrue);
      expect(t.getSize(find.byType(WhyButton)).height,
          greaterThanOrEqualTo(48));
      // The action opens the sheet, as a tap does.
      t.semantics.tap(find.semantics.byLabel('Wasmachine: waarom?'));
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      h.dispose();
    });

    testWidgets('"Timer gezet" logs through the screen reader', (t) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      SharedPreferences.setMockInitialValues({});
      final h = t.ensureSemantics();
      var logged = 0;
      await t.pumpWidget(_app(AangezetButton(
        day: DateTime(2026, 11, 16),
        applianceId: 'wasmachine',
        logged: false,
        timer: true,
        shownStartUtc: DateTime.utc(2026, 11, 16, 10),
        onLogged: () => logged++,
        onUnlogged: () {},
        kwhOf: (_) => 1.0,
      )));
      expect((await buttonsCanBePressed.evaluate(t)).passed, isTrue);
      await t.runAsync(() async {
        t.semantics.tap(find.semantics.byLabel(S.markeerTimerGezet(
            S.applianceName('wasmachine'))));
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      await t.pump();
      expect(logged, 1);
      h.dispose();
    });

    testWidgets('the language field opens the list through the screen reader',
        (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_app(LanguagePicker(
          value: AppLanguage.nl,
          onChanged: (_) {},
          reviewNoteOpensFeedback: false)));
      expect((await buttonsCanBePressed.evaluate(t)).passed, isTrue);
      t.semantics.tap(find.semantics.byLabel(S.taalMeertalig));
      await t.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      h.dispose();
    });
  });
}
