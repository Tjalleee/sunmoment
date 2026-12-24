// Feed-in costs ("terugleverkosten", 7 November 2026): a third field in
// "Je stroomprijs" in the Netherlands. While it nets, a kWh used at home
// saves those costs; after netting it saves price − export + costs
// (internal notes §4.4).
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/earn_back.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart' show tariffFromFields;
import 'package:sunmoment/ui/why_text.dart';

/// The spec's example: €0,25 to buy, €0,06 back, €0,12 feed-in costs.
const _withCost =
    OwnTariff(price: 0.25, export: 0.06, exportCost: 0.12, currency: 'EUR');
const _noCost = OwnTariff(price: 0.25, export: 0.06, currency: 'EUR');

Settings _nl({OwnTariff? own}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    ownTariff: own);

Settings _de({OwnTariff? own}) => Settings(
    country: Country.de,
    placeName: 'Frankfurt am Main',
    lat: 50.1,
    lon: 8.7,
    ownTariff: own);

final _nov3 = DateTime(2026, 11, 3);
final _jan5 = DateTime(2027, 1, 5);

Future<T> _at<T>(DateTime day, Future<T> Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 9, 40))),
    body);

T _sync<T>(DateTime day, T Function() body) => withClock(
    Clock.fixed(placeToUtc(DateTime(day.year, day.month, day.day, 9, 40))),
    body);

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

