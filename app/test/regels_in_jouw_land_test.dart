// V6 "Regels in jouw land" (internal notes):
// for each of the ten countries (and Belgium's regions, Northern Ireland)
// the rules in force, what each says, and its source with the exact page.
// The Netherlands first: net metering ends on 1 January 2027, feed-in
// costs and the energy tax (app/regels/facts.json, internal notes
// teruglevering-wet-2027-2026-11-21.md). kRulesScreen is on.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/config.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart' show TariffPlace;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/rules_screen.dart';

/// The rules with no official page found (internal notes D5): they
/// say so instead of naming a source.
// plug-li got LKW's own page on 24 November 2026
// (internal notes).
// Rule book, 29 November 2026 (nacontrole.md): plug-fr (the government's
// answer to question 10336) and plug-be-wal (CWaPE) have their page now.
const _noOfficialPage = {'plug-nl'};

final _nov = DateTime(2026, 11, 23, 12);

List<RuleEntry> _rules(Country c,
        {Region? region, DateTime? now, String? tariffId}) =>
    rulesFor([?ruleWhere(c, region), ?ruleWhere(c)],
        TariffPlace(c, region: region),
        now: now ?? _nov,
        tariffId: tariffId);

/// Every place of the ten countries the screen can be for.
const _places = <(Country, Region?)>[
  (Country.nl, null),
  (Country.be, null),
  (Country.be, Region.flanders),
  (Country.be, Region.wallonia),
  (Country.be, Region.brussels),
  (Country.de, null),
  (Country.at, null),
  (Country.ch, null),
  (Country.li, null),
  (Country.lu, null),
  (Country.gb, Region.greatBritain),
  (Country.gb, Region.northernIreland),
  (Country.fr, null),
  (Country.dk, null),
];

/// What the screen lists on 23 November 2026, per place.
const _expected = <String, Set<String>>{
  'nl': {
    'gap-nl', 'national-netting-nl', 'nl-netting-ends', //
    'nl-feed-in-minimum', 'nl-feed-in-costs', 'nl-battery-tax', //
    'grid-peak-nl', 'plug-nl',
    // Free help, registering, tax, sharing and support (facts.json).
    'nl-register-before',
    'nl-no-vat-home',
  },
  // Review of 4 December 2026: plug-be is Flanders only.
  'be': {'gap-be',
    // Free help, registering, tax, sharing and support (facts.json).
    'be-complaint-help',
  },
  'be flanders': {'gap-be-vlg', 'net-billing-be-vlg', 'capacity-be-vlg', 'plug-be',
    // Free help, registering, tax, sharing and support (facts.json).
    'be-complaint-help',
    'be-vlg-share-surplus',
  },
  'be wallonia': {'gap-be-wal', 'old-be-wal', 'plug-be-wal',
    // Free help, registering, tax, sharing and support (facts.json).
    'be-complaint-help',
  },
  'be brussels': {'gap-be-bru', 'plug-be-bru',
    // Free help, registering, tax, sharing and support (facts.json).
    'be-complaint-help',
    'be-bru-share-surplus',
    'be-bru-register-after',
  },
  // Rule book gaps of 5 December 2026: EEG § 9 Abs. 2 and § 14a EnWG.
  'de': {
    'gap-de', 'de-negative-price-no-payment', 'plug-de', //
    'de-export-cap-60', 'de-14a-time-variable-grid',
    // Decided, from 1 January 2027 (shown with its date).
    'de-export-cap-50',
    // Persona audit F4: the old EEG payment above the price.
    'old-de-eeg-fixed',
    // Free help, registering, tax, sharing and support (facts.json).
    'de-complaint-help',
    'de-share-surplus',
    'de-register-after',
    'de-small-solar-tax-free',
    'de-feed-in-twenty-years',
  },
  'at': {'gap-at', 'capacity-at', 'plug-at',
    // Free help, registering, tax, sharing and support (facts.json).
    'at-complaint-help',
    'at-feed-in-tax-free',
    'at-share-surplus',
  },
  'ch': {'gap-ch', 'plug-ch',
    // Free help, registering, tax, sharing and support (facts.json).
    'ch-share-surplus',
    'ch-feed-in-market-hour',
  },
  // capacity-li: decided, from 1 January 2027 (shown with its date).
  'li': {'gap-li', 'plug-li', 'capacity-li'},
  'lu': {'gap-lu', 'capacity-lu', 'plug-lu',
    // Free help, registering, tax, sharing and support (facts.json).
    'lu-complaint-help',
    'lu-panel-support',
  },
  'gb greatBritain': {'gap-gb', 'gb-no-vat', 'plug-gb',
    // Free help, registering, tax, sharing and support (facts.json).
    'gb-complaint-help',
    'gb-register-after',
    'gb-small-solar-tax-free',
  },
  'gb northernIreland': {'gap-gb', 'gb-no-vat', 'plug-gb-nir',
    // Free help, registering, tax, sharing and support (facts.json).
    'gb-nir-complaint-help',
    'gb-nir-register-after',
    'gb-small-solar-tax-free',
  },
  'fr': {'gap-fr', 'plug-fr',
    // Free help, registering, tax, sharing and support (facts.json).
    'fr-complaint-help',
    'fr-share-surplus',
    'fr-register-before',
    'fr-small-solar-tax-free',
    'fr-feed-in-twenty-years',
  },
  'dk': {'gap-dk', 'plug-dk'},
};

