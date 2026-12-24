// Ronde 5, groep V (V10): without panels and without a forecast, the sun
// card does not present the typical day as weather.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/ui/today/sky_card.dart';
import 'package:sunmoment/ui/today/today_model.dart';

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  final noon = DateTime.utc(2027, 6, 21, 10);

  DayData typicalDay() {
    const lat = 52.1, lon = 5.1;
    final steps =
        typicalDaySteps(lat, lon, DateTime.utc(2027, 6, 20, 22), hours: 24);
    final ac = [for (final s in steps) s.ghi / 1000 * 4];
    return DayData(
        DateTime(2027, 6, 21),
        steps,
        ac,
        buildDayPlan(
            steps: steps,
            acKw: ac,
            appliances: const [Appliance.washer],
            someoneHome: true),
        null);
  }

  Future<void> pump(WidgetTester t, {required bool typical}) =>
      t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SkyCard(
                  day: typicalDay(),
                  week: const WeekOutlook(days: [], floorKwh: 0),
                  tab: 0,
                  settings:
                      Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
                  onTomorrow: () {},
                  typical: typical))));

  testWidgets('a typical day: no "vooral zon", no card', (t) async {
    await withClock(Clock.fixed(noon), () async {
      await pump(t, typical: true);
      expect(find.byKey(const ValueKey('zon_vooral')), findsNothing);
      expect(find.byKey(const ValueKey('zon_kaart')), findsNothing);
    });
  });

  testWidgets('the same sky as a forecast: the line shows', (t) async {
    await withClock(Clock.fixed(noon), () async {
      await pump(t, typical: false);
      expect(find.byKey(const ValueKey('zon_vooral')), findsOneWidget);
    });
  });
}
