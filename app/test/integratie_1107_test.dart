// Integration review of 7 November 2026 (short start, one price,
// transparency, the town file, 12-hour clock): the bugs it found.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/core/pv_model.dart' show hasClearShareTowns;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/savings_screen.dart' show moneyText;
import 'package:sunmoment/ui/today.dart' show ownAllDayPrice;
import 'package:sunmoment/ui/why_text.dart' show amountText;

import 'acties_2710_test.dart' as acties;

Settings _aarhus({OwnTariff? own, Contract? contract}) => Settings(
    country: Country.world,
    placeCc: 'DK',
    placeName: 'Aarhus',
    lat: 56.15,
    lon: 10.2,
    ownTariff: own,
    contract: contract);

Settings _reload(Settings s) =>
    Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);

void main() {
  // First in this file: the isolate has not read the town file yet.
  test('a tap on a message plans with the town file, as the app does',
      () async {
    expect(hasClearShareTowns, isFalse);
    await withClock(Clock.fixed(acties.at(8, 0)), () async {
      await acties.setUpPhone();
      final s = acties.settings();
      await s.save();
      await Access.startTrialIfNeeded();
      await acties.storeForecast(s, acties.today);
      final out = await handleRunAction(
          acties.morningPayload(['wasmachine']), 'wasmachine',
          syncTimeout: Duration.zero);
      expect(out, ActionOutcome.logged);
    });
    // Else the calibration from last year's yield, and with it the start
    // logged, comes from the coarser grid (4% apart in Utrecht).
    expect(hasClearShareTowns, isTrue);
  });

  group('one price: settings from before', () {
    test('a contract price in another currency leaves netting alone', () {
      // Moved from the Netherlands to Denmark: the old euro price was
      // never shown or used here; the Danish netting answer was.
      final s = _aarhus(
          own: const OwnTariff(netMetering: true, currency: 'DKK'),
          contract: const Contract(
              kind: ContractKind.single, price: 0.3, currency: 'EUR'));
      expect(s.savings.none, NoMoney.netting);
      final back = _reload(s);
      expect(back.savings.none, NoMoney.netting);
      expect(back.ownTariff!.currency, 'DKK');
      expect(back.ownTariff!.netMetering, isTrue);
      expect(back.contract!.price, isNull);
    });

    test('a price in this currency replaces a stale own tariff', () {
      final s = _aarhus(
          own: const OwnTariff(export: 0.05, currency: 'EUR'),
          contract: const Contract(
              kind: ContractKind.single, price: 2.5, currency: 'DKK'));
      final back = _reload(s);
      expect(back.ownPrice, 2.5);
      expect(back.ownTariff!.currency, 'DKK');
    });

    test('same currency: the own price wins, export and netting stay', () {
      final s = _aarhus(
          own: const OwnTariff(
              price: 2.4, export: 0.4, netMetering: true, currency: 'DKK'),
          contract: const Contract(
              kind: ContractKind.single, price: 2.5, currency: 'DKK'));
      final back = _reload(s);
      expect(back.ownPrice, 2.4);
      expect(back.ownTariff!.export, 0.4);
      expect(back.ownTariff!.netMetering, isTrue);
    });
  });

  test('"Zo rekenen we" writes an amount as the card does', () {
    useLanguage(AppLanguage.nl);
    // 9.996 rounds to 10: the card writes it whole, the sum too.
    expect(amountText('EUR', 9.996), moneyText('EUR', 9.996));
    expect(amountText('EUR', 0.42), moneyText('EUR', 0.42));
    // Too small for the card: the sum still shows it, with one digit
    // more, never as "€0,00" (7 November 2026, later).
    expect(amountText('EUR', 0.001), isNotEmpty);
    expect(S.moneyEstimate('EUR', 0.001, digits: 3), amountText('EUR', 0.001));
  });


  testWidgets('leaving fixed hours drops their comparison price', (t) async {
    useLanguage(AppLanguage.nl);
    // "Eén prijs de hele dag (om te vergelijken)" belongs to fixed hours.
    // Kept on "Eén prijs", the tips would count with it while "Je
    // stroomprijs" shows another, and the next start would move it there.
    final s = Settings(
        country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    Contract? got = const Contract(
        kind: ContractKind.timeOfUse, price: 0.31, currency: 'EUR');
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: ContractFields(
                    value: got,
                    place: s.tariffPlace,
                    currency: 'EUR',
                    offersDynamic: false,
                    showPrices: true,
                    onChanged: (c) => got = c)))));
    await t.tap(find.byKey(const ValueKey('contract_single')));
    await t.pump();
    expect(got!.kind, ContractKind.single);
    expect(got!.price, isNull);
    s.contract = got;
    expect(ownAllDayPrice(s), isNull);
  });

  tearDown(() async {
    try {
      await (await SharedPreferences.getInstance()).clear();
    } catch (_) {}
  });
}
