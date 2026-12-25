// Round 4, group R: countries, rules and tariffs.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart' show TariffPlace, TouPreset;
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart' show Region;
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/l10n/strings.dart' show S, TariefSoort, tariefSoort;
import 'package:sunmoment/ui/rules_screen.dart';

/// The savings amount "Regels in jouw land" lists, as a gap.
SavingsGap? _listed(List<RuleEntry> rules) {
  for (final e in rules) {
    if (e.rule case final SavingsRule r) {
      return SavingsGap(r.low, r.high, r.currency);
    }
  }
  return null;
}

bool _same(SavingsGap? a, SavingsGap? b) =>
    (a == null) == (b == null) &&
    (a == null ||
        (a.low == b!.low && a.high == b.high && a.currency == b.currency));

final _days = [
  DateTime(2026, 12, 22, 12),
  DateTime(2027, 1, 1, 12),
  DateTime(2027, 4, 1, 12),
  DateTime(2027, 8, 2, 12),
  DateTime(2027, 11, 2, 12),
  DateTime(2028, 6, 1, 12),
];

void main() {
  group('R1: the rules screen lists the amount the app uses', () {
    // The shelf life counts here (flutter_test_config.dart turns it off).
    setUp(() => debugIgnoreShelfLife = false);
    tearDown(() => debugIgnoreShelfLife = true);
    test('every world place of the rule book, on several days', () {
      // Every state and country with a savings, scheme or legacy rule,
      // with each town a rule names (and none).
      final places = <(String, String?, String?)>{};
      for (final r in <PlaceRule>[...savingsRules, ...schemeRules]) {
        final cc = r.where.substring(0, 2);
        if (const {'NL', 'BE', 'DE', 'AT', 'CH', 'LI', 'LU', 'GB', 'FR', 'DK'}
            .contains(cc)) {
          continue;
        }
        final adm = r.where.length > 2 ? r.where : null;
        for (final town in [null, ...r.towns, ...r.notTowns]) {
          places.add((cc, adm, town));
        }
      }
      expect(places, isNotEmpty);
      for (final now in _days) {
        for (final (cc, adm, town) in places) {
          final app =
              savingsGapFor(Country.world, cc, now: now, adm: adm, town: town);
          final place = TariffPlace(Country.world,
              cc: cc, adm: adm, placeName: town ?? '');
          final screen =
              _listed(rulesFor([?adm, cc], place, now: now));
          // The screen names the range; the app may add the year it
          // counts from, not another range.
          expect(_same(screen, app == null ? null
                  : SavingsGap(app.low, app.high, app.currency)),
              isTrue,
              reason: '$cc $adm $town on $now: app $app, screen $screen');
        }
      }
    });

    test('the ten countries, per region, with and without a balcony set', () {
      for (final now in _days) {
        for (final c in Country.values) {
          if (c == Country.world) continue;
          final regions = <Region?>[
            null,
            ...Region.values.where((r) => ruleWhere(c, r) != ruleWhere(c)),
          ];
          for (final region in regions) {
            for (final plugIn in [false, true]) {
              final app = savingsGapFor(c, null,
                  now: now, region: region, plugIn: plugIn);
              final screen = _listed(rulesFor(
                  [?ruleWhere(c, region), ?ruleWhere(c)],
                  TariffPlace(c, region: region),
                  now: now,
                  plugIn: plugIn));
              expect(
                  _same(
                      screen,
                      app == null
                          ? null
                          : SavingsGap(app.low, app.high, app.currency)),
                  isTrue,
                  reason: '$c $region plugIn=$plugIn on $now: '
                      'app ${app?.low}–${app?.high}, '
                      'screen ${screen?.low}–${screen?.high}');
            }
          }
        }
      }
    });

    test('Germany with a balcony set: the plug-in amount, not gap-de', () {
      final now = DateTime(2026, 12, 22, 12);
      final ids = [
        for (final e in rulesFor(['DE'], const TariffPlace(Country.de),
            now: now, plugIn: true))
          if (e.kind == RuleKind.savings) e.meta.id,
      ];
      expect(ids, ['gap-de-plug-in']);
    });
  });

  test('R2: Queensland\'s Solar Sharer names both its sources', () {
    final r = tariffRules.firstWhere((t) => t.id == 'au_sharer_qld');
    // The rule's source is the QCA decision; south-east Queensland is the
    // AER's (Energy Made Easy): the label shown with the hours names both.
    expect(r.meta.sourceName, startsWith('QCA'));
    expect(r.label, contains('QCA'));
    expect(r.label, contains('Energy Made Easy'));
  });

  test('R3: a tariff described as cheap midday hours is cheapest only '
      'around midday', () {
    for (final r in tariffRules) {
      if (tariefSoort(r.id) != TariefSoort.middag) continue;
      // Every cheap hour of a weekday lies between 08:00 and 18:00.
      final day = DateTime(2027, 1, 13);
      for (var h = 0; h < 24; h++) {
        if (r.bandAt(DateTime(day.year, day.month, day.day, h), false).cheap) {
          expect(h >= 8 && h < 18, isTrue, reason: '${r.id} at $h:00');
        }
      }
    }
    expect(tariefSoort('au_tou_tas'), TariefSoort.tijdvakken);
  });

  test('R7: "and on holidays" only where a holiday is cheap all day', () {
    TouPreset p(String id) =>
        TouPreset.fromRule(tariffRules.firstWhere((t) => t.id == id));
    // UTE: on a holiday the peak goes; TRT bills the day hours as Llano.
    expect(p('uy_trt').holidaysCheap, isFalse);
    expect(p('uy_trd').holidaysCheap, isTrue);
    expect(p('nl_dubbel').holidaysCheap, isTrue);
    for (final r in tariffRules) {
      if (r.holidays == null) continue;
      final pr = TouPreset.fromRule(r);
      if (!pr.holidaysCheap) continue;
      // Every hour of a holiday row is cheap in every period.
      for (final period in r.periods) {
        for (final row in period.rows) {
          if (!row.days.contains('holiday')) continue;
          expect(row.orElse.cheap, isTrue, reason: r.id);
        }
      }
    }
  });

  group('R8: the rules screen lists the plug-in rule the app uses', () {
    setUp(() => debugIgnoreShelfLife = false);
    tearDown(() => debugIgnoreShelfLife = true);
    test('every place with a plug-in rule, on several days', () {
      for (final now in _days) {
        for (final r in plugInRules) {
          final cc = r.where.substring(0, 2);
          final own = Country.values
              .where((c) => c != Country.world && ruleWhere(c) == cc);
          final c = own.isEmpty ? Country.world : own.first;
          final region = c == Country.world
              ? null
              : Region.values
                  .where((g) => ruleWhere(c, g) == r.where)
                  .firstOrNull;
          final adm = c == Country.world && r.where.length > 2 ? r.where : null;
          final app = plugInRuleFor(c,
              cc: c == Country.world ? cc : null,
              adm: adm,
              region: region,
              now: now);
          final places = c == Country.world
              ? [?adm, cc]
              : [?ruleWhere(c, region), ?ruleWhere(c)];
          final listed = [
            for (final e in rulesFor(
                places,
                TariffPlace(c,
                    cc: c == Country.world ? cc : null,
                    adm: adm,
                    region: region),
                now: now))
              if (e.kind == RuleKind.plugIn && !e.future) e.meta.id,
          ];
          expect(listed, [?app?.meta.id],
              reason: '${r.where} on $now');
        }
      }
    });
  });

  test('R9: a holiday list without days this year says so', () {
    // MEA's list (set "th") has the days of 2026 and, since 24 December
    // 2026, of 2027; the 2028 list is not out yet. PEA's (th_pea) has
    // 2027 as well.
    String? line(String tariff, DateTime now) {
      final e = rulesFor(['TH'], const TariffPlace(Country.world, cc: 'TH'),
              now: now, tariffId: tariff)
          .where((e) => e.kind == RuleKind.holidays)
          .single;
      final lines = ruleLines(e);
      return lines.isEmpty ? null : lines.single;
    }

    final jan = DateTime(2027, 1, 5, 12);
    expect(line('th_tou', DateTime(2026, 12, 22, 12)), isNull);
    expect(line('th_tou', jan), isNull);
    expect(line('th_tou', DateTime(2028, 1, 5, 12)),
        S.rFeestdagenJaarOntbreekt);
    expect(line('th_tou_pea', jan), isNull);
  });
}
