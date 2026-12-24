// Lux-6: the question cards on Today say where a default is changed, do
// not close with nothing chosen, and change calmly.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/safe_start_card.dart' show settingsPath;
import 'package:sunmoment/ui/today/ask_cards.dart';

Settings _s() => Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
  ..timersConfirmed = true
  ..openAsks = {Settings.askAppliances, Settings.askHome};

Widget _app(Widget child) => MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child)));

void main() {
  testWidgets('the car on the appliances card says where to change it',
      (t) async {
    final s = _s();
    await t.pumpWidget(_app(askCard(TodayAsk.appliances, s, () {})));
    await t.pumpAndSettle();
    final car = find.byKey(const ValueKey('vraag_auto'));
    await t.ensureVisible(car);
    await t.tap(car);
    await t.pumpAndSettle();
    final text = carAssumption(s);
    expect(find.text(text), findsOneWidget);
    expect(text, contains(settingsPath(S.grpApparaten, S.autoBoilerWarmtepompTitel)));
  });

  testWidgets('"Zo laten" is off with no appliance, as "Opslaan"', (t) async {
    final s = _s()..applianceIds.clear()..customAppliances.clear();
    await t.pumpWidget(_app(askCard(TodayAsk.appliances, s, () {})));
    await t.pumpAndSettle();
    final close = t.widget<TextButton>(
        find.byKey(const ValueKey('vraag_apparaten_sluiten')));
    expect(close.onPressed, isNull);
  });

  testWidgets('the next question fades in from 35 %, not from nothing',
      (t) async {
    final s = _s();
    var ask = TodayAsk.appliances;
    late StateSetter set;
    await t.pumpWidget(_app(StatefulBuilder(builder: (c, st) {
      set = st;
      return askCard(ask, s, () {});
    })));
    await t.pumpAndSettle();
    set(() => ask = TodayAsk.home);
    await t.pump();
    final first = t
        .widgetList<Opacity>(find.ancestor(
            of: find.byKey(const ValueKey('vraag_thuis')),
            matching: find.byType(Opacity)))
        .first
        .opacity;
    expect(first, greaterThanOrEqualTo(0.35));
    expect(first, lessThan(1));
    var last = first;
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 50));
      final o = t
          .widgetList<Opacity>(find.ancestor(
              of: find.byKey(const ValueKey('vraag_thuis')),
              matching: find.byType(Opacity)))
          .first
          .opacity;
      expect(o, greaterThanOrEqualTo(last));
      expect(o - last, lessThan(0.4));
      last = o;
    }
    await t.pumpAndSettle();
  });
}
