// Contract fields (area 9): an own block with the same start and end, cheap
// prices typed above dear ones, Australian prices in cents, the unit shown
// in an empty price field, the Danish all-in line in Settings and the
// quarter hour in contractUur.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/contract_fields_9x_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/settings_screen.dart';

import 'helpers_settings.dart';

Widget _app(Widget home, {bool scroll = true}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: scroll ? Scaffold(body: SingleChildScrollView(child: home)) : home,
    );

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

Future<Contract Function()> _fields(WidgetTester t, Contract start,
    {TariffPlace place = const TariffPlace(Country.nl),
    String currency = 'EUR'}) async {
  var c = start;
  await t.pumpWidget(_app(StatefulBuilder(
      builder: (context, set) => ContractFields(
          value: c,
          place: place,
          currency: currency,
          offersDynamic: false,
          showPrices: true,
          onChanged: (v) => set(() => c = v!)))));
  return () => c;
}

Future<void> _pick(WidgetTester t, String key, int minute) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  t.widget<DropdownMenu<int>>(f).onSelected!(minute);
  await t.pump();
}

const _own = Contract(
    kind: ContractKind.timeOfUse, blocks: [HourBlock(22 * 60, 7 * 60)]);

void main() {
  setUp(() {
    _prefs();
    useLanguage(AppLanguage.nl);
  });

  testWidgets('9.1/9.13: start and end the same: a note, the block stays',
      (t) async {
    const start = Contract(
        kind: ContractKind.timeOfUse, blocks: [HourBlock(22 * 60, 7 * 60)]);
    final now = await _fields(t, start);
    final note = find.byKey(const ValueKey('blok0_gelijk'));
    expect(note, findsNothing);
    await _pick(t, 'blok0_tot', 22 * 60);
    expect(note, findsOneWidget);
    expect(find.text(S.blokGelijk), findsOneWidget);
    expect(now().blocks, start.blocks);
    await _pick(t, 'blok0_tot', 6 * 60);
    expect(note, findsNothing);
    expect(now().blocks, const [HourBlock(22 * 60, 6 * 60)]);
  });

  testWidgets('9.1: 07:00 to 07:00 is not saved',
      (t) async {
    const start = Contract(
        kind: ContractKind.timeOfUse, blocks: [HourBlock(22 * 60, 7 * 60)]);
    final now = await _fields(t, start);
    await _pick(t, 'blok0_van', 7 * 60);
    expect(find.byKey(const ValueKey('blok0_gelijk')), findsOneWidget);
    expect(now().blocks, start.blocks);
  });

  testWidgets('9.11: cheap price above the dear price: a hint', (t) async {
    await _fields(t,
        const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));
    final low = find.byKey(const ValueKey('prijs_offPeak'));
    final high = find.byKey(const ValueKey('prijs_peak'));
    final flip = find.byKey(const ValueKey('prijzen_omgekeerd'));
    final same = find.byKey(const ValueKey('prijzen_gelijk'));
    await t.enterText(low, '0,32');
    await t.enterText(high, '0,24');
    await t.pump();
    expect(flip, findsOneWidget);
    expect(find.text(S.vergelijkGoedkoopHoger), findsOneWidget);
    await t.enterText(low, '0,22');
    await t.pump();
    expect(flip, findsNothing);
    await t.enterText(low, '0,24');
    await t.pump();
    expect(flip, findsNothing);
    expect(same, findsOneWidget);
  });

  testWidgets('9.11: not in Denmark', (t) async {
    await _fields(t, _own,
        place: const TariffPlace(Country.dk), currency: 'DKK');
    for (final b in ['offPeak', 'peak']) {
      final f = find.byKey(ValueKey('prijs_$b'));
      if (f.evaluate().isNotEmpty) {
        await t.enterText(f, b == 'offPeak' ? '3' : '2');
      }
    }
    await t.pump();
    expect(find.byKey(const ValueKey('prijzen_omgekeerd')), findsNothing);
  });

  testWidgets('9.7: AUD typed in cents is counted as dollars', (t) async {
    await _fields(t, _own,
        place: const TariffPlace(Country.world, cc: 'AU', adm: 'AU-NSW'),
        currency: 'AUD');
    final f = find.byKey(const ValueKey('prijs_peak'));
    await t.enterText(f, '32.45');
    await t.pump();
    final field = t.widget<TextField>(f);
    expect(field.decoration!.errorText, isNull);
    expect(field.decoration!.helperText,
        S.geteldAls(S.perKwhInput(0.3245, 'AUD')));
  });

  testWidgets('9.8: the unit shows in an empty price field', (t) async {
    await _fields(t,
        const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));
    final f = find.byKey(const ValueKey('prijs_peak'));
    expect(t.widget<TextField>(f).controller!.text, isEmpty);
    expect(
        find.descendant(of: f, matching: find.textContaining('/kWh')),
        findsOneWidget);
  });

  testWidgets('9.6: Danish all-in summary says without grid tariff',
      (t) async {
    usePlaceZone('Europe/Copenhagen');
    addTearDown(() => usePlaceZone(null));
    t.view.physicalSize = const Size(1080, 8000);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final s = Settings(
        placeName: 'Aarhus', lat: 56.15, lon: 10.2, country: Country.dk)
      ..dynamicContract = true
      ..allInFormula = const AllInFormula(
          taxPerKwh: 0.9, markupPerKwh: 0.1, vatPercent: 25, currency: 'DKK');
    expect(s.currency, 'DKK');
    await t.pumpWidget(_app(SettingsScreen(settings: s), scroll: false));
    await t.pumpAndSettle();
    await openPart(t, 'groep_contract');
    await t.pumpAndSettle();
    final row = find.byKey(const ValueKey('instellingen_allin'));
    expect(row, findsOneWidget);
    expect(
        find.descendant(
            of: row, matching: find.textContaining(S.allInZonderNettarief)),
        findsOneWidget);
  });

  test('9.15: contractUur names the quarter hour as its hint does', () {
    const word = {
      AppLanguage.fr: 'quart d’heure',
      AppLanguage.es: 'cuarto de hora',
      AppLanguage.it: 'quarto d’ora',
      AppLanguage.pt: 'quarto de hora',
      AppLanguage.pl: 'kwadrans',
      AppLanguage.cs: 'čtvrthodin',
      AppLanguage.el: 'τέταρτο',
      AppLanguage.et: 'veerandtunni',
      AppLanguage.fi: 'vart',
      AppLanguage.hu: 'negyedór',
      AppLanguage.lt: '15 minučių',
      AppLanguage.ro: 'sfert de oră',
    };
    for (final e in word.entries) {
      useLanguage(e.key);
      expect(S.contractUur, contains(e.value), reason: e.key.name);
      expect(S.contractHintUur.replaceAll(S.contractUur, ''),
          contains(e.value), reason: e.key.name);
    }
  });
}
