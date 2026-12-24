import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/data/places.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/l10n/strings.dart';

const _lang = AppLanguage.lt;

DayPlan _sunnyPlan(DateTime date) {
  final steps = [
    for (var h = 4; h < 22; h++)
      WeatherStep(
        startUtc: date.add(Duration(hours: h)),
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
    acKw: acPowerSeries(system, steps, 52.1, 5.1),
    appliances: const [Appliance.washer, Appliance.dishwasher],
    someoneHome: false,
  );
}

/// Every member with representative arguments, as (name, text).
List<(String, String)> _all(Strings s) {
  final d = DateTime(2026, 11, 9);
  return [
    ('zonnig', s.zonnig),
    ('wisselend', s.wisselend),
    ('weinigZon', s.weinigZon),
    ('vandaag', s.vandaag),
    ('morgen', s.morgen),
    ('besteMoment', s.besteMoment),
    ('deelKnop', s.deelKnop),
    ('deelOnderwerp', s.deelOnderwerp),
    ('deelVoet', s.deelVoet),
    for (final sunny in [true, false])
      for (final today in [true, false])
        ('deelKop', s.deelKop(sunny: sunny, window: '11:00–15:00', isToday: today)),
    ('deelRegel', s.deelRegel('Skalbimo mašina', null, '14:30')),
    ('deelRegel', s.deelRegel('Skalbimo mašina', '10:00', '14:30')),
    ('geenGoedMoment', s.geenGoedMoment(isToday: true)),
    ('geenGoedMoment', s.geenGoedMoment(isToday: false)),
    ('geenVerwachting', s.geenVerwachting),
    ('bewaarDeWas', s.bewaarDeWas),
    for (var w = 1; w <= 7; w++) ...[
      ('weekdagKort', s.weekdagKort(w)),
      ('weekdagLang', s.weekdagLang(w)),
      ('bewaarVoor', s.bewaarVoor(weekday: w, isTomorrow: false, venster: '11:00–15:00', onzeker: w.isEven)),
      ('widgetBewaarVoor', s.widgetBewaarVoor(w)),
      ('weekTitel', s.weekTitel(w)),
    ],
    ('bewaarVoor', s.bewaarVoor(weekday: 1, isTomorrow: true, venster: '11:00–15:00', onzeker: false)),
    ('komendeDagen', s.komendeDagen),
    ('besteLabel', s.besteLabel),
    ('weekOnzeker', s.weekOnzeker),
    ('besteKans', s.besteKans('11:00–15:00', isToday: true)),
    ('besteKans', s.besteKans('11:00–15:00', isToday: false)),
    ('widgetBesteKans', s.widgetBesteKans('11:00–15:00')),
    ('kanaalWeek', s.kanaalWeek),
    ('kanaalWeekUitleg', s.kanaalWeekUitleg),
    ('weekTekst', s.weekTekst('11:00–13:00')),
    ('weerdata', s.weerdata),
    ('opnieuw', s.opnieuw),
    ('brandveilig', s.brandveilig),
    ('teZonnig', s.teZonnig),
    ('klopte', s.klopte),
    ('teSomber', s.teSomber),
    ('bedanktKalibratie', s.bedanktKalibratie),
    ('batterijNotitie', s.batterijNotitie),
    ('stekkerbatterijNotitie', s.stekkerbatterijNotitie),
    ('capaciteitNotitie', s.capaciteitNotitie),
    ('verouderdeData', s.verouderdeData('09:40')),
    ('verouderdeVerwachting', s.verouderdeVerwachting('09:40')),
    ('taalEnWeergave', s.taalEnWeergave),
    ('teVeelVoorEenRichting', s.teVeelVoorEenRichting(40)),
    ('taalMeertalig', s.taalMeertalig),
    ('waarPanelen', s.waarPanelen),
    ('panelenOpDak', s.panelenOpDak),
    ('panelenDakStekker', s.panelenDakStekker),
    ('dakStekkerKort', s.dakStekkerKort(12, 2, s.compassLong[4])),
    ('dakEnkel', s.dakEnkel),
    ('stekkerDeel', s.stekkerDeel),
    ('deel', s.deel(2)),
    ('geenAutoBoiler', s.geenAutoBoiler),
    ('omvormerVraag', s.omvormerVraag),
    ('omvormerUitleg', s.omvormerUitleg),
    ('grpApp', s.grpApp),
    ('timerBereikHint', s.timerBereikHint),
    ('checkGeplandUit', s.checkGeplandUit),
    ('checkGeplandTijdzone', s.checkGeplandTijdzone),
    ('checkAchtergrondOud', s.checkAchtergrondOud('09:40')),
    ('actieTimerGezet', s.actieTimerGezet('Skalbimo mašina')),
    ('alleenStekker', s.alleenStekker),
    ('stekkerStand', s.stekkerStand),
    ('dakRechtop', s.dakRechtop),
    ('heroStraks', s.heroStraks('Skalbimo mašina', '13:00')),
    ('heroAllesAan', s.heroAllesAan),
    ('statusStraks', s.statusStraks),
    ('statusVoorbij', s.statusVoorbij),
    ('boilerKlok', s.boilerKlok('11:00', '15:00')),
    ('boilerKlokNu', s.boilerKlokNu('11:00', '15:00', clockChanged: true)),
    ('boilerKlokNu', s.boilerKlokNu('11:00', '15:00', clockChanged: false)),
    ('boilerKlokIngesteld', s.boilerKlokIngesteld),
    ('boilerKlokSeizoen', s.boilerKlokSeizoen),
    for (final t in [true, false]) ...[
      ('boilerKlokGenoeg', s.boilerKlokGenoeg(today: t)),
      ('boilerKlokDeels', s.boilerKlokDeels(today: t)),
      ('boilerKlokWeinig', s.boilerKlokWeinig(today: t)),
      ('widgetWeinigZon', s.widgetWeinigZon(isToday: t)),
      ('planVoor', s.planVoor(isToday: t)),
      ('dakVerwacht', s.dakVerwacht('18,2', isToday: t)),
      ('pastNietInZon', s.pastNietInZon('Indaplovė', isToday: t)),
      ('ochtendTitel', s.ochtendTitel(sunny: t, window: '11:00–15:00')),
      ('avondTitel', s.avondTitel(sunny: t, window: '11:00–15:00')),
      ('panelenNaar', s.panelenNaar(t)),
      ('thuisAntwoord', s.thuisAntwoord(t)),
      ('checkToestemming', s.checkToestemming(t)),
      ('checkBatterij', s.checkBatterij(t)),
      ('checkKanaal', s.checkKanaal(t, s.kanaalDag)),
      ('checkGepland', s.checkGepland(t)),
      ('infoStekker', s.infoStekker(800, general: t)),
    ],
    ('stapVan', s.stapVan(1, 4)),
    ('besparingKop', s.besparingKop(s.money(Currency.eur, '10–70'))),
    ('besparingModelKort', s.besparingModelKort),
    ('besparingModelExtra', s.besparingModelExtra),
    ('besparingAlgemeenKort', s.besparingAlgemeenKort('0,15–0,25 €')),
    ('besparingAlgemeenExtra', s.besparingAlgemeenExtra),
    ('wattPerPaneelKort', s.wattPerPaneelKort),
    ('codeGekopieerd', s.codeGekopieerd),
    ('meldingenVolledig', s.meldingenVolledig),
    ('avondmeldingAan', s.avondmeldingAan('19:00')),
    ('gisterenOm', s.gisterenOm('09:40')),
    ('wasmachine', s.wasmachine),
    ('vaatwasser', s.vaatwasser),
    ('wasdroger', s.wasdroger),
    ('eindtijd', s.eindtijd('14:30')),
    ('startOm', s.startOm('11:00')),
    ('momentVoorbij', s.momentVoorbij),
    ('zetNuAan', s.zetNuAan),
    ('geenApparaten', s.geenApparaten),
    ('drogerNaThuiskomst', s.drogerNaThuiskomst),
    ('alleenAlsThuis', s.alleenAlsThuis),
    ('timerVanaf', s.timerVanaf('22:52', morgen: true)),
    ('timerVanaf', s.timerVanaf('22:52', morgen: false)),
    ('timerMorgenochtend', s.timerMorgenochtend),
    ('urenKort', s.urenKort(24)),
    ('welkomTitel', s.welkomTitel),
    ('welkomUitleg', s.welkomUitleg),
    for (final c in Country.values) ...[
      ('besparingFeit', s.besparingFeit(c)),
      ('weetjesTitel', s.weetjesTitel(c)),
      ('countryName', s.countryName(c)),
      for (final (t, b) in s.weetjes(c)) ...[('weetje', t), ('weetje', b)],
    ],
    ('besparingFeit', s.besparingFeit(Country.be, region: Region.wallonia, legacyNetting: true)),
    ('besparingZonderBedrag', s.besparingZonderBedrag),
    ('besparingOudeRegeling', s.besparingOudeRegeling('compensation')),
    ('oudeRegelingVraag', s.oudeRegelingVraag('compensation')),
    ('oudeRegelingUitleg', s.oudeRegelingUitleg),
    ('besparingModel', s.besparingModel),
    ('besparingAlgemeen', s.besparingAlgemeen('0,15–0,25 €', '10–55 €')),
    ('moneyIso', s.moneyIso('SEK', '0,80')),
    ('moneyEstimate', s.moneyEstimate('EUR', 0.25, digits: 2)),
    ('land', s.land),
    ('plaats', s.plaats),
    ('stap1Titel', s.stap1Titel),
    ('stap1Uitleg', s.stap1Uitleg),
    ('weerdataKort', s.weerdataKort),
    ('opbrengstLink', s.opbrengstLink),
    ('ritmeVraag', s.ritmeVraag),
    for (final r in NudgeRhythm.values) ('ritme', s.ritme(r)),
    ('ritmeUitleg', s.ritmeUitleg),
    ('meldingSub', s.meldingSub),
    ('startRond', s.startRond('11:00')),
    ('thuiskomVraag', s.thuiskomVraag),
    ('thuiskomWisselt', s.thuiskomWisselt),
    ('thuiskomUitleg', s.thuiskomUitleg),
    ('proefVoorbijTitel', s.proefVoorbijTitel),
    ('koopKnop', s.koopKnop(null)),
    ('koopKnop', s.koopKnop('4,99 €')),
    ('herstelKnop', s.herstelKnop),
    ('gekocht', s.gekocht),
    ('koopMislukt', s.koopMislukt),
    ('koopWacht', s.koopWacht),
    ('winkelWeg', s.winkelWeg),
    ('geenAankoop', s.geenAankoop),
    ('huisTitel', s.huisTitel),
    ('huisUitleg', s.huisUitleg),
    ('huisStart', s.huisStart),
    ('huisCodeUitleg', s.huisCodeUitleg),
    ('huisCodeDelen', s.huisCodeDelen),
    ('huisHebCode', s.huisHebCode),
    ('huisCodeVeld', s.huisCodeVeld),
    ('huisCodeFout', s.huisCodeFout),
    ('huisPlakken', s.huisPlakken),
    ('huisKoppelen', s.huisKoppelen),
    ('huisWelGekoppeld', s.huisWelGekoppeld),
    ('huisLaatst', s.huisLaatst('09:40')),
    ('huisOntkoppelen', s.huisOntkoppelen),
    ('huisOntkoppelenVraag', s.huisOntkoppelenVraag),
    ('huisNietGekoppeld', s.huisNietGekoppeld),
    ('huisBerichtOnderwerp', s.huisBerichtOnderwerp),
    ('huisBericht', s.huisBericht('ABCD-1234')),
    ('widgetProefVoorbij', s.widgetProefVoorbij),
    ('volledigTitel', s.volledigTitel),
    ('eenmalig', s.eenmalig),
    ('geenPlaatsGevonden', s.geenPlaatsGevonden),
    ('schattingBewolking', s.schattingBewolking),
    ('aantalPanelen', s.aantalPanelen),
    ('veld', s.veld(s.land, s.countryName(Country.nl))),
    ('wp', s.wp(430)),
    ('richting', s.richting),
    ('tweedeKant', s.tweedeKant),
    ('meerDakvlakken', s.meerDakvlakken),
    ('meerDakvlakkenUitleg', s.meerDakvlakkenUitleg),
    ('dakvlak', s.dakvlak(2)),
    ('dakvlakToevoegen', s.dakvlakToevoegen),
    ('dakvlakWeghalen', s.dakvlakWeghalen),
    ('weergave', s.weergave),
    ('themaSysteem', s.themaSysteem),
    ('themaLicht', s.themaLicht),
    ('themaDonker', s.themaDonker),
    ('verdelingVraag', s.verdelingVraag),
    ('verdeling', s.verdeling(s.compassLong[2], 8, s.compassLong[6], 4)),
    ('soortDak', s.soortDak),
    ('dakSchuin', s.dakSchuin),
    ('dakPlat', s.dakPlat),
    ('dakSteil', s.dakSteil),
    ('jaarOpbrengst', s.jaarOpbrengst),
    ('jaarOpbrengstKort', s.jaarOpbrengstKort),
    ('jaarOpbrengstFout', s.jaarOpbrengstFout),
    ('batterijVraag', s.batterijVraag),
    ('batterijNee', s.batterijNee),
    ('batterijThuis', s.batterijThuis),
    ('batterijStekker', s.batterijStekker),
    ('batterijStekkerUitleg', s.batterijStekkerUitleg),
    ('stap3Titel', s.stap3Titel),
    ('timerVraag', s.timerVraag),
    ('timerVraagVaatwasser', s.timerVraagVaatwasser),
    ('zelfdeTimerVaatwasser', s.zelfdeTimerVaatwasser),
    ('timerVraagDroger', s.timerVraagDroger),
    ('zelfdeTimerDroger', s.zelfdeTimerDroger),
    ('eigenApparaatToevoegen', s.eigenApparaatToevoegen),
    ('eigenApparaatAanpassen', s.eigenApparaatAanpassen),
    ('eigenVoorbeelden', s.eigenVoorbeelden),
    ('eigenNaam', s.eigenNaam),
    ('eigenNaamHint', s.eigenNaamHint),
    ('eigenVermogen', s.eigenVermogen),
    ('eigenDuur', s.eigenDuur),
    ('eigenPiekVraag', s.eigenPiekVraag),
    ('eigenPiekGelijk', s.eigenPiekGelijk),
    ('eigenPiekBegin', s.eigenPiekBegin),
    ('eigenTimerVraag', s.eigenTimerVraag),
    ('eigenWegVraag', s.eigenWegVraag),
    ('eigenNietVoor', s.eigenNietVoor),
    ('weghalen', s.weghalen),
    ('wijzigingenBewaren', s.wijzigingenBewaren),
    ('weggooien', s.weggooien),
    ('voorbeeldEbike', s.voorbeeldEbike),
    ('voorbeeldOntvochtiger', s.voorbeeldOntvochtiger),
    ('eigenSamenvatting', s.eigenSamenvatting(2000, 90)),
    ('timerKlaarOver', s.timerKlaarOver),
    ('timerStartOver', s.timerStartOver),
    ('timerEindtijd', s.timerEindtijd),
    ('timerGeen', s.timerGeen),
    ('timerBereik', s.timerBereik),
    ('thuisVraag', s.thuisVraag),
    ('infoStekkerTitel', s.infoStekkerTitel),
    ('infoBatterijTitel', s.infoBatterijTitel),
    ('infoBatterij', s.infoBatterij),
    ('infoThuisTitel', s.infoThuisTitel),
    ('infoThuis', s.infoThuis),
    for (final car in [true, false])
      for (final boiler in [true, false])
        if (car || boiler)
          ('autoBoilerTitel', s.autoBoilerTitel(car: car, boiler: boiler)),
    ('autoAdvies', s.autoAdvies('11:00', '15:00', 16, '12')),
    ('autoNiet', s.autoNiet),
    ('autoVoorbij', s.autoVoorbij),
    ('boilerVoet', s.boilerVoet),
    ('autoVraag', s.autoVraag),
    ('autoGeen', s.autoGeen),
    ('auto1Fase', s.auto1Fase),
    ('auto3Fasen', s.auto3Fasen),
    ('ampVraag', s.ampVraag),
    ('boilerVraag', s.boilerVraag),
    ('boilerGeen', s.boilerGeen),
    ('boilerElektrisch', s.boilerElektrisch),
    ('boilerWarmtepomp', s.boilerWarmtepomp),
    ('ja', s.ja),
    ('nee', s.nee),
    ('meldingKnop', s.meldingKnop),
    ('zonderMelding', s.zonderMelding),
    ('verder', s.verder),
    ('terug', s.terug),
    ('klaar', s.klaar),
    ('instellingen', s.instellingen),
    ('meldingen', s.meldingen),
    ('ochtendmelding', s.ochtendmelding),
    ('tijdOchtendmelding', s.tijdOchtendmelding),
    ('tijdAvondmelding', s.tijdAvondmelding),
    ('tijdAvondmeldingUitleg', s.tijdAvondmeldingUitleg),
    ('avondmelding', s.avondmelding),
    ('privacyBronnen', s.privacyBronnen),
    ('privacyTekst', s.privacyTekst),
    ('privacyVerklaring', s.privacyVerklaring),
    ('ossLicenties', s.ossLicenties),
    ('weerdataLicentie', s.weerdataLicentie),
    ('meldingenGeweigerd', s.meldingenGeweigerd),
    ('klaarRond', s.klaarRond('17:30')),
    ('gedaan', s.gedaan),
    ('huisVol', s.huisVol),
    for (var m = 1; m <= 12; m++) ...[
      ('maandNaam', s.maandNaam(m)),
      ('maandTitel', s.maandTitel(m)),
      ('datumKort', s.datumKort(DateTime(2026, m, 9))),
      ('zonTerugSinds', s.zonTerugSinds(DateTime(2026, m, 9))),
    ],
    ('maandKwh', s.maandKwh(31)),
    ('kaartSluiten', s.kaartSluiten),
    ('datumMetDag', s.datumMetDag(d)),
    ('pauze3Dagen', s.pauze3Dagen),
    ('pauzeWeek', s.pauzeWeek),
    ('pauze2Weken', s.pauze2Weken),
    ('pauzeDatum', s.pauzeDatum),
    ('pauzeTot', s.pauzeTot(s.datumMetDag(d))),
    ('pauzeKort', s.pauzeKort(s.datumKort(d))),
    ('pauzeVandaag', s.pauzeVandaag(s.datumMetDag(d))),
    ('pauzeCheck', s.pauzeCheck(s.datumMetDag(d))),
    ('pauzeWeerAan', s.pauzeWeerAan),
    ('perWeekKop', s.perWeekKop),
    ('perWeekGeleerd', s.perWeekGeleerd),
    ('kloptGisteren', s.kloptGisteren),
    ('weetJePrecies', s.weetJePrecies),
    ('nietPerWeek', s.nietPerWeek),
    ('zetTimerOp', s.zetTimerOp(s.uren(const Duration(minutes: 390)))),
    ('klaarRondZin', s.klaarRondZin('14:30')),
    ('startZelfRond', s.startZelfRond('11:00')),
    ('timersMorgen', s.timersMorgen(1)),
    ('timersMorgen', s.timersMorgen(2, vanaf: '07:00')),
    ('kiesEerstTimer', s.kiesEerstTimer),
    ('voorstelLabel', s.voorstelLabel('Skalbimo mašina')),
    ('opbrengstLeert', s.opbrengstLeert),
    for (final l in [true, false])
      ('leerFactor', s.leerFactor(12, 9, lager: l)),
    for (final n in [1, 2, 3, 4]) ...[
      ('pakDag', s.pakDag(n, isToday: true)),
      ('pakDag', s.pakDag(n, isToday: false)),
    ],
    ('grijsNa', s.grijsNa),
    for (final o in [true, false]) ...[
      ('voorstelPerWeek', s.voorstelPerWeek('Skalbimo mašina 3×', geleerd: o)),
      ('leerFactor', s.leerFactor(5, 1, lager: o)),
    ],
    ('voorstelAanpassen', s.voorstelAanpassen),
    ('hoeVaakPerWeek', s.hoeVaakPerWeek),
    ('geenVoorstel', s.geenVoorstel),
    ('heroTimerNu', s.heroTimerNu('Skalbimo mašina')),
    ('heroAanNu', s.heroAanNu('Skalbimo mašina')),
    ('statusTimerNu', s.statusTimerNu),
    ('statusAanNu', s.statusAanNu),
    ('timerGezet', s.timerGezet),
    ('timerGezetRond', s.timerGezetRond('11:00')),
    ('markeerTimerGezet', s.markeerTimerGezet('Skalbimo mašina')),
    ('isTimerGezet', s.isTimerGezet('Skalbimo mašina')),
    ('koopGratis', s.koopGratis),
    ('koopOok', s.koopOok),
    for (final p in s.koopPunten) ('koopPunten', p),
    ('actieAangezet', s.actieAangezet('Skalbimo mašina')),
    ('meldingGenoteerd', s.meldingGenoteerd('Skalbimo mašina')),
    ('aangezetOm', s.aangezetOm('10:05')),
    ('markeerAangezet', s.markeerAangezet('Skalbimo mašina')),
    ('isAangezet', s.isAangezet('Skalbimo mašina')),
    ('opbrengstFout', s.opbrengstFout),
    ('andereTijdzone', s.andereTijdzone('Utrecht')),
    ('zonweekBespaard', s.zonweekBespaard('12 €')),
    ('zonweekBespaardVanaf', s.zonweekBespaardVanaf('12 €', 2027)),
    ('waakhond', s.waakhond),
    ('waakhondUnknown', s.waakhondUnknown),
    ('waakhondHealthy', s.waakhondHealthy(97)),
    ('waakhondSlightlyLow', s.waakhondSlightlyLow(85)),
    ('waakhondCheck', s.waakhondCheck(70)),
    ('voerOpbrengstIn', s.voerOpbrengstIn),
    ('opbrengstVraag', s.opbrengstVraag),
    ('opbrengstVeld', s.opbrengstVeld),
    ('waakhondUitlegTitel', s.waakhondUitlegTitel),
    ('waakhondUitleg', s.waakhondUitleg),
    ('begrepen', s.begrepen),
    ('opslaan', s.opslaan),
    ('annuleren', s.annuleren),
    ('opbrengstBedankt', s.opbrengstBedankt),
    for (final k in ExplanationKind.values) ...[
      ('uitleg', s.uitleg(k, 7, isToday: true)),
      ('uitleg', s.uitleg(k, 7, isToday: false)),
    ],
    ('tikVoorPlan', s.tikVoorPlan),
    ('widgetOud', s.widgetOud),
    ('widgetBijgewerkt', s.widgetBijgewerkt('09:40')),
    ('widgetPinTitel', s.widgetPinTitel),
    ('widgetPinUitleg', s.widgetPinUitleg),
    ('widgetPinKnop', s.widgetPinKnop),
    ('nietNu', s.nietNu),
    ('feedbackTitel', s.feedbackTitel),
    ('feedbackUitleg', s.feedbackUitleg),
    ('feedbackNaar', s.feedbackNaar('a@b.c')),
    for (final k in FeedbackKind.values) ('feedbackSoort', s.feedbackSoort(k)),
    ('feedbackBericht', s.feedbackBericht),
    ('feedbackTechInfo', s.feedbackTechInfo),
    ('feedbackTechUitleg', s.feedbackTechUitleg),
    ('feedbackVersturen', s.feedbackVersturen),
    ('feedbackKopieer', s.feedbackKopieer),
    ('feedbackGekopieerd', s.feedbackGekopieerd),
    ('feedbackGeenApp', s.feedbackGeenApp),
    ('techInfoKop', s.techInfoKop),
    ('beoordeel', s.beoordeel),
    ('checkTitel', s.checkTitel),
    ('checkAchtergrond', s.checkAchtergrond(null)),
    ('checkAchtergrond', s.checkAchtergrond('09:40')),
    ('openAppInstellingen', s.openAppInstellingen),
    ('hulpMelding', s.hulpMelding),
    ('hulpIntro', s.hulpIntro),
    ('hulpAlleTelefoons', s.hulpAlleTelefoons),
    for (final x in [
      ...s.hulpAlleStappen,
      ...s.hulpSamsung,
      ...s.hulpXiaomi,
      ...s.hulpOnePlus
    ])
      ('hulp', x),
    ('hulpSlot', s.hulpSlot),
    ('grpPlaats', s.grpPlaats),
    ('grpDak', s.grpDak),
    ('grpApparaten', s.grpApparaten),
    ('grpHulp', s.grpHulp),
    ('gekochtKort', s.gekochtKort),
    ('gratisHierKort', s.gratisHierKort),
    ('gratisHier', s.gratisHier),
    ('geenApparatenKort', s.geenApparatenKort),
    ('dakKort', s.dakKort(12, s.compassLong[4])),
    ('meldingenKort', s.meldingenKort(null, null)),
    ('meldingenKort', s.meldingenKort('07:00', '19:00')),
    ('nuLabel', s.nuLabel),
    for (final v in DayVerdict.values) ('dagKort', s.dagKort(v)),
    ('programmaDuurVraag', s.programmaDuurVraag),
    ('timerStapVraag', s.timerStapVraag),
    for (final m in [30, 60, 90, 120]) ('halveUren', s.halveUren(m)),
    for (final m in [45, 60, 135]) ('duurKort', s.duurKort(m)),
    ('proefBijnaOm', s.proefBijnaOm(0)),
    ('ongedaanMaken', s.ongedaanMaken),
    ('apparatenKiezen', s.apparatenKiezen),
    ('kiesMinstensEen', s.kiesMinstensEen),
    ('apparaatWeg', s.apparaatWeg),
    ('naamNodig', s.naamNodig),
    ('widgetHandmatig', s.widgetHandmatig),
    ('avondVroegst', s.avondVroegst('16:00')),
    ('huisNietBijgewerkt', s.huisNietBijgewerkt),
    ('huisNuBijwerken', s.huisNuBijwerken),
    ('snelMorgenKort', s.snelMorgenKort),
    ('snelMorgenLang', s.snelMorgenLang),
    ('snelDelenKort', s.snelDelenKort),
    ('snelDelenLang', s.snelDelenLang),
    for (final n in [0, 1, 2, 5, 12, 21, 22, 25]) ...[
      ('panelenAantal', s.panelenAantal(n)),
      ('proefNog', s.proefNog(n)),
      ('proefBijnaOm', s.proefBijnaOm(n)),
      ('huisGekoppeld', s.huisGekoppeld(n)),
      ('zonweekSamen', s.zonweekSamen(n)),
      ('mijlpaal', s.mijlpaal(n)),
      ('zonweek', s.zonweek(n)),
      ('maandBeurten', s.maandBeurten(n + 3, n, samen: n.isEven)),
      ('zonweekDagen', s.zonweekDagen(n + 3, n, samen: n.isOdd)),
      ('zonTerugMaanden', s.zonTerugMaanden(n)),
      ('opbrengstNogDagen', s.opbrengstNogDagen(n)),
      ('leerFactorGoed', s.leerFactorGoed(n)),
      ('watt', s.watt(n * 100)),
    ],
  ];
}

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));
  final s = Strings.of(_lang);
  final en = Strings.of(AppLanguage.en);

  test('every member works and nothing is empty', () {
    for (final (name, text) in _all(s)) {
      expect(text.trim(), isNotEmpty, reason: name);
      expect(text, isNot(contains('\$')), reason: name);
    }
    expect(s.compass.toSet(), hasLength(8));
    expect(s.compassLong.toSet(), hasLength(8));
    expect(s.koopPunten, hasLength(en.koopPunten.length));
    for (final c in Country.values) {
      expect(s.weetjes(c), hasLength(en.weetjes(c).length), reason: c.name);
    }
  });

  test('the texts are translated, not left in English', () {
    for (final (a, b) in [
      (s.welkomUitleg, en.welkomUitleg),
      (s.timerGezet, en.timerGezet),
      (s.gedaan, en.gedaan),
      (s.huisTitel, en.huisTitel),
      (s.privacyTekst, en.privacyTekst),
      (s.waakhondUitleg, en.waakhondUitleg),
      (s.weetjes(Country.de).first.$2, en.weetjes(Country.de).first.$2),
      (s.weetjes(Country.world).last.$1, en.weetjes(Country.world).last.$1),
      (s.hulpSamsung.first, en.hulpSamsung.first),
      (s.timerKlaarOver, en.timerKlaarOver),
    ]) {
      expect(a, isNot(b));
    }
    expect(s.welkomUitleg, contains('laikmatį'));
  });

  test('placeholders appear in the text', () {
    expect(s.heroStraks('Indaplovė', '13:00'),
        allOf(contains('Indaplovė'), contains('13:00')));
    expect(s.avondKlaarOver('Indaplovė', '8 val.', '13:00'),
        allOf(startsWith('Indaplovė: '), contains('8 val.'), contains('13:00')));
    expect(s.autoAdvies('11:00', '15:00', 16, '12'),
        allOf(contains('11:00'), contains('15:00'), contains('16'), contains('12')));
    expect(s.huisBericht('ABCD-1234'), contains('ABCD-1234'));
    expect(s.andereTijdzone('Vilnius'), contains('Vilnius'));
    expect(s.leerFactor(12, 9, lager: true), allOf(contains('12\u00A0%'), contains('9')));
    expect(s.weekTitel(3), endsWith('trečiadienis'));
  });

  test('numbers, money and dates the Lithuanian way', () {
    expect(s.decimal(3.45), '3,5');
    expect(s.decimal(2.25, digits: 2), '2,25');
    expect(s.money(Currency.eur, '10–70'), '10–70 €');
    expect(s.moneyIso('SEK', '0,80'), '0,80 SEK');
    expect(s.watt(2000), '2 000 W');
    expect(s.datumKort(DateTime(2026, 11, 9)), 'lapkr. 9 d.');
    expect(s.datumMetDag(DateTime(2026, 11, 8)), 'lapkr. 8 d. (Sk)');
    expect(s.zonTerugSinds(DateTime(2026, 10, 3)), contains('nuo spalio 3 d.'));
    expect(s.maandTitel(10), startsWith('Spalis'));
    expect(s.bewaarVoor(weekday: 3, isTomorrow: false, venster: '11:00', onzeker: false),
        startsWith('Skalbinius atidėkite iki trečiadienio'));
    // Hours as displays write them: the same in every case.
    expect(s.uren(const Duration(minutes: 390)), '6,5 val.');
    expect(s.uren(const Duration(hours: 1)), '1 val.');
  });

  test('plural forms for 1, 2, 5 and 21 (and 10, 11, 12)', () {
    expect(s.panelenAantal(1), '1 modulis');
    expect(s.panelenAantal(2), '2 moduliai');
    expect(s.panelenAantal(5), '5 moduliai');
    expect(s.panelenAantal(10), '10 modulių');
    expect(s.panelenAantal(11), '11 modulių');
    expect(s.panelenAantal(12), '12 modulių');
    expect(s.panelenAantal(21), '21 modulis');
    expect(s.panelenAantal(22), '22 moduliai');
    expect(s.proefNog(1), endsWith('1 diena'));
    expect(s.proefNog(2), endsWith('2 dienos'));
    expect(s.proefNog(5), endsWith('5 dienos'));
    expect(s.proefNog(10), endsWith('10 dienų'));
    expect(s.proefNog(21), endsWith('21 diena'));
    expect(s.huisGekoppeld(1), endsWith('1 kitu telefonu'));
    expect(s.huisGekoppeld(2), endsWith('2 kitais telefonais'));
    expect(s.huisGekoppeld(10), endsWith('10 kitų telefonų'));
    expect(s.huisGekoppeld(21), endsWith('21 kitu telefonu'));
    expect(s.zonTerugMaanden(1), contains('1 mėnesį'));
    expect(s.zonTerugMaanden(2), contains('2 mėnesius'));
    expect(s.zonTerugMaanden(12), contains('12 mėnesių'));
    expect(s.maandBeurten(3, 1, samen: false), endsWith('per 1 dieną'));
    expect(s.maandBeurten(9, 5, samen: false), endsWith('per 5 dienas'));
    expect(s.maandBeurten(30, 21, samen: false), endsWith('per 21 dieną'));
  });

  group('notifications', () {
    final morningUtc = DateTime.utc(2027, 4, 10, 5);
    test('morning: name and value first, short', () {
      useLanguage(_lang);
      final msg = buildMorningMessage(_sunnyPlan(DateTime.utc(2027, 4, 10)), morningUtc)!;
      expect(msg.title, startsWith('Skalbimo mašina: '));
      expect(msg.title.toLowerCase(),
        contains(S.zetTimerOp('\u0001').split('\u0001').first.toLowerCase()));
      expect(msg.body, isNot(contains('..')));
      expect(msg.body, endsWith(S.tikVoorPlan));
      final grey = buildMorningMessage(
          _sunnyPlan(DateTime.utc(2027, 4, 10)), morningUtc,
          greyAfter: true)!;
      expect(grey.body.length, lessThanOrEqualTo(80), reason: grey.body);
      expect(grey.body, endsWith(S.grijsNa));
    });

    test('evening: name and value first', () {
      useLanguage(_lang);
      final plan = _sunnyPlan(DateTime.utc(2027, 4, 11));
      final msg = buildEveningMessage(plan, DateTime.utc(2027, 4, 10, 19))!;
      expect(msg.title, startsWith('Skalbimo mašina: nustatykite '));
      expect(msg.title, contains('laikmatyje šįvakar'));
      expect(msg.title.indexOf('val.'), lessThan(40));
    });

    test('week message and shortcut labels fit', () {
      for (var wd = 1; wd <= 7; wd++) {
        expect(s.weekTitel(wd).length, lessThanOrEqualTo(80));
      }
      expect(s.weekTekst('11:00–13:00').length, lessThanOrEqualTo(80));
      expect(s.snelMorgenKort.length, lessThanOrEqualTo(10));
      expect(s.snelDelenKort.length, lessThanOrEqualTo(10));
      expect(s.snelMorgenLang.length, lessThanOrEqualTo(25));
      expect(s.snelDelenLang.length, lessThanOrEqualTo(25));
    });
  });
}
