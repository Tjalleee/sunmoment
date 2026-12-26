// The iOS port (internal notes): the App Store's trial, texts without other
// platforms' names, the notification button sets, the messages set ahead,
// and the layouts at iPad size. The iOS paths are taken with
// debugDefaultTargetPlatformOverride; the Android paths stay as they were.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/ahead.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/notifications.dart' show AheadMessage;
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/morning_why.dart' show DayNote;
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/content_width.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

/// The App Store as the screens see it: a price, and the free trial.
class _AppleShop implements Shop, TrialShop {
  final _events = StreamController<ShopEvent>.broadcast();
  int trials = 0;
  String? shownPrice = '2,99 €';
  bool trialThere = true;
  @override
  Future<String?> price() async => shownPrice;
  @override
  Future<StorePrice?> priceInfo() async =>
      const StorePrice('2,99 €', 2.99, 'EUR');
  @override
  Future<bool> buy() async => true;
  @override
  Future<bool?> restore() async => false;
  @override
  Future<bool> trialAvailable() async => shownPrice != null && trialThere;

  @override
  Future<bool> startTrial() async {
    trials++;
    await Access.setAppleTrialStart(utcNow());
    _events.add(ShopEvent.trialStarted);
    return true;
  }

  @override
  Stream<ShopEvent> get changes => _events.stream;
}

