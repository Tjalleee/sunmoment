// Grote controle 1 (15 November 2026): what the check of all screens in
// all languages fixed.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';

Future<void> _pump(WidgetTester t, {required bool panels}) {
  final s =
      Settings(country: Country.dk, placeName: 'Aarhus', lat: 56.2, lon: 10.2);
  return t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(
              child: ContractFields(
                  value: const Contract(kind: ContractKind.dynamic),
                  place: s.tariffPlace,
                  currency: 'DKK',
                  offersDynamic: false,
                  hasPanels: panels,
                  onChanged: (_) {})))));
}

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  testWidgets('hourly prices the app lacks: the own-sun line only with panels',
      (t) async {
    await _pump(t, panels: false);
    expect(find.byKey(const ValueKey('contract_uur_geen')), findsOneWidget);
    expect(find.text(S.uurGeenZon), findsNothing);
    await _pump(t, panels: true);
    expect(find.text(S.uurGeenZon), findsOneWidget);
  });

  // The trial count in its extension (kTrialCounted) is gone with the
  // extension (28 November 2026, internal notes).
  test('launch flags in the release', () {
    // V6 (23 November 2026): "Regels in jouw land" is on.
    expect(kRulesScreen, isTrue);
    expect(kMeasuredSavings, isFalse);
  });

  test('German: one word for the trial (Testzeitraum)', () {
    useLanguage(AppLanguage.de);
    for (final t in [S.proefVoorbijGrijs, S.proefNietsGemeten(21)]) {
      expect(t, isNot(contains('Testphase')));
    }
  });
}
