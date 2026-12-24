// Review review — price edge cases, 20 December 2026.
// Copy this new file to app/test/ in the application repo when integrating.
// Source reviewed: the private repository the work branch
// No production files were changed.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';

const _grey = DayPlan(
  verdict: DayVerdict.weinigZon,
  windowStartUtc: null,
  windowEndUtc: null,
  maxSurplusKw: 0,
  runs: [],
);

Settings _settings() => Settings(
      placeName: 'Berlin',
      lat: 52.52,
      lon: 13.40,
      hasPanels: false,
      dynamicContract: true,
      applianceIds: {'wasmachine'},
      timersConfirmed: true,
    );

DayPrices _day(String day, List<double> prices,
    {int stepMinutes = 60}) {
  final date = DateTime.parse(day);
  return DayPrices(
    zone: 'DE',
    day: day,
    startUtc: placeDateUtc(date.year, date.month, date.day),
    step: Duration(minutes: stepMinutes),
    prices: prices,
  );
}

PriceAdvice _advice(String day, List<PriceHour> hours,
    {List<PriceHour> nextHours = const [], DateTime? nowUtc}) {
  final date = DateTime.parse(day);
  return priceAdvice(
    hours: hours,
    nextHours: nextHours,
    plan: _grey,
    appliances: const [],
    day: date,
    nowUtc: nowUtc ?? placeDateUtc(date.year, date.month, date.day),
    isToday: true,
    someoneHome: true,
    noticeable: kNoticeableSpread,
    usualMean: 100,
  );
}

