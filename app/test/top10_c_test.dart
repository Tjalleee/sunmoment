// Top 10 items 9 and 10 (brainstorm-2-2026-11.md §4.9, §4.10), the open
// ideas of ux-review-3-2026-11.md and the integration risks of 7 November
// 2026: "Deze zin klopt niet" in the feedback, the month card as a
// picture, the morning pipeline one at a time, sums that never end in
// "€0,00" while they are more, the hourly prices back after off-grid,
// the clock style before the first app open and right after a change.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/single_flight.dart';
import 'package:sunmoment/core/sun_week.dart' show SunMonth;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/why.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/day_prices.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/feedback/feedback_screen.dart';
import 'package:sunmoment/feedback/screen_trail.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/clock_format.dart';
import 'package:sunmoment/ui/contract_fields.dart' show PanelAnswer;
import 'package:sunmoment/ui/icon_scale.dart';
import 'package:sunmoment/ui/month_share.dart';
import 'package:sunmoment/ui/settings_screen.dart' show applyPanelAnswer;
import 'package:sunmoment/ui/why_text.dart';
import 'helpers_icon.dart';

const a = 'QQa', b = 'QQb', c = 'QQc';

/// The weekday as the sentence uses it. The Lithuanian and Polish editor
/// passes (November 2026) decline it after "from" ("Nuo pirmadienio",
/// "Od poniedziałku") and Polish says "w sobotę": correct grammar, so the
/// nominative of weekdagLang is no longer in those sentences.
String _dayIn(AppLanguage l, int weekday) =>
    const {
      AppLanguage.lt: {1: 'pirmadienio'},
      AppLanguage.pl: {1: 'poniedziałku', 6: 'w sobotę'},
    }[l]?[weekday] ??
    S.weekdagLang(weekday);

