// Ronde 7, groep AK: Today and the timer itself, in many states (before
// and after the window, a run marked, running and done, a grey day).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v7ak_today_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/run_log.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';
import 'package:sunmoment/ui/today/run_button.dart';

import 'helpers_clock.dart';

const _zone = 'Europe/Amsterdam';

DateTime _at(int h, [int m = 0, int s = 0]) =>
    placeToUtc(DateTime(2027, 6, 15, h, m, s));

DayPlan _plan() => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(10),
      windowEndUtc: _at(17),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(appliance: Appliance.washer, startUtc: _at(11)),
        PlannedRun(appliance: Appliance.dryer, startUtc: _at(13, 30)),
      ],
    );

PlanRowModel _row(DayPlan plan, DateTime now, String id,
    {Map<String, DateTime?> started = const {}}) {
  final rows = PlanRows.of(
      plan: plan,
      runs: runViews(plan, now, started: started),
      nowUtc: now,
      today: true,
      started: started);
  return rows.rows.firstWhere((r) => r.applianceId == id);
}

void main() {
  setUp(() {
    usePlaceZone(_zone);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('AK1/AK2: a mark "now" is never a timer, never a later time', () {
    // Every minute of an hour: "Aangezet" tapped then keeps the start the
    // card gives (its shown start); the row says a time not after now and
    // never "Timer gezet".
    for (var m = 0; m < 60; m++) {
      test('tapped at 11:${m.toString().padLeft(2, '0')}', () {
        final plan = _plan();
        final now = _at(11, m, 20);
        final v = runViews(plan, now)
            .firstWhere((v) => v.applianceId == 'wasmachine');
        expect(v.instr.startNow, isTrue);
        final row = _row(plan, now, 'wasmachine',
            started: {'wasmachine': v.shownStartUtc});
        expect(row.logged, isTrue);
        expect(row.loggedTimer, isFalse,
            reason: 'switched on now, not a timer');
        expect(row.loggedAt.isAfter(now), isFalse,
            reason: '${clockAt(row.loggedAt)} is later than now');
        expect(row.loggedText, isNot(contains('Timer gezet')));
        expect(row.loggedText, startsWith('Aangezet om'));
      });
    }

    test('a timer set for later still says "Timer gezet"', () {
      final plan = _plan();
      final now = _at(8);
      final v = runViews(plan, now)
          .firstWhere((v) => v.applianceId == 'wasmachine');
      final row = _row(plan, now, 'wasmachine',
          started: {'wasmachine': v.shownStartUtc});
      expect(row.loggedTimer, isTrue);
      expect(row.loggedText,
          S.timerGezetRond(clockAt(round5(v.shownStartUtc))));
    });
  });

  group('AK3: a marked run says when it is done, then that it is', () {
    late final start = _at(11);
    late final end = start.add(Appliance.washer.programDuration);
    test('running: started at, done around', () {
      final row = _row(_plan(), _at(12), 'wasmachine',
          started: {'wasmachine': start});
      expect(row.loggedText,
          S.akAanKlaarRond(clockAt(start), clockAt(round5(end))));
      expect(row.loggedText, 'Aangezet om 11:00 · klaar rond 12:50');
      expect(row.loggedDone, isFalse);
    });
    test('done: started at, done', () {
      final row = _row(_plan(), _at(16), 'wasmachine',
          started: {'wasmachine': start});
      expect(row.loggedText, 'Aangezet om 11:00 · klaar');
      expect(row.loggedDone, isTrue);
    });
    test('a timer that started by itself: running, then done', () {
      final plan = _plan();
      final set = _at(7);
      final v = runViews(plan, set)
          .firstWhere((v) => v.applianceId == 'wasmachine');
      final s = {'wasmachine': v.shownStartUtc};
      expect(_row(plan, set, 'wasmachine', started: s).loggedText,
          startsWith('Timer gezet'));
      expect(_row(plan, v.shownStartUtc.add(const Duration(minutes: 30)),
                  'wasmachine', started: s)
              .loggedText,
          contains('klaar rond'));
      expect(_row(plan, _at(20), 'wasmachine', started: s).loggedText,
          endsWith('· klaar'));
    });
    test('every language has both lines with the times', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.akAanKlaarRond('10:05', '12:05'), contains('10:05'));
        expect(S.akAanKlaarRond('10:05', '12:05'), contains('12:05'));
        expect(S.akAanKlaar('10:05'), contains('10:05'));
        expect(S.akAllesKlaar.trim(), isNotEmpty);
        if (l != AppLanguage.en && l != AppLanguage.nl) {
          expect(S.akAllesKlaar, isNot('All done.'), reason: '$l');
        }
      }
    });
  });

  group('AK3/AK4 on the screen', () {
    testWidgets('marked and still running: "klaar rond"; the card: '
        '"Alles aangezet"', (t) async {
      final text = await openToday(t, 12, 7,
          marks: {'wasmachine': (10, 5), 'vaatwasser': (11, 35)});
      expect(text, contains('Aangezet om 10:05 · klaar'));
      expect(text, contains('Aangezet om 11:35 · klaar rond 14:05'));
      expect(text, contains(S.heroAllesAan));
      expect(text, isNot(contains(S.akAllesKlaar)));
    });
    testWidgets('every program over: "Alles is klaar."', (t) async {
      final text = await openToday(t, 15, 7,
          marks: {'wasmachine': (10, 5), 'vaatwasser': (11, 35)});
      expect(text, contains(S.akAllesKlaar));
      expect(text, isNot(contains(S.heroAllesAan)));
      expect(text, contains('Aangezet om 11:35 · klaar'));
      expect(find.byKey(const ValueKey('alles_klaar')), findsOneWidget);
    });
  });

  group('AK16: the cheap-hours card says the same as the sunny card', () {
    // tariff_day.dart's logged row uses [loggedRunLine], as the plan row.
    test('a tap at 23:08 (start rounds to 23:10) is "aangezet", not a timer',
        () {
      final start = _at(23, 8, 20);
      final now = start.add(const Duration(seconds: 5));
      final m = loggedRunLine(start, Appliance.washer, now);
      expect(m.timer, isFalse);
      expect(m.at.isAfter(now), isFalse);
      expect(m.text, startsWith(S.akAanKlaarRond(clockAt(m.at), '')
          .split(' · ').first));
    });
    test('a timer to the cheap night stays "Timer gezet"', () {
      final m = loggedRunLine(_at(23, 30), Appliance.washer, _at(14, 10));
      expect(m.timer, isTrue);
      expect(m.text, S.timerGezetRond(clockAt(_at(23, 30))));
    });
    test('the program over: "klaar"', () {
      final start = _at(1);
      final m = loggedRunLine(start, Appliance.washer,
          start.add(Appliance.washer.programDuration));
      expect(m.done, isTrue);
      expect(m.text, S.akAanKlaar(clockAt(start)));
    });
  });

  group('AK15: no "Timer gezet" before a known reach lets it be set', () {
    Finder rowButton(String id) => find.byWidgetPredicate((w) =>
        w is AangezetButton && w.applianceId == id);
    testWidgets('reach given (6 h): at 00:07 only "Herinner me"', (t) async {
      final text = await openToday(t, 0, 7,
          tune: (s) => s.timerMaxAheadHours = 6);
      expect(text, contains('Nog te ver weg voor je timer'));
      expect(rowButton('wasmachine'), findsNothing);
      expect(text, contains('Herinner me om 07:00'));
    });
    testWidgets('reach only assumed: the button stays (it may reach)',
        (t) async {
      await openToday(t, 0, 7,
          tune: (s) => s
            ..timerMaxAheadHours = 6
            ..timerReachConfirmed = false);
      expect(rowButton('wasmachine'), findsOneWidget);
    });
    testWidgets('within reach (09:07): the button is there', (t) async {
      await openToday(t, 9, 7, tune: (s) => s.timerMaxAheadHours = 6);
      expect(rowButton('vaatwasser'), findsOneWidget);
    });
  });

  group('AK6: "Moet het vandaag?" from now on once it has begun', () {
    late final w = (_at(12), _at(14));
    test('ahead: unchanged', () {
      expect(restOfWindow(w, _at(9)), w);
    });
    test('begun: from the next five minutes', () {
      expect(restOfWindow(w, _at(13, 7)), (_at(13, 10), _at(14)));
      expect(restOfWindow(w, _at(13, 10)), (_at(13, 10), _at(14)));
    });
    test('over: nothing', () {
      expect(restOfWindow(w, _at(13, 58)), isNull);
      expect(restOfWindow(null, _at(9)), isNull);
    });
  });
}

