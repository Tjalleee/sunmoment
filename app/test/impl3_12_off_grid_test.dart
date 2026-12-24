// impl3-12: off-grid fixes. The generator proposal counts loss and the
// reserve, the hour going on now still takes the generator, a damaged
// level time drops only the level, and the generator dialog reaches
// 0,1 kW and 24 hours.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/ui/today/off_grid_card.dart';

import 'off_grid_model_test.dart' as ogm;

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

void main() {
  test('generator need: short with loss plus the gap to the reserve', () {
    const og = OffGrid(
        batteryKwh: 10, baseKwhPerDay: 4, chem: BatteryChem.leadAcid);
    final d = BudgetDay(
        day: ogm.day(0),
        pvKwh: 0,
        baseKwh: 4,
        loadKwh: 0,
        startKwh: 1,
        endKwh: 0,
        minKwh: 0,
        spillKwh: 0,
        shortKwh: 3,
        spareKwh: 0,
        tight: true);
    final o = OffGridOutlook(og, [d], nowKwh: null, estimated: false);
    expect(o.generatorNeedKwh(d),
        closeTo(3 / kLeadAcidRoundTrip + og.reserveKwh, 1e-9));
    expect(o.generatorNeedKwh(d), greaterThan(o.shortOf(d)));
  });

  test('a generator set at 23:10 for today counts, not "not needed"', () {
    const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 4);
    final g = og
        .withLevel(20, ogm.at(1, 22))
        .withGenerator(ogm.day(1), const GeneratorRun(1, 2),
            today: ogm.day(1), atUtc: ogm.at(1, 23, 5));
    final o = offGridOutlook(g, [ogm.sunDay(1, 0.5)],
        nowUtc: ogm.at(1, 23, 10), kwhOf: ogm.kwhOf);
    expect(o.days[0].generatorIdle, isFalse);
  });

  test('a level time outside DateTime drops the level, not the set-up', () {
    final og = OffGrid.fromJson({
      'batteryKwh': 12,
      'levelPct': 60,
      'levelAt': 1e20,
    });
    expect(og, isNotNull);
    expect(og!.batteryKwh, 12);
    expect(og.levelPct, isNull);
    expect(og.levelAtUtc, isNull);
  });

  testWidgets('generator dialog: 0,1 kW steps and up to 24 hours',
      (t) async {
    GeneratorRun? got;
    await t.pumpWidget(_app(_Opener<GeneratorRun>(
        (c) => askGenerator(c, lastKw: 0.5, shortKwh: 9),
        (v) => got = v)));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('offgrid_generator_kw_min')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('offgrid_generator_opslaan')));
    await t.pumpAndSettle();
    expect(got?.kw, closeTo(0.4, 1e-9));
    // 9 kWh / 0,5 kW = 18 h: no longer cut at 12.
    expect(got?.hours, 18);
  });
}
