// What the screens say in the first weeks: one answer on a grey day, the
// next tap when several towns match, an empty savings screen without the
// explanation of figures that are not there, and each card its own stop
// for a screen reader.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_as_schermen_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/background/scheduler.dart'
    show eveningOutOfReach;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/flex_load.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/data/yield_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/kwh_info.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/extras.dart';
import 'package:sunmoment/ui/today/flex_card.dart';
import 'package:sunmoment/ui/today/tariff_day.dart';
import 'package:sunmoment/ui/today/timer_question_card.dart';
import 'package:sunmoment/ui/today/today_model.dart';

Finder _key(String k) => find.byKey(ValueKey(k));

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Settings _roof() => Settings(
      country: Country.nl,
      placeName: 'Utrecht',
      lat: 52.1,
      lon: 5.1,
      hasPanels: true,
      panels: 10,
      timersConfirmed: true,
      applianceIds: {'wasmachine', 'vaatwasser'},
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)));
    await t.pump(const Duration(milliseconds: 60));
  }
}

Future<void> _today(WidgetTester t, Settings s, double sky,
    {double? next}) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  await Access.startTrialIfNeeded(nowUtc: clock.now().toUtc());
  final d = placeNow();
  await t.pumpWidget(_app(TodayScreen(
      key: UniqueKey(),
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(d.year, d.month, d.day),
          cloudFactorPerDay: [sky, ...List.filled(5, next ?? sky)]))));
  await _settle(t);
}

