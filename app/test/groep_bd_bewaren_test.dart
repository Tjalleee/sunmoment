// A tap that cannot be kept (a full phone) is said, not swallowed.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/profiles.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/sync/household.dart';
import 'package:sunmoment/sync/shared_settings.dart';
import 'package:sunmoment/ui/counted_list.dart';
import 'package:sunmoment/ui/household_screen.dart';
import 'package:sunmoment/ui/houses_fields.dart';
import 'package:sunmoment/ui/today.dart';

import 'acties_2710_test.dart' as acties;
import 'helpers_clock.dart';

base class _Phone extends InMemorySharedPreferencesAsync {
  bool full = false;
  _Phone() : super.empty();

  void _write() {
    if (full) throw PlatformException(code: 'IOException', message: 'ENOSPC');
  }

  @override
  Future<bool> setString(
      String key, String value, SharedPreferencesOptions options) async {
    _write();
    return super.setString(key, value, options);
  }

  @override
  Future<bool> setBool(
      String key, bool value, SharedPreferencesOptions options) async {
    _write();
    return super.setBool(key, value, options);
  }
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  late _Phone phone;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance = phone = _Phone();
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() => usePlaceZone(null));

  Future<void> big(WidgetTester t) async {
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
  }

  testWidgets('"Wasmachine aangezet" from the app icon', (t) async {
    await big(t);
    await atRoofTime(9, 40, () async {
      String? action = 'aan|${isoDay(roofToday())}|wasmachine';
      const system = MethodChannel('app.sunmoment/system');
      final m = t.binding.defaultBinaryMessenger;
      m.setMockMethodCallHandler(system, (c) async {
        if (c.method != 'takeLaunchAction') return null;
        final a = action;
        action = null;
        return a;
      });
      addTearDown(() => m.setMockMethodCallHandler(system, null));
      phone.full = true;
      await t.pumpWidget(_app(TodayScreen(
          settings: Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              applianceIds: {'wasmachine'}),
          weather: FakeWeatherSource(firstDayUtc: roofTodayUtc()))));
      await _settle(t);
      expect((await t.runAsync(SunLog.load))!.isLogged(
              roofToday(), 'wasmachine'),
          isFalse);
      expect(find.text(S.nietBewaard), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });
  });

  testWidgets('"Weghalen" in the overview, and its undo', (t) async {
    await big(t);
    var full = true;
    var there = true;
    await t.pumpWidget(_app(Scaffold(
        body: ListView(children: [
      CountedList(
          items: [
            CountedItem(
                day: DateTime(2026, 11, 16),
                applianceId: 'wasmachine',
                kwh: 0.9,
                remove: () async {
                  if (full) throw StateError('full');
                  there = false;
                },
                restore: () async {
                  if (full) throw StateError('full');
                  there = true;
                })
          ],
          kwhText: (k) => '$k',
          onChanged: () {}),
    ]))));
    await t.tap(find.byType(ExpansionTile));
    await t.pumpAndSettle();
    final away = find.byTooltip(S.weghalen).evaluate().isNotEmpty
        ? find.byTooltip(S.weghalen)
        : find.text(S.weghalen);
    await t.tap(away.first);
    await t.pumpAndSettle();
    expect(there, isTrue);
    expect(find.text(S.weggehaald), findsNothing);
    expect(find.text(S.bewarenMislukt), findsOneWidget);
    // With room it goes; the undo on a full phone says it failed.
    full = false;
    ScaffoldMessenger.of(t.element(find.byType(CountedList)))
        .clearSnackBars();
    await t.pumpAndSettle();
    await t.tap(away.first);
    await t.pumpAndSettle();
    expect(there, isFalse);
    full = true;
    await t.tap(find.text(S.ongedaanMaken));
    await t.pumpAndSettle();
    expect(find.text(S.bewarenMislukt), findsOneWidget);
  });

  testWidgets('starting a household on a full phone says it did not work',
      (t) async {
    await big(t);
    phone.full = true;
    await t.pumpWidget(_app(const HouseholdScreen()));
    await _settle(t);
    await t.tap(find.text(S.huisStart));
    await _settle(t);
    expect(find.text(S.bewarenMislukt), findsOneWidget);
    expect(await t.runAsync(Household.load), isNull);
    // The button is there again.
    expect(
        t
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, S.huisStart))
            .onPressed,
        isNotNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a sharing switch that was not kept does not look off',
      (t) async {
    chartsEnabled = true;
    addTearDown(() => chartsEnabled = kCharts);
    await big(t);
    await t.runAsync(
        () => Household.create().withSync(utcNow(), 1).save());
    await t.pumpWidget(_app(const HouseholdScreen()));
    await _settle(t);
    final sw = find.byKey(const ValueKey('huis_metingen_delen'));
    if (sw.evaluate().isEmpty) {
      await t.tap(find.byKey(const ValueKey('huis_wat_gedeeld')));
      await _settle(t);
    }
    phone.full = true;
    await t.tap(sw);
    await _settle(t);
    expect(await t.runAsync(MeasureSharePref.on), isTrue);
    expect(t.widget<SwitchListTile>(sw).value, isTrue);
    expect(find.text(S.bewarenMislukt), findsOneWidget);
    phone.full = false;
    await t.tap(sw);
    await _settle(t);
    expect(t.widget<SwitchListTile>(sw).value, isFalse);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a new name for a house that is not kept is said', (t) async {
    await big(t);
    const hs = Houses([House('1', 'Thuis'), House('2', 'Zee')], '1');
    await t.runAsync(() => SharedPreferencesAsync().setString(Houses.listKey,
        '{"active":"1","list":[{"id":"1","name":"Thuis"},'
        '{"id":"2","name":"Zee"}]}'));
    phone.full = true;
    var changed = false;
    await t.pumpWidget(_app(Scaffold(
        body: ListView(children: [
      HousesFields(
          houses: hs,
          beforeSwitch: () async {},
          onSwitched: () async {},
          onChanged: (_) => changed = true),
    ]))));
    await t.tap(find.byKey(const ValueKey('huis_menu_2')));
    await t.pumpAndSettle();
    await t.tap(find.text(S.huisHernoemen).last);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Strand');
    await t.pump();
    await t.tap(find.text(S.opslaan).last);
    await _settle(t);
    expect(changed, isFalse);
    expect(find.text(S.bewarenMislukt), findsOneWidget);
  });

  group('"Ongedaan maken" outside the app on a full phone', () {
    Future<void> logged(
        String kind, Future<void> Function(MessagePayload p) then) async {
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await acties.setUpPhone();
        SharedPreferencesAsyncPlatform.instance = phone;
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await acties.storeForecast(s, acties.today);
        final p = MessagePayload(
            kind: kind,
            day: '2027-10-27',
            runs: const ['wasmachine'],
            title: 'Vandaag zonnig',
            body: 'Wasmachine: start om 11 uur.');
        await handleRunAction(p, 'wasmachine', syncTimeout: Duration.zero);
        phone.full = true;
        await then(p);
        expect((await SunLog.load()).isLogged(acties.today, 'wasmachine'),
            isTrue);
      });
    }

    test('the message says it was not kept', () async {
      await logged(MessagePayload.morning, (p) async {
        expect(
            await handleMessageUndo(p, 'wasmachine',
                syncTimeout: Duration.zero),
            isFalse);
        final last = acties.calls.lastWhere((c) => c.method == 'show');
        expect((last.arguments as Map)['title'], contains(S.nietBewaard));
      });
    });

    test('the widget keeps its button, and it works once there is room',
        () async {
      await logged(MessagePayload.widget, (p) async {
        await handleWidgetUndo(p, 'wasmachine', syncTimeout: Duration.zero);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(widgetUndoKey), isNotNull);
        expect(prefs.getString(widgetPendingKey), isNull);
      });
      phone.full = false;
      await withClock(Clock.fixed(acties.at(8, 5)), () async {
        const p = MessagePayload(
            kind: MessagePayload.widget,
            day: '2027-10-27',
            runs: ['wasmachine']);
        expect(
            await handleWidgetUndo(p, 'wasmachine',
                syncTimeout: Duration.zero),
            isTrue);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString(widgetUndoKey), isNull);
      });
    });
  });
}
