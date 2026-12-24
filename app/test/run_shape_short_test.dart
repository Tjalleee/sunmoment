import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/run_shape.dart';

void main() {
  test('a run under a minute ends at the next quarter hour', () {
    final p = runPieces(
        'own', DateTime.utc(2026, 1, 1, 10, 7), const Duration(seconds: 30));
    expect(p.single.toUtc, DateTime.utc(2026, 1, 1, 10, 15));
  });
}
