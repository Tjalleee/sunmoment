// Common makers that were missing in the timer help: India, Argentina,
// Brazil, South Africa, Korea, and a heat pump water heater.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/data/timer_brands.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/timer_help.dart';

TimerBrandEntry entry(String brand, TimerMachine a, [String? model]) =>
    timerBrandEntries.firstWhere((e) =>
        e.brand == brand &&
        e.appliance == a &&
        (model == null || e.model == model));

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  test('start or ready, as each manual says', () {
    for (final (b, a, m, k) in [
      ('IFB', TimerMachine.washer, null, TimerKind.startIn),
      ('Drean', TimerMachine.washer, null, TimerKind.startIn),
      ('Drean', TimerMachine.washerDryer, null, TimerKind.readyIn),
      ('Defy', TimerMachine.washer, null, TimerKind.startIn),
      ('Electrolux', TimerMachine.washer, 'LFE14', TimerKind.startIn),
      ('Gorenje', TimerMachine.dishwasher, null, TimerKind.startIn),
      ('LG', TimerMachine.dishwasher, null, TimerKind.startIn),
    ]) {
      expect(entry(b, a, m).kind, k, reason: '$b $a');
    }
  });

  test('the button in Spanish; the countdown goes on after a power cut', () {
    useLanguage(AppLanguage.es);
    final lines = timerBrandLines(entry('Drean', TimerMachine.washer));
    expect(lines, contains(S.timerMerkNaam('Inicio Diferido')));
    expect(lines, contains(S.timerMerkStroomBlijft));
    expect(lines, contains(S.timerMerkStopTimer));
  });

  test('the water heater takes the clock times of the app', () {
    expect(timerBrandLines(entry('Ariston', TimerMachine.waterHeater)),
        contains(S.timerMerkVenster));
  });

  test('a Korean name finds the maker', () {
    expect(timerBrandsFor('삼성'), ['Samsung']);
    expect(timerBrandsFor('엘지'), ['LG']);
  });
}
