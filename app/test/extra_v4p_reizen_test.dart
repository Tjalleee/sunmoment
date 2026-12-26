// Group P, round 4 (22 December 2026): whole journeys through Today and
// Tomorrow for several households (a Dutch roof, a German balcony set,
// Sydney on hourly prices, a household that just installed the app), at
// several moments of a day. Each test pins one thing that read wrong at
// that moment, or that two parts of the screen said differently.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/extra_v4p_reizen_test.dart
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/plan_row_model.dart';
import 'package:sunmoment/ui/today/timer_reminder.dart';

import 'nep_meldingen.dart';

const _nl = 'Europe/Amsterdam';
final _june = DateTime(2027, 6, 14); // a Monday

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Today at [h]:[m] on [day] in [zone], with the sky of [clouds] (from
/// the day before [day] on). Runs [body] with the clock pinned there.
Future<void> _journey(WidgetTester t, Settings s, DateTime day, int h, int m,
    Future<void> Function() body,
    {String zone = _nl, List<double> clouds = const [1, 1, 1, 0.6]}) async {
  t.view.physicalSize = const Size(1080, 12000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  usePlaceZone(zone);
  useLanguage(s.language);
  final at = placeToUtc(DateTime(day.year, day.month, day.day, h, m));
  await withClock(Clock.fixed(at), () async {
    await Access.startTrialIfNeeded(nowUtc: at);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values)
          Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: TodayScreen(
        settings: s,
        autoTomorrow: true,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(day.year, day.month, day.day)
                .subtract(const Duration(days: 1)),
            cloudFactorPerDay: clouds),
      ),
    ));
    await _settle(t);
    await body();
  });
}

Future<void> _tab(WidgetTester t, String label) async {
  await t.tap(find.descendant(
      of: find.byType(SegmentedButton<int>), matching: find.text(label)));
  await _settle(t);
}

int _selectedTab(WidgetTester t) =>
    t.widget<SegmentedButton<int>>(find.byType(SegmentedButton<int>))
        .selected
        .first;

Settings _roof({Set<String>? appliances}) => Settings(
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    panels: 12,
    applianceIds: appliances ?? {'wasmachine', 'vaatwasser'});

/// A phone that refuses to plan a message.
class _RefusingPhone extends FakeNotificationStore {
  @override
  Future<Object?> handle(MethodCall call) async {
    if (call.method == 'zonedSchedule') {
      throw PlatformException(code: 'error', message: 'refused');
    }
    return super.handle(call);
  }
}

