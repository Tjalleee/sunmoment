// Settings: one changed answer changes what depends on it, a tap by
// mistake loses nothing, and what the user typed stays.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/groep_s_instellingen_test.dart
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/custom_appliance_screen.dart';
import 'package:sunmoment/ui/detail_number_field.dart';
import 'package:sunmoment/ui/off_grid_fields.dart';
import 'package:sunmoment/ui/place_picker.dart';
import 'package:sunmoment/ui/settings/place_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/setup_fields.dart';

import 'helpers_settings.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      home: home,
    );

Future<void> _settings(WidgetTester t, Settings s,
    {bool tariff = false}) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.6;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(SettingsScreen(settings: s, openTariff: tariff)));
  await t.pumpAndSettle();
  await openSettingsGroups(t);
  await t.pumpAndSettle();
}

Finder _key(String k) => find.byKey(ValueKey(k));

Future<void> _tap(WidgetTester t, String k) async {
  await t.ensureVisible(_key(k).first);
  await t.pump();
  await t.tap(_key(k).first);
  await t.pumpAndSettle();
}

String _text(WidgetTester t, String k) {
  final f = _key(k);
  final field = t.widget(f) is TextField
      ? f
      : find.descendant(of: f, matching: find.byType(TextField));
  return t.widget<TextField>(field).controller!.text;
}

Finder _field(String k) =>
    find.descendant(of: _key(k), matching: find.byType(TextField));

