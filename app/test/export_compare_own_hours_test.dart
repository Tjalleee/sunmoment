// 8 December 2026: "Teruglevering vergelijken" also for homes with own
// cheap hours. Export pay and feed-in costs do not depend on one price,
// cheap hours or hourly prices, so the export part of "Past je contract
// bij je?" stands apart from the price comparison. Reached from Settings,
// a button in Je besparing and the contract-end card; no new card. Paid
// the hourly price for export: one honest line, no sum.
//
//   cd app && TZ=UTC flutter test test/export_compare_own_hours_test.dart
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart'
    show NoMoney, OwnTariff, zoneNettingHere;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today/contract_end_card.dart';

/// Netting up to and including 2026, as for every Dutch home.
const _nets2026 = OwnTariff(
    price: 0.27,
    export: 0.05,
    exportCost: 0.10,
    netMetering: true,
    nettingEndsYear: 2026,
    currency: 'EUR');

/// Germany, own answer "Ik saldeer", with cheap hours of its own: it
/// nets ([NoMoney.netting]).
Settings _deNets() => Settings(
      country: Country.de,
      placeName: 'Berlin',
      lat: 52.5,
      lon: 13.4,
      hasPanels: true,
      contract: const Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(22 * 60, 6 * 60)],
          price: 0.30,
          currency: 'EUR'),
      ownTariff: const OwnTariff(
          price: 0.30, export: 0.08, netMetering: true, currency: 'EUR'),
      exportedKwhLastYear: 2000,
    );

/// Dubbeltarief: cheap from 23:00 to 7:00, with panels.
Settings _dubbel({OwnTariff own = _nets2026}) => Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: true,
      contract: const Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(23 * 60, 7 * 60)],
          price: 0.27,
          currency: 'EUR'),
      ownTariff: own,
      exportedKwhLastYear: 2000,
    );

/// An hourly contract, paid the hourly price for export.
Settings _hourlyExport() => Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: true,
      dynamicContract: true,
      exportHourly: true,
      contract: const Contract(kind: ContractKind.dynamic, currency: 'EUR'),
      ownTariff: const OwnTariff(price: 0.27, export: 0.05, currency: 'EUR'),
      exportedKwhLastYear: 2000,
    );

Settings _kerala({String adm = 'IN-KL'}) => Settings(
      country: Country.world,
      placeName: 'Kochi',
      lat: 9.9,
      lon: 76.3,
      placeCc: 'IN',
      placeAdm: adm,
      placeTz: 'Asia/Kolkata',
      hasPanels: true,
      contract: const Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(22 * 60, 6 * 60)],
          price: 7,
          currency: 'INR'),
    );

/// After netting ends (NL, 1 January 2027).
final _jan2027 = DateTime.utc(2027, 1, 15, 9);

/// Still netting.
final _dec2026 = DateTime.utc(2026, 12, 8, 9);

Future<T> _at<T>(DateTime utc, Future<T> Function() body) =>
    withClock(Clock.fixed(utc), body);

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
      home: home,
    );

