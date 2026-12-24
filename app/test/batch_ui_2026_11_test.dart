// Batch UI (internal notes):
// the small rules behind the fixes.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/batch_ui_2026_11_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/announce.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/settings/place_group.dart';
import 'package:sunmoment/ui/setup_fields.dart' show CompassPicker;
import 'package:sunmoment/ui/today/grey_run.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

void main() {
  group('P001-1 / P013-0: the start', () {
    testWidgets('nothing chosen: "Verder" asks first; a step is said',
        (t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      useLanguage(AppLanguage.nl);
      debugAnnounced = [];
      addTearDown(() => debugAnnounced = null);
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('kies_eerst_ja_nee')), findsNothing);
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('kies_eerst_ja_nee')), findsOneWidget);
      // Android: the live region says the red line, no extra announce.
      expect(debugAnnounced, isNot(contains(S.kiesEerstJaNee)));
      expect(find.bySemanticsLabel(S.stapVan(1, 2)), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('panelen_ja')));
      await t.pumpAndSettle();
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      expect(debugAnnounced, contains(S.stapVan(2, 2)));
      // P010-0: a balcony set asks which way it faces.
      expect(find.byKey(const ValueKey('balkon_richting_2')), findsNothing);
      await t.tap(find.byKey(const ValueKey('plek_plugInOnly')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('balkon_richting_2')), findsOneWidget);
      // 24 December 2026: on the compass of Settings, all eight sides.
      expect(find.byType(CompassPicker), findsOneWidget);
      expect(find.byKey(const ValueKey('balkon_richting_0')), findsOneWidget);
    });
  });

  group('P060-0: last year\'s exported kWh', () {
    test('thousands with a dot or a comma, no decimals read as more', () {
      expect(parseExportedKwh('3,500'), 3500);
      expect(parseExportedKwh('3.500'), 3500);
      expect(parseExportedKwh('3 500'), 3500);
      expect(parseExportedKwh('3500'), 3500);
      expect(parseExportedKwh('2.5'), isNull);
      expect(parseExportedKwh('3,5'), isNull);
    });
  });

  group('P019-3: the Dutch netting question', () {
    final before = DateTime(2026, 12, 1);
    test('only for a home in the Netherlands', () {
      final nl = faqFor(AppLanguage.de, today: before, country: Country.nl);
      final de = faqFor(AppLanguage.de, today: before, country: Country.de);
      expect(nl, hasLength(faqDe.length));
      expect(de, hasLength(faqDe.length - 1));
      expect(de, isNot(contains(faqDe[faqNettingIndex])));
    });
  });

  group('P037-2: a run of grey days', () {
    test('three days between two looks keep the run', () {
      var r = const GreyRun().seen('2026-12-01', grey: true);
      r = r.seen('2026-12-04', grey: true);
      r = r.seen('2026-12-07', grey: true);
      expect(r.long('2026-12-07'), isTrue);
    });
  });

  group('P029-1: "Nee, zelfde panelen"', () {
    test('the shade and the correction stay behind, the panels move', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..panels = 2
        ..shadeUntilMin = 600
        ..shadeFromMin = 1020
        ..calibration = 0.8
        ..inverterKw = 0.8;
      samePanelsNewPlace(s);
      expect(s.shadeUntilMin, isNull);
      expect(s.shadeFromMin, isNull);
      expect(s.calibration, 1.0);
      expect(s.panels, 2);
      expect(s.inverterKw, 0.8);
    });
  });

  group('P002-0: the panels in "Waar rekent de app mee?"', () {
    test('side, power and tilt as the start filled them in', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..panels = 10;
      final prefix = S.aannamePanelen('', '', null).split(':').first;
      AssumptionRow panels() =>
          assumptionRows(s).firstWhere((r) => r.text.startsWith(prefix));
      final row = panels();
      expect(row.text, contains(S.wp(430)));
      expect(row.text, contains('35'));
      expect(row.own, isFalse);
      s.azimuthDeg = 90;
      expect(panels().own, isTrue);
    });

    test('not without panels', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..hasPanels = false;
      final prefix = S.aannamePanelen('', '', null).split(':').first;
      expect(assumptionRows(s).where((r) => r.text.startsWith(prefix)),
          isEmpty);
    });
  });
}
