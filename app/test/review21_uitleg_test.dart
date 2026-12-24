// Review 21 (area "Uitleg Waarom?, FAQ, regelboek en aannames"): the
// assumptions screen's new lines and labels, the rule book's dk_net for an
// hourly contract in Denmark, its headings and "Klopt dit niet?" for a
// screen reader, and the FAQ's Dutch answer only for a Dutch home.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/review21_uitleg_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/rules_screen.dart';

Settings _home() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
  });

  group('21.2.1 balcony set', () {
    test('without its own power: the limit, said as the limit', () {
      final s = _home()..plugInSolar = true;
      final row = assumptionRows(s).firstWhere(
          (r) => r.text == S.aannameStekkerset(S.watt(s.plugInCapWatts),
              limit: true));
      expect(row.own, isFalse);
      expect(row.text, contains('niet het vermogen van je eigen set'));
    });
    test('with its own power: the user\'s', () {
      final s = _home()
        ..plugInSolar = true
        ..plugInWatts = 400;
      final row = assumptionRows(s)
          .firstWhere((r) => r.text == S.aannameStekkerset(S.watt(400)));
      expect(row.own, isTrue);
    });
    test('a roof has no balcony line', () {
      expect(
          assumptionRows(_home())
              .any((r) => r.text.startsWith('Balkonset')),
          isFalse);
    });
  });

  group('21.12.1 / 21.1.1 labels', () {
    test('a sourced line says so; the way starts at Settings', () {
      final rows = assumptionRows(_home());
      final sourced = rows.firstWhere((r) => r.sourced);
      expect(assumptionLabel(sourced), S.aannameBron);
      for (final r in rows.where((r) => r.where != null)) {
        expect(assumptionLabel(r), contains('${S.instellingen} → '));
      }
      for (final r in rows) {
        expect(assumptionLabel(r), isNotEmpty);
      }
    });
    testWidgets('no empty grey line on the screen', (t) async {
      await t.pumpWidget(MaterialApp(home: AssumptionsScreen(settings: _home())));
      await t.pumpAndSettle();
      expect(find.text(S.aannameBron), findsWidgets);
      expect(find.text(''), findsNothing);
    });
  });

  group('21.3.1 home in the daytime', () {
    test('the app\'s own answer until changed', () {
      final row = assumptionRows(_home())
          .firstWhere((r) => r.text == S.aannameOverdagThuis(true, null));
      expect(row.own, isFalse);
      expect(row.where, contains(S.grpThuisWeg));
    });
    test('away, home again at 17:00: the user\'s own', () {
      final s = _home()
        ..rhythm = HomeRhythm(someoneHome: false, homecomingHour: 17);
      final row = assumptionRows(s)
          .firstWhere((r) => r.text.startsWith('Overdag thuis: nee'));
      expect(row.text, contains('17:00'));
      expect(row.own, isTrue);
    });
  });

  group('21.11.1 dishwasher kWh', () {
    test('only with a dishwasher; own follows the input', () {
      final with_ = _home()
        ..applianceIds = {Appliance.washer.id, Appliance.dishwasher.id};
      final row = assumptionRows(with_).firstWhere(
          (r) => r.text == S.kwhVaatwasser(S.decimal(kDishwasherRunKwh, digits: 2)));
      expect(row.own, isFalse);
      with_.dishwasherRunKwh = 1.1;
      expect(
          assumptionRows(with_)
              .firstWhere((r) => r.text == S.kwhVaatwasser(S.decimal(1.1, digits: 2)))
              .own,
          isTrue);
      final without = _home()..applianceIds = {Appliance.washer.id};
      expect(
          assumptionRows(without).any((r) => r.text.contains('vaatwasser')),
          isFalse);
    });
  });

  test('21.6.1 Denmark with hourly prices: the rule book names dk_net', () {
    withClock(Clock.fixed(DateTime.utc(2026, 12, 11, 12)), () {
      final s = Settings(
          placeName: 'Aarhus',
          lat: 56.15,
          lon: 10.2,
          country: Country.dk,
          dynamicContract: true);
      expect(s.ruleTariffId, 'dk_net');
      expect(_home().ruleTariffId, isNull);
    });
  });

  testWidgets('21.8.1 / 21.8.2 headings and the rule in "Klopt dit niet?"',
      (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    final handle = t.ensureSemantics();
    final s = Settings(
        placeName: 'Luxembourg', lat: 49.61, lon: 6.13, country: Country.lu);
    await withClock(Clock.fixed(DateTime.utc(2026, 11, 23, 11)), () async {
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('nl')],
        locale: const Locale('nl'),
        home: RulesScreen(settings: s),
      ));
      await t.pumpAndSettle();
    });
    expect(
        find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.header == true),
        findsWidgets);
    expect(
        find.bySemanticsLabel(
            RegExp('^${RegExp.escape(S.regelKloptNiet)} .+')),
        findsWidgets);
    handle.dispose();
  });

  test('21.5.1 the Dutch hourly-price answer only for a Dutch home', () {
    final today = DateTime(2026, 12, 11);
    String q(List<FaqItem> l) => l[faqNlDynamicIndex.$1].$2.join(' ');
    expect(q(faqFor(AppLanguage.de, today: today, country: Country.de)),
        isNot(contains('Niederlanden')));
    expect(q(faqFor(AppLanguage.de, today: today, country: Country.nl)),
        contains('Niederlanden'));
    expect(q(faqFor(AppLanguage.nl, today: today, country: Country.nl)),
        contains('Nederland'));
  });
}
