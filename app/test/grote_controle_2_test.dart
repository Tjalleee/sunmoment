// Grote controle 2 (15 November 2026): scenarios that walk the trial day
// by day, the DST days, Arabic in Belgium, and the edge cases of Today
// (no network, large text on a small screen).
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';

/// 08:00 on day [d] after [first] on the roof's clock, as UTC.
DateTime _morning(DateTime first, int d, [int hour = 8]) =>
    placeToUtc(DateTime(first.year, first.month, first.day + d, hour));

String _day(DateTime first, int d) =>
    isoDay(DateTime(first.year, first.month, first.day + d));

/// The trial seen every morning for [days] days: (days left, text, open).
List<(int, String, bool)> _walk(Access Function(int day) at, DateTime first,
    int days) {
  return [
    for (var d = 0; d < days; d++)
      () {
        final a = at(d), now = _morning(first, d);
        return (a.trialDaysLeft(now), S.nogGratis(a.trialDaysLeft(now)),
            a.unlocked(now));
      }()
  ];
}

class _NoNetwork implements WeatherSource {
  @override
  String get attribution => 'Testdata';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) async =>
      throw WeatherUnavailable('no network');
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    useClockStyle(const ClockStyle.h24());
    usePlaceZone('Europe/Amsterdam');
  });

  group('the first 21 days, morning by morning', () {
    test('(a) panels and hourly prices (NL): 21, 20 … 1, then closed', () {
      final first = DateTime(2026, 6, 1);
      final start = _morning(first, 0, 9);
      // Sunny June: every day is a day the app could help.
      final walk = _walk(
          (d) => Access(
              trialStartUtc: start,
              purchased: false,
              usableSince: _day(first, 0),
              usableDays: {for (var i = 0; i < d; i++) _day(first, i)}),
          first,
          23);
      for (var d = 0; d < 21; d++) {
        expect(walk[d].$1, 21 - d, reason: 'day $d');
        expect(walk[d].$2, S.nogGratis(21 - d));
        expect(walk[d].$3, isTrue);
      }
      // Started at 09:00: the next morning says one day less already, and
      // the 22nd morning is the last hours of the 21 × 24 hours.
      expect(walk[21].$1, 1);
      expect(walk[22].$3, isFalse);
      final a = Access(
          trialStartUtc: start,
          purchased: false,
          usableSince: _day(first, 0),
          usableDays: {for (var i = 0; i < 21; i++) _day(first, i)});
      expect(a.unlocked(_morning(first, 21, 10)), isFalse);
    });

    test('(b) no panels, one fixed price (DE): free, no trial, no count',
        () {
      final s = Settings(
          country: Country.de, placeName: 'Kassel', lat: 51.3, lon: 9.5)
        ..hasPanels = false
        ..dynamicContract = false;
      expect(Access.nothingToLockFor(s), isTrue);
      final first = DateTime(2026, 11, 2);
      for (var d = 0; d < 40; d++) {
        final a = Access(
            trialStartUtc: _morning(first, 0, 9),
            purchased: false,
            usableSince: _day(first, 0),
            nothingToLock: true);
        final now = _morning(first, d);
        expect(a.unlocked(now), isTrue);
        expect(a.inTrial(now), isFalse, reason: 'no trial counter, day $d');
        expect(a.trialEndingSoon(now), isFalse);
        expect(a.lockAtUtc, isNull);
      }
    });

    test('(c) battery owner in a Danish village, a grey month: 21 days '
        'like any other, then it ends', () {
      // Before 28 November 2026 a grey month ran on to at most 60 days
      // (the extension). The owner made it 21 calendar days, as on iOS
      // (internal notes): the grey days change nothing now.
      usePlaceZone('Europe/Copenhagen');
      final first = DateTime(2026, 11, 2);
      final start = _morning(first, 0, 9);
      // One day in three with sun.
      bool sunny(int i) => i % 3 == 0;
      Access at(int d) => Access(
          trialStartUtc: start,
          purchased: false,
          usableSince: _day(first, 0),
          usableDays: {
            for (var i = 0; i < d; i++)
              if (sunny(i)) _day(first, i)
          });
      var closedOn = -1;
      for (var d = 0; d < 61; d++) {
        final a = at(d), now = _morning(first, d);
        if (!a.unlocked(now)) {
          closedOn = d;
          break;
        }
        expect(a.trialDaysLeft(now), d < 21 ? 21 - d : 1, reason: 'day $d');
        expect(a.trialEndingSoon(now), d >= 19, reason: 'day $d');
      }
      // Started at 09:00: the 22nd morning (08:00) is the last hour.
      expect(closedOn, 22);
    });

    test('(d) iPhone before the App Store trial: only today, never "over"',
        () {
      const a = Access(trialStartUtc: null, purchased: false, appleTrial: true);
      expect(a.trialNotStarted, isTrue);
      expect(a.unlocked(DateTime.utc(2026, 11, 20)), isFalse);
      expect(a.trialEndingSoon(DateTime.utc(2026, 11, 20)), isFalse);
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.widgetProefNietGestart, isNot(s.widgetProefVoorbij),
            reason: '$l');
      }
      // Started on day 3: 21 calendar days from then, no extension.
      final first = DateTime(2026, 11, 2);
      final started = Access(
          trialStartUtc: _morning(first, 3, 10),
          purchased: false,
          appleTrial: true);
      expect(started.trialDaysLeft(_morning(first, 3, 12)), 21);
      expect(started.trialDaysLeft(_morning(first, 4)), 20);
      expect(started.unlocked(_morning(first, 24)), isTrue);
      expect(started.unlocked(_morning(first, 25)), isFalse);
    });

    test('(e) moving country mid-trial never gives days back or takes '
        'more than one', () {
      final first = DateTime(2026, 6, 1);
      final start = _morning(first, 0, 9);
      int? prev;
      for (var d = 0; d < 21; d++) {
        // Day 10: the roof moves from Amsterdam to Helsinki (+1 hour), day
        // 15 to Lisbon (-1 hour from Amsterdam).
        usePlaceZone(d < 10
            ? 'Europe/Amsterdam'
            : d < 15
                ? 'Europe/Helsinki'
                : 'Europe/Lisbon');
        final a = Access(
            trialStartUtc: start,
            purchased: false,
            usableSince: isoDay(placeTime(start)),
            usableDays: {for (var i = 0; i < d; i++) _day(first, i)});
        final left = a.trialDaysLeft(_morning(first, d));
        if (prev != null) {
          expect(left, lessThanOrEqualTo(prev), reason: 'day $d');
          expect(prev - left, lessThanOrEqualTo(1), reason: 'day $d');
        }
        prev = left;
      }
    });

    for (final (name, first) in [
      ('end of summer time', DateTime(2026, 10, 15)),
      ('start of summer time', DateTime(2026, 3, 20)),
    ]) {
      test('(f) $name: one day less every morning, never two', () {
        final start = _morning(first, 0, 7);
        for (final hour in [6, 7, 8, 12, 21]) {
          int? prev;
          for (var d = 0; d < 21; d++) {
            final a = Access(trialStartUtc: start, purchased: false);
            final left = a.trialDaysLeft(_morning(first, d, hour));
            if (prev != null) {
              expect(prev - left, inInclusiveRange(0, 1),
                  reason: '$hour:00 day $d');
            }
            prev = left;
          }
        }
      });
    }

    test('(f) a window on the DST days reads in wall-clock hours', () {
      // 29 March 2026: 02:00 becomes 03:00. 10:00–14:00 is four hours on
      // the clock, both before and after the switch.
      final from = placeToUtc(DateTime(2026, 3, 29, 10));
      final to = placeToUtc(DateTime(2026, 3, 29, 14));
      expect(windowText(from, to), '10:00–14:00');
      final from2 = placeToUtc(DateTime(2026, 10, 25, 1));
      final to2 = placeToUtc(DateTime(2026, 10, 25, 5));
      expect(windowText(from2, to2), '01:00–05:00');
    });
  });

  group('(g) phone in Arabic in Belgium', () {
    test('a time window stays in order inside an Arabic or Hebrew line, '
        'with a 24-hour clock', () {
      for (final l in [AppLanguage.ar, AppLanguage.he]) {
        useLanguage(l);
        const w = '11:00–15:00';
        for (final t in [
          S.prijsMorgenGoedkoop(w),
          S.moetHetVandaag(w, isToday: true),
          S.weinigZonGoedkoop(w, isToday: false),
          S.dagMeesteZon(w),
          S.somGewoonte(w, '€ 0,20'),
          S.landVraagTarief('Tempo', w),
        ]) {
          expect(t, contains('\u2066$w\u2069'), reason: '$l: $t');
        }
      }
    });
  });

  testWidgets('the Greek roof summary writes the direction as the summary '
      'does', (t) async {
    useLanguage(AppLanguage.el);
    expect(S.dakKort(10, 'Νότια'), endsWith('νότια'));
  });

  group('Today without network, 200 % text on a 320 dp phone', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });
    for (final l in [
      AppLanguage.nl,
      AppLanguage.ar,
      AppLanguage.de,
      AppLanguage.fi,
      AppLanguage.el
    ]) {
      testWidgets('$l: a clear message, no overflow', (t) async {
        useLanguage(l);
        t.view.physicalSize = const Size(320 * 2, 640 * 2);
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.reset);
        await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: [Locale(l.languageCode)],
          locale: Locale(l.languageCode),
          builder: (c, child) => MediaQuery(
              data: MediaQuery.of(c)
                  .copyWith(textScaler: const TextScaler.linear(2)),
              child: child!),
          home: TodayScreen(
            settings: Settings(
                language: l,
                country: Country.be,
                placeName: 'Gent',
                lat: 51.05,
                lon: 3.72,
                applianceIds: {'wasmachine'}),
            weather: _NoNetwork(),
          ),
        ));
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 30)));
          await t.pump(const Duration(milliseconds: 50));
        }
        expect(t.takeException(), isNull);
        // Below a time-zone notice (a test run in UTC) the message may lie
        // under the fold: scroll to it.
        // The test runs on the real clock. On a grey typical day the card
        // says "Geen weerbericht"; since the day label judges a small set
        // against today's clear sky (7aa0747a, e3df0911) a typical day
        // can be "Wisselend", and then the note above the tabs says it
        // (S.gewoneDagLabel, key gewone_dag). Either is the clear message.
        final message = find.byWidgetPredicate((w) =>
            w.key == const ValueKey('gewone_dag') ||
            (w is Text && w.data == S.geenWeerbericht));
        await t.scrollUntilVisible(message, 200,
            scrollable: find.byType(Scrollable).first);
        expect(t.takeException(), isNull);
        expect(message, findsWidgets);
      });
    }
  });
}
