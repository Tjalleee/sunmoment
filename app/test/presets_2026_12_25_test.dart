// Presets of large suppliers and grid operators (app/regels/tariffs.json,
// 25 December 2026): the hours, the seasons and the holidays per rule, and
// that none is ever chosen at once. Sources and dates are in the rules.
import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/ui/contract_fields.dart';

final _now = DateTime(2027, 1, 15);

TariffPlace _place(String cc, [String? adm]) =>
    TariffPlace(Country.world, cc: cc, adm: adm);

List<String> _ids(TariffPlace p) =>
    [for (final t in presetsFor(p, now: _now)) t.id];

/// The band of rule [id] at [t], with the rule's own holidays.
Band _band(String id, DateTime t) {
  final rule = tariffRules.firstWhere((r) => r.id == id);
  final set = HolidaySet.byName(rule.holidays ?? '');
  final holiday = set != null && isHoliday(set, t);
  return TouPreset.fromRule(rule).bandAt(t, holiday);
}

void _day(String id, DateTime day, Map<int, Band> hours) {
  hours.forEach((h, b) => expect(
      _band(id, DateTime(day.year, day.month, day.day, h)), b,
      reason: '$id $day $h:00'));
}

const _o = Band.offPeak, _m = Band.mid, _p = Band.peak, _l = Band.low;

