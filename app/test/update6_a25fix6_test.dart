// a25fix6 (25-expert logic audit, 22 Nov 2026): money, netting and the
// Settings model. Each test failed before the fix.
import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/regelboek.dart' show debugIgnoreShelfLife;
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/price_notices.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/setup_fields.dart';

Settings _de({OwnTariff? own, Contract? contract, Country c = Country.de}) =>
    Settings(
        country: c,
        placeName: c == Country.be ? 'Brussel / Bruxelles' : 'Frankfurt am Main',
        lat: 50.1,
        lon: 8.7,
        ownTariff: own,
        contract: contract);

Contract _tou(Map<Band, double> prices) => Contract(
    kind: ContractKind.timeOfUse,
    blocks: const [HourBlock(22 * 60, 6 * 60)],
    prices: prices,
    currency: 'EUR');

Settings _nc() => Settings(
    country: Country.world,
    placeName: 'Charlotte',
    lat: 35.2,
    lon: -80.8,
    placeCc: 'US',
    placeAdm: 'US-NC',
    placeTz: 'America/New_York')
  ..nettingSaid = true;

Settings _nv() => Settings(
    country: Country.world,
    placeName: 'Reno',
    lat: 39.5,
    lon: -119.8,
    placeCc: 'US',
    placeAdm: 'US-NV',
    placeTz: 'America/Los_Angeles')
  ..nettingSaid = true;

