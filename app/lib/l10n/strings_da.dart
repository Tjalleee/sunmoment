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

/// Danish plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.da, n, one: one, other: other);

final class StringsDa extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Der er kun sol i de timer, hvor appen ikke planlægger noget ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Det bliver nok ikke tydeligt mere solrigt ${isToday ? 'de næste dage' : 'efter i morgen'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Varmt vand: lad det varme op i dine billige timer ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Varmt vand: lad det varme op i de billigste timer ($window).";
  @override
  String get boilerZonderPanelen =>
      "Varmt vand: lad det varme op i de billigste timer.";
  @override
  String get boilerVoetZonderPanelen =>
      "Sæt ikke varmtvandsbeholderen under 60 °C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Starten er flyttet: din besked kl. $tijd er annulleret.";
  @override
  String get pHerinneringMislukt =>
      "Påmindelsen kunne ikke sættes. Prøv igen.";
  @override
  String get pHeroAllesGeregeld =>
      "Alt er klaret for i dag.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Mind mig om det i morgen kl. $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Du får en besked i morgen kl. $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: timeren rækker ikke så langt – indstil den i morgen fra kl. $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "Det sluttidspunkt er allerede passeret i dag. Vælg et senere tidspunkt.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Med $scheme er den strøm, du sender ud, cirka lige så meget værd som den strøm, du selv bruger. Tidspunktet betyder så mest for solen, ikke for din økonomi. Soltiderne bliver stående.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Med $scheme får du en fast pris for den strøm, du sælger, som er højere end prisen på strøm fra nettet. At bruge den selv giver så ingen penge, indtil ordningen slutter.";
  @override
  String get terugleverenLevertNiets =>
      "Her får du intet for den strøm, du sender ud på nettet. Hver kWh, du selv bruger, sparer den fulde strømpris.";
  @override
  String get terugleverenMinder =>
      "Her får du mindre for den strøm, du sælger, end strøm fra nettet koster. Det betaler sig altså at bruge den selv.";
  @override
  String get terugkoopEigen =>
      "Her står betalingen for strøm, du sender ud på nettet, i din egen aftale med dit elselskab. Indtast den ved dine priser ($instellingen → $stroomEnPrijs), så viser appen, hvad det giver at bruge strømmen selv.";
  @override
  String get regelPiekNetbedrijf =>
      "En del af din nettarif afhænger af, hvor meget strøm du bruger på én gang. Dit netselskab bestemmer, hvordan det måles. Mange store apparater på én gang gør den som regel dyrere.";
  @override
  String get regelPiekBlokken =>
      "En del af din nettarif afhænger af din aftalte effekt pr. tidsblok. Den er gennemsnittet af dine fem højeste kvarterer pr. tidsblok, målt fra oktober til september. Går du over, betaler du ekstra for overskridelsen. Mange store apparater på én gang gør den dyrere. Du kan bede dit netselskab om at ændre den aftalte effekt.";
  @override
  String get piekNotitieAlgemeen =>
      "Efter hinanden, ikke på én gang: så holder du dit højeste forbrug lavt og dermed en del af din nettarif.";
  const StringsDa();

  @override
  String get zonnig => 'Solrig dag';
  @override
  String get wisselend => 'Delvis sol';
  @override
  String get weinigZon => 'Kun lidt sol';

  @override
  String get vandaag => 'I dag';
  @override
  String get morgen => 'I morgen';
  @override
  String get besteMoment => 'Sol på dine paneler';

  @override
  String get deelKnop => 'Del med din husstand';
  @override
  String get deelOnderwerp => 'Solplan fra SunMoment';
  @override
  String get deelVoet => 'Skøn ud fra vejrudsigten, via SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'Solrigt' : 'Delvis sol'} ${isToday ? 'i dag' : 'i morgen'}, '
      'bedste tid $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: tænd nu, færdig omkring kl. $klaar.'
      : '$naam: start kl. $start, færdig omkring kl. $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      'Intet godt tidspunkt til store apparater ${isToday ? 'i dag' : 'i morgen'}.';
  @override
  String get geenVerwachting =>
      'Der er endnu ingen vejrudsigt for denne dag. Kig igen senere.';
  @override
  // Neutral on purpose: in winter a sunnier day may not come for weeks.
  String get bewaarDeWas => 'Kan det ikke vente? Så bliver det mest strøm fra nettet. Vælg helst eco-programmet: det bruger mindre strøm.';

  @override
  String weekdagKort(int weekday) =>
      const ['Man', 'Tir', 'Ons', 'Tor', 'Fre', 'Lør', 'Søn'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'mandag',
        'tirsdag',
        'onsdag',
        'torsdag',
        'fredag',
        'lørdag',
        'søndag',
      ][weekday - 1];
  @override
  String get komendeDagen => 'De næste dage';
  @override
  String get besteLabel => 'bedst';
  @override
  String get weekOnzeker => 'Jo længere frem, jo mere usikkert.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Vent med vasketøjet til ${isTomorrow ? 'i morgen' : weekdagLang(weekday)}: '
      'så er der mere sol, omkring $venster '
      '(${onzeker ? 'stadig usikkert' : 'skøn'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Det bliver nok ikke tydeligt mere solrigt '
      '${isToday ? 'de næste dage' : 'efter i morgen'}. Kan vasketøjet ikke '
      'vente, er ${isToday ? 'i dag' : 'i morgen'} omkring $venster din '
      'bedste chance (delvis egen solstrøm).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Vent med vasketøjet til ${weekdagLang(weekday)}${onzeker ? ' (stadig usikkert)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Bedste chance: $venster';
  @override
  String get kanaalWeek => 'Bedste vaskedag (vinter)';
  @override
  String get kanaalWeekUitleg =>
      'Søndag aften: ugens bedste vaskedag, i det mørke halvår';
  @override
  String weekTitel(int weekday) =>
      'Bedste vaskedag: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Mest sol omkring $venster. Stadig usikkert: kig i appen den morgen.';
  @override
  String get weerdata =>
      'Vejrdata: Deutscher Wetterdienst (DWD), ICON-verdensmodellen, licens CC BY 4.0, lavet om til egne vejrfiler af SunMoment (Bunny.net). På Android nogle gange som reserve via Bright Sky. For en del af stederne også DMI (HARMONIE DINI) og ECMWF (IFS open data), licens CC BY 4.0, og i USA NOAA (HRRR). Omregnet til solstrøm af SunMoment. Typisk solår pr. sted: PVGIS, © Den Europæiske Union.';
  @override
  String get opnieuw => 'Prøv igen';
  @override
  String get brandveilig =>
      'Af hensyn til sikkerheden: lad helst ikke apparater køre, mens du sover eller ikke er hjemme. Brug kun timeren, hvis det er sikkert for dit apparat. Sørg for at have en røgalarm, der virker.';
  @override
  String get teZonnig => 'Prognosen var for solrig';
  @override
  String get klopte => 'Passede fint';
  @override
  String get teSomber => 'Prognosen var for grå';
  @override
  String get bedanktKalibratie => 'Tak. Prognosen tilpasser sig.';
  @override
  String get batterijNotitie =>
      'Med et hjemmebatteri betyder timingen mindre: dit batteri gemmer allerede overskuddet.';
  @override
  String get stekkerbatterijNotitie =>
      'Med et plug-in-batteri kan timingen stadig betale sig: mens de varmer op, bruger vaskemaskine og opvaskemaskine langt mere, end batteriet leverer.';
  @override
  String get capaciteitNotitie =>
      'Ét ad gangen, ikke samtidig: så holder du din spids til kapacitetstariffen (Flandern) lav.';
  @override
  String get piekNotitie =>
      'Efter hinanden, ikke på én gang: så holder du din højeste spids i måneden lav.';
  @override
  String verouderdeData(String tijd) =>
      'Ingen forbindelse – dette er vejrudsigten fra $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Ingen ny vejrudsigt endnu – dette er vejrudsigten fra $tijd.';
  @override
  String get taalEnWeergave => 'Sprog og udseende';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Én retning kan højst have $max paneler. Fjern først paneler fra tagfladerne.';
  @override
  String get taalMeertalig => 'Sprog / Language';
  @override
  String get waarPanelen => 'Hvor sidder dine paneler?';
  @override
  String get panelenOpDak => 'På taget';
  @override
  String get panelenDakStekker => 'Tag + plug-in-solceller';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof på taget + $plug plug-in, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Tag';
  @override
  String get stekkerDeel => 'Plug-in-solceller';
  @override
  String deel(int n) => 'Del $n';
  @override
  String get geenAutoBoiler => 'Ingen elbil eller varmtvandsbeholder';
  @override
  String get omvormerVraag => 'Effekt på din inverter';
  @override
  String get omvormerUitleg => 'Hvor mange watt må dit anlæg levere? Det står '
      'på inverteren eller i vejledningen.';
  @override
  String get grpApp => 'App';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n panel', other: '$n paneler');
  @override
  String get timerBereikHint => 'Se, hvor højt tallet kan gå, fx 24 t.';
  @override
  String get checkGeplandUit =>
      'Ingen morgenbesked planlagt: den er slået fra. Slå den til under '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Ingen morgenbesked planlagt: din telefon er i en anden tidszone '
      'end dine paneler.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Sidst opdateret automatisk: $tijd. Det er for længe siden: '
      'Android holder appen tilbage.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: timer indstillet';
  @override
  String get alleenStekker => 'Kun plug-in-solceller';
  @override
  String get stekkerStand => 'Hvordan sidder de?';
  @override
  String get dakRechtop => 'Lodret (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Senere: $naam kl. $tijd';
  @override
  String get heroAllesAan => 'Alt er startet. Resten klarer sig selv.';
  @override
  String get statusStraks => 'Senere';
  @override
  String get statusVoorbij => 'Forbi';
  @override
  String boilerKlok(String from, String to) =>
      'Varmt vand: sæt tænd/sluk-uret til $from⁠–⁠$to. Det passer de næste uger.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Varmt vand: sæt dit tænd/sluk-ur til $from⁠–⁠$to nu.'
      '${clockChanged ? ' Uret er stillet en time om.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Gjort';
  @override
  String get boilerKlokSeizoen =>
      'Varmt vand: for lidt sol i disse uger. Lad det varme op om natten.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Nok sol i dag.' : 'Nok sol i morgen.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'Delvis sol til varmtvandsbeholderen ${today ? 'i dag' : 'i morgen'}: resten kommer fra nettet.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'Lidt sol tilbage til varmtvandsbeholderen ${today ? 'i dag' : 'i morgen'}: den varmer op med strøm fra nettet.';
  @override
  String stapVan(int n, int total) => 'Trin $n af $total';
  @override
  String besparingKop(String amount) => 'Ca. $amount om året';
  @override
  String get besparingModelKort =>
      'Fra 2027, hvis vaskemaskine, opvaskemaskine og tørretumbler kører på '
      'egen solstrøm (gennemsnitlig husstand).';
  @override
  String get besparingModelExtra =>
      'Med en elvandvarmer eller elbil kan det være 40⁠–⁠370 € '
      'om året.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Vaskemaskine, opvaskemaskine og tørretumbler kan tilsammen flytte ca. '
      '$kwh kWh om året til de solrige timer. En kWh, du '
      'selv bruger, er ca. $gap mere værd end en, du sælger.';
  @override
  String get besparingAlgemeenExtra =>
      'Med en elvandvarmer eller elbil kan det være meget mere.';
  @override
  String get wattPerPaneelKort =>
      'Watt pr. panel (står i dit tilbud, fx 430)';
  @override
  String get codeGekopieerd => 'Kode kopieret.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Widgetten hører til den fulde version.";
  @override
  String get beurtenVolledig =>
      "At holde styr på dine gange hører til den fulde version.";
  @override
  String get autoBoilerVolledig =>
      "Bil og varmt vand hører til den fulde version.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Prøveperioden slutter: $dag kl. $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Derefter stopper beskederne.";
  @override
  String get meldingenVolledig => 'Beskeder hører til den fulde version.';
  @override
  String panelenNaar(bool north) => north
      ? 'Panelerne vender nu mod nord, som det er normalt her.'
      : 'Panelerne vender nu mod syd, som det er normalt her.';
  @override
  String avondmeldingAan(String hhmm) =>
      'Aftenbeskeden er nu slået til ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'i går kl. $tijd';

  @override
  String get wasmachine => 'Vaskemaskine';
  @override
  String get vaatwasser => 'Opvaskemaskine';
  @override
  String get wasdroger => 'Tørretumbler';

  @override
  String eindtijd(String tijd) => 'Sæt sluttiden til $tijd';
  @override
  String startOm(String tijd) => 'Start kl. $tijd';
  @override
  String get momentVoorbij =>
      'For sent til en hel kørsel på solstrøm.';
  @override
  String get zetNuAan => 'Tænd den nu';
  @override
  String get geenApparaten =>
      'Vælg under $instellingen → $grpApparaten, hvilke apparater der skal planlægges.';
  @override
  String get drogerNaThuiskomst =>
      'Vi planlægger kun tørretumbleren, når nogen er hjemme, og ifølge dine indstillinger er ingen hjemme i dagens mest solrige timer.';
  @override
  String get alleenAlsThuis =>
      'Vi planlægger kun disse apparater, når nogen er hjemme, og ifølge dine indstillinger er ingen hjemme i dagens mest solrige timer.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Din timer rækker ikke så langt endnu. Indstil den i morgen fra kl. $tijd.'
      : 'Din timer rækker ikke så langt endnu. Indstil den fra kl. $tijd.';
  @override
  String get timerMorgenochtend =>
      'Din timer rækker ikke så langt endnu. Indstil den i morgen tidlig.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (h == 0) return 'en halv time';
    if (m == 0) return _plural(h, one: '$h\u00A0time', other: '$h\u00A0timer');
    // Update 1 (u1money, dim 28): CLDR "one" covers 0,5 and 1,5.
    return _plural(h + 0.5, one: '$h,5\u00A0time', other: '$h,5\u00A0timer');
  }

  @override
  String urenKort(int h) => '$h\u00A0t.';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Det bedste tidspunkt for dine apparater';
  @override
  String get welkomUitleg =>
      "Om morgenen fortæller appen dig, hvor mange timer du skal stille timeren på. Har du solceller, kører dit apparat så en solrig dag på egen sol: strøm fra dine egne paneler. Har du billige timer, viser appen dig dem.";
  @override
  String get welkomAutoBoiler => "Det virker også for din elbil og dit varme vand.";
  @override
  String get besparingModel =>
      'Fra 2027 sparer en gennemsnitlig husstand med solceller anslået '
      '10⁠–⁠70 € om året ved at køre vaskemaskine, '
      'opvaskemaskine og tørretumbler på egen solstrøm. Med en '
      'elvandvarmer eller elbil kan det være 40⁠–⁠370 € om året.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Vaskemaskine, opvaskemaskine og tørretumbler kan tilsammen flytte ca. '
      '50⁠–⁠220 kWh om året til de solrige timer. En kWh, du '
      'selv bruger, er ca. $gap mere værd end en, du sælger. Det er ca. '
      '$perYear om året. Med en elvandvarmer eller elbil kan det være meget mere.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '$amount €',
    Currency.chf => 'CHF $amount',
    Currency.gbp => '£$amount',
    Currency.dkk => '$amount kr.',
  };
  @override
  String get besparingZonderBedrag =>
      'Vaskemaskine, opvaskemaskine og tørretumbler kan tilsammen flytte ca. '
      '50⁠–⁠220 kWh om året til de solrige timer. Hvad det '
      'sparer, afhænger af forskellen mellem din elpris og det, du får for '
      'strøm, du sælger.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Med $scheme modregnes den strøm, du sælger, i den strøm, du køber. At '
      'køre på solen sparer så kun lidt på regningen, indtil ordningen '
      'ophører.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Har du stadig den gamle ordning ($scheme)?';
  @override
  String get oudeRegelingUitleg =>
      'Den er lukket for nye anlæg. Slå til, hvis dit anlæg stadig er med i den: så regner appen med den.';
  @override
  String get oudeRegelingAlleenGeld =>
      'Til: appen giver ikke længere pengeråd, for med denne ordning ændrer tidspunktet ikke meget på regningen. Soltimerne bliver.';
  @override
  String get land => 'Land';
  @override
  String get plaats => 'By';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Nederlandene',
    Country.be => 'Belgien',
    Country.de => 'Tyskland',
    Country.at => 'Østrig',
    Country.ch => 'Schweiz',
    Country.li => 'Liechtenstein',
    Country.lu => 'Luxembourg',
    Country.gb => 'Storbritannien',
    Country.fr => 'Frankrig',
    Country.dk => 'Danmark',
    Country.world => 'Andet land',
  };

  @override
  String get stap1Titel => 'Hvor er dine solceller?';
  @override
  String get stap1Uitleg =>
      "Til vejret og elpriserne der, hvor du bor. Ingen adresse, ingen GPS: en by i nærheden er nok.";
  @override
  String get weerdataKort =>
      'Vejr: DWD (CC BY 4.0), omregnet til solstrøm af SunMoment.';
  @override
  String get opbrengstLink =>
      'Passer skønnet? Indtast gårsdagens produktion';
  @override
  String get ritmeVraag => 'Hvor tit vil du have en besked?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => '${approxStart('2×')} om ugen',
        NudgeRhythm.some => '${approxStart('3×')} om ugen',
        NudgeRhythm.every => 'Hver solrig dag',
      };
  @override
  String get ritmeUitleg =>
      'Appen vælger de mest solrige af de kommende dage. Én besked gælder alle dine apparater.';
  @override
  String get meldingSub => 'På de mest solrige dage.';
  @override
  String startRond(String tijd) => 'Starter omkring kl. $tijd';
  @override
  String get thuiskomVraag => 'Hvornår kommer der som regel nogen hjem?';
  @override
  String get thuiskomWisselt => 'Det varierer';
  @override
  String get thuiskomAnderUur => 'Andet tidspunkt…';
  @override
  String get thuiskomUitleg =>
      'Så er vasken færdig, når du kommer hjem, stadig i solen. Tørretumbleren kører først, når der er nogen hjemme.';
  @override
  String proefNog(int days) =>
      _plural(days, one: 'Prøveperiode: $days dag tilbage', other: 'Prøveperiode: $days dage tilbage');
  @override
  String proefEindigtOm(String tijd) =>
      "Prøveperiode: slutter i dag kl. $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Prøveperiode: slutter i morgen kl. $tijd";
  @override
  String get proefVoorbijTitel =>
      'Din prøveperiode er slut';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Køb' : 'Køb for $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Købt før? Gendan dit køb.";
  @override
  String get gekocht =>
      'Købt. Tak for din støtte.';
  @override
  String get koopMislukt =>
      'Købet lykkedes ikke. Prøv igen senere.';
  @override
  String get koopWacht =>
      'Din betaling bliver stadig behandlet. Det kan tage lidt tid.';
  @override
  String get winkelWeg =>
      'Play Butik kan ikke nås lige nu. Åbn Play Butik, tjek at du er logget ind, og prøv igen.';
  @override
  String get geenAankoop =>
      "Intet køb fundet på denne Google-konto. Købte du med en anden konto? Vælg den konto i Play Butik, og tryk igen.";
  @override
  String get huisTitel =>
      'Husstand';
  @override
  String get huisUitleg =>
      'Forbind telefonerne i dit hjem. Så tæller ugekortet alles kørsler på egen sol, og du kan se, hvad andre allerede har startet. Alt er krypteret; vi kan ikke læse det.';
  @override
  String get huisStart =>
      'Vis min kode';
  @override
  String get huisCodeUitleg =>
      'Send denne kode til den anden i husstanden. Vedkommende indtaster den under $instellingen → $grpApp → $huisTitel → »$huisHebCode«. Del den ikke med andre: den, der har koden, kan se dit sted og dine indstillinger og ændre det, I deler.';
  @override
  String get huisCodeDelen =>
      'Del kode';
  @override
  String get huisHebCode =>
      'Jeg har en kode';
  @override
  String get huisCodeVeld =>
      'Kode fra din husstand';
  @override
  String get huisCodeFout =>
      'Koden passer ikke. Tryk på »$huisScan«, og ret kameraet mod QR-koden på den anden telefon, eller kopiér hele koden, og tryk på »$huisPlakken«.';
  @override
  String get huisCodeEigen =>
      'Det er denne telefons egen kode. Skriv koden fra den anden telefon.';
  @override
  String get huisKoppelenMislukt =>
      'Forbindelsen lykkedes ikke. Tjek internetforbindelsen, og prøv igen.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Der er ingen husstandskode i udklipsholderen. Kopiér hele koden, og indsæt igen.';
  @override
  String get huisBezigBijwerken =>
      'Opdaterer…';
  @override
  String get huisPlakken =>
      'Indsæt';
  @override
  String get huisKoppelen =>
      'Forbind';
  @override
  String get huisWelGekoppeld =>
      'Forbundet.';
  @override
  String get huisOntkoppelen =>
      'Afbryd forbindelse';
  @override
  String get huisOntkoppelenVraag =>
      'Vil du afbryde forbindelsen? De andre i husstanden ser så ikke længere dine kørsler. Det, de allerede har fået, bliver liggende.';
  @override
  String get huisNietGekoppeld =>
      'Ikke forbundet';
  @override
  String get huisBerichtOnderwerp =>
      'SunMoment: forbindelseskode';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Ikke forbundet endnu. Del koden med den anden telefon.'
      : 'Forbundet med $others ${_plural(others, one: 'anden telefon', other: 'andre telefoner')}';
  @override
  String huisLaatst(String when) => 'Sidst opdateret: $when';
  @override
  String huisBericht(String code) =>
      'Forbind din SunMoment med min: $instellingen → $grpApp → $huisTitel → $huisHebCode. Del ikke koden med andre.\n\n$code';
  @override
  String zonweekSamen(int runs) => 'Sammen $runs× på egen sol i denne uge';
  @override
  String get widgetProefVoorbij =>
      'Prøveperiode slut · åbn SunMoment';
  @override
  String get volledigTitel =>
      'SunMoment fuld version';
  @override
  String get eenmalig =>
      'Betal én gang, intet abonnement.';
  @override
  String get geenPlaatsGevonden => 'Ingen by fundet. Prøv en større by i nærheden.';
  @override
  String get schattingBewolking =>
      'Her måler vores vejrkilde ikke sollys. Vi skønner solen ud fra skydækket. Det er mindre præcist.';
  @override
  String get aantalPanelen => 'Antal paneler';
  @override
  String get richting => 'Hvilken vej vender panelerne?';
  @override
  List<String> get compass => const [
    'N',
    'NØ',
    'Ø',
    'SØ',
    'S',
    'SV',
    'V',
    'NV',
  ];
  @override
  List<String> get compassLong => const [
    'Nord',
    'Nordøst',
    'Øst',
    'Sydøst',
    'Syd',
    'Sydvest',
    'Vest',
    'Nordvest',
  ];
  @override
  String get tweedeKant => 'Hvilken vej vender den anden side?';
  @override
  String get meerDakvlakken =>
      'Paneler i mere end én retning';
  @override
  String get meerDakvlakkenUitleg =>
      'For eksempel øst og vest, eller et fladt og et skråt tag.';
  @override
  String dakvlak(int n) => 'Tagflade $n';
  @override
  String get dakvlakToevoegen => 'Tilføj del';
  @override
  String get dakvlakWeghalen => 'Fjern del';
  @override
  String get weergave => 'Udseende';
  @override
  String get themaSysteem => 'Som på din telefon';
  @override
  String get themaLicht => 'Lyst';
  @override
  String get themaDonker => 'Mørkt';
  @override
  String get verdelingVraag => 'Hvor mange paneler er der på hver side?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 ${_plural(n1, one: 'panel', other: 'paneler')} · '
      '$kant2: $n2 ${_plural(n2, one: 'panel', other: 'paneler')}';
  @override
  String get soortDak => 'Tagtype';
  @override
  String get dakSchuin => 'Skråt (${approx('35°')})';
  @override
  String get dakPlat => 'Fladt (${approx('12°')})';
  @override
  String get dakSteil => 'Stejlt (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Udfylder du det, regner appen mere præcist for dine paneler. Hvor mange kWh producerede de sidste år? Det står i appen til din inverter.';
  @override
  String get jaarOpbrengstKort => 'Sidste års produktion (valgfrit)';
  @override
  String get jaarOpbrengstFout => 'Skriv hele tallet, for eksempel 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Det tal er usædvanligt for disse paneler. Tjek antallet af nuller.';
  @override
  String get batterijVraag =>
      'Har du et batteri til din solstrøm?';
  @override
  String get batterijNee => 'Nej';
  @override
  String get batterijThuis => 'Hjemmebatteri';
  @override
  String get batterijStekker => 'Plug-in-batteri';
  @override
  String get batterijStekkerUitleg =>
      'Har du begge? Så vælg begge.';
  @override
  String get stap3Titel => 'Hvilke apparater skal køre på solstrøm?';
  @override
  String get timerVraag => 'Hvilken slags timer har din vaskemaskine?';
  @override
  String get timerVraagVaatwasser => 'Hvilken slags timer har din opvaskemaskine?';
  @override
  String get zelfdeTimerVaatwasser =>
      'Opvaskemaskinen har samme timer som vaskemaskinen';
  @override
  String get timerVraagDroger => 'Hvilken slags timer har din tørretumbler?';
  @override
  String get zelfdeTimerDroger => 'Tørretumbleren har samme timer som vaskemaskinen';
  @override
  String get eigenApparaatToevoegen =>
      'Tilføj dit eget apparat';
  @override
  String get eigenApparaatAanpassen =>
      'Dit eget apparat';
  @override
  String get eigenVoorbeelden =>
      'Hurtigt valg:';
  @override
  String get eigenNaam =>
      'Navn';
  @override
  String get eigenNaamHint =>
      'F.eks. bagemaskine';
  @override
  String get eigenVermogen =>
      'Hvor mange watt? Se mærkaten på apparatet.';
  @override
  String get eigenDuur =>
      'Hvor længe kører det?';
  @override
  String get eigenPiekDuur => 'Hvor længe varer den tunge del?';
  @override
  String get eigenPiekVraag =>
      'Hvornår bruger det mest strøm?';
  @override
  String get eigenPiekGelijk =>
      'Nogenlunde det samme hele tiden';
  @override
  String get eigenPiekBegin =>
      'Mest i starten (opvarmning)';
  @override
  String get eigenTimerVraag =>
      'Hvilken slags timer har det?';
  @override
  String get eigenWegVraag =>
      'Må det køre, når ingen er hjemme?';
  @override
  String get eigenNietVoor =>
      'Ikke til varmeblæser, kogeplade, frituregryde eller strygejern: de må ikke være tændt, uden at nogen er til stede.';
  @override
  String get weghalen =>
      'Fjern';
  @override
  String get wijzigingenBewaren => 'Gem ændringerne?';
  @override
  String get weggooien => 'Kassér';
  @override
  String get voorbeeldEbike =>
      'Elcykelbatteri';
  @override
  String get voorbeeldOntvochtiger =>
      'Affugter';
  @override
  String watt(int w) => '${w >= 1000 ? '${w ~/ 1000}.${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0time', other: '$h\u00A0timer');
    final ms = _plural(m, one: '$m\u00A0minut', other: '$m\u00A0minutter');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs og $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m min.';
    return m == 0 ? '$h t.' : '$h t. $m min.';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Færdig om … t.';
  @override
  String get timerStartOver => 'Start om … t.';
  @override
  String get timerEindtijd => clockTexts('Sluttid (fx færdig kl. 14:00)');
  @override
  String get timerGeen => 'Ingen timer';
  @override
  String get timerBereik => 'Hvor langt frem kan din timer indstilles?';
  @override
  String get thuisVraag =>
      'Er der som regel nogen hjemme om dagen, som kan tænde for apparaterne?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Ja: appen vælger dagens mest solrige tid til hvert apparat. Du '
          'tænder selv for det eller bruger timeren. Tørretumbleren kan også '
          'køre om dagen.'
      : 'Nej: vaskemaskinen og opvaskemaskinen får en timerindstilling, så de '
          'kører i solen, mens du er ude. Tørretumbleren venter, til du er '
          'hjemme: det er mere sikkert at være der, mens den kører. Med '
          'aftenbeskeden ved du aftenen før, hvordan du skal sætte timeren.';
  @override
  String get infoStekkerTitel => 'Hvad er plug-in-solceller?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Plug-in-solceller er nogle få paneler med deres egen lille inverter, '
      'for eksempel på altanen. ${general ? 'Hvor mange watt der er tilladt, er forskelligt fra land til land.' : 'Tilsammen må de højst levere $watts watt.'}\n\n'
      'Vælg under »$omvormerVraag«, hvor mange watt dit sæt må levere. Har '
      'du også paneler på taget? Så gælder det kun for plug-in-solcellerne, '
      'ikke for dit tag.';
  @override
  String get infoBatterijTitel => 'Hjemmebatteri eller plug-in-batteri?';
  @override
  String get infoBatterij =>
      'Hjemmebatteri: et stort batteri (ofte 5 til 15 kWh), som en '
      'installatør tilslutter fast. Det gemmer meget af din solstrøm i løbet '
      'af dagen.\n\n'
      'Plug-in-batteri: et mindre batteri (ofte 1 til 3 kWh), som du selv '
      'sætter i en stikkontakt. Det leverer som regel højst 800 watt. Hvor mange watt der er tilladt, er forskelligt fra land til land.\n\n'
      'Du kan have begge. Så vælg begge.\n\n'
      'Hvad betyder det for appen? Med et hjemmebatteri betyder timingen '
      'mindre: batteriet gemmer allerede overskuddet. Med kun et plug-in-'
      'batteri kan timingen stadig betale sig: en vaskemaskine bruger ca. '
      '2.000 watt, mens den varmer op, langt mere end batteriet leverer.\n\n'
      'Strømafbrydelse? Et batteri holder kun strømmen i dit hjem, hvis det er installeret med nødstrøm. Spørg din installatør.';
  @override
  String get infoThuisTitel => 'Hvorfor dette spørgsmål?';
  @override
  String get infoThuis =>
      'Dit svar ændrer planen sådan:\n\n'
      '• Ja: appen vælger den mest solrige tid til hvert apparat. Du tænder '
      'selv for det eller bruger timeren.\n\n'
      '• Nej: vaskemaskinen og opvaskemaskinen får en timerindstilling, så de '
      'kører i solen, mens du er ude. Appen planlægger kun tørretumbleren til, '
      'når du er hjemme: det er mere sikkert at være der. Med aftenbeskeden '
      'ved du aftenen før, hvordan du skal sætte timeren.\n\n'
      '• I løbet af dagen bruger dit køleskab, din router og andre apparater også solstrøm. '
      'Så er der mindre tilbage til vaskemaskinen. '
      'Når nogen er hjemme, er forbruget højere: appen regner med omkring 400\u00A0watt, ellers 250\u00A0watt. '
      'Derfor planlægger appen så lidt mere forsigtigt.';
  @override
  String get auto2Vraag => "Lader du også en elbil nummer to derhjemme?";
  @override
  String get auto2ThuisVraag => "Hvornår holder bil nummer to hjemme om dagen?";
  @override
  String get auto2Uitleg =>
      "Bil nummer to får den sol, der er tilbage, mens den første lader. De billige timer og beskeden hører til den første bil.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Bil nummer to: sæt ladestrømmen til $amps\u00A0A, fra kl. $from til $to. Ca. $kwh\u00A0kWh fra dit tag.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Bil nummer to: står den alligevel hjemme? Så fra kl. $from til $to med $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Bil nummer to: i dag er der for lidt sol tilbage efter den første bil."
      : "Bil nummer to: i morgen er der for lidt sol tilbage efter den første bil.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Bil: sæt din ladeboks eller bil-app til $amps A (ladestrøm), fra kl. $from til $to. Ca. $kwh kWh fra dit tag.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? 'Bil og varmt vand' : (car ? 'Elbil' : 'Varmt vand');
  @override
  String get autoNiet =>
      'Bil: der er ikke nok sol tilbage i dag. Oplad, når det passer dig.';
  @override
  String get autoVoorbij =>
      "Bil: solen er forbi for i dag. Oplad, når det passer dig.";
  @override
  String get boilerVoet =>
      "For lidt varmt vand om vinteren? Tilføj en ekstra blok om natten. Sæt ikke varmtvandsbeholderen under 60 °C.";
  @override
  String get autoVraag =>
      'Oplader du en elbil derhjemme?';
  @override
  String get autoGeen =>
      'Nej';
  @override
  String get auto1Fase =>
      'Ja, almindelig strøm (1\u00A0fase)';
  @override
  String get auto3Fasen =>
      'Ja, kraftstrøm (3\u00A0faser)';
  @override
  String get ampVraag =>
      "Hvor mange ampere pr. fase lader din bil med? Vælg det laveste af bil og ladeboks.";
  @override
  String get boilerVraag =>
      'Har du en varmtvandsbeholder med tænd/sluk-ur eller en varmepumpe med varmtvandsbeholder?';
  @override
  String get boilerGeen =>
      "Nej, eller ved ikke";
  @override
  String get boilerElektrisch =>
      'Elvandvarmer';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Solvarmebeholder med elpatron';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Varmepumpe (varmt vand) med eget tidsprogram";
  @override
  String get ja => 'Ja';
  @override
  String get nee => 'Nej';
  @override
  String get meldingKnop =>
      'Send mig en besked på solrige dage';
  @override
  String get zonderMelding =>
      'Vis min plan';
  @override
  String get verder => 'Næste';
  @override
  String get terug => 'Tilbage';
  @override
  String get klaar => 'Færdig';

  @override
  String get instellingen => 'Indstillinger';
  @override
  String get meldingen => 'Beskeder';
  @override
  String get ochtendmelding => 'Morgenbesked';
  @override
  String get tijdOchtendmelding => 'Tidspunkt for morgenbeskeden';
  @override
  String get tijdAvondmelding => 'Tidspunkt for aftenbeskeden';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Vælg et tidspunkt fra kl. 16:00. Den forsvinder ved midnat; planen står derefter i appen.');
  @override
  String get avondmelding => 'Aftenbesked: plan for i morgen';
  @override
  String get privacyBronnen => 'Privatliv og kilder';
  @override
  String get privacyTekst =>
      'Du behøver ingen konto. Appen sender os ingen oplysninger om dig, som vi kan læse. Vi kan kun læse en feedbackbesked, som du selv sender.\n\nTil vejret spørger din telefon selv om en vejrudsigt (data fra vejrtjenester som den tyske DWD). Vejrudsigten gælder dit eget sted, og appen kobler den sammen med dine egne solceller, dit tag og dine apparater. I alle lande spørger appen først vores egne vejrfiler hos Bunny.net (et europæisk firma). For at holde dit sted privat henter din telefon der vejret for et stort område. Ud fra det vælger telefonen selv vejrudsigten for dit eget sted, et felt på ca.\u00A010\u00A0km. Sådan får ingen dit præcise sted, og vejrudsigten er stadig lokal. Lykkes det ikke med vores vejrfiler, spørger en Android-telefon Bright Sky. Appen sender så dit sted, afrundet til et område på ca.\u00A010\u00A0km. Som ved enhver forespørgsel på internettet ser den vejrtjeneste, appen spørger, din IP-adresse.\n\nPå en iPhone eller iPad spørger appen kun vores egne vejrfiler hos Bunny.net om vejret, i alle lande.\n\nUden forbindelse bliver alle dine indstillinger på din telefon. Forbinder du din husstand, går dine egne kørsler krypteret via vores lille script hos Bunny.net; vi kan ikke læse dem. Forbinder du din husstand, går dit hjems indstillinger også krypteret med (fx dit sted, tag, apparater og aftale), så nogen i husstanden kan overtage dem med én knap. Vi kan ikke læse dem. Desuden kommer det med, hvilket apparat du i dag har markeret som »Allerede gjort«. Det tæller aldrig som en besparelse.\n\nMed en dynamisk elaftale henter din telefon også prisfilen for din priszone hos Bunny.net. I Australien (undtagen Western Australia og Northern Territory) er det filen for din NEM-region. Vælger du dit netselskab, henter den også dets tarif-fil. Din by sendes ikke med. Ved hver forespørgsel, også på Android, ser tjenesten din IP-adresse, som ved enhver hjemmeside.';
  @override
  String get privacyTekstKoppelen =>
      "Forbinder du en måler, inverter eller et batteri, aflæser din telefon den kun, mens appen er åben: som regel direkte på dit eget wifi, for nogle få mærker via producentens tjeneste med en nøgle, du selv laver der. Den nøgle går kun til den producent, ikke til os. Kobler du også din husstand, sendes enhedens adresse (uden nøgle) og dens målinger krypteret med.";
  @override
  String get privacyVerklaring => 'Hele privatlivspolitikken';
  @override
  String get ossLicenties => 'Open source-licenser';
  @override
  String get weerdataLicentie => 'Licens for vejrdata (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Beskeder er slået fra for SunMoment. Slå dem til i appindstillingerne.';

  @override
  String klaarRond(String tijd) => 'færdig omkring kl. $tijd, når du kommer hjem';

  @override
  String get gedaan => 'Startet';
  @override
  String get widgetMeerApparaten => 'Flere apparater';
  @override
  String mijlpaal(int n) => 'Milepæl: din $n. gang på egen solstrøm.';
  @override
  String zonweek(int n) => n == 0 ? 'Ikke på egen sol endnu i denne uge' : '$n× på egen sol i denne uge';
  @override
  String get huisVol =>
      'Denne husstand er fuld: der er plads til højst 8 telefoner. Gamle telefoner, der ikke er koblet fra, tæller stadig med i 90 dage. Vil du ikke vente? Tryk på »$huisNieuweCode«, og send den nye kode til de andre i husstanden.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Kan du ikke betale lige nu? Brug SunMoment gratis.";
  @override
  String get gratisVragenTitel =>
      "Brug SunMoment gratis";
  @override
  String get gratisVragenUitleg =>
      "Alle fortjener at bruge deres egen sol eller billige timer klogt, også når der er stramt med pengene i en periode. Hver kWh egen solstrøm, du selv bruger, skal du ikke hente fra elnettet. Derfor kan du også bruge SunMoment gratis. Du får det hele på denne telefon, uden spørgsmål.";
  @override
  String get gratisVragenUitleg2 =>
      "Går det bedre senere? Så kan du altid købe eller give drikkepenge ($instellingen → $volledigTitel). Sådan hjælper du også andre, der ikke har råd.";
  @override
  String get gratisVragenJa =>
      "Brug gratis";
  @override
  String get gratisGekozen =>
      "Du bruger SunMoment gratis. Dejligt, at du er med.";
  @override
  String get gratisGekozenKort =>
      "Du bruger SunMoment gratis.";
  @override
  String get tochKopen =>
      "Køb alligevel";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Kan du købe SunMoment nu?";
  @override
  String get gratisVraagTekst =>
      "Du har brugt SunMoment gratis i et stykke tid. Kan du betale for den nu? Med ét køb hjælper du appen videre og andre, der ikke kan betale. Det er også fint at fortsætte gratis; så ændrer intet sig.";
  @override
  String get gratisDoorgaan =>
      "Fortsæt gratis";
  @override
  String get nietMeerVragen =>
      "Spørg ikke igen";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Vejr: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Vejr: KNMI og den tyske vejrtjeneste (DWD)";
  @override
  String get knmiBron => "Kilde: KNMI, CC BY 4.0, bearbejdet";
  @override
  String bronBewerkt(String bron) =>
      "Kilde: $bron, bearbejdet";
  @override
  String weerKortVan(String namen) => 'Vejr: $namen';
  @override
  String get dmiBron => "Kilde: DMI, CC BY 4.0, bearbejdet";
  @override
  String get ecmwfBron =>
      'Denne tjeneste bygger på data og produkter fra European Centre for Medium-Range Weather Forecasts (ECMWF). Kilde: www.ecmwf.int, licens CC BY 4.0, bearbejdet af SunMoment. ECMWF hæfter ikke for fejl eller mangler i dataene, for deres tilgængelighed eller for skader ved brugen af dem.';
  @override
  String get noaaBron => "Kilde: NOAA (HRRR), bearbejdet";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Vælg dit mærke";
  @override
  String get koppelMerkNietInProef =>
      "Dette mærke er ikke med i denne test. Appen læser det ikke. Afbryd det her.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment har midlertidigt slået dette mærke fra på afstand. Appen læser ikke denne enhed nu. Så snart mærket er slået til igen, fortsætter det af sig selv; du behøver ikke gøre noget.";
  @override
  String get koppelNieuwereVersie =>
      "Disse forbindelser kommer fra en nyere version af appen. Opdater appen for at ændre dem.";
  @override
  String get koppelModbusWaarschuwing =>
      "Læs dette, før du slår Modbus til. Modbus har ingen adgangskode. Når det er slået til, kan enhver enhed på dit hjemmenetværk, også en gæsts eller en inficeret enhed, læse din inverter og på mange modeller også ændre indstillinger. Vælg »kun læsning«, hvis din enhed har det. Åbn ikke en port til denne enhed i din router. Bruger en ladeboks eller et energistyringssystem allerede Modbus, så spørg først din installatør. Slå Modbus fra igen, når du ikke bruger forbindelsen mere: »Afbryd« i SunMoment gør det ikke. I tvivl? Lad det være slået fra; appen virker også uden forbindelse.";
  @override
  String get koppelModbusZelfAan =>
      "Jeg slår det selv til";
  @override
  String get koppelModbusUit =>
      "Slå Modbus fra igen på din enhed, når du ikke bruger det mere.";
  @override
  String get koppelTesterMededeling =>
      "Du tester en prøveversion. Dette mærke er endnu ikke testet på en rigtig enhed. Appen læser kun måleværdier og sender ingen indstillinger. Skal du slå noget til på din enhed, så læs først advarslen ved det trin, og slå det fra igen efter testen, hvis du ikke vil beholde det. Slå aldrig en adgangskode fra til denne test. Går noget galt, eller er du i tvivl: Stop og skriv en mail til os. Det er gratis og frivilligt at være med; du kan altid stoppe.";
  @override
  String get koppelVerslagUitleg =>
      "Med »Send testrapport« sender du Gala Apps: mærke, model, firmware, port og afrundede måleværdier. Ingen IP-adresse og intet serienummer. Vi ser også det navn og den e-mailadresse eller det nummer, du sender fra. Vi bruger det til at forbedre forbindelsen og til at notere, at et mærke virker på en rigtig enhed. Din besked sletter vi senest efter 12 måneder; rapporten gemmer vi uden dit navn og din adresse. Det er frivilligt at sende; når du sender, giver du dit samtykke. Vil du trække dit samtykke tilbage eller have noget slettet? Skriv en mail til os.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Hvad kalder dit mærke det?";
  @override
  String get timerMerkIntro =>
      "Fra brugsanvisninger, vi har læst. Tryk på dit mærke.";
  @override
  String timerMerkNaam(String naam) =>
      "I brugsanvisningen hedder det »$naam«.";
  @override
  String timerMerkKies(String keuze) =>
      "Vælg i appen: »$keuze«.";
  @override
  String get timerMerkStapHalf =>
      "Denne maskine indstilles i trin på en halv time.";
  @override
  String get timerMerkStapUur =>
      "Denne maskine indstilles i trin på en time.";
  @override
  String timerMerkMax(String uren) =>
      "Du kan indstille op til $uren frem.";
  @override
  String timerMerkMin(String uren) =>
      "Den korteste tid er $uren.";
  @override
  String get timerMerkBron =>
      "Det her kommer fra mærkets brugsanvisning eller hjælpeside. En anden model kan virke anderledes. Se så i maskinens brugsanvisning.";
  @override
  String get timerHulpMerkNiet =>
      "Står dit mærke ikke her? Hvert mærke kalder det noget forskelligt. Se i maskinens brugsanvisning.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Kun når nogen er hjemme";
  @override
  String get thuisAlleenUit =>
      "Den må køre med timeren, når du er ude.";
  @override
  String get thuisAlleenAan =>
      "Så planlægger vi den kun, når nogen er hjemme. En dag hvor du er ude, venter den, til du kommer hjem.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: tænd lige før du går. Sol: ${approxPercent(pct)} (efter hjemkomst ${approxPercent(later)}). Kun hvis det er sikkert for dette apparat.";
  @override
  String zodraThuis(String name) =>
      "$name: tænd, så snart du kommer hjem. For hver time senere er der mindre sol.";
  @override
  String get avondMaaktNietUit =>
      "Når du kommer hjem, er solen næsten væk. Så er det lige meget, hvornår du tænder for noget.";
  @override
  String get eerderWegHint =>
      "Går du tidligere hjemmefra? Så lad beskeden komme tidligere.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: i dag er der ingen hjemme i dagtimerne."
      : "$names: i morgen er der ingen hjemme i dagtimerne.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "I morgen er der nogen hjemme, og der er meldt sol."
      : "${const ['På mandag', 'På tirsdag', 'På onsdag', 'På torsdag', 'På fredag', 'På lørdag', 'På søndag'][weekday - 1]} er der nogen hjemme, og der er meldt sol.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "Under »$tegel« står der, at der er nogen hjemme om dagen ${const ['om mandagen', 'om tirsdagen', 'om onsdagen', 'om torsdagen', 'om fredagen', 'om lørdagen', 'om søndagen'][weekday - 1]}.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Er du hjemme i weekenden? Angiv det under »$tegel«. Så planlægger vi også tørretumbleren på de dage."
      : "Er du hjemme i weekenden? Angiv det under »$tegel«. Så planlægger vi på de dage også det, der venter på, at nogen er hjemme.";
  @override
  String get weekendInstellen => "Indstil weekend";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Dit plug-in-batteri er fuldt omkring $tijd. Det, du tænder for derefter, kører på sol, der ellers ville gå ud på nettet.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Valgt af appen: dit plug-in-batteri ${kw == null ? '' : 'lader og aflader op til $kw kW og '}giver dit hus strøm, når det har brug for det. Giver det altid lige meget? Så er tidspunktet, efter at det er fuldt, endnu vigtigere.";
  @override
  String get accuStekkerGrootteVraag =>
      "Hvor stort er dit plug-in-batteri?";
  @override
  String get accuStekkerZonderGrootte =>
      "Uden størrelsen kan appen ikke sige, hvornår det er fuldt. Størrelsen står i batteriets app eller vejledning.";
  @override
  String get accuStekkerHint =>
      "Udfyld størrelsen, så siger appen, hvornår det er fuldt.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Regnet uden dit plug-in-batteri. Derfor står der intet beløb her. Udfyld størrelsen under $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Med dit plug-in-batteri tæller dette som besparelse: det, dit hus henter mindre fra nettet end med kørslen på et almindeligt tidspunkt (en start mellem $van og $tot). Appen regner det ud pr. halvtime, med dit batteri.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "På solrige dage peger din sol og de billige timer som regel på samme tid: omkring middag. Så hjælper denne plan dig også med en dynamisk elaftale.";
  @override
  String voorproefGeld(String money) =>
      "Med din pris er det ${approx(money)} værd om året.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Med din pris er det ${approx(money)} værd om året fra $year.";
  @override
  String get voorproefZonderKosten =>
      "Betaler du gebyr for solgt strøm? Skriv det ind, så regner appen det med.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'På 4 ud af 5 dage gav dine solceller højst ${percent(pct)} mere eller mindre end forventet. Det viser $dagen dage, du har skrevet ind.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Oplader du en elbil derhjemme, eller har du en varmtvandsbeholder? De bruger meget strøm. Så viser appen også de billigste timer til dem.'
      : boiler
      ? 'Oplader du en elbil derhjemme, eller har du en varmtvandsbeholder? De bruger meget strøm. Så planlægger appen dem også efter din sol.'
      : 'Oplader du en elbil derhjemme? Så fortæller appen også, hvornår opladning er billigst.';
  @override
  String get grootTijdschakelaar =>
      'Du indstiller tiden én gang. Den passer de næste uger.';
  @override
  String kanAltijdBij(String group) =>
      'Kan altid ændres under $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Bil: du kan lade fra kl. $from til $to, med $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Din dag indlæses…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Træk skærmen ned for at prøve igen.";
  @override
  String get verouderdOnlineVervolg =>
      "Du behøver ikke gøre noget: den nye prognose kommer af sig selv. Indtil da er planen mere usikker.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Dine indstillinger kan ikke læses";
  @override
  String get instellingenOnleesbaarTekst =>
      "Appen kan ikke læse dine indstillinger lige nu. Prøv igen. Virker det ikke? Så indstil appen forfra. Du kan også sende os en rapport.";
  @override
  String get opnieuwInstellen =>
      "Indstil forfra";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Korsika er ikke med endnu. Der gælder andre regler for strøm, du sender tilbage til nettet, end på det franske fastland.';
  @override
  String get tariefBandUitleg =>
      'Appen regner din besparelse ud med din pris for de billige timer ovenfor, ikke med denne pris.';
  @override
  String get tariefBandLeeg =>
      'Udfyld din pris for de billige og de dyre timer ovenfor.';
  @override
  String get tariefUurUitleg =>
      'Hvad du i gennemsnit betaler pr. kWh, med afgifter og moms. Altså ikke kun det, der lægges oven på spotprisen.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Til og med $jaar havde du stadig nettoafregning. Det, du gjorde dengang, tæller kun med for gebyret for salg."
      : "Til og med $jaar havde du stadig nettoafregning. Det, du gjorde dengang, tæller ikke med i penge.";
  @override
  String get koopPuntAuto => "Opladning af bilen i de billige timer";
  @override
  String get koopPuntKlein => "Hvornår din solstrøm er nok til opladning og små apparater";
  @override
  String get proefNietGestartKort => "Gratis prøveperiode ikke startet";
  @override
  String get proefWachtGoedkeuring =>
      "Den gratis prøveperiode venter stadig på godkendelse. Er det et barns konto? Så skal en forælder først sige ja på sin egen enhed. Du betaler intet for den.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Spotprisen er under nul ${isToday ? "i dag" : "i morgen"} fra $van til $tot. Alligevel er et andet tidspunkt billigere, fordi nettariffen er højere i de timer.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Spotprisen er under nul nu, indtil $tot. Alligevel er et andet tidspunkt billigere, fordi nettariffen er højere i de timer.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "I Tyskland er spotprisen under nul ${isToday ? "i dag" : "i morgen"} $uren.";
  @override
  String get deMeestalNl => "I Nederlandene er den som regel også det.";
  @override
  String get deMeestalBe => "I Belgien er den som regel også det.";
  @override
  String get deAdviesDynamisch =>
      "Med din dynamiske elaftale er det bedre ikke at sende strøm ud på nettet. Sluk om nødvendigt din inverter i dens app. Brug store apparater i de timer.";
  @override
  String get deAdviesVast =>
      "Med fast pris eller nettoafregning skal du ikke gøre noget. Brug bare din egen solstrøm.";
  @override
  String deGoedkoopst(String uren) =>
      "Efter den tyske pris er de tre billigste timer $uren. De er som regel også de billigste for dig.";
  @override
  String get deBron =>
      "Ud fra den tyske spotpris, ikke din egen pris. Kilde: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Kilde: tysk spotpris, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "I Østrig kan spotprisen så også komme under nul.";
  @override
  String get deKanOokCh =>
      "I Schweiz kan spotprisen så også komme under nul.";
  @override
  String get deKanOokCz =>
      "I Tjekkiet kan spotprisen så også komme under nul.";
  @override
  String get de51Nieuw =>
      "Nyere anlæg får måske ingen betaling for strøm, der sendes ud på nettet i de timer. Brug eller gem så din egen solstrøm.";
  @override
  String get de51Mogelijk =>
      "Er dit anlæg taget i brug den 25. februar 2025 eller senere? Så får du måske ingen betaling for strøm, der sendes ud på nettet i de timer. Brug eller gem så din egen solstrøm.";
  @override
  String get deNieuwVraag =>
      "Anlæg taget i brug den 25. februar 2025 eller senere";
  @override
  String get deNieuwUitleg =>
      "Så får du måske ingen betaling for strøm, der sendes ud på nettet i timer med en spotpris under nul.";
  @override
  String de60Voorstel(String watt) =>
      "Forslag: 60\u00A0% af effekten, $watt. Nye anlæg uden smartmåler må ofte ikke sende mere ud. Ret det, hvis det er anderledes hos dig.";
  @override
  String get deVanaf2027Vraag =>
      "Anlæg taget i brug den 1. januar 2027 eller senere";
  @override
  String get deVanaf2027Uitleg =>
      "Så må du ofte højst sende 50\u00A0% af effekten ud på nettet i stedet for 60\u00A0%.";
  @override
  String de50Voorstel(String watt) =>
      "Forslag: 50\u00A0% af effekten, $watt. Anlæg fra 2027 må ofte ikke sende mere ud, før der er sat en smartmåler med styreboks op. Ret det, hvis det er anderledes hos dig.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Forslag: 50\u00A0% af effekten, $watt. Anlæg fra 2027 på 20\u00A0kWp eller mere må ofte ikke sende mere ud, heller ikke med smartmåler. Ret det, hvis det er anderledes hos dig.";
  @override
  String get netUrenTitel =>
      "Billige nettimer (§ 14a, modul 3)";
  @override
  String get netUrenUitleg =>
      "Har du hos dit netselskab en tidsvariabel nettarif til din varmepumpe, ladeboks eller hjemmebatteri? Vælg dit netselskab. Står det ikke på listen, så indtast de billige timer fra selskabets prisblad.";
  @override
  String get netUrenOpRekening =>
      'På din elregning står det ved »Netzbetreiber«. Det kan være et andet selskab end dit elselskab.';
  @override
  String get netUrenZoek =>
      'Søg på navn eller sted';
  @override
  String get netUrenOmgeving =>
      'I dit område';
  @override
  String get netUrenAlle =>
      'Alle netselskaber';
  @override
  String netUrenVanafDag(String datum) =>
      "Fra $datum afhænger din nettarif af tidspunktet. Så planlægger appen i de billigere timer.";
  @override
  String get netUrenZelf =>
      'Appen har ikke selskabets timer. Indtast dem selv fra prisbladet.';
  @override
  String get netUrenToevoegen =>
      "Tilføj timer";
  @override
  String get netUrenGeen =>
      "Ikke udfyldt";
  @override
  String get deAdviesEigenApp =>
      "Se i din egen pris-app; er prisen negativ dér, er det bedre ikke at sende strøm ud på nettet.";
  @override
  String get gbMeterOpGmt => 'Min måler bliver på GMT hele året';
  @override
  String get gbWintertijdUren =>
      "Nogle målere bliver på vintertid (GMT) hele året. Så starter dine billige timer en time senere på uret om sommeren. Se på din regning, eller spørg dit elselskab.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Dit batteri lader langsommere, end din sol giver. Fra omkring $tijd går en del af din sol allerede ud på nettet: et godt tidspunkt for dine apparater.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Varmt vand: for lidt sol i disse uger. Lad din varmepumpe følge sit eget program.";
  @override
  String get warmtepompBoilerVoet =>
      "Har din varmepumpe et program, der af og til gør vandet ekstra varmt (mod legionella, en bakterie)? Lad det være slået til.";
  @override
  String get boilerBalkonDal =>
      "Varmt vand: dit altanpanel er for lille til vandvarmeren. Lad det varme op i dine billige timer.";
  @override
  String get boilerBalkonEenPrijs =>
      "Varmt vand: dit altanpanel er for lille til vandvarmeren. Tidspunktet gør ingen forskel for din regning.";
  @override
  String get boilerBalkonNacht =>
      "Varmt vand: dit altanpanel er for lille til vandvarmeren. Lad det varme op om natten.";
  @override
  String get uurEenheid => 't.';
  @override
  String get ogMeldingSchatting =>
      "Det er et skøn: appen ved ikke, hvor fuldt dit batteri er. Se efter, hvor fuldt det er, og skriv det i appen ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Til overs i dag: ${approxKwh(kwh)} til store apparater.'
      : 'Til overs i morgen: ${approxKwh(kwh)} til store apparater.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Kan det ikke vente? Så hold øje med batteriet.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'I morgen betyder tidspunktet ikke noget';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Dit batteri får næsten ingen sol i morgen.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Står der »spotpris« eller »variabel pris« i din aftale, eller viser dit elselskabs app en pris pr. time eller pr. kvarter? Så vælg »$contractUur«.";
  @override
  String get contractUurWel =>
      "Appen henter hver dag timepriserne for dit område og siger, hvornår dine apparater kører billigst.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Uret på din telefon går forkert. Sæt tiden til automatisk i telefonens indstillinger, så passer tiderne i appen.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Din aftenbesked er udeblevet ${_plural(n, one: 'én gang', other: '$n gange')} i de seneste dage. Ofte stopper telefonen appen for at spare på batteriet.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Virker, når beskeder er slået til ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (maskinens ur ikke stillet om endnu? Så $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Forklaring: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Tallet hører til dit tidligere bosted og tæller ikke med her. Ved du senere, hvad dine paneler producerede her på et år? Så skriv det.";
  @override
  String get wegVervangVraag =>
      "Du har allerede planlagt denne rejse. Vil du erstatte den med den nye?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Din plan kunne ikke laves lige nu. Det skyldes ikke din internetforbindelse. Prøv igen.";
  @override
  String get autoNietMorgen =>
      "Bil: der er ikke nok sol i morgen til at oplade. Oplad, når det passer dig.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Dit batteri: i morgen aften ${approxKwh(kwh)}${ochtend ? ', nok til næste morgen' : tot == null ? '' : ', nok til ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: i morgen aften på batteriet, fra kl. $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'I morgen gælder din lave pris hele dagen. Tidspunktet er ligegyldigt.';
  @override
  String get frSeizoenUren =>
      'I Frankrig kan dine billige timer være forskellige om sommeren og om vinteren. Tjek dem på din regning, når sæsonen skifter (1. april og 1. november).';
  @override
  String get landVraagPerioden =>
      'Viser din regning en anden pris pr. kWh for P1, P2 og P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'i dag $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Dag- og nattarif";
  @override
  String get tariefTijdvakken => "Tidsdifferentieret tarif";
  @override
  String get tariefNachtLaag => "Ekstra billig nattarif";
  @override
  String get tariefMiddag => "Billige middagstimer";
  @override
  String get tariefNetUren => "Tidsdifferentieret nettarif";
  @override
  String get salderenNaam => "nettoafregning";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Indløs en kode';
  @override
  String get huisTeGroot =>
      'Der er for meget at dele. Dine husstandsmedlemmer ser ikke nye kørsler fra denne telefon lige nu. Prøv igen senere.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "Kl. $tijd gav du niveauet: cirka $kwh\u00A0kWh. Derfra regner appen med det.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "Kl. $tijd viste dit forbundne batteri cirka $kwh\u00A0kWh. Derfra regner appen med det.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Det bedste tidspunkt for dine apparater: på egen sol eller i de billige timer."
          : zon
              ? "Det bedste tidspunkt for dine apparater: på egen sol."
              : "Det bedste tidspunkt for dine apparater: i de billige timer.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag kan en vask få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgen'} ${approxKwh(kwhNu)}. ${isToday ? 'I dag' : 'I morgen'} er der ikke et godt solrigt tidspunkt til dine apparater, men det er der sandsynligvis den dag.";
  @override
  String get regelNaVensterZon =>
      "Den passer ikke længere ind i den mest solrige del af dagen. Bagefter dækker solen stadig en stor del af kørslen; hvor meget, står ovenfor.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Hvornår skal jeg tænde?";
  @override
  String get inAgendaBestand =>
      "Del som kalenderfil";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Sammenligningen falder lidt ud til fordel for din egen aftale: appen lagde netop disse kørsler i aftalens billige timer.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Tiderne er efter uret derhjemme.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Vilkårene eller privatlivspolitikken er ændret. De står under $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Del dine billige timer (for eksempel til at printe)";
  @override
  String get koelkastTitel =>
      "Billige timer de næste 7 dage";
  @override
  String get koelkastVoet =>
      "De faste timer i din elaftale. Via SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Timepriserne for i dag mangler. Tjek dit internet, og prøv igen.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Vælg først dit land.";
  @override
  String get adStekkerTelt =>
      "Plug-in-solceller tæller også.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Til vejret der, hvor du er. Ingen adresse, ingen GPS: en by i nærheden er nok.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Tænder du et apparat? Tryk så på »$timer« eller »$aan«. Så tæller det med her.';
  @override
  String get dagenWeerLanger =>
      'Dagene bliver allerede længere igen.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Tallet hører til dine tidligere paneler og tæller ikke med nu. Ved du, hvad dine nuværende paneler producerede på et år? Så skriv det.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Tidligere kørsler regnes også med dine nuværende priser. Ændrer dine priser sig, ændrer beløbet sig også.";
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
      'Vent med dine apparater til ${isTomorrow ? 'i morgen' : weekdagLang(weekday)}: '
      'så er der mere sol, omkring $venster '
      '(${onzeker ? 'stadig usikkert' : 'skøn'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Det bliver nok ikke tydeligt mere solrigt '
      '${isToday ? 'de næste dage' : 'efter i morgen'}. Kan det ikke '
      'vente, er ${isToday ? 'i dag' : 'i morgen'} omkring $venster din '
      'bedste chance (delvis egen solstrøm).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Vent til ${weekdagLang(weekday)}${onzeker ? ' (stadig usikkert)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Bedste dag til dine apparater: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Det lykkedes ikke at gemme. Er din telefon fuld? Frigør lidt plads, og prøv igen.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'fra $van til $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Tak. Prognosen forbliver, som den er.";
  @override
  String get terugbetaaldBewaard => "Dine indstillinger og din log bliver gemt.";
  @override
  String allesWissenBewaar(String knop) =>
      "Det kan ikke fortrydes. Vil du gemme dine data? Så tryk først på »$knop«.";
  @override
  String allesWissenHuizen(String namen) =>
      "Dine andre huse slettes også: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Telefonen forlader også din husstand. De andre i husstanden beholder deres egne data.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Vil du blive ved med at få beskeder? Tryk her, eller åbn appen. Ellers stopper beskederne af sig selv.";
  @override
  String get laatsteVoorStilLente =>
      "Derefter får du højst én mere, når solen er tilbage til foråret.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Dine batterier er ${percent(a)} og ${percent(b)} fulde.";
  @override
  String get kanaalLopend =>
      "Igangværende kørsler";
  @override
  String get kanaalLopendUitleg =>
      "Hvornår et apparat er færdigt, mens det kører";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam færdig omkring kl. $tijd";
  @override
  String get snelWanneerKort =>
      "Hvornår?";
  @override
  String get snelWanneerLang =>
      "Vaskemaskine: hvornår?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Indstillinger → Batteri → Appstart → SunMoment → slå »Administrer automatisk« fra og slå alle kontakter til.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Indstillinger → Apps → SunMoment → Appens batteriforbrug → vælg »Ubegrænset«.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Indstillinger → Batteri → Strømbesparelse → Batteristyring for apps → SunMoment → slå »Tillad baggrundsaktivitet« til.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Hold fingeren på ikonet for SunMoment → Appinfo → Batteri → Batterioptimering → vælg »Ikke optimeret«.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Det kan du gøre";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Sammenlign din pris med et tilbud med billige timer. Med dine egne tal.";
  @override
  String get eenPrijsTipsUitleg =>
      "Sådan bruger du mindre strøm. Med kilde.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Kun en prøve: dine indstillinger forbliver, som de er.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Appen kan ikke læse denne fil. Vælg en fil, som SunMoment har lavet (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Søndag: ugens bedste vaskedag";
  @override
  String get weekKeuzeUitleg =>
      "Én besked søndag aften, kun når én dag er tydeligt mere solrig.";
  @override
  String get kanaalOverzicht =>
      "Overblik";
  @override
  String get kanaalOverzichtUitleg =>
      "Søndag aften: ugens bedste vaskedag. Den 1. i måneden: din forrige måned på egen sol.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "I går: forventet $verwacht, faktisk $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "I går forventede appen $verwacht. Hvad dine solceller faktisk gav, ved appen ikke.";
  @override
  String get recordSindsBegin =>
      "Ifølge prognosen den mest solrige dag, siden du begyndte at bruge appen.";
  @override
  String recordSinds(String datum) =>
      "Ifølge prognosen den mest solrige dag siden ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Besked ved lav pris";
  @override
  String get prijsMeldingUitleg =>
      "Højst én om dagen, kun i dagtimerne.";
  @override
  String get prijsMeldingNegatief =>
      "Spotpris under 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Din pris under $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Indtast din egen pris pr. kWh, så kan du også vælge din egen grænse.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Spotpris under 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Hvad du så betaler, afhænger af din aftale.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Lav pris: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Din pris er da under $grens pr. kWh, inkl. dine egne afgifter og tillæg.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Din telefon kunne ikke gemme nøglen til din måler lige nu. Prøv igen om lidt.";
  @override
  String get nietBewaard =>
      "Din telefon kunne ikke gemme det lige nu. Prøv igen om lidt.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Dit batteri får næsten ingen sol i dag.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Det virker: dine paneler giver $kw\u00A0kW nu.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Kontrol: passer reglerne i appen stadig? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Kontrol: hvilke mærker til forbindelse er midlertidigt slået fra? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Regler der hvor du bor";
  @override
  String get regelsUitleg =>
      "Disse regler gælder for dit sted. Ved hver regel ser du kilden, og hvornår vi tjekkede den.";
  @override
  String get regelsGeen =>
      "Appen har ingen egne regler for dit sted. Den regner med det, du selv udfylder.";
  @override
  String get regelsVerouderd =>
      "Nogle regler for dit sted er ikke blevet tjekket i lang tid. De kommer tilbage efter en opdatering af appen.";
  @override
  String get regelBesparing =>
      "Hvad en kWh egen sol sparer";
  @override
  String get regelRegeling =>
      "Afregningsordning for overskudsstrøm";
  @override
  String get regelOudeRegeling =>
      "Gammel afregningsordning for overskudsstrøm";
  @override
  String get regelPiek =>
      "Nettarif på dit højeste forbrug";
  @override
  String get regelSpitsuren =>
      "Spidslasttimer på nettet";
  @override
  String get regelStekker =>
      "Plug-in-solceller";
  @override
  String get regelFeestdagen =>
      "Helligdage med billige timer";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Listen for i år er ikke udkommet endnu. Indtil da regner appen en helligdag som en almindelig hverdag.";
  @override
  String regelTarief(String naam) =>
      "Tarif $naam";
  @override
  String regelNagekeken(String datum) =>
      "Tjekket den $datum";
  @override
  String get regelStatusGeldt =>
      'Gælder nu';
  @override
  String get regelStatusBesloten =>
      'Besluttet, gælder ikke endnu';
  @override
  String regelVanaf(String datum) =>
      "Gælder fra $datum";
  @override
  String get regelKloptNiet =>
      "Passer det ikke?";
  @override
  String regelFeedback(String id) =>
      "Regel $id passer ikke.\nHvad er anderledes?\nKender du den officielle kilde? Sæt linket her:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Målt af din måler i de foreslåede timer: $kwh fra din egen sol.";
  @override
  String get gemetenAlleenOpen =>
      "Kun målt, mens I dag var åben. Skønnet ovenfor tæller alle timer.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "En uge med lidt sol indtil nu. Kommer der en solrig dag, ser du den her.";
  @override
  String stekkerMinderDan(int watts) =>
      "Her skal dit sæt samlet levere mindre end $watts watt.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Din telefon kunne ikke læse nøglen til din måler lige nu. Prøv igen om lidt: forbindelsen bliver, som den er.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Her må solceller ikke sluttes til en stikkontakt med stik. Kun en autoriseret elinstallatør må tilslutte dem fast.";
  @override
  String get stekkerRegelsOnbekend =>
      "Vi kender ikke reglerne for altansæt i dit land. Hvor mange watt der er tilladt, og om du selv må sætte sættet i stikkontakten, er forskelligt fra land til land. Tjek de lokale regler, før du tilslutter det.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Har din Shelly en adgangskode? Så kan appen ikke læse den lige nu. Lad adgangskoden være slået til.";
  @override
  String get koppelStapHuawei =>
      "Bed din installatør om at slå Modbus TCP til i din Huawei-dongle eller inverter. Appen læser kun.";
  @override
  String get koppelStapSungrow =>
      "Bed din installatør om at slå Modbus TCP til i din Sungrow WiNet-S, eller brug inverterens LAN-port. Skriv IP-adressen her.";
  @override
  String get koppelStapOpenDtu =>
      "Lad læsning uden adgangskode være slået til i OpenDTU's sikkerhedsindstillinger.";
  @override
  String get koppelStapApsystems =>
      "Slå lokal tilstand til i AP EasyPower-appen. Appen læser via port 8050.";
  @override
  String get koppelStapMarstek =>
      "Slå Open API til i Marstek-appen. Virker det ikke, så spørg Marstek-support. Skriv batteriets IP-adresse her.";
  @override
  String get koppelStapHomey =>
      "Slå den lokale API til i indstillingerne for din Energy Dongle i Homey-appen. Der står IP-adressen også. Appen læser kun en måler uden kryptering, som i Nederlandene og Belgien.";
  @override
  String get koppelStapSparky =>
      "Den lokale API er slået til fra firmware 95 (Flint: 105). Du kan tjekke det i Chargee-appen: Profile → My House → Local API. Appen læser kun en måler uden kryptering, som i Nederlandene og Belgien.";
  @override
  String get koppelStapSmartGateways =>
      "Forbind gatewayen til dit wifi, som vejledningen fra Smart Gateways siger. Skriv gatewayens IP-adresse her; du finder den i din router. Appen læser port 82.";
  @override
  String get koppelStapEcoTracker =>
      "Skriv din EcoTrackers IP-adresse her; du finder den i din router. Ingen forbindelse? Tjek i everHome-appen, om Lokaler HTTP-Server er slået til.";
  @override
  String get aqKoppelStapAdres =>
      "Skriv enhedens IP-adresse her; du finder den i din router. Appen læser kun.";
  @override
  String get aqKoppelStapGoEController =>
      "Slå den lokale HTTP-API v2 til for din Controller i go-e-appen. Skriv Controllerens IP-adresse her. Appen læser kun elnettet og solcellerne.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Skriv din SmartEVSE's IP-adresse. Appen læser den måler, der hedder EV METER i menuen; står den på Disabled, er der ingen effekt at læse.";
  @override
  String aqKoppelMenu(String pad) =>
      "I producentens menu: $pad. På et andet sprog kan det hedde noget andet.";
  @override
  String get koppelStapEvcc =>
      "Skriv IP-adressen på den enhed, som evcc kører på, her; du finder den i din router. Appen læser dit hjemmebatteri, dine paneler og hvad din ladeboks lader nu fra evcc, port 7070. Den styrer intet. Har evcc en netmåler, læser appen også, hvad den måler.";
  @override
  String get koppelStapIammeter =>
      "Forbind din IAMMETER med dit wifi. Skriv dens IP-adresse her; du finder den i din router. Appen læser kun effekten, uden IAMMETERs cloud.";
  @override
  String get koppelStapIotawatt =>
      "Kald serien for din nettilslutning Grid og den for dine paneler Solar i IoTaWatt. Slå »Allow negative values« til for Grid, så appen ser, når du leverer til nettet. Er der en adgangskode på din IoTaWatt? Så kan appen ikke læse den lige nu. Behold adgangskoden.";
  @override
  String get koppelStapEchonet =>
      "Skriv IP-adressen på din HEMS-controller, dit hjemmebatteri eller din inverter her; du finder den i din router. Appen spørger via ECHONET Lite, hvad dine paneler, dit hjemmebatteri og din måler gør nu. Den styrer intet.";
  @override
  String get koppelStapAmsReader =>
      "Giv din AMS reader en fast adresse i din router, og skriv den IP-adresse her. Appen læser effekten direkte fra læseren, uden cloud. En adgangskode på læseren må gerne blive på.";
  @override
  String get koppelShellyKanalen =>
      "Læg alle kanaler sammen";
  @override
  String get koppelShellyKanalenHulp =>
      "Din Shelly har flere kanaler. Måler de tilsammen hele huset? Slå det til. Måler en kanal kun solpanelerne eller ét apparat? Lad det være slået fra.";
  @override
  String get koppelTekenOm =>
      "Byt om på plus og minus";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Et køb hører til din Apple-konto. Andre i husstanden med deres egen konto køber selv.";
  @override
  String get koopAccountGoogle =>
      "Et køb hører til din Google-konto. Andre i husstanden med deres egen konto køber selv.";
  @override
  String get geldTerugIos =>
      "Ikke tilfreds? Du kan bede Apple om at få pengene tilbage: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Prøveperiode ikke startet · åbn SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Forbind din måler eller inverter (test)';
  @override
  String get koppelProefUitleg =>
      'Nyt: appen læser kun med, på dit eget wifi. En testrapport hjælper os.';
  @override
  String get koppelStuurVerslag =>
      'Send testrapport';
  @override
  String get koppelVerslagVraag =>
      'Det virker. Vil du hjælpe os? Send den korte testrapport. Den indeholder ingen adresse eller serienummer.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (anslået)';
  @override
  String get heleDagUren => 'hele dagen';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Din strøm er billigere på faste tidspunkter. Uden appen kører en maskine ofte i de billige timer. Derfor står der intet beløb her. Indtast priserne pr. kWh for dine timer under $instellingen → $stroomEnPrijs; så regner appen beløbet ud.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Paneler under sne";
  @override
  String get sneeuwUitleg =>
      "I dag regner appen ikke med sol. Appen springer dagen over, når den lærer, hvor meget dine paneler giver.";
  @override
  String get sneeuwGezet =>
      "Paneler under sne: I dag regner appen ikke med solen.";
  @override
  String get buurDelen => "Fortæl det til en nabo med solceller";
  @override
  String get buurTekst =>
      "SunMoment fortæller, hvornår vaskemaskine og opvaskemaskine bedst kører på din egen solstrøm.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "$kw\u00A0kW til overs nu.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Sidste uge: $n ${_plural(n, one: 'gang', other: 'gange')} på din egen sol.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Måler";
  @override
  String get koppelGroepOmvormer =>
      "Inverter";
  @override
  String get koppelGroepBatterij =>
      "Batteri";
  @override
  String get koppelBatterijViaOmvormer =>
      "Sidder dit batteri på din inverter (for eksempel BYD)? Så forbind inverteren. Den viser også batteriet.";
  @override
  String get koppelIpNakijken =>
      "Tjek også, at IP-adressen er rigtig. Du finder den i din router eller i enhedens app.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Svarer ikke, selvom din anden enhed svarer. Er den tændt, eller har din router givet den en anden IP-adresse?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Bemærk: ifølge dens eget ur er denne måling fra $tijd. Får enheden stadig data, og går dens ur rigtigt?";
  @override
  String get koppelPoortDicht =>
      "Enheden er der, men lukker ikke appen ind. Forbindelsen er sikkert stadig slået fra.";
  @override
  String get koppelNacht =>
      "Det er mørkt nu. Nogle invertere sover så og svarer ikke. Prøv igen i løbet af dagen.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Til en P1-måler med den nye API (v2). Tryk på Test. Tryk derefter på knappen på din P1-måler, når appen beder om det.";
  @override
  String get koppelDrukKnop =>
      "Tryk nu kort på knappen på din P1-måler. Appen venter.";
  @override
  String get koppelKnopTeLaat =>
      "Der blev ikke trykket på knappen. Tryk på Test igen.";
  @override
  String get koppelCertFout =>
      "Denne enhed kan ikke bevise, at den er en ægte HomeWizard-måler. Appen taler ikke med den.";
  @override
  String get koppelSleutelWeg =>
      "Appen har ikke længere adgang til din måler. Tryk på Test, og tryk på knappen igen.";
  @override
  String get koppelStapKostal =>
      "Bed din installatør om at slå Modbus/SunSpec (TCP) til i din KOSTAL-inverter. Skriv IP-adressen her.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Mere om købet";
  @override
  String get liveMinderZon =>
      "Dine paneler giver lige nu mindre end ventet.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Din inverter melder en fejl. Se i dens egen app, eller ring til din installatør.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Hvad ville et hjemmebatteri gøre?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Med et batteri på $size\u00A0kWh: omkring ${oneOrRange(low, high)}\u00A0kWh om dagen fra batteriet til dit hjem de næste $n dage.";
  @override
  String get batterijCheckGeen =>
      "De næste dage er der for lidt sol til overs til at lade et batteri.";
  @override
  String get batterijCheckUitleg =>
      "Et skøn ud fra vejrudsigten og det forbrug, appen regner med (90\u00a0% brugbart, 89\u00a0% virkningsgrad). Ikke et købsråd og intet om tilbagebetalingstid.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Ud fra kilometer";
  @override
  String get autoKmVeld =>
      "Kilometer mellem to opladninger";
  @override
  String get autoVerbruikVeld =>
      "Din bils forbrug (kWh pr. 100\u00A0km, står på bilens skærm)";
  @override
  String get autoTweeAutos =>
      "To biler på én ladeboks? Læg det sammen, de lader.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Sådan ser en dag ud (eksempel)";
  @override
  String get voorbeeldLabel =>
      "Eksempel, ikke dit hjem";
  @override
  String voorbeeldDag(String from, String to) =>
      "En solrig dag. Det bedste tidspunkt for dine apparater er mellem $from og $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: tænd den kl. $at";
  @override
  String get voorbeeldUitleg =>
      "Sådan ser I dag ud. Når appen er sat op, regner den med dit sted, dine paneler og apparater. Beløb ser du først med dine egne oplysninger.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Smart stik (Shelly)";
  @override
  String get stekkerUitleg =>
      "Tænd et apparat med et Shelly-stik på dit eget wifi. Kun når du trykker på knappen, aldrig af sig selv. Ikke til tørretumbleren. Lad kun et apparat køre, når det er sikkert. Virker kun med et apparat, der selv fortsætter med det valgte program efter en strømafbrydelse. Prøv det først.";
  @override
  String stekkerAdres(String name) =>
      "Adresse på stikket til $name";
  @override
  String get stekkerKnop =>
      "Tænd via stik";
  @override
  String get stekkerFout =>
      "Stikket svarede ikke. Tænd selv for apparatet.";
  @override
  String get stekkerWachtwoord =>
      "Stikkets adgangskode (kun hvis du har sat en)";
  @override
  String get stekkerFoutWachtwoord =>
      "Stikket beder om en adgangskode, eller adgangskoden er forkert. Tænd selv for apparatet.";
  @override
  String get stekkerFoutGeweigerd =>
      "Stikket vil ikke tænde: det har beskyttet sig selv (for meget effekt, for varmt eller en spændingsfejl). Apparatet er ikke tændt.";
  @override
  String stekkerTimer(int minutes) =>
      "Stikket er tændt, men en timer på stikket slukker det af sig selv om $minutes min. Varer dit program længere, så slå den timer fra i Shelly-appen.";
  @override
  String get stekkerFoutHttps =>
      "Dette stik taler kun sikkert (HTTPS, som nye Shelly'er). Det kan appen endnu ikke på iPhone og iPad. Tænd selv for apparatet.";
  @override
  String get stekkerFoutAnder =>
      "En anden enhed end før svarer på denne adresse. Intet er tændt. Er det dit nye stik, så indtast adressen igen.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Anden SunSpec-inverter";
  @override
  String get koppelStapSma =>
      "Bed din installatør om at slå Modbus til i din SMA-inverter. Derefter læser appen uden adgangskode. Skriv IP-adressen her.";
  @override
  String get koppelStapSolarEdge =>
      "Bed din installatør om at slå Modbus TCP til i din SolarEdge-inverter; det virker kun via et netværkskabel. Der kan kun være én enhed forbundet ad gangen. Appen prøver selv port 1502 og 502.";
  @override
  String get koppelStapSunSpec =>
      "Bed din installatør om at slå Modbus TCP (SunSpec) til. Sig, at appen kun læser.";
  @override
  String get koppelStapVictron =>
      "På skærmen på din Victron GX: Settings → Integrations → Modbus TCP Server → til. Vælg kun læsning, hvis du kan vælge det.";
  @override
  String get koppelStapZendure =>
      "Tilføj HEMS i Zendure-appen, og luk det igen. Så slås den lokale API til.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Det virker: dit batteri er ${percent(pct)} fuldt nu.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Dit batteri er fuldt omkring kl. $tijd; tænd dine apparater efter det.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Forbind din måler eller inverter";
  @override
  String get koppelIntro =>
      "Har du en smart måler eller inverter på dit wifi? Så viser appen, hvad du faktisk producerer lige nu. Kun læsning, kun hjemme.";
  @override
  String get koppelZoeken =>
      "Søger efter målere, der melder sig på dit wifi…";
  @override
  String get koppelZoekOpnieuw =>
      "Søg igen";
  @override
  String get koppelNietsGevonden =>
      "Ingen måler melder sig på dit wifi. De fleste mærker gør det ikke: vælg dit mærke herunder.";
  @override
  String get koppelKiesMerk =>
      "Eller vælg dit mærke";
  @override
  String get koppelIpAdres =>
      "IP-adresse";
  @override
  String get koppelIpHulp =>
      "Den står i din routers app eller på enhedens lille skærm. Den ser ud som 192.168.1.23.";
  @override
  String get koppelTest =>
      "Test";
  @override
  String get koppelBewaar =>
      "Gem";
  @override
  String get koppelOntkoppel =>
      "Afbryd";
  @override
  String koppelLaatstGezien(String tijd) =>
      "sidst set $tijd";
  @override
  String get koppelNogNietGezien =>
      "ikke set endnu";
  @override
  String koppelGeluktTerug(String kw) =>
      "Det virker: din måler siger, at du sender $kw\u00A0kW ud på nettet nu.";
  @override
  String get koppelStapHomeAssistant =>
      "I Home Assistant skal du lave et langtidsgyldigt adgangstoken under din profil → Sikkerhed og sætte det ind nedenfor. Skriv IP-adressen på din Home Assistant (port 8123). Appen læser nettet, panelerne og batteriet, som dit energidashboard kender dem. Lav helst en separat bruger uden administratorrettigheder til det.";
  @override
  String get koppelStapYouless =>
      "Skriv IP-adressen på din YouLess; du finder den i din router. Appen læser effekten direkte fra YouLess, uden cloud. Har den en adgangskode? Så kan appen ikke læse den, for appen logger ikke ind. Lad adgangskoden være slået til.";
  @override
  String get koppelStapEsphome =>
      "Skriv IP-adressen på din SlimmeLezer eller en anden ESPHome-P1-læser. ESPHomes webserver skal være slået til; på SlimmeLezer er den slået til fra start. Appen læser kun effekten.";
  @override
  String get koppelStapPowerfox =>
      "Skriv IP-adressen på din poweropti og nedenfor enheds-ID'et fra etiketten. Den lokale forbindelse virker kun med den betalte powerfox PRO-tjeneste og firmware v2.02.07 eller nyere.";
  @override
  String get koppelStapWattwaechter =>
      "Skriv IP-adressen på din WattWächter. Har du slået API-sikkerhed til? Så sæt læsetokenet fra Einstellungen → API-Sicherheit ind nedenfor. Giver den ingen effekt, så lås først din målers PIN-kode op.";
  @override
  String get koppelStapSmaMeter =>
      "Skriv IP-adressen på din SMA Energy Meter eller Sunny Home Manager. Måleren sender selv sine målinger ud på dit netværk; din router skal lukke multicast igennem.";
  @override
  String get koppelStapFritz =>
      "Skriv IP-adressen på din FRITZ!Box (som regel 192.168.178.1) og en FRITZ!Box-bruger med rettigheden Smart Home; lav helst en separat bruger til det. Appen læser kun, hvad din FRITZ!Smart Energy 250 måler.";
  @override
  String get koppelStapTasmota =>
      "Skriv IP-adressen på din Tasmota-enhed. Til et smart stik lader du Måleværdi stå tom. Til en IR-læser på din måler skriver du navnet fra dit script, for eksempel SML.Power_curr. Er der en webadgangskode, så udfyld den.";
  @override
  String get koppelStapGoodwe =>
      "Slå Modbus TCP til i SEMS+-appen; inverteren skal være online imens. Virker det ikke, så spørg din installatør. Skriv din inverters IP-adresse her. Appen læser kun.";
  @override
  String get koppelStapAnker =>
      "Slå Modbus TCP til i Anker-appen under indstillingerne for tredjeparter (Three-Party Control). Skriv IP-adressen på din Solarbank eller Smart Meter her. Virker med Solarbank Max, XE og 4 E5000 Pro, ikke med Solarbank 1, 2 eller 3.";
  @override
  String get koppelStapPeblar =>
      "Lav et token til den lokale API under de avancerede indstillinger på din Peblars webside, og sæt det ind nedenfor. Skriv ladeboksens IP-adresse her. Firmware 1.6 eller nyere.";
  @override
  String get koppelStapGoE =>
      "Slå den lokale HTTP API v2 til i go-e-appen. Skriv IP-adressen på din ladeboks her. Appen læser kun, om bilen lader, og hvor hurtigt.";
  @override
  String get koppelStapNrgkick =>
      "Slå den lokale API til i NRGkick-appen. Skriv IP-adressen her. Har du sat et brugernavn og en adgangskode op til API'en, så udfyld dem.";
  @override
  String get koppelStapKebaP30 =>
      "Bed din installatør om at slå UDP-forbindelsen til med DIP-kontakt DSW1.3 inde i ladeboksen. Skriv IP-adressen her. Brug ikke Modbus samtidig.";
  @override
  String get koppelStapKebaP40 =>
      "Slå Modbus TCP til i KEBA eMobility-appen. Skriv IP-adressen på din ladeboks her. Brug ikke UDP-forbindelsen samtidig.";
  @override
  String get koppelStapCfos =>
      "Skriv IP-adressen på din cFos Power Brain. Har websiden en adgangskode, så udfyld bruger og adgangskode.";
  @override
  String get koppelStapWarp =>
      "Skriv IP-adressen på din WARP-ladeboks. Appen læser den indbyggede måler; en WARP uden måler giver ingen effekt.";
  @override
  String get koppelStapSessy =>
      "Skriv IP-adressen på din Sessy og brugernavnet og adgangskoden, der står på donglen. Appen læser batteriets opladning og effekt.";
  @override
  String get koppelStapSessyP1 =>
      "Skriv IP-adressen på din Sessy P1-dongle og brugernavnet og adgangskoden, der står på donglen. Appen læser, hvad du tager fra og sender ud på nettet.";
  @override
  String get koppelStapFenecon =>
      "Skriv IP-adressen på din FEMS. Læseforbindelsen følger med FEMS. Har du ændret gæsteadgangskoden? Så udfyld den nye nedenfor.";
  @override
  String get koppelStapIndevolt =>
      "Slå den lokale forbindelse (HTTP) til i Indevolt-appen. Skriv dit batteris IP-adresse her.";
  @override
  String get koppelStapEcoflow =>
      "Slå Modbus TCP til for din EcoFlow STREAM, som EcoFlow beskriver det. Skriv IP-adressen på dit systems hovedenhed her. Appen læser kun.";
  @override
  String get koppelStapBluetti =>
      "Slå Modbus TCP til på din BLUETTIs webside. Skriv IP-adressen her. Appen læser kun.";
  @override
  String get koppelStapBluettiMeter =>
      "Slå Modbus TCP til på websiden for din BLUETTI S Meter. Skriv IP-adressen her. Appen læser kun.";
  @override
  String get koppelStapHomevolt =>
      "Bed Tibber-support om at slå den lokale forbindelse til på din Homevolt. Skriv derefter IP-adressen og adgangskoden til din Homevolts webside her.";
  @override
  String get koppelWaaromInstallateur =>
      "Hvorfor via din installatør?";
  @override
  String get koppelWaaromZo =>
      "Hvorfor er det nødvendigt?";
  @override
  String get koppelWaaromSma =>
      "Modbus er slået fra fra fabrikken hos SMA. Det kan kun slås til med et installatørlogin, i samme menu som netindstillingerne, som SMA beskytter ekstra med Grid Guard-koden. Derfor gør din installatør det. Bagefter læser appen uden adgangskode.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec ligger i de udvidede indstillinger i din KOSTAL. De er ikke åbne for ejeren: login som installatør kræver installatørens servicekode. Bagefter læser appen uden adgangskode.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP er slået fra fra fabrikken. Det slås til i SolarEdge Go, installatørernes app, i menuen til idriftsættelse af inverteren. Derfor spørger du din installatør.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Godt at vide: en SolarEdge-inverter tillader kun én Modbus-forbindelse ad gangen, og kun via et netværkskabel. Bruger et hjemmebatteri, en energistyring, evcc eller en anden app allerede forbindelsen, kan kun én af de to forbinde: appen eller det system. Appen siger så, at den ikke kan nå inverteren. Forbind i så fald hellere det system (appen læser også evcc og Home Assistant) eller en separat måler, for eksempel P1 eller Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Port 502 til Modbus TCP er slået fra fra fabrikken på WiNet-S, og Sungrow anbefaler kun at slå det til, der er brug for. Sungrow siger ikke, om du som ejer selv må gøre det; din installatør kan.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP slås til i SEMS+-appen. GoodWe siger ikke, om det kan lade sig gøre med en almindelig ejerkonto. Lykkes det ikke for dig, kan din installatør gøre det. Appen læser kun.";
  @override
  String get koppelWaaromKebaP30 =>
      "DIP-kontakten sidder inde i ladeboksen. For at komme til den skal kabinettet af, og bag det er der netspænding. Det er et job for en elektriker: åbn ikke ladeboksen selv.";
  @override
  String get koppelWaaromHomevolt =>
      "Homevolts lokale forbindelse er slået fra fra fabrikken. Kun Tibbers support kan slå den til; de tjekker først, om det kan lade sig gøre for dit batteri. Bagefter vælger du selv en adgangskode til din Homevolts webside.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox åbner kun poweroptis lokale forbindelse med den betalte PRO-tjeneste. Uden PRO kan appen ikke læse din poweropti, heller ikke med det rigtige enheds-ID.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Appen læser kun. Med et token fra en separat bruger uden administratorrettigheder får appen ikke mere adgang end nødvendigt. Vil du stoppe, så slet det token eller den bruger i Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Fortæller appen, hvad du lige nu sender ud på eller henter fra nettet.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Fortæller appen, hvad dine paneler producerer lige nu.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Fortæller appen, hvor fuldt dit batteri er.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Fortæller appen, om din bil lader lige nu.";
  @override
  String get koppelZoekMerk =>
      "Søg efter dit mærke";
  @override
  String get koppelZoekGeen =>
      "Intet mærke fundet.";
  @override
  String get koppelZoekViaHub =>
      "Er dit mærke der ikke? Bruger du evcc eller Home Assistant, så forbind hellere det: de læser mange andre mærker.";
  @override
  String get koppelGHomeWizardVraag =>
      "Har du en HomeWizard-måler eller Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Appen kan ikke læse HomeWizard-enheder direkte. Læser du allerede din HomeWizard i din egen Home Assistant eller evcc? Så forbind det: appen læser din måler der.";
  @override
  String get koppelGHomeWizardAndere =>
      "Eller forbind en anden P1-læser, som appen kender:";
  @override
  String get koppelKlaarToken =>
      "Hav klar: IP-adressen og et token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Hav klar: IP-adressen og adgangskoden.";
  @override
  String get koppelKlaarLogin =>
      "Hav klar: IP-adressen, brugernavnet og adgangskoden.";
  @override
  String get koppelKlaarApparaatId =>
      "Hav klar: IP-adressen og enheds-ID'et fra etiketten.";
  @override
  String get koppelVraagModbusAan =>
      "Spørg din installatør, om Modbus TCP er slået til.";
  @override
  String get koppelSolarEdgeBezet =>
      "Bruger et andet system allerede Modbus-forbindelsen? Din SolarEdge tillader kun én ad gangen, og kun via et netværkskabel.";
  @override
  String get koppelStapKostalKsem =>
      "Slå »TCP Slave« til for Modbus på websiden for din KOSTAL Smart Energy Meter, og gem indstillingerne. Lykkes det ikke, så spørg din installatør. Skriv IP-adressen på din KSEM her. Appen læser kun. Lad krypteringen (TLS) for Modbus være slået fra; appen læser på port 502.";
  @override
  String get koppelStapNeurio =>
      "Skriv IP-adressen på din Neurio-sensor eller Generac PWRview; du finder den i din router. Appen læser sensoren på dit eget netværk, uden konto.";
  @override
  String get koppelStapSolakon =>
      "Din Solakon ONE skal være på dit netværk med Modbus TCP slået til. Skriv IP-adressen her; du finder den i din router. Appen ser kun elnettet, hvis der er tilsluttet en måler fra Solakon. Appen læser kun.";
  @override
  String get koppelStapSunEnergyXt =>
      "Slå den lokale tilstand til for dit batteri i SunEnergyXT-appen. Skriv dit batteris IP-adresse her; du finder den i SunEnergyXT-appen. Appen lytter kun og sender intet til batteriet. En test kan tage op til 11 sekunder. Så længe den lokale tilstand er slået til, kan SunEnergyXT-appen ikke styre batteriet, og ændringer af strategien via skyen er blokeret. Slå den lokale tilstand fra igen for at fortryde det.";
  @override
  String get koppelLoginFout =>
      "Enheden accepterer ikke adgangskoden eller tokenet. Tjek den, skriv den igen, og tryk på Test.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Din FRITZ!Box blokerer login et stykke tid efter en forkert adgangskode. Vent et par minutter, tjek adgangskoden, og tryk på Test.";
  @override
  String get koppelFritzStrooilicht =>
      "FRITZ!Smart Energy 250 ser strølys. Tjek, at den sidder lige og fast på målerens optiske port.";
  @override
  String get koppelFritzGeenWaarden =>
      "FRITZ!Smart Energy 250 får ingen værdier fra din måler lige nu. Sidder den på målerens optiske port? Prøv igen om et minut.";
  @override
  String get koppelSolakonMeter =>
      "Solakon-måler eller strømtang tilsluttet";
  @override
  String get koppelStekkerVraag =>
      "Hvad sidder bag dette stik? Appen bruger kun et stik til altanpaneler, aldrig som din nettilslutning.";
  @override
  String get koppelStekkerBalkon =>
      "Altanpaneler";
  @override
  String get koppelStekkerAnders =>
      "Noget andet";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Godt at vide: så længe den lokale tilstand er slået til, kan du ikke længere styre batteriet med SunEnergyXT-appen. Slår du den lokale tilstand fra igen, kan du det igen, men så kan denne app ikke længere læse batteriet.";
  @override
  String get koppelStapMennekes =>
      "Bed din installatør om at slå Modbus TCP-serveren til energistyringssystemer til i din ladeboks. Skriv IP-adressen på din ladeboks her. Virker med AMTRON 4You 500 og 4Business 700. Appen læser kun.";
  @override
  String get koppelWaaromMennekes =>
      "Ifølge MENNEKES' kvikguide må kun en uddannet elektriker slå Modbus TCP-serveren i ladeboksen til. Derfor beder du din installatør om det.";
  @override
  String get koppelStapSolarAssistant =>
      "SolarAssistants lokale API kræver en lokal adgangskode: vælg en under »Configuration → Configure local access«. Skriv din SolarAssistants IP-adresse her, og sæt et token fra din SolarAssistant ind nedenfor. Appen læser kun.";
  @override
  String get koppelStapSunStrong =>
      "Skriv IP-adressen på din PVS5 eller PVS6 her; du finder den i din router. Skriv serienummeret på din PVS nedenfor; det står i SunStrong Connect-appen eller på etiketten. Kræver firmware 2025.06 eller nyere på en PVS6, 2025.11 eller nyere på en PVS5. Appen læser kun.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong laver adgangskoden til din PVS' lokale API ud fra serienummeret. Appen regner den selv ud fra serienummeret og viser den aldrig. Kun den adgangskode bliver på denne telefon, i det sikre lager; serienummeret gør ikke.";
  @override
  String get koppelStapBosch =>
      "Virker med K 40 RF (MX400) fra Bosch, Buderus og IVT, firmware 15.00.01 eller nyere. Skriv gatewayens IP-adresse her; du finder den i din router. Skriv Login og Pass fra gatewayens etiket nedenfor. Tryk på knapperne WLAN og Wireless på gatewayen samtidig i 1 sekund (lysene blinker blåt), og tryk på Test inden for 5 minutter. Appen læser kun.";
  @override
  String get koppelWaaromBosch =>
      "Bosch beder én gang om Login og Pass fra etiketten og et tryk på knapperne: sådan viser du, at du kan komme til gatewayen. Appen bruger adgangskoden fra etiketten én gang til at få et token og gemmer den ikke. Kun tokenet bliver på denne telefon, i det sikre lager.";
  @override
  String get koppelKlaarSerienummer =>
      "Hav klar: IP-adressen og serienummeret på din PVS.";
  @override
  String get koppelKlaarLabel =>
      "Hav klar: IP-adressen samt Login og Pass fra gatewayens etiket. Du trykker også på to knapper på gatewayen.";
  @override
  String get koppelSerienummer =>
      "Serienummer";
  @override
  String get koppelLabelLogin =>
      "Login (etiket)";
  @override
  String get koppelLabelPass =>
      "Pass (etiket)";
  @override
  String get koppelDrukKnoppen =>
      "Tryk nu på knapperne WLAN og Wireless på din gateway samtidig i 1 sekund. Appen venter.";
  @override
  String get koppelKnoppenTeLaat =>
      "Der blev ikke trykket på knapperne. Tryk på Test igen.";
  @override
  String get koppelCertAnders =>
      "Denne enhed viser et andet certifikat end første gang. Derfor forbinder appen sig ikke med den. Har du skiftet enheden ud? Afbryd den, og kobl den til igen.";
  @override
  String get koppelGroepWarmtepomp =>
      "Varmepumpe";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Fortæller appen, hvad din varmepumpe bruger nu, og hvor varm din varmtvandsbeholder er.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Det virker: din varmepumpe bruger nu $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Det virker: vandet i din varmtvandsbeholder er nu $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Via internettet, med din egen nøgle";
  @override
  String get koppelGroepCloudUitleg =>
      "Til mærker, appen ikke kan læse på dit wifi, eller når det ikke virker. Du laver selv en nøgle på din konto hos mærket.";
  @override
  String get koppelWerktViaInternet =>
      "Virker via internettet: appen læser mærkets server, ikke enheden på dit wifi.";
  @override
  String get koppelStapFoxEss =>
      "Log ind på Fox ESS Cloud. Lav en API-nøgle i dit personlige center under API-administration. Vælg nedenfor den server, du logger ind på, og indsæt nøglen. Appen læser kun, højst én gang i minuttet.";
  @override
  String get koppelStapSenec =>
      "Log ind på developer.senec.com med din SENEC-konto. Abonner der på et produkt; så får du en abonnementsnøgle. Indsæt den nedenfor. Appen læser kun, højst én gang i minuttet.";
  @override
  String get koppelStapVictronVrm =>
      "Virker forbindelsen til din GX på dit wifi ikke, eller er du ikke hjemme? Så lav et access token i VRM og indsæt det nedenfor. Appen læser kun, højst én gang i minuttet.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Dataene går fra serveren hos $merk direkte til denne telefon, med din egen nøgle. Der er ingen server fra os imellem. Nøglen bliver kun på denne telefon, i dens sikre lager. Vil du stoppe? Afbryd her, eller slet nøglen på din konto hos $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Hav klar: en nøgle, du selv laver på din konto hos $merk.";
  @override
  String get koppelCloudSleutel =>
      "Din egen nøgle";
  @override
  String get koppelKiesInstallatie =>
      "Du har mere end én installation i VRM. Vælg nedenfor, hvilken appen læser; den testes med det samme.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Nøglen virker ikke (længere). Lav en ny på din konto hos $merk, indsæt den her, og tryk på Test.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oud bliver erstattet af $nieuw. Appen læser én enhed af hver slags.";
  @override
  String get koppelAdresKloptNiet =>
      "Denne adresse passer ikke. Den ligner 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Din nøgle virker, men der er intet anlæg på din konto hos $merk. Lav nøglen på den konto, dit anlæg hører til.";
  @override
  String get koppelFoxServerNakijken =>
      "Valgte du ovenfor den server, du logger ind på?";
  @override
  String get koppelViaInternetKort =>
      "via internettet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Nøglen er slettet fra denne telefon. Slet den også på din konto hos $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Afbryd?";
  @override
  String get koppelOntkoppelUitleg =>
      "Appen holder op med at læse og sletter nøglen eller adgangskoden fra denne telefon. Du kan forbinde igen senere.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Appen holder op med at læse. Du kan forbinde igen senere.";
  @override
  String get koppelToonSleutel =>
      "Vis teksten";
  @override
  String get koppelVerbergSleutel =>
      "Skjul teksten";
  @override
  String get koppelOpslaanVraag =>
      "Testen lykkedes. Vil du gemme denne enhed, før du går tilbage?";
  @override
  String koppelGekoppeld(String label) =>
      "Forbundet: $label. Appen viser nu dine rigtige målinger.";
  @override
  String get koppelTestBezig =>
      "Tester…";
  @override
  String get koppelNietOpIphone =>
      "Dette mærke virker ikke på iPhone endnu. Appen læser det ikke her.";
  @override
  String get koppelIntroCloud =>
      "Forbind din måler, inverter, dit batteri, din ladeboks eller varmepumpe. Så viser appen, hvad du faktisk producerer og bruger lige nu. Appen læser kun: de fleste mærker på dit eget wifi, nogle få via internettet med din egen nøgle.";
  @override
  String get koppelProefUitlegCloud =>
      "Nyt: appen læser kun med, på dit eget wifi eller via internettet med din egen nøgle. En testrapport hjælper os.";
  @override
  String get koppelSerienummerKort =>
      "Skriv hele serienummeret på din PVS, som på etiketten.";
  @override
  String get koppelGekoppeldKort =>
      "forbundet";
  @override
  String koppelGeluktWatt(String w) =>
      "Det virker: din måler viser nu $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Fundne mærker: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Mærkets server svarer ikke lige nu. Har du internet? Prøv igen om et par minutter.";
  @override
  String get onlineApparaatCloud =>
      "Din forbundne enhed, via mærkets server";
  @override
  String get onlineStuurtSleutel =>
      "Sendt: din egen nøgle til det mærke. Tilbage: målingerne fra din enhed.";
  @override
  String get eigenPrijsTitel =>
      "Din egen elpris";
  @override
  String get eigenPrijsNiet =>
      "Med din egen Tibber-konto";
  @override
  String get eigenPrijsUitleg =>
      "Har du en dynamisk aftale hos Tibber? Så log ind med din egen Tibber-konto. Appen planlægger så med din egen pris pr. kvarter, alt inklusive. Dette er en beta, kun i testversioner.";
  @override
  String get eigenPrijsWaarom =>
      "Hvorfor?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Priserne går fra Tibber direkte til denne telefon. Der er ingen server fra os imellem. Dit login forbliver krypteret på denne telefon. Vil du stoppe? Tryk på Afbryd her: appen sletter så dit login og dine priser. Slår du den krypterede backup af enhedsnøgler til, kommer dit login med i backuppen, krypteret med din adgangssætning. Din tilladelse trækker du helt tilbage i din Tibber-konto.";
  @override
  String get eigenPrijsInloggen =>
      "Log ind hos Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Efter login lander du på en side fra SunMoment. Kopiér adressen på den side, og indsæt den her.";
  @override
  String get eigenPrijsPlakVeld =>
      "Adresse efter login";
  @override
  String get eigenPrijsKoppel =>
      "Forbind";
  @override
  String get eigenPrijsGekoppeld =>
      "Forbundet. Appen planlægger med din egen pris.";
  @override
  String get eigenPrijsBron =>
      "Kilde: Tibber (din egen aftale)";
  @override
  String get eigenPrijsOntkoppel =>
      "Afbryd";
  @override
  String get eigenPrijsOpnieuw =>
      "Log ind hos Tibber igen for at blive ved med at bruge din egen pris.";
  @override
  String get eigenPrijsFout =>
      "Det lykkedes ikke at forbinde. Log ind igen, og indsæt den nye adresse.";
  @override
  String get eigenPrijsKiesHuis =>
      "Hvilket hjem?";
  @override
  String get eigenPrijsGeenHuis =>
      "Der er intet hjem i din Tibber-konto.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Din egen pris er under nul ${isToday ? "i dag" : "i morgen"} fra $van til $tot: så får du penge for den strøm, du bruger. Det, der alligevel skal køre, kan du starte da.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Din egen pris er under nul nu, indtil $tot: du får penge for den strøm, du bruger. Det, der alligevel skal køre, kan du starte nu.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Dine priser kendes indtil $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Dine priser for i dag kendes. Priserne for i morgen kommer som regel i løbet af eftermiddagen.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Dine priser for i dag og i morgen kendes.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Der er endnu ikke kommet priser fra Tibber. Appen prøver igen senere.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Din Tibber-pris er i $munt. Den valuta kan appen ikke håndtere endnu, så den planlægger uden din egen pris.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Din Tibber-pris er i $munt, men appen regner her i $hier. Derfor planlægger den uden din egen pris.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Det er ikke adressen efter login. Kopiér adressen på SunMoment-siden, og indsæt den her.";
  @override
  String get eigenPrijsGeweigerd =>
      "Du gav ikke Tibber tilladelse. Intet er forbundet.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber kan ikke nås lige nu. Prøv igen om lidt med den samme adresse.";
  @override
  String get eigenPrijsPlakken =>
      "Indsæt";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Afbryd?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Appen sletter dit Tibber-login og dine priser på denne telefon. Derefter planlægger den igen uden din egen pris.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Med priserne fra $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Kilde: $bron (hjemme hos dig)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Planlæg med priserne fra $bron";
  @override
  String get thuisPrijsVoor =>
      "Appen planlægger så med disse priser, ikke med de timepriser, den selv henter.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Appen læser dine elpriser på dit eget wifi, direkte fra $bron. De bliver på denne telefon. Appen bruger prisen, som $bron giver den. Er afgifter og tillæg ikke med? Så er beløbene i appen også uden.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Appen beder $bron om priserne.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron giver ingen priser. Indstil først din elpris der.";
  @override
  String thuisPrijsVast(String bron) =>
      "I $bron er prisen den samme hele dagen. For prisen er det så lige meget, hvornår du tænder for noget.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron beder om en adgangskode. Så kan appen ikke læse priserne.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron kan ikke nås lige nu. Appen kan kun læse priserne hjemme, på dit eget wifi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Appen kan ikke læse svaret fra $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron giver priserne i $munt. Appen kan ikke planlægge med den valuta.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron giver priserne i $munt, men appen regner her i $hier. Se efter, om valutaen i $bron er rigtig.";
  @override
  String get thuisPrijsDagNiet =>
      "Priserne for denne dag er ikke på denne telefon endnu.";
  @override
  String get thuisPrijsOpen =>
      "Åbn appen hjemme, på dit eget wifi. Så henter den dem.";
  @override
  String get onlineEigenPrijs =>
      "Din egen elpris, hos Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Sendt: dit eget Tibber-login. Tilbage: dine egne priser.";
  @override
  String get onlineViaInternet =>
      "En enhed, du har forbundet via internettet med din egen nøgle, står på denne liste.";
  @override
  String get koppelGroepLaadpaal =>
      "Ladeboks";
  @override
  String koppelGeluktLaden(String kw) =>
      "Det virker: din ladeboks lader nu med $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Bliver kun på denne telefon, i dens sikre lager.";
  @override
  String get koppelApparaatId =>
      "Enheds-ID";
  @override
  String get koppelWachtwoord =>
      "Adgangskode";
  @override
  String get koppelWachtwoordAlsAan =>
      "Adgangskode (kun hvis den er slået til)";
  @override
  String get koppelGebruiker =>
      "Brugernavn";
  @override
  String get koppelMeetwaarde =>
      "Måleværdi";
  @override
  String get koppelMeetwaardeHulp =>
      "Tom for et smart stik. For en målerlæser for eksempel SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Udfyld først nøglen eller adgangskoden.";
  @override
  String koppelGeluktAf(String kw) =>
      "Det virker: din måler siger, at du tager $kw\u00A0kW fra nettet nu.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Det virker: din inverter siger, at dine paneler giver $kw\u00A0kW nu.";
  @override
  String get koppelGelukt =>
      "Det virker: enheden svarer.";
  @override
  String get koppelStapHomeWizard =>
      "Slå den lokale API til for din P1-måler i HomeWizard-appen.";
  @override
  String get koppelStapFronius =>
      "Har du en Fronius GEN24? Åbn inverterens webside, gå til Kommunikation → Solar API og slå den til. Virker det ikke, så spørg din installatør.";
  @override
  String get koppelApiUit =>
      "Den lokale API er stadig slået fra.";
  @override
  String get koppelNietBereikbaar =>
      "Kan ikke nås. Er du på dit wifi derhjemme?";
  @override
  String get koppelToestemming =>
      "Må appen bruge dit hjemmenetværk? Slå Lokalt netværk til under Indstillinger → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Enheden giver et svar, appen ikke kender. Er det det rigtige mærke, du valgte? Så send os testrapporten herunder.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Denne enhed beder om en adgangskode. Appen logger ikke ind, så den kan ikke læse den lige nu.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Denne enhed beder om en adgangskode eller et token. Udfyld det nedenfor, og tryk på Test igen.';
  @override
  String get amKoppelBezet =>
      'Enheden svarer, men andre apps læser den lige nu. Prøv igen om et minut.';
  @override
  String get amKoppelMeterPin =>
      'Din WattWächter får endnu ingen effektmåling fra din måler. Sidder den på målerens optiske port? Giver den stadig intet, så lås først din målers PIN op.';
  @override
  String get amKoppelEsphomeNamen =>
      'Din ESPHome-læser har ingen sensorer med navnene »Power Consumed« og »Power Produced«. Appen læser kun de navne, som SlimmeLezer har dem.';
  @override
  String get amKoppelLocalNaam =>
      'Virker navnet ikke? Så skriv IP-adressen; du finder den i din router.';
  @override
  String get amKoppelShellyGeenEm =>
      'Denne Shelly har ingen energimåler, som appen læser. Appen læser en Shelly EM, 3EM, Pro 3EM, Pro EM eller EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Enheden svarer, men får ingen data fra din måler lige nu. Sidder den rigtigt på målerens port? Prøv igen om et minut.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant svarer, men dit energidashboard kender endnu ikke nettet, panelerne eller batteriet. Sæt dem op der, og tryk på Test igen.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Appen kan ikke finde den værdi i din Tasmota-enhed. Den giver: $paden. Skriv en af dem under Måleværdi.';
  @override
  String get koppelGeenThuisAdres =>
      "Det er ikke en adresse på dit eget wifi. Appen sender intet dertil.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Hvidevarer via Home Connect (beta)";
  @override
  String get hcUitleg =>
      "Til Bosch, Siemens, Neff, Gaggenau og Constructa. Appen ser, hvornår din vaskemaskine, tørretumbler eller opvaskemaskine er færdig.";
  @override
  String get hcWaarom =>
      "Du logger ind på Home Connects egen side, i din browser. Appen ser aldrig din adgangskode. Nøglen bliver på denne telefon. Kun hvis du slår den krypterede backup af enhedsnøgler til, kommer den med i backuppen, krypteret med din adgangssætning. Appen starter kun noget, når du trykker.";
  @override
  String get hcKoppel =>
      "Forbind Home Connect";
  @override
  String get hcCodeUitleg =>
      "Log ind på Home Connects side. Beder den om en kode? Så skriv denne kode:";
  @override
  String get hcOpenPagina =>
      "Åbn siden";
  @override
  String get hcKopieerCode =>
      "Kopiér koden";
  @override
  String get hcWachten =>
      "Venter på, at du logger ind…";
  @override
  String get hcVerlopen =>
      "Koden er udløbet. Prøv igen.";
  @override
  String get hcGeweigerd =>
      "Du gav ikke tilladelse. Intet er forbundet.";
  @override
  String get hcGekoppeld =>
      "Forbundet med Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect viser ingen vaskemaskine, tørretumbler eller opvaskemaskine.";
  @override
  String get hcKiesMachine =>
      "Hvilken maskine er det?";
  @override
  String get hcNietGekozen =>
      "Ikke valgt endnu. Tryk for at vælge.";
  @override
  String get hcOntkoppelVraag =>
      "Nøglen til Home Connect fjernes fra denne telefon. Dine maskiner mærker intet. Den tilladelse, du gav, gælder hos Home Connect, indtil du trækker den tilbage der.";
  @override
  String hcKlaarOm(String tijd) =>
      "Færdig kl. $tijd (ifølge din maskine)";
  @override
  String hcStartOm(String tijd) =>
      "Starter kl. $tijd (ifølge din maskine)";
  @override
  String hcNaAdvies(String duur) =>
      "Det er $duur senere end anbefalet.";
  @override
  String hcVoorAdvies(String duur) =>
      "Det er $duur før rådet.";
  @override
  String get hcZoalsAdvies =>
      "Det er præcis rådet.";
  @override
  String get hcGeenEindtijd =>
      "Din maskine har ingen sluttid endnu.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Sæt sluttiden til $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Sæt starttiden til $tijd";
  @override
  String get hcBevestigTitel =>
      "Indstil maskinen?";
  @override
  String hcBevestigEind(String tijd) =>
      "Din maskine starter det valgte program senere og er færdig kl. $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Din opvaskemaskine starter det valgte program kl. $tijd.";
  @override
  String get hcInstellen =>
      "Indstil";
  @override
  String get hcNietVerbonden =>
      "Din maskine er ikke forbundet med Home Connect lige nu.";
  @override
  String get hcBedieningUit =>
      "Slå fjernbetjening til på maskinen.";
  @override
  String get hcStartUit =>
      "Slå fjernstart til på maskinen. Den er slået til i omkring 24\u00A0timer.";
  @override
  String get hcLokaalBezig =>
      "Nogen bruger maskinens knapper lige nu. Prøv igen om lidt.";
  @override
  String get hcNietKlaar =>
      "Din maskine er ikke klar til at starte. Tænd den, og luk lågen.";
  @override
  String get hcGeenProgramma =>
      "Vælg først et program på maskinen.";
  @override
  String get hcGelukt =>
      "Færdigt. Din maskine er indstillet.";
  @override
  String hcFout(String tekst) =>
      "Home Connect melder: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect kan ikke nås lige nu. Prøv igen senere.";
  @override
  String get hcOpnieuwKoppelen =>
      "Forbindelsen virker ikke længere. Forbind Home Connect igen.";
  @override
  String get hcVernieuw =>
      "Læs igen";
  @override
  String get hcStaatWacht =>
      "Din maskine venter nu på starttidspunktet.";
  @override
  String get hcStaatDraait =>
      "Din maskine kører nu.";
  @override
  String get hcGeenStarttijd =>
      "Din maskine melder endnu ingen starttid. Se på maskinen, om tiden er indstillet.";
  @override
  String get hcNietInAccount =>
      "Denne maskine er ikke længere i din Home Connect-konto.";
  @override
  String hcVoegEerstToe(String machines) =>
      "I Home Connect: $machines. Tilføj dem først til dine apparater i appen.";
  @override
  String get hcOpslagSlot =>
      "Telefonens sikre lager kan ikke læses lige nu. Lås telefonen op, og prøv igen.";
  @override
  String get hcOntkoppelTitel =>
      "Afbryd?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: din vaskemaskine, tørretumbler eller opvaskemaskine (kun testversion)";
  @override
  String get onlineStuurtHomeConnect =>
      "Sendt: din nøgle til Home Connect, og tiden, når du indstiller den.";
  @override
  String liveOver(String kw) =>
      "$kw\u00A0kW til overs nu: et godt tidspunkt at tænde for noget.";
  @override
  String liveVanNet(String kw) =>
      "Du tager $kw\u00A0kW fra nettet nu.";
  @override
  String livePanelen(String kw) =>
      "Dine paneler giver $kw\u00A0kW nu.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Din bil lader nu med $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Dine biler lader nu samlet med $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "Den opladning kommer nu fra nettet, i en dyr time.";
  @override
  String get liveWachtAlsHetKan =>
      "Dine paneler giver lige nu meget mindre end ventet. Vent, hvis du kan.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Målt nu: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Dit batteri er ${percent(pct)} fuldt.";
  @override
  String get liveBatterijVol =>
      "Batteriet er fuldt: det, du tænder nu, kommer fra solen.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Grafer";
  @override
  String get grafiekStroom =>
      "Strøm";
  @override
  String get grafiekGisteren =>
      "I går";
  @override
  String get grafiekZon =>
      "Sol, målt";
  @override
  String get grafiekZonVerwacht =>
      "Sol, forventet";
  @override
  String get grafiekVanNet =>
      "Fra nettet";
  @override
  String get grafiekNaarNet =>
      "Til nettet";
  @override
  String get grafiekHuis =>
      "Hus";
  @override
  String get grafiekHuisUitleg =>
      "Huset er beregnet: net plus sol plus batteri.";
  @override
  String get grafiekBesteUren =>
      "Bedste timer";
  @override
  String get grafiekPrijzen =>
      "Elpriser";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Højere er dyrere. Du ser beløb, når du udfylder din egen pris pr. kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Under linjen er prisen under nul.";
  @override
  String get grafiekBatterij =>
      "Batteri";
  @override
  String get grafiekApparaten =>
      "Apparater";
  @override
  String get grafiekAuto =>
      "Opladning af bil";
  @override
  String get grafiekWarmtepomp =>
      "Varmepumpe";
  @override
  String get grafiekPerDag =>
      "Pr. dag";
  @override
  String get grafiek7Dagen =>
      "7 dage";
  @override
  String get grafiek30Dagen =>
      "30 dage";
  @override
  String get grafiekAlleenOpen =>
      "Målt, mens appen var åben.";
  @override
  String get grafiekGeenMeting =>
      "Målte grafer kommer, så snart du forbinder en måler, inverter eller et batteri.";
  @override
  String get grafiekNogNiets =>
      "Der er intet at vise endnu.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Sol: højest $kw kl. $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Fra nettet $vanNet, til nettet $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Batteri nu $nu, lavest $laag, højest $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: højest $kw, i dag $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Sol $zon, fra nettet $vanNet, til nettet $naarNet.";
  @override
  String get grafiekNu =>
      "Nu";
  @override
  String get grafiekGoedkoopsteUur =>
      "Billigste time";
  @override
  String get grafiekDeelsGemeten =>
      "Delvist målt";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct brugt selv";
  @override
  String get grafiekGemiddeldPerDag =>
      "Gennemsnit pr. dag";
  @override
  String get grafiekGemiddeld =>
      "Gennemsnit";
  @override
  String get grafiekSamenVandaag =>
      "Samlet i dag";
  @override
  String get grafiekTotNu =>
      "Indtil nu";
  @override
  String get grafiekNietGemeten =>
      "Ikke målt";
  @override
  String get grafiekToonTabel =>
      "Vis som tabel";
  @override
  String get grafiekVerbergTabel =>
      "Skjul tabel";
  @override
  String get grafiekKTijd =>
      "Tid";
  @override
  String get grafiekKDag =>
      "Dag";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Målt af din $bron kl. $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Så længe du har nettoafregning, sparer tidspunktet ingen penge."
        : "Så længe du har nettoafregning, sparer du kun gebyret for salg ved at bruge strømmen selv: ${approx(kosten)} pr. kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu Fra $vanaf er det ${approx(later)} pr. kWh mere værd at bruge strømmen selv end at sælge den.";
  }
  @override
  String opDag(int weekday) => const ['på mandag', 'på tirsdag', 'på onsdag', 'på torsdag', 'på fredag', 'på lørdag', 'på søndag'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Din telefon blokerer beskeder fra SunMoment.";
  @override
  String get betalingNogVerwerkt => "Din betaling bliver stadig behandlet. Det kan tage lidt tid.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Du skal ikke betale igen. Tryk senere på »$opnieuwKijken«.";
  @override
  String get opnieuwKijken => "Tjek igen";
  @override
  String get winkelBezig => "Arbejder, et øjeblik…";
  @override
  String get terugbetaaldTekst => "Den fulde version er slået fra: butikken viser ikke længere dit køb. Det sker efter en refusion, eller hvis butikken er logget ind med en anden konto.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "I dag betyder tidspunktet ikke længere noget.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Billigt i morgen: $venster.";
  @override
  String get geenWeerbericht => "Ingen vejrudsigt";
  @override
  String get geenWeerberichtTekst => "Når det virker igen, ser du dit tidspunkt.";
  @override
  String get meldTochThuistijd => "Giv besked alligevel, efter uret derhjemme";
  @override
  String meldingenTijdThuis(String plaats) => "Beskederne følger uret i $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Fra i morgen bliver det stramt med batteriet. Vask hellere i dag." : "Fra i morgen bliver det stramt med batteriet.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Fra i morgen: $woord til og med ${weekdagLang(weekday)}.";
  @override
  String get zonKomtNietOp => "Solen står ikke op her i disse dage.";
  @override
  String get gebruikGoedkopeUren => "Brug de billige timer.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Vent til i morgen." : "Vent til ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Skal det være i dag? $venster." : "Skal det være i morgen? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen dage gratis, derefter betaler du én gang, hvis du vil.";
  @override
  String get kiesEerstPlaats => "Vælg først din by.";
  @override
  String get kiesPlaatsUitLijst => "Tryk på din by på listen.";
  @override
  String get zonVoorbijVandaag => "Solen er forbi for i dag.";
  @override
  String get zonnigsteUrenVoorbij => "Dagens mest solrige timer er forbi.";
  @override
  String nogGratis(int days) => _plural(days, one: '$days dag gratis tilbage', other: '$days dage gratis tilbage');
  @override
  String get weerKort => "Vejr: den tyske vejrtjeneste (DWD)";
  @override
  String get prijsRedenMinstDuur => "Det billigste tidspunkt, der passer.";
  @override
  String get jaMeldHetMe => "Ja, giv mig besked";
  @override
  String get eenPrijsAnders =>
      "En anden aftale? Ret det her.";
  @override
  String get alElders => "Har du allerede SunMoment et andet sted?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Billigst";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Har du denne tarif: $naam? Billigt: $uren.";
  @override
  String get landVraagDureUren =>
      "Koster strøm mere på faste tidspunkter hos dig?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Mindre sol i morgen.";
  @override
  String get rekenhulpTitel => "Hvad er din egen strøm værd?";
  @override
  String get rekenhulpUitleg => "Skriv, hvad en kWh fra nettet koster, og hvad du får for en kWh, du sender ud. Så ser du, hvad en kWh fra dit eget tag er værd.";
  @override
  String get zelfGebruikGeenWinst => "Med din tarif sparer du ingen penge ved at bruge strømmen selv. Tidspunktet er ligegyldigt.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Her giver din solstrøm mere, når du sender den ud på nettet. Derfor står dine apparater i de billigste timer, ikke i solen.";
  @override
  String get boilerOpPrijs =>
      "Varmt vand: lad det varme op i de billigste timer, ikke i solen. Din solstrøm giver mere, når du sender den ud på nettet.";
  @override
  String get zonGelijkPrijsTelt =>
      "Her giver din solstrøm mindst det samme, når du sender den ud på nettet. Derfor står dine apparater i de billigste timer, ikke i solen.";
  @override
  String get boilerOpPrijsGelijk =>
      "Varmt vand: lad det varme op i de billigste timer, ikke i solen. Din solstrøm giver mindst det samme, når du sender den ud på nettet.";
  @override
  String get zonAllesVerkocht =>
      "Al din solstrøm bliver solgt. Det, du bruger derhjemme, kommer fra nettet. Tidspunktet er ligegyldigt for din regning.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Her giver strøm, du sender ud på nettet, mere, end strøm fra nettet koster. Tænd hellere dine apparater, når solen ikke står på dine paneler, for eksempel efter solnedgang${rond == null ? '' : ' (omkring $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Hellere efter solnedgang';
  @override
  String autoMorgenZon(String kwh) =>
      "I morgen giver dit tag bilen ca. $kwh\u00A0kWh. Lad i nat kun det, du skal bruge i morgen tidlig.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "elcykel", 'laptop' => "bærbar", 'phone' => "telefon eller powerbank", 'tools' => "batterier til værktøj", 'mower' => "robotplæneklipper", _ => id };
  @override
  String get kleineApparatenVraag => "Hvad oplader du gerne med solstrøm?";
  @override
  String get kleineApparatenUitleg => "I dag fortæller dig så, hvornår dine paneler giver nok til det. Effekten af hver lader er et skøn.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Fra $van til $tot giver dine paneler nok til: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Altananlæg";
  @override
  String get salderenKlopt => "Det passer";
  @override
  String get salderenAnders => "Hos mig er det anderledes";
  @override
  String get salderenToch => "Vil du alligevel køre på din egen sol?";
  @override
  String get salderenDagzinAan => "Vis det bedste tidspunkt";
  @override
  String get huisgenootVraag => "Bor du ikke alene? Forbind dem, du bor med: så ser I begge, hvad der allerede kører.";
  @override
  String get autoThuisVraag => "Hvornår holder bilen hjemme om dagen?";
  @override
  String get autoAlleenWeekend => "Kun i weekenden";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Ikke meget sol i dag. Vent til $dag." : "Ikke meget sol i morgen. Vent til $dag.";
  @override
  String batterijNietGerekend(String waar) => "Regnet uden hjemmebatteri. Har du et? Skriv det ind under $waar.";
  @override
  String salderenZin(String plaats) =>
      "I $plaats har du som regel nettoafregning: det, du sender ud, trækkes fra det, du køber. Tidspunktet ændrer så ikke meget på din regning.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Hvornår vil du høre det?';
  @override
  String get wanneerOchtend => 'Om morgenen';
  @override
  String get wanneerAvond => 'Aftenen før';
  @override
  String get wanneerMoment => 'Når det er tid';
  @override
  String get wanneerAllebei => 'Om morgenen og aftenen før';
  @override
  String get wanneerMomentUitleg => 'Beskeden kommer, når apparatet skal tændes.';
  @override
  String get kanaalDag => 'Dagens besked';
  @override
  String get kanaalDagUitleg => 'Det bedste tidspunkt for dine apparater';
  @override
  String get stilVraag => 'Appen har været stille et stykke tid, fordi du ikke har kigget forbi. Har du været væk?';
  @override
  String get stilTerug => 'Ja, jeg er tilbage';
  @override
  String get stilGeen => 'Helst ingen beskeder';
  @override
  String get ietsAnders => 'Noget andet?';
  @override
  String get balkonsetTelt => 'Et altananlæg tæller også.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Ikke meget sol i dag. Billigt: $venster.' : 'Ikke meget sol i morgen. Billigt: $venster.';
  @override
  String get proefVoorbijGrijs => 'Din prøveperiode er slut. I dag går du ikke glip af noget: der er ikke meget sol.';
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
      'Indstiller du den senere? Vælg den indstilling, der får den til at starte omkring $tijd.';
  @override
  String laatRondStarten(String tijd) => 'Lad den starte omkring $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Du ved ikke, hvilken timer maskinen har. Appen siger, hvornår den skal starte.';
  @override
  String regelTimerAanname(String uren) =>
      'Appen regner med en timer, der højst kan række $uren frem.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Mere';
  @override
  String get grpPlaatsPanelen => 'Sted og solceller';
  @override
  String get grpMeldingenThuis => 'Beskeder og hjemme';
  @override
  String get tipsTitel => 'Tips';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Her får du mere for din solstrøm, end strøm fra nettet koster. Så giver det ingen penge at bruge den selv. Derfor viser appen intet beløb.';
  @override
  String get maandBlokken =>
      'Her afhænger din pris af, hvor meget strøm du bruger om måneden, ikke af tidspunktet.';
  @override
  String get gratisTot24Kwh =>
      'I disse timer er højst 24\u00A0kWh om dagen gratis. Over det betaler du den laveste pris fra de andre timer. Se i din aftale.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Du har stadig nettoafregning til $jaar. Indtil da betyder tidspunktet ikke meget for din regning. Derefter: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Du har stadig nettoafregning til $jaar. Skriv ved afregningsprisen, hvad dit elselskab betaler pr. kWh for strøm, du sender tilbage. Det tæller fra $jaar. Ved du det ikke? Lad feltet stå tomt.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} brugt";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Heraf $kwh ekstra på grund af tidspunktet";
  @override
  String waaromGebruikt(String kwh) =>
      "Denne kørsel bruger $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Tænder du den nu, kører den helt på sol."
      : pct >= 50
          ? "Tænder du den nu, kører den mest på sol."
          : "Tænder du den nu, kører den delvis på sol.";
  @override
  String get faqTitel =>
      "Ofte stillede spørgsmål";
  @override
  String get faqNietErbij =>
      "Er dit spørgsmål ikke med? Send os en besked.";
  @override
  String get faqAlleenEngels =>
      "Svarene er indtil videre på engelsk.";
  @override
  String get aannameThuis =>
      "Appen går ud fra, at der er nogen hjemme om dagen.";
  @override
  String kloptNietPad(String a, String b) =>
      "Passer det ikke? Ret det under $a → $b.";
  @override
  String get perWeekAanname =>
      "Det er almindelige tal; du har ikke selv indtastet dem. Passer det ikke? Tryk på »$voorstelAanpassen«.";
  @override
  String get perWeekUitleg =>
      "Med disse tal vælger appen ugens mest solrige dage til hvert apparat. Dagens plan ændres ikke. En streg (–) betyder: intet tal endnu, så intet ugeforslag for det apparat.";
  @override
  String get tijdAanpassen =>
      "Ret tidspunkt";
  @override
  String get anderMoment =>
      "Startet på et andet tidspunkt";
  @override
  String get anderMomentUitleg =>
      "Vælg tidspunktet. Appen tæller solen på det tidspunkt.";
  @override
  String dagMeesteZon(String venster) =>
      "Mest sol omkring $venster.";
  @override
  String get dagPlanKomt =>
      "Planen med tider kommer dagen før, under »$morgen«.";
  @override
  String get zonKaartWaarom =>
      "Uden solceller ændrer solen ikke din regning. Appen ved ikke, om det regner.";
  @override
  String get plaatsGeenPostcode =>
      "Du kan ikke søge på postnummer. Skriv navnet på din by eller en større by i nærheden.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: på et fladt tag, skråt på et stativ. $dakPlatLiggend: panelerne ligger helt fladt.";
  @override
  String widgetStart(String tijd) =>
      "start $tijd";
  @override
  String get eenHuisgenoot =>
      "en i husstanden";
  @override
  String get terugOpDieTelefoon =>
      "Det kan kun fortrydes på den telefon.";
  @override
  String get zelfInvullen =>
      "Nej, jeg udfylder det selv";
  @override
  String get proefAppleVraagt =>
      "Apple beder dig derefter bekræfte et gratis køb. Du betaler ikke noget.";
  @override
  String proefStartIosLater(int dagen) =>
      "På iPhone og iPad starter du selv prøveperioden med knappen »${proefStartKnop(dagen)}« under $instellingen → $volledigTitel. Der bliver aldrig trukket penge automatisk.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Skriv til os via $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Se den fulde version";
  @override
  String get typJePlaats =>
      "Skriv din by";
  @override
  String get geenGpsRegel =>
      "Appen spørger ikke om din placering. Skriv bare din by.";
  @override
  String get huisgenootStart =>
      "Bruger en i husstanden allerede SunMoment? Scan eller indsæt koden";
  @override
  String get huisgenootStartGeen =>
      "Du er forbundet. Indstillingerne fra din husstand er her ikke endnu. Svar på spørgsmålene her.";
  @override
  String get huisgenootStartOffline =>
      "Intet internet. Prøv igen senere, eller svar selv på spørgsmålene.";
  @override
  String herinnerMeOm(String tijd) =>
      "Mind mig om det kl. $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "Du får en besked kl. $tijd.";
  @override
  String get gewoneDagLabel =>
      "Ingen vejrudsigt: dette er en almindelig dag på denne tid af året.";
  @override
  String get verwachtingTeOud =>
      "Din seneste vejrudsigt er mere end tre dage gammel og bruges ikke længere.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Timer på $uren · færdig omkring kl. $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Timer på $uren · starter omkring kl. $tijd";
  @override
  String get andersMenu =>
      "Andet tidspunkt";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Ingen besked i dag, og det er meningen. På en dag med nok sol hører du fra appen igen."
          : "Ingen besked i dag, og det er meningen. Du hører fra appen igen den første dag med nok sol. Forventet: $dag.";
  @override
  String get exportWeetJe =>
      "Ved du, hvor meget strøm du sendte tilbage til nettet sidste år? Så regner appen mere præcist.";
  @override
  String get invullen =>
      "Udfyld";
  @override
  String get welkomKlein =>
      "Ingen konto · et par korte spørgsmål";
  @override
  String get instellingenBewaard =>
      "Dine indstillinger er gemt.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Omkring dette tidspunkt skinner der meget sol på dine paneler. Så kører apparatet ${bijnaAlles ? 'næsten helt' : 'for en stor del'} på din egen strøm.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Jeg mangler (sæt et x i parentesen):\n[ ] timepriser i mit land\n[ ] at lade hjemmebatteriet fra nettet\n[ ] noget andet:\n";
  @override
  String get huisNogEenTelefoon =>
      "Forbind en telefon mere";
  @override
  String get huisWatGedeeld =>
      "Hvad bliver delt?";
  @override
  String get huisTelefoonNaam =>
      "Hvad hedder denne telefon?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Kun din husstand ser dette navn. For eksempel: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Forbundet med: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Mangler stadig på denne telefon";
  @override
  String get nieuweTelefoonUitleg =>
      "Et par ting kommer ikke med i filen. Ordn dem her.";
  @override
  String get nieuweTelefoonHuis =>
      "Var din husstand forbundet? Kobl først din gamle telefon fra, hvis det stadig kan lade sig gøre. Forbind så denne telefon igen.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Forbind denne telefon";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "Fra ${datumKort(eind)} får du mindre for den strøm, du sender ud på nettet. Så hjælper denne app dig mest.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'I dag' : 'I morgen'} $venster er strøm meget dyrere end normalt.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'I dag' : 'I morgen'} betyder tidspunktet ikke ret meget.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Mellem kl. $van og $tot koster det dig penge at sende strøm ud på nettet. Brug så meget som muligt selv.";
  @override
  String get uurWilIk =>
      "Fortæl os, at du ønsker det";
  @override
  String get contractCheckAuto =>
      "Bilen tæller ikke med. Den gør nok den største forskel hos dig.";
  @override
  String get contractCheckGroot =>
      "Hjemmebatteriet og varmepumpen tæller ikke med. Resultatet gælder kun vaskemaskinen, opvaskemaskinen og tørretumbleren.";
  @override
  String get tariefStaatOp =>
      "Står på din årsopgørelse.";
  @override
  String tariefResultaat(String gap) =>
      "At bruge strømmen selv er nu ${approx(gap)} pr. kWh mere værd end at sælge den.";
  @override
  String get exportPerUur =>
      "Jeg får en ny pris hver time for den strøm, jeg sælger";
  @override
  String get exportPerUurUitleg =>
      "Appen regner så time for time med spotprisen. Gebyrer eller tillæg fra dit elselskab kender appen ikke: beløbet er et skøn. Får du en fast pris for den strøm, du sælger? Så lad dette være slået fra.";
  @override
  String get uurTerugGeenBedrag =>
      "Du får en ny pris hver time for den strøm, du sælger. Appen kan kun regne beløbet ud for i dag, med dagens priser og din egen pris pr. kWh. Derfor ser du kWh her og intet beløb.";
  @override
  String somUurTerug(String gap) =>
      "Du får en ny pris hver time for den strøm, du sælger. Appen sammenligner med et almindeligt tidspunkt på dagen: din egen pris i gennemsnit over dagen minus spotprisen i de solrige timer, vægtet efter hvor meget sol der er. I dag er det $gap pr. kWh. Dit elselskabs gebyrer for salg af strøm kender appen ikke.";
  @override
  String get tariefKostenHoe =>
      "Hvordan betaler du for at sælge strøm?";
  @override
  String get tariefKostenPerKwh =>
      "Pr. kWh";
  @override
  String get tariefKostenVast =>
      "Fast beløb pr. måned eller trin";
  @override
  String get tariefKostenVastUitleg =>
      "Et fast beløb tæller appen ikke med pr. kørsel: én vask i solen ændrer det ikke. Sælger du mindre strøm, kan du dog komme ned på et lavere trin.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Resten (${approxKwh(kwh)}) kommer fra nettet." : "Resten (${approxKwh(kwh)}): fra kl. $from til $to.";
  @override
  String get autoOp1FaseMeer =>
      "På 1 fase kommer der mere fra dit tag.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Bil: der er kun lidt sol til overs ${today ? 'i dag' : 'i morgen'}. Skal du oplade alligevel? Der er mest sol fra kl. $from til $to.";
  @override
  String get ampMinUitleg =>
      "Kan ladestrømmen ikke sættes lavere? Vælg så den samme som ovenfor.";
  @override
  String get autoDeelsNet =>
      "En del kommer fra nettet.";
  @override
  String get autoZelf =>
      "Ja, min ladeboks klarer det selv";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Varmt vand: sæt varmepumpens varmtvandsprogram til kl. $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Valgt af appen: på en dag med vejrudsigt tæller temperaturen. Fra 18\u00A0°C regner appen med ingenting, ved frost med hele effekten, derimellem med en del.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Står bilen alligevel hjemme? Så fra kl. $from til $to med $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Dit batteri: i aften ${approxKwh(kwh)}${ochtend ? ', nok til i morgen tidlig' : tot == null ? '' : ', nok til ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Dit batteri er fuldt omkring $tijd. Derefter går din sol ud på nettet: det er det bedste tidspunkt for dine apparater.";
  @override
  String get accuVangtAlles =>
      "Dit batteri bliver ikke fuldt og tager det hele. Så betyder tidspunktet ikke meget.";
  @override
  String accuNietVol(String kwh) =>
      "Dit batteri bliver ikke fuldt: din sol lægger ${approxKwh(kwh)} i det. Det, du kører om dagen, kommer direkte fra dit tag.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Din bil og din varmtvandsbeholder tager først ${approxKwh(kwh)} sol. Den kommer ikke i dit batteri."
          : car
              ? "Din bil tager først ${approxKwh(kwh)} sol. Den kommer ikke i dit batteri."
              : "Din varmtvandsbeholder tager først ${approxKwh(kwh)} sol. Den kommer ikke i dit batteri.";
  @override
  String get omvormerGrens =>
      "Din inverter leverer højst";
  @override
  String get omvormerGrensUitleg =>
      "Tom = ingen grænse. Effekten står på inverteren eller i dens app.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Det er meget mere end dine paneler tilsammen ($panels). Er tallet rigtigt? En tastefejl tæller med i hver prognose.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Det er meget mindre end dine paneler tilsammen ($panels). Er tallet rigtigt? Appen regner så aldrig med mere på en solrig dag.";
  @override
  String get basisVerbruik =>
      "Dit hus bruger altid omkring";
  @override
  String leegIsAanname(String v) =>
      "Tom = $v (valgt af appen).";
  @override
  String get avondVerbruik =>
      "Dit hus bruger om aftenen omkring";
  @override
  String get boilerVermogen =>
      "Din varmtvandsbeholders effekt";
  @override
  String get ogWegVerbruik =>
      "Når jeg er væk, pr. dag";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Mellem $van og $tot giver dit anlæg ${approx(watt)} mere, end dit hus bruger. Godt tidspunkt til: opladning eller et apparat op til $watt.";
  @override
  String get balkonAllesZelf =>
      "Det, dit anlæg giver i dag, bruger dit hus allerede selv (køleskab, router). Du behøver ikke planlægge noget.";
  @override
  String get aannamesTitel =>
      "Hvad regner appen med?";
  @override
  String get aannameEigen =>
      "Valgt af appen";
  @override
  String get aannameZelf =>
      "Udfyldt";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Dit hus uden apparater: $thuis når nogen er hjemme, $weg når ingen er hjemme og om natten.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Inverter: ingen grænse udfyldt. Appen regner med dine panelers effekt." : "Inverter: højst $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Af strømmen fra dine paneler går ${percent(pct)} tabt i kabler, inverter og snavs på panelerne. Det er standardværdien fra PVGIS (Europa-Kommissionen).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Varmtvandsbeholder: $kw kW, $duur pr. dag.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Altananlæg: ingen effekt udfyldt. Appen regner med $watt. Det er grænsen for altananlæg, ikke effekten af dit eget anlæg."
          : "Altananlæg: højst $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Her må dit sæt samlet højst levere $watts watt.";
  @override
  String get stekkerRegelsVerschilt =>
      "Hvor mange watt der er tilladt, og om du selv må tilslutte det, er forskelligt fra land til land.";
  @override
  String get stekkerRegelsKnop =>
      "Se reglerne der hvor du bor";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Altananlæg: ingen effekt udfyldt. Appen regner med $watt${usual ? ', den almindelige størrelse' : ''}. Hvor mange watt der er tilladt, er forskelligt fra land til land.";
  @override
  String get aannameBron =>
      "Tal med kilde";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Hjemme om dagen: ${overdag == null ? 'forskelligt fra dag til dag' : overdag ? 'ja' : 'nej'}.${terug == null ? '' : " Hjemme igen omkring $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Appen regner én opvask i opvaskemaskinen som cirka $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "Appen regner én tørring i tørretumbleren som cirka $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Linket kunne ikke åbnes. Adressen ligger nu i din udklipsholder.";
  @override
  String get controleTitel =>
      "Sådan tjekker du det selv";
  @override
  String get controleOpbrengst =>
      "Dagens produktion: sammenlign med din inverters app.";
  @override
  String get controleNet =>
      "Mindre sendt til nettet: se på din måler.";
  @override
  String get controleBesparing =>
      "Besparelse: det er et skøn. Den kan du ikke måle.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Det, du ændrer her, gemmes med det samme.';
  @override
  String get planVerandertVraag =>
      'Din plan ændrer sig. Fortsæt?';
  @override
  String get doorgaanKnop =>
      'Fortsæt';
  @override
  String gewijzigd(String wat) =>
      'Ændret: $wat';
  @override
  String get ongedaanGemaakt =>
      'Fortrudt.';
  @override
  String get paneelMinder =>
      'Ét panel færre';
  @override
  String get paneelMeer =>
      'Ét panel mere';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: én gang mindre om ugen';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: én gang mere om ugen';
  @override
  String get anderDakVraag =>
      'Også et andet tag?';
  @override
  String get anderDakJa =>
      'Ja, andet tag';
  @override
  String get zelfdePanelen =>
      'Nej, samme paneler';
  @override
  String get vorigeInstellingenTerug =>
      'Gendan tidligere indstillinger';
  @override
  String get vorigeInstellingenUitleg =>
      'Du får indstillingerne fra før overtagelsen tilbage. Det kan du i 24 timer.';
  @override
  String get terugzetten =>
      'Sæt tilbage';
  @override
  String get allesWissen =>
      'Slet alt og begynd forfra';
  @override
  String get nietAllesGewist =>
      'Ikke alt kunne slettes. Prøv igen.';
  @override
  String get allesWissenUitleg =>
      'Dine indstillinger og din besparelse på denne telefon forsvinder. Dit køb bliver.';
  @override
  String get wissenKnop =>
      'Slet';
  @override
  String get nlVoorlichting =>
      'nederlandsk forbrugeroplysning';
  @override
  String get woordenlijstTitel =>
      'Ordliste';
  @override
  String get paarDagenWeg =>
      'Jeg er væk et par dage…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Nettoafregning',
            'Strøm, du sender ud, bliver modregnet i strøm, du tager fra nettet.'),
        ('Gebyr for salg af strøm',
            'Det, dit elselskab tager for strøm, du sender ud på nettet.'),
        ('Wp og kWp',
            'Watt-peak: det et solpanel giver i en fast test i stærk sol (1.000\u00A0W/m², 25\u00A0°C). Udenfor er det oftest lidt mindre, på en kold og klar dag sommetider mere. 1 kWp er 1.000 Wp.'),
        ('Inverter',
            'Boksen, der gør strømmen fra dine paneler brugbar i huset.'),
        ('Kapacitetstarif',
            'Du betaler også for dit højeste forbrug på ét tidspunkt, ikke kun for det samlede.'),
        ('Dynamisk elaftale',
            'Prisen på din strøm ændrer sig hver time eller hvert kvarter, med prisen på elmarkedet.'),
        ('Afregningspris',
            'Det, du får for hver kWh, du sender ud på nettet.'),
        ('Kørsel',
            'Én gang et apparat kører, for eksempel én vask.'),
        ('Din egen sol',
            'Strøm fra dine egne solpaneler, som du selv bruger med det samme.'),
        ('Spotpris',
            'Prisen på strøm på elmarkedet, uden afgifter og uden dit elselskabs tillæg.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Solen er tilbage';
  @override
  String get meldingenUit => 'Beskeder er slået fra';
  @override
  String get hulpTandwiel =>
      'Med »Indstillinger« mener vi her telefonens indstillinger (tandhjulet), ikke indstillingerne i SunMoment.';
  @override
  String get hulpLaatZien =>
      'Virker det ikke? Vis denne skærm til en, der hjælper dig.';
  @override
  String get hulpAndereTelefoons => 'Andre telefoner';
  @override
  String get testNietGezien => 'Så du den ikke?';
  @override
  String get watTeldeMee => 'Det, der talte med';
  @override
  String get weggehaald => 'Fjernet';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} fra dit ${balkon ? 'altansolcelleanlæg' : 'tag'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} ekstra fra dit ${balkon ? 'altansolcelleanlæg' : 'eget tag'} på grund af tidspunktet";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Denne kørsel får ${approxKwh(kwh)} fra dit ${balkon ? 'altansolcelleanlæg' : 'tag'}: ${approxPercent(pct)} af det, den bruger.";
  @override
  String waaromTijdstip(String kwh) =>
      "Forskellen, ${approxKwh(kwh)}, er ekstra på grund af tidspunktet. Det tæller som besparelse.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Disse kørsler bruger ${approxKwh(kwh)} af de ${withKwh(over)}, der er til overs.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Forventet ${isToday ? 'i dag' : 'i morgen'}: ${approxKwh(kwh)} fra dit altansolcelleanlæg";
  @override
  String get batterijNietOplost =>
      "Det løser dit batteri ikke: Når det er fuldt, går resten ud på nettet. På en grå dag bliver det ikke fuldt; så tæller direkte sol. Og en tung kørsel om aftenen tømmer det før natten.";
  @override
  String get batterijNetLaden =>
      "Appen regner endnu ikke med opladning fra nettet.";
  @override
  String get batterijNetLadenStand =>
      "Oplader det fra nettet om natten? Så skriv om morgenen, hvor fuldt det er, under »$accuStandVraag«.";
  @override
  String get accuBruikbaarHulp =>
      "I dit batteris app hedder det ofte reserve. Reserve på ${percent(10)}? Vælg ${percent(90)}. Er størrelsen allerede den brugbare del? Vælg ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Mere om dit batteri";
  @override
  String get onlineThuisnetwerk =>
      "Appen læser dine forbundne enheder i dit eget hjemmenetværk, mens appen er åben. Det går ikke via internettet. Derfor står det ikke på denne liste.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "batteri" : "batteri ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "tomt";
  @override
  String ogTegelLaagst(int pct) =>
      "lavest ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "omkring $tijd";
  @override
  String ogRendement(int pct) =>
      "Af det, der går ind i dit batteri, kommer cirka ${percent(pct)} ud igen. Tallet er fra én producent af litiumbatterier (Tesla Powerwall 3, datablad 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Af det, der går ind i dit blybatteri, kommer omkring ${percent(pct)} tilbage. Tallet stammer fra en undersøgelse for det amerikanske energiministerium (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Valgt af appen: uden sol bruger dit hus $avondKw\u00A0kW om aftenen og $nachtKw\u00A0kW om natten.${warmtepompKw == null ? '' : " Din varmepumpe tæller også med efter solen: cirka $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Med dit hjemmebatteri tæller dette som besparelse: det, dit hus henter mindre fra nettet end med kørslen på et almindeligt tidspunkt (en start mellem $van og $tot). Appen regner det ud pr. halvtime, med dit batteri.";
  @override
  String get geldBatterijOnbekend =>
      "Du har et hjemmebatteri, men appen kender ikke størrelsen. Derfor står der intet beløb her. Skriv størrelsen under $instellingen → $grpPlaatsPanelen → $grpDak; så regner appen med dit batteri.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Ikke nødvendigt";
  @override
  String timerZetVanaf(String tijd) =>
      "Indstil timeren fra kl. $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Du skal ikke gøre noget nu. Kl. $tijd får du en besked.";
  @override
  String get landGewijzigdPrijzen =>
      "Land ændret. Dine priser er slettet.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Denne oversættelse er ikke gennemgået endnu. Har du set en fejl? Så sig gerne til.';
  @override
  String get nogNietNagekeken => 'ikke gennemgået endnu';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Med alt lagt til betaler du så i gennemsnit $prijs pr. kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Med alt lagt til får du så penge for at bruge strøm: i gennemsnit $prijs pr. kWh.";
  @override
  String get autoNaApparaten =>
      "Start opladningen, når dine andre apparater er færdige, ikke samtidig.";
  @override
  String get uurprijsGeenBedrag =>
      "Med timepriser er en kWh noget forskelligt værd hver time. Appen kender endnu ikke de priser for dit område. Derfor ser du kWh og intet beløb.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Din pris under kørslen, med alt lagt til: i gennemsnit $prijs pr. kWh. På et almindeligt tidspunkt ($van–$tot) den dag: i gennemsnit $gewoon.";
  @override
  String get tipEigenDroger =>
      "Regnet med din tørretumbler (se $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Med solceller planlægger appen efter din egen sol: i solrige timer er din egen strøm billigst. På grå dage kan du se i dit elselskabs app.";
  @override
  String get uurGeenLeverancier =>
      "Se de billige timer i dit elselskabs app.";
  @override
  String get uurKiesZelf =>
      "Vælg selv dine billige timer";
  @override
  String get salderenGestoptTitel =>
      "Nettoafregningen er stoppet";
  @override
  String get salderenGestoptTekst =>
      "Solstrøm, du selv bruger, er nu mere værd end strøm, du sælger. Indtast din nye betaling og dit gebyr pr. solgt kWh, så passer beløbet.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Dage i din prøveperiode, hvor appen havde en plan til dig: $dagen. Du har endnu ikke markeret nogen kørsel. Derfor er der ikke talt nogen besparelse.";
  @override
  String get nooitVanzelf =>
      "Du skal ikke gøre noget. Der bliver aldrig trukket penge automatisk.";
  @override
  String get koopGratisDal =>
      "Stadig gratis: dagens billige timer.";
  @override
  String koopVia(String winkel) =>
      "Du betaler én gang via $winkel. Intet fornyes automatisk.";
  @override
  String get proefWinkelWeg =>
      "App Store svarer ikke lige nu. Derfor kan prøveperioden ikke starte endnu. Tjek, at du har internet og er logget ind i App Store.";
  @override
  String get herstelNogNiets =>
      "Intet køb fundet endnu. Prøv igen om et minut. Tjek også, at du er logget ind med den konto, du købte med.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Hvilke apparater, og hvilken timer?";
  @override
  String get toonMijnPlan =>
      "Vis min plan";
  @override
  String get timerKlaarOverUitleg =>
      "Du vælger, hvor mange timer der skal gå, før programmet er færdigt.";
  @override
  String get timerStartOverUitleg =>
      "Du vælger, hvor mange timer der skal gå, før programmet begynder (udskudt start).";
  @override
  String get timerEindtijdUitleg =>
      "Du vælger et klokkeslæt, hvor programmet er færdigt.";
  @override
  String get timerGeenUitleg =>
      "Du tænder selv maskinen. Appen siger hvornår.";
  @override
  String get timerHulpKnop =>
      "Hvordan ser jeg det på min maskine?";
  @override
  String get timerHulpTitel =>
      "Hvordan indstiller jeg timeren?";
  @override
  List<String> get timerHulpStappen => [
        "Fyld maskinen, og vælg programmet.",
        "Tryk på knappen med det lille ur, til tallet passer med det, appen siger.",
        "Tryk på start. Maskinen venter og begynder af sig selv. Tryk derefter på »$timerGezet« i appen.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Sådan kender du det: Du kan ikke vælge kortere tid, end programmet varer. Vælger du 3 timer, er det færdigt om 3 timer.";
  @override
  String get timerHerkenStartOver =>
      "Sådan kender du det: Kan du vælge kortere tid, end programmet varer, fx 1 time? Så har du denne timer. Vælger du 3 timer, begynder det om 3 timer.";
  @override
  String get timerHulpMerk =>
      "Hvert mærke kalder det noget forskelligt: udskudt start, sluttid, færdig om. I tvivl? Se i maskinens brugsanvisning.";
  @override
  String get zoLaten =>
      "Lad det være";
  @override
  String get geenMeldingen =>
      "Nej, ingen beskeder";
  @override
  String get meldingenLaterAan =>
      "Kan altid slås til under $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Vil du have en besked om det her om morgenen?";
  @override
  String get plaatsTypHint =>
      "Skriv de første bogstaver";
  @override
  String get plaatsNietGevonden =>
      "Er din landsby ikke på listen? Vælg den nærmeste større by. Det er præcist nok.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: du skal ikke gøre noget i aften. Indstil timeren i morgen tidlig.';
  @override
  String get testMeldingKnop => 'Send en prøvebesked';
  @override
  String testMeldingTitel(String titel) => 'Eksempel: $titel';
  @override
  String get testMeldingUitleg =>
      'Dette er en prøve: sådan ser din morgenbesked ud.';
  @override
  String get testMeldingGestuurd =>
      'Prøvebesked sendt. Kan du ikke se den? Se under »$hulpMelding«.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Prøvebeskeden kunne ikke sendes.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Hjemme og ude";
  @override
  String get stilleUrenTitel =>
      "Planlæg ikke, mens du sover";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Fra $from til $to.";
  @override
  String get thuisKortIemand =>
      "Nogen hjemme om dagen";
  @override
  String get thuisKortWeg =>
      "Ingen hjemme om dagen";
  @override
  String thuisKortVanaf(String tijd) =>
      "Hjemme fra $tijd";
  @override
  String get thuisKortPerDag =>
      "Forskelligt pr. ugedag";
  @override
  String get stilleUrenAanKort =>
      "ikke mens du sover";
  @override
  String wegKort(String datum) =>
      "væk til og med $datum";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · salg $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · salg $back · gebyr $cost";
  @override
  String warmtepompKort(String kw) =>
      "Varmepumpe: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "I Danmark lægger appen selv dit netselskabs nettarif til for hver time. Skriv den ikke her.";
  @override
  String get allInNettariefKies =>
      "I Danmark lægger appen dit netselskabs nettarif til for hver time. Vælg først dit netselskab under $instellingen → $stroomEnPrijs. Indtil da ser du ingen beløb.";
  @override
  String get meldingOplossen =>
      "Løs det";
  @override
  String get batterijVooraf =>
      "Din telefon begrænser denne apps batteriforbrug. En besked kan så komme for sent eller slet ikke. Sæt appens batteriforbrug til »Ubegrænset«.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Du kan også starte prøveperioden senere, når solen er tilbage.${zon ? ' Indtil da er dagens mest solrige tidspunkt stadig gratis.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "I din prøveperiode på $dagen dage er der endnu ikke talt en kørsel eller et tip: der har kun været lidt sol.";
  @override
  String proefNietsGeteld(int dagen) =>
      "I din prøveperiode på $dagen dage er der endnu ikke talt en kørsel eller et tip.";
  @override
  String get thuisWisselt =>
      "Skifter fra dag til dag";
  @override
  String get thuisWisseltDagen =>
      "Tryk på de dage, hvor nogen er hjemme om dagen.";
  @override
  String get thuisWisseltMeer =>
      "Et særskilt tidspunkt for hver dag vælger du under $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Helst ikke om natten?";
  @override
  String get nieuwTijden =>
      "Appen vælger nu dine starttider mere præcist. De kan derfor være anderledes, end du er vant til.";
  @override
  String get nieuwOverdagWeg =>
      "Ingen hjemme om dagen? Appen siger nu, hvad du bedst gør, før du går, og når du kommer hjem.";
  @override
  String get nieuwAutoZon =>
      "Din bil får nu oftere en ladetid på din egen sol.";
  @override
  String get nieuwLangApparaat =>
      "En poolpumpe eller et andet apparat, der kører i timevis, får nu de mest solrige timer.";
  @override
  String get nieuwTimerStap =>
      "Går din timer i trin på 2 eller 3 timer? Det kan du nu angive ved dine apparater. Så passer rådet til din timer.";
  @override
  String get nieuwKoppelenZon =>
      "Nyt: forbind din måler, inverter eller dit hjemmebatteri, som regel på dit eget wifi. Så viser appen, hvad dine paneler faktisk giver lige nu, og hvad der er tilovers.";
  @override
  String get nieuwKoppelenAccu =>
      "Nyt: forbind din inverter eller dit batteri, som regel på dit eget wifi. Så viser appen, hvor fuldt dit batteri faktisk er lige nu, og hvad dine paneler giver.";
  @override
  String get nieuwKoppelenMeter =>
      "Nyt: forbind din smarte måler på dit eget wifi. Så viser appen, hvad dit hjem tager fra nettet lige nu. Kun læsning, kun hjemme.";
  @override
  String get nieuwGrafieken =>
      "Nyt under »$meerKnop«: $grafiekTitel. Der ser du, hvad dine forbundne enheder har målt, også pr. dag.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Nyt under »$meerKnop«: $grafiekTitel. Der ser du dagens elpriser og morgendagens, så snart de kendes.";
  @override
  String get nieuwHuisgenoten =>
      "Husstanden forbinder nu med en invitation, der virker i 10 minutter. En telefon, der allerede er forbundet, godkender den nye. Derefter deler I også de forbundne enheder og det, de måler.";
  @override
  String get nieuwSleutels =>
      "Nyt: dine enhedsnøgler kan komme med i din backup, krypteret med en adgangssætning, som kun du kender. Så skal du ikke forbinde dine enheder igen på en ny telefon.";
  @override
  String get nieuwJapan =>
      "Nyt i Japan: appen kender nu elpriserne fra JEPX for dit område. Skifter din pris hver time? Så vælg »$contractUur«.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Hvor stort er dit hjemmebatteri?";
  @override
  String get accuWeetNiet =>
      "Ved ikke";
  @override
  String get accuZonderGrootte =>
      "Uden størrelsen skønner appen ikke aftenen. Størrelsen står i batteriets app eller vejledning.";
  @override
  String get accuHint =>
      "Udfyld størrelsen, så skønner appen aftenen.";
  @override
  String get accuBruikbaar =>
      "Brugbar del";
  @override
  String get accuRendement => "Virkningsgrad ind og ud (fra databladet)";
  @override
  String get accuVermogen =>
      "Opladning og afladning, op til";
  @override
  String accuStandaard(String v) =>
      "Ved du det ikke? Lad det stå: appen regner så med $v.";
  @override
  String get accuStandVraag =>
      "Hvor fuldt er det nu?";
  @override
  String accuStand(int pct, String tijd) =>
      "Niveau: ${percent(pct)} (kl. $tijd). Appen regner derfra.";
  @override
  String get accuUitlegTitel =>
      "Sådan skønner appen dit batteri";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Appen regner pr. halvtime.\n\nDit batteri lader kun med sol, som dit hus og de planlagte apparater ikke bruger, og ikke hurtigere end du har sat. Uden sol giver det strøm til dit hus: om aftenen $avondKw\u00A0kW, om natten $nachtKw\u00A0kW (valgt af appen). Af det, der kommer ind, kommer cirka ${percent(rt)} ud igen. Tallet er fra én producent (Tesla Powerwall 3, datablad 2023); dit batteri kan være anderledes. Ved appen ikke, hvor fuldt det er, bruger den gårsdagens skøn, ellers: tomt ved midnat. Alt er et skøn.";
  @override
  String accuTot(String tijd) =>
      "Nok til cirka kl. $tijd.";
  @override
  String get accuTotOchtend =>
      "Nok til om morgenen.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: i aften på batteriet, fra kl. $tijd";
  @override
  String accuAuto(String kwh) =>
      "Skøn: cirka $kwh\u00A0kWh fra dit batteri. Det, bilen tager, får dit hus ikke om natten.";
  @override
  String accuWhyStartStand(String kwh) =>
      "Ved midnat var der cirka $kwh\u00A0kWh i: fra det niveau, du gav.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "Ved midnat var der cirka $kwh\u00A0kWh i: gårsdagens skøn.";
  @override
  String get accuWhyStartLeeg =>
      "Vi ved ikke, hvor fuldt det var: vi antager, at det var tomt ved midnat.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Dit batteri: $kwh\u00A0kWh, ${percent(pct)} brugbart, opladning og afladning op til $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Solen lader det i dag med cirka $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Efter solen bruger dit hus cirka $kwh\u00A0kWh af det (køleskab, lys).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: cirka $kwh\u00A0kWh fra dit batteri.";
  @override
  String accuOverzicht(String kwh) =>
      "Fra dit batteri til dine apparater: cirka $kwh\u00A0kWh egen sol (skøn).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Holdes ude af dagens plan og beskeder.';
  @override
  String get alGedaanUitleg =>
      'Tælles ikke som en besparelse.';
  @override
  String get alGedaan =>
      'Allerede gjort';
  @override
  String get alGedaanNietGeteld =>
      'Allerede gjort. Tælles ikke som en besparelse.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: passer ikke i dag. Du vil ikke have noget planlagt mellem $van og $tot.'
          : '$naam: passer ikke i morgen. Du vil ikke have noget planlagt mellem $van og $tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: i dag er der ingen hjemme til at tænde den.'
          : '$naam: i morgen er der ingen hjemme til at tænde den.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: passer i dag ikke ind i de billige timer i dagtimerne. Tænd, når det passer dig."
          : "$naam: passer i morgen ikke ind i de billige timer i dagtimerne. Tænd, når det passer dig.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: i dag intet tidspunkt uden for de dyre timer.'
          : '$naam: i morgen intet tidspunkt uden for de dyre timer.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'På 3 faser er der for lidt sol tilbage i dag: det kræver mindst $kw.'
          : 'På 3 faser er der for lidt sol tilbage i morgen: det kræver mindst $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'På 1 fase kan det ske fra $van til $tot, hvis din ladeboks eller bil kan det.';
  @override
  String widgetKlaar(String tijd) =>
      'færdig $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop kan det give. Hvad det giver hos dig, ser du efter et par uger under $overzichtTitel.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Din prøveperiode er begyndt';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Appen kan nu virkelig hjælpe dig. Derfor løber din gratis prøveperiode på $dagen dage fra i dag. Ville du bare prøve appen? Sæt dine indstillinger ($pad) tilbage inden for ${_plural(proberen, one: '$proberen dag', other: '$proberen dage')}, så tæller denne prøveperiode ikke. Det kan du kun gøre én gang.';
  @override
  String avondNachtStil(String van, String tot) =>
      'Ingen planlægning mellem $van og $tot er slået til. Derfor kommer denne besked ikke: appen planlægger så intet om natten.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      'Ingen planlægning mellem $van og $tot er slået til. Denne besked kommer kun for en billig nat uden for de timer.';
  @override
  String get stilleUrenAuto => 'Gælder ikke for bilen: den lader lydløst.';
  @override
  String get autoBoilerWarmtepompTitel => 'Bil, varmt vand og varmepumpe';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Din varmepumpe bruger selv solen i dag (${approx('$kw\u00A0kW')}). Der er for lidt tilbage til dine apparater.'
          : 'Din varmepumpe bruger selv solen i morgen (${approx('$kw\u00A0kW')}). Der er for lidt tilbage til dine apparater.')
      : 'Din varmepumpe bruger ${approx('$kw\u00A0kW')} af solen om dagen. Tiderne tager højde for det.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Ikke opdateret: et andet hus er i brug nu.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Denne forbindelse hører til »$naam«. Appen deler kun kørsler og indstillinger, mens det hus er i brug.";
  @override
  String get huisAlleenZon =>
      "Kun kørsler på sol tæller med. »Allerede gjort« kan resten af husstanden også se, kun i dag. »Ikke i dag« er kun din. De kan også se, hvornår du startede et apparat.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Overtag indstillinger fra telefon $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Overtag indstillinger fra telefon: $name";
  @override
  String get huisgenootVeranderd =>
      "En i husstanden har ændret noget. Overtag det?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Sat anderledes på denne telefon: $wat. Overtager du, erstattes det også.';
  @override
  String get huisgenootBekijken =>
      "Se";
  @override
  String get pauzeSamenTitel =>
      "Pause";
  @override
  String get pauzeSamenUitleg =>
      "Ingen beskeder et stykke tid. Er du væk? Så heller ingen plan og widget. Den sidste aften får du dog beskeden om dagen efter.";
  @override
  String get pauzeOokPlan =>
      "Heller ingen plan og widget (jeg er væk)";
  @override
  String get huisToevoegenNog =>
      "Tilføj endnu et hus";
  @override
  String get jeGegevens =>
      "Ny telefon";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Regnereglerne er offentlige';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Huse";
  @override
  String get huisToevoegen =>
      "Tilføj et hus mere";
  @override
  String get huisToevoegenUitleg =>
      "For eksempel et sommerhus. Hvert hus har sit eget sted, egne paneler, apparater og log.";
  @override
  String get huisToevoegenKnop =>
      "Tilføj";
  @override
  String get huisNaamDit =>
      "Navn på dette hus";
  @override
  String get huisNaamNieuw =>
      "Navn på det nye hus";
  @override
  String get huisNaamThuis =>
      "Hjemme";
  @override
  String get huisNaamVakantie =>
      "Sommerhus";
  @override
  String get huisNieuwStart =>
      "Det nye hus starter med de samme indstillinger, uden log. Vælg derefter husets sted og paneler i Indstillinger ($grpPlaatsPanelen).";
  @override
  String huisWisselMislukt(String name) =>
      "Skiftet lykkedes ikke. Du bliver i $name. Prøv igen senere.";
  @override
  String huisWisselVraag(String name) =>
      "Skift til $name? Appen starter forfra med husets indstillinger og log.";
  @override
  String get huisWisselen =>
      "Skift";
  @override
  String get huisInGebruik =>
      "I brug";
  @override
  String get huisHernoemen =>
      "Omdøb";
  @override
  String get huisVerwijderen =>
      "Fjern hus";
  @override
  String huisVerwijderVraag(String name) =>
      "Fjern $name? Husets indstillinger og log bliver slettet. Det kan ikke fortrydes.";
  @override
  String huisOpties(String naam) =>
      "Valgmuligheder for $naam";
  @override
  String get huisAppBreed =>
      "Sprog, beskeder og dit køb gælder for alle huse. Husstanden hører til ét hus. En fil til en ny telefon indeholder alle huse.";
  @override
  String batterijAvond(String kwh) =>
      "Skøn: efter solen giver dit batteri cirka $kwh\u00A0kWh til aftenen.";
  @override
  String get batterijWhyTitel =>
      "Sådan skønner vi dit batteri";
  @override
  String get batterijWhyRendement =>
      "Af den sol, der går ind, kommer cirka 89\u00A0% ud igen: en del tabes ved opladning, en del ved afladning. Tallet er fra én producent (Tesla Powerwall 3, datablad 2023). Dit batteri kan være anderledes.";
  @override
  String get batterijWhyOnzeker =>
      "Det er et skøn: solen, dit faktiske forbrug og batteriets niveau kan være anderledes.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Poolpumpe";
  @override
  String get ogGeneratorKnop =>
      "Generator";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Jeg lader generatoren køre i $duur ($kw kW).";
  @override
  String get ogGeneratorUren =>
      "Hvor længe?";
  @override
  String get ogGeneratorKw =>
      "Hvor mange kW går ind i batteriet?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Tæller den dag som +$kwh\u00A0kWh, når batteriet er mest tomt. Det er dine egne tal.";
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
      "Mål spændingen, når batteriet ikke har ladet eller leveret strøm i 6 timer. For eksempel tidligt om morgenen, før solen står på solcellerne, med så meget som muligt slukket. Under belastning ser batteriet mere afladet ud, end det er. Tabellen er fra Trojan, for åbne blybatterier ved 25\u00A0°C. For AGM eller gel er det et skøn.";
  @override
  String get inAgenda =>
      "Føj til kalender";
  @override
  String agendaTitel(String apparaat) =>
      "Tænd: $apparaat";
  @override
  String get agendaMislukt =>
      "Der blev ikke fundet nogen kalender på denne telefon.";
  @override
  String get csvKnop =>
      "Log som regneark (CSV)";
  @override
  String get fooiUitleg =>
      "Drikkepenge hjælper med at betale serverne til vejret, elpriserne og deling med dem, du bor med, og udgifterne til selve udviklingen, fx GitHub. Så forbliver SunMoment uden reklamer og uden konto, og gratis for dem, der ikke kan betale. Drikkepenge er frivillige: du får ikke noget ekstra for dem.";
  @override
  String fooiKnop(String prijs) =>
      "Drikkepenge $prijs";
  @override
  String get fooiDank =>
      "Tak for dine drikkepenge.";
  @override
  String get fooiMinder =>
      "Én færre";
  @override
  String get fooiMeer =>
      "Én mere";
  @override
  String get fooiAantal =>
      "Antal";
  @override
  String get fooiAantalInPlay =>
      "Mere end én? Vælg antallet på betalingsskærmen i Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Din egen pris pr. kWh";
  @override
  String get allInUitleg =>
      "Med timepriser betaler du mere end spotprisen. Skriv, hvad der lægges oven i pr. kWh, som det står på din regning eller i din aftale: afgifter og dit elselskabs tillæg, begge uden moms. Så ser du, hvad hver kørsel koster. Uden disse tal ser du kun billigt og dyrt. Tøm felterne for at slette din pris.";
  @override
  String get allInBelasting =>
      "Afgifter pr. kWh (uden moms)";
  @override
  String get allInOpslag =>
      "Elselskabets tillæg pr. kWh (uden moms)";
  @override
  String get allInBtw =>
      "Moms";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Eksempel: ved en spotpris på $beurs pr. kWh betaler du $prijs pr. kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag med din pris";
  @override
  String get vergelijkFormule =>
      "Beregn gennemsnittet med din egen pris";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Gennemsnit af de $uren timer, appen kender, hvor hver time tæller lige meget. Din årsopgørelse er mere præcis: Den tæller med, hvornår du faktisk brugte strøm.";
  @override
  String get voorproefTitel =>
      "Levering til nettet pr. år";
  @override
  String get voorproefVeld =>
      "kWh leveret til nettet sidste år (fra din årsopgørelse)";
  @override
  String voorproefTekst(String kwh) =>
      "Du leverer ${approxKwh(kwh)} til nettet om året.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Med $n× om ugen på egen sol leverer du ${approxKwh(kwh)} mindre til nettet om året. Det er et skøn.";
  @override
  String get voorproefStaffels =>
      "Nogle elselskaber opkræver gebyret for salg af strøm i trin: Over et vist antal kWh betaler du et højere beløb. Dit eget elselskab kan fortælle dig, hvordan det er for dig.";
  @override
  String balkonTitel(int watt) =>
      "Hvad giver $watt W på min altan?";
  @override
  String get balkonUitleg =>
      "Kun en prøve: dine indstillinger ændres ikke. Appen regner med almindelige solpaneler på 430\u00A0Wp hver. Vælg herunder, hvor stærkt dit sæt er.";
  @override
  String get balkonRechtop =>
      "Lodret (på altanrækværket)";
  @override
  String get balkonSchuin =>
      "Skråt (på jorden eller et fladt tag)";
  @override
  String balkonJaar(String kwh) =>
      "I et almindeligt år ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "I dag, med det aktuelle vejr: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Så meget laver panelerne. Du sparer kun på det, dit hus bruger i det øjeblik; resten går ofte til nettet uden betaling.";
  @override
  String get balkonNietOpgeslagen =>
      "Det er et skøn i kWh. Intet er gemt. Appen regner med en altan uden skygge. Er der skygge, bliver det mindre.";
  @override
  String get stroomkaartTitel =>
      "Pris pr. time";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Pris pr. time. Billigt: $goedkoop. Dyrt: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Med din pris: fra ${approx(laag)} til ${approx(hoog)} pr. kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Hjemme pr. ugedag";
  @override
  String get weekroosterUitleg =>
      "For eksempel hjemme om mandagen og på arbejde om onsdagen. Tørretumbleren og maskiner uden timer venter så, til nogen er hjemme.";
  @override
  String get weekroosterThuis =>
      "Hjemme";
  @override
  String get weekroosterWegWisselt =>
      "Væk, tiden varierer";
  @override
  String weekroosterWegTot(String tijd) =>
      "Væk, hjemme fra $tijd";
  @override
  String get weekroosterGelijk =>
      "Ens hver dag";
  @override
  String get huisInstellingenOvernemen =>
      "Overtag indstillinger fra husstanden";
  @override
  String get huisInstellingenVraag =>
      "Overtage indstillingerne fra din husstand?";
  @override
  String get huisInstellingenUitleg =>
      "Dit sted, tag, apparater, timere, aftale og priser, netselskab og bil bliver som på den anden telefon. Dine beskeder, dit sprog, »$grpThuisWeg«, dit køb og forbindelsen forbliver dine.";
  @override
  String get huisInstellingenKnop =>
      "Overtag";
  @override
  String get huisInstellingenKlaar =>
      "Indstillinger overtaget";
  @override
  String get huisInstellingenFout =>
      "Det lykkedes ikke. Prøv igen senere.";
  @override
  String get huisInstellingenDelen =>
      "Din husstand får også dit sted, tag, apparater, timere, aftale, priser og bil, krypteret, så de kan overtage dem. Det sker aldrig af sig selv. De ser også navnet på denne telefon.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Del mine indstillinger med husstanden";
  @override
  String wegVanTot(String van, String tot) =>
      "Væk fra $van til og med $tot";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Du er væk til og med $tot. Ingen plan og ingen beskeder indtil da.${offGrid ? " Appen holder kun øje med batteriet." : ""}";
  @override
  String get wegTerug =>
      "Jeg er tilbage";
  @override
  String get wegWidget =>
      "Du er væk";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Du er væk i morgen";
  @override
  String get dakPlatLiggend =>
      'Fladt liggende (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Fladt tag med øst og vest? Lav det til to dele';
  @override
  String get warmtepompVraag =>
      'Varmepumpe til opvarmning';
  @override
  String warmtepompKw(String kw) =>
      'Om dagen om vinteren ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Et skøn. Om vinteren bruger en varmepumpe også strøm om dagen. Den strøm går først til varmepumpen, så der er mindre sol tilbage til dine apparater. På mildere dage regner appen med mindre, på varme dage med intet. Hvor meget den bruger om dagen, kan du måske se i din varmepumpes app. Tæl ikke varmt vand med her. Det spørger appen om ved varmtvandsbeholderen.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Billigt i nat: $venster';
  @override
  String get avondmeldingNacht =>
      'Aftenbesked: billig nat';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Hvad appen sender";
  @override
  String get privacyKopWeer =>
      "Vejr";
  @override
  String get privacyKopHuisgenoten =>
      "Husstand";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Ingen konto. Appen sender os intet, vi kan læse.",
        "Kun en feedbackbesked, som du selv sender, når frem til os.",
        "Alle dine indstillinger bliver på din telefon, medmindre du forbinder din husstand. Med en dynamisk elaftale henter din telefon også prisfilen for din priszone hos Bunny.net.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Din telefon spørger selv om vejrudsigten (data fra vejrtjenester som den tyske DWD). Som ved enhver forespørgsel på internettet ser vejrkilden din IP-adresse.",
        "Din vejrudsigt er lavet til dit eget sted. Din telefon henter et stort område fra vores egne vejrfiler hos Bunny.net og vælger selv dit sted. Sådan får ingen at vide, hvor du bor. Som ved enhver forespørgsel på internettet ser Bunny.net din IP-adresse, men ikke dit sted eller dine indstillinger.",
        "Bright Sky er kun en reserve: lykkes det ikke med vores egne vejrfiler, spørger en Android-telefon Bright Sky om vejret. Bright Sky får så dit sted, afrundet til et område på ca.\u00A010\u00A0km. Ikke på iPhone og iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Kun hvis du forbinder din husstand.",
        "Så går din liste over, hvilket apparat du startede hvornår, og dit hjems indstillinger (sted, tag, apparater, aftale) krypteret via vores lille script hos Bunny.net. Desuden kommer det med, hvilket apparat du i dag har markeret som »Allerede gjort«. Det tæller aldrig som en besparelse.",
        "Vi kan ikke læse noget af det. Andre i husstanden kan kun overtage dine indstillinger ved at trykke på en knap, aldrig automatisk.",
      ];
  @override
  String get privacyAllesLezen =>
      "Læs det hele";
  @override
  String get beloftesKop =>
      "Løfter, du selv kan tjekke";
  @override
  String get belofteAccount =>
      "Ingen konto";
  @override
  String get belofteAccountCheck =>
      "Du opretter ingen konto hos os og logger aldrig ind hos os.";
  @override
  String get belofteTracking =>
      "Ingen sporing";
  @override
  String belofteTrackingCheck(String online) =>
      "I »$online« ser du appens seneste forespørgsler, og hvor de gik hen.";
  @override
  String get belofteData =>
      "Dine data er dine";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: alle dine data i én fil.";
  @override
  String get belofteSom =>
      "Hver besparelse har en udregning";
  @override
  String get belofteSomCheck =>
      "Tryk på (i) ved en besparelse.";
  @override
  String get belofteOnafhankelijk =>
      "Uafhængig";
  @override
  String get belofteOnafhankelijkCheck =>
      "Ingen aftaler med energiselskaber. Ingen reklamer, intet abonnement.";
  @override
  String get helpVerbeterenTitel =>
      "Hjælp med at gøre SunMoment bedre";
  @override
  String get helpVerbeterenKort =>
      "Send nogle få tal, som du selv ser igennem først";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment har ingen sporingssoftware. Vil du hjælpe? Så send disse tal. Du ser dem herunder, præcis som de kommer i mailen. Intet sendes af sig selv: du sender selv mailen, og du kan slette noget først.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'ca.\u00A0';
  @override
  String percent(Object n) => '$n\u00A0%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Alt er gratis for dig";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Du har ingen solceller og betaler den samme pris hele dagen. Så er der intet at låse op: alt i appen forbliver gratis. Får du solceller, billige timer eller timepriser, kan du selv starte den gratis prøveperiode på $dagen dage her."
      : "Du har ingen solceller og betaler den samme pris hele dagen. Så er der intet at låse op: alt i appen forbliver gratis. Får du solceller, billige timer eller timepriser, starter den gratis prøveperiode på $dagen dage.";
  @override
  String get koopMens =>
      "Dit køb betaler for vejrudsigterne og holder appen fri for reklamer og uden SunMoment-konto.";
  @override
  String get vergelijkEenUitleg =>
      "Du betaler den samme pris hele dagen. Ville en aftale med billige timer spare dig penge? Indtast priserne fra et tilbud, du selv har fundet.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Din pris nu: $prijs pr. kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Pris i de billige timer, alt inklusive";
  @override
  String get vergelijkDuur =>
      "Pris i de dyre timer, alt inklusive";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Indtast først din egen pris pr. kWh. Så kan appen sammenligne.";
  @override
  String get vergelijkEenAltijd =>
      "Med disse priser er din egen pris altid billigst.";
  @override
  String get vergelijkUrenAltijd =>
      "Med disse priser er en aftale med billige timer altid billigst. Selv dens pris i de dyre timer er lavere end din egen pris.";
  @override
  String vergelijkDrempel(int procent) =>
      "Billige timer sparer først penge, hvis du bruger mere end ${percent(procent)} af din strøm i de billige timer.";
  @override
  String get vergelijkUurUitleg =>
      "Du har en aftale med timepriser. Sammenlign det, du i gennemsnit betalte, med én fast pris.";
  @override
  String get vergelijkGemiddeld =>
      "Betalt i gennemsnit pr. kWh, alt inklusive (fra din regning)";
  @override
  String get vergelijkVast =>
      "Fast pris at sammenligne med, alt inklusive";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Med timepriser betalte du ${approx(verschil)} mindre pr. kWh end med denne faste pris.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Denne faste pris er ${approx(verschil)} pr. kWh lavere end det, du betalte med timepriser.";
  @override
  String get vergelijkGelijk =>
      "Med disse priser koster det omtrent det samme.";
  @override
  String get vergelijkZonderPrijzen =>
      "Udfyld begge priser ovenfor, så sammenligner appen.";
  @override
  String get vergelijkGrens =>
      "Kun prisen pr. kWh tæller her. Faste månedlige gebyrer og rabatter tælles ikke med; sammenlign dem selv. Appen nævner ingen elselskaber.";
  @override
  String get prijzenVeranderdTitel =>
      "Er dine priser ændret?";
  @override
  String get prijzenVeranderdTekst =>
      "Priser kan ændre sig, for eksempel i et nyt år eller med en ny aftale. Kig på din seneste regning. Med de rigtige priser passer beløbene i appen.";
  @override
  String get prijzenNakijken =>
      "Tjek priser";
  @override
  String get prijzenKloppen =>
      "Passer stadig";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Regler og beløb for dit land sidst tjekket ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Strøm og pris';
  @override
  String get zonnepanelenGeen =>
      'Solceller: ingen';
  @override
  String get geenAuto =>
      'Ingen bil';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Bil: $phases fase, $amps\u00A0A', other: 'Bil: $phases faser, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 biler';
  @override
  String get kwhPerBeurtVraag =>
      'Hvor meget strøm bruger én kørsel?';
  @override
  String kwhStandaard(String v) =>
      'Ved du det ikke? Lad det stå på $v.';
  @override
  String get drogerSoortVraag =>
      'Hvilken slags tørretumbler har du?';
  @override
  String get drogerCondens =>
      'Kondens- eller aftrækstørretumbler';
  @override
  String get drogerWarmtepomp =>
      'Varmepumpetørretumbler';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'En varmepumpetørretumbler bruger meget mindre strøm. Vi regner med ca. $kwh pr. kørsel. Det er et skøn: ved du det præcist, så ret det nedenfor.';
  @override
  String get stilleUrenUitleg =>
      'Appen planlægger ingen kørsel i disse timer, heller ikke når strømmen er billigst. Praktisk, hvis du har naboer.';
  @override
  String get stilleUrenVan =>
      'Fra';
  @override
  String get wakkerUrenTitel =>
      'Hvornår er du vågen?';
  @override
  String get stilleUren2Titel =>
      'Også en hviletid om dagen';
  @override
  String get stilleUrenTot =>
      'Til';
  @override
  String get resetTitel =>
      'Én indstilling er nulstillet';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Ved start kunne appen ikke læse én indstilling. Den er sat tilbage til standard. Tjek i Indstillinger, at alt passer.' : 'Ved start kunne appen ikke læse én indstilling under »$groep«. Den er sat tilbage til standard. Tjek der i Indstillinger, at alt passer.';
  // r4-c
  @override
  String get crashKaartTitel => 'Noget gik galt';
  @override
  String get crashKaartTekst =>
      'Vil du sende en rapport? Du ser først, hvad der står i den. Intet sendes af sig selv.';
  @override
  String get crashKaartKnop => 'Se rapporten';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Ikke i dag';
  @override
  String get vandaagNietAlle => 'Alle: ikke i dag';
  @override
  String get alGedaanNietOpZon => 'Allerede gjort (ikke på sol)';
  @override
  String get alGedaanTeltNiet => 'Allerede gjort, ikke på sol. Tælles ikke som en besparelse.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: ikke i dag eller allerede gjort';
  @override
  String drogerMorgen(String tijd) => 'I morgen kl. $tijd passer tørretumbleren ind i solen.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'Om vinteren: søndag aften ugens bedste vaskedag, hvis der er en. Og på en solrig dag en besked om morgenen.';
  @override
  String get meldingAvondSub =>
      'Aftenen før en solrig dag: hvad du gør klar til i morgen.';
  @override
  String meldingGemist(int n) =>
      'Din morgenbesked er udeblevet ${_plural(n, one: 'én gang', other: '$n gange')} i de seneste dage. Ofte stopper telefonen appen for at spare på batteriet.';
  @override
  String get balkUitlegKnop => 'Hvad betyder bjælkerne?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Sol og temperatur';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'I dag mest sol mellem $from og $to.'
          : 'I morgen mest sol mellem $from og $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Lidt sol i dag.' : 'Lidt sol i morgen.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Op til $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'op til $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Hænger du vasketøjet ud? Sol og varme hjælper. Appen ved ikke, om det regner.';
  @override
  String somInJaar(int jaar, String som) => 'I $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Dine data i én fil';
  @override
  String get verhuisUitleg =>
      'Saml dine indstillinger og din log i én fil. Send den til dig selv, for eksempel på mail eller til din sky. Åbn den derefter her på din nye telefon. Filen er også en kopi af dine data, som du kan læse.\n\nFilen indeholder din by, så del den kun med dig selv. Husstandens nøgle er ikke med: forbind den nye telefon igen. Dit køb får du tilbage med »$herstelKnop« under $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Lav og del fil';
  @override
  String get verhuisOpenen =>
      'Åbn fil';
  @override
  String get verhuisVervangVraag =>
      'Flyt data hertil?';
  @override
  String get verhuisOverzetten =>
      'Flyt';
  @override
  String get verhuisKlaar =>
      'Færdig: dine data er nu på denne telefon.';
  @override
  String get verhuisFoutGeenBestand =>
      'Det er ikke en fil fra SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Filen kommer fra en nyere version af SunMoment. Opdater appen først.';
  @override
  String get verhuisFoutKapot =>
      'Filen er beskadiget. Vælg en anden fil fra SunMoment, fx en ældre backup, eller lav en ny fil.';
  @override
  String get verhuisGeenDeelscherm =>
      'Deling virker ikke på denne telefon.';
  @override
  String get verhuisHuizenOntbreken =>
      "Bemærk: kun huset i brug er i denne fil.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: mine data';
  @override
  String get verhuisNotitie =>
      'Dine indstillinger og din log fra SunMoment. Åbn SunMoment på din nye telefon, og tryk på »$alElders → $verhuisStart« på den første skærm. Eller senere: $instellingen → $grpApp → $jeGegevens. Den indeholder din by: del den kun med dig selv.';
  @override
  String get verhuisStart =>
      'Ny telefon eller en backup? Hent dine data tilbage';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Skygge på dit altanpanel?'
      : 'Skygge på dit tag?';
  @override
  String get schaduwUitleg =>
      'Står der et træ eller et hus foran solen? Vælg, indtil hvornår eller fra hvornår dine paneler ligger i skygge. I de timer regner appen kun med lys fra himlen, ikke med selve solen. Skyggen flytter sig med årstiderne, så det er et skøn.';
  @override
  String get schaduwTot =>
      'Skygge til ca.';
  @override
  String get schaduwVanaf =>
      'Skygge fra ca.';
  @override
  String get schaduwGeen =>
      'Ingen';
  @override
  String ampSpoken(int amps) => '$amps ampere';
  @override
  String kwhSpoken(int kwh) =>
      '$kwh ${_plural(kwh, one: 'kilowatttime', other: 'kilowatttimer')}';
  @override
  String get autoKlaarVraag =>
      'Hvornår skal bilen være fuld?';
  @override
  String get autoKwhVraag =>
      'Hvor meget lader du normalt?';
  @override
  String get autoKwhUitleg =>
      'Omtrent hvor mange kWh en almindelig opladning lægger på batteriet. Mange biler og ladebokse viser det efter opladningen. Ved du det ikke, nævner appen hele den billige periode.';
  @override
  String get autoKwhWeetNiet =>
      'Ved ikke';
  @override
  String get autoKwhAnders =>
      "Anden mængde";
  @override
  String get autoZelfZetten =>
      'Appen starter ikke selv opladningen. Indstil tiden i bilens app eller på din ladeboks.';
  @override
  String get autoTijdMaaktNietUit =>
      "Bil: priserne er næsten ens fra time til time. Tidspunktet gør (næsten) ingen forskel for din regning.";
  @override
  String get autoPrijzenNogNiet =>
      "Bil: timepriserne frem til det tidspunkt, hvor bilen skal være fuld, er ikke klar endnu. De kommer som regel i løbet af eftermiddagen eller aftenen.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Indstillingerne og loggen på denne telefon bliver erstattet af dem fra filen.'
      : 'Indstillingerne og loggen på denne telefon bliver erstattet af dem fra filen fra ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Dine husstandsmedlemmer vil mærke det: kørslerne fra denne telefon bliver erstattet.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Kun huset $naam bliver erstattet. Dine andre huse forbliver, som de er.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "De andre huse i filen bliver ikke tilføjet: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "De andre huse i filen bliver tilføjet: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Bil: lad fra kl. $from til $to. Så er strømmen billigst.'
          : 'Bil: lad fra kl. $from til $to ($kwh\u00A0kWh). Så er strømmen billigst.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Bil: strømmen er lige billig hver time indtil kl. $to. Lad, når det passer dig.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Bil: lad fra kl. $from til $to ($kwh\u00A0kWh). De billige timer alene er ikke nok til det.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Bil: der er ikke tid nok til $kwh\u00A0kWh inden $to. Lad fra $from til $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Der kan komme omkring $fits\u00A0kWh på i den tid. Vil du have mere? Sæt under $waar tidspunktet hvor bilen skal være fuld, senere.';
  // top10-c
  @override
  String get feedbackZin =>
      'Denne sætning er forkert';
  @override
  String get feedbackZinUitleg =>
      'Er der en sætning i appen, der er forkert eller lyder mærkelig? Skriv den af herunder, og skriv, hvordan den kan blive bedre. Dit sprog og navnene på de seneste skærme sendes med; du kan se dem herunder.';
  @override
  String get feedbackZinSjabloon =>
      'Sætningen i appen:\n\nSådan er den bedre:\n';
  @override
  String get maandDelenTip =>
      'Del som billede';
  @override
  String get deelPlaatjeUitleg =>
      'Det er dette billede, du deler. Der står intet navn og ingen by på det.';
  @override
  String get deelOpPlay =>
      'SunMoment · på Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · i App Store';
  @override
  String get weerdataKortZonder =>
      'Vejr: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Fra ${weekdagLang(weekday)} bliver det stramt med batteriet.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Fra ${weekdagLang(weekday)} bliver det stramt med batteriet. Vask hellere på ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'En kWh koster da $at, på et almindeligt tidspunkt $normal. Det er ikke billigere, så appen tæller ingen besparelse her.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Vinter: lidt sol';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Dit altansolcelleanlæg får lidt sol indtil omkring ${maandNaam(maand)}. På en solrig dag ser du stadig det bedste tidspunkt her.'
      : 'Dine paneler får lidt sol indtil omkring ${maandNaam(maand)}. På en solrig dag ser du stadig det bedste tidspunkt her.';
  @override
  String netTip(String van, String tot) =>
      "Godt for elnettet: brug så lidt strøm som muligt mellem $van og $tot. Lys, tv og bærbar er ikke noget problem.";
  @override
  String get netTipBron =>
      'Kilde: den nederlandske regering (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Åbner i din browser';
  @override
  String get nieuwTitel =>
      'Hvad er nyt';
  @override
  String get nieuwTekst =>
      "Nu kan du forbinde din måler, inverter eller dit hjemmebatteri, som regel på dit eget wifi. Så ser du, hvad der faktisk sker lige nu, også i grafer under »$meerKnop«.";
  @override
  String get onlineTitel =>
      'Hvad gjorde appen online?';
  @override
  String get onlineUitleg =>
      'De sidste 50 gange appen hentede eller sendte noget over internettet. Listen bliver på din telefon. Står der »Mislykkedes«? Det er normalt, hvis du var uden internet et stykke tid. Appen prøver igen senere. Bunny.net og Bright Sky er de servere, hvor appen henter vejret og priserne. Ikke på denne liste: køb, drikkepenge og bedømmelser. Det klarer din telefon selv med Google Play eller App Store.';
  @override
  String get onlineLeeg =>
      'Intet endnu.';
  @override
  String get onlineWissen =>
      "Ryd listen";
  @override
  String get onlineVaakGelezen =>
      "Det, appen læser online hvert minut, fx en enhed via internettet, står her kun de sidste 10 gange.";
  @override
  String get onlineWeerBestanden =>
      'Vejr (egne vejrfiler, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Vejr (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Elpriser (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Nettarif (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Sendt: et stort område omkring din by (cirka på størrelse med et land). Ikke hvor du bor.';
  @override
  String get onlineStuurtPlaats =>
      'Sendt: din by, afrundet til cirka 10 km, og datoen';
  @override
  String get onlineStuurtZone =>
      'Sendt: din priszone og datoen';
  @override
  String get onlineStuurtNetbedrijf =>
      'Sendt: dit netselskab';
  @override
  String get onlineStuurtNiets =>
      'Sendt: intet om dig';
  @override
  String get onlineStuurtHuis =>
      'Sendt: en tilfældig kode for din husstand og for denne telefon (ikke dit telefonnummer) og et kontroltal. Resten er krypteret.';
  @override
  String get onlineGelukt =>
      'Lykkedes';
  @override
  String get onlineNietNieuw =>
      'Lykkedes, intet nyt';
  @override
  String get onlineMislukt =>
      'Mislykkedes';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Gebyr pr. solgt kWh';
  @override
  String get tariefKostenVraag =>
      'Hvad betaler du pr. kWh, du sælger til nettet? Betaler du ikke noget, så lad feltet være tomt.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'Det er mere end din elpris. Mener du $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Så længe du har nettoafregning, sparer hver kWh, du selv bruger, gebyret for salg: cirka $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Så længe du har nettoafregning, sparer god timing kun lidt. Betaler du gebyr for at sælge strøm? Skriv det under »Din elpris«.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Med din pris sparer hver kWh, du selv bruger, nu $now (gebyr for salg) og fra $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Med din pris: at købe strøm koster $prijs pr. kWh, at sælge giver $terug og koster $kosten. Hver kWh, du selv bruger, sparer altså $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Så længe du har nettoafregning, bliver det, du sælger, modregnet i det, du køber. Men gebyret betaler du af alt, du sælger. Hver kWh, du selv bruger, sparer altså $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Gebyr for salg af strøm: det beløb, du selv har skrevet, fra din årsopgørelse eller prisliste.';
  @override
  String get waarom =>
      'Hvorfor?';
  @override
  String get waaromMoment =>
      'Hvorfor dette tidspunkt?';
  @override
  String waaromVan(String naam) =>
      '$naam: hvorfor dette tidspunkt?';
  @override
  String get zoRekenenWe =>
      'Sådan regner vi';
  @override
  String get bronnenKop =>
      'Kilder';
  @override
  String get weerBronHint => 'Viser vejrkilden';
  @override
  String get alleBronnen =>
      'Alle kilder';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'På et almindeligt tidspunkt (start mellem $van og $tot) er det ${approxKwh(kwh)} i gennemsnit (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Appen sammenligner starttider med en halv times mellemrum og vælger den start, hvor solen dækker kørslerne bedst.';
  @override
  String get regelNaWas =>
      'Tørretumbleren starter først, når vaskemaskinen er færdig.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Den passer ikke længere ind i den mest solrige del af dagen. Bagefter dækker solen stadig ${approxPercent(pct)}; fra ${percent(min)} planlægger appen den alligevel.';
  @override
  String get regelNaElkaar =>
      'To apparater varmer aldrig op samtidig: det næste starter, når det forrige har varmet op.';
  @override
  String regelTimerPast(String uren) =>
      'Din timer rækker højst $uren frem; dette tidspunkt ligger inden for.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Din timer rækker højst $uren frem. Derfor sætter du den fra $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Du sagde, at der er nogen hjemme om dagen.'
      : 'Du sagde, at der ikke er nogen hjemme om dagen. Så starter timeren kørslen, og tørretumbleren kører kun, når nogen er hjemme.';
  @override
  String regelThuiskomst(String tijd) =>
      'Du kommer hjem omkring $tijd: så er kørslen lige færdig.';
  @override
  String get regelOffGrid =>
      'Off-grid: appen planlægger kun det, dit batteri og din inverter kan klare.';
  @override
  String waaromSchatting(String tijd) =>
      'Skøn ud fra vejrudsigten fra $tijd. Jo længere frem, jo mere usikkert.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'På det bedste tidspunkt giver dine paneler kun ${approxKwh(kwh)} mere egen sol end på et almindeligt tidspunkt. Under $grens\u00A0kWh nævner appen ikke noget tidspunkt.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag kan en vask få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgen'} ${approxKwh(kwhNu)}. Appen siger kun »vent«, når en senere dag giver mindst $grens\u00A0kWh mere.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Med din pris: at købe strøm koster $prijs pr. kWh, at sælge giver $terug. Hver kWh, du selv bruger, sparer altså $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Du har ikke indtastet din egen pris. Appen regner med skønnet for dit land: en kWh, du selv bruger, sparer $bereik. Vi tager den lave ende: $laag.';
  @override
  String get bronSchatting =>
      'Skøn for dit land: SunMoments egen undersøgelse af elpriser og afregning for solstrøm (oktober–november 2026).';
  @override
  String get somNietGeteld =>
      'Ikke medregnet: resten af dit elforbrug, og hvad et hjemmebatteri gør.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Kun kørsler, du markerede med »$aan« eller »$timer«, tæller med.';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n kørsel: i alt ${approxKwh(kwh)} ekstra egen sol.', other: '$n kørsler: i alt ${approxKwh(kwh)} ekstra egen sol.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Almindeligt tidspunkt ($van–$tot): i gennemsnit $prijs pr. kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Din vane ($uren): i gennemsnit $prijs pr. kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam på det planlagte tidspunkt: i gennemsnit $prijs pr. kWh.';
  @override
  String get somPrijzenEigen =>
      'Priser: dem, du selv har indtastet.';
  @override
  String somPrijzenVast(String bron) =>
      'Priser: de faste priser for disse timer ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "I dag" : "I morgen"} fra $van til $tot er der en chance for en negativ pris. Det er et skøn, så det er ikke sikkert. Det, der alligevel skal køre, kan du starte da.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Der er en chance for en negativ pris nu, indtil $tot. Det er et skøn, så det er ikke sikkert. Det, der alligevel skal køre, kan du starte nu.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Mellem kl. $van og $tot er der en chance for en negativ pris: så kan det koste dig penge at sende strøm ud på nettet. Brug så meget som muligt selv.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Anslået pris under kørslen: i gennemsnit $prijs pr. kWh, sandsynligvis mellem $lo og $hi. På et almindeligt tidspunkt ($van–$tot) den dag: i gennemsnit $gewoon. Et skøn, ikke spotprisen.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Spotpris under kørslen: i gennemsnit $prijs pr. kWh. På et almindeligt tidspunkt ($van–$tot) den dag: i gennemsnit $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Med dit netselskabs nettarif, uden afgifter og dit elselskabs tillæg.'
      : 'Uden afgifter, nettarif og dit elselskabs tillæg.';
  @override
  String regelWakker(String van, String tot) =>
      'Det, du selv tænder, og tørretumbleren planlægger appen kun mellem $van og $tot.';
  @override
  String get regelGoedkoopst =>
      'Appen vælger det billigste tidspunkt, der stadig kan nås.';
  @override
  String get somGoedkoopBeurt =>
      'For hver kørsel ser vi på prisforskellen: prisen vi sammenligner med minus prisen på selve tidspunktet. Den forskel gange kørslens kWh er din besparelse. Vi regner med dine egne priser fra da du markerede den.';
  @override
  String get somTip =>
      'Pr. tip: kWh fra kilden × din egen pris.';
  @override
  String somMetUren(String som) =>
      'Med dine billige timer: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Med én pris: $som';
  @override
  String somOpZon(String som) =>
      'På egen sol: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Billige timer og tips: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Sol: ${approxKwh(zon)}. Fast forbrug: ${approxKwh(vast)}. Planlagte kørsler: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Batteri: ${approxKwh(begin)} ved dagens start, ${approxKwh(eind)} ved slutningen.';
  @override
  String ogSomKrap(String reserve) =>
      'Knapt betyder: batteriet er ved dagens slutning under ${approxKwh(reserve)} eller løber tomt. Så meget holder appen selv tilbage som reserve.';
  @override
  String get taalLandWijzig => 'Skift';
  @override
  String get beveiligingMail =>
      'Sikkerhedsproblem? Skriv til os.';
  @override
  String get meldingAanzetten => 'Slå til';
  @override
  String get urenOntbreken =>
      'Vælg, hvilke timer der er billigere. Indtil da regner appen med én pris.';
  @override
  String urenVerlopen(String naam) =>
      'Appen er ikke sikker på, at dine timer ($naam) stadig passer. Opdater appen, eller indtast selv dine billige timer. Indtil da regner appen med én pris.';
  @override
  String get urenKiezen =>
      'Vælg dine billige timer';
  @override
  String get uurprijzenNogNiet =>
      "Timepriserne for denne dag er her ikke endnu. Priserne for i morgen kommer som regel i løbet af eftermiddagen eller aftenen.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Der er ingen forbindelse, så timepriserne for denne dag er ikke kommet.";
  @override
  String dektMetZon(int pct) => 'Solen dækker ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} sol';
  @override
  String morgenTijd(String tijd) => 'i morgen $tijd';
  @override
  String startMorgenRond(String tijd) => 'Starter i morgen omkring kl. $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Dit netselskab ligger i Østdanmark (DK2), din by i Vestdanmark (DK1). Appen bruger priserne for dit netselskab.'
      : 'Dit netselskab ligger i Vestdanmark (DK1), din by i Østdanmark (DK2). Appen bruger priserne for dit netselskab.';
  @override
  String get teWeinigZonKort =>
      'Dine solceller giver for lidt strøm til dine apparater.';
  @override
  String get huisOnder16 =>
      'Er du under 16? Så spørg først en forælder.';
  @override
  String get huisQrUitleg =>
      'Ved siden af hinanden? Scan koden med den anden telefon: »Jeg har en kode«, derefter »Scan koden«.';
  @override
  String get huisQrLabel =>
      'Kode som QR-kode. Scan den med den anden telefon';
  @override
  String get huisScan =>
      'Scan koden';
  @override
  String get huisScanUitleg =>
      'Ret kameraet mod QR-koden på den anden telefon.';
  @override
  String get huisGeenCamera =>
      'Kameraet virker ikke her. Indsæt eller skriv koden.';
  @override
  String get kwhWatIs =>
      'Hvad er kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh er en mængde strøm. Appen regner én vask som cirka $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Jo længere bjælken er, jo mere sol den dag.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Dine solceller giver for lidt strøm til dine apparater ${isToday ? 'i dag' : 'i morgen'}. Tænd apparaterne, når det passer dig.';
  @override
  String get zonVergelijk =>
      clockTexts('Sammenlignet med et almindeligt tidspunkt mellem 07:00 og 22:00: kun den ekstra strøm fra din egen sol tæller som sparet.');
  @override
  String get checkMeldingKlaar => 'Den næste besked er planlagt';
  @override
  String get checkMeldingGeen =>
      'Der er ingen besked planlagt lige nu. Det er normalt, når der ikke er et godt tidspunkt på vej, eller når det ikke er en af dine beskeddage.';
  @override
  String get checkGeplandGeenPanelen =>
      'Ingen morgenbesked planlagt. Det er normalt, når der ikke kommer flere billige tidspunkter i dag, eller når i dag ikke er en af dine beskeddage.';
  @override
  String proefStartKort(int dagen) =>
      'Prøveperioden starter, når du trykker på knappen, og varer $dagen dage.';
  @override
  String get plaatsVraag =>
      'Hvor bor du?';
  @override
  String get apparatenVraag =>
      'Hvilke apparater bruger du?';
  @override
  String get meldingGoedkoop =>
      'Send mig en besked om de billige timer';
  @override
  String get ogOpHetNet =>
      'Tilsluttet elnettet';
  @override
  String get koopGeeftJe =>
      'Køb én gang, så får du:';
  @override
  String get netbedrijfGeen =>
      'Intet netselskab med det navn.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Sammenlignet med din vane: gennemsnitsprisen fra $uren den dag.';
  @override
  String planScheeltGewoonte(String money) =>
      'Sammenlignet med din vane sparer du ca. $money med denne plan';
  @override
  String get netbedrijfVraag =>
      'Dit netselskab';
  @override
  String get netbedrijfHint =>
      'Navnet står på din regning.';
  @override
  String get netbedrijfZoek =>
      'Søg';
  @override
  String get netbedrijfNietGeladen =>
      'Listen kunne ikke hentes. Tjek din internetforbindelse, og prøv igen.';
  @override
  String get contractCheckTitel =>
      'Passer din aftale til dig?';
  @override
  String get contractCheckKanNiet =>
      'Passer din aftale til dig? Det kan appen ikke regne ud for denne aftale endnu.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Kørsler sidste måned: $beurten. Med dine billige timer kostede de ${approx(eigen)}, med én pris ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Kørsler siden $sinds: $beurten. Med dine billige timer kostede de ${approx(eigen)}, med én pris ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Kørsler sidste måned: $beurten af $nodig. Aftaletjekket vises fra $nodig kørsler.';
  @override
  String get contractCheckPast =>
      'For disse apparater passer din aftale.';
  @override
  String get contractCheckNiet =>
      'For disse apparater havde én pris været billigere.';
  @override
  String get contractCheckScope =>
      'Kun for din vaskemaskine, opvaskemaskine og tørretumbler. Resten af din strøm tæller ikke med.';
  @override
  String get prijsEenVergelijk =>
      'Én pris hele dagen (til sammenligning)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Besked, når det bliver billigt';
  @override
  String get nuGoedkoopUitleg =>
      'Når de billige timer begynder, og du endnu ikke har meldt, at din maskine kører.';
  @override
  String get nuGoedkoopTitel =>
      'Billigt nu';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Godt tidspunkt til: $apparaten. Billigt indtil kl. $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Prøv SunMoment gratis i $dagen dage';
  @override
  String proefStartUitleg(int dagen) =>
      'Prøveperioden starter, når du trykker på knappen, og varer $dagen dage. Derefter er kun dagens mest solrige tidspunkt gratis.';
  @override
  String get proefStartDicht =>
      'Efter prøveperioden bliver dette låst, indtil du køber:';
  @override
  String proefStartPrijs(String prijs) =>
      'Den fulde version koster $prijs som engangsbetaling. Intet abonnement.';
  @override
  String proefStartKnop(int dagen) =>
      'Start $dagen dage gratis';
  @override
  String proefGestart(int dagen) =>
      'Din prøveperiode er startet: alt er åbent i $dagen dage.';
  @override
  String proefUitlegVast(int dagen) =>
      'Prøveperioden varer $dagen dage fra den dag, du startede den.';
  @override
  String get winkelWegIos =>
      'App Store kan ikke nås lige nu. Åbn App Store, tjek at du er logget ind, og prøv igen.';
  @override
  String get geenAankoopIos =>
      'Intet køb fundet på denne Apple-konto.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Sidst opdateret automatisk: $tijd. Åbn SunMoment en gang imellem, så passer dine beskeder.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'Beskeden fra kl. $tijd er ikke kommet endnu.';
  @override
  String get hulpIntroIos =>
      'Sådan bliver dine beskeder ved med at komme:';
  @override
  List<String> get hulpStappenIos => const [
        'Åbn SunMoment en gang imellem. Så gør appen beskederne klar til de næste dage.',
        'Tjek, at beskeder er slået til: Indstillinger → Notifikationer → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Slå Opdater apps i baggrunden til: Indstillinger → Generelt → Opdater apps i baggrunden → SunMoment. Strømsparetilstand sætter den på pause.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Hold fingeren på et tomt sted på din hjemmeskærm. Tilføj så SunMoment-widgetten.';
  @override
  String get vooruitTitel =>
      'Måske sol i dag';
  @override
  String get vooruitTekst =>
      'Vejrudsigten er gammel. Åbn SunMoment, så ser du dagens plan.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'I din prøveperiode: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten kørsel', other: '$beurten kørsler'),
        if (tips > 0) _plural(tips, one: '$tips tip', other: '$tips tips'),
      ].join(' og ')}, ${approxKwh(kwh)} brugt${geld == null ? '' : '. Det sparede dig anslået $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Endnu $approxPrefix${_plural(beurten, one: '$beurten kørsel', other: '$beurten kørsler')}, så har du tjent de $prijs hjem.';
  @override
  String proefAlTerug(String prijs) =>
      'Det er efter vores skøn allerede mere end de $prijs, SunMoment koster.';
  @override
  String get terugverdiendTitel =>
      'SunMoment har tjent sig hjem (skøn)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Siden du begyndte, har det sparet dig ${approx(bespaard)}. SunMoment kostede $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Sådan virker det: appen vælger de mest solrige dage, cirka 2 eller 3 om ugen, ${timer ? 'og siger, hvor mange timer du skal stille timeren på' : 'og siger, hvornår du skal tænde for apparatet'}. Grå dag? Så siger den, om det betaler sig at vente.${knop ? ' Tryk på »${timer ? timerGezet : gedaan}«, når du gør det; mere skal du ikke huske.' : ''}'
      : 'Sådan virker det: hver dag ser du, hvad du kan gøre i dag for at spare. Tryk på knappen, når du gør det: så tæller appen, hvad du sparer.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Billigt i dag' : 'Billigt i morgen'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Tidspunktet betyder ikke noget';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Batteri i aften ${approxPercent(pct)}' : 'Batteri i morgen aften ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Med din elpris er tidspunktet ligegyldigt. Derfor sender appen ingen beskeder.';
  @override
  String get ritmeElkeDag => 'Hver dag';
  @override
  String get panelenOngeveer => 'Cirka hvor mange paneler?';
  @override
  String panelenGeschat(String panelen) =>
      'Så regner appen med $panelen. Planen er så et skøn.';
  @override
  String get meerDetails => 'Flere detaljer';
  @override
  String get meesteZon => 'mest sol';
  @override
  String get panelenVraag =>
      'Har du solceller?';
  @override
  String get contractVraag =>
      'Hvordan betaler du for din strøm?';
  @override
  String get contractEen =>
      'Samme pris hele dagen';
  @override
  String get contractVast =>
      'Billigere på faste tidspunkter';
  @override
  String get contractUur =>
      'En ny pris hver time eller hvert kvarter';
  @override
  String get contractHint =>
      'Se på din regning. To eller flere forskellige priser pr. kWh: billigere på faste tidspunkter. Én pris, eller den samme pris to gange: samme pris hele dagen.';
  @override
  String get contractDk =>
      clockTexts('Næsten alle netselskaber tager mere fra 17:00 til 21:00. Det tager appen højde for.');
  @override
  String get contractUurGeen =>
      "Appen kan ikke vise timepriser for dit område. Se dem i dit elselskabs app.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Appen viser foreløbig ikke længere timepriser her: Vi må ikke længere bruge de priser. Se dem i dit elselskabs app.";
  @override
  String get welkeUren =>
      'Hvilke timer er billigere?';
  @override
  String get eigenUren =>
      'Mine egne timer';
  @override
  String get goedkoopVan =>
      'Billigt fra';
  @override
  String get goedkoopTot =>
      'til';
  @override
  String get weekendGoedkoop =>
      'Billigt hele weekenden';
  @override
  String get extraBlok =>
      'Endnu et billigt tidsrum';
  @override
  String get weekendEigenUren =>
      'Andre billige timer i weekenden';
  @override
  String get seizoenEigenUren =>
      'Andre billige timer om sommeren eller vinteren';
  @override
  String get seizoenUitleg =>
      'Vælg de måneder, der har andre timer. I de andre måneder gælder timerne ovenfor.';
  @override
  String get seizoenMaanden =>
      'Hvilke måneder?';
  @override
  String get seizoenGeenMaand =>
      'Vælg mindst én måned. Uden en måned gælder disse timer aldrig.';
  @override
  String get seizoenWeekendVoorrang =>
      'I weekenden gælder det, du valgte for weekenden, også i disse måneder.';
  @override
  String get nlVoorstel =>
      'Sådan er det oftest. I nogle områder er det anderledes: se i din aftale.';
  @override
  String get prijzenVraag =>
      'Hvad koster en kWh? Du kan lade feltet stå tomt.';
  @override
  String get bandLaag =>
      'Gratis eller meget billigt';
  @override
  String get bandDal =>
      'Billige timer';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "En del af programmet kører i de billige timer ($tijd).";
  @override
  String get bandMidden =>
      'Almindelige timer';
  @override
  String get bandPiek =>
      'Dyre timer';
  @override
  String get prijsPerKwh =>
      'Pris pr. kWh';
  @override
  String get geenGoedkoopMoment =>
      'Der er ikke flere billige tidspunkter i dag.';
  @override
  String get heleDagGoedkoop =>
      'I dag gælder din lave pris hele dagen. Tidspunktet er ligegyldigt.';
  @override
  String get eenPrijs =>
      'Du betaler samme pris hele dagen. Så er tidspunktet ligegyldigt.';
  @override
  String get prijsUitnodiging =>
      'Skriv dine priser, så ser du, hvad det sparer.';
  @override
  String get prijzenInvullen =>
      'Indtast priser';
  @override
  String get goedkoopTitel =>
      'Billige timer og tips';
  @override
  String get goedkoopUitleg =>
      clockTexts('Sammenlignet med gennemsnitsprisen fra 07:00 til 22:00 den dag.');
  @override
  String get tipKop =>
      'Tip';
  @override
  String get tipWas30 =>
      'Vask ved 30 °C i stedet for 40 °C. Så bruger maskinen kun en tredjedel til halvdelen af strømmen.';
  @override
  String get tipWasEco =>
      'Vælg programmet eco 40-60. Det bruger i gennemsnit 25\u00A0% mindre strøm end bomuld.';
  @override
  String get tipWasVol =>
      'Vask altid med fuld tromle.';
  @override
  String get tipVaatEco =>
      'Sæt opvaskemaskinen på eco. Det sparer mere end 25\u00A0% strøm.';
  @override
  String get tipVaatVol =>
      'Start først opvaskemaskinen, når den er helt fuld. Så kører den sjældnere: altid fuld i stedet for trekvart fuld sparer næsten 20\u00A0% strøm.';
  @override
  String get tipVoorspoelen =>
      'Skyl ikke opvasken af i varmt vand først.';
  @override
  String get tipLijn =>
      'Det er solskin i dag. Hæng vasketøjet ud i stedet for at bruge tørretumbleren.';
  @override
  String get tipWarmtepomp =>
      'En varmepumpetørretumbler bruger omkring 70\u00A0% mindre strøm end en almindelig.';
  @override
  String get doeIk =>
      'Det gør jeg';
  @override
  String get nietVoorMij =>
      'Ikke for mig';
  @override
  String get tipGeteld =>
      'Talt med';
  @override
  String contractHintLand(String naam) =>
      'På din regning hedder det: $naam.';
  @override
  String bron(String b) =>
      'Kilde: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} i de billige timer';
  @override
  String tipScheelt(String x) =>
      'Sparer ${approx(x)} hver gang.';
  @override
  String goedkoopWeek(int n) =>
      'Denne uge $n× i de billige timer';
  @override
  String tipsAantal(int n) =>
      'Tips fulgt: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Billigt: $uren${weekend ? ', hele weekenden' : ''}${zondag ? ', hele søndagen' : ''}${feestdagen ? ' og på helligdage' : ''}';
  @override
  String get huisNieuweCode =>
      'Lav en ny forbindelseskode';
  @override
  String get huisNieuweCodeVraag =>
      'Gør det, hvis nogen har koden, som ikke skal kunne se med, for eksempel på en gammel telefon. Denne telefon bruger derefter kun den nye kode. Bed snart de andre i husstanden om at indtaste den nye kode én gang: indtil da kan den, der har den gamle kode, stadig se, hvad de deler.';
  @override
  String get huisNieuweCodeKnop =>
      'Lav ny kode';
  @override
  String get huisNieuweCodeGemaakt =>
      'Ny kode lavet. Send den til de andre i husstanden.';
  @override
  String get huisVerhuisd =>
      'En i husstanden har lavet en ny kode. Spørg efter den nye kode, og indtast den herunder.';
  @override
  String get huisOpnieuwKoppelen =>
      'Efter gendannelse af en backup er telefonen ikke længere forbundet. Forbind den igen.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Besked planlagt kl. $tijd.',
        DayNote.sent => 'Besked sendt kl. $tijd.',
        DayNote.heldBack => 'Beskeden fra kl. $tijd er ikke kommet endnu: Android holder den tilbage.',
        DayNote.off => 'Ingen besked: morgenbeskeden er slået fra.',
        DayNote.quiet => 'Ingen besked: beskeder er på pause.',
        DayNote.noForecast => 'Ingen besked: der var ingen vejrudsigt endnu.',
        DayNote.trialOver => 'Ingen besked: prøveperioden er slut.',
        DayNote.trialNotStarted => 'Ingen besked: prøveperioden er ikke startet endnu.',
        DayNote.otherZone => 'Ingen besked: din telefon var i en anden tidszone.',
        DayNote.noGoodMoment => 'Ingen besked: intet godt tidspunkt med sol.',
        DayNote.rhythm => 'Ingen besked: ikke en af dine mest solrige dage.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Ingen besked: samme sol som dagene før, hvor du allerede fik en.',
        DayNote.notRun => 'Ingen besked: appen fik ikke mulighed for at planlægge.',
      };
  @override
  String get meldingPerDag => 'Pr. dag';
  @override
  String get checkAllesGoed => 'På denne telefon er alt klar til beskeden.';
  @override
  String get fixMeldingen => 'Slå beskeder til';
  @override
  String get fixBatterij => 'Åbn batteriindstillinger';
  @override
  String fixUitleg(String merk) => 'Hjælp til $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} fra din egen sol';
  @override
  String planScheelt(String money) => 'Med denne plan sparer du ca. $money';
  @override
  String get overzichtTitel =>
      "Din besparelse";
  @override
  String get dezeWeek => 'Denne uge';
  @override
  String get dezeMaand => 'Denne måned';
  @override
  String get sindsBegin => 'Siden start';
  @override
  String waardVanaf(String money, int year) =>
      'Når nettoafregningen stopper ($year), er den samme mængde egen sol værd ${approx(money)}. Det, du gør indtil da, hører stadig under nettoafregningen.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Skøn: hvad hver kørsel cirka bruger. Penge: den ekstra strøm fra din egen sol, gange hvor meget mere en kWh af den er værd end en solgt.'
      : 'Skøn: hvad hver kørsel cirka bruger.';
  @override
  String get overzichtSamen =>
      'Uge og måned tæller din husstand med. Siden start: kun dine egne kørsler.';
  @override
  String get voorwaarden => 'Vilkår';
  @override
  String get koopGeldTerug =>
      "Ikke tilfreds? Fortryder du inden for 14 dage, får du pengene tilbage.";
  @override
  String get ogVraag =>
      "Ingen tilslutning til elnettet (hus, hytte, båd, autocamper)";
  @override
  String get ogVraagUitleg =>
      'Til en hytte, båd, autocamper eller et hus med kun paneler og et batteri. Appen regner så i kWh og batteri, ikke i penge.';
  @override
  String get ogTitel =>
      'Off-grid og batteri';
  @override
  String ogKort(String kwh, int pct) =>
      'Batteri $kwh\u00A0kWh, ${percent(pct)} brugbart';
  @override
  String get ogBatterijKwh =>
      'Hvor stort er dit batteri?';
  @override
  String get ogBatterijKwhHint =>
      'Volt × Ah ÷ 1000. For eksempel 12\u00A0V × 200\u00A0Ah = 2,4 kWh.';
  @override
  String get ogSoort =>
      'Batteritype';
  @override
  String get ogLithium =>
      'Litium (LiFePO4)';
  @override
  String get ogLood =>
      'Blysyre, AGM eller gel';
  @override
  String ogBruikbaar(int pct) =>
      'Du bruger højst ${percent(pct)} af batteriet';
  @override
  String get ogBruikbaarUitleg =>
      'Blysyre holder meget kortere, hvis du aflader det under halvdelen. Det slides også, hvis det længe ikke bliver helt opladet. Lad det derfor helt op en gang imellem.';
  @override
  String get ogVerbruik =>
      'Forbrug pr. dag uden store apparater';
  @override
  String get ogVerbruikUitleg =>
      'Køleskab, lys, pumpe, opladning og selve din inverter. Ikke vaskemaskinen: den planlægger appen.';
  @override
  String get ogSchatten =>
      'Hjælp mig med at anslå';
  @override
  String ogApparaat(int n) =>
      'Apparat $n';
  @override
  String get ogWatt =>
      'Watt';
  @override
  String get ogUren =>
      'Timer pr. dag';
  @override
  String ogSchatting(String kwh) =>
      'I alt ${approxKwh(kwh)} pr. dag';
  @override
  String get ogOmvormer =>
      'Hvor mange watt kan din inverter give?';
  @override
  String get ogOmvormerUitleg =>
      'Det står på typeskiltet. Lad feltet stå tomt, hvis du ikke ved det.';
  @override
  String get ogWaarschuw =>
      'Advar mig aftenen før en knap dag';
  @override
  String get ogKaartTitel =>
      'Dit batteri';
  @override
  String ogNu(int pct) =>
      'Nu ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'I aften ${approxPercent(pct)}' : 'I morgen aften ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Til overs i dag: ${approxKwh(kwh)} til vasken.' : 'Til overs i morgen: ${approxKwh(kwh)} til vasken.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Nok i dag til det faste forbrug, lidt til overs til store apparater.' : 'Nok i morgen til det faste forbrug, lidt til overs til store apparater.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Knapt i dag: spar på strømmen eller planlæg generatoren.' : 'Knapt i morgen: spar på strømmen eller planlæg generatoren.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Fra ${weekdagLang(weekday)} bliver det stramt. Vask hellere før.';
  @override
  String get ogGeschat =>
      'Skøn: appen ved ikke, hvor fuldt dit batteri er.';
  @override
  String get ogStandKnop =>
      'Hvor fuldt er det nu?';
  @override
  String get ogStandVraag =>
      'Hvor fuldt er dit batteri nu?';
  @override
  String get ogStandUitleg =>
      'Se på din batterimonitor eller inverter.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Ikke plads i batteriet i dag: $names.' : 'Ikke plads i batteriet i morgen: $names.';
  @override
  String ogTeZwaar(String names) =>
      'For kraftig til din inverter: $names.';
  @override
  String get ogKoudeWas =>
      "En kold vask varmer ikke vandet op og bruger meget mindre strøm.";
  @override
  String get ogMeldingTitel =>
      'Det bliver stramt i morgen';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Dit batteri løber nok tør for strøm i morgen omkring $tijd. Spar på strømmen, eller planlæg at køre generatoren.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Dit batteri løber nok tør for strøm i morgen. Spar på strømmen, eller planlæg at køre generatoren.' : 'Dit batteri falder i morgen til ${approxPercent(pct)}. Spar på strømmen.';
  @override
  String get prijsKop => 'Dynamisk elaftale';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Billigste tidspunkt${nacht ? ' (i nat)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Strøm er dyr ${isToday ? 'i dag' : 'i morgen'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Spotprisen er under nul ${isToday ? "i dag" : "i morgen"} fra $van til $tot. Så er strømmen billigst den dag. Det, der alligevel skal køre, kan du starte da.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Spotprisen er under nul nu, indtil $tot. Lige nu er strømmen billigst i dag. Det, der alligevel skal køre, kan du starte nu.";
  @override
  String get prijsBron =>
      'Spotpriser (dynamisk elaftale): Energinet (www.energidataservice.dk), CC BY 4.0. Appen rangerer dem pr. dag.';
  @override
  String get schattingLabel =>
      "Skøn";
  @override
  String get schattingLabelUitleg =>
      "Skøn, ikke spotprisen. Tryk for en forklaring.";
  @override
  String get schattingUitlegTitel =>
      "Sådan laver vi dette skøn";
  @override
  String get schattingKopEigen =>
      "Vores egen beregning";
  @override
  String get schattingKopHoe =>
      "Sådan regner vi";
  @override
  String get schattingKopGoed =>
      "Hvor godt er skønnet?";
  @override
  String get schattingKopBronnen =>
      "Kilder";
  @override
  String get schattingKopNiet =>
      "Det bruger vi ikke";
  @override
  String get schattingEigen =>
      "Timepriserne i appen er et skøn, som SunMoment selv laver. Det er ikke den rigtige spotpris, og den rigtige pris kan være anderledes. Derfor ser du ved et skøn intet beløb for, hvad en kWh koster dig.";
  @override
  String get schattingMethodeNu =>
      "Elbørsen offentliggør hver dag timepriserne for i morgen. Appen har ikke de priser for dit land, så vi regner dem selv ud. Vi tager udgangspunkt i spotpriserne i nabolande, som Energinet offentliggør dem under en åben licens, og justerer dem med prognoser for vind, sol og elforbrug i Tyskland og Danmark.";
  @override
  String get schattingMethodeVooruit =>
      "For dage, der endnu ikke har en pris, regner vi frem. Vi ser kun på de rigtige priser for de seneste dage i det område og på dagen og klokkeslættet. Vejrudsigter bruger vi ikke her. Jo længere frem, jo mere usikkert.";
  @override
  String schattingFout(String cent) =>
      "I gennemsnit lå skønnet omkring $cent cent pr. kWh fra den rigtige pris.";
  @override
  String schattingTop3(int n) =>
      "Ser man på de 3 billigste timer på en dag, havde skønnet i gennemsnit $n ud af 10 af dem rigtigt.";
  @override
  String schattingBand(int n) =>
      "Nogle gange ser du et interval: »sandsynligvis mellem … og …«. I $n ud af 10 tilfælde lå den rigtige pris inden for intervallet.";
  @override
  String get schattingNietTeMeten =>
      "Vi kan ikke måle det for selve dit land, fordi vi ikke har den rigtige pris. Derfor måler vi i lignende områder, hvor vi kender den rigtige pris. I dit land kan skønnet ramme længere ved siden af.";
  @override
  String get schattingAchterafGemeten =>
      "Vi måler det ved bagefter at sammenligne skønnet med den rigtige pris.";
  @override
  String schattingGemetenOp(String waar) =>
      "Målt på: $waar.";
  @override
  String get schattingZekerHoog =>
      "Hvor sikkert: højt.";
  @override
  String get schattingZekerMiddel =>
      "Hvor sikkert: middel. Brug skønnet som en retning, ikke som et løfte.";
  @override
  String get schattingZekerLaag =>
      "Hvor sikkert: lavt. Brug kun skønnet som en grov retning.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Tallene blev opdateret den $datum.";
  @override
  String get schattingBronnenUitleg =>
      "Skønnet er vores eget arbejde, lavet ud fra åbne data. Vi har bearbejdet de data. Dem, der har lavet dataene, har hverken lavet eller godkendt skønnet.";
  @override
  String get schattingNiet =>
      "Der følger intet om dig med: appen henter kun filen for dit prisområde, og den er den samme for alle der. Som ved enhver forespørgsel ser serveren din IP-adresse (se privatlivspolitikken). Vi bruger ingen betalte data fra elbørsen, kun åbne data med en licens eller med skriftlig tilladelse.";
  @override
  String get schattingTwijfel =>
      "I tvivl? Se i dit elselskabs app: der står din rigtige pris.";
  @override
  String get schattingWebsite =>
      "Mere forklaring på vores hjemmeside";
  @override
  String get schattingNietBeschikbaar =>
      "Der er lige nu intet skøn over timeprisen for dit område. Appen bruger så ingen timepriser.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "I områder, der ligner dit, lå skønnet i gennemsnit omkring $cent cent pr. kWh fra den rigtige spotpris.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Hvilke timer der bliver billigst, er svært at sige et par dage frem. Af de 3 billigste timer på en dag havde skønnet i gennemsnit kun $n ud af 10 rigtigt, omtrent lige så ofte som hvis man bare ser på ugen før. Skønnet siger mest, om en dag bliver billig eller dyr.";
  @override
  String get schattingAchtervoegsel =>
      " (skøn)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Timepriserne i New Zealand kommer først på selve dagen, som regel i løbet af formiddagen.";
  @override
  String get prijsBronNz =>
      "Timepriser i New Zealand: prognose fra Electricity Authority, CC BY 4.0. Appen rangerer dem pr. dag.";
  @override
  String prijsBronPse(String dag) =>
      "Timepriser i Polen: RCE fra PSE S.A. (raporty.pse.pl), hentet $dag. Appen har bearbejdet dataene og rangerer dem pr. dag.";
  @override
  String get prijsOntarioRpp =>
      "De fleste husstande i Ontario betaler en fast tidstarif. Vælg kun dette, hvis din elpris følger markedet time for time.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Forventet billigt${nacht ? ' (i nat)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Den forventede engrospris er under nul ${isToday ? "i dag" : "i morgen"} fra $van til $tot. Så er strømmen sandsynligvis billigst den dag. Det, der alligevel skal køre, kan du starte da.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Den forventede engrospris er under nul nu, indtil $tot. Lige nu er strømmen sandsynligvis billigst i dag. Det, der alligevel skal køre, kan du starte nu.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Forventet engrospris under kørslen: i gennemsnit $prijs pr. kWh. På et almindeligt tidspunkt ($van–$tot) den dag: i gennemsnit $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Forventet engrospris under 0: $venster";
  @override
  String get prijsBronIeso =>
      "Timepriser i Ontario: IESO. © Independent Electricity System Operator; se vilkårene på www.ieso.ca. Appen rangerer dem pr. dag.";
  @override
  String get prijsSchattingBron =>
      'Anslåede timepriser: vores eget skøn, ikke børsprisen. Lavet ud fra nabolandenes børspriser (Kilde: Energinet, www.energidataservice.dk) og tyske prognoser (Kilde: Bundesnetzagentur | SMARD.de), CC BY 4.0, bearbejdet. Den rigtige pris kan afvige.';
  @override
  String get prijsBronAemo =>
      'Spotpriser (dynamisk elaftale) i Australien. Kilde: AEMO. Appen rangerer dem pr. dag.';
  @override
  String tariefBedoelJe(String amount) =>
      'Det er for meget for 1 kWh. Mener du $amount?';
  @override
  String get tariefTitel =>
      'Din elpris';
  @override
  String get tariefPrijsKort =>
      'Elpris pr. kWh';
  @override
  String get tariefPrijsVraag =>
      'Hvad betaler du pr. kWh? Med afgifter og moms. Det står på din regning.';
  @override
  String get tariefTerugKort =>
      'Afregningspris pr. solgt kWh';
  @override
  String get tariefTerugVraag =>
      'Hvad får du pr. kWh, du sælger? Får du intet, så skriv 0.';
  @override
  String get tariefSaldeerVraag =>
      'Jeg har nettoafregning / min måler løber baglæns';
  @override
  String get tariefSaldeerUitleg =>
      'Den strøm, du sælger, modregnes i den strøm, du køber.';
  @override
  String get tariefSaldeerTot =>
      'Til og med hvilket år?';
  @override
  String get tariefWeetNiet =>
      'Ved ikke';
  @override
  String get btwFout =>
      "Skriv en procentsats fra 0 til 50, fx 25 eller 12,5.";
  @override
  String get tariefFout =>
      'Skriv et beløb pr. kWh, med komma eller punktum.';
  @override
  String tariefSchatting(String gap) =>
      'Skøn for dit land: en kWh, du selv bruger, er ca. $gap mere værd end en, du sælger.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Får du alligevel betaling for strøm, du sender ud? Så skriv din egen pris ind.';
  @override
  String get tariefUitnodiging =>
      'Skriv din elpris, så ser du, hvad det giver.';
  @override
  String get tariefInvullen =>
      'Indtast elpris';
  @override
  String get metJouwTarief =>
      'med din pris';
  @override
  String get tariefSaldeert =>
      'Så længe du har nettoafregning, sparer god timing kun lidt på regningen.';
  @override
  String get tariefGeenVerschil =>
      'Med din pris er strøm, du selv bruger, ikke mere værd end strøm, du sælger. God timing giver så kun lidt.';
  @override
  String maandBespaard(String money) =>
      'Det sparede dig ${approx(money)}';
  @override
  String get tariefWissen =>
      'Ryd';
  @override
  String maandNaam(int month) => const [
        'januar', 'februar', 'marts', 'april', 'maj', 'juni', 'juli',
        'august', 'september', 'oktober', 'november', 'december'
      ][month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} på egen sol';
  }
  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Sammen ' : ''}$runs× på egen sol, '
      'på ${_plural(days, one: '$days dag', other: '$days dage')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Ca. $kwh\u00A0kWh brugt på et godt tidspunkt (skøn)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Sammen ' : ''}$runs× på egen sol i denne uge, '
      'på ${_plural(days, one: '$days dag', other: '$days dage')}';
  @override
  String get kaartSluiten => 'Luk';
  @override
  String datumKort(DateTime d) => '${d.day}. ${const [
        'jan.', 'feb.', 'mar.', 'apr.', 'maj', 'jun.', 'jul.', 'aug.',
        'sep.', 'okt.', 'nov.', 'dec.'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday).toLowerCase()} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 dage';
  @override
  String get pauzeWeek => '1 uge';
  @override
  String get pauze2Weken => '2 uger';
  @override
  String get pauzeDatum => 'Vælg en dato…';
  @override
  String pauzeTot(String datum) => 'På pause til og med $datum';
  @override
  String pauzeKort(String datum) => 'pause til og med $datum';
  @override
  String pauzeVandaag(String datum) =>
      'Beskeder på pause til og med $datum';
  @override
  String pauzeCheck(String datum) =>
      'Dine beskeder er på pause til og med ${datumEind(datum)}';
  @override
  String get pauzeWeerAan => 'Slå til igen';
  @override
  String get snelMorgenKort => 'I morgen';
  @override
  String get snelMorgenLang => 'Planen for i morgen';
  @override
  String get snelDelenKort => 'Del';
  @override
  String get snelDelenLang => 'Del planen';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Så meget sol har dit altansolcelleanlæg ikke haft siden ${d.day}. ${maandNaam(d.month)}.'
      : 'Så meget sol har dit tag ikke haft siden ${d.day}. ${maandNaam(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Så meget sol har dit altansolcelleanlæg ikke haft i $maanden måneder.'
      : 'Så meget sol har dit tag ikke haft i $maanden måneder.';
  @override
  String get perWeekKop => 'Om ugen';
  @override
  String get perWeekGeleerd => 'Så ofte tændte du dem.';
  @override
  String get kloptGisteren => 'Passede det i går?';
  @override
  String get weetJePrecies => 'Kender du tallet præcist? Skriv kWh ind';
  @override
  String get nietPerWeek => 'aldrig';
  @override
  String zetTimerOp(String uren) => 'Indstil timeren på $uren';
  @override
  String klaarRondZin(String tijd) => 'Færdig omkring kl. $tijd.';
  @override
  String startZelfRond(String tijd) => 'Den starter selv omkring kl. $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Indstil ${_plural(n, one: 'timeren', other: 'timerne')} '
      '${vanaf == null ? 'i morgen tidlig' : 'i morgen fra kl. $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Din plan for ${isToday ? 'i dag' : 'i morgen'}';
  @override
  String get kiesEerstTimer => 'Vælg først din timer';
  @override
  String voorstelLabel(String namen) => 'forslag: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Gemt. $n ${_plural(n, one: 'dag', other: 'dage')} mere, så tilpasser prognosen sig dine paneler.';
  @override
  String get opbrengstLeert => 'Gemt. Prognosen tilpasser sig dine paneler.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Appen forventer nu ${percent(pct)} ${lager ? 'mindre' : 'mere'}. Det har den lært af $dagen dage, du har skrevet ind.';
  // begin il
  @override
  String get ilTitel =>
      'Lær af din inverter';
  @override
  String get ilUitleg =>
      'Om aftenen aflæser appen, hvor meget strøm dine paneler lavede den dag. Så passer prognosen bedre og bedre til dit tag. Enheden skal måle alle dine paneler.';
  @override
  String get ilWacht =>
      'Ingen hel dag er målt endnu. Åbn appen to aftener i træk, efter solnedgang og hjemme.';
  @override
  String ilControle(int n) =>
      'Målte dage: $n af 5. Derefter lærer appen af dem.';
  @override
  String ilAnders(String paneel) =>
      'Målingen ligger langt fra det, appen forventer. Derfor lærer appen ikke af den. Måler enheden alle dine paneler? Er dine oplysninger under »$paneel« rigtige?';
  @override
  String ilLeert(int n) =>
      'Appen lærer af dine paneler. Målte dage: $n.';
  @override
  String get ilWeg =>
      'De målte dage er væk. Det, du selv har skrevet ind, bliver.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Appen forventer nu ${percent(pct)} ${lager ? 'mindre' : 'mere'}. Det har den lært af din målte produktion.';
  @override
  String get ilFactorGoed =>
      'Prognosen passer godt med din målte produktion.';
  @override
  String ilMarge(int pct) =>
      'På 4 ud af 5 dage gav dine solceller højst ${percent(pct)} mere eller mindre end forventet.';
  @override
  String ilWaakhond(String titel) =>
      'Er »$titel« slået til? Så tæller det, appen selv måler, også med. Det, du selv skriver ind, går forud.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Prognosen passer godt med det, du har skrevet ind ($dagen dage).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Udnyt ${isToday ? 'dagen i dag' : 'dagen i morgen'}: bagefter sandsynligvis '
      '${switch (n) { 2 => 'to', 3 => 'tre', _ => 'et par' }} dage med meget mindre sol.';
  @override
  String get grijsNa => ' Derefter mindre sol.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Om ugen: $lijst.${geleerd ? ' Så ofte tændte du dem.' : ''}';
  @override
  String get voorstelAanpassen => 'Tilpas';
  @override
  String get hoeVaakPerWeek => 'Hvor ofte kører hvert apparat om ugen?';
  @override
  String get geenVoorstel => 'Intet forslag';
  @override
  String heroTimerNu(String namen) => 'Indstil timeren nu: $namen';
  @override
  String heroAanNu(String namen) => 'Tænd nu: $namen';
  @override
  String get statusTimerNu => 'Indstil timeren nu';
  @override
  String get statusAanNu => 'Tænd nu';
  @override
  String get timerGezet => 'Timer indstillet';
  @override
  String timerGezetRond(String tijd) =>
      'Timer indstillet · starter omkring kl. $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => 'Timeren på $apparaat er indstillet';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Forventet ${isToday ? 'i dag' : 'i morgen'}: ${approxKwh(kwh)} fra dit tag';
  @override
  String get koopGratis => 'Stadig gratis: dagens mest solrige tidspunkt.';
  @override
  String get koopOok => 'Køb én gang, så får du også:';
  @override
  List<String> get koopPunten => const [
        'Din plan med timertider',
        'Beskeder',
        'I morgen og de næste dage',
        'Widgetten',
        'Bil og varmt vand',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat startet';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Noteret.'
          : '$apparaat startet. Noteret.';
  @override
  String aangezetOm(String tijd) => 'Startet kl. $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat er startet';
  @override
  String get opbrengstFout => 'Skriv et tal, for eksempel 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "I går forventede appen $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Det er mere, end dine solceller kan give på en dag. Står der Wh? Så del med 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Tiderne er i $plaats-tid. Beskeder er sat på pause, mens din telefon er i en anden tidszone.';
  @override
  String zonweekBespaard(String money) => 'Sparet siden start: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Fra $year sparer det dig ca. $money';
  @override
  String get waakhond => 'Produktionsvagt';
  @override
  String get waakhondUnknown =>
      'Der er ikke nok data endnu. Skriv af og til din dagsproduktion ind, så holder appen øje med, om dine paneler leverer, hvad de skal.';
  @override
  String waakhondHealthy(int pct) =>
      'Dine paneler leverer omkring ${percent(pct)} af det, appen forventer. Det ser sundt ud.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Dine paneler leverer omkring ${percent(pct)} af det, appen forventer: lidt mindre end normalt. Hold øje med det (skygge, snavs?).';
  @override
  String waakhondCheck(int pct) =>
      'Dine paneler har i et stykke tid kun leveret omkring ${percent(pct)} af det, appen forventer. Tjek dit anlæg: se i appen til din inverter, og ring til din installatør, mens garantien gælder.';
  @override
  String get voerOpbrengstIn => 'Skriv gårsdagens produktion ind';
  @override
  String get opbrengstVraag =>
      'Hvor mange kWh viste appen til din inverter for i går?';
  @override
  String get opbrengstVeld =>
      'Gårsdagens produktion';
  @override
  String get waakhondUitlegTitel =>
      'Hvad gør produktionsvagten?';
  @override
  String get waakhondUitleg =>
      'Hver dag regner appen ud, hvor meget strøm dine paneler burde producere.\n\nSkriv af og til ind, hvad appen til din inverter viser. Så sammenligner produktionsvagten de to tal. Kun dage med nok sol tæller.\n\nNår du har skrevet mindst 5 af den slags dage ind, sætter produktionsvagten gennemsnittet af de seneste dage, du har skrevet ind (højst 20), op mod det forventede. Du ser resultatet her på skærmen I dag. Er det tydeligt for lavt, kan noget være galt: en inverter, der falder ud igen og igen, et defekt panel, snavs eller ny skygge.\n\nDet, du skriver ind, bruger appen også til at justere prognosen. De seneste dage tæller mest.\n\nSkriver du intet ind, gør produktionsvagten ingenting.';
  @override
  String get begrepen =>
      'Forstået';
  @override
  String get opslaan => 'Gem';
  @override
  String get annuleren => 'Annuller';
  @override
  String get opbrengstBedankt => 'Gemt. Produktionsvagten holder øje.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'I dag' : 'I morgen';
    final dayLower = isToday ? 'i dag' : 'i morgen';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ${approxPercent(pct)} mindre på grund af varme på dit altansolcelleanlæg (skøn).'
          : '$day ${approxPercent(pct)} mindre på grund af varme på dit tag (skøn).',
      ExplanationKind.heavyClouds =>
        'Tunge skyer $dayLower: dine paneler leverer kun lidt.',
      ExplanationKind.mixedClouds =>
        '$day sandsynligvis skiftende skydække: solen kommer og går.',
      ExplanationKind.evenGrey =>
        '$day sandsynligvis jævnt gråt (tåge eller et tyndt skylag): dine paneler giver mindre hele dagen.',
      ExplanationKind.clearCool =>
        'Klart og køligt nok – de bedste forhold for dine paneler.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: klar himmel, men på denne tid af året står solen for lavt for dit altansolcelleanlæg.'
          : '$day: klar himmel, men på denne tid af året står solen for lavt for dit tag.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Solrigt i dag' : 'Delvis sol i dag'}: $window';
  @override
  String get tikVoorPlan => ' Tryk for at se hele din plan.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Solrigt i morgen' : 'Delvis sol i morgen'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: indstil timeren på $uren i aften. Så er den færdig i morgen omkring kl. $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: indstil timeren på $uren i aften. Så starter den i morgen omkring kl. $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: indstil sluttiden til kl. $tijd i aften.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: tænd i morgen kl. $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: timeren rækker ikke så langt – indstil den i morgen tidlig.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: timeren rækker ikke så langt – indstil den fra kl. $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Kun lidt sol i dag' : 'Kun lidt sol i morgen';
  @override
  String get widgetOud => 'Åbn SunMoment for en ny plan';
  @override
  String widgetBijgewerkt(String tijd) => 'opdateret $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'opdateret ${weekdagLang(weekday)} kl. $tijd';
  @override
  String get widgetPinTitel => 'Sæt SunMoment på din startskærm';
  @override
  String get widgetPinUitleg => 'Se dagens plan uden at åbne appen.';
  @override
  String get widgetPinKnop => 'Tilføj widget';
  @override
  String get nietNu => 'Ikke nu';

  @override
  String get feedbackTitel => 'Feedback og hjælp';
  @override
  String get feedbackRij => 'Send os en besked';
  @override
  String feedbackNaar(String email) => 'Vores e-mailadresse: $email';
  @override
  String get feedbackUitleg =>
      'Er der noget galt, eller har du en idé? Din besked sendes via din egen mail- eller beskedapp. Skriv gerne på dansk.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Noget er galt',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Idé',
    FeedbackKind.melding => 'Beskeden kommer ikke',
    FeedbackKind.anders => 'Noget andet',
  };
  @override
  String get feedbackBericht => 'Din besked';
  @override
  String get feedbackTechInfo => 'Send teknisk info med';
  @override
  String get feedbackTechUitleg =>
      'Hjælper med at løse problemer. Intet navn eller adresse, men dit sted og dine indstillinger: nedenfor ser du præcis, hvad der sendes med. Din mailapp sender dog din e-mailadresse med.';
  @override
  String get feedbackVersturen => 'Send';
  @override
  String get feedbackKopieer => 'Kopiér';
  @override
  String get feedbackGekopieerd => 'Kopieret. Indsæt det i en mail eller besked.';
  @override
  String get feedbackGeenApp =>
      'Der er ingen app at sende med. Teksten er kopieret; indsæt den i en mail eller besked.';
  @override
  String get feedbackGeenAppVraag =>
      'Ingen app fundet til at sende med. Vil du kopiere teksten og selv indsætte den i en mail eller besked?';
  @override
  String get techInfoKop => 'Teknisk info (du må gerne slette den)';
  @override
  String get beoordeel => 'Bedøm SunMoment';
  @override
  String get checkTitel => 'Tjek af beskeder';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Beskeder er slået til for SunMoment'
      : 'Beskeder er slået fra for SunMoment';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'Kategorien »$naam« er slået til'
      : 'Kategorien »$naam« er slået fra i Android';
  @override
  String get checkBatterijOfStop =>
      "Batterisparing kan blokere beskeden. Eller har du tvunget SunMoment til at stoppe i telefonens indstillinger? Så er de planlagte beskeder væk, indtil du åbner appen igen.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Batteri: ubegrænset'
      : 'Batterisparing kan blokere beskeden';
  @override
  String checkGepland(bool ok) => ok
      ? 'Den næste morgenbesked er planlagt'
      : 'Ingen morgenbesked planlagt. Det er normalt ved kun lidt sol, eller når det ikke er en af dine mest solrige dage.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Appen har ikke opdateret sig selv endnu. Det sker inden for et døgn.'
      : 'Sidst opdateret automatisk: $tijd';
  @override
  String get openAppInstellingen => 'Åbn appindstillinger';

  @override
  String weetjesTitel(Country c) => 'Godt at vide';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Tænd apparaterne ét ad gangen', 'Vaskemaskiner og opvaskemaskiner bruger mest strøm, mens de varmer op. Tænder du dem ét ad gangen, kan mere af det dækkes af din solstrøm.');
  static const _weetje2 = ('Hjemmebatteri: regn efter først', 'Et batteri tager ofte mange år om at tjene sig hjem. Regn efter med dit eget forbrug.');
  static const _weetje3 = ('Kør kun tørretumbleren, når nogen er hjemme', 'Sikkerhedseksperter råder til ikke at køre tørretumbleren, når ingen er hjemme. Sæt en røgalarm op i det rum, hvor den står.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'Nettoafregningen slutter på én gang 1. januar 2027',
        'Den bliver ikke udfaset langsomt. Derefter er strøm, du selv bruger, meget mere værd end strøm, du sender ud på nettet.',
      ),
      (
        'En fastprisaftale beholder som regel ikke nettoafregningen',
        'Fra 2027 betaler du energiafgift og moms af al strøm fra nettet, også med en fastprisaftale. Kun hvis din aftale ordret lover nettoafregning, kan det være anderledes. Læs den.',
      ),
      (
        'Fra 2027: egen brug er værd ca. 0,22⁠–⁠0,30 € pr. kWh',
        'At sende strøm ud på nettet giver netto næsten ingenting på de fleste fastprisaftaler: 0 til 3 cent pr. kWh.',
      ),
      (
        'Sluk ikke for dine paneler',
        'Med en fastprisaftale betaler det sig ikke. Kun med en dynamisk aftale kan det give mening, når priserne er negative.',
      ),
      (
        'Et hjemmebatteri betaler sig som regel ikke (endnu)',
        'Det holder ofte ca. 10 år, men det kan tage 15 år eller mere, før det har tjent sig hjem. Der er intet tilskud.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'Elnettet er mest belastet 16:00–21:00',
        'Regeringen beder folk om at bruge mindre strøm i de timer. Lys, bærbar, tv og madlavning er ikke noget problem.',
      ),
      (
        'Paneler på taget: som regel uden tilladelse',
        'Panelerne skal have samme hældning som taget. Nogle gange kræver det alligevel tilladelse, fx hvis den lokale plan ikke tillader det. Din kommune ved det.',
      ),
      (
        'Meld dine solceller',
        'Det er lovpligtigt og sker via energieleveren.nl. Netselskabet har brug for den oplysning.',
      ),
      (
        'Meld også dit hjemmebatteri',
        'Er dit batteri tilsluttet nettet og har en effekt på 0,8\u00A0kW eller mere? Så registrer det selv via energieleveren.nl.',
      ),
      (
        'Solceller på dit hus: 0\u00A0% moms',
        'Også monteringen er momsfri. Paneler med flere funktioner, fx PVT-paneler, solfangere eller paneler i vinduer, har derimod 21\u00A0% moms.',
      ),
      (
        'Moms på strøm, du sælger: som regel intet at gøre',
        'Den, der sælger strøm til nettet, regnes officielt som momspligtig. Uden momsnummer og med højst 15.000 watt-peak paneler skal du ikke gøre noget.',
      ),
      (
        'Maj er den solrigeste måned',
        'I maj skinner solen i Nederlandene i gennemsnit 223 timer, mere end i nogen anden måned.',
      ),
      (
        'I december ti gange mindre sol end i juni',
        'Over et helt døgn er solindstrålingen i december kun en tiendedel af den i juni. Dine paneler laver altså meget mindre strøm om vinteren.',
      ),
      (
        'Vestkysten får mest sol',
        'Det gør de vestlige Vadehavsøer også. Ved vind fra havet gør det kolde havvand, at der dannes færre bunkeskyer.',
      ),
      (
        'Om sommeren er solen stærkest omkring halv to',
        'Ikke klokken tolv: i Nederlandene står solen højest omkring halv to om sommeren. Så er den stærkest.',
      ),
      (
        'I 2025 havde strømmen negativ pris i 581 timer',
        'Det var på elbørsen, omkring 7\u00A0% af året. Årsagen: mere sol- og vindstrøm end der var brug for, på solrige og blæsende dage forår og sommer.',
      ),
      (
        'Opvaskemaskine: vælg eco-programmet',
        'Det tager længere tid, men bruger over 25\u00A0% mindre strøm end standardprogrammet. Altid at køre den fuld i stedet for trekvart fuld sparer næsten 20\u00A0% mere.',
      ),
    ],
    Country.be => const [
      (
        'Det giver kun lidt at sende strøm ud',
        'Du får kun nogle få cent pr. kWh, du sender ud på nettet. Strøm fra nettet koster nemt 25 cent eller mere. Mest sparer du ved at bruge din egen solstrøm.',
      ),
      (
        'Kapacitetstarif: undgå store spidser',
        'Netselskabet måler hver måned det kvarter, hvor du tager mest strøm fra nettet. Du betaler efter gennemsnittet af disse månedsspidser over 12 måneder, mindst 2,5 kW. Tænd apparaterne ét ad gangen, ikke samtidig.',
      ),
      (
        'Billige nettimer fra kl. 11:00 til 17:00',
        'Siden 2026 har dag/nat-tariffen billige timer hver dag fra kl. 11:00 til 17:00, ud over om natten. Det passer med de solrige timer.',
      ),
      (
        'Ældre anlæg: måler, der løber baglæns, indtil 2030',
        'Anlæg på højst 10\u00A0kW fra før 2024 beholder den indtil udgangen af 2030, også med en digital måler. For dem giver timing kun lidt nu. Nyere eller større anlæg har den ikke.',
      ),
      (
        'Plug-in-solceller: hold dig under 800 W',
        'Under 800 W med en digital måler behøver du ikke at anmelde dem. Med en gammel måler skal du give Fluvius besked inden for 30 dage.',
      ),
      (
        'Se dit forbrug i Mijn Fluvius',
        'Med en digital måler kan du der se pr. kvarter, hvad du tager fra nettet, og hvad du sender ud.',
      ),
      (
        'Bruxelles: nye nettariffer i 2028 og 2030',
        'Fra 1. januar 2028 afhænger en del af nettariffen af den effekt, dit hjem har til rådighed, ikke af hvornår du bruger strøm. Fra 1. januar 2030 er der tre blokke: spids 17:00\u2060–\u206022:00, dag 07:00\u2060–\u206017:00, nat 22:00\u2060–\u206007:00.',
      ),
      (
        'Eksklusiv nattakst stopper 1. januar 2028',
        'Så stopper den eksklusive nattakst for vandvarmer og elvarme med lager helt, og også signalet, der tænder dem. Indtil da tænder nettet sådan en vandvarmer: den har ikke brug for timer.',
      ),
      _weetje2,
      (
        'Kør tørretumbleren, når du er hjemme',
        'Det råder brandvæsenet til. Sørg for at have en røgalarm, der virker.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'Juli er den solrigeste måned, ikke juni',
        'I juni er dagene længst, men i juli skinner solen mest i gennemsnit. Det måler Belgiens meteorologiske institut (KMI) i Uccle.',
      ),
      (
        'Dynamisk elaftale: en pris for hvert kvarter',
        'Med en dynamisk elaftale skifter din elpris hvert kvarter. Morgendagens priser kendes en dag i forvejen. Du skal have en digital måler.',
      ),
      (
        'Varmepumpe-vandvarmer: varmt vand på solstrøm',
        'En varmepumpe-vandvarmer bruger meget mindre strøm end en almindelig elvandvarmer. Lad den varme vandet, når dine paneler laver strøm, omkring middag.',
      ),
      (
        'Det, du sender ud, tæller ikke med i din spids',
        'Til kapacitetstariffen tæller kun den strøm, du tager fra nettet. Sender dine paneler meget strøm ud, bliver din spids ikke højere.',
      ),
      (
        'Nettariffer 2027: omkring 498\u00A0€ om året',
        'I 2027 betaler en gennemsnitlig husstand i Flandern omkring 498\u00A0€ i nettariffer for strøm, inkl. moms. Det er 35\u00A0€ mere end i 2026.',
      ),
      (
        'En digital måler til alle senest juli 2029',
        'Senest den 1.\u00A0juli 2029 skal alle gamle målere i Flandern være skiftet til en digital måler.',
      ),
      (
        'Stroomvoorspeller viser sol og vind nær dig',
        'Denne hjemmeside fra den flamske regering anslår hver time, hvor meget strøm der kommer fra sol og vind, også pr. kommune. Der er også en prognose for i morgen.',
      ),
      (
        'Tarif Impact: tre priser om dagen',
        'Med en digital måler kan du bede dit elselskab om tarif Impact. Nettet koster så mindst fra 01:00 til 07:00 og fra 11:00 til 17:00, og mest fra 17:00 til 22:00.',
      ),
      (
        'Også dyre timer i weekenden',
        'Siden 2026 er weekenden ikke længere helt billig med dag/nat-tariffen. Også lørdag og søndag koster strøm mere fra 07:00 til 11:00 og fra 17:00 til 22:00.',
      ),
      (
        'Digital måler: gratis, til alle inden udgangen af 2029',
        'Det er gratis at få en gammel måler skiftet til en digital måler. Senest den 31.\u00A0december 2029 skal alle målere i Vallonien være digitale.',
      ),
      (
        'Bruxelles: smart måler på bestilling, uden ekstra pris',
        'Alle husstande i Bruxelles kan bede Sibelga om at sætte en smart måler op uden ekstra pris. Du betaler kun for en ny tilslutning eller en ekstra måler.',
      ),
      (
        'Bruxelles: hele weekenden er lavtarif',
        'Med en dag/nat-måler i Bruxelles betaler du den lave pris om natten, hele weekenden og på helligdage. Den høje pris gælder kun på hverdage om dagen.',
      ),
    ],
    Country.de => const [
      (
        'Det betaler sig mest at bruge din egen strøm',
        'Nye små anlæg får ca. 7,7 cent for hver kWh, der sendes ud på nettet (2026). Strøm fra nettet koster i gennemsnit ca. 37 cent. Så hver kWh, du selv bruger, er meget mere værd.',
      ),
      (
        'Solarspitzengesetz: brug strømmen midt på dagen',
        'Siden 25. februar 2025 må nye anlæg uden smartmåler højst sende 60 % af deres spidseffekt ud på nettet. Med en smartmåler er der ingen betaling, når spotpriserne er negative.',
      ),
      (
        'Plug-in-solceller: strøm, du sender ud, giver næsten intet',
        'Plug-in-anlæg må have op til 800 W inverter og 2.000 W paneler. Registrér dem i Marktstammdatenregister. Strøm, der går ud på nettet, bliver næsten aldrig betalt.',
      ),
      _weetje1,
      (
        'Hjemmebatteri: regn efter først',
        'Et batteri betaler sig ikke for alle hjem. Det afhænger af din elpris, din betaling for overskudsstrøm, og hvor meget strøm du bruger om aftenen.',
      ),
      (
        'Kør kun tørretumbleren, når nogen er hjemme',
        'Stiftung Warentest råder til ikke at køre tørretumbleren uden opsyn, for eksempel når du er ude. Sæt en røgalarm op i det rum, hvor den står.',
      ),
      (
        'Ladeboks eller varmepumpe: nettet må skrue ned',
        'Netselskabet må skrue ned for nye ladebokse, varmepumper og hjemmebatterier, men aldrig slukke dem helt. En billigere nettarif efter tidspunkt får du kun med et af de apparater. Den gælder så for al strøm gennem samme måler.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Ingen moms på solceller og hjemmebatteri',
        'Du betaler ingen moms på solceller på eller ved dit hjem. Det gælder også inverteren, monteringen og et hjemmebatteri.',
      ),
      (
        'Lejer eller ejerlejlighed: du må bede om altansolceller',
        'En udlejer skal som udgangspunkt tillade altansolceller; et andet udseende alene er ingen grund til at sige nej, afgjorde den føderale højesteret. I en ejerlejlighed skal ejerne også tillade det, men bestemmer hvordan.',
      ),
      (
        'Ingen indkomstskat af din solstrøm',
        'Det, som solceller op til 30\u00A0kWp på et enfamiliehus tjener, er fri for indkomstskat. Det gælder også betalingen for strøm, du sender ud på nettet.',
      ),
      (
        'Alle elselskaber skal tilbyde en dynamisk pris',
        'Siden 2025 skal alle elselskaber tilbyde en dynamisk pris. Du skal bruge en smart måler til det. Du må selv bede om en; et engangsbeløb på op til 100\u00A0euro regnes for rimeligt.',
      ),
      (
        'Spotprisen skifter hvert kvarter',
        'Siden oktober 2025 har elbørsen en pris for hvert kvarter. Bud for næste dag skal være inde senest 12:00, så om eftermiddagen kendes morgendagens priser.',
      ),
      (
        '573 timer med negativ elpris',
        'I 2025 var spotprisen på strøm negativ i 573 timer, flere end i 2024 (457 timer). Med en dynamisk pris er de timer det billigste tidspunkt at vaske.',
      ),
      (
        'Meget mindre sol om vinteren',
        'I juni og juli falder der i gennemsnit over 160\u00A0kWh sollys på hver kvadratmeter, i december under 20\u00A0kWh. Dine solceller giver altså meget mindre om vinteren.',
      ),
      (
        'Kolde, solrige dage er gode for solceller',
        'Solceller virker mere effektivt, når det er koldt. En klar, kold dag giver derfor ret meget strøm.',
      ),
      (
        'En kort vask sparer ikke strøm',
        'Et kort program sparer tid, ikke energi. Temperaturen betyder meget mere end længden. Vælg Eco-programmet til almindeligt tøj.',
      ),
      (
        'Opvaskemaskine: skyl ikke først',
        'En fyldt opvaskemaskine på Eco-programmet bruger mindre end opvask i hånden. Skyl ikke tallerkenerne først, slet ikke i varmt vand.',
      ),
      (
        '2025: rekordår for solstrøm',
        'I 2025 kom 16\u00A0% af al strøm lavet i Tyskland fra solceller: 70,1\u00A0milliarder kWh. Det er det meste i et helt år, siden opgørelsen begyndte i 2018.',
      ),
      (
        'Del din solstrøm med andre',
        'Siden 1.\u00A0juni 2026 skal dit netselskab gøre det muligt at dele strøm fra dit anlæg med andre i sit netområde (energy sharing). Resten af deres strøm køber de stadig hos et elselskab.',
      ),
    ],
    Country.at => const [
      (
        'Selv at bruge strømmen er som regel mere værd',
        'Mange elselskaber betaler kun ca. 2⁠–⁠6 cent for hver kWh, du sender ud (2026). OeMAG betaler markedsprisen, som fastsættes på ny hver måned. Strøm fra nettet koster meget mere.',
      ),
      (
        'Nye anlæg: netselskabet må begrænse til 70\u00A0%',
        'Ved nye eller udvidede anlæg må netselskabet begrænse det, du sender ud, til 70\u00A0% af panelernes effekt. Et hjem sender så kun ca. 2\u00A0% mindre ud om året. Brug mere selv midt på solrige dage.',
      ),
      _weetje1,
      (
        'Hjemmebatteri: regn efter først',
        'Et batteri tager ofte mange år om at tjene sig hjem. Nogle delstater giver tilskud, for eksempel Burgenland. Regn efter med dit eget forbrug.',
      ),
      _weetje3,
      (
        'Sommer: billigere net fra 10:00 til 16:00',
        'Fra 1. april til 30. september er nettariffen pr. kWh 20\u00A0% lavere hver dag fra 10:00 til 16:00 (2026). Tidsrummet kommer igen i 2027. Du skal have en smart måler, der måler dit forbrug hvert kvarter.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Del solstrøm uden at stifte en forening',
        'Med den nye ellov (ElWG) må du også dele solstrøm via en peer-to-peer-aftale. Du behøver ikke længere stifte en forening. I aftaler selv prisen, og den må gerne være gratis.',
      ),
      (
        'Energifællesskab: færre afgifter på delt strøm',
        'I et fællesskab for vedvarende energi (EEG) betaler du ingen elafgift og intet bidrag til vedvarende energi af delt strøm. I den lokale eller regionale zone er nettariffen også lavere.',
      ),
      (
        'En kort spids, når du tænder, tæller ikke af sig selv',
        'For den nye pris på din højeste spids tæller gennemsnittet af et helt kvarter. Nogle minutter med høj effekt, når du tænder et apparat, gør ikke i sig selv kvarteret dyrt.',
      ),
      (
        'Fra oktober 2027: billigere net i vinternætter',
        'Fra 1. oktober til 31. marts bliver nettariffen lavere hver nat fra 23:00 til 05:00, første gang i oktober 2027. Dit netselskab skal kunne aflæse din smartmåler hvert kvarter.',
      ),
      (
        'Måling hvert kvarter: ofte slår du det selv til',
        'Til den billigere nettarif om sommeren skal du have en smartmåler, der måler hvert kvarter. Det kan du som regel selv slå til i kundeportalen.',
      ),
      (
        'En dynamisk aftale passer ikke til alle',
        'Med en dynamisk aftale skifter prisen hver time eller endda hvert kvarter, og du får først priserne dagen før. Bruger du mest strøm tidligt om morgenen og om aftenen, er en fast pris ifølge ministeriet sandsynligvis bedre.',
      ),
      (
        'Socialtarif: 6 cent pr. kWh for energien',
        'Er du fritaget for ORF-bidraget (ikke som studerende), betaler du kun 6 cent pr. kWh for energien, for højst 2.900 kWh om året. Net, skatter og afgifter kommer oveni.',
      ),
      (
        'Varmepumpe: op til 5.000 euro i tilskud i 2027',
        'Skifter du et olie-, gas- eller kulfyr eller elektriske varmelagringsovne ud med en varmepumpe, får du op til 5.000 euro i 2027, så længe der er penge. Søg før du bestiller noget: arbejde fra før tæller ikke.',
      ),
      (
        'Solen er meget forskellig fra egn til egn',
        'I Neusiedl am See skinner solen i gennemsnit omkring 2.100 timer om året, i Krimml kun omkring 1.360 timer. Hvor meget solstrøm du laver, afhænger altså meget af, hvor du bor.',
      ),
      (
        'Omkring 11 GW solceller',
        'Ved udgangen af 2025 havde Østrig omkring 11 GW solceller. Alene i 2025 kom der omkring 1,8 GW til.',
      ),
      (
        'Flere elbiler end benzin- og dieselbiler tilsammen',
        'I oktober 2026 blev der indregistreret 8.434 nye elbiler i Østrig. For anden måned i træk var det flere end nye benzin- og dieselbiler tilsammen.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Plug-in-solceller: under 800\u00A0W',
        'Under 800 watt behøver du ingen nettilslutningsaftale. Giv dit netselskab besked to uger, før du tænder for anlægget.',
      ),
      (
        'Fra 2027: dit højeste kvarter tæller med',
        'Fra 2027 opkræver dit netselskab også betaling efter dit højeste kvarter i måneden. Hvornår det begynder, er forskelligt fra netområde til netområde. Senest 1. juli 2028 gælder det for alle. Kør store apparater efter hinanden: så holder du spidsen lav.',
      ),
    ],
    Country.ch => const [
      (
        'Egen brug giver ca. 15⁠–⁠20 Rp mere pr. kWh end at sende strømmen ud',
        'I 2026 koster strøm fra nettet ca. 27,7 Rp pr. kWh (median). Solstrøm, du sender ud, giver 6⁠–⁠13 Rp, afhængigt af dit elselskab.',
      ),
      (
        'Det betaler sig mest at bruge din egen strøm',
        'Fra 1. januar 2027 koster strøm fra nettet ca. 26,5 Rp pr. kWh (median). Solstrøm, du sender ud, giver meget mindre, så det sparer mest at bruge den selv.',
      ),
      (
        "Mange netselskaber: højst 70\u00A0% ud på nettet",
        "Mange netselskaber (fx CKW og WWZ) lader nye anlæg og anlæg med en ny inverter sende højst 70\u00A0% af panelernes effekt ud. Siden 1. januar 2026 tillader loven, at de på den måde højst skærer 3\u00A0% af årsproduktionen væk. Brug mere selv midt på solrige dage.",
      ),
      (
        'Fra 2027 kan betalingen følge markedsprisen',
        'Fra 1. januar 2027 må dit elselskab betale prisen i det øjeblik, du sender strømmen ud. Midt på solrige dage er den pris ofte lav. Små anlæg beholder et minimum, der står i loven.',
      ),
      (
        'Tjek din tarif om natten og midt på dagen',
        'Mange elselskaber fjerner den billige nattarif. Nogle gør i stedet strømmen billigere midt på dagen. Se på dit tarifblad, før du kører maskiner om natten.',
      ),
      (
        'Plug-in-solceller: op til 600 W',
        'Små plug-in-solcelleanlæg er tilladt op til 600 watt. Giv dit netselskab besked, før du tænder for dem.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Del solstrøm med naboer: 40\u00A0% mindre i nettarif",
        "Siden 1. januar 2026 må du danne et lokalt elfællesskab (LEG) med naboer i samme netområde. For den delte solstrøm betaler du 40\u00A0% mindre i nettarif, eller 20\u00A0%, hvis strømmen skal gennem en transformer.",
      ),
      (
        "Små anlæg: mindst 6 Rp pr. kWh",
        "Anlæg under 30 kW får efter loven mindst 6 Rp pr. kWh for solstrøm, der sendes ud. Er markedsprisen lavere, betaler dit netselskab forskellen hvert kvartal.",
      ),
      (
        "Stejle paneler giver en bonus",
        "Hælder dine paneler mindst 75 grader, fx på en facade? Så giver Pronovo en bonus oven i engangstilskuddet: 400 CHF pr. kW, hvis de er bygget ind i facaden, 200 CHF pr. kW, hvis de er monteret på den.",
      ),
      (
        "Engangstilskud fra 2 kW",
        "Pronovos engangstilskud gælder kun anlæg på mindst 2 kW på et fast sted. Et lille stikpanel er ikke med.",
      ),
      (
        "2027: energi og net koster næsten det samme",
        "I 2027 betaler en typisk husstand ca. 11,35 Rp pr. kWh for selve energien og 10,94 Rp for nettet (median). Din kommunes pris står på strompreis.elcom.admin.ch.",
      ),
      (
        "Dynamiske nettariffer er nu tilladt",
        "Siden 2026 må dit netselskab bruge en dynamisk nettarif, der belønner forbrug, når nettet er roligt. Er det standardtariffen, skal det også tilbyde en tarif uden dynamisk del.",
      ),
      (
        "Vaskemaskine: ca. 10\u00A0% af din strøm",
        "En vaskemaskine bruger i gennemsnit ca. 10\u00A0% af en husstands strøm. Vælg spareprogrammet på 20\u2060–\u206030 grader: det tager længere tid, men kortprogrammet bruger meget mere strøm og vand.",
      ),
      (
        "Opvaskemaskinen slår opvask i hånden",
        "En moderne opvaskemaskine bruger halvt så meget vand og en fjerdedel mindre strøm end opvask i hånden af den samme mængde. Start den først, når den er fuld, og skyl ikke af først.",
      ),
      (
        "Solstrøm dækker næsten 14\u00A0% af forbruget",
        "I 2025 lavede solceller i Schweiz 7948 GWh strøm. Det er 13,7\u00A0% af al den strøm, landet brugte det år.",
      ),
      (
        "I april var solstrøm kun 2,3 Rp værd",
        "I april 2026 var solstrøm på markedet i gennemsnit kun 2,3 Rp pr. kWh værd (uden moms). Strøm fra nettet koster over ti gange så meget. Egen brug betaler sig altså ekstra om foråret.",
      ),
      (
        "Se hvor meget sol dit tag får",
        "På sonnendach.ch viser forbundsregeringen for hvert tag, hvor meget strøm og varme det kan give. Der er også en version for facader.",
      ),
      (
        "En bil holder stille 23 timer i døgnet",
        "Ifølge EnergieSchweiz holder en personbil i gennemsnit stille 23 timer i døgnet. Der er altså ofte tid til at lade en elbil, mens solen skinner.",
      ),
    ],
    Country.li => const [
      (
        'Spørg, hvad du får for strøm, du sender ud',
        'Sammenlign det, du får for strøm, du sender ud, med din elpris. Koster strøm fra nettet mere, sparer du mest ved at bruge den selv.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'Fra 2027: dit højeste kvarter tæller',
        'Fra 1. januar 2027 betaler du hos Liechtensteinische Kraftwerke (LKW) også for det kvarter i måneden, hvor du bruger mest strøm på én gang: 2,10 CHF pr. kW. Fra 17:00 til 22:00 koster hver kWh 2,10 Rp ekstra. Tænd apparaterne efter hinanden.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Salg: børsprisen for hvert kvarter',
        'Med LKW\'s markedsprisafregning får strøm, du sælger til nettet, børsprisen for hvert kvarter, men aldrig under nul. På solrige eftermiddage er prisen ofte lav: så betaler det sig bedst at bruge strømmen selv.',
      ),
      (
        '303 timer med en pris under nul',
        'I 2025 var prisen på elbørsen under nul i 303 timer. Med de mange solceller sker det oftere og oftere. Lavest var den 11. maj mellem 13:00 og 14:00.',
      ),
      (
        'Nettet koster mindre om sommeren',
        'I 2027 koster nettet hos LKW 6,70 Rp pr. kWh fra 1. april til 30. september. Fra oktober til marts er det 8,80 Rp pr. kWh (uden moms).',
      ),
      (
        'LKWfree: fra 2027 en pris pr. kvarter',
        'Fra 2027 følger den dynamiske tarif LKWfree børsprisen for hvert kvarter plus 1,40 Rp pr. kWh. Morgendagens priser ser du en dag før.',
      ),
      (
        'Anden tarif? Kun pr. 1. januar eller 1. juli',
        'Hos LKW kan du kun skifte tarif pr. 1. januar eller 1. juli. Giv besked to måneder før: til 1. juli altså senest i slutningen af april.',
      ),
      (
        'Solceller: 650 CHF pr. kWp fra staten',
        'På et eksisterende tag giver staten 650 CHF pr. kWp, altså 6.500 CHF for 10 kWp. Kommunen lægger som regel op til samme beløb oveni. Spørg din kommune.',
      ),
      (
        'Tilskud? Først tilsagnet, så start',
        'Start først på solceller eller en varmepumpe, når tilskuddet er givet. Starter du før, mister du retten til tilskuddet.',
      ),
      (
        'Varmepumpe-vandvarmer: 750 CHF i tilskud',
        'Til en varmepumpe-vandvarmer giver staten 750 CHF. Der gives tilskud til én vandvarmer pr. bolig.',
      ),
      (
        'Hver tredje bygning laver solstrøm',
        'Ved udgangen af 2025 havde Liechtenstein 3.852 solcelleanlæg med i alt 87,1 MWp. Så cirka en tredjedel af alle bygninger laver selv solstrøm.',
      ),
      (
        'Vask ved 20 grader',
        'Tøj, der ikke er meget beskidt, bliver godt rent ved 20 grader, siger LKW. Det sparer op til 70\u00A0% energi i forhold til en vask ved 60 grader.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Plug-in-solceller: op til 600\u00A0W',
        'Små plug-in-solcelleanlæg er tilladt op til 600 watt. Tilmeld dit anlæg hos LKW. LKW tilpasser din måler gratis.',
      ),
    ],
    Country.lu => const [
      (
        'Sende ud eller bruge selv?',
        'Tjek, hvad du får for strøm, du sender ud, og sammenlign det med din elpris. Koster strøm fra nettet mere, betaler det sig mest at bruge den selv.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Fast betaling for anlæg fra 2027',
        'Begynder dit anlæg på op til 10 kWp at levere strøm til nettet i 2027, er den faste betaling 0,1293 euro pr. kWh. Fra 10 til 30 kWp er den 0,1215 euro.',
      ),
      (
        'Klimabonus eller fast betaling',
        'Får du Klimabonus til nye solceller, giver du afkald på en fast betaling for strøm, du sender ud på nettet. Dit overskud må du stadig sælge til markedsprisen.',
      ),
      (
        'Klimabonus trukket direkte fra regningen',
        'Fra 1. januar 2027 kan Klimabonus til nye solceller, med eller uden batteri, trækkes direkte fra regningen. Firmaet skal give dig hele beløbet som rabat.',
      ),
      (
        'Hjemmebatteri: op til 2.250 euro i Klimabonus',
        'Til et hjemmebatteri ved dine solceller får du Klimabonus. Batteriet skal være på mindst 2 kWh; fra 9 kWh får du det højeste beløb på 2.250 euro.',
      ),
      (
        'Varmepumpe: højere Klimabonus til udgangen af juni 2027',
        'Bestiller du senest 30. juni 2027 en varmepumpe til en eksisterende bolig, er Klimabonus højere. Regningen skal så være udstedt senest 31. december 2028.',
      ),
      (
        'Din smartmåler måler hvert kvarter',
        'Smarty-måleren fra Creos gemmer dit elforbrug hvert kvarter. Måleren har et stik til en separat skærm eller et smart home-system.',
      ),
      (
        'Juli: seks gange så meget sol som december',
        'Ifølge MeteoLux skinner solen i gennemsnit omkring seks gange så længe i juli som i december. Dine solceller giver altså meget mindre strøm om vinteren.',
      ),
      (
        'Solen er den største strømkilde',
        'I 2025 kom 34\u00A0% af strømmen produceret i Luxembourg fra solen. For første gang overhalede sol dermed vind.',
      ),
      (
        'Ældre anlæg? Gratis skift til eget forbrug',
        'Sender dit ældre anlæg al strømmen ud på nettet? Du kan skifte til selv at bruge den uden ekstra omkostninger. Kontakt dit netselskab om det.',
      ),
      (
        'Tørretumbler: vælg strygetørt',
        'Programmet strygetørt bruger mindre energi end skabstørt. Endnu bedre: hæng vasketøjet ud og centrifuger det godt først.',
      ),
      (
        'Elrabat også i 2027',
        'Regeringen har aftalt fortsat at betale 4 cent pr. kWh (inkl. moms) af din elpris i 2027. Det gælder husstande, der bruger under 25.000 kWh om året.',
      ),
      (
        'Netomkostninger: hold øje med din effekt',
        'Siden 1. januar 2025 har hver husstand en referenceeffekt. Bruger du mere strøm på én gang, koster den ekstra del mere pr. kWh. For de fleste husstande betyder det lige nu ikke meget. Det hjælper at køre apparater efter hinanden.',
      ),
    ],
    Country.gb => const [
      (
        'Din egen solstrøm er mere værd end eksport',
        'Hver enhed (kWh), du selv bruger, sparer ca. 33p med prisloftet for januar⁠–⁠marts 2027. De fleste eksporttariffer betaler mellem 3p og 15p pr. enhed.',
      ),
      (
        'Tjek, hvad din eksporttarif betaler',
        'Store elselskaber skal betale dig mere end 0p for hver enhed, du sender ud. Nogle betaler kun ca. 3p; tariffer for deres egne kunder betaler ofte 12p til 15p. Den, der køber din strøm, behøver ikke at være dit elselskab.',
      ),
      (
        'Gammel Feed-in Tariff? Hver enhed, du bruger, tæller',
        'Med en gammel Feed-in Tariff og ingen eksportmåler regnes din eksport som regel som halvdelen af det, dine paneler producerer. At bruge mere derhjemme sænker ikke den betaling.',
      ),
      (
        'Plug-in-solceller er tilladt siden 27. august 2026',
        'I England, Skotland og Wales må du bruge ét godkendt plug-in-sæt på op til 800 W pr. bolig. Køb et komplet sæt. Det er endnu ikke tilladt i Nordirland.',
      ),
      (
        'Ingen moms på strøm indtil 31. marts 2027',
        'Der er ingen moms på strøm i hjemmet fra 1. oktober 2026 til 31. marts 2027. Solpaneler og batterier, som en installatør sætter op, har også 0 % moms indtil da.',
      ),
      (
        'Nordirland: det betaler sig mest at bruge strømmen selv',
        'Power NI tager ca. 34p pr. enhed inkl. moms siden juli 2026. For eksport betaler selskabet 11,88p pr. enhed fra 1. oktober 2026 til 30. september 2027, udbetalt én gang om året.',
      ),
      (
        'Elbil: ladeboksen kan starte senere',
        'Nye ladebokse derhjemme undgår som standard de travle timer på hverdage. Det kan du ændre. De må også starte op til en halv time senere end indstillet. Opladningen kan altså begynde efter det viste tidspunkt.',
      ),
      (
        'Kør kun tørretumbleren, når nogen er hjemme',
        'Brandvæsenet i Cornwall råder til aldrig at lade vaskemaskine eller tørretumbler køre om natten eller uden opsyn. Brandvæsenet i London råder til at rense tørretumblerens filter efter hver tur.',
      ),
      (
        'Varmepumpetørretumbler? Tjek tilbagekaldelsen',
        'Londons brandvæsen beder folk om at stoppe med at bruge visse varmepumpetørretumblere fra Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona og Montpellier. Tjek din, og få den ombygget.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: billige timer er som regel om natten',
        'Med Economy 7 får du syv billigere timer hver nat, som regel fra 00:00 til 07:00. De præcise timer afhænger af dit elselskab og din måler. Tjek din regning.',
      ),
      (
        'Strøm er dyrest tidligt på aftenen',
        'På engrosmarkedet er strøm som regel dyrest i aftenspidsen og billigst om natten. Ofgem nævner 16:00 til 19:00 som aftenspidsen.',
      ),
      (
        'Få penge for at bruge mindre strøm i travle timer',
        'Med Demand Flexibility Service fra NESO, som driver elsystemet, kan dit elselskab belønne dig for at bruge mindre strøm i travle timer. Du skal have en smart måler. Det koster intet at springe over.',
      ),
      (
        'Hvor ren er din strøm? Se dage frem',
        'NESO forudsiger for hver region i Storbritannien, hvor ren strømmen er, mere end fire dage frem, på carbonintensity.org.uk. Kør dine maskiner, når strømmen er renest.',
      ),
      (
        'Udskudt start: højst en dag frem',
        'Ifølge loven kan udskudt start på en ny vaskemaskine, vaske-tørremaskine eller opvaskemaskine ikke sættes mere end en dag frem. Sæt den altså tidligst op dagen før de solrige timer.',
      ),
      (
        'Stiksolceller i England: ikke på træ',
        'Uden byggetilladelse må et stiksolcelleanlæg i England ikke sidde på en trævæg, træaltan, et træhegn eller en trælåge eller på træbeklædning. Vælg et sted, der ikke er af træ.',
      ),
      (
        'Ingen indkomstskat af den solstrøm, du sælger',
        'Du betaler ikke indkomstskat af strøm, du sælger fra solceller ved dit hjem. Betingelsen: Du har ikke tænkt dig at lave meget mere strøm, end dit hjem bruger.',
      ),
      (
        'Shetland: maj er mere solrig end juni',
        'I Lerwick på Shetland skinner solen i gennemsnit omkring 192 timer i maj, mere end i juni (148 timer). I december er det kun omkring 21 timer.',
      ),
      (
        'Nordirland: Economy 7 følger uret',
        'Hos Power NI ligger de syv billige timer fra 01:00 til 08:00 i vintertid og fra 02:00 til 09:00 i sommertid. De flytter sig, når uret stilles om.',
      ),
      (
        'Nordirland: maj er den mest solrige måned',
        'I Nordirland skinner solen mest i maj og mindst i december. Juli og august har ofte mindre sol, end man tror, med flere skyer og vestenvind.',
      ),
    ],
    Country.fr => const [
      (
        'Din egen solstrøm er værd ca. 0,19 € pr. kWh',
        'Strøm fra nettet koster ca. 0,20 € pr. kWh (tarif Bleu Base siden 1. august 2026). Nye anlæg (fra 5. juni 2026) får kun 0,011 € for hver kWh, der sendes ud på nettet.',
      ),
      (
        'Ingen solbonus længere til nye anlæg',
        'Siden 5. juni 2026 får nye anlæg ikke længere »prime à l\'autoconsommation«, og betalingen for overskudsstrøm faldt til 0,011 € pr. kWh. Ældre aftaler beholder deres sats i 20 år.',
      ),
      (
        'De billige timer flytter til eftermiddagen',
        'Enedis flytter en del af »heures creuses« til eftermiddagen, alt efter årstiden. Tjek din regning: dine timer kan have ændret sig.',
      ),
      (
        'Plug-in-solcellesæt: giv Enedis besked først',
        'Et plug-and-play-solcellesæt skal anmeldes til Enedis med den gratis CACSI-aftale. Strøm, som sættet sender ud på nettet, bliver ikke betalt. Kør derfor dine maskiner, mens sættet producerer.',
      ),
      (
        'Tempo: brug solstrømmen på de røde dage',
        'Med Tempo-ordningen koster strøm i spidstimerne på de 22 røde dage mere end 0,70 € pr. kWh. Kør dine maskiner på solstrøm på en rød dag, eller vent på en blå dag.',
      ),
      (
        'Kør kun tørretumbleren, når du er hjemme',
        'En brandmand råder til ikke at køre tørretumbleren, når du er ude eller sover. Rens fnugfilteret efter hver brug. Alle hjem skal have en røgalarm.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Solceller på taget? Først til kommunen',
        'Til solceller på et tag indsender du først en »déclaration préalable« til mairie. Når sagen er komplet, har kommunen 1 måned til at svare. Intet svar i tide betyder som regel ja.',
      ),
      (
        '5,5\u00A0% moms på små solcelleanlæg',
        'Paneler på op til 9 kW på en bolig har 5,5\u00A0% moms i stedet for 20\u00A0%. Installatøren skal være certificeret, og strømmen skal bruges på stedet. Et hjemmebatteri er ikke med.',
      ),
      (
        'Op til 3 kWp: ingen skat af solgt strøm',
        'Penge for strøm fra et anlæg på op til 3 kWp er fri for indkomstskat og sociale bidrag. Det gælder for salg af det hele eller kun overskuddet, hvis anlægget ikke bruges til arbejde.',
      ),
      (
        'Tempo: morgendagens farve kl. 10:30',
        'RTE offentliggør hver dag kl. 10:30 Tempo-farven for næste dag. Så ved du i tide, om vaskemaskinen hellere skal køre i dag eller i morgen.',
      ),
      (
        '24. og 31. december er aldrig røde',
        'Siden 1. november 2026 kan 24. og 31. december ikke længere være røde Tempo-dage. De kan stadig være blå eller hvide.',
      ),
      (
        'Altid mindst 5 billige timer om natten',
        'Selv med billige timer om eftermiddagen beholder du mindst 5 billige timer i træk om natten, mellem 23:00 og 07:00.',
      ),
      (
        'Vandvarmer med tænd-sluk-ur? Stil det selv',
        'En vandvarmer, der er koblet til måleren, følger selv de nye billige timer. Bruger du et manuelt ur, så husk at stille det om, når dine timer ændres.',
      ),
      (
        'Den regulerede pris ændres i februar og august',
        'Tarif Bleu ændres to gange om året, i februar og i august. Tjek så, om det stadig sparer lige så meget at flytte forbruget.',
      ),
      (
        'Ved middagstid koster strøm nogle gange under nul',
        'I 2025 var engrosprisen negativ i 513 timer, mest omkring middag fra april til august. Med en fast pris ser du det ikke på din regning.',
      ),
      (
        'Syden får næsten dobbelt så meget sol',
        'Brest og Rouen får ca. 1.500 solskinstimer om året, Marseille ca. 2.800. Jo længere mod syd du bor, jo mere strøm laver dine paneler.',
      ),
      (
        'EcoWatt: vejrudsigten for strøm',
        'EcoWatt fra RTE og ADEME viser, hvor presset elnettet er. Grøn: ingen alarm. Orange: nettet er presset. Rød: meget presset, og uden mindre forbrug kommer der afbrydelser.',
      ),
      (
        'Hjemmebatteri: sjældent rentabelt i Frankrig',
        'Ifølge photovoltaique.info betaler et batteri til din egen solstrøm sig sjældent hjem i Frankrig, fordi det koster meget. Lad hellere dine maskiner køre, når solen skinner.',
      ),
    ],
    Country.dk => const [
      (
        'Det er stadig bedre at bruge din solstrøm end at sælge den',
        'Overskudsstrøm afregnes til spotprisen, om foråret midt på dagen ofte kun ca. 20 øre pr. kWh. At købe strøm koster meget mere, fordi nettarif og moms kommer oveni.',
      ),
      (
        'Undgå kl. 17⁠–⁠21 om vinteren',
        'Fra 1. oktober til 31. marts tager de fleste netselskaber deres højeste tarif fra kl. 17:00 til 21:00. I vinteren 2026\u2060–\u206027 er det hos Radius ca. 100 øre pr. kWh mod ca. 11 øre om natten.',
      ),
      (
        'Elafgiften er næsten nul i 2026 og 2027',
        'Elafgiften er ca. 1 øre pr. kWh fra 1. januar 2026 til 31. december 2027. Før var den ca. 90 øre. Strømmen er billigere, så det sparer lidt mindre at flytte forbruget til solen.',
      ),
      (
        'Plug-in-solceller: ikke i en almindelig stikkontakt',
        'I Danmark må solceller ikke tilsluttes med et almindeligt stik i en stikkontakt. Altanpaneler er kun tilladt, når en autoriseret elinstallatør tilslutter dem som et normalt anlæg.',
      ),
      (
        'Tørretumbler: røgalarm og rent filter',
        'Ifølge Bolius kan en røgalarm, der virker, redde liv ved brand: test den jævnligt. Rens tørretumblerens fnugfilter efter hver tur.',
      ),
      (
        'Nettariffen skifter i løbet af døgnet',
        'Forbrugerrådet Tænk: med fast eller variabel elpris skifter nettariffen stadig i løbet af døgnet. Om vinteren er den som regel højest fra kl. 17:00 til 21:00. Flyt det, du kan, til de billigste timer.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Sluk ikke fryseren i dyre timer',
        'Energistyrelsen siger: sluk ikke fryseren for at spare et par kroner. Maden holder sig dårligere, og bagefter bruger fryseren mere strøm for at blive kold igen.',
      ),
      (
        'Et langt eco-program bruger mindre energi',
        'Et kort opvaskeprogram bruger ofte mere energi end et langt eco-program, siger Sparenergi. Vælg eco, og lad det køre i ro, mens solen skinner.',
      ),
      (
        'Udskudt start koster næsten intet',
        'En vaskemaskine, der venter på starttidspunktet, bruger kun få watt, siger Sparenergi. Selv med fast kWh-pris kan senere start betale sig: transport af strøm er billigere om natten.',
      ),
      (
        'Mest sol ved Kattegat og på Bornholm',
        'I Danmark skinner solen i gennemsnit ca. 1.669 timer om året (1991–2020). Kattegatregionen og Bornholm får mest sol, midten af Jylland mindst.',
      ),
      (
        'Fem gange så meget sol i juni som i december',
        'Normalt skinner solen ca. 227 timer i juni og kun ca. 43 timer i december (DMI, 1991–2020). Solceller laver derfor meget mindre strøm om vinteren.',
      ),
      (
        'Solceller virker også uden synlig sol',
        'Danmark er ikke landet med flest soltimer. Alligevel virker solenergi godt her, siger Energistyrelsen: solen behøver ikke at være synlig, for at solcellerne laver strøm.',
      ),
      (
        'Verdens første havvindmøllepark',
        'Verdens første havvindmøllepark er dansk: Vindeby ud for Lolland fra 1991. I dag kommer over 40\u00A0% af den danske elproduktion fra vindmøller.',
      ),
      (
        'Ca. 175.000 solcelleanlæg',
        'Pr. 30. september 2026 var der 175.455 nettilsluttede solcelleanlæg i Danmark, i alt ca. 5.468\u00A0MW.',
      ),
      (
        'Hver fjerde bil kører på el',
        'Ved udgangen af oktober 2026 var der 741.200 elbiler i Danmark: 24,9\u00A0% af alle personbiler. Næsten 9 ud af 10 ejes af husholdninger.',
      ),
      (
        'Elbil i stikkontakten: højst 6\u00A0A',
        'En almindelig dansk stikkontakt kan kun tåle 6\u00A0A i længere tid, siger Sikkerhedsstyrelsen. Bedre: en ladegruppe med egen HPFI-afbryder, lavet af en autoriseret elinstallatør (Bolius).',
      ),
      (
        'Fradrag for montering af solceller eller varmepumpe',
        'Arbejdsløn for solceller (også med batteri) eller en varmepumpe giver håndværkerfradrag: op til 9.200\u00A0kr. pr. person i 2027 (9.000\u00A0kr. i 2026). Materialer tæller ikke, og betal ikke kontant.',
      ),
      (
        'Salg af solstrøm: skattefrit op til 7.000\u00A0kr.',
        'Strøm, du selv bruger, er skattefri. Sælger du for mere end 7.000\u00A0kr. om året, er som regel 60\u00A0% af det overskydende beløb skattepligtigt (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Det betaler sig ofte bedst at bruge din egen solstrøm',
        'Se, hvad du får for strøm, du sælger, og hvad du betaler for strøm fra nettet. Koster det mere at købe? Så brug din egen strøm, når solen skinner.',
      ),
      (
        'Reglerne er forskellige fra land til land',
        'Nettoafregning, betaling for overskudsstrøm, plug-in-solceller og nettariffer er forskellige fra land til land og nogle gange fra region til region. Spørg dit netselskab eller elselskab, hvad der gælder for dig.',
      ),
      (
        'Plug-in-solceller: tjek reglerne først',
        'I nogle lande må du sætte små paneler i en stikkontakt. I andre må kun en elektriker tilslutte dem.',
      ),
      (
        'Tørretumbler: kun når du er hjemme',
        'Kør kun tørretumbleren, når du er hjemme og vågen. Rens fnugfilteret efter hver brug. Sørg for en røgalarm, der virker.',
      ),
      (
        'Vejrudsigten kan være mindre præcis her',
        'Her kommer vejrudsigten fra en vejrmodel, ikke fra målinger i nærheden. En sky kan komme før eller senere, end modellen viser. Kig også selv på himlen.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Den sydlige halvkugle: sommer omkring december',
        'Bor du syd for ækvator? Så er det sommer omkring december og vinter omkring juni. De mest solrige måneder ligger der omkring nytår.',
      ),
      (
        'I januar er Jorden tættest på solen',
        'Alligevel er det vinter i nord. Årstiderne skyldes Jordens hældning, ikke afstanden til solen.',
      ),
      (
        'Solmiddag flytter sig gennem året',
        'Det øjeblik, hvor solen står højest, hedder solmiddag. Det flytter sig gennem året, så det falder ikke på samme klokkeslæt hver dag.',
      ),
      (
        'Solceller kan lide kulde',
        'Solceller virker som regel bedst ved lave temperaturer. En solrig, kølig dag er altså god for dine paneler.',
      ),
      (
        'Vask: det meste af energien varmer vand',
        'Omkring 90\u00A0% af energien i en vaskemaskine går til at varme vand. En koldere vask bruger meget mindre strøm.',
      ),
      (
        'Opvaskemaskine: fyld den, skyl ikke først',
        'En opvaskemaskine bruger omtrent lige meget strøm og vand, halvt eller helt fyldt. Forskylning koster ekstra vand og energi: skrab bare resterne af.',
      ),
      (
        'Varmepumpetørretumbler: meget mindre strøm',
        'En varmepumpetørretumbler bruger omkring 70\u00A0% mindre energi end en almindelig tørretumbler.',
      ),
      (
        'Den første brugbare solcelle er fra 1954',
        'Forskere hos Bell Telephone i USA lavede i 1954 den første solcelle, der virkelig kunne bruges. Dine paneler bygger videre på den.',
      ),
      (
        'I 2025 overhalede sol vind',
        'I 2025 lavede solceller for første gang mere strøm end vindmøller på verdensplan: 2.778 TWh, 30\u00A0% mere end i 2024.',
      ),
      (
        'Næsten overalt 3 til 5 kWh om dagen',
        '93\u00A0% af alle mennesker bor i et land, hvor 1 kWp solceller giver 3 til 5 kWh om dagen i snit. I solrige lande svinger udbyttet ofte kun lidt over året.',
      ),
      (
        'Spanien: hele weekenden er lavlast',
        'Med den spanske tarif 2.0TD er lørdag, søndag og nationale helligdage med fast dato lavlast hele dagen. På hverdage er strøm dyrest fra 10:00 til 14:00 og fra 18:00 til 22:00 (Ceuta og Melilla: en time senere).',
      ),
      (
        'Ontario: meget billig strøm om natten',
        'Med tariffen Ultra-Low Overnight i Ontario (Canada) koster strøm 3,7 cent pr. kWh hver nat fra 23:00 til 07:00. På hverdage fra 16:00 til 21:00 koster den 37,7 cent. Priser i canadiske cent, fastsat af OEB fra 1. november 2026.',
      ),
      (
        'USA: ikke længere skattefradrag for solceller',
        'I USA gælder det føderale skattefradrag på 30\u00A0% ikke for solceller eller hjemmebatterier, der er taget i brug efter 31. december 2025.',
      ),
      (
        'Total solformørkelse den 2. august 2027',
        'Den 2. august 2027 er solen helt dækket i op til 6 minutter og 23 sekunder, bl.a. i Marokko, Spanien, Egypten og Saudi-Arabien. Dine paneler laver så en stund meget mindre strøm.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'Kommer beskeden ikke?';
  @override
  String get hulpIntro =>
      'Android begrænser apps, som du ikke har åbnet i et stykke tid. '
      'Sådan bliver dine beskeder ved med at komme:';
  @override
  String get hulpAlleTelefoons => 'Alle telefoner';
  @override
  List<String> get hulpAlleStappen => const [
    'Åbn SunMoment en gang imellem – så forbliver appen »aktiv« for Android.',
    'Indstillinger → Apps → SunMoment → Batteri → vælg »Ubegrænset«, eller slå »Sæt appaktivitet på pause, hvis appen ikke bruges« fra.',
    'Tjek, at beskeder er slået til: Indstillinger → Apps → SunMoment → Notifikationer.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Indstillinger → Batteri → Grænser for baggrundsbrug → fjern SunMoment fra »Apps i dvale« og »Apps i dyb dvale«.',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Indstillinger → Apps → SunMoment → Batterisparer → »Ingen begrænsninger«.',
    'Slå »Autostart« til for SunMoment.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Indstillinger → Batteri → Avanceret → slå optimering fra for SunMoment.',
    'Slå »Autostart« til for SunMoment.',
  ];
  @override
  String get hulpSlot =>
      'Kommer beskeden stadig ikke? Så åbn selv appen: du ser altid den nyeste plan.';
  @override
  String get grpPlaats => 'Sted';
  @override
  String get grpDak => "Paneler og batteri";
  @override
  String get grpApparaten => 'Apparater';
  @override
  String get grpHulp => 'Hjælp og info';
  @override
  String get gekochtKort => 'Købt';
  @override
  String get gratisHierKort => 'Gratis på denne telefon';
  @override
  String get gratisHier =>
      'Google Play kan ikke sælge denne app på din telefon. Derfor er alt gratis her.';
  @override
  String get geenApparatenKort => 'Ingen apparater endnu';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) => ochtend == null && avond == null
      ? 'Slået fra'
      : [if (ochtend != null) 'morgen $ochtend', if (avond != null) 'aften $avond'].join(' · ');
  @override
  String get nuLabel => 'nu';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'sol',
        DayVerdict.wisselend => 'delvis sol',
        DayVerdict.weinigZon => 'lidt sol',
      };
  @override
  String get programmaDuurVraag =>
      'Hvor lang tid tager det program, du plejer at vælge? (står i displayet)';
  @override
  String get programmaDuurEco =>
      'Et eco-program tager ofte 3 til 4\u00A0timer.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'Ingen solrig tid tilbage ${isToday ? 'i dag' : 'i morgen'} til: $names.';
  @override
  String get timerStapVraag => "Hvilke trin går din timer i?";
  @override
  String timerStapHint(String uur) =>
      "Først halve timer og senere hele? Vælg så »$uur«.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Over $grens går timeren på denne maskine i hele timer. Vælg »$uur« ved trinene.";
  @override
  String timerMerkStapVan(String uren) =>
      "Timeren på denne maskine går i trin på $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Hvor langt frem den går, afhænger af modellen.";
  @override
  String get timerLetOpKop =>
      "Gør maskinen noget andet?";
  @override
  String get timerLetOpStart =>
      "Tæller den ikke ned? Se efter, om døren er lukket helt, og om du har trykket på start.";
  @override
  String get timerLetOpMeteen =>
      "Starter den med det samme? Så er den valgte tid kortere end programmet. Vælg en længere tid.";
  @override
  String get timerLetOpUit =>
      "Har du slukket den, eller gik strømmen? Så er timeren ofte væk. Indstil den igen.";
  @override
  String get timerLetOpSlot =>
      "Sker der ikke noget, når du trykker? Måske er børnesikringen slået til. Ofte slår du den fra ved at holde knappen med låsen nede i nogle sekunder.";
  @override
  String get timerLetOpWasmiddel =>
      "Skal vasketøjet vente længe? Så brug hellere pulver end flydende vaskemiddel.";
  @override
  String get accuVeilig =>
      "Oplad kun batteriet til en cykel, et løbehjul eller en scooter, når du er hjemme og vågen. Tag stikket ud, når det er fuldt.";
  @override
  String get voorbeeldAirco =>
      "Mobil aircondition";
  @override
  String get voorbeeldBroodbakmachine =>
      "Bagemaskine";
  @override
  String get voorbeeldStep =>
      "Elløbehjul";
  @override
  String get voorbeeldScooter =>
      "Elscooter";
  @override
  String get voorbeeldSlowcooker =>
      "Slowcooker";
  @override
  String get voorbeeldWasDroog =>
      "Vaske-tørremaskine";
  @override
  String get timerMerkStopUit =>
      "Vil du annullere? Sluk maskinen.";
  @override
  String get timerMerkStopNul =>
      "Vil du annullere? Tryk på timerknappen, til der ikke vises nogen tid.";
  @override
  String get timerMerkStopPauze =>
      "Vil du annullere? Tryk først på start/pause, og sæt så tiden til nul.";
  @override
  String get timerMerkStopStart =>
      "Vil du annullere? Hold startknappen inde i nogle sekunder.";
  @override
  String get timerMerkStopTimer =>
      "Vil du annullere? Hold timerknappen inde i nogle sekunder.";
  @override
  String get timerMerkStopProgramma =>
      "Vil du annullere? Vælg et andet program.";
  @override
  String get timerMerkStopMeteen =>
      "Trykker du derefter en gang til på timerknappen, starter programmet med det samme.";
  @override
  String get timerMerkStroomWeg =>
      "Gik strømmen, eller var stikket ude? Så er timeren væk. Indstil den igen.";
  @override
  String get timerMerkStroomKlok =>
      "Gik strømmen? Så stil uret og timeren igen.";
  @override
  String get timerMerkStroomBlijft =>
      "Uret går videre, selv om strømmen går.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Sæt ikke et tænd/sluk-ur eller en anden kontakt mellem stikkontakten og maskinen. Det forbyder vejledningen.";
  @override
  String get timerMerkTeKort =>
      "Er tiden kortere end programmet? Så starter den med det samme.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: passer ikke ind i soltimerne med timertrin på $stap. Du kan selv tænde kl. $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Du vælger kun et starttidspunkt på uret. Tag det fra appen.";
  @override
  String get timerMerkVensterUren =>
      "Du vælger et starttidspunkt på uret og derefter et antal timer. Tæl timerne fra start til slut i appen.";
  @override
  String get timerMerkStopKnop =>
      "Vil du annullere? Tryk på timerknappen en gang til.";
  @override
  String get timerMerkSlotOpen =>
      "Er ladeboksen låst? Så starter opladningen ikke. Lås den op først.";
  @override
  String get timerMerkLaadklep =>
      "Sæt kablet i, og lås bilen. Tryk så inden for et minut på knappen i ladeklappen. Først da venter bilen.";
  @override
  String get timerMerkVenster =>
      "Du vælger et starttidspunkt og et sluttidspunkt på uret. Tag dem fra appen.";
  @override
  String get timerLetOpSchakelklok =>
      "Slut ikke en vaskemaskine, tørretumbler eller opvaskemaskine til et tænd/sluk-ur eller et smart stik. Mange producenter forbyder det. Brug timeren på selve maskinen.";
  @override
  String timerMerkFout(String modellen) =>
      "Har du $modellen, lavet fra august til november 2024? Så kan en fejl få den til at starte med det samme. Producenten reparerer det gratis.";
  @override
  String get timerMerkStap10 =>
      "Denne maskine indstilles i trin på ti minutter.";
  @override
  String get timerMerkEenSchema =>
      "Har din ladeboks også en tidsplan? Slå kun den ene til, ellers lader bilen måske ikke.";
  @override
  String get apparaatRijstkoker =>
      "Riskoger";
  @override
  String get apparaatAirco =>
      "Aircondition";
  @override
  String get timerMerkAlle =>
      "Alle";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0t.';
    return h == 0 ? '½\u00A0t.' : '$h½\u00A0t.';
  }
  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Prøveperiode: $days dag tilbage', other: 'Prøveperiode: $days dage tilbage')
      : 'Din prøveperiode er snart slut';
  @override
  String get ongedaanMaken => 'Fortryd';
  @override
  String get apparatenKiezen => 'Vælg apparater';
  @override
  String get kiesMinstensEen => 'Vælg mindst ét apparat.';
  @override
  String get apparaatWeg => 'Apparat fjernet.';
  @override
  String get naamNodig => 'Skriv først et navn';
  @override
  String get prijzenWissen => 'Slet priser';
  @override
  String get ogBatterijPerDag => 'Batteri dag for dag';
  @override
  String get nachtMagWel => 'Om natten er fint';
  @override
  String get faqNietGevonden => 'Intet spørgsmål fundet.';
  @override
  String get faqZoeken => 'Søg i spørgsmålene';
  @override
  String get accuInvullen => 'Udfyld hjemmebatteri';
  @override
  String get feedbackEerstBericht => 'Skriv først din besked';
  @override
  String get widgetHandmatig =>
      'Virker det ikke? Hold fingeren på startskærmen, og vælg Widgets → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Ikke før kl. $tijd: aftenbeskeden handler om i morgen.';
  @override
  String get huisNietBijgewerkt =>
      'Ikke opdateret endnu. Prøv igen senere.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Ingen internetforbindelse. Husstanden opdateres, så snart der er forbindelse igen.';
  @override
  String get aiSyncHalf =>
      'Det, de andre i husstanden har gjort, er kommet ind. Det, denne telefon har gjort, sendes næste gang.';
  @override
  String get aiWachttijdVoorbij =>
      'Ventetiden er forbi. Prøv igen nu.';
  @override
  String get aiNieuweCodeLater =>
      'De andre telefoner får det at vide, så snart der er forbindelse igen.';
  @override
  String get huisNuBijwerken => 'Opdater nu';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automatisk backup';
  @override
  String get backupUitleg =>
      'Appen lægger selv en kopi af dine data i en mappe, du vælger, for eksempel Dokumenter eller dit SD-kort. Det sker, når du åbner appen: én gang om ugen, og efter en ændring højst én gang om dagen. De 2 nyeste kopier bliver gemt. Før du åbner en fil, lægger appen også en kopi der. Den bliver liggende, til du selv sletter den. Du behøver ingen konto, og appen sender intet til os. Ligger mappen kun på denne telefon? Så er kopien væk, hvis telefonen bliver væk eller går i stykker. Vælg derfor hellere dit SD-kort, eller læg filerne et andet sted en gang imellem.';
  @override
  String backupMap(String map) => 'Mappe: $map';
  @override
  String backupLaatste(String datum) => 'Seneste backup: $datum';
  @override
  String get backupNogGeen =>
      'Ingen backup endnu.';
  @override
  String get backupNu =>
      'Lav en backup nu';
  @override
  String get backupAndereMap =>
      'Vælg en anden mappe';
  @override
  String get backupGeenToegang =>
      'Appen kan ikke længere komme til mappen. Vælg mappen igen.';
  @override
  String get backupMislukt =>
      'Den seneste backup lykkedes ikke. Appen prøver igen senere.';
  @override
  String get backupNietNodig =>
      "Der blev ikke lavet en ny backup nu. Den seneste backup ligger stadig i din mappe.";
  @override
  String get backupNuNiet =>
      "Der blev ikke lavet en backup lige nu. Prøv igen senere.";
  @override
  String get backupTerugzetten =>
      'Vil du gendanne? Tryk på »$verhuisOpenen«, og vælg den nyeste fil i den mappe.';
  @override
  String get backupIphone =>
      'På din iPhone eller iPad er dine data med i enhedens egen backup (iCloud eller din computer), hvis du har den slået til.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "I dag er der alligevel nogen hjemme"
      : "I morgen er der alligevel nogen hjemme";
  @override
  String nogEenWas(String van, String tot) =>
      "Har du en vask mere? Start den mellem $van og $tot, så kører den også mest på sol.";
  @override
  String nogTeKomen(String kwh) => "Stadig på vej: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Også godt: start kl. $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Bedre oversættelse? Giv os besked';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "En kWh, du selv bruger, er omkring $bedrag mere værd end en kWh, du sender ud på nettet.";
  @override
  String get regelWaardeSchatting =>
      "Det er et forsigtigt skøn. Vi har selv regnet det ud med kilden nedenfor.";
  @override
  String regelTotEnMet(String datum) =>
      "Gælder til og med $datum";
  @override
  String get regelAlleenOnderzoek =>
      "Ingen officiel kilde fundet. Det kommer fra vores egen research.";
  @override
  String get regelSalderenUitleg =>
      "Du må trække den strøm, du sender ud på nettet, fra den strøm, du henter fra nettet.";
  @override
  String get regelIedereenSaldeert =>
      "Her har alle med solceller nettoafregning.";
  @override
  String get regelPiekKwartier =>
      "En del af din nettarif afhænger af det kvarter, hvor dit forbrug er højest i måneden. Mange store apparater på én gang gør den dyrere.";
  @override
  String get regelPiekVermogen =>
      "Bruger du mere strøm på én gang end din referenceeffekt? Så koster den ekstra del mere pr. kWh. For de fleste husstande betyder det kun lidt for nu.";
  @override
  String regelStekkerTot(int watts) =>
      "Et plug-in-anlæg må samlet levere højst $watts watt.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Kun for dem, der stadig har den gamle ordning: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Ingen nettoafregning mere";
  @override
  String get regelFeitSalderen =>
      "Nettoafregning findes ikke længere. Du betaler energiafgift og moms af al strøm, du henter fra nettet. Strøm, du sender ud, trækkes ikke længere fra.";
  @override
  String get regelFeitMinimumTitel =>
      "Mindste betaling for strøm, du sender ud";
  @override
  String get regelFeitMinimum =>
      "Har du ét elselskab til både køb og salg af strøm og en almindelig husstandstilslutning? Så får du for den strøm, du sender ud, mindst halvdelen af den pris, du har aftalt for strøm (uden energiafgift og moms). Reglen gælder i 2027, 2028 og 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Gebyr for salg af strøm";
  @override
  String get regelFeitKosten =>
      "Tager dit elselskab betaling for strøm, du sender ud på nettet? Fra 2027 står det gebyr pr. kWh på din regning. I din aftale står, hvordan elselskabet regner det ud.";
  @override
  String get regelFeitBatterijTitel =>
      "Dobbelt energiafgift med et hjemmebatteri";
  @override
  String get regelFeitBatterij =>
      "Har du et hjemmebatteri? Fra 2027 kan dit elselskab sørge for, at du ikke betaler energiafgift to gange af strøm, du gemmer og sender ud på nettet igen. Det har ikke pligt til det. Spørg dit elselskab.";
  @override
  String get regelFeitTijdTitel =>
      "Aftale med priser efter tidspunkt";
  @override
  String get regelFeitTijd =>
      "Store elselskaber skal tilbyde en aftale, hvor prisen skifter med tidspunktet på dagen, hvis du har en smart måler. Spørg dit elselskab om den.";
  @override
  String get regelFeitOverschotTitel =>
      "Overskud afregnet hver måned";
  @override
  String get regelFeitOverschot =>
      "Med forenklet kompensation afregnes strøm, du sender ud på nettet, hver måned, og den er aldrig mere værd end den strøm, du tager fra nettet den måned. Det, der er tilbage, går tabt.";
  @override
  String get regelFeitNegatiefTitel =>
      "Ingen betaling ved negative priser";
  @override
  String get regelFeitNegatief =>
      "Nyere solceller får måske ingen betaling for strøm sendt ud på nettet, så længe spotprisen er under nul. Brug din egen solstrøm på de tidspunkter, for eksempel til vaskemaskinen.";
  @override
  String get regelFeitExportgrensTitel =>
      "Højst 60\u00A0% ud på nettet";
  @override
  String get regelFeitExportgrens =>
      "Indtil der er sat en smart måler op, kan solceller fra før 2027 med afregning for overskudsstrøm være begrænset til at sende 60\u00A0% af deres effekt ud på nettet. Resten går tabt: brug den selv på solrige middage, for eksempel til bilen, varmtvandsbeholderen eller hjemmebatteriet.";
  @override
  String get regelFeitExportHelftTitel =>
      "Solceller fra 2027: højst 50\u00A0% ud på nettet";
  @override
  String get regelFeitExportHelft =>
      "Solceller, der tages i brug i 2027 eller senere, kan være begrænset til at sende 50\u00A0% af deres effekt ud på nettet, indtil der er sat en smart måler med styreboks op. Fra 20\u00A0kWp kan grænsen også blive ved bagefter. Op til 2\u00A0kWp gælder den ikke. Brug selv resten på solrige middage.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Nettarif efter tidspunkt";
  @override
  String get regelFeitNettariefTijd =>
      "Med en varmepumpe, ladeboks eller et hjemmebatteri, som netselskabet må styre (§ 14a), og en smart måler kan du vælge en nettarif, der skifter med tidspunktet. Dit netselskab fastsætter timerne hvert år.";
  @override
  String get regelFeitExportVastTitel =>
      "Lidt mere for overskudsstrøm i ni år";
  @override
  String get regelFeitExportVast =>
      "Kunder hos PG&E og SCE, der før udgangen af 2027 søger om at tilslutte nye solceller, får i ni år lidt mere kredit for den strøm, de sender ud på nettet.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problemer med din leverandør?";
  @override
  String regelFeitHulp(String naam) =>
      "Klag først til selskabet. Ingen løsning? Så hjælper $naam dig gratis.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Tilskud til hjemmebatteri bliver mindre";
  @override
  String get regelFeitAccusubsidie =>
      "Statens tilskud til et hjemmebatteri falder i trin. Det er dagen, hvor batteriet bliver installeret, der tæller, ikke dagen, hvor du bestiller det.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Ingen skat af strøm, du sælger";
  @override
  String get regelFeitBelastingvrij =>
      "Du betaler ikke indkomstskat af det, du får for strøm, du sender ud på nettet hjemmefra, op til en grænse pr. år.";
  @override
  String get regelFeitKortingWegTitel =>
      "Intet skattefradrag mere for solgt strøm";
  @override
  String get regelFeitKortingWeg =>
      "Du får ikke længere skattefradrag for strøm, du har sendt ud på nettet siden 2026. Derfor er det mere værd end før at bruge din egen solstrøm.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Fast pris slutter efter 10 år";
  @override
  String get regelFeitTienJaarPrijs =>
      "Du får en fast pris for din solstrøm i 10 år. Vælg derefter en ny køber, eller brug mere af den selv. Uden en ny aftale får du ikke noget for den.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Den gamle ordning varer 10 år";
  @override
  String get regelFeitTienJaarOud =>
      "Har du stadig den gamle ordning, hvor strøm, du sender ud, trækkes fra dit forbrug? Den slutter 10 år efter, at dine solceller blev sat i gang. Find datoen. Derefter er det klogere selv at bruge solstrømmen.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Tilskud til solceller derhjemme";
  @override
  String get regelFeitSubsidiePanelen =>
      "Du kan få statstilskud til solceller på dit hus. Søg på den officielle hjemmeside, PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Ingen moms på solceller og batterier nu";
  @override
  String get regelFeitGeenBtw =>
      "Får du installeret solceller eller et hjemmebatteri? Så betaler du ikke moms nu. Derefter bliver den 5\u00A0%. Køber du dem uden installation, betaler du moms.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Ekstra for strøm på travle tidspunkter";
  @override
  String get regelFeitPiekVergoeding =>
      "Netselskaber skal betale for strøm, som hjem sender ud på travle tidspunkter. Spørg din leverandør, hvilke timer det er, og hvad du får.";
  @override
  String get regelFeitUurprijsTitel =>
      "Vælg priser pr. time";
  @override
  String get regelFeitUurprijs =>
      "Får du stadig én pris pr. måned for strøm, du sender ud? Du kan bede din leverandør om priser pr. time. Så kan en større del af dit tilgodehavende udbetales. Du kan ikke skifte tilbage til en månedspris.";
  @override
  String get regelFeitAftrekTitel =>
      "Skattefradrag for solceller fra 2026";
  @override
  String get regelFeitAftrek =>
      "Fik du installeret og betalt solceller derhjemme i 2026? Så kan du trække en del fra i din indkomstskat. Skriv det i din selvangivelse for 2026, og gem regningerne.";
  @override
  String get regelFeitDelenTitel =>
      "Del din solstrøm";
  @override
  String get regelFeitDelen =>
      "Du kan dele solstrøm, du ikke selv bruger, med andre adresser via nettet, for eksempel familie eller naboer. Du skal tilmelde det først. Reglerne står i kilden.";
  @override
  String get regelFeitVerlooptTitel =>
      "Dit tilgodehavende udløber";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Tilgodehavende for strøm, du har sendt ud, gælder i $maanden måneder. Derefter trækkes det ikke længere fra din regning. Brug det derfor i tide.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Brug tilgodehavende til en anden bolig";
  @override
  String get regelFeitAnderHuis =>
      "Har du tilgodehavende tilbage fra strøm, du har sendt ud? Du kan også bruge det til en anden bolig i dit navn hos samme netselskab eller leverandør. Spørg om det.";
  @override
  String get regelFeitPerMaandTitel =>
      "Modregnes måned for måned";
  @override
  String get regelFeitPerMaand =>
      "Strøm, du sender ud, modregnes kun i strøm, du henter fra nettet i samme måned. Brug derfor så meget som muligt selv i solrige måneder.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Tilmeld dine solceller";
  @override
  String get regelFeitAanmelden =>
      "Solceller, der er koblet til nettet, skal tilmeldes hos Eskom eller din kommune. Får du strøm direkte fra Eskom? Så er det gratis at tilmelde anlæg op til 50 kVA lige nu.";
  @override
  String get regelFeitContractTitel =>
      "Vil du have penge for din strøm? Lav en aftale";
  @override
  String get regelFeitContract =>
      "Du får kun penge for strøm, du sender ud, hvis du har en aftale med en køber. Uden aftale går strømmen gratis ud på nettet.";
  @override
  String get regelFeitHelftTitel =>
      "Sælg op til halvdelen";
  @override
  String get regelFeitHelft =>
      "Du må normalt sælge op til halvdelen af strømmen fra dit tag til nettet. Som husstand skal du ikke registrere en virksomhed for det.";
  @override
  String get regelFeitKortingOverTitel =>
      "Skattefradrag tilbage fra tidligere år?";
  @override
  String get regelFeitKortingOver =>
      "Der er ikke længere føderalt skattefradrag for solceller, der er installeret efter 2025. Har du noget tilbage af et tidligere fradrag? Du kan tage det med til din næste selvangivelse.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Den gamle ordning slutter på en fast dag";
  @override
  String get regelFeitOudeDatum =>
      "Har du stadig den gamle ordning, hvor strøm, du sender ud, trækkes fra dit forbrug? Den slutter for alle på den dato, der står her. Derefter er det klogere selv at bruge solstrømmen.";
  @override
  String get regelFeitMeldNaTitel =>
      "Nye solceller? Tilmeld dem";
  @override
  String regelFeitMeldNa(String naam) =>
      "Tilmeld nye solceller: $naam. Gør du det inden for fire uger efter start, overholder du fristen.";
  @override
  String get regelNetbeheerderDno =>
      "hos dit regionale netselskab (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Tilmeld først, tænd bagefter";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Tilmeld solceller, før de begynder at lave strøm: $naam. Ofte gør installatøren det. Spørg om det.";
  @override
  String get regelFeitNulBtwTitel =>
      "Ingen moms på solceller derhjemme";
  @override
  String get regelFeitNulBtw =>
      "Får du installeret solceller på dit hus? Så betaler du ikke moms af solcellerne og installationen.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Lille anlæg? Ingen indkomstskat";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Sælger du strøm fra solceller på dit eget hus? Med et lille anlæg betaler du ikke indkomstskat af det. Kilden fortæller, op til hvilken størrelse det gælder.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Betalingen løber i 20 år";
  @override
  String get regelFeitTwintigJaar =>
      "Den lovbestemte betaling for strøm, du sender ud, løber i 20 år. Find ud af, hvornår din slutter. Så kan du vælge noget nyt i tide.";
  @override
  String get regelFeitUurMarktTitel =>
      "Betalingen følger prisen lige nu";
  @override
  String get regelFeitUurMarkt =>
      "Har du ingen anden aftale med dit netselskab? Så følger betalingen for strøm, du sender ud, markedsprisen i det øjeblik. I solrige timer kan den være lav. Små anlæg beholder en mindstebetaling.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Solceller skrues ned på afstand i en nødsituation";
  @override
  String get regelFeitOpAfstand =>
      "Nye solceller skal kunne skrues ned eller slukkes på afstand. Det sker kun i en nødsituation på elnettet, som sidste udvej. Nogle gange gælder det først fra en bestemt størrelse.";
  @override
  String get regelFeitStopcontactTitel =>
      "Solstrøm, når strømmen går";
  @override
  String get regelFeitStopcontact =>
      "Er strømmen gået? Mange solcelleanlæg har en nødfunktion med sin egen stikkontakt. Find allerede nu ud af, hvor stikkontakten sidder, og hvordan du tænder nødfunktionen.";
  @override
  String get regelFeitSteunTitel =>
      "Støtte til solceller derhjemme";
  @override
  String regelFeitSteun(String naam) =>
      "Der er støtte til solceller på dit hus: $naam. Se hos kilden, om du kan få den. Gør det, før du bestiller noget.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Enkel visning';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Viser kun, hvad du skal gøre nu, med stor tekst.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Mere kontrast';
  @override
  String get meerContrastUitleg =>
      'Mørkere tekst og tydeligere kanter, også hvis din telefon ikke beder om det.';
  @override
  String get planAlleTijden =>
      'Alle tider og afkryds';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Starttid, startknap og hvorfor', other: '$n apparater · starttider, startknapper og hvorfor');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${weekdagLang(d.weekday)} ${d.day}. ${maandNaam(d.month)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'Appen ved endnu ikke, hvordan du betaler for strøm. Derfor giver den endnu ikke et tidspunkt. Se på din regning: står der to forskellige priser pr. kWh, har du billige timer.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Passer det? På et batteri står der ofte Ah. $ah\u00A0Ah ved $volt\u00A0V er $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Brandvæsenet i Cornwall fraråder at lade vaskemaskine eller tørretumbler køre om natten. Helst ikke om natten?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Bil: lad fra kl. $from til $to med $amps\u00A0A pr. fase. Langsom opladning holder din højeste spids i måneden lav.';
  @override
  String get ampMinVraag =>
      "Hvad er den laveste ladestrøm for din bil?";
  @override
  String get autoTraagVerlies =>
      'Langsom opladning taber lidt mere strøm i bilens lader.';
  @override
  String get frTempoNoot =>
      'Tempo: appen kender endnu ikke dagens farve. Den regner hver dag som en blå dag. På røde dage koster dine dyre timer meget mere.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Vælg først et svar.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Paneler: $dak, $wp pr. panel'
      '${hoek == null ? '' : ', hældning $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Tiderne er ændret.'
      '${clockChanged ? ' Uret er stillet en time om.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Fundne byer: $n';
  @override
  String plaatsGekozen(String naam) => 'Valgt: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Flyttet inden for denne by?';
  @override
  String get helpGetallenFout =>
      'Appen kan ikke læse tallene lige nu. Prøv igen. Virker det ikke? Så send os bare en almindelig besked.';
  @override
  String get checkGetallenFout => 'Appen kan ikke læse tallene lige nu. Prøv igen.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Tiderne følger uret i $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Til elpriserne og de billige timer der, hvor du bor, og til vejret. Ingen adresse, ingen GPS: en by i nærheden er nok.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Solrige dage: hver dag mellem kl. $van og $tot. Du hører fra os, hvis det ændrer sig.';
  @override
  String get nieuweTelefoonBackup =>
      'Den automatiske backup er slået fra på denne telefon.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen dage med alt åbent. Derefter er dagens mest solrige tidspunkt stadig gratis; for resten betaler du én gang, hvis du vil.";
  @override
  String get welkomAuto =>
      "Det virker også for din elbil.";
  @override
  String get boilerKlokSeizoenDal =>
      "Varmt vand: for lidt sol i disse uger. Lad det varme op i dine billige timer.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Varmt vand: for lidt sol i disse uger. Tidspunktet gør ingen forskel for din regning.";
  @override
  String get boilerVoetDal =>
      "For lidt varmt vand om vinteren? Tilføj en ekstra blok i dine billige timer. Sæt ikke varmtvandsbeholderen under 60 °C.";
  @override
  String get boilerVoetEenPrijs =>
      "For lidt varmt vand om vinteren? Tilføj en ekstra blok. Sæt ikke varmtvandsbeholderen under 60 °C.";
  @override
  String get anderBalkonVraag =>
      "Også en anden altan?";
  @override
  String get anderBalkonJa =>
      "Ja, et andet sted";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Dit nye sted: $name. Hænger dit altananlæg anderledes nu? Så sletter appen skyggen, effekten på din inverter og sidste års produktion. Det, appen har lært om dit altananlæg, forsvinder også. Din log og din besparelse bliver."
      : "Dit nye sted: $name. Et andet tag eller andre paneler? Så sletter appen skyggen, effekten på din inverter og sidste års produktion. Det, appen har lært om dine paneler, forsvinder også. Din log og din besparelse bliver.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'under $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Har du en backup? Så læg den tilbage.';
  @override
  String get onleesbaarBackupKnop => 'Læg din backup tilbage';
  @override
  String allesWissenBackupMap(String map) =>
      'Dine backups i mappen »$map« bliver liggende. Du kan selv slette dem.';
  @override
  String get toegankelijkheid => 'Tilgængelighed';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam har lavet en ny kode. Spørg $naam efter den nye kode, og indtast den herunder.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'En i husstanden har lavet en ny kode. Spørg efter den nye kode, og indtast den.'
      : '$naam har lavet en ny kode. Spørg $naam efter den nye kode, og indtast den.';
  @override
  String get huisNieuweCodeTitel => 'Ny forbindelseskode';
  @override
  String get huisCodeInvullen => 'Indtast kode';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Vis ikke igen';
  @override
  String get tegelLabel => 'Hvornår tænde?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Ved maskinen';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam starter omkring kl. $aan, færdig omkring kl. $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'For årstiden er det en god dag.';
  @override
  String get maandZonMinder =>
      'Der var mindre sol end normalt for årstiden. Det var vejret, ikke dig.';
  @override
  String get maandZonMeer =>
      'Der var mere sol end normalt for årstiden.';
  @override
  String get maandZonGewoon =>
      'Der var omtrent lige så meget sol som normalt for årstiden.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Tidspunktet betyder ikke meget: start mellem $van og $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: tidspunktet betyder ikke meget, start mellem $van og $tot";
  @override
  String get heelGoedMoment => "Meget godt tidspunkt";
  @override
  String get goedMoment => "Godt tidspunkt";
  @override
  String get prijsVastZonSchatting =>
      "Priserne for i morgen ligger fast. Hvor meget sol der kommer, er stadig et skøn.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Seneste backup: ${datumEind(datum)} Tjekket: filen kan læses.';
  @override
  String get backupNietLeesbaar =>
      'Den nye backup kunne ikke læses rigtigt igen. Dine tidligere backups bliver liggende. Appen prøver igen senere.';
  @override
  String verhuisInhoud(int beurten) =>
      'Poster i filens log: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Alt det, appen tjekkede';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Ingen vejrudsigt hentet endnu.'
      : 'Vejrudsigt sidst hentet: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Appen går ud fra:';
  @override
  String aannameChipHoek(int hoek) =>
      'hældning $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt pr. panel';
  @override
  String get aannameChipsKlopt =>
      'Det passer';
  @override
  String get aannameChipsHint =>
      'Tryk for at ændre det i Indstillinger.';
  @override
  String get snelVragen =>
      'Nu eller senere?';
  @override
  String get snelVragenUitleg =>
      'Hvor meget sol du får, hvis du starter på et andet tidspunkt.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Starter du kl. $tijd, som planlagt? Så kommer ${approxPercent(pct)} af strømmen fra din egen sol.';
  @override
  String snelNu(int pct) =>
      'Starter du nu? Så er det ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Hellere senere? Så start senest kl. $tijd. Det er næsten lige så godt.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Skal det være inden for $duur? Så start kl. $tijd. Så kommer ${approxPercent(pct)} fra din egen sol.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Ny vejrudsigt: start nu kl. $nu (før $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Solformørkelse $venster: her dækker månen op til omkring ${percent(procent)} af solen. Dine solceller giver mindre strøm imens.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Særlige timer i dag';
  @override
  String get specialTitel =>
      'Særlige timer, kun i dag';
  @override
  String get specialUitleg =>
      'Har dit elselskab eller netselskab sendt en besked om i dag? Skriv timerne her. Appen planlægger uden om dem i dag. I morgen er de væk.';
  @override
  String get specialLieverNiet =>
      'Helst ikke bruge strøm i de timer';
  @override
  String get specialJuist =>
      'Gerne bruge strøm i de timer (gratis eller ekstra billigt)';
  @override
  String get specialVan =>
      'Fra hvornår?';
  @override
  String get specialTot =>
      'Indtil hvornår?';
  @override
  String get specialFout =>
      'Sluttidspunktet skal ligge efter starttidspunktet.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Du bad om ikke at bruge strøm i dag fra $from til $to. Appen planlægger intet da.'
      : 'Du har angivet, at strøm er gratis eller ekstra billig i dag fra $from til $to. Appen vælger de timer, når den kan.';
  @override
  String get prijsVanafKnop =>
      'Ny pris fra en dato';
  @override
  String get prijsVanafUitleg =>
      'For eksempel en ny aftale fra 1. januar. Dagen må også ligge i fortiden. Indtil den dag regner appen med din pris nu, derefter med den nye. Det, du sparede i tidligere år, tælles stadig med den gamle pris. Men det, du sparede i det år før den dag, tælles derefter med den nye pris.';
  @override
  String get prijsVanafDag =>
      'Fra';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'Fra $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'Appen holder sig $min minutter fra starten og slutningen af de billige timer, hvis programmet stadig kan nå det. Uret i din måler kan gå lidt forkert. De $min minutter er appens eget valg.';
  @override
  String margeRandPastNiet(int min) =>
      'Med $min minutters afstand til starten eller slutningen af de billige timer passer programmet ikke. Derfor ligger det tæt på kanten. Hold dig så præcist til dette tidspunkt.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Står der et træ eller et hus foran solen? Vælg, indtil hvornår eller fra hvornår dine paneler ligger i skygge. I de timer regner appen kun med lys fra himlen, ikke med selve solen. Appen husker den dag, du vælger det. I andre måneder står solen et andet sted; så regner appen selv tiden om. Et træ, der taber sine blade, følger ikke denne regel.";
  @override
  String get terugleverGrens =>
      "Din inverter må højst levere til nettet";
  @override
  String get terugleverGrensUitleg =>
      "Tom = ingen grænse. Dit netselskab eller din installatør ved det. Appen bruger det kun til, hvornår dit batteri lader.";
  @override
  String accuLaadPas(String tijd) =>
      "Vent med at lade dit batteri til omkring $tijd i dag. Så har det stadig plads, når din sol kommer over din grænse. Ikke alle batteri-apps kan indstille et starttidspunkt.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Vent med at lade dit batteri til omkring $tijd i morgen. Så har det stadig plads, når din sol kommer over din grænse. Ikke alle batteri-apps kan indstille et starttidspunkt.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Hvis solen kommer som ventet, gemmer du omkring $kwh\u00A0kWh sol, som ellers går tabt over din grænse for levering til nettet på $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment må ikke bruge kameraet endnu. Slå kameraet til i telefonens indstillinger. Eller indsæt eller skriv koden.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "I Tyskland og Luxembourg betaler du også nettarif pr. kWh (Netzentgelt). Den står på din regning. Læg den til »$allInBelasting«.";
  @override
  String get allInEnerginet =>
      "Energinets egne tariffer (nettarif og systemtarif) lægger appen ikke til, kun dit netselskabs. De står for sig på din regning. Læg dem til »$allInBelasting«.";
  @override
  String get contractNorgespris =>
      "Har du Norgespris? Så vælg »$contractEen«. Med Norgespris er elprisen den samme hver time.";
  @override
  String get tariefPrijzenGelijk =>
      "Dine priser er ens. Så betyder tidspunktet ikke noget for din regning. Vælg hellere »$contractEen«.";
  @override
  String get blokGelijk =>
      'Start og slut er det samme. Vælg et andet sluttidspunkt.';
  @override
  String get alNetUrenAlEr =>
      "De timer står der allerede.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Afrundet til hele kvarter: $uren.";
  @override
  String get blokHalf =>
      'Vælg både et start- og et sluttidspunkt. Ellers tæller denne blok ikke med.';
  @override
  String get prijsAndereOok =>
      'Skriv også den anden pris.';
  @override
  String contractLiepKop(String datum) =>
      "Din aftale løb til $datum. Passer dine billige timer og din pris stadig?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Med de timepriser, appen kender nu, ville du betale ${approx(verschil)} mindre pr. kWh end med denne faste pris. En eller to dage siger ikke meget om et helt år.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Med de timepriser, appen kender nu, ville denne faste pris være ${approx(verschil)} pr. kWh lavere. En eller to dage siger ikke meget om et helt år.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Indstiller du den senere? Så ser du den rigtige indstilling i appen.';
  @override
  String get gisterenAlGezet => 'Har du allerede indstillet timeren i aftes? Så lad den være.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Indstiller du den senere? Vælg den indstilling, der gør den færdig omkring kl. $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: lad den starte i morgen omkring kl. $tijd.';
  @override
  String get prijsVanafKosten =>
      'Ændrer dit gebyr for solgt strøm sig også? Ret det selv på den dag.';

  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Tidspunktet ændrer ikke meget på din regning';

  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Din varmepumpe bruger selv solen. Der er for lidt tilbage til dine apparater.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "ingen";
  @override
  String stroomkaartGoedkoop(String tijden) => "Billigt: $tijden";
  @override
  String get stroomkaartTikHint => "Tryk på en time for at se mere.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Stadig gratis: dagens billige timer og, når priserne er klar, morgendagens.";

  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag kan en kørsel med et apparat få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgen'} ${approxKwh(kwhNu)}. Appen siger kun »vent«, når en senere dag giver mindst $grens\u00A0kWh mere.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag kan en kørsel med et apparat få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgen'} ${approxKwh(kwhNu)}. ${isToday ? 'I dag' : 'I morgen'} er der ikke et godt solrigt tidspunkt til dine apparater, men det er der sandsynligvis den dag.";

  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Samme paneler? Så sletter appen skyggen og det, den har lært om dine paneler. Dine paneler${batterij ? ' og dit batteri' : ''} bliver.";
  @override
  String get verhuisKoppelVraag =>
      "Kommer dine forbundne enheder med?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Forbundet: $namen.\n\nTager du dem med, så behold forbindelserne. Bliver de tilbage? Så holder appen op med at læse og sletter deres nøgler og adgangskoder fra denne telefon. Kommer kun nogle med? Behold dem nu, og afbryd resten under »$plek«.";
  @override
  String get verhuisKoppelHoud => "Behold forbindelserne";
  @override
  String get verhuisKoppelWeg => "Slet forbindelserne";
  @override
  String verhuisOokGewist(String namen) => 'Slettes også: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Med »$ja« slettes også: $namen.';

  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Vælg et tal fra $van til $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Dine egne elpriser og dine svar om din aftale slettes også.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Denne timer rækker ikke længere end programmet varer. Så giver appen et tidspunkt, hvor du selv tænder den.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Har du sat appen op igen? Vælg så »$bestand«. Der ligger dine data fra før.";
  @override
  String get backupTelefoonKwijt =>
      "Ligger mappen på denne telefon? Så er kopien væk, hvis telefonen bliver væk eller går i stykker. Læg derfor også filen et andet sted en gang imellem.";

  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Appen lægger først en kopi af dine data, som de er nu, i din backupmappe. Kopien har »voor-overzetten« i navnet.";
  @override
  String get verhuisKopieMislukt =>
      "Kopien lykkedes ikke. Intet er ændret. Vil du flytte dine data alligevel? Så slå først den automatiske backup fra.";
  @override
  String get backupVoorOverzetten =>
      "Tilbage til før du flyttede en fil ind? Så vælg filen med »voor-overzetten« i navnet.";
  @override
  String get backupGemaakt => "Backup lavet.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Har du en digital måler, og leverer dit sæt mindre end $watts watt? Så skal du ikke melde det. I alle andre tilfælde melder du det til dit netselskab.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Vi har ikke fundet en officiel grænse her. Appen regner med sæt på op til $watts watt.";
  @override
  String get regelStekkerMelden =>
      "Meld dit sæt til dit netselskab.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Under $watts watt og med en digital måler behøver du ikke melde dit sæt. Fra $watts watt, eller med en gammel måler, melder du det til dit netselskab.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Tjek også, om de billige timer virkelig er billigere. Mange elselskaber tager den samme pris.";

  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Nettarif over din referenceeffekt";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Du er flyttet. Måske har du nu et andet netselskab.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Det handler om, hvordan din bil lader, ikke om husets tilslutning. Ved du det ikke? Vælg 1 fase.";
  @override
  String get ampUitleg =>
      "Det står i appen eller på typeskiltet på din ladeboks. Lader bilen selv med mindre strøm, så vælg det, bilen kan klare.";
  @override
  String autoGemeten(String kw) =>
      "Målt af din ladeboks: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Brug den";
  @override
  String get autoZelfUitleg =>
      "Appen giver så ingen ladetider for din bil.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Sæt så ladestrømmen til $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Appen regner først med 1 fase og $amps\u00A0A ladestrøm. Har du 3 faser eller en anden strøm? Så ret det under $where."
      : "Appen regner først med 1 fase og $amps\u00A0A ladestrøm. Lader du med en anden strøm? Ret det under $where.";

  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Køleskab: kWh pr. år (på energimærket)';

  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Passer det? På et batteri står der ofte Ah. $ah\u00A0Ah er ${withKwh(kwh12)} ved 12\u00A0V, ${withKwh(kwh24)} ved 24\u00A0V eller ${withKwh(kwh48)} ved 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Er du på farten? Så vælg under $instellingen → $grpPlaatsPanelen → $grpPlaats, hvor du er nu. Tjek også, at retningen på dine paneler stadig passer.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} pr. dag";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Fast forbrug pr. dag, uden store apparater: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Falder dit batteri under ${percent(pct)} af den brugbare del? Så kalder appen dagen knap. Det er din reserve, hvis vejrudsigten ikke holder.";
  @override
  String get aannameOgStart =>
      "Ved appen ikke, hvor fuldt dit batteri er? Så regner den, som om den brugbare del er halvt fuld.";
  @override
  String aannameOgWeg(String kwh) =>
      "Er du væk? Så regner appen med ${withKwh(kwh)} pr. dag. Udfylder du intet, er det en fjerdedel af dit faste forbrug.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Prisen i de billige timer er højere end i de dyre timer. Passer det?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Et tip tæller med, så snart du trykker på »$doeIk«.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Du har ingen solceller, og appen kan ikke vise dine timepriser. Så længe det er sådan, forbliver alt i appen gratis.";
  @override
  String get gratisVoorJouProefAl =>
      "Du har ingen solceller og betaler den samme pris hele dagen. Så er der intet at låse op: alt i appen forbliver gratis. Får du solceller, billige timer eller timepriser, starter der ingen ny gratis prøveperiode. Din tidligere prøveperiode gælder stadig.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Denne fil er for stor. En fil fra SunMoment er meget mindre. Vælg den fil, din gamle telefon lavede.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Steder: GeoNames (CC BY 4.0). Apparaters strømforløb: REFIT, University of Strathclyde (CC BY 4.0). Solår pr. sted: PVGIS, © Den Europæiske Union. Appen har bearbejdet disse data.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Tom = ingen grænse. Dit netselskab eller din installatør ved det. Appen lægger så hellere tunge apparater i de timer, hvor din sol kommer over grænsen.";
  @override
  String get eigenGrens =>
      "Maksimal effekt for din tilslutning";
  @override
  String get eigenGrensUitleg =>
      "Tom = ingen grænse. For eksempel din hovedsikring eller effekten i din aftale. Appen advarer, når din plan i alt kommer over grænsen. Kun bilen får så et andet tidspunkt eller en lavere ladestrøm; resten bliver stående. I kW: 3 × 25\u00A0A er ca. 17 kW, 1 × 40\u00A0A ca. 9 kW.";
  @override
  String get eigenGrensIt =>
      "I Italien har de fleste hjem 3\u00A0kW; måleren tillader mindst 10\u00A0% mere, altså ca. 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Efter hinanden, ikke samtidig: det hjælper dig med at holde dig under din grænse på $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Omkring $tijd trækker din plan i alt cirka $kw. Det er mere end din grænse på $grens. Start et apparat senere.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Samtidig: $lijst. Appen lægger et skøn over resten af husets forbrug oveni.";
  @override
  String get eigenGrensDeAuto => "bilen";
  @override
  String get eigenGrensDeBoiler => "varmtvandsbeholderen";
  @override
  String eigenGrensAuto(String pad) =>
      "Lader bilen på det tidspunkt? Vælg en lavere ladestrøm ($pad), eller lad senere.";
  @override
  String get klaarVoor =>
      "Færdig før";
  @override
  String get klaarVoorUitleg =>
      "Skal den være færdig til tiden? Så vælger appen det bedste tidspunkt, der slutter før.";
  @override
  String get klaarVoorGeen =>
      "Intet fast tidspunkt";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam færdig før $tijd: cirka $kwh mindre egen sol end på det bedste tidspunkt.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam færdig før $tijd: det passer ikke med din sol i dag.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "I morgen fylder solen ikke dit batteri. Vil du lade det i nat i de billige timer ($van–$tot)? Så er cirka $lo til $hi\u00A0kWh nok. Kun et skøn: appen er ikke forbundet med dit batteri, kender ikke det rigtige niveau og styrer intet.";
  @override
  String get accuNetDynamisch =>
      "Med priser, der skifter hver time, giver appen ikke råd om at oplade dit batteri fra nettet i nat: den skal bruge faste billige timer.";
  @override
  String get accuNetNiet =>
      "I morgen fylder solen dit batteri. Opladning fra nettet i nat er så ikke nødvendig. Kun et skøn: appen er ikke forbundet med dit batteri, kender ikke det rigtige niveau og styrer intet.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "I morgen fylder solen ikke dit batteri. Vil du lade det i nat i de billige timer ($van–$tot)? Så er cirka $lo til $hi\u00A0kWh nok. Et skøn ud fra dit forbundne batteris niveau nu. Appen styrer intet.";
  @override
  String get accuNetNietGemeten =>
      "I morgen fylder solen dit batteri. Opladning fra nettet i nat er så ikke nødvendig. Et skøn ud fra dit forbundne batteris niveau nu. Appen styrer intet.";
  @override
  String get accuZonderPanelen =>
      "Uden solceller lader dit batteri kun fra nettet.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Det er cirka $lo til $hi\u00A0% af dit batteri.";
  @override
  String get accuNetPiek =>
      "Oplad langsomt, fordelt over de timer, ikke med fuld effekt: så giver opladningen ikke en ny månedsspids.";
  @override
  String get accuNetGrens =>
      "Lad roligt, fordelt over de timer, ikke med fuld effekt: så holder dit hjem sig, sammen med bilen og andre apparater, lettere under din egen grænse.";
  @override
  String get vergelijkMetPanelen =>
      "Med solceller handler denne beregning kun om den strøm, du tager fra nettet.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Her afregnes der pr. tidsrum: solstrøm, du sender ud om dagen, tæller som regel mindre, når du bruger strøm om aftenen. Det betaler sig altså at bruge den selv om dagen.";
  @override
  String get regelPiekPerDag =>
      "En del af din nettarif afhænger af det kvarter, hvor dit forbrug er højest hver dag. Disse dagsspidser lægges sammen over hele regningen. Mange store apparater på én gang gør den dyrere.";
  @override
  String get regelPiekAfschakelen =>
      "Du har en aftalt effekt. Bruger du mere på én gang, slår måleren strømmen fra, og du skal slå den til igen. Mange store apparater på én gang kan udløse det.";
  @override
  String get piekNotitieAfschakelen =>
      "Efter hinanden, ikke samtidig: så holder du dig under din aftalte effekt, og måleren slår ikke strømmen fra.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Aftalen løber til";
  @override
  String get contractTotUitleg =>
      "Vil du skrive slutdatoen? Så får du cirka seks uger før ét roligt kort, så du kan se din aftale efter.";
  @override
  String get nietIngevuld =>
      "Ikke udfyldt";
  @override
  String contractEindeKop(String datum) =>
      "Din aftale løber til $datum. Et godt tidspunkt at se efter i ro og mag:";
  @override
  String get contractKijkUren =>
      "om den har billige timer, og hvilke";
  @override
  String get contractKijkTerug =>
      "hvad det koster eller giver at sælge strøm";
  @override
  String get contractKijkSoort =>
      "en fast pris eller en pris pr. time";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Sammenlign salg af strøm";
  @override
  String get terugVergelijkUitleg =>
      "Hvad ville salg af strøm give dig med et andet tilbud? Indtast beløbene fra et tilbud, du selv har fundet.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Din afregningspris nu: $vergoeding pr. solgt kWh.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Dit gebyr nu: $kosten pr. solgt kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Dit gebyr pr. år (fast beløb eller trin)";
  @override
  String get terugVergelijkVergoeding =>
      "Tilbuddets afregningspris pr. solgt kWh";
  @override
  String get terugVergelijkKosten =>
      "Tilbuddets gebyr pr. solgt kWh (intet: lad feltet stå tomt)";
  @override
  String get terugVergelijkVast =>
      "Tilbuddets gebyr pr. år, som fast beløb eller trin (intet: lad feltet stå tomt)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Leverer du lige så meget til nettet som sidste år (${withKwh(kwh)}), giver dette tilbud dig ${approx(bedrag)} mere om året. Det er et skøn.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Leverer du lige så meget til nettet som sidste år (${withKwh(kwh)}), giver din egen aftale dig ${approx(bedrag)} mere om året. Det er et skøn.";
  @override
  String get terugVergelijkNodig =>
      "Indtast tilbuddets afregningspris og hvad du leverede til nettet sidste år. Så sammenligner appen.";
  @override
  String get terugVergelijkEigenNodig =>
      "Indtast først din egen afregningspris. Så kan appen sammenligne.";
  @override
  String get terugVergelijkGrens =>
      "Sådan regner vi: dine kWh fra sidste år gange afregningsprisen minus gebyret pr. kWh, minus gebyret pr. år. Andre omkostninger og rabatter tælles ikke med.";
  @override
  String get terugVergelijkUurprijs =>
      "Du får timeprisen for det, du sælger. Derfor kan appen ikke sammenligne salget med en fast afregningspris.";
  @override
  String get slimStekkerKopieer =>
      "Kopiér tider til et smart stik";
  @override
  String get slimStekkerUitleg =>
      "Almindelig tekst til din stik- eller bil-app. Intet bliver forbundet eller sendt.";
  @override
  String slimStekkerAuto(String venster) =>
      "Oplad bilen: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Kopieret. Indsæt det i din stik- eller bil-app.";
  @override
  String get machineNotitie =>
      "Note ved maskinen";
  @override
  String get machineNotitieUitleg =>
      "Én linje, du ser, når du står ved maskinen, for eksempel: vælg programmet Eco 40.";
  @override
  String get systeemTitel =>
      "Dit anlæg";
  @override
  String get systeemUitleg =>
      "Til senere: hvem der satte det op, og hvornår garantien udløber. Alt må være tomt. Det kommer med i din backup.";
  @override
  String get systeemInstallateur =>
      "Installatør";
  @override
  String get systeemGeplaatst =>
      "Sat op den";
  @override
  String get systeemGarantie =>
      "Garanti til";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Niveau: ${percent(pct)} ($moment). Appen regner derfra.";
  @override
  String get boilerOpwarmUren =>
      'Opvarmningstid (fra koldt)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Kilde: MeteoSwiss (ICON-CH), CC BY 4.0, bearbejdet";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Generator: ikke nødvendig ${isToday ? 'i dag' : 'i morgen'}. Solen fylder batteriet alligevel.";
  @override
  String ogWeerVoor(String plaats) =>
      "Vejret gælder for $plaats. Er du et andet sted? Vælg stedet ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Mere end $max? Vælg $max. Under $pad lægger du resten på en anden tagflade.";
  @override
  String get aannamePanelenGeschat =>
      "Antallet af paneler er et skøn: du vidste det ikke endnu, da du satte appen op.";
  @override
  String get accuStandHuisUitleg =>
      "Se i appen til dit batteri eller din inverter. Skriv den procent, der står der.";
  @override
  String get allInZonderNettarief =>
      "Nettariffen fra dit netselskab kommer oveni. Appen regner den med.";
  @override
  String frAchtUren(String duur) =>
      "I Frankrig har en måler med billige timer 8 billige timer om dagen. Du skrev ${datumEind(duur)} Mangler der en blok, for eksempel om eftermiddagen?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× på egen sol';
  @override
  String get hetHelePlan =>
      "Hele planen";
  @override
  String get gebruiktAanname =>
      "Det er en almindelig kørsel: appen går ud fra dette forbrug.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: for appen varer et program ${datumEind(duur)}";
  @override
  String get timerAndersKop =>
      "Passer det ikke helt?";
  @override
  String timerAndersUitleg(String geen) =>
      "Kan din maskine kun indstille et starttidspunkt, fx start kl. 10:00? Vælg så »$geen«, og indstil tiden selv. Appen planlægger så kun på dage, hvor nogen er hjemme. Kan din timer ikke stilles så kort, som appen siger? Så tænd maskinen på selve tidspunktet.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Dit plug-in-batteri bliver ikke fuldt: din sol lægger ${approxKwh(kwh)} i det. Det, du kører om dagen, kommer direkte fra dine paneler.";
  @override
  String kaartSluitenVan(String titel) =>
      "Luk $titel";
  @override
  String geteldAls(String bedrag) =>
      "Regnet som $bedrag pr. kWh.";
  @override
  String get ogGeneratorOok =>
      "Lader du på landstrøm eller under kørsel? Skriv så de timer og kW her.";
  @override
  String get ecoDuurtLanger =>
      "Det tager dog længere tid.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam færdig før $tijd: det er dyrere end det billigste tidspunkt.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam færdig før $tijd: det passer ikke. Uden det sluttidspunkt er der et tidspunkt.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Ikke opdateret: huset for denne forbindelse er slettet, så appen deler ikke noget mere. Vil du dele igen? Tryk på »$huisOntkoppelen«. Bed derefter den anden i husstanden om koden, og tryk på »$huisHebCode«.';
  @override
  String get huisCodeLabel =>
      'Forbindelseskode. Brug Kopiér eller Del.';
  @override
  String get uitnodigingUitleg =>
      'Send denne kode til den nye telefon, eller lad den scanne QR-koden. Den telefon viser så et tal; tryk på det samme tal her. Først da er den forbundet.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Gyldig til $tijd, til én telefon.';
  @override
  String get uitnodigingGeldig =>
      'Koden virker én gang, i 10 minutter.';
  @override
  String get uitnodigingMaken =>
      'Laver invitation…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Ingen forbindelse til forbindelsesserveren. Prøv igen.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam vil forbinde. Hvilket tal står på den telefon?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'En telefon vil forbinde. Hvilket tal står på den telefon?';
  @override
  String get uitnodigingWeigerKnop =>
      'Kender den ikke, afvis';
  @override
  String get uitnodigingGeweigerd =>
      'Afvist. Intet er delt.';
  @override
  String get uitnodigingKlaar =>
      'Forbundet. I deler nu husstandens data.';
  @override
  String get uitnodigingMislukt =>
      'Det lykkedes ikke at forbinde. Intet er delt; lav en ny kode.';
  @override
  String get uitnodigingFoutGetal =>
      'Det tal var forkert. Intet er delt; lav en ny kode.';
  @override
  String get uitnodigingTeVeel =>
      'To telefoner brugte denne kode. For en sikkerheds skyld er den stoppet; intet er delt.';
  @override
  String get uitnodigingVerlopen =>
      'Denne kode er udløbet. Intet er delt.';
  @override
  String get uitnodigingNieuw =>
      'Lav en ny kode';
  @override
  String get uitnodigingGetalTitel =>
      'Tryk på dette tal på den telefon, der allerede er forbundet';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Tryk på tallet $getal på den telefon, der allerede er forbundet.';
  @override
  String get uitnodigingWachten =>
      'Venter på den anden telefon…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Venter på $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Denne kode virker ikke længere. Bed om en ny.';
  @override
  String get hOntkoppeld =>
      'Forbindelsen er afbrudt. Denne telefon deler ikke længere noget.';
  @override
  String get hOntkoppeldLater =>
      'Forbindelsen er afbrudt. Serveren opdateres, så snart der er forbindelse igen.';
  @override
  String get hTeVaakGeprobeerd =>
      'For mange forsøg på at forbinde fra dette netværk den seneste time. Prøv igen om en time.';
  @override
  String hTeVaakOver(int m) =>
      'For mange forsøg på at forbinde fra dette netværk den seneste time. Prøv igen om ${_plural(m, one: '1 minut', other: '$m minutter')}.';
  @override
  String get hScanGeenCode =>
      'Denne QR-kode er ikke en forbindelseskode. Ret kameraet mod QR-koden på den anden telefon.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Stadig ikke til at læse. Læg din backup tilbage, eller indstil appen forfra.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Tag også enhedsnøglerne med (krypteret)";
  @override
  String get backupSleutelsUitleg =>
      "Så skal du ikke forbinde dine enheder igen på en ny telefon. Nøglerne kommer krypteret med i din fil, med en adgangssætning som kun du kender.";
  @override
  String get backupSleutelsKies =>
      "Vælg en adgangssætning";
  @override
  String get backupSleutelsWaarschuwing =>
      "Brug mindst 10 tegn. Uden denne adgangssætning kan du ikke sætte nøglerne tilbage. Vi kan ikke hjælpe dig med det. Skriv den ned et sikkert sted.";
  @override
  String get backupSleutelsVeld =>
      "Adgangssætning";
  @override
  String get backupSleutelsNogEens =>
      "Adgangssætning en gang til";
  @override
  String get backupSleutelsTeKort =>
      "Brug mindst 10 tegn.";
  @override
  String get backupSleutelsNietGelijk =>
      "De to adgangssætninger er ikke ens.";
  @override
  String get backupSleutelsAan =>
      "Slå til";
  @override
  String get backupSleutelsTerugVraag =>
      "Sæt enhedsnøglerne tilbage?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Denne fil har dine enhedsnøgler, krypteret. Skriv din adgangssætning for at sætte dem tilbage. Springer du det over? Så forbinder du dine enheder igen.";
  @override
  String get backupSleutelsFout =>
      "Denne adgangssætning passer ikke. Prøv igen.";
  @override
  String get backupSleutelsOverslaan =>
      "Spring over";
  @override
  String get backupSleutelsKlaar =>
      "Dine enhedsnøgler er sat tilbage.";
  @override
  String get backupSleutelsMislukt =>
      "Det lykkedes ikke at sætte dem tilbage. Forbind dine enheder igen.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Log ind igen på disse forbindelser: $namen.";
  @override
  String get backupSleutelsNietMee =>
      "Dine enhedsnøgler kunne ikke komme med i filen denne gang. Prøv igen senere.";
  @override
  String get backupMetSleutels =>
      "Med dine enhedsnøgler, krypteret.";
  @override
  String get backupZonderSleutels =>
      "Uden enhedsnøgler. Lav en ny backup.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Brug flere forskellige tegn.";
  @override
  String get backupSleutelsToon =>
      "Vis adgangssætning";
  @override
  String get backupSleutelsVerberg =>
      "Skjul adgangssætning";
  @override
  String get backupSleutelsOokHier =>
      "Tag dem også med på denne telefon";
  @override
  String backupSleutelsDatum(String datum) =>
      "Denne fil er fra ${datumEind(datum)} Brug den adgangssætning, du havde dengang.";
  @override
  String get backupSleutelsInloggen =>
      "Nogle forbindelser beder dig måske alligevel om at logge ind igen.";
  @override
  String get backupSleutelsUitMelding =>
      "Nye backups har ikke længere enhedsnøgler. Ældre filer har dem stadig, krypteret.";
  @override
  String get backupSleutelsVoorstel =>
      "Felterne nedenfor indeholder allerede en stærk adgangssætning til dig: fem tilfældige engelske ord. Skriv den ned, eller gem den i din adgangskodeadministrator. Du kan også skrive din egen.";
  @override
  String get backupSleutelsAndere =>
      "En anden adgangssætning";
  @override
  String get backupSleutelsGekopieerd =>
      "Adgangssætningen er kopieret. Opbevar den et sikkert sted.";
  @override
  String get backupSleutelsTeZwak =>
      "Denne adgangssætning er for nem at gætte. Gør den længere med ord, der ikke hører sammen, eller brug den foreslåede.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Listen over tilbagekaldte regler udløb den $datum. Appen bruger den stadig, men kunne ikke hente en nyere.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Log ind igen";
  @override
  String get verhuisSleutelsInBestand =>
      "Denne fil har dine enhedsnøgler, krypteret. Hav din adgangssætning klar.";
  @override
  String get nieuweTelefoonSleutels =>
      "Sæt enhedsnøgler tilbage";
  @override
  String get huisMetingenDelenAan =>
      "Del mine målinger med husstanden";
  @override
  String get uitnodigingGastMislukt =>
      "Denne telefon kunne ikke gemme forbindelsen. Bed om en ny kode.";
  @override
  String get uitnodigingWachtOvername =>
      "Venter på, at den anden telefon tager imod…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Den anden telefon tog ikke imod. Lav en ny kode.";
  @override
  String get uitnodigingGeenGetal =>
      "Ser du intet tal på den nye telefon? Så tryk på »$uitnodigingWeigerKnop«.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Ingen forbindelse. Vi bliver ved med at prøve.";
  @override
  String get huisUitlegPrijs =>
      "Forbind telefonerne i dit hjem. Så kan du se, hvad andre allerede har startet. Alt er krypteret; vi kan ikke læse det.";
  @override
  String get huisAlleenZonPrijs =>
      "Resten af husstanden kan se, hvad du startede i dag eller i går og hvornår, også »$alGedaan«. Det, du sparer, tæller kun på din egen telefon. »$vandaagNiet« er kun din.";
  @override
  String get uitnodigingNieuweApp =>
      "Har du ikke SunMoment på din telefon endnu? Installer appen, tryk på »$alElders« på den første skærm, og indsæt koden.";
  @override
  String get uitnodigingEerstApp =>
      "Har den anden telefon ikke SunMoment endnu? Installer først appen dér. Koden virker kun i 10 minutter.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "I alt cirka $totaal\u00A0kWp ($wp pr. panel)";
  @override
  String get iOntkoppelenMislukt =>
      "Det lykkedes ikke at afbryde. Prøv igen.";
  @override
  String get iOostEnWest =>
      "Øst og vest";
  @override
  String iRichtingGeschat(String richting) =>
      "Indtil du ved det, regner appen med den mest solrige side: $richting.";
  @override
  String get iKwpWeetIk =>
      "Jeg kender min samlede effekt (kWp)";
  @override
  String get iKwpVeld =>
      "Samlet effekt";
  @override
  String get iKwpUitleg =>
      "Står på dit tilbud eller i din inverters app. Appen regner antallet af paneler ud.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: hvis det skal være, helst kl. $tijd";
  @override
  String get lVoorDeZon =>
      "Før solen, så tørretumbleren får solen.";
  @override
  String get bwZonEnPrijs =>
      "Valgt efter både sol og elpris.";
  @override
  String get sJaarBedragFout =>
      "Skriv et beløb pr. år, med komma eller punktum.";
  @override
  String get sGetalGroterDanNul =>
      "Skriv et tal over 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Uden sol bruger dit hus $avondKw\u00A0kW om aftenen (dit eget tal) og $nachtKw\u00A0kW om natten (valgt af appen).${warmtepompKw == null ? '' : " Din varmepumpe tæller også med efter solen: cirka $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Du har selv angivet, at ${percent(pct)} af det, der går ind, kommer ud igen. Det regner appen med.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Batteri $nu ved seneste måling ($tijd), lavest $laag, højest $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Målt, mens appen var åben, her eller på telefonen hos en i husstanden.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Startet kl. $aan · færdig omkring kl. $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Startet kl. $aan · færdig';
  @override
  String get akAllesKlaar =>
      'Alt er færdigt.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment er en uafhængig app fra Gala Apps. De nævnte producenter har ikke lavet, testet eller godkendt appen og giver ingen hjælp til den. Mærkenavnene tilhører deres ejere og står her kun for at sige, hvilken enhed du kan aflæse.";
  @override
  String get koppelAlleenEigen =>
      "Forbind kun en enhed, der er din, eller som du må administrere. Tilhører den din udlejer eller en anden, så spørg først. Omgå aldrig en adgangskode eller anden sikring.";
  @override
  String get koppelGevorderden =>
      "For øvede";
  @override
  String get koppelGevorderdenUitleg =>
      "Disse enheder aflæses via Modbus eller en anden grænseflade uden adgangskode. Den slår du eller din installatør selv til. Læs advarslen først.";
  @override
  String get koppelOpenWaarschuwing =>
      "Læs dette, før du slår denne grænseflade til. Den har ingen adgangskode. Når den er slået til, kan enhver enhed på dit hjemmenetværk, også en gæsts eller en inficeret enhed, aflæse din enhed og nogle gange også styre den. Åbn ikke en port til denne enhed i din router. Slå grænsefladen fra igen, når du ikke bruger forbindelsen mere: »Afbryd« i SunMoment gør det ikke. I tvivl? Lad den være slået fra; appen virker også uden forbindelse.";
  @override
  String get koppelOpenUit =>
      "Slå grænsefladen på din enhed fra igen, når du ikke bruger den mere.";
  @override
  String get koppelNieuwLabel =>
      "At forbinde er nyt og endnu kun lidt testet. Testen viser med det samme, om det virker hos dig.";
  @override
  String get koppelNieuwUitleg =>
      "Denne forbindelse er lavet ud fra producentens dokumentation, men er endnu ikke bekræftet af en testrapport fra en rigtig enhed; testen nedenfor viser med det samme, om den virker hos dig.";
  @override
  String get koppelGarantieAlgemeen =>
      "Appen læser kun måleværdier og sender ingen indstillinger til din enhed. Garantien hører under producenten; se dine garantibetingelser, hvis du er i tvivl.";
  @override
  String get koppelGarantieMaker =>
      "Appen læser kun; se dine garantibetingelser, hvis du er i tvivl.";
  @override
  String get koppelGarantieBosch =>
      "Appen opretter én gang en adgangsnøgle på din gateway og sender ellers ingen indstillinger. »Afbryd« fjerner ikke nøglen fra gatewayen. Se dine garantibetingelser, hvis du er i tvivl.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL skriver, at ethvert misbrug bringer garantien til ophør.";
  @override
  String get koppelGarantieAnker =>
      "Anker skriver, at forkert brug kan påvirke garantien eller beskadige enheden.";
  @override
  String get koppelGarantieVictron =>
      "Victron stiller Modbus TCP til rådighed, som det er, gratis og uden garanti.";
  @override
  String get koppelGarantieFritz =>
      "AVM giver ingen garanti på denne grænseflade og kan ændre den uden varsel.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong skriver, at du bruger denne grænseflade på eget ansvar, og at SunStrong ikke påtager sig noget ansvar for den.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber skriver, at de ikke garanterer stabilitet, hjælp eller kompatibilitet for egne integrationer som denne.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU skriver, at du bruger denne grænseflade på eget ansvar, og at den kan ændre sig.";
  @override
  String get vKoppelDruk =>
      "Enheden svarer, men giver ingen data lige nu. Måske er den ved at starte op. Prøv igen om et minut.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Serveren hos $merk beder appen om at vente. Prøv igen om et kvarter.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Serveren hos $merk melder fejl lige nu. Det kan du ikke selv gøre noget ved. Prøv igen senere.";
  @override
  String get vKoppelKaartOnbekend =>
      "Enheden giver et svar, som appen ikke kender. Tryk her for at teste den igen.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Det er ikke hovedenheden i dit EcoFlow-system. Skriv hovedenhedens IP-adresse.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Din FRITZ!Box svarer, men ser ikke nogen FRITZ!Smart Energy 250 lige nu. Er den tændt og tilmeldt din FRITZ!Box?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Enheden svarer, men har ingen ny måling lige nu. Se i enhedens egen app, om den stadig måler.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Talt med: $n af $van dage.";
  @override
  String vWaakhondHoog(int pct) =>
      "Dine paneler leverer omkring ${percent(pct)} af det, appen forventer. Det er påfaldende meget. Passer antallet af paneler og effekten pr. panel?";
  @override
  String get vWaakhondGrens =>
      "Du har angivet en grænse for, hvor meget du må sende til nettet. På solrige dage kan den grænse bremse dine paneler. Så er et lavere udbytte normalt.";
  @override
  String get vCsvLeeg =>
      "Der er ingen kørsler i din log endnu. Der er altså ikke noget at dele.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Måned for måned';
  @override
  String get perMaandTelefoon =>
      'Det er kørslerne fra denne telefon.';
  @override
  String perMaandEerder(String sinds) =>
      'Appen kender ikke længere måneden for ældre kørsler. De tæller med i »$sinds«.';
  @override
  String eersteBeurt(String maand) =>
      'Første kørsel: $maand';
  @override
  String get balkonOvernemen =>
      'Jeg har dette sæt';
  @override
  String get balkonOvernemenUitleg =>
      'Så planlægger appen dine apparater efter solen på dette sæt.';
  @override
  String klokVerzetOp(String datum) =>
      '$datum stilles uret en time. Se her igen til den tid: Tiden kan være en anden.';
  @override
  String meldTijdTip(String tijd) =>
      'Du starter som regel dine apparater omkring kl. $tijd. Beskeden kan komme lige før.';
  @override
  String meldTijdZet(String tijd) =>
      'Sæt beskeden til kl. $tijd';
  @override
  String get nachtMeten =>
      'Regn det ud med din elmåler';
  @override
  String get nachtMetenUitleg =>
      'Aflæs måleren, når du går i seng, og når du står op, med tallene efter kommaet. Lad ingen vaskemaskine eller opvaskemaskine køre og ingen bil lade i de timer. Viser den to tal? Læg dem sammen.';
  @override
  String get nachtStandAvond =>
      'Måleren ved sengetid';
  @override
  String get nachtStandOchtend =>
      'Måleren om morgenen';
  @override
  String get nachtUren =>
      'Timer imellem';
  @override
  String nachtUitkomst(String watt) =>
      'Så bruger dit hjem omkring $watt.';
  @override
  String get nachtKanNiet =>
      'Det kan ikke passe. Tjek tallene og timerne igen.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Derfor starter den omkring kl. $echt og ikke på det bedste tidspunkt, omkring kl. $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Indstiller du timeren kl. $tijd, starter den på det bedste tidspunkt.";
  @override
  String aiMorgenAan(String tijd) =>
      'Tænd i morgen kl. $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Intet tidspunkt i dag til: $namen.' : 'Intet tidspunkt i morgen til: $namen.'} Du vil ikke have noget planlagt mellem $van og $tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: i dag på batteriet, fra kl. $tijd" : "$name: i morgen på batteriet, fra kl. $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "$kw\u00A0kW til overs nu, nok til: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Timepriserne her er en prognose fra $tijd. Der er ikke en nyere lige nu, så priserne kan blive anderledes.";
  @override
  String backupLogBestand(String bestand) =>
      "Mangler du ældre poster? Vælg så »$bestand«. Den er fra før, loggen blev beskadiget.";
  @override
  String get logBeschadigd =>
      "En del af din log var beskadiget og kunne ikke læses. Derfor kan der mangle ældre poster her. Fra nu af tæller appen videre som normalt.";
  @override
  String get opbrengstTitelDag =>
      "Skriv dine panelers produktion ind";
  @override
  String get opbrengstVraagDag =>
      "Hvor mange kWh viser appen til din inverter for denne dag?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Appen forventede $verwacht den dag. Det er en stor forskel. Er tallet og dagen rigtige? Så tryk på »$knop« én gang til.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Appen forventer nu ${percent(pct)} mindre. Det kommer af dine svar på »$vraag«."
      : "Appen forventer nu ${percent(pct)} mere. Det kommer af dine svar på »$vraag«.";
  @override
  String get tipLijnLijst =>
      "Hæng tøjet ud på en varm dag med sol i stedet for at bruge tørretumbleren.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "I de timer, der er målt, forventede appen $kwh sol.";
  @override
  String csvBereik(int dagen) =>
      "Filen indeholder dine kørsler fra de seneste $dagen dage.";
  @override
  String bespaardBekend(String bedrag) =>
      "Sparet i de kørsler, hvor prisen er kendt: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Faste timer uden strøm';
  @override
  String get stroomuitvalHint =>
      'Bliver strømmen afbrudt efter en plan? Angiv timerne.';
  @override
  String get stroomuitvalUitleg =>
      'Bliver strømmen afbrudt hos dig efter en fast plan? Angiv de timer her. Så planlægger appen intet i de timer og heller ikke i kvarteret før og efter. Ændrer planen sig? Ret den her, for appen henter den ikke selv.';
  @override
  String get stroomuitvalDagen =>
      'På hvilke dage?';
  @override
  String get stroomuitvalNacht =>
      'Fortsætter det efter midnat? Vælg så den dag, det begynder.';
  @override
  String get stroomuitvalGeenDag =>
      'Vælg mindst én dag.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: strømmen går før start. Så kan timerens indstilling være væk. Indstil den hellere efter kl. $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Strømmen er afbrudt i de solrige timer ifølge din plan ($uren). Derfor planlægger appen intet der.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Intet tidspunkt i dag til: $namen. Appen planlægger intet i dine timer uden strøm ($uren).'
          : 'Intet tidspunkt i morgen til: $namen. Appen planlægger intet i dine timer uden strøm ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Ingen strøm ifølge din plan: $uren.';
}
