// "Waarom dit moment?" and "Zo rekenen we" (7 November 2026,
// internal notes §0b): every explanation reads out the
// app's own figures for that day, so a sum in the sheet always gives the
// amount on the card; the texts exist in every language; the sheet is
// reachable for a screen reader and stays left to right for a sum.
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/contract_check.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/core/why.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/why_sheet.dart';

const a = 'QQa', b = 'QQb', c = 'QQc', d = 'QQd';

/// (name, text, what it must contain) for every new text.
List<(String, String, List<String>)> _cases(Strings s) => [
      ('waarom', s.waarom, []),
      ('waaromMoment', s.waaromMoment, []),
      ('waaromVan', s.waaromVan(a), [a]),
      ('zoRekenenWe', s.zoRekenenWe, []),
      ('bronnenKop', s.bronnenKop, []),
      ('alleBronnen', s.alleBronnen, []),
      ('waaromGewoon', s.waaromGewoon(c, 37, a, b), [c, '37', a, b]),
      ('regelBesteStart', s.regelBesteStart, []),
      ('regelNaWas', s.regelNaWas, []),
      ('regelNaVenster', s.regelNaVenster(37, 61), ['37', '61']),
      ('regelNaElkaar', s.regelNaElkaar, []),
      ('regelTimerPast', s.regelTimerPast(a), [a]),
      ('regelTimerVanaf', s.regelTimerVanaf(a, b), [a, b]),
      ('regelThuis ja', s.regelThuis(thuis: true), []),
      ('regelThuis nee', s.regelThuis(thuis: false), []),
      ('regelThuiskomst', s.regelThuiskomst(a), [a]),
      ('regelOffGrid', s.regelOffGrid, []),
      ('waaromSchatting', s.waaromSchatting(a), [a]),
      ('waaromTeWeinig', s.waaromTeWeinig(a, b), [a, b]),
      ('waaromBewaar', s.waaromBewaar(a, b, c, d, isToday: true), [a, b, c, d]),
      ('waaromBewaar morgen', s.waaromBewaar(a, b, c, d, isToday: false),
          [a, b, c, d]),
      ('somEigenTarief', s.somEigenTarief(a, b, c), [a, b, c]),
      ('somSchatting', s.somSchatting(a, b), [a, b]),
      ('bronSchatting', s.bronSchatting, ['2026']),
      ('somNietGeteld', s.somNietGeteld, []),
      ('somAlleenGemarkeerd', s.somAlleenGemarkeerd(a, b), [a, b]),
      ('somBeurten 1', s.somBeurten(1, a), [a]),
      ('somBeurten 7', s.somBeurten(7, a), ['7', a]),
      ('somGewoonMoment', s.somGewoonMoment(a, b, c), [a, b, c]),
      ('somGewoonte', s.somGewoonte(a, b), [a, b]),
      ('somOpMoment', s.somOpMoment(a, b), [a, b]),
      ('somPrijzenEigen', s.somPrijzenEigen, []),
      ('somPrijzenVast', s.somPrijzenVast(a), [a]),
      ('beursBeurt', s.beursBeurt(a, b, c, d), [a, b, c, d]),
      ('beursZonder net', s.beursZonder(net: true), []),
      ('beursZonder', s.beursZonder(net: false), []),
      ('regelWakker', s.regelWakker(a, b), [a, b]),
      ('regelGoedkoopst', s.regelGoedkoopst, []),
      ('somGoedkoopBeurt', s.somGoedkoopBeurt, ['kWh']),
      ('somTip', s.somTip, ['kWh']),
      ('somMetUren', s.somMetUren(a), [a]),
      ('somMetEenPrijs', s.somMetEenPrijs(a), [a]),
      ('somOpZon', s.somOpZon(a), [a]),
      ('somGoedkoopTips', s.somGoedkoopTips(a), [a]),
      ('ogSom', s.ogSom(a, b, c), [a, b, c]),
      ('ogSomBatterij', s.ogSomBatterij(a, b), [a, b]),
      ('ogSomKrap', s.ogSomKrap(a), [a]),
    ];

/// A clear day on [day]: hourly steps, the roof's AC power a bell from
/// 08:00 to 17:00 with [peakKw] at noon.
(List<WeatherStep>, List<double>) _sunnyDay(DateTime day,
    {double peakKw = 3}) {
  final steps = <WeatherStep>[];
  final ac = <double>[];
  for (var h = 0; h < 24; h++) {
    steps.add(WeatherStep(
        startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
        duration: const Duration(hours: 1),
        ghi: 0,
        dni: 0,
        dhi: 0,
        temperatureC: 15,
        windMs: 2));
    final x = (h + 0.5 - 8) / 9;
    ac.add(x <= 0 || x >= 1 ? 0 : peakKw * sin(pi * x));
  }
  return (steps, ac);
}

