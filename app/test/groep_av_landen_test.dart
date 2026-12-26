// Grid fees by the hour outside Germany on 1 January 2027: Liechtenstein's
// surcharge, Austria's one set of hours, Denmark's unchanged ones.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';

String _hours(TouPreset t, DateTime day) {
  final out = <String>[];
  Band? last;
  for (var q = 0; q < 96; q++) {
    final b = t.bandAt(
        DateTime.utc(day.year, day.month, day.day, 0, q * 15), false);
    if (b != last) out.add('${q / 4}'.replaceAll('.0', '') + b.name[0]);
    last = b;
  }
  return out.join(' ');
}

List<TouPreset> _in(Country iso, DateTime day) =>
    presetsFor(TariffPlace(iso), now: day);

TouPreset _one(Country iso, String id, DateTime day) =>
    _in(iso, day).firstWhere((t) => t.id == id);

void main() {
  tearDown(() => usePlaceZone(null));

  test('Liechtenstein: the surcharge of 17–22 from 1 January 2027', () {
    expect(_in(Country.li, DateTime(2026, 12, 31)).map((t) => t.id), ['li_flex']);
    expect(_in(Country.li, DateTime(2027)).map((t) => t.id),
        unorderedEquals(['li_net', 'li_flex']));
    for (final day in [
      DateTime(2027, 1, 4),
      DateTime(2027, 7, 4), // a Sunday in summer
    ]) {
      expect(_hours(_one(Country.li, 'li_net', day), day), '0o 17p 22o');
      expect(_hours(_one(Country.li, 'li_flex', day), day),
          '0m 2o 5m 7p 9m 11o 16m 17p 23m');
    }
    // Never chosen by itself.
    expect(defaultPresetFor(const TariffPlace(Country.li), now: DateTime(2027, 2)),
        isNull);
  });

  test('Liechtenstein: no plan in the surcharge hours', () {
    usePlaceZone('Europe/Vaduz');
    final now = placeToUtc(DateTime(2027, 1, 13, 16));
    withClock(Clock.fixed(now), () {
      final s = Settings(
          country: Country.li,
          placeName: 'Vaduz',
          lat: 47.14,
          lon: 9.52,
          hasPanels: false,
          contract: const Contract(
              kind: ContractKind.timeOfUse, preset: 'li_net'),
          timerMaxAheadHours: 24,
          timersConfirmed: true);
      final p =
          pricePlan(s, DateTime(2027, 1, 13), nowUtc: now, isToday: true)!;
      expect(p.runs, isNotEmpty);
      for (final r in p.runs) {
        final h = placeTime(r.startUtc).hour;
        expect(h >= 17 && h < 22, isFalse, reason: '$h');
      }
    });
  });

  test('Austria: one set of hours for every network area', () {
    final at = _one(Country.at, 'at_snap', DateTime(2027, 4, 1));
    expect(at.rule!.where.single.region, isNull);
    expect(_hours(at, DateTime(2027, 7, 1)), '0m 10o 16m');
    expect(_hours(at, DateTime(2027, 10, 1)), '0o 5m 23o');
  });

  test('Denmark: the same hours on both sides of 1 January 2027', () {
    for (final day in [DateTime(2026, 12, 31), DateTime(2027)]) {
      expect(_hours(dkGridSchedule, day), '0o 6m 17p 21m');
    }
  });
}
