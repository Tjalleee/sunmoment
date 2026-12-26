// Calm screens outside Today: the start, Settings, the household screen
// and the purchase card. Nothing jumps in one frame, what was tapped stays
// in place, and a wait is visible.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/auto_backup.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/sync.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings/auto_backup_tile.dart';
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/off_grid_card.dart';

import 'auto_backup_test.dart' show FakeFolder, fakeFile;
import 'huishouden_test.dart' show Phone;

Finder _key(String k) => find.byKey(ValueKey(k));

Widget _app(Widget home,
        {double text = 1,
        TextDirection dir = TextDirection.ltr,
        bool still = false}) =>
    MaterialApp(
      theme: buildTheme(Brightness.light),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(text), disableAnimations: still),
          child: Directionality(textDirection: dir, child: child!)),
      home: home,
    );

void _small(WidgetTester t, [double height = 640, double width = 360]) {
  t.view.physicalSize = Size(width * 2, height * 2);
  t.view.devicePixelRatio = 2;
  addTearDown(t.view.reset);
}

Future<void> _settle(WidgetTester t, [int n = 6]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 80));
  }
}

/// Where [f] stands on every frame of the next 400 ms.
Future<List<double>> _path(WidgetTester t, Finder f) async {
  final ys = <double>[];
  for (var i = 0; i < 26; i++) {
    await t.pump(Duration(milliseconds: i == 0 ? 0 : 16));
    ys.add(t.getTopLeft(f).dy);
  }
  return ys;
}

double _step(List<double> ys) {
  var most = 0.0;
  for (var i = 1; i < ys.length; i++) {
    final d = (ys[i] - ys[i - 1]).abs();
    if (d > most) most = d;
  }
  return most;
}

Settings _utrecht() => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    panels: 12,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timersConfirmed: true);

