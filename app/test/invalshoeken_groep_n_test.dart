// Cycle 3, group N (angles 131–140: robustness of meaning over time),
// 17 November 2026: internal notes.
//
// 131 advice ignored for six weeks: nothing is learned from silence (the
//     settings are the same), and the first advice after the return is
//     word for word that of a home that looked every day.
// 132 panels that age 0.5 % a year: the learned factor follows within its
//     bounds, the watchdog stays calm for decades; a sudden loss is still
//     reported, never learned away.
// 133 a new, thriftier washing machine: earlier runs keep what they saved,
//     the plan and new runs use the new kWh.
// 134 more panels: last year's yield of the old panels no longer pins the
//     forecast to the floor; a yield entered for the new panels counts.
//
// 135 moving within the same town: another roof clears what was learned
//     for the old one; the help page says what to change.
// 136 a contract switch from one price to hourly prices mid-month: no
//     prices fetched before, the trial starts then (not at the install),
//     and the messages speak of the cheap hours from the next day.
// 139 OS upgrades: Android 16 (target 36: predictive back, edge to edge
//     without opt-out) and the UIScene life cycle Apple requires after
//     iOS 26: guards on the native files.
// 140 the app in 2029: no help answer ties "now" to a date that passes
//     (the Dutch netting answer said "until then" and "get used to it
//     now" about 1 January 2027). A "weetje" with an amount or a year
//     (prices of 2026, a price cap of one quarter) gets the rule book's
//     shelf life: past it, only the weetjes without a number show.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/invalshoeken_groep_n_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart'
    show MessagePayload;
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/core/regelboek.dart' show debugIgnoreShelfLife;
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/info_screens.dart' show weetjesShown;
import 'package:sunmoment/ui/setup_fields.dart' show YearlyYieldField;

import 'invalshoeken_groep_g_test.dart' show Scenario, Shown, nlSun, plus;
import 'jaar_simulatie_test.dart' show priceFile;

Settings _roof({int panels = 10}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.09,
    lon: 5.12,
    panels: panels);

