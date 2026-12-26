// A second machine whose timer goes in steps of two or three hours is not
// left out in silence: the plan says when to switch it on by hand.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/money_starts.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

DateTime _at(int h) => placeToUtc(DateTime(2027, 6, 15, h));

DayPlan _plan(int from, int to, Duration step) =>
     buildDayPlan(
        steps: [
          for (var h = 4; h < 22; h++)
            WeatherStep(
                startUtc: _at(h),
                duration: const Duration(hours: 1),
                ghi: 0,
                dni: 0,
                dhi: 0,
                temperatureC: 20,
                windMs: 2),
        ],
        acKw: [for (var h = 4; h < 22; h++) h >= from && h < to ? 4.0 : 0.0],
        appliances: _machines(step),
        someoneHome: true,
        afterSun: true);

List<Appliance> _machines(Duration step) => [
      for (final a in [Appliance.washer, Appliance.dishwasher])
        a.copyWith(timerKind: TimerKind.startIn, timerStep: step),
    ];

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _roof(int step) => Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: true,
      panels: 10,
      timersConfirmed: true,
      applianceIds: {'wasmachine', 'vaatwasser'},
    )
      ..washerTimerKind = TimerKind.startIn
      ..dishwasherTimerKind = TimerKind.startIn
      ..washerTimerStepMinutes = step
      ..dishwasherTimerStepMinutes = step;

