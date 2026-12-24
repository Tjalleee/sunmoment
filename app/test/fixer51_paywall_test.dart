// Fixer 51: the purchase card after the critical reviews (r128, r129,
// r133, r134).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/flex_load.dart' show BoilerKind;
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';

class _Shop implements Shop {
  int bought = 0;
  Completer<bool>? hold;
  final events = StreamController<ShopEvent>.broadcast();
  @override
  Future<String?> price() async => '€ 2,99';
  @override
  Future<StorePrice?> priceInfo() async => StorePrice('€ 2,99', 2.99, 'EUR');
  @override
  Future<bool> buy() {
    bought++;
    return hold?.future ?? Future.value(true);
  }

  @override
  Future<bool?> restore() async => false;
  @override
  Stream<ShopEvent> get changes => events.stream;
}

Widget _card(Widget card) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: Scaffold(body: ListView(children: [card])),
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Settings _home({bool offGrid = false}) {
  final s = Settings(
      country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);
  if (offGrid) {
    s.offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 0.5);
  }
  return s;
}

void main() {
  late _Shop s;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    s = _Shop();
    shop = s;
  });
  tearDown(() => shop = PlayShop());

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(400, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
  }

  testWidgets('r129: the banner\'s purchase sheet has a way back that '
      'does not buy', (t) async {
    tall(t);
    await t.pumpWidget(
        _card(PaywallCard(onUnlocked: () {}, banner: 'Nog 2 dagen')));
    await _settle(t);
    await t.tap(find.byKey(const ValueKey('koop_banner_knop')));
    await _settle(t);
    final back = find.byKey(const ValueKey('koop_sheet_terug'));
    expect(back, findsOneWidget);
    expect(find.text(S.terug), findsOneWidget);
    expect(t.getSize(back).height, greaterThanOrEqualTo(48));
    await t.tap(back);
    await _settle(t);
    expect(find.byKey(const ValueKey('koop_sheet_knop')), findsNothing);
    expect(s.bought, 0);
  });

  testWidgets('r134: off-grid, the list does not promise car and boiler',
      (t) async {
    tall(t);
    await t.pumpWidget(_card(PaywallCard(
        onUnlocked: () {},
        settings: _home()
          ..evPhases = 3
          ..boiler = BoilerKind.electric)));
    await _settle(t);
    expect(find.text(S.koopPunten.last), findsOneWidget);
    await t.pumpWidget(_card(PaywallCard(
        key: const ValueKey('b'),
        onUnlocked: () {},
        settings: _home(offGrid: true))));
    await _settle(t);
    expect(find.text(S.koopPunten.first), findsOneWidget);
    expect(find.text(S.koopPunten.last), findsNothing);
  });

  testWidgets('6.19.1: car and boiler point only for what the home has',
      (t) async {
    tall(t);
    Future<void> show(Settings st, String key) async {
      await t.pumpWidget(_card(PaywallCard(
          key: ValueKey(key), onUnlocked: () {}, settings: st)));
      await _settle(t);
    }

    final all = S.autoBoilerTitel(car: true, boiler: true);
    final car = S.autoBoilerTitel(car: true, boiler: false);
    final boiler = S.autoBoilerTitel(car: false, boiler: true);
    await show(_home(), 'niets');
    expect(find.text(S.koopPunten.first), findsOneWidget);
    for (final p in [all, car, boiler]) {
      expect(find.text(p), findsNothing);
    }
    await show(_home()..boiler = BoilerKind.electric, 'boiler');
    expect(find.text(boiler), findsOneWidget);
    expect(find.text(all), findsNothing);
    await show(_home()..evPhases = 1, 'auto');
    expect(find.text(car), findsOneWidget);
    expect(find.text(all), findsNothing);
  });

  testWidgets('r128: "Toch kopen" after free use lists nothing to unlock',
      (t) async {
    tall(t);
    await t.pumpWidget(_card(PaywallCard(
        showTitle: false,
        supportOnly: true,
        onUnlocked: () {},
        settings: _home())));
    await _settle(t);
    for (final p in S.koopPunten) {
      expect(find.text(p), findsNothing);
    }
    expect(find.byKey(const ValueKey('koop_gratis')), findsNothing);
    expect(find.text(S.koopOok), findsNothing);
    expect(find.text(S.koopGeeftJe), findsNothing);
    // Price, button and money back stay.
    expect(find.byKey(const ValueKey('koop_knop')), findsOneWidget);
    expect(find.byKey(const ValueKey('koop_herroeping')), findsOneWidget);
  });

  testWidgets('r133: while the store works the tapped button shows a '
      'circle, its label still read out', (t) async {
    tall(t);
    s.hold = Completer<bool>();
    await t.pumpWidget(_card(PaywallCard(onUnlocked: () {})));
    await _settle(t);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await t.tap(find.byKey(const ValueKey('koop_knop')));
    await t.pump();
    final knop = find.byKey(const ValueKey('koop_knop'));
    expect(find.descendant(
            of: knop, matching: find.byType(CircularProgressIndicator)),
        findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.descendant(of: knop, matching: find.text(S.koopKnop('€ 2,99'))),
        findsOneWidget);
    s.hold!.complete(false);
    await _settle(t);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
