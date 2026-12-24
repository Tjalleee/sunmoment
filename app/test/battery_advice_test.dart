// Battery review (2026-12, kBatteryAdviceCard): the card on Today when
// Android limits the app's battery use, before a message is missed.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/top10_cards.dart';
import 'package:sunmoment/ui/today/card_budget.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    batteryAdviceCardEnabled = true;
  });
  tearDown(() => batteryAdviceCardEnabled = kBatteryAdviceCard);

  final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
  Future<bool?> limited() async => false;
  Future<bool?> free() async => true;
  Future<bool?> unknown() async => null;

  test('on since 5 December 2026', () {
    expect(kBatteryAdviceCard, isTrue);
  });

  test('due only while the phone limits the app, once', () async {
    expect(await batteryAdviceDue(s, unrestricted: free), isFalse);
    expect(await batteryAdviceDue(s, unrestricted: unknown), isFalse);
    expect(await batteryAdviceDue(s, unrestricted: limited), isTrue);
    await closeBatteryAdvice();
    expect(await batteryAdviceDue(s, unrestricted: limited), isFalse);
  });

  test('not without a daily message, nor with the switch off', () async {
    final quiet = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..morningNotification = false
      ..eveningNotification = false;
    expect(await batteryAdviceDue(quiet, unrestricted: limited), isFalse);
    batteryAdviceCardEnabled = false;
    expect(await batteryAdviceDue(s, unrestricted: limited), isFalse);
  });

  test('a card in the recovery group', () {
    expect(BoxCard.batteryAdvice.group, BoxGroup.recovery);
  });

  testWidgets('"Niet nu" closes it', (tester) async {
    var closed = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: BatteryAdviceCard(onClose: () => closed++))));
    expect(find.text(S.batterijVooraf), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('batterij_vooraf_later')));
    expect(closed, 1);
  });
}
