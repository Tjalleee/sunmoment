// The month card "Oktober op eigen zon" (research of 28 October 2026,
// §3.1): last month in the first week of a month, from the sun log.
import 'helpers_box.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/core/plan_context.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

double _kwh(String id) => PlanContext.none.runKwh(id);

/// Runs in October 2026: 4 on 3 days.
const _october = [
  '2026-10-05|wasmachine',
  '2026-10-05|vaatwasser',
  '2026-10-12|wasmachine',
  '2026-10-20|vaatwasser',
];

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Today at [day] 09:40 on the Dutch roof's clock, with [log] stored.
Future<void> _open(WidgetTester t, DateTime day, SunLog log,
    {bool freshPrefs = true}) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  if (freshPrefs) {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  }
  await t.runAsync(log.save);
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    home: TodayScreen(
      key: UniqueKey(),
      settings: Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1),
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(day.year, day.month, day.day)),
    ),
  ));
  await _settle(t);
}

Future<T> _at<T>(DateTime day, Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 9, 40))),
    body);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('lastMonth', () {
    test('only on day 1 to 7 of a month', () {
      for (final d in [1, 7]) {
        expect(lastMonth(_october, _october, DateTime(2026, 11, d), _kwh),
            isNotNull,
            reason: 'day $d');
      }
      expect(
          lastMonth(_october, _october, DateTime(2026, 11, 8), _kwh), isNull);
    });

    test('at least 3 runs: never "0×" or "2×"', () {
      final two = _october.take(2).toList();
      expect(lastMonth(two, two, DateTime(2026, 11, 2), _kwh), isNull);
      final three = _october.take(3).toList();
      expect(lastMonth(three, three, DateTime(2026, 11, 2), _kwh)!.runs, 3);
    });

    test('runs, days and appliances of that month only', () {
      final m = lastMonth(
          [..._october, '2026-09-30|wasmachine', '2026-11-01|wasmachine'],
          _october,
          DateTime(2026, 11, 2),
          _kwh)!;
      expect((m.year, m.month, m.key), (2026, 10, '2026-10'));
      expect(m.runs, 4);
      expect(m.days, 3);
      expect(m.perAppliance, {'wasmachine': 2, 'vaatwasser': 2});
      expect(m.kwh, closeTo(0.65 * 2 + 0.9 * 2, 1e-9));
      expect(m.together, isFalse);
    });

    test('housemates count, each run once, and make it "samen"', () {
      final log = SunLog(_october.take(2).toList(), null, null, null, {
        'phone2': [
          '2026-10-05|wasmachine', // the same run, tapped on both phones
          '2026-10-22|wasmachine',
        ],
      });
      final m = lastMonth(log.entries, log.own, DateTime(2026, 11, 3), _kwh)!;
      expect(m.runs, 3);
      expect(m.together, isTrue);
    });

    test('kWh down to whole kWh; under 1 kWh: none', () {
      final m = lastMonth(_october, _october, DateTime(2026, 11, 2), _kwh)!;
      expect(m.wholeKwh, 3); // 3.1
      final small = lastMonth(_october, _october, DateTime(2026, 11, 2),
          (id) => 0.2)!;
      expect(small.wholeKwh, isNull);
    });

    test('an appliance that is gone counts as a run, not as kWh', () {
      final runs = ['2026-10-01|eigen_9', '2026-10-02|eigen_9',
          '2026-10-03|eigen_9'];
      final m = lastMonth(runs, runs, DateTime(2026, 11, 1), _kwh)!;
      expect(m.runs, 3);
      expect(m.kwh, 0);
    });

    test('in January: December of the year before', () {
      final dec = ['2026-12-01|wasmachine', '2026-12-08|wasmachine',
          '2026-12-24|vaatwasser'];
      final m = lastMonth(dec, dec, DateTime(2027, 1, 4), _kwh)!;
      expect((m.year, m.month), (2026, 12));
    });

    test('the roof\'s clock decides the month (Auckland)', () {
      usePlaceZone('Pacific/Auckland');
      // 31 October 12:00 UTC is 1 November 01:00 in Auckland.
      withClock(Clock.fixed(DateTime.utc(2026, 10, 31, 12)), () {
        final n = placeNow();
        expect((n.month, n.day), (11, 1));
        final m = lastMonth(_october, _october,
            DateTime(n.year, n.month, n.day), _kwh)!;
        expect(m.month, 10);
      });
    });

    test('words in every language', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.maandTitel(10)[0], s.maandTitel(10)[0].toUpperCase(),
            reason: l.name);
        if (l == AppLanguage.en) {
          // The English native-level edit (629b8c19) writes the count in
          // words ("14 runs") instead of "14×", which reads as a symbol.
          expect(s.maandBeurten(14, 9, samen: false), contains('14 runs'));
          expect(s.maandBeurten(14, 9, samen: false), contains('9 days'));
          expect(s.maandBeurten(3, 1, samen: true), contains('3 runs'));
          expect(s.maandKwh(31), matches(RegExp('31[  ]kWh')));
        } else if (l.index < AppLanguage.sv.index) {
          expect(s.maandBeurten(14, 9, samen: false), contains('14×'));
          expect(s.maandBeurten(3, 1, samen: true), contains('3×'));
          expect(s.maandKwh(31), matches(RegExp('31[ \u00A0]kWh')));
        } else {
          // Newer languages: the numbers, in their own words (14回).
          expect(s.maandBeurten(14, 9, samen: false), contains('14'),
              reason: l.name);
          expect(s.maandBeurten(14, 9, samen: false), contains('9'),
              reason: l.name);
          expect(s.maandBeurten(3, 1, samen: true), contains('3'),
              reason: l.name);
          expect(s.maandKwh(31), contains('31'), reason: l.name);
          expect(s.maandKwh(31), contains('kWh'), reason: l.name);
        }
      }
      expect(Strings.of(AppLanguage.nl).maandTitel(10), 'Oktober op eigen zon');
      expect(Strings.of(AppLanguage.nl).maandBeurten(14, 9, samen: true),
          'Samen 14× op eigen zon, op 9 dagen');
    });
  });

  group('the card on Today', () {
    final nov3 = DateTime(2026, 11, 3);

    testWidgets('in the week card\'s place; closed for that month', (t) async {
      await _at(nov3, () async {
        await _open(t, nov3, SunLog(_october));
        final title = find.text('Oktober op eigen zon');
        expect(title, findsOneWidget);
        expect(find.text('4× op eigen zon, op 3 dagen'), findsOneWidget);
        expect(find.text(S.maandKwh(3)), findsOneWidget);
        expect(find.text('Wasmachine 2× · Vaatwasser 2×'), findsOneWidget);
        // r5-g (review 5, §5.1): in the first days of a month the month
        // card is the week card's place below the week strip.
        expect(find.textContaining('Deze week'), findsNothing);
        // No money on this card.
        expect(find.textContaining('€'), findsNothing);

        await t.tap(find.byTooltip(S.kaartSluitenVan(S.maandTitel(10))));
        await _settle(t);
        expect(title, findsNothing);
        expect(
            await t.runAsync(() =>
                SharedPreferencesAsync().getString('month_card_closed_v1')),
            '2026-10');
        // Opened again: still closed for October.
        await _open(t, nov3, SunLog(_october), freshPrefs: false);
        expect(find.text('Oktober op eigen zon'), findsNothing);
      });
    });

    testWidgets('a month later, the next card', (t) async {
      final dec2 = DateTime(2026, 12, 2);
      await _at(dec2, () async {
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesAsyncPlatform.instance =
            InMemorySharedPreferencesAsync.withData(
                {
              'month_card_closed_v1': '2026-10',
              // Kernflow A4: one card a day; the month card's turn.
              boxKey: boxTurnJson(BoxCard.week),
            });
        await _open(
            t,
            dec2,
            SunLog(['2026-11-04|wasmachine', '2026-11-05|wasmachine',
                '2026-11-09|wasmachine']),
            freshPrefs: false);
        expect(find.text('November op eigen zon'), findsOneWidget);
        expect(find.text('3× op eigen zon, op 3 dagen'), findsOneWidget);
        // One appliance: no list per appliance.
        expect(find.textContaining('Wasmachine 3× ·'), findsNothing);
      });
    });

    testWidgets('not after day 7, not with few runs', (t) async {
      final nov8 = DateTime(2026, 11, 8);
      await _at(nov8, () async {
        await _open(t, nov8, SunLog(_october));
        expect(find.text('Oktober op eigen zon'), findsNothing);
      });
      await _at(nov3, () async {
        await _open(t, nov3, SunLog(_october.take(2).toList()));
        expect(find.text('Oktober op eigen zon'), findsNothing);
      });
    });
  });

  group('the week card', () {
    testWidgets('more runs than days: the title says both', (t) async {
      // Wednesday 4 November 2026: two runs on Monday, two today.
      final wed = DateTime(2026, 11, 4);
      await _at(wed, () async {
        await _open(
            t,
            wed,
            SunLog([
              '2026-11-02|wasmachine',
              '2026-11-02|vaatwasser',
              '2026-11-04|wasmachine',
              '2026-11-04|vaatwasser',
            ]));
        expect(find.text('Deze week 4× op eigen zon, op 2 dagen'),
            findsOneWidget);
      });
    });

    testWidgets('one run a day: as before', (t) async {
      final wed = DateTime(2026, 11, 4);
      await _at(wed, () async {
        await _open(t, wed,
            SunLog(['2026-11-02|wasmachine', '2026-11-04|wasmachine']));
        expect(find.text('Deze week 2× op eigen zon'), findsOneWidget);
      });
    });
  });
}
