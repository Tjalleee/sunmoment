import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/l10n/strings.dart';

const lat = 52.1, lon = 5.1;

DayPlan sunnyPlan({DateTime? date}) {
  final steps = [
    for (var h = 4; h < 22; h++)
      WeatherStep(
        startUtc: (date ?? DateTime.utc(2027, 4, 10)).add(Duration(hours: h)),
        duration: const Duration(hours: 1),
        ghi: h >= 7 && h <= 17 ? 700.0 : 0.0,
        dni: h >= 7 && h <= 17 ? 770.0 : 0.0,
        dhi: h >= 7 && h <= 17 ? 175.0 : 0.0,
        temperatureC: 15,
        windMs: 2,
      ),
  ];
  final system = PvSystem(
      planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4.3)]);
  return buildDayPlan(
    steps: steps,
    acKw: acPowerSeries(system, steps, lat, lon),
    appliances: const [Appliance.washer, Appliance.dishwasher],
    someoneHome: false,
  );
}

/// Calls every member with representative arguments.
List<String> everything(Strings s) {
  final d = DateTime(2026, 11, 9);
  return [
    s.zonnig, s.wisselend, s.weinigZon, s.vandaag, s.morgen, s.besteMoment, s.deelKnop, s.deelOnderwerp, s.deelVoet,
    for (final b in [true, false]) ...[
      s.deelKop(sunny: b, window: '11:00–15:00', isToday: b),
      s.geenGoedMoment(isToday: b),
      s.bewaarVoor(weekday: 3, isTomorrow: b, venster: '11:00–13:00', onzeker: b),
      s.besteKans('11:00–13:00', isToday: b),
      s.boilerKlokNu('11:00', '15:00', clockChanged: b),
      s.boilerKlokGenoeg(today: b), s.boilerKlokDeels(today: b),
      s.boilerKlokWeinig(today: b), s.panelenNaar(b),
      s.timerVanaf('22:00', morgen: b), s.thuisAntwoord(b),
      s.infoStekker(800, general: b),
      s.autoBoilerTitel(car: b, boiler: true),
      s.autoBoilerTitel(car: true, boiler: b),
      s.maandBeurten(14, 9, samen: b), s.zonweekDagen(4, 2, samen: b),
      s.timersMorgen(1, vanaf: b ? null : '07:00'),
      s.timersMorgen(2, vanaf: b ? null : '07:00'),
      s.planVoor(isToday: b), s.leerFactor(12, 7, lager: b),
      s.pakDag(2, isToday: b), s.pakDag(5, isToday: b),
      s.voorstelPerWeek('a, b', geleerd: b),
      s.dakVerwacht('12,3', isToday: b),
      s.ochtendTitel(sunny: b, window: '11:00–15:00'),
      s.avondTitel(sunny: b, window: '11:00–15:00'),
      s.widgetWeinigZon(isToday: b),
      s.checkToestemming(b), s.checkBatterij(b), s.checkKanaal(b, 'K'),
      s.checkGepland(b),
      s.pastNietInZon('A, B', isToday: b),
      for (final k in ExplanationKind.values) s.uitleg(k, 7, isToday: b),
    ],
    s.deelRegel('A', null, '14:00'), s.deelRegel('A', '10:00', '14:00'),
    s.geenVerwachting, s.bewaarDeWas,
    for (var w = 1; w <= 7; w++) ...[
      s.weekdagKort(w), s.weekdagLang(w), s.widgetBewaarVoor(w), s.weekTitel(w),
    ],
    s.komendeDagen, s.besteLabel, s.weekOnzeker,
    s.widgetBesteKans('11:00'), s.kanaalWeek, s.kanaalWeekUitleg,
    s.weekTekst('11:00–13:00'), s.weerdata, s.opnieuw,
    s.brandveilig, s.teZonnig, s.klopte, s.teSomber,
    s.bedanktKalibratie, s.batterijNotitie, s.stekkerbatterijNotitie,
    s.capaciteitNotitie, s.verouderdeData('08:00'),
    s.verouderdeVerwachting('08:00'), s.taalEnWeergave,
    s.teVeelVoorEenRichting(40), s.taalMeertalig, s.waarPanelen,
    s.panelenOpDak, s.panelenDakStekker, s.dakStekkerKort(12, 2, 'Sør'),
    s.dakEnkel, s.stekkerDeel, s.deel(2), s.geenAutoBoiler, s.omvormerVraag,
    s.omvormerUitleg, s.grpApp, s.panelenAantal(1),
    s.panelenAantal(10), s.timerBereikHint, s.checkGeplandUit,
    s.checkGeplandTijdzone, s.checkAchtergrondOud('08:00'),
    s.actieTimerGezet('A'), s.alleenStekker, s.stekkerStand, s.dakRechtop, s.heroStraks('A', '13:00'), s.heroAllesAan, s.statusStraks, s.statusVoorbij, s.boilerKlok('11:00', '15:00'),
    s.boilerKlokIngesteld, s.boilerKlokSeizoen, s.stapVan(1, 4),
    s.besparingKop('10–70 €'), s.besparingModelKort, s.besparingModelExtra,
    s.besparingAlgemeenKort('0,15 €'), s.besparingAlgemeenExtra,
    s.wattPerPaneelKort,
    s.codeGekopieerd, s.meldingenVolledig, s.avondmeldingAan('20:00'),
    s.gisterenOm('08:00'),
    s.wasmachine, s.vaatwasser, s.wasdroger, s.eindtijd('14:00'),
    s.startOm('11:00'), s.momentVoorbij, s.zetNuAan, s.geenApparaten,
    s.drogerNaThuiskomst, s.alleenAlsThuis, s.timerMorgenochtend,
    s.uren(const Duration(hours: 1)), s.uren(const Duration(minutes: 390)),
    s.urenKort(6), s.decimal(3.45), s.welkomTitel, s.welkomUitleg,
    for (final c in Country.values) ...[
      s.besparingFeit(c), s.countryName(c),
      s.weetjesTitel(c),
      for (final (t, b) in s.weetjes(c)) ...[t, b],
    ],
    s.besparingFeit(Country.world, cc: 'SE'),
    s.besparingFeit(Country.world, cc: 'NO'),
    s.besparingZonderBedrag, s.besparingOudeRegeling('X'),
    s.oudeRegelingVraag('X'), s.oudeRegelingUitleg, s.besparingModel,
    s.besparingAlgemeen('0,15 €', '10–45 €'),
    for (final c in Currency.values) s.money(c, '10'),
    s.moneyIso('SEK', '0,80'), s.moneyIso('NOK', '0,80'),
    s.land, s.plaats, s.stap1Titel, s.stap1Uitleg,
    s.weerdataKort, s.opbrengstLink, s.ritmeVraag,
    for (final r in NudgeRhythm.values) s.ritme(r),
    s.ritmeUitleg, s.meldingSub, s.startRond('11:00'), s.thuiskomVraag, s.thuiskomWisselt,
    s.thuiskomUitleg, s.proefNog(1), s.proefNog(5), s.proefVoorbijTitel, s.koopKnop(null), s.koopKnop('€2,99'), s.herstelKnop,
    s.gekocht, s.koopMislukt, s.koopWacht, s.winkelWeg, s.geenAankoop,
    s.huisTitel, s.huisUitleg, s.huisStart, s.huisCodeUitleg,
    s.huisCodeDelen, s.huisHebCode, s.huisCodeVeld, s.huisCodeFout,
    s.huisPlakken, s.huisKoppelen, s.huisWelGekoppeld, s.huisGekoppeld(0),
    s.huisGekoppeld(1), s.huisGekoppeld(3), s.huisLaatst('08:00'),
    s.huisOntkoppelen, s.huisOntkoppelenVraag, s.huisNietGekoppeld,
    s.huisBerichtOnderwerp, s.huisBericht('ABC'), s.zonweekSamen(4),
    s.widgetProefVoorbij, s.volledigTitel, s.eenmalig,
    s.geenPlaatsGevonden, s.schattingBewolking,
    s.aantalPanelen,
    s.veld('A', 'B'), s.wp(430), s.richting, ...s.compass,
    ...s.compassLong, s.tweedeKant, s.meerDakvlakken,
    s.meerDakvlakkenUitleg, s.dakvlak(2), s.dakvlakToevoegen,
    s.dakvlakWeghalen,
    s.weergave, s.themaSysteem, s.themaLicht, s.themaDonker,
    s.verdelingVraag, s.verdeling('Øst', 1, 'Vest', 4), s.soortDak,
    s.dakSchuin, s.dakPlat, s.dakSteil, s.jaarOpbrengst,
    s.jaarOpbrengstKort, s.jaarOpbrengstFout, s.batterijVraag,
    s.batterijNee, s.batterijThuis, s.batterijStekker,
    s.batterijStekkerUitleg, s.stap3Titel, s.timerVraag,
    s.timerVraagVaatwasser, s.zelfdeTimerVaatwasser, s.timerVraagDroger,
    s.zelfdeTimerDroger, s.eigenApparaatToevoegen, s.eigenApparaatAanpassen,
    s.eigenVoorbeelden, s.eigenNaam, s.eigenNaamHint, s.eigenVermogen,
    s.eigenDuur, s.eigenPiekVraag, s.eigenPiekGelijk, s.eigenPiekBegin,
    s.eigenTimerVraag, s.eigenWegVraag, s.eigenNietVoor, s.weghalen,
    s.wijzigingenBewaren, s.weggooien, s.voorbeeldEbike,
    s.voorbeeldOntvochtiger,
    s.watt(600), s.watt(2000), s.duurKort(45), s.duurKort(120),
    s.duurKort(90), s.eigenSamenvatting(600, 90), s.timerKlaarOver,
    s.timerStartOver, s.timerEindtijd, s.timerGeen, s.timerBereik,
    s.thuisVraag, s.infoStekkerTitel, s.infoBatterijTitel, s.infoBatterij,
    s.infoThuisTitel, s.infoThuis, s.autoAdvies('11:00', '15:00', 10, '8'),
    s.autoNiet, s.autoVoorbij, s.boilerVoet, s.autoVraag,
    s.autoGeen, s.auto1Fase, s.auto3Fasen, s.ampVraag, s.boilerVraag,
    s.boilerGeen, s.boilerElektrisch, s.boilerWarmtepomp, s.ja, s.nee,
    s.meldingKnop, s.zonderMelding, s.verder, s.terug, s.klaar,
    s.instellingen, s.meldingen, s.ochtendmelding, s.tijdOchtendmelding,
    s.tijdAvondmelding, s.tijdAvondmeldingUitleg, s.avondmelding,
    s.privacyBronnen, s.privacyTekst, s.privacyVerklaring, s.ossLicenties,
    s.weerdataLicentie, s.meldingenGeweigerd, s.klaarRond('15:00'),
    s.gedaan, s.mijlpaal(1), s.mijlpaal(2), s.mijlpaal(21),
    s.mijlpaal(50), s.zonweek(0), s.zonweek(3), s.huisVol,
    for (var m = 1; m <= 12; m++) ...[
      s.maandNaam(m), s.maandTitel(m), s.datumKort(DateTime(2026, m, 9)),
    ],
    s.maandKwh(31), s.kaartSluiten, s.datumMetDag(d),
    s.pauze3Dagen, s.pauzeWeek, s.pauze2Weken, s.pauzeDatum,
    s.pauzeTot('x'), s.pauzeKort('x'), s.pauzeVandaag('x'),
    s.pauzeCheck('x'), s.pauzeWeerAan, s.snelMorgenKort, s.snelMorgenLang,
    s.snelDelenKort, s.snelDelenLang, s.zonTerugSinds(DateTime(2026, 10, 3)),
    s.zonTerugMaanden(2), s.perWeekKop, s.perWeekGeleerd, s.kloptGisteren,
    s.weetJePrecies, s.nietPerWeek, s.zetTimerOp('6\u00A0h'),
    s.klaarRondZin('15:00'), s.startZelfRond('11:00'), s.kiesEerstTimer,
    s.voorstelLabel('A'), s.opbrengstNogDagen(1),
    s.opbrengstNogDagen(3), s.opbrengstLeert, s.leerFactorGoed(5),
    s.grijsNa, s.voorstelAanpassen,
    s.hoeVaakPerWeek, s.geenVoorstel, s.heroTimerNu('A'), s.heroAanNu('A'),
    s.statusTimerNu, s.statusAanNu, s.timerGezet, s.timerGezetRond('11:00'),
    s.markeerTimerGezet('A'), s.isTimerGezet('A'),
    s.koopGratis, s.koopOok, ...s.koopPunten,
    s.actieAangezet('A'), s.meldingGenoteerd('A'), s.aangezetOm('11:00'),
    s.markeerAangezet('A'), s.isAangezet('A'), s.opbrengstFout,
    s.andereTijdzone('Oslo'), s.zonweekBespaard('5 €'),
    s.zonweekBespaardVanaf('5 €', 2027), s.waakhond, s.waakhondUnknown,
    s.waakhondHealthy(98), s.waakhondSlightlyLow(85), s.waakhondCheck(70),
    s.voerOpbrengstIn, s.opbrengstVraag, s.opbrengstVeld,
    s.waakhondUitlegTitel, s.waakhondUitleg, s.begrepen, s.opslaan, s.annuleren,
    s.opbrengstBedankt,
    s.tikVoorPlan,
    s.avondKlaarOver('A', '6\u00A0h', '15:00'),
    s.avondStartOver('A', '6\u00A0h', '15:00'), s.avondEindtijd('A', '15:00'),
    s.avondTeVer('A'), s.avondVanaf('A', '22:00'),
    s.avondStartOm('A', '11:00'), s.widgetOud, s.widgetBijgewerkt('08:00'),
    s.widgetPinTitel, s.widgetPinUitleg, s.widgetPinKnop, s.nietNu,
    s.feedbackTitel, s.feedbackUitleg, s.feedbackNaar('x@example.org'),
    for (final k in FeedbackKind.values) s.feedbackSoort(k),
    s.feedbackBericht, s.feedbackTechInfo, s.feedbackTechUitleg,
    s.feedbackVersturen, s.feedbackKopieer, s.feedbackGekopieerd,
    s.feedbackGeenApp, s.techInfoKop, s.beoordeel, s.checkTitel,
    s.checkAchtergrond(null), s.checkAchtergrond('08:00'),
    s.openAppInstellingen, s.hulpMelding, s.hulpIntro, s.hulpAlleTelefoons,
    ...s.hulpAlleStappen, ...s.hulpSamsung, ...s.hulpXiaomi,
    ...s.hulpOnePlus, s.hulpSlot, s.grpPlaats, s.grpDak, s.grpApparaten,
    s.grpHulp, s.gekochtKort, s.gratisHierKort, s.gratisHier,
    s.geenApparatenKort, s.dakKort(12, 'Sør'), s.meldingenKort(null, null),
    s.meldingenKort('07:00', '20:00'), s.meldingenKort(null, '20:00'), s.nuLabel,
    for (final v in DayVerdict.values) s.dagKort(v), s.programmaDuurVraag, s.timerStapVraag,
    s.halveUren(30), s.halveUren(90), s.halveUren(120), s.proefBijnaOm(0), s.proefBijnaOm(1),
    s.proefBijnaOm(3), s.ongedaanMaken, s.apparatenKiezen,
    s.kiesMinstensEen, s.apparaatWeg, s.naamNodig, s.widgetHandmatig,
    s.avondVroegst('16:00'), s.huisNietBijgewerkt, s.huisNuBijwerken,
  ];
}

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));
  final s = Strings.of(AppLanguage.el);
  final en = Strings.of(AppLanguage.en);

  test('every member works and gives text', () {
    final all = everything(s);
    for (final t in all) {
      expect(t.trim(), isNotEmpty);
      expect(t, isNot(contains('  ')), reason: t);
      // A Greek text never asks with "?": the Greek question mark is ";".
      expect(t, isNot(contains('?')), reason: t);
    }
  });

  test('the texts are translated, not left in English', () {
    for (final (el, e) in [
      (s.zonnig, en.zonnig),
      (s.wasmachine, en.wasmachine),
      (s.timerGezet, en.timerGezet),
      (s.huisTitel, en.huisTitel),
      (s.privacyTekst, en.privacyTekst),
      (s.waakhondUitleg, en.waakhondUitleg),
      (s.weetjes(Country.world).first.$1, en.weetjes(Country.world).first.$1),
    ]) {
      expect(el, isNot(e));
    }
    expect(s.zonnig, 'Ηλιόλουστη μέρα');
    expect(s.timerGezet, 'Χρονοδιακόπτης ρυθμίστηκε');
    expect(s.gedaan, 'Ξεκίνησε');
    expect(s.huisTitel, 'Νοικοκυριό');
    expect(s.timerKlaarOver, 'Τέλος σε … ώρες');
    expect(s.timerStartOver, 'Έναρξη σε … ώρες');
  });

  test('names, times and amounts given to a text appear in it', () {
    expect(s.deelRegel('Πλυντήριο ρούχων', '10:15', '13:40'),
        allOf(contains('Πλυντήριο ρούχων'), contains('10:15'), contains('13:40')));
    expect(s.autoAdvies('11:00', '15:00', 10, '8,5'),
        allOf(contains('11:00'), contains('15:00'), contains('10'), contains('8,5')));
    expect(s.avondStartOver('A', '9\u00A0ώρες', '10:00'),
        allOf(startsWith('A: βάλε 9\u00A0ώρες'), contains('10:00')));
    expect(s.huisBericht('XY12'), endsWith('XY12'));
    expect(s.besparingAlgemeen('GAP', 'YEAR'),
        allOf(contains('GAP'), contains('YEAR')));
    expect(s.oudeRegelingVraag('net metering'), contains('net metering'));
    expect(s.weekTitel(3), endsWith('Τετάρτη'));
    expect(s.checkGeplandUit, contains('Ρυθμίσεις → Ειδοποιήσεις'));
    // The weekday takes its article: "την Πέμπτη", "το Σάββατο".
    expect(s.widgetBewaarVoor(4), endsWith('την Πέμπτη'));
    expect(s.widgetBewaarVoor(6), endsWith('το Σάββατο'));
  });

  test('plural forms for 1, 2, 5 and 21', () {
    expect(s.panelenAantal(1), '1 πάνελ');
    for (final n in [2, 5, 21]) {
      expect(s.panelenAantal(n), '$n πάνελ');
      expect(s.proefNog(n), 'Δωρεάν δοκιμή: απομένουν $n ημέρες');
      expect(s.huisGekoppeld(n), endsWith('$n άλλα τηλέφωνα'));
      expect(s.maandBeurten(n, n, samen: false), endsWith('σε $n ημέρες'));
      expect(s.opbrengstNogDagen(n), contains('Ακόμη $n ημέρες'));
      expect(s.zonTerugMaanden(n), contains('$n μήνες'));
    }
    expect(s.proefNog(1), 'Δωρεάν δοκιμή: απομένει 1 ημέρα');
    expect(s.huisGekoppeld(1), endsWith('1 άλλο τηλέφωνο'));
    expect(s.maandBeurten(3, 1, samen: true),
        'Μαζί: 3× με δικό σας ήλιο, σε 1 ημέρα');
    expect(s.uren(const Duration(hours: 1)), '1\u00A0ώρα');
    expect(s.uren(const Duration(hours: 2)), '2\u00A0ώρες');
    expect(s.uren(const Duration(minutes: 390)), '6,5\u00A0ώρες');
    expect(s.mijlpaal(21), contains('η 21η φορά'));
  });

  test('numbers, dates and lists', () {
    expect(s.decimal(3.45), '3,5');
    expect(s.decimal(2.25, digits: 2), '2,25');
    expect(s.watt(2000), '2.000 W');
    expect(s.money(Currency.eur, '10'), '10 €');
    expect(s.datumKort(DateTime(2026, 11, 9)), '9 Νοε');
    expect(s.datumMetDag(DateTime(2026, 11, 8)), 'Κυρ 8 Νοε');
    expect(s.zonTerugSinds(DateTime(2026, 10, 3)), contains('3 Οκτωβρίου'));
    expect(s.halveUren(90), '1½ ώρ.');
    expect(s.maandTitel(10), 'Οκτώβριος με δικό σου ήλιο');
    expect(s.dakKort(12, s.compassLong[4]), '12 πάνελ, νότια');
    expect(s.besparingFeit(Country.world, cc: 'GR'), contains('€'));
  });

  test('notifications stay short, value first', () {
    useLanguage(AppLanguage.el);
    final morning =
        buildMorningMessage(sunnyPlan(), DateTime.utc(2027, 4, 10, 5))!;
    expect(morning.title, startsWith('Πλυντήριο ρούχων: '));
    expect(morning.title.toLowerCase(),
        contains(S.zetTimerOp('\u0001').split('\u0001').first.toLowerCase()));
    expect(morning.body, endsWith(S.tikVoorPlan));
    final grey = buildMorningMessage(
        sunnyPlan(), DateTime.utc(2027, 4, 10, 5), greyAfter: true)!;
    expect(grey.body.length, lessThanOrEqualTo(80), reason: grey.body);
    expect(grey.body, endsWith(S.grijsNa));
    final evening = buildEveningMessage(
        sunnyPlan(date: DateTime.utc(2027, 4, 11)),
        DateTime.utc(2027, 4, 10, 19))!;
    expect(evening.body, contains('Αύριο λιακάδα'));
    expect(evening.title, startsWith('Πλυντήριο ρούχων: βάλε '));
    expect(evening.title, contains('απόψε'));
    expect(evening.title.indexOf('ώρες'), lessThan(40));
    for (var wd = 1; wd <= 7; wd++) {
      expect(S.weekTitel(wd).length, lessThanOrEqualTo(80));
    }
    expect(S.weekTekst('11:00–13:00').length, lessThanOrEqualTo(80));
    expect(s.snelMorgenKort.length, lessThanOrEqualTo(10));
    expect(s.snelDelenKort.length, lessThanOrEqualTo(10));
    expect(s.snelMorgenLang.length, lessThanOrEqualTo(25));
    expect(s.snelDelenLang.length, lessThanOrEqualTo(25));
    expect(s.weinigZon.toLowerCase(),
        contains(s.dagKort(DayVerdict.weinigZon).toLowerCase()));
  });
}
