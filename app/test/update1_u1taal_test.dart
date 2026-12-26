// Update 1, agent u1taal (logica-audit-30-2026-11-20.md, T1-T5, C49):
// tariff names in the app's language, the card's own verb in the "why",
// the clock style in fixed times, the app's names in the English FAQ and
// one screen-reader node per plan row and for the hero's heading.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/faq_screen.dart';
import 'package:sunmoment/ui/today/day_cards.dart';
import 'package:sunmoment/ui/today/plan_timeline.dart';
import 'package:sunmoment/ui/today/today_model.dart';

void main() {
  tearDown(() {
    useLanguage(AppLanguage.nl);
    useClockStyle(const ClockStyle.h24());
  });

  group('T1 tariff names in the app language', () {
    test('every tariff of the rule book has a kind', () {
      // All of them at once, so that one run names every missing one.
      expect([
        for (final t in tariffRules)
          if (tariefSoort(t.id) == null) t.id
      ], isEmpty);
    });

    test('every language describes every tariff, official name kept', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        for (final text in [
          s.tariefTweeTijden,
          s.tariefTijdvakken,
          s.tariefNachtLaag,
          s.tariefMiddag,
          s.tariefNetUren,
          s.salderenNaam,
        ]) {
          expect(text.trim(), isNotEmpty, reason: '$l');
        }
        if (l != AppLanguage.en) {
          expect(s.tariefTweeTijden,
              isNot(Strings.of(AppLanguage.en).tariefTweeTijden),
              reason: '$l');
        }
        for (final t in tariffRules) {
          final n = s.tariefNaam(t.id, t.name);
          final kern = t.name.split(' (').first;
          expect(n.contains(kern), isTrue, reason: '$l ${t.id}: $n');
          expect(n.contains('(('), isFalse, reason: '$l ${t.id}: $n');
        }
      }
    });

    test('English says what Dubbeltarief is; Dutch keeps its own word', () {
      final en = Strings.of(AppLanguage.en);
      expect(en.tariefNaam('nl_dubbel', 'Dubbeltarief'),
          'Day and night tariff (Dubbeltarief)');
      expect(Strings.of(AppLanguage.nl).tariefNaam('nl_dubbel', 'Dubbeltarief'),
          'Dubbeltarief');
      expect(Strings.of(AppLanguage.fr).tariefNaam('be_wal_bi', 'Bihoraire'),
          'Bihoraire');
      expect(
          en.tariefNaam('pt_bi_madeira', 'Bi-horária (ciclo diário, Madeira)'),
          'Day and night tariff (Bi-horária, ciclo diário, Madeira)');
      // An unknown id: the official name alone.
      expect(en.tariefNaam('xx_new', 'New'), 'New');
    });

    test('the ask card question does not say "tariff" twice', () {
      final en = Strings.of(AppLanguage.en);
      final q = en.landVraagTarief(
          en.tariefNaam('nl_dubbel', 'Dubbeltarief'), '23:00–07:00');
      expect(q, 'Do you have this tariff: Day and night tariff '
          '(Dubbeltarief)? Cheap: 23:00–07:00.');
    });

    test('Arabic isolates the Latin official name', () {
      final n = Strings.of(AppLanguage.ar).tariefNaam('nl_dubbel', 'Dubbeltarief');
      expect(n, contains('\u2068Dubbeltarief\u2069'));
    });

    test('old net metering: the plain word where the book says "net metering"',
        () {
      expect(Strings.of(AppLanguage.nl).regelingNaam('net metering'),
          'salderen');
      expect(Strings.of(AppLanguage.nl).regelingNaam('szaldó'), 'szaldó');
      expect(Strings.of(AppLanguage.en).regelingNaam('net metering'),
          'net metering');
    });
  });

  group('T2 the why quotes the card\'s own verb', () {
    final quote = RegExp('[„“”«»"「」]\u00A0?([^„“”«»"「」]+?)\u00A0?[„“”«»"「」]');
    for (final l in AppLanguage.values) {
      test('$l', () {
        final s = Strings.of(l);
        final why = s.waaromBewaar('X', '0,5', '0,1', '0,2', isToday: true);
        final m = quote.firstMatch(why);
        expect(m, isNotNull, reason: why);
        final card = s.bewaarVoor(
            weekday: 4, isTomorrow: true, venster: '10:00–14:00', onzeker: false);
        expect(card.toLowerCase(), contains(m![1]!.toLowerCase()),
            reason: '$l: "${m[1]}" not in "$card"');
      });
    }

    test('the first week says what the card does, not a verb of its own', () {
      expect(Strings.of(AppLanguage.en).eersteWeek(panelen: true),
          contains('whether waiting pays off'));
      expect(Strings.of(AppLanguage.de).eersteWeek(panelen: true),
          isNot(contains('sagt sie: warte')));
    });
  });

  group('T3 fixed times follow the clock style', () {
    test('12 hours in English', () {
      useClockStyle(const ClockStyle.h12(am: 'AM', pm: 'PM'));
      final en = Strings.of(AppLanguage.en);
      expect(en.goedkoopUitleg, matches(RegExp(r'7:00\sAM')));
    });

    test('Danish and Finnish write their own sign', () {
      useClockStyle(const ClockStyle.h24(sep: '.'));
      final da = Strings.of(AppLanguage.da);
      expect(da.tijdAvondmeldingUitleg, contains('16.00'));
      expect(da.timerEindtijd, contains('14.00'));
      expect(Strings.of(AppLanguage.fi).contractDk, contains('17.00'));
    });

    test('no "HH:MM" left in the five texts with another sign', () {
      useClockStyle(const ClockStyle.h24(sep: '.'));
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        for (final t in [
          s.timerEindtijd,
          s.tijdAvondmeldingUitleg,
          s.zonVergelijk,
          s.contractDk,
          s.goedkoopUitleg,
        ]) {
          expect(RegExp(r'\d\d:\d\d').hasMatch(t), isFalse, reason: '$l: $t');
        }
      }
    });

    test('a tariff\'s raw hours on a 12-hour phone', () {
      useClockStyle(const ClockStyle.h12(am: 'AM', pm: 'PM'));
      expect(clockTexts('00:00–08:00'), matches(RegExp(r'^12:00\sAM–8:00\sAM$')));
    });
  });

  group('T5 the English FAQ names the app\'s own buttons', () {
    test('every name in the list is in the English FAQ', () {
      final en = Strings.of(AppLanguage.en);
      final all = [
        for (final (q, a) in faqEn) ...[q, ...a],
      ].join('\n');
      for (final name in faqNames) {
        expect(all, contains(name(en)), reason: name(en));
      }
    });

    test('Polish: the path in Polish, a plain word stays', () {
      final pl = Strings.of(AppLanguage.pl);
      expect(faqLocalNames('Under Settings → Notifications.', pl),
          'Under ${pl.instellingen} → ${pl.meldingen}.');
      expect(faqLocalNames('Tap "Started" after all.', pl),
          'Tap "${pl.gedaan}" after all.');
      expect(faqLocalNames('Check that notifications are on.', pl),
          'Check that notifications are on.');
    });

    test('English stays as written', () {
      final en = Strings.of(AppLanguage.en);
      for (final (q, a) in faqEn) {
        expect(faqLocalNames(q, en), q);
        for (final t in a) {
          expect(faqLocalNames(t, en), t);
        }
      }
    });
  });

  group('C49 screen-reader nodes', () {
    testWidgets('each plan row is its own node', (t) async {
      final handle = t.ensureSemantics();
      PlanRow row(String name, String act, bool last) => PlanRow(
          status: RunStatus.later,
          chip: false,
          time: '10:00',
          icon: Icons.local_laundry_service,
          name: name,
          body: Text(act),
          isLast: last);
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: PlanTimeline(rows: [
        row('Wasmachine', 'ACT_A', false),
        row('Vaatwasser', 'ACT_B', true),
      ]))));
      final a = t.getSemantics(find.text('ACT_A')).label;
      expect(a, contains('Wasmachine'));
      expect(a, isNot(contains('Vaatwasser')));
      expect(a, isNot(contains('ACT_B')));
      handle.dispose();
    });

    testWidgets('the hero heading holds only the act', (t) async {
      final handle = t.ensureSemantics();
      useLanguage(AppLanguage.nl);
      final day = DateTime(2027, 6, 15);
      final plan = DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: DateTime.utc(2027, 6, 15, 10),
          windowEndUtc: DateTime.utc(2027, 6, 15, 14),
          maxSurplusKw: 2,
          runs: const []);
      WeatherStep step(int h) => WeatherStep(
          startUtc: DateTime.utc(2027, 6, 15, h),
          duration: const Duration(hours: 1),
          ghi: 600,
          dni: 400,
          dhi: 200,
          temperatureC: 20,
          windMs: 2);
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl', 'NL')],
          locale: const Locale('nl', 'NL'),
          home: Scaffold(
              body: SingleChildScrollView(
                  child: Card(
                      child: Column(children: [
            DayHero(
                data: DayData(day, [for (var h = 6; h < 20; h++) step(h)],
                    [for (var h = 6; h < 20; h++) 2.0], plan, null),
                act: const HeroAct(
                    applianceId: 'wasmachine',
                    act: 'zet de timer op 4 uur',
                    after: 'Klaar rond 12:10.')),
            const Text('PLAN_TITLE_MARK'),
          ]))))));
      final node = t.getSemantics(find.byKey(const ValueKey('hero_act')));
      expect(node.label, contains('zet de timer'));
      expect(node.label, isNot(contains('PLAN_TITLE_MARK')));
      handle.dispose();
    });
  });
}
