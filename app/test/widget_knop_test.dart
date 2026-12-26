// The widget's "Timer gezet" button, the plan on the price outside the app
// (widget and morning message) and the battery line (2 November 2026).
// The roof's clock is set explicitly and "now" is pinned, so this runs the
// same in any time zone of the test machine.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/notification_actions.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/brightsky.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/core/pv_system.dart' show WeatherStep;
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_plan.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/feedback/morning_why.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'acties_2710_test.dart' as acties;
import 'helpers_settings.dart';

/// Wednesday 3 November 2027 on the roof's clock, at [h]:[m].
DateTime wall(int h, [int m = 0, int day = 3]) =>
    DateTime(2027, 11, day, h, m);
final today = DateTime(2027, 11, 3);

/// Cheap from 23:00 to 07:00, with prices (so a run saves money).
const nightTariff = Contract(
    kind: ContractKind.timeOfUse,
    blocks: [HourBlock(23 * 60, 7 * 60)],
    prices: {Band.peak: 0.30, Band.offPeak: 0.20},
    currency: 'EUR');

/// A household in Utrecht without panels, timers that reach a day.
Settings noPanels(Contract? c) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: false,
    contract: c,
    timerMaxAheadHours: 24,
    timersConfirmed: true)
  ..morningNotification = true
  ..eveningNotification = true
  ..notifyHour = 7
  ..notifyMinute = 30
  ..nudgeRhythm = NudgeRhythm.every;

Future<T> at<T>(DateTime w, Future<T> Function() body) =>
    withClock(Clock.fixed(placeToUtc(w)), body);

Future<Map<String, Object?>> widgetPrefs() async {
  final p = await SharedPreferences.getInstance();
  return {for (final k in p.getKeys()) k: p.get(k)};
}

/// Grey days from yesterday on, stored as the last forecast.
Future<Map<DateTime, List<WeatherStep>>> storeGrey(
    Settings s, DateTime day) async {
  final steps = await FakeWeatherSource(
          firstDayUtc: DateTime.utc(day.year, day.month, day.day - 1),
          cloudFactorPerDay: List.filled(5, 0.05))
      .forecast(latitude: s.lat, longitude: s.lon, days: 5);
  await ForecastCache(fetchedUtc: utcNow(), lat: s.lat, lon: s.lon, steps: steps)
      .save();
  return groupByLocalDay(steps);
}

