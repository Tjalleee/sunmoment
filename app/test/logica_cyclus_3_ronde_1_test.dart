// Logic cycle 3, round 1 (16 November 2026): flag combinations and a
// year of days. One test per finding in
// internal notes; each failed before its
// repair. The year itself runs in test/jaar_simulatie_test.dart.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/logica_cyclus_3_ronde_1_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/nudge_log.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/background/scheduler/flag_messages.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/price_advice.dart' show PriceHour, PriceRank;
import 'package:sunmoment/data/day_prices.dart' show priceFilesUrl;
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/top10_cards.dart' show OneNoticeCard;
import 'package:sunmoment/ui/today/card_budget.dart';

import 'helpers_box.dart';
import 'helpers_settings.dart';

final _nov3 = DateTime(2026, 11, 3);

Future<T> _at<T>(DateTime day, Future<T> Function() body,
        {int hour = 9, int minute = 0}) =>
    withClock(
        Clock.fixed(
            placeToUtc(DateTime(day.year, day.month, day.day, hour, minute))),
        body);

Settings _utrecht({bool panels = true, Contract? contract}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    panels: 12,
    contract: contract,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timerMaxAheadHours: 24,
    timersConfirmed: true);

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _today(WidgetTester t, Settings s, DateTime day,
    {List<double> clouds = const [1.0, 1.0, 1.0]}) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(day.year, day.month, day.day),
        cloudFactorPerDay: clouds),
  )));
  await _settle(t);
}

