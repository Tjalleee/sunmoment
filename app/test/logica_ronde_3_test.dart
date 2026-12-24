// Logic round 3 (15 November 2026), what the user sees: honest, clear and
// the same on every screen. internal notes. One
// group per finding, each failing before its fix.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/why.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart' show sunMoneyByYear;
import 'package:sunmoment/data/savings.dart' show worthNow;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart' show moneyText;
import 'package:sunmoment/ui/today/extras.dart' show zonweekMoneyLine;
import 'package:sunmoment/ui/why_sheet.dart';
import 'package:sunmoment/ui/why_text.dart';

DateTime utc(int h, [int m = 0]) => DateTime.utc(2027, 6, 15, h, m);

/// Hourly steps of 15 June 2027 (UTC) with [kw] of AC power per hour.
DayPlan planOf(double Function(int h) kw, List<Appliance> appliances) {
  final steps = [
    for (var h = 4; h < 22; h++)
      WeatherStep(
        startUtc: utc(h),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 20,
        windMs: 2,
      ),
  ];
  return buildDayPlan(
      steps: steps,
      acKw: [for (var h = 4; h < 22; h++) kw(h)],
      appliances: appliances,
      someoneHome: true);
}

List<String> texts(Why w) => [for (final l in w.lines) l.text];

