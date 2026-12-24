// Update 4 (u4onboard): the first start and the first week, after the
// 50-researcher audit (a50_onboard): the netting line only after the
// household said it nets without costs, a small letter after its colon,
// the first-week sentence without timer hours when the timer is not
// known, the panels question above the fold, the hourly contract named
// in the contract hint and what the app then does, Italy's Sunday and
// bill bands, and Wallonia's bihoraire asked on Today.
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/access.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/onboarding.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/theme.dart';
import 'package:sunmoment/ui/today/earn_back.dart';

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
      InMemorySharedPreferencesAsync.withData(const {});
}

Settings _utrecht({OwnTariff? own}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: true,
    ownTariff: own);

/// The first-week card's text on 21 November 2026, 09:00 in Utrecht.
Future<String> _firstWeek(WidgetTester t, Settings s) async {
  _freshPrefs();
  final now = placeToUtc(DateTime(2026, 11, 21, 9));
  final access = Access(
      trialStartUtc: now.subtract(const Duration(days: 1)), purchased: false);
  await withClock(Clock.fixed(now), () async {
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(
            child: FirstWeekCard(settings: s, access: access)))));
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await t.pump();
  });
  final w = find.byKey(const ValueKey('eerste_week_bedrag'));
  expect(w, findsOneWidget);
  return t
      .widget<Text>(find.descendant(of: w, matching: find.byType(Text)))
      .data!;
}

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => useLanguage(AppLanguage.nl));

  group('first-week card (researcher 1)', () {
    testWidgets('a new Dutch home: no "levert weinig op" before it was asked',
        (t) async {
      final text = await _firstWeek(t, _utrecht());
      expect(text, isNot(contains('saldeert')));
      expect(text, contains('kan het opleveren'));
      // Fixer 2: the amount never without what it rests on.
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('eerste_week_basis')),
              matching: find.text(S.besparingModelKort)),
          findsOneWidget);
    });

    testWidgets('feed-in costs per kWh entered: the usual line', (t) async {
      final text = await _firstWeek(
          t,
          _utrecht(
              own: const OwnTariff(
                  price: 0.30,
                  export: 0.05,
                  netMetering: true,
                  nettingEndsYear: 2026,
                  exportCost: 0.12,
                  currency: 'EUR')));
      expect(text, isNot(contains('saldeert')));
    });

    testWidgets('said it nets without costs: the netting line, small letter',
        (t) async {
      final text = await _firstWeek(
          t,
          _utrecht(
              own: const OwnTariff(
                  price: 0.30, netMetering: true, currency: 'EUR')));
      expect(text, startsWith('Je saldeert nog tot 2027.'));
      expect(text, contains('Daarna: ongeveer'));
    });

    test('timer not known: no timer hours in any language', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final known = s.eersteWeek(panelen: true, timer: true);
        final unknown = s.eersteWeek(panelen: true, timer: false);
        expect(unknown, isNot(known), reason: l.name);
        expect(unknown, contains(s.gedaan), reason: l.name);
      }
      expect(S.eersteWeek(panelen: true, timer: false),
          contains('hoe laat je je apparaat aanzet'));
      expect(S.eersteWeek(panelen: true, timer: false),
          isNot(contains('op hoeveel uur')));
      expect(S.eersteWeek(panelen: true),
          contains('op hoeveel uur je de timer zet'));
    });
  });

  group('the panels question (researchers 1 and 2)', () {
    for (final (w, h) in [(393.0, 851.0), (360.0, 780.0)]) {
    for (final lang in [AppLanguage.nl, AppLanguage.de, AppLanguage.en]) {
      testWidgets('"Nee" above the button on a $w × $h phone (${lang.name})',
          (t) async {
        _freshPrefs();
        useLanguage(lang);
        t.view.physicalSize = Size(w * 2.75, h * 2.75);
        t.view.devicePixelRatio = 2.75;
        addTearDown(t.view.reset);
        // Real Roboto metrics, as on a phone (thema_test.dart).
        await t.runAsync(() async {
          final root =
              Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter';
          final loader = FontLoader('Roboto');
          for (final w in ['Regular', 'Medium', 'Bold']) {
            final bytes = File('$root/bin/cache/artifacts/material_fonts/'
                    'Roboto-$w.ttf')
                .readAsBytesSync();
            loader.addFont(Future.value(ByteData.view(bytes.buffer)));
          }
          await loader.load();
        });
        await t.pumpWidget(MaterialApp(
          theme: buildTheme(Brightness.light, fontFamily: 'Roboto'),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: [
            for (final l in AppLanguage.values)
              Locale(l.languageCode, l.countryCode)
          ],
          locale: Locale(lang.languageCode, lang.countryCode),
          home: OnboardingScreen(onFinished: (_) {}),
        ));
        await t.pumpAndSettle();
        final nee = t.getRect(find.byKey(const ValueKey('panelen_nee')));
        final button = t.getRect(find.byType(FilledButton).last);
        // The scroll view ends 12 dp above the button.
        expect(nee.bottom, lessThan(button.top - 12),
            reason: '${lang.name}: ${nee.bottom} ${button.top}');
      });
    }
    }
  });

  group('the contract step (researcher 2)', () {
    Future<void> pump(WidgetTester t, Contract c, bool offers) =>
        t.pumpWidget(_app(Scaffold(
            body: SingleChildScrollView(
                child: ContractFields(
                    value: c,
                    place: const TariffPlace(Country.de),
                    currency: 'EUR',
                    offersDynamic: offers,
                    onChanged: (_) {})))));

    testWidgets('the hint names the hourly contract where the app has prices',
        (t) async {
      await pump(t, const Contract(kind: ContractKind.unknown), true);
      expect(find.byKey(const ValueKey('contract_hint_uur')), findsOneWidget);
      expect(find.textContaining(S.contractUur), findsWidgets);
      await pump(t, const Contract(kind: ContractKind.unknown), false);
      expect(find.byKey(const ValueKey('contract_hint_uur')), findsNothing);
    });

    testWidgets('"Elk uur een andere prijs": what the app then does',
        (t) async {
      await pump(t, const Contract(kind: ContractKind.dynamic), true);
      expect(find.byKey(const ValueKey('contract_uur_wel')), findsOneWidget);
      expect(find.byKey(const ValueKey('contract_uur_geen')), findsNothing);
      await pump(t, const Contract(kind: ContractKind.dynamic), false);
      expect(find.byKey(const ValueKey('contract_uur_wel')), findsNothing);
      expect(find.byKey(const ValueKey('contract_uur_geen')), findsOneWidget);
    });
  });

  group('Italy and Wallonia (researcher 3)', () {
    TouPreset preset(String id) =>
        tariffRules.map(TouPreset.fromRule).firstWhere((p) => p.id == id);

    test('F1/F2/F3 says Sunday is cheap all day; the others do not', () {
      expect(presetSummary(preset('it_f123')),
          'Goedkoop: 23:00–07:00, de hele zondag en op feestdagen');
      expect(presetSummary(preset('it_f1f23')), isNot(contains('zondag')));
      // Israel's TAOZ: Friday and Saturday off-peak all day from March to
      // November, a peak on them in winter.
      expect(presetSummary(preset('il_taoz'), now: DateTime(2027, 7, 5)),
          'Goedkoop: 23:00–17:00, het hele weekend en op feestdagen');
      expect(presetSummary(preset('il_taoz'), now: DateTime(2027, 1, 5)),
          'Goedkoop: 23:00–17:00 en op feestdagen');
      expect(presetSummary(preset('be_wal_bi')), isNot(contains('zondag')));
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        expect(
            s.urenSamenvatting('x', weekend: false, feestdagen: true,
                zondag: true),
            isNot(s.urenSamenvatting('x', weekend: false, feestdagen: true)),
            reason: l.name);
      }
    });

    test('the price fields name the bands as the Italian bill does', () {
      expect(billBandCode('it_f123', Band.peak), 'F1');
      expect(billBandCode('it_f123', Band.mid), 'F2');
      expect(billBandCode('it_f123', Band.offPeak), 'F3');
      expect(billBandCode('it_f1f23', Band.peak), 'F1');
      expect(billBandCode('it_f1f23', Band.offPeak), 'F23');
      // Fixer 71: Spain's 2.0TD bill codes.
      expect(billBandCode('es_20td', Band.peak), 'P1');
      expect(billBandCode('es_20td', Band.mid), 'P2');
      expect(billBandCode('es_20td_ceuta', Band.offPeak), 'P3');
      expect(billBandCode('be_wal_bi', Band.peak), isNull);
      expect(billBandCode(null, Band.peak), isNull);
    });

    test('a Walloon home with panels is asked about bihoraire on day 3', () {
      final namur = Settings(
          country: Country.be,
          placeName: 'Namen / Namur',
          lat: 50.47,
          lon: 4.87,
          hasPanels: true);
      final now = DateTime(2026, 11, 21, 12);
      expect(namur.region, Region.wallonia);
      expect(countryQuestionDue(namur, useDay: 2, now: now), isNull);
      final q = countryQuestionDue(namur, useDay: 3, now: now);
      expect(q?.meta.id, 'q-be-wal-bi');
      expect(countryQuestionTariff(namur, q!, now: now)?.id, 'be_wal_bi');
      // A chosen contract: not asked.
      namur.contract = const Contract(kind: ContractKind.single);
      expect(countryQuestionDue(namur, useDay: 3, now: now), isNull);
    });
  });
}
