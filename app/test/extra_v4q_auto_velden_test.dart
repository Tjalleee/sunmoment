// Group Q (round 4, 22 Dec 2026): the car's kWh dialogs save only what
// they can keep; an empty or unreadable field no longer closes the
// dialog without a word.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v4q_auto_velden_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/move_and_shade.dart' show EvChargeFields;

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => evKwhFreeInputEnabled = kEvKwhFreeInput);

  Future<List<int?>> pump(WidgetTester t) async {
    final got = <int?>[];
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: EvChargeFields(
                    readyHour: 7,
                    kwh: null,
                    onReadyHour: (_) {},
                    onKwh: got.add)))));
    return got;
  }

  // Merged with group S (round 4): "Opslaan" stays tappable; a field
  // without a usable number says so and the dialog stays open.
  Future<void> refused(WidgetTester t, String key, List<int?> got) async {
    await t.tap(find.byKey(ValueKey(key)));
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey(key)), findsOneWidget); // still open
    expect(got, isEmpty);
  }

  testWidgets('km and use: saved only once both give a charge', (t) async {
    final got = await pump(t);
    await t.ensureVisible(find.byKey(const ValueKey('auto_kwh_km')));
    await t.tap(find.byKey(const ValueKey('auto_kwh_km')));
    await t.pumpAndSettle();
    await refused(t, 'auto_km_opslaan', got);
    await t.enterText(find.byKey(const ValueKey('auto_km_veld')), '120');
    await t.pump();
    await refused(t, 'auto_km_opslaan', got); // no use yet
    await t.enterText(find.byKey(const ValueKey('auto_verbruik_veld')), '0');
    await t.pump();
    await refused(t, 'auto_km_opslaan', got); // 0 kWh/100 km
    await t.enterText(find.byKey(const ValueKey('auto_verbruik_veld')), '17,5');
    await t.pump();
    await t.tap(find.byKey(const ValueKey('auto_km_opslaan')));
    await t.pumpAndSettle();
    expect(got, [21]);
  });

  testWidgets('the own kWh: saved only with a number', (t) async {
    evKwhFreeInputEnabled = true;
    final got = await pump(t);
    final own = find.byKey(const ValueKey('auto_kwh_anders'));
    await t.ensureVisible(own);
    await t.tap(own);
    await t.pumpAndSettle();
    await refused(t, 'auto_kwh_opslaan', got);
    await t.enterText(find.byKey(const ValueKey('auto_kwh_veld')), '-3');
    await t.pump();
    await refused(t, 'auto_kwh_opslaan', got);
    await t.enterText(find.byKey(const ValueKey('auto_kwh_veld')), '42');
    await t.pump();
    await t.tap(find.byKey(const ValueKey('auto_kwh_opslaan')));
    await t.pumpAndSettle();
    expect(got, [42]);
  });
}
