// Group H (cycle 3, angles 71–80: language and meaning,
// internal notes): what a screen reader
// says, numbers and symbols, the lock-screen line, Japanese full stops,
// gender-neutral Hebrew, one concept = one word, and the store text
// against the app.
import 'dart:io';
import 'dart:io' as export_io;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/day_cards.dart';
import 'package:sunmoment/ui/today/today_model.dart';

/// A clear June day: 4 kW from 10:00 to 16:00, 1 kW around it.
DayPlan _sunny(List<Appliance> apps) {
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

/// Where the number of [t] starts (-1: none). Arabic says two hours as a
/// word ("ساعتين", the dual): that is the number there.
int _firstDigit(String t) => t.indexOf(RegExp(r'\d|ساع'));

/// A collapsed notification on a phone of 360 dp shows about this many
/// characters of its title (angle 79).
const _lockScreen = 40;

void main() {
  setUp(() => usePlaceZone('Europe/Amsterdam'));
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  group('71 read aloud: a time range in words', () {
    test('every language says "from … to …" without the dash', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final t = S.tijdVanTot('10:00', '16:00');
        expect(t, contains('10:00'), reason: l.name);
        expect(t, contains('16:00'), reason: l.name);
        expect(t, isNot(contains(RegExp('[–—-]'))), reason: '${l.name}: $t');
        // The start is said first, as the reader hears it.
        expect(t.indexOf('10:00'), lessThan(t.indexOf('16:00')),
            reason: l.name);
      }
    });

    for (final l in [AppLanguage.nl, AppLanguage.en, AppLanguage.ar]) {
      testWidgets('the day card\'s big window is read as words (${l.name})',
          (t) async {
        useLanguage(l);
        final from = placeToUtc(DateTime(2026, 6, 16, 10));
        final to = placeToUtc(DateTime(2026, 6, 16, 16));
        final plan = DayPlan(
            verdict: DayVerdict.zonnig,
            windowStartUtc: from,
            windowEndUtc: to,
            maxSurplusKw: 3,
            runs: const []);
        await t.pumpWidget(MaterialApp(
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: const [Locale('nl'), Locale('en'), Locale('ar')],
            locale: Locale(l.name),
            home: Scaffold(
                body: SingleChildScrollView(
                    child: DayHero(
                        data: DayData(
                            DateTime(2026, 6, 16),
                            const [],
                            const [],
                            plan,
                            null))))));
        final handle = t.ensureSemantics();
        final node = t.getSemantics(find.byKey(const ValueKey('hero_window')));
        expect(node.label, S.tijdVanTot(clockAt(from), clockAt(to)));
        expect(node.label, isNot(contains('–')));
        handle.dispose();
      });
    }
  });

  group('74 numbers and symbols', () {
    test('the preview of less export says it in words, not "≈ −"', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final t = S.voorproefMinder(3, '120');
        expect(t, isNot(contains('≈')), reason: l.name);
        expect(t, isNot(contains('−')), reason: l.name);
        // The approximation as every other number in this language.
        expect(t, contains(S.approxKwh('120')), reason: '${l.name}: $t');
      }
    });
  });

  group('79 the lock screen: the number within the first 40 characters', () {
    // Late: on the town's clock set by setUp, not the phone's.
    late final morning = placeToUtc(DateTime(2026, 6, 16, 7, 30));
    late final evening = placeToUtc(DateTime(2026, 6, 15, 20));
    for (final l in AppLanguage.values) {
      test(l.name, () {
        useLanguage(l);
        for (final a in [
          Appliance.washer,
          Appliance.dishwasher,
          Appliance.dryer
        ]) {
          final plan = _sunny([a]);
          final m = buildMorningMessage(plan, morning)!;
          expect(_firstDigit(m.title), inInclusiveRange(0, _lockScreen - 1),
              reason: 'morning ${a.id}: ${m.title}');
          final e = buildEveningMessage(plan, evening);
          if (e != null) {
            expect(_firstDigit(e.title), inInclusiveRange(0, _lockScreen - 1),
                reason: 'evening ${a.id}: ${e.title}');
          }
        }
        // The Sunday message: the day itself within the line.
        for (var wd = 1; wd <= 7; wd++) {
          final title = S.weekTitel(wd);
          final day = S.weekdagLang(wd);
          final at = title.toLowerCase().indexOf(day.toLowerCase());
          expect(at, inInclusiveRange(0, _lockScreen - 1), reason: title);
        }
      });
    }
  });

  group('72/245 Japanese sentence ends', () {
    test('no Latin full stop and no space after 。 in the messages', () {
      useLanguage(AppLanguage.ja);
      final plan = _sunny([Appliance.washer, Appliance.dishwasher]);
      final m = buildMorningMessage(
          plan, placeToUtc(DateTime(2026, 6, 16, 7, 30)))!;
      final e =
          buildEveningMessage(plan, placeToUtc(DateTime(2026, 6, 15, 20)))!;
      for (final t in [m.title, m.body, e.title, e.body]) {
        expect(t, isNot(contains('。 ')), reason: t);
        expect(t, isNot(contains(RegExp(r'\d\.(\D|$)'))), reason: t);
      }
      expect(e.body, contains('。'));
    });

    test('other languages keep ". " between sentences', () {
      useLanguage(AppLanguage.nl);
      final e = buildEveningMessage(_sunny([Appliance.washer]),
          placeToUtc(DateTime(2026, 6, 15, 20)))!;
      // Fixer 23: with the read-later line between them.
      expect(e.body, contains('klaar. Zet je hem later? '));
      expect(e.body, contains('klaar is. Morgen zonnig: '));
    });
  });

  group('75 gender-neutral Hebrew', () {
    test('no masculine "you" or masculine imperative in the Hebrew texts', () {
      final words = [
        'אתה', 'ואתה', 'שאתה', 'כשאתה', 'נסה', 'הקש', 'לחץ', 'בחר', 'פתח',
        'הפעל', 'בקש', 'שאל', 'בדוק', 'השתמש', 'הקלד', 'כבה', 'הדלק',
        'השווה', 'הזן', 'תמצא', 'תראה', 'חכה', 'חבר',
      ];
      final pattern = RegExp('(?<![֐-׿])(${words.join('|')})'
          '(?![֐-׿])');
      final bad = <String>[];
      final lines =
          File('lib/l10n/strings_he.dart').readAsLinesSync();
      for (final line in lines) {
        if (line.trim().startsWith('//')) continue;
        // A quoted product kind ("plug and play"), not an instruction.
        // GROUP-Y (angle 245): in the Hebrew marks „…” since.
        final text = line.replaceAll('„חבר והפעל”', '');
        if (pattern.hasMatch(text)) bad.add(line.trim());
      }
      expect(bad, isEmpty, reason: bad.join('\n'));
    });
  });

  group('77 one concept, one word (internal notes)', () {
    // The word for the timer on the machine, as the button "Timer gezet"
    // has it, in each language (a stem: the word bends in some languages).
    const timer = {
      AppLanguage.nl: 'timer', AppLanguage.en: 'timer',
      AppLanguage.de: 'timer', AppLanguage.fr: 'départ différé',
      AppLanguage.da: 'timer', AppLanguage.sv: 'timer',
      AppLanguage.nb: 'timer', AppLanguage.fi: 'ajasti',
      AppLanguage.et: 'taimer', AppLanguage.lt: 'laikmat',
      AppLanguage.pl: 'timer', AppLanguage.cs: 'časovač',
      AppLanguage.hu: 'időzítő', AppLanguage.it: 'timer',
      AppLanguage.es: 'program', AppLanguage.pt: 'temporizador',
      AppLanguage.ptBR: 'timer', AppLanguage.el: 'χρονοδιακόπτ',
      AppLanguage.ro: 'temporizator', AppLanguage.ja: 'タイマー',
      AppLanguage.tr: 'zamanlayıcı', AppLanguage.ar: 'المؤقت',
      AppLanguage.he: 'טיימר',
    };
    // "goedkope uren": the hours of a lower price.
    final cheap = {
      AppLanguage.nl: RegExp('goedkope uren'),
      AppLanguage.en: RegExp('cheap hours'),
      AppLanguage.de: RegExp('günstigen? stunden'),
      AppLanguage.fr: RegExp('heures creuses'),
      AppLanguage.da: RegExp('billige timer'),
      AppLanguage.sv: RegExp('billiga timm'),
      AppLanguage.nb: RegExp('billige time'),
      AppLanguage.fi: RegExp(r'hal(v|p)\S* tun'),
      AppLanguage.et: RegExp(r'odav\S* tun'),
      AppLanguage.lt: RegExp(r'pigi\S* valand'),
      AppLanguage.pl: RegExp(r'tani\S* godzin'),
      AppLanguage.cs: RegExp(r'levn\S* hodin'),
      AppLanguage.hu: RegExp('olcsó ór'),
      AppLanguage.it: RegExp('ore economiche'),
      AppLanguage.es: RegExp('horas baratas'),
      AppLanguage.pt: RegExp('horas (mais )?baratas'),
      // Brazilian Portuguese mixes "horas" and "horários" (both say the
      // same; a native reviewer picks one, see the group H doc).
      AppLanguage.ptBR: RegExp('hor(as|ários) (mais )?barat'),
      AppLanguage.el: RegExp('φθηνές (σου )?ώρες'),
      AppLanguage.ro: RegExp('ore(le)?( tale)? ieftine'),
      AppLanguage.ja: RegExp('安い時間'),
      AppLanguage.tr: RegExp('ucuz saat'),
      AppLanguage.ar: RegExp(r'ساع\S* (ال)?رخيصة'),
      AppLanguage.he: RegExp('שעות (ה)?זולות'),
    };
    for (final l in AppLanguage.values) {
      test(l.name, () {
        final s = Strings.of(l);
        for (final (key, t) in [
          ('timerGezet', s.timerGezet),
          ('zetTimerOp', s.zetTimerOp('2 X')),
          ('avondKlaarOver', s.avondKlaarOver('N', '9 X', '11:00')),
          ('welkomUitleg', s.welkomUitleg),
        ]) {
          expect(t.toLowerCase(), contains(timer[l]!), reason: '$key: $t');
        }
        for (final (key, t) in [
          ('welkomUitleg', s.welkomUitleg),
          ('uurKiesZelf', s.uurKiesZelf),
          ('koopGratisDal', s.koopGratisDal),
          ('koopGratisDalUur', s.koopGratisDalUur),
          ('urenKiezen', s.urenKiezen),
          ('meldingGoedkoop', s.meldingGoedkoop),
          ('dalKwh', s.dalKwh('2')),
          ('somMetUren', s.somMetUren('X')),
        ]) {
          expect(t.toLowerCase(), contains(cheap[l]!), reason: '$key: $t');
        }
      });
    }

    test('French: the curly apostrophe everywhere (vertaalcontrole 1)', () {
      final bad = [
        for (final l in File('lib/l10n/strings_fr.dart').readAsLinesSync())
          if (!l.trim().startsWith('//') &&
              RegExp(r'''[a-zé]\\'[a-zéh]|"[^"]*[a-zé]'[a-zéh]''').hasMatch(l))
            l.trim()
      ];
      expect(bad, isEmpty, reason: bad.join('\n'));
    });

    test('Lithuanian keeps the polite "jūs" (no "tavo")', () {
      final src = File('lib/l10n/strings_lt.dart').readAsStringSync();
      expect(src, isNot(contains(RegExp(r'\b[Tt]avo\b'))));
    });
  });

  group('80 store text and app say the same (reviewed languages)', () {
    if (!export_io.Directory('../docs').existsSync()) {
      test('skipped in the open export',
          () => markTestSkipped('needs internal notes that are not in the open export'));
      return;
    }
    final store = File('../docs/store-teksten.md').readAsStringSync();
    String plain(String s) => s.replaceAll(' ', ' ');
    for (final (lang, file) in [
      (AppLanguage.nl, 'nl'),
      (AppLanguage.de, 'de'),
      (AppLanguage.en, 'en-GB'),
      (AppLanguage.da, 'da'),
      (AppLanguage.fr, 'fr'),
    ]) {
      test('${lang.name}: the free line "cheap today" as Today has it', () {
        if (!export_io.Directory('../docs').existsSync()) {
          markTestSkipped('needs internal notes that are not in the open export');
          return;
        }
        useLanguage(lang);
        // Denmark quotes its own preset window (dk_net, 00–06).
        final line = S.prijsGoedkoopTitel(
            lang == AppLanguage.da ? '00:00–06:00' : '23:00–07:00',
            isToday: true);
        expect(plain(store), contains(plain(line)));
        final appStore =
            File('../docs/app-store-teksten/$file.md').readAsStringSync();
        expect(plain(appStore), contains(plain(line)));
      });
    }
  });
}
