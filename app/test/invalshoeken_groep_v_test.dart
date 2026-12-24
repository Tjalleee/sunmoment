// Cycle 3, group V (angles 211–220: adversarial users), 17 November 2026:
// internal notes. Read with the launch
// switches as config.dart has them (decision G1).
//
// 211: the trial and the clock: a trial started with the phone's date set
//      ahead starts again once a forecast shows the clock is right; a
//      clock set back gives no new trial; reinstalling is known and fine.
// 212/216: a move file made by hand: runs that are no runs, negative and
//      impossible kWh and money, a hundred thousand runs, a file nested
//      a thousand deep. Nothing crashes, nothing impossible is counted,
//      and nothing is written when the file is refused.
//      A number too large to be one ("1e999") is read as not there.
// 213: "Aangezet" twice counts once; undo takes it all back.
// 214: the month picture carries no money and says "schatting", in every
//      language.
// 217: "Klopte het?" and entered yields move the forecast within bounds.
// 218: a refund: two clear answers a day apart close the full version;
//      setting the clock ahead does not skip the day's wait in a way that
//      hurts a buyer (one answer is never enough).
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_v_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/month_share.dart';
import 'package:sunmoment/ui/setup_fields.dart';

const _zone = 'Europe/Amsterdam';

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 10,
    applianceIds: {'wasmachine', 'vaatwasser'});

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

/// A move file with [settings] and the given log parts.
String _file(
        {Map<String, dynamic>? sunLog,
        Map<String, dynamic>? yieldLog,
        Map<String, dynamic>? shiftLog}) =>
    phoneMoveText(
        note: 'note',
        createdUtc: DateTime.utc(2026, 11, 17),
        settings: _utrecht().toJson(),
        sunLog: sunLog,
        yieldLog: yieldLog,
        shiftLog: shiftLog);