/// Pumps until [done] holds; bounded by a minute of real time.
Future<void> _until(WidgetTester t, FutureOr<bool> Function() done) async {
  final watch = Stopwatch()..start();
  await t.pump();
  while (watch.elapsed < const Duration(minutes: 1)) {
    if (await t.runAsync(() async => await done()) ?? false) break;
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
  await t.pump(const Duration(milliseconds: 50));
}

final _card = find.byKey(const ValueKey('contract_vergelijk'));
final _out = find.byKey(const ValueKey('terug_vergelijk_uitkomst'));
final _pay = find.byKey(const ValueKey('terug_vergelijk_vergoeding'));
final _line = find.byKey(const ValueKey('terug_vergelijk_uurprijs'));
final _endButton = find.byKey(const ValueKey('contract_einde_terug'));
final _savingsButton = find.byKey(const ValueKey('terug_vergelijk_open'));
final _settingsLink = find.byKey(const ValueKey('contract_vergelijk_open'));

void main() {
  setUp(() {
    contractCheckAllEnabled = true;
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
  });
  tearDown(() {
    contractCheckAllEnabled = kContractCheckAll;
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  group('who gets the export part', () {
    test('dubbeltarief: the export part, in 2027 and already now', () {
      final s = _dubbel();
      expect(compareKindFor(s), isNull);
      withClock(Clock.fixed(_jan2027), () {
        expect(showsExportCompare(s), isTrue);
        expect(showsExportHourlyLine(s), isFalse);
        // The price comparison itself stays the runs-based check.
        expect(showsContractCompare(s), isFalse);
      });
      // The Netherlands nets until 2027 by law; the app counts that as
      // money from 2027 (not NoMoney.netting), as for one price since C2.
      withClock(Clock.fixed(_dec2026), () {
        expect(s.savings.none, isNot(NoMoney.netting));
        expect(showsExportCompare(s), isTrue);
      });
    });

    test('netting with own cheap hours: nothing', () {
      final nets = _deNets();
      expect(compareKindFor(nets), isNull);
      expect(nets.savings.none, NoMoney.netting);
      expect(showsExportCompare(nets), isFalse);
      expect(showsExportHourlyLine(nets), isFalse);
    });

    test('netting per time block (Kerala): nothing', () {
      expect(showsExportCompare(_kerala()), isFalse);
      expect(showsExportHourlyLine(_kerala()), isFalse);
      final k = _kerala();
      expect(
          zoneNettingHere(k.country, k.placeCc,
              adm: k.placeAdm, town: k.ruleTown),
          isTrue);
    });

    test('without the switch, panels or the grid: nothing', () {
      withClock(Clock.fixed(_jan2027), () {
        expect(showsExportCompare(_dubbel()..hasPanels = false), isFalse);
        contractCheckAllEnabled = false;
        expect(showsExportCompare(_dubbel()), isFalse);
      });
    });

    test('paid the hourly price for export: the line, no sum', () {
      final s = _hourlyExport();
      expect(s.exportHourlyHere, isTrue);
      expect(showsExportCompare(s), isFalse);
      expect(showsExportHourlyLine(s), isTrue);
      // The hourly price comparison stays.
      expect(compareKindFor(s), CompareKind.hourly);
      expect(showsContractCompare(s), isTrue);
    });

    test('one price and hourly prices with a fixed export pay: unchanged', () {
      const own = OwnTariff(price: 0.27, export: 0.05, currency: 'EUR');
      final one = _dubbel(own: own)
        ..contract = const Contract(
            kind: ContractKind.single, price: 0.27, currency: 'EUR');
      expect(compareKindFor(one), CompareKind.onePrice);
      expect(showsExportCompare(one), isTrue);
      final hourly = _hourlyExport()..exportHourly = false;
      expect(showsExportCompare(hourly), isTrue);
      expect(showsExportHourlyLine(hourly), isFalse);
    });
  });

  testWidgets('dubbeltarief 2027: the screen has only the export part',
      (t) async {
    await _at(_jan2027, () async {
      useLanguage(AppLanguage.nl);
      t.view.physicalSize = const Size(720, 4000);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(
          ContractCompareScreen(settings: _dubbel()), AppLanguage.nl, 1));
      await _until(t, () => _out.evaluate().isNotEmpty);
      expect(_card, findsOneWidget);
      // No price part: none of its fields or lines.
      expect(find.byKey(const ValueKey('vergelijk_a')), findsNothing);
      expect(find.byKey(const ValueKey('vergelijk_uitkomst')), findsNothing);
      expect(find.text(S.vergelijkGrens), findsNothing);
      expect(find.text(S.contractKijkTerugOpen), findsOneWidget);
      await t.enterText(_pay, '0,07');
      await t.enterText(
          find.byKey(const ValueKey('terug_vergelijk_kosten')), '0,05');
      await t.pump();
      expect(t.widget<Text>(_out).data,
          S.terugVergelijkAnder(S.decimal(2000, digits: 0),
              S.moneyEstimate('EUR', 140, digits: 0)));
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('dubbeltarief 2027: Settings links to "Teruglevering '
      'vergelijken"; netting: no link', (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await _at(_jan2027, () async {
      await t.pumpWidget(
          _app(SettingsScreen(settings: _dubbel()), AppLanguage.nl, 1));
      await t.pumpAndSettle();
      expect(_settingsLink, findsOneWidget);
      expect(
          find.descendant(
              of: _settingsLink,
              matching: find.text(S.contractKijkTerugOpen)),
          findsOneWidget);
      await t.ensureVisible(_settingsLink);
      await t.tap(_settingsLink);
      await _until(t, () => _out.evaluate().isNotEmpty);
      expect(find.byType(ContractCompareScreen), findsOneWidget);
      expect(_pay, findsOneWidget);
    });
    await t.pumpWidget(const SizedBox());
    await _at(_jan2027, () async {
      await t.pumpWidget(
          _app(SettingsScreen(settings: _deNets()), AppLanguage.nl, 1));
      await t.pumpAndSettle();
      expect(_settingsLink, findsNothing);
    });
  });

  testWidgets('dubbeltarief 2027: Je besparing has the button; netting: not',
      (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(1080, 6000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await _at(_jan2027, () async {
      await t.pumpWidget(_app(
          SavingsScreen(settings: _dubbel(), log: SunLog(const [])),
          AppLanguage.nl,
          1));
      await _until(t, () => _savingsButton.evaluate().isNotEmpty);
      expect(_savingsButton, findsOneWidget);
      // No new card: not the compare card itself.
      expect(_card, findsNothing);
      await t.ensureVisible(_savingsButton);
      await t.tap(_savingsButton);
      await _until(t, () => _out.evaluate().isNotEmpty);
      expect(find.byType(ContractCompareScreen), findsOneWidget);
    });
    await t.pumpWidget(const SizedBox());
    await _at(_jan2027, () async {
      await t.pumpWidget(_app(
          SavingsScreen(settings: _deNets(), log: SunLog(const [])),
          AppLanguage.nl,
          1));
      for (var i = 0; i < 10; i++) {
        await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)));
        await t.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(SavingsScreen), findsOneWidget);
      expect(_savingsButton, findsNothing);
    });
  });

  testWidgets('dubbeltarief 2027: the contract-end card opens the part',
      (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(720, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await _at(_jan2027, () async {
      await t.pumpWidget(_app(
          Scaffold(
              body: ContractEndCard(
                  settings: _dubbel(), end: DateTime(2027, 2, 15))),
          AppLanguage.nl,
          1));
      expect(_endButton, findsOneWidget);
      await t.tap(_endButton);
      await _until(t, () => _out.evaluate().isNotEmpty);
      expect(find.byType(ContractCompareScreen), findsOneWidget);
    });
    await t.pumpWidget(const SizedBox());
    await _at(_jan2027, () async {
      await t.pumpWidget(_app(
          Scaffold(
              body: ContractEndCard(
                  settings: _deNets(), end: DateTime(2027, 2, 15))),
          AppLanguage.nl,
          1));
      expect(_endButton, findsNothing);
    });
  });

  testWidgets('paid the hourly price for export: one line, no fields, no '
      'contract-end button', (t) async {
    useLanguage(AppLanguage.nl);
    t.view.physicalSize = const Size(720, 4000);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(
        ContractCompareScreen(settings: _hourlyExport()), AppLanguage.nl, 1));
    await _until(t, () => _card.evaluate().isNotEmpty);
    expect(_line, findsOneWidget);
    expect(t.widget<Text>(_line).data, S.terugVergelijkUurprijs);
    expect(_pay, findsNothing);
    expect(_out, findsNothing);
    // The hourly price part stays.
    expect(find.byKey(const ValueKey('vergelijk_uitkomst')), findsOneWidget);

    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(_app(
        Scaffold(
            body: ContractEndCard(
                settings: _hourlyExport(), end: DateTime(2027, 1, 10))),
        AppLanguage.nl,
        1));
    expect(find.byKey(const ValueKey('contract_einde_kaart')), findsOneWidget);
    expect(_endButton, findsNothing);
  });

  for (final l in AppLanguage.values) {
    testWidgets('${l.name} 200 % on a 360-dp phone: own hours and the '
        'hourly line', (t) async {
      useLanguage(l);
      t.view.physicalSize = const Size(1080, 30000);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await _at(_jan2027, () async {
        await t.pumpWidget(
            _app(ContractCompareScreen(settings: _dubbel()), l, 2));
        await _until(t, () => _out.evaluate().isNotEmpty);
        await t.enterText(_pay, '0,07');
        await t.pump();
        expect(t.takeException(), isNull, reason: l.name);
        await t.pumpWidget(const SizedBox());
        await t.pumpWidget(_app(
            SavingsScreen(settings: _dubbel(), log: SunLog(const [])), l, 2));
        await _until(t, () => _savingsButton.evaluate().isNotEmpty);
        expect(_savingsButton, findsOneWidget, reason: l.name);
        expect(t.takeException(), isNull, reason: l.name);
      });
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
          _app(ContractCompareScreen(settings: _hourlyExport()), l, 2));
      await _until(t, () => _line.evaluate().isNotEmpty);
      expect(t.takeException(), isNull, reason: l.name);
      if (l != AppLanguage.en) {
        final mine = S.terugVergelijkUurprijs;
        useLanguage(AppLanguage.en);
        expect(mine, isNot(S.terugVergelijkUurprijs), reason: l.name);
        useLanguage(l);
      }
    });
  }
}
