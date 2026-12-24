// Tester gamma (30 Nov 2026): kBatteryGridAdvice (A-17), charging the home
// battery from the grid in tonight's cheap hours, tried to break: a night
// hardly cheaper than the day (Dutch normal/dal: the battery's loss eats
// the difference), no prices, hourly prices, no tariff, a small and a
// large battery (the range must hold a realistic amount: never more than
// the house takes from it in tomorrow's dear hours), the clock-change
// nights and a time after midnight.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/battery_grid_advice_stress_test.dart
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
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

Settings _home(double kwh, {Map<Band, double> prices = const {}}) =>
    Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..battery = BatteryKind.home
      ..homeBatteryKwh = kwh
      ..contract = Contract(
          kind: ContractKind.timeOfUse,
          blocks: const [HourBlock(23 * 60, 7 * 60)],
          prices: prices,
          currency: prices.isEmpty ? null : 'EUR');

List<DayData> _days(Settings s, DateTime today, double charged,
    {DateTime? fullAt}) {
  final tomorrow = DateTime(today.year, today.month, today.day + 1);
  final bd = BatteryDay(
    day: tomorrow,
    battery: s.estimateBattery!,
    startKwh: 0,
    startFrom: BatteryStart.carried,
    chargedKwh: charged,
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
    fullAtUtc: fullAt,
    // Review (Dec 2026): a full day has sun from the first dear hour on.
    spare: fullAt == null
        ? const []
        : [(atUtc: placeDateUtc(tomorrow.year, tomorrow.month, tomorrow.day, 7),
            kw: 3.0, socKwh: 0.0)],
  );
  return [
    DayData(today, const [], const [], _grey, null),
    DayData(tomorrow, const [], const [], _grey.withBattery(bd), null),
  ];
}

String? _line(Settings s, DateTime today, double charged,
        {int hour = 20, DateTime? fullAt}) =>
    withClock(
        Clock.fixed(placeDateUtc(today.year, today.month, today.day, hour)),
        () => batteryGridLine(s, _days(s, today, charged, fullAt: fullAt)));

/// The range "lo tot hi" of the Dutch sentence.
(int, int) _range(String line) {
  final m = RegExp(r'ongeveer (\d+) tot (\d+)').firstMatch(line)!;
  return (int.parse(m.group(1)!), int.parse(m.group(2)!));
}

