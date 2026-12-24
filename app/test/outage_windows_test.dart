import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/outage_windows.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/quiet_hours.dart';

void main() {
  // Group U: the slots are on the town's clock; Amsterdam in December
  // (UTC+1), not the machine's zone (Auckland is UTC+13).
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));
  const w = OutageWindows([QuietHours(10, 12), QuietHours(18, 20)]);
  final a = (DateTime.utc(2026, 12, 4, 9), DateTime.utc(2026, 12, 4, 10, 30));
  final b = (DateTime.utc(2026, 12, 4, 13), DateTime.utc(2026, 12, 4, 15));

  tearDown(() => outageWindowsEnabled = kOutageWindows);

  test('off by default: nothing is blocked', () {
    expect(kOutageWindows, isFalse);
    outageWindowsEnabled = false;
    expect(w.touches(a.$1, a.$2), isFalse);
    expect(w.clear([a, b]), [a, b]);
  });

  test('on: runs touching a slot are dropped', () {
    outageWindowsEnabled = true;
    expect(w.touches(a.$1, a.$2), isTrue);
    expect(w.touches(b.$1, b.$2), isFalse);
    expect(w.clear([a, b]), [b]);
  });
}
