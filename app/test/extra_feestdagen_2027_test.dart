// SM-010: the holidays of 2027 that the off-peak presets use
// (core/holidays.dart: a holiday takes the cheap hours of the tariff all
// day), checked against official sources, and the clock changes of 2027
// of the countries those presets cover, checked against the IANA tz
// database. Every date below was read in the source named next to it
// (read on 20 December 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/core/holidays.dart';
import 'package:sunmoment/core/place_clock.dart';
import 'package:timezone/timezone.dart' as tz;

DateTime _d(String s) => DateTime.parse(s);

Set<DateTime> _days(List<String> days) => {for (final s in days) _d(s)};

void _exactly(String set, List<String> days) {
  final s = HolidaySet.byName(set)!;
  expect(holidaysIn(s, 2027), _days(days), reason: set);
  for (final day in days) {
    expect(isHoliday(s, _d(day)), isTrue, reason: '$set $day');
  }
}

void main() {
  group('holidays of 2027', () {
    test('Netherlands (Stedin list of names, dates of the government)', () {
      // Names: Stedin, "Nieuwjaarsdag, Eerste Paasdag, Tweede Paasdag,
      // Koningsdag, Hemelvaartsdag, Eerste Pinksterdag, Tweede
      // Pinksterdag, Eerste Kerstdag en Tweede Kerstdag":
      // https://www.stedin.net/klantenservice/veelgestelde-vragen/wanneer-geldt-het-laagtarief
      // Dates: Rijksoverheid, "Feestdagen 2027": "Koningsdag: dinsdag
      // 27 april 2027", "Pasen ...: zondag 28 maart en maandag 29 maart
      // 2027", "Hemelvaartsdag: donderdag 6 mei 2027", "Pinksteren ...:
      // zondag 16 mei en maandag 17 mei 2027", "Kerstmis: zaterdag
      // 25 december en zondag 26 december 2027":
      // https://www.rijksoverheid.nl/onderwerpen/arbeidsovereenkomst-en-cao/vraag-en-antwoord/officiele-feestdagen
      // Nieuwjaarsdag is 1 January by name.
      _exactly('nl', [
        '2027-01-01', '2027-03-28', '2027-03-29', '2027-04-27',
        '2027-05-06', '2027-05-16', '2027-05-17', '2027-12-25',
        '2027-12-26',
      ]);
    });

    test('Spain (BOE, fiestas laborales 2027)', () {
      // Resolución de 8 de octubre de 2026, de la Dirección General de
      // Trabajo, BOE núm. 254 of 13 October 2026, BOE-A-2026-21254:
      // https://www.boe.es/boe/dias/2026/10/13/pdfs/BOE-A-2026-21254.pdf
      // "Fiesta Nacional no sustituible (*)" in every community: 1 enero,
      // 26 marzo (Viernes Santo, no fixed date: not P3 under Circular
      // 3/2020 art. 7.3), 1 mayo, 12 octubre, 1 noviembre, 6, 8 and
      // 25 diciembre; 6 enero (Epifanía, "**") is named by the Circular.
      // 15 August 2027 is a Sunday: the annex has "16 Lunes siguiente a
      // asunción" (**) in some communities and "11 Sustitución 15 de
      // agosto" in others, regional choices, so not national and not in
      // the set (a missing day counts as a working day, the safe side).
      _exactly('es', [
        '2027-01-01', '2027-01-06', '2027-05-01', '2027-08-15',
        '2027-10-12', '2027-11-01', '2027-12-06', '2027-12-08',
        '2027-12-25',
      ]);
      final es = HolidaySet.es;
      expect(isHoliday(es, _d('2027-03-26')), isFalse); // Viernes Santo
      expect(isHoliday(es, _d('2027-08-16')), isFalse); // regional Monday
    });

    test('Italy (Legge 260/1949 art. 2 with Legge 151/2025)', () {
      // 4 October from 2026: Legge 8 ottobre 2025, n. 151, art. 1, "è
      // istituita la festa nazionale di San Francesco d'Assisi, da
      // celebrare il 4 ottobre di ogni anno" (vigente al 25/09/2026):
      // https://www.normattiva.it/eli/id/2025/10/10/25G00153/CONSOLIDATED/20260925
      // and ARERA's communication on the 2G meter calendar:
      // https://www.arera.it/comunicati-operatore/dettaglio/sistemi-di-smart-metering-di-seconda-generazione-2g-nel-settore-elettrico-aggiornamento-del-calendario-delle-festivita-nazionali
      // Easter Monday 2027 = 29 March (Easter 28 March, as the Dutch and
      // Norwegian sources above and below state).
      _exactly('it', [
        '2027-01-01', '2027-01-06', '2027-03-29', '2027-04-25',
        '2027-05-01', '2027-06-02', '2027-08-15', '2027-10-04',
        '2027-11-01', '2027-12-08', '2027-12-25', '2027-12-26',
      ]);
    });

    test('Ontario (OEB holiday schedule, 2027 dates)', () {
      // OEB, "Holiday schedule - Time-of-Use and Ultra-Low Overnight",
      // 2027: New Year's Day Friday January 1, Family Day Monday
      // February 15, Good Friday Friday March 26, Victoria Day Monday
      // May 24, Canada Day Thursday July 1, Civic Holiday Monday
      // August 2, Labour Day Monday September 6, Thanksgiving Day Monday
      // October 11, Christmas Day Monday December 27, Boxing Day Tuesday
      // December 28: https://www.oeb.ca/node/672
      _exactly('ontario', [
        '2027-01-01', '2027-02-15', '2027-03-26', '2027-05-24',
        '2027-07-01', '2027-08-02', '2027-09-06', '2027-10-11',
        '2027-12-27', '2027-12-28',
      ]);
      // The weekend days themselves are cheap as weekend, not as holiday.
      expect(isHoliday(HolidaySet.ontario, _d('2027-12-25')), isFalse);
    });

    test('Uruguay (Ley 16.805, no UTE list of 2027 yet)', () {
      // Ley 16.805 art. 1 (IMPO): "B) Si ocurrieren en martes o
      // miércoles, se observarán el lunes inmediato anterior. C) Si
      // ocurrieren en jueves o viernes, se observarán el lunes inmediato
      // siguiente.": https://www.impo.com.uy/bases/leyes/16805-1996/1
      // art. 2: excepted "los feriados de Carnaval y Semana de Turismo y
      // los correspondientes al 1º y 6 de enero, 1º de mayo, 19 de junio,
      // 18 de julio, 25 de agosto, 2 de noviembre y 25 de diciembre":
      // https://www.impo.com.uy/bases/leyes/16805-1996/2
      // So 18 May 2027 (Tuesday) is kept on Monday 17 May and 12 October
      // (Tuesday) on Monday 11 October; 19 April 2027 is a Monday.
      // UTE has not published its 2027 list (searched 20 December 2026).
      _exactly('uy', [
        '2027-01-01', '2027-01-06', '2027-02-08', '2027-02-09',
        '2027-03-25', '2027-03-26', '2027-04-19', '2027-05-01',
        '2027-05-17', '2027-06-19', '2027-07-18', '2027-08-25',
        '2027-10-11', '2027-11-02', '2027-12-25',
      ]);
    });

    test('Thailand: no MEA list of 2570 yet, so no holidays (safe side)',
        () {
      // MEA's TOU off-peak table still has the columns 2568 and 2569
      // only (read 20 December 2026):
      // https://www.mea.or.th/electricity/electricity-tariffs/off-peak
      // No cabinet resolution on the government holidays of 2570 was
      // found. The Bank of Thailand did publish the 2570 holidays of
      // financial institutions (ประกาศ ธปท. ที่ 37/2569, Royal Gazette
      // เล่ม 143 ตอนพิเศษ 202 ง, 25 August 2569):
      // https://www.bot.or.th/content/dam/bot/fipcs/documents/FPG/2569/ThaiPDF/25690175.pdf
      // That list is not the TOU list: it holds substitute days
      // (ชดเชย), which the ERC rule leaves out ("แต่ไม่รวมถึง ...
      // วันหยุดชดเชย"), and leaves out days MEA did list for 2569 (such
      // as วันเข้าพรรษา). So the app keeps no Thai holidays in 2027
      // until MEA publishes its list.
      final th = HolidaySet.byName('th')!;
      final days = holidaysIn(th, 2027);
      // The BOT substitute days, which are never TOU holidays (ERC):
      // 22 February, 3 May, 25 October, 6 December 2570. (19 July, the
      // BOT substitute for อาสาฬหบูชา, is left out here: it is also
      // วันเข้าพรรษา, which MEA may list.)
      for (final s in ['2027-02-22', '2027-05-03', '2027-10-25',
          '2027-12-06']) {
        expect(days, isNot(contains(_d(s))), reason: s);
      }
      if (days.isNotEmpty) {
        // Once MEA's list is in the rule book: the BOT holidays of 2570
        // that are no substitute day and fall on a weekday must be in it
        // (all of them are ordinary government holidays, as in MEA's
        // 2569 column).
        for (final s in [
          '2027-01-01', '2027-04-06', '2027-04-13', '2027-04-14',
          '2027-04-15', '2027-05-04', '2027-05-20', '2027-06-03',
          '2027-07-28', '2027-08-12', '2027-10-13', '2027-12-10',
          '2027-12-31',
        ]) {
          expect(days, contains(_d(s)), reason: s);
        }
      } else {
        expect(days, isEmpty);
      }
    });

    test('Hungary (Mt. 102. § (1))', () {
      // "Munkaszüneti nap: január 1., március 15., nagypéntek,
      // húsvéthétfő, május 1., pünkösdhétfő, augusztus 20., október 23.,
      // november 1. és december 24–26." (Hatály: 2026.XI.14. -):
      // https://net.jogtar.hu/jogszabaly?docid=a1200001.tv
      // Easter 2027 = 28 March (Rijksoverheid above): nagypéntek 26 March,
      // húsvéthétfő 29 March, pünkösdhétfő 17 May.
      _exactly('hu', [
        '2027-01-01', '2027-03-15', '2027-03-26', '2027-03-29',
        '2027-05-01', '2027-05-17', '2027-08-20', '2027-10-23',
        '2027-11-01', '2027-12-24', '2027-12-25', '2027-12-26',
      ]);
    });

    test('Estonia (PTS § 1 and § 2)', () {
      // The rule book's text of PTS § 2 (Riigi Teataja, version in force
      // from 30.12.2022): https://www.riigiteataja.ee/en/eli/527122022003/consolide
      // (the site is a script page that could not be read on 20 December
      // 2026; no adopted change to § 2 was found).
      _exactly('ee', [
        '2027-01-01', '2027-02-24', '2027-03-26', '2027-03-28',
        '2027-05-01', '2027-05-16', '2027-06-23', '2027-06-24',
        '2027-08-20', '2027-12-24', '2027-12-25', '2027-12-26',
      ]);
    });

    test('Slovenia (gov.si, dela prosti dnevi)', () {
      // https://www.gov.si/teme/drzavni-prazniki-in-dela-prosti-dnevi/
      // dela prosti: 1. in 2. januar, 8. februar, 27. april, 1. in 2. maj,
      // 25. junij, 1. november, 26. december; velikonočna nedelja in
      // ponedeljek, binkoštna nedelja, 15. avgust, 31. oktober,
      // 25. december.
      _exactly('si', [
        '2027-01-01', '2027-01-02', '2027-02-08', '2027-03-28',
        '2027-03-29', '2027-04-27', '2027-05-01', '2027-05-02',
        '2027-05-16', '2027-06-25', '2027-08-15', '2027-10-31',
        '2027-11-01', '2027-12-25', '2027-12-26',
      ]);
    });

    test('Israel (Bank of Israel list of 2027, with eves)', () {
      // Bank of Israel, רשימת מועדים ... לשנים 2027-2026, page 2 (2027,
      // without Saturdays and Sundays): ערב פסח 21/04/2027, יום ראשון של
      // חג פסח 22/04/2027, יום אחרון של חג פסח 28/04/2027, יום העצמאות
      // 12/05/2027, חג שבועות 11/06/2027, יום כיפור 11/10/2027:
      // https://boi.org.il/media/pnplqicn/רשימת-מועדים-המשפיעים-על-פעילות-בנק-ישראל-לשנים-2026-2027.pdf
      // The eves 27/04, 10/06 and 10/10 are the days before those chagim.
      // The second day of Rosh Hashana, Sunday 3 October 2027, is not in
      // that list (it leaves out Sundays) and no official source with it
      // was found: left out (the safe side).
      _exactly('il', [
        '2027-04-21', '2027-04-22', '2027-04-27', '2027-04-28',
        '2027-05-12', '2027-06-10', '2027-06-11', '2027-10-10',
        '2027-10-11',
      ]);
    });

    test('Norway (helligdagsloven § 2)', () {
      // https://lovdata.no/dokument/NL/lov/1995-02-24-12 § 2: nyttårsdag,
      // skjærtorsdag, langfredag, første og annen påskedag, Kristi
      // Himmelfartsdag, første og annen pinsedag, første og annen
      // juledag.
      _exactly('no', [
        '2027-01-01', '2027-03-25', '2027-03-26', '2027-03-28',
        '2027-03-29', '2027-05-06', '2027-05-16', '2027-05-17',
        '2027-12-25', '2027-12-26',
      ]);
    });
  });

  group('clock changes of 2027 (IANA tzdata 2026f)', () {
    // tzdata 2026f (https://data.iana.org/time-zones/releases/tzdata2026f.tar.gz,
    // NEWS: https://data.iana.org/time-zones/tzdb/NEWS; 2026f only
    // changed Cuba among future timestamps):
    // - europe: "Rule EU 1981 max - Mar lastSun 1:00u 1:00 S" and
    //   "Rule EU 1996 max - Oct lastSun 1:00u 0 -": 28 March and
    //   31 October 2027 at 01:00 UTC, for Europe/Brussels (Amsterdam),
    //   Madrid, Ceuta, Canary, Rome, Budapest, Tallinn, Belgrade
    //   (Ljubljana) and Berlin (Oslo).
    // - northamerica: "Rule Canada 2007 max - Mar Sun>=8 2:00 1:00 D" and
    //   "Rule Canada 2007 max - Nov Sun>=1 2:00 0 S" (America/Toronto):
    //   14 March and 7 November 2027 at 02:00 local.
    // - asia: "Rule Zion 2013 max - Mar Fri>=23 2:00 1:00 D" and
    //   "Rule Zion 2013 max - Oct lastSun 2:00 0 S": Friday 26 March and
    //   31 October 2027 at 02:00 local.
    // - southamerica: Uruguay's last rule ends in 2015 (Montevideo -03
    //   all year); asia: Asia/Bangkok "7:00 - %z" (+07 all year).
    setUpAll(ensureTzLoaded);

    void change(String zone, DateTime utc, int before, int after) {
      final loc = tz.getLocation(zone);
      final b = tz.TZDateTime.from(
          utc.subtract(const Duration(seconds: 1)), loc);
      final a = tz.TZDateTime.from(utc, loc);
      expect(b.timeZoneOffset, Duration(hours: before),
          reason: '$zone before $utc');
      expect(a.timeZoneOffset, Duration(hours: after),
          reason: '$zone at $utc');
    }

    const eu = <String, int>{
      'Europe/Amsterdam': 1,
      'Europe/Madrid': 1,
      'Africa/Ceuta': 1,
      'Atlantic/Canary': 0,
      'Europe/Rome': 1,
      'Europe/Budapest': 1,
      'Europe/Tallinn': 2,
      'Europe/Ljubljana': 1,
      'Europe/Oslo': 1,
    };
    for (final e in eu.entries) {
      test('${e.key}: 28 March and 31 October 2027, 01:00 UTC', () {
        change(e.key, DateTime.utc(2027, 3, 28, 1), e.value, e.value + 1);
        change(e.key, DateTime.utc(2027, 10, 31, 1), e.value + 1, e.value);
      });
    }

    test('America/Toronto: 14 March and 7 November 2027, 02:00 local', () {
      change('America/Toronto', DateTime.utc(2027, 3, 14, 7), -5, -4);
      change('America/Toronto', DateTime.utc(2027, 11, 7, 6), -4, -5);
    });

    test('Asia/Jerusalem: 26 March and 31 October 2027, 02:00 local', () {
      change('Asia/Jerusalem', DateTime.utc(2027, 3, 26, 0), 2, 3);
      change('Asia/Jerusalem', DateTime.utc(2027, 10, 30, 23), 3, 2);
    });

    test('Montevideo and Bangkok do not change their clocks in 2027', () {
      for (final z in {'America/Montevideo': -3, 'Asia/Bangkok': 7}.entries) {
        final loc = tz.getLocation(z.key);
        for (var m = 1; m <= 12; m++) {
          expect(tz.TZDateTime.from(DateTime.utc(2027, m, 15, 12), loc)
              .timeZoneOffset, Duration(hours: z.value),
              reason: '${z.key} month $m');
        }
      }
    });
  });
}