Settings _frankfurt() => Settings(
      country: Country.de,
      placeName: 'Frankfurt am Main',
      lat: 50.1,
      lon: 8.7,
      panels: 10,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Read before any screen: a read begun inside a test's own time never
  // ends.
  setUpAll(() async {
    await loadWorldPlaces();
    await loadVillages('DE');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    useLanguage(AppLanguage.nl);
    // The weekly message is taken back on a move.
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dexterous.com/flutter/local_notifications'),
            (call) async => call.method == 'initialize' ? true : null);
  });

  group('German feed-in limit of a new system', () {
    test('the suggested limit follows the panels, a typed one stays', () {
      final s = _frankfurt()..answerDeNewSystem(true);
      expect(s.exportLimitW, 2580);
      var before = s.deCapLimitW;
      s
        ..panels = 12
        ..followDeCap(before);
      expect(s.exportLimitW, s.deCapLimitW);
      expect(s.exportLimitW, 3096);
      s.exportLimitW = 2000;
      before = s.deCapLimitW;
      s
        ..panels = 14
        ..followDeCap(before);
      expect(s.exportLimitW, 2000);
    });

    test('another roof asks it again; the same panels keep it', () {
      final moved = _frankfurt()..answerDeNewSystem(true);
      samePanelsNewPlace(moved);
      expect(moved.deNewSystem, isTrue);
      expect(moved.exportLimitW, 2580);
      final other = _frankfurt()..answerDeNewSystem(true);
      startRoofOver(other);
      expect(other.deNewSystem, isNull);
      expect(other.exportLimitW, isNull);
      // A limit of the old address goes, as before.
      final typed = _frankfurt()..exportLimitW = 1500;
      samePanelsNewPlace(typed);
      expect(typed.exportLimitW, isNull);
    });

    testWidgets('in Settings the field shows the new suggestion', (t) async {
      final s = _frankfurt()..answerDeNewSystem(true);
      await _settings(t, s);
      expect(_text(t, 'detail_teruglevergrens_plan'), '2580');
      await t.tap(find.byTooltip(S.paneelMeer).first);
      await t.pumpAndSettle();
      expect(s.panels, 11);
      expect(s.exportLimitW, s.deCapLimitW);
      expect(_text(t, 'detail_teruglevergrens_plan'), '${s.deCapLimitW}');
    });
  });

  testWidgets(
      'another country: the old contract\'s planned price and end day go, '
      'and come back with "Ongedaan maken"', (t) async {
    await t.runAsync(loadWorldPlaces);
    final change = PriceChange(
        from: DateTime(2027, 1, 1), price: 0.40, currency: 'EUR');
    final s = _frankfurt()
      ..hasPanels = false
      ..ownTariff = const OwnTariff(price: 0.30, currency: 'EUR')
      ..priceChange = change
      ..contractEnd = DateTime(2027, 3, 1)
      ..deNewSystem = true
      ..allInFormula = const AllInFormula(
          taxPerKwh: 0.1, markupPerKwh: 0.02, vatPercent: 19, currency: 'EUR');
    await withClock(Clock.fixed(placeDateUtc(2026, 12, 25, 10)), () async {
      await _settings(t, s);
      t.widget<CountryPicker>(find.byType(CountryPicker)).onChanged('NL');
      await t.pumpAndSettle();
      await t.tap(_key('plan_verandert_ja'));
      await t.pumpAndSettle();
      expect(s.country, Country.nl);
      expect(s.priceChange, isNull);
      expect(s.contractEnd, isNull);
      expect(s.deNewSystem, isNull);
      expect(s.allInFormula, isNull);
      await t.tap(find.text(S.ongedaanMaken));
      await t.pumpAndSettle();
      expect(s.country, Country.de);
      expect(s.priceChange, same(change));
      expect(s.contractEnd, DateTime(2027, 3, 1));
      expect(s.deNewSystem, isTrue);
      expect(s.allInFormula, isNotNull);
    });
  });

  testWidgets('another country, then the own town: the roof is asked once',
      (t) async {
    await t.runAsync(loadWorldPlaces);
    final s = _frankfurt()..shadeUntilMin = 9 * 60;
    await _settings(t, s);
    t.widget<CountryPicker>(find.byType(CountryPicker)).onChanged('NL');
    await t.pumpAndSettle();
    await t.tap(_key('ander_dak'));
    await t.pumpAndSettle();
    expect(s.country, Country.nl);
    expect(s.shadeUntilMin, isNull);
    // Filled in for the new roof before the town.
    s.yearlyKwh = 3100;
    final town = Country.nl.places.firstWhere((p) => p.name == 'Groningen');
    t.widget<PlacePicker>(find.byType(PlacePicker)).onSelected(town);
    await t.pumpAndSettle();
    expect(_key('ander_dak'), findsNothing);
    expect(s.placeName, 'Groningen');
    expect(s.yearlyKwh, 3100);
    // A next town is a move again.
    final next = Country.nl.places.firstWhere((p) => p.name == 'Maastricht');
    t.widget<PlacePicker>(find.byType(PlacePicker)).onSelected(next);
    await t.pumpAndSettle();
    expect(_key('ander_dak'), findsOneWidget);
    await t.tap(_key('zelfde_panelen'));
    await t.pumpAndSettle(const Duration(seconds: 11));
  });

  testWidgets('a town abroad typed in the field brings its country along',
      (t) async {
    final s = _frankfurt()..hasPanels = false;
    await _settings(t, s);
    final field = find.descendant(
        of: find.byType(PlacePicker), matching: find.byType(TextField));
    await t.enterText(field, 'Alicante');
    await t.pumpAndSettle();
    await _tap(t, 'plaats_elders_0');
    await _tap(t, 'plan_verandert_ja');
    expect(s.country, Country.world);
    expect(s.placeCc, 'ES');
    expect(s.placeName, startsWith('Alicante'));
    await t.pump(const Duration(seconds: 11));
  });

  testWidgets('a number on its way to the minimum is not wrong yet',
      (t) async {
    final range = S.detailBereik('100', S.groupThousands('10000'), 'W');
    await t.pumpWidget(_app(Scaffold(
        body: Column(children: [
      DetailNumberField(
          label: 'x',
          helper: '',
          suffix: 'W',
          value: null,
          min: 100,
          max: 10000,
          whole: true,
          onChanged: (_) {}),
      YearlyYieldField(
          key: const ValueKey('jaar'), controller: TextEditingController()),
    ]))));
    final watts = find.byType(TextField).first;
    await t.enterText(watts, '2');
    await t.pump();
    expect(find.text(range), findsNothing);
    // Left like this: said.
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    expect(find.text(range), findsOneWidget);
    // Too large is said at once.
    await t.enterText(watts, '99999');
    await t.pump();
    expect(find.text(range), findsOneWidget);
    await t.enterText(watts, '');
    await t.enterText(_field('jaar'), '3');
    await t.pump();
    expect(find.text(yearlyKwhError('3')!), findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    expect(find.text(yearlyKwhError('3')!), findsOneWidget);
  });

  group('the price fields', () {
    final change = PriceChange(
        from: DateTime(2027, 1, 1), price: 0.40, currency: 'EUR');

    testWidgets('a price emptied and typed again keeps the planned one',
        (t) async {
      final s = _frankfurt()
        ..ownTariff = const OwnTariff(price: 0.30, currency: 'EUR')
        ..priceChange = change;
      await withClock(Clock.fixed(placeDateUtc(2026, 12, 25, 10)), () async {
        await _settings(t, s, tariff: true);
        await t.enterText(_key('tarief_prijs'), '');
        await t.pumpAndSettle();
        expect(s.priceChange, isNull);
        await t.enterText(_key('tarief_prijs'), '0,28');
        await t.pumpAndSettle();
        expect(s.ownTariff!.price, 0.28);
        expect(s.priceChange, same(change));
        expect(_key('gewijzigd'), findsNothing);
        // Taken away on purpose, it stays away.
        await _tap(t, 'prijs_vanaf_weg');
        await t.enterText(_key('tarief_prijs'), '');
        await t.pump();
        await t.enterText(_key('tarief_prijs'), '0,29');
        await t.pumpAndSettle();
        expect(s.priceChange, isNull);
      });
    });

    testWidgets('the first keys of a price are not wrong yet', (t) async {
      final s = _frankfurt();
      await _settings(t, s, tariff: true);
      for (final begun in ['0', '0,', '0,0']) {
        await t.enterText(_key('tarief_prijs'), begun);
        await t.pumpAndSettle();
        expect(find.text(S.tariefFout), findsNothing, reason: begun);
      }
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      expect(find.text(S.tariefFout), findsOneWidget);
    });

    testWidgets('a planned price can be changed, not only taken away',
        (t) async {
      final s = _frankfurt()
        ..ownTariff = const OwnTariff(price: 0.30, currency: 'EUR')
        ..priceChange = PriceChange(
            from: DateTime(2027, 2, 1),
            price: 0.40,
            export: 0.05,
            currency: 'EUR');
      await withClock(Clock.fixed(placeDateUtc(2026, 12, 25, 10)), () async {
        await _settings(t, s, tariff: true);
        await _tap(t, 'prijs_vanaf_wijzig');
        expect(find.text(S.datumMetJaar(DateTime(2027, 2, 1))), findsOneWidget);
        expect(find.text('0,40'), findsOneWidget);
        expect(find.text('0,05'), findsOneWidget);
        await t.enterText(_key('tarief_prijs').last, '0,42');
        await t.pumpAndSettle();
        await _tap(t, 'prijs_vanaf_opslaan');
        expect(s.priceChange!.price, 0.42);
        expect(s.priceChange!.export, 0.05);
        expect(s.priceChange!.from, DateTime(2027, 2, 1));
      });
    });
  });

  group('contract fields', () {
    late Contract c;
    late StateSetter set;
    Future<void> fields(WidgetTester t, Contract start,
        {TariffPlace place = const TariffPlace(Country.nl),
        bool refuse = false}) async {
      t.view.physicalSize = const Size(1080, 6000);
      t.view.devicePixelRatio = 2.6;
      addTearDown(t.view.reset);
      c = start;
      await t.pumpWidget(_app(Scaffold(
          body: SingleChildScrollView(
              child: StatefulBuilder(builder: (context, ss) {
        set = ss;
        return ContractFields(
            value: c,
            place: place,
            currency: 'EUR',
            offersDynamic: false,
            showPrices: true,
            onChanged: (v) {
              if (!refuse) ss(() => c = v!);
            });
      })))));
      await t.pumpAndSettle();
    }

    const own = Contract(
        kind: ContractKind.timeOfUse,
        blocks: [HourBlock(1380, 420)],
        weekendBlocks: [HourBlock(600, 900)],
        prices: {Band.peak: 0.30, Band.offPeak: 0.20},
        price: 0.25,
        currency: 'EUR');

    testWidgets('an undone change shows the amounts of before', (t) async {
      await fields(t, own);
      final before = c;
      await t.enterText(_key('prijs_peak'), '0,45');
      await t.pump();
      expect(c.prices[Band.peak], 0.45);
      set(() => c = before);
      await t.pump();
      expect(_text(t, 'prijs_peak'), '0,30');
      // The next key press elsewhere keeps it.
      await t.enterText(_key('prijs_offPeak'), '0,21');
      await t.pump();
      expect(c.prices, {Band.peak: 0.30, Band.offPeak: 0.21});
    });

    testWidgets('another kind refused: the comparison price stays', (t) async {
      await fields(t, own, refuse: true);
      await _tap(t, 'contract_single');
      expect(_text(t, 'prijs_een_vergelijk'), '0,25');
    });

    testWidgets('the weekend\'s own hours are back when switched on again',
        (t) async {
      await fields(t, own);
      await _tap(t, 'weekend_eigen_uren');
      expect(c.weekendBlocks, isEmpty);
      await _tap(t, 'weekend_eigen_uren');
      expect(c.weekendBlocks, const [HourBlock(600, 900)]);
      // The same through "the whole weekend is cheap".
      await _tap(t, 'weekend_goedkoop');
      expect(c.weekendBlocks, isEmpty);
      await _tap(t, 'weekend_goedkoop');
      expect(c.weekendBlocks, const [HourBlock(600, 900)]);
    });

    testWidgets('looking at another tariff and back keeps what was typed',
        (t) async {
      const place = TariffPlace(Country.world, cc: 'IT', placeName: 'Roma');
      final presets = presetsFor(place);
      final a = presets.firstWhere((p) => p.bands.contains(Band.mid));
      final b = presets.firstWhere((p) => !p.bands.contains(Band.mid));
      await fields(
          t,
          Contract(
              kind: ContractKind.timeOfUse,
              preset: a.id,
              prices: {for (final x in a.bands) x: (20 + x.index) / 100},
              currency: 'EUR'),
          place: place);
      final prices = c.prices;
      await _tap(t, 'preset_${b.id}');
      expect(c.prices.keys, isNot(contains(Band.mid)));
      await _tap(t, 'preset_${a.id}');
      expect(c.prices, prices);
    });
  });

  testWidgets('off-grid numbers follow a change made elsewhere', (t) async {
    OffGrid og = const OffGrid(batteryKwh: 10, baseKwhPerDay: 2);
    late StateSetter set;
    await t.pumpWidget(_app(Scaffold(
        body: SingleChildScrollView(child: StatefulBuilder(builder: (_, ss) {
      set = ss;
      return OffGridFields(
          value: og,
          allDetails: true,
          withSwitch: false,
          onChanged: (v) => ss(() => og = v!));
    })))));
    await t.enterText(_key('offgrid_kwh'), '12');
    await t.pump();
    expect(og.batteryKwh, 12);
    set(() => og = const OffGrid(batteryKwh: 7.5, inverterW: 3000));
    await t.pump();
    expect(_text(t, 'offgrid_kwh'), '7,5');
    expect(_text(t, 'offgrid_omvormer'), '3000');
    expect(_text(t, 'offgrid_verbruik'), '1');
  });

  testWidgets('heat pump: "Ja" after "Nee" is the power of before', (t) async {
    double? kw = 3.5;
    await t.pumpWidget(_app(Scaffold(
        body: StatefulBuilder(
            builder: (_, set) => HeatPumpFields(
                kw: kw,
                none: kw == null,
                onChanged: (v, {required bool none}) => set(() => kw = v))))));
    await _tap(t, 'warmtepomp_nee');
    expect(kw, isNull);
    await _tap(t, 'warmtepomp_ja');
    expect(kw, 3.5);
  });

  testWidgets('a week filled in per day comes back after one tap on "Ja"',
      (t) async {
    final week = [17, 17, 17, 17, 17, Settings.homeAllDay, Settings.homeAllDay];
    final s = _frankfurt()
      ..someoneHome = false
      ..homecomingHour = 17
      ..weekHome = week;
    await _settings(t, s);
    await _tap(t, 'weekrooster_gelijk');
    expect(s.weekHome, isNull);
    await t.tap(find.text(S.ongedaanMaken));
    await t.pumpAndSettle();
    expect(s.weekHome, week);
    expect(s.homecomingHour, 17);
  });

  testWidgets('the total power in kWp gives the count and the watts',
      (t) async {
    final s = _frankfurt();
    await _settings(t, s);
    expect(_text(t, 'instellingen_kwp'), '4,3');
    await t.enterText(_field('instellingen_kwp'), '6');
    await t.pump();
    expect(_text(t, 'instellingen_kwp'), '6');
    await t.enterText(_field('instellingen_kwp'), '6,15');
    await t.pump();
    expect((s.panels, s.wpPerPanel), (14, 439));
    expect(_text(t, 'instellingen_kwp'), '6,15');
    // One panel more: the total follows.
    await t.tap(find.byTooltip(S.paneelMeer).first);
    await t.pumpAndSettle();
    expect(_text(t, 'instellingen_kwp'), '6,59');
  });

  testWidgets('panels said yes to later: the count is called a guess',
      (t) async {
    final s = _frankfurt()..hasPanels = false;
    await _settings(t, s);
    await _tap(t, 'panelen_ja');
    await t.tap(_key('plan_verandert_ja'));
    await t.pumpAndSettle();
    expect(s.hasPanels, isTrue);
    expect(s.panelsGuessed, isTrue);
    await t.tap(find.byTooltip(S.paneelMeer).first);
    await t.pumpAndSettle();
    expect(s.panelsGuessed, isFalse);
  });

  testWidgets('own appliance: an example keeps the name that was typed',
      (t) async {
    t.view.physicalSize = const Size(1080, 4000);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    await t.pumpWidget(_app(const CustomApplianceScreen(
        appliance: CustomAppliance(id: 'eigen_1', name: ''), isNew: true)));
    final name = find.byType(TextField).first;
    await t.tap(find.text(S.voorbeeldEbike));
    await t.pump();
    expect(t.widget<TextField>(name).controller!.text, S.voorbeeldEbike);
    await t.tap(find.text(S.voorbeeldZwembadpomp));
    await t.pump();
    expect(t.widget<TextField>(name).controller!.text, S.voorbeeldZwembadpomp);
    await t.enterText(name, 'Oma\'s scooter');
    await t.tap(find.text(S.voorbeeldEbike).first);
    await t.pump();
    expect(t.widget<TextField>(name).controller!.text, 'Oma\'s scooter');
  });
}
