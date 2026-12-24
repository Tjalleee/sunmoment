// free1 (owner, 23 November 2026): "free on request" (kFreeOnRequest) and
// the tip jar switched on (kTipJar), also in Settings "SunMoment volledig".
import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/billing/tip_jar.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/start_over.dart';
import 'package:sunmoment/feedback/help_improve.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/tip_jar_row.dart';

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Settings _utrecht() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timerMaxAheadHours: 24,
    timersConfirmed: true);

Future<void> _settle(WidgetTester t, [int n = 10]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// A trial that ended long ago (a calendar trial: no usable days kept).
Future<void> _trialOver() => AccessStore.update(
    (s) => s.put(AccessState.trialStartF, '2026-03-01T08:00:00.000Z'));

/// A trial that started now.
Future<void> _inTrial() => AccessStore.update(
    (s) => s.put(AccessState.trialStartF, utcNow().toIso8601String()));

/// A shop that records what was asked of it, with or without tips.
class _Shop implements Shop, TipShop {
  _Shop({this.tip1, this.big});
  final TipOffer? tip1;

  /// The big tip (owner, 28 November 2026); none by default.
  final TipOffer? big;

  /// What [tip] does: null opens the sheet (true); otherwise its future,
  /// which may be false or throw.
  Future<bool> Function()? tipResult;
  final calls = <String>[];
  final events = StreamController<ShopEvent>.broadcast();
  final tipEvents = StreamController<ShopEvent>.broadcast();
  @override
  Future<String?> price() async => '€ 4,99';
  @override
  Future<StorePrice?> priceInfo() async => const StorePrice('€ 4,99', 4.99, 'EUR');
  @override
  Future<bool> buy() async {
    calls.add('buy');
    return true;
  }

  @override
  Future<bool?> restore() async {
    calls.add('restore');
    return false;
  }

  @override
  Stream<ShopEvent> get changes => events.stream;
  @override
  Future<TipOffer?> tipOffer() async => tip1;
  @override
  Future<bool> tip(int quantity) async {
    calls.add('tip:$quantity');
    return tipResult == null ? true : tipResult!();
  }

  @override
  Future<TipOffer?> bigTipOffer() async => big;
  @override
  Future<bool> bigTip() async {
    calls.add('groot');
    return tipResult == null ? true : tipResult!();
  }

  @override
  Stream<ShopEvent> get tipChanges => tipEvents.stream;
}

/// Counts every HTTP client the app would make: nothing may go out.
class _NoNet extends HttpOverrides {
  int made = 0;
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    made++;
    return super.createHttpClient(context);
  }
}

/// The tip as the App Store gives it: the stepper goes to 10.
const _apple = TipOffer(StorePrice('€ 0,99', 0.99, 'EUR'),
    maxQuantity: kAppleTipMaxQuantity);

/// The tip as Google Play gives it: the app cannot pass a quantity.
const _play = TipOffer(StorePrice('€ 0,99', 0.99, 'EUR'),
    storePicksQuantity: true);