void main() {
  group('134 new panels added', () {
    test('last year\'s yield of the old panels stops counting', () {
      final s = _roof();
      // A roof that gives exactly what the model expects.
      s.yearlyKwh = s.expectedYearlyKwh().roundToDouble();
      expect(s.yearlyFactor(), closeTo(1.0, 0.01));
      // Six panels more: the old year's yield is no yardstick for them.
      s.panels = 16;
      expect(s.yearlyFactor(), 1.0,
          reason: 'old yield / new expected would pin the forecast low');
      expect(s.computedCalibration(), closeTo(1.0, 1e-9));
      // Also after a save and a read.
      final back = Settings.fromJson(s.toJson());
      expect(back.yearlyFactor(), 1.0);
      // A yield entered for the new panels counts again.
      back.yearlyKwh = (back.expectedYearlyKwh() * 0.9).roundToDouble();
      expect(back.yearlyFactor(), closeTo(0.9, 0.01));
      // Back to the old number of panels: the old yield counts again.
      s.panels = 10;
      expect(s.yearlyFactor(), closeTo(1.0, 0.01));
    });

    test('settings from before this (no kWp kept) count for the panels of now',
        () {
      final s = _roof()..yearlyKwh = 2000;
      final j = s.toJson()..remove('yearlyKwhKwp');
      final back = Settings.fromJson(j);
      expect(back.yearlyFactor(), closeTo(s.yearlyFactor(), 1e-9));
      // And from then on, more panels stop it.
      back.panels = 20;
      expect(back.yearlyFactor(), 1.0);
    });

    test('the setup: a yield typed there is for every panel it adds', () {
      // As onboarding.dart: the yield in the constructor, plug-in panels
      // next to the roof added after it, and a cascade of other panels.
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.09,
          lon: 5.12,
          panels: 10,
          yearlyKwh: 3000)
        ..wpPerPanel = 200
        ..addPlugInPart();
      expect(s.yearlyKwhForThesePanels, isTrue);
      expect(s.yearlyFactor(), isNot(1.0));
      // Stored and read: for these panels from then on.
      final back = Settings.fromJson(s.toJson());
      expect(back.yearlyFactor(), closeTo(s.yearlyFactor(), 1e-9));
      back.wpPerPanel = 400;
      expect(back.yearlyFactor(), 1.0);
    });

    test('another direction or tilt of the same panels keeps the yield', () {
      final s = _roof()..yearlyKwh = 2600;
      final f = s.yearlyFactor();
      expect(f, isNot(1.0));
      s.azimuthDeg = 200;
      expect(s.yearlyFactor(), isNot(1.0));
      s.tiltDeg = 20;
      expect(s.yearlyFactor(), isNot(1.0));
    });

    testWidgets('the field says the number is for the earlier panels',
        (t) async {
      useLanguage(AppLanguage.nl);
      addTearDown(() => useLanguage(AppLanguage.nl));
      final c = TextEditingController(text: '3000');
      addTearDown(c.dispose);
      Future<void> pump(bool other) => t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: YearlyYieldField(controller: c, otherPanels: other))));
      await pump(true);
      expect(find.text(S.jaarOpbrengstAnderePanelen), findsOneWidget);
      await pump(false);
      expect(find.text(S.jaarOpbrengst), findsOneWidget);
      // An empty field asks the usual question.
      c.clear();
      await pump(true);
      await t.pump();
      expect(find.text(S.jaarOpbrengst), findsOneWidget);
    });

    test('the hint is translated in all 23 languages', () {
      final en = Strings.of(AppLanguage.en).jaarOpbrengstAnderePanelen;
      for (final l in AppLanguage.values) {
        final t = Strings.of(l).jaarOpbrengstAnderePanelen;
        expect(t, isNotEmpty);
        if (l != AppLanguage.en) expect(t, isNot(en), reason: '$l');
      }
    });

    test('other panels of the same count but more watts', () {
      final s = _roof()..yearlyKwh = 2600;
      s.wpPerPanel = s.wpPerPanel + 100;
      expect(s.yearlyFactor(), 1.0);
    });
  });

  group('140 the app three years from now', () {
    test('no help answer about a dated change speaks of "now" or "until then"',
        () {
      // Words that only hold before the date in the same answer.
      final now = RegExp(
          r'nu alvast|tot dan\b|until then|get used to it now|bis dahin|'
          r'jetzt schon',
          caseSensitive: false);
      final year = RegExp(r'\b20[2-3][0-9]\b');
      final bad = <String>[];
      for (final faq in [faqNl, faqEn, faqDe]) {
        for (final (q, answers) in faq) {
          final text = answers.join(' ');
          if (year.hasMatch(text) && now.hasMatch(text)) bad.add(q);
        }
      }
      expect(bad, isEmpty);
    });
  });

  group('140 weetjes with an amount get a shelf life', () {
    tearDown(() => debugIgnoreShelfLife = true);

    bool hasNumber(Country c, int i) {
      final (t, b) = Strings.of(AppLanguage.nl).weetjes(c)[i];
      return RegExp(r'[0-9]').hasMatch('$t $b');
    }

    test('in 2029 no weetje with a number, the others stay', () {
      debugIgnoreShelfLife = false;
      for (final c in Country.values) {
        final all = Strings.of(AppLanguage.nl).weetjes(c);
        if (all.isEmpty) continue;
        final now = weetjesShown(c, '2026-11-17');
        final later = weetjesShown(c, '2029-06-01');
        for (final i in later) {
          expect(hasNumber(c, i), isFalse, reason: '$c weetje $i in 2029');
        }
        // What has no number and no end date stays.
        for (final i in now) {
          if (!hasNumber(c, i)) expect(later, contains(i), reason: '$c $i');
        }
      }
      // E.g. Switzerland: "In 2026 kost stroom van het net …" is gone.
      final ch = Strings.of(AppLanguage.nl).weetjes(Country.ch);
      final i2026 = [
        for (var i = 0; i < ch.length; i++)
          if (ch[i].$2.contains('2026')) i
      ];
      expect(i2026, isNotEmpty);
      expect(weetjesShown(Country.ch, '2026-11-17'), containsAll(i2026));
      expect(weetjesShown(Country.ch, '2029-06-01'), isNot(contains(i2026.first)));
    });

    test('regions and off-grid still apply', () {
      final fl = weetjesShown(Country.be, '2026-11-17', region: Region.flanders);
      final wal =
          weetjesShown(Country.be, '2026-11-17', region: Region.wallonia);
      expect(fl, isNot(equals(wal)));
    });
  });

  group('131 advice ignored for weeks', () {
    late String? oldUrl;
    late http.Client Function() oldClient;
    setUp(() {
      oldUrl = priceFilesUrl;
      oldClient = priceHttpClient;
    });
    tearDown(() {
      priceFilesUrl = oldUrl ?? '';
      priceHttpClient = oldClient;
    });

    Future<(Map<String, dynamic>, Map<String, dynamic>, List<Shown>)> go(
        {required bool ignore}) async {
      final start = DateTime(2027, 5, 3, 9, 0);
      // Every day a message, so the two homes can be compared on one day.
      final sc = Scenario(() => nlSun()..nudgeRhythm = NudgeRhythm.every,
          (d) => d.day % 3 == 0 ? 0.4 : 0.95, start);
      await sc.setUp();
      try {
        return await sc.run(() async {
          await sc.install();
          await Access.setPurchased(true);
          final before = (await Settings.load())!.toJson();
          final first = dateOf(start);
          for (var i = 0; i < 42; i++) {
            await sc.day(plus(first, i), open: !ignore);
          }
          final after = (await Settings.load())!.toJson();
          await sc.day(plus(first, 42), open: true);
          final back = await sc.day(plus(first, 43));
          await sc.errorsOnlyOffline();
          expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
          return (before, after, back);
        });
      } finally {
        sc.tearDown();
      }
    }

    test('six weeks without a tap teach nothing; the advice after is the same',
        () async {
      final ignored = await go(ignore: true);
      final looked = await go(ignore: false);
      // Nothing in the settings moved by itself (calibration, learned
      // factor, runs a week, timers).
      expect(ignored.$2, ignored.$1);
      expect(looked.$2, looked.$1);
      String morning(List<Shown> got) => [
            for (final m in got)
              if (m.payload?.kind == MessagePayload.morning)
                '${m.title} | ${m.body}'
          ].join('\n');
      expect(morning(ignored.$3), isNotEmpty);
      expect(morning(ignored.$3), morning(looked.$3));
    }, timeout: const Timeout(Duration(minutes: 10)));
  });

  group('132 panels that age', () {
    // A log of [days] entered day yields up to [today]: expected 10 kWh,
    // actual 10 × [share].
    YieldLog log(DateTime today, int days, double Function(int age) share) {
      final l = YieldLog(baselineK: 1.0, baselineFor: 'x');
      for (var a = 0; a < days; a++) {
        final k = YieldLog.dayKey(
            DateTime(today.year, today.month, today.day - a));
        l.expected[k] = 10;
        l.actual[k] = double.parse((10 * share(a)).toStringAsFixed(2));
      }
      return l;
    }

    test('0.5 % a year: followed, within bounds, the watchdog stays calm', () {
      final today = DateTime(2036, 6, 15);
      for (final years in [1, 5, 10, 20]) {
        final share = 1 - 0.005 * years;
        final l = log(today, 30, (_) => share);
        final f = learnedYieldFactor(l, today: today, ratedKw: 4)!;
        // Pulled a little towards 1.0, never past the real value.
        expect(f.factor, inInclusiveRange(share, 1.0), reason: '$years y');
        expect((f.factor - share).abs(), lessThan(0.01), reason: '$years y');
        expect(watchdogStatus(l, today: today, ratedKw: 4).state,
            WatchdogState.healthy,
            reason: '$years years');
      }
    });

    test('a sudden loss is reported, not learned away', () {
      final today = DateTime(2030, 6, 15);
      // A string of panels fails: 40 % less for the last 30 days.
      final l = log(today, 60, (age) => age < 30 ? 0.6 : 0.98);
      expect(watchdogStatus(l, today: today, ratedKw: 4).state,
          isNot(WatchdogState.healthy));
      // The learned factor never goes below its floor.
      final bad = log(today, 30, (_) => 0.3);
      final f = learnedYieldFactor(bad, today: today, ratedKw: 4);
      expect(f == null || f.factor >= 0.7, isTrue);
    });

    test('a roof that ages is never pinned by the yield of its first year',
        () {
      final s = _roof();
      final first = (s.expectedYearlyKwh() * 0.98).roundToDouble();
      s.yearlyKwh = first;
      final k1 = s.yearlyFactor();
      // Ten years on, the yield of now is entered: it counts.
      s.yearlyKwh = first * 0.95;
      expect(s.yearlyFactor(), closeTo(k1 * 0.95, 1e-6));
    });
  });

  group('133 a new washing machine', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('earlier runs keep what they saved; the plan uses the new kWh',
        () async {
      final s = _roof()..washerRunKwh = 1.0;
      double kwhOf(String id) => s.planContext().runKwh(id);
      await SunLog([]).save();
      final day = DateTime(2027, 6, 1);
      await (await SunLog.load())
          .logDone(day, 'wasmachine', kwhOf: kwhOf, savedKwh: 0.8);
      // The new machine uses half.
      s.washerRunKwh = 0.5;
      expect(s.planContext().runKwh('wasmachine'), 0.5);
      final log = await SunLog.load();
      expect(log.savedOf('2027-06-01|wasmachine', kwhOf), 0.8);
      expect(log.lifetimeKwhOr(kwhOf), closeTo(1.0, 1e-9));
      expect(log.lifetimeSavedOr(kwhOf), closeTo(0.8, 1e-9));
      // A new run counts with the new machine.
      await log.logDone(DateTime(2027, 6, 2), 'wasmachine',
          kwhOf: kwhOf, savedKwh: 0.4);
      final after = await SunLog.load();
      expect(after.lifetimeKwhOr(kwhOf), closeTo(1.5, 1e-9));
      expect(after.lifetimeSavedOr(kwhOf), closeTo(1.2, 1e-9));
      // The planner's machine is the new one.
      final w = s.toAppliances().firstWhere((a) => a.id == 'wasmachine');
      expect(w.runKwh, 0.5);
    });
  });

  group('135 moving within the same town', () {
    test('another roof: what was learned for the old one stops counting', () {
      final s = _roof()..yearlyKwh = 2400;
      s
        ..yieldFactor = 0.9
        ..yieldFactorDays = 20
        ..yieldFactorFor = s.baselineFingerprint;
      expect(s.activeYieldFactor, 0.9);
      // The new house's roof faces west.
      s.azimuthDeg = 270;
      expect(s.activeYieldFactor, isNull);
      // "Opbrengst vorig jaar" emptied, as the help page says: the model's
      // own year.
      s.yearlyKwh = null;
      expect(s.yearlyFactor(), 1.0);
    });

    test('the help page says what to change, in nl, en and de', () {
      for (final (faq, words) in [
        (faqNl, 'dezelfde plaats'),
        (faqEn, 'same place'),
        (faqDe, 'selben Ort'),
      ]) {
        expect(
            faq.any((f) => f.$2.any((a) => a.contains(words))), isTrue,
            reason: words);
      }
    });
  });

  group('136 one price to hourly prices mid-month', () {
    late String? oldUrl;
    late http.Client Function() oldClient;
    setUp(() {
      oldUrl = priceFilesUrl;
      oldClient = priceHttpClient;
    });
    tearDown(() {
      priceFilesUrl = oldUrl ?? '';
      priceHttpClient = oldClient;
    });

    test('no prices before, the trial from the switch, cheap hours after',
        () async {
      Settings de() => Settings(
            language: AppLanguage.de,
            country: Country.de,
            placeName: 'Köln',
            lat: 50.94,
            lon: 6.96,
            hasPanels: false,
            cheapNowNotification: true,
          )
            ..contract = const Contract(kind: ContractKind.single)
            ..morningNotification = true
            ..notifyHour = 7
            ..notifyMinute = 30;
      final start = DateTime(2027, 3, 1, 10, 0);
      final sc = Scenario(de, (_) => 0.6, start);
      await sc.setUp();
      final asked = <String>[];
      priceHttpClient = () => MockClient((r) async {
            asked.add(isoDay(placeNow()));
            return priceFile(r.url);
          });
      try {
        await sc.run(() async {
          await sc.install();
          final first = dateOf(start);
          for (var i = 0; i < 14; i++) {
            await sc.day(plus(first, i), open: i == 0);
          }
          // One price, no panels: nothing to lock, no prices needed.
          expect(asked, isEmpty);
          var access = await Access.load(settings: (await Settings.load())!);
          expect(access.trialStartUtc, isNull);
          // On the 14th: the new contract (as Settings → Strom und Preis).
          final s = (await Settings.load())!;
          s.contract = const Contract(kind: ContractKind.dynamic);
          s.dynamicContract = offersDynamicPrices(s);
          expect(s.dynamicContract, isTrue);
          await s.save();
          final after = <Shown>[];
          for (var i = 14; i < 18; i++) {
            after.addAll(await sc.day(plus(first, i), open: i == 14));
          }
          expect(asked, isNotEmpty);
          access = await Access.load(settings: (await Settings.load())!);
          final t = access.trialStartUtc!;
          expect(isoDay(placeTime(t)), isoDay(plus(first, 14)));
          expect(access.unlocked(utcNow()), isTrue);
          expect(
              after.where((m) => m.payload?.kind == MessagePayload.morning),
              isNotEmpty);
          await sc.errorsOnlyOffline();
        });
        expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
      } finally {
        sc.tearDown();
      }
    }, timeout: const Timeout(Duration(minutes: 10)));
  });

  group('139 OS upgrades we can see coming', () {
    String read(String p) => File(p).readAsStringSync();

    test('Android 16: back and edge to edge need nothing the OS drops', () {
      final activity =
          read('android/app/src/main/kotlin/app/sunmoment/MainActivity.kt');
      final manifest = read('android/app/src/main/AndroidManifest.xml');
      // Predictive back (default from target 36): onBackPressed is no
      // longer called; the app goes back through Flutter's PopScope.
      expect(activity.contains('onBackPressed'), isFalse);
      expect(manifest.contains('enableOnBackInvokedCallback="false"'), isFalse);
      // Edge to edge cannot be switched off from target 36.
      for (final f in Directory('android/app/src/main/res')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.xml'))) {
        expect(
            f.readAsStringSync().contains('windowOptOutEdgeToEdgeEnforcement'),
            isFalse,
            reason: f.path);
      }
      // On large screens Android 16 ignores a fixed orientation.
      expect(manifest.contains('screenOrientation'), isFalse);
    });

    test('iOS: the UIScene life cycle, no full-screen-only iPad', () {
      final plist = read('ios/Runner/Info.plist');
      expect(plist.contains('UIApplicationSceneManifest'), isTrue);
      expect(plist.contains('UIRequiresFullScreen'), isFalse);
    });
  });

  group('140 a summer week in 2029, rules past their shelf life', () {
    late String? oldUrl;
    late http.Client Function() oldClient;
    setUp(() {
      oldUrl = priceFilesUrl;
      oldClient = priceHttpClient;
      debugIgnoreShelfLife = false;
    });
    tearDown(() {
      priceFilesUrl = oldUrl ?? '';
      priceHttpClient = oldClient;
      debugIgnoreShelfLife = true;
    });

    test('plans and messages as ever, no error', () async {
      final start = DateTime(2029, 6, 4, 9, 0);
      final sc = Scenario(nlSun, (d) => d.day.isEven ? 0.95 : 0.5, start);
      await sc.setUp();
      try {
        await sc.run(() async {
          await sc.install();
          await Access.setPurchased(true);
          final first = dateOf(start);
          var morning = 0;
          for (var i = 0; i < 7; i++) {
            final got = await sc.day(plus(first, i), open: i == 0);
            morning += got
                .where((m) => m.payload?.kind == MessagePayload.morning)
                .length;
          }
          expect(morning, greaterThan(0));
          await sc.errorsOnlyOffline();
        });
        expect(sc.problems, isEmpty, reason: sc.problems.join('\n'));
      } finally {
        sc.tearDown();
      }
    }, timeout: const Timeout(Duration(minutes: 10)));
  });
}
