// Fixer 20 (r50): an average the app worked out from today's hourly
// prices is an estimate. The outcome then says "zou", and that one or two
// days say little about a year; a number typed from the bill keeps the
// past tense ("betaalde je").
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';

void main() {
  setUp(() {
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
  });
  tearDown(() {
    usePlaceZone(null);
    priceFilesUrl = '';
    priceHttpClient = http.Client.new;
  });

  testWidgets('the formula average gives a "zou", the bill a "betaalde"',
      (t) async {
    final local = DateTime(2026, 11, 16, 10);
    final body = jsonEncode({
      'v': 1,
      'zone': 'DE',
      'day': '2026-11-16',
      'start': placeToUtc(DateTime(2026, 11, 16)).toIso8601String(),
      'step': 60,
      'p': [for (var h = 0; h < 24; h++) 100.0],
    });
    priceFilesUrl = 'https://cdn.example';
    priceHttpClient = () => MockClient((req) async =>
        req.url.path.endsWith('/2026-11-16.json')
            ? http.Response(body, 200)
            : http.Response('', 404));
    final s = Settings(
        country: Country.de,
        placeName: 'Berlin',
        lat: 52.5,
        lon: 13.4,
        hasPanels: false,
        contract: const Contract(kind: ContractKind.dynamic),
        dynamicContract: true,
        allInFormula: const AllInFormula(
            taxPerKwh: 0.10,
            markupPerKwh: 0.02,
            vatPercent: 21,
            currency: 'EUR'));
    String outcome() => t
        .widget<Text>(find.byKey(const ValueKey('vergelijk_uitkomst')))
        .data!;
    await withClock(Clock.fixed(placeToUtc(local)), () async {
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
              body: SingleChildScrollView(
                  child: ContractCompareCard(
                      settings: s, onOpenTariff: () async {})))));
      await t.pump();
      await t.enterText(find.byKey(const ValueKey('vergelijk_b')), '0,50');
      await t.pump();
      await t.tap(find.byKey(const ValueKey('vergelijk_formule')));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byKey(const ValueKey('vergelijk_formule_uitleg')),
          findsOneWidget);
      expect(outcome(), contains('zou je'));
      expect(outcome(), contains('heel jaar'));
      // A number from the bill: the past tense again.
      await t.enterText(find.byKey(const ValueKey('vergelijk_a')), '0,30');
      await t.pump();
      expect(outcome(), contains('betaalde je'));
    });
  });

  test('every language has the estimate texts', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.vergelijkUurGoedkoperSchatting('X'), contains('X'));
      expect(S.vergelijkVastGoedkoperSchatting('X'), contains('X'));
    }
    useLanguage(AppLanguage.nl);
  });
}
