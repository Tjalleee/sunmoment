// Owner, 19 Dec 2026: the car chargers read through evcc give one short
// sentence in the live line; the merge keeps them and does not count
// evcc's panels twice next to the inverter.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/live_reading.dart';
import 'package:sunmoment/devices/live_service.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/live_line.dart';

void main() {
  final now = DateTime.utc(2027, 5, 1, 12);

  test('a charging car is said', () {
    final r = LiveReading(at: now, source: 'evcc', evChargeW: 7200);
    expect(r.isEmpty, isFalse);
    expect(liveLineText(r, now), S.liveAutoLaadt(S.decimal(7.2, digits: 1)));
  });

  test('a waiting charger (under 100 W) says nothing', () {
    final r = LiveReading(at: now, source: 'evcc', evChargeW: 40);
    expect(r.isEmpty, isTrue);
    expect(liveLineText(r, now), isNull);
  });

  test('after the panels and the battery', () {
    final r = LiveReading(
        at: now, source: 'evcc', pvW: 3000, batterySocPct: 50, evChargeW: 1500);
    final t = liveLineText(r, now)!;
    expect(t, endsWith(S.liveAutoLaadt(S.decimal(1.5, digits: 1))));
    expect(t, startsWith(S.livePanelen(S.decimal(3.0, digits: 1))));
  });

  test('merge: evcc\'s panels are not added to the inverter\'s', () {
    final m = LiveService.merge([
      LiveReading(at: now, source: 'Fronius', pvW: 3000),
      LiveReading(at: now, source: 'evcc', pvW: 3100, evChargeW: 2000),
    ]);
    expect(m.pvW, 3100);
    expect(m.evChargeW, 2000);
  });

  test('merge without a charger keeps it null', () {
    final m = LiveService.merge([
      LiveReading(at: now, source: 'HomeWizard', gridW: 500),
      LiveReading(at: now, source: 'Fronius', pvW: 3000),
    ]);
    expect(m.evChargeW, isNull);
  });
}