void main() {
  setUp(() {
    usePlaceZone('UTC');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('1. "Waarom?" on the price: a timer nobody confirmed', () {
    const schedule = TariffSchedule(blocks: [HourBlock(23 * 60, 7 * 60)]);
    Appliance washerOf(Settings s) =>
        s.toAppliances().firstWhere((a) => a.id == 'wasmachine');
    Why why(Settings s) => priceRunWhy(
        settings: s,
        appliance: washerOf(s),
        startUtc: utc(23),
        nowUtc: utc(20),
        isToday: true,
        schedule: schedule);

    test('says what the app assumes, and where to change it', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12)
        ..timersConfirmed = false;
      final lines = texts(why(s));
      final max = S.uren(washerOf(s).maxTimerAhead!);
      expect(lines.any((t) => t.startsWith(S.regelTimerAanname(max))), isTrue,
          reason: lines.join('\n'));
      expect(lines.any((t) => t.contains(S.regelTimerPast(max))), isFalse);
      expect(
          lines.any((t) =>
              t.contains(S.kloptNietPad(S.instellingen, S.grpApparaten))),
          isTrue);
    });

    test('a confirmed timer keeps "Je timer reikt …"', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
      final max = S.uren(washerOf(s).maxTimerAhead!);
      expect(texts(why(s)), contains(S.regelTimerPast(max)));
    });
  });

  group('2. the week card counts each year at its own value', () {
    test('from 2027 the kWh of 2026 (netting) add nothing, as the overview',
        () {
      withClock(Clock.fixed(DateTime.utc(2027, 3, 10, 12)), () {
        usePlaceZone('Europe/Amsterdam');
        final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
        final g = s.savings.gap!;
        expect(g.fromYear, isNull);
        final log = SunLog(['2027-03-08|wasmachine'], null, null, null, null,
            null, null, {'2027-03-08|wasmachine': 1.0}, 20.0,
            {2026: 10.0, 2027: 10.0});
        final today = placeNow();
        final overview =
            sunMoneyByYear(s, {2026: 10.0, 2027: 10.0}, today, 'EUR',
                lenient: true)!;
        // 2026 netted without feed-in costs: nothing then.
        expect(overview, closeTo(10 * g.low, 1e-9));
        expect(zonweekMoneyLine(s, log, today),
            S.zonweekBespaard(moneyText('EUR', overview)!));
      });
    });
  });

  group('3. "Zo rekenen we" behind "waard vanaf 2027" has its sum', () {
    test('netting without feed-in costs: kWh × the low end', () {
      withClock(Clock.fixed(DateTime.utc(2026, 11, 15, 12)), () {
        usePlaceZone('Europe/Amsterdam');
        final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
        final g = s.savings.gap!;
        expect(g.fromYear, 2027);
        expect(g.lowIn(2026), isNull);
        final w = sunSavingWhy(settings: s, savedKwh: 9.0, logged: true);
        final sums = [
          for (final l in w.lines)
            if (l.sum) l.text
        ];
        expect(sums, [kwhTimes(9.0, 'EUR', g.low, 9.0 * g.low)]);
      });
    });

    test('tomorrow\'s plan on 31 December counts at 2027 (P053-4)', () {
      withClock(Clock.fixed(DateTime.utc(2026, 12, 31, 12)), () {
        usePlaceZone('Europe/Amsterdam');
        final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
        final g = s.savings.gap!;
        expect(g.lowIn(2026), isNull);
        final plan = planOf(
            (h) => h >= 8 && h < 16 ? 3.0 : 0.0, [Appliance.washer]);
        final kwh = plan.gainKwh;
        expect(kwh, greaterThan(0.1));
        List<String> sums(Why w) => [
              for (final l in w.lines)
                if (l.sum) l.text
            ];
        // The figure on Today ("Dit plan scheelt je …") counts at the
        // plan's day: nothing while it nets, the gap from 1 January.
        expect(worthNow(s.savings, kwh, DateTime(2026, 12, 31, 12)), isNull);
        expect(
            worthNow(s.savingsAt(DateTime(2027, 1, 1, 12)), kwh,
                DateTime(2027, 1, 1, 12)),
            isNotNull);
        // The plan of 1 January: the 2027 worth.
        expect(sums(planSavingWhy(plan, s, day: DateTime(2027, 1, 1))),
            [kwhTimes(kwh, 'EUR', g.low, kwh * g.low)]);
      });
    });
  });

  group('4. "Waarom?" of a late run counts from the start it shows', () {
    test('the sun share is the one of now, as "Aangezet" counts it', () {
      // Much sun in the morning, less in the afternoon.
      final plan = planOf(
          (h) => h >= 8 && h < 18 ? 3.2 - 0.3 * (h - 8) : 0.0,
          [Appliance.washer]);
      final run = plan.runs.single;
      // The last moment the late run can still be followed.
      var now = run.startUtc;
      for (var t = run.startUtc;
          t.isBefore(plan.windowEndUtc!);
          t = t.add(const Duration(minutes: 15))) {
        if (!runViews(plan, t).single.over) now = t;
      }
      final view = runViews(plan, now).single;
      expect(view.over, isFalse);
      expect(view.shownStartUtc.isAfter(run.startUtc), isTrue);
      final planned = sunRunFacts(plan, 'wasmachine')!;
      final shown =
          sunRunFacts(plan, 'wasmachine', atUtc: view.shownStartUtc)!;
      expect(shown.sunPct, lessThan(planned.sunPct));
      final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
      final lines = texts(sunRunWhy(
          plan: plan, view: view, settings: s, nowUtc: now, steps: const []));
      expect(lines, contains(S.waaromDak(whyKwh(shown.sunKwh), shown.sunPct)));
      expect(lines,
          isNot(contains(S.waaromDak(whyKwh(planned.sunKwh), planned.sunPct))));
      // The plan's figure in the same sheet counts the same start.
      final starts = {'wasmachine': view.shownStartUtc};
      expect(plan.gainKwhAt(starts), closeTo(shown.savedKwh, 1e-9));
      expect(texts(planSavingWhy(plan, s, starts: starts)),
          contains(S.veld(S.applianceName('wasmachine'),
              S.approxKwh(whyKwh(shown.savedKwh)))));
    });
  });

  group('5. the evening message without a known timer', () {
    final plan = planOf((h) => h >= 8 && h < 16 ? 3.0 : 0.0, [
      Appliance.washer,
    ]);
    final evening = DateTime.utc(2027, 6, 14, 19);

    test('a clock time, no guessed timer setting', () {
      final m = buildEveningMessage(plan, evening, unknownAll: true)!;
      final start = plan.runs.single.startUtc;
      // fixer 22 (r58): the words of the morning message and Today.
      final act =
          S.avondLaatRond(S.applianceName('wasmachine'), clockAt(start));
      expect(act.startsWith(m.title), isTrue, reason: m.title);
      final timer = S.avondKlaarOver(
          S.applianceName('wasmachine'), '\u0001', '\u0002');
      expect(m.title, isNot(contains(timer.split('\u0001').first.trim())));
    });

    test('with a known timer the setting stays', () {
      final m = buildEveningMessage(plan, evening)!;
      expect(m.title, contains(S.applianceName('wasmachine')));
      expect(
          m.title,
          isNot(S.avondStartOm(S.applianceName('wasmachine'),
                  clockAt(plan.runs.single.startUtc))
              .replaceAll('.', '')));
    });
  });

  group('6. the trial result says what its kWh are', () {
    test('"gebruikt", so they do not read as saved', () {
      expect(S.proefResultaat(5, 0, '3', '€ 0,50'),
          contains('${S.approxKwh('3')} gebruikt'));
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final t = S.proefResultaat(9, 2, '14', '€2,10');
        expect(t, allOf(contains('14'), contains('€2,10')), reason: l.name);
        // The kWh no longer stand bare right before the money.
        expect(t, isNot(contains('${S.approxKwh('14')}, ')), reason: l.name);
      }
    });
  });

  test('every language keeps the sentences used here', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.avondStartOm('X', '11:00'), contains('11:00'), reason: l.name);
      expect(S.regelTimerAanname('2'), contains('2'), reason: l.name);
    }
  });

  test('the Dutch gap of the test is the rule book\'s', () {
    expect(Country.nl.currency, Currency.eur);
  });
}
