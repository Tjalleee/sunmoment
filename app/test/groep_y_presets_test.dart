// Presets of 25 December 2026 (app/regels/tariffs.json): Brazil's Tarifa
// Branca per distributor and more grid companies and utilities: the hours,
// seasons and holidays, that each place sees only its own, that none is
// chosen at once, and that the list stays clear. Sources are in the rules.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/core/tips.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/data/world_savings.dart';
import 'package:sunmoment/ui/contract_fields.dart';
import 'package:sunmoment/ui/more_menu.dart';

final _now = DateTime(2027, 1, 15);

TariffPlace _place(String cc, [String? adm, String town = '']) =>
    TariffPlace(Country.world, cc: cc, adm: adm, placeName: town);

List<String> _ids(TariffPlace p, [DateTime? now]) =>
    [for (final t in presetsFor(p, now: now ?? _now)) t.id];

Band _band(String id, DateTime t) {
  final rule = tariffRules.firstWhere((r) => r.id == id);
  final set = HolidaySet.byName(rule.holidays ?? '');
  return TouPreset.fromRule(rule)
      .bandAt(t, set != null && isHoliday(set, t));
}

void _day(String id, DateTime day, Map<int, Band> hours) {
  hours.forEach((h, b) => expect(
      _band(id, DateTime(day.year, day.month, day.day, h)), b,
      reason: '$id $day $h:00'));
}

const _o = Band.offPeak, _m = Band.mid, _p = Band.peak;

/// A Wednesday in January and one in July, a Saturday and a Sunday.
final _jan = DateTime(2027, 1, 13), _jul = DateTime(2027, 7, 14);
final _sat = DateTime(2027, 1, 16), _sun = DateTime(2027, 1, 17);

