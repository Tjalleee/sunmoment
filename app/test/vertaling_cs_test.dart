import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/notifications.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/l10n/strings.dart';

const lat = 52.1, lon = 5.1;

List<WeatherStep> day(double Function(int h) ghiAt, {DateTime? date}) => [
      for (var h = 4; h < 22; h++)
        WeatherStep(
          startUtc: (date ?? DateTime.utc(2027, 4, 10)).add(Duration(hours: h)),
          duration: const Duration(hours: 1),
          ghi: ghiAt(h),
          dni: ghiAt(h) * 1.1,
          dhi: ghiAt(h) * 0.25,
          temperatureC: 15,
          windMs: 2,
        ),
    ];

DayPlan sunnyPlan({DateTime? date}) {
  final steps = day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0, date: date);
  final system = PvSystem(
      planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4.3)]);
  return buildDayPlan(
    steps: steps,
    acKw: acPowerSeries(system, steps, lat, lon),
    appliances: const [Appliance.washer, Appliance.dishwasher],
    someoneHome: false,
  );
}

/// Every member with representative arguments.
List<String> everything(Strings s) {
  final d = DateTime(2026, 11, 9);
  return [
    s.zonnig, s.wisselend, s.weinigZon, s.vandaag, s.morgen, s.besteMoment, s.deelKnop, s.deelOnderwerp, s.deelVoet,
    for (final b in [true, false])
      s.deelKop(sunny: b, window: '11:00–15:00', isToday: !b),
    s.deelRegel('Pračka', '10:00', '12:00'), s.deelRegel('Pračka', null, '12:00'),
    s.geenGoedMoment(isToday: true), s.geenVerwachting, s.bewaarDeWas,
    for (var w = 1; w <= 7; w++) ...[
      s.weekdagKort(w), s.weekdagLang(w), s.widgetBewaarVoor(w), s.weekTitel(w),
      s.bewaarVoor(weekday: w, isTomorrow: false, venster: '11:00', onzeker: true),
    ],
    s.bewaarVoor(weekday: 1, isTomorrow: true, venster: '11:00', onzeker: false),
    s.komendeDagen, s.besteLabel, s.weekOnzeker,
    s.besteKans('11:00', isToday: true), s.besteKans('11:00', isToday: false),
    s.widgetBesteKans('11:00'), s.kanaalWeek, s.kanaalWeekUitleg,
    s.weekTekst('11:00'), s.weerdata, s.opnieuw,
    s.brandveilig, s.teZonnig, s.klopte, s.teSomber,
    s.bedanktKalibratie, s.batterijNotitie, s.stekkerbatterijNotitie,
    s.capaciteitNotitie, s.verouderdeData('07:12'),
    s.verouderdeVerwachting('07:12'), s.taalEnWeergave,
    s.teVeelVoorEenRichting(40), s.taalMeertalig, s.waarPanelen,
    s.panelenOpDak, s.panelenDakStekker, s.dakStekkerKort(12, 2, 'Jih'),
    s.dakEnkel, s.stekkerDeel, s.deel(2), s.geenAutoBoiler, s.omvormerVraag,
    s.omvormerUitleg, s.grpApp, s.panelenAantal(5),
    s.timerBereikHint, s.checkGeplandUit, s.checkGeplandTijdzone,
    s.checkAchtergrondOud('07:00'), s.actieTimerGezet('Pračka'),
    s.alleenStekker, s.stekkerStand, s.dakRechtop,
    s.heroStraks('Myčka', '13:00'), s.heroAllesAan,
    s.statusStraks, s.statusVoorbij, s.boilerKlok('11:00', '15:00'),
    s.boilerKlokNu('11:00', '15:00', clockChanged: true),
    s.boilerKlokIngesteld, s.boilerKlokSeizoen,
    for (final t in [true, false]) ...[
      s.boilerKlokGenoeg(today: t), s.boilerKlokDeels(today: t),
      s.boilerKlokWeinig(today: t),
    ],
    s.stapVan(1, 4), s.besparingKop('10–70 €'), s.besparingModelKort,
    s.besparingModelExtra, s.besparingAlgemeenKort('0,15 €'),
    s.besparingAlgemeenExtra, s.wattPerPaneelKort,
    s.codeGekopieerd, s.meldingenVolledig, s.panelenNaar(true),
    s.panelenNaar(false), s.avondmeldingAan('20:00'), s.gisterenOm('07:00'), s.wasmachine, s.vaatwasser, s.wasdroger,
    s.eindtijd('14:00'), s.startOm('11:00'), s.momentVoorbij, s.zetNuAan,
    s.geenApparaten, s.drogerNaThuiskomst, s.alleenAlsThuis,
    s.timerVanaf('22:52', morgen: true), s.timerVanaf('22:52', morgen: false),
    s.timerMorgenochtend, s.urenKort(24), s.decimal(3.45), s.welkomTitel,
    s.welkomUitleg, s.besparingZonderBedrag,
    s.besparingOudeRegeling('net metering'), s.oudeRegelingVraag('opusty'),
    s.oudeRegelingUitleg, s.besparingModel, s.besparingAlgemeen('0,15 €', '10–40 €'),
    for (final c in Currency.values) s.money(c, '10'),
    s.moneyIso('CZK', '3,50'), s.moneyIso('SEK', '1'),
    s.moneyEstimate('CZK', 3.5, digits: 1),
    for (final c in Country.values) ...[ s.countryName(c), s.weetjesTitel(c),
      s.besparingFeit(c, cc: 'CZ'),
      for (final (a, b) in s.weetjes(c)) ...[a, b],
    ],
    s.land, s.plaats, s.stap1Titel, s.stap1Uitleg,
    s.weerdataKort, s.opbrengstLink, s.ritmeVraag,
    for (final r in NudgeRhythm.values) s.ritme(r),
    s.ritmeUitleg, s.meldingSub, s.startRond('11:00'), s.thuiskomVraag, s.thuiskomWisselt,
    s.thuiskomUitleg, s.proefVoorbijTitel, s.koopKnop(null),
    s.koopKnop('2,99 €'), s.herstelKnop, s.gekocht, s.koopMislukt, s.koopWacht,
    s.winkelWeg, s.geenAankoop, s.huisTitel, s.huisUitleg, s.huisStart,
    s.huisCodeUitleg, s.huisCodeDelen, s.huisHebCode, s.huisCodeVeld,
    s.huisCodeFout, s.huisPlakken, s.huisKoppelen, s.huisWelGekoppeld,
    s.huisLaatst('07:00'), s.huisOntkoppelen, s.huisOntkoppelenVraag,
    s.huisNietGekoppeld, s.huisBerichtOnderwerp, s.huisBericht('SM1-abc'),
    s.zonweekSamen(4), s.widgetProefVoorbij, s.volledigTitel, s.eenmalig, s.geenPlaatsGevonden, s.schattingBewolking,
    s.aantalPanelen, s.veld('Místo', 'Brno'),
    s.wp(430), s.richting, ...s.compass, ...s.compassLong,
    s.tweedeKant, s.meerDakvlakken, s.meerDakvlakkenUitleg, s.dakvlak(2),
    s.dakvlakToevoegen, s.dakvlakWeghalen,
    s.weergave, s.themaSysteem, s.themaLicht, s.themaDonker, s.verdelingVraag,
    s.verdeling('Východ', 8, 'Západ', 4), s.soortDak, s.dakSchuin, s.dakPlat,
    s.dakSteil, s.jaarOpbrengst, s.jaarOpbrengstKort, s.jaarOpbrengstFout,
    s.batterijVraag, s.batterijNee, s.batterijThuis, s.batterijStekker,
    s.batterijStekkerUitleg, s.stap3Titel, s.timerVraag,
    s.timerVraagVaatwasser, s.zelfdeTimerVaatwasser, s.timerVraagDroger,
    s.zelfdeTimerDroger, s.eigenApparaatToevoegen, s.eigenApparaatAanpassen,
    s.eigenVoorbeelden, s.eigenNaam, s.eigenNaamHint, s.eigenVermogen,
    s.eigenDuur, s.eigenPiekVraag, s.eigenPiekGelijk, s.eigenPiekBegin,
    s.eigenTimerVraag, s.eigenWegVraag, s.eigenNietVoor, s.weghalen,
    s.wijzigingenBewaren, s.weggooien, s.voorbeeldEbike,
    s.voorbeeldOntvochtiger,
    s.watt(2000), s.watt(700), s.duurKort(90), s.duurKort(45), s.duurKort(120),
    s.eigenSamenvatting(700, 180), s.timerKlaarOver, s.timerStartOver,
    s.timerEindtijd, s.timerGeen, s.timerBereik, s.thuisVraag,
    s.thuisAntwoord(true), s.thuisAntwoord(false), s.infoStekkerTitel,
    s.infoStekker(800), s.infoStekker(800, general: true),
    s.infoBatterijTitel, s.infoBatterij, s.infoThuisTitel, s.infoThuis,
    s.autoBoilerTitel(car: true, boiler: true),
    s.autoBoilerTitel(car: true, boiler: false),
    s.autoBoilerTitel(car: false, boiler: true),
    s.autoAdvies('11:00', '15:00', 16, '12'), s.autoNiet, s.autoVoorbij, s.boilerVoet, s.autoVraag, s.autoGeen, s.auto1Fase,
    s.auto3Fasen, s.ampVraag, s.boilerVraag, s.boilerGeen, s.boilerElektrisch,
    s.boilerWarmtepomp, s.ja, s.nee, s.meldingKnop, s.zonderMelding, s.verder,
    s.terug, s.klaar, s.instellingen, s.meldingen, s.ochtendmelding,
    s.tijdOchtendmelding, s.tijdAvondmelding, s.tijdAvondmeldingUitleg,
    s.avondmelding, s.privacyBronnen, s.privacyTekst, s.privacyVerklaring,
    s.ossLicenties, s.weerdataLicentie, s.meldingenGeweigerd,
    s.klaarRond('17:00'), s.gedaan, s.mijlpaal(10),
    s.zonweek(0), s.zonweek(3), s.huisVol,
    for (var m = 1; m <= 12; m++) ...[s.maandNaam(m), s.maandTitel(m)],
    s.maandBeurten(14, 9, samen: true), s.maandKwh(31),
    s.zonweekDagen(4, 2, samen: false), s.kaartSluiten, s.datumKort(d),
    s.datumMetDag(d), s.pauze3Dagen, s.pauzeWeek, s.pauze2Weken,
    s.pauzeDatum, s.pauzeTot(s.datumMetDag(d)), s.pauzeKort(s.datumKort(d)),
    s.pauzeVandaag(s.datumMetDag(d)), s.pauzeCheck(s.datumMetDag(d)),
    s.pauzeWeerAan, s.snelMorgenKort, s.snelMorgenLang, s.snelDelenKort,
    s.snelDelenLang, s.zonTerugSinds(DateTime(2026, 3, 9)),
    s.zonTerugMaanden(3), s.perWeekKop, s.perWeekGeleerd, s.kloptGisteren,
    s.weetJePrecies, s.nietPerWeek, s.zetTimerOp('6\u00A0hodin'),
    s.klaarRondZin('13:00'), s.startZelfRond('11:00'), s.timersMorgen(1),
    s.timersMorgen(2, vanaf: '07:00'), s.planVoor(isToday: true),
    s.planVoor(isToday: false), s.kiesEerstTimer, s.voorstelLabel('Pračka'),
    s.opbrengstLeert, s.leerFactor(12, 1, lager: true),
    s.leerFactor(12, 7, lager: false), s.leerFactorGoed(7),
    for (final n in [2, 3, 4]) s.pakDag(n, isToday: n.isEven),
    s.grijsNa,
    s.voorstelPerWeek('Pračka 3×', geleerd: true), s.voorstelAanpassen,
    s.hoeVaakPerWeek, s.geenVoorstel, s.heroTimerNu('Pračka'),
    s.heroAanNu('Myčka'), s.statusTimerNu, s.statusAanNu, s.timerGezet,
    s.timerGezetRond('11:00'), s.markeerTimerGezet('Pračka'),
    s.isTimerGezet('Pračka'), s.dakVerwacht('12', isToday: true), s.koopGratis,
    s.koopOok, ...s.koopPunten, s.actieAangezet('Pračka'),
    s.meldingGenoteerd('Pračka'), s.aangezetOm('10:12'),
    s.markeerAangezet('Pračka'), s.isAangezet('Pračka'), s.opbrengstFout,
    s.andereTijdzone('Brno'), s.zonweekBespaard('5 €'),
    s.zonweekBespaardVanaf('5 €', 2027), s.waakhond, s.waakhondUnknown,
    s.waakhondHealthy(98), s.waakhondSlightlyLow(85), s.waakhondCheck(60),
    s.voerOpbrengstIn, s.opbrengstVraag, s.opbrengstVeld,
    s.waakhondUitlegTitel, s.waakhondUitleg, s.begrepen, s.opslaan, s.annuleren,
    s.opbrengstBedankt,
    for (final k in ExplanationKind.values) ...[
      s.uitleg(k, 7, isToday: true), s.uitleg(k, 7, isToday: false),
    ],
    s.ochtendTitel(sunny: true, window: '11:00–15:00'),
    s.ochtendTitel(sunny: false, window: '11:00–15:00'), s.tikVoorPlan,
    s.avondTitel(sunny: true, window: '11:00–15:00'),
    s.avondKlaarOver('Pračka', '14\u00A0hodin', '11:00'),
    s.avondStartOver('Pračka', '14\u00A0hodin', '11:00'),
    s.avondEindtijd('Pračka', '14:00'), s.avondTeVer('Pračka'),
    s.avondVanaf('Pračka', '22:52'), s.avondStartOm('Pračka', '11:00'),
    s.widgetWeinigZon(isToday: true), s.widgetOud, s.widgetBijgewerkt('07:00'),
    s.widgetPinTitel, s.widgetPinUitleg, s.widgetPinKnop, s.nietNu,
    s.feedbackTitel, s.feedbackUitleg, s.feedbackNaar('x@example.org'),
    for (final k in FeedbackKind.values) s.feedbackSoort(k),
    s.feedbackBericht, s.feedbackTechInfo, s.feedbackTechUitleg,
    s.feedbackVersturen, s.feedbackKopieer, s.feedbackGekopieerd,
    s.feedbackGeenApp, s.techInfoKop, s.beoordeel, s.checkTitel,
    for (final ok in [true, false]) ...[
      s.checkToestemming(ok), s.checkBatterij(ok), s.checkKanaal(ok, 'Ráno'),
      s.checkGepland(ok),
    ],
    s.checkAchtergrond(null), s.checkAchtergrond('07:00'),
    s.openAppInstellingen, s.hulpMelding, s.hulpIntro, s.hulpAlleTelefoons,
    ...s.hulpAlleStappen, ...s.hulpSamsung, ...s.hulpXiaomi, ...s.hulpOnePlus,
    s.hulpSlot, s.grpPlaats, s.grpDak, s.grpApparaten, s.grpHulp,
    s.gekochtKort, s.gratisHierKort, s.gratisHier, s.geenApparatenKort,
    s.dakKort(12, 'Jih'), s.meldingenKort('07:00', '20:00'),
    s.meldingenKort(null, null), s.nuLabel,
    for (final v in DayVerdict.values) s.dagKort(v), s.programmaDuurVraag,
    s.pastNietInZon('Myčka', isToday: true), s.timerStapVraag,
    s.halveUren(30), s.halveUren(90), s.halveUren(120), s.proefBijnaOm(0), s.ongedaanMaken, s.apparatenKiezen,
    s.kiesMinstensEen, s.apparaatWeg, s.naamNodig, s.widgetHandmatig,
    s.avondVroegst('16:00'), s.huisNietBijgewerkt, s.huisNuBijwerken,
  ];
}

