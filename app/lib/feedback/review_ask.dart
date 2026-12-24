import 'package:shared_preferences/shared_preferences.dart';

import '../data/shift_log.dart';
import '../data/sun_log.dart';
import 'error_log.dart';
import 'system.dart';
import '../core/place_clock.dart' show utcNow;

/// R11B (review 11, #6): when the app asks for a rating. Not at the tap
/// itself (that comes before the result, and a tap in a message or on the
/// widget never asked), but the next time the app comes to the front,
/// once the runs on the sun plus the runs in the cheap hours reach a step
/// of [reviewSteps] that was not asked yet. Homes without panels count
/// their runs on the price too. Each step once, kept under [reviewAskedKey].
const reviewSteps = [5, 25];

/// The highest step of [reviewSteps] already asked (0: none).
const reviewAskedKey = 'review_asked_v1';

/// The step to ask for with [runs] runs when [asked] was asked last, or
/// null when there is none.
int? reviewStepDue(int runs, int asked) {
  int? due;
  for (final step in reviewSteps) {
    if (step > asked && runs >= step) due = step;
  }
  return due;
}

/// Batch UI (P071-0): the card "terugverdiend" was closed: ask once, the
/// next time the app comes to the front.
const reviewAfterEarnedKey = 'review_after_earned_v1';

/// Review 210 (#6): no rating is asked while an error was logged in the
/// last [reviewQuietAfterError]; a step that is due waits until then.
const reviewQuietAfterError = Duration(days: 3);

/// True when one of [lines] (error_log.dart, each starting with its UTC
/// minute) is younger than [reviewQuietAfterError] at [nowUtc]. A line
/// dated after [nowUtc] (the clock was set back since) does not count:
/// it held the ask back until the clock passed that moment again, after
/// a year set back for a year.
bool hasRecentError(List<String> lines, DateTime nowUtc) {
  for (final line in lines) {
    final at = DateTime.tryParse(line.split(' ').first);
    if (at != null &&
        !at.isAfter(nowUtc) &&
        nowUtc.difference(at) < reviewQuietAfterError) {
      return true;
    }
  }
  return false;
}

/// Marks [reviewAfterEarnedKey]. Never fails.
Future<void> markReviewAfterEarnedBack() async {
  try {
    await SharedPreferencesAsync().setBool(reviewAfterEarnedKey, true);
  } catch (e) {
    await logError('review.mark', e, typeOnly: true);
  }
}

/// Asks for a rating when a step is due ([reviewStepDue]), or once after
/// the card "terugverdiend" was closed ([reviewAfterEarnedKey]); true
/// when it asked. The step is stored first: never twice, also when the dialog
/// does not show (Play and Apple limit that themselves). Not shortly after
/// an error ([hasRecentError]). Never fails.
Future<bool> askReviewIfDue(
    {Future<bool> Function()? request, DateTime? nowUtc}) async {
  try {
    final prefs = SharedPreferencesAsync();
    if (hasRecentError(
        await recentErrors(), nowUtc ?? utcNow())) {
      return false;
    }
    if (await prefs.getBool(reviewAfterEarnedKey) ?? false) {
      await prefs.remove(reviewAfterEarnedKey);
      await (request ?? SystemChannel.requestReview)();
      return true;
    }
    final asked = await prefs.getInt(reviewAskedKey) ?? 0;
    final sun = await SunLog.load();
    final shift = await ShiftLog.load();
    final runs = (sun.lifetimeRuns ?? sun.own.length) + shift.entries.where((e) => e.isRun).length;
    final due = reviewStepDue(runs, asked);
    if (due == null) return false;
    await prefs.setInt(reviewAskedKey, due);
    await (request ?? SystemChannel.requestReview)();
    return true;
  } catch (e) {
    await logError('review.ask', e, typeOnly: true);
    return false;
  }
}
