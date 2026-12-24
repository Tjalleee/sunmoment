// The car's assumption (1 phase, the default amps) says where Settings
// changes it, on both ask cards; in the US it does not ask about phases.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/car_boiler_group.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';

Settings _s({String? cc, Set<String> asks = const {}}) =>
    Settings(placeName: 'X', lat: 52.1, lon: 5.1)
      ..placeCc = cc
      ..openAsks = {...asks};

Future<void> _pump(WidgetTester t, TodayAsk ask, Settings s) async {
  await t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(child: askCard(ask, s, () {})))));
  await t.pumpAndSettle();
}

void main() {
  test('the text names the full Settings path to the car group', () {
    final s = _s(cc: 'NL');
    final line = carAssumption(s);
    expect(line, contains(S.instellingen));
    expect(line, contains(S.grpApparaten));
    expect(line, contains(carGroupTitle(s)));
    expect(line, isNot(S.autoAanname(s.evMaxAmps, '')));
  });

  test('in the US no question about three phases', () {
    final us = carAssumption(_s(cc: 'US'));
    final nl = carAssumption(_s(cc: 'NL'));
    expect(us, isNot(nl));
    expect(nl, contains('3'));
    expect(us.split('A').skip(1).join(), isNot(contains('3')));
  });

  testWidgets('big-users card: the line with the path once the car is ticked',
      (t) async {
    final s = _s(cc: 'NL', asks: {Settings.askBigUsers})
      ..timersConfirmed = true;
    await _pump(t, TodayAsk.bigUsers, s);
    expect(find.text(carAssumption(s)), findsNothing);
    await t.tap(find.byKey(const ValueKey('vraag_groot_auto')));
    await t.pump();
    expect(find.text(carAssumption(s)), findsOneWidget);
  });

  testWidgets('appliances card: the car box shows the same line', (t) async {
    final s = _s(cc: 'NL', asks: {Settings.askAppliances});
    await _pump(t, TodayAsk.appliances, s);
    expect(find.byKey(const ValueKey('vraag_auto_aanname')), findsNothing);
    await t.tap(find.byKey(const ValueKey('vraag_auto')));
    await t.pumpAndSettle();
    expect(s.evPhases, 1);
    expect(find.text(carAssumption(s)), findsOneWidget);
  });
}
