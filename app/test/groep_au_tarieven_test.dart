// Presets added on 25 December 2026 (app/regels/tariffs.json): more utilities
// of the United States and two municipalities of South Africa. Each line is
// the timetable as the page of the utility gives it, on a day of each kind.
// Sources are in the rules.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/l10n/strings.dart';

final _now = DateTime(2027, 1, 15);

List<String> _ids(String cc, [String? adm, String town = '', DateTime? now]) =>
    [
      for (final t in presetsFor(
          TariffPlace(
              const {'AT': Country.at, 'CH': Country.ch}[cc] ?? Country.world,
              cc: cc,
              adm: adm,
              placeName: town),
          now: now ?? _now))
        t.id
    ];

/// The day as "00 o, 06 p, …": the band from each hour on (o off-peak, l low,
/// m middle, p peak), only where it changes. Half hours as "06:30 p".
String _day(String id, DateTime day) {
  final rule = tariffRules.firstWhere((r) => r.id == id);
  final set = HolidaySet.byName(rule.holidays ?? '');
  final preset = TouPreset.fromRule(rule);
  final out = <String>[];
  Band? last;
  for (var m = 0; m < 24 * 60; m += 15) {
    final t = DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
    final b = preset.bandAt(t, set != null && isHoliday(set, t));
    if (b == last) continue;
    last = b;
    final h = '${m ~/ 60}'.padLeft(2, '0');
    final q = m % 60 == 0 ? '' : ':${m % 60}';
    out.add('$h$q ${b.name[0]}');
  }
  return out.join(', ');
}

/// 13 January (Wednesday), 14 July (Wednesday), 16 January (Saturday),
/// 17 January (Sunday), 5 July (Monday, Independence Day observed).
final _jan = DateTime(2027, 1, 13), _jul = DateTime(2027, 7, 14);
final _sat = DateTime(2027, 1, 16), _sun = DateTime(2027, 1, 17);
final _jul5 = DateTime(2027, 7, 5);

void _check(String id, Map<DateTime, String> days) => days.forEach(
    (d, s) => expect(_day(id, d), s, reason: '$id ${d.month}-${d.day}'));


final _apr = DateTime(2027, 4, 14), _dec24 = DateTime(2027, 12, 24);
final _good = DateTime(2027, 3, 26), _thanks = DateTime(2027, 11, 25);

