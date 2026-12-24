// The battery advice compares whole kWh prices (cheap with the battery's
// loss against dear). With a Danish grid company the schedule's prices
// are the grid tariff only, without the power price, so that test says
// "charging pays" when it does not: no advice then (as contract_check).
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/dk_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart' show batteryGridLine;
import 'package:sunmoment/ui/today/today_model.dart';

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

void main() {
  setUp(() {
    usePlaceZone('Europe/Copenhagen');
    useLanguage(AppLanguage.da);
    batteryGridAdviceEnabled = true;
  });
  tearDown(() {
    usePlaceZone(null);
    batteryGridAdviceEnabled = false;
  });

  test('a Danish grid tariff alone gives no advice to charge', () {
    final grid = GridTariff('g', 'Net', [
      GridPeriod('2027-01-01', '2027-02-01',
          [for (var h = 0; h < 24; h++) h < 6 || h >= 22 ? 0.13 : 0.33]),
    ]);
    final s = Settings(
        country: Country.dk,
        placeName: 'København',
        lat: 55.68,
        lon: 12.57,
        dkGridId: 'g',
        dkGridName: 'Net',
        dkGridTariff: grid,
        contract: Contract(
            kind: ContractKind.timeOfUse,
            currency: 'DKK'))
      ..battery = BatteryKind.home
      ..homeBatteryKwh = 10;
    expect(s.tariffSchedule?.isDkGrid, isTrue);
    final today = DateTime(2027, 1, 12);
    final tomorrow = DateTime(2027, 1, 13);
    final bd = BatteryDay(
      day: tomorrow,
      battery: s.estimateBattery!,
      startKwh: 0,
      startFrom: BatteryStart.carried,
      chargedKwh: 1,
      sunEndUtc: null,
      sunsetKwh: 0,
      runs: const [],
      runBatteryKwh: const {},
      runSavedKwh: const {},
      houseEveningKwh: 0,
      emptyAtUtc: null,
      eveningHours: 0,
      untilMorning: false,
      carFromBatteryKwh: 0,
      endKwh: 0,
      fullAtUtc: null,
      spare: const [],
    );
    final days = [
      DayData(today, const [], const [], _grey, null),
      DayData(tomorrow, const [], const [], _grey.withBattery(bd), null),
    ];
    final line = withClock(Clock.fixed(placeDateUtc(2027, 1, 12, 20)),
        () => batteryGridLine(s, days));
    expect(line, isNull);
  });
}