void main() {
  late Shop before;
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    _prefs();
    before = shop;
  });
  tearDown(() {
    shop = before;
    freeOnRequestEnabled = kFreeOnRequest;
    usePlaceZone(null);
  });

  group('the flags', () {
    test('free on request and the tip jar are on, one tip product', () {
      expect(kFreeOnRequest, isTrue);
      expect(freeOnRequestEnabled, isTrue);
      expect(kTipJar, isTrue);
      // Owner, 23 November 2026: one € 0,99 tip, "plussed" up to 100;
      // 28 November 2026: and one big tip of € 4,99, always one.
      expect(tipProductId, 'sunmoment_fooi_mini');
      expect(bigTipProductId, 'sunmoment_fooi_groot');
      expect(tipProductIds, ['sunmoment_fooi_mini', 'sunmoment_fooi_groot']);
      expect(kTipMaxQuantity, 100);
      expect(kAppleTipMaxQuantity, 10);
    });
  });

  group('Access: free on request counts as the full version', () {
    test('unlocked, no trial, no lock; not a purchase', () {
      final start = DateTime.utc(2026, 3, 1, 8);
      final now = DateTime.utc(2026, 11, 23, 10);
      final over = Access(trialStartUtc: start, purchased: false);
      expect(over.unlocked(now), isFalse);
      final free = Access(
          trialStartUtc: start, purchased: false, freeOnRequest: true);
      expect(free.full, isTrue);
      expect(free.purchased, isFalse);
      expect(free.unlocked(now), isTrue);
      expect(free.inTrial(now), isFalse);
      expect(free.lockAtUtc, isNull);
      // iOS before the trial: no trial offer once free was chosen.
      const ios = Access(
          trialStartUtc: null,
          purchased: false,
          appleTrial: true,
          freeOnRequest: true);
      expect(ios.trialNotStarted, isFalse);
      expect(ios.unlocked(now), isTrue);
    });

    test('stored on this phone under its own key; survives a reload', () async {
      await _trialOver();
      expect((await Access.load()).unlocked(utcNow()), isFalse);
      await Access.chooseFreeOnRequest();
      final a = await Access.load();
      expect(a.freeOnRequest, isTrue);
      expect(a.unlocked(utcNow()), isTrue);
      expect(a.purchased, isFalse);
      // Its own key, outside access_v2 (the trial's store is unchanged).
      expect(await SharedPreferencesAsync().getBool(Access.freeOnRequestKey),
          isTrue);
      expect((await AccessStore.read()).toJson().containsKey('free'), isFalse);
      // A new read (as after a restart) still has it.
      expect(await Access.freeOnRequestChosen(), isTrue);
    });

    test('"Alles wissen" wipes it; the purchase and trial stay', () {
      expect(keptOnStartOver(Access.freeOnRequestKey), isFalse);
      expect(ownNewerStoreKey(Access.freeOnRequestKey), isTrue);
      expect(keptOnStartOver(AccessStore.key), isTrue);
    });

    test('the feedback message never names the choice', () {
      final now = DateTime.utc(2026, 11, 23, 10);
      final free = Access(
          trialStartUtc: DateTime.utc(2026, 3, 1),
          purchased: false,
          freeOnRequest: true);
      expect(trialState(free, now), 'full version');
      expect(buyCardState('full version'), 'not needed');
    });
  });

  group('the purchase card after the trial', () {
    Future<bool> pump(WidgetTester t, {bool over = true}) async {
      t.view.physicalSize = const Size(400, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var unlocked = false;
      await t.runAsync(over ? _trialOver : _inTrial);
      await t.pumpWidget(_app(Scaffold(
          body: ListView(children: [
        PaywallCard(
            showTitle: over,
            onUnlocked: () => unlocked = true,
            settings: _utrecht()),
      ]))));
      await _settle(t);
      return unlocked;
    }

    testWidgets('flag on: the quiet button under the buy button',
        (t) async {
      shop = _Shop();
      await pump(t);
      expect(find.text(S.gratisVragenKnop), findsOneWidget);
      final buy = t.getTopLeft(find.byKey(const ValueKey('koop_knop')));
      final free = t.getTopLeft(find.byKey(const ValueKey('gratis_vragen')));
      expect(free.dy, greaterThan(buy.dy));
      // A text button, not a second filled one.
      expect(
          find.ancestor(
              of: find.text(S.gratisVragenKnop),
              matching: find.byType(TextButton)),
          findsOneWidget);
    });

    testWidgets('flag off: no such button', (t) async {
      freeOnRequestEnabled = false;
      shop = _Shop();
      await pump(t);
      expect(find.byKey(const ValueKey('koop_knop')), findsOneWidget);
      expect(find.text(S.gratisVragenKnop), findsNothing);
    });

    testWidgets('not during the trial', (t) async {
      shop = _Shop();
      await pump(t, over: false);
      expect(find.text(S.gratisVragenKnop), findsNothing);
    });

    testWidgets('"Terug" keeps everything as it was; "Gratis gebruiken" '
        'opens the app, sends nothing', (t) async {
      final store = _Shop();
      shop = store;
      var unlocked = false;
      // Fixer 50 (r127): the choice plans the messages and the widget
      // again, as a purchase does (the pipeline itself is not run here).
      var replans = 0;
      final replanBefore = replanAfterFree;
      replanAfterFree = () async => replans++;
      addTearDown(() => replanAfterFree = replanBefore);
      t.view.physicalSize = const Size(400, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.runAsync(_trialOver);
      await t.pumpWidget(_app(Scaffold(
          body: ListView(children: [
        PaywallCard(onUnlocked: () => unlocked = true, settings: _utrecht()),
      ]))));
      await _settle(t);

      await t.tap(find.byKey(const ValueKey('gratis_vragen')));
      await t.pumpAndSettle();
      expect(find.text(S.gratisVragenTitel), findsOneWidget);
      expect(find.text(S.gratisVragenUitleg), findsOneWidget);
      expect(find.text(S.gratisVragenUitleg2), findsOneWidget);
      expect(find.text(S.gratisVragenJa), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('gratis_terug')));
      await t.pumpAndSettle();
      expect(find.text(S.gratisVragenTitel), findsNothing);
      expect(await t.runAsync(Access.freeOnRequestChosen), isFalse);
      expect(unlocked, isFalse);
      expect(replans, 0);

      final net = _NoNet();
      await HttpOverrides.runZoned(() async {
        await t.tap(find.byKey(const ValueKey('gratis_vragen')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('gratis_ja')));
        await _settle(t);
      }, createHttpClient: net.createHttpClient);
      expect(unlocked, isTrue);
      expect(replans, 1);
      expect(await t.runAsync(Access.freeOnRequestChosen), isTrue);
      expect(
          (await t.runAsync(() => Access.load()))!.unlocked(utcNow()), isTrue);
      expect(find.text(S.gratisGekozenKort), findsOneWidget); // the message
      // Nothing asked of the store, nothing over the network.
      expect(store.calls, isEmpty);
      expect(net.made, 0);
    });
  });

  group('Settings, "SunMoment volledig"', () {
    setUp(() => SettingsAccordion.debugAllOpen = true);
    tearDown(() => SettingsAccordion.debugAllOpen = false);

    Future<void> settings(WidgetTester t) async {
      t.view.physicalSize = const Size(1080, 9000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      await t.pumpWidget(
          _app(SettingsScreen(settings: _utrecht(), openFull: true)));
      await _settle(t, 16);
    }

    testWidgets('free: the line, "Toch kopen" and the tip jar', (t) async {
      shop = _Shop(tip1: _apple);
      await t.runAsync(() async {
        await _trialOver();
        await Access.chooseFreeOnRequest();
      });
      await settings(t);
      final group = find.byKey(const ValueKey('groep6'));
      Finder inGroup(Finder f) => find.descendant(of: group, matching: f);
      expect(inGroup(find.text(S.gratisGekozen)), findsOneWidget);
      expect(inGroup(find.byKey(const ValueKey('toch_kopen'))), findsOneWidget);
      expect(inGroup(find.byType(PaywallCard)), findsNothing);
      // The tip jar, with the store's prices.
      expect(inGroup(find.text(S.fooiUitleg)), findsOneWidget);
      expect(inGroup(find.text(S.fooiKnop('€\u00A00,99'))), findsOneWidget);
      // "Toch kopen": the normal purchase card, without the free offer.
      final part = find.byKey(const ValueKey('gratis_gekozen'));
      final before = t.getSize(part).height;
      await t.tap(inGroup(find.byKey(const ValueKey('toch_kopen'))));
      await t.pump();
      await t.pump(const Duration(milliseconds: 1));
      final first = t.getSize(part).height;
      await _settle(t);
      final after = t.getSize(part).height;
      // LUX-3: the card grows in, not in one frame.
      expect(after, greaterThan(before + 100));
      expect(first, lessThan(before + (after - before) / 2));
      expect(inGroup(find.byType(PaywallCard)), findsOneWidget);
      expect(inGroup(find.byKey(const ValueKey('koop_knop'))), findsOneWidget);
      expect(inGroup(find.text(S.gratisVragenKnop)), findsNothing);
    });

    testWidgets('bought: the tip jar too', (t) async {
      shop = _Shop(tip1: _play);
      await t.runAsync(() => Access.setPurchased(true));
      await settings(t);
      final group = find.byKey(const ValueKey('groep6'));
      expect(
          find.descendant(of: group, matching: find.text(S.gekocht)),
          findsOneWidget);
      expect(
          find.descendant(
              of: group, matching: find.text(S.fooiKnop('€\u00A00,99'))),
          findsOneWidget);
      expect(find.text(S.gratisGekozen), findsNothing);
    });

    testWidgets('no tips in the store: the tip line hides itself',
        (t) async {
      shop = _Shop();
      await t.runAsync(() async {
        await _trialOver();
        await Access.chooseFreeOnRequest();
      });
      await settings(t);
      expect(find.text(S.gratisGekozen), findsOneWidget);
      expect(find.byType(TipJarRow), findsOneWidget);
      expect(find.text(S.fooiUitleg), findsNothing);
      expect(find.byKey(const ValueKey('fooi_geven')), findsNothing);
    });
  });

  group('the tip jar: one tip, plussed up to the store\'s limit', () {
    Future<_Shop> row(WidgetTester t, TipOffer offer) async {
      final s = _Shop(tip1: offer);
      shop = s;
      await t.pumpWidget(_app(const Scaffold(body: TipJarRow())));
      await _settle(t, 4);
      return s;
    }

    testWidgets('iOS: − N +, the total from the store\'s price, at most 10',
        (t) async {
      final s = await row(t, _apple);
      expect(find.text(S.fooiUitleg), findsOneWidget);
      expect(find.text('1'), findsOneWidget);
      expect(find.text(S.fooiKnop('€\u00A00,99')), findsOneWidget);
      // − is off at 1.
      expect(t.widget<IconButton>(find.byKey(const ValueKey('fooi_min')))
          .onPressed, isNull);
      await t.tap(find.byKey(const ValueKey('fooi_plus')));
      await t.tap(find.byKey(const ValueKey('fooi_plus')));
      await t.pump();
      expect(find.text('3'), findsOneWidget);
      expect(find.text(S.fooiKnop('€\u00A02,97')), findsOneWidget);
      for (var i = 0; i < 20; i++) {
        final plus = find.byKey(const ValueKey('fooi_plus'));
        if (t.widget<IconButton>(plus).onPressed == null) break;
        await t.tap(plus);
        await t.pump();
      }
      expect(find.text('10'), findsOneWidget);
      expect(find.text(S.fooiKnop('€\u00A09,90')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('fooi_min')));
      await t.pump();
      expect(find.text(S.fooiKnop('€\u00A08,91')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('fooi_geven')));
      await t.pump();
      expect(s.calls, ['tip:9']);
      // Thanks after a bought event, in the same place.
      s.tipEvents.add(ShopEvent.bought);
      await t.pump();
      expect(find.byKey(const ValueKey('fooi_dank')), findsOneWidget);
    });

    testWidgets('the stepper can be read and used by a screen reader',
        (t) async {
      final h = t.ensureSemantics();
      await row(t, _apple);
      expect(find.bySemanticsLabel(S.fooiMeer), findsOneWidget);
      expect(find.bySemanticsLabel(S.fooiMinder), findsOneWidget);
      expect(find.bySemanticsLabel(S.fooiAantal), findsOneWidget);
      // 48 dp targets.
      for (final k in ['fooi_min', 'fooi_plus']) {
        final size = t.getSize(find.byKey(ValueKey(k)));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      h.dispose();
    });

    testWidgets('large text: no overflow', (t) async {
      final s = _Shop(tip1: _apple);
      shop = s;
      t.view.physicalSize = const Size(320 * 3, 640 * 3);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await t.pumpWidget(MediaQuery(
          data: const MediaQueryData(
              size: Size(320, 640), textScaler: TextScaler.linear(2)),
          child: _app(const Scaffold(
              body: SingleChildScrollView(child: TipJarRow())))));
      await _settle(t, 4);
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('fooi_geven')), findsOneWidget);
    });

    testWidgets('Android: one button; Google Play\'s sheet asks how many',
        (t) async {
      final s = await row(t, _play);
      expect(find.byKey(const ValueKey('fooi_plus')), findsNothing);
      expect(find.text(S.fooiKnop('€\u00A00,99')), findsOneWidget);
      expect(find.text(S.fooiAantalInPlay), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('fooi_geven')));
      await t.pump();
      expect(s.calls, ['tip:1']);
    });

    testWidgets('P042-0: a store that fails says so; no second sheet',
        (t) async {
      final s = await row(t, _play);
      final slow = Completer<bool>();
      s.tipResult = () => slow.future;
      await t.tap(find.byKey(const ValueKey('fooi_geven')));
      await t.pump();
      // Busy: the button is off, so a double tap opens nothing more.
      expect(t.widget<OutlinedButton>(find.byKey(const ValueKey('fooi_geven')))
          .onPressed, isNull);
      slow.complete(false);
      await t.pump();
      await t.pump();
      expect(s.calls, ['tip:1']);
      expect(find.text(S.winkelWegHier), findsOneWidget);
      expect(t.widget<OutlinedButton>(find.byKey(const ValueKey('fooi_geven')))
          .onPressed, isNotNull);
      // A store that throws: no crash, the same calm line.
      s.tipResult = () => Future<bool>.error(StateError('billing lost'));
      await t.tap(find.byKey(const ValueKey('fooi_geven')));
      await t.pump();
      await t.pump();
      expect(t.takeException(), isNull);
      // A pending payment: a quiet line, and no second tip until it ends.
      s.tipResult = null;
      s.tipEvents.add(ShopEvent.pending);
      await t.pump();
      expect(find.byKey(const ValueKey('fooi_bezig')), findsOneWidget);
      expect(t.widget<OutlinedButton>(find.byKey(const ValueKey('fooi_geven')))
          .onPressed, isNull);
      s.tipEvents.add(ShopEvent.failed);
      await t.pump();
      expect(find.byKey(const ValueKey('fooi_bezig')), findsNothing);
      expect(t.widget<OutlinedButton>(find.byKey(const ValueKey('fooi_geven')))
          .onPressed, isNotNull);
    });

    testWidgets('owner, 28 Nov 2026: a big tip of the store\'s price, one',
        (t) async {
      const big = TipOffer(StorePrice('€ 4,99', 4.99, 'EUR'));
      // Android: two buttons side by side, Play's line under them.
      shop = _Shop(tip1: _play, big: big);
      await t.pumpWidget(_app(const Scaffold(body: TipJarRow())));
      await _settle(t, 4);
      final s = shop as _Shop;
      expect(find.text(S.fooiKnop('€\u00A00,99')), findsOneWidget);
      expect(find.text(S.fooiKnop('€\u00A04,99')), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('fooi_groot')));
      await t.pump();
      expect(s.calls, ['groot']);
      // A pending payment: both buttons off.
      s.tipEvents.add(ShopEvent.pending);
      await t.pump();
      for (final k in ['fooi_geven', 'fooi_groot']) {
        expect(t.widget<OutlinedButton>(find.byKey(ValueKey(k))).onPressed,
            isNull);
      }
      s.tipEvents.add(ShopEvent.bought);
      await t.pump();
      expect(find.byKey(const ValueKey('fooi_dank')), findsOneWidget);
    });

    testWidgets('iOS: the stepper on its own line; nothing moves',
        (t) async {
      const big = TipOffer(StorePrice('€ 4,99', 4.99, 'EUR'));
      final s = _Shop(tip1: _apple, big: big);
      shop = s;
      await t.pumpWidget(_app(const Scaffold(body: TipJarRow())));
      await _settle(t, 4);
      Rect at(String k) => t.getRect(find.byKey(ValueKey(k)));
      final small = at('fooi_geven');
      final groot = at('fooi_groot');
      // One line, two equal halves, the stepper above them.
      expect(small.top, groot.top);
      expect(small.width, groot.width);
      expect(groot.left - small.right, 8);
      expect(at('fooi_stepper').bottom, lessThanOrEqualTo(small.top));
      for (var i = 0; i < 20; i++) {
        final plus = find.byKey(const ValueKey('fooi_plus'));
        if (t.widget<IconButton>(plus).onPressed == null) break;
        await t.tap(plus);
        await t.pump();
      }
      // The stepper changes only the small tip, and moves nothing.
      expect(find.text(S.fooiKnop('€\u00A09,90')), findsOneWidget);
      expect(find.text(S.fooiKnop('€\u00A04,99')), findsOneWidget);
      expect(at('fooi_geven'), small);
      expect(at('fooi_groot'), groot);
      // Busy and pending: the same places.
      final slow = Completer<bool>();
      s.tipResult = () => slow.future;
      await t.tap(find.byKey(const ValueKey('fooi_groot')));
      await t.pump();
      expect(s.calls, ['groot']);
      expect(t.widget<OutlinedButton>(find.byKey(const ValueKey('fooi_geven')))
          .onPressed, isNull);
      expect(at('fooi_geven'), small);
      expect(at('fooi_groot'), groot);
      slow.complete(true);
      s.tipEvents.add(ShopEvent.pending);
      await t.pump();
      await t.pump();
      expect(at('fooi_geven'), small);
      expect(at('fooi_groot'), groot);
    });

    testWidgets('each button only when the store gives its price',
        (t) async {
      const big = TipOffer(StorePrice('€ 4,99', 4.99, 'EUR'));
      shop = _Shop(big: big);
      await t.pumpWidget(_app(const Scaffold(body: TipJarRow())));
      await _settle(t, 4);
      expect(find.byKey(const ValueKey('fooi_geven')), findsNothing);
      expect(find.byKey(const ValueKey('fooi_aantal_play')), findsNothing);
      expect(find.text(S.fooiKnop('€\u00A04,99')), findsOneWidget);
      expect(find.text(S.fooiUitleg), findsOneWidget);
      // Alone, the big tip keeps its own half: the end side.
      final alone = t.getRect(find.byKey(const ValueKey('fooi_groot')));
      expect(alone.right, 800);
      expect(alone.width, (800 - 8) / 2);
      await t.pumpWidget(const SizedBox());
      shop = _Shop(tip1: _play);
      await t.pumpWidget(_app(const Scaffold(body: TipJarRow())));
      await _settle(t, 4);
      expect(find.byKey(const ValueKey('fooi_groot')), findsNothing);
      expect(find.byKey(const ValueKey('fooi_geven')), findsOneWidget);
      final first = t.getRect(find.byKey(const ValueKey('fooi_geven')));
      expect(first.left, 0);
      expect(first.width, (800 - 8) / 2);
      await t.pumpWidget(const SizedBox());
      shop = _Shop();
      await t.pumpWidget(_app(const Scaffold(body: TipJarRow())));
      await _settle(t, 4);
      expect(find.text(S.fooiUitleg), findsNothing);
    });

    testWidgets('owner, 28 Nov 2026: 8 above and below the button',
        (t) async {
      final s = _Shop(tip1: _play);
      shop = s;
      await t.pumpWidget(_app(const Scaffold(body: TipJarRow())));
      await _settle(t, 4);
      s.tipEvents.add(ShopEvent.pending);
      await _settle(t, 1);
      final text = t.getRect(find.text(S.fooiUitleg));
      final button = t.getRect(find.byKey(const ValueKey('fooi_geven')));
      final play = t.getRect(find.byKey(const ValueKey('fooi_aantal_play')));
      final busy = t.getRect(find.byKey(const ValueKey('fooi_bezig')));
      expect(button.top - text.bottom, 8);
      expect(play.top - button.bottom, 8);
      expect(busy.top - play.bottom, 4);
    });

    for (final (name, dir, scale) in [
      ('large text', TextDirection.ltr, 2.0),
      ('RTL', TextDirection.rtl, 1.0),
      ('RTL, large text', TextDirection.rtl, 2.0),
    ]) {
      for (final offer in [_apple, _play]) {
        testWidgets(
            'both tips, $name, ${offer == _apple ? 'iOS' : 'Android'}: '
            'no overflow, still one line', (t) async {
          shop = _Shop(
              tip1: offer,
              big: const TipOffer(StorePrice('€ 4,99', 4.99, 'EUR')));
          if (dir == TextDirection.rtl) useLanguage(AppLanguage.ar);
          addTearDown(() => useLanguage(AppLanguage.nl));
          t.view.physicalSize = const Size(320 * 3, 640 * 3);
          t.view.devicePixelRatio = 3;
          addTearDown(t.view.reset);
          await t.pumpWidget(MediaQuery(
              data: MediaQueryData(
                  size: const Size(320, 640),
                  textScaler: TextScaler.linear(scale)),
              child: _app(Directionality(
                  textDirection: dir,
                  child: const Scaffold(
                      body: SingleChildScrollView(
                          child: Padding(
                              padding: EdgeInsets.all(16),
                              child: TipJarRow())))))));
          await _settle(t, 4);
          expect(t.takeException(), isNull);
          final small = t.getRect(find.byKey(const ValueKey('fooi_geven')));
          final groot = t.getRect(find.byKey(const ValueKey('fooi_groot')));
          for (final r in [small, groot]) {
            expect(r.left, greaterThanOrEqualTo(16));
            expect(r.right, lessThanOrEqualTo(304));
          }
          // One line, equal halves; in RTL read from the right, the small
          // tip first.
          expect(small.top, groot.top);
          expect(small.height, groot.height);
          expect(small.width, groot.width);
          if (dir == TextDirection.rtl) {
            expect(groot.right, lessThan(small.left));
          } else {
            expect(small.right, lessThan(groot.left));
          }
        });
      }
    }

    test('the total: whole cents, the store\'s currency, never a fixed €',
        () {
      // P060-4: one count is written the app's way too.
      expect(tipTotal(const StorePrice('US\$0.99', 0.99, 'USD'), 1),
          allOf(contains('0,99'), contains('USD')));
      expect(tipTotal(const StorePrice('€ 0,99', 0.99, 'EUR'), 1),
          '€ 0,99');
      expect(tipTotal(const StorePrice('€ 0,99', 0.99, 'EUR'), 100),
          '€\u00A099,00');
      expect(tipTotal(const StorePrice('US\$0.99', 0.99, 'USD'), 7),
          allOf(contains('6,93'), contains('USD')));
      expect(tipTotal(const StorePrice('¥160', 160, 'JPY'), 3),
          allOf(contains('480'), isNot(contains(','))));
      useLanguage(AppLanguage.en);
      expect(tipTotal(const StorePrice('€0.99', 0.99, 'EUR'), 3), '€2.97');
    });
  });

  test('every language has the new texts', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final text in [
        s.gratisVragenKnop,
        s.gratisVragenTitel,
        s.gratisVragenUitleg,
        s.gratisVragenUitleg2,
        s.gratisVragenJa,
        s.gratisGekozen,
        s.gratisGekozenKort,
        s.tochKopen,
        s.fooiKnop('€ 2,97'),
        s.fooiMinder,
        s.fooiMeer,
        s.fooiAantal,
        s.fooiAantalInPlay,
      ]) {
        expect(text.trim(), isNotEmpty, reason: '$l');
      }
      expect(s.fooiKnop('X9'), contains('X9'), reason: '$l');
      if (l != AppLanguage.nl) {
        expect(s.gratisVragenUitleg, isNot(Strings.of(AppLanguage.nl).gratisVragenUitleg),
            reason: '$l');
      }
    }
  });
}
