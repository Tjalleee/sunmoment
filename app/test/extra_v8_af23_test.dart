// AF23 (ronde 8): the summary of the car and boiler group in Settings
// names the second car: "2 auto's" (23 languages).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/flex_load.dart' show BoilerKind;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/car_boiler_group.dart';

Settings _home({bool panels = true}) =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1, hasPanels: panels);

void main() {
  late bool second;
  setUp(() {
    useLanguage(AppLanguage.nl);
    second = secondCarEnabled;
    secondCarEnabled = true;
  });
  tearDown(() => secondCarEnabled = second);

  test('two cars only with a first and a second car, with panels', () {
    expect(twoCarsInSummary(_home()), isFalse);
    expect(twoCarsInSummary(_home()..evPhases = 3), isFalse);
    expect(
        twoCarsInSummary(_home()
          ..evPhases = 3
          ..ev2Phases = 1),
        isTrue);
    // No first car: the second one does not count (as the plan).
    expect(twoCarsInSummary(_home()..ev2Phases = 1), isFalse);
    // Without panels Settings does not ask it.
    expect(
        twoCarsInSummary(_home(panels: false)
          ..evPhases = 3
          ..ev2Phases = 1),
        isFalse);
    secondCarEnabled = false;
    expect(
        twoCarsInSummary(_home()
          ..evPhases = 3
          ..ev2Phases = 1),
        isFalse);
  });

  testWidgets('the group\'s summary line', (t) async {
    final s = _home()
      ..evPhases = 3
      ..evMaxAmps = 16
      ..ev2Phases = 1
      ..boiler = BoilerKind.electric;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: CarBoilerGroup(s: s, edit: (_) {})))));
    await t.pumpAndSettle();
    final line = S.joinNames([S.tweeAutos, S.boilerElektrisch]);
    expect(find.text(line), findsOneWidget);
    expect(find.textContaining(S.autoKort(3, 16)), findsNothing);
    // One car: as before.
    s.ev2Phases = 0;
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: CarBoilerGroup(
                    key: const ValueKey('een'), s: s, edit: (_) {})))));
    await t.pumpAndSettle();
    expect(find.text(S.joinNames([S.autoKort(3, 16), S.boilerElektrisch])),
        findsOneWidget);
  });

  test('every language has its words for two cars', () {
    final seen = <String>{};
    for (final l in AppLanguage.values) {
      final w = Strings.of(l).tweeAutos;
      expect(w.trim(), isNotEmpty, reason: '$l');
      expect(w.length, lessThan(20), reason: '$l');
      seen.add(w);
    }
    expect(seen.length, greaterThan(10));
    expect(Strings.of(AppLanguage.nl).tweeAutos, "2 auto's");
  });
}
