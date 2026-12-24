// Open findings (30 Nov 2026): the points of honderd perspectieven that
// were still "open" in verwerking-stap4.md and were built in this round.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/tariff.dart' show HourBlock;
import 'package:sunmoment/data/auto_backup.dart' show autoBackupToDelete;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/net_log.dart' show contentValidator;
import 'package:sunmoment/data/places.dart' show listedOtherNames;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/assumptions_screen.dart' show assumptionRows;
import 'package:sunmoment/ui/contract_fields.dart' show ownBlockMinutes;
import 'package:sunmoment/ui/rules_screen.dart' show RuleKind, rulesFor;
import 'package:sunmoment/ui/today/off_grid_card.dart' show OffGridCard;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/sun_gain.dart';

import 'off_grid_model_test.dart' as ogm;

/// Hourly steps on 10 June 2026 (Amsterdam) with [kw] AC from 08 to 18.
SunPower _sun(DateTime day, {double kw = 2.0}) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    ac.add(h >= 8 && h < 18 ? kw : 0);
  }
  return SunPower(steps, ac, baseLoadKw(someoneHome: true));
}

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() => usePlaceZone(null));

  group('end-time timer', () {
    final washer = Appliance.washer
        .copyWith(timerKind: TimerKind.endTime, noTimerReach: true);

    test('P055-4: a tie of exactly 15 minutes rounds the end later', () {
      // A program of 1 h 45: planned end 11:45 from a start at 10:00.
      final a = washer.copyWith(programDuration: const Duration(minutes: 105));
      final run = PlannedRun(
          appliance: a, startUtc: placeToUtc(DateTime(2026, 6, 10, 10)));
      final i = timerInstruction(run, placeToUtc(DateTime(2026, 6, 10, 7)));
      expect(placeFields(i.atUtc!).hour, 12);
      expect(placeFields(i.atUtc!).minute, 0);
    });

    test('P054-4: the start shown is the rounded end minus the program',
        () {
      final a = washer.copyWith(programDuration: const Duration(minutes: 105));
      // Planned 10:20-12:05: the end rounds to 12:00, so it starts 10:15.
      final run = PlannedRun(
          appliance: a,
          startUtc: placeToUtc(DateTime(2026, 6, 10, 10, 20)));
      final now = placeToUtc(DateTime(2026, 6, 10, 7));
      final v = runView(LateRun(run, over: false), now);
      expect(v.instr.kind, TimerKind.endTime);
      final end = placeFields(v.instr.atUtc!);
      expect((end.hour, end.minute), (12, 0));
      final start = placeFields(v.shownStartUtc);
      expect((start.hour, start.minute), (10, 15));
    });

    test('P039-0: the old-clock hint stays in the week after the change',
        () {
      // Sunday 29 March 2026, 02:00 -> 03:00; the morning after.
      final run = PlannedRun(
          appliance: washer,
          startUtc: placeToUtc(DateTime(2026, 3, 30, 12)));
      final i = timerInstruction(run, placeToUtc(DateTime(2026, 3, 30, 9)));
      expect(i.clockShift, const Duration(hours: 1));
      // Sunday 25 October 2026, 03:00 -> 02:00.
      final autumn = timerInstruction(
          PlannedRun(
              appliance: washer,
              startUtc: placeToUtc(DateTime(2026, 10, 25, 12))),
          placeToUtc(DateTime(2026, 10, 25, 9)));
      expect(autumn.clockShift, const Duration(hours: -1));
      // A month later: no hint.
      final later = timerInstruction(
          PlannedRun(
              appliance: washer,
              startUtc: placeToUtc(DateTime(2026, 11, 25, 12))),
          placeToUtc(DateTime(2026, 11, 25, 9)));
      expect(later.clockChangeBefore, isFalse);
    });
  });

  test('P053-5: the ordinary moment averages the capped shares', () {
    final day = DateTime(2026, 6, 10);
    final sun = _sun(day, kw: 4.0);
    final a = Appliance.washer;
    const cap = 0.3;
    final g = SunGain(sun, day, [a], caps: {a.id: cap});
    var sum = 0.0;
    var n = 0;
    for (var t = placeToUtc(DateTime(2026, 6, 10, 7));
        t.isBefore(placeToUtc(DateTime(2026, 6, 10, 22)));
        t = t.add(const Duration(minutes: 15))) {
      sum += min(sunShareAt(a, t, sun), cap);
      n++;
    }
    expect(g.ordinaryShare(a), closeTo(sum / n, 1e-9));
    // So a sunny start still gets more than an ordinary one.
    expect(g.shareAt(a, placeToUtc(DateTime(2026, 6, 10, 11))),
        greaterThan(g.ordinaryShare(a)));
  });

  group('off-grid', () {
    test('a generator run on a day the sun fills the battery: idle', () {
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 4);
      final g = og
          .withGenerator(ogm.day(1), const GeneratorRun(3, 2),
              today: ogm.day(0), atUtc: ogm.at(0, 20))
          .withLevel(90, ogm.at(1, 7));
      final o = offGridOutlook(g, [ogm.sunDay(1, 30)],
          nowUtc: ogm.at(1, 7, 30), kwhOf: ogm.kwhOf);
      expect(o.days[0].generatorKwh, lessThan(0.05));
      expect(o.days[0].generatorIdle, isTrue);
      // A grey day: the run counts, so it is not idle.
      final grey = offGridOutlook(g, [ogm.sunDay(1, 0.5)],
          nowUtc: ogm.at(1, 7, 30), kwhOf: ogm.kwhOf);
      expect(grey.days[0].generatorKwh, greaterThan(1));
      expect(grey.days[0].generatorIdle, isFalse);
    });

    testWidgets('the card says the generator changes nothing today',
        (t) async {
      const og = OffGrid(batteryKwh: 10, baseKwhPerDay: 4);
      final g = og
          .withGenerator(ogm.day(1), const GeneratorRun(3, 2),
              today: ogm.day(0), atUtc: ogm.at(0, 20))
          .withLevel(90, ogm.at(1, 7));
      final o = offGridOutlook(g, [ogm.sunDay(1, 30)],
          nowUtc: ogm.at(1, 7, 30), kwhOf: ogm.kwhOf);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: OffGridCard(
                  outlook: o, tab: 0, onLevel: () {}, placeName: 'Hoorn'))));
      expect(find.byKey(const ValueKey('offgrid_generator_niet_nodig')),
          findsOneWidget);
      expect(find.text(S.ogGeneratorNietNodig(isToday: true)), findsOneWidget);
      expect(find.byKey(const ValueKey('offgrid_generator_regel')),
          findsNothing);
    });
  });

  test('P044-7: a backup dated after the new one is stale', () {
    // The misdated file takes no keep place: the two real ones stay.
    final del = autoBackupToDelete([
      'sunmoment-backup-2027-05-01.json',
      'sunmoment-backup-2026-11-20.json',
      'sunmoment-backup-2026-11-24.json',
    ], written: 'sunmoment-backup-2026-12-01.json');
    expect(del, ['sunmoment-backup-2026-11-20.json']);
    // Of several misdated files only the newest stays.
    expect(
        autoBackupToDelete([
          'sunmoment-backup-2027-05-01.json',
          'sunmoment-backup-2027-05-08.json',
        ], written: 'sunmoment-backup-2026-12-01.json'),
        ['sunmoment-backup-2027-05-01.json']);
  });

  test('P032-3: only a validator-like ETag is sent back', () {
    expect(contentValidator('"v1"'), '"v1"');
    expect(contentValidator('W/"5f3c-1a2b"'), 'W/"5f3c-1a2b"');
    expect(contentValidator(null), isNull);
    expect(contentValidator('"${'a' * 60}"'), isNull);
    expect(contentValidator('"a b"'), isNull);
    expect(contentValidator('id=123'), isNull);
  });

  test('P002-1: a guessed panel count lasts until the count changes', () {
    final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
      ..panels = 10
      ..guessedPanels = 10;
    expect(s.panelsGuessed, isTrue);
    expect(assumptionRows(s).any((r) => r.text == S.aannamePanelenGeschat),
        isTrue);
    final back = Settings.fromJson(s.toJson());
    expect(back.panelsGuessed, isTrue);
    s.panels = 12;
    expect(s.panelsGuessed, isFalse);
  });

  test('P022-2: the minutes of the typed blocks', () {
    expect(ownBlockMinutes(const [HourBlock(23 * 60, 7 * 60)]), 480);
    expect(
        ownBlockMinutes(const [
          HourBlock(2 * 60, 7 * 60),
          HourBlock(13 * 60, 16 * 60),
        ]),
        480);
    expect(ownBlockMinutes(const [HourBlock(23 * 60, 5 * 60)]), 360);
  });

  test('P059-3: no savings rule with the old scheme', () {
    final s = Settings(
        country: Country.be,
        placeName: 'Namur',
        lat: 50.47,
        lon: 4.87);
    final all = rulesFor(s.rulePlaces, s.tariffPlace);
    final old = rulesFor(s.rulePlaces, s.tariffPlace, legacyNetting: true);
    expect(old.where((e) => e.kind == RuleKind.savings), isEmpty);
    expect(old.length, all.where((e) => e.kind != RuleKind.savings).length);
  });

  test('P024-6: Swiss towns in the other national languages', () {
    expect(listedOtherNames['Fribourg'], contains('Freiburg im Üechtland'));
    expect(listedOtherNames['Zürich'], contains('Zurigo'));
    expect(listedOtherNames['Neuchâtel'], contains('Neuenburg'));
  });

  test('new texts exist in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final t in [
        s.ogGeneratorNietNodig(isToday: true),
        s.ogWeerVoor('X'),
        s.panelenMeerDan(30, 'A → B'),
        s.totaalBeurten(3),
        s.timerAndersUitleg('Y'),
        s.kaartSluitenVan('Z'),
      ]) {
        expect(t.trim(), isNotEmpty, reason: '$l');
      }
      expect(s.ogWeerVoor('X'), contains('X'), reason: '$l');
      expect(s.kaartSluitenVan('Z'), contains('Z'), reason: '$l');
      expect(s.panelenMeerDan(30, 'A → B'), contains('A → B'), reason: '$l');
    }
  });
}
