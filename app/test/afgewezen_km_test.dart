// Afgewezen 1352/1364 (18 Dec 2026): "Hoeveel laad je meestal?" from
// kilometres and the car's own use; the two-cars hint.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/l10n/strings.dart';

void main() {
  test('km × kWh/100 km, rounded, 1 to 200', () {
    expect(evKwhFromKm('120', '18'), 22); // 21.6
    expect(evKwhFromKm('40', '16,5'), 7); // 6.6
    expect(evKwhFromKm('3', '15'), 1);
    expect(evKwhFromKm('5000', '20'), 200);
  });

  test('nothing made up: no answer without both numbers', () {
    expect(evKwhFromKm('', '18'), isNull);
    expect(evKwhFromKm('120', ''), isNull);
    expect(evKwhFromKm('0', '18'), isNull);
    expect(evKwhFromKm('120', '-5'), isNull);
    expect(evKwhFromKm('120', '180'), isNull, reason: 'not per 100 km');
  });

  test('every language has the texts', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final t in [
        S.autoKmKnop,
        S.autoKmVeld,
        S.autoVerbruikVeld,
        S.autoTweeAutos
      ]) {
        expect(t.trim(), isNotEmpty, reason: '$l');
      }
    }
  });
}
