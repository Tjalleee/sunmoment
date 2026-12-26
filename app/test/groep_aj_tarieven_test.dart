// Presets added on 25 December 2026 (app/regels/tariffs.json): more utilities
// and regions with fixed cheap hours. Each line below is the timetable as the
// page of the utility gives it, on a day of each kind. Sources are in the
// rules.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';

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

void main() {
  test('United States, the West', () {
    _check('us_tep_tou', {
      _jan: '00 o, 06 p, 09 o, 18 p, 21 o',
      _jul: '00 o, 15 p, 19 o',
      _sat: '00 o',
      _jul5: '00 o',
      DateTime(2027, 12, 24): '00 o',
    });
    _check('us_sce_tou_d_5_8pm', {
      _jan: '00 o, 08 l, 17 m, 20 o',
      _jul: '00 o, 17 p, 20 o',
      DateTime(2027, 7, 17): '00 o, 17 m, 20 o',
    });
    _check('us_pge_eelec', {
      _jan: '00 o, 15 m, 16 p, 21 m',
      _sat: '00 o, 15 m, 16 p, 21 m',
    });
    _check('us_ladwp_r1b', {
      _jul: '00 o, 10 m, 13 p, 17 m, 20 o',
      _sat: '00 o',
    });
    _check('us_nve_south_tou',
        {_jan: '00 o', _jul: '00 o, 18 p, 21 o', _jul5: '00 o, 18 p, 21 o'});
    _check('us_idaho_s5', {
      _jan: '00 o, 06 p, 09 o, 17 p, 20 o',
      _sat: '00 o, 06 p, 09 o, 17 p, 20 o',
      _sun: '00 o',
      _jul: '00 o, 15 m, 19 p, 23 o',
      _jul5: '00 o',
    });
    _check('us_rmp_ut_tou', {
      _jan: '00 o, 18 p, 22 o',
      DateTime(2027, 7, 23): '00 o', // Pioneer Day, observed
      _sat: '00 o',
    });
    _check('us_pacific_or_tou', {_sun: '00 o, 17 p, 21 o'});
    _check('us_pacific_wa_tou',
        {_jan: '00 o, 06 p, 08 o, 16 p, 22 o', _jul: '00 o, 14 p, 22 o'});
    _check('us_epe_nm_tod', {
      _jan: '00 o',
      _jul: '00 m, 10 o, 17 p, 20 m',
      DateTime(2027, 7, 17): '00 m, 10 o, 17 m',
    });
  });

  test('United States, Colorado and Texas', () {
    _check('us_ftcollins_tod',
        {_jan: '00 o, 17 p, 21 o', _jul: '00 o, 14 p, 19 o', _jul5: '00 o'});
    _check('us_csu_energywise', {_jan: '00 o, 17 p, 21 o', _sat: '00 o'});
    _check('us_bhe_co_tou', {_jul: '00 o, 17 p, 20 o', _sat: '00 o'});
    _check('us_epe_tx_tod', {_jan: '00 o', _jul: '00 o, 14 p, 19 o'});
    _check('us_pec_tou', {
      _sat: '00 o, 05 m, 09 o, 17 m, 21 o',
      _jul: '00 o, 14 m, 16 p, 20 m, 21 o',
      DateTime(2027, 4, 14): '00 o, 17 m, 21 o',
    });
    // A town of its own does not show elsewhere in the state.
    expect(_ids('US', 'US-CO', 'Fort Collins'), contains('us_ftcollins_tod'));
    expect(_ids('US', 'US-CO', 'Denver'),
        isNot(anyOf(contains('us_ftcollins_tod'), contains('us_csu_energywise'))));
  });

  test('United States, the Midwest', () {
    _check('us_ameren_eve', {_sat: '00 o, 09 p, 21 o'});
    _check('us_ameren_overnight', {_jan: '00 o, 06 p, 22 o'});
    _check('us_ameren_smart', {
      _jan: '00 o, 06 p, 08 m, 18 p, 20 m, 22 o',
      _jul: '00 o, 06 m, 15 p, 19 m, 22 o',
      DateTime(2027, 11, 26): '00 o, 06 m, 22 o',
    });
    _check('us_liberty_mo_tc', {_sun: '00 o, 06 p, 22 o'});
    _check('us_pso_tod',
        {_jan: '00 o', _jul: '00 o, 14 p, 19 o', DateTime(2027, 10, 29): '00 o, 14 p, 19 o'});
    _check('us_mnpower_tod', {
      _jan: '00 o, 05 m, 15 p, 20 m, 23 o',
      _sat: '00 o, 05 m, 23 o',
    });
    _check('us_mge_tou_2027', {
      _jan: '00 o, 04 m, 16 p, 20 m, 22 o',
      _sat: '00 o, 04 m, 22 o',
    });
    _check('us_wps_rg5', {
      _jan: '00 o, 07 m, 16 p, 20 m, 22 o',
      _jul: '00 o, 07 m, 13 p, 19 m, 22 o',
      DateTime(2027, 12, 31): '00 o',
    });
    _check('us_alliant_wi_tod', {
      _jan: '00 o, 08 m',
      _jul: '00 o, 08 m, 14 p, 19 m',
      DateTime(2027, 9, 15): '00 o, 08 m',
    });
    _check('us_midamerican_tou', {
      _jan: '00 o, 08 m, 13 p, 18 m, 22 o',
      _sat: '00 o, 08 m, 22 o',
    });
    _check('us_aep_ohio_tou', {
      _jan: '00 o, 06 p, 09 o',
      _jul: '00 o, 14 p, 18 o',
      DateTime(2027, 2, 15): '00 o',
    });
    _check('us_consumers_night', {
      _jan: '00 o, 06 m, 14 p, 19 m, 23 o',
      _sat: '00 o',
    });
    _check('us_dte_overnight', {
      _jan: '00 m, 01 o, 07 m, 15 p, 19 m',
      _sat: '00 m, 01 o, 07 m',
    });
    // New periods from 1 January 2027 show from that day on.
    expect(_ids('US', 'US-WI', '', DateTime(2026, 12, 31)),
        isNot(contains('us_mge_tou_2027')));
    expect(_ids('US', 'US-WI', '', DateTime(2027, 1, 1)),
        contains('us_mge_tou_2027'));
  });

  test('United States, the South', () {
    _check('us_fpl_rtr', {
      _jan: '00 o, 06 p, 10 o, 18 p, 22 o',
      _jul: '00 o, 12 p, 21 o',
      _sat: '00 o',
    });
    _check('us_duke_fl_rst', {
      _jan: '00 o, 03 m, 05 p, 10 m, 18 p, 21 m',
      _jul: '00 o, 06 m, 18 p, 21 m',
      _sat: '00 o, 03 m',
      _jul5: '00 o, 06 m',
    });
    _check('us_teco_rsvp', {
      _jan: '00 o, 05 m, 06 p, 10 m, 23 o',
      _jul: '00 o, 06 m, 13 p, 18 m, 23 o',
      _sat: '00 o, 06 m, 23 o',
    });
    _check('us_al_rta', {
      _jan: '00 o, 05 p, 09 o',
      _jul: '00 o, 13 p, 19 o',
      DateTime(2027, 4, 14): '00 o',
      DateTime(2027, 5, 31): '00 o',
    });
    _check('us_desc_tou', {
      _jan: '00 m, 01 o, 05 m, 06 p, 09 m, 12 o, 15 m',
      DateTime(2027, 7, 17): '00 m, 01 o, 05 m, 16 p, 20 m',
    });
    _check('us_santee_rt',
        {_sun: '00 o, 06 p, 09 o', _jul: '00 o, 15 p, 18 o'});
    _check('us_apco_va_stou', {
      _jan: '00 o, 07 p, 10 m, 20 o',
      _jul: '00 o, 07 m, 16 p, 19 m, 20 o',
      DateTime(2027, 4, 14): '00 o, 07 m, 20 o',
    });
  });

  test('Standard time all year, and weeks around the clock change', () {
    // LG&E and KU: 1-5 p.m. standard time is 2-6 p.m. on the summer clock.
    _check('us_ku_rtod', {
      _jan: '00 o, 06 p, 10 o, 18 p, 22 o',
      DateTime(2027, 3, 12): '00 o, 06 p, 10 o, 18 p, 22 o',
      DateTime(2027, 3, 15): '00 o, 07 p, 11 o, 19 p, 23 o',
      _jul: '00 o, 14 p, 18 o',
      DateTime(2027, 11, 5): '00 o, 07 p, 11 o, 19 p, 23 o',
      DateTime(2027, 11, 8): '00 o, 06 p, 10 o, 18 p, 22 o',
    });
    _check('us_potomac_tou', {
      _jan: '00 o, 15 p, 20 o',
      DateTime(2027, 3, 15): '00 o, 16 p, 21 o',
      _jul: '00 o, 16 p, 21 o',
      DateTime(2027, 11, 8): '00 o, 15 p, 20 o',
    });
    _check('us_bge_rd', {
      _jan: '00 o, 06 p, 09 o, 17 p, 21 o',
      DateTime(2027, 3, 15): '00 o, 07 p, 10 o, 18 p, 22 o',
      DateTime(2027, 4, 5): '00 o, 06 p, 09 o, 17 p, 21 o',
      _jul: '00 o, 15 p, 20 o',
      DateTime(2027, 11, 1): '00 o, 07 p, 10 o, 18 p, 22 o',
      DateTime(2027, 11, 8): '00 o, 06 p, 09 o, 17 p, 21 o',
      DateTime(2027, 3, 26): '00 o', // Good Friday
    });
  });

  test('United States, the Northeast', () {
    _check('us_oru_tou', {
      _jan: '00 o, 10 m, 21 o',
      _jul: '00 o, 10 m, 12 p, 19 m, 21 o',
      DateTime(2027, 7, 17): '00 o, 10 m, 21 o',
    });
    _check('us_natgrid_ny_vtou', {
      _jan: '00 o, 07 m, 23 o',
      _jul: '00 o, 07 m, 14 p, 18 m, 23 o',
      DateTime(2027, 9, 15): '00 o, 07 m, 23 o',
    });
    _check('us_li_tod', {
      _jan: '00 o, 15 p, 19 o',
      DateTime(2027, 1, 18): '00 o', // Martin Luther King Jr. Day
      DateTime(2027, 11, 11): '00 o',
    });
    _check('us_li_super', {
      _jan: '00 o, 06 m, 15 p, 19 m, 22 o',
      _sat: '00 o, 06 m, 22 o',
    });
    _check('us_peco_tou', {
      _jan: '00 o, 06 m, 14 p, 18 m',
      _jul5: '00 o, 06 m',
    });
    _check('us_ppl_tou', {
      _jan: '00 o, 16 p, 20 o',
      _jul: '00 o, 14 p, 18 o',
      DateTime(2027, 11, 26): '00 o',
    });
    _check('us_fe_pa_tou', {
      _jan: '00 o, 06 m, 14 p, 21 m, 23 o',
      _sat: '00 o, 06 m, 23 o',
      // On-peak goes from 2–9 p.m. to 3–7 p.m. on 1 June 2027 (Pennsylvania
      // PUC, docket P-2026-3060298).
      DateTime(2027, 5, 31): '00 o, 06 m, 14 p, 21 m, 23 o',
      DateTime(2027, 6, 1): '00 o, 06 m, 15 p, 19 m, 23 o',
      DateTime(2027, 6, 5): '00 o, 06 m, 23 o',
      DateTime(2028, 1, 12): '00 o, 06 m, 15 p, 19 m, 23 o',
    });
    _check('us_ct_rate7', {_jul: '00 o, 12 p, 20 o', _sat: '00 o'});
    _check('us_nj_pseg_tou', {
      _jan: '00 o, 06 m, 16 p, 21 m',
      _sat: '00 o, 06 m',
    });
    _check('us_unitil_tou', {_jan: '00 o, 06 m, 15 p, 20 o', _sat: '00 o'});
    _check('us_gmp_r11', {_jan: '00 o, 13 p, 21 o', _sat: '00 o'});
    expect(_ids('US', 'US-NH'), ['us_unitil_tou', 'us_eversource_nh_otod2']);
    expect(_ids('US', 'US-MA'), ['us_unitil_ma']);
    expect(_ids('US', 'US-PA'), ['us_peco_tou', 'us_ppl_tou', 'us_fe_pa_tou']);
  });

  test('second batch: hours of the sources', () {
    _check('za_citypower_tou', {
      _jan: '00 o, 06 m, 07 p, 10 m, 18 p, 20 m, 22 o',
      _sat: '00 o, 07 m, 12 o, 18 m, 20 o',
      DateTime(2027, 4, 27): '00 o, 07 m, 12 o, 18 m, 20 o', // Freedom Day
      DateTime(2027, 3, 21): '00 o, 07 m, 12 o, 18 m, 20 o',
      DateTime(2027, 3, 22): '00 o, 07 m, 12 o, 18 m, 20 o',
      DateTime(2027, 12, 27): '00 o, 07 m, 12 o, 18 m, 20 o',
      DateTime(2027, 6, 13): '00 o, 17 m, 19 o',
    });
    _check('ca_ns_tod', {
      _jan: '00 o, 07 p, 12 m, 16 p, 23 o',
      _jul: '00 o, 07 m, 23 o',
      DateTime(2027, 2, 15): '00 o', // Heritage Day
      _sat: '00 o',
    });
    _check('ca_ns_tou', {
      _jan: '00 o, 07 p, 11 o, 17 p, 21 o',
      _jul: '00 o',
      DateTime(2027, 3, 29): '00 o', // Easter Monday
    });
    _check('us_hi_shift', {_jan: '00 m, 09 o, 17 p, 21 m'});
    _check('us_versant_eco', {
      _jan: '00 o, 07 p, 12 m, 16 p, 20 o',
      DateTime(2027, 3, 15): '00 o, 08 p, 13 m, 17 p, 21 o',
      DateTime(2027, 4, 5): '00 o, 07 p, 12 m, 16 p, 20 o',
      DateTime(2027, 4, 19): '00 o, 07 m, 20 o', // Patriots' Day
      DateTime(2027, 11, 1): '00 o, 08 p, 13 m, 17 p, 21 o',
      DateTime(2027, 11, 8): '00 o, 07 p, 12 m, 16 p, 20 o',
    });
    _check('us_nj_jcpl_rt', {
      _jan: '00 o, 08 p, 20 o',
      _jul: '00 o, 09 p, 21 o',
      _sat: '00 o',
    });
    _check('us_comed_tod', {_jan: '00 o, 06 m, 13 p, 19 m, 21 o'});
    _check('au_wa_midday', {_jan: '00 m, 09 o, 15 p, 21 m'});
    _check('au_qld_tou', {_jan: '00 m, 11 o, 16 p, 21 m'});
    _check('ch_geneve_double', {
      _jan: '00 o, 07 p, 22 o',
      _sat: '00 o, 17 p, 22 o',
    });
    _check('ch_lausanne_double', {_jan: '00 o, 08 p, 22 o', _sat: '00 o'});
    _check('ba_fbih_2tar', {
      _jan: '00 o, 07 p, 13 o, 16 p, 22 o',
      _jul: '00 o, 08 p, 14 o, 17 p, 23 o',
      _sat: '00 o, 07 p, 13 o, 16 p, 22 o',
      DateTime(2027, 7, 18): '00 o', // a Sunday
      DateTime(2027, 11, 1): '00 o, 07 p, 13 o, 16 p, 22 o',
    });
    _check('ba_rs_2tar', {
      _jan: '00 o, 06 p, 22 o',
      _jul: '00 o, 07 p, 23 o',
      _sat: '00 o',
    });
  });

  test('Austria: the winter price joins by itself on 1 October 2027', () {
    _check('at_snap', {
      _jul: '00 m, 10 o, 16 m',
      DateTime(2027, 9, 30): '00 m, 10 o, 16 m',
      DateTime(2027, 10, 1): '00 o, 05 m, 23 o',
      DateTime(2028, 4, 1): '00 m, 10 o, 16 m',
    });
    expect(_ids('AT', null, '', DateTime(2027, 3, 1)), isEmpty);
    expect(_ids('AT', null, '', DateTime(2027, 4, 1)), ['at_snap']);
  });

  test('second batch: each only where it holds', () {
    expect(_ids('CH', null, 'Genève'), contains('ch_geneve_double'));
    expect(_ids('CH', null, 'Lausanne', DateTime(2027, 1, 2)),
        contains('ch_lausanne_double'));
    expect(_ids('CH', null, 'Bern'), isNot(contains('ch_geneve_double')));
    expect(_ids('CH', null, 'Bern'), isNot(contains('ch_lausanne_double')));
    expect(_ids('ZA', null, 'Johannesburg'),
        ['za_eskom_homeflex', 'za_citypower_tou']);
    expect(_ids('CA', 'CA-NS'), ['ca_ns_tod', 'ca_ns_tou']);
    expect(_ids('US', 'US-ME'), ['us_versant_eco']);
    expect(_ids('AU', 'AU-WA'), ['au_wa_midday']);
    expect(_ids('BA'), ['ba_fbih_2tar', 'ba_rs_2tar']);
  });

  test('none is chosen at once', () {
    for (final r in tariffRules.where((r) => r.id.startsWith('us_'))) {
      expect(r.where.every((w) => !w.auto), isTrue, reason: r.id);
    }
  });
}
