// Cycle 3, group Q (angles 161–170: environment and grid), 17 November
// 2026. internal notes. Every test here
// failed before its fix.
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/ev_charge.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/price_advice.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/settings.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/today/flex_card.dart';

import 'helpers_preset.dart';

Band _band(String id, DateTime wall) =>
    TariffSchedule(preset: presetById(id)).bandAt(wall);

List<String> _ids(String town) => [
      for (final p in presetsFor(TariffPlace(Country.world,
          cc: 'PT', placeName: town)))
        p.id
    ];

void main() {
  setUp(() => useLanguage(AppLanguage.nl));
  tearDown(() => usePlaceZone(null));

  group('168: islands with their own hours (Portugal)', () {
    test('Funchal gets Madeira\'s bi-horário, not the mainland\'s', () {
      expect(_ids('Funchal'), ['pt_bi_madeira']);
      expect(_ids('Lisbon'), ['pt_bi', 'pt_bi_semanal']);
      expect(_ids('Ponta Delgada'), ['pt_bi_acores']);
      expect(_ids('Angra do Heroísmo'), ['pt_bi_acores']);
      expect(_ids('Horta'), ['pt_bi_acores']);
    });

    test('Madeira: vazio 23:00–09:00 (ERSE), also after 2027', () {
      for (final d in [DateTime(2026, 11, 18), DateTime(2028, 2, 1)]) {
        Band at(int h, [int m = 0]) =>
            _band('pt_bi_madeira', DateTime(d.year, d.month, d.day, h, m));
        expect(at(22, 30), Band.peak, reason: '$d');
        expect(at(23), Band.offPeak, reason: '$d');
        expect(at(8, 30), Band.offPeak, reason: '$d');
        expect(at(9), Band.peak, reason: '$d');
      }
    });

    test('Azores: vazio 22:00–08:00; the 2027 mainland change does not '
        'apply', () {
      for (final d in [DateTime(2026, 11, 18), DateTime(2028, 2, 1)]) {
        Band at(int h, [int m = 0]) =>
            _band('pt_bi_acores', DateTime(d.year, d.month, d.day, h, m));
        expect(at(22, 15), Band.offPeak, reason: '$d');
        expect(at(7, 45), Band.offPeak, reason: '$d');
        expect(at(8, 15), Band.peak, reason: '$d');
        expect(at(21, 45), Band.peak, reason: '$d');
      }
    });
  });

  group('166: the car\'s rest on the price, next to the appliances', () {
    DateTime at(int day, int h) => placeToUtc(DateTime(2026, 11, day, h));

    test('a rest window over a run on the price says: after the appliances',
        () {
      usePlaceZone('Europe/Amsterdam');
      final t = TariffSchedule(preset: presetById('nl_dubbel'));
      final now = at(18, 14); // a Wednesday afternoon
      final slots = evTariffSlots(t, now);
      // The dishwasher on the cheap night from 23:00.
      final runs = [
        CheapRun(const ['vaatwasser'], at(18, 23), at(19, 1))
      ];
      final line = evRestLineText(10,
          slots: slots,
          nowUtc: now,
          readyHour: 7,
          chargeKw: evChargeKw(1, 16),
          runs: runs);
      // At the same price next to the run (impl2-4, 5.17): no "after the
      // appliances" needed.
      expect(line, S.autoRest('10', from: '01:00', to: '04:15'));
      // A run over the whole cheap night: no other place, the sentence stays.
      expect(
          evRestLineText(10,
              slots: slots,
              nowUtc: now,
              readyHour: 7,
              chargeKw: evChargeKw(1, 16),
              runs: [CheapRun(const ['vaatwasser'], at(18, 23), at(19, 7))]),
          endsWith(S.autoNaApparaten));
      // No run in those hours: no extra sentence.
      expect(
          evRestLineText(10,
              slots: slots,
              nowUtc: now,
              readyHour: 7,
              chargeKw: evChargeKw(1, 16)),
          S.autoRest('10', from: '23:00', to: '02:15'));
    });
  });
  group('extra (from group P): the default message moment and the timer', () {
    Settings home(Set<String> ids) => Settings(
        placeName: 'Utrecht',
        lat: 52.1,
        lon: 5.1,
        someoneHome: false,
        applianceIds: ids);

    test('only the dishwasher: its own reach counts, not the washer\'s', () {
      // The washer (not chosen) reaches 24 h, the dishwasher only 12:
      // a message the evening before would ask for a timer it lacks.
      final short = home({'vaatwasser'})
        ..timerMaxAheadHours = 24
        ..dishwasherMaxAheadHours = 12;
      expect(short.defaultNotifyWhen, NotifyWhen.morning);
      // The other way round: the dishwasher reaches 24 h.
      final long = home({'vaatwasser'})
        ..timerMaxAheadHours = 12
        ..dishwasherMaxAheadHours = 24;
      expect(long.defaultNotifyWhen, NotifyWhen.evening);
    });

    test('washer and dishwasher: the evening only when both reach', () {
      final s = home({'wasmachine', 'vaatwasser'})
        ..timerMaxAheadHours = 24
        ..dishwasherMaxAheadHours = 12;
      expect(s.defaultNotifyWhen, NotifyWhen.morning);
      s.dishwasherMaxAheadHours = 24;
      expect(s.defaultNotifyWhen, NotifyWhen.evening);
    });
  });
}