class _Shop implements Shop {
  final Completer<String?> answer = Completer();
  final events = StreamController<ShopEvent>.broadcast();
  @override
  Stream<ShopEvent> get changes => events.stream;
  @override
  Future<String?> price() => answer.future;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadWorldPlaces);
  setUp(() {
    SettingsAccordion.debugAllOpen = false;
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
    resetSyncThrottle();
  });

  group('the start', () {
    Future<void> open(WidgetTester t,
        {double text = 1,
        TextDirection dir = TextDirection.ltr,
        bool still = false}) async {
      t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
      addTearDown(t.platformDispatcher.clearLocaleTestValue);
      await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {}),
          text: text, dir: dir, still: still));
      await _settle(t);
    }

    Future<void> next(WidgetTester t) async {
      await t.tap(find.byWidgetPredicate((w) => w is FilledButton).last);
      await _settle(t);
    }

    testWidgets('the band waits for the answer on the first step', (t) async {
      _small(t, 1400);
      await open(t);
      double band() => t
          .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator).first)
          .value!;
      final start = band();
      await t.ensureVisible(_key('iets_anders'));
      await t.pump();
      await t.tap(_key('iets_anders'));
      await _settle(t, 5);
      for (final k in ['panelen_offgrid', 'panelen_nee', 'panelen_ja']) {
        await t.ensureVisible(_key(k));
        await t.pump();
        await t.tap(_key(k));
        await _settle(t, 5);
        expect(band(), moreOrLessEquals(start, epsilon: 0.001), reason: k);
      }
      await next(t);
      expect(band(), greaterThan(start + 0.1));
    });

    for (final (text, dir) in [
      (1.0, TextDirection.ltr),
      (1.6, TextDirection.rtl)
    ]) {
      testWidgets('language and country open calmly and stay open ($text)',
          (t) async {
        _small(t, 1400);
        await open(t, text: text, dir: dir);
        // What stands under the block.
        final ja = _key('al_elders');
        await t.ensureVisible(_key('taal_land_wijzig'));
        await t.pump();
        await t.tap(_key('taal_land_wijzig'));
        final ys = await _path(t, ja);
        expect((ys.last - ys.first).abs(), greaterThan(60));
        expect(_step(ys), lessThan((ys.last - ys.first).abs() * 0.4));
        expect(_key('taal_land_regel'), findsNothing);
      });
    }

    testWidgets('with less movement it is there at once', (t) async {
      _small(t, 1400);
      await open(t, still: true);
      await t.ensureVisible(_key('taal_land_wijzig'));
      await t.pump();
      await t.tap(_key('taal_land_wijzig'));
      final ys = await _path(t, _key('al_elders'));
      expect(_step(ys.sublist(1)), 0);
    });

    testWidgets('a price from the store leaves the typed town alone',
        (t) async {
      _small(t, 1400);
      final old = shop;
      addTearDown(() => shop = old);
      final fake = _Shop();
      shop = fake;
      await open(t);
      await t.ensureVisible(_key('panelen_ja'));
      await t.pump();
      await t.tap(_key('panelen_ja'));
      await _settle(t, 2);
      await next(t);
      final before = t.state(find.byType(PlacePicker));
      await t.enterText(find.byType(TextField).first, 'Zeewo');
      await _settle(t, 2);
      // The full version came back (bought before): the line about the
      // trial goes.
      expect(_key('proef_regel'), findsOneWidget);
      await t.runAsync(() => Access.setPurchased(true));
      fake.events.add(ShopEvent.bought);
      await _settle(t);
      expect(_key('proef_regel'), findsNothing);
      expect(t.state(find.byType(PlacePicker)), same(before));
      expect(find.text('Zeewo'), findsOneWidget);
    });

    testWidgets('the contract question opens first, then the page moves once',
        (t) async {
      _small(t);
      await open(t);
      await t.scrollUntilVisible(_key('panelen_nee'), 100,
          scrollable: find.byType(Scrollable).first);
      await t.tap(_key('panelen_nee'));
      await _settle(t, 2);
      await next(t);
      await t.enterText(find.byType(TextField).first, 'Zeewolde');
      await _settle(t, 2);
      await t.testTextInput.receiveAction(TextInputAction.search);
      final position =
          t.state<ScrollableState>(find.byType(Scrollable).first).position;
      final at = <double>[];
      for (var i = 0; i < 60; i++) {
        await t.pump(Duration(milliseconds: i == 0 ? 0 : 16));
        at.add(position.pixels);
      }
      expect(_key('start_contract_onder_plaats'), findsOneWidget);
      // Still while it opens, then one way, never in one frame.
      expect(at.take(17).toSet(), hasLength(1), reason: '$at');
      expect(at.last, greaterThan(at.first + 40), reason: '$at');
      expect(_step(at), lessThan((at.last - at.first) * 0.5));
      for (var i = 1; i < at.length; i++) {
        expect(at[i], greaterThanOrEqualTo(at[i - 1] - 0.01), reason: '$at');
      }
    });

    testWidgets('the red line about the panels opens calmly', (t) async {
      _small(t, 2400);
      await open(t);
      final ja = _key('panelen_ja');
      await t.tap(find.byWidgetPredicate((w) => w is FilledButton).last);
      final ys = await _path(t, ja);
      expect((ys.last - ys.first).abs(), greaterThan(16));
      expect(_step(ys), lessThan((ys.last - ys.first).abs() * 0.4));
    });
  });

  group('Settings', () {
    Future<void> openHead(WidgetTester t, String key) async {
      await t.ensureVisible(_key(key));
      await t.pump();
      await t.tap(find
          .descendant(of: _key(key), matching: find.byType(ListTile))
          .first);
      await t.pumpAndSettle();
    }

    testWidgets('− and + in a row: the message stays, its words follow',
        (t) async {
      _small(t);
      final s = _utrecht();
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openHead(t, 'hoofd1');
      final more = find.byTooltip(S.paneelMeer);
      await t.scrollUntilVisible(more, 200,
          scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      await t.tap(more);
      await t.pumpAndSettle();
      final bar = t.element(_key('gewijzigd'));
      final at = t.getTopLeft(find.text(S.ongedaanMaken));
      await t.tap(more);
      for (var i = 0; i < 20; i++) {
        await t.pump(Duration(milliseconds: i == 0 ? 0 : 16));
        expect(t.element(_key('gewijzigd')), same(bar));
        expect(t.getTopLeft(find.text(S.ongedaanMaken)), at);
        // Fully there, not fading in once more.
        for (final f in t.widgetList<FadeTransition>(find.ancestor(
            of: find.text(S.ongedaanMaken),
            matching: find.byType(FadeTransition)))) {
          expect(f.opacity.value, 1, reason: 'frame $i');
        }
      }
      expect(find.text(S.gewijzigd(S.panelenAantal(14))), findsOneWidget);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.panels, 12);
    });

    testWidgets('the list of times opens at the chosen time', (t) async {
      _small(t);
      final s = _utrecht()
        ..morningNotification = true
        ..notifyHour = 9
        ..notifyMinute = 30;
      await t.pumpWidget(_app(SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openHead(t, 'hoofd4');
      await t.ensureVisible(find.text(S.tijdOchtendmelding));
      await t.pumpAndSettle();
      await t.tap(find.text(S.tijdOchtendmelding));
      await t.pumpAndSettle();
      final row = t.getRect(_key('ochtendtijd_9_30'));
      final list = t.getRect(find.byType(SimpleDialog));
      expect(row.top, greaterThan(100));
      expect(row.bottom, lessThan(list.bottom - 40));
      expect(_key('ochtendtijd_9_30').hitTestable(), findsOneWidget);
    });

    testWidgets('never the buy card for a moment for who has paid', (t) async {
      await t.runAsync(() => Access.setPurchased(true));
      _small(t);
      await t.pumpWidget(
          _app(SettingsScreen(settings: _utrecht(), openFull: true)));
      for (var i = 0; i < 40; i++) {
        expect(find.byType(PaywallCard), findsNothing, reason: 'frame $i');
        await t.pump(const Duration(milliseconds: 16));
      }
      await t.pumpAndSettle();
      expect(find.text(S.gekocht), findsOneWidget);
    });
  });

  group('the household screen', () {
    testWidgets('"Ik heb een code" opens calmly', (t) async {
      _small(t, 1400, 640);
      Phone(_utrecht()).use();
      await t.pumpWidget(_app(const HouseholdScreen()));
      await _settle(t);
      await t.tap(find.text(S.huisHebCode));
      final last = _key('huis_per_telefoon');
      final ys = await _path(t, last);
      expect((ys.last - ys.first).abs(), greaterThan(60));
      expect(_step(ys), lessThan((ys.last - ys.first).abs() * 0.4));
      await t.ensureVisible(_key('huis_code_annuleren'));
      await t.pumpAndSettle();
      await t.tap(_key('huis_code_annuleren'));
      final back = await _path(t, last);
      expect(_step(back), lessThan((back.last - back.first).abs() * 0.4));
    });

    testWidgets('from the bottom of the page the code field comes into view',
        (t) async {
      _small(t);
      Phone(_utrecht()).use();
      await t.runAsync(Household.create().save);
      await t.pumpWidget(_app(const HouseholdScreen()));
      await _settle(t);
      await t.scrollUntilVisible(find.text(S.huisHebCode), 200,
          scrollable: find.byType(Scrollable).first);
      await t.pump();
      await t.tap(find.text(S.huisHebCode));
      await _settle(t, 8);
      expect(_key('huis_scan').hitTestable(), findsOneWidget);
    });
  });

  testWidgets('the cheap hours on the savings screen open calmly', (t) async {
    final (oldRead, oldWrite) = (ShiftLog.read, ShiftLog.write);
    addTearDown(() {
      ShiftLog.read = oldRead;
      ShiftLog.write = oldWrite;
    });
    final gate = Completer<void>();
    String? stored;
    ShiftLog.read = () async => stored;
    ShiftLog.write = (v) async => stored = v;
    final day = isoDay(placeNow());
    await t.runAsync(() async {
      final log = await ShiftLog.load();
      await log.add(
          ShiftEntry(day, 'wasmachine', 0.65, money: 0.65, currency: 'EUR'));
    });
    ShiftLog.read = () async {
      await gate.future;
      return stored;
    };
    _small(t, 1400);
    final s = _utrecht()..hasPanels = false;
    await t.pumpWidget(_app(SavingsScreen(settings: s, log: SunLog([], null, 0))));
    await _settle(t);
    final under = _key('balkon_proef_open');
    final before = t.getTopLeft(under).dy;
    gate.complete();
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    final ys = [before, ...await _path(t, under)];
    expect(ys.last - before, greaterThan(60));
    expect(_step(ys), lessThan((ys.last - before) * 0.4));
  });

  testWidgets('percent and volt: the words stay under the finger', (t) async {
    await t.pumpWidget(_app(Builder(
        builder: (c) => TextButton(
            onPressed: () => askBatteryLevel(c, 60, leadAcid: true),
            child: const Text('open')))));
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    final at = t.getTopLeft(find.text(S.ogInVolt)).dx;
    final pct = t.getTopLeft(find.text(S.ogInProcent)).dx;
    await t.tap(find.text(S.ogInVolt));
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.text(S.ogInVolt)).dx, at);
    expect(t.getTopLeft(find.text(S.ogInProcent)).dx, pct);
  });

  testWidgets('"Meer over kopen" opens in one movement', (t) async {
    final old = shop;
    addTearDown(() => shop = old);
    final fake = _Shop()..answer.complete('€ 14,99');
    shop = fake;
    _small(t, 1800);
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
            child: Column(children: [
      PaywallCard(onUnlocked: () {}, settings: _utrecht()),
      const Text('eronder')
    ])))));
    await _settle(t);
    await t.pumpAndSettle();
    final tile = _key('koop_meer');
    await t.ensureVisible(tile);
    await t.pump();
    await t.tap(find.text(S.meerOverKopen));
    final gap = <double>[];
    for (var i = 0; i < 30; i++) {
      await t.pump(Duration(milliseconds: i == 0 ? 0 : 16));
      gap.add(t.getTopLeft(find.text('eronder')).dy -
          t.getBottomLeft(tile).dy);
    }
    // What is under the card moves with the fold, never behind it.
    for (final g in gap) {
      expect(g, moreOrLessEquals(gap.first, epsilon: 0.6), reason: '$gap');
    }
  });

  testWidgets('a back-up being made shows it on the button', (t) async {
    addTearDown(AutoBackup.resetForTest);
    AutoBackup.folder = FakeFolder();
    AutoBackup.buildFile = () async => fakeFile('Utrecht');
    await t.runAsync(() => AutoBackup.turnOn(
        (uri: 'content://tree/docs', name: 'Documents')));
    final slow = Completer<String>();
    AutoBackup.buildFile = () => slow.future;
    await t.pumpWidget(_app(const Scaffold(
        body: SingleChildScrollView(child: AutoBackupTile()))));
    await _settle(t);
    expect(_key('backup_bezig'), findsNothing);
    final size = t.getSize(_key('backup_nu'));
    await t.tap(_key('backup_nu'));
    await _settle(t, 3);
    expect(_key('backup_bezig'), findsOneWidget);
    expect(t.getSize(_key('backup_nu')), size);
    slow.complete(fakeFile('Zeist'));
    await _settle(t);
    expect(_key('backup_bezig'), findsNothing);
  });
}
