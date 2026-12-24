import 'package:flutter_test/flutter_test.dart';
import 'package:sunmoment/background/messages.dart';
import 'package:sunmoment/background/widget_sync.dart';
import 'package:sunmoment/core/day_plan.dart';
import 'package:sunmoment/core/explanation.dart';
import 'package:sunmoment/core/nudge_budget.dart';
import 'package:sunmoment/core/pv_model.dart';
import 'package:sunmoment/core/pv_system.dart';
import 'package:sunmoment/data/countries.dart';
import 'package:sunmoment/feedback/feedback_kind.dart';
import 'package:sunmoment/l10n/strings.dart';
import 'package:sunmoment/l10n/strings_ro.dart';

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

/// Every text of [s], with representative arguments.
List<String> _allTexts(Strings s) {
  final d = DateTime(2026, 11, 9);
  return [
      s.zonnig,
      s.wisselend,
      s.weinigZon,
      s.vandaag,
      s.morgen,
      s.besteMoment,
      s.deelKnop,
      s.deelOnderwerp,
      s.deelVoet,
      s.geenVerwachting,
      s.bewaarDeWas,
      s.komendeDagen,
      s.besteLabel,
      s.weekOnzeker,
      s.kanaalWeek,
      s.kanaalWeekUitleg,
      s.weerdata,
      s.opnieuw,
      s.brandveilig,
      s.teZonnig,
      s.klopte,
      s.teSomber,
      s.bedanktKalibratie,
      s.batterijNotitie,
      s.stekkerbatterijNotitie,
      s.capaciteitNotitie,
      s.taalEnWeergave,
      s.taalMeertalig,
      s.waarPanelen,
      s.panelenOpDak,
      s.panelenDakStekker,
      s.dakEnkel,
      s.stekkerDeel,
      s.geenAutoBoiler,
      s.omvormerVraag,
      s.omvormerUitleg,
      s.grpApp,
      s.timerBereikHint,
      s.checkGeplandUit,
      s.checkGeplandTijdzone,
      s.alleenStekker,
      s.stekkerStand,
      s.dakRechtop,
      s.heroAllesAan,
      s.statusStraks,
      s.statusVoorbij,
      s.boilerKlokIngesteld,
      s.boilerKlokSeizoen,
      s.besparingModelKort,
      s.besparingModelExtra,
      s.besparingAlgemeenExtra,
      s.wattPerPaneelKort,
      s.codeGekopieerd,
      s.meldingenVolledig,
      s.wasmachine,
      s.vaatwasser,
      s.wasdroger,
      s.momentVoorbij,
      s.zetNuAan,
      s.geenApparaten,
      s.drogerNaThuiskomst,
      s.alleenAlsThuis,
      s.timerMorgenochtend,
      s.welkomTitel,
      s.welkomUitleg,
      s.besparingZonderBedrag,
      s.oudeRegelingUitleg,
      s.besparingModel,
      s.land,
      s.plaats,
      s.stap1Titel,
      s.stap1Uitleg,
      s.weerdataKort,
      s.opbrengstLink,
      s.ritmeVraag,
      s.ritmeUitleg,
      s.meldingSub,
      s.thuiskomVraag,
      s.thuiskomWisselt,
      s.thuiskomUitleg,
      s.proefVoorbijTitel,
      s.herstelKnop,
      s.gekocht,
      s.koopMislukt,
      s.koopWacht,
      s.winkelWeg,
      s.geenAankoop,
      s.huisTitel,
      s.huisUitleg,
      s.huisStart,
      s.huisCodeUitleg,
      s.huisCodeDelen,
      s.huisHebCode,
      s.huisCodeVeld,
      s.huisCodeFout,
      s.huisPlakken,
      s.huisKoppelen,
      s.huisWelGekoppeld,
      s.huisOntkoppelen,
      s.huisOntkoppelenVraag,
      s.huisNietGekoppeld,
      s.huisBerichtOnderwerp,
      s.widgetProefVoorbij,
      s.volledigTitel,
      s.eenmalig,
      s.geenPlaatsGevonden,
      s.schattingBewolking,
      s.aantalPanelen,
      s.richting,
      s.tweedeKant,
      s.meerDakvlakken,
      s.meerDakvlakkenUitleg,
      s.dakvlakToevoegen,
      s.dakvlakWeghalen,
      s.weergave,
      s.themaSysteem,
      s.themaLicht,
      s.themaDonker,
      s.verdelingVraag,
      s.soortDak,
      s.dakSchuin,
      s.dakPlat,
      s.dakSteil,
      s.jaarOpbrengst,
      s.jaarOpbrengstKort,
      s.jaarOpbrengstFout,
      s.batterijVraag,
      s.batterijNee,
      s.batterijThuis,
      s.batterijStekker,
      s.batterijStekkerUitleg,
      s.stap3Titel,
      s.timerVraag,
      s.timerVraagVaatwasser,
      s.zelfdeTimerVaatwasser,
      s.timerVraagDroger,
      s.zelfdeTimerDroger,
      s.eigenApparaatToevoegen,
      s.eigenApparaatAanpassen,
      s.eigenVoorbeelden,
      s.eigenNaam,
      s.eigenNaamHint,
      s.eigenVermogen,
      s.eigenDuur,
      s.eigenPiekVraag,
      s.eigenPiekGelijk,
      s.eigenPiekBegin,
      s.eigenTimerVraag,
      s.eigenWegVraag,
      s.eigenNietVoor,
      s.weghalen,
      s.wijzigingenBewaren,
      s.weggooien,
      s.voorbeeldEbike,
      s.voorbeeldOntvochtiger,
      s.timerKlaarOver,
      s.timerStartOver,
      s.timerEindtijd,
      s.timerGeen,
      s.timerBereik,
      s.thuisVraag,
      s.infoStekkerTitel,
      s.infoBatterijTitel,
      s.infoBatterij,
      s.infoThuisTitel,
      s.infoThuis,
      s.autoNiet,
      s.autoVoorbij,
      s.boilerVoet,
      s.autoVraag,
      s.autoGeen,
      s.auto1Fase,
      s.auto3Fasen,
      s.ampVraag,
      s.boilerVraag,
      s.boilerGeen,
      s.boilerElektrisch,
      s.boilerWarmtepomp,
      s.ja,
      s.nee,
      s.meldingKnop,
      s.zonderMelding,
      s.verder,
      s.terug,
      s.klaar,
      s.instellingen,
      s.meldingen,
      s.ochtendmelding,
      s.tijdOchtendmelding,
      s.tijdAvondmelding,
      s.tijdAvondmeldingUitleg,
      s.avondmelding,
      s.privacyBronnen,
      s.privacyTekst,
      s.privacyVerklaring,
      s.ossLicenties,
      s.weerdataLicentie,
      s.meldingenGeweigerd,
      s.gedaan,
      s.huisVol,
      s.kaartSluiten,
      s.pauze3Dagen,
      s.pauzeWeek,
      s.pauze2Weken,
      s.pauzeDatum,
      s.pauzeWeerAan,
      s.snelMorgenKort,
      s.snelMorgenLang,
      s.snelDelenKort,
      s.snelDelenLang,
      s.perWeekKop,
      s.perWeekGeleerd,
      s.kloptGisteren,
      s.weetJePrecies,
      s.nietPerWeek,
      s.kiesEerstTimer,
      s.opbrengstLeert,
      s.grijsNa,
      s.voorstelAanpassen,
      s.hoeVaakPerWeek,
      s.geenVoorstel,
      s.statusTimerNu,
      s.statusAanNu,
      s.timerGezet,
      s.koopGratis,
      s.koopOok,
      s.opbrengstFout,
      s.waakhond,
      s.waakhondUnknown,
      s.voerOpbrengstIn,
      s.opbrengstVraag,
      s.opbrengstVeld,
      s.waakhondUitlegTitel,
      s.waakhondUitleg,
      s.begrepen,
      s.opslaan,
      s.annuleren,
      s.opbrengstBedankt,
      s.tikVoorPlan,
      s.widgetOud,
      s.widgetPinTitel,
      s.widgetPinUitleg,
      s.widgetPinKnop,
      s.nietNu,
      s.feedbackTitel,
      s.feedbackUitleg,
      s.feedbackBericht,
      s.feedbackTechInfo,
      s.feedbackTechUitleg,
      s.feedbackVersturen,
      s.feedbackKopieer,
      s.feedbackGekopieerd,
      s.feedbackGeenApp,
      s.techInfoKop,
      s.beoordeel,
      s.checkTitel,
      s.openAppInstellingen,
      s.hulpMelding,
      s.hulpIntro,
      s.hulpAlleTelefoons,
      s.hulpSlot,
      s.grpPlaats,
      s.grpDak,
      s.grpApparaten,
      s.grpHulp,
      s.gekochtKort,
      s.gratisHierKort,
      s.gratisHier,
      s.geenApparatenKort,
      s.nuLabel,
      s.programmaDuurVraag,
      s.timerStapVraag,
      s.ongedaanMaken,
      s.apparatenKiezen,
      s.kiesMinstensEen,
      s.apparaatWeg,
      s.naamNodig,
      s.widgetHandmatig,
      s.huisNietBijgewerkt,
      s.huisNuBijwerken,
      ...s.compass,
      ...s.compassLong,
      ...s.koopPunten,
      ...s.hulpAlleStappen,
      ...s.hulpSamsung,
      ...s.hulpXiaomi,
      ...s.hulpOnePlus,
      for (final sunny in [true, false])
        for (final isToday in [true, false])
          s.deelKop(sunny: sunny, window: '11:00–15:00', isToday: isToday),
      s.deelRegel('Naam', null, '14:30'),
      s.deelRegel('Naam', '10:15', '14:30'),
      for (final b in [true, false]) ...[
        s.geenGoedMoment(isToday: b),
        s.besteKans('11:00–15:00', isToday: b),
        s.boilerKlokNu('11:00', '15:00', clockChanged: b),
        s.boilerKlokGenoeg(today: b),
        s.boilerKlokDeels(today: b),
        s.boilerKlokWeinig(today: b),
        s.panelenNaar(b),
        s.timerVanaf('22:52', morgen: b),
        s.thuisAntwoord(b),
        s.infoStekker(800, general: b),
        s.maandBeurten(14, 9, samen: b),
        s.zonweekDagen(4, 2, samen: b),
        s.planVoor(isToday: b),
        s.leerFactor(12, 7, lager: b),
        s.pakDag(2, isToday: b),
        s.pakDag(3, isToday: b),
        s.pakDag(4, isToday: b),
        s.voorstelPerWeek('X 3×', geleerd: b),
        s.dakVerwacht('12,3', isToday: b),
        s.widgetWeinigZon(isToday: b),
        s.checkToestemming(b),
        s.checkBatterij(b),
        s.checkKanaal(b, 'Kanaal'),
        s.checkGepland(b),
        s.pastNietInZon('A, B', isToday: b),
        for (final kind in ExplanationKind.values) s.uitleg(kind, 7, isToday: b),
        s.ochtendTitel(sunny: b, window: '11:00–15:00'),
        s.avondTitel(sunny: b, window: '11:00–15:00'),
        s.autoBoilerTitel(car: b, boiler: true),
        s.autoBoilerTitel(car: b, boiler: false),
      ],
      for (final wd in [1, 2, 3, 4, 5, 6, 7]) ...[
        s.weekdagKort(wd),
        s.weekdagLang(wd),
        s.widgetBewaarVoor(wd),
        s.weekTitel(wd),
        s.bewaarVoor(
            weekday: wd, isTomorrow: false, venster: '11:00', onzeker: true),
        s.bewaarVoor(
            weekday: wd, isTomorrow: true, venster: '11:00', onzeker: false),
      ],
      s.widgetBesteKans('11:00–15:00'),
      s.weekTekst('11:00–13:00'),
      s.verouderdeData('08:15'),
      s.verouderdeVerwachting('08:15'),
      s.teVeelVoorEenRichting(40),
      s.dakStekkerKort(12, 2, 'Zuid'),
      s.deel(2),
      s.checkAchtergrondOud('08:15'),
      s.actieTimerGezet('Naam'),
      s.heroStraks('Naam', '13:00'),
      s.boilerKlok('11:00', '15:00'),
      s.stapVan(1, 4),
      s.besparingKop('10–70 €'),
      s.besparingAlgemeenKort('0,15 €'),
      s.avondmeldingAan('20:00'),
      s.gisterenOm('08:15'),
      s.eindtijd('14:00'),
      s.startOm('11:00'),
      s.urenKort(3),
      s.decimal(3.45),
      s.besparingOudeRegeling('Regeling'),
      s.oudeRegelingVraag('Regeling'),
      s.besparingAlgemeen('0,15 €', '10–70 €'),
      for (final c in Currency.values) s.money(c, '10⁠–⁠45'),
      s.moneyIso('SEK', '0,80'),
      s.moneyEstimate('EUR', 0.25, digits: 2),
      for (final c in Country.values) ...[
        s.countryName(c),
        s.besparingFeit(c),
        s.weetjesTitel(c),
        for (final (t, b) in s.weetjes(c)) ...[t, b],
      ],
      for (final r in NudgeRhythm.values) s.ritme(r),
      for (final k in FeedbackKind.values) s.feedbackSoort(k),
      for (final v in DayVerdict.values) s.dagKort(v),
      for (final id in ['wasmachine', 'vaatwasser', 'wasdroger']) ...[
        s.applianceName(id),
      ],
      s.startRond('10:00'),
      s.koopKnop(null),
      s.koopKnop('2,99 €'),
      s.huisLaatst('08:15'),
      s.huisBericht('SM1-CODE'),
      s.veld('Label', 'Waarde'),
      s.wp(430),
      s.dakvlak(2),
      s.verdeling('Oost', 8, 'West', 4),
      s.watt(2000),
      s.watt(800),
      s.duurKort(45),
      s.duurKort(60),
      s.duurKort(150),
      s.eigenSamenvatting(1500, 90),
      s.autoAdvies('11:00', '15:00', 16, '12'),
      s.klaarRond('17:30'),
      s.mijlpaal(1),
      s.mijlpaal(10),
      s.zonweek(0),
      s.zonweek(3),
      for (var m = 1; m <= 12; m++) ...[s.maandNaam(m), s.maandTitel(m)],
      s.maandKwh(31),
      s.datumKort(d),
      s.datumMetDag(d),
      s.pauzeTot('9 nov.'),
      s.pauzeKort('9 nov.'),
      s.pauzeVandaag('9 nov.'),
      s.pauzeCheck('9 nov.'),
      s.zonTerugSinds(d),
      s.zonTerugMaanden(3),
      s.zetTimerOp('6\u00A0h'),
      s.klaarRondZin('14:00'),
      s.startZelfRond('10:00'),
      s.timersMorgen(1),
      s.timersMorgen(2, vanaf: '07:00'),
      s.voorstelLabel('A, B'),
      s.leerFactorGoed(7),
      s.heroTimerNu('Naam'),
      s.heroAanNu('Naam'),
      s.timerGezetRond('10:00'),
      s.markeerTimerGezet('Naam'),
      s.isTimerGezet('Naam'),
      s.actieAangezet('Naam'),
      s.meldingGenoteerd('Naam'),
      s.aangezetOm('10:00'),
      s.markeerAangezet('Naam'),
      s.isAangezet('Naam'),
      s.andereTijdzone('Lisboa'),
      s.zonweekBespaard('12 €'),
      s.zonweekBespaardVanaf('12 €', 2027),
      s.waakhondHealthy(98),
      s.waakhondSlightlyLow(88),
      s.waakhondCheck(70),
      s.avondKlaarOver('Naam', '6\u00A0h', '14:30'),
      s.avondStartOver('Naam', '6\u00A0h', '14:30'),
      s.avondEindtijd('Naam', '14:30'),
      s.avondTeVer('Naam'),
      s.avondVanaf('Naam', '22:52'),
      s.avondStartOm('Naam', '14:30'),
      s.widgetBijgewerkt('08:15'),
      s.feedbackNaar('x@example.org'),
      s.checkAchtergrond(null),
      s.checkAchtergrond('08:15'),
      s.dakKort(12, 'Zuid'),
      s.meldingenKort(null, null),
      s.meldingenKort('07:00', '20:00'),
      s.meldingenKort('07:00', null),
      for (final m in [15, 30, 60, 90, 120]) s.halveUren(m),
      s.proefBijnaOm(0),
      s.proefBijnaOm(1),
      s.proefBijnaOm(3),
      s.avondVroegst('16:00'),
      s.huisGekoppeld(0),
      s.huisGekoppeld(1),
      s.huisGekoppeld(3),
  ];
}