void main() {
  const lang = AppLanguage.cs;
  final s = Strings.of(lang);
  final en = Strings.of(AppLanguage.en);
  tearDown(() => useLanguage(AppLanguage.nl));

  test('is its own class, not English', () {
    expect(s.runtimeType.toString(), 'StringsCs');
  });

  test('every member gives text', () {
    final all = everything(s);
    for (final t in all) {
      expect(t.trim(), isNotEmpty);
      expect(t, isNot(matches(RegExp(r'\bnull\b'))));
      expect(t, isNot(contains(r'$')));
    }
  });

  test('no English left in distinctive strings', () {
    for (final pick in <String Function(Strings)>[
      (x) => x.welkomUitleg,
      (x) => x.privacyTekst,
      (x) => x.waakhondUitleg,
      (x) => x.infoThuis,
      (x) => x.huisUitleg,
      (x) => x.timerKlaarOver,
      (x) => x.timerGezet,
      (x) => x.gedaan,
      (x) => x.weetjes(Country.gb).first.$2,
      (x) => x.hulpAlleStappen[1],
    ]) {
      expect(pick(s), isNot(pick(en)));
    }
    final all = everything(s).join(' ');
    for (final word in [' the ', ' your ', ' and ', ' with ', 'Settings']) {
      expect(all, isNot(contains(word)), reason: word);
    }
  });

  test('names, times and amounts given to a text appear in it', () {
    expect(s.heroStraks('Myčka', '13:37'), allOf(contains('Myčka'), contains('13:37')));
    expect(s.autoAdvies('11:11', '15:15', 16, '12,3'),
        allOf(contains('11:11'), contains('15:15'), contains('16'), contains('12,3')));
    expect(s.huisBericht('SM1-xyz'), contains('SM1-xyz'));
    expect(s.leerFactor(12, 7, lager: true), allOf(contains('12'), contains('7')));
    expect(s.zonTerugSinds(DateTime(2026, 3, 9)), contains('9. března'));
    expect(s.feedbackNaar('a@b.c'), contains('a@b.c'));
    // a25fix7 (l10n-6): lowercase, as CLDR (and Finnish) write it.
    expect(s.datumMetDag(DateTime(2026, 11, 8)), 'ne 8. 11.');
  });

  test('numbers and money in Czech notation', () {
    expect(s.decimal(3.45), '3,5');
    expect(s.decimal(2.25, digits: 2), '2,25');
    expect(s.watt(2000), '2 000 W');
    expect(s.money(Currency.eur, '10'), '10 €');
    expect(s.moneyIso('CZK', '3,50'), '3,50 Kč');
    expect(s.uren(const Duration(minutes: 390)), '6,5\u00A0hodiny');
  });

  test('plural forms for 1, 2, 5 and 21', () {
    expect(s.uren(const Duration(hours: 1)), '1\u00A0hodinu');
    expect(s.uren(const Duration(hours: 2)), '2\u00A0hodiny');
    expect(s.uren(const Duration(hours: 5)), '5\u00A0hodin');
    expect(s.uren(const Duration(hours: 21)), '21\u00A0hodin');
    expect(s.panelenAantal(1), '1 panel');
    expect(s.panelenAantal(2), '2 panely');
    expect(s.panelenAantal(5), '5 panelů');
    expect(s.panelenAantal(21), '21 panelů');
    expect(s.proefNog(1), 'Zkušební doba: zbývá 1 den');
    expect(s.proefNog(2), 'Zkušební doba: zbývají 2 dny');
    expect(s.proefNog(5), 'Zkušební doba: zbývá 5 dní');
    expect(s.proefNog(21), 'Zkušební doba: zbývá 21 dní');
    expect(s.opbrengstNogDagen(1), contains('1 den'));
    expect(s.opbrengstNogDagen(2), contains('2 dny'));
    expect(s.opbrengstNogDagen(5), contains('5 dní'));
    expect(s.huisGekoppeld(1), contains('1 dalším telefonem'));
    expect(s.huisGekoppeld(2), contains('2 dalšími telefony'));
    expect(s.zonTerugMaanden(1), contains('poslední měsíc'));
    expect(s.zonTerugMaanden(2), contains('poslední 2 měsíce'));
    expect(s.zonTerugMaanden(5), contains('posledních 5 měsíců'));
    expect(s.maandBeurten(1, 1, samen: false), contains('1 dne'));
    expect(s.maandBeurten(5, 5, samen: false), contains('5 dnů'));
    expect(s.proefBijnaOm(21), contains('21 dní'));
  });

  test('notifications: value first, short', () {
    useLanguage(lang);
    final morning =
        buildMorningMessage(sunnyPlan(), DateTime.utc(2027, 4, 10, 5))!;
    expect(morning.title, startsWith('Pračka: '));
    expect(morning.title.toLowerCase(),
        contains(S.zetTimerOp('\u0001').split('\u0001').first.toLowerCase()));
    final grey = buildMorningMessage(sunnyPlan(), DateTime.utc(2027, 4, 10, 5),
        greyAfter: true)!;
    expect(grey.body.length, lessThanOrEqualTo(80), reason: grey.body);
    expect(grey.body, endsWith(s.grijsNa));

    final evening = buildEveningMessage(
        sunnyPlan(date: DateTime.utc(2027, 4, 11)),
        DateTime.utc(2027, 4, 10, 19))!;
    expect(evening.body, contains('Zítra slunečno'));
    expect(evening.title, startsWith('Pračka: nastavte časovač na '));
    expect(evening.title.indexOf('hodin'), lessThan(40));
  });

  test('app shortcut labels fit', () {
    expect(s.snelMorgenKort.length, lessThanOrEqualTo(10));
    expect(s.snelDelenKort.length, lessThanOrEqualTo(10));
    expect(s.snelMorgenLang.length, lessThanOrEqualTo(25));
    expect(s.snelDelenLang.length, lessThanOrEqualTo(25));
  });
}
