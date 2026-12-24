// Verbeteringen B5 (21 December 2026): the Android multicast lock is
// counted, so mDNS discovery and the SMA Energy Meter listener can overlap
// without one turning the lock off under the other.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/devices/multicast_lock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('B5: the multicast lock is counted', () {
    final calls = <bool>[];
    setUp(() {
      calls.clear();
      debugMulticastIsAndroid = true;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('app.sunmoment/system'),
              (c) async {
        if (c.method == 'multicastLock') {
          calls.add((c.arguments as Map)['on'] as bool);
        }
        return true;
      });
    });
    tearDown(() {
      debugMulticastIsAndroid = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('app.sunmoment/system'), null);
    });

    test('on before, off after, also after an error', () async {
      expect(await withMulticastLock(() async {
        expect(calls, [true]);
        return 7;
      }), 7);
      expect(calls, [true, false]);
      await expectLater(
          withMulticastLock<void>(() async => throw StateError('x')),
          throwsStateError);
      expect(calls, [true, false, true, false]);
      expect(multicastLockHolders, 0);
    });

    test('nested or overlapping use keeps it on until the last ends',
        () async {
      await withMulticastLock(() async {
        await withMulticastLock(() async {});
        expect(calls, [true], reason: 'still held by the outer one');
      });
      expect(calls, [true, false]);
    });

    test('not Android: no call', () async {
      debugMulticastIsAndroid = false;
      await withMulticastLock(() async {});
      expect(calls, isEmpty);
    });
  });

}
