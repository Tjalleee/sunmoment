// Fixer 39: the help lines under the car questions in Settings.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart' show ownEvMinAmpsEnabled;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/choice_mark.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/car_boiler_group.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  Future<void> show(WidgetTester t, Settings s) async {
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: StatefulBuilder(
                    builder: (context, setState) => SettingsFlat(
                        title: '',
                        child: CarBoilerGroup(
                            s: s, edit: (change) => setState(change))))))));
    await t.pumpAndSettle();
  }

  Settings home() =>
      Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, hasPanels: false);

  testWidgets('no car: no help line', (t) async {
    await show(t, home());
    expect(find.text(S.autoVraag), findsOneWidget);
    expect(find.byKey(const ValueKey('auto_uitleg')), findsNothing);
    expect(find.text(S.ampUitleg), findsNothing);
  });

  testWidgets('a car: the phases are the charging\'s; where the amps are',
      (t) async {
    await show(t, home()..evPhases = 3);
    expect(find.text(S.autoFaseUitleg()), findsOneWidget);
    expect(find.text(S.ampUitleg), findsOneWidget);
  });

  testWidgets('the charger picks its hours: no car times on Today',
      (t) async {
    await show(t, home());
    await t.tap(find.text(S.autoZelf));
    await t.pumpAndSettle();
    expect(find.text(S.autoZelfUitleg), findsOneWidget);
    expect(find.text(S.autoFaseUitleg()), findsNothing);
    expect(find.text(S.ampUitleg), findsNothing);
  });

  // LUX-3: the minimum chip follows what the app counts with, also when
  // the maximum went below it (10 A minimum, 8 A maximum: 8 A).
  testWidgets('the minimum current shows the one the app counts with',
      (t) async {
    final was = ownEvMinAmpsEnabled;
    ownEvMinAmpsEnabled = true;
    addTearDown(() => ownEvMinAmpsEnabled = was);
    final s = home()
      ..evPhases = 1
      ..evMinAmps = 10
      ..evMaxAmps = 8;
    await show(t, s);
    expect(s.evMinAmpsUsed, 8);
    final chips = t
        .widgetList<ChoiceChip>(find.descendant(
            of: find.byKey(const ValueKey('amp_min')),
            matching: find.byType(ChoiceChip)))
        .toList();
    expect(chips.where((c) => c.selected), hasLength(1));
    final mark = t.widget<ChoiceMark>(find.descendant(
        of: find.ancestor(
            of: find.descendant(
                of: find.byKey(const ValueKey('amp_min')),
                matching: find.text('8\u00A0A')),
            matching: find.byType(ChoiceChip)),
        matching: find.byType(ChoiceMark)));
    expect(mark.selected, isTrue);
  });

  // LUX-3: choosing a car or "Geen" slides the questions in and out
  // instead of jumping in one frame.
  testWidgets('the car questions open and close gradually', (t) async {
    await show(t, home());
    final group = find.byType(CarBoilerGroup);
    final closed = t.getSize(group).height;
    await t.tap(find.text(S.auto1Fase));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1));
    final first = t.getSize(group).height;
    await t.pump(const Duration(milliseconds: 100));
    final mid = t.getSize(group).height;
    await t.pumpAndSettle();
    final open = t.getSize(group).height;
    expect(open, greaterThan(closed + 100));
    expect(first, lessThan(closed + (open - closed) / 2));
    expect(mid, greaterThan(first));
    expect(mid, lessThan(open));

    await t.tap(find.text(S.autoGeen));
    await t.pump();
    await t.pump(const Duration(milliseconds: 1));
    final shut1 = t.getSize(group).height;
    await t.pump(const Duration(milliseconds: 100));
    final shut2 = t.getSize(group).height;
    expect(shut1, greaterThan(closed + (open - closed) / 2));
    expect(shut2, lessThan(shut1));
    expect(shut2, greaterThan(closed));
    await t.pumpAndSettle();
    expect(t.getSize(group).height, closed);
  });

  testWidgets('with less motion the questions are there at once',
      (t) async {
    final s = home();
    await t.pumpWidget(MaterialApp(
        home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
                body: SingleChildScrollView(
                    child: StatefulBuilder(
                        builder: (context, setState) => SettingsFlat(
                            title: '',
                            child: CarBoilerGroup(
                                s: s,
                                edit: (change) => setState(change)))))))));
    await t.pumpAndSettle();
    await t.tap(find.text(S.auto1Fase));
    await t.pump();
    expect(find.text(S.ampUitleg), findsOneWidget);
    expect(find.byType(AnimatedSize), findsNothing);
  });
}