Widget _app(Widget home, {double textScale = 1}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!),
      home: home,
    );

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 10; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// A Tuesday, 09:40 on the town's clock.
final _nov3 = DateTime(2026, 11, 3);

Future<T> _at<T>(Future<T> Function() body,
    {int hour = 9, int minute = 40}) {
  // Berlin's clock (the roof of [_berlin]), whatever the phone's zone.
  usePlaceZone('Europe/Berlin');
  addTearDown(() => usePlaceZone(null));
  return withClock(
      Clock.fixed(placeToUtc(
          DateTime(_nov3.year, _nov3.month, _nov3.day, hour, minute))),
      body);
}

Settings _berlin({int panels = 12}) => Settings(
    country: Country.de,
    placeName: 'Berlin',
    lat: 52.52,
    lon: 13.40,
    panels: panels,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timersConfirmed: true);

Future<void> _today(WidgetTester t, Settings s,
    {List<double> clouds = const [1.0, 0.6], double textScale = 1}) async {
  t.view.physicalSize = const Size(1080, 6000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(
      TodayScreen(
        key: UniqueKey(),
        settings: s,
        weather: FakeWeatherSource(
            firstDayUtc: DateTime.utc(_nov3.year, _nov3.month, _nov3.day),
            cloudFactorPerDay: clouds),
      ),
      textScale: textScale));
  await _settle(t);
}

