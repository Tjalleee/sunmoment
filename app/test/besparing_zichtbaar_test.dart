// "Iedereen moet kunnen besparen en zien hoeveel ze besparen" (2 November
// 2026): the kWh of the own sun for every household, money only where it
// is known, honest while netting, one tap to the own tariff, and the
// overview "Op eigen zon".
import 'helpers_box.dart';
import 'helpers_plan.dart';
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart' show kLastMonthOverview, lastMonthOverviewEnabled;
import 'package:sunmoment/ui/today/card_budget.dart';
import 'package:sunmoment/core/off_grid.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/sun_week.dart';
import 'package:sunmoment/core/weather_source.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/sun_log.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart';
import 'package:sunmoment/ui/settings_screen.dart';
import 'package:sunmoment/ui/today.dart';

const _eur = OwnTariff(price: 0.35, export: 0.08, currency: 'EUR');

Settings _de({OwnTariff? own}) => Settings(
    country: Country.de,
    placeName: 'Frankfurt am Main',
    lat: 50.1,
    lon: 8.7,
    ownTariff: own);

Settings _nl() =>
    Settings(country: Country.nl, placeName: 'Utrecht', lat: 52.1, lon: 5.1);

/// Sarajevo: no researched amount, the same clock as Amsterdam (Belgrade
/// nets since the research of 29 November 2026).
Settings _rs() => Settings(
    country: Country.world,
    placeName: 'Sarajevo',
    lat: 43.9,
    lon: 18.4,
    placeCc: 'BA',
    placeTz: 'Europe/Sarajevo');

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 50));
  }
}

Widget _app(Widget home) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: [
        for (final l in AppLanguage.values) Locale(l.languageCode, l.countryCode)
      ],
      locale: Locale(
          appLanguage.value.languageCode, appLanguage.value.countryCode),
      home: home,
    );

void _freshPrefs([Map<String, Object> async = const {}]) {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData(async);
}

/// r5-g (review 5, §5.1): on 3 November the month card would take the
/// week card's place below the week strip; closed, the week card is there.
const _octoberClosed = {'month_card_closed_v1': '2026-10'};

/// Kernflow A4: one card a day in the one box; the price invitation's
/// turn (it stood under the plan).
final _inviteTurn = <String, Object>{
  boxKey: boxTurnJson(BoxCard.tariffInvite),
};

