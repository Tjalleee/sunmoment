// The estimate files now carry a licence block ("lic": CC BY 4.0, maker,
// credits) and a provenance block ("herkomst"), and the Ontario files the
// IESO copyright notice (app/tool/prijsschatting/licentie.py, legal
// review 23-12-2026). The app reads only the price fields: these extra
// fields must be ignored. The fixtures are real output of the Python
// pipeline (made and checked by app/tool/prijsschatting_test.py,
// FixtureTest), with invented prices.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/price_quality.dart';

String _fixture(String name) =>
    File('test/fixtures/$name').readAsStringSync();

void main() {
  test('a European estimate file with lic and herkomst still reads', () {
    final p = DayPrices.parse(_fixture('schatting_nl_2026-12-21.json'));
    expect(p.estimate, isTrue);
    expect(p.zone, 'NL');
    expect(p.step, const Duration(minutes: 15));
    expect(p.prices, hasLength(96));
    expect(p.lo, hasLength(96));
    expect(p.hi, hasLength(96));
    expect(p.chanceNegative, hasLength(96));
    expect(p.fits(PriceZone.nlEstimate, '2026-12-21'), isTrue);
    expect(p.fits(PriceZone.nl, '2026-12-21'), isFalse);
  });

  test('an Ontario forecast file with the IESO notice still reads', () {
    final p = DayPrices.parse(_fixture('schatting_on_2026-12-22.json'));
    expect(p.estimate, isTrue);
    expect(p.zone, 'ON');
    expect(p.prices, hasLength(24));
    expect(p.startUtc, DateTime.utc(2026, 12, 22, 5));
  });

  test('the quality file with lic and herkomst still reads', () {
    final q = PriceQuality.parse(_fixture('schatting_kwaliteit_2026-12-20.json'));
    expect(q, isNotNull);
    expect(q!.updated, DateTime(2026, 12, 20));
    // No European estimate since 24-12-2026 (Energinet prices not allowed).
    expect(q.zones['NL'], isNotNull);
    expect(q.published('NL'), isNull);
    expect(q.published('ON'), isNull);
    expect(q.zones['ON']!.method, EstimateMethod.ahead);
  });
}
