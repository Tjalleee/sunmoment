import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart' show Appliance;
import 'package:sunmoment/devices/smart_plug.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/tibber_prices.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/detail_number_field.dart';
import 'package:sunmoment/ui/latin_digits.dart';
import 'package:sunmoment/ui/move_and_shade.dart';
import 'package:sunmoment/ui/off_grid_fields.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/smart_plug_screen.dart';

// Group S, round 4 (22 Dec 2026): every input field with empty, zero,
// negative, huge, comma and point, other digits, units pasted along and
// direction marks; the same rule for fields that ask the same.
void main() {
  group('DetailNumberField', () {
    testWidgets('a number outside the range stays with its error',
        (t) async {
      double? v = 2;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: StatefulBuilder(
                  builder: (c, ss) => DetailNumberField(
                      label: 'L',
                      helper: 'h',
                      suffix: 'kW',
                      value: v,
                      min: 0.1,
                      max: 50,
                      onChanged: (x) => ss(() => v = x))))));
      final field = find.byType(TextField);
      await t.enterText(field, '3');
      await t.pump();
      expect(v, 3);
      // Typed on: "36" and "360" are outside 0,1..50.
      await t.enterText(field, '360');
      await t.pump();
      final tf = t.widget<TextField>(field);
      expect(v, isNull);
      expect(tf.controller!.text, '360');
      expect(tf.decoration!.errorText, isNotNull);
      // Corrected: counts again.
      await t.enterText(field, '3,6');
      await t.pump();
      expect(v, 3.6);
      expect(t.widget<TextField>(field).decoration!.errorText, isNull);
    });
  });

  test('a range of five digits and more is grouped', () {
    expect(DetailNumberField.boundText(30000), isNot('30000'));
    expect(DetailNumberField.boundText(30000).replaceAll(RegExp(r'\D'), ''),
        '30000');
    expect(DetailNumberField.boundText(2000), '2000');
    expect(DetailNumberField.boundText(0.3), DetailNumberField.textOf(0.3));
  });

  group('yearly kWh and exported kWh', () {
    test('a number outside the range says the range', () {
      expect(yearlyKwhError(''), isNull);
      expect(yearlyKwhError('3500'), isNull);
      expect(yearlyKwhError('abc'), S.jaarOpbrengstFout);
      final range = yearlyKwhError('50');
      expect(range, isNot(S.jaarOpbrengstFout));
      expect(range, contains('100'));
      expect(yearlyKwhError('2000000'), range);
      // "1e3" pasted in is no number (it counted as 1000).
      expect(parseYearlyKwh('1e3'), isNull);
      expect(yearlyKwhError('1e3'), S.jaarOpbrengstFout);
    });

    test('the export reads what the yearly yield reads', () {
      expect(parseExportedKwh('3500 kWh'), 3500);
      expect(parseExportedKwh("3'500"), 3500);
      expect(parseExportedKwh('3.500,0'), 3500);
      expect(parseExportedKwh('3.500'), 3500);
      expect(parseExportedKwh('2.5'), isNull);
      expect(parseExportedKwh('0'), isNull);
      expect(parseExportedKwh('-5'), isNull);
      expect(parseExportedKwh('1e3'), isNull);
      expect(exportedKwhError('3500'), isNull);
      expect(exportedKwhError('abc'), S.jaarOpbrengstFout);
      expect(exportedKwhError('2,5'), S.jaarOpbrengstFout);
      expect(exportedKwhError('0'), isNot(S.jaarOpbrengstFout));
      expect(exportedKwhError('200000'), exportedKwhError('0'));
    });
  });

  group('off-grid', () {
    test('only a unit after the number goes', () {
      expect(parseOffGridNumber('5 kWp'), 5);
      expect(parseOffGridNumber('430W'), 430);
      expect(parseOffGridNumber('2,5 kWh'), 2.5);
      expect(parseOffGridNumber('200 Ah'), 200);
      expect(parseOffGridNumber('1.200 W', whole: true), 1200);
      expect(parseOffGridNumber('1e3'), isNull, reason: 'was 13');
      expect(parseOffGridNumber('1e999'), isNull, reason: 'was 1999');
      expect(parseOffGridNumber('-5'), isNull);
      expect(parseOffGridNumber(''), isNull);
    });

    testWidgets('a saved battery shows as it was typed', (t) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: OffGridFields(
                      value: const OffGrid(batteryKwh: 2.75),
                      onChanged: (_) {})))));
      final kwh = t.widget<TextField>(find.byKey(const ValueKey('offgrid_kwh')));
      expect(kwh.controller!.text, trimmedDecimal(2.75));
      expect(DetailNumberField.parse(kwh.controller!.text), 2.75);
    });

    testWidgets('switching on does not cut a number outside the range',
        (t) async {
      OffGrid? got = const OffGrid();
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: StatefulBuilder(
                  builder: (c, ss) => SingleChildScrollView(
                      child: OffGridFields(
                          value: got,
                          onChanged: (v) => ss(() => got = v)))))));
      await t.enterText(find.byKey(const ValueKey('offgrid_kwh')), '5000');
      await t.pump();
      await t.tap(find.byKey(const ValueKey('offgrid_aan')));
      await t.pump();
      expect(got, isNull);
      await t.tap(find.byKey(const ValueKey('offgrid_aan')));
      await t.pump();
      expect(got!.batteryKwh, OffGrid.defaultBatteryKwh,
          reason: 'not 1000, the top of the range');
    });
  });

  testWidgets('the estimate says when hours a day pass 24', (t) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: OffGridFields(
                    value: const OffGrid(), onChanged: (_) {})))));
    await t.tap(find.byKey(const ValueKey('offgrid_schatten')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const ValueKey('schat_w0')), '100');
    await t.enterText(find.byKey(const ValueKey('schat_h0')), '30');
    await t.pump();
    expect(find.text(S.detailBereik('0', '24', S.uurEenheid)), findsOneWidget);
    await t.enterText(find.byKey(const ValueKey('schat_h0')), '20');
    await t.pump();
    expect(find.text(S.detailBereik('0', '24', S.uurEenheid)), findsNothing);
  });

  group('own tariff in pence', () {
    test('GBP and AUD count a number in pence, as the contract does', () {
      final p = ownTariffAmount('24.5', 'GBP', kind: OwnAmountKind.price);
      expect(p.value, closeTo(0.245, 1e-9));
      expect(p.pence, isTrue);
      expect(p.bad, isFalse);
      final x = ownTariffAmount('4.1', 'GBP',
          kind: OwnAmountKind.export, priceText: '24.5');
      expect(x.value, closeTo(0.041, 1e-9));
      expect(x.pence, isTrue);
      final t = tariffFromFields('24.5', '4.1', 'GBP')!;
      expect(t.price, closeTo(0.245, 1e-9));
      expect(t.export, closeTo(0.041, 1e-9));
      // As typed in pounds: unchanged.
      final pounds = tariffFromFields('0.245', '0.15', 'GBP')!;
      expect(pounds.price, 0.245);
      expect(pounds.export, 0.15);
    });

    test('elsewhere a number in cents stays an error with a suggestion', () {
      final p = ownTariffAmount('7', 'EUR',
          kind: OwnAmountKind.export, priceText: '0,30');
      expect(p.bad, isTrue);
      expect(p.meant, closeTo(0.07, 1e-9));
      expect(p.value, isNull);
      expect(tariffFromFields('0,30', '7', 'EUR')!.export, isNull);
      expect(ownTariffAmount('', 'EUR', kind: OwnAmountKind.price).bad,
          isFalse);
      // Without a price (the savings card's export fields): "7" is no
      // export pay of €7 per kWh.
      final alone = ownTariffAmount('7', 'EUR', kind: OwnAmountKind.export);
      expect(alone.bad, isTrue);
      expect(alone.meant, closeTo(0.07, 1e-9));
      expect(ownTariffAmount('0', 'EUR', kind: OwnAmountKind.export).value, 0);
      expect(
          ownTariffAmount('0,07', 'EUR', kind: OwnAmountKind.export).value,
          0.07);
    });
  });

  test('an amount a year with its currency or thousands and cents', () {
    expect(parseYearAmount('€120'), 120);
    expect(parseYearAmount('120 kr.'), 120);
    expect(parseYearAmount('CHF 85.50'), 85.5);
    expect(parseYearAmount('1.234,50'), 1234.5);
    expect(parseYearAmount('1,234.50'), 1234.5);
    expect(parseYearAmount('1.200'), 1200);
    expect(parseYearAmount('-5'), isNull);
    expect(parseYearAmount('€'), isNull);
  });

  group('the car', () {
    test('units along, no exponent, km in thousands', () {
      expect(evKwhFromText('45 kWh'), 45);
      expect(evKwhFromText('1e3'), isNull, reason: 'was 200');
      expect(evKwhFromKm('120 km', '18 kWh/100 km'), 22);
      expect(evKwhFromKm('1.200', '15'), 180, reason: 'was 1 (1,2 km)');
      expect(evKwhFromKm('٣٠٠', '٢٠'), 60);
      expect(evKmNumber('1e3'), isNull);
    });

    Future<void> pump(WidgetTester tester, ValueChanged<int?> on) =>
        tester.pumpWidget(MaterialApp(
            home: Scaffold(
                body: SingleChildScrollView(
                    child: EvChargeFields(
                        readyHour: 7,
                        kwh: 20,
                        onReadyHour: (_) {},
                        onKwh: on)))));

    testWidgets('a kWh that is no number says so and stays open',
        (tester) async {
      evKwhFreeInputEnabled = true;
      addTearDown(() => evKwhFreeInputEnabled = kEvKwhFreeInput);
      int? got;
      await pump(tester, (k) => got = k);
      await tester.tap(find.byKey(const ValueKey('auto_kwh_anders')));
      await tester.pumpAndSettle();
      final field = find.byKey(const ValueKey('auto_kwh_veld'));
      await tester.enterText(field, 'abc');
      await tester.tap(find.byKey(const ValueKey('auto_kwh_opslaan')));
      await tester.pumpAndSettle();
      expect(field, findsOneWidget);
      expect(find.text(S.detailBereik('1', '200', 'kWh')), findsOneWidget);
      expect(got, isNull);
      // The keyboard's key saves.
      await tester.enterText(field, '45');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(field, findsNothing);
      expect(got, 45);
    });

    testWidgets('km and use: the empty field says so, done saves',
        (tester) async {
      int? got;
      await pump(tester, (k) => got = k);
      await tester.tap(find.byKey(const ValueKey('auto_kwh_km')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('auto_km_veld')), '200');
      await tester.tap(find.byKey(const ValueKey('auto_km_opslaan')));
      await tester.pumpAndSettle();
      expect(find.text(S.sGetalGroterDanNul), findsOneWidget);
      expect(got, isNull);
      await tester.enterText(
          find.byKey(const ValueKey('auto_verbruik_veld')), '18');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(got, 36);
    });
  });

  group('direction marks pasted along', () {
    test('latinDigits leaves them out', () {
      expect(latinDigits('\u200F٢٫٥'), '2,5');
      expect(latinDigits('\u2066350\u2069'), '350');
      expect(latinDigits('3\u200B500'), '3500');
      expect(latinDigits('350'), '350');
    });

    test('the formatter keeps the cursor after the same digit', () {
      const f = LatinDigitsFormatter();
      final out = f.formatEditUpdate(
          TextEditingValue.empty,
          const TextEditingValue(
              text: '\u200E12\u200E3',
              selection: TextSelection.collapsed(offset: 5)));
      expect(out.text, '123');
      expect(out.selection.baseOffset, 3);
      final mid = f.formatEditUpdate(
          TextEditingValue.empty,
          const TextEditingValue(
              text: '\u200E12\u200E3',
              selection: TextSelection.collapsed(offset: 3)));
      expect(mid.selection.baseOffset, 2);
    });
  });

  test('a house name of invisible characters is no name', () {
    expect(Houses.cleanName('\u200E\u200F '), isEmpty);
    expect(Houses.cleanName(' Huis\u200F '), 'Huis');
  });

  test('the own price link pasted with text around it', () {
    final login = TibberLogin('v', 'st8', Uri.parse('https://example.org'));
    expect(
        tibberCodeFrom(
            'Hier:\n$kTibberRedirectUri?code=abc&state=st8 (klaar)', login),
        'abc');
    expect(
        tibberCodeFrom(' $kTibberRedirectUri?code=abc&state=st8\n', login),
        'abc');
  });

  testWidgets('a plug address left with the back button is kept',
      (t) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    await SmartPlugs.set('wasmachine', '');
    await t.pumpWidget(MaterialApp(
        home: Builder(
            builder: (c) => TextButton(
                onPressed: () => Navigator.push(
                    c,
                    MaterialPageRoute<void>(
                        builder: (_) => const SmartPlugScreen(
                            appliances: [Appliance.washer]))),
                child: const Text('open')))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.enterText(
        find.byKey(const ValueKey('stekker_wasmachine')), '192.168.1.40');
    await t.pageBack();
    await t.pumpAndSettle();
    expect(SmartPlugs.hosts.value['wasmachine'], '192.168.1.40');
  });
}
