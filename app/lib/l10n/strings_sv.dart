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

/// Swedish plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.sv, n, one: one, other: other);

/// Svenska. Informal "du", as in mainstream Swedish apps.
final class StringsSv extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Det är bara sol under de timmar då appen inte planerar något ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Det blir troligen inte tydligt soligare ${isToday ? 'de närmaste dagarna' : 'efter i morgon'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Varmvatten: låt det värmas under dina billiga timmar ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Varmvatten: låt det värmas under de billigaste timmarna ($window).";
  @override
  String get boilerZonderPanelen =>
      "Varmvatten: låt det värmas under de billigaste timmarna.";
  @override
  String get boilerVoetZonderPanelen =>
      "Ställ inte beredaren under 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Starten har flyttats: din notis kl. $tijd är borttagen.";
  @override
  String get pHerinneringMislukt =>
      "Påminnelsen kunde inte ställas in. Försök igen.";
  @override
  String get pHeroAllesGeregeld =>
      "Allt är klart för i dag.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Påminn mig i morgon kl. $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Du får en notis i morgon kl. $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: för långt fram för din timer. Ställ in den i morgon från kl. $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "Den sluttiden har redan passerat i dag. Välj en senare tid.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Med $scheme är elen du skickar ut ungefär lika mycket värd som elen du använder själv. Tidpunkten spelar då mest roll för solen, inte för din ekonomi. Soltiderna finns kvar.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Med $scheme får du ett fast pris för elen du säljer som är högre än priset på el från nätet. Att använda den själv ger då inga pengar, tills ordningen upphör.";
  @override
  String get terugleverenLevertNiets =>
      "Här får du inget för el som du skickar ut på nätet. Varje kWh du använder själv sparar hela elpriset.";
  @override
  String get terugleverenMinder =>
      "Här får du mindre för el du säljer än vad el från nätet kostar. Det lönar sig alltså att använda den själv.";
  @override
  String get terugkoopEigen =>
      "Här står ersättningen för el du matar ut i ditt eget avtal med ditt elbolag. Fyll i den bland dina priser ($instellingen → $stroomEnPrijs), så visar appen vad det ger att använda elen själv.";
  @override
  String get regelPiekNetbedrijf =>
      "En del av din nätavgift beror på hur mycket el du använder samtidigt. Ditt nätbolag bestämmer hur det mäts. Många stora apparater samtidigt gör den oftast dyrare.";
  @override
  String get regelPiekBlokken =>
      "En del av din nätavgift beror på din avtalade effekt per tidsblock. Den är medelvärdet av dina fem högsta kvartar per tidsblock, mätt från oktober till september. Går du över betalar du extra för överskridandet. Många stora apparater samtidigt gör den dyrare. Du kan be ditt nätbolag att ändra den avtalade effekten.";
  @override
  String get piekNotitieAlgemeen =>
      "En i taget, inte samtidigt: då håller du nere din högsta förbrukning och därmed en del av nätavgiften.";
  const StringsSv();

  static const _manader = [
    'januari', 'februari', 'mars', 'april', 'maj', 'juni', 'juli',
    'augusti', 'september', 'oktober', 'november', 'december'
  ];

  String _dagar(int n) => _plural(n, one: '$n dag', other: '$n dagar');
  String _paneler(int n) => _plural(n, one: 'panel', other: 'paneler');

  @override
  String get zonnig => 'Solig dag';
  @override
  String get wisselend => 'Delvis sol';
  @override
  String get weinigZon => 'Bara lite sol';

  @override
  String get vandaag => 'I dag';
  @override
  String get morgen => 'I morgon';
  @override
  String get besteMoment => 'Sol på dina paneler';

  @override
  String get deelKnop => 'Dela med hushållet';
  @override
  String get deelOnderwerp => 'Solplan från SunMoment';
  @override
  String get deelVoet => 'Uppskattning utifrån väderprognosen, via SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'Soligt' : 'Delvis sol'} ${isToday ? 'i dag' : 'i morgon'}, '
      'bästa tid $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: sätt på nu, klar runt kl. $klaar.'
      : '$naam: start kl. $start, klar runt kl. $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      'Ingen bra tid för stora apparater ${isToday ? 'i dag' : 'i morgon'}.';
  @override
  String get geenVerwachting =>
      'Det finns ingen väderprognos för den här dagen än. Titta igen senare.';
  @override
  // Neutral on purpose: in winter a sunnier day may not come for weeks.
  String get bewaarDeWas =>
      'Kan det inte vänta? Då blir det mest el från nätet. Välj helst eco-programmet: det drar mindre ström.';

  @override
  String weekdagKort(int weekday) =>
      const ['Mån', 'Tis', 'Ons', 'Tor', 'Fre', 'Lör', 'Sön'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'måndag',
        'tisdag',
        'onsdag',
        'torsdag',
        'fredag',
        'lördag',
        'söndag',
      ][weekday - 1];
  @override
  String get komendeDagen => 'De närmaste dagarna';
  @override
  String get besteLabel => 'bäst';
  @override
  String get weekOnzeker => 'Ju längre fram, desto osäkrare.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Vänta med tvätten till ${isTomorrow ? 'i morgon' : weekdagLang(weekday)}: '
      'då blir det mer sol, runt $venster '
      '(${onzeker ? 'fortfarande osäkert' : 'uppskattning'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Det blir troligen inte tydligt soligare '
      '${isToday ? 'de närmaste dagarna' : 'efter i morgon'}. Kan tvätten inte '
      'vänta, är ${isToday ? 'i dag' : 'i morgon'} runt $venster din '
      'bästa chans (delvis egen solel).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Vänta med tvätten till ${weekdagLang(weekday)}${onzeker ? ' (fortfarande osäkert)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Bästa chans: $venster';
  @override
  String get kanaalWeek => 'Bästa tvättdag (vinter)';
  @override
  String get kanaalWeekUitleg =>
      'Söndag kväll: veckans bästa tvättdag, under det mörka halvåret';
  @override
  String weekTitel(int weekday) =>
      'Bästa tvättdag: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Mest sol runt $venster. Fortfarande osäkert: titta i appen den morgonen.';
  @override
  String get weerdata =>
      'Väderdata: Deutscher Wetterdienst (DWD), den globala ICON-modellen, licens CC BY 4.0, omgjort till egna väderfiler av SunMoment (Bunny.net). På Android ibland som reserv via Bright Sky. För en del platser även DMI (HARMONIE DINI) och ECMWF (IFS open data), licens CC BY 4.0, och i USA NOAA (HRRR). Omräknat till solel av SunMoment. Typiskt solår per plats: PVGIS, © Europeiska unionen.';
  @override
  String get opnieuw => 'Försök igen';
  @override
  String get brandveilig =>
      'För säkerhetens skull: låt helst inte apparater gå medan du sover eller inte är hemma. Använd bara timern om det är säkert för din apparat. Se till att ha en brandvarnare som fungerar.';
  @override
  String get teZonnig => 'Prognosen var för solig';
  @override
  String get klopte => 'Stämde bra';
  @override
  String get teSomber => 'Prognosen var för grå';
  @override
  String get bedanktKalibratie => 'Tack. Väderprognosen anpassar sig.';
  @override
  String get batterijNotitie =>
      'Med ett hembatteri spelar tidpunkten mindre roll: ditt batteri lagrar redan överskottet.';
  @override
  String get stekkerbatterijNotitie =>
      'Med ett plug-in-batteri kan tidpunkten fortfarande löna sig: medan de värmer upp drar tvättmaskin och diskmaskin mycket mer än batteriet levererar.';
  @override
  String get capaciteitNotitie =>
      'En i taget, inte samtidigt: då håller du nere din effekttopp för effekttariffen (Flandern).';
  @override
  String get piekNotitie =>
      'En i taget, inte samtidigt: då håller du nere månadens högsta effekttopp.';
  @override
  String verouderdeData(String tijd) =>
      'Ingen anslutning – det här är väderprognosen från $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Ingen ny väderprognos än – det här är väderprognosen från $tijd.';
  @override
  String get taalEnWeergave => 'Språk och utseende';
  @override
  String teVeelVoorEenRichting(int max) =>
      'En riktning kan ha högst $max paneler. Ta först bort paneler från takytorna.';
  @override
  String get taalMeertalig => 'Språk / Language';
  @override
  String get waarPanelen => 'Var sitter dina paneler?';
  @override
  String get panelenOpDak => 'På taket';
  @override
  String get panelenDakStekker => 'Tak + plug-in-solceller';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof på taket + $plug plug-in, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Tak';
  @override
  String get stekkerDeel => 'Plug-in-solceller';
  @override
  String deel(int n) => 'Del $n';
  @override
  String get geenAutoBoiler => 'Ingen elbil eller varmvattenberedare';
  @override
  String get omvormerVraag => 'Växelriktarens effekt';
  @override
  String get omvormerUitleg => 'Hur många watt får ditt paket leverera? Det '
      'står på växelriktaren eller i bruksanvisningen.';
  @override
  String get grpApp => 'App';
  @override
  String panelenAantal(int n) => '$n ${_paneler(n)}';
  @override
  String get timerBereikHint => 'Se hur högt siffran går, t.ex. 24\u00A0tim.';
  @override
  String get checkGeplandUit =>
      'Ingen morgonnotis planerad: den är avstängd. Slå på den under '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Ingen morgonnotis planerad: din telefon är i en annan tidszon '
      'än dina paneler.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Senast uppdaterad automatiskt: $tijd. Det är för länge sedan: '
      'Android håller tillbaka appen.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: timer inställd';
  @override
  String get alleenStekker => 'Bara plug-in-solceller';
  @override
  String get stekkerStand => 'Hur sitter de?';
  @override
  String get dakRechtop => 'Lodrätt (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Senare: $naam kl. $tijd';
  @override
  String get heroAllesAan => 'Allt är startat. Resten sköter sig självt.';
  @override
  String get statusStraks => 'Senare';
  @override
  String get statusVoorbij => 'Förbi';
  @override
  String boilerKlok(String from, String to) =>
      'Varmvatten: ställ tiduret på $from\u2060–\u2060$to. Det passar de närmaste veckorna.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Varmvatten: ställ tiduret på $from\u2060–\u2060$to nu.'
      '${clockChanged ? ' Klockan har ställts om en timme.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Klart';
  @override
  String get boilerKlokSeizoen =>
      'Varmvatten: för lite sol de här veckorna. Låt det värmas på natten.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Tillräckligt med sol i dag.' : 'Tillräckligt med sol i morgon.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'Delvis sol till beredaren ${today ? 'i dag' : 'i morgon'}: resten kommer från nätet.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'Lite sol kvar till beredaren ${today ? 'i dag' : 'i morgon'}: den värms med el från nätet.';
  @override
  String stapVan(int n, int total) => 'Steg $n av $total';
  @override
  String besparingKop(String amount) => 'Cirka $amount per år';
  @override
  String get besparingModelKort =>
      'Från 2027, om tvättmaskin, diskmaskin och torktumlare går på '
      'egen solel (genomsnittligt hushåll).';
  @override
  String get besparingModelExtra =>
      'Med elektrisk varmvattenberedare eller elbil kan det bli '
      '40\u2060–\u2060370\u00A0€ per år.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Tvättmaskin, diskmaskin och torktumlare kan tillsammans flytta cirka '
      '$kwh\u00A0kWh per år till de soliga timmarna. En kWh som du '
      'använder själv är värd cirka $gap mer än en som du säljer.';
  @override
  String get besparingAlgemeenExtra =>
      'Med elektrisk varmvattenberedare eller elbil kan det bli mycket mer.';
  @override
  String get wattPerPaneelKort =>
      'Watt per panel (står i din offert, t.ex. 430)';
  @override
  String get codeGekopieerd => 'Koden har kopierats.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Widgeten ingår i fullversionen.";
  @override
  String get beurtenVolledig =>
      "Att räkna dina körningar ingår i fullversionen.";
  @override
  String get autoBoilerVolledig =>
      "Bil och varmvatten ingår i fullversionen.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Provperioden slutar: $dag kl. $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Därefter kommer inga fler notiser.";
  @override
  String get meldingenVolledig => 'Notiser ingår i fullversionen.';
  @override
  String panelenNaar(bool north) => north
      ? 'Panelerna är nu riktade mot norr, vilket är vanligt här.'
      : 'Panelerna är nu riktade mot söder, vilket är vanligt här.';
  @override
  String avondmeldingAan(String hhmm) =>
      'Kvällsnotisen är nu påslagen ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'i går kl. $tijd';

  @override
  String get wasmachine => 'Tvättmaskin';
  @override
  String get vaatwasser => 'Diskmaskin';
  @override
  String get wasdroger => 'Torktumlare';

  @override
  String eindtijd(String tijd) => 'Ställ sluttiden på $tijd';
  @override
  String startOm(String tijd) => 'Starta kl. $tijd';
  @override
  String get momentVoorbij =>
      'För sent för ett helt program på solel.';
  @override
  String get zetNuAan => 'Sätt på den nu';
  @override
  String get geenApparaten =>
      'Välj under $instellingen → $grpApparaten vilka apparater som ska planeras.';
  @override
  String get drogerNaThuiskomst =>
      'Vi planerar bara torktumlaren när någon är hemma, och enligt dina inställningar är ingen hemma under dagens soligaste timmar.';
  @override
  String get alleenAlsThuis =>
      'Vi planerar bara de här apparaterna när någon är hemma, och enligt dina inställningar är ingen hemma under dagens soligaste timmar.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Fortfarande för långt fram för din timer. Ställ den i morgon från kl. $tijd.'
      : 'Fortfarande för långt fram för din timer. Ställ den från kl. $tijd.';
  @override
  String get timerMorgenochtend =>
      'Fortfarande för långt fram för din timer. Ställ den i morgon bitti.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (h == 0) return 'en halvtimme';
    if (m == 0) return _plural(h, one: '$h\u00A0timme', other: '$h\u00A0timmar');
    return '$h,5\u00A0timmar';
  }

  @override
  String urenKort(int h) => '$h\u00A0tim';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Bästa stunden för dina apparater';
  @override
  String get welkomUitleg =>
      "På morgonen säger appen hur många timmar du ska ställa timern på. Har du solpaneler går din apparat då på egen sol en solig dag: el från dina egna paneler. Har du billiga timmar visar appen dem.";
  @override
  String get welkomAutoBoiler => "Det fungerar också för din elbil och ditt varmvatten.";
  @override
  String get besparingModel =>
      'Från 2027 sparar ett genomsnittligt hushåll med solceller uppskattningsvis '
      '10\u2060–\u206070\u00A0€ per år genom att köra tvättmaskin, '
      'diskmaskin och torktumlare på egen solel. Med elektrisk '
      'varmvattenberedare eller elbil kan det bli 40\u2060–\u2060370\u00A0€ per år.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Tvättmaskin, diskmaskin och torktumlare kan tillsammans flytta cirka '
      '50\u2060–\u2060220\u00A0kWh per år till de soliga timmarna. En kWh som du '
      'använder själv är värd cirka $gap mer än en som du säljer. Det blir '
      'cirka $perYear per år. Med elektrisk varmvattenberedare eller elbil '
      'kan det bli mycket mer.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '$amount\u00A0€',
    Currency.chf => 'CHF\u00A0$amount',
    Currency.gbp => '£$amount',
    Currency.dkk => '$amount\u00A0DKK',
  };
  // Core batch (P064-0): the own currency as Swedish writes it,
  // "0,80 kr", not with its code in front as a foreign one ("SEK 0,80").
  @override
  String moneyIso(String iso, String amount) => iso == 'SEK'
      ? '${groupThousands(amount)}\u00A0kr'
      : super.moneyIso(iso, amount);
  @override
  String get besparingZonderBedrag =>
      'Tvättmaskin, diskmaskin och torktumlare kan tillsammans flytta cirka '
      '50\u2060–\u2060220\u00A0kWh per år till de soliga timmarna. Vad det '
      'sparar beror på skillnaden mellan ditt elpris och det du får för '
      'el som du säljer.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Med $scheme dras elen som du säljer av från elen som du köper. Att '
      'köra på solen sparar då bara lite på räkningen, tills ordningen '
      'upphör.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Har du fortfarande den gamla ordningen ($scheme)?';
  @override
  String get oudeRegelingUitleg =>
      'Den är stängd för nya anläggningar. Slå på detta om din anläggning fortfarande omfattas: då räknar appen med den.';
  @override
  String get oudeRegelingAlleenGeld =>
      'På: appen ger inga pengaråd längre, för med den här ordningen ändrar tiden på dygnet lite på räkningen. Soltimmarna finns kvar.';
  @override
  String get land => 'Land';
  @override
  String get plaats => 'Ort';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Nederländerna',
    Country.be => 'Belgien',
    Country.de => 'Tyskland',
    Country.at => 'Österrike',
    Country.ch => 'Schweiz',
    Country.li => 'Liechtenstein',
    Country.lu => 'Luxemburg',
    Country.gb => 'Storbritannien',
    Country.fr => 'Frankrike',
    Country.dk => 'Danmark',
    Country.world => 'Annat land',
  };

  @override
  String get stap1Titel => 'Var finns dina solceller?';
  @override
  String get stap1Uitleg => "För vädret och elpriserna där du bor. Ingen adress, ingen GPS: en ort i närheten räcker.";
  @override
  String get weerdataKort =>
      'Väder: DWD (CC BY 4.0), omräknat till solel av SunMoment.';
  @override
  String get opbrengstLink =>
      'Stämmer uppskattningen? Fyll i gårdagens produktion';
  @override
  String get ritmeVraag => 'Hur ofta vill du ha en notis?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => '${approxStart('2×')} i veckan',
        NudgeRhythm.some => '${approxStart('3×')} i veckan',
        NudgeRhythm.every => 'Varje solig dag',
      };
  @override
  String get ritmeUitleg =>
      'Appen väljer de soligaste av de kommande dagarna. En notis gäller alla dina apparater.';
  @override
  String get meldingSub => 'På de soligaste dagarna.';
  @override
  String startRond(String tijd) => 'Startar runt kl. $tijd';
  @override
  String get thuiskomVraag => 'När brukar någon komma hem?';
  @override
  String get thuiskomWisselt => 'Det varierar';
  @override
  String get thuiskomAnderUur => 'Annan tid…';
  @override
  String get thuiskomUitleg =>
      'Då är tvätten klar när du kommer hem, fortfarande i solen. Torktumlaren går först när någon är hemma.';
  @override
  String proefNog(int days) => 'Provperiod: ${_dagar(days)} kvar';
  @override
  String proefEindigtOm(String tijd) =>
      "Provperiod: slutar i dag kl. $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Provperiod: slutar i morgon kl. $tijd";
  @override
  String get proefVoorbijTitel => 'Din provperiod är slut';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Köp' : 'Köp för $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Redan köpt? Återställ ditt köp.";
  @override
  String get gekocht => 'Köpt. Tack för ditt stöd.';
  @override
  String get koopMislukt => 'Köpet gick inte igenom. Försök igen senare.';
  @override
  String get koopWacht =>
      'Din betalning behandlas fortfarande. Det kan ta en stund.';
  @override
  String get winkelWeg =>
      'Det går inte att nå Play Butik just nu. Öppna Play Butik, kontrollera att du är inloggad och försök igen.';
  @override
  String get geenAankoop => "Inget köp hittades på det här Google-kontot. Köpte du med ett annat konto? Välj det kontot i Play Butik och tryck igen.";
  @override
  String get huisTitel => 'Hushåll';
  @override
  String get huisUitleg =>
      'Koppla ihop telefonerna i ditt hem. Då räknar veckokortet allas körningar på egen sol, och du ser vad andra redan har startat. Allt är krypterat; vi kan inte läsa det.';
  @override
  String get huisStart => 'Visa min kod';
  @override
  String get huisCodeUitleg =>
      'Skicka den här koden till den andra i hushållet, som skriver in den under $instellingen → $grpApp → $huisTitel → $huisHebCode. Dela den inte med andra: den som har koden kan se din ort och dina inställningar och ändra det ni delar.';
  @override
  String get huisCodeDelen => 'Dela koden';
  @override
  String get huisHebCode => 'Jag har en kod';
  @override
  String get huisCodeVeld => 'Kod från ditt hushåll';
  @override
  String get huisCodeFout =>
      'Koden stämmer inte. Tryck på ”$huisScan” och rikta kameran mot QR-koden på den andra telefonen, eller kopiera hela koden och tryck på ”$huisPlakken”.';
  @override
  String get huisCodeEigen =>
      'Det här är telefonens egen kod. Ange koden från den andra telefonen.';
  @override
  String get huisKoppelenMislukt =>
      'Kopplingen lyckades inte. Kontrollera internetanslutningen och försök igen.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Det finns ingen hushållskod i urklipp. Kopiera hela koden och klistra in igen.';
  @override
  String get huisBezigBijwerken =>
      'Uppdaterar…';
  @override
  String get huisPlakken => 'Klistra in';
  @override
  String get huisKoppelen => 'Koppla';
  @override
  String get huisWelGekoppeld => 'Kopplad.';
  @override
  String get huisOntkoppelen => 'Koppla från';
  @override
  String get huisOntkoppelenVraag =>
      'Koppla från? De andra i hushållet ser då inte längre dina körningar. Det som redan har kommit in finns kvar.';
  @override
  String get huisNietGekoppeld => 'Inte kopplad';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: kopplingskod';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Inte kopplad än. Dela koden med den andra telefonen.'
      : 'Kopplad till $others ${_plural(others, one: 'annan telefon', other: 'andra telefoner')}';
  @override
  String huisLaatst(String when) => 'Senast uppdaterad: $when';
  @override
  String huisBericht(String code) =>
      'Koppla din SunMoment till min: $instellingen → $grpApp → $huisTitel → $huisHebCode. Dela inte koden med någon annan.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Tillsammans $runs× på egen solel den här veckan';
  @override
  String get widgetProefVoorbij => 'Provperioden är slut · öppna SunMoment';
  @override
  String get volledigTitel => 'SunMoment fullversion';
  @override
  String get eenmalig => 'Engångsköp, ingen prenumeration.';
  @override
  String get geenPlaatsGevonden =>
      'Ingen ort hittades. Prova en större ort i närheten.';
  @override
  String get schattingBewolking =>
      'Här mäter vår väderkälla inte solljus. Vi uppskattar solen utifrån molnigheten. Det är mindre exakt.';
  @override
  String get aantalPanelen => 'Antal paneler';
  @override
  String get richting => 'Åt vilket håll vetter panelerna?';
  @override
  List<String> get compass => const [
    'N',
    'NO',
    'O',
    'SO',
    'S',
    'SV',
    'V',
    'NV',
  ];
  @override
  List<String> get compassLong => const [
    'Norr',
    'Nordost',
    'Öster',
    'Sydost',
    'Söder',
    'Sydväst',
    'Väster',
    'Nordväst',
  ];
  @override
  String get tweedeKant => 'Åt vilket håll vetter den andra sidan?';
  @override
  String get meerDakvlakken => 'Paneler i mer än en riktning';
  @override
  String get meerDakvlakkenUitleg =>
      'Till exempel öster och väster, eller ett platt och ett lutande tak.';
  @override
  String dakvlak(int n) => 'Takyta $n';
  @override
  String get dakvlakToevoegen => 'Lägg till del';
  @override
  String get dakvlakWeghalen => 'Ta bort del';
  @override
  String get weergave => 'Utseende';
  @override
  String get themaSysteem => 'Som på telefonen';
  @override
  String get themaLicht => 'Ljust';
  @override
  String get themaDonker => 'Mörkt';
  @override
  String get verdelingVraag => 'Hur många paneler finns på varje sida?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 ${_paneler(n1)} · $kant2: $n2 ${_paneler(n2)}';
  @override
  String get soortDak => 'Taktyp';
  @override
  String get dakSchuin => 'Lutande (${approx('35°')})';
  @override
  String get dakPlat => 'Platt (${approx('12°')})';
  @override
  String get dakSteil => 'Brant (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Fyller du i det räknar appen mer exakt för dina paneler. Hur många kWh producerade de förra året? Det står i appen till din växelriktare.';
  @override
  String get jaarOpbrengstKort => 'Förra årets produktion (valfritt)';
  @override
  String get jaarOpbrengstFout => 'Skriv hela talet, till exempel 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Det är ett ovanligt tal för de här panelerna. Kontrollera antalet nollor.';
  @override
  String get batterijVraag => 'Har du ett batteri till din solel?';
  @override
  String get batterijNee => 'Nej';
  @override
  String get batterijThuis => 'Hembatteri';
  @override
  String get batterijStekker => 'Plug-in-batteri';
  @override
  String get batterijStekkerUitleg => 'Har du båda? Välj då båda.';
  @override
  String get stap3Titel => 'Vilka apparater ska gå på solel?';
  @override
  String get timerVraag => 'Vilken sorts timer har din tvättmaskin?';
  @override
  String get timerVraagVaatwasser => 'Vilken sorts timer har din diskmaskin?';
  @override
  String get zelfdeTimerVaatwasser =>
      'Diskmaskinen har samma timer som tvättmaskinen';
  @override
  String get timerVraagDroger => 'Vilken sorts timer har din torktumlare?';
  @override
  String get zelfdeTimerDroger =>
      'Torktumlaren har samma timer som tvättmaskinen';
  @override
  String get eigenApparaatToevoegen => 'Lägg till en egen apparat';
  @override
  String get eigenApparaatAanpassen => 'Din egen apparat';
  @override
  String get eigenVoorbeelden => 'Snabbval:';
  @override
  String get eigenNaam => 'Namn';
  @override
  String get eigenNaamHint => 'T.ex. bakmaskin';
  @override
  String get eigenVermogen => 'Hur många watt? Se märkskylten på apparaten.';
  @override
  String get eigenDuur => 'Hur länge går den?';
  @override
  String get eigenPiekDuur => 'Hur länge varar den tunga delen?';
  @override
  String get eigenPiekVraag => 'När drar den mest el?';
  @override
  String get eigenPiekGelijk => 'Ungefär lika mycket hela tiden';
  @override
  String get eigenPiekBegin => 'Mest i början (uppvärmning)';
  @override
  String get eigenTimerVraag => 'Vilken sorts timer har den?';
  @override
  String get eigenWegVraag => 'Får den gå när ingen är hemma?';
  @override
  String get eigenNietVoor =>
      'Inte för värmefläkt, spisplatta, fritös eller strykjärn: de får inte vara på utan tillsyn.';
  @override
  String get weghalen => 'Ta bort';
  @override
  String get wijzigingenBewaren => 'Spara ändringarna?';
  @override
  String get weggooien => 'Släng';
  @override
  String get voorbeeldEbike => 'Elcykelbatteri';
  @override
  String get voorbeeldOntvochtiger => 'Avfuktare';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000}\u00A0${(w % 1000).toString().padLeft(3, '0')}' : w}\u00A0W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0timme', other: '$h\u00A0timmar');
    final ms = _plural(m, one: '$m\u00A0minut', other: '$m\u00A0minuter');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs och $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m\u00A0min';
    return m == 0 ? '$h\u00A0tim' : '$h\u00A0tim $m\u00A0min';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Klar om … tim';
  @override
  String get timerStartOver => 'Start om … tim';
  @override
  String get timerEindtijd => clockTexts('Sluttid (t.ex. klar kl. 14:00)');
  @override
  String get timerGeen => 'Ingen timer';
  @override
  String get timerBereik => 'Hur långt fram kan din timer ställas?';
  @override
  String get thuisVraag =>
      'Är någon oftast hemma på dagen och kan sätta på apparaterna?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Ja: appen väljer dagens soligaste tid för varje apparat. Du '
          'sätter på den själv eller använder timern. Torktumlaren kan också '
          'gå på dagen.'
      : 'Nej: tvättmaskinen och diskmaskinen får en timerinställning, så att de '
          'går i solen medan du är borta. Torktumlaren väntar tills du är '
          'hemma: det är säkrare att vara där medan den går. Med '
          'kvällsnotisen vet du kvällen innan hur du ska ställa timern.';
  @override
  String get infoStekkerTitel => 'Vad är plug-in-solceller?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Plug-in-solceller är några få paneler med en egen liten växelriktare, '
      'till exempel på balkongen. ${general ? 'Hur många watt som är tillåtet skiljer sig mellan länder.' : 'Tillsammans får de leverera högst $watts watt.'}\n\n'
      'Välj under ”$omvormerVraag” hur många watt ditt paket får leverera. '
      'Har du också paneler på taket? Då gäller det bara plug-in-solcellerna, '
      'inte ditt tak.';
  @override
  String get infoBatterijTitel => 'Hembatteri eller plug-in-batteri?';
  @override
  String get infoBatterij =>
      'Hembatteri: ett stort batteri (ofta 5 till 15 kWh) som en '
      'installatör ansluter fast. Det lagrar mycket av din solel under '
      'dagen.\n\n'
      'Plug-in-batteri: ett mindre batteri (ofta 1 till 3\u00A0kWh) som du själv '
      'sätter i ett eluttag. Det levererar oftast högst 800 watt. Hur många watt som är tillåtet skiljer sig mellan länder.\n\n'
      'Du kan ha båda. Välj då båda.\n\n'
      'Vad betyder det för appen? Med ett hembatteri spelar tidpunkten '
      'mindre roll: batteriet lagrar redan överskottet. Med bara ett plug-in-'
      'batteri kan tidpunkten fortfarande löna sig: en tvättmaskin drar cirka '
      '2\u00A0000 watt medan den värmer upp, mycket mer än batteriet levererar.\n\n'
      'Strömavbrott? Ett batteri håller bara igång ditt hem om det installerats med reservkraft. Fråga din installatör.';
  @override
  String get infoThuisTitel => 'Varför den här frågan?';
  @override
  String get infoThuis =>
      'Ditt svar ändrar planen så här:\n\n'
      '• Ja: appen väljer den soligaste tiden för varje apparat. Du sätter '
      'på den själv eller använder timern.\n\n'
      '• Nej: tvättmaskinen och diskmaskinen får en timerinställning, så att de '
      'går i solen medan du är borta. Appen planerar bara torktumlaren till '
      'när du är hemma: det är säkrare att vara där. Med kvällsnotisen vet '
      'du kvällen innan hur du ska ställa timern.\n\n'
      '• Under dagen använder också ditt kylskåp, din router och andra apparater solel. '
      'Då blir det mindre kvar till tvättmaskinen. '
      'När någon är hemma är den förbrukningen högre: appen räknar med ungefär 400\u00A0watt, annars 250\u00A0watt. '
      'Därför planerar appen då lite försiktigare.';
  @override
  String get auto2Vraag => "Laddar du också en andra elbil hemma?";
  @override
  String get auto2ThuisVraag => "När står den andra bilen hemma på dagen?";
  @override
  String get auto2Uitleg =>
      "Den andra bilen får solen som blir över medan den första laddar. De billiga timmarna och notisen gäller den första bilen.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Andra bilen: ställ laddströmmen på $amps\u00A0A, från kl. $from till $to. Cirka $kwh\u00A0kWh från ditt tak.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Andra bilen: står den hemma ändå? Då från $from till $to med $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Andra bilen: i dag blir det för lite sol över efter den första bilen."
      : "Andra bilen: i morgon blir det för lite sol över efter den första bilen.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Bil: ställ laddboxen eller bilappen på $amps\u00A0A (laddström), från kl. $from till $to. Cirka $kwh\u00A0kWh från ditt tak.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? 'Bil och varmvatten' : (car ? 'Elbil' : 'Varmvatten');
  @override
  String get autoNiet =>
      'Bil: det finns inte tillräckligt med sol kvar i dag. Ladda när det passar dig.';
  @override
  String get autoVoorbij =>
      'Bil: solen är slut för i dag. Ladda när det passar dig.';
  @override
  String get boilerVoet =>
      "För lite varmvatten på vintern? Lägg till ett andra block på natten. Ställ inte beredaren under 60\u00A0°C.";
  @override
  String get autoVraag => 'Laddar du en elbil hemma?';
  @override
  String get autoGeen => 'Nej';
  @override
  String get auto1Fase => 'Ja, vanlig ström (1\u00A0fas)';
  @override
  String get auto3Fasen => 'Ja, trefas (3\u00A0faser)';
  @override
  String get ampVraag =>
      "Med hur många ampere per fas laddar din bil? Välj det lägsta av bil och laddbox.";
  @override
  String get boilerVraag =>
      'Har du en varmvattenberedare med tidur eller en värmepump med varmvattentank?';
  @override
  String get boilerGeen =>
      "Nej, eller vet inte";
  @override
  String get boilerElektrisch => 'Elektrisk varmvattenberedare';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Solvärmeberedare med elpatron';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Värmepump för varmvatten, med eget tidsprogram";
  @override
  String get ja => 'Ja';
  @override
  String get nee => 'Nej';
  @override
  String get meldingKnop => 'Skicka en notis på soliga dagar';
  @override
  String get zonderMelding => 'Visa min plan';
  @override
  String get verder => 'Nästa';
  @override
  String get terug => 'Tillbaka';
  @override
  String get klaar => 'Klar';

  @override
  String get instellingen => 'Inställningar';
  @override
  String get meldingen => 'Notiser';
  @override
  String get ochtendmelding => 'Morgonnotis';
  @override
  String get tijdOchtendmelding => 'Tid för morgonnotisen';
  @override
  String get tijdAvondmelding => 'Tid för kvällsnotisen';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Välj en tid från kl. 16:00. Den försvinner vid midnatt; planen finns sedan i appen.');
  @override
  String get avondmelding => 'Kvällsnotis: plan för i morgon';
  @override
  String get privacyBronnen => 'Integritet och källor';
  @override
  String get privacyTekst =>
      'Du behöver inget konto. Appen skickar inga uppgifter om dig till oss som vi kan läsa. Vi kan bara läsa ett meddelande med feedback som du själv skickar.\n\nFör vädret frågar din telefon själv efter en väderprognos (data från vädertjänster som den tyska DWD). Prognosen gäller din egen plats, och appen kopplar ihop den med dina egna solpaneler, ditt tak och dina apparater. I alla länder frågar appen först våra egna väderfiler hos Bunny.net (ett europeiskt företag). För att hålla din plats privat hämtar din telefon där vädret för ett stort område. Ur det väljer telefonen själv prognosen för din egen plats, en ruta på cirka\u00A010\u00A0km. Så får ingen din exakta plats, och prognosen är ändå lokal. Lyckas det inte med våra väderfiler frågar en Android-telefon Bright Sky. Appen skickar då din plats, avrundad till ett område på cirka\u00A010\u00A0km. Som vid varje förfrågan på internet ser vädertjänsten som appen frågar din IP-adress.\n\nPå en iPhone eller iPad frågar appen bara våra egna väderfiler hos Bunny.net om vädret, i alla länder.\n\nUtan koppling stannar alla dina inställningar på din telefon. Kopplar du ihop ditt hushåll går dina egna körningar krypterat via vårt lilla skript hos Bunny.net; vi kan inte läsa dem. Kopplar du ihop ditt hushåll följer även ditt hems inställningar med krypterat (som din ort, ditt tak, dina apparater och ditt avtal), så att någon i hushållet kan ta över dem med en knapp. Vi kan inte läsa dem. Dessutom följer det med vilken apparat du i dag har markerat som Redan gjort. Det räknas aldrig som en besparing.\n\nMed ett dynamiskt elavtal hämtar telefonen också prisfilen för ditt elområde hos Bunny.net. I Australien (utom Western Australia och Northern Territory) är det filen för din NEM-region. Väljer du nätbolag i Danmark hämtar den även dess tariff-fil. Din ort skickas inte med. Vid varje förfrågan, även på Android, ser tjänsten din IP-adress, som vid varje webbplats.';
  @override
  String get privacyTekstKoppelen =>
      "Kopplar du en mätare, växelriktare eller ett batteri läser din telefon av den bara medan appen är öppen: oftast direkt i ditt eget wifi, för några märken via tillverkarens tjänst med en nyckel som du själv skapar där. Den nyckeln går bara till den tillverkaren, inte till oss. Kopplar du också ihop ditt hushåll följer enhetens adress (utan nyckel) och dess mätningar med krypterade.";
  @override
  String get privacyVerklaring => 'Hela integritetspolicyn';
  @override
  String get ossLicenties => 'Licenser för öppen källkod';
  @override
  String get weerdataLicentie => 'Licens för väderdata (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Notiser är avstängda för SunMoment. Slå på dem i appinställningarna.';

  @override
  String klaarRond(String tijd) => 'klar runt kl. $tijd, när du kommer hem';

  @override
  String get gedaan => 'Startad';
  @override
  String get widgetMeerApparaten => 'Fler apparater';
  @override
  String mijlpaal(int n) => 'Milstolpe: din ${_ordinal(n)} gång på egen solel.';

  /// Swedish ordinal: 1:a, 2:a, 3:e, 11:e, 21:a, 22:a, 100:e.
  String _ordinal(int n) {
    final last = n % 10, lastTwo = n % 100;
    final a = (last == 1 || last == 2) && lastTwo != 11 && lastTwo != 12;
    return '$n:${a ? 'a' : 'e'}';
  }

  @override
  String zonweek(int n) => n == 0
      ? 'Inte på egen solel än den här veckan'
      : '$n× på egen solel den här veckan';
  @override
  String get huisVol =>
      'Det här hushållet är fullt: det finns plats för 8 telefoner. Gamla telefoner som inte kopplades bort räknas fortfarande i 90 dagar. Vill du inte vänta? Tryck på ”$huisNieuweCode” och skicka den nya koden till de andra.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Kan du inte betala just nu? Använd SunMoment gratis.";
  @override
  String get gratisVragenTitel =>
      "Använd SunMoment gratis";
  @override
  String get gratisVragenUitleg =>
      "Alla förtjänar att använda sin egen sol eller billiga timmar smart, även när det är ont om pengar ett tag. Varje kWh egen solel som du använder själv behöver du inte ta från elnätet. Därför kan du också använda SunMoment gratis. Du får allt på den här telefonen, utan några frågor.";
  @override
  String get gratisVragenUitleg2 =>
      "Får du det bättre ställt längre fram? Då kan du alltid köpa appen eller ge dricks ($instellingen → $volledigTitel). Så hjälper du också andra som inte har råd.";
  @override
  String get gratisVragenJa =>
      "Använd gratis";
  @override
  String get gratisGekozen =>
      "Du använder SunMoment gratis. Kul att du är med.";
  @override
  String get gratisGekozenKort =>
      "Du använder SunMoment gratis.";
  @override
  String get tochKopen =>
      "Köp ändå";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Kan du köpa SunMoment nu?";
  @override
  String get gratisVraagTekst =>
      "Du har använt SunMoment gratis ett tag. Kan du betala för den nu? Med ett köp hjälper du appen vidare, och andra som inte kan betala. Det går också bra att fortsätta gratis; då ändras ingenting.";
  @override
  String get gratisDoorgaan =>
      "Fortsätt gratis";
  @override
  String get nietMeerVragen =>
      "Fråga inte igen";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Väder: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Väder: KNMI och den tyska vädertjänsten (DWD)";
  @override
  String get knmiBron => "Källa: KNMI, CC BY 4.0, bearbetad";
  @override
  String bronBewerkt(String bron) =>
      "Källa: $bron, bearbetad";
  @override
  String weerKortVan(String namen) => 'Väder: $namen';
  @override
  String get dmiBron => "Källa: DMI, CC BY 4.0, bearbetad";
  @override
  String get ecmwfBron =>
      'Den här tjänsten bygger på data och produkter från European Centre for Medium-Range Weather Forecasts (ECMWF). Källa: www.ecmwf.int, licens CC BY 4.0, bearbetad av SunMoment. ECMWF ansvarar inte för fel eller luckor i data, för deras tillgänglighet eller för skador av att de används.';
  @override
  String get noaaBron => "Källa: NOAA (HRRR), bearbetad";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Välj ditt märke";
  @override
  String get koppelMerkNietInProef =>
      "Det här märket ingår inte i testet. Appen läser inte av det. Du kan koppla från det här.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment har tillfälligt stängt av det här märket på distans. Appen läser inte enheten just nu. Så snart märket är på igen fortsätter det av sig självt; du behöver inte göra något.";
  @override
  String get koppelNieuwereVersie =>
      "De här kopplingarna kommer från en nyare version av appen. Uppdatera appen för att ändra dem.";
  @override
  String get koppelModbusWaarschuwing =>
      "Läs detta innan du slår på Modbus. Modbus har inget lösenord. När det är på kan alla enheter i ditt hemnätverk, även en gästs eller en infekterad enhet, läsa av din växelriktare och på många modeller också ändra inställningar. Välj ”endast läsning” om din enhet har det. Öppna ingen port till den här enheten i din router. Använder en laddbox eller ett energistyrningssystem redan Modbus, fråga då din installatör först. Stäng av Modbus igen när du inte längre använder kopplingen: att koppla från i SunMoment gör inte det. Tveksam? Låt det vara av; appen fungerar också utan koppling.";
  @override
  String get koppelModbusZelfAan =>
      "Jag slår på det själv";
  @override
  String get koppelModbusUit =>
      "Stäng av Modbus på din enhet igen när du inte längre använder det.";
  @override
  String get koppelTesterMededeling =>
      "Du använder en testversion. Det här märket har ännu inte provats på en riktig enhet. Appen läser bara mätvärden och skickar inga inställningar. Behöver du slå på något på din enhet, läs först varningen vid det steget och stäng av det igen efter testet om du inte vill behålla det. Stäng aldrig av ett lösenord för det här testet. Om något går fel eller du är tveksam: avbryt och mejla oss. Det är gratis och frivilligt att vara med; du kan alltid sluta.";
  @override
  String get koppelVerslagUitleg =>
      "Med ”Skicka testrapport” skickar du till Gala Apps: märke, modell, firmware, port och avrundade mätvärden. Ingen IP-adress och inget serienummer. Vi ser också namnet och e-postadressen eller numret du skickar från. Vi använder det för att förbättra kopplingen och för att notera att ett märke fungerar på en riktig enhet. Ditt meddelande raderar vi senast efter 12 månader; rapporten sparar vi utan ditt namn och din adress. Det är frivilligt att skicka; när du skickar ger du ditt samtycke. Återkalla eller radera: mejla oss.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Vad kallar ditt märke det?";
  @override
  String get timerMerkIntro =>
      "Från bruksanvisningar vi har läst. Tryck på ditt märke.";
  @override
  String timerMerkNaam(String naam) =>
      "I bruksanvisningen heter det ”$naam”.";
  @override
  String timerMerkKies(String keuze) =>
      "Välj i appen: ”$keuze”.";
  @override
  String get timerMerkStapHalf =>
      "Den här maskinen ställs in i steg om en halvtimme.";
  @override
  String get timerMerkStapUur =>
      "Den här maskinen ställs in i steg om en timme.";
  @override
  String timerMerkMax(String uren) =>
      "Du kan ställa in upp till $uren i förväg.";
  @override
  String timerMerkMin(String uren) =>
      "Den kortaste tiden är $uren.";
  @override
  String get timerMerkBron =>
      "Det här kommer från märkets bruksanvisning eller hjälpsida. En annan modell kan fungera annorlunda. Titta då i maskinens bruksanvisning.";
  @override
  String get timerHulpMerkNiet =>
      "Finns inte ditt märke med? Varje märke har sitt eget namn. Titta i maskinens bruksanvisning.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Bara när någon är hemma";
  @override
  String get thuisAlleenUit =>
      "Den får gå på timern när du är borta.";
  @override
  String get thuisAlleenAan =>
      "Då planerar vi den bara när någon är hemma. En dag när du är borta väntar den tills du kommer hem.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: slå på strax innan du går. Sol: ${approxPercent(pct)} (efter hemkomst ${approxPercent(later)}). Gör det bara om det är säkert för den här apparaten.";
  @override
  String zodraThuis(String name) =>
      "$name: slå på så snart du kommer hem. För varje timme senare blir det mindre sol.";
  @override
  String get avondMaaktNietUit =>
      "När du kommer hem är solen nästan borta. Då spelar det ingen roll vilken tid du slår på något.";
  @override
  String get eerderWegHint =>
      "Går du hemifrån tidigare? Låt då notisen komma tidigare.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: i dag är ingen hemma på dagen."
      : "$names: i morgon är ingen hemma på dagen.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "I morgon är någon hemma, och det är sol i prognosen."
      : "${const ['På måndag', 'På tisdag', 'På onsdag', 'På torsdag', 'På fredag', 'På lördag', 'På söndag'][weekday - 1]} är någon hemma, och det är sol i prognosen.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "Under ”$tegel” står det att någon är hemma på dagen på ${const ['måndagar', 'tisdagar', 'onsdagar', 'torsdagar', 'fredagar', 'lördagar', 'söndagar'][weekday - 1]}.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Är du hemma på helgen? Ställ in det under ”$tegel”. Då planerar vi torktumlaren även de dagarna."
      : "Är du hemma på helgen? Ställ in det under ”$tegel”. Då planerar vi under de dagarna även in det som väntar på att någon är hemma.";
  @override
  String get weekendInstellen => "Ställ in helgen";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Ditt plug-in-batteri är fullt runt $tijd. Det du sätter på efter det går på sol som annars skulle gå ut på nätet.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Valt av appen: ditt plug-in-batteri ${kw == null ? '' : 'laddar och levererar upp till $kw kW och '}ger huset ström när det behövs. Ger det alltid lika mycket? Då är stunden efter att det är fullt ännu viktigare.";
  @override
  String get accuStekkerGrootteVraag =>
      "Hur stort är ditt plug-in-batteri?";
  @override
  String get accuStekkerZonderGrootte =>
      "Utan storleken kan appen inte säga när det är fullt. Storleken står i batteriets app eller manual.";
  @override
  String get accuStekkerHint =>
      "Fyll i storleken, så säger appen när det är fullt.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Beräknat utan ditt plug-in-batteri. Därför står det inget belopp här. Fyll i storleken under $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Med ditt plug-in-batteri räknas detta som besparing: det huset tar mindre från nätet än om körningen hade gått vid en vanlig tidpunkt (start mellan $van och $tot). Appen räknar ut det per halvtimme, med ditt batteri.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Soliga dagar sammanfaller din sol och de billiga timmarna oftast: runt mitt på dagen. Då hjälper den här planen dig också med ett dynamiskt elavtal.";
  @override
  String voorproefGeld(String money) =>
      "Med ditt pris är det värt ${approx(money)} per år.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Med ditt pris är det värt ${approx(money)} per år från $year.";
  @override
  String get voorproefZonderKosten =>
      "Betalar du avgift för såld el? Fyll i den, så räknar appen med den.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'På 4 av 5 dagar gav dina solpaneler högst ${percent(pct)} mer eller mindre än väntat. Det visar ${_dagar(dagen)} som du har fyllt i.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Laddar du en elbil hemma, eller har du en varmvattenberedare? De drar mycket el. Då visar appen de billigaste timmarna för dem också.'
      : boiler
      ? 'Laddar du en elbil hemma, eller har du en varmvattenberedare? De drar mycket el. Då planerar appen dem också efter din sol.'
      : 'Laddar du en elbil hemma? Då säger appen också när laddning är billigast.';
  @override
  String get grootTijdschakelaar =>
      'Du ställer in tiden en gång. Den passar de närmaste veckorna.';
  @override
  String kanAltijdBij(String group) =>
      'Går alltid att ändra under $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Bil: du kan ladda från kl. $from till $to, med $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Din dag laddas…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Dra ner skärmen för att försöka igen.";
  @override
  String get verouderdOnlineVervolg =>
      "Du behöver inte göra något: den nya prognosen kommer av sig själv. Till dess är planen mer osäker.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Dina inställningar går inte att läsa";
  @override
  String get instellingenOnleesbaarTekst =>
      "Appen kan inte läsa dina inställningar just nu. Försök igen. Fungerar det inte? Ställ då in appen på nytt. Du kan också skicka en rapport till oss.";
  @override
  String get opnieuwInstellen =>
      "Ställ in på nytt";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Korsika är inte med ännu. Där gäller andra regler för el som du matar in på nätet än på det franska fastlandet.';
  @override
  String get tariefBandUitleg =>
      'Appen räknar ut din besparing med ditt pris för de billiga timmarna ovan, inte med det här priset.';
  @override
  String get tariefBandLeeg =>
      'Fyll i ditt pris för de billiga och de dyra timmarna ovan.';
  @override
  String get tariefUurUitleg =>
      'Vad du i snitt betalar per kWh, med skatt och moms. Alltså inte bara påslaget ovanpå spotpriset.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Till och med $jaar hade du fortfarande nettodebitering. Det du gjorde då räknas bara för avgiften för såld el."
      : "Till och med $jaar hade du fortfarande nettodebitering. Det du gjorde då räknas inte i pengar.";
  @override
  String get koopPuntAuto => "Laddning av bilen under de billiga timmarna";
  @override
  String get koopPuntKlein => "När din solel räcker till laddning och små apparater";
  @override
  String get proefNietGestartKort => "Gratis provperiod inte startad";
  @override
  String get proefWachtGoedkeuring =>
      "Den kostnadsfria provperioden väntar fortfarande på godkännande. Är det ett barns konto? Då måste en förälder först säga ja på sin egen enhet. Du betalar inget för den.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Spotpriset är negativt ${isToday ? "i dag" : "i morgon"} från $van till $tot. Ändå är en annan tid billigare, eftersom nätavgiften är högre under de timmarna.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Spotpriset är negativt nu, till $tot. Ändå är en annan tid billigare, eftersom nätavgiften är högre under de timmarna.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "I Tyskland är spotpriset negativt ${isToday ? "i dag" : "i morgon"} $uren.";
  @override
  String get deMeestalNl => "I Nederländerna är det då oftast också så.";
  @override
  String get deMeestalBe => "I Belgien är det då oftast också så.";
  @override
  String get deAdviesDynamisch =>
      "Med ditt dynamiska elavtal är det bättre att inte mata in el då. Stäng vid behov av växelriktaren i dess app. Kör stora apparater under de timmarna.";
  @override
  String get deAdviesVast =>
      "Med fast pris eller nettodebitering behöver du inte göra något. Använd bara din egen solel.";
  @override
  String deGoedkoopst(String uren) =>
      "Enligt det tyska priset är de tre billigaste timmarna $uren. De är oftast de billigaste för dig också.";
  @override
  String get deBron =>
      "Utifrån det tyska spotpriset, inte ditt eget pris. Källa: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Källa: tyskt spotpris, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "I Österrike kan spotpriset då också bli negativt.";
  @override
  String get deKanOokCh =>
      "I Schweiz kan spotpriset då också bli negativt.";
  @override
  String get deKanOokCz =>
      "I Tjeckien kan spotpriset då också bli negativt.";
  @override
  String get de51Nieuw =>
      "Nyare anläggningar kan bli utan ersättning för el som matas ut under de timmarna. Använd eller lagra då din egen solel.";
  @override
  String get de51Mogelijk =>
      "Togs din anläggning i drift den 25 februari 2025 eller senare? Då kan du bli utan ersättning för el som matas ut under de timmarna. Använd eller lagra då din egen solel.";
  @override
  String get deNieuwVraag =>
      "Anläggningen togs i drift den 25 februari 2025 eller senare";
  @override
  String get deNieuwUitleg =>
      "Då kan du bli utan ersättning för el som matas ut under timmar med negativt spotpris.";
  @override
  String de60Voorstel(String watt) =>
      "Förslag: 60\u00A0% av effekten, $watt. Nya anläggningar utan smart mätare får ofta inte mata ut mer. Ändra det om det är annorlunda hos dig.";
  @override
  String get deVanaf2027Vraag =>
      "Anläggningen togs i drift den 1 januari 2027 eller senare";
  @override
  String get deVanaf2027Uitleg =>
      "Då får du ofta mata ut högst 50\u00A0% av effekten i stället för 60\u00A0%.";
  @override
  String de50Voorstel(String watt) =>
      "Förslag: 50\u00A0% av effekten, $watt. Anläggningar från 2027 får ofta inte mata ut mer förrän en smart mätare med styrbox sitter på plats. Ändra det om det är annorlunda hos dig.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Förslag: 50\u00A0% av effekten, $watt. Anläggningar från 2027 på 20\u00A0kWp eller mer får ofta inte mata ut mer, inte ens med smart mätare. Ändra det om det är annorlunda hos dig.";
  @override
  String get netUrenTitel =>
      "Billiga nättimmar (§ 14a, modul 3)";
  @override
  String get netUrenUitleg =>
      "Har du hos ditt nätbolag en tidsvariabel nätavgift för din värmepump, laddbox eller hembatteri? Välj ditt nätbolag. Om det inte finns i listan fyller du i de billiga timmarna från bolagets prislista.";
  @override
  String get netUrenOpRekening =>
      'På din elräkning står det vid ”Netzbetreiber”. Det kan vara ett annat bolag än ditt elhandelsbolag.';
  @override
  String get netUrenZoek =>
      'Sök på namn eller ort';
  @override
  String get netUrenOmgeving =>
      'I ditt område';
  @override
  String get netUrenAlle =>
      'Alla nätbolag';
  @override
  String netUrenVanafDag(String datum) =>
      "Från $datum beror din nätavgift på tiden på dygnet. Då planerar appen i de billigare timmarna.";
  @override
  String get netUrenZelf =>
      'Appen har inte bolagets timmar. Fyll i dem själv från prislistan.';
  @override
  String get netUrenToevoegen =>
      "Lägg till timmar";
  @override
  String get netUrenGeen =>
      "Inte ifyllt";
  @override
  String get deAdviesEigenApp =>
      "Titta i din egen pris-app; är priset negativt där är det bättre att inte mata in el.";
  @override
  String get gbMeterOpGmt => 'Min mätare står på GMT hela året';
  @override
  String get gbWintertijdUren =>
      "Vissa elmätare ligger kvar på vintertid (GMT) hela året. Då börjar dina billiga timmar en timme senare på klockan på sommaren. Titta på din faktura eller fråga ditt elbolag.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Ditt batteri laddar långsammare än din sol ger. Från ungefär $tijd går redan en del av din sol ut på nätet: en bra stund för dina apparater.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Varmvatten: för lite sol de här veckorna. Låt värmepumpen följa sitt eget program.";
  @override
  String get warmtepompBoilerVoet =>
      "Har din värmepump ett program som ibland gör vattnet extra varmt (mot legionella, en bakterie)? Låt det vara på.";
  @override
  String get boilerBalkonDal =>
      "Varmvatten: din balkongpanel är för liten för varmvattenberedaren. Låt det värmas under dina billiga timmar.";
  @override
  String get boilerBalkonEenPrijs =>
      "Varmvatten: din balkongpanel är för liten för varmvattenberedaren. Tiden gör ingen skillnad för din räkning.";
  @override
  String get boilerBalkonNacht =>
      "Varmvatten: din balkongpanel är för liten för varmvattenberedaren. Låt det värmas på natten.";
  @override
  String get uurEenheid => 'tim';
  @override
  String get ogMeldingSchatting =>
      "Det här är en uppskattning: appen vet inte hur fullt ditt batteri är. Kolla hur fullt det är och skriv in det i appen ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Över i dag: ${approxKwh(kwh)} till stora apparater.'
      : 'Över i morgon: ${approxKwh(kwh)} till stora apparater.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Kan det inte vänta? Håll då koll på batteriet.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'I morgon spelar tidpunkten ingen roll';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Ditt batteri får nästan ingen sol i morgon.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Står det ”dynamiskt” i ditt avtal, eller visar ditt elbolags app ett pris per timme eller per kvart? Välj då ”$contractUur”.";
  @override
  String get contractUurWel =>
      "Appen hämtar timpriserna för ditt område varje dag och säger när dina apparater går billigast.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Klockan i din telefon stämmer inte. Ställ in tiden på automatiskt i telefonens inställningar, så stämmer tiderna i appen.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Din kvällsnotis uteblev ${_plural(n, one: 'en gång', other: '$n gånger')} de senaste dagarna. Ofta stoppar telefonen appen för att spara batteri.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Fungerar när notiser är påslagna ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (maskinens klocka inte omställd än? Då $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Förklaring: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Talet gäller din tidigare ort och räknas inte här. När du vet vad dina paneler producerade här på ett år, fyll i det.";
  @override
  String get wegVervangVraag =>
      "Den här resan har du redan planerat. Vill du ersätta den med den nya?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Din plan kunde inte göras just nu. Det beror inte på din internetanslutning. Försök igen.";
  @override
  String get autoNietMorgen =>
      "Bil: det blir inte tillräckligt med sol i morgon för att ladda. Ladda när det passar dig.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Ditt batteri: i morgon kväll ${approxKwh(kwh)}${ochtend ? ', räcker till morgonen' : tot == null ? '' : ', räcker till ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: i morgon kväll från ditt batteri, från $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'I morgon gäller ditt låga pris hela dagen. Tidpunkten spelar ingen roll.';
  @override
  String get frSeizoenUren =>
      'I Frankrike kan dina billiga timmar skilja sig mellan sommar och vinter. Kontrollera dem på din räkning när säsongen byts (1 april och 1 november).';
  @override
  String get landVraagPerioden =>
      'Visar din räkning ett annat pris per kWh för P1, P2 och P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'i dag $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Tariff med dag- och nattpris";
  @override
  String get tariefTijdvakken => "Tidstariff";
  @override
  String get tariefNachtLaag => "Extra billigt nattpris";
  @override
  String get tariefMiddag => "Billiga timmar mitt på dagen";
  @override
  String get tariefNetUren => "Nätavgift efter tid på dygnet";
  @override
  String get salderenNaam => "nettodebitering";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Lös in en kod';
  @override
  String get huisTeGroot =>
      'Det finns för mycket att dela. Dina hushållsmedlemmar ser inte nya körningar från den här telefonen just nu. Försök igen senare.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "Kl. $tijd angav du nivån: ungefär $kwh\u00A0kWh. Därifrån räknar appen med det.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "Kl. $tijd visade ditt kopplade batteri ungefär $kwh\u00A0kWh. Därifrån räknar appen med det.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Bästa stunden för dina apparater: på egen solel eller under de billiga timmarna."
          : zon
              ? "Bästa stunden för dina apparater: på egen solel."
              : "Bästa stunden för dina apparater: under de billiga timmarna.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag kan en tvätt få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgon'} ${approxKwh(kwhNu)}. ${isToday ? 'I dag' : 'I morgon'} finns det inget bra soligt tillfälle för dina apparater, men den dagen troligen.";
  @override
  String get regelNaVensterZon =>
      "Den får inte längre plats i dagens soligaste del. Efteråt täcker solen fortfarande en stor del av körningen; hur mycket står ovan.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "När ska jag starta?";
  @override
  String get inAgendaBestand =>
      "Dela som kalenderfil";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Jämförelsen blir lite till fördel för ditt eget avtal: appen lade just de här körningarna i avtalets billiga timmar.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Tiderna gäller klockan där hemma.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Villkoren eller integritetspolicyn har ändrats. De finns under $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Dela dina billiga timmar (till exempel för utskrift)";
  @override
  String get koelkastTitel =>
      "Billiga timmar de kommande 7 dagarna";
  @override
  String get koelkastVoet =>
      "De fasta timmarna i ditt elavtal. Via SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Timpriserna för i dag saknas. Kontrollera ditt internet och försök igen.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Välj ditt land först.";
  @override
  String get adStekkerTelt =>
      "Plug-in-solceller räknas också.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "För vädret där du är. Ingen adress, ingen GPS: en ort i närheten räcker.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Sätter du på en apparat? Tryck då på ”$timer” eller ”$aan”. Då räknas det här.';
  @override
  String get dagenWeerLanger =>
      'Nu blir dagarna längre igen.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Talet gäller dina tidigare paneler och räknas inte nu. När du vet vad dina nuvarande paneler producerar på ett år, fyll i det.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Även tidigare körningar räknas med dina priser i dag. Ändras dina priser, ändras beloppet också.";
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
      'Vänta med apparaterna till ${isTomorrow ? 'i morgon' : weekdagLang(weekday)}: '
      'då blir det mer sol, runt $venster '
      '(${onzeker ? 'fortfarande osäkert' : 'uppskattning'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Det blir troligen inte tydligt soligare '
      '${isToday ? 'de närmaste dagarna' : 'efter i morgon'}. Kan det inte '
      'vänta, är ${isToday ? 'i dag' : 'i morgon'} runt $venster din '
      'bästa chans (delvis egen solel).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Vänta till ${weekdagLang(weekday)}${onzeker ? ' (fortfarande osäkert)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Bästa dag för dina apparater: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Det gick inte att spara. Är telefonen full? Frigör lite utrymme och försök igen.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'från $van till $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Tack. Väderprognosen förblir som den är.";
  @override
  String get terugbetaaldBewaard => "Dina inställningar och din logg finns kvar.";
  @override
  String allesWissenBewaar(String knop) =>
      "Det går inte att ångra. Vill du spara dina data? Tryck då först på ”$knop”.";
  @override
  String allesWissenHuizen(String namen) =>
      "Dina andra hus raderas också: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Telefonen lämnar också ditt hushåll. De andra i hushållet behåller sina egna data.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Vill du fortsätta få notiser? Tryck här eller öppna appen. Annars upphör notiserna av sig själva.";
  @override
  String get laatsteVoorStilLente =>
      "Efter det får du högst en till, när solen är tillbaka på våren.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Dina batterier är ${percent(a)} och ${percent(b)} fulla.";
  @override
  String get kanaalLopend =>
      "Pågående körningar";
  @override
  String get kanaalLopendUitleg =>
      "Visar när en apparat blir klar, medan den går";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam klar runt kl. $tijd";
  @override
  String get snelWanneerKort =>
      "När?";
  @override
  String get snelWanneerLang =>
      "Tvättmaskin: när?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Inställningar → Batteri → Appstart → SunMoment → stäng av ”Hantera automatiskt” och slå på alla reglage.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Inställningar → Appar → SunMoment → Appens batterianvändning → välj ”Obegränsad”.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Inställningar → Batteri → Energisparinställningar → Batterihantering för appar → SunMoment → slå på ”Tillåt bakgrundsaktivitet”.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Håll ned ikonen för SunMoment → Appinfo → Batteri → Batterioptimering → välj ”Inte optimerad”.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Det här kan du göra";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Jämför ditt pris med ett erbjudande med billiga timmar. Med dina egna siffror.";
  @override
  String get eenPrijsTipsUitleg =>
      "Så använder du mindre el. Med källa.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Bara ett test: dina inställningar förblir som de är.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Appen kan inte läsa den här filen. Välj en fil som SunMoment har skapat (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Söndag: veckans bästa tvättdag";
  @override
  String get weekKeuzeUitleg =>
      "En notis på söndagskvällen, bara när en dag är klart soligare.";
  @override
  String get kanaalOverzicht =>
      "Översikter";
  @override
  String get kanaalOverzichtUitleg =>
      "Söndag kväll: veckans bästa tvättdag. Den 1:a i månaden: din förra månad på egen solel.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "I går: väntat $verwacht, faktiskt $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "I går väntade appen $verwacht. Vad dina solpaneler faktiskt gav vet appen inte.";
  @override
  String get recordSindsBegin =>
      "Troligen den soligaste dagen sedan du började använda appen.";
  @override
  String recordSinds(String datum) =>
      "Troligen den soligaste dagen sedan ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Notis vid lågt pris";
  @override
  String get prijsMeldingUitleg =>
      "Högst en om dagen, bara på dagtid.";
  @override
  String get prijsMeldingNegatief =>
      "Negativt spotpris";
  @override
  String prijsMeldingOnder(String grens) =>
      "Ditt pris under $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Fyll i ditt eget pris per kWh, så kan du också välja en egen gräns.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Negativt spotpris: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Vad du då betalar beror på ditt avtal.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Lågt pris: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Ditt pris är då under $grens per kWh, med dina egna skatter och påslag.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Telefonen kunde inte spara nyckeln till din mätare just nu. Försök igen om en stund.";
  @override
  String get nietBewaard =>
      "Din telefon kunde inte spara det just nu. Försök igen om en stund.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Ditt batteri får nästan ingen sol i dag.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Klart: dina paneler ger $kw\u00A0kW nu.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Kontroll: stämmer reglerna i appen fortfarande? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Kontroll: vilka märken för koppling är tillfälligt avstängda? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Regler där du bor";
  @override
  String get regelsUitleg =>
      "De här reglerna gäller för din plats. Vid varje regel ser du källan och när vi kontrollerade den.";
  @override
  String get regelsGeen =>
      "Appen har inga egna regler för din plats. Den räknar med det du själv fyller i.";
  @override
  String get regelsVerouderd =>
      "Några regler för din plats har inte kontrollerats på länge. De kommer tillbaka efter en uppdatering av appen.";
  @override
  String get regelBesparing =>
      "Vad en kWh egen sol sparar";
  @override
  String get regelRegeling =>
      "Regler för inmatning på nätet";
  @override
  String get regelOudeRegeling =>
      "Tidigare regler för inmatning på nätet";
  @override
  String get regelPiek =>
      "Effektavgift på din högsta effekt";
  @override
  String get regelSpitsuren =>
      "Höglasttimmar i elnätet";
  @override
  String get regelStekker =>
      "Plug-in-solceller";
  @override
  String get regelFeestdagen =>
      "Helgdagar med billiga timmar";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Årets lista har inte kommit ut än. Till dess räknar appen en helgdag som en vanlig vardag.";
  @override
  String regelTarief(String naam) =>
      "Tariff $naam";
  @override
  String regelNagekeken(String datum) =>
      "Kontrollerad $datum";
  @override
  String get regelStatusGeldt =>
      'Gäller nu';
  @override
  String get regelStatusBesloten =>
      'Beslutat, gäller inte än';
  @override
  String regelVanaf(String datum) =>
      "Gäller från $datum";
  @override
  String get regelKloptNiet =>
      "Stämmer det inte?";
  @override
  String regelFeedback(String id) =>
      "Regel $id stämmer inte.\nVad är annorlunda?\nKänner du till den officiella källan? Klistra in länken här:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Uppmätt av din mätare under de föreslagna timmarna: $kwh från din egen sol.";
  @override
  String get gemetenAlleenOpen =>
      "Bara uppmätt medan I dag var öppen. Uppskattningen ovan räknar alla timmar.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "En vecka med lite sol. När en solig dag kommer ser du den här.";
  @override
  String stekkerMinderDan(int watts) =>
      "Här måste ditt paket leverera mindre än $watts watt totalt.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Telefonen kunde inte läsa nyckeln till din mätare just nu. Försök igen om en stund: kopplingen finns kvar.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Här får paneler inte kopplas in i ett eluttag med stickpropp. Bara en behörig elinstallatör får ansluta dem fast.";
  @override
  String get stekkerRegelsOnbekend =>
      "Vi känner inte till reglerna för balkongsolceller i ditt land. Hur många watt som är tillåtet och om du själv får koppla in setet i ett eluttag skiljer sig mellan länder. Kolla de lokala reglerna innan du kopplar in det.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Har din Shelly ett lösenord? Då kan appen inte läsa av den just nu. Låt lösenordet vara på.";
  @override
  String get koppelStapHuawei =>
      "Be din installatör slå på Modbus TCP i din Huawei-dongel eller växelriktare. Appen läser bara.";
  @override
  String get koppelStapSungrow =>
      "Be din installatör slå på Modbus TCP i din Sungrow WiNet-S, eller använd växelriktarens LAN-port. Skriv IP-adressen här.";
  @override
  String get koppelStapOpenDtu =>
      "Låt läsning utan lösenord vara påslagen i OpenDTU:s säkerhetsinställningar.";
  @override
  String get koppelStapApsystems =>
      "Slå på lokalt läge i appen AP EasyPower. Appen läser via port 8050.";
  @override
  String get koppelStapMarstek =>
      "Slå på Open API i Marstek-appen. Fungerar det inte, fråga Marsteks support. Skriv batteriets IP-adress här.";
  @override
  String get koppelStapHomey =>
      "Slå på det lokala API:et i inställningarna för din Energy Dongle i Homey-appen. Där står även IP-adressen. Appen läser bara en mätare utan kryptering, som i Nederländerna och Belgien.";
  @override
  String get koppelStapSparky =>
      "Det lokala API:et är på från firmware 95 (Flint: 105). Du kan kontrollera det i Chargee-appen: Profile → My House → Local API. Appen läser bara en mätare utan kryptering, som i Nederländerna och Belgien.";
  @override
  String get koppelStapSmartGateways =>
      "Anslut gatewayen till ditt wifi som Smart Gateways manual säger. Skriv gatewayens IP-adress här; du hittar den i din router. Appen läser port 82.";
  @override
  String get koppelStapEcoTracker =>
      "Skriv din EcoTrackers IP-adress här; du hittar den i din router. Ingen anslutning? Kontrollera i everHome-appen att Lokaler HTTP-Server är på.";
  @override
  String get aqKoppelStapAdres =>
      "Skriv enhetens IP-adress här; du hittar den i din router. Appen läser bara.";
  @override
  String get aqKoppelStapGoEController =>
      "Slå på din Controllers lokala HTTP-API v2 i go-e-appen. Skriv Controllerns IP-adress här. Appen läser bara elnätet och solpanelerna.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Skriv din SmartEVSE:s IP-adress. Appen läser mätaren som heter EV METER i menyn; står den på Disabled finns det ingen effekt att läsa.";
  @override
  String aqKoppelMenu(String pad) =>
      "I tillverkarens meny: $pad. På ett annat språk kan det heta något annat.";
  @override
  String get koppelStapEvcc =>
      "Skriv här IP-adressen till enheten som evcc körs på; du hittar den i din router. Appen läser ditt hembatteri, dina paneler och vad din laddbox laddar nu från evcc, port 7070. Den styr ingenting. Har evcc en nätmätare läser appen också vad den mäter.";
  @override
  String get koppelStapIammeter =>
      "Anslut din IAMMETER till ditt wifi. Skriv dess IP-adress här; du hittar den i din router. Appen läser bara effekten, utan IAMMETERs moln.";
  @override
  String get koppelStapIotawatt =>
      "Döp i IoTaWatt serien för din elanslutning till Grid och den för dina paneler till Solar. Slå på ”Allow negative values” för Grid, så att appen ser när du matar ut el. Har din IoTaWatt ett lösenord? Då kan appen inte läsa den just nu. Behåll lösenordet.";
  @override
  String get koppelStapEchonet =>
      "Skriv här IP-adressen till din HEMS-styrenhet, ditt hembatteri eller din växelriktare; du hittar den i din router. Appen frågar via ECHONET Lite vad dina paneler, ditt hembatteri och din elmätare gör nu. Den styr ingenting.";
  @override
  String get koppelStapAmsReader =>
      "Ge din AMS reader en fast adress i din router och skriv den IP-adressen här. Appen läser effekten direkt från läsaren, utan moln. Ett lösenord på läsaren får vara kvar.";
  @override
  String get koppelShellyKanalen =>
      "Lägg ihop alla kanaler";
  @override
  String get koppelShellyKanalenHulp =>
      "Din Shelly har flera kanaler. Mäter de hela huset tillsammans? Slå på det här. Mäter en kanal bara solpanelerna eller en enda apparat? Låt det vara av.";
  @override
  String get koppelTekenOm =>
      "Byt plus och minus";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Köpet är kopplat till ditt Apple-konto. Andra i hushållet som har ett eget konto behöver köpa själva.";
  @override
  String get koopAccountGoogle =>
      "Köpet är kopplat till ditt Google-konto. Andra i hushållet som har ett eget konto behöver köpa själva.";
  @override
  String get geldTerugIos =>
      "Inte nöjd? Du kan begära återbetalning hos Apple: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Provperioden har inte börjat · öppna SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Koppla din mätare eller växelriktare (test)';
  @override
  String get koppelProefUitleg =>
      'Nytt: appen läser bara, i ditt eget wifi. En testrapport hjälper oss.';
  @override
  String get koppelStuurVerslag =>
      'Skicka testrapport';
  @override
  String get koppelVerslagVraag =>
      'Det fungerar. Vill du hjälpa oss? Skicka den korta testrapporten. Den innehåller ingen adress eller serienummer.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (uppskattat)';
  @override
  String get heleDagUren => 'hela dagen';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Din el är billigare vissa fasta tider. Utan appen går en maskin ofta under de billiga timmarna. Därför står det inget belopp här. Fyll i priserna per kWh för dina timmar under $instellingen → $stroomEnPrijs; då räknar appen ut beloppet.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Paneler under snö";
  @override
  String get sneeuwUitleg =>
      "I dag räknar appen inte med sol. Appen hoppar över den här dagen när den lär sig hur mycket dina paneler ger.";
  @override
  String get sneeuwGezet =>
      "Paneler under snö: i dag räknar appen inte med solen.";
  @override
  String get buurDelen => "Berätta för en granne med solpaneler";
  @override
  String get buurTekst =>
      "SunMoment säger när tvättmaskin och diskmaskin helst ska gå på din egen solel.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "$kw\u00A0kW över nu.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Förra veckan: $n ${_plural(n, one: 'gång', other: 'gånger')} på egen solel.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Mätare";
  @override
  String get koppelGroepOmvormer =>
      "Växelriktare";
  @override
  String get koppelGroepBatterij =>
      "Batteri";
  @override
  String get koppelBatterijViaOmvormer =>
      "Sitter ditt batteri på växelriktaren (till exempel BYD)? Koppla då växelriktaren. Den visar batteriet också.";
  @override
  String get koppelIpNakijken =>
      "Kontrollera också att IP-adressen stämmer. Du hittar den i din router eller i enhetens app.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Svarar inte, fast din andra enhet svarar. Är den påslagen, eller har din router gett den en annan IP-adress?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Obs: enligt sin egen klocka är den här mätningen från $tijd. Får enheten fortfarande data, och går dess klocka rätt?";
  @override
  String get koppelPoortDicht =>
      "Enheten finns där men släpper inte in appen. Kopplingen är nog fortfarande avstängd.";
  @override
  String get koppelNacht =>
      "Det är mörkt nu. Vissa växelriktare sover då och svarar inte. Försök igen på dagen.";
  @override
  String get koppelStapHomeWizardV2 =>
      "För en P1-mätare med det nya API:et (v2). Tryck på Testa. Tryck sedan på knappen på din P1-mätare när appen ber om det.";
  @override
  String get koppelDrukKnop =>
      "Tryck nu kort på knappen på din P1-mätare. Appen väntar.";
  @override
  String get koppelKnopTeLaat =>
      "Knappen trycktes inte in. Tryck på Testa igen.";
  @override
  String get koppelCertFout =>
      "Den här enheten kan inte bevisa att den är en äkta HomeWizard-mätare. Appen pratar inte med den.";
  @override
  String get koppelSleutelWeg =>
      "Appen får inte längre läsa din mätare. Tryck på Testa och tryck på knappen igen.";
  @override
  String get koppelStapKostal =>
      "Be din installatör slå på Modbus/SunSpec (TCP) i din KOSTAL-växelriktare. Skriv IP-adressen här.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Mer om köpet";
  @override
  String get liveMinderZon =>
      "Dina paneler ger just nu mindre än väntat.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Din växelriktare rapporterar ett fel. Titta i dess egen app eller ring din installatör.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Vad skulle ett hembatteri göra?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Med ett batteri på $size\u00A0kWh: ungefär ${oneOrRange(low, high)}\u00A0kWh per dag från batteriet till ditt hem de kommande $n dagarna.";
  @override
  String get batterijCheckGeen =>
      "De kommande dagarna blir det för lite sol över för att ladda ett batteri.";
  @override
  String get batterijCheckUitleg =>
      "En uppskattning utifrån väderprognosen och den förbrukning appen räknar med (90\u00a0% användbart, 89\u00a0% verkningsgrad). Inget köpråd och inget om återbetalningstid.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Utifrån kilometer";
  @override
  String get autoKmVeld =>
      "Kilometer mellan två laddningar";
  @override
  String get autoVerbruikVeld =>
      "Din bils förbrukning (kWh per 100\u00A0km, står på bilens skärm)";
  @override
  String get autoTweeAutos =>
      "Två bilar på en laddbox? Lägg ihop det de laddar.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Så ser en dag ut (exempel)";
  @override
  String get voorbeeldLabel =>
      "Exempel, inte ditt hem";
  @override
  String voorbeeldDag(String from, String to) =>
      "En solig dag. Bästa tiden för dina apparater är mellan $from och $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: sätt på den kl. $at";
  @override
  String get voorbeeldUitleg =>
      "Så ser I dag ut. När appen är inställd räknar den med din plats, dina paneler och apparater. Belopp ser du först med dina egna uppgifter.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Smart kontakt (Shelly)";
  @override
  String get stekkerUitleg =>
      "Slå på en apparat med en Shelly-kontakt i ditt eget wifi. Bara när du trycker på knappen, aldrig av sig själv. Inte för torktumlaren. Låt bara en apparat gå när det är säkert. Fungerar bara med en apparat som själv fortsätter med det valda programmet efter ett strömavbrott. Prova det först.";
  @override
  String stekkerAdres(String name) =>
      "Kontaktens adress för $name";
  @override
  String get stekkerKnop =>
      "På via kontakt";
  @override
  String get stekkerFout =>
      "Kontakten svarade inte. Slå på apparaten själv.";
  @override
  String get stekkerWachtwoord =>
      "Kontaktens lösenord (bara om du har satt ett)";
  @override
  String get stekkerFoutWachtwoord =>
      "Kontakten ber om ett lösenord, eller så är lösenordet fel. Slå på apparaten själv.";
  @override
  String get stekkerFoutGeweigerd =>
      "Kontakten vill inte slå på: den har skyddat sig själv (för hög effekt, för varm eller ett spänningsfel). Apparaten är inte på.";
  @override
  String stekkerTimer(int minutes) =>
      "Kontakten är på, men en timer i kontakten stänger av den av sig själv om $minutes min. Tar ditt program längre tid, stäng av den timern i Shelly-appen.";
  @override
  String get stekkerFoutHttps =>
      "Den här kontakten pratar bara säkert (HTTPS, som nya Shelly). Det kan appen ännu inte på iPhone och iPad. Slå på apparaten själv.";
  @override
  String get stekkerFoutAnder =>
      "En annan enhet än tidigare svarar på den här adressen. Inget har slagits på. Är det din nya kontakt, ange adressen igen.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Annan SunSpec-växelriktare";
  @override
  String get koppelStapSma =>
      "Be din installatör slå på Modbus i din SMA-växelriktare. Sedan läser appen utan lösenord. Skriv IP-adressen här.";
  @override
  String get koppelStapSolarEdge =>
      "Be din installatör slå på Modbus TCP i din SolarEdge-växelriktare; det fungerar bara via nätverkskabel. Bara en enhet i taget kan ansluta. Appen provar själv port 1502 och 502.";
  @override
  String get koppelStapSunSpec =>
      "Be din installatör slå på Modbus TCP (SunSpec). Säg att appen bara läser.";
  @override
  String get koppelStapVictron =>
      "På skärmen på din Victron GX: Settings → Integrations → Modbus TCP Server → på. Välj endast läsning om du kan välja det.";
  @override
  String get koppelStapZendure =>
      "Lägg till HEMS i Zendure-appen och stäng det igen. Då slås det lokala API:et på.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Klart: ditt batteri är ${percent(pct)} fullt nu.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Ditt batteri är fullt runt $tijd; sätt på dina apparater efter det.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Koppla din mätare eller växelriktare";
  @override
  String get koppelIntro =>
      "Finns det en smart mätare eller växelriktare i ditt wifi? Då visar appen vad du verkligen producerar just nu. Bara läsning, bara hemma.";
  @override
  String get koppelZoeken =>
      "Söker efter mätare som visar sig i ditt wifi…";
  @override
  String get koppelZoekOpnieuw =>
      "Sök igen";
  @override
  String get koppelNietsGevonden =>
      "Ingen mätare visar sig i ditt wifi. De flesta märken gör inte det: välj ditt märke nedan.";
  @override
  String get koppelKiesMerk =>
      "Eller välj ditt märke";
  @override
  String get koppelIpAdres =>
      "IP-adress";
  @override
  String get koppelIpHulp =>
      "Den finns i routerns app eller på enhetens lilla skärm. Den ser ut som 192.168.1.23.";
  @override
  String get koppelTest =>
      "Testa";
  @override
  String get koppelBewaar =>
      "Spara";
  @override
  String get koppelOntkoppel =>
      "Koppla från";
  @override
  String koppelLaatstGezien(String tijd) =>
      "senast sedd $tijd";
  @override
  String get koppelNogNietGezien =>
      "inte sedd än";
  @override
  String koppelGeluktTerug(String kw) =>
      "Klart: din mätare säger att du matar in $kw\u00A0kW på nätet nu.";
  @override
  String get koppelStapHomeAssistant =>
      "Skapa en långlivad åtkomsttoken i Home Assistant under din profil → Säkerhet och klistra in den nedan. Skriv IP-adressen till din Home Assistant (port 8123). Appen läser elnätet, panelerna och batteriet så som din energipanel känner till dem. Skapa helst en separat användare utan administratörsrättigheter för det.";
  @override
  String get koppelStapYouless =>
      "Skriv IP-adressen till din YouLess; du hittar den i din router. Appen läser effekten direkt från YouLess, utan moln. Har den ett lösenord? Då kan appen inte läsa den, för appen loggar inte in. Låt lösenordet vara på.";
  @override
  String get koppelStapEsphome =>
      "Skriv IP-adressen till din SlimmeLezer eller annan ESPHome-P1-läsare. ESPHomes webbserver måste vara på; på SlimmeLezer är den på från början. Appen läser bara effekten.";
  @override
  String get koppelStapPowerfox =>
      "Skriv IP-adressen till din poweropti och, nedan, enhets-ID:t från etiketten. Den lokala anslutningen fungerar bara med den betalda tjänsten powerfox PRO och firmware v2.02.07 eller nyare.";
  @override
  String get koppelStapWattwaechter =>
      "Skriv IP-adressen till din WattWächter. Har du slagit på API-säkerheten? Klistra då in lästoken från Einstellungen → API-Sicherheit nedan. Ger den ingen effekt, lås först upp din mätares PIN-kod.";
  @override
  String get koppelStapSmaMeter =>
      "Skriv IP-adressen till din SMA Energy Meter eller Sunny Home Manager. Mätaren skickar själv ut sina mätvärden i ditt nätverk; din router måste släppa igenom multicast.";
  @override
  String get koppelStapFritz =>
      "Skriv IP-adressen till din FRITZ!Box (oftast 192.168.178.1) och en FRITZ!Box-användare med behörigheten Smart Home; skapa helst en separat användare för det. Appen läser bara det som din FRITZ!Smart Energy 250 mäter.";
  @override
  String get koppelStapTasmota =>
      "Skriv IP-adressen till din Tasmota-enhet. För en smart kontakt lämnar du Mätvärde tomt. För en IR-läsare på din mätare skriver du namnet från ditt skript, till exempel SML.Power_curr. Finns det ett webblösenord, fyll i det.";
  @override
  String get koppelStapGoodwe =>
      "Slå på Modbus TCP i SEMS+-appen; växelriktaren måste vara uppkopplad. Går det inte, fråga din installatör. Skriv IP-adressen till din växelriktare här. Appen läser bara.";
  @override
  String get koppelStapAnker =>
      "Slå på Modbus TCP i Anker-appen under inställningarna för tredje part (Three-Party Control). Skriv IP-adressen till din Solarbank eller Smart Meter här. Fungerar med Solarbank Max, XE och 4 E5000 Pro, inte med Solarbank 1, 2 eller 3.";
  @override
  String get koppelStapPeblar =>
      "Skapa en token för det lokala API:et under de avancerade inställningarna på din Peblars webbsida och klistra in den nedan. Skriv laddboxens IP-adress här. Firmware 1.6 eller nyare.";
  @override
  String get koppelStapGoE =>
      "Slå på det lokala HTTP API v2 i go-e-appen. Skriv IP-adressen till din laddbox här. Appen läser bara om bilen laddar och hur snabbt.";
  @override
  String get koppelStapNrgkick =>
      "Slå på det lokala API:et i NRGkick-appen. Skriv IP-adressen här. Har du ställt in ett användarnamn och lösenord för API:et, fyll i dem.";
  @override
  String get koppelStapKebaP30 =>
      "Be din installatör slå på UDP-gränssnittet med DIP-brytaren DSW1.3 inne i laddboxen. Skriv IP-adressen här. Använd inte Modbus samtidigt.";
  @override
  String get koppelStapKebaP40 =>
      "Slå på Modbus TCP i KEBA eMobility-appen. Skriv IP-adressen till din laddbox här. Använd inte UDP-gränssnittet samtidigt.";
  @override
  String get koppelStapCfos =>
      "Skriv IP-adressen till din cFos Power Brain. Har webbsidan ett lösenord, fyll i användare och lösenord.";
  @override
  String get koppelStapWarp =>
      "Skriv IP-adressen till din WARP-laddbox. Appen läser dess inbyggda mätare; en WARP utan mätare ger ingen effekt.";
  @override
  String get koppelStapSessy =>
      "Skriv IP-adressen till din Sessy och användarnamnet och lösenordet som står på dongeln. Appen läser batteriets laddning och effekt.";
  @override
  String get koppelStapSessyP1 =>
      "Skriv IP-adressen till din Sessy P1-dongel och användarnamnet och lösenordet som står på dongeln. Appen läser vad du tar från och matar in på nätet.";
  @override
  String get koppelStapFenecon =>
      "Skriv IP-adressen till din FEMS. Läsgränssnittet ingår i FEMS. Har du ändrat gästlösenordet? Fyll då i det nya nedan.";
  @override
  String get koppelStapIndevolt =>
      "Slå på det lokala gränssnittet (HTTP) i Indevolt-appen. Skriv IP-adressen till ditt batteri här.";
  @override
  String get koppelStapEcoflow =>
      "Slå på Modbus TCP för din EcoFlow STREAM, så som EcoFlow beskriver. Skriv IP-adressen till systemets huvudenhet här. Appen läser bara.";
  @override
  String get koppelStapBluetti =>
      "Slå på Modbus TCP på din BLUETTIs webbsida. Skriv IP-adressen här. Appen läser bara.";
  @override
  String get koppelStapBluettiMeter =>
      "Slå på Modbus TCP på webbsidan för din BLUETTI S Meter. Skriv IP-adressen här. Appen läser bara.";
  @override
  String get koppelStapHomevolt =>
      "Be Tibbers support att slå på det lokala gränssnittet i din Homevolt. Skriv sedan IP-adressen och lösenordet till din Homevolts webbsida här.";
  @override
  String get koppelWaaromInstallateur =>
      "Varför via din installatör?";
  @override
  String get koppelWaaromZo =>
      "Varför behövs det?";
  @override
  String get koppelWaaromSma =>
      "Modbus är avstängt från fabrik hos SMA. Det går bara att slå på med en installatörsinloggning, i samma meny som nätinställningarna, som SMA skyddar extra med Grid Guard-koden. Därför gör din installatör det. Sedan läser appen utan lösenord.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec finns i de avancerade inställningarna i din KOSTAL. De är inte öppna för ägaren: inloggning som installatör kräver installatörens servicekod. Sedan läser appen utan lösenord.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP är avstängt från fabrik. Det slås på i SolarEdge Go, installatörernas app, i menyn för driftsättning av växelriktaren. Därför frågar du din installatör.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Bra att veta: en SolarEdge-växelriktare tillåter bara en Modbus-anslutning i taget, och bara via nätverkskabel. Använder ett hembatteri, en energistyrning, evcc eller en annan app redan anslutningen kan bara en av de två ansluta: appen eller det systemet. Appen säger då att den inte når växelriktaren. Anslut i så fall hellre det systemet (appen läser också evcc och Home Assistant) eller en separat mätare, till exempel P1 eller Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Port 502 för Modbus TCP är avstängd från fabrik på WiNet-S, och Sungrow råder att bara slå på det som behövs. Sungrow säger inte om du som ägare får göra det själv; din installatör kan.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP slås på i SEMS+-appen. GoodWe säger inte om det går med ett vanligt ägarkonto. Lyckas du inte kan din installatör göra det. Appen läser bara.";
  @override
  String get koppelWaaromKebaP30 =>
      "DIP-brytaren sitter inne i laddboxen. För att komma åt den måste höljet av, och bakom det finns nätspänning. Det är ett jobb för en elektriker: öppna inte laddboxen själv.";
  @override
  String get koppelWaaromHomevolt =>
      "Homevolts lokala gränssnitt är avstängt från fabrik. Bara Tibbers support kan slå på det; de kontrollerar först att det går för ditt batteri. Sedan väljer du själv ett lösenord för din Homevolts webbsida.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox öppnar bara poweroptis lokala gränssnitt med den betalda PRO-tjänsten. Utan PRO kan appen inte läsa din poweropti, inte ens med rätt enhets-ID.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Appen läser bara. Med en token från en separat användare utan administratörsrättigheter får appen inte mer åtkomst än den behöver. Vill du sluta, ta då bort den token eller den användaren i Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Talar om för appen vad du just nu matar ut till eller tar från elnätet.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Talar om för appen vad dina paneler producerar just nu.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Talar om för appen hur fullt ditt batteri är.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Talar om för appen om bilen laddar just nu.";
  @override
  String get koppelZoekMerk =>
      "Sök efter ditt märke";
  @override
  String get koppelZoekGeen =>
      "Inget märke hittades.";
  @override
  String get koppelZoekViaHub =>
      "Finns inte ditt märke? Använder du evcc eller Home Assistant, anslut hellre det: de läser många andra märken.";
  @override
  String get koppelGHomeWizardVraag =>
      "Har du en HomeWizard-mätare eller Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Appen kan inte läsa HomeWizard-enheter direkt. Läser du redan din HomeWizard i ditt eget Home Assistant eller evcc? Anslut då det: appen läser din mätare där.";
  @override
  String get koppelGHomeWizardAndere =>
      "Eller anslut en annan P1-läsare som appen känner till:";
  @override
  String get koppelKlaarToken =>
      "Ha redo: IP-adressen och en token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Ha redo: IP-adressen och lösenordet.";
  @override
  String get koppelKlaarLogin =>
      "Ha redo: IP-adressen, användarnamnet och lösenordet.";
  @override
  String get koppelKlaarApparaatId =>
      "Ha redo: IP-adressen och enhets-ID:t från etiketten.";
  @override
  String get koppelVraagModbusAan =>
      "Fråga din installatör om Modbus TCP är påslaget.";
  @override
  String get koppelSolarEdgeBezet =>
      "Använder ett annat system redan Modbus-anslutningen? Din SolarEdge tillåter bara en i taget, och bara via nätverkskabel.";
  @override
  String get koppelStapKostalKsem =>
      "Slå på ”TCP Slave” för Modbus på webbsidan för din KOSTAL Smart Energy Meter och spara inställningarna. Lyckas du inte, fråga din installatör. Skriv IP-adressen till din KSEM här. Appen läser bara. Låt krypteringen (TLS) för Modbus vara avslagen; appen läser på port 502.";
  @override
  String get koppelStapNeurio =>
      "Skriv IP-adressen till din Neurio-sensor eller Generac PWRview; du hittar den i din router. Appen läser sensorn i ditt eget nätverk, utan konto.";
  @override
  String get koppelStapSolakon =>
      "Din Solakon ONE måste finnas i ditt nätverk, med Modbus TCP påslaget. Skriv IP-adressen här; du hittar den i din router. Appen ser elnätet bara om en mätare från Solakon är ansluten. Appen läser bara.";
  @override
  String get koppelStapSunEnergyXt =>
      "Slå på det lokala läget för ditt batteri i SunEnergyXT-appen. Skriv IP-adressen till ditt batteri här; du hittar den i SunEnergyXT-appen. Appen lyssnar bara och skickar inget till batteriet. Ett test kan ta upp till 11 sekunder. Så länge det lokala läget är på kan SunEnergyXT-appen inte styra batteriet, och ändringar av strategin via molnet är blockerade. Slå av det lokala läget igen för att ångra det.";
  @override
  String get koppelLoginFout =>
      "Enheten godtar inte lösenordet eller token. Kontrollera det, skriv det igen och tryck på Testa.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Din FRITZ!Box blockerar inloggning en stund efter ett felaktigt lösenord. Vänta några minuter, kontrollera lösenordet och tryck på Testa.";
  @override
  String get koppelFritzStrooilicht =>
      "FRITZ!Smart Energy 250 ser ströljus. Kontrollera att den sitter rakt och stadigt på mätarens optiska port.";
  @override
  String get koppelFritzGeenWaarden =>
      "FRITZ!Smart Energy 250 får inga värden från din mätare just nu. Sitter den på mätarens optiska port? Försök igen om en minut.";
  @override
  String get koppelSolakonMeter =>
      "Solakon-mätare eller strömtång ansluten";
  @override
  String get koppelStekkerVraag =>
      "Vad sitter bakom den här kontakten? Appen använder en kontakt bara för balkongpaneler, aldrig som din nätanslutning.";
  @override
  String get koppelStekkerBalkon =>
      "Balkongpaneler";
  @override
  String get koppelStekkerAnders =>
      "Något annat";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Bra att veta: så länge det lokala läget är på kan du inte längre styra batteriet med SunEnergyXT-appen. Stänger du av det lokala läget igen går det igen, men då kan den här appen inte längre läsa batteriet.";
  @override
  String get koppelStapMennekes =>
      "Be din installatör slå på Modbus TCP-servern för energihanteringssystem i din laddbox. Skriv IP-adressen till din laddbox här. Fungerar med AMTRON 4You 500 och 4Business 700. Appen läser bara.";
  @override
  String get koppelWaaromMennekes =>
      "Enligt MENNEKES snabbguide får bara en behörig elektriker slå på Modbus TCP-servern i laddboxen. Därför ber du din installatör.";
  @override
  String get koppelStapSolarAssistant =>
      "SolarAssistants lokala API behöver ett lokalt lösenord: ställ in det under ”Configuration → Configure local access”. Skriv din SolarAssistants IP-adress här och klistra in en token från din SolarAssistant nedan. Appen läser bara.";
  @override
  String get koppelStapSunStrong =>
      "Skriv IP-adressen till din PVS5 eller PVS6 här; du hittar den i din router. Skriv serienumret på din PVS nedan; det står i SunStrong Connect-appen eller på etiketten. Kräver firmware 2025.06 eller nyare på en PVS6, 2025.11 eller nyare på en PVS5. Appen läser bara.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong gör lösenordet till din PVS lokala API av serienumret. Appen räknar ut det själv från serienumret och visar det aldrig. Bara det lösenordet stannar på den här telefonen, i den säkra lagringen; serienumret gör det inte.";
  @override
  String get koppelStapBosch =>
      "Fungerar med K 40 RF (MX400) från Bosch, Buderus och IVT, firmware 15.00.01 eller nyare. Skriv gatewayens IP-adress här; du hittar den i din router. Skriv Login och Pass från gatewayens etikett nedan. Tryck på knapparna WLAN och Wireless på gatewayen samtidigt i 1 sekund (lamporna blinkar blått) och tryck på Testa inom 5 minuter. Appen läser bara.";
  @override
  String get koppelWaaromBosch =>
      "Bosch ber en gång om Login och Pass från etiketten och ett tryck på knapparna: så visar du att du kommer åt gatewayen. Appen använder lösenordet från etiketten en gång för att få en token och sparar det inte. Bara token stannar på den här telefonen, i den säkra lagringen.";
  @override
  String get koppelKlaarSerienummer =>
      "Ha redo: IP-adressen och serienumret på din PVS.";
  @override
  String get koppelKlaarLabel =>
      "Ha redo: IP-adressen samt Login och Pass från gatewayens etikett. Du trycker också på två knappar på gatewayen.";
  @override
  String get koppelSerienummer =>
      "Serienummer";
  @override
  String get koppelLabelLogin =>
      "Login (etikett)";
  @override
  String get koppelLabelPass =>
      "Pass (etikett)";
  @override
  String get koppelDrukKnoppen =>
      "Tryck nu på knapparna WLAN och Wireless på din gateway samtidigt i 1 sekund. Appen väntar.";
  @override
  String get koppelKnoppenTeLaat =>
      "Knapparna trycktes inte in. Tryck på Testa igen.";
  @override
  String get koppelCertAnders =>
      "Den här enheten visar ett annat certifikat än första gången. Därför ansluter appen inte till den. Har du bytt ut enheten? Koppla bort den och koppla den igen.";
  @override
  String get koppelGroepWarmtepomp =>
      "Värmepump";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Talar om för appen vad värmepumpen drar nu och hur varm varmvattenberedaren är.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Klart: din värmepump drar nu $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Klart: vattnet i din varmvattenberedare är nu $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Via internet, med din egen nyckel";
  @override
  String get koppelGroepCloudUitleg =>
      "För märken som appen inte kan läsa på ditt wifi, eller när det inte fungerar. Du skapar själv en nyckel i ditt konto hos märket.";
  @override
  String get koppelWerktViaInternet =>
      "Fungerar via internet: appen läser märkets server, inte enheten på ditt wifi.";
  @override
  String get koppelStapFoxEss =>
      "Logga in på Fox ESS Cloud. Skapa en API-nyckel i ditt personliga center under API-hantering. Välj nedan servern du loggar in på och klistra in nyckeln. Appen läser bara, högst en gång i minuten.";
  @override
  String get koppelStapSenec =>
      "Logga in på developer.senec.com med ditt SENEC-konto. Prenumerera på en produkt där; då får du en prenumerationsnyckel. Klistra in den nedan. Appen läser bara, högst en gång i minuten.";
  @override
  String get koppelStapVictronVrm =>
      "Fungerar inte kopplingen till din GX på ditt wifi, eller är du inte hemma? Skapa då en access token i VRM och klistra in den nedan. Appen läser bara, högst en gång i minuten.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Uppgifterna går från servern hos $merk direkt till den här telefonen, med din egen nyckel. Det finns ingen server från oss emellan. Nyckeln stannar bara på den här telefonen, i dess säkra lagring. Vill du sluta? Koppla från här, eller ta bort nyckeln i ditt konto hos $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Ha redo: en nyckel som du själv skapar i ditt konto hos $merk.";
  @override
  String get koppelCloudSleutel =>
      "Din egen nyckel";
  @override
  String get koppelKiesInstallatie =>
      "Du har fler än en anläggning i VRM. Välj nedan vilken appen läser; den testas direkt.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Nyckeln fungerar inte (längre). Skapa en ny i ditt konto hos $merk, klistra in den här och tryck på Testa.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oud ersätts av $nieuw. Appen läser en enhet av varje slag.";
  @override
  String get koppelAdresKloptNiet =>
      "Den här adressen stämmer inte. Den ser ut ungefär som 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Din nyckel fungerar, men det finns ingen anläggning i ditt konto hos $merk. Skapa nyckeln i det konto som din anläggning hör till.";
  @override
  String get koppelFoxServerNakijken =>
      "Valde du ovan den server som du loggar in på?";
  @override
  String get koppelViaInternetKort =>
      "via internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Nyckeln har raderats från den här telefonen. Ta bort den även i ditt konto hos $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Koppla från?";
  @override
  String get koppelOntkoppelUitleg =>
      "Appen slutar läsa och raderar nyckeln eller lösenordet från den här telefonen. Du kan koppla igen senare.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Appen slutar läsa. Du kan koppla igen senare.";
  @override
  String get koppelToonSleutel =>
      "Visa texten";
  @override
  String get koppelVerbergSleutel =>
      "Dölj texten";
  @override
  String get koppelOpslaanVraag =>
      "Testet lyckades. Vill du spara den här enheten innan du går tillbaka?";
  @override
  String koppelGekoppeld(String label) =>
      "Kopplad: $label. Appen visar nu dina riktiga mätvärden.";
  @override
  String get koppelTestBezig =>
      "Testar…";
  @override
  String get koppelNietOpIphone =>
      "Det här märket fungerar inte på iPhone än. Appen läser inte av det här.";
  @override
  String get koppelIntroCloud =>
      "Koppla din mätare, växelriktare, ditt batteri, din laddbox eller värmepump. Då visar appen vad du verkligen producerar och använder just nu. Appen läser bara: de flesta märken i ditt eget wifi, några via internet med din egen nyckel.";
  @override
  String get koppelProefUitlegCloud =>
      "Nytt: appen läser bara, i ditt eget wifi eller via internet med din egen nyckel. En testrapport hjälper oss.";
  @override
  String get koppelSerienummerKort =>
      "Skriv hela serienumret för din PVS, som på etiketten.";
  @override
  String get koppelGekoppeldKort =>
      "kopplad";
  @override
  String koppelGeluktWatt(String w) =>
      "Klart: din mätare visar nu $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Märken som hittades: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Märkets server svarar inte just nu. Har du internet? Försök igen om några minuter.";
  @override
  String get onlineApparaatCloud =>
      "Din kopplade enhet, via märkets server";
  @override
  String get onlineStuurtSleutel =>
      "Skickat: din egen nyckel för det märket. Tillbaka: mätvärdena från din enhet.";
  @override
  String get eigenPrijsTitel =>
      "Ditt eget elpris";
  @override
  String get eigenPrijsNiet =>
      "Med ditt eget Tibber-konto";
  @override
  String get eigenPrijsUitleg =>
      "Har du ett dynamiskt avtal hos Tibber? Logga då in med ditt eget Tibber-konto. Appen planerar sedan med ditt eget pris per kvart, allt inräknat. Det här är en beta, bara i testversioner.";
  @override
  String get eigenPrijsWaarom =>
      "Varför?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Priserna går från Tibber direkt till den här telefonen. Det finns ingen server från oss emellan. Din inloggning stannar krypterad på den här telefonen. Vill du sluta? Tryck på Koppla från här: appen raderar då din inloggning och dina priser. Slår du på den krypterade säkerhetskopian av enhetsnycklar följer din inloggning med i säkerhetskopian, krypterad med din lösenfras. Ditt tillstånd drar du tillbaka helt i ditt Tibber-konto.";
  @override
  String get eigenPrijsInloggen =>
      "Logga in hos Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Efter inloggningen hamnar du på en sida från SunMoment. Kopiera adressen till den sidan och klistra in den här.";
  @override
  String get eigenPrijsPlakVeld =>
      "Adress efter inloggningen";
  @override
  String get eigenPrijsKoppel =>
      "Koppla";
  @override
  String get eigenPrijsGekoppeld =>
      "Kopplad. Appen planerar med ditt eget pris.";
  @override
  String get eigenPrijsBron =>
      "Källa: Tibber (ditt eget avtal)";
  @override
  String get eigenPrijsOntkoppel =>
      "Koppla från";
  @override
  String get eigenPrijsOpnieuw =>
      "Logga in hos Tibber igen för att fortsätta använda ditt eget pris.";
  @override
  String get eigenPrijsFout =>
      "Det gick inte att koppla. Logga in igen och klistra in den nya adressen.";
  @override
  String get eigenPrijsKiesHuis =>
      "Vilket hem?";
  @override
  String get eigenPrijsGeenHuis =>
      "Det finns inget hem i ditt Tibber-konto.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Ditt eget pris är negativt ${isToday ? "i dag" : "i morgon"} från $van till $tot: då får du betalt för elen du använder. Måste något köras ändå, gör det då.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Ditt eget pris är negativt nu, till $tot: du får betalt för elen du använder. Måste något köras ändå, gör det nu.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Dina priser är kända till $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Dina priser för i dag är kända. Priserna för i morgon kommer oftast under eftermiddagen.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Dina priser för i dag och i morgon är kända.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Inga priser från Tibber har kommit än. Appen försöker igen senare.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Ditt Tibber-pris är i $munt. Appen klarar inte den valutan än, så den planerar utan ditt eget pris.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Ditt Tibber-pris är i $munt, men appen räknar här i $hier. Därför planerar den utan ditt eget pris.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Det här är inte adressen efter inloggningen. Kopiera adressen till SunMoment-sidan och klistra in den här.";
  @override
  String get eigenPrijsGeweigerd =>
      "Du gav inte Tibber tillstånd. Inget har kopplats.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber går inte att nå just nu. Försök igen om en stund med samma adress.";
  @override
  String get eigenPrijsPlakken =>
      "Klistra in";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Koppla från?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Appen raderar din Tibber-inloggning och dina priser på den här telefonen. Därefter planerar den utan ditt eget pris igen.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Med priserna från $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Källa: $bron (hemma hos dig)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Planera med priserna från $bron";
  @override
  String get thuisPrijsVoor =>
      "Appen planerar då med de här priserna, inte med timpriserna som den hämtar själv.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Appen läser dina elpriser i ditt eget wifi, direkt från $bron. De stannar på den här telefonen. Appen tar priset som $bron anger det. Ingår inte skatt och påslag? Då är beloppen i appen också utan.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Appen frågar $bron efter priserna.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron ger inga priser. Ställ in ditt elpris där först.";
  @override
  String thuisPrijsVast(String bron) =>
      "I $bron är priset detsamma hela dagen. För priset spelar det då ingen roll när du slår på något.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron ber om ett lösenord. Då kan appen inte läsa priserna.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron går inte att nå just nu. Appen kan bara läsa priserna hemma, i ditt eget wifi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Appen kan inte läsa svaret från $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron ger priserna i $munt. Appen kan inte planera med den valutan.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron ger priserna i $munt, men appen räknar här i $hier. Kontrollera att valutan i $bron stämmer.";
  @override
  String get thuisPrijsDagNiet =>
      "Priserna för den här dagen finns inte på telefonen än.";
  @override
  String get thuisPrijsOpen =>
      "Öppna appen hemma, i ditt eget wifi. Då hämtar den dem.";
  @override
  String get onlineEigenPrijs =>
      "Ditt eget elpris, hos Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Skickat: din egen Tibber-inloggning. Tillbaka: dina egna priser.";
  @override
  String get onlineViaInternet =>
      "En enhet som du kopplade via internet, med din egen nyckel, står i den här listan.";
  @override
  String get koppelGroepLaadpaal =>
      "Laddbox";
  @override
  String koppelGeluktLaden(String kw) =>
      "Klart: din laddbox laddar nu med $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Stannar bara på den här telefonen, i dess säkra lagring.";
  @override
  String get koppelApparaatId =>
      "Enhets-ID";
  @override
  String get koppelWachtwoord =>
      "Lösenord";
  @override
  String get koppelWachtwoordAlsAan =>
      "Lösenord (bara om det är på)";
  @override
  String get koppelGebruiker =>
      "Användarnamn";
  @override
  String get koppelMeetwaarde =>
      "Mätvärde";
  @override
  String get koppelMeetwaardeHulp =>
      "Tomt för en smart kontakt. För en mätaravläsare till exempel SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Fyll först i nyckeln eller lösenordet.";
  @override
  String koppelGeluktAf(String kw) =>
      "Klart: din mätare säger att du tar $kw\u00A0kW från nätet nu.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Klart: din växelriktare säger att dina paneler ger $kw\u00A0kW nu.";
  @override
  String get koppelGelukt =>
      "Klart: enheten svarar.";
  @override
  String get koppelStapHomeWizard =>
      "Slå på det lokala API:et för din P1-mätare i HomeWizard-appen.";
  @override
  String get koppelStapFronius =>
      "Har du en Fronius GEN24? Öppna växelriktarens webbsida, gå till Kommunikation → Solar API och slå på den. Går det inte, fråga din installatör.";
  @override
  String get koppelApiUit =>
      "Det lokala API:et är fortfarande avstängt.";
  @override
  String get koppelNietBereikbaar =>
      "Går inte att nå. Är du hemma på ditt wifi?";
  @override
  String get koppelToestemming =>
      "Får appen använda ditt hemnätverk? Slå på Lokalt nätverk under Inställningar → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Enheten ger ett svar som appen inte känner till. Stämmer märket du valde? Skicka då testrapporten nedan till oss.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Den här enheten ber om ett lösenord. Appen loggar inte in, så den kan inte läsa av den just nu.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Den här enheten ber om ett lösenord eller en token. Fyll i det nedan och tryck på Testa igen.';
  @override
  String get amKoppelBezet =>
      'Enheten svarar, men andra appar läser av den just nu. Försök igen om en minut.';
  @override
  String get amKoppelMeterPin =>
      'Din WattWächter får ännu inget effektvärde från din mätare. Sitter den på mätarens optiska port? Ger den fortfarande inget, lås först upp mätarens PIN-kod.';
  @override
  String get amKoppelEsphomeNamen =>
      'Din ESPHome-läsare har inga sensorer med namnen ”Power Consumed” och ”Power Produced”. Appen läser bara de namnen, så som SlimmeLezer har dem.';
  @override
  String get amKoppelLocalNaam =>
      'Fungerar inte namnet? Skriv då IP-adressen; du hittar den i din router.';
  @override
  String get amKoppelShellyGeenEm =>
      'Den här Shellyn har ingen energimätare som appen läser. Appen läser en Shelly EM, 3EM, Pro 3EM, Pro EM eller EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Enheten svarar, men får inga data från din mätare just nu. Sitter den ordentligt på mätarens port? Försök igen om en minut.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant svarar, men din energipanel känner ännu inte till elnätet, panelerna eller batteriet. Ställ in dem där och tryck på Testa igen.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Appen hittar inte det värdet i din Tasmota-enhet. Den ger: $paden. Skriv ett av dem under Mätvärde.';
  @override
  String get koppelGeenThuisAdres =>
      "Det här är ingen adress i ditt eget wifi. Appen skickar inget dit.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Vitvaror via Home Connect (beta)";
  @override
  String get hcUitleg =>
      "För Bosch, Siemens, Neff, Gaggenau och Constructa. Appen ser när din tvättmaskin, torktumlare eller diskmaskin är klar.";
  @override
  String get hcWaarom =>
      "Du loggar in på Home Connects egen sida, i din webbläsare. Appen ser aldrig ditt lösenord. Nyckeln stannar på den här telefonen. Bara om du slår på den krypterade säkerhetskopian av enhetsnycklar följer den med i säkerhetskopian, krypterad med din lösenfras. Appen startar bara något när du trycker.";
  @override
  String get hcKoppel =>
      "Koppla Home Connect";
  @override
  String get hcCodeUitleg =>
      "Logga in på Home Connects sida. Ber den om en kod? Skriv då den här koden:";
  @override
  String get hcOpenPagina =>
      "Öppna sidan";
  @override
  String get hcKopieerCode =>
      "Kopiera koden";
  @override
  String get hcWachten =>
      "Väntar på att du loggar in…";
  @override
  String get hcVerlopen =>
      "Koden har gått ut. Försök igen.";
  @override
  String get hcGeweigerd =>
      "Du gav inget tillstånd. Inget är kopplat.";
  @override
  String get hcGekoppeld =>
      "Kopplad till Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect visar ingen tvättmaskin, torktumlare eller diskmaskin.";
  @override
  String get hcKiesMachine =>
      "Vilken maskin är det här?";
  @override
  String get hcNietGekozen =>
      "Inte vald än. Tryck för att välja.";
  @override
  String get hcOntkoppelVraag =>
      "Nyckeln till Home Connect tas bort från den här telefonen. Dina maskiner märker inget. Tillståndet du gav gäller hos Home Connect tills du drar tillbaka det där.";
  @override
  String hcKlaarOm(String tijd) =>
      "Klar kl. $tijd (enligt din maskin)";
  @override
  String hcStartOm(String tijd) =>
      "Startar kl. $tijd (enligt din maskin)";
  @override
  String hcNaAdvies(String duur) =>
      "Det är $duur senare än vi föreslår.";
  @override
  String hcVoorAdvies(String duur) =>
      "Det är $duur före rådet.";
  @override
  String get hcZoalsAdvies =>
      "Det är precis rådet.";
  @override
  String get hcGeenEindtijd =>
      "Din maskin har ingen sluttid än.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Ställ sluttiden på $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Ställ starttiden på $tijd";
  @override
  String get hcBevestigTitel =>
      "Ställa in maskinen?";
  @override
  String hcBevestigEind(String tijd) =>
      "Din maskin startar det valda programmet senare och är klar kl. $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Din diskmaskin startar det valda programmet kl. $tijd.";
  @override
  String get hcInstellen =>
      "Ställ in";
  @override
  String get hcNietVerbonden =>
      "Din maskin är inte ansluten till Home Connect just nu.";
  @override
  String get hcBedieningUit =>
      "Slå på fjärrstyrning på maskinen.";
  @override
  String get hcStartUit =>
      "Slå på fjärrstart på maskinen. Den är på i ungefär 24\u00A0timmar.";
  @override
  String get hcLokaalBezig =>
      "Någon använder maskinens knappar just nu. Försök igen snart.";
  @override
  String get hcNietKlaar =>
      "Din maskin är inte redo att starta. Slå på den och stäng luckan.";
  @override
  String get hcGeenProgramma =>
      "Välj först ett program på maskinen.";
  @override
  String get hcGelukt =>
      "Klart. Din maskin är inställd.";
  @override
  String hcFout(String tekst) =>
      "Home Connect rapporterar: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect går inte att nå just nu. Försök igen senare.";
  @override
  String get hcOpnieuwKoppelen =>
      "Kopplingen fungerar inte längre. Koppla Home Connect igen.";
  @override
  String get hcVernieuw =>
      "Läs igen";
  @override
  String get hcStaatWacht =>
      "Din maskin väntar nu på starttiden.";
  @override
  String get hcStaatDraait =>
      "Din maskin är igång nu.";
  @override
  String get hcGeenStarttijd =>
      "Din maskin visar ingen starttid än. Kontrollera på maskinen om tiden är inställd.";
  @override
  String get hcNietInAccount =>
      "Den här maskinen finns inte längre i ditt Home Connect-konto.";
  @override
  String hcVoegEerstToe(String machines) =>
      "I Home Connect: $machines. Lägg först till dem bland dina apparater i appen.";
  @override
  String get hcOpslagSlot =>
      "Telefonens säkra lagring kan inte läsas just nu. Lås upp telefonen och försök igen.";
  @override
  String get hcOntkoppelTitel =>
      "Koppla från?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: din tvättmaskin, torktumlare eller diskmaskin (bara testversion)";
  @override
  String get onlineStuurtHomeConnect =>
      "Skickat: din nyckel till Home Connect, och tiden när du ställer in den.";
  @override
  String liveOver(String kw) =>
      "$kw\u00A0kW över nu: ett bra tillfälle att sätta på något.";
  @override
  String liveVanNet(String kw) =>
      "Du tar $kw\u00A0kW från nätet nu.";
  @override
  String livePanelen(String kw) =>
      "Dina paneler ger $kw\u00A0kW nu.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Din bil laddar nu med $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Dina bilar laddar nu tillsammans med $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "Den laddningen kommer nu från nätet, under en dyr timme.";
  @override
  String get liveWachtAlsHetKan =>
      "Dina paneler ger just nu mycket mindre än väntat. Vänta om du kan.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Uppmätt nu: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Ditt batteri är ${percent(pct)} fullt.";
  @override
  String get liveBatterijVol =>
      "Batteriet är fullt: det du sätter på nu kommer från solen.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Diagram";
  @override
  String get grafiekStroom =>
      "El";
  @override
  String get grafiekGisteren =>
      "I går";
  @override
  String get grafiekZon =>
      "Sol, uppmätt";
  @override
  String get grafiekZonVerwacht =>
      "Sol, väntad";
  @override
  String get grafiekVanNet =>
      "Från nätet";
  @override
  String get grafiekNaarNet =>
      "Till nätet";
  @override
  String get grafiekHuis =>
      "Hus";
  @override
  String get grafiekHuisUitleg =>
      "Huset är beräknat: nät plus sol plus batteri.";
  @override
  String get grafiekBesteUren =>
      "Bästa timmarna";
  @override
  String get grafiekPrijzen =>
      "Elpriser";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Högre är dyrare. Belopp ser du när du fyller i ditt eget pris per kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Under linjen är priset under noll.";
  @override
  String get grafiekBatterij =>
      "Batteri";
  @override
  String get grafiekApparaten =>
      "Apparater";
  @override
  String get grafiekAuto =>
      "Billaddning";
  @override
  String get grafiekWarmtepomp =>
      "Värmepump";
  @override
  String get grafiekPerDag =>
      "Per dag";
  @override
  String get grafiek7Dagen =>
      "7 dagar";
  @override
  String get grafiek30Dagen =>
      "30 dagar";
  @override
  String get grafiekAlleenOpen =>
      "Uppmätt medan appen var öppen.";
  @override
  String get grafiekGeenMeting =>
      "Uppmätta diagram kommer när du kopplar en mätare, växelriktare eller ett batteri.";
  @override
  String get grafiekNogNiets =>
      "Inget att visa än.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Sol: högst $kw kl. $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Från nätet $vanNet, till nätet $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Batteri nu $nu, lägst $laag, högst $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: högst $kw, i dag $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Sol $zon, från nätet $vanNet, till nätet $naarNet.";
  @override
  String get grafiekNu =>
      "Nu";
  @override
  String get grafiekGoedkoopsteUur =>
      "Billigaste timme";
  @override
  String get grafiekDeelsGemeten =>
      "Delvis uppmätt";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct egenanvänt";
  @override
  String get grafiekGemiddeldPerDag =>
      "Snitt per dag";
  @override
  String get grafiekGemiddeld =>
      "Snitt";
  @override
  String get grafiekSamenVandaag =>
      "Totalt i dag";
  @override
  String get grafiekTotNu =>
      "Hittills";
  @override
  String get grafiekNietGemeten =>
      "Inte uppmätt";
  @override
  String get grafiekToonTabel =>
      "Visa som tabell";
  @override
  String get grafiekVerbergTabel =>
      "Dölj tabell";
  @override
  String get grafiekKTijd =>
      "Tid";
  @override
  String get grafiekKDag =>
      "Dag";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Uppmätt av din $bron kl. $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Så länge du har nettodebitering sparar tidpunkten inga pengar."
        : "Så länge du har nettodebitering sparar du bara avgiften för såld el när du använder elen själv: ${approx(kosten)} per kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu Från $vanaf är det ${approx(later)} per kWh mer värt att använda elen själv än att mata in den.";
  }
  @override
  String opDag(int weekday) => const ['på måndag', 'på tisdag', 'på onsdag', 'på torsdag', 'på fredag', 'på lördag', 'på söndag'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Din telefon blockerar notiser från SunMoment.";
  @override
  String get betalingNogVerwerkt => "Din betalning behandlas fortfarande. Det kan ta en stund.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Du behöver inte betala igen. Tryck senare på ”$opnieuwKijken”.";
  @override
  String get opnieuwKijken => "Kontrollera igen";
  @override
  String get winkelBezig => "Arbetar, ett ögonblick …";
  @override
  String get terugbetaaldTekst => "Fullversionen är avstängd: butiken visar inte längre ditt köp. Det händer efter en återbetalning, eller om butiken är inloggad med ett annat konto.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "I dag spelar tiden ingen roll längre.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Billigt i morgon: $venster.";
  @override
  String get geenWeerbericht => "Ingen väderprognos";
  @override
  String get geenWeerberichtTekst => "När det fungerar igen ser du ditt tillfälle.";
  @override
  String get meldTochThuistijd => "Avisera ändå, enligt klockan hemma";
  @override
  String meldingenTijdThuis(String plaats) => "Notiserna följer klockan i $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Från i morgon blir det knappt med batteriet. Tvätta hellre i dag." : "Från i morgon blir det knappt med batteriet.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Från i morgon: $woord till och med ${weekdagLang(weekday)}.";
  @override
  String get zonKomtNietOp => "Solen går inte upp här de här dagarna.";
  @override
  String get gebruikGoedkopeUren => "Använd de billiga timmarna.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Vänta till i morgon." : "Vänta till ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Måste det bli i dag? $venster." : "Måste det bli i morgon? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen dagar gratis, sedan betalar du en gång om du vill.";
  @override
  String get kiesEerstPlaats => "Välj din ort först.";
  @override
  String get kiesPlaatsUitLijst => "Tryck på din ort i listan.";
  @override
  String get zonVoorbijVandaag => "Solen är slut för i dag.";
  @override
  String get zonnigsteUrenVoorbij => "Dagens soligaste timmar är över.";
  @override
  String nogGratis(int days) => _plural(days, one: '$days dag gratis kvar', other: '$days dagar gratis kvar');
  @override
  String get weerKort => "Väder: den tyska vädertjänsten (DWD)";
  @override
  String get prijsRedenMinstDuur => "Den billigaste tiden som passar.";
  @override
  String get jaMeldHetMe => "Ja, säg till";
  @override
  String get eenPrijsAnders =>
      "Ett annat avtal? Ändra här.";
  @override
  String get alElders => "Har du redan SunMoment någon annanstans?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Minst dyrt";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Har du den här tariffen: $naam? Billigt: $uren.";
  @override
  String get landVraagDureUren =>
      "Kostar elen mer vid fasta tider hos dig?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Mindre sol i morgon.";
  @override
  String get rekenhulpTitel => "Vad är din egen el värd?";
  @override
  String get rekenhulpUitleg => "Fyll i vad en kWh från nätet kostar och vad du får för en kWh som du matar in. Då ser du vad en kWh från ditt eget tak är värd.";
  @override
  String get zelfGebruikGeenWinst => "Med din tariff sparar du inga pengar på att använda elen själv. Tidpunkten spelar ingen roll.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Här ger din solel mer när du matar ut den på nätet. Därför ligger dina apparater i de billigaste timmarna, inte i solen.";
  @override
  String get boilerOpPrijs =>
      "Varmvatten: låt det värmas under de billigaste timmarna, inte i solen. Din solel ger mer när du matar ut den på nätet.";
  @override
  String get zonGelijkPrijsTelt =>
      "Här ger din solel minst lika mycket när du matar ut den på nätet. Därför ligger dina apparater i de billigaste timmarna, inte i solen.";
  @override
  String get boilerOpPrijsGelijk =>
      "Varmvatten: låt det värmas under de billigaste timmarna, inte i solen. Din solel ger minst lika mycket när du matar ut den på nätet.";
  @override
  String get zonAllesVerkocht =>
      "All din solel säljs. Det du använder hemma kommer från nätet. Tidpunkten spelar ingen roll för din räkning.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Här ger el som du matar ut mer än vad el från nätet kostar. Starta hellre dina apparater när solen inte står på dina paneler, till exempel efter solnedgången${rond == null ? '' : ' (runt $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Hellre efter solnedgången';
  @override
  String autoMorgenZon(String kwh) =>
      "I morgon ger ditt tak bilen cirka $kwh\u00A0kWh. Ladda i natt bara det du behöver i morgon bitti.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "elcykel", 'laptop' => "laptop", 'phone' => "telefon eller powerbank", 'tools' => "verktygsbatterier", 'mower' => "robotgräsklippare", _ => id };
  @override
  String get kleineApparatenVraag => "Vad laddar du gärna med solel?";
  @override
  String get kleineApparatenUitleg => "I dag visar då när dina paneler ger tillräckligt. Effekten för varje laddare är en uppskattning.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Från $van till $tot ger dina paneler tillräckligt för: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Balkongsolpaket";
  @override
  String get salderenKlopt => "Det stämmer";
  @override
  String get salderenAnders => "Hos mig är det annorlunda";
  @override
  String get salderenToch => "Vill du ändå köra på din egen sol?";
  @override
  String get salderenDagzinAan => "Visa bästa tidpunkten";
  @override
  String get huisgenootVraag => "Bor du inte ensam? Koppla ihop dig med dem du bor med: då ser ni alla vad som redan är igång.";
  @override
  String get autoThuisVraag => "När står bilen hemma på dagen?";
  @override
  String get autoAlleenWeekend => "Bara på helgen";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Lite sol i dag. Vänta till $dag." : "Lite sol i morgon. Vänta till $dag.";
  @override
  String batterijNietGerekend(String waar) => "Beräknat utan hembatteri. Har du ett? Lägg in det under $waar.";
  @override
  String salderenZin(String plaats) =>
      "I $plaats har du oftast nettodebitering: det du matar in dras av från det du köper. Tidpunkten gör då liten skillnad för din räkning.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'När vill du få veta det?';
  @override
  String get wanneerOchtend => 'På morgonen';
  @override
  String get wanneerAvond => 'Kvällen före';
  @override
  String get wanneerMoment => 'När det är dags';
  @override
  String get wanneerAllebei => 'På morgonen och kvällen före';
  @override
  String get wanneerMomentUitleg => 'Notisen kommer när apparaten ska sättas på.';
  @override
  String get kanaalDag => 'Dagens notis';
  @override
  String get kanaalDagUitleg => 'Den bästa tiden för dina apparater';
  @override
  String get stilVraag => 'Appen har varit tyst ett tag eftersom du inte har öppnat den. Har du varit bortrest?';
  @override
  String get stilTerug => 'Ja, jag är tillbaka';
  @override
  String get stilGeen => 'Helst inga notiser';
  @override
  String get ietsAnders => 'Något annat?';
  @override
  String get balkonsetTelt => 'Ett balkongsolpaket räknas också.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Lite sol i dag. Billigt: $venster.' : 'Lite sol i morgon. Billigt: $venster.';
  @override
  String get proefVoorbijGrijs => 'Din provperiod är slut. I dag missar du inget: det är lite sol.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Sol $window.';
  @override
  String redenWisselend(String window) => 'Delvis sol: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Ställer du in den senare? Välj inställningen som gör att den startar runt $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Låt den starta runt $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Vet du inte vilken timer maskinen har? Då säger appen när den ska starta.';
  @override
  String regelTimerAanname(String uren) =>
      'Appen utgår från en timer som räcker högst $uren framåt.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Mer';
  @override
  String get grpPlaatsPanelen => 'Ort och solpaneler';
  @override
  String get grpMeldingenThuis => 'Notiser och hemma';
  @override
  String get tipsTitel => 'Tips';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Här får du mer betalt för din solel än vad el från nätet kostar. Då ger det inga pengar att använda den själv. Därför visar appen inget belopp.';
  @override
  String get maandBlokken =>
      'Här beror ditt pris på hur mycket el du använder per månad, inte på klockslaget.';
  @override
  String get gratisTot24Kwh =>
      'Under de här timmarna är högst 24\u00A0kWh per dag gratis. Över det betalar du det lägsta priset från de andra timmarna. Titta i ditt avtal.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Du har fortfarande nettodebitering till $jaar. Fram till dess spelar tidpunkten liten roll för din räkning. Därefter: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Du har fortfarande nettodebitering till $jaar. Fyll i vid ersättningen vad ditt elbolag betalar per kWh för el du matar in. Det räknas från $jaar. Vet du inte? Lämna fältet tomt.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} använt";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Varav $kwh extra tack vare tidpunkten";
  @override
  String waaromGebruikt(String kwh) =>
      "Den här körningen använder $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Sätter du på den nu går den helt på sol."
      : pct >= 50
          ? "Sätter du på den nu går den mest på sol."
          : "Sätter du på den nu går den delvis på sol.";
  @override
  String get faqTitel =>
      "Vanliga frågor";
  @override
  String get faqNietErbij =>
      "Finns inte din fråga med? Skicka ett meddelande till oss.";
  @override
  String get faqAlleenEngels =>
      "Svaren finns än så länge på engelska.";
  @override
  String get aannameThuis =>
      "Appen utgår från att någon är hemma på dagen.";
  @override
  String kloptNietPad(String a, String b) =>
      "Stämmer det inte? Ändra det under $a → $b.";
  @override
  String get perWeekAanname =>
      "Det här är vanliga antal; du har inte fyllt i dem själv. Stämmer det inte? Tryck på ”$voorstelAanpassen”.";
  @override
  String get perWeekUitleg =>
      "Med de här antalen väljer appen veckans soligaste dagar för varje apparat. Dagens plan ändras inte. Ett streck (–) betyder: inget antal än, alltså inget veckoförslag för den apparaten.";
  @override
  String get tijdAanpassen =>
      "Ändra tid";
  @override
  String get anderMoment =>
      "Startad vid en annan tid";
  @override
  String get anderMomentUitleg =>
      "Välj tiden. Appen räknar solen vid den tiden.";
  @override
  String dagMeesteZon(String venster) =>
      "Mest sol runt $venster.";
  @override
  String get dagPlanKomt =>
      "Planen med tider kommer dagen innan, under ”$morgen”.";
  @override
  String get zonKaartWaarom =>
      "Utan solceller ändrar solen inget på din räkning. Appen vet inte om det blir regn.";
  @override
  String get plaatsGeenPostcode =>
      "Det går inte att söka på postnummer. Skriv namnet på din ort eller en större ort i närheten.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: på ett platt tak, lutande på en ställning. $dakPlatLiggend: panelerna ligger helt platt.";
  @override
  String widgetStart(String tijd) =>
      "start $tijd";
  @override
  String get eenHuisgenoot =>
      "någon i hushållet";
  @override
  String get terugOpDieTelefoon =>
      "Det kan bara ångras på den telefonen.";
  @override
  String get zelfInvullen =>
      "Nej, jag fyller i själv";
  @override
  String get proefAppleVraagt =>
      "Apple ber dig sedan bekräfta ett gratis köp. Du betalar ingenting.";
  @override
  String proefStartIosLater(int dagen) =>
      "På iPhone och iPad startar du provperioden själv, med knappen ”${proefStartKnop(dagen)}” under $instellingen → $volledigTitel. Du debiteras aldrig automatiskt.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Skriv till oss via $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Se fullversionen";
  @override
  String get typJePlaats =>
      "Skriv din ort";
  @override
  String get geenGpsRegel =>
      "Appen frågar inte efter din plats. Skriv bara din ort.";
  @override
  String get huisgenootStart =>
      "Använder någon i hushållet redan SunMoment? Skanna eller klistra in koden";
  @override
  String get huisgenootStartGeen =>
      "Du är kopplad. Inställningarna från ditt hushåll har inte kommit än. Svara på frågorna här.";
  @override
  String get huisgenootStartOffline =>
      "Inget internet. Försök igen senare, eller svara på frågorna själv.";
  @override
  String herinnerMeOm(String tijd) =>
      "Påminn mig kl. $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "Du får en notis kl. $tijd.";
  @override
  String get gewoneDagLabel =>
      "Ingen väderprognos: det här är en vanlig dag vid den här tiden på året.";
  @override
  String get verwachtingTeOud =>
      "Din senaste väderprognos är mer än tre dagar gammal och används inte längre.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Timer på $uren · klar runt kl. $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Timer på $uren · startar runt kl. $tijd";
  @override
  String get andersMenu =>
      "Annan tid";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Ingen notis i dag: det stämmer. Du hör av appen igen nästa dag med tillräckligt med sol."
          : "Ingen notis i dag: det stämmer. Du hör av appen igen första dagen med tillräckligt med sol. Väntas: $dag.";
  @override
  String get exportWeetJe =>
      "Vet du hur mycket el du matade in på nätet förra året? Då räknar appen mer exakt.";
  @override
  String get invullen =>
      "Fyll i";
  @override
  String get welkomKlein =>
      "Inget konto · några korta frågor";
  @override
  String get instellingenBewaard =>
      "Dina inställningar är sparade.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Runt den här tiden skiner mycket sol på dina paneler. Då går den här körningen ${bijnaAlles ? 'nästan helt' : 'till stor del'} på din egen el.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Jag saknar (sätt ett x i hakparentesen):\n[ ] timpriser i mitt land\n[ ] att ladda hembatteriet från nätet\n[ ] något annat:\n";
  @override
  String get huisNogEenTelefoon =>
      "Koppla ihop en telefon till";
  @override
  String get huisWatGedeeld =>
      "Vad delas?";
  @override
  String get huisTelefoonNaam =>
      "Vad heter den här telefonen?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Bara ditt hushåll ser det här namnet. Till exempel: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Ihopkopplad med: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Kvar att göra på den här telefonen";
  @override
  String get nieuweTelefoonUitleg =>
      "Några saker följer inte med i filen. Ordna dem här.";
  @override
  String get nieuweTelefoonHuis =>
      "Var ditt hushåll ihopkopplat? Koppla först bort din gamla telefon, om det fortfarande går. Koppla sedan ihop den här telefonen igen.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Koppla ihop den här telefonen";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "Från ${datumKort(eind)} får du mindre för elen du matar in. Då hjälper den här appen dig mest.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'I dag' : 'I morgon'} $venster är elen mycket dyrare än vanligt.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'I dag' : 'I morgon'} spelar tidpunkten liten roll.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Mellan $van och $tot kostar det dig pengar att mata in el. Använd då så mycket som möjligt själv.";
  @override
  String get uurWilIk =>
      "Berätta att du vill ha det här";
  @override
  String get contractCheckAuto =>
      "Bilen räknas inte med. Den gör troligen störst skillnad hos dig.";
  @override
  String get contractCheckGroot =>
      "Hembatteriet och värmepumpen räknas inte med. Resultatet gäller bara tvättmaskinen, diskmaskinen och torktumlaren.";
  @override
  String get tariefStaatOp =>
      "Står på din årsräkning.";
  @override
  String tariefResultaat(String gap) =>
      "Att använda elen själv är nu värt ${approx(gap)} per kWh mer än att mata in den.";
  @override
  String get exportPerUur =>
      "Jag får ett nytt pris varje timme för elen jag matar in";
  @override
  String get exportPerUurUitleg =>
      "Appen räknar då timme för timme med spotpriset. Avgifter eller påslag från ditt elbolag känner appen inte till: beloppet är en uppskattning. Får du ett fast pris för elen du matar in? Låt det här vara avstängt då.";
  @override
  String get uurTerugGeenBedrag =>
      "Du får ett nytt pris varje timme för elen du matar in. Appen kan bara räkna ut beloppet för i dag, med dagens priser och ditt eget pris per kWh. Därför ser du kWh här och inget belopp.";
  @override
  String somUurTerug(String gap) =>
      "Du får ett nytt pris varje timme för elen du matar in. Appen jämför med en vanlig tid på dagen: ditt eget pris i snitt över dagen minus spotpriset under de soliga timmarna, viktat efter hur mycket sol det är då. I dag blir det $gap per kWh. Ditt elbolags avgifter för inmatning känner appen inte till.";
  @override
  String get tariefKostenHoe =>
      "Hur betalar du för att mata in el?";
  @override
  String get tariefKostenPerKwh =>
      "Per kWh";
  @override
  String get tariefKostenVast =>
      "Fast belopp per månad eller nivå";
  @override
  String get tariefKostenVastUitleg =>
      "Ett fast belopp räknar appen inte med per körning: en tvätt på solen ändrar det inte. Matar du in mindre kan du däremot hamna på en lägre nivå.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Resten (${approxKwh(kwh)}) kommer från nätet." : "Resten (${approxKwh(kwh)}): från $from till $to.";
  @override
  String get autoOp1FaseMeer =>
      "På 1 fas kommer mer från ditt tak.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Bil: det blir lite sol över ${today ? 'i dag' : 'i morgon'}. Måste du ladda ändå? Det är mest sol från kl. $from till $to.";
  @override
  String get ampMinUitleg =>
      "Går det inte att sänka laddströmmen? Välj då samma som ovan.";
  @override
  String get autoDeelsNet =>
      "En del kommer från nätet.";
  @override
  String get autoZelf =>
      "Ja, min laddbox sköter det själv";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Varmvatten: ställ värmepumpens varmvattenprogram på $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Valt av appen: på en dag med väderprognos styr temperaturen. Från 18\u00A0°C räknar appen inte med någon förbrukning, vid frost med full effekt och däremellan med en del.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Står bilen hemma ändå? Då från $from till $to med $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Ditt batteri: i kväll ${approxKwh(kwh)}${ochtend ? ', räcker till morgonen' : tot == null ? '' : ', räcker till ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Ditt batteri är fullt runt $tijd. Sedan går din sol ut på nätet: det är den bästa stunden för dina apparater.";
  @override
  String get accuVangtAlles =>
      "Ditt batteri blir inte fullt och tar emot all överskottsel. Då spelar tidpunkten liten roll.";
  @override
  String accuNietVol(String kwh) =>
      "Ditt batteri blir inte fullt: din sol laddar in ${approxKwh(kwh)}. Det du kör på dagen kommer direkt från ditt tak.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Bilen och varmvattenberedaren tar först ${approxKwh(kwh)} sol. Den går inte in i ditt batteri."
          : car
              ? "Bilen tar först ${approxKwh(kwh)} sol. Den går inte in i ditt batteri."
              : "Varmvattenberedaren tar först ${approxKwh(kwh)} sol. Den går inte in i ditt batteri.";
  @override
  String get omvormerGrens =>
      "Din växelriktare ger högst";
  @override
  String get omvormerGrensUitleg =>
      "Tomt = ingen gräns. Effekten står på växelriktaren eller i dess app.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Det är mycket mer än dina paneler tillsammans ($panels). Stämmer siffran? Ett skrivfel räknas in i varje prognos.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Det är mycket mindre än dina paneler tillsammans ($panels). Stämmer siffran? Appen räknar då aldrig med mer en solig dag.";
  @override
  String get basisVerbruik =>
      "Ditt hus använder alltid ungefär";
  @override
  String leegIsAanname(String v) =>
      "Tomt = $v (valt av appen).";
  @override
  String get avondVerbruik =>
      "Ditt hus använder på kvällen ungefär";
  @override
  String get boilerVermogen =>
      "Din beredares effekt";
  @override
  String get ogWegVerbruik =>
      "När jag är borta, per dag";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Mellan $van och $tot ger ditt paket ${approx(watt)} mer än ditt hus använder. Bra stund för: laddning eller en apparat upp till $watt.";
  @override
  String get balkonAllesZelf =>
      "Det ditt paket ger i dag använder ditt hus redan själv (kylskåp, router). Du behöver inte planera något.";
  @override
  String get aannamesTitel =>
      "Vad räknar appen med?";
  @override
  String get aannameEigen =>
      "Valt av appen";
  @override
  String get aannameZelf =>
      "Ifyllt";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Ditt hus utan apparater: $thuis när någon är hemma, $weg när ingen är hemma och på natten.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Växelriktare: ingen gräns ifylld. Appen räknar med dina panelers effekt." : "Växelriktare: högst $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Av strömmen från dina paneler går ${percent(pct)} förlorad i kablar, växelriktare och smuts på panelerna. Det är standardvärdet från PVGIS (Europeiska kommissionen).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Beredare: $kw kW, $duur per dag.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Balkongsolpaket: ingen effekt ifylld. Appen räknar med $watt. Det är gränsen för balkongsolpaket, inte effekten på ditt eget paket."
          : "Balkongsolpaket: högst $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Här får ditt paket leverera högst $watts watt totalt.";
  @override
  String get stekkerRegelsVerschilt =>
      "Hur många watt som är tillåtet och om du själv får koppla in det skiljer sig mellan länder.";
  @override
  String get stekkerRegelsKnop =>
      "Se reglerna där du bor";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Balkongsolpaket: ingen effekt ifylld. Appen räknar med $watt${usual ? ', den vanliga storleken' : ''}. Hur många watt som är tillåtet skiljer sig mellan länder.";
  @override
  String get aannameBron =>
      "Siffra med källa";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Hemma på dagen: ${overdag == null ? 'olika från dag till dag' : overdag ? 'ja' : 'nej'}.${terug == null ? '' : " Hemma igen runt $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Appen räknar en disk i diskmaskinen som ungefär $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "Appen räknar en torkning i torktumlaren som ungefär $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Länken gick inte att öppna. Adressen finns nu i ditt urklipp.";
  @override
  String get controleTitel =>
      "Så kontrollerar du det själv";
  @override
  String get controleOpbrengst =>
      "Dagens produktion: jämför med växelriktarens app.";
  @override
  String get controleNet =>
      "Mindre skickat till nätet: titta på din mätare.";
  @override
  String get controleBesparing =>
      "Besparing: det är en uppskattning. Den går inte att mäta.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Det du ändrar här sparas direkt.';
  @override
  String get planVerandertVraag =>
      'Din plan ändras. Fortsätta?';
  @override
  String get doorgaanKnop =>
      'Fortsätt';
  @override
  String gewijzigd(String wat) =>
      'Ändrat: $wat';
  @override
  String get ongedaanGemaakt =>
      'Ångrat.';
  @override
  String get paneelMinder =>
      'En panel färre';
  @override
  String get paneelMeer =>
      'En panel till';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: en gång mindre per vecka';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: en gång mer per vecka';
  @override
  String get anderDakVraag =>
      'Ett annat tak också?';
  @override
  String get anderDakJa =>
      'Ja, annat tak';
  @override
  String get zelfdePanelen =>
      'Nej, samma paneler';
  @override
  String get vorigeInstellingenTerug =>
      'Sätt tillbaka förra inställningarna';
  @override
  String get vorigeInstellingenUitleg =>
      'Du får tillbaka inställningarna från innan du tog över. Det går i 24 timmar.';
  @override
  String get terugzetten =>
      'Sätt tillbaka';
  @override
  String get allesWissen =>
      'Radera allt och börja om';
  @override
  String get nietAllesGewist =>
      'Allt gick inte att radera. Försök igen.';
  @override
  String get allesWissenUitleg =>
      'Dina inställningar och din besparing på den här telefonen försvinner. Ditt köp finns kvar.';
  @override
  String get wissenKnop =>
      'Radera';
  @override
  String get nlVoorlichting =>
      'nederländsk konsumentinformation';
  @override
  String get woordenlijstTitel =>
      'Ordlista';
  @override
  String get paarDagenWeg =>
      'Jag är borta några dagar…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Nettodebitering',
            'El du matar in kvittas mot el du tar från nätet.'),
        ('Avgift för såld el',
            'Det ditt elbolag tar för el du matar in på nätet.'),
        ('Wp och kWp',
            'Watt-peak: det en solpanel ger i ett standardtest i stark sol (1\u00A0000\u00A0W/m², 25\u00A0°C). Utomhus är det oftast lite mindre, en kall och klar dag ibland mer. 1\u00A0kWp är 1\u00A0000\u00A0Wp.'),
        ('Växelriktare',
            'Lådan som gör elen från dina paneler användbar i huset.'),
        ('Effekttariff',
            'Du betalar också för din högsta effekt vid ett tillfälle, inte bara för hur mycket el du använder totalt.'),
        ('Dynamiskt elavtal',
            'Priset på din el ändras varje timme eller kvart, med priset på elmarknaden.'),
        ('Ersättning för såld el',
            'Det du får för varje kWh som du matar in på nätet.'),
        ('Körning',
            'En gång som en apparat går, till exempel en tvätt.'),
        ('Din egen sol',
            'El från dina egna solpaneler som du använder själv direkt.'),
        ('Spotpris',
            'Priset på el på elmarknaden, utan skatt och utan ditt elbolags påslag.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Solen är tillbaka';
  @override
  String get meldingenUit => 'Notiser är avstängda';
  @override
  String get hulpTandwiel =>
      'Med ”Inställningar” menar vi här telefonens inställningar (kugghjulet), inte inställningarna i SunMoment.';
  @override
  String get hulpLaatZien =>
      'Fungerar det inte? Visa den här skärmen för någon som hjälper dig.';
  @override
  String get hulpAndereTelefoons => 'Andra telefoner';
  @override
  String get testNietGezien => 'Såg du den inte?';
  @override
  String get watTeldeMee => 'Det som räknades';
  @override
  String get weggehaald => 'Borttagen';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} från ditt ${balkon ? 'balkongsolpaket' : 'tak'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} extra från ditt ${balkon ? 'balkongsolpaket' : 'eget tak'} tack vare tidpunkten";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Den här körningen får ${approxKwh(kwh)} från ditt ${balkon ? 'balkongsolpaket' : 'tak'}: ${approxPercent(pct)} av det den använder.";
  @override
  String waaromTijdstip(String kwh) =>
      "Skillnaden, ${approxKwh(kwh)}, är extra tack vare tidpunkten. Det räknas som besparing.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "De här körningarna använder ${approxKwh(kwh)} av de ${withKwh(over)} som blir över.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Väntat ${isToday ? 'i dag' : 'i morgon'}: ${approxKwh(kwh)} från ditt balkongsolpaket";
  @override
  String get batterijNietOplost =>
      "Det här kan ditt batteri inte lösa: när det är fullt går resten ut på nätet. En grå dag blir det inte fullt; då räknas direkt sol. Och en tung körning på kvällen tömmer det före natten.";
  @override
  String get batterijNetLaden =>
      "Appen räknar ännu inte med laddning från nätet.";
  @override
  String get batterijNetLadenStand =>
      "Laddas det från nätet på natten? Fyll då i på morgonen hur fullt det är, under ”$accuStandVraag”.";
  @override
  String get accuBruikbaarHulp =>
      "I batteriets app heter det ofta reserv. Reserv på ${percent(10)}? Välj ${percent(90)}. Är storleken redan den användbara delen? Välj ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Mer om ditt batteri";
  @override
  String get onlineThuisnetwerk =>
      "Appen läser av dina kopplade enheter i ditt eget hemnätverk medan appen är öppen. Det går inte via internet. Därför står det inte i den här listan.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "batteri" : "batteri ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "tomt";
  @override
  String ogTegelLaagst(int pct) =>
      "lägst ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "runt $tijd";
  @override
  String ogRendement(int pct) =>
      "Av det som går in i ditt batteri kommer ungefär ${percent(pct)} tillbaka. Siffran kommer från en tillverkare av litiumbatterier (Tesla Powerwall 3, datablad 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Av det som går in i ditt blybatteri kommer ungefär ${percent(pct)} tillbaka. Siffran kommer från en studie för USA:s energidepartement (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Valt av appen: utan sol använder huset $avondKw\u00A0kW på kvällen och $nachtKw\u00A0kW på natten.${warmtepompKw == null ? '' : " Din värmepump räknas också med efter solen: ungefär $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Med ditt hembatteri räknas detta som besparing: det huset tar mindre från nätet än om körningen hade gått vid en vanlig tidpunkt (start mellan $van och $tot). Appen räknar ut det per halvtimme, med ditt batteri.";
  @override
  String get geldBatterijOnbekend =>
      "Du har ett hembatteri, men appen vet inte hur stort det är. Därför står inget belopp här. Fyll i storleken under $instellingen → $grpPlaatsPanelen → $grpDak; då räknar appen med ditt batteri.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Behövs inte";
  @override
  String timerZetVanaf(String tijd) =>
      "Ställ timern från kl. $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Du behöver inte göra något nu. Kl. $tijd får du en notis.";
  @override
  String get landGewijzigdPrijzen =>
      "Land ändrat. Dina priser har raderats.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Den här översättningen är inte granskad än. Har du sett ett fel? Hör gärna av dig.';
  @override
  String get nogNietNagekeken => 'inte granskad än';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Med allt inräknat betalar du då i genomsnitt $prijs per kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Med allt inräknat får du då betalt: i genomsnitt $prijs per kWh.";
  @override
  String get autoNaApparaten =>
      "Börja ladda när dina andra apparater är klara, inte samtidigt.";
  @override
  String get uurprijsGeenBedrag =>
      "Med timpriser är en kWh värd olika mycket varje timme. Appen känner inte till de priserna för din plats än. Därför ser du kWh och inget belopp.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Ditt pris under körningen, med allt inräknat: i genomsnitt $prijs per kWh. Vid en vanlig tid ($van–$tot) den dagen: i genomsnitt $gewoon.";
  @override
  String get tipEigenDroger =>
      "Räknat med din torktumlare (se $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Med solceller planerar appen efter din egen sol: under soliga timmar är din egen el billigast. På grå dagar tittar du i ditt elbolags app.";
  @override
  String get uurGeenLeverancier =>
      "Titta efter de billiga timmarna i ditt elbolags app.";
  @override
  String get uurKiesZelf =>
      "Välj dina billiga timmar själv";
  @override
  String get salderenGestoptTitel =>
      "Nettodebiteringen har upphört";
  @override
  String get salderenGestoptTekst =>
      "Solel som du använder själv är nu värd mer än el som du säljer. Fyll i din nya ersättning och avgift per såld kWh, så stämmer beloppet.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Dagar i din provperiod då appen hade en plan åt dig: $dagen. Du har ännu inte tryckt på någon körning. Därför har ingen besparing räknats.";
  @override
  String get nooitVanzelf =>
      "Du behöver inte göra något. Du debiteras aldrig automatiskt.";
  @override
  String get koopGratisDal =>
      "Fortfarande gratis: dagens billiga timmar.";
  @override
  String koopVia(String winkel) =>
      "Du betalar en gång, via $winkel. Inga återkommande betalningar.";
  @override
  String get proefWinkelWeg =>
      "App Store svarar inte just nu. Därför kan provperioden inte starta ännu. Kontrollera att du har internet och är inloggad i App Store.";
  @override
  String get herstelNogNiets =>
      "Inget köp hittades ännu. Försök igen om en minut. Kontrollera också att du är inloggad med kontot du köpte med.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Vilka apparater, och vilken timer?";
  @override
  String get toonMijnPlan =>
      "Visa min plan";
  @override
  String get timerKlaarOverUitleg =>
      "Du väljer hur många timmar från nu programmet ska vara klart.";
  @override
  String get timerStartOverUitleg =>
      "Du väljer hur många timmar från nu programmet ska starta (fördröjd start).";
  @override
  String get timerEindtijdUitleg =>
      "Du väljer ett klockslag då programmet är klart.";
  @override
  String get timerGeenUitleg =>
      "Du startar maskinen själv. Appen säger när.";
  @override
  String get timerHulpKnop =>
      "Hur ser jag det på min maskin?";
  @override
  String get timerHulpTitel =>
      "Hur ställer jag in timern?";
  @override
  List<String> get timerHulpStappen => [
        "Fyll maskinen och välj programmet.",
        "Tryck på knappen med den lilla klockan tills siffran stämmer med det appen säger.",
        "Tryck på start. Maskinen väntar och börjar av sig själv. Tryck sedan på ”$timerGezet” i appen.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Så känner du igen det: du kan inte välja kortare tid än programmet tar. Väljer du 3 timmar är det klart om 3 timmar.";
  @override
  String get timerHerkenStartOver =>
      "Så känner du igen det: kan du välja kortare tid än programmet tar, till exempel 1 timme? Då har du den här timern. Väljer du 3 timmar börjar det om 3 timmar.";
  @override
  String get timerHulpMerk =>
      "Varje märke har sitt eget namn: fördröjd start, sluttid, klar om. Osäker? Titta i maskinens bruksanvisning.";
  @override
  String get zoLaten =>
      "Låt vara";
  @override
  String get geenMeldingen =>
      "Nej, inga notiser";
  @override
  String get meldingenLaterAan =>
      "Går alltid att slå på under $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Vill du ha en notis om det här på morgonen?";
  @override
  String get plaatsTypHint =>
      "Skriv de första bokstäverna";
  @override
  String get plaatsNietGevonden =>
      "Finns inte din by i listan? Välj närmaste större ort. Det är tillräckligt noga.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: du behöver inte göra något i kväll. Ställ timern i morgon bitti.';
  @override
  String get testMeldingKnop => 'Skicka en testnotis';
  @override
  String testMeldingTitel(String titel) => 'Exempel: $titel';
  @override
  String get testMeldingUitleg =>
      'Det här är ett test: så här ser din morgonnotis ut.';
  @override
  String get testMeldingGestuurd =>
      'Testnotis skickad. Ser du den inte? Titta under ”$hulpMelding”.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Testnotisen kunde inte skickas.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Hemma och borta";
  @override
  String get stilleUrenTitel =>
      "Planera inte medan du sover";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Från $from till $to.";
  @override
  String get thuisKortIemand =>
      "Någon hemma på dagen";
  @override
  String get thuisKortWeg =>
      "Ingen hemma på dagen";
  @override
  String thuisKortVanaf(String tijd) =>
      "Hemma från $tijd";
  @override
  String get thuisKortPerDag =>
      "Olika per veckodag";
  @override
  String get stilleUrenAanKort =>
      "inte medan du sover";
  @override
  String wegKort(String datum) =>
      "borta t.o.m. $datum";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · såld $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · såld $back · avgift $cost";
  @override
  String warmtepompKort(String kw) =>
      "Värmepump: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "I Danmark lägger appen själv till ditt nätbolags nättariff för varje timme. Skriv inte in den här.";
  @override
  String get allInNettariefKies =>
      "I Danmark lägger appen till ditt nätbolags nättariff för varje timme. Välj först ditt nätbolag under $instellingen → $stroomEnPrijs. Till dess ser du inga belopp.";
  @override
  String get meldingOplossen =>
      "Åtgärda";
  @override
  String get batterijVooraf =>
      "Din telefon begränsar appens batterianvändning. En notis kan då komma för sent eller inte alls. Ställ in appens batterianvändning på ”Obegränsad”.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Du kan också starta provperioden senare, när solen är tillbaka.${zon ? ' Till dess är dagens soligaste stund fortfarande gratis.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "Under din provperiod på $dagen dagar har ännu ingen körning och inget tips räknats: det var lite sol.";
  @override
  String proefNietsGeteld(int dagen) =>
      "Under din provperiod på $dagen dagar har ännu ingen körning och inget tips räknats.";
  @override
  String get thuisWisselt =>
      "Varierar från dag till dag";
  @override
  String get thuisWisseltDagen =>
      "Tryck på de dagar då någon är hemma på dagen.";
  @override
  String get thuisWisseltMeer =>
      "En egen tid för varje dag väljer du under $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Helst inte på natten?";
  @override
  String get nieuwTijden =>
      "Appen väljer nu dina starttider mer exakt. De kan därför skilja sig från vad du är van vid.";
  @override
  String get nieuwOverdagWeg =>
      "Ingen hemma på dagen? Appen säger nu vad du helst gör innan du går och när du kommer hem.";
  @override
  String get nieuwAutoZon =>
      "Din bil får nu oftare en laddtid på din egen sol.";
  @override
  String get nieuwLangApparaat =>
      "En poolpump eller en annan apparat som går i timmar får nu de soligaste timmarna.";
  @override
  String get nieuwTimerStap =>
      "Går din timer i steg om 2 eller 3 timmar? Det kan du nu ange vid dina apparater. Då passar rådet din timer.";
  @override
  String get nieuwKoppelenZon =>
      "Nytt: koppla din mätare, växelriktare eller ditt hembatteri, oftast i ditt eget wifi. Då visar appen vad dina paneler verkligen ger just nu och vad som blir över.";
  @override
  String get nieuwKoppelenAccu =>
      "Nytt: koppla din växelriktare eller ditt batteri, oftast i ditt eget wifi. Då visar appen hur fullt batteriet verkligen är just nu och vad panelerna ger.";
  @override
  String get nieuwKoppelenMeter =>
      "Nytt: koppla din smarta mätare i ditt eget wifi. Då visar appen vad ditt hem tar från nätet just nu. Bara läsning, bara hemma.";
  @override
  String get nieuwGrafieken =>
      "Nytt under ”$meerKnop”: $grafiekTitel. Där ser du vad dina kopplade enheter har mätt, även per dag.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Nytt under ”$meerKnop”: $grafiekTitel. Där ser du dagens elpriser, och morgondagens så snart de är kända.";
  @override
  String get nieuwHuisgenoten =>
      "Hushållet kopplas nu ihop med en inbjudan som gäller i 10 minuter. En telefon som redan är kopplad godkänner den nya. Sedan delar ni också de kopplade enheterna och det de mäter.";
  @override
  String get nieuwSleutels =>
      "Nytt: enhetsnycklarna kan följa med i säkerhetskopian, krypterade med en lösenfras som bara du känner till. Då behöver du inte koppla dina enheter igen på en ny telefon.";
  @override
  String get nieuwJapan =>
      "Nytt i Japan: appen känner nu till elpriserna från JEPX för ditt område. Ändras ditt pris varje timme? Välj då ”$contractUur”.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Hur stort är ditt hembatteri?";
  @override
  String get accuWeetNiet =>
      "Vet inte";
  @override
  String get accuZonderGrootte =>
      "Utan storleken uppskattar appen inte kvällen. Storleken står i batteriets app eller manual.";
  @override
  String get accuHint =>
      "Fyll i storleken, så uppskattar appen kvällen.";
  @override
  String get accuBruikbaar =>
      "Användbar del";
  @override
  String get accuRendement => "Verkningsgrad in och ut (från databladet)";
  @override
  String get accuVermogen =>
      "Laddning och urladdning, upp till";
  @override
  String accuStandaard(String v) =>
      "Vet du inte? Låt det vara: appen räknar då med $v.";
  @override
  String get accuStandVraag =>
      "Hur fullt är det nu?";
  @override
  String accuStand(int pct, String tijd) =>
      "Nivå: ${percent(pct)} (kl. $tijd). Appen räknar därifrån.";
  @override
  String get accuUitlegTitel =>
      "Så uppskattar appen ditt batteri";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Appen räknar per halvtimme.\n\nDitt batteri laddas bara med sol som huset och de planerade apparaterna inte använder, och inte snabbare än du ställt in. Utan sol ger det ström till huset: på kvällen $avondKw\u00A0kW, på natten $nachtKw\u00A0kW (valt av appen). Av det som går in kommer ungefär ${percent(rt)} tillbaka. Siffran är från en tillverkare (Tesla Powerwall 3, datablad 2023); ditt batteri kan skilja sig. Vet appen inte hur fullt det är tar den gårdagens uppskattning, annars: tomt vid midnatt. Allt är en uppskattning.";
  @override
  String accuTot(String tijd) =>
      "Räcker till ungefär $tijd.";
  @override
  String get accuTotOchtend =>
      "Räcker till morgonen.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: i kväll från ditt batteri, från $tijd";
  @override
  String accuAuto(String kwh) =>
      "Uppskattning: ungefär $kwh\u00A0kWh från ditt batteri. Det bilen tar får huset inte på natten.";
  @override
  String accuWhyStartStand(String kwh) =>
      "Vid midnatt fanns ungefär $kwh\u00A0kWh i det: från nivån du angav.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "Vid midnatt fanns ungefär $kwh\u00A0kWh i det: gårdagens uppskattning.";
  @override
  String get accuWhyStartLeeg =>
      "Vi vet inte hur fullt det var: vi antar att det var tomt vid midnatt.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Ditt batteri: $kwh\u00A0kWh, ${percent(pct)} användbart, laddning och urladdning upp till $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "I dag laddar solen det med ungefär $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Efter solen använder huset ungefär $kwh\u00A0kWh av det (kylskåp, lampor).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: ungefär $kwh\u00A0kWh från ditt batteri.";
  @override
  String accuOverzicht(String kwh) =>
      "Från ditt batteri till dina apparater: ungefär $kwh\u00A0kWh egen sol (uppskattning).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Hålls utanför dagens plan och notiser.';
  @override
  String get alGedaanUitleg =>
      'Räknas inte som en besparing.';
  @override
  String get alGedaan =>
      'Redan gjort';
  @override
  String get alGedaanNietGeteld =>
      'Redan gjort. Räknas inte som en besparing.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: får inte plats i dag. Du vill inte ha något planerat mellan $van och $tot.'
          : '$naam: får inte plats i morgon. Du vill inte ha något planerat mellan $van och $tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: i dag är ingen hemma som kan sätta på den.'
          : '$naam: i morgon är ingen hemma som kan sätta på den.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: får i dag inte plats i de billiga timmarna på dagen. Sätt på när det passar dig."
          : "$naam: får i morgon inte plats i de billiga timmarna på dagen. Sätt på när det passar dig.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: i dag ingen tid utanför de dyra timmarna.'
          : '$naam: i morgon ingen tid utanför de dyra timmarna.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'På 3 faser blir det för lite sol över i dag: det kräver minst $kw.'
          : 'På 3 faser blir det för lite sol över i morgon: det kräver minst $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'På 1 fas går det från $van till $tot, om din laddbox eller bil klarar det.';
  @override
  String widgetKlaar(String tijd) =>
      'klar $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop kan det ge. Vad det ger hos dig ser du under $overzichtTitel efter några veckor.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Din provperiod har börjat';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Appen kan nu verkligen hjälpa dig. Därför löper din gratis provperiod på $dagen dagar från i dag. Ville du bara prova appen? Ändra tillbaka dina inställningar ($pad) inom ${_plural(proberen, one: '$proberen dag', other: '$proberen dagar')}, så räknas inte den här provperioden. Det går bara att göra en gång.';
  @override
  String avondNachtStil(String van, String tot) =>
      'Du har valt att inte planera något mellan $van och $tot. Därför kommer inte den här notisen: appen planerar då ingenting på natten.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      'Du har valt att inte planera något mellan $van och $tot. Den här notisen kommer bara för en billig natt utanför de timmarna.';
  @override
  String get stilleUrenAuto => 'Gäller inte bilen: den laddar tyst.';
  @override
  String get autoBoilerWarmtepompTitel => 'Bil, varmvatten och värmepump';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Din värmepump använder själv solen i dag (${approx('$kw\u00A0kW')}). Det blir för lite kvar till dina apparater.'
          : 'Din värmepump använder själv solen i morgon (${approx('$kw\u00A0kW')}). Det blir för lite kvar till dina apparater.')
      : 'Din värmepump använder ${approx('$kw\u00A0kW')} av solen på dagen. Tiderna tar hänsyn till det.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Inte uppdaterat: ett annat hus används nu.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Den här kopplingen hör till ”$naam”. Appen delar körningar och inställningar bara medan det huset används.";
  @override
  String get huisAlleenZon =>
      "Bara körningar på sol räknas. ”Redan gjort” ser resten av hushållet också, bara i dag. ”Inte i dag” är bara din. De ser också när du startade en apparat.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Ta över inställningar från telefon $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Ta över inställningar från telefon: $name";
  @override
  String get huisgenootVeranderd =>
      "Någon i hushållet ändrade något. Ta över det?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Inställt annorlunda på den här telefonen: $wat. Tar du över ersätts det också.';
  @override
  String get huisgenootBekijken =>
      "Visa";
  @override
  String get pauzeSamenTitel =>
      "Paus";
  @override
  String get pauzeSamenUitleg =>
      "Inga notiser en tid. Är du borta? Då inte heller någon plan eller widget. Den sista kvällen kommer ändå notisen om dagen efter.";
  @override
  String get pauzeOokPlan =>
      "Inte heller någon plan eller widget (jag är borta)";
  @override
  String get huisToevoegenNog =>
      "Lägg till ännu ett hus";
  @override
  String get jeGegevens =>
      "Ny telefon";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Räknereglerna är offentliga';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Hus";
  @override
  String get huisToevoegen =>
      "Lägg till ett hus till";
  @override
  String get huisToevoegenUitleg =>
      "Till exempel ett fritidshus. Varje hus har sin egen plats, egna paneler, apparater och logg.";
  @override
  String get huisToevoegenKnop =>
      "Lägg till";
  @override
  String get huisNaamDit =>
      "Namn på det här huset";
  @override
  String get huisNaamNieuw =>
      "Namn på det nya huset";
  @override
  String get huisNaamThuis =>
      "Hemma";
  @override
  String get huisNaamVakantie =>
      "Fritidshus";
  @override
  String get huisNieuwStart =>
      "Det nya huset börjar med samma inställningar, utan logg. Välj sedan husets plats och paneler i inställningarna ($grpPlaatsPanelen).";
  @override
  String huisWisselMislukt(String name) =>
      "Bytet gick inte. Du är kvar i $name. Försök igen senare.";
  @override
  String huisWisselVraag(String name) =>
      "Byta till $name? Appen startar om med det husets inställningar och logg.";
  @override
  String get huisWisselen =>
      "Byt";
  @override
  String get huisInGebruik =>
      "Används";
  @override
  String get huisHernoemen =>
      "Byt namn";
  @override
  String get huisVerwijderen =>
      "Ta bort hus";
  @override
  String huisVerwijderVraag(String name) =>
      "Ta bort $name? Det husets inställningar och logg raderas. Det går inte att ångra.";
  @override
  String huisOpties(String naam) =>
      "Alternativ för $naam";
  @override
  String get huisAppBreed =>
      "Språk, notiser och ditt köp gäller alla hus. Hushållet hör till ett hus. En fil till en ny telefon innehåller alla hus.";
  @override
  String batterijAvond(String kwh) =>
      "Uppskattning: efter solen ger batteriet ungefär $kwh\u00A0kWh för kvällen.";
  @override
  String get batterijWhyTitel =>
      "Så uppskattar vi ditt batteri";
  @override
  String get batterijWhyRendement =>
      "Av solen som går in kommer ungefär 89\u00A0% ut igen: en del förloras vid laddning, en del vid urladdning. Siffran kommer från en tillverkare (Tesla Powerwall 3, datablad 2023). Ditt batteri kan skilja sig.";
  @override
  String get batterijWhyOnzeker =>
      "Det här är en uppskattning: solen, din verkliga förbrukning och batteriets nivå kan bli annorlunda.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Poolpump";
  @override
  String get ogGeneratorKnop =>
      "Generator";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Jag kör generatorn i $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Hur länge?";
  @override
  String get ogGeneratorKw =>
      "Hur många kW går in i batteriet?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Räknas den dagen som +$kwh\u00A0kWh, när batteriet är som tommast. Det är dina egna siffror.";
  @override
  String ogGenerator(String kwh) =>
      "Generator: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "I %";
  @override
  String get ogInVolt =>
      "I volt";
  @override
  String get ogVoltUitleg =>
      "Mät spänningen när batteriet varken har laddats eller lämnat ström på 6 timmar. Till exempel tidigt på morgonen, innan solen når panelerna, med så mycket som möjligt avstängt. Under belastning ser batteriet tommare ut än det är. Tabellen är från Trojan, för öppna blybatterier vid 25\u00A0°C. För AGM eller gel är det en uppskattning.";
  @override
  String get inAgenda =>
      "Lägg till i kalendern";
  @override
  String agendaTitel(String apparaat) =>
      "Slå på: $apparaat";
  @override
  String get agendaMislukt =>
      "Ingen kalender hittades på den här telefonen.";
  @override
  String get csvKnop =>
      "Logg som kalkylblad (CSV)";
  @override
  String get fooiUitleg =>
      "Dricks hjälper till att betala servrarna för vädret, elpriserna och delningen med de du bor med, och kostnaderna för själva utvecklingen, som GitHub. Så förblir SunMoment utan reklam och utan konto, och gratis för den som inte kan betala. Dricks är frivilligt: du får inget extra för det.";
  @override
  String fooiKnop(String prijs) =>
      "Dricks $prijs";
  @override
  String get fooiDank =>
      "Tack för dricksen.";
  @override
  String get fooiMinder =>
      "En mindre";
  @override
  String get fooiMeer =>
      "En till";
  @override
  String get fooiAantal =>
      "Antal";
  @override
  String get fooiAantalInPlay =>
      "Mer än en? Välj antalet på betalningsskärmen i Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Ditt eget pris per kWh";
  @override
  String get allInUitleg =>
      "Med timpriser betalar du mer än spotpriset. Skriv vad som läggs till per kWh, som det står på din faktura eller i ditt avtal: skatt och ditt elbolags påslag, båda utan moms. Då ser du vad varje körning kostar. Utan de här siffrorna ser du bara billigt och dyrt. Töm fälten för att ta bort ditt pris.";
  @override
  String get allInBelasting =>
      "Skatt per kWh (utan moms)";
  @override
  String get allInOpslag =>
      "Elbolagets påslag per kWh (utan moms)";
  @override
  String get allInBtw =>
      "Moms";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Exempel: vid ett spotpris på $beurs per kWh betalar du $prijs per kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag med ditt pris";
  @override
  String get vergelijkFormule =>
      "Räkna ut medelvärdet med ditt eget pris";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Medelvärde av de $uren timmar som appen känner till, varje timme väger lika. Din årsräkning är mer exakt: där räknas när du verkligen använde el.";
  @override
  String get voorproefTitel =>
      "Inmatning per år";
  @override
  String get voorproefVeld =>
      "kWh inmatat förra året (från din årsräkning)";
  @override
  String voorproefTekst(String kwh) =>
      "Du matar in ${approxKwh(kwh)} per år.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Med $n× i veckan på egen solel matar du in ${approxKwh(kwh)} mindre på nätet per år. Det är en uppskattning.";
  @override
  String get voorproefStaffels =>
      "Vissa elbolag tar ut kostnader för inmatning i steg: över ett visst antal kWh betalar du ett högre belopp. Ditt eget elbolag kan berätta hur det är för dig.";
  @override
  String balkonTitel(int watt) =>
      "Vad ger $watt W på min balkong?";
  @override
  String get balkonUitleg =>
      "Bara ett test: dina inställningar ändras inte. Appen räknar med vanliga solpaneler på 430\u00A0Wp var. Välj nedan hur starkt ditt paket är.";
  @override
  String get balkonRechtop =>
      "Lodrätt (på balkongräcket)";
  @override
  String get balkonSchuin =>
      "Lutande (på marken eller ett platt tak)";
  @override
  String balkonJaar(String kwh) =>
      "Ett vanligt år ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "I dag, med vädret just nu: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Så mycket gör panelerna. Du sparar bara på det ditt hus använder i den stunden; resten går ofta till nätet utan ersättning.";
  @override
  String get balkonNietOpgeslagen =>
      "Det här är en uppskattning i kWh. Inget har sparats. Appen räknar med en balkong utan skugga. Faller det skugga på den, blir det mindre.";
  @override
  String get stroomkaartTitel =>
      "Pris per timme";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Pris per timme. Billigt: $goedkoop. Dyrt: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Med ditt pris: från ${approx(laag)} till ${approx(hoog)} per kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Hemma per veckodag";
  @override
  String get weekroosterUitleg =>
      "Till exempel hemma på måndagar och på jobbet på onsdagar. Torktumlaren och maskiner utan timer väntar då tills någon är hemma.";
  @override
  String get weekroosterThuis =>
      "Hemma";
  @override
  String get weekroosterWegWisselt =>
      "Borta, tiden varierar";
  @override
  String weekroosterWegTot(String tijd) =>
      "Borta, hemma från $tijd";
  @override
  String get weekroosterGelijk =>
      "Likadant varje dag";
  @override
  String get huisInstellingenOvernemen =>
      "Ta över inställningar från hushållet";
  @override
  String get huisInstellingenVraag =>
      "Ta över inställningarna från ditt hushåll?";
  @override
  String get huisInstellingenUitleg =>
      "Din plats, ditt tak, dina apparater, timrar, avtal och priser, nätbolag och bil blir som på den andra telefonen. Dina notiser, ditt språk, ”$grpThuisWeg”, ditt köp och kopplingen förblir dina.";
  @override
  String get huisInstellingenKnop =>
      "Ta över";
  @override
  String get huisInstellingenKlaar =>
      "Inställningar övertagna";
  @override
  String get huisInstellingenFout =>
      "Det gick inte. Försök igen senare.";
  @override
  String get huisInstellingenDelen =>
      "Ditt hushåll får också din plats, ditt tak, dina apparater, timrar, avtal, priser och bil, krypterat, så att de kan ta över dem. Det sker aldrig av sig självt. De ser också namnet på den här telefonen.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Dela mina inställningar med hushållet";
  @override
  String wegVanTot(String van, String tot) =>
      "Borta från $van till och med $tot";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Du är borta till och med $tot. Ingen plan och inga notiser tills dess.${offGrid ? " Appen följer bara batteriet." : ""}";
  @override
  String get wegTerug =>
      "Jag är tillbaka";
  @override
  String get wegWidget =>
      "Du är borta";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Du är borta i morgon";
  @override
  String get dakPlatLiggend =>
      'Platt liggande (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Platt tak med öst och väst? Gör det till två delar';
  @override
  String get warmtepompVraag =>
      'Värmepump för uppvärmning';
  @override
  String warmtepompKw(String kw) =>
      'På dagen på vintern ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'En uppskattning. På vintern använder en värmepump el även på dagen. Den elen går först till värmepumpen, så det blir mindre sol kvar till dina apparater. Mildare dagar räknar appen med mindre, varma dagar med inget. Hur mycket den använder på dagen kan du kanske se i värmepumpens app. Räkna inte med varmvatten här. Det frågar appen om vid varmvattenberedaren.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Billigt i natt: $venster';
  @override
  String get avondmeldingNacht =>
      'Kvällsnotis: billig natt';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Vad appen skickar";
  @override
  String get privacyKopWeer =>
      "Väder";
  @override
  String get privacyKopHuisgenoten =>
      "Hushåll";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Inget konto. Appen skickar ingenting till oss som vi kan läsa.",
        "Bara ett meddelande med feedback som du själv skickar når oss.",
        "Alla dina inställningar stannar på din telefon, om du inte kopplar ihop ditt hushåll. Med ett dynamiskt elavtal hämtar telefonen också prisfilen för ditt elområde hos Bunny.net.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Din telefon frågar själv efter väderprognosen (data från vädertjänster som den tyska DWD). Som vid varje förfrågan på internet ser väderkällan din IP-adress.",
        "Din prognos är gjord för din egen plats. Din telefon hämtar ett stort område från våra egna väderfiler hos Bunny.net och väljer själv din plats. Så får ingen veta var du bor. Som vid varje förfrågan på internet ser Bunny.net din IP-adress, men inte din plats eller dina inställningar.",
        "Bright Sky är bara en reserv: lyckas det inte med våra egna väderfiler frågar en Android-telefon Bright Sky om vädret. Bright Sky får då din plats, avrundad till ett område på cirka\u00A010\u00A0km. Inte på iPhone och iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Bara om du kopplar ihop ditt hushåll.",
        "Då går din lista över vilken apparat du startade när, och ditt hems inställningar (ort, tak, apparater, avtal), krypterade via vårt lilla skript hos Bunny.net. Dessutom följer det med vilken apparat du i dag har markerat som Redan gjort. Det räknas aldrig som en besparing.",
        "Vi kan inte läsa något av det. Någon i hushållet tar bara över dina inställningar med en knapp, aldrig automatiskt.",
      ];
  @override
  String get privacyAllesLezen =>
      "Läs allt";
  @override
  String get beloftesKop =>
      "Löften som du kan kontrollera";
  @override
  String get belofteAccount =>
      "Inget konto";
  @override
  String get belofteAccountCheck =>
      "Du skapar inget konto hos oss och loggar aldrig in hos oss.";
  @override
  String get belofteTracking =>
      "Ingen spårning";
  @override
  String belofteTrackingCheck(String online) =>
      "I ”$online” ser du appens senaste förfrågningar, och vart de gick.";
  @override
  String get belofteData =>
      "Dina data är dina";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: alla dina data i en fil.";
  @override
  String get belofteSom =>
      "Varje besparing har en uträkning";
  @override
  String get belofteSomCheck =>
      "Tryck på (i) vid en besparing.";
  @override
  String get belofteOnafhankelijk =>
      "Oberoende";
  @override
  String get belofteOnafhankelijkCheck =>
      "Inga avtal med energibolag. Ingen reklam, ingen prenumeration.";
  @override
  String get helpVerbeterenTitel =>
      "Hjälp till att förbättra SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Skicka några siffror som du först får se";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment har ingen spårningsprogramvara. Vill du hjälpa till? Skicka då de här siffrorna. Du ser dem nedan, precis som de hamnar i mejlet. Ingenting skickas automatiskt: du skickar mejlet själv, och du kan först ta bort det du inte vill dela.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'ca\u00A0';
  @override
  String percent(Object n) => '$n\u00A0%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Allt är gratis för dig";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Du har inga solpaneler och betalar samma pris hela dagen. Då finns det inget att låsa upp: allt i appen förblir gratis. Om du skaffar paneler, billiga timmar eller timpriser kan du själv starta den kostnadsfria provperioden på $dagen dagar här."
      : "Du har inga solpaneler och betalar samma pris hela dagen. Då finns det inget att låsa upp: allt i appen förblir gratis. Om du skaffar paneler, billiga timmar eller timpriser börjar den kostnadsfria provperioden på $dagen dagar då.";
  @override
  String get koopMens =>
      "Ditt köp betalar för väderprognoserna och håller appen fri från reklam och utan SunMoment-konto.";
  @override
  String get vergelijkEenUitleg =>
      "Du betalar samma pris hela dagen. Skulle ett avtal med billiga timmar spara pengar åt dig? Fyll i priserna från ett erbjudande som du själv har hittat.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Ditt pris nu: $prijs per kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Pris under de billiga timmarna, allt inräknat";
  @override
  String get vergelijkDuur =>
      "Pris under de dyra timmarna, allt inräknat";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Fyll först i ditt eget pris per kWh. Sedan kan appen jämföra.";
  @override
  String get vergelijkEenAltijd =>
      "Med dessa priser är ditt eget pris alltid billigast.";
  @override
  String get vergelijkUrenAltijd =>
      "Med dessa priser är ett avtal med billiga timmar alltid billigast. Även dess pris under de dyra timmarna är lägre än ditt eget pris.";
  @override
  String vergelijkDrempel(int procent) =>
      "Billiga timmar sparar pengar först om du använder mer än ${percent(procent)} av din el under de billiga timmarna.";
  @override
  String get vergelijkUurUitleg =>
      "Du har ett avtal med timpriser. Jämför vad du betalade i genomsnitt med ett fast pris.";
  @override
  String get vergelijkGemiddeld =>
      "Betalt i genomsnitt per kWh, allt inräknat (från din faktura)";
  @override
  String get vergelijkVast =>
      "Fast pris att jämföra med, allt inräknat";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Med timpriser betalade du ${approx(verschil)} mindre per kWh än med detta fasta pris.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Detta fasta pris är ${approx(verschil)} per kWh lägre än vad du betalade med timpriser.";
  @override
  String get vergelijkGelijk =>
      "Med dessa priser kostar det ungefär lika mycket.";
  @override
  String get vergelijkZonderPrijzen =>
      "Fyll i båda priserna ovan, så jämför appen.";
  @override
  String get vergelijkGrens =>
      "Bara priset per kWh räknas här. Fasta månadsavgifter och rabatter räknas inte med; jämför dem själv. Appen nämner inga elbolag.";
  @override
  String get prijzenVeranderdTitel =>
      "Har dina priser ändrats?";
  @override
  String get prijzenVeranderdTekst =>
      "Priser kan ändras, till exempel ett nytt år eller med ett nytt avtal. Titta på din senaste faktura. Med rätt priser stämmer beloppen i appen.";
  @override
  String get prijzenNakijken =>
      "Kontrollera priser";
  @override
  String get prijzenKloppen =>
      "Stämmer fortfarande";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Regler och belopp för ditt land senast kontrollerade ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'El och pris';
  @override
  String get zonnepanelenGeen =>
      'Solpaneler: inga';
  @override
  String get geenAuto =>
      'Ingen bil';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Bil: $phases fas, $amps\u00A0A', other: 'Bil: $phases faser, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 bilar';
  @override
  String get kwhPerBeurtVraag =>
      'Hur mycket el drar en körning?';
  @override
  String kwhStandaard(String v) =>
      'Vet du inte? Låt det stå på $v.';
  @override
  String get drogerSoortVraag =>
      'Vilken sorts torktumlare har du?';
  @override
  String get drogerCondens =>
      'Kondens- eller frånluftstumlare';
  @override
  String get drogerWarmtepomp =>
      'Värmepumpstumlare';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'En värmepumpstumlare drar mycket mindre el. Vi räknar med cirka $kwh per körning. Det är en uppskattning: vet du exakt, ändra det nedan.';
  @override
  String get stilleUrenUitleg =>
      'Appen planerar ingen körning under dessa timmar, inte ens när elen är billigast. Praktiskt med tanke på grannarna.';
  @override
  String get stilleUrenVan =>
      'Från';
  @override
  String get wakkerUrenTitel =>
      'När är du vaken?';
  @override
  String get stilleUren2Titel =>
      'Även en vilotid på dagen';
  @override
  String get stilleUrenTot =>
      'Till';
  @override
  String get resetTitel =>
      'En inställning återställdes';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Vid start kunde appen inte läsa en inställning. Den är som från början igen. Kontrollera gärna i Inställningar att allt stämmer.' : 'Vid start kunde appen inte läsa en inställning under ”$groep”. Den är som från början igen. Kontrollera gärna där i Inställningar att allt stämmer.';
  // r4-c
  @override
  String get crashKaartTitel => 'Något gick fel';
  @override
  String get crashKaartTekst =>
      'Vill du skicka en rapport? Du ser först vad den innehåller. Inget skickas av sig självt.';
  @override
  String get crashKaartKnop => 'Visa rapporten';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Inte i dag';
  @override
  String get vandaagNietAlle => 'Alla: inte i dag';
  @override
  String get alGedaanNietOpZon => 'Redan gjort (inte på sol)';
  @override
  String get alGedaanTeltNiet => 'Redan gjort, inte på sol. Räknas inte som en besparing.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: inte i dag eller redan gjort';
  @override
  String drogerMorgen(String tijd) => 'I morgon kl. $tijd får torktumlaren plats i solen.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'På vintern: på söndagskvällen veckans bästa tvättdag, om det finns en. Och en solig dag en notis på morgonen.';
  @override
  String get meldingAvondSub =>
      'Kvällen före en solig dag: vad du kan förbereda för i morgon.';
  @override
  String meldingGemist(int n) =>
      'Din morgonnotis uteblev ${_plural(n, one: 'en gång', other: '$n gånger')} de senaste dagarna. Ofta stoppar telefonen appen för att spara batteri.';
  @override
  String get balkUitlegKnop => 'Vad betyder staplarna?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Sol och temperatur';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'I dag mest sol mellan $from och $to.'
          : 'I morgon mest sol mellan $from och $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Lite sol i dag.' : 'Lite sol i morgon.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Upp till $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'upp till $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Hänger du tvätten ute? Sol och värme hjälper. Appen vet inte om det blir regn.';
  @override
  String somInJaar(int jaar, String som) => 'År $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Dina data i en fil';
  @override
  String get verhuisUitleg =>
      'Samla dina inställningar och din logg i en fil. Skicka den till dig själv, till exempel med e-post eller till ditt moln. Öppna den sedan här på din nya telefon. Filen är också en kopia av dina data som du kan läsa.\n\nFilen innehåller din ort, så dela den bara med dig själv. Hushållets nyckel finns inte med: koppla den nya telefonen igen. Ditt köp får du tillbaka med ”$herstelKnop” under $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Skapa och dela fil';
  @override
  String get verhuisOpenen =>
      'Öppna fil';
  @override
  String get verhuisVervangVraag =>
      'Flytta data hit?';
  @override
  String get verhuisOverzetten =>
      'Flytta';
  @override
  String get verhuisKlaar =>
      'Klart: dina data finns nu på den här telefonen.';
  @override
  String get verhuisFoutGeenBestand =>
      'Det här är ingen fil från SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Filen kommer från en nyare version av SunMoment. Uppdatera appen först.';
  @override
  String get verhuisFoutKapot =>
      'Filen är skadad. Välj en annan fil från SunMoment, till exempel en äldre säkerhetskopia, eller skapa en ny fil.';
  @override
  String get verhuisGeenDeelscherm =>
      'Delning fungerar inte på den här telefonen.';
  @override
  String get verhuisHuizenOntbreken =>
      "Obs: bara huset som används finns i den här filen.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: mina data';
  @override
  String get verhuisNotitie =>
      'Dina inställningar och din logg från SunMoment. Öppna SunMoment på din nya telefon och tryck på ”$alElders → $verhuisStart” på första skärmen. Eller senare: $instellingen → $grpApp → $jeGegevens. Den innehåller din ort: dela den bara med dig själv.';
  @override
  String get verhuisStart =>
      'Ny telefon eller en säkerhetskopia? Återställ dina data';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Skugga på balkongpanelen?'
      : 'Skugga på taket?';
  @override
  String get schaduwUitleg =>
      'Står det ett träd eller ett hus framför solen? Välj till vilken tid eller från vilken tid panelerna ligger i skugga. Under de timmarna räknar appen bara med ljus från himlen, inte med solen själv. Skuggan flyttar sig med årstiderna, så det här är en uppskattning.';
  @override
  String get schaduwTot =>
      'Skugga till ca';
  @override
  String get schaduwVanaf =>
      'Skugga från ca';
  @override
  String get schaduwGeen =>
      'Ingen';
  @override
  String ampSpoken(int amps) => '$amps ampere';
  @override
  String kwhSpoken(int kwh) =>
      '$kwh ${_plural(kwh, one: 'kilowattimme', other: 'kilowattimmar')}';
  @override
  String get autoKlaarVraag =>
      'När ska bilen vara full?';
  @override
  String get autoKwhVraag =>
      'Hur mycket laddar du oftast?';
  @override
  String get autoKwhUitleg =>
      'Ungefär hur många kWh en vanlig laddning fyller på batteriet. Många bilar och laddboxar visar det efter laddningen. Vet du inte? Då nämner appen hela den billiga perioden.';
  @override
  String get autoKwhWeetNiet =>
      'Vet inte';
  @override
  String get autoKwhAnders =>
      "Annan mängd";
  @override
  String get autoZelfZetten =>
      'Appen startar inte laddningen själv. Ställ in tiden i bilens app eller på laddboxen.';
  @override
  String get autoTijdMaaktNietUit =>
      "Bil: priserna skiljer sig knappt från timme till timme. Tiden gör (nästan) ingen skillnad för din räkning.";
  @override
  String get autoPrijzenNogNiet =>
      "Bil: timpriserna fram till klockslaget då bilen ska vara full finns inte än. De brukar komma under eftermiddagen eller kvällen.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Inställningarna och loggen på den här telefonen ersätts av dem i filen.'
      : 'Inställningarna och loggen på den här telefonen ersätts av dem i filen från ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Dina hushållsmedlemmar märker det: körningarna från den här telefonen ersätts.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Bara huset $naam ersätts. Dina andra hus förblir som de är.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "De andra husen i filen läggs inte till: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "De andra husen i filen läggs till: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Bil: ladda från $from till $to. Då är elen billigast.'
          : 'Bil: ladda från $from till $to ($kwh\u00A0kWh). Då är elen billigast.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Bil: elen är lika billig varje timme fram till $to. Ladda när det passar dig.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Bil: ladda från $from till $to ($kwh\u00A0kWh). De billiga timmarna räcker inte ensamma.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Bil: det finns inte tid nog för $kwh\u00A0kWh före $to. Ladda från $from till $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Det räcker till ungefär $fits\u00A0kWh. Vill du ha mer? Ställ under $waar in en senare tid när bilen ska vara full.';
  // top10-c
  @override
  String get feedbackZin =>
      'Den här meningen är fel';
  @override
  String get feedbackZinUitleg =>
      'Finns det en mening i appen som är fel eller låter konstig? Skriv av den nedan och skriv hur den blir bättre. Ditt språk och namnen på de senaste skärmarna skickas med; du ser dem nedan.';
  @override
  String get feedbackZinSjabloon =>
      'Meningen i appen:\n\nSå här blir den bättre:\n';
  @override
  String get maandDelenTip =>
      'Dela som bild';
  @override
  String get deelPlaatjeUitleg =>
      'Det är den här bilden du delar. Den visar inget namn och ingen ort.';
  @override
  String get deelOpPlay =>
      'SunMoment · på Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · i App Store';
  @override
  String get weerdataKortZonder =>
      'Väder: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Från ${weekdagLang(weekday)} blir det knappt med batteriet.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Från ${weekdagLang(weekday)} blir det knappt med batteriet. Tvätta hellre på ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'En kWh kostar då $at, vid en vanlig tid $normal. Det är inte billigare, så appen räknar ingen besparing här.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Vinter: lite sol';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Ditt balkongsolpaket får lite sol fram till ungefär ${maandNaam(maand)}. En solig dag ser du ändå den bästa tiden här.'
      : 'Dina paneler får lite sol fram till ungefär ${maandNaam(maand)}. En solig dag ser du ändå den bästa tiden här.';
  @override
  String netTip(String van, String tot) =>
      "Bra för elnätet: använd så lite el som möjligt mellan $van och $tot. Lampor, tv och dator är inget problem.";
  @override
  String get netTipBron =>
      'Källa: nederländska regeringen (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Öppnas i din webbläsare';
  @override
  String get nieuwTitel =>
      'Nyheter';
  @override
  String get nieuwTekst =>
      "Nu kan du koppla din mätare, växelriktare eller ditt hembatteri, oftast i ditt eget wifi. Då ser du vad som verkligen händer just nu, även i diagram under ”$meerKnop”.";
  @override
  String get onlineTitel =>
      'Vad gjorde appen online?';
  @override
  String get onlineUitleg =>
      'De senaste 50 gångerna appen hämtade eller skickade något via internet. Listan stannar på din telefon. Står det ”Misslyckades”? Det är normalt om du inte hade internet en stund. Appen försöker igen senare. Bunny.net och Bright Sky är servrarna där appen hämtar vädret och priserna. Inte i den här listan: köp, dricks och betyg. Det sköter telefonen själv med Google Play eller App Store.';
  @override
  String get onlineLeeg =>
      'Inget ännu.';
  @override
  String get onlineWissen =>
      "Rensa listan";
  @override
  String get onlineVaakGelezen =>
      "Det appen läser online varje minut, till exempel en enhet via internet, står här bara de senaste 10 gångerna.";
  @override
  String get onlineWeerBestanden =>
      'Väder (egna väderfiler, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Väder (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Elpriser (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Nättariff (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Skickat: ett stort område runt din ort (ungefär lika stort som ett land). Inte var du bor.';
  @override
  String get onlineStuurtPlaats =>
      'Skickat: din ort, avrundad till ungefär 10\u00A0km, och datumet';
  @override
  String get onlineStuurtZone =>
      'Skickat: ditt elområde och datumet';
  @override
  String get onlineStuurtNetbedrijf =>
      'Skickat: ditt nätbolag';
  @override
  String get onlineStuurtNiets =>
      'Skickat: inget om dig';
  @override
  String get onlineStuurtHuis =>
      'Skickat: en slumpad kod för ditt hushåll och för den här telefonen (inte ditt telefonnummer) och ett kontrollnummer. Resten är krypterat.';
  @override
  String get onlineGelukt =>
      'Klart';
  @override
  String get onlineNietNieuw =>
      'Klart, inget nytt';
  @override
  String get onlineMislukt =>
      'Misslyckades';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Avgift per såld kWh';
  @override
  String get tariefKostenVraag =>
      'Vad betalar du per kWh som du säljer till nätet? Betalar du inget, lämna fältet tomt.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'Det är mer än ditt elpris. Menar du $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Så länge du har nettodebitering sparar varje kWh du själv använder avgiften för såld el: ungefär $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Så länge du har nettodebitering sparar rätt tidpunkt bara lite. Betalar du avgift för såld el? Fyll i den under ”Ditt elpris”.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Med ditt pris sparar varje kWh du själv använder nu $now (avgift för såld el) och från $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Med ditt pris: att köpa el kostar $prijs per kWh, att sälja ger $terug och kostar $kosten. Varje kWh du själv använder sparar alltså $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Så länge du har nettodebitering räknas det du säljer av mot det du köper. Men avgiften betalar du för allt du säljer. Varje kWh du själv använder sparar alltså $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Avgift för såld el: beloppet du själv fyllde i, från din årsräkning eller prislista.';
  @override
  String get waarom =>
      'Varför?';
  @override
  String get waaromMoment =>
      'Varför den här tiden?';
  @override
  String waaromVan(String naam) =>
      '$naam: varför den här tiden?';
  @override
  String get zoRekenenWe =>
      'Så räknar vi';
  @override
  String get bronnenKop =>
      'Källor';
  @override
  String get weerBronHint => 'Visar väderkällan';
  @override
  String get alleBronnen =>
      'Alla källor';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'Vid en vanlig tid (start mellan $van och $tot) är det ${approxKwh(kwh)} i genomsnitt (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Appen jämför starttider med en halvtimmes mellanrum och väljer den start där solen täcker körningarna bäst.';
  @override
  String get regelNaWas =>
      'Torktumlaren startar först när tvättmaskinen är klar.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Den får inte längre plats i dagens soligaste del. Efteråt täcker solen fortfarande ${approxPercent(pct)}; från ${percent(min)} planerar appen den ändå.';
  @override
  String get regelNaElkaar =>
      'Två apparater värmer aldrig upp samtidigt: nästa startar när den förra har värmt upp.';
  @override
  String regelTimerPast(String uren) =>
      'Din timer når högst $uren fram; den här tiden ligger inom det.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Din timer når högst $uren fram. Därför ställer du den från $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Du sa att någon är hemma på dagen.'
      : 'Du sa att ingen är hemma på dagen. Då startar timern körningen, och torktumlaren går bara när någon är hemma.';
  @override
  String regelThuiskomst(String tijd) =>
      'Du kommer hem runt $tijd: då är körningen precis klar.';
  @override
  String get regelOffGrid =>
      'Off-grid: appen planerar bara det som ditt batteri och din växelriktare klarar.';
  @override
  String waaromSchatting(String tijd) =>
      'Uppskattning från väderprognosen från $tijd. Ju längre fram, desto osäkrare.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'Vid den bästa tiden ger dina paneler bara ${approxKwh(kwh)} mer egen sol än vid en vanlig tid. Under $grens\u00A0kWh nämner appen ingen tid.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag kan en tvätt få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgon'} ${approxKwh(kwhNu)}. Appen säger bara ”vänta” när en senare dag ger minst $grens\u00A0kWh mer.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Med ditt pris: att köpa el kostar $prijs per kWh, att sälja ger $terug. Varje kWh du själv använder sparar alltså $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Du har inte fyllt i ditt eget pris. Appen räknar med uppskattningen för ditt land: en kWh du själv använder sparar $bereik. Vi tar den låga änden: $laag.';
  @override
  String get bronSchatting =>
      'Uppskattning för ditt land: SunMoments egen undersökning av elpriser och ersättning för såld el (oktober–november 2026).';
  @override
  String get somNietGeteld =>
      'Inte medräknat: resten av din elförbrukning, och vad ett hembatteri gör.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Bara körningar du markerade med ”$aan” eller ”$timer” räknas.';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n körning: totalt ${approxKwh(kwh)} extra egen sol.', other: '$n körningar: totalt ${approxKwh(kwh)} extra egen sol.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Vanlig tid ($van–$tot): i genomsnitt $prijs per kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Din vana ($uren): i genomsnitt $prijs per kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam vid den planerade tiden: i genomsnitt $prijs per kWh.';
  @override
  String get somPrijzenEigen =>
      'Priser: de du själv fyllde i.';
  @override
  String somPrijzenVast(String bron) =>
      'Priser: de fasta priserna för de här timmarna ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "I dag" : "I morgon"} från $van till $tot kan priset bli negativt. Det är en uppskattning, så det är inte säkert. Måste något köras ändå, gör det då.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Priset kan vara negativt nu, till $tot. Det är en uppskattning, så det är inte säkert. Måste något köras ändå, gör det nu.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Mellan $van och $tot kan priset bli negativt: då kan det kosta dig pengar att mata in el. Använd då så mycket som möjligt själv.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Uppskattat pris under körningen: i genomsnitt $prijs per kWh, troligen mellan $lo och $hi. Vid en vanlig tid ($van–$tot) den dagen: i genomsnitt $gewoon. En uppskattning, inte spotpriset.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Spotpris under körningen: i genomsnitt $prijs per kWh. Vid en vanlig tid ($van–$tot) den dagen: i genomsnitt $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Med ditt nätbolags nättariff, utan skatt och elbolagets påslag.'
      : 'Utan skatt, nätavgifter och elbolagets påslag.';
  @override
  String regelWakker(String van, String tot) =>
      'Det du själv sätter på, och torktumlaren, planerar appen bara mellan $van och $tot.';
  @override
  String get regelGoedkoopst =>
      'Appen väljer den billigaste tiden som fortfarande går.';
  @override
  String get somGoedkoopBeurt =>
      'För varje körning tittar vi på prisskillnaden: priset vi jämför med minus priset vid själva tiden. Den skillnaden gånger körningens kWh är din besparing. Vi räknar med dina egna priser från när du markerade den.';
  @override
  String get somTip =>
      'Per tips: kWh från källan × ditt eget pris.';
  @override
  String somMetUren(String som) =>
      'Med dina billiga timmar: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Med ett pris: $som';
  @override
  String somOpZon(String som) =>
      'På egen sol: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Billiga timmar och tips: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Sol: ${approxKwh(zon)}. Fast förbrukning: ${approxKwh(vast)}. Planerade körningar: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Batteri: ${approxKwh(begin)} i början av dagen, ${approxKwh(eind)} i slutet.';
  @override
  String ogSomKrap(String reserve) =>
      'Knappt betyder: batteriet ligger vid dagens slut under ${approxKwh(reserve)} eller tar slut. Så mycket håller appen själv kvar som reserv.';
  @override
  String get taalLandWijzig => 'Ändra';
  @override
  String get beveiligingMail =>
      'Säkerhetsproblem? Mejla oss.';
  @override
  String get meldingAanzetten => 'Slå på';
  @override
  String get urenOntbreken =>
      'Välj vilka timmar som är billigare. Tills dess räknar appen med ett pris.';
  @override
  String urenVerlopen(String naam) =>
      'Appen är inte säker på att dina timmar ($naam) fortfarande stämmer. Uppdatera appen eller fyll i dina billiga timmar själv. Tills dess räknar appen med ett pris.';
  @override
  String get urenKiezen =>
      'Välj dina billiga timmar';
  @override
  String get uurprijzenNogNiet =>
      "Timpriserna för den här dagen har inte kommit än. Priserna för i morgon brukar komma under eftermiddagen eller kvällen.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Det finns ingen anslutning, så timpriserna för den här dagen har inte kommit.";
  @override
  String dektMetZon(int pct) => 'Solen täcker ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} sol';
  @override
  String morgenTijd(String tijd) => 'i morgon $tijd';
  @override
  String startMorgenRond(String tijd) => 'Startar i morgon runt kl. $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Ditt nätbolag ligger i östra Danmark (DK2), din ort i västra Danmark (DK1). Appen använder ditt nätbolags priser.'
      : 'Ditt nätbolag ligger i västra Danmark (DK1), din ort i östra Danmark (DK2). Appen använder ditt nätbolags priser.';
  @override
  String get teWeinigZonKort =>
      'Dina solpaneler ger för lite el till dina apparater.';
  @override
  String get huisOnder16 =>
      'Är du under 16? Fråga då först en förälder.';
  @override
  String get huisQrUitleg =>
      'Bredvid varandra? Skanna koden med den andra telefonen: Jag har en kod → Skanna koden.';
  @override
  String get huisQrLabel =>
      'Kod som QR-kod. Skanna den med den andra telefonen';
  @override
  String get huisScan =>
      'Skanna koden';
  @override
  String get huisScanUitleg =>
      'Rikta kameran mot QR-koden på den andra telefonen.';
  @override
  String get huisGeenCamera =>
      'Kameran fungerar inte här. Klistra in eller skriv koden.';
  @override
  String get kwhWatIs =>
      'Vad är kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh är en mängd el. Appen räknar en tvätt som ungefär $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Ju längre stapel, desto mer sol den dagen.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Dina solpaneler ger för lite el till dina apparater ${isToday ? 'i dag' : 'i morgon'}. Starta dem när det passar dig.';
  @override
  String get zonVergelijk =>
      clockTexts('Jämfört med en vanlig tid mellan 07:00 och 22:00: bara den extra elen från din egen sol räknas som sparad.');
  @override
  String get checkMeldingKlaar => 'Nästa notis är planerad';
  @override
  String get checkMeldingGeen =>
      'Ingen notis planerad just nu. Det är normalt när ingen bra tid är på väg, eller när det inte är en av dina notisdagar.';
  @override
  String get checkGeplandGeenPanelen =>
      'Ingen morgonnotis planerad. Det är normalt när det inte kommer någon billig tid mer i dag, eller när i dag inte är en av dina notisdagar.';
  @override
  String proefStartKort(int dagen) =>
      'Provperioden startar när du trycker på knappen och varar i $dagen dagar.';
  @override
  String get plaatsVraag =>
      'Var bor du?';
  @override
  String get apparatenVraag =>
      'Vilka apparater använder du?';
  @override
  String get meldingGoedkoop =>
      'Skicka en notis om de billiga timmarna';
  @override
  String get ogOpHetNet =>
      'Ansluten till elnätet';
  @override
  String get koopGeeftJe =>
      'Köp en gång, så får du:';
  @override
  String get netbedrijfGeen =>
      'Inget nätbolag med det namnet.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Jämfört med din vana: medelpriset från $uren den dagen.';
  @override
  String planScheeltGewoonte(String money) =>
      'Jämfört med din vana sparar du ca $money med den här planen';
  @override
  String get netbedrijfVraag =>
      'Ditt nätbolag';
  @override
  String get netbedrijfHint =>
      'Namnet står på din faktura.';
  @override
  String get netbedrijfZoek =>
      'Sök';
  @override
  String get netbedrijfNietGeladen =>
      'Listan kunde inte hämtas. Kontrollera internetanslutningen och försök igen.';
  @override
  String get contractCheckTitel =>
      'Passar ditt avtal dig?';
  @override
  String get contractCheckKanNiet =>
      'Passar ditt avtal dig? Det kan appen inte räkna ut för det här avtalet än.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Körningar förra månaden: $beurten. Med ditt avtal med billiga timmar kostade de ${approx(eigen)}, med ett enda pris ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Körningar sedan $sinds: $beurten. Med dina billiga timmar kostade de ${approx(eigen)}, med ett pris ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Körningar förra månaden: $beurten av $nodig. Avtalskollen visas från $nodig körningar.';
  @override
  String get contractCheckPast =>
      'För de här apparaterna passar ditt avtal.';
  @override
  String get contractCheckNiet =>
      'För de här apparaterna hade ett pris varit billigare.';
  @override
  String get contractCheckScope =>
      'Bara för din tvättmaskin, diskmaskin och torktumlare. Resten av din el räknas inte.';
  @override
  String get prijsEenVergelijk =>
      'Ett pris hela dagen (för att jämföra)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Notis när det blir billigt';
  @override
  String get nuGoedkoopUitleg =>
      'När de billiga timmarna börjar och du inte har angett än att din maskin är igång.';
  @override
  String get nuGoedkoopTitel =>
      'Billigt nu';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Bra tillfälle för: $apparaten. Billigt till kl. $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Prova SunMoment gratis i $dagen dagar';
  @override
  String proefStartUitleg(int dagen) =>
      'Provperioden startar när du trycker på knappen och varar i $dagen dagar. Sedan är bara dagens soligaste tid gratis.';
  @override
  String get proefStartDicht =>
      'Efter provperioden låses det här tills du köper:';
  @override
  String proefStartPrijs(String prijs) =>
      'Fullversionen kostar $prijs som engångsbetalning. Ingen prenumeration.';
  @override
  String proefStartKnop(int dagen) =>
      'Starta $dagen dagar gratis';
  @override
  String proefGestart(int dagen) =>
      'Din provperiod har startat: allt är öppet i $dagen dagar.';
  @override
  String proefUitlegVast(int dagen) =>
      'Provperioden varar i $dagen dagar från dagen då du startade den.';
  @override
  String get winkelWegIos =>
      'Det går inte att nå App Store just nu. Öppna App Store, kontrollera att du är inloggad och försök igen.';
  @override
  String get geenAankoopIos =>
      'Inget köp hittades på det här Apple-kontot.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Senast uppdaterad automatiskt: $tijd. Öppna SunMoment då och då, så stämmer dina notiser.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'Notisen kl. $tijd har inte kommit än.';
  @override
  String get hulpIntroIos =>
      'Så fortsätter notiserna att komma:';
  @override
  List<String> get hulpStappenIos => const [
        'Öppna SunMoment då och då. Då förbereder appen notiserna för de kommande dagarna.',
        'Kontrollera att notiser är på: Inställningar → Notiser → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Slå på Uppdatera appar i bakgrunden: Inställningar → Allmänt → Uppdatera appar i bakgrunden → SunMoment. Strömsparläget pausar det.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Håll ned på en tom plats på hemskärmen. Lägg sedan till widgeten för SunMoment.';
  @override
  String get vooruitTitel =>
      'Kanske sol i dag';
  @override
  String get vooruitTekst =>
      'Väderprognosen är gammal. Öppna SunMoment, så ser du dagens plan.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'Under din provperiod: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten körning', other: '$beurten körningar'),
        if (tips > 0) '$tips tips',
      ].join(' och ')}, ${approxKwh(kwh)} använt${geld == null ? '' : '. Det sparade dig uppskattningsvis $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Ytterligare $approxPrefix${_plural(beurten, one: '$beurten körning', other: '$beurten körningar')}, så har du tjänat in $prijs.';
  @override
  String proefAlTerug(String prijs) =>
      'Det är uppskattningsvis redan mer än de $prijs som SunMoment kostar.';
  @override
  String get terugverdiendTitel =>
      'SunMoment har betalat sig (uppskattning)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Sedan du började har det sparat dig ${approx(bespaard)}. SunMoment kostade $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Så fungerar det: appen väljer de soligaste dagarna, ungefär 2 eller 3 i veckan, ${timer ? 'och säger hur många timmar du ställer timern på' : 'och säger när du ska sätta på apparaten'}. Grå dag? Då säger den om det lönar sig att vänta.${knop ? ' Tryck på ”${timer ? timerGezet : gedaan}” när du gör det; mer behöver du inte komma ihåg.' : ''}'
      : 'Så fungerar det: varje dag ser du vad du kan göra i dag för att spara. Tryck på knappen när du gör det: då räknar appen vad du sparar.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Billigt i dag' : 'Billigt i morgon'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Tidpunkten spelar ingen roll';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Batteri i kväll ${approxPercent(pct)}' : 'Batteri i morgon kväll ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Med ditt elpris spelar tidpunkten ingen roll. Därför skickar appen inga notiser.';
  @override
  String get ritmeElkeDag => 'Varje dag';
  @override
  String get panelenOngeveer => 'Ungefär hur många paneler?';
  @override
  String panelenGeschat(String panelen) =>
      'Då räknar appen med $panelen. Planen är då en uppskattning.';
  @override
  String get meerDetails => 'Fler detaljer';
  @override
  String get meesteZon => 'mest sol';
  @override
  String get panelenVraag =>
      'Har du solpaneler?';
  @override
  String get contractVraag =>
      'Hur betalar du för din el?';
  @override
  String get contractEen =>
      'Samma pris hela dagen';
  @override
  String get contractVast =>
      'Billigare vissa fasta timmar';
  @override
  String get contractUur =>
      'Nytt pris varje timme eller kvart';
  @override
  String get contractHint =>
      'Titta på din faktura. Två eller fler olika priser per kWh: billigare vissa fasta timmar. Ett pris, eller samma pris två gånger: samma pris hela dagen.';
  @override
  String get contractDk =>
      clockTexts('Nästan alla nätbolag tar mer betalt mellan 17:00 och 21:00. Det tar appen hänsyn till.');
  @override
  String get contractUurGeen =>
      "Appen kan inte visa timpriser för din plats. Titta i ditt elbolags app.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Appen visar tills vidare inte längre timpriser här: vi får inte längre använda de priserna. Titta i ditt elbolags app.";
  @override
  String get welkeUren =>
      'Vilka timmar är billigare?';
  @override
  String get eigenUren =>
      'Mina egna timmar';
  @override
  String get goedkoopVan =>
      'Billigt från';
  @override
  String get goedkoopTot =>
      'till';
  @override
  String get weekendGoedkoop =>
      'Billigt hela helgen';
  @override
  String get extraBlok =>
      'Ett till billigt block';
  @override
  String get weekendEigenUren =>
      'Andra billiga timmar på helgen';
  @override
  String get seizoenEigenUren =>
      'Andra billiga timmar på sommaren eller vintern';
  @override
  String get seizoenUitleg =>
      'Välj månaderna med andra timmar. Under de andra månaderna gäller timmarna ovan.';
  @override
  String get seizoenMaanden =>
      'Vilka månader?';
  @override
  String get seizoenGeenMaand =>
      'Välj minst en månad. Utan en månad gäller de här timmarna aldrig.';
  @override
  String get seizoenWeekendVoorrang =>
      'På helgen gäller det du valde för helgen, även under de här månaderna.';
  @override
  String get nlVoorstel =>
      'Så är det oftast. I vissa regioner är det annorlunda: titta i ditt avtal.';
  @override
  String get prijzenVraag =>
      'Vad kostar en kWh? Får lämnas tomt.';
  @override
  String get bandLaag =>
      'Gratis eller mycket billigt';
  @override
  String get bandDal =>
      'Billiga timmar';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "En del av programmet går under de billiga timmarna ($tijd).";
  @override
  String get bandMidden =>
      'Vanliga timmar';
  @override
  String get bandPiek =>
      'Dyra timmar';
  @override
  String get prijsPerKwh =>
      'Pris per kWh';
  @override
  String get geenGoedkoopMoment =>
      'I dag passar ingen billig tid längre.';
  @override
  String get heleDagGoedkoop =>
      'I dag gäller ditt låga pris hela dagen. Tidpunkten spelar ingen roll.';
  @override
  String get eenPrijs =>
      'Du betalar samma pris hela dagen. Då spelar tiden ingen roll.';
  @override
  String get prijsUitnodiging =>
      'Fyll i dina priser så ser du vad det sparar.';
  @override
  String get prijzenInvullen =>
      'Fyll i priser';
  @override
  String get goedkoopTitel =>
      'Billiga timmar och tips';
  @override
  String get goedkoopUitleg =>
      clockTexts('Jämfört med medelpriset från 07:00 till 22:00 den dagen.');
  @override
  String get tipKop =>
      'Tips';
  @override
  String get tipWas30 =>
      'Tvätta i 30\u00A0°C i stället för 40\u00A0°C. Då drar maskinen bara en tredjedel till hälften av elen.';
  @override
  String get tipWasEco =>
      'Välj programmet eco 40-60. Det drar i snitt 25\u00A0% mindre el än bomull.';
  @override
  String get tipWasVol =>
      'Tvätta alltid med full trumma.';
  @override
  String get tipVaatEco =>
      'Ställ diskmaskinen på eco. Det sparar mer än 25\u00A0% el.';
  @override
  String get tipVaatVol =>
      'Starta diskmaskinen först när den är helt full. Då går den mer sällan: alltid full i stället för trekvarts full sparar nästan 20\u00A0% el.';
  @override
  String get tipVoorspoelen =>
      'Skölj inte disken i varmt vatten först.';
  @override
  String get tipLijn =>
      'Det är soligt i dag. Häng tvätten ute i stället för att använda torktumlaren.';
  @override
  String get tipWarmtepomp =>
      'En värmepumpstorktumlare drar ungefär 70\u00A0% mindre el än en vanlig.';
  @override
  String get doeIk =>
      'Det gör jag';
  @override
  String get nietVoorMij =>
      'Inte för mig';
  @override
  String get tipGeteld =>
      'Räknat';
  @override
  String contractHintLand(String naam) =>
      'På fakturan heter det: $naam.';
  @override
  String bron(String b) =>
      'Källa: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} under de billiga timmarna';
  @override
  String tipScheelt(String x) =>
      'Sparar ${approx(x)} varje gång.';
  @override
  String goedkoopWeek(int n) =>
      'Den här veckan $n× under de billiga timmarna';
  @override
  String tipsAantal(int n) =>
      'Tips som du följt: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Billigt: $uren${weekend ? ', hela helgen' : ''}${zondag ? ', hela söndagen' : ''}${feestdagen ? ' och på helgdagar' : ''}';
  @override
  String get huisNieuweCode =>
      'Skapa en ny kopplingskod';
  @override
  String get huisNieuweCodeVraag =>
      'Gör det om någon har koden som inte ska kunna se dina körningar, till exempel på en gammal telefon. Den här telefonen använder sedan bara den nya koden. Låt de andra i hushållet skriva in den nya koden en gång snart: tills dess kan den som har den gamla koden fortfarande se vad de delar.';
  @override
  String get huisNieuweCodeKnop =>
      'Skapa ny kod';
  @override
  String get huisNieuweCodeGemaakt =>
      'Ny kod skapad. Skicka den till de andra i hushållet.';
  @override
  String get huisVerhuisd =>
      'Någon i hushållet har skapat en ny kod. Be om den nya koden och skriv in den här nedanför.';
  @override
  String get huisOpnieuwKoppelen =>
      'Efter att en säkerhetskopia har återställts är telefonen inte längre kopplad. Koppla den igen.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Notis planerad till kl. $tijd.',
        DayNote.sent => 'Notis skickad kl. $tijd.',
        DayNote.heldBack => 'Notisen kl. $tijd har inte kommit än: Android håller tillbaka den.',
        DayNote.off => 'Ingen notis: morgonnotisen är avstängd.',
        DayNote.quiet => 'Ingen notis: notiser är pausade.',
        DayNote.noForecast => 'Ingen notis: det fanns ingen väderprognos än.',
        DayNote.trialOver => 'Ingen notis: provperioden är slut.',
        DayNote.trialNotStarted => 'Ingen notis: provperioden har inte börjat än.',
        DayNote.otherZone => 'Ingen notis: din telefon var i en annan tidszon.',
        DayNote.noGoodMoment => 'Ingen notis: inget bra soligt tillfälle.',
        DayNote.rhythm => 'Ingen notis: inte någon av dina soligaste dagar.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Ingen notis: lika mycket sol som dagarna innan, och då fick du redan en.',
        DayNote.notRun => 'Ingen notis: appen fick ingen chans att planera.',
      };
  @override
  String get meldingPerDag => 'Per dag';
  @override
  String get checkAllesGoed => 'På den här telefonen är allt klart för notisen.';
  @override
  String get fixMeldingen => 'Slå på notiser';
  @override
  String get fixBatterij => 'Öppna batteriinställning';
  @override
  String fixUitleg(String merk) => 'Hjälp för $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} egen solel';
  @override
  String planScheelt(String money) => 'Med den här planen sparar du ca $money';
  @override
  String get overzichtTitel =>
      "Din besparing";
  @override
  String get dezeWeek => 'Den här veckan';
  @override
  String get dezeMaand => 'Den här månaden';
  @override
  String get sindsBegin => 'Sedan start';
  @override
  String waardVanaf(String money, int year) =>
      'När nettodebiteringen slutar ($year) är lika mycket egen sol värt ${approx(money)}. Det du gör fram till dess räknas fortfarande in i nettodebiteringen.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Uppskattning: vad varje körning ungefär använder. Pengar: den extra elen från din egen sol, gånger hur mycket mer en kWh av den är värd än en såld.'
      : 'Uppskattning: vad varje körning ungefär använder.';
  @override
  String get overzichtSamen =>
      'Vecka och månad räknar med hushållet. Sedan start: bara dina egna körningar.';
  @override
  String get voorwaarden => 'Villkor';
  @override
  String get koopGeldTerug =>
      "Inte nöjd? Inom 14 dagar får du pengarna tillbaka.";
  @override
  String get ogVraag =>
      "Ingen anslutning till elnätet (hus, stuga, båt, husbil)";
  @override
  String get ogVraagUitleg =>
      'För en stuga, båt, husbil eller ett hus med bara paneler och ett batteri. Appen räknar då i kWh och batteri, inte i pengar.';
  @override
  String get ogTitel =>
      'Off-grid och batteri';
  @override
  String ogKort(String kwh, int pct) =>
      'Batteri $kwh\u00A0kWh, ${percent(pct)} användbart';
  @override
  String get ogBatterijKwh =>
      'Hur stort är ditt batteri?';
  @override
  String get ogBatterijKwhHint =>
      'Volt × Ah ÷ 1000. Till exempel 12\u00A0V × 200\u00A0Ah = 2,4\u00A0kWh.';
  @override
  String get ogSoort =>
      'Batterityp';
  @override
  String get ogLithium =>
      'Litium (LiFePO4)';
  @override
  String get ogLood =>
      'Bly-syra, AGM eller gel';
  @override
  String ogBruikbaar(int pct) =>
      'Du använder högst ${percent(pct)} av batteriet';
  @override
  String get ogBruikbaarUitleg =>
      'Blybatterier håller mycket kortare tid om du laddar ur dem under hälften. De slits också om de länge inte blir helt fulla. Ladda dem därför helt fulla då och då.';
  @override
  String get ogVerbruik =>
      'Förbrukning per dag utan stora apparater';
  @override
  String get ogVerbruikUitleg =>
      'Kylskåp, lampor, pump, laddning och själva växelriktaren. Inte tvättmaskinen: den planerar appen.';
  @override
  String get ogSchatten =>
      'Hjälp mig uppskatta';
  @override
  String ogApparaat(int n) =>
      'Apparat $n';
  @override
  String get ogWatt =>
      'Watt';
  @override
  String get ogUren =>
      'Timmar per dag';
  @override
  String ogSchatting(String kwh) =>
      'Totalt ${approxKwh(kwh)} per dag';
  @override
  String get ogOmvormer =>
      'Hur många watt kan din växelriktare ge?';
  @override
  String get ogOmvormerUitleg =>
      'Det står på typskylten. Lämna tomt om du inte vet.';
  @override
  String get ogWaarschuw =>
      'Varna mig kvällen före en knapp dag';
  @override
  String get ogKaartTitel =>
      'Ditt batteri';
  @override
  String ogNu(int pct) =>
      'Nu ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'I kväll ${approxPercent(pct)}' : 'I morgon kväll ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Över i dag: ${approxKwh(kwh)} till tvätten.' : 'Över i morgon: ${approxKwh(kwh)} till tvätten.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'I dag räcker det till den fasta förbrukningen, lite över till stora apparater.' : 'I morgon räcker det till den fasta förbrukningen, lite över till stora apparater.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Knappt i dag: spara el eller planera in generatorn.' : 'Knappt i morgon: spara el eller planera in generatorn.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Från ${weekdagLang(weekday)} blir det knappt. Tvätta hellre tidigare.';
  @override
  String get ogGeschat =>
      'Uppskattning: appen vet inte hur fullt ditt batteri är.';
  @override
  String get ogStandKnop =>
      'Hur fullt är det nu?';
  @override
  String get ogStandVraag =>
      'Hur fullt är ditt batteri nu?';
  @override
  String get ogStandUitleg =>
      'Titta på din batterimonitor eller växelriktare.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Får inte plats i batteriet i dag: $names.' : 'Får inte plats i batteriet i morgon: $names.';
  @override
  String ogTeZwaar(String names) =>
      'För kraftig för din växelriktare: $names.';
  @override
  String get ogKoudeWas =>
      "En kall tvätt värmer inte vattnet och drar mycket mindre el.";
  @override
  String get ogMeldingTitel =>
      'I morgon blir det knappt';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Ditt batteri tar troligen slut i morgon runt $tijd. Spara el eller planera in generatorn.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Ditt batteri tar troligen slut i morgon. Spara el eller planera in generatorn.' : 'Ditt batteri sjunker i morgon till ${approxPercent(pct)}. Spara el.';
  @override
  String get prijsKop => 'Dynamiskt elavtal';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Billigaste tiden${nacht ? ' (i natt)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Elen är dyr ${isToday ? 'i dag' : 'i morgon'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Spotpriset är negativt ${isToday ? "i dag" : "i morgon"} från $van till $tot. Då är elen som billigast den dagen. Måste något köras ändå, gör det då.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Spotpriset är negativt nu, till $tot. Elen är nu som billigast i dag. Måste något köras ändå, gör det nu.";
  @override
  String get prijsBron =>
      'Spotpriser (dynamiskt elavtal): Energinet (www.energidataservice.dk), CC BY 4.0. Appen rangordnar dem per dag.';
  @override
  String get schattingLabel =>
      "Uppskattning";
  @override
  String get schattingLabelUitleg =>
      "Uppskattning, inte spotpriset. Tryck för en förklaring.";
  @override
  String get schattingUitlegTitel =>
      "Så gör vi den här uppskattningen";
  @override
  String get schattingKopEigen =>
      "Vår egen beräkning";
  @override
  String get schattingKopHoe =>
      "Så räknar vi";
  @override
  String get schattingKopGoed =>
      "Hur bra är uppskattningen?";
  @override
  String get schattingKopBronnen =>
      "Källor";
  @override
  String get schattingKopNiet =>
      "Det här använder vi inte";
  @override
  String get schattingEigen =>
      "Timpriserna i appen är en uppskattning som SunMoment gör själv. Det är inte det riktiga spotpriset, och det riktiga priset kan vara annorlunda. Därför ser du inget belopp för vad en kWh kostar dig när det är en uppskattning.";
  @override
  String get schattingMethodeNu =>
      "Elbörsen publicerar varje dag timpriserna för i morgon. Appen har inte de priserna för ditt land, så vi räknar ut dem själva. Vi utgår från spotpriserna i grannländer, så som Energinet publicerar dem under en öppen licens, och justerar dem med prognoser för vind, sol och elanvändning i Tyskland och Danmark.";
  @override
  String get schattingMethodeVooruit =>
      "För dagar som ännu inte har något pris räknar vi framåt. Vi tittar bara på de riktiga priserna de senaste dagarna i det området och på dag och klockslag. Väderprognoser använder vi inte här. Ju längre fram, desto osäkrare.";
  @override
  String schattingFout(String cent) =>
      "I genomsnitt låg uppskattningen ungefär $cent cent per kWh från det riktiga priset.";
  @override
  String schattingTop3(int n) =>
      "Tittar man på de 3 billigaste timmarna under en dag hade uppskattningen i genomsnitt $n av 10 av dem rätt.";
  @override
  String schattingBand(int n) =>
      "Ibland ser du ett intervall: ”troligen mellan … och …”. I $n av 10 fall låg det riktiga priset inom intervallet.";
  @override
  String get schattingNietTeMeten =>
      "Vi kan inte mäta det för just ditt land, eftersom vi inte har det riktiga priset. Därför mäter vi i liknande områden där vi känner till det riktiga priset. I ditt land kan uppskattningen ligga längre ifrån.";
  @override
  String get schattingAchterafGemeten =>
      "Vi mäter det genom att efteråt jämföra uppskattningen med det riktiga priset.";
  @override
  String schattingGemetenOp(String waar) =>
      "Uppmätt på: $waar.";
  @override
  String get schattingZekerHoog =>
      "Hur säkert: högt.";
  @override
  String get schattingZekerMiddel =>
      "Hur säkert: medel. Använd uppskattningen som en riktning, inte som ett löfte.";
  @override
  String get schattingZekerLaag =>
      "Hur säkert: lågt. Använd uppskattningen bara som en grov riktning.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Siffrorna uppdaterades den $datum.";
  @override
  String get schattingBronnenUitleg =>
      "Uppskattningen är vårt eget arbete, gjort av öppna data. Vi har bearbetat dessa data. De som skapat dessa data har varken gjort eller godkänt uppskattningen.";
  @override
  String get schattingNiet =>
      "Inget om dig följer med: appen hämtar bara filen för ditt elområde, och den är densamma för alla där. Som vid varje förfrågan ser servern din IP-adress (se integritetspolicyn). Vi använder inga betalda data från elbörsen, bara öppna data med licens eller med skriftligt tillstånd.";
  @override
  String get schattingTwijfel =>
      "Osäker? Titta i ditt elbolags app: där står ditt riktiga pris.";
  @override
  String get schattingWebsite =>
      "Mer förklaring på vår webbplats";
  @override
  String get schattingNietBeschikbaar =>
      "Just nu finns ingen uppskattning av timpriset för ditt område. Appen använder då inga timpriser.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "I områden som liknar ditt låg uppskattningen i genomsnitt ungefär $cent cent per kWh från det riktiga spotpriset.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Vilka timmar som blir billigast är svårt att säga några dagar i förväg. Av de 3 billigaste timmarna under en dag hade uppskattningen i genomsnitt bara $n av 10 rätt, ungefär lika ofta som om man bara tittar på veckan innan. Uppskattningen säger mest om en dag blir billig eller dyr.";
  @override
  String get schattingAchtervoegsel =>
      " (uppskattning)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Timpriserna i Nya Zeeland kommer först samma dag, oftast under förmiddagen.";
  @override
  String get prijsBronNz =>
      "Timpriser i Nya Zeeland: prognos från Electricity Authority, CC BY 4.0. Appen rangordnar dem per dag.";
  @override
  String prijsBronPse(String dag) =>
      "Timpriser i Polen: RCE från PSE S.A. (raporty.pse.pl), hämtade $dag. Appen har bearbetat uppgifterna och rangordnar dem per dag.";
  @override
  String get prijsOntarioRpp =>
      "De flesta hushåll i Ontario betalar en fast tidstariff. Välj bara detta om ditt elpris följer marknaden timme för timme.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Väntas bli billigt${nacht ? ' (i natt)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Det väntade grossistpriset är negativt ${isToday ? "i dag" : "i morgon"} från $van till $tot. Då är elen troligen som billigast den dagen. Måste något köras ändå, gör det då.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Det väntade grossistpriset är negativt nu, till $tot. Elen är nu troligen som billigast i dag. Måste något köras ändå, gör det nu.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Väntat grossistpris under körningen: i genomsnitt $prijs per kWh. Vid en vanlig tid ($van–$tot) den dagen: i genomsnitt $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Väntat grossistpris under 0: $venster";
  @override
  String get prijsBronIeso =>
      "Timpriser i Ontario: IESO. © Independent Electricity System Operator; se villkoren på www.ieso.ca. Appen rangordnar dem per dag.";
  @override
  String get prijsSchattingBron =>
      'Uppskattade timpriser: vår egen uppskattning, inte börspriset. Gjord av grannländernas börspriser (Källa: Energinet, www.energidataservice.dk) och tyska prognoser (Källa: Bundesnetzagentur | SMARD.de), CC BY 4.0, bearbetade. Det verkliga priset kan avvika.';
  @override
  String get prijsBronAemo =>
      'Spotpriser (dynamiskt elavtal) i Australien. Källa: AEMO. Appen rangordnar dem per dag.';
  @override
  String tariefBedoelJe(String amount) =>
      'Det är för mycket för 1 kWh. Menar du $amount?';
  @override
  String get tariefTitel =>
      'Ditt elpris';
  @override
  String get tariefPrijsKort =>
      'Elpris per kWh';
  @override
  String get tariefPrijsVraag =>
      'Vad betalar du per kWh? Med skatter, avgifter och moms. Det står på din faktura.';
  @override
  String get tariefTerugKort =>
      'Ersättning per såld kWh';
  @override
  String get tariefTerugVraag =>
      'Vad får du per kWh som du säljer? Får du inget, skriv 0.';
  @override
  String get tariefSaldeerVraag =>
      'Jag har nettodebitering / min elmätare snurrar baklänges';
  @override
  String get tariefSaldeerUitleg =>
      'Elen som du säljer dras av från elen som du köper.';
  @override
  String get tariefSaldeerTot =>
      'Till och med vilket år?';
  @override
  String get tariefWeetNiet =>
      'Vet inte';
  @override
  String get btwFout =>
      "Skriv en procentsats från 0 till 50, till exempel 25 eller 12,5.";
  @override
  String get tariefFout =>
      'Skriv ett belopp per kWh, med komma eller punkt.';
  @override
  String tariefSchatting(String gap) =>
      'Uppskattning för ditt land: en kWh som du använder själv är värd cirka $gap mer än en som du säljer.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Får du ändå betalt för el som du säljer? Fyll då i ditt eget pris.';
  @override
  String get tariefUitnodiging =>
      'Fyll i ditt elpris, så ser du vad det ger.';
  @override
  String get tariefInvullen =>
      'Fyll i elpris';
  @override
  String get metJouwTarief =>
      'med ditt pris';
  @override
  String get tariefSaldeert =>
      'Så länge du har nettodebitering sparar rätt tidpunkt bara lite på räkningen.';
  @override
  String get tariefGeenVerschil =>
      'Med ditt pris är el som du använder själv inte mer värd än el som du säljer. Rätt tidpunkt ger då bara lite.';
  @override
  String maandBespaard(String money) =>
      'Det sparade dig ${approx(money)}';
  @override
  String get tariefWissen =>
      'Rensa';
  @override
  String maandNaam(int month) => _manader[month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} på egen solel';
  }

  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Tillsammans ' : ''}$runs× på egen solel, på ${_dagar(days)}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Cirka $kwh\u00A0kWh använt vid en bra tidpunkt (uppskattning)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Tillsammans ' : ''}$runs× på egen solel den här veckan, '
      'på ${_dagar(days)}';
  @override
  String get kaartSluiten => 'Stäng';
  @override
  String datumKort(DateTime d) => '${d.day}\u00A0${const [
        'jan.', 'feb.', 'mars', 'apr.', 'maj', 'juni', 'juli', 'aug.',
        'sep.', 'okt.', 'nov.', 'dec.'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday).toLowerCase()} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 dagar';
  @override
  String get pauzeWeek => '1 vecka';
  @override
  String get pauze2Weken => '2 veckor';
  @override
  String get pauzeDatum => 'Välj ett datum …';
  @override
  String pauzeTot(String datum) => 'Pausad till och med $datum';
  @override
  String pauzeKort(String datum) => 'pausad t.o.m. $datum';
  @override
  String pauzeVandaag(String datum) =>
      'Notiser pausade till och med $datum';
  @override
  String pauzeCheck(String datum) =>
      'Dina notiser är pausade till och med ${datumEind(datum)}';
  @override
  String get pauzeWeerAan => 'Slå på igen';
  @override
  String get snelMorgenKort => 'I morgon';
  @override
  String get snelMorgenLang => 'Planen för i morgon';
  @override
  String get snelDelenKort => 'Dela';
  @override
  String get snelDelenLang => 'Dela planen';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Så mycket sol har ditt balkongsolpaket inte haft sedan den ${d.day} ${maandNaam(d.month)}.'
      : 'Så mycket sol har ditt tak inte haft sedan den ${d.day} ${maandNaam(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Så mycket sol har ditt balkongsolpaket inte haft på $maanden månader.'
      : 'Så mycket sol har ditt tak inte haft på $maanden månader.';
  @override
  String get perWeekKop => 'Per vecka';
  @override
  String get perWeekGeleerd => 'Så ofta satte du på dem.';
  @override
  String get kloptGisteren => 'Stämde det i går?';
  @override
  String get weetJePrecies => 'Vet du siffran exakt? Fyll i kWh';
  @override
  String get nietPerWeek => 'aldrig';
  @override
  String zetTimerOp(String uren) => 'Ställ timern på $uren';
  @override
  String klaarRondZin(String tijd) => 'Klar runt kl. $tijd.';
  @override
  String startZelfRond(String tijd) => 'Den startar själv runt kl. $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Ställ ${_plural(n, one: 'timern', other: 'timrarna')} '
      '${vanaf == null ? 'i morgon bitti' : 'i morgon från kl. $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Din plan för ${isToday ? 'i dag' : 'i morgon'}';
  @override
  String get kiesEerstTimer => 'Välj din timer först';
  @override
  String voorstelLabel(String namen) => 'förslag: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Sparat. ${_dagar(n)} till, sedan anpassar sig prognosen efter dina paneler.';
  @override
  String get opbrengstLeert => 'Sparat. Prognosen anpassar sig efter dina paneler.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Appen räknar nu med ${percent(pct)} ${lager ? 'mindre' : 'mer'}. Det har den lärt sig av ${_dagar(dagen)} som du har fyllt i.';
  // begin il
  @override
  String get ilTitel =>
      'Lär av din växelriktare';
  @override
  String get ilUitleg =>
      'På kvällen läser appen av hur mycket el dina paneler gjorde den dagen. Då passar prognosen ditt tak allt bättre. Enheten måste mäta alla dina paneler.';
  @override
  String get ilWacht =>
      'Ingen hel dag är mätt än. Öppna appen två kvällar i rad, efter solnedgången och hemma.';
  @override
  String ilControle(int n) =>
      'Mätta dagar: $n av 5. Sedan lär sig appen av dem.';
  @override
  String ilAnders(String paneel) =>
      'Mätningen ligger långt från det appen räknar med. Därför lär sig appen inte av den. Mäter enheten alla dina paneler? Stämmer dina uppgifter under ”$paneel”?';
  @override
  String ilLeert(int n) =>
      'Appen lär sig av dina paneler. Mätta dagar: $n.';
  @override
  String get ilWeg =>
      'De mätta dagarna är borta. Det du själv har fyllt i finns kvar.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Appen räknar nu med ${percent(pct)} ${lager ? 'mindre' : 'mer'}. Det har den lärt sig av din mätta produktion.';
  @override
  String get ilFactorGoed =>
      'Prognosen stämmer bra med din mätta produktion.';
  @override
  String ilMarge(int pct) =>
      'På 4 av 5 dagar gav dina solpaneler högst ${percent(pct)} mer eller mindre än väntat.';
  @override
  String ilWaakhond(String titel) =>
      'Är ”$titel” på? Då räknas även det som appen själv mäter. Det du själv fyller i går före.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Prognosen stämmer bra med det du har fyllt i (${_dagar(dagen)}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Passa på ${isToday ? 'i dag' : 'i morgon'}: sedan troligen '
      '${switch (n) { 2 => 'två', 3 => 'tre', _ => 'några' }} dagar med mycket mindre sol.';
  @override
  String get grijsNa => ' Sedan mindre sol.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Per vecka: $lijst.${geleerd ? ' Så ofta satte du på dem.' : ''}';
  @override
  String get voorstelAanpassen => 'Ändra';
  @override
  String get hoeVaakPerWeek => 'Hur ofta går varje apparat per vecka?';
  @override
  String get geenVoorstel => 'Inget förslag';
  @override
  String heroTimerNu(String namen) => 'Ställ timern nu: $namen';
  @override
  String heroAanNu(String namen) => 'Sätt på nu: $namen';
  @override
  String get statusTimerNu => 'Ställ timern nu';
  @override
  String get statusAanNu => 'Sätt på nu';
  @override
  String get timerGezet => 'Timer inställd';
  @override
  String timerGezetRond(String tijd) =>
      'Timer inställd · startar runt kl. $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => 'Timer inställd: $apparaat';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Väntat ${isToday ? 'i dag' : 'i morgon'}: ${approxKwh(kwh)} från ditt tak';
  @override
  String get koopGratis => 'Fortfarande gratis: dagens soligaste tid.';
  @override
  String get koopOok => 'Med ett engångsköp får du också:';
  @override
  List<String> get koopPunten => const [
        'Din plan med timertider',
        'Notiser',
        'I morgon och de närmaste dagarna',
        'Widgeten',
        'Bil och varmvatten',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat startad';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Antecknat.'
          : '$apparaat startad. Antecknat.';
  @override
  String aangezetOm(String tijd) => 'Startad kl. $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat är startad';
  @override
  String get opbrengstFout => 'Skriv ett tal, till exempel 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "I går väntade appen $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Det är mer än dina solpaneler kan ge på en dag. Står det Wh? Dela då med 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Tiderna gäller lokal tid i $plaats. Notiser är pausade medan din telefon är i en annan tidszon.';
  @override
  String zonweekBespaard(String money) => 'Sparat sedan start: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Från $year sparar det dig cirka $money';
  @override
  String get waakhond => 'Produktionsvakt';
  @override
  String get waakhondUnknown =>
      'Det finns inte tillräckligt med data än. Fyll i din dagsproduktion då och då, så håller appen koll på om dina paneler levererar det de ska.';
  @override
  String waakhondHealthy(int pct) =>
      'Dina paneler levererar runt ${percent(pct)} av vad appen väntar sig. Det ser bra ut.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Dina paneler levererar runt ${percent(pct)} av vad appen väntar sig: lite mindre än normalt. Håll koll på det (skugga, smuts?).';
  @override
  String waakhondCheck(int pct) =>
      'Dina paneler har ett tag bara levererat runt ${percent(pct)} av vad appen väntar sig. Kontrollera din anläggning: titta i appen till växelriktaren och ring din installatör medan garantin gäller.';
  @override
  String get voerOpbrengstIn => 'Fyll i gårdagens produktion';
  @override
  String get opbrengstVraag =>
      'Hur många kWh visade appen till din växelriktare för i går?';
  @override
  String get opbrengstVeld => 'Gårdagens produktion';
  @override
  String get waakhondUitlegTitel => 'Vad gör produktionsvakten?';
  @override
  String get waakhondUitleg =>
      'Varje dag räknar appen ut hur mycket el dina paneler borde producera.\n\nFyll då och då i vad appen till din växelriktare visar. Då jämför produktionsvakten de två siffrorna. Bara dagar med tillräckligt med sol räknas.\n\nNär du har fyllt i minst 5 sådana dagar jämför produktionsvakten genomsnittet av de senaste dagarna du fyllt i (högst 20) med det väntade. Du ser resultatet här på skärmen I dag. Är det tydligt för lågt kan något vara fel: en växelriktare som slutar fungera gång på gång, en trasig panel, smuts eller ny skugga.\n\nDet du fyller i använder appen också för att justera prognosen. De senaste dagarna räknas mest.\n\nFyller du inte i något gör produktionsvakten ingenting.';
  @override
  String get begrepen => 'Jag förstår';
  @override
  String get opslaan => 'Spara';
  @override
  String get annuleren => 'Avbryt';
  @override
  String get opbrengstBedankt => 'Sparat. Produktionsvakten håller koll.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'I dag' : 'I morgon';
    final dayLower = isToday ? 'i dag' : 'i morgon';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ${approxPercent(pct)} mindre på grund av värme på ditt balkongsolpaket (uppskattning).'
          : '$day ${approxPercent(pct)} mindre på grund av värme på ditt tak (uppskattning).',
      ExplanationKind.heavyClouds =>
        'Tjocka moln $dayLower: dina paneler levererar bara lite.',
      ExplanationKind.mixedClouds =>
        '$day troligen växlande molnighet: solen kommer och går.',
      ExplanationKind.evenGrey =>
        '$day troligen jämnt grått (dimma eller ett tunt molntäcke): dina paneler ger mindre hela dagen.',
      ExplanationKind.clearCool =>
        'Klart och tillräckligt svalt – de bästa förhållandena för dina paneler.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: klar himmel, men så här års står solen för lågt för ditt balkongsolpaket.'
          : '$day: klar himmel, men så här års står solen för lågt för ditt tak.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Soligt i dag' : 'Delvis sol i dag'}: $window';
  @override
  String get tikVoorPlan => ' Tryck för att se hela planen.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Soligt i morgon' : 'Delvis sol i morgon'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: ställ timern på $uren i kväll. Då är den klar i morgon runt kl. $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: ställ timern på $uren i kväll. Då startar den i morgon runt kl. $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: ställ sluttiden på kl. $tijd i kväll.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: sätt på den i morgon kl. $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: för långt fram för din timer. Ställ in den i morgon bitti.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: för långt fram för din timer. Ställ in den från kl. $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Lite sol i dag' : 'Lite sol i morgon';
  @override
  String get widgetOud => 'Öppna SunMoment för en ny plan';
  @override
  String widgetBijgewerkt(String tijd) => 'uppdaterad $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'uppdaterad ${weekdagLang(weekday)} kl. $tijd';
  @override
  String get widgetPinTitel => 'Lägg SunMoment på hemskärmen';
  @override
  String get widgetPinUitleg => 'Se dagens plan utan att öppna appen.';
  @override
  String get widgetPinKnop => 'Lägg till widget';
  @override
  String get nietNu => 'Inte nu';

  @override
  String get feedbackTitel => 'Feedback och hjälp';
  @override
  String get feedbackRij => 'Skicka ett meddelande till oss';
  @override
  String feedbackNaar(String email) => 'Vår e-postadress: $email';
  @override
  String get feedbackUitleg =>
      'Är något fel, eller har du en idé? Ditt meddelande skickas via din egen e-post- eller meddelandeapp. Skriv gärna på svenska.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Något är fel',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Idé',
    FeedbackKind.melding => 'Notisen kommer inte',
    FeedbackKind.anders => 'Något annat',
  };
  @override
  String get feedbackBericht => 'Ditt meddelande';
  @override
  String get feedbackTechInfo => 'Skicka med teknisk info';
  @override
  String get feedbackTechUitleg =>
      'Hjälper oss att lösa problem. Inget namn eller adress, men din plats och dina inställningar: nedan ser du exakt vad som skickas med. Din e-postapp skickar ändå med din e-postadress.';
  @override
  String get feedbackVersturen => 'Skicka';
  @override
  String get feedbackKopieer => 'Kopiera';
  @override
  String get feedbackGekopieerd =>
      'Kopierat. Klistra in det i ett mejl eller meddelande.';
  @override
  String get feedbackGeenApp =>
      'Det finns ingen app att skicka med. Texten har kopierats; klistra in den i ett mejl eller meddelande.';
  @override
  String get feedbackGeenAppVraag =>
      'Ingen app hittades att skicka med. Vill du kopiera texten och själv klistra in den i ett mejl eller meddelande?';
  @override
  String get techInfoKop => 'Teknisk info (du får gärna ta bort den)';
  @override
  String get beoordeel => 'Betygsätt SunMoment';
  @override
  String get checkTitel => 'Kontroll av notiser';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Notiser är på för SunMoment'
      : 'Notiser är avstängda för SunMoment';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'Kategorin ”$naam” är på'
      : 'Kategorin ”$naam” är avstängd i Android';
  @override
  String get checkBatterijOfStop =>
      "Batterisparläget kan stoppa notisen. Eller tvångsstoppade du SunMoment i telefonens inställningar? Då är de planerade notiserna borta tills du öppnar appen igen.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Batteri: obegränsat'
      : 'Batterisparläget kan blockera notisen';
  @override
  String checkGepland(bool ok) => ok
      ? 'Nästa morgonnotis är planerad'
      : 'Ingen morgonnotis planerad. Det är normalt vid lite sol, eller när det inte är en av dina soligaste dagar.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Appen har inte uppdaterats automatiskt än. Det sker inom ett dygn.'
      : 'Senast uppdaterad automatiskt: $tijd';
  @override
  String get openAppInstellingen => 'Öppna appinställningar';

  @override
  String weetjesTitel(Country c) => 'Bra att veta';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Sätt på apparaterna en i taget', 'Tvättmaskiner och diskmaskiner drar mest el medan de värmer upp. Sätter du på dem en i taget kan mer av det täckas av din solel.');
  static const _weetje2 = ('Hembatteri: räkna först', 'Ett batteri tar ofta många år att betala sig. Räkna med din egen förbrukning.');
  static const _weetje3 = ('Kör torktumlaren bara när någon är hemma', 'Säkerhetsexperter råder dig att inte köra torktumlaren när ingen är hemma. Sätt upp en brandvarnare i rummet där den står.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'Nettodebiteringen upphör på en gång den 1\u00A0januari 2027',
        'Den fasas inte ut långsamt. Därefter är el som du använder själv värd mycket mer än el som du skickar ut på nätet.',
      ),
      (
        'Ett fastprisavtal behåller oftast inte nettodebiteringen',
        'Från 2027 betalar du energiskatt och moms på all el från nätet, även med ett fastprisavtal. Bara om ditt avtal ordagrant lovar nettodebitering kan det vara annorlunda. Kontrollera ditt avtal.',
      ),
      (
        'Från 2027: egen användning är värd cirka 0,22⁠–⁠0,30 € per kWh',
        'Att skicka ut el på nätet ger netto nästan ingenting med de flesta fastprisavtal: 0 till 3 cent per kWh.',
      ),
      (
        'Stäng inte av dina paneler',
        'Med ett fastprisavtal lönar det sig inte. Bara med ett dynamiskt avtal kan det vara vettigt när priserna är negativa.',
      ),
      (
        'Ett hembatteri lönar sig oftast inte (än)',
        'Det håller ofta cirka 10 år, men det kan ta 15 år eller mer innan det har betalat sig. Det finns inget bidrag.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'Nätet är mest belastat 16:00–21:00',
        'Regeringen ber folk använda mindre el under de timmarna. Lampor, laptop, tv och matlagning är inget problem.',
      ),
      (
        'Paneler på taket: oftast inget bygglov',
        'Panelerna måste ha samma lutning som taket. Ibland behövs ändå lov, till exempel om den lokala planen inte tillåter det. Din kommun vet.',
      ),
      (
        'Anmäl dina solpaneler',
        'Det är lagkrav och görs via energieleveren.nl. Nätbolaget behöver den informationen.',
      ),
      (
        'Anmäl också ditt hembatteri',
        'Är ditt batteri anslutet till nätet och har en effekt på 0,8\u00A0kW eller mer? Registrera det då själv via energieleveren.nl.',
      ),
      (
        'Solpaneler på ditt hus: 0\u00A0% moms',
        'Även installationen är momsfri. Paneler med flera funktioner, som PVT-paneler, solfångare eller paneler i fönster, har däremot 21\u00A0% moms.',
      ),
      (
        'Moms på el du säljer: oftast inget att göra',
        'Den som säljer el till nätet räknas officiellt som momspliktig. Utan momsnummer och med högst 15\u00A0000 wattpeak paneler behöver du inte göra något.',
      ),
      (
        'Maj är den soligaste månaden',
        'I maj skiner solen i Nederländerna i genomsnitt 223 timmar, mer än någon annan månad.',
      ),
      (
        'I december tio gånger mindre sol än i juni',
        'Över ett helt dygn är solstrålningen i december bara en tiondel av den i juni. Dina paneler gör alltså mycket mindre el på vintern.',
      ),
      (
        'Västkusten får mest sol',
        'Även de västra Vadehavsöarna. Vid vind från havet gör det kalla havsvattnet att färre stackmoln bildas.',
      ),
      (
        'På sommaren är solen starkast runt halv två',
        'Inte vid tolv: i Nederländerna står solen högst runt halv två på sommaren. Då är den starkast.',
      ),
      (
        '2025 hade elen negativt pris i 581 timmar',
        'Det gällde elbörsen, ungefär 7\u00A0% av året. Orsaken: mer sol- och vindel än det behövdes, på soliga och blåsiga dagar på våren och sommaren.',
      ),
      (
        'Diskmaskin: välj eco-programmet',
        'Det tar längre tid men drar mer än 25\u00A0% mindre el än standardprogrammet. Att alltid köra den full i stället för till tre fjärdedelar sparar nästan 20\u00A0% till.',
      ),
    ],
    Country.be => const [
      (
        'Det ger lite att skicka ut el',
        'Du får bara några cent per kWh som du skickar ut på nätet. El från nätet kostar lätt 25 cent eller mer. Mest sparar du genom att använda din egen solel.',
      ),
      (
        'Effekttariff: undvik stora effekttoppar',
        'Nätbolaget mäter varje månad den kvart då du tar mest el från nätet. Du betalar efter medelvärdet av dessa månadstoppar över 12 månader, minst 2,5\u00A0kW. Sätt på apparaterna en i taget, inte samtidigt.',
      ),
      (
        'Billiga nättimmar från kl. 11:00 till 17:00',
        'Sedan 2026 har dag/natt-tariffen billiga timmar varje dag från kl. 11:00 till 17:00, utöver på natten. Det passar de soliga timmarna.',
      ),
      (
        'Äldre anläggningar: mätare som går baklänges till 2030',
        'Anläggningar på högst 10\u00A0kW från före 2024 behåller den till slutet av 2030, även med en digital mätare. För dem ger timing lite nu. Nyare eller större anläggningar har den inte.',
      ),
      (
        'Plug-in-solceller: håll dig under 800\u00A0W',
        'Under 800\u00A0W med en digital mätare behöver du inte anmäla dem. Med en gammal mätare måste du meddela Fluvius inom 30 dagar.',
      ),
      (
        'Se din förbrukning i Mijn Fluvius',
        'Med en digital mätare kan du där se per kvart vad du tar från nätet och vad du skickar ut.',
      ),
      (
        'Bryssel: nya nättariffer 2028 och 2030',
        'Från den 1 januari 2028 beror en del av nätavgiften på den effekt ditt hem har tillgång till, inte på när du använder el. Från den 1 januari 2030 finns tre block: topp 17:00\u2060–\u206022:00, dag 07:00\u2060–\u206017:00, natt 22:00\u2060–\u206007:00.',
      ),
      (
        'Exklusiv nattaxa upphör 1 januari 2028',
        'Då upphör den exklusiva nattaxan för varmvattenberedare och ackumulatorvärme helt, liksom signalen som slår på dem. Fram till dess slår nätet på en sådan beredare: den behöver ingen timer.',
      ),
      _weetje2,
      (
        'Kör torktumlaren när du är hemma',
        'Det råder räddningstjänsten till. Se till att ha en brandvarnare som fungerar.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'Juli är den soligaste månaden, inte juni',
        'I juni är dagarna längst, men i juli skiner solen mest i genomsnitt. Det mäter Belgiens meteorologiska institut (KMI) i Uccle.',
      ),
      (
        'Dynamiskt avtal: ett pris för varje kvart',
        'Med ett dynamiskt avtal ändras ditt elpris varje kvart. Morgondagens priser är kända en dag i förväg. Du behöver en digital mätare.',
      ),
      (
        'Varmvattenberedare med värmepump: varmvatten på solel',
        'En varmvattenberedare med värmepump drar mycket mindre el än en vanlig elberedare. Låt den värma vattnet när dina paneler ger el, runt mitt på dagen.',
      ),
      (
        'El du skickar ut räknas inte in i din topp',
        'För effekttariffen räknas bara den el du tar från nätet. Skickar dina paneler ut mycket el blir din topp inte högre.',
      ),
      (
        'Nätavgifter 2027: runt 498\u00A0€ om året',
        'År 2027 betalar ett genomsnittligt hushåll i Flandern runt 498\u00A0€ i nätavgifter för el, med moms. Det är 35\u00A0€ mer än 2026.',
      ),
      (
        'En digital mätare åt alla senast juli 2029',
        'Senast den 1\u00A0juli 2029 ska alla gamla mätare i Flandern vara utbytta mot en digital mätare.',
      ),
      (
        'Stroomvoorspeller visar sol och vind nära dig',
        'Den här webbplatsen från den flamländska regeringen uppskattar varje timme hur mycket el som kommer från sol och vind, även per kommun. Det finns också en prognos för i morgon.',
      ),
      (
        'Tarif Impact: tre priser per dag',
        'Med en digital mätare kan du be ditt elbolag om tarif Impact. Nätet kostar då minst från 01:00 till 07:00 och från 11:00 till 17:00, och mest från 17:00 till 22:00.',
      ),
      (
        'Även helgen har dyra timmar',
        'Sedan 2026 är helgen inte längre helt billig med dag/natt-tariffen. Även lördag och söndag kostar el mer från 07:00 till 11:00 och från 17:00 till 22:00.',
      ),
      (
        'Digital mätare: gratis, åt alla före slutet av 2029',
        'Det är gratis att byta en gammal mätare mot en digital. Senast den 31\u00A0december 2029 ska alla mätare i Vallonien vara digitala.',
      ),
      (
        'Bryssel: smart mätare på begäran, utan extra kostnad',
        'Alla hushåll i Bryssel kan be Sibelga sätta in en smart mätare utan extra kostnad. Du betalar bara för en ny anslutning eller en extra mätare.',
      ),
      (
        'Bryssel: hela helgen är lågpris',
        'Med en dag/natt-mätare i Bryssel betalar du det låga priset på natten, hela helgen och på helgdagar. Det höga priset gäller bara vardagar på dagtid.',
      ),
    ],
    Country.de => const [
      (
        'Det lönar sig mest att använda din egen el',
        'Nya små anläggningar får cirka 7,7 cent för varje kWh som skickas ut på nätet (2026). El från nätet kostar i genomsnitt cirka 37 cent. Så varje kWh som du använder själv är värd mycket mer.',
      ),
      (
        'Solarspitzengesetz: använd elen mitt på dagen',
        'Sedan den 25 februari 2025 får nya anläggningar utan smart mätare skicka ut högst 60\u00A0% av sin toppeffekt på nätet. Med en smart mätare får du ingen ersättning när spotpriserna är negativa.',
      ),
      (
        'Plug-in-solceller: el som du skickar ut ger nästan ingenting',
        'Plug-in-anläggningar får ha upp till 800\u00A0W växelriktare och 2\u00A0000\u00A0W paneler. Registrera dem i Marktstammdatenregister. El som går ut på nätet ersätts nästan aldrig.',
      ),
      _weetje1,
      (
        'Hembatteri: räkna först',
        'Ett batteri lönar sig inte för alla hem. Det beror på ditt elpris, din ersättning för överskottsel och hur mycket el du använder på kvällen.',
      ),
      (
        'Kör torktumlaren bara när någon är hemma',
        'Stiftung Warentest råder dig att inte köra torktumlaren utan tillsyn, till exempel när du är borta. Sätt upp en brandvarnare i rummet där den står.',
      ),
      (
        'Laddbox eller värmepump: nätet får strypa den',
        'Nätbolaget får strypa nya laddboxar, värmepumpar och hembatterier, men aldrig stänga av dem helt. En billigare nätavgift efter tid på dygnet får du bara med en av de apparaterna. Den gäller då för all el genom samma mätare.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Ingen moms på solpaneler och hembatteri',
        'Du betalar ingen moms på solpaneler på eller vid din bostad. Det gäller också växelriktaren, monteringen och ett hembatteri.',
      ),
      (
        'Hyresgäst eller bostadsrätt: du får be om balkongsolceller',
        'En hyresvärd måste i princip tillåta balkongsolceller; ett annat utseende räcker inte för att säga nej, beslutade den federala högsta domstolen. I en ägd lägenhet måste ägarna också tillåta det, men bestämmer hur.',
      ),
      (
        'Ingen inkomstskatt på din solel',
        'Det som solpaneler upp till 30\u00A0kWp på ett enfamiljshus tjänar är fritt från inkomstskatt. Det gäller också ersättningen för el du skickar ut på nätet.',
      ),
      (
        'Alla elbolag måste erbjuda ett dynamiskt pris',
        'Sedan 2025 måste alla elbolag erbjuda ett dynamiskt pris. Du behöver en smart mätare för det. Du får själv be om en; en engångsavgift på upp till 100\u00A0euro räknas som rimlig.',
      ),
      (
        'Spotpriset ändras varje kvart',
        'Sedan oktober 2025 har elbörsen ett pris för varje kvart. Bud för nästa dag måste vara inne senast 12:00, så på eftermiddagen är morgondagens priser kända.',
      ),
      (
        '573 timmar med negativt elpris',
        'Under 2025 var spotpriset på el negativt i 573 timmar, fler än 2024 (457 timmar). Med ett dynamiskt pris är sådana timmar den billigaste tiden att tvätta.',
      ),
      (
        'Mycket mindre sol på vintern',
        'I juni och juli faller i snitt över 160\u00A0kWh solljus på varje kvadratmeter, i december under 20\u00A0kWh. Dina paneler ger alltså mycket mindre på vintern.',
      ),
      (
        'Kalla, soliga dagar är bra för solpaneler',
        'Solpaneler fungerar effektivare när det är kallt. En klar, kall dag ger därför ganska mycket el.',
      ),
      (
        'En kort tvätt sparar ingen el',
        'Ett kort program sparar tid, inte energi. Temperaturen betyder mycket mer än längden. Välj Eco-programmet för vanlig tvätt.',
      ),
      (
        'Diskmaskin: skölj inte först',
        'En full diskmaskin på Eco-programmet drar mindre än disk för hand. Skölj inte disken först, särskilt inte i varmt vatten.',
      ),
      (
        '2025: rekordår för solel',
        'Under 2025 kom 16\u00A0% av all el som gjordes i Tyskland från solpaneler: 70,1\u00A0miljarder kWh. Det är mest under ett helt år sedan räkningen började 2018.',
      ),
      (
        'Dela din solel med andra',
        'Sedan 1\u00A0juni 2026 måste ditt nätbolag göra det möjligt att dela el från din anläggning med andra i sitt nätområde (energy sharing). Resten av sin el köper de fortfarande av ett elbolag.',
      ),
    ],
    Country.at => const [
      (
        'Att använda elen själv är oftast mer värt',
        'Många elbolag betalar bara cirka 2\u2060–\u20606 cent för varje kWh som du skickar ut (2026). OeMAG betalar marknadspriset, som fastställs på nytt varje månad. El från nätet kostar mycket mer.',
      ),
      (
        'Nya anläggningar: nätbolaget får begränsa till 70\u00A0%',
        'För nya eller utökade anläggningar får nätbolaget begränsa det du skickar ut till 70\u00A0% av panelernas effekt. Ett hem skickar då bara ut cirka 2\u00A0% mindre per år. Använd mer själv mitt på soliga dagar.',
      ),
      _weetje1,
      (
        'Hembatteri: räkna först',
        'Ett batteri tar ofta många år att betala sig. Vissa förbundsländer ger bidrag, till exempel Burgenland. Räkna med din egen förbrukning.',
      ),
      _weetje3,
      (
        'Sommar: billigare nät från 10:00 till 16:00',
        'Från 1 april till 30 september är nätavgiften per kWh 20\u00A0% lägre varje dag från 10:00 till 16:00 (2026). Tidsfönstret kommer tillbaka 2027. Du behöver en smart mätare som mäter din förbrukning varje kvart.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Dela solel utan att bilda en förening',
        'Med den nya ellagen (ElWG) får du också dela solel genom ett peer-to-peer-avtal. Du behöver inte längre bilda en förening. Priset kommer ni överens om själva, och det får vara gratis.',
      ),
      (
        'Energigemenskap: färre avgifter på delad el',
        'I en gemenskap för förnybar energi (EEG) betalar du ingen elskatt och inget bidrag till förnybar energi för delad el. I den lokala eller regionala zonen är även nätavgiften lägre.',
      ),
      (
        'En kort topp när du slår på räknas inte automatiskt',
        'För det nya priset på din högsta topp räknas medelvärdet för en hel kvart. Några minuter med hög effekt när du slår på en apparat gör inte i sig den kvarten dyr.',
      ),
      (
        'Från oktober 2027: billigare nät vinternätter',
        'Från den 1 oktober till den 31 mars blir nätavgiften lägre varje natt från 23:00 till 05:00, första gången i oktober 2027. Nätbolaget måste kunna läsa av din smarta mätare varje kvart.',
      ),
      (
        'Mätning varje kvart: ofta slår du på det själv',
        'För den billigare nätavgiften på sommaren behöver du en smart mätare som mäter varje kvart. Det kan du oftast slå på själv i kundportalen.',
      ),
      (
        'Ett dynamiskt avtal passar inte alla',
        'Med ett dynamiskt avtal ändras priset varje timme eller till och med varje kvart, och priserna får du veta först dagen innan. Använder du mest el tidigt på morgonen och på kvällen är ett fast pris troligen bättre, enligt ministeriet.',
      ),
      (
        'Socialtariff: 6 cent per kWh för energin',
        'Är du befriad från ORF-avgiften (inte som student) betalar du bara 6 cent per kWh för energin, för högst 2 900 kWh per år. Nät, skatter och avgifter tillkommer.',
      ),
      (
        'Värmepump: upp till 5 000 euro i bidrag 2027',
        'Byter du en olje-, gas- eller kolpanna eller elektriska ackumulatorkaminer mot en värmepump får du upp till 5 000 euro 2027, så länge pengarna räcker. Ansök innan du beställer något: tidigare arbete räknas inte.',
      ),
      (
        'Solen skiljer sig mycket mellan regioner',
        'I Neusiedl am See skiner solen i snitt cirka 2 100 timmar per år, i Krimml bara cirka 1 360 timmar. Hur mycket solel du gör beror alltså mycket på var du bor.',
      ),
      (
        'Cirka 11 GW solpaneler',
        'I slutet av 2025 hade Österrike cirka 11 GW solpaneler. Bara under 2025 tillkom cirka 1,8 GW.',
      ),
      (
        'Fler elbilar än bensin- och dieselbilar tillsammans',
        'I oktober 2026 registrerades 8 434 nya elbilar i Österrike. För andra månaden i rad var det fler än nya bensin- och dieselbilar tillsammans.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Plug-in-solceller: under 800\u00A0W',
        'Under 800 watt behöver du inget nätavtal. Meddela ditt nätbolag två veckor innan du slår på anläggningen.',
      ),
      (
        'Från 2027: din högsta kvart börjar räknas',
        'Från 2027 tar ditt nätbolag också betalt efter din högsta kvart under månaden. När det börjar skiljer sig mellan nätområden. Senast den 1 juli 2028 gäller det alla. Kör stora apparater efter varandra: då hålls toppen låg.',
      ),
    ],
    Country.ch => const [
      (
        'Egen användning ger cirka 15⁠–⁠20\u00A0Rp mer per kWh än att skicka ut elen',
        'År 2026 kostar el från nätet cirka 27,7 Rp per kWh (median). Solel som du skickar ut ger 6\u2060–\u206013 Rp, beroende på ditt elbolag.',
      ),
      (
        'Det lönar sig mest att använda din egen el',
        'Från 1 januari 2027 kostar el från nätet cirka 26,5 Rp per kWh (median). Solel som du skickar ut ger mycket mindre, så det sparar mest att använda den själv.',
      ),
      (
        "Många nätbolag: högst 70\u00A0% ut på nätet",
        "Många nätbolag (till exempel CKW och WWZ) låter nya anläggningar och anläggningar med ny växelriktare skicka ut högst 70\u00A0% av panelernas effekt. Sedan den 1 januari 2026 tillåter lagen att de på så sätt stryper högst 3\u00A0% av årsproduktionen. Använd mer själv mitt på soliga dagar.",
      ),
      (
        'Från 2027 kan ersättningen följa marknadspriset',
        'Från den 1 januari 2027 får ditt elbolag betala priset i det ögonblick du skickar ut elen. Mitt på soliga dagar är det priset ofta lågt. Små anläggningar behåller en lägsta nivå som står i lagen.',
      ),
      (
        'Kontrollera din tariff på natten och mitt på dagen',
        'Många elbolag tar bort den billiga nattariffen. Vissa gör i stället elen billigare mitt på dagen. Titta på ditt tariffblad innan du kör maskiner på natten.',
      ),
      (
        'Plug-in-solceller: upp till 600\u00A0W',
        'Små plug-in-solcellsanläggningar är tillåtna upp till 600 watt. Meddela ditt nätbolag innan du slår på dem.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Dela solel med grannar: 40\u00A0% lägre nätavgift",
        "Sedan den 1 januari 2026 får du bilda en lokal elgemenskap (LEG) med grannar i samma nätområde. För den delade solelen betalar du 40\u00A0% lägre nättariff, eller 20\u00A0% om elen måste gå via en transformator.",
      ),
      (
        "Små anläggningar: minst 6 Rp per kWh",
        "Anläggningar under 30 kW får enligt lag minst 6 Rp per kWh för solel som skickas ut. Är marknadspriset lägre betalar nätbolaget mellanskillnaden varje kvartal.",
      ),
      (
        "Branta paneler ger en bonus",
        "Lutar dina paneler minst 75 grader, till exempel på en fasad? Då ger Pronovo en bonus utöver engångsbidraget: 400 CHF per kW om de är inbyggda i fasaden, 200 CHF per kW om de sitter monterade på den.",
      ),
      (
        "Engångsbidrag från 2 kW",
        "Pronovos engångsbidrag gäller bara anläggningar på minst 2 kW på en fast plats. En liten plug-in-panel räknas inte.",
      ),
      (
        "2027: energi och nät kostar nästan lika mycket",
        "År 2027 betalar ett vanligt hushåll cirka 11,35 Rp per kWh för själva energin och 10,94 Rp för nätet (median). Din kommuns pris finns på strompreis.elcom.admin.ch.",
      ),
      (
        "Dynamiska nättariffer är nu tillåtna",
        "Sedan 2026 får ditt nätbolag ta ut en dynamisk nättariff som belönar förbrukning när nätet är lugnt. Är det standardtariffen måste det också erbjuda en tariff utan dynamisk del.",
      ),
      (
        "Tvättmaskin: cirka 10\u00A0% av din el",
        "En tvättmaskin använder i snitt cirka 10\u00A0% av ett hushålls el. Välj sparprogrammet på 20\u2060–\u206030 grader: det tar längre tid, men snabbprogrammet drar mycket mer el och vatten.",
      ),
      (
        "Diskmaskinen slår handdisk",
        "En modern diskmaskin använder hälften så mycket vatten och en fjärdedel mindre el som att diska samma disk för hand. Starta den först när den är full och skölj inte först.",
      ),
      (
        "Solel täcker nästan 14\u00A0% av förbrukningen",
        "År 2025 gav solpaneler i Schweiz 7948 GWh el. Det är 13,7\u00A0% av all el som landet använde det året.",
      ),
      (
        "I april var solel bara värd 2,3 Rp",
        "I april 2026 var solel i snitt bara värd 2,3 Rp per kWh på marknaden (utan moms). El från nätet kostar över tio gånger så mycket. Egen användning lönar sig alltså extra på våren.",
      ),
      (
        "Se hur mycket sol ditt tak får",
        "På sonnendach.ch visar förbundsregeringen för varje tak hur mycket el och värme det kan ge. Det finns också en version för fasader.",
      ),
      (
        "En bil står still 23 timmar om dygnet",
        "Enligt EnergieSchweiz står en personbil i snitt still 23 timmar om dygnet. Det finns alltså ofta tid att ladda en elbil medan solen skiner.",
      ),
    ],
    Country.li => const [
      (
        'Fråga vad du får för el som du skickar ut',
        'Jämför det du får för el som du skickar ut med ditt elpris. Kostar el från nätet mer sparar du mest genom att använda den själv.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'Från 2027: din högsta kvart räknas',
        'Från den 1 januari 2027 tar Liechtensteinische Kraftwerke (LKW) 2,10 CHF per kW för din högsta kvart i månaden, plus 2,10 Rp per kWh från 17:00 till 22:00. Sätt på apparaterna en i taget.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Inmatning: börspriset för varje kvart',
        'Med LKW:s marknadsprisersättning får el du matar in börspriset för varje kvart, men aldrig mindre än noll. Soliga eftermiddagar är priset ofta lågt: då lönar det sig mest att använda elen själv.',
      ),
      (
        '303 timmar med pris under noll',
        'Under 2025 var priset på elbörsen under noll i 303 timmar. Med så många solpaneler händer det allt oftare. Lägst var det den 11 maj mellan 13:00 och 14:00.',
      ),
      (
        'Nätet kostar mindre på sommaren',
        'Under 2027 kostar nätet hos LKW 6,70 Rp per kWh från 1 april till 30 september. Från oktober till mars är det 8,80 Rp per kWh (utan moms).',
      ),
      (
        'LKWfree: från 2027 ett pris per kvart',
        'Från 2027 följer det dynamiska priset LKWfree börspriset för varje kvart, plus 1,40 Rp per kWh. Morgondagens priser ser du en dag i förväg.',
      ),
      (
        'Annat elavtal? Bara från 1 januari eller 1 juli',
        'Hos LKW kan du bara byta tariff från 1 januari eller 1 juli. Meddela två månader i förväg: för 1 juli alltså senast i slutet av april.',
      ),
      (
        'Solpaneler: 650 CHF per kWp från staten',
        'På ett befintligt tak ger staten 650 CHF per kWp, alltså 6 500 CHF för 10 kWp. Kommunen lägger oftast till upp till samma belopp. Fråga din kommun.',
      ),
      (
        'Bidrag? Först beskedet, sedan start',
        'Börja med solpaneler eller värmepump först när bidraget är beviljat. Börjar du tidigare förlorar du rätten till bidraget.',
      ),
      (
        'Värmepumpsberedare: 750 CHF i bidrag',
        'För en varmvattenberedare med värmepump ger staten 750 CHF. Bidrag ges till en beredare per bostad.',
      ),
      (
        'Var tredje byggnad gör solel',
        'I slutet av 2025 hade Liechtenstein 3 852 solcellsanläggningar med totalt 87,1 MWp. Så ungefär en tredjedel av alla byggnader gör egen solel.',
      ),
      (
        'Tvätta på 20 grader',
        'Tvätt som inte är så smutsig blir ren på 20 grader, säger LKW. Det sparar upp till 70\u00A0% energi jämfört med tvätt på 60 grader.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Plug-in-solceller: upp till 600\u00A0W',
        'Små plug-in-solcellsanläggningar är tillåtna upp till 600 watt. Anmäl din anläggning till LKW. LKW anpassar din mätare gratis.',
      ),
    ],
    Country.lu => const [
      (
        'Skicka ut eller använda själv?',
        'Kontrollera vad du får för el som du skickar ut och jämför det med ditt elpris. Kostar el från nätet mer lönar det sig mest att använda den själv.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Fast ersättning för anläggningar från 2027',
        'Börjar din anläggning på upp till 10 kWp leverera el till nätet 2027 är den fasta ersättningen 0,1293 euro per kWh. Från 10 till 30 kWp är den 0,1215 euro.',
      ),
      (
        'Klimabonus eller fast ersättning',
        'Får du Klimabonus för nya solpaneler avstår du från en fast ersättning för el som du skickar ut på nätet. Ditt överskott får du ändå sälja till marknadspris.',
      ),
      (
        'Klimabonus direkt på fakturan',
        'Från den 1 januari 2027 kan Klimabonus för nya solpaneler, med eller utan batteri, dras av direkt på fakturan. Företaget måste ge dig hela beloppet som rabatt.',
      ),
      (
        'Hembatteri: upp till 2\u00A0250 euro i Klimabonus',
        'För ett hembatteri till dina solpaneler får du Klimabonus. Batteriet måste vara på minst 2 kWh; från 9 kWh får du det högsta beloppet, 2\u00A0250 euro.',
      ),
      (
        'Värmepump: högre Klimabonus till slutet av juni 2027',
        'Beställer du en värmepump till en befintlig bostad senast den 30 juni 2027 är Klimabonus högre. Fakturan måste då vara utfärdad senast den 31 december 2028.',
      ),
      (
        'Din smarta mätare mäter varje kvart',
        'Smarty-mätaren från Creos sparar din elförbrukning varje kvart. Mätaren har ett uttag för en separat skärm eller ett smart hem-system.',
      ),
      (
        'Juli: sex gånger så mycket sol som december',
        'Enligt MeteoLux skiner solen i genomsnitt ungefär sex gånger så länge i juli som i december. Dina paneler ger alltså mycket mindre el på vintern.',
      ),
      (
        'Solen är den största elkällan',
        'År 2025 kom 34\u00A0% av elen som producerades i Luxemburg från solen. För första gången gick sol därmed om vind.',
      ),
      (
        'Äldre anläggning? Byt gratis till egen användning',
        'Skickar din äldre anläggning all el ut på nätet? Du kan byta till att använda den själv utan extra kostnad. Kontakta ditt nätbolag för det.',
      ),
      (
        'Torktumlare: välj stryktorrt',
        'Programmet stryktorrt använder mindre energi än skåptorrt. Ännu bättre: häng tvätten ute och centrifugera den ordentligt först.',
      ),
      (
        'Elrabatt även 2027',
        'Regeringen har kommit överens om att fortsätta betala 4 cent per kWh (inkl. moms) av ditt elpris 2027. Det gäller hushåll som använder under 25\u00A0000 kWh per år.',
      ),
      (
        'Nätkostnader: håll koll på din effekt',
        'Sedan den 1 januari 2025 har varje hushåll en referenseffekt. Använder du mer el samtidigt kostar den extra delen mer per kWh. För de flesta hushåll gör det liten skillnad just nu. Det hjälper att köra apparater efter varandra.',
      ),
    ],
    Country.gb => const [
      (
        'Din egen solel är värd mer än export',
        'Varje enhet (kWh) som du använder själv sparar cirka 33p med pristaket för januari\u2060–\u2060mars 2027. De flesta exporttariffer betalar mellan 3p och 15p per enhet.',
      ),
      (
        'Kontrollera vad din exporttariff betalar',
        'Stora elbolag måste betala dig mer än 0p för varje enhet som du skickar ut. Vissa betalar bara cirka 3p; tariffer för deras egna kunder betalar ofta 12p till 15p. Den som köper din el behöver inte vara ditt elbolag.',
      ),
      (
        'Gammal Feed-in Tariff? Varje enhet du använder räknas',
        'Med en gammal Feed-in Tariff och ingen exportmätare räknas din export oftast som hälften av vad dina paneler producerar. Att använda mer hemma sänker inte den ersättningen.',
      ),
      (
        'Plug-in-solceller är tillåtna sedan den 27\u00A0augusti 2026',
        'I England, Skottland och Wales får du använda ett godkänt plug-in-paket på upp till 800\u00A0W per bostad. Köp ett komplett paket. Det är ännu inte tillåtet i Nordirland.',
      ),
      (
        'Ingen moms på el till den 31\u00A0mars 2027',
        'Det är ingen moms på hushållsel från den 1 oktober 2026 till den 31 mars 2027. Solpaneler och batterier som en installatör sätter upp har också 0\u00A0% moms fram till dess.',
      ),
      (
        'Nordirland: det lönar sig mest att använda elen själv',
        'Power NI tar cirka 34p per enhet inkl. moms sedan juli 2026. För export betalar bolaget 11,88p per enhet från den 1 oktober 2026 till den 30 september 2027, utbetalt en gång per år.',
      ),
      (
        'Elbil: laddboxen kan starta senare',
        'Nya laddboxar hemma undviker som standard de mest belastade timmarna på vardagar. Det kan du ändra. De får också starta upp till en halvtimme senare än inställt. Laddningen kan alltså börja efter den visade tiden.',
      ),
      (
        'Kör torktumlaren bara när någon är hemma',
        'Räddningstjänsten i Cornwall råder dig att aldrig låta tvättmaskin eller torktumlare gå på natten eller utan tillsyn. Brandkåren i London råder dig att rengöra torktumlarens filter efter varje körning.',
      ),
      (
        'Torktumlare med värmepump? Kolla återkallelsen',
        'Londons brandkår ber folk sluta använda vissa torktumlare med värmepump från Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona och Montpellier. Kolla din och låt åtgärda den.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: billiga timmar är oftast på natten',
        'Med Economy 7 får du sju billigare timmar varje natt, oftast från 00:00 till 07:00. De exakta timmarna beror på ditt elbolag och din mätare. Titta på din faktura.',
      ),
      (
        'El är dyrast tidigt på kvällen',
        'På grossistmarknaden är el oftast dyrast under kvällstoppen och billigast på natten. Ofgem anger 16:00 till 19:00 som kvällstopp.',
      ),
      (
        'Få betalt för att använda mindre el när det är trångt',
        'Med Demand Flexibility Service från NESO, som driver elsystemet, kan ditt elbolag belöna dig när du använder mindre el vid hög belastning. Du behöver en smart mätare. Att hoppa över kostar inget.',
      ),
      (
        'Hur ren är din el? Se dagar framåt',
        'NESO förutspår för varje region i Storbritannien hur ren elen är, mer än fyra dagar framåt, på carbonintensity.org.uk. Kör dina maskiner när elen är renast.',
      ),
      (
        'Fördröjd start: högst en dag framåt',
        'Enligt lag går fördröjd start på en ny tvättmaskin, kombinerad tvätt-tork eller diskmaskin inte att ställa mer än en dag framåt. Ställ alltså in den tidigast dagen före de soliga timmarna.',
      ),
      (
        'Plug-in-solceller i England: inte på trä',
        'Utan bygglov får ett plug-in-paket med solceller i England inte sitta på en trävägg, träbalkong, ett staket eller en grind av trä, eller på träpanel. Välj en plats som inte är av trä.',
      ),
      (
        'Ingen inkomstskatt på solel du säljer',
        'Du betalar ingen inkomstskatt på el som du säljer från solpaneler vid ditt hem. Villkoret: du tänker inte producera mycket mer el än ditt hem använder.',
      ),
      (
        'Shetland: maj är soligare än juni',
        'I Lerwick på Shetland skiner solen i genomsnitt cirka 192 timmar i maj, mer än i juni (148 timmar). I december är det bara cirka 21 timmar.',
      ),
      (
        'Nordirland: Economy 7 följer klockan',
        'Hos Power NI ligger de sju billiga timmarna från 01:00 till 08:00 på vintertid och från 02:00 till 09:00 på sommartid. De flyttas när klockan ställs om.',
      ),
      (
        'Nordirland: maj är den soligaste månaden',
        'I Nordirland skiner solen mest i maj och minst i december. Juli och augusti har ofta mindre sol än man tror, med mer moln och västlig vind.',
      ),
    ],
    Country.fr => const [
      (
        'Din egen solel är värd cirka 0,19\u00A0€ per kWh',
        'El från nätet kostar cirka 0,20 € per kWh (tarif Bleu Base sedan den 1 augusti 2026). Nya anläggningar (från den 5 juni 2026) får bara 0,011 € för varje kWh som skickas ut på nätet.',
      ),
      (
        'Ingen solbonus längre för nya anläggningar',
        'Sedan den 5 juni 2026 får nya anläggningar inte längre ”prime à l’autoconsommation”, och ersättningen för överskottsel sjönk till 0,011 € per kWh. Äldre avtal behåller sin ersättning i 20 år.',
      ),
      (
        'De billiga timmarna flyttar till eftermiddagen',
        'Enedis flyttar en del av ”heures creuses” till eftermiddagen, beroende på årstid. Kontrollera din faktura: dina timmar kan ha ändrats.',
      ),
      (
        'Plug-in-solcellspaket: meddela Enedis först',
        'Ett plug-and-play-solcellspaket måste anmälas till Enedis med det kostnadsfria CACSI-avtalet. El som paketet skickar ut på nätet ersätts inte. Kör därför dina maskiner medan paketet producerar.',
      ),
      (
        'Tempo: använd din solel de röda dagarna',
        'Med Tempo-alternativet kostar el under topptimmarna de 22 röda dagarna mer än 0,70 € per kWh. Kör dina maskiner på solel en röd dag, eller vänta på en blå dag.',
      ),
      (
        'Kör torktumlaren bara när du är hemma',
        'En brandman råder dig att inte köra torktumlaren när du är borta eller sover. Rengör luddfiltret efter varje användning. Alla hem måste ha en brandvarnare.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Solpaneler på taket? Först till kommunen',
        'För solpaneler på ett tak lämnar du först in en ”déclaration préalable” till mairie. När ärendet är komplett har kommunen 1 månad på sig att svara. Inget svar i tid betyder oftast ja.',
      ),
      (
        '5,5\u00A0% moms på små solcellsanläggningar',
        'Paneler på upp till 9 kW på en bostad har 5,5\u00A0% moms i stället för 20\u00A0%. Installatören måste vara certifierad och elen ska användas på plats. Ett hembatteri ingår inte.',
      ),
      (
        'Upp till 3 kWp: ingen skatt på såld el',
        'Pengar för el från en anläggning på upp till 3 kWp är fria från inkomstskatt och sociala avgifter. Det gäller vid försäljning av allt eller bara överskottet, om anläggningen inte används i arbetet.',
      ),
      (
        'Tempo: morgondagens färg kl. 10:30',
        'RTE publicerar varje dag kl. 10:30 Tempo-färgen för nästa dag. Då vet du i tid om tvättmaskinen ska gå i dag eller i morgon.',
      ),
      (
        '24 och 31 december är aldrig röda',
        'Sedan den 1 november 2026 kan 24 och 31 december inte längre vara röda Tempo-dagar. De kan fortfarande vara blå eller vita.',
      ),
      (
        'Alltid minst 5 billiga timmar på natten',
        'Även med billiga timmar på eftermiddagen behåller du minst 5 billiga timmar i rad på natten, mellan 23:00 och 07:00.',
      ),
      (
        'Varmvattenberedare med timer? Ställ om den själv',
        'En beredare som är kopplad till elmätaren följer de nya billiga timmarna av sig själv. Använder du en manuell timer, kom ihåg att ändra den när dina timmar ändras.',
      ),
      (
        'Det reglerade priset ändras i februari och augusti',
        'Tarif Bleu ändras två gånger om året, i februari och i augusti. Kolla då om det fortfarande sparar lika mycket att flytta användningen.',
      ),
      (
        'Mitt på dagen kostar el ibland mindre än inget',
        'År 2025 var grossistpriset negativt i 513 timmar, mest runt mitt på dagen från april till augusti. Med ett fast pris syns det inte på din räkning.',
      ),
      (
        'Södern får nästan dubbelt så mycket sol',
        'Brest och Rouen får cirka 1 500 soltimmar per år, Marseille cirka 2 800. Ju längre söderut du bor, desto mer el gör dina paneler.',
      ),
      (
        'EcoWatt: väderprognosen för el',
        'EcoWatt från RTE och ADEME visar hur ansträngt elnätet är. Grönt: inget larm. Orange: nätet är ansträngt. Rött: mycket ansträngt, och utan lägre användning blir det avbrott.',
      ),
      (
        'Hembatteri: sällan lönsamt i Frankrike',
        'Enligt photovoltaique.info lönar sig ett batteri för din egen solel sällan i Frankrike, eftersom det kostar mycket. Kör hellre maskinerna när solen skiner.',
      ),
    ],
    Country.dk => const [
      (
        'Det är fortfarande bättre att använda din solel än att sälja den',
        'Överskott ersätts med timpriset på elmarknaden, på våren mitt på dagen ofta bara cirka 20 øre per kWh. Att köpa el kostar mycket mer, eftersom nätavgift och moms tillkommer.',
      ),
      (
        'Undvik kl. 17\u2060–\u206021 på vintern',
        'Från den 1 oktober till den 31 mars tar de flesta nätbolag sin högsta tariff från kl. 17:00 till 21:00. Hos Radius är det vintern 2026\u2060–\u206027 cirka 100 øre per kWh mot cirka 11 øre på natten.',
      ),
      (
        'Elskatten är nästan noll 2026 och 2027',
        'Elafgift är cirka 1 øre per kWh från den 1 januari 2026 till den 31 december 2027. Tidigare var den cirka 90 øre. Elen är billigare, så det sparar lite mindre att flytta förbrukningen till solen.',
      ),
      (
        'Plug-in-solceller: inte i ett vanligt eluttag',
        'I Danmark får solpaneler inte anslutas med en vanlig stickpropp i ett eluttag. Plug-in-solceller är bara tillåtna när en behörig elektriker ansluter dem som en vanlig anläggning.',
      ),
      (
        'Torktumlare: brandvarnare och rent filter',
        'Enligt Bolius kan en brandvarnare som fungerar rädda liv vid brand: testa den regelbundet. Rengör torktumlarens luddfilter efter varje körning.',
      ),
      (
        'Nättariffen ändras under dygnet',
        'Forbrugerrådet Tænk: med fast eller rörligt elpris ändras nättariffen ändå under dygnet. På vintern är den oftast högst kl. 17:00 till 21:00. Flytta det du kan till de billigaste timmarna.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Stäng inte av frysen under dyra timmar',
        'Danska Energistyrelsen säger: stäng inte av frysen för att spara några kronor. Maten håller sämre, och sedan drar frysen mer el för att bli kall igen.',
      ),
      (
        'Ett långt eco-program drar mindre',
        'Enligt Sparenergi drar ett kort diskprogram ofta mer energi än ett långt eco-program. Välj eco och låt det gå i lugn och ro medan solen skiner.',
      ),
      (
        'Fördröjd start kostar nästan ingenting',
        'Enligt Sparenergi drar en tvättmaskin som väntar på starttiden bara några watt. Att starta senare lönar sig även med fast kWh-pris: överföringen av el är billigare på natten.',
      ),
      (
        'Mest sol runt Kattegatt och på Bornholm',
        'I Danmark skiner solen i snitt cirka 1\u00A0669 timmar per år (1991–2020). Kattegattregionen och Bornholm får mest sol, mellersta Jylland minst.',
      ),
      (
        'Fem gånger mer sol i juni än i december',
        'Normalt skiner solen cirka 227 timmar i juni och bara cirka 43 timmar i december (DMI, 1991–2020). På vintern ger solpanelerna alltså mycket mindre el.',
      ),
      (
        'Panelerna fungerar även utan synlig sol',
        'Danmark är inte landet med flest soltimmar. Ändå fungerar solenergi bra där, säger Energistyrelsen: solen behöver inte synas för att panelerna ska ge el.',
      ),
      (
        'Världens första havsbaserade vindkraftpark',
        'Världens första havsbaserade vindkraftpark är dansk: Vindeby utanför Lolland, från 1991. I dag kommer över 40\u00A0% av den danska elen från vindkraft.',
      ),
      (
        'Cirka 175\u00A0000 solcellsanläggningar',
        'Den 30 september 2026 fanns det i Danmark 175\u00A0455 nätanslutna solcellsanläggningar, totalt cirka 5\u00A0468\u00A0MW.',
      ),
      (
        'Var fjärde bil är en elbil',
        'I slutet av oktober 2026 fanns det 741\u00A0200 elbilar i Danmark: 24,9\u00A0% av alla personbilar. Nästan 9 av 10 ägs av hushåll.',
      ),
      (
        'Elbil i ett vanligt uttag: högst 6\u00A0A',
        'Ett vanligt danskt uttag klarar bara 6\u00A0A under lång tid, säger Sikkerhedsstyrelsen. Bättre: en laddgrupp med egen jordfelsbrytare, dragen av en behörig elinstallatör (Bolius).',
      ),
      (
        'Avdrag för montering av solpaneler eller värmepump',
        'Arbetskostnaden för solpaneler (även med batteri) eller värmepump ger håndværkerfradrag: upp till 9\u00A0200\u00A0DKK per person 2027 (9\u00A0000\u00A0DKK 2026). Material räknas inte, och betala inte kontant.',
      ),
      (
        'Sälja solel: skattefritt upp till 7\u00A0000\u00A0DKK',
        'El som du använder själv är skattefri. Säljer du för mer än 7\u00A0000\u00A0DKK om året räknas oftast 60\u00A0% av beloppet över det som inkomst (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Det lönar sig ofta bäst att använda din egen solel',
        'Se vad du får för el som du säljer och vad du betalar för el från nätet. Kostar det mer att köpa? Använd då din egen el när solen skiner.',
      ),
      (
        'Reglerna skiljer sig mellan länder',
        'Nettodebitering, ersättning för överskottsel, plug-in-solceller och nätavgifter skiljer sig mellan länder och ibland mellan regioner. Fråga ditt nätbolag eller elbolag vad som gäller för dig.',
      ),
      (
        'Plug-in-solceller: kontrollera reglerna först',
        'I vissa länder får du sätta små paneler i ett eluttag. I andra får bara en elektriker ansluta dem.',
      ),
      (
        'Torktumlare: bara när du är hemma',
        'Kör torktumlaren bara när du är hemma och vaken. Rengör luddfiltret efter varje användning. Se till att ha en brandvarnare som fungerar.',
      ),
      (
        'Väderprognosen kan vara mindre exakt här',
        'Här kommer prognosen från en vädermodell, inte från mätningar i närheten. Ett moln kan komma tidigare eller senare än modellen visar. Titta också själv på himlen.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Södra halvklotet: sommar kring december',
        'Bor du söder om ekvatorn? Då är det sommar kring december och vinter kring juni. De soligaste månaderna infaller där kring nyår.',
      ),
      (
        'I januari är jorden närmast solen',
        'Ändå är det vinter i norr då. Årstiderna beror på jordens lutning, inte på avståndet till solen.',
      ),
      (
        'Solens middag flyttar sig under året',
        'Ögonblicket när solen står som högst kallas sann middag. Det flyttar sig under året, så det infaller inte på samma klockslag varje dag.',
      ),
      (
        'Solpaneler gillar kyla',
        'Solceller fungerar oftast bäst vid låga temperaturer. En solig, sval dag är alltså bra för dina paneler.',
      ),
      (
        'Tvätt: det mesta av energin värmer vatten',
        'Ungefär 90\u00A0% av energin i en tvättmaskin går till att värma vatten. En kallare tvätt drar mycket mindre el.',
      ),
      (
        'Diskmaskin: kör den full, skölj inte först',
        'En diskmaskin drar ungefär lika mycket el och vatten halvfull som full. Att skölja först kostar extra vatten och energi: skrapa bara av resterna.',
      ),
      (
        'Värmepumpstorktumlare: mycket mindre el',
        'En värmepumpstorktumlare drar runt 70\u00A0% mindre energi än en vanlig torktumlare.',
      ),
      (
        'Den första användbara solcellen är från 1954',
        'Forskare på Bell Telephone i USA gjorde 1954 den första solcellen som verkligen gick att använda. Dina paneler bygger vidare på den.',
      ),
      (
        'År 2025 gick solen förbi vinden',
        'År 2025 gjorde solpaneler för första gången mer el än vindkraftverk i världen: 2\u00A0778 TWh, 30\u00A0% mer än 2024.',
      ),
      (
        'Nästan överallt 3 till 5 kWh om dagen',
        '93\u00A0% av alla människor bor i ett land där 1 kWp solpaneler ger 3 till 5 kWh om dagen i snitt. I soliga länder varierar produktionen ofta lite under året.',
      ),
      (
        'Spanien: hela helgen är lågpris',
        'Med den spanska tariffen 2.0TD är lördag, söndag och nationella helgdagar med fast datum lågpristid hela dagen. På vardagar är el dyrast från 10:00 till 14:00 och från 18:00 till 22:00 (Ceuta och Melilla: en timme senare).',
      ),
      (
        'Ontario: mycket billig el på natten',
        'Med tariffen Ultra-Low Overnight i Ontario (Kanada) kostar el 3,7 cent per kWh varje natt från 23:00 till 07:00. På vardagar från 16:00 till 21:00 kostar den 37,7 cent. Priser i kanadensiska cent, fastställda av OEB från 1 november 2026.',
      ),
      (
        'USA: inget skatteavdrag längre för solpaneler',
        'I USA gäller det federala skatteavdraget på 30\u00A0% inte för solpaneler eller hembatterier som tagits i bruk efter den 31 december 2025.',
      ),
      (
        'Total solförmörkelse den 2 augusti 2027',
        'Den 2 augusti 2027 är solen helt täckt i upp till 6 minuter och 23 sekunder, bland annat i Marocko, Spanien, Egypten och Saudiarabien. Dina paneler gör då en stund mycket mindre el.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'Kommer inte notisen?';
  @override
  String get hulpIntro =>
      'Android begränsar appar som du inte har öppnat på ett tag. '
      'Så fortsätter notiserna att komma:';
  @override
  String get hulpAlleTelefoons => 'Alla telefoner';
  @override
  List<String> get hulpAlleStappen => const [
    'Öppna SunMoment då och då – då förblir appen ”aktiv” för Android.',
    'Inställningar → Appar → SunMoment → Batteri → välj ”Obegränsad”, eller stäng av ”Pausa appaktivitet om den inte används”.',
    'Kontrollera att notiser är på: Inställningar → Appar → SunMoment → Aviseringar.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Inställningar → Batteri → Gränser för bakgrundsanvändning → ta bort SunMoment från ”Appar i viloläge” och ”Appar i djupt viloläge”.',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Inställningar → Appar → SunMoment → Batterisparläge → ”Inga begränsningar”.',
    'Slå på ”Autostart” för SunMoment.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Inställningar → Batteri → Avancerat → stäng av optimering för SunMoment.',
    'Slå på ”Autostart” för SunMoment.',
  ];
  @override
  String get hulpSlot =>
      'Kommer notisen fortfarande inte? Öppna då appen själv: du ser alltid den senaste planen.';
  @override
  String get grpPlaats => 'Ort';
  @override
  String get grpDak => "Paneler och batteri";
  @override
  String get grpApparaten => 'Apparater';
  @override
  String get grpHulp => 'Hjälp och info';
  @override
  String get gekochtKort => 'Köpt';
  @override
  String get gratisHierKort => 'Gratis på den här telefonen';
  @override
  String get gratisHier =>
      'Google Play kan inte sälja den här appen på din telefon. Därför är allt gratis här.';
  @override
  String get geenApparatenKort => 'Inga apparater än';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Av'
          : [
              if (ochtend != null) 'morgon $ochtend',
              if (avond != null) 'kväll $avond',
            ].join(' · ');
  @override
  String get nuLabel => 'nu';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'sol',
        DayVerdict.wisselend => 'delvis sol',
        DayVerdict.weinigZon => 'lite sol',
      };
  @override
  String get programmaDuurVraag =>
      'Hur lång tid tar programmet som du brukar välja? (står i displayen)';
  @override
  String get programmaDuurEco =>
      'Ett eco-program tar ofta 3 till 4\u00A0timmar.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'Ingen solig tid kvar ${isToday ? 'i dag' : 'i morgon'} för: $names.';
  @override
  String get timerStapVraag => "Vilka steg går din timer i?";
  @override
  String timerStapHint(String uur) =>
      "Först halva timmar och sedan hela? Välj då ”$uur”.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Över $grens går den här maskinens timer i hela timmar. Välj ”$uur” för stegen.";
  @override
  String timerMerkStapVan(String uren) =>
      "Den här maskinens timer går i steg om $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Hur långt fram det går beror på modellen.";
  @override
  String get timerLetOpKop =>
      "Gör maskinen något annat?";
  @override
  String get timerLetOpStart =>
      "Räknar den inte ner? Kontrollera att luckan är ordentligt stängd och att du har tryckt på start.";
  @override
  String get timerLetOpMeteen =>
      "Startar den direkt? Då är tiden du valde kortare än programmet. Välj en längre tid.";
  @override
  String get timerLetOpUit =>
      "Har du stängt av den, eller blev det strömavbrott? Då är timern ofta borta. Ställ in den igen.";
  @override
  String get timerLetOpSlot =>
      "Händer inget när du trycker? Barnlåset kan vara på. Ofta stänger du av det genom att hålla in knappen med låset några sekunder.";
  @override
  String get timerLetOpWasmiddel =>
      "Måste tvätten vänta länge? Använd hellre pulver än flytande tvättmedel.";
  @override
  String get accuVeilig =>
      "Ladda batteriet till en cykel, elsparkcykel eller moped bara när du är hemma och vaken. Dra ut kontakten när det är fullt.";
  @override
  String get voorbeeldAirco =>
      "Portabel AC";
  @override
  String get voorbeeldBroodbakmachine =>
      "Bakmaskin";
  @override
  String get voorbeeldStep =>
      "Elsparkcykel";
  @override
  String get voorbeeldScooter =>
      "Elmoped";
  @override
  String get voorbeeldSlowcooker =>
      "Slow cooker";
  @override
  String get voorbeeldWasDroog =>
      "Tvätt-torkmaskin";
  @override
  String get timerMerkStopUit =>
      "Vill du avbryta? Stäng av maskinen.";
  @override
  String get timerMerkStopNul =>
      "Vill du avbryta? Tryck på timerknappen tills ingen tid visas.";
  @override
  String get timerMerkStopPauze =>
      "Vill du avbryta? Tryck först på start/paus och ställ sedan tiden på noll.";
  @override
  String get timerMerkStopStart =>
      "Vill du avbryta? Håll startknappen intryckt några sekunder.";
  @override
  String get timerMerkStopTimer =>
      "Vill du avbryta? Håll timerknappen intryckt några sekunder.";
  @override
  String get timerMerkStopProgramma =>
      "Vill du avbryta? Välj ett annat program.";
  @override
  String get timerMerkStopMeteen =>
      "Om du sedan trycker på timerknappen en gång till startar programmet direkt.";
  @override
  String get timerMerkStroomWeg =>
      "Blev det strömavbrott, eller drogs kontakten ut? Då är timern borta. Ställ in den igen.";
  @override
  String get timerMerkStroomKlok =>
      "Blev det strömavbrott? Ställ klockan och timern på nytt.";
  @override
  String get timerMerkStroomBlijft =>
      "Klockan går vidare vid strömavbrott.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Sätt inte ett tidur eller någon annan brytare mellan uttaget och maskinen. Bruksanvisningen förbjuder det.";
  @override
  String get timerMerkTeKort =>
      "Är tiden kortare än programmet? Då startar den direkt.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: får inte plats i soltimmarna med timersteg om $stap. Du kan slå på själv kl. $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Du väljer bara en starttid på klockan. Ta den från appen.";
  @override
  String get timerMerkVensterUren =>
      "Du väljer en starttid på klockan och sedan ett antal timmar. Räkna timmarna från start till slut i appen.";
  @override
  String get timerMerkStopKnop =>
      "Vill du avbryta? Tryck på timerknappen en gång till.";
  @override
  String get timerMerkSlotOpen =>
      "Är laddboxen låst? Då startar inte laddningen. Lås upp den först.";
  @override
  String get timerMerkLaadklep =>
      "Anslut kabeln och lås bilen. Tryck sedan inom en minut på knappen i laddluckan. Först då väntar bilen.";
  @override
  String get timerMerkVenster =>
      "Du väljer en starttid och en sluttid på klockan. Ta dem från appen.";
  @override
  String get timerLetOpSchakelklok =>
      "Anslut inte tvättmaskin, torktumlare eller diskmaskin till ett tidur eller en smart kontakt. Många tillverkare förbjuder det. Använd timern på själva maskinen.";
  @override
  String timerMerkFout(String modellen) =>
      "Har du $modellen, tillverkad från augusti till november 2024? Då kan ett fel göra att den startar direkt. Tillverkaren reparerar det gratis.";
  @override
  String get timerMerkStap10 =>
      "Den här maskinen ställs in i steg om tio minuter.";
  @override
  String get timerMerkEenSchema =>
      "Har laddboxen också ett schema? Slå bara på ett av dem, annars laddar bilen kanske inte.";
  @override
  String get apparaatRijstkoker =>
      "Riskokare";
  @override
  String get apparaatAirco =>
      "Luftkonditionering";
  @override
  String get timerMerkAlle =>
      "Alla";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0tim';
    return h == 0 ? '½\u00A0tim' : '$h½\u00A0tim';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? 'Provperiod: ${_dagar(days)} kvar'
      : 'Din provperiod tar snart slut';
  @override
  String get ongedaanMaken => 'Ångra';
  @override
  String get apparatenKiezen => 'Välj apparater';
  @override
  String get kiesMinstensEen => 'Välj minst en apparat.';
  @override
  String get apparaatWeg => 'Apparaten har tagits bort.';
  @override
  String get naamNodig => 'Skriv ett namn först';
  @override
  String get prijzenWissen => 'Rensa priser';
  @override
  String get ogBatterijPerDag => 'Batteri dag för dag';
  @override
  String get nachtMagWel => 'På natten går bra';
  @override
  String get faqNietGevonden => 'Ingen fråga hittades.';
  @override
  String get faqZoeken => 'Sök bland frågorna';
  @override
  String get accuInvullen => 'Fyll i hembatteri';
  @override
  String get feedbackEerstBericht => 'Skriv ditt meddelande först';
  @override
  String get widgetHandmatig =>
      'Fungerar det inte? Håll fingret på hemskärmen och välj Widgetar → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Inte före kl. $tijd: kvällsnotisen handlar om i morgon.';
  @override
  String get huisNietBijgewerkt => 'Inte uppdaterad än. Försök igen senare.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Ingen internetanslutning. Hushållet uppdateras så snart det finns anslutning igen.';
  @override
  String get aiSyncHalf =>
      'Det de andra i hushållet har gjort har kommit in. Det den här telefonen har gjort skickas nästa gång.';
  @override
  String get aiWachttijdVoorbij =>
      'Väntetiden är över. Försök igen nu.';
  @override
  String get aiNieuweCodeLater =>
      'De andra telefonerna får veta det så snart det finns anslutning igen.';
  @override
  String get huisNuBijwerken => 'Uppdatera nu';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automatisk säkerhetskopia';
  @override
  String get backupUitleg =>
      'Appen lägger själv en kopia av dina data i en mapp som du väljer, till exempel Dokument eller ditt SD-kort. Det sker när du öppnar appen: en gång i veckan, och efter en ändring högst en gång om dagen. De 2 nyaste kopiorna sparas. Innan du öppnar en fil lägger appen också en kopia där. Den ligger kvar tills du tar bort den själv. Du behöver inget konto och appen skickar inget till oss. Finns mappen bara på den här telefonen? Då är kopian borta om telefonen kommer bort eller går sönder. Välj därför hellre ditt SD-kort, eller lägg filerna någon annanstans då och då.';
  @override
  String backupMap(String map) => 'Mapp: $map';
  @override
  String backupLaatste(String datum) => 'Senaste säkerhetskopia: $datum';
  @override
  String get backupNogGeen =>
      'Ingen säkerhetskopia ännu.';
  @override
  String get backupNu =>
      'Gör en säkerhetskopia nu';
  @override
  String get backupAndereMap =>
      'Välj en annan mapp';
  @override
  String get backupGeenToegang =>
      'Appen kommer inte längre åt mappen. Välj mappen igen.';
  @override
  String get backupMislukt =>
      'Den senaste säkerhetskopian lyckades inte. Appen försöker igen senare.';
  @override
  String get backupNietNodig =>
      "Ingen ny säkerhetskopia gjordes nu. Den senaste finns kvar i din mapp.";
  @override
  String get backupNuNiet =>
      "Ingen säkerhetskopia gjordes just nu. Försök igen senare.";
  @override
  String get backupTerugzetten =>
      'Återställa? Tryck på ”$verhuisOpenen” och välj den nyaste filen i den mappen.';
  @override
  String get backupIphone =>
      'På din iPhone eller iPad finns dina data i enhetens egen säkerhetskopia (iCloud eller din dator), om du har den påslagen.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "I dag är någon hemma ändå"
      : "I morgon är någon hemma ändå";
  @override
  String nogEenWas(String van, String tot) =>
      "Har du en tvätt till? Starta den mellan $van och $tot, så går den också mest på sol.";
  @override
  String nogTeKomen(String kwh) => "Återstår i dag: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Också bra: starta kl. $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Bättre översättning? Hör gärna av dig';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "En kWh som du använder själv är värd ungefär $bedrag mer än en kWh som du matar in på nätet.";
  @override
  String get regelWaardeSchatting =>
      "Det här är en försiktig uppskattning. Vi har räknat ut den själva med källan nedan.";
  @override
  String regelTotEnMet(String datum) =>
      "Gäller till och med $datum";
  @override
  String get regelAlleenOnderzoek =>
      "Ingen officiell källa hittades. Det här kommer från vår egen research.";
  @override
  String get regelSalderenUitleg =>
      "El som du matar in på nätet kvittas mot el som du tar från nätet.";
  @override
  String get regelIedereenSaldeert =>
      "Här har alla med solpaneler nettodebitering.";
  @override
  String get regelPiekKwartier =>
      "En del av din nätavgift beror på den kvart då din förbrukning är högst under månaden. Många stora apparater samtidigt gör den dyrare.";
  @override
  String get regelPiekVermogen =>
      "Använder du mer el på en gång än din referenseffekt? Då kostar den extra delen mer per kWh. För de flesta hushåll gör det liten skillnad just nu.";
  @override
  String regelStekkerTot(int watts) =>
      "Ett paket plug-in-solceller får leverera högst $watts watt totalt.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Bara för den som fortfarande har den gamla ordningen: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Ingen nettodebitering längre";
  @override
  String get regelFeitSalderen =>
      "Nettodebitering finns inte längre. Du betalar energiskatt och moms på all el som du tar från nätet. El som du matar in på nätet kvittas inte längre.";
  @override
  String get regelFeitMinimumTitel =>
      "Lägsta ersättning för inmatad el";
  @override
  String get regelFeitMinimum =>
      "Har du samma elbolag för köp och försäljning av el och en vanlig hushållsanslutning? Då får du för el som du matar in minst hälften av det elpris som du har avtalat (utan energiskatt och moms). Regeln gäller 2027, 2028 och 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Avgift för såld el";
  @override
  String get regelFeitKosten =>
      "Tar ditt elbolag betalt för el som du matar ut på nätet? Från 2027 står den avgiften per kWh på din faktura. I ditt avtal står hur elbolaget räknar ut den.";
  @override
  String get regelFeitBatterijTitel =>
      "Dubbel energiskatt med hembatteri";
  @override
  String get regelFeitBatterij =>
      "Har du ett hembatteri? Från 2027 kan ditt elbolag se till att du inte betalar energiskatt två gånger på el som du lagrar och sedan matar ut på nätet igen. Elbolaget är inte skyldigt att göra det. Fråga ditt elbolag.";
  @override
  String get regelFeitTijdTitel =>
      "Avtal med pris per timme";
  @override
  String get regelFeitTijd =>
      "Stora elbolag måste erbjuda ett avtal där priset ändras med tiden på dygnet om du har en smart mätare. Fråga ditt elbolag efter det.";
  @override
  String get regelFeitOverschotTitel =>
      "Överskott avräknas varje månad";
  @override
  String get regelFeitOverschot =>
      "Med förenklad kompensation avräknas el du matar ut varje månad, och den är aldrig värd mer än elen du tar från nätet den månaden. Det som blir över går förlorat.";
  @override
  String get regelFeitNegatiefTitel =>
      "Ingen ersättning vid negativa priser";
  @override
  String get regelFeitNegatief =>
      "Nyare solpaneler kan bli utan ersättning för el som matas ut så länge spotpriset är negativt. Använd din egen solel då, till exempel till tvättmaskinen.";
  @override
  String get regelFeitExportgrensTitel =>
      "Högst 60\u00A0% ut på nätet";
  @override
  String get regelFeitExportgrens =>
      "Tills en smart mätare sitter på plats kan solpaneler från före 2027 med inmatningsersättning vara begränsade till att mata ut 60\u00A0% av effekten. Resten går förlorad: använd den själv mitt på soliga dagar, till exempel till bilen, varmvattenberedaren eller hembatteriet.";
  @override
  String get regelFeitExportHelftTitel =>
      "Solpaneler från 2027: mata ut högst 50\u00A0%";
  @override
  String get regelFeitExportHelft =>
      "Solpaneler som tas i drift 2027 eller senare kan vara begränsade till att mata ut 50\u00A0% av effekten tills en smart mätare med styrbox sitter på plats. Från 20\u00A0kWp kan gränsen vara kvar även därefter. Upp till 2\u00A0kWp gäller den inte. Använd resten själv mitt på soliga dagar.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Nätavgift efter tid på dygnet";
  @override
  String get regelFeitNettariefTijd =>
      "Med en värmepump, laddbox eller ett hembatteri som nätbolaget får styra (§ 14a) och en smart mätare kan du välja en nätavgift som ändras med tiden på dygnet. Nätbolaget bestämmer timmarna varje år.";
  @override
  String get regelFeitExportVastTitel =>
      "Lite mer för inmatning i nio år";
  @override
  String get regelFeitExportVast =>
      "Kunder hos PG&E och SCE som ansöker om att ansluta nya solpaneler före slutet av 2027 får i nio år lite högre kredit för elen de matar ut på nätet.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problem med ditt elbolag?";
  @override
  String regelFeitHulp(String naam) =>
      "Klaga först hos företaget. Ingen lösning? Då hjälper $naam dig gratis.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Bidraget till hembatteri blir mindre";
  @override
  String get regelFeitAccusubsidie =>
      "Statens bidrag till ett hembatteri sänks i steg. Det är dagen då batteriet installeras som räknas, inte dagen då du beställer det.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Ingen skatt på el du matar in";
  @override
  String get regelFeitBelastingvrij =>
      "Du betalar ingen inkomstskatt på det du får för el som du matar in hemifrån, upp till en gräns per år.";
  @override
  String get regelFeitKortingWegTitel =>
      "Ingen skattereduktion längre för inmatad el";
  @override
  String get regelFeitKortingWeg =>
      "Du får ingen skattereduktion för el som du matar in sedan 2026. Därför är det mer värt än förut att använda sin egen solel.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Fast pris slutar efter 10 år";
  @override
  String get regelFeitTienJaarPrijs =>
      "Du får ett fast pris för din solel i 10 år. Välj sedan en ny köpare eller använd mer själv. Utan nytt avtal får du inget för den.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Det gamla systemet gäller i 10 år";
  @override
  String get regelFeitTienJaarOud =>
      "Har du kvar det gamla systemet, där el du matar in dras av från din förbrukning? Det slutar 10 år efter att dina solceller startade. Ta reda på datumet. Efter det är det smartare att använda solelen själv.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Bidrag till solceller hemma";
  @override
  String get regelFeitSubsidiePanelen =>
      "Du kan få statligt bidrag till solceller på ditt hus. Ansök på den officiella webbplatsen, PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Ingen moms på solceller och batterier nu";
  @override
  String get regelFeitGeenBtw =>
      "Låter du installera solceller eller ett hembatteri? Då betalar du ingen moms nu. Därefter blir den 5\u00A0%. Köper du dem utan installation betalar du moms.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Extra för inmatning vid hög belastning";
  @override
  String get regelFeitPiekVergoeding =>
      "Elnätsföretag måste betala för el som hem matar in när nätet är hårt belastat. Fråga ditt elbolag vilka timmar det är och vad du får.";
  @override
  String get regelFeitUurprijsTitel =>
      "Välj pris per timme";
  @override
  String get regelFeitUurprijs =>
      "Får du fortfarande ett pris per månad för el du matar in? Du kan be ditt elbolag om pris per timme. Då kan en större del av ditt tillgodohavande betalas ut. Det går inte att byta tillbaka till månadspris.";
  @override
  String get regelFeitAftrekTitel =>
      "Skatteavdrag för solceller från 2026";
  @override
  String get regelFeitAftrek =>
      "Lät du installera och betalade du solceller hemma under 2026? Då kan du dra av en del från inkomstskatten. Ta med det i deklarationen för 2026 och spara fakturorna.";
  @override
  String get regelFeitDelenTitel =>
      "Dela solel";
  @override
  String get regelFeitDelen =>
      "Du kan dela solel som du inte använder med andra adresser via elnätet, till exempel familj eller grannar. Du måste anmäla det först. Reglerna finns i källan.";
  @override
  String get regelFeitVerlooptTitel =>
      "Ditt tillgodohavande går ut";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Tillgodohavande för inmatad el gäller i $maanden månader. Sedan dras det inte längre av från din räkning. Använd det i tid.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Använd tillgodohavandet för en annan bostad";
  @override
  String get regelFeitAnderHuis =>
      "Har du tillgodohavande kvar för inmatad el? Du kan också använda det för en annan bostad i ditt namn, hos samma nätbolag eller elbolag. Fråga om det.";
  @override
  String get regelFeitPerMaandTitel =>
      "Kvittas månad för månad";
  @override
  String get regelFeitPerMaand =>
      "El du matar in kvittas bara mot el du tar från nätet samma månad. Använd därför så mycket som möjligt själv under soliga månader.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Registrera dina solceller";
  @override
  String get regelFeitAanmelden =>
      "Solceller som är anslutna till elnätet måste registreras hos Eskom eller din kommun. Får du el direkt från Eskom? Då är det gratis just nu för anläggningar upp till 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "Vill du få betalt för din el? Skaffa avtal";
  @override
  String get regelFeitContract =>
      "Du får bara betalt för el du matar in om du har avtal med en köpare. Utan avtal går elen gratis ut på nätet.";
  @override
  String get regelFeitHelftTitel =>
      "Sälj upp till hälften";
  @override
  String get regelFeitHelft =>
      "Du får normalt sälja upp till hälften av elen från ditt tak till nätet. Som hushåll behöver du inte registrera något företag för det.";
  @override
  String get regelFeitKortingOverTitel =>
      "Skattekredit kvar från tidigare år?";
  @override
  String get regelFeitKortingOver =>
      "Det finns ingen federal skattekredit för solceller som installeras efter 2025. Har du en del kvar av en tidigare kredit? Du kan ta med den till nästa deklaration.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Det gamla systemet slutar en fast dag";
  @override
  String get regelFeitOudeDatum =>
      "Har du kvar det gamla systemet, där el du matar in dras av från din förbrukning? Det slutar för alla på datumet som står här. Efter det är det smartare att använda solelen själv.";
  @override
  String get regelFeitMeldNaTitel =>
      "Nya solceller? Anmäl dem";
  @override
  String regelFeitMeldNa(String naam) =>
      "Anmäl nya solceller: $naam. Gör du det inom fyra veckor efter starten är du i tid.";
  @override
  String get regelNetbeheerderDno =>
      "hos nätbolaget i din region (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Anmäl först, slå på sedan";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Anmäl solceller innan de börjar göra el: $naam. Ofta gör installatören det. Fråga om det.";
  @override
  String get regelFeitNulBtwTitel =>
      "Ingen moms på solceller hemma";
  @override
  String get regelFeitNulBtw =>
      "Låter du installera solceller på ditt hus? Då betalar du ingen moms på solcellerna och installationen.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Liten anläggning? Ingen inkomstskatt";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Säljer du el från solceller på ditt eget hus? Med en liten anläggning betalar du ingen inkomstskatt på det. Källan visar upp till vilken storlek.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Ersättningen gäller i 20 år";
  @override
  String get regelFeitTwintigJaar =>
      "Den lagstadgade ersättningen för el du matar in gäller i 20 år. Ta reda på när din slutar. Då kan du välja något nytt i tid.";
  @override
  String get regelFeitUurMarktTitel =>
      "Ersättningen följer priset just då";
  @override
  String get regelFeitUurMarkt =>
      "Har du inget annat avtal med ditt nätbolag? Då följer ersättningen för el du matar in marknadspriset just då. Under soliga timmar kan det vara lågt. Små anläggningar har kvar en lägsta ersättning.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Solceller dras ner på distans i nödläge";
  @override
  String get regelFeitOpAfstand =>
      "Nya solceller måste kunna dras ner eller stängas av på distans. Det händer bara i ett nödläge på elnätet, som sista utväg. Ibland gäller det först från en viss storlek.";
  @override
  String get regelFeitStopcontactTitel =>
      "Solel när strömmen går";
  @override
  String get regelFeitStopcontact =>
      "Är strömmen borta? Många solcellsanläggningar har ett nödläge med ett eget uttag. Ta redan nu reda på var uttaget sitter och hur du slår på nödläget.";
  @override
  String get regelFeitSteunTitel =>
      "Stöd för solceller hemma";
  @override
  String regelFeitSteun(String naam) =>
      "Det finns stöd för solceller på ditt hus: $naam. Se hos källan om du kan få det. Gör det innan du beställer något.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Enkel vy';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Visar bara vad du ska göra nu, med stor text.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Mer kontrast';
  @override
  String get meerContrastUitleg =>
      'Mörkare text och tydligare kanter, även om din telefon inte ber om det.';
  @override
  String get planAlleTijden =>
      'Alla tider och bocka av';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Starttid, startknapp och varför', other: '$n apparater · starttider, startknappar och varför');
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
      'Du har ännu inte angett hur du betalar för elen. Därför ger appen ingen tid än. Titta på din räkning: står det två olika priser per kWh har du billiga timmar.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Stämmer det? På ett batteri står det ofta Ah. $ah\u00A0Ah vid $volt\u00A0V är $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Räddningstjänsten i Cornwall avråder från att låta tvättmaskin eller torktumlare gå på natten. Helst inte på natten?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Bil: ladda från $from till $to med $amps\u00A0A per fas. Långsam laddning håller din högsta topp i månaden låg.';
  @override
  String get ampMinVraag =>
      "Vilken är bilens lägsta laddström?";
  @override
  String get autoTraagVerlies =>
      'Långsam laddning förlorar lite mer el i bilens laddare.';
  @override
  String get frTempoNoot =>
      'Tempo: appen känner ännu inte till dagens färg. Den räknar varje dag som en blå dag. På röda dagar kostar de dyra timmarna mycket mer.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Välj ett svar först.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Paneler: $dak, $wp per panel'
      '${hoek == null ? '' : ', lutning $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Tiderna har ändrats.'
      '${clockChanged ? ' Klockan har ställts om en timme.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Orter som hittades: $n';
  @override
  String plaatsGekozen(String naam) => 'Vald: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Flyttat inom samma ort?';
  @override
  String get helpGetallenFout =>
      'Appen kan inte läsa siffrorna just nu. Försök igen. Fungerar det inte? Skicka oss bara ett vanligt meddelande.';
  @override
  String get checkGetallenFout => 'Appen kan inte läsa siffrorna just nu. Försök igen.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Tiderna följer klockan i $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "För elpriserna och de billiga timmarna där du bor, och för vädret. Ingen adress, ingen GPS: en ort i närheten räcker.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Soliga dagar: varje dag mellan kl. $van och $tot. Du hör av oss om det ändras.';
  @override
  String get nieuweTelefoonBackup =>
      'Den automatiska säkerhetskopian är avstängd på den här telefonen.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen dagar med allt öppet. Sedan är dagens soligaste tid fortfarande gratis; för resten betalar du en gång, om du vill.";
  @override
  String get welkomAuto =>
      "Det fungerar också för din elbil.";
  @override
  String get boilerKlokSeizoenDal =>
      "Varmvatten: för lite sol de här veckorna. Låt det värmas under dina billiga timmar.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Varmvatten: för lite sol de här veckorna. Tiden gör ingen skillnad för din räkning.";
  @override
  String get boilerVoetDal =>
      "För lite varmvatten på vintern? Lägg till ett andra block under dina billiga timmar. Ställ inte beredaren under 60\u00A0°C.";
  @override
  String get boilerVoetEenPrijs =>
      "För lite varmvatten på vintern? Lägg till ett andra block. Ställ inte beredaren under 60\u00A0°C.";
  @override
  String get anderBalkonVraag =>
      "En annan balkong också?";
  @override
  String get anderBalkonJa =>
      "Ja, annan plats";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Din nya ort: $name. Sitter ditt balkongsolpaket annorlunda nu? Då raderar appen skuggan, växelriktarens effekt och förra årets produktion. Det appen har lärt sig om ditt balkongsolpaket försvinner också. Din logg och din besparing finns kvar."
      : "Din nya ort: $name. Ett annat tak eller andra paneler? Då raderar appen skuggan, växelriktarens effekt och förra årets produktion. Det appen har lärt sig om dina paneler försvinner också. Din logg och din besparing finns kvar.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'under $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Har du en säkerhetskopia? Lägg då tillbaka den.';
  @override
  String get onleesbaarBackupKnop => 'Lägg tillbaka säkerhetskopian';
  @override
  String allesWissenBackupMap(String map) =>
      'Dina säkerhetskopior i mappen ”$map” ligger kvar. Du kan radera dem själv.';
  @override
  String get toegankelijkheid => 'Tillgänglighet';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam har skapat en ny kod. Be $naam om den nya koden och skriv in den här nedanför.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Någon i hushållet har skapat en ny kod. Be om den nya koden och skriv in den.'
      : '$naam har skapat en ny kod. Be $naam om den nya koden och skriv in den.';
  @override
  String get huisNieuweCodeTitel => 'Ny kopplingskod';
  @override
  String get huisCodeInvullen => 'Skriv in kod';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Visa inte igen';
  @override
  String get tegelLabel => 'När ska den starta?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Vid maskinen';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam startar runt kl. $aan, klar runt kl. $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'För årstiden är det här en bra dag.';
  @override
  String get maandZonMinder =>
      'Det var mindre sol än vanligt för årstiden. Det var vädret, inte du.';
  @override
  String get maandZonMeer =>
      'Det var mer sol än vanligt för årstiden.';
  @override
  String get maandZonGewoon =>
      'Det var ungefär lika mycket sol som vanligt för årstiden.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Tidpunkten spelar liten roll: starta mellan $van och $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: tidpunkten spelar liten roll, starta mellan $van och $tot";
  @override
  String get heelGoedMoment => "Mycket bra tillfälle";
  @override
  String get goedMoment => "Bra tillfälle";
  @override
  String get prijsVastZonSchatting =>
      "Priserna för i morgon är klara. Hur mycket sol det blir är fortfarande en uppskattning.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Senaste säkerhetskopia: ${datumEind(datum)} Kontrollerad: filen går att läsa.';
  @override
  String get backupNietLeesbaar =>
      'Den nya säkerhetskopian kunde inte läsas tillbaka rätt. Dina tidigare säkerhetskopior ligger kvar. Appen försöker igen senare.';
  @override
  String verhuisInhoud(int beurten) =>
      'Poster i filens logg: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Allt som appen kontrollerade';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Ingen väderprognos hämtad ännu.'
      : 'Väderprognos senast hämtad: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Appen utgår från:';
  @override
  String aannameChipHoek(int hoek) =>
      'lutning $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt per panel';
  @override
  String get aannameChipsKlopt =>
      'Stämmer';
  @override
  String get aannameChipsHint =>
      'Tryck för att ändra det i Inställningar.';
  @override
  String get snelVragen =>
      'Nu eller senare?';
  @override
  String get snelVragenUitleg =>
      'Hur mycket sol du får om du startar vid en annan tid.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Startar du kl. $tijd, som planerat? Då kommer ${approxPercent(pct)} av strömmen från din egen sol.';
  @override
  String snelNu(int pct) =>
      'Startar du nu? Då är det ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Hellre senare? Starta då senast kl. $tijd. Det är nästan lika bra.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Måste det vara inom $duur? Starta då kl. $tijd. Då kommer ${approxPercent(pct)} från din egen sol.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Ny väderprognos: start nu kl. $nu (förut $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Solförmörkelse $venster: här täcker månen upp till ungefär ${percent(procent)} av solen. Dina solpaneler ger mindre el då.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Särskilda timmar i dag';
  @override
  String get specialTitel =>
      'Särskilda timmar, bara i dag';
  @override
  String get specialUitleg =>
      'Har ditt elbolag eller nätbolag skickat ett meddelande om i dag? Skriv in timmarna här. Appen planerar runt dem i dag. I morgon är de borta.';
  @override
  String get specialLieverNiet =>
      'Helst ingen el då';
  @override
  String get specialJuist =>
      'Använd el just då (gratis eller extra billigt)';
  @override
  String get specialVan =>
      'Från vilken tid?';
  @override
  String get specialTot =>
      'Till vilken tid?';
  @override
  String get specialFout =>
      'Sluttiden måste vara efter starttiden.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Du bad om att inte använda el i dag från $from till $to. Appen planerar inget då.'
      : 'Du angav att elen är gratis eller extra billig i dag från $from till $to. Appen väljer de timmarna när det går.';
  @override
  String get prijsVanafKnop =>
      'Nytt pris från ett datum';
  @override
  String get prijsVanafUitleg =>
      'Till exempel ett nytt avtal från den 1 januari. Dagen får också redan ha passerat. Fram till den dagen räknar appen med ditt pris nu, sedan med det nya. Det du sparade under tidigare år räknas fortfarande med det gamla priset. Men det du sparade det året före den dagen räknas då med det nya priset.';
  @override
  String get prijsVanafDag =>
      'Från';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'Från $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'Appen håller sig $min minuter från början och slutet av de billiga timmarna, om programmet fortfarande hinner. Klockan i din elmätare kan gå lite fel. De $min minuterna är appens eget val.';
  @override
  String margeRandPastNiet(int min) =>
      'Med $min minuters avstånd från början eller slutet av de billiga timmarna passar programmet inte. Därför ligger det nära kanten. Håll dig alltså exakt till den här tiden.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Står det ett träd eller ett hus framför solen? Välj till vilken tid eller från vilken tid panelerna ligger i skugga. Under de timmarna räknar appen bara med ljus från himlen, inte med solen själv. Appen kommer ihåg dagen du väljer detta. Andra månader står solen på ett annat ställe; då räknar appen om tiden själv. Ett träd som tappar sina löv följer inte den här regeln.";
  @override
  String get terugleverGrens =>
      "Din växelriktare får mata in högst";
  @override
  String get terugleverGrensUitleg =>
      "Tomt = ingen gräns. Ditt nätbolag eller din installatör vet. Appen använder det bara för när ditt batteri laddar.";
  @override
  String accuLaadPas(String tijd) =>
      "Låt ditt batteri börja ladda först runt $tijd i dag. Då har det fortfarande plats när din sol går över din gräns. Inte alla batteriappar kan ställa in en starttid.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Låt ditt batteri börja ladda först runt $tijd i morgon. Då har det fortfarande plats när din sol går över din gräns. Inte alla batteriappar kan ställa in en starttid.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Om solen kommer som väntat sparar du ungefär $kwh\u00A0kWh sol som annars går förlorad över din gräns för inmatning på $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment får inte använda kameran än. Slå på kameran i telefonens inställningar. Eller klistra in eller skriv koden.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "I Tyskland och Luxemburg betalar du också nätavgift per kWh (Netzentgelt). Den står på din faktura. Lägg till den i ”$allInBelasting”.";
  @override
  String get allInEnerginet =>
      "Energinets nättariff och systemtariff lägger appen inte till. De står för sig på din faktura. Lägg till dem i ”$allInBelasting”.";
  @override
  String get contractNorgespris =>
      "Har du Norgespris? Välj då ”$contractEen”. Med Norgespris är elpriset detsamma varje timme.";
  @override
  String get tariefPrijzenGelijk =>
      "Dina priser är lika. Då spelar tiden ingen roll för din faktura. Välj hellre ”$contractEen”.";
  @override
  String get blokGelijk =>
      'Start och slut är samma. Välj en annan sluttid.';
  @override
  String get alNetUrenAlEr =>
      "De timmarna finns redan i listan.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Avrundat till hela kvartar: $uren.";
  @override
  String get blokHalf =>
      'Välj både en start- och en sluttid. Annars räknas blocket inte.';
  @override
  String get prijsAndereOok =>
      'Fyll i det andra priset också.';
  @override
  String contractLiepKop(String datum) =>
      "Ditt avtal gällde till $datum. Stämmer dina billiga timmar och ditt pris fortfarande?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Med de timpriser som appen känner till nu skulle du betala ${approx(verschil)} mindre per kWh än med detta fasta pris. En eller två dagar säger lite om ett helt år.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Med de timpriser som appen känner till nu skulle detta fasta pris vara ${approx(verschil)} per kWh lägre. En eller två dagar säger lite om ett helt år.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Ställer du in den senare? Då ser du rätt inställning i appen.';
  @override
  String get gisterenAlGezet => 'Ställde du in timern redan i går kväll? Låt den vara.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Ställer du in den senare? Välj inställningen som gör att den är klar runt kl. $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: låt den starta i morgon runt kl. $tijd.';
  @override
  String get prijsVanafKosten =>
      'Ändras avgiften för såld el också? Ändra den själv den dagen.';

  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Tidpunkten ändrar lite på din räkning';

  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Din värmepump använder själv solen. Det blir för lite kvar till dina apparater.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "inga";
  @override
  String stroomkaartGoedkoop(String tijden) => "Billigt: $tijden";
  @override
  String get stroomkaartTikHint => "Tryck på en timme för att se mer.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Fortfarande gratis: dagens billiga timmar och, när priserna är klara, morgondagens.";

  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag kan en körning med en apparat få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgon'} ${approxKwh(kwhNu)}. Appen säger bara ”vänta” när en senare dag ger minst $grens\u00A0kWh mer.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag kan en körning med en apparat få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgon'} ${approxKwh(kwhNu)}. ${isToday ? 'I dag' : 'I morgon'} finns det inget bra soligt tillfälle för dina apparater, men den dagen troligen.";

  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Samma paneler? Då raderar appen skuggan och det den har lärt sig om dina paneler. Dina paneler${batterij ? ' och ditt batteri' : ''} finns kvar.";
  @override
  String get verhuisKoppelVraag =>
      "Följer dina kopplade enheter med?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Kopplade: $namen.\n\nTar du med dem, behåll kopplingarna. Blir de kvar? Då slutar appen läsa och raderar deras nycklar och lösenord från den här telefonen. Följer bara några med? Behåll dem nu och koppla från resten under ”$plek”.";
  @override
  String get verhuisKoppelHoud => "Behåll kopplingarna";
  @override
  String get verhuisKoppelWeg => "Radera kopplingarna";
  @override
  String verhuisOokGewist(String namen) => 'Raderas också: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Med ”$ja” raderas också: $namen.';

  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Välj ett tal från $van till $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Dina egna elpriser och dina svar om ditt avtal raderas också.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Den här timern räcker inte längre än programmet tar. Då ger appen en tid då du själv startar den.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Har du ställt in appen på nytt? Välj då ”$bestand”. Där finns dina uppgifter från förut.";
  @override
  String get backupTelefoonKwijt =>
      "Ligger mappen på den här telefonen? Då är kopian borta om telefonen försvinner eller går sönder. Lägg därför filen någon annanstans också då och då.";

  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Appen lägger först en kopia av dina data som de är nu i din mapp för säkerhetskopior. Kopian har ”voor-overzetten” i namnet.";
  @override
  String get verhuisKopieMislukt =>
      "Kopian gick inte att göra. Inget har ändrats. Vill du flytta dina data ändå? Stäng då först av den automatiska säkerhetskopian.";
  @override
  String get backupVoorOverzetten =>
      "Tillbaka till hur det var innan du flyttade in en fil? Välj då filen med ”voor-overzetten” i namnet.";
  @override
  String get backupGemaakt => "Säkerhetskopia gjord.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Har du en digital mätare och levererar ditt paket mindre än $watts watt? Då behöver du inte anmäla det. I alla andra fall anmäler du det till ditt nätbolag.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Vi hittade ingen officiell gräns här. Appen räknar med paket på upp till $watts watt.";
  @override
  String get regelStekkerMelden =>
      "Anmäl ditt paket till ditt nätbolag.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Under $watts watt och med en digital mätare behöver du inte anmäla paketet. Från $watts watt, eller med en gammal mätare, anmäler du det till ditt nätbolag.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Kolla också om de billiga timmarna verkligen är billigare. Hos många elbolag kostar de lika mycket.";

  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Nätavgift över din referenseffekt";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Du har flyttat. Kanske har du nu ett annat nätbolag.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Det handlar om hur din bil laddar, inte om husets anslutning. Vet du inte? Välj 1 fas.";
  @override
  String get ampUitleg =>
      "Det står i appen eller på typskylten på din laddbox. Laddar bilen själv med mindre ström, välj det bilen klarar.";
  @override
  String autoGemeten(String kw) =>
      "Uppmätt av din laddbox: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Använd den";
  @override
  String get autoZelfUitleg =>
      "Appen ger då inga laddtider för din bil.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Ställ då laddströmmen på $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Appen räknar först med 1 fas och $amps\u00A0A laddström. Har du 3 faser eller en annan ström? Ändra det då under $where."
      : "Appen räknar först med 1 fas och $amps\u00A0A laddström. Laddar du med en annan ström? Ändra det under $where.";

  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Kylskåp: kWh per år (på energimärkningen)';

  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Stämmer det? På ett batteri står det ofta Ah. $ah\u00A0Ah är ${withKwh(kwh12)} vid 12\u00A0V, ${withKwh(kwh24)} vid 24\u00A0V eller ${withKwh(kwh48)} vid 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Är du på resande fot? Välj då under $instellingen → $grpPlaatsPanelen → $grpPlaats var du är nu. Kolla också att riktningen på dina paneler fortfarande stämmer.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} per dag";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Fast förbrukning per dag, utan stora apparater: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Sjunker ditt batteri under ${percent(pct)} av den användbara delen? Då kallar appen dagen knapp. Det är din reserv, om väderprognosen inte stämmer.";
  @override
  String get aannameOgStart =>
      "Vet appen inte hur fullt ditt batteri är? Då räknar den som om den användbara delen är halvfull.";
  @override
  String aannameOgWeg(String kwh) =>
      "Är du borta? Då räknar appen med ${withKwh(kwh)} per dag. Fyller du inte i något är det en fjärdedel av din fasta förbrukning.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Priset under de billiga timmarna är högre än under de dyra timmarna. Stämmer det?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Ett tips räknas så fort du trycker på ”$doeIk”.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Du har inga solpaneler, och appen kan inte visa dina timpriser. Så länge det är så förblir allt i appen gratis.";
  @override
  String get gratisVoorJouProefAl =>
      "Du har inga solpaneler och betalar samma pris hela dagen. Då finns det inget att låsa upp: allt i appen förblir gratis. Om du skaffar paneler, billiga timmar eller timpriser börjar ingen ny kostnadsfri provperiod. Din tidigare provperiod gäller fortfarande.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Den här filen är för stor. En fil från SunMoment är mycket mindre. Välj filen som din gamla telefon skapade.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Orter: GeoNames (CC BY 4.0). Apparaters elförbrukning över tid: REFIT, University of Strathclyde (CC BY 4.0). Solår per ort: PVGIS, © Europeiska unionen. Appen har bearbetat dessa data.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Tomt = ingen gräns. Ditt nätbolag eller din installatör vet det. Appen lägger då hellre tunga apparater i de timmar då din sol går över gränsen.";
  @override
  String get eigenGrens =>
      "Högsta effekt för din anslutning";
  @override
  String get eigenGrensUitleg =>
      "Tomt = ingen gräns. Till exempel din huvudsäkring eller effekten i ditt avtal. Appen varnar när din plan sammanlagt går över gränsen. Bara bilen får då en annan tid eller lägre laddström; resten ligger kvar. I kW: 3 × 25\u00A0A är ungefär 17 kW, 1 × 40\u00A0A ungefär 9 kW.";
  @override
  String get eigenGrensIt =>
      "I Italien har de flesta hem 3\u00A0kW; mätaren tillåter minst 10\u00A0% mer, alltså ungefär 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Efter varandra, inte samtidigt: det hjälper dig att hålla dig under din gräns på $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Runt $tijd drar din plan sammanlagt ungefär $kw. Det är mer än din gräns på $grens. Starta en apparat senare.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Samtidigt: $lijst. Appen lägger till en uppskattning av resten av husets förbrukning.";
  @override
  String get eigenGrensDeAuto => "bilen";
  @override
  String get eigenGrensDeBoiler => "varmvattenberedaren";
  @override
  String eigenGrensAuto(String pad) =>
      "Laddar bilen då? Välj en lägre laddström ($pad) eller ladda senare.";
  @override
  String get klaarVoor =>
      "Klar före";
  @override
  String get klaarVoorUitleg =>
      "Måste den vara klar i tid? Då väljer appen den bästa tiden som slutar före.";
  @override
  String get klaarVoorGeen =>
      "Ingen fast tid";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam klar före $tijd: ungefär $kwh mindre egen sol än vid den bästa tiden.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam klar före $tijd: det går inte på din sol i dag.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "I morgon fyller solen inte ditt batteri. Vill du ladda det i natt under de billiga timmarna ($van–$tot)? Då räcker ungefär $lo till $hi\u00A0kWh. Bara en uppskattning: appen är inte kopplad till ditt batteri, vet inte den verkliga nivån och styr inget.";
  @override
  String get accuNetDynamisch =>
      "Med priser som ändras varje timme ger appen inga råd om att ladda batteriet från nätet i natt: den behöver fasta billiga timmar.";
  @override
  String get accuNetNiet =>
      "I morgon fyller solen ditt batteri. Att ladda från nätet i natt behövs då inte. Bara en uppskattning: appen är inte kopplad till ditt batteri, vet inte den verkliga nivån och styr inget.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "I morgon fyller solen inte ditt batteri. Vill du ladda det i natt under de billiga timmarna ($van–$tot)? Då räcker ungefär $lo till $hi\u00A0kWh. En uppskattning utifrån ditt kopplade batteris nivå nu. Appen styr inget.";
  @override
  String get accuNetNietGemeten =>
      "I morgon fyller solen ditt batteri. Att ladda från nätet i natt behövs då inte. En uppskattning utifrån ditt kopplade batteris nivå nu. Appen styr inget.";
  @override
  String get accuZonderPanelen =>
      "Utan solpaneler laddas ditt batteri bara från elnätet.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Det är ungefär $lo till $hi\u00A0% av ditt batteri.";
  @override
  String get accuNetPiek =>
      "Ladda långsamt, utspritt över de timmarna, inte med full effekt: då ger laddningen ingen ny månadstopp.";
  @override
  String get accuNetGrens =>
      "Ladda lugnt, utspritt över de timmarna, inte med full effekt: då håller sig ditt hem, med bilen och andra apparater, lättare under din egen gräns.";
  @override
  String get vergelijkMetPanelen =>
      "Med solpaneler gäller den här beräkningen bara elen du tar från nätet.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Här kvittas elen per tidsblock: solel som du matar ut på dagen räknas oftast mindre när du använder el på kvällen. Det lönar sig alltså att använda den själv på dagen.";
  @override
  String get regelPiekPerDag =>
      "En del av din nätavgift beror på den kvart då din förbrukning är högst varje dag. De dagliga topparna läggs ihop över hela räkningen. Många stora apparater samtidigt gör den dyrare.";
  @override
  String get regelPiekAfschakelen =>
      "Du har en avtalad effekt. Använder du mer på en gång bryter mätaren strömmen och du måste slå på den igen. Många stora apparater samtidigt kan lösa ut den.";
  @override
  String get piekNotitieAfschakelen =>
      "En i taget, inte samtidigt: då håller du dig under din avtalade effekt och mätaren bryter inte strömmen.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Avtalet gäller till";
  @override
  String get contractTotUitleg =>
      "Fyller du i slutdatumet? Då får du ungefär sex veckor innan ett enda lugnt kort för att se över ditt avtal.";
  @override
  String get nietIngevuld =>
      "Inte ifyllt";
  @override
  String contractEindeKop(String datum) =>
      "Ditt avtal gäller till $datum. Ett bra tillfälle att i lugn och ro se över:";
  @override
  String get contractKijkUren =>
      "om det har billiga timmar, och vilka";
  @override
  String get contractKijkTerug =>
      "vad det kostar eller ger att sälja el";
  @override
  String get contractKijkSoort =>
      "ett fast pris eller ett pris per timme";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Jämför försäljning av el";
  @override
  String get terugVergelijkUitleg =>
      "Vad skulle det ge dig att sälja el med ett annat erbjudande? Fyll i beloppen från ett erbjudande som du själv har hittat.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Din ersättning nu: $vergoeding per såld kWh.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Din avgift nu: $kosten per såld kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Din avgift per år (fast belopp eller nivå)";
  @override
  String get terugVergelijkVergoeding =>
      "Erbjudandets ersättning per såld kWh";
  @override
  String get terugVergelijkKosten =>
      "Erbjudandets avgift per såld kWh (ingen: lämna tomt)";
  @override
  String get terugVergelijkVast =>
      "Erbjudandets avgift per år, som fast belopp eller nivå (ingen: lämna tomt)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Matar du in lika mycket som förra året (${withKwh(kwh)}), ger det här erbjudandet dig ${approx(bedrag)} mer per år. Det är en uppskattning.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Matar du in lika mycket som förra året (${withKwh(kwh)}), ger ditt eget avtal dig ${approx(bedrag)} mer per år. Det är en uppskattning.";
  @override
  String get terugVergelijkNodig =>
      "Fyll i erbjudandets ersättning och hur mycket du matade in förra året. Sedan jämför appen.";
  @override
  String get terugVergelijkEigenNodig =>
      "Fyll först i din egen ersättning. Sedan kan appen jämföra.";
  @override
  String get terugVergelijkGrens =>
      "Så räknar vi: dina kWh från förra året gånger ersättningen minus avgiften per kWh, minus avgiften per år. Andra kostnader och rabatter räknas inte med.";
  @override
  String get terugVergelijkUurprijs =>
      "Du får timpriset för det du säljer. Därför kan appen inte jämföra försäljningen med en fast ersättning.";
  @override
  String get slimStekkerKopieer =>
      "Kopiera tider för en smart kontakt";
  @override
  String get slimStekkerUitleg =>
      "Vanlig text för din kontakt- eller bilapp. Inget kopplas eller skickas.";
  @override
  String slimStekkerAuto(String venster) =>
      "Ladda bilen: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Kopierat. Klistra in det i din kontakt- eller bilapp.";
  @override
  String get machineNotitie =>
      "Anteckning vid maskinen";
  @override
  String get machineNotitieUitleg =>
      "En rad som du ser när du står vid maskinen, till exempel: välj programmet Eco 40.";
  @override
  String get systeemTitel =>
      "Ditt system";
  @override
  String get systeemUitleg =>
      "För senare: vem som installerade det och hur länge garantin gäller. Allt får vara tomt. Det följer med i din säkerhetskopia.";
  @override
  String get systeemInstallateur =>
      "Installatör";
  @override
  String get systeemGeplaatst =>
      "Installerat den";
  @override
  String get systeemGarantie =>
      "Garanti till";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Nivå: ${percent(pct)} ($moment). Appen räknar därifrån.";
  @override
  String get boilerOpwarmUren =>
      'Uppvärmningstid (från kallt)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Källa: MeteoSwiss (ICON-CH), CC BY 4.0, bearbetad";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Generator: behövs inte ${isToday ? 'i dag' : 'i morgon'}. Solen fyller batteriet ändå.";
  @override
  String ogWeerVoor(String plaats) =>
      "Vädret gäller för $plaats. Är du någon annanstans? Välj platsen ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Fler än $max? Välj $max. Under $pad lägger du resten på en andra takyta.";
  @override
  String get aannamePanelenGeschat =>
      "Antalet paneler är en uppskattning: du visste det inte än när du ställde in appen.";
  @override
  String get accuStandHuisUitleg =>
      "Titta i appen för ditt batteri eller din växelriktare. Fyll i procenten som står där.";
  @override
  String get allInZonderNettarief =>
      "Nätavgiften från ditt nätbolag tillkommer. Appen räknar med den.";
  @override
  String frAchtUren(String duur) =>
      "I Frankrike har en mätare med lågpristimmar 8 sådana timmar per dag. Du fyllde i $duur. Saknas ett block, till exempel på eftermiddagen?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× på egen solel';
  @override
  String get hetHelePlan =>
      "Hela planen";
  @override
  String get gebruiktAanname =>
      "Det är en vanlig körning: appen utgår från den förbrukningen.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: för appen tar ett program $duur.";
  @override
  String get timerAndersKop =>
      "Stämmer det inte riktigt?";
  @override
  String timerAndersUitleg(String geen) =>
      "Kan din maskin bara ställa in en starttid, som start kl. 10:00? Välj då ”$geen” och ställ in tiden själv. Appen planerar då bara dagar när någon är hemma. Går din timer inte att ställa så kort som appen säger? Starta då maskinen vid själva tidpunkten.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Ditt plug-in-batteri blir inte fullt: din sol laddar in ${approxKwh(kwh)}. Det du kör på dagen kommer direkt från dina paneler.";
  @override
  String kaartSluitenVan(String titel) =>
      "Stäng $titel";
  @override
  String geteldAls(String bedrag) =>
      "Räknat som $bedrag per kWh.";
  @override
  String get ogGeneratorOok =>
      "Laddar du med landström eller under körning? Fyll då i de timmarna och kW här.";
  @override
  String get ecoDuurtLanger =>
      "Det tar dock längre tid.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam klar före $tijd: det är dyrare än den billigaste tiden.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam klar före $tijd: det går inte. Utan den sluttiden finns det en tid.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Inte uppdaterat: huset för den här kopplingen är borttaget, så appen delar inget längre. Vill du dela igen? Tryck på ”$huisOntkoppelen”. Be sedan den andra i hushållet om koden och tryck på ”$huisHebCode”.';
  @override
  String get uitnodigingUitleg =>
      'Skicka den här koden till den nya telefonen eller låt den skanna QR-koden. Den telefonen visar då ett tal; tryck på samma tal här. Först då är den kopplad.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Giltig till $tijd, för en telefon.';
  @override
  String get uitnodigingGeldig =>
      'Koden fungerar en gång, i 10 minuter.';
  @override
  String get uitnodigingMaken =>
      'Skapar inbjudan…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Ingen anslutning till kopplingsservern. Försök igen.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam vill koppla. Vilket tal står på den telefonen?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'En telefon vill koppla. Vilket tal står på den telefonen?';
  @override
  String get uitnodigingWeigerKnop =>
      'Känner inte igen den, neka';
  @override
  String get uitnodigingGeweigerd =>
      'Nekad. Inget har delats.';
  @override
  String get uitnodigingKlaar =>
      'Kopplad. Ni delar nu hushållets uppgifter.';
  @override
  String get uitnodigingMislukt =>
      'Det gick inte att koppla. Inget har delats; skapa en ny kod.';
  @override
  String get uitnodigingFoutGetal =>
      'Det talet var fel. Inget har delats; skapa en ny kod.';
  @override
  String get uitnodigingTeVeel =>
      'Två telefoner använde den här koden. För säkerhets skull har den stoppats; inget har delats.';
  @override
  String get uitnodigingVerlopen =>
      'Den här koden har gått ut. Inget har delats.';
  @override
  String get uitnodigingNieuw =>
      'Skapa en ny kod';
  @override
  String get uitnodigingGetalTitel =>
      'Tryck på det här talet på telefonen som redan är kopplad';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Tryck på talet $getal på telefonen som redan är kopplad.';
  @override
  String get uitnodigingWachten =>
      'Väntar på den andra telefonen…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Väntar på $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Den här koden fungerar inte längre. Be om en ny.';
  @override
  String get hOntkoppeld =>
      'Frånkopplad. Den här telefonen delar inte längre något.';
  @override
  String get hOntkoppeldLater =>
      'Frånkopplad. Servern uppdateras så snart det finns anslutning igen.';
  @override
  String get hTeVaakGeprobeerd =>
      'För många kopplingsförsök från det här nätverket den senaste timmen. Försök igen om en timme.';
  @override
  String hTeVaakOver(int m) =>
      'För många kopplingsförsök från det här nätverket den senaste timmen. Försök igen om ${_plural(m, one: '1 minut', other: '$m minuter')}.';
  @override
  String get hScanGeenCode =>
      'Den här QR-koden är ingen kopplingskod. Rikta kameran mot QR-koden på den andra telefonen.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Fortfarande oläsligt. Lägg tillbaka säkerhetskopian eller ställ in appen på nytt.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Ta också med enhetsnycklarna (krypterade)";
  @override
  String get backupSleutelsUitleg =>
      "Då behöver du inte koppla dina enheter igen på en ny telefon. Nycklarna följer med i din fil, krypterade, med en lösenfras som bara du känner till.";
  @override
  String get backupSleutelsKies =>
      "Välj en lösenfras";
  @override
  String get backupSleutelsWaarschuwing =>
      "Använd minst 10 tecken. Utan den här lösenfrasen kan du inte sätta tillbaka nycklarna. Vi kan inte hjälpa dig med det. Skriv ner den på ett säkert ställe.";
  @override
  String get backupSleutelsVeld =>
      "Lösenfras";
  @override
  String get backupSleutelsNogEens =>
      "Lösenfrasen en gång till";
  @override
  String get backupSleutelsTeKort =>
      "Använd minst 10 tecken.";
  @override
  String get backupSleutelsNietGelijk =>
      "De två lösenfraserna är inte lika.";
  @override
  String get backupSleutelsAan =>
      "Slå på";
  @override
  String get backupSleutelsTerugVraag =>
      "Sätta tillbaka enhetsnycklarna?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Den här filen har dina enhetsnycklar, krypterade. Skriv din lösenfras för att sätta tillbaka dem. Hoppar du över det? Då kopplar du dina enheter igen.";
  @override
  String get backupSleutelsFout =>
      "Den här lösenfrasen stämmer inte. Försök igen.";
  @override
  String get backupSleutelsOverslaan =>
      "Hoppa över";
  @override
  String get backupSleutelsKlaar =>
      "Dina enhetsnycklar är tillbaka.";
  @override
  String get backupSleutelsMislukt =>
      "Det gick inte att sätta tillbaka dem. Koppla dina enheter igen.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Logga in igen på de här kopplingarna: $namen.";
  @override
  String get huisCodeLabel =>
      'Kopplingskod. Använd Kopiera eller Dela.';
  @override
  String get backupSleutelsNietMee =>
      "Dina enhetsnycklar kunde inte följa med i filen den här gången. Försök igen senare.";
  @override
  String get backupMetSleutels =>
      "Med dina enhetsnycklar, krypterade.";
  @override
  String get backupZonderSleutels =>
      "Utan enhetsnycklar. Gör en ny säkerhetskopia.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Använd fler olika tecken.";
  @override
  String get backupSleutelsToon =>
      "Visa lösenfras";
  @override
  String get backupSleutelsVerberg =>
      "Dölj lösenfras";
  @override
  String get backupSleutelsOokHier =>
      "Ta med dem på den här telefonen också";
  @override
  String backupSleutelsDatum(String datum) =>
      "Den här filen är från ${datumEind(datum)} Använd den lösenfras du hade då.";
  @override
  String get backupSleutelsInloggen =>
      "Vissa kopplingar kan ändå be dig logga in igen.";
  @override
  String get backupSleutelsUitMelding =>
      "Nya säkerhetskopior innehåller inte längre enhetsnycklar. Äldre filer gör det fortfarande, krypterade.";
  @override
  String get backupSleutelsVoorstel =>
      "Fälten nedan innehåller redan en stark lösenfras åt dig: fem slumpade engelska ord. Skriv ner den eller spara den i din lösenordshanterare. Du kan också skriva en egen.";
  @override
  String get backupSleutelsAndere =>
      "En annan lösenfras";
  @override
  String get backupSleutelsGekopieerd =>
      "Lösenfrasen har kopierats. Förvara den på ett säkert ställe.";
  @override
  String get backupSleutelsTeZwak =>
      "Den här lösenfrasen är för lätt att gissa. Gör den längre med ord som inte hör ihop, eller använd den föreslagna.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Listan över återkallade regler gick ut den $datum. Appen använder den fortfarande, men kunde inte hämta en nyare.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Logga in igen";
  @override
  String get verhuisSleutelsInBestand =>
      "Den här filen har dina enhetsnycklar, krypterade. Ha din lösenfras till hands.";
  @override
  String get nieuweTelefoonSleutels =>
      "Sätt tillbaka enhetsnycklar";
  @override
  String get huisMetingenDelenAan =>
      "Dela mina mätningar med hushållet";
  @override
  String get uitnodigingGastMislukt =>
      "Den här telefonen kunde inte spara kopplingen. Be om en ny kod.";
  @override
  String get uitnodigingWachtOvername =>
      "Väntar på att den andra telefonen tar emot…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Den andra telefonen tog inte emot. Skapa en ny kod.";
  @override
  String get uitnodigingGeenGetal =>
      "Ser du inget tal på den nya telefonen? Tryck då på ”$uitnodigingWeigerKnop”.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Ingen anslutning. Vi fortsätter att försöka.";
  @override
  String get huisUitlegPrijs =>
      "Koppla ihop telefonerna i ditt hem. Då ser du vad andra redan har startat. Allt är krypterat; vi kan inte läsa det.";
  @override
  String get huisAlleenZonPrijs =>
      "Resten av hushållet ser vad du startade i dag eller i går och när, även ”$alGedaan”. Det du sparar räknas bara på din egen telefon. ”$vandaagNiet” är bara din.";
  @override
  String get uitnodigingNieuweApp =>
      "Har du inte SunMoment på telefonen än? Installera appen, tryck på ”$alElders” på den första skärmen och klistra in koden.";
  @override
  String get uitnodigingEerstApp =>
      "Har den andra telefonen inte SunMoment än? Installera appen där först. Koden fungerar bara i 10 minuter.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Totalt ungefär $totaal\u00A0kWp ($wp per panel)";
  @override
  String get iOntkoppelenMislukt =>
      "Det gick inte att koppla från. Försök igen.";
  @override
  String get iOostEnWest =>
      "Öster och väster";
  @override
  String iRichtingGeschat(String richting) =>
      "Tills du vet det räknar appen med den soligaste sidan: $richting.";
  @override
  String get iKwpWeetIk =>
      "Jag vet min totala effekt (kWp)";
  @override
  String get iKwpVeld =>
      "Total effekt";
  @override
  String get iKwpUitleg =>
      "Står i offerten eller i växelriktarens app. Appen räknar ut antalet paneler.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: om det måste, helst kl. $tijd";
  @override
  String get lVoorDeZon =>
      "Före solen, så att torktumlaren får solen.";
  @override
  String get bwZonEnPrijs =>
      "Valt efter både sol och elpris.";
  @override
  String get sJaarBedragFout =>
      "Skriv ett belopp per år, med komma eller punkt.";
  @override
  String get sGetalGroterDanNul =>
      "Skriv ett tal över 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Utan sol använder huset $avondKw\u00A0kW på kvällen (din egen siffra) och $nachtKw\u00A0kW på natten (valt av appen).${warmtepompKw == null ? '' : " Din värmepump räknas också med efter solen: ungefär $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Du har själv angett att ${percent(pct)} av det som går in kommer ut igen. Det räknar appen med.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Batteri $nu vid senaste mätningen ($tijd), lägst $laag, högst $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Uppmätt medan appen var öppen, här eller i telefonen hos någon i hushållet.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Startad kl. $aan · klar runt kl. $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Startad kl. $aan · klar';
  @override
  String get akAllesKlaar =>
      'Allt är klart.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment är en oberoende app från Gala Apps. De nämnda tillverkarna har inte gjort, testat eller godkänt appen och ger ingen hjälp med den. Varumärkena tillhör sina ägare och står här bara för att säga vilken enhet du kan läsa av.";
  @override
  String get koppelAlleenEigen =>
      "Koppla bara en enhet som är din eller som du får hantera. Tillhör den din hyresvärd eller någon annan, fråga först. Kringgå aldrig ett lösenord eller annat skydd.";
  @override
  String get koppelGevorderden =>
      "För avancerade";
  @override
  String get koppelGevorderdenUitleg =>
      "De här enheterna läses via Modbus eller ett annat gränssnitt utan lösenord. Det slår du eller din installatör på själv. Läs varningen först.";
  @override
  String get koppelOpenWaarschuwing =>
      "Läs detta innan du slår på det här gränssnittet. Det har inget lösenord. När det är på kan alla enheter i ditt hemnätverk, även en gästs eller en infekterad enhet, läsa av din enhet och ibland också styra den. Öppna ingen port till den här enheten i din router. Stäng av gränssnittet igen när du inte längre använder kopplingen: att koppla från i SunMoment gör inte det. Tveksam? Låt det vara av; appen fungerar också utan koppling.";
  @override
  String get koppelOpenUit =>
      "Stäng av gränssnittet på din enhet igen när du inte längre använder det.";
  @override
  String get koppelNieuwLabel =>
      "Att koppla är nytt och ännu lite testat. Testet visar direkt om det fungerar hos dig.";
  @override
  String get koppelNieuwUitleg =>
      "Den här kopplingen är gjord efter tillverkarens dokumentation men är ännu inte bekräftad av en testrapport från en riktig enhet; testet nedan visar direkt om den fungerar hos dig.";
  @override
  String get koppelGarantieAlgemeen =>
      "Appen läser bara mätvärden och skickar inga inställningar till din enhet. Garantin är tillverkarens sak; titta i dina garantivillkor om du är osäker.";
  @override
  String get koppelGarantieMaker =>
      "Appen läser bara; titta i dina garantivillkor om du är osäker.";
  @override
  String get koppelGarantieBosch =>
      "Appen skapar en gång en åtkomstnyckel på din gateway och skickar inga andra inställningar. Att koppla från tar inte bort nyckeln från gatewayen. Titta i dina garantivillkor om du är osäker.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL skriver att allt missbruk avslutar garantin.";
  @override
  String get koppelGarantieAnker =>
      "Anker skriver att felaktig användning kan påverka garantin eller skada enheten.";
  @override
  String get koppelGarantieVictron =>
      "Victron tillhandahåller Modbus TCP i befintligt skick, gratis och utan garanti.";
  @override
  String get koppelGarantieFritz =>
      "AVM lämnar ingen garanti för det här gränssnittet och kan ändra det utan förvarning.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong skriver att du använder det här gränssnittet på egen risk och att SunStrong inte tar något ansvar för det.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber skriver att de inte garanterar stabilitet, hjälp eller kompatibilitet för egna integrationer som den här.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU skriver att du använder det här gränssnittet på egen risk och att det kan ändras.";
  @override
  String get vKoppelDruk =>
      "Enheten svarar, men ger inga data just nu. Den kanske håller på att starta. Försök igen om en minut.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Servern hos $merk ber appen att vänta. Försök igen om en kvart.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Servern hos $merk ger ett fel just nu. Det kan du inte göra något åt själv. Försök igen senare.";
  @override
  String get vKoppelKaartOnbekend =>
      "Enheten ger ett svar som appen inte känner till. Tryck här för att testa den igen.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Det här är inte huvudenheten i ditt EcoFlow-system. Skriv huvudenhetens IP-adress.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Din FRITZ!Box svarar, men ser ingen FRITZ!Smart Energy 250 just nu. Är den på och registrerad i din FRITZ!Box?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Enheten svarar, men har ingen färsk mätning just nu. Titta i enhetens egen app om den fortfarande mäter.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Medräknade dagar: $n av $van.";
  @override
  String vWaakhondHoog(int pct) =>
      "Dina paneler levererar runt ${percent(pct)} av vad appen väntar sig. Det är påfallande mycket. Stämmer antalet paneler och effekten per panel?";
  @override
  String get vWaakhondGrens =>
      "Du har angett en gräns för hur mycket du får mata in på nätet. Soliga dagar kan den gränsen bromsa dina paneler. Då är lägre produktion normalt.";
  @override
  String get vCsvLeeg =>
      "Det finns inga körningar i din logg än. Det finns alltså inget att dela.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Månad för månad';
  @override
  String get perMaandTelefoon =>
      'Det här är körningarna från den här telefonen.';
  @override
  String perMaandEerder(String sinds) =>
      'Appen vet inte längre vilken månad äldre körningar var. De räknas med i ”$sinds”.';
  @override
  String eersteBeurt(String maand) =>
      'Första körningen: $maand';
  @override
  String get balkonOvernemen =>
      'Jag har det här paketet';
  @override
  String get balkonOvernemenUitleg =>
      'Då planerar appen dina apparater efter solen på det här paketet.';
  @override
  String klokVerzetOp(String datum) =>
      '$datum ställs klockan om en timme. Titta här igen då: tiden kan vara en annan.';
  @override
  String meldTijdTip(String tijd) =>
      'Du startar oftast dina apparater runt kl. $tijd. Notisen kan komma strax före.';
  @override
  String meldTijdZet(String tijd) =>
      'Ställ notisen på kl. $tijd';
  @override
  String get nachtMeten =>
      'Räkna ut det med din elmätare';
  @override
  String get nachtMetenUitleg =>
      'Läs av mätaren när du går och lägger dig och när du stiger upp, med siffrorna efter kommat. Kör ingen tvättmaskin eller diskmaskin och ladda ingen bil under de timmarna. Visar den två värden? Lägg ihop dem.';
  @override
  String get nachtStandAvond =>
      'Mätarställning vid läggdags';
  @override
  String get nachtStandOchtend =>
      'Mätarställning på morgonen';
  @override
  String get nachtUren =>
      'Timmar emellan';
  @override
  String nachtUitkomst(String watt) =>
      'Då använder ditt hem ungefär $watt.';
  @override
  String get nachtKanNiet =>
      'Det kan inte stämma. Kontrollera värdena och timmarna igen.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Därför startar den runt kl. $echt och inte vid den bästa tiden, runt kl. $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Ställer du timern kl. $tijd startar den vid den bästa tiden.";
  @override
  String aiMorgenAan(String tijd) =>
      'Sätt på den i morgon kl. $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Ingen tid i dag för: $namen.' : 'Ingen tid i morgon för: $namen.'} Du vill inte ha något planerat mellan $van och $tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: i dag från ditt batteri, från $tijd" : "$name: i morgon från ditt batteri, från $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "$kw\u00A0kW över nu, tillräckligt för: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Timpriserna här är en prognos från $tijd. Det finns ingen nyare just nu, så priserna kan bli annorlunda.";
  @override
  String backupLogBestand(String bestand) =>
      "Saknar du äldre poster? Välj då ”$bestand”. Den är från innan loggen skadades.";
  @override
  String get logBeschadigd =>
      "En del av din logg var skadad och gick inte att läsa. Därför kan äldre poster saknas här. Från och med nu räknar appen vidare som vanligt.";
  @override
  String get opbrengstTitelDag =>
      "Fyll i vad dina paneler producerade";
  @override
  String get opbrengstVraagDag =>
      "Hur många kWh visar appen till din växelriktare för den här dagen?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Appen väntade $verwacht den dagen. Det är en stor skillnad. Stämmer siffran och dagen? Tryck då på ”$knop” en gång till.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Appen väntar nu ${percent(pct)} mindre. Det beror på dina svar på ”$vraag”."
      : "Appen väntar nu ${percent(pct)} mer. Det beror på dina svar på ”$vraag”.";
  @override
  String get tipLijnLijst =>
      "Häng tvätten ute en varm och solig dag i stället för att använda torktumlaren.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "Under de timmar som mättes väntade appen $kwh sol.";
  @override
  String csvBereik(int dagen) =>
      "Filen innehåller dina körningar från de senaste $dagen dagarna.";
  @override
  String bespaardBekend(String bedrag) =>
      "Sparat i de körningar där priset är känt: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Fasta timmar utan ström';
  @override
  String get stroomuitvalHint =>
      'Stängs strömmen av enligt ett schema? Fyll i timmarna.';
  @override
  String get stroomuitvalUitleg =>
      'Stängs strömmen av hos dig enligt ett schema? Fyll i de timmarna här. Då planerar appen ingenting under de timmarna och inte heller under kvarten före och efter. Ändras schemat? Ändra det här, för appen hämtar det inte själv.';
  @override
  String get stroomuitvalDagen =>
      'Vilka dagar?';
  @override
  String get stroomuitvalNacht =>
      'Fortsätter det efter midnatt? Välj då dagen då det börjar.';
  @override
  String get stroomuitvalGeenDag =>
      'Välj minst en dag.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: strömmen går före starten. Då kan timerns inställning försvinna. Ställ hellre in den efter kl. $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Strömmen är avstängd under de soliga timmarna enligt ditt schema ($uren). Därför planerar appen ingenting då.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Ingen tid i dag för: $namen. Appen planerar ingenting under dina timmar utan ström ($uren).'
          : 'Ingen tid i morgon för: $namen. Appen planerar ingenting under dina timmar utan ström ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Ingen ström enligt ditt schema: $uren.';
}