void main() {
  setUp(() {
    usePlaceZone(_zone);
    _prefs();
    resetForecastFetch();
    debugForecastSource = null;
  });
  tearDown(() => debugForecastSource = null);

  group('211 the trial and the clock', () {
    // The day of the Bright Sky sample (test/fixtures).
    final real = DateTime.utc(2026, 10, 13, 9);
    final sample =
        File('test/fixtures/brightsky_sample.json').readAsStringSync();

    /// Bright Sky as it answers at [served] (its `Date` header).
    WeatherSource brightSkyAt(DateTime? served) => BrightSkyWeatherSource(
        client: MockClient((_) async => http.Response(sample, 200, headers: {
              if (served != null) 'date': HttpDate.format(served)
            })));

    test('(fix) set up with the date four years ahead, then set right: the '
        'trial is 21 days from the first checked forecast, not until 2030',
        () async {
      await _utrecht().save();
      final ahead = DateTime.utc(2030, 10, 13, 9);
      await withClock(Clock.fixed(ahead),
          () => Access.startTrialIfNeeded(nowUtc: ahead));
      // The date is right again; Today asks for a forecast and gets one.
      await withClock(Clock.fixed(real), () async {
        await Access.startTrialIfNeeded();
        debugForecastSource = (_) => brightSkyAt(real);
        await fetchForecast(_utrecht(), force: true);
        final a = await Access.load();
        expect(a.trialStartUtc, real);
        expect(a.trialDaysLeft(real), Access.trialDays);
      });
      final a = await Access.load();
      // Well past 21 days and the 60 days a grey trial may take.
      expect(a.unlocked(real.add(const Duration(days: 61))), isFalse);
    });

    test('a forecast without the server\'s own moment proves nothing: the '
        'start stays (no `Date` header, a test source)', () async {
      await _utrecht().save();
      final ahead = DateTime.utc(2030, 10, 13, 9);
      await withClock(Clock.fixed(ahead),
          () => Access.startTrialIfNeeded(nowUtc: ahead));
      await withClock(Clock.fixed(real), () async {
        debugForecastSource = (_) => brightSkyAt(null);
        await fetchForecast(_utrecht(), force: true);
        expect((await Access.load()).trialStartUtc, ahead);
        resetForecastFetch();
        debugForecastSource = (_) => FakeWeatherSource(
            firstDayUtc: DateTime.utc(real.year, real.month, real.day));
        await fetchForecast(_utrecht(), force: true);
        expect((await Access.load()).trialStartUtc, ahead);
      });
    });

    test('the rule itself: only a start more than four days ahead of the '
        'phone and of the server moves; never a bought one, never on iOS, '
        'never with a clock before 2026', () {
      AccessState start(DateTime at) => nextAccess(
          const AccessState.empty(), const AppStart('2026-10-13'),
          nowUtc: at, nothingToLock: false);
      AccessState check(AccessState s, DateTime now,
              {DateTime? served, bool apple = false}) =>
          nextAccess(s, ClockChecked(served ?? now),
              nowUtc: now, nothingToLock: false, apple: apple);
      // A normal trial, and one started three days "ahead" (a world pack
      // may be that old): untouched.
      final normal = start(real);
      expect(check(normal, real.add(const Duration(days: 5))).sameAs(normal),
          isTrue);
      final near = start(real.add(const Duration(days: 3)));
      expect(check(near, real).sameAs(near), isTrue);
      // Far ahead: from now, and the days counted in that future go.
      final far = start(DateTime.utc(2030)).put(
          AccessState.usableDaysF, ['2030-01-01', '2030-01-02']);
      final moved = check(far, real);
      expect(moved.trialStart, real.toIso8601String());
      expect(moved.usableDays, isEmpty);
      expect(moved.since, '2026-10-13');
      // Bought: nothing to move. iOS: Apple's date.
      final bought = far.put(AccessState.boughtF, true);
      expect(check(bought, real).sameAs(bought), isTrue);
      expect(check(far, real, apple: true).sameAs(far), isTrue);
      // A phone that lost its time (2000): the start is not the odd one.
      expect(check(normal, DateTime.utc(2000)).sameAs(normal), isTrue);
      // The phone's date a month behind, the server's right: the start
      // is ahead of the phone only, so it is the phone that is off. An
      // honest trial is never cut short by that.
      final behind = real.subtract(const Duration(days: 30));
      expect(check(normal, behind, served: real).sameAs(normal), isTrue);
    });

    test('a clock set back during the trial gives no new trial, and takes '
        'none away: the start stays where it was', () async {
      await _utrecht().save();
      await withClock(
          Clock.fixed(real), () => Access.startTrialIfNeeded(nowUtc: real));
      // Day 20: the date goes back to before the start, the app starts,
      // and a forecast comes in from a source without a clock of its own
      // (the real ones refuse a date a month off, group G).
      final back = real.subtract(const Duration(days: 30));
      await withClock(Clock.fixed(back), () async {
        await Access.startTrialIfNeeded();
        debugForecastSource = (_) => FakeWeatherSource(
            firstDayUtc: DateTime.utc(back.year, back.month, back.day));
        await fetchForecast(_utrecht(), force: true);
      });
      final a = await Access.load();
      expect(a.trialStartUtc, real);
      expect(a.unlocked(real.add(const Duration(days: 61))), isFalse);
    });
  });

  group('212/216 a move file made by hand', () {
    test('(fix) runs that are no runs are left out, and the overview does '
        'not crash on them', () async {
      final data = readPhoneMoveFile(_file(sunLog: {
        'own': [
          'x',
          '',
          '2026-11-01',
          '2026-11-01|',
          'gisteren|wasmachine',
          '2026-11-02|Was Machine',
          '2026-11-03|wasmachine',
          '2026-11-03|wasmachine',
          7,
        ],
        'starts': <String, dynamic>{},
      }));
      await applyPhoneMove(data);
      final log = await SunLog.load();
      expect(log.own, ['2026-11-03|wasmachine']);
      // Threw a RangeError on 'x' (the money since the start, Today's
      // week card, the purchase card).
      expect(log.lifetimeSavedByYear((_) => 0.65, todayYear: 2026),
          isNotEmpty);
    });

    test('(fix) negative and impossible kWh in the sun log never count',
        () async {
      final data = readPhoneMoveFile(_file(sunLog: {
        'own': ['2026-11-03|wasmachine', '2026-11-04|wasmachine'],
        'starts': <String, dynamic>{},
        'saved': {'2026-11-03|wasmachine': -5, '2026-11-04|wasmachine': 1e9},
        'kwh': -5,
        'savedKwh': 1e12,
        'runs': -3,
        'battery': {'2026-11-03|wasmachine': 1e9},
        'savedYears': {'2026': 1e12, '1': 5},
      }));
      await applyPhoneMove(data);
      final log = await SunLog.load();
      double kwhOf(String id) => 0.65;
      for (final e in log.own) {
        expect(log.savedOf(e, kwhOf), inInclusiveRange(0, 100));
      }
      final runs = log.lifetimeRuns ?? log.own.length;
      expect(runs, greaterThanOrEqualTo(0));
      expect(log.lifetimeKwhOr(kwhOf), inInclusiveRange(0, 2 * 100));
      expect(log.lifetimeSavedOr(kwhOf), inInclusiveRange(0, 2 * 100));
      expect(log.battery.values.every((v) => v >= 0 && v <= 100), isTrue);
      final years = log.lifetimeSavedByYear(kwhOf, todayYear: 2026);
      expect(years.values.fold<double>(0, (a, v) => a + v),
          inInclusiveRange(0, 2 * 100));
      // What the purchase card reads.
      final m = measuredBetween(
          settings: _utrecht(),
          sun: log,
          shift: ShiftLog([]),
          fromDay: '2026-11-01',
          toDay: '2026-11-30',
          today: DateTime(2026, 11, 17));
      expect(m.sunSavedKwh, inInclusiveRange(0, 2 * 100));
    });

    test('(fix) negative and impossible kWh and money in the cheap-hours '
        'log never count', () async {
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 17, 12)), () async {
        final data = readPhoneMoveFile(_file(shiftLog: {
          'e': [
            {'d': '2026-11-10', 'id': 'wasmachine', 'kwh': -5},
            {'d': '2026-11-11', 'id': 'wasmachine', 'kwh': 1e9},
            {
              'd': '2026-11-12',
              'id': 'wasmachine',
              'kwh': 1,
              'm': -3,
              'c': 'EUR'
            },
            {
              'd': '2026-11-13',
              'id': 'wasmachine',
              'kwh': 1,
              'm': 1e12,
              'c': 'EUR'
            },
            {'d': 'gisteren', 'id': 'wasmachine', 'kwh': 1},
            {
              'd': '2026-11-14',
              'id': 'wasmachine',
              'kwh': 0.65,
              'm': 0.05,
              'c': 'EUR'
            },
          ],
          'lk': -5,
          'ln': -2,
          'lu': -1,
          'lm': {'EUR': 1e15, 'USD': -5},
        }));
        await applyPhoneMove(data);
        final log = await ShiftLog.load();
        expect([for (final e in log.entries) e.day], ['2026-11-14']);
        expect(log.lifeCount, greaterThanOrEqualTo(0));
        expect(log.lifeKwh, inInclusiveRange(0, 100.0 * log.lifeCount));
        expect(log.lifeNoMoney, greaterThanOrEqualTo(0));
        for (final v in log.lifeMoney.values) {
          expect(v, inInclusiveRange(0, ShiftEntry.maxMoney));
        }
        final month = log.month(DateTime(2026, 11, 17), 'EUR');
        expect(month.kwh, closeTo(0.65, 1e-9));
        expect(month.money, closeTo(0.05, 1e-9));
      });
    });

    test('(fix) an entered day yield that no field accepts (negative, a '
        'megawatt hour) is not read', () async {
      final data = readPhoneMoveFile(_file(yieldLog: {
        'expected': {'2026-11-10': 12.0, '2026-11-11': -4, '2026-11-12': 9},
        'actual': {'2026-11-10': -5, '2026-11-11': 3, '2026-11-12': 1000000},
      }));
      await applyPhoneMove(data);
      final log = await YieldLog.load();
      expect(log.actual.values.every((v) => v >= 0 && v <= 200), isTrue,
          reason: '${log.actual}');
      expect(log.expected.values.every((v) => v >= 0), isTrue);
    });

    test('(fix) fifty thousand runs: read in a moment, and the log '
        'keeps no more than a phone can have', () async {
      final own = [
        for (var d = 1; d <= 30; d++)
          for (var i = 0; i < 1700; i++)
            '2026-10-${d.toString().padLeft(2, '0')}|a$i'
      ];
      final text = _file(sunLog: {
        'own': own,
        'starts': {for (final e in own.take(12000)) e: '2026-10-01T10:00:00Z'},
      });
      expect(utf8.encode(text).length, lessThan(phoneMoveMaxBytes));
      final watch = Stopwatch()..start();
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 17, 12)), () async {
        await applyPhoneMove(readPhoneMoveFile(text));
        final log = await SunLog.load();
        expect(log.own.length, lessThanOrEqualTo(SunLog.maxOwnRuns));
        expect(log.starts.length, lessThanOrEqualTo(SunLog.maxOwnRuns));
        // The next tap prunes the log: starts × runs was 600 000 000
        // comparisons.
        await log.logDone(DateTime(2026, 11, 17), 'wasmachine',
            kwhOf: (_) => 0.65);
      });
      expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
    });

    test('a file nested thousands deep is read without it or refused as a '
        'whole, never half written', () async {
      await (_utrecht()..placeName = 'Zeist').save();
      final deep = '${'[' * 3000}${']' * 3000}';
      final text = _file().replaceFirst(
          '"settings"', '"yieldLog": {"expected": {}, "x": $deep},\n"settings"');
      Object? error;
      try {
        await applyPhoneMove(readPhoneMoveFile(text));
      } catch (e) {
        error = e;
      }
      // Either it is read (the odd part left out) or refused as a whole;
      // never half written.
      final now = await Settings.load();
      if (error != null) {
        expect(error, isA<PhoneMoveException>());
        expect(now!.placeName, 'Zeist');
      } else {
        expect(now!.placeName, 'Utrecht');
        expect((await YieldLog.load()).expected, isEmpty);
      }
    });

    test('(fix) a number too large to be one ("1e999") in the settings: '
        'read as not there, so the settings can still be saved', () async {
      final text = _file()
          .replaceFirst('"calibration": 1.0', '"calibration": 1e999')
          .replaceFirst('"settings": {',
              '"settings": {\n"yearlyKwh": 1e999,\n"later_key": -1e999,');
      expect(text.contains('1e999,'), isTrue);
      final data = readPhoneMoveFile(text);
      expect(data.settings.yearlyKwh, isNull);
      expect(data.settings.computedCalibration(), inInclusiveRange(0.6, 1.2));
      // Threw "Converting object to an encodable object failed: Infinity"
      // at every save.
      await applyPhoneMove(data);
      final s = (await Settings.load())!;
      expect(s.placeName, 'Utrecht');
      s.panels = 12;
      await s.save();
      expect((await Settings.load())!.panels, 12);
    });

    test('(fix) a place name of a million characters is cut to a name',
        () {
      final j = _utrecht().toJson()
        ..['placeName'] = 'Utrecht${'x' * 1000000}'
        ..['placeArea'] = 'y' * 1000000;
      final text = phoneMoveText(
          note: 'n', createdUtc: DateTime.utc(2026, 11, 17), settings: j);
      final s = readPhoneMoveFile(text).settings;
      expect(s.placeName.length, Settings.maxPlaceText);
      expect(s.placeName.startsWith('Utrecht'), isTrue);
      expect(s.placeArea!.length, Settings.maxPlaceText);
    });

    test('(fix) a yearly yield pasted as "1e999" or a million MWh is no '
        'yield; a real one still is', () {
      expect(parseYearlyKwh('1e999'), isNull);
      expect(parseYearlyKwh('Infinity'), isNull);
      expect(parseYearlyKwh('999999999999'), isNull);
      // Review: thousands and decimals together.
      expect(parseYearlyKwh('3.512,4'), 3512.4);
      expect(parseYearlyKwh('3,512.4'), 3512.4);
      expect(parseYearlyKwh("3'512.4"), 3512.4);
      expect(parseYearlyKwh('3.512'), 3512);
      expect(parseYearlyKwh('3512,4'), 3512.4);
      expect(parseYearlyKwh('-5'), isNull);
      expect(parseYearlyKwh('3.500'), 3500);
      expect(parseYearlyKwh('28000'), 28000);
      // The day yield and the price per kWh already refused these.
      for (final t in ['1e999', '-5', '1000000', 'NaN']) {
        expect(parseDayKwh(t), isNull, reason: t);
        expect(parsePerKwh(t, 'EUR'), isNull, reason: t);
      }
    });

    test('the file never carries or sets the purchase or the trial',
        () async {
      await _utrecht().save();
      final at = DateTime.utc(2026, 10, 1);
      await Access.startTrialIfNeeded(nowUtc: at);
      final text = await buildPhoneMoveFile(note: 'n');
      expect(text.contains('access'), isFalse);
      expect(text.contains(Access.productId), isFalse);
      // A file that claims a purchase: nothing of it lands.
      final j = jsonDecode(text) as Map<String, dynamic>;
      j['access_v2'] = {
        'state': {'bought': true}
      };
      j['other'] = {'access_purchased': 'true', 'access_v2': '{}'};
      (j['settings'] as Map)['access_purchased'] = true;
      (j['settings'] as Map)['bought'] = true;
      await applyPhoneMove(readPhoneMoveFile(jsonEncode(j)));
      final a = await Access.load();
      expect(a.purchased, isFalse);
      expect(a.trialStartUtc, at);
    });
  });

  group('213 "Aangezet" without a run', () {
    test('a second and third tap on the same run count nothing more, and '
        'undo takes all of it back', () async {
      final log = await SunLog.load();
      final day = DateTime(2026, 11, 17);
      double kwhOf(String id) => 0.65;
      for (var i = 0; i < 3; i++) {
        await log.logDone(day, 'wasmachine', kwhOf: kwhOf, savedKwh: 0.4);
      }
      expect(log.own.length, 1);
      expect(log.lifetimeRuns, 1);
      expect(log.lifetimeKwhOr(kwhOf), closeTo(0.65, 1e-9));
      expect(log.lifetimeSavedOr(kwhOf), closeTo(0.4, 1e-9));
      await log.unlogDone(day, 'wasmachine', kwhOf: kwhOf);
      expect(log.own, isEmpty);
      expect(log.lifetimeRuns, 0);
      expect(log.lifetimeSavedOr(kwhOf), 0);
    });
  });

  group('214 the month picture', () {
    for (final lang in AppLanguage.values) {
      testWidgets('${lang.name}: no money, and the kWh say they are an '
          'estimate', (t) async {
        useLanguage(lang);
        addTearDown(() => useLanguage(AppLanguage.nl));
        const month = SunMonth(
            year: 2026,
            month: 10,
            runs: 12,
            days: 9,
            kwh: 9.6,
            perAppliance: {'wasmachine': 12},
            together: false,
            saved: 5.2);
        await t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: Center(
                    child: MonthShareCard(
                        month: month, platform: TargetPlatform.android)))));
        final texts = [
          for (final w in t.widgetList<Text>(find.byType(Text))) w.data ?? ''
        ].join('\n');
        // No amount in any currency the app writes.
        expect(RegExp(r'[€$£¥₺₪]|\b(EUR|USD|GBP|kr|zł|Kč|Ft|lei)\b')
            .hasMatch(texts), isFalse, reason: texts);
        // The kWh line is the one that says it is not measured, in the
        // words the month card uses. SLOT-LOGICA-2: 9,6 kWh is "about
        // 10" (rounded, no longer rounded down).
        expect(texts.contains(S.maandKwh(10)), isTrue);
        // The saved kWh (the money's base) are not on it.
        expect(texts.contains('5'), isFalse, reason: texts);
      });
    }

    test('every language says the kWh are an estimate or about', () {
      addTearDown(() => useLanguage(AppLanguage.nl));
      for (final lang in AppLanguage.values) {
        useLanguage(lang);
        final line = S.maandKwh(9);
        final bare = line.replaceAll(RegExp(r'[0-9\s ⁠]|kWh|кВт·ч|kWt'), '');
        // More than the number and the unit: the words around it carry
        // "about" and "(estimate)".
        expect(line.contains('(') || line.contains('（'), isTrue,
            reason: '${lang.name}: $line');
        expect(bare.length, greaterThan(8), reason: '${lang.name}: $line');
      }
    });
  });

  group('217 gaming "Klopte het?"', () {
    test('whatever is answered or entered, the forecast moves within its '
        'bounds: the daily answer 0.6–1.2, the entered yields 0.7–1.3', () {
      for (final c in [1e9, -3.0, 0.0, 1.0]) {
        final s = _utrecht()..calibration = c;
        expect(s.computedCalibration(), inInclusiveRange(0.6, 1.2));
      }
      // Thirty days of "my roof gave nothing" and of "ten times as much".
      final today = DateTime(2026, 6, 30);
      for (final actual in [0.0, 200.0]) {
        final log = YieldLog(expected: {
          for (var d = 1; d <= 29; d++)
            '2026-06-${d.toString().padLeft(2, '0')}': 20.0
        }, actual: {
          for (var d = 1; d <= 29; d++)
            '2026-06-${d.toString().padLeft(2, '0')}': actual
        });
        // Outliers teach nothing (a typo, a month's total).
        expect(learnedYieldFactor(log, today: today, ratedKw: 4.3), isNull);
      }
      // Steadily a bit high: learned, but never past 1.3.
      final high = YieldLog(expected: {
        for (var d = 1; d <= 29; d++)
          '2026-06-${d.toString().padLeft(2, '0')}': 20.0
      }, actual: {
        for (var d = 1; d <= 29; d++)
          '2026-06-${d.toString().padLeft(2, '0')}': 39.0
      });
      final f = learnedYieldFactor(high, today: today, ratedKw: 4.3);
      expect(f!.factor, inInclusiveRange(0.7, 1.3));
    });
  });

  group('218 a refund', () {
    final t0 = DateTime.utc(2026, 11, 20, 9);
    AccessState listsNothing(AccessState s, DateTime now) =>
        nextAccess(s, const StoreListsNothing(),
            nowUtc: now, nothingToLock: false);

    test('one clear answer without the purchase never closes it, however '
        'the clock stands; the second, a day later, does', () {
      final bought =
          const AccessState.empty().put(AccessState.boughtF, true);
      // The clock ten years ahead at the first answer.
      final first = listsNothing(bought, t0.add(const Duration(days: 3650)));
      expect(first.bought, isTrue);
      // Back to the real date: the note lies in the future, so it is
      // made again (not counted as "a day later").
      final again = listsNothing(first, t0);
      expect(again.bought, isTrue);
      expect(listsNothing(again, t0.add(const Duration(hours: 23))).bought,
          isTrue);
      expect(listsNothing(again, t0.add(const Duration(hours: 25))).bought,
          isFalse);
    });

    test('the store listing it again in between forgets the note: a buyer '
        'who asked another account once is never closed out', () {
      var s = const AccessState.empty().put(AccessState.boughtF, true);
      s = listsNothing(s, t0);
      s = nextAccess(s, const Bought(true),
          nowUtc: t0.add(const Duration(hours: 2)), nothingToLock: false);
      s = listsNothing(s, t0.add(const Duration(days: 2)));
      expect(s.bought, isTrue);
    });

    test('after the refund the trial is not given again', () {
      // Started long ago: past the 60 days a grey trial may take.
      var s = nextAccess(const AccessState.empty(), const AppStart('2026-09-01'),
          nowUtc: DateTime.utc(2026, 9, 1), nothingToLock: false);
      s = s.put(AccessState.boughtF, true);
      s = listsNothing(s, t0);
      s = listsNothing(s, t0.add(const Duration(days: 2)));
      expect(s.bought, isFalse);
      final now = t0.add(const Duration(days: 2));
      s = nextAccess(s, AppStart(isoDay(placeTime(now))),
          nowUtc: now, nothingToLock: false);
      final a = Access.fromState(s);
      expect(a.unlocked(now), isFalse);
    });
  });
}