Future<void> _today(WidgetTester t, Settings s) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
  final d = roofToday();
  await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      home: TodayScreen(
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(d.year, d.month, d.day),
              cloudFactorPerDay: List.filled(6, 1.0)))));
  await _settle(t);
}

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('handStartOf', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    test('no machine is ever missing without a reason, and a hand start is '
        'in the sun, clear of the other runs', () {
      var byHand = 0;
      for (final minutes in [30, 60, 120, 180]) {
        final step = Duration(minutes: minutes);
        for (var from = 8; from < 13; from++) {
          for (var to = from + 3; to < 20; to++) {
            final p = _plan(from, to, step);
            for (final a in _machines(step)) {
              final planned = p.runs.any((r) => r.appliance.id == a.id);
              expect(planned || p.skipped.containsKey(a.id), isTrue,
                  reason: '$minutes $from-$to ${a.id}');
              final at = handStartOf(p, a, fromUtc: _at(4));
              if (planned || minutes <= 60) {
                expect(at, isNull);
              } else if (at != null) {
                byHand++;
                expect(at.isBefore(p.windowStartUtc!), isFalse);
                expect(at.add(a.programDuration).isAfter(p.windowEndUtc!),
                    isFalse);
                for (final r in p.runs) {
                  expect(at.difference(r.startUtc).abs(),
                      greaterThanOrEqualTo(const Duration(hours: 1)));
                }
              }
            }
          }
        }
      }
      expect(byHand, greaterThan(0));
    });

    test('never a moment that has passed', () {
      const step = Duration(hours: 3);
      final p = _plan(9, 15, step);
      final dish = _machines(step).last;
      final first = handStartOf(p, dish, fromUtc: _at(4))!;
      final later = handStartOf(p, dish,
          fromUtc: first.add(const Duration(minutes: 1)));
      expect(later == null || later.isAfter(first), isTrue);
      expect(handStartOf(p, dish, fromUtc: _at(21)), isNull);
    });

    test('not with an own end time', () {
      const step = Duration(hours: 3);
      final p = _plan(9, 15, step);
      final dish = _machines(step).last;
      expect(handStartOf(p, dish, fromUtc: _at(4)), isNotNull);
      expect(
          handStartOf(p, dish.copyWith(readyBy: const Duration(hours: 12)), fromUtc: _at(4)),
          isNull);
    });
  });

  test('every language says the machine, the step and the time', () {
    addTearDown(() => useLanguage(AppLanguage.nl));
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final text = S.timerStapZelfAan('XYZ', S.halveUren(180), '13:30');
      expect(text, contains('XYZ'), reason: l.name);
      expect(text, contains(S.halveUren(180)), reason: l.name);
      expect(text, contains('13:30'), reason: l.name);
    }
  });

  group('Today', () {
    Finder line() => find.byKey(const ValueKey('zelf_aan_vaatwasser'));

    testWidgets('steps of three hours: the line stands under the plan',
        (t) => atRoofTime(8, 0, date: DateTime(2026, 12, 24), () async {
              // A day the timers alone cannot give both a time.
              debugNoMoneyStarts = true;
              addTearDown(() => debugNoMoneyStarts = false);
              await _today(t, _roof(180));
              expect(line(), findsOneWidget);
              expect(t.widget<Text>(line()).data,
                  contains(S.halveUren(180)));
              // The time on the clock of the place, in the daytime: the
              // planned machine starts first, this one after it.
              final m = RegExp(r'(\d{1,2}):(\d{2})')
                  .firstMatch(t.widget<Text>(line()).data!)!;
              final said = placeToUtc(DateTime(2026, 12, 24,
                  int.parse(m[1]!), int.parse(m[2]!)));
              final s = _roof(180);
              final steps = await FakeWeatherSource(
                      firstDayUtc: DateTime.utc(2026, 12, 24),
                      cloudFactorPerDay: List.filled(6, 1.0))
                  .forecast(latitude: s.lat, longitude: s.lon);
              final day = planDay(
                  s, groupByLocalDay(steps), DateTime(2026, 12, 24));
              expect(said.isBefore(day.plan.windowStartUtc!), isFalse);
              expect(
                  handStartOf(day.plan,
                      s.toAppliances().firstWhere((a) => a.id == 'vaatwasser'),
                      fromUtc: clock.now().toUtc()),
                  said);
              // Once: not again under "Meer details".
              await t.tap(find.byKey(const ValueKey('meer_details')).first);
              await _settle(t);
              expect(
                  find.textContaining(S.pastNietInZon(
                      S.applianceName('vaatwasser'),
                      isToday: true)),
                  findsNothing);
            }));

    testWidgets('steps of an hour: planned as before, no such line',
        (t) => atRoofTime(8, 0, date: DateTime(2026, 12, 24), () async {
              await _today(t, _roof(60));
              expect(line(), findsNothing);
            }));

    testWidgets('with a cheap night the price gives the advice',
        (t) => atRoofTime(8, 0, date: DateTime(2026, 12, 24), () async {
              await _today(
                  t,
                  _roof(180)
                    ..contract = const Contract(
                        kind: ContractKind.timeOfUse,
                        blocks: [HourBlock(23 * 60, 7 * 60)]));
              expect(line(), findsNothing);
            }));

    // The hours come from the grid company, not from the contract: the
    // price plan has a row for the machine there too.
    testWidgets('with the grid company\'s cheap night: the same',
        (t) => atRoofTime(8, 0, date: DateTime(2026, 12, 24), () async {
              final s = _germany();
              expect(s.tariffSchedule, isNotNull);
              await _today(t, s);
              expect(line(), findsNothing);
              expect(find.textContaining(S.applianceName('vaatwasser')),
                  findsWidgets);
            }));
  });

  test('cheap hours of the grid company: never also "by hand"', () async {
    addTearDown(() => usePlaceZone(null));
    for (final home in [_germany, _denmark]) {
      var could = 0;
      for (var d = 0; d < 70; d++) {
        final day = DateTime(2026, 12, 20 + d);
        final s = home();
        usePlaceZone(s.tzName);
        final steps = await FakeWeatherSource(
                firstDayUtc: DateTime.utc(day.year, day.month, day.day),
                cloudFactorPerDay: [1.0, 1.0])
            .forecast(latitude: s.lat, longitude: s.lon);
        withClock(
            Clock.fixed(placeToUtc(
                DateTime(day.year, day.month, day.day, 8))), () {
          expect(s.tariffSchedule, isNotNull);
          final plan = planDay(s, groupByLocalDay(steps), day).plan;
          final now = clock.now().toUtc();
          if (s
              .toAppliances()
              .any((a) => handStartOf(plan, a, fromUtc: now) != null)) {
            could++;
          }
          expect(handStartsFor(s, plan, day, fromUtc: now), isEmpty);
        });
      }
      expect(could, greaterThan(0), reason: home().placeName);
    }
  });
}

Settings _germany() => _roof(180)
  ..country = Country.de
  ..placeName = 'Berlin'
  ..lat = 52.5
  ..lon = 13.4
  ..contract = const Contract(kind: ContractKind.single)
  ..gridCheapBlocks = const [HourBlock(0, 6 * 60)];

Settings _denmark() => _roof(180)
  ..country = Country.dk
  ..placeName = 'Odense'
  ..lat = 55.4
  ..lon = 10.39;