/// Cluster kappa (29 November 2026): a home on Michigan's old net
/// metering (old-us-mi, until 8 May 2029).
Settings _mi() => Settings(
    country: Country.world,
    placeName: 'Detroit',
    lat: 42.3,
    lon: -83.1,
    placeCc: 'US',
    placeAdm: 'US-MI',
    placeTz: 'America/Detroit',
    legacyNetting: true);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  group('e2e-1: one gap for timing and money', () {
    test('own price under export, bands above it: money, not quiet', () {
      final s = _de(
          own: const OwnTariff(price: 0.07, export: 0.08, currency: 'EUR'),
          contract: _tou({Band.peak: 0.40, Band.offPeak: 0.25}));
      expect(s.savings.gap?.low, closeTo(0.17, 1e-9));
      expect(s.timingQuiet, isFalse);
      expect(s.timingQuiet, s.savingsAt(null).none == NoMoney.noGain);
    });

    // Audit of 9 December 2026, error 4 (10 December 2026): no gain on
    // the sun, but the bands still differ: not quiet, the plan on the
    // price alone (the cheap band costs no more than a kWh of own sun).
    test('every band at or under export: no gain, the plan on the price',
        () {
      final s = _de(
          own: const OwnTariff(price: 0.40, export: 0.08, currency: 'EUR'),
          contract: _tou({Band.peak: 0.08, Band.offPeak: 0.07}));
      expect(s.savings.none, NoMoney.noGain);
      expect(s.timingQuiet, isFalse);
      expect(s.planOnPriceOnly, isTrue);
    });

    test('night under export, peak above: no gain on the sun, but the '
        'cheap hours still matter, so Today keeps a plan on the price', () {
      final s = _de(
          own: const OwnTariff(price: 0.40, export: 0.08, currency: 'EUR'),
          contract: _tou({Band.peak: 0.40, Band.offPeak: 0.07}));
      expect(s.savings.none, NoMoney.noGain);
      expect(s.timingQuiet, isFalse);
      expect(s.planOnPriceOnly, isTrue);
    });

    test('feed-in costs abroad are left out for timing too', () {
      // Moved from NL to BE with feed-in costs stored: price 0.20 = export
      // 0.20; the costs only count in NL.
      final s = _de(
          c: Country.be,
          own: const OwnTariff(
              price: 0.20, export: 0.20, exportCost: 0.10, currency: 'EUR'));
      expect(s.savings.none, NoMoney.noGain);
      expect(s.ownUseSavesNothing, isTrue);
    });
  });

  group('e2e-2: a regional end of netting', () {
    // Rule book, 29 November 2026: North Carolina's end closes Rider NM,
    // not netting: existing homes move to Rider NMB, which still nets
    // (everyone-nets-us-nc, ends_for_new_only). Cluster kappa (29 November
    // 2026): Nevada's end was for new northern customers only (NMR-405
    // "closed to new customers as of October 1, 2025"): no notice there
    // either. The notice path is checked with an old scheme that ends
    // (Wallonia, below; Michigan here).
    test('Nevada after "Klopt": no notice, who was in keeps netting', () async {
      final s = _nv()..hasPanels = true;
      expect(nettingEndFor(s, DateTime(2025, 10, 1)), isNull);
      expect(nettingEndedApplies(s, DateTime(2025, 10, 1)), isFalse);
      expect(await nettingEndedDue(s, today: DateTime(2025, 10, 1)), isFalse);
    });

    test('Michigan\'s old net metering ends: the notice on 9 May 2029',
        () async {
      debugIgnoreShelfLife = true;
      try {
        final s = _mi()..hasPanels = true;
        expect(nettingEndedApplies(s, DateTime(2029, 5, 8)), isFalse);
        expect(nettingEndFor(s, DateTime(2029, 5, 9)), DateTime(2029, 5, 9));
        expect(nettingEndedApplies(s, DateTime(2029, 5, 9)), isTrue);
        expect(await nettingEndedDue(s, today: DateTime(2029, 5, 9)), isTrue);
        expect(nettingEndedApplies(s, DateTime(2029, 7, 15)), isFalse);
        // Not without the old scheme.
        expect(
            nettingEndedApplies(
                _mi()
                  ..hasPanels = true
                  ..legacyNetting = false,
                DateTime(2029, 5, 9)),
            isFalse);
      } finally {
        debugIgnoreShelfLife = false;
      }
    });

    test('North Carolina after "Klopt": no notice, NMB still nets', () async {
      final s = _nc()..hasPanels = true;
      expect(nettingEndFor(s, DateTime(2027, 1, 1)), isNull);
      expect(nettingEndedApplies(s, DateTime(2027, 1, 1)), isFalse);
      expect(await nettingEndedDue(s, today: DateTime(2027, 1, 1)), isFalse);
    });

    test('closing it: not due again', () async {
      SharedPreferences.setMockInitialValues({});
      debugIgnoreShelfLife = true;
      try {
        final s = _mi()..hasPanels = true;
        expect(await nettingEndedDue(s, today: DateTime(2029, 5, 10)), isTrue);
        await withClock(Clock.fixed(DateTime.utc(2029, 5, 10, 15)), () async {
          await closeNettingEnded(s, today: DateTime(2029, 5, 10));
        });
        final again = _mi()..hasPanels = true;
        expect(await nettingEndedDue(again, today: DateTime(2029, 5, 11)),
            isFalse);
      } finally {
        debugIgnoreShelfLife = false;
      }
    });

    test('a closed scheme ended (Wallonia, 2031): the notice', () {
      debugIgnoreShelfLife = true;
      try {
        final s = Settings(
            country: Country.be,
            placeName: 'Namur',
            lat: 50.47,
            lon: 4.87,
            placeRegion: Region.wallonia,
            legacyNetting: true);
        expect(nettingEndedApplies(s, DateTime(2030, 12, 31)), isFalse);
        expect(nettingEndedApplies(s, DateTime(2031, 1, 1)), isTrue);
      } finally {
        debugIgnoreShelfLife = false;
      }
    });
  });

  test('e2e-3: Florida, "Klopt" and an own tariff: quiet and no money', () {
    final s = Settings(
        country: Country.world,
        placeName: 'Miami',
        lat: 25.8,
        lon: -80.2,
        placeCc: 'US',
        placeAdm: 'US-FL',
        ownTariff:
            const OwnTariff(price: 0.15, export: 0.04, currency: 'USD'));
    s.nettingSaid = true;
    expect(s.nettingQuiet, isTrue);
    expect(s.savings.gap, isNull);
    expect(s.savings.none, NoMoney.netting);
    s.nettingSaid = false;
    expect(s.savings.gap?.low, closeTo(0.11, 1e-9));
  });

  group('money-1: a netted year stays netted after the scheme ended', () {
    setUp(() => debugIgnoreShelfLife = true);
    tearDown(() => debugIgnoreShelfLife = false);
    test('Wallonia 2030 seen in 2031', () {
      final later = withClock(
          Clock.fixed(DateTime(2031, 1, 2)),
          () => chooseSavings(Country.be, 'BE',
              region: Region.wallonia,
              legacyNetting: true,
              now: DateTime(2030, 12, 31, 12)));
      expect(later.none, NoMoney.netting);
    });
    test('Moldova 2027 seen in 2028', () {
      final later = withClock(
          Clock.fixed(DateTime(2028, 1, 2)),
          () => chooseSavings(Country.world, 'MD',
              legacyNetting: true, now: DateTime(2027, 12, 31, 12)));
      expect(later.none, NoMoney.netting);
    });
  });

  group('home', () {
    Settings base({bool home = true, Set<String>? ids}) => Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        someoneHome: home,
        applianceIds: ids ?? {'wasmachine', 'vaatwasser'});

    test('home-1: the week schedule decides the default moment', () {
      final week = base()
        ..timerMaxAheadHours = 24
        ..dishwasherMaxAheadHours = 24
        ..weekHome = [17, 17, 17, 17, 17, -1, -1];
      expect(week.defaultNotifyWhen, NotifyWhen.evening);
      // Without a schedule as before.
      expect((base()..timerMaxAheadHours = 24).defaultNotifyWhen,
          NotifyWhen.morning);
    });

    test('home-3: a washer without a timer waits too: words for several',
        () {
      final s = base(home: false, ids: {'wasmachine', 'wasdroger'})
        ..homecomingHour = null
        ..washerTimerKind = TimerKind.none;
      expect(s.emptyPlanText, S.alleenAlsThuis);
      // The dryer alone waits: its own words.
      s.washerTimerKind = TimerKind.readyIn;
      s.timerMaxAheadHours = 24;
      expect(s.emptyPlanText, S.drogerNaThuiskomst);
    });

    test('home-4: a homecoming hour outside 0..23 is not kept', () {
      final r =
          HomeRhythm.fromJson({'someoneHome': false, 'homecomingHour': -1});
      expect(r.homeOn(DateTime(2026, 11, 23)), isFalse);
      final r2 =
          HomeRhythm.fromJson({'someoneHome': false, 'homecomingHour': 30});
      expect(r2.homecomingOn(DateTime(2026, 11, 23)), isNull);
      final r3 =
          HomeRhythm.fromJson({'someoneHome': false, 'homecomingHour': 17});
      expect(r3.homecomingOn(DateTime(2026, 11, 23)), 17);
    });
  });

  group('appliances', () {
    Future<Settings> pump(WidgetTester t, {bool fold = true}) async {
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          applianceIds: {'wasmachine', 'vaatwasser'});
      s.timerReachConfirmed = false;
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: SingleChildScrollView(
        child: StatefulBuilder(
            builder: (c, setSt) => ApplianceTimerFields(
                s: s, foldDetails: fold, set: (ch) async => setSt(ch))),
      ))));
      return s;
    }

    testWidgets('appliances-2: "Zelfde timer" off confirms no reach',
        (t) async {
      final s = await pump(t);
      await t.ensureVisible(find.text(S.zelfdeTimerVaatwasser));
      await t.tap(find.text(S.zelfdeTimerVaatwasser));
      await t.pump();
      expect(s.dishwasherTimerKind, isNotNull);
      expect(s.timerReachConfirmed, isFalse);
    });

    testWidgets('appliances-3: chips for 18 and 20 hours', (t) async {
      await pump(t, fold: false);
      expect(find.widgetWithText(ChoiceChip, S.urenKort(18)), findsWidgets);
      expect(find.widgetWithText(ChoiceChip, S.urenKort(20)), findsWidgets);
    });

    test('appliances-3: a 20 h reach with a 19:00 evening: beyond', () {
      final now = DateTime.utc(2026, 6, 10, 17, 0); // 19:00 CEST
      const a = Appliance(
          id: 'wasmachine',
          peakKw: 2,
          programDuration: Duration(minutes: 112),
          peakDuration: Duration(minutes: 12),
          timerKind: TimerKind.readyIn,
          maxTimerAhead: Duration(hours: 18),
          timerStep: Duration(minutes: 60));
      final run = PlannedRun(
          appliance: a, startUtc: DateTime.utc(2026, 6, 11, 11, 0));
      expect(timerInstruction(run, now).beyondTimerRange, isTrue);
    });
  });

  test('settings-4: an older backup: this text is kept before the rescue',
      () async {
    final good = Settings(placeName: 'Utrecht', lat: 52.09, lon: 5.12);
    // A list with an odd entry is read without it; a slope that is a
    // text still breaks its field.
    final j = good.toJson()..['tiltDeg'] = 'x7';
    final raw = jsonEncode(j);
    SharedPreferences.setMockInitialValues({
      'settings_v1': raw,
      'settings_corrupt_backup': 'old text from months ago',
    });
    final s = await Settings.load();
    expect(s, isNotNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(Settings.corruptBackupKey),
        'old text from months ago');
    expect(prefs.getString(Settings.lastCorruptBackupKey), raw);
    expect(prefs.getString(Settings.lastCorruptBackupKey), contains('7'));
  });
}
