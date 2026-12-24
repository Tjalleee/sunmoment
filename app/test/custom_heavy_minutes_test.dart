import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/data/settings.dart';

void main() {
  tearDown(() => customHeavyMinutesEnabled = kCustomHeavyMinutes);

  const a = CustomAppliance(
      id: 'eigen_1',
      name: 'Oven',
      watt: 2000,
      minutes: 90,
      heavyAtStart: true,
      heavyMinutes: 45);

  test('switch off: the heavy part stays 15 minutes', () {
    customHeavyMinutesEnabled = false;
    expect(a.toAppliance().peakDuration, const Duration(minutes: 15));
  });

  test('switch on: the heavy part lasts as long as set, never past the run',
      () {
    customHeavyMinutesEnabled = true;
    expect(a.toAppliance().peakDuration, const Duration(minutes: 45));
    expect(a.copyWith(minutes: 30).toAppliance().peakDuration,
        const Duration(minutes: 30));
    expect(a.copyWith(heavyAtStart: false).toAppliance().peakDuration,
        const Duration(minutes: 90));
  });

  test('JSON: kept, and left out at the default', () {
    final back = CustomAppliance.fromJson(a.toJson())!;
    expect(back.heavyMinutes, 45);
    expect(a.copyWith(heavyMinutes: 15).toJson().containsKey('heavyMinutes'),
        isFalse);
    expect(CustomAppliance.fromJson({...a.toJson(), 'heavyMinutes': 52})!
        .heavyMinutes, 45);
  });
}