void main() {
  const lang = AppLanguage.ro;
  final s = Strings.of(lang);
  final en = Strings.of(AppLanguage.en);
  tearDown(() => useLanguage(AppLanguage.nl));

  test('is a full translation, not English', () {
    expect(s, isA<StringsRo>());
    expect(s.runtimeType, isNot(en.runtimeType));
  });

  test('every text is callable and non-empty', () {
    final texts = _allTexts(s);
    expect(texts.length, greaterThan(500));
    for (final t in texts) {
      expect(t.trim(), isNotEmpty);
      expect(t, isNot(contains(r'$')), reason: t);
      expect(t, isNot(contains('null')), reason: t);
    }
  });

  test('placeholders reach the text', () {
    expect(s.deelRegel('Naam', '10:15', '14:30'), allOf(contains('Naam'), contains('10:15'), contains('14:30')));
    expect(s.heroStraks('Naam', '13:00'), allOf(contains('Naam'), contains('13:00')));
    expect(s.boilerKlok('11:00', '15:00'), allOf(contains('11:00'), contains('15:00')));
    expect(s.autoAdvies('11:00', '15:00', 16, '12'),
        allOf(contains('11:00'), contains('15:00'), contains('16'), contains('12')));
    expect(s.avondKlaarOver('Naam', '6\u00A0h', '14:30'),
        allOf(startsWith('Naam'), contains('6\u00A0h'), contains('14:30')));
    expect(s.avondVanaf('Naam', '22:52'), allOf(startsWith('Naam'), contains('22:52')));
    expect(s.huisBericht('SM1-CODE'), contains('SM1-CODE'));
    expect(s.feedbackNaar('x@example.org'), contains('x@example.org'));
    expect(s.besparingAlgemeen('GAP', 'YEAR'), allOf(contains('GAP'), contains('YEAR')));
    expect(s.infoStekker(800), contains('800'));
    expect(s.andereTijdzone('Lisboa'), contains('Lisboa'));
    expect(s.leerFactor(12, 7, lager: true), allOf(contains('12'), contains('7')));
    expect(s.checkGeplandUit, allOf(contains(s.instellingen), contains(s.meldingen)));
    expect(s.infoStekker(800), contains(s.omvormerVraag));
  });

  test('numbers use a decimal comma', () {
    expect(s.decimal(3.45), '3,5');
    expect(s.decimal(2.25, digits: 2), '2,25');
    expect(s.uren(const Duration(minutes: 90)), contains('1,5'));
    expect(s.moneyEstimate('EUR', 0.25, digits: 2), contains('0,25'));
  });

  test('notifications stay short, value first', () {
    useLanguage(lang);
    final morning = buildMorningMessage(
        _sunnyPlan(DateTime.utc(2027, 6, 14)), DateTime.utc(2027, 6, 14, 6),
        greyAfter: true)!;
    expect(morning.body.length, lessThanOrEqualTo(80), reason: morning.body);
    expect(morning.title, startsWith('${S.wasmachine}: '));
    expect(morning.body, endsWith(S.grijsNa));

    final plain = buildMorningMessage(
        _sunnyPlan(DateTime.utc(2027, 6, 14)), DateTime.utc(2027, 6, 14, 6))!;
    expect(plain.title, startsWith('${S.wasmachine}: '));

    final evening = buildEveningMessage(
        _sunnyPlan(DateTime.utc(2027, 4, 11)), DateTime.utc(2027, 4, 10, 19))!;
    expect(evening.title, startsWith('${S.wasmachine}: '));
    expect(evening.title.indexOf('\u00A0ore'), inInclusiveRange(0, 45),
        reason: evening.title);

    for (var wd = 1; wd <= 7; wd++) {
      expect(S.weekTitel(wd).length, lessThanOrEqualTo(80));
    }
    expect(S.weekTekst('11:00–13:00').length, lessThanOrEqualTo(80));

    final shortcuts = shortcutsFor(
        today: null,
        localToday: DateTime(2026, 10, 28),
        nowUtc: DateTime.utc(2026, 10, 28, 8),
        unlocked: true);
    for (final x in shortcuts) {
      expect(x.shortLabel.length, lessThanOrEqualTo(10), reason: x.shortLabel);
      expect(x.longLabel.length, lessThanOrEqualTo(25), reason: x.longLabel);
    }
  });

  test('no English left in distinctive texts', () {
    for (final pick in <String Function(Strings)>[
      (x) => x.zonnig,
      (x) => x.welkomUitleg,
      (x) => x.privacyTekst,
      (x) => x.waakhondUitleg,
      (x) => x.timerGezet,
      (x) => x.gedaan,
      (x) => x.huisTitel,
      (x) => x.wasmachine,
      (x) => x.timerKlaarOver,
      (x) => x.hulpAlleStappen.join(),
      (x) => x.weetjes(Country.gb).first.$2,
      (x) => x.weetjes(Country.world).last.$2,
      (x) => x.countryName(Country.de),
      (x) => x.maandNaam(10),
      (x) => x.uitleg(ExplanationKind.clearLowSun, 5, isToday: true),
    ]) {
      expect(pick(s), isNot(pick(en)));
    }
  });

  test('Romanian plurals for 1, 2, 5, 20 and 21', () {
    expect(s.panelenAantal(1), '1 panou');
    expect(s.panelenAantal(2), '2 panouri');
    expect(s.panelenAantal(5), '5 panouri');
    expect(s.panelenAantal(19), '19 panouri');
    expect(s.panelenAantal(20), '20 de panouri');
    expect(s.panelenAantal(21), '21 de panouri');
    expect(s.panelenAantal(101), '101 panouri');
    expect(s.panelenAantal(120), '120 de panouri');
    expect(s.uren(const Duration(hours: 1)), '1\u00A0oră');
    expect(s.uren(const Duration(hours: 2)), '2\u00A0ore');
    expect(s.uren(const Duration(hours: 5)), '5\u00A0ore');
    expect(s.uren(const Duration(hours: 21)), '21\u00A0de ore');
    expect(s.uren(const Duration(minutes: 390)), '6,5\u00A0ore');
    expect(s.proefNog(1), contains('mai e 1 zi'));
    expect(s.proefNog(2), contains('mai sunt 2 zile'));
    expect(s.proefNog(5), contains('mai sunt 5 zile'));
    expect(s.proefNog(21), contains('mai sunt 21 de zile'));
    expect(s.huisGekoppeld(1), contains('încă un telefon'));
    expect(s.huisGekoppeld(2), contains('2 telefoane'));
    expect(s.huisGekoppeld(21), contains('21 de telefoane'));
    expect(s.opbrengstNogDagen(1), contains('1 zi '));
    expect(s.opbrengstNogDagen(21), contains('21 de zile'));
    expect(s.maandBeurten(3, 1, samen: false), contains('1 zi'));
    expect(s.zonTerugMaanden(1), contains('1 lună'));
    expect(s.zonTerugMaanden(5), contains('5 luni'));
  });

  test('Romanian writes money, watts and dates its own way', () {
    expect(s.money(Currency.eur, '10'), '10 €');
    expect(s.watt(2000), '2.000 W');
    expect(s.datumKort(DateTime(2026, 11, 9)), '9 nov.');
    expect(s.datumMetDag(DateTime(2026, 11, 9)), 'lun. 9 nov.');
    expect(s.datumMetDag(DateTime(2026, 11, 12)), 'joi 12 nov.');
    expect(s.maandTitel(10), 'Octombrie cu energie solară');
    expect(s.mijlpaal(1), contains('prima'));
    expect(s.mijlpaal(10), contains('a 10-a'));
    expect(s.checkKanaal(true, 'X'), contains('„X”'));
    // Comma-below letters, never the cedilla forms.
    for (final t in _allTexts(s)) {
      expect(t, isNot(matches(RegExp('[şţŞŢ]'))), reason: t);
    }
  });

  test('Romanian morning notification', () {
    useLanguage(lang);
    final msg = buildMorningMessage(
        _sunnyPlan(DateTime.utc(2027, 4, 10)), DateTime.utc(2027, 4, 10, 5))!;
    expect(msg.title, startsWith('Mașină de spălat: '));
    expect(msg.title.toLowerCase(),
        contains(S.zetTimerOp('\u0001').split('\u0001').first.toLowerCase()));
  });
}