void main() {
  test('Brazil: a town knows its state, a village through its area', () {
    expect(worldRegionOf('BR', 'São Paulo'), 'BR-SP');
    expect(worldRegionOf('BR', 'Rio de Janeiro'), 'BR-RJ');
    expect(worldRegionOf('BR', 'Goiânia'), 'BR-GO');
    // Natural Earth cuts "Pará" short; not Paraná.
    expect(worldRegionOf('BR', 'Belém'), 'BR-PA');
    expect(worldRegionOf('BR', 'Curitiba'), 'BR-PR');
    expect(worldRegionOf('BR', 'X', 'Federal District'), 'BR-DF');
    expect(worldRegionOf('BR', 'X', 'São Paulo'), 'BR-SP');
  });

  test('Brazil: each state sees its own distributors, at most four', () {
    expect(_ids(_place('BR', 'BR-SP')),
        ['br_sp_enel', 'br_sp_cpfl', 'br_sp_piratininga', 'br_sp_edp']);
    expect(_ids(_place('BR', 'BR-RJ')), ['br_rj_light', 'br_rj_enel']);
    expect(_ids(_place('BR', 'BR-PR')), ['br_pr_copel']);
    // The sources disagree on the hours there: own hours.
    expect(_ids(_place('BR', 'BR-PA')), isEmpty);
    expect(_ids(_place('BR', 'BR-RO')), isEmpty);
    expect(_ids(_place('BR')), isEmpty);
  });

  test('Brazil: the hours on a weekday', () {
    Band at(String id, int h, int m) => _band(id, DateTime(2027, 1, 13, h, m));
    expect(at('br_sp_enel', 16, 15), _o);
    expect(at('br_sp_enel', 16, 45), _m);
    expect(at('br_sp_enel', 17, 30), _p);
    expect(at('br_sp_enel', 20, 45), _m);
    expect(at('br_sp_enel', 21, 30), _o);
    expect(at('br_sp_edp', 19, 45), _m);
    expect(at('br_sp_edp', 20, 45), _o);
    expect(at('br_rj_light', 17, 15), _o);
    expect(at('br_rj_light', 22, 15), _m);
    _day('br_sp_cpfl', _jan, {15: _o, 16: _m, 18: _p, 20: _p, 21: _m, 22: _o});
    _day('br_mg_cemig', _jan, {15: _o, 16: _m, 17: _p, 19: _p, 20: _m, 21: _o});
    _day('br_ba_coelba', _jan, {16: _m, 18: _p, 21: _o});
    _day('br_am_amazonas', _jan, {18: _o, 19: _m, 20: _p, 22: _p, 23: _m, 0: _o});
  });

  test('Brazil: weekends and national holidays are cheap all day', () {
    for (final d in [
      _sat,
      _sun,
      DateTime(2027, 2, 9), // Carnival Tuesday
      DateTime(2027, 3, 26), // Good Friday
      DateTime(2027, 4, 21),
      DateTime(2027, 5, 27), // Corpus Christi
      DateTime(2027, 9, 7),
      DateTime(2027, 10, 12),
      DateTime(2027, 11, 2),
      DateTime(2027, 11, 15),
    ]) {
      for (final r in tariffRules.where((r) => r.id.startsWith('br_'))) {
        _day(r.id, d, {18: _o, 20: _o});
      }
    }
    // Carnival Monday and 20 November are not on the regulator's list.
    _day('br_sp_enel', DateTime(2027, 2, 8), {18: _p});
    _day('br_sp_enel', DateTime(2028, 11, 20), {18: _p});
  });

  test('Norway: BKK at 20–08 from 1 January 2027', () {
    expect(_ids(_place('NO'), DateTime(2026, 12, 31)),
        ['no_elvia', 'no_glitre_arva']);
    expect(_ids(_place('NO'), DateTime(2027, 1, 1)),
        ['no_elvia', 'no_bkk', 'no_glitre_arva']);
    _day('no_bkk', _jan, {7: _o, 8: _p, 19: _p, 20: _o});
    _day('no_bkk', _sat, {12: _o});
    _day('no_bkk', DateTime(2027, 5, 6), {12: _o}); // Ascension Day
    _day('no_glitre_arva', _jan, {5: _o, 6: _p, 21: _p, 22: _o});
    _day('no_glitre_arva', _sat, {12: _p});
  });

  test('Sweden and Finland: dear winter days, and the night', () {
    _day('se_vattenfall_tid', _jan, {5: _o, 6: _p, 21: _p, 22: _o});
    _day('se_vattenfall_tid', _jul, {12: _o});
    _day('se_vattenfall_tid', _sat, {12: _o});
    // Epiphany, Christmas Eve and New Year's Eve count as holidays.
    for (final d in [
      DateTime(2027, 1, 6),
      DateTime(2027, 12, 24),
      DateTime(2027, 12, 31)
    ]) {
      _day('se_vattenfall_tid', d, {12: _o});
    }
    for (final d in [_jan, _jul, _sun]) {
      _day('fi_yosiirto', d, {6: _o, 7: _p, 21: _p, 22: _o});
    }
    // The season tariff: dear on Saturday, not on Sunday or in summer.
    _day('fi_kausisiirto', _jan, {6: _o, 7: _p, 21: _p, 22: _o});
    _day('fi_kausisiirto', _sat, {12: _p});
    _day('fi_kausisiirto', _sun, {12: _o});
    _day('fi_kausisiirto', _jul, {12: _o});
    _day('fi_kausisiirto', DateTime(2027, 3, 31), {12: _p});
    _day('fi_kausisiirto', DateTime(2027, 4, 1), {12: _o});
  });

  test('Wallonia: Impact is in the list, the usual hours stay the start', () {
    const wal = TariffPlace(Country.be, region: Region.wallonia);
    expect(_ids(wal), ['be_wal_bi', 'be_wal_impact']);
    expect(defaultPresetFor(wal, now: _now)?.id, 'be_wal_bi');
    for (final d in [_jan, _sat]) {
      _day('be_wal_impact', d, {
        0: _m, 1: _o, 6: _o, 7: _m, 10: _m, 11: _o, 16: _o, 17: _p, 21: _p, //
        22: _m
      });
    }
  });

  test('Winterthur: cheap from 13 to 16 from 2027, only there', () {
    const w = TariffPlace(Country.ch, placeName: 'Winterthur');
    expect(_ids(w), contains('ch_winterthur'));
    expect(_ids(w, DateTime(2026, 12, 31)), isEmpty);
    expect(_ids(const TariffPlace(Country.ch, placeName: 'Bern')),
        isNot(contains('ch_winterthur')));
    _day('ch_winterthur', _jan,
        {6: _o, 7: _p, 12: _p, 13: _o, 15: _o, 16: _p, 19: _p, 20: _o});
    _day('ch_winterthur', _sat, {10: _o});
  });

  test('Ukraine: two and three zones, while the fixed price holds', () {
    expect(_ids(_place('UA')), ['ua_2zone', 'ua_3zone']);
    _day('ua_2zone', _jan, {6: _o, 7: _p, 22: _p, 23: _o});
    _day('ua_3zone', _jan,
        {6: _o, 7: _m, 8: _p, 10: _p, 11: _m, 20: _p, 22: _m, 23: _o});
  });

  test('United States: Seattle, PSE, SRP, Georgia Power', () {
    expect(_ids(_place('US', 'US-WA', 'Seattle')), ['us_seattle_tou']);
    expect(_ids(_place('US', 'US-WA', 'Olympia')),
        ['us_pse_tou', 'us_pse_tou_super', 'us_pacific_wa_tou']);
    _day('us_seattle_tou', _jan, {5: _o, 6: _m, 17: _p, 20: _p, 21: _m});
    _day('us_seattle_tou', _sat, {17: _p});
    _day('us_seattle_tou', _sun, {5: _o, 17: _m});
    _day('us_seattle_tou', DateTime(2027, 7, 5), {17: _m});
    _day('us_pse_tou', _jan, {6: _o, 7: _p, 10: _o, 17: _p, 20: _o});
    _day('us_pse_tou', _jul, {7: _o, 17: _p, 20: _o});
    _day('us_pse_tou', DateTime(2027, 11, 26), {17: _o});
    _day('us_pse_tou_super', _jan, {6: _o, 7: _p, 10: _m, 17: _p, 23: _o});
    _day('us_pse_tou_super', _sat, {8: _m, 23: _o});
    _day('us_srp_e28', _jan, {7: _m, 8: _o, 14: _o, 15: _m, 18: _p, 21: _m});
    _day('us_srp_e28', _sat, {8: _o, 18: _m});
    _day('us_srp_e28', DateTime(2027, 7, 5), {18: _m});
    _day('us_ga_nights', _jul, {13: _o, 14: _p, 18: _p, 19: _o});
    _day('us_ga_nights', _jan, {15: _o});
    _day('us_ga_nights', DateTime(2027, 9, 6), {15: _o});
    _day('us_ga_overnight', _jul, {6: _o, 7: _m, 14: _p, 19: _m, 23: _o});
    _day('us_ga_overnight', _jan, {15: _m, 23: _o});
  });

  test('United States: OG&E, Evergy, Con Edison, PNM', () {
    expect(_ids(_place('US', 'US-OK')),
        ['us_oge_smarthours', 'us_oge_overnight', 'us_pso_tod']);
    expect(_ids(_place('US', 'US-AR')), ['us_oge_smarthours']);
    _day('us_oge_smarthours', _jul, {13: _o, 14: _p, 19: _o});
    _day('us_oge_smarthours', _jan, {15: _o});
    _day('us_oge_overnight', _jul, {5: _o, 6: _m, 14: _p, 23: _o});
    for (final d in [_jan, _sat]) {
      _day('us_evergy_default', d, {5: _o, 6: _m, 16: _p, 20: _m});
      _day('us_coned_tou', d, {7: _o, 8: _p, 23: _p});
    }
    _day('us_evergy_nights', _jan, {5: _o, 6: _m, 16: _p, 20: _m});
    _day('us_evergy_nights', _sat, {5: _o, 16: _m});
    _day('us_pnm_tod', _jan, {4: _o, 5: _p, 8: _o, 17: _p, 20: _o});
    _day('us_pnm_tod', _jul, {5: _o, 17: _p, 20: _o});
    _day('us_pnm_tod', DateTime(2027, 5, 31), {17: _o});
  });

  test('Bulgaria: the night moves an hour from April to October', () {
    expect(_ids(_place('BG')), ['bg_dn']);
    _day('bg_dn', _jan, {5: _o, 6: _p, 21: _p, 22: _o});
    _day('bg_dn', _jul, {6: _o, 7: _p, 22: _p, 23: _o});
    _day('bg_dn', _sun, {12: _p});
    _day('bg_dn', DateTime(2027, 3, 31), {22: _o});
    _day('bg_dn', DateTime(2027, 4, 1), {22: _p});
    _day('bg_dn', DateTime(2027, 11, 1), {22: _o});
  });

  test('Virginia: the Off-Peak Plan', () {
    expect(_ids(_place('US', 'US-VA')),
        ['us_dominion_1g', 'us_apco_va_stou', 'us_novec_ev']);
    _day('us_dominion_1g', _jan,
        {4: _o, 5: _m, 6: _p, 9: _m, 16: _m, 17: _p, 20: _m});
    _day('us_dominion_1g', _jul, {4: _o, 6: _m, 14: _m, 15: _p, 18: _m});
    _day('us_dominion_1g', _sat, {4: _o, 6: _m, 17: _m});
    _day('us_dominion_1g', DateTime(2027, 11, 25), {4: _o, 17: _m});
  });

  test('none is chosen at once, none has a price', () {
    final mine = tariffRules.where((r) =>
        r.id.startsWith(RegExp('br_|bg_|ua_|fi_|se_|us_(sea|pse|srp|ga_|oge|ev|coned|pnm|dom)')) ||
        const {'no_bkk', 'no_glitre_arva', 'ch_winterthur', 'be_wal_impact'}
            .contains(r.id));
    expect(mine.length, 59);
    for (final r in mine) {
      expect(r.where.every((w) => !w.auto), isTrue, reason: r.id);
      expect(r.prices, isEmpty, reason: r.id);
    }
    for (final p in [
      _place('BR', 'BR-PR'),
      _place('SE'),
      _place('US', 'US-NY'),
      const TariffPlace(Country.ch, placeName: 'Winterthur'),
    ]) {
      expect(defaultPresetFor(p, now: _now), isNull, reason: p.iso);
    }
  });

  test('Ghana: the amounts of 1 January 2027 follow the new tariffs', () {
    final old = savingsGapFor(Country.world, 'GH', now: DateTime(2026, 12, 31));
    final neu = savingsGapFor(Country.world, 'GH', now: DateTime(2027, 1, 1));
    expect((old!.low, old.high), (1.22, 1.62));
    expect((neu!.low, neu.high), (1.27, 1.68));
  });

  test('the tip "eco 40-60" is only given in Europe', () {
    Settings at(Country c, [String? cc]) =>
        Settings(lat: 0, lon: 0, placeName: 'X')
      ..country = c
      ..placeCc = cc
      ..applianceIds = {'wasmachine'};
    bool eco(Settings s) => tipsFor(s).any((t) => t.id == TipId.washEco);
    expect(eco(at(Country.nl)), isTrue);
    expect(eco(at(Country.world, 'ES')), isTrue);
    for (final cc in ['US', 'BR', 'JP', 'AU', 'ZA']) {
      expect(eco(at(Country.world, cc)), isFalse, reason: cc);
      expect(tipsFor(at(Country.world, cc)), isNotEmpty, reason: cc);
    }
    // Nor as today's tip.
    for (var d = 1; d < 9; d++) {
      expect(
          tipFor(
                  today: '2027-01-0$d',
                  appliances: {'wasmachine'},
                  sunny: false,
                  state: const TipState(shown: TipId.wash30),
                  dryerKwh: 2,
                  eco4060: false)
              ?.id,
          TipId.washFull);
    }
  });

  testWidgets('São Paulo: the distributor is in the title, at large text',
      (t) async {
    t.view.physicalSize = const Size(360, 5000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await withClock(Clock.fixed(_now), () async {
      var c = const Contract(kind: ContractKind.timeOfUse);
      await t.pumpWidget(MaterialApp(
          home: MediaQuery(
              data: const MediaQueryData(
                  size: Size(360, 5000), textScaler: TextScaler.linear(2)),
              child: Scaffold(
                  body: SingleChildScrollView(
                      child: StatefulBuilder(
                          builder: (context, set) => ContractFields(
                              value: c,
                              place: _place('BR', 'BR-SP', 'São Paulo'),
                              currency: 'BRL',
                              offersDynamic: false,
                              onChanged: (v) => set(() => c = v!))))))));
      for (final name in ['Enel SP', 'CPFL Paulista', 'Piratininga', 'EDP']) {
        expect(find.textContaining(name), findsOneWidget, reason: name);
      }
      expect(t.takeException(), isNull);
      final pick = find.byKey(const ValueKey('preset_br_sp_enel'));
      await t.ensureVisible(pick);
      await t.tap(pick);
      await t.pump();
      expect(c.preset, 'br_sp_enel');
    });
  });
}
