// R5-B: the findings of the user test of 13 November 2026
// (new user, Amersfoort, 10 panels; paired phones; messages; widget).
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart' show RunStatus;

const _zone = 'Europe/Amsterdam';
final _d = DateTime(2027, 6, 15);

DateTime _at(int h, [int m = 0]) =>
    placeToUtc(DateTime(_d.year, _d.month, _d.day, h, m));

/// Sun from [fromHour] to [untilHour], [kw] on the inverter.
SunGain _gain(int fromHour, int untilHour, double kw,
    Iterable<Appliance> appliances) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: _at(h),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= fromHour && h < untilHour ? kw : 0);
  }
  return SunGain(SunPower(steps, ac, 0.2), _d, appliances);
}

/// The dishwasher planned at 12:15 in a window that ends at [windowEnd].
DayPlan _latePlan({required int sunUntil, int windowEnd = 14}) => DayPlan(
      verdict: DayVerdict.zonnig,
      windowStartUtc: _at(10),
      windowEndUtc: _at(windowEnd),
      maxSurplusKw: 3,
      runs: [PlannedRun(appliance: Appliance.dishwasher, startUtc: _at(12, 15))],
      gain: _gain(9, sunUntil, 3, [Appliance.dishwasher]),
    );

PlanRowModel _row(DayPlan plan, DateTime nowUtc) => PlanRows.of(
        plan: plan,
        runs: runViews(plan, nowUtc),
        nowUtc: nowUtc,
        today: true,
        started: const {})
    .rows
    .single;

DayOutlook _day(int i, DayVerdict v, double kwh,
        {DateTime? from, DateTime? to}) =>
    DayOutlook(
        day: DateTime(_d.year, _d.month, _d.day + i),
        index: i,
        hasForecast: true,
        verdict: v,
        blockKwh: kwh,
        washKwh: kwh,
        fromUtc: from,
        toUtc: to);

/// The questions of a help page, as tool/faq_gen.py reads them.
List<(String, List<String>)> _parse(String md) {
  final out = <(String, List<String>)>[];
  final link = RegExp(r'\[([^\]]+)\]\([^)]*\)');
  for (var line in md.split('\n')) {
    line = line.trim();
    if (line.startsWith('## ')) {
      out.add((line.substring(3).trim(), <String>[]));
    } else if (line.isNotEmpty && !line.startsWith('#') && out.isNotEmpty) {
      if (line.startsWith('- ')) line = line.substring(2);
      out.last.$2.add(line.replaceAllMapped(link, (m) => m[1]!).trim());
    }
  }
  return out;
}

