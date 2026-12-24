// Research of 24 November 2026 (internal notes
// 00-overzicht.md §4.3, "Automatische controles in de tests"): quality
// checks on the weetjes and the rule book, so a fact without a source or
// a date cannot slip in. Plus the corrections of 01-correcties-app.json
// that change what is shown when (Switzerland's 2027 price, Liechtenstein's
// monthly peak, the status on "Regels in jouw land").
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart' show TariffPlace;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/weetjes_bronnen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/info_screens.dart' show weetjesShown;
import 'package:sunmoment/ui/rules_screen.dart';

/// A fixed day, not the wall calendar: an end date before it is a
/// mistake in the code (datums_test.dart checks the real calendar).
const _testDay = '2026-11-24';

/// §4.3 point 2: the weetjes that have a number but neither a rule
/// ([WeetjeInfo.ruleId]) nor an end date ([WeetjeInfo.until]), as they
/// were on 24 November 2026: country and English title. Mostly dates and
/// legal limits that do not run out by themselves; they are covered by
/// the general shelf life (kWeetjesHideAfter). This list may only shrink:
/// a new weetje with a number needs a rule or an end date.
const _numberWithoutDate = {
  'nl: A fixed contract usually does not keep net metering',
  'nl: A home battery usually does not pay off (yet)',
  'be: Exporting earns little',
  'de: Solar Peak Act: use power at midday',
  'de: Balcony solar: power you export earns almost nothing',
  'at: New systems: grid company may cap export at 70%',
  'ch: Many grid companies cap feed-in at 70% of panel power',
  'ch: From 2027, export pay may follow the market price',
  'gb: Check what your export tariff pays',
  'fr: No more solar bonus for new systems',
  'fr: Tempo: save solar for the red days',
  'dk: Using your own solar power still beats selling it',
  'dk: Avoid 17:00\u2060–\u206021:00 in winter',
};

/// §4.3 point 3: rules of the rule book that cite only a research report
/// (source.doc), no link to the page itself, as on 24 November 2026
/// (43 rules; plug-li and dk_net got their page in this round). The
/// research of 24 November 2026 found no official page for the others
/// (its search budget had run out), so they cannot all get a link now.
/// This list may only shrink: a new rule needs source.url, and a rule
/// that gets one must leave the list.
/// Research of 29 November 2026 (internal notes):
/// old-id, gap-jp, gap-nz, gap-my, gap-th, gap-cl, gap-ar, gap-sa, gap-ke,
/// gap-ma, gap-na, gap-us-hi and gap-au-wa got their page and left the list.
const _docOnly = {
  // Rule book, 29 November 2026 (nacontrole.md, deel B): the other 27 have
  // a link now.
  'legacy/old-us-ga',
  'plug_in/plug-nl',
  // Besluit D5 (15 november 2026): Brussel als onderzoeksrapport.
  'plug_in/plug-be-bru',
  'questions/q-nets-dear-hours',
  'savings/gap-pe',
};

final _day = RegExp(r'^\d{4}-\d{2}-\d{2}$');

