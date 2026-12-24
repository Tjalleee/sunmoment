// Without panels and with one price all day, Today had little more than
// "the time does not matter" (owner, November 2026: "erg kaal"). This card
// shows the weather the app has anyway: when the sun is strongest, how
// warm it gets, and the sun of the coming days. Only the weather: no
// saving (no panels, one price) and never dry weather (the forecast has
// no rain).
library;

import 'package:flutter/material.dart';

import '../../core/place_clock.dart';
import '../../core/day_plan.dart';
import '../../core/season.dart' show kTropicLatitudeDeg;
import '../../core/sun_hours.dart';
import '../../core/week_ahead.dart';
import '../../core/temp_unit.dart';
import '../../data/settings.dart';
import '../../l10n/strings.dart';
import '../theme.dart';
import '../icon_scale.dart';
import 'today_model.dart';
import 'week_strip.dart';
import '../app_icon.dart';

/// The highest temperature from which the line about the washing outside
/// shows on a sunny day, °C. Own choice: below it a sunny day dries
/// slowly.
const kWarmForWashing = 12.0;

/// R3-C (review 6, §1.44, E-35): the washing only dries outside with
/// enough daylight still to come: this many hours with sun in the
/// forecast after now. Own choice (the review's "bv. vijf").
const kWashingDaylightHours = 5.0;

/// R3-C (§1.44): the dark months, in which the line never shows: at 12 °C
/// on a short, damp day the washing does not dry outside. The forecast
/// has no humidity and no real wind for every source
/// ([WeatherStep.windMs] is a fixed number in some), so the review's
/// "otherwise not in the winter months" holds: November to February
/// north of the equator, May to August south of it. Own choice. Group AA
/// (round 5): not between the tropics ([washingWeather]): Singapore or
/// Quito has no short days, and the line never showed there for four
/// months of the year.
bool darkMonth(int month, {required bool southern}) =>
    const {11, 12, 1, 2}.contains(southern ? (month + 5) % 12 + 1 : month);

/// A sunny day that gets at least [kWarmForWashing] warm, outside the
/// dark months ([darkMonth], by [latitude]) and with at least
/// [kWashingDaylightHours] of daylight left after [nowUtc]: weather for
/// the washing outside (the sky card's line, and with panels the
/// line-dry tip; review 4, item 8).
bool washingWeather(DayData day,
    {required double latitude, DateTime? nowUtc}) {
  if (!day.hasForecast || day.plan.verdict != DayVerdict.zonnig) return false;
  if (latitude.abs() >= kTropicLatitudeDeg &&
      darkMonth(day.day.month, southern: latitude < 0)) {
    return false;
  }
  final now = nowUtc ?? utcNow();
  var light = 0.0;
  for (final s in day.steps) {
    // P038-1: only sun worth naming dries washing, not the low evening
    // (or midnight) sun.
    if (!(s.ghi >= kNameSunGhi)) continue;
    final end = s.startUtc.add(s.duration);
    if (!end.isAfter(now)) continue;
    final from = s.startUtc.isAfter(now) ? s.startUtc : now;
    light += end.difference(from).inMinutes / 60;
  }
  if (light < kWashingDaylightHours) return false;
  final warmest = maxTempOf(day.steps);
  return warmest != null && warmest >= kWarmForWashing;
}

/// "Zon en temperatuur": the day's sun and temperature, and the coming
/// days with their sun bars and temperatures (the week strip).
class SkyCard extends StatelessWidget {
  final DayData day;
  final WeekOutlook week;
  final int tab;
  final Settings settings;
  final VoidCallback onTomorrow;

  /// After the first week the bars' key folds behind (i) (r5-b, review
  /// 5, §5.5).
  final bool legendFolded;

  /// Ronde 5, groep V (V10): there is no forecast; [day] is a typical day
  /// for the time of the year (core/pv_model.dart, typicalDaySteps). This
  /// card shows only the weather, so it says nothing about that day: "Vandaag
  /// vooral zon tussen 11:00 en 15:00" under "Geen weerbericht" read as a
  /// forecast.
  final bool typical;
  const SkyCard(
      {super.key, required this.day,
      required this.week,
      required this.tab,
      required this.settings,
      required this.onTomorrow,
      this.legendFolded = false,
      this.typical = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final isToday = tab == 0;
    final lines = <Widget>[];
    if (day.hasForecast && !typical) {
      final strong = day.plan.verdict == DayVerdict.weinigZon
          ? null
          : strongestSun(day.steps,
              latitude: settings.lat, longitude: settings.lon);
      lines.add(Text(
          strong == null
              ? S.zonWeinig(isToday: isToday)
              : S.zonVooral(clockAt(strong.fromUtc), clockAt(strong.toUtc),
                  isToday: isToday),
          key: const ValueKey('zon_vooral'),
          style: theme.textTheme.bodyLarge));
      final warmest = maxTempOf(day.steps);
      if (warmest != null) {
        final f = usesFahrenheit(settings.placeCc);
        lines.add(Text(
            S.wordtTot(shownTemp(warmest, fahrenheit: f), fahrenheit: f),
            key: const ValueKey('zon_temp'),
            style: theme.textTheme.bodyMedium?.copyWith(color: muted)));
      }
      // Washing on the line: only with the washing machine and without a
      // dryer (the dryer has its own tip on a sunny day).
      final ids = settings.applianceIds;
      if (washingWeather(day, latitude: settings.lat) &&
          ids.contains(Appliance.washer.id) &&
          !ids.contains(Appliance.dryer.id)) {
        lines.add(Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(S.wasBuiten,
              key: const ValueKey('was_buiten'),
              style: theme.textTheme.bodyMedium),
        ));
      }
    }
    final strip = WeekStrip(
        week: week,
        tab: tab,
        onTomorrow: onTomorrow,
        settings: settings,
        onHabitsChanged: () {},
        weatherOnly: true,
        legendFolded: legendFolded);
    if (lines.isEmpty && week.coming.length < 3) return const SizedBox.shrink();
    return Card(
      key: const ValueKey('zon_kaart'),
      // Spacing standard (21 Nov 2026): 12 between blocks.
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              AppIcon(Icons.wb_sunny_outlined,
                  size: scaledIconSize(context, 20),
                  color: SunColors.of(context).sunText),
              const SizedBox(width: 8),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(S.zonEnTemperatuur,
                      style: theme.textTheme.titleSmall),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            ...lines,
            strip,
            // R5-B (user test: "wat heb ik aan de app zonder panelen?"):
            // why this card is here when the time does not matter for
            // the bill.
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(S.zonKaartWaarom,
                  key: const ValueKey('zon_kaart_waarom'),
                  style: theme.textTheme.bodySmall?.copyWith(color: muted)),
            ),
          ],
        ),
      ),
    );
  }
}
