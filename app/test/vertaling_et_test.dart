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
import 'package:sunmoment/l10n/strings_en.dart';
import 'package:sunmoment/l10n/strings_et.dart';

// The Estonian translation: every member callable, placeholders kept,
// notifications short, no English left, plurals right.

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

List<String> _all(Strings s) => [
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

    s.deelKop(sunny: true, window: '10:00–15:00', isToday: true),
    s.deelKop(sunny: false, window: '10:00–15:00', isToday: false),
    s.deelRegel('Pesu', null, '14:35'),
    s.deelRegel('Pesu', '11:05', '14:35'),
    s.geenGoedMoment(isToday: true),
    s.geenGoedMoment(isToday: false),
    for (var d = 1; d <= 7; d++) ...[
      s.weekdagKort(d),
      s.weekdagLang(d),
      s.bewaarVoor(weekday: d, isTomorrow: false, venster: '11:00–13:00', onzeker: true),
      s.widgetBewaarVoor(d),
      s.weekTitel(d),
    ],
    s.bewaarVoor(weekday: 3, isTomorrow: true, venster: '11:00–13:00', onzeker: false),
    s.besteKans('11:00–13:00', isToday: true),
    s.besteKans('11:00–13:00', isToday: false),
    s.widgetBesteKans('11:00–13:00'),
    s.weekTekst('11:00–13:00'),
    s.verouderdeData('08:15'),
    s.verouderdeVerwachting('08:15'),
    s.teVeelVoorEenRichting(30),
    s.dakStekkerKort(12, 2, s.compassLong[4]),
    s.deel(2),
    s.panelenAantal(1),
    s.panelenAantal(21),
    s.checkAchtergrondOud('07:40'),
    s.actieTimerGezet(s.wasmachine),
    s.heroStraks(s.vaatwasser, '13:05'),
    s.boilerKlok('11:00', '15:00'),
    s.boilerKlokNu('11:00', '15:00', clockChanged: true),
    s.boilerKlokNu('11:00', '15:00', clockChanged: false),
    for (final t in [true, false]) ...[
      s.boilerKlokGenoeg(today: t),
      s.boilerKlokDeels(today: t),
      s.boilerKlokWeinig(today: t),
      s.dakVerwacht('12,3', isToday: t),
      s.planVoor(isToday: t),
      s.pakDag(2, isToday: t),
      s.pakDag(5, isToday: t),
      s.widgetWeinigZon(isToday: t),
      s.pastNietInZon(s.vaatwasser, isToday: t),
      s.thuisAntwoord(t),
      s.panelenNaar(t),
      s.checkToestemming(t),
      s.checkBatterij(t),
      s.checkKanaal(t, s.kanaalDag),
      s.checkGepland(t),
      s.ochtendTitel(sunny: t, window: '10:00–15:00'),
      s.avondTitel(sunny: t, window: '10:00–15:00'),
      s.autoBoilerTitel(car: t, boiler: !t),
      s.autoBoilerTitel(car: t, boiler: t),
      s.leerFactor(12, 7, lager: t),
      s.maandBeurten(14, 9, samen: t),
      s.zonweekDagen(4, 2, samen: t),
      s.infoStekker(800, general: t),
    ],
    s.stapVan(1, 4),
    s.besparingKop(s.money(Currency.eur, '10–70')),
    s.besparingAlgemeenKort(s.money(Currency.eur, '0,15–0,25')),
    s.avondmeldingAan('19:30'),
    s.gisterenOm('18:20'),
    s.eindtijd('14:00'),
    s.startOm('11:00'),
    s.timerVanaf('22:30', morgen: true),
    s.timerVanaf('22:30', morgen: false),
    s.urenKort(24),
    s.decimal(3.45),
    s.besparingOudeRegeling('Scambio sul posto'),
    s.oudeRegelingVraag('Scambio sul posto'),
    s.besparingAlgemeen(s.money(Currency.eur, '0,15'), s.money(Currency.eur, '10–45')),
    for (final c in Currency.values) s.money(c, '10–45'),
    s.moneyIso('SEK', '0,80'),
    s.moneyEstimate('EUR', 1234.5, digits: 2),
    for (final c in Country.values) ...[
      s.countryName(c),
      s.weetjesTitel(c),
      s.besparingFeit(c),
      for (final (a, b) in s.weetjes(c)) ...[a, b],
    ],
    for (final r in NudgeRhythm.values) s.ritme(r),
    s.startRond('11:05'),
    for (final d in [0, 1, 2, 5, 21]) ...[
      s.proefNog(d),
      s.huisGekoppeld(d),
      s.zonweekSamen(d),
      s.verdeling('Itä', d, 'Länsi', d),
      s.zonweek(d),
      s.mijlpaal(d),
      s.opbrengstNogDagen(d),
      s.timersMorgen(d),
      s.timersMorgen(d, vanaf: '07:00'),
      s.proefBijnaOm(d),
      s.zonTerugMaanden(d),
      s.leerFactorGoed(d),
      s.maandKwh(d),
      s.dakKort(d, s.compassLong[4]),
      s.panelenAantal(d),
    ],
    s.huisLaatst('eilen'),
    s.huisBericht('ABCD-EFGH'),
    s.watt(800),
    s.watt(2000),
    s.duurKort(45),
    s.duurKort(60),
    s.duurKort(135),
    s.eigenSamenvatting(2000, 135),
    s.klaarRond('17:30'),
    for (var m = 1; m <= 12; m++) ...[
      s.maandNaam(m),
      s.maandTitel(m),
      s.datumKort(DateTime(2026, m, 9)),
      s.datumMetDag(DateTime(2026, m, 9)),
      s.zonTerugSinds(DateTime(2026, m, 3)),
    ],
    s.pauzeTot('su 9.11.'),
    s.pauzeKort('9.11.'),
    s.pauzeVandaag('su 9.11.'),
    s.pauzeCheck('su 9.11.'),
    s.zetTimerOp(s.uren(const Duration(hours: 5))),
    s.klaarRondZin('14:35'),
    s.startZelfRond('11:05'),
    s.voorstelLabel(s.wasmachine),
    s.voorstelPerWeek('${s.wasmachine} 3×', geleerd: true),
    s.voorstelPerWeek('${s.wasmachine} 3×', geleerd: false),
    s.heroTimerNu(s.wasmachine),
    s.heroAanNu(s.vaatwasser),
    s.timerGezetRond('11:05'),
    s.markeerTimerGezet(s.wasmachine),
    s.isTimerGezet(s.wasmachine),
    s.actieAangezet(s.wasmachine),
    s.meldingGenoteerd(s.wasmachine),
    s.aangezetOm('10:10'),
    s.markeerAangezet(s.wasmachine),
    s.isAangezet(s.wasmachine),
    s.andereTijdzone('Helsinki'),
    s.zonweekBespaard(s.money(Currency.eur, '12')),
    s.zonweekBespaardVanaf(s.money(Currency.eur, '12'), 2027),
    s.waakhondHealthy(98),
    s.waakhondSlightlyLow(85),
    s.waakhondCheck(60),
    for (final k in ExplanationKind.values) ...[
      s.uitleg(k, 12, isToday: true),
      s.uitleg(k, 12, isToday: false),
    ],
    s.avondKlaarOver(s.wasmachine, s.uren(const Duration(minutes: 870)), '10:30'),
    s.avondStartOver(s.wasmachine, s.uren(const Duration(hours: 13)), '09:00'),
    s.avondEindtijd(s.wasmachine, '14:00'),
    s.avondTeVer(s.wasmachine),
    s.avondVanaf(s.wasmachine, '22:30'),
    s.avondStartOm(s.wasmachine, '11:00'),
    s.widgetBijgewerkt('09:40'),
    s.feedbackNaar('x@example.com'),
    for (final k in FeedbackKind.values) s.feedbackSoort(k),
    s.checkAchtergrond(null),
    s.checkAchtergrond('07:40'),
    s.meldingenKort(null, null),
    s.meldingenKort('07:30', '19:30'),
    s.meldingenKort('07:30', null),
    for (final v in DayVerdict.values) s.dagKort(v),
    for (final m in [15, 30, 60, 90, 150]) s.halveUren(m),
    s.avondVroegst('16:00'),
    s.autoAdvies('11:00', '15:00', 10, '12'),
    s.veld('Maa', 'Suomi'),
    s.wp(430),
    s.applianceName('eigen_x'),

    ];