DateTime _at(int h, [int m = 0]) => placeToUtc(DateTime(2027, 6, 15, h, m));

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  group('P1 "Zet de timer morgenochtend" never above a timer to set now',
      () {
    // A 24-hour washer timer reaches tomorrow's run at 22:00; a dishwasher
    // with a 3-hour timer does not.
    const shortTimer = Appliance(
        id: 'vaatwasser',
        peakKw: 0.8,
        programDuration: Duration(minutes: 150),
        peakDuration: Duration(minutes: 150),
        timerKind: TimerKind.readyIn,
        maxTimerAhead: Duration(hours: 3));
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: _at(10),
        windowEndUtc: _at(17),
        maxSurplusKw: 3,
        runs: [
          PlannedRun(appliance: Appliance.washer, startUtc: _at(11)),
          PlannedRun(appliance: shortTimer, startUtc: _at(13)),
        ]);

    PlanRows rows({bool timerUnknown = false}) {
      final now = placeToUtc(DateTime(2027, 6, 14, 22));
      return PlanRows.of(
          plan: plan,
          runs: runViews(plan, now),
          nowUtc: now,
          today: false,
          timerUnknown: timerUnknown);
    }

    setUp(() => usePlaceZone(_nl));

    test('one timer within reach: no note; the other row says its own time',
        () {
      final r = rows();
      expect(r.morningNote, isFalse);
      final washer = r.rows.firstWhere((x) => x.applianceId == 'wasmachine');
      final dish = r.rows.firstWhere((x) => x.applianceId == 'vaatwasser');
      expect(washer.action, PlanRowAction.instruction);
      expect(washer.line, startsWith('Zet de timer op'));
      // Not the bare start: "Nog te ver weg … vanaf …" with its reminder.
      expect(dish.action, PlanRowAction.beyondRange);
    });

    test('timer not chosen yet: no timer note above "Laat hem … starten"', () {
      expect(rows(timerUnknown: true).morningNote, isFalse);
    });

    testWidgets('Tomorrow at 22:45: the washer row and the note agree',
        (t) => _journey(t, _roof(), _june, 22, 45, () async {
              expect(_selectedTab(t), 1);
              // The washer's timer can be set now …
              expect(find.text(S.zetTimerOp(S.uren(const Duration(hours: 12)))), findsOneWidget);
              // … so no "Zet de timer morgenochtend" above the list.
              expect(find.text(S.timersMorgen(1)), findsNothing);
              expect(find.text(S.timersMorgen(2)), findsNothing);
              expect(t.takeException(), isNull);
            }));

    testWidgets('Tomorrow at 19:30: both still beyond reach, each says when',
        (t) => _journey(t, _roof(), _june, 19, 30, () async {
              expect(find.byKey(const ValueKey('herinner_me_wasmachine')),
                  findsOneWidget);
              expect(find.byKey(const ValueKey('herinner_me_vaatwasser')),
                  findsOneWidget);
            }));

    testWidgets('just installed (timer not chosen): no "Zet de timers"',
        (t) => _journey(
                t,
                _roof()
                  ..timersConfirmed = false
                  ..timerReachConfirmed = false,
                _june,
                22,
                45, () async {
              expect(_selectedTab(t), 1);
              expect(find.text(S.timersMorgen(2)), findsNothing);
              expect(find.textContaining('Laat hem rond'), findsWidgets);
            }));
  });

  group('P2 balcony set', () {
    Settings berlin() => Settings(
        language: AppLanguage.de,
        country: Country.de,
        placeName: 'Berlin',
        lat: 52.5,
        lon: 13.4,
        panels: 2,
        plugInSolar: true,
        applianceIds: {'wasmachine', 'vaatwasser'});

    testWidgets(
        'a plan on the set: never "Du musst dafür nichts planen" above it',
        (t) => _journey(t, berlin(), _june, 7, 0, () async {
              // The machines run on the set today …
              expect(find.text(S.planVoor(isToday: true)), findsOneWidget);
              expect(find.byKey(const ValueKey('log')), findsWidgets);
              // … so not "Was dein Set heute liefert, verbraucht dein Haus
              // schon selbst".
              expect(find.byKey(const ValueKey('balkon_zelf')), findsNothing);
              expect(find.text(S.balkonAllesZelf), findsNothing);
            }, zone: 'Europe/Berlin'));

    testWidgets('after midnight too',
        (t) => _journey(t, berlin(), _june, 0, 30, () async {
              expect(find.text(S.balkonAllesZelf), findsNothing);
            }, zone: 'Europe/Berlin'));
  });

  group('P3 the timer question after sunset', () {
    Settings fresh() => _roof()
      ..timersConfirmed = false
      ..timerReachConfirmed = false;

    testWidgets('in the morning the plan asks for the timer first',
        (t) => _journey(t, fresh(), _june, 7, 0, () async {
              // The head gives a clock time ("laat hem rond 10:00
              // starten"); the question card below asks the timer.
              expect(find.byKey(const ValueKey('log')), findsWidgets);
            }));

    testWidgets('every run of today over: no loud "Kies eerst je timer"',
        (t) => _journey(t, fresh(), _june, 19, 30, () async {
              await _tab(t, S.vandaag);
              expect(find.text(S.momentVoorbij), findsWidgets);
              expect(find.text(S.kiesEerstTimer), findsNothing);
            }));
  });

  group('P4 hourly prices: a reminder in the awake hours', () {
    setUp(() {
      nemPricesEnabled = true;
      priceFilesUrl = 'https://cdn.example';
      // Cheap 10:00–15:00 NEM time (negative), dear 17:00–21:00.
      priceHttpClient = () => MockClient((req) async {
            final day = req.url.pathSegments.last.replaceAll('.json', '');
            final d = DateTime.tryParse(day);
            if (d == null) return http.Response('', 404);
            return http.Response(
                jsonEncode({
                  'v': 1,
                  'zone': 'NSW1',
                  'day': day,
                  'start': DateTime.utc(d.year, d.month, d.day)
                      .subtract(const Duration(hours: 10))
                      .toIso8601String(),
                  'step': 30,
                  'unit': 'AUD/MWh',
                  'p': [
                    for (var i = 0; i < 48; i++)
                      i >= 20 && i < 30
                          ? -10.0
                          : (i >= 34 && i < 42 ? 300.0 : 90.0)
                  ],
                  'src': 'AEMO (NEMWEB)',
                }),
                200);
          });
    });
    tearDown(() {
      nemPricesEnabled = kNemPrices;
      priceFilesUrl = '';
      priceHttpClient = http.Client.new;
    });

    Settings sydney() => Settings(
        language: AppLanguage.en,
        country: Country.world,
        placeName: 'Sydney',
        placeCc: 'AU',
        placeTz: 'Australia/Sydney',
        placeAdm: 'AU-NSW',
        lat: -33.87,
        lon: 151.21,
        azimuthDeg: 0,
        panels: 16,
        dynamicContract: true,
        contract: Contract(kind: ContractKind.dynamic),
        applianceIds: {'wasmachine', 'vaatwasser'});

    testWidgets(
        'a grey winter evening: "Set it tomorrow morning" and a reminder '
        'at 07:00, not at midnight',
        (t) => _journey(t, sydney(), DateTime(2027, 7, 12), 20, 30, () async {
              if (_selectedTab(t) != 0) await _tab(t, S.vandaag);
              final button = find.byKey(const ValueKey('herinner_me_wasmachine'));
              expect(button, findsOneWidget);
              expect(
                  find.descendant(
                      of: button,
                      matching: find.text(S.fHerinnerMeMorgen('07:00'))),
                  findsOneWidget);
              expect(find.text(S.fHerinnerMeMorgen('00:00')), findsNothing);
              expect(t.takeException(), isNull);
            },
                zone: 'Australia/Sydney',
                clouds: const [0.1, 0.1, 0.1, 0.1, 0.1]));

    // AEMO's prices for tomorrow are a pre-dispatch forecast, remade
    // until the day itself: never "Tomorrow's prices are fixed".
    testWidgets('Tomorrow in the evening: NEM prices are not called fixed',
        (t) => _journey(t, sydney(), DateTime(2027, 1, 12), 20, 30, () async {
              expect(_selectedTab(t), 1);
              expect(find.text(S.planVoor(isToday: false)), findsOneWidget);
              expect(find.byKey(const ValueKey('prijs_vast_zon_schatting')),
                  findsNothing);
              expect(find.text(S.prijsVastZonSchatting), findsNothing);
            }, zone: 'Australia/Sydney'));
  });

  group('P5 the day settled', () {
    testWidgets(
        'one started, the other "Vandaag niet": the card says it is settled',
        (t) => _journey(t, _roof(), _june, 12, 0, () async {
              await t.tap(find.byKey(const ValueKey('log')).first);
              await _settle(t);
              expect(find.byKey(const ValueKey('alles_geregeld')),
                  findsNothing);
              await t.tap(find.text(S.andersMenu).last);
              await _settle(t);
              await t.tap(find.byKey(const ValueKey('vandaag_niet_vaatwasser')));
              await _settle(t);
              expect(find.text(S.pHeroAllesGeregeld), findsOneWidget);
              // Never "Alles aangezet" while one was left for today.
              expect(find.text(S.heroAllesAan), findsNothing);
            }));

    testWidgets('both started: still "Alles aangezet"',
        (t) => _journey(t, _roof(), _june, 12, 0, () async {
              await t.tap(find.byKey(const ValueKey('log')).first);
              await _settle(t);
              await t.tap(find.byKey(const ValueKey('log')).first);
              await _settle(t);
              expect(find.text(S.heroAllesAan), findsOneWidget);
              expect(find.text(S.pHeroAllesGeregeld), findsNothing);
            }));

    testWidgets('only "Vandaag niet": no "geregeld" line (nothing started)',
        (t) => _journey(t, _roof(appliances: {'wasmachine'}), _june, 12, 0,
                () async {
              await t.tap(find.text(S.andersMenu).last);
              await _settle(t);
              await t.tap(find.byKey(const ValueKey('vandaag_niet_wasmachine')));
              await _settle(t);
              expect(find.text(S.pHeroAllesGeregeld), findsNothing);
            }));
  });

  group('P6 "Herinner me" that the phone refuses', () {
    testWidgets('says so instead of nothing', (t) async {
      ensureTzLoaded();
      usePlaceZone(_nl);
      final at = placeToUtc(DateTime(2027, 5, 10, 21));
      await withClock(Clock.fixed(at), () async {
        await t.runAsync(() async {
          AndroidFlutterLocalNotificationsPlugin.registerWith();
          _RefusingPhone().install();
          await Notifications.useTimeZone(_nl);
        });
        final run = PlannedRun(
            appliance: Appliance.washer
                .copyWith(maxTimerAhead: const Duration(hours: 3)),
            startUtc: placeToUtc(DateTime(2027, 5, 11, 11)));
        await t.pumpWidget(MaterialApp(
            home: Scaffold(
                body: TimerReminderButton(
                    run: run,
                    settableFromUtc:
                        placeToUtc(DateTime(2027, 5, 11, 8))))));
        for (var i = 0; i < 5; i++) {
          await t.runAsync(() => Future<void>.delayed(Duration.zero));
          await t.pump();
        }
        await t.tap(find.byKey(const ValueKey('herinner_me_wasmachine')));
        for (var i = 0; i < 8; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await t.pump();
        }
        expect(find.text(S.pHerinneringMislukt), findsOneWidget);
        // The button stays, to try again.
        expect(find.byKey(const ValueKey('herinner_me_wasmachine')),
            findsOneWidget);
      });
    });
  });

  test('P new strings: every language its own text', () {
    final nl = <String>[];
    for (final l in AppLanguage.values) {
      useLanguage(l);
      final texts = [S.pHerinneringMislukt, S.pHeroAllesGeregeld];
      if (l == AppLanguage.nl) {
        nl.addAll(texts);
      } else {
        for (var i = 0; i < texts.length; i++) {
          expect(texts[i], isNot(nl[i]), reason: '$l');
          expect(texts[i].trim(), isNotEmpty);
        }
      }
    }
    useLanguage(AppLanguage.nl);
  });

  group('P9 cheap hours after midnight: each moment once', () {
    Settings dayNight() => _roof()
      ..contract =
          const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');

    test('00:30: from now, the night after apart', () {
      usePlaceZone(_nl);
      final night = placeToUtc(DateTime(2026, 11, 18, 0, 30));
      expect(greyCheapWindows(dayNight(), 0, fromUtc: night),
          '00:30–07:00, 23:00–07:00');
      final spans = greyCheapSpans(dayNight(), 0, fromUtc: night)!;
      for (var i = 1; i < spans.length; i++) {
        expect(spans[i].fromUtc.isAfter(spans[i - 1].toUtc), isTrue);
      }
      expect(spans.first.fromUtc, night);
    });

    test('09:00: only tonight, untouched', () {
      usePlaceZone(_nl);
      expect(
          greyCheapWindows(dayNight(), 0,
              fromUtc: placeToUtc(DateTime(2026, 11, 18, 9))),
          '23:00–07:00');
    });

    test('23:30: the night under way from now', () {
      usePlaceZone(_nl);
      expect(
          greyCheapWindows(dayNight(), 0,
              fromUtc: placeToUtc(DateTime(2026, 11, 18, 23, 30))),
          '23:30–07:00');
    });
  });

  group('P10 "Zo werkt het" names the button only where it is', () {
    test('every language: without the button, without its name', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final timer in [true, false]) {
          final word = timer ? S.timerGezet : S.gedaan;
          final full = S.eersteWeek(panelen: true, timer: timer);
          final short = S.eersteWeek(panelen: true, timer: timer, knop: false);
          expect(full, contains(word), reason: '$l');
          expect(short, isNot(contains(word)), reason: '$l');
          expect(full, startsWith(short), reason: '$l');
          expect(short.trim(), short, reason: '$l');
        }
      }
      useLanguage(AppLanguage.nl);
    });

    testWidgets('the plan for tomorrow in the evening: no "Timer gezet" hint',
        (t) => _journey(t, _roof(), _june, 22, 45, () async {
              expect(_selectedTab(t), 1);
              final card = find.byKey(const ValueKey('eerste_week'));
              if (card.evaluate().isNotEmpty) {
                expect(
                    find.descendant(
                        of: card,
                        matching: find.textContaining(S.timerGezet)),
                    findsNothing);
              }
              expect(find.text(S.eersteWeek(panelen: true)), findsNothing);
            }));

    testWidgets('today in the morning: the hint names the button',
        (t) => _journey(t, _roof(), _june, 7, 0, () async {
              expect(_selectedTab(t), 0);
              expect(
                  find.text(S.eersteWeek(panelen: true, knop: false)),
                  findsNothing);
            }));
  });
}
