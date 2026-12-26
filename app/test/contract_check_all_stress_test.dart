// Tester gamma (30 Nov 2026): kContractCheckAll (A-20), "Past je contract
// bij je?" also for a home with panels, tried to break: with panels the
// card may not offer the plain average of the day's hours (every hour the
// same weight, while panels cover the cheap sunny hours: a saving the app
// cannot know); the panels sentence is there in every language; no
// overflow at 100 % and 200 % text in all 23 languages, right to left
// included; off-grid and a home with cheap hours of its own get no card.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/contract_check_all_stress_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/price_advice.dart' show AllInFormula;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart' show OwnTariff;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';

const _f = AllInFormula(
    taxPerKwh: 0.10, markupPerKwh: 0.02, vatPercent: 21, currency: 'EUR');

Settings _home({bool panels = true, bool hourly = true}) => Settings(
      country: Country.de,
      placeName: 'Berlin',
      lat: 52.5,
      lon: 13.4,
      hasPanels: panels,
      contract: hourly
          ? const Contract(kind: ContractKind.dynamic)
          : const Contract(
              kind: ContractKind.single, price: 0.27, currency: 'EUR'),
      dynamicContract: hourly,
      allInFormula: hourly ? _f : null,
    )..ownTariff = hourly
        ? null
        : const OwnTariff(price: 0.27, export: 0.08, currency: 'EUR');

Widget _app(Widget home, AppLanguage l, double scale) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(l.languageCode, l.countryCode),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!),
      home: Scaffold(body: SingleChildScrollView(child: home)),
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    contractCheckAllEnabled = true;
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
  });
  tearDown(() {
    contractCheckAllEnabled = false;
    useLanguage(AppLanguage.nl);
  });

  test('who gets the card', () {
    expect(showsContractCompare(_home()), isTrue);
    expect(showsContractCompare(_home(hourly: false)), isTrue);
    expect(showsContractCompare(_home(panels: false)), isTrue);
    // Cheap hours of its own: the check on the logged runs instead.
    final cheap = _home(hourly: false)
      ..contract = const Contract(
          kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]);
    expect(showsContractCompare(cheap), isFalse);
    contractCheckAllEnabled = false;
    expect(showsContractCompare(_home()), isFalse);
    expect(showsContractCompare(_home(panels: false)), isTrue);
  });

  test('a home that nets its export gets no card: the bill is netted', () {
    // An own tariff that nets without end.
    final nets = _home(hourly: false)
      ..ownTariff = const OwnTariff(
          price: 0.35, export: 0.08, netMetering: true, currency: 'EUR');
    expect(showsContractCompare(nets), isFalse);
    // The Netherlands: in December 2026 the app counts the last month of
    // netting as a gap from 2027 (not as netting without end): the card
    // is about the next contract, and from 2027 nothing nets.
    Settings nl() => Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        contract: const Contract(
            kind: ContractKind.single, price: 0.27, currency: 'EUR'));
    withClock(Clock.fixed(DateTime(2026, 12, 1, 9)),
        () => expect(showsContractCompare(nl()), isTrue));
    withClock(Clock.fixed(DateTime(2027, 2, 1, 9)),
        () => expect(showsContractCompare(nl()), isTrue));
  });

  testWidgets('with panels: no plain average of the hours to fill in',
      (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(720, 3000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(
        ContractCompareCard(settings: _home(), onOpenTariff: () async {}),
        AppLanguage.nl,
        1));
    await _settle(t);
    expect(find.byKey(const ValueKey('vergelijk_panelen')), findsOneWidget);
    expect(find.byKey(const ValueKey('vergelijk_formule')), findsNothing);
    // The way to the formula itself stays.
    expect(find.byKey(const ValueKey('vergelijk_formule_open')),
        findsOneWidget);
    // Without panels the average is offered as before.
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(
        ContractCompareCard(
            settings: _home(panels: false), onOpenTariff: () async {}),
        AppLanguage.nl,
        1));
    await _settle(t);
    expect(find.byKey(const ValueKey('vergelijk_panelen')), findsNothing);
    expect(find.byKey(const ValueKey('vergelijk_formule')), findsOneWidget);
  });

  for (final scale in [1.0, 2.0]) {
    for (final l in AppLanguage.values) {
      for (final hourly in [true, false]) {
        testWidgets('${l.name} ${scale}x ${hourly ? 'hourly' : 'one price'}: '
            'no overflow, translated', (t) async {
          useLanguage(l);
          t.view.physicalSize = const Size(720, 5000);
          t.view.devicePixelRatio = 2;
          addTearDown(t.view.reset);
          await t.pumpWidget(_app(
              ContractCompareCard(
                  settings: _home(hourly: hourly), onOpenTariff: () async {}),
              l,
              scale));
          await _settle(t);
          await t.enterText(find.byKey(const ValueKey('vergelijk_a')),
              hourly ? '0,25' : '0,22');
          await t.enterText(find.byKey(const ValueKey('vergelijk_b')),
              hourly ? '0,29' : '0,31');
          await t.pump();
          expect(t.takeException(), isNull);
          final panels = t
              .widget<Text>(find.byKey(const ValueKey('vergelijk_panelen')))
              .data!;
          expect(panels, S.vergelijkMetPanelen);
          if (l != AppLanguage.en) {
            final mine = S.vergelijkMetPanelen;
            useLanguage(AppLanguage.en);
            expect(mine, isNot(S.vergelijkMetPanelen), reason: l.name);
            useLanguage(l);
          }
          final out = t
              .widget<Text>(find.byKey(const ValueKey('vergelijk_uitkomst')))
              .data!;
          expect(out, isNotEmpty);
          expect(out, isNot(contains(r'$')));
        });
      }
    }
  }
}
