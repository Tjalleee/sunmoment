// 7.2.1 and 7.10.1: the plug-in battery's explanation names the assumed
// power; the online list says the home network is not in it.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/batterij_teksten_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/core/battery.dart' show BatteryHouse;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/net_log_screen.dart';
import 'package:sunmoment/ui/why_text.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('7.2.1: only the plug-in battery names the assumed power', () {
    final home = batteryExplanation();
    final plug = batteryExplanation(
        BatteryHouse.none, Settings.defaultPlugBatteryKw);
    expect(home.contains(S.accuStekkerAanname(null)), isFalse);
    expect(plug, startsWith(home));
    expect(plug, isNot(home));
    // A power the user chose is not called the app's.
    final own = batteryExplanation(BatteryHouse.none,
        Settings.defaultPlugBatteryKw + 0.4);
    expect(own, endsWith(S.accuStekkerAanname(null)));
  });

  testWidgets('7.10.1: the home network line only with a device', (t) async {
    await t.pumpWidget(const MaterialApp(home: NetLogScreen(hasDevice: true)));
    await t.pumpAndSettle();
    expect(find.text(S.onlineThuisnetwerk), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(const MaterialApp(home: NetLogScreen(hasDevice: false)));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('online_thuisnetwerk')), findsNothing);
  });
}