/// Ten runs, 20 kWh saved since the start.
SunLog _log() => SunLog([
      for (var d = 10; d < 20; d++) '2026-10-$d|wasmachine',
      '2026-11-02|wasmachine',
      '2026-11-03|vaatwasser',
    ], null, 20.0);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('the tariff', () {
    test('gap = price − export + costs; while netting: the costs', () {
      expect(_withCost.gap, closeTo(0.31, 1e-9));
      expect(_withCost.gapWhileNetting, 0.12);
      expect(_noCost.gapWhileNetting, isNull);
      expect(const OwnTariff(exportCost: 0, currency: 'EUR').gapWhileNetting,
          isNull);
      // Costs alone are worth storing; still not complete.
      const only = OwnTariff(exportCost: 0.1, currency: 'EUR');
      expect(only.isEmpty, isFalse);
      expect(only.complete, isFalse);
      expect(_withCost.withoutExportCost.exportCost, isNull);
      expect(_withCost.withoutExportCost.price, 0.25);
    });

    test('JSON: stored only when entered; old JSON loads as before', () {
      expect(_noCost.toJson().containsKey('exportCost'), isFalse);
      final back = OwnTariff.fromJson(_withCost.toJson())!;
      expect(back.exportCost, 0.12);
      final old = OwnTariff.fromJson(
          {'price': 0.25, 'export': 0.06, 'currency': 'EUR'})!;
      expect(old.exportCost, isNull);
      expect(old.gap, closeTo(0.19, 1e-9));
      expect(
          OwnTariff.fromJson({'exportCost': -1, 'currency': 'EUR'}), isNull);

      final s = Settings.fromJson(_nl(own: _withCost).toJson());
      expect(s.ownTariff!.exportCost, 0.12);
      final oldSettings = _nl(own: _noCost).toJson();
      expect(Settings.fromJson(oldSettings).ownTariff!.exportCost, isNull);
    });

    test('typing: "5,76 ct" is 0,0576; more than the price is asked', () {
      expect(parsePerKwh('5,76 ct', 'EUR', zeroOk: true), closeTo(0.0576, 1e-9));
      final t = tariffFromFields('0,25', '0,06', 'EUR', exportCost: '5,76 ct');
      expect(t!.exportCost, closeTo(0.0576, 1e-9));
      // 6 next to 0,25: typed in cents, not used.
      expect(exportCostTooHigh(0.25, 6), isTrue);
      expect(exportCostTooHigh(0.25, 0.06), isFalse);
      expect(
          tariffFromFields('0,25', '0,06', 'EUR', exportCost: '6')!.exportCost,
          isNull);
      // Empty is fine (nothing to pay), and the setup has no such field.
      expect(
          tariffFromFields('0,25', '0,06', 'EUR', exportCost: '')!.exportCost,
          isNull);
      expect(tariffFromFields('0,25', '0,06', 'EUR')!.exportCost, isNull);
    });

    test('the field is asked in the Netherlands only', () {
      expect(asksExportCost(Country.nl), isTrue);
      expect(asksExportCost(Country.de), isFalse);
      expect(asksExportCost(Country.be), isFalse);
    });
  });

  group('counting', () {
    test('NL 2026: now 0,12, from 2027 0,31', () {
      final c = chooseSavings(Country.nl, null, own: _withCost, now: _nov3);
      expect(c.own, isTrue);
      expect(c.gap!.low, closeTo(0.31, 1e-9));
      expect(c.gap!.fromYear, 2027);
      expect(c.gap!.whileNetting, 0.12);
      expect(c.gap!.lowIn(2026), 0.12);
      expect(c.gap!.lowIn(2027), closeTo(0.31, 1e-9));
      final w = worthOf(c, 2)!;
      expect(w.amount, closeTo(0.62, 1e-9));
      expect(w.before, closeTo(0.24, 1e-9));
      expect(w.fromYear, 2027);
      expect(worthNow(c, 2, _nov3), closeTo(0.24, 1e-9));
      expect(worthNow(c, 2, _jan5), closeTo(0.62, 1e-9));
    });

    test('NL 2026 without costs: no money now, as before', () {
      final c = chooseSavings(Country.nl, null, own: _noCost, now: _nov3);
      expect(c.gap!.fromYear, 2027);
      expect(c.gap!.whileNetting, isNull);
      expect(c.gap!.lowIn(2026), isNull);
      expect(worthOf(c, 2)!.before, isNull);
      expect(worthNow(c, 2, _nov3), isNull);
      // The country's estimate does not change (many contracts have none).
      final country = chooseSavings(Country.nl, null, now: _nov3);
      expect(country.gap!.whileNetting, isNull);
    });

    test('NL 2027: costs above the export pay make a kWh worth more than '
        'its price', () {
      const t = OwnTariff(
          price: 0.25, export: 0.06, exportCost: 0.08, currency: 'EUR');
      final c = chooseSavings(Country.nl, null, own: t, now: _jan5);
      expect(c.gap!.fromYear, isNull);
      expect(c.gap!.whileNetting, isNull);
      expect(c.gap!.low, closeTo(0.27, 1e-9));
      expect(c.gap!.low, greaterThan(t.price!));
      expect(worthNow(c, 1, _jan5), closeTo(0.27, 1e-9));
    });

    test('NL 2026: costs with half a tariff count for now', () {
      const t = OwnTariff(price: 0.25, exportCost: 0.12, currency: 'EUR');
      final c = chooseSavings(Country.nl, null, own: t, now: _nov3);
      expect(c.own, isTrue);
      expect(c.gap!.low, 0.12);
      expect(c.gap!.fromYear, isNull);
      expect(c.gap!.whileNetting, 0.12);
      // From 2027 half a tariff is no tariff: the country's estimate.
      expect(chooseSavings(Country.nl, null, own: t, now: _jan5).own, isFalse);
    });

    test('net metering without an end, with costs: the costs, not '
        'NoMoney.netting', () {
      const t = OwnTariff(
          price: 0.35,
          export: 0.08,
          exportCost: 0.1,
          netMetering: true,
          currency: 'EUR');
      final c = chooseSavings(Country.de, null, own: t, now: _nov3);
      expect(c.none, isNull);
      expect(c.own, isTrue);
      expect(c.gap!.low, 0.1);
      expect(c.gap!.fromYear, isNull);
      expect(worthNow(c, 2, _nov3), closeTo(0.2, 1e-9));

      // With an end year: the costs now, the full gap after.
      const ends = OwnTariff(
          price: 0.35,
          export: 0.08,
          exportCost: 0.1,
          netMetering: true,
          nettingEndsYear: 2028,
          currency: 'EUR');
      final e = chooseSavings(Country.de, null, own: ends, now: _nov3);
      expect(e.gap!.fromYear, 2029);
      expect(e.gap!.low, closeTo(0.37, 1e-9));
      expect(e.gap!.whileNetting, 0.1);

      // Without costs: as before.
      const plain = OwnTariff(
          price: 0.35, export: 0.08, netMetering: true, currency: 'EUR');
      expect(chooseSavings(Country.de, null, own: plain, now: _nov3).none,
          NoMoney.netting);
    });

    test('no gain after netting: still the costs while it nets', () {
      const t = OwnTariff(
          price: 0.10, export: 0.15, exportCost: 0.02, currency: 'EUR');
      final now = chooseSavings(Country.nl, null, own: t, now: _nov3);
      expect(now.gap!.low, 0.02);
      final later = chooseSavings(Country.nl, null, own: t, now: _jan5);
      expect(later.none, NoMoney.noGain);
    });

    test('Settings: costs count only where they are asked', () {
      expect(_de(own: _withCost).savings.gap!.low, closeTo(0.19, 1e-9));
      expect(_withCost.gap, closeTo(0.31, 1e-9));
    });

    test('earn back: money allowed while netting with costs', () {
      _sync(_nov3, () {
        final s = _nl(own: _withCost);
        expect(moneyAllowed(s, _nov3), isTrue);
        expect(moneyAllowed(_nl(own: _noCost), _nov3), isFalse);
        final total = savedSinceStart(
            settings: s, sun: _log(), shift: ShiftLog([]), today: _nov3);
        expect(total, closeTo(20 * 0.12, 1e-9));
      });
    });
  });

  group('screens', () {
    testWidgets('overview, NL 2026 with costs: money now and after 2027',
        (t) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      await _at(_nov3, () async {
        await t.pumpWidget(_app(
            SavingsScreen(settings: _nl(own: _withCost), log: _log())));
        await t.pumpAndSettle();
        expect(find.text(S.tariefSaldeertKosten(perKwhText('EUR', 0.12))),
            findsOneWidget);
        expect(find.text(S.tariefSaldeertVraag), findsNothing);
        // Since the start: 20 kWh × €0,12 now, × €0,31 from 2027.
        final begin = find.byKey(const ValueKey('overzicht_begin'));
        expect(
            find.descendant(
                of: begin,
                matching: find.textContaining(
                    S.eigenTarief(S.maandBespaard('€\u00A02,40')))),
            findsOneWidget);
        expect(
            find.descendant(
                of: begin,
                matching:
                    find.textContaining(S.waardVanaf('€\u00A06,20', 2027))),
            findsOneWidget);
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('overview, NL 2026 without costs: asks for them', (t) async {
      t.view.physicalSize = const Size(1080, 4000);
      t.view.devicePixelRatio = 2.5;
      addTearDown(t.view.reset);
      _freshPrefs();
      await _at(_nov3, () async {
        await t.pumpWidget(
            _app(SavingsScreen(settings: _nl(own: _noCost), log: _log())));
        await t.pumpAndSettle();
        expect(find.text(S.tariefSaldeertVraag), findsOneWidget);
        expect(find.textContaining('Dat scheelde'), findsNothing);
      });
    });

    testWidgets('settings: the third field in NL, saved, summary, cleared',
        (t) async {
      t.view.physicalSize = const Size(1080, 4600);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      _freshPrefs();
      final s = _nl();
      await _at(_nov3, () async {
        await t.pumpWidget(
            _app(SettingsScreen(settings: s, openTariff: true)));
        await t.pumpAndSettle();
        final cost = find.byKey(const ValueKey('tarief_kosten'));
        expect(cost, findsOneWidget);
        expect(find.text(S.tariefKostenKort), findsOneWidget);
        // R3-C (review 6, §7.8, §1.42): one short line under the field,
        // the question behind (i); never "deel het door het aantal kWh".
        expect(find.text(S.tariefStaatOp), findsNWidgets(3));
        expect(find.textContaining('Deel het door'), findsNothing);
        expect(find.byKey(const ValueKey('tarief_kosten_info')), findsOneWidget);

        await t.enterText(find.byKey(const ValueKey('tarief_prijs')), '0,25');
        await t.enterText(find.byKey(const ValueKey('tarief_terug')), '0,06');
        await t.enterText(cost, '12 ct');
        await t.pumpAndSettle();
        expect(s.ownTariff!.exportCost, closeTo(0.12, 1e-9));
        // In the summary of "Stroom en prijs" (review 4, #22; review 5, §7).
        expect(
            find.textContaining(S.tariefKortKaalKosten('€\u00A00,25', '€\u00A00,06', '€\u00A00,12')),
            findsOneWidget);
        expect(find.byKey(const ValueKey('tarief_kosten_nu')), findsOneWidget);

        // More than the price ("6" for 6 cents): asked, not used.
        await t.enterText(cost, '6');
        await t.pumpAndSettle();
        expect(
            find.text(S.tariefKostenBedoelJe(S.perKwhInput(0.06, 'EUR'))),
            findsOneWidget);
        expect(s.ownTariff!.exportCost, isNull);

        await t.ensureVisible(find.text(S.prijzenWissen));
        await t.tap(find.text(S.prijzenWissen));
        await t.pumpAndSettle();
        expect(s.ownTariff, isNull);
        expect(t.widget<TextField>(cost).controller!.text, isEmpty);
        expect(t.takeException(), isNull);
      });
    });

    testWidgets('settings: no such field outside the Netherlands', (t) async {
      t.view.physicalSize = const Size(1080, 4200);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      _freshPrefs();
      await t.pumpWidget(
          _app(SettingsScreen(settings: _de(), openTariff: true)));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('tarief_kosten')), findsNothing);
    });
  });

  group('"Zo rekenen we"', () {
    test('while netting: the costs in the sum, the rule and the source', () {
      _sync(_nov3, () {
        final s = _nl(own: _withCost);
        final why = sunSavingWhy(settings: s, savedKwh: 2, today: _nov3);
        final texts = [for (final l in why.lines) l.text];
        expect(texts.first, kwhTimes(2, 'EUR', 0.12, 0.24));
        expect(texts, contains(S.somSalderenKosten(perKwhText('EUR', 0.12))));
        expect(
            texts,
            contains(S.besparingEigenKosten(perKwhText('EUR', 0.12),
                perKwhText('EUR', 0.31), 2027)));
        expect(
            texts,
            contains(S.somEigenTariefKosten(
                perKwhText('EUR', 0.25),
                perKwhText('EUR', 0.06),
                perKwhText('EUR', 0.12),
                perKwhText('EUR', 0.31))));
        // update 4 (a50 #22): no tier line after "Per kWh".
        expect(texts.where((t) => t.contains('blokken') || t.contains('staffel')), isEmpty);
        expect(why.sources, contains(S.bronTerugleverkosten));
      });
    });

    test('after netting: price − export + costs', () {
      _sync(_jan5, () {
        final s = _nl(own: _withCost);
        final why = sunSavingWhy(settings: s, savedKwh: 2, today: _jan5);
        final texts = [for (final l in why.lines) l.text];
        expect(texts.first, kwhTimes(2, 'EUR', 0.31, 0.62));
        expect(texts, isNot(contains(S.somSalderenKosten(perKwhText('EUR', 0.12)))));
        expect(texts.where((t) => t.contains('blokken') || t.contains('staffel')), isEmpty);
        expect(why.sources, contains(S.bronTerugleverkosten));
      });
    });

    test('without costs: as before, no feed-in lines', () {
      _sync(_jan5, () {
        final why =
            sunSavingWhy(settings: _nl(own: _noCost), savedKwh: 2, today: _jan5);
        final texts = [for (final l in why.lines) l.text];
        expect(
            texts,
            contains(S.somEigenTarief(perKwhText('EUR', 0.25),
                perKwhText('EUR', 0.06), perKwhText('EUR', 0.19))));
        expect(texts.where((t) => t.contains('blokken') || t.contains('staffel')), isEmpty);
        expect(why.sources, isNot(contains(S.bronTerugleverkosten)));
      });
    });
  });

  group('all 23 languages', () {
    const a = 'QQa', b = 'QQb', c = 'QQc', d = 'QQd';
    for (final lang in AppLanguage.values) {
      test(lang.name, () {
        useLanguage(lang);
        final s = Strings.of(lang);
        final cases = <(String, List<String>)>[
          (s.tariefKostenKort, []),
          (s.tariefKostenVraag, []),
          (s.tariefKostenBedoelJe(a), [a]),
          (s.tariefSaldeertKosten(a), [a]),
          (s.tariefSaldeertVraag, []),
          (s.besparingEigenKosten(a, b, 2027), [a, b, '2027']),
          (s.somEigenTariefKosten(a, b, c, d), [a, b, c, d]),
          (s.somSalderenKosten(a), [a]),
          (s.bronTerugleverkosten, []),
        ];
        for (final (text, parts) in cases) {
          expect(text.trim(), isNotEmpty);
          for (final p in parts) {
            expect(text, contains(p), reason: '${lang.name}: $text');
          }
        }
        // Not left in Dutch.
        if (lang != AppLanguage.nl) {
          expect(s.tariefKostenVraag,
              isNot(Strings.of(AppLanguage.nl).tariefKostenVraag));
        }
      });
    }
  });
}
