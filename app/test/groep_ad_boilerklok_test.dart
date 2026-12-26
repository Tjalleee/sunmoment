// The time switch of the boiler: in the four weeks before summer or
// winter time the card says that the clocks change.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/flex_card.dart';
import 'package:sunmoment/ui/today/today_model.dart';

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  Future<void> pump(WidgetTester t, DateTime day, {String? zone}) async {
    if (zone != null) usePlaceZone(zone);
    await withClock(Clock.fixed(day.toUtc().add(const Duration(hours: 5))),
        () async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
                  child: FlexCard(
                      key: UniqueKey(),
                      data: DayData(
                          day,
                          const [],
                          const [],
                          const DayPlan(
                              verdict: DayVerdict.zonnig,
                              windowStartUtc: null,
                              windowEndUtc: null,
                              maxSurplusKw: 3,
                              runs: []),
                          null,
                          hasForecast: false),
                      settings: Settings(
                          placeName: 'Utrecht', lat: 52.1, lon: 5.1)
                        ..panels = 16
                        ..boiler = BoilerKind.electric)))));
      await t.pump();
    });
  }

  testWidgets('three weeks before summer time: the date', (t) async {
    await pump(t, DateTime(2027, 3, 8));
    expect(find.textContaining('zet de tijdschakelaar op'), findsOneWidget);
    // Summer time starts on Sunday 28 March 2027.
    expect(find.textContaining('Op 28 mrt. wordt de klok'), findsOneWidget);
  });

  testWidgets('in June, and where the clocks never change: nothing',
      (t) async {
    await pump(t, DateTime(2027, 6, 8));
    expect(find.textContaining('zet de tijdschakelaar op'), findsOneWidget);
    expect(find.textContaining('wordt de klok'), findsNothing);
    await pump(t, DateTime(2027, 3, 8), zone: 'Africa/Johannesburg');
    expect(find.textContaining('wordt de klok'), findsNothing);
  });
}
