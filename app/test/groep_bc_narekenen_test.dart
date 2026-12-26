// Group BC: sums worked out a second time, apart from the app: money per
// year for sixteen homes, runs on fixed hours over clock changes, hourly
// prices below zero, two runs in one sun, and the written sums.
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/season.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/why_text.dart';

Settings _home(Country c, String cur, double price, double export,
        {String? cc, double? cost}) =>
    Settings(
        country: c,
        placeCc: cc,
        placeName: 'Test',
        lat: 40,
        lon: 5,
        ownTariff: OwnTariff(
            price: price, export: export, exportCost: cost, currency: cur));

/// Where a run's kWh fall, by hand from the appliance table: eight equal
/// parts of the run (one part for an own appliance).
const _shape = {
  'wasmachine': [0.12, 0.43, 0.28, 0.05, 0.03, 0.03, 0.02, 0.04],
  'vaatwasser': [0.08, 0.22, 0.06, 0.03, 0.18, 0.12, 0.16, 0.15],
};

/// The price a run pays, second by second in steps of 15 s.
double _byHand(String id, DateTime start, Duration length,
    double Function(DateTime utc) price) {
  final shape = _shape[id]!;
  final n = length.inSeconds ~/ 15;
  var sum = 0.0;
  for (var i = 0; i < n; i++) {
    final at = start.add(Duration(seconds: 15 * i));
    sum += shape[(i * shape.length) ~/ n] * shape.length / n * price(at);
  }
  return sum;
}

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => usePlaceZone(null));

  test('own sun: what sixteen homes saved in 2026 and up to 29 Feb 2028', () {
    // price − export (+ feed-in costs), times 12.4 kWh of 2026 and 30.7
    // kWh of 2027; the Netherlands nets until 1 January 2027.
    final homes = <(Settings, String, double, double)>[
      (_home(Country.nl, 'EUR', .2649, .055, cost: .115), 'EUR', 1.426, 11.40043),
      (_home(Country.nl, 'EUR', .25, .06), 'EUR', 0, 5.833),
      (_home(Country.be, 'EUR', .35, .03), 'EUR', 3.968, 13.792),
      (_home(Country.de, 'EUR', .35, .08), 'EUR', 3.348, 11.637),
      (_home(Country.at, 'EUR', .30, .07), 'EUR', 2.852, 9.913),
      (_home(Country.ch, 'CHF', .29, .08), 'CHF', 2.604, 9.051),
      (_home(Country.gb, 'GBP', .25, .15), 'GBP', 1.24, 4.31),
      (_home(Country.fr, 'EUR', .20, .04), 'EUR', 1.984, 6.896),
      (_home(Country.dk, 'DKK', 2.4, .55), 'DKK', 22.94, 79.735),
      (_home(Country.world, 'EUR', .16, .05, cc: 'ES'), 'EUR', 1.364, 4.741),
      (_home(Country.world, 'JPY', 31, 8.5, cc: 'JP'), 'JPY', 279, 969.75),
      (_home(Country.world, 'KWD', .012, .004, cc: 'KW'), 'KWD', .0992, .3448),
      (_home(Country.world, 'AUD', .33, .04, cc: 'AU'), 'AUD', 3.596, 12.499),
      (_home(Country.world, 'HUF', 36.9, 5, cc: 'HU'), 'HUF', 395.56, 1374.89),
      (_home(Country.world, 'PLN', 1.1, .35, cc: 'PL'), 'PLN', 9.3, 32.325),
      (_home(Country.world, 'IDR', 1700, 0, cc: 'ID'), 'IDR', 21080, 73270),
    ];
    for (final (s, cur, in2026, both) in homes) {
      final why = '${s.country} ${s.placeCc}';
      expect(s.currency, cur, reason: why);
      expect(
          sunMoneyByYear(s, {2026: 12.4}, DateTime(2026, 12, 31, 23, 59), cur,
              lenient: true),
          closeTo(in2026, 1e-9),
          reason: why);
      expect(
          sunMoneyByYear(
              s, {2026: 12.4, 2027: 30.7}, DateTime(2028, 2, 29, 12), cur,
              lenient: true),
          closeTo(both, 1e-9),
          reason: why);
    }
  });

  test('a run on fixed hours pays what the clock says, also when it jumps',
      () {
    const cheap = 0.21, dear = 0.34;
    const blocks = [HourBlock(23 * 60, 7 * 60), HourBlock(780, 960)];
    const t = TariffSchedule(
        blocks: blocks,
        ownPrices: {Band.offPeak: cheap, Band.peak: dear},
        currency: 'EUR');
    double at(DateTime utc) {
      final w = placeFields(utc);
      final m = w.hour * 60 + w.minute;
      return m >= 1380 || m < 420 || (m >= 780 && m < 960) ? cheap : dear;
    }

    // 07:00–22:00 has three cheap hours of fifteen on every day.
    const normal = (3 * cheap + 12 * dear) / 15;
    final days = {
      'Europe/Amsterdam': [(2027, 3, 28), (2027, 10, 31), (2028, 2, 29)],
      'Europe/London': [(2027, 3, 28), (2027, 10, 31)],
      'America/New_York': [(2027, 3, 14), (2027, 11, 7)],
      'Australia/Sydney': [(2027, 4, 4), (2027, 10, 3)],
      'Asia/Kathmandu': [(2027, 1, 1)],
      'Asia/Tokyo': [(2028, 2, 29)],
      'Africa/Casablanca': [(2027, 2, 7)],
      'America/St_Johns': [(2027, 3, 14)],
      'Pacific/Auckland': [(2027, 4, 4)],
      'Asia/Kolkata': [(2027, 12, 31)],
    };
    final rnd = Random(7);
    var checked = 0, paid = 0;
    for (final e in days.entries) {
      usePlaceZone(e.key);
      for (final (y, m, d) in e.value) {
        for (var i = 0; i < 40; i++) {
          final id = i.isEven ? 'wasmachine' : 'vaatwasser';
          final length = Duration(minutes: 30 * (1 + rnd.nextInt(8)));
          final start = placeDateUtc(y, m, d)
              .add(Duration(minutes: 5 * rnd.nextInt(270)));
          final kwh = 0.3 + rnd.nextDouble() * 2;
          final byHand =
              max(0.0, kwh * (normal - _byHand(id, start, length, at)));
          final app = runSaving(t, start, kwh, applianceId: id, length: length);
          expect(app, closeTo(byHand, 0.002),
              reason: '${e.key} $y-$m-$d $id $start $length');
          checked++;
          if (byHand > 0) paid++;
        }
      }
    }
    expect(checked, 600);
    expect(paid, greaterThan(150));
  });

  test('hourly prices: the run\'s cost with tax and VAT, also below zero', () {
    usePlaceZone('Europe/Amsterdam');
    final rnd = Random(3);
    // 31 October 2027: a day of 25 hours.
    final from = placeDateUtc(2027, 10, 31);
    expect(placeDateUtc(2027, 11, 1).difference(from).inHours, 25);
    final eur = [for (var i = 0; i < 25; i++) rnd.nextDouble() * 300 - 200];
    eur[4] = 0;
    final hours = [
      for (final (i, p) in eur.indexed)
        PriceHour(
            startUtc: from.add(Duration(hours: i)),
            endUtc: from.add(Duration(hours: i + 1)),
            mean: p,
            rank: PriceRank.normal),
    ];
    const f = AllInFormula(
        taxPerKwh: 0.1, markupPerKwh: 0.02, vatPercent: 21, currency: 'EUR');
    var below = 0;
    for (var i = 0; i < 200; i++) {
      final start = from.add(Duration(minutes: 5 * rnd.nextInt(250)));
      const length = Duration(hours: 2);
      final byHand = _byHand(
              'vaatwasser',
              start,
              length,
              (u) =>
                  (eur[u.difference(from).inMinutes ~/ 60] / 1000 + 0.12) *
                  1.21) *
          0.9;
      expect(allInRunCost('vaatwasser', start, length, 0.9, hours, f),
          closeTo(byHand, 0.001));
      if (byHand < 0) below++;
    }
    expect(below, greaterThan(0));
  });

  test('two runs at once never count more sun than there is', () {
    usePlaceZone('Europe/Madrid');
    final rnd = Random(11);
    final t0 = DateTime.utc(2027, 5, 4);
    final washer = Appliance.washer, dish = Appliance.dishwasher;
    for (var i = 0; i < 60; i++) {
      final kw = [
        for (var h = 0; h < 24; h++)
          h > 5 && h < 20 ? rnd.nextDouble() * 2.5 : 0.0
      ];
      final sun = SunPower([
        for (var h = 0; h < 24; h++)
          WeatherStep(
              startUtc: t0.add(Duration(hours: h)),
              duration: const Duration(hours: 1),
              ghi: 0,
              dni: 0,
              dhi: 0,
              temperatureC: 10,
              windMs: 1)
      ], kw, 0.3);
      final a = t0.add(Duration(minutes: 30 * (12 + rnd.nextInt(20))));
      final b = a.add(Duration(minutes: 30 * rnd.nextInt(3)));
      final first = sunShareAt(washer, a, sun) * planRunKwh(washer);
      final second = sunShareAfter(
              dish, b, sun, [PlannedRun(appliance: washer, startUtc: a)]) *
          planRunKwh(dish);
      // All the sun between the first start and the last end.
      final end = [
        a.add(washer.programDuration),
        b.add(dish.programDuration)
      ].reduce((x, y) => x.isAfter(y) ? x : y);
      var there = 0.0;
      for (var u = a; u.isBefore(end); u = u.add(const Duration(minutes: 1))) {
        there += max(0.0, kw[u.hour] - 0.3) / 60;
      }
      expect(first + second, lessThanOrEqualTo(there + 1e-6));
      expect(second,
          lessThanOrEqualTo(sunShareAt(dish, b, sun) * planRunKwh(dish) + 1e-9));
    }
  });

  test('28 days up to the leap day, as a share of the year', () {
    final shares = [for (var m = 1; m <= 12; m++) m / 78];
    // 28 of February's 29 days: 2–29 February 2028.
    expect(windowSunShare(shares, DateTime(2028, 2, 29), 28),
        closeTo(2 / 78 * 28 / 29, 1e-12));
    expect(windowSunShare(shares, DateTime(2027, 12, 31), 365), closeTo(1, 1e-9));
  });

  group('the sums as written', () {
    double num(String t) => double.parse(RegExp(r'\d[\d\u00A0]*(,\d+)?')
        .firstMatch(t)![0]!
        .replaceAll('\u00A0', '')
        .replaceAll(',', '.'));

    test('with "=" they add up with a calculator, in five currencies', () {
      final rnd = Random(5);
      var exact = 0;
      for (final (cur, top) in [
        ('EUR', .5), ('DKK', 4.0), ('KWD', .05), ('JPY', 45.0), ('IDR', 1900.0)
      ]) {
        for (var i = 0; i < 400; i++) {
          final kwh = 0.05 + rnd.nextDouble() * 60;
          final per = top * (0.05 + rnd.nextDouble());
          final text = kwhTimes(kwh, cur, per, kwh * per);
          if (!text.contains(' = ')) continue;
          exact++;
          final [left, total] = text.split(' = ');
          final [k, p] = left.split(' × ');
          final digits = RegExp(r',(\d+)').firstMatch(total)?[1]?.length ?? 0;
          // Half of the last digit written, and a hair.
          expect(num(k) * num(p),
              closeTo(num(total), 0.5 / pow(10, digits) + 1e-6),
              reason: text);
        }
      }
      expect(exact, greaterThan(900));
    });

    test('an own tariff is written as it was typed', () {
      // "€0,26 − €0,055 + €0,12" is 0,325, not the €0,32 beside it.
      String basis(Settings s) =>
          moneyBasis(s.savingsAt(DateTime(2027, 3, 1)), s,
                  today: DateTime(2027, 3, 1))
              .map((l) => l.text)
              .join('\n');
      final nl = basis(_home(Country.nl, 'EUR', .2649, .055, cost: .115));
      expect(nl, contains('€\u00A00,2649'));
      expect(nl, contains('€\u00A00,055'));
      expect(nl, contains('€\u00A00,115'));
      expect(nl, contains('€\u00A00,32'));
      // "¥31 − ¥9" is 22, not the ¥23 beside it.
      final jp =
          basis(_home(Country.world, 'JPY', 31, 8.5, cc: 'JP'));
      expect(jp, contains('8,5'));
      expect(jp, isNot(contains(RegExp(r'\b9\b'))));
      // Two decimals say it all: as before.
      expect(basis(_home(Country.de, 'EUR', .3, .08)), contains('€\u00A00,30'));
    });
  });
}