Future<void> _today(WidgetTester t, Settings s, SunLog log,
    {Map<String, Object> prefs = const {}}) async {
  t.view.physicalSize = const Size(1080, 9000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  _freshPrefs(prefs);
  await t.runAsync(log.save);
  await t.pumpWidget(_app(TodayScreen(
    key: UniqueKey(),
    settings: s,
    weather: FakeWeatherSource(
        firstDayUtc: DateTime.utc(_nov3.year, _nov3.month, _nov3.day)),
  )));
  await _settle(t);
}

Future<void> _overview(WidgetTester t, Settings s, SunLog log,
    {bool together = false}) async {
  t.view.physicalSize = const Size(1080, 4000);
  t.view.devicePixelRatio = 2.5;
  addTearDown(t.view.reset);
  _freshPrefs();
  await t.pumpWidget(
      _app(SavingsScreen(settings: s, log: log, together: together)));
  await t.pumpAndSettle();
}

final _nov3 = DateTime(2026, 11, 3); // a Tuesday

Future<T> _at<T>(Future<T> Function() body) => withClock(
    Clock.fixed(
        placeToUtc(DateTime(_nov3.year, _nov3.month, _nov3.day, 9, 40))),
    body);

/// Monday 2 and Tuesday 3 November, and ten runs in October.
SunLog _log() => SunLog([
      for (var d = 10; d < 20; d++) '2026-10-$d|wasmachine',
      '2026-11-02|wasmachine',
      '2026-11-03|vaatwasser',
    ], null, 20.0);

/// Kernflow A3: the plan's figure is the last line of a run's "Waarom?".
Future<String> _planLine(WidgetTester t) async => (await planFigure(t))!;

void main() {
  setUp(() {
    usePlaceZone('Europe/Amsterdam');
    useLanguage(AppLanguage.nl);
  });
  tearDown(() => usePlaceZone(null));

  group('what a kWh is worth', () {
    test('worthOf: only with a gap, the low end, with its year', () {
      expect(worthOf(const SavingsChoice.none(NoMoney.unknown), 3), isNull);
      expect(worthOf(const SavingsChoice.none(NoMoney.netting), 3), isNull);
      expect(worthOf(const SavingsChoice.none(NoMoney.noGain), 3), isNull);
      expect(worthOf(const SavingsChoice.none(NoMoney.offGrid), 3), isNull);
      const g = SavingsChoice.gap(SavingsGap(0.1, 0.2, 'EUR', fromYear: 2027));
      expect(worthOf(g, 0), isNull);
      final w = worthOf(g, 3)!;
      expect(w.amount, closeTo(0.3, 1e-9));
      expect(w.currency, 'EUR');
      expect(w.fromYear, 2027);
      expect(w.own, isFalse);
      expect(
          worthOf(const SavingsChoice.gap(SavingsGap(0.27, 0.27, 'EUR'),
                  own: true), 1)!
              .own,
          isTrue);
    });

    test('moneyText: cents below 10, whole above, nothing for crumbs', () {
      expect(moneyText('EUR', 0.004), isNull);
      expect(moneyText('EUR', 0.24), '€\u00A00,24');
      expect(moneyText('EUR', 12.6), '€\u00A013');
      // The yen has no cents in daily use.
      expect(moneyText('JPY', 0.4), isNull);
      expect(moneyText('JPY', 31.2), contains('31'));
    });

    test('moneyNow: not while netting (the Netherlands until 2027)', () {
      _at(() async {
        expect(moneyNow(_nl().savings, 2, placeNow()), isNull);
        expect(moneyNow(_de().savings, 2, placeNow()), isNotNull);
        expect(moneyNow(_rs().savings, 2, placeNow()), isNull);
      });
    });

    test('monthTally: this month, housemates said', () {
      final m = monthTally([
        '2026-11-01|wasmachine',
        '2026-11-01|vaatwasser',
        '2026-11-02|wasmachine',
        '2026-10-31|wasmachine',
      ], [
        '2026-11-01|wasmachine',
        '2026-11-02|wasmachine',
      ], 2026, 11, (id) => id == 'wasmachine' ? 0.65 : 0.9);
      expect(m.runs, 3);
      expect(m.days, 2);
      expect(m.kwh, closeTo(2.2, 1e-9));
      expect(m.together, isTrue);
    });
  });

  group('the new texts in all languages', () {
    test('every language has them, with the numbers in', () {
      for (final l in AppLanguage.values) {
        final s = Strings.of(l);
        final texts = [
          s.zonKwh('1,6'),
          s.planScheelt('MONEY'),
          s.overzichtTitel,
          s.dezeWeek,
          s.dezeMaand,
          s.sindsBegin,
          s.waardVanaf('MONEY', 2027),
          s.overzichtUitleg(geld: true),
          s.overzichtUitleg(geld: false),
          s.overzichtSamen,
        ];
        for (final x in texts) {
          expect(x.trim(), isNotEmpty, reason: l.name);
        }
        expect(s.zonKwh('1,6'), contains('1,6'), reason: l.name);
        expect(s.planScheelt('MONEY'), contains('MONEY'), reason: l.name);
        expect(s.planScheelt('MONEY'), isNot(contains('kWh')),
            reason: l.name);
        expect(s.waardVanaf('MONEY', 2027),
            allOf(contains('MONEY'), contains('2027')),
            reason: l.name);
        expect(s.overzichtUitleg(geld: true),
            isNot(s.overzichtUitleg(geld: false)),
            reason: l.name);
        if (l != AppLanguage.nl) {
          expect(s.overzichtSamen, isNot(Strings.of(AppLanguage.nl).overzichtSamen),
              reason: l.name);
        }
      }
    });
  });

  group('Today: the plan says what it uses of the own sun', () {
    testWidgets('a known amount: one figure, the money', (t) async {
      await _at(() async {
        await _today(t, _de(), _log());
        final line = await _planLine(t);
        expect(line, startsWith('Dit plan scheelt je zo\'n €'));
        expect(line, isNot(contains('kWh')));
        expect(find.text(S.tariefUitnodiging), findsNothing);
      });
    });

    testWidgets('netting (NL until 2027): kWh, never money', (t) async {
      await _at(() async {
        await _today(t, _nl(), _log(), prefs: {
          ..._octoberClosed,
          // Kernflow A4: one card a day; the week card's turn.
          boxKey: boxTurnJson(BoxCard.week),
        });
        final line = await _planLine(t);
        expect(line, startsWith('Ongeveer'));
        expect(line, isNot(contains('€')));
        expect(find.text(S.tariefUitnodiging), findsNothing);
        // R6-B (review 6, §1.16): the number the app calls the saving,
        // in the fixed words.
        expect(line, contains('extra van je eigen dak door dit tijdstip'));
        // R8 #12: the week card has no kWh on Today any more (they live
        // in "Je besparing"): the count only.
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('zonweek_kaart')),
                matching: find.textContaining('kWh')),
            findsNothing);
      });
    });

    testWidgets('own tariff that nets without an end: no money anywhere',
        (t) async {
      await _at(() async {
        await _today(
            t,
            _de(
                own: const OwnTariff(
                    price: 0.35,
                    export: 0.08,
                    netMetering: true,
                    currency: 'EUR')),
            _log());
        expect(await _planLine(t), contains('kWh'));
        expect(find.textContaining('€'), findsNothing);
      });
    });

    testWidgets('no amount known: the invitation, closed for good', (t) async {
      usePlaceZone('Europe/Sarajevo');
      await _at(() async {
        await _today(t, _rs(), _log(), prefs: _inviteTurn);
        expect(await _planLine(t), isNot(contains('RSD')));
        expect(find.textContaining('RSD'), findsNothing);
        expect(find.text(S.tariefUitnodiging), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('tarief_niet_nu')));
        await _settle(t);
        expect(find.text(S.tariefUitnodiging), findsNothing);
        final stored = await t.runAsync(() =>
            SharedPreferencesAsync().getBool('tariff_invite_closed_v1'));
        expect(stored, isTrue);
        // Not the next day either.
        await _today(t, _rs(), _log(),
            prefs: {..._inviteTurn, 'tariff_invite_closed_v1': true});
        expect(find.text(S.tariefUitnodiging), findsNothing);
        expect(await planFigure(t), isNotNull);
      });
    });

    testWidgets('no amount known: the invitation on one day only',
        (t) async {
      usePlaceZone('Europe/Sarajevo');
      await _at(() async {
        // Shown today before: again today (the screen reloads).
        await _today(t, _rs(), _log(),
            prefs: {..._inviteTurn, 'tariff_invite_day_v1': '2026-11-03'});
        expect(find.text(S.tariefUitnodiging), findsOneWidget);
        // Shown on another day: not again.
        await _today(t, _rs(), _log(),
            prefs: {..._inviteTurn, 'tariff_invite_day_v1': '2026-11-02'});
        expect(find.text(S.tariefUitnodiging), findsNothing);
        expect(await planFigure(t), isNotNull);
      });
    });

    testWidgets('no amount known: one tap to the fields', (t) async {
      usePlaceZone('Europe/Sarajevo');
      await _at(() async {
        await _today(t, _rs(), _log(), prefs: _inviteTurn);
        await t.tap(find.byKey(const ValueKey('tarief_invullen')));
        await _settle(t);
        await t.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('tarief_prijs')), findsOneWidget);
        // Where to find it: the bill. R3-C (review 6, §7.8): one short
        // line under the field, the long question behind (i).
        expect(find.text(S.tariefStaatOp), findsWidgets);
        expect(find.byKey(const ValueKey('tarief_prijs_info')), findsOneWidget);
      });
    });

    testWidgets('off-grid: kWh, no money, no invitation', (t) async {
      usePlaceZone('Europe/Sarajevo');
      await _at(() async {
        final s = _rs()
          ..offGrid = const OffGrid(batteryKwh: 20, baseKwhPerDay: 0.5);
        await _today(t, s, _log());
        expect(find.textContaining('RSD'), findsNothing);
        expect(find.text(S.tariefUitnodiging), findsNothing);
        if (await planFigure(t) != null) {
          // R6-B (review 6, §9.1): what the runs take of what is over.
          expect(await _planLine(t), contains('kWh'));
          expect(await _planLine(t), isNot(contains('van je dak')));
        }
      });
    });

    testWidgets(
        'R6-B §1.3: a home battery without its size: kWh, the note under '
        'the plan, no money', (t) async {
      await _at(() async {
        final s = _de()..battery = BatteryKind.home;
        await _today(t, s, _log());
        expect(await planFigure(t), isNotNull);
        expect(await _planLine(t), contains('kWh'));
        expect(await _planLine(t), isNot(contains('€')));
        expect(find.byKey(const ValueKey('plan_batterij_notitie')),
            findsOneWidget);
        expect(find.text(S.batterijNotitie), findsOneWidget);
        expect(find.text(S.tariefUitnodiging), findsNothing);
      });
    });

    testWidgets('R6-B §1.3: with its size: counted with the battery',
        (t) async {
      await _at(() async {
        final s = _de()
          ..battery = BatteryKind.home
          ..homeBatteryKwh = 10;
        await _today(t, s, _log());
        // R3-I: review 6, §6.6 (R3-B): with its size the battery line is
        // the one line under the plan, instead of the kWh line.
        expect(await planFigure(t), isNull);
        expect(find.byKey(const ValueKey('plan_batterij')), findsOneWidget);
        expect(find.byKey(const ValueKey('plan_batterij_notitie')),
            findsNothing);
        // Never the old "stroom van je eigen panelen" for the whole run.
        expect(
            t.widget<Text>(find.byKey(const ValueKey('plan_batterij'))).data,
            isNot(contains('stroom van je eigen panelen')));
      });
    });

    testWidgets('a tap on the week card opens the overview', (t) async {
      await _at(() async {
        await _today(t, _nl(), _log(), prefs: _octoberClosed);
        await t.ensureVisible(find.byKey(const ValueKey('zonweek_kaart')));
        await t.tap(find.byKey(const ValueKey('zonweek_kaart')));
        await t.pumpAndSettle();
        expect(find.byType(SavingsScreen), findsOneWidget);
        expect(find.text(S.overzichtTitel), findsOneWidget);
      });
    });
  });

  group('the overview', () {
    testWidgets('a known amount: week, month, since the start', (t) async {
      await _at(() async {
        // The count is that of the overview without last month's card.
        lastMonthOverviewEnabled = false;
        addTearDown(() => lastMonthOverviewEnabled = kLastMonthOverview);
        await _overview(t, _de(), _log());
        expect(find.byKey(const ValueKey('overzicht_week')), findsOneWidget);
        expect(find.byKey(const ValueKey('overzicht_maand')), findsOneWidget);
        expect(find.byKey(const ValueKey('overzicht_begin')), findsOneWidget);
        // This week (and this month): 0.65 + 0.9 kWh; since the start 20.
        // R5-B (user test, 2): "gebruikt", not "van je dak" (that is the
        // sun at the run's own moment, in "Waarom dit moment?").
        expect(find.text(S.gebruiktKwh('1,6')), findsNWidgets(2));
        expect(find.text(S.gebruiktKwh('20')), findsOneWidget);
        // 20 kWh × the low end of Germany's range.
        final low = _de().savings.gap!.low;
        expect(find.text(S.maandBespaard(moneyText('EUR', 20 * low)!)),
            findsOneWidget);
        expect(find.textContaining('Dat scheelde je ongeveer\u00A0€'), findsNWidgets(3));
        expect(find.text(S.overzichtUitleg(geld: true)), findsOneWidget);
        expect(find.text(S.tariefUitnodiging), findsNothing);
        expect(find.text(S.overzichtSamen), findsNothing);
      });
    });

    testWidgets('the period titles are headings for a screen reader',
        (t) async {
      await _at(() async {
        await _overview(t, _de(), _log());
        for (final title in [S.dezeWeek, S.sindsBegin]) {
          expect(
              find.ancestor(
                  of: find.text(title).first,
                  matching: find.byWidgetPredicate(
                      (w) => w is Semantics && w.properties.header == true)),
              findsWidgets,
              reason: title);
        }
      });
    });

    testWidgets('the week card and the overview give one amount since the start',
        (t) async {
      // 20 kWh × €0,27 = €5,40: the week card said "€5" (whole units,
      // rounded), the overview "€5,40" (review of 6 November 2026).
      await _at(() async {
        final money = moneyText('EUR', 20 * 0.27)!;
        await _today(t, _de(own: _eur), _log(), prefs: _octoberClosed);
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('zonweek_kaart')),
                matching: find.textContaining(money)),
            findsOneWidget);
        await _overview(t, _de(own: _eur), _log());
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('overzicht_begin')),
                matching: find.textContaining(money)),
            findsOneWidget);
      });
    });

    testWidgets('own tariff: said so', (t) async {
      await _at(() async {
        // The count is that of the overview without last month's card.
        lastMonthOverviewEnabled = false;
        addTearDown(() => lastMonthOverviewEnabled = kLastMonthOverview);
        await _overview(t, _de(own: _eur), _log());
        expect(find.textContaining('(met jouw tarief)'), findsNWidgets(3));
      });
    });

    testWidgets('netting until 2027: honest, and what it is worth after',
        (t) async {
      await _at(() async {
        await _overview(t, _nl(), _log());
        // In the Netherlands it asks for feed-in costs (strategie-nl §4.4).
        expect(find.text(S.tariefSaldeertVraag), findsOneWidget);
        // Fixer 46 (r119): and a button that goes there.
        expect(find.byKey(const ValueKey('overzicht_waarom_tarief')),
            findsOneWidget);
        // What it is worth after netting: once, since the start.
        expect(find.textContaining('2027'), findsOneWidget);
        expect(
            find.descendant(
                of: find.byKey(const ValueKey('overzicht_begin')),
                matching: find.textContaining('2027')),
            findsOneWidget);
        expect(find.textContaining('Dat scheelde'), findsNothing);
      });
    });

    testWidgets('netting without an end: kWh only', (t) async {
      await _at(() async {
        await _overview(
            t,
            _de(
                own: const OwnTariff(
                    price: 0.35,
                    export: 0.08,
                    netMetering: true,
                    currency: 'EUR')),
            _log());
        expect(find.textContaining('€'), findsNothing);
        expect(find.text(S.tariefSaldeert), findsOneWidget);
        expect(find.text(S.overzichtUitleg(geld: false)), findsOneWidget);
      });
    });

    testWidgets('no amount known: kWh and the way to the tariff', (t) async {
      usePlaceZone('Europe/Sarajevo');
      await _at(() async {
        await _overview(t, _rs(), _log());
        expect(find.textContaining('RSD'), findsNothing);
        expect(find.text(S.gebruiktKwh('20')), findsOneWidget);
        expect(find.text(S.tariefUitnodiging), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('overzicht_tarief')));
        await t.pumpAndSettle();
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(find.byKey(const ValueKey('tarief_prijs')), findsOneWidget);
      });
    });

    testWidgets('off-grid: kWh only, nothing about money', (t) async {
      await _at(() async {
        final s = _de()
          ..offGrid = const OffGrid(batteryKwh: 10, baseKwhPerDay: 1);
        await _overview(t, s, _log());
        expect(find.textContaining('€'), findsNothing);
        expect(find.text(S.tariefUitnodiging), findsNothing);
        expect(find.byKey(const ValueKey('overzicht_waarom')), findsNothing);
        expect(find.text(S.zonKwh('20')), findsOneWidget);
      });
    });

    testWidgets('with housemates: said what counts', (t) async {
      await _at(() async {
        final log = _log()..mates['eigen_1@1a2b3c4d'] = ['2026-11-03|wasmachine'];
        await _overview(t, _de(), log, together: true);
        expect(find.text(S.overzichtSamen), findsOneWidget);
        // This week and this month alike.
        expect(find.text(S.maandBeurten(3, 2, samen: true)), findsNWidgets(2));
      });
    });

    testWidgets('fits in every language at 320 dp with large text',
        (t) async {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        await _at(() async {
          t.view.physicalSize = const Size(320, 2400);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          _freshPrefs();
          await t.pumpWidget(MediaQuery(
              data: const MediaQueryData(
                  size: Size(320, 2400), textScaler: TextScaler.linear(1.3)),
              child: _app(SavingsScreen(settings: _nl(), log: _log()))));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull, reason: l.name);
        });
      }
      useLanguage(AppLanguage.nl);
    });
  });
}
