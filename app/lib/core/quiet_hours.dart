import '../config.dart' show ownAwakeHoursEnabled;
import 'outage_windows.dart';
import 'place_clock.dart';

/// Hand-started runs and runs that need someone at home (the dryer) only
/// start between these hours on the town's clock. Own choice: nobody is
/// asked to get up at night.
/// With [ownAwakeHoursEnabled] the hours [setAwakeHours] gave.
int get kAwakeFromHour => ownAwakeHoursEnabled ? _awakeFrom : 7;
int get kAwakeUntilHour => ownAwakeHoursEnabled ? _awakeUntil : 22;
int _awakeFrom = 7, _awakeUntil = 22;

/// Own awake hours ([ownAwakeHoursEnabled]): from [from] up to [until] on
/// the town's clock, within one day and at least 8 hours long, so a hand
/// start always has room. Anything else keeps 07:00–22:00. Returns
/// whether the hours were taken.
bool setAwakeHours(int from, int until) {
  final ok = from >= 0 && until <= 24 && until - from >= 8;
  _awakeFrom = ok ? from : 7;
  _awakeUntil = ok ? until : 22;
  return ok;
}

/// "Niet plannen tussen … en …" (r4-b2, review 4, #5): hours on the
/// town's clock in which no run on the price may lie, from [fromHour] up
/// to [toHour] (22 and 7: the night). Neighbours in a flat, a rest time
/// in a rented house. Off by default ([Settings.quietRange]).
class QuietHours {
  final int fromHour;
  final int toHour;

  /// Review 101 (#2): minutes past [fromHour] and [toHour] (0, 15, 30 or
  /// 45: [touches] looks every quarter hour), for 22:30 or 19:30.
  final int fromMinute;
  final int toMinute;

  /// A second block kept free as well ([kSecondQuietBlock]): a midday
  /// rest beside the night. Null: one block.
  final QuietHours? also;

  /// The hours without power on a schedule ([OutageWindows]), kept free by
  /// the same rules. Null: none. Only in what a plan gets
  /// ([Settings.noRunHours]), not in the hours people sleep.
  final OutageWindows? outages;
  const QuietHours(this.fromHour, this.toHour,
      {this.fromMinute = 0, this.toMinute = 0, this.also, this.outages});

  /// Only the hours without power [w].
  const QuietHours.outages(OutageWindows w) : this(0, 0, outages: w);

  /// These hours with [w] beside them.
  QuietHours withOutages(OutageWindows? w) => QuietHours(fromHour, toHour,
      fromMinute: fromMinute, toMinute: toMinute, also: also, outages: w);

  /// [outages], also those of [also].
  OutageWindows? get allOutages => outages ?? also?.allOutages;

  /// Whether these are hours people sleep or want quiet, beside any
  /// [outages].
  bool get hasQuiet =>
      fromHour * 60 + fromMinute != toHour * 60 + toMinute ||
      (also?.hasQuiet ?? false);

  /// Whether the wall time [w] lies in these hours.
  bool containsWall(DateTime w) {
    if (outages?.containsWall(w) ?? false) return true;
    if (also?.containsWall(w) ?? false) return true;
    final from = fromHour * 60 + fromMinute, to = toHour * 60 + toMinute;
    if (from == to) return false;
    final m = w.hour * 60 + w.minute;
    return from < to ? m >= from && m < to : m >= from || m < to;
  }

  /// Whether any part of [startUtc, endUtc) lies in these hours: its
  /// start, and every quarter hour after it (the hours begin on a quarter hour,
  /// and every town's clock is a whole number of quarter hours from UTC).
  /// Logic cycle 2, round 5: the steps went 15 minutes from the start, so
  /// a start like 08:55 checked 11:55 and then 12:10, and a stretch to
  /// 12:03 missed quiet hours from 12:00. The app's starts are on the half
  /// hour, so nothing was planned wrong; this keeps it true for any start.
  bool touches(DateTime startUtc, DateTime endUtc) {
    if (!startUtc.isBefore(endUtc)) return false;
    if (allOutages?.touches(startUtc, endUtc) ?? false) return true;
    if (!hasQuiet) return false;
    // Update 1 (u1msg): fields only ([placeFields]).
    if (containsWall(placeFields(startUtc))) return true;
    const q = 15 * 60 * 1000;
    final ms = startUtc.millisecondsSinceEpoch;
    for (var t = DateTime.fromMillisecondsSinceEpoch(ms - ms % q + q,
            isUtc: true);
        t.isBefore(endUtc);
        t = t.add(const Duration(minutes: 15))) {
      if (containsWall(placeFields(t))) return true;
    }
    return false;
  }

  /// [touches] for a planned run: it also stays [OutageWindows.margin]
  /// away from hours without power.
  bool touchesRun(DateTime startUtc, DateTime endUtc) =>
      touches(startUtc, endUtc) ||
      (allOutages?.touches(startUtc.subtract(OutageWindows.margin),
              endUtc.add(OutageWindows.margin)) ??
          false);

  @override
  bool operator ==(Object other) =>
      other is QuietHours &&
      other.fromHour == fromHour &&
      other.toHour == toHour &&
      other.fromMinute == fromMinute &&
      other.toMinute == toMinute &&
      other.also == also &&
      other.outages == outages;

  @override
  int get hashCode =>
      Object.hash(fromHour, toHour, fromMinute, toMinute, also, outages);
}
