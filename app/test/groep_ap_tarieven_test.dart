// Presets added on 25 December 2026 (app/regels/tariffs.json): the hours of
// suppliers in Switzerland, Japan and India and of grid companies in
// Australia, as their own page gives them. Sources are in the rules.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart';

List<String> _ids(String cc, [String? adm, String town = '', DateTime? now]) =>
    [
      for (final t in presetsFor(
          TariffPlace(cc == 'CH' ? Country.ch : Country.world,
              cc: cc, adm: adm, placeName: town),
          now: now ?? DateTime(2027, 1, 15)))
        t.id
    ];

/// The day as "00 o, 07 p, …": the band from each hour on (o off-peak, m
/// middle, p peak), only where it changes. Half hours as "13:30 o".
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

/// Wednesday in winter and in summer, a Saturday and a Sunday in winter.
final _win = DateTime(2027, 1, 13), _sum = DateTime(2027, 7, 14);
final _sat = DateTime(2027, 1, 16), _sun = DateTime(2027, 1, 17);

void _check(String id, Map<DateTime, String> days) => days.forEach(
    (d, s) => expect(_day(id, d), s, reason: '$id ${d.month}-${d.day}'));

void main() {
  test('Switzerland: weekdays dear, the weekend cheap', () {
    const weekdays = {
      'ch_primeo_double': '00 o, 06 p, 21 o',
      'ch_ebl_double': '00 o, 06 p, 21 o',
      'ch_sak_double': '00 o, 07 p, 19 o',
      'ch_romande_double': '00 o, 17 p, 22 o',
      'ch_oiken_double': '00 o, 08 p, 20 o',
      'ch_yverdon_double': '00 o, 07 p, 10 o, 17 p, 22 o',
      'ch_sefa_double': '00 o, 06 p, 10 o, 17 p, 22 o',
      'ch_eniwa_double': '00 o, 07 p, 12 o, 17 p, 22 o',
      'ch_bischofszell_double': '00 o, 05 p, 11 o, 17 p, 23 o',
      'ch_koelliken_double': '00 o, 07 p, 11 o, 16 p, 19 o',
    };
    weekdays.forEach((id, day) =>
        _check(id, {_win: day, _sum: day, _sat: '00 o', _sun: '00 o'}));
  });

  test('Switzerland: the same hours every day', () {
    const everyDay = {
      'ch_groupee_double': '00 o, 07 p, 12 o, 17 p, 23 o',
      'ch_genedis_double': '00 o, 06 p, 12 o, 17 p, 22 o',
      'ch_thun_double': '00 o, 06 p, 12:30 o, 17 p, 22 o',
      'ch_lutry_double': '00 o, 06 p, 22 o',
      'ch_monthey_double': '00 o, 06 p, 22 o',
      'ch_zermatt_double': '00 o, 06 p, 22 o',
      'ch_kallnach_double': '00 o, 07 p, 21 o',
      'ch_leukerbad_double': '00 o, 06 p, 22 o',
      'ch_susten_double': '00 o, 06 p, 22 o',
    };
    everyDay.forEach((id, day) =>
        _check(id, {_win: day, _sum: day, _sat: day, _sun: day}));
  });

  test('Switzerland: seasons, Saturdays and holidays', () {
    _check('ch_primeo_aktiv', {
      _win: '00 o, 06 m, 12 o, 17 p, 20 m, 23 o',
      _sum: '00 o, 06 m, 09 p, 12 o, 17 m, 23 o',
      _sun: '00 o, 06 m, 12 o, 17 p, 20 m, 23 o',
    });
    _check('ch_viteos_double',
        {_win: '00 o, 07 p, 23 o', _sat: '00 o, 07 p, 13:30 o', _sun: '00 o'});
    _check('ch_glarusnord_double', {
      _win: '00 o, 07 p, 20 o',
      _sum: '00 o, 07 p, 12 o, 17 p, 20 o',
      _sat: '00 o, 07 p, 13 o',
      DateTime(2027, 7, 17): '00 o',
      _sun: '00 o',
    });
    _check('ch_horgen_double', {
      _win: '00 o, 07 p, 13 o, 17 p, 23 o',
      _sat: '00 o, 17 p, 23 o',
    });
    // Good Friday and Ascension Day; EBL also 26 December.
    for (final id in ['ch_primeo_double', 'ch_ebl_double']) {
      _check(id, {DateTime(2027, 3, 26): '00 o', DateTime(2027, 5, 6): '00 o'});
    }
    _check('ch_ebl_double', {DateTime(2028, 12, 26): '00 o'});
    _check('ch_primeo_double', {DateTime(2028, 12, 26): '00 o, 06 p, 21 o'});
  });

  test('Switzerland: a town supplier only in its own towns', () {
    expect(_ids('CH', null, 'Thun'), contains('ch_thun_double'));
    expect(_ids('CH', null, 'Bern'), isNot(contains('ch_thun_double')));
    expect(_ids('CH', null, 'Bern'), contains('ch_groupee_double'));
    expect(
        _ids('CH', null, 'Thun', DateTime(2026, 12, 25)),
        isNot(contains('ch_thun_double')));
  });

  test('Japan', () {
    _check('jp_hepco_etime3', {_win: '00 o, 08 m, 13 p, 18 m, 22 o'});
    // 4 January and 29 December are rest days at Tohoku.
    for (final id in ['jp_tohoku_smart', 'jp_tohoku_nh']) {
      _check(id, {
        _win: '00 o, 08 p, 22 o',
        _sat: '00 o',
        DateTime(2027, 1, 4): '00 o',
        DateTime(2027, 12, 29): '00 o',
      });
    }
    _check('jp_tohoku_night8', {_win: '00 o, 07 p, 23 o', _sat: '00 o, 07 p, 23 o'});
    _check('jp_tohoku_night10', {_win: '00 o, 08 p, 22 o'});
    _check('jp_tohoku_night12', {_win: '00 o, 09 p, 21 o'});
    _check('jp_hokuriku_night12', {
      _win: '00 o, 08 p, 20 o',
      _sat: '00 o, 08 m, 20 o',
      DateTime(2027, 1, 4): '00 o, 08 m, 20 o',
    });
    _check('jp_chugoku_denka', {
      _win: '00 o, 09 p, 21 o',
      _sun: '00 o',
      DateTime(2027, 4, 30): '00 o, 09 p, 21 o',
    });
    _check('jp_yonden_denka_e', {
      _win: '00 o, 09 p, 23 o',
      DateTime(2027, 4, 30): '00 o',
      DateTime(2027, 1, 4): '00 o, 09 p, 23 o',
    });
    _check('jp_kyuden_night', {_win: '00 o, 08 p, 22 o', _sat: '00 o, 08 m, 22 o'});
    _check('jp_kyuden_jikantai', {_win: '00 o, 08 p, 22 o', _sat: '00 o, 08 p, 22 o'});
  });

  test('Shikoku: midday is cheap in spring and autumn only', () {
    _check('jp_yonden_hirutoku', {
      _win: '00 m',
      DateTime(2027, 3, 1): '00 m, 09 o, 15 m',
      DateTime(2027, 6, 30): '00 m, 09 o, 15 m',
      _sum: '00 m',
      DateTime(2027, 11, 30): '00 m, 09 o, 15 m',
      DateTime(2027, 12, 1): '00 m',
    });
    final p = TouPreset.fromRule(
        tariffRules.firstWhere((r) => r.id == 'jp_yonden_hirutoku'));
    expect(p.cheapHoursOn(_win), isEmpty);
    expect(presetSummary(p, now: _win), isEmpty);
    expect(presetSummary(p, now: DateTime(2027, 4, 1)), contains('09:00'));
    expect(p.cheapHoursOn(DateTime(2027, 4, 1)), '09:00–15:00');
  });

  test('India and Australia', () {
    _check('in_cg_tod', {_win: '00 m, 09 o, 17 m'});
    _check('in_od_tod', {_win: '00 m, 08 o, 16 m, 18 p'});
    _check('au_endeavour_tou', {
      _win: '00 m, 10 o, 14 m, 16 p, 20 m',
      _sat: '00 m, 10 o, 14 m',
      DateTime(2027, 6, 14): '00 m, 10 o, 14 m',
      DateTime(2027, 1, 26): '00 m, 10 o, 14 m',
    });
    _check('au_essential_tou', {_win: '00 o, 07 p, 10 o, 15 p, 22 o'});
    _check('au_sapn_tou', {_win: '00 m, 06 p, 10 o, 16 p'});
    _check('au_sapn_electrify', {_win: '00 m, 10 o, 16 m, 17 p, 21 m'});
    expect(_ids('IN', 'IN-CG'), contains('in_cg_tod'));
    expect(_ids('IN', 'IN-OD'), contains('in_od_tod'));
    expect(_ids('AU', 'AU-VIC'), isNot(contains('au_essential_tou')));
  });

  test('each has a name in words, no price, and is never chosen at once', () {
    const extra = ['in_cg_tod', 'in_od_tod', 'au_endeavour_tou',
        'au_essential_tou', 'au_sapn_tou', 'au_sapn_electrify'];
    final rules = tariffRules.where((r) =>
        r.id.startsWith('ch_') || r.id.startsWith('jp_') ||
        extra.contains(r.id));
    expect(rules.length, 46);
    for (final r in rules) {
      expect(r.where.every((w) => !w.auto), isTrue, reason: r.id);
      expect(tariefSoort(r.id), isNotNull, reason: r.id);
      expect(r.prices, isEmpty, reason: r.id);
    }
  });
}
