// Product decision of 5 December 2026: the German (DE-LU) price as a signal
// for the Netherlands and Belgium (data/german_proxy.dart,
// ui/today/german_price_card.dart, kGermanPriceProxy).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/german_proxy.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/german_price_card.dart';

DayPrices _day(List<double> means, String day) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: 'DE',
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [for (final m in means) ...List.filled(4, m)]);
}

/// Below zero from 13:00 to 15:00; 12:00 the next cheapest.
final _negative = <double>[
  for (var h = 0; h < 24; h++)
    h == 13 || h == 14
        ? -5.0
        : h == 12
            ? 1
            : 80
];
final _flat = List<double>.filled(24, 80);

Settings _home(
        {Country country = Country.nl,
        ContractKind kind = ContractKind.dynamic,
        bool panels = true}) =>
    Settings(
        placeName: country == Country.be ? 'Gent' : 'Utrecht',
        country: country,
        lat: 52.1,
        lon: 5.1,
        hasPanels: panels,
        contract: Contract(kind: kind));

DateTime _at(int day, int h) => placeToUtc(DateTime(2026, 12, day, h));

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    priceFilesUrl = 'https://example.test';
    germanPriceProxyEnabled = true;
    germanPriceProxyAllContractsEnabled = false;
    germanPriceProxyNeighboursEnabled = true;
  });
  tearDown(() {
    usePlaceZone(null);
    priceFilesUrl = '';
    germanPriceProxyEnabled = kGermanPriceProxy;
    germanPriceProxyAllContractsEnabled = kGermanPriceProxyAllContracts;
    germanPriceProxyNeighboursEnabled = kGermanPriceProxyNeighbours;
  });

  test('the switch is on, the one for every contract off', () {
    expect(kGermanPriceProxy, isTrue);
    expect(kGermanPriceProxyAllContracts, isFalse);
    expect(kGermanPriceProxyNeighbours, isTrue);
  });

  group('who sees it', () {
    test('NL and BE with a dynamic contract and panels', () {
      expect(germanProxyApplies(_home()), isTrue);
      expect(germanProxyApplies(_home(country: Country.be)), isTrue);
    });
    test('not in Germany, not without panels, not with the switch off', () {
      expect(germanProxyApplies(_home(country: Country.de)), isFalse);
      expect(germanProxyApplies(_home(panels: false)), isFalse);
      germanPriceProxyEnabled = false;
      expect(germanProxyApplies(_home()), isFalse);
    });
    test('a fixed price only with the second switch (privacy text first)',
        () {
      final fixed = _home(kind: ContractKind.single);
      expect(germanProxyApplies(fixed), isFalse);
      germanPriceProxyAllContractsEnabled = true;
      expect(germanProxyApplies(fixed), isTrue);
    });
  });

  Settings neighbour(Country c, {String? cc, ContractKind kind = ContractKind.dynamic}) =>
      _home(country: c, kind: kind)..placeCc = cc;

  group('Austria, Switzerland, Czechia', () {
    test('dynamic only, even with the all-contracts switch', () {
      germanPriceProxyAllContractsEnabled = true;
      expect(germanProxyApplies(neighbour(Country.at)), isTrue);
      expect(germanProxyApplies(neighbour(Country.ch)), isTrue);
      expect(germanProxyApplies(neighbour(Country.world, cc: 'CZ')), isTrue);
      expect(
          germanProxyApplies(
              neighbour(Country.at, kind: ContractKind.single)),
          isFalse);
      expect(germanProxyApplies(neighbour(Country.world, cc: 'PL')), isFalse);
      expect(germanProxyApplies(neighbour(Country.li)), isFalse);
      germanPriceProxyNeighboursEnabled = false;
      expect(germanProxyApplies(neighbour(Country.at)), isFalse);
      expect(germanProxyApplies(_home()), isTrue, reason: 'NL stays');
    });
    test('weaker words, the own price app, no cheapest hours', () {
      final n = germanNoticeFrom(
          null, _day(_negative, '2026-12-06'), _at(5, 16))!;
      for (final (c, cc, land) in [
        (Country.at, null, 'In Oostenrijk'),
        (Country.ch, null, 'In Zwitserland'),
        (Country.world, 'CZ', 'In Tsjechië'),
      ]) {
        final t = GermanPriceCard.texts(neighbour(c, cc: cc), n);
        expect(t, hasLength(3));
        expect(t.first, contains('In Duitsland'));
        expect(t.first,
            contains('$land kan de beursprijs dan ook onder nul komen.'));
        expect(t.first, isNot(contains('meestal')));
        expect(t[1], S.deAdviesEigenApp);
        expect(t.last, S.deBron);
      }
    });
  });

  group('the hours', () {
    test('negative stretch and the three cheapest hours', () {
      final p = _day(_negative, '2026-12-06');
      final neg = germanNegative(p, _at(5, 16));
      expect(neg, hasLength(1));
      expect(neg.single.fromUtc, _at(6, 13));
      expect(neg.single.toUtc, _at(6, 15));
      final cheap = germanCheapest(p);
      expect(cheap.single.fromUtc, _at(6, 12));
      expect(cheap.single.toUtc, _at(6, 15));
    });
    test('today while still to come, else tomorrow; none without', () {
      final today = _day(_negative, '2026-12-05');
      final tomorrow = _day(_negative, '2026-12-06');
      expect(germanNoticeFrom(today, tomorrow, _at(5, 10))!.isToday, isTrue);
      final later = germanNoticeFrom(today, tomorrow, _at(5, 16))!;
      expect(later.isToday, isFalse);
      expect(later.day, '2026-12-06');
      expect(
          germanNoticeFrom(_day(_flat, '2026-12-05'), null, _at(5, 10)),
          isNull);
    });
  });

  group('due', () {
    Future<DayPrices?> fetch(PriceZone z, String d) async {
      expect(z, PriceZone.de);
      return _day(_negative, d);
    }

    test('tomorrow only from 15:00; closed for that day', () async {
      final s = _home();
      final morning = await germanNoticeDue(
          s, DateTime(2026, 12, 5, 16), _at(5, 16),
          fetch: fetch);
      expect(morning!.day, '2026-12-06');
      await closeGermanNotice('2026-12-06');
      expect(
          await germanNoticeDue(s, DateTime(2026, 12, 5, 16), _at(5, 16),
              fetch: fetch),
          isNull);
      expect(await SharedPreferencesAsync().getString(germanNegativeSeenKey),
          '2026-12-06');
      final before = await germanNoticeDue(
          s, DateTime(2026, 12, 5, 11), _at(5, 16),
          fetch: fetch);
      expect(before, isNull, reason: 'today is past, tomorrow not asked');
    });
  });

  group('the texts', () {
    GermanNotice notice() => germanNoticeFrom(
        null, _day(_negative, '2026-12-06'), _at(5, 16))!;

    test('NL, dynamic: Germany, "meestal", the advice, the source', () {
      final t = GermanPriceCard.texts(_home(), notice());
      expect(t.first, contains('In Duitsland'));
      expect(t.first, contains('morgen'));
      expect(t.first, contains('13:00'));
      expect(t.first, contains('In Nederland is dat dan meestal ook zo.'));
      expect(t[1], S.deAdviesDynamisch);
      expect(t[2], contains('Duitse prijs'));
      expect(t.last, S.deBron);
      expect(t.last, contains('Bron: Energinet (energidataservice.dk)'));
    });
    test('BE says Belgium; a fixed contract: nothing to do', () {
      germanPriceProxyAllContractsEnabled = true;
      final t = GermanPriceCard.texts(
          _home(country: Country.be, kind: ContractKind.single), notice());
      expect(t.first, contains('In België'));
      expect(t[1], S.deAdviesVast);
      expect(t, hasLength(3), reason: 'no cheapest hours without dynamic');
    });
    test('every language says it, with no Dutch left', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.deNegatief('13:00–15:00', isToday: false),
            contains('13:00–15:00'), reason: l.name);
        expect(S.deBron, contains('Energinet'), reason: l.name);
        if (l != AppLanguage.nl) {
          expect(S.deMeestalNl, isNot(contains('meestal')), reason: l.name);
        }
      }
      useLanguage(AppLanguage.nl);
    });
  });

  testWidgets('the card closes with "Begrepen"', (t) async {
    final n = germanNoticeFrom(
        null, _day(_negative, '2026-12-06'), _at(5, 16))!;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(body: GermanPriceCard(settings: _home(), notice: n))));
    expect(find.byKey(const ValueKey('de_prijs_kaart')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('de_prijs_begrepen')));
    await t.pump();
    expect(find.byKey(const ValueKey('de_prijs_kaart')), findsNothing);
  });
}
