// Review (messages and background tasks): a message set ahead whose
// moment passed while the phone did not let SunMoment show messages
// never came, so it counts for nothing ([AheadLog.countCame]).
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/core/place_clock.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  final day = DateTime(2020, 1, 2);
  final entry = (
    day: isoDay(day),
    kind: aheadMorning,
    atUtc: DateTime.utc(2020, 1, 2, 7),
    steady: '${isoDay(day)}|x',
  );

  test('not shown: dropped, not counted', () async {
    await AheadLog.keep([entry], today: day);
    await AheadLog.countCame(shown: false);
    expect(await NudgeLog.has(day), isFalse);
    expect(await NudgeLog.steadyStreak(), isNull);
    expect(await AheadLog.load(), isEmpty);
  });

  test('shown or unknown: counted as before', () async {
    await AheadLog.keep([entry], today: day);
    await AheadLog.countCame();
    expect(await NudgeLog.has(day), isTrue);
    expect(await NudgeLog.steadyStreak(), entry.steady);
  });
}
