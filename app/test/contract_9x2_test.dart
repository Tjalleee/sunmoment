// Contract fields, round 2 of area 9: the "otherwise" price from the cheap
// periods of the current hours only, a GMT meter's weekday, the British
// clock on Jersey, Guernsey and the Isle of Man, a night block over
// midnight into a weekend, overlapping blocks counted once, AUD in cents
// on the savings screen, a preset's prices not mixed with own prices,
// half a block said, the contract card after its end date and the hour
// field after a change of clock style.
//
//   cd app && TZ=Europe/Amsterdam flutter test test/contract_9x2_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:clock/clock.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/today/contract_end_card.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: const Locale('nl'),
      home: Scaffold(body: SingleChildScrollView(child: home)),
    );

Settings _ontario(Contract c) => Settings(
    country: Country.world,
    placeName: 'Toronto',
    placeCc: 'CA',
    placeAdm: 'CA-ON',
    lat: 43.7,
    lon: -79.4,
    contract: c);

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

/// A phone whose settings store is full.
class _FullStore extends InMemorySharedPreferencesStore {
  _FullStore() : super.empty();
  @override
  Future<bool> setValue(String valueType, String key, Object value) =>
      Future.error(Exception('No space left on device'));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({});
    useLanguage(AppLanguage.nl);
  });
  tearDown(() {
    weekendBlocksEnabled = kWeekendBlocks;
    meterOnGmtEnabled = kMeterOnGmt;
  });

  group('9.1/9.18 otherwiseBandPrice', () {
    test('only a dear price: null', () {
      final s = _ontario(const Contract(
          kind: ContractKind.timeOfUse,
          preset: 'on_tou',
          prices: {Band.peak: 0.20},
          currency: 'CAD'));
      expect(s.otherwiseBandPrice, isNull);
    });

    test('a ULO price left after a switch to TOU does not count', () {
      final s = _ontario(const Contract(
          kind: ContractKind.timeOfUse,
          preset: 'on_tou',
          prices: {Band.low: 0.03, Band.offPeak: 0.09, Band.peak: 0.20},
          currency: 'CAD'));
      expect(s.otherwiseBandPrice, 0.09);
    });

    testWidgets('a switch of preset keeps only its own periods', (t) async {
      final now = await _fields(
          t,
          const Contract(
              kind: ContractKind.timeOfUse,
              preset: 'on_ulo',
              prices: {Band.low: 0.03, Band.offPeak: 0.09},
              currency: 'CAD'),
          place: const TariffPlace(Country.world, cc: 'CA', adm: 'CA-ON'),
          currency: 'CAD');
      final tou = find.byKey(const ValueKey('preset_on_tou'));
      await t.ensureVisible(tou);
      await t.tap(tou);
      await t.pump();
      expect(now().preset, 'on_tou');
      expect(now().prices, {Band.offPeak: 0.09});
    });
  });

  group('9.2 GMT meter', () {
    const gmtWeekend = TariffSchedule(weekendCheap: true, meterOnGmt: true);
    test('Saturday 00:30 in BST is still Friday on the meter', () {
      expect(gmtWeekend.bandAt(DateTime(2027, 7, 3, 0, 30)), Band.peak);
      expect(gmtWeekend.bandAt(DateTime(2027, 7, 3, 1, 30)), Band.offPeak);
    });
    test('Monday 00:30 in BST is still Sunday on the meter', () {
      expect(gmtWeekend.bandAt(DateTime(2027, 7, 5, 0, 30)), Band.offPeak);
      expect(gmtWeekend.bandAt(DateTime(2027, 7, 5, 1, 30)), Band.peak);
    });
    test('the change days', () {
      expect(isBritishSummerTime(DateTime(2027, 3, 28, 1, 59)), isFalse);
      expect(isBritishSummerTime(DateTime(2027, 3, 28, 2)), isTrue);
      expect(isBritishSummerTime(DateTime(2027, 10, 31, 1, 59)), isTrue);
      expect(isBritishSummerTime(DateTime(2027, 10, 31, 2)), isFalse);
    });
  });

  test('9.13 Jersey: the meter on GMT counts', () {
    meterOnGmtEnabled = true;
    expect(usesBritishClock('JE'), isTrue);
    expect(usesBritishClock('IM'), isTrue);
    expect(usesBritishClock('IE'), isFalse);
    const c = Contract(
        kind: ContractKind.timeOfUse,
        blocks: [HourBlock(30, 7 * 60 + 30)],
        meterOnGmt: true);
    final sch = scheduleFor(c, const TariffPlace(Country.world, cc: 'JE'),
        currency: 'GBP')!;
    expect(sch.bandAt(DateTime(2027, 7, 1, 1)), Band.peak);
    expect(sch.bandAt(DateTime(2027, 7, 1, 8)), Band.offPeak);
  });

  group('9.2.1 a night block over midnight', () {
    test('Friday 23-07 still holds on Saturday 03:00', () {
      weekendBlocksEnabled = true;
      const sch = TariffSchedule(
          blocks: [HourBlock(23 * 60, 7 * 60)],
          weekendBlocks: [HourBlock(9 * 60, 17 * 60)]);
      expect(sch.bandAt(DateTime(2027, 1, 9, 3)), Band.offPeak);
      expect(sch.bandAt(DateTime(2027, 1, 9, 8)), Band.peak);
    });
    test('Sunday 22-08 still holds on Monday 06:00', () {
      weekendBlocksEnabled = true;
      const sch = TariffSchedule(
          blocks: [HourBlock(60, 5 * 60)],
          weekendBlocks: [HourBlock(22 * 60, 8 * 60)]);
      expect(sch.bandAt(DateTime(2027, 1, 11, 6)), Band.offPeak);
      expect(sch.bandAt(DateTime(2027, 1, 12, 6)), Band.peak);
    });
  });

  test('9.1.2 overlapping blocks count once', () {
    expect(
        ownBlockMinutes(const [
          HourBlock(60, 7 * 60),
          HourBlock(2 * 60, 4 * 60),
        ]),
        360);
    expect(ownBlockMinutes(const [HourBlock(23 * 60, 7 * 60)]), 480);
  });

  test('9.6 AUD in cents, as the contract field', () {
    expect(centsOnBill.contains('AUD'), isTrue);
    expect(perKwhFromCents('32', 'AUD'), closeTo(0.32, 1e-9));
    expect(perKwhFromCents('7,5', 'AUD'), closeTo(0.075, 1e-9));
  });

  group('9.17 own and preset prices not mixed', () {
    final th = presetsFor(const TariffPlace(Country.world, cc: 'TH'))
        .firstWhere((p) => p.id == 'th_tou');
    test('only an own peak price: no price in the cheap hours', () {
      final sch = TariffSchedule(
          preset: th, ownPrices: const {Band.peak: 6.5}, currency: 'THB');
      expect(sch.priceAt(DateTime(2027, 1, 6, 12)), 6.5);
      expect(sch.priceAt(DateTime(2027, 1, 6, 23)), isNull);
    });
    test('no own price: the preset\'s', () {
      final sch = TariffSchedule(preset: th, currency: 'THB');
      expect(sch.priceAt(DateTime(2027, 1, 6, 23)), 2.6369);
    });
    testWidgets('one price typed: a note', (t) async {
      await _fields(t,
          const Contract(kind: ContractKind.timeOfUse, preset: 'nl_dubbel'));
      final note = find.byKey(const ValueKey('prijs_andere_ook'));
      expect(note, findsNothing);
      await t.enterText(find.byKey(const ValueKey('prijs_peak')), '0,30');
      await t.pump();
      expect(note, findsOneWidget);
      expect(find.text(S.prijsAndereOok), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('prijs_offPeak')), '0,22');
      await t.pump();
      expect(note, findsNothing);
    });
  });

  testWidgets('9.19 only a start time: said', (t) async {
    await _fields(
        t,
        const Contract(
            kind: ContractKind.timeOfUse,
            blocks: [HourBlock(60, 6 * 60)]));
    final extra = find.byKey(const ValueKey('extra_blok'));
    await t.ensureVisible(extra);
    await t.tap(extra);
    await t.pump();
    final f = find.byKey(const ValueKey('blok1_van'));
    await t.ensureVisible(f);
    t.widget<DropdownMenu<int>>(f).onSelected!(22 * 60);
    await t.pump();
    expect(find.byKey(const ValueKey('blok1_half')), findsOneWidget);
    expect(find.text(S.blokHalf), findsOneWidget);
  });

  test('9.16 the card after the end date', () {
    final today = DateTime(2026, 12, 11);
    expect(contractEndPast(DateTime(2026, 11, 11), today), isTrue);
    expect(contractEndPast(DateTime(2026, 9, 2), today), isFalse);
    expect(contractEndPast(today, today), isFalse);
  });

  test('9.16 due 30 days after, not 100', () async {
    Settings s(DateTime end) => Settings(
        country: Country.nl,
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1)
      ..contractEnd = end;
    final today = DateTime(2026, 12, 11);
    expect(await ContractEndCard.due(s(DateTime(2026, 11, 11)), today),
        contractEndCardEnabled);
    expect(await ContractEndCard.due(s(DateTime(2026, 9, 2)), today), isFalse);
  });

  testWidgets('9.11 the exported kWh: a full phone says so, no onChanged',
      (t) async {
    SharedPreferencesStorePlatform.instance = _FullStore();
    var told = 0;
    final s = Settings(
        country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);
    await t.pumpWidget(_app(ExportedKwhField(
        settings: s, onChanged: () => told++)));
    await t.enterText(find.byType(TextField).first, '1200');
    await t.pumpAndSettle();
    expect(find.text(S.bewarenMislukt), findsOneWidget);
    expect(told, 0);
  });

  testWidgets('9.14 the hour field follows the clock style', (t) async {
    addTearDown(() => useClockStyle(const ClockStyle.h24()));
    var c = const Contract(
        kind: ContractKind.timeOfUse, blocks: [HourBlock(22 * 60, 7 * 60)]);
    Widget fields() => _app(StatefulBuilder(
        builder: (context, set) => ContractFields(
            value: c,
            place: const TariffPlace(Country.nl),
            currency: 'EUR',
            offersDynamic: false,
            showPrices: true,
            onChanged: (v) => set(() => c = v!))));
    await t.pumpWidget(fields());
    expect(find.text('22:00'), findsWidgets);
    useClockStyle(const ClockStyle.h12(am: 'AM', pm: 'PM'));
    await t.pumpWidget(fields());
    await t.pump();
    expect(find.text('10:00\u00A0PM'), findsWidgets);
  });

  testWidgets('9.3 a planned price lost while typing can be undone',
      (t) async {
    t.view.physicalSize = const Size(1080, 4200);
    t.view.devicePixelRatio = 2.6;
    addTearDown(t.view.reset);
    final change = PriceChange(
        from: DateTime(2027, 1, 1), price: 0.30, export: 0.02, currency: 'EUR');
    final s = Settings(
        country: Country.de,
        placeName: 'Frankfurt am Main',
        lat: 50.1,
        lon: 8.7,
        ownTariff:
            const OwnTariff(price: 0.25, export: 0.05, currency: 'EUR'))
      ..priceChange = change;
    await withClock(Clock.fixed(DateTime(2026, 11, 27, 10)), () async {
      await t.pumpWidget(MaterialApp(
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('nl')],
          locale: const Locale('nl'),
          home: SettingsScreen(settings: s, openTariff: true)));
      await t.pumpAndSettle();
      final price = find.byKey(const ValueKey('tarief_prijs'));
      final export = find.byKey(const ValueKey('tarief_terug'));
      await t.ensureVisible(price);
      await t.enterText(price, '');
      if (export.evaluate().isNotEmpty) await t.enterText(export, '');
      await t.pumpAndSettle();
      expect(s.priceChange, isNull);
      await t.tap(find.text(S.ongedaanMaken).last);
      await t.pumpAndSettle();
      expect(s.priceChange, change);
    });
  });
}
