import 'dart:math';

import 'pv_system.dart';
import 'solar_position.dart';

/// Where the forecast comes from. One interface, swappable per region and
/// per licence situation (free non-commercial vs commercial), as required by
/// the product plan ("WeerBron" layer).
abstract class WeatherSource {
  /// Human-readable attribution, shown in the app ("Weerdata: ...").
  String get attribution;

  /// Forecast for a rounded location. Implementations must put only the
  /// rounded coordinates (and dates) in the request — never anything else
  /// about the user. The IP address is unavoidable and is disclosed in the
  /// privacy texts.
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  });
}

/// Deterministic fake forecast for tests, previews and offline development.
/// Clear-sky-ish bell curve with an optional cloudy factor per day.
class FakeWeatherSource implements WeatherSource {
  final List<double> cloudFactorPerDay; // 1.0 = clear, 0.1 = dark
  final DateTime firstDayUtc;

  /// The air temperature per day, °C (12 for a day not listed).
  final List<double> tempPerDay;

  FakeWeatherSource({
    required this.firstDayUtc,
    this.cloudFactorPerDay = const [1.0, 0.6],
    this.tempPerDay = const [],
  });

  @override
  String get attribution => 'Testdata';

  @override
  Future<List<WeatherStep>> forecast({
    required double latitude,
    required double longitude,
    int days = 2,
  }) async {
    final steps = <WeatherStep>[];
    for (var d = 0; d < days; d++) {
      final factor = d < cloudFactorPerDay.length ? cloudFactorPerDay[d] : 0.7;
      final day = DateTime.utc(
        firstDayUtc.year,
        firstDayUtc.month,
        firstDayUtc.day,
      ).add(Duration(days: d));
      for (var h = 0; h < 24; h++) {
        final start = day.add(Duration(hours: h));
        final sun = solarPosition(
          start.add(const Duration(minutes: 30)),
          latitude,
          longitude,
        );
        final clearGhi =
            sun.isUp ? 950.0 * cos(sun.zenithDeg * pi / 180.0) : 0.0;
        final ghi = max(0.0, clearGhi) * factor;
        final split = erbs(ghi, sun.zenithDeg, factor);
        steps.add(WeatherStep(
          startUtc: start,
          duration: const Duration(hours: 1),
          ghi: ghi,
          dni: split.$1,
          dhi: split.$2,
          temperatureC: d < tempPerDay.length ? tempPerDay[d] : 12,
          windMs: 3,
        ));
      }
    }
    return steps;
  }

  /// Splits the fake sky's sunlight [ghi] into (direct on the sun's line,
  /// diffuse), W/m². Despite its name this is NOT the Erbs model (that is
  /// `erbsSplit` in core/pv_model.dart, for real forecasts): a
  /// fixed share, 20% diffuse on a clear day ([factor] above 0.8), 80% on
  /// a cloudy one. Test data only.
  (double, double) erbs(double ghi, double zenithDeg, double factor) {
    if (ghi <= 0 || zenithDeg >= 90) return (0, 0);
    final cosZen = cos(zenithDeg * pi / 180.0);
    final diffuseShare = factor > 0.8 ? 0.2 : 0.8;
    final dhi = ghi * diffuseShare;
    final dni = (ghi - dhi) / cosZen;
    return (dni, dhi);
  }
}
