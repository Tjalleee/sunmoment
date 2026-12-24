import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/battery.dart';
import 'package:sunmoment/data/settings.dart';

// kOwnBatteryRoundTrip: the home battery's own round trip instead of one
// manufacturer's 89 %.
void main() {
  tearDown(() {
    ownBatteryRoundTripEnabled = kOwnBatteryRoundTrip;
  });

  test('off by default: the manufacturer figure, whatever is stored', () {
    expect(kOwnBatteryRoundTrip, isTrue); // on since 5 December 2026
    ownBatteryRoundTripEnabled = false;
    final b = Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      battery: BatteryKind.home,
      homeBatteryKwh: 10,
      homeBatteryRoundTripPct: 95,
    ).homeBatterySpec!;
    expect(b.roundTripEff, kBatteryRoundTrip);
    expect(b.inEff * b.outEff, closeTo(kBatteryRoundTrip, 1e-9));
  });

  test('on: the stored percent is what the estimate uses', () {
    ownBatteryRoundTripEnabled = true;
    final s = Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      battery: BatteryKind.home,
      homeBatteryKwh: 10,
      homeBatteryRoundTripPct: 95,
    );
    expect(s.homeBatterySpec!.roundTripEff, closeTo(0.95, 1e-9));
    expect(s.homeBatterySpec!.inEff * s.homeBatterySpec!.outEff,
        closeTo(0.95, 1e-9));
    s.homeBatteryRoundTripPct = null;
    expect(s.homeBatterySpec!.roundTripEff, kBatteryRoundTrip);
  });

  test('stored with the home battery and read back, out of range dropped', () {
    final s = Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      homeBatteryKwh: 10,
      homeBatteryRoundTripPct: 92,
    );
    final back = Settings.fromJson(s.toJson());
    expect(back.homeBatteryRoundTripPct, 92);
    final j = s.toJson();
    (j['homeBattery'] as Map)['roundTrip'] = 40;
    expect(Settings.fromJson(j).homeBatteryRoundTripPct, isNull);
  });
}
