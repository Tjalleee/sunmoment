// Job 25 (own checks, 20 December 2026): edge cases of a live reading
// (lib/core/live_reading.dart): the limits of every guard, exactly at
// and just past them.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';

final _t = DateTime.utc(2027, 6, 21, 12);
LiveReading _r({double? g, double? pv, double? b, double? soc, DateTime? at,
        List<double>? socs, double? ev}) =>
    LiveReading(
        at: at ?? _t,
        source: 'test',
        gridW: g,
        pvW: pv,
        batteryW: b,
        batterySocPct: soc,
        batterySocs: socs,
        evChargeW: ev);

void main() {
  test('impossible numbers are dropped, not shown', () {
    final r = _r(
        g: double.infinity, pv: double.nan, b: -kLiveMaxW - 1, soc: 100.0001);
    expect([r.gridW, r.pvW, r.batteryW, r.batterySocPct], everyElement(isNull));
    expect(r.isEmpty, isTrue);
    expect(_r(g: -kLiveMaxW).gridW, -kLiveMaxW);
    expect(_r(soc: 0).batterySocPct, 0);
    expect(_r(soc: -0.1).batterySocPct, isNull);
    expect(_r(ev: -5).evChargeW, isNull);
  });

  test('two batteries: both percents valid or no pair at all', () {
    expect(_r(socs: [40, 60]).batterySocs, [40, 60]);
    expect(_r(socs: [40, 101]).batterySocs, isNull);
    expect(_r(socs: [40]).batterySocs, isNull);
  });

  test('fresh: two minutes back yes, a second more no; the future 1 minute',
      () {
    final r = _r(g: 500);
    expect(r.freshAt(_t.add(kLiveFreshFor)), isTrue);
    expect(r.freshAt(_t.add(kLiveFreshFor + const Duration(seconds: 1))),
        isFalse);
    expect(r.freshAt(_t.subtract(const Duration(minutes: 1))), isTrue);
    expect(r.freshAt(_t.subtract(const Duration(minutes: 1, seconds: 1))),
        isFalse);
  });

  test('100 W either way is the threshold for a sentence', () {
    expect(liveLine(_r(g: -100), _t)!.power, LivePower.surplus);
    expect(liveLine(_r(g: -99.9), _t), isNull);
    expect(liveLine(_r(g: 100), _t)!.power, LivePower.fromGrid);
    expect(liveLine(_r(pv: 100), _t)!.power, LivePower.panels);
    // With a grid reading the panels alone never make the sentence.
    expect(liveLine(_r(g: 50, pv: 3000), _t), isNull);
  });

  test('a stale reading says nothing, also about the battery', () {
    expect(liveLine(_r(soc: 50, at: _t.subtract(const Duration(hours: 1))), _t),
        isNull);
  });

  test('battery full: rounded up to the quarter, never after the sun', () {
    // 10 kWh at 50 %, charging 2.5 kW: 2 hours, 14:00 exactly.
    final r = _r(b: -2500, soc: 50);
    expect(batteryFullAt(r, 10), DateTime.utc(2027, 6, 21, 14));
    // One watt slower: just past 14:00, so 14:15.
    expect(batteryFullAt(_r(b: -2499, soc: 50), 10),
        DateTime.utc(2027, 6, 21, 14, 15));
    expect(batteryFullAt(r, 10, sunEndUtc: DateTime.utc(2027, 6, 21, 13, 59)),
        isNull);
    expect(batteryFullAt(r, 10, sunEndUtc: DateTime.utc(2027, 6, 21, 14)),
        DateTime.utc(2027, 6, 21, 14));
  });

  test('battery full: not when nearly full, slow, discharging, or far off',
      () {
    expect(batteryFullAt(_r(b: -2500, soc: 95), 10), isNull);
    expect(batteryFullAt(_r(b: -99, soc: 50), 10), isNull);
    expect(batteryFullAt(_r(b: 500, soc: 50), 10), isNull);
    expect(batteryFullAt(_r(b: -2500, soc: 50), 0), isNull);
    expect(batteryFullAt(_r(b: -2500, soc: 50), null), isNull);
    // 6 hours exactly is still said; more is too far.
    expect(batteryFullAt(_r(b: -1000, soc: 40), 10), isNotNull);
    expect(batteryFullAt(_r(b: -999, soc: 40), 10), isNull);
  });
}
