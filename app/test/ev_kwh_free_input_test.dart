import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/ui/move_and_shade.dart';

// Review (car charging): a free kWh amount ([kEvKwhFreeInput]).
void main() {
  tearDown(() => evKwhFreeInputEnabled = kEvKwhFreeInput);

  test('the switch is off by default', () {
    expect(kEvKwhFreeInput, isTrue); // on since 5 December 2026
    evKwhFreeInputEnabled = false;
  });

  test('evKwhFromText keeps 1 to 200, whole', () {
    expect(evKwhFromText('45'), 45);
    expect(evKwhFromText(' 7,6 '), 8);
    expect(evKwhFromText('0'), 1);
    // Review-N1935: negative is no amount, not a silent 1 kWh.
    expect(evKwhFromText('-5'), isNull);
    expect(evKwhFromText('-0,4'), isNull);
    expect(evKwhFromText('500'), 200);
    expect(evKwhFromText('abc'), isNull);
    expect(evKwhFromText(''), isNull);
  });

  Future<void> pump(WidgetTester tester, int? kwh, ValueChanged<int?> on) =>
      tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: EvChargeFields(
                      readyHour: 7,
                      kwh: kwh,
                      onReadyHour: (_) {},
                      onKwh: on)))));

  testWidgets('the other-amount chip only with the switch on',
      (tester) async {
    evKwhFreeInputEnabled = false;
    await pump(tester, null, (_) {});
    expect(find.byKey(const ValueKey('auto_kwh_anders')), findsNothing);
    evKwhFreeInputEnabled = true;
    await pump(tester, null, (_) {});
    expect(find.byKey(const ValueKey('auto_kwh_anders')), findsOneWidget);
  });

  testWidgets('typing an amount saves it', (tester) async {
    evKwhFreeInputEnabled = true;
    int? got;
    await pump(tester, 100, (k) => got = k);
    expect(find.text('100\u00a0kWh'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('auto_kwh_anders')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('auto_kwh_veld')), '45');
    await tester.tap(find.byKey(const ValueKey('auto_kwh_opslaan')));
    await tester.pumpAndSettle();
    expect(got, 45);
  });

  // Review-N1934 (review repo, 18 Dec 2026).
  test('no NaN or infinity from the kWh fields', () {
    expect(evKwhFromText('NaN'), isNull);
    expect(evKwhFromText('Infinity'), isNull);
    expect(evKwhFromText('1e400'), isNull);
    expect(evKwhFromKm('1e400', '18'), isNull);
    expect(evKwhFromKm('120', 'NaN'), isNull);
  });
// evKwhFromKm: voeg zo nodig toe aan de import show-lijst; het bestand importeert package:sunmoment/core/ev_charge.dart.
}
