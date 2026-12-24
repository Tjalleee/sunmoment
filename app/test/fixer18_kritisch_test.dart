// Fixer 18 (internal notes, reviewers 50, 53, 54):
// the grid fee per kWh in EUR, Energinet's tariffs in DKK, Norgespris in
// Norway, and equal prices for fixed hours.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';

Widget _app(Widget home, {bool scroll = true}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: scroll ? Scaffold(body: SingleChildScrollView(child: home)) : home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('every language names the field and the choice it points to', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.allInNetzentgelt, contains(S.allInBelasting), reason: l.name);
      expect(S.allInNetzentgelt, contains('Netzentgelt'), reason: l.name);
      expect(S.allInEnerginet, contains(S.allInBelasting), reason: l.name);
      expect(S.allInEnerginet, contains('Energinet'), reason: l.name);
      expect(S.contractNorgespris, contains(S.contractEen), reason: l.name);
      expect(S.contractNorgespris, contains('Norgespris'), reason: l.name);
      expect(S.tariefPrijzenGelijk, contains(S.contractEen), reason: l.name);
    }
  });

  testWidgets('the formula screen: grid fee in EUR, Energinet in DKK',
      (t) async {
    _freshPrefs();
    await t.pumpWidget(_app(
        AllInFormulaScreen(
            settings: Settings(
                country: Country.de,
                placeName: 'Berlin',
                lat: 52.5,
                lon: 13.4,
                contract: const Contract(kind: ContractKind.dynamic),
                dynamicContract: true)),
        scroll: false));
    expect(find.byKey(const ValueKey('allin_netzentgelt')), findsOneWidget);
    expect(find.byKey(const ValueKey('allin_energinet')), findsNothing);
    _freshPrefs();
    await t.pumpWidget(_app(
        AllInFormulaScreen(
            settings: Settings(
                country: Country.dk,
                placeName: 'Aarhus',
                lat: 56.15,
                lon: 10.2,
                contract: const Contract(kind: ContractKind.dynamic),
                dynamicContract: true)),
        scroll: false));
    expect(find.byKey(const ValueKey('allin_energinet')), findsOneWidget);
    expect(find.byKey(const ValueKey('allin_netzentgelt')), findsNothing);
  });

  testWidgets('Norgespris: in every Norwegian zone, not elsewhere',
      (t) async {
    Future<void> pump(TariffPlace p, ContractKind k, bool offers) =>
        t.pumpWidget(_app(ContractFields(
            value: Contract(kind: k),
            place: p,
            currency: p.iso == 'NO' ? 'NOK' : 'EUR',
            offersDynamic: offers,
            onChanged: (_) {})));
    const no = TariffPlace(Country.world, cc: 'NO', placeName: 'Stavanger');
    await pump(no, ContractKind.dynamic, true);
    expect(find.byKey(const ValueKey('contract_norgespris')), findsOneWidget);
    await pump(no, ContractKind.unknown, true);
    expect(find.byKey(const ValueKey('contract_norgespris')), findsOneWidget);
    await pump(no, ContractKind.single, true);
    expect(find.byKey(const ValueKey('contract_norgespris')), findsNothing);
    // Batch 11: Norgespris is nationwide, also where the app has no
    // day prices (NO1, NO3-NO5).
    await pump(no, ContractKind.dynamic, false);
    expect(find.byKey(const ValueKey('contract_norgespris')), findsOneWidget);
    await pump(const TariffPlace(Country.de), ContractKind.dynamic, true);
    expect(find.byKey(const ValueKey('contract_norgespris')), findsNothing);
  });

  testWidgets('fixed hours: one calm line when the typed prices are equal',
      (t) async {
    await t.pumpWidget(_app(ContractFields(
        value: const Contract(
            kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
        place: const TariffPlace(Country.nl),
        currency: 'EUR',
        offersDynamic: false,
        showPrices: true,
        onChanged: (_) {})));
    final low = find.byKey(const ValueKey('prijs_offPeak'));
    final high = find.byKey(const ValueKey('prijs_peak'));
    expect(low, findsOneWidget);
    expect(high, findsOneWidget);
    final same = find.byKey(const ValueKey('prijzen_gelijk'));
    expect(same, findsNothing);
    await t.enterText(low, '0,25');
    await t.pump();
    expect(same, findsNothing, reason: 'one price is not two');
    await t.enterText(high, '0,25');
    await t.pump();
    expect(same, findsOneWidget);
    await t.enterText(high, '0,28');
    await t.pump();
    expect(same, findsNothing);
  });
}
