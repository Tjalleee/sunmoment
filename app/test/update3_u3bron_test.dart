// update 3 (u3bron, 21 November 2026): sources checked for the rule book
// (internal notes): the weekend of each
// country (Unicode CLDR 49 plus Bangladesh and the Maldives), the Danish
// grid wording only while the Danish grid tariff is used, and the
// Northern Ireland and Victoria rules.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/rule_revocations.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/grid_company_screen.dart';

Future<void> _contract(WidgetTester t) {
  final s =
      Settings(country: Country.dk, placeName: 'Aarhus', lat: 56.2, lon: 10.2);
  return t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(
              child: ContractFields(
                  value: const Contract(kind: ContractKind.single),
                  place: s.tariffPlace,
                  currency: 'DKK',
                  offersDynamic: true,
                  onChanged: (_) {})))));
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
  });
  tearDown(() => debugSetRevokedRuleIds(const {}));

  group('weekend per country (CLDR 49)', () {
    test('the fourteen Friday–Saturday countries of CLDR, plus BD and MV',
        () {
      for (final iso in [
        'BH', 'DZ', 'EG', 'IL', 'IQ', 'JO', 'KW', 'LY', 'OM', 'QA', 'SA', //
        'SD', 'SY', 'YE', 'BD', 'MV',
      ]) {
        expect(weekendDaysFor(iso), [DateTime.friday, DateTime.saturday],
            reason: iso);
      }
    });

    test('other weekends: AF Thu–Fri, IR Fri, IN and UG Sun', () {
      expect(weekendDaysFor('AF'), [DateTime.thursday, DateTime.friday]);
      expect(weekendDaysFor('IR'), [DateTime.friday]);
      expect(weekendDaysFor('IN'), [DateTime.sunday]);
      expect(weekendDaysFor('UG'), [DateTime.sunday]);
      // The UAE (since 2022) and Nepal (since April 2026): Sat–Sun.
      for (final iso in ['AE', 'NP', 'NL', 'DK', '']) {
        expect(weekendDaysFor(iso), [DateTime.saturday, DateTime.sunday],
            reason: iso);
      }
    });

    test('isWeekendIn follows it', () {
      final thu = DateTime(2026, 11, 19);
      final sat = DateTime(2026, 11, 21);
      expect(isWeekendIn(thu, 'AF'), isTrue);
      expect(isWeekendIn(sat, 'AF'), isFalse);
      expect(isWeekendIn(sat, 'IN'), isFalse);
      expect(isWeekendIn(sat, 'BD'), isTrue);
    });

    test('a one-day weekend names one day', () {
      expect(weekendDaysText('IR'), S.weekdagKort(DateTime.friday));
      expect(weekendDaysText('NL'),
          '${S.weekdagKort(DateTime.saturday)} – ${S.weekdagKort(DateTime.sunday)}');
    });
  });

  group('Danish grid wording only with the Danish grid tariff', () {
    testWidgets('contract: shown while dk_net holds, hidden once revoked',
        (t) async {
      await _contract(t);
      expect(dkGridShown(), isTrue);
      expect(find.byKey(const ValueKey('contract_dk')), findsOneWidget);
      debugSetRevokedRuleIds(const {'dk_net'});
      expect(dkGridShown(), isFalse);
      await t.pumpWidget(const SizedBox());
      await _contract(t);
      expect(find.byKey(const ValueKey('contract_dk')), findsNothing);
    });

    testWidgets('grid company list: "Weet ik niet" without the 17–21 line',
        (t) async {
      Widget app() =>
          const MaterialApp(home: Scaffold(body: GridCompanyScreen()));
      await t.pumpWidget(app());
      expect(find.text(S.contractDk), findsOneWidget);
      debugSetRevokedRuleIds(const {'dk_net'});
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(app());
      expect(find.byKey(const ValueKey('netbedrijf_weet_niet')),
          findsOneWidget);
      expect(find.text(S.contractDk), findsNothing);
    });
  });

  group('rule book sources', () {
    test('Northern Ireland: no plug-in set yet, official DESNZ source', () {
      final r = plugInRules.firstWhere((r) => r.meta.id == 'plug-gb-nir');
      expect(r.plug, isFalse);
      expect(r.meta.sourceUrl, startsWith('https://assets.publishing.service.gov.uk/'));
      // Re-read on the source on 24 December 2026.
      expect(r.meta.checked, '2026-12-24');
    });

    test('Victoria: first tariff period ends 30 June 2027', () {
      final r = tariffRules.firstWhere((r) => r.id == 'au_midday_vic');
      expect(r.meta.validUntil, '2027-06-30');
      // Link check of 24 December 2026: new source (Seniors Online), re-read.
      expect(r.meta.checked, '2026-12-24');
      expect(r.meta.inForce('2027-06-30'), isTrue);
      expect(r.meta.inForce('2027-07-01'), isFalse);
    });
  });
}
