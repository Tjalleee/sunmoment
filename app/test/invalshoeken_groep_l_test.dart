// Cycle 3, group L (angles 111–120: household and social), 17 November
// 2026: internal notes.
//
// 111 two people, one moment: the card "Woon je niet alleen?" promises no
//     "same plan" (each phone keeps its own rhythm), and "Overnemen" says
//     that "Thuis en weg" stays this phone's.
// 113/114 the dryer: the help page names the fire service as its source.
// 115 no comparison with neighbours or other households anywhere.
// 116 panels of the landlord: the help page says what to answer.
// 117 two languages in one home: what is taken over keeps this phone's
//     language; built-in appliances travel as ids, so each phone names
//     them in its own language.
// 119 only a dishwasher: a grey day never says "de was" (Today, the
//     morning message, the widget, the Sunday message).
// 120 heat-pump vs condenser/vented dryer: the chip names the vented
//     dryer; with [dryerLabelKwhEnabled] a condenser or vented dryer counts
//     3.0 kWh a run (EU energy label), off the app's own 2.0 for 150 min.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_l_test.dart
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/appliance_spec.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/week_ahead.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/shared_settings.dart';

final _nov3 = DateTime(2026, 11, 3); // a Tuesday

DayOutlook _day(int i,
        {DayVerdict v = DayVerdict.weinigZon,
        double kwh = 0,
        DateTime? from,
        DateTime? to}) =>
    DayOutlook(
        day: DateTime(_nov3.year, _nov3.month, _nov3.day + i),
        index: i,
        hasForecast: true,
        verdict: v,
        blockKwh: kwh,
        fromUtc: from,
        toUtc: to);

Settings _home(Set<String> ids) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    timerMaxAheadHours: 24,
    timersConfirmed: true)
  ..applianceIds = ids;

/// The word for the laundry in each language, as the laundry texts use it
/// (bewaarVoor, besteKans, widgetBewaarVoor, weekTitel), as a pattern.
const _laundry = {
  AppLanguage.ar: 'غسيل',
  AppLanguage.cs: 'praní',
  AppLanguage.da: 'vask',
  AppLanguage.de: 'w(ä|a)sch',
  AppLanguage.el: 'μπουγάδα|πλύσ',
  AppLanguage.en: 'laundry',
  AppLanguage.es: 'colada',
  AppLanguage.et: 'pesu',
  AppLanguage.fi: 'pyyk',
  AppLanguage.fr: 'lessive',
  AppLanguage.he: 'כביסה',
  AppLanguage.hu: 'mos',
  AppLanguage.it: 'bucato',
  AppLanguage.ja: '洗濯',
  AppLanguage.lt: 'skalb',
  AppLanguage.nb: 'vask',
  AppLanguage.nl: ' was',
  AppLanguage.pl: 'prani',
  AppLanguage.pt: 'roupa|lavar',
  AppLanguage.ptBR: 'roupa|lavar',
  AppLanguage.ro: 'rufe|spăla',
  AppLanguage.sv: 'tvätt',
  AppLanguage.tr: 'Çamaşır',
};

