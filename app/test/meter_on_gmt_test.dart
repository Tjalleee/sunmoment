// kMeterOnGmt: an Economy 7 meter that stays on GMT all year; the own
// cheap hours start an hour later by the clock in British Summer Time.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';

void main() {
  test('the switch is on (since 5 December 2026)', () {
    expect(kMeterOnGmt, isTrue);
  });

  test('British Summer Time: last Sunday of March until October', () {
    expect(isBritishSummerTime(DateTime(2027, 3, 28, 0, 30)), isFalse);
    expect(isBritishSummerTime(DateTime(2027, 3, 28, 3)), isTrue);
    expect(isBritishSummerTime(DateTime(2027, 7, 1, 12)), isTrue);
    expect(isBritishSummerTime(DateTime(2027, 10, 31, 3)), isFalse);
    expect(isBritishSummerTime(DateTime(2027, 12, 1)), isFalse);
  });

  test('own hours of a GMT meter move an hour in summer', () {
    const night = [HourBlock(0, 7 * 60)];
    const gmt = TariffSchedule(blocks: night, meterOnGmt: true);
    const clock = TariffSchedule(blocks: night);
    // Summer, 07:30 by the clock is 06:30 GMT: still cheap.
    expect(gmt.bandAt(DateTime(2027, 7, 1, 7, 30)), Band.offPeak);
    expect(clock.bandAt(DateTime(2027, 7, 1, 7, 30)), Band.peak);
    // Summer, 00:30 by the clock is 23:30 GMT: not yet cheap.
    expect(gmt.bandAt(DateTime(2027, 7, 1, 0, 30)), Band.peak);
    // Winter: the same as the clock.
    expect(gmt.bandAt(DateTime(2027, 1, 5, 6, 30)), Band.offPeak);
    expect(gmt.bandAt(DateTime(2027, 1, 5, 7, 30)), Band.peak);
  });

  test('the contract keeps the choice', () {
    const c = Contract(kind: ContractKind.timeOfUse, meterOnGmt: true);
    expect(Contract.fromJson(c.toJson())!.meterOnGmt, isTrue);
    expect(
        const Contract(kind: ContractKind.timeOfUse)
            .toJson()
            .containsKey('gmt'),
        isFalse);
  });

  test('scheduleFor passes it on only in GB with the switch on', () {
    const c = Contract(
        kind: ContractKind.timeOfUse,
        blocks: [HourBlock(0, 7 * 60)],
        meterOnGmt: true);
    addTearDown(() => meterOnGmtEnabled = kMeterOnGmt);
    meterOnGmtEnabled = true;
    const gb = TariffPlace(Country.world, cc: 'GB');
    const ie = TariffPlace(Country.world, cc: 'IE');
    expect(scheduleFor(c, gb, currency: null)!.meterOnGmt, isTrue);
    expect(scheduleFor(c, ie, currency: null)!.meterOnGmt, isFalse);
    meterOnGmtEnabled = false;
    expect(scheduleFor(c, gb, currency: null)!.meterOnGmt, isFalse);
  });
}