void main() {
  tearDown(() => useLanguage(AppLanguage.nl));
  const s = StringsEt();
  const en = StringsEn();

  test('Strings.of gives this class', () {
    expect(Strings.of(AppLanguage.et), isA<StringsEt>());
  });

  test('every member is callable and not empty', () {
    final all = _all(s);
    for (final t in all) {
      expect(t.trim(), isNotEmpty);
      expect(t, isNot(contains('Instance of')));
      expect(t, isNot(contains(r'$')));
    }
    // Not a copy of the English texts.
    final english = _all(en);
    var same = 0;
    for (var i = 0; i < all.length; i++) {
      if (all[i] == english[i] && all[i].length > 12) same++;
    }
    expect(same, lessThan(40), reason: 'too many English texts left');
  });

  test('placeholders appear in the output', () {
    expect(s.heroStraks('Kone', '13:05'), allOf(contains('Kone'), contains('13:05')));
    expect(s.deelRegel('Kone', '11:05', '14:35'),
        allOf(contains('Kone'), contains('11:05'), contains('14:35')));
    expect(s.avondStartOver('Kone', s.uren(const Duration(hours: 13)), '09:00'),
        allOf(startsWith('Kone: '), contains('13'), contains('09:00')));
    expect(s.autoAdvies('11:00', '15:00', 10, '12'),
        allOf(contains('11:00'), contains('15:00'), contains('10'), contains('12')));
    expect(s.huisBericht('ABCD-EFGH'), contains('ABCD-EFGH'));
    expect(s.waakhondCheck(60), contains('60'));
    expect(s.leerFactor(12, 7, lager: true), allOf(contains('12'), contains('7')));
    expect(s.feedbackNaar('x@example.com'), contains('x@example.com'));
    expect(s.besparingAlgemeen('GAP', 'PERYEAR'),
        allOf(contains('GAP'), contains('PERYEAR')));
    expect(s.oudeRegelingVraag('SCHEME'), contains('SCHEME'));
    expect(s.andereTijdzone('Tallinn'), contains('Tallinn'));
    expect(s.checkKanaal(true, 'KANAAL'), contains('KANAAL'));
    expect(s.pauzeTot('DATUM'), contains('DATUM'));
    expect(s.weekTekst('11:00–13:00'), contains('11:00–13:00'));
  });

  test('numbers in this language', () {
    expect(s.decimal(3.45), '3,5');
    expect(s.decimal(2.25, digits: 2), '2,25');
    expect(s.money(Currency.eur, '10'), '10\u00A0€');
    expect(s.watt(2000), '2\u00A0000\u00A0W');
  });

  test('notifications stay short and lead with name and value', () {
    useLanguage(AppLanguage.et);
    final morningUtc = DateTime.utc(2027, 6, 14, 6);
    final msg = buildMorningMessage(_sunnyPlan(DateTime.utc(2027, 6, 14)),
        morningUtc, greyAfter: true)!;
    expect(msg.title, startsWith('${S.wasmachine}: '));
    expect(msg.body.endsWith(S.grijsNa), isTrue);
    expect(msg.body.length, lessThanOrEqualTo(80), reason: msg.body);
    final evening = buildEveningMessage(_sunnyPlan(DateTime.utc(2027, 4, 11)),
        DateTime.utc(2027, 4, 10, 19))!;
    expect(evening.title, startsWith('${S.wasmachine}: '));
    expect(evening.title.indexOf(':'), lessThan(20));
    for (var wd = 1; wd <= 7; wd++) {
      expect(S.weekTitel(wd).length, lessThanOrEqualTo(80));
    }
    expect(S.weekTekst('11:00–13:00').length, lessThanOrEqualTo(80));
    for (final x in shortcutsFor(
        today: null,
        localToday: DateTime(2026, 10, 28),
        nowUtc: DateTime.utc(2026, 10, 28, 8),
        unlocked: true)) {
      expect(x.shortLabel.length, lessThanOrEqualTo(10), reason: x.shortLabel);
      expect(x.longLabel.length, lessThanOrEqualTo(25), reason: x.longLabel);
    }
  });

  test('Estonian words and plural forms', () {
    expect(s.zonnig, isNot(en.zonnig));
    expect(s.wasmachine, 'Pesumasin');
    expect(s.timerGezet, 'Taimer seatud');
    expect(s.gedaan, 'Käivitatud');
    expect(s.huisTitel, 'Pere');
    expect(s.panelenAantal(1), '1 paneel');
    expect(s.panelenAantal(2), '2 paneeli');
    expect(s.panelenAantal(5), '5 paneeli');
    expect(s.panelenAantal(21), '21 paneeli');
    expect(s.proefNog(1), endsWith('1 päev'));
    expect(s.proefNog(2), endsWith('2 päeva'));
    expect(s.proefNog(21), endsWith('21 päeva'));
    expect(s.uren(const Duration(hours: 1)), '1\u00A0tund');
    expect(s.uren(const Duration(hours: 2)), '2\u00A0tundi');
    expect(s.uren(const Duration(minutes: 390)), '6,5\u00A0tundi');
    // After "valmis" the hours take the genitive: "6,5 tunni pärast".
    expect(s.bewaarVoor(weekday: 5, isTomorrow: false, venster: 'x', onzeker: true),
        startsWith('Jäta pesu reedeks'));
    expect(s.zonTerugSinds(DateTime(2026, 10, 3)), contains('alates 3. oktoobrist'));
    expect(s.maandTitel(10), startsWith('Oktoober'));
    expect(s.datumMetDag(DateTime(2026, 11, 8)), 'P, 8. nov');
    expect(s.compass.toSet(), hasLength(8));
  });
}
