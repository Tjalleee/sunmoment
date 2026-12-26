// kWeekendBlocks and kSeasonBlocks (7 December 2026): the contract screen
// asks for a weekend that is only partly cheap and for cheap hours that
// differ between summer and winter, with the same rows as the week's own
// hours. Input, save, the move file back and the schedule's answer.
//
//   cd app && TZ=UTC flutter test test/weekend_season_blocks_ui_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/phone_move.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';

const _gb = TariffPlace(Country.gb,
    region: Region.greatBritain, placeName: 'London');

/// Economy 7 style own hours: 23:00–07:00 on weekdays.
const _week = Contract(
    kind: ContractKind.timeOfUse,
    blocks: [HourBlock(23 * 60, 7 * 60)],
    currency: 'GBP');

void _prefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(const {});
}

/// The contract fields with [start]; [now] reads what was entered.
Future<Contract Function()> _fields(WidgetTester t, Contract start,
    {bool showPrices = false}) async {
  var c = start;
  await t.pumpWidget(MaterialApp(
      home: Scaffold(
          body: SingleChildScrollView(
              child: StatefulBuilder(
                  builder: (context, set) => ContractFields(
                      value: c,
                      place: _gb,
                      currency: 'GBP',
                      offersDynamic: false,
                      showPrices: showPrices,
                      onChanged: (v) => set(() => c = v!)))))));
  return () => c;
}

Future<void> _tap(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  await t.tap(f);
  await t.pump();
  // What comes with it opens in 300 ms.
  await t.pump(const Duration(milliseconds: 400));
}

