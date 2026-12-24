// Kernflow round A (internal notes §8, 13 November
// 2026): only hiding, moving and switches.
//   A1 the core line on the welcome screen;
//   A2 seven switches (§7.1): off = gone, on = there;
//   A3 from Today to their group;
//   A4 everything through the one box (the pure rules:
//      kernflow_a_vak_test.dart);
//   A5 Settings in six groups (seven since 28 Nov 2026: help apart);
//   A6 the foot, and "Meer" at the top right;
//   §7.2 existing users keep what they had switched on.
import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/contract_check.dart' show showsContractCompare;
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/more_menu.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/icon_scale.dart' show SunSwitchTile;
import 'package:sunmoment/ui/settings/settings_group.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';
import 'package:sunmoment/ui/today/ask_cards.dart';
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/ui/top10_cards.dart';

import 'helpers_box.dart';
import 'helpers_plan.dart';

final _nov3 = DateTime(2026, 11, 3);

Future<T> _at<T>(DateTime day, Future<T> Function() body,
        {int hour = 9, int minute = 0}) =>
    withClock(
        Clock.fixed(
            placeToUtc(DateTime(day.year, day.month, day.day, hour, minute))),
        body);

Settings _utrecht({bool panels = true, Contract? contract}) => Settings(
    country: Country.nl,
    placeName: 'Utrecht',
    lat: 52.1,
    lon: 5.1,
    hasPanels: panels,
    panels: 12,
    contract: contract,
    applianceIds: {'wasmachine', 'vaatwasser'},
    timerMaxAheadHours: 24,
    timersConfirmed: true);

void _prefs([Map<String, Object> data = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(data);
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl', 'NL')],
      locale: const Locale('nl', 'NL'),
      home: home,
    );

Future<void> _settle(WidgetTester t, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _today(WidgetTester t, Settings s, DateTime day,
    {List<double> clouds = const [1.0, 1.0, 1.0]}) async {
  t.view.physicalSize = const Size(1080, 7000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  String? stored;
  ShiftLog.read = () async => stored;
  ShiftLog.write = (v) async => stored = v;
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(day.year, day.month, day.day),
        cloudFactorPerDay: clouds),
  )));
  await _settle(t);
}

