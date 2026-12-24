// Simulation of 6 November 2026 (internal notes): on
// the Dutch night tariff every Friday's morning message and widget said
// "Vandaag goedkoop: 23:00–23:00" (the cheap stretch runs on through the
// weekend and was cut at 24 hours). A stretch of a day or more now ends
// at the next morning (07:00), as on a weekday night.
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/settings.dart';

Settings _nightTariff() => Settings(
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    hasPanels: false,
    contract:
        const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'),
    applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
    timersConfirmed: true);

PricePlan _planAt(DateTime wall) {
  final now = placeToUtc(wall);
  return withClock(
      Clock.fixed(now),
      () => pricePlan(_nightTariff(),
          DateTime(wall.year, wall.month, wall.day),
          nowUtc: now, isToday: true)!);
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  test('Friday: the cheap night before the weekend ends at 07:00', () {
    // Friday 13 November 2026, 07:30.
    final p = _planAt(DateTime(2026, 11, 13, 7, 30));
    expect(p.runs, isNotEmpty);
    final w = p.cheapWindow!;
    expect(placeTime(w.fromUtc), DateTime(2026, 11, 13, 23));
    expect(placeTime(w.toUtc), DateTime(2026, 11, 14, 7));
    expect(windowText(w.fromUtc, w.toUtc), isNot(contains('23:00–23:00')));
  });

  test('a weekday night is as before: 23:00–07:00', () {
    // Monday 16 November 2026, 07:30.
    final w = _planAt(DateTime(2026, 11, 16, 7, 30)).cheapWindow!;
    expect(placeTime(w.fromUtc), DateTime(2026, 11, 16, 23));
    expect(placeTime(w.toUtc), DateTime(2026, 11, 17, 7));
  });

  test('the night before Christmas (two holidays) also ends at 07:00', () {
    // Thursday 24 December 2026; 25 and 26 December are holidays.
    final w = _planAt(DateTime(2026, 12, 24, 7, 30)).cheapWindow!;
    expect(placeTime(w.fromUtc), DateTime(2026, 12, 24, 23));
    expect(placeTime(w.toUtc), DateTime(2026, 12, 25, 7));
  });
}