void main() {
  setUp(() {
    ensureTzLoaded();
    usePlaceZone('Europe/Berlin');
  });
  tearDown(() => usePlaceZone(null));

  test('negative hourly prices keep their sign and produce a warning', () {
    final values = <double>[
      for (var h = 0; h < 24; h++) h >= 10 && h < 12 ? -120 : 100,
    ];
    final hours = rankHours(_day('2027-01-12', values));
    expect(hours[10].mean, -120);
    expect(hours[10].negative, isTrue);
    final a = _advice('2027-01-12', hours);
    expect(a.negative, hasLength(1));
    expect(a.negative.single.fromUtc, hours[10].startUtc);
    expect(a.negative.single.toUtc, hours[11].endUtc);
  });

  test('a uniformly priced day produces no arbitrary appliance start', () {
    final date = DateTime(2027, 1, 12);
    final hours = rankHours(_day('2027-01-12', List.filled(24, 75.0)));
    expect(hours.every((h) => h.rank == PriceRank.normal), isTrue);
    expect(priceDayFlat(hours, day: date), isTrue);
    final p = pricePlan(
      _settings(), date,
      nowUtc: placeDateUtc(2027, 1, 12, 8),
      isToday: true,
      hours: hours,
    );
    expect(p, isNotNull);
    expect(p!.flat, isTrue);
    expect(p.runs, isEmpty);
  });

  test('a constant negative day is also time-free, not a cheap-hour lottery',
      () {
    final hours = rankHours(_day('2027-01-12', List.filled(24, -45.0)));
    expect(hours.every((h) => h.rank == PriceRank.normal), isTrue);
    expect(priceDayFlat(hours, day: DateTime(2027, 1, 12)), isTrue);
    // Negative-price information is still separate from planning.
    expect(_advice('2027-01-12', hours).negative, hasLength(1));
  });

  test('quarter-hour negative prices survive a positive hourly average', () {
    final values = <double>[
      for (var h = 0; h < 24; h++)
        for (var q = 0; q < 4; q++)
          h == 11 && (q == 1 || q == 2) ? -70 : 100,
    ];
    final hours = rankHours(_day('2027-01-12', values, stepMinutes: 15));
    expect(hours, hasLength(24));
    expect(hours[11].mean, 15);
    final quarters = priceSteps(hours);
    expect(quarters, hasLength(96));
    expect(quarters[45].mean, -70);
    expect(quarters[46].mean, -70);
    final a = _advice('2027-01-12', hours);
    expect(a.negative, hasLength(1));
    expect(a.negative.single.fromUtc,
        placeDateUtc(2027, 1, 12, 11, 15));
    expect(a.negative.single.toUtc,
        placeDateUtc(2027, 1, 12, 11, 45));
  });

  test('hourly files remain single steps, without invented quarters', () {
    final hours = rankHours(_day(
        '2027-01-12', [for (var h = 0; h < 24; h++) h.toDouble()]));
    final steps = priceSteps(hours);
    expect(steps, hasLength(24));
    expect(steps.first.startUtc, hours.first.startUtc);
    expect(steps.first.endUtc, hours.first.endUtc);
  });

  test('a missing hour is not silently synthesized by ranking', () {
    final full = rankHours(_day(
        '2027-01-12', [for (var h = 0; h < 24; h++) h.toDouble()]));
    final partial = [...full.take(10), ...full.skip(11)];
    expect(partial, hasLength(23));
    expect(priceHourAt(partial, placeDateUtc(2027, 1, 12, 10, 30)),
        isNull);
  });

  test('23-hour spring day has 23 contiguous UTC hours', () {
    final hours = rankHours(_day('2027-03-28', List.filled(23, 80.0)));
    expect(hours, hasLength(23));
    expect(hours.first.startUtc, placeDateUtc(2027, 3, 28));
    expect(hours.last.endUtc, placeDateUtc(2027, 3, 29));
    expect(hours.last.endUtc.difference(hours.first.startUtc),
        const Duration(hours: 23));
    for (var i = 1; i < hours.length; i++) {
      expect(hours[i].startUtc, hours[i - 1].endUtc);
    }
  });

  test('25-hour autumn day preserves both distinct UTC occurrences', () {
    final hours = rankHours(_day(
        '2027-10-31', [for (var i = 0; i < 25; i++) i.toDouble()]));
    expect(hours, hasLength(25));
    expect(hours.last.endUtc.difference(hours.first.startUtc),
        const Duration(hours: 25));
    expect(hours.last.endUtc, placeDateUtc(2027, 11, 1));
    final twoOclock = [
      for (final h in hours)
        if (placeTime(h.startUtc).hour == 2) h.startUtc,
    ];
    expect(twoOclock, hasLength(2));
    expect(twoOclock[0], isNot(twoOclock[1]));
  });

  test('unknown tomorrow never invents cheap future hours or a new plan', () {
    final today = rankHours(_day(
        '2027-01-12', List.filled(24, 75.0)));
    final p = pricePlan(
      _settings(), DateTime(2027, 1, 12),
      nowUtc: placeDateUtc(2027, 1, 12, 20),
      isToday: true,
      hours: today,
      nextHours: const [],
    );
    expect(p, isNotNull);
    expect(p!.flat, isTrue);
    expect(p.runs, isEmpty);
    // If even today's prices are missing, dynamic advice must be absent,
    // not reported as "the price is the same at every time".
    expect(
      pricePlan(
        _settings(), DateTime(2027, 1, 13),
        nowUtc: placeDateUtc(2027, 1, 13, 7),
        isToday: false,
      ),
      isNull,
    );
  });

  test('a very high isolated price is warned about as a spike', () {
    final values = <double>[
      for (var h = 0; h < 24; h++) h == 18 ? 5000 : 80,
    ];
    final hours = rankHours(_day('2027-01-12', values));
    final a = _advice('2027-01-12', hours);
    expect(a.expensive, isNotNull);
    expect(a.expensive!.fromUtc, hours[18].startUtc);
    expect(a.expensive!.toUtc, hours[18].endUtc);
    expect(a.peak, isTrue);
  });

  test('dear hours separated by a missing hour are not contiguous', () {
    final start = placeDateUtc(2027, 1, 12);
    final slots = <PriceHour>[
      PriceHour(
        startUtc: start,
        endUtc: start.add(const Duration(hours: 1)),
        mean: 400,
        rank: PriceRank.expensive,
      ),
      // Hour 01:00–02:00 is genuinely missing.
      PriceHour(
        startUtc: start.add(const Duration(hours: 2)),
        endUtc: start.add(const Duration(hours: 3)),
        mean: 450,
        rank: PriceRank.expensive,
      ),
    ];
    final a = _advice('2027-01-12', slots);
    expect(a.expensive, isNull,
        reason: 'Two isolated expensive hours are not a two-hour stretch.');
  });

  test('E33: an hour listed twice does not split a dear stretch', () {
    final start = placeDateUtc(2027, 1, 12);
    PriceHour h(int from, double mean,
            [PriceRank rank = PriceRank.expensive]) =>
        PriceHour(
          startUtc: start.add(Duration(hours: from)),
          endUtc: start.add(Duration(hours: from + 1)),
          mean: mean,
          rank: rank,
        );
    // 00, 01, 01 again, 02: one stretch of three hours; the rest of the
    // day normal.
    final a = _advice('2027-01-12', [
      h(0, 400), h(1, 420), h(1, 420), h(2, 410),
      for (var i = 3; i < 24; i++) h(i, 80, PriceRank.normal),
    ]);
    expect(a.expensive, isNotNull);
    expect(a.expensive!.fromUtc, start);
    expect(a.expensive!.toUtc, start.add(const Duration(hours: 3)));
  });
}
