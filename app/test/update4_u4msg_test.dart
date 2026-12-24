// update 4 (u4msg): the 50-researcher audit, messages, pause/away and
// widget texts. The lead of the morning and evening message follows
// Today's head (a50 #9); the test message follows the real one's rules;
// "Nu goedkoop" and the start message use the language's own joins; the
// price morning message says "Vannacht goedkoop" as Today; the help
// screen names an away period (a50 #10, #11); an off-grid grey day is
// not sent to the grid; tomorrow's flat-price widget title names its
// day (a50 #12).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart' show CheapRun;
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/diagnostics.dart' show quietThrough;
import 'package:sunmoment/l10n/strings.dart';

import 'achtergrond_2710_test.dart'
    show calls, plan, scheduled, settings, setUpNotifications;

// 20 November 2026, CET: window 10:00–14:30 local (09:00–13:30Z). A
// washing machine without a timer first in the plan, a dishwasher with
// one after it.
final washer = Appliance.washer.copyWith(timerKind: TimerKind.none);
final dish = Appliance.dishwasher;

DayPlan twoRuns() => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: DateTime.utc(2026, 11, 20, 9),
      windowEndUtc: DateTime.utc(2026, 11, 20, 13, 30),
      maxSurplusKw: 3,
      runs: [
        PlannedRun(appliance: washer, startUtc: DateTime.utc(2026, 11, 20, 9)),
        PlannedRun(appliance: dish, startUtc: DateTime.utc(2026, 11, 20, 11)),
      ],
    );

