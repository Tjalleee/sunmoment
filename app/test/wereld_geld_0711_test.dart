// Worldwide money audit (7 November 2026, internal notes):
// thousands in every language, amounts at the edge of 10, three-decimal
// currencies, cents typed with the local word, Ontario's mid-peak price and
// its holidays moved off a weekend, and money since the start after an
// undone run in an old currency.
import 'package:flutter_test/flutter_test.dart';
import 'helpers_preset.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:sunmoment/core/tariff.dart';
import 'package:sunmoment/data/savings.dart';
import 'package:sunmoment/data/shift_log.dart';
import 'package:sunmoment/data/world_currencies.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/ui/savings_screen.dart' show moneyText;

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));

  group('amounts', () {
    test('five digits and more are grouped in every language', () {
      for (final l in AppLanguage.values) {
        useLanguage(l);
        for (final iso in ['EUR', 'JPY', 'IDR', 'PLN', 'CZK', 'HUF', 'USD']) {
          final t = moneyText(iso, 12345.6)!;
          expect(t.contains(RegExp(r'12\d{3}')), isFalse,
              reason: '${l.name} $iso: $t');
        }
      }
      useLanguage(AppLanguage.ja);
      expect(moneyText('JPY', 297000), '297,000円');
      useLanguage(AppLanguage.pl);
      expect(moneyText('PLN', 12345), '12\u00A0345\u00A0zł');
    });

    test('an amount that rounds to 10 is written as 10 is', () {
      useLanguage(AppLanguage.nl);
      expect(moneyText('EUR', 9.996), moneyText('EUR', 10));
      expect(moneyText('EUR', 9.994), '€\u00A09,99');
      expect(moneyText('EUR', 0.004), isNull);
      expect(moneyText('EUR', -3), isNull);
      expect(moneyText('EUR', double.nan), isNull);
    });

    test('a three-decimal currency keeps its three (CLDR)', () {
      useLanguage(AppLanguage.en);
      expect(currencyDigits['KWD'], 3);
      expect(moneyText('KWD', 1.2346), 'KWD\u00A01.235');
      expect(moneyText('KWD', 0.0004), isNull);
      expect(moneyText('KWD', 0.0006), 'KWD\u00A00.001');
      // Without cents: whole units only.
      expect(moneyText('JPY', 31.4), 'JPY\u00A031');
      expect(moneyText('CLP', 0.4), isNull);
    });
  });

  group('own tariff typed with the local cents word', () {
    test('c, ¢, øre, öre, snt, gr', () {
      expect(parsePerKwh('30c', 'AUD'), closeTo(0.30, 1e-12));
      expect(parsePerKwh('30.5 c/kWh', 'AUD'), closeTo(0.305, 1e-12));
      expect(parsePerKwh('12¢', 'USD'), closeTo(0.12, 1e-12));
      expect(parsePerKwh('250 øre', 'DKK'), closeTo(2.5, 1e-12));
      expect(parsePerKwh('150 öre', 'SEK'), closeTo(1.5, 1e-12));
      expect(parsePerKwh('80 øre/kWh', 'NOK'), closeTo(0.8, 1e-12));
      expect(parsePerKwh('25 snt', 'EUR'), closeTo(0.25, 1e-12));
      expect(parsePerKwh('90 gr', 'PLN'), closeTo(0.9, 1e-12));
      // Still as before.
      expect(parsePerKwh('25 ct', 'EUR'), closeTo(0.25, 1e-12));
      expect(parsePerKwh('25p', 'GBP'), closeTo(0.25, 1e-12));
      // No cents in a currency without them.
      expect(parsePerKwh('31c', 'JPY'), isNull);
    });

    test('"kr." with its dot, a symbol with a space', () {
      expect(parsePerKwh('2,10 kr.', 'DKK'), closeTo(2.1, 1e-12));
      expect(parsePerKwh('2,10 kr./kWh', 'DKK'), closeTo(2.1, 1e-12));
      expect(currencySymbols['XOF'], 'F\u202FCFA');
      expect(parsePerKwh('100 F CFA', 'XOF'), 100);
    });
  });

  group('Ontario (OEB, opened 7 November 2026)', () {
    setUp(() => usePlaceZone('America/Toronto'));
    tearDown(() => usePlaceZone(null));

    test('the mid-peak price 14.6 ¢: a weekday has a normal moment', () {
      final tou = TariffSchedule(preset: presetById('on_tou'), currency: 'CAD');
      final ulo = TariffSchedule(preset: presetById('on_ulo'), currency: 'CAD');
      final tue = DateTime(2026, 11, 3);
      expect(tou.priceAt(DateTime(2026, 11, 3, 12)), 0.146);
      expect(ulo.priceAt(DateTime(2026, 11, 3, 12)), 0.146);
      // Winter: 07–11 and 17–19 on-peak, 11–17 mid, 19–22 off-peak.
      expect(normalPrice(tou, tue),
          closeTo((6 * 0.189 + 6 * 0.146 + 3 * 0.091) / 15, 1e-9));
      final at20 = placeToUtc(DateTime(2026, 11, 3, 20));
      expect(runSaving(tou, at20, 0.65)!, greaterThan(0));
      // ULO: every hour of the day has a price now.
      for (var h = 0; h < 24; h++) {
        expect(ulo.priceAt(DateTime(2026, 11, 3, h)), isNotNull, reason: '$h');
      }
    });

    test('the 2026 holiday list, with Boxing Day on Monday 28 December', () {
      // OEB, "Holiday schedule - Time-of-Use and Ultra-Low Overnight".
      expect(holidaysIn(HolidaySet.ontario, 2026), {
        DateTime(2026, 1, 1),
        DateTime(2026, 2, 16),
        DateTime(2026, 4, 3),
        DateTime(2026, 5, 18),
        DateTime(2026, 7, 1),
        DateTime(2026, 8, 3),
        DateTime(2026, 9, 7),
        DateTime(2026, 10, 12),
        DateTime(2026, 12, 25),
        DateTime(2026, 12, 28),
      });
      // 2027: Christmas on a Saturday, Boxing Day on a Sunday.
      final y27 = holidaysIn(HolidaySet.ontario, 2027);
      expect(y27.contains(DateTime(2027, 12, 27)), isTrue);
      expect(y27.contains(DateTime(2027, 12, 28)), isTrue);
      // A Monday holiday: off-peak all day, so no saving is claimed.
      final tou = TariffSchedule(preset: presetById('on_tou'), currency: 'CAD');
      expect(tou.bandAt(DateTime(2026, 12, 28, 8)), Band.offPeak);
      expect(runSaving(tou, placeToUtc(DateTime(2026, 12, 28, 20)), 0.65), 0);
    });

    test('Easter (Good Friday) from the computed date', () {
      expect(easterSunday(2026), DateTime(2026, 4, 5));
      expect(easterSunday(2027), DateTime(2027, 3, 28));
      expect(easterSunday(2028), DateTime(2028, 4, 16));
    });
  });

  group('money since the start', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      SharedPreferences.setMockInitialValues({});
      var store = '';
      ShiftLog.read = () async => store.isEmpty ? null : store;
      ShiftLog.write = (v) async => store = v;
    });

    test('an undone run in an old currency does not hide the new one', () async {
      final log = ShiftLog([]);
      await log.add(const ShiftEntry('2026-11-02', 'wasmachine', 0.65,
          money: 0.06, currency: 'EUR'));
      await log.remove('2026-11-02', 'wasmachine');
      // Moved to Denmark.
      await log.add(const ShiftEntry('2026-11-03', 'wasmachine', 0.65,
          money: 0.55, currency: 'DKK'));
      expect(log.life('DKK').money, closeTo(0.55, 1e-9));
      expect(log.life('EUR').money, isNull);
    });
  });
}
