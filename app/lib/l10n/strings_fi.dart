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

/// Finnish plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.fi, n, one: one, other: other);

/// Suomi. Informal "sinä" (imperative singular), as Finnish consumer apps
/// do. Hours follow the case of the sentence: [uren] gives "6,5 tuntia".
class StringsFi extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Aurinkoa on vain tunteina, joille sovellus ei suunnittele mitään ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Selvästi aurinkoisempaa ei luultavasti tule ${isToday ? 'lähipäivinä' : 'huomisen jälkeen'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Lämminvesivaraaja: anna sen lämmittää halvoilla tunneillasi ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Lämminvesivaraaja: anna sen lämmittää halvimmilla tunneilla ($window).";
  @override
  String get boilerZonderPanelen =>
      "Lämminvesivaraaja: anna sen lämmittää halvimmilla tunneilla.";
  @override
  String get boilerVoetZonderPanelen =>
      "Älä aseta varaajaa alle 60\u00A0°C:n.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Aloitus siirtyi: klo $tijd ilmoitus peruttiin.";
  @override
  String get pHerinneringMislukt =>
      "Muistutusta ei voitu asettaa. Yritä uudelleen.";
  @override
  String get pHeroAllesGeregeld =>
      "Kaikki on hoidettu tältä päivältä.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Muistuta minua huomenna klo $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Saat ilmoituksen huomenna klo $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: ajastimesi ei vielä ulotu niin pitkälle. Aseta se huomenna klo $tijd alkaen.';
  @override
  String get fSpecialAlVoorbij =>
      "Tämä päättymisaika on jo mennyt tänään. Valitse myöhäisempi aika.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Järjestelyssä $scheme verkkoon syötetty sähkö on suunnilleen yhtä arvokasta kuin itse käytetty. Ajoitus merkitsee silloin lähinnä auringon kannalta, ei rahan. Aurinkoajat pysyvät.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Järjestelyssä $scheme saat verkkoon syötetystä sähköstä kiinteän hinnan, joka on korkeampi kuin verkkosähkön hinta. Oma käyttö ei silloin säästä rahaa, kunnes järjestely päättyy.";
  @override
  String get terugleverenLevertNiets =>
      "Täällä verkkoon syötetystä sähköstä ei makseta mitään. Jokainen itse käyttämäsi kWh säästää koko sähkön hinnan.";
  @override
  String get terugleverenMinder =>
      "Täällä verkkoon syötetystä sähköstä saa vähemmän kuin verkkosähkö maksaa. Oma käyttö siis kannattaa.";
  @override
  String get terugkoopEigen =>
      "Täällä verkkoon syötetyn sähkön korvaus on omassa sopimuksessasi sähkönmyyjän kanssa. Syötä se hintojesi kohdalle ($instellingen → $stroomEnPrijs), niin sovellus näyttää, mitä oman sähkön käyttö tuottaa.";
  @override
  String get regelPiekNetbedrijf =>
      "Osa siirtomaksustasi riippuu siitä, kuinka paljon sähköä käytät samaan aikaan. Verkkoyhtiösi päättää, miten se mitataan. Monta suurta laitetta yhtä aikaa yleensä nostaa sitä.";
  @override
  String get regelPiekBlokken =>
      "Osa siirtomaksustasi riippuu sovitusta tehostasi kussakin aikalohkossa. Se on viiden suurimman varttisi keskiarvo kussakin lohkossa, mitattuna lokakuusta syyskuuhun. Jos ylität sen, maksat ylityksestä lisää. Monta suurta laitetta yhtä aikaa nostaa sitä. Voit pyytää verkkoyhtiötäsi muuttamaan sovittua tehoa.";
  @override
  String get piekNotitieAlgemeen =>
      "Yksi kerrallaan, ei yhtä aikaa: niin suurin kulutuksesi pysyy pienenä, ja samalla osa siirtomaksustasi.";
  const StringsFi();

  static const _kuut = [
    'tammikuu', 'helmikuu', 'maaliskuu', 'huhtikuu', 'toukokuu', 'kesäkuu',
    'heinäkuu', 'elokuu', 'syyskuu', 'lokakuu', 'marraskuu', 'joulukuu'
  ];

  @override
  String get zonnig => 'Aurinkoinen päivä';
  @override
  String get wisselend => 'Puolipilvistä';
  @override
  String get weinigZon => 'Vähän aurinkoa';

  @override
  String get vandaag => 'Tänään';
  @override
  String get morgen => 'Huomenna';
  @override
  String get besteMoment => 'Aurinkoa paneeleille';

  @override
  String get deelKnop => 'Jaa kotiväelle';
  @override
  String get deelOnderwerp => 'Aurinkosuunnitelma SunMomentista';
  @override
  String get deelVoet => 'SunMomentin arvio sääennusteen pohjalta.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'Aurinkoista' : 'Puolipilvistä'} ${isToday ? 'tänään' : 'huomenna'}, '
      'paras aika $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: käynnistä nyt, valmis noin klo $klaar.'
      : '$naam: käynnistys klo $start, valmis noin klo $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Tänään' : 'Huomenna'} ei ole hyvää hetkeä suurille laitteille.';
  @override
  String get geenVerwachting =>
      'Tälle päivälle ei ole vielä ennustetta. Katso myöhemmin uudelleen.';
  @override
  String get bewaarDeWas =>
      'Jos se ei voi odottaa: enimmäkseen verkkosähköä. Valitse mieluiten eco-ohjelma: se kuluttaa vähemmän sähköä.';

  @override
  String weekdagKort(int weekday) =>
      const ['Ma', 'Ti', 'Ke', 'To', 'Pe', 'La', 'Su'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'maanantai',
        'tiistai',
        'keskiviikko',
        'torstai',
        'perjantai',
        'lauantai',
        'sunnuntai',
      ][weekday - 1];

  /// "maanantaihin": the illative for "save it for Monday".
  String _weekdagIn(int weekday) => const [
        'maanantaihin',
        'tiistaihin',
        'keskiviikkoon',
        'torstaihin',
        'perjantaihin',
        'lauantaihin',
        'sunnuntaihin',
      ][weekday - 1];

  @override
  String get komendeDagen => 'Tulevat päivät';
  @override
  String get besteLabel => 'paras';
  @override
  String get weekOnzeker => 'Mitä kauempana, sitä epävarmempi.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Siirrä pyykinpesu ${isTomorrow ? 'huomiseen' : _weekdagIn(weekday)}: '
      'silloin on enemmän aurinkoa, noin klo $venster '
      '(${onzeker ? 'vielä epävarma' : 'arvio'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Selvästi aurinkoisempaa ei luultavasti tule '
      '${isToday ? 'lähipäivinä' : 'huomisen jälkeen'}. Jos pyykki ei voi '
      'odottaa, ${isToday ? 'tänään' : 'huomenna'} noin klo $venster on paras '
      'mahdollisuutesi (osin omaa aurinkosähköä).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Siirrä pyykinpesu ${_weekdagIn(weekday)}${onzeker ? ' (vielä epävarma)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Paras hetki: $venster';
  @override
  String get kanaalWeek => 'Paras pyykkipäivä (talvi)';
  @override
  String get kanaalWeekUitleg =>
      'Sunnuntai-iltana: viikon paras pyykkipäivä, vuoden pimeämpänä aikana';
  @override
  String weekTitel(int weekday) =>
      'Paras pyykkipäivä: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Eniten aurinkoa klo $venster. Vielä epävarmaa: katso sovelluksesta aamulla.';
  @override
  String get weerdata =>
      'Säätiedot: Deutscher Wetterdienst (DWD), ICON-maailmanmalli, lisenssi CC BY 4.0, SunMoment muuttaa ne omiksi säätiedostoiksi (Bunny.net). Androidilla joskus varalla Bright Skyn kautta. Osalle paikoista myös DMI (HARMONIE DINI) ja ECMWF (IFS open data), lisenssi CC BY 4.0, ja Yhdysvalloissa NOAA (HRRR). SunMoment muuntaa ne aurinkosähköksi. Paikan tyypillinen aurinkovuosi: PVGIS, © Euroopan unioni.';
  @override
  String get opnieuw => 'Yritä uudelleen';
  @override
  String get brandveilig =>
      'Turvallisuuden vuoksi laitteita ei kannata käyttää, kun nukut tai et ole kotona. Käytä ajastinta vain, jos se on laitteellesi turvallista. Varmista, että palovaroitin toimii.';
  @override
  String get teZonnig => 'Liian optimistinen';
  @override
  String get klopte => 'Melko oikein';
  @override
  String get teSomber => 'Liian pessimistinen';
  @override
  String get bedanktKalibratie => 'Kiitos. Ennuste mukautuu.';
  @override
  String get batterijNotitie =>
      'Kotiakun kanssa ajoitus on vähemmän tärkeää: akku varastoi jo ylijäämän.';
  @override
  String get stekkerbatterijNotitie =>
      'Pistorasia-akun kanssa ajoitus kannattaa yhä: lämmittäessään pesukone ja astianpesukone ottavat paljon enemmän kuin akku antaa.';
  @override
  String get capaciteitNotitie =>
      'Peräkkäin, ei yhtä aikaa: näin tehomaksun huippu (Flanderi) pysyy matalana.';
  @override
  String get piekNotitie =>
      'Yksi kerrallaan, ei yhtä aikaa: niin kuukauden suurin huippusi pysyy pienenä.';
  @override
  String verouderdeData(String tijd) =>
      'Ei yhteyttä – viimeisin ennuste: $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Ei vielä uutta ennustetta – viimeisin ennuste: $tijd.';
  @override
  String get taalEnWeergave => 'Kieli ja ulkoasu';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Yhteen suuntaan mahtuu enintään $max paneelia. Poista ensin paneeleja kattopinnoilta.';
  @override
  String get taalMeertalig => 'Kieli / Language';
  @override
  String get waarPanelen => 'Missä paneelisi ovat?';
  @override
  String get panelenOpDak => 'Katolla';
  @override
  String get panelenDakStekker => 'Katto + pistorasiapaneelit';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof katolla + $plug pistorasiaan, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Katto';
  @override
  String get stekkerDeel => 'Pistorasiapaneelit';
  @override
  String deel(int n) => 'Osa $n';
  @override
  String get geenAutoBoiler => 'Ei autoa eikä lämminvesivaraajaa';
  @override
  String get omvormerVraag => 'Invertterisi teho';
  @override
  String get omvormerUitleg => 'Montako wattia sarjasi saa syöttää? '
      'Sen näet invertteristä tai käyttöohjeesta.';
  @override
  String get grpApp => 'Sovellus';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n paneeli', other: '$n paneelia');
  @override
  String get timerBereikHint => 'Katso, mihin lukuun asti se menee, esim. 24\u00A0h.';
  @override
  String get checkGeplandUit =>
      'Aamuilmoitusta ei ole ajastettu: se on pois päältä. Ota se käyttöön: '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Aamuilmoitusta ei ole ajastettu: puhelimesi on eri aikavyöhykkeellä '
      'kuin paneelisi.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Päivittyi viimeksi itsestään: $tijd. Siitä on liian kauan: '
      'Android rajoittaa sovelluksen toimintaa taustalla.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: ajastin asetettu';
  @override
  String get alleenStekker => 'Vain pistorasiapaneelit';
  @override
  String get stekkerStand => 'Miten ne on asennettu?';
  @override
  String get dakRechtop => 'Pystyssä (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Myöhemmin: $naam klo $tijd';
  @override
  String get heroAllesAan => 'Kaikki käynnistetty. Loput hoituvat itsestään.';
  @override
  String get statusStraks => 'Myöhemmin';
  @override
  String get statusVoorbij => 'Ohi';
  @override
  String boilerKlok(String from, String to) =>
      'Lämminvesivaraaja: aseta kellokytkin aikaan $from⁠–⁠$to. Asetus toimii tulevina viikkoina.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Lämminvesivaraaja: aseta kellokytkin nyt aikaan $from⁠–⁠$to.'
      '${clockChanged ? ' Kelloja on siirretty tunnilla.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Tehty';
  @override
  String get boilerKlokSeizoen =>
      'Lämminvesivaraaja: näinä viikkoina aurinkoa on liian vähän. Anna sen lämmittää yöllä.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Tänään riittävästi aurinkoa.' : 'Huomenna riittävästi aurinkoa.';
  @override
  String boilerKlokDeels({required bool today}) =>
      '${today ? 'Tänään' : 'Huomenna'} varaajalle jää jonkin verran aurinkoa: loput tulee verkosta.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      '${today ? 'Tänään' : 'Huomenna'} varaajalle jää vähän aurinkoa: se käyttää verkkosähköä.';
  @override
  String stapVan(int n, int total) => 'Vaihe $n/$total';
  @override
  String besparingKop(String amount) => 'Noin $amount vuodessa';
  @override
  String get besparingModelKort =>
      'Vuodesta 2027, kun pesukone, astianpesukone ja kuivausrumpu käyvät '
      'omalla aurinkosähköllä (keskivertotalous).';
  @override
  String get besparingModelExtra =>
      'Sähköisen lämminvesivaraajan tai sähköauton kanssa jopa '
      '40⁠–⁠370 € vuodessa.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Pesukone, astianpesukone ja kuivausrumpu voivat yhdessä siirtää noin '
      '$kwh kWh vuodessa aurinkoisiin tunteihin. Itse käytetty kWh '
      'on noin $gap arvokkaampi kuin verkkoon myyty.';
  @override
  String get besparingAlgemeenExtra =>
      'Sähköisen lämminvesivaraajan tai sähköauton kanssa paljon enemmän.';
  @override
  String get wattPerPaneelKort => 'Wattia per paneeli (tarjouksessa, esim. 430)';
  @override
  String get codeGekopieerd => 'Koodi kopioitu.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Widget kuuluu täysversioon.";
  @override
  String get beurtenVolledig =>
      "Käyttökertojen seuranta kuuluu täysversioon.";
  @override
  String get autoBoilerVolledig =>
      "Auto ja lämminvesivaraaja kuuluvat täysversioon.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Kokeilu päättyy: $dag klo $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Sen jälkeen ilmoituksia ei enää tule.";
  @override
  String get meldingenVolledig => 'Ilmoitukset kuuluvat täysversioon.';
  @override
  String panelenNaar(bool north) => north
      ? 'Paneelit ovat nyt pohjoiseen, kuten tällä paikkakunnalla on tavallista.'
      : 'Paneelit ovat nyt etelään, kuten tällä paikkakunnalla on tavallista.';
  @override
  String avondmeldingAan(String hhmm) =>
      'Iltailmoitus on nyt päällä ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'eilen klo $tijd';

  @override
  String get wasmachine => 'Pesukone';
  @override
  String get vaatwasser => 'Astianpesukone';
  @override
  String get wasdroger => 'Kuivausrumpu';

  @override
  String eindtijd(String tijd) => 'Aseta valmistumisajaksi klo $tijd';
  @override
  String startOm(String tijd) => 'Käynnistä klo $tijd';
  @override
  String get momentVoorbij =>
      'Liian myöhään, jotta koko ohjelma ehtisi käydä auringossa.';
  @override
  String get zetNuAan => 'Käynnistä nyt';
  @override
  String get geenApparaten =>
      'Valitse kohdassa $instellingen → $grpApparaten, mitkä laitteet suunnitellaan.';
  @override
  String get drogerNaThuiskomst =>
      'Kuivausrumpu suunnitellaan vain, kun joku on kotona, ja asetustesi mukaan kukaan ei ole kotona päivän aurinkoisimpaan aikaan.';
  @override
  String get alleenAlsThuis =>
      'Nämä laitteet suunnitellaan vain, kun joku on kotona, ja asetustesi mukaan kukaan ei ole kotona päivän aurinkoisimpaan aikaan.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Ajastimesi ei vielä ulotu niin pitkälle. Aseta se huomenna klo $tijd alkaen.'
      : 'Ajastimesi ei vielä ulotu niin pitkälle. Aseta se klo $tijd alkaen.';
  @override
  String get timerMorgenochtend =>
      'Ajastimesi ei vielä ulotu niin pitkälle. Aseta se huomenna aamulla.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _plural(h, one: '$h\u00A0tunti', other: '$h\u00A0tuntia');
    if (h == 0) return 'puoli tuntia';
    return '$h,5\u00A0tuntia';
  }

  @override
  String urenKort(int h) => '$h h';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Paras hetki laitteillesi';
  @override
  String get welkomUitleg =>
      "Aamulla sovellus kertoo, moneenko tuntiin ajastin asetetaan. Jos sinulla on aurinkopaneelit, laitteesi käy aurinkoisena päivänä silloin omalla aurinkosähköllä eli omien paneeliesi sähköllä. Jos sinulla on halvat tunnit, sovellus näyttää ne.";
  @override
  String get welkomAutoBoiler => "Sama toimii myös sähköautollesi ja lämminvesivaraajallesi.";
  @override
  String get besparingModel =>
      'Vuodesta 2027 keskivertotalous, jolla on aurinkopaneelit, säästää '
      'arviolta 10⁠–⁠70 € vuodessa, kun pesukone, astianpesukone '
      'ja kuivausrumpu käyvät omalla aurinkosähköllä. Sähköisen '
      'lämminvesivaraajan tai sähköauton kanssa jopa 40⁠–⁠370 € vuodessa.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Pesukone, astianpesukone ja kuivausrumpu voivat yhdessä siirtää noin '
      '50⁠–⁠220 kWh vuodessa aurinkoisiin tunteihin. Itse käytetty '
      'kWh on noin $gap arvokkaampi kuin verkkoon myyty. Se on noin $perYear '
      'vuodessa. Sähköisen lämminvesivaraajan tai sähköauton kanssa paljon enemmän.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '$amount €',
    Currency.chf => '$amount CHF',
    Currency.gbp => '£$amount',
    Currency.dkk => '$amount DKK',
  };
  @override
  String get besparingZonderBedrag =>
      'Pesukone, astianpesukone ja kuivausrumpu voivat yhdessä siirtää noin '
      '50⁠–⁠220 kWh vuodessa aurinkoisiin tunteihin. Säästö riippuu '
      'sähkösi hinnan ja verkkoon myydyn sähkön hinnan erotuksesta.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Järjestelyssä $scheme verkkoon syötetty sähkö vähennetään verkosta '
      'otetusta. Aurinkoon ajoittaminen säästää silloin laskussa vähän, kunnes '
      'järjestely päättyy.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Onko sinulla vielä vanha järjestely ($scheme)?';
  @override
  String get oudeRegelingUitleg => "Uudet järjestelmät eivät voi enää liittyä siihen. Ota tämä käyttöön, jos järjestelmäsi kuuluu yhä siihen: silloin sovellus laskee sen mukaan.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Päällä: sovellus ei enää anna rahaneuvoja, koska tällä järjestelyllä kellonaika muuttaa laskua vähän. Aurinkotunnit pysyvät.';
  @override
  String get land => 'Maa';
  @override
  String get plaats => 'Paikkakunta';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Alankomaat',
    Country.be => 'Belgia',
    Country.de => 'Saksa',
    Country.at => 'Itävalta',
    Country.ch => 'Sveitsi',
    Country.li => 'Liechtenstein',
    Country.lu => 'Luxemburg',
    Country.gb => 'Yhdistynyt kuningaskunta',
    Country.fr => 'Ranska',
    Country.dk => 'Tanska',
    Country.world => 'Muu maa',
  };

  @override
  String get stap1Titel => 'Missä paneelisi ovat?';
  @override
  String get stap1Uitleg => "Säätä ja asuinpaikkasi sähkön hintoja varten. Ei osoitetta, ei GPS:ää: lähellä oleva paikkakunta riittää.";
  @override
  String get weerdataKort =>
      'Sää: DWD (CC BY 4.0), aurinkosähköksi muuntanut SunMoment.';
  @override
  String get opbrengstLink => 'Osuuko arvio? Syötä eilinen tuotto';
  @override
  String get ritmeVraag => 'Kuinka usein haluat ilmoituksen?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Noin 2 kertaa viikossa',
        NudgeRhythm.some => 'Noin 3 kertaa viikossa',
        NudgeRhythm.every => 'Joka aurinkoinen päivä',
      };
  @override
  String get ritmeUitleg =>
      'Sovellus valitsee tulevien päivien aurinkoisimmat. Yksi ilmoitus kattaa kaikki laitteesi.';
  @override
  String get meldingSub => 'Aurinkoisimpina päivinä.';
  @override
  String startRond(String tijd) => 'Käynnistyy noin klo $tijd';
  @override
  String get thuiskomVraag => 'Milloin joku yleensä tulee kotiin?';
  @override
  String get thuiskomWisselt => 'Vaihtelee';
  @override
  String get thuiskomAnderUur => 'Muu aika…';
  @override
  String get thuiskomUitleg =>
      'Silloin pyykki pestään vielä auringossa ja on valmis, kun tulet kotiin. Kuivausrumpu käy vain, kun joku on kotona.';
  @override
  String proefNog(int days) => _plural(days, one: 'Ilmainen kokeilu: $days päivä jäljellä', other: 'Ilmainen kokeilu: $days päivää jäljellä');
  @override
  String proefEindigtOm(String tijd) =>
      "Ilmainen kokeilu: päättyy tänään klo $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Ilmainen kokeilu: päättyy huomenna klo $tijd";
  @override
  String get proefVoorbijTitel => 'Ilmainen kokeilusi on päättynyt';
  @override
  String koopKnop(String? price) => price == null ? 'Osta' : 'Osta hintaan $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Ostitko jo aiemmin? Palauta aiempi ostoksesi.";
  @override
  String get gekocht => 'Ostettu. Kiitos tuestasi.';
  @override
  String get koopMislukt => 'Osto ei onnistunut. Yritä myöhemmin uudelleen.';
  @override
  String get koopWacht =>
      'Maksuasi käsitellään vielä. Tämä voi kestää hetken.';
  @override
  String get winkelWeg =>
      'Play Kauppaan ei juuri nyt saada yhteyttä. Avaa Play Kauppa, tarkista, että olet kirjautunut sisään, ja yritä uudelleen.';
  @override
  String get geenAankoop => "Tältä Google-tililtä ei löytynyt ostoa. Ostitko toisella tilillä? Valitse se tili Play Kaupassa ja napauta uudelleen.";
  @override
  String get huisTitel => 'Kotiväki';
  @override
  String get huisUitleg =>
      'Yhdistä kotisi puhelimet. Silloin viikkokortti laskee kaikkien aurinkokerrat, ja näet, mitä joku muu on jo käynnistänyt. Kaikki on salattu; me emme voi lukea sitä.';
  @override
  String get huisStart => 'Näytä koodini';
  @override
  String get huisCodeUitleg =>
      'Lähetä tämä koodi toiseen puhelimeen ja syötä se siellä kohtaan Asetukset, sitten Sovellus, sitten Kotiväki, sitten Minulla on koodi. Älä jaa sitä muille: koodin haltija näkee paikkakuntasi ja asetuksesi ja voi muuttaa sitä, mitä jaatte.';
  @override
  String get huisCodeDelen => 'Jaa koodi';
  @override
  String get huisHebCode => 'Minulla on koodi';
  @override
  String get huisCodeVeld => 'Koodi kotiväeltä';
  @override
  String get huisCodeFout =>
      'Tämä koodi ei ole oikein. Napauta ”$huisScan” ja osoita kameralla toisen puhelimen QR-koodia, tai kopioi koko koodi ja napauta ”$huisPlakken”.';
  @override
  String get huisCodeEigen =>
      'Tämä on tämän puhelimen oma koodi. Anna toisen puhelimen koodi.';
  @override
  String get huisKoppelenMislukt =>
      'Yhdistäminen ei onnistunut. Tarkista internetyhteys ja yritä uudelleen.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Leikepöydällä ei ole kotiväen koodia. Kopioi koko koodi ja liitä uudelleen.';
  @override
  String get huisBezigBijwerken =>
      'Päivitetään…';
  @override
  String get huisPlakken => 'Liitä';
  @override
  String get huisKoppelen => 'Yhdistä';
  @override
  String get huisWelGekoppeld => 'Yhdistetty.';
  @override
  String get huisOntkoppelen => 'Poista yhteys';
  @override
  String get huisOntkoppelenVraag =>
      'Poistetaanko yhteys? Muut puhelimet eivät enää näe kertojasi. Jo saapunut tieto säilyy.';
  @override
  String get huisNietGekoppeld => 'Ei yhdistetty';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: yhdistämiskoodi';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Ei vielä yhdistetty. Jaa koodi toiseen puhelimeen.'
      : 'Yhdistetty $others muuhun puhelimeen';
  @override
  String huisLaatst(String when) => 'Päivitetty viimeksi: $when';
  @override
  String huisBericht(String code) =>
      'Yhdistä SunMomentisi minun puhelimeeni: $instellingen → $grpApp → $huisTitel → $huisHebCode. Älä jaa tätä koodia muille.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Yhdessä: ${_plural(runs, one: 'kerran', other: '$runs kertaa')} omalla aurinkosähköllä tällä viikolla';
  @override
  String get widgetProefVoorbij => 'Kokeilu päättyi · avaa SunMoment';
  @override
  String get volledigTitel => 'SunMoment-täysversio';
  @override
  String get eenmalig => 'Maksa kerran, ei tilausta.';
  @override
  String get geenPlaatsGevonden =>
      'Paikkakuntaa ei löytynyt. Kokeile jotakin lähellä olevaa isompaa paikkakuntaa.';
  @override
  String get schattingBewolking =>
      'Säälähteellämme ei ole täällä auringonvalon mittauksia. Arvioimme auringonpaisteen pilvisyyden perusteella, joten arvio on epätarkempi.';
  @override
  String get aantalPanelen => 'Paneelien määrä';
  @override
  String get richting => 'Mihin suuntaan paneelit osoittavat?';
  @override
  List<String> get compass => const [
    'P',
    'KO',
    'I',
    'KA',
    'E',
    'LO',
    'L',
    'LU',
  ];
  @override
  List<String> get compassLong => const [
    'Pohjoinen',
    'Koillinen',
    'Itä',
    'Kaakko',
    'Etelä',
    'Lounas',
    'Länsi',
    'Luode',
  ];
  @override
  String get tweedeKant => 'Mihin suuntaan toinen puoli osoittaa?';
  @override
  String get meerDakvlakken => 'Paneeleja useaan suuntaan';
  @override
  String get meerDakvlakkenUitleg =>
      'Esimerkiksi itään ja länteen tai tasakatto ja harjakatto.';
  @override
  String dakvlak(int n) => 'Kattopinta $n';
  @override
  String get dakvlakToevoegen => 'Lisää kattopinta';
  @override
  String get dakvlakWeghalen => 'Poista kattopinta';
  @override
  String get weergave => 'Ulkoasu';
  @override
  String get themaSysteem => 'Sama kuin puhelimessa';
  @override
  String get themaLicht => 'Vaalea';
  @override
  String get themaDonker => 'Tumma';
  @override
  String get verdelingVraag => 'Montako paneelia kummallakin puolella?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 ${_plural(n1, one: 'paneeli', other: 'paneelia')} · '
      '$kant2: $n2 ${_plural(n2, one: 'paneeli', other: 'paneelia')}';
  @override
  String get soortDak => 'Kattotyyppi';
  @override
  String get dakSchuin => 'Kalteva (${approx('35°')})';
  @override
  String get dakPlat => 'Tasainen (${approx('12°')})';
  @override
  String get dakSteil => 'Jyrkkä (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Jos täytät tämän, sovellus laskee tarkemmin juuri sinun paneeleillesi. Montako kWh ne tuottivat viime vuonna? Sen näet invertterisi sovelluksesta.';
  @override
  String get jaarOpbrengstKort => 'Viime vuoden tuotto (valinnainen)';
  @override
  String get jaarOpbrengstFout => 'Syötä kokonaisluku, esimerkiksi 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Luku on näille paneeleille epätavallinen. Tarkista nollien määrä.';
  @override
  String get batterijVraag => 'Onko sinulla akku aurinkosähkölle?';
  @override
  String get batterijNee => 'Ei';
  @override
  String get batterijThuis => 'Kotiakku';
  @override
  String get batterijStekker => 'Pistorasia-akku';
  @override
  String get batterijStekkerUitleg => 'Onko sinulla molemmat? Valitse silloin molemmat.';
  @override
  String get stap3Titel => 'Mitkä laitteet käyvät aurinkosähköllä?';
  @override
  String get timerVraag => 'Millainen ajastin pesukoneessasi on?';
  @override
  String get timerVraagVaatwasser => 'Millainen ajastin astianpesukoneessasi on?';
  @override
  String get zelfdeTimerVaatwasser =>
      'Astianpesukoneessa on sama ajastin kuin pesukoneessa';
  @override
  String get timerVraagDroger => 'Millainen ajastin kuivausrummussasi on?';
  @override
  String get zelfdeTimerDroger =>
      'Kuivausrummussa on sama ajastin kuin pesukoneessa';
  @override
  String get eigenApparaatToevoegen => 'Lisää oma laite';
  @override
  String get eigenApparaatAanpassen => 'Oma laitteesi';
  @override
  String get eigenVoorbeelden => 'Pikavalinta:';
  @override
  String get eigenNaam => 'Nimi';
  @override
  String get eigenNaamHint => 'Esim. leipäkone';
  @override
  String get eigenVermogen => 'Montako wattia? Katso laitteen tyyppikilvestä.';
  @override
  String get eigenDuur => 'Kuinka kauan se käy?';
  @override
  String get eigenPiekDuur => 'Kuinka kauan raskas osa kestää?';
  @override
  String get eigenPiekVraag => 'Milloin se käyttää eniten sähköä?';
  @override
  String get eigenPiekGelijk => 'Suunnilleen saman verran koko ajan';
  @override
  String get eigenPiekBegin => 'Enimmäkseen alussa (lämmitys)';
  @override
  String get eigenTimerVraag => 'Millainen ajastin siinä on?';
  @override
  String get eigenWegVraag => 'Saako sen käyttää, kun ketään ei ole kotona?';
  @override
  String get eigenNietVoor =>
      'Ei lämmittimelle, liedelle, friteerauskeittimelle tai silitysraudalle: ne eivät saa olla päällä ilman valvontaa.';
  @override
  String get weghalen => 'Poista';
  @override
  String get wijzigingenBewaren => 'Tallennetaanko muutokset?';
  @override
  String get weggooien => 'Hylkää';
  @override
  String get voorbeeldEbike => 'Sähköpyörän akku';
  @override
  String get voorbeeldOntvochtiger => 'Ilmankuivain';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000} ${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0tunti', other: '$h\u00A0tuntia');
    final ms = _plural(m, one: '$m\u00A0minuutti', other: '$m\u00A0minuuttia');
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
  String get timerKlaarOver => 'Valmis … h kuluttua';
  @override
  String get timerStartOver => 'Käynnistys … h kuluttua';
  @override
  String get timerEindtijd => clockTexts('Valmistumisaika (esim. valmis klo 14:00)');
  @override
  String get timerGeen => 'Ei ajastinta';
  @override
  String get timerBereik => 'Kuinka pitkälle ajastimesi enintään menee?';
  @override
  String get thuisVraag =>
      'Onko päivällä yleensä joku kotona käynnistämässä laitteita?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Kyllä: sovellus valitsee kullekin laitteelle päivän aurinkoisimman '
          'ajan. Käynnistät sen itse tai käytät ajastinta. Kuivausrumpu voi '
          'käydä myös päivällä.'
      : 'Ei: pesukone ja astianpesukone saavat ajastinasetuksen, joten ne '
          'käyvät auringossa, kun olet poissa. Kuivausrumpu odottaa, kunnes '
          'olet kotona: on turvallisempaa olla paikalla, kun se käy. '
          'Iltailmoituksesta tiedät jo edellisenä iltana, miten ajastin asetetaan.';
  @override
  String get infoStekkerTitel => 'Mitä ovat pistorasiapaneelit?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Pistorasiapaneelit (parvekepaneelit) ovat muutama paneeli, jotka '
      'kytket itse pistorasiaan. ${general ? 'Sallittu wattimäärä vaihtelee maittain.' : 'Yhdessä ne saavat syöttää enintään $watts wattia.'}\n\n'
      'Valitse kohdassa ”$omvormerVraag”, montako wattia sarjasi saa syöttää. '
      'Onko sinulla paneeleja myös katolla? Silloin se koskee vain '
      'pistorasiapaneeleita, ei kattoa.';
  @override
  String get infoBatterijTitel => 'Kotiakku vai pistorasia-akku?';
  @override
  String get infoBatterij =>
      'Kotiakku: suuri akku (usein 5–15\u00A0kWh), jonka asentaja kytkee. '
      'Se varastoi päivällä suuren osan aurinkosähköstäsi.\n\n'
      'Pistorasia-akku: pienempi akku (usein 1–3\u00A0kWh), jonka kytket itse '
      'pistorasiaan. Se antaa yleensä enintään 800 wattia. Sallittu wattimäärä vaihtelee maittain.\n\n'
      'Voit omistaa molemmat. Valitse silloin molemmat.\n\n'
      'Mitä tämä tarkoittaa sovellukselle? Kotiakun kanssa ajoitus on '
      'vähemmän tärkeää: akku varastoi jo ylijäämän. Pelkän pistorasia-akun '
      'kanssa ajoitus kannattaa yhä: pesukone ottaa lämmittäessään noin '
      '2 000 wattia, paljon enemmän kuin akku antaa.\n\n'
      'Sähkökatko? Akku pitää kodin sähköt päällä vain, jos se on asennettu varavoimakytkennällä. Kysy asentajaltasi.';
  @override
  String get infoThuisTitel => 'Miksi tämä kysymys?';
  @override
  String get infoThuis =>
      'Vastauksesi muuttaa suunnitelmaa näin:\n\n'
      '• Kyllä: sovellus valitsee kullekin laitteelle aurinkoisimman ajan. '
      'Käynnistät sen itse tai käytät ajastinta.\n\n'
      '• Ei: pesukone ja astianpesukone saavat ajastinasetuksen, joten ne '
      'käyvät auringossa, kun olet poissa. Kuivausrumpu suunnitellaan vain '
      'ajalle, jolloin olet kotona: on turvallisempaa olla paikalla. '
      'Iltailmoituksesta tiedät jo edellisenä iltana, miten ajastin asetetaan.\n\n'
      '• Päivällä myös jääkaappi, reititin ja muut laitteet käyttävät aurinkosähköä. '
      'Silloin pesukoneelle jää vähemmän. '
      'Kun joku on kotona, tämä kulutus on suurempi: sovellus laskee noin 400\u00A0watilla, muuten 250\u00A0watilla. '
      'Siksi sovellus suunnittelee silloin hieman varovaisemmin.';
  @override
  String get auto2Vraag => "Lataatko kotona myös toista sähköautoa?";
  @override
  String get auto2ThuisVraag => "Milloin toinen auto on päivällä kotona?";
  @override
  String get auto2Uitleg =>
      "Toinen auto saa auringon, joka jää yli ensimmäisen latautuessa. Halvat tunnit ja ilmoitus koskevat ensimmäistä autoa.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Toinen auto: aseta latausvirraksi $amps\u00A0A, klo $from–$to. Noin $kwh\u00A0kWh katoltasi.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Toinen auto: onko se sittenkin kotona? Silloin klo $from–$to, $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Toinen auto: tänään aurinkoa jää ensimmäisen auton jälkeen liian vähän."
      : "Toinen auto: huomenna aurinkoa jää ensimmäisen auton jälkeen liian vähän.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Auto: aseta latausasema tai auton sovellus $amps A:iin (latausvirta), klo $from–$to. Noin $kwh kWh katoltasi.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler
          ? 'Auto ja lämminvesivaraaja'
          : (car ? 'Sähköauto' : 'Lämminvesivaraaja');
  @override
  String get autoNiet =>
      'Auto: tänään ei ole enää tarpeeksi aurinkoa. Lataa, kun sinulle sopii.';
  @override
  String get autoVoorbij =>
      'Auto: tämän päivän aurinko on ohi. Lataa, kun sinulle sopii.';
  @override
  String get boilerVoet =>
      "Liian vähän lämmintä vettä talvella? Lisää toinen jakso yöhön. Älä aseta varaajaa alle 60\u00A0°C:n.";
  @override
  String get autoVraag => 'Lataatko sähköautoa kotona?';
  @override
  String get autoGeen => 'En';
  @override
  String get auto1Fase => 'Kyllä, yksivaiheisesti (1\u00A0vaihe)';
  @override
  String get auto3Fasen => 'Kyllä, kolmivaiheisesti (3\u00A0vaihetta)';
  @override
  String get ampVraag =>
      "Montako ampeeria vaihetta kohden autosi lataa? Valitse pienempi auton ja latausaseman arvoista.";
  @override
  String get boilerVraag =>
      'Onko sinulla kellokytkimellä ohjattava lämminvesivaraaja tai lämpöpumppu, jossa on lämminvesivaraaja?';
  @override
  String get boilerGeen =>
      "Ei, tai en tiedä";
  @override
  String get boilerElektrisch => 'Sähköinen lämminvesivaraaja';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Aurinkovaraaja sähkövastuksella';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Lämpöpumppu (käyttövesi), jossa on oma aikaohjelma";
  @override
  String get ja => 'Kyllä';
  @override
  String get nee => 'Ei';
  @override
  String get meldingKnop => 'Ilmoita minulle aurinkoisina päivinä';
  @override
  String get zonderMelding => 'Näytä suunnitelmani';
  @override
  String get verder => 'Seuraava';
  @override
  String get terug => 'Takaisin';
  @override
  String get klaar => 'Valmis';

  @override
  String get instellingen => 'Asetukset';
  @override
  String get meldingen => 'Ilmoitukset';
  @override
  String get ochtendmelding => 'Aamuilmoitus';
  @override
  String get tijdOchtendmelding => 'Aamuilmoituksen aika';
  @override
  String get tijdAvondmelding => 'Iltailmoituksen aika';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Valitse aika klo 16:00 alkaen. Se katoaa keskiyöllä; suunnitelma on sen jälkeen sovelluksessa.');
  @override
  String get avondmelding => 'Iltailmoitus: huomisen suunnitelma';
  @override
  String get privacyBronnen => 'Yksityisyys ja lähteet';
  @override
  String get privacyTekst =>
      'Tiliä ei tarvita, eikä sovellus lähetä meille mitään, mitä voisimme lukea. Meille tulee vain palauteviesti, jonka lähetät itse.\n\nPuhelimesi hakee sääennusteen itse (tiedot sääpalveluilta, kuten Saksan DWD:ltä). Ennuste koskee omaa paikkaasi, ja sovellus yhdistää sen omiin aurinkopaneeleihisi, kattoosi ja laitteisiisi. Kaikissa maissa sovellus kysyy ensin omista säätiedostoistamme Bunny.netistä (eurooppalainen yritys). Jotta sijaintisi pysyy yksityisenä, puhelimesi lataa sieltä laajan alueen sään. Siitä puhelin valitsee itse ennusteen omalle paikallesi, noin 10\u00A0km:n ruudulle. Näin kukaan ei saa tietää, missä asut, ja ennuste on silti paikallinen. Jos säätiedostomme eivät vastaa, Android-puhelin kysyy Bright Skyltä. Silloin sovellus lähettää sijaintisi pyöristettynä noin 10\u00A0km:n alueeksi. Kuten kaikissa verkkopyynnöissä, sääpalvelu, jolta sovellus kysyy, näkee IP-osoitteesi.\n\niPhonessa tai iPadissa sovellus hakee sään vain omista säätiedostoistamme Bunny.netissä, kaikissa maissa.\n\nIlman yhdistämistä kaikki asetuksesi pysyvät puhelimessasi. Jos yhdistät kotiväkesi, luettelosi siitä, minkä laitteen käynnistit ja milloin, kulkee salattuna pienen Bunny.net-skriptimme kautta. Silloin myös kotisi asetukset kulkevat salattuina (kuten paikkakuntasi, kattosi, laitteesi ja sopimuksesi), jotta kotiväkesi jäsen voi ottaa ne käyttöön yhdellä painikkeella. Me emme voi lukea mitään näistä. Mukana kulkee myös tieto siitä, minkä laitteen merkitsit tänään valinnalla ”Jo tehty”. Sitä ei koskaan lasketa säästöksi.\n\nPörssisähkösopimuksella puhelimesi hakee Bunny.netistä myös hinta-alueesi hintatiedoston. Australiassa (paitsi Länsi-Australiassa ja Pohjoisterritoriossa) se on NEM-alueesi tiedosto. Kun valitset Tanskassa verkkoyhtiösi, puhelin hakee myös yhtiön tariffitiedoston. Paikkakuntaasi ei lähetetä. Jokaisessa pyynnössä, myös Androidilla, palvelu näkee IP-osoitteesi, kuten millä tahansa verkkosivulla.';
  @override
  String get privacyTekstKoppelen =>
      "Jos yhdistät mittarin, invertterin tai akun, puhelimesi lukee sitä vain, kun sovellus on auki: yleensä suoraan omassa wifi-verkossasi, muutaman merkin kohdalla valmistajan palvelun kautta avaimella, jonka luot siellä itse. Avain menee vain tälle valmistajalle, ei meille. Jos yhdistät myös kotiväkesi, laitteen osoite (ilman avainta) ja sen mittaukset kulkevat salattuina mukana.";
  @override
  String get privacyVerklaring => 'Koko tietosuojaseloste';
  @override
  String get ossLicenties => 'Avoimen lähdekoodin lisenssit';
  @override
  String get weerdataLicentie => 'Säätietojen lisenssi (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'SunMomentin ilmoitukset ovat pois päältä. Ota ne käyttöön sovelluksen asetuksista.';

  @override
  String klaarRond(String tijd) => 'valmis noin klo $tijd, kun tulet kotiin';

  @override
  String get gedaan => 'Käynnistetty';
  @override
  String get widgetMeerApparaten => 'Lisää laitteita';
  @override
  String mijlpaal(int n) =>
      'Virstanpylväs: $n. kertasi omalla aurinkosähköllä.';
  @override
  String zonweek(int n) => n == 0
      ? 'Tällä viikolla ei vielä omalla aurinkosähköllä'
      : '${_plural(n, one: 'Kerran', other: '$n kertaa')} omalla aurinkosähköllä tällä viikolla';
  @override
  String get huisVol =>
      'Tämä kotiväki on täynnä: siihen mahtuu 8 puhelinta. Vanhat puhelimet, joiden yhteyttä ei katkaistu, lasketaan mukaan vielä 90 päivän ajan. Etkö halua odottaa? Napauta ”$huisNieuweCode” ja lähetä uusi koodi muille.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Etkö voi maksaa juuri nyt? Käytä SunMomentia ilmaiseksi.";
  @override
  String get gratisVragenTitel =>
      "Käytä SunMomentia ilmaiseksi";
  @override
  String get gratisVragenUitleg =>
      "Jokainen ansaitsee käyttää omaa aurinkoaan tai halpoja tunteja fiksusti, myös silloin, kun raha on hetkellisesti tiukalla. Jokainen oman aurinkosähkön kilowattitunti, jonka käytät itse, on pois sähköverkosta otetusta. Siksi voit käyttää SunMomentia myös ilmaiseksi. Saat kaiken käyttöösi tässä puhelimessa, eikä mitään kysytä.";
  @override
  String get gratisVragenUitleg2 =>
      "Paraneeko tilanne myöhemmin? Voit aina ostaa sovelluksen tai antaa tipin ($instellingen → $volledigTitel). Näin autat myös muita, joilla ei ole siihen varaa.";
  @override
  String get gratisVragenJa =>
      "Käytä ilmaiseksi";
  @override
  String get gratisGekozen =>
      "Käytät SunMomentia ilmaiseksi. Kiva, että olet mukana.";
  @override
  String get gratisGekozenKort =>
      "Käytät SunMomentia ilmaiseksi.";
  @override
  String get tochKopen =>
      "Osta silti";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Voisitko ostaa SunMomentin nyt?";
  @override
  String get gratisVraagTekst =>
      "Olet käyttänyt SunMomentia ilmaiseksi jo jonkin aikaa. Pystyisitkö maksamaan nyt? Yhdellä ostolla autat sovellusta eteenpäin ja myös niitä, joilla ei ole varaa maksaa. Voit myös jatkaa ilmaiseksi; silloin mikään ei muutu.";
  @override
  String get gratisDoorgaan =>
      "Jatka ilmaiseksi";
  @override
  String get nietMeerVragen =>
      "Älä kysy uudelleen";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Sää: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Sää: KNMI ja Saksan sääpalvelu (DWD)";
  @override
  String get knmiBron => "Lähde: KNMI, CC BY 4.0, muokattu";
  @override
  String bronBewerkt(String bron) =>
      "Lähde: $bron, muokattu";
  @override
  String weerKortVan(String namen) => 'Sää: $namen';
  @override
  String get dmiBron => "Lähde: DMI, CC BY 4.0, muokattu";
  @override
  String get ecmwfBron =>
      'Tämä palvelu perustuu European Centre for Medium-Range Weather Forecastsin (ECMWF) tietoihin ja tuotteisiin. Lähde: www.ecmwf.int, lisenssi CC BY 4.0, SunMomentin muokkaamia. ECMWF ei vastaa tietojen virheistä tai puutteista, niiden saatavuudesta eikä niiden käytöstä aiheutuvista vahingoista.';
  @override
  String get noaaBron => "Lähde: NOAA (HRRR), muokattu";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Valitse merkkisi";
  @override
  String get koppelMerkNietInProef =>
      "Tämä merkki ei ole mukana tässä beetatestissä. Sovellus ei lue sitä. Poista yhteys tästä.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment on poistanut tämän merkin käytöstä etänä toistaiseksi. Sovellus ei nyt lue tätä laitetta. Kun merkki on taas käytössä, lukeminen jatkuu itsestään; sinun ei tarvitse tehdä mitään.";
  @override
  String get koppelNieuwereVersie =>
      "Nämä yhteydet ovat sovelluksen uudemmasta versiosta. Päivitä sovellus, jotta voit muuttaa niitä.";
  @override
  String get koppelModbusWaarschuwing =>
      "Lue tämä, ennen kuin otat Modbusin käyttöön. Modbusissa ei ole salasanaa. Kun se on päällä, mikä tahansa kotiverkkosi laite, myös vieraan laite tai saastunut laite, voi lukea invertterisi ja monissa malleissa myös muuttaa asetuksia. Valitse ”vain luku”, jos laitteessasi on se. Älä avaa reitittimeesi porttia tähän laitteeseen. Jos latausasema tai energianhallinta käyttää jo Modbusia, kysy ensin asentajaltasi. Poista Modbus käytöstä, kun et enää käytä yhteyttä: yhteyden poistaminen SunMomentissa ei tee sitä. Epäiletkö? Jätä se pois päältä; sovellus toimii myös ilman yhteyttä.";
  @override
  String get koppelModbusZelfAan =>
      "Otan sen itse käyttöön";
  @override
  String get koppelModbusUit =>
      "Poista Modbus käytöstä laitteestasi, kun et enää käytä sitä.";
  @override
  String get koppelTesterMededeling =>
      "Testaat beetaversiota. Tätä merkkiä ei ole vielä testattu oikealla laitteella. Sovellus lukee vain mittausarvoja eikä lähetä asetuksia. Jos sinun pitää ottaa jotain käyttöön laitteessasi, lue ensin varoitus kyseisessä vaiheessa ja poista se käytöstä testin jälkeen, jos et halua pitää sitä. Älä koskaan poista salasanaa käytöstä tätä testiä varten. Jos jokin menee vikaan tai epäröit: lopeta ja lähetä meille sähköpostia. Osallistuminen on maksutonta ja vapaaehtoista; voit lopettaa milloin tahansa.";
  @override
  String get koppelVerslagUitleg =>
      "Painike ”Lähetä testiraportti” lähettää Gala Appsille merkin, mallin, laiteohjelmiston, portin ja pyöristetyt mittausarvot. Ei IP-osoitetta eikä sarjanumeroa. Näemme myös nimen ja sähköpostiosoitteen tai numeron, jolla lähetät sen. Käytämme sitä yhteyden parantamiseen ja sen kirjaamiseen, että merkki toimii oikealla laitteella. Poistamme viestisi viimeistään 12 kuukauden kuluttua; raportin säilytämme ilman nimeäsi ja osoitettasi. Lähettäminen on vapaaehtoista; lähettämällä annat suostumuksesi. Peruminen tai poistaminen: lähetä meille sähköpostia.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Millä nimellä merkkisi sitä kutsuu?";
  @override
  String get timerMerkIntro =>
      "Lukemistamme käyttöohjeista. Napauta merkkiäsi.";
  @override
  String timerMerkNaam(String naam) =>
      "Käyttöohjeessa sen nimi on ”$naam”.";
  @override
  String timerMerkKies(String keuze) =>
      "Valitse sovelluksessa: ”$keuze”.";
  @override
  String get timerMerkStapHalf =>
      "Tämä kone säädetään puolen tunnin askelin.";
  @override
  String get timerMerkStapUur =>
      "Tämä kone säädetään tunnin askelin.";
  @override
  String timerMerkMax(String uren) =>
      "Voit asettaa enintään $uren etukäteen.";
  @override
  String timerMerkMin(String uren) =>
      "Lyhin aika on $uren.";
  @override
  String get timerMerkBron =>
      "Tämä on peräisin merkin käyttöohjeesta tai tukisivulta. Toinen malli voi toimia eri tavalla. Katso silloin koneesi käyttöohjeesta.";
  @override
  String get timerHulpMerkNiet =>
      "Eikö merkkiäsi ole listalla? Jokainen merkki käyttää omaa nimeään. Katso koneesi käyttöohjeesta.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Vain kun joku on kotona";
  @override
  String get thuisAlleenUit =>
      "Se saa käydä ajastimella, kun olet poissa.";
  @override
  String get thuisAlleenAan =>
      "Silloin suunnittelemme sen vain, kun joku on kotona. Päivänä, jona olet poissa, se odottaa, kunnes tulet kotiin.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: käynnistä juuri ennen kuin lähdet. Aurinko: ${approxPercent(pct)} (kotiinpaluun jälkeen ${approxPercent(later)}). Vain jos se on tälle laitteelle turvallista.";
  @override
  String zodraThuis(String name) =>
      "$name: käynnistä heti, kun tulet kotiin. Joka tunti myöhemmin aurinkoa on vähemmän.";
  @override
  String get avondMaaktNietUit =>
      "Kun tulet kotiin, aurinko on jo melkein poissa. Silloin ei ole väliä, mihin aikaan käynnistät jotain.";
  @override
  String get eerderWegHint =>
      "Lähdetkö aikaisemmin? Aseta ilmoitus tulemaan aikaisemmin.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: tänään kukaan ei ole kotona päiväsaikaan."
      : "$names: huomenna kukaan ei ole kotona päiväsaikaan.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Huomenna joku on kotona, ja aurinkoa on luvassa."
      : "${const ['Maanantaina', 'Tiistaina', 'Keskiviikkona', 'Torstaina', 'Perjantaina', 'Lauantaina', 'Sunnuntaina'][weekday - 1]} joku on kotona, ja aurinkoa on luvassa.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "Kohdassa ”$tegel” lukee, että ${const ['maanantaisin', 'tiistaisin', 'keskiviikkoisin', 'torstaisin', 'perjantaisin', 'lauantaisin', 'sunnuntaisin'][weekday - 1]} joku on kotona päiväsaikaan.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Oletko kotona viikonloppuna? Merkitse se kohtaan ”$tegel”. Silloin suunnittelemme kuivausrummun myös niille päiville."
      : "Oletko kotona viikonloppuna? Merkitse se kohtaan ”$tegel”. Silloin suunnittelemme niille päiville myös sen, mikä odottaa, että joku on kotona.";
  @override
  String get weekendInstellen => "Aseta viikonloppu";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Pistorasia-akkusi on täynnä noin klo $tijd. Mitä kytket päälle sen jälkeen, toimii aurinkosähköllä, joka muuten menisi verkkoon.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Sovelluksen valitsema: pistorasia-akkusi ${kw == null ? '' : 'latautuu ja purkautuu enintään $kw kW:n teholla ja '}antaa talollesi sähköä, kun sitä tarvitaan. Antaako se aina saman verran? Silloin hetki sen täyttymisen jälkeen on vielä tärkeämpi.";
  @override
  String get accuStekkerGrootteVraag =>
      "Kuinka suuri pistorasia-akkusi on?";
  @override
  String get accuStekkerZonderGrootte =>
      "Ilman kokoa sovellus ei voi kertoa, milloin akku on täynnä. Koko löytyy akun sovelluksesta tai ohjeesta.";
  @override
  String get accuStekkerHint =>
      "Täytä koko, niin sovellus kertoo, milloin akku on täynnä.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Laskettu ilman pistorasia-akkuasi. Siksi tässä ei ole summaa. Täytä sen koko kohdassa $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Pistorasia-akun kanssa säästöksi lasketaan se, minkä verran talosi ottaa verkosta vähemmän kuin jos käyttökerta olisi tavalliseen aikaan (aloitus välillä $van–$tot). Sovellus laskee sen puolen tunnin välein, akku mukana.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Aurinkoisina päivinä oma aurinkosi ja halvat tunnit osuvat yleensä samaan aikaan: keskipäivään. Silloin tämä suunnitelma auttaa myös pörssisähkösopimuksen kanssa.";
  @override
  String voorproefGeld(String money) =>
      "Sinun hinnallasi sen arvo on ${approx(money)} vuodessa.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Sinun hinnallasi sen arvo on vuodesta $year alkaen ${approx(money)} vuodessa.";
  @override
  String get voorproefZonderKosten =>
      "Maksatko myyntimaksuja? Syötä ne, niin sovellus laskee ne mukaan.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'Neljänä päivänä viidestä paneelisi tuottivat enintään ${percent(pct)} enemmän tai vähemmän kuin odotettiin. Tämä näkyy $dagen syöttämästäsi päivästä.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Lataatko sähköautoa kotona vai onko sinulla lämminvesivaraaja? Ne käyttävät paljon sähköä. Sovellus kertoo silloin niillekin halvimmat tunnit.'
      : boiler
      ? 'Lataatko sähköautoa kotona vai onko sinulla lämminvesivaraaja? Ne käyttävät paljon sähköä. Sovellus suunnittelee silloin nekin aurinkosi mukaan.'
      : 'Lataatko sähköautoa kotona? Sovellus kertoo silloin myös, milloin lataus on halvinta.';
  @override
  String get grootTijdschakelaar =>
      'Asetat ajan kerran. Se toimii tulevina viikkoina.';
  @override
  String kanAltijdBij(String group) =>
      'Voit aina muuttaa tätä kohdassa $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Auto: lataus onnistuu klo $from–$to, $amps\u00A0A:n virralla.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Päivääsi ladataan…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Vedä näyttöä alaspäin, niin voit yrittää uudelleen.";
  @override
  String get verouderdOnlineVervolg =>
      "Sinun ei tarvitse tehdä mitään: uusi ennuste tulee itsestään. Siihen asti suunnitelma on epävarmempi.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Asetuksiasi ei voi lukea";
  @override
  String get instellingenOnleesbaarTekst =>
      "Sovellus ei nyt pysty lukemaan asetuksiasi. Yritä uudelleen. Eikö se onnistu? Määritä sovellus sitten uudelleen. Voit myös lähettää meille raportin.";
  @override
  String get opnieuwInstellen =>
      "Määritä uudelleen";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Korsika ei ole vielä mukana. Siellä verkkoon syötetyn sähkön säännöt ovat erilaiset kuin Manner-Ranskassa.';
  @override
  String get tariefBandUitleg =>
      'Sovellus laskee säästösi yllä olevalla halpojen tuntien hinnallasi, ei tällä hinnalla.';
  @override
  String get tariefBandLeeg =>
      'Täytä yllä hintasi halvoille ja kalliille tunneille.';
  @override
  String get tariefUurUitleg =>
      'Mitä maksat keskimäärin kilowattitunnista veroineen ja arvonlisäveroineen. Ei siis vain sitä, mikä tulee pörssihinnan päälle.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Vuoteen $jaar asti sinulla oli vielä nettolaskutus. Mitä teit silloin, lasketaan vain myyntimaksun osalta."
      : "Vuoteen $jaar asti sinulla oli vielä nettolaskutus. Mitä teit silloin, ei lasketa rahaksi.";
  @override
  String get koopPuntAuto => "Auton lataus halpoina tunteina";
  @override
  String get koopPuntKlein => "Milloin aurinkosähkösi riittää lataamiseen ja pieniin laitteisiin";
  @override
  String get proefNietGestartKort => "Ilmainen kokeilu ei ole alkanut";
  @override
  String get proefWachtGoedkeuring =>
      "Ilmainen kokeilu odottaa vielä hyväksyntää. Onko tämä lapsen tili? Silloin vanhemman pitää ensin hyväksyä se omalla laitteellaan. Et maksa siitä mitään.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Pörssihinta on negatiivinen ${isToday ? "tänään" : "huomenna"} klo $van–$tot. Silti jokin muu aika on halvempi, koska siirtomaksut ovat näinä tunteina korkeammat.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Pörssihinta on nyt negatiivinen, klo $tot asti. Silti jokin muu aika on halvempi, koska siirtomaksut ovat näinä tunteina korkeammat.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "Saksassa pörssihinta on negatiivinen ${isToday ? "tänään" : "huomenna"} $uren.";
  @override
  String get deMeestalNl => "Alankomaissa se on silloin yleensä myös negatiivinen.";
  @override
  String get deMeestalBe => "Belgiassa se on silloin yleensä myös negatiivinen.";
  @override
  String get deAdviesDynamisch =>
      "Pörssisähkösopimuksella verkkoon syöttäminen kannattaa silloin välttää. Sammuta tarvittaessa invertteri sen omassa sovelluksessa. Käytä suuria laitteita noina tunteina.";
  @override
  String get deAdviesVast =>
      "Kiinteällä hinnalla tai nettolaskutuksella sinun ei tarvitse tehdä mitään. Käytä vain omaa aurinkosähköäsi.";
  @override
  String deGoedkoopst(String uren) =>
      "Saksan hinnan mukaan kolme halvinta tuntia ovat $uren. Ne ovat yleensä halvimmat myös sinulle.";
  @override
  String get deBron =>
      "Perustuu Saksan pörssihintaan, ei omaan hintaasi. Lähde: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Lähde: Saksan pörssihinta, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "Itävallassa pörssihinta voi silloin myös olla negatiivinen.";
  @override
  String get deKanOokCh =>
      "Sveitsissä pörssihinta voi silloin myös olla negatiivinen.";
  @override
  String get deKanOokCz =>
      "Tšekissä pörssihinta voi silloin myös olla negatiivinen.";
  @override
  String get de51Nieuw =>
      "Uudemmat järjestelmät eivät ehkä saa näinä tunteina korvausta verkkoon syötetystä sähköstä. Käytä tai varastoi silloin oma aurinkosähkösi.";
  @override
  String get de51Mogelijk =>
      "Onko järjestelmäsi otettu käyttöön 25.2.2025 tai myöhemmin? Silloin et ehkä saa näinä tunteina korvausta verkkoon syötetystä sähköstä. Käytä tai varastoi silloin oma aurinkosähkösi.";
  @override
  String get deNieuwVraag =>
      "Järjestelmä käytössä 25.2.2025 tai myöhemmin";
  @override
  String get deNieuwUitleg =>
      "Silloin et ehkä saa korvausta verkkoon syötetystä sähköstä tunteina, jolloin pörssihinta on negatiivinen.";
  @override
  String de60Voorstel(String watt) =>
      "Ehdotus: 60\u00A0% tehosta, $watt. Uudet järjestelmät ilman älymittaria eivät usein saa syöttää enempää. Muuta sitä, jos sinulla on toisin.";
  @override
  String get deVanaf2027Vraag =>
      "Järjestelmä käytössä 1.1.2027 tai myöhemmin";
  @override
  String get deVanaf2027Uitleg =>
      "Silloin verkkoon saa usein syöttää enintään 50\u00A0% tehosta eikä 60\u00A0%.";
  @override
  String de50Voorstel(String watt) =>
      "Ehdotus: 50\u00A0% tehosta, $watt. Vuonna 2027 tai myöhemmin käyttöön otetut järjestelmät eivät usein saa syöttää enempää, ennen kuin älymittari ja ohjausyksikkö on asennettu. Muuta sitä, jos sinulla on toisin.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Ehdotus: 50\u00A0% tehosta, $watt. Vuonna 2027 tai myöhemmin käyttöön otetut vähintään 20\u00A0kWp:n järjestelmät eivät usein saa syöttää enempää edes älymittarin kanssa. Muuta sitä, jos sinulla on toisin.";
  @override
  String get netUrenTitel =>
      "Edulliset verkkotunnit (§ 14a, moduuli 3)";
  @override
  String get netUrenUitleg =>
      "Onko sinulla verkkoyhtiöltäsi ajan mukaan vaihteleva siirtomaksu lämpöpumpulle, latausasemalle tai kotiakulle? Valitse verkkoyhtiösi. Jos sitä ei ole luettelossa, syötä edulliset tunnit sen hinnastosta.";
  @override
  String get netUrenOpRekening =>
      'Sähkölaskussasi se on kohdassa ”Netzbetreiber”. Se voi olla eri yhtiö kuin sähkönmyyjäsi.';
  @override
  String get netUrenZoek =>
      'Hae nimellä tai paikalla';
  @override
  String get netUrenOmgeving =>
      'Alueellasi';
  @override
  String get netUrenAlle =>
      'Kaikki verkkoyhtiöt';
  @override
  String netUrenVanafDag(String datum) =>
      "Siirtomaksusi riippuu kellonajasta $datum alkaen. Silloin sovellus suunnittelee halvemmille tunneille.";
  @override
  String get netUrenZelf =>
      'Sovelluksessa ei ole tämän yhtiön tunteja. Syötä ne itse hinnastosta.';
  @override
  String get netUrenToevoegen =>
      "Lisää tunnit";
  @override
  String get netUrenGeen =>
      "Ei täytetty";
  @override
  String get deAdviesEigenApp =>
      "Katso oma hintasovelluksesi; jos hinta on siellä negatiivinen, verkkoon syöttäminen kannattaa välttää.";
  @override
  String get gbMeterOpGmt => 'Mittarini pysyy GMT-ajassa koko vuoden';
  @override
  String get gbWintertijdUren =>
      "Jotkin mittarit pysyvät talviajassa (GMT) koko vuoden. Silloin halvat tuntisi alkavat kesällä kellossa tuntia myöhemmin. Tarkista asia laskustasi tai kysy myyjältä.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Akkusi latautuu hitaammin kuin aurinkosähköä tulee. Noin klo $tijd alkaen osa aurinkosähköstäsi menee jo verkkoon: hyvä hetki laitteillesi.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Lämmin vesi: näinä viikkoina aurinkoa on liian vähän. Anna lämpöpumpun noudattaa omaa ohjelmaansa.";
  @override
  String get warmtepompBoilerVoet =>
      "Onko lämpöpumpussasi ohjelma, joka välillä lämmittää veden tavallista kuumemmaksi (legionellaa eli bakteeria vastaan)? Pidä se päällä.";
  @override
  String get boilerBalkonDal =>
      "Lämminvesivaraaja: parvekepaneelisi on liian pieni lämminvesivaraajalle. Anna sen lämmittää halvoilla tunneillasi.";
  @override
  String get boilerBalkonEenPrijs =>
      "Lämminvesivaraaja: parvekepaneelisi on liian pieni lämminvesivaraajalle. Kellonaika ei vaikuta laskuusi.";
  @override
  String get boilerBalkonNacht =>
      "Lämminvesivaraaja: parvekepaneelisi on liian pieni lämminvesivaraajalle. Anna sen lämmittää yöllä.";
  @override
  String get uurEenheid => 'h';
  @override
  String get ogMeldingSchatting =>
      "Tämä on arvio: sovellus ei tiedä, kuinka täynnä akkusi on. Katso, kuinka täynnä se on, ja merkitse se sovellukseen ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Ylimääräistä tänään: ${approxKwh(kwh)} suurille laitteille.'
      : 'Ylimääräistä huomenna: ${approxKwh(kwh)} suurille laitteille.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Jos se ei voi odottaa: pidä silmällä akkua.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Huomenna kellonajalla ei ole väliä';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Akkusi saa huomenna tuskin lainkaan aurinkoa.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Lukeeko sopimuksessasi ”pörssisähkö” tai ”dynaaminen” tai näyttääkö sähkönmyyjäsi sovellus hinnan tunneittain tai vartin välein? Valitse silloin ”$contractUur”.";
  @override
  String get contractUurWel =>
      "Sovellus hakee joka päivä alueesi tuntihinnat ja kertoo, milloin laitteesi toimivat edullisimmin.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Puhelimesi kello on väärässä. Aseta aika automaattiseksi puhelimen asetuksissa, niin sovelluksen ajat ovat oikein.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Iltailmoitus jäi viime päivinä tulematta ${_plural(n, one: 'kerran', other: '$n kertaa')}. Usein puhelin pysäyttää sovelluksen säästääkseen akkua.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Toimii, kun ilmoitukset ovat päällä ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (koneen kelloa ei vielä siirretty? Silloin $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Selitys: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Tämä luku koskee aiempaa asuinpaikkaasi, eikä sitä lasketa tässä mukaan. Kun tiedät, paljonko paneelisi tuottivat täällä vuodessa, syötä se.";
  @override
  String get wegVervangVraag =>
      "Olet jo suunnitellut tämän matkan. Haluatko korvata sen uudella?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Suunnitelmaasi ei voitu tehdä juuri nyt. Syy ei ole internetyhteydessä. Yritä uudelleen.";
  @override
  String get autoNietMorgen =>
      "Auto: huomenna ei ole tarpeeksi aurinkoa lataamiseen. Lataa, kun sinulle sopii.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Akkusi: huomenna illalla ${approxKwh(kwh)}${ochtend ? ', riittää aamuun' : tot == null ? '' : ', riittää noin klo $tot asti'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: huomenna illalla akusta, klo $tijd alkaen";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Huomenna edullisempi hintasi on voimassa koko päivän. Kellonajalla ei ole väliä.';
  @override
  String get frSeizoenUren =>
      'Ranskassa halvat tuntisi voivat olla kesällä ja talvella erilaiset. Tarkista ne laskustasi, kun kausi vaihtuu (1. huhtikuuta ja 1. marraskuuta).';
  @override
  String get landVraagPerioden =>
      'Näkyykö laskussasi eri kWh-hinta jaksoille P1, P2 ja P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'tänään $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Aikasähkö";
  @override
  String get tariefTijdvakken => "Kellonajan mukainen hinta";
  @override
  String get tariefNachtLaag => "Erittäin edullinen yöhinta";
  @override
  String get tariefMiddag => "Edulliset keskipäivän tunnit";
  @override
  String get tariefNetUren => "Siirtomaksu kellonajan mukaan";
  @override
  String get salderenNaam => "nettolaskutus";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Lunasta koodi';
  @override
  String get huisTeGroot =>
      'Jaettavaa on liikaa. Kotiväkesi ei näe tämän puhelimen uusia käyttökertoja nyt. Yritä myöhemmin uudelleen.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "Klo $tijd ilmoitit varaustason: noin $kwh\u00A0kWh. Siitä eteenpäin sovellus laskee sillä.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "Klo $tijd yhdistetty akkusi näytti noin $kwh\u00A0kWh. Siitä eteenpäin sovellus laskee sillä.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Paras hetki laitteillesi: omalla aurinkosähköllä tai halpoina tunteina."
          : zon
              ? "Paras hetki laitteillesi: omalla aurinkosähköllä."
              : "Paras hetki laitteillesi: halpoina tunteina.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag pyykinpesu voi saada ${approxKwh(kwhDag)} omaa aurinkoa, ${isToday ? 'tänään' : 'huomenna'} ${approxKwh(kwhNu)}. ${isToday ? 'Tänään' : 'Huomenna'} laitteillesi ei ole hyvää aurinkoista hetkeä, mutta sinä päivänä luultavasti on.";
  @override
  String get regelNaVensterZon =>
      "Se ei enää mahdu päivän aurinkoisimpaan osaan. Sen jälkeen aurinko kattaa vielä suuren osan ohjelmasta; kuinka paljon, näkyy yllä.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Milloin käynnistää?";
  @override
  String get inAgendaBestand =>
      "Jaa kalenteritiedostona";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Vertailu on hieman oman sopimuksesi eduksi: sovellus sijoitti nämä käytöt juuri sopimuksen halpoihin tunteihin.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Ajat ovat kodin kellonaikoja.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Käyttöehdot tai tietosuojaseloste ovat muuttuneet. Ne löytyvät kohdasta $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Jaa halvat tuntisi (esim. tulostettavaksi)";
  @override
  String get koelkastTitel =>
      "Halvat tunnit seuraaville 7 päivälle";
  @override
  String get koelkastVoet =>
      "Sähkösopimuksesi kiinteät tunnit. SunMomentista.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Tämän päivän tuntihinnat puuttuvat. Tarkista internetyhteys ja yritä uudelleen.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Valitse ensin maasi.";
  @override
  String get adStekkerTelt =>
      "Myös pistorasiapaneelit lasketaan.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Paikkasi säätä varten. Ei osoitetta, ei GPS:ää: lähellä oleva paikkakunta riittää.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Käynnistätkö laitteen? Napauta silloin ”$timer” tai ”$aan”. Silloin se lasketaan tähän.';
  @override
  String get dagenWeerLanger =>
      'Päivät pitenevät jo taas.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Tämä luku koskee aiempia paneelejasi, eikä sitä nyt lasketa mukaan. Kun tiedät, paljonko nykyiset paneelisi tuottavat vuodessa, syötä se.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Myös aiemmat käyttökerrat lasketaan nykyisillä hinnoillasi. Jos hintasi muuttuvat, tämä summa muuttuu mukana.";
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
      'Odota koneiden kanssa ${isTomorrow ? 'huomiseen' : _weekdagIn(weekday)}: '
      'silloin enemmän aurinkoa, noin klo $venster '
      '(${onzeker ? 'vielä epävarma' : 'arvio'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Selvästi aurinkoisempaa ei luultavasti tule '
      '${isToday ? 'lähipäivinä' : 'huomisen jälkeen'}. Jos se ei voi '
      'odottaa, ${isToday ? 'tänään' : 'huomenna'} noin klo $venster on paras '
      'mahdollisuutesi (osin omaa aurinkosähköä).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Odota ${_weekdagIn(weekday)}${onzeker ? ' (vielä epävarma)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Paras päivä laitteillesi: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Tallennus ei onnistunut. Onko puhelimesi muisti täynnä? Vapauta tilaa ja yritä uudelleen.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'klo $van alkaen klo $tot asti';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Kiitos. Ennuste pysyy ennallaan.";
  @override
  String get terugbetaaldBewaard => "Asetuksesi ja lokisi säilyvät.";
  @override
  String allesWissenBewaar(String knop) =>
      "Tätä ei voi perua. Haluatko säilyttää tietosi? Napauta silloin ensin ”$knop”.";
  @override
  String allesWissenHuizen(String namen) =>
      "Myös muut talosi poistetaan: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Puhelin lähtee myös kotiväestäsi. Muut pitävät omat tietonsa.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Haluatko saada ilmoituksia jatkossakin? Napauta tätä tai avaa sovellus. Muuten ilmoitukset loppuvat itsestään.";
  @override
  String get laatsteVoorStilLente =>
      "Sen jälkeen saat enintään yhden ilmoituksen, kun aurinko palaa keväällä.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Akkusi ovat ${percent(a)} ja ${percent(b)} täynnä.";
  @override
  String get kanaalLopend =>
      "Käynnissä olevat ohjelmat";
  @override
  String get kanaalLopendUitleg =>
      "Milloin laite on valmis, kun se on käynnissä";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam valmis noin klo $tijd";
  @override
  String get snelWanneerKort =>
      "Milloin?";
  @override
  String get snelWanneerLang =>
      "Pesukone: milloin?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Asetukset → Akku → Sovellusten käynnistys → SunMoment → poista ”Hallitse automaattisesti” käytöstä ja ota kaikki kytkimet käyttöön.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Asetukset → Sovellukset → SunMoment → Sovelluksen akun käyttö → valitse ”Rajoittamaton”.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Asetukset → Akku → Virransäästöasetukset → Sovellusten akunhallinta → SunMoment → ota ”Salli taustatoiminta” käyttöön.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Paina pitkään SunMomentin kuvaketta → Sovelluksen tiedot → Akku → Akun optimointi → valitse ”Ei optimoitu”.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Mitä voit tehdä";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Vertaa hintaasi tarjoukseen, jossa on halpoja tunteja. Omilla luvuillasi.";
  @override
  String get eenPrijsTipsUitleg =>
      "Näin kulutat vähemmän sähköä. Jokaisella vinkillä on lähde.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Vain laskelma: asetuksesi pysyvät ennallaan.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Sovellus ei pysty lukemaan tätä tiedostoa. Valitse SunMomentin tekemä tiedosto (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Sunnuntai: viikon paras pyykkipäivä";
  @override
  String get weekKeuzeUitleg =>
      "Yksi ilmoitus sunnuntai-iltana, vain kun jokin päivä on selvästi aurinkoisempi.";
  @override
  String get kanaalOverzicht =>
      "Yhteenvedot";
  @override
  String get kanaalOverzichtUitleg =>
      "Sunnuntai-iltana viikon paras pyykkipäivä. Kuun 1. päivänä edellinen kuukautesi omalla aurinkosähköllä.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Eilen: odotettu $verwacht, todellinen $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Eilen sovellus odotti $verwacht. Sovellus ei tiedä, paljonko paneelisi todella tuottivat.";
  @override
  String get recordSindsBegin =>
      "Ennusteen mukaan aurinkoisin päivä sen jälkeen, kun aloitit sovelluksen käytön.";
  @override
  String recordSinds(String datum) =>
      "Ennusteen mukaan aurinkoisin päivä $datum lähtien.";
  @override
  String get prijsMeldingSchakelaar =>
      "Ilmoitus, kun hinta on matala";
  @override
  String get prijsMeldingUitleg =>
      "Enintään yksi päivässä, vain päiväsaikaan.";
  @override
  String get prijsMeldingNegatief =>
      "Pörssihinta alle 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Hintasi alle $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Anna oma hintasi per kWh, niin voit valita myös oman rajan.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Pörssihinta alle 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Mitä silloin maksat, riippuu sopimuksestasi.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Matala hinta: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Hintasi on silloin alle $grens/kWh verot ja marginaalit mukaan lukien.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Puhelimesi ei juuri nyt voinut tallentaa mittarisi avainta. Yritä hetken päästä uudelleen.";
  @override
  String get nietBewaard =>
      "Puhelimesi ei voinut tallentaa tätä juuri nyt. Yritä hetken päästä uudelleen.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Akkusi saa tänään tuskin lainkaan aurinkoa.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Onnistui: paneelisi tuottavat nyt $kw\u00A0kW.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Tarkistus: pitävätkö sovelluksen säännöt yhä paikkansa? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Tarkistus: mitkä yhdistettävät merkit ovat tilapäisesti pois käytöstä? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Asuinpaikkasi säännöt";
  @override
  String get regelsUitleg =>
      "Nämä säännöt koskevat paikkakuntaasi. Jokaisen säännön kohdalla näet lähteen ja milloin tarkistimme sen.";
  @override
  String get regelsGeen =>
      "Sovelluksella ei ole omia sääntöjä paikkakunnallesi. Se laskee sillä, mitä itse täytät.";
  @override
  String get regelsVerouderd =>
      "Joitakin paikkakuntasi sääntöjä ei ole tarkistettu pitkään aikaan. Ne palaavat sovelluksen päivityksen jälkeen.";
  @override
  String get regelBesparing =>
      "Paljonko 1\u00A0kWh omaa aurinkosähköä säästää";
  @override
  String get regelRegeling =>
      "Verkkoon syötön järjestely";
  @override
  String get regelOudeRegeling =>
      "Vanha verkkoon syötön järjestely";
  @override
  String get regelPiek =>
      "Tehomaksu suurimmasta kulutustehostasi";
  @override
  String get regelSpitsuren =>
      "Verkon huipputunnit";
  @override
  String get regelStekker =>
      "Pistorasiaan kytkettävät aurinkopaneelit";
  @override
  String get regelFeestdagen =>
      "Pyhäpäivät halvemmalla hinnalla";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Tämän vuoden luetteloa ei ole vielä julkaistu. Siihen asti sovellus laskee pyhäpäivän tavalliseksi arkipäiväksi.";
  @override
  String regelTarief(String naam) =>
      "Tariffi $naam";
  @override
  String regelNagekeken(String datum) =>
      "Tarkistettu $datum";
  @override
  String get regelStatusGeldt =>
      'Voimassa nyt';
  @override
  String get regelStatusBesloten =>
      'Päätetty, ei vielä voimassa';
  @override
  String regelVanaf(String datum) =>
      "Voimassa $datum alkaen";
  @override
  String get regelKloptNiet =>
      "Eikö tämä pidä paikkaansa?";
  @override
  String regelFeedback(String id) =>
      "Sääntö $id ei pidä paikkaansa.\nMikä on toisin?\nTiedätkö virallisen lähteen? Laita linkki tähän:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Mittarisi mukaan ehdotettuina tunteina: $kwh omaa aurinkosähköä.";
  @override
  String get gemetenAlleenOpen =>
      "Mitattu vain, kun Tänään-näkymä oli auki. Yllä oleva arvio laskee kaikki tunnit.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Viikon ajan vähän aurinkoa. Kun aurinkoinen päivä tulee, näet sen täällä.";
  @override
  String stekkerMinderDan(int watts) =>
      "Täällä sarjasi saa tuottaa yhteensä alle $watts wattia.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Puhelin ei juuri nyt voinut lukea mittarisi avainta. Yritä hetken päästä uudelleen: yhteys pysyy ennallaan.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Täällä paneeleja ei saa kytkeä pistorasiaan pistotulpalla. Vain valtuutettu sähköasentaja saa kytkeä ne kiinteästi.";
  @override
  String get stekkerRegelsOnbekend =>
      "Emme tunne parvekepaneelien sääntöjä maassasi. Sallittu teho ja se, saatko kytkeä paneelit itse pistorasiaan, vaihtelevat maittain. Tarkista paikalliset säännöt ennen kytkemistä.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Onko Shellyssäsi salasana? Silloin sovellus ei voi lukea sitä nyt. Pidä salasana käytössä.";
  @override
  String get koppelStapHuawei =>
      "Pyydä asentajaasi ottamaan Modbus TCP käyttöön Huawei-donglessa tai invertterissä. Sovellus vain lukee.";
  @override
  String get koppelStapSungrow =>
      "Pyydä asentajaasi ottamaan Modbus TCP käyttöön Sungrow WiNet-S:ssä, tai käytä invertterin LAN-porttia. Kirjoita tähän IP-osoite.";
  @override
  String get koppelStapOpenDtu =>
      "Pidä lukeminen ilman salasanaa päällä OpenDTU:n suojausasetuksissa.";
  @override
  String get koppelStapApsystems =>
      "Ota paikallinen tila käyttöön AP EasyPower -sovelluksessa. Sovellus lukee portin 8050 kautta.";
  @override
  String get koppelStapMarstek =>
      "Ota Open API käyttöön Marstek-sovelluksessa. Jos se ei onnistu, kysy Marstekin tuesta. Kirjoita tähän akun IP-osoite.";
  @override
  String get koppelStapHomey =>
      "Ota paikallinen API käyttöön Energy Donglen asetuksissa Homey-sovelluksessa. Siellä näkyy myös IP-osoite. Sovellus lukee vain salaamatonta mittaria, kuten Alankomaissa ja Belgiassa.";
  @override
  String get koppelStapSparky =>
      "Paikallinen API on käytössä laiteohjelmistosta 95 alkaen (Flint: 105). Voit tarkistaa sen Chargee-sovelluksesta: Profile → My House → Local API. Sovellus lukee vain salaamatonta mittaria, kuten Alankomaissa ja Belgiassa.";
  @override
  String get koppelStapSmartGateways =>
      "Yhdistä yhdyskäytävä wifiisi Smart Gatewaysin ohjeen mukaan. Kirjoita tähän yhdyskäytävän IP-osoite; löydät sen reitittimestäsi. Sovellus lukee porttia 82.";
  @override
  String get koppelStapEcoTracker =>
      "Kirjoita tähän EcoTrackerisi IP-osoite; löydät sen reitittimestäsi. Eikö yhteyttä synny? Tarkista everHome-sovelluksesta, että Lokaler HTTP-Server on päällä.";
  @override
  String get aqKoppelStapAdres =>
      "Kirjoita tähän laitteen IP-osoite; löydät sen reitittimestäsi. Sovellus vain lukee.";
  @override
  String get aqKoppelStapGoEController =>
      "Kytke go-e-sovelluksessa Controllerin paikallinen HTTP API v2 päälle. Kirjoita tähän Controllerin IP-osoite. Sovellus lukee vain sähköverkon ja paneelit.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Kirjoita SmartEVSE-laitteesi IP-osoite. Sovellus lukee mittarin, jonka nimi valikossa on EV METER; jos se on Disabled, tehoa ei voi lukea.";
  @override
  String aqKoppelMenu(String pad) =>
      "Valmistajan valikossa: $pad. Toisella kielellä nimi voi olla eri.";
  @override
  String get koppelStapEvcc =>
      "Kirjoita tähän sen laitteen IP-osoite, jossa evcc toimii; löydät sen reitittimestäsi. Sovellus lukee evcc:stä kotiakkusi, paneelisi ja sen, mitä latausasemasi nyt lataa, portti 7070. Se ei ohjaa mitään. Jos evcc:ssä on verkkomittari, sovellus lukee myös sen mittaukset.";
  @override
  String get koppelStapIammeter =>
      "Yhdistä IAMMETER wifiisi. Kirjoita tähän sen IP-osoite; löydät sen reitittimestäsi. Sovellus lukee vain tehon, ilman IAMMETERin pilveä.";
  @override
  String get koppelStapIotawatt =>
      "Nimeä IoTaWattissa liittymäsi sarja nimellä Grid ja paneeliesi sarja nimellä Solar. Kytke Gridille päälle ”Allow negative values”, jotta sovellus näkee, milloin syötät sähköä verkkoon. Onko IoTaWattissasi salasana? Silloin sovellus ei voi lukea sitä vielä. Pidä salasana.";
  @override
  String get koppelStapEchonet =>
      "Kirjoita tähän HEMS-ohjaimesi, kotiakkusi tai invertterisi IP-osoite; löydät sen reitittimestäsi. Sovellus kysyy ECHONET Liten kautta, mitä paneelisi, kotiakkusi ja mittarisi tekevät nyt. Se ei ohjaa mitään.";
  @override
  String get koppelStapAmsReader =>
      "Anna AMS reader -laitteellesi kiinteä osoite reitittimessäsi ja kirjoita se IP-osoite tähän. Sovellus lukee tehon suoraan laitteesta, ilman pilveä. Laitteen salasana voi jäädä päälle.";
  @override
  String get koppelShellyKanalen =>
      "Laske kaikki kanavat yhteen";
  @override
  String get koppelShellyKanalenHulp =>
      "Shellyssäsi on useita kanavia. Mittaavatko ne yhdessä koko talon? Laita tämä päälle. Mittaako jokin kanava vain paneeleita tai yhtä laitetta? Jätä tämä pois päältä.";
  @override
  String get koppelTekenOm =>
      "Vaihda plus ja miinus";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Osto kuuluu Apple-tiliisi. Jos kotiväkeesi kuuluvalla on oma tili, hän ostaa sovelluksen itse.";
  @override
  String get koopAccountGoogle =>
      "Osto kuuluu Google-tiliisi. Jos kotiväkeesi kuuluvalla on oma tili, hän ostaa sovelluksen itse.";
  @override
  String get geldTerugIos =>
      "Etkö ole tyytyväinen? Voit pyytää rahasi takaisin Applelta: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Kokeilu ei ole vielä alkanut · avaa SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Yhdistä mittari tai invertteri (beeta)';
  @override
  String get koppelProefUitleg =>
      'Uutta: sovellus vain lukee, omassa wifissäsi. Testiraportti auttaa meitä.';
  @override
  String get koppelStuurVerslag =>
      'Lähetä testiraportti';
  @override
  String get koppelVerslagVraag =>
      'Onnistui. Haluatko auttaa meitä? Lähetä lyhyt testiraportti. Siinä ei ole osoitetta eikä sarjanumeroa.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (arvio)';
  @override
  String get heleDagUren => 'koko päivä';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Sähkösi on halvempaa kiinteinä aikoina. Ilman sovellusta laite käy usein juuri niinä halpoina tunteina. Siksi tässä ei ole summaa. Syötä kohdassa $instellingen → $stroomEnPrijs tuntiesi hinnat kilowattitunnilta, niin sovellus laskee summan.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Paneelit lumen alla";
  @override
  String get sneeuwUitleg =>
      "Tänään sovellus ei laske auringon varaan. Sovellus jättää tämän päivän pois, kun se oppii, paljonko paneelisi tuottavat.";
  @override
  String get sneeuwGezet =>
      "Paneelit lumen alla: tänään sovellus ei laske auringon varaan.";
  @override
  String get buurDelen => "Kerro naapurille, jolla on paneelit";
  @override
  String get buurTekst =>
      "SunMoment kertoo, milloin pesukone ja astianpesukone kannattaa käyttää omalla aurinkosähköllä.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Nyt $kw\u00A0kW ylimääräistä.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Viime viikolla: ${_plural(n, one: 'kerran', other: '$n kertaa')} omalla aurinkosähköllä.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Mittari";
  @override
  String get koppelGroepOmvormer =>
      "Invertteri";
  @override
  String get koppelGroepBatterij =>
      "Akku";
  @override
  String get koppelBatterijViaOmvormer =>
      "Onko akkusi kytketty invertteriin (esimerkiksi BYD)? Yhdistä silloin invertteri. Se näyttää myös akun.";
  @override
  String get koppelIpNakijken =>
      "Tarkista myös, että IP-osoite on oikein. Löydät sen reitittimestä tai laitteen sovelluksesta.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Ei vastaa, vaikka toinen laitteesi vastaa. Onko se päällä, vai antoiko reititin sille toisen IP-osoitteen?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Huom.: laitteen oman kellon mukaan tämä mittaus on kellonajalta $tijd. Saako laite yhä tietoja, ja onko sen kello oikeassa?";
  @override
  String get koppelPoortDicht =>
      "Laite on paikalla, mutta se ei päästä sovellusta sisään. Yhteys on luultavasti vielä pois päältä.";
  @override
  String get koppelNacht =>
      "Nyt on pimeää. Jotkin invertterit nukkuvat silloin eivätkä vastaa. Yritä uudelleen päivällä.";
  @override
  String get koppelStapHomeWizardV2 =>
      "P1-mittarille, jossa on uusi API (v2). Napauta Testaa. Paina sitten P1-mittarin painiketta, kun sovellus pyytää.";
  @override
  String get koppelDrukKnop =>
      "Paina nyt lyhyesti P1-mittarisi painiketta. Sovellus odottaa.";
  @override
  String get koppelKnopTeLaat =>
      "Painiketta ei painettu ajoissa. Napauta Testaa uudelleen.";
  @override
  String get koppelCertFout =>
      "Tämä laite ei pysty todistamaan olevansa aito HomeWizard-mittari. Sovellus ei keskustele sen kanssa.";
  @override
  String get koppelSleutelWeg =>
      "Sovellus ei enää saa lukea mittariasi. Napauta Testaa ja paina painiketta uudelleen.";
  @override
  String get koppelStapKostal =>
      "Pyydä asentajaasi ottamaan Modbus/SunSpec (TCP) käyttöön KOSTAL-invertterissäsi. Kirjoita tähän IP-osoite.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Lisää ostosta";
  @override
  String get liveMinderZon =>
      "Paneelisi tuottavat nyt vähemmän kuin odotettiin.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Invertterisi ilmoittaa viasta. Katso sen omasta sovelluksesta tai soita asentajallesi.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Mitä kotiakku tekisi?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "$size\u00A0kWh:n akulla: noin ${oneOrRange(low, high)}\u00A0kWh päivässä akusta kotiisi seuraavina $n päivänä.";
  @override
  String get batterijCheckGeen =>
      "Seuraavina päivinä aurinkoa jää liian vähän yli akun lataamiseen.";
  @override
  String get batterijCheckUitleg =>
      "Arvio sääennusteesta ja kulutuksesta, jolla sovellus laskee (90\u00a0% käytettävissä, 89\u00a0% hyötysuhde). Ei ostosuositus, eikä mitään takaisinmaksuajasta.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Kilometreistä";
  @override
  String get autoKmVeld =>
      "Kilometrit kahden latauksen välillä";
  @override
  String get autoVerbruikVeld =>
      "Autosi kulutus (kWh / 100\u00A0km, näkyy auton näytöllä)";
  @override
  String get autoTweeAutos =>
      "Kaksi autoa samalla latausasemalla? Laske yhteen, mitä ne lataavat.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Tältä päivä näyttää (esimerkki)";
  @override
  String get voorbeeldLabel =>
      "Esimerkki, ei sinun kotisi";
  @override
  String voorbeeldDag(String from, String to) =>
      "Aurinkoinen päivä. Paras aika laitteillesi on $from–$to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: käynnistä klo $at";
  @override
  String get voorbeeldUitleg =>
      "Tältä Tänään-näkymä näyttää. Asetusten jälkeen sovellus laskee sinun paikkakunnallasi, paneeleillasi ja laitteillasi. Summat näet vasta omilla tiedoillasi.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Älypistoke (Shelly)";
  @override
  String get stekkerUitleg =>
      "Käynnistä laite Shelly-pistokkeella omassa wifissäsi. Vain kun painat painiketta, ei koskaan itsestään. Ei kuivausrummulle. Anna laitteen käydä vain, kun se on turvallista. Toimii vain laitteella, joka jatkaa valittua ohjelmaa itsestään sähkökatkon jälkeen. Kokeile sitä ensin.";
  @override
  String stekkerAdres(String name) =>
      "Pistokkeen osoite: $name";
  @override
  String get stekkerKnop =>
      "Päälle pistokkeesta";
  @override
  String get stekkerFout =>
      "Pistoke ei vastannut. Käynnistä laite itse.";
  @override
  String get stekkerWachtwoord =>
      "Pistokkeen salasana (vain jos olet asettanut sellaisen)";
  @override
  String get stekkerFoutWachtwoord =>
      "Pistoke pyytää salasanaa, tai salasana on väärä. Käynnistä laite itse.";
  @override
  String get stekkerFoutGeweigerd =>
      "Pistoke ei kytkeydy päälle: se on suojannut itsensä (liian suuri teho, liian kuuma tai jännitevika). Laite ei ole päällä.";
  @override
  String stekkerTimer(int minutes) =>
      "Pistoke on päällä, mutta pistokkeen ajastin katkaisee virran itsestään $minutes min kuluttua. Jos ohjelmasi kestää kauemmin, poista ajastin käytöstä Shellyn sovelluksessa.";
  @override
  String get stekkerFoutHttps =>
      "Tämä pistoke viestii vain suojatusti (HTTPS, kuten uudet Shellyt). Sovellus ei osaa sitä vielä iPhonessa ja iPadissa. Käynnistä laite itse.";
  @override
  String get stekkerFoutAnder =>
      "Tässä osoitteessa vastaa eri laite kuin aiemmin. Mitään ei kytketty päälle. Jos se on uusi pistokkeesi, anna osoite uudelleen.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Muu SunSpec-invertteri";
  @override
  String get koppelStapSma =>
      "Pyydä asentajaasi ottamaan Modbus käyttöön SMA-invertterissäsi. Sen jälkeen sovellus lukee ilman salasanaa. Kirjoita tähän IP-osoite.";
  @override
  String get koppelStapSolarEdge =>
      "Pyydä asentajaasi ottamaan Modbus TCP käyttöön SolarEdge-invertterissäsi; se toimii vain verkkokaapelilla. Vain yksi laite voi olla yhteydessä kerrallaan. Sovellus kokeilee itse portteja 1502 ja 502.";
  @override
  String get koppelStapSunSpec =>
      "Pyydä asentajaa ottamaan Modbus TCP (SunSpec) käyttöön. Kerro, että sovellus vain lukee.";
  @override
  String get koppelStapVictron =>
      "Victron GX -laitteen näytöllä: Settings → Integrations → Modbus TCP Server → päälle. Valitse ”vain luku”, jos voit valita sen.";
  @override
  String get koppelStapZendure =>
      "Lisää Zendure-sovelluksessa HEMS ja sulje se sitten. Näin paikallinen API tulee käyttöön.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Onnistui: akkusi on nyt ${percent(pct)} täynnä.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Akkusi on täynnä noin klo $tijd; käynnistä laitteet sen jälkeen.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Yhdistä mittari tai invertteri";
  @override
  String get koppelIntro =>
      "Onko wifissäsi älymittari tai invertteri? Silloin sovellus näyttää, mitä tuotat juuri nyt. Vain luku, vain kotona.";
  @override
  String get koppelZoeken =>
      "Haetaan mittareita, jotka ilmoittautuvat wifissä…";
  @override
  String get koppelZoekOpnieuw =>
      "Hae uudelleen";
  @override
  String get koppelNietsGevonden =>
      "Yksikään mittari ei ilmoittautunut wifissä. Useimmat merkit eivät tee niin: valitse merkkisi alta.";
  @override
  String get koppelKiesMerk =>
      "Tai valitse merkkisi";
  @override
  String get koppelIpAdres =>
      "IP-osoite";
  @override
  String get koppelIpHulp =>
      "Löydät sen reitittimen sovelluksesta tai laitteen pieneltä näytöltä. Se näyttää tältä: 192.168.1.23.";
  @override
  String get koppelTest =>
      "Testaa";
  @override
  String get koppelBewaar =>
      "Tallenna";
  @override
  String get koppelOntkoppel =>
      "Poista yhteys";
  @override
  String koppelLaatstGezien(String tijd) =>
      "nähty viimeksi $tijd";
  @override
  String get koppelNogNietGezien =>
      "ei vielä nähty";
  @override
  String koppelGeluktTerug(String kw) =>
      "Onnistui: mittarisi mukaan syötät nyt $kw\u00A0kW verkkoon.";
  @override
  String get koppelStapHomeAssistant =>
      "Luo Home Assistantissa kohdassa profiili → Suojaus pitkäikäinen token ja liitä se alle. Kirjoita Home Assistantisi IP-osoite (portti 8123). Sovellus lukee sähköverkon, paneelit ja akun niin kuin Energia-näkymäsi ne tuntee. Tee sitä varten mieluiten erillinen käyttäjä ilman ylläpitäjän oikeuksia.";
  @override
  String get koppelStapYouless =>
      "Kirjoita YouLessin IP-osoite; löydät sen reitittimestäsi. Sovellus lukee tehon suoraan YouLessista, ilman pilveä. Onko siinä salasana? Silloin sovellus ei voi lukea sitä, koska se ei kirjaudu sisään. Pidä salasana käytössä.";
  @override
  String get koppelStapEsphome =>
      "Kirjoita SlimmeLezerin tai muun ESPHome-P1-lukijan IP-osoite. ESPHomen verkkopalvelimen on oltava päällä; SlimmeLezerissä se on oletuksena päällä. Sovellus lukee vain tehon.";
  @override
  String get koppelStapPowerfox =>
      "Kirjoita poweroptin IP-osoite ja alle laitetunnus tarrasta. Paikallinen yhteys toimii vain maksullisen powerfox PRO -palvelun ja laiteohjelmiston v2.02.07 tai uudemman kanssa.";
  @override
  String get koppelStapWattwaechter =>
      "Kirjoita WattWächterin IP-osoite. Otitko API-suojauksen käyttöön? Liitä silloin alle lukutoken kohdasta Einstellungen → API-Sicherheit. Jos se ei näytä tehoa, avaa ensin mittarisi PIN-lukitus.";
  @override
  String get koppelStapSmaMeter =>
      "Kirjoita SMA Energy Meterin tai Sunny Home Managerin IP-osoite. Mittari lähettää lukemansa itse verkkoosi; reitittimesi on päästettävä multicast läpi.";
  @override
  String get koppelStapFritz =>
      "Kirjoita FRITZ!Boxin IP-osoite (yleensä 192.168.178.1) ja FRITZ!Box-käyttäjä, jolla on Smart Home -oikeus; tee sitä varten mieluiten erillinen käyttäjä. Sovellus lukee vain sen, mitä FRITZ!Smart Energy 250 mittaa.";
  @override
  String get koppelStapTasmota =>
      "Kirjoita Tasmota-laitteesi IP-osoite. Älypistokkeen kanssa jätä Mittausarvo tyhjäksi. Jos mittarissa on IR-lukija, kirjoita nimi skriptistäsi, esimerkiksi SML.Power_curr. Jos laitteessa on verkkosalasana, täytä se.";
  @override
  String get koppelStapGoodwe =>
      "Ota Modbus TCP käyttöön SEMS+-sovelluksessa; invertterin on oltava silloin verkossa. Jos se ei onnistu, pyydä apua asentajalta. Kirjoita tähän invertterisi IP-osoite. Sovellus vain lukee.";
  @override
  String get koppelStapAnker =>
      "Ota Anker-sovelluksessa Modbus TCP käyttöön kolmansien osapuolten asetuksista (Three-Party Control). Kirjoita tähän Solarbankin tai Smart Meterin IP-osoite. Toimii Solarbank Maxin, XE:n ja 4 E5000 Pron kanssa, ei Solarbank 1:n, 2:n tai 3:n kanssa.";
  @override
  String get koppelStapPeblar =>
      "Luo Peblarin verkkosivun lisäasetuksissa token paikalliselle API:lle ja liitä se alle. Kirjoita tähän latausaseman IP-osoite. Laiteohjelmisto 1.6 tai uudempi.";
  @override
  String get koppelStapGoE =>
      "Ota go-e-sovelluksessa käyttöön paikallinen HTTP API v2. Kirjoita tähän latausasemasi IP-osoite. Sovellus lukee vain, latautuuko auto ja kuinka nopeasti.";
  @override
  String get koppelStapNrgkick =>
      "Ota NRGkick-sovelluksessa paikallinen API käyttöön. Kirjoita tähän IP-osoite. Jos asetit API:lle käyttäjänimen ja salasanan, täytä ne.";
  @override
  String get koppelStapKebaP30 =>
      "Pyydä asentajaasi ottamaan UDP-liitäntä käyttöön latausaseman sisällä olevalla DIP-kytkimellä DSW1.3. Kirjoita tähän IP-osoite. Älä käytä Modbusia samaan aikaan.";
  @override
  String get koppelStapKebaP40 =>
      "Ota KEBA eMobility -sovelluksessa Modbus TCP käyttöön. Kirjoita tähän latausasemasi IP-osoite. Älä käytä UDP-liitäntää samaan aikaan.";
  @override
  String get koppelStapCfos =>
      "Kirjoita cFos Power Brainin IP-osoite. Jos verkkosivulla on salasana, täytä käyttäjä ja salasana.";
  @override
  String get koppelStapWarp =>
      "Kirjoita WARP-latausasemasi IP-osoite. Sovellus lukee sen sisäänrakennettua mittaria; WARP ilman mittaria ei anna tehoa.";
  @override
  String get koppelStapSessy =>
      "Kirjoita Sessyn IP-osoite sekä käyttäjänimi ja salasana, jotka on painettu dongleen. Sovellus lukee akun varauksen ja tehon.";
  @override
  String get koppelStapSessyP1 =>
      "Kirjoita Sessy P1 -donglen IP-osoite sekä käyttäjänimi ja salasana, jotka on painettu dongleen. Sovellus lukee, mitä otat verkosta ja syötät verkkoon.";
  @override
  String get koppelStapFenecon =>
      "Kirjoita FEMS:n IP-osoite. Lukuliitäntä kuuluu FEMS:iin. Vaihdoitko vierassalasanan? Täytä silloin uusi alle.";
  @override
  String get koppelStapIndevolt =>
      "Ota Indevolt-sovelluksessa paikallinen liitäntä (HTTP) käyttöön. Kirjoita tähän akkusi IP-osoite.";
  @override
  String get koppelStapEcoflow =>
      "Ota Modbus TCP käyttöön EcoFlow STREAMissa EcoFlow'n ohjeiden mukaan. Kirjoita tähän järjestelmäsi pääyksikön IP-osoite. Sovellus vain lukee.";
  @override
  String get koppelStapBluetti =>
      "Ota Modbus TCP käyttöön BLUETTIn verkkosivulla. Kirjoita tähän IP-osoite. Sovellus vain lukee.";
  @override
  String get koppelStapBluettiMeter =>
      "Ota Modbus TCP käyttöön BLUETTI S Meterin verkkosivulla. Kirjoita tähän IP-osoite. Sovellus vain lukee.";
  @override
  String get koppelStapHomevolt =>
      "Pyydä Tibberin tukea ottamaan Homevoltisi paikallinen liitäntä käyttöön. Kirjoita sitten tähän Homevoltisi IP-osoite ja sen verkkosivun salasana.";
  @override
  String get koppelWaaromInstallateur =>
      "Miksi asentajan kautta?";
  @override
  String get koppelWaaromZo =>
      "Miksi tämä tarvitaan?";
  @override
  String get koppelWaaromSma =>
      "Modbus on SMA:ssa tehtaalta pois päältä. Sen voi ottaa käyttöön vain asentajan kirjautumisella, samassa valikossa kuin verkkoasetukset, jotka SMA suojaa lisäksi Grid Guard -koodilla. Siksi asentajasi tekee tämän. Sen jälkeen sovellus lukee ilman salasanaa.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec on KOSTALisi lisäasetuksissa. Ne eivät ole avoinna omistajalle: asentajana kirjautuminen vaatii asentajan huoltokoodin. Sen jälkeen sovellus lukee ilman salasanaa.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP on tehtaalta pois päältä. Se otetaan käyttöön asentajien SolarEdge Go -sovelluksessa, invertterin käyttöönottovalikossa. Siksi pyydät sitä asentajaltasi.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Hyvä tietää: SolarEdge-invertteri sallii vain yhden Modbus-yhteyden kerrallaan, ja vain verkkokaapelilla. Jos kotiakku, energianhallinta, evcc tai jokin muu sovellus käyttää yhteyttä jo, vain toinen voi muodostaa yhteyden: sovellus tai se järjestelmä. Sovellus kertoo silloin, ettei se tavoita invertteriä. Yhdistä silloin mieluummin se järjestelmä (sovellus lukee myös evcc:tä ja Home Assistantia) tai erillinen mittari, esimerkiksi P1 tai Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Modbus TCP:n portti 502 on WiNet-S:ssä tehtaalta pois päältä, ja Sungrow neuvoo ottamaan käyttöön vain sen, mitä tarvitaan. Sungrow ei kerro, saako omistaja tehdä sen itse; asentajasi voi.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP otetaan käyttöön SEMS+-sovelluksessa. GoodWe ei kerro, onnistuuko se tavallisella omistajan tilillä. Jos et onnistu, asentajasi voi tehdä sen. Sovellus vain lukee.";
  @override
  String get koppelWaaromKebaP30 =>
      "DIP-kytkin on latausaseman sisällä. Jotta siihen pääsee käsiksi, kotelo on avattava, ja sen takana on verkkojännite. Se on sähköasentajan työtä: älä avaa latausasemaa itse.";
  @override
  String get koppelWaaromHomevolt =>
      "Homevoltin paikallinen liitäntä on tehtaalta pois päältä. Vain Tibberin tuki voi ottaa sen käyttöön; he tarkistavat ensin, onnistuuko se akullasi. Sen jälkeen asetat itse salasanan Homevoltisi verkkosivulle.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox avaa poweroptin paikallisen liitännän vain maksullisella PRO-palvelulla. Ilman PRO:ta sovellus ei voi lukea poweroptiasi, ei edes oikealla laitetunnuksella.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Sovellus vain lukee. Kun token on erilliseltä käyttäjältä ilman ylläpitäjän oikeuksia, sovellus ei saa enempää pääsyä kuin tarvitsee. Jos haluat lopettaa, poista se token tai käyttäjä Home Assistantista.";
  @override
  String get koppelGroepMeterUitleg =>
      "Kertoo sovellukselle, mitä syötät verkkoon tai otat verkosta juuri nyt.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Kertoo sovellukselle, mitä paneelisi tuottavat juuri nyt.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Kertoo sovellukselle, kuinka täynnä akkusi on.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Kertoo sovellukselle, latautuuko autosi juuri nyt.";
  @override
  String get koppelZoekMerk =>
      "Hae merkkiäsi";
  @override
  String get koppelZoekGeen =>
      "Merkkiä ei löytynyt.";
  @override
  String get koppelZoekViaHub =>
      "Eikö merkkiäsi ole listalla? Jos käytät evcc:tä tai Home Assistantia, yhdistä mieluummin se: ne lukevat monia muita merkkejä.";
  @override
  String get koppelGHomeWizardVraag =>
      "Onko sinulla HomeWizard-mittari tai Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Sovellus ei voi lukea HomeWizard-laitteita suoraan. Luetko HomeWizardiasi jo omassa Home Assistantissasi tai evcc:ssä? Yhdistä silloin se: sovellus lukee mittarisi sieltä.";
  @override
  String get koppelGHomeWizardAndere =>
      "Tai yhdistä toinen P1-lukija, jonka sovellus tuntee:";
  @override
  String get koppelKlaarToken =>
      "Pidä valmiina: IP-osoite ja token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Pidä valmiina: IP-osoite ja salasana.";
  @override
  String get koppelKlaarLogin =>
      "Pidä valmiina: IP-osoite, käyttäjänimi ja salasana.";
  @override
  String get koppelKlaarApparaatId =>
      "Pidä valmiina: IP-osoite ja tarran laitetunnus.";
  @override
  String get koppelVraagModbusAan =>
      "Kysy asentajaltasi, onko Modbus TCP päällä.";
  @override
  String get koppelSolarEdgeBezet =>
      "Käyttääkö jokin muu järjestelmä jo Modbus-yhteyttä? SolarEdgesi sallii vain yhden kerrallaan, ja vain verkkokaapelilla.";
  @override
  String get koppelStapKostalKsem =>
      "Ota KOSTAL Smart Energy Meterin verkkosivulla Modbusin ”TCP Slave” käyttöön ja tallenna asetukset. Jos et onnistu, kysy asentajaltasi. Kirjoita tähän KSEM:si IP-osoite. Sovellus vain lukee. Jätä Modbusin salaus (TLS) pois käytöstä; sovellus lukee portista 502.";
  @override
  String get koppelStapNeurio =>
      "Kirjoita Neurio-anturisi tai Generac PWRview -laitteesi IP-osoite; löydät sen reitittimestäsi. Sovellus lukee anturia omassa verkossasi, ilman tiliä.";
  @override
  String get koppelStapSolakon =>
      "Solakon ONE -laitteesi pitää olla verkossasi, ja Modbus TCP:n pitää olla käytössä. Kirjoita tähän sen IP-osoite; löydät sen reitittimestäsi. Sovellus näkee sähköverkon vain, jos Solakonin mittari on kytketty. Sovellus vain lukee.";
  @override
  String get koppelStapSunEnergyXt =>
      "Ota SunEnergyXT-sovelluksessa akkusi paikallinen tila käyttöön. Kirjoita tähän akkusi IP-osoite; löydät sen SunEnergyXT-sovelluksesta. Sovellus vain kuuntelee eikä lähetä akulle mitään. Testi voi kestää jopa 11 sekuntia. Niin kauan kuin paikallinen tila on käytössä, SunEnergyXT-sovellus ei voi ohjata akkua ja strategian muutokset pilven kautta on estetty. Poista paikallinen tila käytöstä, jos haluat perua tämän.";
  @override
  String get koppelLoginFout =>
      "Laite ei hyväksy salasanaa tai tokenia. Tarkista se, kirjoita se uudelleen ja napauta Testaa.";
  @override
  String get koppelFritzGeblokkeerd =>
      "FRITZ!Box estää kirjautumisen hetkeksi väärän salasanan jälkeen. Odota muutama minuutti, tarkista salasana ja napauta Testaa.";
  @override
  String get koppelFritzStrooilicht =>
      "FRITZ!Smart Energy 250 näkee hajavaloa. Tarkista, että se on suorassa ja tukevasti mittarin optisessa portissa.";
  @override
  String get koppelFritzGeenWaarden =>
      "FRITZ!Smart Energy 250 ei saa juuri nyt arvoja mittaristasi. Onko se mittarin optisessa portissa? Yritä uudelleen minuutin päästä.";
  @override
  String get koppelSolakonMeter =>
      "Solakon-mittari tai virtapihti kytketty";
  @override
  String get koppelStekkerVraag =>
      "Mitä tämän pistokkeen takana on? Sovellus käyttää pistoketta vain parvekepaneeleille, ei koskaan sähköliittymänäsi.";
  @override
  String get koppelStekkerBalkon =>
      "Parvekepaneelit";
  @override
  String get koppelStekkerAnders =>
      "Jotain muuta";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Hyvä tietää: niin kauan kuin paikallinen tila on käytössä, et voi enää ohjata akkua SunEnergyXT-sovelluksella. Jos poistat paikallisen tilan taas käytöstä, voit taas, mutta silloin tämä sovellus ei enää pysty lukemaan akkua.";
  @override
  String get koppelStapMennekes =>
      "Pyydä asentajaasi ottamaan latausasemasi Modbus TCP -palvelin energianhallintajärjestelmiä varten käyttöön. Kirjoita tähän latausasemasi IP-osoite. Toimii mallien AMTRON 4You 500 ja 4Business 700 kanssa. Sovellus vain lukee.";
  @override
  String get koppelWaaromMennekes =>
      "MENNEKESin pikaoppaan mukaan vain pätevä sähköasentaja saa ottaa latausaseman Modbus TCP -palvelimen käyttöön. Siksi pyydät sitä asentajaltasi.";
  @override
  String get koppelStapSolarAssistant =>
      "SolarAssistantin paikallinen API tarvitsee paikallisen salasanan: aseta se kohdassa ”Configuration → Configure local access”. Kirjoita tähän SolarAssistantisi IP-osoite ja liitä alle token SolarAssistantistasi. Sovellus vain lukee.";
  @override
  String get koppelStapSunStrong =>
      "Kirjoita tähän PVS5:n tai PVS6:n IP-osoite; löydät sen reitittimestäsi. Kirjoita alle PVS:n sarjanumero; se on SunStrong Connect -sovelluksessa tai tarrassa. Tarvitaan laiteohjelmisto 2025.06 tai uudempi PVS6:ssa, 2025.11 tai uudempi PVS5:ssä. Sovellus vain lukee.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong muodostaa PVS:n paikallisen API:n salasanan sarjanumerosta. Sovellus laskee sen itse sarjanumerosta eikä koskaan näytä sitä. Vain tämä salasana jää tähän puhelimeen, sen suojattuun tallennustilaan; sarjanumero ei.";
  @override
  String get koppelStapBosch =>
      "Toimii Boschin, Buderusin ja IVT:n K 40 RF (MX400) -yhdyskäytävän kanssa, laiteohjelmisto 15.00.01 tai uudempi. Kirjoita tähän yhdyskäytävän IP-osoite; löydät sen reitittimestäsi. Kirjoita alle yhdyskäytävän tarran Login ja Pass. Paina yhdyskäytävän WLAN- ja Wireless-painikkeita yhtä aikaa 1 sekunnin ajan (valot vilkkuvat sinisinä) ja napauta Testaa 5 minuutin kuluessa. Sovellus vain lukee.";
  @override
  String get koppelWaaromBosch =>
      "Bosch pyytää kerran tarran Login- ja Pass-tiedot ja painikkeiden painalluksen: näin osoitat, että pääset yhdyskäytävän luo. Sovellus käyttää tarran salasanaa kerran tokenin saamiseen eikä tallenna sitä. Vain token jää tähän puhelimeen, sen suojattuun tallennustilaan.";
  @override
  String get koppelKlaarSerienummer =>
      "Pidä valmiina: IP-osoite ja PVS:n sarjanumero.";
  @override
  String get koppelKlaarLabel =>
      "Pidä valmiina: IP-osoite sekä yhdyskäytävän tarran Login ja Pass. Painat myös kahta yhdyskäytävän painiketta.";
  @override
  String get koppelSerienummer =>
      "Sarjanumero";
  @override
  String get koppelLabelLogin =>
      "Login (tarra)";
  @override
  String get koppelLabelPass =>
      "Pass (tarra)";
  @override
  String get koppelDrukKnoppen =>
      "Paina nyt yhdyskäytäväsi WLAN- ja Wireless-painikkeita yhtä aikaa 1 sekunnin ajan. Sovellus odottaa.";
  @override
  String get koppelKnoppenTeLaat =>
      "Painikkeita ei painettu ajoissa. Napauta Testaa uudelleen.";
  @override
  String get koppelCertAnders =>
      "Tämä laite näyttää eri varmenteen kuin ensimmäisellä kerralla. Siksi sovellus ei muodosta yhteyttä siihen. Vaihdoitko laitteen? Poista yhteys ja yhdistä se uudelleen.";
  @override
  String get koppelGroepWarmtepomp =>
      "Lämpöpumppu";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Kertoo sovellukselle, paljonko lämpöpumppusi nyt kuluttaa ja kuinka lämmin lämminvesivaraajasi on.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Onnistui: lämpöpumppusi kuluttaa nyt $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Onnistui: lämminvesivaraajasi vesi on nyt $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Internetin kautta, omalla avaimellasi";
  @override
  String get koppelGroepCloudUitleg =>
      "Merkeille, joita sovellus ei voi lukea wifistäsi, tai kun se ei onnistu. Teet avaimen itse tililläsi merkin palvelussa.";
  @override
  String get koppelWerktViaInternet =>
      "Toimii internetin kautta: sovellus lukee merkin palvelinta, ei wifissäsi olevaa laitetta.";
  @override
  String get koppelStapFoxEss =>
      "Kirjaudu Fox ESS Cloudiin. Luo henkilökohtaisessa keskuksessasi API-hallinnassa API-avain. Valitse alta palvelin, johon kirjaudut, ja liitä avain. Sovellus vain lukee, enintään kerran minuutissa.";
  @override
  String get koppelStapSenec =>
      "Kirjaudu osoitteessa developer.senec.com nykyisellä SENEC-tililläsi. Tilaa siellä tuote; saat tilausavaimen. Liitä se alle. Sovellus vain lukee, enintään kerran minuutissa.";
  @override
  String get koppelStapVictronVrm =>
      "Eikö yhteys GX-laitteeseesi wifissä onnistu, tai etkö ole kotona? Luo silloin VRM:ssä access token ja liitä se alle. Sovellus vain lukee, enintään kerran minuutissa.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Tiedot kulkevat merkin $merk palvelimelta suoraan tähän puhelimeen, omalla avaimellasi. Välissä ei ole meidän palvelintamme. Avain pysyy vain tässä puhelimessa, sen suojatussa tallennustilassa. Haluatko lopettaa? Poista yhteys täällä tai poista avain tililtäsi merkin $merk palvelussa.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Pidä valmiina: avain, jonka teet itse tililläsi merkin $merk palvelussa.";
  @override
  String get koppelCloudSleutel =>
      "Oma avaimesi";
  @override
  String get koppelKiesInstallatie =>
      "Sinulla on VRM:ssä useampi kuin yksi järjestelmä. Valitse alta, mitä sovellus lukee; se testataan heti.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Avain ei toimi (enää). Tee uusi tililläsi merkin $merk palvelussa, liitä se tähän ja napauta Testaa.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$nieuw korvaa laitteen $oud. Sovellus lukee yhtä laitetta kustakin lajista.";
  @override
  String get koppelAdresKloptNiet =>
      "Tämä osoite ei ole oikein. Se näyttää tältä: 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Avaimesi toimii, mutta tililläsi merkin $merk palvelussa ei ole järjestelmää. Tee avain sillä tilillä, johon järjestelmäsi kuuluu.";
  @override
  String get koppelFoxServerNakijken =>
      "Valitsitko yllä palvelimen, jolle kirjaudut?";
  @override
  String get koppelViaInternetKort =>
      "internetin kautta";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Avain poistettiin tästä puhelimesta. Poista se myös tililtäsi merkin $merk palvelussa.";
  @override
  String get koppelOntkoppelVraag =>
      "Poistetaanko yhteys?";
  @override
  String get koppelOntkoppelUitleg =>
      "Sovellus lopettaa lukemisen ja poistaa avaimen tai salasanan tästä puhelimesta. Voit yhdistää myöhemmin uudelleen.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Sovellus lopettaa lukemisen. Voit yhdistää myöhemmin uudelleen.";
  @override
  String get koppelToonSleutel =>
      "Näytä teksti";
  @override
  String get koppelVerbergSleutel =>
      "Piilota teksti";
  @override
  String get koppelOpslaanVraag =>
      "Testi onnistui. Haluatko tallentaa tämän laitteen ennen kuin palaat?";
  @override
  String koppelGekoppeld(String label) =>
      "Yhdistetty: $label. Sovellus näyttää nyt todelliset mittauksesi.";
  @override
  String get koppelTestBezig =>
      "Testataan…";
  @override
  String get koppelNietOpIphone =>
      "Tämä merkki ei vielä toimi iPhonessa. Sovellus ei lue sitä täällä.";
  @override
  String get koppelIntroCloud =>
      "Yhdistä mittari, invertteri, akku, latausasema tai lämpöpumppu. Silloin sovellus näyttää, mitä tuotat ja käytät juuri nyt. Sovellus vain lukee: useimmat merkit omassa wifissäsi, muutama internetin kautta omalla avaimellasi.";
  @override
  String get koppelProefUitlegCloud =>
      "Uutta: sovellus vain lukee, omassa wifissäsi tai internetin kautta omalla avaimellasi. Testiraportti auttaa meitä.";
  @override
  String get koppelSerienummerKort =>
      "Kirjoita PVS-laitteesi koko sarjanumero kuten tarrassa.";
  @override
  String get koppelGekoppeldKort =>
      "yhdistetty";
  @override
  String koppelGeluktWatt(String w) =>
      "Onnistui: mittarisi näyttää nyt $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Löytyneet merkit: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Merkin palvelin ei vastaa juuri nyt. Onko sinulla internet? Yritä uudelleen muutaman minuutin päästä.";
  @override
  String get onlineApparaatCloud =>
      "Yhdistetty laitteesi merkin palvelimen kautta";
  @override
  String get onlineStuurtSleutel =>
      "Lähetetty: oma avaimesi kyseiselle merkille. Takaisin: laitteesi mittaukset.";
  @override
  String get eigenPrijsTitel =>
      "Oma sähkön hintasi";
  @override
  String get eigenPrijsNiet =>
      "Omalla Tibber-tililläsi";
  @override
  String get eigenPrijsUitleg =>
      "Onko sinulla Tibberillä pörssisähkösopimus? Kirjaudu silloin omalla Tibber-tililläsi. Sovellus suunnittelee sitten omalla hinnallasi vartin välein, kaikki mukaan lukien. Tämä on beta, vain testiversioissa.";
  @override
  String get eigenPrijsWaarom =>
      "Miksi?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Hinnat tulevat Tibberiltä suoraan tähän puhelimeen. Välissä ei ole meidän palvelintamme. Kirjautumisesi pysyy salattuna tässä puhelimessa. Haluatko lopettaa? Napauta tästä Katkaise yhteys: sovellus poistaa silloin kirjautumisesi ja hintasi. Jos otat käyttöön laiteavainten salatun varmuuskopion, kirjautumisesi menee varmuuskopioon salalauseellasi salattuna. Lupasi perut kokonaan Tibber-tililläsi.";
  @override
  String get eigenPrijsInloggen =>
      "Kirjaudu Tibberiin";
  @override
  String get eigenPrijsPlakUitleg =>
      "Kirjautumisen jälkeen päädyt SunMomentin sivulle. Kopioi sen sivun osoite ja liitä se tähän.";
  @override
  String get eigenPrijsPlakVeld =>
      "Osoite kirjautumisen jälkeen";
  @override
  String get eigenPrijsKoppel =>
      "Yhdistä";
  @override
  String get eigenPrijsGekoppeld =>
      "Yhdistetty. Sovellus suunnittelee omalla hinnallasi.";
  @override
  String get eigenPrijsBron =>
      "Lähde: Tibber (oma sopimuksesi)";
  @override
  String get eigenPrijsOntkoppel =>
      "Katkaise yhteys";
  @override
  String get eigenPrijsOpnieuw =>
      "Kirjaudu Tibberiin uudelleen, jotta voit jatkaa oman hintasi käyttöä.";
  @override
  String get eigenPrijsFout =>
      "Yhdistäminen ei onnistunut. Kirjaudu uudelleen ja liitä uusi osoite.";
  @override
  String get eigenPrijsKiesHuis =>
      "Mikä koti?";
  @override
  String get eigenPrijsGeenHuis =>
      "Tibber-tililläsi ei ole kotia.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Oma hintasi on negatiivinen ${isToday ? "tänään" : "huomenna"} klo $van–$tot: saat silloin rahaa käyttämästäsi sähköstä. Käytä silloin laitteita, joiden pitää joka tapauksessa käydä.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Oma hintasi on nyt negatiivinen, klo $tot asti: saat rahaa käyttämästäsi sähköstä. Käynnistä nyt se, minkä pitää joka tapauksessa käydä.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Hintasi tiedetään tähän asti: $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Tämän päivän hintasi tiedetään. Huomisen hinnat tulevat yleensä iltapäivän aikana.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Tämän päivän ja huomisen hintasi tiedetään.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Tibberiltä ei ole vielä tullut hintoja. Sovellus yrittää myöhemmin uudelleen.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Tibber-hintasi on valuutassa $munt. Sovellus ei vielä tue sitä valuuttaa, joten se suunnittelee ilman omaa hintaasi.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Tibber-hintasi on valuutassa $munt, mutta sovellus laskee täällä valuutassa $hier. Siksi se suunnittelee ilman omaa hintaasi.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Tämä ei ole kirjautumisen jälkeinen osoite. Kopioi SunMoment-sivun osoite ja liitä se tähän.";
  @override
  String get eigenPrijsGeweigerd =>
      "Et antanut Tibberille lupaa. Mitään ei yhdistetty.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibberiin ei saada nyt yhteyttä. Yritä pian uudelleen samalla osoitteella.";
  @override
  String get eigenPrijsPlakken =>
      "Liitä";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Katkaistaanko yhteys?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Sovellus poistaa Tibber-kirjautumisesi ja hintasi tästä puhelimesta. Sen jälkeen se suunnittelee taas ilman omaa hintaasi.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Hinnat lähteestä $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Lähde: $bron (kotonasi)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Suunnittele hinnoilla lähteestä $bron";
  @override
  String get thuisPrijsVoor =>
      "Sovellus suunnittelee silloin näillä hinnoilla eikä tuntihinnoilla, jotka se hakee itse.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Sovellus lukee sähkön hintasi omassa wifissäsi, suoraan lähteestä $bron. Ne pysyvät tässä puhelimessa. Sovellus käyttää hintaa sellaisena kuin $bron sen antaa. Eivätkö verot ja marginaali ole mukana? Silloin ne puuttuvat myös sovelluksen summista.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Sovellus pyytää hintoja lähteestä $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron ei anna hintoja. Aseta siellä ensin sähkön hintasi.";
  @override
  String thuisPrijsVast(String bron) =>
      "$bron: hinta on sama koko päivän. Hinnan kannalta ei siis ole väliä, milloin laitat jotain päälle.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron pyytää salasanaa. Silloin sovellus ei voi lukea hintoja.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron ei ole nyt tavoitettavissa. Sovellus voi lukea hinnat vain kotona, omassa wifissäsi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Sovellus ei osaa lukea vastausta, jonka $bron antoi.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron antaa hinnat valuutassa $munt. Sovellus ei voi suunnitella sillä valuutalla.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron antaa hinnat valuutassa $munt, mutta sovellus laskee täällä valuutassa $hier. Tarkista, onko valuutta oikein: $bron.";
  @override
  String get thuisPrijsDagNiet =>
      "Tämän päivän hinnat eivät ole vielä tässä puhelimessa.";
  @override
  String get thuisPrijsOpen =>
      "Avaa sovellus kotona, omassa wifissäsi. Silloin se hakee ne.";
  @override
  String get onlineEigenPrijs =>
      "Oma sähkön hintasi, Tibberiltä";
  @override
  String get onlineStuurtEigenAccount =>
      "Lähetetty: oma Tibber-kirjautumisesi. Takaisin: omat hintasi.";
  @override
  String get onlineViaInternet =>
      "Laite, jonka yhdistit internetin kautta omalla avaimellasi, näkyy tässä luettelossa.";
  @override
  String get koppelGroepLaadpaal =>
      "Latausasema";
  @override
  String koppelGeluktLaden(String kw) =>
      "Onnistui: latausasemasi lataa nyt teholla $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Pysyy vain tässä puhelimessa, sen suojatussa tallennustilassa.";
  @override
  String get koppelApparaatId =>
      "Laitetunnus";
  @override
  String get koppelWachtwoord =>
      "Salasana";
  @override
  String get koppelWachtwoordAlsAan =>
      "Salasana (vain jos se on käytössä)";
  @override
  String get koppelGebruiker =>
      "Käyttäjänimi";
  @override
  String get koppelMeetwaarde =>
      "Mittausarvo";
  @override
  String get koppelMeetwaardeHulp =>
      "Tyhjä älypistokkeelle. Mittarinlukijalle esimerkiksi SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Täytä ensin avain tai salasana.";
  @override
  String koppelGeluktAf(String kw) =>
      "Onnistui: mittarisi mukaan otat nyt $kw\u00A0kW verkosta.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Onnistui: invertterisi mukaan paneelisi tuottavat nyt $kw\u00A0kW.";
  @override
  String get koppelGelukt =>
      "Onnistui: laite vastaa.";
  @override
  String get koppelStapHomeWizard =>
      "Ota P1-mittarin paikallinen API käyttöön HomeWizard-sovelluksessa.";
  @override
  String get koppelStapFronius =>
      "Onko sinulla Fronius GEN24? Avaa invertterin verkkosivu, valitse Tiedonsiirto → Solar API ja ota se käyttöön. Jos se ei onnistu, kysy asentajalta.";
  @override
  String get koppelApiUit =>
      "Paikallinen API on vielä pois päältä.";
  @override
  String get koppelNietBereikbaar =>
      "Ei yhteyttä. Oletko kotona omassa wifissäsi?";
  @override
  String get koppelToestemming =>
      "Saako sovellus käyttää kotiverkkoasi? Ota Paikallisverkko käyttöön kohdassa Asetukset → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Laite antaa vastauksen, jota sovellus ei tunne. Onko valitsemasi merkki oikea? Lähetä meille silloin alla oleva testiraportti.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Tämä laite pyytää salasanaa. Sovellus ei kirjaudu sisään, joten se ei voi lukea laitetta nyt.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Tämä laite pyytää salasanaa tai tokenia. Kirjoita se alle ja napauta Testaa uudelleen.';
  @override
  String get amKoppelBezet =>
      'Laite vastaa, mutta muut sovellukset lukevat sitä juuri nyt. Yritä uudelleen minuutin päästä.';
  @override
  String get amKoppelMeterPin =>
      'WattWächterisi ei saa vielä teholukemaa mittaristasi. Onko se mittarin optisessa portissa? Jos se ei vieläkään anna mitään, avaa ensin mittarisi PIN-koodi.';
  @override
  String get amKoppelEsphomeNamen =>
      'ESPHome-lukijassasi ei ole antureita nimillä ”Power Consumed” ja ”Power Produced”. Sovellus lukee vain nämä nimet, kuten SlimmeLezerissä.';
  @override
  String get amKoppelLocalNaam =>
      'Eikö nimi toimi? Kirjoita silloin IP-osoite; löydät sen reitittimestäsi.';
  @override
  String get amKoppelShellyGeenEm =>
      'Tässä Shellyssä ei ole energiamittaria, jota sovellus lukee. Sovellus lukee nämä mallit: Shelly EM, 3EM, Pro 3EM, Pro EM ja EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Laite vastaa, mutta ei saa juuri nyt tietoja mittaristasi. Onko se kunnolla mittarin portissa? Yritä uudelleen minuutin päästä.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant vastaa, mutta Energia-näkymäsi ei vielä tunne sähköverkkoa, paneeleita tai akkua. Määritä ne siellä ja napauta Testaa uudelleen.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Sovellus ei löydä tätä arvoa Tasmota-laitteestasi. Laite antaa: $paden. Kirjoita yksi niistä kohtaan Mittausarvo.';
  @override
  String get koppelGeenThuisAdres =>
      "Tämä ei ole osoite omassa wifissäsi. Sovellus ei lähetä sinne mitään.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Kodinkoneet Home Connectin kautta (beeta)";
  @override
  String get hcUitleg =>
      "Bosch, Siemens, Neff, Gaggenau ja Constructa. Sovellus näkee, milloin pesukoneesi, kuivausrumpusi tai astianpesukoneesi on valmis.";
  @override
  String get hcWaarom =>
      "Kirjaudut Home Connectin omalla sivulla, selaimessasi. Sovellus ei koskaan näe salasanaasi. Avain jää tähän puhelimeen. Vain jos otat käyttöön laiteavainten salatun varmuuskopion, se menee varmuuskopioon salalauseellasi salattuna. Sovellus käynnistää jotain vain, kun sinä napautat.";
  @override
  String get hcKoppel =>
      "Yhdistä Home Connect";
  @override
  String get hcCodeUitleg =>
      "Kirjaudu Home Connectin sivulla. Kysyykö se koodia? Kirjoita silloin tämä koodi:";
  @override
  String get hcOpenPagina =>
      "Avaa sivu";
  @override
  String get hcKopieerCode =>
      "Kopioi koodi";
  @override
  String get hcWachten =>
      "Odotetaan kirjautumistasi…";
  @override
  String get hcVerlopen =>
      "Koodi on vanhentunut. Yritä uudelleen.";
  @override
  String get hcGeweigerd =>
      "Et antanut lupaa. Mitään ei yhdistetty.";
  @override
  String get hcGekoppeld =>
      "Yhdistetty Home Connectiin.";
  @override
  String get hcGeenMachines =>
      "Home Connect ei näytä pesukonetta, kuivausrumpua tai astianpesukonetta.";
  @override
  String get hcKiesMachine =>
      "Mikä kone tämä on?";
  @override
  String get hcNietGekozen =>
      "Ei vielä valittu. Valitse napauttamalla.";
  @override
  String get hcOntkoppelVraag =>
      "Home Connectin avain poistetaan tästä puhelimesta. Koneesi eivät huomaa mitään. Antamasi lupa pysyy voimassa Home Connectissa, kunnes perut sen siellä.";
  @override
  String hcKlaarOm(String tijd) =>
      "Valmis klo $tijd (koneesi mukaan)";
  @override
  String hcStartOm(String tijd) =>
      "Alkaa klo $tijd (koneesi mukaan)";
  @override
  String hcNaAdvies(String duur) =>
      "Se on $duur myöhemmin kuin suosittelemme.";
  @override
  String hcVoorAdvies(String duur) =>
      "Se on $duur ennen neuvoa.";
  @override
  String get hcZoalsAdvies =>
      "Se on täsmälleen neuvo.";
  @override
  String get hcGeenEindtijd =>
      "Koneellasi ei ole vielä valmistumisaikaa.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Aseta valmistumisajaksi klo $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Aseta alkamisajaksi klo $tijd";
  @override
  String get hcBevestigTitel =>
      "Asetetaanko kone?";
  @override
  String hcBevestigEind(String tijd) =>
      "Koneesi aloittaa valitun ohjelman myöhemmin ja on valmis klo $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Astianpesukoneesi aloittaa valitun ohjelman klo $tijd.";
  @override
  String get hcInstellen =>
      "Aseta";
  @override
  String get hcNietVerbonden =>
      "Koneesi ei ole nyt yhteydessä Home Connectiin.";
  @override
  String get hcBedieningUit =>
      "Ota koneesta kauko-ohjaus käyttöön.";
  @override
  String get hcStartUit =>
      "Ota koneesta etäkäynnistys käyttöön. Se pysyy päällä noin 24\u00A0tuntia.";
  @override
  String get hcLokaalBezig =>
      "Joku käyttää nyt koneen painikkeita. Yritä pian uudelleen.";
  @override
  String get hcNietKlaar =>
      "Koneesi ei ole valmis käynnistymään. Kytke se päälle ja sulje luukku.";
  @override
  String get hcGeenProgramma =>
      "Valitse ensin ohjelma koneesta.";
  @override
  String get hcGelukt =>
      "Valmista. Koneesi on asetettu.";
  @override
  String hcFout(String tekst) =>
      "Home Connect ilmoittaa: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connectiin ei saada nyt yhteyttä. Yritä myöhemmin uudelleen.";
  @override
  String get hcOpnieuwKoppelen =>
      "Yhteys ei enää toimi. Yhdistä Home Connect uudelleen.";
  @override
  String get hcVernieuw =>
      "Lue uudelleen";
  @override
  String get hcStaatWacht =>
      "Koneesi odottaa nyt aloitusaikaa.";
  @override
  String get hcStaatDraait =>
      "Koneesi on nyt käynnissä.";
  @override
  String get hcGeenStarttijd =>
      "Koneesi ei vielä ilmoita aloitusaikaa. Tarkista koneesta, onko aika asetettu.";
  @override
  String get hcNietInAccount =>
      "Tämä kone ei ole enää Home Connect -tililläsi.";
  @override
  String hcVoegEerstToe(String machines) =>
      "Home Connectissa: $machines. Lisää ne ensin laitteisiisi sovelluksessa.";
  @override
  String get hcOpslagSlot =>
      "Puhelimesi suojattua tallennustilaa ei voi nyt lukea. Avaa puhelimen lukitus ja yritä uudelleen.";
  @override
  String get hcOntkoppelTitel =>
      "Poistetaanko yhteys?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: pesukoneesi, kuivausrumpusi tai astianpesukoneesi (vain testiversio)";
  @override
  String get onlineStuurtHomeConnect =>
      "Lähetetty: Home Connect -avaimesi ja aika, kun asetat sen.";
  @override
  String liveOver(String kw) =>
      "Nyt $kw\u00A0kW ylimääräistä: hyvä hetki laittaa jotain päälle.";
  @override
  String liveVanNet(String kw) =>
      "Otat nyt $kw\u00A0kW verkosta.";
  @override
  String livePanelen(String kw) =>
      "Paneelisi tuottavat nyt $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Autosi latautuu nyt teholla $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Autosi latautuvat nyt yhteensä teholla $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "Tämä lataus tulee nyt verkosta, kalliilla tunnilla.";
  @override
  String get liveWachtAlsHetKan =>
      "Paneelisi tuottavat nyt paljon vähemmän kuin odotettiin. Odota, jos voit.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Mitattu nyt: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Akkusi on ${percent(pct)} täynnä.";
  @override
  String get liveBatterijVol =>
      "Akku täynnä: mitä nyt laitat päälle, tulee auringosta.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Kaaviot";
  @override
  String get grafiekStroom =>
      "Sähkö";
  @override
  String get grafiekGisteren =>
      "Eilen";
  @override
  String get grafiekZon =>
      "Aurinko, mitattu";
  @override
  String get grafiekZonVerwacht =>
      "Aurinko, odotettu";
  @override
  String get grafiekVanNet =>
      "Verkosta";
  @override
  String get grafiekNaarNet =>
      "Verkkoon";
  @override
  String get grafiekHuis =>
      "Talo";
  @override
  String get grafiekHuisUitleg =>
      "Talo on laskettu: verkko plus aurinko plus akku.";
  @override
  String get grafiekBesteUren =>
      "Parhaat tunnit";
  @override
  String get grafiekPrijzen =>
      "Sähkön hinnat";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Korkeampi on kalliimpi. Summat näet, kun täytät oman hintasi per kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Viivan alla hinta on alle nollan.";
  @override
  String get grafiekBatterij =>
      "Akku";
  @override
  String get grafiekApparaten =>
      "Laitteet";
  @override
  String get grafiekAuto =>
      "Auton lataus";
  @override
  String get grafiekWarmtepomp =>
      "Lämpöpumppu";
  @override
  String get grafiekPerDag =>
      "Päivittäin";
  @override
  String get grafiek7Dagen =>
      "7 päivää";
  @override
  String get grafiek30Dagen =>
      "30 päivää";
  @override
  String get grafiekAlleenOpen =>
      "Mitattu, kun sovellus oli auki.";
  @override
  String get grafiekGeenMeting =>
      "Mitatut kaaviot tulevat, kun yhdistät mittarin, invertterin tai akun.";
  @override
  String get grafiekNogNiets =>
      "Vielä ei ole mitään näytettävää.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Aurinko: korkeimmillaan $kw klo $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Verkosta $vanNet, verkkoon $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Akku nyt $nu, alin $laag, ylin $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: korkeimmillaan $kw, tänään $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Aurinko $zon, verkosta $vanNet, verkkoon $naarNet.";
  @override
  String get grafiekNu =>
      "Nyt";
  @override
  String get grafiekGoedkoopsteUur =>
      "Halvin tunti";
  @override
  String get grafiekDeelsGemeten =>
      "Osittain mitattu";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct omakäytössä";
  @override
  String get grafiekGemiddeldPerDag =>
      "Keskimäärin päivässä";
  @override
  String get grafiekGemiddeld =>
      "Keskiarvo";
  @override
  String get grafiekSamenVandaag =>
      "Yhteensä tänään";
  @override
  String get grafiekTotNu =>
      "Tähän mennessä";
  @override
  String get grafiekNietGemeten =>
      "Ei mitattu";
  @override
  String get grafiekToonTabel =>
      "Näytä taulukkona";
  @override
  String get grafiekVerbergTabel =>
      "Piilota taulukko";
  @override
  String get grafiekKTijd =>
      "Aika";
  @override
  String get grafiekKDag =>
      "Päivä";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Mitannut $bron klo $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Niin kauan kuin sinulla on nettolaskutus, ajankohta ei säästä rahaa."
        : "Niin kauan kuin sinulla on nettolaskutus, oma käyttö on arvokasta vain myyntimaksun verran: ${approx(kosten)} kilowattitunnilta.";
    if (later == null || vanaf == null) return nu;
    return "$nu Vuodesta $vanaf oma käyttö on ${approx(later)} kilowattitunnilta arvokkaampaa kuin verkkoon syöttäminen.";
  }
  @override
  String opDag(int weekday) => const ['maanantaina', 'tiistaina', 'keskiviikkona', 'torstaina', 'perjantaina', 'lauantaina', 'sunnuntaina'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Puhelimesi estää SunMomentin ilmoitukset.";
  @override
  String get betalingNogVerwerkt => "Maksuasi käsitellään vielä. Tämä voi kestää hetken.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Sinun ei tarvitse maksaa uudelleen. Napauta myöhemmin ”$opnieuwKijken”.";
  @override
  String get opnieuwKijken => "Tarkista uudelleen";
  @override
  String get winkelBezig => "Käsitellään, hetki…";
  @override
  String get terugbetaaldTekst => "Täysversio on pois päältä: kauppa ei enää näytä ostostasi. Näin käy hyvityksen jälkeen tai jos kauppaan on kirjauduttu toisella tilillä.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Tänään kellonajalla ei ole enää väliä.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Huomenna edullista: $venster.";
  @override
  String get geenWeerbericht => "Ei sääennustetta";
  @override
  String get geenWeerberichtTekst => "Kun yhteys taas toimii, näet parhaan hetkesi.";
  @override
  String get meldTochThuistijd => "Ilmoita silti kotiajan mukaan";
  @override
  String meldingenTijdThuis(String plaats) => "Ilmoitukset tulevat paikan $plaats ajan mukaan.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Huomisesta alkaen akku käy vähiin. Pese pyykit mieluummin tänään." : "Huomisesta alkaen akku käy vähiin.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Huomisesta alkaen: $woord ${const ['maanantaihin', 'tiistaihin', 'keskiviikkoon', 'torstaihin', 'perjantaihin', 'lauantaihin', 'sunnuntaihin'][weekday - 1]} asti.";
  @override
  String get zonKomtNietOp => "Aurinko ei nouse täällä näinä päivinä.";
  @override
  String get gebruikGoedkopeUren => "Käytä halpoja tunteja.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Odota huomiseen." : "Odota ${const ['maanantaihin', 'tiistaihin', 'keskiviikkoon', 'torstaihin', 'perjantaihin', 'lauantaihin', 'sunnuntaihin'][weekday - 1]}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Pitääkö sen olla tänään? $venster." : "Pitääkö sen olla huomenna? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen päivää ilmaiseksi, sitten kertamaksu, jos haluat.";
  @override
  String get kiesEerstPlaats => "Valitse ensin paikkakuntasi.";
  @override
  String get kiesPlaatsUitLijst => "Napauta paikkakuntaasi luettelossa.";
  @override
  String get zonVoorbijVandaag => "Tämän päivän aurinko on ohi.";
  @override
  String get zonnigsteUrenVoorbij => "Tämän päivän aurinkoisimmat tunnit ovat ohi.";
  @override
  String nogGratis(int days) => _plural(days, one: 'Vielä $days päivä ilmaiseksi', other: 'Vielä $days päivää ilmaiseksi');
  @override
  String get weerKort => "Sää: Saksan sääpalvelu (DWD)";
  @override
  String get prijsRedenMinstDuur => "Edullisin sopiva hetki.";
  @override
  String get jaMeldHetMe => "Kyllä, kerro minulle";
  @override
  String get eenPrijsAnders =>
      "Uusi sopimus? Muuta tästä.";
  @override
  String get alElders => "Käytätkö SunMomentia jo muualla?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Edullisin";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Onko sinulla tämä tariffi: $naam? Halpaa: $uren.";
  @override
  String get landVraagDureUren =>
      "Maksaako sähkö sinulle enemmän tiettyinä tunteina?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Huomenna vähemmän aurinkoa.";
  @override
  String get rekenhulpTitel => "Minkä arvoinen oma sähkösi on?";
  @override
  String get rekenhulpUitleg => "Kirjoita, mitä kWh verkosta maksaa ja mitä saat verkkoon syötetystä kWh:sta. Silloin näet, minkä arvoinen kWh omalta katoltasi on.";
  @override
  String get zelfGebruikGeenWinst => "Sinun tariffillasi oma käyttö ei säästä rahaa. Kellonajalla ei ole väliä.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Täällä aurinkosähkösi tuo enemmän, kun syötät sen verkkoon. Siksi laitteesi ovat halvimmilla tunneilla, eivät auringossa.";
  @override
  String get boilerOpPrijs =>
      "Lämminvesivaraaja: anna sen lämmittää halvimmilla tunneilla, ei auringossa. Aurinkosähkösi tuo enemmän, kun syötät sen verkkoon.";
  @override
  String get zonGelijkPrijsTelt =>
      "Täällä aurinkosähkösi tuo vähintään saman verran, kun syötät sen verkkoon. Siksi laitteesi ovat halvimmilla tunneilla, eivät auringossa.";
  @override
  String get boilerOpPrijsGelijk =>
      "Lämminvesivaraaja: anna sen lämmittää halvimmilla tunneilla, ei auringossa. Aurinkosähkösi tuo vähintään saman verran, kun syötät sen verkkoon.";
  @override
  String get zonAllesVerkocht =>
      "Kaikki aurinkosähkösi myydään. Kotona käyttämäsi sähkö tulee verkosta. Kellonajalla ei ole väliä laskullesi.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Täällä verkkoon syötetty sähkö tuo enemmän kuin verkkosähkö maksaa. Käynnistä laitteesi mieluummin silloin, kun aurinko ei paista paneeleille, esimerkiksi auringonlaskun jälkeen${rond == null ? '' : ' (noin klo $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Mieluummin auringonlaskun jälkeen';
  @override
  String autoMorgenZon(String kwh) =>
      "Huomenna kattosi antaa autolle noin $kwh\u00A0kWh. Lataa yöllä vain se, mitä tarvitset huomisaamuna.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "sähköpyörä", 'laptop' => "kannettava", 'phone' => "puhelin tai varavirtalähde", 'tools' => "työkalujen akut", 'mower' => "robottiruohonleikkuri", _ => id };
  @override
  String get kleineApparatenVraag => "Mitä lataat mielelläsi aurinkosähköllä?";
  @override
  String get kleineApparatenUitleg => "Tänään-näkymä kertoo sitten, milloin paneelisi antavat siihen tarpeeksi. Jokaisen laturin teho on arvio.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Klo $van–$tot paneelisi antavat tarpeeksi näille: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Parvekepaneeli";
  @override
  String get salderenKlopt => "Pitää paikkansa";
  @override
  String get salderenAnders => "Minulla on toisin";
  @override
  String get salderenToch => "Haluatko silti käyttää omaa aurinkoasi?";
  @override
  String get salderenDagzinAan => "Näytä paras hetki";
  @override
  String get huisgenootVraag => "Etkö asu yksin? Yhdistä kotiväkesi: silloin kaikki näkevät, mikä on jo päällä.";
  @override
  String get autoThuisVraag => "Milloin auto on päivällä kotona?";
  @override
  String get autoAlleenWeekend => "Vain viikonloppuna";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Vähän aurinkoa tänään. Parempi päivä: $dag." : "Vähän aurinkoa huomenna. Parempi päivä: $dag.";
  @override
  String batterijNietGerekend(String waar) => "Laskettu ilman kotiakkua. Onko sinulla sellainen? Lisää se kohdassa $waar.";
  @override
  String salderenZin(String plaats) =>
      "Paikassa $plaats sinulla on yleensä nettolaskutus: verkkoon syötetty vähennetään ostamastasi. Kellonaika vaikuttaa silloin laskuusi vähän.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Milloin haluat kuulla sen?';
  @override
  String get wanneerOchtend => 'Aamulla';
  @override
  String get wanneerAvond => 'Edellisenä iltana';
  @override
  String get wanneerMoment => 'Kun on aika';
  @override
  String get wanneerAllebei => 'Aamulla ja edellisenä iltana';
  @override
  String get wanneerMomentUitleg => 'Ilmoitus tulee, kun laite pitää käynnistää.';
  @override
  String get kanaalDag => 'Päiväilmoitus';
  @override
  String get kanaalDagUitleg => 'Paras hetki laitteillesi';
  @override
  String get stilVraag => 'Sovellus oli hetken hiljaa, koska et ollut avannut sitä. Olitko poissa?';
  @override
  String get stilTerug => 'Kyllä, olen palannut';
  @override
  String get stilGeen => 'Ei ilmoituksia, kiitos';
  @override
  String get ietsAnders => 'Jotain muuta?';
  @override
  String get balkonsetTelt => 'Myös parvekepaneeli lasketaan.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Vähän aurinkoa tänään. Edullista: $venster.' : 'Vähän aurinkoa huomenna. Edullista: $venster.';
  @override
  String get proefVoorbijGrijs => 'Kokeilusi on päättynyt. Tänään et menetä mitään: aurinkoa on vähän.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Aurinkoa $window.';
  @override
  String redenWisselend(String window) => 'Puolipilvistä: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Asetatko sen myöhemmin? Valitse asetus, jolla se käynnistyy noin klo $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Anna sen käynnistyä noin klo $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Et tiedä, millainen ajastin koneessasi on. Sovellus kertoo, mihin aikaan sen pitää käynnistyä.';
  @override
  String regelTimerAanname(String uren) =>
      'Sovellus olettaa ajastimen, joka ulottuu enintään $uren eteenpäin.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Lisää';
  @override
  String get grpPlaatsPanelen => 'Paikka ja paneelit';
  @override
  String get grpMeldingenThuis => 'Ilmoitukset ja koti';
  @override
  String get tipsTitel => 'Vinkit';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Täällä saat aurinkosähköstäsi enemmän kuin verkkosähkö maksaa. Silloin oma käyttö ei tuo rahaa. Siksi sovellus ei näytä summaa.';
  @override
  String get maandBlokken =>
      'Täällä hintasi riippuu siitä, paljonko sähköä käytät kuukaudessa, ei kellonajasta.';
  @override
  String get gratisTot24Kwh =>
      'Näinä tunteina enintään 24\u00A0kWh päivässä on ilmaista. Sen yli maksat muiden tuntien halvimman hinnan. Tarkista sopimuksesi.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Sinulla on vielä nettolaskutus vuoteen $jaar asti. Siihen asti ajankohta vaikuttaa laskuusi vain vähän. Sen jälkeen: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Sinulla on vielä nettolaskutus vuoteen $jaar asti. Kirjoita kohtaan ”$tariefTerugKort”, mitä sähkönmyyjäsi maksaa kilowattitunnilta verkkoon syöttämästäsi sähköstä. Se lasketaan vuodesta $jaar alkaen. Etkö tiedä? Jätä kenttä tyhjäksi.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} käytetty";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Siitä $kwh lisää ajankohdan ansiosta";
  @override
  String waaromGebruikt(String kwh) =>
      "Tämä käyttökerta kuluttaa $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Jos käynnistät sen nyt, se toimii kokonaan auringolla."
      : pct >= 50
          ? "Jos käynnistät sen nyt, se toimii enimmäkseen auringolla."
          : "Jos käynnistät sen nyt, se toimii osittain auringolla.";
  @override
  String get faqTitel =>
      "Usein kysytyt kysymykset";
  @override
  String get faqNietErbij =>
      "Eikö kysymystäsi ole tässä? Lähetä meille viesti.";
  @override
  String get faqAlleenEngels =>
      "Vastaukset ovat toistaiseksi englanniksi.";
  @override
  String get aannameThuis =>
      "Sovellus olettaa, että joku on päivisin kotona.";
  @override
  String kloptNietPad(String a, String b) =>
      "Eikö pidä paikkaansa? Muuta kohdassa $a → $b.";
  @override
  String get perWeekAanname =>
      "Nämä ovat tavallisia määriä; et ole syöttänyt niitä itse. Eikö pidä paikkaansa? Napauta ”$voorstelAanpassen”.";
  @override
  String get perWeekUitleg =>
      "Näiden määrien avulla sovellus valitsee kullekin laitteelle viikon aurinkoisimmat päivät. Tämän päivän suunnitelma ei muutu. Viiva (–) tarkoittaa: määrää ei vielä ole, joten laitteelle ei tule viikkoehdotusta.";
  @override
  String get tijdAanpassen =>
      "Muuta aikaa";
  @override
  String get anderMoment =>
      "Käynnistetty muuna aikana";
  @override
  String get anderMomentUitleg =>
      "Valitse aika. Sovellus laskee sen hetken auringon.";
  @override
  String dagMeesteZon(String venster) =>
      "Eniten aurinkoa noin $venster.";
  @override
  String get dagPlanKomt =>
      "Suunnitelma aikoineen tulee edellisenä päivänä kohtaan ”$morgen”.";
  @override
  String get zonKaartWaarom =>
      "Ilman paneeleja aurinko ei muuta laskuasi. Sovellus ei tiedä, sataako.";
  @override
  String get plaatsGeenPostcode =>
      "Postinumerolla ei voi hakea. Kirjoita paikkakuntasi tai lähellä olevan isomman paikkakunnan nimi.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: tasakatolla, vinossa telineellä. $dakPlatLiggend: paneelit ovat aivan vaakatasossa.";
  @override
  String widgetStart(String tijd) =>
      "alkaa klo $tijd";
  @override
  String get eenHuisgenoot =>
      "joku kotiväestäsi";
  @override
  String get terugOpDieTelefoon =>
      "Sen voi perua vain siinä puhelimessa.";
  @override
  String get zelfInvullen =>
      "Ei, täytän itse";
  @override
  String get proefAppleVraagt =>
      "Apple pyytää sinua sen jälkeen vahvistamaan maksuttoman oston. Et maksa mitään.";
  @override
  String proefStartIosLater(int dagen) =>
      "iPhonessa ja iPadissa aloitat kokeilun itse painikkeella ”${proefStartKnop(dagen)}” kohdassa $instellingen → $volledigTitel. Mitään ei koskaan veloiteta automaattisesti.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Kirjoita meille: $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Katso täysversio";
  @override
  String get typJePlaats =>
      "Kirjoita paikkakuntasi";
  @override
  String get geenGpsRegel =>
      "Sovellus ei kysy sijaintiasi. Kirjoita vain paikkakuntasi.";
  @override
  String get huisgenootStart =>
      "Käyttääkö joku kotiväestä jo SunMomentia? Skannaa tai liitä koodi";
  @override
  String get huisgenootStartGeen =>
      "Yhteys on muodostettu. Kotiväkesi asetukset eivät ole vielä täällä. Vastaa kysymyksiin tässä.";
  @override
  String get huisgenootStartOffline =>
      "Ei internetyhteyttä. Yritä myöhemmin uudelleen tai vastaa kysymyksiin itse.";
  @override
  String herinnerMeOm(String tijd) =>
      "Muistuta minua klo $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "Saat ilmoituksen klo $tijd.";
  @override
  String get gewoneDagLabel =>
      "Ei sääennustetta: tämä on tavallinen päivä tähän aikaan vuodesta.";
  @override
  String get verwachtingTeOud =>
      "Viimeisin sääennusteesi on yli kolme päivää vanha, joten sitä ei enää käytetä.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Ajastimeen $uren · valmis noin klo $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Ajastimeen $uren · käynnistyy noin klo $tijd";
  @override
  String get andersMenu =>
      "Muu aika";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Ei ilmoitusta tänään: niin kuuluukin. Kun on tarpeeksi aurinkoa, sovellus ilmoittaa taas."
          : "Ei ilmoitusta tänään: niin kuuluukin. Sovellus ilmoittaa taas ensimmäisenä päivänä, jolloin on tarpeeksi aurinkoa. Ennusteen mukaan: $dag.";
  @override
  String get exportWeetJe =>
      "Tiedätkö, paljonko sähköä syötit verkkoon viime vuonna? Silloin sovellus laskee tarkemmin.";
  @override
  String get invullen =>
      "Täytä";
  @override
  String get welkomKlein =>
      "Ei tiliä · muutama lyhyt kysymys";
  @override
  String get instellingenBewaard =>
      "Asetuksesi on tallennettu.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Näihin aikoihin paneeleihisi paistaa paljon aurinkoa. Silloin tämä käyttökerta toimii ${bijnaAlles ? 'lähes kokonaan' : 'suurelta osin'} omalla sähkölläsi.";
  @override
  String dagKortTegel(DayVerdict v) => switch (v) {
        // Review 9 #6 (R9B): no soft hyphens (Flutter draws no hyphen).
        DayVerdict.wisselend => 'vaihteleva',
        _ => dagKort(v),
      };
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Kaipaan (laita x hakasulkeisiin):\n[ ] tuntihintoja omassa maassani\n[ ] kotiakun lataamista verkosta\n[ ] jotain muuta:\n";
  @override
  String get huisNogEenTelefoon =>
      "Yhdistä toinen puhelin";
  @override
  String get huisWatGedeeld =>
      "Mitä jaetaan?";
  @override
  String get huisTelefoonNaam =>
      "Mikä tämän puhelimen nimi on?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Vain kotiväkesi näkee tämän nimen. Esimerkiksi: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Yhdistetty: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Vielä tehtävää tässä puhelimessa";
  @override
  String get nieuweTelefoonUitleg =>
      "Muutama asia ei siirry tiedoston mukana. Hoida ne tässä.";
  @override
  String get nieuweTelefoonHuis =>
      "Oliko kotiväkesi yhdistetty? Katkaise ensin vanhan puhelimen yhteys, jos se vielä onnistuu. Yhdistä sitten tämä puhelin uudelleen.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Yhdistä tämä puhelin";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "${datumKort(eind)} alkaen saat vähemmän sähköstä, jonka syötät verkkoon. Silloin tämä sovellus auttaa sinua eniten.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "Sähkö on ${isToday ? 'tänään' : 'huomenna'} $venster paljon tavallista kalliimpaa.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Tänään' : 'Huomenna'} ajankohdalla on vain vähän väliä.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Klo $van–$tot verkkoon syöttäminen maksaa sinulle rahaa. Käytä silloin itse niin paljon kuin voit.";
  @override
  String get uurWilIk =>
      "Kerro, että haluat tämän";
  @override
  String get contractCheckAuto =>
      "Autoa ei ole laskettu mukaan. Sinun kohdallasi sillä on luultavasti suurin merkitys.";
  @override
  String get contractCheckGroot =>
      "Kotiakkua ja lämpöpumppua ei lasketa mukaan. Tulos koskee vain pesukonetta, astianpesukonetta ja kuivausrumpua.";
  @override
  String get tariefStaatOp =>
      "Löytyy vuosilaskustasi.";
  @override
  String tariefResultaat(String gap) =>
      "Oma käyttö on nyt ${approx(gap)} kilowattitunnilta arvokkaampaa kuin verkkoon syöttäminen.";
  @override
  String get exportPerUur =>
      "Myyntihintani vaihtelee tunneittain";
  @override
  String get exportPerUurUitleg =>
      "Sovellus laskee silloin tunneittain pörssihinnalla. Sähkönmyyjäsi maksuja tai lisiä sovellus ei tunne: summa on arvio. Saatko myymästäsi sähköstä kiinteän hinnan? Jätä tämä silloin pois päältä.";
  @override
  String get uurTerugGeenBedrag =>
      "Saat verkkoon syöttämästäsi sähköstä joka tunti eri hinnan. Sovellus voi laskea summan vain tälle päivälle, tämän päivän hinnoilla ja omalla kWh-hinnallasi. Siksi näet tässä kilowattitunnit etkä summaa.";
  @override
  String somUurTerug(String gap) =>
      "Saat verkkoon syöttämästäsi sähköstä joka tunti eri hinnan. Sovellus vertaa tavalliseen kellonaikaan: oma hintasi päivän keskiarvona miinus pörssihinta aurinkoisina tunteina, painotettuna sen mukaan, paljonko aurinkoa silloin on. Tänään se on $gap kilowattitunnilta. Sähkönmyyjäsi maksuja verkkoon syöttämisestä sovellus ei tunne.";
  @override
  String get tariefKostenHoe =>
      "Miten myyntimaksusi lasketaan?";
  @override
  String get tariefKostenPerKwh =>
      "Kilowattitunnilta";
  @override
  String get tariefKostenVast =>
      "Kiinteä summa kuukaudessa tai portaittain";
  @override
  String get tariefKostenVastUitleg =>
      "Kiinteää summaa sovellus ei laske mukaan käyttökertaa kohti: yksi pesu auringolla ei muuta sitä. Jos syötät vähemmän, voit kuitenkin päästä alempaan portaaseen.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Loput (${approxKwh(kwh)}) tulee verkosta." : "Loput (${approxKwh(kwh)}): klo $from–$to.";
  @override
  String get autoOp1FaseMeer =>
      "1-vaiheisena katoltasi tulee enemmän.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Auto: ${today ? 'tänään' : 'huomenna'} aurinkoa jää yli vain vähän. Pitääkö silti ladata? Eniten aurinkoa on klo $from–$to.";
  @override
  String get ampMinUitleg =>
      "Etkö voi laskea latausvirtaa? Valitse silloin sama kuin yllä.";
  @override
  String get autoDeelsNet =>
      "Osa tulee verkosta.";
  @override
  String get autoZelf =>
      "Kyllä, latausasemani hoitaa sen itse";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Lämmin vesi: aseta lämpöpumpun käyttövesiohjelma välille $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Sovelluksen valitsema: päivänä, jolle on ennuste, lämpötila ratkaisee. 18\u00A0°C:sta alkaen sovellus ei laske mitään, pakkasella koko tehon ja siltä väliltä osan.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Onko auto sittenkin kotona? Silloin klo $from–$to, $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Akkusi: tänä iltana ${approxKwh(kwh)}${ochtend ? ', riittää aamuun' : tot == null ? '' : ', riittää noin klo $tot asti'}";
  @override
  String accuVolRond(String tijd) =>
      "Akkusi on täynnä noin klo $tijd. Sen jälkeen aurinkosähkösi menee verkkoon: se on paras hetki laitteillesi.";
  @override
  String get accuVangtAlles =>
      "Akkusi ei täyty ja ottaa kaiken talteen. Silloin kellonajalla on vähän väliä.";
  @override
  String accuNietVol(String kwh) =>
      "Akkusi ei täyty: aurinkosi lataa siihen ${approxKwh(kwh)}. Se, mitä käytät päivällä, tulee suoraan katoltasi.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Auto ja lämminvesivaraaja ottavat ensin ${approxKwh(kwh)} aurinkosähköä. Se ei mene akkuusi."
          : car
              ? "Auto ottaa ensin ${approxKwh(kwh)} aurinkosähköä. Se ei mene akkuusi."
              : "Lämminvesivaraaja ottaa ensin ${approxKwh(kwh)} aurinkosähköä. Se ei mene akkuusi.";
  @override
  String get omvormerGrens =>
      "Invertterisi antaa enintään";
  @override
  String get omvormerGrensUitleg =>
      "Tyhjä = ei rajaa. Teho lukee invertterissä tai sen sovelluksessa.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Se on paljon enemmän kuin paneelisi yhteensä ($panels). Onko luku oikein? Kirjoitusvirhe vaikuttaa jokaiseen ennusteeseen.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Se on paljon vähemmän kuin paneelisi yhteensä ($panels). Onko luku oikein? Sovellus ei silloin laske aurinkoisena päivänä enempää.";
  @override
  String get basisVerbruik =>
      "Kotisi kuluttaa aina noin";
  @override
  String leegIsAanname(String v) =>
      "Tyhjä = $v (sovelluksen valitsema).";
  @override
  String get avondVerbruik =>
      "Kotisi kuluttaa illalla noin";
  @override
  String get boilerVermogen =>
      "Varaajasi teho";
  @override
  String get ogWegVerbruik =>
      "Kun olen poissa, päivässä";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Klo $van–$tot sarjasi tuottaa ${approx(watt)} enemmän kuin kotisi kuluttaa. Hyvä hetki: lataamiseen tai laitteelle, joka vie enintään $watt.";
  @override
  String get balkonAllesZelf =>
      "Sen, mitä sarjasi tänään tuottaa, kotisi käyttää jo itse (jääkaappi, reititin). Sinun ei tarvitse suunnitella mitään.";
  @override
  String get aannamesTitel =>
      "Millä sovellus laskee?";
  @override
  String get aannameEigen =>
      "Sovelluksen valitsema";
  @override
  String get aannameZelf =>
      "Täytetty";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Kotisi ilman laitteita: $thuis, kun joku on kotona, $weg, kun kukaan ei ole kotona, ja yöllä.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Invertteri: rajaa ei ole täytetty. Sovellus laskee paneeliesi teholla." : "Invertteri: enintään $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Paneeliesi sähköstä ${percent(pct)} häviää kaapeleissa, invertterissä ja paneelien lian takia. Se on PVGIS:n (Euroopan komissio) oletusarvo.";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Varaaja: $kw kW, $duur päivässä.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Parvekepaneeli: tehoa ei ole täytetty. Sovellus laskee teholla $watt. Se on parvekepaneelien raja, ei oman laitteistosi teho."
          : "Parvekepaneeli: enintään $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Täällä sarjasi saa tuottaa yhteensä enintään $watts wattia.";
  @override
  String get stekkerRegelsVerschilt =>
      "Sallittu teho ja se, saatko kytkeä sen itse, vaihtelevat maittain.";
  @override
  String get stekkerRegelsKnop =>
      "Katso asuinpaikkasi säännöt";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Parvekepaneeli: tehoa ei ole täytetty. Sovellus laskee teholla $watt${usual ? ', joka on tavallinen koko' : ''}. Sallittu wattimäärä vaihtelee maittain.";
  @override
  String get aannameBron =>
      "Luku, jolla on lähde";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Kotona päivällä: ${overdag == null ? 'vaihtelee päivittäin' : overdag ? 'kyllä' : 'ei'}.${terug == null ? '' : " Taas kotona noin $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Sovellus laskee yhden astianpesukoneen pesun noin $kwh\u00A0kWh:ksi.";
  @override
  String kwhDroger(String kwh) =>
      "Sovellus laskee yhden kuivausrummun kuivauksen noin $kwh\u00A0kWh:ksi.";
  @override
  String get linkNietOpen =>
      "Linkki ei auennut. Osoite on nyt leikepöydälläsi.";
  @override
  String get controleTitel =>
      "Näin tarkistat itse";
  @override
  String get controleOpbrengst =>
      "Päivän tuotto: vertaa invertterisi sovellukseen.";
  @override
  String get controleNet =>
      "Vähemmän syöttöä verkkoon: katso mittarisi lukemaa.";
  @override
  String get controleBesparing =>
      "Säästö: se on arvio. Sitä ei voi mitata.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Se, mitä muutat täällä, tallentuu heti.';
  @override
  String get planVerandertVraag =>
      'Suunnitelmasi muuttuu. Jatketaanko?';
  @override
  String get doorgaanKnop =>
      'Jatka';
  @override
  String gewijzigd(String wat) =>
      'Muutettu: $wat';
  @override
  String get ongedaanGemaakt =>
      'Kumottu.';
  @override
  String get paneelMinder =>
      'Yksi paneeli vähemmän';
  @override
  String get paneelMeer =>
      'Yksi paneeli lisää';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: kerran vähemmän viikossa';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: kerran enemmän viikossa';
  @override
  String get anderDakVraag =>
      'Myös toinen katto?';
  @override
  String get anderDakJa =>
      'Kyllä, toinen katto';
  @override
  String get zelfdePanelen =>
      'Ei, samat paneelit';
  @override
  String get vorigeInstellingenTerug =>
      'Palauta aiemmat asetukset';
  @override
  String get vorigeInstellingenUitleg =>
      'Saat takaisin asetukset, jotka sinulla oli ennen kopiointia. Tämä onnistuu 24 tunnin ajan.';
  @override
  String get terugzetten =>
      'Palauta';
  @override
  String get allesWissen =>
      'Poista kaikki ja aloita alusta';
  @override
  String get nietAllesGewist =>
      'Kaikkea ei voitu poistaa. Yritä uudelleen.';
  @override
  String get allesWissenUitleg =>
      'Asetuksesi ja säästösi poistuvat tästä puhelimesta. Ostoksesi säilyy.';
  @override
  String get wissenKnop =>
      'Poista';
  @override
  String get nlVoorlichting =>
      'hollantilainen kuluttajaneuvonta';
  @override
  String get woordenlijstTitel =>
      'Sanasto';
  @override
  String get paarDagenWeg =>
      'Olen poissa muutaman päivän…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Nettolaskutus',
            'Verkkoon syöttämäsi sähkö vähennetään verkosta ottamastasi sähköstä.'),
        ('Myyntimaksu',
            'Kulut, jotka sähkönmyyjäsi perii verkkoon syöttämästäsi sähköstä.'),
        ('Wp ja kWp',
            'Huipputeho: paljonko aurinkopaneeli tuottaa vakiotestissä kirkkaassa auringossa (1\u00A0000\u00A0W/m², 25\u00A0°C). Ulkona se on yleensä vähän vähemmän, kylmänä ja kirkkaana päivänä joskus enemmän. 1\u00A0kWp on 1\u00A0000\u00A0Wp.'),
        ('Invertteri',
            'Vaihtosuuntaaja: laite, joka muuttaa paneelien tasasähkön kodin vaihtosähköksi.'),
        ('Tehomaksu',
            'Maksat myös suurimmasta hetkellisestä kulutustehostasi, et vain kokonaismäärästä.'),
        ('Pörssisähkösopimus',
            'Sähkösi hinta muuttuu tunneittain tai varteittain sähköpörssin hinnan mukaan.'),
        ('Myyntihinta',
            'Mitä saat jokaisesta verkkoon syöttämästäsi kilowattitunnista.'),
        ('Käyttökerta',
            'Yksi kerta, kun laite käy, esimerkiksi yksi pyykinpesu.'),
        ('Oma aurinko',
            'Omien paneeliesi sähkö, jonka käytät heti itse.'),
        ('Pörssihinta',
            'Sähkön hinta sähköpörssissä ilman veroja ja sähkönmyyjäsi kuluja.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Aurinko on palannut';
  @override
  String get meldingenUit => 'Ilmoitukset ovat pois päältä';
  @override
  String get hulpTandwiel =>
      '”Asetukset” tarkoittaa tässä puhelimen asetuksia (hammasratas), ei SunMomentin asetuksia.';
  @override
  String get hulpLaatZien =>
      'Eikö onnistu? Näytä tämä näyttö jollekulle, joka auttaa sinua.';
  @override
  String get hulpAndereTelefoons => 'Muut puhelimet';
  @override
  String get testNietGezien => 'Etkö nähnyt sitä?';
  @override
  String get watTeldeMee => 'Mitä laskettiin mukaan';
  @override
  String get weggehaald => 'Poistettu';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} ${balkon ? 'parvekepaneelistasi' : 'katoltasi'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} lisää ${balkon ? 'parvekepaneelistasi' : 'omalta katoltasi'} tämän ajankohdan ansiosta";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Tämä käyttökerta saa ${approxKwh(kwh)} ${balkon ? 'parvekepaneelistasi' : 'katoltasi'}: ${approxPercent(pct)} siitä, mitä se kuluttaa.";
  @override
  String waaromTijdstip(String kwh) =>
      "Ero, ${approxKwh(kwh)}, tulee lisää ajankohdan ansiosta. Se lasketaan säästöksi.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Nämä käyttökerrat käyttävät ${approxKwh(kwh)} niistä ${withKwh(over)}, jotka jäävät yli.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Odotettu ${isToday ? 'tänään' : 'huomenna'}: ${approxKwh(kwh)} parvekepaneelistasi";
  @override
  String get batterijNietOplost =>
      "Tätä akkusi ei ratkaise: kun se on täynnä, loput menee verkkoon. Harmaana päivänä se ei täyty; silloin suora aurinko ratkaisee. Ja raskas käyttökerta illalla tyhjentää sen ennen yötä.";
  @override
  String get batterijNetLaden =>
      "Sovellus ei vielä laske lataamista verkosta.";
  @override
  String get batterijNetLadenStand =>
      "Latautuuko se yöllä verkosta? Kirjoita silloin aamulla, kuinka täynnä se on, kohtaan ”$accuStandVraag”.";
  @override
  String get accuBruikbaarHulp =>
      "Akun sovelluksessa tätä kutsutaan usein reserviksi. Reservi ${percent(10)}? Valitse ${percent(90)}. Onko koko jo käytettävä osa? Valitse ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Lisää akustasi";
  @override
  String get onlineThuisnetwerk =>
      "Sovellus lukee yhdistetyt laitteesi omassa kotiverkossasi, kun sovellus on auki. Se ei kulje internetin kautta. Siksi sitä ei ole tässä luettelossa.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "akku" : "akku ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "tyhjä";
  @override
  String ogTegelLaagst(int pct) =>
      "alin ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "noin klo $tijd";
  @override
  String ogRendement(int pct) =>
      "Siitä, mitä akkuun menee, noin ${percent(pct)} tulee takaisin. Luku on peräisin yhdeltä litiumakkujen valmistajalta (Tesla Powerwall 3, tekniset tiedot 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Lyijyakkuusi menevästä energiasta noin ${percent(pct)} tulee takaisin. Luku on Yhdysvaltain energiaministeriön tutkimuksesta (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Sovelluksen valitsema: ilman aurinkoa talosi käyttää illalla $avondKw\u00A0kW ja yöllä $nachtKw\u00A0kW.${warmtepompKw == null ? '' : " Lämpöpumppusi lasketaan mukaan myös auringon jälkeen: noin $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Kotiakun kanssa säästöksi lasketaan se, minkä verran talosi ottaa verkosta vähemmän kuin jos käyttökerta olisi tavalliseen aikaan (aloitus välillä $van–$tot). Sovellus laskee sen puolen tunnin välein, akku mukana.";
  @override
  String get geldBatterijOnbekend =>
      "Sinulla on kotiakku, mutta sovellus ei tiedä sen kokoa. Siksi tässä ei ole summaa. Anna koko kohdassa $instellingen → $grpPlaatsPanelen → $grpDak, niin sovellus laskee akkusi mukaan.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Ei tarvitse";
  @override
  String timerZetVanaf(String tijd) =>
      "Aseta ajastin klo $tijd alkaen.";
  @override
  String nuNietsMelding(String tijd) =>
      "Nyt ei tarvitse tehdä mitään. Saat ilmoituksen klo $tijd.";
  @override
  String get landGewijzigdPrijzen =>
      "Maa vaihdettu. Hintasi poistettiin.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Tätä käännöstä ei ole vielä tarkistettu. Huomasitko virheen? Kerro siitä.';
  @override
  String get nogNietNagekeken => 'ei vielä tarkistettu';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Kaikki mukaan lukien maksat silloin keskimäärin $prijs/kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Kaikki mukaan lukien saat silloin rahaa: keskimäärin $prijs/kWh.";
  @override
  String get autoNaApparaten =>
      "Aloita lataus, kun muut laitteesi ovat valmiita, ei samaan aikaan.";
  @override
  String get uurprijsGeenBedrag =>
      "Tuntihinnoilla kWh on joka tunti eri arvoinen. Sovellus ei vielä tunne niitä hintoja paikkakunnallesi. Siksi näet kWh:t etkä summaa.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Hintasi käyttökerran aikana, kaikki mukaan lukien: keskimäärin $prijs/kWh. Tavallisena hetkenä ($van–$tot) sinä päivänä: keskimäärin $gewoon.";
  @override
  String get tipEigenDroger =>
      "Laskettu omalla kuivausrummullasi (katso $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Jos sinulla on paneelit, sovellus suunnittelee oman aurinkosi mukaan: aurinkoisina tunteina oma sähkösi on halvinta. Harmaina päivinä katso sähkönmyyjäsi sovelluksesta.";
  @override
  String get uurGeenLeverancier =>
      "Katso halvat tunnit sähkönmyyjäsi sovelluksesta.";
  @override
  String get uurKiesZelf =>
      "Valitse halvat tuntisi itse";
  @override
  String get salderenGestoptTitel =>
      "Nettolaskutus on päättynyt";
  @override
  String get salderenGestoptTekst =>
      "Itse käyttämäsi aurinkosähkö on nyt arvokkaampaa kuin myymäsi sähkö. Syötä uusi myyntihintasi ja myyntimaksusi, niin summa on oikein.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Kokeilusi päivät, joina sovelluksella oli sinulle suunnitelma: $dagen. Et ole vielä merkinnyt yhtään käyttökertaa. Siksi säästöä ei ole laskettu.";
  @override
  String get nooitVanzelf =>
      "Sinun ei tarvitse tehdä mitään. Mitään ei koskaan veloiteta automaattisesti.";
  @override
  String get koopGratisDal =>
      "Ilmaiseksi näet edelleen päivän halvat tunnit.";
  @override
  String koopVia(String winkel) =>
      "Maksat vain kerran, ja $winkel hoitaa maksun. Ei toistuvia maksuja.";
  @override
  String get proefWinkelWeg =>
      "App Store ei juuri nyt vastaa. Siksi kokeilu ei voi vielä alkaa. Tarkista, että sinulla on verkkoyhteys ja että olet kirjautunut App Storeen.";
  @override
  String get herstelNogNiets =>
      "Ostoa ei vielä löytynyt. Yritä uudelleen minuutin kuluttua. Tarkista myös, että olet kirjautunut tilillä, jolla ostit.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Mitkä laitteet, ja millainen ajastin?";
  @override
  String get toonMijnPlan =>
      "Näytä suunnitelmani";
  @override
  String get timerKlaarOverUitleg =>
      "Valitset, monenko tunnin kuluttua ohjelma on valmis.";
  @override
  String get timerStartOverUitleg =>
      "Valitset, monenko tunnin kuluttua ohjelma alkaa (viivästetty käynnistys).";
  @override
  String get timerEindtijdUitleg =>
      "Valitset kellonajan, jolloin ohjelma on valmis.";
  @override
  String get timerGeenUitleg =>
      "Käynnistät koneen itse. Sovellus kertoo, milloin.";
  @override
  String get timerHulpKnop =>
      "Miten näen sen koneestani?";
  @override
  String get timerHulpTitel =>
      "Miten asetan ajastimen?";
  @override
  List<String> get timerHulpStappen => [
        "Täytä kone ja valitse ohjelma.",
        "Paina pienen kellon painiketta, kunnes luku on sama kuin sovelluksessa.",
        "Paina käynnistystä. Kone odottaa ja alkaa itsestään. Napauta sitten sovelluksessa ”$timerGezet”.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Näin tunnistat sen: et voi valita ohjelmaa lyhyempää aikaa. Jos valitset 3 tuntia, ohjelma on valmis 3 tunnin kuluttua.";
  @override
  String get timerHerkenStartOver =>
      "Näin tunnistat sen: voitko valita ohjelmaa lyhyemmän ajan, esimerkiksi 1 tunnin? Silloin sinulla on tämä ajastin. Jos valitset 3 tuntia, ohjelma alkaa 3 tunnin kuluttua.";
  @override
  String get timerHulpMerk =>
      "Jokainen merkki käyttää omaa nimeään: viivästetty käynnistys, valmistumisaika, valmis ajan kuluttua. Etkö ole varma? Katso koneesi käyttöohjeesta.";
  @override
  String get zoLaten =>
      "Jätä näin";
  @override
  String get geenMeldingen =>
      "Ei ilmoituksia";
  @override
  String get meldingenLaterAan =>
      "Voit aina ottaa ne käyttöön kohdasta $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Haluatko tästä ilmoituksen aamuisin?";
  @override
  String get plaatsTypHint =>
      "Kirjoita ensimmäiset kirjaimet";
  @override
  String get plaatsNietGevonden =>
      "Eikö kyläsi ole luettelossa? Valitse lähin isompi paikkakunta. Se riittää.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: tänä iltana ei tarvitse tehdä mitään. Aseta ajastin huomenna aamulla.';
  @override
  String get testMeldingKnop => 'Lähetä koeilmoitus';
  @override
  String testMeldingTitel(String titel) => 'Esimerkki: $titel';
  @override
  String get testMeldingUitleg =>
      'Tämä on koe: tältä aamuilmoituksesi näyttää.';
  @override
  String get testMeldingGestuurd =>
      'Koeilmoitus lähetetty. Etkö näe sitä? Katso ”$hulpMelding”.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Koeilmoitusta ei voitu lähettää.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Kotona ja poissa";
  @override
  String get stilleUrenTitel =>
      "Ei suunnittelua, kun nukut";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Klo $from–$to.";
  @override
  String get thuisKortIemand =>
      "Päivällä joku kotona";
  @override
  String get thuisKortWeg =>
      "Päivällä ei ketään kotona";
  @override
  String thuisKortVanaf(String tijd) =>
      "Kotona klo $tijd alkaen";
  @override
  String get thuisKortPerDag =>
      "Viikonpäivittäin eri";
  @override
  String get stilleUrenAanKort =>
      "ei unen aikana";
  @override
  String wegKort(String datum) =>
      "poissa $datum asti";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · myynti $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · myynti $back · maksu $cost";
  @override
  String warmtepompKort(String kw) =>
      "Lämpöpumppu: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "Tanskassa sovellus lisää itse verkkoyhtiösi siirtomaksun jokaiselle tunnille. Älä syötä sitä tähän.";
  @override
  String get allInNettariefKies =>
      "Tanskassa sovellus lisää verkkoyhtiösi siirtomaksun jokaiselle tunnille. Valitse ensin verkkoyhtiösi kohdassa $instellingen → $stroomEnPrijs. Siihen asti et näe summia.";
  @override
  String get meldingOplossen =>
      "Korjaa";
  @override
  String get batterijVooraf =>
      "Puhelimesi rajoittaa tämän sovelluksen akun käyttöä. Ilmoitus voi silloin tulla myöhässä tai jäädä tulematta. Aseta sovelluksen akun käyttö tilaan ”Rajoittamaton”.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Voit aloittaa kokeilun myös myöhemmin, kun aurinko palaa.${zon ? ' Siihen asti näet päivän aurinkoisimman hetken ilmaiseksi.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "$dagen päivän kokeilussasi ei ole vielä laskettu yhtään käyttökertaa tai vinkkiä: aurinkoa oli vähän.";
  @override
  String proefNietsGeteld(int dagen) =>
      "$dagen päivän kokeilussasi ei ole vielä laskettu yhtään käyttökertaa tai vinkkiä.";
  @override
  String get thuisWisselt =>
      "Vaihtelee päivittäin";
  @override
  String get thuisWisseltDagen =>
      "Napauta päiviä, jolloin joku on kotona päivällä.";
  @override
  String get thuisWisseltMeer =>
      "Oman kellonajan jokaiselle päivälle valitset kohdassa $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Mieluummin ei yöllä?";
  @override
  String get nieuwTijden =>
      "Sovellus valitsee aloitusajat nyt tarkemmin. Ne voivat siksi poiketa siitä, mihin olet tottunut.";
  @override
  String get nieuwOverdagWeg =>
      "Eikö kukaan ole kotona päivällä? Sovellus kertoo nyt, mitä kannattaa tehdä ennen lähtöä ja mitä kotiin tullessa.";
  @override
  String get nieuwAutoZon =>
      "Autosi saa nyt useammin latausajan omasta auringosta.";
  @override
  String get nieuwLangApparaat =>
      "Uima-altaan pumppu tai muu tuntikausia käyvä laite saa nyt aurinkoisimmat tunnit.";
  @override
  String get nieuwTimerStap =>
      "Eteneekö ajastimesi 2 tai 3 tunnin askelin? Voit nyt merkitä sen laitteidesi kohdalle. Silloin neuvo sopii ajastimeesi.";
  @override
  String get nieuwKoppelenZon =>
      "Uutta: yhdistä mittari, invertteri tai kotiakku, yleensä omaan wifiisi. Silloin sovellus näyttää, mitä paneelisi juuri nyt oikeasti tuottavat ja mitä jää yli.";
  @override
  String get nieuwKoppelenAccu =>
      "Uutta: yhdistä invertteri tai akku, yleensä omaan wifiisi. Silloin sovellus näyttää, kuinka täynnä akkusi juuri nyt oikeasti on ja mitä paneelisi tuottavat.";
  @override
  String get nieuwKoppelenMeter =>
      "Uutta: yhdistä älymittari omaan wifiisi. Silloin sovellus näyttää, mitä kotisi ottaa juuri nyt verkosta. Vain luku, vain kotona.";
  @override
  String get nieuwGrafieken =>
      "Uutta kohdassa ”$meerKnop”: $grafiekTitel. Siellä näet, mitä yhdistetyt laitteesi ovat mitanneet, myös päivittäin.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Uutta kohdassa ”$meerKnop”: $grafiekTitel. Siellä näet tämän päivän sähkön hinnat ja huomisen, heti kun ne tiedetään.";
  @override
  String get nieuwHuisgenoten =>
      "Kotiväki yhdistetään nyt kutsulla, joka toimii 10 minuuttia. Jo yhdistetty puhelin hyväksyy uuden. Sen jälkeen jaatte myös yhdistetyt laitteet ja niiden mittaukset.";
  @override
  String get nieuwSleutels =>
      "Uutta: laiteavaimet voivat mennä varmuuskopioosi, salattuina salalauseella, jonka vain sinä tiedät. Silloin sinun ei tarvitse yhdistää laitteitasi uudelleen uudessa puhelimessa.";
  @override
  String get nieuwJapan =>
      "Uutta Japanissa: sovellus tuntee nyt alueesi JEPX-sähkön hinnat. Muuttuuko hintasi joka tunti? Valitse silloin ”$contractUur”.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Kuinka suuri kotiakkusi on?";
  @override
  String get accuWeetNiet =>
      "En tiedä";
  @override
  String get accuZonderGrootte =>
      "Ilman kokoa sovellus ei arvioi iltaa. Koko löytyy akun sovelluksesta tai ohjeesta.";
  @override
  String get accuHint =>
      "Täytä koko, niin sovellus arvioi illan.";
  @override
  String get accuBruikbaar =>
      "Käytettävä osa";
  @override
  String get accuRendement => "Latauksen ja purun hyötysuhde (tuotekortista)";
  @override
  String get accuVermogen =>
      "Lataus ja purku, enintään";
  @override
  String accuStandaard(String v) =>
      "Etkö tiedä? Jätä näin: sovellus laskee silloin arvolla $v.";
  @override
  String get accuStandVraag =>
      "Kuinka täynnä se on nyt?";
  @override
  String accuStand(int pct, String tijd) =>
      "Varaus: ${percent(pct)} (klo $tijd). Sovellus laskee siitä eteenpäin.";
  @override
  String get accuUitlegTitel =>
      "Näin sovellus arvioi akkusi";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Sovellus laskee puolen tunnin välein.\n\nAkku latautuu vain aurinkosähköllä, jota talosi ja suunnitellut laitteet eivät käytä, eikä nopeammin kuin asetit. Ilman aurinkoa se antaa sähköä talollesi: illalla $avondKw\u00A0kW, yöllä $nachtKw\u00A0kW (sovelluksen valitsema). Siitä, mitä akkuun menee, noin ${percent(rt)} tulee takaisin. Luku on yhdeltä valmistajalta (Tesla Powerwall 3, tekninen tietolehti 2023); oma akkusi voi poiketa. Jos sovellus ei tiedä varausta, se käyttää eilistä arviota, muuten: tyhjä keskiyöllä. Kaikki on arviota.";
  @override
  String accuTot(String tijd) =>
      "Riittää noin klo $tijd asti.";
  @override
  String get accuTotOchtend =>
      "Riittää aamuun asti.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: tänä iltana akusta, klo $tijd alkaen";
  @override
  String accuAuto(String kwh) =>
      "Arvio: noin $kwh\u00A0kWh akustasi. Minkä auto ottaa, sitä talosi ei saa yöllä.";
  @override
  String accuWhyStartStand(String kwh) =>
      "Keskiyöllä siinä oli noin $kwh\u00A0kWh: antamastasi varauksesta.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "Keskiyöllä siinä oli noin $kwh\u00A0kWh: eilinen arvio.";
  @override
  String get accuWhyStartLeeg =>
      "Emme tiedä, kuinka täynnä se oli: oletamme, että se oli tyhjä keskiyöllä.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Akkusi: $kwh\u00A0kWh, ${percent(pct)} käytettävissä, lataus ja purku enintään $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Aurinko lataa sitä tänään noin $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Auringon jälkeen talosi käyttää siitä noin $kwh\u00A0kWh (jääkaappi, valot).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: noin $kwh\u00A0kWh akustasi.";
  @override
  String accuOverzicht(String kwh) =>
      "Akustasi laitteillesi: noin $kwh\u00A0kWh omaa aurinkosähköä (arvio).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Jää tänään pois suunnitelmasta ja ilmoituksista.';
  @override
  String get alGedaanUitleg =>
      'Ei lasketa säästöksi.';
  @override
  String get alGedaan =>
      'Jo tehty';
  @override
  String get alGedaanNietGeteld =>
      'Jo tehty. Ei lasketa säästöksi.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: ei mahdu tänään. Et halua mitään suunniteltua välille $van–$tot.'
          : '$naam: ei mahdu huomenna. Et halua mitään suunniteltua välille $van–$tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: tänään kukaan ei ole kotona käynnistämässä sitä.'
          : '$naam: huomenna kukaan ei ole kotona käynnistämässä sitä.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: ei mahdu tänään päivällä halpoihin tunteihin. Käynnistä silloin, kun sinulle sopii."
          : "$naam: ei mahdu huomenna päivällä halpoihin tunteihin. Käynnistä silloin, kun sinulle sopii.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: tänään ei hetkeä kalliiden tuntien ulkopuolella.'
          : '$naam: huomenna ei hetkeä kalliiden tuntien ulkopuolella.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? '3-vaiheisena aurinkoa jää tänään liian vähän: siihen tarvitaan vähintään $kw.'
          : '3-vaiheisena aurinkoa jää huomenna liian vähän: siihen tarvitaan vähintään $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      '1-vaiheisena se onnistuu klo $van–$tot, jos latausasema tai auto sen sallii.';
  @override
  String widgetKlaar(String tijd) =>
      'valmis klo $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: sen verran se voi säästää. Mitä se säästää sinulle, näet muutaman viikon päästä kohdasta ”$overzichtTitel”.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Kokeilusi on alkanut';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Sovellus voi nyt todella auttaa sinua. Siksi ilmainen $dagen päivän kokeilusi alkaa tänään. Halusitko vain kokeilla? Palauta asetuksesi ($pad) $proberen päivän kuluessa, niin tätä kokeilua ei lasketa. Tämä onnistuu kerran.';
  @override
  String avondNachtStil(String van, String tot) =>
      '”$stilleUrenTitel” on päällä ($van\u2060–\u2060$tot). Siksi tätä ilmoitusta ei tule: sovellus ei silloin suunnittele mitään yölle.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      '”$stilleUrenTitel” on päällä ($van\u2060–\u2060$tot). Tämä ilmoitus tulee vain halvasta yöstä näiden tuntien ulkopuolella.';
  @override
  String get stilleUrenAuto => 'Ei koske autoa: se latautuu äänettömästi.';
  @override
  String get autoBoilerWarmtepompTitel => 'Auto, lämminvesivaraaja ja lämpöpumppu';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Lämpöpumppusi käyttää tänään itse auringon (${approx('$kw\u00A0kW')}). Laitteillesi jää liian vähän.'
          : 'Lämpöpumppusi käyttää huomenna itse auringon (${approx('$kw\u00A0kW')}). Laitteillesi jää liian vähän.')
      : 'Lämpöpumppusi käyttää päivällä ${approx('$kw\u00A0kW')} auringosta. Ajat ottavat sen huomioon.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Ei päivitetty: nyt on käytössä toinen talo.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Tämä yhteys kuuluu kohteeseen ”$naam”. Sovellus jakaa kerrat ja asetukset vain, kun se talo on käytössä.";
  @override
  String get huisAlleenZon =>
      "Vain aurinkosähköllä tehdyt kerrat lasketaan. Myös muu kotiväki näkee ”Jo tehty”, vain tänään. ”Ei tänään” on vain sinun. He näkevät myös, milloin käynnistit laitteen.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Ota asetukset puhelimelta $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Ota asetukset puhelimelta: $name";
  @override
  String get huisgenootVeranderd =>
      "Joku kotiväestä muutti jotain. Otetaanko käyttöön?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Asetettu toisin tässä puhelimessa: $wat. Käyttöönotto korvaa myös nämä.';
  @override
  String get huisgenootBekijken =>
      "Katso";
  @override
  String get pauzeSamenTitel =>
      "Tauko";
  @override
  String get pauzeSamenUitleg =>
      "Ei ilmoituksia vähään aikaan. Oletko poissa? Silloin ei myöskään suunnitelmaa eikä widgetiä. Viimeisenä iltana tulee kuitenkin seuraavan päivän ilmoitus.";
  @override
  String get pauzeOokPlan =>
      "Ei myöskään suunnitelmaa eikä widgetiä (olen poissa)";
  @override
  String get huisToevoegenNog =>
      "Lisää vielä yksi talo";
  @override
  String get jeGegevens =>
      "Uusi puhelin";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Laskusäännöt ovat julkisia';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Talot";
  @override
  String get huisToevoegen =>
      "Lisää toinen talo";
  @override
  String get huisToevoegenUitleg =>
      "Esimerkiksi mökki. Jokaisella talolla on oma paikka, paneelit, laitteet ja loki.";
  @override
  String get huisToevoegenKnop =>
      "Lisää";
  @override
  String get huisNaamDit =>
      "Tämän talon nimi";
  @override
  String get huisNaamNieuw =>
      "Uuden talon nimi";
  @override
  String get huisNaamThuis =>
      "Koti";
  @override
  String get huisNaamVakantie =>
      "Mökki";
  @override
  String get huisNieuwStart =>
      "Uusi talo alkaa samoilla asetuksilla, ilman lokia. Valitse sitten asetuksista ($grpPlaatsPanelen) talon paikka ja paneelit.";
  @override
  String huisWisselMislukt(String name) =>
      "Vaihto ei onnistunut. Käytössä on yhä talo $name. Yritä myöhemmin uudelleen.";
  @override
  String huisWisselVraag(String name) =>
      "Vaihdetaanko taloon $name? Sovellus käynnistyy uudelleen sen talon asetuksilla ja lokilla.";
  @override
  String get huisWisselen =>
      "Vaihda";
  @override
  String get huisInGebruik =>
      "Käytössä";
  @override
  String get huisHernoemen =>
      "Nimeä uudelleen";
  @override
  String get huisVerwijderen =>
      "Poista talo";
  @override
  String huisVerwijderVraag(String name) =>
      "Poistetaanko $name? Sen talon asetukset ja loki poistetaan. Tätä ei voi perua.";
  @override
  String huisOpties(String naam) =>
      "Valinnat: $naam";
  @override
  String get huisAppBreed =>
      "Kieli, ilmoitukset ja ostoksesi koskevat kaikkia taloja. Kotiväki kuuluu yhteen taloon. Uuden puhelimen tiedostossa ovat kaikki talot.";
  @override
  String batterijAvond(String kwh) =>
      "Arvio: auringon jälkeen akku antaa illaksi noin $kwh\u00A0kWh.";
  @override
  String get batterijWhyTitel =>
      "Näin arvioimme akkusi";
  @override
  String get batterijWhyRendement =>
      "Siitä aurinkosähköstä, joka menee sisään, noin 89\u00A0% tulee takaisin: osa häviää latauksessa, osa purussa. Luku on peräisin yhdeltä valmistajalta (Tesla Powerwall 3, tuoteseloste 2023). Oma akkusi voi poiketa.";
  @override
  String get batterijWhyOnzeker =>
      "Tämä on arvio: aurinko, todellinen kulutuksesi ja akun varaus voivat olla toisin.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Uima-altaan pumppu";
  @override
  String get ogGeneratorKnop =>
      "Aggregaatti";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Käytän aggregaattia $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Kuinka kauan?";
  @override
  String get ogGeneratorKw =>
      "Montako kW menee akkuun?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Lasketaan sille päivälle +$kwh\u00A0kWh, silloin kun akku on tyhjimmillään. Luvut ovat omiasi.";
  @override
  String ogGenerator(String kwh) =>
      "Aggregaatti: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "%:na";
  @override
  String get ogInVolt =>
      "Voltteina";
  @override
  String get ogVoltUitleg =>
      "Mittaa jännite, kun akkua ei ole ladattu eikä purettu 6 tuntiin. Esimerkiksi aikaisin aamulla, ennen kuin aurinko paistaa paneeleihin, ja mahdollisimman moni laite pois päältä. Kuormitettuna akku näyttää tyhjemmältä kuin se on. Taulukko on Trojanilta, avoimille lyijyakuille 25\u00A0°C:ssa. AGM- ja geeliakuille se on arvio.";
  @override
  String get inAgenda =>
      "Lisää kalenteriin";
  @override
  String agendaTitel(String apparaat) =>
      "Käynnistä: $apparaat";
  @override
  String get agendaMislukt =>
      "Puhelimesta ei löytynyt kalenteria.";
  @override
  String get csvKnop =>
      "Loki taulukkona (CSV)";
  @override
  String get fooiUitleg =>
      "Tippi auttaa maksamaan sään, sähkön hintojen ja kotiväen kanssa jakamisen palvelimet sekä itse kehityksen kulut, kuten GitHubin. Näin SunMoment pysyy ilman mainoksia ja ilman tiliä, ja maksuttomana niille, jotka eivät voi maksaa. Tippi on vapaaehtoinen, eikä sillä saa sovellukseen mitään lisää.";
  @override
  String fooiKnop(String prijs) =>
      "Tippi $prijs";
  @override
  String get fooiDank =>
      "Kiitos tipistä.";
  @override
  String get fooiMinder =>
      "Yksi vähemmän";
  @override
  String get fooiMeer =>
      "Yksi lisää";
  @override
  String get fooiAantal =>
      "Määrä";
  @override
  String get fooiAantalInPlay =>
      "Useampi kuin yksi? Valitse määrä Google Playn maksunäkymässä.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Oma hintasi kilowattitunnilta";
  @override
  String get allInUitleg =>
      "Tuntihinnoissa maksat enemmän kuin pörssihinnan. Kirjoita, mitä kilowattitunnin hintaan tulee lisää, kuten laskussasi tai sopimuksessasi lukee: verot ja sähkönmyyjän marginaali, molemmat ilman arvonlisäveroa. Silloin näet, mitä kukin käyttökerta maksaa, senteissä. Ilman näitä lukuja näet vain halvan ja kalliin. Tyhjennä kentät, jos haluat poistaa hintasi.";
  @override
  String get allInBelasting =>
      "Verot per kWh (ilman alv:tä)";
  @override
  String get allInOpslag =>
      "Myyjän marginaali per kWh (ilman alv:tä)";
  @override
  String get allInBtw =>
      "Alv";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Esimerkki: kun pörssihinta on $beurs/kWh, maksat $prijs/kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag omalla hinnallasi";
  @override
  String get vergelijkFormule =>
      "Laske keskiarvo omalla hinnallasi";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Keskiarvo sovelluksen tuntemista tunneista ($uren h), jokainen tunti painaa saman verran. Vuosilaskusi on tarkempi: siinä näkyy, milloin todella käytit sähköä.";
  @override
  String get voorproefTitel =>
      "Verkkoon syöttö vuodessa";
  @override
  String get voorproefVeld =>
      "Viime vuonna verkkoon syötetyt kWh (vuosilaskusta)";
  @override
  String voorproefTekst(String kwh) =>
      "Syötät verkkoon ${approxKwh(kwh)} vuodessa.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Kun käytät laitteita ${_plural(n, one: 'kerran', other: '$n kertaa')} viikossa omalla aurinkosähköllä, syötät verkkoon ${approxKwh(kwh)} vähemmän vuodessa. Tämä on arvio.";
  @override
  String get voorproefStaffels =>
      "Jotkin sähkönmyyjät laskuttavat myyntimaksuja portaittain: tietyn kWh-määrän ylittyessä maksat korkeamman summan. Oma sähkönmyyjäsi kertoo, miten se menee sinun kohdallasi.";
  @override
  String balkonTitel(int watt) =>
      "Mitä $watt W tuottaisi parvekkeellani?";
  @override
  String get balkonUitleg =>
      "Vain kokeilu: asetuksesi eivät muutu. Sovellus laskee tavallisilla aurinkopaneeleilla, 430\u00A0Wp kukin. Valitse alta, kuinka tehokas sarjasi on.";
  @override
  String get balkonRechtop =>
      "Pystyssä (parvekkeen kaiteessa)";
  @override
  String get balkonSchuin =>
      "Kallellaan (maassa tai tasakatolla)";
  @override
  String balkonJaar(String kwh) =>
      "Tavallisena vuonna ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Tänään nykyisellä säällä: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Tämän verran paneelit tuottavat. Säästät vain siinä, mitä kotisi käyttää sillä hetkellä; loput menee usein verkkoon ilman korvausta.";
  @override
  String get balkonNietOpgeslagen =>
      "Tämä on arvio kilowattitunteina. Mitään ei tallennettu. Sovellus laskee parvekkeella, jolla ei ole varjoa. Jos siihen osuu varjoa, tuotto on pienempi.";
  @override
  String get stroomkaartTitel =>
      "Hinta tunneittain";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Hinta tunneittain. Halpaa: $goedkoop. Kallista: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Omalla hinnallasi: ${approx(laag)}–${approx(hoog)} per kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Kotona viikonpäivittäin";
  @override
  String get weekroosterUitleg =>
      "Esimerkiksi maanantaina kotona ja keskiviikkona töissä. Kuivausrumpu ja koneet ilman ajastinta odottavat silloin, kunnes joku on kotona.";
  @override
  String get weekroosterThuis =>
      "Kotona";
  @override
  String get weekroosterWegWisselt =>
      "Poissa, aika vaihtelee";
  @override
  String weekroosterWegTot(String tijd) =>
      "Poissa, kotona klo $tijd alkaen";
  @override
  String get weekroosterGelijk =>
      "Joka päivä sama";
  @override
  String get huisInstellingenOvernemen =>
      "Ota asetukset kotiväeltä";
  @override
  String get huisInstellingenVraag =>
      "Otetaanko asetukset kotiväeltä?";
  @override
  String get huisInstellingenUitleg =>
      "Paikkasi, kattosi, laitteet, ajastimet, sopimus ja hinnat, verkkoyhtiö ja auto tulevat toisesta puhelimesta. Ilmoituksesi, kielesi, ”$grpThuisWeg”, ostoksesi ja yhteys pysyvät ennallaan.";
  @override
  String get huisInstellingenKnop =>
      "Ota käyttöön";
  @override
  String get huisInstellingenKlaar =>
      "Asetukset otettu käyttöön";
  @override
  String get huisInstellingenFout =>
      "Se ei onnistunut. Yritä myöhemmin uudelleen.";
  @override
  String get huisInstellingenDelen =>
      "Kotiväkesi saa myös paikkasi, kattosi, laitteet, ajastimet, sopimuksen, hinnat ja auton salattuina, jotta he voivat ottaa ne käyttöön. Se ei koskaan tapahdu itsestään. He näkevät myös tämän puhelimen nimen.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Jaa asetukseni kotiväen kanssa";
  @override
  String wegVanTot(String van, String tot) =>
      "Poissa $van–$tot";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Olet poissa $tot asti. Siihen asti ei suunnitelmaa eikä ilmoituksia.${offGrid ? " Sovellus seuraa vain akkua." : ""}";
  @override
  String get wegTerug =>
      "Olen palannut";
  @override
  String get wegWidget =>
      "Olet poissa";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Huomenna olet poissa";
  @override
  String get dakPlatLiggend =>
      'Vaakatasossa (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Tasakatto, itä ja länsi? Tee siitä kaksi osaa';
  @override
  String get warmtepompVraag =>
      'Lämpöpumppu lämmitykseen';
  @override
  String warmtepompKw(String kw) =>
      'Päivällä talvella ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Arvio. Talvella lämpöpumppu käyttää sähköä myös päivällä. Se sähkö menee ensin lämpöpumpulle, joten laitteillesi jää vähemmän aurinkoa. Leudompina päivinä sovellus laskee vähemmän, lämpiminä päivinä ei mitään. Lämpöpumppusi sovellus ehkä näyttää, paljonko se käyttää päivällä. Älä laske lämmintä vettä tähän. Sitä sovellus kysyy lämminvesivaraajan kohdalla.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Ensi yönä halpaa: $venster';
  @override
  String get avondmeldingNacht =>
      'Iltailmoitus: halpa yö';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Mitä sovellus lähettää";
  @override
  String get privacyKopWeer =>
      "Sää";
  @override
  String get privacyKopHuisgenoten =>
      "Kotiväki";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Ei tiliä. Sovellus ei lähetä meille mitään, mitä voisimme lukea.",
        "Meille tulee vain palauteviesti, jonka lähetät itse.",
        "Kaikki asetuksesi pysyvät puhelimessasi, paitsi jos yhdistät kotiväkesi. Pörssisähkösopimuksella puhelimesi hakee Bunny.netistä myös hinta-alueesi hintatiedoston.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Puhelimesi hakee sääennusteen itse (tiedot sääpalveluilta, kuten Saksan DWD:ltä). Kuten missä tahansa verkkopyynnössä, säälähde näkee IP-osoitteesi.",
        "Ennusteesi tehdään omalle paikallesi. Puhelimesi lataa laajan alueen omista säätiedostoistamme Bunny.netissä ja valitsee siitä itse paikkasi. Näin kukaan ei saa tietää, missä asut. Kuten missä tahansa verkkopyynnössä, Bunny.net näkee IP-osoitteesi, mutta ei paikkaasi eikä asetuksiasi.",
        "Bright Sky on vain varalla: jos omat säätiedostomme eivät vastaa, Android-puhelin kysyy säätä Bright Skyltä. Silloin Bright Sky saa sijaintisi pyöristettynä noin 10\u00A0km:n alueeksi. Ei iPhonessa eikä iPadissa.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Vain jos yhdistät kotiväkesi.",
        "Silloin luettelosi siitä, minkä laitteen käynnistit ja milloin, sekä kotisi asetukset (paikkakunta, katto, laitteet, sopimus) kulkevat salattuina pienen Bunny.net-skriptimme kautta. Mukana kulkee myös tieto siitä, minkä laitteen merkitsit tänään valinnalla ”Jo tehty”. Sitä ei koskaan lasketa säästöksi.",
        "Me emme voi lukea niitä. Kotiväkesi jäsen voi ottaa asetuksesi käyttöön vain napauttamalla painiketta, ei koskaan automaattisesti.",
      ];
  @override
  String get privacyAllesLezen =>
      "Lue kaikki";
  @override
  String get beloftesKop =>
      "Lupaukset, jotka voit tarkistaa";
  @override
  String get belofteAccount =>
      "Ei tiliä";
  @override
  String get belofteAccountCheck =>
      "Et luo meille tiliä etkä kirjaudu meille.";
  @override
  String get belofteTracking =>
      "Ei seurantaa";
  @override
  String belofteTrackingCheck(String online) =>
      "Kohdassa ”$online” näet sovelluksen viimeisimmät pyynnöt ja minne ne menivät.";
  @override
  String get belofteData =>
      "Tietosi ovat sinun";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: kaikki tietosi yhdessä tiedostossa.";
  @override
  String get belofteSom =>
      "Jokaisella säästöllä on laskelma";
  @override
  String get belofteSomCheck =>
      "Napauta säästön vieressä olevaa (i)-merkkiä.";
  @override
  String get belofteOnafhankelijk =>
      "Riippumaton";
  @override
  String get belofteOnafhankelijkCheck =>
      "Ei sopimuksia energiayhtiöiden kanssa. Ei mainoksia, ei tilausta.";
  @override
  String get helpVerbeterenTitel =>
      "Auta parantamaan SunMomentia";
  @override
  String get helpVerbeterenKort =>
      "Lähetä muutama luku, jonka luet ensin itse";
  @override
  String get helpVerbeterenUitleg =>
      "SunMomentissa ei ole seurantaohjelmistoa. Haluatko auttaa? Lähetä silloin nämä luvut. Näet ne alla täsmälleen sellaisina kuin ne menevät sähköpostiin. Mitään ei lähetetä automaattisesti: lähetät viestin itse, ja voit ensin poistaa siitä mitä haluat.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'noin\u00A0';
  @override
  String percent(Object n) => '$n\u00A0%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Kaikki on sinulle maksutonta";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Sinulla ei ole aurinkopaneeleja ja maksat saman hinnan koko päivän. Silloin ei ole mitään avattavaa: kaikki sovelluksessa pysyy maksuttomana. Jos saat paneelit, halvat tunnit tai tuntihinnat, voit itse aloittaa $dagen päivän maksuttoman kokeilun täältä."
      : "Sinulla ei ole aurinkopaneeleja ja maksat saman hinnan koko päivän. Silloin ei ole mitään avattavaa: kaikki sovelluksessa pysyy maksuttomana. Jos saat paneelit, halvat tunnit tai tuntihinnat, $dagen päivän maksuton kokeilu alkaa silloin.";
  @override
  String get koopMens =>
      "Ostoksesi maksaa sääennusteet ja pitää sovelluksen vapaana mainoksista ilman SunMoment-tiliä.";
  @override
  String get vergelijkEenUitleg =>
      "Maksat saman hinnan koko päivän. Säästäisikö sopimus, jossa on halvat tunnit, sinulle rahaa? Syötä hinnat tarjouksesta, jonka olet itse löytänyt.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Hintasi nyt: $prijs/kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Hinta halpoina tunteina, kaikki mukana";
  @override
  String get vergelijkDuur =>
      "Hinta kalliina tunteina, kaikki mukana";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Syötä ensin oma hintasi / kWh. Sitten sovellus voi verrata.";
  @override
  String get vergelijkEenAltijd =>
      "Näillä hinnoilla oma hintasi on aina halvempi.";
  @override
  String get vergelijkUrenAltijd =>
      "Näillä hinnoilla halpojen tuntien sopimus on aina halvempi. Jopa sen hinta kalliina tunteina on alempi kuin oma hintasi.";
  @override
  String vergelijkDrempel(int procent) =>
      "Halvat tunnit säästävät rahaa vasta, jos käytät yli ${percent(procent)} sähköstäsi halpoina tunteina.";
  @override
  String get vergelijkUurUitleg =>
      "Sinulla on tuntihintasopimus. Vertaa keskimäärin maksamaasi yhteen kiinteään hintaan.";
  @override
  String get vergelijkGemiddeld =>
      "Maksettu keskimäärin / kWh, kaikki mukana (laskultasi)";
  @override
  String get vergelijkVast =>
      "Kiinteä hinta vertailuun, kaikki mukana";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Tuntihinnoilla maksoit noin $verschil/kWh vähemmän kuin tällä kiinteällä hinnalla.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Tämä kiinteä hinta on noin $verschil/kWh pienempi kuin mitä maksoit tuntihinnoilla.";
  @override
  String get vergelijkGelijk =>
      "Näillä hinnoilla se maksaa suunnilleen saman verran.";
  @override
  String get vergelijkZonderPrijzen =>
      "Täytä molemmat hinnat yllä, niin sovellus vertaa.";
  @override
  String get vergelijkGrens =>
      "Tässä lasketaan vain hinta / kWh. Kuukausittaiset perusmaksut ja alennukset eivät ole mukana; vertaa ne itse. Sovellus ei mainitse sähköyhtiöitä.";
  @override
  String get prijzenVeranderdTitel =>
      "Ovatko hintasi muuttuneet?";
  @override
  String get prijzenVeranderdTekst =>
      "Hinnat voivat muuttua esimerkiksi uutena vuonna tai uuden sopimuksen myötä. Katso viimeisintä laskuasi. Oikeilla hinnoilla sovelluksen summat pitävät paikkansa.";
  @override
  String get prijzenNakijken =>
      "Tarkista hinnat";
  @override
  String get prijzenKloppen =>
      "Pitää yhä";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)}${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Maasi säännöt ja summat tarkistettu viimeksi ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Sähkö ja hinta';
  @override
  String get zonnepanelenGeen =>
      'Aurinkopaneelit: ei';
  @override
  String get geenAuto =>
      'Ei autoa';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Auto: $phases vaihe, $amps\u00A0A', other: 'Auto: $phases vaihetta, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 autoa';
  @override
  String get kwhPerBeurtVraag =>
      'Paljonko sähköä yksi kerta kuluttaa?';
  @override
  String kwhStandaard(String v) =>
      'Etkö tiedä? Jätä arvoksi $v.';
  @override
  String get drogerSoortVraag =>
      'Millainen kuivausrumpu sinulla on?';
  @override
  String get drogerCondens =>
      'Kondenssi- tai poistoilmakuivausrumpu';
  @override
  String get drogerWarmtepomp =>
      'Lämpöpumppukuivausrumpu';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Lämpöpumppukuivausrumpu kuluttaa paljon vähemmän sähköä. Laskemme noin $kwh kertaa kohden. Se on arvio: jos tiedät tarkan luvun, muuta se alla.';
  @override
  String get stilleUrenUitleg =>
      'Sovellus ei suunnittele näille tunneille yhtään käyttökertaa, vaikka sähkö olisi silloin halvinta. Kätevä, jos sinulla on naapureita.';
  @override
  String get stilleUrenVan =>
      'Alkaen';
  @override
  String get wakkerUrenTitel =>
      'Milloin olet hereillä?';
  @override
  String get stilleUren2Titel =>
      'Myös lepoaika päivällä';
  @override
  String get stilleUrenTot =>
      'Asti';
  @override
  String get resetTitel =>
      'Yksi asetus palautettiin';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Käynnistyksessä sovellus ei voinut lukea yhtä asetusta. Se on taas alkuperäinen. Tarkista Asetuksista, että kaikki on oikein.' : 'Käynnistyksessä sovellus ei voinut lukea yhtä asetusta kohdassa ”$groep”. Se on taas alkuperäinen. Tarkista Asetuksista, että kaikki on oikein.';
  // r4-c
  @override
  String get crashKaartTitel => 'Jokin meni vikaan';
  @override
  String get crashKaartTekst =>
      'Haluatko lähettää raportin? Näet ensin, mitä siinä on. Mitään ei lähetetä itsestään.';
  @override
  String get crashKaartKnop => 'Näytä raportti';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Ei tänään';
  @override
  String get vandaagNietAlle => 'Kaikki: ei tänään';
  @override
  String get alGedaanNietOpZon => 'Jo tehty (ei aurinkosähköllä)';
  @override
  String get alGedaanTeltNiet => 'Jo tehty, ei aurinkosähköllä. Ei lasketa säästöksi.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: ei tänään tai jo tehty';
  @override
  String drogerMorgen(String tijd) => 'Huomenna klo $tijd kuivausrumpu ehtii käydä auringossa.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'Talvella: sunnuntai-iltana viikon paras pyykkipäivä, jos sellainen on. Ja aurinkoisena päivänä ilmoitus aamulla.';
  @override
  String get meldingAvondSub =>
      'Aurinkoista päivää edeltävänä iltana: mitä laitat valmiiksi huomiseksi.';
  @override
  String meldingGemist(int n) =>
      'Aamuilmoitus jäi viime päivinä tulematta ${_plural(n, one: 'kerran', other: '$n kertaa')}. Usein puhelin pysäyttää sovelluksen säästääkseen akkua.';
  @override
  String get balkUitlegKnop => 'Mitä palkit tarkoittavat?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Aurinko ja lämpötila';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Tänään aurinkoa eniten välillä $from–$to.'
          : 'Huomenna aurinkoa eniten välillä $from–$to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Tänään vähän aurinkoa.' : 'Huomenna vähän aurinkoa.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Enintään $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'enintään $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Ripustatko pyykit ulos? Aurinko ja lämpö auttavat. Sovellus ei tiedä, sataako.';
  @override
  String somInJaar(int jaar, String som) => 'Vuonna $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Tietosi yhdessä tiedostossa';
  @override
  String get verhuisUitleg =>
      'Kokoa asetukset ja lokisi yhteen tiedostoon. Lähetä se itsellesi, esimerkiksi sähköpostilla tai pilveesi. Avaa se sitten täällä uudessa puhelimessa. Tiedosto on myös luettava kopio tiedoistasi.\n\nTiedostossa on paikkakuntasi, joten jaa se vain itsellesi. Kotiväen avain ei ole mukana: yhdistä uusi puhelin uudelleen. Ostoksesi saat takaisin kohdasta ”$herstelKnop”: $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Tee ja jaa tiedosto';
  @override
  String get verhuisOpenen =>
      'Avaa tiedosto';
  @override
  String get verhuisVervangVraag =>
      'Siirretäänkö tiedot?';
  @override
  String get verhuisOverzetten =>
      'Siirrä';
  @override
  String get verhuisKlaar =>
      'Valmis: tietosi ovat nyt tässä puhelimessa.';
  @override
  String get verhuisFoutGeenBestand =>
      'Tämä ei ole SunMomentin tiedosto.';
  @override
  String get verhuisFoutNieuwer =>
      'Tiedosto on SunMomentin uudemmasta versiosta. Päivitä sovellus ensin.';
  @override
  String get verhuisFoutKapot =>
      'Tiedosto on vioittunut. Valitse toinen SunMomentin tiedosto, esimerkiksi vanhempi varmuuskopio, tai tee uusi tiedosto.';
  @override
  String get verhuisGeenDeelscherm =>
      'Jakaminen ei toimi tässä puhelimessa.';
  @override
  String get verhuisHuizenOntbreken =>
      "Huomaa: tässä tiedostossa on vain käytössä oleva talo.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: tietoni';
  @override
  String get verhuisNotitie =>
      'Asetuksesi ja lokisi SunMomentista. Avaa SunMoment uudessa puhelimessa ja napauta ensimmäisellä näytöllä ”$alElders → $verhuisStart”. Tai myöhemmin: $instellingen → $grpApp → $jeGegevens. Siinä on paikkakuntasi: jaa se vain itsellesi.';
  @override
  String get verhuisStart =>
      'Uusi puhelin tai varmuuskopio? Palauta tietosi';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Varjoa parvekepaneelilla?'
      : 'Varjoa katolla?';
  @override
  String get schaduwUitleg =>
      'Onko auringon edessä puu tai talo? Valitse, mihin asti tai mistä alkaen paneelit ovat varjossa. Niinä tunteina sovellus laskee vain taivaan valon, ei itse aurinkoa. Varjo siirtyy vuodenaikojen mukaan, joten tämä on arvio.';
  @override
  String get schaduwTot =>
      'Varjo päättyy noin';
  @override
  String get schaduwVanaf =>
      'Varjo alkaa noin';
  @override
  String get schaduwGeen =>
      'Ei varjoa';
  @override
  String ampSpoken(int amps) => '$amps ampeeria';
  @override
  String kwhSpoken(int kwh) => '$kwh ${_plural(kwh, one: 'kilowattitunti', other: 'kilowattituntia')}';
  @override
  String get autoKlaarVraag =>
      'Mihin aikaan auton pitää olla täynnä?';
  @override
  String get autoKwhVraag =>
      'Paljonko lataat yleensä?';
  @override
  String get autoKwhUitleg =>
      'Suunnilleen kuinka monta kWh tavallinen lataus lisää akkuun. Moni auto ja latausasema näyttää sen latauksen jälkeen. Jos et tiedä, sovellus kertoo koko halvan jakson.';
  @override
  String get autoKwhWeetNiet =>
      'En tiedä';
  @override
  String get autoKwhAnders =>
      "Muu määrä";
  @override
  String get autoZelfZetten =>
      'Sovellus ei aloita latausta itse. Aseta tämä aika auton sovellukseen tai latausasemaan.';
  @override
  String get autoTijdMaaktNietUit =>
      "Auto: hinnat eroavat tunneittain tuskin lainkaan. Kellonaika ei (juuri) vaikuta laskuusi.";
  @override
  String get autoPrijzenNogNiet =>
      "Auto: tuntihinnat siihen kellonaikaan asti, jolloin auton pitää olla täynnä, eivät ole vielä tiedossa. Ne tulevat yleensä iltapäivän tai illan aikana.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Tämän puhelimen asetukset ja loki korvataan tiedoston tiedoilla.'
      : 'Tämän puhelimen asetukset ja loki korvataan tiedoston ($datum) tiedoilla.';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Kotiväkesi huomaa tämän: tämän puhelimen käyttökerrat korvataan.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Vain talo $naam korvataan. Muut talosi pysyvät ennallaan.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Tiedoston muita taloja ei lisätä: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Tiedoston muut talot lisätään: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Auto: lataa klo $from–$to. Silloin sähkö on halvinta.'
          : 'Auto: lataa klo $from–$to ($kwh\u00A0kWh). Silloin sähkö on halvinta.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Auto: sähkö on yhtä halpaa joka tunti klo $to asti. Lataa, kun sinulle sopii.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Auto: lataa klo $from–$to ($kwh\u00A0kWh). Pelkät halvat tunnit eivät riitä siihen.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Auto: klo $to mennessä aika ei riitä $kwh\u00A0kWh:n lataukseen. Lataa klo $from–$to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Siinä ajassa ehtii noin $fits\u00A0kWh. Haluatko enemmän? Siirrä kohdassa $waar aikaa, jolloin auton pitää olla täynnä, myöhemmäksi.';
  // top10-c
  @override
  String get feedbackZin =>
      'Tämä lause on väärin';
  @override
  String get feedbackZinUitleg =>
      'Onko sovelluksessa lause, joka on väärin tai kuulostaa oudolta? Kirjoita se alle ja kerro, miten se olisi parempi. Mukana lähtevät kielesi ja viimeisten näkymien nimet; näet ne alla.';
  @override
  String get feedbackZinSjabloon =>
      'Lause sovelluksessa:\n\nParempi näin:\n';
  @override
  String get maandDelenTip =>
      'Jaa kuvana';
  @override
  String get deelPlaatjeUitleg =>
      'Tämän kuvan jaat. Siinä ei ole nimeä eikä paikkakuntaa.';
  @override
  String get deelOpPlay =>
      'SunMoment · Google Playssa';
  @override
  String get deelInAppStore =>
      'SunMoment · App Storessa';
  @override
  String get weerdataKortZonder =>
      'Sää: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Akku käy tiukaksi alkaen: ${weekdagLang(weekday)}.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Akku käy tiukaksi alkaen: ${weekdagLang(weekday)}. Paras päivä pyykille ennen sitä: ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Yksi kWh maksaa silloin $at, tavallisena hetkenä $normal. Se ei ole halvempaa, joten sovellus ei laske tästä säästöä.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Talvi: vähän aurinkoa';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Parvekepaneelisi saa vähän aurinkoa suunnilleen ${_kuut[maand - 1]}hun asti. Aurinkoisena päivänä näet silti parhaan hetken täältä.'
      : 'Paneelisi saavat vähän aurinkoa suunnilleen ${_kuut[maand - 1]}hun asti. Aurinkoisena päivänä näet silti parhaan hetken täältä.';
  @override
  String netTip(String van, String tot) =>
      "Sähköverkon hyväksi: käytä klo $van–$tot niin vähän sähköä kuin voit. Valot, televisio ja kannettava eivät haittaa.";
  @override
  String get netTipBron =>
      'Lähde: Alankomaiden hallitus (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Avautuu selaimessa';
  @override
  String get nieuwTitel =>
      'Mitä uutta';
  @override
  String get nieuwTekst =>
      "Nyt voit yhdistää mittarin, invertterin tai kotiakun, yleensä omaan wifiisi. Silloin näet, mitä juuri nyt oikeasti tapahtuu, myös kaavioina kohdassa ”$meerKnop”.";
  @override
  String get onlineTitel =>
      'Mitä sovellus teki verkossa?';
  @override
  String get onlineUitleg =>
      'Viimeiset 50 kertaa, kun sovellus haki tai lähetti jotain internetin kautta. Luettelo pysyy puhelimessasi. Lukeeko siinä ”Epäonnistui”? Se on normaalia, jos sinulla ei ollut hetkeen internetiä. Sovellus yrittää myöhemmin uudelleen. Bunny.net ja Bright Sky ovat palvelimia, joista sovellus hakee sään ja hinnat. Ei tässä luettelossa: ostot, tipit ja arviot. Puhelin hoitaa ne itse Google Playn tai App Storen kanssa.';
  @override
  String get onlineLeeg =>
      'Ei vielä mitään.';
  @override
  String get onlineWissen =>
      "Tyhjennä luettelo";
  @override
  String get onlineVaakGelezen =>
      "Se, mitä sovellus lukee verkosta joka minuutti, kuten laite internetin kautta, näkyy tässä vain viimeiset 10 kertaa.";
  @override
  String get onlineWeerBestanden =>
      'Sää (omat säätiedostot, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Sää (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Sähkön hinnat (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Siirtomaksut (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Lähetetty: laaja alue paikkakuntasi ympäriltä (suunnilleen maan kokoinen). Ei sitä, missä asut.';
  @override
  String get onlineStuurtPlaats =>
      'Lähetetty: paikkakuntasi noin 10\u00A0km:n tarkkuudella ja päivämäärä';
  @override
  String get onlineStuurtZone =>
      'Lähetetty: hinta-alueesi ja päivämäärä';
  @override
  String get onlineStuurtNetbedrijf =>
      'Lähetetty: verkkoyhtiösi';
  @override
  String get onlineStuurtNiets =>
      'Lähetetty: ei mitään sinusta';
  @override
  String get onlineStuurtHuis =>
      'Lähetetty: satunnainen koodi kotiväellesi ja tälle puhelimelle (ei puhelinnumeroasi) sekä tarkistusluku. Muu on salattu.';
  @override
  String get onlineGelukt =>
      'Onnistui';
  @override
  String get onlineNietNieuw =>
      'Onnistui, ei mitään uutta';
  @override
  String get onlineMislukt =>
      'Epäonnistui';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Myyntimaksu per kWh';
  @override
  String get tariefKostenVraag =>
      'Paljonko maksat jokaisesta verkkoon myymästäsi kWh:sta? Jos et mitään, jätä tyhjäksi.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'Se on enemmän kuin sähkösi hinta. Tarkoititko $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Niin kauan kuin sinulla on nettolaskutus, jokainen itse käyttämäsi kWh säästää myyntimaksun: noin $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Niin kauan kuin sinulla on nettolaskutus, ajoitus säästää vähän. Maksatko myyntimaksua? Kirjoita se kohtaan ”Sähkösi hinta”.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Sinun hinnallasi jokainen itse käytetty kWh säästää nyt $now (myyntimaksu) ja vuodesta $fromYear alkaen $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Omalla hinnallasi: sähkön ostaminen maksaa $prijs/kWh, myynti tuo $terug ja maksaa $kosten. Jokainen itse käyttämäsi kWh säästää siis $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Niin kauan kuin sinulla on nettolaskutus, myymäsi sähkö vähennetään ostamastasi. Myyntimaksun maksat silti kaikesta myymästäsi. Jokainen itse käyttämäsi kWh säästää siis $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Myyntimaksu: itse kirjoittamasi summa, vuosilaskusta tai hinnastosta.';
  @override
  String get waarom =>
      'Miksi?';
  @override
  String get waaromMoment =>
      'Miksi tämä hetki?';
  @override
  String waaromVan(String naam) =>
      '$naam: miksi tämä hetki?';
  @override
  String get zoRekenenWe =>
      'Näin laskemme';
  @override
  String get bronnenKop =>
      'Lähteet';
  @override
  String get weerBronHint => 'Näyttää säätietojen lähteen';
  @override
  String get alleBronnen =>
      'Kaikki lähteet';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'Tavallisena hetkenä (aloitus klo $van–$tot) se on keskimäärin ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Sovellus vertaa aloitusaikoja puolen tunnin välein ja valitsee aloituksen, jolloin aurinko kattaa kerrat parhaiten.';
  @override
  String get regelNaWas =>
      'Kuivausrumpu käynnistyy vasta, kun pesukone on valmis.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Se ei enää mahdu päivän aurinkoisimpaan osaan. Sen jälkeen aurinko kattaa vielä ${approxPercent(pct)}; ${percent(min)}:sta alkaen sovellus suunnittelee sen silti.';
  @override
  String get regelNaElkaar =>
      'Kaksi laitetta ei koskaan lämpene yhtä aikaa: seuraava alkaa, kun edellinen on lämmennyt.';
  @override
  String regelTimerPast(String uren) =>
      'Ajastimesi ulottuu enintään $uren eteenpäin; tämä hetki on sen sisällä.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Ajastimesi ulottuu enintään $uren eteenpäin. Siksi asetat sen klo $tijd alkaen.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Kerroit, että päivällä joku on kotona.'
      : 'Kerroit, että päivällä kukaan ei ole kotona. Silloin ajastin käynnistää kerran, ja kuivausrumpu käy vain, kun joku on kotona.';
  @override
  String regelThuiskomst(String tijd) =>
      'Tulet kotiin noin klo $tijd: silloin kerta on juuri valmis.';
  @override
  String get regelOffGrid =>
      'Off-grid: sovellus suunnittelee vain sen, mihin akkusi ja invertterisi riittävät.';
  @override
  String waaromSchatting(String tijd) =>
      'Arvio sääennusteesta ($tijd). Mitä kauempana, sitä epävarmempi.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'Parhaana hetkenä paneelisi antavat vain ${approxKwh(kwh)} enemmän omaa aurinkoa kuin tavallisena hetkenä. Alle $grens\u00A0kWh:n sovellus ei kerro aikaa.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag pyykinpesu voi saada ${approxKwh(kwhDag)} omaa aurinkoa, ${isToday ? 'tänään' : 'huomenna'} ${approxKwh(kwhNu)}. Sovellus sanoo ”Siirrä pyykinpesu” vain, kun myöhempi päivä antaa vähintään $grens\u00A0kWh enemmän.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Omalla hinnallasi: sähkön ostaminen maksaa $prijs/kWh, myynti tuo $terug. Jokainen itse käyttämäsi kWh säästää siis $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Et ole syöttänyt omaa hintaasi. Sovellus laskee maasi arviolla: itse käytetty kWh säästää $bereik. Käytämme alarajaa: $laag.';
  @override
  String get bronSchatting =>
      'Arvio maallesi: SunMomentin oma selvitys sähkön hinnoista ja myydyn sähkön korvauksista (lokakuu–marraskuu 2026).';
  @override
  String get somNietGeteld =>
      'Ei mukana: muu sähkönkulutuksesi eikä se, mitä kotiakku tekee.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Mukaan lasketaan vain kerrat, jotka merkitsit ”$aan” tai ”$timer”.';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n kerta: yhteensä ${approxKwh(kwh)} lisää omaa aurinkoa.', other: '$n kertaa: yhteensä ${approxKwh(kwh)} lisää omaa aurinkoa.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Tavallinen hetki ($van–$tot): keskimäärin $prijs/kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Tapasi ($uren): keskimäärin $prijs/kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam suunniteltuna hetkenä: keskimäärin $prijs/kWh.';
  @override
  String get somPrijzenEigen =>
      'Hinnat: itse syöttämäsi.';
  @override
  String somPrijzenVast(String bron) =>
      'Hinnat: näihin tunteihin kuuluvat kiinteät hinnat ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Tänään" : "Huomenna"} klo $van–$tot hinta voi olla negatiivinen. Tämä on arvio, joten se ei ole varma. Käytä silloin laitteita, joiden pitää joka tapauksessa käydä.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Hinta voi olla nyt negatiivinen, klo $tot asti. Tämä on arvio, joten se ei ole varma. Käynnistä nyt se, minkä pitää joka tapauksessa käydä.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Klo $van–$tot hinta voi olla negatiivinen: verkkoon syöttäminen voi silloin maksaa sinulle rahaa. Käytä silloin itse niin paljon kuin voit.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Arvioitu hinta käyttökerran aikana: keskimäärin $prijs/kWh, luultavasti $lo – $hi. Tavallisena hetkenä ($van–$tot) sinä päivänä: keskimäärin $gewoon. Arvio, ei pörssihinta.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Pörssihinta käyttökerran aikana: keskimäärin $prijs/kWh. Tavallisena hetkenä ($van–$tot) sinä päivänä: keskimäärin $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Verkkoyhtiösi siirtomaksun kanssa, ilman veroja ja myyjän marginaalia.'
      : 'Ilman veroja, siirtomaksuja ja myyjän marginaalia.';
  @override
  String regelWakker(String van, String tot) =>
      'Itse käynnistettävät laitteet ja kuivausrummun sovellus suunnittelee vain klo $van–$tot.';
  @override
  String get regelGoedkoopst =>
      'Sovellus valitsee halvimman hetken, joka on vielä mahdollinen.';
  @override
  String get somGoedkoopBeurt =>
      'Jokaisesta kerrasta katsomme hintaeron: vertailuhinta miinus hinta sillä hetkellä. Tämä ero kertaa kerran kWh on säästösi. Laskemme omilla hinnoillasi siltä hetkeltä, kun merkitsit sen.';
  @override
  String get somTip =>
      'Vinkiltä: lähteen kWh × oma hintasi.';
  @override
  String somMetUren(String som) =>
      'Halvoilla tunneillasi: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Yhdellä hinnalla: $som';
  @override
  String somOpZon(String som) =>
      'Omalla auringolla: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Halvat tunnit ja vinkit: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Aurinko: ${approxKwh(zon)}. Kiinteä kulutus: ${approxKwh(vast)}. Suunnitellut kerrat: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Akku: ${approxKwh(begin)} päivän alussa, ${approxKwh(eind)} lopussa.';
  @override
  String ogSomKrap(String reserve) =>
      'Tiukka tarkoittaa: akku on päivän lopussa alle ${approxKwh(reserve)} tai tyhjenee. Sen verran sovellus jättää itse varalle.';
  @override
  String get taalLandWijzig => 'Muuta';
  @override
  String get beveiligingMail =>
      'Tietoturvaongelma? Lähetä meille sähköpostia.';
  @override
  String get meldingAanzetten => 'Ota käyttöön';
  @override
  String get urenOntbreken =>
      'Valitse vielä, mitkä tunnit ovat halvempia. Siihen asti sovellus laskee yhdellä hinnalla.';
  @override
  String urenVerlopen(String naam) =>
      'Sovellus ei ole varma, pitävätkö tuntisi ($naam) enää paikkansa. Päivitä sovellus tai täytä halvat tuntisi itse. Siihen asti sovellus laskee yhdellä hinnalla.';
  @override
  String get urenKiezen =>
      'Valitse halvat tuntisi';
  @override
  String get uurprijzenNogNiet =>
      "Tämän päivän tuntihinnat eivät ole vielä tulleet. Huomisen hinnat tulevat yleensä iltapäivän tai illan aikana.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Yhteyttä ei ole, joten tämän päivän tuntihinnat eivät ole tulleet.";
  @override
  String dektMetZon(int pct) => 'Aurinko kattaa ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} aurinkoa';
  @override
  String morgenTijd(String tijd) => 'huomenna $tijd';
  @override
  String startMorgenRond(String tijd) => 'Käynnistyy huomenna noin klo $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Verkkoyhtiösi on Itä-Tanskassa (DK2), paikkakuntasi Länsi-Tanskassa (DK1). Sovellus käyttää verkkoyhtiösi hintoja.'
      : 'Verkkoyhtiösi on Länsi-Tanskassa (DK1), paikkakuntasi Itä-Tanskassa (DK2). Sovellus käyttää verkkoyhtiösi hintoja.';
  @override
  String get teWeinigZonKort =>
      'Paneelisi tuottavat liian vähän sähköä laitteillesi.';
  @override
  String get huisOnder16 =>
      'Oletko alle 16-vuotias? Kysy sitten ensin vanhemmaltasi.';
  @override
  String get huisQrUitleg =>
      'Vierekkäin? Skannaa koodi toisella puhelimella: Minulla on koodi, sitten Skannaa koodi.';
  @override
  String get huisQrLabel =>
      'Koodi QR-koodina. Skannaa se toisella puhelimella';
  @override
  String get huisScan =>
      'Skannaa koodi';
  @override
  String get huisScanUitleg =>
      'Osoita kameralla toisen puhelimen QR-koodia.';
  @override
  String get huisGeenCamera =>
      'Kamera ei toimi tässä. Liitä tai kirjoita koodi.';
  @override
  String get kwhWatIs =>
      'Mikä on kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh on sähkön määrä. Sovellus laskee yhden pyykinpesun noin $wasKwh\u00A0kWh:ksi.';
  @override
  String get zonBalkUitleg =>
      'Mitä pidempi palkki, sitä enemmän aurinkoa sinä päivänä.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Paneelisi tuottavat ${isToday ? 'tänään' : 'huomenna'} liian vähän sähköä laitteillesi. Käynnistä ne, kun sinulle sopii.';
  @override
  String get zonVergelijk =>
      clockTexts('Verrattuna tavalliseen hetkeen klo 07:00–22:00: säästöksi lasketaan vain oman aurinkosähkön lisäosuus.');
  @override
  String get checkMeldingKlaar => 'Seuraava ilmoitus on ajastettu';
  @override
  String get checkMeldingGeen =>
      'Ilmoitusta ei ole nyt ajastettu. Normaalia, kun hyvää hetkeä ei ole tulossa tai päivä ei ole ilmoituspäiväsi.';
  @override
  String get checkGeplandGeenPanelen =>
      'Aamuilmoitusta ei ole ajastettu. Normaalia, kun tänään ei ole enää halpaa hetkeä tai tänään ei ole ilmoituspäiväsi.';
  @override
  String proefStartKort(int dagen) =>
      'Kokeilu alkaa, kun napautat painiketta, ja kestää $dagen päivää.';
  @override
  String get plaatsVraag =>
      'Missä asut?';
  @override
  String get apparatenVraag =>
      'Mitä laitteita käytät?';
  @override
  String get meldingGoedkoop =>
      'Lähetä ilmoitus halvoista tunneista';
  @override
  String get ogOpHetNet =>
      'Liitetty sähköverkkoon';
  @override
  String get koopGeeftJe =>
      'Osta kerran, niin saat:';
  @override
  String get netbedrijfGeen =>
      'Tällä nimellä ei löytynyt verkkoyhtiötä.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Verrattuna tapaasi: päivän keskihintaan klo $uren.';
  @override
  String planScheeltGewoonte(String money) =>
      'Tapaasi verrattuna tämä suunnitelma säästää sinulle noin $money';
  @override
  String get netbedrijfVraag =>
      'Verkkoyhtiösi';
  @override
  String get netbedrijfHint =>
      'Nimi lukee laskussasi.';
  @override
  String get netbedrijfZoek =>
      'Hae';
  @override
  String get netbedrijfNietGeladen =>
      'Luetteloa ei voitu ladata. Tarkista internetyhteys ja yritä uudelleen.';
  @override
  String get contractCheckTitel =>
      'Sopiiko sopimuksesi sinulle?';
  @override
  String get contractCheckKanNiet =>
      'Sopiiko sopimuksesi sinulle? Sovellus ei vielä osaa laskea sitä tälle sopimukselle.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Käyttökertoja viime kuussa: $beurten. Halpojen tuntien sopimuksellasi ne maksoivat ${approx(eigen)}, yhdellä hinnalla ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Käyttökertoja $sinds alkaen: $beurten. Halpoina tunteinasi ne maksoivat ${approx(eigen)}, yhdellä hinnalla ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Käyttökertoja viime kuussa: $beurten/$nodig. Sopimuksen tarkistus näkyy, kun käyttökertoja on $nodig.';
  @override
  String get contractCheckPast =>
      'Näille laitteille sopimuksesi sopii.';
  @override
  String get contractCheckNiet =>
      'Näille laitteille yksi hinta olisi ollut halvempi.';
  @override
  String get contractCheckScope =>
      'Vain pesukoneelle, astianpesukoneelle ja kuivausrummulle. Muuta sähkönkulutustasi ei lasketa.';
  @override
  String get prijsEenVergelijk =>
      'Yksi hinta koko päivän (vertailuun)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Ilmoitus, kun sähkö halpenee';
  @override
  String get nuGoedkoopUitleg =>
      'Kun halvat tunnit alkavat etkä ole vielä merkinnyt, että koneesi on käynnissä.';
  @override
  String get nuGoedkoopTitel =>
      'Nyt halpaa';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Hyvä hetki: $apparaten. Halpaa klo $tot asti.';
  @override
  String proefStartTitel(int dagen) =>
      'Kokeile SunMomentia ilmaiseksi $dagen päivää';
  @override
  String proefStartUitleg(int dagen) =>
      'Kokeilu alkaa, kun napautat painiketta, ja kestää $dagen päivää. Sen jälkeen vain päivän aurinkoisimman hetken näet edelleen ilmaiseksi.';
  @override
  String get proefStartDicht =>
      'Kokeilun jälkeen nämä sulkeutuvat, kunnes ostat:';
  @override
  String proefStartPrijs(String prijs) =>
      'Täysversio maksaa $prijs kertamaksuna. Ei tilausta.';
  @override
  String proefStartKnop(int dagen) =>
      'Aloita $dagen päivää ilmaiseksi';
  @override
  String proefGestart(int dagen) =>
      'Kokeilusi alkoi: kaikki on käytössäsi $dagen päivän ajan.';
  @override
  String proefUitlegVast(int dagen) =>
      'Kokeilu kestää $dagen päivää siitä päivästä, jona aloitit sen.';
  @override
  String get winkelWegIos =>
      'App Storeen ei juuri nyt saada yhteyttä. Avaa App Store, tarkista, että olet kirjautunut sisään, ja yritä uudelleen.';
  @override
  String get geenAankoopIos =>
      'Tältä Apple-tililtä ei löytynyt ostoa.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Päivittyi viimeksi itsestään: $tijd. Avaa SunMoment silloin tällöin, niin ilmoitukset pysyvät ajan tasalla.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'Klo $tijd ajastettu ilmoitus ei ole vielä tullut.';
  @override
  String get hulpIntroIos =>
      'Näin ilmoitukset tulevat jatkossakin:';
  @override
  List<String> get hulpStappenIos => const [
        'Avaa SunMoment silloin tällöin. Silloin sovellus valmistelee ilmoitukset tuleville päiville.',
        'Tarkista, että ilmoitukset ovat päällä: Asetukset → Ilmoitukset → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Laita Appien päivitys taustalla päälle: Asetukset → Yleiset → Appien päivitys taustalla → SunMoment. Virransäästötila keskeyttää sen.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Pidä sormea Koti-valikon tyhjässä kohdassa. Lisää sitten SunMomentin widget.';
  @override
  String get vooruitTitel =>
      'Ehkä aurinkoa tänään';
  @override
  String get vooruitTekst =>
      'Sääennuste on vanha. Avaa SunMoment, niin näet päivän suunnitelman.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'Kokeilussasi: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten käyttökerta', other: '$beurten käyttökertaa'),
        if (tips > 0) _plural(tips, one: '$tips vinkki', other: '$tips vinkkiä'),
      ].join(' ja ')}, ${approxKwh(kwh)} käytetty${geld == null ? '' : '. Säästit arviolta $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Vielä $approxPrefix${_plural(beurten, one: '$beurten käyttökerta', other: '$beurten käyttökertaa')}, niin olet saanut säästöinä takaisin $prijs.';
  @override
  String proefAlTerug(String prijs) =>
      'Se on arviolta jo enemmän kuin SunMomentin hinta, $prijs.';
  @override
  String get terugverdiendTitel =>
      'SunMoment on maksanut itsensä takaisin (arvio)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Aloittamisesta lähtien säästit ${approx(bespaard)}. SunMoment maksoi $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Näin se toimii: sovellus valitsee aurinkoisimmat päivät, noin 2 tai 3 viikossa, ${timer ? 'ja kertoo, monelleko tunnille asetat ajastimen' : 'ja kertoo, mihin aikaan käynnistät laitteen'}. Harmaa päivä? Silloin se kertoo, kannattaako odottaa.${knop ? ' Napauta ”${timer ? timerGezet : gedaan}”, kun teet sen; muuta ei tarvitse muistaa.' : ''}'
      : 'Näin se toimii: joka päivä näet, mitä voit tehdä tänään säästääksesi. Napauta painiketta, kun teet sen: silloin sovellus laskee, mitä säästät.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Tänään halpaa' : 'Huomenna halpaa'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Kellonajalla ei ole väliä';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Akku tänä iltana ${approxPercent(pct)}' : 'Akku huomenna illalla ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Sähkösi hinnassa kellonajalla ei ole väliä. Siksi sovellus ei lähetä ilmoituksia.';
  @override
  String get ritmeElkeDag => 'Joka päivä';
  @override
  String get panelenOngeveer => 'Noin kuinka monta paneelia?';
  @override
  String panelenGeschat(String panelen) =>
      'Sovellus laskee silloin: $panelen. Suunnitelma on silloin arvio.';
  @override
  String get meerDetails => 'Lisää tietoja';
  @override
  String get meesteZon => 'eniten aurinkoa';
  @override
  String get panelenVraag =>
      'Onko sinulla aurinkopaneeleita?';
  @override
  String get contractVraag =>
      'Miten maksat sähkösi?';
  @override
  String get contractEen =>
      'Sama hinta koko päivän';
  @override
  String get contractVast =>
      'Halvempi tiettyinä tunteina';
  @override
  String get contractUur =>
      'Joka tunti tai vartti eri hinta';
  @override
  String get contractHint =>
      'Katso laskuasi. Kaksi tai useampia eri hintoja kWh:lle: halvempi tiettyinä tunteina. Yksi hinta tai sama hinta kahdesti: sama hinta koko päivän.';
  @override
  String get contractDk =>
      clockTexts('Lähes jokainen verkkoyhtiö veloittaa enemmän klo 17:00–21:00. Sovellus ottaa sen huomioon.');
  @override
  String get contractUurGeen =>
      "Sovellus ei osaa näyttää tuntihintoja paikkakunnallesi. Katso ne sähkönmyyjäsi sovelluksesta.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Sovellus ei toistaiseksi enää näytä tuntihintoja täällä: emme saa enää käyttää niitä hintoja. Katso ne sähkönmyyjäsi sovelluksesta.";
  @override
  String get welkeUren =>
      'Mitkä tunnit ovat halvempia?';
  @override
  String get eigenUren =>
      'Omat tunnit';
  @override
  String get goedkoopVan =>
      'Halpaa alkaen';
  @override
  String get goedkoopTot =>
      'asti';
  @override
  String get weekendGoedkoop =>
      'Halpaa koko viikonlopun';
  @override
  String get extraBlok =>
      'Vielä yksi halpa jakso';
  @override
  String get weekendEigenUren =>
      'Eri halvat tunnit viikonloppuna';
  @override
  String get seizoenEigenUren =>
      'Eri halvat tunnit kesällä tai talvella';
  @override
  String get seizoenUitleg =>
      'Valitse kuukaudet, joina tunnit ovat erilaiset. Muina kuukausina ovat voimassa yllä olevat tunnit.';
  @override
  String get seizoenMaanden =>
      'Minä kuukausina?';
  @override
  String get seizoenGeenMaand =>
      'Valitse vähintään yksi kuukausi. Ilman kuukautta nämä tunnit eivät ole koskaan voimassa.';
  @override
  String get seizoenWeekendVoorrang =>
      'Viikonloppuna on voimassa se, minkä valitsit viikonlopulle, myös näinä kuukausina.';
  @override
  String get nlVoorstel =>
      'Yleensä näin. Joillakin alueilla toisin: katso sopimuksesi.';
  @override
  String get prijzenVraag =>
      'Mitä kWh maksaa? Voi jättää tyhjäksi.';
  @override
  String get bandLaag =>
      'Ilmainen tai hyvin halpa';
  @override
  String get bandDal =>
      'Halvat tunnit';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Osa ohjelmasta käy halpojen tuntien aikana ($tijd).";
  @override
  String get bandMidden =>
      'Tavalliset tunnit';
  @override
  String get bandPiek =>
      'Kalliit tunnit';
  @override
  String get prijsPerKwh =>
      'Hinta / kWh';
  @override
  String get geenGoedkoopMoment =>
      'Tänään ei enää sovi yhtään halpaa hetkeä.';
  @override
  String get heleDagGoedkoop =>
      'Tänään edullisempi hintasi on voimassa koko päivän. Kellonajalla ei ole väliä.';
  @override
  String get eenPrijs =>
      'Maksat saman hinnan koko päivän. Silloin kellonajalla ei ole väliä.';
  @override
  String get prijsUitnodiging =>
      'Täytä hintasi, niin näet, mitä se säästää.';
  @override
  String get prijzenInvullen =>
      'Täytä hinnat';
  @override
  String get goedkoopTitel =>
      'Halvat tunnit ja vinkit';
  @override
  String get goedkoopUitleg =>
      clockTexts('Verrattuna päivän keskihintaan klo 07:00–22:00.');
  @override
  String get tipKop =>
      'Vinkki';
  @override
  String get tipWas30 =>
      'Pese 30\u00A0°C:ssa 40\u00A0°C:n sijaan. Silloin sähköä kuluu vain kolmannes tai enintään puolet.';
  @override
  String get tipWasEco =>
      'Valitse ohjelma eco 40-60. Se kuluttaa keskimäärin 25\u00A0% vähemmän sähköä kuin puuvillaohjelma.';
  @override
  String get tipWasVol =>
      'Pese aina täysi rumpu.';
  @override
  String get tipVaatEco =>
      'Laita astianpesukone eco-ohjelmalle. Se säästää yli 25\u00A0% sähköä.';
  @override
  String get tipVaatVol =>
      'Käynnistä astianpesukone vasta, kun se on aivan täynnä. Silloin se käy harvemmin: aina täynnä ajaminen kolme neljäsosaa täyden sijaan säästää lähes 20\u00A0% sähköä.';
  @override
  String get tipVoorspoelen =>
      'Älä huuhtele astioita etukäteen lämpimällä vedellä.';
  @override
  String get tipLijn =>
      'Tänään on aurinkoista. Ripusta pyykit ulos kuivausrummun sijaan.';
  @override
  String get tipWarmtepomp =>
      'Lämpöpumppukuivausrumpu kuluttaa noin 70\u00A0% vähemmän sähköä kuin tavallinen.';
  @override
  String get doeIk =>
      'Teen niin';
  @override
  String get nietVoorMij =>
      'Ei minulle';
  @override
  String get tipGeteld =>
      'Laskettu';
  @override
  String contractHintLand(String naam) =>
      'Laskussa sen nimi on: $naam.';
  @override
  String bron(String b) =>
      'Lähde: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} halpoina tunteina';
  @override
  String tipScheelt(String x) =>
      'Säästää ${approx(x)} joka kerta.';
  @override
  String goedkoopWeek(int n) =>
      'Tällä viikolla ${_plural(n, one: 'kerran', other: '$n kertaa')} halpoina tunteina';
  @override
  String tipsAantal(int n) =>
      'Tehdyt vinkit: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Halpaa: $uren${weekend ? ', koko viikonlopun' : ''}${zondag ? ', koko sunnuntain' : ''}${feestdagen ? ' ja pyhäpäivinä' : ''}';
  @override
  String get huisNieuweCode =>
      'Tee uusi yhdistämiskoodi';
  @override
  String get huisNieuweCodeVraag =>
      'Tee tämä, jos koodi on jollakulla, jonka ei pidä nähdä kertojasi, esimerkiksi vanhassa puhelimessa. Tämä puhelin käyttää sen jälkeen vain uutta koodia. Pyydä kotiväkeä syöttämään uusi koodi pian kerran: siihen asti se, jolla on vanha koodi, näkee yhä, mitä he jakavat.';
  @override
  String get huisNieuweCodeKnop =>
      'Tee uusi koodi';
  @override
  String get huisNieuweCodeGemaakt =>
      'Uusi koodi tehty. Lähetä se kotiväen muihin puhelimiin.';
  @override
  String get huisVerhuisd =>
      'Joku kotiväestä teki uuden koodin. Pyydä uusi koodi ja syötä se alle.';
  @override
  String get huisOpnieuwKoppelen =>
      'Varmuuskopion palauttamisen jälkeen tätä puhelinta ei ole enää yhdistetty. Yhdistä se uudelleen.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Ilmoitus ajastettu klo $tijd.',
        DayNote.sent => 'Ilmoitus lähetetty klo $tijd.',
        DayNote.heldBack => 'Klo $tijd ajastettu ilmoitus ei ole vielä tullut: Android pidättelee sitä.',
        DayNote.off => 'Ei ilmoitusta: aamuilmoitus on pois päältä.',
        DayNote.quiet => 'Ei ilmoitusta: ilmoitukset on keskeytetty.',
        DayNote.noForecast => 'Ei ilmoitusta: sääennustetta ei vielä ollut.',
        DayNote.trialOver => 'Ei ilmoitusta: kokeilu on päättynyt.',
        DayNote.trialNotStarted => 'Ei ilmoitusta: kokeilu ei ole vielä alkanut.',
        DayNote.otherZone => 'Ei ilmoitusta: puhelimesi oli eri aikavyöhykkeellä.',
        DayNote.noGoodMoment => 'Ei ilmoitusta: ei hyvää aurinkoista hetkeä.',
        DayNote.rhythm => 'Ei ilmoitusta: tämä ei ole aurinkoisimpia päiviäsi.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Ei ilmoitusta: yhtä aurinkoista kuin edellisinä päivinä, ja niistä tuli jo ilmoitus.',
        DayNote.notRun => 'Ei ilmoitusta: sovellus ei päässyt suunnittelemaan.',
      };
  @override
  String get meldingPerDag => 'Päivittäin';
  @override
  String get checkAllesGoed => 'Tässä puhelimessa kaikki on kunnossa ilmoitusta varten.';
  @override
  String get fixMeldingen => 'Ota ilmoitukset käyttöön';
  @override
  String get fixBatterij => 'Avaa akkuasetus';
  @override
  String fixUitleg(String merk) => 'Ohjeet: $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} omaa aurinkosähköä';
  @override
  String planScheelt(String money) => 'Tämä suunnitelma säästää sinulle noin $money';
  @override
  String get overzichtTitel =>
      "Säästösi";
  @override
  String get dezeWeek => 'Tällä viikolla';
  @override
  String get dezeMaand => 'Tässä kuussa';
  @override
  String get sindsBegin => 'Alusta asti';
  @override
  String waardVanaf(String money, int year) =>
      'Kun nettolaskutus päättyy ($year), saman verran omaa aurinkoa on arvoltaan ${approx(money)}. Mitä teet sitä ennen, kuuluu vielä nettolaskutukseen.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Arvio: mitä kukin käyttökerta suunnilleen kuluttaa. Raha: oman aurinkosähkön lisäosuus kertaa paljonko sen kWh on arvokkaampi kuin myyty.'
      : 'Arvio: mitä kukin käyttökerta suunnilleen kuluttaa.';
  @override
  String get overzichtSamen =>
      'Viikossa ja kuukaudessa on mukana koko kotiväki. Alusta asti: vain omat käyttökertasi.';
  @override
  String get voorwaarden => 'Käyttöehdot';
  @override
  String get koopGeldTerug =>
      "Etkö ole tyytyväinen? 14 päivän sisällä saat rahasi takaisin.";
  @override
  String get ogVraag =>
      "Ei liittymää sähköverkkoon (talo, mökki, vene, matkailuauto)";
  @override
  String get ogVraagUitleg =>
      'Mökille, veneelle, matkailuautolle tai talolle, jossa on vain paneelit ja akku. Sovellus laskee silloin kilowattitunteina ja akkuna, ei rahana.';
  @override
  String get ogTitel =>
      'Off-grid ja akku';
  @override
  String ogKort(String kwh, int pct) =>
      'Akku $kwh\u00A0kWh, ${percent(pct)} käytettävissä';
  @override
  String get ogBatterijKwh =>
      'Kuinka suuri akkusi on?';
  @override
  String get ogBatterijKwhHint =>
      'Voltit × Ah ÷ 1000. Esimerkiksi 12\u00A0V × 200\u00A0Ah = 2,4\u00A0kWh.';
  @override
  String get ogSoort =>
      'Akun tyyppi';
  @override
  String get ogLithium =>
      'Litium (LiFePO4)';
  @override
  String get ogLood =>
      'Lyijyhappo, AGM tai geeli';
  @override
  String ogBruikbaar(int pct) =>
      'Käytät enintään ${percent(pct)} akusta';
  @override
  String get ogBruikbaarUitleg =>
      'Lyijyakku kestää paljon lyhyemmän ajan, jos puret sen alle puoleen. Se kuluu myös, jos se ei pitkään aikaan lataudu täyteen. Lataa se siksi välillä täyteen.';
  @override
  String get ogVerbruik =>
      'Kulutus päivässä ilman suuria laitteita';
  @override
  String get ogVerbruikUitleg =>
      'Jääkaappi, valot, pumppu, lataus ja itse invertterisi. Ei pesukonetta: sen sovellus suunnittelee.';
  @override
  String get ogSchatten =>
      'Auta arvioimaan';
  @override
  String ogApparaat(int n) =>
      'Laite $n';
  @override
  String get ogWatt =>
      'Wattia';
  @override
  String get ogUren =>
      'Tuntia päivässä';
  @override
  String ogSchatting(String kwh) =>
      'Yhteensä ${approxKwh(kwh)} päivässä';
  @override
  String get ogOmvormer =>
      'Montako wattia invertterisi antaa?';
  @override
  String get ogOmvormerUitleg =>
      'Se lukee arvokilvessä. Jätä tyhjäksi, jos et tiedä.';
  @override
  String get ogWaarschuw =>
      'Varoita minua edellisenä iltana tiukasta päivästä';
  @override
  String get ogKaartTitel =>
      'Akkusi';
  @override
  String ogNu(int pct) =>
      'Nyt ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Tänä iltana ${approxPercent(pct)}' : 'Huomenna illalla ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Ylimääräistä tänään: ${approxKwh(kwh)} pyykille.' : 'Ylimääräistä huomenna: ${approxKwh(kwh)} pyykille.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Tänään riittää peruskulutukseen, vähän jää suurille laitteille.' : 'Huomenna riittää peruskulutukseen, vähän jää suurille laitteille.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Tänään tiukkaa: säästä sähköä tai pidä aggregaatti valmiina.' : 'Huomenna tiukkaa: säästä sähköä tai pidä aggregaatti valmiina.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Tiukkaa alkaen: ${weekdagLang(weekday)}. Pese pyykit mieluummin aiemmin.';
  @override
  String get ogGeschat =>
      'Arvio: sovellus ei tiedä, kuinka täynnä akkusi on.';
  @override
  String get ogStandKnop =>
      'Kuinka täynnä se on nyt?';
  @override
  String get ogStandVraag =>
      'Kuinka täynnä akkusi on nyt?';
  @override
  String get ogStandUitleg =>
      'Katso akkumonitorista tai invertteristä.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Ei mahdu akkuun tänään: $names.' : 'Ei mahdu akkuun huomenna: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Liian tehokas invertterillesi: $names.';
  @override
  String get ogKoudeWas =>
      "Kylmäpesu ei lämmitä vettä ja tarvitsee paljon vähemmän sähköä.";
  @override
  String get ogMeldingTitel =>
      'Huomenna akku käy vähiin';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Akkusi tyhjenee luultavasti huomenna noin klo $tijd. Säästä sähköä tai pidä aggregaatti valmiina.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Akkusi tyhjenee luultavasti huomenna. Säästä sähköä tai pidä aggregaatti valmiina.' : 'Akkusi laskee huomenna noin ${percent(pct)}:iin. Säästä sähköä.';
  @override
  String get prijsKop => 'Pörssisähkö';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Halvin aika${nacht ? ' (yöllä)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Sähkö on kallista ${isToday ? 'tänään' : 'huomenna'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Pörssihinta on negatiivinen ${isToday ? "tänään" : "huomenna"} klo $van–$tot. Sähkö on silloin päivän halvinta. Käytä silloin laitteita, joiden pitää joka tapauksessa käydä.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Pörssihinta on nyt negatiivinen, klo $tot asti. Sähkö on nyt päivän halvinta. Käynnistä nyt se, minkä pitää joka tapauksessa käydä.";
  @override
  String get prijsBron =>
      'Pörssihinnat (pörssisähkö): Energinet (www.energidataservice.dk), CC BY 4.0. Sovellus järjestää ne päivittäin.';
  @override
  String get schattingLabel =>
      "Arvio";
  @override
  String get schattingLabelUitleg =>
      "Arvio, ei pörssihinta. Napauta saadaksesi selityksen.";
  @override
  String get schattingUitlegTitel =>
      "Näin teemme tämän arvion";
  @override
  String get schattingKopEigen =>
      "Oma laskelmamme";
  @override
  String get schattingKopHoe =>
      "Näin laskemme";
  @override
  String get schattingKopGoed =>
      "Kuinka hyvä arvio on?";
  @override
  String get schattingKopBronnen =>
      "Lähteet";
  @override
  String get schattingKopNiet =>
      "Mitä emme käytä";
  @override
  String get schattingEigen =>
      "Sovelluksen tuntihinnat ovat arvio, jonka SunMoment tekee itse. Se ei ole oikea pörssihinta, ja oikea hinta voi olla erilainen. Siksi arvion kohdalla et näe summaa siitä, mitä kWh sinulle maksaa.";
  @override
  String get schattingMethodeNu =>
      "Sähköpörssi julkaisee joka päivä huomisen tuntihinnat. Sovelluksella ei ole niitä hintoja sinun maastasi, joten laskemme ne itse. Lähdemme naapurimaiden pörssihinnoista, sellaisina kuin Energinet julkaisee ne avoimella lisenssillä, ja korjaamme niitä Saksan ja Tanskan tuuli-, aurinko- ja kulutusennusteilla.";
  @override
  String get schattingMethodeVooruit =>
      "Päiville, joilla ei vielä ole hintaa, laskemme ennusteen. Katsomme vain alueen viime päivien oikeita hintoja sekä viikonpäivää ja kellonaikaa. Sääennusteita emme tässä käytä. Mitä kauempana päivä on, sitä epävarmempi arvio on.";
  @override
  String schattingFout(String cent) =>
      "Keskimäärin arvio poikkesi oikeasta hinnasta noin $cent senttiä kilowattitunnilta.";
  @override
  String schattingTop3(int n) =>
      "Kun katsotaan päivän 3 halvinta tuntia, arvio osui keskimäärin $n kertaa 10:stä oikeaan.";
  @override
  String schattingBand(int n) =>
      "Joskus näet vaihteluvälin: ”todennäköisesti välillä … – …”. $n tapauksessa 10:stä oikea hinta osui tälle välille.";
  @override
  String get schattingNietTeMeten =>
      "Emme voi mitata tätä sinun maallesi, koska meillä ei ole oikeaa hintaa. Siksi mittaamme samankaltaisilla alueilla, joiden oikean hinnan tiedämme. Sinun maassasi arvio voi osua kauemmas.";
  @override
  String get schattingAchterafGemeten =>
      "Mittaamme tämän vertaamalla arviota jälkikäteen oikeaan hintaan.";
  @override
  String schattingGemetenOp(String waar) =>
      "Mitattu: $waar.";
  @override
  String get schattingZekerHoog =>
      "Varmuus: korkea.";
  @override
  String get schattingZekerMiddel =>
      "Varmuus: keskitaso. Käytä arviota suuntana, älä lupauksena.";
  @override
  String get schattingZekerLaag =>
      "Varmuus: matala. Käytä arviota vain karkeana suuntana.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Luvut päivitettiin $datum.";
  @override
  String get schattingBronnenUitleg =>
      "Arvio on omaa työtämme, tehty avoimesta datasta. Olemme muokanneet dataa. Datan tekijät eivät ole tehneet eivätkä hyväksyneet arviota.";
  @override
  String get schattingNiet =>
      "Sinusta ei lähetetä mitään: sovellus hakee vain hinta-alueesi tiedoston, ja se on sama kaikille siellä. Kuten jokaisessa pyynnössä, palvelin näkee IP-osoitteesi (katso tietosuojaseloste). Emme käytä maksullista sähköpörssin dataa, vain avointa dataa, jolla on lisenssi tai kirjallinen lupa.";
  @override
  String get schattingTwijfel =>
      "Epävarma? Katso sähkönmyyjäsi sovelluksesta: siellä on oikea hintasi.";
  @override
  String get schattingWebsite =>
      "Lisää selitystä verkkosivuillamme";
  @override
  String get schattingNietBeschikbaar =>
      "Alueellesi ei ole nyt tuntihinnan arviota. Sovellus ei silloin käytä tuntihintoja.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "Sinun alueesi kaltaisilla alueilla arvio poikkesi oikeasta pörssihinnasta keskimäärin noin $cent senttiä kilowattitunnilta.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Muutaman päivän päähän on vaikea sanoa, mitkä tunnit ovat halvimpia. Päivän 3 halvimmasta tunnista arvio osui keskimäärin vain $n kertaa 10:stä oikeaan, suunnilleen yhtä usein kuin jos katsoisi vain edellistä viikkoa. Arvio kertoo lähinnä, tuleeko päivästä halpa vai kallis.";
  @override
  String get schattingAchtervoegsel =>
      " (arvio)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Uuden-Seelannin tuntihinnat tulevat vasta samana päivänä, yleensä aamupäivän aikana.";
  @override
  String get prijsBronNz =>
      "Tuntihinnat Uudessa-Seelannissa: Electricity Authorityn ennuste, CC BY 4.0. Sovellus järjestää ne päivittäin.";
  @override
  String prijsBronPse(String dag) =>
      "Tuntihinnat Puolassa: RCE, PSE S.A. (raporty.pse.pl), haettu $dag. Sovellus on käsitellyt tietoja ja järjestää ne päivittäin.";
  @override
  String get prijsOntarioRpp =>
      "Useimmat kotitaloudet Ontariossa maksavat kiinteää aikatariffia. Valitse tämä vain, jos sähkösi hinta muuttuu markkinoiden mukana tunneittain.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Odotettavasti halpaa${nacht ? ' (yöllä)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Odotettu tukkuhinta on negatiivinen ${isToday ? "tänään" : "huomenna"} klo $van–$tot. Sähkö on silloin luultavasti päivän halvinta. Käytä silloin laitteita, joiden pitää joka tapauksessa käydä.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Odotettu tukkuhinta on nyt negatiivinen, klo $tot asti. Sähkö on nyt luultavasti päivän halvinta. Käynnistä nyt se, minkä pitää joka tapauksessa käydä.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Odotettu tukkuhinta käyttökerran aikana: keskimäärin $prijs/kWh. Tavallisena hetkenä ($van–$tot) sinä päivänä: keskimäärin $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Odotettu tukkuhinta alle 0: $venster";
  @override
  String get prijsBronIeso =>
      "Tuntihinnat Ontariossa: IESO. © Independent Electricity System Operator; katso käyttöehdot osoitteessa www.ieso.ca. Sovellus järjestää ne päivittäin.";
  @override
  String get prijsSchattingBron =>
      'Arvioidut tuntihinnat: oma arviomme, ei pörssihinta. Tehty naapurimaiden pörssihinnoista (Lähde: Energinet, www.energidataservice.dk) ja saksalaisista ennusteista (Lähde: Bundesnetzagentur | SMARD.de), CC BY 4.0, muokattu. Todellinen hinta voi poiketa.';
  @override
  String get prijsBronAemo =>
      'Pörssihinnat (pörssisähkö) Australiassa. Lähde: AEMO. Sovellus järjestää ne päivittäin.';
  @override
  String tariefBedoelJe(String amount) =>
      'Se on liikaa yhdestä kWh:sta. Tarkoititko $amount?';
  @override
  String get tariefTitel =>
      'Sähkösi hinta';
  @override
  String get tariefPrijsKort =>
      'Sähkön hinta per kWh';
  @override
  String get tariefPrijsVraag =>
      'Paljonko maksat kilowattitunnilta? Verot ja alv mukaan lukien. Se lukee laskussasi.';
  @override
  String get tariefTerugKort =>
      'Myyntihinta per kWh';
  @override
  String get tariefTerugVraag =>
      'Paljonko saat verkkoon myydystä kilowattitunnista? Jos et saa mitään, kirjoita 0.';
  @override
  String get tariefSaldeerVraag =>
      'Minulla on nettolaskutus / mittarini pyörii takaperin';
  @override
  String get tariefSaldeerUitleg =>
      'Verkkoon syötetty sähkö vähennetään verkosta otetusta.';
  @override
  String get tariefSaldeerTot =>
      'Minkä vuoden loppuun asti?';
  @override
  String get tariefWeetNiet =>
      'En tiedä';
  @override
  String get btwFout =>
      "Kirjoita prosentti väliltä 0–50, esimerkiksi 25,5.";
  @override
  String get tariefFout =>
      'Kirjoita summa per kWh, pilkulla tai pisteellä.';
  @override
  String tariefSchatting(String gap) =>
      'Arvio maallesi: itse käytetty kWh on noin $gap arvokkaampi kuin verkkoon myyty.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Saatko kuitenkin korvauksen verkkoon myydystä sähköstä? Kirjoita silloin oma hintasi.';
  @override
  String get tariefUitnodiging =>
      'Kirjoita sähkösi hinta, niin näet, mitä se tuottaa.';
  @override
  String get tariefInvullen =>
      'Kirjoita sähkön hinta';
  @override
  String get metJouwTarief =>
      'sinun hinnallasi';
  @override
  String get tariefSaldeert =>
      'Niin kauan kuin sinulla on nettolaskutus, ajoitus säästää laskussa vähän.';
  @override
  String get tariefGeenVerschil =>
      'Sinun hinnallasi itse käytetty sähkö ei ole arvokkaampaa kuin myyty. Ajoitus tuottaa silloin vähän.';
  @override
  String maandBespaard(String money) =>
      'Säästit sillä ${approx(money)}';
  @override
  String get tariefWissen =>
      'Tyhjennä';
  @override
  String maandNaam(int month) => _kuut[month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} omalla aurinkosähköllä';
  }

  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Yhdessä: ' : ''}${_plural(runs, one: 'kerran', other: '$runs kertaa')} omalla aurinkosähköllä, '
      '$days päivänä';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Noin $kwh\u00A0kWh käytetty hyvään aikaan (arvio)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Yhdessä: ' : ''}${_plural(runs, one: 'kerran', other: '$runs kertaa')} omalla aurinkosähköllä tällä viikolla, '
      '$days päivänä';
  @override
  String get kaartSluiten => 'Sulje';
  @override
  String datumKort(DateTime d) => '${d.day}.${d.month}.';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday).toLowerCase()} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 päivää';
  @override
  String get pauzeWeek => '1 viikko';
  @override
  String get pauze2Weken => '2 viikkoa';
  @override
  String get pauzeDatum => 'Valitse päivä…';
  @override
  String pauzeTot(String datum) => 'Tauolla $datum asti';
  @override
  String pauzeKort(String datum) => 'tauolla $datum asti';
  @override
  String pauzeVandaag(String datum) => 'Ilmoitukset tauolla $datum asti';
  @override
  String pauzeCheck(String datum) =>
      'Ilmoituksesi ovat tauolla $datum asti.';
  @override
  String get pauzeWeerAan => 'Ota takaisin käyttöön';
  @override
  String get snelMorgenKort => 'Huomenna';
  @override
  String get snelMorgenLang => 'Huomisen suunnitelma';
  @override
  String get snelDelenKort => 'Jaa';
  @override
  String get snelDelenLang => 'Jaa suunnitelma';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Näin paljon aurinkoa parvekepaneelillasi ei ole ollut ${d.day}. ${maandNaam(d.month)}n jälkeen.'
      : 'Näin paljon aurinkoa katollasi ei ole ollut ${d.day}. ${maandNaam(d.month)}n jälkeen.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Näin paljon aurinkoa parvekepaneelillasi ei ole ollut $maanden kuukauteen.'
      : 'Näin paljon aurinkoa katollasi ei ole ollut $maanden kuukauteen.';
  @override
  String get perWeekKop => 'Viikossa';
  @override
  String get perWeekGeleerd => 'Niin usein käynnistit ne.';
  @override
  String get kloptGisteren => 'Osuiko eilinen?';
  @override
  String get weetJePrecies => 'Tiedätkö tarkan luvun? Syötä kWh';
  @override
  String get nietPerWeek => 'ei koskaan';
  @override
  String zetTimerOp(String uren) => 'Aseta ajastimeen $uren';
  @override
  String klaarRondZin(String tijd) => 'Valmis noin klo $tijd.';
  @override
  String startZelfRond(String tijd) =>
      'Se käynnistyy itsestään noin klo $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Aseta ${_plural(n, one: 'ajastin', other: 'ajastimet')} '
      '${vanaf == null ? 'huomenna aamulla' : 'huomenna klo $vanaf alkaen'}.';
  @override
  String planVoor({required bool isToday}) =>
      '${isToday ? 'Tämän päivän' : 'Huomisen'} suunnitelmasi';
  @override
  String get kiesEerstTimer => 'Valitse ensin ajastimesi';
  @override
  String voorstelLabel(String namen) => 'ehdotus: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Tallennettu. Vielä $n ${_plural(n, one: 'päivä', other: 'päivää')}, niin ennuste mukautuu paneeleihisi.';
  @override
  String get opbrengstLeert => 'Tallennettu. Ennuste mukautuu paneeleihisi.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Sovellus odottaa nyt ${percent(pct)} ${lager ? 'vähemmän' : 'enemmän'}. Se oppi sen $dagen syöttämästäsi päivästä.';
  // begin il
  @override
  String get ilTitel =>
      'Opi invertteristäsi';
  @override
  String get ilUitleg =>
      'Illalla sovellus lukee, kuinka paljon sähköä paneelisi tuottivat sinä päivänä. Näin ennuste sopii kattoosi yhä paremmin. Laitteen pitää mitata kaikki paneelisi.';
  @override
  String get ilWacht =>
      'Yhtään kokonaista päivää ei ole vielä mitattu. Avaa sovellus kahtena iltana peräkkäin, auringonlaskun jälkeen ja kotona.';
  @override
  String ilControle(int n) =>
      'Mitattuja päiviä: $n/5. Sen jälkeen sovellus oppii niistä.';
  @override
  String ilAnders(String paneel) =>
      'Mittaus poikkeaa paljon siitä, mitä sovellus odottaa. Siksi sovellus ei opi siitä. Mittaako laite kaikki paneelisi? Ovatko tietosi kohdassa ”$paneel” oikein?';
  @override
  String ilLeert(int n) =>
      'Sovellus oppii paneeleistasi. Mitattuja päiviä: $n.';
  @override
  String get ilWeg =>
      'Mitatut päivät on poistettu. Itse syöttämäsi tiedot säilyvät.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Sovellus odottaa nyt ${percent(pct)} ${lager ? 'vähemmän' : 'enemmän'}. Se oppi sen mitatusta tuotostasi.';
  @override
  String get ilFactorGoed =>
      'Ennuste vastaa mitattua tuottoasi.';
  @override
  String ilMarge(int pct) =>
      'Neljänä päivänä viidestä paneelisi tuottivat enintään ${percent(pct)} enemmän tai vähemmän kuin odotettiin.';
  @override
  String ilWaakhond(String titel) =>
      'Onko ”$titel” päällä? Silloin myös sovelluksen omat mittaukset lasketaan mukaan. Itse syöttämäsi tiedot menevät edelle.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Ennuste vastaa syöttämiäsi tietoja ($dagen päivää).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Hyödynnä ${isToday ? 'tämä päivä' : 'huominen'}: sen jälkeen tulee luultavasti '
      '${switch (n) { 2 => 'kaksi paljon pilvisempää päivää', 3 => 'kolme paljon pilvisempää päivää', _ => 'muutama paljon pilvisempi päivä' }}.';
  @override
  String get grijsNa => ' Sitten vähemmän aurinkoa.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Viikossa: $lijst.${geleerd ? ' Niin usein käynnistit ne.' : ''}';
  @override
  String get voorstelAanpassen => 'Muokkaa';
  @override
  String get hoeVaakPerWeek => 'Kuinka monta kertaa viikossa kukin laite käy?';
  @override
  String get geenVoorstel => 'Ei ehdotusta';
  @override
  String heroTimerNu(String namen) => 'Aseta ajastin nyt: $namen';
  @override
  String heroAanNu(String namen) => 'Käynnistä nyt: $namen';
  @override
  String get statusTimerNu => 'Aseta ajastin nyt';
  @override
  String get statusAanNu => 'Käynnistä nyt';
  @override
  String get timerGezet => 'Ajastin asetettu';
  @override
  String timerGezetRond(String tijd) =>
      'Ajastin asetettu · käynnistyy noin klo $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) =>
      'Ajastin asetettu: $apparaat';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Odotettu ${isToday ? 'tänään' : 'huomenna'}: ${approxKwh(kwh)} katoltasi';
  @override
  String get koopGratis => 'Ilmaiseksi näet edelleen päivän aurinkoisimman hetken.';
  @override
  String get koopOok => 'Osta kerran, niin saat myös:';
  @override
  List<String> get koopPunten => const [
        'Suunnitelman ajastinasetuksineen',
        'Ilmoitukset',
        'Huomisen ja tulevat päivät',
        'Widgetin',
        'Auton ja lämminvesivaraajan',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat käynnistetty';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Kirjattu.'
          : '$apparaat käynnistetty. Kirjattu.';
  @override
  String aangezetOm(String tijd) => 'Käynnistetty klo $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat on käynnistetty';
  @override
  String get opbrengstFout => 'Syötä luku, esimerkiksi 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Eilen sovellus odotti $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Tämä on enemmän kuin paneelisi voivat tuottaa päivässä. Lukeeko siinä Wh? Jaa silloin 1000:lla.";
  @override
  String andereTijdzone(String plaats) =>
      'Ajat ovat paikallista aikaa ($plaats). Ilmoitukset ovat tauolla, kun puhelimesi on toisella aikavyöhykkeellä.';
  @override
  String zonweekBespaard(String money) => 'Säästetty alusta asti: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Vuodesta $year alkaen tämä säästää noin $money';
  @override
  String get waakhond => 'Tuottovahti';
  @override
  String get waakhondUnknown =>
      'Tietoja ei ole vielä tarpeeksi. Syötä päivän tuotto silloin tällöin, niin sovellus seuraa, tuottavatko paneelisi niin kuin pitäisi.';
  @override
  String waakhondHealthy(int pct) =>
      'Paneelisi tuottavat noin ${percent(pct)} siitä, mitä sovellus odottaa. Näyttää hyvältä.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Paneelisi tuottavat noin ${percent(pct)} siitä, mitä sovellus odottaa: hieman normaalia vähemmän. Pidä silmällä (varjo, lika?).';
  @override
  String waakhondCheck(int pct) =>
      'Paneelisi ovat jo jonkin aikaa tuottaneet vain noin ${percent(pct)} siitä, mitä sovellus odottaa. Tarkista järjestelmäsi: katso invertterisi sovellusta ja soita asentajallesi, kun takuu on vielä voimassa.';
  @override
  String get voerOpbrengstIn => 'Syötä eilinen tuotto';
  @override
  String get opbrengstVraag =>
      'Montako kWh invertterisi sovellus näytti eiliselle?';
  @override
  String get opbrengstVeld => 'Eilinen tuotto';
  @override
  String get waakhondUitlegTitel => 'Mitä tuottovahti tekee?';
  @override
  String get waakhondUitleg =>
      'Sovellus laskee joka päivä, paljonko sähköä paneeliesi pitäisi tuottaa.\n\nSyötä silloin tällöin, mitä invertterisi sovellus näyttää. Tuottovahti vertaa sitten näitä kahta lukua. Vain riittävän aurinkoiset päivät lasketaan.\n\nKun olet syöttänyt vähintään 5 tällaista päivää, tuottovahti vertaa viimeksi syöttämiesi päivien (enintään 20) keskiarvoa odotettuun. Tuloksen näet täällä Tänään-näkymässä. Jos se on selvästi liian pieni, jokin voi olla vialla: invertteri, joka katkeilee, rikkinäinen paneeli, lika tai uusi varjo.\n\nSovellus käyttää syöttämiäsi tietoja myös ennusteen säätämiseen. Uusimmat päivät painavat eniten.\n\nJos et syötä mitään, tuottovahti ei tee mitään.';
  @override
  String get begrepen => 'Selvä';
  @override
  String get opslaan => 'Tallenna';
  @override
  String get annuleren => 'Peruuta';
  @override
  String get opbrengstBedankt => 'Tallennettu. Tuottovahti on asialla.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Tänään' : 'Huomenna';
    final dayLower = isToday ? 'tänään' : 'huomenna';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day noin ${percent(pct)} vähemmän parvekepaneelin kuumuuden vuoksi (arvio).'
          : '$day noin ${percent(pct)} vähemmän katon kuumuuden vuoksi (arvio).',
      ExplanationKind.heavyClouds =>
        'Paksu pilvipeite $dayLower: paneelisi tuottavat vähän.',
      ExplanationKind.mixedClouds =>
        '$day luultavasti puolipilvistä: aurinko tulee ja menee.',
      ExplanationKind.evenGrey =>
        '$day luultavasti tasaisen harmaata (sumua tai ohut pilvikerros): paneelit tuottavat koko päivän vähemmän.',
      ExplanationKind.clearCool =>
        'Selkeää ja tarpeeksi viileää – parhaat olosuhteet paneeleillesi.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: selkeää, mutta tähän aikaan vuodesta aurinko on liian matalalla parvekepaneelillesi.'
          : '$day: selkeää, mutta tähän aikaan vuodesta aurinko on liian matalalla katollesi.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Tänään aurinkoista' : 'Puolipilvistä'}: $window';
  @override
  String get tikVoorPlan => ' Napauta, niin näet koko suunnitelman.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Huomenna aurinkoista' : 'Huomenna puolipilvistä'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: aseta ajastimeen $uren tänä iltana. Silloin se on valmis huomenna noin klo $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: aseta ajastimeen $uren tänä iltana. Silloin se käynnistyy huomenna noin klo $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: aseta tänä iltana valmistumisajaksi klo $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: käynnistä huomenna klo $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: ajastimesi ei vielä ulotu niin pitkälle. Aseta se huomenna aamulla.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: ajastimesi ei vielä ulotu niin pitkälle. Aseta se klo $tijd alkaen.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Tänään vähän aurinkoa' : 'Huomenna vähän aurinkoa';
  @override
  String get widgetOud => 'Avaa SunMoment, niin saat uuden suunnitelman';
  @override
  String widgetBijgewerkt(String tijd) => 'päivitetty $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'päivitetty ${opDag(weekday)} klo $tijd';
  @override
  String get widgetPinTitel => 'Lisää SunMoment aloitusnäytölle';
  @override
  String get widgetPinUitleg =>
      'Näet päivän suunnitelman avaamatta sovellusta.';
  @override
  String get widgetPinKnop => 'Lisää widget';
  @override
  String get nietNu => 'Ei nyt';

  @override
  String get feedbackTitel => 'Palaute ja ohjeet';
  @override
  String get feedbackRij => 'Lähetä meille viesti';
  @override
  String feedbackNaar(String email) => 'Sähköpostiosoitteemme: $email';
  @override
  String get feedbackUitleg =>
      'Eikö jokin toimi, vai onko sinulla idea? Viestisi lähtee oman sähköposti- tai viestisovelluksesi kautta. Kirjoita vapaasti suomeksi.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Jokin on vialla',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Idea',
    FeedbackKind.melding => 'Ilmoitus ei tule',
    FeedbackKind.anders => 'Jotain muuta',
  };
  @override
  String get feedbackBericht => 'Viestisi';
  @override
  String get feedbackTechInfo => 'Liitä tekniset tiedot';
  @override
  String get feedbackTechUitleg =>
      'Auttaa korjaamaan ongelmia. Ei nimeä eikä osoitetta, mutta paikkasi ja asetuksesi: alla näet tarkalleen, mitä liitetään. Sähköpostisovelluksesi lähettää kuitenkin sähköpostiosoitteesi.';
  @override
  String get feedbackVersturen => 'Lähetä';
  @override
  String get feedbackKopieer => 'Kopioi';
  @override
  String get feedbackGekopieerd =>
      'Kopioitu. Liitä se sähköpostiin tai viestiin.';
  @override
  String get feedbackGeenApp =>
      'Lähettämiseen ei löytynyt sovellusta. Teksti on kopioitu; liitä se sähköpostiin tai viestiin.';
  @override
  String get feedbackGeenAppVraag =>
      'Lähettämiseen ei löytynyt sovellusta. Kopioidaanko teksti, jotta voit liittää sen itse sähköpostiin tai viestiin?';
  @override
  String get techInfoKop => 'Tekniset tiedot (voit poistaa nämä)';
  @override
  String get beoordeel => 'Arvioi SunMoment';
  @override
  String get checkTitel => 'Ilmoitusten tarkistus';
  @override
  String checkToestemming(bool ok) => ok
      ? 'SunMomentin ilmoitukset ovat päällä'
      : 'SunMomentin ilmoitukset ovat pois päältä';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'Luokka ”$naam” on päällä'
      : 'Luokka ”$naam” on pois päältä Androidissa';
  @override
  String get checkBatterijOfStop =>
      "Virransäästö voi estää ilmoituksen. Vai pakotitko SunMomentin pysähtymään puhelimen asetuksista? Silloin suunnitellut ilmoitukset ovat poissa, kunnes avaat sovelluksen uudelleen.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Akku: ei rajoituksia'
      : 'Virransäästö voi estää ilmoituksen';
  @override
  String checkGepland(bool ok) => ok
      ? 'Seuraava aamuilmoitus on ajastettu'
      : 'Aamuilmoitusta ei ole ajastettu. Normaalia, kun aurinkoa on vähän tai päivä ei ole aurinkoisimpiasi.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Sovellus ei ole vielä päivittynyt itsestään. Se tapahtuu vuorokauden sisällä.'
      : 'Päivittyi viimeksi itsestään: $tijd';
  @override
  String get openAppInstellingen => 'Avaa sovelluksen asetukset';

  @override
  String weetjesTitel(Country c) => 'Hyvä tietää';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Käynnistä laitteet peräkkäin', 'Pesukone ja astianpesukone ottavat eniten sähköä lämmittäessään. Peräkkäin suurempi osa mahtuu aurinkosähköösi.');
  static const _weetje2 = ('Kotiakku: laske ensin', 'Akun takaisinmaksu kestää usein monta vuotta. Laske omalla kulutuksellasi.');
  static const _weetje3 = ('Käytä kuivausrumpua vain, kun joku on kotona', 'Turvallisuusasiantuntijat neuvovat, ettei kuivausrumpua käytetä, kun ketään ei ole kotona. Laita palovaroitin samaan huoneeseen.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'Nettolaskutus päättyy kerralla 1. tammikuuta 2027',
        'Sitä ei pureta vähitellen. Sen jälkeen itse käytetty sähkö on paljon arvokkaampaa kuin verkkoon syötetty.',
      ),
      (
        'Kiinteä sopimus ei yleensä säilytä nettolaskutusta',
        'Vuodesta 2027 maksat energiaveroa ja arvonlisäveroa kaikesta verkkosähköstä, myös kiinteällä sopimuksella. Vain jos sopimuksesi kirjaimellisesti lupaa nettolaskutuksen, tilanne voi olla toinen. Lue se.',
      ),
      (
        'Vuodesta 2027 oma käyttö on arvoltaan noin 0,22⁠–⁠0,30\u00A0€/kWh',
        'Verkkoon syöttäminen ei tuota useimmilla kiinteillä sopimuksilla nettona juuri mitään: 0–3 senttiä/kWh.',
      ),
      (
        'Älä kytke paneeleita pois päältä',
        'Kiinteällä sopimuksella se ei kannata. Vain pörssisähkösopimuksella, negatiivisilla hinnoilla, se voi olla järkevää.',
      ),
      (
        'Kotiakku ei yleensä (vielä) kannata',
        'Se kestää usein noin 10 vuotta, mutta takaisinmaksu voi kestää 15 vuotta tai enemmän. Tukea ei ole.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'Sähköverkko on kuormitetuin klo 16:00–21:00',
        'Hallitus pyytää käyttämään silloin vähemmän sähköä. Valot, kannettava, televisio ja ruoanlaitto eivät silloin haittaa.',
      ),
      (
        'Paneelit katolle: yleensä ilman lupaa',
        'Paneelien on oltava samassa kulmassa kuin katto. Joskus lupa kuitenkin tarvitaan, esimerkiksi jos paikallinen kaava ei salli sitä. Kuntasi tietää.',
      ),
      (
        'Ilmoita aurinkopaneelisi',
        'Se on lakisääteinen velvollisuus ja hoituu sivulla energieleveren.nl. Verkkoyhtiö tarvitsee tämän tiedon.',
      ),
      (
        'Ilmoita myös kotiakkusi',
        'Onko akkusi kytketty verkkoon ja sen teho 0,8\u00A0kW tai enemmän? Rekisteröi se silloin itse sivulla energieleveren.nl.',
      ),
      (
        'Aurinkopaneelit kotiin: arvonlisävero 0\u00A0%',
        'Myös asennus on verotonta. Monitoimisista paneeleista, kuten PVT-paneeleista, aurinkokeräimistä tai ikkunapaneeleista, maksetaan kuitenkin 21\u00A0% arvonlisäveroa.',
      ),
      (
        'Alv verkkoon syötetystä sähköstä: yleensä ei tehtävää',
        'Verkkoon sähköä syöttävä on virallisesti arvonlisäverovelvollinen. Ilman alv-numeroa ja enintään 15\u00A0000 huippuwatin paneeleilla sinun ei tarvitse tehdä mitään.',
      ),
      (
        'Toukokuu on aurinkoisin kuukausi',
        'Toukokuussa aurinko paistaa Alankomaissa keskimäärin 223 tuntia, enemmän kuin minään muuna kuukautena.',
      ),
      (
        'Joulukuussa kymmenesosa kesäkuun auringonsäteilystä',
        'Koko vuorokauden aikana auringon säteily on joulukuussa vain kymmenesosa kesäkuun määrästä. Talvella paneelit tuottavat siis paljon vähemmän.',
      ),
      (
        'Länsirannikolla aurinko paistaa eniten',
        'Myös läntisillä Waddensaarilla. Merituulella kylmä merivesi saa aikaan vähemmän kumpupilviä.',
      ),
      (
        'Kesällä aurinko on voimakkaimmillaan noin puoli kaksi',
        'Ei keskipäivällä: Alankomaissa aurinko on kesällä korkeimmillaan noin puoli kaksi. Silloin se on voimakkaimmillaan.',
      ),
      (
        'Vuonna 2025 sähkön hinta oli negatiivinen 581 tuntia',
        'Sähköpörssissä, noin 7\u00A0% vuodesta. Syy: aurinko- ja tuulisähköä enemmän kuin tarvittiin aurinkoisina ja tuulisina kevät- ja kesäpäivinä.',
      ),
      (
        'Astianpesukone: valitse eco-ohjelma',
        'Se kestää pidempään mutta kuluttaa yli 25\u00A0% vähemmän sähköä kuin perusohjelma. Aina täynnä eikä kolme neljäsosaa täynnä säästää vielä lähes 20\u00A0%.',
      ),
    ],
    Country.be => const [
      (
        'Verkkoon syöttäminen tuottaa vähän',
        'Verkkoon syötetystä kWh:sta saat vain muutaman sentin. Verkkosähkö maksaa helposti 25 senttiä tai enemmän. Oman aurinkosähkön käyttö säästää eniten.',
      ),
      (
        'Tehomaksu: vältä suuria huippuja',
        'Verkkoyhtiö mittaa joka kuukausi vartin, jolloin otat verkosta eniten sähköä. Maksat näiden kuukausihuippujen 12 kuukauden keskiarvon mukaan, vähintään 2,5\u00A0kW:sta. Käynnistä laitteet peräkkäin, ei yhtä aikaa.',
      ),
      (
        'Halvat verkkotunnit klo 11–17',
        'Vuodesta 2026 päivä-/yötariffissa on halvat tunnit joka päivä klo 11–17 sekä yöllä. Se sopii aurinkoisiin tunteihin.',
      ),
      (
        'Vanhat järjestelmät: taaksepäin pyörivä mittari vuoteen 2030',
        'Ennen vuotta 2024 asennetut enintään 10\u00A0kW:n järjestelmät pitävät sen vuoden 2030 loppuun, myös digitaalisella mittarilla. Niille ajoitus tuottaa nyt vähän. Uudemmilla tai suuremmilla järjestelmillä sitä ei ole.',
      ),
      (
        'Pistorasiapaneelit: pysy alle 800 W:n',
        'Alle 800\u00A0W:n järjestelmää ei tarvitse ilmoittaa, jos sinulla on digitaalinen mittari. Vanhalla mittarilla sinun on ilmoitettava Fluviukselle 30 päivän kuluessa.',
      ),
      (
        'Tarkista kulutuksesi Mijn Fluvius -palvelusta',
        'Digitaalisella mittarilla näet siellä vartin tarkkuudella, mitä otat verkosta ja syötät verkkoon.',
      ),
      (
        'Bryssel: uudet siirtomaksut 2028 ja 2030',
        'Vuoden 2028 alusta osa siirtomaksusta riippuu kotisi käytössä olevasta tehosta, ei siitä, milloin käytät sähköä. Vuoden 2030 alusta on kolme jaksoa: huippu klo 17\u2060–\u206022, päivä klo 7\u2060–\u206017, yö klo 22\u2060–\u20607.',
      ),
      (
        'Yötariffi päättyy 1.1.2028',
        'Silloin varaajan tai varaavan lämmityksen erillinen yötariffi päättyy kokonaan, samoin signaali, joka kytkee ne päälle. Siihen asti verkko kytkee tällaisen varaajan: se ei tarvitse ajastinta.',
      ),
      _weetje2,
      (
        'Käytä kuivausrumpua, kun olet kotona',
        'Palokunta neuvoo näin. Varmista, että palovaroitin toimii.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'Heinäkuu on aurinkoisin kuukausi, ei kesäkuu',
        'Kesäkuussa päivät ovat pisimmät, mutta heinäkuussa aurinko paistaa keskimäärin eniten. Näin mittaa Belgian ilmatieteen laitos (KMI) Ucclessa.',
      ),
      (
        'Pörssisähkösopimus: hinta joka vartille',
        'Pörssisähkösopimuksessa sähkön hinta vaihtuu joka vartti. Huomisen hinnat tiedetään päivää etukäteen. Tarvitset digitaalisen mittarin.',
      ),
      (
        'Lämpöpumppuvaraaja: lämmintä vettä aurinkosähköllä',
        'Lämpöpumppuvaraaja käyttää paljon vähemmän sähköä kuin tavallinen sähkövaraaja. Anna sen lämmittää vesi, kun paneelisi tuottavat sähköä, keskipäivän aikaan.',
      ),
      (
        'Verkkoon syöttö ei kasvata huippuasi',
        'Tehomaksussa lasketaan vain sähkö, jonka otat verkosta. Vaikka paneelisi syöttävät paljon sähköä verkkoon, huippusi ei kasva.',
      ),
      (
        'Siirtomaksut 2027: noin 498\u00A0€ vuodessa',
        'Vuonna 2027 keskivertokotitalous Flanderissa maksaa sähkön siirtomaksuja noin 498\u00A0€, arvonlisävero mukaan lukien. Se on 35\u00A0€ enemmän kuin 2026.',
      ),
      (
        'Digitaalinen mittari kaikille heinäkuuhun 2029 mennessä',
        'Viimeistään 1.\u00A0heinäkuuta 2029 kaikki vanhat mittarit Flanderissa on vaihdettava digitaalisiin.',
      ),
      (
        'Stroomvoorspeller näyttää auringon ja tuulen',
        'Tämä Flanderin hallituksen sivusto arvioi joka tunti, kuinka paljon sähköä tulee auringosta ja tuulesta, myös kunnittain. Sivulla on myös ennuste huomiselle.',
      ),
      (
        'Tarif Impact: kolme hintaa päivässä',
        'Digitaalisella mittarilla voit pyytää myyjältäsi tarif Impact -hinnoittelua. Verkko maksaa silloin vähiten klo 01:00\u2060–\u206007:00 ja 11:00\u2060–\u206017:00, eniten klo 17:00\u2060–\u206022:00.',
      ),
      (
        'Myös viikonloppuna kalliita tunteja',
        'Vuodesta 2026 viikonloppu ei ole enää kokonaan halpa päivä/yö-tariffilla. Myös lauantaina ja sunnuntaina sähkö maksaa enemmän klo 07:00\u2060–\u206011:00 ja 17:00\u2060–\u206022:00.',
      ),
      (
        'Digitaalinen mittari: ilmainen, kaikille vuoden 2029 loppuun',
        'Vanhan mittarin vaihto digitaaliseen on ilmaista. Kaikkien Vallonian mittarien pitäisi olla digitaalisia 31.\u00A0joulukuuta 2029 mennessä.',
      ),
      (
        'Bryssel: älymittari pyynnöstä ilman lisämaksua',
        'Jokainen brysseliläinen kotitalous voi pyytää Sibelgaa asentamaan älymittarin ilman lisämaksua. Maksat vain uudesta liittymästä tai lisämittarista.',
      ),
      (
        'Bryssel: koko viikonloppu on halpaa aikaa',
        'Päivä/yö-mittarilla maksat Brysselissä halvan hinnan yöllä, koko viikonlopun ja virallisina pyhäpäivinä. Kalliimpi hinta koskee vain arkipäiviä päiväsaikaan.',
      ),
    ],
    Country.de => const [
      (
        'Oman sähkön käyttö kannattaa eniten',
        'Uudet pienet järjestelmät saavat noin 7,7 senttiä jokaisesta verkkoon syötetystä kWh:sta (2026). Verkkosähkö maksaa keskimäärin noin 37 senttiä. Jokainen itse käytetty kWh on siis paljon arvokkaampi.',
      ),
      (
        'Solarspitzengesetz: käytä sähköä keskipäivällä',
        'Uudet järjestelmät ilman älymittaria saavat 25.2.2025 alkaen syöttää verkkoon enintään 60\u00A0% huipputehostaan. Älymittarilla korvausta ei makseta, kun pörssihinta on negatiivinen.',
      ),
      (
        'Parvekepaneelit: verkkoon syötetty sähkö ei juuri tuota',
        'Parvekejärjestelmässä saa olla enintään 800\u00A0W:n invertteri ja 2 000\u00A0W paneeleja. Rekisteröi ne Marktstammdatenregisteriin. Verkkoon menevästä sähköstä ei juuri koskaan makseta.',
      ),
      _weetje1,
      (
        'Kotiakku: laske ensin',
        'Akku ei kannata joka kodissa. Se riippuu sähkön hinnasta, syöttökorvauksesta ja siitä, paljonko sähköä käytät illalla.',
      ),
      (
        'Käytä kuivausrumpua vain, kun joku on kotona',
        'Stiftung Warentest neuvoo, ettei kuivausrumpua käytetä valvomatta, esimerkiksi kun olet poissa. Laita palovaroitin samaan huoneeseen.',
      ),
      (
        'Latausasema tai lämpöpumppu: verkko voi rajoittaa',
        'Verkkoyhtiö saa rajoittaa uusien latausasemien, lämpöpumppujen ja kotiakkujen tehoa, mutta ei koskaan katkaista niitä kokonaan. Aikaan sidotun siirtomaksun saa vain näiden laitteiden kanssa, ja se koskee kaikkea saman mittarin sähköä.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Ei arvonlisäveroa aurinkopaneeleista ja akusta',
        'Kotisi päällä tai vieressä olevista aurinkopaneeleista et maksa arvonlisäveroa. Sama koskee invertteriä, asennusta ja kotiakkua.',
      ),
      (
        'Vuokralla tai omistusasunnossa: voit pyytää parvekepaneeleja',
        'Vuokranantajan on periaatteessa sallittava parvekepaneelit; pelkkä erilainen ulkonäkö ei ole syy kieltäytyä, päätti liittovaltion korkein oikeus. Omistusasunnossa muiden omistajien on myös sallittava ne, mutta he päättävät tavasta.',
      ),
      (
        'Ei tuloveroa aurinkosähköstäsi',
        'Se, mitä enintään 30\u00A0kWp:n paneelit omakotitalossa tuottavat, on vapaa tuloverosta. Sama koskee verkkoon syötetyn sähkön korvausta.',
      ),
      (
        'Jokaisen myyjän on tarjottava dynaaminen hinta',
        'Vuodesta 2025 jokaisen sähkönmyyjän on tarjottava dynaamista hintaa. Siihen tarvitset älymittarin. Voit pyytää sitä itse; enintään 100\u00A0euron kertamaksu katsotaan kohtuulliseksi.',
      ),
      (
        'Pörssihinta vaihtuu vartin välein',
        'Lokakuusta 2025 sähköpörssissä on hinta jokaiselle vartille. Seuraavan päivän tarjousten on oltava perillä klo 12:00, joten iltapäivällä huomisen hinnat tiedetään.',
      ),
      (
        '573 tuntia negatiivisella hinnalla',
        'Vuonna 2025 sähkön pörssihinta oli negatiivinen 573 tuntina, enemmän kuin 2024 (457 tuntia). Dynaamisella hinnalla nämä tunnit ovat halvin aika pestä pyykkiä.',
      ),
      (
        'Talvella paljon vähemmän aurinkoa',
        'Kesä- ja heinäkuussa jokaiselle neliömetrille tulee keskimäärin yli 160\u00A0kWh auringonvaloa, joulukuussa alle 20\u00A0kWh. Paneelisi tuottavat siis talvella paljon vähemmän.',
      ),
      (
        'Kylmät, aurinkoiset päivät ovat hyviä paneeleille',
        'Aurinkopaneelit toimivat kylmässä tehokkaammin. Kirkas, kylmä päivä antaa siksi melko paljon sähköä.',
      ),
      (
        'Lyhyt pesu ei säästä sähköä',
        'Lyhyt ohjelma säästää aikaa, ei energiaa. Lämpötila merkitsee paljon enemmän kuin kesto. Valitse tavalliselle pyykille Eco-ohjelma.',
      ),
      (
        'Astianpesukone: älä huuhtele ensin',
        'Täysi astianpesukone Eco-ohjelmalla kuluttaa vähemmän kuin käsin tiskaus. Älä huuhtele astioita ensin, varsinkaan lämpimällä vedellä.',
      ),
      (
        '2025: aurinkosähkön ennätysvuosi',
        'Vuonna 2025 Saksassa tuotetusta sähköstä 16\u00A0% tuli aurinkopaneeleista: 70,1\u00A0miljardia kWh. Se on eniten koko vuodessa sitten laskennan alun vuonna 2018.',
      ),
      (
        'Jaa aurinkosähkösi muiden kanssa',
        'Verkkoyhtiösi on 1.6.2026 alkaen annettava jakaa voimalasi sähköä muille verkkoalueellaan (energy sharing). Muun sähkönsä he ostavat yhä myyjältä.',
      ),
    ],
    Country.at => const [
      (
        'Oma käyttö on yleensä arvokkaampaa',
        'Moni myyjä maksaa vain noin 2⁠–⁠6 senttiä jokaisesta syötetystä kWh:sta (2026). OeMAG maksaa markkinahinnan, joka määritetään joka kuukausi uudelleen. Verkkosähkö maksaa paljon enemmän.',
      ),
      (
        'Uudet järjestelmät: verkkoyhtiö voi rajata syötön 70\u00A0%:iin',
        'Uusissa tai laajennetuissa järjestelmissä verkkoyhtiö saa rajata verkkoon syötön 70\u00A0%:iin paneelien tehosta. Koti syöttää silloin vain noin 2\u00A0% vähemmän vuodessa. Käytä aurinkoisina keskipäivinä enemmän itse.',
      ),
      _weetje1,
      (
        'Kotiakku: laske ensin',
        'Akun takaisinmaksu kestää usein monta vuotta. Jotkin osavaltiot antavat tukea, esimerkiksi Burgenland. Laske omalla kulutuksellasi.',
      ),
      _weetje3,
      (
        'Kesä: halvempi verkko klo 10:00\u2060–\u206016:00',
        'Huhtikuun 1. päivästä syyskuun 30. päivään siirtomaksu kilowattitunnilta on joka päivä klo 10:00\u2060–\u206016:00 20\u00A0% pienempi (2026). Sama aikaikkuna on käytössä myös vuonna 2027. Tarvitset älymittarin, joka mittaa kulutuksesi vartin välein.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Jaa aurinkosähköä ilman yhdistystä',
        'Uuden sähkölain (ElWG) myötä voit jakaa aurinkosähköä myös vertaissopimuksella (P2P). Yhdistystä ei enää tarvitse perustaa. Hinnasta sovitte itse, ja se voi olla myös ilmainen.',
      ),
      (
        'Energiayhteisö: vähemmän maksuja jaetusta sähköstä',
        'Uusiutuvan energian yhteisössä (EEG) jaetusta sähköstä ei makseta sähköveroa eikä uusiutuvan energian tukimaksua. Paikallisella tai alueellisella vyöhykkeellä myös siirtomaksu on pienempi.',
      ),
      (
        'Lyhyt piikki käynnistettäessä ei yksin ratkaise',
        'Uudessa hinnassa korkeimmalle piikillesi lasketaan koko vartin keskiarvo. Muutaman minuutin suuri teho laitteen käynnistyessä ei yksinään tee siitä vartista kallista.',
      ),
      (
        'Lokakuusta 2027: halvempi siirto talviöinä',
        '1. lokakuuta–31. maaliskuuta siirtomaksu on halvempi joka yö klo 23:00–05:00, ensimmäisen kerran lokakuussa 2027. Verkkoyhtiön on voitava lukea älymittarisi vartin välein.',
      ),
      (
        'Varttimittaus: usein voit kytkeä sen itse',
        'Kesän halvempaan siirtomaksuun tarvitset älymittarin, joka mittaa vartin välein. Sen voi yleensä ottaa käyttöön itse asiakasportaalissa.',
      ),
      (
        'Pörssisähkösopimus ei sovi kaikille',
        'Pörssisähkösopimuksessa hinta vaihtuu joka tunti tai jopa joka vartti, ja hinnat selviävät vasta edellisenä päivänä. Jos käytät sähköä enimmäkseen aikaisin aamulla ja illalla, kiinteä hinta on ministeriön mukaan todennäköisesti parempi.',
      ),
      (
        'Sosiaalitariffi: 6 senttiä/kWh energiasta',
        'Jos olet vapautettu ORF-maksusta (et opiskelijana), maksat energiasta vain 6 senttiä kilowattitunnilta, enintään 2 900 kWh vuodessa. Siirto, verot ja maksut tulevat lisäksi.',
      ),
      (
        'Lämpöpumppu: jopa 5 000 euroa tukea 2027',
        'Jos vaihdat öljy-, kaasu- tai hiililämmityksen tai sähköiset varaavat uunit lämpöpumppuun, saat vuonna 2027 jopa 5 000 euroa, niin kauan kuin rahaa riittää. Hae ennen kuin tilaat mitään: aiempi työ ei kelpaa.',
      ),
      (
        'Aurinko vaihtelee paljon alueittain',
        'Neusiedl am Seessä aurinko paistaa keskimäärin noin 2 100 tuntia vuodessa, Krimmlissä vain noin 1 360 tuntia. Aurinkosähkön määrä riippuu siis paljon asuinpaikasta.',
      ),
      (
        'Noin 11 GW aurinkopaneeleja',
        'Vuoden 2025 lopussa Itävallassa oli noin 11 GW aurinkopaneeleja. Pelkästään vuonna 2025 niitä tuli lisää noin 1,8 GW.',
      ),
      (
        'Enemmän sähköautoja kuin bensiini- ja dieselautoja yhteensä',
        'Lokakuussa 2026 Itävallassa rekisteröitiin 8 434 uutta sähköautoa. Toisena kuukautena peräkkäin niitä oli enemmän kuin uusia bensiini- ja dieselautoja yhteensä.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Pistorasiapaneelit: alle 800 W',
        'Alle 800 watin järjestelmä ei tarvitse verkkoliittymäsopimusta. Ilmoita verkkoyhtiölle kaksi viikkoa ennen käyttöönottoa.',
      ),
      (
        'Vuodesta 2027: suurin varttisi alkaa vaikuttaa',
        'Vuodesta 2027 verkkoyhtiösi laskuttaa myös kuukauden suurimman varttisi mukaan. Alkamisaika vaihtelee verkkoalueittain. Viimeistään 1.7.2028 se koskee kaikkia. Käytä isoja laitteita peräkkäin: silloin huippu pysyy matalana.',
      ),
    ],
    Country.ch => const [
      (
        'Oma käyttö tuo noin 15⁠–⁠20 Rp/kWh enemmän kuin verkkoon syöttäminen',
        'Vuonna 2026 verkkosähkö maksaa noin 27,7 Rp/kWh (mediaani). Verkkoon syötetystä aurinkosähköstä saa 6⁠–⁠13 Rp sähkölaitoksesta riippuen.',
      ),
      (
        'Oman sähkön käyttö kannattaa eniten',
        'Vuoden 2027 alusta verkkosähkö maksaa noin 26,5 Rp/kWh (mediaani). Verkkoon syötetystä sähköstä saa paljon vähemmän, joten oma käyttö säästää eniten.',
      ),
      (
        "Monet verkkoyhtiöt: syöttö enintään 70\u00A0%",
        "Monet verkkoyhtiöt (kuten CKW ja WWZ) sallivat uusien järjestelmien ja uudella invertterillä varustettujen järjestelmien syöttää verkkoon enintään 70\u00A0% paneelien tehosta. Laki sallii 1.1.2026 alkaen, että ne rajoittavat näin enintään 3\u00A0% vuoden tuotannosta. Käytä aurinkoisina keskipäivinä enemmän itse.",
      ),
      (
        'Vuodesta 2027 korvaus voi seurata markkinahintaa',
        'Sähkölaitoksesi voi 1.1.2027 alkaen maksaa syöttöhetken hinnan. Aurinkoisina keskipäivinä se on usein matala. Pienillä järjestelmillä on lakisääteinen vähimmäiskorvaus.',
      ),
      (
        'Tarkista yö- ja keskipäivätariffisi',
        'Moni sähkölaitos luopuu halvasta yötariffista. Osa tekee nyt keskipäivästä halvemman. Katso tariffitaulukkoa ennen kuin käytät koneita yöllä.',
      ),
      (
        'Pistorasiapaneelit: enintään 600 W',
        'Pienet pistorasiaan kytkettävät aurinkojärjestelmät ovat sallittuja 600 wattiin asti. Ilmoita verkkoyhtiölle ennen käyttöönottoa.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Aurinkosähköä naapureiden kanssa: 40\u00A0% pienempi siirtomaksu",
        "Voit 1.1.2026 alkaen perustaa saman verkkoalueen naapureiden kanssa paikallisen sähköyhteisön (LEG). Jaetusta aurinkosähköstä maksat 40\u00A0% pienemmän verkkotariffin, tai 20\u00A0%, jos sähkön on kuljettava muuntajan kautta.",
      ),
      (
        "Pienet järjestelmät: vähintään 6 Rp/kWh",
        "Alle 30 kW:n järjestelmät saavat lain mukaan verkkoon syötetystä aurinkosähköstä vähintään 6 Rp/kWh. Jos markkinahinta on alempi, verkkoyhtiö maksaa erotuksen neljännesvuosittain.",
      ),
      (
        "Jyrkät paneelit saavat bonuksen",
        "Ovatko paneelisi vähintään 75 asteen kulmassa, esimerkiksi julkisivulla? Silloin Pronovo maksaa kertakorvauksen lisäksi bonuksen: 400 CHF/kW, jos ne on rakennettu julkisivuun, ja 200 CHF/kW, jos ne on asennettu sen päälle.",
      ),
      (
        "Kertakorvaus alkaen 2 kW",
        "Pronovon kertakorvaus koskee vain vähintään 2 kW:n järjestelmiä kiinteässä paikassa. Pieni pistorasiapaneeli ei kuulu siihen.",
      ),
      (
        "2027: energia ja verkko maksavat lähes saman",
        "Vuonna 2027 tavallinen kotitalous maksaa noin 11,35 Rp/kWh itse energiasta ja 10,94 Rp verkosta (mediaani). Kuntasi hinta löytyy osoitteesta strompreis.elcom.admin.ch.",
      ),
      (
        "Dynaamiset verkkotariffit ovat nyt sallittuja",
        "Vuodesta 2026 verkkoyhtiö saa periä dynaamista verkkotariffia, joka palkitsee käytön, kun verkko on hiljainen. Jos se on vakiotariffi, yhtiön on tarjottava myös tariffi ilman dynaamista osaa.",
      ),
      (
        "Pesukone: noin 10\u00A0% sähköstäsi",
        "Pesukone käyttää keskimäärin noin 10\u00A0% kotitalouden sähköstä. Valitse säästöohjelma 20\u2060–\u206030 asteessa: se kestää kauemmin, mutta pikaohjelma kuluttaa paljon enemmän sähköä ja vettä.",
      ),
      (
        "Astianpesukone voittaa käsitiskin",
        "Moderni astianpesukone käyttää samoihin astioihin puolet vähemmän vettä ja neljänneksen vähemmän sähköä kuin käsin tiskaaminen. Käynnistä se vasta täytenä, äläkä huuhtele astioita ensin.",
      ),
      (
        "Aurinkosähkö kattaa lähes 14\u00A0% kulutuksesta",
        "Vuonna 2025 Sveitsin aurinkopaneelit tuottivat 7948 GWh sähköä. Se on 13,7\u00A0% kaikesta sähköstä, jonka maa käytti sinä vuonna.",
      ),
      (
        "Huhtikuussa aurinkosähkö oli vain 2,3 Rp arvoista",
        "Huhtikuussa 2026 aurinkosähkö oli markkinoilla keskimäärin vain 2,3 Rp/kWh arvoista (ilman arvonlisäveroa). Verkkosähkö maksaa yli kymmenen kertaa enemmän. Oma käyttö kannattaa siis keväällä erityisesti.",
      ),
      (
        "Katso, paljonko aurinkoa kattosi saa",
        "Sivustolla sonnendach.ch liittovaltio näyttää jokaiselle katolle, paljonko sähköä ja lämpöä se voi tuottaa. Julkisivuille on myös oma versio.",
      ),
      (
        "Auto seisoo 23 tuntia vuorokaudessa",
        "EnergieSchweizin mukaan henkilöauto seisoo keskimäärin 23 tuntia vuorokaudessa. Sähköauton ehtii siis usein ladata auringon paistaessa.",
      ),
    ],
    Country.li => const [
      (
        'Kysy, mitä saat verkkoon syötetystä sähköstä',
        'Vertaa verkkoon syötetyn sähkön korvausta sähkösi hintaan. Jos verkkosähkö maksaa enemmän, oma käyttö säästää eniten.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'Vuodesta 2027: suurin varttisi lasketaan',
        'Vuoden 2027 alusta Liechtensteinische Kraftwerke (LKW) veloittaa 2,10 CHF/kW kuukauden suurimmasta varttitehostasi ja lisäksi 2,10 Rp/kWh klo 17\u2060–\u206022. Käynnistä laitteet yksi kerrallaan.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Syöttö verkkoon: jokaisen vartin pörssihinta',
        'LKW:n markkinahintaisessa korvauksessa verkkoon syötetty sähkö saa jokaisen vartin pörssihinnan, mutta ei koskaan alle nollan. Aurinkoisina iltapäivinä hinta on usein matala: silloin oma käyttö kannattaa eniten.',
      ),
      (
        '303 tuntia hinta alle nollan',
        'Vuonna 2025 sähköpörssin hinta oli alle nollan 303 tuntia. Aurinkopaneelien yleistyessä tätä tapahtuu yhä useammin. Alimmillaan hinta oli 11. toukokuuta klo 13:00\u2060–\u206014:00.',
      ),
      (
        'Verkko maksaa kesällä vähemmän',
        'Vuonna 2027 LKW:n verkko maksaa 6,70 Rp/kWh 1.4.\u2060–\u206030.9. Lokakuusta maaliskuuhun se on 8,80 Rp/kWh (ilman arvonlisäveroa).',
      ),
      (
        'LKWfree: vuodesta 2027 hinta vartin välein',
        'Vuodesta 2027 dynaaminen LKWfree-hinta seuraa jokaisen vartin pörssihintaa, ja päälle tulee 1,40 Rp/kWh. Huomisen hinnat näet päivää aiemmin.',
      ),
      (
        'Uusi hinnoittelu? Vain 1.1. tai 1.7. alkaen',
        'LKW:llä voit vaihtaa hinnoittelua vain 1. tammikuuta tai 1. heinäkuuta alkaen. Ilmoita kaksi kuukautta etukäteen: heinäkuun vaihtoon siis viimeistään huhtikuun lopussa.',
      ),
      (
        'Aurinkopaneelit: valtio maksaa 650 CHF/kWp',
        'Olemassa olevalle katolle valtio antaa 650 CHF kilowattipiikiltä, eli 10 kWp:lle 6 500 CHF. Kunta antaa yleensä lisäksi enintään saman verran. Kysy omasta kunnastasi.',
      ),
      (
        'Tuki? Ensin myönnös, sitten työt',
        'Aloita aurinkopaneelit tai lämpöpumppu vasta, kun tuki on myönnetty. Jos aloitat aiemmin, menetät oikeuden tukeen.',
      ),
      (
        'Lämpöpumppuvaraaja: 750 CHF tukea',
        'Lämpöpumppuvaraajaan käyttövedelle valtio antaa 750 CHF. Tukea saa yksi varaaja asuntoa kohti.',
      ),
      (
        'Joka kolmas rakennus tekee aurinkosähköä',
        'Vuoden 2025 lopussa Liechtensteinissa oli 3 852 aurinkovoimalaa, yhteensä 87,1 MWp. Noin kolmannes kaikista rakennuksista tekee siis omaa aurinkosähköä.',
      ),
      (
        'Pese 20 asteessa',
        'Vähän likainen pyykki puhdistuu hyvin 20 asteessa, sanoo LKW. Se säästää jopa 70\u00A0% energiaa verrattuna 60 asteen pesuun.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Pistorasiapaneelit: enintään 600 W',
        'Pienet pistorasiaan kytkettävät aurinkojärjestelmät ovat sallittuja 600 wattiin asti. Ilmoita järjestelmäsi LKW:lle. LKW mukauttaa mittarisi maksutta.',
      ),
    ],
    Country.lu => const [
      (
        'Syöttää verkkoon vai käyttää itse?',
        'Tarkista, mitä saat verkkoon syötetystä sähköstä, ja vertaa sitä sähkösi hintaan. Jos verkkosähkö maksaa enemmän, oma käyttö kannattaa eniten.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Kiinteä korvaus vuonna 2027 aloittaville',
        'Jos enintään 10 kWp:n järjestelmäsi alkaa syöttää sähköä verkkoon vuonna 2027, kiinteä korvaus on 0,1293 euroa kilowattitunnilta. 10–30 kWp:n järjestelmille se on 0,1215 euroa.',
      ),
      (
        'Klimabonus tai kiinteä korvaus',
        'Jos saat Klimabonus-tukea uusiin aurinkopaneeleihin, luovut kiinteästä korvauksesta verkkoon syötetystä sähköstä. Ylijäämän saat silti myydä markkinahintaan.',
      ),
      (
        'Klimabonus suoraan laskusta',
        'Klimabonus uusiin aurinkopaneeleihin, akun kanssa tai ilman, voidaan 1.1.2027 alkaen vähentää suoraan laskusta. Yrityksen on annettava koko summa sinulle alennuksena.',
      ),
      (
        'Kotiakku: jopa 2\u00A0250 euroa Klimabonus-tukea',
        'Aurinkopaneelien kotiakkuun saat Klimabonus-tukea. Akun on oltava vähintään 2 kWh; 9 kWh:sta alkaen saat enimmäistuen, 2\u00A0250 euroa.',
      ),
      (
        'Lämpöpumppu: suurempi Klimabonus kesäkuun 2027 loppuun',
        'Jos tilaat lämpöpumpun olemassa olevaan asuntoon viimeistään 30.6.2027, Klimabonus on suurempi. Laskun on silloin oltava päivätty viimeistään 31.12.2028.',
      ),
      (
        'Älymittarisi mittaa vartin välein',
        'Creosin Smarty-mittari tallentaa sähkönkulutuksesi vartin välein. Mittarissa on liitäntä erilliselle näytölle tai älykodin järjestelmälle.',
      ),
      (
        'Heinäkuu: kuusi kertaa enemmän aurinkoa kuin joulukuu',
        'MeteoLuxin mukaan aurinko paistaa heinäkuussa keskimäärin noin kuusi kertaa niin kauan kuin joulukuussa. Paneelisi tuottavat siis talvella paljon vähemmän.',
      ),
      (
        'Aurinko on suurin sähkönlähde',
        'Vuonna 2025 Luxemburgissa tuotetusta sähköstä 34\u00A0% tuli auringosta. Aurinkosähkö ohitti tuulen ensimmäistä kertaa.',
      ),
      (
        'Vanhempi järjestelmä? Maksuton siirto omaan käyttöön',
        'Syöttääkö vanhempi järjestelmäsi kaiken sähkön verkkoon? Voit siirtyä käyttämään sen itse ilman lisäkuluja. Ota siitä yhteyttä verkkoyhtiöösi.',
      ),
      (
        'Kuivausrumpu: valitse silityskuiva',
        'Silityskuiva-ohjelma kuluttaa vähemmän energiaa kuin kaappikuiva. Vielä parempi: kuivaa pyykki ulkona ja linkoa se ensin kunnolla.',
      ),
      (
        'Sähkön hinnan tuki jatkuu 2027',
        'Hallitus on sopinut maksavansa vuonna 2027 edelleen 4 senttiä kilowattitunnilta (sis. alv) sähkösi hinnasta. Tuki koskee kotitalouksia, jotka käyttävät alle 25\u00A0000 kWh vuodessa.',
      ),
      (
        'Siirtomaksut: seuraa tehoasi',
        'Jokaisella kotitaloudella on 1.1.2025 alkaen viiteteho. Jos käytät enemmän sähköä yhtä aikaa, ylimenevä osa maksaa enemmän kilowattitunnilta. Useimmille kotitalouksille ero on toistaiseksi pieni. Laitteiden käyttö peräkkäin auttaa.',
      ),
    ],
    Country.gb => const [
      (
        'Oma aurinkosähkö on arvokkaampaa kuin myyty',
        'Jokainen itse käytetty kWh säästää noin 33\u00A0penniä tammi–maaliskuun 2027 hintakaton mukaan. Useimmat syöttötariffit maksavat 3–15\u00A0penniä yksiköltä.',
      ),
      (
        'Tarkista, mitä syöttötariffisi maksaa',
        'Suurten myyjien on maksettava enemmän kuin 0\u00A0penniä jokaisesta syötetystä yksiköstä. Jotkut maksavat vain noin 3\u00A0penniä; omille asiakkaille tarkoitetut tariffit maksavat usein 12–15\u00A0penniä. Syötetyn sähkön ostajan ei tarvitse olla sama kuin sähkönmyyjäsi.',
      ),
      (
        'Vanha Feed-in Tariff? Jokainen käytetty yksikkö lasketaan',
        'Vanhalla Feed-in Tariffilla ilman syöttömittaria syötöksi lasketaan yleensä puolet paneeliesi tuotosta. Suurempi oma käyttö ei pienennä tätä korvausta.',
      ),
      (
        'Pistorasiapaneelit sallittu 27. elokuuta 2026 alkaen',
        'Englannissa, Skotlannissa ja Walesissa saat käyttää yhtä hyväksyttyä, enintään 800\u00A0W:n pistorasiasarjaa kotia kohden. Osta valmis sarja. Pohjois-Irlannissa se ei ole vielä sallittua.',
      ),
      (
        'Ei arvonlisäveroa sähköstä 31. maaliskuuta 2027 asti',
        'Kotitalouksien sähkö on arvonlisäverotonta 1.10.2026–31.3.2027. Myös asentajan asentamien aurinkopaneelien ja akkujen ALV on siihen asti 0\u00A0%.',
      ),
      (
        'Pohjois-Irlanti: oma käyttö kannattaa eniten',
        'Power NI on heinäkuusta 2026 veloittanut noin 34\u00A0penniä yksiköltä arvonlisävero mukaan lukien. Syötöstä se maksaa 11,88\u00A0penniä yksiköltä 1.10.2026\u2060–\u206030.9.2027, kerran vuodessa.',
      ),
      (
        'Sähköauto: latausasema voi aloittaa myöhemmin',
        'Uudet kotilatausasemat välttävät oletuksena arkipäivien kiireisimpiä tunteja. Voit muuttaa sen. Ne voivat myös aloittaa jopa puoli tuntia asetettua myöhemmin. Lataus voi siis alkaa näytetyn ajan jälkeen.',
      ),
      (
        'Käytä kuivausrumpua vain, kun joku on kotona',
        'Cornwallin pelastuslaitos neuvoo, ettei pesukonetta tai kuivausrumpua jätetä koskaan käymään yöllä tai ilman valvontaa. Lontoon palokunta neuvoo puhdistamaan kuivausrummun suodattimen joka kerran jälkeen.',
      ),
      (
        'Lämpöpumppukuivausrumpu? Tarkista takaisinveto',
        'Lontoon palokunta pyytää lopettamaan tiettyjen lämpöpumppukuivausrumpujen käytön. Merkit: Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona ja Montpellier. Tarkista omasi ja anna korjata se.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: halvat tunnit ovat yleensä yöllä',
        'Economy 7 -tariffissa saat joka yö seitsemän halvempaa tuntia, yleensä 00:00–07:00. Tarkat tunnit riippuvat sähkönmyyjästä ja mittarista. Katso laskustasi.',
      ),
      (
        'Sähkö on kalleinta alkuillasta',
        'Tukkumarkkinoilla sähkö on yleensä kalleinta iltahuipun aikaan ja halvinta yöllä. Ofgem mainitsee iltahuipuksi 16:00–19:00.',
      ),
      (
        'Palkkio vähemmästä sähköstä ruuhka-aikaan',
        'Sähköjärjestelmää johtavan NESOn Demand Flexibility Service -palvelussa sähkönmyyjäsi voi palkita sinut, kun käytät ruuhka-aikaan vähemmän sähköä. Tarvitset älymittarin. Väliin jättäminen ei maksa mitään.',
      ),
      (
        'Kuinka puhdasta sähkösi on? Katso päiviä eteenpäin',
        'NESO ennustaa Ison-Britannian jokaiselle alueelle, kuinka puhdasta sähkö on, yli neljä päivää eteenpäin, sivulla carbonintensity.org.uk. Käytä laitteita, kun sähkö on puhtainta.',
      ),
      (
        'Ajastin: enintään päivä eteenpäin',
        'Lain mukaan uuden pesukoneen, kuivaavan pesukoneen tai astianpesukoneen ajastusta ei voi asettaa yli päivän päähän. Aseta se siis aikaisintaan aurinkoisia tunteja edeltävänä päivänä.',
      ),
      (
        'Pistorasiapaneeli Englannissa: ei puun päälle',
        'Ilman rakennuslupaa pistorasiapaneelia ei saa Englannissa kiinnittää puiseen seinään, parvekkeeseen, aitaan tai porttiin eikä puuverhoukseen. Valitse paikka, joka ei ole puuta.',
      ),
      (
        'Ei tuloveroa myymästäsi aurinkosähköstä',
        'Et maksa tuloveroa sähköstä, jonka myyt kotisi paneeleista. Ehto: et aio tuottaa paljon enempää sähköä kuin kotisi käyttää.',
      ),
      (
        'Shetland: toukokuu on aurinkoisempi kuin kesäkuu',
        'Lerwickissä Shetlandilla aurinko paistaa toukokuussa keskimäärin noin 192 tuntia, enemmän kuin kesäkuussa (148 tuntia). Joulukuussa vain noin 21 tuntia.',
      ),
      (
        'Pohjois-Irlanti: Economy 7 seuraa kelloa',
        'Power NI:llä seitsemän halpaa tuntia ovat talviaikaan 01:00–08:00 ja kesäaikaan 02:00–09:00. Ne siirtyvät, kun kelloja siirretään.',
      ),
      (
        'Pohjois-Irlanti: toukokuu on aurinkoisin kuukausi',
        'Pohjois-Irlannissa aurinko paistaa eniten toukokuussa ja vähiten joulukuussa. Heinä- ja elokuussa aurinkoa on usein odotettua vähemmän, kun pilviä ja länsituulta on enemmän.',
      ),
    ],
    Country.fr => const [
      (
        'Oma aurinkosähkö on arvoltaan noin 0,19 €/kWh',
        'Verkkosähkö maksaa noin 0,20\u00A0€/kWh (tarif Bleu Base 1.8.2026 alkaen). Uudet järjestelmät (5.6.2026 alkaen) saavat vain 0,011\u00A0€ jokaisesta verkkoon syötetystä kWh:sta.',
      ),
      (
        'Ei enää aurinkobonusta uusille järjestelmille',
        'Uudet järjestelmät eivät 5.6.2026 alkaen enää saa ”prime à l’autoconsommation” -tukea, ja syöttökorvaus laski 0,011 euroon/kWh. Vanhemmat sopimukset pitävät hintansa 20 vuotta.',
      ),
      (
        'Halvat tunnit siirtyvät iltapäivään',
        'Enedis siirtää osan ”heures creuses” -tunneista iltapäivään vuodenajan mukaan. Tarkista laskusi: tuntisi ovat voineet muuttua.',
      ),
      (
        'Pistorasiasarja: ilmoita ensin Enedisille',
        'Plug-and-play-aurinkosarja on ilmoitettava Enedisille maksuttomalla CACSI-sopimuksella. Verkkoon menevästä sähköstä ei makseta. Käytä siis koneita, kun sarja tuottaa.',
      ),
      (
        'Tempo: käytä aurinkosähköä punaisina päivinä',
        'Tempo-sopimuksella huipputuntien sähkö maksaa 22 punaisena päivänä yli 0,70\u00A0€/kWh. Käytä punaisena päivänä koneita aurinkosähköllä tai odota sinistä päivää.',
      ),
      (
        'Käytä kuivausrumpua vain, kun olet kotona',
        'Palomies neuvoo, ettei kuivausrumpua käytetä, kun olet poissa tai nukut. Puhdista nukkasuodatin joka käytön jälkeen. Joka kodissa pitää olla palovaroitin.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Paneelit katolle? Ensin kunnalle',
        'Aurinkopaneeleista katolle jätetään ensin ”déclaration préalable” mairieen. Kun hakemus on valmis, kunnalla on 1 kuukausi aikaa vastata. Jos vastausta ei tule ajoissa, se on yleensä kyllä.',
      ),
      (
        '5,5\u00A0%:n arvonlisävero pienille aurinkojärjestelmille',
        'Enintään 9 kW:n paneeleissa asunnossa arvonlisävero on 5,5\u00A0% eikä 20\u00A0%. Asentajalla on oltava pätevyys ja sähkö on käytettävä paikan päällä. Kotiakku ei kuulu tähän.',
      ),
      (
        'Enintään 3 kWp: ei veroa myydystä sähköstä',
        'Raha enintään 3 kWp:n järjestelmän sähköstä on vapaa tuloverosta ja sosiaalimaksuista. Tämä koskee kaiken tai vain ylijäämän myyntiä, jos järjestelmä ei ole työkäytössä.',
      ),
      (
        'Tempo: huomisen väri klo 10:30',
        'RTE julkaisee joka päivä klo 10:30 seuraavan päivän Tempo-värin. Näin tiedät ajoissa, kannattaako pesukone laittaa päälle tänään vai huomenna.',
      ),
      (
        '24. ja 31. joulukuuta eivät ole koskaan punaisia',
        '1.11.2026 alkaen 24. ja 31. joulukuuta eivät voi enää olla punaisia Tempo-päiviä. Ne voivat yhä olla sinisiä tai valkoisia.',
      ),
      (
        'Yöllä aina vähintään 5 halpaa tuntia',
        'Vaikka halpoja tunteja on iltapäivällä, yöllä sinulle jää vähintään 5 halpaa tuntia peräkkäin klo 23–7.',
      ),
      (
        'Lämminvesivaraaja ajastimella? Säädä se itse',
        'Mittariin kytketty varaaja seuraa uusia halpoja tunteja itsestään. Jos käytät erillistä ajastinta, muista säätää se, kun tuntisi muuttuvat.',
      ),
      (
        'Säännelty hinta muuttuu helmi- ja elokuussa',
        'Tarif Bleu muuttuu kahdesti vuodessa, helmikuussa ja elokuussa. Tarkista silloin, säästääkö käytön siirtäminen yhä yhtä paljon.',
      ),
      (
        'Keskipäivällä sähkö maksaa joskus alle nollan',
        'Vuonna 2025 tukkuhinta oli negatiivinen 513 tuntia, enimmäkseen keskipäivällä huhtikuusta elokuuhun. Kiinteällä hinnalla et näe tätä laskussasi.',
      ),
      (
        'Etelässä on lähes kaksi kertaa enemmän aurinkoa',
        'Brestissä ja Rouenissa aurinko paistaa noin 1 500 tuntia vuodessa, Marseillessa noin 2 800. Mitä etelämpänä asut, sitä enemmän sähköä paneelisi tekevät.',
      ),
      (
        'EcoWatt: sähkön sääennuste',
        'RTE:n ja ADEMEn EcoWatt näyttää, kuinka kuormitettu verkko on. Vihreä: ei hälytystä. Oranssi: verkko on tiukalla. Punainen: hyvin tiukalla, ja ilman pienempää kulutusta tulee katkoja.',
      ),
      (
        'Kotiakku: Ranskassa harvoin kannattava',
        'Photovoltaique.infon mukaan akku omalle aurinkosähkölle kannattaa Ranskassa harvoin, koska se maksaa paljon. Käytä mieluummin laitteita, kun aurinko paistaa.',
      ),
    ],
    Country.dk => const [
      (
        'Oman aurinkosähkön käyttö kannattaa yhä enemmän kuin myynti',
        'Ylijäämästä maksetaan tunnin markkinahinta, keväällä keskipäivällä usein vain noin 20 äyriä/kWh. Ostosähkö maksaa paljon enemmän, koska siirtomaksut ja arvonlisävero tulevat päälle.',
      ),
      (
        'Vältä talvella klo 17⁠–⁠21',
        'Useimmat verkkoyhtiöt perivät 1.10.–31.3. korkeimman tariffinsa klo 17–21. Radiuksella se on talvella 2026\u2060–\u206027 noin 100 äyriä/kWh, kun yöllä noin 11 äyriä.',
      ),
      (
        'Sähkövero on lähes nolla vuosina 2026 ja 2027',
        'Elafgift on noin 1 äyri/kWh 1.1.2026–31.12.2027. Aiemmin se oli noin 90 äyriä. Sähkö on halvempaa, joten käytön siirtäminen aurinkoon säästää hieman vähemmän.',
      ),
      (
        'Parvekepaneelit: ei tavalliseen pistorasiaan',
        'Tanskassa aurinkopaneeleita ei saa kytkeä tavallisella pistotulpalla ja pistorasialla. Parvekepaneelit ovat sallittuja vain, jos valtuutettu sähköasentaja kytkee ne kuten tavallisen järjestelmän.',
      ),
      (
        'Kuivausrumpu: palovaroitin ja puhdas suodatin',
        'Boliusin mukaan toimiva palovaroitin voi pelastaa henkiä tulipalossa: testaa se säännöllisesti. Puhdista kuivausrummun nukkasuodatin joka kerran jälkeen.',
      ),
      (
        'Siirtomaksu vaihtelee päivän mittaan',
        'Forbrugerrådet Tænkin mukaan siirtomaksu vaihtelee päivän mittaan, oli hinta kiinteä tai vaihtuva. Talvella se on yleensä korkein klo 17:00\u2060–\u206021:00. Siirrä halvimpiin tunteihin se, minkä voit.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Älä sammuta pakastinta kalliina tunteina',
        'Tanskan energiavirasto sanoo: älä sammuta pakastinta säästääksesi muutaman kruunun. Ruoka säilyy huonommin, ja sen jälkeen pakastin käyttää enemmän sähköä jäähtyäkseen taas.',
      ),
      (
        'Pitkä eco-ohjelma kuluttaa vähemmän',
        'Sparenergin mukaan lyhyt astianpesuohjelma kuluttaa usein enemmän energiaa kuin pitkä eco-ohjelma. Valitse eco ja anna sen käydä rauhassa, kun aurinko paistaa.',
      ),
      (
        'Ajastettu käynnistys ei maksa juuri mitään',
        'Sparenergin mukaan käynnistystä odottava pesukone kuluttaa vain muutaman watin. Myöhempi käynnistys kannattaa kiinteälläkin kWh-hinnalla: sähkön siirto on yöllä halvempaa.',
      ),
      (
        'Eniten aurinkoa Kattegatin ympärillä ja Bornholmissa',
        'Tanskassa aurinko paistaa keskimäärin noin 1669 tuntia vuodessa (1991–2020). Eniten aurinkoa saavat Kattegatin alue ja Bornholm, vähiten Keski-Jyllanti.',
      ),
      (
        'Kesäkuussa viisi kertaa enemmän aurinkoa kuin joulukuussa',
        'Yleensä aurinko paistaa kesäkuussa noin 227 tuntia ja joulukuussa vain noin 43 tuntia (DMI, 1991–2020). Talvella paneelit tuottavat siis paljon vähemmän sähköä.',
      ),
      (
        'Paneelit toimivat ilman näkyvää aurinkoakin',
        'Tanska ei ole maa, jossa on eniten aurinkotunteja. Silti aurinkosähkö toimii siellä hyvin, sanoo Energistyrelsen: auringon ei tarvitse näkyä, jotta paneelit tuottavat sähköä.',
      ),
      (
        'Maailman ensimmäinen merituulipuisto',
        'Maailman ensimmäinen merituulipuisto on tanskalainen: Vindeby Lollandin edustalla vuodelta 1991. Nykyään yli 40\u00A0% Tanskan sähköstä tulee tuulivoimaloista.',
      ),
      (
        'Noin 175\u00A0000 aurinkovoimalaa',
        'Tanskassa oli 30.9.2026 verkkoon liitettynä 175\u00A0455 aurinkovoimalaa, yhteensä noin 5\u00A0468\u00A0MW.',
      ),
      (
        'Joka neljäs auto on sähköauto',
        'Lokakuun 2026 lopussa Tanskassa oli 741\u00A0200 sähköautoa: 24,9\u00A0% kaikista henkilöautoista. Lähes 9/10 niistä on kotitalouksien.',
      ),
      (
        'Auto pistorasiassa: enintään 6\u00A0A',
        'Tavallinen tanskalainen pistorasia kestää pitkään vain 6\u00A0A, sanoo Sikkerhedsstyrelsen. Parempi: latausryhmä omalla vikavirtasuojalla, valtuutetun sähköasentajan tekemänä (Bolius).',
      ),
      (
        'Verovähennys paneelien tai lämpöpumpun asennuksesta',
        'Aurinkopaneelien (myös akun kanssa) tai lämpöpumpun asennuksen työ kuuluu håndværkerfradragiin: enintään 9\u00A0200\u00A0kr henkilöltä vuonna 2027 (9\u00A0000\u00A0kr vuonna 2026). Materiaalit eivät kuulu; älä maksa käteisellä.',
      ),
      (
        'Aurinkosähkön myynti: verotonta 7\u00A0000\u00A0kr asti',
        'Itse käyttämäsi sähkö on verotonta. Jos myyt yli 7\u00A0000\u00A0kr:lla vuodessa, yleensä 60\u00A0% ylimenevästä osasta lasketaan tuloksi (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Oman aurinkosähkön käyttö kannattaa usein eniten',
        'Tarkista, mitä saat verkkoon syöttämästäsi sähköstä ja mitä maksat verkkosähköstä. Maksaako ostaminen enemmän? Käytä silloin omaa sähköäsi, kun aurinko paistaa.',
      ),
      (
        'Säännöt vaihtelevat maittain',
        'Nettolaskutus, syöttökorvaus, pistorasiapaneelit ja verkkotariffit vaihtelevat maittain ja joskus alueittain. Kysy verkkoyhtiöltäsi tai sähkönmyyjältäsi, mikä koskee sinua.',
      ),
      (
        'Pistorasiapaneelit: tarkista säännöt ensin',
        'Joissakin maissa pieniä paneeleita saa kytkeä pistorasiaan. Toisissa vain sähköasentaja saa kytkeä ne.',
      ),
      (
        'Kuivausrumpu: vain kun olet kotona',
        'Käytä kuivausrumpua vain, kun olet kotona ja hereillä. Puhdista nukkasuodatin joka käytön jälkeen. Varmista, että palovaroitin toimii.',
      ),
      (
        'Ennuste voi olla täällä epätarkempi',
        'Täällä ennuste tulee säämallista, ei läheisistä mittauksista. Pilvi voi tulla aiemmin tai myöhemmin kuin malli näyttää. Katso myös itse taivaalle.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Eteläinen pallonpuolisko: kesä joulukuussa',
        'Asutko päiväntasaajan eteläpuolella? Siellä kesä on joulukuun tienoilla ja talvi kesäkuun tienoilla. Aurinkoisimmat kuukaudet osuvat vuodenvaihteeseen.',
      ),
      (
        'Tammikuussa Maa on lähimpänä aurinkoa',
        'Silti pohjoisessa on silloin talvi. Vuodenajat johtuvat Maan akselin kallistumasta, eivät etäisyydestä aurinkoon.',
      ),
      (
        'Aurinkokeskipäivä siirtyy vuoden mittaan',
        'Hetki, jolloin aurinko on korkeimmillaan, on aurinkokeskipäivä. Se siirtyy vuoden mittaan, joten se ei osu joka päivä samaan kellonaikaan.',
      ),
      (
        'Aurinkopaneelit pitävät kylmästä',
        'Aurinkokennot toimivat yleensä parhaiten matalissa lämpötiloissa. Aurinkoinen ja viileä päivä on siis hyvä paneeleillesi.',
      ),
      (
        'Pyykki: suurin osa energiasta lämmittää vettä',
        'Noin 90\u00A0% pesukoneen energiasta kuluu veden lämmittämiseen. Viileämpi pesu kuluttaa paljon vähemmän sähköä.',
      ),
      (
        'Astianpesukone: täyteen, ei esihuuhtelua',
        'Astianpesukone kuluttaa suunnilleen yhtä paljon sähköä ja vettä puolillaan kuin täynnä. Esihuuhtelu vie lisää vettä ja energiaa: kaavi vain ruoantähteet pois.',
      ),
      (
        'Lämpöpumppukuivausrumpu: paljon vähemmän sähköä',
        'Lämpöpumppukuivausrumpu kuluttaa noin 70\u00A0% vähemmän energiaa kuin tavallinen kuivausrumpu.',
      ),
      (
        'Ensimmäinen käyttökelpoinen aurinkokenno on vuodelta 1954',
        'Bell Telephonen tutkijat Yhdysvalloissa tekivät vuonna 1954 ensimmäisen aurinkokennon, josta oli todella hyötyä. Paneelisi perustuvat siihen.',
      ),
      (
        'Vuonna 2025 aurinko ohitti tuulen',
        'Vuonna 2025 aurinkopaneelit tuottivat maailmassa ensimmäistä kertaa enemmän sähköä kuin tuulivoimalat: 2\u00A0778 TWh, 30\u00A0% enemmän kuin 2024.',
      ),
      (
        'Lähes kaikkialla 3–5 kWh päivässä',
        '93\u00A0% ihmisistä asuu maassa, jossa 1 kWp paneeleita tuottaa keskimäärin 3–5 kWh päivässä. Aurinkoisissa maissa tuotto vaihtelee vuoden mittaan usein vähän.',
      ),
      (
        'Espanja: koko viikonloppu on halpaa aikaa',
        'Espanjan 2.0TD-tariffissa lauantai, sunnuntai ja valtakunnalliset pyhäpäivät, joiden päivämäärä on kiinteä, ovat koko päivän halpaa aikaa. Arkisin sähkö on kalleinta 10:00–14:00 ja 18:00–22:00 (Ceuta ja Melilla: tuntia myöhemmin).',
      ),
      (
        'Ontario: erittäin halpaa sähköä yöllä',
        'Ontarion (Kanada) Ultra-Low Overnight -tariffissa sähkö maksaa joka yö 23:00–07:00 3,7 senttiä kilowattitunnilta. Arkisin 16:00–21:00 se maksaa 37,7 senttiä. Hinnat Kanadan senteissä, OEB:n vahvistamat 1.11.2026 alkaen.',
      ),
      (
        'Yhdysvallat: aurinkopaneelien verohyvitys on loppunut',
        'Yhdysvalloissa 30\u00A0%:n liittovaltion verohyvitys ei koske aurinkopaneeleita tai kotiakkuja, jotka on otettu käyttöön 31. joulukuuta 2025 jälkeen.',
      ),
      (
        'Täydellinen auringonpimennys 2. elokuuta 2027',
        'Elokuun 2. päivänä 2027 aurinko peittyy kokonaan jopa 6 minuutiksi ja 23 sekunniksi, muun muassa Marokossa, Espanjassa, Egyptissä ja Saudi-Arabiassa. Paneelisi tuottavat silloin hetken paljon vähemmän.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'Eikö ilmoitus tule?';
  @override
  String get hulpIntro =>
      'Android rajoittaa sovelluksia, joita et ole avannut vähään aikaan. '
      'Näin ilmoitukset tulevat jatkossakin:';
  @override
  String get hulpAlleTelefoons => 'Kaikki puhelimet';
  @override
  List<String> get hulpAlleStappen => const [
    'Avaa SunMoment silloin tällöin – näin sovellus pysyy Androidille ”aktiivisena”.',
    'Asetukset → Sovellukset → SunMoment → Akku → valitse ”Rajoittamaton” tai poista käytöstä ”Keskeytä sovellustoiminta, jos ei käytössä”.',
    'Tarkista, että ilmoitukset ovat päällä: Asetukset → Sovellukset → SunMoment → Ilmoitukset.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Asetukset → Akku → Taustakäytön rajoitukset → poista SunMoment kohdista ”Lepotilassa olevat sovellukset” ja ”Syvässä lepotilassa olevat sovellukset”.',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Asetukset → Sovellukset → SunMoment → Akunsäästö → ”Ei rajoituksia”.',
    'Ota ”Automaattinen käynnistys” käyttöön SunMomentille.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Asetukset → Akku → Lisäasetukset → poista SunMomentin optimointi käytöstä.',
    'Ota ”Automaattinen käynnistys” käyttöön SunMomentille.',
  ];
  @override
  String get hulpSlot =>
      'Eikö ilmoitusta vieläkään tule? Avaa sovellus itse: näet aina uusimman suunnitelman.';
  @override
  String get grpPlaats => 'Sijainti';
  @override
  String get grpDak => "Paneelit ja akku";
  @override
  String get grpApparaten => 'Laitteet';
  @override
  String get grpHulp => 'Ohjeet ja tiedot';
  @override
  String get gekochtKort => 'Ostettu';
  @override
  String get gratisHierKort => 'Ilmainen tässä puhelimessa';
  @override
  String get gratisHier =>
      'Google Play ei voi myydä tätä sovellusta puhelimeesi, joten täällä kaikki on ilmaista.';
  @override
  String get geenApparatenKort => 'Ei vielä laitteita';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Pois'
          : [
              if (ochtend != null) 'aamu $ochtend',
              if (avond != null) 'ilta $avond'
            ].join(' · ');
  @override
  String get nuLabel => 'nyt';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'aurinkoista',
        DayVerdict.wisselend => 'puolipilvistä',
        DayVerdict.weinigZon => 'vähän aurinkoa',
      };
  @override
  String get programmaDuurVraag =>
      'Kuinka kauan tavallisesti valitsemasi ohjelma kestää? (näkyy näytöllä)';
  @override
  String get programmaDuurEco =>
      'Eco-ohjelma kestää usein 3–4\u00A0tuntia.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      '${isToday ? 'Tänään' : 'Huomenna'} ei ole enää aurinkoista aikaa näille: $names.';
  @override
  String get timerStapVraag =>
      "Millaisin askelin ajastimesi etenee?";
  @override
  String timerStapHint(String uur) =>
      "Ensin puolia tunteja ja sitten kokonaisia? Valitse silloin ”$uur”.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Kun aika on yli $grens, tämän koneen ajastin etenee kokonaisin tunnein. Valitse askeleeksi ”$uur”.";
  @override
  String timerMerkStapVan(String uren) =>
      "Tämän koneen ajastimen askel on $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Enimmäisaika vaihtelee malleittain.";
  @override
  String get timerLetOpKop =>
      "Tekeekö kone jotain muuta?";
  @override
  String get timerLetOpStart =>
      "Eikö aika lähde kulumaan? Tarkista, että luukku on kunnolla kiinni ja että painoit käynnistystä.";
  @override
  String get timerLetOpMeteen =>
      "Käynnistyykö se heti? Silloin valittu aika on ohjelmaa lyhyempi. Valitse pidempi aika.";
  @override
  String get timerLetOpUit =>
      "Sammutitko koneen tai katkesiko sähkö? Silloin ajastus on usein poissa. Aseta se uudelleen.";
  @override
  String get timerLetOpSlot =>
      "Eivätkö painikkeet toimi? Lapsilukko voi olla päällä. Usein se avautuu, kun pidät lukkopainiketta painettuna muutaman sekunnin.";
  @override
  String get timerLetOpWasmiddel =>
      "Pitääkö pyykin odottaa pitkään? Käytä silloin mieluummin jauhetta kuin nestemäistä pesuainetta.";
  @override
  String get accuVeilig =>
      "Lataa pyörän, potkulaudan tai skootterin akku vain, kun olet kotona ja hereillä. Irrota laturi, kun akku on täynnä.";
  @override
  String get voorbeeldAirco =>
      "Siirrettävä ilmast.";
  @override
  String get voorbeeldBroodbakmachine =>
      "Leipäkone";
  @override
  String get voorbeeldStep =>
      "Sähköpotkulauta";
  @override
  String get voorbeeldScooter =>
      "Sähköskootteri";
  @override
  String get voorbeeldSlowcooker =>
      "Haudutuspata";
  @override
  String get voorbeeldWasDroog =>
      "Kuivaava pesukone";
  @override
  String get timerMerkStopUit =>
      "Haluatko perua? Sammuta kone.";
  @override
  String get timerMerkStopNul =>
      "Haluatko perua? Paina ajastinpainiketta, kunnes aikaa ei enää näy.";
  @override
  String get timerMerkStopPauze =>
      "Haluatko perua? Paina ensin käynnistys/tauko ja aseta aika sitten nollaan.";
  @override
  String get timerMerkStopStart =>
      "Haluatko perua? Pidä käynnistyspainiketta painettuna muutama sekunti.";
  @override
  String get timerMerkStopTimer =>
      "Haluatko perua? Pidä ajastinpainiketta painettuna muutama sekunti.";
  @override
  String get timerMerkStopProgramma =>
      "Haluatko perua? Valitse toinen ohjelma.";
  @override
  String get timerMerkStopMeteen =>
      "Jos painat ajastinpainiketta vielä kerran sen jälkeen, ohjelma alkaa heti.";
  @override
  String get timerMerkStroomWeg =>
      "Katkesiko sähkö tai irtosiko pistoke? Silloin ajastus on poissa. Aseta se uudelleen.";
  @override
  String get timerMerkStroomKlok =>
      "Katkesiko sähkö? Aseta kello ja ajastus uudelleen.";
  @override
  String get timerMerkStroomBlijft =>
      "Kello käy myös sähkökatkon aikana.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Älä laita kellokytkintä tai muuta kytkintä pistorasian ja koneen väliin. Käyttöohje kieltää sen.";
  @override
  String get timerMerkTeKort =>
      "Onko aika lyhyempi kuin ohjelma? Silloin kone käynnistyy heti.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: ei mahdu aurinkoisiin tunteihin, kun ajastimen askel on $stap. Voit käynnistää laitteen itse klo $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Valitset kellosta vain alkamisajan. Ota se sovelluksesta.";
  @override
  String get timerMerkVensterUren =>
      "Valitset kellosta alkamisajan ja sitten tuntien määrän. Laske tunnit alusta loppuun sovelluksesta.";
  @override
  String get timerMerkStopKnop =>
      "Haluatko perua? Paina ajastinpainiketta vielä kerran.";
  @override
  String get timerMerkSlotOpen =>
      "Onko latausasema lukittu? Silloin lataus ei ala. Avaa lukitus ensin.";
  @override
  String get timerMerkLaadklep =>
      "Kytke kaapeli ja lukitse auto. Paina sitten minuutin sisällä latausluukun painiketta. Vasta silloin auto odottaa.";
  @override
  String get timerMerkVenster =>
      "Valitset kellosta alkamisajan ja päättymisajan. Ota ne sovelluksesta.";
  @override
  String get timerLetOpSchakelklok =>
      "Älä kytke pesukonetta, kuivausrumpua tai astianpesukonetta kellokytkimeen tai älypistokkeeseen. Monet valmistajat kieltävät sen. Käytä koneen omaa ajastinta.";
  @override
  String timerMerkFout(String modellen) =>
      "Onko sinulla $modellen, valmistettu elo–marraskuussa 2024? Vian takia se voi käynnistyä heti. Valmistaja korjaa sen ilmaiseksi.";
  @override
  String get timerMerkStap10 =>
      "Tämä kone säädetään kymmenen minuutin askelin.";
  @override
  String get timerMerkEenSchema =>
      "Onko myös latausasemassasi aikataulu? Ota käyttöön vain toinen, muuten auto ei ehkä lataudu.";
  @override
  String get apparaatRijstkoker =>
      "Riisinkeitin";
  @override
  String get apparaatAirco =>
      "Ilmastointilaite";
  @override
  String get timerMerkAlle =>
      "Kaikki";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h h';
    return h == 0 ? '½ h' : '$h½ h';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Kokeilu: $days päivä jäljellä', other: 'Kokeilu: $days päivää jäljellä')
      : 'Ilmainen kokeilusi on pian ohi';
  @override
  String get ongedaanMaken => 'Kumoa';
  @override
  String get apparatenKiezen => 'Valitse laitteet';
  @override
  String get kiesMinstensEen => 'Valitse vähintään yksi laite.';
  @override
  String get apparaatWeg => 'Laite poistettu.';
  @override
  String get naamNodig => 'Kirjoita ensin nimi';
  @override
  String get prijzenWissen => 'Tyhjennä hinnat';
  @override
  String get ogBatterijPerDag => 'Akku päivittäin';
  @override
  String get nachtMagWel => 'Yöllä käy hyvin';
  @override
  String get faqNietGevonden => 'Kysymystä ei löytynyt.';
  @override
  String get faqZoeken => 'Hae kysymyksistä';
  @override
  String get accuInvullen => 'Täytä kotiakku';
  @override
  String get feedbackEerstBericht => 'Kirjoita ensin viestisi';
  @override
  String get widgetHandmatig =>
      'Eikö toimi? Paina aloitusnäyttöä pitkään ja valitse Widgetit → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Ei aiemmin kuin klo $tijd: iltailmoitus koskee huomista.';
  @override
  String get huisNietBijgewerkt =>
      'Ei vielä päivitetty. Yritä myöhemmin uudelleen.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Ei internetyhteyttä. Kotitalous päivitetään heti, kun yhteys palaa.';
  @override
  String get aiSyncHalf =>
      'Muun kotiväen merkinnät ovat tulleet. Tämän puhelimen merkinnät lähtevät ensi kerralla.';
  @override
  String get aiWachttijdVoorbij =>
      'Odotusaika on ohi. Yritä nyt uudelleen.';
  @override
  String get aiNieuweCodeLater =>
      'Muut puhelimet saavat tiedon heti, kun yhteys palaa.';
  @override
  String get huisNuBijwerken => 'Päivitä nyt';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automaattinen varmuuskopio';
  @override
  String get backupUitleg =>
      "Sovellus tallentaa itse kopion tiedoistasi valitsemaasi kansioon, esimerkiksi Dokumentit-kansioon tai SD-kortille. Se tapahtuu, kun avaat sovelluksen: kerran viikossa ja muutoksen jälkeen enintään kerran päivässä. Kaksi uusinta kopiota säilyy. Ennen kuin avaat tiedoston, sovellus tallentaa sinne myös kopion. Se säilyy, kunnes poistat sen itse. Et tarvitse tiliä, eikä sovellus lähetä meille mitään. Onko kansio vain tässä puhelimessa? Silloin kopio katoaa, jos puhelin katoaa tai hajoaa. Valitse siksi mieluummin SD-kortti tai siirrä tiedostot välillä myös muualle.";
  @override
  String backupMap(String map) => 'Kansio: $map';
  @override
  String backupLaatste(String datum) => 'Viimeisin varmuuskopio: $datum';
  @override
  String get backupNogGeen =>
      'Ei vielä varmuuskopiota.';
  @override
  String get backupNu =>
      'Tee varmuuskopio nyt';
  @override
  String get backupAndereMap =>
      'Valitse toinen kansio';
  @override
  String get backupGeenToegang =>
      'Sovellus ei enää pääse kansioon. Valitse kansio uudelleen.';
  @override
  String get backupMislukt =>
      'Viimeisin varmuuskopio ei onnistunut. Sovellus yrittää myöhemmin uudelleen.';
  @override
  String get backupNietNodig =>
      "Uutta varmuuskopiota ei tehty nyt. Viimeisin on yhä kansiossasi.";
  @override
  String get backupNuNiet =>
      "Varmuuskopiota ei tehty nyt. Yritä myöhemmin uudelleen.";
  @override
  String get backupTerugzetten =>
      'Palautus: napauta ”$verhuisOpenen” ja valitse kansion uusin tiedosto.';
  @override
  String get backupIphone =>
      'iPhonessa tai iPadissa tietosi ovat laitteen omassa varmuuskopiossa (iCloud tai tietokone), jos se on päällä.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Tänään joku onkin kotona"
      : "Huomenna joku onkin kotona";
  @override
  String nogEenWas(String van, String tot) =>
      "Onko vielä toinen koneellinen pyykkiä? Käynnistä se klo $van–$tot, niin sekin toimii enimmäkseen auringolla.";
  @override
  String nogTeKomen(String kwh) => "Vielä tulossa: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Myös hyvä: käynnistä klo $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Parempi käännös? Kerro meille';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Itse käyttämäsi kWh on noin $bedrag arvokkaampi kuin verkkoon syöttämäsi kWh.";
  @override
  String get regelWaardeSchatting =>
      "Tämä on varovainen arvio. Laskimme sen itse alla olevan lähteen avulla.";
  @override
  String regelTotEnMet(String datum) =>
      "Voimassa $datum asti";
  @override
  String get regelAlleenOnderzoek =>
      "Virallista lähdettä ei löytynyt. Tämä perustuu omaan selvitykseemme.";
  @override
  String get regelSalderenUitleg =>
      "Saat vähentää verkkoon syöttämäsi sähkön verkosta ottamastasi sähköstä.";
  @override
  String get regelIedereenSaldeert =>
      "Täällä kaikilla, joilla on aurinkopaneelit, on nettolaskutus.";
  @override
  String get regelPiekKwartier =>
      "Osa siirtomaksustasi riippuu siitä vartista, jolloin kulutuksesi on kuukauden suurin. Monta suurta laitetta yhtä aikaa nostaa sitä.";
  @override
  String get regelPiekVermogen =>
      "Käytätkö kerralla enemmän sähköä kuin viitetehosi? Silloin ylimenevä osa maksaa enemmän kilowattitunnilta. Useimmille kotitalouksille tällä on toistaiseksi vähän merkitystä.";
  @override
  String regelStekkerTot(int watts) =>
      "Pistorasiaan kytkettävä aurinkopaneelisarja saa tuottaa yhteensä enintään $watts wattia.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Vain niille, joilla on vielä vanha järjestely: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Ei enää nettolaskutusta";
  @override
  String get regelFeitSalderen =>
      "Nettolaskutusta ei enää ole. Maksat energiaveron ja arvonlisäveron kaikesta verkosta ottamastasi sähköstä. Verkkoon syöttämäsi sähkö ei enää vähennä sitä.";
  @override
  String get regelFeitMinimumTitel =>
      "Vähimmäiskorvaus verkkoon syötetystä sähköstä";
  @override
  String get regelFeitMinimum =>
      "Onko sinulla sama myyjä sekä ostolle että syötölle ja tavallinen kotitalousliittymä? Silloin saat syöttämästäsi sähköstä vähintään puolet siitä sähkön hinnasta, josta sovit (ilman energiaveroa ja arvonlisäveroa). Sääntö on voimassa vuosina 2027, 2028 ja 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Myyntimaksut";
  @override
  String get regelFeitKosten =>
      "Periikö sähkönmyyjäsi maksua verkkoon syöttämästäsi sähköstä? Vuodesta 2027 alkaen nämä syöttömaksut näkyvät laskussasi kilowattituntia kohden. Sopimuksessasi kerrotaan, miten myyjä laskee ne.";
  @override
  String get regelFeitBatterijTitel =>
      "Energiavero kahteen kertaan kotiakun kanssa";
  @override
  String get regelFeitBatterij =>
      "Onko sinulla kotiakku? Vuodesta 2027 alkaen sähkönmyyjäsi voi estää sen, että maksat energiaveron kahteen kertaan sähköstä, jonka varastoit ja syötät takaisin verkkoon. Myyjän ei ole pakko tehdä niin. Kysy myyjältäsi.";
  @override
  String get regelFeitTijdTitel =>
      "Sopimus, jossa hinta vaihtelee tunneittain";
  @override
  String get regelFeitTijd =>
      "Suurten sähkönmyyjien on tarjottava sopimus, jonka hinta vaihtelee vuorokaudenajan mukaan, jos sinulla on älymittari. Kysy sitä sähkönmyyjältäsi.";
  @override
  String get regelFeitOverschotTitel =>
      "Ylijäämä hyvitetään kuukausittain";
  @override
  String get regelFeitOverschot =>
      "Yksinkertaistetussa hyvityksessä verkkoon syöttämäsi sähkö hyvitetään kuukausittain, eikä se ole koskaan arvokkaampaa kuin sinä kuukautena verkosta ottamasi sähkö. Ylijäävä osa menetetään.";
  @override
  String get regelFeitNegatiefTitel =>
      "Ei korvausta negatiivisilla hinnoilla";
  @override
  String get regelFeitNegatief =>
      "Uudemmat aurinkopaneelit eivät välttämättä saa korvausta verkkoon syötetystä sähköstä, kun pörssihinta on negatiivinen. Käytä silloin omaa aurinkosähköäsi, esimerkiksi pyykinpesukoneeseen.";
  @override
  String get regelFeitExportgrensTitel =>
      "Verkkoon enintään 60\u00A0%";
  @override
  String get regelFeitExportgrens =>
      "Kunnes älymittari on asennettu, ennen vuotta 2027 käyttöön otettujen, syöttötariffin piirissä olevien paneelien verkkoon syöttö voi olla rajattu 60 prosenttiin tehosta. Yli menevä osa menee hukkaan: käytä se aurinkoisina keskipäivinä itse, esimerkiksi autoon, lämminvesivaraajaan tai kotiakkuun.";
  @override
  String get regelFeitExportHelftTitel =>
      "Paneelit vuodesta 2027: syöttö enintään 50\u00A0%";
  @override
  String get regelFeitExportHelft =>
      "Vuonna 2027 tai myöhemmin käyttöön otettavien paneelien syöttö verkkoon voi olla rajattu 50 prosenttiin tehosta, kunnes älymittari ja ohjausyksikkö on asennettu. Vähintään 20\u00A0kWp:n järjestelmissä raja voi jäädä voimaan senkin jälkeen. Enintään 2\u00A0kWp:n järjestelmiä raja ei koske. Käytä loput itse aurinkoisina keskipäivinä.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Siirtomaksu kellonajan mukaan";
  @override
  String get regelFeitNettariefTijd =>
      "Jos sinulla on lämpöpumppu, latausasema tai kotiakku, jota verkkoyhtiö saa ohjata (§ 14a), ja älymittari, voit valita siirtomaksun, joka vaihtelee kellonajan mukaan. Verkkoyhtiösi päättää tunnit joka vuosi.";
  @override
  String get regelFeitExportVastTitel =>
      "Yhdeksän vuotta hieman enemmän verkkoon syötetystä";
  @override
  String get regelFeitExportVast =>
      "PG&E:n ja SCE:n asiakkaat, jotka hakevat uusien paneelien liittämistä ennen vuoden 2027 loppua, saavat yhdeksän vuoden ajan hieman suuremman hyvityksen verkkoon syöttämästään sähköstä.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Ongelmia sähköyhtiön kanssa?";
  @override
  String regelFeitHulp(String naam) =>
      "Tee ensin valitus yhtiölle. Eikö ratkaisua löydy? $naam auttaa sinua maksutta.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Kotiakun tuki pienenee";
  @override
  String get regelFeitAccusubsidie =>
      "Valtion tuki kotiakulle pienenee vaiheittain. Ratkaisevaa on päivä, jona akku asennetaan, ei tilauspäivä.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Ei veroa verkkoon syötetystä sähköstä";
  @override
  String get regelFeitBelastingvrij =>
      "Et maksa tuloveroa siitä, mitä saat kotoa verkkoon syöttämästäsi sähköstä, vuosittaiseen rajaan asti.";
  @override
  String get regelFeitKortingWegTitel =>
      "Ei enää verohyvitystä verkkoon syötetystä sähköstä";
  @override
  String get regelFeitKortingWeg =>
      "Et saa enää verohyvitystä sähköstä, jonka olet syöttänyt verkkoon vuodesta 2026 alkaen. Siksi oman aurinkosähkön käyttäminen itse on arvokkaampaa kuin ennen.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Kiinteä hinta päättyy 10 vuoden jälkeen";
  @override
  String get regelFeitTienJaarPrijs =>
      "Saat aurinkosähköstäsi kiinteän hinnan 10 vuoden ajan. Valitse sen jälkeen uusi ostaja tai käytä enemmän itse. Ilman uutta sopimusta et saa siitä mitään.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Vanha järjestelmä kestää 10 vuotta";
  @override
  String get regelFeitTienJaarOud =>
      "Onko sinulla vielä vanha järjestelmä, jossa verkkoon syötetty sähkö vähennetään kulutuksestasi? Se päättyy 10 vuotta aurinkopaneelien käyttöönotosta. Selvitä päivä. Sen jälkeen aurinkosähkö kannattaa käyttää itse.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Tuki kodin aurinkopaneeleille";
  @override
  String get regelFeitSubsidiePanelen =>
      "Voit saada valtion tukea talosi aurinkopaneeleille. Hae sitä virallisella PM Surya Ghar -sivustolla.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Nyt ei arvonlisäveroa paneeleista ja akuista";
  @override
  String get regelFeitGeenBtw =>
      "Asennutatko aurinkopaneelit tai kotiakun? Nyt et maksa arvonlisäveroa. Sen jälkeen vero on 5\u00A0%. Jos ostat ne ilman asennusta, maksat arvonlisäveron.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Lisää rahaa ruuhka-aikojen syötöstä";
  @override
  String get regelFeitPiekVergoeding =>
      "Verkkoyhtiöiden on maksettava hyvitys sähköstä, jota kodit syöttävät verkkoon ruuhka-aikoina. Kysy sähköyhtiöltäsi, mitkä tunnit ne ovat ja mitä saat.";
  @override
  String get regelFeitUurprijsTitel =>
      "Tuntihintojen valitseminen";
  @override
  String get regelFeitUurprijs =>
      "Saatko verkkoon syöttämästäsi sähköstä vielä kuukausihinnan? Voit pyytää sähköyhtiöltäsi tuntihintoja. Silloin suurempi osa jäljellä olevasta hyvityksestä voidaan maksaa sinulle. Kuukausihintaan ei voi palata.";
  @override
  String get regelFeitAftrekTitel =>
      "Verovähennys vuoden 2026 aurinkopaneeleista";
  @override
  String get regelFeitAftrek =>
      "Asennutitko kotiisi aurinkopaneelit ja maksoitko ne vuonna 2026? Voit vähentää osan tuloverostasi. Ilmoita se vuoden 2026 veroilmoituksessa ja säilytä laskut.";
  @override
  String get regelFeitDelenTitel =>
      "Aurinkosähkön jakaminen";
  @override
  String get regelFeitDelen =>
      "Voit jakaa käyttämättä jäävää aurinkosähköä verkon kautta muihin osoitteisiin, esimerkiksi perheelle tai naapureille. Siitä on ensin ilmoitettava. Säännöt löytyvät lähteestä.";
  @override
  String get regelFeitVerlooptTitel =>
      "Hyvityksesi vanhenee";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Hyvitys verkkoon syötetystä sähköstä on voimassa $maanden kuukautta. Sen jälkeen sitä ei enää vähennetä laskustasi. Käytä se siis ajoissa.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Käytä hyvitys toiseen kotiin";
  @override
  String get regelFeitAnderHuis =>
      "Onko sinulla hyvitystä jäljellä verkkoon syötetystä sähköstä? Voit käyttää sen myös toiseen nimissäsi olevaan kotiin, jos verkkoyhtiö tai sähköyhtiö on sama. Kysy asiasta.";
  @override
  String get regelFeitPerMaandTitel =>
      "Lasketaan kuukausittain";
  @override
  String get regelFeitPerMaand =>
      "Verkkoon syöttämäsi sähkö hyvitetään vain samassa kuussa verkosta ottamaasi sähköä vastaan. Käytä siis aurinkoisina kuukausina mahdollisimman paljon itse.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Rekisteröi aurinkopaneelisi";
  @override
  String get regelFeitAanmelden =>
      "Verkkoon kytketyt aurinkopaneelit on rekisteröitävä Eskomille tai kunnallesi. Saatko sähkösi suoraan Eskomilta? Silloin rekisteröinti on nyt maksutonta enintään 50 kVA:n laitteistoille.";
  @override
  String get regelFeitContractTitel =>
      "Haluatko rahaa sähköstäsi? Tee sopimus";
  @override
  String get regelFeitContract =>
      "Saat rahaa verkkoon syöttämästäsi sähköstä vain, jos sinulla on sopimus ostajan kanssa. Ilman sopimusta sähkösi menee verkkoon ilmaiseksi.";
  @override
  String get regelFeitHelftTitel =>
      "Myy enintään puolet";
  @override
  String get regelFeitHelft =>
      "Voit yleensä myydä verkkoon enintään puolet kattosi tuottamasta sähköstä. Kotitalouden ei tarvitse rekisteröidä yritystä sitä varten.";
  @override
  String get regelFeitKortingOverTitel =>
      "Jäikö verohyvitystä aiemmilta vuosilta?";
  @override
  String get regelFeitKortingOver =>
      "Vuoden 2025 jälkeen asennetuista aurinkopaneeleista ei enää saa liittovaltion verohyvitystä. Onko aiemmasta hyvityksestä osa käyttämättä? Voit siirtää sen seuraavaan veroilmoitukseen.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Vanha järjestelmä päättyy tiettynä päivänä";
  @override
  String get regelFeitOudeDatum =>
      "Onko sinulla vielä vanha järjestelmä, jossa verkkoon syötetty sähkö vähennetään kulutuksestasi? Se päättyy kaikilta tässä näkyvänä päivänä. Sen jälkeen aurinkosähkö kannattaa käyttää itse.";
  @override
  String get regelFeitMeldNaTitel =>
      "Uudet aurinkopaneelit? Rekisteröi ne";
  @override
  String regelFeitMeldNa(String naam) =>
      "Rekisteröi uudet aurinkopaneelit: $naam. Jos teet sen neljän viikon kuluessa käyttöönotosta, olet ajoissa.";
  @override
  String get regelNetbeheerderDno =>
      "alueesi verkkoyhtiölle (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Ilmoita ensin, kytke sitten";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Ilmoita aurinkopaneeleista, ennen kuin ne alkavat tuottaa sähköä: $naam. Usein asentaja tekee sen. Kysy asiasta.";
  @override
  String get regelFeitNulBtwTitel =>
      "Ei arvonlisäveroa kodin aurinkopaneeleista";
  @override
  String get regelFeitNulBtw =>
      "Asennutatko aurinkopaneelit taloosi? Et maksa arvonlisäveroa paneeleista etkä asennuksesta.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Pieni laitteisto? Ei tuloveroa";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Myytkö sähköä oman talosi aurinkopaneeleista? Pienestä laitteistosta et maksa siitä tuloveroa. Lähteestä näet, mihin kokoon asti tämä koskee.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Korvaus kestää 20 vuotta";
  @override
  String get regelFeitTwintigJaar =>
      "Lain mukainen korvaus verkkoon syötetystä sähköstä kestää 20 vuotta. Selvitä, milloin omasi päättyy. Silloin ehdit valita uuden vaihtoehdon ajoissa.";
  @override
  String get regelFeitUurMarktTitel =>
      "Korvaus seuraa hetken hintaa";
  @override
  String get regelFeitUurMarkt =>
      "Eikö sinulla ole muuta sopimusta verkkoyhtiön kanssa? Silloin korvaus verkkoon syötetystä sähköstä seuraa sen hetken markkinahintaa. Aurinkoisina tunteina se voi olla matala. Pienillä laitteistoilla on edelleen vähimmäiskorvaus.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Paneelien tehoa lasketaan etänä hätätilanteessa";
  @override
  String get regelFeitOpAfstand =>
      "Uusien aurinkopaneelien tehoa on voitava laskea tai ne on voitava sammuttaa etänä. Näin käy vain sähköverkon hätätilanteessa, viimeisenä keinona. Joskus tämä koskee vasta tiettyä kokoa suurempia laitteistoja.";
  @override
  String get regelFeitStopcontactTitel =>
      "Aurinkosähköä sähkökatkon aikana";
  @override
  String get regelFeitStopcontact =>
      "Onko sähköt poikki? Monissa aurinkosähkölaitteistoissa on varatila, jolla on oma pistorasia. Selvitä jo nyt, missä pistorasia on ja miten varatila kytketään päälle.";
  @override
  String get regelFeitSteunTitel =>
      "Tukea kodin aurinkopaneeleille";
  @override
  String regelFeitSteun(String naam) =>
      "Talosi aurinkopaneeleille on tukea: $naam. Katso lähteestä, voitko saada sitä. Tee se ennen kuin tilaat mitään.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Yksinkertainen näkymä';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Näyttää vain sen, mitä sinun pitää tehdä nyt, isolla tekstillä.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Enemmän kontrastia';
  @override
  String get meerContrastUitleg =>
      'Tummempi teksti ja selvemmät reunat, vaikka puhelimesi ei sitä pyytäisi.';
  @override
  String get planAlleTijden =>
      'Kaikki ajat ja kuittaus';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Aloitusaika, käynnistysnappi ja miksi', other: '$n laitetta · aloitusajat, käynnistysnapit ja miksi');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)} ${d.day}. ${const [
        'tammikuuta', 'helmikuuta', 'maaliskuuta', 'huhtikuuta',
        'toukokuuta', 'kesäkuuta', 'heinäkuuta', 'elokuuta', 'syyskuuta',
        'lokakuuta', 'marraskuuta', 'joulukuuta'
      ][d.month - 1]}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'Sähkösopimuksesi tyyppiä ei ole vielä valittu. Siksi sovellus ei vielä anna aikaa. Katso laskustasi: jos siinä on kaksi eri hintaa kWh:lle, sinulla on halvemmat tunnit.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Pitääkö paikkansa? Akussa lukee usein Ah. $ah\u00A0Ah jännitteellä $volt\u00A0V on $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Cornwallin pelastuslaitos neuvoo, ettei pesukonetta tai kuivausrumpua jätetä käymään yöllä. Mieluummin ei yöllä?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Auto: lataa klo $from–$to virralla $amps\u00A0A vaihetta kohden. Hidas lataus pitää kuukauden suurimman huippusi matalana.';
  @override
  String get ampMinVraag =>
      "Mikä on autosi pienin latausvirta?";
  @override
  String get autoTraagVerlies =>
      'Hidas lataus hukkaa hieman enemmän sähköä auton laturissa.';
  @override
  String get frTempoNoot =>
      'Tempo: sovellus ei vielä tiedä päivän väriä. Se laskee jokaisen päivän siniseksi. Punaisina päivinä kalliit tunnit maksavat paljon enemmän.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Valitse ensin vastaus.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Paneelit: $dak, $wp paneelia kohden'
      '${hoek == null ? '' : ', kallistus $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Ajat ovat muuttuneet.'
      '${clockChanged ? ' Kelloja on siirretty tunnilla.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Löytyneet paikkakunnat: $n';
  @override
  String plaatsGekozen(String naam) => 'Valittu: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Muutitko saman paikkakunnan sisällä?';
  @override
  String get helpGetallenFout =>
      'Sovellus ei nyt pysty lukemaan lukuja. Yritä uudelleen. Eikö onnistu? Lähetä meille sitten tavallinen viesti.';
  @override
  String get checkGetallenFout => 'Sovellus ei nyt pysty lukemaan lukuja. Yritä uudelleen.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Kellonajat paikan $plaats mukaan.";
  @override
  String get plaatsUitlegZonder =>
      "Asuinpaikkasi sähkön hintoja, edullisia tunteja ja säätä varten. Ei osoitetta, ei GPS:ää: lähellä oleva paikkakunta riittää.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Aurinkoisia päiviä: joka päivä klo $van–$tot. Kerromme, jos se muuttuu.';
  @override
  String get nieuweTelefoonBackup =>
      'Automaattinen varmuuskopio on pois päältä tässä puhelimessa.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen päivää kaikki käytössäsi. Sen jälkeen näet päivän aurinkoisimman hetken edelleen ilmaiseksi; muusta maksat kertamaksun, jos haluat.";
  @override
  String get welkomAuto =>
      "Sama toimii myös sähköautollesi.";
  @override
  String get boilerKlokSeizoenDal =>
      "Lämminvesivaraaja: näinä viikkoina aurinkoa on liian vähän. Anna sen lämmittää halvoilla tunneillasi.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Lämminvesivaraaja: näinä viikkoina aurinkoa on liian vähän. Kellonaika ei vaikuta laskuusi.";
  @override
  String get boilerVoetDal =>
      "Liian vähän lämmintä vettä talvella? Lisää toinen jakso halvoille tunneillesi. Älä aseta varaajaa alle 60\u00A0°C:n.";
  @override
  String get boilerVoetEenPrijs =>
      "Liian vähän lämmintä vettä talvella? Lisää toinen jakso. Älä aseta varaajaa alle 60\u00A0°C:n.";
  @override
  String get anderBalkonVraag =>
      "Myös toinen parveke?";
  @override
  String get anderBalkonJa =>
      "Kyllä, eri paikka";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Uusi paikkasi: $name. Onko parvekepaneelisi nyt eri asennossa? Silloin sovellus poistaa varjon, invertterisi tehon ja viime vuoden tuoton. Myös se, mitä sovellus on oppinut parvekepaneelistasi, poistuu. Lokisi ja säästösi säilyvät."
      : "Uusi paikkasi: $name. Toinen katto tai eri paneelit? Silloin sovellus poistaa varjon, invertterisi tehon ja viime vuoden tuoton. Myös se, mitä sovellus on oppinut paneeleistasi, poistuu. Lokisi ja säästösi säilyvät.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'alle $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Onko sinulla varmuuskopio? Palauta se.';
  @override
  String get onleesbaarBackupKnop => 'Palauta varmuuskopio';
  @override
  String allesWissenBackupMap(String map) =>
      'Varmuuskopiosi kansiossa ”$map” jäävät paikalleen. Voit poistaa ne itse.';
  @override
  String get toegankelijkheid => 'Saavutettavuus';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam teki uuden koodin. Pyydä häneltä uusi koodi ja syötä se alle.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Joku kotiväestä teki uuden koodin. Pyydä uusi koodi ja syötä se.'
      : '$naam teki uuden koodin. Pyydä häneltä uusi koodi ja syötä se.';
  @override
  String get huisNieuweCodeTitel => 'Uusi yhdistämiskoodi';
  @override
  String get huisCodeInvullen => 'Syötä koodi';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Älä näytä uudelleen';
  @override
  String get tegelLabel => 'Milloin käyntiin?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Koneen luona';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam käynnistyy noin klo $aan, valmis noin klo $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Vuodenaikaan nähden tämä on hyvä päivä.';
  @override
  String get maandZonMinder =>
      'Aurinkoa oli vähemmän kuin tavallisesti tähän vuodenaikaan. Se johtui säästä, ei sinusta.';
  @override
  String get maandZonMeer =>
      'Aurinkoa oli enemmän kuin tavallisesti tähän vuodenaikaan.';
  @override
  String get maandZonGewoon =>
      'Aurinkoa oli suunnilleen yhtä paljon kuin tavallisesti tähän vuodenaikaan.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Kellonajalla ei ole paljon väliä: käynnistä klo $van–$tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: kellonajalla ei ole paljon väliä, käynnistä klo $van–$tot";
  @override
  String get heelGoedMoment => "Erittäin hyvä hetki";
  @override
  String get goedMoment => "Hyvä hetki";
  @override
  String get prijsVastZonSchatting =>
      "Huomisen hinnat ovat varmoja. Auringon määrä on vielä arvio.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Viimeisin varmuuskopio: ${datumEind(datum)} Tarkistettu: tiedosto on luettavissa.';
  @override
  String get backupNietLeesbaar =>
      'Uutta varmuuskopiota ei voitu lukea oikein takaisin. Aiemmat varmuuskopiosi säilyvät. Sovellus yrittää myöhemmin uudelleen.';
  @override
  String verhuisInhoud(int beurten) =>
      'Merkintöjä tämän tiedoston lokissa: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Kaikki, minkä sovellus tarkisti';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Sääennustetta ei ole vielä haettu.'
      : 'Sääennuste haettu viimeksi: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Sovellus olettaa:';
  @override
  String aannameChipHoek(int hoek) =>
      'kallistus $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt paneelia kohden';
  @override
  String get aannameChipsKlopt =>
      'Pitää paikkansa';
  @override
  String get aannameChipsHint =>
      'Napauta muuttaaksesi sen asetuksissa.';
  @override
  String get snelVragen =>
      'Nyt vai myöhemmin?';
  @override
  String get snelVragenUitleg =>
      'Paljonko aurinkoa saat, jos käynnistät toiseen aikaan.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Käynnistätkö klo $tijd, kuten on suunniteltu? Silloin ${approxPercent(pct)} sähköstä tulee omasta auringostasi.';
  @override
  String snelNu(int pct) =>
      'Käynnistätkö nyt? Silloin se on ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Mieluummin myöhemmin? Käynnistä silloin viimeistään klo $tijd. Se on lähes yhtä hyvä.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Pitääkö sen olla $duur sisällä? Käynnistä silloin klo $tijd. Silloin ${approxPercent(pct)} tulee omasta auringostasi.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Uusi sääennuste: aloitus nyt klo $nu (aiemmin klo $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Auringonpimennys $venster: kuu peittää täällä enintään noin ${percent(procent)} auringosta. Paneelisi tuottavat silloin vähemmän sähköä.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Erityiset tunnit tänään';
  @override
  String get specialTitel =>
      'Erityiset tunnit, vain tänään';
  @override
  String get specialUitleg =>
      'Lähettikö sähkönmyyjäsi tai verkkoyhtiösi viestin tästä päivästä? Kirjoita tunnit tähän. Sovellus suunnittelee tänään niiden mukaan. Huomenna ne ovat poissa.';
  @override
  String get specialLieverNiet =>
      'Mieluummin ei sähköä silloin';
  @override
  String get specialJuist =>
      'Käytä sähköä juuri silloin (ilmaista tai erityisen halpaa)';
  @override
  String get specialVan =>
      'Mistä kellonajasta?';
  @override
  String get specialTot =>
      'Mihin kellonaikaan asti?';
  @override
  String get specialFout =>
      'Valitse loppuaika, joka on alkuajan jälkeen.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Pyysit, ettei sähköä käytetä tänään klo $from–$to. Sovellus ei suunnittele silloin mitään.'
      : 'Kerroit, että sähkö on tänään ilmaista tai erityisen halpaa klo $from–$to. Sovellus valitsee ne tunnit, kun voi.';
  @override
  String get prijsVanafKnop =>
      'Uusi hinta tietystä päivästä';
  @override
  String get prijsVanafUitleg =>
      'Esimerkiksi uusi sopimus 1. tammikuuta alkaen. Päivä voi olla myös jo mennyt. Siihen päivään asti sovellus laskee nykyisellä hinnallasi, sen jälkeen uudella. Aiempina vuosina säästämäsi lasketaan yhä vanhalla hinnalla. Mutta se, mitä säästit samana vuonna ennen sitä päivää, lasketaan silloin uudella hinnalla.';
  @override
  String get prijsVanafDag =>
      'Alkaen';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      '$datum alkaen: $bedragen';
  @override
  String margeRand(int min) =>
      'Sovellus pysyy $min minuutin päässä halpojen tuntien alusta ja lopusta, jos ohjelma vielä mahtuu. Sähkömittarisi kello voi olla hieman väärässä. Nämä $min minuuttia ovat sovelluksen oma valinta.';
  @override
  String margeRandPastNiet(int min) =>
      'Kun halpojen tuntien alkuun tai loppuun jätetään $min minuuttia, tämä ohjelma ei mahdu. Siksi se on lähellä reunaa. Pidä siis tästä ajasta tarkasti kiinni.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Onko auringon edessä puu tai talo? Valitse, mihin asti tai mistä alkaen paneelit ovat varjossa. Niinä tunteina sovellus laskee vain taivaan valon, ei itse aurinkoa. Sovellus muistaa päivän, jona valitset tämän. Muina kuukausina aurinko on eri kohdassa; silloin sovellus laskee ajan itse uudelleen. Puu, joka pudottaa lehtensä, ei noudata tätä.";
  @override
  String get terugleverGrens =>
      "Invertterisi saa syöttää verkkoon enintään";
  @override
  String get terugleverGrensUitleg =>
      "Tyhjä = ei rajaa. Verkkoyhtiösi tai asentajasi tietää sen. Sovellus käyttää sitä vain akun latausajankohtaan.";
  @override
  String accuLaadPas(String tijd) =>
      "Anna akkusi alkaa latautua tänään vasta noin klo $tijd. Silloin siinä on vielä tilaa, kun aurinkosähkösi nousee rajasi yli. Kaikki akkusovellukset eivät osaa asettaa aloitusaikaa.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Anna akkusi alkaa latautua huomenna vasta noin klo $tijd. Silloin siinä on vielä tilaa, kun aurinkosähkösi nousee rajasi yli. Kaikki akkusovellukset eivät osaa asettaa aloitusaikaa.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Jos aurinko paistaa odotetusti, säästät näin noin $kwh\u00A0kWh aurinkosähköä, joka muuten menisi hukkaan $watt\u00A0W:n syöttörajasi yli.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment ei vielä saa käyttää kameraa. Salli kamera puhelimen asetuksista. Tai liitä tai kirjoita koodi.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "Saksassa ja Luxemburgissa maksat myös siirtomaksun kilowattitunnilta (Netzentgelt). Se on laskussasi. Lisää se kenttään ”$allInBelasting”.";
  @override
  String get allInEnerginet =>
      "Sovellus ei lisää Energinetin verkkotariffia eikä järjestelmätariffia. Ne ovat laskussasi erikseen. Lisää ne kenttään ”$allInBelasting”.";
  @override
  String get contractNorgespris =>
      "Onko sinulla Norgespris? Valitse silloin ”$contractEen”. Norgesprisillä sähkön hinta on sama joka tunti.";
  @override
  String get tariefPrijzenGelijk =>
      "Hintasi ovat samat. Silloin kellonajalla ei ole väliä laskullesi. Valitse mieluummin ”$contractEen”.";
  @override
  String get blokGelijk =>
      'Alku ja loppu ovat samat. Valitse toinen loppuaika.';
  @override
  String get alNetUrenAlEr =>
      "Nämä tunnit ovat jo listassa.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Pyöristetty täysiin varttitunteihin: $uren.";
  @override
  String get blokHalf =>
      'Valitse sekä alkamis- että päättymisaika. Muuten tätä jaksoa ei lasketa.';
  @override
  String get prijsAndereOok =>
      'Täytä myös toinen hinta.';
  @override
  String contractLiepKop(String datum) =>
      "Sopimuksesi oli voimassa $datum asti. Ovatko halvat tuntisi ja hintasi yhä oikein?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Tuntihinnoilla, jotka sovellus nyt tuntee, maksaisit noin $verschil / kWh vähemmän kuin tällä kiinteällä hinnalla. Yksi tai kaksi päivää kertoo vähän koko vuodesta.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Tuntihinnoilla, jotka sovellus nyt tuntee, tämä kiinteä hinta olisi noin $verschil / kWh pienempi. Yksi tai kaksi päivää kertoo vähän koko vuodesta.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Asetatko sen myöhemmin? Näet silloin oikean asetuksen sovelluksesta.';
  @override
  String get gisterenAlGezet => 'Asetitko ajastimen jo eilen illalla? Jätä se ennalleen.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Asetatko sen myöhemmin? Valitse asetus, jolla se on valmis noin klo $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: anna sen käynnistyä huomenna noin klo $tijd.';
  @override
  String get prijsVanafKosten =>
      'Muuttuvatko myös myyntimaksut? Muuta ne itse sinä päivänä.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Kellonaika vaikuttaa laskuusi vähän';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Lämpöpumppusi käyttää itse auringon. Laitteillesi jää liian vähän.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "ei yhtään";
  @override
  String stroomkaartGoedkoop(String tijden) => "Halpaa: $tijden";
  @override
  String get stroomkaartTikHint => "Napauta tuntia, niin näet lisää.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Pysyy ilmaisena: päivän halvat tunnit ja huomisen halvat tunnit, kun hinnat ovat tiedossa.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag koneen käyttökerta voi saada ${approxKwh(kwhDag)} omaa aurinkoa, ${isToday ? 'tänään' : 'huomenna'} ${approxKwh(kwhNu)}. Sovellus sanoo ”odota” vain, kun myöhempi päivä antaa vähintään $grens\u00A0kWh enemmän.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag koneen käyttökerta voi saada ${approxKwh(kwhDag)} omaa aurinkoa, ${isToday ? 'tänään' : 'huomenna'} ${approxKwh(kwhNu)}. ${isToday ? 'Tänään' : 'Huomenna'} laitteillesi ei ole hyvää aurinkoista hetkeä, sinä päivänä luultavasti on.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Samat paneelit? Silloin sovellus poistaa varjon ja sen, mitä se on oppinut paneeleistasi. Paneelisi${batterij ? ' ja akkusi' : ''} säilyvät.";
  @override
  String get verhuisKoppelVraag =>
      "Tulevatko yhdistetyt laitteet mukaan?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Yhdistetty: $namen.\n\nJos otat ne mukaan, säilytä yhteydet. Jäävätkö ne paikoilleen? Silloin sovellus lopettaa lukemisen ja poistaa niiden avaimet ja salasanat tästä puhelimesta. Tuleeko vain osa mukaan? Säilytä ne nyt ja katkaise muiden yhteys kohdassa ”$plek”.";
  @override
  String get verhuisKoppelHoud => "Säilytä yhteydet";
  @override
  String get verhuisKoppelWeg => "Poista yhteydet";
  @override
  String verhuisOokGewist(String namen) => 'Poistetaan myös: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Valinnalla ”$ja” poistetaan myös: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Anna luku väliltä $van–$tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Myös omat sähkön hintasi ja vastauksesi sopimuksesta poistetaan.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Tämä ajastin ei ulotu ohjelman kestoa pidemmälle. Silloin sovellus antaa ajan, jolloin käynnistät laitteen itse.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Määrititkö sovelluksen uudelleen? Valitse silloin ”$bestand”. Siinä ovat aiemmat tietosi.";
  @override
  String get backupTelefoonKwijt =>
      "Onko kansio tässä puhelimessa? Silloin kopio katoaa, jos puhelin katoaa tai menee rikki. Tallenna tiedosto siksi välillä myös muualle.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Sovellus tallentaa ensin kopion nykyisistä tiedoistasi varmuuskopiokansioon. Kopion nimessä on ”voor-overzetten”.";
  @override
  String get verhuisKopieMislukt =>
      "Kopion tekeminen ei onnistunut. Mitään ei muutettu. Haluatko silti siirtää tiedot? Laita silloin ensin automaattinen varmuuskopio pois päältä.";
  @override
  String get backupVoorOverzetten =>
      "Haluatko takaisin tilaan ennen tiedoston siirtämistä? Valitse silloin tiedosto, jonka nimessä on ”voor-overzetten”.";
  @override
  String get backupGemaakt => "Varmuuskopio tehty.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Onko sinulla digitaalinen mittari ja tuottaako sarjasi alle $watts wattia? Silloin sitä ei tarvitse ilmoittaa. Kaikissa muissa tapauksissa ilmoita se verkkoyhtiöllesi.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Virallista rajaa emme täältä löytäneet. Sovellus laskee enintään $watts watin sarjoilla.";
  @override
  String get regelStekkerMelden =>
      "Ilmoita sarjasi verkkoyhtiöllesi.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Alle $watts watin sarjaa ei tarvitse ilmoittaa, jos sinulla on digitaalinen mittari. Kun teho on $watts wattia tai enemmän tai mittari on vanha, ilmoita sarja verkkoyhtiöllesi.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Tarkista myös, ovatko halvat tunnit todella halvempia. Monella myyjällä hinta on sama.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Siirtomaksu viitetehon ylittävästä osasta";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Muutit. Verkkoyhtiösi voi nyt olla eri.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Kyse on siitä, miten autosi latautuu, ei talosi liittymästä. Etkö tiedä? Valitse 1 vaihe.";
  @override
  String get ampUitleg =>
      "Tämä lukee sovelluksessa tai latausaseman arvokilvessä. Jos auto itse lataa pienemmällä virralla, valitse se, minkä auto kestää.";
  @override
  String autoGemeten(String kw) =>
      "Latausasemasi mittaama: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Ota käyttöön";
  @override
  String get autoZelfUitleg =>
      "Sovellus ei silloin anna latausaikoja autollesi.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Aseta latausvirta silloin $amps\u00A0A:iin.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Sovellus laskee aluksi 1 vaiheella ja $amps\u00A0A:n latausvirralla. Onko sinulla 3 vaihetta tai eri virta? Muuta se silloin kohdassa $where."
      : "Sovellus laskee aluksi 1 vaiheella ja $amps\u00A0A:n latausvirralla. Lataatko eri virralla? Muuta se kohdassa $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Jääkaappi: kWh vuodessa (energiamerkinnässä)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Pitääkö paikkansa? Akussa lukee usein Ah. $ah\u00A0Ah on ${withKwh(kwh12)} jännitteellä 12\u00A0V, ${withKwh(kwh24)} jännitteellä 24\u00A0V tai ${withKwh(kwh48)} jännitteellä 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Oletko matkalla? Valitse silloin kohdassa $instellingen → $grpPlaatsPanelen → $grpPlaats, missä olet nyt. Tarkista myös, että paneeliesi suunta pitää yhä paikkansa.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} päivässä";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Kiinteä kulutus päivässä ilman suuria laitteita: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Jos akkusi laskee käytettävästä osasta alle rajan ${percent(pct)}, sovellus sanoo päivää tiukaksi. Se on varantosi siltä varalta, että sääennuste ei osu.";
  @override
  String get aannameOgStart =>
      "Eikö sovellus tiedä, kuinka täynnä akkusi on? Silloin se laskee kuin käytettävä osa olisi puoliksi täynnä.";
  @override
  String aannameOgWeg(String kwh) =>
      "Oletko poissa? Silloin sovellus laskee ${withKwh(kwh)} päivässä. Jos et täytä mitään, se on neljäsosa kiinteästä kulutuksestasi.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Hinta halpoina tunteina on korkeampi kuin kalliina tunteina. Pitääkö se paikkansa?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Vinkki lasketaan mukaan heti, kun napautat ”$doeIk”.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Sinulla ei ole aurinkopaneeleja, eikä sovellus osaa näyttää tuntihintojasi. Niin kauan kuin näin on, kaikki sovelluksessa pysyy maksuttomana.";
  @override
  String get gratisVoorJouProefAl =>
      "Sinulla ei ole aurinkopaneeleja ja maksat saman hinnan koko päivän. Silloin ei ole mitään avattavaa: kaikki sovelluksessa pysyy maksuttomana. Jos saat paneelit, halvat tunnit tai tuntihinnat, uutta maksutonta kokeilua ei ala. Aiempi kokeilusi on yhä voimassa.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Tämä tiedosto on liian suuri. SunMomentin tiedosto on paljon pienempi. Valitse tiedosto, jonka vanha puhelimesi teki.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Paikat: GeoNames (CC BY 4.0). Laitteiden sähkönkulutuksen kulku: REFIT, University of Strathclyde (CC BY 4.0). Paikan aurinkovuosi: PVGIS, © Euroopan unioni. Sovellus on muokannut näitä tietoja.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Tyhjä = ei rajaa. Verkkoyhtiösi tai asentajasi tietää sen. Sovellus sijoittaa raskaat laitteet silloin mieluummin tunteihin, joina aurinkosähkösi nousee rajan yli.";
  @override
  String get eigenGrens =>
      "Liittymäsi enimmäisteho";
  @override
  String get eigenGrensUitleg =>
      "Tyhjä = ei rajaa. Esimerkiksi pääsulakkeesi tai sopimuksesi teho. Sovellus varoittaa, kun suunnitelmasi nousee yhteensä rajan yli. Vain auto saa silloin toisen ajan tai pienemmän latausvirran, muu pysyy ennallaan. Kilowatteina: 3 × 25\u00A0A on noin 17 kW, 1 × 40\u00A0A noin 9 kW.";
  @override
  String get eigenGrensIt =>
      "Italiassa useimmissa kodeissa on 3\u00A0kW; mittari sallii vähintään 10\u00A0% enemmän, eli noin 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Peräkkäin, ei yhtä aikaa: se auttaa pysymään $kw:n rajasi alla.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Noin klo $tijd suunnitelmasi ottaa yhteensä noin $kw. Se on enemmän kuin rajasi $grens. Käynnistä yksi laite myöhemmin.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Yhtä aikaa: $lijst. Sovellus lisää arvion muun kodin kulutuksesta.";
  @override
  String get eigenGrensDeAuto => "auto";
  @override
  String get eigenGrensDeBoiler => "lämminvesivaraaja";
  @override
  String eigenGrensAuto(String pad) =>
      "Latautuuko auto silloin? Valitse pienempi latausvirta ($pad) tai lataa myöhemmin.";
  @override
  String get klaarVoor =>
      "Valmis ennen";
  @override
  String get klaarVoorUitleg =>
      "Pitääkö sen olla ajoissa valmis? Silloin sovellus valitsee parhaan hetken, joka päättyy ennen sitä.";
  @override
  String get klaarVoorGeen =>
      "Ei kiinteää aikaa";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam valmis ennen klo $tijd: noin $kwh vähemmän omaa aurinkoa kuin parhaana hetkenä.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam valmis ennen klo $tijd: se ei mahdu tänään aurinkosähköösi.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Huomenna aurinko ei täytä akkuasi. Haluatko ladata sen yöllä halvoilla tunneilla ($van–$tot)? Silloin noin $lo–$hi\u00A0kWh riittää. Vain arvio: sovellusta ei ole yhdistetty akkuusi, se ei tiedä todellista varausta eikä ohjaa mitään.";
  @override
  String get accuNetDynamisch =>
      "Kun hinnat vaihtuvat tunneittain, sovellus ei neuvo akun lataamisesta verkosta yöllä: se tarvitsee kiinteät halvat tunnit.";
  @override
  String get accuNetNiet =>
      "Huomenna aurinko täyttää akkusi. Lataus verkosta yöllä ei silloin ole tarpeen. Vain arvio: sovellusta ei ole yhdistetty akkuusi, se ei tiedä todellista varausta eikä ohjaa mitään.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Huomenna aurinko ei täytä akkuasi. Haluatko ladata sen yöllä halvoilla tunneilla ($van–$tot)? Silloin noin $lo–$hi\u00A0kWh riittää. Arvio yhdistetyn akkusi nykyisestä varauksesta. Sovellus ei ohjaa mitään.";
  @override
  String get accuNetNietGemeten =>
      "Huomenna aurinko täyttää akkusi. Lataus verkosta yöllä ei silloin ole tarpeen. Arvio yhdistetyn akkusi nykyisestä varauksesta. Sovellus ei ohjaa mitään.";
  @override
  String get accuZonderPanelen =>
      "Ilman paneeleja akkusi latautuu vain sähköverkosta.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Se on noin $lo–$hi\u00A0% akustasi.";
  @override
  String get accuNetPiek =>
      "Lataa hitaasti, jaettuna noille tunneille, ei täydellä teholla: silloin lataus ei nosta uutta kuukauden huippua.";
  @override
  String get accuNetGrens =>
      "Lataa rauhallisesti, noille tunneille jaettuna, ei täydellä teholla: silloin kotisi pysyy auton ja muiden laitteiden kanssa helpommin oman rajasi alla.";
  @override
  String get vergelijkMetPanelen =>
      "Aurinkopaneelien kanssa tämä laskelma koskee vain sähköä, jonka otat verkosta.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Täällä sähkö hyvitetään aikajaksoittain: päivällä verkkoon syötetty aurinkosähkö on yleensä vähemmän arvoista, kun käytät sähköä illalla. Oma käyttö päivällä siis kannattaa.";
  @override
  String get regelPiekPerDag =>
      "Osa siirtomaksustasi riippuu siitä vartista, jolloin kulutuksesi on kunkin päivän suurin. Nämä päivähuiput lasketaan yhteen koko laskulle. Monta suurta laitetta yhtä aikaa nostaa sitä.";
  @override
  String get regelPiekAfschakelen =>
      "Sinulla on sovittu teho. Jos käytät enemmän kerralla, mittari katkaisee virran ja sinun täytyy kytkeä se takaisin. Monta suurta laitetta yhtä aikaa voi laukaista sen.";
  @override
  String get piekNotitieAfschakelen =>
      "Peräkkäin, ei yhtä aikaa: silloin pysyt sovitun tehon alla eikä mittari katkaise virtaa.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Sopimus päättyy";
  @override
  String get contractTotUitleg =>
      "Kirjaatko päättymispäivän? Noin kuusi viikkoa ennen sitä saat yhden rauhallisen kortin, jotta voit tarkistaa sopimuksesi.";
  @override
  String get nietIngevuld =>
      "Ei täytetty";
  @override
  String contractEindeKop(String datum) =>
      "Sopimuksesi on voimassa $datum asti. Hyvä hetki tarkistaa rauhassa:";
  @override
  String get contractKijkUren =>
      "onko siinä halvempia tunteja, ja mitkä";
  @override
  String get contractKijkTerug =>
      "mitä verkkoon syötetty sähkö maksaa tai tuottaa";
  @override
  String get contractKijkSoort =>
      "kiinteä hinta vai tuntihinta";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Vertaa sähkön myyntiä";
  @override
  String get terugVergelijkUitleg =>
      "Mitä sähkön myynti tuottaisi sinulle toisella tarjouksella? Syötä summat tarjouksesta, jonka olet itse löytänyt.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Myyntihintasi nyt: $vergoeding/kWh.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Myyntimaksusi nyt: $kosten/kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Myyntimaksusi vuodessa (kiinteä summa tai portaittain)";
  @override
  String get terugVergelijkVergoeding =>
      "Tarjouksen myyntihinta / kWh";
  @override
  String get terugVergelijkKosten =>
      "Tarjouksen myyntimaksu / kWh (ei maksua: jätä tyhjäksi)";
  @override
  String get terugVergelijkVast =>
      "Tarjouksen myyntimaksu vuodessa, kiinteä summa tai portaittain (ei maksua: jätä tyhjäksi)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Jos syötät verkkoon yhtä paljon kuin viime vuonna (${withKwh(kwh)}), tämä tarjous tuottaa sinulle ${approx(bedrag)} enemmän vuodessa. Tämä on arvio.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Jos syötät verkkoon yhtä paljon kuin viime vuonna (${withKwh(kwh)}), oma sopimuksesi tuottaa sinulle ${approx(bedrag)} enemmän vuodessa. Tämä on arvio.";
  @override
  String get terugVergelijkNodig =>
      "Syötä tarjouksen myyntihinta ja viime vuonna verkkoon syötetyt kWh. Sitten sovellus vertaa.";
  @override
  String get terugVergelijkEigenNodig =>
      "Syötä ensin oma myyntihintasi. Sitten sovellus voi verrata.";
  @override
  String get terugVergelijkGrens =>
      "Näin laskemme: viime vuoden kWh kertaa myyntihinta miinus myyntimaksu / kWh, miinus myyntimaksu vuodessa. Muut kulut ja alennukset eivät ole mukana.";
  @override
  String get terugVergelijkUurprijs =>
      "Saat myymästäsi sähköstä tuntihinnan. Siksi sovellus ei voi verrata myyntiä kiinteään myyntihintaan.";
  @override
  String get slimStekkerKopieer =>
      "Kopioi ajat älypistokkeelle";
  @override
  String get slimStekkerUitleg =>
      "Tavallista tekstiä pistokkeen tai auton sovellukseen. Mitään ei yhdistetä eikä lähetetä.";
  @override
  String slimStekkerAuto(String venster) =>
      "Lataa auto: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Kopioitu. Liitä se pistokkeen tai auton sovellukseen.";
  @override
  String get machineNotitie =>
      "Muistiinpano koneen luona";
  @override
  String get machineNotitieUitleg =>
      "Yksi rivi, jonka näet koneen luona, esimerkiksi: valitse ohjelma Eco 40.";
  @override
  String get systeemTitel =>
      "Järjestelmäsi";
  @override
  String get systeemUitleg =>
      "Myöhempää varten: kuka sen asensi ja mihin asti takuu on voimassa. Kaikki saa jäädä tyhjäksi. Tiedot tulevat mukaan varmuuskopioon.";
  @override
  String get systeemInstallateur =>
      "Asentaja";
  @override
  String get systeemGeplaatst =>
      "Asennettu";
  @override
  String get systeemGarantie =>
      "Takuu voimassa";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Varaus: ${percent(pct)} ($moment). Sovellus laskee siitä eteenpäin.";
  @override
  String get boilerOpwarmUren =>
      'Lämmitysaika (kylmästä)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Lähde: MeteoSwiss (ICON-CH), CC BY 4.0, muokattu";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Aggregaatti: ei tarpeen ${isToday ? 'tänään' : 'huomenna'}. Aurinko täyttää akun joka tapauksessa.";
  @override
  String ogWeerVoor(String plaats) =>
      "Sää on paikalle $plaats. Oletko muualla? Valitse paikka ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Enemmän kuin $max? Valitse $max. Kohdassa $pad lisäät loput toiseksi kattolappeeksi.";
  @override
  String get aannamePanelenGeschat =>
      "Paneelien määrä on arvio: et vielä tiennyt sitä käyttöönotossa.";
  @override
  String get accuStandHuisUitleg =>
      "Katso akun tai invertterin sovelluksesta. Syötä siinä näkyvä prosentti.";
  @override
  String get allInZonderNettarief =>
      "Siihen tulee vielä verkkoyhtiösi siirtomaksu. Sovellus laskee sen mukaan.";
  @override
  String frAchtUren(String duur) =>
      "Ranskassa halpojen tuntien mittarissa on 8 halpaa tuntia päivässä. Syötit $duur. Puuttuuko jakso, esimerkiksi iltapäivältä?";
  @override
  String totaalBeurten(int runs) =>
      '${_plural(runs, one: 'kerran', other: '$runs kertaa')} omalla aurinkosähköllä';
  @override
  String get hetHelePlan =>
      "Koko suunnitelma";
  @override
  String get gebruiktAanname =>
      "Se on tavallinen kerta: sovellus olettaa tämän kulutuksen.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: sovellukselle ohjelma kestää $duur.";
  @override
  String get timerAndersKop =>
      "Eikö se ihan sovi?";
  @override
  String timerAndersUitleg(String geen) =>
      "Voiko koneesi asettaa vain aloitusajan, kuten käynnistys klo 10:00? Valitse silloin ”$geen” ja aseta aika itse. Sovellus suunnittelee silloin vain päiville, jolloin joku on kotona. Eikö ajastin mene niin lyhyeksi kuin sovellus sanoo? Käynnistä kone silloin itse sillä hetkellä.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Pistorasia-akkusi ei täyty: aurinkosi lataa siihen ${approxKwh(kwh)}. Se, mitä käytät päivällä, tulee suoraan paneeleistasi.";
  @override
  String kaartSluitenVan(String titel) =>
      "Sulje: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Laskettu: $bedrag per kWh.";
  @override
  String get ogGeneratorOok =>
      "Lataatko maasähköllä tai ajon aikana? Syötä silloin ne tunnit ja kW tähän.";
  @override
  String get ecoDuurtLanger =>
      "Se kestää kuitenkin kauemmin.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam valmis ennen klo $tijd: se on kalliimpaa kuin halvimpana hetkenä.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam valmis ennen klo $tijd: se ei mahdu. Ilman tätä päättymisaikaa hetki löytyisi.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Ei päivitetty: tämän yhteyden talo on poistettu, joten sovellus ei enää jaa mitään. Jos haluat jakaa taas, napauta ”$huisOntkoppelen”. Pyydä sitten koodi toiselta ja napauta ”$huisHebCode”.';
  @override
  String get uitnodigingUitleg =>
      'Lähetä tämä koodi uuteen puhelimeen tai anna sen skannata QR-koodi. Puhelin näyttää sitten luvun; napauta tässä samaa lukua. Vasta silloin se on yhdistetty.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Voimassa klo $tijd asti, yhdelle puhelimelle.';
  @override
  String get uitnodigingGeldig =>
      'Koodi toimii kerran, 10 minuutin ajan.';
  @override
  String get uitnodigingMaken =>
      'Luodaan kutsua…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Ei yhteyttä yhdistämispalvelimeen. Yritä uudelleen.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam haluaa yhdistää. Mikä luku on siinä puhelimessa?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Puhelin haluaa yhdistää. Mikä luku on siinä puhelimessa?';
  @override
  String get uitnodigingWeigerKnop =>
      'En tunne, hylkää';
  @override
  String get uitnodigingGeweigerd =>
      'Hylätty. Mitään ei jaettu.';
  @override
  String get uitnodigingKlaar =>
      'Yhdistetty. Jaatte nyt kotiväen tiedot.';
  @override
  String get uitnodigingMislukt =>
      'Yhdistäminen ei onnistunut. Mitään ei jaettu; luo uusi koodi.';
  @override
  String get uitnodigingFoutGetal =>
      'Luku oli väärä. Mitään ei jaettu; luo uusi koodi.';
  @override
  String get uitnodigingTeVeel =>
      'Kaksi puhelinta käytti tätä koodia. Varmuuden vuoksi se pysäytettiin; mitään ei jaettu.';
  @override
  String get uitnodigingVerlopen =>
      'Tämä koodi on vanhentunut. Mitään ei jaettu.';
  @override
  String get uitnodigingNieuw =>
      'Luo uusi koodi';
  @override
  String get uitnodigingGetalTitel =>
      'Napauta tätä lukua puhelimessa, joka on jo yhdistetty';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Napauta lukua $getal puhelimessa, joka on jo yhdistetty.';
  @override
  String get uitnodigingWachten =>
      'Odotetaan toista puhelinta…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Odotetaan: $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Tämä koodi ei enää toimi. Pyydä uusi.';
  @override
  String get hOntkoppeld =>
      'Yhteys poistettu. Tämä puhelin ei enää jaa mitään.';
  @override
  String get hOntkoppeldLater =>
      'Yhteys poistettu. Palvelin päivitetään heti, kun yhteys palaa.';
  @override
  String get hTeVaakGeprobeerd =>
      'Tästä verkosta on yritetty yhdistää liian monta kertaa viimeisen tunnin aikana. Yritä uudelleen tunnin kuluttua.';
  @override
  String hTeVaakOver(int m) =>
      'Tästä verkosta on yritetty yhdistää liian monta kertaa viimeisen tunnin aikana. Yritä uudelleen $m minuutin kuluttua.';
  @override
  String get hScanGeenCode =>
      'Tämä QR-koodi ei ole yhdistämiskoodi. Osoita kameralla toisen puhelimen QR-koodia.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Ei vieläkään luettavissa. Palauta varmuuskopio tai määritä sovellus uudelleen.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Ota myös laiteavaimet mukaan (salattuina)";
  @override
  String get backupSleutelsUitleg =>
      "Silloin sinun ei tarvitse yhdistää laitteitasi uudelleen uudessa puhelimessa. Avaimet menevät tiedostoosi salattuina, salalauseella jonka vain sinä tiedät.";
  @override
  String get backupSleutelsKies =>
      "Valitse salalause";
  @override
  String get backupSleutelsWaarschuwing =>
      "Käytä vähintään 10 merkkiä. Ilman tätä salalausetta et voi palauttaa avaimia. Emme voi auttaa siinä. Kirjoita se ylös turvalliseen paikkaan.";
  @override
  String get backupSleutelsVeld =>
      "Salalause";
  @override
  String get backupSleutelsNogEens =>
      "Salalause uudelleen";
  @override
  String get backupSleutelsTeKort =>
      "Käytä vähintään 10 merkkiä.";
  @override
  String get backupSleutelsNietGelijk =>
      "Salalauseet eivät ole samat.";
  @override
  String get backupSleutelsAan =>
      "Ota käyttöön";
  @override
  String get backupSleutelsTerugVraag =>
      "Palautetaanko laiteavaimet?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Tässä tiedostossa ovat laiteavaimesi salattuina. Kirjoita salalauseesi, niin ne palautetaan. Ohitatko tämän? Silloin yhdistät laitteesi uudelleen.";
  @override
  String get backupSleutelsFout =>
      "Salalause ei ole oikea. Yritä uudelleen.";
  @override
  String get backupSleutelsOverslaan =>
      "Ohita";
  @override
  String get backupSleutelsKlaar =>
      "Laiteavaimesi on palautettu.";
  @override
  String get backupSleutelsMislukt =>
      "Palautus ei onnistunut. Yhdistä laitteesi uudelleen.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Kirjaudu uudelleen näihin yhteyksiin: $namen.";
  @override
  String get huisCodeLabel =>
      'Yhdistämiskoodi. Käytä Kopioi- tai Jaa-toimintoa.';
  @override
  String get backupSleutelsNietMee =>
      "Laiteavaimesi eivät päässeet tiedostoon tällä kertaa. Yritä myöhemmin uudelleen.";
  @override
  String get backupMetSleutels =>
      "Laiteavaimesi mukana, salattuina.";
  @override
  String get backupZonderSleutels =>
      "Ilman laiteavaimia. Tee uusi varmuuskopio.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Käytä useampia eri merkkejä.";
  @override
  String get backupSleutelsToon =>
      "Näytä salalause";
  @override
  String get backupSleutelsVerberg =>
      "Piilota salalause";
  @override
  String get backupSleutelsOokHier =>
      "Ota ne mukaan myös tässä puhelimessa";
  @override
  String backupSleutelsDatum(String datum) =>
      "Tämä tiedosto on ajalta ${datumEind(datum)} Käytä salalausetta, joka sinulla silloin oli.";
  @override
  String get backupSleutelsInloggen =>
      "Jotkin yhteydet voivat silti pyytää kirjautumaan uudelleen.";
  @override
  String get backupSleutelsUitMelding =>
      "Uusissa varmuuskopioissa ei ole enää laiteavaimia. Vanhemmissa tiedostoissa on yhä, salattuina.";
  @override
  String get backupSleutelsVoorstel =>
      "Alla olevissa kentissä on jo valmiina vahva salalause sinulle: viisi satunnaista englanninkielistä sanaa. Kirjoita se muistiin tai tallenna se salasanojen hallintaan. Voit myös kirjoittaa oman.";
  @override
  String get backupSleutelsAndere =>
      "Toinen salalause";
  @override
  String get backupSleutelsGekopieerd =>
      "Salalause kopioitu. Säilytä se turvallisessa paikassa.";
  @override
  String get backupSleutelsTeZwak =>
      "Tämä salalause on liian helppo arvata. Pidennä sitä sanoilla, jotka eivät liity toisiinsa, tai käytä ehdotettua.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Peruttujen sääntöjen luettelo vanheni $datum. Sovellus käyttää sitä yhä, mutta ei saanut uudempaa.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Kirjaudu uudelleen";
  @override
  String get verhuisSleutelsInBestand =>
      "Tässä tiedostossa ovat laiteavaimesi salattuina. Pidä salalauseesi käsillä.";
  @override
  String get nieuweTelefoonSleutels =>
      "Palauta laiteavaimet";
  @override
  String get huisMetingenDelenAan =>
      "Jaa mittaukseni kotiväen kanssa";
  @override
  String get uitnodigingGastMislukt =>
      "Tämä puhelin ei voinut tallentaa yhteyttä. Pyydä uusi koodi.";
  @override
  String get uitnodigingWachtOvername =>
      "Odotetaan, että toinen puhelin ottaa sen vastaan…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Toinen puhelin ei ottanut sitä vastaan. Luo uusi koodi.";
  @override
  String get uitnodigingGeenGetal =>
      "Etkö näe numeroa uudessa puhelimessa? Napauta silloin ”$uitnodigingWeigerKnop”.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Ei yhteyttä. Yritämme edelleen.";
  @override
  String get huisUitlegPrijs =>
      "Yhdistä kotisi puhelimet. Silloin näet, mitä joku muu on jo käynnistänyt. Kaikki on salattu; me emme voi lukea sitä.";
  @override
  String get huisAlleenZonPrijs =>
      "Muu kotiväki näkee, mitä käynnistit tänään tai eilen ja milloin, myös ”$alGedaan”. Säästösi lasketaan vain omassa puhelimessasi. ”$vandaagNiet” on vain sinun.";
  @override
  String get uitnodigingNieuweApp =>
      "Eikö SunMoment ole vielä puhelimessasi? Asenna sovellus, napauta ensimmäisellä näytöllä ”$alElders” ja liitä koodi.";
  @override
  String get uitnodigingEerstApp =>
      "Eikö toisessa puhelimessa ole vielä SunMomentia? Asenna sovellus siihen ensin. Koodi toimii vain 10 minuuttia.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Yhteensä noin $totaal\u00A0kWp ($wp paneelia kohden)";
  @override
  String get iOntkoppelenMislukt =>
      "Yhteyden katkaiseminen ei onnistunut. Yritä uudelleen.";
  @override
  String get iOostEnWest =>
      "Itä ja länsi";
  @override
  String iRichtingGeschat(String richting) =>
      "Kunnes tiedät, sovellus laskee aurinkoisimman suunnan mukaan: $richting.";
  @override
  String get iKwpWeetIk =>
      "Tiedän kokonaistehon (kWp)";
  @override
  String get iKwpVeld =>
      "Kokonaisteho";
  @override
  String get iKwpUitleg =>
      "Löytyy tarjouksesta tai invertterin sovelluksesta. Sovellus laskee paneelien määrän.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: jos on pakko, mieluiten klo $tijd";
  @override
  String get lVoorDeZon =>
      "Ennen aurinkoa, jotta kuivausrumpu saa auringon.";
  @override
  String get bwZonEnPrijs =>
      "Valittu auringon ja sähkön hinnan mukaan.";
  @override
  String get sJaarBedragFout =>
      "Kirjoita summa vuodessa, pilkulla tai pisteellä.";
  @override
  String get sGetalGroterDanNul =>
      "Kirjoita nollaa suurempi luku.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Ilman aurinkoa talosi käyttää illalla $avondKw\u00A0kW (oma lukusi) ja yöllä $nachtKw\u00A0kW (sovelluksen valitsema).${warmtepompKw == null ? '' : " Lämpöpumppusi lasketaan mukaan myös auringon jälkeen: noin $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Olet itse syöttänyt, että sisään menevästä tulee takaisin ${percent(pct)}. Sovellus laskee sillä.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Akku $nu viimeisimmässä mittauksessa ($tijd), alin $laag, ylin $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Mitattu, kun sovellus oli auki, tässä tai jonkun kotiväen puhelimessa.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Käynnistetty klo $aan · valmis noin klo $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Käynnistetty klo $aan · valmis';
  @override
  String get akAllesKlaar =>
      'Kaikki on valmista.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment on Gala Appsin itsenäinen sovellus. Mainitut valmistajat eivät ole tehneet, testanneet eivätkä hyväksyneet sovellusta eivätkä anna siihen apua. Tuotenimet kuuluvat omistajilleen, ja ne ovat tässä vain kertomassa, minkä laitteen voit lukea.";
  @override
  String get koppelAlleenEigen =>
      "Yhdistä vain laite, joka on sinun tai jota saat hallinnoida. Jos se kuuluu vuokranantajallesi tai jollekulle muulle, kysy ensin. Älä koskaan kierrä salasanaa tai muuta suojausta.";
  @override
  String get koppelGevorderden =>
      "Edistyneille";
  @override
  String get koppelGevorderdenUitleg =>
      "Nämä laitteet luetaan Modbusin tai muun salasanattoman liitännän kautta. Sen otat käyttöön sinä tai asentajasi. Lue ensin varoitus.";
  @override
  String get koppelOpenWaarschuwing =>
      "Lue tämä, ennen kuin otat tämän liitännän käyttöön. Siinä ei ole salasanaa. Kun se on päällä, mikä tahansa kotiverkkosi laite, myös vieraan laite tai saastunut laite, voi lukea laitettasi ja joskus myös ohjata sitä. Älä avaa reitittimeesi porttia tähän laitteeseen. Poista liitäntä käytöstä, kun et enää käytä yhteyttä: yhteyden poistaminen SunMomentissa ei tee sitä. Epäiletkö? Jätä se pois päältä; sovellus toimii myös ilman yhteyttä.";
  @override
  String get koppelOpenUit =>
      "Poista liitäntä käytöstä laitteestasi, kun et enää käytä sitä.";
  @override
  String get koppelNieuwLabel =>
      "Yhdistäminen on uutta ja vielä vähän testattu. Testi näyttää heti, toimiiko se sinulla.";
  @override
  String get koppelNieuwUitleg =>
      "Tämä yhteys on tehty valmistajan dokumentaation mukaan, mutta sitä ei ole vielä vahvistettu oikean laitteen testiraportilla; alla oleva testi näyttää heti, toimiiko se sinulla.";
  @override
  String get koppelGarantieAlgemeen =>
      "Sovellus lukee vain mittausarvoja eikä lähetä laitteeseesi asetuksia. Takuusta vastaa valmistaja; tarkista epäselvissä tapauksissa takuuehtosi.";
  @override
  String get koppelGarantieMaker =>
      "Sovellus vain lukee; tarkista epäselvissä tapauksissa takuuehtosi.";
  @override
  String get koppelGarantieBosch =>
      "Sovellus luo yhdyskäytävääsi kerran käyttöavaimen eikä lähetä muita asetuksia. Yhteyden poistaminen ei poista avainta yhdyskäytävästä. Tarkista epäselvissä tapauksissa takuuehtosi.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL kirjoittaa, että kaikki väärinkäyttö päättää takuun.";
  @override
  String get koppelGarantieAnker =>
      "Anker kirjoittaa, että väärä käyttö voi vaikuttaa takuuseen tai vahingoittaa laitetta.";
  @override
  String get koppelGarantieVictron =>
      "Victron tarjoaa Modbus TCP:n sellaisenaan, maksutta ja ilman takuuta.";
  @override
  String get koppelGarantieFritz =>
      "AVM ei anna tälle liitännälle takuuta ja voi muuttaa sitä ilmoittamatta.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong kirjoittaa, että käytät tätä liitäntää omalla vastuullasi eikä SunStrong ota siitä vastuuta.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber kirjoittaa, ettei se takaa vakautta, tukea eikä yhteensopivuutta tämänkaltaisille omille integraatioille.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU kirjoittaa, että käytät tätä liitäntää omalla vastuullasi ja että se voi muuttua.";
  @override
  String get vKoppelDruk =>
      "Laite vastaa, mutta ei anna juuri nyt tietoja. Ehkä se on vasta käynnistymässä. Yritä uudelleen minuutin päästä.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Merkin $merk palvelin pyytää sovellusta odottamaan. Yritä uudelleen vartin päästä.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Merkin $merk palvelin antaa juuri nyt virheen. Et voi itse tehdä asialle mitään. Yritä myöhemmin uudelleen.";
  @override
  String get vKoppelKaartOnbekend =>
      "Laite antaa vastauksen, jota sovellus ei tunne. Testaa uudelleen napauttamalla tästä.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Tämä ei ole EcoFlow-järjestelmäsi pääyksikkö. Kirjoita pääyksikön IP-osoite.";
  @override
  String get vKoppelFritzGeenMeter =>
      "FRITZ!Boxisi vastaa, mutta ei näe juuri nyt FRITZ!Smart Energy 250 -laitetta. Onko se päällä ja rekisteröity FRITZ!Boxiisi?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Laite vastaa, mutta sillä ei ole juuri nyt tuoretta mittausta. Katso laitteen omasta sovelluksesta, mittaako se vielä.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Mukaan laskettuja päiviä: $n / $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Paneelisi tuottavat noin ${percent(pct)} siitä, mitä sovellus odottaa. Se on huomattavan paljon. Ovatko paneelien määrä ja paneelikohtainen teho oikein?";
  @override
  String get vWaakhondGrens =>
      "Olet ilmoittanut rajan sille, kuinka paljon saat syöttää verkkoon. Aurinkoisina päivinä raja voi jarruttaa paneelejasi. Silloin pienempi tuotto on normaalia.";
  @override
  String get vCsvLeeg =>
      "Lokissasi ei ole vielä käyttökertoja, joten jaettavaa ei vielä ole.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Kuukausittain';
  @override
  String get perMaandTelefoon =>
      'Nämä ovat tämän puhelimen käyttökerrat.';
  @override
  String perMaandEerder(String sinds) =>
      'Sovellus ei enää tiedä vanhempien käyttökertojen kuukautta. Ne ovat mukana kohdassa ”$sinds”.';
  @override
  String eersteBeurt(String maand) =>
      'Ensimmäinen käyttökerta: $maand';
  @override
  String get balkonOvernemen =>
      'Minulla on tämä sarja';
  @override
  String get balkonOvernemenUitleg =>
      'Silloin sovellus ajoittaa laitteesi tämän sarjan aurinkosähkölle.';
  @override
  String klokVerzetOp(String datum) =>
      '$datum kelloja siirretään tunnilla. Katso silloin täältä uudelleen: aika voi olla toinen.';
  @override
  String meldTijdTip(String tijd) =>
      'Käynnistät laitteesi yleensä noin klo $tijd. Ilmoitus voi tulla juuri ennen sitä.';
  @override
  String meldTijdZet(String tijd) =>
      'Aseta ilmoitus klo $tijd';
  @override
  String get nachtMeten =>
      'Laske se sähkömittarilla';
  @override
  String get nachtMetenUitleg =>
      'Lue mittari, kun menet nukkumaan ja kun heräät, myös pilkun jälkeiset numerot. Älä käytä niinä tunteina pesukonetta tai astianpesukonetta äläkä lataa autoa. Näkyykö kaksi lukemaa? Laske ne yhteen.';
  @override
  String get nachtStandAvond =>
      'Lukema nukkumaan mennessä';
  @override
  String get nachtStandOchtend =>
      'Lukema aamulla';
  @override
  String get nachtUren =>
      'Tunteja välissä';
  @override
  String nachtUitkomst(String watt) =>
      'Silloin kotisi kuluttaa noin $watt.';
  @override
  String get nachtKanNiet =>
      'Tämä ei voi pitää paikkaansa. Tarkista lukemat ja tunnit.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Siksi se käynnistyy noin klo $echt eikä parhaaseen aikaan, noin klo $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Jos teet asetuksen klo $tijd, laite käynnistyy parhaaseen aikaan.";
  @override
  String aiMorgenAan(String tijd) =>
      'Käynnistä huomenna klo $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Tänään ei ole sopivaa aikaa näille: $namen.' : 'Huomenna ei ole sopivaa aikaa näille: $namen.'} Et halua mitään suunniteltua välille $van–$tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: tänään akusta, klo $tijd alkaen" : "$name: huomenna akusta, klo $tijd alkaen";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Nyt $kw\u00A0kW ylimääräistä, riittää näille: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Tuntihinnat ovat tässä ennuste (viimeisin päivitys: $tijd). Uudempaa ei juuri nyt ole, joten hinnat voivat poiketa tästä.";
  @override
  String backupLogBestand(String bestand) =>
      "Puuttuuko vanhempia merkintöjä? Valitse silloin ”$bestand”. Se on ajalta ennen lokin vioittumista.";
  @override
  String get logBeschadigd =>
      "Osa lokistasi oli vioittunut, eikä sitä voitu lukea. Siksi tästä voi puuttua vanhempia merkintöjä. Tästä lähtien sovellus laskee taas normaalisti.";
  @override
  String get opbrengstTitelDag =>
      "Syötä paneeliesi tuotto";
  @override
  String get opbrengstVraagDag =>
      "Montako kWh invertterisi sovellus näyttää tälle päivälle?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Sovellus odotti sinä päivänä $verwacht. Ero on suuri. Ovatko luku ja päivä oikein? Napauta silloin vielä kerran ”$knop”.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Sovellus odottaa nyt ${percent(pct)} vähemmän. Se johtuu vastauksistasi kysymykseen ”$vraag”."
      : "Sovellus odottaa nyt ${percent(pct)} enemmän. Se johtuu vastauksistasi kysymykseen ”$vraag”.";
  @override
  String get tipLijnLijst =>
      "Ripusta pyykki lämpimänä ja aurinkoisena päivänä ulos kuivausrummun sijaan.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "Mitattuina tunteina sovellus odotti aurinkoa $kwh.";
  @override
  String csvBereik(int dagen) =>
      "Tiedostossa ovat käyttökertasi viimeisten $dagen päivän ajalta.";
  @override
  String bespaardBekend(String bedrag) =>
      "Säästetty kerroilla, joiden hinta tiedetään: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Kiinteät tunnit ilman sähköä';
  @override
  String get stroomuitvalHint =>
      'Katkaistaanko sähkö aikataulun mukaan? Lisää tunnit.';
  @override
  String get stroomuitvalUitleg =>
      'Katkaistaanko sinulta sähkö aikataulun mukaan? Lisää ne tunnit tähän. Sovellus ei silloin suunnittele mitään niille tunneille eikä varttiin ennen ja jälkeen. Muuttuuko aikataulu? Muuta se täällä, sillä sovellus ei hae sitä itse.';
  @override
  String get stroomuitvalDagen =>
      'Minä päivinä?';
  @override
  String get stroomuitvalNacht =>
      'Jatkuuko katko yli keskiyön? Valitse silloin päivä, jona se alkaa.';
  @override
  String get stroomuitvalGeenDag =>
      'Valitse vähintään yksi päivä.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: sähkö katkeaa ennen käynnistystä. Ajastimen asetus voi silloin kadota. Aseta se mieluummin vasta klo $tijd jälkeen.';
  @override
  String uitvalZon(String uren) =>
      'Aikataulusi mukaan sähkö on poikki aurinkoisina tunteina ($uren). Siksi sovellus ei suunnittele silloin mitään.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Tänään ei löydy aikaa: $namen. Sovellus ei suunnittele mitään tunneille, joina sinulla ei ole sähköä ($uren).'
          : 'Huomenna ei löydy aikaa: $namen. Sovellus ei suunnittele mitään tunneille, joina sinulla ei ole sähköä ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Aikataulusi mukaan ei sähköä: $uren.';
}
