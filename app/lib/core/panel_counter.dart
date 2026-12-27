// What a linked device's own counter says the panels gave in total, and
// whether a moment is "after the sun of a day": the two things a whole
// day's real yield needs (data/device_yield.dart). Pure: no I/O.
library;

import 'place_clock.dart' show isoDay, placeFields;
import 'solar_position.dart' show solarPosition;

/// A device's lifetime counter of what the panels produced. Only a
/// counter that never starts again: a day counter can start over during
/// the day (an inverter that restarts in low light), and nothing tells.
class PanelCounter {
  /// The whole life's production so far, Wh.
  final double wh;

  /// The smallest step the device gives it in, Wh.
  final double stepWh;

  /// When the device itself last heard it (UTC); null: with this answer.
  final DateTime? at;

  /// The most the inverters may give now as the device says it (W), only
  /// when they are held below their own maximum; null: not held, or not
  /// said.
  final double? limitW;

  /// The inverter says it is held back at this moment.
  final bool heldBack;

  /// Counted at the panels, so a battery changes nothing. False: at the
  /// inverter's output, where what a battery behind the same inverter
  /// gives is counted too.
  final bool atPanels;

  const PanelCounter(this.wh,
      {this.stepWh = 1, this.at, this.limitW, this.heldBack = false,
      this.atPanels = false});

  /// Null for anything that is not a counter: not finite, or not above 0.
  static PanelCounter? of(double? wh,
          {double stepWh = 1,
          DateTime? at,
          double? limitW,
          bool heldBack = false,
          bool atPanels = false}) =>
      wh == null || !wh.isFinite || wh <= 0
          ? null
          : PanelCounter(wh,
              stepWh: stepWh, at: at, limitW: limitW, heldBack: heldBack,
              atPanels: atPanels);
}

/// Below this height of the sun (degrees) what the panels still give is
/// nothing next to the day: at most 2 % of a clear day on any roof, both
/// ends together (test/leren_van_omvormer_test.dart measures it with the
/// app's own model).
const kSunDoneDeg = 3.0;

/// The same for the moment a gateway last heard its inverters: a micro
/// inverter without a battery switches off a little before the sun is
/// that low.
const kSunLastHeardDeg = 6.0;

/// The day ('yyyy-mm-dd', the place's clock) whose sun is over at [utc]
/// and after which no other sun came up yet: this evening, or, in the
/// early morning, yesterday. Null while the sun of a day is up. The sun
/// decides, not a clock time, so a change to summer time or another
/// time zone changes nothing.
String? dayDoneAt(DateTime utc, double lat, double lon,
    {double belowDeg = kSunDoneDeg}) {
  final sun = solarPosition(utc.toUtc(), lat, lon);
  if (sun.elevationDeg >= belowDeg) return null;
  final t = placeFields(utc.toUtc());
  return isoDay(DateTime(t.year, t.month, t.hour < 12 ? t.day - 1 : t.day));
}

/// The day before [day] ('yyyy-mm-dd').
String dayBefore(String day) {
  final d = DateTime.parse(day);
  return isoDay(DateTime(d.year, d.month, d.day - 1));
}

/// The step of a decimal number as it was written: '40747.87' is counted
/// in hundredths. At most a thousandth, at least a whole.
double stepOf(Object? written) {
  final s = '$written'.trim();
  final dot = s.indexOf('.');
  final n = dot < 0 ? 0 : (s.length - dot - 1).clamp(0, 3);
  return const [1.0, 0.1, 0.01, 0.001][n];
}
