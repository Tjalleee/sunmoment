// Kernflow round B (internal notes §8, 14 November
// 2026): one sentence for the message and Today (B1), "Weet ik niet"
// apart from "Geen timer" (B2), the safety net instead of the Sunday
// message (B5), waiting only within two days (B6), and the settings key.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_de.dart';
import 'package:sunmoment/l10n/strings_en.dart';
import 'package:sunmoment/l10n/strings_nl.dart';

/// A clear June day: 4 kW from 10:00 to 16:00, 1 kW around it.
DayPlan _sunny({List<Appliance> apps = const [
  Appliance.washer,
  Appliance.dishwasher
]}) {
  final d = DateTime(2026, 6, 16);
  final steps = [
    for (var h = 0; h < 24; h++)
      WeatherStep(
          startUtc: placeToUtc(DateTime(d.year, d.month, d.day, h)),
          duration: const Duration(hours: 1),
          ghi: 0,
          dni: 0,
          dhi: 0,
          temperatureC: 15,
          windMs: 2),
  ];
  final ac = [
    for (var h = 0; h < 24; h++)
      h >= 10 && h < 16
          ? 4.0
          : h >= 8 && h < 18
              ? 1.0
              : 0.0
  ];
  return buildDayPlan(
      steps: steps, acKw: ac, appliances: apps, someoneHome: true);
}

final _morning = DateTime(2026, 6, 16, 7, 30);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    S = const StringsNl();
  });
  tearDown(() {
    usePlaceZone(null);
    S = const StringsNl();
  });

  group('B1: one sentence', () {
    test('the act is small after the colon; German keeps its nouns', () {
      expect(smallAfterColon('Zet de timer op 2 uur'), 'zet de timer op 2 uur');
      S = const StringsDe();
      expect(smallAfterColon('Endzeit auf 12:00 stellen'),
          'Endzeit auf 12:00 stellen');
    });

    test('the message: title is the act, text the clock time and a reason',
        () {
      final plan = _sunny();
      final m = buildMorningMessage(plan, placeToUtc(_morning))!;
      expect(m.title, startsWith('Wasmachine: zet de timer op '));
      expect(m.title, isNot(endsWith('.')));
      expect(m.body, contains('Klaar rond'));
      expect(m.body, contains('Zon '));
      expect(m.body.length, lessThanOrEqualTo(kMorningMax));
      // Today's day card says the same act.
      final v = runViews(plan, placeToUtc(_morning)).first;
      expect(runSentence(v).head.replaceAll('.', ''), m.title);
    });

    test('every run gets its hours, and the clock time to aim for', () {
      final plan = _sunny();
      final now = placeToUtc(_morning);
      final m = buildMorningMessage(plan, now)!;
      final body = morningBodyWithPlan(m.body, plan, now);
      expect(body, contains('Vaatwasser: zet de timer op '));
      // fixer 22 (r56): the washer's timer counts to the end: its finish.
      final ready = clockAt(runViews(plan, now).first.readyUtc);
      expect(body, contains(S.meldingLaterKlaar(ready)));
      // The way to the plan stays, last.
      expect(body.trim(), endsWith(S.tikVoorPlan.trim()));
    });

    test('English reads the same way', () {
      S = const StringsEn();
      final m = buildMorningMessage(_sunny(), placeToUtc(_morning))!;
      expect(m.title, startsWith('Washing machine: set the timer to '));
      expect(m.body, contains('Sunny '));
    });
  });

  group('B2: "Weet ik niet"', () {
    test('a clock time instead of a timer setting', () {
      final plan = _sunny();
      final now = placeToUtc(_morning);
      final v = runViews(plan, now).first;
      final s = runSentence(v, unknownTimer: true);
      expect(s.head, startsWith('Wasmachine: laat hem rond '));
      expect(s.after, startsWith('Klaar rond'));
      final m = buildMorningMessage(plan, now, unknownAll: true)!;
      expect(m.title, contains('laat hem rond'));
      // No "zet je hem later" line: a clock time does not go stale.
      expect(morningBodyWithPlan(m.body, plan, now, unknownAll: true),
          isNot(contains('Kies de stand')));
    });

    test('"Geen timer" and "Weet ik niet" are two answers', () {
      for (final s in [const StringsNl(), const StringsEn()]) {
        expect(s.timerGeen, isNot(contains('/')));
        expect(s.timerGeen, isNot(s.tariefWeetNiet));
      }
    });

    test('the answer is kept; older settings read as none', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12, timerUnknownIds: {'wasmachine'});
      final j = s.toJson();
      expect(j['timerUnknown'], ['wasmachine']);
      expect(Settings.fromJson(j).timerUnknownIds, {'wasmachine'});
      final old = Map<String, dynamic>.of(j)..remove('timerUnknown');
      expect(Settings.fromJson(old).timerUnknownIds, isEmpty);
      expect(Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12).toJson().containsKey('timerUnknown'), isFalse);
    });

    test('"Je zei" only for what the user said', () {
      expect(S.regelTimerAanname('12 uur'), isNot(startsWith('Je ')));
    });
  });

  group('B5: the safety net', () {
    // LAUNCH-FLAGS: kWeekMessage is on at the launch, as a choice of its
    // own in Settings that starts off: without it, the safety net holds.
    test('the Sunday message is a choice, off at first; a quiet week lets '
        'a day through', () {
      expect(kWeekMessage, isTrue);
      expect(Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).weekMessage, isFalse);
      final week = WeekOutlook(days: [
        for (var i = 0; i < 3; i++)
          DayOutlook(
              index: i,
              day: DateTime(2026, 6, 16 + i),
              verdict: DayVerdict.wisselend,
              blockKwh: 1.0 + i,
              fromUtc: placeToUtc(DateTime(2026, 6, 16 + i, 11)),
              toUtc: placeToUtc(DateTime(2026, 6, 16 + i, 14)),
              hasForecast: true),
      ], floorKwh: 0.5);
      // Day 0 is the weakest of three: the rhythm passes it by...
      expect(worthNudge(week, 0, perWeek: 1, nudgedLastSixDays: 0), isFalse);
      // ...unless nothing was sent for a week.
      expect(
          worthNudge(week, 0,
              perWeek: 1, nudgedLastSixDays: 0, quietWeek: true),
          isTrue);
    });
  });

  group('B6: wait only for a near day', () {
    test('a better day three days ahead is not waited for', () {
      expect(kWaitMaxDays, 2);
      DayOutlook day(int i, DayVerdict v, double kwh) => DayOutlook(
          index: i,
          day: DateTime(2026, 11, 16 + i),
          verdict: v,
          blockKwh: kwh,
          fromUtc: kwh > 0 ? placeToUtc(DateTime(2026, 11, 16 + i, 11)) : null,
          toUtc: kwh > 0 ? placeToUtc(DateTime(2026, 11, 16 + i, 14)) : null,
          hasForecast: true);
      final far = WeekOutlook(days: [
        day(0, DayVerdict.weinigZon, 0),
        day(1, DayVerdict.weinigZon, 0),
        day(2, DayVerdict.weinigZon, 0),
        day(3, DayVerdict.zonnig, 3),
      ], floorKwh: 0.5);
      expect(far.bestAfter(0), isNull);
      final near = WeekOutlook(days: [
        day(0, DayVerdict.weinigZon, 0),
        day(1, DayVerdict.weinigZon, 0),
        day(2, DayVerdict.zonnig, 3),
      ], floorKwh: 0.5);
      expect(near.bestAfter(0)?.index, 2);
    });
  });
}