Widget _app(Widget home, {Locale locale = const Locale('nl')}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: locale,
      home: home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

const _october = SunMonth(
    year: 2026,
    month: 10,
    runs: 12,
    days: 9,
    kwh: 18.4,
    perAppliance: {'wasmachine': 8, 'vaatwasser': 4},
    together: false);

BudgetDay _day(DateTime day, double pv) => BudgetDay(
    day: day,
    pvKwh: pv,
    baseKwh: 1,
    loadKwh: 0,
    startKwh: 5,
    endKwh: 5,
    minKwh: 4,
    spillKwh: 0,
    shortKwh: 0,
    spareKwh: 1,
    tight: false);

void main() {
  setUp(_freshPrefs);
  tearDown(() {
    useLanguage(AppLanguage.nl);
    useClockStyle(const ClockStyle.h24());
  });

  group('new texts in every language', () {
    for (final l in AppLanguage.values) {
      test(l.name, () {
        useLanguage(l);
        final texts = <String, (String, List<String>)>{
          'feedbackZin': (S.feedbackZin, []),
          'feedbackZinUitleg': (S.feedbackZinUitleg, []),
          'feedbackZinSjabloon': (S.feedbackZinSjabloon, []),
          'feedbackSoort zin': (S.feedbackSoort(FeedbackKind.zin), []),
          'maandDelenTip': (S.maandDelenTip, []),
          'deelPlaatjeUitleg': (S.deelPlaatjeUitleg, []),
          'deelOpPlay': (S.deelOpPlay, ['Google Play']),
          'deelInAppStore': (S.deelInAppStore, ['App Store']),
          'weerdataKortZonder': (S.weerdataKortZonder, ['DWD', 'CC BY 4.0']),
          'ogKrapVanaf': (S.ogKrapVanaf(1), [_dayIn(l, 1)]),
          'ogWachtNietDag': (
            S.ogWachtNietDag(1, 6),
            [_dayIn(l, 1), _dayIn(l, 6)]
          ),
          'somNietGoedkoper': (S.somNietGoedkoper(a, b), [a, b]),
          'waaromGewoon': (S.waaromGewoon(c, 37, a, b), [c, '37', a, b]),
          'welkomUitleg': (S.welkomUitleg, []),
        };
        texts.forEach((name, v) {
          expect(v.$1.trim(), isNotEmpty, reason: name);
          for (final part in v.$2) {
            expect(v.$1, contains(part), reason: '$name: $part');
          }
        });
        // Not on an iPhone: the App Store text never names Google Play.
        expect(S.deelInAppStore, isNot(contains('Google')));
        // Without panels nothing is turned into solar power.
        expect(S.weerdataKortZonder, isNot(contains('SunMoment')));
      });
    }

    test('English says electricity, not power price', () {
      useLanguage(AppLanguage.en);
      expect(S.tariefTitel.toLowerCase(), isNot(contains('power price')));
      for (final t in [S.tariefUitnodiging, S.tariefInvullen]) {
        expect(t, contains('electricity'));
      }
    });

    test('the welcome no longer says only the town is asked', () {
      useLanguage(AppLanguage.nl);
      expect(S.welkomUitleg, isNot(contains('alleen je woonplaats')));
      // r5-b (review 5, §5.6): the day and the timer first.
      // Review 6, §2.8 (R3-D): a small line of its own under it.
      expect(S.welkomKlein, contains('Geen account'));
      expect(S.welkomUitleg, contains('timer'));
    });
  });

  group('"Deze zin klopt niet"', () {
    testWidgets('fills in the questions, the language and the screens',
        (t) async {
      await t.pumpWidget(_app(const FeedbackScreen(
          initialKind: FeedbackKind.zin,
          screens: ['TodayScreen', 'WhySheet', 'SettingsScreen'])));
      await t.pump();
      expect(find.text(S.feedbackZinUitleg), findsOneWidget);
      final field = t.widget<TextField>(find.byType(TextField));
      expect(field.controller!.text, S.feedbackZinSjabloon);
      final context = t.widget<SelectableText>(
          find.byKey(const ValueKey('zin_context')));
      expect(context.data, contains('language: nl'));
      expect(context.data,
          contains('screens: TodayScreen > WhySheet > SettingsScreen'));
      // The diagnostics block has a time limit (diagnosticsTimeout): let it
      // run out so no timer is left at the end.
      await t.pump(diagnosticsTimeout);
    });

    testWidgets('another kind takes the empty questions away, never text',
        (t) async {
      await t.pumpWidget(_app(const FeedbackScreen()));
      await t.pump();
      expect(find.text(S.feedbackZinUitleg), findsNothing);
      await t.tap(find.text(S.feedbackSoort(FeedbackKind.zin)));
      await t.pump();
      TextField field() => t.widget<TextField>(find.byType(TextField));
      expect(field().controller!.text, S.feedbackZinSjabloon);
      await t.tap(find.text(S.feedbackSoort(FeedbackKind.idee)));
      await t.pump();
      // R3-I (review 6, round 3): an idea has its own empty questions.
      expect(field().controller!.text, S.feedbackIdeeSjabloon);
      await t.tap(find.text(S.feedbackSoort(FeedbackKind.fout)));
      await t.pump();
      expect(field().controller!.text, isEmpty);
      await t.enterText(find.byType(TextField), 'Mijn idee');
      await t.tap(find.text(S.feedbackSoort(FeedbackKind.zin)));
      await t.pump();
      expect(field().controller!.text, 'Mijn idee');
      // The diagnostics block has a time limit (diagnosticsTimeout): let it
      // run out so no timer is left at the end.
      await t.pump(diagnosticsTimeout);
    });

    testWidgets('the trail names the screens opened, newest last',
        (t) async {
      final trail = ScreenTrail();
      final nav = GlobalKey<NavigatorState>();
      await t.pumpWidget(MaterialApp(
          navigatorKey: nav,
          navigatorObservers: [trail],
          home: const SizedBox()));
      nav.currentState!.push(MaterialPageRoute<void>(
          builder: (_) => const FeedbackScreen()));
      await t.pumpAndSettle();
      nav.currentState!.pop();
      await t.pumpAndSettle();
      unawaited(showModalBottomSheet<void>(
          context: nav.currentContext!, builder: (_) => const Text('sheet')));
      await t.pumpAndSettle();
      expect(trail.recent(except: 'FeedbackScreen'), ['SizedBox', 'Text']);
      expect(trail.recent().contains('FeedbackScreen'), isTrue);
      for (var i = 0; i < 10; i++) {
        trail.note('S$i');
      }
      expect(trail.recent().length, trail.keep);
      // The diagnostics block has a time limit (diagnosticsTimeout): let it
      // run out so no timer is left at the end.
      await t.pump(diagnosticsTimeout);
    });
  });

  group('the month as a picture', () {
    testWidgets('runs and kWh; no place; the store per platform', (t) async {
      final s = Settings(placeName: 'Zeewolde', lat: 52.3, lon: 5.5);
      for (final p in [TargetPlatform.android, TargetPlatform.iOS]) {
        await t.pumpWidget(
            _app(Center(child: MonthShareCard(month: _october, platform: p))));
        expect(find.text(S.maandTitel(10)), findsOneWidget);
        expect(find.text(S.maandBeurten(12, 9, samen: false)), findsOneWidget);
        expect(find.text(S.maandKwh(18)), findsOneWidget);
        expect(find.textContaining(s.placeName), findsNothing);
        expect(find.textContaining('€'), findsNothing);
        expect(t.takeException(), isNull);
      }
      expect(find.text(S.deelInAppStore), findsOneWidget);
      // The text with it: the Play link on Android only.
      final android = monthShareText(_october, TargetPlatform.android);
      expect(android, contains(playStoreUrl));
      final ios = monthShareText(_october, TargetPlatform.iOS);
      expect(ios, isNot(contains('Google')));
      expect(ios, isNot(contains('play.google.com')));
      expect(ios, contains(S.deelInAppStore));
    });

    testWidgets('the card has a share button that shows the picture first',
        (t) async {
      await t.pumpWidget(_app(Builder(
          builder: (context) => TextButton(
              onPressed: () => shareMonth(context, _october),
              child: const Text('go')))));
      await t.tap(find.text('go'));
      await t.pumpAndSettle();
      expect(find.byType(MonthShareCard), findsOneWidget);
      expect(find.text(S.deelPlaatjeUitleg), findsOneWidget);
      await t.tap(find.text(S.annuleren));
      await t.pumpAndSettle();
      expect(find.byType(MonthShareCard), findsNothing);
    });
  });

  group('the morning pipeline one at a time', () {
    test('a call while it runs: one more run after it, shared', () async {
      final flight = SingleFlight();
      var running = 0, most = 0, runs = 0;
      final gates = <Completer<void>>[];
      Future<void> job() async {
        running++;
        runs++;
        most = running > most ? running : most;
        final g = Completer<void>();
        gates.add(g);
        await g.future;
        running--;
      }

      final first = flight.run(job);
      final second = flight.run(job);
      final third = flight.run(job);
      expect(flight.busy, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(runs, 1);
      gates[0].complete();
      await first;
      await Future<void>.delayed(Duration.zero);
      expect(runs, 2, reason: 'one more run for the calls meanwhile');
      expect(identical(second, third), isTrue);
      gates[1].complete();
      await second;
      expect(runs, 2);
      expect(most, 1, reason: 'never two side by side');
      expect(flight.busy, isFalse);
    });

    test('an error ends its run and does not block the next', () async {
      final flight = SingleFlight();
      await expectLater(
          flight.run(() async => throw StateError('x')), throwsStateError);
      var ran = false;
      await flight.run(() async => ran = true);
      expect(ran, isTrue);
    });
  });

  group('sums in "Waarom?"', () {
    test('a moment that is not cheaper is said in words, not "= €0,00"', () {
      const dearer = PriceRunFacts(kwh: 0.65, normal: 0.25, at: 0.30, saved: 0);
      final line = priceSumLine(dearer, 'EUR');
      expect(line.sum, isFalse);
      expect(line.text, contains(perKwhText('EUR', 0.30)));
      expect(line.text, isNot(contains('0,00')));
      const cheaper =
          PriceRunFacts(kwh: 0.65, normal: 0.31, at: 0.12, saved: 0.1235);
      final sum = priceSumLine(cheaper, 'EUR');
      expect(sum.sum, isTrue);
      expect(sum.text, endsWith(amountText('EUR', 0.1235)));
    });

    test('a small amount above zero keeps a digit', () {
      expect(amountText('EUR', 0.004), isNot(contains('0,00 ')));
      expect(amountText('EUR', 0.004), contains('0,004'));
      expect(amountText('EUR', 0.004), isNot(endsWith('0,00')));
      expect(amountText('EUR', 0), contains('0,00'));
      expect(amountText('EUR', 0.12), contains('0,12'));
    });

    test('"Bron:" is not repeated under the heading', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..contract =
            const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel');
      final t = scheduleFor(s.contract, s.tariffPlace, currency: 'EUR');
      expect(t?.preset, isNotNull);
      final sources = tariffSources(t!);
      expect(sources, contains(t.preset!.source));
      for (final src in sources) {
        expect(src, isNot(startsWith(S.bron(''))));
      }
    });
  });

  test('hourly prices come back after off-grid', () {
    priceFilesUrl = 'https://cdn.example';
    addTearDown(() => priceFilesUrl = '');
    // Hourly prices are offered in Germany and Denmark.
    final s = Settings(
        country: Country.de, placeName: 'Berlin', lat: 52.5, lon: 13.4)
      ..contract = const Contract(kind: ContractKind.dynamic);
    s.dynamicContract = offersDynamicPrices(s);
    expect(s.dynamicContract, isTrue);
    applyPanelAnswer(s, PanelAnswer.offGrid);
    expect(s.offGrid, isNotNull);
    expect(s.dynamicContract, isFalse);
    applyPanelAnswer(s, PanelAnswer.yes);
    expect(s.offGrid, isNull);
    expect(s.dynamicContract, isTrue);
    // Not on hourly prices before: stays off.
    s.contract = const Contract(kind: ContractKind.single);
    s.dynamicContract = false;
    applyPanelAnswer(s, PanelAnswer.offGrid);
    applyPanelAnswer(s, PanelAnswer.no);
    expect(s.dynamicContract, isFalse);
  });

  test('off-grid: "doe de was eerder" names a day, or says only the tight one',
      () {
    final d0 = DateTime(2026, 11, 9);
    DateTime d(int i) => DateTime(2026, 11, 9 + i);
    final outlook = OffGridOutlook(const OffGrid(),
        [_day(d0, 1), _day(d(1), 3), _day(d(2), 2), _day(d(3), 0.5)],
        nowKwh: 5, estimated: false);
    expect(sunnierDayBefore(outlook, d(3)), d(1));
    // Tight tomorrow: no day in between.
    expect(sunnierDayBefore(outlook, d(1)), isNull);
    // Days in between, but none sunnier than today.
    final grey = OffGridOutlook(const OffGrid(),
        [_day(d0, 4), _day(d(1), 3), _day(d(2), 0.5)],
        nowKwh: 5, estimated: false);
    expect(sunnierDayBefore(grey, d(2)), isNull);
  });

  group('the clock style', () {
    test('nothing kept yet: the language decides, in the background', () async {
      await loadClockStyle(locale: const Locale('en', 'US'));
      expect(clockStyle.twelve, isTrue);
      await loadClockStyle(locale: const Locale('nl'));
      expect(clockStyle.twelve, isFalse);
      await loadClockStyle();
      expect(clockStyle.twelve, isFalse);
    });

    test('a kept style wins over the language', () async {
      await keepClockStyle(const ClockStyle.h24());
      await loadClockStyle(locale: const Locale('en', 'US'));
      expect(clockStyle.twelve, isFalse);
    });

    testWidgets('a screen that does not depend on the setting follows it',
        (t) async {
      final always24 = ValueNotifier(false);
      await t.pumpWidget(ValueListenableBuilder<bool>(
        valueListenable: always24,
        builder: (context, v, _) => MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en', 'US')],
          locale: const Locale('en', 'US'),
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: v),
              child: ClockStyleScope(child: child!)),
          home: const _Clock(),
        ),
      ));
      expect(find.text(hhmm(DateTime(2026, 11, 9, 21, 30))), findsOneWidget);
      expect(find.textContaining('PM'), findsOneWidget);
      always24.value = true;
      await t.pump();
      expect(find.text('21:30'), findsOneWidget);
      // Kept for the background.
      await t.runAsync(() async {
        useClockStyle(const ClockStyle.h12(am: 'x', pm: 'y'));
        await loadClockStyle();
      });
      expect(clockStyle.twelve, isFalse);
    });
  });

  testWidgets('icons grow with large text, at most 1.5×', (t) async {
    for (final (scale, want) in [(1.0, 1.0), (1.3, 1.3), (2.0, 1.5)]) {
      late double got;
      await t.pumpWidget(MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Builder(builder: (context) {
            got = iconScaleOf(context);
            return const SizedBox();
          })));
      expect(got, closeTo(want, 1e-9));
    }
    await t.pumpWidget(_app(MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: TextScaledIcons(
            child: Scaffold(
                appBar: AppBar(actions: [
                  IconButton(
                      onPressed: () {}, icon: const Icon(Icons.settings))
                ]),
                body: IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.share_outlined)))))));
    expect(t.getSize(findIcon(Icons.settings)).width, 36);
    expect(t.getSize(findIcon(Icons.share_outlined)).width, 36);
  });

  test('"Waarom?" says the kWh of an ordinary moment', () {
    const f = SunRunFacts(
        runKwh: 0.65, sunKwh: 0.61, ordinaryKwh: 0.35, savedKwh: 0.26);
    final line = S.waaromGewoon(whyKwh(f.ordinaryKwh), f.ordinaryPct,
        hourText(7), hourText(22));
    expect(line, contains('0,35\u00A0kWh'));
    expect(line, contains('54%'));
  });
}

class _Clock extends StatelessWidget {
  const _Clock();
  @override
  Widget build(BuildContext context) =>
      Text(hhmm(DateTime(2026, 11, 9, 21, 30)), textDirection: TextDirection.ltr);
}
