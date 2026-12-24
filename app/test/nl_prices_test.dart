// Dutch day-ahead prices (zone NL) behind kNlPrices, built ahead and OFF
// until a written licence arrives (internal notes,
// internal notes item 14). Off: the Netherlands behaves exactly as
// before (no zone, no dynamic option, the German signal, no amount on an
// hourly contract). On: zone NL, its own source line, no German signal.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/german_proxy.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart' show NlPriceCredit;

Settings _nl({bool dynamic = true, Country country = Country.nl}) => Settings(
  country: country,
  placeName: country == Country.be ? 'Gent' : 'Utrecht',
  lat: 52.1,
  lon: 5.1,
  hasPanels: true,
  dynamicContract: dynamic,
  contract: Contract(
    kind: dynamic ? ContractKind.dynamic : ContractKind.single,
  ),
);

/// A file as tool/prijzen_nl.py writes it: 96 quarters from 00:00 CET.
String _file(String day, String start, int n) => jsonEncode({
  'v': 1,
  'zone': 'NL',
  'day': day,
  'start': start,
  'step': 15,
  'unit': 'EUR/MWh',
  'p': [for (var i = 0; i < n; i++) 50.0 - i],
  'src': 'test',
});

void main() {
  setUp(() {
    priceFilesUrl = 'https://example.test';
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    priceFilesUrl = '';
    nlPricesEnabled = kNlPrices;
    germanPriceProxyEnabled = kGermanPriceProxy;
  });

  test('the switch is off: no written licence yet', () {
    expect(kNlPrices, isFalse);
    expect(nlPricesEnabled, isFalse);
  });

  test('the placeholder source name never ships with the switch on', () {
    // Set kNlPriceSource (data/day_prices.dart) before turning on kNlPrices.
    if (kNlPrices) {
      expect(kNlPriceSource, isNot(kNlPriceSourcePending));
      expect(kNlPriceSource.trim(), isNotEmpty);
    } else {
      expect(kNlPriceSource, kNlPriceSourcePending);
    }
  });

  group('switch off: as before', () {
    setUp(() => nlPricesEnabled = false);

    test('no zone, no dynamic option, no NL source line', () {
      final s = _nl();
      expect(priceZoneFor(s), isNull);
      expect(offersDynamicPrices(s), isFalse);
      expect(hasHourlyPriceSource(s), isFalse);
      expect(hourlySourceCode(s), isNull);
      expect(usesNlPrices(s), isFalse);
    });

    test('the German signal stays, an hourly contract gets no amount', () {
      germanPriceProxyEnabled = true;
      expect(germanProxyApplies(_nl()), isTrue);
      expect(
        noMoneyOnHourly(
          Country.nl,
          hourlyContract: true,
          hasHourlyPrices: true,
        ),
        isTrue,
      );
    });

    testWidgets('no NL source line', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NlPriceCredit(load: () async => _nl())),
        ),
      );
      await t.pump();
      expect(find.byKey(const ValueKey('bron_nl')), findsNothing);
    });
  });

  group('switch on', () {
    setUp(() => nlPricesEnabled = true);

    test('the Netherlands gets zone NL; Belgium and Germany unchanged', () {
      final s = _nl();
      expect(priceZoneFor(s), PriceZone.nl);
      expect(PriceZone.nl.code, 'NL');
      expect(PriceZone.nl.isNem, isFalse);
      expect(offersDynamicPrices(s), isTrue);
      expect(hourlySourceCode(s), 'NL');
      expect(usesNlPrices(s), isTrue);
      expect(usesNlPrices(_nl(dynamic: false)), isFalse);
      expect(priceZoneFor(_nl(country: Country.be)), isNull);
      expect(
        priceZoneFor(
          Settings(country: Country.de, placeName: 'Köln', lat: 50.9, lon: 7.0),
        ),
        PriceZone.de,
      );
    });

    test('no mirror, no option', () {
      priceFilesUrl = '';
      expect(offersDynamicPrices(_nl()), isFalse);
    });

    test('the German signal is not needed in NL, Belgium keeps it', () {
      germanPriceProxyEnabled = true;
      expect(germanProxyApplies(_nl()), isFalse);
      expect(germanProxyApplies(_nl(country: Country.be)), isTrue);
    });

    test('an hourly contract is counted as in Germany', () {
      expect(
        noMoneyOnHourly(
          Country.nl,
          hourlyContract: true,
          hasHourlyPrices: true,
        ),
        isFalse,
      );
      expect(
        noMoneyOnHourly(
          Country.nl,
          hourlyContract: true,
          hasHourlyPrices: false,
        ),
        isTrue,
      );
    });

    test('a file on Central European time is read, also on DST days', () {
      final p = DayPrices.parse(
        _file('2026-12-21', '2026-12-20T23:00:00Z', 96),
      );
      expect(p.zone, 'NL');
      expect(p.step, const Duration(minutes: 15));
      expect(p.endUtc, DateTime.utc(2026, 12, 21, 23));
      // Summer time starts (23 hours) and ends (25 hours).
      expect(
        DayPrices.parse(_file('2027-03-28', '2027-03-27T23:00:00Z', 92)).endUtc,
        DateTime.utc(2027, 3, 28, 22),
      );
      expect(
        DayPrices.parse(_file('2026-10-25', '2026-10-24T22:00:00Z', 100))
            .endUtc,
        DateTime.utc(2026, 10, 25, 23),
      );
      // Not a whole day, or a start on NEM time: refused.
      expect(
        () => DayPrices.parse(_file('2026-12-21', '2026-12-20T23:00:00Z', 95)),
        throwsFormatException,
      );
      expect(
        () => DayPrices.parse(_file('2026-12-21', '2026-12-20T14:00:00Z', 96)),
        throwsFormatException,
      );
    });

    testWidgets('the NL source line only with a dynamic contract in NL', (
      t,
    ) async {
      Future<void> show(Settings s) => t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: NlPriceCredit(load: () async => s)),
        ),
      );
      await show(_nl());
      await t.pump();
      expect(find.byKey(const ValueKey('bron_nl')), findsOneWidget);
      expect(find.text(S.bron(kNlPriceSource)), findsOneWidget);
      await show(_nl(dynamic: false));
      await t.pump();
      expect(find.byKey(const ValueKey('bron_nl')), findsNothing);
      await show(_nl(country: Country.be));
      await t.pump();
      expect(find.byKey(const ValueKey('bron_nl')), findsNothing);
    });
  });
}