/// The texts of the open sheet.
List<String> _sheetTexts(WidgetTester t) => [
      for (final e in find
          .descendant(
              of: find.byKey(const ValueKey('waarom_blad')),
              matching: find.byType(Text))
          .evaluate())
        (e.widget as Text).data ?? '',
    ];

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('texts', () {
    test('every language fills in every new text', () {
      for (final lang in AppLanguage.values) {
        final s = Strings.of(lang);
        for (final (name, text, must) in _cases(s)) {
          expect(text.trim(), isNotEmpty, reason: '${lang.name} $name');
          for (final m in must) {
            // Hebrew writes the unit in its own letters in running text.
            final unit = lang == AppLanguage.he && m == 'kWh';
            expect(text, unit ? anyOf(contains(m), contains('קוט״ש')) : contains(m),
                reason: '${lang.name} $name: $m');
          }
          // No Dutch left in another language.
          if (lang != AppLanguage.nl && name != 'somPrijzenEigen') {
            expect(text, isNot(Strings.of(AppLanguage.nl)._(name, s)),
                reason: '${lang.name} $name');
          }
        }
      }
    });

    test('a sum stays left to right: no direction marks inside', () {
      expect(plainLtr('\u2066€0,31\u2069 − \u200F0,12'), '€0,31 − 0,12');
    });
  });

  group('the facts are the plan\'s own', () {
    test('sun run: own sun minus an ordinary moment is what counts', () {
      final day = DateTime(2026, 6, 3);
      final (steps, ac) = _sunnyDay(day);
      final plan = buildDayPlan(
          steps: steps,
          acKw: ac,
          appliances: const [Appliance.washer, Appliance.dishwasher],
          someoneHome: true);
      expect(plan.runs, isNotEmpty);
      var sum = 0.0;
      for (final r in plan.runs) {
        final f = sunRunFacts(plan, r.appliance.id)!;
        expect(f.runKwh, planRunKwh(r.appliance));
        expect(f.sunKwh, inInclusiveRange(0, f.runKwh + 1e-9));
        expect(f.savedKwh, closeTo(max(0.0, f.sunKwh - f.ordinaryKwh), 1e-9));
        expect(f.sunPct, inInclusiveRange(0, 100));
        sum += f.savedKwh;
      }
      expect(sum, closeTo(plan.gainKwh, 1e-9));
      expect(sunRunFacts(plan, 'wasdroger'), isNull);
    });

    test('too little sun keeps what the window would have gained', () {
      final day = DateTime(2026, 11, 3);
      DayPlan plan(double peak) {
        final (steps, ac) = _sunnyDay(day, peakKw: peak);
        return buildDayPlan(
            steps: steps,
            acKw: ac,
            appliances: const [Appliance.washer],
            someoneHome: true,
            honest: true,
            capacityKw: 0.8);
      }

      final low = plan(0.35);
      expect(low.tooLittleSun, isTrue);
      expect(low.tooLittleKwh, isNotNull);
      expect(low.tooLittleKwh!, lessThan(kTooLittleSunKwh));
      final good = plan(1.0);
      expect(good.tooLittleSun, isFalse);
      expect(good.tooLittleKwh, isNull);
    });

    test('fixed hours: kWh × (ordinary − at the moment) = the saving', () {
      const t = TariffSchedule(
          blocks: [HourBlock(23 * 60, 7 * 60)],
          ownPrices: {Band.offPeak: 0.20, Band.peak: 0.32},
          currency: 'EUR');
      final start = placeToUtc(DateTime(2026, 11, 3, 23));
      final f = priceRunFacts(t, 'wasmachine', start, 0.65,
          length: const Duration(hours: 2))!;
      expect(f.normal, closeTo(0.32, 1e-9));
      expect(f.at, closeTo(0.20, 1e-9));
      expect(f.saved, closeTo(0.65 * 0.12, 1e-9));
      expect(
          f.saved,
          runSaving(t, start, 0.65,
              applianceId: 'wasmachine', length: const Duration(hours: 2)));
    });

    test('hourly prices: the run\'s hours against 07:00–22:00', () {
      final day = DateTime(2026, 11, 3);
      final hours = [
        for (var h = 0; h < 24; h++)
          PriceHour(
              startUtc: placeToUtc(DateTime(2026, 11, 3, h)),
              endUtc: placeToUtc(DateTime(2026, 11, 3, h + 1)),
              mean: h < 6 ? 50 : 100,
              rank: h < 6 ? PriceRank.cheap : PriceRank.normal),
      ];
      final f = hourlyRunFacts(hours, placeToUtc(DateTime(2026, 11, 3, 2)),
          placeToUtc(DateTime(2026, 11, 3, 4)), day)!;
      expect(f.atEurKwh, closeTo(0.05, 1e-9));
      expect(f.normalEurKwh, closeTo(0.10, 1e-9));
      expect(f.withGrid, isFalse);
    });

    test('the month counts only the saved kWh', () {
      final m = monthTally(
          ['2026-10-02|wasmachine', '2026-10-05|vaatwasser'],
          ['2026-10-02|wasmachine', '2026-10-05|vaatwasser'],
          2026,
          10,
          (id) => id == 'wasmachine' ? 0.65 : 0.9,
          savedOf: (e) => e.endsWith('wasmachine') ? 0.2 : 0.3);
      expect(m.kwh, closeTo(1.55, 1e-9));
      expect(m.saved, closeTo(0.5, 1e-9));
    });

    test('contract check keeps the kWh behind its two sums', () {
      final s = Settings(
          country: Country.nl,
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          hasPanels: false,
          contract: const Contract(
              kind: ContractKind.timeOfUse,
              blocks: [HourBlock(23 * 60, 7 * 60)],
              prices: {Band.offPeak: 0.20, Band.peak: 0.32},
              price: 0.28,
              currency: 'EUR'));
      final log = ShiftLog([
        for (final day in [3, 5, 7])
          ShiftEntry('2026-10-${day.toString().padLeft(2, '0')}',
              'wasmachine', 0.65,
              startUtc: placeToUtc(DateTime(2026, 10, day, 23))),
      ]);
      final c = contractCheck(s, log, DateTime(2026, 11, 3))!;
      expect(c.kwh, closeTo(3 * 0.65, 1e-9));
      expect(c.singlePrice, 0.28);
      expect(c.single, closeTo(c.kwh * 0.28, 1e-9));
    });
  });

  group('Today', () {
    testWidgets('"Waarom?" under a run: the own sun, the rules, the sources',
        (t) async {
      await _at(() async {
        await _today(t, _berlin());
        final why = find.byKey(const ValueKey('waarom_wasmachine'));
        expect(why, findsOneWidget);
        // A screen reader hears which appliance.
        expect(find.bySemanticsLabel(S.waaromVan(S.applianceName('wasmachine'))),
            findsOneWidget);
        await t.ensureVisible(why);
        await t.tap(why);
        await t.pumpAndSettle();
        final texts = _sheetTexts(t);
        expect(texts.first, S.waaromMoment);
        expect(texts.any((x) => x.contains('kWh')), isTrue);
        expect(texts, contains(S.regelThuis(thuis: true)));
        expect(texts, contains(S.weerdata));
        expect(texts.any((x) => x.startsWith(S.waaromSchatting('').split(' ').first)),
            isTrue);
        // The way to every source.
        await t.ensureVisible(find.byKey(const ValueKey('alle_bronnen')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('alle_bronnen')));
        await t.pumpAndSettle();
        expect(find.byType(PrivacyScreen), findsOneWidget);
      });
      expect(t.takeException(), isNull);
    });

    testWidgets('"Zo rekenen we": the sum gives the amount on the card',
        (t) async {
      // a25fix1 (appliances-1): before the washer's planned start (at
      // 09:40 it is late and says "zet hem nu aan": less sun, a sum too
      // small to show money).
      await _at(hour: 7, minute: 30, () async {
        await _today(t, _berlin());
        // Kernflow A3: the plan's figure and its sum are in the run's
        // "Waarom?", off the plan's foot.
        await t.ensureVisible(find.byKey(const ValueKey('waarom_wasmachine')));
        await t.tap(find.byKey(const ValueKey('waarom_wasmachine')));
        await t.pumpAndSettle();
        final card =
            t.widget<Text>(find.byKey(const ValueKey('plan_kwh'))).data!;
        final texts = _sheetTexts(t);
        // The plan's sum is the last one (each run's own comes before).
        final sum = texts.lastWhere((x) => x.contains(' × '));
        final amount = sum.split(' = ').last;
        expect(card, endsWith(amount), reason: '$card / $sum');
        // Which price: the country's estimate, with its source.
        expect(texts.any((x) => x.contains(S.bronSchatting)), isTrue);
        expect(texts, contains(S.zonVergelijk));
        expect(texts, contains(S.somNietGeteld));
      });
      expect(t.takeException(), isNull);
    });

    testWidgets('the sheet works with the largest text', (t) async {
      await _at(() async {
        await _today(t, _berlin(), textScale: 2);
        final why = find.byKey(const ValueKey('waarom_wasmachine'));
        await t.ensureVisible(why);
        await t.tap(why);
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('waarom_blad')), findsOneWidget);
      });
      expect(t.takeException(), isNull);
    });

    testWidgets('no panels, cheap night: the price then and the sum',
        (t) async {
      await _at(() async {
        await _today(
            t,
            Settings(
                country: Country.nl,
                placeName: 'Utrecht',
                lat: 52.1,
                lon: 5.1,
                hasPanels: false,
                timerMaxAheadHours: 24,
                timersConfirmed: true,
                applianceIds: {'wasmachine'},
                contract: const Contract(
                    kind: ContractKind.timeOfUse,
                    blocks: [HourBlock(23 * 60, 7 * 60)],
                    // r5-b (review 5, §5.2): enough of a gap that the
                    // amount is not trivial (below € 0,10 the kWh show).
                    prices: {Band.offPeak: 0.10, Band.peak: 0.32},
                    currency: 'EUR')));
        final why = find.byKey(const ValueKey('waarom_goedkoop_wasmachine'));
        expect(why, findsOneWidget);
        await t.ensureVisible(why);
        await t.tap(why);
        await t.pumpAndSettle();
        var texts = _sheetTexts(t);
        expect(texts.any((x) => x.contains('(€\u00A00,32 − €\u00A00,10)')), isTrue,
            reason: '$texts');
        expect(texts, contains(S.somPrijzenEigen));
        Navigator.of(t.element(find.byKey(const ValueKey('waarom_blad'))))
            .pop();
        await t.pumpAndSettle();
        final card =
            t.widget<Text>(find.byKey(const ValueKey('tarief_figuur'))).data!;
        await t.tap(find.byKey(const ValueKey('som_tarief')));
        await t.pumpAndSettle();
        texts = _sheetTexts(t);
        expect(texts, contains(card));
        expect(texts.any((x) => x.contains(' × (')), isTrue);
      });
      expect(t.takeException(), isNull);
    });

    testWidgets('a balcony set with too little sun: the threshold, after a tap',
        (t) async {
      await _at(() async {
        await _today(
            t,
            _berlin(panels: 2)
              ..country = Country.nl
              ..placeName = 'Utrecht'
              ..lat = 52.1
              ..lon = 5.1
              ..plugInSolar = true
              ..applianceIds = {'wasmachine'},
            clouds: const [0.7, 0.7]);
        expect(find.byKey(const ValueKey('te_weinig_zon')), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('waarom_grijs')));
        await t.pumpAndSettle();
        expect(_sheetTexts(t).any((x) => x.contains(S.decimal(0.05, digits: 2))),
            isTrue);
      });
      expect(t.takeException(), isNull);
    });

    testWidgets('right to left: the sheet opens without errors (ar)',
        (t) async {
      useLanguage(AppLanguage.ar);
      // a25fix1 (appliances-1): as above, before the washer's start.
      await _at(hour: 7, minute: 30, () async {
        await _today(t, _berlin());
        await t.ensureVisible(find.byKey(const ValueKey('waarom_wasmachine')));
        await t.tap(find.byKey(const ValueKey('waarom_wasmachine')));
        await t.pumpAndSettle();
        final sum = _sheetTexts(t).firstWhere((x) => x.contains(' × '));
        expect(sum, plainLtr(sum));
      });
      expect(t.takeException(), isNull);
    });
  });
}

extension on Strings {
  /// The Dutch text of the case [name], for "no Dutch left".
  String _(String name, Strings other) =>
      _cases(this).firstWhere((x) => x.$1 == name).$2;
}
