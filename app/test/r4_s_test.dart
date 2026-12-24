// r4-s (review 4, #19 and #26): the privacy screen in three headings with
// bullets and "Alles lezen", the promises you can check, and "Help
// SunMoment verbeteren" in Feedback en hulp.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/feedback/help_improve.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/feedback/system.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/net_log_screen.dart';

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// Scrolls the screen's list until [f] is built and on screen.
Future<void> _show(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 200,
      scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
}

Widget _app(Widget child) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl'), Locale('en')],
      locale: const Locale('nl'),
      home: child,
    );

HelpImproveFacts _facts() => HelpImproveFacts(
      trialStartUtc: DateTime.utc(2026, 11, 2, 9),
      helpDays: 6,
      sunRuns: 14,
      cheapRuns: 3,
      tips: 5,
      trial: 'in trial, 12 days left',
      notificationsAllowed: true,
      settings: Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        placeCc: 'NL',
        language: AppLanguage.nl,
        country: Country.nl,
        nudgeRhythm: NudgeRhythm.some,
      ),
      app: const SystemInfo(
          versionName: '1.0.0',
          versionCode: 56,
          android: '14',
          sdk: 34,
          device: 'Google Pixel 7'),
    );

void main() {
  setUp(() {
    _freshPrefs();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  group('privacy screen (#26)', () {
    testWidgets('three headings with bullets, the full text folded away',
        (t) async {
      // Group C, angle 24: on the test's 800 dp wide view the text stands
      // in a readable column of 540 dp, so the page is longer: a view
      // tall enough that every heading is built.
      t.view.physicalSize = const Size(800, 2000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(const PrivacyScreen(
          languageCode: 'nl', country: Country.nl)));
      await t.pumpAndSettle();
      for (final h in [
        S.privacyKopVerstuurt,
        S.privacyKopWeer,
        S.privacyKopHuisgenoten
      ]) {
        expect(find.text(h), findsOneWidget);
      }
      expect(find.text(S.privacyPuntenVerstuurt.first), findsOneWidget);
      // The long text only after "Alles lezen".
      final first = S.privacyTekst.split('\n\n').first;
      expect(find.text(first), findsNothing);
      await _show(t, find.text(S.privacyAllesLezen));
      await t.tap(find.text(S.privacyAllesLezen));
      await t.pumpAndSettle();
      // One paragraph per topic (P017-0), not one block.
      for (final part in S.privacyTekst.split('\n\n')) {
        expect(find.text(part), findsOneWidget);
      }
      expect(S.privacyTekst.split('\n\n'), hasLength(5));
    });

    testWidgets('five promises; the tracking one opens the request list',
        (t) async {
      await t.pumpWidget(_app(const PrivacyScreen(
          languageCode: 'nl', country: Country.nl)));
      await t.pumpAndSettle();
      await _show(t, find.byKey(const ValueKey('belofte_online')));
      expect(find.text(S.beloftesKop), findsOneWidget);
      for (final p in [
        S.belofteAccount,
        S.belofteTracking,
        S.belofteData,
        S.belofteSom,
        S.belofteOnafhankelijk,
      ]) {
        await _show(t, find.text(p));
        expect(find.text(p), findsOneWidget);
      }
      expect(find.textContaining(
          '${S.instellingen} › ${S.grpApp} › ${S.jeGegevens}'), findsOneWidget);
      await _show(t, find.byKey(const ValueKey('belofte_online')));
      await t.tap(find.byKey(const ValueKey('belofte_online')));
      await t.pumpAndSettle();
      expect(find.byType(NetLogScreen), findsOneWidget);
    });

    test('every language: 2–3 bullets per heading, facts of the full text',
        () {
      final en = Strings.of(AppLanguage.en);
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        for (final list in [
          s.privacyPuntenVerstuurt,
          s.privacyPuntenWeer,
          s.privacyPuntenHuisgenoten
        ]) {
          expect(list.length, inInclusiveRange(2, 3), reason: l.name);
          expect(list.every((p) => p.trim().isNotEmpty), isTrue);
        }
        final weer = s.privacyPuntenWeer.join(' ');
        // No "1000 km" any more (owner, 23 November 2026): the pack is
        // "a large region", the forecast made for your own place.
        for (final fact in ['DWD', 'Bright Sky', 'Bunny.net', '10', 'IP',
            'iPad']) {
          expect(weer, contains(fact), reason: '${l.name}: $fact');
        }
        expect(s.privacyPuntenHuisgenoten.join(' '), contains('Bunny.net'),
            reason: l.name);
        expect(s.belofteTrackingCheck('«X»'), contains('«X»'));
        expect(s.belofteDataCheck('«Y»'), contains('«Y»'));
        if (l != AppLanguage.en) {
          expect(s.beloftesKop, isNot(en.beloftesKop), reason: l.name);
          expect(s.helpVerbeterenUitleg, isNot(en.helpVerbeterenUitleg),
              reason: l.name);
        }
        // No εxodus in the app before launch (owner step).
        expect(s.privacyTekst.toLowerCase(), isNot(contains('xodus')));
      }
    });

    testWidgets('fits at 200 % text in Arabic', (t) async {
      useLanguage(AppLanguage.ar);
      // Group C, angle 24: see above (readable column, longer page).
      t.view.physicalSize = const Size(800, 2000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const [Locale('ar')],
        locale: const Locale('ar'),
        home: const MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(2)),
            child: PrivacyScreen(languageCode: 'ar', country: Country.world)),
      ));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.text(S.privacyKopWeer), findsOneWidget);
    });
  });

  group('help improve (#19)', () {
    test('the mail holds the visible numbers and nothing else', () {
      final text = helpImproveText(_facts());
      for (final line in [
        'trial started: 2026-11-0',
        'days the app could help: 6',
        'runs on own sun (since start): 14',
        'runs in cheap hours (last 70 days): 3',
        'tips ticked (last 70 days): 5',
        'trial: in trial, 12 days left',
        'notifications: allowed yes, morning on 07:30, rhythm some, evening off',
        'country: nl (NL)',
        'language: nl',
        'phone: Google Pixel 7',
        'app: SunMoment 1.0.0 (56)',
      ]) {
        expect(text, contains(line));
      }
      // No place name, no coordinates.
      expect(text, isNot(contains('Utrecht')));
      expect(text, isNot(contains('52.1')));
    });

    testWidgets('reads what the phone keeps, without settings too',
        (t) async {
      final f = await t.runAsync(collectHelpImprove);
      expect(f, isNotNull);
      final text = helpImproveText(f!);
      expect(text, contains('runs on own sun (since start): 0'));
      expect(text, contains('tips ticked (last 70 days): 0'));
    });

    // Review 6, §22.6 (r6-f): three more lines, all from what the phone
    // already keeps.
    test('messages, the buy card and the question cards are in the mail',
        () {
      final f = _facts();
      final withLogs = HelpImproveFacts(
        messageDays: 5,
        mornings: morningsSummary({
          '2026-11-10': (why: MorningWhy.planned, at: null),
          '2026-11-11': (why: MorningWhy.planned, at: null),
          '2026-11-12': (why: MorningWhy.noGoodMoment, at: null),
        }),
        trialStartUtc: f.trialStartUtc,
        helpDays: f.helpDays,
        sunRuns: f.sunRuns,
        cheapRuns: f.cheapRuns,
        tips: f.tips,
        trial: 'trial over',
        notificationsAllowed: true,
        settings: f.settings!
          ..openAsks = {Settings.askHome, Settings.askAppliances}
          ..timersConfirmed = false,
        app: f.app,
      );
      final text = helpImproveText(withLogs);
      expect(text, contains('days with a message (last 14 days): 5'));
      expect(text, contains('mornings (last week): planned 2, noGoodMoment 1'));
      expect(text, contains('buy card: on Today now (trial over)'));
      expect(
          text,
          contains('question cards: open apparaten, thuis, '
              'timers confirmed no'));
      // Not read: a question mark, never a made-up number.
      final bare = helpImproveText(_facts());
      expect(bare, contains('days with a message (last 14 days): ?'));
      expect(bare, contains('mornings (last week): ?'));
      expect(bare, contains('buy card: not yet (trial not over)'));
      expect(buyCardState('bought'), 'bought');
      expect(buyCardState('free (nothing to lock)'), 'not needed');
      expect(morningsSummary({}), 'no record');
      expect(askCardsState(null), '?');
    });

    testWidgets('the new lines are read from the phone', (t) async {
      final f = await t.runAsync(collectHelpImprove);
      final text = helpImproveText(f!);
      expect(text, contains('days with a message (last 14 days): 0'));
      expect(text, contains('mornings (last week): no record'));
    });

    test('trial state in words', () {
      final now = DateTime.utc(2026, 11, 9, 12);
      expect(
          trialState(
              const Access(trialStartUtc: null, purchased: true), now),
          'bought');
      expect(
          trialState(
              const Access(
                  trialStartUtc: null, purchased: false, nothingToLock: true),
              now),
          'free (nothing to lock)');
      expect(
          trialState(
              Access(
                  trialStartUtc: DateTime.utc(2026, 11, 5), purchased: false),
              now),
          startsWith('in trial, '));
      expect(
          trialState(
              Access(trialStartUtc: DateTime.utc(2026, 5, 1), purchased: false),
              now),
          'trial over');
    });

    testWidgets('reached from Feedback en hulp; shows the numbers first',
        (t) async {
      await t.pumpWidget(_app(const FeedbackScreen()));
      await t.pumpAndSettle();
      final tile = find.byKey(const ValueKey('help_verbeteren'));
      await _show(t, tile);
      expect(find.text(S.helpVerbeterenTitel), findsOneWidget);
      await t.pumpWidget(_app(HelpImproveScreen(collect: () async => _facts())));
      await t.pumpAndSettle();
      expect(find.text(S.helpVerbeterenUitleg), findsOneWidget);
      expect(find.byKey(const ValueKey('help_getallen')), findsOneWidget);
      expect(find.textContaining('runs on own sun (since start): 14'),
          findsOneWidget);
      expect(find.byKey(const ValueKey('help_versturen')), findsOneWidget);
      // The diagnostics block has a time limit (diagnosticsTimeout): let it
      // run out so no timer is left at the end.
      await t.pump(diagnosticsTimeout);
    });

    testWidgets('the tile opens the screen', (t) async {
      await t.pumpWidget(_app(const FeedbackScreen()));
      await t.pumpAndSettle();
      final tile = find.byKey(const ValueKey('help_verbeteren'));
      await _show(t, tile);
      await t.tap(tile);
      // The phone's own numbers load in the background: no settle.
      for (var i = 0; i < 5; i++) {
        await t.pump(const Duration(milliseconds: 200));
      }
      expect(find.byType(HelpImproveScreen), findsOneWidget);
      // The diagnostics block has a time limit (diagnosticsTimeout): let it
      // run out so no timer is left at the end.
      await t.pump(diagnosticsTimeout);
    });
  });
}
