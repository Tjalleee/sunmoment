// Review 8 (14 November 2026, R8B): regression tests for the bugs 1-4,
// 6, 7 and 13, and the small fixes around them. Each bug case failed
// before the fix.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'helpers_preset.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/core/appliance_spec.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';

DateTime at(int h, [int m = 0]) => DateTime.utc(2027, 6, 15, h, m);

Appliance washer(TimerKind kind) => Appliance(
      id: Appliance.washer.id,
      peakKw: Appliance.washer.peakKw,
      programDuration: Appliance.washer.programDuration,
      peakDuration: Appliance.washer.peakDuration,
      timerKind: kind,
      timerStep: const Duration(hours: 1),
    );

DayPlan plan(Appliance a, DateTime start) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: at(9),
      windowEndUtc: at(17),
      maxSurplusKw: 3,
      runs: [PlannedRun(appliance: a, startUtc: start)],
    );

void main() {
  setUp(() => useLanguage(AppLanguage.nl));

  group('#1 no "aangezet" button before a run without a timer starts', () {
    final p = plan(washer(TimerKind.none), at(11));

    test('at 07:30 for a start at 11:00: no button', () {
      expect(morningActionRuns(p, at(7, 30)), isEmpty);
    });

    test('at its start: the button', () {
      expect(morningActionRuns(p, at(11)),
          [(id: Appliance.washer.id, timer: false, clock: false)]);
    });

    test('a timer still gets "Timer gezet" ahead', () {
      expect(morningActionRuns(plan(washer(TimerKind.readyIn), at(11)),
              at(7, 30)),
          [(id: Appliance.washer.id, timer: true, clock: false)]);
    });
  });

  group('#2 a tap logs the tap time, not a start hours ahead', () {
    test('no timer, tapped long before the start: the tap', () {
      final v = runViews(plan(washer(TimerKind.none), at(11)), at(7, 30))
          .single;
      expect(tapStartUtc(v, at(7, 30)), at(7, 30));
    });

    test('within 15 minutes of the start: the planned start', () {
      final v =
          runViews(plan(washer(TimerKind.none), at(11)), at(10, 50)).single;
      expect(tapStartUtc(v, at(10, 50)), v.shownStartUtc);
    });

    test('with a timer: the start the timer gives', () {
      final v = runViews(plan(washer(TimerKind.readyIn), at(11)), at(7, 30))
          .single;
      expect(tapStartUtc(v, at(7, 30)), v.shownStartUtc);
    });
  });

  group('#3 one "timer unknown" for Today, the message and iOS', () {
    Settings own() => Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          applianceIds: {},
          timersConfirmed: false,
        );

    test('own appliances only: not unknown, the same head everywhere', () {
      final s = own();
      expect(s.applianceIds.any(ApplianceSpec.isBuiltIn), isFalse);
      expect(timerUnknown(s), isFalse);
      final p = plan(washer(TimerKind.readyIn), at(11));
      final now = at(7, 30);
      final head = runSentence(runViews(p, now).first,
              unknownTimer: timerUnknown(s))
          .head;
      final msg = buildMorningMessage(p, now, unknownAll: timerUnknown(s))!;
      expect('${msg.title}.', startsWith(head.replaceAll(RegExp(r'\.$'), '')));
    });

    test('the message and iOS-ahead use the shared rule', () {
      for (final f in [
        'lib/background/scheduler/message_policy.dart',
        'lib/background/ahead.dart',
      ]) {
        final src = File(f).readAsStringSync();
        expect(src.contains('unknownAll: !'), isFalse, reason: f);
        expect(src.contains('timerUnknown('), isTrue, reason: f);
      }
    });
  });

  group('#4 the rest of today one price: no "least dear" hour', () {
    // Solar Sharer: free 11:00-14:00, one price the rest of the day.
    final t = TariffSchedule(preset: presetById('au_sharer_nsw'));
    final day = DateTime(2026, 11, 3);

    test('after the cheap hours: no runs, tomorrow\'s cheap block', () {
      final td = planTariffDay(t, day,
          nowUtc: placeToUtc(DateTime(2026, 11, 3, 15)),
          appliances: [washer(TimerKind.readyIn)],
          someoneHome: true);
      expect(td.runs, isEmpty);
      expect(td.restFlat, isTrue);
      expect(placeTime(td.nextCheap!.fromUtc), DateTime(2026, 11, 4, 11));
      expect(placeTime(td.nextCheap!.toUtc), DateTime(2026, 11, 4, 14));
    });

    test('before the cheap hours: a run in them, as before', () {
      final td = planTariffDay(t, day,
          nowUtc: placeToUtc(DateTime(2026, 11, 3, 8)),
          appliances: [washer(TimerKind.readyIn)],
          someoneHome: true);
      expect(td.restFlat, isFalse);
      expect(td.runs, isNotEmpty);
    });
  });

  group('#6 "Klaar rond" after every clock time', () {
    test('start over: start and ready', () {
      final v = runViews(plan(washer(TimerKind.startIn), at(11)), at(7, 30))
          .first;
      final s = runSentence(v);
      expect(s.after, contains(S.klaarRondZin(clockAt(v.readyUtc))));
      expect(s.after, contains(S.startZelfRond(clockAt(v.shownStartUtc))));
    });

    test('no timer: ready', () {
      final v =
          runViews(plan(washer(TimerKind.none), at(11)), at(7, 30)).first;
      expect(runSentence(v).after, S.klaarRondZin(clockAt(v.readyUtc)));
    });
  });

  group('#15 "Geregeld" for a clock-time head', () {
    test('timer unknown: a button that says "Geregeld"', () {
      final p = plan(washer(TimerKind.none), at(11));
      final runs = morningActionRuns(p, at(7, 30),
          unknownIds: {Appliance.washer.id});
      expect(runs, [(id: Appliance.washer.id, timer: false, clock: true)]);
      expect(runActionLabelIn(Appliance.washer.id, {'~${Appliance.washer.id}'}),
          S.actieGeregeld(S.applianceName(Appliance.washer.id)));
      expect(darwinCategoryId([Appliance.washer.id], {'~${Appliance.washer.id}'}),
          'sm|${Appliance.washer.id}:g');
    });
  });

  group('#13 off-grid: "Vanaf morgen"', () {
    test('every language says it without a weekday', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final line = S.ogKrapMorgen(washToday: false);
        expect(line, isNotEmpty, reason: l.name);
        expect(S.ogKrapMorgen(washToday: true).length,
            greaterThan(line.length),
            reason: l.name);
        for (var d = 1; d <= 7; d++) {
          expect(line.contains(S.weekdagLang(d)), isFalse, reason: l.name);
        }
      }
    });
  });

  group('#9 messages abroad on the home clock', () {
    test('stored and read back', () {
      final s = Settings(
          country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      expect(s.notifyAbroadOffsetMin, isNull);
      s.notifyAbroadOffsetMin = phoneOffsetMin();
      final back = Settings.fromJson(s.toJson());
      expect(back.notifyAbroadOffsetMin, phoneOffsetMin());
      expect(messagesOnHomeClock(back), isTrue);
    });
  });
}
