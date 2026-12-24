// Clarity round of 27 October 2026 (Today): start and ready times that add
// up, a timer row that does not lead with a clock time, "Timer gezet",
// one sun-coloured chip, the purchase card and the net-metering line.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_sentence.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/billing/shop.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/run_view.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/paywall.dart';
import 'package:sunmoment/ui/today.dart';
import 'helpers_clock.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _open(WidgetTester t, Settings s) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  final now = roofToday(s.tzName);
  await t.pumpWidget(MaterialApp(
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('nl')],
    locale: const Locale('nl'),
    home: TodayScreen(
      key: UniqueKey(),
      settings: s,
      weather: FakeWeatherSource(
          firstDayUtc: DateTime.utc(now.year, now.month, now.day),
          cloudFactorPerDay: const [1.0, 1.0]),
    ),
  ));
  await _settle(t);
}

class _PricedShop implements Shop {
  @override
  Future<String?> price() async => '€ 2,99';
  @override
  Future<StorePrice?> priceInfo() async =>
      const StorePrice('€ 2,99', 2.99, 'EUR');
  @override
  Future<bool> buy() async => true;
  @override
  Future<bool?> restore() async => false;
  @override
  Stream<ShopEvent> get changes => const Stream.empty();
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    usePlaceZone('Europe/Amsterdam');
  });
  tearDown(() => usePlaceZone(null));

  group('start and ready add up (run_view)', () {
    // A dishwasher of 150 minutes with a "ready in" timer in whole hours.
    const dishes = Appliance(
      id: 'vaatwasser',
      peakKw: 2,
      programDuration: Duration(minutes: 150),
      peakDuration: Duration(minutes: 23),
      timerKind: TimerKind.readyIn,
      timerStep: Duration(hours: 1),
    );
    const startIn = Appliance(
      id: 'wasmachine',
      peakKw: 2,
      programDuration: Duration(minutes: 112),
      peakDuration: Duration(minutes: 12),
      timerKind: TimerKind.startIn,
      timerStep: Duration(hours: 1),
    );
    const noTimer = Appliance(
      id: 'wasdroger',
      peakKw: 2,
      programDuration: Duration(minutes: 120),
      peakDuration: Duration(minutes: 60),
      timerKind: TimerKind.none,
    );
    // 10 April 2027, CEST. Planned start 10:30 local, now 09:40.
    final now = DateTime.utc(2027, 4, 10, 7, 40);
    DayPlan planOf(Appliance a) => DayPlan(
          verdict: DayVerdict.zonnig,
          windowStartUtc: DateTime.utc(2027, 4, 10, 7),
          windowEndUtc: DateTime.utc(2027, 4, 10, 14),
          maxSurplusKw: 3,
          runs: [
            PlannedRun(appliance: a, startUtc: DateTime.utc(2027, 4, 10, 8, 30))
          ],
        );

    test('ready in: ready 13:40, so it starts at 11:10 (not 10:30)', () {
      final v = runViews(planOf(dishes), now).single;
      expect(S.uren(v.instr.delay!), '4\u00A0uur');
      expect(clockAt(v.readyUtc), '13:40');
      expect(clockAt(v.shownStartUtc), '11:10');
      expect(v.readyUtc.difference(v.shownStartUtc), dishes.programDuration);
    });

    test('start in: the start is now plus the delay', () {
      final v = runViews(planOf(startIn), now).single;
      // 10:30 is 50 minutes away: the timer rounds up to 1 hour.
      expect(clockAt(v.shownStartUtc), '10:40');
      expect(v.shownStartUtc, now.add(v.instr.delay!));
      // The morning message names the same start.
      expect(buildMorningMessage(planOf(startIn), now)!.body,
          contains('Hij start zelf rond 10:40.'));
    });

    test('no timer: the planned clock time stays', () {
      final v = runViews(planOf(noTimer), now).single;
      expect(clockAt(v.shownStartUtc), '10:30');
    });
  });

  group('Today', () {
    // Pinned in the morning: both runs are still ahead.
    testWidgets('a timer row: what to set now, then when it starts by itself',
        (t) => atRoofTime(8, 0, () async {
      await _open(
          t,
          Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              applianceIds: {'wasmachine', 'vaatwasser'}));
      // The day's card leads with the act, in the morning message's words
      // (review 4, item 7): "Wasmachine: Zet de timer op …".
      expect(
          find.textContaining(
              '${S.applianceName('wasmachine')}: ${smallAfterColon(S.zetTimerOp('\u0000').split('\u0000').first)}'),
          findsOneWidget);
      // The body says it starts by itself, with start and end.
      final head = S.startZelfRond('\u0000').split('\u0000').first;
      // Review 7, fix 4: the first row repeats nothing of the headline
      // (name + button only); the second row keeps its start line.
      expect(find.textContaining(head), findsOneWidget);
      expect(find.byKey(const ValueKey('rij_een_wasmachine')), findsNothing);
      expect(find.text(S.timerGezet), findsNWidgets(2));
      // The bold line says "nu" already: no chip for it (28 October).
      expect(find.text(S.statusTimerNu), findsNothing);
      expect(find.text(S.planVoor(isToday: true)), findsOneWidget);
      // No clock time leads a timer row (a time like "09:50" alone).
      final planCard = find.ancestor(
          of: find.text(S.timerGezet).first, matching: find.byType(Card));
      expect(
          find.descendant(
              of: planCard,
              matching: find.byWidgetPredicate((w) =>
                  w is Text &&
                  w.data != null &&
                  RegExp(r'^\d\d:\d\d$').hasMatch(w.data!))),
          findsNothing);
    }));

    testWidgets('without a timer: the start time leads, "Aangezet"',
        (t) => atRoofTime(8, 0, () async {
      await _open(
          t,
          Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              washerTimerKind: TimerKind.none,
              applianceIds: {'wasmachine'}));
      // Review 7, fix 11: before its start a run without a timer has
      // "Herinner me om …"; "Aangezet" from the start on.
      final remind =
          find.textContaining(S.herinnerMeOm('\u0000').split('\u0000').first);
      expect(remind, findsOneWidget);
      expect(find.text(S.gedaan), findsNothing);
      expect(find.text(S.timerGezet), findsNothing);
      final planCard = find.ancestor(
          of: remind.first, matching: find.byType(Card));
      expect(
          find.descendant(
              of: planCard,
              matching: find.byWidgetPredicate((w) =>
                  w is Text &&
                  w.data != null &&
                  RegExp(r'^\d\d:\d\d$').hasMatch(w.data!))),
          findsOneWidget);
    }));

    // Kernflow round A, A3: the end of net metering is no line on Today
    // every day any more; it is one message in the one box in its last
    // thirty days (test/kernflow_a_test.dart).
    testWidgets('net metering: no line on Today months ahead',
        (t) => withClock(Clock.fixed(placeToUtc(DateTime(2026, 11, 13, 8))),
                () async {
      await _open(
          t,
          Settings(
              placeName: 'Utrecht',
              lat: 52.1,
              lon: 5.1,
              applianceIds: {'wasmachine'}));
      expect(find.text(S.salderingStraks(DateTime(2027, 1, 1))), findsNothing);
      expect(find.byKey(const ValueKey('saldering_link')), findsNothing);
    }));
  });

  test('net metering line in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      expect(s.koopPunten, hasLength(5));
    }
  });

  testWidgets('the purchase card: what stays free, what you get, the price',
      (t) async {
    final before = shop;
    shop = _PricedShop();
    addTearDown(() => shop = before);
    t.view.physicalSize = const Size(1080, 3000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      home: Scaffold(body: ListView(children: [PaywallCard(onUnlocked: () {})])),
    ));
    await t.pump();
    await t.pump();
    expect(find.text(S.koopGratis), findsOneWidget);
    for (final p in S.koopPunten) {
      expect(find.text(p), findsOneWidget);
    }
    // The price from the store, large; never a fixed amount in the app.
    expect(find.text('€ 2,99'), findsOneWidget);
    expect(find.text(S.koopKnop('€ 2,99')), findsOneWidget);
    expect(find.text(S.herstelKnop), findsOneWidget);
  });
}
