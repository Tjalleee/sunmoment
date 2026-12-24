// The "this week on your own sun" card: days, runs, kWh and worth.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  // Wednesday 26 May 2027 (after the Dutch netting ends).
  final wed = DateTime(2027, 5, 26);

  test('runs this week only, with their days', () {
    final w = SunWeek.of(
      [
        '2027-05-24|wasmachine', // Monday
        '2027-05-26|vaatwasser', // Wednesday
        '2027-05-26|wasmachine',
        '2027-05-23|wasmachine', // last Sunday: not this week
        '2027-05-31|wasmachine', // next Monday
      ],
      wed,
      savingsGapFor(Country.de, null, now: wed),
      PlanContext.none,
    );
    expect(w.runs, 3);
    expect(w.days, [true, false, true, false, false, false, false]);
    expect(w.kwh, closeTo(0.65 * 2 + 0.9, 1e-9));
    expect(
      w.worth,
      closeTo((0.65 * 2 + 0.9) * 0.20, 1e-9),
      reason: 'the low end of the price gap',
    );
    expect(w.worthFromYear, isNull);
  });

  test('Netherlands before 2027: worth from 2027 on', () {
    final w = SunWeek.of(
      ['2026-10-21|wasdroger'],
      DateTime(2026, 10, 24),
      savingsGapFor(Country.nl, null, now: DateTime(2026, 10, 24)),
      PlanContext.none,
    );
    // The dryer's run: 2.0 kWh, or the label's 3.0 (kDryerLabelKwh, on at
    // the launch: decision H1).
    expect(w.kwh, PlanContext.none.runKwh('wasdroger'));
    expect(w.worthFromYear, 2027);
    final later = SunWeek.of(
      ['2027-05-26|wasdroger'],
      wed,
      savingsGapFor(Country.nl, null, now: wed),
      PlanContext.none,
    );
    expect(later.worthFromYear, isNull);
  });

  test('no amount where the prices were not researched', () {
    // Netting countries, and a town without a country code.
    for (final cc in [null, 'US', 'MT', 'TR', 'ZA']) {
      expect(
        SunWeek.of(['2027-05-26|wasmachine'], wed,
                savingsGapFor(Country.world, cc, now: wed), PlanContext.none)
            .worth,
        isNull,
        reason: '$cc',
      );
    }
  });

  test('world countries: their own amount and currency', () {
    final se = savingsGapFor(Country.world, 'SE')!;
    expect(se.currency, 'SEK');
    final w = SunWeek.of(['2027-05-26|vaatwasser'], wed, se, PlanContext.none);
    expect(w.worth, closeTo(0.9 * 0.55, 1e-9));
    expect(w.currency, 'SEK');
    expect(savingsGapFor(Country.lu, null)!.currency, 'EUR');
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      // Core batch (P064-0): Swedish writes its own kronor as "kr".
      expect(s.besparingFeit(Country.world, cc: 'SE'),
          contains(l == AppLanguage.sv ? 'kr' : 'SEK'), reason: l.name);
      // Yen without decimals.
      final jp = s.besparingFeit(Country.world, cc: 'JP');
      if (l.index < AppLanguage.sv.index) {
        expect(jp, contains('JPY\u00A010'));
      } else {
        // Newer languages may put the code after the amount (10–30 JPY)
        // or write the currency their own way (10–30円).
        expect(jp, anyOf(contains('JPY'), contains('円')), reason: l.name);
        expect(jp, matches(RegExp(r'(^|\D)10\D')), reason: l.name);
        expect(jp, isNot(matches(RegExp(r'10[.,]0'))), reason: l.name);
      }
      expect(s.besparingFeit(Country.world, cc: 'US'), s.besparingZonderBedrag);
    }
  });

  test('own appliances: watts for their time, or only a heavy start', () {
    const custom = [
      CustomAppliance(id: 'eigen_1', name: 'Pomp', watt: 600, minutes: 120),
      CustomAppliance(
        id: 'eigen_2',
        name: 'Oven',
        watt: 2000,
        minutes: 60,
        heavyAtStart: true,
      ),
    ];
    final ctx = Settings(
            placeName: 'Utrecht', lat: 52.1, lon: 5.1, customAppliances: custom)
        .planContext();
    expect(ctx.runKwh('eigen_1'), closeTo(1.2, 1e-9));
    expect(ctx.runKwh('eigen_2'), closeTo(0.5, 1e-9));
    expect(ctx.runKwh('weg'), 0);
  });

  test('a summer-time switch keeps Sunday on Sunday', () {
    // Clocks go back on Sunday 31 October 2027 in Europe.
    final w = SunWeek.of(
      ['2027-10-31|wasmachine'],
      DateTime(2027, 10, 31),
      savingsGapFor(Country.de, null),
      PlanContext.none,
    );
    expect(w.days.last, isTrue);
  });

  test('the running total keeps every run, also after pruning', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    double kwhOf(String id) => PlanContext.none.runKwh(id);
    // An older log: two runs, no total kept yet.
    var log = SunLog(['2027-01-04|wasmachine', '2027-01-04|vaatwasser']);
    await log.save();
    log = await SunLog.load();
    expect(log.lifetimeKwh, isNull);
    await log.logDone(DateTime(2027, 1, 5), 'wasdroger', kwhOf: kwhOf);
    final dryer = kwhOf('wasdroger'); // 2.0, or 3.0 with decision H1
    expect(log.lifetimeKwh, closeTo(0.65 + 0.9 + dryer, 1e-9));
    // Months later the old runs are pruned; the total stays.
    await log.logDone(DateTime(2027, 6, 1), 'wasmachine', kwhOf: kwhOf);
    log = await SunLog.load();
    expect(log.entries, hasLength(1));
    expect(log.lifetimeKwh, closeTo(0.65 * 2 + 0.9 + dryer, 1e-9));
    // The same run twice counts once.
    await log.logDone(DateTime(2027, 6, 1), 'wasmachine', kwhOf: kwhOf);
    expect(log.lifetimeKwh, closeTo(0.65 * 2 + 0.9 + dryer, 1e-9));
  });
}
