// Review 4 (internal notes), build agent r4-b2:
// #5 quiet hours, #12 program length in quarters and kWh per run,
// #16 the safe start notice and 'v': 1, #22 Settings "Stroom en prijs",
// #24 the act bold, labels above the price fields.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/config.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/day_inputs.dart' show offGridRunKwh;
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/sun_gain.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/content_width.dart';
import 'package:sunmoment/ui/safe_start_card.dart';
import 'package:sunmoment/ui/setup_fields.dart';

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void _freshPrefs([Map<String, Object> values = const {}]) {
  SharedPreferences.setMockInitialValues(values);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({});
}

/// A day of hours: the night (00–06) cheapest, 13–15 cheap-ish, 17–21
/// expensive, the rest normal.
List<PriceHour> _hours(DateTime day) => [
      for (var h = 0; h < 24; h++)
        PriceHour(
          startUtc: placeToUtc(DateTime(day.year, day.month, day.day, h)),
          endUtc: placeToUtc(DateTime(day.year, day.month, day.day, h + 1)),
          mean: h < 6
              ? 10
              : h >= 13 && h < 16
                  ? 40
                  : h >= 17 && h < 21
                      ? 200
                      : 100,
          rank: h < 6
              ? PriceRank.cheap
              : h >= 17 && h < 21
                  ? PriceRank.expensive
                  : PriceRank.normal,
        ),
    ];

