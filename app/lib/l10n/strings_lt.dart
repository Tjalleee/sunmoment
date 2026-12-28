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

/// Lietuvių. Polite "jūs" (lowercase), as most Lithuanian consumer apps;
/// buttons in the infinitive ("Išsaugoti"), instructions in the imperative
/// ("Nustatykite").
class StringsLt extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Saulės yra tik tomis valandomis, kai programėlė nieko neplanuoja ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Greičiausiai ${isToday ? 'artimiausiomis dienomis' : 'po rytojaus'} aiškiai saulėčiau nebus.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Vandens šildytuvas: tegul šildo pigiomis valandomis ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Vandens šildytuvas: tegul šildo pigiausiomis valandomis ($window).";
  @override
  String get boilerZonderPanelen =>
      "Vandens šildytuvas: tegul šildo pigiausiomis valandomis.";
  @override
  String get boilerVoetZonderPanelen =>
      "Nenustatykite vandens šildytuvo žemiau 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Pradžia pasikeitė: $tijd pranešimas atšauktas.";
  @override
  String get pHerinneringMislukt =>
      "Priminimo nustatyti nepavyko. Bandykite dar kartą.";
  @override
  String get pHeroAllesGeregeld =>
      "Šiandien viskas sutvarkyta.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Priminti rytoj $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Rytoj $tijd gausite pranešimą.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: laikmačiui dar per toli – nustatykite jį rytoj nuo $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "Šis pabaigos laikas šiandien jau praėjo. Pasirinkite vėlesnį laiką.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Pagal $scheme į tinklą atiduota elektra vertinga maždaug tiek pat, kiek patių suvartota. Laikas tada svarbus daugiausia dėl saulės, ne dėl pinigų. Saulės laikai lieka.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Pagal $scheme už į tinklą atiduotą elektrą gaunate fiksuotą kainą, didesnę nei elektros iš tinklo kaina. Todėl, kol ši tvarka galioja, elektros naudojimas patiems pinigų nesutaupo.";
  @override
  String get terugleverenLevertNiets =>
      "Čia už į tinklą atiduotą elektrą nieko negaunate. Kiekviena patių suvartota kWh sutaupo visą elektros kainą.";
  @override
  String get terugleverenMinder =>
      "Čia už į tinklą atiduotą elektrą gaunate mažiau, nei kainuoja elektra iš tinklo. Todėl naudoti ją patiems apsimoka.";
  @override
  String get terugkoopEigen =>
      "Čia užmokestis už į tinklą atiduotą elektrą nurodytas jūsų pačių sutartyje su tiekėju. Įveskite jį prie savo kainų ($instellingen → $stroomEnPrijs), ir programėlė parodys, kiek verta naudoti savo elektrą.";
  @override
  String get regelPiekNetbedrijf =>
      "Dalis jūsų tinklo mokesčio priklauso nuo to, kiek elektros naudojate vienu metu. Kaip tai matuojama, sprendžia jūsų tinklo operatorius. Daug didelių prietaisų vienu metu paprastai jį padidina.";
  @override
  String get regelPiekBlokken =>
      "Dalis jūsų tinklo mokesčio priklauso nuo sutartos galios kiekviename laiko bloke. Tai jūsų penkių didžiausių 15 minučių intervalų vidurkis kiekviename bloke, matuojant nuo spalio iki rugsėjo. Viršijus ją, už perviršį mokate papildomai. Daug didelių prietaisų vienu metu jį padidina. Galite paprašyti tinklo operatoriaus pakeisti sutartą galią.";
  @override
  String get piekNotitieAlgemeen =>
      "Vieną po kito, ne visus kartu: taip didžiausias jūsų suvartojimas lieka mažas, o kartu ir dalis tinklo mokesčio.";
  const StringsLt();

  @override
  String get zonnig => 'Saulėta diena';
  @override
  String get wisselend => 'Iš dalies saulėta';
  @override
  String get weinigZon => 'Mažai saulės';

  @override
  String get vandaag => 'Šiandien';
  @override
  String get morgen => 'Rytoj';
  @override
  String get besteMoment => 'Saulė šviečia į jūsų modulius';

  @override
  String get deelKnop => 'Siųsti namiškiams';
  @override
  String get deelOnderwerp => 'Saulės planas iš SunMoment';
  @override
  String get deelVoet => 'Įvertis pagal orų prognozę, per SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${isToday ? 'Šiandien' : 'Rytoj'} ${sunny ? 'saulėta' : 'iš dalies saulėta'}, '
      'geriausias laikas $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: įjunkite dabar, baigs apie $klaar.'
      : '$naam: pradžia $start, baigs apie $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Šiandien' : 'Rytoj'} nėra gero laiko dideliems prietaisams.';
  @override
  String get geenVerwachting =>
      'Šiai dienai prognozės dar nėra. Patikrinkite vėliau.';
  @override
  String get bewaarDeWas =>
      'Jei negalite laukti: elektra daugiausia iš tinklo. Jei galite, rinkitės eco programą: ji naudoja mažiau elektros.';

  @override
  String weekdagKort(int weekday) =>
      const ['Pr', 'An', 'Tr', 'Kt', 'Pn', 'Št', 'Sk'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'pirmadienis',
        'antradienis',
        'trečiadienis',
        'ketvirtadienis',
        'penktadienis',
        'šeštadienis',
        'sekmadienis',
      ][weekday - 1];

  /// The weekday after "iki" (genitive): "iki trečiadienio".
  String _weekdagIki(int weekday) => const [
        'pirmadienio',
        'antradienio',
        'trečiadienio',
        'ketvirtadienio',
        'penktadienio',
        'šeštadienio',
        'sekmadienio',
      ][weekday - 1];

  @override
  String get komendeDagen => 'Artimiausios dienos';
  @override
  String get besteLabel => 'geriausia';
  @override
  String get weekOnzeker => 'Kuo toliau, tuo mažiau tikra.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Skalbinius atidėkite iki ${isTomorrow ? 'rytojaus' : _weekdagIki(weekday)}: '
      'tada daugiau saulės, apie $venster '
      '(${onzeker ? 'dar neaišku' : 'įvertis'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Greičiausiai ${isToday ? 'artimiausiomis dienomis' : 'po rytojaus'} '
      'aiškiai saulėčiau nebus. Jei skalbiniai negali laukti, '
      '${isToday ? 'šiandien' : 'rytoj'} apie $venster – geriausia proga '
      '(iš dalies jūsų saulės energija).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Skalbinius atidėkite iki ${_weekdagIki(weekday)}${onzeker ? ' (dar neaišku)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Geriausia proga: $venster';
  @override
  String get kanaalWeek => 'Geriausia skalbimo diena (žiemą)';
  @override
  String get kanaalWeekUitleg =>
      'Sekmadienio vakarą: geriausia savaitės skalbimo diena tamsiuoju metų laiku';
  @override
  String weekTitel(int weekday) =>
      'Geriausia skalbimo diena: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Daugiausia saulės apie $venster. Neaišku: tą rytą patikrinkite programėlę.';
  @override
  String get weerdata =>
      'Orų duomenys: Deutscher Wetterdienst (DWD), pasaulinis modelis ICON, licencija CC BY 4.0, SunMoment juos paverčia savais orų failais (Bunny.net). Android įrenginiuose kartais kaip atsarga per Bright Sky. Daliai vietovių taip pat DMI (HARMONIE DINI) ir ECMWF (IFS open data), licencija CC BY 4.0, o Jungtinėse Valstijose NOAA (HRRR). Saulės elektrą apskaičiavo SunMoment. Tipiniai saulės metai vietovei: PVGIS, © Europos Sąjunga.';
  @override
  String get opnieuw => 'Bandyti dar kartą';
  @override
  String get brandveilig =>
      'Saugumo sumetimais geriau nenaudokite prietaisų, kai miegate arba nesate namie. Laikmatį naudokite tik tada, jei tai saugu jūsų prietaisui. Pasirūpinkite veikiančiu dūmų detektoriumi.';
  @override
  String get teZonnig => 'Per optimistiška';
  @override
  String get klopte => 'Maždaug taip';
  @override
  String get teSomber => 'Per pesimistiška';
  @override
  String get bedanktKalibratie => 'Ačiū. Prognozė prisitaikys.';
  @override
  String get batterijNotitie =>
      'Su namų baterija laikas mažiau svarbus: baterija ir taip sukaupia perteklių.';
  @override
  String get stekkerbatterijNotitie =>
      'Su kištukine baterija laikas vis tiek svarbus: kaitindamos vandenį skalbimo mašina ir indaplovė naudoja daug daugiau, nei duoda baterija.';
  @override
  String get capaciteitNotitie =>
      'Vieną po kito, ne visus kartu: taip jūsų didžiausia galia pagal galios tarifą (Flandrija) lieka maža.';
  @override
  String get piekNotitie =>
      'Vieną po kito, ne visus kartu: taip didžiausia jūsų mėnesio galia lieka maža.';
  @override
  String verouderdeData(String tijd) => 'Nėra ryšio – paskutinė prognozė: $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Naujos prognozės dar nėra – paskutinė prognozė: $tijd.';
  @override
  String get taalEnWeergave => 'Kalba ir išvaizda';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Vienoje kryptyje gali būti daugiausia ${panelenAantal(max)}. Pirmiausia pašalinkite modulius iš stogo dalių.';
  @override
  String get taalMeertalig => 'Kalba · Language';
  @override
  String get waarPanelen => 'Kur yra jūsų saulės moduliai?';
  @override
  String get panelenOpDak => 'Ant stogo';
  @override
  String get panelenDakStekker => 'Stogas + balkoniniai moduliai';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof ant stogo + $plug ${_plural(plug, one: 'balkoninis', few: 'balkoniniai', other: 'balkoninių')}, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Stogas';
  @override
  String get stekkerDeel => 'Balkoniniai moduliai';
  @override
  String deel(int n) => 'Dalis $n';
  @override
  String get geenAutoBoiler => 'Nei automobilio, nei vandens šildytuvo';
  @override
  String get omvormerVraag => 'Jūsų inverterio galia';
  @override
  String get omvormerUitleg => 'Kiek vatų gali tiekti jūsų rinkinys? '
      'Tai rasite ant inverterio arba instrukcijoje.';
  @override
  String get grpApp => 'Programėlė';
  @override
  String panelenAantal(int n) =>
      '$n ${_plural(n, one: 'modulis', few: 'moduliai', other: 'modulių')}';
  @override
  String get timerBereikHint => 'Pažiūrėkite, iki kiek valandų galima nustatyti, pvz., 24\u00A0val.';
  @override
  String get checkGeplandUit =>
      'Rytinis pranešimas nesuplanuotas: jis išjungtas. Įjunkite jį skiltyje '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Rytinis pranešimas nesuplanuotas: telefonas yra kitoje laiko juostoje '
      'nei jūsų moduliai.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Paskutinį kartą savaime atnaujinta: $tijd. Tai per seniai: '
      'Android stabdo programėlę.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: laikmatis nustatytas';
  @override
  String get alleenStekker => 'Tik balkoniniai moduliai';
  @override
  String get stekkerStand => 'Kaip jie pritvirtinti?';
  @override
  String get dakRechtop => 'Vertikaliai (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Vėliau: $naam $tijd';
  @override
  String get heroAllesAan => 'Viskas įjungta. Visa kita vyks savaime.';
  @override
  String get statusStraks => 'Vėliau';
  @override
  String get statusVoorbij => 'Praėjo';
  @override
  String boilerKlok(String from, String to) =>
      'Vandens šildytuvas: nustatykite laiko relę $from⁠–⁠$to. Šis laikas tinka artimiausioms savaitėms.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Vandens šildytuvas: dabar nustatykite laiko relę $from⁠–⁠$to.'
      '${clockChanged ? ' Laikrodžiai persukti viena valanda.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Atlikta';
  @override
  String get boilerKlokSeizoen =>
      'Vandens šildytuvas: šiomis savaitėmis per mažai saulės. Tegul šildo naktį.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Šiandien saulės pakaks.' : 'Rytoj saulės pakaks.';
  @override
  String boilerKlokDeels({required bool today}) =>
      '${today ? 'Šiandien' : 'Rytoj'} vandens šildytuvui lieka šiek tiek saulės: likusi dalis iš tinklo.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      '${today ? 'Šiandien' : 'Rytoj'} vandens šildytuvui lieka mažai saulės: jis naudos elektrą iš tinklo.';
  @override
  String stapVan(int n, int total) => 'Žingsnis $n iš $total';
  @override
  String besparingKop(String amount) => 'Apie $amount per metus';
  @override
  String get besparingModelKort =>
      'Nuo 2027 m., jei skalbimo mašina, indaplovė ir džiovyklė veikia jūsų '
      'pačių saulės energija (vidutinis namų ūkis).';
  @override
  String get besparingModelExtra =>
      'Su elektriniu vandens šildytuvu arba elektromobiliu gali būti '
      '40⁠–⁠370 € per metus.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Skalbimo mašina, indaplovė ir džiovyklė kartu gali perkelti apie '
      '$kwh kWh per metus į saulėtas valandas. Kiekviena pačių '
      'suvartota kWh verta maždaug $gap daugiau nei atiduota į tinklą.';
  @override
  String get besparingAlgemeenExtra =>
      'Su elektriniu vandens šildytuvu arba elektromobiliu gali būti daug daugiau.';
  @override
  String get wattPerPaneelKort => 'Vieno modulio galia, W (žr. pasiūlymą, pvz., 430)';
  @override
  String get codeGekopieerd => 'Kodas nukopijuotas.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Valdiklis priklauso pilnajai versijai.";
  @override
  String get beurtenVolledig =>
      "Paleidimų skaičiavimas priklauso pilnajai versijai.";
  @override
  String get autoBoilerVolledig =>
      "Automobilis ir vandens šildytuvas priklauso pilnajai versijai.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Bandomojo laikotarpio pabaiga: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Po to pranešimų nebebus.";
  @override
  String get meldingenVolledig => 'Pranešimai yra pilnoje versijoje.';
  @override
  String panelenNaar(bool north) => north
      ? 'Moduliai dabar nukreipti į šiaurę, kaip įprasta šioje vietoje.'
      : 'Moduliai dabar nukreipti į pietus, kaip įprasta šioje vietoje.';
  @override
  String avondmeldingAan(String hhmm) =>
      'Vakarinis pranešimas dabar įjungtas ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'vakar $tijd';

  @override
  String get wasmachine => 'Skalbimo mašina';
  @override
  String get vaatwasser => 'Indaplovė';
  @override
  String get wasdroger => 'Džiovyklė';

  @override
  String eindtijd(String tijd) => 'Nustatykite pabaigos laiką $tijd';
  @override
  String startOm(String tijd) => 'Įjunkite $tijd';
  @override
  String get momentVoorbij =>
      'Jau per vėlu, kad visas ciklas veiktų saulės energija.';
  @override
  String get zetNuAan => 'Įjunkite dabar';
  @override
  String get geenApparaten =>
      'Skiltyje $instellingen → $grpApparaten pasirinkite, kuriuos prietaisus planuoti.';
  @override
  String get drogerNaThuiskomst =>
      'Džiovyklę planuojame tik tada, kai kas nors yra namie, o pagal jūsų nustatymus saulėčiausiu dienos metu namie nieko nėra.';
  @override
  String get alleenAlsThuis =>
      'Šiuos prietaisus planuojame tik tada, kai kas nors yra namie, o pagal jūsų nustatymus saulėčiausiu dienos metu namie nieko nėra.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Laikmačio dar negalima nustatyti taip toli į priekį. Nustatykite jį rytoj, nuo $tijd.'
      : 'Laikmačio dar negalima nustatyti taip toli į priekį. Nustatykite jį nuo $tijd.';
  @override
  String get timerMorgenochtend =>
      'Laikmačio dar negalima nustatyti taip toli į priekį. Nustatykite jį rytoj ryte.';

  /// Hours as "val.", the way displays and Lithuanian texts write them:
  /// the same in every case ("po 6 val.", "6,5 val.").
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    return m == 0 ? '$h val.' : '$h,5 val.';
  }

  @override
  String urenKort(int h) => '$h\u00A0val.';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Geriausias metas jūsų prietaisams';
  @override
  String get welkomUitleg =>
      "Ryte programėlė pasako, kelioms valandoms nustatyti laikmatį. Jei turite saulės modulius, saulėtą dieną prietaisas tada veikia jūsų pačių saulės energija, t. y. jūsų modulių elektra. Jei turite pigias valandas, programėlė jas parodo.";
  @override
  String get welkomAutoBoiler => "Tai tinka ir jūsų elektromobiliui bei vandens šildytuvui.";
  @override
  String get besparingModel =>
      'Nuo 2027 m. vidutinis namų ūkis su saulės moduliais sutaupo apytiksliai '
      '10⁠–⁠70 € per metus, kai skalbimo mašina, indaplovė ir '
      'džiovyklė veikia savo saulės energija. Su elektriniu vandens šildytuvu '
      'arba elektromobiliu gali būti 40⁠–⁠370 € per metus.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Skalbimo mašina, indaplovė ir džiovyklė kartu gali perkelti apie '
      '50⁠–⁠220 kWh per metus į saulėtas valandas. Kiekviena pačių '
      'suvartota kWh verta maždaug $gap daugiau nei atiduota į tinklą. Tai apie '
      '$perYear per metus. Su elektriniu vandens šildytuvu arba elektromobiliu '
      'gali būti daug daugiau.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
        Currency.eur => '$amount €',
        Currency.chf => '$amount CHF',
        Currency.gbp => '$amount £',
        Currency.dkk => '$amount kr.',
      };
  @override
  String moneyIso(String iso, String amount) {
    amount = groupThousands(amount);
    for (final c in Currency.values) {
      if (c.name.toUpperCase() == iso) return money(c, amount);
    }
    return '$amount $iso';
  }

  @override
  String get besparingZonderBedrag =>
      'Skalbimo mašina, indaplovė ir džiovyklė kartu gali perkelti apie '
      '50⁠–⁠220 kWh per metus į saulėtas valandas. Kiek tai '
      'sutaupo, priklauso nuo skirtumo tarp elektros kainos ir to, ką gaunate '
      'už į tinklą atiduotą elektrą.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Pagal $scheme į tinklą atiduota elektra įskaitoma į iš tinklo paimtą '
      'elektrą. Todėl, kol ši tvarka galioja, prietaisų naudojimas saulės '
      'energija sąskaitą sumažina nedaug.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Ar jums vis dar taikoma senoji tvarka ($scheme)?';
  @override
  String get oudeRegelingUitleg => "Naujoms elektrinėms ji nebetaikoma. Įjunkite, jei jūsų elektrinei ji vis dar taikoma: tada programėlė į ją atsižvelgs.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Įjungta: programėlė nebeduoda patarimų apie pinigus, nes pagal šią tvarką paros metas sąskaitą keičia mažai. Saulės valandos lieka.';
  @override
  String get land => 'Šalis';
  @override
  String get plaats => 'Vietovė';
  @override
  String countryName(Country c) => switch (c) {
        Country.nl => 'Nyderlandai',
        Country.be => 'Belgija',
        Country.de => 'Vokietija',
        Country.at => 'Austrija',
        Country.ch => 'Šveicarija',
        Country.li => 'Lichtenšteinas',
        Country.lu => 'Liuksemburgas',
        Country.gb => 'Jungtinė Karalystė',
        Country.fr => 'Prancūzija',
        Country.dk => 'Danija',
        Country.world => 'Kita šalis',
      };

  @override
  String get stap1Titel => 'Kur yra jūsų saulės moduliai?';
  @override
  String get stap1Uitleg => "Vietovė reikalinga orams ir jūsų elektros kainoms. Jokio adreso, jokio GPS: pakanka netoliese esančios vietovės.";
  @override
  String get weerdataKort =>
      'Orai: DWD (CC BY 4.0), saulės elektrą apskaičiavo SunMoment.';
  @override
  String get opbrengstLink =>
      'Ar įvertis tikslus? Įveskite vakarykštę gamybą';
  @override
  String get ritmeVraag => 'Kaip dažnai norite gauti pranešimą?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Apie 2× per savaitę',
        NudgeRhythm.some => 'Apie 3× per savaitę',
        NudgeRhythm.every => 'Kiekvieną saulėtą dieną',
      };
  @override
  String get ritmeUitleg =>
      'Programėlė parenka saulėčiausias artimiausias dienas. Vienas pranešimas apima visus jūsų prietaisus.';
  @override
  String get meldingSub => 'Saulėčiausiomis dienomis.';
  @override
  String startRond(String tijd) => 'Pradžia apie $tijd';
  @override
  String get thuiskomVraag => 'Kada kas nors paprastai grįžta namo?';
  @override
  String get thuiskomWisselt => 'Būna įvairiai';
  @override
  String get thuiskomAnderUur => 'Kita valanda…';
  @override
  String get thuiskomUitleg =>
      'Tada skalbiniai bus išskalbti dar saulei šviečiant, iki jums grįžtant. Džiovyklė veikia tik tada, kai kas nors yra namie.';
  @override
  String proefNog(int days) =>
      'Nemokamas bandomasis laikotarpis: liko $days ${_plural(days, one: 'diena', few: 'dienos', other: 'dienų')}';
  @override
  String proefEindigtOm(String tijd) =>
      "Nemokamas bandomasis laikotarpis: baigiasi šiandien $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Nemokamas bandomasis laikotarpis: baigiasi rytoj $tijd";
  @override
  String get proefVoorbijTitel => 'Jūsų nemokamas bandomasis laikotarpis baigėsi';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Įsigyti' : 'Įsigyti už $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Jau pirkote? Atkurkite pirkinį.";
  @override
  String get gekocht => 'Įsigyta. Ačiū už palaikymą.';
  @override
  String get koopMislukt => 'Pirkimas nepavyko. Bandykite dar kartą vėliau.';
  @override
  String get koopWacht =>
      'Jūsų mokėjimas dar apdorojamas. Tai gali šiek tiek užtrukti.';
  @override
  String get winkelWeg =>
      'Šiuo metu nepavyksta pasiekti Play parduotuvės. Atidarykite Play parduotuvę, patikrinkite, ar esate prisijungę, ir bandykite dar kartą.';
  @override
  String get geenAankoop => "Šioje Google paskyroje pirkinio nerasta. Pirkote kita paskyra? Pasirinkite tą paskyrą „Play“ parduotuvėje ir bakstelėkite dar kartą.";
  @override
  String get huisTitel => 'Namiškiai';
  @override
  String get huisUitleg =>
      'Susiekite telefonus savo namuose. Tada savaitės kortelė skaičiuoja visų ciklus su saule, o jūs matote, ką kitas jau įjungė. Viskas užšifruota; mes to perskaityti negalime.';
  @override
  String get huisStart => 'Rodyti mano kodą';
  @override
  String get huisCodeUitleg =>
      'Nusiųskite šį kodą į kitą telefoną ir ten įveskite jį skiltyje $instellingen, tada $grpApp, tada $huisTitel, tada $huisHebCode. Niekam kitam jo neduokite: kiekvienas, turintis kodą, mato jūsų vietą ir nustatymus ir gali keisti tai, ką bendrinate.';
  @override
  String get huisCodeDelen => 'Bendrinti kodą';
  @override
  String get huisHebCode => 'Turiu kodą';
  @override
  String get huisCodeVeld => 'Namiškio kodas';
  @override
  String get huisCodeFout =>
      'Šis kodas neteisingas. Bakstelėkite „$huisScan“ ir nukreipkite kamerą į QR kodą kitame telefone arba nukopijuokite visą kodą ir bakstelėkite „$huisPlakken“.';
  @override
  String get huisCodeEigen =>
      'Tai paties šio telefono kodas. Įveskite kito telefono kodą.';
  @override
  String get huisKoppelenMislukt =>
      'Susieti nepavyko. Patikrinkite interneto ryšį ir bandykite dar kartą.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Iškarpinėje nėra namiškio kodo. Nukopijuokite visą kodą ir įklijuokite dar kartą.';
  @override
  String get huisBezigBijwerken =>
      'Atnaujinama…';
  @override
  String get huisPlakken => 'Įklijuoti';
  @override
  String get huisKoppelen => 'Susieti';
  @override
  String get huisWelGekoppeld => 'Susieta.';
  @override
  String get huisOntkoppelen => 'Atsieti';
  @override
  String get huisOntkoppelenVraag =>
      'Atsieti? Kiti telefonai nebematys jūsų ciklų. Tai, kas jau gauta, liks.';
  @override
  String get huisNietGekoppeld => 'Nesusieta';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: susiejimo kodas';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Dar nesusieta. Bendrinkite kodą su kitu telefonu.'
      : 'Susieta su $others ${_plural(others, one: 'kitu telefonu', few: 'kitais telefonais', other: 'kitų telefonų')}';
  @override
  String huisLaatst(String when) => 'Paskutinį kartą atnaujinta: $when';
  @override
  String huisBericht(String code) =>
      'Susiekite savo SunMoment su manuoju: $instellingen, tada $grpApp, tada $huisTitel, tada $huisHebCode. Šio kodo niekam kitam neduokite.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Kartu: šią savaitę $runs× savo saulės energija';
  @override
  String get widgetProefVoorbij =>
      'Bandomasis laikotarpis baigėsi · atidarykite SunMoment';
  @override
  String get volledigTitel => 'SunMoment pilna versija';
  @override
  String get eenmalig => 'Mokate vieną kartą, be prenumeratos.';
  @override
  String get geenPlaatsGevonden =>
      'Vietovė nerasta. Pabandykite didesnę vietovę netoliese.';
  @override
  String get schattingBewolking =>
      'Mūsų orų šaltinis čia neturi saulės šviesos matavimų. Saulę vertiname pagal debesuotumą, todėl tai mažiau tikslu.';
  @override
  String get aantalPanelen => 'Modulių skaičius';
  @override
  String get richting => 'Kur nukreipti moduliai?';
  @override
  List<String> get compass => const [
        'Š',
        'ŠR',
        'R',
        'PR',
        'P',
        'PV',
        'V',
        'ŠV',
      ];
  @override
  List<String> get compassLong => const [
        'Šiaurė',
        'Šiaurės rytai',
        'Rytai',
        'Pietryčiai',
        'Pietūs',
        'Pietvakariai',
        'Vakarai',
        'Šiaurės vakarai',
      ];
  @override
  String get tweedeKant => 'Kur nukreipta antroji pusė?';
  @override
  String get meerDakvlakken => 'Moduliai daugiau nei viena kryptimi';
  @override
  String get meerDakvlakkenUitleg =>
      'Pavyzdžiui, rytai ir vakarai arba plokščias ir šlaitinis stogas.';
  @override
  String dakvlak(int n) => 'Stogo dalis $n';
  @override
  String get dakvlakToevoegen => 'Pridėti dalį';
  @override
  String get dakvlakWeghalen => 'Pašalinti dalį';
  @override
  String get weergave => 'Išvaizda';
  @override
  String get themaSysteem => 'Kaip telefone';
  @override
  String get themaLicht => 'Šviesi';
  @override
  String get themaDonker => 'Tamsi';
  @override
  String get verdelingVraag => 'Kiek modulių yra kiekvienoje pusėje?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 ${_plural(n1, one: 'modulis', few: 'moduliai', other: 'modulių')} · '
      '$kant2: $n2 ${_plural(n2, one: 'modulis', few: 'moduliai', other: 'modulių')}';
  @override
  String get soortDak => 'Stogo tipas';
  @override
  String get dakSchuin => 'Šlaitinis (${approx('35°')})';
  @override
  String get dakPlat => 'Plokščias (${approx('12°')})';
  @override
  String get dakSteil => 'Status (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Jei tai įvesite, programėlė tiksliau apskaičiuos jūsų modulių gamybą. Kiek kWh jie pagamino pernai? Tai rasite inverterio programėlėje.';
  @override
  String get jaarOpbrengstKort => 'Praėjusių metų gamyba (nebūtina)';
  @override
  String get jaarOpbrengstFout => 'Įveskite sveikąjį skaičių, pavyzdžiui, 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Šiems moduliams tai neįprastas skaičius. Patikrinkite nulių skaičių.';
  @override
  String get batterijVraag => 'Ar turite bateriją saulės energijai kaupti?';
  @override
  String get batterijNee => 'Ne';
  @override
  String get batterijThuis => 'Namų baterija';
  @override
  String get batterijStekker => 'Kištukinė baterija';
  @override
  String get batterijStekkerUitleg => 'Turite abi? Tada pasirinkite abi.';
  @override
  String get stap3Titel => 'Kurie prietaisai turi veikti saulės energija?';
  @override
  String get timerVraag => 'Kokį laikmatį turi jūsų skalbimo mašina?';
  @override
  String get timerVraagVaatwasser => 'Kokį laikmatį turi jūsų indaplovė?';
  @override
  String get zelfdeTimerVaatwasser =>
      'Indaplovė turi tokį patį laikmatį kaip skalbimo mašina';
  @override
  String get timerVraagDroger => 'Kokį laikmatį turi jūsų džiovyklė?';
  @override
  String get zelfdeTimerDroger =>
      'Džiovyklė turi tokį patį laikmatį kaip skalbimo mašina';
  @override
  String get eigenApparaatToevoegen => 'Pridėti savo prietaisą';
  @override
  String get eigenApparaatAanpassen => 'Jūsų prietaisas';
  @override
  String get eigenVoorbeelden => 'Greitas pasirinkimas:';
  @override
  String get eigenNaam => 'Pavadinimas';
  @override
  String get eigenNaamHint => 'Pvz., duonkepė';
  @override
  String get eigenVermogen => 'Kiek vatų? Žr. etiketę ant prietaiso.';
  @override
  String get eigenDuur => 'Kiek laiko jis veikia?';
  @override
  String get eigenPiekDuur => 'Kiek laiko trunka dalis, kai jis naudoja daugiausia elektros?';
  @override
  String get eigenPiekVraag => 'Kada jis naudoja daugiausia elektros?';
  @override
  String get eigenPiekGelijk => 'Maždaug vienodai visą laiką';
  @override
  String get eigenPiekBegin => 'Daugiausia pradžioje (įkaitimas)';
  @override
  String get eigenTimerVraag => 'Kokį laikmatį jis turi?';
  @override
  String get eigenWegVraag => 'Ar jis gali veikti, kai nieko nėra namie?';
  @override
  String get eigenNietVoor =>
      'Ne šildytuvui, kaitlentei, gruzdintuvei ar lygintuvui: jų negalima palikti veikti be priežiūros.';
  @override
  String get weghalen => 'Pašalinti';
  @override
  String get wijzigingenBewaren => 'Išsaugoti pakeitimus?';
  @override
  String get weggooien => 'Atmesti';
  @override
  String get voorbeeldEbike => 'E. dviračio baterija';
  @override
  String get voorbeeldOntvochtiger => 'Oro sausintuvas';
  @override
  String watt(int w) => '${w >= 1000 ? '${w ~/ 1000} ${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0valanda', few: '$h\u00A0valandos', other: '$h\u00A0valandų');
    final ms = _plural(m, one: '$m\u00A0minutė', few: '$m\u00A0minutės', other: '$m\u00A0minučių');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs ir $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m min.';
    return m == 0 ? '$h val.' : '$h val. $m min.';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Pabaiga po … val.';
  @override
  String get timerStartOver => 'Pradžia po … val.';
  @override
  String get timerEindtijd => clockTexts('Pabaigos laikas (pvz., baigs 14:00)');
  @override
  String get timerGeen => 'Nėra laikmačio';
  @override
  String get timerBereik => 'Kiek ilgiausiai galima nustatyti laikmatį?';
  @override
  String get thuisVraag =>
      'Ar dieną paprastai kas nors būna namie ir gali įjungti prietaisus?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Taip: programėlė kiekvienam prietaisui parenka saulėčiausią dienos '
          'laiką. Įjungiate patys arba naudojate laikmatį. Džiovyklė taip pat '
          'gali veikti dieną.'
      : 'Ne: skalbimo mašinai ir indaplovei nurodomas laikmačio nustatymas, '
          'todėl jos veikia saulės energija, kol jūsų nėra. Džiovyklė laukia, kol '
          'būsite namie: saugiau būti šalia, kai ji veikia. Su vakariniu '
          'pranešimu jau vakare žinote, kaip nustatyti laikmatį.';
  @override
  String get infoStekkerTitel => 'Kas yra balkoninė saulės elektrinė?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Balkoninė saulės elektrinė – tai keli moduliai, kuriuos patys '
      'įjungiate į elektros lizdą. ${general ? 'Kiek vatų leidžiama, skiriasi kiekvienoje šalyje.' : 'Kartu jie gali tiekti daugiausia $watts\u00A0W.'}\n\n'
      'Klausime „$omvormerVraag“ pasirinkite, kiek vatų gali tiekti jūsų '
      'rinkinys. Turite ir modulių ant stogo? Tada tai galioja tik '
      'balkoniniams moduliams, ne stogui.';
  @override
  String get infoBatterijTitel => 'Namų baterija ar kištukinė baterija?';
  @override
  String get infoBatterij =>
      'Namų baterija: didelė baterija (dažnai nuo 5 iki 15\u00A0kWh), kurią '
      'prijungia montuotojas. Dieną ji sukaupia didelę dalį jūsų saulės energijos.\n\n'
      'Kištukinė baterija: mažesnė baterija (dažnai nuo 1 iki 3\u00A0kWh), kurią '
      'patys įjungiate į elektros lizdą. Paprastai ji tiekia daugiausia 800\u00A0W. Kiek vatų leidžiama, skiriasi kiekvienoje šalyje.\n\n'
      'Galite turėti abi. Tada pasirinkite abi.\n\n'
      'Ką tai reiškia programėlei? Su namų baterija laikas mažiau svarbus: '
      'baterija ir taip sukaupia perteklių. Turint tik kištukinę bateriją, '
      'laikas vis tiek svarbus: kaitindama vandenį skalbimo mašina naudoja '
      'apie 2000\u00A0W, daug daugiau, nei duoda baterija.\n\n'
      'Dingo elektra? Baterija maitina namus tik tada, jei ji įrengta su rezervinio maitinimo jungtimi. Pasiteiraukite montuotojo.';
  @override
  String get infoThuisTitel => 'Kodėl šis klausimas?';
  @override
  String get infoThuis =>
      'Jūsų atsakymas planą keičia taip:\n\n'
      '• Taip: programėlė kiekvienam prietaisui parenka saulėčiausią laiką. '
      'Įjungiate patys arba naudojate laikmatį.\n\n'
      '• Ne: skalbimo mašinai ir indaplovei nurodomas laikmačio nustatymas, '
      'todėl jos veikia saulės energija, kol jūsų nėra. Džiovyklę programėlė planuoja '
      'tik tada, kai esate namie: taip saugiau. Su vakariniu pranešimu jau '
      'vakare žinote, kaip nustatyti laikmatį.\n\n'
      '• Dieną jūsų šaldytuvas, maršrutizatorius ir kiti prietaisai taip pat naudoja saulės elektrą. '
      'Tada skalbimo mašinai lieka mažiau. '
      'Kai kas nors namie, šios sąnaudos didesnės: programėlė skaičiuoja apie 400\u00A0vatų, kitaip 250\u00A0vatų. '
      'Todėl programėlė tada planuoja šiek tiek atsargiau.';
  @override
  String get auto2Vraag => "Ar namie kraunate ir antrą elektromobilį?";
  @override
  String get auto2ThuisVraag => "Kada antras automobilis dieną būna namie?";
  @override
  String get auto2Uitleg =>
      "Antras automobilis gauna saulę, kuri lieka, kol kraunasi pirmasis. Pigios valandos ir pranešimas lieka pirmajam automobiliui.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Antras automobilis: nustatykite įkrovimo srovę $amps\u00A0A, nuo $from iki $to. Apie $kwh\u00A0kWh iš jūsų stogo.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Antras automobilis: vis dėlto namuose? Tada nuo $from iki $to, $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Antras automobilis: šiandien po pirmojo automobilio lieka per mažai saulės."
      : "Antras automobilis: rytoj po pirmojo automobilio liks per mažai saulės.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Automobilis: įkroviklyje arba automobilio programėlėje nustatykite $amps A (įkrovimo srovė), nuo $from iki $to. Apie $kwh kWh iš jūsų stogo.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler
          ? 'Automobilis ir vandens šildytuvas'
          : (car ? 'Elektromobilis' : 'Vandens šildytuvas');
  @override
  String get autoNiet =>
      'Automobilis: šiandien liko per mažai saulės. Kraukite, kai jums patogu.';
  @override
  String get autoVoorbij =>
      'Automobilis: šiandienos saulė jau baigėsi. Kraukite, kai jums patogu.';
  @override
  String get boilerVoet =>
      "Žiemą trūksta karšto vandens? Naktį pridėkite antrą šildymo laiką. Nenustatykite vandens šildytuvo žemiau 60\u00A0°C.";
  @override
  String get autoVraag => 'Ar namie kraunate elektromobilį?';
  @override
  String get autoGeen => 'Ne';
  @override
  String get auto1Fase => "Taip, viena faze (1\u00A0fazė)";
  @override
  String get auto3Fasen => "Taip, trimis fazėmis (3\u00A0fazės)";
  @override
  String get ampVraag =>
      "Kiek amperų vienai fazei krauna jūsų automobilis? Rinkitės mažesnę automobilio ir įkroviklio reikšmę.";
  @override
  String get boilerVraag =>
      'Ar turite vandens šildytuvą su laiko rele arba šilumos siurblį su karšto vandens talpa?';
  @override
  String get boilerGeen =>
      "Ne, arba nežinau";
  @override
  String get boilerElektrisch => 'Elektrinis vandens šildytuvas';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Saulės vandens šildytuvas su elektriniu kaitintuvu';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Šilumos siurblys (karštas vanduo) su savo laiko programa";
  @override
  String get ja => 'Taip';
  @override
  String get nee => 'Ne';
  @override
  String get meldingKnop => 'Siųsti man pranešimą saulėtomis dienomis';
  @override
  String get zonderMelding => 'Rodyti mano planą';
  @override
  String get verder => 'Toliau';
  @override
  String get terug => 'Atgal';
  @override
  String get klaar => 'Atlikta';

  @override
  String get instellingen => 'Nustatymai';
  @override
  String get meldingen => 'Pranešimai';
  @override
  String get ochtendmelding => 'Rytinis pranešimas';
  @override
  String get tijdOchtendmelding => 'Rytinio pranešimo laikas';
  @override
  String get tijdAvondmelding => 'Vakarinio pranešimo laikas';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Pasirinkite laiką nuo 16:00. Pranešimas dingsta vidurnaktį; planą tada rasite programėlėje.');
  @override
  String get avondmelding => 'Vakarinis pranešimas: rytojaus planas';
  @override
  String get privacyBronnen => 'Privatumas ir šaltiniai';
  @override
  String get privacyTekst =>
      'Paskyros nereikia, o programėlė mums nesiunčia nieko, ką galėtume perskaityti. Mus pasiekia tik atsiliepimo žinutė, kurią išsiunčiate patys.\n\nOrų prognozės jūsų telefonas prašo pats (orų tarnybų, pavyzdžiui, Vokietijos DWD, duomenys). Prognozė skirta jūsų vietai, o programėlė ją sujungia su jūsų saulės moduliais, stogu ir prietaisais. Visose šalyse programėlė pirmiausia klausia mūsų pačių orų failų Bunny.net (Europos įmonė). Kad jūsų vieta liktų privati, iš ten telefonas atsisiunčia didelio regiono orus. Iš jų telefonas pats išsirenka prognozę jūsų vietai, maždaug 10\u00A0km kvadratui. Taip niekas nesužino, kur gyvenate, o prognozė vis tiek vietinė. Jei iš mūsų orų failų nepavyksta, Android telefonas klausia Bright Sky. Tada programėlė siunčia jūsų vietą, suapvalintą iki maždaug 10\u00A0km ploto. Kaip ir per bet kurią interneto užklausą, orų tarnyba, kurios klausiama, mato jūsų IP adresą.\n\niPhone ar iPad įrenginyje programėlė orų prašo tik iš mūsų pačių orų failų Bunny.net, bet kurioje šalyje.\n\nBe susiejimo visi jūsų nustatymai lieka telefone. Jei susiejate namiškius, jūsų ciklai užšifruoti keliauja per mūsų nedidelį scenarijų Bunny.net; mes jų perskaityti negalime. Jei susiejate namiškius, užšifruoti keliauja ir jūsų namų nustatymai (pvz., vieta, stogas, prietaisai ir sutartis), kad namiškis galėtų juos perimti vienu mygtuku. Mes jų perskaityti negalime. Taip pat perduodama, kurį prietaisą šiandien pažymėjote kaip Jau padaryta. Tai niekada neskaičiuojama kaip sutaupymas.\n\nSu dinamine sutartimi telefonas iš Bunny.net taip pat atsisiunčia jūsų kainų zonos kainų failą. Australijoje (išskyrus Vakarų Australiją ir Šiaurės teritoriją) tai jūsų NEM regiono failas. Danijoje pasirinkus tinklo operatorių, jis atsisiunčia ir jo tarifų failą. Jūsų vietovė nesiunčiama. Per kiekvieną užklausą, taip pat ir Android telefone, paslauga mato jūsų IP adresą, kaip ir bet kurioje svetainėje.';
  @override
  String get privacyTekstKoppelen =>
      "Jei prijungiate skaitiklį, inverterį ar bateriją, jūsų telefonas juos nuskaito tik kol programėlė atidaryta: dažniausiai tiesiai jūsų „Wi-Fi“ tinkle, kelių prekių ženklų atveju per gamintojo paslaugą, su raktu, kurį ten susikuriate patys. Tas raktas siunčiamas tik tam gamintojui, ne mums. Jei susiejate ir namų ūkį, įrenginio adresas (be rakto) ir jo matavimai siunčiami užšifruoti.";
  @override
  String get privacyVerklaring => 'Visa privatumo politika';
  @override
  String get ossLicenties => 'Atvirojo kodo licencijos';
  @override
  String get weerdataLicentie => 'Orų duomenų licencija (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'SunMoment pranešimai išjungti. Įjunkite juos programėlės nustatymuose.';

  @override
  String klaarRond(String tijd) => 'baigs apie $tijd, kai grįšite namo';

  @override
  String get gedaan => 'Įjungta';
  @override
  String get widgetMeerApparaten => 'Daugiau prietaisų';
  @override
  String mijlpaal(int n) =>
      'Pasiekimas: jūsų $n-asis ciklas savo saulės energija.';
  @override
  String zonweek(int n) => n == 0
      ? 'Šią savaitę dar nė karto savo saulės energija'
      : 'Šią savaitę $n× savo saulės energija';
  @override
  String get huisVol =>
      'Namų ūkis pilnas: galima susieti daugiausia 8 telefonus. Seni telefonai, kurių neatsiejote, dar skaičiuojami 90 dienų. Nenorite laukti? Bakstelėkite „$huisNieuweCode“ ir nusiųskite naują kodą namiškiams.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Dabar negalite sumokėti? Naudokite SunMoment nemokamai.";
  @override
  String get gratisVragenTitel =>
      "Naudoti SunMoment nemokamai";
  @override
  String get gratisVragenUitleg =>
      "Kiekvienas turėtų galėti protingai naudotis savo saulės elektra ar pigiomis valandomis, net kai kurį laiką trūksta pinigų. Kiekvienos savo saulės elektros kWh, kurią sunaudojate patys, nereikia imti iš tinklo. Todėl SunMoment galite naudotis ir nemokamai. Šiame telefone gaunate viską, be klausimų.";
  @override
  String get gratisVragenUitleg2 =>
      "Vėliau seksis geriau? Visada galėsite įsigyti programėlę arba palikti arbatpinigių ($instellingen → $volledigTitel). Taip padėsite ir kitiems, kurie negali sumokėti.";
  @override
  String get gratisVragenJa =>
      "Naudoti nemokamai";
  @override
  String get gratisGekozen =>
      "SunMoment naudojate nemokamai. Smagu, kad esate su mumis.";
  @override
  String get gratisGekozenKort =>
      "SunMoment naudojate nemokamai.";
  @override
  String get tochKopen =>
      "Vis tiek įsigyti";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Ar dabar galite įsigyti SunMoment?";
  @override
  String get gratisVraagTekst =>
      "SunMoment jau kurį laiką naudojate nemokamai. Ar dabar galite sumokėti? Vienu pirkiniu padedate programėlei ir tiems, kurie negali sumokėti. Tęsti nemokamai taip pat galima; tada niekas nesikeičia.";
  @override
  String get gratisDoorgaan =>
      "Tęsti nemokamai";
  @override
  String get nietMeerVragen =>
      "Daugiau neklausti";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Orai: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Orai: KNMI ir Vokietijos meteorologijos tarnyba (DWD)";
  @override
  String get knmiBron => "Šaltinis: KNMI, CC BY 4.0, apdorota";
  @override
  String bronBewerkt(String bron) =>
      "Šaltinis: $bron, apdorota";
  @override
  String weerKortVan(String namen) => 'Orai: $namen';
  @override
  String get dmiBron => "Šaltinis: DMI, CC BY 4.0, apdorota";
  @override
  String get ecmwfBron =>
      'Ši paslauga paremta European Centre for Medium-Range Weather Forecasts (ECMWF) duomenimis ir produktais. Šaltinis: www.ecmwf.int, licencija CC BY 4.0, apdorojo SunMoment. ECMWF neatsako už duomenų klaidas ar spragas, jų prieinamumą ar žalą, kilusią juos naudojant.';
  @override
  String get noaaBron => "Šaltinis: NOAA (HRRR), apdorota";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Pasirinkite savo prekės ženklą";
  @override
  String get koppelMerkNietInProef =>
      "Šis prekės ženklas nėra šio bandymo dalis. Programėlė jo nenuskaito. Atjunkite jį čia.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment nuotoliu laikinai išjungė šį prekės ženklą. Programėlė dabar šio įrenginio nenuskaito. Kai prekės ženklas vėl bus įjungtas, skaitymas tęsis savaime; jums nieko daryti nereikia.";
  @override
  String get koppelNieuwereVersie =>
      "Šie susiejimai yra iš naujesnės programėlės versijos. Atnaujinkite programėlę, kad galėtumėte juos pakeisti.";
  @override
  String get koppelModbusWaarschuwing =>
      "Perskaitykite tai prieš įjungdami Modbus. Modbus neturi slaptažodžio. Kai jis įjungtas, bet kuris jūsų namų tinklo įrenginys, taip pat svečio ar užkrėstas įrenginys, gali nuskaityti jūsų inverterį, o daugelio modelių atveju ir pakeisti nustatymus. Pasirinkite „tik skaitymas“, jei jūsų įrenginys tai turi. Neatidarykite maršrutizatoriuje jokio prievado į šį įrenginį. Jei įkroviklis ar energijos valdiklis jau naudoja Modbus, pirmiausia paklauskite savo montuotojo. Kai nebenaudosite ryšio, vėl išjunkite Modbus: atjungimas SunMoment programėlėje to nepadaro. Abejojate? Palikite jį išjungtą; programėlė veikia ir be ryšio.";
  @override
  String get koppelModbusZelfAan =>
      "Įjungsiu savarankiškai";
  @override
  String get koppelModbusUit =>
      "Kai nebenaudosite Modbus, vėl jį išjunkite savo įrenginyje.";
  @override
  String get koppelTesterMededeling =>
      "Naudojate bandomąją versiją. Šis prekės ženklas dar neišbandytas su tikru įrenginiu. Programėlė tik nuskaito matavimus ir nesiunčia jokių nustatymų. Jei įrenginyje reikia ką nors įjungti, pirmiausia perskaitykite to žingsnio įspėjimą, o po bandymo vėl tai išjunkite, jei nenorite palikti. Niekada neišjunkite slaptažodžio dėl šio bandymo. Jei kas nors nepavyksta ar abejojate: sustokite ir parašykite mums el. laišką. Dalyvauti nemokama ir savanoriška; sustoti galite bet kada.";
  @override
  String get koppelVerslagUitleg =>
      "Mygtuku „Siųsti bandymo ataskaitą“ siunčiate Gala Apps: prekės ženklą, modelį, programinę įrangą, prievadą ir suapvalintus matavimus. Jokio IP adreso ir jokio serijos numerio. Taip pat matome vardą ir el. pašto adresą ar numerį, iš kurio siunčiate. Tai naudojame jungimui tobulinti ir užfiksuoti, kad prekės ženklas veikia su tikru įrenginiu. Jūsų žinutę ištriname ne vėliau kaip po 12 mėnesių; ataskaitą saugome be jūsų vardo ir adreso. Siųsti savanoriška; siųsdami duodate sutikimą. Atšaukti ar ištrinti: parašykite mums el. laišką.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Kaip tai vadina jūsų gamintojas?";
  @override
  String get timerMerkIntro =>
      "Iš instrukcijų, kurias perskaitėme. Palieskite savo gamintoją.";
  @override
  String timerMerkNaam(String naam) =>
      "Instrukcijoje tai vadinama „$naam“.";
  @override
  String timerMerkKies(String keuze) =>
      "Programėlėje pasirinkite: „$keuze“.";
  @override
  String get timerMerkStapHalf =>
      "Šis prietaisas nustatomas pusvalandžio žingsniais.";
  @override
  String get timerMerkStapUur =>
      "Šis prietaisas nustatomas valandos žingsniais.";
  @override
  String timerMerkMax(String uren) =>
      "Galima nustatyti iki $uren į priekį.";
  @override
  String timerMerkMin(String uren) =>
      "Trumpiausias laikas – $uren.";
  @override
  String get timerMerkBron =>
      "Tai paimta iš gamintojo instrukcijos arba pagalbos puslapio. Kitas modelis gali veikti kitaip. Tada pažiūrėkite prietaiso instrukcijoje.";
  @override
  String get timerHulpMerkNiet =>
      "Jūsų gamintojo nėra sąraše? Kiekvienas gamintojas tai vadina savaip. Pažiūrėkite prietaiso instrukcijoje.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Tik kai kas nors yra namie";
  @override
  String get thuisAlleenUit =>
      "Prietaisas gali veikti su laikmačiu, kai jūsų nėra namie.";
  @override
  String get thuisAlleenAan =>
      "Tada prietaisą planuojame tik tada, kai kas nors yra namie. Dieną, kai jūsų nėra, jis palauks, kol grįšite.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: įjunkite prieš pat išeidami. Saulė: ${approxPercent(pct)} (grįžus namo ${approxPercent(later)}). Tik jei tai saugu šiam prietaisui.";
  @override
  String zodraThuis(String name) =>
      "$name: įjunkite vos grįžę namo. Kas valandą saulės vis mažiau.";
  @override
  String get avondMaaktNietUit =>
      "Kai grįžtate namo, saulės jau beveik nėra. Tada nesvarbu, kurią valandą ką nors įjungsite.";
  @override
  String get eerderWegHint =>
      "Išeinate anksčiau? Tegul pranešimas ateina anksčiau.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: šiandien dieną nieko nėra namie."
      : "$names: rytoj dieną nieko nebus namie.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Rytoj kas nors bus namie ir prognozuojama saulė."
      : "${const ['Pirmadienį', 'Antradienį', 'Trečiadienį', 'Ketvirtadienį', 'Penktadienį', 'Šeštadienį', 'Sekmadienį'][weekday - 1]} kas nors bus namie ir prognozuojama saulė.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "Skiltyje „$tegel“ nurodyta, kad ${const ['pirmadieniais', 'antradieniais', 'trečiadieniais', 'ketvirtadieniais', 'penktadieniais', 'šeštadieniais', 'sekmadieniais'][weekday - 1]} dieną kas nors yra namie.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Ar savaitgalį esate namie? Nustatykite tai skiltyje „$tegel“. Tada džiovyklę suplanuosime ir tomis dienomis."
      : "Ar savaitgalį esate namie? Nustatykite tai skiltyje „$tegel“. Tada tomis dienomis suplanuosime ir tai, kas laukia, kol kas nors bus namie.";
  @override
  String get weekendInstellen => "Nustatyti savaitgalį";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Jūsų kištukinė baterija bus pilna apie $tijd. Ką įjungsite po to, veiks saulės energija, kuri kitaip nueitų į tinklą.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Parinko programėlė: jūsų kištukinė baterija ${kw == null ? '' : 'kraunasi ir atiduoda iki $kw kW bei '}duoda namams elektros, kai jos reikia. Ar ji visada atiduoda tiek pat? Tada laikas po to, kai ji prisipildo, dar svarbesnis.";
  @override
  String get accuStekkerGrootteVraag =>
      "Kokio dydžio jūsų kištukinė baterija?";
  @override
  String get accuStekkerZonderGrootte =>
      "Be dydžio programėlė negali pasakyti, kada ji bus pilna. Dydį rasite baterijos programėlėje arba instrukcijoje.";
  @override
  String get accuStekkerHint =>
      "Įveskite dydį, tada programėlė pasakys, kada ji bus pilna.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Skaičiuota be jūsų kištukinės baterijos. Todėl čia nėra sumos. Įveskite jos dydį skiltyje $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Su kištukine baterija sutaupymu laikoma tai, kiek mažiau namas paima iš tinklo, palyginti su ciklu įprastu laiku (pradžia tarp $van ir $tot). Programėlė tai skaičiuoja pusvalandžio atkarpomis, kartu su baterija.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Saulėtomis dienomis jūsų saulė ir pigios valandos dažniausiai sutampa: apie vidurdienį. Tada šis planas padeda ir turint dinaminę sutartį.";
  @override
  String voorproefGeld(String money) =>
      "Pagal jūsų tarifą tai verta ${approx(money)} per metus.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Pagal jūsų tarifą nuo $year m. tai verta ${approx(money)} per metus.";
  @override
  String get voorproefZonderKosten =>
      "Mokate mokestį už atiduotą elektrą? Įveskite jį, ir programėlė jį įskaičiuos.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      '4 dienas iš 5 jūsų moduliai pagamino ne daugiau kaip ${percent(pct)} daugiau ar mažiau, nei tikėtasi. Tai matyti iš $dagen ${_plural(dagen, one: 'įvestos dienos', few: 'įvestų dienų', other: 'įvestų dienų')}.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Ar namie kraunate elektromobilį, ar turite vandens šildytuvą? Jie naudoja daug elektros. Tada programėlė pasakys ir jiems pigiausias valandas.'
      : boiler
      ? 'Ar namie kraunate elektromobilį, ar turite vandens šildytuvą? Jie naudoja daug elektros. Tada programėlė juos irgi suplanuoja pagal jūsų saulę.'
      : 'Ar namie kraunate elektromobilį? Tada programėlė pasakys ir tai, kada įkrauti pigiausia.';
  @override
  String get grootTijdschakelaar =>
      'Laiką nustatote vieną kartą. Jis tinka artimiausioms savaitėms.';
  @override
  String kanAltijdBij(String group) =>
      'Visada galite pakeisti: $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Automobilis: įkrauti galite nuo $from iki $to, $amps\u00A0A srove.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Ruošiamas jūsų dienos planas…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Patraukite ekraną žemyn, kad bandytumėte dar kartą.";
  @override
  String get verouderdOnlineVervolg =>
      "Nieko daryti nereikia: nauja prognozė atkeliaus pati. Iki tol planas mažiau tikslus.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Jūsų nustatymų nepavyksta perskaityti";
  @override
  String get instellingenOnleesbaarTekst =>
      "Programėlė dabar negali perskaityti jūsų nustatymų. Bandykite dar kartą. Nepavyksta? Tada nustatykite programėlę iš naujo. Taip pat galite atsiųsti mums ataskaitą.";
  @override
  String get opnieuwInstellen =>
      "Nustatyti iš naujo";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Korsika dar neįtraukta. Ten į tinklą atiduodamai elektrai galioja kitos taisyklės nei žemyninėje Prancūzijoje.';
  @override
  String get tariefBandUitleg =>
      'Jūsų sutaupymą programėlė skaičiuoja pagal jūsų pigių valandų kainą aukščiau, o ne pagal šią kainą.';
  @override
  String get tariefBandLeeg =>
      'Aukščiau įrašykite savo pigių ir brangių valandų kainą.';
  @override
  String get tariefUurUitleg =>
      'Kiek vidutiniškai mokate už kWh su mokesčiais ir PVM. Taigi ne tik tai, kas pridedama prie biržos kainos.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Iki $jaar m. imtinai dar turėjote grynąją apskaitą. Tai, ką tada darėte, skaičiuojama tik mokesčiui už atidavimą."
      : "Iki $jaar m. imtinai dar turėjote grynąją apskaitą. Tai, ką tada darėte, pinigais neskaičiuojama.";
  @override
  String get koopPuntAuto => "Automobilio įkrovimas pigiomis valandomis";
  @override
  String get koopPuntKlein => "Kada jūsų saulės elektros pakanka įkrovimui ir mažiems prietaisams";
  @override
  String get proefNietGestartKort => "Nemokamas bandomasis laikotarpis dar neprasidėjo";
  @override
  String get proefWachtGoedkeuring =>
      "Nemokamas bandomasis laikotarpis dar laukia patvirtinimo. Ar tai vaiko paskyra? Tada vienas iš tėvų pirmiausia turi jį patvirtinti savo įrenginyje. Už jį nieko nemokate.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Biržos kaina ${isToday ? "šiandien" : "rytoj"} nuo $van iki $tot bus neigiama. Vis dėlto kitas laikas pigesnis, nes šiomis valandomis tinklo mokesčiai didesni.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Biržos kaina dabar neigiama, iki $tot. Vis dėlto kitas laikas pigesnis, nes šiomis valandomis tinklo mokesčiai didesni.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "Vokietijoje biržos kaina ${isToday ? "šiandien" : "rytoj"} $uren bus neigiama.";
  @override
  String get deMeestalNl => "Nyderlanduose tada dažniausiai irgi taip būna.";
  @override
  String get deMeestalBe => "Belgijoje tada dažniausiai irgi taip būna.";
  @override
  String get deAdviesDynamisch =>
      "Turint dinaminę sutartį, tada geriau neatiduoti elektros į tinklą. Jei reikia, išjunkite inverterį jo programėlėje. Didelius prietaisus junkite tomis valandomis.";
  @override
  String get deAdviesVast =>
      "Turint fiksuotą kainą ar grynąją apskaitą, jums nieko daryti nereikia. Tiesiog naudokite savo saulės elektrą.";
  @override
  String deGoedkoopst(String uren) =>
      "Pagal Vokietijos kainą trys pigiausios valandos yra $uren. Dažniausiai jos pigiausios ir jums.";
  @override
  String get deBron =>
      "Pagal Vokietijos biržos kainą, ne jūsų kainą. Šaltinis: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Šaltinis: Vokietijos biržos kaina, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "Austrijoje biržos kaina tada irgi gali būti neigiama.";
  @override
  String get deKanOokCh =>
      "Šveicarijoje biržos kaina tada irgi gali būti neigiama.";
  @override
  String get deKanOokCz =>
      "Čekijoje biržos kaina tada irgi gali būti neigiama.";
  @override
  String get de51Nieuw =>
      "Naujesnės sistemos tomis valandomis gali negauti užmokesčio už į tinklą atiduotą elektrą. Tada naudokite arba kaupkite savo saulės elektrą.";
  @override
  String get de51Mogelijk =>
      "Ar jūsų sistema pradėjo veikti 2025 m. vasario 25 d. ar vėliau? Tada tomis valandomis galite negauti užmokesčio už į tinklą atiduotą elektrą. Naudokite arba kaupkite savo saulės elektrą.";
  @override
  String get deNieuwVraag =>
      "Sistema pradėjo veikti 2025 m. vasario 25 d. ar vėliau";
  @override
  String get deNieuwUitleg =>
      "Tada valandomis, kai biržos kaina neigiama, galite negauti užmokesčio už į tinklą atiduotą elektrą.";
  @override
  String de60Voorstel(String watt) =>
      "Siūlymas: 60\u00A0% galios, $watt. Naujos sistemos be išmaniojo skaitiklio dažnai negali atiduoti daugiau. Pakeiskite, jei jūsų atveju kitaip.";
  @override
  String get deVanaf2027Vraag =>
      "Sistema pradėjo veikti 2027 m. sausio 1 d. ar vėliau";
  @override
  String get deVanaf2027Uitleg =>
      "Tada dažnai galima atiduoti į tinklą tik iki 50\u00A0% galios, o ne 60\u00A0%.";
  @override
  String de50Voorstel(String watt) =>
      "Siūlymas: 50\u00A0% galios, $watt. Nuo 2027 m. pradėjusios veikti sistemos dažnai negali atiduoti daugiau, kol neįrengtas išmanusis skaitiklis su valdymo įtaisu. Pakeiskite, jei jūsų atveju kitaip.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Siūlymas: 50\u00A0% galios, $watt. Nuo 2027 m. pradėjusios veikti 20\u00A0kWp ir didesnės sistemos dažnai negali atiduoti daugiau net su išmaniuoju skaitikliu. Pakeiskite, jei jūsų atveju kitaip.";
  @override
  String get netUrenTitel =>
      "Pigios tinklo valandos (§ 14a, 3 modulis)";
  @override
  String get netUrenUitleg =>
      "Ar iš savo tinklo operatoriaus turite laike kintantį tinklo mokestį šilumos siurbliui, įkrovikliui ar namų baterijai? Pasirinkite savo tinklo operatorių. Jei jo sąraše nėra, įveskite pigias valandas iš jo kainyno.";
  @override
  String get netUrenOpRekening =>
      'Elektros sąskaitoje ieškokite žodžio „Netzbetreiber“. Tai gali būti kita įmonė nei jūsų tiekėjas.';
  @override
  String get netUrenZoek =>
      'Ieškoti pagal pavadinimą arba vietą';
  @override
  String get netUrenOmgeving =>
      'Jūsų apylinkėse';
  @override
  String get netUrenAlle =>
      'Visi tinklo operatoriai';
  @override
  String netUrenVanafDag(String datum) =>
      "Nuo $datum tinklo mokestis priklauso nuo paros laiko. Tada programėlė planuoja pigesnėmis valandomis.";
  @override
  String get netUrenZelf =>
      'Šios įmonės valandų programėlėje nėra. Įveskite jas iš kainyno.';
  @override
  String get netUrenToevoegen =>
      "Pridėti valandas";
  @override
  String get netUrenGeen =>
      "Neįvesta";
  @override
  String get deAdviesEigenApp =>
      "Pažiūrėkite savo kainų programėlėje; jei kaina ten neigiama, geriau neatiduokite elektros į tinklą.";
  @override
  String get gbMeterOpGmt => 'Mano skaitiklis visus metus lieka GMT laiku';
  @override
  String get gbWintertijdUren =>
      "Kai kurie skaitikliai visus metus lieka žiemos laiku (GMT). Tada vasarą jūsų pigios valandos pagal laikrodį prasideda valanda vėliau. Pasitikrinkite sąskaitoje arba paklauskite tiekėjo.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Jūsų baterija kraunasi lėčiau, nei duoda saulė. Jau nuo maždaug $tijd dalis jūsų saulės eina į tinklą: geras metas jūsų prietaisams.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Karštas vanduo: šiomis savaitėmis per mažai saulės. Tegul šilumos siurblys laikosi savo programos.";
  @override
  String get warmtepompBoilerVoet =>
      "Ar jūsų šilumos siurblys turi programą, kuri kartais vandenį įkaitina labiau (nuo legionelių – bakterijų)? Palikite ją įjungtą.";
  @override
  String get boilerBalkonDal =>
      "Vandens šildytuvas: jūsų balkono saulės modulis per mažas vandens šildytuvui. Tegul šildo pigiomis valandomis.";
  @override
  String get boilerBalkonEenPrijs =>
      "Vandens šildytuvas: jūsų balkono saulės modulis per mažas vandens šildytuvui. Laikas jūsų sąskaitai neturi įtakos.";
  @override
  String get boilerBalkonNacht =>
      "Vandens šildytuvas: jūsų balkono saulės modulis per mažas vandens šildytuvui. Tegul šildo naktį.";
  @override
  String get uurEenheid => 'val.';
  @override
  String get ogMeldingSchatting =>
      "Tai tik įvertis: programėlė nežino, kiek įkrautas jūsų akumuliatorius. Pažiūrėkite, kiek jis įkrautas, ir įveskite tai programėlėje ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Šiandien lieka: ${approxKwh(kwh)} dideliems prietaisams.'
      : 'Rytoj lieka: ${approxKwh(kwh)} dideliems prietaisams.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Jei negalite laukti: stebėkite akumuliatorių.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Rytoj laikas nesvarbus';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Jūsų baterija rytoj beveik negaus saulės.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Ar sutartyje parašyta „dinaminė“, ar tiekėjo programėlė rodo kainą kiekvienai valandai ar 15 minučių? Tada rinkitės „$contractUur“.";
  @override
  String get contractUurWel =>
      "Programėlė kasdien atsisiunčia jūsų kainų zonos valandines kainas ir pasako, kada jūsų prietaisai veikia pigiausiai.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Jūsų telefono laikrodis rodo netikslų laiką. Telefono nustatymuose pasirinkite automatinį laiką, tada programėlės laikai bus teisingi.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Vakarinis pranešimas per pastarąsias dienas neatėjo $n ${_plural(n, one: 'kartą', few: 'kartus', other: 'kartų')}. Dažnai telefonas sustabdo programėlę, kad taupytų akumuliatorių.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Veikia, kai pranešimai įjungti ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (prietaiso laikrodis dar nepersuktas? Tada $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Paaiškinimas: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Šis skaičius skirtas jūsų ankstesnei vietai ir čia neskaičiuojamas. Kai žinosite, kiek jūsų moduliai čia pagamino per metus, įveskite tai.";
  @override
  String get wegVervangVraag =>
      "Šią kelionę jau esate suplanavę. Ar norite ją pakeisti nauja?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Šiuo metu nepavyko sudaryti jūsų plano. Tai ne interneto ryšio problema. Bandykite dar kartą.";
  @override
  String get autoNietMorgen =>
      "Automobilis: rytoj bus per mažai saulės įkrauti. Kraukite, kai jums patogu.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Jūsų baterija: rytoj vakare ${approxKwh(kwh)}${ochtend ? ', užteks iki ryto' : tot == null ? '' : ', užteks iki ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: rytoj vakare iš baterijos, nuo $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Rytoj visą dieną galioja jūsų mažesnis tarifas. Laikas nesvarbus.';
  @override
  String get frSeizoenUren =>
      'Prancūzijoje jūsų pigios valandos vasarą ir žiemą gali skirtis. Pasitikrinkite jas sąskaitoje, kai keičiasi sezonas (balandžio 1 d. ir lapkričio 1 d.).';
  @override
  String get landVraagPerioden =>
      'Ar jūsų sąskaitoje nurodyta skirtinga kWh kaina P1, P2 ir P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'šiandien $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Dviejų laiko zonų tarifas";
  @override
  String get tariefTijdvakken => "Tarifas pagal paros laiką";
  @override
  String get tariefNachtLaag => "Ypač pigus naktinis tarifas";
  @override
  String get tariefMiddag => "Pigios vidurdienio valandos";
  @override
  String get tariefNetUren => "Tinklo tarifas pagal paros laiką";
  @override
  String get salderenNaam => "grynoji apskaita";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Panaudoti kodą';
  @override
  String get huisTeGroot =>
      'Per daug duomenų bendrinti. Jūsų namiškiai kol kas nemato naujų šio telefono paleidimų. Bandykite vėliau.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "Lygis, kurį nurodėte ($tijd): apie $kwh\u00A0kWh. Nuo tada programėlė skaičiuoja pagal jį.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "$tijd jūsų sujungta baterija rodė apie $kwh\u00A0kWh. Nuo tada programėlė skaičiuoja pagal tai.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Geriausias metas jūsų prietaisams: savo saulės energija arba pigiomis valandomis."
          : zon
              ? "Geriausias metas jūsų prietaisams: savo saulės energija."
              : "Geriausias metas jūsų prietaisams: pigiomis valandomis.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag skalbimas gali gauti ${approxKwh(kwhDag)} savos saulės, ${isToday ? 'šiandien' : 'rytoj'} ${approxKwh(kwhNu)}. ${isToday ? 'Šiandien' : 'Rytoj'} nėra gero saulėto momento jūsų prietaisams, tą dieną tikriausiai bus.";
  @override
  String get regelNaVensterZon =>
      "Jis nebetelpa į saulėčiausią dienos dalį. Po jos saulė dar padengia didelę ciklo dalį; kiek, parašyta aukščiau.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Kada įjungti?";
  @override
  String get inAgendaBestand =>
      "Bendrinti kaip kalendoriaus failą";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Šis palyginimas šiek tiek palankesnis jūsų sutarčiai: programėlė šiuos ciklus suplanavo būtent pigiomis tos sutarties valandomis.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Laikas nurodytas pagal namų laikrodį.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Sąlygos arba privatumo politika pasikeitė. Jos yra čia: $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Bendrinti pigias valandas (pvz., spausdinti)";
  @override
  String get koelkastTitel =>
      "Pigios valandos artimiausioms 7 dienoms";
  @override
  String get koelkastVoet =>
      "Fiksuotos jūsų elektros sutarties valandos. Per SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Šiandienos valandinių kainų nėra. Patikrinkite internetą ir bandykite dar kartą.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Pirmiausia pasirinkite šalį.";
  @override
  String get adStekkerTelt =>
      "Į lizdą jungiami moduliai irgi tinka.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Vietovė reikalinga orams. Jokio adreso, jokio GPS: pakanka netoliese esančios vietovės.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Įjungiate prietaisą? Palieskite „$timer“ arba „$aan“ – tada jis bus įskaičiuotas čia.';
  @override
  String get dagenWeerLanger =>
      'Dienos jau vėl ilgėja.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Šis skaičius skirtas ankstesniems jūsų moduliams ir dabar neskaičiuojamas. Kai žinosite, kiek dabartiniai moduliai pagamina per metus, įveskite tai.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Ir ankstesni ciklai skaičiuojami pagal jūsų dabartines kainas. Pasikeitus kainoms, pasikeis ir ši suma.";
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
      'Prietaisus atidėkite iki ${isTomorrow ? 'rytojaus' : _weekdagIki(weekday)}: '
      'tada daugiau saulės, apie $venster '
      '(${onzeker ? 'dar neaišku' : 'įvertis'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Greičiausiai ${isToday ? 'artimiausiomis dienomis' : 'po rytojaus'} '
      'aiškiai saulėčiau nebus. Jei negalite laukti, '
      '${isToday ? 'šiandien' : 'rytoj'} apie $venster – geriausia proga '
      '(iš dalies jūsų saulės energija).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Palaukite iki ${_weekdagIki(weekday)}${onzeker ? ' (dar neaišku)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Geriausia diena jūsų prietaisams: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Išsaugoti nepavyko. Ar telefono atmintis pilna? Atlaisvinkite vietos ir bandykite dar kartą.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'nuo $van iki $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Ačiū. Prognozė lieka tokia pati.";
  @override
  String get terugbetaaldBewaard => "Jūsų nustatymai ir žurnalas lieka.";
  @override
  String allesWissenBewaar(String knop) =>
      "To nebus galima atšaukti. Norite išsaugoti savo duomenis? Tada pirmiausia bakstelėkite „$knop“.";
  @override
  String allesWissenHuizen(String namen) =>
      "Taip pat bus ištrinti kiti jūsų namai: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Šis telefonas taip pat atsijungs nuo jūsų namiškių. Kiti namiškiai pasilieka savo duomenis.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Norite ir toliau gauti pranešimus? Palieskite čia arba atidarykite programėlę. Kitaip pranešimai sustos savaime.";
  @override
  String get laatsteVoorStilLente =>
      "Po to gausite ne daugiau kaip vieną pranešimą, kai pavasarį sugrįš saulė.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Baterijos įkrautos ${percent(a)} ir ${percent(b)}.";
  @override
  String get kanaalLopend =>
      "Veikiantys prietaisai";
  @override
  String get kanaalLopendUitleg =>
      "Kada prietaisas baigs, kol jis veikia";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam baigs apie $tijd";
  @override
  String get snelWanneerKort =>
      "Kada?";
  @override
  String get snelWanneerLang =>
      "Skalbimo mašina: kada?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Nustatymai → Akumuliatorius → Programų paleidimas → SunMoment → išjunkite „Tvarkyti automatiškai“ ir įjunkite visus jungiklius.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Nustatymai → Programos → SunMoment → Programos akumuliatoriaus energijos vartojimas → pasirinkite „Neapribota“.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Nustatymai → Akumuliatorius → Energijos taupymo nustatymai → Programų akumuliatoriaus valdymas → SunMoment → įjunkite „Leisti veiklą fone“.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Palaikykite nuspaudę SunMoment piktogramą → Programos informacija → Akumuliatorius → Akumuliatoriaus optimizavimas → pasirinkite „Neoptimizuota“.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Ką galite padaryti";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Palyginkite savo kainą su pasiūlymu, kuriame yra pigesnės valandos. Su jūsų pačių skaičiais.";
  @override
  String get eenPrijsTipsUitleg =>
      "Kaip suvartoti mažiau elektros. Su šaltiniu.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Tik bandymas: jūsų nustatymai nesikeis.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Programėlė negali perskaityti šio failo. Pasirinkite failą, kurį sukūrė SunMoment (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Sekmadienis: geriausia savaitės skalbimo diena";
  @override
  String get weekKeuzeUitleg =>
      "Vienas pranešimas sekmadienio vakarą, tik kai viena diena aiškiai saulėtesnė.";
  @override
  String get kanaalOverzicht =>
      "Apžvalgos";
  @override
  String get kanaalOverzichtUitleg =>
      "Sekmadienio vakarą – geriausia savaitės skalbimo diena. 1-ąją mėnesio dieną – jūsų praėjęs mėnuo su savo saulės energija.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Vakar: tikėtasi $verwacht, iš tikrųjų $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Vakar programėlė tikėjosi $verwacht. Kiek iš tikrųjų pagamino jūsų moduliai, ji nežino.";
  @override
  String get recordSindsBegin =>
      "Pagal prognozę saulėčiausia diena nuo tada, kai naudojatės programėle.";
  @override
  String recordSinds(String datum) =>
      "Pagal prognozę saulėčiausia diena nuo ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Pranešimas, kai kaina žema";
  @override
  String get prijsMeldingUitleg =>
      "Ne dažniau kaip kartą per dieną ir tik dieną.";
  @override
  String get prijsMeldingNegatief =>
      "Biržos kaina žemiau 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Jūsų kaina žemiau $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Įveskite savo kainą už kWh, tada galėsite pasirinkti ir savo ribą.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Biržos kaina žemiau 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Kiek tada mokėsite, priklauso nuo jūsų sutarties.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Žema kaina: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Jūsų kaina tada žemesnė nei $grens už kWh, su jūsų mokesčiais ir antkainiu.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Jūsų telefonas šiuo metu negalėjo išsaugoti skaitiklio prieigos rakto. Bandykite dar kartą po akimirkos.";
  @override
  String get nietBewaard =>
      "Jūsų telefonas šiuo metu negalėjo to išsaugoti. Bandykite dar kartą po akimirkos.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Jūsų baterija šiandien beveik negaus saulės.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Pavyko: moduliai dabar duoda $kw\u00A0kW.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Patikra: ar programėlės taisyklės vis dar teisingos? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Patikra: kurie prijungiami prekės ženklai laikinai išjungti? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Taisyklės ten, kur gyvenate";
  @override
  String get regelsUitleg =>
      "Šios taisyklės galioja jūsų vietai. Prie kiekvienos matote šaltinį ir kada ją patikrinome.";
  @override
  String get regelsGeen =>
      "Programėlė neturi savų taisyklių jūsų vietai. Ji skaičiuoja pagal tai, ką įvedate patys.";
  @override
  String get regelsVerouderd =>
      "Kai kurios jūsų vietos taisyklės seniai nepatikrintos. Jos vėl atsiras atnaujinus programėlę.";
  @override
  String get regelBesparing =>
      "Kiek sutaupo kWh savos saulės";
  @override
  String get regelRegeling =>
      "Tvarka atiduodant į tinklą";
  @override
  String get regelOudeRegeling =>
      "Senoji tvarka atiduodant į tinklą";
  @override
  String get regelPiek =>
      "Tinklo mokestis už didžiausią vartojimą";
  @override
  String get regelSpitsuren =>
      "Piko valandos tinkle";
  @override
  String get regelStekker =>
      "Balkoniniai moduliai";
  @override
  String get regelFeestdagen =>
      "Šventės su pigesniu tarifu";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Šių metų sąrašas dar nepaskelbtas. Iki tol programėlė šventę laiko įprasta darbo diena.";
  @override
  String regelTarief(String naam) =>
      "Tarifas $naam";
  @override
  String regelNagekeken(String datum) =>
      "Patikrinta $datum";
  @override
  String get regelStatusGeldt =>
      'Galioja dabar';
  @override
  String get regelStatusBesloten =>
      'Nuspręsta, dar negalioja';
  @override
  String regelVanaf(String datum) =>
      "Galioja nuo $datum";
  @override
  String get regelKloptNiet =>
      "Neteisinga?";
  @override
  String regelFeedback(String id) =>
      "Taisyklė $id netiksli.\nKas yra kitaip?\nŽinote oficialų šaltinį? Įdėkite nuorodą čia:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Išmatuota jūsų skaitiklio siūlomomis valandomis: $kwh iš jūsų saulės.";
  @override
  String get gemetenAlleenOpen =>
      "Matuota tik tada, kai buvo atidarytas langas „Šiandien“. Aukščiau esantis įvertis skaičiuoja visas valandas.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Jau savaitę mažai saulės. Kai ateis saulėta diena, pamatysite ją čia.";
  @override
  String stekkerMinderDan(int watts) =>
      "Čia jūsų rinkinys iš viso turi tiekti mažiau nei $watts\u00A0W.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Jūsų telefonas šiuo metu negalėjo perskaityti skaitiklio prieigos rakto. Bandykite dar kartą po akimirkos: ryšys lieka.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Čia modulių negalima jungti kištuku į elektros lizdą. Juos nuolat prijungti gali tik atestuotas elektrikas.";
  @override
  String get stekkerRegelsOnbekend =>
      "Nežinome balkoninių saulės modulių taisyklių jūsų šalyje. Kiek vatų leidžiama ir ar galite patys įjungti rinkinį į lizdą, skiriasi pagal šalį. Prieš jungdami pasitikrinkite vietos taisykles.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Ar jūsų Shelly turi slaptažodį? Tada programėlė kol kas negali jo nuskaityti. Palikite slaptažodį įjungtą.";
  @override
  String get koppelStapHuawei =>
      "Paprašykite montuotojo įjungti Modbus TCP jūsų Huawei raktelyje arba inverteryje. Programėlė tik skaito.";
  @override
  String get koppelStapSungrow =>
      "Paprašykite montuotojo įjungti Modbus TCP jūsų Sungrow WiNet-S arba naudokite inverterio LAN prievadą. Čia įveskite IP adresą.";
  @override
  String get koppelStapOpenDtu =>
      "OpenDTU saugos nustatymuose palikite įjungtą skaitymą be slaptažodžio.";
  @override
  String get koppelStapApsystems =>
      "Programėlėje AP EasyPower įjunkite vietinį režimą. Programėlė skaito per 8050 prievadą.";
  @override
  String get koppelStapMarstek =>
      "Marstek programėlėje įjunkite Open API. Jei nepavyksta, paklauskite Marstek pagalbos. Čia įveskite baterijos IP adresą.";
  @override
  String get koppelStapHomey =>
      "Homey programėlėje, Energy Dongle nustatymuose, įjunkite vietinę API. Ten matysite ir IP adresą. Programėlė skaito tik nešifruotą skaitiklį, kaip Nyderlanduose ir Belgijoje.";
  @override
  String get koppelStapSparky =>
      "Vietinė API įjungta nuo programinės įrangos 95 (Flint: 105). Patikrinti galite Chargee programėlėje: Profile → My House → Local API. Programėlė skaito tik nešifruotą skaitiklį, kaip Nyderlanduose ir Belgijoje.";
  @override
  String get koppelStapSmartGateways =>
      "Prijunkite šliuzą prie savo wifi, kaip nurodyta Smart Gateways instrukcijoje. Įveskite čia šliuzo IP adresą; jį rasite savo maršrutizatoriuje. Programėlė skaito 82 prievadą.";
  @override
  String get koppelStapEcoTracker =>
      "Įveskite čia savo EcoTracker IP adresą; jį rasite savo maršrutizatoriuje. Nėra ryšio? Patikrinkite everHome programėlėje, ar įjungta Lokaler HTTP-Server.";
  @override
  String get aqKoppelStapAdres =>
      "Įveskite čia šio įrenginio IP adresą; jį rasite savo maršrutizatoriuje. Programėlė tik skaito.";
  @override
  String get aqKoppelStapGoEController =>
      "go-e programėlėje įjunkite savo Controller vietinę HTTP API v2. Čia įveskite Controller IP adresą. Programėlė skaito tik tinklą ir saulės modulius.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Įveskite savo SmartEVSE IP adresą. Programėlė skaito skaitiklį, kuris meniu vadinasi EV METER; jei jis nustatytas į Disabled, galios nuskaityti negalima.";
  @override
  String aqKoppelMenu(String pad) =>
      "Gamintojo meniu: $pad. Kita kalba pavadinimas gali skirtis.";
  @override
  String get koppelStapEvcc =>
      "Įveskite čia įrenginio, kuriame veikia evcc, IP adresą; jį rasite savo maršrutizatoriuje. Programėlė iš evcc skaito jūsų namų bateriją, jūsų modulius ir tai, ką dabar krauna jūsų įkroviklis, prievadas 7070. Ji nieko nevaldo. Jei evcc turi tinklo skaitiklį, programėlė skaito ir tai, ką jis matuoja.";
  @override
  String get koppelStapIammeter =>
      "Prijunkite savo IAMMETER prie savo wifi. Įveskite čia jo IP adresą; jį rasite savo maršrutizatoriuje. Programėlė skaito tik galią, be IAMMETER debesies.";
  @override
  String get koppelStapIotawatt =>
      "IoTaWatt programoje pavadinkite tinklo jungties seriją Grid, o modulių seriją Solar. Prie Grid įjunkite „Allow negative values“, kad programėlė matytų, kada atiduodate energiją į tinklą. Ar jūsų IoTaWatt turi slaptažodį? Tada programėlė kol kas negali jo nuskaityti. Slaptažodį palikite.";
  @override
  String get koppelStapEchonet =>
      "Įveskite čia savo HEMS valdiklio, namų baterijos arba inverterio IP adresą; jį rasite savo maršrutizatoriuje. Programėlė per ECHONET Lite klausia, ką dabar daro jūsų moduliai, namų baterija ir skaitiklis. Ji nieko nevaldo.";
  @override
  String get koppelStapAmsReader =>
      "Suteikite savo AMS reader pastovų adresą savo maršrutizatoriuje ir įveskite čia tą IP adresą. Programėlė galią skaito tiesiai iš skaitytuvo, be debesies. Skaitytuvo slaptažodis gali likti įjungtas.";
  @override
  String get koppelShellyKanalen =>
      "Sudėti visus kanalus";
  @override
  String get koppelShellyKanalenHulp =>
      "Jūsų „Shelly“ turi kelis kanalus. Ar jie kartu matuoja visą namą? Įjunkite. Ar kuris nors kanalas matuoja tik modulius arba vieną prietaisą? Palikite išjungtą.";
  @override
  String get koppelTekenOm =>
      "Sukeisti pliusą ir minusą";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Pirkinys priklauso jūsų Apple paskyrai. Namiškis su savo paskyra programėlę įsigyja atskirai.";
  @override
  String get koopAccountGoogle =>
      "Pirkinys priklauso jūsų Google paskyrai. Namiškis su savo paskyra programėlę įsigyja atskirai.";
  @override
  String get geldTerugIos =>
      "Nepatiko? Galite paprašyti „Apple“ grąžinti pinigus: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Bandomasis laikotarpis dar neprasidėjo · atidarykite SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Prijungti skaitiklį ar inverterį (bandymas)';
  @override
  String get koppelProefUitleg =>
      'Nauja: programėlė tik skaito, jūsų pačių wifi tinkle. Bandymo ataskaita mums padeda.';
  @override
  String get koppelStuurVerslag =>
      'Siųsti bandymo ataskaitą';
  @override
  String get koppelVerslagVraag =>
      'Pavyko. Norite mums padėti? Išsiųskite trumpą bandymo ataskaitą. Joje nėra adreso ar serijos numerio.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (apytiksliai)';
  @override
  String get heleDagUren => 'visą dieną';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Jūsų elektra pigesnė tam tikromis valandomis. Be programėlės prietaisas dažnai ir taip veikia tomis pigiomis valandomis. Todėl čia sumos nėra. Skiltyje $instellingen → $stroomEnPrijs įveskite savo valandų kainas už kWh; tada programėlė apskaičiuos sumą.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Moduliai po sniegu";
  @override
  String get sneeuwUitleg =>
      "Šiandien programėlė nesiremia saule. Programėlė šios dienos nenaudoja, kai mokosi, kiek pagamina jūsų moduliai.";
  @override
  String get sneeuwGezet =>
      "Moduliai po sniegu: šiandien programėlė nesiremia saule.";
  @override
  String get buurDelen => "Papasakokite kaimynui su moduliais";
  @override
  String get buurTekst =>
      "SunMoment pasako, kada geriausia skalbimo mašiną ir indaplovę įjungti savo saulės elektra.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Dabar $kw\u00A0kW perteklius.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Praėjusią savaitę: ${_plural(n, one: '$n kartą', few: '$n kartus', other: '$n kartų')} iš savo saulės.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Skaitiklis";
  @override
  String get koppelGroepOmvormer =>
      "Inverteris";
  @override
  String get koppelGroepBatterij =>
      "Baterija";
  @override
  String get koppelBatterijViaOmvormer =>
      "Ar jūsų baterija prijungta prie inverterio (pavyzdžiui, BYD)? Tada prijunkite inverterį. Jis rodo ir bateriją.";
  @override
  String get koppelIpNakijken =>
      "Taip pat patikrinkite, ar IP adresas teisingas. Jį rasite maršrutizatoriuje arba įrenginio programėlėje.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Neatsako, nors kitas jūsų įrenginys atsako. Ar jis įjungtas, o gal maršrutizatorius jam davė kitą IP adresą?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Dėmesio: pagal paties įrenginio laikrodį šis matavimas atliktas $tijd. Ar įrenginys dar gauna duomenis ir ar jo laikrodis rodo teisingai?";
  @override
  String get koppelPoortDicht =>
      "Įrenginys yra, bet neįleidžia programėlės. Ryšys tikriausiai dar išjungtas.";
  @override
  String get koppelNacht =>
      "Dabar tamsu. Kai kurie inverteriai tada miega ir neatsako. Pabandykite dieną.";
  @override
  String get koppelStapHomeWizardV2 =>
      "P1 skaitikliui su nauja API (v2). Bakstelėkite „Tikrinti“. Tada paspauskite P1 skaitiklio mygtuką, kai programėlė paprašys.";
  @override
  String get koppelDrukKnop =>
      "Dabar trumpai paspauskite P1 skaitiklio mygtuką. Programėlė laukia.";
  @override
  String get koppelKnopTeLaat =>
      "Mygtukas nebuvo paspaustas. Dar kartą bakstelėkite „Tikrinti“.";
  @override
  String get koppelCertFout =>
      "Šis įrenginys negali įrodyti, kad yra tikras HomeWizard skaitiklis. Programėlė su juo nebendrauja.";
  @override
  String get koppelSleutelWeg =>
      "Programėlė nebegali skaityti jūsų skaitiklio. Bakstelėkite „Tikrinti“ ir vėl paspauskite mygtuką.";
  @override
  String get koppelStapKostal =>
      "Paprašykite montuotojo įjungti Modbus/SunSpec (TCP) jūsų KOSTAL inverteryje. Čia įveskite IP adresą.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Daugiau apie pirkimą";
  @override
  String get liveMinderZon =>
      "Jūsų moduliai dabar gamina mažiau, nei tikėtasi.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Jūsų inverteris praneša apie gedimą. Pažiūrėkite jo programėlėje arba skambinkite montuotojui.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Ką duotų namų baterija?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Su $size\u00A0kWh baterija: apie ${oneOrRange(low, high)}\u00A0kWh per dieną iš baterijos jūsų namams per artimiausias $n d.";
  @override
  String get batterijCheckGeen =>
      "Artimiausiomis dienomis liks per mažai saulės baterijai įkrauti.";
  @override
  String get batterijCheckUitleg =>
      "Įvertis pagal orų prognozę ir suvartojimą, su kuriuo skaičiuoja programėlė (90\u00a0% naudojama, 89\u00a0% naudingumas). Tai ne patarimas pirkti ir nieko apie atsipirkimą.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Pagal kilometrus";
  @override
  String get autoKmVeld =>
      "Kilometrai tarp dviejų įkrovimų";
  @override
  String get autoVerbruikVeld =>
      "Jūsų automobilio sąnaudos (kWh 100\u00A0km, rodoma automobilio ekrane)";
  @override
  String get autoTweeAutos =>
      "Du automobiliai prie vieno įkroviklio? Sudėkite, kiek jie įkrauna.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Taip atrodo diena (pavyzdys)";
  @override
  String get voorbeeldLabel =>
      "Pavyzdys, ne jūsų namai";
  @override
  String voorbeeldDag(String from, String to) =>
      "Saulėta diena. Geriausias laikas jūsų prietaisams – nuo $from iki $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: įjunkite $at";
  @override
  String get voorbeeldUitleg =>
      "Taip atrodo langas „Šiandien“. Nustačius programėlė skaičiuoja pagal jūsų vietą, modulius ir prietaisus. Sumas matysite tik su savo duomenimis.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Išmanusis kištukas (Shelly)";
  @override
  String get stekkerUitleg =>
      "Įjunkite prietaisą Shelly kištuku savo wifi tinkle. Tik kai paspaudžiate mygtuką, niekada savaime. Ne džiovyklei. Leiskite prietaisui veikti tik tada, kai tai saugu. Veikia tik su prietaisu, kuris po elektros dingimo pats tęsia jau pasirinktą programą. Pirmiausia tai išbandykite.";
  @override
  String stekkerAdres(String name) =>
      "Kištuko adresas: $name";
  @override
  String get stekkerKnop =>
      "Įjungti kištuku";
  @override
  String get stekkerFout =>
      "Kištukas neatsakė. Įjunkite prietaisą patys.";
  @override
  String get stekkerWachtwoord =>
      "Kištuko slaptažodis (tik jei jį nustatėte)";
  @override
  String get stekkerFoutWachtwoord =>
      "Kištukas prašo slaptažodžio arba slaptažodis neteisingas. Įjunkite prietaisą patys.";
  @override
  String get stekkerFoutGeweigerd =>
      "Kištukas atsisako įsijungti: jis apsisaugojo (per didelė galia, perkaitimas arba įtampos gedimas). Prietaisas neįjungtas.";
  @override
  String stekkerTimer(int minutes) =>
      "Kištukas įjungtas, bet kištuko laikmatis jį pats išjungs po $minutes min. Jei jūsų programa trunka ilgiau, išjunkite tą laikmatį Shelly programėlėje.";
  @override
  String get stekkerFoutHttps =>
      "Šis kištukas bendrauja tik saugiai (HTTPS, kaip nauji Shelly). Programėlė to dar negali iPhone ir iPad įrenginiuose. Įjunkite prietaisą patys.";
  @override
  String get stekkerFoutAnder =>
      "Šiuo adresu atsako kitas įrenginys nei anksčiau. Niekas nebuvo įjungta. Jei tai jūsų naujas kištukas, įveskite adresą iš naujo.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Kitas SunSpec inverteris";
  @override
  String get koppelStapSma =>
      "Paprašykite montuotojo įjungti Modbus jūsų SMA inverteryje. Tada programėlė skaito be slaptažodžio. Čia įveskite IP adresą.";
  @override
  String get koppelStapSolarEdge =>
      "Paprašykite montuotojo įjungti Modbus TCP jūsų SolarEdge inverteryje; tai veikia tik per tinklo kabelį. Vienu metu gali prisijungti tik vienas įrenginys. Programėlė pati išbando 1502 ir 502 prievadus.";
  @override
  String get koppelStapSunSpec =>
      "Paprašykite montuotojo įjungti Modbus TCP (SunSpec). Pasakykite, kad programėlė tik skaito.";
  @override
  String get koppelStapVictron =>
      "Jūsų Victron GX ekrane: Settings → Integrations → Modbus TCP Server → įjungta. Jei galite, pasirinkite tik skaitymą.";
  @override
  String get koppelStapZendure =>
      "Zendure programėlėje pridėkite HEMS ir vėl uždarykite. Taip įsijungia vietinė API.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Pavyko: baterija dabar įkrauta ${percent(pct)}.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Baterija bus pilna apie $tijd; prietaisus įjunkite po to.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Prijunkite skaitiklį ar inverterį";
  @override
  String get koppelIntro =>
      "Ar jūsų wifi tinkle yra išmanusis skaitiklis ar inverteris? Tada programėlė parodys, kiek iš tikrųjų gaminate dabar. Tik skaitymas, tik namuose.";
  @override
  String get koppelZoeken =>
      "Ieškoma skaitiklių, kurie pasirodo wifi tinkle…";
  @override
  String get koppelZoekOpnieuw =>
      "Ieškoti dar kartą";
  @override
  String get koppelNietsGevonden =>
      "Wifi tinkle nepasirodė joks skaitiklis. Dauguma gamintojų to nedaro: žemiau pasirinkite gamintoją.";
  @override
  String get koppelKiesMerk =>
      "Arba pasirinkite gamintoją";
  @override
  String get koppelIpAdres =>
      "IP adresas";
  @override
  String get koppelIpHulp =>
      "Jį rasite maršrutizatoriaus programėlėje arba mažame įrenginio ekrane. Jis atrodo taip: 192.168.1.23.";
  @override
  String get koppelTest =>
      "Tikrinti";
  @override
  String get koppelBewaar =>
      "Išsaugoti";
  @override
  String get koppelOntkoppel =>
      "Atjungti";
  @override
  String koppelLaatstGezien(String tijd) =>
      "paskutinį kartą matytas $tijd";
  @override
  String get koppelNogNietGezien =>
      "dar nematytas";
  @override
  String koppelGeluktTerug(String kw) =>
      "Pavyko: skaitiklis sako, kad dabar į tinklą atiduodate $kw\u00A0kW.";
  @override
  String get koppelStapHomeAssistant =>
      "Home Assistant savo profilyje → Sauga sukurkite ilgalaikį prieigos žetoną ir įklijuokite jį žemiau. Įveskite savo Home Assistant IP adresą (prievadas 8123). Programėlė skaito tinklą, modulius ir bateriją taip, kaip juos žino jūsų energijos skydelis. Geriausia tam sukurkite atskirą naudotoją be administratoriaus teisių.";
  @override
  String get koppelStapYouless =>
      "Įveskite savo YouLess IP adresą; jį rasite savo maršrutizatoriuje. Programėlė galią skaito tiesiai iš YouLess, be debesies. Ar jis turi slaptažodį? Tada programėlė jo nuskaityti negali, nes ji neprisijungia. Palikite slaptažodį įjungtą.";
  @override
  String get koppelStapEsphome =>
      "Įveskite savo SlimmeLezer ar kito ESPHome P1 skaitytuvo IP adresą. ESPHome žiniatinklio serveris turi būti įjungtas; SlimmeLezer jis įjungtas iš karto. Programėlė skaito tik galią.";
  @override
  String get koppelStapPowerfox =>
      "Įveskite savo poweropti IP adresą, o žemiau – įrenginio ID nuo etiketės. Vietinis ryšys veikia tik su mokama powerfox PRO paslauga ir programine įranga v2.02.07 ar naujesne.";
  @override
  String get koppelStapWattwaechter =>
      "Įveskite savo WattWächter IP adresą. Ar įjungėte API saugą? Tada žemiau įklijuokite skaitymo žetoną iš Einstellungen → API-Sicherheit. Jei jis nerodo galios, pirmiau atrakinkite skaitiklio PIN kodą.";
  @override
  String get koppelStapSmaMeter =>
      "Įveskite savo SMA Energy Meter arba Sunny Home Manager IP adresą. Skaitiklis pats siunčia matavimus į jūsų tinklą; maršrutizatorius turi praleisti multicast.";
  @override
  String get koppelStapFritz =>
      "Įveskite savo FRITZ!Box IP adresą (dažniausiai 192.168.178.1) ir FRITZ!Box naudotoją su Smart Home teise; geriausia tam sukurkite atskirą naudotoją. Programėlė skaito tik tai, ką matuoja jūsų FRITZ!Smart Energy 250.";
  @override
  String get koppelStapTasmota =>
      "Įveskite savo Tasmota įrenginio IP adresą. Išmaniajam kištukui palikite laukelį Reikšmė tuščią. IR skaitytuvui ant skaitiklio įveskite pavadinimą iš savo scenarijaus, pavyzdžiui, SML.Power_curr. Jei yra žiniatinklio slaptažodis, įveskite jį.";
  @override
  String get koppelStapGoodwe =>
      "Įjunkite Modbus TCP SEMS+ programėlėje; inverteris tuo metu turi būti prisijungęs prie interneto. Jei nepavyksta, paprašykite montuotojo. Čia įveskite savo inverterio IP adresą. Programėlė tik skaito.";
  @override
  String get koppelStapAnker =>
      "Anker programėlėje trečiųjų šalių nustatymuose (Three-Party Control) įjunkite Modbus TCP. Čia įveskite savo Solarbank arba Smart Meter IP adresą. Veikia su Solarbank Max, XE ir 4 E5000 Pro, neveikia su Solarbank 1, 2 ar 3.";
  @override
  String get koppelStapPeblar =>
      "Savo Peblar tinklalapyje išplėstiniuose nustatymuose sukurkite vietinės API žetoną ir įklijuokite jį žemiau. Čia įveskite įkroviklio IP adresą. Programinė įranga 1.6 ar naujesnė.";
  @override
  String get koppelStapGoE =>
      "go-e programėlėje įjunkite vietinę HTTP API v2. Čia įveskite savo įkroviklio IP adresą. Programėlė skaito tik tai, ar automobilis kraunasi ir kaip greitai.";
  @override
  String get koppelStapNrgkick =>
      "NRGkick programėlėje įjunkite vietinę API. Čia įveskite IP adresą. Jei API nustatėte naudotojo vardą ir slaptažodį, įveskite juos.";
  @override
  String get koppelStapKebaP30 =>
      "Paprašykite montuotojo įjungti UDP sąsają DIP jungikliu DSW1.3 įkroviklio viduje. Čia įveskite IP adresą. Tuo pačiu metu nenaudokite Modbus.";
  @override
  String get koppelStapKebaP40 =>
      "KEBA eMobility programėlėje įjunkite Modbus TCP. Čia įveskite savo įkroviklio IP adresą. Tuo pačiu metu nenaudokite UDP sąsajos.";
  @override
  String get koppelStapCfos =>
      "Įveskite savo cFos Power Brain IP adresą. Jei tinklalapis turi slaptažodį, įveskite naudotoją ir slaptažodį.";
  @override
  String get koppelStapWarp =>
      "Įveskite savo WARP įkroviklio IP adresą. Programėlė skaito jo įmontuotą skaitiklį; WARP be skaitiklio galios nerodo.";
  @override
  String get koppelStapSessy =>
      "Įveskite savo Sessy IP adresą ir ant raktelio užrašytą naudotojo vardą bei slaptažodį. Programėlė skaito baterijos įkrovą ir galią.";
  @override
  String get koppelStapSessyP1 =>
      "Įveskite savo Sessy P1 raktelio IP adresą ir ant raktelio užrašytą naudotojo vardą bei slaptažodį. Programėlė skaito, ką imate iš tinklo ir atiduodate į jį.";
  @override
  String get koppelStapFenecon =>
      "Įveskite savo FEMS IP adresą. Skaitymo sąsaja pridedama prie FEMS. Ar pakeitėte svečio slaptažodį? Tada žemiau įveskite naująjį.";
  @override
  String get koppelStapIndevolt =>
      "Indevolt programėlėje įjunkite vietinę sąsają (HTTP). Čia įveskite savo baterijos IP adresą.";
  @override
  String get koppelStapEcoflow =>
      "Įjunkite Modbus TCP savo EcoFlow STREAM, kaip aprašo EcoFlow. Čia įveskite savo sistemos pagrindinio įrenginio IP adresą. Programėlė tik skaito.";
  @override
  String get koppelStapBluetti =>
      "Įjunkite Modbus TCP savo BLUETTI tinklalapyje. Čia įveskite IP adresą. Programėlė tik skaito.";
  @override
  String get koppelStapBluettiMeter =>
      "Įjunkite Modbus TCP savo BLUETTI S Meter tinklalapyje. Čia įveskite IP adresą. Programėlė tik skaito.";
  @override
  String get koppelStapHomevolt =>
      "Paprašykite Tibber pagalbos įjungti jūsų Homevolt vietinę sąsają. Tada čia įveskite savo Homevolt IP adresą ir tinklalapio slaptažodį.";
  @override
  String get koppelWaaromInstallateur =>
      "Kodėl per montuotoją?";
  @override
  String get koppelWaaromZo =>
      "Kodėl to reikia?";
  @override
  String get koppelWaaromSma =>
      "SMA Modbus gamykloje išjungtas. Įjungti jį galima tik prisijungus kaip montuotojui, tame pačiame meniu kaip tinklo nustatymai, kuriuos SMA papildomai saugo Grid Guard kodu. Todėl tai daro jūsų montuotojas. Po to programėlė skaito be slaptažodžio.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec yra jūsų KOSTAL išplėstiniuose nustatymuose. Jie neatviri savininkui: prisijungti kaip montuotojui reikia montuotojo serviso kodo. Po to programėlė skaito be slaptažodžio.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP gamykloje išjungtas. Jis įjungiamas SolarEdge Go – montuotojų programėlėje, inverterio paleidimo meniu. Todėl prašote montuotojo.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Verta žinoti: SolarEdge inverteris leidžia tik vieną Modbus ryšį vienu metu ir tik per tinklo kabelį. Jei namų baterija, energijos valdiklis, evcc ar kita programėlė jau naudoja šį ryšį, prisijungti gali tik vienas iš dviejų: programėlė arba ta sistema. Tada programėlė praneša, kad inverteris nepasiekiamas. Tokiu atveju geriau prijunkite tą sistemą (programėlė skaito ir evcc bei Home Assistant) arba atskirą skaitiklį, pavyzdžiui, P1 ar Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Modbus TCP prievadas 502 WiNet-S įrenginyje gamykloje išjungtas, o Sungrow pataria įjungti tik tai, ko reikia. Sungrow nenurodo, ar savininkas gali tai padaryti pats; jūsų montuotojas gali.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP įjungiamas programėlėje SEMS+. GoodWe nenurodo, ar tai įmanoma su įprasta savininko paskyra. Jei jums nepavyksta, tai gali padaryti montuotojas. Programėlė tik skaito.";
  @override
  String get koppelWaaromKebaP30 =>
      "DIP jungiklis yra įkroviklio viduje. Kad prie jo prieitumėte, reikia atidaryti korpusą, o už jo yra tinklo įtampa. Tai elektriko darbas: neatidarinėkite įkroviklio patys.";
  @override
  String get koppelWaaromHomevolt =>
      "Homevolt vietinė sąsaja gamykloje išjungta. Ją įjungti gali tik Tibber pagalbos tarnyba; pirmiausia ji patikrina, ar tai įmanoma jūsų baterijai. Po to patys nustatote slaptažodį savo Homevolt tinklalapiui.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox atveria poweropti vietinę sąsają tik su mokama PRO paslauga. Be PRO programėlė negali nuskaityti jūsų poweropti net su teisingu įrenginio ID.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Programėlė tik skaito. Su atskiro naudotojo be administratoriaus teisių žetonu programėlė negauna daugiau prieigos, nei reikia. Jei norite nutraukti, ištrinkite tą žetoną arba naudotoją Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Parodo programėlei, kiek dabar atiduodate į tinklą ar imate iš jo.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Parodo programėlei, kiek dabar gamina jūsų moduliai.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Parodo programėlei, kiek įkrauta jūsų baterija.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Parodo programėlei, ar jūsų automobilis dabar kraunamas.";
  @override
  String get koppelZoekMerk =>
      "Ieškokite savo prekės ženklo";
  @override
  String get koppelZoekGeen =>
      "Prekės ženklas nerastas.";
  @override
  String get koppelZoekViaHub =>
      "Jūsų prekės ženklo nėra? Jei naudojate evcc ar Home Assistant, geriau prijunkite juos: jie skaito daug kitų prekės ženklų.";
  @override
  String get koppelGHomeWizardVraag =>
      "Turite HomeWizard skaitiklį ar Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Programėlė negali tiesiogiai nuskaityti HomeWizard įrenginių. Ar jau skaitote savo HomeWizard savo Home Assistant ar evcc? Tada prijunkite jį: programėlė ten skaitys jūsų skaitiklį.";
  @override
  String get koppelGHomeWizardAndere =>
      "Arba prijunkite kitą P1 skaitytuvą, kurį programėlė pažįsta:";
  @override
  String get koppelKlaarToken =>
      "Pasiruoškite: IP adresą ir žetoną.";
  @override
  String get koppelKlaarWachtwoord =>
      "Pasiruoškite: IP adresą ir slaptažodį.";
  @override
  String get koppelKlaarLogin =>
      "Pasiruoškite: IP adresą, naudotojo vardą ir slaptažodį.";
  @override
  String get koppelKlaarApparaatId =>
      "Pasiruoškite: IP adresą ir įrenginio ID nuo etiketės.";
  @override
  String get koppelVraagModbusAan =>
      "Paklauskite montuotojo, ar Modbus TCP įjungtas.";
  @override
  String get koppelSolarEdgeBezet =>
      "Ar kita sistema jau naudoja Modbus ryšį? Jūsų SolarEdge leidžia tik vieną vienu metu ir tik per tinklo kabelį.";
  @override
  String get koppelStapKostalKsem =>
      "Savo KOSTAL Smart Energy Meter tinklalapyje prie Modbus įjunkite „TCP Slave“ ir išsaugokite nustatymus. Jei nepavyksta, paklauskite savo montuotojo. Čia įveskite savo KSEM IP adresą. Programėlė tik skaito. Palikite Modbus šifravimą (TLS) išjungtą; programėlė skaito per 502 prievadą.";
  @override
  String get koppelStapNeurio =>
      "Įveskite savo Neurio jutiklio arba Generac PWRview IP adresą; jį rasite savo maršrutizatoriuje. Programėlė skaito jutiklį jūsų pačių tinkle, be paskyros.";
  @override
  String get koppelStapSolakon =>
      "Jūsų Solakon ONE turi būti jūsų tinkle, su įjungtu Modbus TCP. Čia įveskite jo IP adresą; jį rasite savo maršrutizatoriuje. Elektros tinklą programėlė mato tik tada, kai prijungtas Solakon skaitiklis. Programėlė tik skaito.";
  @override
  String get koppelStapSunEnergyXt =>
      "SunEnergyXT programėlėje įjunkite savo baterijos vietinį režimą. Čia įveskite savo baterijos IP adresą; jį rasite SunEnergyXT programėlėje. Programėlė tik klausosi ir baterijai nieko nesiunčia. Patikra gali trukti iki 11 sekundžių. Kol vietinis režimas įjungtas, SunEnergyXT programėlė negali valdyti baterijos, o strategijos keitimai per debesį užblokuoti. Norėdami tai atšaukti, vėl išjunkite vietinį režimą.";
  @override
  String get koppelLoginFout =>
      "Įrenginys nepriima slaptažodžio ar žetono. Patikrinkite jį, įveskite iš naujo ir bakstelėkite Tikrinti.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Po neteisingo slaptažodžio jūsų FRITZ!Box kurį laiką blokuoja prisijungimą. Palaukite kelias minutes, patikrinkite slaptažodį ir bakstelėkite Tikrinti.";
  @override
  String get koppelFritzStrooilicht =>
      "FRITZ!Smart Energy 250 mato pašalinę šviesą. Patikrinkite, ar jis tiesiai ir tvirtai uždėtas ant skaitiklio optinio prievado.";
  @override
  String get koppelFritzGeenWaarden =>
      "FRITZ!Smart Energy 250 dabar negauna verčių iš jūsų skaitiklio. Ar jis uždėtas ant skaitiklio optinio prievado? Bandykite dar kartą po minutės.";
  @override
  String get koppelSolakonMeter =>
      "Prijungtas Solakon skaitiklis arba srovės replės";
  @override
  String get koppelStekkerVraag =>
      "Kas prijungta prie šio kištuko? Programėlė kištuką naudoja tik balkono saulės moduliams, niekada kaip jūsų tinklo jungtį.";
  @override
  String get koppelStekkerBalkon =>
      "Balkono saulės moduliai";
  @override
  String get koppelStekkerAnders =>
      "Kažkas kita";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Verta žinoti: kol vietinis režimas įjungtas, nebegalėsite valdyti baterijos SunEnergyXT programėle. Jei vėl išjungsite vietinį režimą, vėl galėsite, bet tada ši programėlė nebegalės nuskaityti baterijos.";
  @override
  String get koppelStapMennekes =>
      "Paprašykite montuotojo savo įkroviklyje įjungti Modbus TCP serverį energijos valdymo sistemoms. Čia įveskite savo įkroviklio IP adresą. Veikia su AMTRON 4You 500 ir 4Business 700. Programėlė tik skaito.";
  @override
  String get koppelWaaromMennekes =>
      "Pagal MENNEKES trumpąjį vadovą Modbus TCP serverį įkroviklyje įjungti gali tik kvalifikuotas elektrikas. Todėl paprašykite savo montuotojo.";
  @override
  String get koppelStapSolarAssistant =>
      "SolarAssistant vietinei API reikia vietinio slaptažodžio: nustatykite jį skiltyje „Configuration → Configure local access“. Čia įveskite savo SolarAssistant IP adresą ir žemiau įklijuokite žetoną iš savo SolarAssistant. Programėlė tik skaito.";
  @override
  String get koppelStapSunStrong =>
      "Čia įveskite savo PVS5 arba PVS6 IP adresą; jį rasite savo maršrutizatoriuje. Žemiau įveskite savo PVS serijos numerį; jis yra programėlėje SunStrong Connect arba ant etiketės. Reikia programinės įrangos 2025.06 ar naujesnės PVS6, 2025.11 ar naujesnės PVS5. Programėlė tik skaito.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong jūsų PVS vietinės API slaptažodį sudaro iš serijos numerio. Programėlė pati jį apskaičiuoja iš serijos numerio ir niekada jo nerodo. Šiame telefone lieka tik tas slaptažodis, saugioje saugykloje; serijos numeris – ne.";
  @override
  String get koppelStapBosch =>
      "Veikia su Bosch, Buderus ir IVT K 40 RF (MX400), programinė įranga 15.00.01 ar naujesnė. Čia įveskite šliuzo IP adresą; jį rasite savo maršrutizatoriuje. Žemiau įveskite Login ir Pass nuo šliuzo etiketės. Vienu metu 1 sekundę paspauskite šliuzo mygtukus WLAN ir Wireless (lemputės mirksi mėlynai) ir per 5 minutes bakstelėkite „Tikrinti“. Programėlė tik skaito.";
  @override
  String get koppelWaaromBosch =>
      "Bosch vieną kartą paprašo Login ir Pass nuo etiketės ir mygtukų paspaudimo: taip parodote, kad galite prieiti prie šliuzo. Programėlė etiketės slaptažodį panaudoja vieną kartą žetonui gauti ir jo nesaugo. Šiame telefone lieka tik žetonas, saugioje saugykloje.";
  @override
  String get koppelKlaarSerienummer =>
      "Pasiruoškite: IP adresą ir savo PVS serijos numerį.";
  @override
  String get koppelKlaarLabel =>
      "Pasiruoškite: IP adresą ir Login bei Pass nuo šliuzo etiketės. Taip pat paspausite du šliuzo mygtukus.";
  @override
  String get koppelSerienummer =>
      "Serijos numeris";
  @override
  String get koppelLabelLogin =>
      "Login (etiketė)";
  @override
  String get koppelLabelPass =>
      "Pass (etiketė)";
  @override
  String get koppelDrukKnoppen =>
      "Dabar vienu metu 1 sekundę paspauskite savo šliuzo mygtukus WLAN ir Wireless. Programėlė laukia.";
  @override
  String get koppelKnoppenTeLaat =>
      "Mygtukai nebuvo paspausti. Dar kartą bakstelėkite „Tikrinti“.";
  @override
  String get koppelCertAnders =>
      "Šis įrenginys rodo kitą sertifikatą nei pirmą kartą. Todėl programėlė prie jo nesijungia. Ar pakeitėte įrenginį? Atjunkite jį ir susiekite iš naujo.";
  @override
  String get koppelGroepWarmtepomp =>
      "Šilumos siurblys";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Parodo programėlei, kiek dabar naudoja jūsų šilumos siurblys ir koks šiltas jūsų vandens šildytuvas.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Pavyko: jūsų šilumos siurblys dabar naudoja $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Pavyko: vanduo jūsų vandens šildytuve dabar yra $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Per internetą, su jūsų pačių raktu";
  @override
  String get koppelGroepCloudUitleg =>
      "Prekių ženklams, kurių programėlė negali nuskaityti jūsų wifi tinkle, arba kai tai nepavyksta. Raktą susikuriate patys savo paskyroje pas gamintoją.";
  @override
  String get koppelWerktViaInternet =>
      "Veikia per internetą: programėlė skaito gamintojo serverį, ne įrenginį jūsų wifi tinkle.";
  @override
  String get koppelStapFoxEss =>
      "Prisijunkite prie Fox ESS Cloud. Savo asmeniniame centre, API valdyme, sugeneruokite API raktą. Žemiau pasirinkite serverį, prie kurio jungiatės, ir įklijuokite raktą. Programėlė tik skaito, ne dažniau kaip kartą per minutę.";
  @override
  String get koppelStapSenec =>
      "Prisijunkite prie developer.senec.com su savo SENEC paskyra. Ten užsiprenumeruokite produktą; taip gausite prenumeratos raktą. Įklijuokite jį žemiau. Programėlė tik skaito, ne dažniau kaip kartą per minutę.";
  @override
  String get koppelStapVictronVrm =>
      "Neveikia ryšys su jūsų GX wifi tinkle, arba esate ne namie? Tada sukurkite access token VRM sistemoje ir įklijuokite jį žemiau. Programėlė tik skaito, ne dažniau kaip kartą per minutę.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Duomenys keliauja iš $merk serverio tiesiai į šį telefoną, su jūsų pačių raktu. Tarp jų nėra jokio mūsų serverio. Raktas lieka tik šiame telefone, jo saugioje saugykloje. Norite sustabdyti? Atjunkite čia arba ištrinkite raktą savo $merk paskyroje.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Pasiruoškite: raktą, kurį patys susikuriate savo $merk paskyroje.";
  @override
  String get koppelCloudSleutel =>
      "Jūsų pačių raktas";
  @override
  String get koppelKiesInstallatie =>
      "VRM turite daugiau nei vieną sistemą. Žemiau pasirinkite, kurią programėlė skaitys; ji bus iškart patikrinta.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Raktas neveikia (nebeveikia). Susikurkite naują savo $merk paskyroje, įklijuokite jį čia ir bakstelėkite Tikrinti.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oud bus pakeistas į $nieuw. Programėlė skaito po vieną kiekvienos rūšies įrenginį.";
  @override
  String get koppelAdresKloptNiet =>
      "Šis adresas neteisingas. Jis atrodo maždaug taip: 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Jūsų raktas veikia, bet jūsų $merk paskyroje nėra jokios sistemos. Susikurkite raktą paskyroje, prie kurios priskirta jūsų sistema.";
  @override
  String get koppelFoxServerNakijken =>
      "Ar viršuje pasirinkote serverį, į kurį jungiatės?";
  @override
  String get koppelViaInternetKort =>
      "per internetą";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Raktas ištrintas iš šio telefono. Ištrinkite jį ir savo $merk paskyroje.";
  @override
  String get koppelOntkoppelVraag =>
      "Atjungti?";
  @override
  String get koppelOntkoppelUitleg =>
      "Programėlė nustoja skaityti ir ištrina raktą arba slaptažodį iš šio telefono. Vėliau galėsite vėl prijungti.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Programėlė nustoja skaityti. Vėliau galėsite vėl prijungti.";
  @override
  String get koppelToonSleutel =>
      "Rodyti tekstą";
  @override
  String get koppelVerbergSleutel =>
      "Slėpti tekstą";
  @override
  String get koppelOpslaanVraag =>
      "Patikra pavyko. Ar norite išsaugoti šį įrenginį prieš grįždami?";
  @override
  String koppelGekoppeld(String label) =>
      "Prijungta: $label. Dabar programėlė rodo tikrus jūsų matavimus.";
  @override
  String get koppelTestBezig =>
      "Tikrinama…";
  @override
  String get koppelNietOpIphone =>
      "Šis gamintojas dar neveikia „iPhone“. Čia programėlė jo neskaito.";
  @override
  String get koppelIntroCloud =>
      "Prijunkite skaitiklį, inverterį, bateriją, įkroviklį ar šilumos siurblį. Tada programėlė parodys, kiek iš tikrųjų gaminate ir naudojate dabar. Programėlė tik skaito: daugumą gamintojų jūsų pačių wifi tinkle, kelis per internetą su jūsų pačių raktu.";
  @override
  String get koppelProefUitlegCloud =>
      "Nauja: programėlė tik skaito, jūsų pačių wifi tinkle arba per internetą su jūsų pačių raktu. Bandymo ataskaita mums padeda.";
  @override
  String get koppelSerienummerKort =>
      "Įveskite visą savo PVS serijos numerį, kaip ant etiketės.";
  @override
  String get koppelGekoppeldKort =>
      "prijungta";
  @override
  String koppelGeluktWatt(String w) =>
      "Pavyko: skaitiklis dabar rodo $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Rasta gamintojų: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Gamintojo serveris dabar neatsako. Ar turite internetą? Bandykite dar kartą po kelių minučių.";
  @override
  String get onlineApparaatCloud =>
      "Jūsų susietas įrenginys, per gamintojo serverį";
  @override
  String get onlineStuurtSleutel =>
      "Išsiųsta: jūsų pačių raktas tam gamintojui. Atgal: jūsų įrenginio matavimai.";
  @override
  String get eigenPrijsTitel =>
      "Jūsų pačių elektros kaina";
  @override
  String get eigenPrijsNiet =>
      "Su savo Tibber paskyra";
  @override
  String get eigenPrijsUitleg =>
      "Turite dinaminę sutartį su Tibber? Tada prisijunkite su savo Tibber paskyra. Programėlė tada planuos pagal jūsų pačių kainą kas ketvirtį valandos, viskas įskaičiuota. Tai beta versija, tik bandomosiose versijose.";
  @override
  String get eigenPrijsWaarom =>
      "Kodėl?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Kainos iš Tibber keliauja tiesiai į šį telefoną. Tarp jų nėra jokio mūsų serverio. Jūsų prisijungimo duomenys lieka užšifruoti šiame telefone. Norite nutraukti? Čia palieskite Atjungti: programėlė tada ištrins jūsų prisijungimo duomenis ir kainas. Jei įjungsite šifruotą susiejimo raktų atsarginę kopiją, jūsų prisijungimo duomenys pateks į kopiją, užšifruoti jūsų slaptafraze. Leidimą visiškai atšauksite savo Tibber paskyroje.";
  @override
  String get eigenPrijsInloggen =>
      "Prisijungti prie Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Prisijungę pateksite į SunMoment puslapį. Nukopijuokite to puslapio adresą ir įklijuokite jį čia.";
  @override
  String get eigenPrijsPlakVeld =>
      "Adresas po prisijungimo";
  @override
  String get eigenPrijsKoppel =>
      "Susieti";
  @override
  String get eigenPrijsGekoppeld =>
      "Susieta. Programėlė planuoja pagal jūsų pačių kainą.";
  @override
  String get eigenPrijsBron =>
      "Šaltinis: Tibber (jūsų pačių sutartis)";
  @override
  String get eigenPrijsOntkoppel =>
      "Atjungti";
  @override
  String get eigenPrijsOpnieuw =>
      "Prisijunkite prie Tibber iš naujo, kad galėtumėte toliau naudoti savo kainą.";
  @override
  String get eigenPrijsFout =>
      "Susieti nepavyko. Prisijunkite iš naujo ir įklijuokite naują adresą.";
  @override
  String get eigenPrijsKiesHuis =>
      "Kuris namas?";
  @override
  String get eigenPrijsGeenHuis =>
      "Jūsų Tibber paskyroje nėra jokio namo.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Jūsų kaina ${isToday ? "šiandien" : "rytoj"} nuo $van iki $tot žemiau nulio: tada už sunaudotą elektrą jums sumokama. Ką vis tiek reikia įjungti, įjunkite tada.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Jūsų kaina dabar neigiama, iki $tot: už sunaudotą elektrą jums sumokama. Ką vis tiek reikia įjungti, įjunkite dabar.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Jūsų kainos žinomos iki: $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Jūsų šiandienos kainos žinomos. Rytdienos paprastai atkeliauja per popietę.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Jūsų šiandienos ir rytdienos kainos žinomos.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Iš Tibber kainų dar negauta. Programėlė vėliau bandys dar kartą.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Jūsų Tibber kaina nurodyta valiuta $munt. Programėlė šios valiutos dar nepalaiko, todėl planuoja be jūsų kainos.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Jūsų Tibber kaina nurodyta valiuta $munt, bet programėlė čia skaičiuoja valiuta $hier. Todėl planuoja be jūsų kainos.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Tai ne adresas po prisijungimo. Nukopijuokite SunMoment puslapio adresą ir įklijuokite jį čia.";
  @override
  String get eigenPrijsGeweigerd =>
      "Nedavėte Tibber leidimo. Niekas nesusieta.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber dabar nepasiekiamas. Netrukus bandykite dar kartą su tuo pačiu adresu.";
  @override
  String get eigenPrijsPlakken =>
      "Įklijuoti";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Atjungti?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Programėlė ištrins jūsų Tibber prisijungimo duomenis ir kainas iš šio telefono. Po to ji vėl planuos be jūsų kainos.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Su kainomis iš $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Šaltinis: $bron (jūsų namuose)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Planuoti pagal kainas iš $bron";
  @override
  String get thuisPrijsVoor =>
      "Tada programėlė planuoja pagal šias kainas, o ne pagal valandines kainas, kurias atsisiunčia pati.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Programėlė skaito jūsų elektros kainas jūsų pačių wifi tinkle, tiesiai iš $bron. Jos lieka šiame telefone. Programėlė ima tokią kainą, kokią pateikia $bron. Mokesčiai ir antkainis neįtraukti? Tada jų nėra ir programėlės sumose.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Programėlė prašo kainų iš $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron nepateikia kainų. Pirmiausia ten nustatykite savo elektros kainą.";
  @override
  String thuisPrijsVast(String bron) =>
      "$bron: kaina visą dieną vienoda. Todėl dėl kainos nesvarbu, kada ką nors įjungiate.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron prašo slaptažodžio. Tada programėlė negali perskaityti kainų.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron dabar nepasiekiamas. Programėlė gali skaityti kainas tik namuose, jūsų pačių wifi tinkle.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Programėlė negali perskaityti atsakymo iš $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron pateikia kainas valiuta $munt. Su šia valiuta programėlė planuoti negali.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron pateikia kainas valiuta $munt, bet programėlė čia skaičiuoja valiuta $hier. Patikrinkite, ar ten nurodyta teisinga valiuta.";
  @override
  String get thuisPrijsDagNiet =>
      "Šios dienos kainų šiame telefone dar nėra.";
  @override
  String get thuisPrijsOpen =>
      "Atidarykite programėlę namuose, savo wifi tinkle. Tada ji jas atsisiųs.";
  @override
  String get onlineEigenPrijs =>
      "Jūsų pačių elektros kaina, Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Išsiųsta: jūsų pačių Tibber prisijungimo duomenys. Gauta: jūsų pačių kainos.";
  @override
  String get onlineViaInternet =>
      "Per internetą jūsų pačių raktu susietas įrenginys šiame sąraše yra.";
  @override
  String get koppelGroepLaadpaal =>
      "Įkroviklis";
  @override
  String koppelGeluktLaden(String kw) =>
      "Pavyko: jūsų įkroviklis dabar krauna $kw\u00A0kW galia.";
  @override
  String get koppelSleutel =>
      "Žetonas";
  @override
  String get koppelSleutelHulp =>
      "Lieka tik šiame telefone, jo saugioje saugykloje.";
  @override
  String get koppelApparaatId =>
      "Įrenginio ID";
  @override
  String get koppelWachtwoord =>
      "Slaptažodis";
  @override
  String get koppelWachtwoordAlsAan =>
      "Slaptažodis (tik jei jis įjungtas)";
  @override
  String get koppelGebruiker =>
      "Naudotojo vardas";
  @override
  String get koppelMeetwaarde =>
      "Reikšmė";
  @override
  String get koppelMeetwaardeHulp =>
      "Išmaniajam kištukui tuščia. Skaitiklio skaitytuvui, pavyzdžiui, SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Pirmiau įveskite raktą arba slaptažodį.";
  @override
  String koppelGeluktAf(String kw) =>
      "Pavyko: skaitiklis sako, kad dabar iš tinklo imate $kw\u00A0kW.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Pavyko: inverteris sako, kad moduliai dabar duoda $kw\u00A0kW.";
  @override
  String get koppelGelukt =>
      "Pavyko: įrenginys atsako.";
  @override
  String get koppelStapHomeWizard =>
      "HomeWizard programėlėje įjunkite P1 skaitiklio vietinę API.";
  @override
  String get koppelStapFronius =>
      "Turite Fronius GEN24? Atidarykite inverterio tinklalapį, eikite į Ryšys → Solar API ir įjunkite. Jei nepavyksta, paklauskite montuotojo.";
  @override
  String get koppelApiUit =>
      "Vietinė API dar išjungta.";
  @override
  String get koppelNietBereikbaar =>
      "Nepasiekiama. Ar esate namie, savo wifi tinkle?";
  @override
  String get koppelToestemming =>
      "Ar programėlė gali naudoti jūsų namų tinklą? Įjunkite „Vietinis tinklas“: Nustatymai → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Programėlė nesupranta įrenginio atsakymo. Ar pasirinkote teisingą prekės ženklą? Tada atsiųskite mums žemiau esančią bandymo ataskaitą.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Šis įrenginys prašo slaptažodžio. Programėlė neprisijungia, todėl kol kas negali jo nuskaityti.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Šis įrenginys prašo slaptažodžio ar žetono. Įveskite jį žemiau ir dar kartą bakstelėkite Tikrinti.';
  @override
  String get amKoppelBezet =>
      'Įrenginys atsako, bet dabar jį jau skaito kitos programėlės. Pabandykite po minutės.';
  @override
  String get amKoppelMeterPin =>
      'Jūsų WattWächter dar negauna galios reikšmės iš skaitiklio. Ar jis uždėtas ant skaitiklio optinio prievado? Jei vis tiek nieko nerodo, pirmiausia atrakinkite skaitiklio PIN kodą.';
  @override
  String get amKoppelEsphomeNamen =>
      'Jūsų ESPHome skaitytuvas neturi jutiklių pavadinimais „Power Consumed“ ir „Power Produced“. Programėlė skaito tik šiuos pavadinimus, kaip juos turi SlimmeLezer.';
  @override
  String get amKoppelLocalNaam =>
      'Nepavyksta su pavadinimu? Tada įveskite IP adresą; jį rasite savo maršrutizatoriuje.';
  @override
  String get amKoppelShellyGeenEm =>
      'Šis Shelly neturi energijos skaitiklio, kurį skaito programėlė. Programėlė skaito Shelly EM, 3EM, Pro 3EM, Pro EM arba EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Įrenginys atsako, bet dabar negauna duomenų iš jūsų skaitiklio. Ar jis gerai prijungtas prie skaitiklio prievado? Pabandykite po minutės.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant atsako, bet jūsų energijos skydelis dar nežino tinklo, modulių ar baterijos. Nustatykite juos ten ir dar kartą bakstelėkite Tikrinti.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Programėlė neranda šios reikšmės jūsų Tasmota įrenginyje. Jis pateikia: $paden. Įveskite vieną iš jų laukelyje Reikšmė.';
  @override
  String get koppelGeenThuisAdres =>
      "Tai ne jūsų wifi tinklo adresas. Programėlė ten nieko nesiunčia.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Buitinė technika per Home Connect (beta)";
  @override
  String get hcUitleg =>
      "Bosch, Siemens, Neff, Gaggenau ir Constructa prietaisams. Programėlė mato, kada baigia jūsų skalbyklė, džiovyklė ar indaplovė.";
  @override
  String get hcWaarom =>
      "Prisijungiate Home Connect puslapyje, savo naršyklėje. Programėlė niekada nemato jūsų slaptažodžio. Raktas lieka šiame telefone. Tik jei įjungsite šifruotą įrenginių raktų atsarginę kopiją, jis pateks į kopiją, užšifruotas jūsų slaptafraze. Programėlė ką nors paleidžia tik tada, kai bakstelite.";
  @override
  String get hcKoppel =>
      "Susieti Home Connect";
  @override
  String get hcCodeUitleg =>
      "Prisijunkite Home Connect puslapyje. Prašo kodo? Tada įveskite šį kodą:";
  @override
  String get hcOpenPagina =>
      "Atidaryti puslapį";
  @override
  String get hcKopieerCode =>
      "Kopijuoti kodą";
  @override
  String get hcWachten =>
      "Laukiama, kol prisijungsite…";
  @override
  String get hcVerlopen =>
      "Kodo galiojimas baigėsi. Bandykite dar kartą.";
  @override
  String get hcGeweigerd =>
      "Nedavėte leidimo. Niekas nesusieta.";
  @override
  String get hcGekoppeld =>
      "Susieta su Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect nerodo jokios skalbyklės, džiovyklės ar indaplovės.";
  @override
  String get hcKiesMachine =>
      "Koks tai prietaisas?";
  @override
  String get hcNietGekozen =>
      "Dar nepasirinkta. Bakstelėkite, kad pasirinktumėte.";
  @override
  String get hcOntkoppelVraag =>
      "Home Connect raktas bus ištrintas iš šio telefono. Jūsų prietaisai nieko nepastebės. Jūsų duotas leidimas Home Connect galioja tol, kol jo ten neatšauksite.";
  @override
  String hcKlaarOm(String tijd) =>
      "Baigs $tijd (pagal jūsų prietaisą)";
  @override
  String hcStartOm(String tijd) =>
      "Pradės $tijd (pagal jūsų prietaisą)";
  @override
  String hcNaAdvies(String duur) =>
      "Tai $duur vėliau, nei patariama.";
  @override
  String hcVoorAdvies(String duur) =>
      "Tai $duur anksčiau, nei patariama.";
  @override
  String get hcZoalsAdvies =>
      "Tiksliai taip, kaip patariama.";
  @override
  String get hcGeenEindtijd =>
      "Jūsų prietaisas dar neturi pabaigos laiko.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Nustatyti pabaigos laiką $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Nustatyti pradžios laiką $tijd";
  @override
  String get hcBevestigTitel =>
      "Nustatyti prietaisą?";
  @override
  String hcBevestigEind(String tijd) =>
      "Jūsų prietaisas pasirinktą programą paleis vėliau ir baigs $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Jūsų indaplovė pasirinktą programą paleis $tijd.";
  @override
  String get hcInstellen =>
      "Nustatyti";
  @override
  String get hcNietVerbonden =>
      "Jūsų prietaisas dabar neprisijungęs prie Home Connect.";
  @override
  String get hcBedieningUit =>
      "Įjunkite prietaise nuotolinį valdymą.";
  @override
  String get hcStartUit =>
      "Įjunkite prietaise nuotolinį paleidimą. Jis lieka įjungtas apie 24\u00A0valandas.";
  @override
  String get hcLokaalBezig =>
      "Kažkas dabar naudoja prietaiso mygtukus. Bandykite netrukus.";
  @override
  String get hcNietKlaar =>
      "Jūsų prietaisas neparuoštas paleisti. Įjunkite jį ir uždarykite dureles.";
  @override
  String get hcGeenProgramma =>
      "Pirmiausia prietaise pasirinkite programą.";
  @override
  String get hcGelukt =>
      "Atlikta. Jūsų prietaisas nustatytas.";
  @override
  String hcFout(String tekst) =>
      "Home Connect praneša: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect dabar nepasiekiamas. Bandykite vėliau.";
  @override
  String get hcOpnieuwKoppelen =>
      "Susiejimas nebeveikia. Susiekite Home Connect iš naujo.";
  @override
  String get hcVernieuw =>
      "Nuskaityti iš naujo";
  @override
  String get hcStaatWacht =>
      "Jūsų prietaisas dabar laukia pradžios laiko.";
  @override
  String get hcStaatDraait =>
      "Jūsų prietaisas dabar veikia.";
  @override
  String get hcGeenStarttijd =>
      "Jūsų prietaisas dar nerodo pradžios laiko. Patikrinkite prietaise, ar laikas nustatytas.";
  @override
  String get hcNietInAccount =>
      "Šio prietaiso jūsų Home Connect paskyroje nebėra.";
  @override
  String hcVoegEerstToe(String machines) =>
      "Home Connect yra: $machines. Pirmiausia pridėkite juos prie savo prietaisų programėlėje.";
  @override
  String get hcOpslagSlot =>
      "Telefono saugios saugyklos dabar nepavyksta nuskaityti. Atrakinkite telefoną ir bandykite dar kartą.";
  @override
  String get hcOntkoppelTitel =>
      "Atjungti?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: jūsų skalbyklė, džiovyklė ar indaplovė (tik bandomoji versija)";
  @override
  String get onlineStuurtHomeConnect =>
      "Išsiųsta: jūsų Home Connect raktas ir laikas, kai jį nustatote.";
  @override
  String liveOver(String kw) =>
      "Dabar $kw\u00A0kW perteklius: geras metas ką nors įjungti.";
  @override
  String liveVanNet(String kw) =>
      "Dabar iš tinklo imate $kw\u00A0kW.";
  @override
  String livePanelen(String kw) =>
      "Moduliai dabar duoda $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Jūsų automobilis dabar kraunamas $kw\u00A0kW galia.";
  @override
  String liveAutosLaden(String kw) =>
      "Jūsų automobiliai dabar kartu kraunami $kw\u00A0kW galia.";
  @override
  String get liveAutoDuurUur =>
      "Šis krovimas dabar vyksta iš tinklo, brangią valandą.";
  @override
  String get liveWachtAlsHetKan =>
      "Jūsų moduliai dabar gamina daug mažiau, nei tikėtasi. Jei galite, palaukite.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Dabar išmatuota: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Baterija įkrauta ${percent(pct)}.";
  @override
  String get liveBatterijVol =>
      "Baterija pilna: ką dabar įjungsite, bus iš saulės.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Grafikai";
  @override
  String get grafiekStroom =>
      "Elektra";
  @override
  String get grafiekGisteren =>
      "Vakar";
  @override
  String get grafiekZon =>
      "Saulė, išmatuota";
  @override
  String get grafiekZonVerwacht =>
      "Saulė, numatyta";
  @override
  String get grafiekVanNet =>
      "Iš tinklo";
  @override
  String get grafiekNaarNet =>
      "Į tinklą";
  @override
  String get grafiekHuis =>
      "Namas";
  @override
  String get grafiekHuisUitleg =>
      "Namų suvartojimas apskaičiuotas: tinklas plius saulė plius baterija.";
  @override
  String get grafiekBesteUren =>
      "Geriausios valandos";
  @override
  String get grafiekPrijzen =>
      "Elektros kainos";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Aukščiau reiškia brangiau. Sumas matysite, kai įvesite savo kainą už kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Po linija kaina mažesnė už nulį.";
  @override
  String get grafiekBatterij =>
      "Baterija";
  @override
  String get grafiekApparaten =>
      "Prietaisai";
  @override
  String get grafiekAuto =>
      "Automobilio krovimas";
  @override
  String get grafiekWarmtepomp =>
      "Šilumos siurblys";
  @override
  String get grafiekPerDag =>
      "Per dieną";
  @override
  String get grafiek7Dagen =>
      "7 dienos";
  @override
  String get grafiek30Dagen =>
      "30 dienų";
  @override
  String get grafiekAlleenOpen =>
      "Išmatuota, kol programėlė buvo atidaryta.";
  @override
  String get grafiekGeenMeting =>
      "Išmatuoti grafikai atsiras, kai susiesite skaitiklį, inverterį ar bateriją.";
  @override
  String get grafiekNogNiets =>
      "Kol kas nėra ką rodyti.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Saulė: aukščiausia $kw $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Iš tinklo $vanNet, į tinklą $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Baterija dabar $nu, mažiausiai $laag, daugiausia $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: aukščiausia $kw, šiandien $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Saulė $zon, iš tinklo $vanNet, į tinklą $naarNet.";
  @override
  String get grafiekNu =>
      "Dabar";
  @override
  String get grafiekGoedkoopsteUur =>
      "Pigiausia valanda";
  @override
  String get grafiekDeelsGemeten =>
      "Išmatuota iš dalies";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct suvartota pačių";
  @override
  String get grafiekGemiddeldPerDag =>
      "Vidutiniškai per dieną";
  @override
  String get grafiekGemiddeld =>
      "Vidurkis";
  @override
  String get grafiekSamenVandaag =>
      "Iš viso šiandien";
  @override
  String get grafiekTotNu =>
      "Iki šiol";
  @override
  String get grafiekNietGemeten =>
      "Neišmatuota";
  @override
  String get grafiekToonTabel =>
      "Rodyti lentele";
  @override
  String get grafiekVerbergTabel =>
      "Slėpti lentelę";
  @override
  String get grafiekKTijd =>
      "Laikas";
  @override
  String get grafiekKDag =>
      "Diena";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Išmatavo $bron $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Kol taikoma grynoji apskaita, laikas pinigų nesutaupo."
        : "Kol taikoma grynoji apskaita, suvartoti patiems verta tik tiek, kiek kainuoja atidavimas į tinklą: ${approx(kosten)} už kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu Nuo $vanaf m. suvartoti patiems verta ${approx(later)} už kWh daugiau nei atiduoti į tinklą.";
  }
  @override
  String opDag(int weekday) => const ['pirmadienį', 'antradienį', 'trečiadienį', 'ketvirtadienį', 'penktadienį', 'šeštadienį', 'sekmadienį'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Jūsų telefonas blokuoja SunMoment pranešimus.";
  @override
  String get betalingNogVerwerkt => "Jūsų mokėjimas dar apdorojamas. Tai gali šiek tiek užtrukti.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Mokėti dar kartą nereikia. Vėliau palieskite „$opnieuwKijken“.";
  @override
  String get opnieuwKijken => "Patikrinti dar kartą";
  @override
  String get winkelBezig => "Vykdoma, akimirką…";
  @override
  String get terugbetaaldTekst => "Pilna versija išjungta: parduotuvė jūsų pirkinio neberodo. Taip būna grąžinus pinigus arba kai parduotuvėje prisijungta kita paskyra.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Šiandien laikas nebesvarbus.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Rytoj pigu: $venster.";
  @override
  String get geenWeerbericht => "Nėra orų prognozės";
  @override
  String get geenWeerberichtTekst => "Kai vėl veiks, pamatysite savo laiką.";
  @override
  String get meldTochThuistijd => "Vis tiek pranešti, namų laiku";
  @override
  String meldingenTijdThuis(String plaats) => "Pranešimai ateina pagal šios vietovės laiką: $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Nuo rytojaus akumuliatoriaus pritrūks. Geriau skalbkite šiandien." : "Nuo rytojaus akumuliatoriaus pritrūks.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Nuo rytojaus: $woord iki ${const ['pirmadienio', 'antradienio', 'trečiadienio', 'ketvirtadienio', 'penktadienio', 'šeštadienio', 'sekmadienio'][weekday - 1]} imtinai.";
  @override
  String get zonKomtNietOp => "Šiomis dienomis saulė čia nepateka.";
  @override
  String get gebruikGoedkopeUren => "Naudokitės pigiomis valandomis.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Palaukite iki rytojaus." : "Palaukite iki ${const ['pirmadienio', 'antradienio', 'trečiadienio', 'ketvirtadienio', 'penktadienio', 'šeštadienio', 'sekmadienio'][weekday - 1]}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Būtina šiandien? $venster." : "Būtina rytoj? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen ${_plural(dagen, one: 'diena', few: 'dienos', other: 'dienų')} nemokamai, vėliau vienkartinis mokėjimas, jei norite.";
  @override
  String get kiesEerstPlaats => "Pirmiausia pasirinkite vietovę.";
  @override
  String get kiesPlaatsUitLijst => "Palieskite savo vietovę sąraše.";
  @override
  String get zonVoorbijVandaag => "Šiandienos saulė jau baigėsi.";
  @override
  String get zonnigsteUrenVoorbij => "Saulėčiausios šiandienos valandos jau praėjo.";
  @override
  String nogGratis(int days) => "Dar $days ${_plural(days, one: 'diena', few: 'dienos', other: 'dienų')} nemokamai";
  @override
  String get weerKort => "Orai: Vokietijos meteorologijos tarnyba (DWD)";
  @override
  String get prijsRedenMinstDuur => "Pigiausias tinkamas laikas.";
  @override
  String get jaMeldHetMe => "Taip, praneškite man";
  @override
  String get eenPrijsAnders =>
      "Kita sutartis? Pakeiskite čia.";
  @override
  String get alElders => "Jau naudojate SunMoment kitur?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Pigiausia";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Ar turite šį tarifą: $naam? Pigu: $uren.";
  @override
  String get landVraagDureUren =>
      "Ar jums elektra brangesnė tam tikromis valandomis?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Rytoj mažiau saulės.";
  @override
  String get rekenhulpTitel => "Kiek verta jūsų pačių elektra?";
  @override
  String get rekenhulpUitleg => "Įveskite, kiek kainuoja kWh iš tinklo ir kiek gaunate už kWh, kurią atiduodate į tinklą. Tada matysite, kiek verta kWh nuo jūsų stogo.";
  @override
  String get zelfGebruikGeenWinst => "Su jūsų tarifu vartojimas patiems pinigų nesutaupo. Laikas neturi reikšmės.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Čia saulės elektra duoda daugiau, kai ją atiduodate į tinklą. Todėl jūsų prietaisai suplanuoti pigiausiomis valandomis, ne saulei šviečiant.";
  @override
  String get boilerOpPrijs =>
      "Vandens šildytuvas: tegul šildo pigiausiomis valandomis, ne saulei šviečiant. Saulės elektra duoda daugiau, kai ją atiduodate į tinklą.";
  @override
  String get zonGelijkPrijsTelt =>
      "Čia saulės elektra duoda bent tiek pat, kai ją atiduodate į tinklą. Todėl jūsų prietaisai suplanuoti pigiausiomis valandomis, ne saulei šviečiant.";
  @override
  String get boilerOpPrijsGelijk =>
      "Vandens šildytuvas: tegul šildo pigiausiomis valandomis, ne saulei šviečiant. Saulės elektra duoda bent tiek pat, kai ją atiduodate į tinklą.";
  @override
  String get zonAllesVerkocht =>
      "Visa jūsų saulės elektra parduodama. Ką vartojate namuose, gaunate iš tinklo. Jūsų sąskaitai laikas neturi reikšmės.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Čia į tinklą atiduota elektra duoda daugiau, nei kainuoja elektra iš tinklo. Prietaisus geriau įjunkite, kai saulė nešviečia į jūsų modulius, pavyzdžiui, po saulėlydžio${rond == null ? '' : ' (apie $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Geriau po saulėlydžio';
  @override
  String autoMorgenZon(String kwh) =>
      "Rytoj jūsų stogas automobiliui duos apie $kwh\u00A0kWh. Naktį įkraukite tik tiek, kiek reikės rytoj ryte.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "elektrinis dviratis", 'laptop' => "nešiojamasis kompiuteris", 'phone' => "telefonas arba išorinė baterija", 'tools' => "įrankių akumuliatoriai", 'mower' => "robotas vejapjovė", _ => id };
  @override
  String get kleineApparatenVraag => "Ką mėgstate krauti saulės energija?";
  @override
  String get kleineApparatenUitleg => "Langas „Šiandien“ tada parodys, kada jūsų moduliai duoda pakankamai. Kiekvieno kroviklio galia yra įvertis.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Nuo $van iki $tot jūsų moduliai duoda pakankamai energijos šiems prietaisams: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Balkono rinkinys";
  @override
  String get salderenKlopt => "Teisingai";
  @override
  String get salderenAnders => "Pas mane kitaip";
  @override
  String get salderenToch => "Vis tiek norite naudoti savo saulę?";
  @override
  String get salderenDagzinAan => "Rodyti geriausią laiką";
  @override
  String get huisgenootVraag => "Gyvenate ne vieni? Susiekite telefonus su namiškiais: visi matysite, kas jau veikia.";
  @override
  String get autoThuisVraag => "Kada automobilis dieną būna namie?";
  @override
  String get autoAlleenWeekend => "Tik savaitgaliais";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Šiandien mažai saulės. Geresnė diena: $dag." : "Rytoj mažai saulės. Geresnė diena: $dag.";
  @override
  String batterijNietGerekend(String waar) => "Skaičiuota be namų baterijos. Turite? Įveskite ją skiltyje $waar.";
  @override
  String salderenZin(String plaats) =>
      "Vietovėje $plaats paprastai taikoma grynoji apskaita: ką atiduodate į tinklą, įskaitoma į tai, ką paimate. Laikas tada sąskaitai mažai keičia.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Kada norite sužinoti?';
  @override
  String get wanneerOchtend => 'Ryte';
  @override
  String get wanneerAvond => 'Išvakarėse';
  @override
  String get wanneerMoment => 'Kai ateina laikas';
  @override
  String get wanneerAllebei => 'Ryte ir išvakarėse';
  @override
  String get wanneerMomentUitleg => 'Pranešimas ateina, kai prietaisą reikia įjungti.';
  @override
  String get kanaalDag => 'Dienos pranešimas';
  @override
  String get kanaalDagUitleg => 'Geriausias metas jūsų prietaisams';
  @override
  String get stilVraag => 'Programėlė kurį laiką tylėjo, nes jos neatidarėte. Ar buvote išvykę?';
  @override
  String get stilTerug => 'Taip, grįžau';
  @override
  String get stilGeen => 'Geriau be pranešimų';
  @override
  String get ietsAnders => 'Kažkas kita?';
  @override
  String get balkonsetTelt => 'Balkono rinkinys irgi tinka.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Šiandien mažai saulės. Pigu: $venster.' : 'Rytoj mažai saulės. Pigu: $venster.';
  @override
  String get proefVoorbijGrijs => 'Bandomasis laikotarpis baigėsi. Šiandien nieko neprarandate: saulės mažai.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Saulė $window.';
  @override
  String redenWisselend(String window) => 'Iš dalies saulėta: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Nustatysite vėliau? Pasirinkite nustatymą, kad prietaisas įsijungtų apie $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Nustatykite, kad įsijungtų apie $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Nežinote, kokį laikmatį turi jūsų prietaisas? Tada programėlė nurodys, kada jį paleisti.';
  @override
  String regelTimerAanname(String uren) =>
      'Programėlė daro prielaidą, kad laikmatį galima nustatyti ne daugiau kaip $uren į priekį.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Daugiau';
  @override
  String get grpPlaatsPanelen => 'Vieta ir saulės moduliai';
  @override
  String get grpMeldingenThuis => 'Pranešimai ir namai';
  @override
  String get tipsTitel => 'Patarimai';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Čia už saulės elektrą gaunate daugiau, nei kainuoja elektra iš tinklo. Tada vartoti patiems pinigų neduoda. Todėl programėlė sumos nerodo.';
  @override
  String get maandBlokken =>
      'Čia jūsų kaina priklauso nuo to, kiek elektros suvartojate per mėnesį, o ne nuo valandos.';
  @override
  String get gratisTot24Kwh =>
      'Šiomis valandomis nemokamai – daugiausia 24\u00A0kWh per dieną. Viršijus mokate pigiausią kitų valandų kainą. Pasitikrinkite savo sutartį.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Iki $jaar m. dar taikoma grynoji apskaita. Iki tol laikas jūsų sąskaitą keičia mažai. Vėliau: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Iki $jaar m. dar taikoma grynoji apskaita. Lauke „$tariefTerugKort“ įrašykite, kiek tiekėjas moka už kWh elektros, kurią atiduodate į tinklą. Tai skaičiuojama nuo $jaar m. Nežinote? Palikite lauką tuščią.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} sunaudota";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Iš jų $kwh papildomai dėl laiko";
  @override
  String waaromGebruikt(String kwh) =>
      "Šis ciklas sunaudoja $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Įjungus dabar, jis veiks visiškai iš saulės."
      : pct >= 50
          ? "Įjungus dabar, jis veiks daugiausia iš saulės."
          : "Įjungus dabar, jis veiks iš dalies iš saulės.";
  @override
  String get faqTitel =>
      "Dažni klausimai";
  @override
  String get faqNietErbij =>
      "Nėra jūsų klausimo? Parašykite mums žinutę.";
  @override
  String get faqAlleenEngels =>
      "Kol kas šie atsakymai yra anglų kalba.";
  @override
  String get aannameThuis =>
      "Programėlė daro prielaidą, kad dieną kas nors yra namie.";
  @override
  String kloptNietPad(String a, String b) =>
      "Taip nėra? Pakeiskite skiltyje $a → $b.";
  @override
  String get perWeekAanname =>
      "Tai įprasti skaičiai; jūs jų neįvedėte. Netinka? Palieskite „$voorstelAanpassen“.";
  @override
  String get perWeekUitleg =>
      "Pagal šiuos skaičius programėlė kiekvienam prietaisui parenka saulėčiausias savaitės dienas. Šiandienos planas nesikeičia. Brūkšnys (–) reiškia: skaičiaus dar nėra, todėl šiam prietaisui savaitės pasiūlymo nebus.";
  @override
  String get tijdAanpassen =>
      "Keisti laiką";
  @override
  String get anderMoment =>
      "Įjungta kitu laiku";
  @override
  String get anderMomentUitleg =>
      "Pasirinkite laiką. Programėlė skaičiuos to momento saulę.";
  @override
  String dagMeesteZon(String venster) =>
      "Daugiausia saulės apie $venster.";
  @override
  String get dagPlanKomt =>
      "Planas su laikais pateikiamas dieną prieš, skiltyje „$morgen“.";
  @override
  String get zonKaartWaarom =>
      "Be modulių saulė jūsų sąskaitos nekeičia. Programėlė nežino, ar lis.";
  @override
  String get plaatsGeenPostcode =>
      "Pagal pašto kodą ieškoti negalima. Įrašykite savo vietovės arba didesnės netoliese esančios vietovės pavadinimą.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: ant plokščio stogo, pasvirę ant rėmo. $dakPlatLiggend: moduliai tikrai guli plokščiai.";
  @override
  String widgetStart(String tijd) =>
      "pradžia $tijd";
  @override
  String get eenHuisgenoot =>
      "kas nors iš namiškių";
  @override
  String get terugOpDieTelefoon =>
      "Atšaukti galima tik tame telefone.";
  @override
  String get zelfInvullen =>
      "Ne, užpildysiu savarankiškai";
  @override
  String get proefAppleVraagt =>
      "Tada „Apple“ paprašys patvirtinti nemokamą pirkinį. Nieko nemokėsite.";
  @override
  String proefStartIosLater(int dagen) =>
      "„iPhone“ ir „iPad“ įrenginiuose bandomąjį laikotarpį pradedate patys, mygtuku „${proefStartKnop(dagen)}“ skiltyje $instellingen → $volledigTitel. Pinigai niekada nenuskaičiuojami automatiškai.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Parašykite mums: $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Peržiūrėti pilną versiją";
  @override
  String get typJePlaats =>
      "Įrašykite savo vietovę";
  @override
  String get geenGpsRegel =>
      "Programėlė neprašo jūsų buvimo vietos. Tiesiog įrašykite savo vietovę.";
  @override
  String get huisgenootStart =>
      "Ar kas nors iš namiškių jau naudoja „SunMoment“? Nuskaitykite arba įklijuokite kodą";
  @override
  String get huisgenootStartGeen =>
      "Esate susieti. Namiškių nustatymų dar nėra. Atsakykite į klausimus čia.";
  @override
  String get huisgenootStartOffline =>
      "Nėra interneto. Bandykite vėliau dar kartą arba atsakykite į klausimus patys.";
  @override
  String herinnerMeOm(String tijd) =>
      "Priminti $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "$tijd gausite pranešimą.";
  @override
  String get gewoneDagLabel =>
      "Orų prognozės nėra: tai įprasta šio metų laiko diena.";
  @override
  String get verwachtingTeOud =>
      "Jūsų paskutinė prognozė senesnė nei trys dienos, todėl ji nebenaudojama.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Laikmatis: $uren · baigs apie $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Laikmatis: $uren · pradžia apie $tijd";
  @override
  String get andersMenu =>
      "Kitas laikas";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Šiandien pranešimo nėra: taip ir turi būti. Kai bus pakankamai saulės, programėlė vėl praneš."
          : "Šiandien pranešimo nėra: taip ir turi būti. Programėlė vėl praneš pirmą dieną, kai bus pakankamai saulės. Pagal prognozę: $dag.";
  @override
  String get exportWeetJe =>
      "Ar žinote, kiek elektros pernai atidavėte į tinklą? Tada programėlė skaičiuoja tiksliau.";
  @override
  String get invullen =>
      "Įrašyti";
  @override
  String get welkomKlein =>
      "Be paskyros · keli trumpi klausimai";
  @override
  String get instellingenBewaard =>
      "Jūsų nustatymai išsaugoti.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Maždaug tuo metu į jūsų modulius šviečia daug saulės. Tada šis ciklas ${bijnaAlles ? 'beveik visas' : 'didele dalimi'} veikia jūsų pačių elektra.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Man trūksta (įrašykite x į skliaustus):\n[ ] valandinių kainų mano šalyje\n[ ] namų baterijos įkrovimo iš tinklo\n[ ] kažko kito:\n";
  @override
  String get huisNogEenTelefoon =>
      "Susieti dar vieną telefoną";
  @override
  String get huisWatGedeeld =>
      "Kuo dalijamasi?";
  @override
  String get huisTelefoonNaam =>
      "Kaip vadinasi šis telefonas?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Šį pavadinimą mato tik jūsų namiškiai. Pavyzdžiui: Ona.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Susieta su: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Dar liko padaryti šiame telefone";
  @override
  String get nieuweTelefoonUitleg =>
      "Kai kurie dalykai nepersikelia su failu. Sutvarkykite juos čia.";
  @override
  String get nieuweTelefoonHuis =>
      "Ar namiškiai buvo susieti? Jei dar galite, pirmiausia atsiekite senąjį telefoną. Tada iš naujo susiekite šį telefoną.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Susieti šį telefoną";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "Nuo ${datumKort(eind)} už į tinklą atiduotą elektrą gausite mažiau. Tada ši programėlė jums padės labiausiai.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Šiandien' : 'Rytoj'} $venster elektra daug brangesnė nei įprastai.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Šiandien' : 'Rytoj'} laikas beveik nieko nekeičia.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Nuo $van iki $tot elektros atidavimas į tinklą jums kainuoja pinigų. Tada verta kuo daugiau suvartoti patiems.";
  @override
  String get uurWilIk =>
      "Praneškite, kad to norite";
  @override
  String get contractCheckAuto =>
      "Automobilis neįskaičiuotas. Jūsų namuose jis tikriausiai lemia didžiausią skirtumą.";
  @override
  String get contractCheckGroot =>
      "Namų baterija ir šilumos siurblys neskaičiuojami. Rezultatas taikomas tik skalbyklei, indaplovei ir džiovyklei.";
  @override
  String get tariefStaatOp =>
      "Nurodyta jūsų metinėje sąskaitoje.";
  @override
  String tariefResultaat(String gap) =>
      "Suvartoti patiems dabar verta ${approx(gap)} už kWh daugiau nei atiduoti į tinklą.";
  @override
  String get exportPerUur =>
      "Už į tinklą atiduotą elektrą kas valandą gaunu kitą kainą";
  @override
  String get exportPerUurUitleg =>
      "Tada programėlė kiekvienai valandai skaičiuoja pagal biržos kainą. Jūsų tiekėjo mokesčių ar antkainių programėlė nežino: suma yra įvertis. Gaunate fiksuotą kainą už į tinklą atiduotą elektrą? Tada palikite tai išjungtą.";
  @override
  String get uurTerugGeenBedrag =>
      "Už į tinklą atiduotą elektrą kas valandą gaunate kitą kainą. Programėlė sumą gali apskaičiuoti tik šiai dienai, pagal šios dienos kainas ir jūsų kainą už kWh. Todėl čia matote kWh, o ne sumą.";
  @override
  String somUurTerug(String gap) =>
      "Už į tinklą atiduotą elektrą kas valandą gaunate kitą kainą. Programėlė lygina su įprastu dienos metu: jūsų kaina, vidutiniškai per dieną, minus biržos kaina saulėtomis valandomis, pasverta pagal tada esančią saulę. Šiandien tai $gap už kWh. Jūsų tiekėjo mokesčių už atidavimą į tinklą programėlė nežino.";
  @override
  String get tariefKostenHoe =>
      "Kaip mokate už elektros atidavimą į tinklą?";
  @override
  String get tariefKostenPerKwh =>
      "Už kWh";
  @override
  String get tariefKostenVast =>
      "Fiksuota suma per mėnesį arba pagal pakopą";
  @override
  String get tariefKostenVastUitleg =>
      "Fiksuotos sumos programėlė neskaičiuoja kiekvienam ciklui: vienas skalbimas saulės elektra jos nekeičia. Tačiau atiduodami mažiau galite patekti į žemesnę pakopą.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Likusi dalis (${approxKwh(kwh)}) bus iš tinklo." : "Likusi dalis (${approxKwh(kwh)}): nuo $from iki $to.";
  @override
  String get autoOp1FaseMeer =>
      "Per 1 fazę daugiau energijos ateis nuo jūsų stogo.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Automobilis: ${today ? 'šiandien' : 'rytoj'} lieka mažai saulės. Vis tiek reikia krauti? Daugiausia saulės bus nuo $from iki $to.";
  @override
  String get ampMinUitleg =>
      "Negalite sumažinti įkrovimo srovės? Tada pasirinkite tą pačią kaip aukščiau.";
  @override
  String get autoDeelsNet =>
      "Dalis bus iš tinklo.";
  @override
  String get autoZelf =>
      "Taip, mano įkroviklis tai sutvarko pats";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Karštas vanduo: šilumos siurblio karšto vandens programą nustatykite $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Parinko programėlė: dieną, kuriai yra orų prognozė, svarbi temperatūra. Nuo 18\u00A0°C programėlė neskaičiuoja nieko, per šalną – visą galią, tarp jų – dalį.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Automobilis vis dėlto namuose? Tada nuo $from iki $to, $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Jūsų baterija: šįvakar ${approxKwh(kwh)}${ochtend ? ', užteks iki ryto' : tot == null ? '' : ', užteks iki ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Jūsų baterija bus pilna apie $tijd. Po to jūsų saulė eina į tinklą: tai geriausias metas jūsų prietaisams.";
  @override
  String get accuVangtAlles =>
      "Jūsų baterija neprisipildys ir sukaups viską. Tada laikas mažai svarbus.";
  @override
  String accuNietVol(String kwh) =>
      "Jūsų baterija neprisipildys: jūsų saulė į ją įkraus ${approxKwh(kwh)}. Tai, ką įjungiate dieną, ateina tiesiai nuo stogo.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Automobilis ir vandens šildytuvas pirmiausia paima ${approxKwh(kwh)} saulės. Ji į bateriją nepatenka."
          : car
              ? "Automobilis pirmiausia paima ${approxKwh(kwh)} saulės. Ji į bateriją nepatenka."
              : "Vandens šildytuvas pirmiausia paima ${approxKwh(kwh)} saulės. Ji į bateriją nepatenka.";
  @override
  String get omvormerGrens =>
      "Jūsų inverteris duoda daugiausia";
  @override
  String get omvormerGrensUitleg =>
      "Tuščia = be ribos. Galia nurodyta ant inverterio arba jo programėlėje.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Tai daug daugiau nei visi jūsų moduliai kartu ($panels). Ar skaičius teisingas? Rašybos klaida paveikia kiekvieną prognozę.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Tai daug mažiau nei visi jūsų moduliai kartu ($panels). Ar skaičius teisingas? Programėlė tada net saulėtą dieną neskaičiuos daugiau.";
  @override
  String get basisVerbruik =>
      "Jūsų namai visada naudoja apie";
  @override
  String leegIsAanname(String v) =>
      "Tuščia = $v (parinko programėlė).";
  @override
  String get avondVerbruik =>
      "Jūsų namai vakare naudoja apie";
  @override
  String get boilerVermogen =>
      "Jūsų vandens šildytuvo galia";
  @override
  String get ogWegVerbruik =>
      "Kai manęs nėra, per dieną";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Tarp $van ir $tot jūsų rinkinys duoda ${approx(watt)} daugiau, nei naudoja namai. Geras metas krauti arba įjungti prietaisą iki $watt.";
  @override
  String get balkonAllesZelf =>
      "Ką jūsų rinkinys šiandien duoda, namai jau patys sunaudoja (šaldytuvas, maršrutizatorius). Jums nieko nereikia planuoti.";
  @override
  String get aannamesTitel =>
      "Su kuo skaičiuoja programėlė?";
  @override
  String get aannameEigen =>
      "Parinko programėlė";
  @override
  String get aannameZelf =>
      "Įrašyta";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Jūsų namai be prietaisų: $thuis, kai kas nors yra namie, $weg, kai nieko nėra, ir naktį.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Inverteris: riba neįrašyta. Programėlė skaičiuoja su jūsų modulių galia." : "Inverteris: daugiausia $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Iš jūsų modulių elektros ${percent(pct)} prarandama kabeliuose, inverteryje ir dėl nešvarumų ant modulių. Tai standartinė PVGIS (Europos Komisija) reikšmė.";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Vandens šildytuvas: $kw kW, $duur per dieną.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Balkono rinkinys: galia neįrašyta. Programėlė skaičiuoja su $watt. Tai balkono rinkinių riba, o ne jūsų rinkinio galia."
          : "Balkono rinkinys: daugiausia $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Čia jūsų rinkinys iš viso gali tiekti daugiausia $watts\u00A0W.";
  @override
  String get stekkerRegelsVerschilt =>
      "Kiek vatų leidžiama ir ar galite jį prijungti patys, skiriasi pagal šalį.";
  @override
  String get stekkerRegelsKnop =>
      "Peržiūrėti taisykles ten, kur gyvenate";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Balkono rinkinys: galia neįrašyta. Programėlė skaičiuoja su $watt${usual ? ' – įprastu dydžiu' : ''}. Kiek vatų leidžiama, skiriasi kiekvienoje šalyje.";
  @override
  String get aannameBron =>
      "Skaičius su šaltiniu";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Dieną namie: ${overdag == null ? 'skiriasi pagal dieną' : overdag ? 'taip' : 'ne'}.${terug == null ? '' : " Vėl namie apie $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Programėlė vieną indaplovės ciklą skaičiuoja kaip maždaug $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "Programėlė vieną džiovyklės ciklą skaičiuoja kaip maždaug $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Nuoroda neatsidarė. Adresas dabar yra jūsų iškarpinėje.";
  @override
  String get controleTitel =>
      "Kaip pasitikrinti patiems";
  @override
  String get controleOpbrengst =>
      "Dienos gamyba: palyginkite su inverterio programėle.";
  @override
  String get controleNet =>
      "Mažiau atiduota į tinklą: pažiūrėkite skaitiklio rodmenį.";
  @override
  String get controleBesparing =>
      "Sutaupymas: tai įvertis. Jo išmatuoti negalima.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Ką čia pakeičiate, išsaugoma iš karto.';
  @override
  String get planVerandertVraag =>
      'Jūsų planas pasikeis. Tęsti?';
  @override
  String get doorgaanKnop =>
      'Tęsti';
  @override
  String gewijzigd(String wat) =>
      'Pakeista: $wat';
  @override
  String get ongedaanGemaakt =>
      'Anuliuota.';
  @override
  String get paneelMinder =>
      'Vienu moduliu mažiau';
  @override
  String get paneelMeer =>
      'Vienu moduliu daugiau';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: vienu kartu mažiau per savaitę';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: vienu kartu daugiau per savaitę';
  @override
  String get anderDakVraag =>
      'Ir kitas stogas?';
  @override
  String get anderDakJa =>
      'Taip, kitas stogas';
  @override
  String get zelfdePanelen =>
      'Ne, tie patys moduliai';
  @override
  String get vorigeInstellingenTerug =>
      'Grąžinti ankstesnius nustatymus';
  @override
  String get vorigeInstellingenUitleg =>
      'Atgausite nustatymus, kurie buvo prieš perėmimą. Tai galima padaryti per 24 valandas.';
  @override
  String get terugzetten =>
      'Grąžinti';
  @override
  String get allesWissen =>
      'Ištrinti viską ir pradėti iš naujo';
  @override
  String get nietAllesGewist =>
      'Nepavyko ištrinti visko. Bandykite dar kartą.';
  @override
  String get allesWissenUitleg =>
      'Jūsų nustatymai ir sutaupymas šiame telefone bus ištrinti. Jūsų pirkinys lieka.';
  @override
  String get wissenKnop =>
      'Ištrinti';
  @override
  String get nlVoorlichting =>
      'Nyderlandų vartotojų informavimo tarnyba';
  @override
  String get woordenlijstTitel =>
      'Žodynėlis';
  @override
  String get paarDagenWeg =>
      'Kelias dienas manęs nebus…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Grynoji apskaita',
            'Į tinklą atiduota elektra įskaitoma į iš tinklo paimtą elektrą.'),
        ('Mokestis už atiduotą elektrą',
            'Ką tiekėjas ima už elektrą, kurią atiduodate į tinklą.'),
        ('Wp ir kWp',
            'Piko galia: kiek modulis duoda standartiniame bandyme ryškioje saulėje (1000\u00A0W/m², 25\u00A0°C). Lauke dažniausiai būna kiek mažiau, šaltą giedrą dieną kartais daugiau. 1 kWp yra 1000 Wp.'),
        ('Inverteris',
            'Įrenginys, kuris modulių elektrą pritaiko jūsų namams.'),
        ('Galios tarifas',
            'Mokate ir už savo didžiausią vartojimą vienu metu, ne tik už visą kiekį.'),
        ('Dinaminė sutartis',
            'Jūsų elektros kaina keičiasi kas valandą ar kas 15 minučių kartu su biržos kaina.'),
        ('Atlygis už atiduotą elektrą',
            'Kiek gaunate už kiekvieną į tinklą atiduotą kWh.'),
        ('Ciklas',
            'Vienas prietaiso veikimo kartas, pavyzdžiui, vienas skalbimas.'),
        ('Sava saulė',
            'Jūsų pačių modulių elektra, kurią iš karto suvartojate namuose.'),
        ('Biržos kaina',
            'Elektros kaina biržoje, be mokesčių ir be tiekėjo sąnaudų.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Saulė sugrįžo';
  @override
  String get meldingenUit => 'Pranešimai išjungti';
  @override
  String get hulpTandwiel =>
      '„Nustatymai“ čia reiškia telefono nustatymus (krumpliaratis), o ne „SunMoment“ nustatymus.';
  @override
  String get hulpLaatZien =>
      'Nepavyksta? Parodykite šį ekraną žmogui, kuris jums padeda.';
  @override
  String get hulpAndereTelefoons => 'Kiti telefonai';
  @override
  String get testNietGezien => 'Nematėte?';
  @override
  String get watTeldeMee => 'Kas buvo įskaičiuota';
  @override
  String get weggehaald => 'Pašalinta';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} iš jūsų ${balkon ? 'balkono saulės elektrinės' : 'stogo'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} papildomai iš jūsų ${balkon ? 'balkono saulės elektrinės' : 'stogo'} dėl šio laiko";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Šis ciklas gauna ${approxKwh(kwh)} iš jūsų ${balkon ? 'balkono saulės elektrinės' : 'stogo'}: ${approxPercent(pct)} to, ką jis sunaudoja.";
  @override
  String waaromTijdstip(String kwh) =>
      "Skirtumas, ${approxKwh(kwh)}, gaunamas papildomai dėl laiko. Jis laikomas sutaupymu.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Šie ciklai sunaudoja ${approxKwh(kwh)} iš ${withKwh(over)}, kurios lieka.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Tikėtina ${isToday ? 'šiandien' : 'rytoj'}: ${approxKwh(kwh)} iš jūsų balkono saulės elektrinės";
  @override
  String get batterijNietOplost =>
      "Ko jūsų baterija neišsprendžia: kai ji pilna, likutis keliauja į tinklą. Pilką dieną ji neprisipildo; tada svarbi tiesioginė saulė. O sunkus ciklas vakare ją ištuština dar prieš naktį.";
  @override
  String get batterijNetLaden =>
      "Programėlė dar neskaičiuoja įkrovimo iš tinklo.";
  @override
  String get batterijNetLadenStand =>
      "Ar ji naktį kraunasi iš tinklo? Tada ryte įveskite, kiek ji įkrauta, skiltyje „$accuStandVraag“.";
  @override
  String get accuBruikbaarHulp =>
      "Jūsų baterijos programėlėje tai dažnai vadinama rezervu. Rezervas ${percent(10)}? Rinkitės ${percent(90)}. Ar dydis jau yra naudojama dalis? Rinkitės ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Daugiau apie jūsų bateriją";
  @override
  String get onlineThuisnetwerk =>
      "Programėlė nuskaito jūsų susietus įrenginius jūsų namų tinkle, kol programėlė atidaryta. Tai vyksta ne per internetą. Todėl to nėra šiame sąraše.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "baterija" : "baterija ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "tuščia";
  @override
  String ogTegelLaagst(int pct) =>
      "žemiausiai ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "apie $tijd";
  @override
  String ogRendement(int pct) =>
      "Iš to, kas patenka į akumuliatorių, grįžta maždaug ${percent(pct)}. Šis skaičius yra vieno ličio akumuliatorių gamintojo (Tesla Powerwall 3, duomenų lapas 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Iš to, kas patenka į švino rūgšties akumuliatorių, grįžta apie ${percent(pct)}. Skaičius paimtas iš JAV energetikos departamentui atlikto tyrimo (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Parinko programėlė: be saulės namas vakare naudoja $avondKw\u00A0kW, o naktį $nachtKw\u00A0kW.${warmtepompKw == null ? '' : " Jūsų šilumos siurblys skaičiuojamas ir saulei nusileidus: apie $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Su namų baterija sutaupymu laikoma tai, kiek mažiau namas paima iš tinklo, palyginti su ciklu įprastu laiku (pradžia tarp $van ir $tot). Programėlė tai skaičiuoja pusvalandžio atkarpomis, kartu su baterija.";
  @override
  String get geldBatterijOnbekend =>
      "Turite namų bateriją, bet programėlė nežino jos dydžio. Todėl čia nėra sumos. Įrašykite dydį skiltyje $instellingen → $grpPlaatsPanelen → $grpDak; tada programėlė skaičiuos su jūsų baterija.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Nereikia";
  @override
  String timerZetVanaf(String tijd) =>
      "Nustatykite laikmatį nuo $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Dabar nieko daryti nereikia. $tijd gausite pranešimą.";
  @override
  String get landGewijzigdPrijzen =>
      "Šalis pakeista. Jūsų kainos ištrintos.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Šis vertimas dar nepatikrintas. Pastebėjote klaidą? Praneškite.';
  @override
  String get nogNietNagekeken => 'dar nepatikrinta';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Su viskuo tada mokate vidutiniškai $prijs už kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Su viskuo tada gaunate pinigų: vidutiniškai $prijs už kWh.";
  @override
  String get autoNaApparaten =>
      "Pradėkite krauti, kai kiti prietaisai baigs darbą, ne tuo pačiu metu.";
  @override
  String get uurprijsGeenBedrag =>
      "Su valandinėmis kainomis kWh kiekvieną valandą verta kitaip. Programėlė tų kainų jūsų vietai dar nežino. Todėl matote kWh, o ne sumą.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Jūsų kaina ciklo metu, su viskuo: vidutiniškai $prijs už kWh. Įprastu metu ($van–$tot) tą dieną: vidutiniškai $gewoon.";
  @override
  String get tipEigenDroger =>
      "Skaičiuota pagal jūsų džiovyklę (žr. $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Su saulės moduliais programėlė planuoja pagal jūsų saulę: saulėtomis valandomis jūsų elektra pigiausia. Apsiniaukusiomis dienomis žiūrėkite savo tiekėjo programėlėje.";
  @override
  String get uurGeenLeverancier =>
      "Pigias valandas žiūrėkite savo tiekėjo programėlėje.";
  @override
  String get uurKiesZelf =>
      "Pasirinkite pigias valandas patys";
  @override
  String get salderenGestoptTitel =>
      "Grynoji apskaita baigėsi";
  @override
  String get salderenGestoptTekst =>
      "Saulės elektra, kurią naudojate namuose, dabar vertesnė nei atiduota į tinklą. Įveskite naują atlygį ir mokestį už atiduotą kWh, tada suma bus teisinga.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Bandomojo laikotarpio dienos, kai programėlė turėjo jums planą: $dagen. Dar nepažymėjote nė vieno ciklo. Todėl sutaupymas neskaičiuotas.";
  @override
  String get nooitVanzelf =>
      "Jums nieko nereikia daryti. Niekada nieko nenuskaičiuojama automatiškai.";
  @override
  String get koopGratisDal =>
      "Lieka nemokama: šiandienos pigios valandos.";
  @override
  String koopVia(String winkel) =>
      "Mokate vieną kartą per $winkel. Niekas automatiškai neatsinaujina.";
  @override
  String get proefWinkelWeg =>
      "App Store šiuo metu neatsako. Todėl bandomasis laikotarpis dar negali prasidėti. Patikrinkite, ar turite internetą ir ar esate prisijungę prie App Store.";
  @override
  String get herstelNogNiets =>
      "Pirkinio dar nerasta. Bandykite dar kartą po minutės. Taip pat patikrinkite, ar esate prisijungę su paskyra, kuria pirkote.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Kokie prietaisai ir koks laikmatis?";
  @override
  String get toonMijnPlan =>
      "Rodyti mano planą";
  @override
  String get timerKlaarOverUitleg =>
      "Pasirenkate, po kiek valandų programa baigsis.";
  @override
  String get timerStartOverUitleg =>
      "Pasirenkate, po kiek valandų programa prasidės (atidėtas paleidimas).";
  @override
  String get timerEindtijdUitleg =>
      "Pasirenkate laikrodžio laiką, kada programa baigsis.";
  @override
  String get timerGeenUitleg =>
      "Prietaisą įjungiate patys. Programėlė pasako, kada.";
  @override
  String get timerHulpKnop =>
      "Kaip tai pamatyti savo mašinoje?";
  @override
  String get timerHulpTitel =>
      "Kaip nustatyti laikmatį?";
  @override
  List<String> get timerHulpStappen => [
        "Pakraukite prietaisą ir pasirinkite programą.",
        "Spauskite mygtuką su mažu laikrodžiu, kol skaičius sutaps su tuo, ką sako programėlė.",
        "Paspauskite paleidimo mygtuką. Prietaisas palauks ir pradės pats. Tada programėlėje palieskite „$timerGezet“.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Kaip atpažinti: negalite pasirinkti trumpesnio laiko, nei trunka programa. Pasirinkus 3 valandas, programa baigsis po 3 valandų.";
  @override
  String get timerHerkenStartOver =>
      "Kaip atpažinti: ar galite pasirinkti trumpesnį laiką, nei trunka programa, pavyzdžiui, 1 valandą? Tada turite šį laikmatį. Pasirinkus 3 valandas, programa prasidės po 3 valandų.";
  @override
  String get timerHulpMerk =>
      "Kiekvienas gamintojas tai vadina savaip: atidėtas paleidimas, pabaigos laikas, pabaiga po. Abejojate? Pažiūrėkite prietaiso instrukcijoje.";
  @override
  String get zoLaten =>
      "Palikti taip";
  @override
  String get geenMeldingen =>
      "Ne, be pranešimų";
  @override
  String get meldingenLaterAan =>
      "Visada galite įjungti: $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Ar norite apie tai gauti pranešimą ryte?";
  @override
  String get plaatsTypHint =>
      "Įveskite pirmąsias raides";
  @override
  String get plaatsNietGevonden =>
      "Jūsų kaimo sąraše nėra? Pasirinkite artimiausią didesnę vietovę. To pakanka.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: šįvakar nieko daryti nereikia. Laikmatį nustatykite rytoj ryte.';
  @override
  String get testMeldingKnop => 'Siųsti bandomąjį pranešimą';
  @override
  String testMeldingTitel(String titel) => 'Pavyzdys: $titel';
  @override
  String get testMeldingUitleg =>
      'Tai bandymas: taip atrodo jūsų rytinis pranešimas.';
  @override
  String get testMeldingGestuurd =>
      'Bandomasis pranešimas išsiųstas. Nematote jo? Žr. „$hulpMelding“.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Bandomojo pranešimo išsiųsti nepavyko.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Namie ir išvykus";
  @override
  String get stilleUrenTitel =>
      "Neplanuoti, kai miegate";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Nuo $from iki $to.";
  @override
  String get thuisKortIemand =>
      "Dieną kas nors namie";
  @override
  String get thuisKortWeg =>
      "Dieną nieko nebūna namie";
  @override
  String thuisKortVanaf(String tijd) =>
      "Namie nuo $tijd";
  @override
  String get thuisKortPerDag =>
      "Pagal savaitės dieną";
  @override
  String get stilleUrenAanKort =>
      "ne miego metu";
  @override
  String wegKort(String datum) =>
      "ne namie iki $datum imtinai";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · atiduota $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · atiduota $back · mokestis $cost";
  @override
  String warmtepompKort(String kw) =>
      "Šilumos siurblys: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "Danijoje programėlė pati prideda jūsų tinklo operatoriaus tinklo tarifą kiekvienai valandai. Čia jo neįveskite.";
  @override
  String get allInNettariefKies =>
      "Danijoje programėlė prideda jūsų tinklo operatoriaus tinklo tarifą kiekvienai valandai. Pirmiausia pasirinkite tinklo operatorių skiltyje $instellingen → $stroomEnPrijs. Iki tol sumų nematysite.";
  @override
  String get meldingOplossen =>
      "Ištaisyti";
  @override
  String get batterijVooraf =>
      "Jūsų telefonas riboja šios programėlės akumuliatoriaus naudojimą. Pranešimas tada gali ateiti per vėlai arba visai neateiti. Nustatykite programėlės akumuliatoriaus naudojimą į „Neapribota“.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Bandomąjį laikotarpį galite pradėti ir vėliau, kai grįš saulė.${zon ? ' Iki tol saulėčiausia šios dienos akimirka lieka nemokama.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "Per jūsų $dagen ${_plural(dagen, one: 'dienos', few: 'dienų', other: 'dienų')} bandomąjį laikotarpį dar nesuskaičiuotas nė vienas ciklas ar patarimas: saulės buvo mažai.";
  @override
  String proefNietsGeteld(int dagen) =>
      "Per jūsų $dagen ${_plural(dagen, one: 'dienos', few: 'dienų', other: 'dienų')} bandomąjį laikotarpį dar nesuskaičiuotas nė vienas ciklas ar patarimas.";
  @override
  String get thuisWisselt =>
      "Priklauso nuo dienos";
  @override
  String get thuisWisseltDagen =>
      "Pažymėkite dienas, kai dieną kas nors būna namie.";
  @override
  String get thuisWisseltMeer =>
      "Kiekvienai dienai savo laiką pasirinksite skiltyje $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Geriau ne naktį?";
  @override
  String get nieuwTijden =>
      "Programėlė dabar tiksliau parenka paleidimo laikus. Todėl jie gali skirtis nuo įprastų.";
  @override
  String get nieuwOverdagWeg =>
      "Dieną nieko nėra namie? Programėlė dabar pasako, ką geriausia padaryti prieš išeinant ir ką grįžus namo.";
  @override
  String get nieuwAutoZon =>
      "Jūsų automobilis dabar dažniau gauna įkrovimo laiką iš jūsų pačių saulės.";
  @override
  String get nieuwLangApparaat =>
      "Baseino siurblys ar kitas valandų valandas veikiantis prietaisas dabar gauna saulėčiausias valandas.";
  @override
  String get nieuwTimerStap =>
      "Jūsų laikmatis nustatomas 2 ar 3 valandų žingsniais? Dabar tai galite nurodyti prie savo prietaisų. Tada patarimas tiks jūsų laikmačiui.";
  @override
  String get nieuwKoppelenZon =>
      "Nauja: prijunkite skaitiklį, inverterį ar namų bateriją, dažniausiai savo wifi tinkle. Tada programėlė parodys, kiek moduliai iš tikrųjų duoda dabar ir kiek lieka.";
  @override
  String get nieuwKoppelenAccu =>
      "Nauja: prijunkite inverterį ar bateriją, dažniausiai savo wifi tinkle. Tada programėlė parodys, kiek iš tikrųjų pilna jūsų baterija dabar ir kiek duoda moduliai.";
  @override
  String get nieuwKoppelenMeter =>
      "Nauja: prijunkite išmanųjį skaitiklį savo wifi tinkle. Tada programėlė parodys, kiek jūsų namai dabar ima iš tinklo. Tik skaitymas, tik namuose.";
  @override
  String get nieuwGrafieken =>
      "Nauja skiltyje „$meerKnop“: $grafiekTitel. Ten matysite, ką išmatavo prijungti įrenginiai, ir pagal dienas.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Nauja skiltyje „$meerKnop“: $grafiekTitel. Ten matysite šiandienos elektros kainas, o rytdienos – kai tik jos bus žinomos.";
  @override
  String get nieuwHuisgenoten =>
      "Namiškių telefonai dabar susiejami kvietimu, kuris galioja 10 minučių. Jau susietas telefonas patvirtina naująjį. Po to dalijatės ir prijungtais įrenginiais bei jų matavimais.";
  @override
  String get nieuwSleutels =>
      "Nauja: įrenginių raktai gali keliauti į atsarginę kopiją, užšifruoti slaptafraze, kurią žinote tik jūs. Tada naujame telefone nereikės iš naujo susieti įrenginių.";
  @override
  String get nieuwJapan =>
      "Nauja Japonijoje: programėlė dabar žino JEPX elektros kainas jūsų regionui. Ar jūsų kaina keičiasi kas valandą? Tada pasirinkite „$contractUur“.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Kokio dydžio jūsų namų baterija?";
  @override
  String get accuWeetNiet =>
      "Nežinau";
  @override
  String get accuZonderGrootte =>
      "Be dydžio programėlė vakaro neįvertina. Dydį rasite baterijos programėlėje arba instrukcijoje.";
  @override
  String get accuHint =>
      "Įveskite dydį, tada programėlė įvertins vakarą.";
  @override
  String get accuBruikbaar =>
      "Naudojama dalis";
  @override
  String get accuRendement => "Įkrovimo ir iškrovimo naudingumas (iš duomenų lapo)";
  @override
  String get accuVermogen =>
      "Įkrovimas ir iškrovimas, iki";
  @override
  String accuStandaard(String v) =>
      "Nežinote? Palikite taip: programėlė tada skaičiuoja su $v.";
  @override
  String get accuStandVraag =>
      "Kiek ji įkrauta dabar?";
  @override
  String accuStand(int pct, String tijd) =>
      "Lygis: ${percent(pct)} ($tijd). Programėlė skaičiuoja nuo čia.";
  @override
  String get accuUitlegTitel =>
      "Taip programėlė vertina jūsų bateriją";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Programėlė skaičiuoja pusvalandžio atkarpomis.\n\nBaterija kraunasi tik saule, kurios nenaudoja namas ir suplanuoti prietaisai, ir ne greičiau, nei nustatėte. Be saulės ji tiekia elektrą namui: vakare $avondKw\u00A0kW, naktį $nachtKw\u00A0kW (parinko programėlė). Iš to, kas įeina, grįžta apie ${percent(rt)}. Šis skaičius yra vieno gamintojo (Tesla Powerwall 3, duomenų lapas, 2023); jūsų baterijos gali skirtis. Jei programėlė nežino, kiek ji įkrauta, ima vakarykštį įvertį, kitaip: tuščia vidurnaktį. Visa tai įvertis.";
  @override
  String accuTot(String tijd) =>
      "Užteks maždaug iki $tijd.";
  @override
  String get accuTotOchtend =>
      "Užteks iki ryto.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: šį vakarą iš baterijos, nuo $tijd";
  @override
  String accuAuto(String kwh) =>
      "Įvertis: apie $kwh\u00A0kWh iš jūsų baterijos. Ką paims automobilis, to namas naktį nebegaus.";
  @override
  String accuWhyStartStand(String kwh) =>
      "Vidurnaktį joje buvo apie $kwh\u00A0kWh: pagal jūsų nurodytą lygį.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "Vidurnaktį joje buvo apie $kwh\u00A0kWh: vakarykštis įvertis.";
  @override
  String get accuWhyStartLeeg =>
      "Nežinome, kiek ji buvo įkrauta: manome, kad vidurnaktį ji buvo tuščia.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Jūsų baterija: $kwh\u00A0kWh, ${percent(pct)} naudojama, įkrovimas ir iškrovimas iki $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Šiandien saulė ją įkrauna maždaug $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Saulei nusileidus namas iš jos sunaudoja apie $kwh\u00A0kWh (šaldytuvas, šviesa).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: apie $kwh\u00A0kWh iš baterijos.";
  @override
  String accuOverzicht(String kwh) =>
      "Iš baterijos jūsų prietaisams: apie $kwh\u00A0kWh savos saulės (įvertis).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Šiandien neįtraukiama į planą ir pranešimus.';
  @override
  String get alGedaanUitleg =>
      'Neskaičiuojama kaip sutaupymas.';
  @override
  String get alGedaan =>
      'Jau padaryta';
  @override
  String get alGedaanNietGeteld =>
      'Jau padaryta. Neskaičiuojama kaip sutaupymas.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: šiandien netelpa. Pagal jūsų nustatymus nuo $van iki $tot nieko neplanuojama.'
          : '$naam: rytoj netilps. Pagal jūsų nustatymus nuo $van iki $tot nieko neplanuojama.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: šiandien namie nėra kam įjungti.'
          : '$naam: rytoj namie nebus kam įjungti.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: šiandien dieną netelpa į pigias valandas. Įjunkite, kada jums patogu."
          : "$naam: rytoj dieną netilps į pigias valandas. Įjunkite, kada jums patogu.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: šiandien nėra laiko už brangių valandų ribų.'
          : '$naam: rytoj nebus laiko už brangių valandų ribų.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'Per 3 fazes šiandien lieka per mažai saulės: reikia bent $kw.'
          : 'Per 3 fazes rytoj liks per mažai saulės: reikia bent $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'Per 1 fazę galima nuo $van iki $tot, jei tai leidžia įkroviklis ar automobilis.';
  @override
  String widgetKlaar(String tijd) =>
      'pabaiga $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: tiek gali duoti. Kiek tai duoda jums, pamatysite po kelių savaičių skiltyje „$overzichtTitel“.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Jūsų bandomasis laikotarpis prasidėjo';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Dabar programėlė tikrai gali jums padėti. Todėl nuo šiandien prasideda jūsų nemokamas $dagen ${_plural(dagen, one: 'dienos', few: 'dienų', other: 'dienų')} bandomasis laikotarpis. Norėjote tik išbandyti? Per $proberen ${_plural(proberen, one: 'dieną', few: 'dienas', other: 'dienų')} grąžinkite ankstesnius nustatymus ($pad), ir šis bandomasis laikotarpis nebus įskaičiuotas. Tai galima padaryti tik vieną kartą.';
  @override
  String avondNachtStil(String van, String tot) =>
      '„$stilleUrenTitel“ įjungta ($van\u2060–\u2060$tot). Todėl šis pranešimas neateina: naktį programėlė tada nieko neplanuoja.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      '„$stilleUrenTitel“ įjungta ($van\u2060–\u2060$tot). Šis pranešimas ateina tik apie pigią naktį už šių valandų ribų.';
  @override
  String get stilleUrenAuto => 'Netaikoma automobiliui: jis kraunasi tyliai.';
  @override
  String get autoBoilerWarmtepompTitel => 'Automobilis, vandens šildytuvas ir šilumos siurblys';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Šiandien jūsų šilumos siurblys pats sunaudoja saulę (${approx('$kw\u00A0kW')}). Jūsų prietaisams lieka per mažai.'
          : 'Rytoj jūsų šilumos siurblys pats sunaudos saulę (${approx('$kw\u00A0kW')}). Jūsų prietaisams lieka per mažai.')
      : 'Jūsų šilumos siurblys dieną sunaudoja ${approx('$kw\u00A0kW')} saulės. Laikai į tai atsižvelgia.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Neatnaujinta: dabar naudojami kiti namai.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Šis susiejimas priklauso namams „$naam“. Programėlė dalijasi ciklais ir nustatymais tik tada, kai naudojami šie namai.";
  @override
  String get huisAlleenZon =>
      "Skaičiuojami tik ciklai su saule. „Jau padaryta“ mato ir kiti namiškiai, tik šiandien. „Ne šiandien“ lieka tik jūsų. Jie taip pat mato, kada įjungėte prietaisą.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Perimti nustatymus iš telefono $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Perimti nustatymus iš telefono: $name";
  @override
  String get huisgenootVeranderd =>
      "Kažkas iš namiškių kai ką pakeitė. Perimti?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Šiame telefone nustatyta kitaip: $wat. Jei perimsite, tai irgi bus pakeista.';
  @override
  String get huisgenootBekijken =>
      "Peržiūrėti";
  @override
  String get pauzeSamenTitel =>
      "Pauzė";
  @override
  String get pauzeSamenUitleg =>
      "Kurį laiką jokių pranešimų. Išvykstate? Tada ir jokio plano bei valdiklio. Paskutinį vakarą vis tiek ateis pranešimas apie kitą dieną.";
  @override
  String get pauzeOokPlan =>
      "Taip pat be plano ir valdiklio (manęs nėra namie)";
  @override
  String get huisToevoegenNog =>
      "Pridėti dar vienus namus";
  @override
  String get jeGegevens =>
      "Naujas telefonas";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Skaičiavimo taisyklės yra viešos';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Namai";
  @override
  String get huisToevoegen =>
      "Pridėti antrus namus";
  @override
  String get huisToevoegenUitleg =>
      "Pavyzdžiui, sodybą. Kiekvieni namai turi savo vietą, modulius, prietaisus ir žurnalą.";
  @override
  String get huisToevoegenKnop =>
      "Pridėti";
  @override
  String get huisNaamDit =>
      "Šių namų pavadinimas";
  @override
  String get huisNaamNieuw =>
      "Naujų namų pavadinimas";
  @override
  String get huisNaamThuis =>
      "Namai";
  @override
  String get huisNaamVakantie =>
      "Sodyba";
  @override
  String get huisNieuwStart =>
      "Nauji namai pradeda su tais pačiais nustatymais, be žurnalo. Tada nustatymuose ($grpPlaatsPanelen) pasirinkite tų namų vietą ir modulius.";
  @override
  String huisWisselMislukt(String name) =>
      "Pakeisti nepavyko. Liekate namuose „$name“. Bandykite vėliau.";
  @override
  String huisWisselVraag(String name) =>
      "Pereiti į „$name“? Programėlė pasileis iš naujo su tų namų nustatymais ir žurnalu.";
  @override
  String get huisWisselen =>
      "Pereiti";
  @override
  String get huisInGebruik =>
      "Naudojami";
  @override
  String get huisHernoemen =>
      "Pervadinti";
  @override
  String get huisVerwijderen =>
      "Pašalinti namus";
  @override
  String huisVerwijderVraag(String name) =>
      "Pašalinti „$name“? Tų namų nustatymai ir žurnalas bus ištrinti. To atšaukti negalima.";
  @override
  String huisOpties(String naam) =>
      "„$naam“ parinktys";
  @override
  String get huisAppBreed =>
      "Kalba, pranešimai ir jūsų pirkinys galioja visiems namams. Namiškiai susieti su vienais namais. Failas naujam telefonui turi visus namus.";
  @override
  String batterijAvond(String kwh) =>
      "Įvertis: saulei nusileidus baterija vakarui atiduos apie $kwh\u00A0kWh.";
  @override
  String get batterijWhyTitel =>
      "Kaip vertiname jūsų bateriją";
  @override
  String get batterijWhyRendement =>
      "Iš saulės energijos, kuri įeina, grįžta apie 89\u00A0%: dalis prarandama kraunant, dalis iškraunant. Šis skaičius yra vieno gamintojo (Tesla Powerwall 3, duomenų lapas, 2023). Jūsų baterija gali skirtis.";
  @override
  String get batterijWhyOnzeker =>
      "Tai įvertis: saulė, tikrasis jūsų vartojimas ir baterijos lygis gali būti kitokie.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Baseino siurblys";
  @override
  String get ogGeneratorKnop =>
      "Generatorius";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Leisiu generatoriui veikti $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Kiek laiko?";
  @override
  String get ogGeneratorKw =>
      "Kiek kW patenka į akumuliatorių?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Tą dieną skaičiuojama kaip +$kwh\u00A0kWh, kai akumuliatorius tuščiausias. Tai jūsų pačių skaičiai.";
  @override
  String ogGenerator(String kwh) =>
      "Generatorius: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "Procentais";
  @override
  String get ogInVolt =>
      "Voltais";
  @override
  String get ogVoltUitleg =>
      "Įtampą matuokite, kai akumuliatorius 6 valandas nebuvo nei kraunamas, nei iškraunamas. Pavyzdžiui, anksti ryte, kol saulė dar nešviečia į modulius, išjungę kuo daugiau prietaisų. Esant apkrovai akumuliatorius atrodo tuštesnis, nei yra. Lentelė – Trojan, skystiems švino akumuliatoriams esant 25\u00A0°C. AGM ar gelio akumuliatoriams tai tik įvertis.";
  @override
  String get inAgenda =>
      "Įtraukti į kalendorių";
  @override
  String agendaTitel(String apparaat) =>
      "Įjungti: $apparaat";
  @override
  String get agendaMislukt =>
      "Šiame telefone kalendoriaus nerasta.";
  @override
  String get csvKnop =>
      "Žurnalas kaip skaičiuoklė (CSV)";
  @override
  String get fooiUitleg =>
      "Arbatpinigiai padeda apmokėti orų, elektros kainų ir dalijimosi su kartu gyvenančiais serverius bei paties kūrimo išlaidas, pavyzdžiui, GitHub. Taip SunMoment lieka be reklamų ir be paskyros, ir nemokama tiems, kurie negali mokėti. Arbatpinigiai savanoriški: už juos nieko papildomai negausite.";
  @override
  String fooiKnop(String prijs) =>
      "Arbatpinigiai $prijs";
  @override
  String get fooiDank =>
      "Ačiū už arbatpinigius.";
  @override
  String get fooiMinder =>
      "Vienu mažiau";
  @override
  String get fooiMeer =>
      "Vienu daugiau";
  @override
  String get fooiAantal =>
      "Kiekis";
  @override
  String get fooiAantalInPlay =>
      "Norite duoti kelis kartus? Kiekį pasirinkite Google Play mokėjimo lange.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Jūsų kaina už kWh";
  @override
  String get allInUitleg =>
      "Su valandinėmis kainomis mokate daugiau nei biržos kaina. Įrašykite, kas pridedama už kWh, kaip nurodyta sąskaitoje ar sutartyje: mokesčiai ir tiekėjo antkainis, abu be PVM. Tada matysite, kiek kainuoja kiekvienas ciklas, centais. Be šių skaičių matote tik pigu ir brangu. Kad ištrintumėte kainą, išvalykite laukus.";
  @override
  String get allInBelasting =>
      "Mokesčiai už kWh (be PVM)";
  @override
  String get allInOpslag =>
      "Tiekėjo antkainis už kWh (be PVM)";
  @override
  String get allInBtw =>
      "PVM";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Pavyzdys: kai biržos kaina $beurs už kWh, mokate $prijs už kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag su jūsų kaina";
  @override
  String get vergelijkFormule =>
      "Apskaičiuoti vidurkį su jūsų kaina";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Programėlei žinomų valandų vidurkis ($uren val.), kiekviena valanda svarbi vienodai. Metinė sąskaita tikslesnė: joje atsižvelgiama, kada iš tikrųjų naudojote elektrą.";
  @override
  String get voorproefTitel =>
      "Atiduota į tinklą per metus";
  @override
  String get voorproefVeld =>
      "Pernai į tinklą atiduota kWh (iš metinės sąskaitos)";
  @override
  String voorproefTekst(String kwh) =>
      "Į tinklą atiduodate ${approxKwh(kwh)} per metus.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Jei per savaitę $n ${_plural(n, one: 'ciklą', few: 'ciklus', other: 'ciklų')} paleisite savo saulės energija, į tinklą per metus atiduosite ${approxKwh(kwh)} mažiau. Tai įvertis.";
  @override
  String get voorproefStaffels =>
      "Kai kurie tiekėjai už atidavimą į tinklą ima mokestį pakopomis: viršijus tam tikrą kWh kiekį, mokate didesnę sumą. Kaip yra jūsų atveju, pasakys jūsų tiekėjas.";
  @override
  String balkonTitel(int watt) =>
      "Ką duotų $watt W mano balkone?";
  @override
  String get balkonUitleg =>
      "Tik bandymas: jūsų nustatymai nesikeičia. Programėlė skaičiuoja su įprastais saulės moduliais, kiekvienas po 430\u00A0Wp. Žemiau pasirinkite, kokio galingumo jūsų rinkinys.";
  @override
  String get balkonRechtop =>
      "Stačiai (ant balkono turėklų)";
  @override
  String get balkonSchuin =>
      "Pasvirai (ant žemės ar plokščio stogo)";
  @override
  String balkonJaar(String kwh) =>
      "Įprastais metais ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Šiandien, esant dabartiniams orams: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Tiek pagamina moduliai. Sutaupote tik tiek, kiek namai tuo metu naudoja; likusi dalis dažnai be atlygio patenka į tinklą.";
  @override
  String get balkonNietOpgeslagen =>
      "Tai įvertis kWh. Niekas neišsaugota. Programėlė skaičiuoja balkoną be šešėlio. Jei ant jo krenta šešėlis, bus mažiau.";
  @override
  String get stroomkaartTitel =>
      "Kaina pagal valandas";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Kaina pagal valandas. Pigu: $goedkoop. Brangu: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Su jūsų kaina: nuo ${approx(laag)} iki ${approx(hoog)} už kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Namie pagal savaitės dieną";
  @override
  String get weekroosterUitleg =>
      "Pavyzdžiui, pirmadienį namie, trečiadienį darbe. Džiovyklė ir prietaisai be laikmačio tada palauks, kol kas nors bus namie.";
  @override
  String get weekroosterThuis =>
      "Namie";
  @override
  String get weekroosterWegWisselt =>
      "Ne namie, laikas keičiasi";
  @override
  String weekroosterWegTot(String tijd) =>
      "Ne namie, namie nuo $tijd";
  @override
  String get weekroosterGelijk =>
      "Kasdien taip pat";
  @override
  String get huisInstellingenOvernemen =>
      "Perimti namiškių nustatymus";
  @override
  String get huisInstellingenVraag =>
      "Perimti namiškių nustatymus?";
  @override
  String get huisInstellingenUitleg =>
      "Jūsų vieta, stogas, prietaisai, laikmačiai, sutartis ir kainos, tinklo operatorius ir automobilis bus kaip kitame telefone. Pranešimai, kalba, „$grpThuisWeg“, pirkinys ir susiejimas lieka jūsų.";
  @override
  String get huisInstellingenKnop =>
      "Perimti";
  @override
  String get huisInstellingenKlaar =>
      "Nustatymai perimti";
  @override
  String get huisInstellingenFout =>
      "Nepavyko. Bandykite vėliau.";
  @override
  String get huisInstellingenDelen =>
      "Namiškiai taip pat gauna jūsų vietą, stogą, prietaisus, laikmačius, sutartį, kainas ir automobilį, užšifruotus, kad galėtų juos perimti. Tai niekada nevyksta savaime. Jie taip pat mato šio telefono pavadinimą.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Bendrinti mano nustatymus su namiškiais";
  @override
  String wegVanTot(String van, String tot) =>
      "Ne namie nuo $van iki $tot imtinai";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Jūsų nėra namie iki $tot imtinai. Iki tol jokio plano ir pranešimų.${offGrid ? " Programėlė seka tik akumuliatorių." : ""}";
  @override
  String get wegTerug =>
      "Grįžau";
  @override
  String get wegWidget =>
      "Jūsų nėra namie";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Rytoj jūsų nebus namie";
  @override
  String get dakPlatLiggend =>
      'Gulintys plokščiai (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Plokščias stogas, moduliai į rytus ir vakarus? Padarykite dvi dalis';
  @override
  String get warmtepompVraag =>
      'Šilumos siurblys šildymui';
  @override
  String warmtepompKw(String kw) =>
      'Dieną žiemą ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Tai įvertis. Žiemą šilumos siurblys elektrą naudoja ir dieną. Ta elektra pirmiausia eina siurbliui, todėl jūsų prietaisams lieka mažiau saulės. Švelnesnėmis dienomis programėlė skaičiuoja mažiau, šiltomis dienomis nieko. Kiek jis naudoja dieną, galbūt rodo jūsų šilumos siurblio programėlė. Karšto vandens čia neskaičiuokite. Apie jį programėlė klausia prie vandens šildytuvo.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Šiąnakt pigi elektra: $venster';
  @override
  String get avondmeldingNacht =>
      'Vakarinis pranešimas: pigi naktis';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Ką siunčia programėlė";
  @override
  String get privacyKopWeer =>
      "Orai";
  @override
  String get privacyKopHuisgenoten =>
      "Namiškiai";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Jokios paskyros. Programėlė mums nesiunčia nieko, ką galėtume perskaityti.",
        "Mus pasiekia tik atsiliepimo žinutė, kurią išsiunčiate patys.",
        "Visi jūsų nustatymai lieka jūsų telefone, nebent susiejate namiškius. Su dinamine sutartimi telefonas iš Bunny.net taip pat atsisiunčia jūsų kainų zonos kainų failą.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Orų prognozės jūsų telefonas prašo pats (orų tarnybų, pavyzdžiui, Vokietijos DWD, duomenys). Kaip ir per bet kokią interneto užklausą, orų šaltinis mato jūsų IP adresą.",
        "Jūsų prognozė sudaroma būtent jūsų vietai. Telefonas iš mūsų orų failų Bunny.net atsisiunčia didelį regioną ir pats išsirenka jūsų vietą. Taip niekas nesužino, kur gyvenate. Kaip ir per bet kokią interneto užklausą, Bunny.net mato jūsų IP adresą, bet ne jūsų vietą ir ne jūsų nustatymus.",
        "Bright Sky yra tik atsarginis šaltinis: jei iš mūsų pačių orų failų nepavyksta, Android telefonas orų klausia Bright Sky. Tada Bright Sky gauna jūsų vietą, suapvalintą iki maždaug 10\u00A0km ploto. Ne iPhone ir iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Tik jei susiejate namiškius.",
        "Tada jūsų sąrašas, kurį prietaisą kada įjungėte, ir jūsų namų nustatymai (vieta, stogas, prietaisai, sutartis) užšifruoti keliauja per mūsų nedidelį scenarijų Bunny.net. Taip pat perduodama, kurį prietaisą šiandien pažymėjote kaip „Jau padaryta“. Tai niekada neskaičiuojama kaip sutaupymas.",
        "Mes jų perskaityti negalime. Namiškis jūsų nustatymus perima tik mygtuku, niekada savaime.",
      ];
  @override
  String get privacyAllesLezen =>
      "Skaityti viską";
  @override
  String get beloftesKop =>
      "Pažadai, kuriuos galite patikrinti";
  @override
  String get belofteAccount =>
      "Jokios paskyros";
  @override
  String get belofteAccountCheck =>
      "Pas mus nekuriate paskyros ir niekada pas mus neprisijungiate.";
  @override
  String get belofteTracking =>
      "Jokio sekimo";
  @override
  String belofteTrackingCheck(String online) =>
      "Skiltyje „$online“ matote naujausias programėlės užklausas ir kur jos nukeliavo.";
  @override
  String get belofteData =>
      "Jūsų duomenys priklauso jums";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: visi jūsų duomenys viename faile.";
  @override
  String get belofteSom =>
      "Kiekvienas sutaupymas turi skaičiavimą";
  @override
  String get belofteSomCheck =>
      "Bakstelėkite (i) šalia sutaupymo.";
  @override
  String get belofteOnafhankelijk =>
      "Nepriklausoma";
  @override
  String get belofteOnafhankelijkCheck =>
      "Jokių susitarimų su energijos tiekėjais. Jokių reklamų, jokios prenumeratos.";
  @override
  String get helpVerbeterenTitel =>
      "Padėkite tobulinti SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Išsiųskite kelis skaičius, kuriuos pirma perskaitote patys";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment neturi sekimo programinės įrangos. Norite padėti? Tada išsiųskite šiuos skaičius. Žemiau juos matote tiksliai taip, kaip jie bus laiške. Niekas neišsiunčiama savaime: laišką siunčiate patys ir pirma galite ką nors ištrinti.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'apie\u00A0';
  @override
  String percent(Object n) => '$n\u00A0%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Viskas jums nemokama";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Neturite saulės modulių ir visą dieną mokate tą pačią kainą. Tada nėra ko atrakinti: viskas programėlėje lieka nemokama. Jei atsiras moduliai, pigios valandos ar valandinės kainos, nemokamą $dagen ${_plural(dagen, one: 'dienos', few: 'dienų', other: 'dienų')} bandomąjį laikotarpį galėsite pradėti patys čia."
      : "Neturite saulės modulių ir visą dieną mokate tą pačią kainą. Tada nėra ko atrakinti: viskas programėlėje lieka nemokama. Jei atsiras moduliai, pigios valandos ar valandinės kainos, tada prasidės nemokamas $dagen ${_plural(dagen, one: 'dienos', few: 'dienų', other: 'dienų')} bandomasis laikotarpis.";
  @override
  String get koopMens =>
      "Jūsų pirkinys apmoka orų prognozes, o programėlė lieka be reklamų ir be SunMoment paskyros.";
  @override
  String get vergelijkEenUitleg =>
      "Visą dieną mokate tą pačią kainą. Ar sutartis su pigiomis valandomis sutaupytų pinigų? Įveskite kainas iš pasiūlymo, kurį radote patys.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Jūsų kaina dabar: $prijs už kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Kaina pigiomis valandomis, viskas įskaičiuota";
  @override
  String get vergelijkDuur =>
      "Kaina brangiomis valandomis, viskas įskaičiuota";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Pirmiausia įveskite savo kainą už kWh. Tada programėlė galės palyginti.";
  @override
  String get vergelijkEenAltijd =>
      "Su šiomis kainomis jūsų kaina visada mažesnė.";
  @override
  String get vergelijkUrenAltijd =>
      "Su šiomis kainomis sutartis su pigiomis valandomis visada pigesnė. Net jos kaina brangiomis valandomis mažesnė už jūsų kainą.";
  @override
  String vergelijkDrempel(int procent) =>
      "Pigios valandos sutaupo pinigų tik tada, jei pigiomis valandomis suvartojate daugiau nei ${percent(procent)} savo elektros.";
  @override
  String get vergelijkUurUitleg =>
      "Turite sutartį su valandinėmis kainomis. Palyginkite, kiek vidutiniškai mokėjote, su viena fiksuota kaina.";
  @override
  String get vergelijkGemiddeld =>
      "Vidutiniškai sumokėta už kWh, viskas įskaičiuota (iš sąskaitos)";
  @override
  String get vergelijkVast =>
      "Fiksuota kaina palyginimui, viskas įskaičiuota";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Su valandinėmis kainomis mokėjote apie $verschil už kWh mažiau nei su šia fiksuota kaina.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Ši fiksuota kaina yra apie $verschil už kWh mažesnė nei tai, ką mokėjote su valandinėmis kainomis.";
  @override
  String get vergelijkGelijk =>
      "Su šiomis kainomis kaina maždaug vienoda.";
  @override
  String get vergelijkZonderPrijzen =>
      "Įrašykite abi kainas viršuje, tada programėlė palygins.";
  @override
  String get vergelijkGrens =>
      "Čia skaičiuojama tik kaina už kWh. Mėnesio pastovūs mokesčiai ir nuolaidos neįskaičiuoti; palyginkite juos patys. Programėlė nemini jokių tiekėjų.";
  @override
  String get prijzenVeranderdTitel =>
      "Ar pasikeitė jūsų kainos?";
  @override
  String get prijzenVeranderdTekst =>
      "Kainos gali keistis, pavyzdžiui, naujais metais ar su nauja sutartimi. Pažiūrėkite į paskutinę sąskaitą. Su teisingomis kainomis sumos programėlėje bus teisingos.";
  @override
  String get prijzenNakijken =>
      "Patikrinti kainas";
  @override
  String get prijzenKloppen =>
      "Vis dar tinka";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${d.year} m. ${datumKort(d)}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Jūsų šalies taisyklės ir sumos paskutinį kartą patikrintos ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Elektra ir kaina';
  @override
  String get zonnepanelenGeen =>
      'Saulės moduliai: nėra';
  @override
  String get geenAuto =>
      'Automobilio nėra';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Automobilis: $phases fazė, $amps\u00A0A', few: 'Automobilis: $phases fazės, $amps\u00A0A', other: 'Automobilis: $phases fazių, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 automobiliai';
  @override
  String get kwhPerBeurtVraag =>
      'Kiek elektros sunaudoja vienas ciklas?';
  @override
  String kwhStandaard(String v) =>
      'Nežinote? Palikite $v.';
  @override
  String get drogerSoortVraag =>
      'Kokią džiovyklę turite?';
  @override
  String get drogerCondens =>
      'Kondensacinė arba ištraukiamojo oro džiovyklė';
  @override
  String get drogerWarmtepomp =>
      'Džiovyklė su šilumos siurbliu';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Džiovyklė su šilumos siurbliu sunaudoja daug mažiau elektros. Skaičiuojame apie $kwh vienam ciklui. Tai įvertis: jei žinote tiksliai, pakeiskite žemiau.';
  @override
  String get stilleUrenUitleg =>
      'Programėlė šioms valandoms neplanuoja jokio ciklo, net jei elektra tada pigiausia. Patogu, jei turite kaimynų.';
  @override
  String get stilleUrenVan =>
      'Nuo';
  @override
  String get wakkerUrenTitel =>
      'Kada esate pabudę?';
  @override
  String get stilleUren2Titel =>
      'Taip pat poilsio laikas dieną';
  @override
  String get stilleUrenTot =>
      'Iki';
  @override
  String get resetTitel =>
      'Vienas nustatymas atkurtas';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Paleidžiant programėlė negalėjo perskaityti vieno nustatymo. Jis vėl toks, koks buvo pradžioje. Patikrinkite nustatymuose, ar viskas teisinga.' : 'Paleidžiant programėlė negalėjo perskaityti vieno nustatymo skiltyje „$groep“. Jis vėl toks, koks buvo pradžioje. Patikrinkite ten nustatymuose, ar viskas teisinga.';
  // r4-c
  @override
  String get crashKaartTitel => 'Kažkas nepavyko';
  @override
  String get crashKaartTekst =>
      'Ar norite išsiųsti ataskaitą? Pirmiausia pamatysite, kas joje yra. Niekas neišsiunčiama savaime.';
  @override
  String get crashKaartKnop => 'Peržiūrėti ataskaitą';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Ne šiandien';
  @override
  String get vandaagNietAlle => 'Visi: ne šiandien';
  @override
  String get alGedaanNietOpZon => 'Jau padaryta (be saulės)';
  @override
  String get alGedaanTeltNiet => 'Jau padaryta be saulės. Neskaičiuojama kaip sutaupymas.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: ne šiandien arba jau padaryta';
  @override
  String drogerMorgen(String tijd) => 'Rytoj $tijd džiovyklė telpa į saulės laiką.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'Žiemą: sekmadienio vakarą – geriausia savaitės skalbimo diena, jei tokia yra. O saulėtą dieną – pranešimas ryte.';
  @override
  String get meldingAvondSub =>
      'Vakarą prieš saulėtą dieną: ką paruošti rytojui.';
  @override
  String meldingGemist(int n) =>
      'Rytinis pranešimas per pastarąsias dienas neatėjo $n ${_plural(n, one: 'kartą', few: 'kartus', other: 'kartų')}. Dažnai telefonas sustabdo programėlę, kad taupytų akumuliatorių.';
  @override
  String get balkUitlegKnop => 'Ką reiškia juostos?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Saulė ir temperatūra';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Šiandien daugiausia saulės nuo $from iki $to.'
          : 'Rytoj daugiausia saulės nuo $from iki $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Šiandien mažai saulės.' : 'Rytoj mažai saulės.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Iki $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'iki $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Džiovinate skalbinius lauke? Saulė ir šiluma padeda. Programėlė nežino, ar lis.';
  @override
  String somInJaar(int jaar, String som) => '$jaar m.: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Jūsų duomenys viename faile';
  @override
  String get verhuisUitleg =>
      'Sudėkite nustatymus ir žurnalą į vieną failą. Nusiųskite jį sau, pavyzdžiui, el. paštu arba į savo debesį. Tada atidarykite jį čia, naujame telefone. Failas taip pat yra jūsų duomenų kopija, kurią galite perskaityti.\n\nFaile yra jūsų gyvenvietė, todėl siųskite jį tik sau. Namų ūkio rakto jame nėra: naują telefoną susiekite iš naujo. Pirkinį susigrąžinsite mygtuku „$herstelKnop“ skiltyje $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Sukurti ir bendrinti failą';
  @override
  String get verhuisOpenen =>
      'Atidaryti failą';
  @override
  String get verhuisVervangVraag =>
      'Perkelti duomenis?';
  @override
  String get verhuisOverzetten =>
      'Perkelti';
  @override
  String get verhuisKlaar =>
      'Atlikta: jūsų duomenys dabar šiame telefone.';
  @override
  String get verhuisFoutGeenBestand =>
      'Tai ne SunMoment failas.';
  @override
  String get verhuisFoutNieuwer =>
      'Šis failas sukurtas naujesne SunMoment versija. Pirmiausia atnaujinkite programėlę.';
  @override
  String get verhuisFoutKapot =>
      'Šis failas sugadintas. Pasirinkite kitą SunMoment failą, pavyzdžiui, senesnę atsarginę kopiją, arba sukurkite naują failą.';
  @override
  String get verhuisGeenDeelscherm =>
      'Bendrinti šiame telefone nepavyksta.';
  @override
  String get verhuisHuizenOntbreken =>
      "Dėmesio: šiame faile yra tik naudojami namai.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: mano duomenys';
  @override
  String get verhuisNotitie =>
      'Jūsų SunMoment nustatymai ir žurnalas. Atidarykite SunMoment naujame telefone ir pirmame ekrane bakstelėkite „$alElders → $verhuisStart“. Arba vėliau: $instellingen → $grpApp → $jeGegevens. Jame yra jūsų gyvenvietė, todėl siųskite jį tik sau.';
  @override
  String get verhuisStart =>
      'Naujas telefonas ar atsarginė kopija? Atkurkite duomenis';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Ar ant balkono modulių krenta šešėlis?'
      : 'Ar ant stogo krenta šešėlis?';
  @override
  String get schaduwUitleg =>
      'Ar prieš saulę stovi medis arba namas? Pasirinkite, iki kelintos arba nuo kelintos valandos jūsų moduliai yra šešėlyje. Tomis valandomis programėlė skaičiuoja tik dangaus šviesą, ne pačią saulę. Šešėlis keičiasi su metų laikais, todėl tai tik įvertis.';
  @override
  String get schaduwTot =>
      'Šešėlis iki maždaug';
  @override
  String get schaduwVanaf =>
      'Šešėlis nuo maždaug';
  @override
  String get schaduwGeen =>
      'Nėra';
  @override
  String ampSpoken(int amps) => '$amps ${_plural(amps, one: 'amperas', few: 'amperai', other: 'amperų')}';
  @override
  String kwhSpoken(int kwh) => '$kwh ${_plural(kwh, one: 'kilovatvalandė', few: 'kilovatvalandės', other: 'kilovatvalandžių')}';
  @override
  String get autoKlaarVraag =>
      'Kada automobilis turi būti įkrautas?';
  @override
  String get autoKwhVraag =>
      'Kiek paprastai kraunate?';
  @override
  String get autoKwhUitleg =>
      'Maždaug kiek kWh įprastas įkrovimas prideda į akumuliatorių. Daug automobilių ir įkroviklių tai rodo po įkrovimo. Jei nežinote, programėlė nurodys visą pigų laikotarpį.';
  @override
  String get autoKwhWeetNiet =>
      'Nežinau';
  @override
  String get autoKwhAnders =>
      "Kitas kiekis";
  @override
  String get autoZelfZetten =>
      'Programėlė pati krovimo nepradeda. Nustatykite šį laiką automobilio programėlėje arba įkroviklyje.';
  @override
  String get autoTijdMaaktNietUit =>
      "Automobilis: kainos kas valandą beveik nesiskiria. Laikas jūsų sąskaitai (beveik) neturi įtakos.";
  @override
  String get autoPrijzenNogNiet =>
      "Automobilis: valandinių kainų iki valandos, kai automobilis turi būti įkrautas, dar nėra. Jos paprastai paskelbiamos po pietų arba vakare.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Šio telefono nustatymai ir žurnalas bus pakeisti failo duomenimis.'
      : 'Šio telefono nustatymai ir žurnalas bus pakeisti failo ($datum) duomenimis.';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Jūsų namiškiai tai pastebės: šio telefono paleidimai bus pakeisti.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Pakeičiami tik namai „$naam“. Kiti jūsų namai lieka tokie, kokie yra.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Kiti namai iš failo nepridedami: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Kiti namai iš failo pridedami: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Automobilis: kraukite nuo $from iki $to. Tada elektra pigiausia.'
          : 'Automobilis: kraukite nuo $from iki $to ($kwh\u00A0kWh). Tada elektra pigiausia.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Automobilis: iki $to elektra kiekvieną valandą vienodai pigi. Kraukite, kada jums patogu.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Automobilis: kraukite nuo $from iki $to ($kwh\u00A0kWh). Vien pigių valandų tam nepakanka.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Automobilis: iki $to nespėsite įkrauti $kwh\u00A0kWh. Kraukite nuo $from iki $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Per tą laiką tilps apie $fits\u00A0kWh. Norite daugiau? Skiltyje $waar nustatykite vėlesnį laiką, kada automobilis turi būti įkrautas.';
  // top10-c
  @override
  String get feedbackZin =>
      'Šis sakinys neteisingas';
  @override
  String get feedbackZinUitleg =>
      'Ar programėlėje yra sakinys, kuris neteisingas ar skamba keistai? Perrašykite jį žemiau ir parašykite, kaip būtų geriau. Kartu siunčiama jūsų kalba ir paskutinių ekranų pavadinimai; juos matote žemiau.';
  @override
  String get feedbackZinSjabloon =>
      'Sakinys programėlėje:\n\nGeriau būtų taip:\n';
  @override
  String get maandDelenTip =>
      'Bendrinti kaip paveikslėlį';
  @override
  String get deelPlaatjeUitleg =>
      'Šį paveikslėlį bendrinsite. Jame nėra vardo ir vietovės.';
  @override
  String get deelOpPlay =>
      'SunMoment · Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · App Store';
  @override
  String get weerdataKortZonder =>
      'Orai: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Nuo ${_weekdagIki(weekday)} akumuliatoriaus gali neužtekti.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Nuo ${_weekdagIki(weekday)} akumuliatoriaus gali neužtekti. Geriausia diena skalbti iki tol: ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      '1 kWh tada kainuoja $at, įprastu metu – $normal. Tai nėra pigiau, todėl programėlė čia neskaičiuoja sutaupymo.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Žiema: mažai saulės';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Jūsų balkono saulės elektrinė gauna mažai saulės maždaug iki ${const ['sausio', 'vasario', 'kovo', 'balandžio', 'gegužės', 'birželio', 'liepos', 'rugpjūčio', 'rugsėjo', 'spalio', 'lapkričio', 'gruodžio'][maand - 1]}. Saulėtą dieną čia vis tiek matysite geriausią laiką.'
      : 'Jūsų moduliai gauna mažai saulės maždaug iki ${const ['sausio', 'vasario', 'kovo', 'balandžio', 'gegužės', 'birželio', 'liepos', 'rugpjūčio', 'rugsėjo', 'spalio', 'lapkričio', 'gruodžio'][maand - 1]}. Saulėtą dieną čia vis tiek matysite geriausią laiką.';
  @override
  String netTip(String van, String tot) =>
      "Gerai elektros tinklui: nuo $van iki $tot naudokite kuo mažiau elektros. Šviesa, televizorius ir nešiojamas kompiuteris netrukdo.";
  @override
  String get netTipBron =>
      'Šaltinis: Nyderlandų vyriausybė (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Atsidaro naršyklėje';
  @override
  String get nieuwTitel =>
      'Kas naujo';
  @override
  String get nieuwTekst =>
      "Dabar galite prijungti skaitiklį, inverterį ar namų bateriją, dažniausiai savo wifi tinkle. Tada matysite, kas iš tikrųjų vyksta dabar, ir grafikuose skiltyje „$meerKnop“.";
  @override
  String get onlineTitel =>
      'Ką programėlė darė internete?';
  @override
  String get onlineUitleg =>
      'Paskutiniai 50 kartų, kai programėlė ką nors gavo ar išsiuntė internetu. Šis sąrašas lieka jūsų telefone. Parašyta „Nepavyko“? Tai normalu, jei kurį laiką neturėjote interneto. Programėlė vėliau bandys dar kartą. Bunny.net ir Bright Sky yra serveriai, iš kurių programėlė gauna orus ir kainas. Šiame sąraše nėra: pirkimų, arbatpinigių ir įvertinimų. Juos jūsų telefonas tvarko pats per Google Play arba App Store.';
  @override
  String get onlineLeeg =>
      'Kol kas nieko.';
  @override
  String get onlineWissen =>
      "Išvalyti sąrašą";
  @override
  String get onlineVaakGelezen =>
      "Tai, ką programėlė internete skaito kas minutę, pavyzdžiui, įrenginį per internetą, čia rodoma tik paskutinius 10 kartų.";
  @override
  String get onlineWeerBestanden =>
      'Orai (savi orų failai, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Orai (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Elektros kainos (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Tinklo tarifas (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Išsiųsta: didelė sritis aplink jūsų vietovę (maždaug šalies dydžio). Ne ten, kur gyvenate.';
  @override
  String get onlineStuurtPlaats =>
      'Išsiųsta: jūsų vietovė, suapvalinta iki maždaug 10\u00A0km, ir data';
  @override
  String get onlineStuurtZone =>
      'Išsiųsta: jūsų kainų zona ir data';
  @override
  String get onlineStuurtNetbedrijf =>
      'Išsiųsta: jūsų tinklo operatorius';
  @override
  String get onlineStuurtNiets =>
      'Išsiųsta: nieko apie jus';
  @override
  String get onlineStuurtHuis =>
      'Išsiųsta: atsitiktiniai jūsų namiškių ir šio telefono kodai (ne jūsų telefono numeris) bei kontrolinis skaičius. Kita užšifruota.';
  @override
  String get onlineGelukt =>
      'Pavyko';
  @override
  String get onlineNietNieuw =>
      'Pavyko, nieko naujo';
  @override
  String get onlineMislukt =>
      'Nepavyko';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Mokestis už atiduotą kWh';
  @override
  String get tariefKostenVraag =>
      'Kiek mokate už kiekvieną į tinklą atiduotą kWh? Jei nieko, palikite tuščią.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'Tai daugiau nei jūsų elektros kaina. Gal turite omenyje $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Kol turite grynąją apskaitą, kiekviena pačių sunaudota kWh sutaupo mokestį už atidavimą: apie $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Kol turite grynąją apskaitą, tinkamas laikas sutaupo mažai. Mokate mokestį už atiduotą elektrą? Įrašykite jį skiltyje „Jūsų elektros kaina“.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Pagal jūsų tarifą kiekviena pačių sunaudota kWh dabar sutaupo $now (mokestis už atidavimą), o nuo $fromYear m. $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Su jūsų tarifu: pirkti elektrą kainuoja $prijs už kWh, atiduoti tinklui duoda $terug ir kainuoja $kosten. Taigi kiekviena pačių sunaudota kWh sutaupo $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Kol turite grynąją apskaitą, tai, ką atiduodate, įskaitoma į tai, ką paimate. Bet mokestį mokate už viską, ką atiduodate. Taigi kiekviena pačių sunaudota kWh sutaupo $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Mokestis už atiduotą elektrą: suma, kurią įrašėte patys, iš metinės sąskaitos arba kainoraščio.';
  @override
  String get waarom =>
      'Kodėl?';
  @override
  String get waaromMoment =>
      'Kodėl šis laikas?';
  @override
  String waaromVan(String naam) =>
      '$naam: kodėl šis laikas?';
  @override
  String get zoRekenenWe =>
      'Taip skaičiuojame';
  @override
  String get bronnenKop =>
      'Šaltiniai';
  @override
  String get weerBronHint => 'Rodo orų duomenų šaltinį';
  @override
  String get alleBronnen =>
      'Visi šaltiniai';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'Įprastu metu (pradžia tarp $van ir $tot) tai vidutiniškai ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Programėlė lygina pradžios laikus pusvalandžio žingsniais ir renkasi tą, kai saulė geriausiai padengia ciklus.';
  @override
  String get regelNaWas =>
      'Džiovyklė įsijungia tik tada, kai skalbimo mašina baigia.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Jis nebetelpa į saulėčiausią dienos dalį. Po jos saulė dar padengia ${approxPercent(pct)}; nuo ${percent(min)} programėlė jį vis tiek suplanuoja.';
  @override
  String get regelNaElkaar =>
      'Du prietaisai niekada nekaista vienu metu: kitas pradeda, kai ankstesnis įkaista.';
  @override
  String regelTimerPast(String uren) =>
      'Jūsų laikmatis siekia daugiausia $uren į priekį; šis laikas į tai telpa.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Jūsų laikmatis siekia daugiausia $uren į priekį. Todėl jį nustatote nuo $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Nurodėte, kad dieną kas nors būna namie.'
      : 'Nurodėte, kad dieną namie nieko nėra. Tada ciklą paleidžia laikmatis, o džiovyklė veikia, tik kai kas nors yra namie.';
  @override
  String regelThuiskomst(String tijd) =>
      'Grįžtate apie $tijd: tada ciklas ką tik baigtas.';
  @override
  String get regelOffGrid =>
      'Autonominė sistema: programėlė planuoja tik tai, ką atlaiko jūsų akumuliatorius ir inverteris.';
  @override
  String waaromSchatting(String tijd) =>
      'Įvertis pagal $tijd orų prognozę. Kuo toliau, tuo mažiau tikra.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'Geriausiu metu jūsų moduliai duoda tik ${approxKwh(kwh)} daugiau savos saulės nei įprastu metu. Kai mažiau nei $grens\u00A0kWh, programėlė laiko nenurodo.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag skalbimas gali gauti ${approxKwh(kwhDag)} savos saulės, ${isToday ? 'šiandien' : 'rytoj'} ${approxKwh(kwhNu)}. Programėlė sako „atidėkite“ tik tada, kai vėlesnė diena duoda bent $grens\u00A0kWh daugiau.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Su jūsų tarifu: pirkti elektrą kainuoja $prijs už kWh, atiduoti tinklui duoda $terug. Taigi kiekviena pačių sunaudota kWh sutaupo $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Neįvedėte savo tarifo. Programėlė skaičiuoja pagal jūsų šalies įvertį: pačių sunaudota kWh sutaupo $bereik. Imame apatinę ribą: $laag.';
  @override
  String get bronSchatting =>
      'Įvertis jūsų šaliai: SunMoment tyrimas apie elektros kainas ir atlygį už atiduotą elektrą (2026 m. spalis–lapkritis).';
  @override
  String get somNietGeteld =>
      'Neskaičiuojama: likusios jūsų elektros sąnaudos ir tai, ką daro namų baterija.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Skaičiuojami tik ciklai, pažymėti „$aan“ arba „$timer“.';
  @override
  String somBeurten(int n, String kwh) =>
      '$n ${_plural(n, one: 'ciklas', few: 'ciklai', other: 'ciklų')}: iš viso ${approxKwh(kwh)} papildomos savos saulės.';
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Įprastas metas ($van–$tot): vidutiniškai $prijs už kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Jūsų įprotis ($uren): vidutiniškai $prijs už kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam suplanuotu metu: vidutiniškai $prijs už kWh.';
  @override
  String get somPrijzenEigen =>
      'Kainos: jūsų pačių įvestos.';
  @override
  String somPrijzenVast(String bron) =>
      'Kainos: fiksuotos šių valandų kainos ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Šiandien" : "Rytoj"} nuo $van iki $tot kaina gali būti neigiama. Tai įvertis, todėl tai nėra tikra. Ką vis tiek reikia įjungti, įjunkite tada.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Kaina dabar gali būti neigiama, iki $tot. Tai įvertis, todėl tai nėra tikra. Ką vis tiek reikia įjungti, įjunkite dabar.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Nuo $van iki $tot kaina gali būti neigiama: tada elektros atidavimas į tinklą gali jums kainuoti pinigų. Tada verta kuo daugiau suvartoti patiems.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Įvertinta kaina ciklo metu: vidutiniškai $prijs už kWh, tikriausiai nuo $lo iki $hi. Įprastu metu ($van–$tot) tą dieną: vidutiniškai $gewoon. Tai įvertis, ne biržos kaina.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Biržos kaina ciklo metu: vidutiniškai $prijs už kWh. Įprastu metu ($van–$tot) tą dieną: vidutiniškai $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Su jūsų tinklo operatoriaus tarifu, be mokesčių ir tiekėjo antkainio.'
      : 'Be mokesčių, tinklo mokesčių ir tiekėjo antkainio.';
  @override
  String regelWakker(String van, String tot) =>
      'Tai, ką įjungiate patys, ir džiovyklę programėlė planuoja tik tarp $van ir $tot.';
  @override
  String get regelGoedkoopst =>
      'Programėlė renkasi pigiausią laiką, kuris dar įmanomas.';
  @override
  String get somGoedkoopBeurt =>
      'Kiekvienam ciklui žiūrime į kainų skirtumą: palyginimo kaina minus kaina tuo metu. Šis skirtumas, padaugintas iš ciklo kWh, yra jūsų sutaupymas. Skaičiuojame pagal jūsų kainas tuo metu, kai pažymėjote.';
  @override
  String get somTip =>
      'Už patarimą: šaltinio kWh × jūsų kaina.';
  @override
  String somMetUren(String som) =>
      'Su jūsų pigiomis valandomis: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Su viena kaina: $som';
  @override
  String somOpZon(String som) =>
      'Sava saule: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Pigios valandos ir patarimai: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Saulė: ${approxKwh(zon)}. Pastovus vartojimas: ${approxKwh(vast)}. Suplanuoti ciklai: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Akumuliatorius: ${approxKwh(begin)} dienos pradžioje, ${approxKwh(eind)} pabaigoje.';
  @override
  String ogSomKrap(String reserve) =>
      '„Neužteks“ reiškia: dienos pabaigoje akumuliatoriuje lieka mažiau nei ${approxKwh(reserve)} arba jis išsikrauna. Tiek programėlė pati palieka atsargai.';
  @override
  String get taalLandWijzig => 'Keisti';
  @override
  String get beveiligingMail =>
      'Saugumo problema? Parašykite mums el. laišką.';
  @override
  String get meldingAanzetten => 'Įjungti';
  @override
  String get urenOntbreken =>
      'Pasirinkite, kurios valandos pigesnės. Iki tol programėlė skaičiuoja su viena kaina.';
  @override
  String urenVerlopen(String naam) =>
      'Programėlė nėra tikra, ar jūsų valandos ($naam) dar teisingos. Atnaujinkite programėlę arba įveskite savo pigias valandas. Iki tol programėlė skaičiuoja su viena kaina.';
  @override
  String get urenKiezen =>
      'Pasirinkite pigias valandas';
  @override
  String get uurprijzenNogNiet =>
      "Šios dienos valandinių kainų dar nėra. Rytojaus kainos paprastai paskelbiamos po pietų arba vakare.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Nėra ryšio, todėl šios dienos valandinės kainos negautos.";
  @override
  String dektMetZon(int pct) => 'Saulė padengia ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} saulės';
  @override
  String morgenTijd(String tijd) => 'rytoj $tijd';
  @override
  String startMorgenRond(String tijd) => 'Pradžia rytoj apie $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Jūsų tinklo operatorius yra Rytų Danijoje (DK2), jūsų vietovė – Vakarų Danijoje (DK1). Programėlė naudoja jūsų tinklo operatoriaus kainas.'
      : 'Jūsų tinklo operatorius yra Vakarų Danijoje (DK1), jūsų vietovė – Rytų Danijoje (DK2). Programėlė naudoja jūsų tinklo operatoriaus kainas.';
  @override
  String get teWeinigZonKort =>
      'Jūsų moduliai pagamins per mažai elektros jūsų prietaisams.';
  @override
  String get huisOnder16 =>
      'Jums dar nėra 16 metų? Tada pirmiausia paklauskite vieno iš tėvų.';
  @override
  String get huisQrUitleg =>
      'Esate šalia? Nuskaitykite šį kodą kitu telefonu: $huisHebCode, tada $huisScan.';
  @override
  String get huisQrLabel =>
      'Kodas kaip QR kodas. Nuskaitykite jį kitu telefonu';
  @override
  String get huisScan =>
      'Nuskaityti kodą';
  @override
  String get huisScanUitleg =>
      'Nukreipkite kamerą į QR kodą kitame telefone.';
  @override
  String get huisGeenCamera =>
      'Kamera čia neveikia. Įklijuokite arba įveskite kodą.';
  @override
  String get kwhWatIs =>
      'Kas yra kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh yra elektros kiekis. Programėlė vieną skalbimą skaičiuoja kaip maždaug $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Kuo ilgesnė juosta, tuo daugiau saulės tą dieną.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Jūsų moduliai ${isToday ? 'šiandien' : 'rytoj'} pagamins per mažai elektros jūsų prietaisams. Įjunkite juos, kai jums patogu.';
  @override
  String get zonVergelijk =>
      clockTexts('Palyginti su įprastu laiku nuo 07:00 iki 22:00: sutaupymu laikoma tik papildoma jūsų saulės energija.');
  @override
  String get checkMeldingKlaar => 'Kitas pranešimas suplanuotas';
  @override
  String get checkMeldingGeen =>
      'Šiuo metu pranešimas nesuplanuotas. Tai normalu, kai artimiausiu metu nėra gero laiko arba kai tai ne jūsų pranešimų diena.';
  @override
  String get checkGeplandGeenPanelen =>
      'Rytinis pranešimas nesuplanuotas. Tai normalu, kai šiandien pigaus laiko nebeliko arba kai šiandien ne jūsų pranešimų diena.';
  @override
  String proefStartKort(int dagen) =>
      "Bandomasis laikotarpis prasidės, kai bakstelėsite mygtuką, ir truks $dagen ${_plural(dagen, one: 'dieną', few: 'dienas', other: 'dienų')}.";
  @override
  String get plaatsVraag =>
      'Kur gyvenate?';
  @override
  String get apparatenVraag =>
      'Kokius prietaisus naudojate?';
  @override
  String get meldingGoedkoop =>
      'Siųsti man pranešimą apie pigias valandas';
  @override
  String get ogOpHetNet =>
      'Prijungta prie tinklo';
  @override
  String get koopGeeftJe =>
      'Įsigiję vieną kartą, gausite:';
  @override
  String get netbedrijfGeen =>
      'Tinklo operatoriaus tokiu pavadinimu nerasta.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Palyginti su jūsų įpročiu: tos dienos vidutine kaina $uren.';
  @override
  String planScheeltGewoonte(String money) =>
      'Palyginti su jūsų įpročiu, šis planas sutaupys jums apie $money';
  @override
  String get netbedrijfVraag =>
      'Jūsų tinklo operatorius';
  @override
  String get netbedrijfHint =>
      'Pavadinimas nurodytas sąskaitoje.';
  @override
  String get netbedrijfZoek =>
      'Ieškoti';
  @override
  String get netbedrijfNietGeladen =>
      'Sąrašo nepavyko įkelti. Patikrinkite interneto ryšį ir bandykite dar kartą.';
  @override
  String get contractCheckTitel =>
      'Ar jūsų sutartis jums tinka?';
  @override
  String get contractCheckKanNiet =>
      'Ar jūsų sutartis jums tinka? Šiai sutarčiai programėlė to dar negali apskaičiuoti.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Ciklai praėjusį mėnesį: $beurten. Pagal jūsų sutartį su pigiomis valandomis jie kainavo ${approx(eigen)}, su viena kaina ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Ciklai nuo $sinds: $beurten. Pigiomis valandomis jie kainavo ${approx(eigen)}, su viena kaina ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Ciklai praėjusį mėnesį: $beurten iš $nodig. Sutarties patikra rodoma nuo $nodig ciklų.';
  @override
  String get contractCheckPast =>
      'Šiems prietaisams jūsų sutartis tinka.';
  @override
  String get contractCheckNiet =>
      'Šiems prietaisams viena kaina būtų išėjusi pigiau.';
  @override
  String get contractCheckScope =>
      'Tik skalbimo mašinai, indaplovei ir džiovyklei. Kita jūsų elektra neskaičiuojama.';
  @override
  String get prijsEenVergelijk =>
      'Viena kaina visą dieną (palyginimui)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Pranešimas, kai atpinga';
  @override
  String get nuGoedkoopUitleg =>
      'Kai prasideda pigios valandos, o jūs dar nepažymėjote, kad prietaisas įjungtas.';
  @override
  String get nuGoedkoopTitel =>
      'Dabar pigu';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Geras metas: $apparaten. Pigu iki $tot.';
  @override
  String proefStartTitel(int dagen) =>
      "Išbandykite SunMoment nemokamai $dagen ${_plural(dagen, one: 'dieną', few: 'dienas', other: 'dienų')}";
  @override
  String proefStartUitleg(int dagen) =>
      "Bandomasis laikotarpis prasidės, kai bakstelėsite mygtuką, ir truks $dagen ${_plural(dagen, one: 'dieną', few: 'dienas', other: 'dienų')}. Po to nemokamas liks tik saulėčiausias šiandienos laikas.";
  @override
  String get proefStartDicht =>
      'Pasibaigus bandomajam laikotarpiui, tai bus užrakinta, kol įsigysite:';
  @override
  String proefStartPrijs(String prijs) =>
      'Pilna versija kainuoja $prijs – mokate vieną kartą, be prenumeratos.';
  @override
  String proefStartKnop(int dagen) =>
      "Išbandyti nemokamai $dagen ${_plural(dagen, one: 'dieną', few: 'dienas', other: 'dienų')}";
  @override
  String proefGestart(int dagen) =>
      "Bandomasis laikotarpis prasidėjo: viskas atvira $dagen ${_plural(dagen, one: 'dieną', few: 'dienas', other: 'dienų')}.";
  @override
  String proefUitlegVast(int dagen) =>
      "Bandomasis laikotarpis trunka $dagen ${_plural(dagen, one: 'dieną', few: 'dienas', other: 'dienų')} nuo dienos, kai jį pradėjote.";
  @override
  String get winkelWegIos =>
      'Šiuo metu nepavyksta pasiekti App Store. Atidarykite App Store, patikrinkite, ar esate prisijungę, ir bandykite dar kartą.';
  @override
  String get geenAankoopIos =>
      'Šioje Apple paskyroje pirkinio nerasta.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Paskutinį kartą savaime atnaujinta: $tijd. Retkarčiais atidarykite SunMoment, tada pranešimai bus tikslūs.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      '$tijd pranešimas dar neatėjo.';
  @override
  String get hulpIntroIos =>
      'Taip pranešimai ateis toliau:';
  @override
  List<String> get hulpStappenIos => const [
        'Retkarčiais atidarykite SunMoment. Tada programėlė paruošia pranešimus kelioms dienoms į priekį.',
        'Patikrinkite, ar pranešimai įjungti: Nustatymai → Pranešimai → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Įjunkite programų atnaujinimą fone: Nustatymai → Bendra → Programų atnaujinimas fone → SunMoment. Mažos galios režimas jį pristabdo.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Palaikykite pirštą ant tuščios pradžios ekrano vietos. Tada pridėkite SunMoment valdiklį.';
  @override
  String get vooruitTitel =>
      'Šiandien gali būti saulės';
  @override
  String get vooruitTekst =>
      'Orų prognozė sena. Atidarykite SunMoment ir pamatysite šiandienos planą.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'Per bandomąjį laikotarpį: ${[
        if (beurten > 0) '$beurten ${_plural(beurten, one: 'ciklas', few: 'ciklai', other: 'ciklų')}',
        if (tips > 0) '$tips ${_plural(tips, one: 'patarimas', few: 'patarimai', other: 'patarimų')}',
      ].join(' ir ')}, ${approxKwh(kwh)} sunaudota${geld == null ? '' : '. Tai jums sutaupė apie $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Dar ${approx(beurten)} ${_plural(beurten, one: 'ciklą', few: 'ciklus', other: 'ciklų')}, ir $prijs atsipirks.';
  @override
  String proefAlTerug(String prijs) =>
      'Apytiksliai tai jau daugiau nei $prijs – tiek kainuoja SunMoment.';
  @override
  String get terugverdiendTitel =>
      'SunMoment jau atsipirko (apytiksliai)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Nuo pradžios sutaupėte ${approx(bespaard)}. SunMoment kainavo $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Kaip tai veikia: programėlė parenka saulėčiausias dienas, maždaug 2 ar 3 per savaitę, ${timer ? 'ir pasako, kelioms valandoms nustatyti laikmatį' : 'ir pasako, kada įjungti prietaisą'}. Pilka diena? Tada ji pasako, ar verta palaukti.${knop ? ' Bakstelėkite „${timer ? timerGezet : gedaan}“, kai tai padarote; daugiau nieko nereikia atsiminti.' : ''}'
      : 'Kaip tai veikia: kasdien matote, ką šiandien galite padaryti, kad sutaupytumėte. Tai padarę, palieskite mygtuką: tada programėlė skaičiuoja, kiek sutaupote.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Šiandien pigi elektra' : 'Rytoj pigi elektra'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Laikas nesvarbus';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Akumuliatorius šįvakar ${approxPercent(pct)}' : 'Akumuliatorius rytoj vakare ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Su jūsų elektros kaina laikas nesvarbus. Todėl programėlė nesiunčia pranešimų.';
  @override
  String get ritmeElkeDag => 'Kasdien';
  @override
  String get panelenOngeveer => 'Maždaug kiek modulių?';
  @override
  String panelenGeschat(String panelen) =>
      'Tada programėlė skaičiuos: $panelen. Planas bus apytikslis.';
  @override
  String get meerDetails => 'Daugiau informacijos';
  @override
  String get meesteZon => 'daugiausia saulės';
  @override
  String get panelenVraag =>
      'Ar turite saulės modulius?';
  @override
  String get contractVraag =>
      'Kaip mokate už elektrą?';
  @override
  String get contractEen =>
      'Visą dieną ta pati kaina';
  @override
  String get contractVast =>
      'Pigiau nustatytomis valandomis';
  @override
  String get contractUur =>
      'Kiekvieną valandą ar 15 minučių kita kaina';
  @override
  String get contractHint =>
      'Pažiūrėkite į sąskaitą. Dvi ar daugiau skirtingų kainų už kWh: pigiau nustatytomis valandomis. Viena kaina arba dukart ta pati kaina: visą dieną ta pati kaina.';
  @override
  String get contractDk =>
      clockTexts('Beveik visi tinklo operatoriai nuo 17:00 iki 21:00 ima daugiau. Programėlė į tai atsižvelgia.');
  @override
  String get contractUurGeen =>
      "Programėlė negali parodyti valandinių kainų jūsų vietai. Žiūrėkite jas savo tiekėjo programėlėje.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Programėlė čia kol kas neberodo valandinių kainų: mums nebeleidžiama naudoti tų kainų. Žiūrėkite jas savo tiekėjo programėlėje.";
  @override
  String get welkeUren =>
      'Kurios valandos pigesnės?';
  @override
  String get eigenUren =>
      'Mano valandos';
  @override
  String get goedkoopVan =>
      'Pigu nuo';
  @override
  String get goedkoopTot =>
      'iki';
  @override
  String get weekendGoedkoop =>
      'Pigu visą savaitgalį';
  @override
  String get extraBlok =>
      'Dar vienas pigus laikotarpis';
  @override
  String get weekendEigenUren =>
      'Kitos pigios valandos savaitgalį';
  @override
  String get seizoenEigenUren =>
      'Kitos pigios valandos vasarą arba žiemą';
  @override
  String get seizoenUitleg =>
      'Pasirinkite mėnesius su kitomis valandomis. Kitais mėnesiais galioja valandos aukščiau.';
  @override
  String get seizoenMaanden =>
      'Kuriais mėnesiais?';
  @override
  String get seizoenGeenMaand =>
      'Pasirinkite bent vieną mėnesį. Be mėnesio šios valandos niekada negalioja.';
  @override
  String get seizoenWeekendVoorrang =>
      'Savaitgalį galioja tai, ką pasirinkote savaitgaliui, ir šiais mėnesiais.';
  @override
  String get nlVoorstel =>
      'Dažniausiai taip. Kai kuriuose regionuose kitaip: pažiūrėkite į sutartį.';
  @override
  String get prijzenVraag =>
      'Kiek kainuoja kWh? Galima palikti tuščią.';
  @override
  String get bandLaag =>
      'Nemokamai arba labai pigu';
  @override
  String get bandDal =>
      'Pigios valandos';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Dalis programos veikia pigiomis valandomis ($tijd).";
  @override
  String get bandMidden =>
      'Įprastos valandos';
  @override
  String get bandPiek =>
      'Brangios valandos';
  @override
  String get prijsPerKwh =>
      'Kaina už kWh';
  @override
  String get geenGoedkoopMoment =>
      'Šiandien pigaus laiko nebeliko.';
  @override
  String get heleDagGoedkoop =>
      'Šiandien visą dieną galioja jūsų mažesnis tarifas. Laikas nesvarbus.';
  @override
  String get eenPrijs =>
      'Visą dieną mokate tą pačią kainą. Tada laikas nesvarbus.';
  @override
  String get prijsUitnodiging =>
      'Įveskite savo kainas ir pamatysite, kiek sutaupote.';
  @override
  String get prijzenInvullen =>
      'Įvesti kainas';
  @override
  String get goedkoopTitel =>
      'Pigios valandos ir patarimai';
  @override
  String get goedkoopUitleg =>
      clockTexts('Palyginti su tos dienos vidutine kaina nuo 07:00 iki 22:00.');
  @override
  String get tipKop =>
      'Patarimas';
  @override
  String get tipWas30 =>
      'Skalbkite 30 °C temperatūroje, o ne 40 °C. Tada skalbyklė sunaudoja tik nuo trečdalio iki pusės elektros.';
  @override
  String get tipWasEco =>
      'Rinkitės programą eco 40-60. Ji vidutiniškai naudoja 25\u00A0% mažiau elektros nei medvilnės programa.';
  @override
  String get tipWasVol =>
      'Visada skalbkite pilnu būgnu.';
  @override
  String get tipVaatEco =>
      'Indaplovę nustatykite eco režimu. Tai sutaupo daugiau nei 25\u00A0% elektros.';
  @override
  String get tipVaatVol =>
      'Indaplovę įjunkite, tik kai ji visiškai pilna. Tada ji veiks rečiau: visada pilna, o ne trijų ketvirčių pilnumo, sutaupo beveik 20\u00A0% elektros.';
  @override
  String get tipVoorspoelen =>
      'Neskalaukite indų iš anksto karštu vandeniu.';
  @override
  String get tipLijn =>
      'Šiandien saulėta. Džiovinkite skalbinius lauke, o ne džiovyklėje.';
  @override
  String get tipWarmtepomp =>
      'Džiovyklė su šilumos siurbliu naudoja apie 70\u00A0% mažiau elektros nei įprasta.';
  @override
  String get doeIk =>
      'Taip darau';
  @override
  String get nietVoorMij =>
      'Ne man';
  @override
  String get tipGeteld =>
      'Užskaityta';
  @override
  String contractHintLand(String naam) =>
      'Sąskaitoje tai vadinama: $naam.';
  @override
  String bron(String b) =>
      'Šaltinis: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} pigiomis valandomis';
  @override
  String tipScheelt(String x) =>
      'Sutaupo ${approx(x)} kiekvieną kartą.';
  @override
  String goedkoopWeek(int n) =>
      'Šią savaitę $n× pigiomis valandomis';
  @override
  String tipsAantal(int n) =>
      'Įvykdyti patarimai: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Pigu: $uren${weekend ? ', visą savaitgalį' : ''}${zondag ? ', visą sekmadienį' : ''}${feestdagen ? ' ir švenčių dienomis' : ''}';
  @override
  String get huisNieuweCode =>
      'Sukurti naują susiejimo kodą';
  @override
  String get huisNieuweCodeVraag =>
      'Darykite tai, jei kodą turi kas nors, kas neturėtų matyti jūsų ciklų, pavyzdžiui, senas telefonas. Šis telefonas po to naudoja tik naują kodą. Paprašykite kitų namiškių greitai vieną kartą įvesti naują kodą: iki tol tas, kas turi seną kodą, vis dar mato, ką jie bendrina.';
  @override
  String get huisNieuweCodeKnop =>
      'Sukurti naują kodą';
  @override
  String get huisNieuweCodeGemaakt =>
      'Naujas kodas sukurtas. Nusiųskite jį kitiems namiškiams.';
  @override
  String get huisVerhuisd =>
      'Kažkas iš namiškių sukūrė naują kodą. Paprašykite naujo kodo ir įveskite jį žemiau.';
  @override
  String get huisOpnieuwKoppelen =>
      'Atkūrus atsarginę kopiją, šis telefonas nebėra susietas. Susiekite jį iš naujo.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Pranešimas suplanuotas $tijd.',
        DayNote.sent => 'Pranešimas išsiųstas $tijd.',
        DayNote.heldBack => '$tijd pranešimas dar neatėjo: Android jį sulaiko.',
        DayNote.off => 'Pranešimo nėra: rytinis pranešimas išjungtas.',
        DayNote.quiet => 'Pranešimo nėra: pranešimai pristabdyti.',
        DayNote.noForecast => 'Pranešimo nėra: dar nebuvo orų prognozės.',
        DayNote.trialOver => 'Pranešimo nėra: bandomasis laikotarpis baigėsi.',
        DayNote.trialNotStarted => 'Pranešimo nėra: bandomasis laikotarpis dar neprasidėjo.',
        DayNote.otherZone => 'Pranešimo nėra: telefonas buvo kitoje laiko juostoje.',
        DayNote.noGoodMoment => 'Pranešimo nėra: nebuvo gero saulėto laiko.',
        DayNote.rhythm => 'Pranešimo nėra: ši diena nėra tarp saulėčiausių jūsų dienų.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Pranešimo nėra: saulės tiek pat, kiek ankstesnėmis dienomis, apie kurias pranešimas jau buvo.',
        DayNote.notRun => 'Pranešimo nėra: programėlė negalėjo suplanuoti.',
      };
  @override
  String get meldingPerDag => 'Pagal dienas';
  @override
  String get checkAllesGoed => 'Šiame telefone pranešimui viskas paruošta.';
  @override
  String get fixMeldingen => 'Įjungti pranešimus';
  @override
  String get fixBatterij => 'Atidaryti akumuliatoriaus nustatymą';
  @override
  String fixUitleg(String merk) => 'Pagalba: $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} savo saulės energijos';
  @override
  String planScheelt(String money) => 'Šis planas jums sutaupys apie $money';
  @override
  String get overzichtTitel =>
      "Jūsų sutaupymas";
  @override
  String get dezeWeek => 'Šią savaitę';
  @override
  String get dezeMaand => 'Šį mėnesį';
  @override
  String get sindsBegin => 'Nuo pradžios';
  @override
  String waardVanaf(String money, int year) =>
      'Kai grynoji apskaita baigsis ($year m.), tiek pat savos saulės bus verta ${approx(money)}. Tai, ką darote iki tol, dar priklauso grynajai apskaitai.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Įvertis: kiek maždaug sunaudoja kiekvienas ciklas. Pinigai: papildoma jūsų saulės energija, padauginta iš to, kiek jos kWh vertesnė už parduotą.'
      : 'Įvertis: kiek maždaug sunaudoja kiekvienas ciklas.';
  @override
  String get overzichtSamen =>
      'Į savaitę ir mėnesį įskaičiuojami ir namiškiai. Nuo pradžios: tik jūsų ciklai.';
  @override
  String get voorwaarden => 'Sąlygos';
  @override
  String get koopGeldTerug =>
      "Nepatiko? Per 14 dienų nuo pirkimo galite atgauti pinigus.";
  @override
  String get ogVraag =>
      "Neprijungta prie elektros tinklo (namas, namelis, laivas, kemperis)";
  @override
  String get ogVraagUitleg =>
      'Nameliui, laivui, kemperiui ar namui, kur yra tik moduliai ir akumuliatorius. Programėlė tada skaičiuoja kWh ir akumuliatoriumi, ne pinigais.';
  @override
  String get ogTitel =>
      'Autonominė sistema ir akumuliatorius';
  @override
  String ogKort(String kwh, int pct) =>
      'Akumuliatorius $kwh\u00A0kWh, naudojama ${percent(pct)}';
  @override
  String get ogBatterijKwh =>
      'Koks jūsų akumuliatoriaus dydis?';
  @override
  String get ogBatterijKwhHint =>
      'Voltai × Ah ÷ 1000. Pavyzdžiui, 12\u00A0V × 200\u00A0Ah = 2,4 kWh.';
  @override
  String get ogSoort =>
      'Akumuliatoriaus tipas';
  @override
  String get ogLithium =>
      'Ličio (LiFePO4)';
  @override
  String get ogLood =>
      'Švino rūgšties, AGM arba gelio';
  @override
  String ogBruikbaar(int pct) =>
      'Naudojate ne daugiau kaip ${percent(pct)} akumuliatoriaus';
  @override
  String get ogBruikbaarUitleg =>
      'Švino akumuliatorius tarnauja daug trumpiau, jei jį iškraunate daugiau nei per pusę. Jis dėvisi ir tada, kai ilgai nebūna visiškai įkrautas. Todėl kartais įkraukite jį iki galo.';
  @override
  String get ogVerbruik =>
      'Suvartojimas per dieną be didelių prietaisų';
  @override
  String get ogVerbruikUitleg =>
      'Šaldytuvas, šviesos, siurblys, įkrovimas ir pats jūsų inverteris. Ne skalbimo mašina: ją planuoja programėlė.';
  @override
  String get ogSchatten =>
      'Padėkite įvertinti';
  @override
  String ogApparaat(int n) =>
      'Prietaisas $n';
  @override
  String get ogWatt =>
      'Vatai';
  @override
  String get ogUren =>
      'Valandos per dieną';
  @override
  String ogSchatting(String kwh) =>
      'Iš viso ${approxKwh(kwh)} per dieną';
  @override
  String get ogOmvormer =>
      'Kiek vatų gali duoti jūsų inverteris?';
  @override
  String get ogOmvormerUitleg =>
      'Tai nurodyta ant duomenų lentelės. Palikite tuščią, jei nežinote.';
  @override
  String get ogWaarschuw =>
      'Įspėti mane iš vakaro, jei elektros bus mažai';
  @override
  String get ogKaartTitel =>
      'Jūsų akumuliatorius';
  @override
  String ogNu(int pct) =>
      'Dabar ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Šįvakar ${approxPercent(pct)}' : 'Rytoj vakare ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Šiandien lieka: ${approxKwh(kwh)} skalbiniams.' : 'Rytoj lieka: ${approxKwh(kwh)} skalbiniams.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Šiandien užteks nuolatiniam suvartojimui, dideliems prietaisams liks mažai.' : 'Rytoj užteks nuolatiniam suvartojimui, dideliems prietaisams liks mažai.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Šiandien trūks: taupykite arba suplanuokite generatorių.' : 'Rytoj trūks: taupykite arba suplanuokite generatorių.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Elektros bus mažai nuo: ${weekdagLang(weekday)}. Geriau skalbkite anksčiau.';
  @override
  String get ogGeschat =>
      'Įvertis: programėlė nežino, kiek įkrautas jūsų akumuliatorius.';
  @override
  String get ogStandKnop =>
      'Kiek jis įkrautas dabar?';
  @override
  String get ogStandVraag =>
      'Kiek jūsų akumuliatorius įkrautas dabar?';
  @override
  String get ogStandUitleg =>
      'Pažiūrėkite į akumuliatoriaus monitorių ar inverterį.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Šiandien netelpa į akumuliatorių: $names.' : 'Rytoj netelpa į akumuliatorių: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Per galingas jūsų inverteriui: $names.';
  @override
  String get ogKoudeWas =>
      "Skalbiant šaltai vanduo nešildomas ir reikia daug mažiau elektros.";
  @override
  String get ogMeldingTitel =>
      'Rytoj elektros bus mažai';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Jūsų akumuliatorius rytoj apie $tijd tikriausiai išsikraus. Taupykite elektrą arba pasiruoškite įjungti generatorių.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Jūsų akumuliatorius rytoj tikriausiai išsikraus. Taupykite elektrą arba pasiruoškite įjungti generatorių.' : 'Jūsų akumuliatorius rytoj išsikraus iki ${approxPercent(pct)}. Taupykite elektrą.';
  @override
  String get prijsKop => 'Dinaminė sutartis';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Pigiausias laikas${nacht ? ' (naktį)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Elektra ${isToday ? 'šiandien' : 'rytoj'} $venster brangi.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Biržos kaina ${isToday ? "šiandien" : "rytoj"} nuo $van iki $tot žemiau nulio. Tada elektra pigiausia per dieną. Ką vis tiek reikia įjungti, įjunkite tada.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Biržos kaina dabar neigiama, iki $tot. Dabar elektra pigiausia per dieną. Ką vis tiek reikia įjungti, įjunkite dabar.";
  @override
  String get prijsBron =>
      'Biržos kainos (dinaminė sutartis): Energinet (www.energidataservice.dk), CC BY 4.0. Programėlė jas surikiuoja kiekvienai dienai.';
  @override
  String get schattingLabel =>
      "Įvertis";
  @override
  String get schattingLabelUitleg =>
      "Įvertis, ne biržos kaina. Bakstelėkite, kad pamatytumėte paaiškinimą.";
  @override
  String get schattingUitlegTitel =>
      "Kaip darome šį įvertį";
  @override
  String get schattingKopEigen =>
      "Mūsų pačių skaičiavimas";
  @override
  String get schattingKopHoe =>
      "Kaip skaičiuojame";
  @override
  String get schattingKopGoed =>
      "Koks tikslus įvertis?";
  @override
  String get schattingKopBronnen =>
      "Šaltiniai";
  @override
  String get schattingKopNiet =>
      "Ko nenaudojame";
  @override
  String get schattingEigen =>
      "Valandinės kainos programėlėje yra įvertis, kurį SunMoment daro pati. Tai ne tikroji biržos kaina, o tikroji kaina gali skirtis. Todėl prie įverčio nematote sumos, kiek jums kainuoja kWh.";
  @override
  String get schattingMethodeNu =>
      "Elektros birža kasdien skelbia rytojaus valandines kainas. Programėlė neturi šių kainų jūsų šaliai, todėl apskaičiuojame jas patys. Pradedame nuo kaimyninių šalių biržos kainų, kurias Energinet skelbia su atvira licencija, ir jas pakoreguojame pagal Vokietijos ir Danijos vėjo, saulės bei elektros vartojimo prognozes.";
  @override
  String get schattingMethodeVooruit =>
      "Dienoms, kurios dar neturi kainos, skaičiuojame į priekį. Žiūrime tik į tikras paskutinių dienų kainas toje zonoje ir į dieną bei valandą. Orų prognozių čia nenaudojame. Kuo toliau į priekį, tuo mažiau tikra.";
  @override
  String schattingFout(String cent) =>
      "Vidutiniškai įvertis nuo tikrosios kainos skyrėsi maždaug $cent cento už kWh.";
  @override
  String schattingTop3(int n) =>
      "Žiūrint į 3 pigiausias dienos valandas, įvertis vidutiniškai atspėjo $n iš 10 tų valandų.";
  @override
  String schattingBand(int n) =>
      "Kartais matote intervalą: „tikriausiai tarp … ir …“. $n atvejais iš 10 tikroji kaina buvo šiame intervale.";
  @override
  String get schattingNietTeMeten =>
      "Pačiai jūsų šaliai to išmatuoti negalime, nes neturime tikrosios kainos. Todėl matuojame panašiose srityse, kurių tikrąją kainą žinome. Jūsų šalyje įvertis gali labiau skirtis.";
  @override
  String get schattingAchterafGemeten =>
      "Tai matuojame vėliau palygindami įvertį su tikrąja kaina.";
  @override
  String schattingGemetenOp(String waar) =>
      "Išmatuota: $waar.";
  @override
  String get schattingZekerHoog =>
      "Patikimumas: aukštas.";
  @override
  String get schattingZekerMiddel =>
      "Patikimumas: vidutinis. Naudokite įvertį kaip kryptį, ne kaip pažadą.";
  @override
  String get schattingZekerLaag =>
      "Patikimumas: žemas. Naudokite įvertį tik kaip apytikslę kryptį.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Šie skaičiai atnaujinti ${datumEind(datum)}";
  @override
  String get schattingBronnenUitleg =>
      "Įvertis yra mūsų pačių darbas, padarytas iš atvirų duomenų. Šiuos duomenis apdorojome. Duomenų autoriai įverčio nei padarė, nei patvirtino.";
  @override
  String get schattingNiet =>
      "Apie jus niekas nesiunčiama: programėlė atsisiunčia tik jūsų kainų zonos failą, kuris ten visiems vienodas. Kaip ir per kiekvieną užklausą, serveris mato jūsų IP adresą (žr. privatumo pranešimą). Nenaudojame jokių mokamų biržos duomenų, tik atvirus duomenis su licencija arba su raštišku leidimu.";
  @override
  String get schattingTwijfel =>
      "Abejojate? Pažiūrėkite savo tiekėjo programėlėje: ten nurodyta tikroji jūsų kaina.";
  @override
  String get schattingWebsite =>
      "Daugiau paaiškinimų mūsų svetainėje";
  @override
  String get schattingNietBeschikbaar =>
      "Jūsų sričiai dabar nėra valandinės kainos įverčio. Tada programėlė nenaudoja valandinių kainų.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "Panašiose į jūsų zonose įvertis nuo tikrosios biržos kainos vidutiniškai skyrėsi maždaug $cent cento už kWh.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Kurios valandos bus pigiausios, sunku pasakyti keliomis dienomis į priekį. Iš 3 pigiausių dienos valandų įvertis vidutiniškai atspėjo tik $n iš 10, maždaug taip pat dažnai kaip tiesiog žiūrint į praėjusią savaitę. Įvertis daugiausia parodo, ar diena bus pigi, ar brangi.";
  @override
  String get schattingAchtervoegsel =>
      " (įvertis)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Naujojoje Zelandijoje valandinės kainos paskelbiamos tik tą pačią dieną, paprastai per priešpietį.";
  @override
  String get prijsBronNz =>
      "Valandinės kainos Naujojoje Zelandijoje: Electricity Authority prognozė, CC BY 4.0. Programėlė jas surikiuoja pagal dieną.";
  @override
  String prijsBronPse(String dag) =>
      "Valandinės kainos Lenkijoje: RCE, PSE S.A. (raporty.pse.pl), gauta $dag. Programėlė apdorojo duomenis ir juos surikiuoja pagal dieną.";
  @override
  String get prijsOntarioRpp =>
      "Dauguma Ontarijo namų ūkių moka fiksuotą tarifą pagal paros laiką. Rinkitės tai tik tada, jei jūsų elektros kaina kas valandą kinta kartu su rinka.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Tikėtina pigu${nacht ? ' (naktį)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Numatoma didmeninė kaina ${isToday ? "šiandien" : "rytoj"} nuo $van iki $tot žemiau nulio. Tada elektra greičiausiai pigiausia per dieną. Ką vis tiek reikia įjungti, įjunkite tada.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Numatoma didmeninė kaina dabar neigiama, iki $tot. Dabar elektra greičiausiai pigiausia per dieną. Ką vis tiek reikia įjungti, įjunkite dabar.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Numatoma didmeninė kaina ciklo metu: vidutiniškai $prijs už kWh. Įprastu metu ($van–$tot) tą dieną: vidutiniškai $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Numatoma didmeninė kaina žemiau 0: $venster";
  @override
  String get prijsBronIeso =>
      "Valandinės kainos Ontarijuje: IESO. © Independent Electricity System Operator; žr. naudojimo sąlygas svetainėje www.ieso.ca. Programėlė jas surikiuoja pagal dieną.";
  @override
  String get prijsSchattingBron =>
      'Apskaičiuotos valandinės kainos: mūsų pačių įvertis, ne biržos kaina. Sudaryta iš kaimyninių šalių biržos kainų (Šaltinis: Energinet, www.energidataservice.dk) ir Vokietijos prognozių (Šaltinis: Bundesnetzagentur | SMARD.de), CC BY 4.0, apdorota. Tikroji kaina gali skirtis.';
  @override
  String get prijsBronAemo =>
      'Biržos kainos (dinaminė sutartis) Australijoje. Šaltinis: AEMO. Programėlė jas surikiuoja kiekvienai dienai.';
  @override
  String tariefBedoelJe(String amount) =>
      'Tai per daug už 1 kWh. Gal turite omenyje $amount?';
  @override
  String get tariefTitel =>
      'Jūsų elektros kaina';
  @override
  String get tariefPrijsKort =>
      'Elektros kaina už kWh';
  @override
  String get tariefPrijsVraag =>
      'Kiek mokate už kWh? Su mokesčiais ir PVM. Tai nurodyta sąskaitoje.';
  @override
  String get tariefTerugKort =>
      'Atlygis už atiduotą kWh';
  @override
  String get tariefTerugVraag =>
      'Kiek gaunate už kiekvieną į tinklą atiduotą kWh? Jei nieko negaunate, įrašykite 0.';
  @override
  String get tariefSaldeerVraag =>
      'Turiu grynąją apskaitą / mano skaitiklis sukasi atgal';
  @override
  String get tariefSaldeerUitleg =>
      'Į tinklą atiduota elektra įskaitoma į iš tinklo paimtą elektrą.';
  @override
  String get tariefSaldeerTot =>
      'Iki kurių metų pabaigos?';
  @override
  String get tariefWeetNiet =>
      'Nežinau';
  @override
  String get btwFout =>
      "Įveskite procentą nuo 0 iki 50, pavyzdžiui, 21 arba 9,5.";
  @override
  String get tariefFout =>
      'Įrašykite sumą už kWh, su kableliu arba tašku.';
  @override
  String tariefSchatting(String gap) =>
      'Įvertis jūsų šaliai: pačių suvartota kWh vertesnė apie $gap nei atiduota į tinklą.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Vis dėlto gaunate atlygį už atiduotą elektrą? Tada įrašykite savo tarifą.';
  @override
  String get tariefUitnodiging =>
      'Įrašykite elektros kainą ir pamatysite, ką tai duoda.';
  @override
  String get tariefInvullen =>
      'Įrašyti elektros kainą';
  @override
  String get metJouwTarief =>
      'pagal jūsų tarifą';
  @override
  String get tariefSaldeert =>
      'Kol turite grynąją apskaitą, tinkamas laikas sąskaitoje sutaupo mažai.';
  @override
  String get tariefGeenVerschil =>
      'Pagal jūsų tarifą pačių suvartota elektra nėra vertesnė už atiduotą. Tinkamas laikas tada duoda mažai.';
  @override
  String maandBespaard(String money) =>
      'Tai sutaupė ${approx(money)}';
  @override
  String get tariefWissen =>
      'Išvalyti';
  @override
  String maandNaam(int month) => const [
        'sausis', 'vasaris', 'kovas', 'balandis', 'gegužė', 'birželis',
        'liepa', 'rugpjūtis', 'rugsėjis', 'spalis', 'lapkritis', 'gruodis'
      ][month - 1];

  /// The month before a day number: "lapkričio 9 d.".
  String _maandDatum(int month) => const [
        'sausio', 'vasario', 'kovo', 'balandžio', 'gegužės', 'birželio',
        'liepos', 'rugpjūčio', 'rugsėjo', 'spalio', 'lapkričio', 'gruodžio'
      ][month - 1];

  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)}: savo saulės energija';
  }

  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Kartu: ' : ''}$runs× savo saulės energija, '
      'per $days ${_plural(days, one: 'dieną', few: 'dienas', other: 'dienų')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Apie $kwh\u00A0kWh suvartota geru laiku (įvertis)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Kartu: šią' : 'Šią'} savaitę $runs× savo saulės energija, '
      'per $days ${_plural(days, one: 'dieną', few: 'dienas', other: 'dienų')}';
  @override
  String get kaartSluiten => 'Uždaryti';
  @override
  String datumKort(DateTime d) => '${const [
        'saus.', 'vas.', 'kov.', 'bal.', 'geg.', 'birž.', 'liep.', 'rugp.',
        'rugs.', 'spal.', 'lapkr.', 'gruod.'
      ][d.month - 1]} ${d.day} d.';
  @override
  String datumMetDag(DateTime d) =>
      '${datumKort(d)} (${weekdagKort(d.weekday)})';
  @override
  String get pauze3Dagen => '3 dienos';
  @override
  String get pauzeWeek => '1 savaitė';
  @override
  String get pauze2Weken => '2 savaitės';
  @override
  String get pauzeDatum => 'Pasirinkti datą…';
  @override
  String pauzeTot(String datum) => 'Pristabdyta iki $datum imtinai';
  @override
  String pauzeKort(String datum) => 'pristabdyta iki $datum imtinai';
  @override
  String pauzeVandaag(String datum) => 'Pranešimai pristabdyti iki $datum imtinai';
  @override
  String pauzeCheck(String datum) =>
      'Jūsų pranešimai pristabdyti iki $datum imtinai.';
  @override
  String get pauzeWeerAan => 'Vėl įjungti';
  @override
  String get snelMorgenKort => 'Rytoj';
  @override
  String get snelMorgenLang => 'Rytojaus planas';
  @override
  String get snelDelenKort => 'Bendrinti';
  @override
  String get snelDelenLang => 'Bendrinti planą';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Tiek saulės jūsų balkono saulės elektrinė negavo nuo ${_maandDatum(d.month)} ${d.day} d.'
      : 'Tiek saulės jūsų stogas negavo nuo ${_maandDatum(d.month)} ${d.day} d.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Tiek saulės jūsų balkono saulės elektrinė negavo jau $maanden '
          '${_plural(maanden, one: 'mėnesį', few: 'mėnesius', other: 'mėnesių')}.'
      : 'Tiek saulės jūsų stogas negavo jau $maanden '
      '${_plural(maanden, one: 'mėnesį', few: 'mėnesius', other: 'mėnesių')}.';
  @override
  String get perWeekKop => 'Per savaitę';
  @override
  String get perWeekGeleerd => 'Taip dažnai juos įjungdavote.';
  @override
  String get kloptGisteren => 'Ar vakarykštė prognozė buvo tiksli?';
  @override
  String get weetJePrecies => 'Žinote tikslų skaičių? Įveskite kWh';
  @override
  String get nietPerWeek => 'niekada';
  @override
  String zetTimerOp(String uren) => 'Nustatykite $uren laikmatyje';
  @override
  String klaarRondZin(String tijd) => 'Baigs apie $tijd.';
  @override
  String startZelfRond(String tijd) => 'Įsijungs savaime apie $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Nustatykite ${_plural(n, one: 'laikmatį', few: 'laikmačius', other: 'laikmačius')} '
      '${vanaf == null ? 'rytoj ryte' : 'rytoj, nuo $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      '${isToday ? 'Šiandienos' : 'Rytojaus'} planas';
  @override
  String get kiesEerstTimer => 'Pirmiausia pasirinkite laikmatį';
  @override
  String voorstelLabel(String namen) => 'siūloma: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Išsaugota. Dar $n ${_plural(n, one: 'diena', few: 'dienos', other: 'dienų')}, ir prognozė prisitaikys prie jūsų modulių.';
  @override
  String get opbrengstLeert =>
      'Išsaugota. Prognozė prisitaiko prie jūsų modulių.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Programėlė dabar tikisi ${percent(pct)} ${lager ? 'mažiau' : 'daugiau'}. '
      'To išmoko iš jūsų įvestų duomenų ($dagen ${_plural(dagen, one: 'diena', few: 'dienos', other: 'dienų')}).';
  // begin il
  @override
  String get ilTitel =>
      'Mokytis iš jūsų inverterio';
  @override
  String get ilUitleg =>
      'Vakare programėlė nuskaito, kiek elektros jūsų moduliai tą dieną pagamino. Taip prognozė vis geriau atitinka jūsų stogą. Įrenginys turi matuoti visus jūsų modulius.';
  @override
  String get ilWacht =>
      'Dar neišmatuota nė viena visa diena. Atidarykite programėlę du vakarus iš eilės, po saulėlydžio ir namuose.';
  @override
  String ilControle(int n) =>
      'Išmatuota dienų: $n iš 5. Po to programėlė iš jų mokosi.';
  @override
  String ilAnders(String paneel) =>
      'Matavimas labai skiriasi nuo to, ko tikisi programėlė. Todėl programėlė iš jo nesimoko. Ar įrenginys matuoja visus jūsų modulius? Ar jūsų duomenys skiltyje „$paneel“ teisingi?';
  @override
  String ilLeert(int n) =>
      'Programėlė mokosi iš jūsų modulių. Išmatuota dienų: $n.';
  @override
  String get ilWeg =>
      'Išmatuotos dienos pašalintos. Tai, ką įvedėte patys, lieka.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Programėlė dabar tikisi ${percent(pct)} ${lager ? 'mažiau' : 'daugiau'}. To išmoko iš jūsų išmatuotos gamybos.';
  @override
  String get ilFactorGoed =>
      'Prognozė atitinka jūsų išmatuotą gamybą.';
  @override
  String ilMarge(int pct) =>
      '4 dienas iš 5 jūsų moduliai pagamino ne daugiau kaip ${percent(pct)} daugiau ar mažiau, nei tikėtasi.';
  @override
  String ilWaakhond(String titel) =>
      'Ar „$titel“ įjungta? Tada skaičiuojama ir tai, ką išmatuoja pati programėlė. Pirmenybė teikiama tam, ką įvedate patys.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Prognozė atitinka tai, ką įvedėte ($dagen ${_plural(dagen, one: 'diena', few: 'dienos', other: 'dienų')}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Išnaudokite ${isToday ? 'šiandieną' : 'rytojų'}: po to greičiausiai '
      '${switch (n) { 2 => 'dvi dienos', 3 => 'trys dienos', _ => 'kelios dienos' }} '
      'su daug mažiau saulės.';
  @override
  String get grijsNa => ' Kitomis dienomis mažiau saulės.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Per savaitę: $lijst.${geleerd ? ' Taip dažnai juos įjungdavote.' : ''}';
  @override
  String get voorstelAanpassen => 'Keisti';
  @override
  String get hoeVaakPerWeek => 'Kaip dažnai per savaitę veikia kiekvienas prietaisas?';
  @override
  String get geenVoorstel => 'Be pasiūlymo';
  @override
  String heroTimerNu(String namen) => 'Nustatykite laikmatį dabar: $namen';
  @override
  String heroAanNu(String namen) => 'Įjunkite dabar: $namen';
  @override
  String get statusTimerNu => 'Nustatykite laikmatį dabar';
  @override
  String get statusAanNu => 'Įjunkite dabar';
  @override
  String get timerGezet => 'Laikmatis nustatytas';
  @override
  String timerGezetRond(String tijd) =>
      'Laikmatis nustatytas · pradžia apie $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => '$apparaat: laikmatis nustatytas';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Tikėtina ${isToday ? 'šiandien' : 'rytoj'}: ${approxKwh(kwh)} iš jūsų stogo';
  @override
  String get koopGratis => 'Lieka nemokama: saulėčiausias šiandienos laikas.';
  @override
  String get koopOok => 'Įsigiję vieną kartą, dar gausite:';
  @override
  List<String> get koopPunten => const [
        'Jūsų planą su laikmačio nustatymais',
        'Pranešimus',
        'Rytojų ir artimiausias dienas',
        'Valdiklį',
        'Automobilį ir vandens šildytuvą',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat: įjungta';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Užfiksuota.'
          : '${actieAangezet(apparaat)}. Užfiksuota.';
  @override
  String aangezetOm(String tijd) => 'Įjungta $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat: įjungta';
  @override
  String get opbrengstFout => 'Įveskite skaičių, pavyzdžiui, 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Vakar programėlė tikėjosi $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Tai daugiau, nei jūsų moduliai gali duoti per dieną. Ar parašyta Wh? Tada padalykite iš 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Laikas rodomas pagal vietovės $plaats laiką. Pranešimai pristabdyti, kol telefonas yra kitoje laiko juostoje.';
  @override
  String zonweekBespaard(String money) => 'Sutaupyta nuo pradžios: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Nuo $year m. tai sutaupys apie $money';
  @override
  String get waakhond => 'Gamybos sargas';
  @override
  String get waakhondUnknown =>
      'Kol kas per mažai duomenų. Retkarčiais įveskite dienos gamybą, ir programėlė stebės, ar jūsų moduliai duoda tiek, kiek turėtų.';
  @override
  String waakhondHealthy(int pct) =>
      'Jūsų moduliai duoda apie ${percent(pct)} to, ko tikisi programėlė. Atrodo gerai.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Jūsų moduliai duoda apie ${percent(pct)} to, ko tikisi programėlė: šiek tiek mažiau nei įprastai. Stebėkite (šešėlis, nešvarumai?).';
  @override
  String waakhondCheck(int pct) =>
      'Jau kurį laiką jūsų moduliai duoda tik apie ${percent(pct)} to, ko tikisi programėlė. Patikrinkite elektrinę: pažiūrėkite inverterio programėlėje ir skambinkite montuotojui, kol galioja garantija.';
  @override
  String get voerOpbrengstIn => 'Įveskite vakarykštę gamybą';
  @override
  String get opbrengstVraag =>
      'Kiek kWh vakar rodė jūsų inverterio programėlė?';
  @override
  String get opbrengstVeld => 'Vakarykštė gamyba';
  @override
  String get waakhondUitlegTitel => 'Ką daro sargas?';
  @override
  String get waakhondUitleg =>
      'Kasdien programėlė apskaičiuoja, kiek elektros turėtų pagaminti jūsų moduliai.\n\nRetkarčiais įveskite, ką rodo inverterio programėlė. Tada sargas palygina šiuos du skaičius. Skaičiuojamos tik dienos, kai pakanka saulės.\n\nKai įvesite bent 5 tokias dienas, sargas palygina jūsų vėliausiai įvestų dienų (ne daugiau kaip 20) vidurkį su tuo, ko buvo tikimasi. Rezultatą matote čia, ekrane Šiandien. Jei jis aiškiai per mažas, gali būti kas nors negerai: vis atsijungiantis inverteris, sugedęs modulis, nešvarumai ar naujas šešėlis.\n\nTai, ką įvedate, programėlė taip pat naudoja prognozei pritaikyti. Didžiausią svorį turi naujausios dienos.\n\nJei nieko neįvesite, sargas nieko nedaro.';
  @override
  String get begrepen => 'Supratau';
  @override
  String get opslaan => 'Išsaugoti';
  @override
  String get annuleren => 'Atšaukti';
  @override
  String get opbrengstBedankt => 'Išsaugota. Sargas tuo pasirūpins.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Šiandien' : 'Rytoj';
    final dayLower = isToday ? 'šiandien' : 'rytoj';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ${approxPercent(pct)} mažiau dėl karščio ant balkono saulės elektrinės (įvertis).'
          : '$day ${approxPercent(pct)} mažiau dėl karščio ant stogo (įvertis).',
      ExplanationKind.heavyClouds =>
        'Tankūs debesys $dayLower: jūsų moduliai duos mažai.',
      ExplanationKind.mixedClouds =>
        '$day greičiausiai su pragiedruliais: saulė tai pasirodys, tai pasislėps.',
      ExplanationKind.evenGrey =>
        '$day greičiausiai tolygiai pilka (rūkas ar plonas debesų sluoksnis): moduliai visą dieną gamins mažiau.',
      ExplanationKind.clearCool =>
        'Giedra ir pakankamai vėsu – puikios sąlygos jūsų moduliams.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: giedra, bet šiuo metų laiku saulė per žemai jūsų balkono saulės elektrinei.'
          : '$day: giedra, bet šiuo metų laiku saulė per žemai jūsų stogui.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Šiandien saulėta' : 'Šiandien iš dalies saulėta'}: $window';
  @override
  String get tikVoorPlan => ' Palieskite, kad matytumėte visą planą.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Rytoj saulėta' : 'Rytoj iš dalies saulėta'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: nustatykite $uren laikmatyje šįvakar. Tada baigs rytoj apie $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: nustatykite $uren laikmatyje šįvakar. Tada įsijungs rytoj apie $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: šįvakar nustatykite pabaigos laiką $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: įjunkite rytoj $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: laikmačiui dar per toli – nustatykite jį rytoj ryte.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: laikmačiui dar per toli – nustatykite jį nuo $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Šiandien mažai saulės' : 'Rytoj mažai saulės';
  @override
  String get widgetOud => 'Atidarykite SunMoment ir gaukite naują planą';
  @override
  String widgetBijgewerkt(String tijd) => 'atnaujinta $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'atnaujinta ${opDag(weekday)} $tijd';
  @override
  String get widgetPinTitel => 'Pridėkite SunMoment prie pradžios ekrano';
  @override
  String get widgetPinUitleg =>
      'Matykite šiandienos planą neatidarę programėlės.';
  @override
  String get widgetPinKnop => 'Pridėti valdiklį';
  @override
  String get nietNu => 'Ne dabar';

  @override
  String get feedbackTitel => 'Atsiliepimai ir pagalba';
  @override
  String get feedbackRij => 'Parašykite mums žinutę';
  @override
  String feedbackNaar(String email) => 'Mūsų el. pašto adresas: $email';
  @override
  String get feedbackUitleg =>
      'Kažkas neveikia arba turite idėją? Žinutė siunčiama per jūsų pačių el. pašto ar pokalbių programėlę. Galite rašyti lietuviškai.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
        FeedbackKind.fout => 'Kažkas neveikia',
        FeedbackKind.zin => feedbackZin,
        FeedbackKind.idee => 'Idėja',
        FeedbackKind.melding => 'Negaunu pranešimo',
        FeedbackKind.anders => 'Kita',
      };
  @override
  String get feedbackBericht => 'Jūsų žinutė';
  @override
  String get feedbackTechInfo => 'Pridėti techninę informaciją';
  @override
  String get feedbackTechUitleg =>
      'Padeda ištaisyti problemas. Be vardo ir adreso, bet su jūsų vieta ir nustatymais: žemiau matote, kas tiksliai pridedama. Tačiau jūsų pašto programėlė išsiunčia jūsų el. pašto adresą.';
  @override
  String get feedbackVersturen => 'Siųsti';
  @override
  String get feedbackKopieer => 'Kopijuoti';
  @override
  String get feedbackGekopieerd =>
      'Nukopijuota. Įklijuokite į laišką ar žinutę.';
  @override
  String get feedbackGeenApp =>
      'Nerasta programėlės, kuria būtų galima išsiųsti. Tekstas nukopijuotas; įklijuokite jį į laišką ar žinutę.';
  @override
  String get feedbackGeenAppVraag =>
      'Nerasta programėlės išsiųsti. Nukopijuoti tekstą, kad patys įklijuotumėte jį į laišką ar žinutę?';
  @override
  String get techInfoKop => 'Techninė informacija (galite ištrinti)';
  @override
  String get beoordeel => 'Įvertinti SunMoment';
  @override
  String get checkTitel => 'Pranešimų patikra';
  @override
  String checkToestemming(bool ok) => ok
      ? 'SunMoment pranešimai įjungti'
      : 'SunMoment pranešimai išjungti';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'Kategorija „$naam“ įjungta'
      : 'Kategorija „$naam“ išjungta Android nustatymuose';
  @override
  String get checkBatterijOfStop =>
      "Akumuliatoriaus taupymas gali blokuoti pranešimą. O gal priverstinai sustabdėte SunMoment telefono nustatymuose? Tada suplanuoti pranešimai dingsta, kol vėl atidarysite programėlę.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Akumuliatorius: neribojama'
      : 'Akumuliatoriaus taupymas gali blokuoti pranešimą';
  @override
  String checkGepland(bool ok) => ok
      ? 'Kitas rytinis pranešimas suplanuotas'
      : 'Rytinis pranešimas nesuplanuotas. Tai normalu, kai mažai saulės arba kai ši diena nėra tarp saulėčiausių jūsų dienų.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Programėlė dar nė karto neatsinaujino savaime. Tai įvyks per parą.'
      : 'Paskutinį kartą savaime atnaujinta: $tijd';
  @override
  String get openAppInstellingen => 'Atidaryti programėlės nustatymus';

  @override
  String weetjesTitel(Country c) => 'Naudinga žinoti';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Įjunkite prietaisus vieną po kito', 'Skalbimo mašinos ir indaplovės daugiausia elektros naudoja kaitindamos vandenį. Vieną po kito – daugiau tilps į jūsų saulės energiją.');
  static const _weetje2 = ('Namų baterija: pirmiausia paskaičiuokite', 'Baterija dažnai atsiperka tik po daugelio metų. Paskaičiuokite pagal savo suvartojimą.');
  static const _weetje3 = ('Džiovyklę įjunkite tik tada, kai kas nors yra namie', 'Saugos ekspertai pataria neįjungti džiovyklės, kai niekas nėra namie. Patalpoje, kur ji stovi, įrenkite dūmų detektorių.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
        Country.nl => const [
            (
              'Grynoji apskaita baigiasi iš karto 2027 m. sausio 1 d.',
              'Jokio laipsniško mažinimo nėra. Nuo tada pačių suvartota elektra daug vertesnė nei į tinklą atiduota.',
            ),
            (
              'Fiksuotos kainos sutartis paprastai grynosios apskaitos neišsaugo',
              'Nuo 2027 m. už visą elektrą iš tinklo mokate energijos mokestį ir PVM, taip pat ir pagal fiksuotos kainos sutartį. Tik jei jūsų sutartis pažodžiui žada grynąją apskaitą, gali būti kitaip. Perskaitykite ją.',
            ),
            (
              'Nuo 2027 m.: pačių suvartota elektra verta apie 0,22⁠–⁠0,30 € už kWh',
              'Pagal daugumą fiksuotos kainos sutarčių už į tinklą atiduotą elektrą grynąja verte gaunama beveik nieko: nuo 0 iki 3 centų už kWh.',
            ),
            (
              'Neišjunkite savo modulių',
              'Su fiksuotos kainos sutartimi tai neapsimoka. Tik su dinamine sutartimi, kai kainos neigiamos, tai gali turėti prasmę.',
            ),
            (
              'Namų baterija paprastai (dar) neatsiperka',
              'Ji dažnai tarnauja apie 10 metų, bet atsipirkti gali užtrukti 15 metų ar ilgiau. Subsidijos nėra.',
            ),
            _weetje1,
            // Weetjes editor (Netherlands), research of 27 November 2026:
            // sources in weetjes_bronnen.dart.
            (
              'Tinklas labiausiai apkrautas nuo 16:00 iki 21:00',
              'Vyriausybė prašo šiomis valandomis naudoti mažiau elektros. Šviesa, nešiojamasis kompiuteris, televizorius ir maisto gaminimas tada netrukdo.',
            ),
            (
              'Moduliai ant stogo: dažniausiai be leidimo',
              'Moduliai turi būti tokio pat nuolydžio kaip stogas. Kartais leidimo vis tiek reikia, pvz., jei vietos planas to neleidžia. Jūsų savivaldybė žino.',
            ),
            (
              'Užregistruokite savo saulės modulius',
              'Tai privaloma pagal įstatymą ir daroma per energieleveren.nl. Tinklo operatoriui ši informacija reikalinga.',
            ),
            (
              'Užregistruokite ir namų bateriją',
              'Ar jūsų baterija prijungta prie tinklo ir jos galia 0,8\u00A0kW ar daugiau? Tada patys ją užregistruokite per energieleveren.nl.',
            ),
            (
              'Saulės moduliai ant namo: 0\u00A0% PVM',
              'Ir montavimui PVM netaikomas. Moduliams su keliomis funkcijomis, pvz., PVT moduliams, saulės kolektoriams ar moduliams languose, taikomas 21\u00A0% PVM.',
            ),
            (
              'PVM už atiduotą elektrą: dažniausiai nieko daryti nereikia',
              'Kas atiduoda elektrą į tinklą, oficialiai yra PVM mokėtojas. Neturint PVM kodo ir turint ne daugiau kaip 15\u00A0000 vatų piko modulių, nieko daryti nereikia.',
            ),
            (
              'Gegužė – saulėčiausias mėnuo',
              'Gegužę Nyderlanduose saulė vidutiniškai šviečia 223 valandas – daugiau nei bet kurį kitą mėnesį.',
            ),
            (
              'Gruodį dešimt kartų mažiau saulės nei birželį',
              'Per visą parą saulės spinduliuotė gruodį tėra dešimtadalis birželio. Žiemą moduliai pagamina daug mažiau elektros.',
            ),
            (
              'Daugiausia saulės – vakarinėje pakrantėje',
              'Taip pat vakarinėse Vatų salose. Kai vėjas pučia nuo jūros, dėl šalto vandens susidaro mažiau kamuolinių debesų.',
            ),
            (
              'Vasarą saulė stipriausia apie pusę antros',
              'Ne vidurdienį: Nyderlanduose vasarą saulė aukščiausiai būna apie pusę antros. Tada ji stipriausia.',
            ),
            (
              '2025 m. elektros kaina 581 valandą buvo neigiama',
              'Tai buvo elektros biržoje, maždaug 7\u00A0% metų. Priežastis: daugiau saulės ir vėjo elektros nei reikėjo saulėtomis ir vėjuotomis pavasario ir vasaros dienomis.',
            ),
            (
              'Indaplovė: rinkitės eco programą',
              'Ji trunka ilgiau, bet sunaudoja daugiau nei 25\u00A0% mažiau elektros nei standartinė programa. Visada pilna, o ne trijų ketvirčių, sutaupo dar beveik 20\u00A0%.',
            ),
          ],
        Country.be => const [
            (
              'Atiduoti į tinklą mažai apsimoka',
              'Už kiekvieną į tinklą atiduotą kWh gaunate tik kelis centus. Elektra iš tinklo lengvai kainuoja 25 centus ar daugiau. Daugiausia sutaupote naudodami savo saulės energiją.',
            ),
            (
              'Galios tarifas: venkite didelių pikų',
              'Tinklo operatorius kas mėnesį matuoja ketvirtį valandos, kai iš tinklo paimate daugiausia elektros. Mokate pagal šių mėnesio pikų 12 mėnesių vidurkį, ne mažiau kaip 2,5 kW. Įjunkite prietaisus vieną po kito, ne visus kartu.',
            ),
            (
              'Pigios tinklo valandos nuo 11:00 iki 17:00',
              'Nuo 2026 m. dieninis/naktinis tarifas turi pigias valandas kasdien nuo 11:00 iki 17:00, taip pat naktį. Tai sutampa su saulėtomis valandomis.',
            ),
            (
              'Senesnės elektrinės: atgal sukantis skaitiklis iki 2030 m.',
              'Iki 10\u00A0kW elektrinės, įrengtos iki 2024 m., jį išlaiko iki 2030 m. pabaigos, taip pat su skaitmeniniu skaitikliu. Joms laiko pasirinkimas dabar duoda mažai. Naujesnės ar didesnės elektrinės jo neturi.',
            ),
            (
              'Balkoniniai moduliai: mažiau nei 800 W',
              'Iki 800 W su skaitmeniniu skaitikliu registruotis nereikia. Su senu skaitikliu per 30 dienų turite pranešti Fluvius.',
            ),
            (
              'Patikrinkite savo suvartojimą Mijn Fluvius',
              'Su skaitmeniniu skaitikliu ten 15 minučių tikslumu matote, kiek paimate iš tinklo ir kiek į jį atiduodate.',
            ),
            (
              'Briuselis: nauji tinklo tarifai 2028 ir 2030 m.',
              'Nuo 2028 m. sausio 1 d. dalis tinklo mokesčio priklauso nuo jūsų namams skirtos galios, o ne nuo to, kada naudojate elektrą. Nuo 2030 m. sausio 1 d. bus trys blokai: piko 17:00\u2060–\u206022:00, dienos 07:00\u2060–\u206017:00, nakties 22:00\u2060–\u206007:00.',
            ),
            (
              'Išskirtinis naktinis tarifas baigiasi 2028 m. sausio 1 d.',
              'Tada visiškai baigiasi išskirtinis naktinis tarifas vandens šildytuvui ar akumuliaciniam šildymui, kaip ir signalas, kuris juos įjungia. Iki tol tinklas įjungia tokį šildytuvą: jam laikmačio nereikia.',
            ),
            _weetje2,
            (
              'Džiovyklę įjunkite, kai esate namie',
              'Taip pataria ugniagesiai. Pasirūpinkite veikiančiu dūmų detektoriumi.',
            ),
            // Belgium editor, research of 27 November 2026.
            (
              'Saulėčiausias mėnuo yra liepa, ne birželis',
              'Birželį dienos ilgiausios, bet liepą saulė vidutiniškai šviečia daugiausia. Taip matuoja Belgijos meteorologijos institutas (KMI) Iukle.',
            ),
            (
              'Dinaminė sutartis: kaina kas ketvirtį valandos',
              'Su dinamine sutartimi jūsų elektros kaina keičiasi kas ketvirtį valandos. Rytojaus kainos žinomos dieną iš anksto. Tam reikia skaitmeninio skaitiklio.',
            ),
            (
              'Vandens šildytuvas su šilumos siurbliu: karštas vanduo iš saulės',
              'Vandens šildytuvas su šilumos siurbliu naudoja daug mažiau elektros nei įprastas elektrinis vandens šildytuvas. Leiskite jam šildyti vandenį, kai jūsų moduliai gamina, apie vidurdienį.',
            ),
            (
              'Atiduota į tinklą elektra nedidina jūsų piko',
              'Galios tarifui skaičiuojama tik elektra, kurią imate iš tinklo. Jei jūsų moduliai atiduoda daug elektros į tinklą, jūsų pikas nuo to nedidėja.',
            ),
            (
              'Tinklo mokesčiai 2027 m.: apie 498\u00A0€ per metus',
              '2027 m. vidutinis Flandrijos namų ūkis už elektros tinklą sumokės apie 498\u00A0€ su PVM. Tai 35\u00A0€ daugiau nei 2026 m.',
            ),
            (
              'Skaitmeninis skaitiklis visiems iki 2029 m. liepos',
              'Ne vėliau kaip 2029 m. liepos\u00A01\u00A0d. visi seni skaitikliai Flandrijoje turi būti pakeisti skaitmeniniais.',
            ),
            (
              'Stroomvoorspeller rodo saulę ir vėją šalia jūsų',
              'Ši Flandrijos vyriausybės svetainė kas valandą įvertina, kiek elektros gaunama iš saulės ir vėjo, taip pat pagal savivaldybes. Yra ir rytojaus prognozė.',
            ),
            (
              'Tarif Impact: trys kainos per dieną',
              'Su skaitmeniniu skaitikliu galite paprašyti tiekėjo tarif Impact. Tada tinklas pigiausias nuo 01:00 iki 07:00 ir nuo 11:00 iki 17:00, o brangiausias nuo 17:00 iki 22:00.',
            ),
            (
              'Ir savaitgalį yra brangių valandų',
              'Nuo 2026 m. savaitgalis pagal dienos ir nakties tarifą nebėra visas pigus. Ir šeštadienį bei sekmadienį elektra brangesnė nuo 07:00 iki 11:00 ir nuo 17:00 iki 22:00.',
            ),
            (
              'Skaitmeninis skaitiklis: nemokamai ir visiems iki 2029 m. pabaigos',
              'Seno skaitiklio keitimas skaitmeniniu yra nemokamas. Iki 2029 m. gruodžio\u00A031\u00A0d. visi Valonijos skaitikliai turėtų būti skaitmeniniai.',
            ),
            (
              'Briuselis: išmanusis skaitiklis paprašius, be priemokos',
              'Kiekvienas Briuselio namų ūkis gali paprašyti Sibelga įrengti išmanųjį skaitiklį be papildomų išlaidų. Mokate tik už naują prijungimą ar papildomą skaitiklį.',
            ),
            (
              'Briuselis: visas savaitgalis pigesnis',
              'Su dienos ir nakties skaitikliu Briuselyje mokate mažesnį tarifą naktį, visą savaitgalį ir per valstybines šventes. Didesnis tarifas galioja tik darbo dienomis dieną.',
            ),
          ],
        Country.de => const [
            (
              'Labiausiai apsimoka naudoti savo elektrą',
              'Naujos mažos elektrinės gauna apie 7,7 cento už kiekvieną į tinklą atiduotą kWh (2026). Elektra iš tinklo vidutiniškai kainuoja apie 37 centus. Todėl kiekviena pačių suvartota kWh verta daug daugiau.',
            ),
            (
              'Saulės piko įstatymas: naudokite elektrą vidurdienį',
              'Nuo 2025 m. vasario 25 d. naujos elektrinės be išmaniojo skaitiklio į tinklą gali atiduoti daugiausia 60\u00A0% savo piko galios. Su išmaniuoju skaitikliu, kai biržos kainos neigiamos, atlygio nėra.',
            ),
            (
              'Balkoninė elektrinė: už atiduotą elektrą beveik nieko negaunate',
              'Balkoninės elektrinės gali turėti iki 800 W inverterį ir iki 2000 W modulių. Užregistruokite jas Marktstammdatenregister. Už į tinklą atiduotą elektrą beveik niekada nemokama.',
            ),
            _weetje1,
            (
              'Namų baterija: pirmiausia paskaičiuokite',
              'Baterija atsiperka ne kiekvienuose namuose. Tai priklauso nuo jūsų elektros kainos, atlygio už atiduotą elektrą ir to, kiek elektros naudojate vakare.',
            ),
            (
              'Džiovyklę įjunkite tik tada, kai kas nors yra namie',
              'Stiftung Warentest pataria nepalikti veikiančios džiovyklės be priežiūros, pavyzdžiui, kai išeinate. Patalpoje, kur ji stovi, įrenkite dūmų detektorių.',
            ),
            (
              'Įkroviklis ar šilumos siurblys: tinklas gali mažinti galią',
              'Tinklo operatorius gali sumažinti naujų įkroviklių, šilumos siurblių ir namų baterijų galią, bet niekada jų visai neišjungia. Tinklo mokestis pagal paros laiką galimas tik su tokiu prietaisu ir taikomas visai to skaitiklio elektrai.',
            ),
            // Weetjes editor for Germany, research of 27 November 2026.
            (
              'Jokio PVM saulės moduliams ir baterijai',
              'Už saulės modulius ant namo ar šalia jo PVM nemokate. Tas pats galioja inverteriui, montavimui ir namų baterijai.',
            ),
            (
              'Nuoma ar butas: galite prašyti balkono modulių',
              'Nuomotojas iš principo turi leisti balkono modulius; vien kitokia išvaizda nėra priežastis atsisakyti, nusprendė Federalinis Teisingumo Teismas. Nuosavame bute kiti savininkai taip pat turi leisti, bet sprendžia, kaip.',
            ),
            (
              'Jokio pajamų mokesčio už saulės elektrą',
              'Ką moduliai iki 30\u00A0kWp ant vienbučio namo uždirba, neapmokestinama pajamų mokesčiu. Tai galioja ir užmokesčiui už į tinklą atiduotą elektrą.',
            ),
            (
              'Kiekvienas tiekėjas turi siūlyti dinaminį tarifą',
              'Nuo 2025 m. kiekvienas elektros tiekėjas turi siūlyti dinaminį tarifą. Tam reikia išmaniojo skaitiklio. Galite jo paprašyti patys; vienkartinis mokestis iki 100\u00A0eurų laikomas protingu.',
            ),
            (
              'Biržos kaina keičiasi kas ketvirtį valandos',
              'Nuo 2025 m. spalio elektros birža nustato kainą kiekvienam valandos ketvirčiui. Pasiūlymai kitai dienai turi būti pateikti iki 12:00, todėl po pietų rytdienos kainos jau žinomos.',
            ),
            (
              '573 valandos su neigiama kaina',
              '2025 m. elektros biržos kaina buvo neigiama 573 valandas, daugiau nei 2024 m. (457 valandos). Su dinaminiu tarifu tokios valandos yra pigiausias laikas skalbti.',
            ),
            (
              'Žiemą daug mažiau saulės',
              'Birželį ir liepą ant kiekvieno kvadratinio metro vidutiniškai krenta daugiau nei 160\u00A0kWh saulės šviesos per mėnesį, gruodį mažiau nei 20\u00A0kWh. Žiemą jūsų moduliai pagamina daug mažiau.',
            ),
            (
              'Šaltos saulėtos dienos tinka moduliams',
              'Saulės moduliai šaltyje veikia efektyviau. Giedra, šalta diena todėl duoda gana daug elektros.',
            ),
            (
              'Trumpas skalbimas elektros netaupo',
              'Trumpa programa taupo laiką, ne energiją. Temperatūra lemia daug daugiau nei trukmė. Įprastiems skalbiniams rinkitės Eco programą.',
            ),
            (
              'Indaplovė: neskalaukite indų iš anksto',
              'Pilna indaplovė su Eco programa sunaudoja mažiau nei plovimas rankomis. Neskalaukite indų iš anksto, ypač šiltu vandeniu.',
            ),
            (
              '2025: saulės elektros rekordiniai metai',
              '2025 m. 16\u00A0% Vokietijoje pagamintos elektros gauta iš saulės modulių: 70,1\u00A0mlrd. kWh. Tai daugiausia per visus metus nuo skaičiavimo pradžios 2018 m.',
            ),
            (
              'Dalinkitės saulės elektra su kitais',
              'Nuo 2026 m. birželio 1 d. tinklo operatorius privalo leisti dalintis jūsų elektrinės elektra su kitais jo tinklo zonoje (energy sharing). Likusią elektrą jie toliau perka iš tiekėjo.',
            ),
          ],
        Country.at => const [
            (
              'Pačių suvartota elektra paprastai vertesnė',
              'Daugelis tiekėjų moka tik apie 2⁠–⁠6 centus už kiekvieną atiduotą kWh (2026). OeMAG moka rinkos kainą, kuri nustatoma kas mėnesį iš naujo. Elektra iš tinklo kainuoja daug daugiau.',
            ),
            (
              'Naujos elektrinės: tinklas gali apriboti iki 70\u00A0%',
              'Naujoms ar išplėstoms elektrinėms tinklo operatorius gali apriboti atiduodamą galią iki 70\u00A0% modulių galios. Namų ūkis tada atiduoda tik apie 2\u00A0% mažiau per metus. Saulėtą vidurdienį daugiau naudokite patys.',
            ),
            _weetje1,
            (
              'Namų baterija: pirmiausia paskaičiuokite',
              'Baterija dažnai atsiperka tik po daugelio metų. Kai kurios žemės skiria subsidiją, pavyzdžiui, Burgenlandas. Paskaičiuokite pagal savo suvartojimą.',
            ),
            _weetje3,
            (
              'Vasara: pigesnis tinklas nuo 10:00 iki 16:00',
              'Nuo balandžio 1 d. iki rugsėjo 30 d. tinklo mokestis už kWh kasdien nuo 10:00 iki 16:00 yra 20\u00A0% mažesnis (2026). Šis laikotarpis bus ir 2027 m. Reikia išmaniojo skaitiklio, kuris matuoja suvartojimą kas ketvirtį valandos.',
            ),
            // Austria weetjes editor, 27 November 2026 (sources in
            // weetjes_bronnen.dart).
            (
              'Dalinkitės saulės energija be bendrijos',
              'Pagal naują elektros įstatymą (ElWG) saulės energija galite dalintis ir pagal tiesioginę sutartį (P2P). Bendrijos steigti nebereikia. Kainą susitariate patys, ji gali būti ir nemokama.',
            ),
            (
              'Energijos bendrija: mažiau mokesčių už dalijamą elektrą',
              'Atsinaujinančios energijos bendrijoje (EEG) už dalijamą elektrą nemokate elektros mokesčio ir įmokos atsinaujinančiai energijai. Vietinėje ar regioninėje zonoje mažesnis ir tinklo mokestis.',
            ),
            (
              'Trumpas šuolis įjungiant savaime neskaičiuojamas',
              'Naujai didžiausios galios kainai skaičiuojamas viso ketvirčio valandos vidurkis. Kelios minutės didelės galios įjungiant prietaisą savaime nepadaro to ketvirčio brangaus.',
            ),
            (
              'Nuo 2027 m. spalio: pigesnis tinklas žiemos naktimis',
              'Nuo spalio 1 d. iki kovo 31 d. tinklo mokestis kasnakt 23:00–05:00 bus mažesnis, pirmą kartą 2027 m. spalį. Tinklo operatorius turi galėti nuskaityti jūsų išmanųjį skaitiklį kas ketvirtį valandos.',
            ),
            (
              'Matavimas kas ketvirtį valandos: dažnai įjungiate patys',
              'Pigesniam vasaros tinklo mokesčiui reikia išmaniojo skaitiklio, kuris matuoja kas ketvirtį valandos. Dažniausiai tai galite įjungti patys klientų portale.',
            ),
            (
              'Dinaminė sutartis tinka ne visiems',
              'Pagal dinaminę sutartį kaina keičiasi kas valandą ar net kas ketvirtį valandos, o kainas sužinote tik dieną prieš. Jei elektrą naudojate daugiausia anksti ryte ir vakare, ministerijos teigimu, fiksuota kaina greičiausiai geresnė.',
            ),
            (
              'Socialinis tarifas: 6 centai už kWh energijos',
              'Jei esate atleisti nuo ORF mokesčio (ne kaip studentas), už energiją mokate tik 6 centus už kWh, ne daugiau kaip 2 900 kWh per metus. Tinklo mokestis ir kiti mokesčiai pridedami.',
            ),
            (
              'Šilumos siurblys: iki 5 000 eurų paramos 2027 m.',
              'Pakeitę alyvos, dujų ar anglių šildymą ar elektrines akumuliacines krosnis šilumos siurbliu, 2027 m. gausite iki 5 000 eurų, kol užteks lėšų. Paraišką pateikite prieš ką nors užsakydami: ankstesni darbai neskaičiuojami.',
            ),
            (
              'Saulės kiekis labai skiriasi pagal regioną',
              'Neusiedl am See saulė vidutiniškai šviečia apie 2 100 valandų per metus, Krimml – tik apie 1 360 valandų. Kiek saulės elektros pasigaminate, labai priklauso nuo gyvenamosios vietos.',
            ),
            (
              'Apie 11 GW saulės modulių',
              '2025 m. pabaigoje Austrijoje buvo apie 11 GW saulės modulių. Vien 2025 m. prisidėjo apie 1,8 GW.',
            ),
            (
              'Daugiau elektromobilių nei benzininių ir dyzelinių kartu',
              '2026 m. spalį Austrijoje įregistruota 8 434 nauji elektromobiliai. Antrą mėnesį iš eilės jų buvo daugiau nei naujų benzininių ir dyzelinių automobilių kartu.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Balkoninė elektrinė: mažiau nei 800 W',
              'Jei galia mažesnė nei 800 W, tinklo prieigos sutarties nereikia. Praneškite tinklo operatoriui likus dviem savaitėms iki įjungimo.',
            ),
            (
              'Nuo 2027 m.: bus skaičiuojama didžiausia jūsų 15 minučių galia',
              'Nuo 2027 m. tinklo operatorius skaičiuos ir pagal didžiausią jūsų mėnesio 15 minučių galią. Kada tai prasidės, priklauso nuo tinklo teritorijos. Ne vėliau kaip nuo 2028 m. liepos 1 d. tai galios visiems. Didelius prietaisus junkite vieną po kito: taip pikas liks mažas.',
            ),
          ],
        Country.ch => const [
            (
              'Pačių suvartota elektra duoda apie 15⁠–⁠20 Rp už kWh daugiau nei atiduota į tinklą',
              '2026 m. elektra iš tinklo kainuoja apie 27,7 Rp už kWh (mediana). Už į tinklą atiduotą saulės elektrą gaunama 6⁠–⁠13 Rp, priklausomai nuo jūsų elektros bendrovės.',
            ),
            (
              'Labiausiai apsimoka naudoti savo elektrą',
              'Nuo 2027 m. sausio 1 d. elektra iš tinklo kainuoja apie 26,5 Rp už kWh (mediana). Už atiduotą elektrą gaunama daug mažiau, todėl labiausiai sutaupote ją naudodami patys.',
            ),
            (
              "Daug tinklo operatorių: ne daugiau kaip 70\u00A0%",
              "Daug tinklo operatorių (pvz., CKW ir WWZ) leidžia naujoms elektrinėms ir elektrinėms su nauju inverteriu atiduoti į tinklą ne daugiau kaip 70\u00A0% modulių galios. Nuo 2026 m. sausio 1 d. įstatymas leidžia jiems taip apriboti daugiausia 3\u00A0% metinės gamybos. Saulėtą vidurdienį daugiau naudokite patys.",
            ),
            (
              'Nuo 2027 m. atlygis už atiduotą elektrą gali sekti rinkos kainą',
              'Nuo 2027 m. sausio 1 d. jūsų elektros bendrovė gali mokėti kainą, galiojančią atidavimo metu. Saulėtą vidurdienį ta kaina dažnai maža. Mažoms elektrinėms lieka įstatyminis minimumas.',
            ),
            (
              'Patikrinkite savo naktinį ir vidurdienio tarifą',
              'Daug elektros bendrovių atsisako pigaus naktinio tarifo. Kai kurios vietoj to atpigina vidurdienį. Prieš įjungdami prietaisus naktį, pažiūrėkite į savo tarifų lapą.',
            ),
            (
              'Balkoninė elektrinė: iki 600 W',
              'Mažos balkoninės saulės elektrinės leidžiamos iki 600 W. Prieš įjungdami praneškite tinklo operatoriui.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            // Switzerland weetjes editor, research of 27 November 2026:
            // sources in data/weetjes_bronnen.dart.
            (
              "Dalinkitės saulės elektra su kaimynais: 40\u00A0% mažesnis tinklo mokestis",
              "Nuo 2026 m. sausio 1 d. su kaimynais tame pačiame tinklo rajone galite sudaryti vietinę elektros bendriją (LEG). Už dalijamą saulės elektrą mokate 40\u00A0% mažesnį tinklo tarifą arba 20\u00A0%, jei elektra turi eiti per transformatorių.",
            ),
            (
              "Mažos elektrinės: ne mažiau kaip 6 Rp už kWh",
              "Mažesnės nei 30 kW elektrinės pagal įstatymą už į tinklą atiduotą saulės elektrą gauna ne mažiau kaip 6 Rp už kWh. Jei rinkos kaina mažesnė, tinklo operatorius skirtumą primoka kas ketvirtį.",
            ),
            (
              "Statūs moduliai gauna premiją",
              "Ar jūsų moduliai pakreipti bent 75 laipsnių kampu, pavyzdžiui, ant fasado? Tada Pronovo prie vienkartinės išmokos prideda premiją: 400 CHF už kW, jei jie įmontuoti į fasadą, ir 200 CHF už kW, jei pritvirtinti ant jo.",
            ),
            (
              "Vienkartinė išmoka nuo 2 kW",
              "Pronovo vienkartinė išmoka skiriama tik ne mažesnėms kaip 2 kW elektrinėms nuolatinėje vietoje. Mažas balkoninis modulis jos negauna.",
            ),
            (
              "2027 m.: energija ir tinklas kainuoja beveik vienodai",
              "2027 m. įprastas namų ūkis moka apie 11,35 Rp už kWh už pačią energiją ir 10,94 Rp už tinklą (mediana). Jūsų savivaldybės kainą rasite strompreis.elcom.admin.ch.",
            ),
            (
              "Dinaminiai tinklo tarifai dabar leidžiami",
              "Nuo 2026 m. tinklo operatorius gali taikyti dinaminį tinklo tarifą, kuris skatina vartoti, kai tinklas ramus. Jei tai jo standartinis tarifas, jis turi pasiūlyti ir tarifą be dinaminės dalies.",
            ),
            (
              "Skalbyklė: apie 10\u00A0% jūsų elektros",
              "Skalbyklė vidutiniškai suvartoja apie 10\u00A0% namų ūkio elektros. Rinkitės taupymo programą 20\u2060–\u206030 laipsnių: ji trunka ilgiau, bet trumpoji programa naudoja daug daugiau elektros ir vandens.",
            ),
            (
              "Indaplovė pranoksta plovimą rankomis",
              "Moderni indaplovė tiems patiems indams sunaudoja perpus mažiau vandens ir ketvirtadaliu mažiau elektros nei plaunant rankomis. Įjunkite ją tik pilną ir indų iš anksto neskalaukite.",
            ),
            (
              "Saulės elektra padengia beveik 14\u00A0% suvartojimo",
              "2025 m. saulės moduliai Šveicarijoje pagamino 7948 GWh elektros. Tai 13,7\u00A0% visos tais metais šalyje suvartotos elektros.",
            ),
            (
              "Balandį saulės elektra buvo verta tik 2,3 Rp",
              "2026 m. balandį saulės elektra rinkoje vidutiniškai buvo verta tik 2,3 Rp už kWh (be PVM). Elektra iš tinklo yra daugiau nei dešimt kartų brangesnė. Tad pavasarį ypač apsimoka ją naudoti patiems.",
            ),
            (
              "Pažiūrėkite, kiek saulės gauna jūsų stogas",
              "Svetainėje sonnendach.ch federalinė valdžia rodo, kiek elektros ir šilumos gali duoti kiekvienas stogas. Yra ir versija fasadams.",
            ),
            (
              "Automobilis stovi 23 valandas per parą",
              "EnergieSchweiz duomenimis, lengvasis automobilis vidutiniškai stovi 23 valandas per parą. Tad dažnai yra laiko įkrauti elektromobilį, kol šviečia saulė.",
            ),
          ],
        Country.li => const [
            (
              'Pasiteiraukite, ką gaunate už atiduotą elektrą',
              'Palyginkite, ką gaunate už atiduotą elektrą, su elektros kaina. Jei elektra iš tinklo brangesnė, daugiausia sutaupote naudodami ją patys.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            (
              'Nuo 2027 m.: skaičiuojama didžiausia 15 minučių galia',
              'Nuo 2027 m. sausio 1 d. Liechtensteinische Kraftwerke (LKW) ima 2,10 CHF už kW pagal didžiausią mėnesio 15 minučių galią ir dar 2,10 Rp už kWh nuo 17:00 iki 22:00. Įjunkite prietaisus vieną po kito.',
            ),
            // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
            (
              'Atiduota elektra: kiekvieno ketvirčio biržos kaina',
              'Pagal LKW rinkos kainos atlygį atiduota elektra gauna kiekvieno valandos ketvirčio biržos kainą, bet niekada ne mažiau nei nulį. Saulėtomis popietėmis kaina dažnai maža: tada labiausiai apsimoka naudoti patiems.',
            ),
            (
              '303 valandos su kaina žemiau nulio',
              '2025 m. elektros biržos kaina buvo žemiau nulio 303 valandas. Dėl daugybės saulės modulių tai nutinka vis dažniau. Žemiausia ji buvo gegužės 11 d. tarp 13:00 ir 14:00.',
            ),
            (
              'Tinklas vasarą kainuoja mažiau',
              '2027 m. LKW tinklas nuo balandžio 1 d. iki rugsėjo 30 d. kainuoja 6,70 Rp už kWh. Nuo spalio iki kovo – 8,80 Rp už kWh (be PVM).',
            ),
            (
              'LKWfree: nuo 2027 m. kaina kas ketvirtį valandos',
              'Nuo 2027 m. dinaminis tarifas LKWfree seka kiekvieno valandos ketvirčio biržos kainą, plius 1,40 Rp už kWh. Rytdienos kainas matote dieną iš anksto.',
            ),
            (
              'Kitas tarifas? Tik nuo sausio 1 d. arba liepos 1 d.',
              'LKW tarifą galite keisti tik nuo sausio 1 d. arba liepos 1 d. Praneškite prieš du mėnesius: liepos 1 d. – ne vėliau kaip iki balandžio pabaigos.',
            ),
            (
              'Saulės moduliai: valstybė duoda 650 CHF už kWp',
              'Ant esamo stogo valstybė duoda 650 CHF už kWp, taigi už 10 kWp – 6500 CHF. Savivaldybė dažniausiai prideda iki tiek pat. Pasiteiraukite savo savivaldybėje.',
            ),
            (
              'Parama? Pirma patvirtinimas, tada darbai',
              'Saulės modulius ar šilumos siurblį pradėkite tik tada, kai parama patvirtinta. Jei pradėsite anksčiau, prarasite teisę į paramą.',
            ),
            (
              'Šilumos siurblio vandens šildytuvas: 750 CHF parama',
              'Šilumos siurblio vandens šildytuvui valstybė duoda 750 CHF. Vienam būstui remiamas vienas šildytuvas.',
            ),
            (
              'Kas trečias pastatas gamina saulės elektrą',
              '2025 m. pabaigoje Lichtenšteine veikė 3852 saulės elektrinės, iš viso 87,1 MWp. Taigi maždaug trečdalis visų pastatų gamina savo saulės elektrą.',
            ),
            (
              'Skalbkite 20 laipsnių temperatūroje',
              'Nelabai nešvarūs drabužiai gerai išsiskalbia 20 laipsnių temperatūroje, sako LKW. Tai sutaupo iki 70\u00A0% energijos, palyginti su skalbimu 60 laipsnių.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Balkoninė elektrinė: iki 600 W',
              'Mažos balkoninės saulės elektrinės leidžiamos iki 600 W. Užregistruokite savo elektrinę LKW. LKW nemokamai pritaiko jūsų skaitiklį.',
            ),
          ],
        Country.lu => const [
            (
              'Atiduoti ar naudoti patiems?',
              'Patikrinkite, ką gaunate už atiduotą elektrą, ir palyginkite su elektros kaina. Jei elektra iš tinklo brangesnė, labiausiai apsimoka naudoti ją patiems.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            // Weetjes editor Luxembourg (27 November 2026): sources in
            // data/weetjes_bronnen.dart.
            (
              'Fiksuotas atlygis nuo 2027 m. pradedantiems',
              'Jei jūsų iki 10 kWp elektrinė pradės tiekti elektrą į tinklą 2027 m., fiksuotas atlygis bus 0,1293 euro už kWh. Nuo 10 iki 30 kWp jis bus 0,1215 euro.',
            ),
            (
              'Klimabonus arba fiksuotas atlygis',
              'Jei gaunate Klimabonus paramą naujiems saulės moduliams, atsisakote fiksuoto atlygio už į tinklą patiektą elektrą. Perteklių vis tiek galite parduoti rinkos kaina.',
            ),
            (
              'Klimabonus iškart iš sąskaitos',
              'Nuo 2027 m. sausio 1 d. Klimabonus paramą naujiems saulės moduliams, su baterija ar be jos, galima atimti iškart iš sąskaitos. Įmonė turi visą sumą jums perduoti kaip nuolaidą.',
            ),
            (
              'Namų baterija: iki 2\u00A0250 eurų Klimabonus',
              'Už namų bateriją prie saulės modulių gaunate Klimabonus paramą. Baterija turi būti bent 2 kWh; nuo 9 kWh gaunate didžiausią sumą – 2\u00A0250 eurų.',
            ),
            (
              'Šilumos siurblys: didesnė parama iki 2027 m. birželio 30 d.',
              'Jei iki 2027 m. birželio 30 d. užsakote šilumos siurblį esamam būstui, Klimabonus parama didesnė. Sąskaita tada turi būti išrašyta ne vėliau kaip 2028 m. gruodžio 31 d.',
            ),
            (
              'Jūsų išmanusis skaitiklis matuoja kas ketvirtį valandos',
              'Creos Smarty skaitiklis įrašo jūsų elektros suvartojimą kas ketvirtį valandos. Skaitiklyje yra lizdas atskiram ekranui ar išmaniųjų namų sistemai.',
            ),
            (
              'Liepa: šešis kartus daugiau saulės nei gruodis',
              'Pasak MeteoLux, liepą saulė vidutiniškai šviečia maždaug šešis kartus ilgiau nei gruodį. Taigi žiemą jūsų moduliai pagamina daug mažiau elektros.',
            ),
            (
              'Saulė – didžiausias elektros šaltinis',
              '2025 m. 34\u00A0% Liuksemburge pagamintos elektros gauta iš saulės. Saulės energija pirmą kartą aplenkė vėjo energiją.',
            ),
            (
              'Senesnė elektrinė? Nemokamai pereikite prie savo vartojimo',
              'Ar jūsų senesnė elektrinė visą elektrą tiekia į tinklą? Be papildomų išlaidų galite pereiti prie elektros naudojimo patiems. Dėl to kreipkitės į savo tinklo operatorių.',
            ),
            (
              'Džiovyklė: rinkitės „lyginimui“',
              'Programa „lyginimui“ sunaudoja mažiau energijos nei „į spintą“. Dar geriau: džiovinkite skalbinius lauke ir prieš tai gerai išgręžkite.',
            ),
            (
              'Elektros kainos parama ir 2027 m.',
              'Vyriausybė susitarė 2027 m. toliau mokėti 4 centus už kWh (su PVM) jūsų elektros kainos. Tai taikoma namų ūkiams, kurie per metus suvartoja mažiau nei 25\u00A0000 kWh.',
            ),
            (
              'Tinklo mokesčiai: stebėkite savo galią',
              'Nuo 2025 m. sausio 1 d. kiekvienas namų ūkis turi atskaitinę galią. Jei vienu metu naudojate daugiau elektros, ta papildoma dalis kainuoja daugiau už kWh. Daugumai namų ūkių kol kas skirtumas mažas. Padeda prietaisus jungti vieną po kito.',
            ),
          ],
        Country.gb => const [
            (
              'Jūsų saulės elektra vertesnė nei atiduota į tinklą',
              'Kiekvienas pačių suvartotas vienetas (kWh) sutaupo apie 33p pagal 2027 m. sausio⁠–⁠kovo kainų ribą. Dauguma eksporto tarifų moka nuo 3p iki 15p už vienetą.',
            ),
            (
              'Patikrinkite, kiek moka jūsų eksporto tarifas',
              'Dideli tiekėjai privalo mokėti daugiau nei 0p už kiekvieną atiduotą vienetą. Kai kurie moka tik apie 3p; tarifai savo klientams dažnai moka nuo 12p iki 15p. Jūsų eksporto tiekėjas neprivalo būti jūsų elektros tiekėjas.',
            ),
            (
              'Senasis Feed-in Tariff? Kiekvienas suvartotas vienetas svarbus',
              'Su senuoju Feed-in Tariff ir be eksporto skaitiklio jūsų atiduota elektra paprastai skaičiuojama kaip pusė to, ką pagamina moduliai. Didesnis suvartojimas namie šios išmokos nesumažina.',
            ),
            (
              'Balkoninės elektrinės leidžiamos nuo 2026 m. rugpjūčio 27 d.',
              'Anglijoje, Škotijoje ir Velse viename būste galite naudoti vieną patvirtintą kištukinį rinkinį iki 800 W. Pirkite visą rinkinį. Šiaurės Airijoje tai dar neleidžiama.',
            ),
            (
              'Jokio PVM elektrai iki 2027 m. kovo 31 d.',
              'Nuo 2026 m. spalio 1 d. iki 2027 m. kovo 31 d. buitinei elektrai PVM netaikomas. Montuotojo įrengtiems saulės moduliams ir baterijoms iki tol taip pat taikomas 0\u00A0% PVM.',
            ),
            (
              'Šiaurės Airija: labiausiai apsimoka naudoti patiems',
              'Power NI nuo 2026 m. liepos ima apie 34p už vienetą su PVM. Už atiduotą elektrą ji moka 11,88p už vienetą nuo 2026 m. spalio 1 d. iki 2027 m. rugsėjo 30 d., kartą per metus.',
            ),
            (
              'Elektromobilis: įkroviklis gali pradėti vėliau',
              'Nauji namų įkrovikliai pagal numatytuosius nustatymus vengia judriausių darbo dienų valandų. Tai galite pakeisti. Jie taip pat gali pradėti iki pusvalandžio vėliau nei nustatyta. Įkrovimas gali prasidėti po rodomo laiko.',
            ),
            (
              'Džiovyklę įjunkite tik tada, kai kas nors yra namie',
              'Kornvalio ugniagesiai pataria niekada nepalikti skalbimo mašinos ar džiovyklės veikti naktį ar be priežiūros. Londono ugniagesiai pataria po kiekvieno krūvio išvalyti džiovyklės filtrą.',
            ),
            (
              'Džiovyklė su šilumos siurbliu? Patikrinkite atšaukimą',
              'Londono ugniagesiai prašo nebenaudoti tam tikrų džiovyklių su šilumos siurbliu. Markės: Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona ir Montpellier. Patikrinkite savo džiovyklę ir atiduokite ją pataisyti.',
            ),
            // GB weetjes editor (27 November 2026): ten sourced facts,
            // see weetjes_bronnen.dart.
            (
              'Economy 7: pigios valandos dažniausiai naktį',
              'Su Economy 7 kiekvieną naktį turite septynias pigesnes valandas, dažniausiai nuo 00:00 iki 07:00. Tikslios valandos priklauso nuo tiekėjo ir skaitiklio. Pažiūrėkite į sąskaitą.',
            ),
            (
              'Elektra brangiausia ankstyvą vakarą',
              'Didmeninėje rinkoje elektra paprastai brangiausia vakaro piko metu ir pigiausia naktį. Ofgem vakaro piku vadina laiką nuo 16:00 iki 19:00.',
            ),
            (
              'Gaukite atlygį už mažesnį vartojimą piko metu',
              'Pagal elektros sistemą valdančios NESO paslaugą Demand Flexibility Service tiekėjas gali jus apdovanoti, kai piko metu naudojate mažiau elektros. Reikia išmaniojo skaitiklio. Praleisti nieko nekainuoja.',
            ),
            (
              'Kokia švari jūsų elektra? Žiūrėkite dienomis į priekį',
              'NESO kiekvienam Didžiosios Britanijos regionui prognozuoja, kokia švari elektra, daugiau nei keturias dienas į priekį, svetainėje carbonintensity.org.uk. Įjunkite prietaisus, kai elektra švariausia.',
            ),
            (
              'Atidėtas paleidimas: daugiausia diena į priekį',
              'Pagal įstatymą naujos skalbyklės, skalbyklės-džiovyklės ar indaplovės atidėto paleidimo negalima nustatyti daugiau nei dienai į priekį. Taigi nustatykite jį ne anksčiau kaip dieną prieš saulėtas valandas.',
            ),
            (
              'Balkoniniai saulės moduliai Anglijoje: ne ant medžio',
              'Be statybos leidimo kištukinio saulės rinkinio Anglijoje negalima tvirtinti prie medinės sienos, balkono, tvoros ar vartų arba prie medinės apdailos. Rinkitės vietą, kuri nėra medinė.',
            ),
            (
              'Jokio pajamų mokesčio už parduotą saulės elektrą',
              'Už elektrą, kurią parduodate iš savo namų modulių, pajamų mokesčio nemokate. Sąlyga: neketinate pagaminti daug daugiau elektros, nei sunaudoja jūsų namai.',
            ),
            (
              'Šetlandas: gegužė saulėtesnė už birželį',
              'Lerviko mieste Šetlando salose gegužę saulė vidutiniškai šviečia apie 192 valandas, daugiau nei birželį (148 valandas). Gruodį tik apie 21 valandą.',
            ),
            (
              'Šiaurės Airija: Economy 7 juda kartu su laikrodžiu',
              'Power NI septynios pigios valandos žiemos laiku yra nuo 01:00 iki 08:00, o vasaros laiku nuo 02:00 iki 09:00. Jos pasislenka, kai sukami laikrodžiai.',
            ),
            (
              'Šiaurės Airija: gegužė saulėčiausias mėnuo',
              'Šiaurės Airijoje saulė labiausiai šviečia gegužę, mažiausiai gruodį. Liepą ir rugpjūtį saulės dažnai būna mažiau, nei tikitės, nes daugiau debesų ir vakarų vėjo.',
            ),
          ],
        Country.fr => const [
            (
              'Jūsų saulės elektra verta apie 0,19 € už kWh',
              'Elektra iš tinklo kainuoja apie 0,20 € už kWh (tarif Bleu Base nuo 2026 m. rugpjūčio 1 d.). Naujos elektrinės (nuo 2026 m. birželio 5 d.) gauna tik 0,011 € už kiekvieną į tinklą atiduotą kWh.',
            ),
            (
              'Naujoms elektrinėms saulės premijos nebėra',
              'Nuo 2026 m. birželio 5 d. naujos elektrinės nebegauna „prime à l’autoconsommation“, o atlygis už atiduotą elektrą sumažėjo iki 0,011 € už kWh. Senesnės sutartys savo tarifą išlaiko 20 metų.',
            ),
            (
              'Pigios valandos keliasi į popietę',
              'Enedis, priklausomai nuo metų laiko, dalį „heures creuses“ perkelia į popietę. Patikrinkite sąskaitą: jūsų valandos galėjo pasikeisti.',
            ),
            (
              'Kištukinis saulės rinkinys: pirmiausia praneškite Enedis',
              'Plug-and-play saulės rinkinį reikia deklaruoti Enedis pagal nemokamą CACSI sutartį. Už į tinklą atiduotą elektrą nemokama. Todėl įjunkite prietaisus, kai rinkinys gamina.',
            ),
            (
              'Tempo: saulę pasilikite raudonoms dienoms',
              'Pagal Tempo pasirinkimą elektra piko valandomis per 22 raudonas dienas kainuoja daugiau nei 0,70 € už kWh. Raudoną dieną įjunkite prietaisus saulės energija arba palaukite mėlynos dienos.',
            ),
            (
              'Džiovyklę įjunkite tik tada, kai esate namie',
              'Vienas ugniagesys pataria neįjungti džiovyklės, kai išeinate ar miegate. Po kiekvieno naudojimo išvalykite pūkų filtrą. Kiekvienuose namuose turi būti dūmų detektorius.',
            ),
            // French weetjes editor (research of 27 November 2026).
            (
              'Moduliai ant stogo? Pirmiausia į savivaldybę',
              'Saulės moduliams ant stogo pirmiausia pateikite „déclaration préalable“ mairie. Kai byla pilna, savivaldybė turi 1 mėnesį atsakyti. Jei atsakymo laiku nėra, dažniausiai tai reiškia „taip“.',
            ),
            (
              '5,5\u00A0% PVM mažoms saulės elektrinėms',
              'Iki 9 kW moduliams ant būsto taikomas 5,5\u00A0% PVM vietoj 20\u00A0%. Montuotojas turi būti sertifikuotas, o elektra naudojama vietoje. Namų baterijai tai netaikoma.',
            ),
            (
              'Iki 3 kWp: jokių mokesčių už parduotą elektrą',
              'Pinigai už elektrą iš iki 3 kWp elektrinės atleisti nuo pajamų mokesčio ir socialinių įmokų. Tai galioja parduodant viską ar tik perteklių, jei elektrinė nenaudojama verslui.',
            ),
            (
              'Tempo: rytojaus spalva 10:30',
              'RTE kasdien 10:30 paskelbia kitos dienos Tempo spalvą. Taip laiku žinote, ar skalbyklę geriau įjungti šiandien, ar rytoj.',
            ),
            (
              'Gruodžio 24 ir 31 d. niekada nebūna raudonos',
              'Nuo 2026 m. lapkričio 1 d. gruodžio 24 ir 31 d. nebegali būti raudonos Tempo dienos. Jos dar gali būti mėlynos ar baltos.',
            ),
            (
              'Naktį visada bent 5 pigios valandos',
              'Net jei pigių valandų yra po pietų, naktį lieka bent 5 pigios valandos iš eilės, tarp 23:00 ir 07:00.',
            ),
            (
              'Vandens šildytuvas su laikmačiu? Nustatykite patys',
              'Prie skaitiklio prijungtas šildytuvas pats seka naujas pigias valandas. Jei naudojate rankinį laikmatį, nepamirškite jo pakeisti, kai keičiasi jūsų valandos.',
            ),
            (
              'Reguliuojamas tarifas keičiasi vasarį ir rugpjūtį',
              'Tarif Bleu keičiasi du kartus per metus, vasarį ir rugpjūtį. Tada patikrinkite, ar perkėlus naudojimą vis dar sutaupote tiek pat.',
            ),
            (
              'Vidurdienį elektra kartais kainuoja mažiau nei nieko',
              '2025 m. didmeninė kaina buvo neigiama 513 valandų, dažniausiai apie vidurdienį nuo balandžio iki rugpjūčio. Su fiksuota kaina sąskaitoje to nematote.',
            ),
            (
              'Pietuose beveik dvigubai daugiau saulės',
              'Breste ir Ruane saulė šviečia apie 1 500 valandų per metus, Marselyje apie 2 800. Kuo piečiau gyvenate, tuo daugiau elektros pagamina jūsų moduliai.',
            ),
            (
              'EcoWatt: elektros orų prognozė',
              'RTE ir ADEME EcoWatt rodo, kiek apkrautas tinklas. Žalia: įspėjimo nėra. Oranžinė: tinklas įtemptas. Raudona: labai įtemptas, ir nesumažinus vartojimo bus atjungimų.',
            ),
            (
              'Namų baterija: Prancūzijoje retai apsimoka',
              'Pasak photovoltaique.info, baterija savai saulės elektrai Prancūzijoje retai apsimoka, nes ji brangi. Verčiau junkite prietaisus, kai šviečia saulė.',
            ),
          ],
        Country.dk => const [
            (
              'Naudoti savo saulės elektrą vis dar geriau nei ją parduoti',
              'Už perteklių mokama valandine rinkos kaina, pavasarį apie vidurdienį dažnai tik apie 20 øre už kWh. Pirkti elektrą kainuoja daug daugiau, nes prisideda tinklo tarifai ir PVM.',
            ),
            (
              'Žiemą venkite 17:00⁠–⁠21:00',
              'Nuo spalio 1 d. iki kovo 31 d. dauguma tinklo operatorių taiko didžiausią tarifą nuo 17:00 iki 21:00. Radius 2026\u2060–\u206027 m. žiemą tai apie 100 øre už kWh, palyginti su maždaug 11 øre naktį.',
            ),
            (
              'Elektros mokestis 2026 ir 2027 m. beveik nulinis',
              'Elafgift yra apie 1 øre už kWh nuo 2026 m. sausio 1 d. iki 2027 m. gruodžio 31 d. Anksčiau jis buvo apie 90 øre. Elektra pigesnė, todėl suvartojimo perkėlimas į saulėtą laiką sutaupo šiek tiek mažiau.',
            ),
            (
              'Balkoniniai moduliai: ne į įprastą lizdą',
              'Danijoje saulės modulių negalima jungti per įprastą kištuką ir lizdą. Balkoniniai moduliai leidžiami tik tada, kai juos kaip įprastą elektrinę prijungia įgaliotas elektrikas.',
            ),
            (
              'Džiovyklė: dūmų detektorius ir švarus filtras',
              'Pasak Bolius, veikiantis dūmų detektorius gaisro metu gali išgelbėti gyvybes: reguliariai jį patikrinkite. Po kiekvieno skalbinių krūvio išvalykite džiovyklės pūkų filtrą.',
            ),
            (
              'Tinklo tarifas keičiasi per dieną',
              'Pasak Forbrugerrådet Tænk, tinklo tarifas keičiasi per dieną, nesvarbu, ar kaina fiksuota, ar kintama. Žiemą jis paprastai didžiausias nuo 17:00 iki 21:00. Ką galite, perkelkite į pigiausias valandas.',
            ),
            // Denmark weetjes editor (27 November 2026): researched facts with official sources.
            (
              'Neišjunkite šaldiklio brangiomis valandomis',
              'Danijos energetikos agentūra sako: neišjunkite šaldiklio, kad sutaupytumėte kelias kronas. Maistas laikosi trumpiau, o paskui šaldiklis sunaudoja daugiau elektros, kad vėl atvėstų.',
            ),
            (
              'Ilga eco programa sunaudoja mažiau',
              'Pasak Sparenergi, trumpa indaplovės programa dažnai sunaudoja daugiau energijos nei ilga eco programa. Rinkitės eco ir leiskite jai ramiai veikti, kol šviečia saulė.',
            ),
            (
              'Atidėtas paleidimas beveik nieko nekainuoja',
              'Pasak Sparenergi, paleidimo laukianti skalbyklė sunaudoja tik kelis vatus. Vėlesnis paleidimas apsimoka net ir su fiksuota kWh kaina: elektros persiuntimas naktį pigesnis.',
            ),
            (
              'Daugiausia saulės prie Kategato ir Bornholme',
              'Danijoje saulė vidutiniškai šviečia apie 1669 valandas per metus (1991–2020). Daugiausia saulės gauna Kategato regionas ir Bornholmas, mažiausiai – Vidurio Jutlandija.',
            ),
            (
              'Birželį penkis kartus daugiau saulės nei gruodį',
              'Paprastai saulė birželį šviečia apie 227 valandas, o gruodį tik apie 43 valandas (DMI, 1991–2020). Žiemą moduliai pagamina daug mažiau elektros.',
            ),
            (
              'Moduliai veikia ir be matomos saulės',
              'Danija nėra šalis su daugiausia saulėtų valandų. Vis dėlto saulės energija ten veikia gerai, sako Energistyrelsen: saulė neturi būti matoma, kad moduliai gamintų elektrą.',
            ),
            (
              'Pirmasis pasaulyje jūrinis vėjo parkas',
              'Pirmasis pasaulyje jūrinis vėjo parkas yra Danijoje: Vindeby prie Lolando, 1991 m. Šiandien daugiau nei 40\u00A0% Danijos elektros gaunama iš vėjo jėgainių.',
            ),
            (
              'Apie 175\u00A0tūkst. saulės elektrinių',
              '2026 m. rugsėjo 30 d. Danijoje prie tinklo buvo prijungtos 175\u00A0455 saulės elektrinės, iš viso apie 5468\u00A0MW.',
            ),
            (
              'Kas ketvirtas automobilis – elektrinis',
              '2026 m. spalio pabaigoje Danijoje buvo 741\u00A0200 elektromobilių: 24,9\u00A0% visų lengvųjų automobilių. Beveik 9 iš 10 priklauso namų ūkiams.',
            ),
            (
              'Automobilis iš lizdo: ne daugiau kaip 6\u00A0A',
              'Įprastas Danijos lizdas ilgai atlaiko tik 6\u00A0A, sako Sikkerhedsstyrelsen. Geriau: įkrovimo grandinė su savo nuotėkio srovės jungikliu, kurią įrengia atestuotas elektrikas (Bolius).',
            ),
            (
              'Lengvata už modulių ar šilumos siurblio montavimą',
              'Darbo užmokestis už saulės modulių (ir su baterija) ar šilumos siurblio montavimą įskaičiuojamas į håndværkerfradrag: iki 9200\u00A0kr. asmeniui 2027 m. (9000\u00A0kr. 2026 m.). Medžiagos neįskaičiuojamos; nemokėkite grynaisiais.',
            ),
            (
              'Saulės elektros pardavimas: be mokesčių iki 7000\u00A0kr.',
              'Pačių suvartota elektra neapmokestinama. Jei parduodate daugiau nei už 7000\u00A0kr. per metus, paprastai 60\u00A0% sumos virš jos laikoma pajamomis (Skattestyrelsen).',
            ),
          ],
        Country.world => const [
            (
              'Naudoti savo saulės elektrą dažnai apsimoka labiausiai',
              'Patikrinkite, ką gaunate už į tinklą atiduotą elektrą ir kiek mokate už elektrą iš tinklo. Pirkti brangiau? Tada naudokite savo elektrą, kai šviečia saulė.',
            ),
            (
              'Taisyklės kiekvienoje šalyje skiriasi',
              'Grynoji apskaita, atlygis už atiduotą elektrą, balkoniniai moduliai ir tinklo tarifai skiriasi pagal šalį, o kartais ir pagal regioną. Paklauskite savo tinklo operatoriaus ar energijos tiekėjo, kas taikoma jums.',
            ),
            (
              'Balkoniniai moduliai: pirmiausia patikrinkite taisykles',
              'Kai kuriose šalyse nedidelius modulius galima įjungti į lizdą. Kitose juos prijungti gali tik elektrikas.',
            ),
            (
              'Džiovyklė: tik kai esate namie',
              'Džiovyklę įjunkite tik tada, kai esate namie ir nemiegate. Po kiekvieno naudojimo išvalykite pūkų filtrą. Pasirūpinkite veikiančiu dūmų detektoriumi.',
            ),
            (
              'Prognozė čia gali būti mažiau tiksli',
              'Čia prognozė gaunama iš orų modelio, o ne iš matavimų netoliese. Debesis gali atslinkti anksčiau arba vėliau, nei rodo modelis. Pažiūrėkite ir į dangų patys.',
            ),
            // World weetjes of 27 November 2026 (world weetjes editor),
            // sources in weetjes_bronnen.dart.
            (
              'Pietų pusrutulis: vasara apie gruodį',
              'Gyvenate į pietus nuo pusiaujo? Ten vasara būna apie gruodį, o žiema apie birželį. Saulėčiausi mėnesiai ten būna apie Naujuosius metus.',
            ),
            (
              'Sausį Žemė arčiausiai saulės',
              'Vis dėlto šiaurėje tada žiema. Metų laikus lemia Žemės ašies polinkis, o ne atstumas iki saulės.',
            ),
            (
              'Saulės vidurdienis per metus keičiasi',
              'Akimirka, kai saulė aukščiausiai, vadinama saulės vidurdieniu. Per metus ji slenka, todėl ne kasdien būna tuo pačiu laikrodžio laiku.',
            ),
            (
              'Saulės moduliai mėgsta šaltį',
              'Saulės elementai paprastai geriausiai veikia esant žemai temperatūrai. Saulėta ir vėsi diena jūsų moduliams tinka.',
            ),
            (
              'Skalbimas: didžioji energijos dalis šildo vandenį',
              'Apie 90\u00A0% skalbimo mašinos energijos sunaudojama vandeniui šildyti. Vėsesnis skalbimas naudoja daug mažiau elektros.',
            ),
            (
              'Indaplovė: pilna ir be skalavimo',
              'Indaplovė, pusiau ar visai pilna, naudoja maždaug tiek pat elektros ir vandens. Skalavimas prieš tai eikvoja vandenį ir energiją: tik nubraukite likučius.',
            ),
            (
              'Džiovyklė su šilumos siurbliu: daug mažiau elektros',
              'Džiovyklė su šilumos siurbliu naudoja apie 70\u00A0% mažiau energijos nei įprasta džiovyklė.',
            ),
            (
              'Pirmasis praktiškas saulės elementas – 1954 m.',
              'Bell Telephone mokslininkai JAV 1954 m. sukūrė pirmąjį tikrai naudingą saulės elementą. Jūsų moduliai remiasi juo.',
            ),
            (
              '2025 m. saulė aplenkė vėją',
              '2025 m. saulės moduliai pasaulyje pirmą kartą pagamino daugiau elektros nei vėjo jėgainės: 2\u00A0778 TWh, 30\u00A0% daugiau nei 2024 m.',
            ),
            (
              'Beveik visur 3–5 kWh per dieną',
              '93\u00A0% žmonių gyvena šalyje, kur 1 kWp saulės modulių vidutiniškai duoda 3–5 kWh per dieną. Saulėtose šalyse gamyba per metus dažnai mažai keičiasi.',
            ),
            (
              'Ispanija: visas savaitgalis – pigus laikas',
              'Pagal Ispanijos tarifą 2.0TD šeštadienis, sekmadienis ir nacionalinės šventės, kurių data nekinta, visą dieną yra pigus laikas. Darbo dienomis elektra brangiausia nuo 10:00 iki 14:00 ir nuo 18:00 iki 22:00 (Seutoje ir Melilijoje valanda vėliau).',
            ),
            (
              'Ontarijas: labai pigi elektra naktį',
              'Pagal tarifą Ultra-Low Overnight Ontarijuje (Kanada) elektra kasnakt nuo 23:00 iki 07:00 kainuoja 3,7 cento už kWh. Darbo dienomis nuo 16:00 iki 21:00 ji kainuoja 37,7 cento. Kainos Kanados centais, OEB nustatytos nuo 2026 m. lapkričio 1 d.',
            ),
            (
              'JAV: mokesčių lengvatos saulės moduliams nebėra',
              'JAV federalinė 30\u00A0% mokesčių lengvata netaikoma saulės moduliams ar namų baterijoms, pradėtiems naudoti po 2025 m. gruodžio 31 d.',
            ),
            (
              'Visiškas Saulės užtemimas 2027 m. rugpjūčio 2 d.',
              '2027 m. rugpjūčio 2 d. saulė iki 6 minučių ir 23 sekundžių bus visai uždengta, be kita ko, Maroke, Ispanijoje, Egipte ir Saudo Arabijoje. Jūsų moduliai tuomet kurį laiką gamins daug mažiau.',
            ),
          ],
      };

  @override
  String get hulpMelding => 'Negaunate pranešimo?';
  @override
  String get hulpIntro =>
      'Android riboja programėles, kurių seniai neatidarėte. '
      'Taip pranešimai ateis toliau:';
  @override
  String get hulpAlleTelefoons => 'Visi telefonai';
  @override
  List<String> get hulpAlleStappen => const [
        'Retkarčiais atidarykite SunMoment – tada Android laiko programėlę „aktyvia“.',
        'Nustatymai → Programos → SunMoment → Akumuliatorius → pasirinkite „Neapribota“ arba išjunkite „Pristabdyti nenaudojamų programų veiklą“.',
        'Patikrinkite, ar pranešimai įjungti: Nustatymai → Programos → SunMoment → Pranešimai.',
      ];
  @override
  List<String> get hulpSamsung => const [
        'Nustatymai → Akumuliatorius → Naudojimo fone apribojimai → pašalinkite SunMoment iš „Miegančios programos“ ir „Giliai miegančios programos“.',
      ];
  @override
  List<String> get hulpXiaomi => const [
        'Nustatymai → Programos → SunMoment → Akumuliatoriaus taupymas → „Jokių apribojimų“.',
        'Įjunkite „Automatinis paleidimas“ SunMoment programėlei.',
      ];
  @override
  List<String> get hulpOnePlus => const [
        'Nustatymai → Akumuliatorius → Išplėstiniai → išjunkite optimizavimą SunMoment programėlei.',
        'Įjunkite „Automatinis paleidimas“ SunMoment programėlei.',
      ];
  @override
  String get hulpSlot =>
      'Vis tiek nėra pranešimo? Tada atidarykite programėlę: visada matysite naujausią planą.';
  @override
  String get grpPlaats => 'Vieta';
  @override
  String get grpDak => "Moduliai ir baterija";
  @override
  String get grpApparaten => 'Prietaisai';
  @override
  String get grpHulp => 'Pagalba ir informacija';
  @override
  String get gekochtKort => 'Įsigyta';
  @override
  String get gratisHierKort => 'Nemokama šiame telefone';
  @override
  String get gratisHier =>
      'Google Play negali parduoti šios programėlės jūsų telefone, todėl čia viskas nemokama.';
  @override
  String get geenApparatenKort => 'Prietaisų dar nėra';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Išjungta'
          : [
              if (ochtend != null) 'ryte $ochtend',
              if (avond != null) 'vakare $avond'
            ].join(' · ');
  @override
  String get nuLabel => 'dabar';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'saulėta',
        DayVerdict.wisselend => 'iš dalies saulėta',
        DayVerdict.weinigZon => 'mažai saulės',
      };
  // Fixer 73: one short word in the strip of coming days;
  // "iš dalies saulėta" needed three lines and was cut.
  @override
  String dagKortTegel(DayVerdict v) => switch (v) {
        DayVerdict.wisselend => 'permaininga',
        _ => dagKort(v),
      };
  @override
  String get programmaDuurVraag =>
      'Kiek trunka programa, kurią paprastai renkatės? (rodoma ekrane)';
  @override
  String get programmaDuurEco =>
      'Eco programa dažnai trunka 3–4\u00A0valandas.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      '${isToday ? 'Šiandien' : 'Rytoj'} nebeliko saulėto laiko: $names.';
  @override
  String get timerStapVraag =>
      "Kokiais žingsniais nustatomas laikmatis?";
  @override
  String timerStapHint(String uur) =>
      "Iš pradžių pusvalandžiais, vėliau valandomis? Tada pasirinkite „$uur“.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Kai laikas ilgesnis nei $grens, šio prietaiso laikmatis nustatomas tik sveikomis valandomis. Žingsniu pasirinkite „$uur“.";
  @override
  String timerMerkStapVan(String uren) =>
      "Šio prietaiso laikmačio žingsnis: $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Kiek galima nustatyti į priekį, priklauso nuo modelio.";
  @override
  String get timerLetOpKop =>
      "Prietaisas daro ką kita?";
  @override
  String get timerLetOpStart =>
      "Laikas neskaičiuojamas? Patikrinkite, ar gerai uždarytos durelės ir ar paspaudėte paleidimo mygtuką.";
  @override
  String get timerLetOpMeteen =>
      "Pradeda iš karto? Vadinasi, pasirinktas laikas trumpesnis už programą. Pasirinkite ilgesnį.";
  @override
  String get timerLetOpUit =>
      "Išjungėte prietaisą arba dingo elektra? Tada laikmatis dažnai išsitrina. Nustatykite jį iš naujo.";
  @override
  String get timerLetOpSlot =>
      "Mygtukai neveikia? Gal įjungtas užraktas nuo vaikų. Dažnai jis išjungiamas kelias sekundes palaikius mygtuką su spynele.";
  @override
  String get timerLetOpWasmiddel =>
      "Skalbiniams teks ilgai laukti? Tada geriau rinkitės miltelius, o ne skystą skalbiklį.";
  @override
  String get accuVeilig =>
      "Dviračio, paspirtuko ar motorolerio bateriją kraukite tik tada, kai esate namie ir nemiegate. Kai ji pilna, ištraukite kištuką.";
  @override
  String get voorbeeldAirco =>
      "Mobilus kondicion.";
  @override
  String get voorbeeldBroodbakmachine =>
      "Duonkepė";
  @override
  String get voorbeeldStep =>
      "Elektrinis paspirt.";
  @override
  String get voorbeeldScooter =>
      "Elektrinis motorol.";
  @override
  String get voorbeeldSlowcooker =>
      "Lėtpuodis";
  @override
  String get voorbeeldWasDroog =>
      "Skalbyklė-džiovyklė";
  @override
  String get timerMerkStopUit =>
      "Norite atšaukti? Išjunkite prietaisą.";
  @override
  String get timerMerkStopNul =>
      "Norite atšaukti? Spauskite laikmačio mygtuką, kol laikas nebus rodomas.";
  @override
  String get timerMerkStopPauze =>
      "Norite atšaukti? Pirma paspauskite paleidimą/pauzę, tada nustatykite laiką ties nuliu.";
  @override
  String get timerMerkStopStart =>
      "Norite atšaukti? Kelias sekundes laikykite nuspaudę paleidimo mygtuką.";
  @override
  String get timerMerkStopTimer =>
      "Norite atšaukti? Kelias sekundes laikykite nuspaudę laikmačio mygtuką.";
  @override
  String get timerMerkStopProgramma =>
      "Norite atšaukti? Pasirinkite kitą programą.";
  @override
  String get timerMerkStopMeteen =>
      "Jei po to dar kartą paspausite laikmačio mygtuką, programa prasidės iškart.";
  @override
  String get timerMerkStroomWeg =>
      "Dingo elektra arba buvo ištrauktas kištukas? Tada laikmatis išsitrynė. Nustatykite jį iš naujo.";
  @override
  String get timerMerkStroomKlok =>
      "Dingo elektra? Iš naujo nustatykite laikrodį ir laikmatį.";
  @override
  String get timerMerkStroomBlijft =>
      "Laikrodis veikia ir dingus elektrai.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Tarp lizdo ir šio prietaiso nedėkite laiko relės ar kito jungiklio. Naudojimo instrukcija tai draudžia.";
  @override
  String get timerMerkTeKort =>
      "Laikas trumpesnis už programą? Tada prietaisas pradeda iškart.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: kai laikmačio žingsnis yra $stap, netelpa į saulėtas valandas. Galite įjungti patys $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Laikrodyje pasirenkate tik pradžios laiką. Perkelkite jį iš programėlės.";
  @override
  String get timerMerkVensterUren =>
      "Laikrodyje pasirenkate pradžios laiką, o tada valandų skaičių. Suskaičiuokite valandas nuo pradžios iki pabaigos programėlėje.";
  @override
  String get timerMerkStopKnop =>
      "Norite atšaukti? Dar kartą paspauskite laikmačio mygtuką.";
  @override
  String get timerMerkSlotOpen =>
      "Ar įkroviklis užrakintas? Tada įkrovimas neprasidės. Pirmiausia jį atrakinkite.";
  @override
  String get timerMerkLaadklep =>
      "Prijunkite laidą ir užrakinkite automobilį. Tada per minutę paspauskite mygtuką įkrovimo dangtelyje. Tik tada automobilis laukia.";
  @override
  String get timerMerkVenster =>
      "Laikrodyje pasirenkate pradžios ir pabaigos laiką. Perkelkite juos iš programėlės.";
  @override
  String get timerLetOpSchakelklok =>
      "Nejunkite skalbyklės, džiovyklės ar indaplovės prie laiko relės ar išmaniojo kištuko. Daug gamintojų tai draudžia. Naudokite paties prietaiso laikmatį.";
  @override
  String timerMerkFout(String modellen) =>
      "Turite $modellen, pagamintą nuo 2024 m. rugpjūčio iki lapkričio? Dėl gedimo ji gali pradėti iškart. Gamintojas ją taiso nemokamai.";
  @override
  String get timerMerkStap10 =>
      "Šis prietaisas nustatomas dešimties minučių žingsniais.";
  @override
  String get timerMerkEenSchema =>
      "Įkrovimo stotelė taip pat turi tvarkaraštį? Įjunkite tik vieną, kitaip automobilis gali neįsikrauti.";
  @override
  String get apparaatRijstkoker =>
      "Ryžių virtuvas";
  @override
  String get apparaatAirco =>
      "Oro kondicionierius";
  @override
  String get timerMerkAlle =>
      "Visi";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0val.';
    return h == 0 ? '½\u00A0val.' : '$h½\u00A0val.';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? 'Bandomasis laikotarpis: liko $days ${_plural(days, one: 'diena', few: 'dienos', other: 'dienų')}'
      : 'Jūsų nemokamas bandomasis laikotarpis tuoj baigsis';
  @override
  String get ongedaanMaken => 'Anuliuoti';
  @override
  String get apparatenKiezen => 'Pasirinkti prietaisus';
  @override
  String get kiesMinstensEen => 'Pasirinkite bent vieną prietaisą.';
  @override
  String get apparaatWeg => 'Prietaisas pašalintas.';
  @override
  String get naamNodig => 'Pirmiausia įveskite pavadinimą';
  @override
  String get prijzenWissen => 'Išvalyti kainas';
  @override
  String get ogBatterijPerDag => 'Akumuliatorius pagal dienas';
  @override
  String get nachtMagWel => 'Naktį tinka';
  @override
  String get faqNietGevonden => 'Klausimas nerastas.';
  @override
  String get faqZoeken => 'Ieškoti klausimuose';
  @override
  String get accuInvullen => 'Įrašyti namų bateriją';
  @override
  String get feedbackEerstBericht => 'Pirmiausia parašykite žinutę';
  @override
  String get widgetHandmatig =>
      'Neveikia? Palaikykite pirštą pradžios ekrane ir pasirinkite Valdikliai → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Ne anksčiau nei $tijd: vakarinis pranešimas yra apie rytojų.';
  @override
  String get huisNietBijgewerkt =>
      'Dar neatnaujinta. Bandykite dar kartą vėliau.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Nėra interneto ryšio. Namų ūkis bus atnaujintas, kai tik vėl bus ryšys.';
  @override
  String get aiSyncHalf =>
      'Tai, ką padarė kiti namiškiai, jau gauta. Tai, ką padarė šis telefonas, bus išsiųsta kitą kartą.';
  @override
  String get aiWachttijdVoorbij =>
      'Laukimo laikas baigėsi. Bandykite dar kartą dabar.';
  @override
  String get aiNieuweCodeLater =>
      'Kiti telefonai apie tai sužinos, kai tik vėl bus ryšys.';
  @override
  String get huisNuBijwerken => 'Atnaujinti dabar';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automatinė atsarginė kopija';
  @override
  String get backupUitleg =>
      'Programėlė pati įrašo jūsų duomenų kopiją į jūsų pasirinktą aplanką, pavyzdžiui, Dokumentai arba SD kortelė. Tai vyksta, kai atidarote programėlę: kartą per savaitę, o po pakeitimo – ne dažniau kaip kartą per dieną. Lieka 2 naujausios kopijos. Prieš jums atidarant failą, programėlė ten įrašo ir kopiją. Ji lieka, kol patys jos neištrinate. Paskyros nereikia, ir programėlė mums nieko nesiunčia. Ar aplankas yra tik šiame telefone? Tada kopiją prarasite, jei telefoną pamesite arba jis suges. Todėl geriau rinkitės SD kortelę arba kartais perkelkite failus ir kitur.';
  @override
  String backupMap(String map) => 'Aplankas: $map';
  @override
  String backupLaatste(String datum) => 'Paskutinė kopija: $datum';
  @override
  String get backupNogGeen =>
      'Kopijos dar nėra.';
  @override
  String get backupNu =>
      'Daryti kopiją dabar';
  @override
  String get backupAndereMap =>
      'Pasirinkti kitą aplanką';
  @override
  String get backupGeenToegang =>
      'Programėlė nebepasiekia aplanko. Pasirinkite aplanką iš naujo.';
  @override
  String get backupMislukt =>
      'Paskutinė kopija nepavyko. Programėlė bandys vėliau.';
  @override
  String get backupNietNodig =>
      "Nauja atsarginė kopija dabar nepadaryta. Paskutinė kopija vis dar yra jūsų aplanke.";
  @override
  String get backupNuNiet =>
      "Dabar atsarginė kopija nebuvo sukurta. Bandykite vėliau dar kartą.";
  @override
  String get backupTerugzetten =>
      'Atkurti? Bakstelėkite „$verhuisOpenen“ ir pasirinkite naujausią to aplanko failą.';
  @override
  String get backupIphone =>
      'iPhone ar iPad jūsų duomenys yra paties įrenginio atsarginėje kopijoje (iCloud arba kompiuteryje), jei ji įjungta.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Šiandien vis dėlto kas nors bus namie"
      : "Rytoj vis dėlto kas nors bus namie";
  @override
  String nogEenWas(String van, String tot) =>
      "Turite dar skalbinių? Įjunkite tarp $van ir $tot, ir šis skalbimas taip pat veiks daugiausia iš saulės.";
  @override
  String nogTeKomen(String kwh) => "Dar laukiama: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Taip pat tinka: įjungti $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Geresnis vertimas? Praneškite mums';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Jūsų pačių suvartota kWh vertesnė maždaug $bedrag nei į tinklą atiduota kWh.";
  @override
  String get regelWaardeSchatting =>
      "Tai atsargus įvertis. Jį apskaičiavome patys pagal toliau nurodytą šaltinį.";
  @override
  String regelTotEnMet(String datum) =>
      "Galioja iki $datum imtinai";
  @override
  String get regelAlleenOnderzoek =>
      "Oficialaus šaltinio nerasta. Tai mūsų pačių tyrimo duomenys.";
  @override
  String get regelSalderenUitleg =>
      "Į tinklą atiduotą elektrą galite atimti iš elektros, kurią paimate iš tinklo.";
  @override
  String get regelIedereenSaldeert =>
      "Čia visi, turintys saulės modulius, naudojasi grynąja apskaita.";
  @override
  String get regelPiekKwartier =>
      "Dalis jūsų tinklo mokesčio priklauso nuo tų 15 minučių, per kurias tą mėnesį suvartojote daugiausia. Daug didelių prietaisų vienu metu jį padidina.";
  @override
  String get regelPiekVermogen =>
      "Ar vienu metu naudojate daugiau elektros nei jūsų bazinė galia? Tada ta papildoma dalis kainuoja daugiau už kWh. Daugumai namų ūkių tai kol kas mažai ką keičia.";
  @override
  String regelStekkerTot(int watts) =>
      "Į kištukinį lizdą jungiamų saulės modulių rinkinys iš viso gali tiekti ne daugiau kaip $watts\u00A0W.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Tik tiems, kurie dar turi senąją tvarką: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Grynosios apskaitos nebėra";
  @override
  String get regelFeitSalderen =>
      "Grynosios apskaitos nebėra. Mokate energijos mokestį ir PVM už visą elektrą, kurią paimate iš tinklo. Į tinklą atiduota elektra jo nebesumažina.";
  @override
  String get regelFeitMinimumTitel =>
      "Mažiausias atlygis už atiduotą elektrą";
  @override
  String get regelFeitMinimum =>
      "Ar turite vieną tiekėją ir pirkimui, ir atidavimui į tinklą, bei įprastą namų prijungimą? Tada už atiduotą elektrą gaunate bent pusę sutartos elektros kainos (be energijos mokesčio ir PVM). Ši taisyklė galioja 2027, 2028 ir 2029 m.";
  @override
  String get regelFeitKostenTitel =>
      "Atidavimo į tinklą mokesčiai";
  @override
  String get regelFeitKosten =>
      "Ar tiekėjas ima mokestį už elektrą, kurią atiduodate į tinklą? Nuo 2027 m. šie mokesčiai sąskaitoje nurodomi už kWh. Kaip tiekėjas juos apskaičiuoja, parašyta jūsų sutartyje.";
  @override
  String get regelFeitBatterijTitel =>
      "Dvigubas energijos mokestis su namų baterija";
  @override
  String get regelFeitBatterij =>
      "Ar turite namų bateriją? Nuo 2027 m. tiekėjas gali padaryti taip, kad energijos mokesčio nemokėtumėte du kartus už elektrą, kurią sukaupiate ir vėl atiduodate į tinklą. Jis neprivalo to daryti. Paklauskite savo tiekėjo.";
  @override
  String get regelFeitTijdTitel =>
      "Planas su kainomis pagal valandą";
  @override
  String get regelFeitTijd =>
      "Dideli tiekėjai privalo pasiūlyti planą, kurio kaina kinta pagal paros laiką, jei turite išmanųjį skaitiklį. Paprašykite jo savo tiekėjo.";
  @override
  String get regelFeitOverschotTitel =>
      "Perteklius įskaitomas kas mėnesį";
  @override
  String get regelFeitOverschot =>
      "Taikant supaprastintą kompensavimą, į tinklą atiduota elektra įskaitoma kas mėnesį ir niekada nėra vertesnė už tą mėnesį iš tinklo paimtą elektrą. Kas lieka, prarandama.";
  @override
  String get regelFeitNegatiefTitel =>
      "Neigiamų kainų metu atlygio nėra";
  @override
  String get regelFeitNegatief =>
      "Naujesnės saulės elektrinės gali negauti atlygio už į tinklą atiduotą elektrą, kol biržos kaina yra neigiama. Tuo metu naudokite savo saulės elektrą, pavyzdžiui, skalbimo mašinai.";
  @override
  String get regelFeitExportgrensTitel =>
      "Į tinklą ne daugiau kaip 60\u00A0%";
  @override
  String get regelFeitExportgrens =>
      "Kol neįrengtas išmanusis skaitiklis, iki 2027 m. pradėjusiems veikti saulės moduliams su supirkimo tarifu gali būti leidžiama tiekti į tinklą tik iki 60\u00A0% savo galios. Kas viršija, prarandama: saulėtą vidurdienį sunaudokite patys, pavyzdžiui, automobiliui, vandens šildytuvui ar namų baterijai.";
  @override
  String get regelFeitExportHelftTitel =>
      "Moduliai nuo 2027 m.: į tinklą iki 50\u00A0%";
  @override
  String get regelFeitExportHelft =>
      "Saulės moduliams, pradedantiems veikti 2027 m. ar vėliau, gali būti leidžiama tiekti į tinklą tik iki 50\u00A0% savo galios, kol neįrengtas išmanusis skaitiklis su valdymo įtaisu. Nuo 20\u00A0kWp riba gali likti ir po to. Iki 2\u00A0kWp ši riba netaikoma. Likusią dalį saulėtą vidurdienį sunaudokite patys.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Tinklo mokestis pagal valandą";
  @override
  String get regelFeitNettariefTijd =>
      "Su šilumos siurbliu, įkrovikliu ar namų baterija, kuriuos tinklo operatorius gali valdyti (§ 14a), ir išmaniuoju skaitikliu galite pasirinkti tinklo mokestį, kuris keičiasi pagal paros laiką. Tinklo operatorius valandas nustato kasmet.";
  @override
  String get regelFeitExportVastTitel =>
      "Devynerius metus šiek tiek daugiau už patiektą elektrą";
  @override
  String get regelFeitExportVast =>
      "PG&E ir SCE klientai, kurie iki 2027 m. pabaigos pateikia prašymą prijungti naujus modulius, devynerius metus gauna šiek tiek didesnį kreditą už į tinklą patiektą elektrą.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problema su tiekėju?";
  @override
  String regelFeitHulp(String naam) =>
      "Pirmiausia pateikite skundą įmonei. Nepavyko išspręsti? $naam jums padės nemokamai.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Parama namų baterijai mažėja";
  @override
  String get regelFeitAccusubsidie =>
      "Valstybės parama namų baterijai mažėja etapais. Svarbi diena, kai baterija įrengiama, o ne diena, kai ją užsakote.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Jokio mokesčio už į tinklą atiduotą elektrą";
  @override
  String get regelFeitBelastingvrij =>
      "Nemokate pajamų mokesčio nuo to, ką gaunate už iš namų į tinklą atiduotą elektrą, iki metinės ribos.";
  @override
  String get regelFeitKortingWegTitel =>
      "Mokesčio lengvatos už atiduotą elektrą nebėra";
  @override
  String get regelFeitKortingWeg =>
      "Už elektrą, kurią atiduodate į tinklą nuo 2026 m., mokesčio lengvatos nebegaunate. Todėl savo saulės elektrą naudoti namuose dabar verta labiau nei anksčiau.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Fiksuota kaina baigiasi po 10 metų";
  @override
  String get regelFeitTienJaarPrijs =>
      "Už savo saulės elektrą fiksuotą kainą gaunate 10 metų. Paskui pasirinkite naują pirkėją arba daugiau elektros naudokite namuose. Be naujos sutarties už ją nieko negausite.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Senoji tvarka galioja 10 metų";
  @override
  String get regelFeitTienJaarOud =>
      "Ar jums vis dar taikoma senoji tvarka, kai į tinklą atiduota elektra atimama iš jūsų suvartojimo? Ji baigiasi praėjus 10 metų nuo saulės elektrinės paleidimo. Susiraskite tą datą. Po jos išmintingiau saulės elektrą naudoti namuose.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Parama saulės elektrinei namuose";
  @override
  String get regelFeitSubsidiePanelen =>
      "Galite gauti valstybės paramą saulės elektrinei ant savo namo. Kreipkitės oficialioje svetainėje PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Dabar be PVM: saulės elektrinės ir baterijos";
  @override
  String get regelFeitGeenBtw =>
      "Įsirengiate saulės elektrinę arba namų bateriją? Dabar PVM nemokate. Vėliau jis bus 5\u00A0%. Jei perkate be įrengimo, PVM mokate.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Daugiau už elektrą įtemptomis valandomis";
  @override
  String get regelFeitPiekVergoeding =>
      "Tinklo operatoriai privalo mokėti už elektrą, kurią namai atiduoda įtemptomis valandomis. Paklauskite tiekėjo, kurios tai valandos ir kiek gausite.";
  @override
  String get regelFeitUurprijsTitel =>
      "Pasirinkite valandines kainas";
  @override
  String get regelFeitUurprijs =>
      "Ar už atiduotą elektrą vis dar gaunate mėnesio kainą? Galite paprašyti tiekėjo valandinių kainų. Tada jums gali išmokėti didesnę likučio dalį. Grįžti prie mėnesio kainos nebegalėsite.";
  @override
  String get regelFeitAftrekTitel =>
      "Mokesčio lengvata už 2026 m. saulės elektrinę";
  @override
  String get regelFeitAftrek =>
      "Ar 2026 m. namuose įsirengėte saulės elektrinę ir už ją sumokėjote? Dalį galite atimti iš pajamų mokesčio. Nurodykite tai 2026 m. deklaracijoje ir išsaugokite sąskaitas.";
  @override
  String get regelFeitDelenTitel =>
      "Dalijimasis saulės elektra";
  @override
  String get regelFeitDelen =>
      "Nepanaudota saulės elektra per tinklą galite dalytis su kitais adresais, pavyzdžiui, su šeima ar kaimynais. Pirmiausia tai reikia užregistruoti. Taisykles rasite šaltinyje.";
  @override
  String get regelFeitVerlooptTitel =>
      "Jūsų kreditas baigiasi";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Kreditas už atiduotą elektrą galioja $maanden mėn. Po to jis nebeatimamas iš sąskaitos. Panaudokite jį laiku.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Panaudokite kreditą kitiems namams";
  @override
  String get regelFeitAnderHuis =>
      "Ar liko kredito už atiduotą elektrą? Jį galite panaudoti ir kitiems jūsų vardu registruotiems namams, jei tinklo operatorius arba tiekėjas tas pats. Pasiteiraukite.";
  @override
  String get regelFeitPerMaandTitel =>
      "Užskaitoma kas mėnesį";
  @override
  String get regelFeitPerMaand =>
      "Atiduota elektra užskaitoma tik su elektra, kurią tą patį mėnesį paimate iš tinklo. Todėl saulėtais mėnesiais kuo daugiau elektros naudokite namuose.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Užregistruokite saulės elektrinę";
  @override
  String get regelFeitAanmelden =>
      "Prie tinklo prijungtą saulės elektrinę privaloma užregistruoti Eskom arba savo savivaldybėje. Ar elektrą gaunate tiesiai iš Eskom? Tada iki 50 kVA sistemų registracija kol kas nemokama.";
  @override
  String get regelFeitContractTitel =>
      "Norite pinigų už elektrą? Sudarykite sutartį";
  @override
  String get regelFeitContract =>
      "Pinigų už atiduotą elektrą gaunate tik tada, jei turite sutartį su pirkėju. Be sutarties jūsų elektra į tinklą patenka nemokamai.";
  @override
  String get regelFeitHelftTitel =>
      "Galite parduoti iki pusės";
  @override
  String get regelFeitHelft =>
      "Paprastai į tinklą galite parduoti iki pusės savo stogo elektros. Namų ūkiui dėl to nereikia registruoti verslo.";
  @override
  String get regelFeitKortingOverTitel =>
      "Liko mokesčio kredito iš ankstesnių metų?";
  @override
  String get regelFeitKortingOver =>
      "Po 2025 m. įrengtoms saulės elektrinėms federalinio mokesčio kredito nebėra. Ar liko dalis ankstesnio kredito? Galite ją perkelti į kitą deklaraciją.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Senoji tvarka baigiasi konkrečią dieną";
  @override
  String get regelFeitOudeDatum =>
      "Ar jums vis dar taikoma senoji tvarka, kai į tinklą atiduota elektra atimama iš jūsų suvartojimo? Visiems ji baigiasi čia nurodytą dieną. Po jos išmintingiau saulės elektrą naudoti namuose.";
  @override
  String get regelFeitMeldNaTitel =>
      "Nauja saulės elektrinė? Užregistruokite ją";
  @override
  String regelFeitMeldNa(String naam) =>
      "Užregistruokite naują saulės elektrinę: $naam. Jei tai padarysite per keturias savaites nuo paleidimo, suspėsite laiku.";
  @override
  String get regelNetbeheerderDno =>
      "pas savo regiono tinklo operatorių (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Pirma registruokite, tada įjunkite";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Užregistruokite saulės elektrinę prieš jai pradedant gaminti elektrą: $naam. Dažnai tai padaro montuotojai. Pasiteiraukite.";
  @override
  String get regelFeitNulBtwTitel =>
      "Namų saulės elektrinei PVM netaikomas";
  @override
  String get regelFeitNulBtw =>
      "Įsirengiate saulės elektrinę ant savo namo? Už modulius ir įrengimą PVM nemokate.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Maža elektrinė? Pajamų mokesčio nėra";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Parduodate savo namo saulės elektrinės elektrą? Jei elektrinė maža, pajamų mokesčio už tai nemokate. Šaltinyje rasite, iki kokio dydžio tai galioja.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Atlygis mokamas 20 metų";
  @override
  String get regelFeitTwintigJaar =>
      "Įstatymo nustatytas atlygis už į tinklą atiduotą elektrą mokamas 20 metų. Pasitikrinkite, kada jis baigiasi jums. Tada laiku pasirinksite ką nors nauja.";
  @override
  String get regelFeitUurMarktTitel =>
      "Atlygis priklauso nuo to momento kainos";
  @override
  String get regelFeitUurMarkt =>
      "Neturite kito susitarimo su tinklo operatoriumi? Tada atlygis už į tinklą atiduotą elektrą priklauso nuo to momento rinkos kainos. Saulėtomis valandomis ji gali būti maža. Mažoms elektrinėms lieka mažiausias atlygis.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Avariniu atveju galia mažinama nuotoliu";
  @override
  String get regelFeitOpAfstand =>
      "Naujų saulės elektrinių galią turi būti galima sumažinti arba išjungti jas nuotoliu. Tai daroma tik elektros tinklo avarijos atveju, kaip paskutinė priemonė. Kartais tai galioja tik nuo tam tikro dydžio.";
  @override
  String get regelFeitStopcontactTitel =>
      "Saulės elektra dingus elektrai";
  @override
  String get regelFeitStopcontact =>
      "Dingo elektra? Daug saulės elektrinių turi avarinį režimą su atskiru kištukiniu lizdu. Jau dabar išsiaiškinkite, kur tas lizdas ir kaip įjungti avarinį režimą.";
  @override
  String get regelFeitSteunTitel =>
      "Parama saulės elektrinei namuose";
  @override
  String regelFeitSteun(String naam) =>
      "Saulės elektrinei ant jūsų namo yra parama: $naam. Šaltinyje pasitikrinkite, ar galite ją gauti. Padarykite tai prieš ką nors užsakydami.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Paprastas vaizdas';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Rodo tik tai, ką reikia daryti dabar, didelėmis raidėmis.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Daugiau kontrasto';
  @override
  String get meerContrastUitleg =>
      'Tamsesnis tekstas ir aiškesni kraštai, net jei telefonas to neprašo.';
  @override
  String get planAlleTijden =>
      'Visi laikai ir pažymėjimas';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: '$n prietaisas · paleidimo laikas, mygtukas ir kodėl', few: '$n prietaisai · paleidimo laikai, mygtukai ir kodėl', other: '$n prietaisų · paleidimo laikai, mygtukai ir kodėl');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${const [
        'sausio', 'vasario', 'kovo', 'balandžio', 'gegužės', 'birželio',
        'liepos', 'rugpjūčio', 'rugsėjo', 'spalio', 'lapkričio', 'gruodžio'
      ][d.month - 1]} ${d.day} d., ${weekdagLang(d.weekday)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'Programėlė dar nežino, kaip mokate už elektrą. Todėl ji dar neduoda laiko. Pažiūrėkite į sąskaitą: jei joje yra dvi skirtingos kainos už kWh, turite pigesnes valandas.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Ar tikrai? Ant akumuliatoriaus dažnai nurodyta Ah. $ah\u00A0Ah esant $volt\u00A0V yra $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Kornvalio ugniagesiai pataria nepalikti skalbimo mašinos ar džiovyklės veikti naktį. Geriau ne naktį?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Automobilis: kraukite nuo $from iki $to $amps\u00A0A srove fazei. Lėtas krovimas padeda išlaikyti mažą didžiausią mėnesio galią.';
  @override
  String get ampMinVraag =>
      "Kokia mažiausia jūsų automobilio įkrovimo srovė?";
  @override
  String get autoTraagVerlies =>
      'Lėtai įkraunant automobilio įkroviklyje prarandama šiek tiek daugiau elektros.';
  @override
  String get frTempoNoot =>
      'Tempo: programėlė dar nežino dienos spalvos. Ji kiekvieną dieną skaičiuoja kaip mėlyną. Raudonomis dienomis brangios valandos kainuoja daug daugiau.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Pirmiausia pasirinkite atsakymą.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Moduliai: $dak, $wp vienam moduliui'
      '${hoek == null ? '' : ', posvyris $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Laikas pasikeitė.'
      '${clockChanged ? ' Laikrodžiai persukti viena valanda.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Rasta vietovių: $n';
  @override
  String plaatsGekozen(String naam) => 'Pasirinkta: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Persikraustėte toje pačioje vietovėje?';
  @override
  String get helpGetallenFout =>
      'Programėlė dabar negali nuskaityti skaičių. Bandykite dar kartą. Nepavyksta? Tada tiesiog atsiųskite mums įprastą žinutę.';
  @override
  String get checkGetallenFout => 'Programėlė dabar negali nuskaityti skaičių. Bandykite dar kartą.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Rodomas vietovės laikas: $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Jūsų vietovės elektros kainoms ir pigioms valandoms, taip pat orams. Jokio adreso, jokio GPS: pakanka netoliese esančios vietovės.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Saulėtos dienos: kasdien nuo $van iki $tot. Pranešime jums, kai tai pasikeis.';
  @override
  String get nieuweTelefoonBackup =>
      'Automatinė atsarginė kopija šiame telefone išjungta.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "Viskas prieinama: $dagen ${_plural(dagen, one: 'diena', few: 'dienos', other: 'dienų')}. Vėliau nemokamas lieka saulėčiausias šiandienos laikas; už visa kita mokate vieną kartą, jei norite.";
  @override
  String get welkomAuto =>
      "Tai tinka ir jūsų elektromobiliui.";
  @override
  String get boilerKlokSeizoenDal =>
      "Vandens šildytuvas: šiomis savaitėmis per mažai saulės. Tegul šildo pigiomis valandomis.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Vandens šildytuvas: šiomis savaitėmis per mažai saulės. Laikas jūsų sąskaitai neturi įtakos.";
  @override
  String get boilerVoetDal =>
      "Žiemą trūksta karšto vandens? Pigiomis valandomis pridėkite antrą šildymo laiką. Nenustatykite vandens šildytuvo žemiau 60\u00A0°C.";
  @override
  String get boilerVoetEenPrijs =>
      "Žiemą trūksta karšto vandens? Pridėkite antrą šildymo laiką. Nenustatykite vandens šildytuvo žemiau 60\u00A0°C.";
  @override
  String get anderBalkonVraag =>
      "Ir kitas balkonas?";
  @override
  String get anderBalkonJa =>
      "Taip, kita vieta";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Jūsų nauja vieta: $name. Ar jūsų balkono rinkinys dabar pakabintas kitaip? Tada programėlė ištrins šešėlį, jūsų inverterio galią ir praėjusių metų gamybą. Dings ir tai, ką programėlė išmoko apie jūsų balkono rinkinį. Jūsų žurnalas ir sutaupymas liks."
      : "Jūsų nauja vieta: $name. Kitas stogas ar kiti moduliai? Tada programėlė ištrins šešėlį, jūsų inverterio galią ir praėjusių metų gamybą. Dings ir tai, ką programėlė išmoko apie jūsų modulius. Jūsų žurnalas ir sutaupymas liks.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'mažiau nei $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Turite atsarginę kopiją? Tada ją atkurkite.';
  @override
  String get onleesbaarBackupKnop => 'Atkurti atsarginę kopiją';
  @override
  String allesWissenBackupMap(String map) =>
      'Jūsų atsarginės kopijos aplanke „$map“ lieka. Jas galite ištrinti patys.';
  @override
  String get toegankelijkheid => 'Prieinamumas';
  @override
  String huisVerhuisdDoor(String naam) =>
      'Naują kodą sukūrė: $naam. Paprašykite naujo kodo ir įveskite jį žemiau.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Kažkas iš namiškių sukūrė naują kodą. Paprašykite naujo kodo ir įveskite jį.'
      : 'Naują kodą sukūrė: $naam. Paprašykite naujo kodo ir įveskite jį.';
  @override
  String get huisNieuweCodeTitel => 'Naujas susiejimo kodas';
  @override
  String get huisCodeInvullen => 'Įvesti kodą';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Daugiau nerodyti';
  @override
  String get tegelLabel => 'Kada įjungti?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Prie prietaiso';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam įsijungs apie $aan, baigs apie $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Šiam metų laikui tai gera diena.';
  @override
  String get maandZonMinder =>
      'Saulės buvo mažiau nei įprasta šiam metų laikui. Taip lėmė orai, ne jūs.';
  @override
  String get maandZonMeer =>
      'Saulės buvo daugiau nei įprasta šiam metų laikui.';
  @override
  String get maandZonGewoon =>
      'Saulės buvo maždaug tiek, kiek įprasta šiam metų laikui.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Laikas mažai svarbus: įjungti tarp $van ir $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: laikas mažai svarbus, įjungti tarp $van ir $tot";
  @override
  String get heelGoedMoment => "Labai geras metas";
  @override
  String get goedMoment => "Geras metas";
  @override
  String get prijsVastZonSchatting =>
      "Rytojaus kainos jau žinomos. Kiek bus saulės, kol kas tik prognozė.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Paskutinė kopija: ${datumEind(datum)} Patikrinta: failą galima perskaityti.';
  @override
  String get backupNietLeesbaar =>
      'Naujos kopijos nepavyko teisingai perskaityti. Ankstesnės kopijos lieka. Programėlė bandys vėliau.';
  @override
  String verhuisInhoud(int beurten) =>
      'Įrašų šio failo žurnale: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Viskas, ką programėlė patikrino';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Orų prognozė dar negauta.'
      : 'Orų prognozė paskutinį kartą gauta: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Programėlė daro prielaidą, kad:';
  @override
  String aannameChipHoek(int hoek) =>
      'posvyris $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt vienam moduliui';
  @override
  String get aannameChipsKlopt =>
      'Teisingai';
  @override
  String get aannameChipsHint =>
      'Palieskite, kad pakeistumėte nustatymuose.';
  @override
  String get snelVragen =>
      'Dabar ar vėliau?';
  @override
  String get snelVragenUitleg =>
      'Kiek saulės gausite, jei paleisite kitu metu.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Paleisite $tijd, kaip suplanuota? Tada ${approxPercent(pct)} elektros ateis iš jūsų pačių saulės.';
  @override
  String snelNu(int pct) =>
      'Paleisite dabar? Tada bus ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Geriau vėliau? Tada paleiskite ne vėliau kaip $tijd. Tai beveik taip pat gerai.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Ar reikia per $duur? Tada paleiskite $tijd. Tada ${approxPercent(pct)} ateis iš jūsų pačių saulės.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Nauja prognozė: dabar pradžia $nu (anksčiau $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Saulės užtemimas $venster: čia mėnulis uždengs iki maždaug ${percent(procent)} saulės. Jūsų moduliai tada pagamins mažiau elektros.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Ypatingos valandos šiandien';
  @override
  String get specialTitel =>
      'Ypatingos valandos, tik šiandien';
  @override
  String get specialUitleg =>
      'Ar elektros tiekėjas ar tinklo operatorius atsiuntė žinutę apie šiandien? Įrašykite valandas čia. Programėlė šiandien planuos aplink jas. Rytoj jų nebeliks.';
  @override
  String get specialLieverNiet =>
      'Tada geriau nenaudoti elektros';
  @override
  String get specialJuist =>
      'Tada kaip tik naudoti elektrą (nemokamai ar labai pigiai)';
  @override
  String get specialVan =>
      'Nuo kelintos valandos?';
  @override
  String get specialTot =>
      'Iki kelintos valandos?';
  @override
  String get specialFout =>
      'Pabaiga turi būti po pradžios.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Paprašėte šiandien nuo $from iki $to nenaudoti elektros. Programėlė tada nieko neplanuoja.'
      : 'Nurodėte, kad šiandien nuo $from iki $to elektra nemokama ar labai pigi. Programėlė renkasi tas valandas, kai gali.';
  @override
  String get prijsVanafKnop =>
      'Nauja kaina nuo datos';
  @override
  String get prijsVanafUitleg =>
      'Pavyzdžiui, nauja sutartis nuo sausio 1 d. Diena gali būti ir jau praėjusi. Iki tos dienos programėlė skaičiuoja su dabartine kaina, po to su nauja. Tai, ką sutaupėte ankstesniais metais, ir toliau skaičiuojama senąja kaina. Bet tai, ką sutaupėte tais metais iki tos dienos, tada skaičiuojama nauja kaina.';
  @override
  String get prijsVanafDag =>
      'Nuo';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'Nuo $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'Programėlė laikosi $min\u00A0min. atstumu nuo pigių valandų pradžios ir pabaigos, jei programa dar telpa. Jūsų skaitiklio laikrodis gali šiek tiek skirtis. Šį $min\u00A0min. atstumą programėlė pasirinko pati.';
  @override
  String margeRandPastNiet(int min) =>
      'Paliekant $min\u00A0min. tarpą nuo pigių valandų pradžios ar pabaigos, ši programa netelpa. Todėl ji arti krašto. Tad tiksliai laikykitės šio laiko.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Ar prieš saulę stovi medis arba namas? Pasirinkite, iki kelintos arba nuo kelintos valandos jūsų moduliai yra šešėlyje. Tomis valandomis programėlė skaičiuoja tik dangaus šviesą, ne pačią saulę. Programėlė įsimena dieną, kai tai pasirenkate. Kitais mėnesiais saulė būna kitur; tada programėlė pati perskaičiuoja laiką. Medis, kuris numeta lapus, šios taisyklės nesilaiko.";
  @override
  String get terugleverGrens =>
      "Jūsų inverteris gali atiduoti į tinklą daugiausia";
  @override
  String get terugleverGrensUitleg =>
      "Tuščia = ribos nėra. Ją žino jūsų tinklo operatorius arba montuotojas. Programėlė ją naudoja tik baterijos įkrovimo laikui.";
  @override
  String accuLaadPas(String tijd) =>
      "Šiandien leiskite baterijai krautis tik nuo maždaug $tijd. Tada jai dar liks vietos, kai turėsite daugiau saulės elektros, nei galite atiduoti į tinklą. Ne kiekviena baterijos programėlė leidžia nustatyti pradžios laiką.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Rytoj leiskite baterijai krautis tik nuo maždaug $tijd. Tada jai dar liks vietos, kai turėsite daugiau saulės elektros, nei galite atiduoti į tinklą. Ne kiekviena baterijos programėlė leidžia nustatyti pradžios laiką.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Jei saulė bus tokia, kaip tikimasi, taip išsaugosite apie $kwh\u00A0kWh saulės energijos, kuri kitaip būtų prarasta virš jūsų $watt\u00A0W tiekimo į tinklą ribos.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment dar negali naudoti kameros. Leiskite naudoti kamerą telefono nustatymuose. Arba įklijuokite ar įveskite kodą.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "Vokietijoje ir Liuksemburge taip pat mokate tinklo mokestį už kWh (Netzentgelt). Jis yra jūsų sąskaitoje. Pridėkite jį prie „$allInBelasting“.";
  @override
  String get allInEnerginet =>
      "Programėlė neprideda „Energinet“ tinklo tarifo ir sistemos tarifo. Jūsų sąskaitoje jie nurodyti atskirai. Pridėkite juos prie „$allInBelasting“.";
  @override
  String get contractNorgespris =>
      "Turite Norgespris? Tada rinkitės „$contractEen“. Su Norgespris elektros kaina kiekvieną valandą ta pati.";
  @override
  String get tariefPrijzenGelijk =>
      "Jūsų kainos vienodos. Tada laikas jūsų sąskaitai neturi reikšmės. Geriau rinkitės „$contractEen“.";
  @override
  String get blokGelijk =>
      'Pradžia ir pabaiga sutampa. Pasirinkite kitą pabaigos laiką.';
  @override
  String get alNetUrenAlEr =>
      "Šios valandos jau yra sąraše.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Suapvalinta iki pilnų valandos ketvirčių: $uren.";
  @override
  String get blokHalf =>
      'Pasirinkite pradžios ir pabaigos laiką. Kitaip šis blokas neskaičiuojamas.';
  @override
  String get prijsAndereOok =>
      'Įveskite ir kitą kainą.';
  @override
  String contractLiepKop(String datum) =>
      "Jūsų sutartis galiojo iki ${datumEind(datum)} Ar jūsų pigios valandos ir kaina vis dar teisingos?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Su valandinėmis kainomis, kurias programėlė dabar žino, mokėtumėte apie $verschil už kWh mažiau nei su šia fiksuota kaina. Viena ar dvi dienos mažai pasako apie visus metus.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Su valandinėmis kainomis, kurias programėlė dabar žino, ši fiksuota kaina būtų apie $verschil už kWh mažesnė. Viena ar dvi dienos mažai pasako apie visus metus.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Nustatysite vėliau? Tinkamą nustatymą tada matysite programėlėje.';
  @override
  String get gisterenAlGezet => 'Laikmatį nustatėte jau vakar vakare? Palikite jį taip.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Nustatysite vėliau? Pasirinkite nustatymą, su kuriuo jis baigs apie $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: tegul programa prasideda rytoj apie $tijd.';
  @override
  String get prijsVanafKosten =>
      'Ar keičiasi ir mokestis už atiduotą elektrą? Tą dieną pakeiskite jį patys.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Laikas sąskaitai mažai keičia';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Jūsų šilumos siurblys pats sunaudoja saulę. Jūsų prietaisams lieka per mažai.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "nėra";
  @override
  String stroomkaartGoedkoop(String tijden) => "Pigu: $tijden";
  @override
  String get stroomkaartTikHint => "Palieskite valandą, kad matytumėte daugiau.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Lieka nemokama: šiandienos pigios valandos ir, kai bus žinomos kainos, rytojaus.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag vienas prietaiso ciklas gali gauti ${approxKwh(kwhDag)} savos saulės, ${isToday ? 'šiandien' : 'rytoj'} ${approxKwh(kwhNu)}. Programėlė sako „atidėkite“ tik tada, kai vėlesnė diena duoda bent $grens\u00A0kWh daugiau.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag vienas prietaiso ciklas gali gauti ${approxKwh(kwhDag)} savos saulės, ${isToday ? 'šiandien' : 'rytoj'} ${approxKwh(kwhNu)}. ${isToday ? 'Šiandien' : 'Rytoj'} nėra gero saulėto momento jūsų prietaisams, tą dieną tikriausiai bus.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Tie patys moduliai? Tada programėlė ištrins šešėlį ir tai, ką išmoko apie jūsų modulius. Jūsų moduliai${batterij ? ' ir baterija' : ''} liks.";
  @override
  String get verhuisKoppelVraag =>
      "Ar prijungti įrenginiai keliauja kartu?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Prijungta: $namen.\n\nJei juos pasiimate, palikite ryšius. Jie lieka senoje vietoje? Tada programėlė nustoja skaityti ir ištrina jų raktus bei slaptažodžius iš šio telefono. Pasiimate tik dalį? Dabar palikite visus, o likusius atjunkite skiltyje „$plek“.";
  @override
  String get verhuisKoppelHoud => "Palikti ryšius";
  @override
  String get verhuisKoppelWeg => "Ištrinti ryšius";
  @override
  String verhuisOokGewist(String namen) => 'Taip pat ištrinama: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Pasirinkus „$ja“ taip pat ištrinama: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Įveskite skaičių nuo $van iki $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Taip pat ištrinamos jūsų elektros kainos ir atsakymai apie sutartį.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Šis laikmatis nesiekia toliau, nei trunka programa. Tada programėlė parodo laiką, kada įjungti prietaisą patiems.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Programėlę nustatėte iš naujo? Tada pasirinkite „$bestand“. Jame yra jūsų ankstesni duomenys.";
  @override
  String get backupTelefoonKwijt =>
      "Aplankas yra šiame telefone? Tada kopija dings, jei telefoną pamesite ar jis suges. Todėl kartais išsaugokite failą ir kitur.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Programėlė pirmiausia įrašo dabartinių jūsų duomenų kopiją į atsarginių kopijų aplanką. Kopijos pavadinime yra „voor-overzetten“.";
  @override
  String get verhuisKopieMislukt =>
      "Kopijos padaryti nepavyko. Niekas nepasikeitė. Vis tiek norite perkelti duomenis? Tada pirmiausia išjunkite automatinę atsarginę kopiją.";
  @override
  String get backupVoorOverzetten =>
      "Norite grįžti į būseną prieš perkeliant failą? Tada pasirinkite failą, kurio pavadinime yra „voor-overzetten“.";
  @override
  String get backupGemaakt => "Atsarginė kopija padaryta.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Ar turite skaitmeninį skaitiklį ir jūsų rinkinys tiekia mažiau nei $watts\u00A0W? Tada jo registruoti nereikia. Visais kitais atvejais užregistruokite jį pas tinklo operatorių.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Oficialios ribos čia neradome. Programėlė skaičiuoja su ne didesniais kaip $watts\u00A0W rinkiniais.";
  @override
  String get regelStekkerMelden =>
      "Praneškite apie savo rinkinį tinklo operatoriui.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Jei rinkinys mažesnis nei $watts\u00A0W ir turite skaitmeninį skaitiklį, pranešti nereikia. Nuo $watts\u00A0W arba su senu skaitikliu praneškite apie jį tinklo operatoriui.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Taip pat patikrinkite, ar pigios valandos tikrai pigesnės. Daugelis tiekėjų ima tą pačią kainą.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Tinklo mokestis virš jūsų bazinės galios";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Jūs persikraustėte. Dabar jūsų tinklo operatorius gali būti kitas.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Svarbu, kaip kraunamas jūsų automobilis, o ne namo įvadas. Nežinote? Rinkitės 1 fazę.";
  @override
  String get ampUitleg =>
      "Tai rasite programėlėje arba įkroviklio duomenų lentelėje. Jei automobilis kraunasi mažesne srove, pasirinkite tai, ką gali automobilis.";
  @override
  String autoGemeten(String kw) =>
      "Išmatuota jūsų įkrovikliu: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Perimti";
  @override
  String get autoZelfUitleg =>
      "Tada programėlė nerodys jūsų automobilio įkrovimo laikų.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Tada nustatykite įkrovimo srovę $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Programėlė kol kas skaičiuoja su 1 faze ir $amps\u00A0A įkrovimo srove. Turite 3 fazes ar kitą srovę? Tada tai pakeiskite: $where."
      : "Programėlė kol kas skaičiuoja su 1 faze ir $amps\u00A0A įkrovimo srove. Kraunate kita srove? Pakeiskite tai: $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Šaldytuvas: kWh per metus (ant energijos etiketės)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Ar tikrai? Ant akumuliatoriaus dažnai nurodyta Ah. $ah\u00A0Ah yra ${withKwh(kwh12)} esant 12\u00A0V, ${withKwh(kwh24)} esant 24\u00A0V arba ${withKwh(kwh48)} esant 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Esate kelyje? Tada skiltyje $instellingen → $grpPlaatsPanelen → $grpPlaats pasirinkite, kur esate dabar. Taip pat patikrinkite, ar jūsų modulių kryptis vis dar tinka.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} per dieną";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Pastovus suvartojimas per dieną, be didelių prietaisų: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Ar jūsų akumuliatorius nukrenta žemiau ${percent(pct)} naudojamos dalies? Tada programėlė laiko, kad tą dieną elektros mažai. Tai jūsų rezervas, jei orų prognozė neišsipildytų.";
  @override
  String get aannameOgStart =>
      "Programėlė nežino, kiek įkrautas jūsų akumuliatorius? Tada ji skaičiuoja taip, lyg naudojama dalis būtų pusiau pilna.";
  @override
  String aannameOgWeg(String kwh) =>
      "Esate išvykę? Tada programėlė skaičiuoja ${withKwh(kwh)} per dieną. Jei nieko neįvesite, tai ketvirtadalis jūsų pastovaus suvartojimo.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Kaina pigiomis valandomis yra didesnė nei brangiomis valandomis. Ar tai teisinga?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Patarimas įskaičiuojamas, kai tik paliečiate „$doeIk“.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Neturite saulės modulių, o programėlė negali parodyti jūsų valandinių kainų. Kol taip yra, viskas programėlėje lieka nemokama.";
  @override
  String get gratisVoorJouProefAl =>
      "Neturite saulės modulių ir visą dieną mokate tą pačią kainą. Tada nėra ko atrakinti: viskas programėlėje lieka nemokama. Jei atsiras moduliai, pigios valandos ar valandinės kainos, naujas nemokamas bandomasis laikotarpis neprasidės. Galioja jūsų ankstesnis bandomasis laikotarpis.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Šis failas per didelis. SunMoment failas yra daug mažesnis. Pasirinkite failą, kurį sukūrė senasis telefonas.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Vietovės: GeoNames (CC BY 4.0). Prietaisų elektros naudojimo eiga: REFIT, University of Strathclyde (CC BY 4.0). Vietovės saulės metai: PVGIS, © Europos Sąjunga. Programėlė šiuos duomenis apdorojo.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Tuščia = ribos nėra. Jūsų tinklo operatorius arba montuotojas tai žino. Tada programėlė daug elektros naudojančius prietaisus mieliau dės į valandas, kai jūsų moduliai duoda daugiau nei ta riba.";
  @override
  String get eigenGrens =>
      "Didžiausia jūsų prijungimo galia";
  @override
  String get eigenGrensUitleg =>
      "Tuščia = ribos nėra. Pavyzdžiui, jūsų pagrindinis saugiklis arba galia sutartyje. Programėlė įspėja, kai jūsų plano prietaisai kartu viršija ribą. Tik automobilis tada gauna kitą laiką arba mažesnę įkrovimo srovę, visa kita lieka. Kilovatais: 3 × 25\u00A0A yra apie 17 kW, 1 × 40\u00A0A apie 9 kW.";
  @override
  String get eigenGrensIt =>
      "Italijoje daugumos namų galia yra 3\u00A0kW; skaitiklis leidžia bent 10\u00A0% daugiau, apie 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Vienas po kito, ne kartu: tai padeda neviršyti jūsų $kw ribos.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Apie $tijd jūsų planas kartu ima maždaug $kw. Tai daugiau nei jūsų riba $grens. Vieną prietaisą įjunkite vėliau.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Kartu: $lijst. Programėlė prideda likusių namų suvartojimo įvertį.";
  @override
  String get eigenGrensDeAuto => "automobilis";
  @override
  String get eigenGrensDeBoiler => "vandens šildytuvas";
  @override
  String eigenGrensAuto(String pad) =>
      "Ar tuo metu kraunamas automobilis? Pasirinkite mažesnę įkrovimo srovę ($pad) arba kraukite vėliau.";
  @override
  String get klaarVoor =>
      "Paruošta iki";
  @override
  String get klaarVoorUitleg =>
      "Ar turi būti baigta laiku? Tada programėlė parenka geriausią laiką, kuris baigiasi anksčiau.";
  @override
  String get klaarVoorGeen =>
      "Nėra nustatyto laiko";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam (pabaiga iki $tijd): maždaug $kwh mažiau savos saulės nei geriausiu metu.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam (pabaiga iki $tijd): šiandien tam neužteks saulės.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Rytoj saulė jūsų baterijos nepripildys. Norite ją įkrauti šiąnakt pigiomis valandomis ($van–$tot)? Tada pakaks maždaug $lo–$hi\u00A0kWh. Tik įvertis: programėlė nesujungta su jūsų baterija, nežino tikrojo lygio ir nieko nevaldo.";
  @override
  String get accuNetDynamisch =>
      "Kai kainos kinta kas valandą, programėlė nepataria, ar šiąnakt krauti bateriją iš tinklo: tam reikia pastovių pigių valandų.";
  @override
  String get accuNetNiet =>
      "Rytoj saulė jūsų bateriją pripildys. Krauti iš tinklo šiąnakt tada nereikia. Tik įvertis: programėlė nesujungta su jūsų baterija, nežino tikrojo lygio ir nieko nevaldo.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Rytoj saulė jūsų baterijos nepripildys. Norite ją įkrauti šiąnakt pigiomis valandomis ($van–$tot)? Tada pakaks maždaug $lo–$hi\u00A0kWh. Įvertis pagal dabartinį jūsų sujungtos baterijos lygį. Programėlė nieko nevaldo.";
  @override
  String get accuNetNietGemeten =>
      "Rytoj saulė jūsų bateriją pripildys. Krauti iš tinklo šiąnakt tada nereikia. Įvertis pagal dabartinį jūsų sujungtos baterijos lygį. Programėlė nieko nevaldo.";
  @override
  String get accuZonderPanelen =>
      "Be modulių jūsų baterija kraunasi tik iš tinklo.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Tai maždaug $lo–$hi\u00A0% jūsų baterijos.";
  @override
  String get accuNetPiek =>
      "Kraukite lėtai, paskirstę per tas valandas, ne visa galia: tada įkrovimas nesukurs naujo mėnesio piko.";
  @override
  String get accuNetGrens =>
      "Įkraukite lėtai, paskirstę per tas valandas, ne visa galia: tada jūsų namai kartu su automobiliu ir kitais prietaisais lengviau neviršys jūsų pačių ribos.";
  @override
  String get vergelijkMetPanelen =>
      "Su saulės moduliais šis skaičiavimas apima tik elektrą, kurią imate iš tinklo.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Čia elektra užskaitoma pagal laiko zonas: dieną į tinklą atiduota saulės elektra paprastai skaičiuojama mažiau, kai elektrą naudojate vakare. Todėl dieną naudoti ją patiems apsimoka.";
  @override
  String get regelPiekPerDag =>
      "Dalis jūsų tinklo mokesčio priklauso nuo tų 15 minučių, per kurias kiekvieną dieną suvartojote daugiausia. Šios dienos piko vertės sudedamos per visą sąskaitą. Daug didelių prietaisų vienu metu jį padidina.";
  @override
  String get regelPiekAfschakelen =>
      "Turite sutartinę galią. Jei vienu metu naudojate daugiau, skaitiklis atjungia elektrą ir turite ją vėl įjungti. Daug didelių prietaisų vienu metu gali ją išjungti.";
  @override
  String get piekNotitieAfschakelen =>
      "Vienas po kito, ne kartu: taip neviršysite sutartinės galios ir skaitiklis neatjungs elektros.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Sutartis galioja iki";
  @override
  String get contractTotUitleg =>
      "Įrašysite pabaigos datą? Tada maždaug prieš šešias savaites pamatysite vieną ramią kortelę, kad peržiūrėtumėte sutartį.";
  @override
  String get nietIngevuld =>
      "Neužpildyta";
  @override
  String contractEindeKop(String datum) =>
      "Jūsų sutartis galioja iki ${datumEind(datum)} Geras metas ramiai peržiūrėti:";
  @override
  String get contractKijkUren =>
      "ar joje yra pigių valandų, ir kokių";
  @override
  String get contractKijkTerug =>
      "kiek kainuoja ar duoda į tinklą atiduota elektra";
  @override
  String get contractKijkSoort =>
      "fiksuota kaina ar kaina pagal valandą";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Palyginti atiduodamą elektrą";
  @override
  String get terugVergelijkUitleg =>
      "Kiek duotų į tinklą atiduodama elektra pagal kitą pasiūlymą? Įveskite sumas iš pasiūlymo, kurį radote patys.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Jūsų atlygis dabar: $vergoeding už atiduotą kWh.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Jūsų mokestis dabar: $kosten už atiduotą kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Jūsų mokestis per metus (fiksuota suma arba pagal pakopą)";
  @override
  String get terugVergelijkVergoeding =>
      "Pasiūlymo atlygis už atiduotą kWh";
  @override
  String get terugVergelijkKosten =>
      "Pasiūlymo mokestis už atiduotą kWh (jei nėra, palikite tuščią)";
  @override
  String get terugVergelijkVast =>
      "Pasiūlymo mokestis per metus, fiksuota suma arba pagal pakopą (jei nėra, palikite tuščią)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Jei į tinklą atiduosite tiek pat kaip pernai (${withKwh(kwh)}), šis pasiūlymas per metus jums duos ${approx(bedrag)} daugiau. Tai įvertis.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Jei į tinklą atiduosite tiek pat kaip pernai (${withKwh(kwh)}), jūsų dabartinė sutartis per metus jums duos ${approx(bedrag)} daugiau. Tai įvertis.";
  @override
  String get terugVergelijkNodig =>
      "Įveskite pasiūlymo atlygį ir pernai į tinklą atiduotą kWh kiekį. Tada programėlė palygins.";
  @override
  String get terugVergelijkEigenNodig =>
      "Pirmiausia įveskite savo atlygį už atiduotą kWh. Tada programėlė galės palyginti.";
  @override
  String get terugVergelijkGrens =>
      "Taip skaičiuojame: pernai atiduotos kWh, padaugintos iš atlygio, atėmus mokestį už kWh ir mokestį per metus. Kitos išlaidos ir nuolaidos neįskaičiuotos.";
  @override
  String get terugVergelijkUurprijs =>
      "Už atiduotą elektrą gaunate valandinę kainą. Todėl programėlė negali palyginti atidavimo su fiksuotu atlygiu.";
  @override
  String get slimStekkerKopieer =>
      "Kopijuoti laikus išmaniajam kištukui";
  @override
  String get slimStekkerUitleg =>
      "Paprastas tekstas kištuko ar automobilio programėlei. Niekas nesujungiama ir nesiunčiama.";
  @override
  String slimStekkerAuto(String venster) =>
      "Krauti automobilį: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Nukopijuota. Įklijuokite į kištuko ar automobilio programėlę.";
  @override
  String get machineNotitie =>
      "Pastaba prie prietaiso";
  @override
  String get machineNotitieUitleg =>
      "Viena eilutė, kurią matysite prie prietaiso, pavyzdžiui: rinktis programą Eco 40.";
  @override
  String get systeemTitel =>
      "Jūsų sistema";
  @override
  String get systeemUitleg =>
      "Vėlesniam laikui: kas ją įrengė ir iki kada galioja garantija. Viskas gali likti tuščia. Tai patenka į jūsų atsarginę kopiją.";
  @override
  String get systeemInstallateur =>
      "Įrengėjas";
  @override
  String get systeemGeplaatst =>
      "Įrengta";
  @override
  String get systeemGarantie =>
      "Garantija iki";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Lygis: ${percent(pct)} ($moment). Programėlė skaičiuoja nuo čia.";
  @override
  String get boilerOpwarmUren =>
      'Šildymo laikas (nuo šalto)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Šaltinis: MeteoSwiss (ICON-CH), CC BY 4.0, apdorota";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Generatorius: ${isToday ? 'šiandien' : 'rytoj'} nereikalingas. Saulė vis tiek įkraus akumuliatorių.";
  @override
  String ogWeerVoor(String plaats) =>
      "Orai skirti vietai $plaats. Esate kitur? Pasirinkite vietą ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Daugiau nei $max? Pasirinkite $max. Skiltyje $pad likusius pridėkite kaip antrą stogo dalį.";
  @override
  String get aannamePanelenGeschat =>
      "Modulių skaičius yra apytikslis: nustatymo metu jo dar nežinojote.";
  @override
  String get accuStandHuisUitleg =>
      "Pažiūrėkite savo baterijos ar inverterio programėlėje. Įveskite ten rodomą procentą.";
  @override
  String get allInZonderNettarief =>
      "Prie to dar prisideda jūsų tinklo operatoriaus tarifas. Programėlė jį įskaičiuoja.";
  @override
  String frAchtUren(String duur) =>
      "Prancūzijoje skaitiklis su pigiomis valandomis turi 8 pigias valandas per parą. Jūs įvedėte ${datumEind(duur)} Gal trūksta bloko, pavyzdžiui, po pietų?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× savo saulės energija';
  @override
  String get hetHelePlan =>
      "Visas planas";
  @override
  String get gebruiktAanname =>
      "Tai įprastas ciklas: programėlė remiasi tokiu suvartojimu.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: programėlei programa trunka ${datumEind(duur)}";
  @override
  String get timerAndersKop =>
      "Ne visai tinka?";
  @override
  String timerAndersUitleg(String geen) =>
      "Ar jūsų prietaisas leidžia nustatyti tik pradžios laiką, pvz., pradžia 10:00? Tada pasirinkite „$geen“ ir laiką nustatykite patys. Tada programėlė planuoja tik dienomis, kai kas nors yra namie. Ar jūsų laikmatis neleidžia nustatyti tokio trumpo laiko, kaip sako programėlė? Tada įjunkite mašiną tuo metu patys.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Jūsų kištukinė baterija neprisipildys: jūsų saulė į ją įkraus ${approxKwh(kwh)}. Tai, ką įjungiate dieną, ateina tiesiai iš modulių.";
  @override
  String kaartSluitenVan(String titel) =>
      "Uždaryti: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Skaičiuojama kaip $bedrag už kWh.";
  @override
  String get ogGeneratorOok =>
      "Kraunate iš kranto elektros ar važiuodami? Tada čia įveskite tas valandas ir kW.";
  @override
  String get ecoDuurtLanger =>
      "Tačiau jis trunka ilgiau.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam (pabaiga iki $tijd): tai brangiau nei pigiausiu metu.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam (pabaiga iki $tijd): tai netelpa. Be šio pabaigos laiko tinkamas metas atsirastų.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Neatnaujinta: šio susiejimo namai ištrinti, todėl programėlė nebesidalija niekuo. Norėdami vėl dalytis, bakstelėkite „$huisOntkoppelen“. Tada paprašykite namiškio kodo ir bakstelėkite „$huisHebCode“.';
  @override
  String get uitnodigingUitleg =>
      'Nusiųskite šį kodą į naują telefoną arba leiskite jam nuskaityti QR kodą. Tas telefonas tada parodys skaičių; čia palieskite tą patį skaičių. Tik tada jis susietas.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Galioja iki $tijd, vienam telefonui.';
  @override
  String get uitnodigingGeldig =>
      'Kodas veikia vieną kartą, 10 minučių.';
  @override
  String get uitnodigingMaken =>
      'Kuriamas kvietimas…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Nėra ryšio su susiejimo serveriu. Bandykite dar kartą.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam nori prisijungti. Koks skaičius rodomas tame telefone?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Telefonas nori prisijungti. Koks skaičius rodomas tame telefone?';
  @override
  String get uitnodigingWeigerKnop =>
      'Nepažįstu, atmesti';
  @override
  String get uitnodigingGeweigerd =>
      'Atmesta. Niekuo nepasidalyta.';
  @override
  String get uitnodigingKlaar =>
      'Susieta. Dabar dalijatės namų ūkio duomenimis.';
  @override
  String get uitnodigingMislukt =>
      'Susieti nepavyko. Niekuo nepasidalyta; sukurkite naują kodą.';
  @override
  String get uitnodigingFoutGetal =>
      'Tas skaičius buvo neteisingas. Niekuo nepasidalyta; sukurkite naują kodą.';
  @override
  String get uitnodigingTeVeel =>
      'Šį kodą panaudojo du telefonai. Dėl saugumo jis sustabdytas; niekuo nepasidalyta.';
  @override
  String get uitnodigingVerlopen =>
      'Šio kodo galiojimas baigėsi. Niekuo nepasidalyta.';
  @override
  String get uitnodigingNieuw =>
      'Sukurti naują kodą';
  @override
  String get uitnodigingGetalTitel =>
      'Palieskite šį skaičių jau susietame telefone';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Palieskite skaičių $getal jau susietame telefone.';
  @override
  String get uitnodigingWachten =>
      'Laukiama kito telefono…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Laukiama: $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Šis kodas nebeveikia. Paprašykite naujo.';
  @override
  String get hOntkoppeld =>
      'Atsieta. Šis telefonas nebesidalija niekuo.';
  @override
  String get hOntkoppeldLater =>
      'Atsieta. Serveris bus atnaujintas, kai tik vėl bus ryšys.';
  @override
  String get hTeVaakGeprobeerd =>
      'Iš šio tinklo per pastarąją valandą bandyta susieti per daug kartų. Bandykite dar kartą po valandos.';
  @override
  String hTeVaakOver(int m) =>
      'Iš šio tinklo per pastarąją valandą bandyta susieti per daug kartų. Bandykite dar kartą po ${_plural(m, one: '$m minutės', few: '$m minučių', other: '$m minučių')}.';
  @override
  String get hScanGeenCode =>
      'Šis QR kodas nėra susiejimo kodas. Nukreipkite kamerą į QR kodą kitame telefone.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Vis dar neįskaitoma. Atkurkite atsarginę kopiją arba nustatykite programėlę iš naujo.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Pasiimti ir įrenginių raktus (užšifruotus)";
  @override
  String get backupSleutelsUitleg =>
      "Tada naujame telefone nereikės iš naujo susieti įrenginių. Raktai keliauja jūsų faile užšifruoti, su slaptafraze, kurią žinote tik jūs.";
  @override
  String get backupSleutelsKies =>
      "Pasirinkite slaptafrazę";
  @override
  String get backupSleutelsWaarschuwing =>
      "Naudokite bent 10 simbolių. Be šios slaptafrazės raktų grąžinti negalėsite. Mes negalėsime jums padėti. Užsirašykite ją saugioje vietoje.";
  @override
  String get backupSleutelsVeld =>
      "Slaptafrazė";
  @override
  String get backupSleutelsNogEens =>
      "Slaptafrazė dar kartą";
  @override
  String get backupSleutelsTeKort =>
      "Naudokite bent 10 simbolių.";
  @override
  String get backupSleutelsNietGelijk =>
      "Abi slaptafrazės nesutampa.";
  @override
  String get backupSleutelsAan =>
      "Įjungti";
  @override
  String get backupSleutelsTerugVraag =>
      "Grąžinti įrenginių raktus?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Šiame faile yra jūsų įrenginių raktai, užšifruoti. Įveskite slaptafrazę, kad juos grąžintumėte. Praleidžiate? Tada įrenginius susiesite iš naujo.";
  @override
  String get backupSleutelsFout =>
      "Ši slaptafrazė neteisinga. Bandykite dar kartą.";
  @override
  String get backupSleutelsOverslaan =>
      "Praleisti";
  @override
  String get backupSleutelsKlaar =>
      "Jūsų įrenginių raktai grąžinti.";
  @override
  String get backupSleutelsMislukt =>
      "Grąžinti nepavyko. Susiekite įrenginius iš naujo.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Vėl prisijunkite prie šių susiejimų: $namen.";
  @override
  String get huisCodeLabel =>
      'Susiejimo kodas. Naudokite Kopijuoti arba Bendrinti.';
  @override
  String get backupSleutelsNietMee =>
      "Šį kartą jūsų įrenginių raktų nepavyko įdėti į failą. Bandykite vėliau.";
  @override
  String get backupMetSleutels =>
      "Su jūsų įrenginių raktais, užšifruotais.";
  @override
  String get backupZonderSleutels =>
      "Be įrenginių raktų. Sukurkite naują kopiją.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Naudokite daugiau skirtingų simbolių.";
  @override
  String get backupSleutelsToon =>
      "Rodyti slaptafrazę";
  @override
  String get backupSleutelsVerberg =>
      "Slėpti slaptafrazę";
  @override
  String get backupSleutelsOokHier =>
      "Pasiimti juos ir šiame telefone";
  @override
  String backupSleutelsDatum(String datum) =>
      "Failo data: ${datumEind(datum)} Naudokite slaptafrazę, kurią tada turėjote.";
  @override
  String get backupSleutelsInloggen =>
      "Kai kurie susiejimai vis tiek gali paprašyti prisijungti iš naujo.";
  @override
  String get backupSleutelsUitMelding =>
      "Naujose kopijose įrenginių raktų nebėra. Senesniuose failuose jie dar yra, užšifruoti.";
  @override
  String get backupSleutelsVoorstel =>
      "Laukeliuose žemiau jau yra jums paruošta stipri slaptafrazė: penki atsitiktiniai angliški žodžiai. Užsirašykite ją arba laikykite slaptažodžių tvarkyklėje. Galite įvesti ir savo.";
  @override
  String get backupSleutelsAndere =>
      "Kita slaptafrazė";
  @override
  String get backupSleutelsGekopieerd =>
      "Slaptafrazė nukopijuota. Laikykite ją saugioje vietoje.";
  @override
  String get backupSleutelsTeZwak =>
      "Šią slaptafrazę per lengva atspėti. Pailginkite ją tarpusavyje nesusijusiais žodžiais arba naudokite pasiūlytą.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Atšauktų taisyklių sąrašo galiojimas baigėsi $datum. Programėlė jį vis dar naudoja, bet naujesnio gauti nepavyko.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Prisijungti iš naujo";
  @override
  String get verhuisSleutelsInBestand =>
      "Šiame faile yra jūsų įrenginių raktai, užšifruoti. Turėkite slaptafrazę po ranka.";
  @override
  String get nieuweTelefoonSleutels =>
      "Grąžinti įrenginių raktus";
  @override
  String get huisMetingenDelenAan =>
      "Bendrinti mano matavimus su namiškiais";
  @override
  String get uitnodigingGastMislukt =>
      "Šis telefonas negalėjo išsaugoti susiejimo. Paprašykite naujo kodo.";
  @override
  String get uitnodigingWachtOvername =>
      "Laukiama, kol kitas telefonas jį priims…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Kitas telefonas jo nepriėmė. Sukurkite naują kodą.";
  @override
  String get uitnodigingGeenGetal =>
      "Nematote skaičiaus naujajame telefone? Tada bakstelėkite „$uitnodigingWeigerKnop“.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Nėra ryšio. Bandome toliau.";
  @override
  String get huisUitlegPrijs =>
      "Susiekite telefonus savo namuose. Tada matote, ką kitas jau įjungė. Viskas užšifruota; mes to perskaityti negalime.";
  @override
  String get huisAlleenZonPrijs =>
      "Namiškiai mato, ką įjungėte šiandien ar vakar ir kada, taip pat „$alGedaan“. Kiek sutaupote, skaičiuojama tik jūsų telefone. „$vandaagNiet“ lieka tik jūsų.";
  @override
  String get uitnodigingNieuweApp =>
      "Dar neturite SunMoment telefone? Įdiekite programėlę, pirmame ekrane palieskite „$alElders“ ir įklijuokite kodą.";
  @override
  String get uitnodigingEerstApp =>
      "Kitame telefone dar nėra SunMoment? Pirmiausia ten įdiekite programėlę. Kodas veikia tik 10 minučių.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Iš viso apie $totaal\u00A0kWp (vieno modulio galia $wp)";
  @override
  String get iOntkoppelenMislukt =>
      "Atjungti nepavyko. Bandykite dar kartą.";
  @override
  String get iOostEnWest =>
      "Rytai ir vakarai";
  @override
  String iRichtingGeschat(String richting) =>
      "Kol nežinote, programėlė skaičiuoja pagal saulėčiausią pusę: $richting.";
  @override
  String get iKwpWeetIk =>
      "Žinau bendrą galią (kWp)";
  @override
  String get iKwpVeld =>
      "Bendra galia";
  @override
  String get iKwpUitleg =>
      "Nurodyta pasiūlyme arba inverterio programėlėje. Programėlė apskaičiuos modulių skaičių.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: jei reikia, geriausia $tijd";
  @override
  String get lVoorDeZon =>
      "Prieš saulėtas valandas, kad saulė liktų džiovyklei.";
  @override
  String get bwZonEnPrijs =>
      "Parinkta pagal saulę ir elektros kainą.";
  @override
  String get sJaarBedragFout =>
      "Įrašykite sumą per metus, su kableliu arba tašku.";
  @override
  String get sGetalGroterDanNul =>
      "Įrašykite skaičių, didesnį nei 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Be saulės namas vakare naudoja $avondKw\u00A0kW (jūsų pačių skaičius), o naktį $nachtKw\u00A0kW (parinko programėlė).${warmtepompKw == null ? '' : " Jūsų šilumos siurblys skaičiuojamas ir saulei nusileidus: apie $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Patys įvedėte, kad iš to, kas įeina, grįžta ${percent(pct)}. Programėlė skaičiuoja su šiuo skaičiumi.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Baterija $nu per paskutinį matavimą ($tijd), mažiausiai $laag, daugiausia $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Išmatuota, kol programėlė buvo atidaryta, čia arba kurio nors namiškio telefone.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Įjungta $aan · baigs apie $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Įjungta $aan · baigta';
  @override
  String get akAllesKlaar =>
      'Viskas baigta.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment yra nepriklausoma Gala Apps programėlė. Minimi gamintojai programėlės nekūrė, neišbandė ir nepatvirtino ir nepadeda ja naudotis. Prekių ženklai priklauso jų savininkams ir čia nurodyti tik tam, kad būtų aišku, kurį įrenginį galite nuskaityti.";
  @override
  String get koppelAlleenEigen =>
      "Prijunkite tik įrenginį, kuris yra jūsų arba kurį jums leidžiama valdyti. Jei jis priklauso jūsų nuomotojui ar kitam asmeniui, pirmiausia paklauskite. Niekada neapeikite slaptažodžio ar kitos apsaugos.";
  @override
  String get koppelGevorderden =>
      "Pažengusiems";
  @override
  String get koppelGevorderdenUitleg =>
      "Šie įrenginiai nuskaitomi per Modbus ar kitą sąsają be slaptažodžio. Ją įjungiate jūs arba jūsų montuotojas. Pirmiausia perskaitykite įspėjimą.";
  @override
  String get koppelOpenWaarschuwing =>
      "Perskaitykite tai prieš įjungdami šią sąsają. Ji neturi slaptažodžio. Kol ji įjungta, bet kuris jūsų namų tinklo įrenginys, taip pat svečio ar užkrėstas įrenginys, gali nuskaityti jūsų įrenginį, o kartais ir jį valdyti. Neatidarykite maršrutizatoriuje jokio prievado į šį įrenginį. Kai nebenaudosite ryšio, vėl išjunkite sąsają: atjungimas SunMoment programėlėje to nepadaro. Abejojate? Palikite ją išjungtą; programėlė veikia ir be ryšio.";
  @override
  String get koppelOpenUit =>
      "Kai nebenaudosite sąsajos, vėl ją išjunkite savo įrenginyje.";
  @override
  String get koppelNieuwLabel =>
      "Prijungimas yra naujas ir dar mažai išbandytas. Bandymas iškart parodo, ar jis veikia pas jus.";
  @override
  String get koppelNieuwUitleg =>
      "Šis ryšys sukurtas pagal gamintojo dokumentaciją, bet dar nepatvirtintas tikro įrenginio bandymo ataskaita; toliau esantis bandymas iškart parodys, ar jis veikia pas jus.";
  @override
  String get koppelGarantieAlgemeen =>
      "Programėlė tik nuskaito matavimus ir nesiunčia jūsų įrenginiui jokių nustatymų. Už garantiją atsako gamintojas; jei abejojate, pažiūrėkite savo garantijos sąlygas.";
  @override
  String get koppelGarantieMaker =>
      "Programėlė tik nuskaito; jei abejojate, pažiūrėkite savo garantijos sąlygas.";
  @override
  String get koppelGarantieBosch =>
      "Programėlė vieną kartą sukuria prieigos raktą jūsų šliuze ir daugiau jokių nustatymų nesiunčia. Atjungimas šio rakto iš šliuzo nepašalina. Jei abejojate, pažiūrėkite savo garantijos sąlygas.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL rašo, kad bet koks netinkamas naudojimas nutraukia garantiją.";
  @override
  String get koppelGarantieAnker =>
      "Anker rašo, kad netinkamas naudojimas gali paveikti garantiją arba sugadinti įrenginį.";
  @override
  String get koppelGarantieVictron =>
      "Victron teikia Modbus TCP tokį, koks yra, nemokamai ir be garantijos.";
  @override
  String get koppelGarantieFritz =>
      "AVM šiai sąsajai garantijos neteikia ir gali ją pakeisti be įspėjimo.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong rašo, kad šią sąsają naudojate savo rizika ir SunStrong už tai neatsako.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber rašo, kad tokioms savarankiškoms integracijoms kaip ši negarantuoja stabilumo, pagalbos ar suderinamumo.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU rašo, kad šią sąsają naudojate savo rizika ir kad ji gali keistis.";
  @override
  String get vKoppelDruk =>
      "Įrenginys atsako, bet dabar neduoda duomenų. Galbūt jis dar tik įsijungia. Pabandykite po minutės.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "„$merk“ serveris prašo programėlės palaukti. Pabandykite po ketvirčio valandos.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "„$merk“ serveris dabar rodo klaidą. Patys nieko padaryti negalite. Pabandykite vėliau.";
  @override
  String get vKoppelKaartOnbekend =>
      "Įrenginys duoda atsakymą, kurio programėlė nepažįsta. Bakstelėkite čia, kad išbandytumėte dar kartą.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Tai nėra pagrindinis jūsų „EcoFlow“ sistemos įrenginys. Įveskite pagrindinio įrenginio IP adresą.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Jūsų „FRITZ!Box“ atsako, bet dabar nemato „FRITZ!Smart Energy 250“. Ar jis įjungtas ir užregistruotas jūsų „FRITZ!Box“?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Įrenginys atsako, bet dabar neturi naujo matavimo. Įrenginio programėlėje pažiūrėkite, ar jis dar matuoja.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Įskaičiuota dienų: $n iš $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Jūsų moduliai duoda apie ${percent(pct)} to, ko tikisi programėlė. Tai neįprastai daug. Ar teisingas modulių skaičius ir vieno modulio galia?";
  @override
  String get vWaakhondGrens =>
      "Įrašėte ribą, kiek galite atiduoti į tinklą. Saulėtomis dienomis ta riba gali stabdyti jūsų modulius. Tada mažesnė gamyba yra normali.";
  @override
  String get vCsvLeeg =>
      "Jūsų žurnale dar nėra paleidimų, todėl dar nėra kuo dalytis.";
  @override
  String maandMetJaar(int month, int year) =>
      '$year m. ${maandNaam(month)}';
  @override
  String get perMaand =>
      'Pagal mėnesius';
  @override
  String get perMaandTelefoon =>
      'Tai šio telefono ciklai.';
  @override
  String perMaandEerder(String sinds) =>
      'Senesnių ciklų mėnesio programėlė nebežino. Jie įskaičiuoti prie „$sinds“.';
  @override
  String eersteBeurt(String maand) =>
      'Pirmas ciklas: $maand';
  @override
  String get balkonOvernemen =>
      'Turiu šį rinkinį';
  @override
  String get balkonOvernemenUitleg =>
      'Tada programėlė planuos jūsų prietaisus pagal šio rinkinio saulę.';
  @override
  String klokVerzetOp(String datum) =>
      '$datum laikrodis persukamas viena valanda. Tada pažiūrėkite čia dar kartą: laikas gali būti kitas.';
  @override
  String meldTijdTip(String tijd) =>
      'Prietaisus dažniausiai įjungiate apie $tijd. Pranešimas gali ateiti prieš pat tai.';
  @override
  String meldTijdZet(String tijd) =>
      'Nustatyti pranešimą $tijd';
  @override
  String get nachtMeten =>
      'Apskaičiuoti pagal elektros skaitiklį';
  @override
  String get nachtMetenUitleg =>
      'Užsirašykite skaitiklio rodmenis eidami miegoti ir atsikėlę, su skaičiais po kablelio. Tomis valandomis nejunkite skalbyklės ar indaplovės ir nekraukite automobilio. Yra du rodmenys? Sudėkite juos.';
  @override
  String get nachtStandAvond =>
      'Rodmuo einant miegoti';
  @override
  String get nachtStandOchtend =>
      'Rodmuo ryte';
  @override
  String get nachtUren =>
      'Valandų tarpas';
  @override
  String nachtUitkomst(String watt) =>
      'Tuomet jūsų namai naudoja apie $watt.';
  @override
  String get nachtKanNiet =>
      'Taip būti negali. Dar kartą patikrinkite rodmenis ir valandas.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Todėl prietaisas įsijungs apie $echt, o ne geriausiu metu, apie $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Jei laikmatį nustatysite $tijd, prietaisas įsijungs geriausiu metu.";
  @override
  String aiMorgenAan(String tijd) =>
      'Įjunkite rytoj $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Šiandien nėra tinkamo laiko: $namen.' : 'Rytoj nėra tinkamo laiko: $namen.'} Pagal jūsų nustatymus nuo $van iki $tot nieko neplanuojama.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: šiandien iš baterijos, nuo $tijd" : "$name: rytoj iš baterijos, nuo $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Dabar $kw\u00A0kW perteklius, pakanka: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Čia rodomos valandinės kainos yra prognozė (paskutinis atnaujinimas: $tijd). Naujesnės dabar nėra, todėl kainos gali būti kitokios.";
  @override
  String backupLogBestand(String bestand) =>
      "Trūksta senesnių įrašų? Tada pasirinkite „$bestand“. Šis failas sukurtas prieš sugendant žurnalui.";
  @override
  String get logBeschadigd =>
      "Dalis jūsų žurnalo buvo sugadinta ir jos nepavyko perskaityti. Todėl čia gali trūkti senesnių įrašų. Nuo šiol programėlė skaičiuoja toliau kaip įprasta.";
  @override
  String get opbrengstTitelDag =>
      "Įveskite savo modulių gamybą";
  @override
  String get opbrengstVraagDag =>
      "Kiek kWh jūsų inverterio programėlė rodo už šią dieną?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Tą dieną programėlė tikėjosi $verwacht. Skirtumas didelis. Ar skaičius ir diena teisingi? Tada dar kartą palieskite „$knop“.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Dabar programėlė tikisi ${percent(pct)} mažiau. Taip yra dėl jūsų atsakymų į „$vraag“."
      : "Dabar programėlė tikisi ${percent(pct)} daugiau. Taip yra dėl jūsų atsakymų į „$vraag“.";
  @override
  String get tipLijnLijst =>
      "Šiltą, saulėtą dieną skalbinius džiaukite lauke, o ne džiovyklėje.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "Išmatuotomis valandomis programėlė tikėjosi $kwh saulės.";
  @override
  String csvBereik(int dagen) =>
      "Faile yra jūsų ciklai per paskutines $dagen dienų.";
  @override
  String bespaardBekend(String bedrag) =>
      "Sutaupyta per ciklus, kurių kaina žinoma: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Nuolatinės valandos be elektros';
  @override
  String get stroomuitvalHint =>
      'Elektra išjungiama pagal grafiką? Įrašykite valandas.';
  @override
  String get stroomuitvalUitleg =>
      'Elektra pas jus išjungiama pagal grafiką? Įrašykite tas valandas čia. Tada programėlė tomis valandomis nieko neplanuoja, taip pat ir ketvirtį valandos prieš jas ir po jų. Grafikas keičiasi? Pakeiskite jį čia, nes programėlė pati jo negauna.';
  @override
  String get stroomuitvalDagen =>
      'Kuriomis dienomis?';
  @override
  String get stroomuitvalNacht =>
      'Tęsiasi po vidurnakčio? Tada pasirinkite dieną, kurią prasideda.';
  @override
  String get stroomuitvalGeenDag =>
      'Pasirinkite bent vieną dieną.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: prieš paleidimą dings elektra. Tada laikmačio nustatymas gali išsitrinti. Geriau nustatykite jį po $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Pagal jūsų grafiką saulėtomis valandomis nėra elektros ($uren). Todėl programėlė tada nieko neplanuoja.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Šiandien nėra tinkamo laiko: $namen. Programėlė nieko neplanuoja jūsų valandomis be elektros ($uren).'
          : 'Rytoj nėra tinkamo laiko: $namen. Programėlė nieko neplanuoja jūsų valandomis be elektros ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Pagal jūsų grafiką nėra elektros: $uren.';
}

/// Lithuanian plural by the CLDR rules (plural.dart): [one] 1, 21, 31 …
/// (not 11); [few] 2–9, 22–29 … (not 12–19); [other] 0, 10–20, 30 ….
/// CLDR "many" is for fractions; the counts here are whole numbers.
String _plural(int n,
        {required String one, required String few, required String other}) =>
    plural(AppLanguage.lt, n, one: one, few: few, other: other);
