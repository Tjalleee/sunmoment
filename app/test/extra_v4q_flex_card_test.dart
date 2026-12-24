// Group Q (round 4, 22 Dec 2026): the second car's line speaks as the
// first car's: "Staat hij wel thuis?" on a day nobody is home, and "Een
// deel komt van het net." on a day that is not sunny.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v4q_flex_card_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart' show peakLoadsOn;
import 'package:sunmoment/ui/today/flex_card.dart';
import 'package:sunmoment/ui/today/today_model.dart';

Future<void> _pump(WidgetTester t, Widget child) => t.pumpWidget(MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child))));

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    secondCarEnabled = true;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    usePlaceZone(null);
    secondCarEnabled = kSecondCar;
  });

  final d = DateTime.utc(2026, 6, 12);
  DateTime at(int h) => d.add(Duration(hours: h));
  DayData data(DayVerdict verdict) => DayData(
      DateTime(2026, 6, 12),
      const [],
      const [],
      DayPlan(
          verdict: verdict,
          windowStartUtc: null,
          windowEndUtc: null,
          maxSurplusKw: 3,
          runs: const []),
      null,
      hasForecast: false,
      ev: FlexAdvice(fromUtc: at(8), toUtc: at(11), amps: 7, kwh: 5),
      ev2: FlexAdvice(fromUtc: at(11), toUtc: at(13), amps: 6, kwh: 3));
  Settings s({bool home = true}) => Settings(
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      someoneHome: home,
      evPhases: 1)
    ..ev2Phases = 1
    ..ev2MaxAmps = 10;

  testWidgets('sunny, someone home: the plain line', (t) async {
    await withClock(Clock.fixed(at(5)), () async {
      await _pump(t, FlexCard(data: data(DayVerdict.zonnig), settings: s()));
      await t.pump();
      expect(find.textContaining(S.auto2Advies('13:00', '15:00', 6, '3')),
          findsOneWidget);
      expect(find.textContaining(S.autoDeelsNet), findsNothing);
    });
  });

  testWidgets('not sunny: part from the grid, as the first car', (t) async {
    await withClock(Clock.fixed(at(5)), () async {
      await _pump(
          t, FlexCard(data: data(DayVerdict.wisselend), settings: s()));
      await t.pump();
      // Once under the first car, once under the second.
      expect(find.textContaining(S.autoDeelsNet), findsNWidgets(2));
      expect(
          find.textContaining(
              '${S.auto2Advies('13:00', '15:00', 6, '3')}${S.zinTussen}'
              '${S.autoDeelsNet}'),
          findsOneWidget);
    });
  });

  testWidgets('nobody home: is it home at all?', (t) async {
    await withClock(Clock.fixed(at(5)), () async {
      await _pump(t,
          FlexCard(data: data(DayVerdict.zonnig), settings: s(home: false)));
      await t.pump();
      expect(find.textContaining(S.autoNietThuis('10:00', '13:00', 7)),
          findsOneWidget);
      expect(find.text(S.qAuto2NietThuis('13:00', '15:00', 6)),
          findsOneWidget);
      expect(find.textContaining('Tweede auto: zet'), findsNothing);
    });
  });

  test('every language has the second car\'s question', () {
    final seen = <String>{};
    for (final lang in AppLanguage.values) {
      useLanguage(lang);
      final a = S.qAuto2NietThuis('10:00', '14:00', 10);
      expect(a, contains('10:00'), reason: lang.name);
      expect(a, contains('14:00'), reason: lang.name);
      expect(a, contains('10'), reason: lang.name);
      expect(a, isNot(S.autoNietThuis('10:00', '14:00', 10)),
          reason: lang.name);
      seen.add(a);
    }
    useLanguage(AppLanguage.nl);
    // Not English everywhere: one text per language (regional variants
    // may share their parent's).
    expect(seen.length, greaterThan(20));
  });

  test('the capacity tariff\'s note counts the second car too', () {
    final settings = s();
    final one = DayData(
        DateTime(2026, 6, 12),
        const [],
        const [],
        DayPlan(
            verdict: DayVerdict.zonnig,
            windowStartUtc: null,
            windowEndUtc: null,
            maxSurplusKw: 3,
            runs: [PlannedRun(appliance: Appliance.washer, startUtc: at(9))]),
        null,
        ev2: FlexAdvice(fromUtc: at(11), toUtc: at(13), amps: 6, kwh: 3));
    // One run and the second car: two loads, so the note shows.
    expect(peakLoadsOn(settings, one), 2);
  });
}
