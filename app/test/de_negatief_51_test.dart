// Persona audit F1 (6 December 2026): in Germany, the DE-LU price below
// zero today or tomorrow, said once on Today for every contract, worded
// per situation (EEG § 51, facts.json de-negative-price-no-payment): a
// system since 25 February 2025 may get no feed-in payment then; with
// "no" the notice stays away (it changes no money); who is paid per hour
// already has the line in the plan.
import 'package:flutter_test/flutter_test.dart';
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

DayPrices _day(String day) {
  final d = DateTime.parse(day);
  return DayPrices(
      zone: 'DE',
      day: day,
      startUtc: placeToUtc(DateTime(d.year, d.month, d.day)),
      step: const Duration(minutes: 15),
      prices: [
        for (var h = 0; h < 24; h++)
          ...List.filled(4, h == 13 || h == 14 ? -5.0 : 80.0)
      ]);
}

Settings _de(
        {ContractKind kind = ContractKind.single,
        bool? isNew,
        bool panels = true,
        Country country = Country.de}) =>
    Settings(
        placeName: country == Country.de ? 'Frankfurt am Main' : 'Utrecht',
        country: country,
        lat: 50.1,
        lon: 8.7,
        hasPanels: panels,
        contract: Contract(kind: kind))
      ..deNewSystem = isNew;

void main() {
  setUp(() {
    usePlaceZone('Europe/Berlin');
    useLanguage(AppLanguage.nl);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    priceFilesUrl = 'https://example.test';
    germanPriceProxyEnabled = true;
  });
  tearDown(() {
    usePlaceZone(null);
    priceFilesUrl = '';
    germanPriceProxyEnabled = kGermanPriceProxy;
  });

  group('who sees it', () {
    test('Germany with panels, a fixed contract, new or not answered', () {
      expect(deNegativeApplies(_de(isNew: true)), isTrue);
      expect(deNegativeApplies(_de()), isTrue);
      expect(germanNoticeApplies(_de()), isTrue);
    });
    test('not when the system is older: it changes no money', () {
      expect(deNegativeApplies(_de(isNew: false)), isFalse);
    });
    test('not without panels, not for a plug-in set, not elsewhere', () {
      expect(deNegativeApplies(_de(panels: false)), isFalse);
      expect(deNegativeApplies(_de()..plugInSolar = true), isFalse);
      expect(deNegativeApplies(_de(country: Country.nl)), isFalse);
      expect(deNegativeApplies(_de(country: Country.at)), isFalse);
    });
    test('not for who is paid per hour (the plan says it already)', () {
      final s = _de(kind: ContractKind.dynamic, isNew: true)
        ..dynamicContract = true
        ..exportHourly = true;
      expect(s.exportHourlyHere, isTrue);
      expect(deNegativeApplies(s), isFalse);
      s.exportHourly = false;
      expect(deNegativeApplies(s), isTrue);
    });
    test('not with the switch off', () {
      germanPriceProxyEnabled = false;
      expect(deNegativeApplies(_de(isNew: true)), isFalse);
    });
    test('the stored answer survives a round trip', () {
      expect(Settings.fromJson(_de(isNew: true).toJson()).deNewSystem, isTrue);
      expect(Settings.fromJson(_de(isNew: false).toJson()).deNewSystem,
          isFalse);
      expect(_de().toJson().containsKey('deNewSystem'), isFalse);
    });
  });

  group('the words', () {
    GermanNotice n() => germanNoticeFrom(
        null, _day('2026-12-07'), placeToUtc(DateTime(2026, 12, 6, 16)))!;

    test('new system: no payment then, use or store your own power', () {
      final t = GermanPriceCard.texts(_de(isNew: true), n());
      expect(t, hasLength(3));
      expect(t.first, contains('13:00'));
      expect(t[1], S.de51Nieuw);
      expect(t.last, S.deBronEigen);
    });
    test('Germany: its own source line, without "not your own price"', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final t = GermanPriceCard.texts(_de(), n());
        expect(t, contains(S.deBronEigen), reason: l.name);
        expect(t, isNot(contains(S.deBron)), reason: l.name);
        expect(S.deBronEigen, contains('Energinet'), reason: l.name);
        expect(S.deBronEigen, isNot(S.deBron), reason: l.name);
      }
      useLanguage(AppLanguage.nl);
    });
    test('not answered: "if your system is from 25 February 2025"', () {
      final t = GermanPriceCard.texts(_de(), n());
      expect(t[1], S.de51Mogelijk);
      expect(t[1], contains('25 februari 2025'));
    });
    test('every language has both sentences, with the date', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.de51Nieuw, isNotEmpty, reason: l.name);
        expect(S.de51Mogelijk, contains('2025'), reason: l.name);
        if (l != AppLanguage.nl) {
          expect(S.de51Nieuw, isNot(contains('vergoeding')), reason: l.name);
        }
      }
      useLanguage(AppLanguage.nl);
    });
  });

  test('due for a fixed contract in Germany (the German file)', () async {
    final got = <PriceZone>[];
    final notice = await germanNoticeDue(
        _de(isNew: true), DateTime(2026, 12, 6, 16),
        placeToUtc(DateTime(2026, 12, 6, 16)), fetch: (z, d) async {
      got.add(z);
      return _day(d);
    });
    expect(notice, isNotNull);
    expect(got, everyElement(PriceZone.de));
    expect(
        await germanNoticeDue(_de(isNew: false), DateTime(2026, 12, 6, 16),
            placeToUtc(DateTime(2026, 12, 6, 16)),
            fetch: (z, d) async => _day(d)),
        isNull);
  });
}