Future<void> _settings(WidgetTester t, Settings s,
    {bool openTariff = false, bool openFull = false}) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  await t.pumpWidget(_app(
      SettingsScreen(settings: s, openTariff: openTariff, openFull: openFull)));
  await t.pumpAndSettle();
}

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
    _prefs();
  });
  tearDown(() {
    usePlaceZone(null);
    debugBoxTurn = null;
  });

  group('A1 the core line on the welcome screen', () {
    test('every language has its own line, without the app\'s name', () {
      final seen = <String, AppLanguage>{};
      for (final l in AppLanguage.values) {
        useLanguage(l);
        final title = S.welkomTitel;
        expect(title.trim(), isNotEmpty, reason: '$l');
        expect(title, isNot(contains('SunMoment')), reason: '$l');
        // The head of a screen: short enough for a phone.
        expect(title.length, lessThanOrEqualTo(50), reason: '$l: $title');
        final other = seen[title];
        // Only the two kinds of Portuguese share their line.
        if (other != null) {
          expect({other.languageCode, l.languageCode}, {'pt'},
              reason: '$l and $other: $title');
        }
        seen[title] = l;
      }
      useLanguage(AppLanguage.nl);
      expect(S.welkomTitel, 'Het beste moment voor je apparaten');
      useLanguage(AppLanguage.en);
      expect(S.welkomTitel, 'The best moment for your appliances');
    });
  });

  group('A2 the seven switches (§7.1)', () {
    // LAUNCH-FLAGS (16 November 2026): the share button, the battery
    // question and the facts are on at the launch; the tip card and the
    // weather card without panels stay off (lancering-vlaggen-2026-11.md).
    // The tests below start each from "off".
    test('the launch: three on, two off', () {
      expect(kDayShare, isTrue);
      expect(kBatteryAsk, isTrue);
      expect(kFacts, isTrue);
      expect(kTipCard, isFalse);
      expect(kSkyCardNoPanels, isFalse);
      expect([tipCardEnabled, skyCardNoPanelsEnabled], everyElement(isFalse));
      // What moved off Today (A3) is not on Today either, except the
      // yield card: back on Today since 24 November 2026 (owner).
      expect(kWeekProposalOnToday, isFalse);
      expect(kYesterdayOnToday, isTrue);
    });

    testWidgets('kDayShare: the share button in the day\'s card', (t) async {
      dayShareEnabled = false;
      addTearDown(() => dayShareEnabled = kDayShare);
      await _at(_nov3, () async {
        await _today(t, _utrecht(), _nov3);
        expect(find.byTooltip(S.deelKnop), findsNothing);
        dayShareEnabled = true;
        await _today(t, _utrecht(), _nov3);
        expect(find.byTooltip(S.deelKnop), findsOneWidget);
      });
    });

    testWidgets('kTipCard and kSkyCardNoPanels: without panels, one price',
        (t) async {
      addTearDown(() {
        tipCardEnabled = false;
        skyCardNoPanelsEnabled = false;
      });
      final s = _utrecht(
          panels: false, contract: const Contract(kind: ContractKind.single));
      await _at(_nov3, () async {
        await _today(t, s, _nov3);
        expect(find.byKey(const ValueKey('een_prijs')), findsOneWidget);
        expect(find.byKey(const ValueKey('tip_kaart')), findsNothing);
        expect(find.byKey(const ValueKey('zon_kaart')), findsNothing);
        tipCardEnabled = true;
        await _today(t, s, _nov3);
        expect(find.byKey(const ValueKey('tip_kaart')), findsOneWidget);
        expect(find.byKey(const ValueKey('zon_kaart')), findsNothing);
        skyCardNoPanelsEnabled = true;
        await _today(t, s, _nov3);
        expect(find.byKey(const ValueKey('zon_kaart')), findsOneWidget);
      });
    });

    testWidgets('kTipCard: with panels no tip card on a grey day', (t) async {
      addTearDown(() => tipCardEnabled = false);
      await _at(_nov3, () async {
        debugBoxTurn = BoxCard.tip;
        await _today(t, _utrecht(), _nov3, clouds: const [0.05, 0.05, 0.05]);
        expect(find.byKey(const ValueKey('tip_kaart')), findsNothing);
        _prefs();
        tipCardEnabled = true;
        await _today(t, _utrecht(), _nov3, clouds: const [0.05, 0.05, 0.05]);
        expect(find.byKey(const ValueKey('tip_kaart')), findsOneWidget);
      });
    });

    test('kBatteryAsk: the question card about a home battery', () {
      batteryAskEnabled = false;
      addTearDown(() => batteryAskEnabled = kBatteryAsk);
      final s = _utrecht()..openAsks.add(Settings.askBattery);
      expect(batteryAskDue(s), isFalse);
      expect(
          nextAsk(s, timeMatters: true, firstWeek: true), isNot(TodayAsk.battery));
      batteryAskEnabled = true;
      expect(batteryAskDue(s), isTrue);
      expect(nextAsk(s, timeMatters: true, firstWeek: true), TodayAsk.battery);
      // The answer stays where it was: nothing is lost with the switch off.
      expect(s.openAsks, contains(Settings.askBattery));
    });

    testWidgets('kFacts: the facts in Settings', (t) async {
      factsEnabled = false;
      addTearDown(() => factsEnabled = kFacts);
      final s = _utrecht();
      await _settings(t, s);
      expect(find.text(S.weetjesTitel(s.country)), findsNothing);
      // The timer help and the assumptions stay.
      expect(find.byKey(const ValueKey('timer_hulp_rij')), findsOneWidget);
      expect(find.byKey(const ValueKey('aannames_rij')), findsOneWidget);
      factsEnabled = true;
      await t.pumpWidget(const SizedBox());
      await _settings(t, s);
      expect(find.text(S.weetjesTitel(s.country)), findsOneWidget);
    });
  });

  group('A3 from Today to their group', () {
    testWidgets('Today: no "Per week", no kWh line, no netting line, no '
        'buttons in the foot', (t) async {
      await _at(_nov3, () async {
        await _today(t, _utrecht(), _nov3);
        expect(find.text(S.planVoor(isToday: true)), findsOneWidget);
        expect(find.text(S.perWeekKop), findsNothing);
        expect(find.text(S.voorstelAanpassen), findsNothing);
        expect(find.byKey(const ValueKey('plan_kwh')), findsNothing);
        expect(find.byKey(const ValueKey('saldering_link')), findsNothing);
        expect(find.byKey(const ValueKey('voet_overzicht')), findsNothing);
        expect(find.byKey(const ValueKey('voet_instellingen')), findsNothing);
        expect(find.text(S.kloptGisteren), findsNothing);
        // The foot keeps the weather source (review 7, fix 8: short,
        // the full credit one tap away).
        expect(find.text(S.weerKort), findsOneWidget);
        expect(find.text(S.dakVerwacht('\u0000', isToday: true)
                .split('\u0000')
                .first),
            findsNothing);
        // The kWh line is in the run's "Waarom?".
        final figure = await planFigure(t);
        expect(figure, isNotNull);
        expect(figure, contains('kWh'));
      });
    });

    testWidgets('Today without panels: no contract link, no grid hint',
        (t) async {
      final s = _utrecht(
          panels: false, contract: const Contract(kind: ContractKind.single));
      await _at(_nov3, () async {
        await _today(t, s, _nov3);
        expect(find.byKey(const ValueKey('een_prijs')), findsOneWidget);
        expect(find.byKey(const ValueKey('contract_vergelijk_open')),
            findsNothing);
        expect(find.byKey(const ValueKey('net_tip')), findsNothing);
      });
    });

    testWidgets('Settings: the contract check and the grid hint under '
        '"Stroom en prijs"', (t) async {
      final s = _utrecht(
          panels: false, contract: const Contract(kind: ContractKind.single));
      await _settings(t, s);
      final group = find.byKey(const ValueKey('groep_contract'));
      final link = find.descendant(
          of: group,
          matching: find.byKey(const ValueKey('contract_vergelijk_open')));
      expect(link, findsOneWidget);
      expect(
          find.descendant(
              of: group, matching: find.byKey(const ValueKey('net_tip'))),
          showsGridPeak(s) ? findsOneWidget : findsNothing);
      await t.ensureVisible(link);
      await t.tap(link);
      await t.pumpAndSettle();
      expect(find.byType(ContractCompareScreen), findsOneWidget);
      // With panels: only with kContractCheckAll (tester gamma, 30 Nov
      // 2026: on), and not while the home nets its export.
      await t.pumpWidget(const SizedBox());
      await _settings(t, _utrecht());
      expect(find.byKey(const ValueKey('contract_vergelijk_open')),
          showsContractCompare(_utrecht()) ? findsOneWidget : findsNothing);
      expect(showsContractCompare(_utrecht()), kContractCheckAll);
    });

    testWidgets('Settings: "Klopte gisteren?" under the panels\' details, '
        '"Hoe vaak per week" under the appliances', (t) async {
      // Review 9 #1 (R9B): the question only with the week proposal on.
      weekProposalOnTodayEnabled = true;
      addTearDown(() => weekProposalOnTodayEnabled = kWeekProposalOnToday);
      await _settings(t, _utrecht());
      // Where the card lives now (it shows itself only with something to
      // ask or to tell).
      final details = find.byKey(const ValueKey('panelen_details'));
      await t.ensureVisible(details);
      await t.tap(find.descendant(
          of: details, matching: find.byType(ListTile)).first);
      await t.pumpAndSettle();
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('groep2')),
              matching: find.byKey(const ValueKey('klopt_schatting'))),
          findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('groep3')),
              matching: find.byKey(const ValueKey('per_week_wasmachine'))),
          findsOneWidget);
      // Without panels there is no estimate to check.
      await t.pumpWidget(const SizedBox());
      await _settings(t, _utrecht(panels: false));
      expect(find.byKey(const ValueKey('klopt_schatting')), findsNothing);
    });

    testWidgets('the end of net metering: one message in the box in its '
        'last thirty days, closed for good', (t) async {
      final dec10 = DateTime(2026, 12, 10);
      final end = Country.nl.nettingEnds;
      if (end == null) return;
      await _at(dec10, () async {
        debugBoxTurn = BoxCard.nettingSoon;
        await _today(t, _utrecht(), dec10);
        final card = find.byKey(const ValueKey('saldering_bericht'));
        expect(card, findsOneWidget);
        expect(find.text(S.salderingStraks(end)), findsOneWidget);
        // In the one box, below the plan.
        expect(
            find.ancestor(of: card, matching: find.byType(OneNoticeCard)),
            findsOneWidget);
        await t.tap(find.byKey(const ValueKey('saldering_begrepen')));
        await _settle(t, 3);
        expect(card, findsNothing);
        // Not the next day either.
        await t.runAsync(boxNextDay);
        await _today(t, _utrecht(), dec10);
        expect(card, findsNothing);
        expect(find.text(S.salderingStraks(end)), findsNothing);
      });
      // Earlier than thirty days before: nothing.
      _prefs();
      await _at(_nov3, () async {
        debugBoxTurn = BoxCard.nettingSoon;
        await _today(t, _utrecht(), _nov3);
        expect(find.byKey(const ValueKey('saldering_bericht')), findsNothing);
      });
    });
  });

  group('A4 everything through the one box', () {
    testWidgets('one card a day: the question first, the week card another '
        'day', (t) async {
      final s = _utrecht()
        ..morningNotification = false
        ..openAsks.add(Settings.askNotify);
      _prefs({
        // A run on the sun yesterday: the week card has something to say.
        'sun_log_v2': jsonEncode({
          'own': ['2026-11-02|wasmachine'],
          'starts': {},
          'kwh': 1.0,
        }),
        'month_card_closed_v1': '2026-10',
      });
      await _at(_nov3, () async {
        await _today(t, s, _nov3);
        // One box, with the question; the week card waits.
        expect(find.byType(OneNoticeCard), findsOneWidget);
        expect(find.byKey(const ValueKey('vraag_melding')), findsOneWidget);
        expect(find.byKey(const ValueKey('zonweek_kaart')), findsNothing);
        final cards = find.descendant(
            of: find.byType(OneNoticeCard), matching: find.byType(Card));
        expect(cards, findsOneWidget);
        // The same after a reload on the same day.
        await _today(t, s, _nov3);
        expect(find.byKey(const ValueKey('vraag_melding')), findsOneWidget);
        expect(find.byKey(const ValueKey('zonweek_kaart')), findsNothing);
        // Closed: empty until tomorrow.
        await t.tap(find.byKey(const ValueKey('vraag_melding_sluiten')));
        await _settle(t, 4);
        expect(find.byKey(const ValueKey('vraag_melding')), findsNothing);
        expect(find.byKey(const ValueKey('zonweek_kaart')), findsNothing);
        await _today(t, s, _nov3);
        expect(find.byKey(const ValueKey('zonweek_kaart')), findsNothing);
      });
      // The next day: the week card.
      final nov4 = DateTime(2026, 11, 4);
      await _at(nov4, () async {
        await _today(t, s, nov4);
        expect(find.byKey(const ValueKey('vraag_melding')), findsNothing);
        expect(find.byKey(const ValueKey('zonweek_kaart')), findsOneWidget);
        // It stands in the box below the plan, not below the week strip.
        expect(
            find.ancestor(
                of: find.byKey(const ValueKey('zonweek_kaart')),
                matching: find.byType(OneNoticeCard)),
            findsOneWidget);
      });
    });

    testWidgets('the price invitation is a card in the box, not a line '
        'under the plan', (t) async {
      usePlaceZone('Europe/Belgrade');
      final s = Settings(
          country: Country.world,
          placeName: 'Belgrade',
          lat: 44.8,
          lon: 20.5,
          placeCc: 'RS',
          placeTz: 'Europe/Belgrade',
          applianceIds: {'wasmachine'},
          timerMaxAheadHours: 24,
          timersConfirmed: true);
      await _at(_nov3, () async {
        debugBoxTurn = BoxCard.tariffInvite;
        await _today(t, s, _nov3);
        final card = find.byKey(const ValueKey('tarief_uitnodiging'));
        if (s.savings.invite && s.currency != null) {
          expect(card, findsOneWidget);
          expect(
              find.ancestor(of: card, matching: find.byType(OneNoticeCard)),
              findsOneWidget);
        } else {
          expect(card, findsNothing);
        }
      });
    });
  });

  // Owner, 28 Nov 2026: seven, help a group of its own (internal notes).
  group('A5 Settings in seven groups', () {
    setUp(() => SettingsAccordion.debugAllOpen = false);
    tearDown(() => SettingsAccordion.debugAllOpen = true);

    const parts = [
      'groep0', 'groep1', 'groep2', 'groep3', 'groep4', 'groep5', 'groep6',
      'groep7', 'groep_contract', 'groep_thuis', 'groep_verhuis',
    ];

    bool isOpen(WidgetTester t, String key) =>
        t.getSize(find.byKey(ValueKey(key))).height > 140;

    Future<void> tapHeader(WidgetTester t, String key) async {
      final header = find
          .descendant(
              of: find.byKey(ValueKey(key)), matching: find.byType(ListTile))
          .first;
      await t.ensureVisible(header);
      await t.pumpAndSettle();
      await t.tap(header);
      await t.pumpAndSettle();
    }

    testWidgets('closed: seven cards in the order of §6, nothing else',
        (t) async {
      final s = _utrecht();
      await _settings(t, s);
      final titles = [
        S.grpPlaatsPanelen,
        S.stroomEnPrijs,
        S.grpApparaten,
        S.grpMeldingenThuis,
        S.grpApp,
        S.volledigTitel,
        S.grpHulp,
      ];
      expect(find.byType(SettingsGroupCard), findsNWidgets(7));
      double? above;
      for (var i = 0; i < 7; i++) {
        final card = find.byKey(ValueKey('hoofd${i + 1}'));
        expect(card, findsOneWidget);
        expect(isOpen(t, 'hoofd${i + 1}'), isFalse);
        expect(find.descendant(of: card, matching: find.text(titles[i])),
            findsOneWidget);
        final top = t.getTopLeft(card).dy;
        if (above != null) expect(top, greaterThan(above));
        above = top;
      }
      // The groups of before are inside, not on the closed screen.
      for (final key in parts) {
        expect(find.byKey(ValueKey(key)), findsNothing, reason: key);
      }
      // Each card says what is inside in one line.
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('hoofd1')),
              matching: find.textContaining('Utrecht')),
          findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('hoofd5')),
              // lux-4: the language and the look as chosen.
              matching: find.textContaining(S.themaSysteem)),
          findsOneWidget);
      expect(find.text(S.instellingenMeteenBewaard), findsOneWidget);
    });

    testWidgets('a group opens with its parts; the next one closes it',
        (t) async {
      await _settings(t, _utrecht());
      await tapHeader(t, 'hoofd4');
      expect(isOpen(t, 'hoofd4'), isTrue);
      final group = find.byKey(const ValueKey('hoofd4'));
      for (final key in ['groep5', 'groep_thuis']) {
        expect(find.descendant(of: group, matching: find.byKey(ValueKey(key))),
            findsOneWidget,
            reason: key);
      }
      // Each part has its heading; its own questions are open at once.
      expect(find.descendant(of: group, matching: find.text(S.meldingen)),
          findsOneWidget);
      expect(find.descendant(of: group, matching: find.text(S.grpThuisWeg)),
          findsOneWidget);
      expect(find.byKey(const ValueKey('weekrooster')), findsOneWidget);
      await tapHeader(t, 'hoofd3');
      expect(isOpen(t, 'hoofd3'), isTrue);
      expect(isOpen(t, 'hoofd4'), isFalse);
      final appliances = find.byKey(const ValueKey('hoofd3'));
      for (final key in ['groep3', 'groep4']) {
        expect(
            find.descendant(
                of: appliances, matching: find.byKey(ValueKey(key))),
            findsOneWidget,
            reason: key);
      }
      // The part with the group's own name has no second heading.
      expect(
          find.descendant(of: appliances, matching: find.text(S.grpApparaten)),
          findsOneWidget);
    });

    testWidgets('what belongs where (§6)', (t) async {
      SettingsAccordion.debugAllOpen = true;
      await _settings(t, _utrecht());
      const where = {
        'hoofd1': ['groep1', 'groep2'],
        'hoofd2': ['groep_contract'],
        'hoofd3': ['groep3', 'groep4'],
        'hoofd4': ['groep5', 'groep_thuis'],
        'hoofd5': ['groep0', 'groep_verhuis'],
        'hoofd6': ['groep6'],
        'hoofd7': ['groep7'],
      };
      for (final e in where.entries) {
        for (final key in e.value) {
          expect(
              find.descendant(
                  of: find.byKey(ValueKey(e.key)),
                  matching: find.byKey(ValueKey(key))),
              findsOneWidget,
              reason: '$key in ${e.key}');
        }
      }
      // Help and the full version: one part each, under the group's own
      // title, no second heading (as "Stroom en prijs").
      for (final (key, title) in [
        ('hoofd6', S.volledigTitel),
        ('hoofd7', S.grpHulp),
      ]) {
        expect(
            find.descendant(
                of: find.byKey(ValueKey(key)), matching: find.text(title)),
            findsOneWidget,
            reason: key);
      }
      // Every part of before is somewhere, once.
      for (final key in parts) {
        expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
      }
    });

    testWidgets('the links from Today open the right group', (t) async {
      await _settings(t, _utrecht(), openTariff: true);
      expect(isOpen(t, 'hoofd2'), isTrue);
      expect(find.byKey(const ValueKey('groep_contract')), findsOneWidget);
      expect(isOpen(t, 'hoofd1'), isFalse);
      await t.pumpWidget(const SizedBox());
      await _settings(t, _utrecht(), openFull: true);
      expect(isOpen(t, 'hoofd6'), isTrue);
      expect(find.byKey(const ValueKey('groep6')), findsOneWidget);
      expect(isOpen(t, 'hoofd2'), isFalse);
    });

    testWidgets('off-grid: no "Stroom en prijs", the off-grid part with the '
        'place and the panels', (t) async {
      SettingsAccordion.debugAllOpen = true;
      final s = _utrecht()
        ..offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 0.5);
      await _settings(t, s);
      expect(find.byKey(const ValueKey('hoofd2')), findsNothing);
      expect(
          find.descendant(
              of: find.byKey(const ValueKey('hoofd1')),
              matching: find.byKey(const ValueKey('groep_offgrid'))),
          findsOneWidget);
    });
  });

  group('A6 the foot, and "Meer" at the top right', () {
    testWidgets('"Meer" as a word: your saving and the tips', (t) async {
      await _at(_nov3, () async {
        await _today(t, _utrecht(), _nov3);
        final more = find.byKey(const ValueKey('overzicht_open'));
        expect(more, findsOneWidget);
        expect(find.descendant(of: more, matching: find.text(S.meerKnop)),
            findsOneWidget);
        // Review 7, fix 19: in the foot, where the thumb reaches it;
        // Settings stay in the bar at the top.
        expect(find.ancestor(of: more, matching: find.byType(AppBar)),
            findsNothing);
        expect(find.byTooltip(S.instellingen), findsOneWidget);
        expect(t.getCenter(more).dy,
            greaterThan(t.getCenter(find.text(S.vandaag).first).dy));
        await t.ensureVisible(more);
        await t.pumpAndSettle();

        await t.tap(more);
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('meer_besparing')), findsOneWidget);
        expect(find.text(S.overzichtTitel), findsOneWidget);
        expect(find.byKey(const ValueKey('meer_tips')), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('meer_besparing')));
        await _settle(t, 4);
        await t.pumpAndSettle();
        expect(find.byType(SavingsScreen), findsOneWidget);
      });
    });

    testWidgets('the tips are under "Meer", each with its source',
        (t) async {
      await _at(_nov3, () async {
        final s = _utrecht();
        await _today(t, s, _nov3);
        expect(find.byKey(const ValueKey('tip_kaart')), findsNothing);
        await t.tap(find.byKey(const ValueKey('overzicht_open')));
        await t.pumpAndSettle();
        await t.tap(find.byKey(const ValueKey('meer_tips')));
        await _settle(t, 4);
        await t.pumpAndSettle();
        expect(find.byType(TipsScreen), findsOneWidget);
        final tips = tipsFor(s);
        expect(tips, isNotEmpty);
        for (final tip in tips) {
          expect(find.byKey(ValueKey('tip_${tip.id.name}')), findsOneWidget);
          // Only tips for the appliances chosen.
          expect(s.applianceIds, contains(tip.appliance));
        }
        // Today's tip as the card it was, with "Doe ik".
        expect(find.byKey(const ValueKey('tip_kaart')), findsOneWidget);
      });
    });

    test('no tips without an appliance they are for', () {
      final s = _utrecht()..applianceIds = {};
      expect(tipsFor(s), isEmpty);
    });

    testWidgets('without panels and one price the first entry is the saving',
        (t) async {
      // P001-5: "Goedkope uren en tips" only where there are cheap hours;
      // one price all day has none.
      final s = _utrecht(
          panels: false, contract: const Contract(kind: ContractKind.single));
      await _at(_nov3, () async {
        await _today(t, s, _nov3);
        await t.tap(find.byKey(const ValueKey('overzicht_open')));
        await t.pumpAndSettle();
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('meer_besparing')),
                matching: find.text(S.overzichtTitel)),
            findsOneWidget);
        expect(find.text(S.goedkoopTitel), findsNothing);
      });
    });
  });

  group('§7.2 existing users keep what they had', () {
    Map<String, dynamic> fixture() =>
        jsonDecode(File('test/fixtures/opslag_build57.json').readAsStringSync())
            as Map<String, dynamic>;

    test('no key leaves settings_v1, no value changes (build 57)', () {
      final homes = fixture()['homes'] as Map;
      expect(homes, isNotEmpty);
      for (final e in homes.entries) {
        final raw = ((e.value as Map)['legacy'] as Map)['settings_v1'] as String;
        final before = jsonDecode(raw) as Map<String, dynamic>;
        final after = Settings.fromJson(before).toJson();
        for (final k in before.keys) {
          expect(after, contains(k), reason: '${e.key}: $k is gone');
          expect(jsonEncode(after[k]), jsonEncode(before[k]),
              reason: '${e.key}: $k changed');
        }
      }
    });

    test('what was switched on stays on', () {
      final s = _utrecht(
          contract: const Contract(
              kind: ContractKind.timeOfUse, blocks: [HourBlock(23 * 60, 7 * 60)]))
        ..morningNotification = true
        ..eveningNotification = true
        ..cheapNowNotification = true
        ..startNudge = true
        ..quietHours = true
        ..nudgeRhythm = NudgeRhythm.every
        ..battery = BatteryKind.home
        ..homeBatteryKwh = 10
        ..openAsks.add(Settings.askBattery);
      final back = Settings.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.morningNotification, isTrue);
      expect(back.eveningNotification, isTrue);
      expect(back.cheapNowNotification, isTrue);
      expect(back.startNudge, isTrue);
      expect(back.quietHours, isTrue);
      expect(back.nudgeRhythm, NudgeRhythm.every);
      expect(back.battery, BatteryKind.home);
      expect(back.homeBatteryKwh, 10);
      // A question that is hidden for 1.0 is not thrown away.
      expect(back.openAsks, contains(Settings.askBattery));
      expect(jsonEncode(back.toJson()), jsonEncode(s.toJson()));
    });

    testWidgets('and shows in Settings: both messages, the quiet hours, the '
        'home battery', (t) async {
      final homes = fixture()['homes'] as Map;
      final raw = ((homes['dk_uurprijzen_batterij_auto'] as Map)['legacy']
          as Map)['settings_v1'] as String;
      final s = Settings.fromJson(jsonDecode(raw) as Map<String, dynamic>)
        ..eveningNotification = true;
      usePlaceZone(s.tzName);
      await _settings(t, s);
      // "Meldingen en thuis" says both moments.
      final notify = find.byKey(const ValueKey('groep5'));
      expect(notify, findsOneWidget);
      // Kernflow B4: one switch and "Wanneer?"; both moments are the
      // fourth choice that only these people see (§7.2).
      expect(s.notifyWhen, NotifyWhen.both);
      expect(
          t
              .widget<SunSwitchTile>(find.byKey(const ValueKey('meldingen_aan')))
              .value,
          isTrue);
      expect(
          t.widget<ChoiceChip>(find.byKey(const ValueKey('wanneer_both'))).selected,
          isTrue);
      // The quiet hours and the home battery are where they were.
      expect(s.quietHours, isTrue);
      expect(find.byKey(const ValueKey('groep_thuis')), findsOneWidget);
      expect(s.battery, BatteryKind.home);
      expect(find.byKey(const ValueKey('thuisbatterij_vraag')), findsOneWidget);
    });

    testWidgets('the old store of the daily cards does no harm', (t) async {
      _prefs({
        'today_cards_v1':
            jsonEncode({'day': '2026-11-03', 'cards': ['week', 'tip']}),
      });
      await _at(_nov3, () async {
        await _today(t, _utrecht(), _nov3);
        expect(find.text(S.planVoor(isToday: true)), findsOneWidget);
        expect(t.takeException(), isNull);
      });
      // Left as it was: an older version can still read it.
      expect(await SharedPreferencesAsync().getString('today_cards_v1'),
          isNotNull);
    });
  });
}