void main() {
  test('Southern states', () {
    for (final d in [_jan, _jul]) {
      _check('us_austin_tou', {d: '00 o, 07 m, 15 p, 18 m, 22 o'});
      _check('us_epb_night_shift', {d: '00 o, 05 p, 23 o'});
      _check('us_mte_niteflex', {d: '00 o, 04 p, 22 o'});
      _check('us_cobb_niteflex', {d: '00 o, 06 m, 13 p, 21 m'});
    }
    _check('us_austin_tou', {_sat: '00 o'});
    _check('us_epb_night_shift', {_sat: '00 o, 05 p, 23 o'});
    _check('us_mlgw_tou', {
      _jan: '00 o, 04 p, 10 o',
      _jul: '00 o, 13 p, 19 o',
      _sat: '00 o',
      _jul5: '00 o',
      _dec24: '00 o',
    });
    _check('us_kub_tou', {
      _jan: '00 o, 05 p, 11 o',
      _jul: '00 o, 14 p, 20 o',
      _jul5: '00 o',
    });
    _check('us_epb_time_shift', {
      _jan: '00 o, 06 p, 10 o',
      _jul: '00 o, 15 p, 19 o',
      _jul5: '00 o',
    });
    _check('us_cleco_touch', {
      _jan: '00 o',
      _jul: '00 o, 13 p, 19 o',
      DateTime(2027, 9, 6): '00 o', // Labor Day
      _jul5: '00 o, 13 p, 19 o', // no observed day named
    });
    _check('us_demco_tou', {
      _jan: '00 o, 05 m, 06 p, 10 m, 18 p, 21 m, 23 o',
      _jul: '00 o, 05 m, 13 p, 20 m, 23 o',
      _sat: '00 o, 05 m, 06 p, 10 m, 18 p, 21 m, 23 o',
    });
    _check('us_coweta_tou', {
      _jan: '00 o, 05 p, 10 m, 23 o',
      _jul: '00 o, 05 m, 14 p, 20 m, 23 o',
      _apr: '00 o, 05 m, 23 o',
      _sat: '00 o, 05 m, 23 o',
      DateTime(2027, 9, 6): '00 o, 05 m, 23 o',
    });
    _check('us_entergy_tx_tod', {
      _jan: '00 o, 06 p, 10 o, 18 p, 22 o',
      _jul: '00 o, 13 p, 21 o',
      _jul5: '00 o',
    });
    _check('us_tx_reliant_nights', {_jan: '00 o, 06 p, 21 o'});
    _check('us_tx_txu_ev_nights', {_jan: '00 o, 05 p, 22 o'});
    _check('us_tx_constellation', {_jan: '00 o, 04 p'});
  });

  test('Midwest and Plains', () {
    _check('us_lansing_res1', {
      _jan: '00 o, 13 p, 20 o',
      _jul5: '00 o',
      _dec24: '00 o, 13 p, 20 o',
    });
    _check('us_duke_oh_td', {
      _jan: '00 o, 09 p, 14 o, 17 p, 21 o',
      _jul: '00 o, 11 p, 20 o',
      _good: '00 o',
      _jul5: '00 o',
      DateTime(2027, 10, 11): '00 o', // Columbus Day
      _dec24: '00 o, 09 p, 14 o, 17 p, 21 o',
    });
    _check('us_evergy_ks_tou', {
      _jan: '00 o, 06 m, 16 p, 20 m',
      _sat: '00 o, 06 m',
      _thanks: '00 o, 06 m',
    });
    _check('us_evergy_ks_two', {
      _jan: '00 o, 06 m',
      _jul: '00 o, 16 p, 20 o',
      DateTime(2027, 7, 17): '00 o',
    });
    _check('us_kypower_rstod', {_jan: '00 o, 07 p, 21 o', _sat: '00 o'});
    _check('us_fleming_mason_tod', {
      _jan: '00 o, 05 p, 11 o, 17 p, 22 o',
      _jul: '00 o, 14 p, 21 o',
      _sat: '00 o',
    });
    _check('us_xcel_mn_tod', {
      _jan: '00 o, 09 p, 21 o',
      _good: '00 o',
      _jul5: '00 o',
      _dec24: '00 o',
      DateTime(2027, 12, 31): '00 o',
    });
    _check('us_dakota_tod', {_jan: '00 o, 16 p, 23 o', _sat: '00 o'});
    _check('us_dakota_tod3', {
      _jan: '00 o, 07 p, 09 m, 16 p, 23 o',
      _thanks: '00 o',
    });
    _check('us_austinmn_tou',
        {_jan: '00 o, 08 m, 14 p, 19 m, 22 o', _sat: '00 o'});
    _check('us_rpu_tou', {_jan: '00 o, 08 m, 16 p, 20 m, 22 o', _sat: '00 o'});
    _check('us_swlp_tod', {_jan: '00 o, 09 p, 21 o', _thanks: '00 o'});
    _check('us_waunakee_rg2', {_jan: '00 o, 08 p, 20 o'});
    _check('us_mdu_tod', {_jan: '00 o, 12 p, 20 o', _sat: '00 o'});
    _check('us_nppd_ratewise', {
      _jan: '00 o, 07 p, 09 m, 16 p, 19 m, 22 o',
      _jul: '00 o, 07 m, 14 p, 19 m, 22 o',
      _sat: '00 o, 07 m, 22 o',
      _thanks: '00 o, 07 m, 22 o',
    });
    _check('us_jcremc_tou', {
      _jan: '00 o, 05 m, 08 p, 10 m, 18 p, 21 m, 23 o',
      _apr: '00 o, 05 m, 23 o',
      DateTime(2027, 5, 14): '00 o, 05 m, 23 o',
      DateTime(2027, 5, 17): '00 o, 05 m, 15 p, 19 m, 23 o',
      DateTime(2027, 9, 15): '00 o, 05 m, 15 p, 19 m, 23 o',
      DateTime(2027, 9, 16): '00 o, 05 m, 23 o',
      _sat: '00 o, 05 m, 23 o',
    });
    _check('us_boone_tou', {_jan: '00 o, 05 m, 07 p, 09 m, 16 p, 19 m, 23 o'});
  });

  test('East', () {
    _check('us_madison_nj_tou',
        {_jan: '00 o, 07 m, 15 p, 19 m, 23 o', _sat: '00 o'});
    _check('us_novec_ev', {_jan: '00 o, 06 p, 23 o', _sat: '00 o, 06 p, 23 o'});
    _check('us_pepco_md_tou', {
      _jan: '00 o, 06 p, 09 o, 17 p, 21 o',
      _jul: '00 o, 14 p, 19 o',
      DateTime(2027, 2, 15): '00 o', // Washington's Birthday
    });
    // Peak follows the clock change: an hour later in daylight time.
    _check('us_delmarva_de_tou', {
      _jan: '00 o, 09 p, 20 o',
      DateTime(2027, 3, 12): '00 o, 09 p, 20 o',
      DateTime(2027, 3, 15): '00 o, 10 p, 21 o',
      _jul5: '00 o, 10 p, 21 o',
      DateTime(2027, 11, 5): '00 o, 10 p, 21 o',
      DateTime(2027, 11, 8): '00 o, 09 p, 20 o',
      _sat: '00 o',
    });
    _check('us_eversource_nh_otod2', {
      _jan: '00 o, 13 p, 19 o',
      DateTime(2027, 1, 18): '00 o', // Martin Luther King Jr. Day
      _jul5: '00 o',
    });
    _check('us_roanoke_tod', {
      _jan: '00 o, 06 p, 09 o',
      DateTime(2027, 4, 15): '00 o, 06 p, 09 o',
      DateTime(2027, 4, 16): '00 o, 14 p, 18 o',
      DateTime(2027, 10, 15): '00 o, 14 p, 18 o',
      DateTime(2027, 10, 16): '00 o, 06 p, 09 o',
    });
    _check('us_dominion_nc_1t', {
      _jan: '00 o, 06:30 p, 12 o, 17 p, 21 o',
      _jul: '00 o, 13 p, 21 o',
      _good: '00 o',
    });
    _check('us_chec_tou', {
      _jan: '00 o, 05 m, 06 p, 09 m, 22 o',
      _jul: '00 o, 05 m, 15 p, 18 m, 22 o',
    });
    _check('us_concord_tod', {
      _jan: '00 m, 01 o, 05 m, 15 p, 19 m',
      _sat: '00 m, 01 o, 05 m',
    });
    _check('us_vec_11', {_jan: '00 o, 06 p, 22 o', _sat: '00 o'});
    _check('us_vec_12', {_jan: '00 o, 07 m, 17 p, 21 o', _thanks: '00 o'});
    _check('us_burlington_rt', {
      _jan: '00 o, 06 p, 22 o',
      _jul: '00 o, 12 p, 18 o',
      _apr: '00 o',
      _sat: '00 o',
    });
  });

  test('West', () {
    _check('us_riverside_dtou', {
      _jan: '00 o, 06 m, 16 p, 21 m, 23 o',
      _jul: '00 o, 06 m, 14 p, 19 m, 23 o',
      _sat: '00 o, 06 m, 16 p, 21 m, 23 o',
    });
    _check('us_lpea_tou', {
      _jan: '00 o, 06 p, 09 o, 17 p, 22 o',
      _sat: '00 o, 06 p, 09 o, 17 p, 22 o',
      _sun: '00 o',
      _thanks: '00 o',
    });
    _check('us_mpei_tou',
        {_jan: '00 o, 17 p, 22 o', _sat: '00 o, 17 p, 22 o', _sun: '00 o'});
    _check('us_holycross_tou',
        {_jan: '00 o, 16 p, 21 o', _sun: '00 o, 16 p, 21 o'});
    _check('us_pvrea_atou',
        {_sat: '00 o, 16 p, 21 o', _sun: '00 o', _thanks: '00 o'});
    _check('us_unitedpower_rtd1',
        {_sat: '00 o, 17 p, 21 o', _sun: '00 o', _thanks: '00 o'});
    _check('us_rmp_wy_tou', {
      _jan: '00 o, 07 p, 09 o, 17 p, 23 o',
      _sun: '00 o, 07 p, 09 o, 17 p, 23 o',
    });
    _check('us_nve_north_tou', {_jan: '00 o', _jul: '00 o, 18 p, 21 o'});
    _check('us_sps_nm_tou', {_jan: '00 o', _jul: '00 o, 12 p, 18 o'});
    _check('us_losalamos_tou',
        {_jan: '00 o, 17 p, 23 o', _sat: '00 o, 17 p, 23 o'});
    _check('us_uns_tou', {
      _jan: '00 o, 06 p, 09 o, 18 p, 21 o',
      _jul: '00 o, 15 p, 19 o',
      _jul5: '00 o',
      _dec24: '00 o',
    });
    _check('us_paloalto_e1tou', {_jan: '00 m, 09 o, 15 m, 16 p, 21 m'});
    _check('us_truckee_tou',
        {_jan: '00 o, 16 p, 21 o', _sat: '00 o, 16 p, 21 o'});
    _check('us_alameda_ev', {
      _jan: '00 o, 17 p, 21 o',
      DateTime(2027, 11, 26): '00 o', // the day after Thanksgiving
    });
    _check('us_healdsburg_e7', {
      _jan: '00 o, 13:30 p, 19:30 o',
      _sat: '00 o, 13:30 p, 19:30 o',
      _sun: '00 o',
      _jul5: '00 o',
    });
  });

  test('South Africa', () {
    _check('za_ekurhuleni_h', {
      _jan: '00 o, 06 m, 07 p, 09 m, 18 p, 21 m, 22 o',
      _jul: '00 o, 06 p, 08 m, 17 p, 20 m, 22 o',
      _sat: '00 o, 07 m, 12 o, 18 m, 20 o',
      _sun: '00 o, 18 m, 20 o',
      DateTime(2027, 6, 16): '00 o, 07 m, 12 o, 17 m, 19 o', // Youth Day
    });
    _check('za_twk_tou', {
      _jan: '00 o, 06 m, 07 p, 10 m, 18 p, 20 m, 22 o',
      _jul: '00 o, 06 p, 09 m, 17 p, 19 m, 22 o',
      _sat: '00 o, 07 m, 12 o, 18 m, 20 o',
      _sun: '00 o',
      DateTime(2027, 6, 16): '00 o, 06 p, 09 m, 17 p, 19 m, 22 o',
    });
    expect(_ids('ZA', null, 'Germiston'), contains('za_ekurhuleni_h'));
    expect(_ids('ZA', null, 'Caledon'), contains('za_twk_tou'));
    expect(_ids('ZA', null, 'Cape Town'), isNot(contains('za_twk_tou')));
  });

  test('holidays of PSE&G and Unitil', () {
    _check('us_nj_pseg_tou', {
      _thanks: '00 o, 06 m',
      DateTime(2027, 5, 31): '00 o, 06 m',
      // The calendar of PJM gives no Monday for 4 July 2027.
      _jul5: '00 o, 06 m, 16 p, 21 m',
    });
    final patriots = DateTime(2027, 4, 19), juneteenth = DateTime(2028, 6, 19);
    const work = '00 o, 06 m, 15 p, 20 o';
    _check('us_unitil_ma', {_jan: work, patriots: '00 o', juneteenth: '00 o'});
    _check('us_unitil_tou',
        {_jul5: '00 o', _thanks: '00 o', patriots: work, juneteenth: work});
  });

  test('only where the utility is', () {
    expect(_ids('US', 'US-WI', 'Waunakee, WI'), contains('us_waunakee_rg2'));
    expect(_ids('US', 'US-WI', 'Madison'), isNot(contains('us_waunakee_rg2')));
    expect(_ids('US', 'US-NJ', 'Madison, NJ'), contains('us_madison_nj_tou'));
    expect(_ids('US', 'US-MN', 'Austin, MN'), contains('us_austinmn_tou'));
    expect(_ids('US', 'US-TX', 'Austin'), contains('us_austin_tou'));
    expect(_ids('US', 'US-TX', 'Austin'), isNot(contains('us_austinmn_tou')));
    expect(_ids('US', 'US-MT'), contains('us_mdu_tod'));
    expect(_ids('US', 'US-IN'), contains('us_boone_tou'));
    // The pilot ends on 31 July 2027.
    expect(_ids('US', 'US-IN', '', DateTime(2027, 8, 2)),
        isNot(contains('us_boone_tou')));
  });

  test('none is chosen at once, none has a price, each has its kind', () {
    const ids = [
      'us_austin_tou',
      'us_madison_nj_tou',
      'us_lansing_res1',
      'us_mlgw_tou',
      'us_kub_tou',
      'us_epb_time_shift',
      'us_epb_night_shift',
      'us_mte_niteflex',
      'us_riverside_dtou',
      'us_cleco_touch',
      'us_demco_tou',
      'us_duke_oh_td',
      'us_evergy_ks_tou',
      'us_evergy_ks_two',
      'us_kypower_rstod',
      'us_fleming_mason_tod',
      'us_lpea_tou',
      'us_mpei_tou',
      'us_holycross_tou',
      'us_pvrea_atou',
      'us_unitedpower_rtd1',
      'us_xcel_mn_tod',
      'us_dakota_tod',
      'us_dakota_tod3',
      'us_austinmn_tou',
      'us_rpu_tou',
      'us_swlp_tod',
      'us_waunakee_rg2',
      'us_mdu_tod',
      'us_nppd_ratewise',
      'us_novec_ev',
      'us_rmp_wy_tou',
      'us_pepco_md_tou',
      'us_delmarva_de_tou',
      'us_eversource_nh_otod2',
      'us_roanoke_tod',
      'us_dominion_nc_1t',
      'us_chec_tou',
      'us_nve_north_tou',
      'us_sps_nm_tou',
      'us_losalamos_tou',
      'us_concord_tod',
      'us_jcremc_tou',
      'us_boone_tou',
      'us_coweta_tou',
      'us_cobb_niteflex',
      'us_uns_tou',
      'us_vec_11',
      'us_vec_12',
      'us_burlington_rt',
      'us_paloalto_e1tou',
      'us_truckee_tou',
      'us_alameda_ev',
      'us_healdsburg_e7',
      'us_entergy_tx_tod',
      'us_tx_reliant_nights',
      'us_tx_txu_ev_nights',
      'us_tx_constellation',
      'za_ekurhuleni_h',
      'za_twk_tou',
      'us_unitil_ma',
    ];
    for (final id in ids) {
      final r = tariffRules.firstWhere((r) => r.id == id);
      expect(r.where.every((w) => !w.auto), isTrue, reason: id);
      expect(r.prices, isEmpty, reason: id);
      expect(
          tariefSoort(id),
          r.bands.length > 2 ? TariefSoort.tijdvakken : TariefSoort.tweeTijden,
          reason: id);
    }
  });
}
