// Two weeks of daily use: the messages and the widget name the machine to
// switch on by hand, the plan of a few hours ago says that a new one is on
// its way, and an undo takes back the whole move.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_as_dagelijks_test.dart
import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/scheduler.dart';
import 'package:sunmoment/core/day_inputs.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/money_starts.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/brightsky.dart' show groupByLocalDay;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/forecast_cache.dart';
import 'package:sunmoment/data/forecast_fetch.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/today/timer_question_card.dart';

import 'helpers_groep_w.dart';
import 'helpers_settings.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      home: home,
    );

Settings _roof({int step = 60}) => Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: true,
      panels: 10,
      timersConfirmed: true,
      applianceIds: {'wasmachine', 'vaatwasser'},
    )
      ..washerTimerKind = TimerKind.startIn
      ..dishwasherTimerKind = TimerKind.startIn
      ..washerTimerStepMinutes = step
      ..dishwasherTimerStepMinutes = step;

final _day = DateTime(2027, 6, 15);
final _morning = DateTime.utc(2027, 6, 15, 5, 30);

final _weather = FakeWeatherSource(
    firstDayUtc: DateTime.utc(2027, 6, 14),
    cloudFactorPerDay: List.filled(8, 1.0));

void _phone() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

class _Gate implements WeatherSource {
  final gate = Completer<List<WeatherStep>>();
  @override
  String get attribution => '';
  @override
  Future<List<WeatherStep>> forecast(
          {required double latitude,
          required double longitude,
          int days = 2}) =>
      gate.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    useLanguage(AppLanguage.nl);
    _phone();
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    final m = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    m.setMockMethodCallHandler(
        const MethodChannel('dexterous.com/flutter/local_notifications'),
        (call) async => call.method == 'initialize' ? true : null);
    m.setMockMethodCallHandler(
        const MethodChannel('app.sunmoment/widget'), (call) async => null);
  });

  group('a machine to switch on by hand', () {
    setUp(() => usePlaceZone('Europe/Amsterdam'));
    tearDown(() => usePlaceZone(null));

    // The two machines with three-hour steps on a day whose sun has room
    // for one timer start and one start by hand.
    DayPlan plan(Settings s) => buildDayPlan(
        steps: [
          for (var h = 4; h < 22; h++)
            WeatherStep(
                startUtc: placeToUtc(DateTime(2027, 6, 15, h)),
                duration: const Duration(hours: 1),
                ghi: 0,
                dni: 0,
                dhi: 0,
                temperatureC: 20,
                windMs: 2),
        ],
        acKw: [for (var h = 4; h < 22; h++) h >= 9 && h < 15 ? 4.0 : 0.0],
        appliances: s.toAppliances(),
        someoneHome: true,
        afterSun: true);

    test('one rule: home, on the grid, no price plan, not started', () {
      final s = _roof(step: 180);
      final p = plan(s);
      final by = handStartsFor(s, p, _day, fromUtc: _morning);
      expect(by, hasLength(1));
      expect(handStartsFor(s, p, _day, fromUtc: _morning,
          except: by.keys.toSet()), isEmpty);
      s.contract = const Contract(kind: ContractKind.dynamic);
      expect(handStartsFor(s, p, _day, fromUtc: _morning), isEmpty);
    });

    test('the morning message says it, before the way to the plan', () {
      final s = _roof(step: 180);
      final p = plan(s);
      final by = handStartsFor(s, p, _day, fromUtc: _morning);
      final msg = buildMorningMessage(p, _morning)!;
      final line = '${S.applianceName(by.keys.single)}: start om '
          '${clockAt(by.values.single)}';
      expect(morningBodyWithPlan(msg.body, p, _morning),
          isNot(contains(line)));
      expect(morningBodyWithPlan(msg.body, p, _morning, byHand: by),
          contains('\n$line'));
    });

    test('the widget has it on its extra line', () async {
      debugNoMoneyStarts = true;
      addTearDown(() => debugNoMoneyStarts = false);
      final s = _roof(step: 180);
      var seen = 0;
      for (var m = 1; m <= 12; m++) {
        final day = DateTime(2027, m, 15);
        final now = placeToUtc(DateTime(2027, m, 15, 7, 30));
        final byDay = groupByLocalDay(await FakeWeatherSource(
                firstDayUtc: DateTime.utc(2027, m, 15),
                cloudFactorPerDay: List.filled(4, 1.0))
            .forecast(latitude: 52.1, longitude: 5.1, days: 4));
        await withClock(Clock.fixed(now), () async {
          final by = handStartsFor(s, planDay(s, byDay, day).plan, day,
              fromUtc: now);
          _phone();
          await Access.startTrialIfNeeded(nowUtc: now);
          await syncWidgetForTest(s, byDay, placeTime(now), madeUtc: now);
          final p = await SharedPreferences.getInstance();
          await p.reload();
          final extra = p.getString('zn_today_extra_on_day');
          if (by.isEmpty) {
            expect(extra ?? '', isNot(contains('start om')));
          } else {
            seen++;
            expect(extra, contains(clockAt(by.values.first)));
          }
        });
      }
      expect(seen, greaterThan(0));
    });

    test('the evening message points at the plan for it', () {
      final p = plan(_roof(step: 180));
      final eve = DateTime.utc(2027, 6, 14, 18);
      expect(p.runs, hasLength(1));
      expect(buildEveningMessage(p, eve)!.body,
          isNot(endsWith(S.tikVoorPlan)));
      expect(buildEveningMessage(p, eve, byHand: true)!.body,
          endsWith(S.tikVoorPlan));
    });
  });

  test('an unanswered question lets the next one have its day', () {
    addTearDown(() => askedDays = const {});
    final s = _roof()..openAsks = {Settings.askBattery, Settings.askNotify};
    TodayAsk? ask(String day) => nextAsk(s, timeMatters: true, today: day);
    askedDays = const {};
    expect(ask('2027-06-15'), TodayAsk.battery);
    askedDays = {'battery': '2027-06-15'};
    expect(ask('2027-06-15'), TodayAsk.battery);
    expect(ask('2027-06-16'), TodayAsk.notify);
    askedDays = {'battery': '2027-06-15', 'notify': '2027-06-16'};
    expect(ask('2027-06-17'), TodayAsk.battery);
  });

  testWidgets('no answer of the timer question is cut off with large text',
      (t) async {
    await t.runAsync(loadRoboto);
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(MediaQuery.withClampedTextScaling(
        minScaleFactor: 1.6,
        maxScaleFactor: 1.6,
        child: Scaffold(
            body: ListView(padding: const EdgeInsets.all(16), children: [
          TimerQuestionCard(
              settings: _roof()..timersConfirmed = false, onChanged: () {}),
        ])))));
    await t.pumpAndSettle();
    final chip = find.byKey(const ValueKey('timer_vaatwasser_endTime'));
    expect(chip, findsOneWidget);
    final text = find.descendant(of: chip, matching: find.byType(RichText));
    for (final e in text.evaluate()) {
      final box = e.renderObject! as RenderParagraph;
      if (!box.text.toPlainText().contains('(')) continue;
      // One line only fits when it is no wider than its own box.
      final need = box.getMaxIntrinsicWidth(double.infinity);
      final lines = (box.size.height / box.getMaxIntrinsicHeight(4000)).round();
      expect(lines > 1 || need <= box.size.width + 0.5, isTrue,
          reason: '$need in ${box.size}');
    }
  });

  testWidgets('an undo after country and town takes back both', (t) async {
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    final s = _roof()..shadeUntilMin = 9 * 60;
    await t.pumpWidget(_app(SettingsScreen(settings: s)));
    await t.pumpAndSettle();
    await openSettingsGroups(t);
    await t.pumpAndSettle();
    t.widget<CountryPicker>(find.byType(CountryPicker)).onChanged('DE');
    await t.pumpAndSettle();
    await t.tap(_key('zelfde_panelen'));
    await t.pumpAndSettle();
    final town = Country.de.places.firstWhere((p) => p.name == 'Hamburg');
    t.widget<PlacePicker>(find.byType(PlacePicker)).onSelected(town);
    await t.pumpAndSettle();
    expect(s.placeName, 'Hamburg');
    await t.tap(find.text(S.ongedaanMaken));
    await t.pumpAndSettle();
    expect(s.country, Country.nl);
    expect(s.placeName, 'Utrecht');
    expect(s.shadeUntilMin, 9 * 60);
  });

  testWidgets('an emptied price field does not pull the page up', (t) async {
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    final s = _roof()
      ..country = Country.de
      ..placeName = 'Berlin'
      ..ownTariff =
          const OwnTariff(price: 0.30, export: 0.08, currency: 'EUR');
    await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: true)));
    await t.pumpAndSettle();
    await openSettingsGroups(t);
    await t.pumpAndSettle();
    final part = _key('groep_prijs');
    final field =
        find.descendant(of: part, matching: find.byType(TextField)).first;
    await t.ensureVisible(field);
    final before = t.getSize(part).height;
    expect(_key('tarief_resultaat'), findsOneWidget);
    await t.tap(field);
    await t.pump();
    await t.enterText(field, '');
    await t.pumpAndSettle();
    expect(_key('tarief_resultaat'), findsNothing);
    final box = t.renderObject<RenderBox>(
        find.ancestor(of: part, matching: find.byType(Focus)).first);
    expect(box.size.height, greaterThanOrEqualTo(before));
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    expect(box.size.height, lessThan(before));
  });

  testWidgets('the plan of a few hours ago: a line while the new one comes',
      (t) async {
    await withClock(Clock.fixed(_morning), () async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      resetForecastFetch();
      final s = _roof();
      final net = _Gate();
      Future<void> wait(Duration d) async {
        await t.pump(d);
        for (var i = 0; i < 6; i++) {
          await t.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 20)));
          await t.pump();
        }
      }

      late List<WeatherStep> steps;
      await t.runAsync(() async {
        await s.save();
        await Access.startTrialIfNeeded(nowUtc: _morning);
        steps = await _weather.forecast(latitude: 52.1, longitude: 5.1, days: 6);
        await ForecastCache(
                fetchedUtc: _morning.subtract(const Duration(hours: 3)),
                lat: s.lat,
                lon: s.lon,
                steps: steps)
            .save();
      });
      await t.pumpWidget(_app(TodayScreen(settings: s, weather: net)));
      await wait(kQuickForecast);
      await wait(const Duration(milliseconds: 50));
      expect(_key('weerbericht_bezig'), findsOneWidget);
      net.gate.complete(steps);
      await wait(const Duration(milliseconds: 100));
      expect(_key('weerbericht_bezig'), findsNothing);
      await t.pumpWidget(const SizedBox());
      await wait(kSlowForecast);
    });
  });
}