List<Map<String, dynamic>> actionsIn(Map<String, Object?> prefs) => [
      for (final a in jsonDecode(prefs[widgetActionsKey] as String) as List)
        a as Map<String, dynamic>
    ];

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('the plan on the price, as Today makes it', () {
    test('night tariff: the cheap stretch around the first run', () async {
      await at(wall(10), () async {
        final s = noPanels(nightTariff);
        final p = pricePlan(s, today, nowUtc: utcNow(), isToday: true)!;
        expect(p.flat, isFalse);
        expect(p.runs, isNotEmpty);
        expect(p.cheapWindow, isNotNull);
        expect(placeTime(p.cheapWindow!.fromUtc), wall(23));
        expect(placeTime(p.cheapWindow!.toUtc), DateTime(2027, 11, 4, 7));
        expect(priceTimeMatters(s, hourly: false), isTrue);
      });
    });

    test('one price all day, or "Weet ik niet": the time does not matter',
        () async {
      await at(wall(10), () async {
        for (final c in [const Contract(kind: ContractKind.single), null]) {
          final s = noPanels(c);
          expect(pricePlan(s, today, nowUtc: utcNow(), isToday: true)!.flat,
              isTrue);
          expect(priceTimeMatters(s, hourly: false), isFalse);
          expect(priceMorningPossible(s), isFalse);
        }
        expect(priceMorningPossible(noPanels(nightTariff)), isTrue);
      });
    });

    test('the morning message names the cheap stretch, never an amount', () {
      return at(wall(7, 30), () async {
        final s = noPanels(nightTariff);
        final p = pricePlan(s, today, nowUtc: utcNow(), isToday: true)!;
        final m = buildPriceMorningMessage(p, pricePlanAsDay(p, s), utcNow())!;
        // update 4 (a50 #9): a night tariff is "Vannacht", as Today.
        expect(m.title, 'Vannacht goedkoop: 23:00–07:00');
        expect('${m.title} ${m.body}', isNot(contains('€')));
        expect(m.body, startsWith('${S.applianceName(p.applianceIds.first)}:'));
        expect(
            buildPriceMorningMessage(const PricePlan(flat: true),
                pricePlanAsDay(const PricePlan(), s), utcNow()),
            isNull);
      });
    });
  });

  group('the widget without panels', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('shows the plan on the price, with a button, no run shortcuts',
        () async {
      await at(wall(10), () async {
        await Access.startTrialIfNeeded();
        final s = noPanels(nightTariff);
        final byDay = await acties.storeForecast(s, today);
        await syncWidgetForTest(s, byDay, wall(10));
        final p = await widgetPrefs();
        // Fixer 35 (r94): a night tariff is "Vannacht", as Today and the
        // morning message.
        expect(p['zn_today_label_on_day'], 'Vannacht goedkoop');
        expect(p['zn_today_head_on_day'], '23:00–07:00');
        final items = jsonDecode(p['zn_today_items'] as String) as List;
        expect(items, isNotEmpty);
        // r5-b (review 5, §3.7): when it is ready, as the app says it.
        expect((items.first as Map)['time'], startsWith(S.widgetKlaar('')));
        // Shown all evening, until midnight (u2widget, D12: then
        // tomorrow's slot, with its own date and words, takes over).
        expect(int.parse(p['zn_today_until'] as String),
            placeToUtc(DateTime(2027, 11, 4)).millisecondsSinceEpoch);
        // The button: "Timer gezet" now (the timer reaches the night).
        final actions = actionsIn(p);
        expect(actions, isNotEmpty);
        expect(actions.first['day'], '2027-11-03');
        expect(actions.first['label'],
            S.actieTimerGezet(S.applianceName(actions.first['id'] as String)));
        // The app icon logs runs in the sun log: none without panels.
        expect(p[shortcutsKey] as String, isNot(contains('aan|')));
      });
    });

    test('a run marked in the cheap hours leaves the widget and its button',
        () async {
      await at(wall(10), () async {
        await Access.startTrialIfNeeded();
        final s = noPanels(nightTariff);
        final byDay = await acties.storeForecast(s, today);
        await syncWidgetForTest(s, byDay, wall(10));
        final first = actionsIn(await widgetPrefs()).first['id'] as String;
        await (await ShiftLog.load())
            .add(ShiftEntry('2027-11-03', first, 1.0));
        await syncWidgetForTest(s, byDay, wall(10));
        final p = await widgetPrefs();
        // Tomorrow it is open again (its own button, from midnight on).
        expect(
            actionsIn(p)
                .where((a) => a['day'] == '2027-11-03')
                .map((a) => a['id']),
            isNot(contains(first)));
        expect(p['zn_done_flat'], contains('2027-11-03|$first'));
      });
    });

    test('one price: "Het tijdstip maakt niet uit", no button', () async {
      await at(wall(10), () async {
        await Access.startTrialIfNeeded();
        final s = noPanels(const Contract(kind: ContractKind.single));
        final byDay = await acties.storeForecast(s, today);
        await syncWidgetForTest(s, byDay, wall(10));
        final p = await widgetPrefs();
        expect(p['zn_today_head_on_day'], S.widgetTijdMaaktNietUit);
        expect(p['zn_today_label_on_day'], '');
        expect(actionsIn(p), isEmpty);
      });
    });

    test('after the trial: no button', () async {
      await at(wall(10), () async {
        await lockWidget();
        final p = await widgetPrefs();
        expect(actionsIn(p), isEmpty);
      });
    });
  });

  group('one more line on the widget', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
    });

    test('off-grid: the battery tonight, as the card says it', () async {
      await at(wall(10), () async {
        await Access.startTrialIfNeeded();
        final s = acties.settings()
          ..offGrid = const OffGrid(batteryKwh: 10).withLevel(70, utcNow());
        final byDay = await acties.storeForecast(s, today);
        await syncWidgetForTest(s, byDay, wall(10));
        final p = await widgetPrefs();
        expect(p['zn_today_extra_on_day'] as String,
            matches(RegExp(r'^Batterij vanavond ongeveer\u00A0\d+%$')));
        expect(p['zn_tomorrow_extra'] as String,
            matches(RegExp(r'^Batterij morgenavond ongeveer\u00A0\d+%$')));
      });
    });

    test('panels and fixed hours on a grey day: the cheapest moment', () async {
      await at(wall(10), () async {
        await Access.startTrialIfNeeded();
        final s = acties.settings()..contract = nightTariff;
        // Grey from yesterday on.
        final byDay = await storeGrey(s, today);
        await syncWidgetForTest(s, byDay, wall(10));
        final p = await widgetPrefs();
        // GROUP-U (angle 207): with cheap hours still to come it is the
        // widget's own line (every size), not the extra line.
        expect(p['zn_today_note'] as String,
            startsWith('Goedkoopste moment'));
        expect(p['zn_today_note'] as String, isNot(contains('€')));
        expect(p['zn_today_extra_on_day'], '');
      });
    });

    test('panels without a price contract: no extra line', () async {
      await at(wall(10), () async {
        await Access.startTrialIfNeeded();
        final s = acties.settings();
        final byDay = await acties.storeForecast(s, today);
        await syncWidgetForTest(s, byDay, wall(10));
        final p = await widgetPrefs();
        expect(p['zn_today_extra_on_day'], '');
        // A sunny day: the button for the first run.
        expect(actionsIn(p), isNotEmpty);
      });
    });
  });

  group('a tap on the widget\'s button', () {
    test('logs as the morning message\'s button, shows no message', () async {
      await withClock(Clock.fixed(acties.at(8, 0)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        await acties.storeForecast(s, acties.today);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(widgetPendingKey, '2027-10-27|wasmachine|1');
        final out = await handleRunAction(
            const MessagePayload(
                kind: MessagePayload.widget,
                day: '2027-10-27',
                runs: ['wasmachine']),
            'wasmachine',
            syncTimeout: Duration.zero);
        expect(out, ActionOutcome.logged);
        expect((await SunLog.load()).isLogged(acties.today, 'wasmachine'),
            isTrue);
        await prefs.reload();
        expect(prefs.getString(widgetPendingKey), isNull);
        expect(prefs.getStringList('zn_done'), contains('2027-10-27|wasmachine'));
        // Not a message: nothing is shown or dismissed. LAUNCH-FLAGS
        // (kRunOngoing, on at the launch): only the quiet ongoing line
        // "Wasmachine klaar rond …" on its own channel, after the tap.
        final shown = acties.calls.where((c) => c.method == 'show').toList();
        expect(shown.length, lessThanOrEqualTo(1));
        for (final c in shown) {
          final a = (c.arguments as Map)['platformSpecifics'] as Map;
          expect(a['channelId'], 'lopend');
          expect(a['ongoing'], isTrue);
        }
        expect(acties.calls.where((c) => c.method == 'cancel'), isEmpty);
      });
    });

    test('another day: nothing logged, the button comes back', () async {
      await withClock(Clock.fixed(acties.at(0, 30, day: 28)), () async {
        await acties.setUpPhone();
        final s = acties.settings();
        await s.save();
        await Access.startTrialIfNeeded();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(widgetPendingKey, '2027-10-27|wasmachine|1');
        final out = await handleRunAction(
            const MessagePayload(kind: MessagePayload.widget, day: '2027-10-27'),
            'wasmachine');
        expect(out, ActionOutcome.otherDay);
        await prefs.reload();
        expect(prefs.getString(widgetPendingKey), isNull);
        expect(acties.calls.where((c) => c.method == 'cancel'), isEmpty);
      });
    });

    test('without panels: in the cheap-hour log, with what it saves',
        () async {
      await withClock(Clock.fixed(placeToUtc(wall(10))), () async {
        await acties.setUpPhone();
        final s = noPanels(nightTariff);
        await s.save();
        await Access.startTrialIfNeeded();
        final p = pricePlan(s, today, nowUtc: utcNow(), isToday: true)!;
        final id = p.applianceIds.first;
        final out = await handleRunAction(
            MessagePayload(
                kind: MessagePayload.widget, day: '2027-11-03', runs: [id]),
            id);
        expect(out, ActionOutcome.logged);
        final log = await ShiftLog.load();
        expect(log.has('2027-11-03', id), isTrue);
        final e = log.entries.single;
        // Peak 0.30 all day long, 0.20 at night: 0.10 a kWh.
        expect(e.money, closeTo(e.kwh * 0.10, 1e-9));
        expect(e.currency, 'EUR');
        expect((await SunLog.load()).isLogged(today, id), isFalse);
        // A second tap does not count twice.
        expect(
            await handleRunAction(
                MessagePayload(kind: MessagePayload.widget, day: '2027-11-03'),
                id),
            ActionOutcome.alreadyLogged);
        expect((await ShiftLog.load()).entries, hasLength(1));
      });
    });
  });

  group('the morning message without panels', () {
    test('fixed cheap hours: "Vannacht goedkoop: 23:00–07:00" with buttons',
        () async {
      await acties.setUpPhone();
      await at(wall(6), () async {
        final s = noPanels(nightTariff);
        final byDay = await acties.storeForecast(s, today);
        await planMessages(s, byDay, wall(6),
            buildWeekOutlook(s, byDay, today),
            lockAtUtc: null, inRoofZone: true);
        final m = acties.calls
            .where((c) =>
                c.method == 'zonedSchedule' && (c.arguments as Map)['id'] == 1)
            .single
            .arguments as Map;
        // update 4 (a50 #9): a night tariff is "Vannacht", as Today.
        expect(m['title'], 'Vannacht goedkoop: 23:00–07:00');
        expect(acties.actionIds(m), isNotEmpty);
        // No evening message about the sun.
        expect(acties.calls.where((c) =>
            c.method == 'zonedSchedule' && (c.arguments as Map)['id'] == 2),
            isEmpty);
      });
    });

    test('one price: no message, and why', () async {
      await acties.setUpPhone();
      await at(wall(6), () async {
        final s = noPanels(const Contract(kind: ContractKind.single));
        final byDay = await acties.storeForecast(s, today);
        await planMessages(s, byDay, wall(6),
            buildWeekOutlook(s, byDay, today),
            lockAtUtc: null, inRoofZone: true);
        expect(
            acties.calls.where((c) =>
                c.method == 'zonedSchedule' && (c.arguments as Map)['id'] == 1),
            isEmpty);
        expect((await MorningWhyLog.load())[isoDay(today)]?.why,
            MorningWhy.noGoodMoment);
      });
    });

    test('the rhythm: three a week is every other day', () async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final s = noPanels(nightTariff)..nudgeRhythm = NudgeRhythm.some;
      final got = <bool>[
        for (var i = 0; i < 7; i++)
          await priceNudgeAllowed(s, DateTime(2027, 11, 1 + i)),
      ];
      expect(got, [true, false, true, false, true, false, false]);
      expect(await NudgeLog.has(DateTime(2027, 11, 1)), isTrue);
      final every = noPanels(nightTariff);
      expect(await priceNudgeAllowed(every, DateTime(2027, 11, 2)), isTrue);
    });
  });

  group('the widget hands its tap to the notification plugin', () {
    // WidgetActionReceiver.kt fills the plugin's own intent extras; their
    // names are not public. Fails here (not on a phone) when an update of
    // flutter_local_notifications renames them.
    test('the extras it fills are the ones the plugin reads', () {
      final config = jsonDecode(
              File('.dart_tool/package_config.json').readAsStringSync())
          as Map<String, dynamic>;
      final pkg = (config['packages'] as List).cast<Map>().firstWhere(
          (p) => p['name'] == 'flutter_local_notifications');
      final root = Uri.parse('${pkg['rootUri']}/')
          .resolveUri(Uri.parse('android/src/main/java/com/dexterous/'
              'flutterlocalnotifications/'));
      final base = root.isAbsolute
          ? root
          : File('.dart_tool/package_config.json').absolute.uri.resolveUri(root);
      final plugin =
          File.fromUri(base.resolve('FlutterLocalNotificationsPlugin.java'))
              .readAsStringSync();
      final receiver =
          File.fromUri(base.resolve('ActionBroadcastReceiver.java'))
              .readAsStringSync();
      final ours = File('android/app/src/main/kotlin/app/sunmoment/'
              'WidgetActionReceiver.kt')
          .readAsStringSync();
      for (final key in ['notificationId', 'actionId', 'payload']) {
        expect(plugin, contains('= "$key";'), reason: key);
        expect(ours, contains('.putExtra("$key"'), reason: key);
      }
      expect(receiver, contains('public ActionBroadcastReceiver()'));
      expect(receiver, contains('ACTION_TAPPED'));
    });

    test('its payload reads as a widget tap', () {
      final p = MessagePayload.decode(
          '{"k":"widget","d":"2027-11-03","r":["wasmachine"]}')!;
      expect(p.kind, MessagePayload.widget);
      expect(p.day, '2027-11-03');
      expect(applianceOfAction('aangezet:wasmachine'), 'wasmachine');
    });
  });

  group('Settings → Notifications without panels', () {
    Future<void> pump(WidgetTester t, Settings s) async {
      t.view.physicalSize = const Size(1080, 5000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl'), Locale('en')],
          locale: const Locale('nl'),
          home: SettingsScreen(settings: s)));
      await t.pumpAndSettle();
      await openSettingsGroups(t);
      await t.pumpAndSettle();
    }

    testWidgets('one price: says honestly that nothing is sent', (t) async {
      await pump(t, noPanels(const Contract(kind: ContractKind.single)));
      expect(find.text(S.meldingenGeenTijd), findsOneWidget);
      expect(find.text(S.ochtendmelding), findsNothing);
      expect(find.text(S.avondmelding), findsNothing);
      expect(find.text(S.meldingenKort(null, null)), findsWidgets);
    });

    testWidgets('cheap hours: the morning message, and the cheap night in '
        'the evening (r4-m2)', (t) async {
      await pump(t, noPanels(nightTariff));
      expect(find.text(S.meldingenGeenTijd), findsNothing);
      // Kernflow B4 (§4): one message, "Wanneer wil je het horen?":
      // the morning, the evening before (the cheap night) or the moment
      // itself ("Nu goedkoop").
      expect(find.text(S.wanneerVraag), findsOneWidget);
      expect(find.byKey(const ValueKey('wanneer_morning')), findsOneWidget);
      expect(find.byKey(const ValueKey('wanneer_evening')), findsOneWidget);
      expect(find.byKey(const ValueKey('wanneer_moment')), findsOneWidget);
      expect(find.text(S.avondmelding), findsNothing);
      expect(find.text(S.ritmeElkeDag), findsOneWidget);
    });
  });
}
