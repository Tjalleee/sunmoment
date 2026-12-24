// "Today" and pinned times for tests, on the roof's clock
// (lib/core/place_clock.dart), never the phone's: the suite must pass in
// any time zone, also where the phone's date is not the roof's.
import 'package:clock/clock.dart';
import 'package:sunmoment/core/place_clock.dart';

/// The zone of the Dutch test roofs (Utrecht and the like).
const nlZone = 'Europe/Amsterdam';

/// Today on the roof's clock in [zone], as a date. Also sets that zone,
/// as the Today screen and the morning task do for such a roof.
DateTime roofToday([String zone = nlZone]) {
  usePlaceZone(zone);
  final n = placeNow();
  return DateTime(n.year, n.month, n.day);
}

/// Midnight UTC of the roof's today: the first day for FakeWeatherSource.
DateTime roofTodayUtc([String zone = nlZone]) {
  final d = roofToday(zone);
  return DateTime.utc(d.year, d.month, d.day);
}

/// Runs [body] with "now" (placeNow, utcNow) pinned at [hour]:[minute]
/// of today on the roof's clock, so a test does not depend on the time it
/// runs. Inside testWidgets too: the widgets built in [body] see the pin.
/// With [date], that day instead of today (a test that needs a weekday:
/// a weekend can be cheap all day on fixed hours).
Future<T> atRoofTime<T>(int hour, int minute, Future<T> Function() body,
    {String zone = nlZone, DateTime? date}) {
  final d = date ?? roofToday(zone);
  if (date != null) usePlaceZone(zone);
  final at = placeToUtc(DateTime(d.year, d.month, d.day, hour, minute));
  return withClock(Clock.fixed(at), body);
}
