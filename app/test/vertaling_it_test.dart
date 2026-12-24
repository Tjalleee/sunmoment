// The Italian translation (lib/l10n/strings_it.dart): complete, with its
// placeholders, plurals, number formats and short notifications.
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

const lang = AppLanguage.it;

List<WeatherStep> day(double Function(int h) ghiAt, DateTime date) => [
      for (var h = 4; h < 22; h++)
        WeatherStep(
          startUtc: date.add(Duration(hours: h)),
          duration: const Duration(hours: 1),
          ghi: ghiAt(h),
          dni: ghiAt(h) * 1.1,
          dhi: ghiAt(h) * 0.25,
          temperatureC: 15,
          windMs: 2,
        ),
    ];

DayPlan sunnyPlan(DateTime date,
    {List<Appliance> appliances = const [
      Appliance.washer,
      Appliance.dishwasher
    ]}) {
  final steps = day((h) => h >= 7 && h <= 17 ? 700.0 : 0.0, date);
  final system = PvSystem(
      planes: const [RoofPlane(azimuthDeg: 180, tiltDeg: 35, kwp: 4.3)]);
  return buildDayPlan(
    steps: steps,
    acKw: acPowerSeries(system, steps, 52.1, 5.1),
    appliances: appliances,
    someoneHome: false,
  );
}