/// What the box below the plan shows ('dagkaart_…', 'vraag_in_rij', …),
/// plus a tip card that stands outside the box.
List<String> _notices(WidgetTester t) {
  String? keyOf(Widget w) =>
      w.key is ValueKey<String> ? (w.key as ValueKey<String>).value : null;
  final box = find.byType(OneNoticeCard);
  final inBox = [
    for (final e in find
        .descendant(
            of: box,
            matching: find.byWidgetPredicate((w) {
              final k = keyOf(w);
              return k != null &&
                  (k.startsWith('dagkaart_') ||
                      const {
                        'vraag_in_rij',
                        'proef_begonnen',
                        'proef_bijna',
                        'winterkaart',
                        'wat_is_nieuw',
                        'melding_gemist',
                        'terugbetaald',
                      }.contains(k));
            }))
        .evaluate())
      keyOf(e.widget)!,
  ];
  final tips = [
    for (final e in find
        .byWidgetPredicate((w) =>
            const {'tip_kaart', 'tip_buiten_drogen'}.contains(keyOf(w)))
        .evaluate())
      if (find
          .descendant(of: box, matching: find.byWidget(e.widget))
          .evaluate()
          .isEmpty)
        keyOf(e.widget)!,
  ];
  return [...inBox, ...tips];
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    _prefs();
  });
  tearDown(() {
    usePlaceZone(null);
    debugBoxTurn = null;
    tipCardEnabled = false;
  });

  group('A1. kTipCard without panels: the tip goes through the one box', () {
    testWidgets('another card in the box: no tip card beside it', (t) async {
      tipCardEnabled = true;
      final s = _utrecht(
          panels: false, contract: const Contract(kind: ContractKind.single));
      await _at(_nov3, () async {
        // "De app was even stil" has today's place.
        await SharedPreferencesAsync().setBool(NudgeLog.autoQuietKey, true);
        await boxTurn(BoxCard.wasQuiet);
        await _today(t, s, _nov3);
        final shown = _notices(t);
        expect(shown, contains('dagkaart_wasQuiet'));
        expect(shown, hasLength(1), reason: '$shown');
      });
    });

    testWidgets('the tip has its turn: it still comes, once', (t) async {
      tipCardEnabled = true;
      final s = _utrecht(
          panels: false, contract: const Contract(kind: ContractKind.single));
      await _at(_nov3, () async {
        await boxTurn(BoxCard.tip);
        await _today(t, s, _nov3);
        expect(find.byKey(const ValueKey('tip_kaart')), findsOneWidget);
        expect(_notices(t), ['dagkaart_tip']);
      });
    });
  });

  group('A2. every switch on at once', () {
    late List<bool> keep;
    setUp(() {
      keep = _flags();
      _setAll(true);
    });
    tearDown(() => _restore(keep));

    final homes = <String, Settings Function()>{
      'panels': () => _utrecht(),
      'panels, battery': () => _utrecht()
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10,
      'no panels, one price': () => _utrecht(
          panels: false, contract: const Contract(kind: ContractKind.single)),
      'no panels, double rate': () => _utrecht(
          panels: false,
          contract:
              const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel')),
      'Denmark, hourly': () => Settings(
          country: Country.dk,
          placeName: 'Aarhus',
          lat: 56.16,
          lon: 10.2,
          dynamicContract: true,
          applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'},
          timersConfirmed: true)
        ..morningNotification = true
        ..weekMessage = true
        ..priceAlert = true,
    };
    for (final MapEntry(key: name, value: make) in homes.entries) {
      for (final (sky, clouds) in [
        ('sunny', const [1.0, 1.0, 1.0]),
        ('grey', const [0.05, 0.05, 0.05]),
      ]) {
        testWidgets('Today, $name, $sky: at most one notice, no error',
            (t) async {
          await _at(_nov3, () async {
            await _today(t, make(), _nov3, clouds: clouds);
            expect(t.takeException(), isNull);
            final shown = _notices(t);
            expect(shown.length, lessThanOrEqualTo(1), reason: '$shown');
            // A second look the same day: the same calm screen.
            await _today(t, make(), _nov3, clouds: clouds);
            expect(t.takeException(), isNull);
            expect(_notices(t), shown);
          });
        });
      }
      testWidgets('Settings, $name: every row once, no error', (t) async {
        t.view.physicalSize = const Size(1080, 9000);
        t.view.devicePixelRatio = 2.5;
        addTearDown(t.view.reset);
        await _at(_nov3, () async {
          await t.pumpWidget(_app(SettingsScreen(settings: make())));
          await t.pumpAndSettle();
          await openSettingsGroups(t);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          for (final k in ['week_melding', 'prijs_melding', 'proefmelding']) {
            expect(find.byKey(ValueKey(k)).evaluate().length,
                lessThanOrEqualTo(1),
                reason: k);
          }
        });
      });
    }
  });

  group('B1. the low-price message gives way: at most two a day', () {
    final day = DateTime(2027, 5, 16);
    final calls = <MethodCall>[];
    Settings berlin() => Settings(
        country: Country.de,
        placeName: 'Berlin',
        lat: 52.5,
        lon: 13.4,
        hasPanels: false,
        dynamicContract: true,
        priceAlert: true)
      ..morningNotification = true;
    // The exchange under 0 from 12:00 to 15:00.
    List<List<PriceHour>> prices() => [
          [
            for (var h = 0; h < 24; h++)
              PriceHour(
                  startUtc: placeToUtc(DateTime(2027, 5, 16, h)),
                  endUtc: placeToUtc(DateTime(2027, 5, 16, h + 1)),
                  mean: h >= 12 && h < 15 ? -5 : 90,
                  rank: PriceRank.normal),
          ],
          const <PriceHour>[],
        ];
    int planned() => calls
        .where((c) => c.method == 'zonedSchedule' && (c.arguments as Map)['id'] == 8)
        .length;
    Future<void> run({bool tonight = false}) => withClock(
        Clock.fixed(placeToUtc(DateTime(2027, 5, 16, 8))),
        () => schedulePriceAlert(berlin(), DateTime(2027, 5, 16, 8), null,
            prices(),
            tonight: tonight));

    setUp(() async {
      priceFilesUrl = 'https://cdn.example';
      priceAlertEnabled = true;
      TestWidgetsFlutterBinding.ensureInitialized();
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      calls.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('dexterous.com/flutter/local_notifications'),
              (call) async {
        calls.add(call);
        return call.method == 'initialize' ? true : null;
      });
      await Notifications.useTimeZone('Europe/Amsterdam');
    });
    tearDown(() {
      priceFilesUrl = '';
      priceAlertEnabled = false;
    });

    test('alone, or with only the morning message: it comes', () async {
      await run();
      expect(planned(), 1);
      calls.clear();
      await NudgeLog.mark(day, nudged: true);
      await run();
      expect(planned(), 1);
    });

    test('the morning message and one tonight: not a third', () async {
      await NudgeLog.mark(day, nudged: true);
      await run(tonight: true);
      expect(planned(), 0);
    });

    test('the evening messages on: one may come tonight, so not a third',
        () async {
      await NudgeLog.mark(day, nudged: true);
      await withClock(
          Clock.fixed(placeToUtc(DateTime(2027, 5, 16, 8))),
          () => schedulePriceAlert(
              berlin()..eveningNotification = true,
              DateTime(2027, 5, 16, 8),
              null,
              prices()));
      expect(planned(), 0);
    });

    test('"Nu goedkoop" today: not the same news twice', () async {
      await SharedPreferencesAsync()
          .setString(cheapNowAtKey, '2027-05-16|2027-05-16T10:00:00.000Z');
      await run();
      expect(planned(), 0);
      // Yesterday's does not count.
      await SharedPreferencesAsync()
          .setString(cheapNowAtKey, '2027-05-15|2027-05-15T10:00:00.000Z');
      await run();
      expect(planned(), 1);
    });
  });
}

List<bool> _flags() => [
      housesEnabled,
      dayShareEnabled,
      tipCardEnabled,
      skyCardNoPanelsEnabled,
      batteryAskEnabled,
      factsEnabled,
      weekMessageEnabled,
      yesterdayOnTodayEnabled,
      rulesScreenEnabled,
      phoneRegionEnabled,
      measuredSavingsEnabled,
      recordDayEnabled,
      priceAlertEnabled,
      monthMessageEnabled,
      newLookEnabled,
    ];

void _setAll(bool on) => _restore(List.filled(15, on));

void _restore(List<bool> v) {
  housesEnabled = v[0];
  dayShareEnabled = v[1];
  tipCardEnabled = v[2];
  skyCardNoPanelsEnabled = v[3];
  batteryAskEnabled = v[4];
  factsEnabled = v[5];
  weekMessageEnabled = v[6];
  yesterdayOnTodayEnabled = v[7];
  rulesScreenEnabled = v[8];
  phoneRegionEnabled = v[9];
  measuredSavingsEnabled = v[10];
  recordDayEnabled = v[11];
  priceAlertEnabled = v[12];
  monthMessageEnabled = v[13];
  newLookEnabled = v[14];
}
