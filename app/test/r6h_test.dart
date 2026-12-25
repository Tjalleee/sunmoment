// R6-H (13 November 2026, three remarks of the owner):
// 1. the count of days until net metering ends follows the real date (the
//    "234 days" in an image came from a test clock in May), and the store
//    screenshots leave the line out;
// 2. no "made by one person" sentence on the purchase card;
// 3. the sentence about the right of withdrawal, reworded (same meaning).
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/banners.dart';

DateTime _noon(int month, int day) =>
    placeToUtc(DateTime(2026, month, day, 12));

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
    salderingLineHidden = false;
  });

  group('1. days until net metering ends', () {
    final end = Country.nl.nettingEnds!;

    test('counted from the day it is: 49 on 13 November 2026', () {
      withClock(Clock.fixed(_noon(11, 13)), () {
        expect(daysBetween(placeNow(), end), 49);
      });
      // The 234 of the images: a test clock on 12 May.
      withClock(Clock.fixed(_noon(5, 12)), () {
        expect(daysBetween(placeNow(), end), 234);
      });
      withClock(Clock.fixed(_noon(12, 31)), () {
        expect(daysBetween(placeNow(), end), 1);
      });
    });

    testWidgets('the line on Today names the date, no count of days',
        (t) async {
      final s = Settings(
          country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      for (final (month, day) in [(5, 12), (11, 13)]) {
        await withClock(Clock.fixed(_noon(month, day)), () async {
          await t.pumpWidget(MaterialApp(
              home: Scaffold(body: SalderingLine(end: end, settings: s))));
          expect(find.text(S.salderingStraks(end)), findsOneWidget);
          expect(find.textContaining(RegExp(r'49|234|nog \d+ dag')),
              findsNothing);
        });
        await t.pumpWidget(const SizedBox());
      }
    });

    testWidgets('left out of the store screenshots', (t) async {
      final s = Settings(
          country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      salderingLineHidden = true;
      await withClock(Clock.fixed(_noon(11, 13)), () async {
        await t.pumpWidget(MaterialApp(
            home: Scaffold(body: SalderingLine(end: end, settings: s))));
        expect(find.byKey(const ValueKey('saldering_link')), findsNothing);
        expect(find.byType(Text), findsNothing);
      });
    });
  });

  group('2. the purchase card without "made by one person"', () {
    test('Dutch and English', () {
      expect(Strings.of(AppLanguage.nl).koopMens,
          'Met je aankoop betaal je het weerbericht en blijft de app zonder reclame en zonder SunMoment-account.');
      expect(Strings.of(AppLanguage.en).koopMens,
          'Your purchase pays for the weather forecasts and keeps the app free of ads, with no SunMoment account.');
    });

    test('one sentence in every language, no country', () {
      for (final l in AppLanguage.values) {
        final text = Strings.of(l).koopMens;
        expect(RegExp(r'[.。]').allMatches(text), hasLength(1),
            reason: '${l.name}: $text');
        expect(text.trim(), text, reason: l.name);
        expect(
            text,
            isNot(contains(RegExp(
                'Nederland|Netherlands|Niederland|Pays-Bas|Holland|'
                'Alankoma|Nyderland|Holandi|Nizozem|Țările|Paesi Bassi|'
                'Países Ba|Holanda|Hollanda|Ολλανδ|オランダ|هولندا|הולנד'))),
            reason: l.name);
      }
    });
  });

  // Owner, 13 November 2026: the waiver is no longer used; the card
  // says "money back within 14 days" (test/r5a_geld_terug_test.dart).
  group('3. money back within 14 days (was: the right of withdrawal)', () {
    test('Dutch and English', () {
      expect(Strings.of(AppLanguage.nl).koopGeldTerug,
          'Niet tevreden? Binnen 14 dagen krijg je je geld terug.');
      expect(Strings.of(AppLanguage.en).koopGeldTerug,
          'Not happy? You get your money back within 14 days.');
    });

    test('every language: 14 days, a question, nothing about a waiver', () {
      final seen = <String>{};
      for (final l in AppLanguage.values) {
        final text = Strings.of(l).koopGeldTerug;
        expect(text, contains('14'), reason: l.name);
        expect(text, contains(RegExp('[?？؟;]')), reason: l.name);
        expect(text, isNot(contains(RegExp('vervalt|ends when you buy'))),
            reason: l.name);
        expect(seen.add(text), isTrue, reason: l.name);
      }
    });

    test('a promise, not "you may ask for it" (25 Dec 2026)', () {
      // The help pages say it as a promise too (internal notes).
      for (final l in AppLanguage.values) {
        expect(
            Strings.of(l).koopGeldTerug,
            isNot(contains(RegExp('Be om|Begär|Pode pedir|możesz|'
                'Puedes pedir|Puoi chiedere|Pyydä|alabilirsiniz'))),
            reason: l.name);
      }
    });

    test('German menu names join with "und", as the other menus do', () {
      final de = Strings.of(AppLanguage.de);
      for (final name in [de.privacyBronnen, de.feedbackTitel, de.grpHulp]) {
        expect(name, contains(' und '));
        expect(name, isNot(contains('&')));
      }
    });
  });
}