/// Every member, called with representative arguments.
List<String> everything(Strings s) => [
      s.zonnig, s.wisselend, s.weinigZon, s.vandaag, s.morgen,
      s.besteMoment, s.deelKnop, s.deelOnderwerp, s.deelVoet,
      s.deelKop(sunny: true, window: '11:00–15:00', isToday: true),
      s.deelKop(sunny: false, window: '11:00–15:00', isToday: false),
      s.deelRegel('Lavatrice', null, '14:00'),
      s.deelRegel('Lavatrice', '10:00', '14:00'),
      s.geenGoedMoment(isToday: true), s.geenGoedMoment(isToday: false),
      s.geenVerwachting, s.bewaarDeWas,
      for (var d = 1; d <= 7; d++) ...[
        s.weekdagKort(d), s.weekdagLang(d), s.widgetBewaarVoor(d),
        s.weekTitel(d),
        s.bewaarVoor(
            weekday: d, isTomorrow: d == 1, venster: '11:00–13:00',
            onzeker: d.isEven),
      ],
      s.komendeDagen, s.besteLabel, s.weekOnzeker,
      s.besteKans('11:00–13:00', isToday: true),
      s.besteKans('11:00–13:00', isToday: false),
      s.widgetBesteKans('11:00–13:00'), s.kanaalWeek, s.kanaalWeekUitleg,
      s.weekTekst('11:00–13:00'), s.weerdata, s.opnieuw,
      s.brandveilig, s.teZonnig, s.klopte, s.teSomber,
      s.bedanktKalibratie, s.batterijNotitie, s.stekkerbatterijNotitie,
      s.capaciteitNotitie,
      s.verouderdeData('09:10'), s.verouderdeVerwachting('09:10'),
      s.taalEnWeergave, s.teVeelVoorEenRichting(40), s.taalMeertalig,
      s.waarPanelen, s.panelenOpDak, s.panelenDakStekker,
      s.dakStekkerKort(12, 2, 'Sud'), s.dakEnkel, s.stekkerDeel, s.deel(2),
      s.geenAutoBoiler, s.omvormerVraag, s.omvormerUitleg,
      s.grpApp, s.timerBereikHint, s.checkGeplandUit,
      s.checkGeplandTijdzone, s.checkAchtergrondOud('ieri alle 06:00'),
      s.actieTimerGezet(s.wasmachine), s.alleenStekker, s.stekkerStand,
      s.dakRechtop,
      s.heroStraks('Lavatrice', '13:00'), s.heroAllesAan,
      s.statusStraks, s.statusVoorbij, s.boilerKlok('11:00', '15:00'),
      s.boilerKlokNu('11:00', '15:00', clockChanged: true),
      s.boilerKlokNu('11:00', '15:00', clockChanged: false),
      s.boilerKlokIngesteld, s.boilerKlokSeizoen,
      for (final t in [true, false]) ...[
        s.boilerKlokGenoeg(today: t), s.boilerKlokDeels(today: t),
        s.boilerKlokWeinig(today: t), s.planVoor(isToday: t),
        s.widgetWeinigZon(isToday: t), s.pakDag(2, isToday: t),
        s.pakDag(5, isToday: t), s.dakVerwacht('12', isToday: t),
        s.pastNietInZon('Asciugatrice', isToday: t), s.panelenNaar(t),
        s.thuisAntwoord(t), s.checkToestemming(t), s.checkBatterij(t),
        s.checkKanaal(t, s.kanaalDag), s.checkGepland(t),
        s.voorstelPerWeek('Lavatrice 3×', geleerd: t),
        s.leerFactor(12, 9, lager: t),
        s.maandBeurten(14, 9, samen: t), s.zonweekDagen(4, 2, samen: t),
        s.infoStekker(800, general: t),
        for (final b in [true, false]) s.autoBoilerTitel(car: t, boiler: b),
        for (final x in [true, false])
          s.ochtendTitel(sunny: x, window: '11:00–15:00'),
        for (final x in [true, false])
          s.avondTitel(sunny: x, window: '11:00–15:00'),
      ],
      s.stapVan(1, 4), s.besparingKop('10–70 €'), s.besparingModelKort,
      s.besparingModelExtra, s.besparingAlgemeenKort('0,15–0,25 €'),
      s.besparingAlgemeenExtra, s.wattPerPaneelKort,
      s.codeGekopieerd, s.meldingenVolledig,
      s.avondmeldingAan('20:00'), s.gisterenOm('14:00'), s.wasmachine,
      s.vaatwasser, s.wasdroger,
      s.eindtijd('14:00'), s.startOm('11:00'), s.momentVoorbij, s.zetNuAan,
      s.geenApparaten, s.drogerNaThuiskomst, s.alleenAlsThuis,
      s.timerVanaf('23:00', morgen: true),
      s.timerVanaf('23:00', morgen: false), s.timerMorgenochtend,
      s.urenKort(24), s.welkomTitel, s.welkomUitleg,
      for (final c in Country.values) ...[
        s.besparingFeit(c),
        s.countryName(c),
        s.weetjesTitel(c),
        for (final (a, b) in s.weetjes(c)) ...[a, b],
      ],
      for (final cc in ['IT', 'ES', 'GR', 'SE', 'JP'])
        s.besparingFeit(Country.world, cc: cc, legacyNetting: true),
      s.besparingZonderBedrag, s.besparingOudeRegeling('scambio sul posto'),
      s.oudeRegelingVraag('scambio sul posto'), s.oudeRegelingUitleg,
      s.besparingModel, s.besparingAlgemeen('0,15–0,25 €', '10–70 €'),
      for (final c in Currency.values) s.money(c, '10⁠–⁠45'),
      s.moneyIso('SEK', '0,80'), s.moneyEstimate('JPY', 30, digits: 2),
      s.land, s.plaats, s.stap1Titel, s.stap1Uitleg,
      s.weerdataKort, s.opbrengstLink, s.ritmeVraag,
      for (final r in NudgeRhythm.values) s.ritme(r),
      s.ritmeUitleg, s.meldingSub, s.startRond('11:00'), s.thuiskomVraag, s.thuiskomWisselt,
      s.thuiskomUitleg, s.proefVoorbijTitel, s.koopKnop(null),
      s.koopKnop('4,99 €'), s.herstelKnop, s.gekocht, s.koopMislukt,
      s.koopWacht, s.winkelWeg, s.geenAankoop, s.huisTitel, s.huisUitleg,
      s.huisStart, s.huisCodeUitleg, s.huisCodeDelen, s.huisHebCode,
      s.huisCodeVeld, s.huisCodeFout, s.huisPlakken, s.huisKoppelen,
      s.huisWelGekoppeld, s.huisLaatst('09:10'), s.huisOntkoppelen,
      s.huisOntkoppelenVraag, s.huisNietGekoppeld, s.huisBerichtOnderwerp,
      s.huisBericht('SM1-ABC'), s.zonweekSamen(5), s.widgetProefVoorbij,
      s.volledigTitel, s.eenmalig, s.geenPlaatsGevonden,
      s.schattingBewolking, s.aantalPanelen, s.veld('Nome', 'X'), s.wp(430),
      s.richting, ...s.compass, ...s.compassLong, s.tweedeKant,
      s.meerDakvlakken, s.meerDakvlakkenUitleg, s.dakvlak(2),
      s.dakvlakToevoegen, s.dakvlakWeghalen,
      s.weergave, s.themaSysteem, s.themaLicht, s.themaDonker,
      s.verdelingVraag, s.verdeling('Est', 8, 'Ovest', 1), s.soortDak,
      s.dakSchuin, s.dakPlat, s.dakSteil, s.jaarOpbrengst,
      s.jaarOpbrengstKort, s.jaarOpbrengstFout, s.batterijVraag,
      s.batterijNee, s.batterijThuis, s.batterijStekker,
      s.batterijStekkerUitleg, s.stap3Titel, s.timerVraag,
      s.timerVraagVaatwasser, s.zelfdeTimerVaatwasser, s.timerVraagDroger,
      s.zelfdeTimerDroger, s.eigenApparaatToevoegen,
      s.eigenApparaatAanpassen, s.eigenVoorbeelden, s.eigenNaam,
      s.eigenNaamHint, s.eigenVermogen, s.eigenDuur, s.eigenPiekVraag,
      s.eigenPiekGelijk, s.eigenPiekBegin, s.eigenTimerVraag,
      s.eigenWegVraag, s.eigenNietVoor, s.weghalen, s.wijzigingenBewaren,
      s.weggooien, s.voorbeeldEbike,
      s.voorbeeldOntvochtiger, s.watt(500), s.duurKort(45),
      s.duurKort(120), s.eigenSamenvatting(2000, 90), s.timerKlaarOver,
      s.timerStartOver, s.timerEindtijd, s.timerGeen, s.timerBereik,
      s.thuisVraag, s.infoStekkerTitel, s.infoBatterijTitel, s.infoBatterij,
      s.infoThuisTitel, s.infoThuis, s.autoAdvies('11:00', '15:00', 16, '12'),
      s.autoNiet, s.autoVoorbij, s.boilerVoet, s.autoVraag,
      s.autoGeen, s.auto1Fase, s.auto3Fasen, s.ampVraag, s.boilerVraag,
      s.boilerGeen, s.boilerElektrisch, s.boilerWarmtepomp, s.ja, s.nee,
      s.meldingKnop, s.zonderMelding, s.verder, s.terug, s.klaar,
      s.instellingen, s.meldingen, s.ochtendmelding, s.tijdOchtendmelding,
      s.tijdAvondmelding, s.tijdAvondmeldingUitleg, s.avondmelding,
      s.privacyBronnen, s.privacyTekst, s.privacyVerklaring, s.ossLicenties,
      s.weerdataLicentie, s.meldingenGeweigerd, s.klaarRond('17:30'),
      s.gedaan, s.mijlpaal(10), s.zonweek(0),
      s.zonweek(3),
      s.huisVol,
      for (var m = 1; m <= 12; m++) ...[
        s.maandNaam(m), s.maandTitel(m),
        s.datumKort(DateTime(2026, m, 1)),
        s.datumMetDag(DateTime(2026, m, 9)),
        s.zonTerugSinds(DateTime(2026, m, 1)),
      ],
      s.maandKwh(31), s.kaartSluiten, s.pauze3Dagen,
      s.pauzeWeek, s.pauze2Weken, s.pauzeDatum, s.pauzeTot('dom 9 nov'),
      s.pauzeKort('9 nov'), s.pauzeVandaag('dom 9 nov'),
      s.pauzeCheck('dom 9 nov'), s.pauzeWeerAan, s.snelMorgenKort,
      s.snelMorgenLang, s.snelDelenKort, s.snelDelenLang,
      s.zonTerugMaanden(2), s.perWeekKop, s.perWeekGeleerd, s.kloptGisteren,
      s.weetJePrecies, s.nietPerWeek, s.zetTimerOp('6,5\u00A0ore'),
      s.klaarRondZin('14:00'), s.startZelfRond('11:00'), s.timersMorgen(1),
      s.timersMorgen(2, vanaf: '07:30'), s.kiesEerstTimer,
      s.voorstelLabel('Lavatrice'), s.opbrengstLeert,
      s.leerFactorGoed(9), s.grijsNa, s.voorstelAanpassen, s.hoeVaakPerWeek,
      s.geenVoorstel, s.heroTimerNu('Lavatrice'), s.heroAanNu('Lavatrice'),
      s.statusTimerNu, s.statusAanNu, s.timerGezet, s.timerGezetRond('11:00'),
      s.markeerTimerGezet('Lavatrice'), s.isTimerGezet('Lavatrice'), s.koopGratis, s.koopOok, ...s.koopPunten,
      s.actieAangezet('Lavatrice'),
      s.meldingGenoteerd('Lavatrice'), s.aangezetOm('11:05'),
      s.markeerAangezet('Lavatrice'), s.isAangezet('Lavatrice'),
      s.opbrengstFout, s.andereTijdzone('Roma'), s.zonweekBespaard('12 €'),
      s.zonweekBespaardVanaf('12 €', 2027), s.waakhond, s.waakhondUnknown,
      s.waakhondHealthy(98), s.waakhondSlightlyLow(85), s.waakhondCheck(60),
      s.voerOpbrengstIn, s.opbrengstVraag, s.opbrengstVeld,
      s.waakhondUitlegTitel, s.waakhondUitleg, s.begrepen, s.opslaan, s.annuleren,
      s.opbrengstBedankt,
      for (final k in ExplanationKind.values) ...[
        s.uitleg(k, 5, isToday: true),
        s.uitleg(k, 5, isToday: false),
      ],
      s.tikVoorPlan, s.avondKlaarOver('Lavatrice', '14\u00A0ore', '11:00'),
      s.avondStartOver('Lavatrice', '14\u00A0ore', '11:00'),
      s.avondEindtijd('Lavatrice', '14:00'), s.avondTeVer('Lavatrice'),
      s.avondVanaf('Lavatrice', '22:00'), s.avondStartOm('Lavatrice', '11:00'),
      s.widgetOud, s.widgetBijgewerkt('09:10'), s.widgetPinTitel,
      s.widgetPinUitleg, s.widgetPinKnop, s.nietNu, s.feedbackTitel,
      s.feedbackUitleg, s.feedbackNaar('a@b.c'),
      for (final k in FeedbackKind.values) s.feedbackSoort(k),
      s.feedbackBericht, s.feedbackTechInfo, s.feedbackTechUitleg,
      s.feedbackVersturen, s.feedbackKopieer, s.feedbackGekopieerd,
      s.feedbackGeenApp, s.techInfoKop, s.beoordeel, s.checkTitel,
      s.checkAchtergrond(null), s.checkAchtergrond('09:10'),
      s.openAppInstellingen, s.hulpMelding, s.hulpIntro,
      s.hulpAlleTelefoons, ...s.hulpAlleStappen, ...s.hulpSamsung,
      ...s.hulpXiaomi, ...s.hulpOnePlus, s.hulpSlot, s.grpPlaats, s.grpDak,
      s.grpApparaten, s.grpHulp, s.gekochtKort, s.gratisHierKort,
      s.gratisHier, s.geenApparatenKort, s.dakKort(12, 'Sud'),
      s.meldingenKort(null, null), s.meldingenKort('07:00', '20:00'), s.nuLabel,
      for (final v in DayVerdict.values) s.dagKort(v), s.programmaDuurVraag, s.timerStapVraag,
      s.halveUren(30), s.halveUren(90), s.halveUren(120), s.proefBijnaOm(0), s.ongedaanMaken,
      s.apparatenKiezen, s.kiesMinstensEen, s.apparaatWeg, s.naamNodig,
      s.widgetHandmatig, s.avondVroegst('16:00'), s.huisNietBijgewerkt,
      s.huisNuBijwerken,
      for (final n in [0, 1, 2, 5, 21]) ...[
        s.panelenAantal(n), s.proefNog(n), s.proefBijnaOm(n),
        s.huisGekoppeld(n), s.opbrengstNogDagen(n),
        s.timersMorgen(n), s.uren(Duration(hours: n)),
        s.uren(Duration(minutes: n * 60 + 30)),
      ],
      s.decimal(3.45), s.decimal(2.25, digits: 2),
    ];

