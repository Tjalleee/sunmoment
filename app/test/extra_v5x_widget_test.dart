// Ronde 5, groep X (widgets en native code): checks that run without a
// phone.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v5x_widget_test.dart
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings/widget_pin_row.dart';
import 'package:sunmoment/ui/today/extras.dart' show PinWidgetCard;

class _CountingStore extends InMemorySharedPreferencesStore {
  _CountingStore() : super.empty();
  final keys = <String>[];

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    keys.add(key);
    return super.setValue(valueType, key, value);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => useLanguage(AppLanguage.nl));

  group('X7: "bijgewerkt gisteren" without a doubled preposition', () {
    test('pt, pt-BR and ro', () {
      useLanguage(AppLanguage.pt);
      expect(S.widgetBijgewerkt(S.gisterenOm('05:15')),
          'atualizado ontem às 05:15');
      expect(S.widgetBijgewerkt('05:15'), 'atualizado às 05:15');
      useLanguage(AppLanguage.ptBR);
      expect(S.widgetBijgewerkt(S.gisterenOm('05:15')),
          'atualizado ontem às 05:15');
      expect(S.widgetBijgewerkt('01:15'), 'atualizado à 01:15');
      useLanguage(AppLanguage.ro);
      expect(S.widgetBijgewerkt(S.gisterenOm('05:15')),
          'actualizat ieri la 05:15');
      expect(S.widgetBijgewerkt('05:15'), 'actualizat la 05:15');
    });

    test('no language says a word twice in the widget\'s update line', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final t in ['05:15', '01:15']) {
          final line = S.widgetBijgewerkt(S.gisterenOm(t));
          expect(line, contains(t), reason: l.name);
          final words = line
              .toLowerCase()
              .split(RegExp(r'[\s:,.]+'))
              .where((w) => w.length > 1 && !RegExp(r'\d').hasMatch(w))
              .toList();
          expect(words.toSet().length, words.length,
              reason: '${l.name}: "$line"');
        }
      }
    });
  });

  group('X3: the button and the shortcuts are written only when changed',
      () {
    late _CountingStore store;
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      store = _CountingStore();
      SharedPreferencesStorePlatform.instance = store;
    });

    test('the same actions and shortcuts again: no write', () async {
      final actions = [
        RunAction(
            day: '2026-12-22',
            applianceId: 'wasmachine',
            timer: true,
            untilUtc: DateTime.utc(2026, 12, 22, 10)),
      ];
      const shortcuts = [
        AppShortcut(
            id: 'morgen', shortLabel: 'Morgen', longLabel: 'Plan', action: 'morgen'),
      ];
      await saveWidgetActions(actions);
      await saveShortcuts(shortcuts);
      expect(store.keys, ['flutter.zn_actions', 'flutter.zn_shortcuts']);
      store.keys.clear();
      await saveWidgetActions(actions);
      await saveShortcuts(shortcuts);
      expect(store.keys, isEmpty);
      // A change is written.
      await saveWidgetActions(const []);
      expect(store.keys, ['flutter.zn_actions']);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(widgetActionsKey), '[]');
    });

    test('a second widget update does not write the run list again',
        () async {
      final day = WidgetDay(
          titleBefore: 'Morgen zonnig',
          titleOnDay: 'Vandaag zonnig',
          line: 'Wasmachine 10:00',
          dayStartUtc: DateTime.utc(2026, 12, 14, 23),
          untilUtc: DateTime.utc(2026, 12, 15, 15));
      final now = DateTime(2026, 12, 15, 5, 23);
      await saveWidgetDays(
          today: day, tomorrow: null, nowLocal: now, doneToday: ['wasmachine']);
      store.keys.clear();
      await saveWidgetDays(
          today: day, tomorrow: null, nowLocal: now, doneToday: ['wasmachine']);
      expect(store.keys, isNot(contains('flutter.zn_done')));
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('zn_done'), ['2026-12-15|wasmachine']);
    });
  });

  testWidgets('X2: the Settings row goes once the widget is placed',
      (tester) async {
    var status = 'available';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('app.sunmoment/widget'), (call) async {
      if (call.method == 'status') return status;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.sunmoment/widget'), null));
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: WidgetPinRow()))));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    // Placed on the Home Screen, then back in the app.
    status = 'placed';
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNothing);
  });

  void resume(WidgetTester tester) {
    for (final s in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
  }

  testWidgets('X8: the card on Today goes once the widget is placed by hand',
      (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    var status = 'manual';
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('app.sunmoment/widget'), (call) async {
      if (call.method == 'status') return status;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.sunmoment/widget'), null));
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: PinWidgetCard()))));
    await tester.pumpAndSettle();
    expect(find.text(S.widgetPinUitlegIos), findsOneWidget);
    // Back in the app, still not placed: the card stays.
    resume(tester);
    await tester.pumpAndSettle();
    expect(find.text(S.widgetPinUitlegIos), findsOneWidget);
    status = 'placed';
    resume(tester);
    await tester.pumpAndSettle();
    expect(find.byType(Card), findsNothing);
  });

  testWidgets('X9: clearing an empty widget again redraws nothing',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'zn_today_until': '1',
      'zn_shortcuts': '[{"id":"morgen"}]',
    });
    var updates = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('app.sunmoment/widget'), (call) async {
      if (call.method == 'update') updates++;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('app.sunmoment/widget'), null));
    await clearWidgetDays();
    expect(updates, 1);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('zn_today_until'), isFalse);
    expect(prefs.getString(shortcutsKey), '[]');
    expect(prefs.getString('zn_stale'), S.widgetOud);
    // The next offline run: nothing changed, no redraw.
    await clearWidgetDays();
    expect(updates, 1);
  });

  group('native code (read as text: no build of Kotlin or Swift here)', () {
    final swiftWidget =
        File('ios/SunMomentWidget/SunMomentWidget.swift').readAsStringSync();
    final appDelegate =
        File('ios/Runner/AppDelegate.swift').readAsStringSync();
    final shortcuts =
        File('android/app/src/main/kotlin/app/sunmoment/ShortcutSync.kt')
            .readAsStringSync();

    test('X1: iOS Medium shows the extra line only next to fewer runs', () {
      expect(swiftWidget, contains('case .systemMedium: return c.runs.count < maxRuns'));
      expect(swiftWidget, contains('!c.extra.isEmpty && showsExtra(c)'));
    });

    test('X5: iOS asks for a new timeline only when a text changed', () {
      expect(appDelegate, contains('if copyToGroup() { reload() }'));
      // Every copy goes through refresh(): no copy without its reload.
      expect(RegExp(r'WidgetBridge\.copyToGroup\(\)').allMatches(appDelegate),
          isEmpty);
      expect(RegExp(r'WidgetBridge\.refresh\(\)').allMatches(appDelegate).length,
          3);
    });

    test('X11/X12: large letters keep the big line on two rows of cells',
        () {
      final views = File(
              'android/app/src/main/kotlin/app/sunmoment/SunMomentWidgetViews.kt')
          .readAsStringSync();
      expect(views, contains('const val HUGE_FONT_SCALE = 1.5f'));
      expect(views, contains('const val CROWDED_FONT_SCALE = 1.15f'));
      expect(views, contains('.let { if (huge && it > 1) it - 1 else it }'));
      // Every size bucket hands its own width to the views (X11).
      expect(views, contains('one(it.layout, it.narrow, it.width)'));
    });

    test('X4: Android sets the shortcuts only when they changed', () {
      final same = shortcuts.indexOf(
          'if (signatures(manager.dynamicShortcuts) == signatures(wanted)) return');
      expect(same, greaterThan(0));
      expect(shortcuts.indexOf('manager.setDynamicShortcuts(wanted)'),
          greaterThan(same));
      expect(shortcuts.indexOf('manager.removeAllDynamicShortcuts()'),
          greaterThan(same));
    });
  });
}
