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
      // source that marks them (older ones keep their own length). The
      // last three were rewritten on 24 December 2026, when their old
      // source was gone.
      const marks = [
        'admin.ch/de/newnsb/1miE201yRzoA',
        'microgeneration/tariff-rates',
        'uksi/2021/1467',
        'heat-pump-tumble-dryers',
        'lkw-senken-netzkosten',
        'afbouw-van-exclusief-nachttarief',
        'DECISION-390',
        'Netzentgelt_table',
        'bolius.dk/roegalarmer-18404',
        'elselskaber/variabel-eller-fast-elpris',
        'mormor-ladere-udgor-brandfare',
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

  group('sources gone on 24 December 2026', () {
    // sik.dk closed on 18 December 2026; the Bolius answer about washing
    // at night and the old Tænk article are gone. No weetje and no rule
    // may still point to them.
    const gone = [
      'sik.dk/',
      'vaskemaskinen-koere-om-natten',
      'skal-du-vaelge-fast-eller-variabel-elpris',
      'energysavingtrust.org.uk/grants-and-loans/feed-in-tariff',
    ];
    test('no weetje links to them', () {
      final bad = <String>[];
      for (final c in Country.values) {
        for (final (i, w) in weetjesInfo(c).indexed) {
          for (final b in w.bronnen) {
            if (gone.any(b.url.contains)) bad.add('${c.name} #$i ${b.url}');
          }
        }
      }
      expect(bad, isEmpty);
    });

    test('no rule links to them, and plug-dk is no longer marked official',
        () {
      final bad = <String>[];
      for (final f in Directory('regels').listSync()) {
        if (f is! File || !f.path.endsWith('.json')) continue;
        final text = f.readAsStringSync();
        for (final g in gone) {
          if (text.contains(g)) bad.add('${f.path}: $g');
        }
      }
      expect(bad, isEmpty);
      final plug = (jsonDecode(File('regels/plug_in.json').readAsStringSync())
              as Map)['rules'] as List;
      final dk = plug.cast<Map>().firstWhere((r) => r['id'] == 'plug-dk');
      expect((dk['source'] as Map)['official'], isNull);
      expect(dk['plug'], isFalse);
    });

    test('Denmark: the rewritten weetjes say what their sources say', () {
      final dk = en.weetjes(Country.dk);
      final info = weetjesInfo(Country.dk);
      final car = dk.indexWhere((w) => w.$1.startsWith('Charging a car'));
      expect(dk[car].$2, contains('6\u00A0A'));
      expect(dk[car].$2, isNot(contains('extension')));
      expect(info[car].bronnen.map((b) => b.naam),
          containsAll(['Sikkerhedsstyrelsen', 'Bolius']));
      final grid = info.indexWhere((w) => w.ruleId == 'dk_net');
      expect(dk[grid].$2, isNot(contains('øre')));
      expect(dk[grid].$2, contains('17:00 to 21:00'));
      for (final lang in AppLanguage.values) {
        final s = Strings.of(lang).weetjes(Country.dk);
        expect(s[grid].$2, isNot(contains('øre')), reason: lang.name);
        expect(s[car].$2, contains('6'), reason: lang.name);
      }
    });
  });

  test('a weetje title names the same years in every language', () {
    // The Lithuanian title of the Walloon digital-meter weetje said "by
    // 2030" while its text and every other language say the end of 2029.
    final year = RegExp(r'(?<!\d)20\d\d(?!\d)');
    Set<String> years(String s) =>
        {for (final m in year.allMatches(s)) m.group(0)!};
    final en = Strings.of(AppLanguage.en);
    final bad = <String>[];
    for (final c in Country.values) {
      final base = en.weetjes(c);
      for (final lang in AppLanguage.values) {
        final other = Strings.of(lang).weetjes(c);
        for (var i = 0; i < base.length && i < other.length; i++) {
          final a = years(base[i].$1), b = years(other[i].$1);
          if (a.length != b.length || !a.containsAll(b)) {
            bad.add('${c.name} #$i ${lang.name}: ${other[i].$1}');
          }
        }
      }
    }
    expect(bad, isEmpty);
  });

  test('Flanders capacity tariff: no price per kW in any language', () {
    // The price per kW changes every year (grid fees 2027: VNR
    // PERS-2026-02) and no source names the new one yet. The text gives
    // the rule (average of the monthly peaks, at least 2.5 kW) and the
    // advice; it once named a 2026 price in two languages only.
    final i = weetjesInfo(Country.be)
        .indexWhere((w) => w.ruleId == 'capacity-be-vlg');
    expect(i, greaterThanOrEqualTo(0));
    for (final lang in AppLanguage.values) {
      final text = Strings.of(lang).weetjes(Country.be)[i].$2;
      expect(text, isNot(contains('€')), reason: lang.name);
      expect(text, anyOf(contains('2,5'), contains('2.5')), reason: lang.name);
    }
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
