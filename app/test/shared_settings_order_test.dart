import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/sync/shared_settings.dart';

void main() {
  test('key order in nested maps does not count as a change', () {
    final old = {
      'contract': {'a': 1, 'b': {'x': 2, 'y': 3}},
    };
    final now = {
      'contract': {'b': {'y': 3, 'x': 2}, 'a': 1},
    };
    expect(SharedSettingsStore.changedFrom(old, now), isFalse);
    expect(SharedSettingsStore.changesBetween(old, now), isEmpty);
    expect(
        SharedSettingsStore.changedFrom(old, {
          'contract': {'a': 2, 'b': {'x': 2, 'y': 3}},
        }),
        isTrue);
  });
}