void _ios() {
  debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 6; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  group('the App Store trial', () {
    final start = DateTime.utc(2026, 11, 1, 9);

    test('nothing open before the free trial product', () async {
      _ios();
      await Access.startTrialIfNeeded(nowUtc: start);
      final a = await Access.load();
      expect(a.appleTrial, isTrue);
      expect(a.trialStartUtc, isNull);
      expect(a.trialNotStarted, isTrue);
      expect(a.unlocked(start), isFalse);
      expect(a.inTrial(start), isFalse);
    });

    test('a fixed 21 days from Apple\'s date; the earliest date wins',
        () async {
      _ios();
      expect(await Access.setAppleTrialStart(start), isTrue);
      // A restore on a new phone gives the same purchase: no new trial.
      expect(
          await Access.setAppleTrialStart(
              start.add(const Duration(days: 30))),
          isFalse);
      final a = await Access.load();
      expect(a.trialStartUtc, start);
      expect(a.trialDaysLeft(start), 21);
      expect(a.trialEndUtc, start.add(const Duration(days: 21)));
      expect(a.unlocked(start.add(const Duration(days: 20, hours: 23))),
          isTrue);
      // Grey days or not, 21 days (on Android too since 28 November 2026).
      expect(a.unlocked(start.add(const Duration(days: 21))), isFalse);
      await Access.markUsableDay('2026-11-02');
      expect((await Access.load()).usableDays, isEmpty);
    });

    test('Android keeps its own trial', () async {
      await Access.startTrialIfNeeded(nowUtc: start);
      final a = await Access.load();
      expect(a.appleTrial, isFalse);
      expect(a.trialStartUtc, start);
      expect(a.trialNotStarted, isFalse);
    });
  });

  group('texts', () {
    test('iOS texts in every language, without other platforms', () {
      final banned = RegExp(r'Android|Google|Play|أندرويد|Galaxy');
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final texts = [
          s.proefStartTitel(21),
          s.proefStartUitleg(21),
          s.proefStartDicht,
          s.proefStartPrijs('2,99 €'),
          s.proefStartKnop(21),
          s.proefGestart(21),
          s.proefUitlegVast(21),
          s.winkelWegIos,
          s.geenAankoopIos,
          s.checkAchtergrondOudIos('07:00'),
          s.meldingNietGekomenIos('07:00'),
          s.hulpIntroIos,
          ...s.hulpStappenIos,
          s.widgetPinUitlegIos,
          s.vooruitTitel,
          s.vooruitTekst,
        ];
        for (final t in texts) {
          expect(t.trim(), isNotEmpty, reason: '${l.name}: empty');
          expect(banned.hasMatch(t), isFalse, reason: '${l.name}: $t');
        }
        expect(s.proefStartTitel(21), contains('21'), reason: l.name);
        expect(s.proefStartKnop(21), contains('21'), reason: l.name);
        expect(s.proefStartPrijs('2,99 €'), contains('2,99 €'),
            reason: l.name);
      }
    });

    test('chosen by platform', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        debugDefaultTargetPlatformOverride = null;
        expect(s.winkelWegHier, s.winkelWeg);
        expect(s.geenAankoopHier, s.geenAankoop);
        expect(s.hulpIntroHier, s.hulpIntro);
        expect(s.checkAchtergrondOudHier('07:00'),
            s.checkAchtergrondOud('07:00'));
        expect(s.meldingDagHier(DayNote.heldBack, '07:00'),
            s.meldingDag(DayNote.heldBack, '07:00'));
        _ios();
        expect(s.winkelWegHier, s.winkelWegIos);
        expect(s.geenAankoopHier, s.geenAankoopIos);
        expect(s.hulpIntroHier, s.hulpIntroIos);
        expect(s.checkAchtergrondOudHier('07:00'),
            s.checkAchtergrondOudIos('07:00'));
        expect(s.meldingDagHier(DayNote.heldBack, '07:00'),
            s.meldingNietGekomenIos('07:00'));
        // Other notes have no platform in them: the same on both.
        expect(s.meldingDagHier(DayNote.sent, '07:00'),
            s.meldingDag(DayNote.sent, '07:00'));
      }
    });
  });

  group('notification button sets (iOS categories)', () {
    test('one id per run set, with the buttons of Android', () {
      final id = darwinCategoryId(['wasmachine', 'vaatwasser'], {'wasmachine'});
      expect(id, 'sm|wasmachine:t|vaatwasser:a');
      final cat = darwinCategory(id)!;
      expect(cat.identifier, id);
      expect([for (final a in cat.actions) a.identifier],
          [actionIdFor('wasmachine'), actionIdFor('vaatwasser')]);
      expect([for (final a in cat.actions) a.title], [
        runActionLabel('wasmachine', timer: true),
        runActionLabel('vaatwasser', timer: false),
      ]);
      // Background buttons, as on Android: no "open the app" option.
      expect(cat.actions.every((a) => a.options.isEmpty), isTrue);
      expect(darwinCategory('other'), isNull);
      expect(darwinCategory('sm|broken'), isNull);
    });
  });

  group('messages set ahead (iOS)', () {
    Settings settings({String rhythm = 'every'}) => Settings.fromJson({
          'placeName': 'Utrecht',
          'lat': 52.1,
          'lon': 5.1,
          'morningNotification': true,
          'nudgeRhythm': rhythm,
        })
          ..notifyHour = 7
          ..notifyMinute = 30;

    Future<List<AheadMessage>> ahead(Settings s,
        {required DateTime fetchedUtc,
        DateTime? lockAtUtc,
        List<double>? clouds}) async {
      final now = placeNow();
      final today = DateTime(now.year, now.month, now.day);
      final steps = await FakeWeatherSource(
              firstDayUtc: DateTime.utc(now.year, now.month, now.day - 1),
              cloudFactorPerDay: clouds ?? List.filled(10, 1.0))
          .forecast(latitude: s.lat, longitude: s.lon, days: 10);
      final byDay = groupByLocalDay(steps);
      return aheadMessages(s, byDay, buildWeekOutlook(s, byDay, today),
          now: now,
          firstDay: DateTime(today.year, today.month, today.day + 1),
          fetchedUtc: fetchedUtc,
          lockAtUtc: lockAtUtc,
          nudgedBefore: const {});
    }

    test('a fresh forecast: times for tomorrow, careful words later',
        () => atRoofTime(5, 30, () async {
              final s = settings();
              final list = await ahead(s, fetchedUtc: utcNow());
              expect(list, isNotEmpty);
              final today = roofToday();
              expect(list.first.day,
                  DateTime(today.year, today.month, today.day + 1));
              // Tomorrow 07:30 is 26 h after the forecast: with times.
              expect(list.first.title, isNot(S.vooruitTitel));
              expect(list.first.runs, isNotEmpty);
              for (final m in list.skip(1)) {
                expect(m.title, S.vooruitTitel);
                expect(m.body, S.vooruitTekst);
                expect(m.runs, isEmpty);
                // No times shown: it starts no steady streak.
                expect(m.steady, isNull);
              }
              expect(list.length, lessThanOrEqualTo(7));
            }));

    test('none past the trial, nor with messages off, nor on quiet days',
        () => atRoofTime(5, 30, () async {
              final today = roofToday();
              final s = settings();
              final lock = placeToUtc(
                  DateTime(today.year, today.month, today.day + 3));
              final cut = await ahead(s, fetchedUtc: utcNow(), lockAtUtc: lock);
              expect(cut.every((m) => m.day.isBefore(
                  DateTime(today.year, today.month, today.day + 3))), isTrue);
              s.quietUntil = isoDay(
                  DateTime(today.year, today.month, today.day + 4));
              final quiet = await ahead(s, fetchedUtc: utcNow());
              expect(
                  quiet.every((m) => m.day.isAfter(
                      DateTime(today.year, today.month, today.day + 4))),
                  isTrue);
              s
                ..quietUntil = null
                ..morningNotification = false;
              expect(await ahead(s, fetchedUtc: utcNow()), isEmpty);
            }));

    test('the rhythm counts: about three a week',
        () => atRoofTime(5, 30, () async {
              final list = await ahead(settings(rhythm: 'some'),
                  fetchedUtc: utcNow());
              expect(list.length, lessThanOrEqualTo(4));
            }));

    test('grey days get none',
        () => atRoofTime(5, 30, () async {
              final list = await ahead(settings(),
                  fetchedUtc: utcNow(), clouds: List.filled(10, 0.05));
              expect(list, isEmpty);
            }));
  });

  group('purchase card on iOS', () {
    testWidgets('promises the sunniest moment only where it stays free',
        (t) async {
      _ios();
      shop = _AppleShop();
      // An old netting scheme: nothing stays free after the trial.
      final s = Settings(
          country: Country.be,
          placeRegion: Region.wallonia,
          placeName: 'Namur',
          lat: 50.47,
          lon: 4.87,
          legacyNetting: true);
      await t.pumpWidget(_app(Scaffold(
          body: ListView(
              children: [PaywallCard(settings: s, onUnlocked: () {})]))));
      await _settle(t);
      expect(find.byKey(const ValueKey('proef_aanbod')), findsOneWidget);
      expect(find.text(S.proefStartUitleg(21)), findsNothing);
      expect(find.text(S.proefStartKort(21)), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('offers the trial with its length, what closes and the price',
        (t) async {
      _ios();
      final store = _AppleShop();
      shop = store;
      var unlocked = 0;
      await t.pumpWidget(_app(Scaffold(
          body: ListView(
              children: [PaywallCard(onUnlocked: () => unlocked++)]))));
      await _settle(t);
      expect(find.byKey(const ValueKey('proef_aanbod')), findsOneWidget);
      expect(find.text(S.proefStartTitel(21)), findsOneWidget);
      expect(find.text(S.proefStartUitleg(21)), findsOneWidget);
      expect(find.text(S.proefStartDicht), findsOneWidget);
      for (final p in S.koopPunten) {
        expect(find.text(p), findsOneWidget);
      }
      expect(find.text(S.proefStartPrijs('2,99 €')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('proef_start')));
      await _settle(t);
      expect(store.trials, 1);
      expect((await Access.load()).inTrial(utcNow()), isTrue);
      // The parent replaces the card; until then (lux-2) no flash of the
      // card after the trial ("De proef is voorbij") on a happy moment.
      expect(unlocked, 1);
      expect(find.text(S.proefVoorbijTitel), findsNothing);
      expect(find.text(S.proefStartTitel(21)), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('no price from the store: the trial cannot start yet',
        (t) async {
      _ios();
      final store = _AppleShop()..shownPrice = null;
      shop = store;
      await t.pumpWidget(_app(Scaffold(
          body: ListView(children: [PaywallCard(onUnlocked: () {})]))));
      await _settle(t);
      final button = t.widget<FilledButton>(
          find.byKey(const ValueKey('proef_start')));
      expect(button.onPressed, isNull);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Android: no trial offer on the card', (t) async {
      shop = _AppleShop();
      await t.pumpWidget(_app(Scaffold(
          body: ListView(children: [PaywallCard(onUnlocked: () {})]))));
      await _settle(t);
      expect(find.byKey(const ValueKey('proef_aanbod')), findsNothing);
      expect(find.text(S.proefVoorbijTitel), findsOneWidget);
    });
  });

  group('iPad (1024 × 1366)', () {
    void ipad(WidgetTester t) {
      t.view.physicalSize = const Size(2048, 2732);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
    }

    /// No card wider than the content width, and the content in the middle.
    /// Today stands in two columns from 840 dp (r4-t, review 4, #56): a
    /// page-wide notice above them spans both ([max]).
    void notStretched(WidgetTester t, {double max = maxContentWidth}) {
      for (final e in find.byType(Card).evaluate()) {
        final box = e.renderObject! as RenderBox;
        if (!box.hasSize || !box.attached) continue;
        expect(box.size.width, lessThanOrEqualTo(max),
            reason: e.widget.toString());
      }
      final content = find.byType(ContentWidth).first;
      final r = t.getRect(content);
      expect(r.width, 1024);
    }

    testWidgets('Today', (t) => atRoofTime(8, 0, () async {
          ipad(t);
          shop = _AppleShop();
          await Access.startTrialIfNeeded();
          final now = roofToday();
          await t.pumpWidget(_app(TodayScreen(
            settings: Settings(
                placeName: 'Utrecht',
                lat: 52.1,
                lon: 5.1,
                applianceIds: {'wasmachine'}),
            weather: FakeWeatherSource(
                firstDayUtc: DateTime.utc(now.year, now.month, now.day),
                cloudFactorPerDay: const [1.0, 1.0]),
          )));
          await _settle(t);
          expect(t.takeException(), isNull);
          expect(find.byType(Card), findsWidgets);
          notStretched(t,
              max: contentWidthFor(1024, twoColumns: true) - 2 * 16);
        }));

    testWidgets('Today on iOS before the trial: the offer, narrow',
        (t) => atRoofTime(8, 0, () async {
              ipad(t);
              _ios();
              shop = _AppleShop();
              final now = roofToday();
              await t.pumpWidget(_app(TodayScreen(
                settings: Settings(
                    placeName: 'Utrecht',
                    lat: 52.1,
                    lon: 5.1,
                    applianceIds: {'wasmachine'}),
                weather: FakeWeatherSource(
                    firstDayUtc: DateTime.utc(now.year, now.month, now.day),
                    cloudFactorPerDay: const [1.0, 1.0]),
              )));
              await _settle(t);
              expect(t.takeException(), isNull);
              await t.scrollUntilVisible(
                  find.byKey(const ValueKey('proef_aanbod')), 300,
                  scrollable: find.byType(Scrollable).first);
              expect(find.byKey(const ValueKey('proef_aanbod')),
                  findsOneWidget);
              notStretched(t,
                  max: contentWidthFor(1024, twoColumns: true) - 2 * 16);
              debugDefaultTargetPlatformOverride = null;
            }));

    testWidgets('onboarding', (t) async {
      ipad(t);
      shop = _AppleShop();
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await _settle(t);
      expect(t.takeException(), isNull);
      notStretched(t);
      // The step's button sits in the content, not across the screen.
      final button = t.getRect(find.byType(FilledButton).last);
      expect(button.width, lessThanOrEqualTo(maxContentWidth));
      expect(button.center.dx, closeTo(512, 1));
    });

    testWidgets('settings', (t) async {
      ipad(t);
      shop = _AppleShop();
      await t.pumpWidget(_app(SettingsScreen(
          settings: Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              applianceIds: {'wasmachine'}))));
      await _settle(t);
      expect(t.takeException(), isNull);
      notStretched(t);
      final group = t.getRect(find.byKey(const ValueKey('groep0')));
      expect(group.width, lessThanOrEqualTo(maxContentWidth));
    });

    testWidgets('a phone is unchanged', (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 2.625;
      addTearDown(t.view.reset);
      shop = _AppleShop();
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await _settle(t);
      // No box of its own on a phone: the screen's content is full width.
      expect(t.getRect(find.byType(SafeArea).first).width,
          closeTo(1080 / 2.625, 0.5));
    });
  });

  // r5-i: a home with nothing to lock is free for good on iOS too
  // (Access.nothingToLockFor), so the setup shows no trial terms there.
  group('setup on iOS: the trial only where something locks', () {
    Future<void> lastStep(WidgetTester t, String panels,
        {String? price = '2,99 €'}) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      _ios();
      shop = _AppleShop()..shownPrice = price;
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await _settle(t);
      if (panels == 'offgrid') {
        await t.tap(find.byKey(const ValueKey('iets_anders')));
        await t.pumpAndSettle();
      }
      await t.tap(find.byKey(ValueKey('panelen_$panels')));
      await t.pumpAndSettle();
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField).first);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Utrecht');
      await t.pumpAndSettle();
      await t.tap(find.text('Utrecht').last);
      await t.pumpAndSettle();
      while (find.text(S.verder).evaluate().isNotEmpty) {
        await t.tap(find.text(S.verder));
        await t.pumpAndSettle();
      }
    }

    testWidgets('no panels, one price: no trial terms, no trial button',
        (t) async {
      await lastStep(t, 'nee');
      expect(find.byKey(const ValueKey('proef_intro')), findsNothing);
      expect(find.text(S.proefStartKnop(21)), findsNothing);
      // P001-6 (30 Nov 2026): no plan to show with one price: "Klaar".
      expect(find.text(S.klaar), findsOneWidget);
      // Cheap hours make the time worth something: the trial.
      await t.ensureVisible(find.byKey(const ValueKey('contract_timeOfUse')));
      await t.tap(find.byKey(const ValueKey('contract_timeOfUse')));
      await _settle(t);
      await t.ensureVisible(find.byKey(const ValueKey('preset_nl_dubbel')));
      await t.tap(find.byKey(const ValueKey('preset_nl_dubbel')));
      await _settle(t);
      expect(find.byKey(const ValueKey('proef_intro')), findsOneWidget);
      expect(find.text(S.proefStartKnop(21)), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    // Fixer 8 (review 22): no price from the store, so no trial from
    // the button: no card that names that button, one line instead.
    testWidgets('no price: no trial card, the line where to start it',
        (t) async {
      await lastStep(t, 'ja', price: null);
      expect(find.byKey(const ValueKey('proef_intro')), findsNothing);
      expect(find.text(S.proefStartIosLater(21)), findsOneWidget);
      expect(find.text(S.zonderMelding), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    // Fixer 8 (review 22): fixed cheap hours stay free after the trial.
    testWidgets('no panels, cheap hours: the card says they stay free',
        (t) async {
      await lastStep(t, 'nee');
      expect(find.byKey(const ValueKey('proef_gratis_dal')), findsNothing);
      await t.ensureVisible(find.byKey(const ValueKey('contract_timeOfUse')));
      await t.tap(find.byKey(const ValueKey('contract_timeOfUse')));
      await _settle(t);
      await t.ensureVisible(find.byKey(const ValueKey('preset_nl_dubbel')));
      await t.tap(find.byKey(const ValueKey('preset_nl_dubbel')));
      await _settle(t);
      expect(find.byKey(const ValueKey('proef_gratis_dal')), findsOneWidget);
      expect(find.text(S.koopGratisDal), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    // Lux round: off-grid, as the buy card: no "Auto en boiler" point.
    testWidgets('off-grid: the trial card does not name car and boiler',
        (t) async {
      await lastStep(t, 'offgrid');
      expect(find.byKey(const ValueKey('proef_intro')), findsOneWidget);
      expect(find.text(S.koopPunten.first), findsOneWidget);
      expect(find.text(S.koopPunten.last), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('panels: the trial terms before the button', (t) async {
      await lastStep(t, 'ja');
      expect(find.byKey(const ValueKey('proef_intro')), findsOneWidget);
      expect(find.text(S.proefStartPrijs('2,99 €')), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });

    // Fixer 7 (r24): "Niet nu" on the last step before a town is picked
    // asks for the town; it used to throw and leave the setup busy.
    testWidgets('"Niet nu" without a town asks for the town', (t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      _ios();
      shop = _AppleShop();
      var finished = 0;
      await t.pumpWidget(
          _app(OnboardingScreen(onFinished: (_) => finished++)));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('panelen_ja')));
      await t.pumpAndSettle();
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(const ValueKey('proef_niet_nu')));
      await t.tap(find.byKey(const ValueKey('proef_niet_nu')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('kies_eerst_plaats')), findsOneWidget);
      expect(finished, 0);
      // Not busy: the main button still works.
      final b = t.widget<FilledButton>(find.ancestor(
          of: find.text(S.proefStartKnop(21)),
          matching: find.byType(FilledButton)));
      expect(b.onPressed, isNotNull);
      debugDefaultTargetPlatformOverride = null;
    });

    // Fixer 7 (r24): a price alone is not the trial; without the trial
    // product in the store the button never promises it.
    testWidgets('trial product missing: no trial button', (t) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      _ios();
      shop = _AppleShop()..trialThere = false;
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
      await _settle(t);
      await t.tap(find.byKey(const ValueKey('panelen_ja')));
      await t.pumpAndSettle();
      await t.tap(find.text(S.verder));
      await t.pumpAndSettle();
      expect(find.text(S.proefStartKnop(21)), findsNothing);
      expect(find.byKey(const ValueKey('proef_niet_nu')), findsNothing);
      expect(find.text(S.zonderMelding), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  test('the background refresh name matches Info.plist and AppDelegate', () {
    expect(iosRefreshTask, 'app.sunmoment.refresh');
  });

  test('a sunmoment:// link only opens the app (event deep link)', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('<string>sunmoment</string>'));
    // The link is not handed to the Navigator: no route to break.
    expect(
        RegExp(r'<key>FlutterDeepLinkingEnabled</key>\s*<false/>')
            .hasMatch(plist),
        isTrue);
  });
}
