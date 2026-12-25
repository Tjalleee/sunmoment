// Regelboek, step 1 (internal notes §4 spoor 1):
// what the app answers per country and region on a row of dates, laid
// down before the rules moved from code into app/regels/*.json. The
// fixture was first recorded from the old code (13 November 2026); after
// the move it had to come out the same. A deliberate change of a rule
// shows up here as a diff: record again with
//   REGELBOEK_SNAPSHOT=write flutter test test/regelboek_snapshot_test.dart
// and read the diff of test/fixtures/regelboek_snapshot.txt.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/grid_peak.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/savings.dart' show zoneNettingHere;

String _gap(SavingsGap? g) => g == null
    ? '-'
    : '${g.low}..${g.high} ${g.currency}'
        '${g.fromYear == null ? '' : ' from ${g.fromYear}'}';

int _hash(int h, int v) => (h * 31 + v) & 0x3fffffff;

void main() {
  test('what the rules answer per place and date stays as recorded', () {
    // The record is about the rules in date: the shelf life has its own
    // tests (regelboek_test.dart).
    debugIgnoreShelfLife = true;
    final out = StringBuffer();
    final dates = [
      DateTime(2026, 11, 13),
      DateTime(2026, 12, 31),
      DateTime(2027, 1, 1),
      DateTime(2027, 7, 1),
      DateTime(2028, 1, 1),
      // Cluster kappa (29 November 2026): Austria's advice from 1 July 2028.
      DateTime(2028, 7, 1),
    ];
    const ccs = [
      'IT', 'ES', 'PT', 'IE', 'GR', 'CZ', 'PL', 'HU', 'RO', 'SE', 'NO', 'FI',
      'EE', 'LT', 'LV', 'AU', 'JP', 'NZ', 'ID', 'PK', 'MY', 'TH', 'SG', 'BG',
      'SK', 'MD', 'BR', 'CL', 'PE', 'AR', 'SA', 'KE', 'MA', 'NA', //
      'US', 'CA', 'MX', 'IN', 'MT', 'HK', 'UA', 'TW', 'LK', 'ZA', 'TR', 'XX',
      // Research of 29 November 2026: whole countries that net, new
      // holiday sets and scheme kinds.
      'GE', 'RS', 'AM', 'UZ', 'TJ', 'BH', 'EG', 'PA', 'GT', 'EC', 'BO', 'UY',
      'IL', 'SI', 'NG', 'JM', 'SB', 'VU', 'MU',
      // Rule book, 29 November 2026 (india.md, deelgebieden.md,
      // nacontrole.md).
      'AE', 'OM', 'CR',
    ];
    const adms = [
      'US-CA', 'US-HI', 'US-AZ', 'US-UT', 'US-IN', 'CA-BC', 'CA-SK', 'US-ID',
      'US-IL', 'CA-MB', 'AU-WA', 'AU-TAS', 'US-GA', 'US-MI', 'CA-AB', //
      'US-FL', 'US-NJ', 'US-NY', 'US-MA', 'US-MD', 'US-CO', 'US-OR', 'US-WA',
      'US-MN', 'US-PA', 'US-OH', 'US-NM', 'US-MT', 'US-KS', 'US-MO', 'US-NV',
      'US-NC', 'US-VA', 'US-WI', 'CA-ON', 'CA-QC', 'CA-NS', 'CA-NB', //
      'US-TX', 'AU-NSW', 'AU-QLD', 'AU-SA', 'AU-VIC', 'US-VT', 'US-ME',
      'US-CT', 'US-NH',
      // Rule book, 29 November 2026: states of India, emirates, Malaysian
      // states (tool/world_places.py REGIONS), Alaska.
      'IN-MH', 'IN-KL', 'IN-GJ', 'IN-TS', 'IN-WB', 'AE-DU', 'AE-AZ', 'AE-SH',
      'AE-RK', 'MY-10', 'MY-12', 'MY-13', 'MY-14', 'US-AK',
    ];
    for (final d in dates) {
      final day = '${d.year}-${d.month}-${d.day}';
      out.writeln('## $day');
      for (final cc in ccs) {
        out.writeln('world $cc: gap ${_gap(savingsGapFor(Country.world, cc, now: d))}'
            ' | old ${legacySchemeFor(Country.world, cc, null, now: d) ?? '-'}'
            ' | plug ${plugInMaxWattsFor(Country.world, cc: cc, now: d)}'
            // Research of 29 November 2026: a whole country can net.
            '${regionNets(Country.world, null, cc: cc, now: d) ? ' | nets true' : ''}');
      }
      for (final adm in adms) {
        final cc = adm.substring(0, 2);
        out.writeln('world $adm: gap '
            '${_gap(savingsGapFor(Country.world, cc, now: d, adm: adm))}'
            ' | old ${legacySchemeFor(Country.world, cc, null, adm: adm, now: d) ?? '-'}'
            ' | nets ${regionNets(Country.world, adm, now: d)}'
            ' | plug ${plugInMaxWattsFor(Country.world, cc: cc, adm: adm, now: d)}');
      }
      // Cluster kappa (29 November 2026): rules of some towns only
      // (towns / not_towns): the place name passes through.
      const towns = <(String, String?, String)>[
        ('US', 'US-NV', 'Las Vegas (Nevada)'),
        ('US', 'US-NV', 'Henderson, NV'),
        ('US', 'US-NV', 'Paradise, NV'),
        ('US', 'US-NV', 'Reno'),
        ('CA', 'CA-BC', 'Kelowna'),
        ('CA', 'CA-BC', 'Trail, BC'),
        ('CA', 'CA-BC', 'Penticton'),
        ('CA', 'CA-BC', 'Vancouver'),
        ('ZA', null, 'Cape Town'),
        ('ZA', null, 'Johannesburg'),
        ('MY', 'MY-13', 'Kuching'),
        ('MY', null, 'Sibu Jaya'),
        ('MY', 'MY-12', 'Kota Kinabalu'),
        ('MY', 'MY-14', 'Kuala Lumpur'),
        ('IN', 'IN-KL', 'Kochi'),
      ];
      for (final (cc, adm, town) in towns) {
        final peak = peakChargeRuleFor(Country.world,
            cc: cc, adm: adm, town: town, now: d);
        out.writeln('town $town: gap '
            '${_gap(savingsGapFor(Country.world, cc, now: d, adm: adm, town: town))}'
            ' | old ${legacySchemeFor(Country.world, cc, null, adm: adm, now: d, town: town) ?? '-'}'
            ' | nets ${regionNets(Country.world, adm, cc: cc, now: d, town: town)}'
            ' | peak ${peak?.form.name ?? '-'}'
            ' | zone-netting ${zoneNettingHere(Country.world, cc, adm: adm, now: d, town: town)}');
      }
      for (final c in Country.values) {
        if (c == Country.world) continue;
        for (final r in <Region?>[null, ...Region.values]) {
          if (r != null &&
              c != Country.be &&
              c != Country.gb) {
            continue;
          }
          out.writeln('${c.name}${r == null ? '' : '/${r.name}'}: gap '
              '${_gap(savingsGapFor(c, null, now: d, region: r))}'
              ' | old ${legacySchemeFor(c, null, r, now: d) ?? '-'}'
              ' | old-gap ${_gap(savingsGapFor(c, null, now: d, region: r, legacyNetting: true))}'
              ' | peak-charge ${c.hasPeakChargeIn(r, now: d)}'
              ' | plug ${plugInMaxWattsFor(c, now: d)}'
              ' | netting-ends ${c.nettingEnds}'
              ' | grid-peak ${gridPeakFor(c, now: d)?.fromHour}-${gridPeakFor(c, now: d)?.toHour}');
        }
      }
      // Which presets a place gets, and which one at once.
      const places = <(String, TariffPlace)>[
        ('NL', TariffPlace(Country.nl)),
        ('BE-fl', TariffPlace(Country.be, region: Region.flanders)),
        ('BE-wal', TariffPlace(Country.be, region: Region.wallonia)),
        ('DK', TariffPlace(Country.dk)),
        ('ES', TariffPlace(Country.world, cc: 'ES', placeName: 'Madrid')),
        ('ES-Ceuta', TariffPlace(Country.world, cc: 'ES', placeName: 'Ceuta')),
        ('ES-Melilla', TariffPlace(Country.world, cc: 'ES', placeName: 'Melilla')),
        ('IT', TariffPlace(Country.world, cc: 'IT')),
        ('PT', TariffPlace(Country.world, cc: 'PT')),
        ('CA-ON', TariffPlace(Country.world, cc: 'CA', adm: 'CA-ON')),
        ('CA-QC', TariffPlace(Country.world, cc: 'CA', adm: 'CA-QC')),
        ('AU-NSW', TariffPlace(Country.world, cc: 'AU', adm: 'AU-NSW')),
        ('AU-QLD', TariffPlace(Country.world, cc: 'AU', adm: 'AU-QLD')),
        ('AU-SA', TariffPlace(Country.world, cc: 'AU', adm: 'AU-SA')),
        ('AU-VIC', TariffPlace(Country.world, cc: 'AU', adm: 'AU-VIC')),
        ('AU-WA', TariffPlace(Country.world, cc: 'AU', adm: 'AU-WA')),
        ('US-CA', TariffPlace(Country.world, cc: 'US', adm: 'US-CA')),
        ('US-TX', TariffPlace(Country.world, cc: 'US', adm: 'US-TX')),
        ('JP', TariffPlace(Country.world, cc: 'JP')),
        // Rule book, 29 November 2026: tariffs of a state or of towns.
        ('IN-MH-Pune', TariffPlace(Country.world, cc: 'IN', adm: 'IN-MH', placeName: 'Pune')),
        ('IN-MH-Mumbai', TariffPlace(Country.world, cc: 'IN', adm: 'IN-MH', placeName: 'Mumbai')),
        ('IN-KL', TariffPlace(Country.world, cc: 'IN', adm: 'IN-KL')),
        ('ZA-Cape Town', TariffPlace(Country.world, cc: 'ZA', placeName: 'Cape Town')),
        ('ZA-Pretoria', TariffPlace(Country.world, cc: 'ZA', placeName: 'Pretoria')),
        ('CR-San José', TariffPlace(Country.world, cc: 'CR', placeName: 'San José')),
        ('CR-Heredia', TariffPlace(Country.world, cc: 'CR', placeName: 'Heredia')),
        ('CR-Cartago', TariffPlace(Country.world, cc: 'CR', placeName: 'Cartago')),
        ('CR-Liberia', TariffPlace(Country.world, cc: 'CR', placeName: 'Liberia')),
        ('MY-Kuala Lumpur', TariffPlace(Country.world, cc: 'MY', adm: 'MY-14', placeName: 'Kuala Lumpur')),
        ('MY-Kota Kinabalu', TariffPlace(Country.world, cc: 'MY', adm: 'MY-12', placeName: 'Kota Kinabalu')),
        ('CA-BC-Vancouver', TariffPlace(Country.world, cc: 'CA', adm: 'CA-BC', placeName: 'Vancouver')),
        ('CA-BC-Kelowna', TariffPlace(Country.world, cc: 'CA', adm: 'CA-BC', placeName: 'Kelowna')),
        ('SI', TariffPlace(Country.world, cc: 'SI')),
        ('TR', TariffPlace(Country.world, cc: 'TR')),
        // Rule book, 25 December 2026: more grid companies and utilities.
        ('BR-SP', TariffPlace(Country.world, cc: 'BR', adm: 'BR-SP')),
        ('BR-PA', TariffPlace(Country.world, cc: 'BR', adm: 'BR-PA')),
        ('CH-Winterthur', TariffPlace(Country.ch, placeName: 'Winterthur')),
        ('CH-Bern', TariffPlace(Country.ch, placeName: 'Bern')),
        ('SE', TariffPlace(Country.world, cc: 'SE')),
        ('FI', TariffPlace(Country.world, cc: 'FI')),
        ('NO', TariffPlace(Country.world, cc: 'NO')),
        ('UA', TariffPlace(Country.world, cc: 'UA')),
        ('US-WA-Seattle', TariffPlace(Country.world, cc: 'US', adm: 'US-WA', placeName: 'Seattle')),
        ('US-WA-Olympia', TariffPlace(Country.world, cc: 'US', adm: 'US-WA', placeName: 'Olympia')),
        ('US-AZ', TariffPlace(Country.world, cc: 'US', adm: 'US-AZ')),
        ('US-GA', TariffPlace(Country.world, cc: 'US', adm: 'US-GA')),
        ('US-OK', TariffPlace(Country.world, cc: 'US', adm: 'US-OK')),
        ('US-MO', TariffPlace(Country.world, cc: 'US', adm: 'US-MO')),
        ('BG', TariffPlace(Country.world, cc: 'BG')),
        ('US-VA', TariffPlace(Country.world, cc: 'US', adm: 'US-VA')),
      ];
      for (final (name, p) in places) {
        out.writeln('presets $name: '
            '${presetsFor(p, now: d).map((x) => x.id).join(',')}'
            ' | default ${defaultPresetFor(p, now: d)?.id ?? '-'}');
      }
      // KF (kernflow B8, §5): the country questions per place, after
      // "Bij mij is het anders", from day 60 of use (the tariff's own
      // dates and shelf life are not looked at here).
      final ruleDayD = '${d.year}-${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';
      for (final w in [...ccs, ...adms, 'NL', 'DE', 'BE-WAL']) {
        final cc = w.substring(0, 2);
        final q = nextQuestion(
            places: [w, if (w.length > 2) cc],
            day: ruleDayD,
            useDay: 60,
            schemes: {
              if (regionNets(Country.world, w.length > 2 ? w : null,
                  cc: cc, now: d))
                SchemeKind.everyoneNets,
            },
            nettingDifferent: true);
        if (q != null) out.writeln('ask $w: ${q.meta.id}');
      }
    }
    // The presets themselves: every half hour of every day, per month.
    out.writeln('## presets');
    for (final p in [...tariffPresets, dkGridSchedule]) {
      out.writeln('${p.id}: ${p.name} | ${p.source} | ${p.cheapHours}'
          ' | weekend ${p.weekendCheap} | holidays ${p.holidays?.name ?? '-'}'
          ' | proposal ${p.proposal} | bands ${p.bands.map((b) => b.name).join(',')}'
          ' | ${p.priceCurrency ?? '-'} | ${p.priceSource ?? '-'}');
      for (var m = DateTime(2026, 11); m.isBefore(DateTime(2028, 3)); m = DateTime(m.year, m.month + 1)) {
        var h = 7;
        final counts = <Band, int>{};
        final days = DateTime(m.year, m.month + 1, 0).day;
        for (var i = 0; i < days * 48; i++) {
          final minute = (i % 48) * 30;
          // Not 01:00–04:00: on the nights the clock changes those times
          // do not exist in every zone the tests run in.
          if (minute >= 60 && minute < 240) continue;
          // Plain wall-clock fields, as the planner hands them over.
          final wall = DateTime(
              m.year, m.month, 1 + i ~/ 48, minute ~/ 60, minute % 60);
          final hol = p.holidays != null && isHoliday(p.holidays!, wall);
          final b = p.bandAt(wall, hol);
          counts[b] = (counts[b] ?? 0) + 1;
          h = _hash(h, b.index);
          final price = p.priceOf?.call(b, wall);
          h = _hash(h, price == null ? 1 : (price * 100000).round());
        }
        out.writeln('  ${m.year}-${m.month}: $h '
            '${[for (final b in Band.values) counts[b] ?? 0].join('/')}');
      }
    }
    out.writeln('## holidays');
    for (final s in HolidaySet.values) {
      for (var y = 2026; y <= 2029; y++) {
        final days = holidaysIn(s, y).toList()..sort();
        out.writeln('${s.name} $y: '
            '${days.map((d) => '${d.month}-${d.day}').join(' ')}');
      }
    }
    final file = File('test/fixtures/regelboek_snapshot.txt');
    if (Platform.environment['REGELBOEK_SNAPSHOT'] == 'write') {
      file.writeAsStringSync(out.toString());
      return;
    }
    expect(out.toString(), file.readAsStringSync());
  });
}