void main() {
  late Strings s;
  setUp(() {
    useLanguage(lang);
    s = S;
  });
  tearDown(() => useLanguage(AppLanguage.nl));

  test('the class is the Italian one, not English', () {
    expect(Strings.of(lang).runtimeType.toString(), 'StringsIt');
  });

  test('every member gives text', () {
    for (final t in everything(s)) {
      expect(t.trim(), isNotEmpty);
      expect(t, isNot(matches(RegExp(r'\bnull\b'))));
      expect(t, isNot(contains(r'$')));
    }
  });

  test('no English left', () {
    final en = Strings.of(AppLanguage.en);
    final mine = everything(s);
    final theirs = everything(en);
    expect(mine.length, theirs.length);
    var same = 0;
    for (var i = 0; i < mine.length; i++) {
      if (mine[i] == theirs[i] && mine[i].length > 12) same++;
    }
    // Only names (SunMoment, PVGIS…) may stay as in English.
    expect(same, lessThan(5));
    for (final t in [
      s.welkomUitleg, s.privacyTekst, s.waakhondUitleg, s.infoThuis, s.huisUitleg, s.thuiskomVraag,
    ]) {
      expect(t, isNot(contains(' the ')));
      expect(t, isNot(contains(' your ')));
    }
  });

  test('placeholders arrive in the text', () {
    expect(s.deelRegel('Lavatrice', '10:00', '14:00'),
        allOf(contains('Lavatrice'), contains('10:00'), contains('14:00')));
    expect(s.avondKlaarOver('Lavatrice', '14\u00A0ore', '11:00'),
        allOf(startsWith('Lavatrice: '), contains('14\u00A0ore'),
            contains('11:00')));
    expect(s.autoAdvies('11:00', '15:00', 16, '12'),
        allOf(contains('16 A'), contains('11:00'), contains('15:00'),
            contains('12 kWh')));
    expect(s.boilerKlok('11:00', '15:00'),
        allOf(contains('11:00'), contains('15:00')));
    expect(s.huisBericht('SM1-ABC'), endsWith('SM1-ABC'));
    expect(s.checkKanaal(false, 'Notifica del mattino'),
        contains('«Notifica del mattino»'));
    expect(s.oudeRegelingVraag('scambio sul posto'),
        contains('scambio sul posto'));
    expect(s.leerFactor(12, 9, lager: true), allOf(contains('12'),
        contains('9 giorni')));
    expect(s.checkGeplandUit, contains('Impostazioni → Notifiche'));
  });

  test('numbers, money, dates and hours the Italian way', () {
    expect(s.decimal(3.45), '3,5');
    expect(s.decimal(2.25, digits: 2), '2,25');
    expect(s.uren(const Duration(hours: 1)), '1\u00A0ora');
    expect(s.uren(const Duration(minutes: 90)), '1,5\u00A0ore');
    expect(s.uren(const Duration(minutes: 390)), '6,5\u00A0ore');
    expect(s.watt(2000), '2.000 W');
    expect(s.watt(800), '800 W');
    expect(s.money(Currency.eur, '10'), '10 €');
    expect(s.money(Currency.chf, '10'), 'CHF 10');
    expect(s.datumKort(DateTime(2026, 11, 9)), '9 nov');
    expect(s.datumMetDag(DateTime(2026, 11, 8)), 'dom 8 nov');
    expect(s.zonTerugSinds(DateTime(2026, 10, 1)), contains('dal 1º ottobre'));
    // P065-0: the article is elided before 8 (otto) and 11 (undici).
    expect(s.regelVanaf(s.datumMetJaar(DateTime(2026, 10, 8))),
        'Vale dall’8 ott 2026');
    expect(s.regelVanaf(s.datumMetJaar(DateTime(2027, 1, 11))),
        'Vale dall’11 gen 2027');
    expect(s.regelVanaf(s.datumMetJaar(DateTime(2027, 1, 18))),
        'Vale dal 18 gen 2027');
    expect(s.regelNagekeken(s.datumMetJaar(DateTime(2026, 10, 8))),
        'Controllato l’8 ott 2026');
    expect(s.regelTotEnMet(s.datumKort(DateTime(2026, 12, 11))),
        'Vale fino all’11 dic compreso');
    expect(s.salderingStraks(DateTime(2027, 1, 8)), startsWith('Dall’8 gen '));
    expect(s.zonTerugSinds(DateTime(2026, 10, 11)),
        contains('sole dall’11 ottobre.'));
    expect(s.maandTitel(10), 'Ottobre con il tuo sole');
    expect(s.weekdagLang(3), 'mercoledì');
    // An Italian household still on scambio sul posto gets that text.
    expect(s.besparingFeit(Country.world, cc: 'IT', legacyNetting: true),
        contains('scambio sul posto'));
  });

  test('plurals for 1, 2, 5 and 21', () {
    expect(s.panelenAantal(1), '1 pannello');
    for (final n in [2, 5, 21]) {
      expect(s.panelenAantal(n), '$n pannelli');
      expect(s.proefNog(n), endsWith('$n giorni'));
      expect(s.huisGekoppeld(n), 'Collegato a $n altri telefoni');
      expect(s.maandBeurten(3, n, samen: false), endsWith('in $n giorni'));
      expect(s.opbrengstNogDagen(n), contains('$n giorni'));
      expect(s.uren(Duration(hours: n)), '$n\u00A0ore');
    }
    expect(s.proefNog(1), endsWith('1 giorno'));
    expect(s.huisGekoppeld(1), 'Collegato a 1 altro telefono');
    expect(s.maandBeurten(3, 1, samen: true), 'Insieme: 3 cicli con il tuo sole, in 1 giorno');
    expect(s.opbrengstNogDagen(1), contains('1 giorno '));
  });

  group('notifications', () {
    test('morning: value first, within 80 characters, with the grey end', () {
      final date = DateTime.utc(2027, 6, 14);
      for (final a in [Appliance.washer, Appliance.dishwasher]) {
        final plan = sunnyPlan(date, appliances: [a]);
        final msg =
            buildMorningMessage(plan, DateTime.utc(2027, 6, 14, 5),
                greyAfter: true)!;
        expect(msg.title, startsWith('${s.applianceName(plan.runs.first.appliance.id)}: '));
        expect(msg.body.endsWith(s.grijsNa), isTrue);
        expect(msg.body.length, lessThanOrEqualTo(80), reason: msg.body);
      }
    });

    test('evening: name and value first', () {
      final plan = sunnyPlan(DateTime.utc(2027, 4, 11));
      final msg = buildEveningMessage(plan, DateTime.utc(2027, 4, 10, 19))!;
      expect(msg.title, startsWith('Lavatrice: imposta il timer su '));
      expect(msg.title.indexOf('\u00A0ore'), lessThan(40));
      expect(msg.title, contains('stasera'));
      expect(msg.body.endsWith(s.tikVoorPlan), plan.runs.length > 1);
    });

    test('week message and shortcuts fit', () {
      for (var wd = 1; wd <= 7; wd++) {
        expect(s.weekTitel(wd).length, lessThanOrEqualTo(80));
      }
      expect(s.weekTekst('11:00–13:00').length, lessThanOrEqualTo(80));
      for (final x in [s.snelMorgenKort, s.snelDelenKort]) {
        expect(x.length, lessThanOrEqualTo(10));
      }
      for (final x in [s.snelMorgenLang, s.snelDelenLang]) {
        expect(x.length, lessThanOrEqualTo(25));
      }
    });
  });
}
