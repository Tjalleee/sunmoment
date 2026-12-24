// Fixer 50 (critical reviewers r127-r131): the purchase card's texts
// and messages.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/access_state.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget _card(Widget card) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: Scaffold(body: ListView(children: [card])),
    );

void _tall(WidgetTester t) {
  t.view.physicalSize = const Size(400, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

class _Shop implements Shop, TrialShop {
  final events = StreamController<ShopEvent>.broadcast();
  @override
  Future<String?> price() async => '€ 2,99';
  @override
  Future<StorePrice?> priceInfo() async => StorePrice('€ 2,99', 2.99, 'EUR');
  @override
  Future<bool> buy() async => true;
  @override
  Future<bool?> restore() async => false;
  @override
  Stream<ShopEvent> get changes => events.stream;
  @override
  Future<bool> trialAvailable() async => true;
  @override
  Future<bool> startTrial() async => true;
}

/// No panels and one price all day: nothing to lock.
Settings _nothingToLock() => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: false,
    contract: const Contract(kind: ContractKind.single));

void main() {
  late Shop before;
  setUp(() {
    useLanguage(AppLanguage.nl);
    _prefs();
    before = shop;
    shop = _Shop();
  });
  tearDown(() => shop = before);

  group('r131: nothing to lock', () {
    testWidgets('no trial yet: the trial is promised', (t) async {
      _tall(t);
      await t.pumpWidget(
          _card(PaywallCard(onUnlocked: () {}, settings: _nothingToLock())));
      await _settle(t);
      expect(find.text(S.gratisVoorJou(Access.trialDays)), findsOneWidget);
      expect(find.text(S.gratisVoorJouProefAl), findsNothing);
    });

    testWidgets('a trial that started: no new one is promised', (t) async {
      _tall(t);
      await t.runAsync(() => AccessStore.update((s) =>
          s.put(AccessState.trialStartF, '2026-03-01T08:00:00.000Z')));
      await t.pumpWidget(
          _card(PaywallCard(onUnlocked: () {}, settings: _nothingToLock())));
      await _settle(t);
      expect(find.text(S.gratisVoorJouProefAl), findsOneWidget);
      expect(find.text(S.gratisVoorJou(Access.trialDays)), findsNothing);
    });
  });

  testWidgets('r128: the iPhone trial offer says what Apple asks',
      (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    _tall(t);
    await t.pumpWidget(_card(PaywallCard(
        onUnlocked: () {},
        settings: Settings(
            country: Country.nl,
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            hasPanels: true))));
    await _settle(t);
    expect(find.byKey(const ValueKey('proef_aanbod')), findsOneWidget);
    expect(find.text(S.proefAppleVraagt), findsOneWidget);
    debugDefaultTargetPlatformOverride = null;
  });

  test('every language: the new and changed texts', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.gratisVoorJouProefAl.trim(), isNotEmpty, reason: l.name);
      expect(s.gratisVoorJouProefAl, isNot(s.gratisVoorJou(21)),
          reason: l.name);
      expect(s.gratisVoorJouProefAl, isNot(contains('21')), reason: l.name);
      // r128: the trial that waits names who says yes.
      expect(s.proefWachtGoedkeuring, isNot(contains('App Store')),
          reason: l.name);
    }
  });

  // r129 (P011-1): purchase results are often instructions: 10 seconds.
  test('purchase snackbars stay 10 seconds', () {
    for (final path in [
      'lib/ui/paywall.dart',
      'lib/ui/settings/full_version_group.dart',
      'lib/ui/tip_jar_row.dart',
    ]) {
      final src = File(path).readAsStringSync();
      final bars = RegExp(r'(?<![A-Za-z])(SnackBar|showSaidBar)\(').allMatches(src).length;
      expect(bars, greaterThan(0), reason: path);
      expect('duration: const Duration(seconds: 10)'.allMatches(src).length,
          greaterThanOrEqualTo(bars),
          reason: path);
    }
  });
}
