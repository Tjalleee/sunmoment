import '../core/day_plan.dart';
import '../core/place_clock.dart' show clockTexts;
import '../core/nudge_budget.dart';
import '../core/explanation.dart';
import '../core/shift_share.dart' show kSchuifKwh;
import '../data/countries.dart';
import '../feedback/feedback_kind.dart';
import '../feedback/morning_why.dart' show DayNote;
import 'plural.dart';
import 'strings.dart';

/// Estonian plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.et, n, one: one, other: other);

/// Eesti. Informal "sina" (imperative singular), as Estonian consumer apps
/// do. Hours follow the case of the sentence: [uren] gives "6,5 tundi".
class StringsEt extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Päikest on ainult tundidel, mil rakendus midagi ei planeeri ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Tõenäoliselt ei tule ${isToday ? 'lähipäevadel' : 'pärast homset'} märgatavalt päikesepaistelisemat päeva.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Boiler: lase tal soojendada oma odavatel tundidel ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Boiler: lase tal soojendada kõige odavamatel tundidel ($window).";
  @override
  String get boilerZonderPanelen =>
      "Boiler: lase tal soojendada kõige odavamatel tundidel.";
  @override
  String get boilerVoetZonderPanelen =>
      "Ära sea boilerit alla 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Algus nihkus: teade kell $tijd tühistati.";
  @override
  String get pHerinneringMislukt =>
      "Meeldetuletust ei õnnestunud seada. Proovi uuesti.";
  @override
  String get pHeroAllesGeregeld =>
      "Tänaseks on kõik korras.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Tuleta mulle meelde homme kell $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Saad teate homme kell $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: su taimer ei ulatu veel nii kaugele. Sea see homme alates kella $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "See lõpuaeg on täna juba möödas. Vali hilisem aeg.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Skeemi $scheme puhul on võrku antud elekter umbes sama väärtusega kui ise kasutatud. Aeg loeb siis eelkõige päikese, mitte raha pärast. Päikeseajad jäävad alles.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Skeemi $scheme puhul saad võrku antud elektri eest kindla hinna, mis on kõrgem kui võrguelektri hind. Ise kasutamine ei säästa siis raha, kuni skeem lõpeb.";
  @override
  String get terugleverenLevertNiets =>
      "Siin ei saa sa võrku antud elektri eest midagi. Iga kWh, mille ise ära kasutad, säästab kogu elektri hinna.";
  @override
  String get terugleverenMinder =>
      "Siin saad võrku antud elektri eest vähem, kui võrguelekter maksab. Ise kasutamine tasub end seega ära.";
  @override
  String get terugkoopEigen =>
      "Siin on võrku antud elektri tasu sinu enda lepingus elektrimüüjaga. Sisesta see oma hindade juurde ($instellingen → $stroomEnPrijs) ja rakendus näitab, mida oma elektri kasutamine annab.";
  @override
  String get regelPiekNetbedrijf =>
      "Osa su võrgutasust sõltub sellest, kui palju elektrit sa korraga kasutad. Kuidas seda mõõdetakse, otsustab su võrguettevõte. Paljud suured seadmed korraga teevad selle tavaliselt kallimaks.";
  @override
  String get regelPiekBlokken =>
      "Osa su võrgutasust sõltub kokkulepitud võimsusest igas ajablokis. See on sinu viie suurima veerandtunni keskmine igas ajablokis, mõõdetuna oktoobrist septembrini. Kui ületad selle, maksad ülejäägi eest lisa. Paljud suured seadmed korraga teevad selle kallimaks. Võid paluda võrguettevõttel kokkulepitud võimsust muuta.";
  @override
  String get piekNotitieAlgemeen =>
      "Üksteise järel, mitte korraga: nii jääb su suurim tarbimine madalaks ja koos sellega osa võrgutasust.";
  const StringsEt();

  static const _kuud = [
    'jaanuar', 'veebruar', 'märts', 'aprill', 'mai', 'juuni', 'juuli',
    'august', 'september', 'oktoober', 'november', 'detsember'
  ];

  /// "alates 3. oktoobrist": the elative of the month.
  static const _kuustSeest = [
    'jaanuarist', 'veebruarist', 'märtsist', 'aprillist', 'maist',
    'juunist', 'juulist', 'augustist', 'septembrist', 'oktoobrist',
    'novembrist', 'detsembrist'
  ];

  @override
  String get zonnig => 'Päikeseline päev';
  @override
  String get wisselend => 'Vahelduv pilvisus';
  @override
  String get weinigZon => 'Vähe päikest';

  @override
  String get vandaag => 'Täna';
  @override
  String get morgen => 'Homme';
  @override
  String get besteMoment => 'Päike sinu paneelidel';

  @override
  String get deelKnop => 'Jaga perega';
  @override
  String get deelOnderwerp => 'SunMomenti päikeseplaan';
  @override
  String get deelVoet => 'Hinnang ilmaprognoosi põhjal, SunMomentist.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${isToday ? 'Täna' : 'Homme'} ${sunny ? 'päikeseline' : 'vahelduv pilvisus'}, '
      'parim aeg $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: lülita kohe sisse, valmis umbes kell $klaar.'
      : '$naam: algus kell $start, valmis umbes kell $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Täna' : 'Homme'} pole suurtele seadmetele head aega.';
  @override
  String get geenVerwachting =>
      'Selle päeva prognoosi veel pole. Vaata hiljem uuesti.';
  @override
  String get bewaarDeWas => 'Kui see ei saa oodata, tuleb vool peamiselt võrgust. Võimalusel vali öko-programm: see kulutab vähem elektrit.';

  @override
  String weekdagKort(int weekday) =>
      const ['E', 'T', 'K', 'N', 'R', 'L', 'P'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'esmaspäev',
        'teisipäev',
        'kolmapäev',
        'neljapäev',
        'reede',
        'laupäev',
        'pühapäev',
      ][weekday - 1];

  /// "esmaspäevaks": the translative for "save it for Monday".
  String _weekdagKs(int weekday) => const [
        'esmaspäevaks',
        'teisipäevaks',
        'kolmapäevaks',
        'neljapäevaks',
        'reedeks',
        'laupäevaks',
        'pühapäevaks',
      ][weekday - 1];

  @override
  String get komendeDagen => 'Lähipäevad';
  @override
  String get besteLabel => 'parim';
  @override
  String get weekOnzeker => 'Mida kaugemale, seda ebakindlam.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Jäta pesu ${isTomorrow ? 'homseks' : _weekdagKs(weekday)}: '
      'siis on rohkem päikest, umbes kella $venster '
      '(${onzeker ? 'veel ebakindel' : 'hinnang'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Tõenäoliselt ei tule '
      '${isToday ? 'lähipäevadel' : 'pärast homset'} märgatavalt päikesepaistelisemat päeva. '
      'Kui pesu ei saa oodata, on ${isToday ? 'täna' : 'homme'} umbes kella '
      '$venster sinu parim võimalus (osaliselt oma päikeseenergia).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) => 'Jäta pesu ${_weekdagKs(weekday)}${onzeker ? ' (veel ebakindel)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Parim võimalus: $venster';
  @override
  String get kanaalWeek => 'Parim pesupäev (talv)';
  @override
  String get kanaalWeekUitleg =>
      'Pühapäeva õhtul: nädala parim pesupäev, aasta pimedamal poolel';
  @override
  String weekTitel(int weekday) =>
      'Parim pesupäev: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Kõige rohkem päikest kella $venster. Veel ebakindel: vaata hommikul uuesti.';
  @override
  String get weerdata =>
      'Ilmaandmed: Deutscher Wetterdienst (DWD), ICON-i globaalmudel, litsents CC BY 4.0, SunMoment teeb neist oma ilmafailid (Bunny.net). Androidis mõnikord varuna Bright Sky kaudu. Osa kohtade jaoks ka DMI (HARMONIE DINI) ja ECMWF (IFS open data), litsents CC BY 4.0, ning Ameerika Ühendriikides NOAA (HRRR). Päikeseenergiaks arvutanud SunMoment. Koha tüüpiline päikeseaasta: PVGIS, © Euroopa Liit.';
  @override
  String get opnieuw => 'Proovi uuesti';
  @override
  String get brandveilig =>
      'Ohutuse huvides on parem mitte lasta seadmetel töötada, kui sa magad või pole kodus. Kasuta taimerit ainult siis, kui see on sinu seadmele ohutu. Veendu, et suitsuandur töötab.';
  @override
  String get teZonnig => 'Liiga optimistlik';
  @override
  String get klopte => 'Enam-vähem õige';
  @override
  String get teSomber => 'Liiga pessimistlik';
  @override
  String get bedanktKalibratie => 'Aitäh. Prognoos kohandub.';
  @override
  String get batterijNotitie =>
      'Koduakuga on ajastus vähem tähtis: aku salvestab ülejäägi niigi.';
  @override
  String get stekkerbatterijNotitie =>
      'Pistikakuga tasub ajastus end ikka ära: vett soojendades võtavad pesumasin ja nõudepesumasin palju rohkem võimsust, kui aku annab.';
  @override
  String get capaciteitNotitie =>
      'Üksteise järel, mitte korraga: nii jääb võimsustasu tipp (Flandria) madalaks.';
  @override
  String get piekNotitie =>
      'Üksteise järel, mitte korraga: nii jääb kuu suurim tipp madalaks.';
  @override
  String verouderdeData(String tijd) =>
      'Ühendus puudub – see on prognoos seisuga $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Uut prognoosi veel pole – see on prognoos seisuga $tijd.';
  @override
  String get taalEnWeergave => 'Keel ja välimus';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Ühes suunas saab olla kuni $max paneeli. Eemalda kõigepealt paneele katusepindadelt.';
  @override
  String get taalMeertalig => 'Keel / Language';
  @override
  String get waarPanelen => 'Kus su paneelid on?';
  @override
  String get panelenOpDak => 'Katusel';
  @override
  String get panelenDakStekker => 'Katus + pistikpaneelid';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof katusel + $plug pistikuga, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Katus';
  @override
  String get stekkerDeel => 'Pistikpaneelid';
  @override
  String deel(int n) => 'Osa $n';
  @override
  String get geenAutoBoiler => 'Autot ega boilerit pole';
  @override
  String get omvormerVraag => 'Sinu inverteri võimsus';
  @override
  String get omvormerUitleg => 'Mitu vatti tohib su komplekt anda? '
      'Selle leiad inverterilt või kasutusjuhendist.';
  @override
  String get grpApp => 'Rakendus';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n paneel', other: '$n paneeli');
  @override
  String get timerBereikHint => 'Vaata, kui suure arvuni see läheb, nt 24\u00A0h.';
  @override
  String get checkGeplandUit =>
      'Hommikust teadet pole ajastatud: see on välja lülitatud. Lülita see sisse: '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Hommikust teadet pole ajastatud: su telefon on teises ajavööndis '
      'kui su paneelid.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Viimati taustal uuendatud: $tijd. See on liiga ammu: '
      'Android piirab rakenduse tööd.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: taimer seatud';
  @override
  String get alleenStekker => 'Ainult pistikpaneelid';
  @override
  String get stekkerStand => 'Kuidas need on paigaldatud?';
  @override
  String get dakRechtop => 'Püstiselt (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Hiljem: $naam kell $tijd';
  @override
  String get heroAllesAan => 'Kõik käivitatud. Ülejäänu läheb iseenesest.';
  @override
  String get statusStraks => 'Hiljem';
  @override
  String get statusVoorbij => 'Möödas';
  @override
  String boilerKlok(String from, String to) =>
      'Boiler: sea ajalüliti sisse kella $from⁠–⁠$to. See sobib lähinädalateks.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Boiler: sea ajalüliti nüüd sisse kella $from⁠–⁠$to.'
      '${clockChanged ? ' Kellaaeg muutus tunni võrra.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Tehtud';
  @override
  String get boilerKlokSeizoen =>
      'Boiler: neil nädalatel on päikest liiga vähe. Lase tal öösel soojendada.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Täna piisavalt päikest.' : 'Homme piisavalt päikest.';
  @override
  String boilerKlokDeels({required bool today}) =>
      '${today ? 'Täna' : 'Homme'} jääb boilerile veidi päikest: ülejäänu tuleb võrgust.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      '${today ? 'Täna' : 'Homme'} jääb boilerile vähe päikest: see kasutab võrguelektrit.';
  @override
  String stapVan(int n, int total) => 'Samm $n/$total';
  @override
  String besparingKop(String amount) => 'Umbes $amount aastas';
  @override
  String get besparingModelKort =>
      'Alates 2027. aastast, kui pesumasin, nõudepesumasin ja kuivati töötavad '
      'oma päikeseenergiaga (keskmine leibkond).';
  @override
  String get besparingModelExtra =>
      'Elektriboileri või elektriautoga võib see olla '
      '40⁠–⁠370 € aastas.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Pesumasin, nõudepesumasin ja kuivati saavad koos nihutada umbes '
      '$kwh kWh aastas päikesepaistelistele tundidele. Ise kasutatud '
      'kWh on umbes $gap rohkem väärt kui võrku müüdud.';
  @override
  String get besparingAlgemeenExtra =>
      'Elektriboileri või elektriautoga võib see olla palju rohkem.';
  @override
  String get wattPerPaneelKort => 'Vatti paneeli kohta (vt pakkumist, nt 430)';
  @override
  String get codeGekopieerd => 'Kood kopeeritud.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Vidin kuulub täisversiooni.";
  @override
  String get beurtenVolledig =>
      "Kordade arvestus kuulub täisversiooni.";
  @override
  String get autoBoilerVolledig =>
      "Auto ja boiler kuuluvad täisversiooni.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Prooviaja lõpp: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Pärast seda teateid enam ei tule.";
  @override
  String get meldingenVolledig => 'Teated kuuluvad täisversiooni.';
  @override
  String panelenNaar(bool north) => north
      ? 'Paneelid on nüüd suunaga põhja, nagu selles kohas tavaline.'
      : 'Paneelid on nüüd suunaga lõunasse, nagu selles kohas tavaline.';
  @override
  String avondmeldingAan(String hhmm) => 'Õhtune teade on nüüd sees ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'eile kell $tijd';

  @override
  String get wasmachine => 'Pesumasin';
  @override
  String get vaatwasser => 'Nõudepesumasin';
  @override
  String get wasdroger => 'Pesukuivati';

  @override
  String eindtijd(String tijd) => 'Sea lõpuajaks $tijd';
  @override
  String startOm(String tijd) => 'Käivita kell $tijd';
  @override
  String get momentVoorbij =>
      'Terve programmi jaoks päikese käes on juba liiga hilja.';
  @override
  String get zetNuAan => 'Lülita kohe sisse';
  @override
  String get geenApparaten => 'Vali jaotises $instellingen → $grpApparaten, milliseid seadmeid planeerida.';
  @override
  String get drogerNaThuiskomst =>
      'Kuivatit planeerime ainult siis, kui keegi on kodus, ja sinu seadete järgi pole päeva kõige päikesepaistelisemal ajal kedagi kodus.';
  @override
  String get alleenAlsThuis =>
      'Neid seadmeid planeerime ainult siis, kui keegi on kodus, ja sinu seadete järgi pole päeva kõige päikesepaistelisemal ajal kedagi kodus.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'See on su taimeri jaoks veel liiga kaugel. Sea taimer homme alates kella $tijd.'
      : 'See on su taimeri jaoks veel liiga kaugel. Sea taimer alates kella $tijd.';
  @override
  String get timerMorgenochtend =>
      'See on su taimeri jaoks veel liiga kaugel. Sea taimer homme hommikul.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _plural(h, one: '$h\u00A0tund', other: '$h\u00A0tundi');
    if (h == 0) return 'pool tundi';
    return '$h,5\u00A0tundi';
  }

  @override
  String urenKort(int h) => '$h h';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Parim hetk sinu seadmete jaoks';
  @override
  String get welkomUitleg =>
      "Hommikul ütleb rakendus, mitmeks tunniks taimer seada. Kui sul on päikesepaneelid, töötab su seade päikeselisel päeval siis oma päikesega: sinu enda paneelide elektriga. Kui sul on odavad tunnid, näitab rakendus neid.";
  @override
  String get welkomAutoBoiler => "See toimib ka sinu elektriauto ja boileri puhul.";
  @override
  String get besparingModel =>
      'Alates 2027. aastast säästab keskmine päikesepaneelidega leibkond '
      'hinnanguliselt 10⁠–⁠70 € aastas, kui pesumasin, nõudepesumasin '
      'ja kuivati töötavad oma päikeseenergiaga. Elektriboileri või '
      'elektriautoga võib see olla 40⁠–⁠370 € aastas.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Pesumasin, nõudepesumasin ja kuivati saavad koos nihutada umbes '
      '50⁠–⁠220 kWh aastas päikesepaistelistele tundidele. Ise '
      'kasutatud kWh on umbes $gap väärtuslikum kui võrku müüdud. See teeb umbes '
      '$perYear aastas. Elektriboileri või elektriautoga võib see olla palju rohkem.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '$amount €',
    Currency.chf => '$amount CHF',
    Currency.gbp => '£$amount',
    Currency.dkk => '$amount DKK',
  };
  @override
  String get besparingZonderBedrag =>
      'Pesumasin, nõudepesumasin ja kuivati saavad koos nihutada umbes '
      '50⁠–⁠220 kWh aastas päikesepaistelistele tundidele. Kui palju '
      'see säästab, sõltub vahest sinu elektrihinna ja võrku müüdud elektri '
      'eest saadava tasu vahel.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Skeemi $scheme puhul tasaarveldatakse võrku antud elekter võrgust võetuga. '
      'Päikese järgi ajastamine säästab siis arvel vähe, kuni skeem lõpeb.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Kas sul on veel vana skeem ($scheme)?';
  @override
  String get oudeRegelingUitleg => "Uued süsteemid sellega enam liituda ei saa. Lülita see sisse, kui sinu süsteem kuulub ikka selle alla: siis arvestab rakendus sellega.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Sees: rakendus ei anna enam rahanõu, sest selle korraga muudab kellaaeg arvet vähe. Päikesetunnid jäävad.';
  @override
  String get land => 'Riik';
  @override
  String get plaats => 'Asukoht';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Madalmaad',
    Country.be => 'Belgia',
    Country.de => 'Saksamaa',
    Country.at => 'Austria',
    Country.ch => 'Šveits',
    Country.li => 'Liechtenstein',
    Country.lu => 'Luksemburg',
    Country.gb => 'Ühendkuningriik',
    Country.fr => 'Prantsusmaa',
    Country.dk => 'Taani',
    Country.world => 'Muu riik',
  };

  @override
  String get stap1Titel => 'Kus su paneelid on?';
  @override
  String get stap1Uitleg => "Ilma ja sinu koha elektrihindade jaoks. Ei aadressi ega GPS-i: piisab lähedal asuvast kohast.";
  @override
  String get weerdataKort =>
      'Ilm: DWD (CC BY 4.0), päikeseenergiaks arvutanud SunMoment.';
  @override
  String get opbrengstLink => 'Kas hinnang on õige? Sisesta eilne toodang';
  @override
  String get ritmeVraag => 'Kui tihti soovid teadet?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Umbes 2× nädalas',
        NudgeRhythm.some => 'Umbes 3× nädalas',
        NudgeRhythm.every => 'Iga päikeseline päev',
      };
  @override
  String get ritmeUitleg =>
      'Rakendus valib lähipäevadest kõige päikselisemad. Üks teade käib kõigi su seadmete kohta.';
  @override
  String get meldingSub => 'Kõige päikselisematel päevadel.';
  @override
  String startRond(String tijd) => 'Käivitub umbes kell $tijd';
  @override
  String get thuiskomVraag => 'Millal keegi tavaliselt koju jõuab?';
  @override
  String get thuiskomWisselt => 'Erineb';
  @override
  String get thuiskomAnderUur => 'Muu kellaaeg…';
  @override
  String get thuiskomUitleg =>
      'Siis on pesu valmis, kui koju jõuad, ja see on pestud ikkagi päikese käes. Kuivati töötab ainult siis, kui keegi on kodus.';
  @override
  String proefNog(int days) => _plural(days, one: 'Tasuta prooviaeg: veel $days päev', other: 'Tasuta prooviaeg: veel $days päeva');
  @override
  String proefEindigtOm(String tijd) =>
      "Tasuta prooviaeg: lõpeb täna kell $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Tasuta prooviaeg: lõpeb homme kell $tijd";
  @override
  String get proefVoorbijTitel => 'Sinu tasuta prooviaeg on läbi';
  @override
  String koopKnop(String? price) => price == null ? 'Osta' : 'Osta hinnaga $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Juba ostetud? Taasta ost.";
  @override
  String get gekocht => 'Ostetud. Aitäh toetuse eest.';
  @override
  String get koopMislukt => 'Ost ei õnnestunud. Proovi hiljem uuesti.';
  @override
  String get koopWacht => 'Sinu makset alles töödeldakse. See võib veidi aega võtta.';
  @override
  String get winkelWeg =>
      'Play poega ei saa praegu ühendust. Ava Play pood, vaata, et oled sisse logitud, ja proovi uuesti.';
  @override
  String get geenAankoop => "Selle Google'i kontoga ostu ei leitud. Ostsid teise kontoga? Vali see konto Play poes ja puuduta uuesti.";
  @override
  String get huisTitel => 'Pere';
  @override
  String get huisUitleg =>
      'Ühenda oma kodu telefonid. Siis loeb nädalakaart kõigi päikesega kordi ja näed, mida keegi teine juba käivitas. Kõik on krüpteeritud; meie ei saa seda lugeda.';
  @override
  String get huisStart => 'Näita minu koodi';
  @override
  String get huisCodeUitleg =>
      'Saada see kood teise telefoni ja sisesta see seal: „$instellingen“, siis „$grpApp“, siis „$huisTitel“, siis „$huisHebCode“. Ära jaga seda kellegi teisega: koodi omaja näeb sinu asukohta ja seadeid ning saab muuta seda, mida jagate.';
  @override
  String get huisCodeDelen => 'Jaga koodi';
  @override
  String get huisHebCode => 'Mul on kood';
  @override
  String get huisCodeVeld => 'Kood pereliikmelt';
  @override
  String get huisCodeFout =>
      'See kood pole õige. Puuduta „$huisScan“ ja suuna kaamera teise telefoni QR-koodile või kopeeri kogu kood ja puuduta „$huisPlakken“.';
  @override
  String get huisCodeEigen =>
      'See on selle telefoni enda kood. Sisesta teise telefoni kood.';
  @override
  String get huisKoppelenMislukt =>
      'Ühendamine ei õnnestunud. Kontrolli internetiühendust ja proovi uuesti.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Lõikelaual pole pere koodi. Kopeeri kogu kood ja kleebi uuesti.';
  @override
  String get huisBezigBijwerken =>
      'Uuendamine…';
  @override
  String get huisPlakken => 'Kleebi';
  @override
  String get huisKoppelen => 'Ühenda';
  @override
  String get huisWelGekoppeld => 'Ühendatud.';
  @override
  String get huisOntkoppelen => 'Katkesta ühendus';
  @override
  String get huisOntkoppelenVraag =>
      'Katkestada ühendus? Teised telefonid ei näe enam sinu kordi. Juba saabunu jääb alles.';
  @override
  String get huisNietGekoppeld => 'Pole ühendatud';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: ühenduskood';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Veel pole ühendatud. Jaga koodi teise telefoniga.'
      : 'Ühendatud $others teise telefoniga';
  @override
  String huisLaatst(String when) => 'Viimati uuendatud: $when';
  @override
  String huisBericht(String code) =>
      'Ühenda oma SunMoment minu omaga: „$instellingen“ → „$grpApp“ → „$huisTitel“ → „$huisHebCode“. Ära jaga seda koodi kellegi teisega.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Koos: $runs× oma päikeseenergiaga sel nädalal';
  @override
  String get widgetProefVoorbij => 'Prooviaeg läbi · ava SunMoment';
  @override
  String get volledigTitel => 'SunMomenti täisversioon';
  @override
  String get eenmalig => 'Maksa üks kord, tellimust pole.';
  @override
  String get geenPlaatsGevonden =>
      'Kohta ei leitud. Proovi lähedal asuvat suuremat kohta.';
  @override
  String get schattingBewolking =>
      'Meie ilmaallikal pole siin päikesevalguse mõõtmisi. Hindame päikest pilvisuse järgi, nii et see on vähem täpne.';
  @override
  String get aantalPanelen => 'Paneelide arv';
  @override
  String get richting => 'Mis suunas paneelid on?';
  @override
  List<String> get compass => const [
    'P',
    'KI',
    'I',
    'KA',
    'L',
    'ED',
    'LÄ',
    'LO',
  ];
  @override
  List<String> get compassLong => const [
    'Põhi',
    'Kirre',
    'Ida',
    'Kagu',
    'Lõuna',
    'Edel',
    'Lääs',
    'Loode',
  ];
  @override
  String get tweedeKant => 'Mis suunas on teine pool?';
  @override
  String get meerDakvlakken => 'Paneelid mitmes suunas';
  @override
  String get meerDakvlakkenUitleg =>
      'Näiteks ida ja lääs või lame- ja viilkatus.';
  @override
  String dakvlak(int n) => 'Katusepind $n';
  @override
  String get dakvlakToevoegen => 'Lisa pind';
  @override
  String get dakvlakWeghalen => 'Eemalda pind';
  @override
  String get weergave => 'Välimus';
  @override
  String get themaSysteem => 'Nagu telefonis';
  @override
  String get themaLicht => 'Hele';
  @override
  String get themaDonker => 'Tume';
  @override
  String get verdelingVraag => 'Mitu paneeli on kummalgi poolel?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 ${_plural(n1, one: 'paneel', other: 'paneeli')} · '
      '$kant2: $n2 ${_plural(n2, one: 'paneel', other: 'paneeli')}';
  @override
  String get soortDak => 'Katuse tüüp';
  @override
  String get dakSchuin => 'Kaldkatus (${approx('35°')})';
  @override
  String get dakPlat => 'Lamekatus (${approx('12°')})';
  @override
  String get dakSteil => 'Järsk katus (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Kui selle täidad, arvutab rakendus su paneelide jaoks täpsemalt. Mitu kWh need eelmisel aastal tootsid? Selle leiad oma inverteri rakendusest.';
  @override
  String get jaarOpbrengstKort => 'Eelmise aasta toodang (valikuline)';
  @override
  String get jaarOpbrengstFout => 'Sisesta täisarv, näiteks 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'See arv on nende paneelide jaoks ebatavaline. Kontrolli nullide arvu.';
  @override
  String get batterijVraag => 'Kas sul on päikeseenergia jaoks aku?';
  @override
  String get batterijNee => 'Ei';
  @override
  String get batterijThuis => 'Koduaku';
  @override
  String get batterijStekker => 'Pistikaku';
  @override
  String get batterijStekkerUitleg => 'On mõlemad? Vali siis mõlemad.';
  @override
  String get stap3Titel => 'Milliseid seadmeid tahad päikesega kasutada?';
  @override
  String get timerVraag => 'Milline taimer on su pesumasinal?';
  @override
  String get timerVraagVaatwasser => 'Milline taimer on su nõudepesumasinal?';
  @override
  String get zelfdeTimerVaatwasser =>
      'Nõudepesumasinal on sama taimer mis pesumasinal';
  @override
  String get timerVraagDroger => 'Milline taimer on su kuivatil?';
  @override
  String get zelfdeTimerDroger => 'Kuivatil on sama taimer mis pesumasinal';
  @override
  String get eigenApparaatToevoegen => 'Lisa oma seade';
  @override
  String get eigenApparaatAanpassen => 'Sinu oma seade';
  @override
  String get eigenVoorbeelden => 'Kiirvalik:';
  @override
  String get eigenNaam => 'Nimi';
  @override
  String get eigenNaamHint => 'Nt leivamasin';
  @override
  String get eigenVermogen => 'Mitu vatti? Vaata seadme silti.';
  @override
  String get eigenDuur => 'Kui kaua see töötab?';
  @override
  String get eigenPiekDuur => 'Kui kaua raske osa kestab?';
  @override
  String get eigenPiekVraag => 'Millal see kõige rohkem elektrit kasutab?';
  @override
  String get eigenPiekGelijk => 'Kogu aeg umbes sama palju';
  @override
  String get eigenPiekBegin => 'Peamiselt alguses (kuumutamine)';
  @override
  String get eigenTimerVraag => 'Milline taimer sellel on?';
  @override
  String get eigenWegVraag => 'Kas see võib töötada, kui kedagi pole kodus?';
  @override
  String get eigenNietVoor =>
      'Mitte kütteseadmele, pliidile, fritüürile ega triikrauale: need ei tohi olla sees järelevalveta.';
  @override
  String get weghalen => 'Eemalda';
  @override
  String get wijzigingenBewaren => 'Kas salvestada muudatused?';
  @override
  String get weggooien => 'Loobu';
  @override
  String get voorbeeldEbike => 'Elektrijalgratta aku';
  @override
  String get voorbeeldOntvochtiger => 'Õhukuivati';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000} ${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0tund', other: '$h\u00A0tundi');
    final ms = _plural(m, one: '$m\u00A0minut', other: '$m\u00A0minutit');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs ja $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m min';
    return m == 0 ? '$h h' : '$h h $m min';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Valmis … h pärast';
  @override
  String get timerStartOver => 'Algus … h pärast';
  @override
  String get timerEindtijd => clockTexts('Lõpuaeg (nt valmis kell 14:00)');
  @override
  String get timerGeen => 'Taimerit pole';
  @override
  String get timerBereik => 'Mis on su taimeri pikim aeg?';
  @override
  String get thuisVraag =>
      'Kas päeval on tavaliselt keegi kodus, kes seadmed sisse lülitab?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Jah: rakendus valib igale seadmele päeva kõige päikesepaistelisema aja. '
          'Lülitad selle ise sisse või kasutad taimerit. Kuivati võib töötada ka '
          'päeval.'
      : 'Ei: pesumasinale ja nõudepesumasinale seatakse taimer, nii et need '
          'töötavad päikese käes, kui oled ära. Kuivati ootab, kuni oled kodus: '
          'ohutum on kohal olla, kui see töötab. Õhtuse teatega tead juba '
          'eelmisel õhtul, kuidas taimer seada.';
  @override
  String get infoStekkerTitel => 'Mis on pistikpaneelid?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Pistikpaneelid (rõdupaneelid) on paar paneeli, mille ühendad ise '
      'pistikupessa. ${general ? 'Lubatud vatid erinevad riigiti.' : 'Kokku tohivad need anda kuni $watts vatti.'}\n\n'
      'Vali jaotises „$omvormerVraag“, mitu vatti su komplekt tohib anda. '
      'On sul paneele ka katusel? Siis kehtib see ainult pistikpaneelide, '
      'mitte katuse kohta.';
  @override
  String get infoBatterijTitel => 'Koduaku või pistikaku?';
  @override
  String get infoBatterij =>
      'Koduaku: suur aku (sageli 5–15 kWh), mille paigaldaja ühendab. '
      'See salvestab päeval suure osa su päikeseenergiast.\n\n'
      'Pistikaku: väiksem aku (sageli 1–3\u00A0kWh), mille ühendad ise '
      'pistikupessa. See annab tavaliselt kuni 800 vatti. Lubatud vatid erinevad riigiti.\n\n'
      'Sul võivad olla mõlemad. Vali siis mõlemad.\n\n'
      'Mida see rakenduse jaoks tähendab? Koduakuga on ajastus vähem tähtis: aku '
      'salvestab ülejäägi niigi. Ainult pistikakuga tasub ajastus end ikka '
      'ära: pesumasin võtab kuumutamise ajal umbes 2 000 vatti, palju '
      'rohkem, kui aku annab.\n\n'
      'Elikatkestus? Aku hoiab kodu toitel ainult siis, kui see on paigaldatud varutoite ühendusega. Küsi paigaldajalt.';
  @override
  String get infoThuisTitel => 'Miks see küsimus?';
  @override
  String get infoThuis =>
      'Sinu vastus muudab plaani nii:\n\n'
      '• Jah: rakendus valib igale seadmele kõige päikesepaistelisema aja. Lülitad '
      'selle ise sisse või kasutad taimerit.\n\n'
      '• Ei: pesumasinale ja nõudepesumasinale seatakse taimer, nii et need '
      'töötavad päikese käes, kui oled ära. Kuivatit planeerib rakendus ainult '
      'ajaks, kui oled kodus: nii on ohutum. Õhtuse teatega tead juba '
      'eelmisel õhtul, kuidas taimer seada.\n\n'
      '• Päeval kasutavad ka sinu külmkapp, ruuter ja muud seadmed päikeseelektrit. '
      'Siis jääb pesumasinale vähem. '
      'Kui keegi on kodus, on see kasutus suurem: rakendus arvestab umbes 400\u00A0vatiga, muidu 250\u00A0vatiga. '
      'Seepärast planeerib rakendus siis veidi ettevaatlikumalt.';
  @override
  String get auto2Vraag => "Kas laadid kodus ka teist elektriautot?";
  @override
  String get auto2ThuisVraag => "Millal on teine auto päeval kodus?";
  @override
  String get auto2Uitleg =>
      "Teine auto saab päikese, mis jääb üle, kui esimene laeb. Odavad tunnid ja teade jäävad esimesele autole.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Teine auto: sea laadimisvooluks $amps\u00A0A, kella $from–$to. Umbes $kwh\u00A0kWh su katuselt.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Teine auto: kas see on siiski kodus? Siis kella $from–$to, $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Teine auto: täna jääb pärast esimest autot liiga vähe päikest üle."
      : "Teine auto: homme jääb pärast esimest autot liiga vähe päikest üle.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Auto: sea laadija või auto rakenduses $amps A peale (laadimisvool), kella $from–$to. Umbes $kwh kWh su katuselt.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? 'Auto ja boiler' : (car ? 'Elektriauto' : 'Boiler');
  @override
  String get autoNiet =>
      'Auto: täna pole enam piisavalt päikest. Laadi, millal sulle sobib.';
  @override
  String get autoVoorbij =>
      'Auto: tänane päike on läbi. Laadi, millal sulle sobib.';
  @override
  String get boilerVoet =>
      "Talvel jääb sooja vett väheks? Lisa öösse teine soojendusaeg. Ära sea boilerit alla 60\u00A0°C.";
  @override
  String get autoVraag => 'Kas laadid kodus elektriautot?';
  @override
  String get autoGeen => 'Ei';
  @override
  String get auto1Fase => 'Jah, ühe faasiga (1\u00A0faas)';
  @override
  String get auto3Fasen => 'Jah, kolme faasiga (3\u00A0faasi)';
  @override
  String get ampVraag =>
      "Mitu amprit faasi kohta su auto laeb? Vali auto ja laadija väiksem väärtus.";
  @override
  String get boilerVraag =>
      'Kas sul on ajalülitiga boiler või soojuspump koos sooja vee paagiga?';
  @override
  String get boilerGeen =>
      "Ei, või ma ei tea";
  @override
  String get boilerElektrisch => 'Elektriboiler';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Päikeseboiler elektrilise kütteelemendiga';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Soojuspump (soe vesi) oma ajaprogrammiga";
  @override
  String get ja => 'Jah';
  @override
  String get nee => 'Ei';
  @override
  String get meldingKnop => 'Teavita mind päikselistel päevadel';
  @override
  String get zonderMelding => 'Näita minu plaani';
  @override
  String get verder => 'Edasi';
  @override
  String get terug => 'Tagasi';
  @override
  String get klaar => 'Valmis';

  @override
  String get instellingen => 'Seaded';
  @override
  String get meldingen => 'Teated';
  @override
  String get ochtendmelding => 'Hommikune teade';
  @override
  String get tijdOchtendmelding => 'Hommikuse teate aeg';
  @override
  String get tijdAvondmelding => 'Õhtuse teate aeg';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Vali aeg alates kella 16:00. See kaob keskööl; plaan on siis rakenduses.');
  @override
  String get avondmelding => 'Õhtune teade: homne plaan';
  @override
  String get privacyBronnen => 'Privaatsus ja allikad';
  @override
  String get privacyTekst =>
      'Kontot pole vaja ja rakendus ei saada meile midagi, mida me lugeda saaksime. Meieni jõuab ainult tagasisidesõnum, mille sa ise saadad.\n\nIlmaprognoosi küsib su telefon ise (andmed ilmateenistustelt, näiteks Saksa ilmateenistuselt DWD). Prognoos on sinu enda koha jaoks ja rakendus ühendab selle sinu enda päikesepaneelide, katuse ja seadmetega. Igas riigis küsib rakendus prognoosi esmalt meie oma ilmafailidest Bunny.netis (Euroopa ettevõte). Et su asukoht jääks privaatseks, laadib su telefon sealt alla suure ala ilma. Sellest valib telefon ise prognoosi sinu enda koha jaoks, umbes 10\u00A0km suuruse ruudu. Nii ei saa keegi teada, kus sa elad, ja prognoos on ikkagi kohalik. Kui meie ilmafailidest prognoosi ei saa, küsib Android-telefon seda Bright Skylt. Rakendus saadab siis sinu asukoha, ümardatuna umbes 10\u00A0km suuruseks alaks. Nagu iga internetipäringu puhul, näeb ilmateenus, mille poole rakendus pöördub, su IP-aadressi.\n\niPhone\'is või iPadis küsib rakendus ilma ainult meie oma ilmafailidest Bunny.netis, igas riigis.\n\nKui sa peret ei ühenda, jäävad kõik su seaded sinu telefoni. Kui ühendad oma pere, liigub sinu nimekiri sellest, millise seadme millal käivitasid, krüpteeritult läbi meie väikese skripti Bunny.netis. Krüpteeritult liiguvad kaasa ka sinu kodu seaded (näiteks su asukoht, katus, seadmed ja leping), et pereliige saaks need ühe nupuga üle võtta. Meie ei saa neid andmeid lugeda. Kaasa läheb ka see, millise seadme märkisid täna kui „Juba tehtud“. Seda ei arvestata kunagi säästuna.\n\nBörsihinnaga lepingu korral laadib su telefon Bunny.netist ka sinu hinnapiirkonna hinnafaili. Austraalias (v.a Lääne-Austraalia ja Põhjaterritoorium) on see sinu NEM-i piirkonna fail. Kui valid Taanis oma võrguettevõtte, laadib telefon ka selle tariififaili. Sinu asukohta ei saadeta. Iga päringu puhul, ka Androidis, näeb teenus sinu IP-aadressi, nagu iga veebisaidi puhul.';
  @override
  String get privacyTekstKoppelen =>
      "Kui ühendad arvesti, inverteri või aku, loeb su telefon seda ainult siis, kui rakendus on avatud: enamasti otse sinu enda wifis, mõne kaubamärgi puhul tootja teenuse kaudu võtmega, mille teed seal ise. See võti läheb ainult sellele tootjale, mitte meile. Kui ühendad ka oma leibkonna, liiguvad seadme aadress (ilma võtmeta) ja selle mõõtmised krüpteeritult kaasa.";
  @override
  String get privacyVerklaring => 'Täielik privaatsuspoliitika';
  @override
  String get ossLicenties => 'Avatud lähtekoodi litsentsid';
  @override
  String get weerdataLicentie => 'Ilmaandmete litsents (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'SunMomenti teated on välja lülitatud. Lülita need sisse rakenduse seadetes.';

  @override
  String klaarRond(String tijd) => 'valmis umbes kell $tijd, kui koju jõuad';

  @override
  String get gedaan => 'Käivitatud';
  @override
  String get widgetMeerApparaten => 'Veel seadmeid';
  @override
  String mijlpaal(int n) =>
      'Verstapost: sinu $n. kord oma päikeseenergiaga.';
  @override
  String zonweek(int n) => n == 0
      ? 'Sel nädalal veel mitte kordagi oma päikeseenergiaga'
      : '$n× oma päikeseenergiaga sel nädalal';
  @override
  String get huisVol =>
      'See pere on täis: sinna mahub 8 telefoni. Vanad telefonid, mida lahti ei ühendatud, loevad veel 90 päeva kaasa. Ei taha oodata? Puuduta „$huisNieuweCode“ ja saada uus kood teistele.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Sa ei saa praegu maksta? Kasuta SunMomenti tasuta.";
  @override
  String get gratisVragenTitel =>
      "Kasuta SunMomenti tasuta";
  @override
  String get gratisVragenUitleg =>
      "Igaüks väärib võimalust kasutada oma päikest või odavaid tunde targalt, ka siis, kui raha on parasjagu vähe. Iga oma päikeseelektri kWh, mille ise ära kasutad, ei pea sa võrgust võtma. Seepärast saad SunMomenti kasutada ka tasuta. Saad selles telefonis kõik, küsimusi esitamata.";
  @override
  String get gratisVragenUitleg2 =>
      "Kui sul läheb hiljem paremini, võid alati osta või jootraha anda ($instellingen → $volledigTitel). Nii aitad ka teisi, kellel pole selleks raha.";
  @override
  String get gratisVragenJa =>
      "Kasuta tasuta";
  @override
  String get gratisGekozen =>
      "Sa kasutad SunMomenti tasuta. Tore, et oled meiega.";
  @override
  String get gratisGekozenKort =>
      "Sa kasutad SunMomenti tasuta.";
  @override
  String get tochKopen =>
      "Osta siiski";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Kas saad SunMomenti nüüd osta?";
  @override
  String get gratisVraagTekst =>
      "Sa oled SunMomenti juba mõnda aega tasuta kasutanud. Kas saad nüüd maksta? Ühe ostuga aitad rakendust edasi ja ka neid, kes maksta ei saa. Tasuta jätkata on ka täiesti korras; siis ei muutu midagi.";
  @override
  String get gratisDoorgaan =>
      "Jätka tasuta";
  @override
  String get nietMeerVragen =>
      "Ära enam küsi";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Ilm: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Ilm: KNMI ja Saksa ilmateenistus (DWD)";
  @override
  String get knmiBron => "Allikas: KNMI, CC BY 4.0, töödeldud";
  @override
  String bronBewerkt(String bron) =>
      "Allikas: $bron, töödeldud";
  @override
  String weerKortVan(String namen) => 'Ilm: $namen';
  @override
  String get dmiBron => "Allikas: DMI, CC BY 4.0, töödeldud";
  @override
  String get ecmwfBron =>
      'See teenus põhineb European Centre for Medium-Range Weather Forecastsi (ECMWF) andmetel ja toodetel. Allikas: www.ecmwf.int, litsents CC BY 4.0, töödelnud SunMoment. ECMWF ei vastuta andmete vigade ega puuduste, nende kättesaadavuse ega nende kasutamisest tekkinud kahju eest.';
  @override
  String get noaaBron => "Allikas: NOAA (HRRR), töödeldud";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Vali oma mark";
  @override
  String get koppelMerkNietInProef =>
      "See mark ei ole selles proovis. Rakendus seda ei loe. Katkesta ühendus siin.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment on selle kaubamärgi eemalt ajutiselt välja lülitanud. Rakendus ei loe praegu seda seadet. Kui kaubamärk on jälle sees, jätkub lugemine iseenesest; sul pole vaja midagi teha.";
  @override
  String get koppelNieuwereVersie =>
      "Need ühendused on rakenduse uuemast versioonist. Uuenda rakendust, et neid muuta.";
  @override
  String get koppelModbusWaarschuwing =>
      "Loe seda enne, kui Modbusi sisse lülitad. Modbusil pole parooli. Kui see on sees, saab iga seade sinu koduvõrgus, ka külalise või nakatunud seade, sinu inverterit lugeda ja paljude mudelite puhul ka seadeid muuta. Vali „ainult lugemine“, kui sinu seadmel see on. Ära ava ruuteris porti selle seadme jaoks. Kui laadija või energiahaldur juba kasutab Modbusi, küsi kõigepealt oma paigaldajalt. Lülita Modbus uuesti välja, kui sa ühendust enam ei kasuta: ühenduse katkestamine SunMomentis seda ei tee. Kahtled? Jäta see välja; rakendus töötab ka ilma ühenduseta.";
  @override
  String get koppelModbusZelfAan =>
      "Lülitan selle ise sisse";
  @override
  String get koppelModbusUit =>
      "Lülita Modbus oma seadmes uuesti välja, kui sa seda enam ei kasuta.";
  @override
  String get koppelTesterMededeling =>
      "Sa testid prooviversiooni. Seda marki pole veel päris seadmel testitud. Rakendus loeb ainult mõõtmisi ega saada seadeid. Kui pead oma seadmes midagi sisse lülitama, loe kõigepealt selle sammu juures olevat hoiatust ja lülita see pärast testi uuesti välja, kui sa ei taha seda alles jätta. Ära kunagi lülita selle testi jaoks parooli välja. Kui midagi läheb valesti või kahtled: lõpeta ja kirjuta meile e-kiri. Osalemine on tasuta ja vabatahtlik; lõpetada saab alati.";
  @override
  String get koppelVerslagUitleg =>
      "Nupuga „Saada testiaruanne“ saadad Gala Appsile: margi, mudeli, püsivara, pordi ja ümardatud mõõtmised. IP-aadressi ega seerianumbrit ei saadeta. Näeme ka nime ja e-posti aadressi või numbrit, millelt sa selle saadad. Kasutame seda ühendamise parandamiseks ja selle kirjapanekuks, et mark töötab päris seadmel. Sinu sõnumi kustutame hiljemalt 12 kuu pärast; aruande hoiame alles ilma sinu nime ja aadressita. Saatmine on vabatahtlik; saates annad nõusoleku. Tagasivõtmine või kustutamine: kirjuta meile e-kiri.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Kuidas sinu mark seda nimetab?";
  @override
  String get timerMerkIntro =>
      "Kasutusjuhenditest, mida oleme lugenud. Puuduta oma marki.";
  @override
  String timerMerkNaam(String naam) =>
      "Kasutusjuhendis on selle nimi „$naam“.";
  @override
  String timerMerkKies(String keuze) =>
      "Vali rakenduses: „$keuze“.";
  @override
  String get timerMerkStapHalf =>
      "Seda masinat seatakse poole tunni sammudega.";
  @override
  String get timerMerkStapUur =>
      "Seda masinat seatakse ühe tunni sammudega.";
  @override
  String timerMerkMax(String uren) =>
      "Saad seada kuni $uren ette.";
  @override
  String timerMerkMin(String uren) =>
      "Lühim aeg on $uren.";
  @override
  String get timerMerkBron =>
      "See pärineb margi kasutusjuhendist või abilehelt. Teine mudel võib töötada teisiti. Siis vaata oma masina kasutusjuhendist.";
  @override
  String get timerHulpMerkNiet =>
      "Sinu marki pole loendis? Iga mark nimetab seda isemoodi. Vaata oma masina kasutusjuhendist.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Ainult siis, kui keegi on kodus";
  @override
  String get thuisAlleenUit =>
      "See võib taimeriga töötada ka siis, kui sa oled ära.";
  @override
  String get thuisAlleenAan =>
      "Siis planeerime selle ainult siis, kui keegi on kodus. Päeval, mil sa oled ära, ootab see, kuni sa koju tuled.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: lülita sisse vahetult enne lahkumist. Päike: ${approxPercent(pct)} (pärast kojutulekut ${approxPercent(later)}). Ainult siis, kui see on sellele seadmele ohutu.";
  @override
  String zodraThuis(String name) =>
      "$name: lülita sisse kohe, kui koju jõuad. Iga tund hiljem on päikest vähem.";
  @override
  String get avondMaaktNietUit =>
      "Kui koju jõuad, on päike peaaegu kadunud. Siis pole vahet, mis kell midagi sisse lülitad.";
  @override
  String get eerderWegHint =>
      "Kas lahkud varem? Lase teatel varem tulla.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: täna pole päeval kedagi kodus."
      : "$names: homme pole päeval kedagi kodus.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Homme on keegi kodus ja ennustatakse päikest."
      : "${const ['Esmaspäeval', 'Teisipäeval', 'Kolmapäeval', 'Neljapäeval', 'Reedel', 'Laupäeval', 'Pühapäeval'][weekday - 1]} on keegi kodus ja ennustatakse päikest.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "Jaotises „$tegel“ on kirjas, et ${const ['esmaspäeviti', 'teisipäeviti', 'kolmapäeviti', 'neljapäeviti', 'reedeti', 'laupäeviti', 'pühapäeviti'][weekday - 1]} on päeval keegi kodus.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Kas oled nädalavahetusel kodus? Märgi see jaotises „$tegel“. Siis planeerime pesukuivati ka neile päevadele."
      : "Kas oled nädalavahetusel kodus? Märgi see jaotises „$tegel“. Siis planeerime neile päevadele ka selle, mis ootab, kuni keegi on kodus.";
  @override
  String get weekendInstellen => "Määra nädalavahetus";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Sinu pistikaku on täis umbes kell $tijd. Kõik, mille pärast seda sisse lülitad, töötab päikeseenergial, mis muidu läheks võrku.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Rakenduse valitud: sinu pistikaku ${kw == null ? '' : 'laeb ja tühjeneb kuni $kw kW ning '}annab majale voolu, kui seda vaja on. Kas see annab alati sama palju? Siis on hetk pärast täissaamist veel tähtsam.";
  @override
  String get accuStekkerGrootteVraag =>
      "Kui suur on su pistikaku?";
  @override
  String get accuStekkerZonderGrootte =>
      "Ilma suuruseta ei saa rakendus öelda, millal aku täis on. Suuruse leiad aku rakendusest või juhendist.";
  @override
  String get accuStekkerHint =>
      "Sisesta suurus, siis ütleb rakendus, millal aku täis on.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Arvutatud ilma sinu pistikakuta. Seepärast pole siin summat. Sisesta selle suurus siin: $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Pistikakuga loetakse säästuks see, mille võrra su maja võtab võrgust vähem kui siis, kui kord oleks tavalisel ajal (algus vahemikus $van–$tot). Rakendus arvutab seda iga poole tunni kohta, koos akuga.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Päikselistel päevadel näitavad sinu päike ja odavad tunnid enamasti samale ajale: keskpäevale. Siis aitab see plaan sind ka börsihinnaga lepingu puhul.";
  @override
  String voorproefGeld(String money) =>
      "Sinu hinnaga on see väärt ${approx(money)} aastas.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Sinu hinnaga on see alates $year. aastast väärt ${approx(money)} aastas.";
  @override
  String get voorproefZonderKosten =>
      "Kas maksad võrku müügi eest tasu? Sisesta see, siis arvestab rakendus seda.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'Viiest päevast neljal erines su paneelide toodang oodatust kõige rohkem ${percent(pct)}. Seda näitab $dagen päeva, mille sisestasid.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Kas laadid kodus elektriautot või on sul boiler? Need tarbivad palju elektrit. Siis ütleb rakendus ka nende jaoks kõige odavamad tunnid.'
      : boiler
      ? 'Kas laadid kodus elektriautot või on sul boiler? Need tarbivad palju elektrit. Siis planeerib rakendus ka need su päikese järgi.'
      : 'Kas laadid kodus elektriautot? Siis ütleb rakendus ka, millal on laadimine kõige odavam.';
  @override
  String get grootTijdschakelaar =>
      'Aja sead ühe korra. See sobib lähinädalateks.';
  @override
  String kanAltijdBij(String group) =>
      'Seda saad alati muuta: $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Auto: laadida saab kella $from–$to, $amps\u00A0A vooluga.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Sinu päeva laaditakse…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Tõmba ekraani alla, et uuesti proovida.";
  @override
  String get verouderdOnlineVervolg =>
      "Sa ei pea midagi tegema: uus prognoos tuleb ise. Seni on plaan ebakindlam.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Sinu seadeid ei saa lugeda";
  @override
  String get instellingenOnleesbaarTekst =>
      "Rakendus ei saa praegu sinu seadeid lugeda. Proovi uuesti. Ei õnnestu? Siis seadista rakendus uuesti. Võid meile ka aruande saata.";
  @override
  String get opnieuwInstellen =>
      "Seadista uuesti";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Korsika ei ole veel kaasas. Seal kehtivad võrku antava elektri kohta teised reeglid kui Mandri-Prantsusmaal.';
  @override
  String get tariefBandUitleg =>
      'Rakendus arvutab sinu säästu ülal olevate odavate tundide hinnaga, mitte selle hinnaga.';
  @override
  String get tariefBandLeeg =>
      'Täida ülal oma hind odavate ja kallite tundide kohta.';
  @override
  String get tariefUurUitleg =>
      'Mida maksad keskmiselt kWh eest koos maksude ja käibemaksuga. Mitte ainult seda, mis tuleb börsihinnale peale.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Kuni aastani $jaar (kaasa arvatud) oli sul veel netoarveldus. See, mida sa siis tegid, loeb ainult müügikulu puhul."
      : "Kuni aastani $jaar (kaasa arvatud) oli sul veel netoarveldus. See, mida sa siis tegid, rahas ei loe.";
  @override
  String get koopPuntAuto => "Auto laadimine odavatel tundidel";
  @override
  String get koopPuntKlein => "Millal sinu päikesevoolust piisab laadimiseks ja väikestele seadmetele";
  @override
  String get proefNietGestartKort => "Tasuta prooviaeg pole alanud";
  @override
  String get proefWachtGoedkeuring =>
      "Tasuta prooviaeg ootab veel kinnitust. Kas see on lapse konto? Siis peab lapsevanem selle esmalt oma seadmes heaks kiitma. Sa ei maksa selle eest midagi.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Börsihind on ${isToday ? "täna" : "homme"} $van–$tot alla nulli. Siiski on mõni muu aeg odavam, sest neil tundidel on võrgutasud kõrgemad.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Börsihind on praegu alla nulli, kuni $tot. Siiski on mõni muu aeg odavam, sest neil tundidel on võrgutasud kõrgemad.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "Saksamaal on börsihind ${isToday ? "täna" : "homme"} $uren alla nulli.";
  @override
  String get deMeestalNl => "Hollandis on see siis enamasti samuti nii.";
  @override
  String get deMeestalBe => "Belgias on see siis enamasti samuti nii.";
  @override
  String get deAdviesDynamisch =>
      "Börsihinnaga lepingu puhul on siis parem võrku mitte anda. Vajadusel lülita inverter selle rakenduses välja. Kasuta suuri seadmeid neil tundidel.";
  @override
  String get deAdviesVast =>
      "Fikseeritud hinna või netoarveldusega ei pea sa midagi tegema. Kasuta lihtsalt oma päikeseenergiat.";
  @override
  String deGoedkoopst(String uren) =>
      "Saksamaa hinna järgi on kolm odavaimat tundi $uren. Need on enamasti ka sinu jaoks odavaimad.";
  @override
  String get deBron =>
      "Saksamaa börsihinna põhjal, mitte sinu enda hinna. Allikas: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Allikas: Saksamaa börsihind, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "Austrias võib börsihind siis samuti alla nulli langeda.";
  @override
  String get deKanOokCh =>
      "Šveitsis võib börsihind siis samuti alla nulli langeda.";
  @override
  String get deKanOokCz =>
      "Tšehhis võib börsihind siis samuti alla nulli langeda.";
  @override
  String get de51Nieuw =>
      "Uuemad süsteemid ei pruugi neil tundidel võrku antud elektri eest tasu saada. Kasuta või salvesta siis oma päikeseelektrit.";
  @override
  String get de51Mogelijk =>
      "Kas su süsteem võeti kasutusele 25. veebruaril 2025 või hiljem? Siis ei pruugi sa neil tundidel võrku antud elektri eest tasu saada. Kasuta või salvesta siis oma päikeseelektrit.";
  @override
  String get deNieuwVraag =>
      "Süsteem võeti kasutusele 25. veebruaril 2025 või hiljem";
  @override
  String get deNieuwUitleg =>
      "Siis ei pruugi sa alla nulli börsihinnaga tundidel võrku antud elektri eest tasu saada.";
  @override
  String de60Voorstel(String watt) =>
      "Ettepanek: 60% võimsusest, $watt. Uued süsteemid ilma nutiarvestita ei tohi sageli rohkem võrku anda. Muuda seda, kui sul on teisiti.";
  @override
  String get deVanaf2027Vraag =>
      "Süsteem võeti kasutusele 1. jaanuaril 2027 või hiljem";
  @override
  String get deVanaf2027Uitleg =>
      "Siis tohib sageli võrku anda kuni 50% võimsusest, mitte 60%.";
  @override
  String de50Voorstel(String watt) =>
      "Ettepanek: 50% võimsusest, $watt. Alates 2027. aastast kasutusele võetud süsteemid ei tohi sageli rohkem võrku anda, kuni on paigaldatud juhtplokiga nutiarvesti. Muuda seda, kui sul on teisiti.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Ettepanek: 50% võimsusest, $watt. Alates 2027. aastast kasutusele võetud süsteemid võimsusega 20\u00A0kWp või rohkem ei tohi sageli rohkem võrku anda, isegi nutiarvestiga. Muuda seda, kui sul on teisiti.";
  @override
  String get netUrenTitel =>
      "Odavad võrgutunnid (§ 14a, moodul 3)";
  @override
  String get netUrenUitleg =>
      "Kas sul on võrguettevõttelt ajas muutuv võrgutasu soojuspumba, laadija või koduaku jaoks? Vali oma võrguettevõte. Kui seda loendis pole, sisesta odavad tunnid selle hinnalehelt.";
  @override
  String get netUrenOpRekening =>
      'Elektriarvel otsi sõna „Netzbetreiber“. See võib olla teine ettevõte kui sinu elektrimüüja.';
  @override
  String get netUrenZoek =>
      'Otsi nime või koha järgi';
  @override
  String get netUrenOmgeving =>
      'Sinu piirkonnas';
  @override
  String get netUrenAlle =>
      'Kõik võrguettevõtted';
  @override
  String netUrenVanafDag(String datum) =>
      "$datum: sellest päevast sõltub sinu võrgutasu kellaajast. Siis plaanib rakendus odavamatele tundidele.";
  @override
  String get netUrenZelf =>
      'Selle ettevõtte tunde rakenduses ei ole. Sisesta need ise hinnalehelt.';
  @override
  String get netUrenToevoegen =>
      "Lisa tunnid";
  @override
  String get netUrenGeen =>
      "Täitmata";
  @override
  String get deAdviesEigenApp =>
      "Vaata oma hinnarakendust; kui hind on seal negatiivne, on parem võrku mitte anda.";
  @override
  String get gbMeterOpGmt => 'Minu arvesti jääb terveks aastaks GMT ajale';
  @override
  String get gbWintertijdUren =>
      "Mõni arvesti jääb terveks aastaks talveajale (GMT). Siis algavad su odavad tunnid suvel kella järgi tund hiljem. Vaata oma arvet või küsi müüjalt.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Sinu aku laeb aeglasemalt, kui päike annab. Umbes kella $tijd alates läheb osa sinu päikesest juba võrku: hea hetk sinu seadmetele.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Soe vesi: neil nädalatel on päikest liiga vähe. Lase soojuspumbal järgida oma programmi.";
  @override
  String get warmtepompBoilerVoet =>
      "Kas su soojuspumbal on programm, mis teeb vee aeg-ajalt eriti kuumaks (legionella, ühe bakteri vastu)? Jäta see sisse.";
  @override
  String get boilerBalkonDal =>
      "Boiler: sinu rõdupaneel on boileri jaoks liiga väike. Lase tal soojendada oma odavatel tundidel.";
  @override
  String get boilerBalkonEenPrijs =>
      "Boiler: sinu rõdupaneel on boileri jaoks liiga väike. Kellaaeg sinu arvet ei muuda.";
  @override
  String get boilerBalkonNacht =>
      "Boiler: sinu rõdupaneel on boileri jaoks liiga väike. Lase tal öösel soojendada.";
  @override
  String get uurEenheid => 'h';
  @override
  String get ogMeldingSchatting =>
      "See on hinnang: rakendus ei tea, kui täis su aku on. Vaata, kui täis see on, ja sisesta see rakendusse ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Täna üle: ${approxKwh(kwh)} suurtele seadmetele.'
      : 'Homme üle: ${approxKwh(kwh)} suurtele seadmetele.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Kui see ei saa oodata: jälgi akut.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Homme pole kellaajal vahet';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Sinu aku ei saa homme peaaegu üldse päikest.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Kas lepingus on kirjas „börsihind“ või „dünaamiline“ või näitab müüja rakendus tunni- või veerandtunnihinda? Siis vali „$contractUur“.";
  @override
  String get contractUurWel =>
      "Rakendus laadib iga päev sinu piirkonna tunnihinnad ja ütleb, millal su seadmed kõige odavamalt töötavad.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Sinu telefoni kell on vale. Pane aeg telefoni seadetes automaatseks, siis on rakenduse ajad õiged.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Õhtune teade jäi viimastel päevadel ${_plural(n, one: 'ühe korra', other: '$n korda')} tulemata. Sageli peatab telefon aku säästmiseks rakenduse.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Töötab, kui teated on sees ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (masina kell veel keeramata? Siis $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Selgitus: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "See arv käib su varasema elukoha kohta ega lähe siin arvesse. Kui tead, kui palju su paneelid siin aastas tootsid, sisesta see.";
  @override
  String get wegVervangVraag =>
      "Selle reisi oled juba planeerinud. Kas soovid selle uuega asendada?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Sinu plaani ei õnnestunud praegu koostada. Põhjus ei ole internetiühenduses. Proovi uuesti.";
  @override
  String get autoNietMorgen =>
      "Auto: homme pole laadimiseks piisavalt päikest. Laadi, millal sulle sobib.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Sinu aku: homme õhtul ${approxKwh(kwh)}${ochtend ? ', jätkub hommikuni' : tot == null ? '' : ', jätkub kuni ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: homme õhtul akust, alates $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Homme kehtib kogu päeva sinu madalam tariif. Kellaaeg pole oluline.';
  @override
  String get frSeizoenUren =>
      'Prantsusmaal võivad sinu odavad tunnid suvel ja talvel erineda. Kontrolli neid arvelt, kui hooaeg vahetub (1. aprill ja 1. november).';
  @override
  String get landVraagPerioden =>
      'Kas su arvel on P1, P2 ja P3 jaoks erinev kWh hind?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'täna $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Päeva- ja öötariif";
  @override
  String get tariefTijdvakken => "Ajast sõltuv tariif";
  @override
  String get tariefNachtLaag => "Eriti soodne öötariif";
  @override
  String get tariefMiddag => "Soodsad keskpäevatunnid";
  @override
  String get tariefNetUren => "Võrgutasu kellaaja järgi";
  @override
  String get salderenNaam => "netoarveldus";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Lunasta kood';
  @override
  String get huisTeGroot =>
      'Jagamiseks on liiga palju. Su pere ei näe praegu selle telefoni uusi käivitusi. Proovi hiljem uuesti.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "Kell $tijd sisestasid taseme: umbes $kwh\u00A0kWh. Sellest alates arvestab rakendus sellega.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "Kell $tijd näitas sinu ühendatud aku umbes $kwh\u00A0kWh. Sellest alates arvestab rakendus sellega.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Parim hetk sinu seadmete jaoks: oma päikesega või odavatel tundidel."
          : zon
              ? "Parim hetk sinu seadmete jaoks: oma päikesega."
              : "Parim hetk sinu seadmete jaoks: odavatel tundidel.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag võib pesu saada ${approxKwh(kwhDag)} oma päikest, ${isToday ? 'täna' : 'homme'} ${approxKwh(kwhNu)}. ${isToday ? 'Täna' : 'Homme'} pole sinu seadmetele head päikselist hetke, sel päeval tõenäoliselt on.";
  @override
  String get regelNaVensterZon =>
      "See ei mahu enam päeva kõige päikselisemasse ossa. Pärast seda katab päike veel suure osa programmist; kui palju, on kirjas eespool.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Millal sisse lülitada?";
  @override
  String get inAgendaBestand =>
      "Jaga kalendrifailina";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'See võrdlus on veidi sinu enda lepingu kasuks: rakendus pani need käivitused just selle lepingu odavatesse tundidesse.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Kellaajad on kodu kella järgi.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Tingimused või privaatsuspoliitika on muutunud. Need leiad siit: $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Jaga odavaid tunde (nt printimiseks)";
  @override
  String get koelkastTitel =>
      "Odavad tunnid järgmiseks 7 päevaks";
  @override
  String get koelkastVoet =>
      "Sinu elektrilepingu kindlad tunnid. SunMomentist.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Tänased tunnihinnad puuduvad. Kontrolli internetiühendust ja proovi uuesti.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Vali kõigepealt oma riik.";
  @override
  String get adStekkerTelt =>
      "Ka pistikpaneelid loevad.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Sinu koha ilma jaoks. Ei aadressi ega GPS-i: piisab lähedal asuvast kohast.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Lülitad seadme sisse? Puuduta siis „$timer“ või „$aan“. Siis läheb see siin arvesse.';
  @override
  String get dagenWeerLanger =>
      'Päevad lähevad juba jälle pikemaks.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "See arv käib su varasemate paneelide kohta ega lähe praegu arvesse. Kui tead, kui palju praegused paneelid aastas toodavad, sisesta see.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Ka varasemad korrad arvestatakse sinu tänaste hindadega. Kui hinnad muutuvad, muutub ka see summa.";
  // GROUP-M end
  // GROUP-L agent (cycle 3, angles 111–120: household and social,
  // 17 November 2026, internal notes).
  @override
  String wachtVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Jäta masinad ${isTomorrow ? 'homseks' : _weekdagKs(weekday)}: '
      'siis on rohkem päikest, umbes kella $venster '
      '(${onzeker ? 'veel ebakindel' : 'hinnang'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Tõenäoliselt ei tule '
      '${isToday ? 'lähipäevadel' : 'pärast homset'} märgatavalt päikesepaistelisemat päeva. '
      'Kui see ei saa oodata, on ${isToday ? 'täna' : 'homme'} umbes kella '
      '$venster sinu parim võimalus (osaliselt oma päikeseenergia).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) => 'Oota ${const ['esmaspäevani', 'teisipäevani', 'kolmapäevani', 'neljapäevani', 'reedeni', 'laupäevani', 'pühapäevani'][weekday - 1]}${onzeker ? ' (veel ebakindel)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Parim päev sinu seadmetele: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Salvestamine ei õnnestunud. Kas su telefon on täis? Vabasta veidi ruumi ja proovi uuesti.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'kell $van kuni $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Aitäh. Prognoos jääb samaks.";
  @override
  String get terugbetaaldBewaard => "Sinu seaded ja logi jäävad alles.";
  @override
  String allesWissenBewaar(String knop) =>
      "Seda ei saa tagasi võtta. Kas tahad oma andmed alles jätta? Siis puuduta kõigepealt „$knop“.";
  @override
  String allesWissenHuizen(String namen) =>
      "Ka sinu teised majad kustutatakse: $namen.";
  @override
  String get allesWissenHuishouden =>
      "See telefon lahkub ka sinu perest. Teised jäävad oma andmetega.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Kas soovid teateid edasi saada? Puuduta seda teadet või ava rakendus. Muidu teated lõpevad iseenesest.";
  @override
  String get laatsteVoorStilLente =>
      "Pärast seda saad kõige rohkem ühe teate, kui päike on kevadel tagasi.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Su akud on ${percent(a)} ja ${percent(b)} täis.";
  @override
  String get kanaalLopend =>
      "Käimasolevad programmid";
  @override
  String get kanaalLopendUitleg =>
      "Millal seade valmis saab, kui see töötab";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam valmis umbes kell $tijd";
  @override
  String get snelWanneerKort =>
      "Millal?";
  @override
  String get snelWanneerLang =>
      "Pesumasin: millal?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Seaded → Aku → Rakenduste käivitamine → SunMoment → lülita „Halda automaatselt“ välja ja kõik lülitid sisse.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Seaded → Rakendused → SunMoment → Rakenduse akukasutus → vali „Piiranguteta“.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Seaded → Aku → Energiasäästu seaded → Rakenduste akuhaldus → SunMoment → lülita „Luba taustategevus“ sisse.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Hoia SunMomenti ikooni all → Rakenduse teave → Aku → Aku optimeerimine → vali „Pole optimeeritud“.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Mida saad teha";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Võrdle oma hinda pakkumisega, kus on odavad tunnid. Sinu enda numbritega.";
  @override
  String get eenPrijsTipsUitleg =>
      "Nii kasutad vähem elektrit. Koos allikaga.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Ainult proov: sinu seaded jäävad samaks.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Rakendus ei saa seda faili lugeda. Vali fail, mille SunMoment lõi (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Pühapäev: nädala parim pesupäev";
  @override
  String get weekKeuzeUitleg =>
      "Üks teade pühapäeva õhtul, ainult siis, kui üks päev on selgelt päikesepaistelisem.";
  @override
  String get kanaalOverzicht =>
      "Ülevaated";
  @override
  String get kanaalOverzichtUitleg =>
      "Pühapäeva õhtul: nädala parim pesupäev. Kuu 1. päeval: sinu eelmine kuu oma päikeseenergiaga.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Eile: oodatud $verwacht, tegelikult $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Eile ootas rakendus $verwacht. Kui palju su paneelid tegelikult andsid, rakendus ei tea.";
  @override
  String get recordSindsBegin =>
      "Prognoosi järgi kõige päikesepaistelisem päev sellest ajast, kui rakendust kasutad.";
  @override
  String recordSinds(String datum) =>
      "Prognoosi järgi kõige päikesepaistelisem päev alates ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Teade madala hinna korral";
  @override
  String get prijsMeldingUitleg =>
      "Kõige rohkem üks päevas, ainult päeval.";
  @override
  String get prijsMeldingNegatief =>
      "Börsihind alla 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Sinu hind alla $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Sisesta oma hind kWh kohta, siis saad valida ka oma piiri.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Börsihind alla 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Kui palju sa siis maksad, sõltub su lepingust.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Madal hind: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Sinu hind on siis alla $grens\u00A0kWh kohta, koos sinu sisestatud maksude ja müüja marginaaliga.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Su telefon ei saanud praegu arvesti võtit salvestada. Proovi natukese aja pärast uuesti.";
  @override
  String get nietBewaard =>
      "Su telefon ei saanud seda praegu salvestada. Proovi hetke pärast uuesti.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Sinu aku ei saa täna peaaegu üldse päikest.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Õnnestus: su paneelid annavad praegu $kw\u00A0kW.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Kontroll: kas rakenduse reeglid on veel õiged? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Kontroll: millised ühendatavad kaubamärgid on ajutiselt väljas? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Reeglid sinu elukohas";
  @override
  String get regelsUitleg =>
      "Need reeglid kehtivad sinu asukohas. Iga reegli juures näed allikat ja millal me seda kontrollisime.";
  @override
  String get regelsGeen =>
      "Rakendusel pole sinu asukoha jaoks oma reegleid. See arvutab sellega, mida ise sisestad.";
  @override
  String get regelsVerouderd =>
      "Mõnda sinu asukoha reeglit pole ammu üle vaadatud. Need tulevad tagasi pärast rakenduse uuendust.";
  @override
  String get regelBesparing =>
      "Kui palju säästab kWh oma päikest";
  @override
  String get regelRegeling =>
      "Võrku müümise kord";
  @override
  String get regelOudeRegeling =>
      "Vana võrku müümise kord";
  @override
  String get regelPiek =>
      "Võrgutasu sinu suurimalt tarbimiselt";
  @override
  String get regelSpitsuren =>
      "Võrgu tipptunnid";
  @override
  String get regelStekker =>
      "Pistikpaneelid";
  @override
  String get regelFeestdagen =>
      "Pühad soodsama hinnaga";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Selle aasta nimekirja pole veel avaldatud. Seni loeb rakendus püha tavaliseks tööpäevaks.";
  @override
  String regelTarief(String naam) =>
      "Tariif $naam";
  @override
  String regelNagekeken(String datum) =>
      "Kontrollitud $datum";
  @override
  String get regelStatusGeldt =>
      'Kehtib praegu';
  @override
  String get regelStatusBesloten =>
      'Otsustatud, veel ei kehti';
  @override
  String regelVanaf(String datum) =>
      "Kehtib alates $datum";
  @override
  String get regelKloptNiet =>
      "Kas see pole õige?";
  @override
  String regelFeedback(String id) =>
      "Reegel $id pole õige.\nMis on teisiti?\nKas tead ametlikku allikat? Pane link siia:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Sinu arvesti mõõdetud soovitatud tundidel: $kwh sinu oma päikesest.";
  @override
  String get gemetenAlleenOpen =>
      "Mõõdetud ainult siis, kui vaade „Täna“ oli avatud. Ülal olev hinnang arvestab kõiki tunde.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Juba nädal vähe päikest. Kui tuleb päikeseline päev, näed seda siin.";
  @override
  String stekkerMinderDan(int watts) =>
      "Siin peab su komplekt andma kokku alla $watts\u00A0W.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Su telefon ei saanud praegu arvesti võtit lugeda. Proovi natukese aja pärast uuesti: ühendus jääb alles.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Siin ei tohi paneele pistikuga pistikupessa ühendada. Ainult volitatud elektrik tohib need püsivalt ühendada.";
  @override
  String get stekkerRegelsOnbekend =>
      "Me ei tea sinu riigi rõdupaneelide reegleid. Kui palju vatte on lubatud ja kas tohid komplekti ise pistikupessa ühendada, on riigiti erinev. Kontrolli enne ühendamist kohalikke reegleid.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Kas sinu Shellyl on parool? Siis ei saa rakendus seda praegu lugeda. Jäta parool sisse.";
  @override
  String get koppelStapHuawei =>
      "Palu paigaldajal lülitada Huawei donglis või inverteris sisse Modbus TCP. Rakendus ainult loeb.";
  @override
  String get koppelStapSungrow =>
      "Palu paigaldajal lülitada sinu Sungrow WiNet-S-is sisse Modbus TCP või kasuta inverteri LAN-porti. Sisesta siia IP-aadress.";
  @override
  String get koppelStapOpenDtu =>
      "Jäta OpenDTU turvaseadetes lugemine ilma paroolita sisse.";
  @override
  String get koppelStapApsystems =>
      "Lülita rakenduses AP EasyPower sisse kohalik režiim. Rakendus loeb pordi 8050 kaudu.";
  @override
  String get koppelStapMarstek =>
      "Lülita Marsteki rakenduses sisse Open API. Kui see ei õnnestu, küsi Marsteki toelt. Kirjuta siia oma aku IP-aadress.";
  @override
  String get koppelStapHomey =>
      "Lülita Homey rakenduses oma Energy Dongle'i seadetes sisse kohalik API. Seal on ka IP-aadress. Rakendus loeb ainult krüpteerimata arvestit, nagu Hollandis ja Belgias.";
  @override
  String get koppelStapSparky =>
      "Kohalik API on sees alates püsivarast 95 (Flint: 105). Seda saab kontrollida Chargee rakenduses: Profile → My House → Local API. Rakendus loeb ainult krüpteerimata arvestit, nagu Hollandis ja Belgias.";
  @override
  String get koppelStapSmartGateways =>
      "Ühenda lüüs oma wifiga nii, nagu Smart Gatewaysi juhend ütleb. Sisesta siia lüüsi IP-aadress; leiad selle oma ruuterist. Rakendus loeb porti 82.";
  @override
  String get koppelStapEcoTracker =>
      "Sisesta siia oma EcoTrackeri IP-aadress; leiad selle oma ruuterist. Ühendust pole? Vaata everHome'i rakendusest, kas Lokaler HTTP-Server on sees.";
  @override
  String get aqKoppelStapAdres =>
      "Sisesta siia seadme IP-aadress; leiad selle oma ruuterist. Rakendus ainult loeb.";
  @override
  String get aqKoppelStapGoEController =>
      "Lülita go-e rakenduses sisse oma Controlleri kohalik HTTP API v2. Sisesta siia Controlleri IP-aadress. Rakendus loeb ainult võrku ja paneele.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Sisesta oma SmartEVSE IP-aadress. Rakendus loeb arvestit, mille nimi menüüs on EV METER; kui see on Disabled, pole võimsust lugeda.";
  @override
  String aqKoppelMenu(String pad) =>
      "Tootja menüüs: $pad. Teises keeles võib nimi olla teine.";
  @override
  String get koppelStapEvcc =>
      "Sisesta siia selle seadme IP-aadress, millel evcc töötab; leiad selle oma ruuterist. Rakendus loeb evcc-st sinu koduakut, paneele ja seda, mida sinu laadija praegu laeb, port 7070. See ei juhi midagi. Kui evcc-l on võrguarvesti, loeb rakendus ka seda, mida see mõõdab.";
  @override
  String get koppelStapIammeter =>
      "Ühenda oma IAMMETER oma wifiga. Sisesta siia selle IP-aadress; leiad selle oma ruuterist. Rakendus loeb ainult võimsust, ilma IAMMETERi pilveta.";
  @override
  String get koppelStapIotawatt =>
      "Pane IoTaWattis oma liitumise seeriale nimeks Grid ja paneelide seeriale Solar. Lülita Gridi juures sisse „Allow negative values“, et rakendus näeks, millal sa võrku annad. Kas sinu IoTaWattil on parool? Siis ei saa rakendus seda praegu lugeda. Jäta parool alles.";
  @override
  String get koppelStapEchonet =>
      "Sisesta siia oma HEMS-kontrolleri, koduaku või inverteri IP-aadress; leiad selle oma ruuterist. Rakendus küsib ECHONET Lite'i kaudu, mida sinu paneelid, koduaku ja arvesti praegu teevad. See ei juhi midagi.";
  @override
  String get koppelStapAmsReader =>
      "Anna oma AMS readerile ruuteris püsiv aadress ja sisesta see IP-aadress siia. Rakendus loeb võimsust otse lugejast, ilma pilveta. Lugeja parool võib sisse jääda.";
  @override
  String get koppelShellyKanalen =>
      "Liida kõik kanalid";
  @override
  String get koppelShellyKanalenHulp =>
      "Sinu Shellyl on mitu kanalit. Kas need mõõdavad koos kogu maja? Lülita see sisse. Kas mõni kanal mõõdab ainult paneele või üht seadet? Jäta see välja.";
  @override
  String get koppelTekenOm =>
      "Vaheta pluss ja miinus";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Ost on seotud sinu Apple'i kontoga. Pereliige, kellel on oma konto, peab ise ostma.";
  @override
  String get koopAccountGoogle =>
      "Ost on seotud sinu Google'i kontoga. Pereliige, kellel on oma konto, peab ise ostma.";
  @override
  String get geldTerugIos =>
      "Pole rahul? Saad Apple'ilt raha tagasi küsida: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Prooviaeg pole veel alanud · ava SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Ühenda oma arvesti või inverter (proov)';
  @override
  String get koppelProefUitleg =>
      'Uus: rakendus ainult loeb, sinu enda wifis. Testiaruanne aitab meid.';
  @override
  String get koppelStuurVerslag =>
      'Saada testiaruanne';
  @override
  String get koppelVerslagVraag =>
      'Toimib. Kas tahad meid aidata? Saada lühike testiaruanne. Selles pole aadressi ega seerianumbrit.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (hinnang)';
  @override
  String get heleDagUren => 'kogu päeva';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Sinu elekter on kindlatel tundidel odavam. Ilma rakenduseta töötab seade sageli just neil odavatel tundidel. Seepärast pole siin summat. Sisesta jaotises $instellingen → $stroomEnPrijs oma tundide hinnad kWh kohta; siis arvutab rakendus summa välja.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Paneelid lume all";
  @override
  String get sneeuwUitleg =>
      "Täna ei arvesta rakendus päikesega. Seda päeva ei võta rakendus arvesse, kui õpib su paneelide toodangut tundma.";
  @override
  String get sneeuwGezet =>
      "Paneelid lume all: täna ei arvesta rakendus päikesega.";
  @override
  String get buurDelen => "Räägi sellest naabrile, kellel on paneelid";
  @override
  String get buurTekst =>
      "SunMoment ütleb, millal pesumasin ja nõudepesumasin kõige paremini oma päikeseenergiaga käivad.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Praegu $kw\u00A0kW üle.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Eelmisel nädalal: ${_plural(n, one: 'üks kord', other: '$n korda')} oma päikesega.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Arvesti";
  @override
  String get koppelGroepOmvormer =>
      "Inverter";
  @override
  String get koppelGroepBatterij =>
      "Aku";
  @override
  String get koppelBatterijViaOmvormer =>
      "Kas su aku on ühendatud inverteriga (näiteks BYD)? Siis ühenda inverter. See näitab ka akut.";
  @override
  String get koppelIpNakijken =>
      "Kontrolli ka, kas IP-aadress on õige. Leiad selle ruuterist või seadme rakendusest.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Ei vasta, kuigi sinu teine seade vastab. Kas see on sisse lülitatud või andis ruuter sellele teise IP-aadressi?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "NB: seadme enda kella järgi on see mõõtmine kellaajast $tijd. Kas seade saab veel andmeid ja kas selle kell on õige?";
  @override
  String get koppelPoortDicht =>
      "Seade on olemas, aga ei lase rakendust sisse. Ühendus on ilmselt veel välja lülitatud.";
  @override
  String get koppelNacht =>
      "Praegu on pime. Mõned inverterid magavad siis ega vasta. Proovi päeval uuesti.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Uue API-ga (v2) P1-arvesti jaoks. Puuduta nuppu „Testi“. Seejärel vajuta P1-arvesti nuppu, kui rakendus seda palub.";
  @override
  String get koppelDrukKnop =>
      "Vajuta nüüd korraks oma P1-arvesti nuppu. Rakendus ootab.";
  @override
  String get koppelKnopTeLaat =>
      "Nuppu ei vajutatud. Puuduta uuesti nuppu „Testi“.";
  @override
  String get koppelCertFout =>
      "See seade ei suuda tõestada, et ta on päris HomeWizardi arvesti. Rakendus temaga ei suhtle.";
  @override
  String get koppelSleutelWeg =>
      "Rakendus ei tohi enam su arvestit lugeda. Puuduta nuppu „Testi“ ja vajuta uuesti nuppu.";
  @override
  String get koppelStapKostal =>
      "Palu paigaldajal lülitada sinu KOSTAL-inverteris sisse Modbus/SunSpec (TCP). Sisesta siia IP-aadress.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Ostu kohta lähemalt";
  @override
  String get liveMinderZon =>
      "Sinu paneelid annavad praegu oodatust vähem.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Sinu inverter teatab rikkest. Vaata selle enda rakendusest või helista paigaldajale.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Mida teeks koduaku?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "$size\u00A0kWh akuga: umbes ${oneOrRange(low, high)}\u00A0kWh päevas akust sinu koju järgmisel $n päeval.";
  @override
  String get batterijCheckGeen =>
      "Järgmistel päevadel jääb aku laadimiseks liiga vähe päikest üle.";
  @override
  String get batterijCheckUitleg =>
      "Hinnang ilmaennustuse ja tarbimise põhjal, millega rakendus arvestab (90% kasutatav, 89% kasutegur). Mitte ostusoovitus ega midagi tasuvusaja kohta.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Kilomeetritest";
  @override
  String get autoKmVeld =>
      "Kilomeetrid kahe laadimise vahel";
  @override
  String get autoVerbruikVeld =>
      "Sinu auto kulu (kWh 100\u00A0km kohta, on auto ekraanil)";
  @override
  String get autoTweeAutos =>
      "Kaks autot ühe laadija küljes? Liida kokku, mida nad laevad.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Nii näeb päev välja (näide)";
  @override
  String get voorbeeldLabel =>
      "Näide, mitte sinu kodu";
  @override
  String voorbeeldDag(String from, String to) =>
      "Päikeseline päev. Parim aeg sinu seadmetele on $from–$to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: lülita sisse kell $at";
  @override
  String get voorbeeldUitleg =>
      "Nii näeb välja vaade „Täna“. Pärast seadistamist arvestab rakendus sinu asukoha, paneelide ja seadmetega. Summasid näed alles oma andmetega.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Nutipistik (Shelly)";
  @override
  String get stekkerUitleg =>
      "Lülita seade sisse Shelly pistikuga oma wifis. Ainult siis, kui sina nuppu vajutad, mitte kunagi ise. Mitte kuivatile. Lase seadmel töötada ainult siis, kui see on ohutu. Töötab ainult seadmega, mis jätkab pärast voolukatkestust ise juba valitud programmiga. Proovi seda enne.";
  @override
  String stekkerAdres(String name) =>
      "Pistiku aadress: $name";
  @override
  String get stekkerKnop =>
      "Sisse pistikust";
  @override
  String get stekkerFout =>
      "Pistik ei vastanud. Lülita seade ise sisse.";
  @override
  String get stekkerWachtwoord =>
      "Pistiku parool (ainult kui oled selle määranud)";
  @override
  String get stekkerFoutWachtwoord =>
      "Pistik küsib parooli või on parool vale. Lülita seade ise sisse.";
  @override
  String get stekkerFoutGeweigerd =>
      "Pistik ei lülitu sisse: see on end ise kaitsnud (liiga suur võimsus, liiga kuum või pingeviga). Seade ei ole sees.";
  @override
  String stekkerTimer(int minutes) =>
      "Pistik on sees, kuid pistiku taimer lülitab selle $minutes min pärast ise välja. Kui su programm kestab kauem, lülita see taimer Shelly rakenduses välja.";
  @override
  String get stekkerFoutHttps =>
      "See pistik suhtleb ainult turvaliselt (HTTPS, nagu uued Shellyd). Rakendus ei oska seda iPhone'is ja iPadis veel. Lülita seade ise sisse.";
  @override
  String get stekkerFoutAnder =>
      "Sellel aadressil vastab teine seade kui varem. Midagi ei lülitatud sisse. Kui see on su uus pistik, sisesta aadress uuesti.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Muu SunSpec-inverter";
  @override
  String get koppelStapSma =>
      "Palu paigaldajal lülitada sinu SMA inverteris sisse Modbus. Pärast seda loeb rakendus ilma paroolita. Sisesta siia IP-aadress.";
  @override
  String get koppelStapSolarEdge =>
      "Palu paigaldajal lülitada sinu SolarEdge'i inverteris sisse Modbus TCP; see töötab ainult võrgukaabliga. Korraga saab ühenduda ainult üks seade. Rakendus proovib ise porte 1502 ja 502.";
  @override
  String get koppelStapSunSpec =>
      "Palu paigaldajal lülitada sisse Modbus TCP (SunSpec). Ütle, et rakendus ainult loeb.";
  @override
  String get koppelStapVictron =>
      "Victron GX-i ekraanil: Settings → Integrations → Modbus TCP Server → sisse. Vali ainult lugemine, kui saad seda valida.";
  @override
  String get koppelStapZendure =>
      "Lisa Zendure'i rakenduses HEMS ja sulge see uuesti. Nii lülitub kohalik API sisse.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Õnnestus: su aku on nüüd ${percent(pct)} täis.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Su aku saab täis umbes kell $tijd; lülita seadmed sisse pärast seda.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Ühenda arvesti või inverter";
  @override
  String get koppelIntro =>
      "Kas sinu wifis on nutiarvesti või inverter? Siis näitab rakendus, mida sa praegu tegelikult toodad. Ainult lugemine, ainult kodus.";
  @override
  String get koppelZoeken =>
      "Otsin arvesteid, mis end sinu wifis teada annavad…";
  @override
  String get koppelZoekOpnieuw =>
      "Otsi uuesti";
  @override
  String get koppelNietsGevonden =>
      "Ükski arvesti ei andnud end sinu wifis teada. Enamik kaubamärke seda ei tee: vali allpool oma kaubamärk.";
  @override
  String get koppelKiesMerk =>
      "Või vali oma kaubamärk";
  @override
  String get koppelIpAdres =>
      "IP-aadress";
  @override
  String get koppelIpHulp =>
      "Selle leiad ruuteri rakendusest või seadme väikselt ekraanilt. See näeb välja nagu 192.168.1.23.";
  @override
  String get koppelTest =>
      "Testi";
  @override
  String get koppelBewaar =>
      "Salvesta";
  @override
  String get koppelOntkoppel =>
      "Katkesta ühendus";
  @override
  String koppelLaatstGezien(String tijd) =>
      "viimati nähtud $tijd";
  @override
  String get koppelNogNietGezien =>
      "pole veel nähtud";
  @override
  String koppelGeluktTerug(String kw) =>
      "Õnnestus: arvesti ütleb, et annad praegu võrku $kw\u00A0kW.";
  @override
  String get koppelStapHomeAssistant =>
      "Loo Home Assistantis oma profiili → Turvalisus all pikaajaline juurdepääsutõend ja kleebi see allapoole. Sisesta oma Home Assistanti IP-aadress (port 8123). Rakendus loeb võrku, paneele ja akut nii, nagu sinu energiatöölaud neid tunneb. Loo selleks parem eraldi kasutaja ilma administraatori õigusteta.";
  @override
  String get koppelStapYouless =>
      "Sisesta oma YouLessi IP-aadress; leiad selle oma ruuterist. Rakendus loeb võimsust otse YouLessist, ilma pilveta. Kas sellel on parool? Siis ei saa rakendus seda lugeda, sest see ei logi sisse. Jäta parool sisse.";
  @override
  String get koppelStapEsphome =>
      "Sisesta oma SlimmeLezeri või muu ESPHome'i P1-lugeja IP-aadress. ESPHome'i veebiserver peab olema sees; SlimmeLezeril on see vaikimisi sees. Rakendus loeb ainult võimsust.";
  @override
  String get koppelStapPowerfox =>
      "Sisesta oma poweropti IP-aadress ja allapoole sildil olev seadme ID. Kohalik ühendus töötab ainult tasulise powerfox PRO teenuse ja püsivaraga v2.02.07 või uuem.";
  @override
  String get koppelStapWattwaechter =>
      "Sisesta oma WattWächteri IP-aadress. Kas lülitasid API turvalisuse sisse? Siis kleebi allapoole lugemistõend kohast Einstellungen → API-Sicherheit. Kui see ei näita võimsust, ava kõigepealt oma arvesti PIN-kood.";
  @override
  String get koppelStapSmaMeter =>
      "Sisesta oma SMA Energy Meteri või Sunny Home Manageri IP-aadress. Arvesti saadab oma näidud ise sinu võrku; ruuter peab multicasti läbi laskma.";
  @override
  String get koppelStapFritz =>
      "Sisesta oma FRITZ!Boxi IP-aadress (tavaliselt 192.168.178.1) ja FRITZ!Boxi kasutaja, kellel on Smart Home õigus; loo selleks parem eraldi kasutaja. Rakendus loeb ainult seda, mida sinu FRITZ!Smart Energy 250 mõõdab.";
  @override
  String get koppelStapTasmota =>
      "Sisesta oma Tasmota seadme IP-aadress. Nutipistiku puhul jäta Mõõteväärtus tühjaks. Arvesti IR-lugeja puhul sisesta nimi oma skriptist, näiteks SML.Power_curr. Kui sellel on veebiparool, sisesta see.";
  @override
  String get koppelStapGoodwe =>
      "Lülita SEMS+ rakenduses sisse Modbus TCP; inverter peab selleks olema internetis. Kui see ei õnnestu, palu abi paigaldajalt. Sisesta siia oma inverteri IP-aadress. Rakendus ainult loeb.";
  @override
  String get koppelStapAnker =>
      "Lülita Anker rakenduses kolmandate osapoolte seadetes (Three-Party Control) sisse Modbus TCP. Sisesta siia oma Solarbanki või Smart Meteri IP-aadress. Töötab Solarbank Maxi, XE ja 4 E5000 Proga, mitte Solarbank 1, 2 ega 3-ga.";
  @override
  String get koppelStapPeblar =>
      "Loo oma Peblari veebilehel täpsemates seadetes kohaliku API tõend ja kleebi see allapoole. Sisesta siia laadija IP-aadress. Püsivara 1.6 või uuem.";
  @override
  String get koppelStapGoE =>
      "Lülita go-e rakenduses sisse kohalik HTTP API v2. Sisesta siia oma laadija IP-aadress. Rakendus loeb ainult, kas auto laeb ja kui kiiresti.";
  @override
  String get koppelStapNrgkick =>
      "Lülita NRGkicki rakenduses sisse kohalik API. Sisesta siia IP-aadress. Kui määrasid API jaoks kasutajanime ja parooli, sisesta need.";
  @override
  String get koppelStapKebaP30 =>
      "Palu paigaldajal lülitada laadija sees DIP-lülitiga DSW1.3 sisse UDP-liides. Sisesta siia IP-aadress. Ära kasuta samal ajal Modbusi.";
  @override
  String get koppelStapKebaP40 =>
      "Lülita KEBA eMobility rakenduses sisse Modbus TCP. Sisesta siia oma laadija IP-aadress. Ära kasuta samal ajal UDP-liidest.";
  @override
  String get koppelStapCfos =>
      "Sisesta oma cFos Power Braini IP-aadress. Kui veebilehel on parool, sisesta kasutaja ja parool.";
  @override
  String get koppelStapWarp =>
      "Sisesta oma WARP-laadija IP-aadress. Rakendus loeb selle sisseehitatud arvestit; arvestita WARP ei anna võimsust.";
  @override
  String get koppelStapSessy =>
      "Sisesta oma Sessy IP-aadress ning donglile trükitud kasutajanimi ja parool. Rakendus loeb aku laetust ja võimsust.";
  @override
  String get koppelStapSessyP1 =>
      "Sisesta oma Sessy P1 dongli IP-aadress ning donglile trükitud kasutajanimi ja parool. Rakendus loeb, mida sa võrgust võtad ja võrku annad.";
  @override
  String get koppelStapFenecon =>
      "Sisesta oma FEMS-i IP-aadress. Lugemisliides kuulub FEMS-i juurde. Kas muutsid külalisparooli? Siis sisesta allapoole uus.";
  @override
  String get koppelStapIndevolt =>
      "Lülita Indevolti rakenduses sisse kohalik liides (HTTP). Sisesta siia oma aku IP-aadress.";
  @override
  String get koppelStapEcoflow =>
      "Lülita oma EcoFlow STREAMi jaoks sisse Modbus TCP, nagu EcoFlow seda kirjeldab. Sisesta siia oma süsteemi põhiseadme IP-aadress. Rakendus ainult loeb.";
  @override
  String get koppelStapBluetti =>
      "Lülita oma BLUETTI veebilehel sisse Modbus TCP. Sisesta siia IP-aadress. Rakendus ainult loeb.";
  @override
  String get koppelStapBluettiMeter =>
      "Lülita oma BLUETTI S Meteri veebilehel sisse Modbus TCP. Sisesta siia IP-aadress. Rakendus ainult loeb.";
  @override
  String get koppelStapHomevolt =>
      "Palu Tibberi toel lülitada sisse sinu Homevolti kohalik liides. Seejärel sisesta siia oma Homevolti IP-aadress ja veebilehe parool.";
  @override
  String get koppelWaaromInstallateur =>
      "Miks paigaldaja kaudu?";
  @override
  String get koppelWaaromZo =>
      "Miks see vajalik on?";
  @override
  String get koppelWaaromSma =>
      "Modbus on SMA-l tehasest välja lülitatud. Sisse saab selle lülitada ainult paigaldaja sisselogimisega, samas menüüs kui võrguseaded, mida SMA kaitseb lisaks Grid Guardi koodiga. Seepärast teeb seda sinu paigaldaja. Pärast seda loeb rakendus ilma paroolita.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec on sinu KOSTALi täpsemates seadetes. Need ei ole omanikule avatud: paigaldajana sisselogimiseks on vaja paigaldaja hoolduskoodi. Pärast seda loeb rakendus ilma paroolita.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP on tehasest välja lülitatud. See lülitatakse sisse paigaldajate rakenduses SolarEdge Go, inverteri kasutuselevõtu menüüs. Seepärast küsid seda oma paigaldajalt.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Hea teada: SolarEdge'i inverter lubab korraga ainult ühte Modbusi ühendust ja ainult võrgukaabliga. Kui koduaku, energiahaldur, evcc või mõni muu rakendus seda ühendust juba kasutab, saab ühenduda ainult üks kahest: rakendus või see süsteem. Rakendus ütleb siis, et inverter ei ole kättesaadav. Sel juhul ühenda parem see süsteem (rakendus loeb ka evcc-d ja Home Assistanti) või eraldi arvesti, näiteks P1 või Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Modbus TCP port 502 on WiNet-S-is tehasest välja lülitatud ja Sungrow soovitab sisse lülitada ainult seda, mida vaja. Sungrow ei ütle, kas omanik tohib seda ise teha; sinu paigaldaja saab.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP lülitatakse sisse rakenduses SEMS+. GoodWe ei ütle, kas see käib tavalise omaniku kontoga. Kui sul ei õnnestu, saab seda teha sinu paigaldaja. Rakendus ainult loeb.";
  @override
  String get koppelWaaromKebaP30 =>
      "DIP-lüliti asub laadija sees. Selleni jõudmiseks tuleb korpus avada ja selle taga on võrgupinge. See on elektriku töö: ära ava laadijat ise.";
  @override
  String get koppelWaaromHomevolt =>
      "Homevolti kohalik liides on tehasest välja lülitatud. Ainult Tibberi tugi saab selle sisse lülitada; nad kontrollivad enne, kas see sinu aku puhul käib. Pärast seda määrad ise parooli oma Homevolti veebilehele.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox avab poweropti kohaliku liidese ainult tasulise PRO teenusega. Ilma PRO-ta ei saa rakendus sinu poweroptit lugeda, isegi õige seadme ID-ga mitte.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Rakendus ainult loeb. Kui tõend on eraldi kasutajalt ilma administraatori õigusteta, ei saa rakendus rohkem ligipääsu kui vaja. Kui tahad lõpetada, kustuta see tõend või kasutaja Home Assistantis.";
  @override
  String get koppelGroepMeterUitleg =>
      "Ütleb rakendusele, mida sa praegu võrku annad või võrgust võtad.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Ütleb rakendusele, mida su paneelid praegu toodavad.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Ütleb rakendusele, kui täis su aku on.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Ütleb rakendusele, kas su auto praegu laeb.";
  @override
  String get koppelZoekMerk =>
      "Otsi oma marki";
  @override
  String get koppelZoekGeen =>
      "Marki ei leitud.";
  @override
  String get koppelZoekViaHub =>
      "Sinu marki pole loendis? Kui kasutad evcc-d või Home Assistanti, ühenda parem see: need loevad palju teisi marke.";
  @override
  String get koppelGHomeWizardVraag =>
      "Kas sul on HomeWizardi arvesti või Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Rakendus ei saa HomeWizardi seadmeid otse lugeda. Kas loed oma HomeWizardit juba enda Home Assistantis või evcc-s? Siis ühenda see: rakendus loeb sinu arvestit sealt.";
  @override
  String get koppelGHomeWizardAndere =>
      "Või ühenda mõni muu P1-lugeja, mida rakendus tunneb:";
  @override
  String get koppelKlaarToken =>
      "Hoia valmis: IP-aadress ja tõend.";
  @override
  String get koppelKlaarWachtwoord =>
      "Hoia valmis: IP-aadress ja parool.";
  @override
  String get koppelKlaarLogin =>
      "Hoia valmis: IP-aadress, kasutajanimi ja parool.";
  @override
  String get koppelKlaarApparaatId =>
      "Hoia valmis: IP-aadress ja sildil olev seadme ID.";
  @override
  String get koppelVraagModbusAan =>
      "Küsi oma paigaldajalt, kas Modbus TCP on sisse lülitatud.";
  @override
  String get koppelSolarEdgeBezet =>
      "Kas mõni teine süsteem kasutab Modbusi ühendust juba? Sinu SolarEdge lubab korraga ainult ühte ja ainult võrgukaabliga.";
  @override
  String get koppelStapKostalKsem =>
      "Lülita oma KOSTAL Smart Energy Meteri veebilehel Modbusi juures sisse „TCP Slave“ ja salvesta seaded. Kui sul ei õnnestu, küsi oma paigaldajalt. Sisesta siia oma KSEMi IP-aadress. Rakendus ainult loeb. Jäta Modbusi krüpteerimine (TLS) välja; rakendus loeb pordist 502.";
  @override
  String get koppelStapNeurio =>
      "Sisesta oma Neurio anduri või Generac PWRview IP-aadress; leiad selle oma ruuterist. Rakendus loeb andurit sinu enda võrgus, ilma kontota.";
  @override
  String get koppelStapSolakon =>
      "Sinu Solakon ONE peab olema sinu võrgus ja Modbus TCP peab olema sisse lülitatud. Sisesta siia selle IP-aadress; leiad selle oma ruuterist. Elektrivõrku näeb rakendus ainult siis, kui Solakoni arvesti on ühendatud. Rakendus ainult loeb.";
  @override
  String get koppelStapSunEnergyXt =>
      "Lülita SunEnergyXT rakenduses sisse oma aku kohalik režiim. Sisesta siia oma aku IP-aadress; leiad selle SunEnergyXT rakendusest. Rakendus ainult kuulab ega saada akule midagi. Test võib kesta kuni 11 sekundit. Kuni kohalik režiim on sees, ei saa SunEnergyXT rakendus akut juhtida ja strateegia muutmine pilve kaudu on blokeeritud. Selle tühistamiseks lülita kohalik režiim uuesti välja.";
  @override
  String get koppelLoginFout =>
      "Seade ei võta parooli ega tõendit vastu. Kontrolli seda, sisesta see uuesti ja puuduta Testi.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Sinu FRITZ!Box blokeerib pärast vale parooli sisselogimise mõneks ajaks. Oota paar minutit, kontrolli parooli ja puuduta Testi.";
  @override
  String get koppelFritzStrooilicht =>
      "FRITZ!Smart Energy 250 näeb hajavalgust. Kontrolli, et see oleks arvesti optilise pordi peal otse ja kindlalt.";
  @override
  String get koppelFritzGeenWaarden =>
      "FRITZ!Smart Energy 250 ei saa praegu sinu arvestilt väärtusi. Kas see on arvesti optilise pordi peal? Proovi minuti pärast uuesti.";
  @override
  String get koppelSolakonMeter =>
      "Solakoni arvesti või voolutangid ühendatud";
  @override
  String get koppelStekkerVraag =>
      "Mis on selle pistiku taga? Rakendus kasutab pistikut ainult rõdupaneelide jaoks, mitte kunagi sinu võrguühendusena.";
  @override
  String get koppelStekkerBalkon =>
      "Rõdupaneelid";
  @override
  String get koppelStekkerAnders =>
      "Midagi muud";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Hea teada: seni kuni kohalik režiim on sees, ei saa sa akut enam SunEnergyXT rakendusega juhtida. Kui lülitad kohaliku režiimi uuesti välja, saad jälle, kuid siis ei saa see rakendus akut enam lugeda.";
  @override
  String get koppelStapMennekes =>
      "Palu paigaldajal lülitada sinu laadijas sisse Modbus TCP server energiahaldussüsteemide jaoks. Sisesta siia oma laadija IP-aadress. Töötab mudelitega AMTRON 4You 500 ja 4Business 700. Rakendus ainult loeb.";
  @override
  String get koppelWaaromMennekes =>
      "MENNEKESe lühijuhendi järgi võib laadija Modbus TCP serveri sisse lülitada ainult kvalifitseeritud elektrik. Seepärast palud seda oma paigaldajalt.";
  @override
  String get koppelStapSolarAssistant =>
      "SolarAssistanti kohalik API vajab kohalikku parooli: määra see menüüs „Configuration → Configure local access“. Sisesta siia oma SolarAssistanti IP-aadress ja kleebi allapoole oma SolarAssistanti tõend. Rakendus ainult loeb.";
  @override
  String get koppelStapSunStrong =>
      "Sisesta siia oma PVS5 või PVS6 IP-aadress; leiad selle oma ruuterist. Sisesta allapoole oma PVS-i seerianumber; see on rakenduses SunStrong Connect või sildil. Vajalik püsivara 2025.06 või uuem PVS6-l, 2025.11 või uuem PVS5-l. Rakendus ainult loeb.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong teeb sinu PVS-i kohaliku API parooli seerianumbrist. Rakendus arvutab selle ise seerianumbrist välja ega näita seda kunagi. Selles telefonis jääb alles ainult see parool, turvalises salvestusruumis; seerianumber mitte.";
  @override
  String get koppelStapBosch =>
      "Töötab Boschi, Buderuse ja IVT K 40 RF-iga (MX400), püsivara 15.00.01 või uuem. Sisesta siia lüüsi IP-aadress; leiad selle oma ruuterist. Sisesta allapoole lüüsi sildil olevad Login ja Pass. Vajuta lüüsil korraga 1 sekund nuppe WLAN ja Wireless (tuled vilguvad siniselt) ja puuduta 5 minuti jooksul nuppu „Testi“. Rakendus ainult loeb.";
  @override
  String get koppelWaaromBosch =>
      "Bosch küsib ühe korra sildil olevaid Login ja Pass andmeid ning nuppude vajutust: nii näitad, et pääsed lüüsi juurde. Rakendus kasutab sildil olevat parooli ühe korra tõendi saamiseks ega salvesta seda. Selles telefonis jääb alles ainult tõend, turvalises salvestusruumis.";
  @override
  String get koppelKlaarSerienummer =>
      "Hoia valmis: IP-aadress ja oma PVS-i seerianumber.";
  @override
  String get koppelKlaarLabel =>
      "Hoia valmis: IP-aadress ning lüüsi sildil olevad Login ja Pass. Vajutad ka kahte nuppu lüüsil.";
  @override
  String get koppelSerienummer =>
      "Seerianumber";
  @override
  String get koppelLabelLogin =>
      "Login (silt)";
  @override
  String get koppelLabelPass =>
      "Pass (silt)";
  @override
  String get koppelDrukKnoppen =>
      "Vajuta nüüd oma lüüsil korraga 1 sekund nuppe WLAN ja Wireless. Rakendus ootab.";
  @override
  String get koppelKnoppenTeLaat =>
      "Nuppe ei vajutatud. Puuduta uuesti nuppu „Testi“.";
  @override
  String get koppelCertAnders =>
      "See seade näitab teistsugust sertifikaati kui esimesel korral. Seepärast rakendus sellega ei ühendu. Kas vahetasid seadme välja? Eemalda see ja ühenda uuesti.";
  @override
  String get koppelGroepWarmtepomp =>
      "Soojuspump";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Ütleb rakendusele, kui palju su soojuspump praegu tarbib ja kui soe su boiler on.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Õnnestus: su soojuspump tarbib praegu $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Õnnestus: vesi su boileris on praegu $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Interneti kaudu, sinu enda võtmega";
  @override
  String get koppelGroepCloudUitleg =>
      "Kaubamärkidele, mida rakendus ei saa sinu wifis lugeda, või kui see ei õnnestu. Võtme teed ise oma kontol kaubamärgi juures.";
  @override
  String get koppelWerktViaInternet =>
      "Töötab interneti kaudu: rakendus loeb kaubamärgi serverit, mitte seadet sinu wifis.";
  @override
  String get koppelStapFoxEss =>
      "Logi sisse Fox ESS Cloudi. Loo oma isiklikus keskuses API haldamise all API-võti. Vali allpool server, kuhu sisse logid, ja kleebi võti. Rakendus ainult loeb, kõige rohkem kord minutis.";
  @override
  String get koppelStapSenec =>
      "Logi lehel developer.senec.com sisse oma SENEC-kontoga. Telli seal mõni toode; nii saad tellimusvõtme. Kleebi see allpool. Rakendus ainult loeb, kõige rohkem kord minutis.";
  @override
  String get koppelStapVictronVrm =>
      "Kas ühendus sinu GX-iga wifis ei tööta või pole sa kodus? Siis loo VRM-is access token ja kleebi see allpool. Rakendus ainult loeb, kõige rohkem kord minutis.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Andmed liiguvad $merk serverist otse sellesse telefoni, sinu enda võtmega. Vahel pole ühtegi meie serverit. Võti jääb ainult sellesse telefoni, selle turvalisse salvestusruumi. Tahad lõpetada? Katkesta ühendus siin või kustuta võti oma $merk kontol.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Hoia valmis: võti, mille teed ise oma $merk kontol.";
  @override
  String get koppelCloudSleutel =>
      "Sinu enda võti";
  @override
  String get koppelKiesInstallatie =>
      "Sul on VRM-is rohkem kui üks süsteem. Vali allpool, mida rakendus loeb; seda testitakse kohe.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Võti ei tööta (enam). Tee oma $merk kontol uus, kleebi see siia ja puuduta Testi.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oud asendatakse seadmega $nieuw. Rakendus loeb igast liigist ühte seadet.";
  @override
  String get koppelAdresKloptNiet =>
      "See aadress pole õige. See näeb välja umbes nii: 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Sinu võti töötab, kuid sinu $merk kontol pole ühtegi süsteemi. Tee võti kontol, mille juurde sinu süsteem kuulub.";
  @override
  String get koppelFoxServerNakijken =>
      "Kas valisid ülal serveri, kuhu sisse logid?";
  @override
  String get koppelViaInternetKort =>
      "interneti kaudu";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Võti kustutati sellest telefonist. Kustuta see ka oma $merk kontol.";
  @override
  String get koppelOntkoppelVraag =>
      "Kas katkestada ühendus?";
  @override
  String get koppelOntkoppelUitleg =>
      "Rakendus lõpetab lugemise ja kustutab võtme või parooli sellest telefonist. Saad hiljem uuesti ühendada.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Rakendus lõpetab lugemise. Saad hiljem uuesti ühendada.";
  @override
  String get koppelToonSleutel =>
      "Näita teksti";
  @override
  String get koppelVerbergSleutel =>
      "Peida tekst";
  @override
  String get koppelOpslaanVraag =>
      "Test õnnestus. Kas soovid selle seadme enne tagasiminekut salvestada?";
  @override
  String koppelGekoppeld(String label) =>
      "Ühendatud: $label. Rakendus näitab nüüd sinu tegelikke mõõtmisi.";
  @override
  String get koppelTestBezig =>
      "Testin…";
  @override
  String get koppelNietOpIphone =>
      "See kaubamärk ei tööta veel iPhone'is. Rakendus seda siin ei loe.";
  @override
  String get koppelIntroCloud =>
      "Ühenda oma arvesti, inverter, aku, laadija või soojuspump. Siis näitab rakendus, mida sa praegu tegelikult toodad ja kasutad. Rakendus ainult loeb: enamik kaubamärke sinu enda wifis, mõni interneti kaudu sinu enda võtmega.";
  @override
  String get koppelProefUitlegCloud =>
      "Uus: rakendus ainult loeb, sinu enda wifis või interneti kaudu sinu enda võtmega. Testiaruanne aitab meid.";
  @override
  String get koppelSerienummerKort =>
      "Sisesta oma PVS-i kogu seerianumber nagu sildil.";
  @override
  String get koppelGekoppeldKort =>
      "ühendatud";
  @override
  String koppelGeluktWatt(String w) =>
      "Õnnestus: arvesti näitab praegu $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Leitud kaubamärke: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Kaubamärgi server praegu ei vasta. Kas sul on internet? Proovi mõne minuti pärast uuesti.";
  @override
  String get onlineApparaatCloud =>
      "Sinu ühendatud seade, kaubamärgi serveri kaudu";
  @override
  String get onlineStuurtSleutel =>
      "Saadetud: sinu enda võti selle kaubamärgi jaoks. Tagasi: sinu seadme mõõtmised.";
  @override
  String get eigenPrijsTitel =>
      "Sinu oma elektrihind";
  @override
  String get eigenPrijsNiet =>
      "Sinu oma Tibberi kontoga";
  @override
  String get eigenPrijsUitleg =>
      "Kas sul on Tibberiga börsihinnaga leping? Siis logi sisse oma Tibberi kontoga. Rakendus planeerib siis sinu oma hinnaga iga veerandtunni kohta, kõik sees. See on beeta, ainult testversioonides.";
  @override
  String get eigenPrijsWaarom =>
      "Miks?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Hinnad lähevad Tibberist otse sellesse telefoni. Vahel ei ole meie serverit. Sinu sisselogimine jääb krüpteeritult sellesse telefoni. Tahad lõpetada? Puuduta siin Katkesta ühendus: rakendus kustutab siis sinu sisselogimise ja hinnad. Kui lülitad sisse seadmete võtmete krüpteeritud varunduse, läheb ka sinu sisselogimine varundusse, krüpteeritud sinu salafraasiga. Oma loa võtad täielikult tagasi oma Tibberi kontol.";
  @override
  String get eigenPrijsInloggen =>
      "Logi Tibberisse sisse";
  @override
  String get eigenPrijsPlakUitleg =>
      "Pärast sisselogimist jõuad SunMomenti lehele. Kopeeri selle lehe aadress ja kleebi see siia.";
  @override
  String get eigenPrijsPlakVeld =>
      "Aadress pärast sisselogimist";
  @override
  String get eigenPrijsKoppel =>
      "Ühenda";
  @override
  String get eigenPrijsGekoppeld =>
      "Ühendatud. Rakendus planeerib sinu oma hinnaga.";
  @override
  String get eigenPrijsBron =>
      "Allikas: Tibber (sinu oma leping)";
  @override
  String get eigenPrijsOntkoppel =>
      "Katkesta ühendus";
  @override
  String get eigenPrijsOpnieuw =>
      "Logi uuesti Tibberisse sisse, et oma hinda edasi kasutada.";
  @override
  String get eigenPrijsFout =>
      "Ühendamine ei õnnestunud. Logi uuesti sisse ja kleebi uus aadress.";
  @override
  String get eigenPrijsKiesHuis =>
      "Milline kodu?";
  @override
  String get eigenPrijsGeenHuis =>
      "Sinu Tibberi kontol pole ühtegi kodu.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Sinu enda hind on ${isToday ? "täna" : "homme"} $van–$tot alla nulli: siis saad kasutatud elektri eest raha. Mis niikuinii peab töötama, pane siis käima.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Sinu enda hind on praegu alla nulli, kuni $tot: saad kasutatud elektri eest raha. Mis niikuinii peab töötama, pane kohe käima.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Sinu hinnad on teada kuni $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Sinu tänased hinnad on teada. Homsed tulevad tavaliselt pärastlõuna jooksul.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Sinu tänased ja homsed hinnad on teada.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Tibberist pole veel hindu tulnud. Rakendus proovib hiljem uuesti.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Sinu Tibberi hind on valuutas $munt. Seda valuutat rakendus veel ei toeta, nii et see planeerib ilma sinu enda hinnata.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Sinu Tibberi hind on valuutas $munt, aga rakendus arvestab siin valuutas $hier. Seepärast planeerib see ilma sinu enda hinnata.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "See pole sisselogimise järel saadud aadress. Kopeeri SunMomenti lehe aadress ja kleebi see siia.";
  @override
  String get eigenPrijsGeweigerd =>
      "Sa ei andnud Tibberile luba. Midagi pole ühendatud.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber pole praegu kättesaadav. Proovi varsti sama aadressiga uuesti.";
  @override
  String get eigenPrijsPlakken =>
      "Kleebi";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Katkestada ühendus?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Rakendus kustutab sinu Tibberi sisselogimise ja hinnad sellest telefonist. Seejärel planeerib see jälle ilma sinu enda hinnata.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Hindadega allikast $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Allikas: $bron (sinu kodus)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Planeeri hindadega allikast $bron";
  @override
  String get thuisPrijsVoor =>
      "Rakendus planeerib siis nende hindadega, mitte tunnihindadega, mida ta ise toob.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Rakendus loeb sinu elektrihindu sinu enda wifis, otse allikast $bron. Need jäävad sellesse telefoni. Rakendus võtab hinna nii, nagu $bron selle annab. Kas maksud ja juurdehindlus puuduvad? Siis puuduvad need ka rakenduse summadest.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Rakendus küsib hindu allikast $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron ei anna hindu. Sea seal kõigepealt oma elektrihind.";
  @override
  String thuisPrijsVast(String bron) =>
      "$bron: hind on terve päeva sama. Hinna mõttes pole siis vahet, millal midagi sisse lülitad.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron küsib parooli. Siis ei saa rakendus hindu lugeda.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron pole praegu kättesaadav. Rakendus saab hindu lugeda ainult kodus, sinu enda wifis.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Rakendus ei oska lugeda vastust, mille andis $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron annab hinnad valuutas $munt. Selle valuutaga ei saa rakendus planeerida.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron annab hinnad valuutas $munt, aga rakendus arvestab siin valuutas $hier. Kontrolli, kas valuuta on seal õige.";
  @override
  String get thuisPrijsDagNiet =>
      "Selle päeva hindu pole veel selles telefonis.";
  @override
  String get thuisPrijsOpen =>
      "Ava rakendus kodus, oma enda wifis. Siis toob ta need ära.";
  @override
  String get onlineEigenPrijs =>
      "Sinu oma elektrihind, Tibberis";
  @override
  String get onlineStuurtEigenAccount =>
      "Saadetud: sinu oma Tibberi sisselogimine. Tagasi: sinu oma hinnad.";
  @override
  String get onlineViaInternet =>
      "Seade, mille ühendasid interneti kaudu oma võtmega, on selles loendis.";
  @override
  String get koppelGroepLaadpaal =>
      "Laadija";
  @override
  String koppelGeluktLaden(String kw) =>
      "Õnnestus: sinu laadija laeb praegu võimsusega $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Tõend";
  @override
  String get koppelSleutelHulp =>
      "Jääb ainult sellesse telefoni, selle turvalisse salvestusruumi.";
  @override
  String get koppelApparaatId =>
      "Seadme ID";
  @override
  String get koppelWachtwoord =>
      "Parool";
  @override
  String get koppelWachtwoordAlsAan =>
      "Parool (ainult kui see on sees)";
  @override
  String get koppelGebruiker =>
      "Kasutajanimi";
  @override
  String get koppelMeetwaarde =>
      "Mõõteväärtus";
  @override
  String get koppelMeetwaardeHulp =>
      "Nutipistiku puhul tühi. Arvestilugeja puhul näiteks SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Sisesta kõigepealt võti või parool.";
  @override
  String koppelGeluktAf(String kw) =>
      "Õnnestus: arvesti ütleb, et võtad praegu võrgust $kw\u00A0kW.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Õnnestus: inverter ütleb, et su paneelid annavad praegu $kw\u00A0kW.";
  @override
  String get koppelGelukt =>
      "Õnnestus: seade vastab.";
  @override
  String get koppelStapHomeWizard =>
      "Lülita HomeWizardi rakenduses oma P1-arvesti kohalik API sisse.";
  @override
  String get koppelStapFronius =>
      "Kas sul on Fronius GEN24? Ava inverteri veebileht, mine Side → Solar API ja lülita see sisse. Kui see ei õnnestu, küsi paigaldajalt.";
  @override
  String get koppelApiUit =>
      "Kohalik API on veel välja lülitatud.";
  @override
  String get koppelNietBereikbaar =>
      "Pole kättesaadav. Kas oled kodus oma wifis?";
  @override
  String get koppelToestemming =>
      "Kas rakendus tohib su koduvõrku kasutada? Lülita sisse Kohalik võrk: Seaded → SunMoment.";
  @override
  String get koppelOnbekend =>
      "See seade annab vastuse, mida rakendus ei tunne. Kas valitud mark on õige? Siis saada meile allolev testiaruanne.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'See seade küsib parooli. Rakendus ei logi sisse, seega ei saa see seadet praegu lugeda.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'See seade küsib parooli või tõendit. Sisesta see allpool ja puuduta uuesti Testi.';
  @override
  String get amKoppelBezet =>
      'Seade vastab, kuid teised rakendused loevad seda praegu. Proovi minuti pärast uuesti.';
  @override
  String get amKoppelMeterPin =>
      'Sinu WattWächter ei saa arvestilt veel võimsuse näitu. Kas see on arvesti optilise pordi peal? Kui see ikka midagi ei anna, ava esmalt arvesti PIN-kood.';
  @override
  String get amKoppelEsphomeNamen =>
      'Sinu ESPHome-lugejal pole andureid nimedega „Power Consumed“ ja „Power Produced“. Rakendus loeb ainult neid nimesid, nagu SlimmeLezeril.';
  @override
  String get amKoppelLocalNaam =>
      'Kas nimega ei õnnestu? Siis sisesta IP-aadress; leiad selle oma ruuterist.';
  @override
  String get amKoppelShellyGeenEm =>
      'Sellel Shellyl pole energiamõõtjat, mida rakendus loeb. Rakendus loeb neid: Shelly EM, 3EM, Pro 3EM, Pro EM ja EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Seade vastab, kuid ei saa praegu sinu arvestilt andmeid. Kas see on korralikult arvesti pordi küljes? Proovi minuti pärast uuesti.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant vastab, kuid sinu energiatöölaud ei tunne veel võrku, paneele ega akut. Seadista need seal ja puuduta uuesti Testi.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Rakendus ei leia seda väärtust sinu Tasmota seadmest. Seade annab: $paden. Sisesta üks neist välja Mõõteväärtus.';
  @override
  String get koppelGeenThuisAdres =>
      "See pole sinu enda wifi aadress. Rakendus ei saada sinna midagi.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Kodumasinad Home Connecti kaudu (beeta)";
  @override
  String get hcUitleg =>
      "Bosch, Siemens, Neff, Gaggenau ja Constructa jaoks. Rakendus näeb, millal su pesumasin, kuivati või nõudepesumasin valmis saab.";
  @override
  String get hcWaarom =>
      "Logid sisse Home Connecti enda lehel, oma brauseris. Rakendus ei näe kunagi su parooli. Võti jääb sellesse telefoni. Ainult kui lülitad sisse seadmete võtmete krüpteeritud varunduse, läheb see varundusse, krüpteeritud sinu salafraasiga. Rakendus käivitab midagi ainult siis, kui sina puudutad.";
  @override
  String get hcKoppel =>
      "Seo Home Connect";
  @override
  String get hcCodeUitleg =>
      "Logi sisse Home Connecti lehel. Kas see küsib koodi? Siis sisesta see kood:";
  @override
  String get hcOpenPagina =>
      "Ava leht";
  @override
  String get hcKopieerCode =>
      "Kopeeri kood";
  @override
  String get hcWachten =>
      "Ootan, kuni sisse logid…";
  @override
  String get hcVerlopen =>
      "Kood on aegunud. Proovi uuesti.";
  @override
  String get hcGeweigerd =>
      "Sa ei andnud luba. Midagi pole seotud.";
  @override
  String get hcGekoppeld =>
      "Seotud Home Connectiga.";
  @override
  String get hcGeenMachines =>
      "Home Connect ei näita ühtegi pesumasinat, kuivatit ega nõudepesumasinat.";
  @override
  String get hcKiesMachine =>
      "Mis masin see on?";
  @override
  String get hcNietGekozen =>
      "Veel valimata. Puuduta valimiseks.";
  @override
  String get hcOntkoppelVraag =>
      "Home Connecti võti kustutatakse sellest telefonist. Su masinad ei märka midagi. Sinu antud luba jääb Home Connectis kehtima, kuni sa selle seal tagasi võtad.";
  @override
  String hcKlaarOm(String tijd) =>
      "Valmis kell $tijd (su masina järgi)";
  @override
  String hcStartOm(String tijd) =>
      "Algab kell $tijd (su masina järgi)";
  @override
  String hcNaAdvies(String duur) =>
      "See on $duur hiljem, kui soovitame.";
  @override
  String hcVoorAdvies(String duur) =>
      "See on $duur enne soovitust.";
  @override
  String get hcZoalsAdvies =>
      "See on täpselt soovitus.";
  @override
  String get hcGeenEindtijd =>
      "Su masinal pole veel lõpuaega.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Sea lõpuajaks $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Sea algusajaks $tijd";
  @override
  String get hcBevestigTitel =>
      "Kas seadistada masin?";
  @override
  String hcBevestigEind(String tijd) =>
      "Su masin alustab valitud programmi hiljem ja on valmis kell $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Su nõudepesumasin alustab valitud programmi kell $tijd.";
  @override
  String get hcInstellen =>
      "Seadista";
  @override
  String get hcNietVerbonden =>
      "Su masin pole praegu Home Connectiga ühendatud.";
  @override
  String get hcBedieningUit =>
      "Lülita masinal sisse kaugjuhtimine.";
  @override
  String get hcStartUit =>
      "Lülita masinal sisse kaugkäivitus. See jääb sisse umbes 24\u00A0tunniks.";
  @override
  String get hcLokaalBezig =>
      "Keegi kasutab praegu masina nuppe. Proovi varsti uuesti.";
  @override
  String get hcNietKlaar =>
      "Su masin pole käivitamiseks valmis. Lülita see sisse ja sulge uks.";
  @override
  String get hcGeenProgramma =>
      "Vali kõigepealt masinal programm.";
  @override
  String get hcGelukt =>
      "Tehtud. Su masin on seadistatud.";
  @override
  String hcFout(String tekst) =>
      "Home Connect teatab: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect pole praegu kättesaadav. Proovi hiljem uuesti.";
  @override
  String get hcOpnieuwKoppelen =>
      "Sidumine ei tööta enam. Seo Home Connect uuesti.";
  @override
  String get hcVernieuw =>
      "Loe uuesti";
  @override
  String get hcStaatWacht =>
      "Sinu masin ootab nüüd algusaega.";
  @override
  String get hcStaatDraait =>
      "Sinu masin töötab nüüd.";
  @override
  String get hcGeenStarttijd =>
      "Sinu masin ei teata veel algusaega. Vaata masinalt, kas aeg on seatud.";
  @override
  String get hcNietInAccount =>
      "Seda masinat pole enam sinu Home Connecti kontol.";
  @override
  String hcVoegEerstToe(String machines) =>
      "Home Connectis: $machines. Lisa need esmalt rakenduses oma seadmete juurde.";
  @override
  String get hcOpslagSlot =>
      "Telefoni turvalist salvestust ei saa praegu lugeda. Ava telefoni lukk ja proovi uuesti.";
  @override
  String get hcOntkoppelTitel =>
      "Katkestada ühendus?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: su pesumasin, kuivati või nõudepesumasin (ainult testversioon)";
  @override
  String get onlineStuurtHomeConnect =>
      "Saadetud: su Home Connecti võti ja aeg, kui sa selle sead.";
  @override
  String liveOver(String kw) =>
      "Praegu $kw\u00A0kW üle: hea hetk midagi sisse lülitada.";
  @override
  String liveVanNet(String kw) =>
      "Praegu võtad võrgust $kw\u00A0kW.";
  @override
  String livePanelen(String kw) =>
      "Su paneelid annavad praegu $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Sinu auto laeb praegu võimsusega $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Sinu autod laevad praegu kokku võimsusega $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "See laadimine tuleb praegu võrgust, kallil tunnil.";
  @override
  String get liveWachtAlsHetKan =>
      "Sinu paneelid annavad praegu oodatust palju vähem. Oota, kui saad.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Praegu mõõdetud: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Su aku on ${percent(pct)} täis.";
  @override
  String get liveBatterijVol =>
      "Aku on täis: kõik, mille praegu sisse lülitad, töötab päikeseenergial.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Graafikud";
  @override
  String get grafiekStroom =>
      "Elekter";
  @override
  String get grafiekGisteren =>
      "Eile";
  @override
  String get grafiekZon =>
      "Päike, mõõdetud";
  @override
  String get grafiekZonVerwacht =>
      "Päike, oodatud";
  @override
  String get grafiekVanNet =>
      "Võrgust";
  @override
  String get grafiekNaarNet =>
      "Võrku";
  @override
  String get grafiekHuis =>
      "Maja";
  @override
  String get grafiekHuisUitleg =>
      "Maja on arvutatud: võrk pluss päike pluss aku.";
  @override
  String get grafiekBesteUren =>
      "Parimad tunnid";
  @override
  String get grafiekPrijzen =>
      "Elektri hinnad";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Kõrgem on kallim. Summasid näed, kui sisestad oma hinna kWh kohta.";
  @override
  String get grafiekPrijsOnderNul =>
      "Joone all on hind alla nulli.";
  @override
  String get grafiekBatterij =>
      "Aku";
  @override
  String get grafiekApparaten =>
      "Seadmed";
  @override
  String get grafiekAuto =>
      "Auto laadimine";
  @override
  String get grafiekWarmtepomp =>
      "Soojuspump";
  @override
  String get grafiekPerDag =>
      "Päeva kaupa";
  @override
  String get grafiek7Dagen =>
      "7 päeva";
  @override
  String get grafiek30Dagen =>
      "30 päeva";
  @override
  String get grafiekAlleenOpen =>
      "Mõõdetud ajal, kui rakendus oli lahti.";
  @override
  String get grafiekGeenMeting =>
      "Mõõdetud graafikud tulevad, kui ühendad arvesti, inverteri või aku.";
  @override
  String get grafiekNogNiets =>
      "Veel pole midagi näidata.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Päike: kõrgeim $kw kell $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Võrgust $vanNet, võrku $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Aku praegu $nu, madalaim $laag, kõrgeim $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: kõrgeim $kw, täna $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Päike $zon, võrgust $vanNet, võrku $naarNet.";
  @override
  String get grafiekNu =>
      "Nüüd";
  @override
  String get grafiekGoedkoopsteUur =>
      "Odavaim tund";
  @override
  String get grafiekDeelsGemeten =>
      "Osaliselt mõõdetud";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct omatarbeks";
  @override
  String get grafiekGemiddeldPerDag =>
      "Keskmiselt päevas";
  @override
  String get grafiekGemiddeld =>
      "Keskmine";
  @override
  String get grafiekSamenVandaag =>
      "Kokku täna";
  @override
  String get grafiekTotNu =>
      "Seni";
  @override
  String get grafiekNietGemeten =>
      "Mõõtmata";
  @override
  String get grafiekToonTabel =>
      "Näita tabelina";
  @override
  String get grafiekVerbergTabel =>
      "Peida tabel";
  @override
  String get grafiekKTijd =>
      "Aeg";
  @override
  String get grafiekKDag =>
      "Päev";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Mõõtis $bron kell $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Kuni sul on netoarveldus, ei too kellaaeg raha."
        : "Kuni sul on netoarveldus, on ise kasutamine väärt ainult müügikulu: ${approx(kosten)}\u00A0kWh kohta.";
    if (later == null || vanaf == null) return nu;
    return "$nu Alates $vanaf. aastast on ise kasutamine ${approx(later)}\u00A0kWh kohta rohkem väärt kui võrku andmine.";
  }
  @override
  String opDag(int weekday) => const ['esmaspäeval', 'teisipäeval', 'kolmapäeval', 'neljapäeval', 'reedel', 'laupäeval', 'pühapäeval'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Sinu telefon blokeerib SunMomenti teated.";
  @override
  String get betalingNogVerwerkt => "Sinu makset alles töödeldakse. See võib veidi aega võtta.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Sa ei pea uuesti maksma. Puuduta hiljem „$opnieuwKijken“.";
  @override
  String get opnieuwKijken => "Kontrolli uuesti";
  @override
  String get winkelBezig => "Töötlen, üks hetk…";
  @override
  String get terugbetaaldTekst => "Täisversioon on väljas: pood ei näita sinu ostu enam. Nii juhtub pärast tagasimakset või kui poodi on sisse logitud teise kontoga.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Täna pole kellaajal enam vahet.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Homme odav: $venster.";
  @override
  String get geenWeerbericht => "Ilmaprognoosi pole";
  @override
  String get geenWeerberichtTekst => "Kui see jälle töötab, näed oma hetke.";
  @override
  String get meldTochThuistijd => "Teavita ikkagi, kodu kellaaja järgi";
  @override
  String meldingenTijdThuis(String plaats) => "Teated tulevad koha $plaats kellaaja järgi.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Homsest alates jääb aku napiks. Parem pese pesu täna." : "Homsest alates jääb aku napiks.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Alates homsest: $woord kuni ${const ['esmaspäevani', 'teisipäevani', 'kolmapäevani', 'neljapäevani', 'reedeni', 'laupäevani', 'pühapäevani'][weekday - 1]}.";
  @override
  String get zonKomtNietOp => "Päike ei tõuse siin neil päevil.";
  @override
  String get gebruikGoedkopeUren => "Kasuta odavaid tunde.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Oota homseni." : "Oota ${const ['esmaspäevani', 'teisipäevani', 'kolmapäevani', 'neljapäevani', 'reedeni', 'laupäevani', 'pühapäevani'][weekday - 1]}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Peab täna olema? $venster." : "Peab homme olema? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen päeva tasuta, seejärel ühekordne makse, kui soovid.";
  @override
  String get kiesEerstPlaats => "Vali kõigepealt oma koht.";
  @override
  String get kiesPlaatsUitLijst => "Puuduta loendis oma kohta.";
  @override
  String get zonVoorbijVandaag => "Tänane päike on läbi.";
  @override
  String get zonnigsteUrenVoorbij => "Tänased kõige päikselisemad tunnid on läbi.";
  @override
  String nogGratis(int days) => _plural(days, one: 'Veel $days päev tasuta', other: 'Veel $days päeva tasuta');
  @override
  String get weerKort => "Ilm: Saksa ilmateenistus (DWD)";
  @override
  String get prijsRedenMinstDuur => "Odavaim sobiv aeg.";
  @override
  String get jaMeldHetMe => "Jah, anna mulle teada";
  @override
  String get eenPrijsAnders =>
      "Teine leping? Muuda siin.";
  @override
  String get alElders => "SunMoment on sul juba mujal?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Kõige odavam";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Kas sul on see tariif: $naam? Odav: $uren.";
  @override
  String get landVraagDureUren =>
      "Kas elekter maksab sinu jaoks kindlatel tundidel rohkem?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Homme vähem päikest.";
  @override
  String get rekenhulpTitel => "Kui palju on sinu oma elekter väärt?";
  @override
  String get rekenhulpUitleg => "Sisesta, mida maksab kWh võrgust ja mida saad kWh eest, mille võrku annad. Siis näed, mida on väärt kWh sinu oma katuselt.";
  @override
  String get zelfGebruikGeenWinst => "Sinu tariifiga ei säästa omatarbimine raha. Kellaaeg ei ole oluline.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Siin toob sinu päikeseelekter rohkem, kui sa selle võrku annad. Seepärast on sinu seadmed kõige odavamatel tundidel, mitte päikese ajal.";
  @override
  String get boilerOpPrijs =>
      "Boiler: lase tal soojendada kõige odavamatel tundidel, mitte päikese ajal. Sinu päikeseelekter toob rohkem, kui sa selle võrku annad.";
  @override
  String get zonGelijkPrijsTelt =>
      "Siin toob sinu päikeseelekter vähemalt sama palju, kui sa selle võrku annad. Seepärast on sinu seadmed kõige odavamatel tundidel, mitte päikese ajal.";
  @override
  String get boilerOpPrijsGelijk =>
      "Boiler: lase tal soojendada kõige odavamatel tundidel, mitte päikese ajal. Sinu päikeseelekter toob vähemalt sama palju, kui sa selle võrku annad.";
  @override
  String get zonAllesVerkocht =>
      "Kogu sinu päikeseelekter müüakse. Mida sa kodus kasutad, tuleb võrgust. Kellaaeg ei mõjuta sinu arvet.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Siin toob võrku antud elekter rohkem, kui võrguelekter maksab. Lülita oma seadmed pigem sisse siis, kui päike ei paista sinu paneelidele, näiteks pärast päikeseloojangut${rond == null ? '' : ' (umbes $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Pigem pärast päikeseloojangut';
  @override
  String autoMorgenZon(String kwh) =>
      "Homme annab su katus autole umbes $kwh\u00A0kWh. Lae täna öösel ainult nii palju, kui homme hommikul vaja on.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "elektrijalgratas", 'laptop' => "sülearvuti", 'phone' => "telefon või akupank", 'tools' => "tööriistade akud", 'mower' => "robotniiduk", _ => id };
  @override
  String get kleineApparatenVraag => "Mida sa meelsasti päikesevoolu abil laed?";
  @override
  String get kleineApparatenUitleg => "Vaade „Täna“ näitab siis, millal su paneelid selleks piisavalt annavad. Iga laadija võimsus on hinnang.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Kella $van kuni $tot annavad su paneelid piisavalt: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Rõdukomplekt";
  @override
  String get salderenKlopt => "Õige";
  @override
  String get salderenAnders => "Minul on teisiti";
  @override
  String get salderenToch => "Kas tahad siiski oma päikesega töötada?";
  @override
  String get salderenDagzinAan => "Näita parimat aega";
  @override
  String get huisgenootVraag => "Elad koos kellegagi? Ühenda tema telefon: siis näete mõlemad, mis juba töötab.";
  @override
  String get autoThuisVraag => "Millal on auto päeval kodus?";
  @override
  String get autoAlleenWeekend => "Ainult nädalavahetusel";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Täna vähe päikest. Parem päev: $dag." : "Homme vähe päikest. Parem päev: $dag.";
  @override
  String batterijNietGerekend(String waar) => "Arvutatud ilma koduakuta. On sul see olemas? Lisa see siin: $waar.";
  @override
  String salderenZin(String plaats) =>
      "Kohas $plaats on sul tavaliselt netoarveldus: mida võrku annad, see arvatakse maha sellest, mida võtad. Kellaaeg muudab siis sinu arvet vähe.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Millal soovid teada saada?';
  @override
  String get wanneerOchtend => 'Hommikul';
  @override
  String get wanneerAvond => 'Eelmisel õhtul';
  @override
  String get wanneerMoment => 'Kui on aeg';
  @override
  String get wanneerAllebei => 'Hommikul ja eelmisel õhtul';
  @override
  String get wanneerMomentUitleg => 'Teade tuleb, kui seade tuleb sisse lülitada.';
  @override
  String get kanaalDag => 'Päeva teade';
  @override
  String get kanaalDagUitleg => 'Parim hetk sinu seadmetele';
  @override
  String get stilVraag => 'Rakendus oli mõnda aega vaikselt, sest sa polnud seda vaadanud. Kas olid ära?';
  @override
  String get stilTerug => 'Jah, olen tagasi';
  @override
  String get stilGeen => 'Pigem ilma teadeteta';
  @override
  String get ietsAnders => 'Midagi muud?';
  @override
  String get balkonsetTelt => 'Ka rõdukomplekt loeb.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Täna vähe päikest. Odav: $venster.' : 'Homme vähe päikest. Odav: $venster.';
  @override
  String get proefVoorbijGrijs => 'Sinu prooviaeg on läbi. Täna ei jää sul midagi kahe silma vahele: päikest on vähe.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Päike $window.';
  @override
  String redenWisselend(String window) => 'Vahelduv pilvisus: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Seadistad hiljem? Vali seadistus, millega see käivitub umbes kell $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Lase sel käivituda umbes kell $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Kui sa ei tea, milline taimer su masinal on, ütleb rakendus, mis kell see tuleb käivitada.';
  @override
  String regelTimerAanname(String uren) =>
      'Rakendus eeldab taimerit, mis ulatub kõige rohkem $uren ette.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Veel';
  @override
  String get grpPlaatsPanelen => 'Asukoht ja paneelid';
  @override
  String get grpMeldingenThuis => 'Teated ja kodu';
  @override
  String get tipsTitel => 'Nõuanded';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Siin makstakse sinu päikeseelektri eest rohkem, kui võrguelekter maksab. Siis ei too ise kasutamine raha. Seepärast ei näita rakendus summat.';
  @override
  String get maandBlokken =>
      'Siin sõltub sinu hind sellest, kui palju elektrit sa kuus kasutad, mitte kellaajast.';
  @override
  String get gratisTot24Kwh =>
      'Nendel tundidel on tasuta kuni 24\u00A0kWh päevas. Sellest üle maksad teiste tundide odavaima hinna. Vaata oma lepingust.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Sul on veel netoarveldus kuni aastani $jaar. Seni muudab kellaaeg sinu arvet vähe. Pärast seda: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Sul on veel netoarveldus kuni aastani $jaar. Kirjuta lahtrisse „$tariefTerugKort“, kui palju su elektrimüüja maksab võrku antud elektri kWh eest. See läheb arvesse alates aastast $jaar. Ei tea? Jäta lahter tühjaks.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} kasutatud";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Sellest $kwh lisaks tänu ajastusele";
  @override
  String waaromGebruikt(String kwh) =>
      "See kord kasutab $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Kui paned selle kohe käima, töötab see täielikult päikesest."
      : pct >= 50
          ? "Kui paned selle kohe käima, töötab see suuremalt jaolt päikesest."
          : "Kui paned selle kohe käima, töötab see osaliselt päikesest.";
  @override
  String get faqTitel =>
      "Korduma kippuvad küsimused";
  @override
  String get faqNietErbij =>
      "Kas sinu küsimust siin pole? Saada meile sõnum.";
  @override
  String get faqAlleenEngels =>
      "Need vastused on praegu inglise keeles.";
  @override
  String get aannameThuis =>
      "Rakendus eeldab, et päeval on keegi kodus.";
  @override
  String kloptNietPad(String a, String b) =>
      "Ei ole nii? Muuda seda jaotises $a → $b.";
  @override
  String get perWeekAanname =>
      "Need on tavalised arvud; sa ei ole neid ise sisestanud. Ei ole nii? Puuduta „$voorstelAanpassen“.";
  @override
  String get perWeekUitleg =>
      "Nende arvude järgi valib rakendus iga seadme jaoks nädala päikeselisemad päevad. Tänane plaan sellest ei muutu. Kriips (–) tähendab: arvu veel pole, seega selle seadme kohta nädalasoovitust ei tule.";
  @override
  String get tijdAanpassen =>
      "Muuda aega";
  @override
  String get anderMoment =>
      "Käivitatud muul ajal";
  @override
  String get anderMomentUitleg =>
      "Vali aeg. Rakendus arvestab selle hetke päikest.";
  @override
  String dagMeesteZon(String venster) =>
      "Kõige rohkem päikest umbes $venster.";
  @override
  String get dagPlanKomt =>
      "Kellaaegadega plaan tuleb päev varem, vahekaardile „$morgen“.";
  @override
  String get zonKaartWaarom =>
      "Ilma paneelideta ei muuda päike sinu arvet. Rakendus ei tea, kas tuleb vihma.";
  @override
  String get plaatsGeenPostcode =>
      "Sihtnumbri järgi otsida ei saa. Kirjuta oma koha või lähedal asuva suurema koha nimi.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: lamekatusel, raamil kaldu. $dakPlatLiggend: paneelid on päriselt pikali.";
  @override
  String widgetStart(String tijd) =>
      "algus $tijd";
  @override
  String get eenHuisgenoot =>
      "keegi sinu perest";
  @override
  String get terugOpDieTelefoon =>
      "Tagasi võtta saab ainult selles telefonis.";
  @override
  String get zelfInvullen =>
      "Ei, täidan ise";
  @override
  String get proefAppleVraagt =>
      "Seejärel palub Apple kinnitada tasuta ostu. Sa ei maksa midagi.";
  @override
  String proefStartIosLater(int dagen) =>
      "iPhone'is ja iPadis käivitad prooviaja ise, nupuga „${proefStartKnop(dagen)}“ jaotises $instellingen → $volledigTitel. Midagi ei maksta kunagi automaatselt.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Kirjuta meile: $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Vaata täisversiooni";
  @override
  String get typJePlaats =>
      "Kirjuta oma asukoht";
  @override
  String get geenGpsRegel =>
      "Rakendus ei küsi sinu asukohta. Kirjuta lihtsalt oma koht.";
  @override
  String get huisgenootStart =>
      "Kas keegi perest juba kasutab SunMomenti? Skanni või kleebi kood";
  @override
  String get huisgenootStartGeen =>
      "Oled ühendatud. Sinu pere seaded ei ole veel kohal. Vasta küsimustele siin.";
  @override
  String get huisgenootStartOffline =>
      "Internetiühendus puudub. Proovi hiljem uuesti või vasta küsimustele ise.";
  @override
  String herinnerMeOm(String tijd) =>
      "Tuleta mulle meelde kell $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "Saad teate kell $tijd.";
  @override
  String get gewoneDagLabel =>
      "Ilmaprognoosi pole: see on selle aastaaja tavaline päev.";
  @override
  String get verwachtingTeOud =>
      "Sinu viimane ilmaprognoos on üle kolme päeva vana ja seda enam ei kasutata.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Taimer: $uren · valmis umbes kell $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Taimer: $uren · käivitub umbes kell $tijd";
  @override
  String get andersMenu =>
      "Muu aeg";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Täna teadet ei tule: nii peabki olema. Piisava päikesega päeval annab rakendus jälle märku."
          : "Täna teadet ei tule: nii peabki olema. Rakendus annab jälle märku esimesel piisava päikesega päeval. Prognoosi järgi: $dag.";
  @override
  String get exportWeetJe =>
      "Kas tead, kui palju elektrit sa eelmisel aastal võrku andsid? Siis arvutab rakendus täpsemalt.";
  @override
  String get invullen =>
      "Täida";
  @override
  String get welkomKlein =>
      "Kontot pole vaja · paar lühikest küsimust";
  @override
  String get instellingenBewaard =>
      "Sinu seaded on salvestatud.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Umbes sel ajal paistab sinu paneelidele palju päikest. Siis töötab see kord ${bijnaAlles ? 'peaaegu täielikult' : 'suures osas'} sinu oma elektriga.";
  @override
  String dagKortTegel(DayVerdict v) => switch (v) {
        // Review 9 #6 (R9B): no soft hyphen (Flutter draws no hyphen).
        DayVerdict.zonnig => 'päikseline',
        _ => dagKort(v),
      };
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Mul on puudu (pane sulgudesse x):\n[ ] tunnihinnad minu riigis\n[ ] koduaku laadimine võrgust\n[ ] midagi muud:\n";
  @override
  String get huisNogEenTelefoon =>
      "Ühenda veel üks telefon";
  @override
  String get huisWatGedeeld =>
      "Mida jagatakse?";
  @override
  String get huisTelefoonNaam =>
      "Mis on selle telefoni nimi?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Seda nime näeb ainult sinu pere. Näiteks: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Ühendatud: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Selles telefonis veel teha";
  @override
  String get nieuweTelefoonUitleg =>
      "Mõned asjad ei tule failiga kaasa. Korralda need siin.";
  @override
  String get nieuweTelefoonHuis =>
      "Kas sinu pere oli ühendatud? Ühenda kõigepealt vana telefon lahti, kui see veel võimalik on. Siis ühenda see telefon uuesti.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Ühenda see telefon";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "Alates ${datumKort(eind)} saad võrku antud elektri eest vähem. Siis aitab see rakendus sind kõige rohkem.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Täna' : 'Homme'} $venster on elekter tavalisest palju kallim.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Täna' : 'Homme'} ei sõltu hind kuigi palju kellaajast.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Kella $van ja $tot vahel maksab võrku andmine sulle raha. Kasuta siis ise nii palju kui saad.";
  @override
  String get uurWilIk =>
      "Anna teada, et soovid seda";
  @override
  String get contractCheckAuto =>
      "Autot ei ole arvesse võetud. Sinu juures teeb see tõenäoliselt kõige suurema vahe.";
  @override
  String get contractCheckGroot =>
      "Koduaku ja soojuspumpa ei arvestata. Tulemus puudutab ainult pesumasinat, nõudepesumasinat ja kuivatit.";
  @override
  String get tariefStaatOp =>
      "Kirjas sinu aastaarvel.";
  @override
  String tariefResultaat(String gap) =>
      "Ise kasutamine on praegu ${approx(gap)}\u00A0kWh kohta rohkem väärt kui võrku andmine.";
  @override
  String get exportPerUur =>
      "Saan võrku antud elektri eest iga tund eri hinna";
  @override
  String get exportPerUurUitleg =>
      "Rakendus arvestab siis tunni kaupa börsihinnaga. Sinu elektrimüüja tasusid ega lisatasusid rakendus ei tea: summa on hinnang. Kas saad võrku antud elektri eest kindlat hinda? Siis jäta see välja.";
  @override
  String get uurTerugGeenBedrag =>
      "Saad võrku antud elektri eest iga tund eri hinna. Rakendus saab summa välja arvutada ainult tänase kohta, tänaste hindade ja sinu enda kWh-hinnaga. Seepärast näed siin kWh-sid, mitte summat.";
  @override
  String somUurTerug(String gap) =>
      "Saad võrku antud elektri eest iga tund eri hinna. Rakendus võrdleb tavalise kellaajaga: sinu enda hind päeva keskmisena miinus börsihind päikeselistel tundidel, kaalutud selle järgi, kui palju siis päikest on. Täna on see $gap\u00A0kWh kohta. Sinu elektrimüüja tasusid võrku andmise eest rakendus ei tea.";
  @override
  String get tariefKostenHoe =>
      "Kuidas sa müügikulu maksad?";
  @override
  String get tariefKostenPerKwh =>
      "kWh kohta";
  @override
  String get tariefKostenVast =>
      "Kindel summa kuus või astme järgi";
  @override
  String get tariefKostenVastUitleg =>
      "Kindlat summat rakendus ühe korra kohta ei arvesta: üks pesu päikesega seda ei muuda. Kui annad võrku vähem, võid siiski sattuda madalamale astmele.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Ülejäänu (${approxKwh(kwh)}) tuleb võrgust." : "Ülejäänu (${approxKwh(kwh)}): kella $from–$to.";
  @override
  String get autoOp1FaseMeer =>
      "1 faasiga tuleb su katuselt rohkem.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Auto: ${today ? 'täna' : 'homme'} jääb päikest vähe üle. Kas pead siiski laadima? Kõige rohkem päikest on $from–$to.";
  @override
  String get ampMinUitleg =>
      "Kas laadimisvoolu ei saa väiksemaks seada? Vali siis sama mis ülal.";
  @override
  String get autoDeelsNet =>
      "Osa tuleb võrgust.";
  @override
  String get autoZelf =>
      "Jah, mu laadija korraldab selle ise";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Soe vesi: sea soojuspumba sooja vee programm ajale $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Rakenduse valitud: päeval, mille kohta on ilmaprognoos, loeb temperatuur. Alates 18\u00A0°C ei arvesta rakendus midagi, külmaga kogu võimsust, nende vahel osa sellest.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Kas auto on siiski kodus? Siis kella $from–$to, $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Sinu aku: täna õhtul ${approxKwh(kwh)}${ochtend ? ', jätkub hommikuni' : tot == null ? '' : ', jätkub kuni ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Sinu aku on täis umbes kell $tijd. Pärast seda läheb sinu päike võrku: see on parim hetk sinu seadmetele.";
  @override
  String get accuVangtAlles =>
      "Sinu aku ei saa täis ja võtab kõik vastu. Siis pole kellaajal suurt vahet.";
  @override
  String accuNietVol(String kwh) =>
      "Sinu aku ei saa täis: sinu päike laeb sinna ${approxKwh(kwh)}. See, mida päeval kasutad, tuleb otse katuselt.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Auto ja boiler võtavad kõigepealt ${approxKwh(kwh)} päikest. See ei lähe sinu akusse."
          : car
              ? "Auto võtab kõigepealt ${approxKwh(kwh)} päikest. See ei lähe sinu akusse."
              : "Boiler võtab kõigepealt ${approxKwh(kwh)} päikest. See ei lähe sinu akusse.";
  @override
  String get omvormerGrens =>
      "Sinu inverter annab kõige rohkem";
  @override
  String get omvormerGrensUitleg =>
      "Tühi = piirangut pole. Võimsus on kirjas inverteril või selle rakenduses.";
  @override
  String omvormerVeelMeer(String panels) =>
      "See on palju rohkem kui sinu paneelid kokku ($panels). Kas number on õige? Trükiviga mõjutab iga prognoosi.";
  @override
  String omvormerVeelMinder(String panels) =>
      "See on palju vähem kui sinu paneelid kokku ($panels). Kas number on õige? Rakendus ei arvesta siis ka päikesepaistelisel päeval rohkemaga.";
  @override
  String get basisVerbruik =>
      "Sinu kodu kasutab alati umbes";
  @override
  String leegIsAanname(String v) =>
      "Tühi = $v (rakenduse valitud).";
  @override
  String get avondVerbruik =>
      "Sinu kodu kasutab õhtul umbes";
  @override
  String get boilerVermogen =>
      "Sinu boileri võimsus";
  @override
  String get ogWegVerbruik =>
      "Kui olen ära, päevas";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Kella $van ja $tot vahel annab sinu komplekt ${approx(watt)} rohkem, kui kodu kasutab. Hea hetk: laadimiseks või kuni $watt seadmele.";
  @override
  String get balkonAllesZelf =>
      "Mida sinu komplekt täna annab, kasutab kodu juba ise ära (külmik, ruuter). Sa ei pea selleks midagi planeerima.";
  @override
  String get aannamesTitel =>
      "Millega rakendus arvutab?";
  @override
  String get aannameEigen =>
      "Rakenduse valitud";
  @override
  String get aannameZelf =>
      "Sisestatud";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Sinu kodu ilma seadmeteta: $thuis, kui keegi on kodus, $weg, kui kedagi pole kodus, ja öösel.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Inverter: piirangut pole sisestatud. Rakendus arvutab sinu paneelide võimsusega." : "Inverter: kõige rohkem $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Sinu paneelide elektrist läheb ${percent(pct)} kaduma kaablites, inverteris ja paneelide mustuse tõttu. See on PVGIS-i (Euroopa Komisjon) vaikeväärtus.";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Boiler: $kw kW, $duur päevas.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Rõdukomplekt: võimsust pole sisestatud. Rakendus arvutab võimsusega $watt. See on rõdukomplektide piir, mitte sinu enda komplekti võimsus."
          : "Rõdukomplekt: kõige rohkem $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Siin tohib su komplekt anda kokku kuni $watts\u00A0W.";
  @override
  String get stekkerRegelsVerschilt =>
      "Kui palju vatte on lubatud ja kas tohid selle ise ühendada, on riigiti erinev.";
  @override
  String get stekkerRegelsKnop =>
      "Vaata oma elukoha reegleid";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Rõdukomplekt: võimsust pole sisestatud. Rakendus arvutab võimsusega $watt${usual ? ', mis on tavaline suurus' : ''}. Lubatud vatid erinevad riigiti.";
  @override
  String get aannameBron =>
      "Allikaga arv";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Päeval kodus: ${overdag == null ? 'erineb päeviti' : overdag ? 'jah' : 'ei'}.${terug == null ? '' : " Jälle kodus umbes $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Rakendus arvestab ühe nõudepesu kohta umbes $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "Rakendus arvestab ühe kuivatuse kohta umbes $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Link ei avanenud. Aadress on nüüd sinu lõikelaual.";
  @override
  String get controleTitel =>
      "Nii kontrollid ise";
  @override
  String get controleOpbrengst =>
      "Päeva toodang: võrdle inverteri rakendusega.";
  @override
  String get controleNet =>
      "Vähem võrku antud: vaata oma arvesti näitu.";
  @override
  String get controleBesparing =>
      "Sääst: see on hinnang. Seda ei saa mõõta.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'See, mida sa siin muudad, salvestatakse kohe.';
  @override
  String get planVerandertVraag =>
      'Sinu plaan muutub. Kas jätkata?';
  @override
  String get doorgaanKnop =>
      'Jätka';
  @override
  String gewijzigd(String wat) =>
      'Muudetud: $wat';
  @override
  String get ongedaanGemaakt =>
      'Tagasi võetud.';
  @override
  String get paneelMinder =>
      'Üks paneel vähem';
  @override
  String get paneelMeer =>
      'Üks paneel rohkem';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: üks kord nädalas vähem';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: üks kord nädalas rohkem';
  @override
  String get anderDakVraag =>
      'Kas ka teine katus?';
  @override
  String get anderDakJa =>
      'Jah, teine katus';
  @override
  String get zelfdePanelen =>
      'Ei, samad paneelid';
  @override
  String get vorigeInstellingenTerug =>
      'Taasta eelmised seaded';
  @override
  String get vorigeInstellingenUitleg =>
      'Saad tagasi seaded, mis sul olid enne ülevõtmist. Seda saab teha 24 tunni jooksul.';
  @override
  String get terugzetten =>
      'Taasta';
  @override
  String get allesWissen =>
      'Kustuta kõik ja alusta uuesti';
  @override
  String get nietAllesGewist =>
      'Kõike ei õnnestunud kustutada. Proovi uuesti.';
  @override
  String get allesWissenUitleg =>
      'Sinu seaded ja sääst selles telefonis kustutatakse. Sinu ost jääb alles.';
  @override
  String get wissenKnop =>
      'Kustuta';
  @override
  String get nlVoorlichting =>
      'Hollandi tarbijateave';
  @override
  String get woordenlijstTitel =>
      'Sõnastik';
  @override
  String get paarDagenWeg =>
      'Olen paar päeva ära…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Netoarveldus',
            'Võrku antud elekter arvestatakse maha võrgust võetud elektrist.'),
        ('Müügikulu',
            'Tasu, mida müüja võtab võrku antud elektri eest.'),
        ('Wp ja kWp',
            'Tippvõimsus: kui palju paneel annab standardkatses ereda päikesega (1000\u00A0W/m², 25\u00A0°C). Õues on see enamasti veidi vähem, külmal selgel päeval vahel rohkem. 1 kWp on 1000 Wp.'),
        ('Inverter (vaheldi)',
            'Seade, mis teeb paneelide elektri sinu kodule sobivaks.'),
        ('Võimsustasu',
            'Maksad ka oma suurima hetketarbimise eest, mitte ainult koguse eest.'),
        ('Börsihinnaga leping',
            'Sinu elektri hind muutub iga tund või veerandtund koos börsihinnaga.'),
        ('Müügihind',
            'Mida saad iga võrku antud kWh eest.'),
        ('Kord',
            'Üks kord, kui seade töötab, näiteks üks pesu.'),
        ('Oma päike',
            'Sinu enda paneelide elekter, mille kasutad kohe ise ära.'),
        ('Börsihind',
            'Elektri hind elektribörsil, ilma maksude ja müüja kuludeta.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Päike on tagasi';
  @override
  String get meldingenUit => 'Teated on välja lülitatud';
  @override
  String get hulpTandwiel =>
      '„Seaded“ tähendab siin telefoni seadeid (hammasratas), mitte SunMomenti seadeid.';
  @override
  String get hulpLaatZien =>
      'Ei õnnestu? Näita seda ekraani kellelegi, kes sind aitab.';
  @override
  String get hulpAndereTelefoons => 'Teised telefonid';
  @override
  String get testNietGezien => 'Ei näinud seda?';
  @override
  String get watTeldeMee => 'Mis läks arvesse';
  @override
  String get weggehaald => 'Eemaldatud';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} sinu ${balkon ? 'rõdukomplektist' : 'katuselt'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} lisaks sinu ${balkon ? 'rõdukomplektist' : 'oma katuselt'} tänu sellele ajastusele";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "See kord saab ${approxKwh(kwh)} sinu ${balkon ? 'rõdukomplektist' : 'katuselt'}: ${approxPercent(pct)} sellest, mida see kasutab.";
  @override
  String waaromTijdstip(String kwh) =>
      "Vahe, ${approxKwh(kwh)}, tuleb lisaks tänu ajastusele. See loetakse säästuks.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Need korrad kasutavad ${approxKwh(kwh)} ülejäävast ${withKwh(over)}-st.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Oodata ${isToday ? 'täna' : 'homme'}: ${approxKwh(kwh)} sinu rõdukomplektist";
  @override
  String get batterijNietOplost =>
      "Mida su aku ei lahenda: kui see on täis, läheb ülejäänu võrku. Hallil päeval see täis ei saa; siis loeb otsene päike. Ja raske kord õhtul tühjendab selle enne ööd.";
  @override
  String get batterijNetLaden =>
      "Rakendus ei arvesta veel võrgust laadimist.";
  @override
  String get batterijNetLadenStand =>
      "Kas see laeb öösel võrgust? Siis sisesta hommikul, kui täis see on, kohas „$accuStandVraag“.";
  @override
  String get accuBruikbaarHulp =>
      "Aku rakenduses nimetatakse seda tihti reserviks. Reserv ${percent(10)}? Vali ${percent(90)}. Kas suurus on juba kasutatav osa? Vali ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Rohkem su aku kohta";
  @override
  String get onlineThuisnetwerk =>
      "Rakendus loeb su ühendatud seadmeid sinu enda koduvõrgus, kui rakendus on lahti. See ei käi interneti kaudu. Seepärast pole seda selles loendis.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "aku" : "aku ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "tühi";
  @override
  String ogTegelLaagst(int pct) =>
      "madalaim ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "umbes $tijd";
  @override
  String ogRendement(int pct) =>
      "Sellest, mis akusse läheb, tuleb tagasi umbes ${percent(pct)}. See arv on ühelt liitiumakude tootjalt (Tesla Powerwall 3, andmeleht 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Sellest, mis su pliiakusse läheb, tuleb tagasi umbes ${percent(pct)}. Arv pärineb USA energeetikaministeeriumi jaoks tehtud uuringust (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Rakenduse valitud: ilma päikeseta kasutab su maja õhtul $avondKw\u00A0kW ja öösel $nachtKw\u00A0kW.${warmtepompKw == null ? '' : " Kui päikest enam pole, lisandub ka su soojuspump: umbes $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Koduakuga loetakse säästuks see, mille võrra su maja võtab võrgust vähem kui siis, kui kord oleks tavalisel ajal (algus vahemikus $van–$tot). Rakendus arvutab seda iga poole tunni kohta, koos akuga.";
  @override
  String get geldBatterijOnbekend =>
      "Sul on koduaku, aga rakendus ei tea selle suurust. Seepärast pole siin summat. Sisesta suurus jaotises $instellingen → $grpPlaatsPanelen → $grpDak; siis arvestab rakendus sinu akuga.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Pole vaja";
  @override
  String timerZetVanaf(String tijd) =>
      "Sea taimer alates kella $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Praegu ei pea midagi tegema. Kell $tijd saad teate.";
  @override
  String get landGewijzigdPrijzen =>
      "Riik muudetud. Sinu hinnad kustutati.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Seda tõlget pole veel üle vaadatud. Märkasid viga? Anna teada.';
  @override
  String get nogNietNagekeken => 'pole veel üle vaadatud';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Kõik kokku maksad siis keskmiselt $prijs\u00A0kWh kohta.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Kõik kokku saad siis raha: keskmiselt $prijs\u00A0kWh kohta.";
  @override
  String get autoNaApparaten =>
      "Alusta laadimist siis, kui teised seadmed on lõpetanud, mitte samal ajal.";
  @override
  String get uurprijsGeenBedrag =>
      "Tunnihindadega on kWh iga tund eri väärtusega. Rakendus ei tea neid hindu sinu koha kohta veel. Seepärast näed kWh-sid, mitte summat.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Sinu hind korra ajal, kõik kokku: keskmiselt $prijs\u00A0kWh kohta. Tavalisel ajal ($van–$tot) sel päeval: keskmiselt $gewoon.";
  @override
  String get tipEigenDroger =>
      "Arvutatud sinu kuivatiga (vaata $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Paneelidega plaanib rakendus sinu oma päikese järgi: päikeselistel tundidel on sinu oma elekter kõige odavam. Hallidel päevadel vaata oma elektrimüüja rakendusest.";
  @override
  String get uurGeenLeverancier =>
      "Odavaid tunde vaata oma elektrimüüja rakendusest.";
  @override
  String get uurKiesZelf =>
      "Vali oma odavad tunnid ise";
  @override
  String get salderenGestoptTitel =>
      "Netoarveldus on lõppenud";
  @override
  String get salderenGestoptTekst =>
      "Ise kasutatud päikeseelekter on nüüd väärtuslikum kui müüdud elekter. Sisesta oma uus müügihind ja müügikulu, siis on summa õige.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Päevi sinu prooviajal, mil rakendusel oli sulle plaan: $dagen. Sa pole veel ühtegi kasutuskorda märkinud, seepärast pole säästu arvestatud.";
  @override
  String get nooitVanzelf =>
      "Sa ei pea midagi tegema. Midagi ei maksta kunagi automaatselt.";
  @override
  String get koopGratisDal =>
      "Jääb tasuta: tänased odavad tunnid.";
  @override
  String koopVia(String winkel) =>
      "Maksad ainult ühe korra; makset vahendab $winkel. Midagi ei uuene automaatselt.";
  @override
  String get proefWinkelWeg =>
      "App Store ei vasta praegu. Seepärast ei saa prooviaeg veel alata. Kontrolli, et sul on internet ja et oled App Store'i sisse logitud.";
  @override
  String get herstelNogNiets =>
      "Ostu veel ei leitud. Proovi minuti pärast uuesti. Kontrolli ka, et oled sisse logitud kontoga, millega ostsid.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Millised seadmed ja milline taimer?";
  @override
  String get toonMijnPlan =>
      "Näita minu plaani";
  @override
  String get timerKlaarOverUitleg =>
      "Valid, mitme tunni pärast on programm valmis.";
  @override
  String get timerStartOverUitleg =>
      "Valid, mitme tunni pärast programm algab (viitstart).";
  @override
  String get timerEindtijdUitleg =>
      "Valid kellaaja, millal programm on valmis.";
  @override
  String get timerGeenUitleg =>
      "Lülitad masina ise sisse. Rakendus ütleb, millal.";
  @override
  String get timerHulpKnop =>
      "Kuidas ma seda oma masinal näen?";
  @override
  String get timerHulpTitel =>
      "Kuidas taimerit seada?";
  @override
  List<String> get timerHulpStappen => [
        "Täida masin ja vali programm.",
        "Vajuta väikese kellaga nuppu, kuni number on sama, mida rakendus ütleb.",
        "Vajuta starti. Masin ootab ja alustab ise. Seejärel puuduta rakenduses „$timerGezet“.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Nii tunned ära: sa ei saa valida aega, mis on programmist lühem. Kui valid 3 tundi, on programm 3 tunni pärast valmis.";
  @override
  String get timerHerkenStartOver =>
      "Nii tunned ära: kas saad valida aja, mis on programmist lühem, näiteks 1 tunni? Siis on sul see taimer. Kui valid 3 tundi, algab programm 3 tunni pärast.";
  @override
  String get timerHulpMerk =>
      "Iga mark nimetab seda isemoodi: viitstart, lõpuaeg, valmis pärast. Kahtled? Vaata oma masina kasutusjuhendist.";
  @override
  String get zoLaten =>
      "Jäta nii";
  @override
  String get geenMeldingen =>
      "Ei, teateid ei soovi";
  @override
  String get meldingenLaterAan =>
      "Saad need alati sisse lülitada: $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Kas soovid selle kohta hommikul teadet?";
  @override
  String get plaatsTypHint =>
      "Kirjuta esimesed tähed";
  @override
  String get plaatsNietGevonden =>
      "Kas sinu küla pole loendis? Vali lähim suurem koht. Sellest piisab.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: täna õhtul pole vaja midagi teha. Sea taimer homme hommikul.';
  @override
  String get testMeldingKnop => 'Saada proovteade';
  @override
  String testMeldingTitel(String titel) => 'Näide: $titel';
  @override
  String get testMeldingUitleg =>
      'See on proov: selline näeb välja sinu hommikune teade.';
  @override
  String get testMeldingGestuurd =>
      'Proovteade saadetud. Ei näe seda? Vaata „$hulpMelding“.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Proovteadet ei õnnestunud saata.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Kodus ja eemal";
  @override
  String get stilleUrenTitel =>
      "Ära planeeri, kui magad";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Kella $from–$to.";
  @override
  String get thuisKortIemand =>
      "Päeval keegi kodus";
  @override
  String get thuisKortWeg =>
      "Päeval pole kedagi kodus";
  @override
  String thuisKortVanaf(String tijd) =>
      "Kodus alates $tijd";
  @override
  String get thuisKortPerDag =>
      "Nädalapäeviti erinev";
  @override
  String get stilleUrenAanKort =>
      "mitte une ajal";
  @override
  String wegKort(String datum) =>
      "eemal kuni $datum (k.a)";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · müük $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · müük $back · kulu $cost";
  @override
  String warmtepompKort(String kw) =>
      "Soojuspump: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "Taanis lisab rakendus ise igale tunnile sinu võrguettevõtte võrgutasu. Ära sisesta seda siia.";
  @override
  String get allInNettariefKies =>
      "Taanis lisab rakendus igale tunnile sinu võrguettevõtte võrgutasu. Vali kõigepealt oma võrguettevõte jaotises $instellingen → $stroomEnPrijs. Seni sa summasid ei näe.";
  @override
  String get meldingOplossen =>
      "Paranda";
  @override
  String get batterijVooraf =>
      "Su telefon piirab selle rakenduse akukasutust. Teade võib siis tulla hilja või üldse mitte. Sea rakenduse akukasutus olekusse „Piiramata“.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Prooviaja võid alustada ka hiljem, kui päike on tagasi.${zon ? ' Seni jääb tänase päeva päikeselisim hetk tasuta.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "Sinu $dagen-päevasel prooviajal pole veel ühtegi korda ega nõuannet arvesse läinud: päikest oli vähe.";
  @override
  String proefNietsGeteld(int dagen) =>
      "Sinu $dagen-päevasel prooviajal pole veel ühtegi korda ega nõuannet arvesse läinud.";
  @override
  String get thuisWisselt =>
      "Oleneb päevast";
  @override
  String get thuisWisseltDagen =>
      "Puuduta päevi, mil keegi on päeval kodus.";
  @override
  String get thuisWisseltMeer =>
      "Igale päevale oma kellaaja valid jaotises $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Parem mitte öösel?";
  @override
  String get nieuwTijden =>
      "Rakendus valib nüüd algusajad täpsemalt. Seetõttu võivad need erineda sellest, millega oled harjunud.";
  @override
  String get nieuwOverdagWeg =>
      "Päeval pole kedagi kodus? Rakendus ütleb nüüd, mida teha enne lahkumist ja mida koju jõudes.";
  @override
  String get nieuwAutoZon =>
      "Sinu auto saab nüüd sagedamini laadimisaja oma päikesest.";
  @override
  String get nieuwLangApparaat =>
      "Basseinipump või muu seade, mis töötab tunde, saab nüüd kõige päikeselisemad tunnid.";
  @override
  String get nieuwTimerStap =>
      "Kas su taimer liigub 2- või 3-tunniste sammudega? Nüüd saad selle oma seadmete juures märkida. Siis sobib nõuanne su taimeriga.";
  @override
  String get nieuwKoppelenZon =>
      "Uus: ühenda oma arvesti, inverter või koduaku, enamasti oma wifis. Siis näitab rakendus, mida su paneelid praegu tegelikult annavad ja mis üle jääb.";
  @override
  String get nieuwKoppelenAccu =>
      "Uus: ühenda oma inverter või aku, enamasti oma wifis. Siis näitab rakendus, kui täis su aku praegu tegelikult on ja mida su paneelid annavad.";
  @override
  String get nieuwKoppelenMeter =>
      "Uus: ühenda oma nutiarvesti oma wifis. Siis näitab rakendus, mida su kodu praegu võrgust võtab. Ainult lugemine, ainult kodus.";
  @override
  String get nieuwGrafieken =>
      "Uus jaotises „$meerKnop“: $grafiekTitel. Seal näed, mida su ühendatud seadmed on mõõtnud, ka päevade kaupa.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Uus jaotises „$meerKnop“: $grafiekTitel. Seal näed tänaseid elektri hindu ja homseid, niipea kui need on teada.";
  @override
  String get nieuwHuisgenoten =>
      "Pere telefonid ühenduvad nüüd kutsega, mis kehtib 10 minutit. Juba ühendatud telefon kinnitab uue. Pärast seda jagate ka ühendatud seadmeid ja nende mõõtmisi.";
  @override
  String get nieuwSleutels =>
      "Uus: seadmete võtmed saavad minna sinu varukoopiasse, krüpteeritult salafraasiga, mida tead ainult sina. Siis ei pea sa uues telefonis oma seadmeid uuesti ühendama.";
  @override
  String get nieuwJapan =>
      "Uus Jaapanis: rakendus teab nüüd sinu piirkonna JEPX-i elektri hindu. Kas su hind muutub iga tund? Siis vali „$contractUur“.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Kui suur on su koduaku?";
  @override
  String get accuWeetNiet =>
      "Ei tea";
  @override
  String get accuZonderGrootte =>
      "Ilma suuruseta rakendus õhtut ei hinda. Suuruse leiad aku rakendusest või juhendist.";
  @override
  String get accuHint =>
      "Sisesta suurus, siis hindab rakendus õhtut.";
  @override
  String get accuBruikbaar =>
      "Kasutatav osa";
  @override
  String get accuRendement => "Laadimise ja tühjendamise kasutegur (andmelehelt)";
  @override
  String get accuVermogen =>
      "Laadimine ja tühjendamine, kuni";
  @override
  String accuStandaard(String v) =>
      "Ei tea? Jäta nii: rakendus arvestab siis väärtusega $v.";
  @override
  String get accuStandVraag =>
      "Kui täis see praegu on?";
  @override
  String accuStand(int pct, String tijd) =>
      "Tase: ${percent(pct)} (kell $tijd). Rakendus arvestab sealt edasi.";
  @override
  String get accuUitlegTitel =>
      "Nii hindab rakendus su akut";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Rakendus arvestab poole tunni kaupa.\n\nAku laeb ainult päikesega, mida su maja ja plaanitud seadmed ei kasuta, ja mitte kiiremini, kui määrasid. Ilma päikeseta annab see majale voolu: õhtul $avondKw\u00A0kW, öösel $nachtKw\u00A0kW (rakenduse valitud). Sellest, mis sisse läheb, tuleb tagasi umbes ${percent(rt)}. See arv on ühelt tootjalt (Tesla Powerwall 3, andmeleht 2023); sinu aku võib erineda. Kui rakendus ei tea, kui täis aku on, võtab ta eilse hinnangu, muidu: tühi keskööl. Kõik on hinnang.";
  @override
  String accuTot(String tijd) =>
      "Piisab umbes kella $tijd-ni.";
  @override
  String get accuTotOchtend =>
      "Piisab hommikuni.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: täna õhtul akust, alates $tijd";
  @override
  String accuAuto(String kwh) =>
      "Hinnang: umbes $kwh\u00A0kWh su akust. Mida auto võtab, seda maja öösel enam ei saa.";
  @override
  String accuWhyStartStand(String kwh) =>
      "Keskööl oli selles umbes $kwh\u00A0kWh: sinu antud tasemest.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "Keskööl oli selles umbes $kwh\u00A0kWh: eilne hinnang.";
  @override
  String get accuWhyStartLeeg =>
      "Me ei tea, kui täis see oli: eeldame, et keskööl oli see tühi.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Su aku: $kwh\u00A0kWh, ${percent(pct)} kasutatav, laadimine ja tühjendamine kuni $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Päike laeb seda täna umbes $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Pärast päikest kasutab su maja sellest umbes $kwh\u00A0kWh (külmik, valgus).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: umbes $kwh\u00A0kWh su akust.";
  @override
  String accuOverzicht(String kwh) =>
      "Akust su seadmetele: umbes $kwh\u00A0kWh oma päikest (hinnang).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Jääb täna plaanist ja teadetest välja.';
  @override
  String get alGedaanUitleg =>
      'Ei loeta säästuks.';
  @override
  String get alGedaan =>
      'Juba tehtud';
  @override
  String get alGedaanNietGeteld =>
      'Juba tehtud. Ei loeta säästuks.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: täna ei mahu. Ajaks $van–$tot palusid sa midagi mitte planeerida.'
          : '$naam: homme ei mahu. Ajaks $van–$tot palusid sa midagi mitte planeerida.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: täna pole kedagi kodus, kes selle sisse lülitaks.'
          : '$naam: homme pole kedagi kodus, kes selle sisse lülitaks.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: ei mahu täna päeval odavatesse tundidesse. Lülita sisse siis, kui sulle sobib."
          : "$naam: ei mahu homme päeval odavatesse tundidesse. Lülita sisse siis, kui sulle sobib.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: täna pole hetke väljaspool kalleid tunde.'
          : '$naam: homme pole hetke väljaspool kalleid tunde.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? '3 faasiga jääb täna liiga vähe päikest üle: selleks on vaja vähemalt $kw.'
          : '3 faasiga jääb homme liiga vähe päikest üle: selleks on vaja vähemalt $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      '1 faasiga saab $van–$tot, kui laadija või auto seda võimaldab.';
  @override
  String widgetKlaar(String tijd) =>
      'valmis $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: nii palju võib see anda. Mida see sulle annab, näed mõne nädala pärast vaates „$overzichtTitel“.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Sinu prooviaeg algas';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Rakendus saab sind nüüd päriselt aidata. Seepärast algab täna sinu tasuta $dagen-päevane prooviaeg. Tahtsid rakendust lihtsalt proovida? Muuda seaded ($pad) $proberen päeva jooksul tagasi, siis seda prooviaega ei arvestata. Seda saab teha ainult ühe korra.';
  @override
  String avondNachtStil(String van, String tot) =>
      '„$stilleUrenTitel“ on sees ($van\u2060–\u2060$tot). Seepärast seda teadet ei tule: rakendus ei planeeri siis öösse midagi.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      '„$stilleUrenTitel“ on sees ($van\u2060–\u2060$tot). See teade tuleb ainult odava öö kohta väljaspool neid tunde.';
  @override
  String get stilleUrenAuto => 'Ei kehti auto kohta: see laeb vaikselt.';
  @override
  String get autoBoilerWarmtepompTitel => 'Auto, boiler ja soojuspump';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Sinu soojuspump kasutab täna päikese ise ära (${approx('$kw\u00A0kW')}). Seadmetele jääb liiga vähe.'
          : 'Sinu soojuspump kasutab homme päikese ise ära (${approx('$kw\u00A0kW')}). Seadmetele jääb liiga vähe.')
      : 'Sinu soojuspump kasutab päeval ${approx('$kw\u00A0kW')} päikesest. Ajad arvestavad sellega.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Pole uuendatud: praegu on kasutusel teine maja.";
  @override
  String huisKoppelingHuis(String naam) =>
      "See ühendus kuulub majale „$naam“. Rakendus jagab kordi ja seadeid ainult siis, kui see maja on kasutusel.";
  @override
  String get huisAlleenZon =>
      "Arvesse lähevad ainult päikesega tehtud korrad. „Juba tehtud“ näeb ka ülejäänud pere, ainult täna. „Täna mitte“ jääb sinu omaks. Nad näevad ka, millal sa seadme käivitasid.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Võta seaded üle telefonilt $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Võta seaded üle telefonilt: $name";
  @override
  String get huisgenootVeranderd =>
      "Keegi perest muutis midagi. Kas võtad üle?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Selles telefonis teisiti seatud: $wat. Ülevõtmine asendab ka selle.';
  @override
  String get huisgenootBekijken =>
      "Vaata";
  @override
  String get pauzeSamenTitel =>
      "Paus";
  @override
  String get pauzeSamenUitleg =>
      "Mõnda aega teateid ei tule. Oled ära? Siis ka plaani ja vidinat pole. Viimasel õhtul tuleb siiski järgmise päeva teade.";
  @override
  String get pauzeOokPlan =>
      "Ka plaani ja vidinat pole (olen ära)";
  @override
  String get huisToevoegenNog =>
      "Lisa veel üks maja";
  @override
  String get jeGegevens =>
      "Uus telefon";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Arvutusreeglid on avalikud';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Majad";
  @override
  String get huisToevoegen =>
      "Lisa teine maja";
  @override
  String get huisToevoegenUitleg =>
      "Näiteks suvila. Igal majal on oma asukoht, paneelid, seadmed ja logi.";
  @override
  String get huisToevoegenKnop =>
      "Lisa";
  @override
  String get huisNaamDit =>
      "Selle maja nimi";
  @override
  String get huisNaamNieuw =>
      "Uue maja nimi";
  @override
  String get huisNaamThuis =>
      "Kodu";
  @override
  String get huisNaamVakantie =>
      "Suvila";
  @override
  String get huisNieuwStart =>
      "Uus maja algab samade seadetega, ilma logita. Vali seejärel seadetes ($grpPlaatsPanelen) selle maja asukoht ja paneelid.";
  @override
  String huisWisselMislukt(String name) =>
      "Vahetamine ei õnnestunud. Kasutusel jääb maja $name. Proovi hiljem uuesti.";
  @override
  String huisWisselVraag(String name) =>
      "Kas minna majale $name? Rakendus käivitub uuesti selle maja seadete ja logiga.";
  @override
  String get huisWisselen =>
      "Vaheta";
  @override
  String get huisInGebruik =>
      "Kasutusel";
  @override
  String get huisHernoemen =>
      "Nimeta ümber";
  @override
  String get huisVerwijderen =>
      "Eemalda maja";
  @override
  String huisVerwijderVraag(String name) =>
      "Kas eemaldada $name? Selle maja seaded ja logi kustutatakse. Seda ei saa tagasi võtta.";
  @override
  String huisOpties(String naam) =>
      "Valikud: $naam";
  @override
  String get huisAppBreed =>
      "Keel, teated ja sinu ost kehtivad kõigile majadele. Pere on seotud ühe majaga. Uue telefoni fail sisaldab kõiki maju.";
  @override
  String batterijAvond(String kwh) =>
      "Hinnang: pärast päikest annab aku õhtuks umbes $kwh\u00A0kWh.";
  @override
  String get batterijWhyTitel =>
      "Nii hindame sinu akut";
  @override
  String get batterijWhyRendement =>
      "Päikesest, mis sisse läheb, tuleb tagasi umbes 89%: osa kaob laadimisel, osa tühjenemisel. See arv on ühelt tootjalt (Tesla Powerwall 3, andmeleht 2023). Sinu aku võib erineda.";
  @override
  String get batterijWhyOnzeker =>
      "See on hinnang: päike, sinu tegelik tarbimine ja aku tase võivad erineda.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Basseinipump";
  @override
  String get ogGeneratorKnop =>
      "Generaator";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Lasen generaatoril töötada $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Kui kaua?";
  @override
  String get ogGeneratorKw =>
      "Mitu kW läheb akusse?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Läheb sel päeval arvesse kui +$kwh\u00A0kWh, hetkel, mil aku on kõige tühjem. Need on sinu enda numbrid.";
  @override
  String ogGenerator(String kwh) =>
      "Generaator: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "Protsentides";
  @override
  String get ogInVolt =>
      "Voltides";
  @override
  String get ogVoltUitleg =>
      "Mõõda pinget, kui aku pole 6 tundi laadinud ega voolu andnud. Näiteks varahommikul, enne kui päike paneelidele paistab, ja võimalikult paljude seadmetega välja lülitatud. Koormuse all tundub aku tühjem, kui see on. Tabel on Trojanilt, avatud pliiakudele 25\u00A0°C juures. AGM- või geelaku puhul on see hinnang.";
  @override
  String get inAgenda =>
      "Lisa kalendrisse";
  @override
  String agendaTitel(String apparaat) =>
      "Lülita sisse: $apparaat";
  @override
  String get agendaMislukt =>
      "Selles telefonis ei leitud kalendrit.";
  @override
  String get csvKnop =>
      "Logi tabelina (CSV)";
  @override
  String get fooiUitleg =>
      "Jootraha aitab maksta ilma, elektrihindade ja perega jagamise serverite ning arenduse enda kulude eest, näiteks GitHubi. Nii jääb SunMoment reklaamideta ja kontota ning tasuta neile, kes maksta ei saa. Jootraha on vabatahtlik: sa ei saa selle eest midagi lisaks.";
  @override
  String fooiKnop(String prijs) =>
      "Jootraha $prijs";
  @override
  String get fooiDank =>
      "Aitäh jootraha eest.";
  @override
  String get fooiMinder =>
      "Ühe võrra vähem";
  @override
  String get fooiMeer =>
      "Ühe võrra rohkem";
  @override
  String get fooiAantal =>
      "Kogus";
  @override
  String get fooiAantalInPlay =>
      "Rohkem kui üks? Koguse valid Google Play makseaknas.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Sinu oma hind kWh kohta";
  @override
  String get allInUitleg =>
      "Tunnihindadega maksad rohkem kui börsihind. Kirjuta, mis tuleb kWh kohta juurde, nagu on sinu arvel või lepingus: maksud ja müüja marginaal, mõlemad ilma käibemaksuta. Siis näed, mis iga kord maksab, sentides. Ilma nende numbriteta näed ainult odavat ja kallist. Hinna kustutamiseks tühjenda väljad.";
  @override
  String get allInBelasting =>
      "Maksud kWh kohta (ilma käibemaksuta)";
  @override
  String get allInOpslag =>
      "Müüja marginaal kWh kohta (ilma käibemaksuta)";
  @override
  String get allInBtw =>
      "Käibemaks";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Näide: börsihinnaga $beurs\u00A0kWh kohta maksad $prijs\u00A0kWh kohta.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag sinu hinnaga";
  @override
  String get vergelijkFormule =>
      "Arvuta keskmine oma hinnaga";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Keskmine rakendusele teadaolevast $uren tunnist, iga tund loeb sama palju. Sinu aastaarve on täpsem: seal loeb, millal sa tegelikult elektrit kasutasid.";
  @override
  String get voorproefTitel =>
      "Võrku müük aastas";
  @override
  String get voorproefVeld =>
      "Eelmisel aastal võrku antud kWh (aastaarvelt)";
  @override
  String voorproefTekst(String kwh) =>
      "Annad võrku ${approxKwh(kwh)} aastas.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Kui kasutad ${_plural(n, one: 'kord', other: '$n korda')} nädalas oma päikeseenergiat, annad võrku aastas ${approxKwh(kwh)} vähem. See on hinnang.";
  @override
  String get voorproefStaffels =>
      "Mõned müüjad võtavad võrku andmise eest tasu astmeti: teatud kWh hulgast alates maksad suuremat summat. Kuidas see sinu puhul on, ütleb sinu enda müüja.";
  @override
  String balkonTitel(int watt) =>
      "Mida annaks $watt W minu rõdul?";
  @override
  String get balkonUitleg =>
      "Ainult proov: sinu seaded ei muutu. Rakendus arvestab tavaliste päikesepaneelidega, igaüks 430\u00A0Wp. Vali allpool, kui võimas sinu komplekt on.";
  @override
  String get balkonRechtop =>
      "Püsti (rõdupiirdel)";
  @override
  String get balkonSchuin =>
      "Kaldu (maas või lamekatusel)";
  @override
  String balkonJaar(String kwh) =>
      "Tavalisel aastal ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Täna praeguse ilmaga: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Nii palju paneelid toodavad. Säästad ainult sellelt, mida kodu sel hetkel kasutab; ülejäänu läheb sageli tasuta võrku.";
  @override
  String get balkonNietOpgeslagen =>
      "See on hinnang kWh-des. Midagi ei salvestatud. Rakendus arvestab rõduga, millel pole varju. Kui sinna langeb vari, on seda vähem.";
  @override
  String get stroomkaartTitel =>
      "Hind tunni kaupa";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Hind tunni kaupa. Odav: $goedkoop. Kallis: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Sinu hinnaga: ${approx(laag)} kuni ${approx(hoog)}\u00A0kWh kohta.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Kodus nädalapäeviti";
  @override
  String get weekroosterUitleg =>
      "Näiteks esmaspäeval kodus ja kolmapäeval tööl. Kuivati ja taimerita masinad ootavad siis, kuni keegi on kodus.";
  @override
  String get weekroosterThuis =>
      "Kodus";
  @override
  String get weekroosterWegWisselt =>
      "Ära, aeg erineb";
  @override
  String weekroosterWegTot(String tijd) =>
      "Ära, kodus alates $tijd";
  @override
  String get weekroosterGelijk =>
      "Iga päev sama";
  @override
  String get huisInstellingenOvernemen =>
      "Võta seaded üle perelt";
  @override
  String get huisInstellingenVraag =>
      "Kas võtta seaded üle perelt?";
  @override
  String get huisInstellingenUitleg =>
      "Sinu koht, katus, seadmed, taimerid, leping ja hinnad, võrguettevõte ja auto saavad samaks nagu teises telefonis. Sinu teated, keel, „$grpThuisWeg“, ost ja ühendus jäävad sulle.";
  @override
  String get huisInstellingenKnop =>
      "Võta üle";
  @override
  String get huisInstellingenKlaar =>
      "Seaded üle võetud";
  @override
  String get huisInstellingenFout =>
      "See ei õnnestunud. Proovi hiljem uuesti.";
  @override
  String get huisInstellingenDelen =>
      "Su pere saab ka sinu koha, katuse, seadmed, taimerid, lepingu, hinnad ja auto, krüpteeritult, et nad saaksid need üle võtta. Iseenesest seda kunagi ei juhtu. Nad näevad ka selle telefoni nime.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Jaga minu seadeid perega";
  @override
  String wegVanTot(String van, String tot) =>
      "Ära $van kuni $tot (k.a)";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Oled ära kuni $tot (kaasa arvatud). Seni pole plaani ega teateid.${offGrid ? " Rakendus jälgib ainult akut." : ""}";
  @override
  String get wegTerug =>
      "Olen tagasi";
  @override
  String get wegWidget =>
      "Oled ära";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Homme oled ära";
  @override
  String get dakPlatLiggend =>
      'Lamedalt (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Lamekatus idas ja läänes? Tee sellest kaks osa';
  @override
  String get warmtepompVraag =>
      'Soojuspump kütmiseks';
  @override
  String warmtepompKw(String kw) =>
      'Päeval talvel ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Hinnang. Talvel kasutab soojuspump elektrit ka päeval. See elekter läheb kõigepealt soojuspumbale, nii et su seadmetele jääb vähem päikest. Pehmematel päevadel arvestab rakendus vähemaga, soojadel päevadel mitte millegagi. Kui palju see päeval kasutab, näitab ehk su soojuspumba rakendus. Sooja vett siin ära arvesta. Seda küsib rakendus boileri juures.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Täna öösel odav: $venster';
  @override
  String get avondmeldingNacht =>
      'Õhtune teade: odav öö';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Mida rakendus saadab";
  @override
  String get privacyKopWeer =>
      "Ilm";
  @override
  String get privacyKopHuisgenoten =>
      "Pere";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Kontot pole. Rakendus ei saada meile midagi, mida me lugeda saaksime.",
        "Meieni jõuab ainult tagasisidesõnum, mille ise saadad.",
        "Kõik sinu seaded jäävad sinu telefoni, kui sa just oma peret ei ühenda. Börsihinnaga lepingu korral laadib su telefon Bunny.netist ka sinu hinnapiirkonna hinnafaili.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Sinu telefon küsib ilmaprognoosi ise (andmed ilmateenistustelt, näiteks Saksa ilmateenistuselt DWD). Nagu iga internetipäringu puhul, näeb ilmaallikas sinu IP-aadressi.",
        "Sinu prognoos on tehtud sinu enda koha jaoks. Su telefon laadib meie ilmafailidest Bunny.netis alla suure ala ja valib sellest ise sinu koha. Nii ei saa keegi teada, kus sa elad. Nagu iga internetipäringu puhul, näeb Bunny.net sinu IP-aadressi, kuid mitte sinu kohta ega sinu seadeid.",
        "Bright Sky on ainult varuks: kui meie oma ilmafailidest prognoosi ei saa, küsib Android-telefon ilma Bright Skylt. Bright Sky saab siis sinu asukoha, ümardatuna umbes 10\u00A0km suuruseks alaks. Mitte iPhone'is ja iPadis.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Ainult siis, kui ühendad oma pere.",
        "Siis liiguvad sinu nimekiri sellest, millise seadme millal käivitasid, ja sinu kodu seaded (asukoht, katus, seadmed, leping) krüpteeritult läbi meie väikese skripti Bunny.netis. Kaasa läheb ka see, millise seadme märkisid täna kui „Juba tehtud“. Seda ei arvestata kunagi säästuna.",
        "Meie ei saa neid lugeda. Pereliige võtab su seaded üle ainult nupuga, mitte kunagi iseenesest.",
      ];
  @override
  String get privacyAllesLezen =>
      "Loe kõik";
  @override
  String get beloftesKop =>
      "Lubadused, mida saad kontrollida";
  @override
  String get belofteAccount =>
      "Kontot pole";
  @override
  String get belofteAccountCheck =>
      "Sa ei loo meie juures kontot ega logi meie juurde sisse.";
  @override
  String get belofteTracking =>
      "Jälgimist pole";
  @override
  String belofteTrackingCheck(String online) =>
      "Jaotises „$online“ näed rakenduse viimaseid päringuid ja seda, kuhu need läksid.";
  @override
  String get belofteData =>
      "Sinu andmed on sinu omad";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: kõik sinu andmed ühes failis.";
  @override
  String get belofteSom =>
      "Igal säästul on arvutus";
  @override
  String get belofteSomCheck =>
      "Puuduta säästu kõrval olevat (i).";
  @override
  String get belofteOnafhankelijk =>
      "Sõltumatu";
  @override
  String get belofteOnafhankelijkCheck =>
      "Kokkuleppeid energiafirmadega pole. Reklaame pole, tellimust pole.";
  @override
  String get helpVerbeterenTitel =>
      "Aita SunMomenti paremaks teha";
  @override
  String get helpVerbeterenKort =>
      "Saada mõned arvud, mille enne ise üle vaatad";
  @override
  String get helpVerbeterenUitleg =>
      "SunMomentil pole jälgimistarkvara. Tahad aidata? Siis saada need arvud. Näed neid allpool täpselt nii, nagu need kirja lähevad. Midagi ei saadeta iseenesest: kirja saadad sina ise ja võid enne saatmist ükskõik mida kustutada.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'umbes\u00A0';
  @override
  String percent(Object n) => '$n%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Kõik on sinu jaoks tasuta";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Sul pole päikesepaneele ja maksad kogu päeva sama hinda. Siis pole midagi avada: kõik rakenduses jääb tasuta. Kui lisanduvad paneelid, odavad tunnid või tunnihinnad, saad $dagen-päevase tasuta prooviaja siin ise käivitada."
      : "Sul pole päikesepaneele ja maksad kogu päeva sama hinda. Siis pole midagi avada: kõik rakenduses jääb tasuta. Kui lisanduvad paneelid, odavad tunnid või tunnihinnad, algab siis $dagen-päevane tasuta prooviaeg.";
  @override
  String get koopMens =>
      "Sinu ost maksab ilmaennustuste eest ja hoiab rakenduse reklaamideta ning ilma SunMomenti kontota.";
  @override
  String get vergelijkEenUitleg =>
      "Maksad kogu päeva sama hinda. Kas odavate tundidega leping säästaks sulle raha? Sisesta hinnad pakkumisest, mille ise leidsid.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Sinu hind praegu: $prijs\u00A0kWh kohta.";
  @override
  String get vergelijkGoedkoop =>
      "Hind odavatel tundidel, kõik sees";
  @override
  String get vergelijkDuur =>
      "Hind kallitel tundidel, kõik sees";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Sisesta kõigepealt oma hind kWh kohta. Siis saab rakendus võrrelda.";
  @override
  String get vergelijkEenAltijd =>
      "Nende hindadega on sinu oma hind alati odavam.";
  @override
  String get vergelijkUrenAltijd =>
      "Nende hindadega on odavate tundidega leping alati odavam. Isegi selle hind kallitel tundidel on madalam kui sinu oma hind.";
  @override
  String vergelijkDrempel(int procent) =>
      "Odavad tunnid säästavad raha alles siis, kui kasutad üle ${percent(procent)} oma elektrist odavatel tundidel.";
  @override
  String get vergelijkUurUitleg =>
      "Sul on tunnihindadega leping. Võrdle, mida maksid keskmiselt, ühe fikseeritud hinnaga.";
  @override
  String get vergelijkGemiddeld =>
      "Keskmiselt makstud kWh kohta, kõik sees (sinu arvelt)";
  @override
  String get vergelijkVast =>
      "Fikseeritud hind võrdluseks, kõik sees";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Tunnihindadega maksid umbes $verschil\u00A0kWh kohta vähem kui selle fikseeritud hinnaga.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "See fikseeritud hind on umbes $verschil\u00A0kWh kohta madalam kui see, mida maksid tunnihindadega.";
  @override
  String get vergelijkGelijk =>
      "Nende hindadega on see umbes sama kallis.";
  @override
  String get vergelijkZonderPrijzen =>
      "Sisesta üleval mõlemad hinnad, siis rakendus võrdleb.";
  @override
  String get vergelijkGrens =>
      "Siin loeb ainult hind kWh kohta. Igakuised püsitasud ja soodustused ei ole arvestatud; võrdle neid ise. Rakendus ei nimeta ühtegi müüjat.";
  @override
  String get prijzenVeranderdTitel =>
      "Kas su hinnad on muutunud?";
  @override
  String get prijzenVeranderdTekst =>
      "Hinnad võivad muutuda, näiteks uuel aastal või uue lepinguga. Vaata oma viimast arvet. Õigete hindadega on rakenduse summad õiged.";
  @override
  String get prijzenNakijken =>
      "Kontrolli hindu";
  @override
  String get prijzenKloppen =>
      "Ikka õige";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Sinu riigi reeglid ja summad viimati kontrollitud ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Elekter ja hind';
  @override
  String get zonnepanelenGeen =>
      'Päikesepaneelid: puuduvad';
  @override
  String get geenAuto =>
      'Autot pole';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Auto: $phases faas, $amps\u00A0A', other: 'Auto: $phases faasi, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 autot';
  @override
  String get kwhPerBeurtVraag =>
      'Kui palju elektrit üks kord kulutab?';
  @override
  String kwhStandaard(String v) =>
      'Ei tea? Jäta $v.';
  @override
  String get drogerSoortVraag =>
      'Mis tüüpi kuivati sul on?';
  @override
  String get drogerCondens =>
      'Kondensatsiooni- või väljatõmbekuivati';
  @override
  String get drogerWarmtepomp =>
      'Soojuspumbaga kuivati';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Soojuspumbaga kuivati kulutab palju vähem elektrit. Arvestame umbes $kwh korra kohta. See on hinnang: kui tead täpselt, muuda seda allpool.';
  @override
  String get stilleUrenUitleg =>
      'Rakendus ei planeeri nendele tundidele ühtegi korda, isegi kui elekter on siis kõige odavam. Kasulik, kui sul on naabrid.';
  @override
  String get stilleUrenVan =>
      'Alates';
  @override
  String get wakkerUrenTitel =>
      'Millal oled ärkvel?';
  @override
  String get stilleUren2Titel =>
      'Ka puhkeaeg päeval';
  @override
  String get stilleUrenTot =>
      'Kuni';
  @override
  String get resetTitel =>
      'Üks seade lähtestati';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Käivitamisel ei saanud rakendus üht seadet lugeda. See on jälle nagu alguses. Vaata seadetes, kas kõik on õige.' : 'Käivitamisel ei saanud rakendus lugeda üht seadet jaotises „$groep“. See on jälle nagu alguses. Vaata seal seadetes, kas kõik on õige.';
  // r4-c
  @override
  String get crashKaartTitel => 'Midagi läks valesti';
  @override
  String get crashKaartTekst =>
      'Kas soovid aruande saata? Näed kõigepealt, mis seal on. Midagi ei saadeta iseenesest.';
  @override
  String get crashKaartKnop => 'Vaata aruannet';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Täna mitte';
  @override
  String get vandaagNietAlle => 'Kõik: täna mitte';
  @override
  String get alGedaanNietOpZon => 'Juba tehtud (mitte päikesega)';
  @override
  String get alGedaanTeltNiet => 'Juba tehtud, mitte päikesega. Ei loeta säästuks.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: täna mitte või juba tehtud';
  @override
  String drogerMorgen(String tijd) => 'Homme kell $tijd mahub kuivati päikese aega.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'Talvel: pühapäeva õhtul nädala parim pesupäev, kui selline on. Ja päikesepaistelisel päeval teade hommikul.';
  @override
  String get meldingAvondSub =>
      'Päikselise päeva eelõhtul: mida homseks valmis panna.';
  @override
  String meldingGemist(int n) =>
      'Hommikune teade jäi viimastel päevadel ${_plural(n, one: 'ühe korra', other: '$n korda')} tulemata. Sageli peatab telefon aku säästmiseks rakenduse.';
  @override
  String get balkUitlegKnop => 'Mida ribad tähendavad?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Päike ja temperatuur';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Täna on kõige rohkem päikest vahemikus $from–$to.'
          : 'Homme on kõige rohkem päikest vahemikus $from–$to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Täna on vähe päikest.' : 'Homme on vähe päikest.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Kuni $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'kuni $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Riputad pesu õue? Päike ja soojus aitavad. Rakendus ei tea, kas tuleb vihma.';
  @override
  String somInJaar(int jaar, String som) => '$jaar. aastal: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Sinu andmed ühes failis';
  @override
  String get verhuisUitleg =>
      'Pane oma seaded ja logi ühte faili. Saada see endale, näiteks e-postiga või oma pilve. Ava see siis siin uues telefonis. Fail on ka sinu andmete loetav koopia.\n\nFailis on sinu elukoht, seega jaga seda ainult iseendaga. Pere võtit seal ei ole: ühenda uus telefon uuesti. Ostu saad tagasi nupuga „$herstelKnop“ jaotises $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Loo ja jaga fail';
  @override
  String get verhuisOpenen =>
      'Ava fail';
  @override
  String get verhuisVervangVraag =>
      'Kas tõsta andmed üle?';
  @override
  String get verhuisOverzetten =>
      'Tõsta üle';
  @override
  String get verhuisKlaar =>
      'Valmis: sinu andmed on nüüd selles telefonis.';
  @override
  String get verhuisFoutGeenBestand =>
      'See ei ole SunMomenti fail.';
  @override
  String get verhuisFoutNieuwer =>
      'See fail on SunMomenti uuemast versioonist. Uuenda kõigepealt rakendust.';
  @override
  String get verhuisFoutKapot =>
      'See fail on rikutud. Vali mõni teine SunMomenti fail, näiteks vanem varukoopia, või loo uus fail.';
  @override
  String get verhuisGeenDeelscherm =>
      'Jagamine ei tööta selles telefonis.';
  @override
  String get verhuisHuizenOntbreken =>
      "Tähelepanu: selles failis on ainult kasutusel olev maja.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: minu andmed';
  @override
  String get verhuisNotitie =>
      'Sinu seaded ja logi SunMomentist. Ava SunMoment uues telefonis ja puuduta esimesel ekraanil „$alElders → $verhuisStart“. Või hiljem: $instellingen → $grpApp → $jeGegevens. Selles on sinu elukoht: jaga seda ainult iseendaga.';
  @override
  String get verhuisStart =>
      'Uus telefon või varukoopia? Taasta oma andmed';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Kas rõdupaneelil on varju?'
      : 'Kas katusel on varju?';
  @override
  String get schaduwUitleg =>
      'Kas päikese ees on puu või maja? Vali, mis kellani või mis kellast alates on paneelid varjus. Neil tundidel arvestab rakendus ainult taeva valgusega, mitte päikesega endaga. Vari liigub aastaaegadega, seega on see hinnang.';
  @override
  String get schaduwTot =>
      'Vari kuni umbes';
  @override
  String get schaduwVanaf =>
      'Vari alates umbes';
  @override
  String get schaduwGeen =>
      'Pole';
  @override
  String ampSpoken(int amps) => '$amps amprit';
  @override
  String kwhSpoken(int kwh) => '$kwh ${_plural(kwh, one: 'kilovatt-tund', other: 'kilovatt-tundi')}';
  @override
  String get autoKlaarVraag =>
      'Mis kellaks peab auto täis olema?';
  @override
  String get autoKwhVraag =>
      'Kui palju sa tavaliselt laed?';
  @override
  String get autoKwhUitleg =>
      'Umbes mitu kWh tavaline laadimine akusse lisab. Paljud autod ja laadijad näitavad seda pärast laadimist. Kui sa ei tea, nimetab rakendus kogu odava ajavahemiku.';
  @override
  String get autoKwhWeetNiet =>
      'Ei tea';
  @override
  String get autoKwhAnders =>
      "Muu kogus";
  @override
  String get autoZelfZetten =>
      'Rakendus ei alusta laadimist ise. Sea see aeg auto rakenduses või laadijas.';
  @override
  String get autoTijdMaaktNietUit =>
      "Auto: hinnad tunniti peaaegu ei erine. Kellaaeg sinu arvet (peaaegu) ei muuda.";
  @override
  String get autoPrijzenNogNiet =>
      "Auto: tunnihindu kuni kellaajani, mil auto peab täis olema, veel pole. Need tulevad tavaliselt pärastlõunal või õhtul.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Selle telefoni seaded ja logi asendatakse failis olevatega.'
      : 'Selle telefoni seaded ja logi asendatakse failis ($datum) olevatega.';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Su pere märkab seda: selle telefoni käivitused asendatakse.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Asendatakse ainult maja $naam. Sinu teised majad jäävad samaks.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Faili teisi maju ei lisata: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Faili teised majad lisatakse: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Auto: lae kella $from–$to. Siis on elekter kõige odavam.'
          : 'Auto: lae kella $from–$to ($kwh\u00A0kWh). Siis on elekter kõige odavam.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Auto: kuni kella $to on elekter igal tunnil ühtviisi odav. Lae siis, kui sulle sobib.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Auto: lae kella $from–$to ($kwh\u00A0kWh). Ainult odavatest tundidest selleks ei piisa.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Auto: kella $to-ni pole $kwh\u00A0kWh jaoks piisavalt aega. Lae kella $from–$to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Selle ajaga mahub umbes $fits\u00A0kWh. Tahad rohkem? Pane jaotises $waar hilisemaks kellaaeg, mis kellaks auto peab täis olema.';
  // top10-c
  @override
  String get feedbackZin =>
      'See lause on vale';
  @override
  String get feedbackZinUitleg =>
      'Kas rakenduses on lause, mis on vale või kõlab imelikult? Kirjuta see allpool ümber ja lisa, kuidas oleks parem. Kaasa lähevad sinu keel ja viimaste ekraanide nimed; näed neid allpool.';
  @override
  String get feedbackZinSjabloon =>
      'Lause rakenduses:\n\nParem oleks nii:\n';
  @override
  String get maandDelenTip =>
      'Jaga pildina';
  @override
  String get deelPlaatjeUitleg =>
      'Seda pilti sa jagad. Sellel pole nime ega asukohta.';
  @override
  String get deelOpPlay =>
      'SunMoment · Google Plays';
  @override
  String get deelInAppStore =>
      'SunMoment · App Store\'is';
  @override
  String get weerdataKortZonder =>
      'Ilm: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Aku jääb napiks alates: ${weekdagLang(weekday)}.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Aku jääb napiks alates: ${weekdagLang(weekday)}. Parim päev pesuks enne seda: ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Üks kWh maksab siis $at, tavalisel ajal $normal. See pole odavam, nii et rakendus ei arvesta siin säästu.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Talv: vähe päikest';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Su rõdukomplekt saab umbes ${const ['jaanuarini', 'veebruarini', 'märtsini', 'aprillini', 'maini', 'juunini', 'juulini', 'augustini', 'septembrini', 'oktoobrini', 'novembrini', 'detsembrini'][maand - 1]} vähe päikest. Päikesepaistelisel päeval näed siin ikka parimat aega.'
      : 'Su paneelid saavad umbes ${const ['jaanuarini', 'veebruarini', 'märtsini', 'aprillini', 'maini', 'juunini', 'juulini', 'augustini', 'septembrini', 'oktoobrini', 'novembrini', 'detsembrini'][maand - 1]} vähe päikest. Päikesepaistelisel päeval näed siin ikka parimat aega.';
  @override
  String netTip(String van, String tot) =>
      "Hea elektrivõrgule: kasuta ajavahemikus $van–$tot nii vähe elektrit kui saad. Valgus, teler ja sülearvuti ei ole probleem.";
  @override
  String get netTipBron =>
      'Allikas: Hollandi valitsus (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Avaneb brauseris';
  @override
  String get nieuwTitel =>
      'Mis on uut';
  @override
  String get nieuwTekst =>
      "Nüüd saad ühendada oma arvesti, inverteri või koduaku, enamasti oma wifis. Siis näed, mis praegu tegelikult toimub, ka graafikutel jaotises „$meerKnop“.";
  @override
  String get onlineTitel =>
      'Mida rakendus võrgus tegi?';
  @override
  String get onlineUitleg =>
      'Viimased 50 korda, kui rakendus internetist midagi tõi või saatis. See loend jääb su telefoni. Kas seal on „Ei õnnestunud“? See on tavaline, kui sul polnud korraks internetti. Rakendus proovib hiljem uuesti. Bunny.net ja Bright Sky on serverid, kust rakendus ilma ja hinnad toob. Selles loendis ei ole: ostmine, jootraha ja hindamine. Neid korraldab su telefon ise Google Play või App Store\'iga.';
  @override
  String get onlineLeeg =>
      'Veel mitte midagi.';
  @override
  String get onlineWissen =>
      "Tühjenda loend";
  @override
  String get onlineVaakGelezen =>
      "Mida rakendus iga minut võrgust loeb, näiteks seadet interneti kaudu, on siin ainult viimased 10 korda.";
  @override
  String get onlineWeerBestanden =>
      'Ilm (oma ilmafailid, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Ilm (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Elektri hinnad (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Võrgutasu (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Saadetud: suur ala su asukoha ümber (umbes ühe riigi suurune). Mitte see, kus sa elad.';
  @override
  String get onlineStuurtPlaats =>
      'Saadetud: su asukoht umbes 10\u00A0km täpsusega ja kuupäev';
  @override
  String get onlineStuurtZone =>
      'Saadetud: su hinnapiirkond ja kuupäev';
  @override
  String get onlineStuurtNetbedrijf =>
      'Saadetud: su võrguettevõte';
  @override
  String get onlineStuurtNiets =>
      'Saadetud: mitte midagi sinu kohta';
  @override
  String get onlineStuurtHuis =>
      'Saadetud: juhuslik kood sinu pere ja selle telefoni jaoks (mitte sinu telefoninumber) ning kontrollnumber. Ülejäänu on krüpteeritud.';
  @override
  String get onlineGelukt =>
      'Õnnestus';
  @override
  String get onlineNietNieuw =>
      'Õnnestus, midagi uut pole';
  @override
  String get onlineMislukt =>
      'Ei õnnestunud';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Müügikulu kWh kohta';
  @override
  String get tariefKostenVraag =>
      'Kui palju maksad iga võrku müüdud kWh eest? Kui mitte midagi, jäta tühjaks.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'See on rohkem kui sinu elektri hind. Kas mõtlesid $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Kuni sul on netoarveldus, säästab iga ise kasutatud kWh müügikulu: umbes $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Kuni sul on netoarveldus, säästab ajastamine vähe. Kas maksad müügikulu? Sisesta see jaotises „Sinu elektrihind“.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Sinu hinnaga säästab iga ise kasutatud kWh praegu $now (müügikulu) ja alates aastast $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Sinu hinnaga: elektri ostmine maksab $prijs\u00A0kWh kohta, müümine annab $terug ja maksab $kosten. Iga ise kasutatud kWh säästab seega $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Kuni sul on netoarveldus, arvatakse müüdud elekter ostetust maha. Müügikulu maksad aga kõige eest, mida müüd. Iga ise kasutatud kWh säästab seega $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Müügikulu: summa, mille ise sisestasid, aastaarvelt või hinnakirjast.';
  @override
  String get waarom =>
      'Miks?';
  @override
  String get waaromMoment =>
      'Miks just see aeg?';
  @override
  String waaromVan(String naam) =>
      '$naam: miks just see aeg?';
  @override
  String get zoRekenenWe =>
      'Nii me arvutame';
  @override
  String get bronnenKop =>
      'Allikad';
  @override
  String get weerBronHint => 'Näitab ilmaandmete allikat';
  @override
  String get alleBronnen =>
      'Kõik allikad';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'Tavalisel ajal (algus $van–$tot) on see keskmiselt ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Rakendus võrdleb algusaegu poole tunni kaupa ja valib alguse, mil päike katab korrad kõige paremini.';
  @override
  String get regelNaWas =>
      'Kuivati käivitub alles siis, kui pesumasin on valmis.';
  @override
  String regelNaVenster(int pct, int min) =>
      'See ei mahu enam päeva kõige päikselisemasse ossa. Pärast seda katab päike veel ${approxPercent(pct)}; alates ${percent(min)} planeerib rakendus selle ikkagi.';
  @override
  String get regelNaElkaar =>
      'Kaks seadet ei kuumene kunagi korraga: järgmine algab pärast eelmise kuumenemist.';
  @override
  String regelTimerPast(String uren) =>
      'Sinu taimer ulatub kõige rohkem $uren ette; see aeg jääb sinna sisse.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Sinu taimer ulatub kõige rohkem $uren ette. Seepärast sead selle alates $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Märkisid, et päeval on keegi kodus.'
      : 'Märkisid, et päeval pole kedagi kodus. Siis käivitab taimer korra ja kuivati töötab ainult siis, kui keegi on kodus.';
  @override
  String regelThuiskomst(String tijd) =>
      'Tuled koju umbes $tijd: siis on kord just valmis.';
  @override
  String get regelOffGrid =>
      'Võrguväline: rakendus planeerib ainult seda, mida su aku ja inverter jõuavad.';
  @override
  String waaromSchatting(String tijd) =>
      'Hinnang ilmaprognoosist ($tijd). Mida kaugemale, seda ebakindlam.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'Parimal ajal annavad su paneelid vaid ${approxKwh(kwh)} rohkem oma päikest kui tavalisel ajal. Alla $grens\u00A0kWh ei nimeta rakendus aega.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag võib pesu saada ${approxKwh(kwhDag)} oma päikest, ${isToday ? 'täna' : 'homme'} ${approxKwh(kwhNu)}. Rakendus ütleb „jäta pesu“ ainult siis, kui hilisem päev annab vähemalt $grens\u00A0kWh rohkem.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Sinu hinnaga: elektri ostmine maksab $prijs\u00A0kWh kohta, müümine annab $terug. Iga ise kasutatud kWh säästab seega $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Sa pole oma hinda sisestanud. Rakendus arvutab sinu riigi hinnanguga: ise kasutatud kWh säästab $bereik. Võtame alumise piiri: $laag.';
  @override
  String get bronSchatting =>
      'Hinnang sinu riigile: SunMomenti enda uuring elektrihindade ja müüdud elektri tasude kohta (oktoober–november 2026).';
  @override
  String get somNietGeteld =>
      'Ei arvestata: ülejäänud elektritarbimist ja seda, mida koduaku teeb.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Arvesse lähevad ainult korrad, mille märkisid „$aan“ või „$timer“.';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n kord: kokku ${approxKwh(kwh)} lisa oma päikest.', other: '$n korda: kokku ${approxKwh(kwh)} lisa oma päikest.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Tavaline aeg ($van–$tot): keskmiselt $prijs\u00A0kWh kohta.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Sinu harjumus ($uren): keskmiselt $prijs\u00A0kWh kohta.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam plaanitud ajal: keskmiselt $prijs\u00A0kWh kohta.';
  @override
  String get somPrijzenEigen =>
      'Hinnad: need, mis sa ise sisestasid.';
  @override
  String somPrijzenVast(String bron) =>
      'Hinnad: nende tundide fikseeritud hinnad ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Täna" : "Homme"} $van–$tot võib hind olla negatiivne. See on hinnang, seega pole see kindel. Mis niikuinii peab töötama, pane siis käima.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Hind võib praegu olla negatiivne, kuni $tot. See on hinnang, seega pole see kindel. Mis niikuinii peab töötama, pane kohe käima.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Kella $van ja $tot vahel võib hind olla negatiivne: võrku andmine võib sulle siis raha maksma minna. Kasuta siis ise nii palju kui saad.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Hinnanguline hind korra ajal: keskmiselt $prijs\u00A0kWh kohta, tõenäoliselt $lo kuni $hi. Tavalisel ajal ($van–$tot) sel päeval: keskmiselt $gewoon. Hinnang, mitte börsihind.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Börsihind korra ajal: keskmiselt $prijs\u00A0kWh kohta. Tavalisel ajal ($van–$tot) sel päeval: keskmiselt $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Koos su võrguettevõtte võrgutasuga, ilma maksude ja müüja marginaalita.'
      : 'Ilma maksude, võrgutasude ja müüja marginaalita.';
  @override
  String regelWakker(String van, String tot) =>
      'Seda, mida ise sisse lülitad, ja kuivatit planeerib rakendus ainult $van–$tot.';
  @override
  String get regelGoedkoopst =>
      'Rakendus valib odavaima aja, mis veel võimalik on.';
  @override
  String get somGoedkoopBeurt =>
      'Iga korra puhul vaatame hinnavahet: võrdlushind miinus hind sel hetkel. See vahe korda korra kWh on sinu sääst. Arvestame sinu oma hindadega sellest hetkest, kui selle märkisid.';
  @override
  String get somTip =>
      'Nõuande kohta: allika kWh × sinu oma hind.';
  @override
  String somMetUren(String som) =>
      'Sinu odavate tundidega: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Ühe hinnaga: $som';
  @override
  String somOpZon(String som) =>
      'Oma päikesega: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Odavad tunnid ja nõuanded: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Päike: ${approxKwh(zon)}. Püsikulu: ${approxKwh(vast)}. Plaanitud korrad: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Aku: ${approxKwh(begin)} päeva alguses, ${approxKwh(eind)} lõpus.';
  @override
  String ogSomKrap(String reserve) =>
      'Napp tähendab: aku on päeva lõpus alla ${approxKwh(reserve)} või saab tühjaks. Nii palju jätab rakendus ise varuks.';
  @override
  String get taalLandWijzig => 'Muuda';
  @override
  String get beveiligingMail =>
      'Turvaprobleem? Saada meile e-kiri.';
  @override
  String get meldingAanzetten => 'Lülita sisse';
  @override
  String get urenOntbreken =>
      'Vali veel, millised tunnid on odavamad. Seni arvestab rakendus ühe hinnaga.';
  @override
  String urenVerlopen(String naam) =>
      'Rakendus ei ole kindel, kas sinu tunnid ($naam) veel kehtivad. Uuenda rakendust või sisesta odavad tunnid ise. Seni arvestab rakendus ühe hinnaga.';
  @override
  String get urenKiezen =>
      'Vali oma odavad tunnid';
  @override
  String get uurprijzenNogNiet =>
      "Selle päeva tunnihinnad pole veel tulnud. Homsed hinnad tulevad tavaliselt pärastlõunal või õhtul.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Ühendust pole, seega selle päeva tunnihinnad pole tulnud.";
  @override
  String dektMetZon(int pct) => 'Päike katab ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} päikest';
  @override
  String morgenTijd(String tijd) => 'homme $tijd';
  @override
  String startMorgenRond(String tijd) => 'Käivitub homme umbes kell $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Sinu võrguettevõte on Ida-Taanis (DK2), sinu koht Lääne-Taanis (DK1). Rakendus kasutab sinu võrguettevõtte hindu.'
      : 'Sinu võrguettevõte on Lääne-Taanis (DK1), sinu koht Ida-Taanis (DK2). Rakendus kasutab sinu võrguettevõtte hindu.';
  @override
  String get teWeinigZonKort =>
      'Sinu paneelid annavad seadmete jaoks liiga vähe elektrit.';
  @override
  String get huisOnder16 =>
      'Kas oled noorem kui 16? Küsi siis enne luba vanemalt.';
  @override
  String get huisQrUitleg =>
      'Kõrvuti? Skanni see kood teise telefoniga: „Mul on kood“, siis „Skanni kood“.';
  @override
  String get huisQrLabel =>
      'Kood QR-koodina. Skanni see teise telefoniga';
  @override
  String get huisScan =>
      'Skanni kood';
  @override
  String get huisScanUitleg =>
      'Suuna kaamera teise telefoni QR-koodile.';
  @override
  String get huisGeenCamera =>
      'Kaamera siin ei tööta. Kleebi või kirjuta kood.';
  @override
  String get kwhWatIs =>
      'Mis on kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh on elektri kogus. Rakendus arvestab ühe pesu kohta umbes $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Mida pikem riba, seda rohkem päikest sel päeval.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Sinu paneelid annavad ${isToday ? 'täna' : 'homme'} seadmete jaoks liiga vähe elektrit. Lülita seadmed sisse, kui sulle sobib.';
  @override
  String get zonVergelijk =>
      clockTexts('Võrreldes tavalise ajaga kella 07:00–22:00: säästuks loetakse ainult sinu oma päikese lisaenergia.');
  @override
  String get checkMeldingKlaar => 'Järgmine teade on ajastatud';
  @override
  String get checkMeldingGeen =>
      'Praegu pole ühtegi teadet ajastatud. Tavaline, kui head hetke pole tulemas või kui see pole su teatepäev.';
  @override
  String get checkGeplandGeenPanelen =>
      'Hommikust teadet pole ajastatud. Tavaline, kui täna odavat hetke enam ei tule või kui täna pole su teatepäev.';
  @override
  String proefStartKort(int dagen) =>
      'Prooviaeg algab, kui sa nuppu puudutad, ja kestab $dagen päeva.';
  @override
  String get plaatsVraag =>
      'Kus sa elad?';
  @override
  String get apparatenVraag =>
      'Milliseid seadmeid sa kasutad?';
  @override
  String get meldingGoedkoop =>
      'Saada mulle teade odavate tundide kohta';
  @override
  String get ogOpHetNet =>
      'Ühendatud elektrivõrku';
  @override
  String get koopGeeftJe =>
      'Osta üks kord ja saad:';
  @override
  String get netbedrijfGeen =>
      'Selle nimega võrguettevõtet ei leitud.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Võrreldes sinu harjumusega: selle päeva keskmine hind kell $uren.';
  @override
  String planScheeltGewoonte(String money) =>
      'Võrreldes sinu harjumusega säästab see plaan sulle umbes $money';
  @override
  String get netbedrijfVraag =>
      'Sinu võrguettevõte';
  @override
  String get netbedrijfHint =>
      'Nimi on sinu arvel.';
  @override
  String get netbedrijfZoek =>
      'Otsi';
  @override
  String get netbedrijfNietGeladen =>
      'Loendit ei õnnestunud laadida. Kontrolli internetiühendust ja proovi uuesti.';
  @override
  String get contractCheckTitel =>
      'Kas sinu leping sobib sulle?';
  @override
  String get contractCheckKanNiet =>
      'Kas sinu leping sobib sulle? Selle lepingu puhul ei oska rakendus seda veel arvutada.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Kordi eelmisel kuul: $beurten. Sinu odavate tundidega lepinguga maksid need ${approx(eigen)}, ühe hinnaga ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Kordi alates $sinds: $beurten. Sinu odavatel tundidel maksid need ${approx(eigen)}, ühe hinnaga ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Kordi eelmisel kuul: $beurten / $nodig. Lepingu kontroll ilmub alates $nodig korrast.';
  @override
  String get contractCheckPast =>
      'Nende seadmete jaoks sobib sinu leping.';
  @override
  String get contractCheckNiet =>
      'Nende seadmete jaoks oleks üks hind olnud odavam.';
  @override
  String get contractCheckScope =>
      'Ainult pesumasina, nõudepesumasina ja pesukuivati kohta. Ülejäänud elekter ei lähe arvesse.';
  @override
  String get prijsEenVergelijk =>
      'Üks hind terve päeva (võrdluseks)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Teade, kui läheb odavaks';
  @override
  String get nuGoedkoopUitleg =>
      'Kui odavad tunnid algavad ja sa pole veel märkinud, et sinu masin töötab.';
  @override
  String get nuGoedkoopTitel =>
      'Nüüd odav';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Hea hetk: $apparaten. Odav kuni $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Proovi SunMomenti $dagen päeva tasuta';
  @override
  String proefStartUitleg(int dagen) =>
      'Prooviaeg algab, kui sa nuppu puudutad, ja kestab $dagen päeva. Pärast seda jääb tasuta ainult tänane kõige päikeselisem hetk.';
  @override
  String get proefStartDicht =>
      'Pärast prooviaega on see lukus, kuni ostad:';
  @override
  String proefStartPrijs(String prijs) =>
      'Täisversioon maksab ühekordselt $prijs. Tellimust pole.';
  @override
  String proefStartKnop(int dagen) =>
      'Alusta $dagen päeva tasuta';
  @override
  String proefGestart(int dagen) =>
      'Sinu prooviaeg algas: $dagen päeva on kõik avatud.';
  @override
  String proefUitlegVast(int dagen) =>
      'Prooviaeg kestab $dagen päeva alates päevast, mil sa selle alustasid.';
  @override
  String get winkelWegIos =>
      'App Store\'iga ei saa praegu ühendust. Ava App Store, vaata, et oled sisse logitud, ja proovi uuesti.';
  @override
  String get geenAankoopIos =>
      'Selle Apple\'i kontoga ostu ei leitud.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Viimati taustal uuendatud: $tijd. Ava SunMoment aeg-ajalt, siis on su teated õiged.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'Kella $tijd teade pole veel tulnud.';
  @override
  String get hulpIntroIos =>
      'Nii jõuavad teated sinuni ka edaspidi:';
  @override
  List<String> get hulpStappenIos => const [
        'Ava SunMoment aeg-ajalt. Siis paneb rakendus järgmiste päevade teated valmis.',
        'Kontrolli, et teated on sees: Seaded → Märguanded → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Lülita sisse rakenduste taustavärskendus: Seaded → Üldine → Rakenduste taustavärskendus → SunMoment. Vähese energia režiim peatab selle.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Hoia sõrme avakuva tühjal kohal. Siis lisa SunMomenti vidin.';
  @override
  String get vooruitTitel =>
      'Täna ehk päikest';
  @override
  String get vooruitTekst =>
      'Ilmaprognoos on vana. Ava SunMoment ja näed tänast plaani.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'Sinu prooviajal: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten kord', other: '$beurten korda'),
        if (tips > 0) _plural(tips, one: '$tips nõuanne', other: '$tips nõuannet'),
      ].join(' ja ')}, ${approxKwh(kwh)} kasutatud${geld == null ? '' : '. See säästis sul hinnanguliselt $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Veel $approxPrefix${_plural(beurten, one: '$beurten kord', other: '$beurten korda')}, siis oled $prijs tagasi teeninud.';
  @override
  String proefAlTerug(String prijs) =>
      'See on hinnanguliselt juba rohkem kui SunMomenti hind $prijs.';
  @override
  String get terugverdiendTitel =>
      'SunMoment on end ära tasunud (hinnang)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Alustamisest saadik on see sulle säästnud ${approx(bespaard)}. SunMoment maksis $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Nii see töötab: rakendus valib kõige päikesepaistelisemad päevad, umbes 2 või 3 nädalas, ${timer ? 'ja ütleb, mitmeks tunniks taimer seada' : 'ja ütleb, mis kell seade sisse lülitada'}. Hall päev? Siis ütleb see, kas tasub oodata.${knop ? ' Puuduta „${timer ? timerGezet : gedaan}“, kui seda teed; rohkem pole vaja meeles pidada.' : ''}'
      : 'Nii see töötab: iga päev näed, mida saad täna säästmiseks teha. Puuduta nuppu, kui seda teed: siis loeb rakendus kokku, mida säästad.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Täna odav' : 'Homme odav'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Kellaajal pole vahet';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Aku täna õhtul ${approxPercent(pct)}' : 'Aku homme õhtul ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Sinu elektrihinna puhul pole kellaaeg oluline. Seepärast ei saada rakendus teateid.';
  @override
  String get ritmeElkeDag => 'Iga päev';
  @override
  String get panelenOngeveer => 'Umbes mitu paneeli?';
  @override
  String panelenGeschat(String panelen) =>
      'Siis arvestab rakendus: $panelen. Plaan on siis hinnang.';
  @override
  String get meerDetails => 'Rohkem üksikasju';
  @override
  String get meesteZon => 'kõige rohkem päikest';
  @override
  String get panelenVraag =>
      'Kas sul on päikesepaneelid?';
  @override
  String get contractVraag =>
      'Kuidas sa elektri eest maksad?';
  @override
  String get contractEen =>
      'Kogu päeva sama hind';
  @override
  String get contractVast =>
      'Kindlatel tundidel odavam';
  @override
  String get contractUur =>
      'Igal tunnil või veerandtunnil eri hind';
  @override
  String get contractHint =>
      'Vaata oma arvet. Kaks või rohkem erinevat hinda kWh kohta: kindlatel tundidel odavam. Üks hind või kaks korda sama hind: kogu päeva sama hind.';
  @override
  String get contractDk =>
      clockTexts('Peaaegu iga võrguettevõte võtab kella 17:00–21:00 rohkem. Rakendus arvestab sellega.');
  @override
  String get contractUurGeen =>
      "Rakendus ei saa sinu koha tunnihindu näidata. Vaata neid oma elektrimüüja rakendusest.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Rakendus ei näita siin praegu enam tunnihindu: me ei tohi neid hindu enam kasutada. Vaata neid oma elektrimüüja rakendusest.";
  @override
  String get welkeUren =>
      'Millised tunnid on odavamad?';
  @override
  String get eigenUren =>
      'Minu oma tunnid';
  @override
  String get goedkoopVan =>
      'Odav alates';
  @override
  String get goedkoopTot =>
      'kuni';
  @override
  String get weekendGoedkoop =>
      'Kogu nädalavahetus odav';
  @override
  String get extraBlok =>
      'Veel üks odav vahemik';
  @override
  String get weekendEigenUren =>
      'Nädalavahetusel teised odavad tunnid';
  @override
  String get seizoenEigenUren =>
      'Suvel või talvel teised odavad tunnid';
  @override
  String get seizoenUitleg =>
      'Vali kuud, kus tunnid on teised. Teistel kuudel kehtivad ülal olevad tunnid.';
  @override
  String get seizoenMaanden =>
      'Millistel kuudel?';
  @override
  String get seizoenGeenMaand =>
      'Vali vähemalt üks kuu. Ilma kuuta need tunnid ei kehti kunagi.';
  @override
  String get seizoenWeekendVoorrang =>
      'Nädalavahetusel kehtib see, mille valisid nädalavahetuseks, ka nendel kuudel.';
  @override
  String get nlVoorstel =>
      'Tavaliselt on nii. Mõnes piirkonnas on teisiti: vaata oma lepingut.';
  @override
  String get prijzenVraag =>
      'Mis maksab üks kWh? Võib jätta tühjaks.';
  @override
  String get bandLaag =>
      'Tasuta või väga odav';
  @override
  String get bandDal =>
      'Odavad tunnid';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Osa programmist töötab odavatel tundidel ($tijd).";
  @override
  String get bandMidden =>
      'Tavalised tunnid';
  @override
  String get bandPiek =>
      'Kallid tunnid';
  @override
  String get prijsPerKwh =>
      'Hind kWh kohta';
  @override
  String get geenGoedkoopMoment =>
      'Täna ei mahu enam ühtki odavat hetke.';
  @override
  String get heleDagGoedkoop =>
      'Täna kehtib kogu päeva sinu madalam tariif. Kellaaeg pole oluline.';
  @override
  String get eenPrijs =>
      'Maksad kogu päeva sama hinda. Siis pole kellaaeg oluline.';
  @override
  String get prijsUitnodiging =>
      'Sisesta oma hinnad, siis näed, palju see säästab.';
  @override
  String get prijzenInvullen =>
      'Sisesta hinnad';
  @override
  String get goedkoopTitel =>
      'Odavad tunnid ja nõuanded';
  @override
  String get goedkoopUitleg =>
      clockTexts('Võrreldes selle päeva keskmise hinnaga kell 07:00–22:00.');
  @override
  String get tipKop =>
      'Nõuanne';
  @override
  String get tipWas30 =>
      'Pese 30 °C juures 40 °C asemel. Siis kulub vaid kolmandik kuni pool elektrist.';
  @override
  String get tipWasEco =>
      'Vali programm eco 40-60. See kasutab keskmiselt 25% vähem elektrit kui puuvillaprogramm.';
  @override
  String get tipWasVol =>
      'Pese alati täis trumliga.';
  @override
  String get tipVaatEco =>
      'Pane nõudepesumasin eco peale. See säästab üle 25% elektrit.';
  @override
  String get tipVaatVol =>
      'Käivita nõudepesumasin alles siis, kui see on täiesti täis. Siis töötab see harvem: alati täis, mitte kolmveerandini täis, säästab peaaegu 20% elektrit.';
  @override
  String get tipVoorspoelen =>
      'Ära loputa nõusid enne sooja veega.';
  @override
  String get tipLijn =>
      'Täna on päikseline. Riputa pesu õue, mitte kuivatisse.';
  @override
  String get tipWarmtepomp =>
      'Soojuspumbaga kuivati kasutab umbes 70% vähem elektrit kui tavaline kuivati.';
  @override
  String get doeIk =>
      'Teen nii';
  @override
  String get nietVoorMij =>
      'Pole minu jaoks';
  @override
  String get tipGeteld =>
      'Arvestatud';
  @override
  String contractHintLand(String naam) =>
      'Arvel on selle nimi: $naam.';
  @override
  String bron(String b) =>
      'Allikas: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} odavatel tundidel';
  @override
  String tipScheelt(String x) =>
      'Säästab ${approx(x)} iga kord.';
  @override
  String goedkoopWeek(int n) =>
      'Sel nädalal $n× odavatel tundidel';
  @override
  String tipsAantal(int n) =>
      'Tehtud nõuanded: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Odav: $uren${weekend ? ', kogu nädalavahetus' : ''}${zondag ? ', kogu pühapäeva' : ''}${feestdagen ? ' ja riigipühadel' : ''}';
  @override
  String get huisNieuweCode =>
      'Loo uus ühenduskood';
  @override
  String get huisNieuweCodeVraag =>
      'Tee seda, kui koodi on kellelgi, kes ei tohi sinu kordi näha, näiteks vanas telefonis. See telefon kasutab pärast seda ainult uut koodi. Palu teistel pereliikmetel uus kood varsti üks kord sisestada: seni näeb vana koodi omanik ikka, mida nad jagavad.';
  @override
  String get huisNieuweCodeKnop =>
      'Loo uus kood';
  @override
  String get huisNieuweCodeGemaakt =>
      'Uus kood on loodud. Saada see teistele pereliikmetele.';
  @override
  String get huisVerhuisd =>
      'Keegi perest lõi uue koodi. Küsi uut koodi ja sisesta see allpool.';
  @override
  String get huisOpnieuwKoppelen =>
      'Pärast varukoopia taastamist pole see telefon enam ühendatud. Ühenda see uuesti.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Teade ajastatud kellaks $tijd.',
        DayNote.sent => 'Teade saadetud kell $tijd.',
        DayNote.heldBack => 'Kella $tijd teade pole veel tulnud: Android hoiab seda kinni.',
        DayNote.off => 'Teadet pole: hommikune teade on välja lülitatud.',
        DayNote.quiet => 'Teadet pole: teated on peatatud.',
        DayNote.noForecast => 'Teadet pole: ilmaprognoosi veel polnud.',
        DayNote.trialOver => 'Teadet pole: prooviaeg on läbi.',
        DayNote.trialNotStarted => 'Teadet pole: prooviaeg pole veel alanud.',
        DayNote.otherZone => 'Teadet pole: su telefon oli teises ajavööndis.',
        DayNote.noGoodMoment => 'Teadet pole: head päikesehetke polnud.',
        DayNote.rhythm => 'Teadet pole: see polnud su päikselisemate päevade hulgas.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Teadet pole: sama päike nagu eelmistel päevadel ja nende kohta tuli juba teade.',
        DayNote.notRun => 'Teadet pole: rakendus ei saanud planeerida.',
      };
  @override
  String get meldingPerDag => 'Päevade kaupa';
  @override
  String get checkAllesGoed => 'Selles telefonis on teate jaoks kõik korras.';
  @override
  String get fixMeldingen => 'Lülita teated sisse';
  @override
  String get fixBatterij => 'Ava aku seade';
  @override
  String fixUitleg(String merk) => 'Abi: $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} oma päikeseenergiat';
  @override
  String planScheelt(String money) => 'See plaan säästab sulle umbes $money';
  @override
  String get overzichtTitel =>
      "Sinu sääst";
  @override
  String get dezeWeek => 'Sel nädalal';
  @override
  String get dezeMaand => 'Sel kuul';
  @override
  String get sindsBegin => 'Algusest';
  @override
  String waardVanaf(String money, int year) =>
      'Kui netoarveldus lõpeb ($year), on sama palju oma päikest väärt ${approx(money)}. Mida sa seni teed, käib veel netoarvelduse alla.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Hinnang: kui palju iga kord umbes kasutab. Raha: sinu oma päikese lisaenergia, korda kui palju selle kWh on väärtuslikum kui võrku müüdud.'
      : 'Hinnang: kui palju iga kord umbes kasutab.';
  @override
  String get overzichtSamen =>
      'Nädal ja kuu loevad kogu pere. Algusest: ainult sinu enda korrad.';
  @override
  String get voorwaarden => 'Tingimused';
  @override
  String get koopGeldTerug =>
      "Pole rahul? 14 päeva jooksul pärast ostu saad oma raha tagasi.";
  @override
  String get ogVraag =>
      "Ühendus elektrivõrguga puudub (maja, suvila, paat, matkaauto)";
  @override
  String get ogVraagUitleg =>
      'Suvila, paadi, matkaauto või maja jaoks, kus on ainult paneelid ja aku. Rakendus arvestab siis kWh-des ja akus, mitte rahas.';
  @override
  String get ogTitel =>
      'Võrguväline süsteem ja aku';
  @override
  String ogKort(String kwh, int pct) =>
      'Aku $kwh\u00A0kWh, kasutatav ${percent(pct)}';
  @override
  String get ogBatterijKwh =>
      'Kui suur on sinu aku?';
  @override
  String get ogBatterijKwhHint =>
      'Volt × Ah ÷ 1000. Näiteks 12\u00A0V × 200\u00A0Ah = 2,4 kWh.';
  @override
  String get ogSoort =>
      'Aku tüüp';
  @override
  String get ogLithium =>
      'Liitium (LiFePO4)';
  @override
  String get ogLood =>
      'Pliiaku, AGM või geel';
  @override
  String ogBruikbaar(int pct) =>
      'Kasutad akust kõige rohkem ${percent(pct)}';
  @override
  String get ogBruikbaarUitleg =>
      'Pliiaku kestab palju vähem, kui tühjendad selle alla poole. See kulub ka siis, kui see jääb kauaks täiesti täis laadimata. Lae see aeg-ajalt täiesti täis.';
  @override
  String get ogVerbruik =>
      'Kulu päevas ilma suurte seadmeteta';
  @override
  String get ogVerbruikUitleg =>
      'Külmik, tuled, pump, laadimine ja sinu inverter ise. Mitte pesumasin: selle planeerib rakendus.';
  @override
  String get ogSchatten =>
      'Aita hinnata';
  @override
  String ogApparaat(int n) =>
      'Seade $n';
  @override
  String get ogWatt =>
      'Vatti';
  @override
  String get ogUren =>
      'Tundi päevas';
  @override
  String ogSchatting(String kwh) =>
      'Kokku ${approxKwh(kwh)} päevas';
  @override
  String get ogOmvormer =>
      'Mitu vatti sinu inverter anda suudab?';
  @override
  String get ogOmvormerUitleg =>
      'See on andmesildil. Jäta tühjaks, kui sa ei tea.';
  @override
  String get ogWaarschuw =>
      'Hoiata mind napi päeva eelõhtul';
  @override
  String get ogKaartTitel =>
      'Sinu aku';
  @override
  String ogNu(int pct) =>
      'Praegu ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Täna õhtul ${approxPercent(pct)}' : 'Homme õhtul ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Täna üle: ${approxKwh(kwh)} pesu jaoks.' : 'Homme üle: ${approxKwh(kwh)} pesu jaoks.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Täna jätkub püsikuluks, suurtele seadmetele jääb vähe.' : 'Homme jätkub püsikuluks, suurtele seadmetele jääb vähe.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Täna jääb napiks: kasuta elektrit säästlikult või kavanda generaatori kasutamine.' : 'Homme jääb napiks: kasuta elektrit säästlikult või kavanda generaatori kasutamine.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Napiks jääb alates: ${weekdagLang(weekday)}. Parem pese varem.';
  @override
  String get ogGeschat =>
      'Hinnang: rakendus ei tea, kui täis su aku on.';
  @override
  String get ogStandKnop =>
      'Kui täis see praegu on?';
  @override
  String get ogStandVraag =>
      'Kui täis on su aku praegu?';
  @override
  String get ogStandUitleg =>
      'Vaata akumonitorist või inverterist.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Täna akusse ei mahu: $names.' : 'Homme akusse ei mahu: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Sinu inverteri jaoks liiga võimas: $names.';
  @override
  String get ogKoudeWas =>
      "Külm pesu ei soojenda vett ja vajab palju vähem elektrit.";
  @override
  String get ogMeldingTitel =>
      'Homme jääb elektrit napiks';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Su aku saab homme umbes kell $tijd tõenäoliselt tühjaks. Kasuta elektrit säästlikult või kavanda generaatori kasutamine.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Su aku saab homme tõenäoliselt tühjaks. Kasuta elektrit säästlikult või kavanda generaatori kasutamine.' : 'Su aku langeb homme umbes ${percent(pct)}-ni. Kasuta elektrit säästlikult.';
  @override
  String get prijsKop => 'Börsihinnaga leping';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Odavaim aeg${nacht ? ' (öösel)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Elekter on ${isToday ? 'täna' : 'homme'} $venster kallis.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Börsihind on ${isToday ? "täna" : "homme"} $van–$tot alla nulli. Elekter on siis päeva odavaim. Mis niikuinii peab töötama, pane siis käima.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Börsihind on praegu alla nulli, kuni $tot. Elekter on praegu päeva odavaim. Mis niikuinii peab töötama, pane kohe käima.";
  @override
  String get prijsBron =>
      'Börsihinnad (börsihinnaga leping): Energinet (www.energidataservice.dk), CC BY 4.0. Rakendus järjestab need päeva kaupa.';
  @override
  String get schattingLabel =>
      "Hinnang";
  @override
  String get schattingLabelUitleg =>
      "Hinnang, mitte börsihind. Puuduta selgituse nägemiseks.";
  @override
  String get schattingUitlegTitel =>
      "Nii teeme selle hinnangu";
  @override
  String get schattingKopEigen =>
      "Meie oma arvutus";
  @override
  String get schattingKopHoe =>
      "Nii me arvutame";
  @override
  String get schattingKopGoed =>
      "Kui hea on hinnang?";
  @override
  String get schattingKopBronnen =>
      "Allikad";
  @override
  String get schattingKopNiet =>
      "Mida me ei kasuta";
  @override
  String get schattingEigen =>
      "Rakenduse tunnihinnad on hinnang, mille SunMoment ise teeb. See ei ole päris börsihind ja päris hind võib olla teistsugune. Seepärast ei näe sa hinnangu puhul summat selle kohta, mis üks kWh sulle maksab.";
  @override
  String get schattingMethodeNu =>
      "Elektribörs avaldab iga päev homsed tunnihinnad. Rakendusel ei ole neid hindu sinu riigi kohta, seega arvutame need ise. Alustame naaberriikide börsihindadest, nagu Energinet need avatud litsentsiga avaldab, ja kohandame neid Saksamaa ja Taani tuule, päikese ja elektritarbimise prognoosidega.";
  @override
  String get schattingMethodeVooruit =>
      "Päevade jaoks, millel veel hinda pole, arvutame ette. Vaatame ainult selle piirkonna viimaste päevade päris hindu ning päeva ja kellaaega. Ilmaprognoose me siin ei kasuta. Mida kaugemale ette, seda ebakindlam.";
  @override
  String schattingFout(String cent) =>
      "Keskmiselt erines hinnang päris hinnast umbes $cent senti kWh kohta.";
  @override
  String schattingTop3(int n) =>
      "Kui vaadata päeva 3 odavaimat tundi, oli hinnangul neist keskmiselt $n 10-st õige.";
  @override
  String schattingBand(int n) =>
      "Mõnikord näed vahemikku: „tõenäoliselt … ja … vahel“. $n juhul 10-st jäi päris hind sellesse vahemikku.";
  @override
  String get schattingNietTeMeten =>
      "Sinu riigi enda kohta ei saa me seda mõõta, sest meil ei ole päris hinda. Seepärast mõõdame sarnastes piirkondades, mille päris hinda me teame. Sinu riigis võib hinnang rohkem mööda minna.";
  @override
  String get schattingAchterafGemeten =>
      "Mõõdame seda, võrreldes hinnangut hiljem päris hinnaga.";
  @override
  String schattingGemetenOp(String waar) =>
      "Mõõdetud: $waar.";
  @override
  String get schattingZekerHoog =>
      "Kindlus: kõrge.";
  @override
  String get schattingZekerMiddel =>
      "Kindlus: keskmine. Kasuta hinnangut suunana, mitte lubadusena.";
  @override
  String get schattingZekerLaag =>
      "Kindlus: madal. Kasuta hinnangut ainult jämeda suunana.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Neid arve uuendati $datum.";
  @override
  String get schattingBronnenUitleg =>
      "Hinnang on meie oma töö, tehtud avatud andmetest. Oleme neid andmeid töödelnud. Andmete autorid ei ole hinnangut teinud ega heaks kiitnud.";
  @override
  String get schattingNiet =>
      "Sinu kohta ei lähe midagi kaasa: rakendus laadib ainult sinu hinnapiirkonna faili ja see on seal kõigile sama. Nagu iga päringu puhul, näeb server sinu IP-aadressi (vt privaatsuspoliitikat). Me ei kasuta tasulisi börsiandmeid, ainult avaandmeid litsentsiga või kirjaliku loaga.";
  @override
  String get schattingTwijfel =>
      "Kahtled? Vaata oma elektrimüüja rakendust: seal on sinu päris hind.";
  @override
  String get schattingWebsite =>
      "Rohkem selgitust meie veebilehel";
  @override
  String get schattingNietBeschikbaar =>
      "Sinu piirkonna jaoks ei ole praegu tunnihinna hinnangut. Rakendus ei kasuta siis tunnihindu.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "Sinu omaga sarnastes piirkondades erines hinnang päris börsihinnast keskmiselt umbes $cent senti kWh kohta.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Mõni päev ette on raske öelda, millised tunnid on kõige odavamad. Päeva 3 odavaimast tunnist oli hinnangul keskmiselt ainult $n 10-st õige, umbes sama tihti kui siis, kui lihtsalt eelmist nädalat vaadata. Hinnang ütleb peamiselt, kas päev tuleb odav või kallis.";
  @override
  String get schattingAchtervoegsel =>
      " (hinnang)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Uus-Meremaa tunnihinnad tulevad alles samal päeval, tavaliselt hommikupoolikul.";
  @override
  String get prijsBronNz =>
      "Tunnihinnad Uus-Meremaal: Electricity Authority prognoos, CC BY 4.0. Rakendus järjestab need päeva kaupa.";
  @override
  String prijsBronPse(String dag) =>
      "Tunnihinnad Poolas: RCE, PSE S.A. (raporty.pse.pl), alla laaditud $dag. Rakendus on andmeid töödelnud ja järjestab need päeva kaupa.";
  @override
  String get prijsOntarioRpp =>
      "Enamik Ontario majapidamisi maksab kindlat ajavööndi tariifi. Vali see ainult siis, kui sinu elektri hind muutub iga tund koos turuga.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Eeldatavasti odav${nacht ? ' (öösel)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Oodatav hulgihind on ${isToday ? "täna" : "homme"} $van–$tot alla nulli. Elekter on siis tõenäoliselt päeva odavaim. Mis niikuinii peab töötama, pane siis käima.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Oodatav hulgihind on praegu alla nulli, kuni $tot. Elekter on praegu tõenäoliselt päeva odavaim. Mis niikuinii peab töötama, pane kohe käima.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Oodatav hulgihind korra ajal: keskmiselt $prijs\u00A0kWh kohta. Tavalisel ajal ($van–$tot) sel päeval: keskmiselt $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Oodatav hulgihind alla 0: $venster";
  @override
  String get prijsBronIeso =>
      "Tunnihinnad Ontarios: IESO. © Independent Electricity System Operator; vt kasutustingimusi aadressil www.ieso.ca. Rakendus järjestab need päeva kaupa.";
  @override
  String get prijsSchattingBron =>
      'Hinnangulised tunnihinnad: meie oma hinnang, mitte börsihind. Tehtud naaberriikide börsihindadest (Allikas: Energinet, www.energidataservice.dk) ja Saksa prognoosidest (Allikas: Bundesnetzagentur | SMARD.de), CC BY 4.0, töödeldud. Tegelik hind võib erineda.';
  @override
  String get prijsBronAemo =>
      'Börsihinnad (börsihinnaga leping) Austraalias. Allikas: AEMO. Rakendus järjestab need päeva kaupa.';
  @override
  String tariefBedoelJe(String amount) =>
      'See on 1 kWh kohta liiga palju. Kas mõtlesid $amount?';
  @override
  String get tariefTitel =>
      'Sinu elektrihind';
  @override
  String get tariefPrijsKort =>
      'Elektri hind kWh kohta';
  @override
  String get tariefPrijsVraag =>
      'Kui palju maksad kWh eest? Koos maksude ja käibemaksuga. See on sinu arvel.';
  @override
  String get tariefTerugKort =>
      'Müügihind kWh kohta';
  @override
  String get tariefTerugVraag =>
      'Kui palju saad iga võrku müüdud kWh eest? Kui ei saa midagi, kirjuta 0.';
  @override
  String get tariefSaldeerVraag =>
      'Mul on netoarveldus / mu arvesti käib tagurpidi';
  @override
  String get tariefSaldeerUitleg =>
      'Võrku antud elekter tasaarveldatakse võrgust võetuga.';
  @override
  String get tariefSaldeerTot =>
      'Kuni mis aasta lõpuni?';
  @override
  String get tariefWeetNiet =>
      'Ei tea';
  @override
  String get btwFout =>
      "Sisesta protsent vahemikus 0–50, näiteks 24 või 9,5.";
  @override
  String get tariefFout =>
      'Kirjuta summa kWh kohta, koma või punktiga.';
  @override
  String tariefSchatting(String gap) =>
      'Hinnang sinu riigile: ise kasutatud kWh on umbes $gap väärtuslikum kui võrku müüdud.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Saad siiski tasu võrku müüdud elektri eest? Siis kirjuta oma hind.';
  @override
  String get tariefUitnodiging =>
      'Kirjuta oma elektrihind, siis näed, mida see annab.';
  @override
  String get tariefInvullen =>
      'Kirjuta elektrihind';
  @override
  String get metJouwTarief =>
      'sinu hinnaga';
  @override
  String get tariefSaldeert =>
      'Kuni sul on netoarveldus, säästab ajastamine arvel vähe.';
  @override
  String get tariefGeenVerschil =>
      'Sinu hinnaga ei ole ise kasutatud elekter väärtuslikum kui müüdud. Ajastamine annab siis vähe.';
  @override
  String maandBespaard(String money) =>
      'See säästis sulle ${approx(money)}';
  @override
  String get tariefWissen =>
      'Tühjenda';
  @override
  String maandNaam(int month) => _kuud[month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} oma päikeseenergiaga';
  }

  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Koos: ' : ''}$runs× oma päikeseenergiaga, '
      '$days päeval';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Umbes $kwh\u00A0kWh kasutatud heal ajal (hinnang)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Koos: ' : ''}$runs× oma päikeseenergiaga sel nädalal, '
      '$days päeval';
  @override
  String get kaartSluiten => 'Sulge';
  @override
  String datumKort(DateTime d) => '${d.day}. ${const [
        'jaan', 'veebr', 'märts', 'apr', 'mai', 'juuni', 'juuli', 'aug',
        'sept', 'okt', 'nov', 'dets'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday)}, ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 päeva';
  @override
  String get pauzeWeek => '1 nädal';
  @override
  String get pauze2Weken => '2 nädalat';
  @override
  String get pauzeDatum => 'Vali kuupäev…';
  @override
  String pauzeTot(String datum) => 'Peatatud kuni $datum (k.a)';
  @override
  String pauzeKort(String datum) => 'peatatud kuni $datum (k.a)';
  @override
  String pauzeVandaag(String datum) => 'Teated peatatud kuni $datum (k.a)';
  @override
  String pauzeCheck(String datum) => 'Sinu teated on peatatud kuni $datum (kaasa arvatud).';
  @override
  String get pauzeWeerAan => 'Lülita uuesti sisse';
  @override
  String get snelMorgenKort => 'Homme';
  @override
  String get snelMorgenLang => 'Homne plaan';
  @override
  String get snelDelenKort => 'Jaga';
  @override
  String get snelDelenLang => 'Jaga plaani';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Nii palju päikest pole su rõdukomplekt saanud alates ${d.day}. ${_kuustSeest[d.month - 1]}.'
      : 'Nii palju päikest pole su katus saanud alates ${d.day}. ${_kuustSeest[d.month - 1]}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Nii palju päikest pole su rõdukomplekt saanud $maanden kuu jooksul.'
      : 'Nii palju päikest pole su katus saanud $maanden kuu jooksul.';
  @override
  String get perWeekKop => 'Nädalas';
  @override
  String get perWeekGeleerd => 'Nii tihti sa neid käivitasid.';
  @override
  String get kloptGisteren => 'Kas eile pidas paika?';
  @override
  String get weetJePrecies => 'Tead täpset arvu? Sisesta kWh';
  @override
  String get nietPerWeek => 'mitte kunagi';
  @override
  String zetTimerOp(String uren) => 'Sea taimeriks $uren';
  @override
  String klaarRondZin(String tijd) => 'Valmis umbes kell $tijd.';
  @override
  String startZelfRond(String tijd) => 'See käivitub ise umbes kell $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Sea ${_plural(n, one: 'taimer', other: 'taimerid')} '
      '${vanaf == null ? 'homme hommikul' : 'homme alates kella $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Sinu ${isToday ? 'tänane' : 'homne'} plaan';
  @override
  String get kiesEerstTimer => 'Vali kõigepealt oma taimer';
  @override
  String voorstelLabel(String namen) => 'soovitus: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Salvestatud. Veel $n ${_plural(n, one: 'päev', other: 'päeva')} ja prognoos kohandub su paneelidega.';
  @override
  String get opbrengstLeert => 'Salvestatud. Prognoos kohandub su paneelidega.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Rakendus ootab nüüd ${percent(pct)} ${lager ? 'vähem' : 'rohkem'}. Ta õppis seda $dagen sisestatud päeva põhjal.';
  // begin il
  @override
  String get ilTitel =>
      'Inverterist õppimine';
  @override
  String get ilUitleg =>
      'Õhtul loeb rakendus, kui palju elektrit su paneelid sel päeval tootsid. Nii sobib prognoos su katusega aina paremini. Seade peab mõõtma kõiki su paneele.';
  @override
  String get ilWacht =>
      'Ühtegi tervet päeva pole veel mõõdetud. Ava rakendus kahel õhtul järjest, pärast päikeseloojangut ja kodus.';
  @override
  String ilControle(int n) =>
      'Mõõdetud päevi: $n/5. Pärast seda õpib rakendus neist.';
  @override
  String ilAnders(String paneel) =>
      'Mõõtmine erineb palju sellest, mida rakendus ootab. Seepärast rakendus sellest ei õpi. Kas seade mõõdab kõiki su paneele? Kas su andmed jaotises „$paneel“ on õiged?';
  @override
  String ilLeert(int n) =>
      'Rakendus õpib su paneelidest. Mõõdetud päevi: $n.';
  @override
  String get ilWeg =>
      'Mõõdetud päevad on eemaldatud. Sinu enda sisestatu jääb alles.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Rakendus ootab nüüd ${percent(pct)} ${lager ? 'vähem' : 'rohkem'}. Ta õppis seda sinu mõõdetud toodangust.';
  @override
  String get ilFactorGoed =>
      'Prognoos vastab sinu mõõdetud toodangule.';
  @override
  String ilMarge(int pct) =>
      'Viiest päevast neljal erines su paneelide toodang oodatust kõige rohkem ${percent(pct)}.';
  @override
  String ilWaakhond(String titel) =>
      'Kas „$titel“ on sees? Siis läheb arvesse ka see, mida rakendus ise mõõdab. Sinu enda sisestatu on tähtsam.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Prognoos vastab sinu sisestatule ($dagen päeva).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Kasuta ${isToday ? 'tänast' : 'homset'} päeva: pärast seda tuleb tõenäoliselt '
      '${switch (n) { 2 => 'kaks palju vähema päikesega päeva', 3 => 'kolm palju vähema päikesega päeva', _ => 'mõni palju vähema päikesega päev' }}.';
  @override
  String get grijsNa => ' Pärast seda vähem päikest.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Nädalas: $lijst.${geleerd ? ' Nii tihti sa neid käivitasid.' : ''}';
  @override
  String get voorstelAanpassen => 'Muuda';
  @override
  String get hoeVaakPerWeek => 'Mitu korda nädalas iga seade töötab?';
  @override
  String get geenVoorstel => 'Soovitust pole';
  @override
  String heroTimerNu(String namen) => 'Sea taimer kohe: $namen';
  @override
  String heroAanNu(String namen) => 'Lülita kohe sisse: $namen';
  @override
  String get statusTimerNu => 'Sea taimer kohe';
  @override
  String get statusAanNu => 'Lülita kohe sisse';
  @override
  String get timerGezet => 'Taimer seatud';
  @override
  String timerGezetRond(String tijd) =>
      'Taimer seatud · käivitub umbes kell $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => 'Taimer seatud: $apparaat';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Oodata ${isToday ? 'täna' : 'homme'}: ${approxKwh(kwh)} su katuselt';
  @override
  String get koopGratis => 'Jääb tasuta: tänane kõige päikeselisem hetk.';
  @override
  String get koopOok => 'Osta üks kord ja saad lisaks:';
  @override
  List<String> get koopPunten => const [
        'Plaan koos taimeri seadetega',
        'Teated',
        'Homne ja lähipäevad',
        'Vidin',
        'Auto ja boiler',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat käivitatud';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Märgitud.'
          : '$apparaat käivitatud. Märgitud.';
  @override
  String aangezetOm(String tijd) => 'Käivitatud kell $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat on käivitatud';
  @override
  String get opbrengstFout => 'Sisesta arv, näiteks 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Eile ootas rakendus $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "See on rohkem, kui su paneelid ühe päevaga anda saavad. Kas seal on Wh? Siis jaga 1000-ga.";
  @override
  String andereTijdzone(String plaats) =>
      'Ajad on kohaliku aja järgi ($plaats). Teated on peatatud, kuni su telefon on teises ajavööndis.';
  @override
  String zonweekBespaard(String money) => 'Säästetud algusest: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Alates $year. aastast säästab see umbes $money';
  @override
  String get waakhond => 'Toodangu valvur';
  @override
  String get waakhondUnknown =>
      'Andmeid pole veel piisavalt. Sisesta aeg-ajalt päeva toodang ja rakendus jälgib, kas su paneelid annavad nii palju, kui peaksid.';
  @override
  String waakhondHealthy(int pct) =>
      'Su paneelid annavad umbes ${percent(pct)} sellest, mida rakendus ootab. Paistab korras.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Su paneelid annavad umbes ${percent(pct)} sellest, mida rakendus ootab: veidi vähem kui tavaliselt. Hoia silm peal (vari, mustus?).';
  @override
  String waakhondCheck(int pct) =>
      'Su paneelid on juba mõnda aega andnud umbes ${percent(pct)} sellest, mida rakendus ootab. Kontrolli oma süsteemi: vaata inverteri rakendust ja helista paigaldajale, seni kui garantii veel kehtib.';
  @override
  String get voerOpbrengstIn => 'Sisesta eilne toodang';
  @override
  String get opbrengstVraag => 'Mitu kWh näitas su inverteri rakendus eile?';
  @override
  String get opbrengstVeld => 'Eilne toodang';
  @override
  String get waakhondUitlegTitel => 'Mida valvur teeb?';
  @override
  String get waakhondUitleg =>
      'Rakendus arvutab iga päev, kui palju elektrit su paneelid peaksid tootma.\n\nSisesta aeg-ajalt, mida su inverteri rakendus näitab. Valvur võrdleb siis neid kahte arvu. Arvesse lähevad ainult piisavalt päikeselised päevad.\n\nKui oled sisestanud vähemalt 5 sellist päeva, võrdleb valvur viimati sisestatud päevade (kuni 20) keskmist oodatuga. Tulemust näed siin vaates „Täna“. Kui see on selgelt liiga madal, võib midagi viga olla: inverter, mis aina välja lülitub, katkine paneel, mustus või uus vari.\n\nRakendus kasutab sinu sisestatut ka prognoosi täpsustamiseks. Viimased päevad loevad kõige rohkem.\n\nKui sa midagi ei sisesta, ei tee valvur midagi.';
  @override
  String get begrepen => 'Selge';
  @override
  String get opslaan => 'Salvesta';
  @override
  String get annuleren => 'Tühista';
  @override
  String get opbrengstBedankt => 'Salvestatud. Valvur tegeleb sellega.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Täna' : 'Homme';
    final dayLower = isToday ? 'täna' : 'homme';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ${approxPercent(pct)} vähem rõdukomplekti kuumuse tõttu (hinnang).'
          : '$day ${approxPercent(pct)} vähem katuse kuumuse tõttu (hinnang).',
      ExplanationKind.heavyClouds =>
        'Paks pilvkate $dayLower: su paneelid annavad vähe.',
      ExplanationKind.mixedClouds =>
        '$day tõenäoliselt vahelduv pilvisus: päike tuleb ja läheb.',
      ExplanationKind.evenGrey =>
        '$day tõenäoliselt ühtlaselt hall (udu või õhuke pilvekiht): paneelid annavad terve päeva vähem.',
      ExplanationKind.clearCool =>
        'Selge ja piisavalt jahe – parimad tingimused su paneelidele.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: selge taevas, kuid sel aastaajal on päike su rõdukomplekti jaoks liiga madalal.'
          : '$day: selge taevas, kuid sel aastaajal on päike su katuse jaoks liiga madalal.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Täna päikeseline' : 'Vahelduv pilvisus'}: $window';
  @override
  String get tikVoorPlan => ' Puuduta, et näha kogu plaani.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Homme päikeseline' : 'Homme vahelduv pilvisus'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: täna õhtul taimerile $uren. Siis on see homme umbes kell $tijd valmis.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: täna õhtul taimerile $uren. Siis käivitub see homme umbes kell $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: sea täna õhtul lõpuajaks $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: lülita sisse homme kell $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: su taimer ei ulatu veel nii kaugele. Sea see homme hommikul.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: su taimer ei ulatu veel nii kaugele. Sea see alates kella $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Täna vähe päikest' : 'Homme vähe päikest';
  @override
  String get widgetOud => 'Ava SunMoment, et näha uut plaani';
  @override
  String widgetBijgewerkt(String tijd) => 'uuendatud $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'uuendatud ${opDag(weekday)} kell $tijd';
  @override
  String get widgetPinTitel => 'Pane SunMoment avakuvale';
  @override
  String get widgetPinUitleg => 'Vaata tänast plaani rakendust avamata.';
  @override
  String get widgetPinKnop => 'Lisa vidin';
  @override
  String get nietNu => 'Mitte praegu';

  @override
  String get feedbackTitel => 'Tagasiside ja abi';
  @override
  String get feedbackRij => 'Saada meile sõnum';
  @override
  String feedbackNaar(String email) => 'Meie e-posti aadress: $email';
  @override
  String get feedbackUitleg =>
      'Midagi on valesti või on sul idee? Sõnum läheb sinu enda e-posti või sõnumirakenduse kaudu. Kirjuta julgelt eesti keeles.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Midagi on valesti',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Idee',
    FeedbackKind.melding => 'Teade ei saabu',
    FeedbackKind.anders => 'Muu',
  };
  @override
  String get feedbackBericht => 'Sinu sõnum';
  @override
  String get feedbackTechInfo => 'Lisa tehniline teave';
  @override
  String get feedbackTechUitleg =>
      'Aitab probleeme parandada. Ei nime ega aadressi, aga sinu asukoht ja seaded: allpool näed täpselt, mis kaasa läheb. Sinu meilirakendus saadab siiski sinu e-posti aadressi.';
  @override
  String get feedbackVersturen => 'Saada';
  @override
  String get feedbackKopieer => 'Kopeeri';
  @override
  String get feedbackGekopieerd => 'Kopeeritud. Kleebi see e-kirja või sõnumisse.';
  @override
  String get feedbackGeenApp =>
      'Saatmiseks ei leitud rakendust. Tekst on kopeeritud; kleebi see e-kirja või sõnumisse.';
  @override
  String get feedbackGeenAppVraag =>
      'Saatmiseks ei leitud ühtegi rakendust. Kas kopeerida tekst, et see ise e-kirja või sõnumisse kleepida?';
  @override
  String get techInfoKop => 'Tehniline teave (võid selle kustutada)';
  @override
  String get beoordeel => 'Hinda SunMomenti';
  @override
  String get checkTitel => 'Teadete kontroll';
  @override
  String checkToestemming(bool ok) => ok
      ? 'SunMomenti teated on sisse lülitatud'
      : 'SunMomenti teated on välja lülitatud';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'Kategooria „$naam“ on sees'
      : 'Kategooria „$naam“ on Androidis väljas';
  @override
  String get checkBatterijOfStop =>
      "Akusäästja võib teate peatada. Või sundpeatasid SunMomenti telefoni seadetes? Siis on plaanitud teated kadunud, kuni rakenduse uuesti avad.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Aku: piiranguteta'
      : 'Akusäästja võib teadet takistada';
  @override
  String checkGepland(bool ok) => ok
      ? 'Järgmine hommikune teade on ajastatud'
      : 'Hommikust teadet pole ajastatud. See on tavaline, kui päikest on vähe või kui see pole su kõige päikeselisemate päevade hulgas.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Rakendus pole veel taustal uuendanud. See juhtub ööpäeva jooksul.'
      : 'Viimati taustal uuendatud: $tijd';
  @override
  String get openAppInstellingen => 'Ava rakenduse seaded';

  @override
  String weetjesTitel(Country c) => 'Hea teada';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Lülita seadmed sisse üksteise järel', 'Pesumasin ja nõudepesumasin võtavad kõige rohkem elektrit kuumutamise ajal. Üksteise järel mahub suurem osa sinu päikeseenergiasse.');
  static const _weetje2 = ('Koduaku: arvuta enne', 'Aku tasuvusaeg on sageli palju aastaid. Arvuta oma tarbimisega.');
  static const _weetje3 = ('Kasuta kuivatit ainult siis, kui keegi on kodus', 'Ohutuseksperdid soovitavad kuivatit mitte kasutada, kui kedagi pole kodus. Pane suitsuandur ruumi, kus see seisab.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'Netoarveldus lõpeb korraga 1. jaanuaril 2027',
        'Seda ei vähendata järk-järgult. Pärast seda on ise kasutatud elekter palju väärtuslikum kui võrku antud elekter.',
      ),
      (
        'Fikseeritud leping ei säilita tavaliselt netoarveldust',
        'Alates 2027. aastast maksad energiamaksu ja käibemaksu kogu võrguelektrilt, ka fikseeritud lepinguga. Ainult siis, kui leping sõna-sõnalt lubab netoarveldust, võib olla teisiti. Loe see läbi.',
      ),
      (
        'Alates 2027. aastast on oma tarbimine väärt umbes 0,22⁠–⁠0,30 € kWh kohta',
        'Võrku andmine ei too enamiku fikseeritud lepingute puhul netona peaaegu midagi: 0 kuni 3 senti kWh kohta.',
      ),
      (
        'Ära lülita paneele välja',
        'Fikseeritud lepinguga see ei tasu end ära. Ainult börsihinnaga lepinguga, negatiivsete hindade korral, võib sel mõtet olla.',
      ),
      (
        'Koduaku ei tasu end tavaliselt (veel) ära',
        'See kestab sageli umbes 10 aastat, kuid tasuvusaeg võib olla 15 aastat või rohkem. Toetust pole.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'Võrk on kõige koormatum 16:00–21:00',
        'Valitsus palub neil tundidel vähem elektrit kasutada. Valgus, sülearvuti, teler ja toidu tegemine pole siis probleem.',
      ),
      (
        'Paneelid katusel: tavaliselt luba pole vaja',
        'Paneelidel peab olema katusega sama kalle. Mõnikord on luba siiski vaja, näiteks kui kohalik plaan seda ei luba. Sinu omavalitsus teab.',
      ),
      (
        'Registreeri oma päikesepaneelid',
        'See on seadusega kohustuslik ja käib energieleveren.nl kaudu. Võrguettevõte vajab seda teavet.',
      ),
      (
        'Registreeri ka koduaku',
        'Kas su aku on võrguga ühendatud ja selle võimsus on 0,8\u00A0kW või rohkem? Siis registreeri see ise energieleveren.nl kaudu.',
      ),
      (
        'Päikesepaneelid kodul: käibemaks 0%',
        'Ka paigaldusel pole käibemaksu. Mitme funktsiooniga paneelidel, näiteks PVT-paneelidel, päikesekollektoritel või akendes olevatel paneelidel, on käibemaks siiski 21%.',
      ),
      (
        'Käibemaks müüdud elektrilt: enamasti pole vaja midagi teha',
        'Kes annab elektrit võrku, on ametlikult käibemaksukohustuslane. Ilma KMKR-numbrita ja kuni 15\u00A0000 vatti tippvõimsusega paneelidega ei pea sa midagi tegema.',
      ),
      (
        'Mai on kõige päikesepaistelisem kuu',
        'Mais paistab päike Hollandis keskmiselt 223 tundi, rohkem kui üheski teises kuus.',
      ),
      (
        'Detsembris kümme korda vähem päikest kui juunis',
        'Terve päeva peale on päikesekiirgus detsembris vaid kümnendik juuni omast. Talvel toodavad paneelid seega palju vähem elektrit.',
      ),
      (
        'Läänerannikul paistab päike kõige rohkem',
        'Ka läänepoolsetel Vatt-saartel. Merelt puhuva tuulega tekib külma merevee tõttu vähem rünkpilvi.',
      ),
      (
        'Suvel on päike kõige tugevam umbes pool kaks',
        'Mitte keskpäeval: Hollandis on päike suvel kõige kõrgemal umbes pool kaks. Siis on see kõige tugevam.',
      ),
      (
        '2025. aastal oli elektri hind 581 tundi negatiivne',
        'Seda elektribörsil, umbes 7% aastast. Põhjus: rohkem päikese- ja tuuleelektrit, kui vaja, päikeselistel ja tuulistel kevad- ja suvepäevadel.',
      ),
      (
        'Nõudepesumasin: vali eco-programm',
        'See kestab kauem, kuid kasutab üle 25% vähem elektrit kui tavaprogramm. Alati täis, mitte kolmveerandi täis, säästab veel ligi 20%.',
      ),
    ],
    Country.be => const [
      (
        'Võrku andmine toob vähe sisse',
        'Iga võrku antud kWh eest saad vaid mõne sendi. Võrguelekter maksab kergesti 25 senti või rohkem. Oma päikeseenergia kasutamine säästab kõige rohkem.',
      ),
      (
        'Võimsustasu: väldi suuri tippe',
        'Võrguettevõte mõõdab igal kuul veerandtunni, mil sa võtad võrgust kõige rohkem elektrit. Maksad nende kuutippude 12 kuu keskmise järgi, vähemalt 2,5 kW. Lülita seadmed sisse üksteise järel, mitte korraga.',
      ),
      (
        'Odavad võrgutunnid kella 11–17',
        'Alates 2026. aastast on päeva-/öötariifil odavad tunnid iga päev kella 11–17 ja ka öösel. See sobib päikesepaisteliste tundidega.',
      ),
      (
        'Vanemad süsteemid: tagurpidi käiv arvesti kuni 2030',
        'Enne 2024. aastat paigaldatud kuni 10\u00A0kW süsteemid säilitavad selle 2030. aasta lõpuni, ka digitaalse arvestiga. Nende jaoks annab ajastus praegu vähe. Uuematel või suurematel süsteemidel seda pole.',
      ),
      (
        'Pistikpaneelid: jää alla 800 W',
        'Alla 800 W ei pea digitaalse arvesti korral registreerima. Vana arvesti korral pead 30 päeva jooksul Fluviusele teatama.',
      ),
      (
        'Vaata oma tarbimist Mijn Fluviuses',
        'Digitaalse arvestiga näed seal veerandtunni kaupa, mida võrgust võtad ja võrku annad.',
      ),
      (
        'Brüssel: uued võrgutasud 2028. ja 2030. aastal',
        'Alates 1. jaanuarist 2028 sõltub osa võrgutasust sinu kodule antud võimsusest, mitte sellest, millal elektrit kasutad. Alates 1. jaanuarist 2030 on kolm plokki: tipp 17:00\u2060–\u206022:00, päev 07:00\u2060–\u206017:00, öö 22:00\u2060–\u206007:00.',
      ),
      (
        'Eraldi öötariif lõpeb 1. jaanuaril 2028',
        'Siis lõpeb boileri või salvestava kütte eraldi öötariif täielikult, samuti signaal, mis need sisse lülitab. Seni lülitab võrk sellise boileri sisse: see ei vaja taimerit.',
      ),
      _weetje2,
      (
        'Kasuta kuivatit, kui oled kodus',
        'Päästeteenistus soovitab seda. Veendu, et suitsuandur töötab.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'Juuli on kõige päikselisem kuu, mitte juuni',
        'Juunis on päevad kõige pikemad, kuid juulis paistab päike keskmiselt kõige rohkem. Nii mõõdab Belgia ilmainstituut (KMI) Uccle\'is.',
      ),
      (
        'Börsihinnaga leping: hind iga veerandtunni kohta',
        'Börsihinnaga lepinguga muutub sinu elektri hind iga veerand tunni järel. Homsed hinnad on teada päev ette. Selleks on vaja digitaalset arvestit.',
      ),
      (
        'Soojuspumpboiler: soe vesi päikeseelektrist',
        'Soojuspumpboiler kasutab palju vähem elektrit kui tavaline elektriboiler. Lase tal vett soojendada siis, kui paneelid toodavad, keskpäeva paiku.',
      ),
      (
        'Võrku antud elekter ei tõsta su tippu',
        'Võimsustasu puhul loeb ainult elekter, mille võtad võrgust. Kui su paneelid annavad palju elektrit võrku, ei tõuse su tipp sellest.',
      ),
      (
        'Võrgutasud 2027: umbes 498\u00A0€ aastas',
        '2027. aastal maksab keskmine Flandria leibkond elektri võrgutasudeks umbes 498\u00A0€ koos käibemaksuga. See on 35\u00A0€ rohkem kui 2026. aastal.',
      ),
      (
        'Digitaalne arvesti kõigile juuliks 2029',
        'Hiljemalt 1.\u00A0juuliks 2029 peavad kõik vanad arvestid Flandrias olema asendatud digitaalse arvestiga.',
      ),
      (
        'Stroomvoorspeller näitab päikest ja tuult',
        'See Flandria valitsuse veebileht hindab igal tunnil, kui palju elektrit tuleb päikesest ja tuulest, ka omavalitsuste kaupa. Seal on ka homne prognoos.',
      ),
      (
        'Tarif Impact: kolm hinda päevas',
        'Digitaalse arvestiga saad paluda müüjalt tarif Impact\'i. Võrk on siis kõige odavam kell 01:00\u2060–\u206007:00 ja 11:00\u2060–\u206017:00 ning kõige kallim kell 17:00\u2060–\u206022:00.',
      ),
      (
        'Ka nädalavahetusel on kalleid tunde',
        'Alates 2026. aastast pole nädalavahetus päeva- ja ööhinnaga enam täiesti odav. Ka laupäeval ja pühapäeval maksab elekter rohkem kell 07:00\u2060–\u206011:00 ja 17:00\u2060–\u206022:00.',
      ),
      (
        'Digitaalne arvesti: tasuta, kõigile 2029. aasta lõpuks',
        'Vana arvesti vahetamine digitaalse vastu on tasuta. 31.\u00A0detsembriks 2029 peaksid kõik Valloonia arvestid olema digitaalsed.',
      ),
      (
        'Brüssel: nutiarvesti soovi korral, lisatasuta',
        'Iga Brüsseli leibkond võib paluda Sibelgal paigaldada nutiarvesti ilma lisatasuta. Maksad ainult uue liitumise või lisaarvesti eest.',
      ),
      (
        'Brüssel: kogu nädalavahetus on odav aeg',
        'Päeva- ja ööarvestiga maksad Brüsselis madalat hinda öösel, kogu nädalavahetuse ja riigipühadel. Kõrgem hind kehtib ainult tööpäevadel päeval.',
      ),
    ],
    Country.de => const [
      (
        'Oma elektri kasutamine tasub kõige rohkem',
        'Uued väikesed süsteemid saavad iga võrku antud kWh eest umbes 7,7 senti (2026). Võrguelekter maksab keskmiselt umbes 37 senti. Iga ise kasutatud kWh on seega palju väärtuslikum.',
      ),
      (
        'Solarspitzengesetz: kasuta elektrit keskpäeval',
        'Alates 25. veebruarist 2025 tohivad uued süsteemid ilma nutiarvestita anda võrku kuni 60% oma tippvõimsusest. Nutiarvestiga ei maksta tasu, kui börsihind on negatiivne.',
      ),
      (
        'Rõdupaneelid: võrku antud elekter ei too peaaegu midagi',
        'Rõdusüsteemil võib olla kuni 800 W inverter ja 2 000 W paneele. Registreeri need Marktstammdatenregisteris. Võrku läinud elektri eest peaaegu kunagi ei maksta.',
      ),
      _weetje1,
      (
        'Koduaku: arvuta enne',
        'Aku ei tasu end ära igas kodus. See sõltub su elektrihinnast, võrku andmise tasust ja sellest, kui palju elektrit õhtul kasutad.',
      ),
      (
        'Kasuta kuivatit ainult siis, kui keegi on kodus',
        'Stiftung Warentest soovitab kuivatit mitte järelevalveta käitada, näiteks kui oled ära. Pane suitsuandur ruumi, kus see seisab.',
      ),
      (
        'Laadija või soojuspump: võrk võib võimsust vähendada',
        'Võrguettevõte võib vähendada uute laadijate, soojuspumpade ja koduakude võimsust, kuid ei lülita neid kunagi täiesti välja. Ajapõhine võrgutasu on ainult koos sellise seadmega ja kehtib kogu sama arvesti elektrile.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Päikesepaneelidelt ja akult käibemaksu ei ole',
        'Kodu peal või juures olevatelt päikesepaneelidelt sa käibemaksu ei maksa. Sama kehtib inverteri, paigalduse ja koduaku kohta.',
      ),
      (
        'Üürnik või korteriomanik: võid küsida rõdupaneele',
        'Üürileandja peab rõdupaneelid põhimõtteliselt lubama; ainult teistsugune välimus pole põhjus keelduda, otsustas föderaalne ülemkohus. Omanditud korteris peavad teised omanikud need samuti lubama, kuid otsustavad, kuidas.',
      ),
      (
        'Päikeseelektrilt tulumaksu ei ole',
        'Mida kuni 30 kWp paneelid ühepereelamul teenivad, on tulumaksust vaba. Sama kehtib võrku saadetud elektri tasu kohta.',
      ),
      (
        'Iga müüja peab pakkuma dünaamilist hinda',
        'Alates 2025. aastast peab iga elektrimüüja pakkuma dünaamilist hinda. Selleks on vaja nutiarvestit. Võid seda ise küsida; ühekordne tasu kuni 100 eurot loetakse mõistlikuks.',
      ),
      (
        'Börsihind muutub iga veerand tunni järel',
        'Alates 2025. aasta oktoobrist on elektribörsil hind iga veerand tunni kohta. Järgmise päeva pakkumised peavad olema esitatud kella 12:00-ks, nii et pärastlõunal on homsed hinnad teada.',
      ),
      (
        '573 tundi negatiivse hinnaga',
        '2025. aastal oli elektri börsihind negatiivne 573 tundi, rohkem kui 2024. aastal (457 tundi). Dünaamilise hinnaga on need tunnid kõige odavam aeg pesu pesta.',
      ),
      (
        'Talvel palju vähem päikest',
        'Juunis ja juulis langeb igale ruutmeetrile keskmiselt üle 160 kWh päikesevalgust, detsembris alla 20 kWh. Talvel annavad su paneelid seega palju vähem.',
      ),
      (
        'Külmad päikesepaistelised päevad sobivad paneelidele',
        'Päikesepaneelid töötavad külmaga tõhusamalt. Selge ja külm päev annab seetõttu üsna palju elektrit.',
      ),
      (
        'Lühike pesu elektrit ei säästa',
        'Lühike programm säästab aega, mitte energiat. Temperatuur loeb palju rohkem kui kestus. Tavalise pesu jaoks vali Eco-programm.',
      ),
      (
        'Nõudepesumasin: ära loputa enne',
        'Täis nõudepesumasin Eco-programmiga kulutab vähem kui käsitsi pesemine. Ära loputa nõusid enne, eriti mitte sooja veega.',
      ),
      (
        '2025: päikeseelektri rekordaasta',
        '2025. aastal tuli 16% Saksamaal toodetud elektrist päikesepaneelidest: 70,1 miljardit kWh. See on terve aasta kohta kõige rohkem alates loendamise algusest 2018. aastal.',
      ),
      (
        'Jaga oma päikeseelektrit teistega',
        'Alates 1. juunist 2026 peab sinu võrguettevõte võimaldama jagada sinu jaama elektrit teistega oma võrgupiirkonnas (energy sharing). Ülejäänud elektri ostavad nad endiselt müüjalt.',
      ),
    ],
    Country.at => const [
      (
        'Ise kasutamine on tavaliselt rohkem väärt',
        'Paljud müüjad maksavad iga võrku antud kWh eest vaid umbes 2⁠–⁠6 senti (2026). OeMAG maksab turuhinda, mis määratakse igal kuul uuesti. Võrguelekter maksab palju rohkem.',
      ),
      (
        'Uued süsteemid: võrguettevõte võib piirata 70%-ni',
        'Uute või laiendatud süsteemide puhul võib võrguettevõte piirata võrku antavat võimsust 70%-ni paneelide võimsusest. Kodu annab siis võrku vaid umbes 2% aastas vähem. Kasuta päikselistel keskpäevadel rohkem ise.',
      ),
      _weetje1,
      (
        'Koduaku: arvuta enne',
        'Aku tasuvusaeg on sageli palju aastaid. Mõni liidumaa annab toetust, näiteks Burgenland. Arvuta oma tarbimisega.',
      ),
      _weetje3,
      (
        'Suvi: odavam võrk kell 10:00\u2060–\u206016:00',
        'Alates 1. aprillist kuni 30. septembrini on võrgutasu kWh kohta iga päev kell 10:00\u2060–\u206016:00 20% madalam (2026). See ajavahemik tuleb tagasi ka 2027. aastal. Vajad nutiarvestit, mis mõõdab tarbimist iga veerandtunni järel.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Jaga päikeseenergiat ilma ühinguta',
        'Uue elektriseaduse (ElWG) järgi võid päikeseenergiat jagada ka otselepinguga (P2P). Ühingut ei pea enam asutama. Hinna lepite ise kokku, see võib olla ka tasuta.',
      ),
      (
        'Energiaühistu: jagatud elektrilt vähem makse',
        'Taastuvenergia kogukonnas (EEG) ei maksa sa jagatud elektrilt elektriaktsiisi ega taastuvenergia tasu. Kohalikus või piirkondlikus tsoonis on ka võrgutasu madalam.',
      ),
      (
        'Lühike tipp sisselülitamisel ei loe iseenesest',
        'Uue kõrgeima tipu hinna jaoks loeb terve veerandtunni keskmine. Mõni minut suurt võimsust seadme sisselülitamisel ei tee seda veerandtundi iseenesest kalliks.',
      ),
      (
        'Alates oktoobrist 2027: talveööl odavam võrk',
        '1. oktoobrist 31. märtsini on võrgutasu igal ööl kell 23:00–05:00 madalam, esimest korda oktoobris 2027. Võrguettevõte peab saama su nutiarvestit iga veerandtunni järel lugeda.',
      ),
      (
        'Veerandtunnine mõõtmine: sageli lülitad selle ise sisse',
        'Suvise odavama võrgutasu jaoks on vaja nutiarvestit, mis mõõdab iga veerandtunni järel. Tavaliselt saad selle ise kliendiportaalis sisse lülitada.',
      ),
      (
        'Börsihinnaga leping ei sobi kõigile',
        'Börsihinnaga lepingu puhul muutub hind iga tund või isegi iga veerandtund ning hinnad selguvad alles eelmisel päeval. Kui kasutad elektrit peamiselt varahommikul ja õhtul, on ministeeriumi sõnul fikseeritud hind tõenäoliselt parem.',
      ),
      (
        'Sotsiaaltariif: 6 senti energia iga kWh eest',
        'Kui oled ORF-i maksust vabastatud (mitte üliõpilasena), maksad energia eest vaid 6 senti kWh kohta, kuni 2900 kWh aastas. Võrgutasu, maksud ja tasud lisanduvad.',
      ),
      (
        'Soojuspump: kuni 5000 eurot toetust 2027. aastal',
        'Kui vahetad õli-, gaasi- või söekütte või elektrilised salvestusahjud soojuspumba vastu, saad 2027. aastal kuni 5000 eurot, kuni raha jätkub. Taotle enne, kui midagi tellid: varasem töö ei lähe arvesse.',
      ),
      (
        'Päikest on piirkonniti väga erinevalt',
        'Neusiedl am Sees paistab päike keskmiselt umbes 2100 tundi aastas, Krimmlis vaid umbes 1360 tundi. Kui palju päikeseenergiat toodad, sõltub seega palju elukohast.',
      ),
      (
        'Umbes 11 GW päikesepaneele',
        '2025. aasta lõpus oli Austrias umbes 11 GW päikesepaneele. Ainuüksi 2025. aastal lisandus umbes 1,8 GW.',
      ),
      (
        'Rohkem elektriautosid kui bensiini- ja diiselautosid kokku',
        '2026. aasta oktoobris registreeriti Austrias 8434 uut elektriautot. Teist kuud järjest oli neid rohkem kui uusi bensiini- ja diiselautosid kokku.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Pistikpaneelid: alla 800 W',
        'Alla 800 vati ei vaja sa võrguühenduse lepingut. Teata võrguettevõttele kaks nädalat enne, kui selle sisse lülitad.',
      ),
      (
        'Alates 2027. aastast: sinu suurim veerandtund hakkab lugema',
        'Alates 2027. aastast arvestab võrguettevõte ka sinu kuu suurimat veerandtundi. Algusaeg erineb võrgupiirkonniti. Hiljemalt 1. juulist 2028 kehtib see kõigile. Kasuta suuri seadmeid üksteise järel: nii püsib tipp madal.',
      ),
    ],
    Country.ch => const [
      (
        'Oma tarbimine annab umbes 15⁠–⁠20 Rp kWh kohta rohkem kui võrku andmine',
        '2026. aastal maksab võrguelekter umbes 27,7 Rp kWh kohta (mediaan). Võrku antud päikeseenergia eest saab 6⁠–⁠13 Rp, sõltuvalt elektriettevõttest.',
      ),
      (
        'Oma elektri kasutamine tasub kõige rohkem',
        'Alates 1. jaanuarist 2027 maksab võrguelekter umbes 26,5 Rp kWh kohta (mediaan). Võrku antud elektri eest saab palju vähem, nii et oma tarbimine säästab kõige rohkem.',
      ),
      (
        "Paljud võrguettevõtted: võrku kuni 70%",
        "Paljud võrguettevõtted (näiteks CKW ja WWZ) lubavad uutel süsteemidel ja uue inverteriga süsteemidel anda võrku kuni 70% paneelide võimsusest. Alates 1. jaanuarist 2026 lubab seadus neil nii piirata kõige rohkem 3% aastatoodangust. Kasuta päikselistel keskpäevadel rohkem ise.",
      ),
      (
        'Alates 2027. aastast võib tasu järgida turuhinda',
        'Alates 1. jaanuarist 2027 võib su elektriettevõte maksta võrku andmise hetke hinda. Päikeselistel keskpäevadel on see hind sageli madal. Väikestel süsteemidel on seadusega ette nähtud miinimum.',
      ),
      (
        'Vaata oma öö- ja keskpäevatariifi',
        'Paljud elektriettevõtted loobuvad odavast öötariifist. Mõned teevad nüüd hoopis keskpäeva odavamaks. Vaata oma tariifilehte, enne kui masinaid öösel käitad.',
      ),
      (
        'Pistikpaneelid: kuni 600 W',
        'Väikesed pistikuga päikesesüsteemid on lubatud kuni 600 vatini. Teata võrguettevõttele enne, kui need sisse lülitad.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Jaga päikeseenergiat naabritega: 40% väiksem võrgutasu",
        "Alates 1. jaanuarist 2026 võid samas võrgupiirkonnas olevate naabritega luua kohaliku elektrikogukonna (LEG). Jagatud päikeseenergia eest maksad 40% väiksemat võrgutasu või 20%, kui elekter peab minema läbi trafo.",
      ),
      (
        "Väikesed jaamad: vähemalt 6 Rp kWh kohta",
        "Alla 30 kW jaamad saavad võrku antud päikeseenergia eest seaduse järgi vähemalt 6 Rp kWh kohta. Kui turuhind on madalam, maksab võrguettevõte vahe iga kvartal juurde.",
      ),
      (
        "Järsud paneelid saavad boonuse",
        "Kas su paneelid on vähemalt 75-kraadise kaldega, näiteks fassaadil? Siis lisab Pronovo ühekordsele toetusele boonuse: 400 CHF kW kohta, kui need on fassaadi sisse ehitatud, ja 200 CHF kW kohta, kui need on selle külge paigaldatud.",
      ),
      (
        "Ühekordne toetus alates 2 kW",
        "Pronovo ühekordset toetust saavad ainult vähemalt 2 kW jaamad püsival kohal. Väike pistikupaneel selle alla ei kuulu.",
      ),
      (
        "2027: energia ja võrk maksavad peaaegu sama palju",
        "2027. aastal maksab tavaline majapidamine umbes 11,35 Rp kWh kohta energia ja 10,94 Rp võrgu eest (mediaan). Sinu valla hinna leiad lehelt strompreis.elcom.admin.ch.",
      ),
      (
        "Dünaamilised võrgutasud on nüüd lubatud",
        "Alates 2026. aastast tohib võrguettevõte küsida dünaamilist võrgutasu, mis premeerib tarbimist, kui võrk on rahulik. Kui see on tema standardtariif, peab ta pakkuma ka dünaamilise osata tariifi.",
      ),
      (
        "Pesumasin: umbes 10% sinu elektrist",
        "Pesumasin kasutab keskmiselt umbes 10% majapidamise elektrist. Vali säästuprogramm 20\u2060–\u206030 kraadiga: see kestab kauem, aga kiirprogramm kulutab palju rohkem elektrit ja vett.",
      ),
      (
        "Nõudepesumasin on parem kui käsitsi pesemine",
        "Kaasaegne nõudepesumasin kulutab samade nõude jaoks poole vähem vett ja veerandi võrra vähem elektrit kui käsitsi pesemine. Käivita see alles täis olles ja ära loputa nõusid enne.",
      ),
      (
        "Päikeseenergia katab peaaegu 14% tarbimisest",
        "2025. aastal tootsid Šveitsi päikesepaneelid 7948 GWh elektrit. See on 13,7% kogu elektrist, mida riik sel aastal tarbis.",
      ),
      (
        "Aprillis oli päikeseenergia väärt vaid 2,3 Rp",
        "Aprillis 2026 oli päikeseenergia turul keskmiselt väärt vaid 2,3 Rp kWh kohta (ilma käibemaksuta). Võrguelekter maksab üle kümne korra rohkem. Oma tarbimine tasub end kevadel seega eriti ära.",
      ),
      (
        "Vaata, kui palju päikest su katus saab",
        "Lehel sonnendach.ch näitab föderaalvalitsus iga katuse kohta, kui palju elektrit ja sooja see anda võib. Fassaadide jaoks on ka oma versioon.",
      ),
      (
        "Auto seisab 23 tundi ööpäevas",
        "EnergieSchweizi andmetel seisab sõiduauto keskmiselt 23 tundi ööpäevas. Seega on sageli aega elektriautot päikese käes laadida.",
      ),
    ],
    Country.li => const [
      (
        'Küsi, mida saad võrku antud elektri eest',
        'Võrdle võrku antud elektri tasu oma elektrihinnaga. Kui võrguelekter maksab rohkem, säästab oma tarbimine kõige rohkem.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'Alates 2027. aastast: loeb sinu suurim veerandtund',
        'Alates 1. jaanuarist 2027 võtab Liechtensteinische Kraftwerke (LKW) 2,10 CHF kW kohta kuu suurima veerandtunni eest ja lisaks 2,10 Rp kWh kohta kella 17:00\u2060–\u206022:00. Lülita seadmed sisse üksteise järel.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Võrku andmine: iga veerandtunni börsihind',
        'LKW turuhinnapõhise tasu puhul saab võrku antud elekter iga veerandtunni börsihinna, kuid mitte kunagi alla nulli. Päikeselistel pärastlõunatel on hind sageli madal: siis tasub ise kasutada kõige rohkem.',
      ),
      (
        '303 tundi alla nulli hinda',
        '2025. aastal oli elektribörsi hind alla nulli 303 tundi. Paljude päikesepaneelide tõttu juhtub seda üha sagedamini. Kõige madalam oli see 11. mail kell 13:00\u2060–\u206014:00.',
      ),
      (
        'Võrk on suvel odavam',
        '2027. aastal maksab LKW võrk 1. aprillist 30. septembrini 6,70 Rp kWh kohta. Oktoobrist märtsini on see 8,80 Rp kWh kohta (ilma käibemaksuta).',
      ),
      (
        'LKWfree: alates 2027 hind iga veerandtunni kohta',
        'Alates 2027 järgib dünaamiline tariif LKWfree iga veerandtunni börsihinda, lisaks 1,40 Rp kWh kohta. Homseid hindu näed päev ette.',
      ),
      (
        'Teine tariif? Ainult 1. jaanuarist või 1. juulist',
        'LKW juures saad tariifi vahetada ainult 1. jaanuarist või 1. juulist. Teata kaks kuud ette: 1. juuliks seega hiljemalt aprilli lõpus.',
      ),
      (
        'Päikesepaneelid: riik annab 650 CHF kWp kohta',
        'Olemasoleval katusel annab riik 650 CHF kWp kohta, seega 10 kWp eest 6500 CHF. Vald lisab tavaliselt kuni sama summa. Küsi oma vallast.',
      ),
      (
        'Toetus? Enne kinnitus, siis alusta',
        'Alusta päikesepaneelide või soojuspumbaga alles siis, kui toetus on kinnitatud. Kui alustad varem, kaotad õiguse toetusele.',
      ),
      (
        'Soojuspumbaga boiler: 750 CHF toetust',
        'Sooja vee soojuspumbaga boileri jaoks annab riik 750 CHF. Toetust saab üks boiler eluaseme kohta.',
      ),
      (
        'Iga kolmas hoone toodab päikeseelektrit',
        '2025. aasta lõpus oli Liechtensteinis 3852 päikeseelektrijaama, kokku 87,1 MWp. Nii toodab umbes kolmandik kõigist hoonetest ise päikeseelektrit.',
      ),
      (
        'Pese 20 kraadi juures',
        'Mitte väga must pesu saab 20 kraadi juures hästi puhtaks, ütleb LKW. See säästab kuni 70% energiat võrreldes pesuga 60 kraadi juures.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Pistikpaneelid: kuni 600 W',
        'Väikesed pistikuga päikesesüsteemid on lubatud kuni 600 vatini. Registreeri oma süsteem LKW-s. LKW kohandab su arvesti tasuta.',
      ),
    ],
    Country.lu => const [
      (
        'Anda võrku või kasutada ise?',
        'Vaata, mida saad võrku antud elektri eest, ja võrdle seda oma elektrihinnaga. Kui võrguelekter maksab rohkem, tasub oma tarbimine kõige rohkem.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Fikseeritud tasu 2027. aastal alustavatele',
        'Kui sinu kuni 10 kWp süsteem hakkab 2027. aastal võrku elektrit andma, on fikseeritud tasu 0,1293 eurot kWh eest. 10 kuni 30 kWp süsteemidel on see 0,1215 eurot.',
      ),
      (
        'Klimabonus või fikseeritud tasu',
        'Kui saad uutele päikesepaneelidele Klimabonus-toetust, loobud fikseeritud tasust võrku antud elektri eest. Ülejäägi võid siiski müüa turuhinnaga.',
      ),
      (
        'Klimabonus otse arvelt maha',
        'Alates 1. jaanuarist 2027 saab uute päikesepaneelide Klimabonus-toetuse, akuga või ilma, arvelt otse maha arvata. Ettevõte peab andma sulle kogu summa allahindlusena.',
      ),
      (
        'Koduaku: kuni 2\u00A0250 eurot Klimabonus-toetust',
        'Päikesepaneelide juurde käiva koduaku eest saad Klimabonus-toetust. Aku peab olema vähemalt 2 kWh; alates 9 kWh saad suurima summa, 2\u00A0250 eurot.',
      ),
      (
        'Soojuspump: suurem Klimabonus juuni 2027 lõpuni',
        'Kui tellid olemasolevasse koju soojuspumba hiljemalt 30. juunil 2027, on Klimabonus suurem. Arve peab siis olema esitatud hiljemalt 31. detsembril 2028.',
      ),
      (
        'Sinu nutiarvesti mõõdab iga veerand tundi',
        'Creose Smarty arvesti salvestab sinu elektrikulu iga veerand tunni järel. Arvestil on pesa eraldi ekraani või nutikodu süsteemi jaoks.',
      ),
      (
        'Juuli: kuus korda rohkem päikest kui detsember',
        'MeteoLuxi järgi paistab päike juulis keskmiselt umbes kuus korda kauem kui detsembris. Sinu paneelid annavad talvel seega palju vähem elektrit.',
      ),
      (
        'Päike on suurim elektriallikas',
        '2025. aastal tuli 34% Luksemburgis toodetud elektrist päikesest. Esimest korda jõudis päike tuulest ette.',
      ),
      (
        'Vanem süsteem? Tasuta üle omatarbimisele',
        'Kas sinu vanem süsteem annab kogu elektri võrku? Võid ilma lisakuluta minna üle elektri ise kasutamisele. Võta selleks ühendust oma võrguettevõttega.',
      ),
      (
        'Kuivati: vali triikimiskuiv',
        'Triikimiskuiva programm kasutab vähem energiat kui kapikuiv. Veel parem: kuivata pesu õues ja tsentrifuugi see enne korralikult.',
      ),
      (
        'Elektrihinna toetus ka 2027. aastal',
        'Valitsus on kokku leppinud, et maksab 2027. aastal edasi 4 senti kWh kohta (koos käibemaksuga) sinu elektri hinnast. See kehtib majapidamistele, kes kasutavad alla 25\u00A0000 kWh aastas.',
      ),
      (
        'Võrgutasu: jälgi oma võimsust',
        'Alates 1. jaanuarist 2025 on igal majapidamisel võrdlusvõimsus. Kui kasutad korraga rohkem elektrit, maksab see lisaosa kWh kohta rohkem. Enamiku majapidamiste jaoks on vahe praegu väike. Abiks on seadmete kasutamine üksteise järel.',
      ),
    ],
    Country.gb => const [
      (
        'Oma päikeseenergia on väärt rohkem kui müüdud',
        'Iga ise kasutatud ühik (kWh) säästab jaanuari–märtsi 2027 hinnalae järgi umbes 33 penni. Enamik müügitariife maksab ühiku eest 3–15 penni.',
      ),
      (
        'Vaata, mida su müügitariif maksab',
        'Suured müüjad peavad maksma iga võrku antud ühiku eest rohkem kui 0 penni. Mõned maksavad vaid umbes 3 penni; oma klientidele mõeldud tariifid maksavad sageli 12 kuni 15 penni. Võrku antud elektri ostja ei pea olema sinu elektrimüüja.',
      ),
      (
        'Vana Feed-in Tariff? Iga kasutatud ühik loeb',
        'Vana Feed-in Tariffi ja müügiarvesti puudumise korral loetakse võrku antuks tavaliselt pool su paneelide toodangust. Suurem oma tarbimine seda tasu ei vähenda.',
      ),
      (
        'Pistikpaneelid on lubatud alates 27. augustist 2026',
        'Inglismaal, Šotimaal ja Walesis võid kasutada ühte heakskiidetud, kuni 800 W pistikkomplekti kodu kohta. Osta terviklik komplekt. Põhja-Iirimaal pole see veel lubatud.',
      ),
      (
        'Elektrilt käibemaksu ei ole kuni 31. märtsini 2027',
        'Kodune elekter on 1. oktoobrist 2026 kuni 31. märtsini 2027 käibemaksuta. Ka paigaldaja paigaldatud päikesepaneelidel ja akudel on seni 0% käibemaks.',
      ),
      (
        'Põhja-Iirimaa: oma tarbimine tasub kõige rohkem',
        'Power NI on alates juulist 2026 küsinud umbes 34 penni ühiku eest koos käibemaksuga. Võrku antud elektri eest maksab see 11,88 penni ühiku kohta 1. oktoobrist 2026 kuni 30. septembrini 2027, kord aastas.',
      ),
      (
        'Elektriauto: laadija võib alustada hiljem',
        'Uued kodulaadijad väldivad vaikimisi tööpäevade kiireid tunde. Seda saad muuta. Nad võivad alustada ka kuni pool tundi hiljem kui seatud. Laadimine võib seega alata pärast näidatud aega.',
      ),
      (
        'Kasuta kuivatit ainult siis, kui keegi on kodus',
        'Cornwalli päästeamet soovitab mitte kunagi jätta pesumasinat ega kuivatit öösel või järelevalveta käima. Londoni päästeamet soovitab puhastada kuivati filtrit pärast iga kasutust.',
      ),
      (
        'Soojuspumbaga kuivati? Kontrolli tagasikutsumist',
        'Londoni päästeamet palub lõpetada teatud soojuspumbaga kuivatite kasutamise. Margid: Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona ja Montpellier. Kontrolli oma kuivatit ja lase see ümber teha.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: odavad tunnid on enamasti öösel',
        'Economy 7 puhul saad igal ööl seitse odavamat tundi, enamasti 00:00–07:00. Täpsed tunnid sõltuvad müüjast ja arvestist. Vaata oma arvet.',
      ),
      (
        'Elekter on kõige kallim varaõhtul',
        'Hulgiturul on elekter enamasti kõige kallim õhtuse tipu ajal ja kõige odavam öösel. Ofgem nimetab õhtuseks tipuks 16:00–19:00.',
      ),
      (
        'Saa tasu, kui kasutad tipptunnil vähem',
        'NESO, kes juhib elektrisüsteemi, pakub Demand Flexibility Service\'it: sinu müüja võib sind tasustada, kui kasutad tipptunnil vähem elektrit. Vaja on nutiarvestit. Vahele jätmine ei maksa midagi.',
      ),
      (
        'Kui puhas on sinu elekter? Vaata päevi ette',
        'NESO ennustab Suurbritannia igas piirkonnas, kui puhas on elekter, rohkem kui neli päeva ette, lehel carbonintensity.org.uk. Pane masinad tööle, kui elekter on kõige puhtam.',
      ),
      (
        'Viitkäivitus: kõige rohkem päev ette',
        'Seaduse järgi ei saa uue pesumasina, pesu-kuivati või nõudepesumasina viitkäivitust seada rohkem kui päev ette. Sea see seega kõige varem päev enne päikselisi tunde.',
      ),
      (
        'Pistikpaneel Inglismaal: mitte puidule',
        'Ilma ehitusloata ei tohi pistikpäikesepaneeli Inglismaal kinnitada puitseinale, -rõdule, -aiale ega -väravale ega puitvoodrile. Vali koht, mis pole puidust.',
      ),
      (
        'Müüdud päikeseelektrilt tulumaksu ei maksa',
        'Elektrilt, mida müüd oma kodu paneelidest, tulumaksu ei maksa. Tingimus: sa ei plaani toota palju rohkem elektrit, kui su kodu kasutab.',
      ),
      (
        'Shetland: mai on päikselisem kui juuni',
        'Lerwickis Shetlandil paistab päike mais keskmiselt umbes 192 tundi, rohkem kui juunis (148 tundi). Detsembris on seda vaid umbes 21 tundi.',
      ),
      (
        'Põhja-Iirimaa: Economy 7 liigub kellaga kaasa',
        'Power NI juures on seitse odavat tundi talveajal 01:00–08:00 ja suveajal 02:00–09:00. Need nihkuvad, kui kella keeratakse.',
      ),
      (
        'Põhja-Iirimaa: mai on kõige päikselisem kuu',
        'Põhja-Iirimaal paistab päike kõige rohkem mais ja kõige vähem detsembris. Juulis ja augustis on päikest sageli oodatust vähem, sest pilvi ja läänetuult on rohkem.',
      ),
    ],
    Country.fr => const [
      (
        'Oma päikeseenergia on väärt umbes 0,19 € kWh kohta',
        'Võrguelekter maksab umbes 0,20 € kWh kohta (tarif Bleu Base alates 1. augustist 2026). Uued süsteemid (alates 5. juunist 2026) saavad iga võrku antud kWh eest vaid 0,011 €.',
      ),
      (
        'Uutele süsteemidele enam päikeseboonust pole',
        'Alates 5. juunist 2026 ei saa uued süsteemid enam toetust „prime à l\'autoconsommation“ ja võrku andmise tasu langes 0,011 €-ni kWh kohta. Vanemad lepingud säilitavad oma hinna 20 aastaks.',
      ),
      (
        'Odavad tunnid liiguvad pärastlõunasse',
        'Enedis viib osa „heures creuses“ tunde pärastlõunasse, sõltuvalt aastaajast. Vaata oma arvet: su tunnid võivad olla muutunud.',
      ),
      (
        'Pistikkomplekt: teata enne Enedisele',
        'Plug-and-play päikesekomplektist tuleb Enedisele teatada tasuta CACSI lepinguga. Võrku läinud elektri eest ei maksta. Seega käita masinaid siis, kui komplekt toodab.',
      ),
      (
        'Tempo: kasuta päikeseenergiat punastel päevadel',
        'Tempo valikuga maksab tipptundide elekter 22 punasel päeval üle 0,70 € kWh kohta. Punasel päeval käita masinaid päikeseenergiaga või oota sinist päeva.',
      ),
      (
        'Kasuta kuivatit ainult siis, kui oled kodus',
        'Tuletõrjuja soovitab kuivatit mitte kasutada, kui oled ära või magad. Puhasta ebemefiltrit pärast iga kasutust. Igas kodus peab olema suitsuandur.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Paneelid katusele? Kõigepealt vallale',
        'Päikesepaneelide jaoks katusel esitad kõigepealt mairie\'le „déclaration préalable“. Kui toimik on täielik, on vallal vastamiseks 1 kuu. Kui õigeks ajaks vastust ei tule, on see tavaliselt jah.',
      ),
      (
        '5,5% käibemaks väikestele päikesejaamadele',
        'Kuni 9 kW paneelidele eluruumil on käibemaks 5,5%, mitte 20%. Paigaldaja peab olema sertifitseeritud ja elektrit tuleb kasutada kohapeal. Koduaku selle alla ei kuulu.',
      ),
      (
        'Kuni 3 kWp: müüdud elektrilt maksu pole',
        'Raha kuni 3 kWp jaama elektri eest on vaba tulumaksust ja sotsiaalmaksetest. See kehtib kõige või ainult ülejäägi müügil, kui jaam ei ole tööks.',
      ),
      (
        'Tempo: homne värv kell 10:30',
        'RTE avaldab iga päev kell 10:30 järgmise päeva Tempo värvi. Nii tead aegsasti, kas pesumasin on parem käivitada täna või homme.',
      ),
      (
        '24. ja 31. detsember pole kunagi punased',
        'Alates 1. novembrist 2026 ei saa 24. ja 31. detsember enam olla punased Tempo päevad. Need võivad ikka olla sinised või valged.',
      ),
      (
        'Öösel alati vähemalt 5 odavat tundi',
        'Ka siis, kui odavaid tunde on pärastlõunal, jääb sulle öösel vähemalt 5 odavat tundi järjest, kella 23:00 ja 7:00 vahel.',
      ),
      (
        'Boiler taimeriga? Sea see ise ümber',
        'Arvestiga ühendatud boiler järgib uusi odavaid tunde ise. Kui kasutad eraldi taimerit, pea meeles see ümber seada, kui su tunnid muutuvad.',
      ),
      (
        'Reguleeritud hind muutub veebruaris ja augustis',
        'Tarif Bleu muutub kaks korda aastas, veebruaris ja augustis. Kontrolli siis, kas tarbimise nihutamine säästab endiselt sama palju.',
      ),
      (
        'Keskpäeval maksab elekter vahel alla nulli',
        '2025. aastal oli hulgihind negatiivne 513 tundi, enamasti keskpäeva paiku aprillist augustini. Fikseeritud hinnaga sa seda arvel ei näe.',
      ),
      (
        'Lõunas on peaaegu kaks korda rohkem päikest',
        'Brestis ja Rouenis on aastas umbes 1500 päikesetundi, Marseille\'s umbes 2800. Mida lõuna pool elad, seda rohkem elektrit su paneelid toodavad.',
      ),
      (
        'EcoWatt: elektri ilmateade',
        'RTE ja ADEME EcoWatt näitab, kui koormatud on võrk. Roheline: häiret pole. Oranž: võrk on pingul. Punane: väga pingul ja tarbimist vähendamata tulevad katkestused.',
      ),
      (
        'Koduaku: Prantsusmaal harva tasuv',
        'Photovoltaique.info järgi tasub aku oma päikeseelektri jaoks Prantsusmaal harva ära, sest see on kallis. Pigem lase seadmetel töötada, kui päike paistab.',
      ),
    ],
    Country.dk => const [
      (
        'Oma päikeseenergia kasutamine on ikka parem kui müümine',
        'Ülejäägi eest makstakse tunni turuhinda, kevadel keskpäeval sageli vaid umbes 20 øret kWh kohta. Ostetud elekter maksab palju rohkem, sest lisanduvad võrgutasud ja käibemaks.',
      ),
      (
        'Väldi talvel kella 17⁠–⁠21',
        '1. oktoobrist 31. märtsini küsib enamik võrguettevõtteid kõrgeimat tariifi kella 17–21. Radiuse juures on see talvel 2026\u2060–\u206027 umbes 100 øret kWh kohta, öösel umbes 11 øret.',
      ),
      (
        'Elektriaktsiis on 2026. ja 2027. aastal peaaegu null',
        'Elafgift on 1. jaanuarist 2026 kuni 31. detsembrini 2027 umbes 1 øre kWh kohta. Varem oli see umbes 90 øret. Elekter on odavam, nii et tarbimise nihutamine päikese ajale säästab veidi vähem.',
      ),
      (
        'Rõdupaneelid: mitte tavalisse pistikupessa',
        'Taanis ei tohi päikesepaneele ühendada tavalise pistiku ja pistikupesa kaudu. Rõdupaneelid on lubatud ainult siis, kui volitatud elektrik ühendab need nagu tavalise süsteemi.',
      ),
      (
        'Kuivati: suitsuandur ja puhas filter',
        'Boliuse sõnul võib töötav suitsuandur tulekahju korral elusid päästa: kontrolli seda regulaarselt. Puhasta kuivati ebemefiltrit pärast iga kasutust.',
      ),
      (
        'Võrgutasu muutub päeva jooksul',
        'Forbrugerrådet Tænki sõnul muutub võrgutasu päeva jooksul, olgu hind fikseeritud või muutuv. Talvel on see tavaliselt kõrgeim kell 17–21. Nihuta, mida saad, kõige odavamatele tundidele.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Ära lülita sügavkülmikut kallitel tundidel välja',
        'Taani energiaamet ütleb: ära lülita sügavkülmikut välja, et säästa paar krooni. Toit säilib halvemini ja pärast kulutab sügavkülmik rohkem elektrit, et uuesti jahtuda.',
      ),
      (
        'Pikk eco-programm kulutab vähem',
        'Sparenergi järgi kulutab lühike nõudepesuprogramm sageli rohkem energiat kui pikk eco-programm. Vali eco ja lase sel rahulikult töötada, kui paistab päike.',
      ),
      (
        'Viitstart ei maksa peaaegu midagi',
        'Sparenergi järgi kulutab käivitusaega ootav pesumasin vaid paar vatti. Hilisem käivitus tasub end ära isegi fikseeritud kWh hinnaga: elektri edastamine on öösel odavam.',
      ),
      (
        'Kõige rohkem päikest Kattegati ääres ja Bornholmil',
        'Taanis paistab päike keskmiselt umbes 1669 tundi aastas (1991–2020). Kõige rohkem päikest saavad Kattegati piirkond ja Bornholm, kõige vähem Kesk-Jüütimaa.',
      ),
      (
        'Juunis viis korda rohkem päikest kui detsembris',
        'Tavaliselt paistab päike juunis umbes 227 tundi ja detsembris vaid umbes 43 tundi (DMI, 1991–2020). Talvel toodavad paneelid seega palju vähem elektrit.',
      ),
      (
        'Paneelid töötavad ka nähtava päikeseta',
        'Taani pole kõige päikeselisem riik. Ometi töötab päikeseenergia seal hästi, ütleb Energistyrelsen: päike ei pea olema nähtav, et paneelid elektrit toodaksid.',
      ),
      (
        'Maailma esimene meretuulepark',
        'Maailma esimene meretuulepark on Taani oma: Vindeby Lollandi lähedal, aastast 1991. Täna tuleb üle 40% Taani elektrist tuuleturbiinidest.',
      ),
      (
        'Umbes 175\u00A0000 päikeseelektrijaama',
        '30. septembri 2026 seisuga oli Taanis võrku ühendatud 175\u00A0455 päikeseelektrijaama, kokku umbes 5468\u00A0MW.',
      ),
      (
        'Iga neljas auto on elektriauto',
        '2026. aasta oktoobri lõpus oli Taanis 741\u00A0200 elektriautot: 24,9% kõigist sõiduautodest. Peaaegu 9 kümnest kuuluvad leibkondadele.',
      ),
      (
        'Auto pistikupesast: kõige rohkem 6\u00A0A',
        'Tavaline Taani pistikupesa talub kaua ainult 6\u00A0A, ütleb Sikkerhedsstyrelsen. Parem: oma rikkevoolukaitsmega laadimisahel, mille paigaldab volitatud elektrik (Bolius).',
      ),
      (
        'Maksusoodustus paneelide või soojuspumba paigalduse eest',
        'Päikesepaneelide (ka koos akuga) või soojuspumba paigalduse tööjõukulu läheb håndværkerfradragi alla: kuni 9200\u00A0kr inimese kohta 2027. aastal (2026. aastal 9000\u00A0kr). Materjal ei loe; ära maksa sularahas.',
      ),
      (
        'Päikeseelektri müük: maksuvaba kuni 7000\u00A0kr',
        'Ise kasutatud elekter on maksuvaba. Kui müüd aastas üle 7000\u00A0kr eest, loetakse tavaliselt 60% ülejäävast osast tuluks (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Oma päikeseenergia kasutamine tasub sageli kõige rohkem',
        'Vaata, mida saad võrku antud elektri eest ja mida maksad võrguelektri eest. Kas ostmine on kallim? Siis kasuta oma elektrit, kui päike paistab.',
      ),
      (
        'Reeglid erinevad riigiti',
        'Netoarveldus, võrku andmise tasu, pistikpaneelid ja võrgutariifid erinevad riigiti ja vahel ka piirkonniti. Küsi oma võrguettevõttelt või elektrimüüjalt, mis sinu kohta kehtib.',
      ),
      (
        'Pistikpaneelid: vaata enne reegleid',
        'Mõnes riigis võib väikesed paneelid pistikupessa ühendada. Teistes tohib neid ühendada ainult elektrik.',
      ),
      (
        'Kuivati: ainult siis, kui oled kodus',
        'Kasuta kuivatit ainult siis, kui oled kodus ja ärkvel. Puhasta ebemefiltrit pärast iga kasutust. Veendu, et suitsuandur töötab.',
      ),
      (
        'Prognoos võib siin olla vähem täpne',
        'Siin tuleb prognoos ilmamudelist, mitte lähedal tehtud mõõtmistest. Pilv võib tulla varem või hiljem, kui mudel näitab. Vaata ka ise taevasse.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Lõunapoolkera: suvi detsembri paiku',
        'Elad ekvaatorist lõuna pool? Siis on suvi detsembri paiku ja talv juuni paiku. Kõige päikesepaistelisemad kuud jäävad seal aastavahetuse ümber.',
      ),
      (
        'Jaanuaris on Maa päikesele kõige lähemal',
        'Ometi on siis põhjas talv. Aastaajad tulenevad Maa kaldest, mitte kaugusest päikesest.',
      ),
      (
        'Tõeline keskpäev nihkub aasta jooksul',
        'Hetke, mil päike on kõige kõrgemal, nimetatakse tõeliseks keskpäevaks. See nihkub aasta jooksul, nii et see ei ole iga päev samal kellaajal.',
      ),
      (
        'Päikesepaneelidele meeldib külm',
        'Päikeseelemendid töötavad tavaliselt kõige paremini madalal temperatuuril. Päikeseline ja jahe päev on su paneelidele seega hea.',
      ),
      (
        'Pesemine: suurem osa energiast soojendab vett',
        'Umbes 90% pesumasina energiast kulub vee soojendamiseks. Jahedam pesu kasutab palju vähem elektrit.',
      ),
      (
        'Nõudepesumasin: täis ja ilma eelloputuseta',
        'Nõudepesumasin kasutab pooltäis või täis umbes sama palju elektrit ja vett. Eelloputus kulutab lisavett ja energiat: kraabi lihtsalt toidujäägid ära.',
      ),
      (
        'Soojuspumbaga kuivati: palju vähem elektrit',
        'Soojuspumbaga kuivati kasutab umbes 70% vähem energiat kui tavaline kuivati.',
      ),
      (
        'Esimene kasutuskõlblik päikeseelement on aastast 1954',
        'Bell Telephone\'i teadlased USA-s tegid 1954. aastal esimese päikeseelemendi, mis oli päriselt kasutatav. Sinu paneelid põhinevad sellel.',
      ),
      (
        '2025. aastal möödus päike tuulest',
        '2025. aastal tootsid päikesepaneelid maailmas esimest korda rohkem elektrit kui tuulikud: 2778 TWh, 30% rohkem kui 2024. aastal.',
      ),
      (
        'Peaaegu kõikjal 3 kuni 5 kWh päevas',
        '93% inimestest elab riigis, kus 1 kWp paneele annab keskmiselt 3 kuni 5 kWh päevas. Päikeselistes riikides muutub toodang aasta jooksul sageli vähe.',
      ),
      (
        'Hispaania: terve nädalavahetus on odav aeg',
        'Hispaania tariifiga 2.0TD on laupäev, pühapäev ja kindla kuupäevaga riigipühad terve päeva odav aeg. Tööpäevadel on elekter kõige kallim 10:00 kuni 14:00 ja 18:00 kuni 22:00 (Ceuta ja Melilla: tund hiljem).',
      ),
      (
        'Ontario: väga odav elekter öösel',
        'Ontario (Kanada) tariifiga Ultra-Low Overnight maksab elekter igal ööl 23:00 kuni 07:00 3,7 senti kWh eest. Tööpäevadel 16:00 kuni 21:00 maksab see 37,7 senti. Hinnad Kanada sentides, OEB kehtestas need alates 1. novembrist 2026.',
      ),
      (
        'USA: päikesepaneelide maksusoodustust enam pole',
        'USA-s ei kehti föderaalne 30% maksusoodustus päikesepaneelidele ega koduakudele, mis on kasutusele võetud pärast 31. detsembrit 2025.',
      ),
      (
        'Täielik päikesevarjutus 2. augustil 2027',
        '2. augustil 2027 on päike kuni 6 minutit ja 23 sekundit täiesti kaetud, muu hulgas Marokos, Hispaanias, Egiptuses ja Saudi Araabias. Su paneelid toodavad siis mõnda aega palju vähem.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'Teade ei saabu?';
  @override
  String get hulpIntro =>
      'Android piirab rakendusi, mida sa pole tükk aega avanud. '
      'Nii jõuavad teated sinuni ka edaspidi:';
  @override
  String get hulpAlleTelefoons => 'Kõik telefonid';
  @override
  List<String> get hulpAlleStappen => const [
    'Ava SunMoment aeg-ajalt – nii jääb rakendus Androidi jaoks „aktiivseks“.',
    'Seaded → Rakendused → SunMoment → Aku → vali „Piiranguteta“ või lülita välja „Peata rakenduse tegevus, kui seda ei kasutata“.',
    'Kontrolli, et teated on sees: Seaded → Rakendused → SunMoment → Märguanded.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Seaded → Aku → Taustakasutuse piirangud → eemalda SunMoment loenditest „Unerežiimis rakendused“ ja „Sügava une režiimis rakendused“.',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Seaded → Rakendused → SunMoment → Akusäästja → „Piiranguid pole“.',
    'Lülita SunMomentil sisse „Automaatne käivitus“.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Seaded → Aku → Täpsemad seaded → lülita SunMomenti optimeerimine välja.',
    'Lülita SunMomentil sisse „Automaatne käivitus“.',
  ];
  @override
  String get hulpSlot =>
      'Teade ikka ei tule? Ava rakendus ise: näed alati uusimat plaani.';
  @override
  String get grpPlaats => 'Asukoht';
  @override
  String get grpDak => "Paneelid ja aku";
  @override
  String get grpApparaten => 'Seadmed';
  @override
  String get grpHulp => 'Abi ja info';
  @override
  String get gekochtKort => 'Ostetud';
  @override
  String get gratisHierKort => 'Selles telefonis tasuta';
  @override
  String get gratisHier =>
      'Google Play ei saa seda rakendust sinu telefonis müüa, seega on siin kõik tasuta.';
  @override
  String get geenApparatenKort => 'Seadmeid veel pole';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Väljas'
          : [
              if (ochtend != null) 'hommikul $ochtend',
              if (avond != null) 'õhtul $avond'
            ].join(' · ');
  @override
  String get nuLabel => 'nüüd';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'päikeseline',
        DayVerdict.wisselend => 'vahelduv',
        DayVerdict.weinigZon => 'vähe päikest',
      };
  @override
  String get programmaDuurVraag =>
      'Kui kaua kestab programm, mida tavaliselt valid? (näha ekraanil)';
  @override
  String get programmaDuurEco =>
      'Eco-programm kestab sageli 3 kuni 4\u00A0tundi.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      '${isToday ? 'Täna' : 'Homme'} pole enam päikeselist aega: $names.';
  @override
  String get timerStapVraag =>
      "Milliste sammudega su taimer liigub?";
  @override
  String timerStapHint(String uur) =>
      "Algul poole tunni ja hiljem täistunni kaupa? Siis vali „$uur“.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Kui aeg on üle $grens, liigub selle masina taimer täistunni kaupa. Vali sammuks „$uur“.";
  @override
  String timerMerkStapVan(String uren) =>
      "Selle masina taimeri samm on $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Kui kaugele ette saab, sõltub mudelist.";
  @override
  String get timerLetOpKop =>
      "Kas masin teeb midagi muud?";
  @override
  String get timerLetOpStart =>
      "Kas aeg ei hakka jooksma? Vaata, kas uks on korralikult kinni ja kas vajutasid starti.";
  @override
  String get timerLetOpMeteen =>
      "Kas see alustab kohe? Siis on valitud aeg programmist lühem. Vali pikem aeg.";
  @override
  String get timerLetOpUit =>
      "Kas lülitasid masina välja või läks elekter ära? Siis on taimer sageli kadunud. Sea see uuesti.";
  @override
  String get timerLetOpSlot =>
      "Kas nupud ei tööta? Võib-olla on lapselukk sees. Sageli saab selle maha, kui hoida lukuga nuppu mõni sekund all.";
  @override
  String get timerLetOpWasmiddel =>
      "Kas pesu peab kaua ootama? Siis kasuta pigem pulbrit kui vedelat pesuvahendit.";
  @override
  String get accuVeilig =>
      "Lae jalgratta, tõukeratta või rolleri akut ainult siis, kui oled kodus ja ärkvel. Kui aku on täis, tõmba pistik välja.";
  @override
  String get voorbeeldAirco =>
      "Mobiilne kliimaseade";
  @override
  String get voorbeeldBroodbakmachine =>
      "Leivaküpsetaja";
  @override
  String get voorbeeldStep =>
      "Elektritõukeratas";
  @override
  String get voorbeeldScooter =>
      "Elektriroller";
  @override
  String get voorbeeldSlowcooker =>
      "Aeglane keetja";
  @override
  String get voorbeeldWasDroog =>
      "Pesumasin-kuivati";
  @override
  String get timerMerkStopUit =>
      "Kas soovid tühistada? Lülita masin välja.";
  @override
  String get timerMerkStopNul =>
      "Kas soovid tühistada? Vajuta taimeri nuppu, kuni aega enam ei näidata.";
  @override
  String get timerMerkStopPauze =>
      "Kas soovid tühistada? Vajuta esmalt start/paus ja sea siis aeg nulli.";
  @override
  String get timerMerkStopStart =>
      "Kas soovid tühistada? Hoia stardinuppu mõni sekund all.";
  @override
  String get timerMerkStopTimer =>
      "Kas soovid tühistada? Hoia taimeri nuppu mõni sekund all.";
  @override
  String get timerMerkStopProgramma =>
      "Kas soovid tühistada? Vali teine programm.";
  @override
  String get timerMerkStopMeteen =>
      "Kui vajutad pärast seda veel korra taimeri nuppu, algab programm kohe.";
  @override
  String get timerMerkStroomWeg =>
      "Kas elekter läks ära või oli pistik väljas? Siis on taimer kadunud. Sea see uuesti.";
  @override
  String get timerMerkStroomKlok =>
      "Kas elekter läks ära? Sea kell ja taimer uuesti.";
  @override
  String get timerMerkStroomBlijft =>
      "Kell käib ka elektrikatkestuse ajal edasi.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Ära pane pistikupesa ja masina vahele ajalülitit ega muud lülitit. Kasutusjuhend keelab selle.";
  @override
  String get timerMerkTeKort =>
      "Kas aeg on programmist lühem? Siis alustab masin kohe.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: ei mahu päikesetundidesse, kui taimeri samm on $stap. Saad seadme ise sisse lülitada kell $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Valid kellal ainult algusaja. Võta see rakendusest.";
  @override
  String get timerMerkVensterUren =>
      "Valid kellal algusaja ja siis tundide arvu. Loe rakendusest tunnid algusest lõpuni.";
  @override
  String get timerMerkStopKnop =>
      "Kas soovid tühistada? Vajuta taimeri nuppu veel kord.";
  @override
  String get timerMerkSlotOpen =>
      "Kas laadija on lukus? Siis laadimine ei alga. Ava see enne.";
  @override
  String get timerMerkLaadklep =>
      "Ühenda kaabel ja lukusta auto. Vajuta siis minuti jooksul laadimisluugi nuppu. Alles siis auto ootab.";
  @override
  String get timerMerkVenster =>
      "Valid kellal algusaja ja lõpuaja. Võta need rakendusest.";
  @override
  String get timerLetOpSchakelklok =>
      "Ära ühenda pesumasinat, kuivatit ega nõudepesumasinat ajalüliti ega nutipistikuga. Paljud tootjad keelavad selle. Kasuta masina enda taimerit.";
  @override
  String timerMerkFout(String modellen) =>
      "Kas sul on $modellen, toodetud augustist novembrini 2024? Vea tõttu võib see kohe käivituda. Tootja parandab selle tasuta.";
  @override
  String get timerMerkStap10 =>
      "Seda masinat seatakse kümne minuti sammudega.";
  @override
  String get timerMerkEenSchema =>
      "Kas ka sinu laadijal on ajakava? Lülita sisse ainult üks, muidu ei pruugi auto laadida.";
  @override
  String get apparaatRijstkoker =>
      "Riisikeetja";
  @override
  String get apparaatAirco =>
      "Kliimaseade";
  @override
  String get timerMerkAlle =>
      "Kõik";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h h';
    return h == 0 ? '½ h' : '$h½ h';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Prooviaeg: veel $days päev', other: 'Prooviaeg: veel $days päeva')
      : 'Sinu tasuta prooviaeg on peaaegu läbi';
  @override
  String get ongedaanMaken => 'Võta tagasi';
  @override
  String get apparatenKiezen => 'Vali seadmed';
  @override
  String get kiesMinstensEen => 'Vali vähemalt üks seade.';
  @override
  String get apparaatWeg => 'Seade eemaldatud.';
  @override
  String get naamNodig => 'Sisesta kõigepealt nimi';
  @override
  String get prijzenWissen => 'Kustuta hinnad';
  @override
  String get ogBatterijPerDag => 'Aku päevade kaupa';
  @override
  String get nachtMagWel => 'Öösel sobib';
  @override
  String get faqNietGevonden => 'Küsimust ei leitud.';
  @override
  String get faqZoeken => 'Otsi küsimustest';
  @override
  String get accuInvullen => 'Täida koduaku andmed';
  @override
  String get feedbackEerstBericht => 'Kirjuta kõigepealt oma sõnum';
  @override
  String get widgetHandmatig =>
      'Ei toimi? Vajuta pikalt avakuva tühjale kohale ja vali Vidinad → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Mitte varem kui kell $tijd: õhtune teade räägib homsest.';
  @override
  String get huisNietBijgewerkt => 'Veel uuendamata. Proovi hiljem uuesti.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Internetiühendust pole. Pere andmed uuendatakse kohe, kui ühendus taastub.';
  @override
  String get aiSyncHalf =>
      'See, mida teised pereliikmed tegid, on kohal. See, mida see telefon tegi, läheb kaasa järgmisel korral.';
  @override
  String get aiWachttijdVoorbij =>
      'Ooteaeg on läbi. Proovi nüüd uuesti.';
  @override
  String get aiNieuweCodeLater =>
      'Teised telefonid saavad sellest teada kohe, kui ühendus taastub.';
  @override
  String get huisNuBijwerken => 'Uuenda kohe';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automaatne varukoopia';
  @override
  String get backupUitleg =>
      'Rakendus paneb ise koopia sinu andmetest kausta, mille sa valid, näiteks Dokumendid või SD-kaart. See juhtub, kui avad rakenduse: kord nädalas ja pärast muudatust kõige rohkem kord päevas. Alles jäävad 2 uusimat koopiat. Enne kui avad faili, paneb rakendus sinna ka koopia. See jääb alles, kuni sa selle ise kustutad. Kontot pole vaja ja rakendus ei saada meile midagi. Kas kaust on ainult selles telefonis? Siis kaob koopia, kui telefon kaob või läheb katki. Vali seepärast pigem SD-kaart või tõsta failid aeg-ajalt ka mujale.';
  @override
  String backupMap(String map) => 'Kaust: $map';
  @override
  String backupLaatste(String datum) => 'Viimane varukoopia: $datum';
  @override
  String get backupNogGeen =>
      'Varukoopiat veel pole.';
  @override
  String get backupNu =>
      'Tee varukoopia kohe';
  @override
  String get backupAndereMap =>
      'Vali teine kaust';
  @override
  String get backupGeenToegang =>
      'Rakendus ei pääse enam kausta juurde. Vali kaust uuesti.';
  @override
  String get backupMislukt =>
      'Viimane varukoopia ei õnnestunud. Rakendus proovib hiljem uuesti.';
  @override
  String get backupNietNodig =>
      "Uut varukoopiat praegu ei tehtud. Viimane varukoopia on endiselt sinu kaustas.";
  @override
  String get backupNuNiet =>
      "Praegu varukoopiat ei tehtud. Proovi hiljem uuesti.";
  @override
  String get backupTerugzetten =>
      'Taastamiseks puuduta „$verhuisOpenen“ ja vali selle kausta uusim fail.';
  @override
  String get backupIphone =>
      'iPhone\'is või iPadis on sinu andmed seadme enda varukoopias (iCloud või arvuti), kui see on sisse lülitatud.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Täna on siiski keegi kodus"
      : "Homme on siiski keegi kodus";
  @override
  String nogEenWas(String van, String tot) =>
      "Kas sul on veel pesu? Käivita see $van ja $tot vahel, siis töötab ka see suuremalt jaolt päikesest.";
  @override
  String nogTeKomen(String kwh) => "Veel tulemas: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Sobib ka: käivita kell $tijd";
  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Parem tõlge? Anna meile teada';
  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Ise kasutatud kWh on umbes $bedrag rohkem väärt kui võrku antud kWh.";
  @override
  String get regelWaardeSchatting =>
      "See on ettevaatlik hinnang. Arvutasime selle ise allpool oleva allika põhjal.";
  @override
  String regelTotEnMet(String datum) =>
      "Kehtib kuni $datum (kaasa arvatud)";
  @override
  String get regelAlleenOnderzoek =>
      "Ametlikku allikat ei leitud. See pärineb meie enda uuringust.";
  @override
  String get regelSalderenUitleg =>
      "Võrku antud elektri võid lahutada võrgust võetud elektrist.";
  @override
  String get regelIedereenSaldeert =>
      "Siin on kõigil, kellel on päikesepaneelid, netoarveldus.";
  @override
  String get regelPiekKwartier =>
      "Osa su võrgutasust sõltub veerandtunnist, mil su tarbimine oli kuu suurim. Paljud suured seadmed korraga teevad selle kallimaks.";
  @override
  String get regelPiekVermogen =>
      "Kas kasutad korraga rohkem elektrit kui su võrdlusvõimsus? Siis maksab see lisaosa kWh kohta rohkem. Enamikule kodudest teeb see praegu vähe vahet.";
  @override
  String regelStekkerTot(int watts) =>
      "Pistikuga päikesepaneelide komplekt võib kokku anda kõige rohkem $watts\u00A0W.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Ainult neile, kellel on veel vana skeem: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Netoarveldust enam pole";
  @override
  String get regelFeitSalderen =>
      "Netoarveldust enam ei ole. Maksad energiamaksu ja käibemaksu kogu elektrilt, mille võtad võrgust. Võrku antud elekter seda enam ei vähenda.";
  @override
  String get regelFeitMinimumTitel =>
      "Väikseim tasu võrku antud elektri eest";
  @override
  String get regelFeitMinimum =>
      "Kas sul on üks müüja nii ostmiseks kui ka võrku andmiseks ja tavaline koduliitumine? Siis saad võrku antud elektri eest vähemalt poole elektri hinnast, milles kokku leppisid (ilma energiamaksu ja käibemaksuta). See reegel kehtib aastatel 2027, 2028 ja 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Müügikulu";
  @override
  String get regelFeitKosten =>
      "Kas sinu müüja võtab tasu elektri eest, mille annad võrku? Alates 2027. aastast on see tasu arvel kirjas kWh kohta. Lepingus on kirjas, kuidas müüja selle arvutab.";
  @override
  String get regelFeitBatterijTitel =>
      "Kahekordne energiamaks koduakuga";
  @override
  String get regelFeitBatterij =>
      "Kas sul on koduaku? Alates 2027. aastast saab elektrimüüja teha nii, et sa ei maksa energiamaksu kaks korda elektrilt, mille salvestad ja võrku tagasi annad. Ta ei pea seda tegema. Küsi oma elektrimüüjalt.";
  @override
  String get regelFeitTijdTitel =>
      "Pakett tunnipõhise hinnaga";
  @override
  String get regelFeitTijd =>
      "Suured müüjad peavad sulle pakkuma paketti, mille hind muutub kellaaja järgi, kui sul on nutiarvesti. Küsi seda oma müüjalt.";
  @override
  String get regelFeitOverschotTitel =>
      "Ülejääk tasaarveldatakse igakuiselt";
  @override
  String get regelFeitOverschot =>
      "Lihtsustatud tasaarvelduse korral arveldatakse võrku antud elekter igal kuul ja see ei ole kunagi väärt rohkem kui elekter, mille sa sel kuul võrgust võtad. Mis üle jääb, läheb kaotsi.";
  @override
  String get regelFeitNegatiefTitel =>
      "Negatiivse hinna ajal tasu pole";
  @override
  String get regelFeitNegatief =>
      "Uuemad päikesepaneelid ei pruugi võrku antud elektri eest tasu saada, kuni börsihind on alla nulli. Kasuta siis oma päikeseelektrit, näiteks pesumasina jaoks.";
  @override
  String get regelFeitExportgrensTitel =>
      "Võrku kõige rohkem 60%";
  @override
  String get regelFeitExportgrens =>
      "Kuni nutiarvesti pole paigaldatud, võib enne 2027. aastat kasutusele võetud müügitasuga päikesepaneelide võrku andmine olla piiratud 60%-ga nende võimsusest. Mis üle jääb, läheb kaotsi: kasuta seda päikselistel keskpäevadel ise, näiteks auto, boileri või koduaku jaoks.";
  @override
  String get regelFeitExportHelftTitel =>
      "Paneelid alates 2027. aastast: võrku kuni 50%";
  @override
  String get regelFeitExportHelft =>
      "2027. aastal või hiljem kasutusele võetud päikesepaneelide võrku andmine võib olla piiratud 50%-ga nende võimsusest, kuni on paigaldatud juhtplokiga nutiarvesti. Alates 20\u00A0kWp-st võib piir jääda ka pärast seda. Kuni 2\u00A0kWp puhul see piir ei kehti. Kasuta ülejääk päikselistel keskpäevadel ise ära.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Võrgutasu kellaaja järgi";
  @override
  String get regelFeitNettariefTijd =>
      "Soojuspumba, laadija või koduakuga, mida võrguettevõte tohib juhtida (§ 14a), ja nutiarvestiga saad valida võrgutasu, mis muutub kellaaja järgi. Võrguettevõte määrab tunnid igal aastal.";
  @override
  String get regelFeitExportVastTitel =>
      "Üheksa aastat veidi rohkem võrku antud elektri eest";
  @override
  String get regelFeitExportVast =>
      "PG&E ja SCE kliendid, kes taotlevad uute paneelide ühendamist enne 2027. aasta lõppu, saavad üheksa aastat veidi suuremat krediiti võrku antud elektri eest.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Probleem elektrimüüjaga?";
  @override
  String regelFeitHulp(String naam) =>
      "Esita kaebus kõigepealt ettevõttele. Lahendust ei ole? $naam aitab sind tasuta.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Koduaku toetus väheneb";
  @override
  String get regelFeitAccusubsidie =>
      "Riigi toetus koduakule väheneb astmete kaupa. Loeb päev, mil aku paigaldatakse, mitte päev, mil sa selle tellid.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Võrku antud elektrilt ei ole maksu";
  @override
  String get regelFeitBelastingvrij =>
      "Sa ei maksa tulumaksu selle pealt, mida saad kodust võrku antud elektri eest, kuni aastase piirini.";
  @override
  String get regelFeitKortingWegTitel =>
      "Võrku antud elektri eest enam maksusoodustust ei ole";
  @override
  String get regelFeitKortingWeg =>
      "Alates 2026. aastast võrku antud elektri eest sa enam maksusoodustust ei saa. Seetõttu on oma päikeseelektri ise kasutamine rohkem väärt kui varem.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Kindel hind lõpeb 10 aasta pärast";
  @override
  String get regelFeitTienJaarPrijs =>
      "Saad oma päikeseelektri eest kindlat hinda 10 aastat. Seejärel vali uus ostja või kasuta rohkem ise. Uue lepinguta ei saa sa selle eest midagi.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Vana kord kestab 10 aastat";
  @override
  String get regelFeitTienJaarOud =>
      "Kas sul on veel vana kord, kus võrku antud elekter arvatakse sinu tarbimisest maha? See lõpeb 10 aastat pärast päikesepaneelide käivitamist. Vaata see kuupäev järele. Pärast seda on targem päikeseelektrit ise kasutada.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Toetus kodu päikesepaneelidele";
  @override
  String get regelFeitSubsidiePanelen =>
      "Võid saada riigilt toetust oma maja päikesepaneelidele. Taotle seda ametlikul veebilehel PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Praegu ei ole paneelidel ja akudel käibemaksu";
  @override
  String get regelFeitGeenBtw =>
      "Kas lased paigaldada päikesepaneelid või koduaku? Praegu sa käibemaksu ei maksa. Pärast seda on see 5%. Kui ostad need ilma paigalduseta, maksad käibemaksu.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Lisatasu võrku andmise eest kiirel ajal";
  @override
  String get regelFeitPiekVergoeding =>
      "Võrguettevõtted peavad maksma elektri eest, mida kodud annavad võrku kiirel ajal. Küsi oma elektrimüüjalt, mis tunnid need on ja mida sa saad.";
  @override
  String get regelFeitUurprijsTitel =>
      "Tunnihindade valimine";
  @override
  String get regelFeitUurprijs =>
      "Kas saad võrku antud elektri eest veel kuuhinda? Võid küsida oma elektrimüüjalt tunnihindu. Siis saab sulle välja maksta suurema osa järelejäänud summast. Kuuhinna juurde tagasi minna ei saa.";
  @override
  String get regelFeitAftrekTitel =>
      "Maksusoodustus 2026. aasta päikesepaneelidele";
  @override
  String get regelFeitAftrek =>
      "Kas lasid 2026. aastal koju päikesepaneelid paigaldada ja maksid nende eest? Võid osa sellest oma tulumaksust maha arvata. Märgi see 2026. aasta tuludeklaratsiooni ja hoia arved alles.";
  @override
  String get regelFeitDelenTitel =>
      "Päikeseelektri jagamine";
  @override
  String get regelFeitDelen =>
      "Päikeseelektrit, mida sa ise ei kasuta, võid võrgu kaudu jagada teiste aadressidega, näiteks pere või naabritega. Enne tuleb see registreerida. Reeglid leiad allikast.";
  @override
  String get regelFeitVerlooptTitel =>
      "Sinu ettemaks aegub";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Võrku antud elektri eest saadud ettemaks kehtib $maanden kuud. Pärast seda seda enam arvest maha ei arvata. Kasuta see õigel ajal ära.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Kasuta ettemaksu teise kodu jaoks";
  @override
  String get regelFeitAnderHuis =>
      "Kas sul on võrku antud elektri eest ettemaksu alles? Võid seda kasutada ka teise sinu nimel oleva kodu jaoks sama võrguettevõtte või müüja juures. Küsi selle kohta.";
  @override
  String get regelFeitPerMaandTitel =>
      "Arvestatakse kuude kaupa";
  @override
  String get regelFeitPerMaand =>
      "Võrku antud elekter arvatakse maha ainult samal kuul võrgust võetud elektrist. Kasuta seega päikeselistel kuudel võimalikult palju ise.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Registreeri oma päikesepaneelid";
  @override
  String get regelFeitAanmelden =>
      "Võrku ühendatud päikesepaneelid tuleb registreerida Eskomis või oma omavalitsuses. Kas saad elektri otse Eskomilt? Siis on kuni 50 kVA süsteemide registreerimine praegu tasuta.";
  @override
  String get regelFeitContractTitel =>
      "Tahad elektri eest raha? Sõlmi leping";
  @override
  String get regelFeitContract =>
      "Võrku antud elektri eest saad raha ainult siis, kui sul on ostjaga leping. Lepinguta läheb su elekter võrku tasuta.";
  @override
  String get regelFeitHelftTitel =>
      "Müü kuni pool";
  @override
  String get regelFeitHelft =>
      "Tavaliselt võid võrku müüa kuni poole oma katuse elektrist. Kodumajapidamisena ei pea sa selleks ettevõtet registreerima.";
  @override
  String get regelFeitKortingOverTitel =>
      "Kas varasemast maksusoodustusest on osa alles?";
  @override
  String get regelFeitKortingOver =>
      "Pärast 2025. aastat paigaldatud päikesepaneelidele föderaalset maksusoodustust enam ei ole. Kas varasemast soodustusest on osa kasutamata? Võid selle järgmisse tuludeklaratsiooni üle kanda.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Vana kord lõpeb kindlal päeval";
  @override
  String get regelFeitOudeDatum =>
      "Kas sul on veel vana kord, kus võrku antud elekter arvatakse sinu tarbimisest maha? See lõpeb kõigi jaoks siin näidatud kuupäeval. Pärast seda on targem päikeseelektrit ise kasutada.";
  @override
  String get regelFeitMeldNaTitel =>
      "Uued päikesepaneelid? Registreeri need";
  @override
  String regelFeitMeldNa(String naam) =>
      "Registreeri uued päikesepaneelid: $naam. Kui teed seda nelja nädala jooksul pärast käivitamist, jõuad õigeks ajaks.";
  @override
  String get regelNetbeheerderDno =>
      "oma piirkonna võrguettevõttes (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Enne registreeri, siis lülita sisse";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Registreeri päikesepaneelid enne, kui need hakkavad elektrit tootma: $naam. Sageli teeb seda paigaldaja. Küsi selle kohta.";
  @override
  String get regelFeitNulBtwTitel =>
      "Kodu päikesepaneelidel pole käibemaksu";
  @override
  String get regelFeitNulBtw =>
      "Kas lased oma majale päikesepaneelid paigaldada? Paneelide ja paigalduse eest sa käibemaksu ei maksa.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Väike süsteem? Tulumaksu pole";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Kas müüd oma maja päikesepaneelide elektrit? Väikese süsteemi puhul sa selle pealt tulumaksu ei maksa. Allikast näed, millise suuruseni see kehtib.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Tasu makstakse 20 aastat";
  @override
  String get regelFeitTwintigJaar =>
      "Seadusega ette nähtud tasu võrku antud elektri eest makstakse 20 aastat. Vaata järele, millal see sinul lõpeb. Siis saad õigel ajal midagi uut valida.";
  @override
  String get regelFeitUurMarktTitel =>
      "Tasu sõltub hetke hinnast";
  @override
  String get regelFeitUurMarkt =>
      "Kas sul pole võrguettevõttega teist kokkulepet? Siis sõltub võrku antud elektri tasu selle hetke turuhinnast. Päikeselistel tundidel võib see olla madal. Väikestele süsteemidele jääb miinimumtasu.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Paneele saab hädaolukorras kaugelt piirata";
  @override
  String get regelFeitOpAfstand =>
      "Uusi päikesepaneele peab saama kaugelt piirata või välja lülitada. Seda tehakse ainult elektrivõrgu hädaolukorras, viimase abinõuna. Mõnikord kehtib see alles teatud suurusest.";
  @override
  String get regelFeitStopcontactTitel =>
      "Päikeseelekter voolukatkestuse ajal";
  @override
  String get regelFeitStopcontact =>
      "Kas vool on ära? Paljudel päikesepaneelidel on hädarežiim oma pistikupesaga. Uuri juba praegu, kus see pistikupesa on ja kuidas hädarežiim sisse lülitada.";
  @override
  String get regelFeitSteunTitel =>
      "Toetus kodu päikesepaneelidele";
  @override
  String regelFeitSteun(String naam) =>
      "Sinu maja päikesepaneelidele on olemas toetus: $naam. Vaata allikast, kas saad seda. Tee seda enne, kui midagi tellid.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Lihtne vaade';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Näitab ainult seda, mida pead nüüd tegema, suure kirjaga.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Rohkem kontrasti';
  @override
  String get meerContrastUitleg =>
      'Tumedam tekst ja selgemad servad, ka siis, kui telefon seda ei küsi.';
  @override
  String get planAlleTijden =>
      'Kõik ajad ja märkimine';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Algusaeg, käivitusnupp ja miks', other: '$n seadet · algusajad, käivitusnupud ja miks');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)}, ${d.day}. ${maandNaam(d.month)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'Kuidas sa elektri eest maksad, pole veel teada. Seepärast ei anna rakendus veel kellaaega. Vaata arvet: kui seal on kaks erinevat hinda kWh kohta, on sul odavamad tunnid.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Kas see on õige? Akul on sageli kirjas Ah. $ah\u00A0Ah pingel $volt\u00A0V on $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Cornwalli päästeamet soovitab öösel mitte jätta käima pesumasinat ega kuivatit. Parem mitte öösel?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Auto: lae kella $from–$to voolul $amps\u00A0A faasi kohta. Aeglane laadimine hoiab su kuu suurima tipu madalal.';
  @override
  String get ampMinVraag =>
      "Mis on su auto väikseim laadimisvool?";
  @override
  String get autoTraagVerlies =>
      'Aeglane laadimine kaotab auto laadijas veidi rohkem elektrit.';
  @override
  String get frTempoNoot =>
      'Tempo: rakendus ei tea veel päeva värvi. See arvestab iga päeva sinise päevana. Punastel päevadel on kallid tunnid palju kallimad.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Vali kõigepealt vastus.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Paneelid: $dak, $wp paneeli kohta'
      '${hoek == null ? '' : ', kalle $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Ajad on muutunud.'
      '${clockChanged ? ' Kellaaeg muutus tunni võrra.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Leitud kohti: $n';
  @override
  String plaatsGekozen(String naam) => 'Valitud: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Kolisid sama koha piires?';
  @override
  String get helpGetallenFout =>
      'Rakendus ei saa praegu numbreid lugeda. Proovi uuesti. Ei õnnestu? Saada meile lihtsalt tavaline sõnum.';
  @override
  String get checkGetallenFout => 'Rakendus ei saa praegu numbreid lugeda. Proovi uuesti.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Ajad koha $plaats kellaaja järgi.";
  @override
  String get plaatsUitlegZonder =>
      "Sinu koha elektrihindade ja odavate tundide jaoks ning ilma jaoks. Ei aadressi ega GPS-i: piisab lähedal asuvast kohast.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Päikselised päevad: iga päev kella $van–$tot. Anname teada, kui see muutub.';
  @override
  String get nieuweTelefoonBackup =>
      'Automaatne varukoopia on selles telefonis välja lülitatud.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen päeva on kõik avatud. Seejärel jääb tänane kõige päikeselisem hetk tasuta; ülejäänu eest maksad ühe korra, kui soovid.";
  @override
  String get welkomAuto =>
      "See toimib ka sinu elektriauto puhul.";
  @override
  String get boilerKlokSeizoenDal =>
      "Boiler: neil nädalatel on päikest liiga vähe. Lase tal soojendada oma odavatel tundidel.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Boiler: neil nädalatel on päikest liiga vähe. Kellaaeg sinu arvet ei muuda.";
  @override
  String get boilerVoetDal =>
      "Talvel jääb sooja vett väheks? Lisa teine soojendusaeg oma odavatesse tundidesse. Ära sea boilerit alla 60\u00A0°C.";
  @override
  String get boilerVoetEenPrijs =>
      "Talvel jääb sooja vett väheks? Lisa teine soojendusaeg. Ära sea boilerit alla 60\u00A0°C.";
  @override
  String get anderBalkonVraag =>
      "Kas ka teine rõdu?";
  @override
  String get anderBalkonJa =>
      "Jah, teine koht";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Sinu uus koht: $name. Kas su rõdukomplekt on nüüd teisiti? Siis kustutab rakendus varju, sinu inverteri võimsuse ja eelmise aasta toodangu. Kaob ka see, mida rakendus sinu rõdukomplekti kohta õppis. Sinu logi ja sääst jäävad alles."
      : "Sinu uus koht: $name. Kas teine katus või teised paneelid? Siis kustutab rakendus varju, sinu inverteri võimsuse ja eelmise aasta toodangu. Kaob ka see, mida rakendus sinu paneelide kohta õppis. Sinu logi ja sääst jäävad alles.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'alla $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Kas sul on varukoopia? Pane see tagasi.';
  @override
  String get onleesbaarBackupKnop => 'Pane varukoopia tagasi';
  @override
  String allesWissenBackupMap(String map) =>
      'Sinu varukoopiad kaustas „$map“ jäävad alles. Saad need ise kustutada.';
  @override
  String get toegankelijkheid => 'Ligipääsetavus';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam lõi uue koodi. Küsi temalt uut koodi ja sisesta see allpool.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Keegi perest lõi uue koodi. Küsi uut koodi ja sisesta see.'
      : '$naam lõi uue koodi. Küsi temalt uut koodi ja sisesta see.';
  @override
  String get huisNieuweCodeTitel => 'Uus ühenduskood';
  @override
  String get huisCodeInvullen => 'Sisesta kood';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Ära enam näita';
  @override
  String get tegelLabel => 'Millal käivitada?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Masina juures';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam käivitub umbes kell $aan, valmis umbes kell $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Selle aastaaja kohta on see hea päev.';
  @override
  String get maandZonMinder =>
      'Päikest oli vähem kui sel aastaajal tavaliselt. Põhjus oli ilmas, mitte sinus.';
  @override
  String get maandZonMeer =>
      'Päikest oli rohkem kui sel aastaajal tavaliselt.';
  @override
  String get maandZonGewoon =>
      'Päikest oli umbes sama palju kui sel aastaajal tavaliselt.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Kellaaeg pole kuigi tähtis: käivita $van ja $tot vahel";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: kellaaeg pole kuigi tähtis, käivita $van ja $tot vahel";
  @override
  String get heelGoedMoment => "Väga hea hetk";
  @override
  String get goedMoment => "Hea hetk";
  @override
  String get prijsVastZonSchatting =>
      "Homsed hinnad on kindlad. Kui palju päikest tuleb, on veel hinnang.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Viimane varukoopia: ${datumEind(datum)} Kontrollitud: faili saab lugeda.';
  @override
  String get backupNietLeesbaar =>
      'Uut varukoopiat ei õnnestunud õigesti tagasi lugeda. Sinu varasemad varukoopiad jäävad alles. Rakendus proovib hiljem uuesti.';
  @override
  String verhuisInhoud(int beurten) =>
      'Kirjeid selle faili logis: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Kõik, mida rakendus kontrollis';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Ilmaprognoosi pole veel laaditud.'
      : 'Ilmaprognoos viimati laaditud: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Rakendus eeldab:';
  @override
  String aannameChipHoek(int hoek) =>
      'kalle $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt paneeli kohta';
  @override
  String get aannameChipsKlopt =>
      'Õige';
  @override
  String get aannameChipsHint =>
      'Puuduta, et seda seadetes muuta.';
  @override
  String get snelVragen =>
      'Kas praegu või hiljem?';
  @override
  String get snelVragenUitleg =>
      'Kui palju päikest saad, kui käivitad muul ajal.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Kas käivitad kell $tijd, nagu plaanitud? Siis tuleb ${approxPercent(pct)} elektrist sinu enda päikesest.';
  @override
  String snelNu(int pct) =>
      'Kas käivitad kohe? Siis on see ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Pigem hiljem? Siis käivita hiljemalt kell $tijd. See on peaaegu sama hea.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Kas see peab olema $duur jooksul? Siis käivita kell $tijd. Siis tuleb ${approxPercent(pct)} sinu enda päikesest.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Uus ilmaprognoos: algus on nüüd kell $nu (enne $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Päikesevarjutus $venster: kuu katab siin kuni umbes ${percent(procent)} päikesest. Sinu paneelid annavad siis vähem elektrit.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Erilised tunnid täna';
  @override
  String get specialTitel =>
      'Erilised tunnid, ainult täna';
  @override
  String get specialUitleg =>
      'Kas su elektrimüüja või võrguettevõte saatis tänase päeva kohta sõnumi? Kirjuta tunnid siia. Rakendus planeerib täna nende järgi. Homseks on need kadunud.';
  @override
  String get specialLieverNiet =>
      'Siis pigem elektrit mitte kasutada';
  @override
  String get specialJuist =>
      'Just siis elektrit kasutada (tasuta või eriti odav)';
  @override
  String get specialVan =>
      'Mis kellast?';
  @override
  String get specialTot =>
      'Mis kellani?';
  @override
  String get specialFout =>
      'Lõpuaeg peab olema pärast algusaega.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Sa palusid täna kella $from–$to elektrit mitte kasutada. Rakendus ei planeeri siis midagi.'
      : 'Sa märkisid, et elekter on täna kella $from–$to tasuta või eriti odav. Rakendus valib need tunnid, kui saab.';
  @override
  String get prijsVanafKnop =>
      'Uus hind kuupäevast';
  @override
  String get prijsVanafUitleg =>
      'Näiteks uus leping alates 1. jaanuarist. See päev võib olla ka juba möödas. Selle päevani arvestab rakendus su praeguse hinnaga, pärast seda uuega. Varasematel aastatel säästetu arvestatakse endiselt vana hinnaga. Kuid sama aasta säästu enne seda päeva arvestatakse siis uue hinnaga.';
  @override
  String get prijsVanafDag =>
      'Alates';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'Alates $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'Rakendus jätab odavate tundide algusest ja lõpust $min minutit vahet, kui programm siis veel mahub. Su arvesti kell võib veidi eksida. Need $min minutit on rakenduse enda valik.';
  @override
  String margeRandPastNiet(int min) =>
      'Kui jätta odavate tundide algusest või lõpust $min minutit vahet, ei mahu see programm ära. Seepärast on see serva lähedal. Pea sellest ajast täpselt kinni.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Kas päikese ees on puu või maja? Vali, mis kellani või mis kellast alates on paneelid varjus. Neil tundidel arvestab rakendus ainult taeva valgusega, mitte päikesega endaga. Rakendus jätab meelde päeva, mil sa selle valid. Teistel kuudel on päike mujal; siis arvutab rakendus kellaaja ise ümber. Puu, mis lehed langetab, seda reeglit ei järgi.";
  @override
  String get terugleverGrens =>
      "Sinu inverter tohib võrku anda kõige rohkem";
  @override
  String get terugleverGrensUitleg =>
      "Tühi = piiri pole. Sinu võrguettevõte või paigaldaja teab seda. Rakendus kasutab seda ainult aku laadimisaja jaoks.";
  @override
  String accuLaadPas(String tijd) =>
      "Lase oma akul täna laadida alles umbes kell $tijd. Siis on sellel veel ruumi, kui sinu päike läheb üle piiri. Kõik akurakendused ei oska algusaega seada.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Lase oma akul homme laadida alles umbes kell $tijd. Siis on sellel veel ruumi, kui sinu päike läheb üle piiri. Kõik akurakendused ei oska algusaega seada.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Kui päike tuleb nii, nagu oodatud, hoiad nii alles umbes $kwh\u00A0kWh päikeseenergiat, mis muidu läheks kaduma üle sinu $watt\u00A0W võrku andmise piiri.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment ei tohi veel kaamerat kasutada. Luba kaamera oma telefoni seadetes. Või kleebi või kirjuta kood.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "Saksamaal ja Luksemburgis maksad ka võrgutasu kWh kohta (Netzentgelt). See on sinu arvel. Lisa see lahtrisse „$allInBelasting“.";
  @override
  String get allInEnerginet =>
      "Energineti võrgutasu ja süsteemitasu rakendus juurde ei lisa. Need on sinu arvel eraldi. Lisa need lahtrisse „$allInBelasting“.";
  @override
  String get contractNorgespris =>
      "Kas sul on Norgespris? Siis vali „$contractEen“. Norgesprisiga on elektri hind igal tunnil sama.";
  @override
  String get tariefPrijzenGelijk =>
      "Sinu hinnad on võrdsed. Siis ei ole kellaajal arve jaoks tähtsust. Vali parem „$contractEen“.";
  @override
  String get blokGelijk =>
      'Algus ja lõpp on samad. Vali teine lõpuaeg.';
  @override
  String get alNetUrenAlEr =>
      "Need tunnid on juba loendis.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Ümardatud täisveerandtundideni: $uren.";
  @override
  String get blokHalf =>
      'Vali nii algus- kui ka lõpuaeg. Muidu seda plokki ei arvestata.';
  @override
  String get prijsAndereOok =>
      'Sisesta ka teine hind.';
  @override
  String contractLiepKop(String datum) =>
      "Sinu leping kehtis kuni $datum. Kas sinu odavad tunnid ja hind on ikka õiged?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Tunnihindadega, mida rakendus praegu teab, maksaksid umbes $verschil\u00A0kWh kohta vähem kui selle fikseeritud hinnaga. Üks või kaks päeva ütlevad tervest aastast vähe.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Tunnihindadega, mida rakendus praegu teab, oleks see fikseeritud hind umbes $verschil\u00A0kWh kohta madalam. Üks või kaks päeva ütlevad tervest aastast vähe.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Seadistad hiljem? Õiget seadistust näed siis rakenduses.';
  @override
  String get gisterenAlGezet => 'Kas seadistasid taimeri juba eile õhtul? Jäta see nii.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Seadistad hiljem? Vali seadistus, millega see on valmis umbes kell $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: lase sel homme käivituda umbes kell $tijd.';
  @override
  String get prijsVanafKosten =>
      'Kas ka tasu võrku müügi eest muutub? Muuda seda sel päeval ise.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Kellaaeg muudab sinu arvet vähe';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Sinu soojuspump kasutab päikese ise ära. Seadmetele jääb liiga vähe.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "pole";
  @override
  String stroomkaartGoedkoop(String tijden) => "Odav: $tijden";
  @override
  String get stroomkaartTikHint => "Puuduta tundi, et näha rohkem.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Jääb tasuta: tänased odavad tunnid ja homsed, kui hinnad on teada.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag võib seadme üks kasutuskord saada ${approxKwh(kwhDag)} oma päikest, ${isToday ? 'täna' : 'homme'} ${approxKwh(kwhNu)}. Rakendus ütleb „jäta masinad“ ainult siis, kui hilisem päev annab vähemalt $grens\u00A0kWh rohkem.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag võib seadme üks kasutuskord saada ${approxKwh(kwhDag)} oma päikest, ${isToday ? 'täna' : 'homme'} ${approxKwh(kwhNu)}. ${isToday ? 'Täna' : 'Homme'} pole sinu seadmetele head päikselist hetke, sel päeval tõenäoliselt on.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Samad paneelid? Siis kustutab rakendus varju ja selle, mida ta sinu paneelide kohta õppis. Sinu paneelid${batterij ? ' ja aku' : ''} jäävad alles.";
  @override
  String get verhuisKoppelVraag =>
      "Kas ühendatud seadmed tulevad kaasa?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Ühendatud: $namen.\n\nKui võtad need kaasa, jäta ühendused alles. Kas need jäävad maha? Siis lõpetab rakendus lugemise ja kustutab nende võtmed ja paroolid sellest telefonist. Kas kaasa tuleb ainult osa? Jäta need praegu alles ja katkesta teiste ühendus jaotises „$plek“.";
  @override
  String get verhuisKoppelHoud => "Jäta ühendused alles";
  @override
  String get verhuisKoppelWeg => "Kustuta ühendused";
  @override
  String verhuisOokGewist(String namen) => 'Kustutatakse ka: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Valikuga „$ja“ kustutatakse ka: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Sisesta arv vahemikus $van–$tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Ka sinu enda elektrihinnad ja vastused lepingu kohta kustutatakse.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "See taimer ei ulatu kaugemale, kui programm kestab. Siis annab rakendus kellaaja, millal see ise sisse lülitada.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Kas seadistasid rakenduse uuesti? Siis vali „$bestand“. Selles on sinu varasemad andmed.";
  @override
  String get backupTelefoonKwijt =>
      "Kas kaust on selles telefonis? Siis kaob koopia, kui telefon kaob või läheb katki. Pane fail seepärast aeg-ajalt ka mujale.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Rakendus paneb kõigepealt sinu praeguste andmete koopia sinu varukoopiate kausta. Koopia nimes on „voor-overzetten“.";
  @override
  String get verhuisKopieMislukt =>
      "Koopia tegemine ei õnnestunud. Midagi ei muutunud. Kas tahad andmed ikkagi üle tõsta? Lülita siis kõigepealt automaatne varukoopia välja.";
  @override
  String get backupVoorOverzetten =>
      "Tahad tagasi olukorda enne faili ületõstmist? Vali siis fail, mille nimes on „voor-overzetten“.";
  @override
  String get backupGemaakt => "Varukoopia on tehtud.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Kas sul on digitaalne arvesti ja su komplekt annab alla $watts\u00A0W? Siis ei pea sa seda registreerima. Kõigil muudel juhtudel registreeri see oma võrguettevõtte juures.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Ametlikku piiri me siit ei leidnud. Rakendus arvestab komplektidega kuni $watts\u00A0W.";
  @override
  String get regelStekkerMelden =>
      "Teata oma komplektist võrguettevõttele.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Alla $watts\u00A0W ja digitaalse arvestiga ei pea sa komplektist teatama. Alates $watts\u00A0W või vana arvestiga teata sellest võrguettevõttele.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Vaata ka, kas odavad tunnid on päriselt odavamad. Paljudel müüjatel on hind sama.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Võrgutasu üle sinu võrdlusvõimsuse";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Sa kolisid. Võib-olla on sul nüüd teine võrguettevõte.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Küsimus on selles, kuidas su auto laeb, mitte maja liitumises. Ei tea? Vali 1 faas.";
  @override
  String get ampUitleg =>
      "See on kirjas rakenduses või laadija andmesildil. Kui auto ise laeb väiksema vooluga, vali see, mida auto talub.";
  @override
  String autoGemeten(String kw) =>
      "Sinu laadija mõõtis: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Võta üle";
  @override
  String get autoZelfUitleg =>
      "Rakendus ei anna siis su autole laadimisaegu.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Sea laadimisvool siis $amps\u00A0A peale.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Rakendus arvestab alguses 1 faasi ja $amps\u00A0A laadimisvooluga. Kas sul on 3 faasi või muu vool? Siis muuda seda: $where."
      : "Rakendus arvestab alguses 1 faasi ja $amps\u00A0A laadimisvooluga. Kas laed muu vooluga? Muuda seda: $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Külmik: kWh aastas (energiamärgisel)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Kas see on õige? Akul on sageli kirjas Ah. $ah\u00A0Ah on ${withKwh(kwh12)} pingel 12\u00A0V, ${withKwh(kwh24)} pingel 24\u00A0V või ${withKwh(kwh48)} pingel 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Oled teel? Siis vali jaotises $instellingen → $grpPlaatsPanelen → $grpPlaats, kus sa praegu oled. Vaata ka, kas su paneelide suund on endiselt õige.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} päevas";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Püsiv kulu päevas, ilma suurte seadmeteta: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Kui su aku langeb alla ${percent(pct)} kasutatavast osast, nimetab rakendus päeva napiks. See on su reserv juhuks, kui ilmaennustus eksib.";
  @override
  String get aannameOgStart =>
      "Kas rakendus ei tea, kui täis su aku on? Siis arvestab see nii, nagu kasutatav osa oleks pooltäis.";
  @override
  String aannameOgWeg(String kwh) =>
      "Oled ära? Siis arvestab rakendus ${withKwh(kwh)} päevas. Kui sa midagi ei sisesta, on see veerand su püsivast kulust.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Hind odavatel tundidel on kõrgem kui kallitel tundidel. Kas see on õige?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Nõuanne läheb arvesse kohe, kui puudutad „$doeIk“.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Sul pole päikesepaneele ja rakendus ei saa sinu tunnihindu näidata. Seni kuni see nii on, jääb kõik rakenduses tasuta.";
  @override
  String get gratisVoorJouProefAl =>
      "Sul pole päikesepaneele ja maksad kogu päeva sama hinda. Siis pole midagi avada: kõik rakenduses jääb tasuta. Kui lisanduvad paneelid, odavad tunnid või tunnihinnad, uut tasuta prooviaega ei alga. Sinu varasem prooviaeg kehtib edasi.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "See fail on liiga suur. SunMomenti fail on palju väiksem. Vali fail, mille vana telefon lõi.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Kohad: GeoNames (CC BY 4.0). Seadmete voolutarbimise kulg: REFIT, University of Strathclyde (CC BY 4.0). Koha päikeseaasta: PVGIS, © Euroopa Liit. Rakendus on neid andmeid töödelnud.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Tühi = piiri pole. Sinu võrguettevõte või paigaldaja teab seda. Rakendus paneb rasked seadmed siis pigem tundidesse, kus sinu päike läheb üle selle piiri.";
  @override
  String get eigenGrens =>
      "Sinu liitumise suurim võimsus";
  @override
  String get eigenGrensUitleg =>
      "Tühi = piiri pole. Näiteks sinu peakaitse või lepingu võimsus. Rakendus hoiatab, kui sinu plaan läheb kokku üle piiri. Ainult auto saab siis teise aja või väiksema laadimisvoolu, ülejäänu jääb paigale. Kilovattides: 3 × 25\u00A0A on umbes 17 kW, 1 × 40\u00A0A umbes 9 kW.";
  @override
  String get eigenGrensIt =>
      "Itaalias on enamikul kodudel 3\u00A0kW; arvesti lubab vähemalt 10% rohkem, seega umbes 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Üksteise järel, mitte korraga: see aitab püsida alla oma piiri $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Umbes kell $tijd võtab sinu plaan kokku umbes $kw. See on rohkem kui sinu piir $grens. Käivita üks seade hiljem.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Korraga: $lijst. Rakendus lisab hinnangu ülejäänud kodu tarbimisele.";
  @override
  String get eigenGrensDeAuto => "auto";
  @override
  String get eigenGrensDeBoiler => "boiler";
  @override
  String eigenGrensAuto(String pad) =>
      "Kas auto laeb siis? Vali väiksem laadimisvool ($pad) või lae hiljem.";
  @override
  String get klaarVoor =>
      "Valmis enne";
  @override
  String get klaarVoorUitleg =>
      "Kas see peab õigeks ajaks valmis olema? Siis valib rakendus parima hetke, mis lõpeb enne seda.";
  @override
  String get klaarVoorGeen =>
      "Kindlat aega pole";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam valmis enne kella $tijd: umbes $kwh vähem oma päikest kui parimal hetkel.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam valmis enne kella $tijd: see ei mahu täna sinu päikesele.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Homme päike sinu akut täis ei tee. Kas tahad seda täna öösel odavatel tundidel laadida ($van–$tot)? Siis piisab umbes $lo kuni $hi\u00A0kWh-st. Ainult hinnang: rakendus pole sinu akuga ühendatud, ei tea tegelikku taset ega juhi midagi.";
  @override
  String get accuNetDynamisch =>
      "Iga tund muutuvate hindadega ei anna rakendus nõu aku võrgust laadimiseks täna öösel: selleks on vaja kindlaid odavaid tunde.";
  @override
  String get accuNetNiet =>
      "Homme teeb päike sinu aku täis. Võrgust laadimine täna öösel pole siis vajalik. Ainult hinnang: rakendus pole sinu akuga ühendatud, ei tea tegelikku taset ega juhi midagi.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Homme päike sinu akut täis ei tee. Kas tahad seda täna öösel odavatel tundidel laadida ($van–$tot)? Siis piisab umbes $lo kuni $hi\u00A0kWh-st. Hinnang sinu ühendatud aku praeguse taseme järgi. Rakendus ei juhi midagi.";
  @override
  String get accuNetNietGemeten =>
      "Homme teeb päike sinu aku täis. Võrgust laadimine täna öösel pole siis vajalik. Hinnang sinu ühendatud aku praeguse taseme järgi. Rakendus ei juhi midagi.";
  @override
  String get accuZonderPanelen =>
      "Ilma paneelideta laeb sinu aku ainult võrgust.";
  @override
  String accuNetPct(String lo, String hi) =>
      "See on umbes $lo–$hi% sinu akust.";
  @override
  String get accuNetPiek =>
      "Lae aeglaselt, nende tundide peale jaotatult, mitte täisvõimsusel: siis ei tekita laadimine uut kuu tippu.";
  @override
  String get accuNetGrens =>
      "Lae rahulikult, nende tundide peale jaotatult, mitte täisvõimsusel: siis püsib su kodu koos auto ja teiste seadmetega kergemini su enda piiri all.";
  @override
  String get vergelijkMetPanelen =>
      "Päikesepaneelidega puudutab see arvutus ainult voolu, mille võtad võrgust.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Siin tasaarvestatakse elekter ajavööndite kaupa: päeval võrku antud päikeseelekter läheb tavaliselt vähem arvesse, kui kasutad elektrit õhtul. Päeval ise kasutamine tasub end seega ära.";
  @override
  String get regelPiekPerDag =>
      "Osa su võrgutasust sõltub veerandtunnist, mil su tarbimine oli iga päeva suurim. Need päevased tipud liidetakse kogu arvel kokku. Paljud suured seadmed korraga teevad selle kallimaks.";
  @override
  String get regelPiekAfschakelen =>
      "Sul on lepinguline võimsus. Kui kasutad korraga rohkem, lülitab arvesti voolu välja ja pead selle uuesti sisse lülitama. Paljud suured seadmed korraga võivad selle välja lüüa.";
  @override
  String get piekNotitieAfschakelen =>
      "Üksteise järel, mitte korraga: nii jääd lepingulise võimsuse piiresse ja arvesti ei lülita voolu välja.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Leping kehtib kuni";
  @override
  String get contractTotUitleg =>
      "Kas kirjutad lõppkuupäeva? Siis näed umbes kuus nädalat varem ühte rahulikku kaarti, et oma leping üle vaadata.";
  @override
  String get nietIngevuld =>
      "Täitmata";
  @override
  String contractEindeKop(String datum) =>
      "Sinu leping kehtib kuni $datum. Hea hetk rahulikult üle vaadata:";
  @override
  String get contractKijkUren =>
      "kas sellel on odavad tunnid, ja millised";
  @override
  String get contractKijkTerug =>
      "mis võrku antud elekter maksab või sisse toob";
  @override
  String get contractKijkSoort =>
      "kindel hind või tunnihind";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Võrdle elektri müüki";
  @override
  String get terugVergelijkUitleg =>
      "Mida tooks elektri müük sulle teise pakkumisega? Sisesta summad pakkumisest, mille ise leidsid.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Sinu müügihind praegu: $vergoeding\u00A0kWh kohta.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Sinu müügikulu praegu: $kosten\u00A0kWh kohta.";
  @override
  String get terugVergelijkJouwVast =>
      "Sinu müügikulu aastas (kindel summa või astme järgi)";
  @override
  String get terugVergelijkVergoeding =>
      "Pakkumise müügihind kWh kohta";
  @override
  String get terugVergelijkKosten =>
      "Pakkumise müügikulu kWh kohta (pole: jäta tühjaks)";
  @override
  String get terugVergelijkVast =>
      "Pakkumise müügikulu aastas, kindel summa või astme järgi (pole: jäta tühjaks)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Kui annad võrku sama palju kui eelmisel aastal (${withKwh(kwh)}), toob see pakkumine sulle aastas ${approx(bedrag)} rohkem. See on hinnang.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Kui annad võrku sama palju kui eelmisel aastal (${withKwh(kwh)}), toob sinu enda leping sulle aastas ${approx(bedrag)} rohkem. See on hinnang.";
  @override
  String get terugVergelijkNodig =>
      "Sisesta pakkumise müügihind ja eelmisel aastal võrku antud kWh. Siis rakendus võrdleb.";
  @override
  String get terugVergelijkEigenNodig =>
      "Sisesta kõigepealt oma müügihind. Siis saab rakendus võrrelda.";
  @override
  String get terugVergelijkGrens =>
      "Nii arvutame: eelmise aasta kWh korda müügihind miinus müügikulu kWh kohta, miinus müügikulu aastas. Muud kulud ja soodustused ei ole arvestatud.";
  @override
  String get terugVergelijkUurprijs =>
      "Sa saad müüdud elektri eest tunnihinna. Seetõttu ei saa rakendus müüki kindla müügihinnaga võrrelda.";
  @override
  String get slimStekkerKopieer =>
      "Kopeeri ajad nutipistiku jaoks";
  @override
  String get slimStekkerUitleg =>
      "Lihtne tekst pistiku- või autorakendusse. Midagi ei ühendata ega saadeta.";
  @override
  String slimStekkerAuto(String venster) =>
      "Lae autot: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Kopeeritud. Kleebi see pistiku- või autorakendusse.";
  @override
  String get machineNotitie =>
      "Märkus masina juures";
  @override
  String get machineNotitieUitleg =>
      "Üks rida, mida näed masina juures, näiteks: vali programm Eco 40.";
  @override
  String get systeemTitel =>
      "Sinu süsteem";
  @override
  String get systeemUitleg =>
      "Hilisemaks: kes selle paigaldas ja kuni millal kehtib garantii. Kõik võib tühjaks jääda. See läheb kaasa sinu varukoopiasse.";
  @override
  String get systeemInstallateur =>
      "Paigaldaja";
  @override
  String get systeemGeplaatst =>
      "Paigaldatud";
  @override
  String get systeemGarantie =>
      "Garantii kuni";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Tase: ${percent(pct)} ($moment). Rakendus arvestab sealt edasi.";
  @override
  String get boilerOpwarmUren =>
      'Soojendusaeg (külmast)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Allikas: MeteoSwiss (ICON-CH), CC BY 4.0, töödeldud";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Generaator: ${isToday ? 'täna' : 'homme'} pole vaja. Päike laeb aku niikuinii täis.";
  @override
  String ogWeerVoor(String plaats) =>
      "Ilm on koha $plaats jaoks. Oled mujal? Vali koht ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Rohkem kui $max? Vali $max. Kohas $pad lisad ülejäänud teise katusepinnana.";
  @override
  String get aannamePanelenGeschat =>
      "Paneelide arv on hinnang: seadistamisel sa seda veel ei teadnud.";
  @override
  String get accuStandHuisUitleg =>
      "Vaata oma aku või inverteri rakendusest. Sisesta seal näidatud protsent.";
  @override
  String get allInZonderNettarief =>
      "Sellele lisandub sinu võrguettevõtte võrgutasu. Rakendus arvestab seda.";
  @override
  String frAchtUren(String duur) =>
      "Prantsusmaal on odavate tundidega arvestil 8 odavat tundi päevas. Sa sisestasid $duur. Kas mõni plokk on puudu, näiteks pärastlõunal?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× oma päikeseenergiaga';
  @override
  String get hetHelePlan =>
      "Kogu plaan";
  @override
  String get gebruiktAanname =>
      "See on tavaline kord: rakendus eeldab sellist tarbimist.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: rakenduse jaoks kestab programm $duur.";
  @override
  String get timerAndersKop =>
      "Ei sobi päris täpselt?";
  @override
  String timerAndersUitleg(String geen) =>
      "Kas su masin lubab valida ainult algusaja, näiteks start kell 10:00? Vali siis „$geen“ ja sea aeg ise. Rakendus planeerib siis ainult päevadele, mil keegi on kodus. Kas su taimer ei lähe nii lühikeseks, kui rakendus ütleb? Lülita masin siis ise sel hetkel sisse.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Sinu pistikaku ei saa täis: sinu päike laeb sinna ${approxKwh(kwh)}. See, mida päeval kasutad, tuleb otse paneelidelt.";
  @override
  String kaartSluitenVan(String titel) =>
      "Sulge: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Arvestatud: $bedrag\u00A0kWh kohta.";
  @override
  String get ogGeneratorOok =>
      "Laed kaldavoolust või sõidu ajal? Sisesta siis need tunnid ja kW siia.";
  @override
  String get ecoDuurtLanger =>
      "See kestab aga kauem.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam valmis enne kella $tijd: see on kallim kui kõige odavamal hetkel.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam valmis enne kella $tijd: see ei mahu. Ilma selle lõpuajata oleks hetk olemas.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Pole uuendatud: selle ühenduse maja on kustutatud, seega rakendus ei jaga enam midagi. Et uuesti jagada, puuduta „$huisOntkoppelen“. Seejärel küsi teiselt koodi ja puuduta „$huisHebCode“.';
  @override
  String get uitnodigingUitleg =>
      'Saada see kood uude telefoni või lase sel QR-kood skannida. See telefon näitab siis arvu; puuduta siin sama arvu. Alles siis on see ühendatud.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Kehtib kuni $tijd, ühele telefonile.';
  @override
  String get uitnodigingGeldig =>
      'Kood töötab ühe korra, 10 minutit.';
  @override
  String get uitnodigingMaken =>
      'Kutse loomine…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Ühendusserveriga pole ühendust. Proovi uuesti.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam soovib ühenduda. Milline arv on sellel telefonil?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Üks telefon soovib ühenduda. Milline arv on sellel telefonil?';
  @override
  String get uitnodigingWeigerKnop =>
      'Ei tunne, keeldu';
  @override
  String get uitnodigingGeweigerd =>
      'Keeldutud. Midagi ei jagatud.';
  @override
  String get uitnodigingKlaar =>
      'Ühendatud. Te jagate nüüd pere andmeid.';
  @override
  String get uitnodigingMislukt =>
      'Ühendamine ei õnnestunud. Midagi ei jagatud; loo uus kood.';
  @override
  String get uitnodigingFoutGetal =>
      'See arv oli vale. Midagi ei jagatud; loo uus kood.';
  @override
  String get uitnodigingTeVeel =>
      'Kaks telefoni kasutasid seda koodi. Igaks juhuks peatati see; midagi ei jagatud.';
  @override
  String get uitnodigingVerlopen =>
      'See kood on aegunud. Midagi ei jagatud.';
  @override
  String get uitnodigingNieuw =>
      'Loo uus kood';
  @override
  String get uitnodigingGetalTitel =>
      'Puuduta seda arvu telefonis, mis on juba ühendatud';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Puuduta arvu $getal telefonis, mis on juba ühendatud.';
  @override
  String get uitnodigingWachten =>
      'Ootan teist telefoni…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Ootan: $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'See kood ei tööta enam. Küsi uut.';
  @override
  String get hOntkoppeld =>
      'Ühendus katkestatud. See telefon ei jaga enam midagi.';
  @override
  String get hOntkoppeldLater =>
      'Ühendus katkestatud. Server uuendatakse kohe, kui ühendus taastub.';
  @override
  String get hTeVaakGeprobeerd =>
      'Sellest võrgust on viimase tunni jooksul liiga palju kordi ühendada proovitud. Proovi tunni aja pärast uuesti.';
  @override
  String hTeVaakOver(int m) =>
      'Sellest võrgust on viimase tunni jooksul liiga palju kordi ühendada proovitud. Proovi $m minuti pärast uuesti.';
  @override
  String get hScanGeenCode =>
      'See QR-kood ei ole ühenduskood. Suuna kaamera teise telefoni QR-koodile.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Ikka loetamatu. Pane varukoopia tagasi või seadista rakendus uuesti.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Võta kaasa ka seadmete võtmed (krüpteeritult)";
  @override
  String get backupSleutelsUitleg =>
      "Siis ei pea sa uues telefonis oma seadmeid uuesti ühendama. Võtmed lähevad sinu faili krüpteeritult, salafraasiga, mida tead ainult sina.";
  @override
  String get backupSleutelsKies =>
      "Vali salafraas";
  @override
  String get backupSleutelsWaarschuwing =>
      "Kasuta vähemalt 10 märki. Ilma selle salafraasita ei saa sa võtmeid taastada. Me ei saa sind selles aidata. Kirjuta see turvalisse kohta üles.";
  @override
  String get backupSleutelsVeld =>
      "Salafraas";
  @override
  String get backupSleutelsNogEens =>
      "Salafraas veel kord";
  @override
  String get backupSleutelsTeKort =>
      "Kasuta vähemalt 10 märki.";
  @override
  String get backupSleutelsNietGelijk =>
      "Need kaks salafraasi ei ole samad.";
  @override
  String get backupSleutelsAan =>
      "Lülita sisse";
  @override
  String get backupSleutelsTerugVraag =>
      "Kas taastada seadmete võtmed?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Selles failis on sinu seadmete võtmed, krüpteeritult. Sisesta oma salafraas, et need taastada. Jätad selle vahele? Siis ühendad oma seadmed uuesti.";
  @override
  String get backupSleutelsFout =>
      "See salafraas ei ole õige. Proovi uuesti.";
  @override
  String get backupSleutelsOverslaan =>
      "Jäta vahele";
  @override
  String get backupSleutelsKlaar =>
      "Sinu seadmete võtmed on taastatud.";
  @override
  String get backupSleutelsMislukt =>
      "Taastamine ei õnnestunud. Ühenda oma seadmed uuesti.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Logi nendesse ühendustesse uuesti sisse: $namen.";
  @override
  String get huisCodeLabel =>
      'Ühenduskood. Kasuta kopeerimist või jagamist.';
  @override
  String get backupSleutelsNietMee =>
      "Sinu seadmete võtmed ei saanud seekord faili kaasa. Proovi hiljem uuesti.";
  @override
  String get backupMetSleutels =>
      "Koos sinu seadmete võtmetega, krüpteeritult.";
  @override
  String get backupZonderSleutels =>
      "Ilma seadmete võtmeteta. Tee uus varukoopia.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Kasuta rohkem erinevaid märke.";
  @override
  String get backupSleutelsToon =>
      "Näita salafraasi";
  @override
  String get backupSleutelsVerberg =>
      "Peida salafraas";
  @override
  String get backupSleutelsOokHier =>
      "Võta need ka selles telefonis kaasa";
  @override
  String backupSleutelsDatum(String datum) =>
      "See fail on kuupäevast ${datumEind(datum)} Kasuta salafraasi, mis sul siis oli.";
  @override
  String get backupSleutelsInloggen =>
      "Mõni ühendus võib siiski paluda uuesti sisse logida.";
  @override
  String get backupSleutelsUitMelding =>
      "Uutes varukoopiates pole enam seadmete võtmeid. Vanemates failides on need endiselt, krüpteeritult.";
  @override
  String get backupSleutelsVoorstel =>
      "Allolevatel väljadel on sinu jaoks juba tugev salafraas: viis juhuslikku ingliskeelset sõna. Kirjuta see üles või hoia seda oma paroolihalduris. Võid ka ise oma fraasi kirjutada.";
  @override
  String get backupSleutelsAndere =>
      "Teine salafraas";
  @override
  String get backupSleutelsGekopieerd =>
      "Salafraas on kopeeritud. Hoia seda kindlas kohas.";
  @override
  String get backupSleutelsTeZwak =>
      "Seda salafraasi on liiga lihtne ära arvata. Tee see pikemaks sõnadega, mis omavahel kokku ei käi, või kasuta pakutut.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Tagasivõetud reeglite loend aegus $datum. Rakendus kasutab seda edasi, kuid uuemat ei saanud.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Logi uuesti sisse";
  @override
  String get verhuisSleutelsInBestand =>
      "Selles failis on sinu seadmete võtmed, krüpteeritult. Hoia oma salafraas käepärast.";
  @override
  String get nieuweTelefoonSleutels =>
      "Taasta seadmete võtmed";
  @override
  String get huisMetingenDelenAan =>
      "Jaga minu mõõtmisi perega";
  @override
  String get uitnodigingGastMislukt =>
      "See telefon ei saanud ühendust salvestada. Küsi uut koodi.";
  @override
  String get uitnodigingWachtOvername =>
      "Ootan, kuni teine telefon selle vastu võtab…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Teine telefon ei võtnud seda vastu. Loo uus kood.";
  @override
  String get uitnodigingGeenGetal =>
      "Kas sa ei näe uuel telefonil numbrit? Siis puuduta „$uitnodigingWeigerKnop“.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Ühendust pole. Proovime edasi.";
  @override
  String get huisUitlegPrijs =>
      "Ühenda oma kodu telefonid. Siis näed, mida keegi teine juba käivitas. Kõik on krüpteeritud; meie ei saa seda lugeda.";
  @override
  String get huisAlleenZonPrijs =>
      "Ülejäänud pere näeb, mida sa täna või eile käivitasid ja millal, ka „$alGedaan“. Sinu sääst läheb arvesse ainult sinu enda telefonis. „$vandaagNiet“ jääb sinu omaks.";
  @override
  String get uitnodigingNieuweApp =>
      "Kas SunMomenti pole veel sinu telefonis? Paigalda rakendus, puuduta esimesel ekraanil „$alElders“ ja kleebi kood.";
  @override
  String get uitnodigingEerstApp =>
      "Kas teises telefonis pole veel SunMomenti? Paigalda rakendus kõigepealt sinna. Kood töötab ainult 10 minutit.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Kokku umbes $totaal\u00A0kWp ($wp paneeli kohta)";
  @override
  String get iOntkoppelenMislukt =>
      "Ühenduse katkestamine ei õnnestunud. Proovi uuesti.";
  @override
  String get iOostEnWest =>
      "Ida ja lääs";
  @override
  String iRichtingGeschat(String richting) =>
      "Kuni sa seda ei tea, arvestab rakendus kõige päikeselisema suunaga: $richting.";
  @override
  String get iKwpWeetIk =>
      "Tean koguvõimsust (kWp)";
  @override
  String get iKwpVeld =>
      "Koguvõimsus";
  @override
  String get iKwpUitleg =>
      "See on pakkumises või inverteri rakenduses. Rakendus arvutab paneelide arvu.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: kui vaja, siis kõige parem kell $tijd";
  @override
  String get lVoorDeZon =>
      "Enne päikest, et kuivati saaks päikese.";
  @override
  String get bwZonEnPrijs =>
      "Valitud päikese ja elektrihinna järgi.";
  @override
  String get sJaarBedragFout =>
      "Kirjuta summa aastas, koma või punktiga.";
  @override
  String get sGetalGroterDanNul =>
      "Kirjuta arv, mis on suurem kui 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Ilma päikeseta kasutab su maja õhtul $avondKw\u00A0kW (sinu enda arv) ja öösel $nachtKw\u00A0kW (rakenduse valitud).${warmtepompKw == null ? '' : " Kui päikest enam pole, lisandub ka su soojuspump: umbes $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Sisestasid ise, et sellest, mis sisse läheb, tuleb tagasi ${percent(pct)}. Rakendus arvestab sellega.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Aku $nu viimasel mõõtmisel ($tijd), madalaim $laag, kõrgeim $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Mõõdetud ajal, kui rakendus oli lahti, siin või mõne pereliikme telefonis.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Käivitatud kell $aan · valmis umbes kell $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Käivitatud kell $aan · valmis';
  @override
  String get akAllesKlaar =>
      'Kõik on valmis.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment on Gala Appsi sõltumatu rakendus. Nimetatud tootjad ei ole rakendust teinud, testinud ega heaks kiitnud ega aita sellega. Kaubamärgid kuuluvad nende omanikele ja on siin ainult selleks, et öelda, millist seadet saad lugeda.";
  @override
  String get koppelAlleenEigen =>
      "Ühenda ainult seade, mis on sinu oma või mida sul on lubatud hallata. Kui see kuulub su üürileandjale või kellelegi teisele, küsi enne. Ära kunagi hiili paroolist ega muust kaitsest mööda.";
  @override
  String get koppelGevorderden =>
      "Edasijõudnutele";
  @override
  String get koppelGevorderdenUitleg =>
      "Neid seadmeid loetakse Modbusi või muu paroolita liidese kaudu. Selle lülitad sisse sina või su paigaldaja. Loe esmalt hoiatust.";
  @override
  String get koppelOpenWaarschuwing =>
      "Loe seda enne, kui selle liidese sisse lülitad. Sellel pole parooli. Kui see on sees, saab iga seade sinu koduvõrgus, ka külalise või nakatunud seade, sinu seadet lugeda ja mõnikord ka juhtida. Ära ava ruuteris porti selle seadme jaoks. Lülita liides uuesti välja, kui sa ühendust enam ei kasuta: ühenduse katkestamine SunMomentis seda ei tee. Kahtled? Jäta see välja; rakendus töötab ka ilma ühenduseta.";
  @override
  String get koppelOpenUit =>
      "Lülita liides oma seadmes uuesti välja, kui sa seda enam ei kasuta.";
  @override
  String get koppelNieuwLabel =>
      "Ühendamine on uus ja seda on veel vähe testitud. Test näitab kohe, kas see sinu juures töötab.";
  @override
  String get koppelNieuwUitleg =>
      "See ühendus on tehtud tootja dokumentatsiooni järgi, kuid seda pole veel päris seadme testiaruandega kinnitatud; allolev test näitab kohe, kas see sinu juures töötab.";
  @override
  String get koppelGarantieAlgemeen =>
      "Rakendus loeb ainult mõõteväärtusi ega saada sinu seadmele seadeid. Garantii eest vastutab tootja; kahtluse korral vaata oma garantiitingimusi.";
  @override
  String get koppelGarantieMaker =>
      "Rakendus ainult loeb; kahtluse korral vaata oma garantiitingimusi.";
  @override
  String get koppelGarantieBosch =>
      "Rakendus loob sinu lüüsi ühe korra juurdepääsuvõtme ega saada muid seadeid. Ühenduse katkestamine ei eemalda seda võtit lüüsist. Kahtluse korral vaata oma garantiitingimusi.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL kirjutab, et igasugune väärkasutus lõpetab garantii.";
  @override
  String get koppelGarantieAnker =>
      "Anker kirjutab, et vale kasutamine võib mõjutada garantiid või seadet kahjustada.";
  @override
  String get koppelGarantieVictron =>
      "Victron pakub Modbus TCP-d sellisena, nagu see on, tasuta ja ilma garantiita.";
  @override
  String get koppelGarantieFritz =>
      "AVM ei anna sellele liidesele garantiid ja võib seda ette teatamata muuta.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong kirjutab, et kasutad seda liidest omal vastutusel ja SunStrong ei võta selle eest vastutust.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber kirjutab, et ei garanteeri sellistele omaloodud integratsioonidele stabiilsust, tuge ega ühilduvust.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU kirjutab, et kasutad seda liidest omal vastutusel ja et see võib muutuda.";
  @override
  String get vKoppelDruk =>
      "Seade vastab, kuid ei anna praegu andmeid. Võib-olla see alles käivitub. Proovi minuti pärast uuesti.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Tootja $merk server palub rakendusel oodata. Proovi veerand tunni pärast uuesti.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Tootja $merk server annab praegu vea. Sina ei saa selle vastu midagi teha. Proovi hiljem uuesti.";
  @override
  String get vKoppelKaartOnbekend =>
      "Seade annab vastuse, mida rakendus ei tunne. Puuduta siin, et seda uuesti testida.";
  @override
  String get vKoppelEcoflowHoofd =>
      "See ei ole sinu EcoFlow süsteemi põhiseade. Sisesta põhiseadme IP-aadress.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Sinu FRITZ!Box vastab, kuid ei näe praegu ühtegi FRITZ!Smart Energy 250 seadet. Kas see on sisse lülitatud ja FRITZ!Boxis registreeritud?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Seade vastab, kuid sellel pole praegu värsket mõõtmist. Vaata seadme enda rakendusest, kas see veel mõõdab.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Arvesse läinud päevi: $n / $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Su paneelid annavad umbes ${percent(pct)} sellest, mida rakendus ootab. See on silmatorkavalt palju. Kas paneelide arv ja ühe paneeli võimsus on õiged?";
  @override
  String get vWaakhondGrens =>
      "Sisestasid piiri, kui palju tohid võrku anda. Päikeselistel päevadel võib see piir su paneele pidurdada. Siis on väiksem toodang tavaline.";
  @override
  String get vCsvLeeg =>
      "Sinu logis pole veel ühtegi kasutuskorda. Seega pole veel midagi jagada.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Kuude kaupa';
  @override
  String get perMaandTelefoon =>
      'Need on selle telefoni käivitused.';
  @override
  String perMaandEerder(String sinds) =>
      'Vanemate käivituste kuud rakendus enam ei tea. Need lähevad arvesse real „$sinds“.';
  @override
  String eersteBeurt(String maand) =>
      'Esimene käivitus: $maand';
  @override
  String get balkonOvernemen =>
      'Mul on see komplekt';
  @override
  String get balkonOvernemenUitleg =>
      'Siis planeerib rakendus sinu seadmed selle komplekti päikese järgi.';
  @override
  String klokVerzetOp(String datum) =>
      '$datum: siis keeratakse kella tunni võrra. Vaata siis siia uuesti: aeg võib olla teine.';
  @override
  String meldTijdTip(String tijd) =>
      'Tavaliselt käivitad seadmed umbes kell $tijd. Teade võib tulla vahetult enne seda.';
  @override
  String meldTijdZet(String tijd) =>
      'Sea teade kella $tijd peale';
  @override
  String get nachtMeten =>
      'Arvuta see elektriarvesti abil';
  @override
  String get nachtMetenUitleg =>
      'Loe arvestit magama minnes ja üles tõustes, koos komakohtadega. Ära lase neil tundidel töötada pesumasinal ega nõudepesumasinal ega lae autot. Kas näitu on kaks? Liida need kokku.';
  @override
  String get nachtStandAvond =>
      'Näit magama minnes';
  @override
  String get nachtStandOchtend =>
      'Näit hommikul';
  @override
  String get nachtUren =>
      'Tunde vahepeal';
  @override
  String nachtUitkomst(String watt) =>
      'Siis kasutab sinu kodu umbes $watt.';
  @override
  String get nachtKanNiet =>
      'See ei saa õige olla. Kontrolli näite ja tunde uuesti.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Seetõttu käivitub see umbes kell $echt, mitte parimal ajal, umbes kell $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Kui sead taimeri kell $tijd, käivitub see parimal ajal.";
  @override
  String aiMorgenAan(String tijd) =>
      'Lülita sisse homme kell $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Täna pole sobivat aega: $namen.' : 'Homme pole sobivat aega: $namen.'} Ajaks $van–$tot palusid sa midagi mitte planeerida.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: täna akust, alates $tijd" : "$name: homme akust, alates $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Praegu $kw\u00A0kW üle, piisavalt: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Siinsed tunnihinnad on prognoos seisuga $tijd. Uuemat praegu ei ole, seega võivad hinnad tulla teistsugused.";
  @override
  String backupLogBestand(String bestand) =>
      "Kas vanemad kirjed on puudu? Siis vali „$bestand“. See on ajast enne logi rikkiminekut.";
  @override
  String get logBeschadigd =>
      "Osa sinu logist oli rikutud ja seda ei saanud lugeda. Seetõttu võivad siin vanemad kirjed puududa. Nüüdsest loeb rakendus edasi nagu tavaliselt.";
  @override
  String get opbrengstTitelDag =>
      "Sisesta oma paneelide toodang";
  @override
  String get opbrengstVraagDag =>
      "Mitu kWh näitab su inverteri rakendus selle päeva kohta?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Rakendus ootas sel päeval $verwacht. See on suur erinevus. Kas arv ja päev on õiged? Siis puuduta veel kord „$knop“.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Rakendus ootab nüüd ${percent(pct)} vähem. See tuleb sinu vastustest küsimusele „$vraag“."
      : "Rakendus ootab nüüd ${percent(pct)} rohkem. See tuleb sinu vastustest küsimusele „$vraag“.";
  @override
  String get tipLijnLijst =>
      "Riputa pesu soojal ja päikeselisel päeval õue, mitte ära kasuta kuivatit.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "Mõõdetud tundidel ootas rakendus päikest $kwh.";
  @override
  String csvBereik(int dagen) =>
      "Failis on sinu korrad viimase $dagen päeva kohta.";
  @override
  String bespaardBekend(String bedrag) =>
      "Säästetud kordadel, mille hind on teada: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Kindlad tunnid ilma elektrita';
  @override
  String get stroomuitvalHint =>
      'Kas elekter lülitatakse välja graafiku järgi? Lisa tunnid.';
  @override
  String get stroomuitvalUitleg =>
      'Kas sinu juures lülitatakse elekter välja graafiku järgi? Lisa need tunnid siia. Rakendus ei planeeri siis neile tundidele midagi, ka mitte veerandtunnile enne ja pärast. Kas graafik muutub? Muuda seda siin, sest rakendus ei hangi seda ise.';
  @override
  String get stroomuitvalDagen =>
      'Mis päevadel?';
  @override
  String get stroomuitvalNacht =>
      'Kas see kestab üle kesköö? Vali siis päev, mil see algab.';
  @override
  String get stroomuitvalGeenDag =>
      'Vali vähemalt üks päev.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: elekter kaob enne käivitumist. Taimeri seadistus võib siis kaduda. Sea see pigem pärast kella $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Sinu graafiku järgi pole päikeselistel tundidel elektrit ($uren). Seepärast ei planeeri rakendus siis midagi.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Täna pole sobivat aega: $namen. Rakendus ei planeeri midagi tundidele, mil elektrit pole ($uren).'
          : 'Homme pole sobivat aega: $namen. Rakendus ei planeeri midagi tundidele, mil elektrit pole ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Graafiku järgi pole elektrit: $uren.';
}