String _key(Country c, Region? r) => r == null ? c.name : '${c.name} ${r.name}';

void _freshPrefs() {
  SharedPreferences.setMockInitialValues({});
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
}

Widget _app(Widget child, {double scale = 1}) => MaterialApp(
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [Locale('nl')],
      locale: const Locale('nl'),
      builder: (context, w) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: w!),
      home: child,
    );

void main() {
  setUp(() {
    useLanguage(AppLanguage.nl);
    _freshPrefs();
  });

  test('the screen is on in the release', () {
    expect(kRulesScreen, isTrue);
  });

  test('P059-0: only the tariff of the contract, with its holidays', () {
    Set<String> ids(Iterable<RuleEntry> r) => {for (final e in r) e.meta.id};
    final dubbel = _rules(Country.nl, tariffId: 'nl_dubbel');
    expect(ids(dubbel), containsAll(['nl_dubbel', 'nl']));
    expect(ids(_rules(Country.nl)), isNot(contains('nl_dubbel')));
    expect(ids(_rules(Country.nl)), isNot(contains('nl')));
    expect(
        ids(_rules(Country.be,
            region: Region.wallonia, tariffId: 'be_wal_bi')),
        contains('be_wal_bi'));
    // P059-1: Denmark's grid tariff has no places of its own; it is
    // listed where the contract plans with it.
    expect(ids(_rules(Country.dk, tariffId: 'dk_net')), contains('dk_net'));
    expect(ids(_rules(Country.dk)), isNot(contains('dk_net')));
    // Another tariff's id gives none of this place's.
    expect(ids(_rules(Country.nl, tariffId: 'be_wal_bi')),
        isNot(contains('be_wal_bi')));
  });

  test('fixer 57: the tariff says its cheap hours, from the rule book', () {
    final dubbel = _rules(Country.nl, tariffId: 'nl_dubbel')
        .firstWhere((e) => e.kind == RuleKind.tariff);
    final nl = ruleLines(dubbel).single;
    expect(nl, contains('23:00'));
    expect(nl, contains('07:00'));
    expect(nl, contains('weekend'));
    expect(nl, contains('feestdagen'));
    final bi = _rules(Country.be,
            region: Region.wallonia, tariffId: 'be_wal_bi')
        .firstWhere((e) => e.kind == RuleKind.tariff);
    final wal = ruleLines(bi).single;
    for (final h in ['22:00', '07:00', '11:00', '17:00']) {
      expect(wal, contains(h));
    }
  });

  group('every country', () {
    for (final (c, region) in _places) {
      final key = _key(c, region);
      test('$key: the rules in force, each with what it says and its page',
          () {
        final rules = _rules(c, region: region);
        expect({for (final e in rules) e.meta.id}, _expected[key],
            reason: key);
        // One savings amount and one plug-in rule everywhere (Belgium
        // without a region: no plug-in rule, as each region has its own).
        expect(rules.where((e) => e.kind == RuleKind.savings).length, 1,
            reason: key);
        expect(rules.where((e) => e.kind == RuleKind.plugIn).length,
            key == 'be' ? 0 : 1,
            reason: key);
        for (final e in rules) {
          final m = e.meta;
          final why = '$key ${m.id}';
          if (_noOfficialPage.contains(m.id)) {
            // D5: no page found; the screen says so in the user's words.
            expect(m.sourceUrl, isNull, reason: why);
            expect(m.sourceDoc, isNotNull, reason: why);
            expect(ruleSourceText(m), S.regelAlleenOnderzoek, reason: why);
          } else {
            expect(m.sourceUrl, startsWith('https://'), reason: why);
            // Without the rulebook's own English note about the sum.
            expect(ruleSourceText(m), isNot(contains('calculation')),
                reason: why);
            expect(ruleSourceText(m), isNot(contains('()')), reason: why);
            expect(m.sourceName, startsWith(ruleSourceText(m).split(' (').first),
                reason: why);
            if (!m.sourceName.contains('the range is')) {
              expect(ruleSourceText(m), m.sourceName, reason: why);
            }
            expect(m.sourceName, isNot(startsWith('Research')), reason: why);
          }
          expect(DateTime.tryParse(m.checked), isNotNull, reason: why);
          // What the rule says, except where its title says it all.
          if (e.kind != RuleKind.tariff && e.kind != RuleKind.holidays) {
            expect(ruleLines(e), isNotEmpty, reason: why);
            for (final l in ruleLines(e)) {
              expect(l.trim(), isNotEmpty, reason: why);
            }
          }
        }
      });
    }

    test('the savings amount is written with its currency', () {
      String line(Country c, {Region? region}) => ruleLines(_rules(c,
              region: region)
          .firstWhere((e) => e.kind == RuleKind.savings))
          .firstWhere((l) => l.contains('kWh'));
      expect(line(Country.nl), contains('€'));
      expect(line(Country.ch), contains('CHF'));
      expect(line(Country.gb, region: Region.greatBritain), contains('£'));
      expect(line(Country.dk), contains('kr'));
    });

    test('plug-in: up to, below, or only fixed by an installer', () {
      List<String> plug(Country c, {Region? region}) => ruleLines(
          _rules(c, region: region)
              .firstWhere((e) => e.kind == RuleKind.plugIn));
      expect(plug(Country.de), [S.regelStekkerTot(800)]);
      expect(plug(Country.ch), [S.regelStekkerTot(600)]);
      // Area 17: Austria and Liechtenstein also name the notice to the
      // grid operator (plug-at, plug-li notes).
      expect(plug(Country.at),
          [S.stekkerMinderDan(800), S.regelStekkerMelden]);
      expect(plug(Country.li), [S.regelStekkerTot(600), S.regelStekkerMelden]);
      expect(plug(Country.dk), [S.stekkerAlleenVast]);
      expect(plug(Country.gb, region: Region.northernIreland),
          [S.stekkerAlleenVast]);
      // Fixer 58 (review 146): Flanders allows 800 W and more once
      // registered, so it names that step, never "less than". Fixer 59
      // (r147, r150, this round) gave plug-be its own line on the rules
      // screen, which names the digital meter as well (see the Belgian
      // test below); stekkerAanmeldenVanaf stays for the setup screen.
      expect(plug(Country.be, region: Region.flanders),
          [S.regelStekkerVlaanderen(800)]);
      for (final l in AppLanguage.values) {
        useLanguage(l);
        expect(S.stekkerAanmeldenVanaf(800), contains('800'), reason: l.name);
      }
      useLanguage(AppLanguage.nl);
    });

    test('capacity: Flanders and Austria on the peak, Luxembourg on power',
        () {
      String cap(Country c, {Region? region}) => ruleLines(
              _rules(c, region: region)
                  .firstWhere((e) => e.kind == RuleKind.capacity))
          .last;
      expect(cap(Country.be, region: Region.flanders), S.regelPiekKwartier);
      expect(cap(Country.at), S.regelPiekKwartier);
      expect(cap(Country.lu), S.regelPiekVermogen);
      // Austria's starts later: the screen says from when.
      final at = _rules(Country.at)
          .firstWhere((e) => e.kind == RuleKind.capacity);
      expect(at.future, isTrue);
      expect(at.meta.validFrom, '2028-01-01');
    });

    test('Wallonia: the old scheme as the word for netting, until 2030', () {
      final old = _rules(Country.be, region: Region.wallonia)
          .firstWhere((e) => e.kind == RuleKind.legacy);
      expect(ruleLines(old), [S.regelOudeRegelingWaarde(S.salderenNaam)]);
      expect(old.meta.validUntil, '2030-12-31');
    });
  });

  group('the Netherlands', () {
    RuleEntry rule(String id, DateTime now) =>
        _rules(Country.nl, now: now).firstWhere((e) => e.meta.id == id);
    Set<String> ids(DateTime now) =>
        {for (final e in _rules(Country.nl, now: now)) e.meta.id};

    test('before 2027: netting until 31 December, the amount from 2027', () {
      final net = rule('national-netting-nl', _nov);
      expect(net.kind, RuleKind.scheme);
      expect(ruleLines(net), [S.regelSalderenUitleg]);
      expect(net.meta.validUntil, '2026-12-31');
      expect(net.meta.sourceUrl,
          'https://www.rijksoverheid.nl/themas/klimaat-milieu-en-natuur/energie-thuis/salderingsregeling');

      final gap = rule('gap-nl', _nov);
      expect(gap.countsFrom, '2027-01-01');
      expect(ruleLines(gap).first, S.regelVanaf(S.datumMetJaar(DateTime(2027))));
      expect(ruleLines(gap), contains(S.regelWaardeSchatting));
      expect(ruleLines(gap)[1], contains('0,22'));
      expect(ruleLines(gap)[1], contains('0,30'));
      // 24 December 2026: the range is recounted from official figures
      // (CBS StatLine 85592NED and Staatscourant 2026, 41510); the
      // amounts did not change, the source is now the official table.
      expect(gap.meta.sourceUrl, startsWith('https://www.cbs.nl/'));
    });

    test('the facts of the law, each with its official page', () {
      final end = rule('nl-netting-ends', _nov);
      expect(end.kind, RuleKind.fact);
      expect(end.future, isTrue);
      expect(end.meta.validFrom, '2027-01-01');
      expect(ruleLines(end), [S.regelFeitSalderen]);
      expect(end.meta.sourceUrl,
          'https://zoek.officielebekendmakingen.nl/stb-2025-17.html');

      final min = rule('nl-feed-in-minimum', _nov);
      expect(ruleLines(min), [S.regelFeitMinimum]);
      expect(min.meta.validUntil, '2029-12-31');
      expect(min.meta.sourceUrl,
          'https://wetten.overheid.nl/BWBR0050714/2027-01-01');

      final costs = rule('nl-feed-in-costs', _nov);
      expect(ruleLines(costs), [S.regelFeitKosten]);
      expect(costs.meta.sourceUrl,
          'https://zoek.officielebekendmakingen.nl/stcrt-2026-28208.html');
      final battery = rule('nl-battery-tax', _nov);
      expect(ruleLines(battery), [S.regelFeitBatterij]);
      expect(battery.future, isTrue);
      // Every fact of the rule book names its official page.
      for (final f in factRules) {
        expect(f.meta.sourceUrl, startsWith('https://'), reason: f.meta.id);
        expect(allRuleMetas.map((m) => m.id), contains(f.meta.id));
      }
    });

    test('from 1 January 2027: no netting, the amount counts now', () {
      final jan = DateTime(2027, 1, 2, 12);
      expect(ids(jan), isNot(contains('national-netting-nl')));
      expect(ids(jan), containsAll(
          ['nl-netting-ends', 'nl-feed-in-minimum', 'nl-feed-in-costs']));
      expect(rule('nl-netting-ends', jan).future, isFalse);
      final gap = rule('gap-nl', jan);
      expect(gap.countsFrom, isNull);
      expect(ruleLines(gap).first, startsWith('Een kWh'));
    });

    test('the minimum feed-in pay ends with 2029', () {
      expect(ids(DateTime(2029, 12, 31, 12)), contains('nl-feed-in-minimum'));
      expect(ids(DateTime(2030, 1, 1, 12)),
          isNot(contains('nl-feed-in-minimum')));
    });

    test('plug-in: no official page, and the screen says so', () {
      final plug = rule('plug-nl', _nov);
      expect(ruleSourceText(plug.meta), S.regelAlleenOnderzoek);
      // Fixer 59 (r147): no official limit, so no "may".
      expect(ruleLines(plug), [S.regelStekkerGeenGrens(800)]);
    });

    // Fixer 59 (r150): Flanders sets when to report, not a limit;
    // Wallonia and Brussels say to report the set.
    test('plug-in: Belgium says when and that you report the set', () {
      List<String> plug(Region? region) => ruleLines(
          _rules(Country.be, region: region)
              .firstWhere((e) => e.kind == RuleKind.plugIn));
      // Review of 4 December 2026: no region, no Flemish rule.
      expect(
          _rules(Country.be).where((e) => e.kind == RuleKind.plugIn), isEmpty);
      expect(plug(Region.flanders), [S.regelStekkerVlaanderen(800)]);
      for (final r in [Region.wallonia, Region.brussels]) {
        expect(plug(r), [S.regelStekkerGeenGrens(800), S.regelStekkerMelden],
            reason: r.name);
      }
    });
  });

  group('the screen', () {
    final s = Settings(
        placeName: 'Utrecht', lat: 52.1, lon: 5.1, country: Country.nl);

    Future<void> pump(WidgetTester t, {double scale = 1}) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      await withClock(Clock.fixed(DateTime.utc(2026, 11, 23, 11)), () async {
        await t.pumpWidget(_app(RulesScreen(settings: s), scale: scale));
        await t.pumpAndSettle();
      });
    }

    Future<void> see(WidgetTester t, Finder f) => t.scrollUntilVisible(f, 200,
        scrollable: find.byType(Scrollable).first);

    testWidgets('the Netherlands: what each rule says, its source and dates',
        (t) async {
      await pump(t);
      await see(t, find.textContaining(S.regelSalderenUitleg));
      expect(find.textContaining(S.regelSalderenUitleg), findsOneWidget);
      expect(find.textContaining('Rijksoverheid, Salderingsregeling'),
          findsOneWidget);
      expect(find.textContaining(S.regelTotEnMet('31 dec. 2026')),
          findsWidgets);
      await see(t, find.byKey(const ValueKey('regel_nl-feed-in-costs')));
      expect(find.textContaining(S.regelFeitKosten), findsOneWidget);
      expect(find.textContaining('Staatscourant 2026, 28208'), findsOneWidget);
      await see(t, find.byKey(const ValueKey('regel_plug-nl')));
      expect(find.textContaining(S.regelAlleenOnderzoek), findsOneWidget);
      expect(find.textContaining('Research report only'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('large text: no overflow, 48 dp targets', (t) async {
      await pump(t, scale: 2);
      expect(t.takeException(), isNull);
      // Fixer 57: only the source link opens the page (the rule's text
      // stays still when touched): a tap target of 48 dp or more.
      final tile = find.descendant(
          of: find.byKey(const ValueKey('regel_gap-nl')),
          matching: find.byType(ListTile));
      await see(t, tile);
      expect(t.widget<ListTile>(tile).onTap, isNull);
      final link = find.byKey(const ValueKey('regel_bron_gap-nl'));
      await see(t, link);
      expect(t.getSize(link).height, greaterThanOrEqualTo(48));
      for (final id in ['gap-nl', 'nl-feed-in-minimum', 'plug-nl']) {
        final b = find.byKey(ValueKey('regel_klopt_niet_$id'));
        await see(t, b);
        expect(t.takeException(), isNull, reason: id);
        expect(t.getSize(b).height, greaterThanOrEqualTo(48), reason: id);
      }
    });
  });

  test('every language has the texts', () {
    for (final l in AppLanguage.values) {
      useLanguage(l);
      for (final text in [
        S.regelWaardeSchatting, S.regelAlleenOnderzoek, //
        S.regelSalderenUitleg, S.regelIedereenSaldeert, S.regelPiekKwartier,
        S.regelPiekVermogen, S.regelFeitSalderenTitel, S.regelFeitSalderen,
        S.regelFeitMinimumTitel, S.regelFeitMinimum, S.regelFeitKostenTitel,
        S.regelFeitKosten, S.regelFeitBatterijTitel, S.regelFeitBatterij,
      ]) {
        expect(text.trim(), isNotEmpty, reason: l.name);
      }
      expect(S.regelWaardeBesparing('QQ'), contains('QQ'), reason: l.name);
      expect(S.regelTotEnMet('QQ'), contains('QQ'), reason: l.name);
      expect(S.regelStekkerTot(800), contains('800'), reason: l.name);
      // Fixer 59 (r147, r150, r152).
      expect(S.regelStekkerGeenGrens(800), contains('800'), reason: l.name);
      expect('800'.allMatches(S.regelStekkerVlaanderen(800)).length, 2,
          reason: l.name);
      expect(S.regelStekkerMelden.trim(), isNotEmpty, reason: l.name);
      expect(S.nlDalNietAltijdGoedkoper.trim(), isNotEmpty, reason: l.name);
      if (l != AppLanguage.nl) {
        useLanguage(AppLanguage.nl);
        final nl = S.regelStekkerMelden;
        useLanguage(l);
        expect(S.regelStekkerMelden, isNot(nl), reason: l.name);
      }
      expect(S.regelOudeRegelingWaarde('QQ'), contains('QQ'), reason: l.name);
      if (l != AppLanguage.nl) {
        useLanguage(AppLanguage.nl);
        final nl = S.regelFeitKosten;
        useLanguage(l);
        expect(S.regelFeitKosten, isNot(nl), reason: l.name);
      }
    }
    useLanguage(AppLanguage.nl);
  });
}