String _texts(WidgetTester t) => t
    .widgetList<RichText>(find.byType(RichText))
    .map((w) => w.text.toPlainText())
    .join('\n');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadWorldPlaces);
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  tearDown(() => usePlaceZone(null));

  void tall(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 9000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
  }

  testWidgets('a grey day: a moment per machine, or one window, not both',
      (t) async {
    tall(t);
    var perMachine = 0;
    final must = S.moetHetVandaag('', isToday: true).split('?').first;
    final best = S.lGrijsBeste('Vaatwasser', '\u0001').split('\u0001').first;
    await withClock(Clock.fixed(DateTime.utc(2027, 1, 12, 7)), () async {
      for (final sky in [0.1, 0.2, 0.3, 0.4, 0.5]) {
        await _today(t, _roof(), sky, next: 1);
        final text = _texts(t);
        if (!text.contains(best)) continue;
        perMachine++;
        expect(text, isNot(contains('$must?')), reason: '$sky');
      }
    });
    expect(perMachine, greaterThan(0));
  });

  testWidgets('each card is its own stop; the chips hold their own hint',
      (t) async {
    tall(t);
    final h = t.ensureSemantics();
    await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 7)), () async {
      await _today(
          t, _roof()..openAsks = {Settings.askAssumptions}, 1.0);
      expect(_key('aanname_knopjes'), findsOneWidget);
      final nodes = t.semantics
          .simulatedAccessibilityTraversal()
          .map((n) => n.getSemanticsData())
          .toList();
      final hinted =
          nodes.where((d) => d.hint.contains(S.aannameChipsHint)).toList();
      expect(hinted, isNotEmpty);
      for (final d in hinted) {
        expect(d.flagsCollection.isButton, isTrue);
        expect(d.hint, S.aannameChipsHint);
      }
      // "The app assumes:" is not read in one breath with the sun's card.
      final head =
          nodes.firstWhere((d) => d.label.contains(S.aannameChipsKop));
      expect(head.label, S.aannameChipsKop);
    });
    h.dispose();
  });

  testWidgets('several towns of that name: tap yours in the list', (t) async {
    tall(t);
    t.platformDispatcher.localeTestValue = const Locale('nl', 'NL');
    addTearDown(t.platformDispatcher.clearLocaleTestValue);
    await t.pumpWidget(_app(OnboardingScreen(onFinished: (_) {})));
    await _settle(t);
    await t.tap(_key('panelen_ja'));
    await t.pumpAndSettle();
    await t.tap(find.text(S.verder));
    await t.pumpAndSettle();
    final field = find.byType(TextField).first;
    Future<void> show(String typed) async {
      await t.enterText(field, typed);
      await _settle(t);
      final go = find.byType(FilledButton).last;
      await t.ensureVisible(go);
      await t.tap(go);
      await _settle(t);
    }

    await show('Zwolle');
    expect(find.text(S.kiesPlaatsUitLijst), findsOneWidget);
    await show('Qqqq');
    expect(find.text(S.kiesPlaatsUitLijst), findsNothing);
    expect(find.text(S.kiesEerstPlaats), findsOneWidget);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('nothing counted yet: no explanation of absent figures',
      (t) async {
    tall(t);
    await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 7)), () async {
      await t.pumpWidget(
          _app(SavingsScreen(settings: _roof(), log: SunLog([]))));
      await t.pumpAndSettle();
      expect(find.text(S.zonweekLeegUitleg(S.timerGezet, S.gedaan)),
          findsOneWidget);
      expect(_key('zonder_thuisbatterij'), findsNothing);
      expect(_key('overzicht_vergelijk'), findsNothing);
      expect(find.text(S.controleTitel), findsNothing);

      final log = SunLog(['2027-06-15|wasmachine']);
      await t.pumpWidget(
          _app(SavingsScreen(key: UniqueKey(), settings: _roof(), log: log)));
      await t.pumpAndSettle();
      expect(_key('zonder_thuisbatterij'), findsOneWidget);
      expect(find.text(S.controleTitel), findsOneWidget);
    });
  });

  testWidgets('a German timer choice is read with one full stop', (t) async {
    final h = t.ensureSemantics();
    useLanguage(AppLanguage.de);
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
            child: TimerQuestionCard(
                settings: _roof()..timersConfirmed = false,
                onChanged: () {})))));
    await t.pump();
    final label = t
        .getSemantics(_key('timer_wasmachine_readyIn'))
        .label;
    expect(label, contains(S.timerKlaarOverUitleg));
    expect(label, isNot(contains('..')));
    useLanguage(AppLanguage.nl);
    h.dispose();
  });

  Widget scroll(Widget child) =>
      _app(Scaffold(body: SingleChildScrollView(child: child)));

  testWidgets('the boiler: this day first, the clock change last', (t) async {
    tall(t);
    final day = DateTime(2027, 3, 8);
    final noon = DateTime.utc(2027, 3, 8, 8);
    await withClock(Clock.fixed(DateTime.utc(2027, 3, 8, 5)), () async {
      await t.pumpWidget(scroll(FlexCard(
          data: DayData(
              day,
              const [],
              const [],
              DayPlan(
                  verdict: DayVerdict.zonnig,
                  windowStartUtc: noon,
                  windowEndUtc: noon.add(const Duration(hours: 7)),
                  maxSurplusKw: 5,
                  runs: const []),
              null,
              hasForecast: true),
          settings: _roof()
            ..panels = 16
            ..boiler = BoilerKind.electric)));
      await t.pump();
      final line = _texts(t)
          .split('\n')
          .where((l) => l.trim().isNotEmpty)
          .toList();
      final clockAt =
          line.indexWhere((l) => l.contains('wordt de klok een uur verzet'));
      expect(clockAt, greaterThan(0), reason: '$line');
      final status = [
        S.boilerKlokGenoeg(today: true),
        S.boilerKlokDeels(today: true),
        S.boilerKlokWeinig(today: true),
      ]
          .map((x) => line.indexWhere((l) => l.contains(x)))
          .where((i) => i >= 0);
      expect(status, isNotEmpty, reason: '$line');
      expect(status.single, lessThan(clockAt));
    });
  });

  testWidgets('checking it yourself off-grid: no meter', (t) async {
    await t.pumpWidget(scroll(const SelfCheckLines()));
    expect(find.text(S.controleNet), findsOneWidget);
    await t.pumpWidget(scroll(const SelfCheckLines(offGrid: true)));
    expect(find.text(S.controleNet), findsNothing);
    expect(find.text(S.controleBesparing), findsOneWidget);
  });

  testWidgets('comparing contracts without an own price: one button, no '
      'fields yet', (t) async {
    tall(t);
    final s = _roof();
    await t.pumpWidget(
        scroll(ContractCompareCard(settings: s, onOpenTariff: () async {})));
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.byType(TextButton), findsOneWidget);
    await t.pumpWidget(scroll(ContractCompareCard(
        key: UniqueKey(),
        settings: _roof()
          ..ownTariff = const OwnTariff(price: 0.3, export: 0.1, currency: 'EUR'),
        onOpenTariff: () async {})));
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsWidgets);
  });

  Future<void> tariff(WidgetTester t, Settings s, {int hour = 9}) async {
    await withClock(Clock.fixed(DateTime.utc(2026, 11, 18, hour, 30)), () async {
      await t.pumpWidget(scroll(TariffDayCard(
          key: UniqueKey(),
          settings: s,
          day: DateTime(2026, 11, 18),
          isToday: true,
          onOpenPrices: () {})));
      await t.pump(const Duration(milliseconds: 200));
    });
  }

  testWidgets('cheap hours, timer not known: the start once, and no timer '
      'setting in the head', (t) async {
    tall(t);
    for (final hour in [9, 22]) {
      await tariff(
          t,
          Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              hasPanels: false,
              applianceIds: const {'wasmachine', 'vaatwasser'},
              timersConfirmed: false,
              contract: const Contract(
                  kind: ContractKind.timeOfUse, preset: 'nl_dubbel')),
          hour: hour);
      final text = _texts(t);
      String lead(String Function(String) f) => f('\u0001').split('\u0001')[0];
      expect(text, contains(lead(S.laatRondStarten)), reason: '$hour');
      expect(text, isNot(contains(lead(S.startRond))), reason: '$hour');
      expect(text.toLowerCase(),
          isNot(contains(lead(S.timerZetVanaf).toLowerCase())),
          reason: '$hour');
    }
  });

  testWidgets('no contract told yet: the link asks how you pay', (t) async {
    tall(t);
    await tariff(
        t,
        Settings(
            country: Country.nl,
            placeName: 'Utrecht',
            lat: 52.1,
            lon: 5.1,
            hasPanels: false,
            applianceIds: const {'wasmachine'},
            timersConfirmed: true,
            contract: const Contract(kind: ContractKind.unknown)));
    expect(find.text(S.contractVraag), findsOneWidget);
    expect(find.text(S.eenPrijsAnders), findsNothing);
  });

  testWidgets('in the evening the day card says that its sun is over',
      (t) async {
    tall(t);
    for (final (utcHour, over) in [(6, false), (19, true)]) {
      await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, utcHour)),
          () async {
        await _today(t, _roof(), 1.0);
        expect(find.textContaining(S.zonnigsteUrenVoorbij),
            over ? findsOneWidget : findsNothing,
            reason: '$utcHour: ${_texts(t)}');
      });
    }
  });

  testWidgets('"Klopte gisteren?" keeps its distance to the next card',
      (t) async {
    tall(t);
    await withClock(Clock.fixed(DateTime.utc(2027, 5, 20, 8)), () async {
      final s = _roof();
      final log = YieldLog(baselineK: 1.0, baselineFor: s.baselineFingerprint);
      log.expected['2027-05-19'] = 20;
      await t.runAsync(() => log.save());
      await t.pumpWidget(scroll(Column(children: [
        YesterdayCard(settings: s, onChanged: () {}),
        const Text('next', key: ValueKey('next')),
      ])));
      await _settle(t);
      expect(find.text(S.kloptGisteren), findsOneWidget);
      final card = t.getRect(find
          .ancestor(
              of: find.text(S.kloptGisteren), matching: find.byType(Material))
          .first);
      expect(t.getRect(_key('next')).top - card.bottom,
          greaterThanOrEqualTo(12));
    });
  });

  test('a town found by its name in another language shows that name', () {
    final naples = searchWorldPlaces('Napoli', cc: 'IT')
        .firstWhere((p) => p.name == 'Naples');
    expect(foundTownName(naples, 'napoli'), 'Naples (\u2068Napoli\u2069)');
    expect(foundTownName(naples, 'Nap'), 'Naples');
    expect(foundTownName(naples, ''), 'Naples');
  });

  test('evening before, timer not known: a clock time needs no reach', () {
    final day = DateTime(2027, 6, 16);
    final s = _roof()..timersConfirmed = false;
    final washer =
        s.toAppliances().firstWhere((a) => a.id == 'wasmachine');
    final plan = DayPlan(
        verdict: DayVerdict.zonnig,
        windowStartUtc: DateTime.utc(2027, 6, 16, 8),
        windowEndUtc: DateTime.utc(2027, 6, 16, 16),
        maxSurplusKw: 4,
        runs: [
          PlannedRun(
              appliance: washer.copyWith(
                  timerKind: TimerKind.startIn, maxTimerAhead: const Duration(hours: 6)),
              startUtc: DateTime.utc(2027, 6, 16, 11)),
        ]);
    expect(eveningOutOfReach(s, plan, day), isFalse);
    expect(eveningOutOfReach(_roof(), plan, day), isTrue);
  });

  testWidgets('Arabic: the week is read with the Arabic comma', (t) async {
    tall(t);
    final h = t.ensureSemantics();
    useLanguage(AppLanguage.ar);
    await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 7)), () async {
      await _today(t, _roof(), 1.0);
      final labels = t.semantics
          .simulatedAccessibilityTraversal()
          .map((n) => n.getSemanticsData().label)
          .where((l) => l.contains(S.weekdagLang(DateTime.wednesday)))
          .where((l) => l.startsWith(S.morgen))
          .toList();
      expect(labels, isNotEmpty);
      for (final l in labels) {
        expect(l, startsWith('${S.morgen}، '));
        expect(l, isNot(contains(', ')));
      }
    });
    useLanguage(AppLanguage.nl);
    h.dispose();
  });

  testWidgets('Japanese: sentences joined by the app hold no Latin full stop '
      'or space', (t) async {
    tall(t);
    final h = t.ensureSemantics();
    useLanguage(AppLanguage.ja);
    await t.pumpWidget(scroll(TimerQuestionCard(
        settings: _roof()..timersConfirmed = false, onChanged: () {})));
    await t.pump();
    final choice = t.getSemantics(_key('timer_wasmachine_readyIn')).label;
    expect(choice, contains('。${S.timerKlaarOverUitleg}'));
    await withClock(Clock.fixed(DateTime.utc(2027, 6, 15, 7)), () async {
      await _today(t, _roof(), 1.0);
      final heads = t.semantics
          .simulatedAccessibilityTraversal()
          .map((n) => n.getSemanticsData().label)
          .where((l) => l.startsWith('${S.applianceName('wasmachine')}：'))
          .where((l) => l.contains('。'))
          .toList();
      expect(heads, isNotEmpty);
      for (final l in heads) {
        expect(l, isNot(contains('。 ')));
      }
    });
    useLanguage(AppLanguage.nl);
    h.dispose();
  });

  testWidgets('a grey day: the last minutes of its best hours are not named',
      (t) async {
    tall(t);
    final must = S.moetHetVandaag('', isToday: true).split('?').first;
    var said = false;
    // A quarter of an hour at a time, to the end of the hours it names.
    for (var min = 9 * 60; min < 16 * 60; min += 15) {
      await withClock(
          Clock.fixed(DateTime.utc(2027, 1, 12, min ~/ 60, min % 60)),
          () async {
        await _today(t, _roof(), 0.1, next: 1);
        final line = _texts(t)
            .split('\n')
            .where((l) => l.startsWith('$must?'))
            .firstOrNull;
        if (line == null) return;
        said = true;
        final at = [
          for (final m in RegExp(r'(\d\d):(\d\d)').allMatches(line))
            int.parse(m[1]!) * 60 + int.parse(m[2]!)
        ];
        expect(at[1] - at[0], greaterThanOrEqualTo(45), reason: line);
      });
    }
    expect(said, isTrue);
  });

  testWidgets('the number of panels: its hint stays clear of the buttons',
      (t) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(Scaffold(
        body: ValueStepper(
            text: '10',
            hint: List.filled(30, 'mm').join(' '),
            minusTip: 'a',
            plusTip: 'b',
            onMinus: () {},
            onPlus: () {}))));
    final hint = t.getRect(find.textContaining('mm mm'));
    final buttons = find.byType(IconButton);
    expect(hint.left - t.getRect(buttons.first).right,
        greaterThanOrEqualTo(8));
    expect(t.getRect(buttons.last).left - hint.right,
        greaterThanOrEqualTo(8));
  });
}
