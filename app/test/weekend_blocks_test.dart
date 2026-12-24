import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => weekendBlocksEnabled = kWeekendBlocks);

  const c = Contract(
    kind: ContractKind.timeOfUse,
    blocks: [HourBlock(23 * 60, 7 * 60)],
    weekendBlocks: [HourBlock(0, 12 * 60)],
  );

  TariffSchedule sched(Contract c) =>
      TariffSchedule(blocks: c.blocks, weekendBlocks: c.weekendBlocks);

  test('JSON keeps the weekend hours', () {
    final back = Contract.fromJson(c.toJson())!;
    expect(back.weekendBlocks.single.fromMin, 0);
    expect(back.weekendBlocks.single.toMin, 12 * 60);
    expect(Contract.fromJson(const {'kind': 'timeOfUse'})!.weekendBlocks,
        isEmpty);
  });

  test('switch off: the weekend follows the weekday hours', () {
    weekendBlocksEnabled = false;
    // Saturday 5 December 2026, 10:00.
    expect(sched(c).bandAt(DateTime(2026, 12, 5, 10)), Band.peak);
  });

  test('switch on: own hours on weekend days only', () {
    weekendBlocksEnabled = true;
    final s = sched(c);
    expect(s.bandAt(DateTime(2026, 12, 5, 10)), Band.offPeak);
    expect(s.bandAt(DateTime(2026, 12, 5, 23, 30)), Band.peak);
    // Friday 4 December 2026: weekday hours.
    expect(s.bandAt(DateTime(2026, 12, 4, 10)), Band.peak);
    expect(s.bandAt(DateTime(2026, 12, 4, 23, 30)), Band.offPeak);
  });
}