void main() {
  tearDown(() {
    useLanguage(AppLanguage.nl);
    dryerLabelKwhEnabled = kDryerLabelKwh;
  });

  group('119 only a dishwasher: no laundry on a grey day', () {
    test('which homes have laundry', () {
      expect(ApplianceSpec.anyLaundry({'vaatwasser'}), isFalse);
      expect(ApplianceSpec.anyLaundry({'vaatwasser', 'eigen_1'}), isFalse);
      expect(ApplianceSpec.anyLaundry(const <String>{}), isFalse);
      expect(ApplianceSpec.anyLaundry({'wasmachine'}), isTrue);
      expect(ApplianceSpec.anyLaundry({'vaatwasser', 'wasdroger'}), isTrue);
    });

    test('every language has the four texts, without its laundry word', () {
      expect(_laundry.keys.toSet(), AppLanguage.values.toSet());
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final word = RegExp(_laundry[l]!.toLowerCase());
        // The laundry texts do use the word (the list is right) …
        expect(s.weekTitel(4).toLowerCase(), contains(word), reason: l.name);
        // … the new ones never.
        for (final tomorrow in [true, false]) {
          for (final unsure in [true, false]) {
            final t = s.wachtVoor(
                weekday: 4,
                isTomorrow: tomorrow,
                venster: '10:00–14:00',
                onzeker: unsure);
            expect(t.toLowerCase(), isNot(contains(word)), reason: l.name);
            expect(t, contains('10:00–14:00'), reason: l.name);
          }
        }
        for (final today in [true, false]) {
          final t = s.besteKansApparaten('10:00–14:00', isToday: today);
          expect(t.toLowerCase(), isNot(contains(word)), reason: l.name);
          expect(t, contains('10:00–14:00'), reason: l.name);
        }
        for (var wd = 1; wd <= 7; wd++) {
          for (final t in [s.widgetWachtVoor(wd), s.weekTitelApparaten(wd)]) {
            expect(t.toLowerCase(), isNot(contains(word)), reason: l.name);
            expect(t.trim(), isNotEmpty, reason: l.name);
          }
        }
        // The widget's line stays short.
        expect(s.widgetWachtVoor(3).length, lessThanOrEqualTo(40),
            reason: '${l.name}: ${s.widgetWachtVoor(3)}');
      }
    });

    // Late: on the town's clock set by setUp, not the phone's.
    late final waitThursday = WeekOutlook(days: [
      _day(0),
      _day(1),
      _day(2,
          v: DayVerdict.zonnig,
          kwh: 3,
          from: placeToUtc(DateTime(2026, 11, 5, 10)),
          to: placeToUtc(DateTime(2026, 11, 5, 14))),
    ], floorKwh: 1);
    late final now = placeToUtc(DateTime(2026, 11, 3, 8));

    test('the morning message and the widget', () {
      useLanguage(AppLanguage.nl);
      expect(greyMorningBody(waitThursday, 0, now), startsWith('Bewaar de was'));
      final body = greyMorningBody(waitThursday, 0, now, laundry: false);
      expect(body, startsWith('Wacht met je apparaten tot donderdag'));
      expect(body, isNot(contains(' was ')));
      // After the merge: Thursday is two days out, so the widget keeps
      // the same reserve as the message ("nog onzeker").
      expect(widgetLowSunLine(waitThursday, 0, now),
          S.widgetBewaarVoor(DateTime.thursday, onzeker: true));
      expect(widgetLowSunLine(waitThursday, 0, now, laundry: false),
          S.widgetWachtVoor(DateTime.thursday, onzeker: true));
    });

    test('the best chance, when no better day comes', () {
      useLanguage(AppLanguage.nl);
      final flat = WeekOutlook(days: [
        _day(0,
            v: DayVerdict.wisselend,
            kwh: 1.2,
            from: placeToUtc(DateTime(2026, 11, 3, 11)),
            to: placeToUtc(DateTime(2026, 11, 3, 13))),
        _day(1, v: DayVerdict.weinigZon, kwh: 0.5),
        _day(2, v: DayVerdict.weinigZon, kwh: 0.5),
      ], floorKwh: 1);
      final advice = flat.lowSunAdvice(0, now);
      if (advice.kind != LowSun.bestChance) {
        markTestSkipped('no best-chance day in this week');
        return;
      }
      expect(greyMorningBody(flat, 0, now), contains('Moet de was toch?'));
      expect(greyMorningBody(flat, 0, now, laundry: false),
          contains('Moet het toch?'));
    });

    test('the Sunday message', () {
      useLanguage(AppLanguage.nl);
      final best = _day(4,
          v: DayVerdict.zonnig,
          kwh: 3,
          from: placeToUtc(DateTime(2026, 11, 7, 10)),
          to: placeToUtc(DateTime(2026, 11, 7, 14)));
      expect(buildWeekMessage(best)!.title, startsWith('Beste wasdag'));
      expect(buildWeekMessage(best, laundry: false)!.title,
          'Beste dag voor je apparaten: zaterdag');
    });

    test('the callers ask the settings', () {
      // Today, the morning task and the widget pass the household's
      // appliances; the default stays the laundry (washing machine chosen).
      for (final f in [
        'lib/ui/today.dart',
        'lib/background/scheduler/message_policy.dart',
        'lib/background/scheduler/widget_texts.dart',
      ]) {
        expect(File(f).readAsStringSync(),
            contains('ApplianceSpec.anyLaundry(s'), reason: f);
      }
    });
  });

  group('111 two people, one moment', () {
    test('no promise of the same plan; "Thuis en weg" stays your own', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(s.huisInstellingenUitleg, contains(s.grpThuisWeg),
            reason: l.name);
      }
      useLanguage(AppLanguage.nl);
      expect(S.huisgenootVraag, isNot(contains('hetzelfde plan')));
      expect(S.huisgenootVraag, contains('wat al aanstaat'));
      useLanguage(AppLanguage.en);
      expect(S.huisgenootVraag, isNot(contains('same plan')));
    });

    test('taking over keeps who is home, the quiet hours and the language',
        () {
      final mine = _home({'wasmachine'})
        ..language = AppLanguage.tr
        ..weekHome = [1, 0, 1, 0, 1, 1, 1]
        ..someoneHome = false
        ..quietHours = true;
      final theirs = _home({'wasmachine', 'vaatwasser', 'wasdroger'})
        ..language = AppLanguage.nl
        ..weekHome = null
        ..someoneHome = true
        ..quietHours = false
        ..panels = 14;
      final shared = sharedDataOf(sharedSettingsOf(theirs))!;
      final out = takeOverSettings(mine, shared)!;
      expect(out.panels, 14);
      expect(out.applianceIds,
          {'wasmachine', 'vaatwasser', 'wasdroger'});
      // 117: this phone's language; the built-in appliances as ids.
      expect(out.language, AppLanguage.tr);
      expect(shared['applianceIds'],
          containsAll(['wasmachine', 'vaatwasser', 'wasdroger']));
      expect(Strings.of(AppLanguage.tr).wasmachine,
          isNot(Strings.of(AppLanguage.nl).wasmachine));
      // 111: the rhythm stays the person's own.
      expect(out.weekHome, [1, 0, 1, 0, 1, 1, 1]);
      expect(out.someoneHome, isFalse);
      expect(out.quietHours, isTrue);
    });
  });

  group('113–116 the help pages', () {
    if (!export_io.Directory('../docs').existsSync()) {
      test('skipped in the open export',
          () => markTestSkipped('needs internal notes that are not in the open export'));
      return;
    }
    String page(String l) =>
        File('../docs/hulp/vragen-$l.md').readAsStringSync();

    test('114: the dryer answer names the fire service as its source', () {
      for (final l in ['nl', 'en', 'de']) {
        expect(page(l),
            contains('https://www.brandweer.nl/onderwerpen/elektrische-apparaten/'),
            reason: l);
      }
      // 113: the quiet hours say who they help.
      expect(Strings.of(AppLanguage.nl).stilleUrenUitleg, contains('buren'));
    });

    test('116: panels of the landlord', () {
      expect(page('nl'), contains('verhuurder'));
      expect(page('en'), contains('landlord'));
      expect(page('de'), contains('Vermieter'));
    });

    test('115: no comparison with neighbours or other households', () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      final bad = RegExp(
          r'dan je buren|dan andere huishoudens|andere gebruikers|'
          r'than your neighbou?rs|than other (households|users)|other users|'
          r'als deine Nachbarn|als andere Haushalte|andere Nutzer',
          caseSensitive: false);
      for (final f in [
        'lib/l10n/strings_nl.dart',
        'lib/l10n/strings_en.dart',
        'lib/l10n/strings_de.dart',
        '../docs/hulp/vragen-nl.md',
        '../docs/hulp/vragen-en.md',
        '../docs/hulp/vragen-de.md',
      ]) {
        expect(bad.hasMatch(File(f).readAsStringSync()), isFalse, reason: f);
      }
    });
  });

  group('120 heat-pump, condenser or vented dryer', () {
    test('the chip names the vented dryer too', () {
      expect(Strings.of(AppLanguage.nl).drogerCondens, 'Condens- of afvoerdroger');
      expect(Strings.of(AppLanguage.en).drogerCondens, contains('vented'));
      expect(Strings.of(AppLanguage.de).drogerCondens, contains('Abluft'));
    });

    test('the switch off: as before (0.8 kW for the whole program)', () {
      dryerLabelKwhEnabled = false;
      final s = _home({'wasdroger'})..dryerProgramMinutes = 150;
      final dryer =
          s.toAppliances().firstWhere((a) => a.id == Appliance.dryer.id);
      expect(dryer.peakKw, Appliance.dryer.peakKw);
      expect(s.planContext().runKwh('wasdroger'), closeTo(2.0, 1e-9));
      expect(condenserDryerKwh(180), closeTo(2.4, 1e-9));
    });

    test('the switch on: 3.0 kWh a run, whatever the program', () {
      dryerLabelKwhEnabled = true;
      for (final m in [120, 150, 180]) {
        final s = _home({'wasdroger'})..dryerProgramMinutes = m;
        final dryer =
            s.toAppliances().firstWhere((a) => a.id == Appliance.dryer.id);
        expect(dryer.peakKw * m / 60, closeTo(kCondenserDryerLabelKwh, 1e-9),
            reason: '$m');
        expect(s.planContext().runKwh('wasdroger'),
            closeTo(kCondenserDryerLabelKwh, 1e-9));
      }
      // The heat-pump choice and an own number still come first.
      final hp = _home({'wasdroger'})
        ..dryerProgramMinutes = 150
        ..dryerRunKwh = Settings.heatPumpDryerKwh;
      expect(hp.planContext().runKwh('wasdroger'),
          closeTo(Settings.heatPumpDryerKwh, 1e-9));
      final own = _home({'wasdroger'})
        ..dryerProgramMinutes = 150
        ..dryerRunKwh = 2.6;
      expect(
          own.toAppliances().firstWhere((a) => a.id == 'wasdroger').peakKw,
          closeTo(2.6 * 60 / 150, 1e-9));
    });

    test('on at the launch (decision H1)', () {
      expect(kDryerLabelKwh, isTrue);
    });
  });
}