const _grey = DayPlan(
    verdict: DayVerdict.weinigZon,
    windowStartUtc: null,
    windowEndUtc: null,
    maxSurplusKw: 0,
    runs: []);

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('#5 quiet hours', () {
    test('22–07 holds across midnight, 13–15 within a day', () {
      const night = QuietHours(22, 7);
      expect(night.containsWall(DateTime(2026, 11, 9, 23)), isTrue);
      expect(night.containsWall(DateTime(2026, 11, 9, 2)), isTrue);
      expect(night.containsWall(DateTime(2026, 11, 9, 7)), isFalse);
      expect(night.containsWall(DateTime(2026, 11, 9, 21, 45)), isFalse);
      const noon = QuietHours(13, 15);
      expect(noon.containsWall(DateTime(2026, 11, 9, 14)), isTrue);
      expect(noon.containsWall(DateTime(2026, 11, 9, 15)), isFalse);
      expect(const QuietHours(7, 7).containsWall(DateTime(2026, 11, 9, 7)),
          isFalse);
    });

    test('the cheapest night is skipped when quiet; whole run outside', () {
      final day = DateTime(2026, 11, 9);
      final now = placeToUtc(DateTime(2026, 11, 9, 12));
      const washer = Appliance(
        id: 'wasmachine',
        peakKw: 2.0,
        programDuration: Duration(minutes: 120),
        peakDuration: Duration(minutes: 12),
        timerKind: TimerKind.readyIn,
        maxTimerAhead: Duration(hours: 24),
        timerStep: Duration(minutes: 60),
      );
      List<CheapRun> plan(QuietHours? quiet) => priceAdvice(
            hours: _hours(day),
            nextHours: _hours(DateTime(2026, 11, 10)),
            plan: _grey,
            appliances: const [washer],
            day: day,
            nowUtc: now,
            isToday: true,
            someoneHome: true,
            quiet: quiet,
          ).cheapest;
      final free = plan(null);
      expect(free, hasLength(1));
      expect(free.single.overnight, isTrue);
      final quiet = plan(const QuietHours(22, 7));
      expect(quiet, hasLength(1));
      final r = quiet.single;
      expect(r.overnight, isFalse);
      // Start, end and the timer's step all outside 22:00–07:00.
      expect(
          const QuietHours(22, 7).touches(r.startUtc,
              r.endUtc.add(timerSlackOf(washer))),
          isFalse);
      expect(placeTime(r.startUtc).hour, inInclusiveRange(12, 15));
    });

    test('settings: off by default, 22–07 when on, stored compatibly', () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      expect(s.quietHours, isFalse);
      expect(s.quietRange, isNull);
      expect(s.toJson().containsKey('quietHours'), isFalse);
      s.quietHours = true;
      expect(s.quietRange, const QuietHours(22, 7));
      s.quietFromHour = 21;
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.quietHours, isTrue);
      expect(back.quietFromHour, 21);
      expect(back.quietToHour, 7);
      // Settings from before: off, with the usual hours ready.
      final old = s.toJson()..remove('quietHours');
      final o = Settings.fromJson(old);
      expect(o.quietHours, isFalse);
      expect((o.quietFromHour, o.quietToHour), (22, 7));
      // Nonsense is ignored, not fatal.
      final odd = Settings.fromJson(s.toJson()
        ..['quietHours'] = {'on': true, 'from': 30, 'to': 'x'});
      expect((odd.quietFromHour, odd.quietToHour), (22, 7));
    });
  });

  group('#12 program length and kWh per run', () {
    test('the program goes in quarters; 3½ hours is possible', () {
      expect(Settings.programStep(112, up: true), 135);
      expect(Settings.programStep(112, up: false), 105);
      expect(Settings.programStep(195, up: true), 210);
      expect(Settings.programStep(30, up: false), 30);
      expect(Settings.programStep(480, up: true), 480);
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1)
        ..washerProgramMinutes = 210;
      final back = Settings.fromJson(s.toJson());
      expect(back.washerProgramMinutes, 210);
      expect(back.toAppliances().first.programDuration.inMinutes, 210);
    });

    test('kWh per run: planner, sun log and off-grid count the same', () {
      // As before: without the label's kWh for the dryer (kDryerLabelKwh,
      // on at the launch: decision H1; invalshoeken_groep_l_test.dart).
      dryerLabelKwhEnabled = false;
      addTearDown(() => dryerLabelKwhEnabled = kDryerLabelKwh);
      final s = Settings(
          placeName: 'Utrecht',
          lat: 52.1,
          lon: 5.1,
          applianceIds: {'wasmachine', 'vaatwasser', 'wasdroger'});
      var apps = {for (final a in s.toAppliances()) a.id: a};
      expect(planRunKwh(apps['wasmachine']!), kWasherRunKwh);
      expect(s.planContext().runKwh('wasdroger'), closeTo(2.0, 1e-9));
      s
        ..washerRunKwh = 0.3
        ..dishwasherRunKwh = 1.2
        ..dryerRunKwh = Settings.heatPumpDryerKwh;
      apps = {for (final a in s.toAppliances()) a.id: a};
      for (final (id, kwh) in [
        ('wasmachine', 0.3),
        ('vaatwasser', 1.2),
        ('wasdroger', Settings.heatPumpDryerKwh),
      ]) {
        expect(planRunKwh(apps[id]!), closeTo(kwh, 1e-9), reason: id);
        expect(s.planContext().runKwh(id), closeTo(kwh, 1e-9), reason: id);
        expect(offGridRunKwh(apps[id]!, s.planContext()), closeTo(kwh, 1e-9),
            reason: id);
      }
      // The heat-pump dryer heats less hard: it fits the sun more easily.
      expect(apps['wasdroger']!.peakKw, closeTo(0.4, 1e-9));
      // Stored and read back; nonsense is ignored.
      final back = Settings.fromJson(s.toJson());
      expect(back.washerRunKwh, 0.3);
      expect(back.dryerRunKwh, Settings.heatPumpDryerKwh);
      expect(
          Settings.fromJson(s.toJson()..['washerRunKwh'] = -1).washerRunKwh,
          isNull);
      // Back to the app's own figures.
      s
        ..washerRunKwh = null
        ..dishwasherRunKwh = null
        ..dryerRunKwh = null;
      apps = {for (final a in s.toAppliances()) a.id: a};
      expect(planRunKwh(apps['wasmachine']!), kWasherRunKwh);
      expect(s.planContext().runKwh('vaatwasser'), kDishwasherRunKwh);
      expect(apps['wasdroger']!.peakKw, Appliance.dryer.peakKw);
      expect(s.toJson().containsKey('washerRunKwh'), isFalse);
    });
  });

  group('#16 safe start', () {
    test("'v': 1 in settings_v1, and older readers' JSON still reads", () {
      final s = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1);
      expect(s.toJson()['v'], 1);
      final old = s.toJson()..remove('v');
      expect(Settings.fromJson(old).placeName, 'Utrecht');
    });

    test('the setting put back is told once, then not again', () async {
      final j = Settings(placeName: 'Utrecht', lat: 52.1, lon: 5.1).toJson()
        ..['panels'] = 'twaalf';
      _freshPrefs({'settings_v1': jsonEncode(j)});
      final s = await Settings.load();
      expect(s, isNotNull);
      expect(s!.panels, 10);
      expect(await Settings.resetField(), 'panels');
      expect(resetGroupName('panels'), S.grpDak);
      await Settings.markResetSeen();
      expect(await Settings.resetField(), isNull);
      // Still broken at the next start: not told again.
      await Settings.load();
      expect(await Settings.resetField(), isNull);
    });

    testWidgets('the card says which group, once', (t) async {
      var closed = false;
      await t.pumpWidget(_app(Scaffold(
          body: SafeStartCard(field: 'priceContract', onClose: () => closed = true))));
      expect(find.text(S.resetTitel), findsOneWidget);
      expect(find.text(S.resetTekst(S.stroomEnPrijs)), findsOneWidget);
      await t.tap(find.text(S.begrepen));
      expect(closed, isTrue);
    });
  });

  group('#24 large text and tablet', () {
    test('only the last sentence is the act', () {
      const nl = 'Nog te ver weg voor je timer. Stel hem in vanaf 13:00.';
      expect(nl.substring(ActionText.actStart(nl)),
          'Stel hem in vanaf 13:00.');
      // A Danish clock time is no sentence end.
      const da = 'For langt væk for din timer. Indstil den fra 13.00.';
      expect(da.substring(ActionText.actStart(da)), 'Indstil den fra 13.00.');
      expect(ActionText.actStart('Zet hem nu aan'), 0);
      const ja = 'タイマーにはまだ遠すぎます。13:00から設定してください。';
      expect(ja.substring(ActionText.actStart(ja)), '13:00から設定してください。');
      // In every language the two-sentence instruction splits.
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final text = s.timerVanaf('13:00', morgen: false);
        expect(ActionText.actStart(text), greaterThan(0), reason: l.name);
      }
    });

    testWidgets('the app bar title stands in the content column',
        (t) async {
      t.view.physicalSize = const Size(1200, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_app(Scaffold(
        appBar: ContentAppBar(AppBar(title: const Text('Titel'))),
        body: const ContentWidth(child: SizedBox.expand()),
      )));
      final title = t.getRect(find.text('Titel'));
      expect(title.left, greaterThanOrEqualTo((1200 - maxContentWidth) / 2));
      expect(t.takeException(), isNull);
    });
  });

  test('every new text is there in every language', () {
    for (final l in AppLanguage.values) {
      final s = Strings.of(l);
      for (final text in [
        s.stroomEnPrijs,
        s.zonnepanelenGeen,
        s.geenAuto,
        s.autoKort(1, 16),
        s.autoKort(3, 16),
        s.kwhPerBeurtVraag,
        s.kwhStandaard('0,65 kWh'),
        s.drogerSoortVraag,
        s.drogerCondens,
        s.drogerWarmtepomp,
        s.drogerWarmtepompSchatting('1,0 kWh'),
        s.stilleUrenUitleg,
        s.stilleUrenVan,
        s.stilleUrenTot,
        s.resetTitel,
        s.resetTekst(null),
        s.resetTekst('Apparaten'),
      ]) {
        expect(text.trim(), isNotEmpty, reason: l.name);
      }
      expect(s.resetTekst('XYZ'), contains('XYZ'));
      if (l != AppLanguage.nl) {
        expect(s.stroomEnPrijs, isNot(Strings.of(AppLanguage.nl).stroomEnPrijs),
            reason: l.name);
      }
    }
    expect(Country.dk.name, 'dk');
  });
}
