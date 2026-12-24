// Fixer 44: the off-grid card's details grow in place (no jump), the
// volt slider steps with the system voltage, and the generator dialog
// starts at the hours that cover the day's shortfall.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/off_grid_card.dart';

class _Opener<T> extends StatelessWidget {
  final Future<T?> Function(BuildContext) open;
  final void Function(T?) got;
  const _Opener(this.open, this.got);

  @override
  Widget build(BuildContext context) => TextButton(
      onPressed: () async => got(await open(context)),
      child: const Text('open'));
}

Widget _app(Widget child) =>
    MaterialApp(home: Scaffold(body: Center(child: child)));

Future<void> _tapKey(WidgetTester t, String key) async {
  await t.tap(find.byKey(ValueKey(key)));
  await t.pumpAndSettle();
}

void main() {
  testWidgets('generator: a short day starts at the hours that cover it',
      (t) async {
    GeneratorRun? got;
    await t.pumpWidget(_app(_Opener<GeneratorRun>(
        (c) => askGenerator(c, lastKw: 1.5, shortKwh: 4.8),
        (v) => got = v)));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await _tapKey(t, 'offgrid_generator_opslaan');
    // 4,8 kWh / 1,5 kW = 3,2 h, rounded up to half an hour.
    expect(got?.hours, 3.5);
  });

  testWidgets('generator: an existing run keeps its own hours', (t) async {
    GeneratorRun? got;
    await t.pumpWidget(_app(_Opener<GeneratorRun>(
        (c) => askGenerator(c,
            now: const GeneratorRun(1, 2), shortKwh: 9),
        (v) => got = v)));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await _tapKey(t, 'offgrid_generator_opslaan');
    expect(got?.hours, 1);
  });

  testWidgets('volt: a 48 V system steps 0,2 V, not 0,05 V', (t) async {
    await t.pumpWidget(_app(_Opener<({int pct, int? systemVolt})>(
        (c) => askBatteryLevel(c, 50, leadAcid: true, systemVolt: 48),
        (_) {})));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    final slider = t.widget<Slider>(find.byType(Slider));
    expect(slider.divisions, inInclusiveRange(20, 40));
    final before = slider.value;
    await _tapKey(t, 'offgrid_stand_volt_plus');
    final after = t.widget<Slider>(find.byType(Slider)).value;
    expect(after - before, closeTo(0.2, 0.02));
  });

  testWidgets('"Meer details" stays where it was tapped', (t) async {
    BudgetDay day(int d, double start) => BudgetDay(
        day: DateTime(2026, 6, d),
        pvKwh: 20,
        baseKwh: 2,
        loadKwh: 1,
        startKwh: start,
        endKwh: 7,
        minKwh: start,
        spillKwh: 0,
        shortKwh: 0,
        spareKwh: 3,
        tight: false);
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: OffGridCard(
                    outlook: OffGridOutlook(
                        const OffGrid(batteryKwh: 10, baseKwhPerDay: 1.5),
                        [day(1, 5), day(2, 7)],
                        nowKwh: 6,
                        estimated: false),
                    tab: 0,
                    onLevel: () {})))));
    final toggle = find.byKey(const ValueKey('offgrid_details'));
    // A screen reader says whether the details are open (as ExpansionTile).
    bool expanded() => t
        .getSemantics(toggle)
        .getSemanticsData()
        .flagsCollection
        .isExpanded
        .toBoolOrNull() ??
        false;
    expect(expanded(), isFalse);
    final at = t.getTopLeft(toggle);
    await t.tap(toggle);
    await t.pump(const Duration(milliseconds: 100));
    expect(t.getTopLeft(toggle), at);
    await t.pumpAndSettle();
    expect(t.getTopLeft(toggle), at);
    expect(find.byKey(const ValueKey('offgrid_tegel_stand')), findsWidgets);
    expect(find.text(S.ogGeschat), findsNothing);
    expect(expanded(), isTrue);
  });
}
