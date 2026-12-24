// 9 December 2026 (owner's question about the car): where the rule book
// says exporting pays more than a kWh from the grid costs (Malta, Hong
// Kong, Qatar …), Today no longer plans the machines and the car on the
// sun: using it at home loses money there. The car's line on the cheap
// hours stays ([Settings.timingQuiet]).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/teruglever_loont_meer_vandaag_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';

Settings _place(String cc, String town, double lat, double lon, String tz) =>
    Settings(
        country: Country.world,
        placeName: town,
        lat: lat,
        lon: lon,
        placeCc: cc,
        placeTz: tz,
        hasPanels: true,
        panels: 10,
        evPhases: 1);

void main() {
  test('Malta, Hong Kong and Qatar: no plan on the sun, time quiet', () {
    for (final s in [
      _place('MT', 'Valletta', 35.9, 14.5, 'Europe/Malta'),
      _place('HK', 'Hong Kong', 22.3, 114.2, 'Asia/Hong_Kong'),
      _place('QA', 'Doha', 25.3, 51.5, 'Asia/Qatar'),
    ]) {
      expect(s.savings.none, NoMoney.exportMore, reason: s.placeCc);
      expect(s.ownUseSavesNothing, isTrue, reason: s.placeCc);
      expect(s.timingQuiet, isTrue, reason: s.placeCc);
    }
  });

  test('without panels nothing changes', () {
    final s = _place('MT', 'Valletta', 35.9, 14.5, 'Europe/Malta')
      ..hasPanels = false;
    expect(s.ownUseSavesNothing, isFalse);
  });

  test('a chosen day/night contract keeps the plan: its hours matter', () {
    final s = _place('TW', 'Taipei', 25.0, 121.5, 'Asia/Taipei')
      ..contract = const Contract(kind: ContractKind.timeOfUse);
    expect(s.ownUseSavesNothing, isFalse);
    // Audit of 9 December 2026, error 2: on the price alone, not the sun
    // (plan_op_prijs_vandaag_test.dart).
    expect(s.planOnPriceOnly, isTrue);
  });

  test('hourly prices keep the plan: their hours still matter', () {
    final s = _place('MT', 'Valletta', 35.9, 14.5, 'Europe/Malta')
      ..dynamicContract = true;
    expect(s.ownUseSavesNothing, isFalse);
  });

  test('elsewhere (Sarajevo) nothing changes', () {
    final s = _place('BA', 'Sarajevo', 43.9, 18.4, 'Europe/Sarajevo');
    expect(s.savings.none, isNot(NoMoney.exportMore));
    expect(s.ownUseSavesNothing, isFalse);
  });
}
