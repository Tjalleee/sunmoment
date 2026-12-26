// Group BC: the sums a user can check by hand. The expected numbers are
// written out here, never taken from the code under test.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/why_sheet.dart';
import 'package:sunmoment/ui/why_text.dart';

DayPlan _plan(DateTime day, double Function(int h) kw, List<Appliance> of) {
  final steps = [
    for (var h = 4; h < 22; h++)
      WeatherStep(
        startUtc: DateTime.utc(day.year, day.month, day.day, h),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 10,
        windMs: 2,
      ),
  ];
  return buildDayPlan(
      steps: steps,
      acKw: [for (var h = 4; h < 22; h++) kw(h)],
      appliances: of,
      someoneHome: true);
}

/// "Wasmachine: ± 0,62 kWh" -> 0.62, of the lines that start with a name.
double _kwhOf(Why w, String id) {
  final line = w.lines
      .map((l) => l.text)
      .firstWhere((t) => t.startsWith(S.applianceName(id)));
  return double.parse(
      RegExp(r'(\d+,\d+)').firstMatch(line)![1]!.replaceAll(',', '.'));
}

void main() {
  setUp(() {
    usePlaceZone('UTC');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('"Zo rekenen we" of a whole plan adds up', () {
    // 5 kWh of sun at most per hour until 13:00, then little.
    final day = DateTime.utc(2027, 6, 15);
    final washer = Appliance.washer, dish = Appliance.dishwasher;

    test('two late runs that start together share the sun, also per line', () {
      final plan = _plan(day, (h) => h >= 8 && h < 17 ? 1.6 : 0.0,
          [washer, dish]);
      expect(plan.runs, hasLength(2));
      final at = DateTime.utc(2027, 6, 15, 13);
      final starts = {washer.id: at, dish.id: at};
      final s = Settings(country: Country.de, placeName: 'Berlin',
          lat: 52.5, lon: 13.4);
      final w = planSavingWhy(plan, s, starts: starts, day: day);
      final total = plan.gainKwhAt(starts);
      expect(_kwhOf(w, washer.id) + _kwhOf(w, dish.id), closeTo(total, 0.011));
    });

    test('a run from the home battery is in the sum, as in the figure', () {
      final plan = _plan(day, (h) => h >= 8 && h < 17 ? 3.0 : 0.0, [washer]);
      final own = plan.gainKwh;
      expect(own, greaterThan(0.1));
      final withB = plan.withBattery(BatteryDay(
        day: day,
        battery: const Battery(capacityKwh: 10, usablePct: 90, powerKw: 3),
        startKwh: 0,
        startFrom: BatteryStart.assumedEmpty,
        chargedKwh: 5,
        sunEndUtc: null,
        sunsetKwh: 5,
        runs: const [],
        runBatteryKwh: const {'vaatwasser': 0.9},
        runSavedKwh: const {'vaatwasser': 0.5},
        houseEveningKwh: 0,
        emptyAtUtc: null,
        eveningHours: 0,
        untilMorning: false,
        carFromBatteryKwh: 0,
        endKwh: 0,
      ));
      final s = Settings(
          country: Country.de, placeName: 'Berlin', lat: 52.5, lon: 13.4)
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10;
      expect(s.estimateBattery, isNotNull);
      final w = planSavingWhy(withB, s, day: day);
      expect(_kwhOf(w, 'vaatwasser'), 0.5);
      final g = s.savings.gap!;
      final kwh = own + 0.5;
      expect(w.lines.where((l) => l.sum).map((l) => l.text),
          [kwhTimes(kwh, 'EUR', g.low, kwh * g.low)]);
    });
  });

  test('on 31 December tomorrow\'s run explains the price of 2027', () {
    withClock(Clock.fixed(DateTime.utc(2026, 12, 31, 18)), () {
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          ownTariff: const OwnTariff(
              price: 0.35, export: 0.06, exportCost: 0.12, currency: 'EUR'));
      final plan = _plan(DateTime.utc(2027, 1, 1),
          (h) => h >= 8 && h < 16 ? 3.0 : 0.0, [Appliance.washer]);
      final now = DateTime.utc(2026, 12, 31, 18);
      final view = runViews(plan, now).single;
      final text = sunRunWhy(
              plan: plan,
              view: view,
              settings: s,
              nowUtc: now,
              steps: const [])
          .lines
          .map((l) => l.text)
          .join('\n');
      // 0.35 − 0.06 + 0.12 = 0.41 per kWh in 2027; in 2026 it nets: 0.12.
      expect(text, contains('€\u00A00,41'));
      expect(text, isNot(contains(S.somSalderenKosten('€\u00A00,12'))));
      expect(
          text,
          contains(
              S.somEigenTariefKosten('€\u00A00,35', '€\u00A00,06', '€\u00A00,12', '€\u00A00,41')));
    });
  });

  test('after a new price on 1 January, 2026 is explained at its own price',
      () {
    withClock(Clock.fixed(DateTime.utc(2027, 2, 10, 12)), () {
      final s = Settings(
          country: Country.de,
          placeName: 'Berlin',
          lat: 52.5,
          lon: 13.4,
          ownTariff:
              const OwnTariff(price: 0.36, export: 0.08, currency: 'EUR'))
        ..priceChange = PriceChange(
            from: DateTime(2027, 1, 1),
            price: 0.30,
            export: null,
            currency: 'EUR',
            done: true);
      final lines = sunSavingWhy(
              settings: s,
              savedKwh: 30,
              logged: true,
              byYear: {2026: 10, 2027: 20})
          .lines
          .map((l) => l.text)
          .toList();
      // 0.30 − 0.08 = 0.22 in 2026; 0.36 − 0.08 = 0.28 in 2027.
      expect(lines, contains(S.somEigenTarief('€\u00A00,30', '€\u00A00,08', '€\u00A00,22')));
      expect(lines, contains(S.somEigenTarief('€\u00A00,36', '€\u00A00,08', '€\u00A00,28')));
      // 10 × 0.22 + 20 × 0.28 = 7.80.
      expect(lines.any((t) => t.contains('7,80')), isTrue,
          reason: lines.join('\n'));
    });
  });

  test('sun worth nothing never hides the money of the cheap hours', () {
    withClock(Clock.fixed(DateTime.utc(2027, 5, 10, 12)), () {
      final s = Settings(
          country: Country.de,
          placeName: 'Berlin',
          lat: 52.5,
          lon: 13.4,
          ownTariff:
              const OwnTariff(price: 0.25, export: 0.30, currency: 'EUR'));
      expect(s.savings.none, NoMoney.noGain);
      final sun = SunLog(['2027-05-02|wasmachine'], null, 0.8, null, null, 1,
          null, {'2027-05-02|wasmachine': 0.6}, 0.6, {2027: 0.6});
      final shift = ShiftLog([
        const ShiftEntry('2027-05-03', 'vaatwasser', 1.0,
            money: 0.12,
            currency: 'EUR'),
        const ShiftEntry('2027-05-04', 'vaatwasser', 1.0,
            money: 0.08,
            currency: 'EUR'),
      ], lifeKwh: 2, lifeCount: 2, lifeMoney: {'EUR': 0.20});
      final m = measuredBetween(
          settings: s,
          sun: sun,
          shift: shift,
          fromDay: '2027-05-01',
          toDay: '2027-05-10');
      expect(m.money, closeTo(0.20, 1e-9));
      // The same answer as "Sinds je begon".
      expect(savedSinceStart(settings: s, sun: sun, shift: shift),
          closeTo(0.20, 1e-9));
    });
  });

  test('100 kWh a year at 0.29 is 29, not 28', () {
    const g = SavingsGap(0.29, 0.29, 'EUR');
    final w = exportPreviewWorth(
        const ExportPreview(2000, 3, 100), const SavingsChoice.gap(g, own: true));
    expect(w!.amount, 29);
  });

  test('the runs file keeps all three decimals of a dinar', () {
    final csv = runsCsv(
        settings: Settings(
            country: Country.world,
            placeCc: 'KW',
            placeName: 'Koeweit',
            lat: 29.4,
            lon: 48,
            hasPanels: false),
        sun: SunLog([]),
        shift: ShiftLog([
          const ShiftEntry('2026-11-03', 'vaatwasser', 0.9,
              money: 0.014, currency: 'KWD'),
          const ShiftEntry('2026-11-04', 'vaatwasser', 0.9,
              money: 0.12, currency: 'EUR'),
        ]),
        nameOf: (id) => id);
    expect(csv, contains('2026-11-03,vaatwasser,0.90,0.014,KWD,'));
    expect(csv, contains('2026-11-04,vaatwasser,0.90,0.12,EUR,'));
  });
}
