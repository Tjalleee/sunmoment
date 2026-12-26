// Germany, § 14a EnWG Modul 3: the hours of 72 more grid companies, from
// their own price sheets for 2027 (app/regels/tariffs.json, "grid_fee").
// Per company the quarters with cheap and dear hours, and such a day.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/regelboek_gen.dart';

/// The day as "00 o, 06 m, …": o cheap, m normal, p expensive.
String _day(TouPreset t, DateTime day) {
  final out = <String>[];
  Band? last;
  for (var q = 0; q < 96; q++) {
    final b = t.bandAt(DateTime(day.year, day.month, day.day, 0, q * 15), false);
    if (b == last) continue;
    last = b;
    final m = q * 15 % 60;
    out.add('${'${q ~/ 4}'.padLeft(2, '0')}${m == 0 ? '' : ':$m'} ${b.name[0]}');
  }
  return out.join(', ');
}

void main() {
  setUp(() => usePlaceZone('Europe/Berlin'));
  tearDown(() => usePlaceZone(null));

  const sheets = {
    'de_m3_donetz': ('1234', '00 o, 05:30 m, 15 p, 20 m, 23:30 o'),
    'de_m3_enervie': ('1234', '00 o, 04 m, 18 p, 21 m'),
    'de_m3_lsw': ('14', '00 o, 05 m, 17 p, 21 m, 23 o'),
    'de_m3_mannheim': ('14', '00 o, 06 m, 16 p, 20 m'),
    'de_m3_krefeld': ('1234', '00 o, 05 m, 16 p, 21 m'),
    'de_m3_saarbruecken': ('14', '00 o, 06 m, 17 p, 19 m'),
    'de_m3_energis': ('14', '00 o, 06 m, 16 p, 21 m'),
    'de_m3_odr': ('23', '00 p, 06 m, 10 o, 17 m, 22 p'),
    'de_m3_svo': ('14', '00 o, 05 m, 16 p, 21 m, 23 o'),
    'de_m3_thuega': ('14', '00 o, 06:30 m, 10:15 p, 13:45 m, 17:15 p, 19:15 m'),
    'de_m3_flensburg': ('23', '00 m, 06 p, 09 m, 11 o, 16 m, 18 p, 22 m'),
    'de_m3_kaiserslautern': ('14', '00 o, 06:15 m, 07 p, 21:15 m, 23:30 o'),
    'de_m3_aschaffenburg': ('1234', '00 o, 06:15 m, 17 p, 19 m'),
    'de_m3_schweinfurt': ('14', '00 o, 03 m, 11:30 p, 12:30 m, 17 p, 18 m'),
    'de_m3_bamberg': ('14', '00 m, 02 o, 03 m, 17 p, 19 m'),
    'de_m3_dueren': ('1234', '00 o, 06:30 m, 14 p, 19:30 m'),
    'de_m3_ludwigsburg': ('14', '00 o, 06 m, 16 p, 22 o'),
    'de_m3_zwickau': ('1234', '00 m, 01 o, 04 m, 11 p, 13 m, 17:30 p, 18:30 m'),
    'de_m3_goerlitz': ('1234', '00 o, 06 m, 07 p, 09 m, 11 p, 12 m, 17 p, 19 m, 22 o'),
    'de_m3_nordhausen': ('1234', '00 o, 05 m, 09 p, 13:30 m, 16:15 p, 19:30 m'),
    'de_m3_gotha': ('14', '00 o, 06 m, 10:45 p, 13:15 m, 17:15 p, 18:30 m, 22 o'),
    'de_m3_weimar': ('14', '00 m, 01 o, 05:15 m, 10:45 p, 12:45 m, 16:30 p, 20 m'),
    'de_m3_albstadt': ('14', '00 o, 06 m, 17 p, 21 m'),
    'de_m3_schwaebisch_hall': ('14', '00 o, 07:30 m, 11 p, 14 m, 18 p, 20 m, 22 o'),
    'de_m3_baden_baden': ('1234', '00 o, 05:30 m, 17:15 p, 23 m'),
    'de_m3_ravensburg': ('1234', '00 o, 06 m, 17 p, 22 m'),
    'de_m3_albwerk': ('1234', '00 m, 08 o, 16:30 m, 17 p, 22:30 m'),
    'de_m3_rastatt': ('14', '00 o, 06 m, 11:30 p, 13:30 m, 17 p, 20 m'),
    'de_m3_bocholt': ('1234', '00 o, 05 m, 16:30 p, 20:30 m'),
    'de_m3_greifswald': ('14', '00 o, 06 m, 17 p, 19 m, 23 o'),
    'de_m3_bruchsal': ('1234', '00 o, 02 m, 10:45 p, 12:30 m, 19 p, 22 m'),
    'de_m3_sindelfingen': ('1234', '00 m, 10 o, 14 m, 16:30 p, 22 m'),
    'de_m3_neubrandenburg': ('14', '00 o, 07:30 m, 11 p, 13 m, 17:45 p, 20 m, 22 o'),
    'de_m3_villingen_schwenningen': ('23', '00 o, 04:15 m, 07 p, 15:15 m, 23:30 o'),
    'de_m3_ansbach': ('23', '00 m, 02 o, 05 m, 17:15 p, 20:15 m'),
    'de_m3_amberg': ('1234', '00 m, 06 p, 09 o, 17 p, 20 m'),
    'de_m3_brandenburg': ('14', '00 o, 06:45 m, 08:45 p, 13:30 m, 16:45 p, 22:15 m, 23:45 o'),
    'de_m3_eregio': ('1234', '00 o, 06 m, 15 p, 20 m'),
    'de_m3_lokalwerke': ('1234', '00 o, 06 m, 16:30 p, 21 m'),
    'de_m3_rosenheim': ('14', '00 o, 06:15 m, 16 p, 19 m'),
    'de_m3_ostmuensterland': ('1234', '00 m, 00:15 o, 06:15 m, 15:30 p, 19:45 m'),
    'de_m3_gronau': ('1234', '00 o, 06 m, 16:30 p, 21 m'),
    'de_m3_rheine': ('1234', '00 o, 06 m, 17 p, 21 m'),
    'de_m3_weinheim': ('14', '00 o, 09 m, 17 p, 20:30 m'),
    'de_m3_wittenberg': ('14', '00 o, 05 m, 17 p, 20 m, 22 o'),
    'de_m3_vwew': ('1234', '00 o, 05 m, 17 p, 20 m'),
    'de_m3_heidelberg': ('12', '00 m, 01 o, 05 m, 09 p, 11 m, 17 p, 19 m'),
    'de_m3_lingen': ('14', '00 o, 05 m, 11:30 p, 14:30 m, 23 o'),
    'de_m3_schwabach': ('24', '00 o, 06 m, 17 p, 21 m'),
    'de_m3_heinsberg': ('14', '00 o, 06 m, 17 p, 20 m'),
    'de_m3_lohr_karlstadt': ('23', '00 m, 10 o, 15 m, 17 p, 22 m'),
    'de_m3_frankenthal': ('1234', '00 m, 02:15 o, 05:45 m, 09:45 p, 22:15 m'),
    'de_m3_warendorf': ('14', '00 o, 06 m, 16:30 p, 19 m'),
    'de_m3_huntetal': ('14', '00 o, 05:45 m, 17 p, 19:30 m, 23:45 o'),
    'de_m3_osterholz': ('14', '00 o, 07 m, 11 p, 13 m, 17 p, 19 m, 23 o'),
    'de_m3_heilbronner_land': ('1234', '00 o, 06 m, 17 p, 20 m'),
    'de_m3_kempen': ('1234', '00 m, 01 o, 05:15 m, 17 p, 19 m'),
    'de_m3_luenen': ('14', '00 o, 06:45 m, 08:30 p, 15:15 m, 17:15 p, 21:15 m, 23 o'),
    'de_m3_leinenetz': ('34', '00 o, 06:15 m, 17:15 p, 19:15 m, 23:30 o'),
    'de_m3_bietigheim': ('14', '00 m, 01 o, 05:45 m, 17 p, 19:45 m'),
    'de_m3_duelmen': ('1234', '00 o, 06 m, 15 p, 20 m'),
    'de_m3_greven': ('14', '00 m, 01 o, 06 m, 11:30 p, 13 m, 17:30 p, 18:30 m'),
    'de_m3_witten': ('14', '00 m, 00:30 o, 05:30 m, 11 p, 13 m, 17:45 p, 20:15 m'),
    'de_m3_steinfurt': ('1234', '00 m, 01 o, 05:15 m, 17 p, 19 m'),
    'de_m3_emsdetten': ('14', '00 o, 05 m, 17 p, 19:30 m'),
    'de_m3_potsdam': ('14', '00 o, 06 m, 11:15 p, 13:15 m, 17 p, 19:45 m'),
    'de_m3_peine': ('14', '00 o, 06:15 m, 18 p, 20:15 m, 23:30 o'),
    'de_m3_bad_kreuznach': ('14', '00 o, 07 m, 11 p, 13 m, 16 p, 20 o'),
    'de_m3_swl_lengerich': ('1234', '00 m, 03 o, 04 m, 12 p, 14 m'),
    'de_m3_stade': ('34', '00 o, 06 m, 17 p, 21 m'),
    'de_m3_homburg': ('14', '00 o, 06:30 m, 11:30 p, 12:30 m, 18 p, 20 m, 23 o'),
    'de_m3_deggendorf': ('23', '00 m, 10:15 o, 15:15 m, 18 p, 20:30 m'),
  };

  test('72 more companies, the hours as the price sheets give them', () {
    expect(sheets.length, 72);
    for (final MapEntry(key: id, value: (quarters, hours)) in sheets.entries) {
      final t = gridFeePresets.firstWhere((t) => t.id == id);
      for (var q = 1; q <= 4; q++) {
        final want = quarters.contains('$q') ? hours : '00 m';
        // The first and the last day of the quarter, and a weekend day.
        for (final d in [
          DateTime(2027, q * 3 - 2, 1),
          DateTime(2027, q * 3 + 1, 0),
          DateTime(2027, q * 3 - 1, 14),
        ]) {
          expect(_day(t, d), want, reason: '$id $d');
        }
      }
    }
  });

  test('each company has its own name', () {
    final fees = tariffRules.where((r) => r.gridFee).toList();
    expect({for (final r in fees) r.label}.length, fees.length);
  });
}