/// Picks [minute] in the hour menu [key], as a tap on its entry does.
Future<void> _pick(WidgetTester t, String key, int minute) async {
  final f = find.byKey(ValueKey(key));
  await t.ensureVisible(f);
  t.widget<DropdownMenu<int>>(f).onSelected!(minute);
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  setUp(() {
    useLanguage(AppLanguage.en);
    weekendBlocksEnabled = true;
    seasonBlocksEnabled = true;
  });
  tearDown(() {
    weekendBlocksEnabled = kWeekendBlocks;
    seasonBlocksEnabled = kSeasonBlocks;
  });

  test('both switches are on', () {
    expect(kWeekendBlocks, isTrue);
    expect(kSeasonBlocks, isTrue);
  });

  group('weekend', () {
    testWidgets('own weekend hours: entered, then the schedule follows them',
        (t) async {
      final now = await _fields(t, _week);
      expect(find.text(S.weekendEigenUren), findsOneWidget);
      expect(find.byKey(const ValueKey('weekend_blok0_van')), findsNothing);
      await _tap(t, 'weekend_eigen_uren');
      expect(find.byKey(const ValueKey('weekend_blok0_van')), findsOneWidget);
      // Only one time set: nothing stored yet.
      await _pick(t, 'weekend_blok0_van', 0);
      expect(now().weekendBlocks, isEmpty);
      await _pick(t, 'weekend_blok0_tot', 12 * 60);
      expect(now().weekendBlocks, [const HourBlock(0, 12 * 60)]);
      // A second weekend block, with the same rows as the week's.
      await _tap(t, 'weekend_extra_blok');
      await _pick(t, 'weekend_blok1_van', 20 * 60);
      await _pick(t, 'weekend_blok1_tot', 0);
      expect(now().weekendBlocks,
          [const HourBlock(0, 12 * 60), const HourBlock(20 * 60, 1440)]);
      // The week's own hours stay as they were.
      expect(now().blocks, _week.blocks);
      expect(now().preset, isNull);

      final s = scheduleFor(now(), _gb, currency: 'GBP')!;
      // Saturday 12 December 2026.
      expect(s.bandAt(DateTime(2026, 12, 12, 10)), Band.offPeak);
      expect(s.bandAt(DateTime(2026, 12, 12, 15)), Band.peak);
      expect(s.bandAt(DateTime(2026, 12, 12, 21)), Band.offPeak);
      // Thursday 10 December 2026: the week's hours.
      expect(s.bandAt(DateTime(2026, 12, 10, 10)), Band.peak);
      expect(s.bandAt(DateTime(2026, 12, 10, 23, 30)), Band.offPeak);
    });

    testWidgets('a weekend block can go again; off forgets them all',
        (t) async {
      final now = await _fields(
          t,
          _week.copyWith(weekendBlocks: const [
            HourBlock(0, 12 * 60),
            HourBlock(20 * 60, 1440),
          ]));
      // Stored hours: the section is open at once.
      expect(find.byKey(const ValueKey('weekend_blok1_van')), findsOneWidget);
      await _tap(t, 'weekend_blok0_weg');
      expect(now().weekendBlocks, [const HourBlock(20 * 60, 1440)]);
      expect(now().blocks, _week.blocks);
      await _tap(t, 'weekend_eigen_uren');
      expect(now().weekendBlocks, isEmpty);
      expect(find.byKey(const ValueKey('weekend_blok0_van')), findsNothing);
      expect(now().blocks, _week.blocks);
    });

    testWidgets('cheap all weekend: no own weekend hours', (t) async {
      final now = await _fields(
          t, _week.copyWith(weekendBlocks: const [HourBlock(0, 12 * 60)]));
      await _tap(t, 'weekend_goedkoop');
      expect(now().weekendCheap, isTrue);
      expect(now().weekendBlocks, isEmpty);
      expect(find.byKey(const ValueKey('weekend_eigen_uren')), findsNothing);
    });
  });

  group('summer and winter', () {
    testWidgets('months and their own hours: entered, then the schedule '
        'follows them', (t) async {
      final now = await _fields(t, _week);
      expect(find.text(S.seizoenEigenUren), findsOneWidget);
      expect(find.byKey(const ValueKey('seizoen_maand_7')), findsNothing);
      await _tap(t, 'seizoen_eigen_uren');
      expect(find.text(S.seizoenMaanden), findsOneWidget);
      expect(find.text(S.maandNaam(7)), findsOneWidget);
      for (final m in [4, 5, 6, 7, 8, 9]) {
        await _tap(t, 'seizoen_maand_$m');
      }
      // A second tap takes a month away again.
      await _tap(t, 'seizoen_maand_9');
      expect(now().seasonMonths, [4, 5, 6, 7, 8]);
      await _pick(t, 'seizoen_blok0_van', 0);
      await _pick(t, 'seizoen_blok0_tot', 8 * 60);
      expect(now().seasonBlocks, [const HourBlock(0, 8 * 60)]);
      expect(now().blocks, _week.blocks);

      final s = scheduleFor(now(), _gb, currency: 'GBP')!;
      // Wednesday 1 July 2026: the summer hours.
      expect(s.bandAt(DateTime(2026, 7, 1, 23, 30)), Band.peak);
      expect(s.bandAt(DateTime(2026, 7, 1, 7, 30)), Band.offPeak);
      // Tuesday 1 December 2026 (and September, taken away): the week's.
      expect(s.bandAt(DateTime(2026, 12, 1, 23, 30)), Band.offPeak);
      expect(s.bandAt(DateTime(2026, 12, 1, 7, 30)), Band.peak);
      expect(s.bandAt(DateTime(2026, 9, 1, 23, 30)), Band.offPeak);
    });

    testWidgets('off forgets the months and their hours', (t) async {
      final now = await _fields(
          t,
          _week.copyWith(
              seasonBlocks: const [HourBlock(0, 8 * 60)],
              seasonMonths: const [6, 7, 8]));
      final july = t.widget<FilterChip>(
          find.byKey(const ValueKey('seizoen_maand_7')));
      expect(july.selected, isTrue);
      await _tap(t, 'seizoen_eigen_uren');
      expect(now().seasonBlocks, isEmpty);
      expect(now().seasonMonths, isEmpty);
      expect(find.byKey(const ValueKey('seizoen_maand_7')), findsNothing);
    });
  });

  testWidgets('a typed price keeps the weekend and season hours',
      (t) async {
    final start = _week.copyWith(
        weekendBlocks: const [HourBlock(0, 12 * 60)],
        seasonBlocks: const [HourBlock(0, 8 * 60)],
        seasonMonths: const [6, 7, 8]);
    final now = await _fields(t, start, showPrices: true);
    final field = find.byKey(const ValueKey('prijs_peak'));
    await t.ensureVisible(field);
    await t.enterText(field, '0.30');
    await t.pump();
    expect(now().prices[Band.peak], closeTo(0.30, 1e-9));
    expect(now().weekendBlocks, start.weekendBlocks);
    expect(now().seasonBlocks, start.seasonBlocks);
    expect(now().seasonMonths, start.seasonMonths);
  });

  group('only where they apply', () {
    testWidgets('not with one price, hourly prices or a known tariff',
        (t) async {
      for (final c in [
        const Contract(kind: ContractKind.single, currency: 'GBP'),
        const Contract(kind: ContractKind.dynamic, currency: 'GBP'),
        const Contract(kind: ContractKind.unknown, currency: 'GBP'),
        Contract(
            kind: ContractKind.timeOfUse,
            preset: presetsFor(_gb).first.id,
            currency: 'GBP'),
      ]) {
        await _fields(t, c);
        expect(find.byKey(const ValueKey('weekend_eigen_uren')), findsNothing,
            reason: '$c');
        expect(find.byKey(const ValueKey('seizoen_eigen_uren')), findsNothing,
            reason: '$c');
      }
    });

    testWidgets('not before the own hours have a block', (t) async {
      await _fields(t, const Contract(kind: ContractKind.timeOfUse));
      expect(find.byKey(const ValueKey('weekend_eigen_uren')), findsNothing);
      expect(find.byKey(const ValueKey('seizoen_eigen_uren')), findsNothing);
    });

    testWidgets('switched off: not asked, and the year follows the week',
        (t) async {
      weekendBlocksEnabled = false;
      seasonBlocksEnabled = false;
      const c = Contract(
          kind: ContractKind.timeOfUse,
          blocks: [HourBlock(23 * 60, 7 * 60)],
          weekendBlocks: [HourBlock(0, 12 * 60)],
          seasonBlocks: [HourBlock(0, 8 * 60)],
          seasonMonths: [7],
          currency: 'GBP');
      await _fields(t, c);
      expect(find.byKey(const ValueKey('weekend_eigen_uren')), findsNothing);
      expect(find.byKey(const ValueKey('seizoen_eigen_uren')), findsNothing);
      final s = scheduleFor(c, _gb, currency: 'GBP')!;
      expect(s.bandAt(DateTime(2026, 12, 12, 10)), Band.peak);
      expect(s.bandAt(DateTime(2026, 7, 1, 23, 30)), Band.offPeak);
    });
  });

  test('saved, moved to a new phone and back: the same hours', () async {
    _prefs();
    final c = _week.copyWith(
        weekendBlocks: const [HourBlock(0, 12 * 60)],
        seasonBlocks: const [HourBlock(0, 8 * 60)],
        seasonMonths: const [4, 5, 6, 7, 8, 9]);
    final s = Settings(
        country: Country.gb, placeName: 'London', lat: 51.5, lon: -0.1)
      ..contract = c;
    await s.save();
    final saved = (await Settings.load())!.contract!;
    expect(saved.weekendBlocks, c.weekendBlocks);
    expect(saved.seasonBlocks, c.seasonBlocks);
    expect(saved.seasonMonths, c.seasonMonths);

    final file = await buildPhoneMoveFile(note: 'n');
    // A new phone.
    _prefs();
    expect(await Settings.load(), isNull);
    await applyPhoneMove(readPhoneMoveFile(file));
    final back = (await Settings.load())!;
    expect(back.contract!.weekendBlocks, c.weekendBlocks);
    expect(back.contract!.seasonBlocks, c.seasonBlocks);
    expect(back.contract!.seasonMonths, c.seasonMonths);
    final sched = scheduleFor(back.contract, back.tariffPlace,
        currency: back.currency)!;
    expect(sched.bandAt(DateTime(2026, 12, 12, 10)), Band.offPeak);
    expect(sched.bandAt(DateTime(2026, 7, 1, 7, 30)), Band.offPeak);
  });

  test('another weekend or season hours count as another way of paying',
      () async {
    _prefs();
    final s = Settings(
        country: Country.gb, placeName: 'London', lat: 51.5, lon: -0.1)
      ..contract = _week;
    await s.save();
    s.contractSince = null;
    s.contract = _week.copyWith(weekendBlocks: const [HourBlock(0, 12 * 60)]);
    await s.save();
    expect(s.contractSince, isNotNull);
    s.contractSince = null;
    s.contract = s.contract!.copyWith(seasonMonths: const [7]);
    await s.save();
    expect(s.contractSince, isNotNull);
  });
}