void main() {
  test('each place gets its own plans, never one chosen at once', () {
    final pl = _ids(_place('PL'));
    expect(pl, [
      'pl_g12',
      'pl_g12_pge',
      'pl_g12w',
      'pl_g12w_pge',
      'pl_g12w_stoen',
      'pl_g12w_enea',
      'pl_g12_sezon'
    ]);
    expect(_ids(_place('GR')), ['gr_g1n']);
    expect(_ids(_place('PK')), ['pk_tou']);
    expect(_ids(_place('JP')),
        containsAll(['jp_chubu_smart', 'jp_kyuden_ohisama']));
    expect(_ids(_place('US', 'US-CA')),
        containsAll(['us_sce_tou_d_4_9pm', 'us_smud_tod', 'us_sdge_tou_dr1']));
    expect(_ids(_place('US', 'US-OR')), ['us_pge_or_tod', 'us_pacific_or_tou']);
    expect(_ids(_place('US', 'US-MI')),
        containsAll(['us_dte_tod_3_7', 'us_consumers_summer']));
    for (final p in [
      _place('PL'),
      _place('GR'),
      _place('PK'),
      _place('US', 'US-OR'),
    ]) {
      expect(defaultPresetFor(p, now: _now), isNull, reason: p.iso);
    }
  });

  test('Poland: G12 and G12w per grid operator', () {
    // A Wednesday in January and one in July.
    final jan = DateTime(2027, 1, 13), jul = DateTime(2027, 7, 14);
    for (final d in [jan, jul]) {
      _day('pl_g12', d, {5: _o, 6: _p, 13: _o, 14: _o, 15: _p, 22: _o});
      _day('pl_g12w', d, {5: _o, 12: _p, 14: _o, 15: _p, 23: _o});
      _day('pl_g12w_stoen', d, {5: _o, 14: _p, 21: _p, 22: _o});
      _day('pl_g12w_enea', d, {5: _o, 14: _p, 20: _p, 21: _o});
    }
    for (final id in ['pl_g12_pge', 'pl_g12w_pge']) {
      _day(id, jan, {14: _o, 15: _p, 16: _p, 22: _o});
      _day(id, jul, {14: _p, 15: _o, 16: _o, 17: _p, 22: _o});
    }
    _day('pl_g12_sezon', jan, {3: _o, 9: _p, 11: _o, 12: _o, 13: _p, 22: _o});
    _day('pl_g12_sezon', jul, {3: _p, 4: _o, 6: _p, 9: _o, 16: _o, 17: _p});
  });

  test('Poland: weekends and days off are cheap with G12w, not with G12', () {
    final free = {
      'Saturday': DateTime(2027, 1, 16),
      'Epiphany': DateTime(2027, 1, 6),
      'Easter Monday': DateTime(2027, 3, 29),
      'Constitution Day': DateTime(2027, 5, 3),
      'Corpus Christi': DateTime(2027, 5, 27),
      'Independence Day': DateTime(2027, 11, 11),
      'Christmas Eve': DateTime(2027, 12, 24),
    };
    free.forEach((name, d) {
      for (final id in [
        'pl_g12w',
        'pl_g12w_pge',
        'pl_g12w_stoen',
        'pl_g12w_enea'
      ]) {
        expect(_band(id, d.add(const Duration(hours: 10))), _o,
            reason: '$id $name');
      }
      expect(_band('pl_g12', d.add(const Duration(hours: 10))), _p,
          reason: name);
    });
  });

  test('Greece: the midday and night zones move with the season', () {
    _day('gr_g1n', DateTime(2027, 3, 31),
        {2: _o, 4: _o, 5: _p, 11: _p, 12: _o, 14: _o, 15: _p});
    _day('gr_g1n', DateTime(2027, 4, 1),
        {2: _o, 3: _o, 4: _p, 11: _o, 14: _o, 15: _p});
    _day('gr_g1n', DateTime(2027, 11, 1), {4: _o, 11: _p, 14: _o});
  });

  test('Pakistan: four dear evening hours, per season', () {
    _day('pk_tou', DateTime(2027, 1, 13), {16: _o, 17: _p, 20: _p, 21: _o});
    _day('pk_tou', DateTime(2027, 4, 14), {17: _o, 18: _p, 21: _p, 22: _o});
    _day('pk_tou', DateTime(2027, 7, 14), {18: _o, 19: _p, 22: _p, 23: _o});
    _day('pk_tou', DateTime(2027, 10, 13), {17: _o, 18: _p, 21: _p, 22: _o});
  });

  test('United States: SMUD, SDG&E, Portland General, DTE, Consumers', () {
    final jan = DateTime(2027, 1, 13), jul = DateTime(2027, 7, 14);
    final sat = DateTime(2027, 7, 17);
    _day('us_smud_tod', jan, {11: _o, 13: _o, 17: _p, 20: _o});
    _day('us_smud_tod', jul, {11: _o, 12: _m, 17: _p, 19: _p, 20: _m});
    _day('us_smud_tod', sat, {13: _o, 18: _o});
    _day('us_sdge_tou_dr1', jan,
        {3: _l, 6: _o, 10: _l, 13: _l, 14: _o, 16: _p, 21: _o});
    _day('us_sdge_tou_dr1', sat, {8: _l, 13: _l, 14: _o, 16: _p, 21: _o});
    _day('us_pge_or_tod', jan, {6: _o, 7: _m, 16: _m, 17: _p, 21: _o});
    _day('us_pge_or_tod', sat, {8: _o, 18: _o});
    _day('us_dte_tod_3_7', jan, {14: _o, 15: _p, 18: _p, 19: _o});
    _day('us_dte_tod_3_7', sat, {16: _o});
    _day('us_consumers_summer', jan, {15: _o});
    _day('us_consumers_summer', jul, {13: _o, 14: _p, 18: _p, 19: _o});
  });

  test('APS: the lowest hours at midday in winter', () {
    _day('us_aps_tou_4_7', DateTime(2027, 1, 13),
        {9: _o, 10: _l, 14: _l, 15: _o, 16: _p, 19: _o});
    _day('us_aps_tou_4_7', DateTime(2027, 7, 14), {12: _o, 16: _p, 19: _o});
  });

  test('US holidays follow each company, also when they move', () {
    // Presidents Day; the Portland list does not have it.
    final pres = DateTime(2027, 2, 15);
    _day('us_aps_tou_4_7', pres, {12: _o, 17: _o});
    _day('us_smud_tod', pres, {18: _o});
    _day('us_xcel_co_tou', pres, {18: _o});
    _day('us_pge_or_tod', pres, {18: _p});
    // Independence Day 2027 is a Sunday: the Monday counts where it moves.
    final moved = DateTime(2027, 7, 5);
    _day('us_aps_tou_4_7', moved, {17: _o});
    _day('us_pge_or_tod', moved, {18: _o});
    _day('us_smud_tod', moved, {18: _p});
    _day('us_xcel_co_tou', moved, {18: _p});
    // Thanksgiving, everywhere.
    for (final id in [
      'us_aps_tou_4_7',
      'us_pge_or_tod',
      'us_smud_tod',
      'us_xcel_co_tou'
    ]) {
      _day(id, DateTime(2027, 11, 25), {18: _o});
      _day(id, DateTime(2027, 11, 24), {18: _p});
    }
    // SDG&E: a holiday has the weekend's morning, its evening stays dear.
    _day('us_sdge_tou_dr1', DateTime(2027, 11, 25), {8: _l, 17: _p});
  });

  test('Japan: Chubu dear at midday on workdays, Kyushu cheap', () {
    final wed = DateTime(2027, 1, 13);
    _day('jp_chubu_smart', wed,
        {7: _o, 8: _m, 10: _p, 16: _p, 17: _m, 21: _m, 22: _o});
    // A Saturday, a national holiday and one of the company's own days.
    for (final d in [
      DateTime(2027, 1, 16),
      DateTime(2027, 2, 11),
      DateTime(2027, 12, 30)
    ]) {
      _day('jp_chubu_smart', d, {7: _o, 12: _m, 22: _o});
    }
    _day('jp_kyuden_ohisama', wed,
        {7: _m, 8: _p, 10: _o, 15: _o, 16: _p, 17: _p, 18: _m});
  });

  test('Great Britain and New Zealand: more suppliers, hours only', () {
    final wed = DateTime(2027, 1, 13), sat = DateTime(2027, 1, 16);
    for (final d in [wed, sat]) {
      _day('gb_eon_next_drive', d, {0: _o, 5: _o, 6: _p, 23: _p});
      _day('gb_edf_ev', d, {0: _o, 5: _o, 6: _p, 22: _p, 23: _o});
      _day('nz_genesis_evhome', d, {6: _o, 7: _p, 20: _p, 21: _o});
      _day('nz_mercury_flex', d,
          {6: _o, 7: _p, 10: _p, 11: _o, 16: _o, 17: _p, 21: _p, 22: _o});
    }
    _day('nz_electrickiwi_movemaster', wed,
        {6: _o, 7: _p, 9: _m, 16: _m, 17: _p, 21: _m, 23: _o});
    _day('nz_electrickiwi_movemaster', sat, {6: _o, 8: _m, 18: _m, 23: _o});
    for (final r in tariffRules) {
      if (!r.id.startsWith('gb_') && !r.id.startsWith('nz_')) continue;
      expect(r.where.single.auto, isFalse, reason: r.id);
      expect(r.prices, isEmpty, reason: r.id);
    }
  });

  test('the summary names the hours of this season', () {
    String on(String id, int month) =>
        TouPreset.fromRule(tariffRules.firstWhere((r) => r.id == id))
            .cheapHoursOn(DateTime(2027, month, 15));
    expect(on('gr_g1n', 1), '02:00–05:00, 12:00–15:00');
    expect(on('gr_g1n', 6), '02:00–04:00, 11:00–15:00');
    expect(on('pl_g12_pge', 1), '13:00–15:00, 22:00–06:00');
    expect(on('pl_g12w_pge', 7), '15:00–17:00, 22:00–06:00');
    expect(on('pk_tou', 7), '23:00–19:00');
    expect(on('us_smud_tod', 1), '20:00–17:00');
    expect(on('us_smud_tod', 7), '00:00–12:00');
    // No dear hour in winter: the hours of the summer stay.
    expect(on('us_consumers_summer', 1), '19:00–14:00');
    // One set of hours all year.
    expect(on('pl_g12', 7), '13:00–15:00, 22:00–06:00');
  });

  testWidgets('Poland: the operator is in the title, also at large text',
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
                              place: _place('PL'),
                              currency: 'PLN',
                              offersDynamic: false,
                              onChanged: (v) => set(() => c = v!))))))));
      for (final name in ['PGE', 'Stoen', 'Enea']) {
        expect(find.textContaining('G12w, $name'), findsOneWidget);
      }
      expect(t.takeException(), isNull);
      final pick = find.byKey(const ValueKey('preset_pl_g12w_pge'));
      await t.ensureVisible(pick);
      await t.tap(pick);
      await t.pump();
      expect(c.preset, 'pl_g12w_pge');
    });
  });
}