// ---------------------------------------------------------------- screen

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

String _texts(WidgetTester t) => t
    .widgetList<Text>(find.byType(Text))
    .map((w) => w.data ?? w.textSpan?.toPlainText() ?? '')
    .join('\n');

/// Today on a sunny day at [h]:[m], with [marks] (appliance → start
/// hour and minute) noted before the screen opens.
Future<String> openToday(WidgetTester t, int h, int m,
    {Map<String, (int, int)> marks = const {},
    Set<String> ids = const {'wasmachine', 'vaatwasser'},
    void Function(Settings s)? tune}) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  late String out;
  await atRoofTime(h, m, () async {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final s = Settings(
        placeName: 'Utrecht', lat: 52.1, lon: 5.1, applianceIds: ids);
    tune?.call(s);
    final d = roofToday(s.tzName);
    for (final e in marks.entries) {
      await t.runAsync(() => logRun(d, e.key, RunSource.card,
          shownStartUtc:
              placeToUtc(DateTime(d.year, d.month, d.day, e.value.$1, e.value.$2)),
          kwhOf: (_) => 1.0));
    }
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: TodayScreen(
          key: UniqueKey(),
          settings: s,
          weather: FakeWeatherSource(
              firstDayUtc: DateTime.utc(d.year, d.month, d.day),
              cloudFactorPerDay: const [1.0, 1.0, 1.0])),
    ));
    await _settle(t);
    out = _texts(t);
  });
  return out;
}