const _be = {Band.offPeak: 0.25, Band.peak: 0.36};

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    batteryGridAdviceEnabled = true;
    batterySplitEfficiencyEnabled = false;
    // The advice without the note (kBatteryGridDynamicNote, on since
    // 5 December 2026); the note has its own test below.
    batteryGridDynamicNoteEnabled = false;
  });
  tearDown(() {
    usePlaceZone(null);
    batteryGridAdviceEnabled = false;
    batterySplitEfficiencyEnabled = false;
    batteryGridDynamicNoteEnabled = kBatteryGridDynamicNote;
  });

  final winter = DateTime(2027, 1, 12);

  test('a night hardly cheaper than the day: no advice to charge', () {
    // 0.25 against 0.27: after the battery's 11 % loss a kWh from the
    // night costs 0.28, more than the day's.
    final s = _home(10, prices: {Band.offPeak: 0.25, Band.peak: 0.27});
    expect(_line(s, winter, 1), isNull);
  });

  test('no prices known: no advice to charge', () {
    expect(_line(_home(10), winter, 1), isNull);
  });

  // Review (Dec 2026, gridChargeAdvice): without prices charging from the
  // grid is not known to pay, so "not needed" is noise and is not said.
  test('nor "not needed" without prices; with them it is', () {
    expect(_line(_home(10), winter, 24,
        fullAt: placeDateUtc(2027, 1, 13, 13)), isNull);
    expect(_line(_home(10, prices: _be), winter, 24,
        fullAt: placeDateUtc(2027, 1, 13, 13)), S.accuNetNiet);
  });

  test('a monthly peak charge: spread the charging out', () {
    final s = _home(10, prices: _be);
    final plain = _line(s, winter, 0.5)!;
    expect(s.hasPeakCharge, isFalse);
    expect(plain, isNot(contains(S.accuNetPiek)));
    final flemish = _home(10, prices: _be)
      ..country = Country.be
      ..placeRegion = Region.flanders;
    expect(flemish.hasPeakCharge, isTrue);
    expect(_line(flemish, winter, 0.5), endsWith(S.accuNetPiek));
  });

  // Review (Dec 2026): a Sunday cheap all day (weekend in the Spanish
  // 2.0TD and its like) still gets the advice for a dear Monday.
  test('a weekend cheap all day: advice for the dear Monday', () {
    final s = _home(10, prices: _be);
    s.contract = s.contract!.copyWith(weekendCheap: true);
    final sunday = DateTime(2027, 1, 17);
    final line = _line(s, sunday, 0.5);
    expect(line, isNotNull);
    expect(line, contains('23:00'));
    expect(line, contains('07:00'));
    // Saturday: Sunday is cheap all day, nothing to charge for.
    expect(_line(s, DateTime(2027, 1, 16), 0.5), isNull);
  });

  test('hourly prices or no tariff: nothing', () {
    final hourly = _home(10, prices: _be)..dynamicContract = true;
    expect(_line(hourly, winter, 1), isNull);
    final none = _home(10)..contract = null;
    expect(_line(none, winter, 1), isNull);
  });

  for (final kwh in [3.0, 5.0, 10.0, 20.0, 40.0]) {
    test('$kwh kWh on a grey day: the range holds what the house needs, '
        'not more', () {
      final s = _home(kwh, prices: _be);
      final line = _line(s, winter, 0.5);
      expect(line, isNotNull);
      final (lo, hi) = _range(line!);
      expect(lo, lessThanOrEqualTo(hi));
      expect(hi, lessThanOrEqualTo(kwh));
      // The house's dear hours (07:00-23:00) at the app's evening load,
      // through the battery: about 7 kWh stored; never more.
      final need = houseLoadKw(someoneHome: true) * 16 / kBatteryRoundTrip;
      expect(hi, lessThanOrEqualTo(need.ceil()), reason: line);
      // A realistic amount lies in the range: the smaller of the battery
      // and the house's need.
      final realistic = (kwh < need ? kwh : need) - 0.5 * 0.5;
      expect(realistic, inInclusiveRange(lo - 1, hi + 1), reason: line);
    });
  }

  // Review (Dec 2026): stored against delivered kWh. The range is what
  // goes into the battery (stored), the house's need is what comes out
  // (delivered): with the split efficiency on, the need is divided by
  // the way out once, never twice and never not at all.
  test('the range counts stored kWh: the need through the way out once',
      () {
    batterySplitEfficiencyEnabled = true;
    final s = _home(40, prices: _be);
    final line = _line(s, winter, 0.5);
    expect(line, isNotNull);
    final (_, hi) = _range(line!);
    final delivered = houseLoadKw(someoneHome: true) * 16;
    final stored = delivered / batteryOutEff;
    expect(stored, greaterThan(delivered));
    expect(hi, lessThanOrEqualTo(stored.ceil()), reason: line);
    expect(hi, greaterThanOrEqualTo((stored - 1.5).floor()), reason: line);
  });

  // 24.11.1: a Sunday cheap all day on a clock change day; the night's
  // end is counted in calendar days, not 24 h.
  test('cheap all day on a clock change Sunday: advice for Monday', () {
    final s = _home(10, prices: _be);
    s.contract = s.contract!.copyWith(weekendCheap: true);
    for (final day in [DateTime(2027, 3, 28), DateTime(2027, 10, 31)]) {
      final line = _line(s, day, 0.5);
      expect(line, isNotNull, reason: '$day');
      expect(line, contains('23:00'));
      expect(line, contains('07:00'));
    }
  });

  test('the clock-change nights and a time after midnight', () {
    final s = _home(10, prices: _be);
    // The night into Sunday 28 March (an hour shorter) and into 31
    // October (an hour longer).
    for (final day in [DateTime(2027, 3, 27), DateTime(2027, 10, 30)]) {
      final line = _line(s, day, 0.5);
      expect(line, isNotNull, reason: '$day');
      expect(line, contains('23:00'));
      expect(line, contains('07:00'));
    }
    // At 01:00 the cheap stretch under way ends this morning, before
    // tomorrow: the advice is for tonight's stretch, from 23:00.
    final late = _line(s, DateTime(2027, 1, 13), 0.5, hour: 1);
    expect(late, contains('23:00'));
  });

  test('every language: the sentence without a link, with its values', () {
    final s = _home(10, prices: _be);
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final line = _line(s, winter, 0.5);
      expect(line, isNotNull, reason: l.name);
      expect(line, isNot(contains(r'$')), reason: l.name);
      expect(line, contains('23:00'), reason: l.name);
      if (l != AppLanguage.en) {
        useLanguage(AppLanguage.en);
        final en = _line(s, winter, 0.5);
        useLanguage(l);
        expect(line, isNot(en), reason: '${l.name} is English');
      }
    }
  });

  // Review (Dec 2026): a dynamic contract gives no advice; with the
  // switch on Today says why.
  test('a dynamic contract: nothing, or why with the switch on', () {
    final s = _home(10, prices: _be)..dynamicContract = true;
    expect(_line(s, winter, 0.5), isNull);
    batteryGridDynamicNoteEnabled = true;
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(_line(s, winter, 0.5), S.accuNetDynamisch, reason: l.name);
    }
  });

  // Verbeteringen E (E20, owner): a fresh level from a linked battery after
  // the sun: the night starts from it, and the text says so.
  group('E20: a linked battery\'s level', () {
    String? withLive(Settings s, double? soc, {int minutesOld = 0}) {
      final now = placeDateUtc(winter.year, winter.month, winter.day, 20);
      final r = soc == null
          ? null
          : LiveReading(
              at: now.subtract(Duration(minutes: minutesOld)),
              source: 'Zendure',
              batterySocPct: soc);
      return withClock(Clock.fixed(now),
          () => batteryGridLine(s, _days(s, winter, 0.5), live: r));
    }

    test('measured: the "gekoppelde batterij" text, never the unlinked one',
        () {
      final s = _home(10, prices: _be);
      final line = withLive(s, 20)!;
      expect(line, contains('gekoppelde batterij'));
      expect(line, isNot(contains('niet met je batterij verbonden')));
    });

    test('a fuller battery needs less from the grid', () {
      final s = _home(10, prices: _be);
      final empty = _range(withLive(s, 20)!);
      final full = withLive(s, 95);
      expect(full == null || _range(full).$2 < empty.$2, isTrue);
    });

    test('a stale reading: the estimate and its own text', () {
      final s = _home(10, prices: _be);
      final line = withLive(s, 20, minutesOld: 5)!;
      expect(line, contains('niet met je batterij verbonden'));
      expect(withLive(s, null), line);
    });

    test('every language has both texts, with the numbers', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final t = S.accuNetLadenGemeten('23:00', '07:00', '3', '5');
        expect(t, contains('3'), reason: '$l');
        expect(t, contains('5'), reason: '$l');
        expect(S.accuNetNietGemeten, isNot(S.accuNetNiet), reason: '$l');
      }
      useLanguage(AppLanguage.nl);
    });
  });
}