Settings noPanels() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: false,
    contract: const Contract(
        kind: ContractKind.timeOfUse,
        blocks: [HourBlock(23 * 60, 7 * 60)],
        prices: {Band.peak: 0.30, Band.offPeak: 0.20},
        currency: 'EUR'),
    timerMaxAheadHours: 24,
    timersConfirmed: true);

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone(null);
  });

  group('a50 #9: the message leads with Today\'s run', () {
    test('morning: the timer run before the run without one', () {
      final now = DateTime.utc(2026, 11, 20, 6, 30); // 07:30
      final views = runViews(twoRuns(), now);
      // Before: the plan's first run (the washer, no timer) led.
      expect(views.first.applianceId, washer.id);
      expect(asksTapNow(views.first), isFalse);
      final lead = leadFirst(views).first;
      expect(lead.applianceId, dish.id);
      final msg = buildMorningMessage(twoRuns(), now)!;
      expect(msg.title, startsWith(S.applianceName(dish.id)));
      // The first button is about the same appliance.
      expect(morningActionRuns(twoRuns(), now).first.id, dish.id);
      // The other run stays in the opened message.
      expect(morningBodyWithPlan(msg.body, twoRuns(), now),
          contains(S.applianceName(washer.id)));
    });

    test('no run asks for a tap: the plan\'s first, as before', () {
      final now = DateTime.utc(2026, 11, 20, 6, 30);
      final only = twoRuns().withoutAppliances({dish.id});
      expect(leadFirst(runViews(only, now)).first.applianceId, washer.id);
    });

    test('the timer not known: the first run leads (a clock time)', () {
      final now = DateTime.utc(2026, 11, 20, 6, 30);
      expect(
          leadFirst(runViews(twoRuns(), now), unknownAll: true)
              .first
              .applianceId,
          washer.id);
    });

    test('evening: the timer that can be set tonight leads', () {
      final evening = DateTime.utc(2026, 11, 19, 20); // 21:00
      final lead = leadFirst(runViews(twoRuns(), evening)).first;
      final msg = buildEveningMessage(twoRuns(), evening)!;
      final text = '${msg.title} ${msg.body}';
      expect(text, contains(S.applianceName(lead.applianceId)));
      if (asksTapNow(lead)) expect(lead.applianceId, dish.id);
    });
  });

  group('a50 #9: a run marked done on Today leaves the morning message',
      () {
    test('the next run leads; with all marked, no morning message',
        () async {
      await setUpNotifications();
      final s = settings(evening: false);
      final at = DateTime(2027, 6, 15, 6);
      await plan(s, at);
      String title() =>
          (scheduled(1).last.arguments as Map)['title'] as String;
      final first = title();
      final ids = s.toAppliances().map((a) => a.id).toList();
      final lead = ids.firstWhere((id) => first.startsWith(S.applianceName(id)));
      await SunLog([]).logDone(DateTime(2027, 6, 15), lead);
      calls.clear();
      await plan(s, at);
      expect(scheduled(1), isNotEmpty);
      expect(title(), isNot(startsWith(S.applianceName(lead))));
      for (final id in ids) {
        await SunLog([]).logDone(DateTime(2027, 6, 15), id);
      }
      calls.clear();
      await plan(s, at);
      expect(scheduled(1), isEmpty);
    });
  });

  group('a50 #9: the test message', () {
    test('timer not known: a clock time, no timer setting', () {
      final m = buildTestMessage(null, DateTime.utc(2026, 11, 20, 19),
          unknownAll: true);
      expect(m.body, contains('laat hem rond 09:40 starten'));
      expect(m.body, isNot(contains('timer')));
    });

    test('known timer: the sample as before', () {
      final m = buildTestMessage(null, DateTime.utc(2026, 11, 20, 19));
      expect(m.body, contains('Wasmachine: zet de timer op 2\u00A0uur'));
    });

    test('without panels: the price title, no sun', () {
      final m = buildTestMessage(null, DateTime.utc(2026, 11, 20, 19),
          noPanels: true);
      expect(m.title, contains('goedkoop'));
      expect(m.title, isNot(contains('onnig')));
    });
  });

  group('a50 #9: the price morning message says the night', () {
    test('a night tariff: "Vannacht goedkoop", as Today', () {
      final s = noPanels();
      final a = s.toAppliances().first;
      final start = DateTime.utc(2026, 11, 20, 22); // 23:00
      final price = PricePlan(
          runs: [CheapRun([a.id], start, start.add(const Duration(hours: 2)))],
          cheapWindow: (
            fromUtc: start,
            toUtc: DateTime.utc(2026, 11, 21, 6)
          ));
      final m = buildPriceMorningMessage(price, pricePlanAsDay(price, s),
          DateTime.utc(2026, 11, 20, 12, 30))!;
      expect(m.title, S.prijsVannachtTitel('23:00–07:00'));
    });

    test('a cheap stretch in the day: "Vandaag goedkoop"', () {
      final s = noPanels();
      final a = s.toAppliances().first;
      final start = DateTime.utc(2026, 11, 20, 12);
      final price = PricePlan(
          runs: [CheapRun([a.id], start, start.add(const Duration(hours: 2)))],
          cheapWindow: (fromUtc: start, toUtc: DateTime.utc(2026, 11, 20, 14)));
      final m = buildPriceMorningMessage(price, pricePlanAsDay(price, s),
          DateTime.utc(2026, 11, 20, 6, 30))!;
      expect(m.title, S.prijsGoedkoopTitel('13:00–15:00', isToday: true));
    });
  });

  group('a50 #9: sentence joins in Japanese', () {
    test('no space between sentences', () {
      useLanguage(AppLanguage.ja);
      final line = DaySentence(applianceId: 'wasmachine', act: 'x', after: 'A。')
          .line('B。');
      expect(line, contains('A。B。'));
      expect(S.joinNames(['A', 'B']), 'A、B');
    });
  });

  group('a50 #10/#11: an away period stops the messages too', () {
    final today = DateTime(2026, 11, 20);
    test('away from today: its last day', () {
      final s = noPanels()
        ..awayFrom = '2026-11-20'
        ..awayUntil = '2026-11-25';
      expect(quietThrough(s, today), DateTime(2026, 11, 25));
    });
    test('a trip still to come: nothing yet', () {
      final s = noPanels()
        ..awayFrom = '2026-11-22'
        ..awayUntil = '2026-11-25';
      expect(quietThrough(s, today), isNull);
    });
    test('pause and trip: the later last day', () {
      final s = noPanels()
        ..quietUntil = '2026-11-30'
        ..awayFrom = '2026-11-20'
        ..awayUntil = '2026-11-25';
      expect(quietThrough(s, today), DateTime(2026, 11, 30));
    });
  });

  group('a50 #12: widget and grey-day words', () {
    test('off-grid: no grid in the grey day\'s general line', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(greyGenericLine(offGrid: true), S.bewaarDeWasOffGrid);
        expect(greyGenericLine(offGrid: false), S.bewaarDeWas);
        expect(S.bewaarDeWasOffGrid, isNot(S.bewaarDeWas), reason: '$l');
      }
      useLanguage(AppLanguage.nl);
      expect(S.bewaarDeWasOffGrid, isNot(contains('net')));
    });

    test('flat prices tomorrow: the title names the day before it', () {
      final s = noPanels();
      final w = priceWidgetDay(const PricePlan(flat: true), s,
          DateTime(2026, 11, 21),
          isToday: false)!;
      expect(w.titleBefore, S.widgetTijdMaaktNietUitMorgen);
      expect(w.titleBefore, startsWith('Morgen'));
      expect(w.titleOnDay, S.widgetTijdMaaktNietUit);
      final t = priceWidgetDay(const PricePlan(flat: true), s,
          DateTime(2026, 11, 20),
          isToday: true)!;
      expect(t.titleBefore, S.widgetTijdMaaktNietUit);
    });

    test('every language has both new texts', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.widgetTijdMaaktNietUitMorgen, isNot(S.widgetTijdMaaktNietUit),
            reason: '$l');
      }
    });
  });
}
