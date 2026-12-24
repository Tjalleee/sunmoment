// Review-N2008 (review repo, 18 Dec 2026).
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler/pipeline.dart';
import 'package:sunmoment/data/settings.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    SharedPreferences.setMockInitialValues({});
  });

  test('a stamp from the future (clock set back) is not "recent"', () async {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    final at = DateTime.utc(2026, 12, 18, 9);
    await withClock(Clock.fixed(at), () => markPipelineRan(s));
    expect(
        await withClock(
            Clock.fixed(at.add(const Duration(minutes: 30))),
            () => pipelineRanRecently(s)),
        isTrue);
    expect(
        await withClock(
            Clock.fixed(at.subtract(const Duration(minutes: 30))),
            () => pipelineRanRecently(s)),
        isFalse);
  });
}