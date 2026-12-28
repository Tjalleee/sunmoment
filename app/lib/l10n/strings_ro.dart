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

/// Romanian plural by the CLDR rules (plural.dart): [one] 1 ("1 zi"),
/// [few] 0, 2–19, 101–119 … ("2 zile"), [other] 20–100, 120 … with "de"
/// ("20 de zile").
String _plural(int n,
        {required String one, required String few, required String other}) =>
    plural(AppLanguage.ro, n, one: one, few: few, other: other);

/// "1 pornire", "5 porniri", "20 de porniri".
String _porniri(int n) =>
    _plural(n, one: '$n pornire', few: '$n porniri', other: '$n de porniri');

/// "1 zi", "5 zile", "20 de zile" (normal spaces, in running text).
String _zile(int n) =>
    _plural(n, one: '$n zi', few: '$n zile', other: '$n de zile');

/// Română. Informal "tu", as in most Romanian consumer apps.
class StringsRo extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Soare este doar în orele în care aplicația nu planifică nimic ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Probabil că ${isToday ? 'în zilele următoare' : 'după mâine'} nu va fi vizibil mai însorit.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Boiler: lasă-l să încălzească în orele tale ieftine ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Boiler: lasă-l să încălzească în orele cele mai ieftine ($window).";
  @override
  String get boilerZonderPanelen =>
      "Boiler: lasă-l să încălzească în orele cele mai ieftine.";
  @override
  String get boilerVoetZonderPanelen =>
      "Nu seta boilerul sub 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Pornirea s-a mutat: notificarea de la $tijd a fost anulată.";
  @override
  String get pHerinneringMislukt =>
      "Mementoul nu a putut fi setat. Încearcă din nou.";
  @override
  String get pHeroAllesGeregeld =>
      "Totul e rezolvat pentru azi.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Amintește-mi mâine la $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Vei primi o notificare mâine la $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: încă prea devreme pentru temporizator — setează-l mâine începând cu ora $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "Această oră de sfârșit a trecut deja azi. Alege o oră mai târzie.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Cu $scheme, curentul livrat în rețea valorează cam cât cel folosit de tine. Ora contează atunci mai ales pentru soare, nu pentru bani. Orele de soare rămân.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Cu $scheme primești pentru curentul livrat în rețea un tarif fix mai mare decât prețul curentului din rețea. Folosirea lui acasă nu aduce atunci bani, până la încheierea schemei.";
  @override
  String get terugleverenLevertNiets =>
      "Aici nu primești nimic pentru curentul livrat în rețea. Fiecare kWh folosit de tine economisește prețul întreg al curentului.";
  @override
  String get terugleverenMinder =>
      "Aici primești pentru curentul livrat în rețea mai puțin decât costă curentul din rețea. Deci merită să-l folosești tu.";
  @override
  String get terugkoopEigen =>
      "Aici plata pentru energia livrată în rețea este în propriul tău contract cu furnizorul. Introdu-o la prețurile tale ($instellingen → $stroomEnPrijs), iar aplicația arată cât valorează să-ți folosești propria energie.";
  @override
  String get regelPiekNetbedrijf =>
      "O parte din taxa ta de rețea depinde de cât curent folosești în același timp. Operatorul de rețea alege cum se măsoară. Multe aparate mari pornite deodată o scumpesc de obicei.";
  @override
  String get regelPiekBlokken =>
      "O parte din taxa ta de rețea depinde de puterea convenită pe fiecare bloc orar. Este media celor mai mari cinci sferturi de oră ale tale pe fiecare bloc, măsurate din octombrie până în septembrie. Peste ea plătești în plus pentru depășire. Multe aparate mari pornite deodată o scumpesc. Poți cere operatorului de rețea să schimbe puterea convenită.";
  @override
  String get piekNotitieAlgemeen =>
      "Unul după altul, nu deodată: așa consumul tău maxim rămâne mic, și odată cu el o parte din taxa de rețea.";
  const StringsRo();


  @override
  String get zonnig => 'Zi însorită';
  @override
  String get wisselend => 'Parțial însorit';
  @override
  String get weinigZon => 'Puțin soare';

  @override
  String get vandaag => 'Azi';
  @override
  String get morgen => 'Mâine';
  @override
  String get besteMoment => 'Soare pe panourile tale';

  @override
  String get deelKnop => 'Trimite familiei';
  @override
  String get deelOnderwerp => 'Plan solar de la SunMoment';
  @override
  String get deelVoet =>
      'Estimare pe baza prognozei meteo, prin SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'Însorit' : 'Parțial însorit'} ${isToday ? 'azi' : 'mâine'}, '
      'cel mai bun moment: $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: pornește acum, gata pe la $klaar.'
      : '$naam: pornire la $start, gata pe la $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Azi' : 'Mâine'} nu e un moment bun pentru aparatele mari.';
  @override
  String get geenVerwachting =>
      'Încă nu există prognoză pentru ziua asta. Revino mai târziu.';
  @override
  String get bewaarDeWas =>
      'Dacă nu poate aștepta, va merge mai ales pe curent din rețea. Dacă poți, alege programul eco: consumă mai puțin curent.';

  @override
  String weekdagKort(int weekday) =>
      const ['Lun', 'Mar', 'Mie', 'Joi', 'Vin', 'Sâm', 'Dum'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'luni',
        'marți',
        'miercuri',
        'joi',
        'vineri',
        'sâmbătă',
        'duminică',
      ][weekday - 1];
  @override
  String get komendeDagen => 'Zilele următoare';
  @override
  String get besteLabel => 'cea mai bună';
  @override
  String get weekOnzeker => 'Cu cât e mai departe, cu atât e mai nesigur.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Păstrează rufele pentru ${isTomorrow ? 'mâine' : weekdagLang(weekday)}: '
      'atunci e mai mult soare, pe la $venster '
      '(${onzeker ? 'încă nesigur' : 'estimare'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Probabil că ${isToday ? 'în zilele următoare' : 'după mâine'} nu va fi '
      'vizibil mai însorit. Dacă rufele nu pot '
      'aștepta, ${isToday ? 'azi' : 'mâine'} pe la $venster ai cea mai bună '
      'șansă (parțial cu propria energie solară).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Amână spălatul până ${weekdagLang(weekday)}${onzeker ? ' (încă nesigur)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Cea mai bună șansă: $venster';
  @override
  String get kanaalWeek => 'Cea mai bună zi de spălat (iarna)';
  @override
  String get kanaalWeekUitleg =>
      'Duminică seara: cea mai bună zi de spălat a săptămânii, în lunile mai întunecate ale anului';
  @override
  String weekTitel(int weekday) =>
      'Cea mai bună zi de spălat: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Cel mai mult soare pe la $venster. Încă nesigur: verifică în acea dimineață.';
  @override
  String get weerdata =>
      'Date meteo: Deutscher Wetterdienst (DWD), modelul global ICON, licență CC BY 4.0, transformate de SunMoment în fișiere meteo proprii (Bunny.net). Pe Android, uneori ca rezervă prin Bright Sky. Pentru o parte din locuri și DMI (HARMONIE DINI) și ECMWF (IFS open data), licență CC BY 4.0, iar în Statele Unite NOAA (HRRR). Transformate în energie solară de SunMoment. An solar tipic pe localitate: PVGIS, © Uniunea Europeană.';
  @override
  String get opnieuw => 'Încearcă din nou';
  @override
  String get brandveilig =>
      'Pentru siguranță, mai bine nu lăsa aparatele să meargă cât timp dormi sau nu ești acasă. Folosește temporizatorul doar dacă este sigur pentru aparatul tău. Asigură-te că ai un detector de fum care funcționează.';
  @override
  String get teZonnig => 'Prognoză prea însorită';
  @override
  String get klopte => 'Cam corectă';
  @override
  String get teSomber => 'Prognoză prea mohorâtă';
  @override
  String get bedanktKalibratie => 'Mulțumim. Prognoza se va ajusta.';
  @override
  String get batterijNotitie =>
      'Cu o baterie de casă, ora contează mai puțin: bateria stochează deja surplusul.';
  @override
  String get stekkerbatterijNotitie =>
      'Cu o baterie plug-in, ora contează în continuare: când încălzesc apa, mașina de spălat rufe și cea de spălat vase consumă mult mai mult decât poate da bateria.';
  @override
  String get capaciteitNotitie =>
      'Unul după altul, nu deodată: așa vârful de consum pentru tariful de capacitate (Flandra) rămâne mic.';
  @override
  String get piekNotitie =>
      'Unul după altul, nu deodată: așa vârful tău de consum din lună rămâne mic.';
  @override
  String verouderdeData(String tijd) =>
      'Fără conexiune — ultima prognoză: $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Încă nu există o prognoză nouă — ultima prognoză: $tijd.';
  @override
  String get taalEnWeergave => 'Limbă și aspect';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Pe o singură direcție pot fi cel mult ${_plural(max, one: '$max panou', few: '$max panouri', other: '$max de panouri')}. Scoate mai întâi panouri de pe celelalte părți ale acoperișului.';
  @override
  String get taalMeertalig => 'Limbă / Language';
  @override
  String get waarPanelen => 'Unde sunt panourile tale?';
  @override
  String get panelenOpDak => 'Pe acoperiș';
  @override
  String get panelenDakStekker => 'Acoperiș + panouri plug-in';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof pe acoperiș + $plug plug-in, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Acoperiș';
  @override
  String get stekkerDeel => 'Panouri plug-in';
  @override
  String deel(int n) => 'Partea $n';
  @override
  String get geenAutoBoiler => 'Fără mașină electrică sau boiler';
  @override
  String get omvormerVraag => 'Puterea invertorului tău';
  @override
  String get omvormerUitleg => 'Câți wați are voie să dea kitul tău? '
      'Găsești asta pe invertor sau în manual.';
  @override
  String get grpApp => 'Aplicația';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n panou', few: '$n panouri', other: '$n de panouri');
  @override
  String get timerBereikHint =>
      'Vezi până la ce număr merge, de ex. 24\u00A0h.';
  @override
  String get checkGeplandUit =>
      'Nicio notificare de dimineață programată: este oprită. Pornește-o în '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Nicio notificare de dimineață programată: telefonul tău e în alt fus '
      'orar decât panourile.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Ultima actualizare automată: $tijd. E prea mult de atunci: '
      'Android limitează aplicația.';
  @override
  String actieTimerGezet(String apparaat) =>
      '$apparaat: temporizator setat';
  @override
  String get alleenStekker => 'Doar panouri plug-in';
  @override
  String get stekkerStand => 'Cum sunt montate?';
  @override
  String get dakRechtop => 'Vertical (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Mai târziu: $naam la $tijd';
  @override
  String get heroAllesAan => 'Toate pornite. Restul merge de la sine.';
  @override
  String get statusStraks => 'Mai târziu';
  @override
  String get statusVoorbij => 'A trecut';
  @override
  String boilerKlok(String from, String to) =>
      'Boiler: setează programatorul pe $from⁠–⁠$to. Ora asta e bună pentru următoarele săptămâni.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Boiler: setează acum programatorul pe $from⁠–⁠$to.'
      '${clockChanged ? ' Între timp s-a schimbat ora.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Gata';
  @override
  String get boilerKlokSeizoen =>
      'Boiler: prea puțin soare în aceste săptămâni. Lasă-l să încălzească noaptea.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Destul soare azi.' : 'Destul soare mâine.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'Ceva soare pentru boiler ${today ? 'azi' : 'mâine'}: restul vine din rețea.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'Rămâne puțin soare pentru boiler ${today ? 'azi' : 'mâine'}: folosește curent din rețea.';
  @override
  String stapVan(int n, int total) => 'Pasul $n din $total';
  @override
  String besparingKop(String amount) => 'Cam $amount pe an';
  @override
  String get besparingModelKort =>
      'Din 2027, dacă mașina de spălat, mașina de spălat vase și uscătorul '
      'merg cu propria energie solară (gospodărie medie).';
  @override
  String get besparingModelExtra =>
      'Cu un boiler electric sau o mașină electrică pot fi '
      '40⁠–⁠370 € pe an.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Mașina de spălat, mașina de spălat vase și uscătorul pot muta împreună '
      'cam $kwh kWh pe an în orele cu soare. Un kWh consumat de tine '
      'valorează cam cu $gap mai mult decât unul livrat în rețea.';
  @override
  String get besparingAlgemeenExtra =>
      'Cu un boiler electric sau o mașină electrică poate fi mult mai mult.';
  @override
  String get wattPerPaneelKort =>
      'Wați pe panou (în oferta ta, de ex. 430)';
  @override
  String get codeGekopieerd => 'Cod copiat.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Widgetul face parte din versiunea completă.";
  @override
  String get beurtenVolledig =>
      "Numărarea pornirilor face parte din versiunea completă.";
  @override
  String get autoBoilerVolledig =>
      "Mașina electrică și boilerul fac parte din versiunea completă.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Sfârșitul perioadei de probă: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. După aceea nu mai vin notificări.";
  @override
  String get meldingenVolledig =>
      'Notificările fac parte din versiunea completă.';
  @override
  String panelenNaar(bool north) => north
      ? 'Panourile sunt acum orientate spre nord, cum e obișnuit în acest loc.'
      : 'Panourile sunt acum orientate spre sud, cum e obișnuit în acest loc.';
  @override
  String avondmeldingAan(String hhmm) =>
      'Notificarea de seară e acum pornită ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'ieri la $tijd';

  @override
  String get wasmachine => 'Mașină de spălat';
  @override
  String get vaatwasser => 'Mașină de spălat vase';
  @override
  String get wasdroger => 'Uscător de rufe';

  @override
  String eindtijd(String tijd) => 'Setează ora de terminare la $tijd';
  @override
  String startOm(String tijd) => 'Pornește la $tijd';
  @override
  String get momentVoorbij =>
      'Prea târziu pentru un program întreg cu soare.';
  @override
  String get zetNuAan => 'Pornește acum';
  @override
  String get geenApparaten =>
      'Alege în $instellingen → $grpApparaten ce aparate să fie planificate.';
  @override
  String get drogerNaThuiskomst =>
      'Planificăm uscătorul doar când e cineva acasă, iar după setările tale nu e nimeni acasă în partea cea mai însorită a zilei.';
  @override
  String get alleenAlsThuis =>
      'Planificăm aceste aparate doar când e cineva acasă, iar după setările tale nu e nimeni acasă în partea cea mai însorită a zilei.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Temporizatorul tău nu ajunge încă până atunci. Setează-l mâine, începând cu ora $tijd.'
      : 'Temporizatorul tău nu ajunge încă până atunci. Setează-l începând cu ora $tijd.';
  @override
  String get timerMorgenochtend =>
      'Temporizatorul tău nu ajunge încă până atunci. Setează-l mâine dimineață.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return _plural(h, one: '$h\u00A0oră', few: '$h\u00A0ore', other: '$h\u00A0de ore');
    if (h == 0) return 'o jumătate de oră';
    return '$h,5\u00A0ore';
  }

  @override
  String urenKort(int h) => '$h h';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Cel mai bun moment pentru aparatele tale';
  @override
  String get welkomUitleg =>
      "Dimineața, aplicația îți spune pe câte ore să setezi temporizatorul. Dacă ai panouri solare, într-o zi însorită aparatul tău merge atunci pe soarele propriu: curentul de la propriile panouri. Dacă ai ore ieftine, aplicația ți le arată.";
  @override
  String get welkomAutoBoiler => "Funcționează și pentru mașina ta electrică și pentru boiler.";
  @override
  String get besparingModel =>
      'Din 2027, o gospodărie medie cu panouri solare economisește în jur de '
      '10⁠–⁠70 € pe an (estimare) dacă mașina de spălat, mașina de spălat '
      'vase și uscătorul merg cu propria energie solară. Cu un boiler electric '
      'sau o mașină electrică pot fi 40⁠–⁠370 € pe an.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Mașina de spălat, mașina de spălat vase și uscătorul pot muta împreună '
      'cam 50⁠–⁠220 kWh pe an în orele cu soare. Un kWh consumat '
      'de tine valorează cam cu $gap mai mult decât unul livrat în rețea. '
      'Asta înseamnă cam $perYear pe an. Cu un boiler electric sau o mașină '
      'electrică poate fi mult mai mult.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
        Currency.eur => '$amount €',
        Currency.chf => 'CHF $amount',
        Currency.gbp => '$amount £',
        Currency.dkk => '$amount DKK',
      };

  // u2price (low, dim 61): "0,55 lei", as Romanians write it (as pl, cs,
  // hu put their own unit after the amount).
  @override
  String moneyIso(String iso, String amount) {
    amount = groupThousands(amount);
    if (iso == 'RON') return '$amount\u00A0lei';
    for (final c in Currency.values) {
      if (c.name.toUpperCase() == iso) return money(c, amount);
    }
    return '$amount\u00A0$iso';
  }
  @override
  String get besparingZonderBedrag =>
      'Mașina de spălat, mașina de spălat vase și uscătorul pot muta împreună '
      'cam 50⁠–⁠220 kWh pe an în orele cu soare. Cât economisești '
      'depinde de diferența dintre prețul curentului tău și cât primești pentru '
      'curentul livrat în rețea.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Cu $scheme, curentul livrat în rețea se compensează cu cel consumat din rețea. '
      'Folosirea soarelui economisește atunci puțin la factură, până la '
      'încheierea acestui regim.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Mai beneficiezi de regimul vechi ($scheme)?';
  @override
  String get oudeRegelingUitleg => "Nu mai e deschis sistemelor noi. Activează asta dacă sistemul tău încă face parte din el: atunci aplicația ține cont de el.";
  @override
  String get oudeRegelingAlleenGeld =>
      'Pornit: aplicația nu mai dă sfaturi despre bani, pentru că în acest regim ora schimbă puțin factura. Orele de soare rămân.';
  @override
  String get land => 'Țară';
  @override
  String get plaats => 'Localitate';
  @override
  String countryName(Country c) => switch (c) {
        Country.nl => 'Țările de Jos',
        Country.be => 'Belgia',
        Country.de => 'Germania',
        Country.at => 'Austria',
        Country.ch => 'Elveția',
        Country.li => 'Liechtenstein',
        Country.lu => 'Luxemburg',
        Country.gb => 'Regatul Unit',
        Country.fr => 'Franța',
        Country.dk => 'Danemarca',
        Country.world => 'Altă țară',
      };

  @override
  String get stap1Titel => 'Unde sunt panourile tale?';
  @override
  String get stap1Uitleg => "Pentru vreme și prețurile la curent din zona ta. Fără adresă, fără GPS: o localitate din apropiere este de ajuns.";
  @override
  String get weerdataKort =>
      'Vreme: DWD (CC BY 4.0), transformată în energie solară de SunMoment.';
  @override
  String get opbrengstLink =>
      'E corectă estimarea? Introdu producția de ieri';
  @override
  String get ritmeVraag => 'Cât de des vrei o notificare?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Cam de 2 ori pe săptămână',
        NudgeRhythm.some => 'Cam de 3 ori pe săptămână',
        NudgeRhythm.every => 'În fiecare zi însorită',
      };
  @override
  String get ritmeUitleg =>
      'Aplicația alege cea mai însorită dintre zilele următoare. O singură notificare e pentru toate aparatele tale.';
  @override
  String get meldingSub =>
      'În cele mai însorite zile.';
  @override
  String startRond(String tijd) => 'Pornește pe la $tijd';
  @override
  String get thuiskomVraag => 'La ce oră ajunge de obicei cineva acasă?';
  @override
  String get thuiskomWisselt => 'Variază';
  @override
  String get thuiskomAnderUur => 'Altă oră…';
  @override
  String get thuiskomUitleg =>
      'Așa, rufele sunt gata spălate când ajungi acasă, tot cu soare. Uscătorul merge doar când e cineva acasă.';
  @override
  String proefNog(int days) => _plural(days,
      one: 'Perioadă de probă: mai e $days zi',
      few: 'Perioadă de probă: mai sunt $days zile',
      other: 'Perioadă de probă: mai sunt $days de zile');
  @override
  String proefEindigtOm(String tijd) =>
      "Perioadă de probă: se încheie azi la $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Perioadă de probă: se încheie mâine la $tijd";
  @override
  String get proefVoorbijTitel => 'Perioada de probă s-a încheiat';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Cumpără' : 'Cumpără cu $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Ai cumpărat deja? Restaurează achiziția.";
  @override
  String get gekocht => 'Cumpărat. Mulțumim pentru sprijin.';
  @override
  String get koopMislukt =>
      'Achiziția nu a putut fi finalizată. Încearcă din nou mai târziu.';
  @override
  String get koopWacht =>
      'Plata ta e încă în curs de procesare. Poate dura puțin.';
  @override
  String get winkelWeg =>
      'Google Play nu poate fi accesat acum. Deschide Google Play, verifică dacă contul tău e conectat și încearcă din nou.';
  @override
  String get geenAankoop =>
      "Nu s-a găsit nicio achiziție în acest cont Google. Ai cumpărat cu alt cont? Alege acel cont în Google Play și atinge din nou.";
  @override
  String get huisTitel => 'Familie';
  @override
  String get huisUitleg =>
      'Conectează telefoanele din casă. Atunci cardul săptămânii numără pornirile tuturor cu soare și vezi ce a pornit deja altcineva. Totul e criptat; noi nu putem citi nimic.';
  @override
  String get huisStart => 'Arată codul meu';
  @override
  String get huisCodeUitleg =>
      'Trimite acest cod pe celălalt telefon și introdu-l acolo la $instellingen, apoi $grpApp, apoi $huisTitel, apoi $huisHebCode. Nu-l da nimănui altcuiva: oricine are codul îți vede locul și setările și poate schimba ce partajați.';
  @override
  String get huisCodeDelen => 'Trimite codul';
  @override
  String get huisHebCode => 'Am un cod';
  @override
  String get huisCodeVeld => 'Codul de la familia ta';
  @override
  String get huisCodeFout =>
      'Codul nu e corect. Atinge „$huisScan” și îndreaptă camera spre codul QR de pe celălalt telefon sau copiază tot codul și atinge „$huisPlakken”.';
  @override
  String get huisCodeEigen =>
      'Acesta e codul acestui telefon. Introdu codul de pe celălalt telefon.';
  @override
  String get huisKoppelenMislukt =>
      'Conectarea nu a reușit. Verifică conexiunea la internet și încearcă din nou.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Nu există niciun cod al familiei în clipboard. Copiază tot codul și lipește-l din nou.';
  @override
  String get huisBezigBijwerken =>
      'Se actualizează…';
  @override
  String get huisPlakken => 'Lipește';
  @override
  String get huisKoppelen => 'Conectează';
  @override
  String get huisWelGekoppeld => 'Conectat.';
  @override
  String get huisOntkoppelen => 'Deconectează';
  @override
  String get huisOntkoppelenVraag =>
      'Deconectezi? Celelalte telefoane nu-ți mai văd pornirile. Ce au primit deja rămâne la ei.';
  @override
  String get huisNietGekoppeld => 'Neconectat';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: cod de conectare';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Încă neconectat. Trimite codul pe celălalt telefon.'
      : _plural(others,
          one: 'Conectat cu încă un telefon',
          few: 'Conectat cu alte $others telefoane',
          other: 'Conectat cu alte $others de telefoane');
  @override
  String huisLaatst(String when) => 'Ultima actualizare: $when';
  @override
  String huisBericht(String code) =>
      'Conectează-ți SunMoment cu al meu: $instellingen, apoi $grpApp, apoi $huisTitel, apoi $huisHebCode. Nu da acest cod nimănui altcuiva.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Împreună: ${_plural(runs, one: 'o dată', few: 'de $runs ori', other: 'de $runs de ori')} cu energie solară săptămâna asta';
  @override
  String get widgetProefVoorbij => 'Perioada de probă s-a încheiat · deschide SunMoment';
  @override
  String get volledigTitel => 'Versiunea completă SunMoment';
  @override
  String get eenmalig => 'Plătești o singură dată, fără abonament.';
  @override
  String get geenPlaatsGevonden =>
      'Nicio localitate găsită. Încearcă un oraș mai mare din apropiere.';
  @override
  String get schattingBewolking =>
      'Sursa noastră meteo nu are aici măsurători ale luminii solare. Estimăm soarele din gradul de acoperire cu nori, deci e mai puțin precis.';
  @override
  String get aantalPanelen => 'Numărul de panouri';
  @override
  String get richting => 'Încotro sunt orientate panourile?';
  @override
  List<String> get compass => const [
        'N',
        'NE',
        'E',
        'SE',
        'S',
        'SV',
        'V',
        'NV',
      ];
  @override
  List<String> get compassLong => const [
        'Nord',
        'Nord-est',
        'Est',
        'Sud-est',
        'Sud',
        'Sud-vest',
        'Vest',
        'Nord-vest',
      ];
  @override
  String get tweedeKant => 'Încotro e orientată a doua parte?';
  @override
  String get meerDakvlakken => 'Panouri orientate în mai multe direcții';
  @override
  String get meerDakvlakkenUitleg =>
      'De exemplu est și vest, sau un acoperiș plat și unul înclinat.';
  @override
  String dakvlak(int n) => 'Partea de acoperiș $n';
  @override
  String get dakvlakToevoegen => 'Adaugă o parte';
  @override
  String get dakvlakWeghalen => 'Șterge partea';
  @override
  String get weergave => 'Aspect';
  @override
  String get themaSysteem => 'Ca pe telefon';
  @override
  String get themaLicht => 'Luminos';
  @override
  String get themaDonker => 'Întunecat';
  @override
  String get verdelingVraag => 'Câte panouri sunt pe fiecare parte?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: ${_plural(n1, one: '$n1 panou', few: '$n1 panouri', other: '$n1 de panouri')} · '
      '$kant2: ${_plural(n2, one: '$n2 panou', few: '$n2 panouri', other: '$n2 de panouri')}';
  @override
  String get soortDak => 'Tipul acoperișului';
  @override
  String get dakSchuin => 'Înclinat (${approx('35°')})';
  @override
  String get dakPlat => 'Plat (${approx('12°')})';
  @override
  String get dakSteil => 'Foarte înclinat (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Dacă o completezi, aplicația calculează mai exact pentru panourile tale. Câți kWh au produs anul trecut? Găsești asta în aplicația invertorului.';
  @override
  String get jaarOpbrengstKort => 'Producția de anul trecut (opțional)';
  @override
  String get jaarOpbrengstFout =>
      'Introdu numărul complet, de exemplu 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Este un număr neobișnuit pentru aceste panouri. Verifică numărul de zerouri.';
  @override
  String get batterijVraag => 'Ai o baterie pentru energia solară?';
  @override
  String get batterijNee => 'Nu';
  @override
  String get batterijThuis => 'Baterie de casă';
  @override
  String get batterijStekker => 'Baterie plug-in';
  @override
  String get batterijStekkerUitleg => 'Le ai pe amândouă? Alege-le pe amândouă.';
  @override
  String get stap3Titel => 'Ce aparate să meargă cu energie solară?';
  @override
  String get timerVraag => 'Ce fel de temporizator are mașina ta de spălat?';
  @override
  String get timerVraagVaatwasser =>
      'Ce fel de temporizator are mașina ta de spălat vase?';
  @override
  String get zelfdeTimerVaatwasser =>
      'Mașina de spălat vase are același temporizator ca mașina de spălat rufe';
  @override
  String get timerVraagDroger => 'Ce fel de temporizator are uscătorul tău?';
  @override
  String get zelfdeTimerDroger =>
      'Uscătorul are același temporizator ca mașina de spălat';
  @override
  String get eigenApparaatToevoegen => 'Adaugă un aparat propriu';
  @override
  String get eigenApparaatAanpassen => 'Aparatul tău';
  @override
  String get eigenVoorbeelden => 'Alegere rapidă:';
  @override
  String get eigenNaam => 'Nume';
  @override
  String get eigenNaamHint => 'De ex. mașină de pâine';
  @override
  String get eigenVermogen =>
      'Câți wați? Vezi eticheta de pe aparat.';
  @override
  String get eigenDuur => 'Cât timp merge?';
  @override
  String get eigenPiekDuur => 'Cât durează partea care consumă cel mai mult?';
  @override
  String get eigenPiekVraag => 'Când consumă cel mai mult?';
  @override
  String get eigenPiekGelijk => 'Cam la fel tot timpul';
  @override
  String get eigenPiekBegin => 'Mai ales la început (încălzire)';
  @override
  String get eigenTimerVraag => 'Ce fel de temporizator are?';
  @override
  String get eigenWegVraag => 'Poate merge când nu e nimeni acasă?';
  @override
  String get eigenNietVoor =>
      'Nu pentru calorifer electric, plită, friteuză sau fier de călcat: acestea nu trebuie lăsate să meargă nesupravegheate.';
  @override
  String get weghalen => 'Șterge';
  @override
  String get wijzigingenBewaren => 'Salvezi modificările?';
  @override
  String get weggooien => 'Renunță';
  @override
  String get voorbeeldEbike => 'Baterie e-bike';
  @override
  String get voorbeeldOntvochtiger => 'Dezumidificator';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000}.${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0oră', few: '$h\u00A0ore', other: '$h\u00A0de ore');
    final ms = _plural(m, one: '$m\u00A0minut', few: '$m\u00A0minute', other: '$m\u00A0de minute');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs și $ms';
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
  String get timerKlaarOver => 'Gata în … h';
  @override
  String get timerStartOver => 'Pornire în … h';
  @override
  String get timerEindtijd => clockTexts('Ora de terminare (de ex. gata la 14:00)');
  @override
  String get timerGeen => 'Fără temporizator';
  @override
  String get timerBereik => 'Până la câte ore merge temporizatorul tău?';
  @override
  String get thuisVraag =>
      'E de obicei cineva acasă ziua ca să pornească aparatele?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Da: aplicația alege pentru fiecare aparat ora cea mai însorită. Îl '
          'pornești tu sau folosești temporizatorul. Uscătorul poate merge și '
          'ziua.'
      : 'Nu: mașina de spălat și mașina de spălat vase primesc o setare de '
          'temporizator, ca să meargă la soare cât nu ești acasă. Uscătorul '
          'așteaptă până ești acasă: e mai sigur să fii de față cât merge. Cu '
          'notificarea de seară știi cu o seară înainte cum să setezi '
          'temporizatorul.';
  @override
  String get infoStekkerTitel => 'Ce sunt panourile plug-in?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Panourile plug-in (de balcon) sunt câteva panouri pe care le conectezi chiar '
      'tu la priză. ${general ? 'Câți wați sunt permiși diferă de la o țară la alta.' : 'Împreună pot da cel mult ${_plural(watts, one: '$watts watt', few: '$watts wați', other: '$watts de wați')}.'}\n\n'
      'La „$omvormerVraag” alege câți wați are voie să dea kitul tău. '
      'Ai și panouri pe acoperiș? Atunci asta contează doar pentru panourile '
      'plug-in, nu pentru acoperiș.';
  @override
  String get infoBatterijTitel => 'Baterie de casă sau baterie plug-in?';
  @override
  String get infoBatterij =>
      'Baterie de casă: o baterie mare (adesea de 5 până la 15 kWh) pe care o '
      'montează un instalator. Stochează o mare parte din energia ta solară '
      'în timpul zilei.\n\n'
      'Baterie plug-in: o baterie mai mică (adesea de 1 până la 3\u00A0kWh) pe care '
      'o conectezi chiar tu la priză. De obicei dă cel mult 800 de wați. Câți wați sunt permiși diferă de la o țară la alta.\n\n'
      'Le poți avea pe amândouă. Atunci alege-le pe amândouă.\n\n'
      'Ce înseamnă asta pentru aplicație? Cu o baterie de casă, ora contează '
      'mai puțin: bateria stochează deja surplusul. Doar cu o baterie '
      'plug-in, ora contează în continuare: o mașină de spălat consumă cam '
      '2.000 de wați când încălzește apa, mult mai mult decât dă bateria.\n\n'
      'Pană de curent? O baterie alimentează casa doar dacă a fost instalată cu o conexiune de rezervă. Întreabă instalatorul.';
  @override
  String get infoThuisTitel => 'De ce această întrebare?';
  @override
  String get infoThuis =>
      'Răspunsul tău schimbă planul astfel:\n\n'
      '• Da: aplicația alege pentru fiecare aparat ora cea mai însorită. Îl '
      'pornești tu sau folosești temporizatorul.\n\n'
      '• Nu: mașina de spălat și mașina de spălat vase primesc o setare de '
      'temporizator, ca să meargă la soare cât nu ești acasă. Aplicația '
      'planifică uscătorul doar pentru când ești acasă: e mai sigur să fii de '
      'față. Cu notificarea de seară știi cu o seară înainte cum să setezi '
      'temporizatorul.\n\n'
      '• Ziua, frigiderul, routerul și alte aparate folosesc și ele curent de la soare. '
      'Așa rămâne mai puțin pentru mașina de spălat. '
      'Cu cineva acasă, acest consum e mai mare: aplicația calculează cu circa 400 de\u00A0wați, altfel cu 250 de\u00A0wați. '
      'De aceea aplicația planifică atunci puțin mai prudent.';
  @override
  String get auto2Vraag => "Încarci acasă și o a doua mașină electrică?";
  @override
  String get auto2ThuisVraag => "Când stă a doua mașină acasă ziua?";
  @override
  String get auto2Uitleg =>
      "A doua mașină primește soarele care rămâne cât timp se încarcă prima. Orele ieftine și notificarea rămân pentru prima mașină.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'A doua mașină: setează curentul de încărcare pe $amps\u00A0A, de la $from la $to. Cam $kwh\u00A0kWh de pe acoperiș.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "A doua mașină: este totuși acasă? Atunci de la $from la $to, la $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "A doua mașină: azi rămâne prea puțin soare după prima mașină."
      : "A doua mașină: mâine va rămâne prea puțin soare după prima mașină.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Mașină: setează stația de încărcare sau aplicația mașinii pe $amps A (curent de încărcare), de la $from la $to. Cam $kwh kWh de pe acoperiș.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler
          ? 'Mașină electrică și boiler'
          : (car ? 'Mașină electrică' : 'Boiler');
  @override
  String get autoNiet =>
      'Mașină: nu mai e destul soare azi. Încarc-o când îți convine.';
  @override
  String get autoVoorbij =>
      'Mașină: soarele de azi s-a terminat. Încarc-o când îți convine.';
  @override
  String get boilerVoet =>
      "Prea puțină apă caldă iarna? Adaugă un al doilea interval noaptea. Nu seta boilerul sub 60\u00A0°C.";
  @override
  String get autoVraag => 'Încarci acasă o mașină electrică?';
  @override
  String get autoGeen => 'Nu';
  @override
  String get auto1Fase => 'Da, monofazat (1\u00A0fază)';
  @override
  String get auto3Fasen => 'Da, trifazat (3\u00A0faze)';
  @override
  String get ampVraag =>
      "Cu câți amperi pe fază se încarcă mașina ta? Alege valoarea mai mică dintre mașină și stația de încărcare.";
  @override
  String get boilerVraag =>
      'Ai un boiler cu programator sau o pompă de căldură cu rezervor de apă caldă?';
  @override
  String get boilerGeen =>
      "Nu sau nu știu";
  @override
  String get boilerElektrisch => 'Boiler electric';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Boiler solar cu rezistență electrică';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Pompă de căldură (apă caldă) cu program orar propriu";
  @override
  String get ja => 'Da';
  @override
  String get nee => 'Nu';
  @override
  String get meldingKnop => 'Anunță-mă în zilele însorite';
  @override
  String get zonderMelding => 'Arată-mi planul';
  @override
  String get verder => 'Continuă';
  @override
  String get terug => 'Înapoi';
  @override
  String get klaar => 'Gata';

  @override
  String get instellingen => 'Setări';
  @override
  String get meldingen => 'Notificări';
  @override
  String get ochtendmelding => 'Notificarea de dimineață';
  @override
  String get tijdOchtendmelding => 'Ora notificării de dimineață';
  @override
  String get tijdAvondmelding => 'Ora notificării de seară';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Alege o oră de la 16:00 încolo. Notificarea dispare la miezul nopții; planul este apoi în aplicație.');
  @override
  String get avondmelding => 'Notificarea de seară: planul pentru mâine';
  @override
  String get privacyBronnen => 'Confidențialitate și surse';
  @override
  String get privacyTekst =>
      'Nu ai nevoie de cont, iar aplicația nu ne trimite nimic din ce am putea citi. Ne ajunge doar un mesaj de feedback pe care ni-l trimiți tu.\n\nPentru vreme, telefonul tău cere singur o prognoză (date de la servicii meteo precum cel german, DWD). Prognoza e pentru locul tău, iar aplicația o combină cu propriile tale panouri, cu acoperișul și cu aparatele tale. În orice țară, aplicația cere prognoza mai întâi din propriile noastre fișiere meteo de la Bunny.net (o firmă europeană). Ca locul tău să rămână privat, acolo telefonul descarcă vremea pentru o regiune mare. Din ea, telefonul alege singur prognoza pentru locul tău, un pătrat de circa 10\u00A0km. Așa nimeni nu află unde locuiești, iar prognoza rămâne locală. Dacă fișierele noastre meteo nu merg, un telefon cu Android cere prognoza de la Bright Sky. Aplicația trimite atunci locul tău, rotunjit la o zonă de circa 10\u00A0km. Ca la orice cerere pe internet, serviciul meteo întrebat îți vede adresa IP.\n\nPe un iPhone sau iPad, aplicația ia vremea doar din propriile noastre fișiere meteo de la Bunny.net, în orice țară.\n\nFără conectare, toate setările tale rămân pe telefon. Dacă îți conectezi familia, pornirile tale trec criptate prin micul nostru script de la Bunny.net; noi nu le putem citi. Dacă îți conectezi familia, merg criptate și setările casei tale (cum ar fi localitatea, acoperișul, aparatele și contractul), ca un membru al familiei să le poată prelua cu un singur buton. Noi nu le putem citi. Trece și ce aparat ai marcat azi ca Deja făcut. Asta nu contează niciodată ca economie.\n\nCu un contract dinamic, telefonul descarcă de la Bunny.net și fișierul de prețuri al zonei tale de preț. În Australia (fără Australia de Vest și Teritoriul de Nord), este fișierul regiunii tale din NEM. În Danemarca, dacă îți alegi operatorul de rețea, descarcă și fișierul lui de tarife. Localitatea ta nu este trimisă. La fiecare cerere, și pe Android, serviciul îți vede adresa IP, ca la orice site.';
  @override
  String get privacyTekstKoppelen =>
      "Dacă conectezi un contor, un invertor sau o baterie, telefonul îl citește doar cât timp aplicația este deschisă: de obicei direct în propriul tău wifi, la câteva mărci prin serviciul producătorului, cu o cheie pe care ți-o faci chiar tu acolo. Cheia aceea merge doar la acel producător, nu la noi. Dacă îți conectezi și familia, adresa dispozitivului (fără cheie) și măsurătorile lui merg criptate.";
  @override
  String get privacyVerklaring => 'Politica de confidențialitate completă';
  @override
  String get ossLicenties => 'Licențe open-source';
  @override
  String get weerdataLicentie => 'Licența datelor meteo (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Notificările sunt oprite pentru SunMoment. Pornește-le din setările aplicației.';

  @override
  String klaarRond(String tijd) => 'gata pe la $tijd, când ajungi acasă';

  @override
  String get gedaan => 'Pornit';
  @override
  String get widgetMeerApparaten => 'Alte aparate';
  @override
  String mijlpaal(int n) =>
      'Etapă importantă: ${n == 1 ? 'prima' : 'a $n-a'} pornire cu propria energie solară.';
  @override
  String zonweek(int n) => n == 0
      ? 'Încă nicio pornire cu energie solară săptămâna asta'
      : '${_plural(n, one: 'O dată', few: 'De $n ori', other: 'De $n de ori')} cu energie solară săptămâna asta';
  @override
  String get huisVol =>
      'Familia e completă: are loc pentru 8 telefoane. Telefoanele vechi care nu au fost deconectate mai contează 90 de zile. Nu vrei să aștepți? Atinge „$huisNieuweCode” și trimite codul nou celorlalți.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Nu poți plăti acum? Folosește SunMoment gratuit.";
  @override
  String get gratisVragenTitel =>
      "Folosește SunMoment gratuit";
  @override
  String get gratisVragenUitleg =>
      "Oricine merită să-și folosească inteligent propriul soare sau orele ieftine, chiar și când banii sunt puțini o vreme. Fiecare kWh din propria energie solară pe care îl folosești tu nu mai trebuie luat din rețea. De aceea poți folosi SunMoment și gratuit. Primești totul pe acest telefon, fără întrebări.";
  @override
  String get gratisVragenUitleg2 =>
      "O duci mai bine mai târziu? Poți oricând să cumperi aplicația sau să lași un bacșiș ($instellingen → $volledigTitel). Așa îi ajuți și pe alții care nu și-o permit.";
  @override
  String get gratisVragenJa =>
      "Folosește gratuit";
  @override
  String get gratisGekozen =>
      "Folosești SunMoment gratuit. Ne bucurăm că ești alături de noi.";
  @override
  String get gratisGekozenKort =>
      "Folosești SunMoment gratuit.";
  @override
  String get tochKopen =>
      "Cumpără totuși";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Poți cumpăra SunMoment acum?";
  @override
  String get gratisVraagTekst =>
      "Folosești SunMoment gratuit de ceva vreme. Poți plăti acum? Cu o singură cumpărare ajuți aplicația să meargă mai departe și îi ajuți pe cei care nu pot plăti. Poți continua și gratuit; atunci nu se schimbă nimic.";
  @override
  String get gratisDoorgaan =>
      "Continuă gratuit";
  @override
  String get nietMeerVragen =>
      "Nu mai întreba";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Vreme: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Vreme: KNMI și serviciul meteo german (DWD)";
  @override
  String get knmiBron => "Sursa: KNMI, CC BY 4.0, prelucrat";
  @override
  String bronBewerkt(String bron) =>
      "Sursa: $bron, prelucrat";
  @override
  String weerKortVan(String namen) => 'Vreme: $namen';
  @override
  String get dmiBron => "Sursa: DMI, CC BY 4.0, prelucrat";
  @override
  String get ecmwfBron =>
      'Acest serviciu se bazează pe date și produse ale European Centre for Medium-Range Weather Forecasts (ECMWF). Sursa: www.ecmwf.int, licență CC BY 4.0, prelucrate de SunMoment. ECMWF nu răspunde pentru erori sau lipsuri din date, pentru disponibilitatea lor sau pentru daune cauzate de folosirea lor.';
  @override
  String get noaaBron => "Sursa: NOAA (HRRR), prelucrat";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Alege marca ta";
  @override
  String get koppelMerkNietInProef =>
      "Această marcă nu face parte din această probă. Aplicația nu o citește. Deconecteaz-o aici.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment a dezactivat temporar această marcă de la distanță. Aplicația nu citește acum acest dispozitiv. Imediat ce marca e din nou activă, citirea continuă de la sine; nu trebuie să faci nimic.";
  @override
  String get koppelNieuwereVersie =>
      "Aceste conexiuni provin dintr-o versiune mai nouă a aplicației. Actualizează aplicația ca să le modifici.";
  @override
  String get koppelModbusWaarschuwing =>
      "Citește asta înainte să pornești Modbus. Modbus nu are parolă. Cât timp e pornit, orice aparat din rețeaua ta de acasă, inclusiv al unui musafir sau un aparat infectat, îți poate citi invertorul și, la multe modele, îi poate și schimba setările. Alege „doar citire” dacă aparatul tău are această opțiune. Nu deschide în router niciun port către acest aparat. Dacă o stație de încărcare sau un sistem de gestionare a energiei folosește deja Modbus, întreabă mai întâi instalatorul. Oprește din nou Modbus când nu mai folosești conexiunea: deconectarea în SunMoment nu face asta. Ai îndoieli? Lasă-l oprit; aplicația funcționează și fără conexiune.";
  @override
  String get koppelModbusZelfAan =>
      "Îl pornesc eu";
  @override
  String get koppelModbusUit =>
      "Oprește din nou Modbus pe aparatul tău când nu îl mai folosești.";
  @override
  String get koppelTesterMededeling =>
      "Testezi o versiune de probă. Această marcă nu a fost încă testată pe un aparat real. Aplicația doar citește valori măsurate și nu trimite setări. Dacă trebuie să pornești ceva pe aparatul tău, citește mai întâi avertismentul de la acel pas și oprește-l din nou după test dacă nu vrei să-l păstrezi. Nu opri niciodată o parolă pentru acest test. Dacă ceva nu merge sau ai îndoieli: oprește-te și scrie-ne un e-mail. Participarea e gratuită și voluntară; poți renunța oricând.";
  @override
  String get koppelVerslagUitleg =>
      "Cu „Trimite raportul de test” trimiți către Gala Apps: marca, modelul, firmware-ul, portul și valorile măsurate rotunjite. Fără adresă IP și fără număr de serie. Vedem și numele și adresa de e-mail sau numărul de pe care îl trimiți. Îl folosim ca să îmbunătățim conectarea și ca să notăm că o marcă funcționează pe un aparat real. Mesajul tău îl ștergem cel târziu după 12 luni; raportul îl păstrăm fără numele și adresa ta. Trimiterea este voluntară; prin trimitere îți dai consimțământul. Retragere sau ștergere: scrie-ne un e-mail.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Cum îi spune marca ta?";
  @override
  String get timerMerkIntro =>
      "Din manuale pe care le-am citit. Atinge marca ta.";
  @override
  String timerMerkNaam(String naam) =>
      "În manual se numește „$naam”.";
  @override
  String timerMerkKies(String keuze) =>
      "Alege în aplicație: „$keuze”.";
  @override
  String get timerMerkStapHalf =>
      "Această mașină se reglează în pași de o jumătate de oră.";
  @override
  String get timerMerkStapUur =>
      "Această mașină se reglează în pași de o oră.";
  @override
  String timerMerkMax(String uren) =>
      "Poți seta cu până la $uren înainte.";
  @override
  String timerMerkMin(String uren) =>
      "Cel mai scurt timp este $uren.";
  @override
  String get timerMerkBron =>
      "Asta vine din manualul sau pagina de ajutor a mărcii. Alt model poate funcționa altfel. Atunci uită-te în manualul mașinii.";
  @override
  String get timerHulpMerkNiet =>
      "Marca ta nu e aici? Fiecare marcă îi spune altfel. Uită-te în manualul mașinii.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Doar dacă e cineva acasă";
  @override
  String get thuisAlleenUit =>
      "Poate merge cu temporizatorul când nu ești acasă.";
  @override
  String get thuisAlleenAan =>
      "Atunci planificăm aparatul doar când e cineva acasă. Într-o zi în care nu ești acasă, așteaptă până te întorci.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: pornește chiar înainte să pleci. Soare: ${approxPercent(pct)} (după ce ajungi acasă ${approxPercent(later)}). Doar dacă este sigur pentru acest aparat.";
  @override
  String zodraThuis(String name) =>
      "$name: pornește imediat ce ajungi acasă. Cu fiecare oră mai târziu e mai puțin soare.";
  @override
  String get avondMaaktNietUit =>
      "Când ajungi acasă, soarele aproape a dispărut. Atunci nu mai contează la ce oră pornești ceva.";
  @override
  String get eerderWegHint =>
      "Pleci mai devreme? Atunci alege o oră mai devreme pentru notificare.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: azi nu e nimeni acasă în timpul zilei."
      : "$names: mâine nu e nimeni acasă în timpul zilei.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Mâine e cineva acasă și se anunță soare."
      : "${const ['Luni', 'Marți', 'Miercuri', 'Joi', 'Vineri', 'Sâmbătă', 'Duminică'][weekday - 1]} e cineva acasă și se anunță soare.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "La „$tegel” scrie că ${const ['lunea', 'marțea', 'miercurea', 'joia', 'vinerea', 'sâmbăta', 'duminica'][weekday - 1]} e cineva acasă în timpul zilei.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Ești acasă în weekend? Setează asta la „$tegel”. Atunci planificăm și uscătorul de rufe în acele zile."
      : "Ești acasă în weekend? Setează asta la „$tegel”. Atunci planificăm în acele zile și aparatele care așteaptă să fie cineva acasă.";
  @override
  String get weekendInstellen => "Setează weekendul";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Bateria ta plug-in este plină în jurul orei $tijd. Ce pornești după aceea merge pe soare care altfel ar ajunge în rețea.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Ales de aplicație: bateria ta plug-in ${kw == null ? '' : 'se încarcă și se descarcă cu până la $kw kW și '}dă curent casei când e nevoie. Dă mereu aceeași cantitate? Atunci momentul de după ce s-a umplut contează și mai mult.";
  @override
  String get accuStekkerGrootteVraag =>
      "Cât de mare e bateria ta plug-in?";
  @override
  String get accuStekkerZonderGrootte =>
      "Fără capacitate, aplicația nu poate spune când e plină. Capacitatea e în aplicația sau manualul bateriei.";
  @override
  String get accuStekkerHint =>
      "Completează capacitatea și aplicația îți spune când e plină.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Calculat fără bateria ta plug-in. De aceea nu apare aici nicio sumă. Completează capacitatea la $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Cu bateria ta plug-in contează ca economie cât ia casa mai puțin din rețea față de aceeași pornire la o oră obișnuită (un start între $van și $tot). Aplicația calculează asta pe intervale de o jumătate de oră, cu bateria ta.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "În zilele însorite, soarele tău și orele ieftine indică de obicei același moment: în jurul prânzului. Atunci acest plan te ajută și cu un contract dinamic.";
  @override
  String voorproefGeld(String money) =>
      "Cu tariful tău, asta valorează ${approx(money)} pe an.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Cu tariful tău, din $year asta valorează ${approx(money)} pe an.";
  @override
  String get voorproefZonderKosten =>
      "Plătești costuri de livrare în rețea? Introdu-le și aplicația le ia în calcul.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'În 4 din 5 zile, panourile tale au produs cel mult cu ${percent(pct)} mai mult sau mai puțin decât se estima. Se vede din ${_plural(dagen, one: '$dagen zi', few: '$dagen zile', other: '$dagen de zile')} introduse de tine.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Încarci acasă o mașină electrică sau ai un boiler? Consumă mult curent. Atunci aplicația îți spune și orele cele mai ieftine pentru ele.'
      : boiler
      ? 'Încarci acasă o mașină electrică sau ai un boiler? Consumă mult curent. Atunci aplicația le planifică și pe ele după soarele tău.'
      : 'Încarci acasă o mașină electrică? Atunci aplicația îți spune și când e cel mai ieftin să încarci.';
  @override
  String get grootTijdschakelaar =>
      'Setezi ora o singură dată. E bună pentru următoarele săptămâni.';
  @override
  String kanAltijdBij(String group) =>
      'Poți schimba oricând în $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Mașină: poți încărca de la $from la $to, la $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Se încarcă ziua ta…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Trage ecranul în jos ca să încerci din nou.";
  @override
  String get verouderdOnlineVervolg =>
      "Nu trebuie să faci nimic: noua prognoză vine de la sine. Până atunci, planul e mai puțin sigur.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Setările tale nu pot fi citite";
  @override
  String get instellingenOnleesbaarTekst =>
      "Aplicația nu îți poate citi setările acum. Încearcă din nou. Nu merge? Atunci configurează aplicația din nou. Ne poți trimite și un raport.";
  @override
  String get opnieuwInstellen =>
      "Configurează din nou";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Corsica nu este încă inclusă. Acolo, regulile pentru curentul pe care îl dai înapoi în rețea sunt altele decât în Franța continentală.';
  @override
  String get tariefBandUitleg =>
      'Aplicația îți calculează economia cu prețul tău pentru orele ieftine de mai sus, nu cu acest preț.';
  @override
  String get tariefBandLeeg =>
      'Completează mai sus prețul tău pentru orele ieftine și pentru cele scumpe.';
  @override
  String get tariefUurUitleg =>
      'Cât plătești în medie pe kWh, cu taxe și TVA. Deci nu doar ce se adaugă la prețul bursei.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Până în $jaar inclusiv ai avut încă compensare. Ce ai făcut atunci se socotește doar pentru costurile de livrare în rețea."
      : "Până în $jaar inclusiv ai avut încă compensare. Ce ai făcut atunci nu se socotește în bani.";
  @override
  String get koopPuntAuto => "Încărcarea mașinii în orele ieftine";
  @override
  String get koopPuntKlein => "Când curentul tău solar ajunge pentru încărcare și aparate mici";
  @override
  String get proefNietGestartKort => "Perioada de probă gratuită nu a început";
  @override
  String get proefWachtGoedkeuring =>
      "Perioada de probă gratuită încă așteaptă aprobarea. Este contul unui copil? Atunci un părinte trebuie mai întâi să o aprobe pe propriul dispozitiv. Nu plătești nimic pentru ea.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Prețul bursei e negativ ${isToday ? "azi" : "mâine"} între $van și $tot. Totuși, alt moment e mai ieftin, pentru că în aceste ore costurile de rețea sunt mai mari.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Prețul bursei e negativ acum, până la $tot. Totuși, alt moment e mai ieftin, pentru că în aceste ore costurile de rețea sunt mai mari.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "În Germania, prețul bursei e negativ ${isToday ? "azi" : "mâine"} $uren.";
  @override
  String get deMeestalNl => "În Țările de Jos e de obicei la fel atunci.";
  @override
  String get deMeestalBe => "În Belgia e de obicei la fel atunci.";
  @override
  String get deAdviesDynamisch =>
      "Cu contractul tău dinamic, mai bine nu livra în rețea atunci. La nevoie, oprește invertorul din aplicația lui. Pornește aparatele mari în acele ore.";
  @override
  String get deAdviesVast =>
      "Cu preț fix sau compensare nu trebuie să faci nimic. Folosește pur și simplu curentul tău solar.";
  @override
  String deGoedkoopst(String uren) =>
      "După prețul german, cele mai ieftine trei ore sunt $uren. De obicei sunt cele mai ieftine și pentru tine.";
  @override
  String get deBron =>
      "Pe baza prețului bursei din Germania, nu a prețului tău. Sursa: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Sursa: prețul bursei din Germania, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "În Austria prețul bursei poate fi atunci și el negativ.";
  @override
  String get deKanOokCh =>
      "În Elveția prețul bursei poate fi atunci și el negativ.";
  @override
  String get deKanOokCz =>
      "În Cehia prețul bursei poate fi atunci și el negativ.";
  @override
  String get de51Nieuw =>
      "Sistemele mai noi pot să nu primească plată pentru energia livrată în rețea în acele ore. Folosește sau stochează atunci propria energie solară.";
  @override
  String get de51Mogelijk =>
      "Sistemul tău a fost pus în funcțiune pe 25 februarie 2025 sau mai târziu? Atunci este posibil să nu primești plată pentru energia livrată în rețea în acele ore. Folosește sau stochează atunci propria energie solară.";
  @override
  String get deNieuwVraag =>
      "Sistem pus în funcțiune pe 25 februarie 2025 sau mai târziu";
  @override
  String get deNieuwUitleg =>
      "Atunci este posibil să nu primești plată pentru energia livrată în rețea în orele cu prețul bursei negativ.";
  @override
  String de60Voorstel(String watt) =>
      "Propunere: 60% din putere, $watt. Sistemele noi fără contor inteligent adesea nu pot livra mai mult. Schimbă valoarea dacă la tine e altfel.";
  @override
  String get deVanaf2027Vraag =>
      "Sistem pus în funcțiune pe 1 ianuarie 2027 sau mai târziu";
  @override
  String get deVanaf2027Uitleg =>
      "Atunci poți livra adesea cel mult 50% din putere, în loc de 60%.";
  @override
  String de50Voorstel(String watt) =>
      "Propunere: 50% din putere, $watt. Sistemele pornite din 2027 adesea nu pot livra mai mult până la montarea unui contor inteligent cu unitate de control. Schimbă valoarea dacă la tine e altfel.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Propunere: 50% din putere, $watt. Sistemele de cel puțin 20\u00A0kWp pornite din 2027 adesea nu pot livra mai mult, nici cu contor inteligent. Schimbă valoarea dacă la tine e altfel.";
  @override
  String get netUrenTitel =>
      "Ore de rețea ieftine (§ 14a, modulul 3)";
  @override
  String get netUrenUitleg =>
      "Ai la operatorul de rețea un tarif de rețea variabil în timp pentru pompa de căldură, stația de încărcare sau bateria de acasă? Alege operatorul tău de rețea. Dacă nu este în listă, introdu orele ieftine din lista lui de prețuri.";
  @override
  String get netUrenOpRekening =>
      'Pe factura de curent caută „Netzbetreiber”. Poate fi altă firmă decât furnizorul tău.';
  @override
  String get netUrenZoek =>
      'Caută după nume sau loc';
  @override
  String get netUrenOmgeving =>
      'În zona ta';
  @override
  String get netUrenAlle =>
      'Toți operatorii de rețea';
  @override
  String netUrenVanafDag(String datum) =>
      "De la $datum, tariful de rețea depinde de oră. Atunci aplicația planifică în orele mai ieftine.";
  @override
  String get netUrenZelf =>
      'Aplicația nu are orele acestei firme. Introdu-le chiar tu din lista de prețuri.';
  @override
  String get netUrenToevoegen =>
      "Adaugă ore";
  @override
  String get netUrenGeen =>
      "Necompletat";
  @override
  String get deAdviesEigenApp =>
      "Uită-te în aplicația ta de prețuri; dacă prețul e negativ acolo, mai bine nu livra în rețea.";
  @override
  String get gbMeterOpGmt => 'Contorul meu rămâne pe ora GMT tot anul';
  @override
  String get gbWintertijdUren =>
      "Unele contoare rămân tot anul pe ora de iarnă (GMT). Atunci, vara, orele tale ieftine încep cu o oră mai târziu pe ceas. Verifică pe factură sau întreabă furnizorul.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Bateria ta se încarcă mai încet decât dă soarele. Încă de pe la ora $tijd, o parte din soarele tău merge în rețea: un moment bun pentru aparatele tale.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Apă caldă: prea puțin soare în aceste săptămâni. Lasă pompa de căldură să-și urmeze propriul program.";
  @override
  String get warmtepompBoilerVoet =>
      "Pompa ta de căldură are un program care încălzește uneori apa mai tare (împotriva legionellei, o bacterie)? Lasă-l pornit.";
  @override
  String get boilerBalkonDal =>
      "Boiler: panoul tău de balcon este prea mic pentru boiler. Lasă-l să încălzească în orele tale ieftine.";
  @override
  String get boilerBalkonEenPrijs =>
      "Boiler: panoul tău de balcon este prea mic pentru boiler. Ora nu schimbă factura.";
  @override
  String get boilerBalkonNacht =>
      "Boiler: panoul tău de balcon este prea mic pentru boiler. Lasă-l să încălzească noaptea.";
  @override
  String get uurEenheid => 'h';
  @override
  String get ogMeldingSchatting =>
      "Este o estimare: aplicația nu știe cât de plină e bateria ta. Uită-te cât de plină este și introdu asta în aplicație ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Azi mai rămân ${approxKwh(kwh)} pentru aparatele mari.'
      : 'Mâine mai rămân ${approxKwh(kwh)} pentru aparatele mari.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Dacă nu poate aștepta: urmărește bateria.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Mâine ora nu contează';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Bateria ta nu primește mâine aproape deloc soare.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Scrie „dinamic” în contract sau aplicația furnizorului arată un preț orar sau pe sfert de oră? Atunci alege „$contractUur”.";
  @override
  String get contractUurWel =>
      "Aplicația preia în fiecare zi prețurile pe oră pentru zona ta și îți spune când merg aparatele tale cel mai ieftin.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Ceasul telefonului tău nu este corect. Setează ora pe automat în setările telefonului, iar orele din aplicație vor fi corecte.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Notificarea de seară a lipsit ${_plural(n, one: 'o dată', few: 'de $n ori', other: 'de $n de ori')} în ultimele zile. Adesea telefonul oprește aplicația ca să economisească bateria.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Funcționează când notificările sunt pornite ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (ceasul aparatului încă nu e schimbat? Atunci $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Explicație: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Acest număr este pentru locul tău de dinainte și aici nu contează. Când știi cât au produs aici panourile tale într-un an, completează-l.";
  @override
  String get wegVervangVraag =>
      "Ai planificat deja această călătorie. Vrei să o înlocuiești cu cea nouă?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Planul tău nu a putut fi făcut acum. Nu e o problemă de conexiune la internet. Încearcă din nou.";
  @override
  String get autoNietMorgen =>
      "Mașină: mâine nu va fi destul soare pentru încărcare. Încarc-o când îți convine.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Bateria ta: mâine seară ${approxKwh(kwh)}${ochtend ? ', ajunge până dimineața' : tot == null ? '' : ', ajunge până la ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: mâine seară din baterie, de la $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Mâine se aplică toată ziua tariful tău redus. Ora nu contează.';
  @override
  String get frSeizoenUren =>
      'În Franța, orele tale ieftine pot fi diferite vara și iarna. Verifică-le pe factură când se schimbă sezonul (1 aprilie și 1 noiembrie).';
  @override
  String get landVraagPerioden =>
      'Factura ta arată un preț diferit pe kWh pentru P1, P2 și P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'azi $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Tarif zi-noapte";
  @override
  String get tariefTijdvakken => "Tarif pe intervale orare";
  @override
  String get tariefNachtLaag => "Tarif de noapte foarte mic";
  @override
  String get tariefMiddag => "Ore ieftine la prânz";
  @override
  String get tariefNetUren => "Tarif de rețea în funcție de oră";
  @override
  String get salderenNaam => "compensare";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Folosește un cod';
  @override
  String get huisTeGroot =>
      'Sunt prea multe date de partajat. Deocamdată, ceilalți din casă nu văd pornirile noi de pe acest telefon. Încearcă din nou mai târziu.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "La $tijd ai introdus nivelul bateriei: cam $kwh\u00A0kWh. De atunci aplicația calculează pornind de la el.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "La $tijd bateria ta conectată arăta cam $kwh\u00A0kWh. De atunci aplicația calculează pornind de la asta.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Cel mai bun moment pentru aparatele tale: pe soarele propriu sau în orele ieftine."
          : zon
              ? "Cel mai bun moment pentru aparatele tale: pe soarele propriu."
              : "Cel mai bun moment pentru aparatele tale: în orele ieftine.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag o spălare poate primi ${approxKwh(kwhDag)} de soare propriu, ${isToday ? 'azi' : 'mâine'} ${approxKwh(kwhNu)}. ${isToday ? 'Azi' : 'Mâine'} nu e un moment însorit bun pentru aparatele tale; în ziua aceea, probabil că da.";
  @override
  String get regelNaVensterZon =>
      "Nu mai încape în partea cea mai însorită a zilei. După aceea soarele mai acoperă o mare parte din pornire; cât anume, scrie mai sus.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Când să pornesc?";
  @override
  String get inAgendaBestand =>
      "Distribuie ca fișier de calendar";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Această comparație iese puțin în favoarea contractului tău: aplicația a pus aceste porniri tocmai în orele ieftine ale lui.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Orele sunt cele de acasă.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Termenii sau politica de confidențialitate s-au schimbat. Se găsesc în $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Trimite orele ieftine (de ex. ca să le tipărești)";
  @override
  String get koelkastTitel =>
      "Ore ieftine pentru următoarele 7 zile";
  @override
  String get koelkastVoet =>
      "Orele fixe din contractul tău de curent. Prin SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Lipsesc prețurile pe oră pentru azi. Verifică internetul și încearcă din nou.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Alege mai întâi țara.";
  @override
  String get adStekkerTelt =>
      "Contează și panourile plug-in.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Pentru vremea din zona ta. Fără adresă, fără GPS: o localitate din apropiere este de ajuns.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Pornești un aparat? Atinge „$timer” sau „$aan”. Atunci se numără aici.';
  @override
  String get dagenWeerLanger =>
      'Zilele deja cresc din nou.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Acest număr este pentru panourile tale de dinainte și acum nu contează. Când știi cât produc într-un an panourile de acum, completează-l.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Și pornirile anterioare se calculează cu prețurile tale de acum. Dacă prețurile se schimbă, se schimbă și această sumă.";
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
      'Lasă aparatele pentru ${isTomorrow ? 'mâine' : weekdagLang(weekday)}: '
      'atunci e mai mult soare, pe la $venster '
      '(${onzeker ? 'încă nesigur' : 'estimare'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Probabil că ${isToday ? 'în zilele următoare' : 'după mâine'} nu va fi '
      'vizibil mai însorit. Dacă nu poți '
      'aștepta, ${isToday ? 'azi' : 'mâine'} pe la $venster ai cea mai bună '
      'șansă (parțial cu propria energie solară).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Așteaptă până ${weekdagLang(weekday)}${onzeker ? ' (încă nesigur)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Cea mai bună zi pentru aparatele tale: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Salvarea nu a reușit. Telefonul e plin? Eliberează puțin spațiu și încearcă din nou.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'de la $van până la $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Mulțumim. Prognoza rămâne neschimbată.";
  @override
  String get terugbetaaldBewaard => "Setările și jurnalul tău rămân.";
  @override
  String allesWissenBewaar(String knop) =>
      "Nu se poate anula. Vrei să-ți păstrezi datele? Atunci atinge mai întâi „$knop”.";
  @override
  String allesWissenHuizen(String namen) =>
      "Se șterg și celelalte locuințe ale tale: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Telefonul iese și din familia ta. Ceilalți din familie își păstrează datele.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Vrei să primești în continuare notificări? Atinge aici sau deschide aplicația. Altfel, notificările se opresc de la sine.";
  @override
  String get laatsteVoorStilLente =>
      "După aceea mai primești cel mult una, când se întoarce soarele primăvara.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Bateriile tale sunt încărcate la ${percent(a)} și la ${percent(b)}.";
  @override
  String get kanaalLopend =>
      "Programe în curs";
  @override
  String get kanaalLopendUitleg =>
      "Când e gata un aparat, cât timp merge";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam gata pe la $tijd";
  @override
  String get snelWanneerKort =>
      "Când?";
  @override
  String get snelWanneerLang =>
      "Mașina de spălat: când?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Setări → Baterie → Lansare aplicații → SunMoment → dezactivează „Gestionare automată” și activează toate comutatoarele.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Setări → Aplicații → SunMoment → Utilizarea bateriei pentru aplicații → alege „Fără restricții”.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Setări → Baterie → Setări de economisire a energiei → Gestionarea bateriei aplicațiilor → SunMoment → activează „Permite activitatea în fundal”.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Ține apăsat pe pictograma SunMoment → Informații despre aplicație → Baterie → Optimizarea bateriei → alege „Neoptimizată”.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Ce poți face";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Compară prețul tău cu o ofertă cu ore ieftine, cu propriile tale cifre.";
  @override
  String get eenPrijsTipsUitleg =>
      "Cum folosești mai puțin curent. Cu sursa.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Doar o probă: setările tale rămân la fel.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Aplicația nu poate citi acest fișier. Alege un fișier creat de SunMoment (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Duminică: cea mai bună zi de spălat a săptămânii";
  @override
  String get weekKeuzeUitleg =>
      "O notificare duminică seara, doar când o zi e clar mai însorită.";
  @override
  String get kanaalOverzicht =>
      "Rezumate";
  @override
  String get kanaalOverzichtUitleg =>
      "Duminică seara: cea mai bună zi de spălat a săptămânii. Pe 1 ale lunii: luna trecută cu energie solară.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Ieri: estimat $verwacht, real $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Ieri aplicația estima $verwacht. Nu știe cât au produs de fapt panourile tale.";
  @override
  String get recordSindsBegin =>
      "Probabil cea mai însorită zi de când folosești aplicația.";
  @override
  String recordSinds(String datum) =>
      "Probabil cea mai însorită zi de la $datum încoace.";
  @override
  String get prijsMeldingSchakelaar =>
      "Notificare la preț mic";
  @override
  String get prijsMeldingUitleg =>
      "Cel mult una pe zi, doar ziua.";
  @override
  String get prijsMeldingNegatief =>
      "Prețul bursei sub 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Prețul tău sub $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Introdu prețul tău pe kWh, ca să poți alege și o limită proprie.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Prețul bursei sub 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Cât plătești atunci depinde de contractul tău.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Preț mic: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Prețul tău e atunci sub $grens pe kWh, cu taxele și adaosul tău.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Telefonul tău nu a putut salva acum cheia contorului. Încearcă din nou peste puțin timp.";
  @override
  String get nietBewaard =>
      "Telefonul tău nu a putut salva acum. Încearcă din nou peste puțin timp.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Bateria ta nu primește azi aproape deloc soare.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Gata: panourile dau acum $kw\u00A0kW.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Verificare: regulile din aplicație mai sunt corecte? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Verificare: ce mărci pentru conectare sunt dezactivate temporar? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Reguli acolo unde locuiești";
  @override
  String get regelsUitleg =>
      "Acestea sunt regulile care se aplică locului tău. La fiecare vezi sursa și când am verificat-o.";
  @override
  String get regelsGeen =>
      "Aplicația nu are reguli proprii pentru locul tău. Calculează cu ce completezi tu.";
  @override
  String get regelsVerouderd =>
      "Câteva reguli pentru locul tău nu au mai fost verificate de mult. Revin după o actualizare a aplicației.";
  @override
  String get regelBesparing =>
      "Cât economisește un kWh din soarele tău";
  @override
  String get regelRegeling =>
      "Regim pentru livrarea în rețea";
  @override
  String get regelOudeRegeling =>
      "Regim vechi pentru livrarea în rețea";
  @override
  String get regelPiek =>
      "Tarif de rețea pe consumul tău cel mai mare";
  @override
  String get regelSpitsuren =>
      "Ore de vârf în rețea";
  @override
  String get regelStekker =>
      "Panouri plug-in";
  @override
  String get regelFeestdagen =>
      "Sărbători cu tarif redus";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Lista pentru anul acesta nu a apărut încă. Până atunci, aplicația socotește o sărbătoare ca zi lucrătoare obișnuită.";
  @override
  String regelTarief(String naam) =>
      "Tarif $naam";
  @override
  String regelNagekeken(String datum) =>
      "Verificat pe $datum";
  @override
  String get regelStatusGeldt =>
      'Se aplică acum';
  @override
  String get regelStatusBesloten =>
      'Decis, nu se aplică încă';
  @override
  String regelVanaf(String datum) =>
      "Se aplică de la $datum";
  @override
  String get regelKloptNiet =>
      "Nu e corect?";
  @override
  String regelFeedback(String id) =>
      "Regula $id nu e corectă.\nCe e diferit?\nȘtii sursa oficială? Pune linkul aici:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Măsurat de contorul tău, în orele propuse: $kwh din soarele tău.";
  @override
  String get gemetenAlleenOpen =>
      "Măsurat doar cât timp Azi era deschis. Estimarea de mai sus numără toate orele.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "De o săptămână e puțin soare. Când vine o zi însorită, o vezi aici.";
  @override
  String stekkerMinderDan(int watts) =>
      "Aici kitul tău trebuie să livreze în total mai puțin de $watts\u00A0W.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Telefonul tău nu a putut citi acum cheia contorului. Încearcă din nou peste puțin timp: conexiunea rămâne.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Aici panourile nu au voie să fie conectate cu ștecăr la priză. Doar un electrician autorizat le poate conecta fix.";
  @override
  String get stekkerRegelsOnbekend =>
      "Nu cunoaștem regulile pentru panourile de balcon din țara ta. Câți wați sunt permiși și dacă ai voie să le conectezi fără electrician diferă de la o țară la alta. Verifică regulile locale înainte să le conectezi.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Shelly-ul tău are parolă? Atunci aplicația nu îl poate citi deocamdată. Lasă parola pornită.";
  @override
  String get koppelStapHuawei =>
      "Roagă-ți instalatorul să activeze Modbus TCP în dongle-ul sau invertorul Huawei. Aplicația doar citește.";
  @override
  String get koppelStapSungrow =>
      "Roagă-ți instalatorul să pornească Modbus TCP în Sungrow WiNet-S sau folosește portul LAN al invertorului. Scrie aici adresa IP.";
  @override
  String get koppelStapOpenDtu =>
      "Lasă activată citirea fără parolă în setările de securitate ale OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "Activează modul local în aplicația AP EasyPower. Aplicația citește prin portul 8050.";
  @override
  String get koppelStapMarstek =>
      "Activează Open API în aplicația Marstek. Dacă nu merge, întreabă suportul Marstek. Scrie aici adresa IP a bateriei.";
  @override
  String get koppelStapHomey =>
      "Activează API-ul local în setările Energy Dongle din aplicația Homey. Acolo apare și adresa IP. Aplicația citește doar un contor fără criptare, ca în Țările de Jos și Belgia.";
  @override
  String get koppelStapSparky =>
      "API-ul local este activ de la firmware-ul 95 (Flint: 105). Poți verifica în aplicația Chargee: Profile → My House → Local API. Aplicația citește doar un contor fără criptare, ca în Țările de Jos și Belgia.";
  @override
  String get koppelStapSmartGateways =>
      "Conectează gateway-ul la wifi-ul tău așa cum spune manualul Smart Gateways. Scrie aici adresa IP a gateway-ului; o găsești în router. Aplicația citește portul 82.";
  @override
  String get koppelStapEcoTracker =>
      "Scrie aici adresa IP a EcoTracker-ului tău; o găsești în router. Nu se conectează? Verifică în aplicația everHome dacă Lokaler HTTP-Server este pornit.";
  @override
  String get aqKoppelStapAdres =>
      "Scrie aici adresa IP a acestui aparat; o găsești în routerul tău. Aplicația doar citește.";
  @override
  String get aqKoppelStapGoEController =>
      "În aplicația go-e, pornește API-ul HTTP v2 local al Controllerului tău. Scrie aici adresa IP a Controllerului. Aplicația citește doar rețeaua și panourile.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Scrie adresa IP a stației tale SmartEVSE. Aplicația citește contorul numit EV METER în meniu; dacă este pe Disabled, nu există putere de citit.";
  @override
  String aqKoppelMenu(String pad) =>
      "În meniul producătorului: $pad. În altă limbă numele poate fi diferit.";
  @override
  String get koppelStapEvcc =>
      "Scrie aici adresa IP a dispozitivului pe care rulează evcc; o găsești în router. Aplicația citește din evcc bateria ta de acasă, panourile tale și ce încarcă acum stația ta, portul 7070. Nu controlează nimic. Dacă evcc are un contor de rețea, aplicația citește și ce măsoară acesta.";
  @override
  String get koppelStapIammeter =>
      "Conectează IAMMETER-ul la wifi-ul tău. Scrie aici adresa lui IP; o găsești în router. Aplicația citește doar puterea, fără cloudul IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "În IoTaWatt, numește seria racordului tău Grid și pe cea a panourilor Solar. Activează „Allow negative values” la Grid, ca aplicația să vadă când injectezi în rețea. Are IoTaWatt-ul tău o parolă? Atunci aplicația nu îl poate citi deocamdată. Păstrează parola.";
  @override
  String get koppelStapEchonet =>
      "Scrie aici adresa IP a controlerului tău HEMS, a bateriei tale de acasă sau a invertorului; o găsești în router. Aplicația întreabă prin ECHONET Lite ce fac acum panourile tale, bateria ta de acasă și contorul tău. Nu controlează nimic.";
  @override
  String get koppelStapAmsReader =>
      "Dă-i cititorului AMS reader o adresă fixă în router și scrie aici acea adresă IP. Aplicația citește puterea direct din cititor, fără cloud. Parola de pe cititor poate rămâne activă.";
  @override
  String get koppelShellyKanalen =>
      "Adună toate canalele";
  @override
  String get koppelShellyKanalenHulp =>
      "Shelly-ul tău are mai multe canale. Măsoară împreună toată casa? Activează opțiunea. Un canal măsoară doar panourile sau un singur aparat? Las-o dezactivată.";
  @override
  String get koppelTekenOm =>
      "Inversează plus și minus";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Achiziția e legată de contul tău Apple. Un membru al familiei care are propriul cont o cumpără separat.";
  @override
  String get koopAccountGoogle =>
      "Achiziția e legată de contul tău Google. Un membru al familiei care are propriul cont o cumpără separat.";
  @override
  String get geldTerugIos =>
      "Nu îți place aplicația? Poți cere banii înapoi de la Apple: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Perioada de probă nu a început · deschide SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Conectează contorul sau invertorul (beta)';
  @override
  String get koppelProefUitleg =>
      'Nou: aplicația doar citește, în propria ta rețea Wi-Fi. Un raport de test ne ajută.';
  @override
  String get koppelStuurVerslag =>
      'Trimite raportul de test';
  @override
  String get koppelVerslagVraag =>
      'Merge. Vrei să ne ajuți? Trimite scurtul raport de test. Nu conține nicio adresă și niciun număr de serie.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (estimat)';
  @override
  String get heleDagUren => 'toată ziua';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Curentul tău e mai ieftin la ore fixe. Fără aplicație, un aparat merge adesea tocmai în acele ore ieftine. De aceea aici nu apare o sumă. Introdu în $instellingen → $stroomEnPrijs prețurile pe kWh ale orelor tale; apoi aplicația calculează suma.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Panouri sub zăpadă";
  @override
  String get sneeuwUitleg =>
      "Azi aplicația nu contează pe soare. Aplicația lasă deoparte ziua aceasta când învață cât produc panourile tale.";
  @override
  String get sneeuwGezet =>
      "Panouri sub zăpadă: azi aplicația nu contează pe soare.";
  @override
  String get buurDelen => "Spune-i unui vecin cu panouri";
  @override
  String get buurTekst =>
      "SunMoment îți spune când să pornești mașina de spălat rufe și vase pe curentul tău solar.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Acum ai un surplus de $kw\u00A0kW.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Săptămâna trecută: ${_plural(n, one: 'o dată', few: 'de $n ori', other: 'de $n de ori')} pe soarele tău.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Contor";
  @override
  String get koppelGroepOmvormer =>
      "Invertor";
  @override
  String get koppelGroepBatterij =>
      "Baterie";
  @override
  String get koppelBatterijViaOmvormer =>
      "Bateria ta e legată de invertor (de exemplu BYD)? Atunci conectează invertorul. Arată și bateria.";
  @override
  String get koppelIpNakijken =>
      "Verifică și dacă adresa IP e corectă. O găsești în router sau în aplicația dispozitivului.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Nu răspunde, deși celălalt dispozitiv al tău răspunde. Este pornit sau routerul i-a dat altă adresă IP?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Atenție: după ceasul propriu al dispozitivului, această măsurare este de la ora $tijd. Mai primește dispozitivul date și merge bine ceasul lui?";
  @override
  String get koppelPoortDicht =>
      "Dispozitivul e acolo, dar nu lasă aplicația să intre. Probabil conexiunea e încă oprită.";
  @override
  String get koppelNacht =>
      "Acum e întuneric. Unele invertoare dorm atunci și nu răspund. Încearcă din nou în timpul zilei.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Pentru un contor P1 cu noul API (v2). Atinge Testează. Apoi apasă butonul contorului P1 când îți cere aplicația.";
  @override
  String get koppelDrukKnop =>
      "Apasă acum scurt butonul contorului tău P1. Aplicația așteaptă.";
  @override
  String get koppelKnopTeLaat =>
      "Butonul nu a fost apăsat. Atinge din nou Testează.";
  @override
  String get koppelCertFout =>
      "Acest dispozitiv nu poate dovedi că e un contor HomeWizard adevărat. De aceea aplicația nu se conectează la el.";
  @override
  String get koppelSleutelWeg =>
      "Aplicația nu mai are voie să citească contorul. Atinge Testează și apasă din nou butonul.";
  @override
  String get koppelStapKostal =>
      "Roagă-ți instalatorul să pornească Modbus/SunSpec (TCP) în invertorul tău KOSTAL. Scrie aici adresa IP.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Mai multe despre cumpărare";
  @override
  String get liveMinderZon =>
      "Acum panourile tale produc mai puțin decât era de așteptat.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Invertorul tău semnalează o defecțiune. Uită-te în aplicația lui sau sună-ți instalatorul.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Ce ar face o baterie de acasă?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Cu o baterie de $size\u00A0kWh: aproximativ ${oneOrRange(low, high)}\u00A0kWh pe zi din baterie pentru casa ta, în următoarele $n zile.";
  @override
  String get batterijCheckGeen =>
      "În următoarele zile rămâne prea puțin soare pentru a încărca o baterie.";
  @override
  String get batterijCheckUitleg =>
      "O estimare din prognoza meteo și consumul cu care calculează aplicația (90% utilizabil, 89% randament). Nu e un sfat de cumpărare și nu spune nimic despre amortizare.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Din kilometri";
  @override
  String get autoKmVeld =>
      "Kilometri între două încărcări";
  @override
  String get autoVerbruikVeld =>
      "Consumul mașinii tale (kWh la 100\u00A0km, apare pe ecranul mașinii)";
  @override
  String get autoTweeAutos =>
      "Două mașini la o singură stație de încărcare? Adună cât încarcă împreună.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Așa arată o zi (exemplu)";
  @override
  String get voorbeeldLabel =>
      "Exemplu, nu casa ta";
  @override
  String voorbeeldDag(String from, String to) =>
      "O zi însorită. Cel mai bun moment pentru aparatele tale e între $from și $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: pornește-o la $at";
  @override
  String get voorbeeldUitleg =>
      "Așa arată Azi. După configurare, aplicația calculează cu locul, panourile și aparatele tale. Sumele apar doar cu datele tale.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Priză inteligentă (Shelly)";
  @override
  String get stekkerUitleg =>
      "Pornește un aparat cu o priză Shelly în propriul wifi. Doar când apeși butonul, niciodată singură. Nu pentru uscător. Lasă un aparat să meargă doar când e sigur. Funcționează doar cu un aparat care, după o pană de curent, continuă singur programul deja ales. Încearcă mai întâi.";
  @override
  String stekkerAdres(String name) =>
      "Adresa prizei pentru $name";
  @override
  String get stekkerKnop =>
      "Pornește din priză";
  @override
  String get stekkerFout =>
      "Priza nu a răspuns. Pornește aparatul tu.";
  @override
  String get stekkerWachtwoord =>
      "Parola prizei (doar dacă ai setat una)";
  @override
  String get stekkerFoutWachtwoord =>
      "Priza cere o parolă sau parola este greșită. Pornește aparatul tu.";
  @override
  String get stekkerFoutGeweigerd =>
      "Priza refuză să pornească: s-a protejat singură (putere prea mare, supraîncălzire sau o eroare de tensiune). Aparatul nu este pornit.";
  @override
  String stekkerTimer(int minutes) =>
      "Priza este pornită, dar un temporizator al prizei o va opri singur în $minutes min. Dacă programul tău durează mai mult, dezactivează acel temporizator în aplicația Shelly.";
  @override
  String get stekkerFoutHttps =>
      "Această priză comunică doar securizat (HTTPS, ca prizele Shelly noi). Aplicația nu poate face asta încă pe iPhone și iPad. Pornește aparatul tu.";
  @override
  String get stekkerFoutAnder =>
      "La această adresă răspunde alt dispozitiv decât înainte. Nu s-a pornit nimic. Dacă este priza ta nouă, introdu din nou adresa.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Alt invertor SunSpec";
  @override
  String get koppelStapSma =>
      "Roagă-ți instalatorul să pornească Modbus în invertorul tău SMA. După aceea, aplicația citește fără parolă. Scrie aici adresa IP.";
  @override
  String get koppelStapSolarEdge =>
      "Roagă-ți instalatorul să pornească Modbus TCP în invertorul tău SolarEdge; merge doar prin cablu de rețea. Se poate conecta doar un singur dispozitiv odată. Aplicația încearcă singură porturile 1502 și 502.";
  @override
  String get koppelStapSunSpec =>
      "Cere-i instalatorului să pornească Modbus TCP (SunSpec). Spune-i că aplicația doar citește.";
  @override
  String get koppelStapVictron =>
      "Pe ecranul Victron GX: Settings → Integrations → Modbus TCP Server → pornit. Alege doar citire dacă poți alege asta.";
  @override
  String get koppelStapZendure =>
      "În aplicația Zendure, adaugă HEMS și apoi închide-l. Așa pornește API-ul local.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Gata: bateria e acum încărcată la ${percent(pct)}.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Bateria va fi plină pe la $tijd; pornește aparatele după aceea.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Conectează contorul sau invertorul";
  @override
  String get koppelIntro =>
      "Ai un contor inteligent sau un invertor în wifi? Atunci aplicația arată ce produci cu adevărat acum. Doar citire, doar acasă.";
  @override
  String get koppelZoeken =>
      "Caut contoare care se anunță în wifi…";
  @override
  String get koppelZoekOpnieuw =>
      "Caută din nou";
  @override
  String get koppelNietsGevonden =>
      "Niciun contor nu s-a anunțat în wifi. Majoritatea mărcilor nu fac asta: alege marca mai jos.";
  @override
  String get koppelKiesMerk =>
      "Sau alege marca";
  @override
  String get koppelIpAdres =>
      "Adresa IP";
  @override
  String get koppelIpHulp =>
      "O găsești în aplicația routerului sau pe ecranul mic al aparatului. Arată ca 192.168.1.23.";
  @override
  String get koppelTest =>
      "Testează";
  @override
  String get koppelBewaar =>
      "Salvează";
  @override
  String get koppelOntkoppel =>
      "Deconectează";
  @override
  String koppelLaatstGezien(String tijd) =>
      "văzut ultima dată la $tijd";
  @override
  String get koppelNogNietGezien =>
      "încă nevăzut";
  @override
  String koppelGeluktTerug(String kw) =>
      "Gata: contorul spune că acum dai $kw\u00A0kW în rețea.";
  @override
  String get koppelStapHomeAssistant =>
      "În Home Assistant, creează un token de acces de lungă durată la profilul tău → Securitate și lipește-l mai jos. Scrie adresa IP a Home Assistant (portul 8123). Aplicația citește rețeaua, panourile și bateria așa cum le cunoaște tabloul tău Energie. Cel mai bine creează pentru asta un utilizator separat, fără drepturi de administrator.";
  @override
  String get koppelStapYouless =>
      "Scrie adresa IP a YouLess-ului tău; o găsești în router. Aplicația citește puterea direct din YouLess, fără cloud. Are parolă? Atunci aplicația nu îl poate citi, pentru că nu se autentifică. Lasă parola activată.";
  @override
  String get koppelStapEsphome =>
      "Scrie adresa IP a SlimmeLezer-ului tău sau a altui cititor P1 cu ESPHome. Serverul web ESPHome trebuie să fie pornit; la SlimmeLezer e pornit din fabrică. Aplicația citește doar puterea.";
  @override
  String get koppelStapPowerfox =>
      "Scrie adresa IP a poweropti-ului tău și, mai jos, ID-ul dispozitivului de pe etichetă. Conexiunea locală funcționează doar cu serviciul plătit powerfox PRO și firmware v2.02.07 sau mai nou.";
  @override
  String get koppelStapWattwaechter =>
      "Scrie adresa IP a WattWächter-ului tău. Ai pornit securitatea API? Atunci lipește mai jos tokenul de citire din Einstellungen → API-Sicherheit. Dacă nu arată putere, deblochează mai întâi PIN-ul contorului.";
  @override
  String get koppelStapSmaMeter =>
      "Scrie adresa IP a SMA Energy Meter sau Sunny Home Manager. Contorul își trimite singur măsurătorile în rețeaua ta; routerul trebuie să lase să treacă multicast.";
  @override
  String get koppelStapFritz =>
      "Scrie adresa IP a FRITZ!Box-ului tău (de obicei 192.168.178.1) și un utilizator FRITZ!Box cu dreptul Smart Home; cel mai bine creează unul separat pentru asta. Aplicația citește doar ce măsoară FRITZ!Smart Energy 250.";
  @override
  String get koppelStapTasmota =>
      "Scrie adresa IP a dispozitivului Tasmota. Pentru o priză inteligentă, lasă Valoare gol. Pentru un cititor IR pe contor, scrie numele din scriptul tău, de exemplu SML.Power_curr. Dacă are parolă web, completeaz-o.";
  @override
  String get koppelStapGoodwe =>
      "Pornește Modbus TCP în aplicația SEMS+; invertorul trebuie să fie conectat la internet. Dacă nu merge, roagă-ți instalatorul. Scrie aici adresa IP a invertorului. Aplicația doar citește.";
  @override
  String get koppelStapAnker =>
      "În aplicația Anker, pornește Modbus TCP la setările pentru terți (Three-Party Control). Scrie aici adresa IP a Solarbank sau a Smart Meter. Funcționează cu Solarbank Max, XE și 4 E5000 Pro, nu cu Solarbank 1, 2 sau 3.";
  @override
  String get koppelStapPeblar =>
      "Pe pagina web a Peblar, creează la setările avansate un token pentru API-ul local și lipește-l mai jos. Scrie aici adresa IP a stației de încărcare. Firmware 1.6 sau mai nou.";
  @override
  String get koppelStapGoE =>
      "În aplicația go-e, pornește API-ul HTTP local v2. Scrie aici adresa IP a stației tale. Aplicația citește doar dacă mașina se încarcă și cât de repede.";
  @override
  String get koppelStapNrgkick =>
      "În aplicația NRGkick, pornește API-ul local. Scrie aici adresa IP. Dacă ai setat un nume de utilizator și o parolă pentru API, completează-le.";
  @override
  String get koppelStapKebaP30 =>
      "Roagă-ți instalatorul să pornească interfața UDP cu comutatorul DIP DSW1.3 din stația de încărcare. Scrie aici adresa IP. Nu folosi Modbus în același timp.";
  @override
  String get koppelStapKebaP40 =>
      "În aplicația KEBA eMobility, pornește Modbus TCP. Scrie aici adresa IP a stației tale. Nu folosi interfața UDP în același timp.";
  @override
  String get koppelStapCfos =>
      "Scrie adresa IP a cFos Power Brain. Dacă pagina web are parolă, completează utilizatorul și parola.";
  @override
  String get koppelStapWarp =>
      "Scrie adresa IP a stației tale WARP. Aplicația citește contorul încorporat; un WARP fără contor nu dă putere.";
  @override
  String get koppelStapSessy =>
      "Scrie adresa IP a Sessy și numele de utilizator și parola tipărite pe dongle. Aplicația citește încărcarea și puterea bateriei.";
  @override
  String get koppelStapSessyP1 =>
      "Scrie adresa IP a dongle-ului Sessy P1 și numele de utilizator și parola tipărite pe dongle. Aplicația citește ce iei din rețea și ce dai în rețea.";
  @override
  String get koppelStapFenecon =>
      "Scrie adresa IP a FEMS. Interfața de citire vine cu FEMS. Ai schimbat parola de oaspete? Atunci completează-o pe cea nouă mai jos.";
  @override
  String get koppelStapIndevolt =>
      "În aplicația Indevolt, pornește interfața locală (HTTP). Scrie aici adresa IP a bateriei.";
  @override
  String get koppelStapEcoflow =>
      "Pornește Modbus TCP pentru EcoFlow STREAM, așa cum descrie EcoFlow. Scrie aici adresa IP a unității principale a sistemului tău. Aplicația doar citește.";
  @override
  String get koppelStapBluetti =>
      "Pornește Modbus TCP pe pagina web a BLUETTI. Scrie aici adresa IP. Aplicația doar citește.";
  @override
  String get koppelStapBluettiMeter =>
      "Pornește Modbus TCP pe pagina web a BLUETTI S Meter. Scrie aici adresa IP. Aplicația doar citește.";
  @override
  String get koppelStapHomevolt =>
      "Roagă suportul Tibber să pornească interfața locală a Homevolt-ului tău. Apoi scrie aici adresa IP și parola paginii web a Homevolt-ului.";
  @override
  String get koppelWaaromInstallateur =>
      "De ce prin instalator?";
  @override
  String get koppelWaaromZo =>
      "De ce e nevoie de asta?";
  @override
  String get koppelWaaromSma =>
      "La SMA, Modbus e oprit din fabrică. Se poate porni doar cu un cont de instalator, în același meniu cu setările de rețea, pe care SMA le protejează în plus cu codul Grid Guard. De aceea o face instalatorul tău. După aceea, aplicația citește fără parolă.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec se află în setările avansate ale KOSTAL-ului tău. Ele nu sunt deschise proprietarului: autentificarea ca instalator cere codul de service al instalatorului. După aceea, aplicația citește fără parolă.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP e oprit din fabrică. Se pornește în SolarEdge Go, aplicația pentru instalatori, în meniul de punere în funcțiune a invertorului. De aceea îl rogi pe instalatorul tău.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Bine de știut: un invertor SolarEdge acceptă o singură conexiune Modbus odată, și doar prin cablu de rețea. Dacă o baterie de acasă, un manager de energie, evcc sau altă aplicație o folosește deja, se poate conecta doar unul dintre cei doi: aplicația sau acel sistem. Aplicația va spune atunci că nu ajunge la invertor. În acest caz, conectează mai bine acel sistem (aplicația citește și evcc și Home Assistant) sau un contor separat, de exemplu P1 sau Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Portul 502 pentru Modbus TCP e oprit din fabrică pe WiNet-S, iar Sungrow recomandă să pornești doar ce e nevoie. Sungrow nu spune dacă proprietarul are voie să facă asta singur; instalatorul tău poate.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP se pornește în aplicația SEMS+. GoodWe nu spune dacă merge cu un cont obișnuit de proprietar. Dacă nu reușești, poate instalatorul tău. Aplicația doar citește.";
  @override
  String get koppelWaaromKebaP30 =>
      "Comutatorul DIP e în interiorul stației de încărcare. Ca să ajungi la el trebuie deschisă carcasa, iar în spatele ei e tensiunea rețelei. E o treabă pentru un electrician: nu deschide tu stația de încărcare.";
  @override
  String get koppelWaaromHomevolt =>
      "Interfața locală a Homevolt e oprită din fabrică. Doar suportul Tibber o poate porni; mai întâi verifică dacă se poate pentru bateria ta. După aceea îți alegi tu o parolă pentru pagina web a Homevolt-ului tău.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox deschide interfața locală a poweropti doar cu serviciul plătit PRO. Fără PRO, aplicația nu poate citi poweropti-ul tău, nici cu ID-ul corect al dispozitivului.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Aplicația doar citește. Cu un token de la un utilizator separat, fără drepturi de administrator, aplicația nu primește mai mult acces decât îi trebuie. Dacă vrei să oprești, șterge acel token sau acel utilizator în Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Îi spune aplicației cât dai acum în rețea sau cât iei din ea.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Îi spune aplicației cât produc acum panourile tale.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Îi spune aplicației cât de plină e bateria ta.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Îi spune aplicației dacă mașina ta se încarcă acum.";
  @override
  String get koppelZoekMerk =>
      "Caută marca ta";
  @override
  String get koppelZoekGeen =>
      "Nu s-a găsit nicio marcă.";
  @override
  String get koppelZoekViaHub =>
      "Marca ta nu e pe listă? Dacă folosești evcc sau Home Assistant, conectează mai bine acela: citesc multe alte mărci.";
  @override
  String get koppelGHomeWizardVraag =>
      "Ai un contor HomeWizard sau un Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Aplicația nu poate citi direct dispozitivele HomeWizard. Citești deja HomeWizard-ul în propriul Home Assistant sau evcc? Atunci conectează-l pe acela: aplicația îți citește contorul acolo.";
  @override
  String get koppelGHomeWizardAndere =>
      "Sau conectează alt cititor P1 pe care aplicația îl cunoaște:";
  @override
  String get koppelKlaarToken =>
      "Pregătește: adresa IP și un token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Pregătește: adresa IP și parola.";
  @override
  String get koppelKlaarLogin =>
      "Pregătește: adresa IP, numele de utilizator și parola.";
  @override
  String get koppelKlaarApparaatId =>
      "Pregătește: adresa IP și ID-ul dispozitivului de pe etichetă.";
  @override
  String get koppelVraagModbusAan =>
      "Întreabă-ți instalatorul dacă Modbus TCP e pornit.";
  @override
  String get koppelSolarEdgeBezet =>
      "Folosește deja alt sistem conexiunea Modbus? SolarEdge-ul tău acceptă doar una odată, și doar prin cablu de rețea.";
  @override
  String get koppelStapKostalKsem =>
      "În pagina web a KOSTAL Smart Energy Meter, pornește „TCP Slave” la Modbus și salvează setările. Dacă nu reușești, întreabă-ți instalatorul. Scrie aici adresa IP a KSEM-ului tău. Aplicația doar citește. Lasă criptarea (TLS) pentru Modbus oprită; aplicația citește pe portul 502.";
  @override
  String get koppelStapNeurio =>
      "Scrie adresa IP a senzorului tău Neurio sau Generac PWRview; o găsești în router. Aplicația citește senzorul în propria ta rețea, fără cont.";
  @override
  String get koppelStapSolakon =>
      "Solakon ONE trebuie să fie în rețeaua ta, cu Modbus TCP pornit. Scrie aici adresa lui IP; o găsești în router. Aplicația vede rețeaua electrică doar dacă e conectat un contor Solakon. Aplicația doar citește.";
  @override
  String get koppelStapSunEnergyXt =>
      "În aplicația SunEnergyXT, pornește modul local al bateriei tale. Scrie aici adresa IP a bateriei; o găsești în aplicația SunEnergyXT. Aplicația doar ascultă și nu trimite nimic bateriei. Un test poate dura până la 11 secunde. Cât timp modul local este pornit, aplicația SunEnergyXT nu poate controla bateria, iar schimbările de strategie prin cloud sunt blocate. Oprește din nou modul local ca să anulezi asta.";
  @override
  String get koppelLoginFout =>
      "Dispozitivul nu acceptă parola sau tokenul. Verifică-l, scrie-l din nou și atinge Testează.";
  @override
  String get koppelFritzGeblokkeerd =>
      "FRITZ!Box-ul tău blochează autentificarea o vreme după o parolă greșită. Așteaptă câteva minute, verifică parola și atinge Testează.";
  @override
  String get koppelFritzStrooilicht =>
      "FRITZ!Smart Energy 250 vede lumină parazită. Verifică dacă stă drept și ferm pe portul optic al contorului.";
  @override
  String get koppelFritzGeenWaarden =>
      "FRITZ!Smart Energy 250 nu primește acum valori de la contorul tău. Este pe portul optic al contorului? Încearcă din nou peste un minut.";
  @override
  String get koppelSolakonMeter =>
      "Contor Solakon sau clește de curent conectat";
  @override
  String get koppelStekkerVraag =>
      "Ce este în spatele acestei prize? Aplicația folosește o priză doar pentru panouri de balcon, niciodată ca racordul tău la rețea.";
  @override
  String get koppelStekkerBalkon =>
      "Panouri de balcon";
  @override
  String get koppelStekkerAnders =>
      "Altceva";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Bine de știut: cât timp modul local e pornit, nu mai poți controla bateria din aplicația SunEnergyXT. Dacă oprești din nou modul local, poți iar, dar atunci această aplicație nu mai poate citi bateria.";
  @override
  String get koppelStapMennekes =>
      "Roagă-ți instalatorul să pornească în stația ta serverul Modbus TCP pentru sisteme de management al energiei. Scrie aici adresa IP a stației tale. Funcționează cu AMTRON 4You 500 și 4Business 700. Aplicația doar citește.";
  @override
  String get koppelWaaromMennekes =>
      "Conform ghidului rapid MENNEKES, doar un electrician calificat are voie să pornească serverul Modbus TCP din stația de încărcare. De aceea îi ceri instalatorului tău.";
  @override
  String get koppelStapSolarAssistant =>
      "API-ul local SolarAssistant are nevoie de o parolă locală: setează una la „Configuration → Configure local access”. Scrie aici adresa IP a SolarAssistant-ului tău și lipește mai jos un token de la SolarAssistant-ul tău. Aplicația doar citește.";
  @override
  String get koppelStapSunStrong =>
      "Scrie aici adresa IP a PVS5 sau PVS6; o găsești în router. Scrie mai jos numărul de serie al PVS-ului tău; e în aplicația SunStrong Connect sau pe etichetă. E nevoie de firmware 2025.06 sau mai nou pe un PVS6, 2025.11 sau mai nou pe un PVS5. Aplicația doar citește.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong face parola API-ului local al PVS-ului tău din numărul de serie. Aplicația o calculează singură din numărul de serie și nu o arată niciodată. Doar acea parolă rămâne pe acest telefon, în spațiul de stocare securizat; numărul de serie nu.";
  @override
  String get koppelStapBosch =>
      "Funcționează cu K 40 RF (MX400) de la Bosch, Buderus și IVT, firmware 15.00.01 sau mai nou. Scrie aici adresa IP a gateway-ului; o găsești în router. Scrie mai jos Login și Pass de pe eticheta gateway-ului. Apasă în același timp, 1 secundă, butoanele WLAN și Wireless ale gateway-ului (luminile clipesc albastru) și atinge Testează în cel mult 5 minute. Aplicația doar citește.";
  @override
  String get koppelWaaromBosch =>
      "Bosch cere o singură dată Login și Pass de pe etichetă și o apăsare pe butoane: așa arăți că ai acces la gateway. Aplicația folosește parola de pe etichetă o singură dată ca să primească un token și nu o păstrează. Doar tokenul rămâne pe acest telefon, în spațiul de stocare securizat.";
  @override
  String get koppelKlaarSerienummer =>
      "Pregătește: adresa IP și numărul de serie al PVS-ului tău.";
  @override
  String get koppelKlaarLabel =>
      "Pregătește: adresa IP și Login și Pass de pe eticheta gateway-ului. Vei apăsa și două butoane ale gateway-ului.";
  @override
  String get koppelSerienummer =>
      "Număr de serie";
  @override
  String get koppelLabelLogin =>
      "Login (etichetă)";
  @override
  String get koppelLabelPass =>
      "Pass (etichetă)";
  @override
  String get koppelDrukKnoppen =>
      "Apasă acum în același timp, 1 secundă, butoanele WLAN și Wireless ale gateway-ului tău. Aplicația așteaptă.";
  @override
  String get koppelKnoppenTeLaat =>
      "Butoanele nu au fost apăsate. Atinge din nou Testează.";
  @override
  String get koppelCertAnders =>
      "Acest dispozitiv arată alt certificat decât prima dată. De aceea aplicația nu se conectează la el. Ai înlocuit dispozitivul? Deconectează-l și conectează-l din nou.";
  @override
  String get koppelGroepWarmtepomp =>
      "Pompă de căldură";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Îi spune aplicației cât consumă acum pompa ta de căldură și cât de cald e boilerul.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Gata: pompa ta de căldură consumă acum $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Gata: apa din boilerul tău are acum $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Prin internet, cu propria ta cheie";
  @override
  String get koppelGroepCloudUitleg =>
      "Pentru mărcile pe care aplicația nu le poate citi în wifi-ul tău, sau când asta nu merge. Cheia o creezi tu în contul tău de la marcă.";
  @override
  String get koppelWerktViaInternet =>
      "Merge prin internet: aplicația citește serverul mărcii, nu dispozitivul din wifi-ul tău.";
  @override
  String get koppelStapFoxEss =>
      "Conectează-te la Fox ESS Cloud. În centrul tău personal, la gestionarea API, generează o cheie API. Alege mai jos serverul la care te conectezi și lipește cheia. Aplicația doar citește, cel mult o dată pe minut.";
  @override
  String get koppelStapSenec =>
      "Conectează-te pe developer.senec.com cu contul tău SENEC. Abonează-te acolo la un produs; așa primești o cheie de abonament. Lipește-o mai jos. Aplicația doar citește, cel mult o dată pe minut.";
  @override
  String get koppelStapVictronVrm =>
      "Nu merge legătura cu GX-ul tău în wifi, sau nu ești acasă? Atunci creează un access token în VRM și lipește-l mai jos. Aplicația doar citește, cel mult o dată pe minut.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Datele merg de pe serverul $merk direct pe acest telefon, cu propria ta cheie. Nu există niciun server de-al nostru la mijloc. Cheia rămâne doar pe acest telefon, în spațiul lui de stocare securizat. Vrei să te oprești? Deconectează aici sau șterge cheia din contul tău de la $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Pregătește: o cheie pe care o creezi tu în contul tău de la $merk.";
  @override
  String get koppelCloudSleutel =>
      "Cheia ta";
  @override
  String get koppelKiesInstallatie =>
      "Ai mai multe instalații în VRM. Alege mai jos pe care o citește aplicația; e testată imediat.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Cheia nu (mai) merge. Creează una nouă în contul tău de la $merk, lipește-o aici și atinge Testează.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oud va fi înlocuit de $nieuw. Aplicația citește un aparat din fiecare tip.";
  @override
  String get koppelAdresKloptNiet =>
      "Această adresă nu e corectă. Arată cam așa: 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Cheia ta merge, dar în contul tău de la $merk nu există niciun sistem. Creează cheia în contul de care ține instalația ta.";
  @override
  String get koppelFoxServerNakijken =>
      "Ai ales mai sus serverul pe care te conectezi?";
  @override
  String get koppelViaInternetKort =>
      "prin internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Cheia a fost ștearsă de pe acest telefon. Șterge-o și din contul tău de la $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Deconectezi?";
  @override
  String get koppelOntkoppelUitleg =>
      "Aplicația nu mai citește și șterge cheia sau parola de pe acest telefon. Poți conecta din nou mai târziu.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Aplicația nu mai citește. Poți conecta din nou mai târziu.";
  @override
  String get koppelToonSleutel =>
      "Arată textul";
  @override
  String get koppelVerbergSleutel =>
      "Ascunde textul";
  @override
  String get koppelOpslaanVraag =>
      "Testul a reușit. Vrei să salvezi acest aparat înainte să te întorci?";
  @override
  String koppelGekoppeld(String label) =>
      "Conectat: $label. Aplicația arată acum măsurătorile tale reale.";
  @override
  String get koppelTestBezig =>
      "Se testează…";
  @override
  String get koppelNietOpIphone =>
      "Această marcă nu merge încă pe iPhone. Aplicația nu o citește aici.";
  @override
  String get koppelIntroCloud =>
      "Conectează contorul, invertorul, bateria, stația de încărcare sau pompa de căldură. Atunci aplicația arată ce produci și consumi cu adevărat acum. Aplicația doar citește: majoritatea mărcilor în wifi-ul tău, câteva prin internet cu propria ta cheie.";
  @override
  String get koppelProefUitlegCloud =>
      "Nou: aplicația doar citește, în propria ta rețea Wi-Fi sau prin internet cu propria ta cheie. Un raport de test ne ajută.";
  @override
  String get koppelSerienummerKort =>
      "Scrie numărul de serie complet al PVS-ului tău, ca pe etichetă.";
  @override
  String get koppelGekoppeldKort =>
      "conectat";
  @override
  String koppelGeluktWatt(String w) =>
      "Gata: contorul arată acum $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Mărci găsite: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Serverul mărcii nu răspunde acum. Ai internet? Încearcă din nou peste câteva minute.";
  @override
  String get onlineApparaatCloud =>
      "Dispozitivul tău conectat, prin serverul mărcii";
  @override
  String get onlineStuurtSleutel =>
      "Trimis: propria ta cheie pentru acea marcă. Înapoi: măsurătorile dispozitivului tău.";
  @override
  String get eigenPrijsTitel =>
      "Propriul tău preț al curentului";
  @override
  String get eigenPrijsNiet =>
      "Cu propriul tău cont Tibber";
  @override
  String get eigenPrijsUitleg =>
      "Ai un contract dinamic la Tibber? Atunci conectează-te cu propriul tău cont Tibber. Aplicația planifică apoi cu propriul tău preț pe fiecare sfert de oră, totul inclus. Este o versiune beta, doar în versiunile de test.";
  @override
  String get eigenPrijsWaarom =>
      "De ce?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Prețurile merg de la Tibber direct pe acest telefon. Nu există niciun server de-al nostru la mijloc. Datele tale de conectare rămân criptate pe acest telefon. Vrei să te oprești? Atinge aici Deconectează: aplicația îți șterge atunci datele de conectare și prețurile. Dacă pornești copia de rezervă criptată a cheilor de conectare, datele tale de conectare ajung în copie, criptate cu fraza ta de acces. Permisiunea o retragi complet din contul tău Tibber.";
  @override
  String get eigenPrijsInloggen =>
      "Conectează-te la Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "După conectare ajungi pe o pagină SunMoment. Copiază adresa acelei pagini și lipește-o aici.";
  @override
  String get eigenPrijsPlakVeld =>
      "Adresa după conectare";
  @override
  String get eigenPrijsKoppel =>
      "Conectează";
  @override
  String get eigenPrijsGekoppeld =>
      "Conectat. Aplicația planifică cu propriul tău preț.";
  @override
  String get eigenPrijsBron =>
      "Sursa: Tibber (propriul tău contract)";
  @override
  String get eigenPrijsOntkoppel =>
      "Deconectează";
  @override
  String get eigenPrijsOpnieuw =>
      "Conectează-te din nou la Tibber ca să folosești în continuare propriul tău preț.";
  @override
  String get eigenPrijsFout =>
      "Legarea nu a reușit. Conectează-te din nou și lipește adresa nouă.";
  @override
  String get eigenPrijsKiesHuis =>
      "Care locuință?";
  @override
  String get eigenPrijsGeenHuis =>
      "În contul tău Tibber nu există nicio locuință.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Prețul tău e negativ ${isToday ? "azi" : "mâine"} între $van și $tot: atunci primești bani pentru curentul pe care îl folosești. Ce trebuie oricum să meargă, pornește atunci.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Prețul tău e negativ acum, până la $tot: primești bani pentru curentul pe care îl folosești. Ce trebuie oricum să meargă, pornește acum.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Prețurile tale sunt cunoscute până la: $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Prețurile tale de azi sunt cunoscute. Cele de mâine vin de obicei în cursul după-amiezii.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Prețurile tale de azi și de mâine sunt cunoscute.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Încă nu au venit prețuri de la Tibber. Aplicația va încerca din nou mai târziu.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Prețul tău Tibber este în $munt. Aplicația nu știe încă această monedă, așa că planifică fără prețul tău.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Prețul tău Tibber este în $munt, dar aici aplicația calculează în $hier. De aceea planifică fără prețul tău.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Aceasta nu este adresa de după conectare. Copiază adresa paginii SunMoment și lipește-o aici.";
  @override
  String get eigenPrijsGeweigerd =>
      "Nu i-ai dat permisiunea lui Tibber. Nu s-a conectat nimic.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber nu poate fi contactat acum. Încearcă din nou puțin mai târziu cu aceeași adresă.";
  @override
  String get eigenPrijsPlakken =>
      "Lipește";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Deconectezi?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Aplicația îți șterge datele de conectare la Tibber și prețurile de pe acest telefon. După aceea planifică din nou fără prețul tău.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Cu prețurile din $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Sursa: $bron (la tine acasă)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Planifică cu prețurile din $bron";
  @override
  String get thuisPrijsVoor =>
      "Aplicația planifică atunci cu aceste prețuri, nu cu prețurile pe oră pe care le ia singură.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Aplicația citește prețurile tale la curent în propria ta rețea Wi-Fi, direct din $bron. Ele rămân pe acest telefon. Aplicația ia prețul așa cum îl dă $bron. Nu include taxele și adaosul? Atunci nici sumele din aplicație nu le includ.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Aplicația cere prețurile de la $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron nu dă prețuri. Setează mai întâi acolo prețul tău la curent.";
  @override
  String thuisPrijsVast(String bron) =>
      "În $bron prețul este același toată ziua. Pentru preț nu contează deci când pornești ceva.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron cere o parolă. Aplicația nu poate citi atunci prețurile.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron nu poate fi contactat acum. Aplicația poate citi prețurile doar acasă, în propria ta rețea Wi-Fi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Aplicația nu poate citi răspunsul de la $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron dă prețurile în $munt. Aplicația nu poate planifica cu această monedă.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron dă prețurile în $munt, dar aici aplicația calculează în $hier. Verifică dacă moneda din $bron este corectă.";
  @override
  String get thuisPrijsDagNiet =>
      "Prețurile pentru această zi nu sunt încă pe acest telefon.";
  @override
  String get thuisPrijsOpen =>
      "Deschide aplicația acasă, în propria ta rețea Wi-Fi. Atunci le ia.";
  @override
  String get onlineEigenPrijs =>
      "Propriul tău preț al curentului, la Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Trimis: datele tale de conectare la Tibber. Înapoi: propriile tale prețuri.";
  @override
  String get onlineViaInternet =>
      "Un dispozitiv conectat prin internet, cu propria ta cheie, apare în această listă.";
  @override
  String get koppelGroepLaadpaal =>
      "Stație de încărcare";
  @override
  String koppelGeluktLaden(String kw) =>
      "Gata: stația ta încarcă acum cu $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Rămâne doar pe acest telefon, în spațiul lui de stocare securizat.";
  @override
  String get koppelApparaatId =>
      "ID dispozitiv";
  @override
  String get koppelWachtwoord =>
      "Parolă";
  @override
  String get koppelWachtwoordAlsAan =>
      "Parolă (doar dacă este pornită)";
  @override
  String get koppelGebruiker =>
      "Nume de utilizator";
  @override
  String get koppelMeetwaarde =>
      "Valoare";
  @override
  String get koppelMeetwaardeHulp =>
      "Gol pentru o priză inteligentă. Pentru un cititor de contor, de exemplu SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Completează mai întâi cheia sau parola.";
  @override
  String koppelGeluktAf(String kw) =>
      "Gata: contorul spune că acum iei $kw\u00A0kW din rețea.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Gata: invertorul spune că panourile dau acum $kw\u00A0kW.";
  @override
  String get koppelGelukt =>
      "Gata: aparatul răspunde.";
  @override
  String get koppelStapHomeWizard =>
      "Pornește API-ul local al contorului P1 în aplicația HomeWizard.";
  @override
  String get koppelStapFronius =>
      "Ai un Fronius GEN24? Deschide pagina web a invertorului, mergi la Comunicare → Solar API și pornește-l. Dacă nu merge, întreabă instalatorul.";
  @override
  String get koppelApiUit =>
      "API-ul local este încă oprit.";
  @override
  String get koppelNietBereikbaar =>
      "Nu răspunde. Ești acasă, în wifi-ul tău?";
  @override
  String get koppelToestemming =>
      "Are voie aplicația să folosească rețeaua de acasă? Pornește Rețea locală la Configurări → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Aparatul dă un răspuns pe care aplicația nu-l cunoaște. Marca aleasă este cea corectă? Atunci trimite-ne raportul de test de mai jos.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Acest dispozitiv cere o parolă. Aplicația nu se autentifică, așa că deocamdată nu îl poate citi.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Acest dispozitiv cere o parolă sau un token. Completează-l mai jos și atinge din nou Testează.';
  @override
  String get amKoppelBezet =>
      'Dispozitivul răspunde, dar alte aplicații îl citesc chiar acum. Încearcă din nou peste un minut.';
  @override
  String get amKoppelMeterPin =>
      'WattWächter-ul tău nu primește încă de la contor valoarea puterii. Este pe portul optic al contorului? Dacă tot nu dă nimic, deblochează mai întâi PIN-ul contorului.';
  @override
  String get amKoppelEsphomeNamen =>
      'Cititorul tău ESPHome nu are senzori cu numele „Power Consumed” și „Power Produced”. Aplicația citește doar aceste nume, așa cum le are SlimmeLezer.';
  @override
  String get amKoppelLocalNaam =>
      'Nu merge cu numele? Atunci scrie adresa IP; o găsești în routerul tău.';
  @override
  String get amKoppelShellyGeenEm =>
      'Acest Shelly nu are un contor de energie pe care aplicația îl citește. Aplicația citește un Shelly EM, 3EM, Pro 3EM, Pro EM sau EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Dispozitivul răspunde, dar acum nu primește date de la contorul tău. Este conectat bine la portul contorului? Încearcă din nou peste un minut.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant răspunde, dar tabloul tău Energie nu cunoaște încă rețeaua, panourile sau bateria. Configurează-le acolo și atinge din nou Testează.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Aplicația nu găsește această valoare în dispozitivul tău Tasmota. El oferă: $paden. Scrie una dintre ele la Valoare.';
  @override
  String get koppelGeenThuisAdres =>
      "Aceasta nu e o adresă din wifi-ul tău. Aplicația nu trimite nimic acolo.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Electrocasnice prin Home Connect (beta)";
  @override
  String get hcUitleg =>
      "Pentru Bosch, Siemens, Neff, Gaggenau și Constructa. Aplicația vede când termină mașina ta de spălat, uscătorul sau mașina de spălat vase.";
  @override
  String get hcWaarom =>
      "Te conectezi pe pagina Home Connect, în browserul tău. Aplicația nu îți vede niciodată parola. Cheia rămâne pe acest telefon. Doar dacă pornești copia de rezervă criptată a cheilor dispozitivelor, ajunge în copie, criptată cu fraza ta de acces. Aplicația pornește ceva doar când atingi tu.";
  @override
  String get hcKoppel =>
      "Conectează Home Connect";
  @override
  String get hcCodeUitleg =>
      "Conectează-te pe pagina Home Connect. Cere un cod? Atunci scrie acest cod:";
  @override
  String get hcOpenPagina =>
      "Deschide pagina";
  @override
  String get hcKopieerCode =>
      "Copiază codul";
  @override
  String get hcWachten =>
      "Se așteaptă să te conectezi…";
  @override
  String get hcVerlopen =>
      "Codul a expirat. Încearcă din nou.";
  @override
  String get hcGeweigerd =>
      "Nu ai dat permisiunea. Nu s-a conectat nimic.";
  @override
  String get hcGekoppeld =>
      "Conectat la Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect nu arată nicio mașină de spălat, uscător sau mașină de spălat vase.";
  @override
  String get hcKiesMachine =>
      "Ce aparat este acesta?";
  @override
  String get hcNietGekozen =>
      "Încă nu e ales. Atinge ca să alegi.";
  @override
  String get hcOntkoppelVraag =>
      "Cheia Home Connect pleacă de pe acest telefon. Aparatele tale nu observă nimic. Permisiunea pe care ai dat-o rămâne valabilă la Home Connect până când o retragi acolo.";
  @override
  String hcKlaarOm(String tijd) =>
      "Gata la $tijd (după aparatul tău)";
  @override
  String hcStartOm(String tijd) =>
      "Pornește la $tijd (după aparatul tău)";
  @override
  String hcNaAdvies(String duur) =>
      "Asta e cu $duur mai târziu decât în sfat.";
  @override
  String hcVoorAdvies(String duur) =>
      "Asta e cu $duur mai devreme decât în sfat.";
  @override
  String get hcZoalsAdvies =>
      "Exact ca în sfat.";
  @override
  String get hcGeenEindtijd =>
      "Aparatul tău nu are încă oră de terminare.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Setează ora de terminare la $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Setează ora de pornire la $tijd";
  @override
  String get hcBevestigTitel =>
      "Setezi aparatul?";
  @override
  String hcBevestigEind(String tijd) =>
      "Aparatul tău pornește mai târziu programul ales și e gata la $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Mașina ta de spălat vase pornește programul ales la $tijd.";
  @override
  String get hcInstellen =>
      "Setează";
  @override
  String get hcNietVerbonden =>
      "Aparatul tău nu este conectat acum la Home Connect.";
  @override
  String get hcBedieningUit =>
      "Pornește pe aparat controlul de la distanță.";
  @override
  String get hcStartUit =>
      "Pornește pe aparat pornirea de la distanță. Rămâne activă cam 24\u00A0de ore.";
  @override
  String get hcLokaalBezig =>
      "Cineva folosește acum butoanele aparatului. Încearcă din nou puțin mai târziu.";
  @override
  String get hcNietKlaar =>
      "Aparatul tău nu e gata de pornire. Pornește-l și închide ușa.";
  @override
  String get hcGeenProgramma =>
      "Alege mai întâi un program pe aparat.";
  @override
  String get hcGelukt =>
      "Gata. Aparatul tău este setat.";
  @override
  String hcFout(String tekst) =>
      "Home Connect raportează: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect nu poate fi accesat acum. Încearcă din nou mai târziu.";
  @override
  String get hcOpnieuwKoppelen =>
      "Conexiunea nu mai funcționează. Conectează din nou Home Connect.";
  @override
  String get hcVernieuw =>
      "Citește din nou";
  @override
  String get hcStaatWacht =>
      "Aparatul tău așteaptă acum ora de pornire.";
  @override
  String get hcStaatDraait =>
      "Aparatul tău funcționează acum.";
  @override
  String get hcGeenStarttijd =>
      "Aparatul tău nu arată încă o oră de pornire. Verifică pe aparat dacă ora este setată.";
  @override
  String get hcNietInAccount =>
      "Acest aparat nu mai este în contul tău Home Connect.";
  @override
  String hcVoegEerstToe(String machines) =>
      "În Home Connect: $machines. Adaugă-le mai întâi la aparatele tale din aplicație.";
  @override
  String get hcOpslagSlot =>
      "Spațiul de stocare securizat al telefonului nu poate fi citit acum. Deblochează telefonul și încearcă din nou.";
  @override
  String get hcOntkoppelTitel =>
      "Deconectezi?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: mașina ta de spălat, uscătorul sau mașina de spălat vase (doar versiunea de test)";
  @override
  String get onlineStuurtHomeConnect =>
      "Trimis: cheia ta Home Connect și ora, când o setezi.";
  @override
  String liveOver(String kw) =>
      "Acum ai $kw\u00A0kW în plus: un moment bun să pornești ceva.";
  @override
  String liveVanNet(String kw) =>
      "Acum iei $kw\u00A0kW din rețea.";
  @override
  String livePanelen(String kw) =>
      "Panourile dau acum $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Mașina ta se încarcă acum cu $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Mașinile tale se încarcă acum împreună cu $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "Această încărcare vine acum din rețea, într-o oră scumpă.";
  @override
  String get liveWachtAlsHetKan =>
      "Acum panourile tale produc mult mai puțin decât era de așteptat. Așteaptă, dacă poți.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Măsurat acum: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Bateria ta e încărcată la ${percent(pct)}.";
  @override
  String get liveBatterijVol =>
      "Baterie plină: ce pornești acum vine de la soare.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Grafice";
  @override
  String get grafiekStroom =>
      "Curent";
  @override
  String get grafiekGisteren =>
      "Ieri";
  @override
  String get grafiekZon =>
      "Soare, măsurat";
  @override
  String get grafiekZonVerwacht =>
      "Soare, așteptat";
  @override
  String get grafiekVanNet =>
      "Din rețea";
  @override
  String get grafiekNaarNet =>
      "În rețea";
  @override
  String get grafiekHuis =>
      "Casă";
  @override
  String get grafiekHuisUitleg =>
      "Consumul casei e calculat: rețea plus soare plus baterie.";
  @override
  String get grafiekBesteUren =>
      "Cele mai bune ore";
  @override
  String get grafiekPrijzen =>
      "Prețurile curentului";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Mai sus înseamnă mai scump. Vezi sumele când îți completezi propriul preț pe kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Sub linie, prețul e sub zero.";
  @override
  String get grafiekBatterij =>
      "Baterie";
  @override
  String get grafiekApparaten =>
      "Aparate";
  @override
  String get grafiekAuto =>
      "Încărcarea mașinii";
  @override
  String get grafiekWarmtepomp =>
      "Pompă de căldură";
  @override
  String get grafiekPerDag =>
      "Pe zi";
  @override
  String get grafiek7Dagen =>
      "7 zile";
  @override
  String get grafiek30Dagen =>
      "30 de zile";
  @override
  String get grafiekAlleenOpen =>
      "Măsurat cât timp aplicația a fost deschisă.";
  @override
  String get grafiekGeenMeting =>
      "Graficele măsurate apar după ce conectezi un contor, un invertor sau o baterie.";
  @override
  String get grafiekNogNiets =>
      "Încă nu e nimic de arătat.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Soare: maximum $kw la $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Din rețea $vanNet, în rețea $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Baterie acum $nu, cel mai jos $laag, cel mai sus $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: maximum $kw, azi $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Soare $zon, din rețea $vanNet, în rețea $naarNet.";
  @override
  String get grafiekNu =>
      "Acum";
  @override
  String get grafiekGoedkoopsteUur =>
      "Cea mai ieftină oră";
  @override
  String get grafiekDeelsGemeten =>
      "Măsurat parțial";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct autoconsumat";
  @override
  String get grafiekGemiddeldPerDag =>
      "Medie pe zi";
  @override
  String get grafiekGemiddeld =>
      "Medie";
  @override
  String get grafiekSamenVandaag =>
      "Total azi";
  @override
  String get grafiekTotNu =>
      "Până acum";
  @override
  String get grafiekNietGemeten =>
      "Nemăsurat";
  @override
  String get grafiekToonTabel =>
      "Afișează ca tabel";
  @override
  String get grafiekVerbergTabel =>
      "Ascunde tabelul";
  @override
  String get grafiekKTijd =>
      "Ora";
  @override
  String get grafiekKDag =>
      "Ziua";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Măsurat de $bron la $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Cât timp ai compensare, ora nu aduce bani."
        : "Cât timp ai compensare, consumul propriu valorează doar costurile de livrare în rețea: ${approx(kosten)} pe kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu Din $vanaf, consumul propriu valorează cu ${approx(later)} pe kWh mai mult decât livrarea în rețea.";
  }
  @override
  String opDag(int weekday) => const ['luni', 'marți', 'miercuri', 'joi', 'vineri', 'sâmbătă', 'duminică'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Telefonul tău blochează notificările SunMoment.";
  @override
  String get betalingNogVerwerkt => "Plata ta e încă în curs de procesare. Poate dura puțin.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Nu trebuie să plătești din nou. Mai târziu, atinge „$opnieuwKijken”.";
  @override
  String get opnieuwKijken => "Verifică din nou";
  @override
  String get winkelBezig => "Se procesează, o clipă…";
  @override
  String get terugbetaaldTekst => "Versiunea completă e oprită: magazinul nu mai arată achiziția ta. Asta se întâmplă după o rambursare sau dacă în magazin e conectat alt cont.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Azi ora nu mai contează.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Mâine ieftin: $venster.";
  @override
  String get geenWeerbericht => "Fără prognoză";
  @override
  String get geenWeerberichtTekst => "Când merge din nou, vezi momentul tău.";
  @override
  String get meldTochThuistijd => "Anunță totuși, la ora de acasă";
  @override
  String meldingenTijdThuis(String plaats) => "Notificările vin la ora din $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "De mâine bateria va fi la limită. Mai bine spală rufele azi." : "De mâine bateria va fi la limită.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "De mâine: $woord până ${weekdagLang(weekday)} inclusiv.";
  @override
  String get zonKomtNietOp => "În aceste zile, soarele nu răsare aici.";
  @override
  String get gebruikGoedkopeUren => "Folosește orele ieftine.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Așteaptă până mâine." : "Așteaptă până ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Trebuie azi? $venster." : "Trebuie mâine? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "${_zile(dagen)} gratuit, apoi plătești o singură dată, dacă vrei.";
  @override
  String get kiesEerstPlaats => "Alege mai întâi localitatea.";
  @override
  String get kiesPlaatsUitLijst => "Atinge localitatea ta în listă.";
  @override
  String get zonVoorbijVandaag => "Soarele de azi s-a terminat.";
  @override
  String get zonnigsteUrenVoorbij => "Cele mai însorite ore de azi au trecut.";
  @override
  String nogGratis(int days) => "Încă ${_zile(days)} gratuit";
  @override
  String get weerKort => "Vreme: serviciul meteo german (DWD)";
  @override
  String get prijsRedenMinstDuur => "Cel mai ieftin moment care se potrivește.";
  @override
  String get jaMeldHetMe => "Da, anunță-mă";
  @override
  String get eenPrijsAnders =>
      "Alt contract? Modifică aici.";
  @override
  String get alElders => "Ai deja SunMoment în altă parte?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Cel mai puțin scump";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Ai acest tarif: $naam? Ieftin: $uren.";
  @override
  String get landVraagDureUren =>
      "Curentul te costă mai mult la ore fixe?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Mâine mai puțin soare.";
  @override
  String get rekenhulpTitel => "Cât valorează curentul tău?";
  @override
  String get rekenhulpUitleg => "Scrie cât costă un kWh din rețea și cât primești pentru un kWh livrat în rețea. Așa vezi cât valorează un kWh de pe acoperișul tău.";
  @override
  String get zelfGebruikGeenWinst => "Cu tariful tău, consumul propriu nu economisește bani. Ora nu contează.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Aici curentul tău solar aduce mai mult dacă îl dai în rețea. De aceea aplicația îți planifică aparatele în orele cele mai ieftine, nu după soare.";
  @override
  String get boilerOpPrijs =>
      "Boiler: lasă-l să încălzească în orele cele mai ieftine, nu când e soare. Curentul tău solar aduce mai mult dacă îl dai în rețea.";
  @override
  String get zonGelijkPrijsTelt =>
      "Aici curentul tău solar aduce cel puțin la fel de mult dacă îl dai în rețea. De aceea aplicația îți planifică aparatele în orele cele mai ieftine, nu după soare.";
  @override
  String get boilerOpPrijsGelijk =>
      "Boiler: lasă-l să încălzească în orele cele mai ieftine, nu când e soare. Curentul tău solar aduce cel puțin la fel de mult dacă îl dai în rețea.";
  @override
  String get zonAllesVerkocht =>
      "Tot curentul tău solar este vândut. Ce folosești acasă vine din rețea. Ora nu contează pentru factura ta.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Aici curentul dat în rețea aduce mai mult decât costă curentul din rețea. Mai bine pornește aparatele când soarele nu bate pe panourile tale, de exemplu după apus${rond == null ? '' : ' (pe la $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Mai bine după apus';
  @override
  String autoMorgenZon(String kwh) =>
      "Mâine acoperișul dă mașinii cam $kwh\u00A0kWh. La noapte încarcă doar cât îți trebuie mâine dimineață.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "bicicletă electrică", 'laptop' => "laptop", 'phone' => "telefon sau baterie externă", 'tools' => "acumulatori de scule", 'mower' => "robot de tuns iarba", _ => id };
  @override
  String get kleineApparatenVraag => "Ce îți place să încarci cu energie solară?";
  @override
  String get kleineApparatenUitleg => "Ecranul Azi îți arată atunci când panourile tale dau destul pentru asta. Puterea fiecărui încărcător este o estimare.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "De la $van la $tot panourile tale dau destul pentru: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Kit solar de balcon";
  @override
  String get salderenKlopt => "Corect";
  @override
  String get salderenAnders => "La mine e altfel";
  @override
  String get salderenToch => "Vrei totuși să folosești soarele tău?";
  @override
  String get salderenDagzinAan => "Arată cel mai bun moment";
  @override
  String get huisgenootVraag => "Mai locuiește cineva cu tine? Conectează-i pe cei cu care locuiești: vedeți cu toții ce funcționează deja.";
  @override
  String get autoThuisVraag => "Când stă mașina acasă ziua?";
  @override
  String get autoAlleenWeekend => "Doar în weekend";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Puțin soare azi. O zi mai bună: $dag." : "Puțin soare mâine. O zi mai bună: $dag.";
  @override
  String batterijNietGerekend(String waar) => "Calculat fără baterie de casă. Ai una? Adaug-o la $waar.";
  @override
  String salderenZin(String plaats) =>
      "În $plaats ai de obicei compensare: ce livrezi în rețea se compensează cu ce consumi din rețea. Ora schimbă atunci puțin factura.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Când vrei să afli?';
  @override
  String get wanneerOchtend => 'Dimineața';
  @override
  String get wanneerAvond => 'Cu o seară înainte';
  @override
  String get wanneerMoment => 'Când e momentul';
  @override
  String get wanneerAllebei => 'Dimineața și cu o seară înainte';
  @override
  String get wanneerMomentUitleg => 'Notificarea vine când aparatul trebuie pornit.';
  @override
  String get kanaalDag => 'Notificarea zilei';
  @override
  String get kanaalDagUitleg => 'Cel mai bun moment pentru aparatele tale';
  @override
  String get stilVraag => 'Aplicația a tăcut o vreme, pentru că nu ai mai deschis-o. Ai lipsit?';
  @override
  String get stilTerug => 'Da, m-am întors';
  @override
  String get stilGeen => 'Mai bine fără notificări';
  @override
  String get ietsAnders => 'Altceva?';
  @override
  String get balkonsetTelt => 'Contează și un kit solar de balcon.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Puțin soare azi. Ieftin: $venster.' : 'Puțin soare mâine. Ieftin: $venster.';
  @override
  String get proefVoorbijGrijs => 'Perioada de probă s-a încheiat. Azi nu pierzi nimic: e puțin soare.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Soare $window.';
  @override
  String redenWisselend(String window) => 'Parțial însorit: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'O setezi mai târziu? Alege setarea cu care pornește pe la $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Pornește programul pe la $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Nu știi ce temporizator are mașina. Aplicația îți spune la ce oră să pornească.';
  @override
  String regelTimerAanname(String uren) =>
      'Aplicația presupune un temporizator de cel mult $uren.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Mai mult';
  @override
  String get grpPlaatsPanelen => 'Loc și panouri';
  @override
  String get grpMeldingenThuis => 'Notificări și acasă';
  @override
  String get tipsTitel => 'Sfaturi';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Aici primești pentru curentul tău solar mai mult decât costă curentul din rețea. Atunci folosirea lui acasă nu aduce bani. De aceea aplicația nu arată o sumă.';
  @override
  String get maandBlokken =>
      'Aici prețul tău depinde de cât curent folosești pe lună, nu de oră.';
  @override
  String get gratisTot24Kwh =>
      'În aceste ore sunt gratuiți cel mult 24\u00A0kWh pe zi. Peste această limită plătești cel mai mic tarif din celelalte ore. Verifică în contractul tău.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Ai încă compensare până în $jaar. Până atunci ora schimbă puțin factura. După aceea: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Ai încă compensare până în $jaar. La „$tariefTerugKort”, scrie cât plătește furnizorul pe kWh pentru curentul pe care îl dai în rețea. Asta contează din $jaar. Nu știi? Lasă câmpul gol.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} consumați";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Din care $kwh în plus datorită orei";
  @override
  String waaromGebruikt(String kwh) =>
      "Această pornire consumă $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Dacă îl pornești acum, merge complet pe soare."
      : pct >= 50
          ? "Dacă îl pornești acum, merge mai mult pe soare."
          : "Dacă îl pornești acum, merge parțial pe soare.";
  @override
  String get faqTitel =>
      "Întrebări frecvente";
  @override
  String get faqNietErbij =>
      "Întrebarea ta nu e aici? Trimite-ne un mesaj.";
  @override
  String get faqAlleenEngels =>
      "Deocamdată, aceste răspunsuri sunt în engleză.";
  @override
  String get aannameThuis =>
      "Aplicația presupune că ziua e cineva acasă.";
  @override
  String kloptNietPad(String a, String b) =>
      "Nu e așa? Schimbă la $a → $b.";
  @override
  String get perWeekAanname =>
      "Sunt numere obișnuite; nu le-ai introdus tu. Nu e așa? Atinge „$voorstelAanpassen”.";
  @override
  String get perWeekUitleg =>
      "Cu aceste numere, aplicația alege pentru fiecare aparat cele mai însorite zile din săptămână. Planul de azi nu se schimbă. O liniuță (–) înseamnă: încă niciun număr, deci nicio propunere săptămânală pentru acel aparat.";
  @override
  String get tijdAanpassen =>
      "Schimbă ora";
  @override
  String get anderMoment =>
      "Pornit la altă oră";
  @override
  String get anderMomentUitleg =>
      "Alege ora. Aplicația socotește soarele din acel moment.";
  @override
  String dagMeesteZon(String venster) =>
      "Cel mai mult soare: pe la $venster.";
  @override
  String get dagPlanKomt =>
      "Planul cu ore vine cu o zi înainte, la „$morgen”.";
  @override
  String get zonKaartWaarom =>
      "Fără panouri, soarele nu schimbă nimic pe factură. Aplicația nu știe dacă va ploua.";
  @override
  String get plaatsGeenPostcode =>
      "Nu se poate căuta după codul poștal. Scrie numele localității tale sau al uneia mai mari din apropiere.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: pe un acoperiș plat, înclinate pe un cadru. $dakPlatLiggend: panourile stau cu adevărat culcate.";
  @override
  String widgetStart(String tijd) =>
      "pornire $tijd";
  @override
  String get eenHuisgenoot =>
      "cineva din familie";
  @override
  String get terugOpDieTelefoon =>
      "Se poate anula doar pe acel telefon.";
  @override
  String get zelfInvullen =>
      "Nu, completez eu";
  @override
  String get proefAppleVraagt =>
      "Apoi Apple îți cere să confirmi o achiziție gratuită. Nu plătești nimic.";
  @override
  String proefStartIosLater(int dagen) =>
      "Pe iPhone și iPad pornești tu perioada de probă, cu butonul „${proefStartKnop(dagen)}” din $instellingen → $volledigTitel. Nu se plătește niciodată nimic automat.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Scrie-ne din $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Vezi versiunea completă";
  @override
  String get typJePlaats =>
      "Scrie localitatea ta";
  @override
  String get geenGpsRegel =>
      "Aplicația nu îți cere locația. Scrie doar localitatea ta.";
  @override
  String get huisgenootStart =>
      "Cineva din familie folosește deja SunMoment? Scanează sau lipește codul";
  @override
  String get huisgenootStartGeen =>
      "Telefonul tău e conectat. Setările familiei tale nu au ajuns încă. Răspunde aici la întrebări.";
  @override
  String get huisgenootStartOffline =>
      "Nu există internet. Încearcă din nou mai târziu sau răspunde tu la întrebări.";
  @override
  String herinnerMeOm(String tijd) =>
      "Amintește-mi la $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "Vei primi o notificare la $tijd.";
  @override
  String get gewoneDagLabel =>
      "Nu există prognoză meteo: aceasta este o zi obișnuită din această perioadă a anului.";
  @override
  String get verwachtingTeOud =>
      "Ultima ta prognoză are mai mult de trei zile, așa că nu mai este folosită.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Temporizator pe $uren · gata pe la $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Temporizator pe $uren · pornește pe la $tijd";
  @override
  String get andersMenu =>
      "Altă oră";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Azi nu vine nicio notificare, și e normal așa. Într-o zi cu destul soare aplicația îți scrie din nou."
          : "Azi nu vine nicio notificare, și e normal așa. Aplicația îți scrie din nou în prima zi cu destul soare. Prognoză: $dag.";
  @override
  String get exportWeetJe =>
      "Știi câtă energie ai livrat în rețea anul trecut? Atunci aplicația socotește mai exact.";
  @override
  String get invullen =>
      "Completează";
  @override
  String get welkomKlein =>
      "Fără cont · câteva întrebări scurte";
  @override
  String get instellingenBewaard =>
      "Setările tale sunt salvate.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "În jurul acestei ore bate mult soare pe panourile tale. Atunci această pornire merge ${bijnaAlles ? 'aproape în întregime' : 'în mare parte'} cu energia ta.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Îmi lipsește (pune un x între paranteze):\n[ ] prețuri orare în țara mea\n[ ] încărcarea bateriei de acasă din rețea\n[ ] altceva:\n";
  @override
  String get huisNogEenTelefoon =>
      "Conectează încă un telefon";
  @override
  String get huisWatGedeeld =>
      "Ce se partajează?";
  @override
  String get huisTelefoonNaam =>
      "Cum se numește acest telefon?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Doar familia ta vede acest nume. De exemplu: Ana.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Conectat cu: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Mai e de făcut pe acest telefon";
  @override
  String get nieuweTelefoonUitleg =>
      "Câteva lucruri nu sunt în fișier. Rezolvă-le aici.";
  @override
  String get nieuweTelefoonHuis =>
      "Familia ta era conectată? Dacă se mai poate, deconectează întâi telefonul vechi. Apoi conectează din nou acest telefon.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Conectează acest telefon";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "De la ${datumKort(eind)} primești mai puțin pentru curentul pe care îl livrezi în rețea. Atunci te ajută aplicația cel mai mult.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Azi' : 'Mâine'}, $venster, curentul este mult mai scump decât de obicei.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Azi' : 'Mâine'} ora contează puțin.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Între $van și $tot, curentul livrat în rețea te costă bani. Atunci folosește-l tu cât mai mult.";
  @override
  String get uurWilIk =>
      "Spune-ne că vrei asta";
  @override
  String get contractCheckAuto =>
      "Mașina nu este luată în calcul. La tine, ea face probabil cea mai mare diferență.";
  @override
  String get contractCheckGroot =>
      "Bateria de acasă și pompa de căldură nu se iau în calcul. Rezultatul privește doar mașina de spălat rufe, mașina de spălat vase și uscătorul.";
  @override
  String get tariefStaatOp =>
      "Se află pe factura ta anuală.";
  @override
  String tariefResultaat(String gap) =>
      "Consumul propriu valorează acum cu ${approx(gap)} pe kWh mai mult decât livrarea în rețea.";
  @override
  String get exportPerUur =>
      "Primesc în fiecare oră alt preț pentru curentul livrat în rețea";
  @override
  String get exportPerUurUitleg =>
      "Aplicația calculează atunci oră de oră cu prețul bursei. Nu cunoaște taxele sau adaosurile furnizorului tău: suma este o estimare. Primești un preț fix pentru curentul livrat în rețea? Atunci lasă opțiunea oprită.";
  @override
  String get uurTerugGeenBedrag =>
      "Primești în fiecare oră alt preț pentru curentul livrat în rețea. Aplicația poate calcula suma doar pentru azi, cu prețurile de azi și prețul tău pe kWh. De aceea vezi aici kWh, nu o sumă.";
  @override
  String somUurTerug(String gap) =>
      "Primești în fiecare oră alt preț pentru curentul livrat în rețea. Aplicația compară cu un moment obișnuit al zilei: prețul tău, în medie pe zi, minus prețul bursei din orele cu soare, ponderat după cât soare este atunci. Azi înseamnă $gap pe kWh. Aplicația nu cunoaște taxele furnizorului tău pentru livrarea în rețea.";
  @override
  String get tariefKostenHoe =>
      "Cum plătești costurile de livrare în rețea?";
  @override
  String get tariefKostenPerKwh =>
      "Pe kWh";
  @override
  String get tariefKostenVast =>
      "Sumă fixă pe lună sau pe tranșă";
  @override
  String get tariefKostenVastUitleg =>
      "O sumă fixă nu este socotită de aplicație la fiecare pornire: o spălare cu soare nu o schimbă. Dacă livrezi mai puțin, poți totuși ajunge într-o tranșă mai mică.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Restul (${approxKwh(kwh)}) vine din rețea." : "Restul (${approxKwh(kwh)}): de la $from la $to.";
  @override
  String get autoOp1FaseMeer =>
      "Pe 1 fază vine mai mult de pe acoperiș.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Mașină: ${today ? 'azi' : 'mâine'} rămâne puțin soare. Trebuie totuși să încarci? Cel mai mult soare e de la $from la $to.";
  @override
  String get ampMinUitleg =>
      "Nu poți reduce curentul de încărcare? Alege atunci același ca mai sus.";
  @override
  String get autoDeelsNet =>
      "O parte vine din rețea.";
  @override
  String get autoZelf =>
      "Da, stația mea de încărcare se descurcă singură";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Apă caldă: setează programul de apă caldă al pompei de căldură la $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Ales de aplicație: într-o zi cu prognoză contează temperatura. De la 18\u00A0°C în sus aplicația nu ia în calcul nimic, la îngheț ia toată puterea, iar între acestea doar o parte.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Mașina este totuși acasă? Atunci de la $from la $to, la $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Bateria ta: diseară ${approxKwh(kwh)}${ochtend ? ', ajunge până dimineața' : tot == null ? '' : ', ajunge până la ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Bateria ta este plină în jurul orei $tijd. După aceea, soarele tău merge în rețea: acesta este cel mai bun moment pentru aparatele tale.";
  @override
  String get accuVangtAlles =>
      "Bateria ta nu se umple și preia tot. Atunci ora contează puțin.";
  @override
  String accuNietVol(String kwh) =>
      "Bateria ta nu se umple: soarele tău pune în ea ${approxKwh(kwh)}. Ce pornești ziua vine direct de pe acoperiș.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Mașina și boilerul iau mai întâi ${approxKwh(kwh)} din soare. Această energie nu mai ajunge în bateria ta."
          : car
              ? "Mașina ia mai întâi ${approxKwh(kwh)} din soare. Această energie nu mai ajunge în bateria ta."
              : "Boilerul ia mai întâi ${approxKwh(kwh)} din soare. Această energie nu mai ajunge în bateria ta.";
  @override
  String get omvormerGrens =>
      "Invertorul tău livrează cel mult";
  @override
  String get omvormerGrensUitleg =>
      "Gol = fără limită. Puterea este scrisă pe invertor sau în aplicația lui.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Este mult mai mult decât panourile tale împreună ($panels). Este corect numărul? O greșeală de tastare contează în fiecare prognoză.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Este mult mai puțin decât panourile tale împreună ($panels). Este corect numărul? Aplicația nu va socoti mai mult nici într-o zi însorită.";
  @override
  String get basisVerbruik =>
      "Casa ta consumă mereu aproximativ";
  @override
  String leegIsAanname(String v) =>
      "Gol = $v (ales de aplicație).";
  @override
  String get avondVerbruik =>
      "Casa ta consumă seara aproximativ";
  @override
  String get boilerVermogen =>
      "Puterea boilerului tău";
  @override
  String get ogWegVerbruik =>
      "Când nu sunt acasă, pe zi";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Între $van și $tot, kitul tău dă cu ${approx(watt)} mai mult decât consumă casa. Moment bun pentru: încărcat sau un aparat de până la $watt.";
  @override
  String get balkonAllesZelf =>
      "Ce dă kitul tău azi, casa folosește deja singură (frigider, router). Nu trebuie să planifici nimic.";
  @override
  String get aannamesTitel =>
      "Cu ce calculează aplicația?";
  @override
  String get aannameEigen =>
      "Ales de aplicație";
  @override
  String get aannameZelf =>
      "Completat";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Casa ta fără aparate: $thuis când este cineva acasă, $weg când nu este nimeni și noaptea.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Invertor: nicio limită completată. Aplicația calculează cu puterea panourilor tale." : "Invertor: cel mult $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Din curentul panourilor tale, ${percent(pct)} se pierde în cabluri, în invertor și din cauza murdăriei de pe panouri. Este valoarea standard PVGIS (Comisia Europeană).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Boiler: $kw kW, $duur pe zi.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Kit solar de balcon: nicio putere completată. Aplicația calculează cu $watt. Aceasta este limita pentru kiturile de balcon, nu puterea kitului tău."
          : "Kit solar de balcon: cel mult $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Aici kitul tău poate livra în total cel mult $watts\u00A0W.";
  @override
  String get stekkerRegelsVerschilt =>
      "Câți wați sunt permiși și dacă îl poți conecta tu diferă de la o țară la alta.";
  @override
  String get stekkerRegelsKnop =>
      "Vezi regulile acolo unde locuiești";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Kit solar de balcon: nicio putere completată. Aplicația calculează cu $watt${usual ? ', mărimea obișnuită' : ''}. Câți wați sunt permiși diferă de la o țară la alta.";
  @override
  String get aannameBron =>
      "Număr cu sursă";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Acasă ziua: ${overdag == null ? 'diferă de la o zi la alta' : overdag ? 'da' : 'nu'}.${terug == null ? '' : " Din nou acasă pe la $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Aplicația socotește o spălare la mașina de spălat vase ca aproximativ $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "Aplicația socotește o uscare la uscătorul de rufe ca aproximativ $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Linkul nu s-a deschis. Adresa este acum în clipboard.";
  @override
  String get controleTitel =>
      "Cum verifici tu";
  @override
  String get controleOpbrengst =>
      "Producția zilei: compară cu aplicația invertorului.";
  @override
  String get controleNet =>
      "Mai puțin livrat în rețea: uită-te la indexul de energie livrată de pe contor.";
  @override
  String get controleBesparing =>
      "Economie: este o estimare. Nu se poate măsura.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Ce schimbi aici se salvează imediat.';
  @override
  String get planVerandertVraag =>
      'Planul tău se schimbă. Continui?';
  @override
  String get doorgaanKnop =>
      'Continuă';
  @override
  String gewijzigd(String wat) =>
      'Modificat: $wat';
  @override
  String get ongedaanGemaakt =>
      'Anulat.';
  @override
  String get paneelMinder =>
      'Un panou mai puțin';
  @override
  String get paneelMeer =>
      'Un panou în plus';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: o dată mai puțin pe săptămână';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: o dată în plus pe săptămână';
  @override
  String get anderDakVraag =>
      'Și alt acoperiș?';
  @override
  String get anderDakJa =>
      'Da, alt acoperiș';
  @override
  String get zelfdePanelen =>
      'Nu, aceleași panouri';
  @override
  String get vorigeInstellingenTerug =>
      'Restaurează setările anterioare';
  @override
  String get vorigeInstellingenUitleg =>
      'Primești înapoi setările de dinainte de preluare. Se poate timp de 24 de ore.';
  @override
  String get terugzetten =>
      'Restaurează';
  @override
  String get allesWissen =>
      'Șterge tot și începe din nou';
  @override
  String get nietAllesGewist =>
      'Nu s-a putut șterge tot. Încearcă din nou.';
  @override
  String get allesWissenUitleg =>
      'Setările și economiile tale de pe acest telefon dispar. Achiziția ta rămâne.';
  @override
  String get wissenKnop =>
      'Șterge';
  @override
  String get nlVoorlichting =>
      'serviciu olandez de informare a consumatorilor';
  @override
  String get woordenlijstTitel =>
      'Glosar';
  @override
  String get paarDagenWeg =>
      'Lipsesc câteva zile…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Compensare (net metering)',
            'Curentul pe care îl livrezi în rețea se compensează cu cel pe care îl consumi din rețea.'),
        ('Costuri de livrare în rețea',
            'Ce îți cere furnizorul pentru curentul pe care îl livrezi în rețea.'),
        ('Wp și kWp',
            'Watt-vârf: cât dă un panou într-un test standard, în soare puternic (1000\u00A0W/m², 25\u00A0°C). Afară e de obicei puțin mai mic, iar într-o zi rece și senină uneori mai mare. 1 kWp înseamnă 1000 Wp.'),
        ('Invertor',
            'Aparatul care transformă curentul continuu al panourilor în curent alternativ pentru casă.'),
        ('Tarif de capacitate',
            'Plătești și pentru cel mai mare consum al tău dintr-un moment, nu doar pentru total.'),
        ('Contract dinamic',
            'Prețul curentului tău se schimbă în fiecare oră sau sfert de oră, odată cu prețul pieței.'),
        ('Valoarea unui kWh livrat',
            'Cât primești pentru fiecare kWh pe care îl livrezi în rețea.'),
        ('Pornire',
            'O dată când merge un aparat, de exemplu o spălare.'),
        ('Soarele tău',
            'Curentul panourilor tale pe care îl folosești pe loc acasă.'),
        ('Prețul bursei',
            'Prețul curentului la bursă, fără taxe și fără costurile furnizorului.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Soarele s-a întors';
  @override
  String get meldingenUit => 'Notificările sunt oprite';
  @override
  String get hulpTandwiel =>
      'Aici „Setări” înseamnă setările telefonului (roata dințată), nu cele din SunMoment.';
  @override
  String get hulpLaatZien =>
      'Nu reușești? Arată acest ecran cuiva care te poate ajuta.';
  @override
  String get hulpAndereTelefoons => 'Alte telefoane';
  @override
  String get testNietGezien => 'Nu ai văzut-o?';
  @override
  String get watTeldeMee => 'Ce s-a numărat';
  @override
  String get weggehaald => 'Șters';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} de ${balkon ? 'la kitul tău solar de balcon' : 'pe acoperișul tău'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} în plus de ${balkon ? 'la kitul tău solar de balcon' : 'pe acoperișul tău'} datorită acestei ore";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Această pornire primește ${approxKwh(kwh)} de ${balkon ? 'la kitul tău solar de balcon' : 'pe acoperișul tău'}: ${approxPercent(pct)} din cât consumă.";
  @override
  String waaromTijdstip(String kwh) =>
      "Diferența, ${approxKwh(kwh)}, vine în plus datorită orei. Contează ca economie.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Aceste porniri folosesc ${approxKwh(kwh)} din cei ${withKwh(over)} care rămân.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Estimat ${isToday ? 'azi' : 'mâine'}: ${approxKwh(kwh)} de la kitul tău solar de balcon";
  @override
  String get batterijNietOplost =>
      "Ce nu rezolvă bateria ta: când e plină, restul merge în rețea. Într-o zi gri nu se umple; atunci contează soarele direct. Iar o pornire grea seara o golește înainte de noapte.";
  @override
  String get batterijNetLaden =>
      "Aplicația nu calculează încă încărcarea din rețea.";
  @override
  String get batterijNetLadenStand =>
      "Se încarcă noaptea din rețea? Atunci introdu dimineața cât de plină este, la „$accuStandVraag”.";
  @override
  String get accuBruikbaarHulp =>
      "În aplicația bateriei tale, asta se numește des rezervă. Rezervă de ${percent(10)}? Alege ${percent(90)}. Mărimea este deja partea utilizabilă? Alege ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Mai multe despre bateria ta";
  @override
  String get onlineThuisnetwerk =>
      "Aplicația citește dispozitivele tale conectate în propria ta rețea de acasă, cât timp aplicația este deschisă. Asta nu trece prin internet. De aceea nu apare în această listă.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "baterie" : "baterie ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "goală";
  @override
  String ogTegelLaagst(int pct) =>
      "minim ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "pe la $tijd";
  @override
  String ogRendement(int pct) =>
      "Din ce intră în bateria ta, se întoarce cam ${percent(pct)}. Cifra este de la un producător de baterii cu litiu (Tesla Powerwall 3, fișa tehnică 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Din ce intră în bateria ta cu plumb-acid, revine aproximativ ${percent(pct)}. Cifra provine dintr-un studiu pentru Departamentul Energiei al SUA (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Ales de aplicație: fără soare casa folosește $avondKw\u00A0kW seara și $nachtKw\u00A0kW noaptea.${warmtepompKw == null ? '' : " Pompa ta de căldură se adaugă și după apus: cam $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Cu bateria de casă contează ca economie cât ia casa mai puțin din rețea față de aceeași pornire la o oră obișnuită (un start între $van și $tot). Aplicația calculează asta pe intervale de o jumătate de oră, cu bateria ta.";
  @override
  String get geldBatterijOnbekend =>
      "Ai o baterie de casă, dar aplicația nu știe cât de mare este. De aceea aici nu apare o sumă. Completează capacitatea în $instellingen → $grpPlaatsPanelen → $grpDak; atunci aplicația calculează cu bateria ta.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Nu e nevoie";
  @override
  String timerZetVanaf(String tijd) =>
      "Setează temporizatorul începând cu ora $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Acum nu trebuie să faci nimic. La $tijd primești o notificare.";
  @override
  String get landGewijzigdPrijzen =>
      "Țara a fost schimbată. Prețurile tale au fost șterse.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Această traducere nu a fost încă verificată. Ai văzut o greșeală? Spune-ne.';
  @override
  String get nogNietNagekeken => 'încă neverificată';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Cu tot inclus, plătești atunci în medie $prijs pe kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Cu tot inclus, primești atunci bani: în medie $prijs pe kWh.";
  @override
  String get autoNaApparaten =>
      "Pornește încărcarea când celelalte aparate au terminat, nu în același timp.";
  @override
  String get uurprijsGeenBedrag =>
      "Cu prețuri orare, un kWh valorează altceva în fiecare oră. Aplicația nu știe încă aceste prețuri pentru zona ta. De aceea vezi kWh, nu o sumă.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Prețul tău în timpul programului, cu tot inclus: în medie $prijs pe kWh. La o oră obișnuită ($van–$tot) în acea zi: în medie $gewoon.";
  @override
  String get tipEigenDroger =>
      "Calculat cu uscătorul tău (vezi $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Cu panouri, aplicația planifică după soarele tău: în orele însorite curentul tău e cel mai ieftin. În zilele înnorate, uită-te în aplicația furnizorului tău.";
  @override
  String get uurGeenLeverancier =>
      "Pentru orele ieftine, uită-te în aplicația furnizorului tău.";
  @override
  String get uurKiesZelf =>
      "Alege tu orele ieftine";
  @override
  String get salderenGestoptTitel =>
      "Compensarea s-a terminat";
  @override
  String get salderenGestoptTekst =>
      "Energia solară pe care o folosești acasă valorează acum mai mult decât cea livrată în rețea. Introdu noul preț primit pentru energia livrată în rețea și costurile de livrare, iar suma va fi corectă.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Zile din perioada de probă în care aplicația a avut un plan pentru tine: $dagen. Nu ai bifat încă nicio pornire. De aceea nu s-a numărat nicio economie.";
  @override
  String get nooitVanzelf =>
      "Nu trebuie să faci nimic. Nu se plătește niciodată nimic automat.";
  @override
  String get koopGratisDal =>
      "Rămân gratuite: orele ieftine de azi.";
  @override
  String koopVia(String winkel) =>
      "Plătești o singură dată, prin $winkel. Nimic nu se reînnoiește.";
  @override
  String get proefWinkelWeg =>
      "App Store nu răspunde acum. De aceea perioada de probă nu poate începe încă. Verifică dacă ai internet și dacă ai contul conectat în App Store.";
  @override
  String get herstelNogNiets =>
      "Nu s-a găsit încă nicio achiziție. Încearcă din nou peste un minut. Verifică și dacă e conectat contul cu care ai cumpărat.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Ce aparate, și ce temporizator?";
  @override
  String get toonMijnPlan =>
      "Arată planul meu";
  @override
  String get timerKlaarOverUitleg =>
      "Alegi peste câte ore se termină programul.";
  @override
  String get timerStartOverUitleg =>
      "Alegi peste câte ore începe programul (pornire întârziată).";
  @override
  String get timerEindtijdUitleg =>
      "Alegi ora la care se termină programul.";
  @override
  String get timerGeenUitleg =>
      "Pornești tu mașina. Aplicația îți spune la ce oră.";
  @override
  String get timerHulpKnop =>
      "Cum văd asta pe mașina mea?";
  @override
  String get timerHulpTitel =>
      "Cum setez temporizatorul?";
  @override
  List<String> get timerHulpStappen => [
        "Încarcă mașina și alege programul.",
        "Apasă butonul cu ceasul mic până când numărul se potrivește cu ce spune aplicația.",
        "Apasă pe start. Mașina așteaptă și pornește singură. Apoi atinge „$timerGezet” în aplicație.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Cum îl recunoști: nu poți alege mai puțin timp decât durează programul. Dacă alegi 3 ore, se termină peste 3 ore.";
  @override
  String get timerHerkenStartOver =>
      "Cum îl recunoști: poți alege mai puțin timp decât durează programul, de exemplu 1 oră? Atunci ai acest tip. Dacă alegi 3 ore, începe peste 3 ore.";
  @override
  String get timerHulpMerk =>
      "Fiecare marcă îi spune altfel: pornire întârziată, ora de terminare, gata în. Ai îndoieli? Uită-te în manualul mașinii.";
  @override
  String get zoLaten =>
      "Lasă așa";
  @override
  String get geenMeldingen =>
      "Nu, fără notificări";
  @override
  String get meldingenLaterAan =>
      "Le poți activa oricând în $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Vrei o notificare dimineața despre asta?";
  @override
  String get plaatsTypHint =>
      "Tastează primele litere";
  @override
  String get plaatsNietGevonden =>
      "Satul tău nu este în listă? Alege localitatea mai mare cea mai apropiată. Este suficient de precis.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: în seara asta nu e nimic de făcut. Setează temporizatorul mâine dimineață.';
  @override
  String get testMeldingKnop => 'Trimite o notificare de test';
  @override
  String testMeldingTitel(String titel) => 'Exemplu: $titel';
  @override
  String get testMeldingUitleg =>
      'Aceasta este o probă: așa arată notificarea ta de dimineață.';
  @override
  String get testMeldingGestuurd =>
      'Notificarea de test a fost trimisă. Nu o vezi? Uită-te la „$hulpMelding”.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Notificarea de test nu a putut fi trimisă.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Acasă și în afara casei";
  @override
  String get stilleUrenTitel =>
      "Nu planifica în timp ce dormi";
  @override
  String stilleUrenTijden(String from, String to) =>
      "De la $from la $to.";
  @override
  String get thuisKortIemand =>
      "Cineva acasă ziua";
  @override
  String get thuisKortWeg =>
      "Nimeni acasă ziua";
  @override
  String thuisKortVanaf(String tijd) =>
      "Acasă de la $tijd";
  @override
  String get thuisKortPerDag =>
      "Diferit pe zile ale săptămânii";
  @override
  String get stilleUrenAanKort =>
      "nu în timpul somnului";
  @override
  String wegKort(String datum) =>
      "lipsești până pe $datum inclusiv";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · livrare $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · livrare $back · costuri $cost";
  @override
  String warmtepompKort(String kw) =>
      "Pompă de căldură: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "În Danemarca aplicația adaugă singură tariful de rețea al operatorului tău pentru fiecare oră. Nu îl introduce aici.";
  @override
  String get allInNettariefKies =>
      "În Danemarca aplicația adaugă tariful de rețea al operatorului tău pentru fiecare oră. Alege mai întâi operatorul de rețea la $instellingen → $stroomEnPrijs. Până atunci nu vezi sume.";
  @override
  String get meldingOplossen =>
      "Rezolvă";
  @override
  String get batterijVooraf =>
      "Telefonul tău limitează consumul de baterie al acestei aplicații. O notificare poate veni atunci târziu sau deloc. Setează consumul de baterie al aplicației la „Fără restricții”.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Poți începe perioada de probă și mai târziu, când se întoarce soarele.${zon ? ' Până atunci, cel mai însorit moment de azi rămâne gratuit.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "În perioada ta de probă de ${_zile(dagen)} nu s-a numărat încă nicio pornire și niciun sfat: a fost puțin soare.";
  @override
  String proefNietsGeteld(int dagen) =>
      "În perioada ta de probă de ${_zile(dagen)} nu s-a numărat încă nicio pornire și niciun sfat.";
  @override
  String get thuisWisselt =>
      "Diferă de la o zi la alta";
  @override
  String get thuisWisseltDagen =>
      "Atinge zilele în care cineva este acasă ziua.";
  @override
  String get thuisWisseltMeer =>
      "O oră proprie pentru fiecare zi alegi în $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Mai bine nu noaptea?";
  @override
  String get nieuwTijden =>
      "Aplicația alege acum mai precis orele de pornire. De aceea pot fi diferite de cele cu care te-ai obișnuit.";
  @override
  String get nieuwOverdagWeg =>
      "Ziua nu e nimeni acasă? Aplicația îți spune acum ce e cel mai bine să faci înainte de plecare și ce când ajungi acasă.";
  @override
  String get nieuwAutoZon =>
      "Mașina ta primește acum mai des o oră de încărcare cu soarele tău.";
  @override
  String get nieuwLangApparaat =>
      "O pompă de piscină sau un alt aparat care merge ore întregi primește acum cele mai însorite ore.";
  @override
  String get nieuwTimerStap =>
      "Temporizatorul tău merge în pași de 2 sau 3 ore? Acum poți indica asta la aparatele tale. Atunci sfatul se potrivește cu temporizatorul.";
  @override
  String get nieuwKoppelenZon =>
      "Nou: conectează contorul, invertorul sau bateria de acasă, de obicei în propria rețea wifi. Atunci aplicația arată ce dau cu adevărat panourile acum și ce rămâne în plus.";
  @override
  String get nieuwKoppelenAccu =>
      "Nou: conectează invertorul sau bateria, de obicei în propria rețea wifi. Atunci aplicația arată cât de plină e cu adevărat bateria acum și ce dau panourile.";
  @override
  String get nieuwKoppelenMeter =>
      "Nou: conectează contorul inteligent în propria rețea wifi. Atunci aplicația arată ce ia casa ta acum din rețea. Doar citire, doar acasă.";
  @override
  String get nieuwGrafieken =>
      "Nou la „$meerKnop”: $grafiekTitel. Acolo vezi ce au măsurat dispozitivele conectate, și pe zile.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Nou la „$meerKnop”: $grafiekTitel. Acolo vezi prețurile curentului de azi și pe cele de mâine, imediat ce se știu.";
  @override
  String get nieuwHuisgenoten =>
      "Familia se conectează acum cu o invitație valabilă 10 minute. Un telefon deja conectat îl aprobă pe cel nou. Apoi împărțiți și dispozitivele conectate și ce măsoară ele.";
  @override
  String get nieuwSleutels =>
      "Nou: cheile dispozitivelor pot intra în copia de rezervă, criptate cu o frază de acces pe care doar tu o știi. Așa nu trebuie să-ți conectezi din nou dispozitivele pe un telefon nou.";
  @override
  String get nieuwJapan =>
      "Nou în Japonia: aplicația cunoaște acum prețurile curentului de la JEPX pentru zona ta. Prețul tău se schimbă în fiecare oră? Atunci alege „$contractUur”.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Cât de mare e bateria ta de acasă?";
  @override
  String get accuWeetNiet =>
      "Nu știu";
  @override
  String get accuZonderGrootte =>
      "Fără capacitate, aplicația nu estimează seara. Capacitatea e în aplicația sau manualul bateriei.";
  @override
  String get accuHint =>
      "Completează capacitatea și aplicația estimează seara.";
  @override
  String get accuBruikbaar =>
      "Parte utilizabilă";
  @override
  String get accuRendement => "Randament încărcare și descărcare (din fișa tehnică)";
  @override
  String get accuVermogen =>
      "Încărcare și descărcare, până la";
  @override
  String accuStandaard(String v) =>
      "Nu știi? Las-o așa: aplicația socotește atunci cu $v.";
  @override
  String get accuStandVraag =>
      "Cât de plină e acum?";
  @override
  String accuStand(int pct, String tijd) =>
      "Nivel: ${percent(pct)} (la $tijd). Aplicația socotește de acolo.";
  @override
  String get accuUitlegTitel =>
      "Așa estimează aplicația bateria ta";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Aplicația socotește pe jumătăți de oră.\n\nBateria se încarcă doar cu soarele pe care casa și aparatele planificate nu-l folosesc, și nu mai repede decât ai setat. Fără soare, dă curent casei: seara $avondKw\u00A0kW, noaptea $nachtKw\u00A0kW (ales de aplicație). Din ce intră, iese înapoi cam ${percent(rt)}. Cifra e de la un producător (Tesla Powerwall 3, fișă tehnică 2023); la bateria ta poate fi altfel. Dacă aplicația nu știe cât e de plină, ia estimarea de ieri, altfel: goală la miezul nopții. Totul e o estimare.";
  @override
  String accuTot(String tijd) =>
      "Ajunge până pe la $tijd.";
  @override
  String get accuTotOchtend =>
      "Ajunge până dimineață.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: diseară din baterie, de la $tijd";
  @override
  String accuAuto(String kwh) =>
      "Estimare: cam $kwh\u00A0kWh din baterie. Ce ia mașina, casa nu mai primește noaptea.";
  @override
  String accuWhyStartStand(String kwh) =>
      "La miezul nopții avea cam $kwh\u00A0kWh: de la nivelul dat de tine.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "La miezul nopții avea cam $kwh\u00A0kWh: estimarea de ieri.";
  @override
  String get accuWhyStartLeeg =>
      "Nu știm cât era de plină: presupunem că era goală la miezul nopții.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Bateria ta: $kwh\u00A0kWh, ${percent(pct)} utilizabil, încărcare și descărcare până la $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Azi soarele o încarcă cu cam $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "După apus, casa folosește din ea cam $kwh\u00A0kWh (frigider, lumină).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: cam $kwh\u00A0kWh din baterie.";
  @override
  String accuOverzicht(String kwh) =>
      "Din baterie pentru aparatele tale: cam $kwh\u00A0kWh de soare propriu (estimare).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Azi rămâne în afara planului și a notificărilor.';
  @override
  String get alGedaanUitleg =>
      'Nu se socotește ca economie.';
  @override
  String get alGedaan =>
      'Deja făcut';
  @override
  String get alGedaanNietGeteld =>
      'Deja făcut. Nu se socotește ca economie.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: azi nu încape. Nu vrei nimic planificat între $van și $tot.'
          : '$naam: mâine nu încape. Nu vrei nimic planificat între $van și $tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: azi nu e nimeni acasă să pornească aparatul.'
          : '$naam: mâine nu va fi nimeni acasă să pornească aparatul.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: azi nu încape în orele ieftine din timpul zilei. Pornește când îți convine."
          : "$naam: mâine nu încape în orele ieftine din timpul zilei. Pornește când îți convine.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: azi niciun moment în afara orelor scumpe.'
          : '$naam: mâine niciun moment în afara orelor scumpe.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'Pe 3 faze rămâne azi prea puțin soare: e nevoie de cel puțin $kw.'
          : 'Pe 3 faze rămâne mâine prea puțin soare: e nevoie de cel puțin $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'Pe 1 fază se poate de la $van la $tot, dacă stația de încărcare sau mașina permite.';
  @override
  String widgetKlaar(String tijd) =>
      'gata $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: atât poate aduce. Cât îți aduce ție vezi în „$overzichtTitel” după câteva săptămâni.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Perioada ta de probă a început';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Acum aplicația te poate ajuta cu adevărat. De aceea, perioada ta de probă gratuită de ${_zile(dagen)} începe de azi. Voiai doar să încerci aplicația? Readu setările ($pad) cum erau în cel mult ${_zile(proberen)} și această perioadă de probă nu se mai socotește. Se poate o singură dată.';
  @override
  String avondNachtStil(String van, String tot) =>
      'Opțiunea „$stilleUrenTitel” e pornită ($van\u2060–\u2060$tot). De aceea această notificare nu vine: noaptea aplicația nu planifică nimic.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      'Opțiunea „$stilleUrenTitel” e pornită ($van\u2060–\u2060$tot). Această notificare vine doar pentru o noapte ieftină în afara acestor ore.';
  @override
  String get stilleUrenAuto => 'Nu și pentru mașină: se încarcă fără zgomot.';
  @override
  String get autoBoilerWarmtepompTitel => 'Mașină, boiler și pompă de căldură';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Azi pompa ta de căldură folosește singură soarele (${approx('$kw\u00A0kW')}). Rămâne prea puțin pentru aparatele tale.'
          : 'Mâine pompa ta de căldură folosește singură soarele (${approx('$kw\u00A0kW')}). Rămâne prea puțin pentru aparatele tale.')
      : 'Pompa ta de căldură folosește ziua ${approx('$kw\u00A0kW')} din soare. Orele țin cont de asta.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Neactualizat: acum este folosită altă locuință.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Această conexiune ține de „$naam”. Aplicația împarte pornirile și setările doar cât timp e folosită acea locuință.";
  @override
  String get huisAlleenZon =>
      "Contează doar pornirile pe soare. Și familia vede „Deja făcut”, doar azi. „Azi nu” rămâne doar al tău. Vede și la ce oră ai pornit un aparat.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Preia setările de pe telefonul $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Preia setările de pe telefonul: $name";
  @override
  String get huisgenootVeranderd =>
      "Cineva din familie a schimbat ceva. Preiei?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Setat altfel pe acest telefon: $wat. Dacă preiei, și acestea se înlocuiesc.';
  @override
  String get huisgenootBekijken =>
      "Vezi";
  @override
  String get pauzeSamenTitel =>
      "Pauză";
  @override
  String get pauzeSamenUitleg =>
      "O vreme fără notificări. Nu ești acasă? Atunci nici plan, nici widget. În ultima seară vine totuși notificarea pentru ziua următoare.";
  @override
  String get pauzeOokPlan =>
      "Nici plan, nici widget (nu sunt acasă)";
  @override
  String get huisToevoegenNog =>
      "Adaugă încă o locuință";
  @override
  String get jeGegevens =>
      "Telefon nou";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Regulile de calcul sunt publice';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Locuințe";
  @override
  String get huisToevoegen =>
      "Adaugă a doua locuință";
  @override
  String get huisToevoegenUitleg =>
      "De exemplu, o casă de vacanță. Fiecare locuință are locul, panourile, aparatele și jurnalul ei.";
  @override
  String get huisToevoegenKnop =>
      "Adaugă";
  @override
  String get huisNaamDit =>
      "Numele acestei locuințe";
  @override
  String get huisNaamNieuw =>
      "Numele noii locuințe";
  @override
  String get huisNaamThuis =>
      "Acasă";
  @override
  String get huisNaamVakantie =>
      "Casă de vacanță";
  @override
  String get huisNieuwStart =>
      "Noua locuință pornește cu aceleași setări, fără jurnal. Apoi alege în Setări ($grpPlaatsPanelen) locul și panourile ei.";
  @override
  String huisWisselMislukt(String name) =>
      "Schimbarea nu a mers. Rămâi la $name. Încearcă din nou mai târziu.";
  @override
  String huisWisselVraag(String name) =>
      "Treci la $name? Aplicația repornește cu setările și jurnalul acelei locuințe.";
  @override
  String get huisWisselen =>
      "Schimbă";
  @override
  String get huisInGebruik =>
      "În uz";
  @override
  String get huisHernoemen =>
      "Redenumește";
  @override
  String get huisVerwijderen =>
      "Elimină locuința";
  @override
  String huisVerwijderVraag(String name) =>
      "Elimini $name? Setările și jurnalul acelei locuințe vor fi șterse. Nu se poate anula.";
  @override
  String huisOpties(String naam) =>
      "Opțiuni pentru $naam";
  @override
  String get huisAppBreed =>
      "Limba, notificările și achiziția ta sunt valabile pentru toate locuințele. Familia ține de o singură locuință. Un fișier pentru un telefon nou conține toate locuințele.";
  @override
  String batterijAvond(String kwh) =>
      "Estimare: după apus, bateria dă cam $kwh\u00A0kWh pentru seară.";
  @override
  String get batterijWhyTitel =>
      "Cum estimăm bateria ta";
  @override
  String get batterijWhyRendement =>
      "Din soarele care intră, iese înapoi cam 89%: o parte se pierde la încărcare, o parte la descărcare. Cifra este de la un producător (Tesla Powerwall 3, fișă tehnică 2023). Bateria ta poate fi diferită.";
  @override
  String get batterijWhyOnzeker =>
      "Este o estimare: soarele, consumul tău real și nivelul bateriei pot fi altfel.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Pompă de piscină";
  @override
  String get ogGeneratorKnop =>
      "Generator";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Las generatorul să meargă $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Cât timp?";
  @override
  String get ogGeneratorKw =>
      "Câți kW intră în baterie?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Se socotește în ziua aceea ca +$kwh\u00A0kWh, în momentul în care bateria e cea mai goală. Sunt cifrele tale.";
  @override
  String ogGenerator(String kwh) =>
      "Generator: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "În %";
  @override
  String get ogInVolt =>
      "În volți";
  @override
  String get ogVoltUitleg =>
      "Măsoară tensiunea după ce bateria nu s-a încărcat și n-a dat curent timp de 6 ore. De exemplu dimineața devreme, înainte ca soarele să ajungă pe panouri, cu cât mai multe aparate oprite. Sub sarcină, bateria pare mai descărcată decât este. Tabelul e de la Trojan, pentru baterii plumb-acid cu electrolit lichid la 25\u00A0°C. Pentru AGM sau gel e o estimare.";
  @override
  String get inAgenda =>
      "Adaugă în calendar";
  @override
  String agendaTitel(String apparaat) =>
      "Pornește: $apparaat";
  @override
  String get agendaMislukt =>
      "Nu s-a găsit niciun calendar pe acest telefon.";
  @override
  String get csvKnop =>
      "Jurnal ca foaie de calcul (CSV)";
  @override
  String get fooiUitleg =>
      "Un bacșiș ajută la plata serverelor pentru vreme, prețurile curentului și partajarea cu cei cu care locuiești, și a costurilor dezvoltării în sine, cum ar fi GitHub. Așa SunMoment rămâne fără reclame și fără cont, și gratuit pentru cine nu poate plăti. Bacșișul e benevol: nu primești nimic în plus pentru el.";
  @override
  String fooiKnop(String prijs) =>
      "Bacșiș $prijs";
  @override
  String get fooiDank =>
      "Mulțumim pentru bacșiș.";
  @override
  String get fooiMinder =>
      "Unul mai puțin";
  @override
  String get fooiMeer =>
      "Unul mai mult";
  @override
  String get fooiAantal =>
      "Număr de bacșișuri";
  @override
  String get fooiAantalInPlay =>
      "Mai mult de unul? Alegi numărul în ecranul de plată Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Prețul tău pe kWh";
  @override
  String get allInUitleg =>
      "Cu prețuri orare plătești mai mult decât prețul bursei. Scrie ce se adaugă pe kWh, așa cum apare pe factură sau în contract: taxele și adaosul furnizorului, ambele fără TVA. Atunci vezi câți bani costă fiecare pornire. Fără aceste cifre vezi doar ieftin și scump. Golește câmpurile ca să ștergi prețul.";
  @override
  String get allInBelasting =>
      "Taxe pe kWh (fără TVA)";
  @override
  String get allInOpslag =>
      "Adaosul furnizorului pe kWh (fără TVA)";
  @override
  String get allInBtw =>
      "TVA";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Exemplu: la un preț al bursei de $beurs pe kWh plătești $prijs pe kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag cu prețul tău";
  @override
  String get vergelijkFormule =>
      "Calculează media cu prețul tău";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Media celor ${_plural(uren, one: '$uren oră', few: '$uren ore', other: '$uren de ore')} pe care le cunoaște aplicația; fiecare oră contează la fel. Factura anuală e mai exactă: ține cont de când ai folosit cu adevărat curent.";
  @override
  String get voorproefTitel =>
      "Energie livrată în rețea pe an";
  @override
  String get voorproefVeld =>
      "kWh livrați în rețea anul trecut (din factura anuală)";
  @override
  String voorproefTekst(String kwh) =>
      "Livrezi în rețea ${approxKwh(kwh)} pe an.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Dacă pornești ${_plural(n, one: 'o dată', few: 'de $n ori', other: 'de $n de ori')} pe săptămână cu energie solară proprie, dai în rețea cu ${approxKwh(kwh)} mai puțin pe an. Este o estimare.";
  @override
  String get voorproefStaffels =>
      "Unii furnizori percep costurile de livrare în trepte: peste un anumit număr de kWh plătești o sumă mai mare. Furnizorul tău îți poate spune cum e în cazul tău.";
  @override
  String balkonTitel(int watt) =>
      "Cât ar da $watt W pe balconul meu?";
  @override
  String get balkonUitleg =>
      "Doar o probă: setările tale nu se schimbă. Aplicația calculează cu panouri solare obișnuite de câte 430\u00A0Wp. Alege mai jos cât de puternic e kitul tău.";
  @override
  String get balkonRechtop =>
      "Vertical (pe balustrada balconului)";
  @override
  String get balkonSchuin =>
      "Înclinat (pe jos sau pe un acoperiș plat)";
  @override
  String balkonJaar(String kwh) =>
      "Într-un an obișnuit ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Azi, cu vremea de acum: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Atât produc panourile. Economisești doar la ce folosește casa în acel moment; restul ajunge des în rețea fără plată.";
  @override
  String get balkonNietOpgeslagen =>
      "Este o estimare în kWh. Nu s-a salvat nimic. Aplicația calculează cu un balcon fără umbră. Dacă bate umbra pe el, va fi mai puțin.";
  @override
  String get stroomkaartTitel =>
      "Preț pe oră";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Preț pe oră. Ieftin: $goedkoop. Scump: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Cu prețul tău: de la ${approx(laag)} la ${approx(hoog)} pe kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Acasă, pe zile";
  @override
  String get weekroosterUitleg =>
      "De exemplu acasă lunea și la serviciu miercurea. Uscătorul și aparatele fără temporizator așteaptă atunci până e cineva acasă.";
  @override
  String get weekroosterThuis =>
      "Acasă";
  @override
  String get weekroosterWegWisselt =>
      "Nimeni acasă, ora variază";
  @override
  String weekroosterWegTot(String tijd) =>
      "Nimeni acasă până la $tijd";
  @override
  String get weekroosterGelijk =>
      "La fel în fiecare zi";
  @override
  String get huisInstellingenOvernemen =>
      "Preia setările de la familie";
  @override
  String get huisInstellingenVraag =>
      "Preiei setările de la familie?";
  @override
  String get huisInstellingenUitleg =>
      "Locul, acoperișul, aparatele, temporizatoarele, contractul și prețurile, operatorul de rețea și mașina devin ca pe celălalt telefon. Notificările, limba, „$grpThuisWeg”, achiziția și conectarea rămân ale tale.";
  @override
  String get huisInstellingenKnop =>
      "Preia";
  @override
  String get huisInstellingenKlaar =>
      "Setări preluate";
  @override
  String get huisInstellingenFout =>
      "Nu a mers. Încearcă din nou mai târziu.";
  @override
  String get huisInstellingenDelen =>
      "Familia ta primește și locul, acoperișul, aparatele, temporizatoarele, contractul, prețurile și mașina ta, criptate, ca să le poată prelua. Asta nu se întâmplă niciodată singur. Vede și numele acestui telefon.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Partajează setările mele cu cei din casă";
  @override
  String wegVanTot(String van, String tot) =>
      "Nu ești acasă: $van – $tot inclusiv";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Nu ești acasă până pe $tot inclusiv. Până atunci, fără plan și fără notificări.${offGrid ? " Aplicația urmărește doar bateria." : ""}";
  @override
  String get wegTerug =>
      "M-am întors";
  @override
  String get wegWidget =>
      "Nu ești acasă";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Mâine nu ești acasă";
  @override
  String get dakPlatLiggend =>
      'Așezat plat (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Acoperiș plat cu est și vest? Fă din el două părți';
  @override
  String get warmtepompVraag =>
      'Pompă de căldură pentru încălzire';
  @override
  String warmtepompKw(String kw) =>
      'Ziua, iarna: ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'O estimare. Iarna, o pompă de căldură folosește curent și ziua. Acel curent merge mai întâi la pompa de căldură, deci rămâne mai puțin soare pentru aparatele tale. În zilele mai blânde aplicația socotește mai puțin, în zilele calde nimic. Poate aplicația pompei tale de căldură arată cât folosește ziua. Nu socoti aici apa caldă. Despre ea aplicația întreabă la boiler.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Mai ieftin la noapte: $venster';
  @override
  String get avondmeldingNacht =>
      'Notificarea de seară: noapte mai ieftină';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Ce trimite aplicația";
  @override
  String get privacyKopWeer =>
      "Vremea";
  @override
  String get privacyKopHuisgenoten =>
      "Familia";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Fără cont. Aplicația nu ne trimite nimic din ce am putea citi.",
        "Ne ajunge doar un mesaj de feedback pe care ni-l trimiți tu.",
        "Toate setările tale rămân pe telefon, dacă nu îți conectezi familia. Cu un contract dinamic, telefonul descarcă de la Bunny.net și fișierul de prețuri al zonei tale de preț.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Telefonul tău cere singur prognoza (date de la servicii meteo precum cel german, DWD). Ca la orice cerere pe internet, sursa meteo îți vede adresa IP.",
        "Prognoza ta e făcută pentru locul tău. Telefonul descarcă o regiune mare din fișierele noastre meteo de la Bunny.net și își alege singur locul tău. Așa nimeni nu află unde locuiești. Ca la orice cerere pe internet, Bunny.net îți vede adresa IP, dar nu și locul tău sau setările tale.",
        "Bright Sky e doar o rezervă: dacă propriile noastre fișiere meteo nu merg, un telefon cu Android cere vremea de la Bright Sky. Bright Sky primește atunci locul tău, rotunjit la o zonă de circa 10\u00A0km. Nu pe iPhone și iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Doar dacă îți conectezi familia.",
        "Atunci lista ta cu ce aparat ai pornit și când, plus setările casei tale (localitate, acoperiș, aparate, contract), trec criptate prin micul nostru script de la Bunny.net. Trece și ce aparat ai marcat azi ca Deja făcut. Asta nu contează niciodată ca economie.",
        "Noi nu le putem citi. Un membru al familiei preia setările tale doar cu un buton, niciodată de la sine.",
      ];
  @override
  String get privacyAllesLezen =>
      "Citește tot";
  @override
  String get beloftesKop =>
      "Promisiuni pe care le poți verifica";
  @override
  String get belofteAccount =>
      "Fără cont";
  @override
  String get belofteAccountCheck =>
      "Nu îți faci cont la noi și nu te autentifici niciodată la noi.";
  @override
  String get belofteTracking =>
      "Fără urmărire";
  @override
  String belofteTrackingCheck(String online) =>
      "În „$online” vezi ultimele cereri ale aplicației și unde au mers.";
  @override
  String get belofteData =>
      "Datele tale sunt ale tale";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: toate datele tale într-un singur fișier.";
  @override
  String get belofteSom =>
      "Fiecare economie are un calcul";
  @override
  String get belofteSomCheck =>
      "Atinge (i) de lângă o economie.";
  @override
  String get belofteOnafhankelijk =>
      "Independentă";
  @override
  String get belofteOnafhankelijkCheck =>
      "Niciun acord cu furnizorii de energie. Fără reclame, fără abonament.";
  @override
  String get helpVerbeterenTitel =>
      "Ajută la îmbunătățirea SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Trimite câteva cifre pe care le vezi mai întâi tu";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment nu are software de urmărire. Vrei să ajuți? Atunci trimite aceste cifre. Le vezi mai jos exact cum vor ajunge în e-mail. Nimic nu pleacă singur: e-mailul îl trimiți tu și poți șterge mai întâi ce vrei.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'aprox.\u00A0';
  @override
  String percent(Object n) => '$n%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Totul este gratuit pentru tine";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Nu ai panouri solare și plătești același preț toată ziua. Atunci nu e nimic de deblocat: totul în aplicație rămâne gratuit. Dacă adaugi panouri, ore ieftine sau prețuri orare, poți porni chiar tu de aici perioada de probă gratuită de ${_plural(dagen, one: "$dagen zi", few: "$dagen zile", other: "$dagen de zile")}."
      : "Nu ai panouri solare și plătești același preț toată ziua. Atunci nu e nimic de deblocat: totul în aplicație rămâne gratuit. Dacă adaugi panouri, ore ieftine sau prețuri orare, abia atunci începe perioada de probă gratuită de ${_plural(dagen, one: "$dagen zi", few: "$dagen zile", other: "$dagen de zile")}.";
  @override
  String get koopMens =>
      "Achiziția ta plătește prognozele meteo și ține aplicația fără reclame și fără cont SunMoment.";
  @override
  String get vergelijkEenUitleg =>
      "Plătești același preț toată ziua. Ai economisi bani cu un contract cu ore ieftine? Introdu prețurile unei oferte găsite de tine.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Prețul tău acum: $prijs pe kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Preț în orele ieftine, totul inclus";
  @override
  String get vergelijkDuur =>
      "Preț în orele scumpe, totul inclus";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Introdu mai întâi propriul preț pe kWh. Apoi aplicația poate compara.";
  @override
  String get vergelijkEenAltijd =>
      "Cu aceste prețuri, prețul tău este mereu mai mic.";
  @override
  String get vergelijkUrenAltijd =>
      "Cu aceste prețuri, un contract cu ore ieftine este mereu mai ieftin. Chiar și prețul lui în orele scumpe este mai mic decât prețul tău.";
  @override
  String vergelijkDrempel(int procent) =>
      "Orele ieftine economisesc bani doar dacă folosești peste ${percent(procent)} din curentul tău în orele ieftine.";
  @override
  String get vergelijkUurUitleg =>
      "Ai un contract cu prețuri orare. Compară ce ai plătit în medie cu un preț fix.";
  @override
  String get vergelijkGemiddeld =>
      "Plătit în medie pe kWh, totul inclus (de pe factură)";
  @override
  String get vergelijkVast =>
      "Preț fix pentru comparație, totul inclus";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Cu prețuri orare ai plătit cu aproximativ $verschil mai puțin pe kWh decât cu acest preț fix.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Acest preț fix este cu aproximativ $verschil pe kWh mai mic decât ce ai plătit cu prețuri orare.";
  @override
  String get vergelijkGelijk =>
      "Cu aceste prețuri costă cam la fel.";
  @override
  String get vergelijkZonderPrijzen =>
      "Completează ambele prețuri de mai sus, apoi aplicația compară.";
  @override
  String get vergelijkGrens =>
      "Aici contează doar prețul pe kWh. Taxele fixe lunare și reducerile nu sunt incluse; compară-le tu. Aplicația nu numește furnizori.";
  @override
  String get prijzenVeranderdTitel =>
      "S-au schimbat prețurile tale?";
  @override
  String get prijzenVeranderdTekst =>
      "Prețurile se pot schimba, de exemplu într-un an nou sau cu un contract nou. Uită-te pe ultima factură. Cu prețurile corecte, sumele din aplicație sunt corecte.";
  @override
  String get prijzenNakijken =>
      "Verifică prețurile";
  @override
  String get prijzenKloppen =>
      "Încă sunt corecte";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Regulile și sumele pentru țara ta au fost verificate ultima dată pe ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Curent și preț';
  @override
  String get zonnepanelenGeen =>
      'Panouri solare: niciunul';
  @override
  String get geenAuto =>
      'Fără mașină';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Mașină: $phases fază, $amps\u00A0A', few: 'Mașină: $phases faze, $amps\u00A0A', other: 'Mașină: $phases de faze, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 mașini';
  @override
  String get kwhPerBeurtVraag =>
      'Cât curent consumă o pornire?';
  @override
  String kwhStandaard(String v) =>
      'Nu știi? Lasă $v.';
  @override
  String get drogerSoortVraag =>
      'Ce fel de uscător ai?';
  @override
  String get drogerCondens =>
      'Uscător cu condensare sau cu evacuare';
  @override
  String get drogerWarmtepomp =>
      'Uscător cu pompă de căldură';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Un uscător cu pompă de căldură consumă mult mai puțin curent. Socotim cam $kwh pe pornire. E o estimare: dacă știi exact, schimbă mai jos.';
  @override
  String get stilleUrenUitleg =>
      'Aplicația nu planifică nicio pornire în aceste ore, nici dacă atunci curentul e cel mai ieftin. Util dacă ai vecini.';
  @override
  String get stilleUrenVan =>
      'De la';
  @override
  String get wakkerUrenTitel =>
      'La ce ore nu dormi?';
  @override
  String get stilleUren2Titel =>
      'Și o pauză de odihnă ziua';
  @override
  String get stilleUrenTot =>
      'Până la';
  @override
  String get resetTitel =>
      'O setare a fost readusă la valoarea inițială';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'La pornire, aplicația nu a putut citi o setare. E din nou ca la început. Verifică în Setări dacă totul e în regulă.' : 'La pornire, aplicația nu a putut citi o setare din „$groep”. E din nou ca la început. Verifică acolo în Setări dacă totul e în regulă.';
  // r4-c
  @override
  String get crashKaartTitel => 'Ceva nu a mers bine';
  @override
  String get crashKaartTekst =>
      'Vrei să trimiți un raport? Mai întâi vezi ce conține. Nimic nu se trimite singur.';
  @override
  String get crashKaartKnop => 'Vezi raportul';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Azi nu';
  @override
  String get vandaagNietAlle => 'Toate: azi nu';
  @override
  String get alGedaanNietOpZon => 'Deja făcut (nu pe soare)';
  @override
  String get alGedaanTeltNiet => 'Deja făcut, nu pe soare. Nu se socotește ca economie.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: azi nu sau deja făcut';
  @override
  String drogerMorgen(String tijd) => 'Mâine la $tijd uscătorul încape în orele cu soare.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'Iarna: duminică seara, cea mai bună zi de spălat rufe din săptămână, dacă există. Iar într-o zi însorită, o notificare dimineața.';
  @override
  String get meldingAvondSub =>
      'Seara dinaintea unei zile însorite: ce pregătești pentru mâine.';
  @override
  String meldingGemist(int n) =>
      'Notificarea de dimineață a lipsit ${_plural(n, one: 'o dată', few: 'de $n ori', other: 'de $n de ori')} în ultimele zile. Adesea telefonul oprește aplicația ca să economisească bateria.';
  @override
  String get balkUitlegKnop => 'Ce înseamnă barele?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Soare și temperatură';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Azi, cel mai mult soare între $from și $to.'
          : 'Mâine, cel mai mult soare între $from și $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Azi, puțin soare.' : 'Mâine, puțin soare.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Până la $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'până la $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Întinzi rufele afară? Soarele și căldura ajută. Aplicația nu știe dacă va ploua.';
  @override
  String somInJaar(int jaar, String som) => 'În $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Datele tale într-un singur fișier';
  @override
  String get verhuisUitleg =>
      'Pune setările și jurnalul într-un singur fișier. Trimite-l ție, de exemplu pe e-mail sau în cloud. Apoi deschide-l aici pe telefonul nou. Fișierul este și o copie a datelor tale pe care o poți citi.\n\nÎn fișier este localitatea ta, așa că trimite-l doar ție. Cheia familiei nu este în el: conectează din nou telefonul nou. Achiziția ți-o recuperezi cu butonul „$herstelKnop” din $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Creează și trimite fișierul';
  @override
  String get verhuisOpenen =>
      'Deschide fișierul';
  @override
  String get verhuisVervangVraag =>
      'Muți datele aici?';
  @override
  String get verhuisOverzetten =>
      'Mută';
  @override
  String get verhuisKlaar =>
      'Gata: datele tale sunt acum pe acest telefon.';
  @override
  String get verhuisFoutGeenBestand =>
      'Acesta nu este un fișier SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Fișierul vine dintr-o versiune mai nouă de SunMoment. Actualizează mai întâi aplicația.';
  @override
  String get verhuisFoutKapot =>
      'Fișierul este deteriorat. Alege alt fișier SunMoment, de exemplu o copie de rezervă mai veche, sau creează un fișier nou.';
  @override
  String get verhuisGeenDeelscherm =>
      'Distribuirea nu merge pe acest telefon.';
  @override
  String get verhuisHuizenOntbreken =>
      "Atenție: în acest fișier este doar locuința în uz.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: datele mele';
  @override
  String get verhuisNotitie =>
      'Setările și jurnalul tău din SunMoment. Deschide SunMoment pe telefonul nou și atinge „$alElders → $verhuisStart” pe primul ecran. Sau mai târziu: $instellingen → $grpApp → $jeGegevens. Conține localitatea ta: trimite-l doar ție.';
  @override
  String get verhuisStart =>
      'Telefon nou sau o copie de rezervă? Recuperează-ți datele';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Umbră pe panoul de balcon?'
      : 'Umbră pe acoperiș?';
  @override
  String get schaduwUitleg =>
      'Este un copac sau o casă în fața soarelui? Alege până la ce oră sau de la ce oră panourile sunt la umbră. În acele ore aplicația socotește doar lumina cerului, nu soarele direct. Umbra se mută cu anotimpurile, deci este o estimare.';
  @override
  String get schaduwTot =>
      'Umbră până pe la';
  @override
  String get schaduwVanaf =>
      'Umbră de pe la';
  @override
  String get schaduwGeen =>
      'Deloc';
  @override
  String ampSpoken(int amps) => _plural(amps, one: '$amps amper', few: '$amps amperi', other: '$amps de amperi');
  @override
  String kwhSpoken(int kwh) => _plural(kwh, one: '$kwh kilowatt-oră', few: '$kwh kilowați-oră', other: '$kwh de kilowați-oră');
  @override
  String get autoKlaarVraag =>
      'La ce oră trebuie să fie mașina încărcată?';
  @override
  String get autoKwhVraag =>
      'Cât încarci de obicei?';
  @override
  String get autoKwhUitleg =>
      'Cam câți kWh adaugă în baterie o încărcare obișnuită. Multe mașini și stații de încărcare arată asta după încărcare. Dacă nu știi, aplicația îți arată tot intervalul ieftin.';
  @override
  String get autoKwhWeetNiet =>
      'Nu știu';
  @override
  String get autoKwhAnders =>
      "Altă cantitate";
  @override
  String get autoZelfZetten =>
      'Aplicația nu pornește singură încărcarea. Setează ora în aplicația mașinii sau pe stația de încărcare.';
  @override
  String get autoTijdMaaktNietUit =>
      "Mașină: prețurile aproape nu diferă de la o oră la alta. Ora (aproape) nu schimbă factura.";
  @override
  String get autoPrijzenNogNiet =>
      "Mașină: prețurile pe oră până la ora la care mașina trebuie să fie încărcată nu au apărut încă. De obicei apar în cursul după-amiezii sau al serii.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Setările și jurnalul de pe acest telefon vor fi înlocuite cu cele din fișier.'
      : 'Setările și jurnalul de pe acest telefon vor fi înlocuite cu cele din fișierul din ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Ceilalți din casă vor observa: pornirile de pe acest telefon vor fi înlocuite.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Se înlocuiește doar locuința $naam. Celelalte locuințe ale tale rămân cum sunt.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "Celelalte locuințe din fișier nu se adaugă: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "Celelalte locuințe din fișier se adaugă: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Mașină: încarc-o de la $from la $to. Atunci curentul e cel mai ieftin.'
          : 'Mașină: încarc-o de la $from la $to ($kwh\u00A0kWh). Atunci curentul e cel mai ieftin.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Mașină: până la $to curentul e la fel de ieftin la orice oră. Încarc-o când îți convine.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Mașină: încarc-o de la $from la $to ($kwh\u00A0kWh). Doar orele ieftine nu ajung pentru asta.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Mașină: până la $to nu e timp destul pentru $kwh\u00A0kWh. Încarc-o de la $from la $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'În acest timp încap cam $fits\u00A0kWh. Vrei mai mult? În $waar, pune mai târziu ora la care mașina trebuie să fie încărcată.';
  // top10-c
  @override
  String get feedbackZin =>
      'Fraza aceasta e greșită';
  @override
  String get feedbackZinUitleg =>
      'E în aplicație o frază greșită sau care sună ciudat? Copiaz-o mai jos și scrie cum ar fi mai bine. Trimitem și limba ta, și numele ultimelor ecrane; le vezi mai jos.';
  @override
  String get feedbackZinSjabloon =>
      'Fraza din aplicație:\n\nAșa e mai bine:\n';
  @override
  String get maandDelenTip =>
      'Distribuie ca imagine';
  @override
  String get deelPlaatjeUitleg =>
      'Aceasta e imaginea pe care o distribui. Nu are nume și nici localitate.';
  @override
  String get deelOpPlay =>
      'SunMoment · pe Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · în App Store';
  @override
  String get weerdataKortZonder =>
      'Vreme: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'De ${weekdagLang(weekday)} bateria ta va fi la limită.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'De ${weekdagLang(weekday)} bateria ta va fi la limită. Cea mai bună zi pentru rufe înainte de asta: ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Un kWh costă atunci $at, la o oră obișnuită $normal. Nu e mai ieftin, deci aplicația nu numără aici nicio economie.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Iarna: puțin soare';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Kitul tău solar de balcon primește puțin soare până pe la ${maandNaam(maand)}. Într-o zi însorită vezi totuși aici cel mai bun moment.'
      : 'Panourile tale primesc puțin soare până pe la ${maandNaam(maand)}. Într-o zi însorită vezi totuși aici cel mai bun moment.';
  @override
  String netTip(String van, String tot) =>
      "Bine pentru rețea: între $van și $tot folosește cât mai puțin curent. Lumina, televizorul și laptopul nu sunt o problemă.";
  @override
  String get netTipBron =>
      'Sursa: guvernul Țărilor de Jos (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Se deschide în browser';
  @override
  String get nieuwTitel =>
      'Ce e nou';
  @override
  String get nieuwTekst =>
      "Acum poți conecta contorul, invertorul sau bateria de acasă, de obicei în propria rețea wifi. Așa vezi ce se întâmplă cu adevărat acum, și în grafice la „$meerKnop”.";
  @override
  String get onlineTitel =>
      'Ce a făcut aplicația online?';
  @override
  String get onlineUitleg =>
      'Ultimele 50 de ori când aplicația a luat sau a trimis ceva pe internet. Lista rămâne pe telefonul tău. Scrie „Nereușit”? E normal dacă un timp n-ai avut internet. Aplicația încearcă din nou mai târziu. Bunny.net și Bright Sky sunt serverele de unde aplicația ia vremea și prețurile. Nu sunt în această listă: cumpărăturile, bacșișul și evaluările. De ele se ocupă singur telefonul, cu Google Play sau App Store.';
  @override
  String get onlineLeeg =>
      'Nimic deocamdată.';
  @override
  String get onlineWissen =>
      "Golește lista";
  @override
  String get onlineVaakGelezen =>
      "Ce citește aplicația online în fiecare minut, de exemplu un aparat prin internet, apare aici doar ultimele 10 ori.";
  @override
  String get onlineWeerBestanden =>
      'Vremea (fișiere meteo proprii, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Vremea (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Prețul energiei (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Tarif de rețea (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Trimis: o zonă mare în jurul localității tale (cam cât o țară). Nu locul unde stai.';
  @override
  String get onlineStuurtPlaats =>
      'Trimis: localitatea ta, rotunjită la circa 10\u00A0km, și data';
  @override
  String get onlineStuurtZone =>
      'Trimis: zona ta de preț și data';
  @override
  String get onlineStuurtNetbedrijf =>
      'Trimis: operatorul tău de rețea';
  @override
  String get onlineStuurtNiets =>
      'Trimis: nimic despre tine';
  @override
  String get onlineStuurtHuis =>
      'Trimis: câte un cod aleatoriu pentru familia ta și pentru acest telefon (nu numărul tău de telefon), plus un număr de control. Restul este criptat.';
  @override
  String get onlineGelukt =>
      'Reușit';
  @override
  String get onlineNietNieuw =>
      'Reușit, nimic nou';
  @override
  String get onlineMislukt =>
      'Nereușit';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Costuri pe kWh livrat în rețea';
  @override
  String get tariefKostenVraag =>
      'Cât plătești pentru fiecare kWh livrat în rețea? Dacă nu plătești nimic, lasă gol.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'E mai mult decât prețul tău la curent. Te referi la $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Cât timp ai compensare, fiecare kWh folosit de tine economisește costurile pentru energia livrată: cam $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Cât timp ai compensare, ora potrivită economisește puțin. Plătești costuri pentru energia livrată în rețea? Completează-le la „Prețul tău la curent”.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Cu tariful tău, fiecare kWh folosit de tine economisește acum $now (costuri pentru energia livrată), iar din $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Cu tariful tău: curentul cumpărat costă $prijs pe kWh, cel dat în rețea aduce $terug și costă $kosten. Fiecare kWh folosit de tine economisește deci $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Cât timp ai compensare, ce livrezi în rețea se scade din ce consumi. Dar costurile le plătești pentru tot ce livrezi. Fiecare kWh folosit de tine economisește deci $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Costuri pentru energia livrată în rețea: suma completată de tine, de pe factura anuală sau din lista de prețuri.';
  @override
  String get waarom =>
      'De ce?';
  @override
  String get waaromMoment =>
      'De ce această oră?';
  @override
  String waaromVan(String naam) =>
      '$naam: de ce această oră?';
  @override
  String get zoRekenenWe =>
      'Cum calculăm';
  @override
  String get bronnenKop =>
      'Surse';
  @override
  String get weerBronHint => 'Arată sursa vremii';
  @override
  String get alleBronnen =>
      'Toate sursele';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'La o oră obișnuită (pornire între $van și $tot) este în medie ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Aplicația compară orele de pornire din jumătate în jumătate de oră și o alege pe cea la care soarele acoperă cel mai mult.';
  @override
  String get regelNaWas =>
      'Uscătorul pornește doar după ce mașina de spălat a terminat.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Nu mai încape în partea cea mai însorită a zilei. După aceea soarele mai acoperă ${approxPercent(pct)}; de la ${percent(min)} aplicația o planifică oricum.';
  @override
  String get regelNaElkaar =>
      'Două aparate nu încălzesc niciodată în același timp: următorul pornește după ce precedentul a încălzit.';
  @override
  String regelTimerPast(String uren) =>
      'Temporizatorul tău ajunge cel mult $uren înainte; această oră intră.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Temporizatorul tău ajunge cel mult $uren înainte. De aceea îl setezi de la $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Ai spus că ziua e cineva acasă.'
      : 'Ai spus că ziua nu e nimeni acasă. Atunci temporizatorul pornește programul, iar uscătorul merge doar când e cineva acasă.';
  @override
  String regelThuiskomst(String tijd) =>
      'Ajungi acasă pe la $tijd: atunci programul tocmai s-a terminat.';
  @override
  String get regelOffGrid =>
      'Off-grid: aplicația planifică doar ce suportă bateria și invertorul tău.';
  @override
  String waaromSchatting(String tijd) =>
      'Estimare din prognoza meteo de la $tijd. Cu cât mai departe, cu atât mai nesigur.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'La cel mai bun moment, panourile tale dau doar cu ${approxKwh(kwh)} mai mult soare propriu decât la o oră obișnuită. Sub $grens\u00A0kWh aplicația nu dă o oră.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag o spălare poate primi ${approxKwh(kwhDag)} de soare propriu, ${isToday ? 'azi' : 'mâine'} ${approxKwh(kwhNu)}. Aplicația spune „păstrează” doar dacă o zi următoare dă cu cel puțin $grens\u00A0kWh mai mult.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Cu tariful tău: curentul cumpărat costă $prijs pe kWh, cel dat în rețea aduce $terug. Fiecare kWh folosit de tine economisește deci $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Nu ți-ai introdus tariful. Aplicația folosește estimarea pentru țara ta: un kWh folosit de tine economisește $bereik. Luăm valoarea de jos: $laag.';
  @override
  String get bronSchatting =>
      'Estimare pentru țara ta: cercetarea proprie SunMoment despre prețul curentului și plata pentru energia dată în rețea (octombrie–noiembrie 2026).';
  @override
  String get somNietGeteld =>
      'Nu se socotesc nici restul consumului tău, nici ce face o baterie de casă.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Contează doar pornirile marcate cu „$aan” sau „$timer”.';
  @override
  String somBeurten(int n, String kwh) =>
      '${_porniri(n)}: în total ${approxKwh(kwh)} de soare propriu în plus.';
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Oră obișnuită ($van–$tot): în medie $prijs pe kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Obiceiul tău ($uren): în medie $prijs pe kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam la ora planificată: în medie $prijs pe kWh.';
  @override
  String get somPrijzenEigen =>
      'Prețuri: cele introduse de tine.';
  @override
  String somPrijzenVast(String bron) =>
      'Prețuri: prețurile fixe ale acestor ore ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Azi" : "Mâine"} între $van și $tot prețul ar putea fi negativ. E o estimare, deci nu e sigur. Ce trebuie oricum să meargă, pornește atunci.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Prețul ar putea fi negativ acum, până la $tot. E o estimare, deci nu e sigur. Ce trebuie oricum să meargă, pornește acum.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Între $van și $tot prețul ar putea fi negativ: curentul livrat în rețea te-ar putea costa bani. Atunci folosește-l tu cât mai mult.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Preț estimat în timpul programului: în medie $prijs pe kWh, probabil între $lo și $hi. La o oră obișnuită ($van–$tot) în acea zi: în medie $gewoon. O estimare, nu prețul bursei.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Prețul bursei în timpul programului: în medie $prijs pe kWh. La o oră obișnuită ($van–$tot) în acea zi: în medie $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Cu tariful de rețea al operatorului tău de rețea, fără taxe și adaosul furnizorului.'
      : 'Fără taxe, tarife de rețea și adaosul furnizorului.';
  @override
  String regelWakker(String van, String tot) =>
      'Ce pornești manual, precum și uscătorul, aplicația planifică doar între $van și $tot.';
  @override
  String get regelGoedkoopst =>
      'Aplicația alege cea mai ieftină oră încă posibilă.';
  @override
  String get somGoedkoopBeurt =>
      'La fiecare pornire ne uităm la diferența de preț: prețul de comparație minus prețul din acel moment. Diferența aceasta înmulțită cu kWh ai pornirii e economia ta. Socotim cu prețurile tale din momentul în care ai marcat-o.';
  @override
  String get somTip =>
      'Pe sfat: kWh din sursă × prețul tău.';
  @override
  String somMetUren(String som) =>
      'Cu orele tale ieftine: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Cu un singur preț: $som';
  @override
  String somOpZon(String som) =>
      'Pe soare propriu: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Ore ieftine și sfaturi: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Soare: ${approxKwh(zon)}. Consum fix: ${approxKwh(vast)}. Porniri planificate: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Baterie: ${approxKwh(begin)} la începutul zilei, ${approxKwh(eind)} la sfârșit.';
  @override
  String ogSomKrap(String reserve) =>
      'La limită înseamnă: la sfârșitul zilei bateria e sub ${approxKwh(reserve)} sau se golește. Atât păstrează aplicația ca rezervă.';
  @override
  String get taalLandWijzig => 'Schimbă';
  @override
  String get beveiligingMail =>
      'Problemă de securitate? Scrie-ne un e-mail.';
  @override
  String get meldingAanzetten => 'Activează';
  @override
  String get urenOntbreken =>
      'Alege ce ore sunt mai ieftine. Până atunci, aplicația calculează cu un singur preț.';
  @override
  String urenVerlopen(String naam) =>
      'Aplicația nu este sigură că orele tale ($naam) mai sunt corecte. Actualizează aplicația sau completează chiar tu orele ieftine. Până atunci, aplicația calculează cu un singur preț.';
  @override
  String get urenKiezen =>
      'Alege orele ieftine';
  @override
  String get uurprijzenNogNiet =>
      "Prețurile pe oră pentru această zi nu au venit încă. Cele pentru mâine apar de obicei în cursul după-amiezii sau al serii.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Nu există conexiune, așa că prețurile pe oră pentru această zi nu au venit.";
  @override
  String dektMetZon(int pct) => 'Soarele acoperă ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} soare';
  @override
  String morgenTijd(String tijd) => 'mâine $tijd';
  @override
  String startMorgenRond(String tijd) => 'Pornește mâine pe la $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Operatorul tău de rețea e în estul Danemarcei (DK2), localitatea ta în vest (DK1). Aplicația folosește prețurile operatorului tău de rețea.'
      : 'Operatorul tău de rețea e în vestul Danemarcei (DK1), localitatea ta în est (DK2). Aplicația folosește prețurile operatorului tău de rețea.';
  @override
  String get teWeinigZonKort =>
      'Panourile tale produc prea puțin curent pentru aparatele tale.';
  @override
  String get huisOnder16 =>
      'Ai sub 16 ani? Atunci întreabă mai întâi un părinte.';
  @override
  String get huisQrUitleg =>
      'Telefoanele sunt unul lângă altul? Scanează acest cod cu celălalt telefon: $huisHebCode, apoi $huisScan.';
  @override
  String get huisQrLabel =>
      'Codul ca cod QR. Scanează-l cu celălalt telefon';
  @override
  String get huisScan =>
      'Scanează codul';
  @override
  String get huisScanUitleg =>
      'Îndreaptă camera spre codul QR de pe celălalt telefon.';
  @override
  String get huisGeenCamera =>
      'Camera nu funcționează aici. Lipește sau scrie codul.';
  @override
  String get kwhWatIs =>
      'Ce este kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh este o cantitate de curent. Aplicația socotește o spălare ca aproximativ $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Cu cât bara e mai lungă, cu atât e mai mult soare în ziua aceea.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Panourile tale produc ${isToday ? 'azi' : 'mâine'} prea puțin curent pentru aparatele tale. Pornește-le când îți convine.';
  @override
  String get zonVergelijk =>
      clockTexts('Comparat cu un moment obișnuit între 07:00 și 22:00: doar curentul în plus de la propriul soare contează ca economie.');
  @override
  String get checkMeldingKlaar => 'Următoarea notificare e programată';
  @override
  String get checkMeldingGeen =>
      'Acum nu e programată nicio notificare. E normal când nu urmează un moment bun sau când nu e una dintre zilele tale cu notificare.';
  @override
  String get checkGeplandGeenPanelen =>
      'Nicio notificare de dimineață programată. E normal când azi nu mai vine niciun moment ieftin sau când azi nu e una dintre zilele tale cu notificare.';
  @override
  String proefStartKort(int dagen) =>
      "Perioada de probă începe când atingi butonul și durează ${_plural(dagen, one: '$dagen zi', few: '$dagen zile', other: '$dagen de zile')}.";
  @override
  String get plaatsVraag =>
      'Unde locuiești?';
  @override
  String get apparatenVraag =>
      'Ce aparate folosești?';
  @override
  String get meldingGoedkoop =>
      'Trimite-mi o notificare despre orele ieftine';
  @override
  String get ogOpHetNet =>
      'Conectat la rețea';
  @override
  String get koopGeeftJe =>
      'Cumperi o dată și primești:';
  @override
  String get netbedrijfGeen =>
      'Niciun operator de rețea cu acest nume.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Comparat cu obiceiul tău: prețul mediu între $uren în acea zi.';
  @override
  String planScheeltGewoonte(String money) =>
      'Comparat cu obiceiul tău, acest plan îți economisește cam $money';
  @override
  String get netbedrijfVraag =>
      'Operatorul tău de rețea';
  @override
  String get netbedrijfHint =>
      'Numele e pe factura ta.';
  @override
  String get netbedrijfZoek =>
      'Caută';
  @override
  String get netbedrijfNietGeladen =>
      'Lista nu a putut fi încărcată. Verifică conexiunea la internet și încearcă din nou.';
  @override
  String get contractCheckTitel =>
      'Ți se potrivește contractul?';
  @override
  String get contractCheckKanNiet =>
      'Ți se potrivește contractul? Pentru acest contract aplicația nu poate calcula încă asta.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Porniri luna trecută: $beurten. Cu orele tale ieftine au costat ${approx(eigen)}, cu un singur preț ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Porniri din $sinds: $beurten. Cu orele tale ieftine au costat ${approx(eigen)}, cu un singur preț ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Porniri luna trecută: $beurten din $nodig. Verificarea contractului apare de la $nodig porniri.';
  @override
  String get contractCheckPast =>
      'Pentru aceste aparate, contractul ți se potrivește.';
  @override
  String get contractCheckNiet =>
      'Pentru aceste aparate, un singur preț ar fi ieșit mai ieftin.';
  @override
  String get contractCheckScope =>
      'Doar pentru mașina de spălat rufe, mașina de spălat vase și uscătorul de rufe. Restul curentului tău nu se ia în calcul.';
  @override
  String get prijsEenVergelijk =>
      'Un singur preț toată ziua (pentru comparație)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Notificare când se ieftinește';
  @override
  String get nuGoedkoopUitleg =>
      'Când încep orele ieftine și încă nu ai marcat că aparatul tău merge.';
  @override
  String get nuGoedkoopTitel =>
      'Acum e ieftin';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Moment bun pentru: $apparaten. Ieftin până la $tot.';
  @override
  String proefStartTitel(int dagen) =>
      "Încearcă SunMoment gratuit ${_plural(dagen, one: '$dagen zi', few: '$dagen zile', other: '$dagen de zile')}";
  @override
  String proefStartUitleg(int dagen) =>
      "Perioada de probă începe când atingi butonul și durează ${_plural(dagen, one: '$dagen zi', few: '$dagen zile', other: '$dagen de zile')}. După aceea rămâne gratuit doar cel mai însorit moment de azi.";
  @override
  String get proefStartDicht =>
      'După perioada de probă, acestea se blochează până când cumperi:';
  @override
  String proefStartPrijs(String prijs) =>
      'Versiunea completă costă $prijs, o singură dată. Fără abonament.';
  @override
  String proefStartKnop(int dagen) =>
      "Încearcă gratuit ${_plural(dagen, one: '$dagen zi', few: '$dagen zile', other: '$dagen de zile')}";
  @override
  String proefGestart(int dagen) =>
      "Perioada de probă a început: totul e disponibil timp de ${_plural(dagen, one: '$dagen zi', few: '$dagen zile', other: '$dagen de zile')}.";
  @override
  String proefUitlegVast(int dagen) =>
      "Perioada de probă durează ${_plural(dagen, one: '$dagen zi', few: '$dagen zile', other: '$dagen de zile')} din ziua în care ai pornit-o.";
  @override
  String get winkelWegIos =>
      'App Store nu poate fi accesat acum. Deschide App Store, verifică dacă contul tău e conectat și încearcă din nou.';
  @override
  String get geenAankoopIos =>
      'Nu s-a găsit nicio achiziție în acest cont Apple.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Ultima actualizare automată: $tijd. Deschide SunMoment din când în când, ca notificările să rămână corecte.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'Notificarea de la $tijd nu a venit încă.';
  @override
  String get hulpIntroIos =>
      'Așa notificările continuă să vină:';
  @override
  List<String> get hulpStappenIos => const [
        'Deschide SunMoment din când în când. Atunci aplicația pregătește notificările pentru zilele următoare.',
        'Verifică dacă notificările sunt pornite: Configurări → Notificări → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Pornește Reîmprospătarea în fundal: Configurări → General → Reîmprospătare în fundal → SunMoment. Modul Consum redus o oprește temporar.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Ține apăsat pe un loc gol de pe ecranul principal. Apoi adaugă widgetul SunMoment.';
  @override
  String get vooruitTitel =>
      'Poate soare azi';
  @override
  String get vooruitTekst =>
      'Prognoza meteo e veche. Deschide SunMoment și vezi planul de azi.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'În perioada ta de probă: ${[
        if (beurten > 0) _porniri(beurten),
        if (tips > 0)
          _plural(tips,
              one: '$tips sfat', few: '$tips sfaturi', other: '$tips de sfaturi'),
      ].join(' și ')}, ${approxKwh(kwh)} consumați${geld == null ? '' : '. Asta ți-a economisit aproximativ $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Încă $approxPrefix${_porniri(beurten)} și ai recuperat $prijs.';
  @override
  String proefAlTerug(String prijs) =>
      'Conform estimării, e deja mai mult decât prețul SunMoment ($prijs).';
  @override
  String get terugverdiendTitel =>
      'SunMoment și-a scos banii (estimare)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'De când ai început, te-a ajutat să economisești ${approx(bespaard)}. SunMoment a costat $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Cum funcționează: aplicația alege zilele cele mai însorite, cam 2 sau 3 pe săptămână, ${timer ? 'și îți spune la câte ore pui temporizatorul' : 'și îți spune la ce oră pornești aparatul'}. Zi gri? Atunci îți spune dacă merită să aștepți.${knop ? ' Atinge „${timer ? timerGezet : gedaan}” când o faci; altceva nu trebuie să ții minte.' : ''}'
      : 'Cum funcționează: în fiecare zi vezi ce poți face azi ca să economisești. Atinge butonul când o faci: așa aplicația numără cât economisești.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Mai ieftin azi' : 'Mai ieftin mâine'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Ora nu contează';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Bateria diseară: ${approxPercent(pct)}' : 'Bateria mâine seară: ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'La prețul tău la curent, ora nu contează. De aceea aplicația nu trimite notificări.';
  @override
  String get ritmeElkeDag => 'În fiecare zi';
  @override
  String get panelenOngeveer => 'Cam câte panouri?';
  @override
  String panelenGeschat(String panelen) =>
      'Atunci aplicația calculează cu $panelen. Planul este o estimare.';
  @override
  String get meerDetails => 'Mai multe detalii';
  @override
  String get meesteZon => 'cel mai mult soare';
  @override
  String get panelenVraag =>
      'Ai panouri solare?';
  @override
  String get contractVraag =>
      'Cum plătești curentul?';
  @override
  String get contractEen =>
      'Același preț toată ziua';
  @override
  String get contractVast =>
      'Mai ieftin la ore fixe';
  @override
  String get contractUur =>
      'Alt preț în fiecare oră sau sfert de oră';
  @override
  String get contractHint =>
      'Uită-te pe factură. Două sau mai multe prețuri diferite pe kWh: mai ieftin la ore fixe. Un preț, sau de două ori același preț: același preț toată ziua.';
  @override
  String get contractDk =>
      clockTexts('Aproape fiecare operator de rețea cere mai mult între 17:00 și 21:00. Aplicația ține cont de asta.');
  @override
  String get contractUurGeen =>
      "Aplicația nu poate arăta prețurile orare pentru zona ta. Uită-te în aplicația furnizorului tău.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Deocamdată aplicația nu mai arată aici prețurile orare: nu mai avem voie să folosim aceste prețuri. Uită-te în aplicația furnizorului tău.";
  @override
  String get welkeUren =>
      'Care ore sunt mai ieftine?';
  @override
  String get eigenUren =>
      'Orele mele';
  @override
  String get goedkoopVan =>
      'Ieftin de la';
  @override
  String get goedkoopTot =>
      'până la';
  @override
  String get weekendGoedkoop =>
      'Ieftin tot weekendul';
  @override
  String get extraBlok =>
      'Încă un interval ieftin';
  @override
  String get weekendEigenUren =>
      'Alte ore ieftine în weekend';
  @override
  String get seizoenEigenUren =>
      'Alte ore ieftine vara sau iarna';
  @override
  String get seizoenUitleg =>
      'Alege lunile cu alte ore. În celelalte luni se aplică orele de mai sus.';
  @override
  String get seizoenMaanden =>
      'În ce luni?';
  @override
  String get seizoenGeenMaand =>
      'Alege cel puțin o lună. Fără o lună, aceste ore nu se aplică niciodată.';
  @override
  String get seizoenWeekendVoorrang =>
      'În weekend se aplică ce ai ales pentru weekend, și în aceste luni.';
  @override
  String get nlVoorstel =>
      'De obicei e așa. În unele regiuni e altfel: uită-te în contract.';
  @override
  String get prijzenVraag =>
      'Cât costă un kWh? Poți lăsa gol.';
  @override
  String get bandLaag =>
      'Gratuit sau foarte ieftin';
  @override
  String get bandDal =>
      'Ore ieftine';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "O parte din program rulează în orele ieftine ($tijd).";
  @override
  String get bandMidden =>
      'Ore obișnuite';
  @override
  String get bandPiek =>
      'Ore scumpe';
  @override
  String get prijsPerKwh =>
      'Preț pe kWh';
  @override
  String get geenGoedkoopMoment =>
      'Azi nu mai încape niciun moment ieftin.';
  @override
  String get heleDagGoedkoop =>
      'Azi se aplică toată ziua tariful tău redus. Ora nu contează.';
  @override
  String get eenPrijs =>
      'Plătești același preț toată ziua. Atunci ora nu contează.';
  @override
  String get prijsUitnodiging =>
      'Completează prețurile și vezi cât economisești.';
  @override
  String get prijzenInvullen =>
      'Completează prețurile';
  @override
  String get goedkoopTitel =>
      'Ore ieftine și sfaturi';
  @override
  String get goedkoopUitleg =>
      clockTexts('Comparat cu prețul mediu între 07:00 și 22:00 în acea zi.');
  @override
  String get tipKop =>
      'Sfat';
  @override
  String get tipWas30 =>
      'Spală la 30\u00A0°C în loc de 40\u00A0°C. Așa consumi doar o treime până la jumătate din curent.';
  @override
  String get tipWasEco =>
      'Alege programul eco 40-60. Folosește în medie cu 25% mai puțin curent decât bumbacul.';
  @override
  String get tipWasVol =>
      'Spală mereu cu tamburul plin.';
  @override
  String get tipVaatEco =>
      'Pune mașina de spălat vase pe eco. Economisește peste 25% curent.';
  @override
  String get tipVaatVol =>
      'Pornește mașina de spălat vase doar când e complet plină. Așa merge mai rar: mereu plină în loc de trei sferturi plină economisește aproape 20% curent.';
  @override
  String get tipVoorspoelen =>
      'Nu clăti vasele înainte cu apă caldă.';
  @override
  String get tipLijn =>
      'Azi e soare. Întinde rufele afară în loc să folosești uscătorul.';
  @override
  String get tipWarmtepomp =>
      'Un uscător cu pompă de căldură folosește cu aproximativ 70% mai puțin curent decât unul obișnuit.';
  @override
  String get doeIk =>
      'Fac asta';
  @override
  String get nietVoorMij =>
      'Nu e pentru mine';
  @override
  String get tipGeteld =>
      'Numărat';
  @override
  String contractHintLand(String naam) =>
      'Pe factură se numește: $naam.';
  @override
  String bron(String b) =>
      'Sursă: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} în orele ieftine';
  @override
  String tipScheelt(String x) =>
      'Economisește ${approx(x)} de fiecare dată.';
  @override
  String goedkoopWeek(int n) =>
      'Săptămâna aceasta $n× în orele ieftine';
  @override
  String tipsAantal(int n) =>
      'Sfaturi urmate: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Ieftin: $uren${weekend ? ', tot weekendul' : ''}${zondag ? ', toată duminica' : ''}${feestdagen ? ' și în sărbătorile legale' : ''}';
  @override
  String get huisNieuweCode =>
      'Creează un cod nou de conectare';
  @override
  String get huisNieuweCodeVraag =>
      'Fă asta dacă cineva are codul și nu ar trebui să-ți vadă pornirile, de exemplu pe un telefon vechi. Apoi acest telefon folosește doar codul nou. Roagă-i pe ceilalți din familie să introducă repede o dată codul nou: până atunci, cine are codul vechi poate vedea în continuare ce partajează ei.';
  @override
  String get huisNieuweCodeKnop =>
      'Creează cod nou';
  @override
  String get huisNieuweCodeGemaakt =>
      'Cod nou creat. Trimite-l celorlalți din familie.';
  @override
  String get huisVerhuisd =>
      'Cineva din familia ta a creat un cod nou. Cere codul nou și introdu-l mai jos.';
  @override
  String get huisOpnieuwKoppelen =>
      'După restaurarea unei copii de rezervă, acest telefon nu mai este conectat. Conectează-l din nou.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Notificare programată la $tijd.',
        DayNote.sent => 'Notificare trimisă la $tijd.',
        DayNote.heldBack => 'Notificarea de la $tijd nu a venit încă: Android o reține.',
        DayNote.off => 'Nicio notificare: notificarea de dimineață este oprită.',
        DayNote.quiet => 'Nicio notificare: notificările sunt în pauză.',
        DayNote.noForecast => 'Nicio notificare: nu exista încă prognoză.',
        DayNote.trialOver => 'Nicio notificare: perioada de probă s-a încheiat.',
        DayNote.trialNotStarted => 'Nicio notificare: perioada de probă nu a început încă.',
        DayNote.otherZone => 'Nicio notificare: telefonul era în alt fus orar.',
        DayNote.noGoodMoment => 'Nicio notificare: niciun moment bun cu soare.',
        DayNote.rhythm => 'Nicio notificare: nu este una dintre cele mai însorite zile ale tale.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Nicio notificare: același soare ca în zilele dinainte, pentru care ai primit deja una.',
        DayNote.notRun => 'Nicio notificare: aplicația nu a apucat să planifice.',
      };
  @override
  String get meldingPerDag => 'Pe zile';
  @override
  String get checkAllesGoed => 'Pe acest telefon totul este pregătit pentru notificare.';
  @override
  String get fixMeldingen => 'Pornește notificările';
  @override
  String get fixBatterij => 'Deschide setarea bateriei';
  @override
  String fixUitleg(String merk) => 'Ajutor pentru $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} din propria energie solară';
  @override
  String planScheelt(String money) => 'Acest plan îți economisește cam $money';
  @override
  String get overzichtTitel =>
      "Economia ta";
  @override
  String get dezeWeek => 'Săptămâna asta';
  @override
  String get dezeMaand => 'Luna asta';
  @override
  String get sindsBegin => 'De la început';
  @override
  String waardVanaf(String money, int year) =>
      'Când se termină compensarea ($year), aceeași cantitate de soare propriu valorează ${approx(money)}. Ce faci până atunci intră încă la compensare.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Estimare: cât folosește cam fiecare pornire. Bani: curentul în plus de la propriul soare, înmulțit cu cât valorează în plus un kWh din el față de unul dat în rețea.'
      : 'Estimare: cât folosește cam fiecare pornire.';
  @override
  String get overzichtSamen =>
      'Săptămâna și luna numără toată familia. De la început: doar pornirile tale.';
  @override
  String get voorwaarden => 'Termeni și condiții';
  @override
  String get koopGeldTerug =>
      "Nu îți place aplicația? Banii înapoi în primele 14 zile după cumpărare.";
  @override
  String get ogVraag =>
      "Fără legătură la rețeaua electrică (casă, cabană, barcă, autorulotă)";
  @override
  String get ogVraagUitleg =>
      'Pentru o cabană, barcă, autorulotă sau casă doar cu panouri și baterie. Aplicația socotește atunci în kWh și baterie, nu în bani.';
  @override
  String get ogTitel =>
      'Off-grid și baterie';
  @override
  String ogKort(String kwh, int pct) =>
      'Baterie $kwh\u00A0kWh, ${percent(pct)} utilizabil';
  @override
  String get ogBatterijKwh =>
      'Cât de mare e bateria ta?';
  @override
  String get ogBatterijKwhHint =>
      'Volți × Ah ÷ 1000. De exemplu 12\u00A0V × 200\u00A0Ah = 2,4 kWh.';
  @override
  String get ogSoort =>
      'Tipul bateriei';
  @override
  String get ogLithium =>
      'Litiu (LiFePO4)';
  @override
  String get ogLood =>
      'Plumb-acid, AGM sau gel';
  @override
  String ogBruikbaar(int pct) =>
      'Folosești cel mult ${percent(pct)} din baterie';
  @override
  String get ogBruikbaarUitleg =>
      'O baterie cu plumb ține mult mai puțin dacă o descarci sub jumătate. Se uzează și dacă rămâne mult timp fără să se încarce complet. Încarc-o deci complet din când în când.';
  @override
  String get ogVerbruik =>
      'Consum pe zi fără aparatele mari';
  @override
  String get ogVerbruikUitleg =>
      'Frigider, lumini, pompă, încărcare și invertorul tău însuși. Nu mașina de spălat: pe aceea o planifică aplicația.';
  @override
  String get ogSchatten =>
      'Ajută-mă să estimez';
  @override
  String ogApparaat(int n) =>
      'Aparat $n';
  @override
  String get ogWatt =>
      'Wați';
  @override
  String get ogUren =>
      'Ore pe zi';
  @override
  String ogSchatting(String kwh) =>
      'În total ${approxKwh(kwh)} pe zi';
  @override
  String get ogOmvormer =>
      'Câți wați poate da invertorul tău?';
  @override
  String get ogOmvormerUitleg =>
      'Scrie pe plăcuța de identificare. Lasă gol dacă nu știi.';
  @override
  String get ogWaarschuw =>
      'Avertizează-mă cu o seară înainte de o zi cu puțină energie';
  @override
  String get ogKaartTitel =>
      'Bateria ta';
  @override
  String ogNu(int pct) =>
      'Acum ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Diseară ${approxPercent(pct)}' : 'Mâine seară ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Rămâne azi: ${approxKwh(kwh)} pentru rufe.' : 'Rămâne mâine: ${approxKwh(kwh)} pentru rufe.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Azi ajunge pentru consumul fix, dar rămâne puțin pentru aparatele mari.' : 'Mâine ajunge pentru consumul fix, dar rămâne puțin pentru aparatele mari.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Azi nu ajunge: fă economie sau plănuiește generatorul.' : 'Mâine nu ajunge: fă economie sau plănuiește generatorul.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'De ${weekdagLang(weekday)} vei avea puțină energie. Mai bine speli rufele mai devreme.';
  @override
  String get ogGeschat =>
      'Estimare: aplicația nu știe cât de plină e bateria ta.';
  @override
  String get ogStandKnop =>
      'Cât de plină e acum?';
  @override
  String get ogStandVraag =>
      'Cât de plină e bateria ta acum?';
  @override
  String get ogStandUitleg =>
      'Uită-te pe monitorul bateriei sau pe invertor.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Azi nu încape în baterie: $names.' : 'Mâine nu încape în baterie: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Prea puternic pentru invertorul tău: $names.';
  @override
  String get ogKoudeWas =>
      "O spălare la rece nu încălzește apa și are nevoie de mult mai puțin curent.";
  @override
  String get ogMeldingTitel =>
      'Mâine vei avea puțină energie';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Bateria ta se va goli probabil mâine pe la $tijd. Fă economie sau plănuiește generatorul.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Bateria ta se va goli probabil mâine. Fă economie sau plănuiește generatorul.' : 'Bateria ta scade mâine la ${approxPercent(pct)}. Fă economie.';
  @override
  String get prijsKop => 'Contract dinamic';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Cel mai ieftin moment${nacht ? ' (la noapte)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Curentul e scump ${isToday ? 'azi' : 'mâine'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Prețul bursei e negativ ${isToday ? "azi" : "mâine"} între $van și $tot. Atunci curentul e cel mai ieftin din zi. Ce trebuie oricum să meargă, pornește atunci.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Prețul bursei e negativ acum, până la $tot. Acum curentul e cel mai ieftin din zi. Ce trebuie oricum să meargă, pornește acum.";
  @override
  String get prijsBron =>
      'Prețuri la bursă (contract dinamic): Energinet (www.energidataservice.dk), CC BY 4.0. Aplicația le ordonează pe zile.';
  @override
  String get schattingLabel =>
      "Estimare";
  @override
  String get schattingLabelUitleg =>
      "Estimare, nu prețul de pe bursă. Atinge pentru explicație.";
  @override
  String get schattingUitlegTitel =>
      "Așa facem această estimare";
  @override
  String get schattingKopEigen =>
      "Un calcul propriu";
  @override
  String get schattingKopHoe =>
      "Cum calculăm";
  @override
  String get schattingKopGoed =>
      "Cât de bună este estimarea?";
  @override
  String get schattingKopBronnen =>
      "Surse";
  @override
  String get schattingKopNiet =>
      "Ce nu folosim";
  @override
  String get schattingEigen =>
      "Prețurile pe oră din aplicație sunt o estimare făcută de SunMoment. Nu este prețul real de pe bursă, iar prețul real poate fi diferit. De aceea, la o estimare nu vezi o sumă pentru cât te costă un kWh.";
  @override
  String get schattingMethodeNu =>
      "Bursa de energie publică în fiecare zi prețurile pe oră pentru mâine. Aplicația nu are aceste prețuri pentru țara ta, așa că le calculăm noi. Pornim de la prețurile bursei din țările vecine, așa cum le publică Energinet sub o licență deschisă, și le ajustăm cu prognoze pentru vânt, soare și consumul de energie din Germania și Danemarca.";
  @override
  String get schattingMethodeVooruit =>
      "Pentru zilele care nu au încă un preț, calculăm dinainte. Ne uităm doar la prețurile reale din ultimele zile din acea zonă, și la zi și oră. Prognoze meteo nu folosim aici. Cu cât mai departe, cu atât mai nesigur.";
  @override
  String schattingFout(String cent) =>
      "În medie, estimarea a diferit de prețul real cu aproximativ $cent cenți pe kWh.";
  @override
  String schattingTop3(int n) =>
      "Dacă te uiți la cele mai ieftine 3 ore dintr-o zi, estimarea le-a nimerit în medie în $n din 10 cazuri.";
  @override
  String schattingBand(int n) =>
      "Uneori vezi un interval: „probabil între … și …”. În $n din 10 cazuri prețul real a fost în acest interval.";
  @override
  String get schattingNietTeMeten =>
      "Pentru țara ta nu putem măsura asta, pentru că nu avem prețul real. De aceea măsurăm în zone asemănătoare unde cunoaștem prețul real. În țara ta estimarea poate fi mai departe de realitate.";
  @override
  String get schattingAchterafGemeten =>
      "Măsurăm asta comparând ulterior estimarea cu prețul real.";
  @override
  String schattingGemetenOp(String waar) =>
      "Măsurat pe: $waar.";
  @override
  String get schattingZekerHoog =>
      "Încredere: ridicată.";
  @override
  String get schattingZekerMiddel =>
      "Încredere: medie. Folosește estimarea ca orientare, nu ca promisiune.";
  @override
  String get schattingZekerLaag =>
      "Încredere: scăzută. Folosește estimarea doar ca orientare aproximativă.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Aceste cifre au fost actualizate pe $datum.";
  @override
  String get schattingBronnenUitleg =>
      "Estimarea este munca noastră, făcută din date deschise. Am prelucrat aceste date. Autorii lor nu au făcut și nu au aprobat estimarea.";
  @override
  String get schattingNiet =>
      "Nu se trimite nimic despre tine: aplicația descarcă doar fișierul zonei tale de preț, același pentru toți de acolo. Ca la orice cerere, serverul vede adresa ta IP (vezi declarația de confidențialitate). Nu folosim date plătite de la bursa de energie, doar date deschise cu licență sau cu permisiune scrisă.";
  @override
  String get schattingTwijfel =>
      "Ai îndoieli? Uită-te în aplicația furnizorului tău: acolo e prețul tău real.";
  @override
  String get schattingWebsite =>
      "Mai multe explicații pe site-ul nostru";
  @override
  String get schattingNietBeschikbaar =>
      "Pentru zona ta nu există acum o estimare a prețului pe oră. Aplicația nu folosește atunci prețuri orare.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "În zone asemănătoare cu a ta, estimarea a diferit în medie cu aproximativ $cent cenți pe kWh de prețul real al bursei.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Ce ore vor fi exact cele mai ieftine e greu de spus cu câteva zile înainte. Din cele mai ieftine 3 ore dintr-o zi, estimarea le-a nimerit în medie doar în $n din 10 cazuri, cam la fel de des ca dacă te uiți pur și simplu la săptămâna trecută. Estimarea spune mai ales dacă o zi va fi ieftină sau scumpă.";
  @override
  String get schattingAchtervoegsel =>
      " (estimare)";
  @override
  String get uurprijzenNzOpDeDag =>
      "În Noua Zeelandă, prețurile pe oră vin abia în ziua respectivă, de obicei în cursul dimineții.";
  @override
  String get prijsBronNz =>
      "Prețuri orare în Noua Zeelandă: prognoza Electricity Authority, CC BY 4.0. Aplicația le ordonează pe zile.";
  @override
  String prijsBronPse(String dag) =>
      "Prețuri orare în Polonia: RCE de la PSE S.A. (raporty.pse.pl), preluate la $dag. Aplicația a prelucrat datele și le ordonează pe zile.";
  @override
  String get prijsOntarioRpp =>
      "Majoritatea gospodăriilor din Ontario plătesc un tarif fix pe intervale orare. Alege asta doar dacă prețul tău la curent urmează piața oră de oră.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Probabil ieftin${nacht ? ' (la noapte)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Prețul angro estimat e negativ ${isToday ? "azi" : "mâine"} între $van și $tot. Atunci curentul e probabil cel mai ieftin din zi. Ce trebuie oricum să meargă, pornește atunci.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Prețul angro estimat e negativ acum, până la $tot. Acum curentul e probabil cel mai ieftin din zi. Ce trebuie oricum să meargă, pornește acum.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Prețul angro estimat în timpul programului: în medie $prijs pe kWh. La o oră obișnuită ($van–$tot) în acea zi: în medie $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Preț angro estimat sub 0: $venster";
  @override
  String get prijsBronIeso =>
      "Prețuri orare în Ontario: IESO. © Independent Electricity System Operator; vezi condițiile de utilizare pe www.ieso.ca. Aplicația le ordonează pe zile.";
  @override
  String get prijsSchattingBron =>
      'Prețuri orare estimate: estimarea noastră, nu prețul bursei. Făcută din prețurile de bursă ale țărilor vecine (Sursa: Energinet, www.energidataservice.dk) și din prognoze germane (Sursa: Bundesnetzagentur | SMARD.de), CC BY 4.0, prelucrate. Prețul real poate fi diferit.';
  @override
  String get prijsBronAemo =>
      'Prețuri la bursă (contract dinamic) în Australia. Sursă: AEMO. Aplicația le ordonează pe zile.';
  @override
  String tariefBedoelJe(String amount) =>
      'E prea mult pentru 1 kWh. Te referi la $amount?';
  @override
  String get tariefTitel =>
      'Prețul tău la curent';
  @override
  String get tariefPrijsKort =>
      'Preț pe kWh';
  @override
  String get tariefPrijsVraag =>
      'Cât plătești pe kWh? Cu taxe și TVA cu tot. Scrie pe factură.';
  @override
  String get tariefTerugKort =>
      'Valoarea unui kWh livrat';
  @override
  String get tariefTerugVraag =>
      'Cât valorează pe factură un kWh livrat în rețea, în bani sau compensare? La compensarea cantitativă: prețul energiei din contract, fără rețea, taxe și TVA. Dacă nu primești nimic, scrie 0.';
  @override
  String get tariefSaldeerVraag =>
      // Update 2 (u2money, D47): not the word of the Romanian scheme
      // ("compensare cantitativă"), which only covers the energy part.
      'Contorul meu se învârte înapoi: tot ce livrez se scade 1 la 1';
  @override
  String get tariefSaldeerUitleg =>
      'Curentul livrat în rețea se scade din cel luat din rețea.';
  @override
  String get tariefSaldeerTot =>
      'Până la sfârșitul cărui an?';
  @override
  String get tariefWeetNiet =>
      'Nu știu';
  @override
  String get btwFout =>
      "Introdu un procent de la 0 la 50, de exemplu 21 sau 9,5.";
  @override
  String get tariefFout =>
      'Scrie o sumă pe kWh, cu virgulă sau punct.';
  @override
  String tariefSchatting(String gap) =>
      'Estimare pentru țara ta: un kWh folosit de tine valorează cam cu $gap mai mult decât unul livrat în rețea.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Primești totuși bani pentru curentul livrat în rețea? Atunci scrie tariful tău.';
  @override
  String get tariefUitnodiging =>
      'Scrie prețul la curent și vezi cât aduce.';
  @override
  String get tariefInvullen =>
      'Scrie prețul';
  @override
  String get metJouwTarief =>
      'cu tariful tău';
  @override
  String get tariefSaldeert =>
      'Cât timp ai compensare, ora potrivită economisește puțin la factură.';
  @override
  String get tariefGeenVerschil =>
      'Cu tariful tău, curentul folosit de tine nu valorează mai mult decât cel livrat. Ora potrivită aduce atunci puțin.';
  @override
  String maandBespaard(String money) =>
      'Asta ți-a economisit ${approx(money)}';
  @override
  String get tariefWissen =>
      'Șterge';
  @override
  String maandNaam(int month) => const [
        'ianuarie', 'februarie', 'martie', 'aprilie', 'mai', 'iunie', 'iulie',
        'august', 'septembrie', 'octombrie', 'noiembrie', 'decembrie'
      ][month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} cu energie solară';
  }

  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Împreună: ' : ''}${_plural(runs, one: 'o dată', few: 'de $runs ori', other: 'de $runs de ori')} cu energie solară, '
      'în ${_plural(days, one: '$days zi', few: '$days zile', other: '$days de zile')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Cam $kwh\u00A0kWh folosiți la un moment bun (estimare)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Împreună: ' : ''}${_plural(runs, one: 'o dată', few: 'de $runs ori', other: 'de $runs de ori')} cu energie solară săptămâna asta, '
      'în ${_plural(days, one: '$days zi', few: '$days zile', other: '$days de zile')}';
  @override
  String get kaartSluiten => 'Închide';
  @override
  String datumKort(DateTime d) => '${d.day} ${const [
        'ian.', 'feb.', 'mar.', 'apr.', 'mai', 'iun.', 'iul.', 'aug.',
        'sept.', 'oct.', 'nov.', 'dec.'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) => '${const [
        'lun.', 'mar.', 'mie.', 'joi', 'vin.', 'sâm.', 'dum.'
      ][d.weekday - 1]} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 zile';
  @override
  String get pauzeWeek => '1 săptămână';
  @override
  String get pauze2Weken => '2 săptămâni';
  @override
  String get pauzeDatum => 'Alege o dată…';
  @override
  String pauzeTot(String datum) => 'În pauză până pe $datum inclusiv';
  @override
  String pauzeKort(String datum) => 'în pauză până pe $datum inclusiv';
  @override
  String pauzeVandaag(String datum) => 'Notificări în pauză până pe $datum inclusiv';
  @override
  String pauzeCheck(String datum) =>
      'Notificările tale sunt în pauză până pe $datum inclusiv.';
  @override
  String get pauzeWeerAan => 'Repornește';
  @override
  String get snelMorgenKort => 'Mâine';
  @override
  String get snelMorgenLang => 'Planul de mâine';
  @override
  String get snelDelenKort => 'Distribuie';
  @override
  String get snelDelenLang => 'Distribuie planul';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Kitul tău solar de balcon n-a mai avut atâta soare din ${d.day} ${maandNaam(d.month)}.'
      : 'Acoperișul tău n-a mai avut atâta soare din ${d.day} ${maandNaam(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Kitul tău solar de balcon n-a mai avut atâta soare de ${_plural(maanden, one: '$maanden lună', few: '$maanden luni', other: '$maanden de luni')}.'
      : 'Acoperișul tău n-a mai avut atâta soare de ${_plural(maanden, one: '$maanden lună', few: '$maanden luni', other: '$maanden de luni')}.';
  @override
  String get perWeekKop => 'Pe săptămână';
  @override
  String get perWeekGeleerd => 'De atâtea ori le-ai pornit.';
  @override
  String get kloptGisteren => 'A fost corectă estimarea de ieri?';
  @override
  String get weetJePrecies => 'Știi cifra exactă? Introdu kWh';
  @override
  String get nietPerWeek => 'niciodată';
  @override
  String zetTimerOp(String uren) => 'Setează $uren pe temporizator';
  @override
  String klaarRondZin(String tijd) => 'Gata pe la $tijd.';
  @override
  String startZelfRond(String tijd) => 'Va porni automat pe la $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Setează ${_plural(n, one: 'temporizatorul', few: 'temporizatoarele', other: 'temporizatoarele')} '
      '${vanaf == null ? 'mâine dimineață' : 'mâine, de la $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Planul tău pentru ${isToday ? 'azi' : 'mâine'}';
  @override
  String get kiesEerstTimer => 'Alege mai întâi temporizatorul';
  @override
  String voorstelLabel(String namen) => 'propus: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Salvat. Încă ${_plural(n, one: '$n zi', few: '$n zile', other: '$n de zile')} și prognoza se adaptează la panourile tale.';
  @override
  String get opbrengstLeert =>
      'Salvat. Prognoza se adaptează la panourile tale.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Aplicația se așteaptă acum la ${percent(pct)} ${lager ? 'mai puțin' : 'mai mult'}. A învățat asta din ${_plural(dagen, one: '$dagen zi', few: '$dagen zile', other: '$dagen de zile')} introduse de tine.';
  // begin il
  @override
  String get ilTitel =>
      'Învățare de la invertorul tău';
  @override
  String get ilUitleg =>
      'Seara, aplicația citește câtă energie au produs panourile tale în ziua aceea. Astfel, prognoza se potrivește tot mai bine cu acoperișul tău. Aparatul trebuie să măsoare toate panourile tale.';
  @override
  String get ilWacht =>
      'Încă nu e măsurată nicio zi întreagă. Deschide aplicația două seri la rând, după apusul soarelui și acasă.';
  @override
  String ilControle(int n) =>
      'Zile măsurate: $n din 5. După aceea, aplicația învață din ele.';
  @override
  String ilAnders(String paneel) =>
      'Măsurătoarea e departe de ce se așteaptă aplicația. De aceea aplicația nu învață din ea. Măsoară aparatul toate panourile tale? Sunt corecte datele tale la „$paneel”?';
  @override
  String ilLeert(int n) =>
      'Aplicația învață de la panourile tale. Zile măsurate: $n.';
  @override
  String get ilWeg =>
      'Zilele măsurate au fost șterse. Ce ai introdus tu rămâne.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Aplicația se așteaptă acum la ${percent(pct)} ${lager ? 'mai puțin' : 'mai mult'}. A învățat asta din producția ta măsurată.';
  @override
  String get ilFactorGoed =>
      'Prognoza se potrivește cu producția ta măsurată.';
  @override
  String ilMarge(int pct) =>
      'În 4 din 5 zile, panourile tale au produs cel mult cu ${percent(pct)} mai mult sau mai puțin decât se estima.';
  @override
  String ilWaakhond(String titel) =>
      'E pornit „$titel”? Atunci contează și ce măsoară aplicația singură. Ce introduci tu are prioritate.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Prognoza se potrivește cu ce ai introdus (${_plural(dagen, one: '$dagen zi', few: '$dagen zile', other: '$dagen de zile')}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Profită de ${isToday ? 'azi' : 'mâine'}: urmează probabil '
      '${switch (n) { 2 => 'două', 3 => 'trei', _ => 'câteva' }} zile cu mult mai puțin soare.';
  @override
  String get grijsNa => ' Apoi mai puțin soare.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Pe săptămână: $lijst.${geleerd ? ' De atâtea ori le-ai pornit.' : ''}';
  @override
  String get voorstelAanpassen => 'Modifică';
  @override
  String get hoeVaakPerWeek =>
      'Cât de des merge fiecare aparat pe săptămână?';
  @override
  String get geenVoorstel => 'Nicio propunere';
  @override
  String heroTimerNu(String namen) => 'Setează acum temporizatorul: $namen';
  @override
  String heroAanNu(String namen) => 'Pornește acum: $namen';
  @override
  String get statusTimerNu => 'Setează acum temporizatorul';
  @override
  String get statusAanNu => 'Pornește acum';
  @override
  String get timerGezet => 'Temporizator setat';
  @override
  String timerGezetRond(String tijd) =>
      'Temporizator setat · pornește pe la $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => 'Temporizator setat: $apparaat';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Estimat ${isToday ? 'azi' : 'mâine'}: ${approxKwh(kwh)} de pe acoperiș';
  @override
  String get koopGratis => 'Rămâne gratuit: cel mai însorit moment de azi.';
  @override
  String get koopOok => 'Cumperi o dată și primești și:';
  @override
  List<String> get koopPunten => const [
        'Planul tău cu setările temporizatorului',
        'Notificări',
        'Mâine și zilele următoare',
        'Widgetul',
        'Mașină electrică și boiler',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat: în funcțiune';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Notat.'
          : '${actieAangezet(apparaat)}. Notat.';
  @override
  String aangezetOm(String tijd) => 'Pornit la $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => 'În funcțiune: $apparaat';
  @override
  String get opbrengstFout => 'Introdu un număr, de exemplu 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Ieri aplicația estima $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Este mai mult decât pot da panourile tale într-o zi. Scrie Wh? Atunci împarte la 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Orele sunt după ora din $plaats. Notificările sunt în pauză cât timp telefonul e în alt fus orar.';
  @override
  String zonweekBespaard(String money) => 'Economisit de la început: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Din $year asta îți aduce o economie de cam $money';
  @override
  String get waakhond => 'Paznicul producției';
  @override
  String get waakhondUnknown =>
      'Încă nu sunt destule date. Introdu din când în când producția zilei, iar aplicația va urmări dacă panourile tale dau cât ar trebui.';
  @override
  String waakhondHealthy(int pct) =>
      'Panourile tale dau cam ${percent(pct)} din cât se așteaptă aplicația. Pare în regulă.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Panourile tale dau cam ${percent(pct)} din cât se așteaptă aplicația: puțin mai puțin decât normal. Urmărește-le (umbră, murdărie?).';
  @override
  String waakhondCheck(int pct) =>
      'De o vreme panourile tale dau doar cam ${percent(pct)} din cât se așteaptă aplicația. Verifică-ți sistemul: uită-te în aplicația invertorului și sună-l pe instalator cât timp e valabilă garanția.';
  @override
  String get voerOpbrengstIn => 'Introdu producția de ieri';
  @override
  String get opbrengstVraag =>
      'Câți kWh a arătat ieri aplicația invertorului?';
  @override
  String get opbrengstVeld => 'Producția de ieri';
  @override
  String get waakhondUitlegTitel => 'Ce face paznicul?';
  @override
  String get waakhondUitleg =>
      'În fiecare zi, aplicația calculează cât curent ar trebui să producă panourile tale.\n\nDin când în când, introdu ce arată aplicația invertorului. Paznicul compară apoi cele două numere. Contează doar zilele cu destul soare.\n\nDupă ce ai introdus cel puțin 5 astfel de zile, paznicul pune media ultimelor zile introduse (cel mult 20) lângă ce era de așteptat. Vezi rezultatul aici, pe ecranul Azi. Dacă e clar prea mic, poate fi ceva în neregulă: un invertor care se tot oprește, un panou stricat, murdărie sau umbră nouă.\n\nAplicația folosește ce introduci și ca să ajusteze prognoza. Zilele recente contează cel mai mult.\n\nDacă nu introduci nimic, paznicul nu face nimic.';
  @override
  String get begrepen => 'Am înțeles';
  @override
  String get opslaan => 'Salvează';
  @override
  String get annuleren => 'Anulează';
  @override
  String get opbrengstBedankt => 'Salvat. Paznicul e atent.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Azi' : 'Mâine';
    final dayLower = isToday ? 'azi' : 'mâine';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ${approxPercent(pct)} mai puțin din cauza căldurii pe kitul solar de balcon (estimare).'
          : '$day ${approxPercent(pct)} mai puțin din cauza căldurii pe acoperiș (estimare).',
      ExplanationKind.heavyClouds =>
        'Nori groși $dayLower: panourile tale dau puțin.',
      ExplanationKind.mixedClouds =>
        '$day probabil parțial înnorat: soarele vine și pleacă.',
      ExplanationKind.evenGrey =>
        '$day probabil uniform cenușiu (ceață sau un strat subțire de nori): panourile produc mai puțin toată ziua.',
      ExplanationKind.clearCool =>
        'Senin și destul de răcoros — condiții ideale pentru panourile tale.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: cer senin, dar în această perioadă a anului soarele e prea jos pentru kitul tău solar de balcon.'
          : '$day: cer senin, dar în această perioadă a anului soarele e prea jos pentru acoperișul tău.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Însorit azi' : 'Parțial însorit azi'}: $window';
  @override
  String get tikVoorPlan => ' Atinge pentru planul complet.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Însorit mâine' : 'Parțial însorit mâine'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: setează $uren pe temporizator diseară. Astfel e gata mâine pe la $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: setează $uren pe temporizator diseară. Astfel pornește mâine pe la $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: setează diseară ora de terminare la $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: pornire mâine la $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: încă prea devreme pentru temporizator — setează-l mâine dimineață.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: încă prea devreme pentru temporizator — setează-l începând cu ora $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Puțin soare azi' : 'Puțin soare mâine';
  @override
  String get widgetOud => 'Deschide SunMoment pentru un plan nou';
  @override
  // X7 (ronde 5): "ieri la 05:15" (gisterenOm) has its own "la": not
  // "actualizat la ieri la 05:15" on the widget after midnight.
  String widgetBijgewerkt(String tijd) =>
      _isClock(tijd) ? 'actualizat la $tijd' : 'actualizat $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'actualizat ${opDag(weekday)}, la $tijd';
  @override
  String get widgetPinTitel => 'Pune SunMoment pe ecranul de pornire';
  @override
  String get widgetPinUitleg => 'Vezi planul de azi fără să deschizi aplicația.';
  @override
  String get widgetPinKnop => 'Adaugă widget';
  @override
  String get nietNu => 'Nu acum';

  @override
  String get feedbackTitel => 'Feedback și ajutor';
  @override
  String get feedbackRij => 'Trimite-ne un mesaj';
  @override
  String feedbackNaar(String email) => 'Adresa noastră de e-mail: $email';
  @override
  String get feedbackUitleg =>
      'Ceva nu merge sau ai o idee? Mesajul tău pleacă prin propria aplicație de e-mail sau de mesaje. Scrie liniștit în română.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
        FeedbackKind.fout => 'Ceva nu e în regulă',
        FeedbackKind.zin => feedbackZin,
        FeedbackKind.idee => 'Idee',
        FeedbackKind.melding => 'Notificarea nu vine',
        FeedbackKind.anders => 'Altceva',
      };
  @override
  String get feedbackBericht => 'Mesajul tău';
  @override
  String get feedbackTechInfo => 'Include informații tehnice';
  @override
  String get feedbackTechUitleg =>
      'Ajută la rezolvarea problemelor. Fără nume sau adresă, dar cu locul și setările tale: mai jos vezi exact ce se trimite. Aplicația ta de e-mail trimite totuși adresa ta de e-mail.';
  @override
  String get feedbackVersturen => 'Trimite';
  @override
  String get feedbackKopieer => 'Copiază';
  @override
  String get feedbackGekopieerd =>
      'Copiat. Lipește-l într-un e-mail sau mesaj.';
  @override
  String get feedbackGeenApp =>
      'Nicio aplicație găsită pentru trimitere. Textul e copiat; lipește-l într-un e-mail sau mesaj.';
  @override
  String get feedbackGeenAppVraag =>
      'Nu s-a găsit nicio aplicație pentru trimitere. Copiezi textul ca să-l lipești tu într-un e-mail sau mesaj?';
  @override
  String get techInfoKop => 'Informații tehnice (le poți șterge)';
  @override
  String get beoordeel => 'Evaluează SunMoment';
  @override
  String get checkTitel => 'Verificarea notificărilor';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Notificările sunt pornite pentru SunMoment'
      : 'Notificările sunt oprite pentru SunMoment';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'Categoria „$naam” e pornită'
      : 'Categoria „$naam” e oprită în Android';
  @override
  String get checkBatterijOfStop =>
      "Economisirea bateriei poate bloca notificarea. Sau ai oprit forțat SunMoment din setările telefonului? Atunci notificările planificate dispar până când redeschizi aplicația.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Baterie: nerestricționat'
      : 'Economisirea bateriei poate bloca notificarea';
  @override
  String checkGepland(bool ok) => ok
      ? 'Următoarea notificare de dimineață e programată'
      : 'Nicio notificare de dimineață programată. E normal când e puțin soare sau când nu e una dintre cele mai însorite zile ale tale.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Aplicația nu s-a actualizat încă singură. Asta se întâmplă în decurs de o zi.'
      : 'Ultima actualizare automată: $tijd';
  @override
  String get openAppInstellingen => 'Deschide setările aplicației';

  @override
  String weetjesTitel(Country c) => 'Bine de știut';

  static const _unulDupaAltul = (
    'Pornește aparatele unul după altul',
    'Mașinile de spălat rufe și vase consumă cel mai mult când încălzesc apa. Unul după altul, mai mult din consumul lor încape în energia ta solară.',
  );
  static const _bateriaCalcule = (
    'Baterie de casă: fă mai întâi calculul',
    'O baterie se amortizează adesea abia după mulți ani. Fă calculul cu propriul tău consum.',
  );
  static const _uscatorCuCineva = (
    'Pornește uscătorul doar când e cineva acasă',
    'Experții în siguranță recomandă să nu folosești uscătorul când nu e nimeni acasă. Pune un detector de fum în camera în care se află.',
  );

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
        Country.nl => const [
            (
              'Compensarea se termină dintr-odată la 1 ianuarie 2027',
              'Nu există o eliminare treptată. De atunci, curentul consumat de tine valorează mult mai mult decât cel livrat în rețea.',
            ),
            (
              'Un contract fix de obicei nu păstrează compensarea',
              'Din 2027 plătești taxa pe energie și TVA pe tot curentul din rețea, și cu un contract fix. Doar dacă în contract scrie explicit că se păstrează compensarea, ar putea fi altfel. Citește-l.',
            ),
            (
              'Din 2027: consumul propriu valorează cam 0,22⁠–⁠0,30 € pe kWh',
              'Livrarea în rețea nu aduce aproape nimic net la majoritatea contractelor fixe: de la 0 la 3 cenți pe kWh.',
            ),
            (
              'Nu-ți opri panourile',
              'Cu un contract fix nu merită. Doar cu un contract dinamic, la prețuri negative, poate avea sens.',
            ),
            (
              'O baterie de casă de obicei (încă) nu merită',
              'Ține adesea cam 10 ani, dar amortizarea poate dura 15 ani sau mai mult. Nu există subvenție.',
            ),
            _unulDupaAltul,
            // Weetjes editor (Netherlands), research of 27 November 2026:
            // sources in weetjes_bronnen.dart.
            (
              'Rețeaua e cea mai aglomerată între 16:00 și 21:00',
              'Guvernul cere să folosești mai puțin curent în aceste ore. Lumina, laptopul, televizorul și gătitul nu sunt o problemă.',
            ),
            (
              'Panouri pe acoperiș: de obicei fără autorizație',
              'Panourile trebuie să aibă aceeași înclinare ca acoperișul. Uneori totuși e nevoie de autorizație, de exemplu dacă planul local nu permite. Primăria ta știe.',
            ),
            (
              'Înregistrează-ți panourile solare',
              'E obligatoriu prin lege și se face pe energieleveren.nl. Operatorul de rețea are nevoie de această informație.',
            ),
            (
              'Înregistrează și bateria de acasă',
              'Bateria ta e conectată la rețea și are o putere de 0,8\u00A0kW sau mai mult? Atunci înregistreaz-o tu pe energieleveren.nl.',
            ),
            (
              'Panouri solare pe casă: TVA 0%',
              'Nici montajul nu are TVA. Panourile cu mai multe funcții, cum sunt panourile PVT, colectoarele solare sau panourile din ferestre, au totuși TVA 21%.',
            ),
            (
              'TVA pe curentul livrat în rețea: de obicei nimic de făcut',
              'Cine livrează curent în rețea e oficial plătitor de TVA. Fără cod de TVA și cu cel mult 15.000 de wați de vârf de panouri, nu trebuie să faci nimic.',
            ),
            (
              'Mai este luna cea mai însorită',
              'În mai, soarele strălucește în Țările de Jos în medie 223 de ore, mai mult decât în orice altă lună.',
            ),
            (
              'În decembrie, de zece ori mai puțin soare decât în iunie',
              'Pe o zi întreagă, radiația solară din decembrie e doar o zecime din cea din iunie. Iarna panourile produc deci mult mai puțin.',
            ),
            (
              'Pe coasta de vest soarele strălucește cel mai mult',
              'La fel pe insulele Frizone de vest. Când vântul bate dinspre mare, apa rece face să se formeze mai puțini nori cumulus.',
            ),
            (
              'Vara soarele e cel mai puternic pe la unu și jumătate',
              'Nu la ora 12: în Țările de Jos, vara soarele e cel mai sus pe la unu și jumătate. Atunci e cel mai puternic.',
            ),
            (
              'În 2025 curentul a avut preț negativ timp de 581 de ore',
              'Pe bursa de energie, cam 7% din an. Cauza: mai mult curent solar și eolian decât era nevoie, în zilele însorite și cu vânt din primăvară și vară.',
            ),
            (
              'Mașina de spălat vase: alege programul eco',
              'Durează mai mult, dar folosește cu peste 25% mai puțin curent decât programul standard. Pornită mereu plină, nu trei sferturi, economisești încă aproape 20%.',
            ),
          ],
        Country.be => const [
            (
              'Livrarea în rețea aduce puțin',
              'Primești doar câțiva cenți pe kWh livrat în rețea. Curentul din rețea costă ușor 25 de cenți sau mai mult. Consumul propriei energii solare economisește cel mai mult.',
            ),
            (
              'Tariful de capacitate: evită vârfurile mari',
              'În fiecare lună, operatorul de rețea măsoară sfertul de oră în care iei cel mai mult curent din rețea. Plătești după media acestor vârfuri lunare pe 12 luni, minimum 2,5 kW. Pornește aparatele unul după altul, nu deodată.',
            ),
            (
              'Ore ieftine în rețea între 11:00 și 17:00',
              'Din 2026, tariful zi/noapte are ore ieftine în fiecare zi între 11:00 și 17:00, pe lângă noapte. Asta se potrivește cu orele însorite.',
            ),
            (
              'Sisteme mai vechi: contorul care se învârte înapoi până în 2030',
              'Sistemele de până la 10\u00A0kW de dinainte de 2024 îl păstrează până la sfârșitul lui 2030, și cu contor digital. Pentru ele, alegerea orei aduce puțin deocamdată. Sistemele mai noi sau mai mari nu-l au.',
            ),
            (
              'Panouri plug-in: rămâi sub 800 W',
              'Sub 800 W, cu contor digital, nu trebuie să le înregistrezi. Cu un contor vechi trebuie să anunți Fluvius în 30 de zile.',
            ),
            (
              'Verifică-ți consumul în Mijn Fluvius',
              'Cu un contor digital vezi acolo, pe sfert de oră, ce iei din rețea și ce livrezi în ea.',
            ),
            (
              'Bruxelles: tarife noi de rețea în 2028 și 2030',
              'Din 1 ianuarie 2028, o parte din tariful de rețea depinde de puterea pusă la dispoziția locuinței, nu de ora la care consumi. Din 1 ianuarie 2030 sunt trei intervale: vârf 17:00\u2060–\u206022:00, zi 07:00\u2060–\u206017:00, noapte 22:00\u2060–\u206007:00.',
            ),
            (
              'Tariful exclusiv de noapte se oprește la 1 ianuarie 2028',
              'Atunci tariful exclusiv de noapte pentru boiler sau încălzirea cu acumulare dispare complet, la fel și semnalul care le pornește. Până atunci rețeaua pornește un astfel de boiler: nu are nevoie de programator.',
            ),
            _bateriaCalcule,
            (
              'Pornește uscătorul când ești acasă',
              'Pompierii recomandă asta. Asigură-te că ai un detector de fum care funcționează.',
            ),
            // Belgium editor, research of 27 November 2026.
            (
              'Iulie e luna cea mai însorită, nu iunie',
              'În iunie zilele sunt cele mai lungi, dar în iulie soarele strălucește cel mai mult, în medie. Așa măsoară institutul meteorologic belgian (KMI) la Uccle.',
            ),
            (
              'Contract dinamic: un preț pentru fiecare sfert de oră',
              'Cu un contract dinamic, prețul curentului se schimbă la fiecare sfert de oră. Prețurile de mâine se știu cu o zi înainte. Ai nevoie de un contor digital.',
            ),
            (
              'Boiler cu pompă de căldură: apă caldă de la soare',
              'Un boiler cu pompă de căldură folosește mult mai puțin curent decât un boiler electric obișnuit. Lasă-l să încălzească apa când panourile produc, pe la prânz.',
            ),
            (
              'Ce livrezi în rețea nu contează la vârful tău',
              'La tariful de capacitate contează doar curentul pe care îl iei din rețea. Dacă panourile livrează mult curent în rețea, vârful tău nu crește.',
            ),
            (
              'Tarife de rețea 2027: circa 498\u00A0€ pe an',
              'În 2027 o gospodărie medie din Flandra plătește circa 498\u00A0€ tarife de rețea pentru curent, cu TVA. Sunt cu 35\u00A0€ mai mult decât în 2026.',
            ),
            (
              'Contor digital pentru toți până în iulie 2029',
              'Cel târziu la 1\u00A0iulie 2029, toate contoarele vechi din Flandra trebuie înlocuite cu un contor digital.',
            ),
            (
              'Stroomvoorspeller arată soarele și vântul din zona ta',
              'Acest site al guvernului flamand estimează în fiecare oră cât curent vine de la soare și vânt, și pe comune. Există și o prognoză pentru mâine.',
            ),
            (
              'Tarif Impact: trei prețuri pe zi',
              'Cu un contor digital poți cere furnizorului tariful Impact. Rețeaua costă atunci cel mai puțin între 01:00 și 07:00 și între 11:00 și 17:00, și cel mai mult între 17:00 și 22:00.',
            ),
            (
              'Și în weekend sunt ore scumpe',
              'Din 2026 weekendul nu mai este complet ieftin la tariful zi/noapte. Și sâmbăta și duminica curentul costă mai mult între 07:00 și 11:00 și între 17:00 și 22:00.',
            ),
            (
              'Contor digital: gratuit, pentru toți până la final de 2029',
              'Înlocuirea unui contor vechi cu unul digital este gratuită. Până la 31\u00A0decembrie 2029, toate contoarele din Valonia ar trebui să fie digitale.',
            ),
            (
              'Bruxelles: contor inteligent la cerere, fără costuri extra',
              'Orice gospodărie din Bruxelles poate cere Sibelga să monteze un contor inteligent fără costuri extra. Plătești doar pentru un branșament nou sau un contor în plus.',
            ),
            (
              'Bruxelles: tot weekendul e tarif redus',
              'Cu un contor zi/noapte, la Bruxelles plătești tariful redus noaptea, tot weekendul și în sărbătorile legale. Tariful mare se aplică doar în zilele lucrătoare, ziua.',
            ),
          ],
        Country.de => const [
            (
              'Consumul propriu aduce cel mai mult',
              'Sistemele mici noi primesc cam 7,7 cenți pentru fiecare kWh livrat în rețea (2026). Curentul din rețea costă în medie cam 37 de cenți. Deci fiecare kWh consumat de tine valorează mult mai mult.',
            ),
            (
              'Legea vârfurilor solare: folosește curentul la prânz',
              'Din 25 februarie 2025, sistemele noi fără contor inteligent pot livra în rețea cel mult 60% din puterea lor de vârf. Cu contor inteligent nu se plătește nimic când prețurile la bursă sunt negative.',
            ),
            (
              'Panouri de balcon: curentul livrat în rețea nu aduce aproape nimic',
              'Sistemele de balcon pot avea un invertor de până la 800 W și panouri de 2.000 W. Înregistrează-le în Marktstammdatenregister. Curentul care ajunge în rețea nu se plătește aproape niciodată.',
            ),
            _unulDupaAltul,
            (
              'Baterie de casă: fă mai întâi calculul',
              'O baterie nu merită pentru orice casă. Depinde de prețul curentului, de plata pentru injectare și de cât curent consumi seara.',
            ),
            (
              'Pornește uscătorul doar când e cineva acasă',
              'Stiftung Warentest recomandă să nu lași uscătorul să meargă nesupravegheat, de exemplu când ești plecat. Pune un detector de fum în camera în care se află.',
            ),
            (
              'Stație de încărcare, pompă de căldură: rețeaua poate limita',
              'Operatorul de rețea poate reduce puterea stațiilor de încărcare, pompelor de căldură și bateriilor noi, dar nu le oprește niciodată. Un tarif de rețea pe ore există doar cu un astfel de aparat și se aplică întregului contor.',
            ),
            // Weetjes editor for Germany, research of 27 November 2026.
            (
              'Fără TVA la panouri solare și baterie',
              'Nu plătești TVA pentru panourile solare de pe casa ta sau de lângă ea. La fel pentru invertor, montaj și o baterie de casă.',
            ),
            (
              'Chiriaș sau apartament: poți cere panouri de balcon',
              'Un proprietar trebuie în principiu să permită panouri de balcon; doar un alt aspect nu e motiv de refuz, a decis Curtea Federală de Justiție. Într-un apartament în proprietate, proprietarii trebuie să-l permită, dar decid cum.',
            ),
            (
              'Fără impozit pe venit pentru curentul solar',
              'Ce aduc panourile de până la 30 kWp pe o casă unifamilială este scutit de impozit pe venit. La fel și plata pentru curentul livrat în rețea.',
            ),
            (
              'Orice furnizor trebuie să ofere un tarif dinamic',
              'Din 2025, orice furnizor de curent trebuie să ofere un tarif dinamic. Pentru el ai nevoie de un contor inteligent. Îl poți cere tu; o sumă unică de până la 100 de euro e considerată rezonabilă.',
            ),
            (
              'Prețul la bursă se schimbă la fiecare sfert de oră',
              'Din octombrie 2025, bursa de energie stabilește un preț pentru fiecare sfert de oră. Ofertele pentru ziua următoare trebuie depuse până la 12:00, deci după-amiaza prețurile de mâine sunt cunoscute.',
            ),
            (
              '573 de ore cu preț negativ',
              'În 2025, prețul curentului la bursă a fost negativ în 573 de ore, mai mult decât în 2024 (457 de ore). Cu un tarif dinamic, aceste ore sunt cel mai ieftin moment pentru spălat.',
            ),
            (
              'Mult mai puțin soare iarna',
              'În iunie și iulie cad în medie peste 160 kWh de lumină solară pe lună pe fiecare metru pătrat, în decembrie sub 20 kWh. Iarna panourile tale produc deci mult mai puțin.',
            ),
            (
              'Zilele reci și însorite sunt bune pentru panouri',
              'Panourile solare merg mai eficient când e frig. O zi senină și rece dă deci destul de mult curent.',
            ),
            (
              'Un program scurt nu economisește curent',
              'Un program scurt economisește timp, nu energie. Temperatura contează mult mai mult decât durata. Pentru rufe obișnuite, alege programul Eco.',
            ),
            (
              'Mașina de spălat vase: nu clăti înainte',
              'O mașină de spălat vase plină, pe programul Eco, consumă mai puțin decât spălatul de mână. Nu clăti vasele înainte, mai ales nu cu apă caldă.',
            ),
            (
              '2025: an record pentru curentul solar',
              'În 2025, 16% din curentul produs în Germania a venit din panouri solare: 70,1 miliarde kWh. E cel mai mult într-un an întreg de la începutul numărătorii, în 2018.',
            ),
            (
              'Împarte energia solară cu alții',
              'Din 1 iunie 2026, operatorul de rețea trebuie să permită împărțirea energiei din sistemul tău cu alții din zona sa de rețea (energy sharing). Restul energiei îl cumpără în continuare de la un furnizor.',
            ),
          ],
        Country.at => const [
            (
              'Consumul propriu valorează de obicei mai mult',
              'Mulți furnizori plătesc doar cam 2⁠–⁠6 cenți pentru fiecare kWh livrat în rețea (2026). OeMAG plătește prețul pieței, stabilit din nou în fiecare lună. Curentul din rețea costă mult mai mult.',
            ),
            (
              'Instalații noi: injecția poate fi limitată la 70%',
              'La instalațiile noi sau extinse, operatorul de rețea poate limita injecția la 70% din puterea panourilor. O locuință injectează astfel doar cu cam 2% mai puțin pe an. La prânz, când e soare, consumă mai mult tu.',
            ),
            _unulDupaAltul,
            (
              'Baterie de casă: fă mai întâi calculul',
              'O baterie se amortizează adesea abia după mulți ani. Unele landuri dau o subvenție, de exemplu Burgenland. Fă calculul cu propriul tău consum.',
            ),
            _uscatorCuCineva,
            (
              'Vara: rețea mai ieftină între 10:00 și 16:00',
              'Între 1 aprilie și 30 septembrie, tariful de rețea pe kWh e cu 20% mai mic în fiecare zi între 10:00 și 16:00 (2026). Intervalul revine și în 2027. Ai nevoie de un contor inteligent care îți măsoară consumul la fiecare sfert de oră.',
            ),
            // Austria weetjes editor, 27 November 2026 (sources in
            // weetjes_bronnen.dart).
            (
              'Împarte energia solară fără asociație',
              'Cu noua lege a energiei (ElWG) poți împărți energia solară și printr-un contract peer-to-peer. Nu mai trebuie să înființezi o asociație. Prețul îl stabiliți voi, poate fi și gratuit.',
            ),
            (
              'Comunitate energetică: mai puține taxe pe energia împărțită',
              'Într-o comunitate de energie regenerabilă (EEG) nu plătești taxa pe electricitate și nici contribuția pentru regenerabile pe energia împărțită. În zona locală sau regională, tariful de rețea e și el mai mic.',
            ),
            (
              'Un vârf scurt la pornire nu contează de la sine',
              'Pentru noul preț al vârfului tău cel mai mare contează media unui sfert de oră întreg. Câteva minute de putere mare la pornirea unui aparat nu fac de la sine acel sfert de oră scump.',
            ),
            (
              'Din octombrie 2027: rețea mai ieftină în nopțile de iarnă',
              'De la 1 octombrie la 31 martie, tariful de rețea va fi mai mic în fiecare noapte între 23:00 și 05:00, prima dată în octombrie 2027. Operatorul de rețea trebuie să-ți poată citi contorul inteligent la fiecare sfert de oră.',
            ),
            (
              'Măsurare la sfert de oră: de multe ori o pornești tu',
              'Pentru tariful de rețea mai ieftin vara ai nevoie de un contor inteligent care măsoară la fiecare sfert de oră. De obicei o poți activa tu în portalul clienților.',
            ),
            (
              'Un contract dinamic nu e pentru oricine',
              'La un contract dinamic prețul se schimbă în fiecare oră sau chiar în fiecare sfert de oră, iar prețurile le afli abia cu o zi înainte. Dacă folosești curent mai ales dimineața devreme și seara, după minister un tarif fix e probabil mai bun.',
            ),
            (
              'Tarif social: 6 cenți pe kWh pentru energie',
              'Dacă ești scutit de taxa ORF (nu ca student), plătești pentru energie doar 6 cenți pe kWh, pentru cel mult 2.900 kWh pe an. Rețeaua, taxele și impozitele se adaugă.',
            ),
            (
              'Pompă de căldură: până la 5.000 de euro sprijin în 2027',
              'Dacă înlocuiești o încălzire pe motorină, gaz, cărbune sau sobe electrice cu acumulare cu o pompă de căldură, primești în 2027 până la 5.000 de euro, cât timp sunt fonduri. Cere înainte să comanzi ceva: lucrările anterioare nu contează.',
            ),
            (
              'Soarele diferă mult de la o regiune la alta',
              'La Neusiedl am See soarele strălucește în medie cam 2.100 de ore pe an, la Krimml doar cam 1.360 de ore. Câtă energie solară produci depinde mult de locul unde locuiești.',
            ),
            (
              'Cam 11 GW de panouri solare',
              'La sfârșitul lui 2025, Austria avea cam 11 GW de panouri solare. Doar în 2025 s-au adăugat cam 1,8 GW.',
            ),
            (
              'Mai multe mașini electrice decât pe benzină și motorină',
              'În octombrie 2026 s-au înmatriculat în Austria 8.434 de mașini electrice noi. A doua lună la rând au fost mai multe decât mașinile noi pe benzină și motorină la un loc.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Panouri plug-in: sub 800 W',
              'Sub 800 de wați nu ai nevoie de contract de acces la rețea. Anunță operatorul de rețea cu două săptămâni înainte să le pornești.',
            ),
            (
              'Din 2027: va conta sfertul tău de oră cel mai mare',
              'Din 2027, operatorul de rețea taxează și după sfertul tău de oră cel mai mare din lună. Data de început diferă de la o zonă de rețea la alta. Cel târziu de la 1 iulie 2028 se aplică tuturor. Pornește aparatele mari unul după altul: așa vârful rămâne mic.',
            ),
          ],
        Country.ch => const [
            (
              'Consumul propriu aduce cam cu 15⁠–⁠20 Rp pe kWh mai mult decât livrarea în rețea',
              'În 2026, curentul din rețea costă cam 27,7 Rp pe kWh (mediana). Curentul solar livrat în rețea aduce 6⁠–⁠13 Rp, în funcție de furnizorul tău.',
            ),
            (
              'Consumul propriu aduce cel mai mult',
              'Din 1 ianuarie 2027, curentul din rețea costă cam 26,5 Rp pe kWh (mediana). Curentul livrat în rețea aduce mult mai puțin, deci consumul propriu economisește cel mai mult.',
            ),
            (
              "Mulți operatori de rețea: cel mult 70% injectat",
              "Mulți operatori de rețea (de exemplu CKW și WWZ) lasă instalațiile noi și pe cele cu un invertor nou să injecteze în rețea cel mult 70% din puterea panourilor. Din 1 ianuarie 2026, legea le permite să limiteze astfel cel mult 3% din producția anuală. La prânz, când e soare, consumă mai mult tu.",
            ),
            (
              'Din 2027, plata pentru injectare poate urma prețul pieței',
              'De la 1 ianuarie 2027, furnizorul tău poate plăti prețul din momentul în care livrezi curentul în rețea. La prânz, când e soare, prețul e adesea mic. Sistemele mici păstrează un minim legal.',
            ),
            (
              'Verifică tariful de noapte și de prânz',
              'Mulți furnizori renunță la tariful ieftin de noapte. Unii fac acum prânzul mai ieftin. Uită-te în grila de tarife înainte să pornești aparatele noaptea.',
            ),
            (
              'Panouri plug-in: până la 600 W',
              'Sistemele solare plug-in mici sunt permise până la 600 de wați. Anunță operatorul de rețea înainte să le pornești.',
            ),
            _unulDupaAltul,
            _bateriaCalcule,
            _uscatorCuCineva,
            // Switzerland weetjes editor, research of 27 November 2026:
            // sources in data/weetjes_bronnen.dart.
            (
              "Împarte curentul solar cu vecinii: rețea cu 40% mai ieftină",
              "Din 1 ianuarie 2026 poți forma cu vecinii din aceeași zonă de rețea o comunitate locală de energie electrică (LEG). Pentru curentul solar împărțit plătești un tarif de rețea cu 40% mai mic, sau cu 20% dacă trebuie să treacă printr-un transformator.",
            ),
            (
              "Sisteme mici: cel puțin 6 Rp pe kWh",
              "Sistemele sub 30 kW primesc prin lege cel puțin 6 Rp pe kWh pentru curentul solar livrat în rețea. Dacă prețul pieței e mai mic, operatorul de rețea plătește diferența în fiecare trimestru.",
            ),
            (
              "Panourile foarte înclinate primesc un bonus",
              "Panourile tale au o înclinare de cel puțin 75 de grade, de exemplu pe o fațadă? Atunci Pronovo adaugă un bonus la subvenția unică: 400 CHF pe kW dacă sunt integrate în fațadă, 200 CHF pe kW dacă sunt montate pe ea.",
            ),
            (
              "Subvenție unică de la 2 kW",
              "Subvenția unică de la Pronovo se dă doar sistemelor de cel puțin 2 kW într-un loc fix. Un panou mic plug-in nu se încadrează.",
            ),
            (
              "2027: energia și rețeaua costă aproape la fel",
              "În 2027 o gospodărie obișnuită plătește cam 11,35 Rp pe kWh pentru energie și 10,94 Rp pentru rețea (mediana). Tariful comunei tale e pe strompreis.elcom.admin.ch.",
            ),
            (
              "Tarifele dinamice de rețea sunt acum permise",
              "Din 2026 operatorul de rețea poate aplica un tarif de rețea dinamic, care răsplătește consumul când rețeaua e liniștită. Dacă e tariful lui standard, trebuie să ofere și un tarif fără parte dinamică.",
            ),
            (
              "Mașina de spălat: cam 10% din curentul tău",
              "O mașină de spălat folosește în medie cam 10% din curentul unei gospodării. Alege programul eco la 20\u2060–\u206030 de grade: durează mai mult, dar programul scurt folosește mult mai mult curent și apă.",
            ),
            (
              "Mașina de spălat vase bate spălatul de mână",
              "O mașină de spălat vase modernă folosește pentru aceleași vase jumătate din apă și cu un sfert mai puțin curent decât spălatul de mână. Pornește-o doar când e plină și nu clăti vasele înainte.",
            ),
            (
              "Curentul solar acoperă aproape 14% din consum",
              "În 2025 panourile solare din Elveția au produs 7948 GWh. Asta înseamnă 13,7% din tot curentul consumat în țară în acel an.",
            ),
            (
              "În aprilie curentul solar valora doar 2,3 Rp",
              "În aprilie 2026 curentul solar valora pe piață în medie doar 2,3 Rp pe kWh (fără TVA). Curentul din rețea costă de peste zece ori mai mult. Primăvara, consumul propriu merită deci și mai mult.",
            ),
            (
              "Vezi cât soare primește acoperișul tău",
              "Pe sonnendach.ch guvernul federal arată pentru fiecare acoperiș cât curent și câtă căldură poate produce. Există și o versiune pentru fațade.",
            ),
            (
              "O mașină stă pe loc 23 de ore pe zi",
              "Potrivit EnergieSchweiz, un autoturism stă pe loc în medie 23 de ore pe zi. Deci e des timp să încarci o mașină electrică cât strălucește soarele.",
            ),
          ],
        Country.li => const [
            (
              'Întreabă cât primești pe curentul livrat în rețea',
              'Compară cât primești pe curentul livrat în rețea cu prețul curentului tău. Dacă cel din rețea costă mai mult, consumul propriu economisește cel mai mult.',
            ),
            _unulDupaAltul,
            _bateriaCalcule,
            _uscatorCuCineva,
            (
              'Din 2027: contează cel mai mare sfert de oră al tău',
              'Din 1 ianuarie 2027, la Liechtensteinische Kraftwerke (LKW) plătești și pentru sfertul de oră din lună în care folosești cel mai mult curent: 2,10 CHF pe kW. Între 17:00 și 22:00, fiecare kWh costă cu 2,10 Rp mai mult. Pornește aparatele pe rând.',
            ),
            // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
            (
              'Injectare: prețul bursei pentru fiecare sfert de oră',
              'La plata după prețul pieței de la LKW, curentul injectat primește prețul bursei pentru fiecare sfert de oră, dar niciodată sub zero. În după-amiezile însorite prețul e adesea mic: atunci consumul propriu aduce cel mai mult.',
            ),
            (
              '303 ore cu preț sub zero',
              'În 2025, prețul la bursa de energie a fost sub zero timp de 303 ore. Cu atâtea panouri solare, se întâmplă tot mai des. Cel mai mic a fost pe 11 mai între 13:00 și 14:00.',
            ),
            (
              'Rețeaua costă mai puțin vara',
              'În 2027, rețeaua LKW costă 6,70 Rp pe kWh între 1 aprilie și 30 septembrie. Din octombrie până în martie costă 8,80 Rp pe kWh (fără TVA).',
            ),
            (
              'LKWfree: din 2027, un preț pe sfert de oră',
              'Din 2027, tariful dinamic LKWfree urmează prețul bursei pentru fiecare sfert de oră, plus 1,40 Rp pe kWh. Prețurile de mâine le vezi cu o zi înainte.',
            ),
            (
              'Alt tarif? Doar de la 1 ianuarie sau 1 iulie',
              'La LKW poți schimba tariful doar de la 1 ianuarie sau 1 iulie. Anunță cu două luni înainte: pentru 1 iulie, cel târziu la sfârșitul lui aprilie.',
            ),
            (
              'Panouri solare: 650 CHF pe kWp de la stat',
              'Pe un acoperiș existent statul dă 650 CHF pe kWp, deci 6500 CHF pentru 10 kWp. Comuna adaugă de obicei până la aceeași sumă. Întreabă la comuna ta.',
            ),
            (
              'Subvenție? Întâi aprobarea, apoi începi',
              'Începe montarea panourilor solare sau a pompei de căldură doar după ce subvenția e aprobată. Dacă începi mai devreme, pierzi dreptul la subvenție.',
            ),
            (
              'Boiler cu pompă de căldură: 750 CHF subvenție',
              'Pentru un boiler cu pompă de căldură pentru apă caldă statul dă 750 CHF. Se subvenționează un singur boiler pe locuință.',
            ),
            (
              'O clădire din trei produce curent solar',
              'La sfârșitul lui 2025, Liechtenstein avea 3852 de instalații solare, în total 87,1 MWp. Astfel, cam o treime din clădiri își produc singure curent solar.',
            ),
            (
              'Spală la 20 de grade',
              'Rufele nu foarte murdare se curăță bine la 20 de grade, spune LKW. Asta economisește până la 70% energie față de o spălare la 60 de grade.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Panouri plug-in: până la 600 W',
              'Sistemele solare plug-in mici sunt permise până la 600 de wați. Înregistrează-l pe al tău la LKW. LKW îți adaptează gratuit contorul.',
            ),
          ],
        Country.lu => const [
            (
              'Trimiți în rețea sau consumi?',
              'Verifică cât primești pe curentul livrat în rețea și compară cu prețul curentului tău. Dacă cel din rețea costă mai mult, consumul propriu aduce cel mai mult.',
            ),
            _unulDupaAltul,
            _bateriaCalcule,
            _uscatorCuCineva,
            // Weetjes editor Luxembourg (27 November 2026): sources in
            // data/weetjes_bronnen.dart.
            (
              'Plată fixă pentru instalații care pornesc în 2027',
              'Dacă instalația ta de până la 10 kWp începe să injecteze în rețea în 2027, plata fixă este de 0,1293 euro pe kWh. De la 10 la 30 kWp este de 0,1215 euro.',
            ),
            (
              'Klimabonus sau plată fixă',
              'Dacă primești Klimabonus pentru panouri solare noi, renunți la o plată fixă pentru curentul injectat în rețea. Surplusul îl poți totuși vinde la prețul pieței.',
            ),
            (
              'Klimabonus scăzut direct din factură',
              'De la 1 ianuarie 2027, Klimabonus pentru panouri solare noi, cu sau fără baterie, poate fi scăzut direct din factură. Firma trebuie să îți dea toată suma ca reducere.',
            ),
            (
              'Baterie de casă: până la 2.250 de euro Klimabonus',
              'Pentru o baterie de casă lângă panourile solare primești Klimabonus. Bateria trebuie să aibă cel puțin 2 kWh; de la 9 kWh primești maximul de 2.250 de euro.',
            ),
            (
              'Pompă de căldură: Klimabonus mai mare până la 30 iunie 2027',
              'Dacă comanzi o pompă de căldură pentru o locuință existentă cel târziu pe 30 iunie 2027, Klimabonus este mai mare. Factura trebuie atunci emisă cel târziu pe 31 decembrie 2028.',
            ),
            (
              'Contorul tău inteligent măsoară la fiecare sfert de oră',
              'Contorul Smarty de la Creos îți înregistrează consumul de curent la fiecare sfert de oră. Are o mufă pentru un ecran separat sau un sistem smart home.',
            ),
            (
              'Iulie: de șase ori mai mult soare decât decembrie',
              'Potrivit MeteoLux, în iulie soarele strălucește în medie de circa șase ori mai mult decât în decembrie. Iarna, panourile tale produc deci mult mai puțin.',
            ),
            (
              'Soarele este cea mai mare sursă de curent',
              'În 2025, 34% din curentul produs în Luxemburg a venit de la soare. Pentru prima dată, solarul a depășit eolianul.',
            ),
            (
              'Instalație mai veche? Treci gratuit la autoconsum',
              'Instalația ta mai veche livrează tot curentul în rețea? Poți trece fără costuri în plus la autoconsum. Pentru asta, contactează operatorul de rețea.',
            ),
            (
              'Uscător: alege „gata de călcat”',
              'Programul „gata de călcat” consumă mai puțină energie decât „gata de pus în dulap”. Și mai bine: usucă rufele afară și centrifughează-le bine înainte.',
            ),
            (
              'Ajutor la prețul curentului și în 2027',
              'Guvernul a convenit să plătească în continuare în 2027 4 cenți pe kWh (cu TVA) din prețul curentului tău. Se aplică gospodăriilor care consumă sub 25.000 kWh pe an.',
            ),
            (
              'Costuri de rețea: atenție la putere',
              'De la 1 ianuarie 2025, fiecare gospodărie are o putere de referință. Dacă folosești mai mult curent în același timp, partea în plus costă mai mult pe kWh. Pentru cele mai multe gospodării, diferența e deocamdată mică. Ajută să pornești aparatele unul după altul.',
            ),
          ],
        Country.gb => const [
            (
              'Energia ta solară valorează mai mult decât exportul',
              'Fiecare unitate (kWh) consumată de tine economisește cam 33p la plafonul de preț din ianuarie⁠–⁠martie 2027. Majoritatea tarifelor de export plătesc între 3p și 15p pe unitate.',
            ),
            (
              'Verifică cât plătește tariful tău de export',
              'Furnizorii mari trebuie să-ți plătească mai mult de 0p pentru fiecare unitate exportată. Unii plătesc doar cam 3p; tarifele pentru propriii clienți plătesc adesea 12p până la 15p. Furnizorul de export nu trebuie să fie același cu furnizorul de curent.',
            ),
            (
              'Feed-in Tariff vechi? Fiecare unitate consumată contează',
              'Cu un Feed-in Tariff vechi și fără contor de export, exportul tău se socotește de obicei ca jumătate din ce produc panourile. Dacă consumi mai mult acasă, plata nu scade.',
            ),
            (
              'Panourile plug-in sunt permise din 27 august 2026',
              'În Anglia, Scoția și Țara Galilor poți folosi un kit plug-in aprobat de până la 800 W pe locuință. Cumpără un kit complet. În Irlanda de Nord nu e încă permis.',
            ),
            (
              'Fără TVA la electricitate până la 31 martie 2027',
              'Nu se plătește TVA la electricitatea casnică între 1 octombrie 2026 și 31 martie 2027. Panourile solare și bateriile montate de un instalator au și ele TVA 0% până atunci.',
            ),
            (
              'Irlanda de Nord: consumul propriu aduce cel mai mult',
              'Power NI cere cam 34p pe unitate cu TVA din iulie 2026. Pentru export plătește 11,88p pe unitate între 1 octombrie 2026 și 30 septembrie 2027, o dată pe an.',
            ),
            (
              'Mașină electrică: încărcarea poate porni mai târziu',
              'Stațiile noi de încărcare de acasă evită implicit orele aglomerate din zilele lucrătoare. Poți schimba asta. Pot porni și cu până la o jumătate de oră mai târziu. Încărcarea poate începe deci după ora afișată.',
            ),
            (
              'Pornește uscătorul doar când e cineva acasă',
              'Pompierii din Cornwall recomandă să nu lași niciodată mașina de spălat sau uscătorul să meargă noaptea sau nesupravegheate. Pompierii din Londra recomandă să cureți filtrul uscătorului după fiecare încărcătură.',
            ),
            (
              'Uscător cu pompă de căldură? Verifică rechemarea',
              'Pompierii din Londra cer să nu mai folosești anumite uscătoare cu pompă de căldură Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona și Montpellier. Verifică-l pe al tău și dă-l la modificat.',
            ),
            // GB weetjes editor (27 November 2026): ten sourced facts,
            // see weetjes_bronnen.dart.
            (
              'Economy 7: orele ieftine sunt de obicei noaptea',
              'Cu Economy 7 ai în fiecare noapte șapte ore mai ieftine, de obicei de la 00:00 la 07:00. Orele exacte depind de furnizor și de contor. Uită-te pe factură.',
            ),
            (
              'Curentul e cel mai scump seara devreme',
              'Pe piața angro, curentul e de obicei cel mai scump la vârful de seară și cel mai ieftin noaptea. Ofgem numește intervalul 16:00–19:00 vârful de seară.',
            ),
            (
              'Bani dacă folosești mai puțin curent la ore aglomerate',
              'Cu Demand Flexibility Service de la NESO, care conduce sistemul energetic, furnizorul te poate răsplăti dacă folosești mai puțin curent la orele aglomerate. Ai nevoie de un contor inteligent. Dacă sari peste, nu te costă nimic.',
            ),
            (
              'Cât de curat e curentul tău? Vezi cu zile înainte',
              'NESO prognozează pentru fiecare regiune din Marea Britanie cât de curat e curentul, cu peste patru zile înainte, pe carbonintensity.org.uk. Pornește aparatele când curentul e cel mai curat.',
            ),
            (
              'Pornire întârziată: cel mult o zi înainte',
              'Prin lege, pornirea întârziată a unei mașini de spălat, mașini de spălat cu uscător sau mașini de spălat vase noi nu se poate seta cu mai mult de o zi înainte. Deci pregătește-o cel mai devreme cu o zi înainte de orele însorite.',
            ),
            (
              'Panouri plug-in în Anglia: nu pe lemn',
              'Fără autorizație de construire, un kit solar plug-in în Anglia nu poate fi prins de un perete, balcon, gard sau poartă din lemn, nici de o placare din lemn. Alege un loc care nu e din lemn.',
            ),
            (
              'Fără impozit pe venit pentru curentul solar vândut',
              'Nu plătești impozit pe venit pentru curentul pe care îl vinzi de la panourile casei tale. Condiția: să nu plănuiești să produci mult mai mult curent decât consumă casa.',
            ),
            (
              'Shetland: mai e mai însorit decât iunie',
              'În Lerwick, în insulele Shetland, soarele strălucește în medie cam 192 de ore în mai, mai mult decât în iunie (148 de ore). În decembrie sunt doar cam 21 de ore.',
            ),
            (
              'Irlanda de Nord: Economy 7 se mută odată cu ceasul',
              'La Power NI cele șapte ore ieftine sunt între 01:00 și 08:00 la ora de iarnă și între 02:00 și 09:00 la ora de vară. Se mută când se schimbă ora.',
            ),
            (
              'Irlanda de Nord: mai e luna cea mai însorită',
              'În Irlanda de Nord soarele strălucește cel mai mult în mai și cel mai puțin în decembrie. Iulie și august au adesea mai puțin soare decât ai crede, cu mai mulți nori și vânt de vest.',
            ),
          ],
        Country.fr => const [
            (
              'Energia ta solară valorează cam 0,19 € pe kWh',
              'Curentul din rețea costă cam 0,20 € pe kWh (tarif Bleu Base de la 1 august 2026). Sistemele noi (din 5 iunie 2026) primesc doar 0,011 € pentru fiecare kWh livrat în rețea.',
            ),
            (
              'Nu mai există bonus solar pentru sistemele noi',
              'Din 5 iunie 2026, sistemele noi nu mai primesc „prime à l’autoconsommation”, iar plata pentru injectare a scăzut la 0,011 € pe kWh. Contractele mai vechi își păstrează tariful 20 de ani.',
            ),
            (
              'Orele ieftine se mută după-amiaza',
              'Enedis mută o parte din „heures creuses” după-amiaza, în funcție de anotimp. Verifică-ți factura: orele tale s-ar putea să se fi schimbat.',
            ),
            (
              'Kit solar plug-in: anunță mai întâi Enedis',
              'Un kit solar plug-and-play trebuie declarat la Enedis prin acordul gratuit CACSI. Curentul livrat în rețea nu se plătește. Așa că pornește aparatele cât timp kitul produce.',
            ),
            (
              'Tempo: păstrează soarele pentru zilele roșii',
              'Cu opțiunea Tempo, curentul la orele de vârf în cele 22 de zile roșii costă peste 0,70 € pe kWh. Într-o zi roșie, pornește aparatele cu energie solară sau în orele ieftine (circa 0,16 € pe kWh), ori așteaptă o zi albastră.',
            ),
            (
              'Pornește uscătorul doar când ești acasă',
              'Un pompier recomandă să nu folosești uscătorul când ești plecat sau dormi. Curăță filtrul de scame după fiecare folosire. Fiecare casă are nevoie de un detector de fum.',
            ),
            // French weetjes editor (research of 27 November 2026).
            (
              'Panouri pe acoperiș? Întâi la primărie',
              'Pentru panouri solare pe un acoperiș depui întâi o „déclaration préalable” la mairie. Cu dosarul complet, primăria are 1 lună să răspundă. Dacă nu răspunde la timp, de obicei e un da.',
            ),
            (
              'TVA de 5,5% la sistemele solare mici',
              'Panourile de până la 9 kW pe o locuință au TVA 5,5% în loc de 20%. Instalatorul trebuie să fie certificat, iar curentul trebuie folosit pe loc. O baterie de casă nu intră aici.',
            ),
            (
              'Până la 3 kWp: fără impozit pe curentul vândut',
              'Banii pentru curentul unui sistem de până la 3 kWp sunt scutiți de impozit pe venit și de contribuții sociale. Se aplică la vânzarea totală sau doar a surplusului, dacă sistemul nu e folosit profesional.',
            ),
            (
              'Tempo: culoarea de mâine la 10:30',
              'RTE publică în fiecare zi la 10:30 culoarea Tempo pentru ziua următoare. Așa știi la timp dacă e mai bine să pornești mașina de spălat azi sau mâine.',
            ),
            (
              '24 și 31 decembrie nu sunt niciodată roșii',
              'Din 1 noiembrie 2026, 24 și 31 decembrie nu mai pot fi zile Tempo roșii. Pot fi totuși albastre sau albe.',
            ),
            (
              'Noaptea mereu cel puțin 5 ore ieftine',
              'Chiar și cu ore ieftine după-amiaza, noaptea păstrezi cel puțin 5 ore ieftine la rând, între 23:00 și 07:00.',
            ),
            (
              'Boiler cu programator? Reglează-l tu',
              'Un boiler legat la contor urmează singur noile ore ieftine. Dacă folosești un programator manual, nu uita să-l schimbi când se schimbă orele tale.',
            ),
            (
              'Tariful reglementat se schimbă în februarie și august',
              'Tariful Bleu se schimbă de două ori pe an, în februarie și în august. Verifică atunci dacă mutarea consumului mai economisește la fel de mult.',
            ),
            (
              'La prânz curentul costă uneori mai puțin decât nimic',
              'În 2025, prețul angro a fost negativ timp de 513 ore, mai ales la prânz din aprilie până în august. Cu un preț fix, nu vezi asta pe factură.',
            ),
            (
              'Sudul are aproape de două ori mai mult soare',
              'Brest și Rouen au cam 1.500 de ore de soare pe an, Marsilia cam 2.800. Cu cât locuiești mai la sud, cu atât panourile tale fac mai mult curent.',
            ),
            (
              'EcoWatt: prognoza meteo pentru curent',
              'EcoWatt, de la RTE și ADEME, arată cât de încărcată e rețeaua. Verde: nicio alertă. Portocaliu: rețeaua e tensionată. Roșu: foarte tensionată, iar fără consum mai mic vor fi întreruperi.',
            ),
            (
              'Baterie de casă: rar rentabilă în Franța',
              'Potrivit photovoltaique.info, o baterie pentru propriul curent solar e rar rentabilă în Franța, pentru că e scumpă. Mai bine pornește aparatele când e soare.',
            ),
          ],
        Country.dk => const [
            (
              'Consumul propriu bate încă vânzarea',
              'Surplusul se plătește la prețul pieței pe oră, adesea doar cam 20 de øre pe kWh la prânz, primăvara. Curentul cumpărat costă mult mai mult, pentru că se adaugă tarifele de rețea și TVA.',
            ),
            (
              'Evită intervalul 17:00⁠–⁠21:00 iarna',
              'De la 1 octombrie la 31 martie, majoritatea operatorilor de rețea cer tariful cel mai mare între 17:00 și 21:00. La Radius, în iarna 2026\u2060–\u206027, sunt cam 100 øre pe kWh, față de cam 11 øre noaptea.',
            ),
            (
              'Taxa pe electricitate e aproape zero în 2026 și 2027',
              'Elafgift e cam 1 øre pe kWh de la 1 ianuarie 2026 la 31 decembrie 2027. Înainte era cam 90 de øre. Curentul e mai ieftin, așa că mutarea consumului la soare economisește ceva mai puțin.',
            ),
            (
              'Panouri de balcon: nu într-o priză obișnuită',
              'În Danemarca, panourile solare nu pot fi conectate printr-o priză și un ștecăr obișnuite. Panourile de balcon sunt permise doar dacă un electrician autorizat le conectează ca pe un sistem normal.',
            ),
            (
              'Uscător: detector de fum și filtru curat',
              'Potrivit Bolius, un detector de fum care funcționează poate salva vieți la un incendiu: testează-l des. Curăță filtrul de scame al uscătorului după fiecare încărcătură.',
            ),
            (
              'Tariful de rețea se schimbă în cursul zilei',
              'Potrivit Forbrugerrådet Tænk, tariful de rețea se schimbă în cursul zilei, cu preț fix sau variabil. Iarna este de obicei cel mai mare între 17:00 și 21:00. Mută ce poți în orele cele mai ieftine.',
            ),
            // Denmark weetjes editor (27 November 2026): researched facts with official sources.
            (
              'Nu opri congelatorul în orele scumpe',
              'Agenția daneză pentru energie spune: nu opri congelatorul ca să economisești câteva coroane. Mâncarea se păstrează mai prost, iar apoi congelatorul consumă mai mult curent ca să se răcească din nou.',
            ),
            (
              'Un program eco lung consumă mai puțin',
              'Un program scurt de mașină de spălat vase consumă adesea mai multă energie decât un program eco lung, spune Sparenergi. Alege eco și lasă-l să meargă liniștit cât e soare.',
            ),
            (
              'Pornirea întârziată nu costă aproape nimic',
              'O mașină de spălat care așteaptă ora de pornire consumă doar câțiva wați, spune Sparenergi. Pornirea mai târziu merită chiar și cu preț fix pe kWh: transportul curentului e mai ieftin noaptea.',
            ),
            (
              'Cel mai mult soare lângă Kattegat și pe Bornholm',
              'În Danemarca soarele strălucește în medie cam 1.669 de ore pe an (1991–2020). Regiunea Kattegat și Bornholm au cel mai mult soare, centrul Iutlandei cel mai puțin.',
            ),
            (
              'În iunie, de cinci ori mai mult soare decât în decembrie',
              'De obicei soarele strălucește cam 227 de ore în iunie și doar cam 43 de ore în decembrie (DMI, 1991–2020). Iarna, panourile produc deci mult mai puțin curent.',
            ),
            (
              'Panourile merg și fără soare vizibil',
              'Danemarca nu e țara cu cele mai multe ore de soare. Totuși energia solară merge bine acolo, spune Energistyrelsen: soarele nu trebuie să fie vizibil ca panourile să producă.',
            ),
            (
              'Primul parc eolian marin din lume',
              'Primul parc eolian marin din lume e danez: Vindeby, în largul Lollandului, din 1991. Azi peste 40% din curentul danez vine de la turbine eoliene.',
            ),
            (
              'Cam 175.000 de instalații solare',
              'La 30 septembrie 2026, Danemarca avea 175.455 de instalații solare conectate la rețea, în total cam 5.468\u00A0MW.',
            ),
            (
              'O mașină din patru e electrică',
              'La sfârșitul lui octombrie 2026, Danemarca avea 741.200 de mașini electrice: 24,9% din toate autoturismele. Aproape 9 din 10 sunt ale gospodăriilor.',
            ),
            (
              'Mașina la o priză: cel mult 6\u00A0A',
              'O priză daneză obișnuită suportă mult timp doar 6\u00A0A, spune Sikkerhedsstyrelsen. Mai bine: un circuit de încărcare cu diferențial propriu, făcut de un electrician autorizat (Bolius).',
            ),
            (
              'Deducere pentru montarea panourilor sau a pompei de căldură',
              'Manopera pentru panouri solare (și cu baterie) sau o pompă de căldură intră la håndværkerfradrag: până la 9.200\u00A0kr. de persoană în 2027 (9.000\u00A0kr. în 2026). Materialele nu contează; nu plăti cash.',
            ),
            (
              'Vânzarea curentului solar: fără impozit până la 7.000\u00A0kr.',
              'Curentul pe care îl folosești tu e scutit de impozit. Dacă vinzi de peste 7.000\u00A0kr. pe an, de regulă 60% din partea de peste contează ca venit (Skattestyrelsen).',
            ),
          ],
        Country.world => const [
            (
              'Consumul propriei energii solare aduce adesea cel mai mult',
              'Verifică cât primești pe curentul livrat în rețea și cât plătești pe curentul din rețea. Cumpărarea costă mai mult? Atunci folosește-ți propriul curent când e soare.',
            ),
            (
              'Regulile diferă de la o țară la alta',
              'Compensarea (net metering), plata pentru injectare, panourile plug-in și tarifele de rețea diferă de la țară la țară și uneori de la o regiune la alta. Întreabă operatorul de rețea sau furnizorul de energie ce se aplică la tine.',
            ),
            (
              'Panouri plug-in: verifică mai întâi regulile',
              'În unele țări poți conecta tu panouri mici direct la priză. În altele, doar un electrician le poate racorda.',
            ),
            (
              'Uscătorul: doar când ești acasă',
              'Pornește uscătorul doar când ești acasă și nu dormi. Curăță filtrul de scame după fiecare folosire. Asigură-te că ai un detector de fum care funcționează.',
            ),
            (
              'Prognoza poate fi mai puțin precisă aici',
              'Aici prognoza vine dintr-un model meteo, nu din măsurători din apropiere. Un nor poate veni mai devreme sau mai târziu decât arată modelul. Uită-te și tu la cer.',
            ),
            // World weetjes of 27 November 2026 (world weetjes editor),
            // sources in weetjes_bronnen.dart.
            (
              'Emisfera sudică: vara în jurul lui decembrie',
              'Locuiești la sud de ecuator? Acolo vara vine în jurul lui decembrie, iar iarna în jurul lui iunie. Lunile cele mai însorite cad în jurul Anului Nou.',
            ),
            (
              'În ianuarie Pământul e cel mai aproape de soare',
              'Totuși, în nord e iarnă atunci. Anotimpurile vin din înclinarea Pământului, nu din distanța față de soare.',
            ),
            (
              'Amiaza solară se mută de-a lungul anului',
              'Momentul în care soarele e cel mai sus se numește amiază solară. Se mută de-a lungul anului, deci nu cade în fiecare zi la aceeași oră.',
            ),
            (
              'Panourile solare iubesc frigul',
              'Celulele solare merg de obicei cel mai bine la temperaturi scăzute. O zi însorită și răcoroasă e deci bună pentru panourile tale.',
            ),
            (
              'Spălat: cea mai mare parte a energiei încălzește apa',
              'Circa 90% din energia unei mașini de spălat merge la încălzirea apei. O spălare mai rece folosește mult mai puțin curent.',
            ),
            (
              'Mașina de spălat vase: plină și fără clătire',
              'O mașină de spălat vase folosește cam la fel de mult curent și apă pe jumătate plină sau plină. Clătitul dinainte adaugă apă și energie: doar curăță resturile.',
            ),
            (
              'Uscător cu pompă de căldură: mult mai puțin curent',
              'Un uscător cu pompă de căldură folosește cu circa 70% mai puțină energie decât un uscător obișnuit.',
            ),
            (
              'Prima celulă solară practică e din 1954',
              'Cercetătorii de la Bell Telephone din SUA au făcut în 1954 prima celulă solară cu adevărat utilizabilă. Panourile tale pornesc de acolo.',
            ),
            (
              'În 2025 soarele a depășit vântul',
              'În 2025 panourile solare au produs pentru prima dată în lume mai mult curent decât turbinele eoliene: 2.778 TWh, cu 30% mai mult decât în 2024.',
            ),
            (
              'Aproape peste tot 3–5 kWh pe zi',
              '93% dintre oameni trăiesc într-o țară unde 1 kWp de panouri dă în medie 3–5 kWh pe zi. În țările însorite producția se schimbă adesea puțin de-a lungul anului.',
            ),
            (
              'Spania: tot weekendul are ore ieftine',
              'Cu tariful spaniol 2.0TD, sâmbăta, duminica și sărbătorile naționale cu dată fixă sunt ore ieftine toată ziua. În zilele lucrătoare curentul e cel mai scump de la 10:00 la 14:00 și de la 18:00 la 22:00 (Ceuta și Melilla: cu o oră mai târziu).',
            ),
            (
              'Ontario: curent foarte ieftin noaptea',
              'Cu tariful Ultra-Low Overnight din Ontario (Canada), curentul costă 3,7 cenți pe kWh în fiecare noapte de la 23:00 la 07:00. În zilele lucrătoare de la 16:00 la 21:00 costă 37,7 cenți. Prețuri în cenți canadieni, stabilite de OEB de la 1 noiembrie 2026.',
            ),
            (
              'SUA: nu mai există credit fiscal pentru panouri',
              'În SUA, creditul fiscal federal de 30% nu se aplică panourilor solare sau bateriilor de casă puse în funcțiune după 31 decembrie 2025.',
            ),
            (
              'Eclipsă totală de soare pe 2 august 2027',
              'Pe 2 august 2027 soarele e acoperit complet până la 6 minute și 23 de secunde, printre altele în Maroc, Spania, Egipt și Arabia Saudită. Panourile tale produc atunci o vreme mult mai puțin.',
            ),
          ],
      };

  @override
  String get hulpMelding => 'Notificarea nu vine?';
  @override
  String get hulpIntro =>
      'Android limitează aplicațiile pe care nu le-ai deschis de o vreme. '
      'Așa notificările continuă să vină:';
  @override
  String get hulpAlleTelefoons => 'Toate telefoanele';
  @override
  List<String> get hulpAlleStappen => const [
        'Deschide SunMoment din când în când — așa aplicația rămâne „activă” pentru Android.',
        'Setări → Aplicații → SunMoment → Baterie → alege „Fără restricții” sau dezactivează „Întrerupe activitatea în aplicațiile nefolosite”.',
        'Verifică dacă notificările sunt pornite: Setări → Aplicații → SunMoment → Notificări.',
      ];
  @override
  List<String> get hulpSamsung => const [
        'Setări → Baterie → Limite de utilizare în fundal → scoate SunMoment din „Aplicații în repaus” și „Aplicații în repaus profund”.',
      ];
  @override
  List<String> get hulpXiaomi => const [
        'Setări → Aplicații → SunMoment → Economisire baterie → „Fără restricții”.',
        'Activează „Pornire automată” pentru SunMoment.',
      ];
  @override
  List<String> get hulpOnePlus => const [
        'Setări → Baterie → Avansat → dezactivează optimizarea pentru SunMoment.',
        'Activează „Pornire automată” pentru SunMoment.',
      ];
  @override
  String get hulpSlot =>
      'Tot nu vine notificarea? Atunci deschide tu aplicația: vezi mereu cel mai nou plan.';
  @override
  String get grpPlaats => 'Locație';
  @override
  String get grpDak => "Panouri și baterie";
  @override
  String get grpApparaten => 'Aparate';
  @override
  String get grpHulp => 'Ajutor și informații';
  @override
  String get gekochtKort => 'Cumpărat';
  @override
  String get gratisHierKort => 'Gratuit pe acest telefon';
  @override
  String get gratisHier =>
      'Google Play nu poate vinde aplicația pe telefonul tău, așa că aici totul e gratuit.';
  @override
  String get geenApparatenKort => 'Încă niciun aparat';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Oprite'
          : [
              if (ochtend != null) 'dimineața $ochtend',
              if (avond != null) 'seara $avond'
            ].join(' · ');
  @override
  String get nuLabel => 'acum';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'însorit',
        DayVerdict.wisselend => 'parțial însorit',
        DayVerdict.weinigZon => 'puțin soare',
      };
  @override
  String get programmaDuurVraag =>
      'Cât durează programul pe care îl alegi de obicei? (apare pe afișaj)';
  @override
  String get programmaDuurEco =>
      'Un program eco durează adesea între 3 și 4\u00A0ore.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'Nu mai e loc la soare ${isToday ? 'azi' : 'mâine'} pentru: $names.';
  @override
  String get timerStapVraag =>
      "În ce pași merge temporizatorul tău?";
  @override
  String timerStapHint(String uur) =>
      "Întâi din jumătate în jumătate de oră, apoi din oră în oră? Alege „$uur”.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Peste $grens, temporizatorul acestei mașini merge din oră în oră. La pași, alege „$uur”.";
  @override
  String timerMerkStapVan(String uren) =>
      "Temporizatorul acestei mașini merge în pași de $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Maximul diferă de la un model la altul.";
  @override
  String get timerLetOpKop =>
      "Mașina face altceva?";
  @override
  String get timerLetOpStart =>
      "Nu începe numărătoarea? Vezi dacă ușa e bine închisă și dacă ai apăsat pe start.";
  @override
  String get timerLetOpMeteen =>
      "Pornește imediat? Timpul ales e mai scurt decât programul. Alege un timp mai lung.";
  @override
  String get timerLetOpUit =>
      "Ai oprit-o sau s-a luat curentul? Atunci temporizatorul se pierde adesea. Setează-l din nou.";
  @override
  String get timerLetOpSlot =>
      "Butoanele nu reacționează? Poate e pornită blocarea pentru copii. De obicei se oprește ținând apăsat câteva secunde butonul cu lacăt.";
  @override
  String get timerLetOpWasmiddel =>
      "Rufele trebuie să aștepte mult? Mai bine detergent pudră decât lichid.";
  @override
  String get accuVeilig =>
      "Încarcă bateria unei biciclete, trotinete sau unui scuter doar când ești acasă și nu dormi. Scoate-o din priză când e plină.";
  @override
  String get voorbeeldAirco =>
      "Aer cond. mobil";
  @override
  String get voorbeeldBroodbakmachine =>
      "Mașină de pâine";
  @override
  String get voorbeeldStep =>
      "Trotinetă electrică";
  @override
  String get voorbeeldScooter =>
      "Scuter electric";
  @override
  String get voorbeeldSlowcooker =>
      "Slow cooker";
  @override
  String get voorbeeldWasDroog =>
      "Mașină spălat-uscat";
  @override
  String get timerMerkStopUit =>
      "Vrei să anulezi? Oprește mașina.";
  @override
  String get timerMerkStopNul =>
      "Vrei să anulezi? Apasă butonul temporizatorului până când nu mai apare niciun timp.";
  @override
  String get timerMerkStopPauze =>
      "Vrei să anulezi? Apasă întâi start/pauză, apoi pune timpul pe zero.";
  @override
  String get timerMerkStopStart =>
      "Vrei să anulezi? Ține apăsat butonul de start câteva secunde.";
  @override
  String get timerMerkStopTimer =>
      "Vrei să anulezi? Ține apăsat butonul temporizatorului câteva secunde.";
  @override
  String get timerMerkStopProgramma =>
      "Vrei să anulezi? Alege alt program.";
  @override
  String get timerMerkStopMeteen =>
      "Dacă apeși apoi încă o dată butonul temporizatorului, programul începe imediat.";
  @override
  String get timerMerkStroomWeg =>
      "S-a luat curentul sau a fost scoasă din priză? Temporizatorul s-a pierdut. Setează-l din nou.";
  @override
  String get timerMerkStroomKlok =>
      "S-a luat curentul? Potrivește din nou ceasul și temporizatorul.";
  @override
  String get timerMerkStroomBlijft =>
      "Ceasul merge mai departe și când se ia curentul.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Nu pune un programator sau alt întrerupător între priză și această mașină. Manualul interzice asta.";
  @override
  String get timerMerkTeKort =>
      "Timpul e mai scurt decât programul? Atunci începe imediat.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: cu pași de $stap la temporizator nu încape în orele cu soare. Poți porni aparatul manual la $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Alegi pe ceas doar o oră de început. Ia-o din aplicație.";
  @override
  String get timerMerkVensterUren =>
      "Alegi pe ceas o oră de început și apoi un număr de ore. Numără orele de la început până la sfârșit în aplicație.";
  @override
  String get timerMerkStopKnop =>
      "Vrei să anulezi? Apasă încă o dată butonul temporizatorului.";
  @override
  String get timerMerkSlotOpen =>
      "Stația de încărcare este blocată? Atunci încărcarea nu începe. Deblocheaz-o mai întâi.";
  @override
  String get timerMerkLaadklep =>
      "Conectează cablul și încuie mașina. Apoi apasă, în cel mult un minut, butonul din clapeta de încărcare. Abia atunci mașina așteaptă.";
  @override
  String get timerMerkVenster =>
      "Alegi pe ceas o oră de început și una de sfârșit. Ia-le din aplicație.";
  @override
  String get timerLetOpSchakelklok =>
      "Nu conecta mașina de spălat, uscătorul sau mașina de spălat vase la un programator sau la o priză inteligentă. Mulți producători interzic asta. Folosește temporizatorul mașinii.";
  @override
  String timerMerkFout(String modellen) =>
      "Ai $modellen, fabricată din august până în noiembrie 2024? Din cauza unui defect poate începe imediat. Producătorul o repară gratuit.";
  @override
  String get timerMerkStap10 =>
      "Această mașină se reglează în pași de zece minute.";
  @override
  String get timerMerkEenSchema =>
      "Și stația ta de încărcare are un program orar? Pornește doar unul, altfel mașina s-ar putea să nu se încarce.";
  @override
  String get apparaatRijstkoker =>
      "Aparat de gătit orez";
  @override
  String get apparaatAirco =>
      "Aer condiționat";
  @override
  String get timerMerkAlle =>
      "Toate";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h h';
    return h == 0 ? '½ h' : '$h½ h';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days,
          one: 'Probă: mai e $days zi',
          few: 'Probă: mai sunt $days zile',
          other: 'Probă: mai sunt $days de zile')
      : 'Perioada de probă gratuită e aproape gata';
  @override
  String get ongedaanMaken => 'Anulează';
  @override
  String get apparatenKiezen => 'Alege aparatele';
  @override
  String get kiesMinstensEen => 'Alege cel puțin un aparat.';
  @override
  String get apparaatWeg => 'Aparat șters.';
  @override
  String get naamNodig => 'Completează mai întâi un nume';
  @override
  String get prijzenWissen => 'Șterge prețurile';
  @override
  String get ogBatterijPerDag => 'Bateria pe zile';
  @override
  String get nachtMagWel => 'Noaptea e în regulă';
  @override
  String get faqNietGevonden => 'Nu s-a găsit nicio întrebare.';
  @override
  String get faqZoeken => 'Caută în întrebări';
  @override
  String get accuInvullen => 'Introdu bateria de casă';
  @override
  String get feedbackEerstBericht => 'Scrie mai întâi mesajul';
  @override
  String get widgetHandmatig =>
      'Nu merge? Ține apăsat pe ecranul de pornire și alege Widgeturi → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Nu mai devreme de $tijd: notificarea de seară e despre mâine.';
  @override
  String get huisNietBijgewerkt =>
      'Încă neactualizat. Încearcă din nou mai târziu.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Nu există conexiune la internet. Familia va fi actualizată imediat ce există din nou conexiune.';
  @override
  String get aiSyncHalf =>
      'Ce au făcut ceilalți din familie a sosit. Ce a făcut acest telefon se trimite data viitoare.';
  @override
  String get aiWachttijdVoorbij =>
      'Timpul de așteptare a trecut. Încearcă din nou acum.';
  @override
  String get aiNieuweCodeLater =>
      'Celelalte telefoane vor afla imediat ce există din nou conexiune.';
  @override
  String get huisNuBijwerken => 'Actualizează acum';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Copie de rezervă automată';
  @override
  String get backupUitleg =>
      'Aplicația pune singură o copie a datelor tale într-un dosar pe care îl alegi, de exemplu Documente sau cardul SD. Face asta când deschizi aplicația: o dată pe săptămână și, după o schimbare, cel mult o dată pe zi. Rămân cele mai noi 2 copii. Înainte să deschizi un fișier, aplicația pune acolo și o copie. Aceasta rămâne până o ștergi tu. Nu ai nevoie de cont, iar aplicația nu ne trimite nimic. Dosarul e doar pe acest telefon? Atunci pierzi copia dacă telefonul se pierde sau se strică. Alege deci mai bine cardul SD, sau mută din când în când fișierele și în alt loc.';
  @override
  String backupMap(String map) => 'Dosar: $map';
  @override
  String backupLaatste(String datum) => 'Ultima copie: $datum';
  @override
  String get backupNogGeen =>
      'Încă nicio copie.';
  @override
  String get backupNu =>
      'Fă o copie acum';
  @override
  String get backupAndereMap =>
      'Alege alt dosar';
  @override
  String get backupGeenToegang =>
      'Aplicația nu mai ajunge la dosar. Alege din nou dosarul.';
  @override
  String get backupMislukt =>
      'Ultima copie nu a reușit. Aplicația încearcă din nou mai târziu.';
  @override
  String get backupNietNodig =>
      "Acum nu s-a făcut o copie de rezervă nouă. Ultima copie este încă în dosarul tău.";
  @override
  String get backupNuNiet =>
      "Nu s-a făcut acum nicio copie. Încearcă din nou mai târziu.";
  @override
  String get backupTerugzetten =>
      'Restaurezi? Atinge „$verhuisOpenen” și alege cel mai nou fișier din acel dosar.';
  @override
  String get backupIphone =>
      'Pe iPhone sau iPad, datele tale sunt în copia de rezervă a dispozitivului (iCloud sau calculatorul), dacă ai activat-o.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Azi e totuși cineva acasă"
      : "Mâine e totuși cineva acasă";
  @override
  String nogEenWas(String van, String tot) =>
      "Mai ai o spălare? Pornește-o între $van și $tot și merge și ea mai mult pe soare.";
  @override
  String nogTeKomen(String kwh) => "Mai urmează: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Merge și: pornire la $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'O traducere mai bună? Spune-ne';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Un kWh pe care îl folosești tu valorează cu aproximativ $bedrag mai mult decât un kWh pe care îl dai în rețea.";
  @override
  String get regelWaardeSchatting =>
      "Este o estimare prudentă. Am calculat-o noi, cu sursa de mai jos.";
  @override
  String regelTotEnMet(String datum) =>
      "Se aplică până la $datum inclusiv";
  @override
  String get regelAlleenOnderzoek =>
      "Nu am găsit o sursă oficială. Aceasta vine din propria noastră cercetare.";
  @override
  String get regelSalderenUitleg =>
      "Poți scădea curentul pe care îl dai în rețea din curentul pe care îl iei din rețea.";
  @override
  String get regelIedereenSaldeert =>
      "Aici toți cei cu panouri solare au compensare.";
  @override
  String get regelPiekKwartier =>
      "O parte din taxa ta de rețea depinde de sfertul de oră cu cel mai mare consum al tău din lună. Multe aparate mari pornite deodată o scumpesc.";
  @override
  String get regelPiekVermogen =>
      "Folosești deodată mai mult curent decât puterea ta de referință? Atunci partea în plus costă mai mult pe kWh. Pentru majoritatea gospodăriilor, deocamdată contează puțin.";
  @override
  String regelStekkerTot(int watts) =>
      "Un kit de panouri plug-in poate livra în total cel mult $watts\u00A0W.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Doar pentru cei care au încă vechiul sistem: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Compensarea nu mai există";
  @override
  String get regelFeitSalderen =>
      "Compensarea nu mai există. Plătești taxa pe energie și TVA pentru tot curentul pe care îl iei din rețea. Curentul dat în rețea nu se mai scade.";
  @override
  String get regelFeitMinimumTitel =>
      "Plata minimă pentru curentul dat în rețea";
  @override
  String get regelFeitMinimum =>
      "Ai un singur furnizor pentru consum și pentru curentul dat în rețea, și un branșament obișnuit de locuință? Atunci primești pentru curentul dat în rețea cel puțin jumătate din prețul convenit pentru curent (fără taxa pe energie și TVA). Această regulă se aplică în 2027, 2028 și 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Costuri pentru curentul dat în rețea";
  @override
  String get regelFeitKosten =>
      "Furnizorul tău cere bani pentru curentul pe care îl dai în rețea? Din 2027, aceste costuri apar pe factură pe kWh. În contract scrie cum le calculează furnizorul.";
  @override
  String get regelFeitBatterijTitel =>
      "Taxă dublă pe energie cu o baterie de casă";
  @override
  String get regelFeitBatterij =>
      "Ai o baterie de casă? Din 2027, furnizorul tău poate evita să plătești de două ori taxa pe energie pentru curentul pe care îl stochezi și apoi îl dai înapoi în rețea. Nu este obligat să facă asta. Întreabă-ți furnizorul.";
  @override
  String get regelFeitTijdTitel =>
      "Ofertă cu prețuri în funcție de oră";
  @override
  String get regelFeitTijd =>
      "Furnizorii mari trebuie să îți ofere o ofertă al cărei preț se schimbă în funcție de ora din zi, dacă ai un contor inteligent. Cere-o furnizorului tău.";
  @override
  String get regelFeitOverschotTitel =>
      "Surplus compensat lunar";
  @override
  String get regelFeitOverschot =>
      "Cu compensarea simplificată, energia pe care o injectezi în rețea se compensează lunar și nu valorează niciodată mai mult decât energia luată din rețea în luna respectivă. Ce rămâne se pierde.";
  @override
  String get regelFeitNegatiefTitel =>
      "Fără plată la prețuri negative";
  @override
  String get regelFeitNegatief =>
      "Panourile solare mai noi pot să nu primească plată pentru energia livrată în rețea cât timp prețul bursei este negativ. Folosește atunci propria energie solară, de exemplu pentru mașina de spălat.";
  @override
  String get regelFeitExportgrensTitel =>
      "Cel mult 60% livrat în rețea";
  @override
  String get regelFeitExportgrens =>
      "Până la montarea unui contor inteligent, panourile pornite înainte de 2027, cu tarif de injecție, pot fi limitate să livreze 60% din puterea lor. Restul se pierde: la prânz, în zilele însorite, folosește-l tu, de exemplu pentru mașină, boiler sau baterie.";
  @override
  String get regelFeitExportHelftTitel =>
      "Panouri din 2027: cel mult 50% livrat în rețea";
  @override
  String get regelFeitExportHelft =>
      "Panourile pornite în 2027 sau mai târziu pot fi limitate să livreze 50% din puterea lor până la montarea unui contor inteligent cu unitate de control. De la 20\u00A0kWp, limita poate rămâne și după aceea. Până la 2\u00A0kWp, limita nu se aplică. Folosește tu restul la prânz, în zilele însorite.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Tarif de rețea după oră";
  @override
  String get regelFeitNettariefTijd =>
      "Cu o pompă de căldură, o stație de încărcare sau o baterie pe care operatorul de rețea o poate comanda (§ 14a) și un contor inteligent, poți alege un tarif de rețea care se schimbă după oră. Operatorul tău de rețea stabilește orele în fiecare an.";
  @override
  String get regelFeitExportVastTitel =>
      "Puțin mai mult pentru energia livrată, timp de nouă ani";
  @override
  String get regelFeitExportVast =>
      "Clienții PG&E și SCE care cer racordarea unor panouri noi înainte de sfârșitul lui 2027 primesc timp de nouă ani credite puțin mai mari pentru energia livrată în rețea.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Probleme cu furnizorul?";
  @override
  String regelFeitHulp(String naam) =>
      "Fă întâi reclamație la companie. Nu s-a rezolvat? $naam te ajută gratuit.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Ajutorul pentru baterie scade";
  @override
  String get regelFeitAccusubsidie =>
      "Ajutorul de la stat pentru o baterie acasă scade în etape. Contează ziua în care se montează bateria, nu ziua comenzii.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Fără impozit pe curentul livrat";
  @override
  String get regelFeitBelastingvrij =>
      "Nu plătești impozit pe venit pentru ce primești pe curentul livrat de acasă în rețea, până la o limită pe an.";
  @override
  String get regelFeitKortingWegTitel =>
      "Fără reducere de impozit pentru curentul livrat";
  @override
  String get regelFeitKortingWeg =>
      "Pentru curentul livrat din 2026 nu mai primești reducere de impozit. De aceea, să-ți folosești singur curentul solar valorează mai mult decât înainte.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Prețul fix se termină după 10 ani";
  @override
  String get regelFeitTienJaarPrijs =>
      "Primești un preț fix pentru curentul solar timp de 10 ani. Apoi alege un cumpărător nou sau folosește mai mult acasă. Fără un contract nou nu mai primești nimic.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Sistemul vechi durează 10 ani";
  @override
  String get regelFeitTienJaarOud =>
      "Mai ai sistemul vechi, în care curentul livrat se scade din consum? Se termină la 10 ani după pornirea panourilor. Caută data. După aceea e mai bine să folosești curentul solar acasă.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Ajutor pentru panouri solare acasă";
  @override
  String get regelFeitSubsidiePanelen =>
      "Poți primi un ajutor de la stat pentru panouri solare pe casa ta. Cere-l pe site-ul oficial, PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Acum fără TVA la panouri și baterii";
  @override
  String get regelFeitGeenBtw =>
      "Îți montezi panouri solare sau o baterie acasă? Acum nu plătești TVA. Apoi va fi 5%. Dacă le cumperi fără montaj, plătești TVA.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "În plus pentru curentul livrat la orele de vârf";
  @override
  String get regelFeitPiekVergoeding =>
      "Operatorii de rețea trebuie să plătească pentru curentul livrat de case la orele de vârf. Întreabă furnizorul care sunt orele și cât primești.";
  @override
  String get regelFeitUurprijsTitel =>
      "Alege prețuri pe oră";
  @override
  String get regelFeitUurprijs =>
      "Mai primești un preț lunar pentru curentul livrat? Poți cere furnizorului prețuri pe oră. Atunci ți se poate plăti o parte mai mare din suma rămasă. Nu te mai poți întoarce la prețul lunar.";
  @override
  String get regelFeitAftrekTitel =>
      "Deducere pentru panouri din 2026";
  @override
  String get regelFeitAftrek =>
      "Ai montat și plătit panouri solare acasă în 2026? Poți scădea o parte din impozitul pe venit. Trece-o în declarația pentru 2026 și păstrează facturile.";
  @override
  String get regelFeitDelenTitel =>
      "Împarte curentul solar";
  @override
  String get regelFeitDelen =>
      "Curentul solar pe care nu îl folosești îl poți împărți prin rețea cu alte adrese, de exemplu cu familia sau vecinii. Trebuie mai întâi să înregistrezi asta. Regulile sunt în sursă.";
  @override
  String get regelFeitVerlooptTitel =>
      "Creditul tău expiră";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Creditul pentru curentul livrat este valabil $maanden luni. Apoi nu se mai scade din factură. Folosește-l la timp.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Folosește creditul pentru altă casă";
  @override
  String get regelFeitAnderHuis =>
      "Ți-a rămas credit pentru curentul livrat? Îl poți folosi și pentru altă casă pe numele tău, la același operator de rețea sau furnizor. Întreabă.";
  @override
  String get regelFeitPerMaandTitel =>
      "Calcul lună de lună";
  @override
  String get regelFeitPerMaand =>
      "Curentul livrat se compensează doar cu cel luat din rețea în aceeași lună. În lunile însorite folosește deci cât mai mult acasă.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Înregistrează panourile solare";
  @override
  String get regelFeitAanmelden =>
      "Panourile solare legate la rețea trebuie înregistrate la Eskom sau la primărie. Primești curentul direct de la Eskom? Atunci înregistrarea este deocamdată gratuită pentru sisteme de până la 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "Vrei bani pentru curent? Fă un contract";
  @override
  String get regelFeitContract =>
      "Primești bani pentru curentul livrat doar dacă ai un contract cu un cumpărător. Fără contract, curentul tău merge gratuit în rețea.";
  @override
  String get regelFeitHelftTitel =>
      "Vinde cel mult jumătate";
  @override
  String get regelFeitHelft =>
      "De obicei poți vinde în rețea cel mult jumătate din curentul de pe acoperiș. Ca gospodărie nu trebuie să înregistrezi o firmă pentru asta.";
  @override
  String get regelFeitKortingOverTitel =>
      "Ți-a rămas credit fiscal din anii trecuți?";
  @override
  String get regelFeitKortingOver =>
      "Pentru panouri montate după 2025 nu mai există credit fiscal federal. Ți-a rămas o parte dintr-un credit mai vechi? O poți trece în declarația următoare.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Sistemul vechi se termină la o dată fixă";
  @override
  String get regelFeitOudeDatum =>
      "Mai ai sistemul vechi, în care curentul livrat se scade din consum? Se termină pentru toată lumea la data afișată aici. După aceea e mai bine să folosești curentul solar acasă.";
  @override
  String get regelFeitMeldNaTitel =>
      "Panouri solare noi? Înregistrează-le";
  @override
  String regelFeitMeldNa(String naam) =>
      "Înregistrează panourile solare noi: $naam. Dacă faci asta în patru săptămâni de la pornire, te încadrezi în termen.";
  @override
  String get regelNetbeheerderDno =>
      "la operatorul de rețea din regiunea ta (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Întâi înregistrezi, apoi pornești";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Înregistrează panourile solare înainte să producă curent: $naam. De multe ori o face firma de montaj. Întreabă.";
  @override
  String get regelFeitNulBtwTitel =>
      "Fără TVA la panouri solare acasă";
  @override
  String get regelFeitNulBtw =>
      "Îți montezi panouri solare pe casă? Nu plătești TVA pentru panouri și montaj.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Sistem mic? Fără impozit pe venit";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Vinzi curent de la panourile solare de pe casa ta? La un sistem mic nu plătești impozit pe venit pentru asta. La sursă vezi până la ce mărime.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Plata durează 20 de ani";
  @override
  String get regelFeitTwintigJaar =>
      "Plata prevăzută de lege pentru curentul livrat durează 20 de ani. Caută când se termină a ta. Așa poți alege din timp altceva.";
  @override
  String get regelFeitUurMarktTitel =>
      "Plata urmează prețul momentului";
  @override
  String get regelFeitUurMarkt =>
      "Nu ai altă înțelegere cu operatorul de rețea? Atunci plata pentru curentul livrat urmează prețul pieței din acel moment. În orele cu soare poate fi mic. Sistemele mici păstrează o plată minimă.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Panouri reduse de la distanță la urgență";
  @override
  String get regelFeitOpAfstand =>
      "Panourile solare noi trebuie să poată fi reduse sau oprite de la distanță. Se întâmplă doar la o urgență în rețea, ca ultimă soluție. Uneori se aplică abia de la o anumită mărime.";
  @override
  String get regelFeitStopcontactTitel =>
      "Curent solar când se ia curentul";
  @override
  String get regelFeitStopcontact =>
      "S-a luat curentul? Multe sisteme solare au un mod de urgență cu priză proprie. Află de pe acum unde este priza și cum pornești modul de urgență.";
  @override
  String get regelFeitSteunTitel =>
      "Sprijin pentru panouri solare acasă";
  @override
  String regelFeitSteun(String naam) =>
      "Există sprijin pentru panouri solare pe casa ta: $naam. Verifică la sursă dacă îl poți primi. Fă asta înainte să comanzi ceva.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Afișare simplă';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Arată doar ce ai de făcut acum, cu litere mari.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Mai mult contrast';
  @override
  String get meerContrastUitleg =>
      'Text mai închis și margini mai clare, chiar dacă telefonul nu cere asta.';
  @override
  String get planAlleTijden =>
      'Toate orele și bifare';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Ora de pornire, butonul și de ce', few: '$n aparate · ore de pornire, butoane și de ce', other: '$n de aparate · ore de pornire, butoane și de ce');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)} ${d.day} ${maandNaam(d.month)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'Aplicația nu știe încă cum plătești curentul. De aceea nu dă încă o oră. Uită-te pe factură: dacă are două prețuri diferite pe kWh, ai ore mai ieftine.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Corect? Pe baterie scrie adesea Ah. $ah\u00A0Ah la $volt\u00A0V înseamnă $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Pompierii din Cornwall nu recomandă să lași mașina de spălat sau uscătorul să meargă noaptea. Mai bine nu noaptea?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Mașină: încarc-o de la $from la $to cu $amps\u00A0A pe fază. Încărcarea lentă îți ține jos cel mai mare vârf din lună.';
  @override
  String get ampMinVraag =>
      "Care este cel mai mic curent de încărcare al mașinii tale?";
  @override
  String get autoTraagVerlies =>
      'Încărcarea lentă pierde puțin mai mult curent în încărcătorul mașinii.';
  @override
  String get frTempoNoot =>
      'Tempo: aplicația nu cunoaște încă culoarea zilei. Socotește fiecare zi ca pe o zi albastră. În zilele roșii, orele scumpe costă mult mai mult.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Alege mai întâi un răspuns.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Panouri: $dak, $wp pe panou'
      '${hoek == null ? '' : ', înclinare $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Orele s-au schimbat.'
      '${clockChanged ? ' Între timp s-a schimbat ora.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Localități găsite: $n';
  @override
  String plaatsGekozen(String naam) => 'Aleasă: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Te-ai mutat în aceeași localitate?';
  @override
  String get helpGetallenFout =>
      'Aplicația nu poate citi numerele acum. Încearcă din nou. Nu merge? Trimite-ne pur și simplu un mesaj obișnuit.';
  @override
  String get checkGetallenFout => 'Aplicația nu poate citi numerele acum. Încearcă din nou.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Ore după ceasul din $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Pentru prețurile la curent și orele ieftine din zona ta, și pentru vreme. Fără adresă, fără GPS: o localitate din apropiere este de ajuns.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Zile însorite: în fiecare zi între $van și $tot. Te anunțăm când se schimbă.';
  @override
  String get nieuweTelefoonBackup =>
      'Copia de rezervă automată este oprită pe acest telefon.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "${_zile(dagen)} cu acces la tot. Apoi cel mai însorit moment de azi rămâne gratuit; pentru rest plătești o singură dată, dacă vrei.";
  @override
  String get welkomAuto =>
      "Funcționează și pentru mașina ta electrică.";
  @override
  String get boilerKlokSeizoenDal =>
      "Boiler: prea puțin soare în aceste săptămâni. Lasă-l să încălzească în orele tale ieftine.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Boiler: prea puțin soare în aceste săptămâni. Ora nu schimbă factura.";
  @override
  String get boilerVoetDal =>
      "Prea puțină apă caldă iarna? Adaugă un al doilea interval în orele tale ieftine. Nu seta boilerul sub 60\u00A0°C.";
  @override
  String get boilerVoetEenPrijs =>
      "Prea puțină apă caldă iarna? Adaugă un al doilea interval. Nu seta boilerul sub 60\u00A0°C.";
  @override
  String get anderBalkonVraag =>
      "Și alt balcon?";
  @override
  String get anderBalkonJa =>
      "Da, alt loc";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Locul tău nou: $name. Kitul tău de balcon e montat acum altfel? Atunci aplicația șterge umbra, puterea invertorului tău și producția de anul trecut. Dispare și ce a învățat aplicația despre kitul tău de balcon. Jurnalul și economiile tale rămân."
      : "Locul tău nou: $name. Alt acoperiș sau alte panouri? Atunci aplicația șterge umbra, puterea invertorului tău și producția de anul trecut. Dispare și ce a învățat aplicația despre panourile tale. Jurnalul și economiile tale rămân.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'sub $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Ai o copie de rezervă? Atunci pune-o înapoi.';
  @override
  String get onleesbaarBackupKnop => 'Restaurează copia de rezervă';
  @override
  String allesWissenBackupMap(String map) =>
      'Copiile tale de rezervă din dosarul „$map” rămân acolo. Le poți șterge tu.';
  @override
  String get toegankelijkheid => 'Accesibilitate';
  @override
  String huisVerhuisdDoor(String naam) =>
      'Telefonul „$naam” a creat un cod nou. Cere codul nou și introdu-l mai jos.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Cineva din familia ta a creat un cod nou. Cere codul nou și introdu-l.'
      : 'Telefonul „$naam” a creat un cod nou. Cere codul nou și introdu-l.';
  @override
  String get huisNieuweCodeTitel => 'Cod nou de conectare';
  @override
  String get huisCodeInvullen => 'Introdu codul';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Nu mai afișa';
  @override
  String get tegelLabel => 'Când să pornesc?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Lângă aparat';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam pornește pe la $aan, gata pe la $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Pentru perioada asta a anului, este o zi bună.';
  @override
  String get maandZonMinder =>
      'A fost mai puțin soare decât de obicei pentru perioada asta a anului. A fost din cauza vremii, nu din cauza ta.';
  @override
  String get maandZonMeer =>
      'A fost mai mult soare decât de obicei pentru perioada asta a anului.';
  @override
  String get maandZonGewoon =>
      'A fost cam la fel de mult soare ca de obicei pentru perioada asta a anului.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Ora contează puțin: pornire între $van și $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: ora contează puțin, pornire între $van și $tot";
  @override
  String get heelGoedMoment => "Moment foarte bun";
  @override
  String get goedMoment => "Moment bun";
  @override
  String get prijsVastZonSchatting =>
      "Prețurile de mâine sunt stabilite. Cât soare va fi este încă o estimare.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Ultima copie: ${datumEind(datum)} Verificată: fișierul se poate citi.';
  @override
  String get backupNietLeesbaar =>
      'Noua copie nu a putut fi citită corect. Copiile tale anterioare rămân. Aplicația încearcă din nou mai târziu.';
  @override
  String verhuisInhoud(int beurten) =>
      'Înregistrări în jurnalul acestui fișier: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Tot ce a verificat aplicația';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Nicio prognoză descărcată încă.'
      : 'Prognoză descărcată ultima dată: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Aplicația presupune:';
  @override
  String aannameChipHoek(int hoek) =>
      'înclinare $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt pe panou';
  @override
  String get aannameChipsKlopt =>
      'Corect';
  @override
  String get aannameChipsHint =>
      'Atinge ca să schimbi în Setări.';
  @override
  String get snelVragen =>
      'Acum sau mai târziu?';
  @override
  String get snelVragenUitleg =>
      'Cât soare primești dacă pornești la altă oră.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Pornești la $tijd, cum e planificat? Atunci ${approxPercent(pct)} din curent vine de la propriul tău soare.';
  @override
  String snelNu(int pct) =>
      'Pornești acum? Atunci e ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Mai bine mai târziu? Atunci pornește cel târziu la $tijd. E aproape la fel de bine.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Trebuie să fie în $duur? Atunci pornește la $tijd. Așa ${approxPercent(pct)} vine de la propriul tău soare.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Prognoză nouă: pornirea e acum la $nu (înainte $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Eclipsă de soare $venster: aici luna acoperă până la circa ${percent(procent)} din soare. Panourile tale produc atunci mai puțin curent.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Ore speciale azi';
  @override
  String get specialTitel =>
      'Ore speciale, doar azi';
  @override
  String get specialUitleg =>
      'Ți-a trimis furnizorul sau operatorul de rețea un mesaj despre azi? Scrie aici orele. Aplicația planifică azi în jurul lor. Mâine dispar.';
  @override
  String get specialLieverNiet =>
      'Mai bine fără curent atunci';
  @override
  String get specialJuist =>
      'Tocmai atunci folosește curent (gratuit sau foarte ieftin)';
  @override
  String get specialVan =>
      'De la ce oră?';
  @override
  String get specialTot =>
      'Până la ce oră?';
  @override
  String get specialFout =>
      'Ora de sfârșit trebuie să fie după ora de început.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Ai cerut să nu folosești curent azi între $from și $to. Aplicația nu planifică nimic atunci.'
      : 'Ai spus că azi curentul este gratuit sau foarte ieftin între $from și $to. Aplicația alege acele ore când poate.';
  @override
  String get prijsVanafKnop =>
      'Preț nou de la o dată';
  @override
  String get prijsVanafUitleg =>
      'De exemplu, un contract nou de la 1 ianuarie. Ziua poate fi și deja trecută. Până în acea zi aplicația calculează cu prețul tău de acum, apoi cu cel nou. Ce ai economisit în anii anteriori rămâne socotit cu prețul vechi. Dar ce ai economisit în acel an înainte de acea zi se socotește atunci cu prețul nou.';
  @override
  String get prijsVanafDag =>
      'De la';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'De la $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'Aplicația stă la $min de minute de începutul și sfârșitul orelor ieftine, dacă programul încă încape. Ceasul contorului tău poate fi puțin decalat. Aceste $min de minute sunt o alegere proprie a aplicației.';
  @override
  String margeRandPastNiet(int min) =>
      'Cu $min de minute distanță de începutul sau sfârșitul orelor ieftine, acest program nu încape. De aceea e aproape de margine. Respectă deci exact această oră.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Este un copac sau o casă în fața soarelui? Alege până la ce oră sau de la ce oră panourile sunt la umbră. În acele ore aplicația socotește doar lumina cerului, nu soarele direct. Aplicația ține minte ziua în care alegi asta. În alte luni soarele stă în alt loc; atunci aplicația recalculează singură ora. Un copac care își pierde frunzele nu urmează această regulă.";
  @override
  String get terugleverGrens =>
      "Invertorul tău poate injecta în rețea cel mult";
  @override
  String get terugleverGrensUitleg =>
      "Gol = fără limită. Operatorul de rețea sau instalatorul tău o știe. Aplicația o folosește doar pentru ora de încărcare a bateriei.";
  @override
  String accuLaadPas(String tijd) =>
      "Lasă bateria să se încarce azi abia de pe la $tijd. Așa mai are loc când ai mai mult curent solar decât poți da în rețea. Nu orice aplicație de baterie poate seta o oră de început.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Lasă bateria să se încarce mâine abia de pe la $tijd. Așa mai are loc când ai mai mult curent solar decât poți da în rețea. Nu orice aplicație de baterie poate seta o oră de început.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Dacă soarele vine cum ne așteptăm, așa păstrezi cam $kwh\u00A0kWh de soare care altfel s-ar pierde peste limita ta de injecție în rețea de $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment nu are încă voie să folosească camera. Permite camera în setările telefonului. Sau lipește ori scrie codul.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "În Germania și Luxemburg plătești și un tarif de rețea pe kWh (Netzentgelt). Este pe factura ta. Adaugă-l la „$allInBelasting”.";
  @override
  String get allInEnerginet =>
      "Aplicația nu adaugă tariful de rețea și tariful de sistem ale Energinet. Apar separat pe factura ta. Adaugă-le la „$allInBelasting”.";
  @override
  String get contractNorgespris =>
      "Ai Norgespris? Atunci alege „$contractEen”. Cu Norgespris, prețul curentului este același în fiecare oră.";
  @override
  String get tariefPrijzenGelijk =>
      "Prețurile tale sunt egale. Atunci ora nu contează pentru factura ta. Mai bine alege „$contractEen”.";
  @override
  String get blokGelijk =>
      'Începutul și sfârșitul sunt la fel. Alege altă oră de sfârșit.';
  @override
  String get alNetUrenAlEr =>
      "Aceste ore sunt deja în listă.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Rotunjit la sferturi de oră întregi: $uren.";
  @override
  String get blokHalf =>
      'Alege și ora de început, și ora de sfârșit. Altfel, acest interval nu contează.';
  @override
  String get prijsAndereOok =>
      'Completează și celălalt preț.';
  @override
  String contractLiepKop(String datum) =>
      "Contractul tău a fost valabil până la $datum. Mai sunt corecte orele ieftine și prețul?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Cu prețurile orare pe care aplicația le cunoaște acum, ai plăti cu aproximativ $verschil mai puțin pe kWh decât cu acest preț fix. Una sau două zile spun puțin despre un an întreg.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Cu prețurile orare pe care aplicația le cunoaște acum, acest preț fix ar fi cu aproximativ $verschil pe kWh mai mic. Una sau două zile spun puțin despre un an întreg.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'O setezi mai târziu? Vezi atunci setarea potrivită în aplicație.';
  @override
  String get gisterenAlGezet => 'Ai setat temporizatorul deja aseară? Lasă-l așa.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'O setezi mai târziu? Alege setarea cu care e gata pe la $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: pornire mâine pe la $tijd.';
  @override
  String get prijsVanafKosten =>
      'Se schimbă și costurile pentru energia livrată în rețea? Modifică-le chiar tu în acea zi.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Ora schimbă puțin factura';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Pompa ta de căldură folosește singură soarele. Rămâne prea puțin pentru aparatele tale.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "niciuna";
  @override
  String stroomkaartGoedkoop(String tijden) => "Ieftin: $tijden";
  @override
  String get stroomkaartTikHint => "Atinge o oră pentru mai multe.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Rămân gratuite: orele ieftine de azi și, când se știu prețurile, cele de mâine.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag o pornire a unui aparat poate primi ${approxKwh(kwhDag)} de soare propriu, ${isToday ? 'azi' : 'mâine'} ${approxKwh(kwhNu)}. Aplicația spune „lasă aparatele” doar dacă o zi următoare dă cu cel puțin $grens\u00A0kWh mai mult.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag o pornire a unui aparat poate primi ${approxKwh(kwhDag)} de soare propriu, ${isToday ? 'azi' : 'mâine'} ${approxKwh(kwhNu)}. ${isToday ? 'Azi' : 'Mâine'} nu e un moment însorit bun pentru aparatele tale; în ziua aceea, probabil că da.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Aceleași panouri? Atunci aplicația șterge umbra și ce a învățat despre panourile tale. Panourile${batterij ? ' și bateria ta' : ''} rămân.";
  @override
  String get verhuisKoppelVraag =>
      "Iei cu tine aparatele conectate?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Conectate: $namen.\n\nDacă le iei cu tine, păstrează conexiunile. Rămân acolo? Atunci aplicația nu le mai citește și le șterge cheile și parolele de pe acest telefon. Iei doar o parte? Păstrează-le acum și deconectează restul la „$plek”.";
  @override
  String get verhuisKoppelHoud => "Păstrează conexiunile";
  @override
  String get verhuisKoppelWeg => "Șterge conexiunile";
  @override
  String verhuisOokGewist(String namen) => 'Se șterge și: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'La „$ja” se șterge și: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Alege un număr între $van și $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Se șterg și prețurile tale la curent și răspunsurile tale despre contract.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Acest temporizator nu ajunge mai departe decât durează programul. Atunci aplicația îți dă o oră la care să-l pornești tu.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Ai configurat aplicația din nou? Atunci alege „$bestand”. Acolo sunt datele tale de dinainte.";
  @override
  String get backupTelefoonKwijt =>
      "Dosarul e pe acest telefon? Atunci copia se pierde dacă pierzi telefonul sau se strică. Din când în când, pune fișierul și în alt loc.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Mai întâi, aplicația pune o copie a datelor tale de acum în dosarul pentru copii de rezervă. Copia are „voor-overzetten” în nume.";
  @override
  String get verhuisKopieMislukt =>
      "Copia nu a reușit. Nu s-a schimbat nimic. Vrei totuși să muți datele? Atunci oprește mai întâi copia de rezervă automată.";
  @override
  String get backupVoorOverzetten =>
      "Vrei să revii la cum era înainte de mutarea unui fișier? Alege fișierul care are „voor-overzetten” în nume.";
  @override
  String get backupGemaakt => "Copie de rezervă făcută.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Ai un contor digital și kitul tău livrează mai puțin de $watts\u00A0W? Atunci nu trebuie să îl înregistrezi. În toate celelalte cazuri, înregistrează-l la operatorul de rețea.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Nu am găsit aici o limită oficială. Aplicația calculează cu kituri de cel mult $watts\u00A0W.";
  @override
  String get regelStekkerMelden =>
      "Anunță kitul la operatorul de rețea.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Sub $watts\u00A0W și cu un contor digital nu trebuie să anunți kitul. De la $watts\u00A0W în sus, sau cu un contor vechi, anunță-l la operatorul de rețea.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Verifică și dacă orele ieftine costă chiar mai puțin. La mulți furnizori costă la fel.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Tarif de rețea peste puterea ta de referință";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Te-ai mutat. Poate ai acum alt operator de rețea.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Contează cum se încarcă mașina ta, nu racordul casei. Nu știi? Alege 1 fază.";
  @override
  String get ampUitleg =>
      "Găsești asta în aplicație sau pe plăcuța stației de încărcare. Dacă mașina se încarcă cu un curent mai mic, alege ce suportă mașina.";
  @override
  String autoGemeten(String kw) =>
      "Măsurat de stația ta de încărcare: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Preia";
  @override
  String get autoZelfUitleg =>
      "Aplicația nu îți mai dă atunci ore de încărcare pentru mașină.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Setează atunci curentul de încărcare pe $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Aplicația calculează deocamdată cu 1 fază și $amps\u00A0A curent de încărcare. Ai 3 faze sau alt curent? Atunci schimbă asta în $where."
      : "Aplicația calculează deocamdată cu 1 fază și $amps\u00A0A curent de încărcare. Încarci cu alt curent? Schimbă asta în $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Frigider: kWh pe an (pe eticheta energetică)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Corect? Pe baterie scrie adesea Ah. $ah\u00A0Ah înseamnă ${withKwh(kwh12)} la 12\u00A0V, ${withKwh(kwh24)} la 24\u00A0V sau ${withKwh(kwh48)} la 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Ești pe drum? Atunci alege în $instellingen → $grpPlaatsPanelen → $grpPlaats unde ești acum. Verifică și dacă direcția panourilor tale mai este corectă.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} pe zi";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Consum fix pe zi, fără aparatele mari: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Bateria ta coboară sub ${percent(pct)} din partea utilizabilă? Atunci aplicația spune că în ziua aceea ai puțină energie. Aceasta e rezerva ta, în caz că prognoza meteo greșește.";
  @override
  String get aannameOgStart =>
      "Aplicația nu știe cât de plină e bateria ta? Atunci calculează ca și cum partea utilizabilă ar fi pe jumătate plină.";
  @override
  String aannameOgWeg(String kwh) =>
      "Nu ești acasă? Atunci aplicația calculează cu ${withKwh(kwh)} pe zi. Dacă nu completezi nimic, e un sfert din consumul tău fix.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Prețul în orele ieftine este mai mare decât în orele scumpe. Este corect?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Un sfat contează imediat ce atingi „$doeIk”.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Nu ai panouri solare, iar aplicația nu poate arăta prețurile tale orare. Cât timp e așa, totul în aplicație rămâne gratuit.";
  @override
  String get gratisVoorJouProefAl =>
      "Nu ai panouri solare și plătești același preț toată ziua. Atunci nu e nimic de deblocat: totul în aplicație rămâne gratuit. Dacă adaugi panouri, ore ieftine sau prețuri orare, nu începe o nouă perioadă de probă gratuită. Perioada ta de probă de dinainte rămâne valabilă.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Acest fișier este prea mare. Un fișier SunMoment este mult mai mic. Alege fișierul creat pe telefonul vechi.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Localități: GeoNames (CC BY 4.0). Curbele de consum ale aparatelor: REFIT, University of Strathclyde (CC BY 4.0). Anul solar pe localitate: PVGIS, © Uniunea Europeană. Aplicația a prelucrat aceste date.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Gol = fără limită. Operatorul de rețea sau instalatorul tău o știe. Aplicația pune atunci aparatele care consumă mult de preferință în orele în care panourile tale dau mai mult decât această limită.";
  @override
  String get eigenGrens =>
      "Puterea maximă a racordului tău";
  @override
  String get eigenGrensUitleg =>
      "Gol = fără limită. De exemplu siguranța principală sau puterea din contract. Aplicația te avertizează când planul tău trece în total de limită. Doar mașina primește atunci altă oră sau un curent de încărcare mai mic; restul rămâne. În kW: 3 × 25\u00A0A înseamnă aproximativ 17 kW, 1 × 40\u00A0A aproximativ 9 kW.";
  @override
  String get eigenGrensIt =>
      "În Italia, majoritatea caselor au 3\u00A0kW; contorul permite cu cel puțin 10% mai mult, adică circa 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Unul după altul, nu deodată: așa rămâi mai ușor sub limita ta de $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Pe la $tijd planul tău consumă în total cam $kw. E mai mult decât limita ta de $grens. Pornește un aparat mai târziu.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Deodată: $lijst. Aplicația adaugă o estimare a consumului din restul casei.";
  @override
  String get eigenGrensDeAuto => "mașina";
  @override
  String get eigenGrensDeBoiler => "boilerul";
  @override
  String eigenGrensAuto(String pad) =>
      "Se încarcă mașina atunci? Alege un curent de încărcare mai mic ($pad) sau încarcă mai târziu.";
  @override
  String get klaarVoor =>
      "Gata înainte de";
  @override
  String get klaarVoorUitleg =>
      "Trebuie să fie gata la timp? Atunci aplicația alege cel mai bun moment care se termină înainte.";
  @override
  String get klaarVoorGeen =>
      "Fără oră fixă";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam gata înainte de $tijd: cam $kwh mai puțin soare propriu decât la cel mai bun moment.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam gata înainte de $tijd: azi soarele nu ajunge pentru asta.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Mâine soarele nu îți umple bateria. Vrei s-o încarci la noapte în orele ieftine ($van–$tot)? Atunci îți sunt de ajuns cam $lo–$hi\u00A0kWh. Doar o estimare: aplicația nu e conectată la bateria ta, nu știe nivelul real și nu comandă nimic.";
  @override
  String get accuNetDynamisch =>
      "Cu prețuri care se schimbă în fiecare oră, aplicația nu dă sfaturi despre încărcarea bateriei din rețea la noapte: are nevoie de ore ieftine fixe.";
  @override
  String get accuNetNiet =>
      "Mâine soarele îți umple bateria. Încărcarea din rețea la noapte nu e atunci necesară. Doar o estimare: aplicația nu e conectată la bateria ta, nu știe nivelul real și nu comandă nimic.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Mâine soarele nu îți umple bateria. Vrei s-o încarci la noapte în orele ieftine ($van–$tot)? Atunci îți sunt de ajuns cam $lo–$hi\u00A0kWh. O estimare după nivelul actual al bateriei tale conectate. Aplicația nu comandă nimic.";
  @override
  String get accuNetNietGemeten =>
      "Mâine soarele îți umple bateria. Încărcarea din rețea la noapte nu e atunci necesară. O estimare după nivelul actual al bateriei tale conectate. Aplicația nu comandă nimic.";
  @override
  String get accuZonderPanelen =>
      "Fără panouri, bateria ta se încarcă doar din rețea.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Asta înseamnă cam $lo–$hi% din bateria ta.";
  @override
  String get accuNetPiek =>
      "Încarcă încet, repartizat pe acele ore, nu la putere maximă: așa încărcarea nu creează un nou vârf lunar.";
  @override
  String get accuNetGrens =>
      "Încarcă lent, repartizat pe acele ore, nu la putere maximă: așa casa ta, cu mașina și alte aparate, rămâne mai ușor sub propria ta limită.";
  @override
  String get vergelijkMetPanelen =>
      "Cu panouri, acest calcul privește doar curentul pe care îl iei din rețea.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Aici compensarea se face pe intervale orare: curentul solar livrat ziua contează de obicei mai puțin dacă folosești curent seara. Deci merită să-l folosești tu ziua.";
  @override
  String get regelPiekPerDag =>
      "O parte din taxa ta de rețea depinde de sfertul de oră cu cel mai mare consum al tău din fiecare zi. Aceste vârfuri zilnice se adună pe toată factura. Multe aparate mari pornite deodată o scumpesc.";
  @override
  String get regelPiekAfschakelen =>
      "Ai o putere contractată. Dacă folosești mai mult deodată, contorul întrerupe curentul și trebuie să-l repornești. Multe aparate mari deodată pot face asta.";
  @override
  String get piekNotitieAfschakelen =>
      "Unul după altul, nu deodată: așa rămâi sub puterea contractată și contorul nu întrerupe curentul.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Contractul e valabil până la";
  @override
  String get contractTotUitleg =>
      "Completezi data de sfârșit? Atunci, cu vreo șase săptămâni înainte, primești un singur card, liniștit, ca să-ți verifici contractul.";
  @override
  String get nietIngevuld =>
      "Necompletat";
  @override
  String contractEindeKop(String datum) =>
      "Contractul tău e valabil până la $datum. Un moment bun să verifici în liniște:";
  @override
  String get contractKijkUren =>
      "dacă are ore mai ieftine, și care";
  @override
  String get contractKijkTerug =>
      "cât te costă sau cât îți aduce curentul livrat în rețea";
  @override
  String get contractKijkSoort =>
      "un preț fix sau un preț orar";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Compară curentul livrat în rețea";
  @override
  String get terugVergelijkUitleg =>
      "Cât ți-ar aduce curentul livrat în rețea cu altă ofertă? Introdu sumele unei oferte găsite de tine.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Valoarea ta acum: $vergoeding pe kWh livrat.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Costurile tale acum: $kosten pe kWh livrat.";
  @override
  String get terugVergelijkJouwVast =>
      "Costurile tale pe an (sumă fixă sau pe tranșă)";
  @override
  String get terugVergelijkVergoeding =>
      "Valoarea ofertei pe kWh livrat";
  @override
  String get terugVergelijkKosten =>
      "Costurile ofertei pe kWh livrat (niciunul: lasă gol)";
  @override
  String get terugVergelijkVast =>
      "Costurile ofertei pe an, sumă fixă sau pe tranșă (niciunul: lasă gol)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Dacă livrezi în rețea cât anul trecut (${withKwh(kwh)}), această ofertă îți aduce cu ${approx(bedrag)} mai mult pe an. Este o estimare.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Dacă livrezi în rețea cât anul trecut (${withKwh(kwh)}), contractul tău actual îți aduce cu ${approx(bedrag)} mai mult pe an. Este o estimare.";
  @override
  String get terugVergelijkNodig =>
      "Introdu valoarea ofertei și kWh livrați în rețea anul trecut. Apoi aplicația compară.";
  @override
  String get terugVergelijkEigenNodig =>
      "Introdu mai întâi propria valoare pe kWh livrat. Apoi aplicația poate compara.";
  @override
  String get terugVergelijkGrens =>
      "Așa calculăm: kWh de anul trecut înmulțiți cu valoarea minus costurile pe kWh, minus costurile pe an. Alte costuri și reduceri nu sunt incluse.";
  @override
  String get terugVergelijkUurprijs =>
      "Pentru curentul livrat în rețea primești prețul orar. De aceea aplicația nu îl poate compara cu o valoare fixă.";
  @override
  String get slimStekkerKopieer =>
      "Copiază orele pentru o priză inteligentă";
  @override
  String get slimStekkerUitleg =>
      "Text simplu pentru aplicația prizei sau a mașinii. Nu se conectează și nu se trimite nimic.";
  @override
  String slimStekkerAuto(String venster) =>
      "Încarcă mașina: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Copiat. Lipește-l în aplicația prizei sau a mașinii.";
  @override
  String get machineNotitie =>
      "Notă lângă aparat";
  @override
  String get machineNotitieUitleg =>
      "Un rând pe care îl vezi lângă aparat, de exemplu: alege programul Eco 40.";
  @override
  String get systeemTitel =>
      "Sistemul tău";
  @override
  String get systeemUitleg =>
      "Pentru mai târziu: cine l-a montat și până când e valabilă garanția. Totul poate rămâne gol. Intră în copia ta de rezervă.";
  @override
  String get systeemInstallateur =>
      "Instalator";
  @override
  String get systeemGeplaatst =>
      "Montat pe";
  @override
  String get systeemGarantie =>
      "Garanție până la";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Nivel: ${percent(pct)} ($moment). Aplicația socotește de acolo.";
  @override
  String get boilerOpwarmUren =>
      'Timp de încălzire (de la rece)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Sursa: MeteoSwiss (ICON-CH), CC BY 4.0, prelucrat";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Generator: nu e nevoie ${isToday ? 'azi' : 'mâine'}. Soarele umple oricum bateria.";
  @override
  String ogWeerVoor(String plaats) =>
      "Vremea este pentru $plaats. Ești în altă parte? Alege locul ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Mai mult de $max? Alege $max. La $pad adaugi restul ca a doua suprafață de acoperiș.";
  @override
  String get aannamePanelenGeschat =>
      "Numărul de panouri este o estimare: la configurare nu îl știai încă.";
  @override
  String get accuStandHuisUitleg =>
      "Uită-te în aplicația bateriei sau a invertorului. Scrie procentul afișat acolo.";
  @override
  String get allInZonderNettarief =>
      "La asta se adaugă tariful de rețea al operatorului tău. Aplicația îl ia în calcul.";
  @override
  String frAchtUren(String duur) =>
      "În Franța, un contor cu ore ieftine are 8 ore ieftine pe zi. Ai introdus $duur. Lipsește un interval, de exemplu după-amiaza?";
  @override
  String totaalBeurten(int runs) =>
      '${_plural(runs, one: 'o dată', few: 'de $runs ori', other: 'de $runs de ori')} cu energie solară';
  @override
  String get hetHelePlan =>
      "Planul întreg";
  @override
  String get gebruiktAanname =>
      "Este o pornire obișnuită: aplicația pornește de la acest consum.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: pentru aplicație, un program durează $duur.";
  @override
  String get timerAndersKop =>
      "Nu se potrivește exact?";
  @override
  String timerAndersUitleg(String geen) =>
      "Mașina ta permite doar o oră de pornire, de exemplu pornire la 10:00? Alege atunci „$geen” și setează tu ora. Aplicația planifică atunci doar în zilele când e cineva acasă. Temporizatorul nu merge atât de scurt cât spune aplicația? Atunci pornește mașina chiar în acel moment.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Bateria ta plug-in nu se umple: soarele tău pune în ea ${approxKwh(kwh)}. Ce pornești ziua vine direct de la panouri.";
  @override
  String kaartSluitenVan(String titel) =>
      "Închide: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Socotit ca $bedrag pe kWh.";
  @override
  String get ogGeneratorOok =>
      "Încarci de la priza de pe chei sau în timpul mersului? Scrie aici acele ore și kW.";
  @override
  String get ecoDuurtLanger =>
      "Durează însă mai mult.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam gata înainte de $tijd: costă mai mult decât la cel mai ieftin moment.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam gata înainte de $tijd: nu încape. Fără această oră de final ar exista un moment.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Neactualizat: locuința acestei conectări a fost ștearsă, așa că aplicația nu mai partajează nimic. Ca să partajezi din nou, atinge „$huisOntkoppelen”. Apoi cere codul celeilalte persoane din casă și atinge „$huisHebCode”.';
  @override
  String get uitnodigingUitleg =>
      'Trimite acest cod pe telefonul nou sau lasă-l să scaneze codul QR. Telefonul acela arată apoi un număr; atinge aici același număr. Abia atunci este conectat.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Valabil până la $tijd, pentru un telefon.';
  @override
  String get uitnodigingGeldig =>
      'Codul funcționează o singură dată, 10 minute.';
  @override
  String get uitnodigingMaken =>
      'Se creează invitația…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Nicio conexiune cu serverul de conectare. Încearcă din nou.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam vrea să se conecteze. Ce număr apare pe acel telefon?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Un telefon vrea să se conecteze. Ce număr apare pe acel telefon?';
  @override
  String get uitnodigingWeigerKnop =>
      'Nu-l cunosc, refuz';
  @override
  String get uitnodigingGeweigerd =>
      'Refuzat. Nu s-a partajat nimic.';
  @override
  String get uitnodigingKlaar =>
      'Conectat. Acum împărțiți datele locuinței.';
  @override
  String get uitnodigingMislukt =>
      'Conectarea nu a reușit. Nu s-a partajat nimic; creează un cod nou.';
  @override
  String get uitnodigingFoutGetal =>
      'Numărul nu era corect. Nu s-a partajat nimic; creează un cod nou.';
  @override
  String get uitnodigingTeVeel =>
      'Două telefoane au folosit acest cod. Din precauție a fost oprit; nu s-a partajat nimic.';
  @override
  String get uitnodigingVerlopen =>
      'Acest cod a expirat. Nu s-a partajat nimic.';
  @override
  String get uitnodigingNieuw =>
      'Creează un cod nou';
  @override
  String get uitnodigingGetalTitel =>
      'Atinge acest număr pe telefonul deja conectat';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Atinge numărul $getal pe telefonul deja conectat.';
  @override
  String get uitnodigingWachten =>
      'Se așteaptă celălalt telefon…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Se așteaptă: $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Acest cod nu mai funcționează. Cere unul nou.';
  @override
  String get hOntkoppeld =>
      'Deconectat. Acest telefon nu mai partajează nimic.';
  @override
  String get hOntkoppeldLater =>
      'Deconectat. Serverul va fi actualizat imediat ce există din nou conexiune.';
  @override
  String get hTeVaakGeprobeerd =>
      'Prea multe încercări de conectare din această rețea în ultima oră. Încearcă din nou peste o oră.';
  @override
  String hTeVaakOver(int m) =>
      'Prea multe încercări de conectare din această rețea în ultima oră. Încearcă din nou peste ${_plural(m, one: 'un minut', few: '$m minute', other: '$m de minute')}.';
  @override
  String get hScanGeenCode =>
      'Acest cod QR nu este un cod de conectare. Îndreaptă camera spre codul QR de pe celălalt telefon.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Tot nu se pot citi. Restaurează copia de rezervă sau configurează aplicația din nou.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Ia și cheile dispozitivelor (criptate)";
  @override
  String get backupSleutelsUitleg =>
      "Așa nu trebuie să-ți conectezi din nou dispozitivele pe un telefon nou. Cheile merg criptate în fișierul tău, cu o frază de acces pe care doar tu o știi.";
  @override
  String get backupSleutelsKies =>
      "Alege o frază de acces";
  @override
  String get backupSleutelsWaarschuwing =>
      "Folosește cel puțin 10 caractere. Fără această frază de acces nu poți pune cheile înapoi. Nu te putem ajuta cu asta. Noteaz-o într-un loc sigur.";
  @override
  String get backupSleutelsVeld =>
      "Frază de acces";
  @override
  String get backupSleutelsNogEens =>
      "Fraza de acces încă o dată";
  @override
  String get backupSleutelsTeKort =>
      "Folosește cel puțin 10 caractere.";
  @override
  String get backupSleutelsNietGelijk =>
      "Cele două fraze de acces nu sunt la fel.";
  @override
  String get backupSleutelsAan =>
      "Pornește";
  @override
  String get backupSleutelsTerugVraag =>
      "Pui înapoi cheile dispozitivelor?";
  @override
  String get backupSleutelsTerugUitleg =>
      "În acest fișier sunt cheile dispozitivelor tale, criptate. Scrie fraza de acces ca să le pui înapoi. Sari peste? Atunci îți conectezi din nou dispozitivele.";
  @override
  String get backupSleutelsFout =>
      "Această frază de acces nu este corectă. Încearcă din nou.";
  @override
  String get backupSleutelsOverslaan =>
      "Sari peste";
  @override
  String get backupSleutelsKlaar =>
      "Cheile dispozitivelor tale sunt puse înapoi.";
  @override
  String get backupSleutelsMislukt =>
      "Nu s-au putut pune înapoi. Conectează-ți din nou dispozitivele.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Conectează-te din nou la aceste legături: $namen.";
  @override
  String get huisCodeLabel =>
      'Cod de conectare. Folosește Copiază sau Distribuie.';
  @override
  String get backupSleutelsNietMee =>
      "Cheile dispozitivelor tale nu au putut intra în fișier de data asta. Încearcă mai târziu.";
  @override
  String get backupMetSleutels =>
      "Cu cheile dispozitivelor tale, criptate.";
  @override
  String get backupZonderSleutels =>
      "Fără cheile dispozitivelor. Fă o copie nouă.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Folosește mai multe caractere diferite.";
  @override
  String get backupSleutelsToon =>
      "Arată fraza de acces";
  @override
  String get backupSleutelsVerberg =>
      "Ascunde fraza de acces";
  @override
  String get backupSleutelsOokHier =>
      "Ia-le și pe acest telefon";
  @override
  String backupSleutelsDatum(String datum) =>
      "Acest fișier este din ${datumEind(datum)} Folosește fraza de acces pe care o aveai atunci.";
  @override
  String get backupSleutelsInloggen =>
      "Unele legături pot cere totuși să te conectezi din nou.";
  @override
  String get backupSleutelsUitMelding =>
      "Copiile noi nu mai conțin cheile dispozitivelor. Fișierele mai vechi încă le au, criptate.";
  @override
  String get backupSleutelsVoorstel =>
      "Câmpurile de mai jos conțin deja o frază de acces puternică pentru tine: cinci cuvinte englezești alese la întâmplare. Noteaz-o sau păstreaz-o în managerul tău de parole. Poți să scrii și una a ta.";
  @override
  String get backupSleutelsAndere =>
      "Altă frază de acces";
  @override
  String get backupSleutelsGekopieerd =>
      "Fraza de acces a fost copiată. Păstreaz-o într-un loc sigur.";
  @override
  String get backupSleutelsTeZwak =>
      "Această frază de acces e prea ușor de ghicit. Fă-o mai lungă cu cuvinte care nu au legătură între ele sau folosește-o pe cea propusă.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Lista regulilor retrase a expirat pe $datum. Aplicația o folosește în continuare, dar nu a putut obține una mai nouă.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Conectează-te din nou";
  @override
  String get verhuisSleutelsInBestand =>
      "În acest fișier sunt cheile dispozitivelor tale, criptate. Ține fraza de acces la îndemână.";
  @override
  String get nieuweTelefoonSleutels =>
      "Restaurează cheile dispozitivelor";
  @override
  String get huisMetingenDelenAan =>
      "Partajează măsurătorile mele cu cei din casă";
  @override
  String get uitnodigingGastMislukt =>
      "Acest telefon nu a putut salva conectarea. Cere un cod nou.";
  @override
  String get uitnodigingWachtOvername =>
      "Se așteaptă ca celălalt telefon să o preia…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Celălalt telefon nu a preluat-o. Creează un cod nou.";
  @override
  String get uitnodigingGeenGetal =>
      "Nu vezi niciun număr pe telefonul nou? Atunci atinge „$uitnodigingWeigerKnop”.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Nicio conexiune. Încercăm în continuare.";
  @override
  String get huisUitlegPrijs =>
      "Conectează telefoanele din casă. Atunci vezi ce a pornit deja altcineva. Totul e criptat; noi nu putem citi nimic.";
  @override
  String get huisAlleenZonPrijs =>
      "Familia vede ce ai pornit azi sau ieri și la ce oră, și „$alGedaan”. Cât economisești contează doar pe telefonul tău. „$vandaagNiet” rămâne doar al tău.";
  @override
  String get uitnodigingNieuweApp =>
      "Nu ai încă SunMoment pe telefon? Instalează aplicația, atinge „$alElders” pe primul ecran și lipește codul.";
  @override
  String get uitnodigingEerstApp =>
      "Celălalt telefon nu are încă SunMoment? Instalează mai întâi aplicația acolo. Codul funcționează doar 10 minute.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "În total circa $totaal\u00A0kWp ($wp pe panou)";
  @override
  String get iOntkoppelenMislukt =>
      "Deconectarea nu a reușit. Încearcă din nou.";
  @override
  String get iOostEnWest =>
      "Est și vest";
  @override
  String iRichtingGeschat(String richting) =>
      "Până afli, aplicația calculează cu partea cea mai însorită: $richting.";
  @override
  String get iKwpWeetIk =>
      "Știu puterea totală (kWp)";
  @override
  String get iKwpVeld =>
      "Putere totală";
  @override
  String get iKwpUitleg =>
      "Apare în ofertă sau în aplicația invertorului. Aplicația calculează numărul de panouri.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: dacă trebuie, cel mai bine la $tijd";
  @override
  String get lVoorDeZon =>
      "Înainte de orele cu soare, ca soarele să rămână pentru uscător.";
  @override
  String get bwZonEnPrijs =>
      "Ales după soare și prețul energiei electrice.";
  @override
  String get sJaarBedragFout =>
      "Scrie o sumă pe an, cu virgulă sau punct.";
  @override
  String get sGetalGroterDanNul =>
      "Scrie un număr mai mare decât 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Fără soare casa folosește $avondKw\u00A0kW seara (cifra ta) și $nachtKw\u00A0kW noaptea (aleasă de aplicație).${warmtepompKw == null ? '' : " Pompa ta de căldură se adaugă și după apus: cam $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Ai completat tu că din ce intră iese înapoi ${percent(pct)}. Cu asta calculează aplicația.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Baterie $nu la ultima măsurare ($tijd), cel mai jos $laag, cel mai sus $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Măsurat cât timp aplicația a fost deschisă, aici sau pe telefonul cuiva din familie.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Pornit la $aan · gata pe la $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Pornit la $aan · gata';
  @override
  String get akAllesKlaar =>
      'Totul e gata.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment este o aplicație independentă de la Gala Apps. Producătorii numiți nu au făcut, testat sau aprobat aplicația și nu oferă ajutor pentru ea. Numele de marcă aparțin proprietarilor lor și apar aici doar ca să spună ce aparat poți citi.";
  @override
  String get koppelAlleenEigen =>
      "Conectează doar un aparat care e al tău sau pe care ai voie să-l administrezi. Dacă e al proprietarului locuinței sau al altcuiva, întreabă mai întâi. Nu ocoli niciodată o parolă sau altă protecție.";
  @override
  String get koppelGevorderden =>
      "Pentru avansați";
  @override
  String get koppelGevorderdenUitleg =>
      "Aceste aparate se citesc prin Modbus sau altă interfață fără parolă. O pornești tu sau instalatorul tău. Citește mai întâi avertismentul.";
  @override
  String get koppelOpenWaarschuwing =>
      "Citește asta înainte să pornești această interfață. Nu are parolă. Cât timp e pornită, orice aparat din rețeaua ta de acasă, inclusiv al unui musafir sau un aparat infectat, îți poate citi aparatul și uneori îl poate și comanda. Nu deschide în router niciun port către acest aparat. Oprește din nou interfața când nu mai folosești conexiunea: deconectarea în SunMoment nu face asta. Ai îndoieli? Las-o oprită; aplicația funcționează și fără conexiune.";
  @override
  String get koppelOpenUit =>
      "Oprește din nou interfața de pe aparatul tău când nu o mai folosești.";
  @override
  String get koppelNieuwLabel =>
      "Conectarea este nouă și încă puțin testată. Testul arată imediat dacă funcționează la tine.";
  @override
  String get koppelNieuwUitleg =>
      "Această conexiune a fost făcută după documentația producătorului, dar nu a fost încă confirmată de un raport de test pe un aparat real; testul de mai jos arată imediat dacă funcționează la tine.";
  @override
  String get koppelGarantieAlgemeen =>
      "Aplicația doar citește măsurători și nu trimite nicio setare aparatului tău. De garanție se ocupă producătorul; dacă ai dubii, uită-te în condițiile de garanție.";
  @override
  String get koppelGarantieMaker =>
      "Aplicația doar citește; dacă ai dubii, uită-te în condițiile de garanție.";
  @override
  String get koppelGarantieBosch =>
      "Aplicația creează o singură dată o cheie de acces pe gateway-ul tău și nu trimite alte setări. Deconectarea nu șterge această cheie de pe gateway. Dacă ai dubii, uită-te în condițiile de garanție.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL scrie că orice utilizare greșită pune capăt garanției.";
  @override
  String get koppelGarantieAnker =>
      "Anker scrie că utilizarea greșită poate afecta garanția sau poate deteriora aparatul.";
  @override
  String get koppelGarantieVictron =>
      "Victron oferă Modbus TCP așa cum este, gratuit și fără garanție.";
  @override
  String get koppelGarantieFritz =>
      "AVM nu oferă nicio garanție pentru această interfață și o poate schimba fără anunț.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong scrie că folosești această interfață pe propriul risc și că SunStrong nu își asumă nicio răspundere.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber scrie că nu garantează stabilitate, ajutor sau compatibilitate pentru integrări proprii ca aceasta.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU scrie că folosești această interfață pe propriul risc și că se poate schimba.";
  @override
  String get vKoppelDruk =>
      "Dispozitivul răspunde, dar acum nu dă date. Poate că tocmai pornește. Încearcă din nou peste un minut.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Serverul $merk îi cere aplicației să aștepte. Încearcă din nou peste un sfert de oră.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Serverul $merk dă acum o eroare. Nu poți face nimic în privința asta. Încearcă din nou mai târziu.";
  @override
  String get vKoppelKaartOnbekend =>
      "Dispozitivul dă un răspuns pe care aplicația nu îl cunoaște. Atinge aici ca să îl testezi din nou.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Aceasta nu este unitatea principală a sistemului tău EcoFlow. Scrie adresa IP a unității principale.";
  @override
  String get vKoppelFritzGeenMeter =>
      "FRITZ!Box-ul tău răspunde, dar acum nu vede niciun FRITZ!Smart Energy 250. Este pornit și înregistrat la FRITZ!Box-ul tău?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Dispozitivul răspunde, dar acum nu are o măsurătoare recentă. Vezi în aplicația dispozitivului dacă mai măsoară.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Zile numărate: $n din $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Panourile tale dau cam ${percent(pct)} din cât se așteaptă aplicația. Este neobișnuit de mult. Sunt corecte numărul de panouri și puterea pe panou?";
  @override
  String get vWaakhondGrens =>
      "Ai introdus o limită pentru cât poți trimite în rețea. În zilele însorite, limita asta îți poate frâna panourile. Atunci o producție mai mică este normală.";
  @override
  String get vCsvLeeg =>
      "În jurnalul tău nu există încă porniri. Deci încă nu este nimic de trimis.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Lună de lună';
  @override
  String get perMaandTelefoon =>
      'Acestea sunt pornirile de pe acest telefon.';
  @override
  String perMaandEerder(String sinds) =>
      'Aplicația nu mai știe luna pornirilor mai vechi. Ele se numără la „$sinds”.';
  @override
  String eersteBeurt(String maand) =>
      'Prima pornire: $maand';
  @override
  String get balkonOvernemen =>
      'Am acest kit';
  @override
  String get balkonOvernemenUitleg =>
      'Atunci aplicația îți planifică aparatele după soarele de pe acest kit.';
  @override
  String klokVerzetOp(String datum) =>
      'Pe $datum se schimbă ora. Uită-te din nou aici atunci: ora poate fi alta.';
  @override
  String meldTijdTip(String tijd) =>
      'De obicei îți pornești aparatele pe la $tijd. Notificarea poate veni chiar înainte.';
  @override
  String meldTijdZet(String tijd) =>
      'Setează notificarea la $tijd';
  @override
  String get nachtMeten =>
      'Calculează cu contorul electric';
  @override
  String get nachtMetenUitleg =>
      'Citește contorul când te culci și când te trezești, cu cifrele de după virgulă. În orele acelea nu porni mașina de spălat rufe sau vase și nu încărca mașina electrică. Sunt două valori? Adună-le.';
  @override
  String get nachtStandAvond =>
      'Valoarea la culcare';
  @override
  String get nachtStandOchtend =>
      'Valoarea dimineața';
  @override
  String get nachtUren =>
      'Ore între ele';
  @override
  String nachtUitkomst(String watt) =>
      'Casa ta consumă atunci aproximativ $watt.';
  @override
  String get nachtKanNiet =>
      'Nu poate fi corect. Verifică din nou valorile și orele.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "De aceea pornește pe la $echt și nu la cel mai bun moment, pe la $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Dacă setezi temporizatorul la $tijd, pornește la cel mai bun moment.";
  @override
  String aiMorgenAan(String tijd) =>
      'Pornire mâine la $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Azi nu e niciun moment pentru: $namen.' : 'Mâine nu e niciun moment pentru: $namen.'} Nu vrei nimic planificat între $van și $tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: azi din baterie, de la $tijd" : "$name: mâine din baterie, de la $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Acum ai $kw\u00A0kW în plus, destul pentru: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Prețurile pe oră de aici sunt o prognoză (ultima actualizare: $tijd). Acum nu există una mai nouă, așa că prețurile pot fi diferite.";
  @override
  String backupLogBestand(String bestand) =>
      "Îți lipsesc înregistrări mai vechi? Atunci alege „$bestand”. Este dinainte ca jurnalul să se deterioreze.";
  @override
  String get logBeschadigd =>
      "O parte din jurnalul tău era deteriorată și nu a putut fi citită. De aceea pot lipsi aici înregistrări mai vechi. De acum înainte, aplicația numără mai departe ca de obicei.";
  @override
  String get opbrengstTitelDag =>
      "Introdu producția panourilor tale";
  @override
  String get opbrengstVraagDag =>
      "Câți kWh arată aplicația invertorului pentru această zi?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "În ziua aceea aplicația estima $verwacht. E o diferență mare. Sunt corecte numărul și ziua? Atunci apasă încă o dată pe „$knop”.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Aplicația estimează acum cu ${percent(pct)} mai puțin. Asta vine din răspunsurile tale la „$vraag”."
      : "Aplicația estimează acum cu ${percent(pct)} mai mult. Asta vine din răspunsurile tale la „$vraag”.";
  @override
  String get tipLijnLijst =>
      "Într-o zi caldă și însorită, întinde rufele afară în loc să folosești uscătorul.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "În orele măsurate, aplicația estima $kwh de soare.";
  @override
  String csvBereik(int dagen) =>
      "Fișierul conține pornirile tale din ultimele $dagen de zile.";
  @override
  String bespaardBekend(String bedrag) =>
      "Economisit la pornirile cu preț cunoscut: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Ore fixe fără curent';
  @override
  String get stroomuitvalHint =>
      'Curentul se oprește după un program? Completează orele.';
  @override
  String get stroomuitvalUitleg =>
      'La tine curentul se oprește după un program? Completează aici acele ore. Aplicația nu planifică atunci nimic în ele, nici în sfertul de oră dinainte și de după. Se schimbă programul? Modifică-l aici, pentru că aplicația nu îl preia singură.';
  @override
  String get stroomuitvalDagen =>
      'În ce zile?';
  @override
  String get stroomuitvalNacht =>
      'Trece de miezul nopții? Atunci alege ziua în care începe.';
  @override
  String get stroomuitvalGeenDag =>
      'Alege cel puțin o zi.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: curentul se oprește înainte de pornire. Setarea temporizatorului se poate pierde. Mai bine îl setezi după $tijd.';
  @override
  String uitvalZon(String uren) =>
      'După programul tău, curentul este oprit în orele cu soare ($uren). De aceea aplicația nu planifică nimic atunci.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Astăzi nu există un moment pentru: $namen. Aplicația nu planifică nimic în orele tale fără curent ($uren).'
          : 'Mâine nu există un moment pentru: $namen. Aplicația nu planifică nimic în orele tale fără curent ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Fără curent după programul tău: $uren.';
}

/// X7: [t] is a bare clock time ("05:15"), not a phrase that brings
/// its own preposition ("ontem às 05:15").
bool _isClock(String t) =>
    t.isNotEmpty && t.codeUnitAt(0) >= 0x30 && t.codeUnitAt(0) <= 0x39;