void main() {
  setUp(() {
    usePlaceZone(_zone);
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('3: a late run', () {
    test('sun still for most of the run: "Nu nog aanzetten", with the share',
        () {
      // 35 minutes after the planned start; the sun stays until 17:00.
      final plan = _latePlan(sunUntil: 17, windowEnd: 13);
      final now = _at(14, 30);
      final view = runViews(plan, now).single;
      expect(view.over, isTrue, reason: 'too late for the whole window');
      final row = _row(plan, now);
      expect(row.action, PlanRowAction.over);
      expect(row.lateNowPct, isNotNull);
      expect(row.lateNowPct, greaterThanOrEqualTo(kLateNowMinPct));
      expect(row.status, RunStatus.now, reason: 'not the chip "Voorbij"');
      expect(row.button, isTrue);
      // Review 10 #7: a level in words, never a percentage.
      expect(S.nuNogZon(row.lateNowPct!), isNot(contains('%')));
    });

    // Review 10 #16 (R10B): over and not marked: "Voorbij" and the
    // sentence say it, no button as a third signal.
    test('review 10 #16: an over row that was not marked has no button', () {
      final plan = _latePlan(sunUntil: 14, windowEnd: 13);
      final row = _row(plan, _at(16));
      expect(row.status, RunStatus.over);
      expect(row.lateNowPct, isNull);
      expect(row.button, isFalse);
    });

    test('the sun is gone: still "Te laat", and no promise for tomorrow', () {
      final plan = _latePlan(sunUntil: 14, windowEnd: 13);
      final row = _row(plan, _at(15, 30));
      expect(row.action, PlanRowAction.over);
      expect(row.lateNowPct, isNull);
      expect(row.status, RunStatus.over);
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        // One sentence: the second ("Morgen een nieuw plan.") is gone.
        final text = s.momentVoorbij.trim();
        final ends = RegExp(r'[.。]').allMatches(text).length;
        expect(ends, 1, reason: '${l.name}: $text');
      }
      expect(S.momentVoorbij, isNot(contains('Morgen')));
    });
  });

  group('4: a grey day', () {
    // Read inside the tests: the town's zone is set in setUp.
    WeekOutlook week() => WeekOutlook(days: [
          _day(0, DayVerdict.weinigZon, 0.4, from: _at(12), to: _at(14)),
          _day(1, DayVerdict.zonnig, 3, from: _at(34), to: _at(38)),
          _day(2, DayVerdict.weinigZon, 0.3),
        ], floorKwh: 0.5);

    test('wait for tomorrow, and the least bad hours of today', () {
      final w = week();
      expect(w.lowSunAdvice(0, _at(8)).kind, LowSun.waitFor);
      expect(w.leastBadWindow(0, _at(8)), (_at(12), _at(14)));
    });

    test('not once those hours have passed, on Morgen, or off-grid', () {
      final w = week();
      expect(w.leastBadWindow(0, _at(15)), isNull);
      expect(w.leastBadWindow(1, _at(8)), isNull);
      expect(w.leastBadWindow(0, _at(8), offGrid: true), isNull);
    });
  });

  group('messages', () {
    DayPlan plan() => DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: _at(10),
          windowEndUtc: _at(17),
          maxSurplusKw: 3,
          runs: [
            PlannedRun(appliance: Appliance.washer, startUtc: _at(11)),
            PlannedRun(appliance: Appliance.dishwasher, startUtc: _at(12)),
          ],
        );

    test('every run has its hours, and the way to the plan stays', () {
      final now = _at(7, 30);
      final msg = buildMorningMessage(plan(), now)!;
      final body = morningBodyWithPlan(msg.body, plan(), now);
      final lines = body.split('\n');
      expect(msg.title, startsWith('Wasmachine: '));
      // GROUP-U (angles 202, 206): "Zet je hem later?" stands right under
      // the run it is about (the first), before the second run's line.
      expect(lines[1], S.meldingLaterKlaar(
          clockAt(runViews(plan(), now).first.readyUtc)));
      expect(lines[2], startsWith('Vaatwasser: '),
          reason: 'the hours of the second run too');
      expect(lines[2], contains(S.uren(runViews(plan(), now)[1].instr.delay!)));
      expect(lines.last, S.tikVoorPlan.trim());
      expect(S.tikVoorPlan.trim().allMatches(body).length, 1);
    });

    test('"Daarna minder zon." no longer takes "Tik voor je hele plan" away',
        () {
      final now = _at(7, 30);
      final msg = buildMorningMessage(plan(), now, greyAfter: true)!;
      expect(msg.body, endsWith(S.grijsNa));
      final body = morningBodyWithPlan(msg.body, plan(), now);
      expect(body, contains(S.grijsNa.trim()));
      expect(body.split('\n').last, S.tikVoorPlan.trim());
    });

    test('one run: no second line, no "Tik voor je hele plan"', () {
      final one = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: _at(10),
          windowEndUtc: _at(17),
          maxSurplusKw: 3,
          runs: [PlannedRun(appliance: Appliance.washer, startUtc: _at(11))]);
      final now = _at(7, 30);
      final msg = buildMorningMessage(one, now)!;
      // A timer in hours: only what to do when it is read later.
      expect(morningBodyWithPlan(msg.body, one, now),
          '${msg.body}\n${S.meldingLaterKlaar(clockAt(runViews(one, now).first.readyUtc))}');
    });
  });

  test('pairing: who marked a run, when it was not this phone', () {
    final log = SunLog(['2027-06-15|wasmachine'], null, null, null, {
      'slot-a': ['2027-06-15|vaatwasser', '2027-06-15|wasmachine'],
    });
    expect(log.mateOf(_d, 'wasmachine'), isNull, reason: 'our own tap too');
    expect(log.mateOf(_d, 'vaatwasser'), 'slot-a');
    expect(log.mateOf(_d, 'wasdroger'), isNull);
  });

  test('a postcode is recognised, a town is not', () {
    for (final t in ['3701', '3701 AB', ' 10115', '1234ab']) {
      expect(looksLikePostcode(t), isTrue, reason: t);
    }
    for (final t in ['Zeist', "'s-Hertogenbosch", 'SW1A', '']) {
      expect(looksLikePostcode(t), isFalse, reason: t);
    }
  });

  group('8: frequently asked questions', () {
    test('the app shows the questions of the help pages (internal notes)', () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      for (final (code, list) in [
        ('nl', faqNl),
        ('en', faqEn),
        ('de', faqDe)
      ]) {
        final md = File('../docs/hulp/vragen-$code.md').readAsStringSync();
        final want = _parse(md);
        expect(list.length, want.length, reason: code);
        for (var i = 0; i < want.length; i++) {
          expect(list[i].$1, want[i].$1, reason: code);
          expect(list[i].$2, want[i].$2,
              reason: '$code: run tool/faq_gen.py --write');
        }
        expect(list.length, greaterThanOrEqualTo(10));
        for (final (q, a) in list) {
          expect(q, isNotEmpty);
          expect(a, isNotEmpty, reason: q);
          expect(a.join(' '), isNot(contains('@')));
          expect(a.join(' '), isNot(contains('](')), reason: 'no link syntax');
        }
      }
    });

    test('every language reads its own list (A-43 T5)', () {
      expect(faqFor(AppLanguage.nl), same(faqNl));
      expect(faqFor(AppLanguage.de), same(faqDe));
      expect(faqFor(AppLanguage.fr), same(faqFr));
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        // The note "these answers are in English" is for a language
        // without its own list; there is none now.
        expect(faqInEnglish(l), isFalse, reason: l.name);
        expect(s.faqTitel, isNotEmpty);
      }
    });

    test('the path to the message form is the real one', () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.geldTerugAndroid, contains(s.grpHulp), reason: l.name);
        expect(s.verhuisUitleg, contains(s.herstelKnop), reason: l.name);
      }
      final nl = File('../docs/hulp/vragen-nl.md').readAsStringSync();
      expect(nl, isNot(contains('Instellingen → Vragen en hulp')));
      // Owner, 28 Nov 2026: help is a group of its own.
      expect(nl, contains('Instellingen → Hulp en info → Vragen en hulp'));
    });
  });

  test('7: one purchase per phone, no sharing wording, in every language',
      () {
    // Review 15 A5: the purchase belongs to the account of this platform.
    expect(S.koopAccountGoogle, startsWith('Een aankoop hoort bij je Google-account'));
    expect(S.koopAccountApple, contains('Een huisgenoot met een eigen account koopt zelf'));
    for (final w in ['Delen met gezin', 'tot 5 telefoons', 'Family Sharing']) {
      expect(File('lib/l10n/strings_nl.dart').readAsStringSync(),
          isNot(contains(w)));
      expect(File('lib/l10n/strings_en.dart').readAsStringSync(),
          isNot(contains(w)));
    }
    final en = Strings.of(AppLanguage.en);
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.koopAccountApple.trim(), isNotEmpty);
      if (l != AppLanguage.en) {
        expect(s.koopAccountApple, isNot(en.koopAccountApple), reason: l.name);
      }
    }
  });

  test('the new texts are there in all languages, and translated', () {
    final en = Strings.of(AppLanguage.en);
    List<String> all(Strings s) => [
          s.eersteWeekSaldeert('X', 2027),
          s.tariefTerugSaldeert(2027),
          s.gebruiktKwh('0,7'),
          s.extraTijdstipKwh('0,27 kWh'),
          s.waaromGebruikt('0,70 kWh'),
          s.nuNogZon(60),
          s.faqNietErbij,
          s.aannameThuis,
          s.kloptNietPad('X', 'Y'),
          s.perWeekAanname,
          s.perWeekUitleg,
          s.tijdAanpassen,
          s.anderMoment,
          s.anderMomentUitleg,
          s.dagMeesteZon('12:00–14:00'),
          s.dagPlanKomt,
          s.zonKaartWaarom,
          s.plaatsGeenPostcode,
          s.dakPlatUitleg,
          s.eenHuisgenoot,
          s.terugOpDieTelefoon,
          s.zelfInvullen,
          s.proefAppleVraagt,
          s.proefStartIosLater(21),
          s.contractUurGeen,
        ];
    final base = all(en);
    for (final l in AppLanguage.values) {
      final texts = all(Strings.of(l));
      for (var i = 0; i < texts.length; i++) {
        expect(texts[i].trim(), isNotEmpty, reason: '${l.name} $i');
        if (l != AppLanguage.en) {
          expect(texts[i], isNot(base[i]), reason: '${l.name} $i');
        }
      }
      // The widget names the start for a "start over" timer.
      expect(Strings.of(l).widgetStart('09:30'), contains('09:30'));
      expect(Strings.of(l).widgetStart('09:30'),
          isNot(Strings.of(l).widgetKlaar('09:30')),
          reason: l.name);
    }
    // 1: netting comes first; 6: the trial's cap in one sentence.
    expect(S.eersteWeekSaldeert('Ongeveer € 10–70 per jaar', 2027),
        startsWith('Je saldeert nog tot 2027'));
    // "Je zei" is gone where the app only assumes.
    expect(S.aannameThuis, isNot(contains('Je zei')));
  });

  testWidgets('the FAQ screen: questions that open, and the way to a message',
      (t) async {
    await t.pumpWidget(const MaterialApp(home: FaqScreen()));
    expect(find.text(S.faqTitel), findsOneWidget);
    expect(find.byKey(const ValueKey('faq_engels')), findsNothing);
    final first = faqNl.first;
    expect(find.text(first.$1), findsOneWidget);
    expect(find.text(first.$2.first), findsNothing);
    await t.tap(find.text(first.$1));
    await t.pumpAndSettle();
    expect(find.text(first.$2.first), findsOneWidget);
    // The list's own scrollable (the search field has one too).
    await t.scrollUntilVisible(
        find.byKey(const ValueKey('faq_bericht')), 400,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(S.faqNietErbij), findsOneWidget);
  });

  testWidgets('the FAQ search keeps the matching questions (14 Dec 2026)',
      (t) async {
    await t.pumpWidget(const MaterialApp(home: FaqScreen()));
    final first = faqNl.first.$1;
    // A word of the first question, in other letters' case.
    final word = first.split(' ').firstWhere((w) => w.length > 4);
    await t.enterText(
        find.byKey(const ValueKey('faq_zoek')), word.toUpperCase());
    await t.pump();
    expect(find.text(first), findsOneWidget);
    expect(find.byKey(const ValueKey('faq_niet_gevonden')), findsNothing);
    await t.enterText(find.byKey(const ValueKey('faq_zoek')), 'qqxzzq');
    await t.pump();
    expect(find.text(first), findsNothing);
    expect(find.byKey(const ValueKey('faq_niet_gevonden')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('faq_zoek_wis')));
    await t.pump();
    expect(find.text(first), findsOneWidget);
    expect(faqMatches('Wat doet de app?', 'app  WAT'), isTrue);
    expect(faqMatches('Wat doet de app?', 'app hond'), isFalse);
  });

  testWidgets('French reads its own list, without the English note (A-43 T5)',
      (t) async {
    useLanguage(AppLanguage.fr);
    addTearDown(() => useLanguage(AppLanguage.nl));
    await t.pumpWidget(const MaterialApp(home: FaqScreen()));
    expect(find.byKey(const ValueKey('faq_engels')), findsNothing);
    expect(find.text(faqFr.first.$1), findsOneWidget);
    expect(find.text(faqEn.first.$1), findsNothing);
  });

  testWidgets('the place picker: a postcode gets its own line, the hint once',
      (t) async {
    // u2data: villages known (none), so no read is pending (a pending
    // read shows a bar instead of 'not found').
    debugSetVillages({'BE': const []});
    addTearDown(() => debugSetVillages(const {}));
    await t.pumpWidget(MaterialApp(
        home: Scaffold(
            body: SingleChildScrollView(
                child: PlacePicker(
                    country: Country.be,
                    selected: null,
                    privacyLine: false,
                    notFound: const Text('niet gevonden',
                        key: ValueKey('plaats_niet_gevonden')),
                    help: const Text('hint', key: ValueKey('plaats_hulp')),
                    onSelected: (_) {})))));
    // Nothing typed: the standing hint.
    expect(find.byKey(const ValueKey('plaats_hulp')), findsOneWidget);
    // DORP: Belgium (in the Netherlands a postcode now finds its place,
    // test/places_villages_test.dart).
    await t.enterText(find.byType(TextField), '1000');
    await t.pump();
    expect(find.text(S.plaatsGeenPostcode), findsOneWidget);
    expect(find.byKey(const ValueKey('plaats_hulp')), findsNothing);
    expect(find.byKey(const ValueKey('plaats_niet_gevonden')), findsNothing);
    await t.enterText(find.byType(TextField), 'Zeist');
    await t.pump();
    expect(find.byKey(const ValueKey('plaats_niet_gevonden')), findsOneWidget);
    expect(find.byKey(const ValueKey('plaats_hulp')), findsNothing,
        reason: 'the same advice never twice');
    await t.enterText(find.byType(TextField), 'Gen');
    await t.pump();
    expect(find.text('Gent'), findsOneWidget);
    expect(find.byKey(const ValueKey('plaats_hulp')), findsOneWidget);
  });
}
