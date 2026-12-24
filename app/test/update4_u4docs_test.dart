// Update 4 (u4docs): the findings of the 50-researcher check about help,
// FAQ, store texts, the daily task and docs vs code
// (internal notes, researchers 45, 46, 48, 50).
import 'dart:io';
import 'dart:io' as export_io;

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/faq_data.dart';
import 'package:sunmoment/ui/today/timer_reminder.dart';

import 'nep_meldingen.dart';

Widget _card(Widget card) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: Scaffold(body: SingleChildScrollView(child: card)),
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

String _all(List<FaqItem> faq) =>
    [for (final (q, a) in faq) '$q\n${a.join('\n')}'].join('\n');

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() {
    usePlaceZone(null);
    useLanguage(AppLanguage.nl);
  });

  group('#46 FAQ says what the app does', () {
    test('the trial: 21 days, no extension (since 28 November 2026)', () {
      for (final faq in [faqNl, faqEn, faqDe]) {
        final trial = faq[1].$2.first;
        expect(trial, contains('${Access.trialDays}'));
        // The extension up to 60 days is gone (internal notes).
        expect(trial, isNot(contains('60')));
      }
      expect(_all(faqNl), isNot(contains('Grijze dagen tellen niet mee')));
      expect(_all(faqEn), isNot(contains('Grey days do not count')));
      expect(_all(faqDe), isNot(contains('Graue Tage zählen nicht mit')));
    });

    test('a purchase belongs to the account, in both answers', () {
      expect(_all(faqNl), isNot(contains('één telefoon')));
      expect(_all(faqEn), isNot(contains('one phone')));
      expect(_all(faqDe), isNot(contains('ein Handy;')));
      expect('Een aankoop hoort bij je Google- of Apple-account'
              .allMatches(_all(faqNl))
              .length,
          2);
    });

    test('what stays free names the sunniest moment, as the purchase card',
        () {
      expect(_all(faqNl), contains('het zonnigste moment van vandaag'));
      expect(_all(faqNl), isNot(contains('het overzicht van vandaag blijft')));
      expect(_all(faqEn), contains("today's sunniest moment"));
      expect(_all(faqDe), contains('Der sonnigste Moment von heute'));
    });

    test('a grey day: the FAQ no longer promises today\'s hour always', () {
      expect(_all(faqNl),
          isNot(contains('De app noemt het uur met de meeste zon van vandaag')));
      expect(_all(faqNl), contains('Komt er een zonniger dag'));
    });

    // Owner, 28 Nov 2026: the full version is a group of its own.
    test('German price path names the full-version group', () {
      expect(_all(faqDe),
          contains('Einstellungen → SunMoment Vollversion, und im Store'));
    });

    test('the help screen is about all notifications, not only the morning',
        () {
      useLanguage(AppLanguage.nl);
      expect(S.hulpIntro, isNot(contains('ochtendmelding')));
      expect(S.hulpIntroIos, isNot(contains('ochtendmelding')));
      useLanguage(AppLanguage.en);
      expect(S.hulpIntro, contains('your notifications'));
    });
  });

  group('#50 pause: the explanation says the last evening still comes', () {
    test('in every language the pause text has the extra sentence', () {
      final base = <AppLanguage, String>{};
      for (final l in AppLanguage.values) {
        useLanguage(l);
        base[l] = S.pauzeSamenUitleg;
      }
      useLanguage(AppLanguage.nl);
      expect(S.pauzeSamenUitleg, contains('laatste avond'));
      useLanguage(AppLanguage.en);
      expect(S.pauzeSamenUitleg, contains('last evening'));
      expect(base.values.toSet().length, AppLanguage.values.length);
    });
  });

  group('#48 "Herinner me"', () {
    late FakeNotificationStore phone;
    const washer = Appliance(
        id: 'wasmachine',
        peakKw: 2.0,
        programDuration: Duration(minutes: 112),
        peakDuration: Duration(minutes: 12),
        timerKind: TimerKind.startIn,
        maxTimerAhead: Duration(hours: 3));
    const dryer = Appliance(
        id: 'droger',
        peakKw: 2.0,
        programDuration: Duration(minutes: 90),
        peakDuration: Duration(minutes: 30),
        timerKind: TimerKind.none);
    late DateTime now;
    setUp(() => now = placeToUtc(DateTime(2026, 11, 16, 9, 0)));

    Future<void> setUpPhone() async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      phone = FakeNotificationStore()..install();
      await Notifications.useTimeZone('Europe/Amsterdam');
    }

    test('no timer: the message says "Zet hem nu aan" and when it is done',
        () {
      final run = PlannedRun(
          appliance: dryer,
          startUtc: placeToUtc(DateTime(2026, 11, 16, 15, 0)));
      final text = TimerReminderButton.textFor(run, run.startUtc);
      expect(text.body,
          '${S.applianceName('droger')}: Zet hem nu aan. Klaar rond 16:30.');
      // A washer whose timer is not known, on a "zet hem om … aan" row.
      final w = PlannedRun(
          appliance: washer,
          startUtc: placeToUtc(DateTime(2026, 11, 16, 15, 0)));
      expect(TimerReminderButton.textFor(w, w.startUtc, noTimer: true).body,
          startsWith('Wasmachine: Zet hem nu aan.'));
    });

    testWidgets('no timer: the message\'s button is "Aangezet", not '
        '"timer gezet"', (t) async {
      await withClock(Clock.fixed(now), () async {
        await t.runAsync(setUpPhone);
        final run = PlannedRun(
            appliance: dryer,
            startUtc: placeToUtc(DateTime(2026, 11, 16, 15, 0)));
        await t.pumpWidget(_card(TimerReminderButton(
            run: run, settableFromUtc: run.startUtc, noTimer: true)));
        await _settle(t);
        await t.tap(find.byKey(const ValueKey('herinner_me_droger')));
        await _settle(t);
        final p =
            MessagePayload.decode(phone.pending[7]!['payload'] as String?)!;
        expect(p.runs, ['droger']);
        expect(p.timers, isEmpty);
        expect(runActionLabelIn('droger', p.timers!.toSet()),
            isNot(S.actieTimerGezet(S.applianceName('droger'))));
      });
    });

    // Verbeteringen ronde 2 (F10): one reminder per appliance now; a
    // second appliance's no longer replaces the first. A new moment for
    // the same appliance still replaces its own
    // (test/extra_v2f_herinneringen_test.dart).
    testWidgets('a second appliance\'s reminder comes beside the first: both '
        'rows say a message comes', (t) async {
      await withClock(Clock.fixed(now), () async {
        await t.runAsync(setUpPhone);
        final w = PlannedRun(
            appliance: washer,
            startUtc: placeToUtc(DateTime(2026, 11, 16, 16, 0)));
        final from = timerInstruction(w, now).settableFromUtc!;
        final d = PlannedRun(
            appliance: dryer,
            startUtc: placeToUtc(DateTime(2026, 11, 16, 15, 0)));
        await t.pumpWidget(_card(Column(children: [
          TimerReminderButton(run: w, settableFromUtc: from),
          TimerReminderButton(run: d, settableFromUtc: d.startUtc),
        ])));
        await _settle(t);
        await t.tap(find.byKey(const ValueKey('herinner_me_wasmachine')));
        await _settle(t);
        expect(find.byKey(const ValueKey('herinnering_gezet_wasmachine')),
            findsOneWidget);
        await t.tap(find.byKey(const ValueKey('herinner_me_droger')));
        await _settle(t);
        expect(phone.pending.keys.toSet(),
            {7, Notifications.reminderMoreIds.first});
        expect(find.byKey(const ValueKey('herinnering_gezet_droger')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('herinnering_gezet_wasmachine')),
            findsOneWidget);
        // "Annuleren" on the washer: the dryer's stays.
        await t.tap(find.byKey(const ValueKey('herinnering_weg_wasmachine')));
        await _settle(t);
        expect(phone.pending.keys, [Notifications.reminderMoreIds.first]);
        expect(find.byKey(const ValueKey('herinner_me_wasmachine')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('herinnering_gezet_droger')),
            findsOneWidget);
      });
    });

    testWidgets('the start-moment message already comes for this run: no '
        'button, the row says a message comes', (t) async {
      await withClock(Clock.fixed(now), () async {
        await t.runAsync(setUpPhone);
        final d = PlannedRun(
            appliance: dryer,
            startUtc: placeToUtc(DateTime(2026, 11, 16, 15, 0)));
        await t.runAsync(() => Notifications.scheduleStartNudge(
            title: 'Droger: Zet hem nu aan',
            body: 'Klaar rond 16:30.',
            atUtc: d.startUtc,
            run: 'droger',
            expiresUtc: d.startUtc.add(const Duration(hours: 1))));
        await t.pumpWidget(_card(TimerReminderButton(
            run: d, settableFromUtc: d.startUtc, noTimer: true)));
        await _settle(t);
        expect(find.byKey(const ValueKey('herinner_me_droger')), findsNothing);
        expect(find.byKey(const ValueKey('herinnering_start_droger')),
            findsOneWidget);
        expect(find.text(S.herinneringGezet('15:00')), findsOneWidget);
      });
    });
  });

  group('#50 docs', () {
    test('ARCHITECTURE §4 names every stored key of lib', () {
      if (!export_io.Directory('../docs').existsSync()) {
        markTestSkipped('needs internal notes that are not in the open export');
        return;
      }
      final arch = File('../docs/ARCHITECTURE.md').readAsStringSync();
      final section = arch.substring(arch.indexOf('## 4. Persisted keys'),
          arch.indexOf('## 5.'));
      final listed = {
        for (final m in RegExp(r'`([^`\s]+)`').allMatches(section)) m[1]!
      };
      final patterns = [
        for (final p in listed)
          if (p.contains('*') || p.contains('<'))
            RegExp('^${RegExp.escape(p).replaceAll(r'\*', '.*').replaceAll('<id>', '.*')}\$')
      ];
      final key = RegExp(r'''(?:const|final)\s+(?:String\s+)?_?\w*[kK]ey\w*\s*=\s*'([a-z][a-z0-9_]*_v\d+)'\s*;''');
      final missing = <String>{};
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File ||
            !f.path.endsWith('.dart') ||
            f.uri.pathSegments.last.startsWith('strings')) {
          continue;
        }
        for (final m in key.allMatches(f.readAsStringSync())) {
          final k = m[1]!;
          if (!listed.contains(k) && !patterns.any((p) => p.hasMatch(k))) {
            missing.add('$k (${f.path})');
          }
        }
      }
      expect(missing, isEmpty,
          reason: 'add these keys to internal notes §4');
    });

    // Owner, 23 Nov 2026: shot 2 is one notification only (the widget
    // read as a second one); its text is the real morning message and
    // iOS draws no action buttons.
    test('store shot 2 shows the real morning message and no iOS buttons',
        () {
      if (!export_io.File('test_screenshots/store_screenshots_test.dart').existsSync()) {
        markTestSkipped('needs test_screenshots/store_screenshots_test.dart, which is not in the open export');
        return;
      }
      final src = File('test_screenshots/store_screenshots_test.dart')
          .readAsStringSync();
      expect(src, contains('morningBodyWithPlan(msg.body, plan, at'));
      expect(src, contains('final buttons = _apple'));
    });
  });
}
