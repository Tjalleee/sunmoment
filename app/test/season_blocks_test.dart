import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => seasonBlocksEnabled = kSeasonBlocks);

  // Winter 22:00-06:00, summer (April-September) 23:00-07:00.
  const c = Contract(
    kind: ContractKind.timeOfUse,
    blocks: [HourBlock(22 * 60, 6 * 60)],
    seasonBlocks: [HourBlock(23 * 60, 7 * 60)],
    seasonMonths: [4, 5, 6, 7, 8, 9],
  );

  TariffSchedule sched(Contract c) => TariffSchedule(
      blocks: c.blocks,
      seasonBlocks: c.seasonBlocks,
      seasonMonths: c.seasonMonths);

  test('JSON keeps the season hours and months', () {
    final back = Contract.fromJson(c.toJson())!;
    expect(back.seasonBlocks.single.fromMin, 23 * 60);
    expect(back.seasonMonths, [4, 5, 6, 7, 8, 9]);
    final bad = Contract.fromJson(const {
      'kind': 'timeOfUse',
      'seasonMonths': [0, 13, 'x', 6]
    })!;
    expect(bad.seasonMonths, [6]);
    expect(bad.seasonBlocks, isEmpty);
  });

  test('switch off: the year follows the usual hours', () {
    seasonBlocksEnabled = false;
    expect(sched(c).bandAt(DateTime(2026, 7, 1, 22, 30)), Band.offPeak);
  });

  test('switch on: the season hours in their months only', () {
    seasonBlocksEnabled = true;
    final s = sched(c);
    expect(s.bandAt(DateTime(2026, 7, 1, 22, 30)), Band.peak);
    expect(s.bandAt(DateTime(2026, 7, 1, 6, 30)), Band.offPeak);
    expect(s.bandAt(DateTime(2026, 12, 1, 22, 30)), Band.offPeak);
    expect(s.bandAt(DateTime(2026, 12, 1, 6, 30)), Band.peak);
  });
}
