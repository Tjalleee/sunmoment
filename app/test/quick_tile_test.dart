// V3 (kQuickTile): the app start tells Android whether the Quick Settings
// tile "Wanneer aan?" is offered (QuickTileService.kt). The tile's own
// text is tested on the JVM (android/app/src/test, QuickTileTextTest).
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/feedback/quick_tile.dart';

const _system = MethodChannel('app.sunmoment/system');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_system, (call) async {
      calls.add(call);
      return true;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_system, null);
    debugDefaultTargetPlatformOverride = null;
    quickTileEnabled = kQuickTile;
  });

  test('the flag is on', () {
    expect(kQuickTile, isTrue);
  });

  test('Android: the start offers the tile while the flag is on', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    quickTileEnabled = true;
    expect(await applyQuickTile(), isTrue);
    expect(calls, hasLength(1));
    expect(calls.single.method, 'quickTile');
    expect(calls.single.arguments, {'on': true});
  });

  test('Android: flag off takes the tile away', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    quickTileEnabled = false;
    expect(await applyQuickTile(), isTrue);
    expect(calls.single.arguments, {'on': false});
  });

  test('iOS: nothing is asked', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(await applyQuickTile(), isFalse);
    expect(calls, isEmpty);
  });

  test('no receiver (tests, background): no error', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_system, null);
    expect(await applyQuickTile(), isTrue);
  });
}
