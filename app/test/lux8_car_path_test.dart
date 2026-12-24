// Lux-8: texts that say "change it" for the car also say where, with the
// path Settings really has (Instellingen → Apparaten → the car's group).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/safe_start_card.dart'
    show carSettingsPath, settingsPath;
import 'package:sunmoment/ui/today/ask_cards.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    useLanguage(AppLanguage.nl);
  });

  test('the path starts at Settings and names Appliances and the group', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    expect(
        carSettingsPath(s),
        settingsPath(
            S.instellingen,
            settingsPath(
                S.grpApparaten,
                s.hasPanels
                    ? S.autoBoilerWarmtepompTitel
                    : S.autoBoilerTitel(car: true, boiler: false))));
  });

  test('every language puts the path in both texts, no fixed "Car" group',
      () {
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      const p = '<<PAD>>';
      expect(S.autoTeKortPast('5', p), contains(p), reason: lang.name);
      expect(S.autoAanname(16, p), contains(p), reason: lang.name);
    }
    useLanguage(AppLanguage.nl);
    expect(S.autoTeKortPast('5', 'X'), isNot(contains('Instellingen, Auto')));
  });

  testWidgets('the appliances card: ticking the car says what it assumes '
      'and where to change it', (t) async {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: askCard(TodayAsk.appliances, s, () {})))));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('vraag_auto_aanname')), findsNothing);
    await t.tap(find.byKey(const ValueKey('vraag_auto')));
    await t.pumpAndSettle();
    expect(find.text(S.autoAanname(s.evMaxAmps, carSettingsPath(s))),
        findsOneWidget);
  });
}
