// TRIAL-IOS: the owner's first iOS simulator run (no StoreKit
// configuration, no sandbox account) said "Your trial is over" right after
// the first start. On iOS the trial starts only with the App Store's free
// "21-day Trial" product (internal notes, 2b); before that the app is "not
// started yet", never "over": with the store unreachable, with the product
// missing, and with the trial on offer. Only a trial that was used up is
// over.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today.dart';

import 'helpers_clock.dart';

/// The App Store as the app sees it: [reachable] false is the simulator
/// without a StoreKit configuration (no price, no trial product);
/// [trialThere] false is the trial product missing.
class _AppStore implements Shop, TrialShop {
  final bool reachable;
  final bool trialThere;
  _AppStore({this.reachable = true, this.trialThere = true});
  @override
  Future<String?> price() async => reachable ? '€ 2,99' : null;
  @override
  Future<StorePrice?> priceInfo() async =>
      reachable ? const StorePrice('€ 2,99', 2.99, 'EUR') : null;
  @override
  Future<bool> buy() async => false;
  @override
  Future<bool?> restore() async => null;
  @override
  Stream<ShopEvent> get changes => const Stream.empty();
  @override
  Future<bool> trialAvailable() async => reachable && trialThere;
  @override
  Future<bool> startTrial() async => reachable && trialThere;
}

Settings _home() => Settings(
    country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1)
  ..applianceIds = {'wasmachine'};

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// [testWidgets] on iOS; the platform is put back before the test ends.
void _ios(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await body(t);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

void main() {
  late Shop oldShop;
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    oldShop = shop;
  });
  tearDown(() {
    usePlaceZone(null);
    debugDefaultTargetPlatformOverride = null;
    shop = oldShop;
  });

  /// A fresh install on iOS: settings saved, the start done.
  Future<Access> fresh(WidgetTester t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    final a = await t.runAsync(() async {
      await _home().save();
      await Access.startTrialIfNeeded();
      return Access.load();
    });
    return a!;
  }

  Future<void> paywall(WidgetTester t) async {
    t.view.physicalSize = const Size(400, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
        _app(Scaffold(body: ListView(children: [PaywallCard(onUnlocked: () {})]))));
    // Before anything is read: never "ended".
    expect(find.text(S.proefVoorbijTitel), findsNothing);
    await _settle(t);
  }

  void notOver(Access a) {
    expect(a.trialNotStarted, isTrue);
    expect(a.trialStartUtc, isNull);
    expect(a.lockAtUtc, isNull);
  }

  void offered(WidgetTester t, {required bool canStart}) {
    expect(find.text(S.proefVoorbijTitel), findsNothing);
    expect(find.text(S.proefStartTitel(Access.trialDays)), findsOneWidget);
    expect(find.byKey(const ValueKey('proef_aanbod')), findsOneWidget);
    expect(
        t
            .widget<FilledButton>(find.byKey(const ValueKey('proef_start')))
            .onPressed,
        canStart ? isNotNull : isNull);
  }

  _ios('fresh iOS install, store unreachable: not started, never over',
      (t) async {
    shop = _AppStore(reachable: false);
    notOver(await fresh(t));
    await paywall(t);
    offered(t, canStart: false);
    expect(find.byKey(const ValueKey('proef_winkel_weg')), findsOneWidget);
  });

  _ios('fresh iOS install, trial product missing: not started',
      (t) async {
    shop = _AppStore(trialThere: false);
    notOver(await fresh(t));
    await paywall(t);
    offered(t, canStart: false);
  });

  _ios('fresh iOS install, the trial on offer: the start button',
      (t) async {
    shop = _AppStore();
    notOver(await fresh(t));
    await paywall(t);
    offered(t, canStart: true);
    expect(find.byKey(const ValueKey('proef_winkel_weg')), findsNothing);
  });

  _ios('iOS, the trial already used: over (and only then)',
      (t) async {
    shop = _AppStore();
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await t.runAsync(() async {
      await _home().save();
      await Access.setAppleTrialStart(
          utcNow().subtract(const Duration(days: 40)));
    });
    final a = (await t.runAsync(Access.load))!;
    expect(a.trialNotStarted, isFalse);
    expect(a.unlocked(utcNow()), isFalse);
    await paywall(t);
    expect(find.text(S.proefVoorbijTitel), findsOneWidget);
    expect(find.byKey(const ValueKey('proef_aanbod')), findsNothing);
  });

  _ios('iOS, the trial started two days ago: open', (t) async {
    shop = _AppStore();
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await t.runAsync(() async {
      await _home().save();
      await Access.setAppleTrialStart(
          utcNow().subtract(const Duration(days: 2)));
    });
    final a = (await t.runAsync(Access.load))!;
    expect(a.inTrial(utcNow()), isTrue);
  });

  _ios('Today on a grey first day on iOS: no "Your trial is over"',
      (t) => atRoofTime(8, 0, () async {
            shop = _AppStore(reachable: false);
            await fresh(t);
            t.view.physicalSize = const Size(1080, 5000);
            t.view.devicePixelRatio = 2.5;
            addTearDown(t.view.reset);
            final now = roofToday();
            await t.pumpWidget(_app(TodayScreen(
              settings: _home(),
              weather: FakeWeatherSource(
                  firstDayUtc: DateTime.utc(now.year, now.month, now.day),
                  cloudFactorPerDay: const [0.05, 0.05]),
            )));
            await _settle(t);
            expect(find.byKey(const ValueKey('proef_voorbij_grijs')),
                findsNothing);
            expect(find.text(S.proefVoorbijGrijs), findsNothing);
            expect(find.text(S.proefVoorbijTitel), findsNothing);
            expect(find.byType(PaywallCard), findsWidgets);
            debugDefaultTargetPlatformOverride = null;
          }));
}
