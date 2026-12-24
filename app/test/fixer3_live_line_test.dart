// Fixer 3 (review 8): the live line does not call a battery that empties
// into the house "van de zon", does not call a few hundred watts to spare
// "een goed moment", and does not blame the panels while a full battery
// may have them cut back.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/live_line.dart';

void main() {
  final now = DateTime.utc(2026, 11, 3, 12);

  group('"Batterij vol" with the grid near 0', () {
    test('a full battery discharging into the house: its charge', () {
      final r = LiveReading(
          at: now,
          source: 'x',
          gridW: 20,
          pvW: 300,
          batteryW: 1500,
          batterySocPct: 97);
      final text = liveLineText(r, now)!;
      expect(text, isNot(contains(S.liveBatterijVol)));
      expect(text, contains(S.liveBatterij(97)));
    });
    test('a full battery standing still: "Batterij vol" stays', () {
      final r = LiveReading(
          at: now,
          source: 'x',
          gridW: 20,
          pvW: 1200,
          batteryW: 0,
          batterySocPct: 97);
      expect(liveLineText(r, now), contains(S.liveBatterijVol));
    });
    test('the battery power not known: its charge', () {
      final r = LiveReading(
          at: now, source: 'x', gridW: 20, pvW: 1200, batterySocPct: 97);
      expect(liveLineText(r, now), S.liveBatterij(97));
    });
  });

  group('"een goed moment" only with enough to spare', () {
    test('the threshold is the dryer, the lightest built-in appliance', () {
      expect(kLiveAdviseMinKw, 0.8);
    });
    test('0.4 kW over: only stated', () {
      final r = LiveReading(at: now, source: 'x', gridW: -400);
      expect(liveLineText(r, now), S.liveOverKort(S.decimal(0.4, digits: 1)));
    });
    test('1.8 kW over: the advice', () {
      final r = LiveReading(at: now, source: 'x', gridW: -1800);
      expect(liveLineText(r, now), S.liveOver(S.decimal(1.8, digits: 1)));
    });
  });

  group('"minder dan verwacht" and a full battery', () {
    test('full battery, nothing from the grid: no comparison', () {
      final r = LiveReading(
          at: now, source: 'x', gridW: 0, pvW: 300, batterySocPct: 99);
      expect(lessSunThanExpected(r, now, 3.0), isFalse);
    });
    test('full battery, taking from the grid: still compared', () {
      final r = LiveReading(
          at: now, source: 'x', gridW: 800, pvW: 300, batterySocPct: 99);
      expect(lessSunThanExpected(r, now, 3.0), isTrue);
    });
    test('a battery not full: still compared', () {
      final r = LiveReading(
          at: now, source: 'x', gridW: 0, pvW: 300, batterySocPct: 60);
      expect(lessSunThanExpected(r, now, 3.0), isTrue);
    });
  });
}