void main() {
  final tenCountries = [
    for (final c in Country.values)
      if (c != Country.world) c
  ];
  final en = Strings.of(AppLanguage.en);

  group('weetjes', () {
    test('§4.3.1: every weetje of the ten countries has an https source', () {
      final bad = <String>[];
      for (final c in tenCountries) {
        for (final (i, w) in weetjesInfo(c).indexed) {
          if (w.bronnen.isEmpty) bad.add('${c.name} #$i: geen bron');
          for (final b in w.bronnen) {
            if (!b.url.startsWith('https://') || b.url.contains(' ')) {
              bad.add('${c.name} #$i: ${b.url}');
            }
            if (b.naam.trim().isEmpty) bad.add('${c.name} #$i: bron zonder naam');
          }
        }
      }
      expect(bad, isEmpty);
    });

    test('§4.3.2: a weetje with a number has a rule or an end date', () {
      final bad = <String>[];
      final seen = <String>{};
      for (final c in tenCountries) {
        final texts = en.weetjes(c);
        for (final (i, w) in weetjesInfo(c).indexed) {
          final (title, body) = texts[i];
          if (!RegExp('[0-9]').hasMatch('$title $body')) continue;
          final key = '${c.name}: $title';
          if (w.ruleId != null || w.until != null) continue;
          seen.add(key);
          if (!_numberWithoutDate.contains(key)) bad.add(key);
        }
      }
      expect(bad, isEmpty,
          reason: 'Geef deze weetjes een regel (WeetjeInfo.ofRule) of een '
              'einddatum (until) in weetjes_bronnen.dart');
      // The list only shrinks: an entry that no longer matches goes.
      expect(_numberWithoutDate.difference(seen), isEmpty,
          reason: 'Haal deze uit _numberWithoutDate');
    });

    test('§4.3.5: dates are real days, none past on the test day', () {
      final bad = <String>[];
      for (final c in Country.values) {
        for (final (i, w) in weetjesInfo(c).indexed) {
          for (final d in [?w.from, ?w.until]) {
            if (!_day.hasMatch(d) || DateTime.tryParse(d) == null) {
              bad.add('${c.name} #$i: $d is geen datum');
            }
          }
          if (w.until case final u?) {
            if (u.compareTo(_testDay) <= 0) {
              bad.add('${c.name} #$i: tot $u ligt vóór $_testDay');
            }
            if (w.from case final f? when f.compareTo(u) >= 0) {
              bad.add('${c.name} #$i: vanaf $f niet vóór tot $u');
            }
          }
          if (w.ruleId case final id?) {
            if (!allRuleMetas.any((m) => m.id == id)) {
              bad.add('${c.name} #$i: regel $id bestaat niet');
            }
          }
        }
      }
      expect(bad, isEmpty);
    });

    test('titles at most 60 characters, texts at most 250, for the '
        'weetjes of this round in every language', () {
      // The weetjes added or rewritten on 24 November 2026, by the
      // source that marks them (older ones keep their own length).
      const marks = [
        'admin.ch/de/newnsb/1miE201yRzoA',
        'microgeneration/tariff-rates',
        'uksi/2021/1467',
        'heat-pump-tumble-dryers',
        'lkw-senken-netzkosten',
        'afbouw-van-exclusief-nachttarief',
        'DECISION-390',
        'Netzentgelt_table',
        'vaskemaskinen-koere-om-natten',
      ];
      final bad = <String>[];
      for (final lang in AppLanguage.values) {
        final s = Strings.of(lang);
        for (final c in tenCountries) {
          final texts = s.weetjes(c);
          for (final (i, w) in weetjesInfo(c).indexed) {
            // SNAP shares E-Control's source with capacity-at: only the
            // one with an end date is new.
            final isNew = w.bronnen.any((b) => marks.any(b.url.contains)) ||
                (c == Country.at && w.until != null);
            if (!isNew) continue;
            final (t, b) = texts[i];
            if (t.length > 60) bad.add('${lang.name} ${c.name} #$i titel ${t.length}');
            if (b.length > 250) bad.add('${lang.name} ${c.name} #$i tekst ${b.length}');
          }
        }
      }
      expect(bad, isEmpty);
    });
  });

  group('corrections of 24 November 2026', () {
    test('Switzerland: 27.7 Rp until 2026, 26.5 Rp from 1 January 2027', () {
      final nl = Strings.of(AppLanguage.en).weetjes(Country.ch);
      int idx(String number) =>
          nl.indexWhere((w) => w.$2.contains(number));
      final old = idx('27.7'), next = idx('26.5');
      expect(old, isNonNegative);
      expect(next, isNonNegative);
      final dec = weetjesShown(Country.ch, '2026-12-31');
      final jan = weetjesShown(Country.ch, '2027-01-01');
      expect(dec, contains(old));
      expect(dec, isNot(contains(next)));
      expect(jan, contains(next));
      expect(jan, isNot(contains(old)));
      expect(weetjesInfo(Country.ch)[next].bronnen.single.url,
          'https://www.admin.ch/de/newnsb/1miE201yRzoA');
    });

    test('P024-3: French and Italian say ct., German Rp. (with a full '
        'stop)', () {
      for (final l in [AppLanguage.fr, AppLanguage.it, AppLanguage.de]) {
        for (final c in [Country.ch, Country.li]) {
          for (final w in Strings.of(l).weetjes(c)) {
            final text = '${w.$1} ${w.$2}';
            if (l == AppLanguage.de) {
              expect(RegExp(r'Rp(?!\.)').hasMatch(text), isFalse, reason: text);
            } else {
              expect(RegExp(r'\bRp\b').hasMatch(text), isFalse, reason: text);
            }
          }
        }
      }
    });

    test('Great Britain: the January–March cap text ends with March 2027', () {
      final info = weetjesInfo(Country.gb);
      final i = en
          .weetjes(Country.gb)
          .indexWhere((w) => w.$2.contains('January\u2060–\u2060March 2027'));
      expect(info[i].until, '2027-04-01');
      final ni = en.weetjes(Country.gb).indexWhere((w) => w.$2.contains('11.88p'));
      expect(info[ni].until, '2027-10-01');
      expect(info[ni].regions, {Region.northernIreland});
      expect(info[ni].bronnen.first.url,
          'https://powerni.co.uk/renewables/microgeneration/tariff-rates/');
    });

    test('Denmark: the dryer weetje names the source it cites', () {
      final dk = en.weetjes(Country.dk);
      for (final (i, w) in weetjesInfo(Country.dk).indexed) {
        final names = w.bronnen.map((b) => b.naam).toSet();
        for (final named in ['Sikkerhedsstyrelsen', 'Bolius']) {
          if (dk[i].$2.contains(named)) {
            expect(names, contains(named), reason: dk[i].$1);
          }
        }
      }
      // Elafgift: the law text first.
      final tax = dk.indexWhere((w) => w.$1.contains('Electricity tax'));
      expect(weetjesInfo(Country.dk)[tax].bronnen.first.url,
          'https://www.retsinformation.dk/eli/lta/2025/1775/pdf');
    });

    test('Liechtenstein: the monthly peak counts from 1 January 2027', () {
      final dec = DateTime(2026, 12, 31, 12), jan = DateTime(2027, 1, 4, 12);
      expect(Country.li.hasPeakChargeIn(null, now: dec), isFalse);
      expect(Country.li.hasPeakChargeIn(null, now: jan), isTrue);
      // Belgium without its region still has none; Flanders keeps its own.
      expect(Country.be.hasPeakChargeIn(null, now: jan), isFalse);
      expect(Country.be.hasPeakChargeIn(Region.flanders, now: jan), isTrue);
      for (final lang in AppLanguage.values) {
        final s = Strings.of(lang);
        expect(s.piekNotitie, isNot(s.capaciteitNotitie), reason: lang.name);
      }
      // The English note names no region.
      expect(en.piekNotitie, isNot(contains('Flanders')));
    });

    test('Regels in jouw land: a status per rule, in a word', () {
      List<RuleEntry> li(DateTime now) =>
          rulesFor(['LI'], const TariffPlace(Country.li), now: now);
      final before = li(DateTime(2026, 11, 24, 12))
          .firstWhere((e) => e.meta.id == 'capacity-li');
      expect(before.future, isTrue);
      expect(ruleStatusText(before), S.regelStatusBesloten);
      final after = li(DateTime(2027, 2, 1, 12))
          .firstWhere((e) => e.meta.id == 'capacity-li');
      expect(ruleStatusText(after), S.regelStatusGeldt);
      for (final lang in AppLanguage.values) {
        final s = Strings.of(lang);
        expect(s.regelStatusGeldt, isNot(s.regelStatusBesloten),
            reason: lang.name);
      }
    });
  });

  group('rule book', () {
    late List<(String, Map<String, dynamic>)> rules;
    setUpAll(() {
      rules = [
        for (final f in Directory('regels').listSync()
          ..sort((a, b) => a.path.compareTo(b.path)))
          if (f is File && f.path.endsWith('.json'))
            for (final r in (jsonDecode(f.readAsStringSync())
                as Map<String, dynamic>)['rules'] as List)
              ((jsonDecode(f.readAsStringSync()) as Map)['kind'] as String,
                  r as Map<String, dynamic>),
      ];
    });

    test('§4.3.3: a rule needs source.url (except the listed ones)', () {
      final docOnly = {
        for (final (kind, r) in rules)
          if ((r['source'] as Map)['url'] == null) '$kind/${r['id']}',
      };
      expect(docOnly.difference(_docOnly), isEmpty,
          reason: 'Een nieuwe regel heeft een link naar de pagina zelf '
              'nodig (source.url)');
      expect(_docOnly.difference(docOnly), isEmpty,
          reason: 'Deze regels hebben nu een link: haal ze uit _docOnly');
    });

    test('§4.3.6: a rule that starts later is never shown as in force', () {
      for (final m in allRuleMetas) {
        final from = m.validFrom;
        if (from == null || from.compareTo(_testDay) <= 0) continue;
        expect(m.inForce(_testDay), isFalse, reason: m.id);
      }
    });
  });
}
