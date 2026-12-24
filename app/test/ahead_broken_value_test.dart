// A broken value under startAheadKey heals itself.

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/ahead.dart';
import 'package:sunmoment/background/notifications.dart' show AheadMessage;

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('keepStartsAhead writes over a broken value', () async {
    await SharedPreferencesAsync().setString(startAheadKey, '{kapot');
    final msg = AheadMessage(
        day: DateTime(2027, 6, 15),
        title: 't',
        body: 'b',
        atUtc: DateTime.utc(2027, 6, 15, 8));
    await withClock(Clock.fixed(DateTime.utc(2027, 6, 14, 18)), () async {
      await keepStartsAhead([msg],
          today: DateTime(2027, 6, 14), firstDay: DateTime(2027, 6, 15));
    });
    expect(await startAheadSetFor(DateTime(2027, 6, 15)), isTrue);
  });

  test('dropFutureStartsAhead removes a broken value', () async {
    await SharedPreferencesAsync().setString(startAheadKey, '[1,2]');
    await dropFutureStartsAhead();
    expect(await SharedPreferencesAsync().getString(startAheadKey), isNull);
    await SharedPreferencesAsync().setString(startAheadKey, '{kapot');
    await dropFutureStartsAhead();
    expect(await SharedPreferencesAsync().getString(startAheadKey), isNull);
  });
}
