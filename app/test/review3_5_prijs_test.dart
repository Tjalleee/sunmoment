// Review 3-5 (Instellingen: stroomcontract, prijzen, goedkope uren).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/settings/grid_hours_screen.dart'
    show GridHoursScreen, gridBlockFrom;

Settings _nl(OwnTariff own) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    ownTariff: own,
    timersConfirmed: true);

void main() {
  group('a second planned price keeps the price of earlier years', () {
    const own = OwnTariff(price: 0.40, export: 0.05, currency: 'EUR');
    Settings twoChanges() {
      final s = _nl(own)
        ..planPriceChange(PriceChange(
            from: DateTime(2027, 1, 1), price: 0.30, currency: 'EUR'));
      s.applyPriceChange(DateTime(2027, 1, 1));
      s.planPriceChange(PriceChange(
          from: DateTime(2028, 1, 1), price: 0.20, currency: 'EUR'));
      return s;
    }

    test('before the first change still the oldest price', () {
      final s = twoChanges();
      expect(s.ownTariffOn(DateTime(2026, 6, 1))!.price, 0.40);
      expect(s.ownTariffOn(DateTime(2027, 6, 1))!.price, 0.30);
      expect(s.ownTariffOn(DateTime(2028, 6, 1))!.price, 0.20);
      s.applyPriceChange(DateTime(2028, 1, 1));
      expect(s.ownTariff!.price, 0.20);
      expect(s.ownTariffOn(DateTime(2026, 6, 1))!.price, 0.40);
      expect(s.ownTariffOn(DateTime(2027, 6, 1))!.price, 0.30);
      expect(s.ownTariffOn(DateTime(2028, 6, 1))!.price, 0.20);
    });

    test('kept through JSON, and taking the plan away brings it back', () {
      final s = Settings.fromJson(twoChanges().toJson());
      expect(s.ownTariffOn(DateTime(2026, 6, 1))!.price, 0.40);
      s.planPriceChange(null);
      expect(s.priceChange!.done, isTrue);
      expect(s.priceHistory, isEmpty);
      expect(s.ownTariffOn(DateTime(2026, 6, 1))!.price, 0.40);
      expect(s.ownTariffOn(DateTime(2028, 6, 1))!.price, 0.30);
    });
  });

  group('grid hours rounded inward to the quarter', () {
    test('05:37-21:07 counts as 05:45-21:00', () {
      final b = gridBlockFrom(5 * 60 + 37, 21 * 60 + 7)!;
      expect((b.fromMin, b.toMin), (5 * 60 + 45, 21 * 60));
    });
    test('over midnight', () {
      final b = gridBlockFrom(22 * 60 + 10, 5 * 60 + 50)!;
      expect((b.fromMin, b.toMin), (22 * 60 + 15, 5 * 60 + 45));
    });
    test('the same time, or less than a quarter: nothing', () {
      expect(gridBlockFrom(600, 600), isNull);
      expect(gridBlockFrom(601, 610), isNull);
      expect(gridBlockFrom(23 * 60 + 50, 5), isNull);
    });
  });

  test('a contract from JSON reads a bounded number of blocks', () {
    final c = Contract.fromJson({
      'kind': 'timeOfUse',
      'blocks': [
        for (var i = 0; i < 1000; i++) {'from': 60, 'to': 120}
      ],
    });
    expect(c!.blocks.length, kMaxStoredBlocks);
  });

  testWidgets('grid hours: each clock is named, the same time says why',
      (tester) async {
    final s = _nl(const OwnTariff(price: 0.3, currency: 'EUR'));
    await tester.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: GridHoursScreen(settings: s, save: () async {})));
    await tester.tap(find.byKey(const ValueKey('net_uren_toevoegen')));
    await tester.pumpAndSettle();
    expect(find.text(S.goedkoopVan), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text(S.goedkoopTot), findsOneWidget);
    // Typed back to the begin hour: the same time.
    await tester.tap(find.byIcon(Icons.keyboard_outlined));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '12');
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(s.gridCheapBlocks, isEmpty);
    expect(find.text(S.blokGelijk), findsOneWidget);
  });
}
