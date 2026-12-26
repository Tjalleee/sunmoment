// Review of 4 December 2026 (rule book and country rules): Portugal's
// weekly bi-horária cycle and the bi-horária question (ERSE), New
// Zealand's time-varying price plan (Electricity Authority).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/regelboek.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/regelboek_gen.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/contract_fields.dart' show billBandCode;
import 'package:sunmoment/ui/today/ask_cards.dart';

import 'helpers_preset.dart';

Band _band(String id, DateTime wall) =>
    TariffSchedule(preset: presetById(id)).bandAt(wall);

void main() {
  setUp(() => useLanguage(AppLanguage.en));

  group('Portugal, bi-horária ciclo semanal (ERSE)', () {
    // 2026-12-07 is a Monday, 12-12 a Saturday, 12-13 a Sunday.
    test('weekdays 00:00–07:00, Saturday three blocks, Sunday all day', () {
      expect(_band('pt_bi_semanal', DateTime(2026, 12, 7, 6, 45)),
          Band.offPeak);
      expect(_band('pt_bi_semanal', DateTime(2026, 12, 7, 7, 15)), Band.peak);
      expect(_band('pt_bi_semanal', DateTime(2026, 12, 7, 23)), Band.peak);
      expect(_band('pt_bi_semanal', DateTime(2026, 12, 12, 8)), Band.offPeak);
      expect(_band('pt_bi_semanal', DateTime(2026, 12, 12, 10)), Band.peak);
      expect(_band('pt_bi_semanal', DateTime(2026, 12, 12, 15)), Band.offPeak);
      expect(_band('pt_bi_semanal', DateTime(2026, 12, 12, 21)), Band.peak);
      expect(_band('pt_bi_semanal', DateTime(2026, 12, 12, 23)), Band.offPeak);
      expect(_band('pt_bi_semanal', DateTime(2026, 12, 13, 13)), Band.offPeak);
    });

    test('2027 change: weekdays 00:30–07:30, the half year in between '
        'counts only what holds in both', () {
      // 2027-09-01 and 2028-02-02 are Wednesdays.
      expect(_band('pt_bi_semanal', DateTime(2027, 9, 1, 0, 15)), Band.peak);
      expect(_band('pt_bi_semanal', DateTime(2027, 9, 1, 7, 15)), Band.peak);
      expect(_band('pt_bi_semanal', DateTime(2027, 9, 1, 1)), Band.offPeak);
      expect(_band('pt_bi_semanal', DateTime(2028, 2, 2, 7, 15)),
          Band.offPeak);
      expect(_band('pt_bi_semanal', DateTime(2028, 2, 2, 0, 15)), Band.peak);
    });

    test('2027 change on Saturday: one dear block from 17:00', () {
      // 2027-07-03 and 2028-01-08 are Saturdays, 2027-07-04 a Sunday.
      Band? at(int y, int m, int d, int h) =>
          _band('pt_bi_semanal', DateTime(y, m, d, h));
      for (final (h, b) in [
        (8, Band.offPeak),
        (10, Band.peak),
        (15, Band.offPeak),
        (18, Band.peak),
        (23, Band.peak),
      ]) {
        expect(at(2027, 7, 3, h), b, reason: '2027, $h:00');
      }
      for (final (h, b) in [
        (10, Band.offPeak),
        (16, Band.offPeak),
        (17, Band.peak),
        (23, Band.peak),
      ]) {
        expect(at(2028, 1, 8, h), b, reason: '2028, $h:00');
      }
      expect(at(2027, 6, 26, 23), Band.offPeak);
      expect(at(2027, 7, 4, 18), Band.offPeak);
    });

    test('mainland only, on the bill as vazio', () {
      List<String> ids(String town) => [
            for (final p in presetsFor(
                TariffPlace(Country.world, cc: 'PT', placeName: town)))
              p.id
          ];
      expect(ids('Lisbon'), contains('pt_bi_semanal'));
      expect(ids('Funchal'), isNot(contains('pt_bi_semanal')));
      expect(ids('Horta'), isNot(contains('pt_bi_semanal')));
      expect(billBandCode('pt_bi_semanal', Band.offPeak), 'vazio');
      expect(billBandCode('pt_bi_semanal', Band.peak), 'fora de vazio');
    });
  });

  group('Portugal, the bi-horária question', () {
    Settings home(String town, double lat, double lon) => Settings(
        country: Country.world,
        placeName: town,
        lat: lat,
        lon: lon,
        placeCc: 'PT',
        hasPanels: true);

    test('asked on day 3, with the hours of the place', () {
      final now = DateTime(2026, 12, 7, 12);
      final lisbon = home('Lisbon', 38.7, -9.1);
      expect(countryQuestionDue(lisbon, useDay: 2, now: now), isNull);
      final q = countryQuestionDue(lisbon, useDay: 3, now: now);
      expect(q?.meta.id, 'q-pt-bi');
      expect(countryQuestionTariff(lisbon, q!, now: now)?.id, 'pt_bi');
      final funchal = home('Funchal', 32.6, -16.9);
      final qf = countryQuestionDue(funchal, useDay: 3, now: now);
      expect(qf?.meta.id, 'q-pt-bi');
      expect(countryQuestionTariff(funchal, qf!, now: now)?.id,
          'pt_bi_madeira');
    });
  });

  test('New Zealand: the time-varying plan, with its official page', () {
    final f = factRules.firstWhere((r) => r.meta.id == 'nz-time-varying-offer');
    expect(f.kind, FactKind.timeVaryingOffer);
    expect(f.where, 'NZ');
    expect(f.meta.sourceUrl, startsWith('https://www.ea.govt.nz/'));
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.regelFeitTijd, isNotEmpty, reason: '$l');
      expect(S.regelFeitTijdTitel, isNotEmpty, reason: '$l');
    }
  });

  test('Spain: surplus settled per month and capped, with the BOE page', () {
    final f = factRules.firstWhere((r) => r.meta.id == 'es-surplus-capped');
    expect(f.kind, FactKind.surplusCapped);
    expect(f.where, 'ES');
    expect(f.meta.sourceUrl, startsWith('https://www.boe.es/'));
    for (final l in AppLanguage.values) {
      useLanguage(l);
      expect(S.regelFeitOverschot, isNotEmpty, reason: '$l');
      expect(S.regelFeitOverschotTitel, isNotEmpty, reason: '$l');
    }
  });
}
