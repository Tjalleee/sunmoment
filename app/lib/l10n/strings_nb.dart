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

/// Norwegian plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.nb, n, one: one, other: other);

/// Norsk bokmål. Informal "du", as in mainstream Norwegian apps.
final class StringsNb extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Det er bare sol i timene da appen ikke planlegger noe ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      'Det blir trolig ikke tydelig mer sol ${isToday ? 'de neste dagene' : 'etter i morgen'}.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Varmtvann: la det varme opp i de billige timene dine ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Varmtvann: la det varme opp i de billigste timene ($window).";
  @override
  String get boilerZonderPanelen =>
      "Varmtvann: la det varme opp i de billigste timene.";
  @override
  String get boilerVoetZonderPanelen =>
      "Still ikke berederen under 60 °C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Starten er flyttet: varselet ditt kl. $tijd er avlyst.";
  @override
  String get pHerinneringMislukt =>
      "Påminnelsen kunne ikke settes. Prøv igjen.";
  @override
  String get pHeroAllesGeregeld =>
      "Alt er ordnet for i dag.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Minn meg på det i morgen kl. $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Du får et varsel i morgen kl. $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: for langt fram for timeren din – still inn i morgen fra kl. $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "Det sluttidspunktet er allerede passert i dag. Velg et senere tidspunkt.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Med $scheme er strømmen du sender ut, omtrent like mye verdt som strømmen du bruker selv. Tidspunktet betyr da mest for sola, ikke for økonomien din. Soltidene blir stående.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Med $scheme får du en fast pris for strømmen du selger, som er høyere enn prisen på strøm fra nettet. Å bruke den selv gir da ingen penger, helt til ordningen slutter.";
  @override
  String get terugleverenLevertNiets =>
      "Her får du ingenting for strøm du sender ut på nettet. Hver kWh du bruker selv, sparer hele strømprisen.";
  @override
  String get terugleverenMinder =>
      "Her får du mindre for strøm du selger enn strøm fra nettet koster. Det lønner seg altså å bruke den selv.";
  @override
  String get terugkoopEigen =>
      "Her står betalingen for strøm du sender ut på nettet, i din egen avtale med strømleverandøren. Fyll den inn ved prisene dine ($instellingen → $stroomEnPrijs), så viser appen hva det gir å bruke strømmen selv.";
  @override
  String get regelPiekNetbedrijf =>
      "En del av nettleien din avhenger av hvor mye strøm du bruker samtidig. Nettselskapet ditt bestemmer hvordan det måles. Mange store apparater samtidig gjør den som regel dyrere.";
  @override
  String get regelPiekBlokken =>
      "En del av nettleien din avhenger av den avtalte effekten din per tidsblokk. Den er gjennomsnittet av de fem høyeste kvarterene dine per tidsblokk, målt fra oktober til september. Går du over, betaler du ekstra for overskridelsen. Mange store apparater samtidig gjør den dyrere. Du kan be nettselskapet ditt om å endre den avtalte effekten.";
  @override
  String get piekNotitieAlgemeen =>
      "Etter hverandre, ikke samtidig: da holder du det høyeste forbruket lavt, og dermed en del av nettleien.";
  const StringsNb();

  static const _maaneder = [
    'januar', 'februar', 'mars', 'april', 'mai', 'juni', 'juli',
    'august', 'september', 'oktober', 'november', 'desember'
  ];

  String _dager(int n) => _plural(n, one: '$n dag', other: '$n dager');
  String _paneler(int n) => _plural(n, one: 'panel', other: 'paneler');

  @override
  String get zonnig => 'Solrik dag';
  @override
  String get wisselend => 'Delvis sol';
  @override
  String get weinigZon => 'Bare litt sol';

  @override
  String get vandaag => 'I dag';
  @override
  String get morgen => 'I morgen';
  @override
  String get besteMoment => 'Sol på panelene dine';

  @override
  String get deelKnop => 'Del med husstanden';
  @override
  String get deelOnderwerp => 'Solplan fra SunMoment';
  @override
  String get deelVoet => 'Anslag ut fra værvarselet, via SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${sunny ? 'Solrikt' : 'Delvis sol'} ${isToday ? 'i dag' : 'i morgen'}, '
      'beste tid $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: slå på nå, ferdig rundt kl. $klaar.'
      : '$naam: start kl. $start, ferdig rundt kl. $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      'Ingen god tid for store apparater ${isToday ? 'i dag' : 'i morgen'}.';
  @override
  String get geenVerwachting =>
      'Det finnes ikke noe værvarsel for denne dagen ennå. Sjekk igjen senere.';
  @override
  // Neutral on purpose: in winter a sunnier day may not come for weeks.
  String get bewaarDeWas =>
      'Kan det ikke vente? Da blir det mest strøm fra nettet. Velg helst eco-programmet: det bruker mindre strøm.';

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
  String get komendeDagen => 'De neste dagene';
  @override
  String get besteLabel => 'best';
  @override
  String get weekOnzeker => 'Jo lenger fram, jo mer usikkert.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Vent med klesvasken til ${isTomorrow ? 'i morgen' : weekdagLang(weekday)}: '
      'da er det mer sol, rundt $venster '
      '(${onzeker ? 'fortsatt usikkert' : 'anslag'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      'Det blir trolig ikke tydelig mer sol '
      '${isToday ? 'de neste dagene' : 'etter i morgen'}. Kan ikke vasken '
      'vente, er ${isToday ? 'i dag' : 'i morgen'} rundt $venster din '
      'beste sjanse (delvis egen solstrøm).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Vent med vasken til ${weekdagLang(weekday)}${onzeker ? ' (fortsatt usikkert)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Beste sjanse: $venster';
  @override
  String get kanaalWeek => 'Beste vaskedag (vinter)';
  @override
  String get kanaalWeekUitleg =>
      'Søndag kveld: ukens beste vaskedag, i det mørke halvåret';
  @override
  String weekTitel(int weekday) =>
      'Beste vaskedag: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Mest sol rundt $venster. Fortsatt usikkert: sjekk appen den morgenen.';
  @override
  String get weerdata =>
      'Værdata: Deutscher Wetterdienst (DWD), den globale ICON-modellen, lisens CC BY 4.0, gjort om til egne værfiler av SunMoment (Bunny.net). På Android noen ganger som reserve via Bright Sky. For en del steder også DMI (HARMONIE DINI) og ECMWF (IFS open data), lisens CC BY 4.0, og i USA NOAA (HRRR). Regnet om til solstrøm av SunMoment. Typisk solår per sted: PVGIS, © Den europeiske union.';
  @override
  String get opnieuw => 'Prøv igjen';
  @override
  String get brandveilig =>
      'For sikkerhets skyld: la helst ikke apparater gå mens du sover eller ikke er hjemme. Bruk bare timeren hvis det er trygt for apparatet ditt. Sørg for å ha en røykvarsler som virker.';
  @override
  String get teZonnig => 'Varslet for mye sol';
  @override
  String get klopte => 'Stemte bra';
  @override
  String get teSomber => 'Varslet for lite sol';
  @override
  String get bedanktKalibratie => 'Takk. Prognosen tilpasser seg.';
  @override
  String get batterijNotitie =>
      'Med et hjemmebatteri betyr tidspunktet mindre: batteriet ditt lagrer allerede overskuddet.';
  @override
  String get stekkerbatterijNotitie =>
      'Med et plug-in-batteri kan tidspunktet fortsatt lønne seg: mens de varmer opp, bruker vaskemaskin og oppvaskmaskin langt mer enn batteriet leverer.';
  @override
  String get capaciteitNotitie =>
      'Ett om gangen, ikke samtidig: da holder du effekttoppen din for kapasitetstariffen i Flandern lav.';
  @override
  String get piekNotitie =>
      'Etter hverandre, ikke samtidig: da holder du den høyeste toppen i måneden lav.';
  @override
  String verouderdeData(String tijd) =>
      'Ingen forbindelse – dette er værvarselet fra $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Ikke noe nytt værvarsel ennå – dette er værvarselet fra $tijd.';
  @override
  String get taalEnWeergave => 'Språk og utseende';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Én retning kan ha høyst $max paneler. Fjern først paneler fra takflatene.';
  @override
  String get taalMeertalig => 'Språk / Language';
  @override
  String get waarPanelen => 'Hvor sitter panelene dine?';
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
  String get geenAutoBoiler => 'Ingen elbil eller varmtvannsbereder';
  @override
  String get omvormerVraag => 'Effekten på vekselretteren din';
  @override
  String get omvormerUitleg => 'Hvor mange watt kan settet ditt levere? Det '
      'står på vekselretteren eller i bruksanvisningen.';
  @override
  String get grpApp => 'App';
  @override
  String panelenAantal(int n) => '$n ${_paneler(n)}';
  @override
  String get timerBereikHint => 'Se hvor høyt tallet går, f.eks. 24 t.';
  @override
  String get checkGeplandUit =>
      'Ikke noe morgenvarsel planlagt: det er slått av. Slå det på under '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Ikke noe morgenvarsel planlagt: telefonen din er i en annen tidssone '
      'enn panelene dine.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Sist oppdatert automatisk: $tijd. Det er for lenge siden: '
      'Android hindrer appen i å kjøre i bakgrunnen.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: timer stilt inn';
  @override
  String get alleenStekker => 'Bare plug-in-solceller';
  @override
  String get stekkerStand => 'Hvordan sitter de?';
  @override
  String get dakRechtop => 'Loddrett (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Senere: $naam kl. $tijd';
  @override
  String get heroAllesAan => 'Alt er startet. Resten går av seg selv.';
  @override
  String get statusStraks => 'Senere';
  @override
  String get statusVoorbij => 'Forbi';
  @override
  String boilerKlok(String from, String to) =>
      'Varmtvann: still tidsuret på $from⁠–⁠$to. Det gjelder for de neste ukene.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Varmtvann: still tidsuret på $from⁠–⁠$to nå.'
      '${clockChanged ? ' Klokka er stilt om én time.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Gjort';
  @override
  String get boilerKlokSeizoen =>
      'Varmtvann: for lite sol disse ukene. La det varme opp om natten.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Nok sol i dag.' : 'Nok sol i morgen.';
  @override
  String boilerKlokDeels({required bool today}) =>
      'Delvis sol til berederen ${today ? 'i dag' : 'i morgen'}: resten kommer fra nettet.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      'Lite sol igjen til berederen ${today ? 'i dag' : 'i morgen'}: den varmer opp med strøm fra nettet.';
  @override
  String stapVan(int n, int total) => 'Trinn $n av $total';
  @override
  String besparingKop(String amount) => 'Ca. $amount i året';
  @override
  String get besparingModelKort =>
      'Fra 2027, hvis vaskemaskin, oppvaskmaskin og tørketrommel går på '
      'egen solstrøm (gjennomsnittlig husstand).';
  @override
  String get besparingModelExtra =>
      'Med elektrisk varmtvannsbereder eller elbil kan det bli '
      '40⁠–⁠370 € i året.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Vaskemaskin, oppvaskmaskin og tørketrommel kan til sammen flytte ca. '
      '$kwh kWh i året til de solrike timene. En kWh du '
      'bruker selv, er ca. $gap mer verdt enn en du selger.';
  @override
  String get besparingAlgemeenExtra =>
      'Med elektrisk varmtvannsbereder eller elbil kan det bli mye mer.';
  @override
  String get wattPerPaneelKort =>
      'Watt per panel (står i tilbudet ditt, f.eks. 430)';
  @override
  String get codeGekopieerd => 'Koden er kopiert.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "Widgeten hører til fullversjonen.";
  @override
  String get beurtenVolledig =>
      "Å telle kjøringene dine hører til fullversjonen.";
  @override
  String get autoBoilerVolledig =>
      "Bil og varmtvann hører til fullversjonen.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Prøveperioden slutter: $dag kl. $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Etter det stopper varslene.";
  @override
  String get meldingenVolledig => 'Varsler er en del av fullversjonen.';
  @override
  String panelenNaar(bool north) => north
      ? 'Panelene vender nå mot nord, slik det er vanlig her.'
      : 'Panelene vender nå mot sør, slik det er vanlig her.';
  @override
  String avondmeldingAan(String hhmm) =>
      'Kveldsvarselet er nå slått på ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'i går kl. $tijd';

  @override
  String get wasmachine => 'Vaskemaskin';
  @override
  String get vaatwasser => 'Oppvaskmaskin';
  @override
  String get wasdroger => 'Tørketrommel';

  @override
  String eindtijd(String tijd) => 'Still sluttiden på $tijd';
  @override
  String startOm(String tijd) => 'Start kl. $tijd';
  @override
  String get momentVoorbij =>
      'For sent for en hel kjøring på solstrøm.';
  @override
  String get zetNuAan => 'Slå på nå';
  @override
  String get geenApparaten =>
      'Velg under $instellingen → $grpApparaten hvilke apparater som skal planlegges.';
  @override
  String get drogerNaThuiskomst =>
      'Vi planlegger tørketrommelen bare når noen er hjemme, og ifølge innstillingene dine er ingen hjemme i dagens mest solrike timer.';
  @override
  String get alleenAlsThuis =>
      'Vi planlegger disse apparatene bare når noen er hjemme, og ifølge innstillingene dine er ingen hjemme i dagens mest solrike timer.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Fortsatt for langt fram for timeren din. Still den i morgen fra kl. $tijd.'
      : 'Fortsatt for langt fram for timeren din. Still den fra kl. $tijd.';
  @override
  String get timerMorgenochtend =>
      'Fortsatt for langt fram for timeren din. Still den i morgen tidlig.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (h == 0) return 'en halvtime';
    if (m == 0) return _plural(h, one: '$h\u00A0time', other: '$h\u00A0timer');
    return '$h,5\u00A0timer';
  }

  @override
  String urenKort(int h) => '$h t';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Det beste tidspunktet for apparatene dine';
  @override
  String get welkomUitleg =>
      "Om morgenen forteller appen deg hvor mange timer du skal stille timeren på. Har du solcellepaneler, går apparatet ditt da på egen sol en solrik dag: strøm fra dine egne paneler. Har du billige timer, viser appen deg dem.";
  @override
  String get welkomAutoBoiler => "Det virker også for elbilen og varmtvannet ditt.";
  @override
  String get besparingModel =>
      'Fra 2027 sparer en gjennomsnittlig husstand med solceller anslagsvis '
      '10⁠–⁠70 € i året ved å kjøre vaskemaskin, '
      'oppvaskmaskin og tørketrommel på egen solstrøm. Med elektrisk '
      'varmtvannsbereder eller elbil kan det bli 40⁠–⁠370 € i året.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Vaskemaskin, oppvaskmaskin og tørketrommel kan til sammen flytte ca. '
      '50⁠–⁠220 kWh i året til de solrike timene. En kWh du '
      'bruker selv, er ca. $gap mer verdt enn en du selger. Det er ca. '
      '$perYear i året. Med elektrisk varmtvannsbereder eller elbil kan det '
      'bli mye mer.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    Currency.eur => '$amount €',
    Currency.chf => 'CHF $amount',
    Currency.gbp => '£$amount',
    Currency.dkk => '$amount DKK',
  };
  // Core batch (P064-0): the own currency as Norwegian writes it,
  // "0,80 kr", not with its code in front as a foreign one ("NOK 0,80").
  @override
  String moneyIso(String iso, String amount) => iso == 'NOK'
      ? '${groupThousands(amount)}\u00A0kr'
      : super.moneyIso(iso, amount);
  @override
  String get besparingZonderBedrag =>
      'Vaskemaskin, oppvaskmaskin og tørketrommel kan til sammen flytte ca. '
      '50⁠–⁠220 kWh i året til de solrike timene. Hva det '
      'sparer, avhenger av forskjellen mellom strømprisen din og det du får '
      'for strøm du selger.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Med $scheme blir strømmen du selger, trukket fra strømmen du kjøper. '
      'Å kjøre på sola sparer da bare litt på regningen, helt til ordningen '
      'opphører.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Har du fortsatt den gamle ordningen ($scheme)?';
  @override
  String get oudeRegelingUitleg =>
      'Den er stengt for nye anlegg. Slå på dette hvis anlegget ditt fortsatt er med i den: da regner appen med den.';
  @override
  String get oudeRegelingAlleenGeld =>
      'På: appen gir ikke lenger pengeråd, for med denne ordningen endrer tidspunktet lite på regningen. Soltimene blir.';
  @override
  String get land => 'Land';
  @override
  String get plaats => 'Sted';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Nederland',
    Country.be => 'Belgia',
    Country.de => 'Tyskland',
    Country.at => 'Østerrike',
    Country.ch => 'Sveits',
    Country.li => 'Liechtenstein',
    Country.lu => 'Luxembourg',
    Country.gb => 'Storbritannia',
    Country.fr => 'Frankrike',
    Country.dk => 'Danmark',
    Country.world => 'Annet land',
  };

  @override
  String get stap1Titel => 'Hvor er solcellene dine?';
  @override
  String get stap1Uitleg => "For været og strømprisene der du bor. Ingen adresse, ingen GPS: Et sted i nærheten er nok.";
  @override
  String get weerdataKort =>
      'Vær: DWD (CC BY 4.0), regnet om til solstrøm av SunMoment.';
  @override
  String get opbrengstLink =>
      'Stemmer anslaget? Skriv inn gårsdagens produksjon';
  @override
  String get ritmeVraag => 'Hvor ofte vil du ha et varsel?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => '${approxStart('2 ganger')} i uka',
        NudgeRhythm.some => '${approxStart('3 ganger')} i uka',
        NudgeRhythm.every => 'Hver solrik dag',
      };
  @override
  String get ritmeUitleg =>
      'Appen velger de mest solrike av de kommende dagene. Ett varsel gjelder alle apparatene dine.';
  @override
  String get meldingSub => 'På de mest solrike dagene.';
  @override
  String startRond(String tijd) => 'Starter rundt kl. $tijd';
  @override
  String get thuiskomVraag => 'Når kommer noen vanligvis hjem?';
  @override
  String get thuiskomWisselt => 'Det varierer';
  @override
  String get thuiskomAnderUur => 'Annet tidspunkt…';
  @override
  String get thuiskomUitleg =>
      'Da er vasken ferdig når du kommer hjem, fortsatt i sola. Tørketrommelen går først når noen er hjemme.';
  @override
  String proefNog(int days) => 'Prøveperiode: ${_dager(days)} igjen';
  @override
  String proefEindigtOm(String tijd) =>
      "Prøveperiode: slutter i dag kl. $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Prøveperiode: slutter i morgen kl. $tijd";
  @override
  String get proefVoorbijTitel => 'Prøveperioden din er over';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Kjøp' : 'Kjøp for $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Har du kjøpt før? Gjenopprett kjøpet.";
  @override
  String get gekocht => 'Kjøpt. Takk for støtten.';
  @override
  String get koopMislukt => 'Kjøpet mislyktes. Prøv igjen senere.';
  @override
  String get koopWacht =>
      'Betalingen din behandles fortsatt. Det kan ta litt tid.';
  @override
  String get winkelWeg =>
      'Får ikke kontakt med Play Butikk akkurat nå. Åpne Play Butikk, sjekk at du er logget inn, og prøv igjen.';
  @override
  String get geenAankoop => "Fant ikke noe kjøp på denne Google-kontoen. Kjøpte du med en annen konto? Velg den kontoen i Play Butikk, og trykk igjen.";
  @override
  String get huisTitel => 'Husstand';
  @override
  String get huisUitleg =>
      'Koble sammen telefonene i hjemmet ditt. Da teller ukekortet kjøringene på egen sol til alle, og du ser hva andre allerede har startet. Alt er kryptert; vi kan ikke lese det.';
  @override
  String get huisStart => 'Vis koden min';
  @override
  String get huisCodeUitleg =>
      'Send denne koden til den andre i husstanden, som skriver den inn under Innstillinger → App → Husstand → «Jeg har en kode». Ikke del den med andre: den som har koden, kan se stedet og innstillingene dine og endre det dere deler.';
  @override
  String get huisCodeDelen => 'Del koden';
  @override
  String get huisHebCode => 'Jeg har en kode';
  @override
  String get huisCodeVeld => 'Kode fra husstanden din';
  @override
  String get huisCodeFout =>
      'Koden stemmer ikke. Trykk på «$huisScan» og rett kameraet mot QR-koden på den andre telefonen, eller kopier hele koden og trykk på «$huisPlakken».';
  @override
  String get huisCodeEigen =>
      'Dette er koden til denne telefonen. Skriv inn koden fra den andre telefonen.';
  @override
  String get huisKoppelenMislukt =>
      'Tilkoblingen mislyktes. Sjekk internettforbindelsen og prøv igjen.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Det er ingen husstandskode på utklippstavlen. Kopier hele koden og lim inn på nytt.';
  @override
  String get huisBezigBijwerken =>
      'Oppdaterer…';
  @override
  String get huisPlakken => 'Lim inn';
  @override
  String get huisKoppelen => 'Koble til';
  @override
  String get huisWelGekoppeld => 'Tilkoblet.';
  @override
  String get huisOntkoppelen => 'Koble fra';
  @override
  String get huisOntkoppelenVraag =>
      'Koble fra? De andre i husstanden ser da ikke lenger kjøringene dine. Det som allerede har kommet inn, blir værende.';
  @override
  String get huisNietGekoppeld => 'Ikke tilkoblet';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: tilkoblingskode';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Ikke tilkoblet ennå. Del koden med den andre telefonen.'
      : 'Koblet til $others ${_plural(others, one: 'annen telefon', other: 'andre telefoner')}';
  @override
  String huisLaatst(String when) => 'Sist oppdatert: $when';
  @override
  String huisBericht(String code) =>
      'Koble din SunMoment til min: $instellingen → $grpApp → $huisTitel → «$huisHebCode». Ikke del koden med andre.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Sammen $runs× på egen solstrøm denne uka';
  @override
  String get widgetProefVoorbij => 'Prøveperioden er over · åpne SunMoment';
  @override
  String get volledigTitel => 'SunMoment fullversjon';
  @override
  String get eenmalig => 'Betal én gang, ikke noe abonnement.';
  @override
  String get geenPlaatsGevonden =>
      'Fant ikke stedet. Prøv en større by i nærheten.';
  @override
  String get schattingBewolking =>
      'Her måler ikke værkilden vår sollys. Vi anslår sola ut fra skydekket. Det er mindre nøyaktig.';
  @override
  String get aantalPanelen => 'Antall paneler';
  @override
  String get richting => 'Hvilken vei vender panelene?';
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
    'Sørøst',
    'Sør',
    'Sørvest',
    'Vest',
    'Nordvest',
  ];
  @override
  String get tweedeKant => 'Hvilken vei vender den andre siden?';
  @override
  String get meerDakvlakken => 'Paneler i mer enn én retning';
  @override
  String get meerDakvlakkenUitleg =>
      'For eksempel øst og vest, eller et flatt og et skrått tak.';
  @override
  String dakvlak(int n) => 'Takflate $n';
  @override
  String get dakvlakToevoegen => 'Legg til del';
  @override
  String get dakvlakWeghalen => 'Fjern del';
  @override
  String get weergave => 'Utseende';
  @override
  String get themaSysteem => 'Som på telefonen';
  @override
  String get themaLicht => 'Lyst';
  @override
  String get themaDonker => 'Mørkt';
  @override
  String get verdelingVraag => 'Hvor mange paneler er det på hver side?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 ${_paneler(n1)} · $kant2: $n2 ${_paneler(n2)}';
  @override
  String get soortDak => 'Taktype';
  @override
  String get dakSchuin => 'Skrått (${approx('35°')})';
  @override
  String get dakPlat => 'Flatt (${approx('12°')})';
  @override
  String get dakSteil => 'Bratt (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Fyller du inn dette, regner appen mer nøyaktig for panelene dine. Hvor mange kWh produserte de i fjor? Det står i appen til vekselretteren din.';
  @override
  String get jaarOpbrengstKort => 'Produksjon i fjor (valgfritt)';
  @override
  String get jaarOpbrengstFout => 'Skriv hele tallet, for eksempel 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Det tallet er uvanlig for disse panelene. Sjekk antall nuller.';
  @override
  String get batterijVraag => 'Har du et batteri til solstrømmen din?';
  @override
  String get batterijNee => 'Nei';
  @override
  String get batterijThuis => 'Hjemmebatteri';
  @override
  String get batterijStekker => 'Plug-in-batteri';
  @override
  String get batterijStekkerUitleg => 'Har du begge? Velg da begge.';
  @override
  String get stap3Titel => 'Hvilke apparater skal gå på solstrøm?';
  @override
  String get timerVraag => 'Hva slags timer har vaskemaskinen din?';
  @override
  String get timerVraagVaatwasser => 'Hva slags timer har oppvaskmaskinen din?';
  @override
  String get zelfdeTimerVaatwasser =>
      'Oppvaskmaskinen har samme timer som vaskemaskinen';
  @override
  String get timerVraagDroger => 'Hva slags timer har tørketrommelen din?';
  @override
  String get zelfdeTimerDroger =>
      'Tørketrommelen har samme timer som vaskemaskinen';
  @override
  String get eigenApparaatToevoegen => 'Legg til eget apparat';
  @override
  String get eigenApparaatAanpassen => 'Ditt eget apparat';
  @override
  String get eigenVoorbeelden => 'Raskt valg:';
  @override
  String get eigenNaam => 'Navn';
  @override
  String get eigenNaamHint => 'F.eks. bakemaskin';
  @override
  String get eigenVermogen => 'Hvor mange watt? Se merkelappen på apparatet.';
  @override
  String get eigenDuur => 'Hvor lenge går det?';
  @override
  String get eigenPiekDuur => 'Hvor lenge varer den tunge delen?';
  @override
  String get eigenPiekVraag => 'Når bruker det mest strøm?';
  @override
  String get eigenPiekGelijk => 'Omtrent det samme hele tiden';
  @override
  String get eigenPiekBegin => 'Mest i starten (oppvarming)';
  @override
  String get eigenTimerVraag => 'Hva slags timer har det?';
  @override
  String get eigenWegVraag => 'Kan det gå når ingen er hjemme?';
  @override
  String get eigenNietVoor =>
      'Ikke for varmeovn, kokeplate, frityrkoker eller strykejern: de skal ikke stå på uten at noen er til stede.';
  @override
  String get weghalen => 'Fjern';
  @override
  String get wijzigingenBewaren => 'Lagre endringene?';
  @override
  String get weggooien => 'Forkast';
  @override
  String get voorbeeldEbike => 'Elsykkelbatteri';
  @override
  String get voorbeeldOntvochtiger => 'Avfukter';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000} ${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0time', other: '$h\u00A0timer');
    final ms = _plural(m, one: '$m\u00A0minutt', other: '$m\u00A0minutter');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs og $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m min';
    return m == 0 ? '$h t' : '$h t $m min';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Ferdig om … t';
  @override
  String get timerStartOver => 'Start om … t';
  @override
  String get timerEindtijd => clockTexts('Sluttid (f.eks. ferdig kl. 14:00)');
  @override
  String get timerGeen => 'Ingen timer';
  @override
  String get timerBereik => 'Hvor langt fram kan timeren din stilles?';
  @override
  String get thuisVraag =>
      'Er det vanligvis noen hjemme på dagtid som kan slå på apparatene?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Ja: appen velger dagens mest solrike tid for hvert apparat. Du '
          'slår det på selv eller bruker timeren. Tørketrommelen kan også '
          'gå på dagtid.'
      : 'Nei: vaskemaskinen og oppvaskmaskinen får en timerinnstilling, så de '
          'går i sola mens du er ute. Tørketrommelen venter til du er '
          'hjemme: det er tryggere å være der mens den går. Med '
          'kveldsvarselet vet du kvelden før hvordan du skal stille timeren.';
  @override
  String get infoStekkerTitel => 'Hva er plug-in-solceller?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Plug-in-solceller er noen få paneler med sin egen lille vekselretter, '
      'for eksempel på balkongen. ${general ? 'Hvor mange watt som er tillatt, varierer fra land til land.' : 'Til sammen kan de levere høyst $watts watt.'}\n\n'
      'Velg under «$omvormerVraag» hvor mange watt settet ditt kan levere. '
      'Har du også paneler på taket? Da gjelder det bare plug-in-solcellene, '
      'ikke taket ditt.';
  @override
  String get infoBatterijTitel => 'Hjemmebatteri eller plug-in-batteri?';
  @override
  String get infoBatterij =>
      'Hjemmebatteri: et stort batteri (ofte 5 til 15 kWh) som en '
      'installatør kobler til fast. Det lagrer mye av solstrømmen din i løpet '
      'av dagen.\n\n'
      'Plug-in-batteri: et mindre batteri (ofte 1 til 3\u00A0kWh) som du selv '
      'setter i en stikkontakt. Det leverer som regel høyst 800 watt. Hvor mange watt som er tillatt, varierer fra land til land.\n\n'
      'Du kan ha begge. Velg da begge.\n\n'
      'Hva betyr det for appen? Med et hjemmebatteri betyr tidspunktet '
      'mindre: batteriet lagrer allerede overskuddet. Med bare et plug-in-'
      'batteri kan tidspunktet fortsatt lønne seg: en vaskemaskin bruker ca. '
      '2 000 watt mens den varmer opp, langt mer enn batteriet leverer.\n\n'
      'Strømbrudd? Et batteri holder bare strømmen i hjemmet ditt hvis det er installert med nødstrøm. Spør installatøren din.';
  @override
  String get infoThuisTitel => 'Hvorfor dette spørsmålet?';
  @override
  String get infoThuis =>
      'Svaret ditt endrer planen slik:\n\n'
      '• Ja: appen velger den mest solrike tiden for hvert apparat. Du slår '
      'det på selv eller bruker timeren.\n\n'
      '• Nei: vaskemaskinen og oppvaskmaskinen får en timerinnstilling, så de '
      'går i sola mens du er ute. Appen planlegger tørketrommelen bare til '
      'når du er hjemme: det er tryggere å være der. Med kveldsvarselet vet '
      'du kvelden før hvordan du skal stille timeren.\n\n'
      '• I løpet av dagen bruker også kjøleskapet, ruteren og andre apparater solstrøm. '
      'Da blir det mindre igjen til vaskemaskinen. '
      'Når noen er hjemme, er dette forbruket høyere: appen regner med rundt 400\u00A0watt, ellers 250\u00A0watt. '
      'Derfor planlegger appen da litt mer forsiktig.';
  @override
  String get auto2Vraag => "Lader du også en bil nummer to hjemme?";
  @override
  String get auto2ThuisVraag => "Når står bil nummer to hjemme på dagtid?";
  @override
  String get auto2Uitleg =>
      "Bil nummer to får sola som er igjen mens den første lader. De billige timene og varselet gjelder den første bilen.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Bil nummer to: still ladestrømmen på $amps\u00A0A, fra kl. $from til $to. Ca. $kwh\u00A0kWh fra taket ditt.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Bil nummer to: står den hjemme likevel? Da fra $from til $to med $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Bil nummer to: i dag er det for lite sol igjen etter den første bilen."
      : "Bil nummer to: i morgen er det for lite sol igjen etter den første bilen.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Bil: still ladeboksen eller bilappen på $amps A (ladestrøm), fra kl. $from til $to. Ca. $kwh\u00A0kWh fra taket ditt.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? 'Bil og varmtvann' : (car ? 'Elbil' : 'Varmtvann');
  @override
  String get autoNiet =>
      'Bil: det er ikke nok sol igjen i dag. Lad når det passer deg.';
  @override
  String get autoVoorbij =>
      'Bil: sola er ferdig for i dag. Lad når det passer deg.';
  @override
  String get boilerVoet =>
      "For lite varmtvann om vinteren? Legg til en ekstra blokk om natten. Still ikke berederen under 60 °C.";
  @override
  String get autoVraag => 'Lader du en elbil hjemme?';
  @override
  String get autoGeen => 'Nei';
  @override
  String get auto1Fase => 'Ja, vanlig strøm (1\u00A0fase)';
  @override
  String get auto3Fasen => 'Ja, trefase (3\u00A0faser)';
  @override
  String get ampVraag =>
      "Med hvor mange ampere per fase lader bilen din? Velg det laveste av bil og ladeboks.";
  @override
  String get boilerVraag =>
      'Har du en varmtvannsbereder med tidsur eller en varmepumpe med varmtvannstank?';
  @override
  String get boilerGeen =>
      "Nei, eller vet ikke";
  @override
  String get boilerElektrisch => 'Elektrisk bereder';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Solfanger-bereder med elkolbe';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Varmepumpe (varmtvann) med eget tidsprogram";
  @override
  String get ja => 'Ja';
  @override
  String get nee => 'Nei';
  @override
  String get meldingKnop => 'Varsle meg på solrike dager';
  @override
  String get zonderMelding => 'Vis planen min';
  @override
  String get verder => 'Neste';
  @override
  String get terug => 'Tilbake';
  @override
  String get klaar => 'Ferdig';

  @override
  String get instellingen => 'Innstillinger';
  @override
  String get meldingen => 'Varsler';
  @override
  String get ochtendmelding => 'Morgenvarsel';
  @override
  String get tijdOchtendmelding => 'Tidspunkt for morgenvarselet';
  @override
  String get tijdAvondmelding => 'Tidspunkt for kveldsvarselet';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Velg et tidspunkt fra kl. 16:00. Det forsvinner ved midnatt; planen står da i appen.');
  @override
  String get avondmelding => 'Kveldsvarsel: plan for i morgen';
  @override
  String get privacyBronnen => 'Personvern og kilder';
  @override
  String get privacyTekst =>
      'Du trenger ingen konto. Appen sender oss ingen opplysninger om deg som vi kan lese. Vi kan bare lese en tilbakemelding som du selv sender.\n\nFor været spør telefonen din selv om et værvarsel (data fra værtjenester som den tyske DWD). Værvarselet gjelder ditt eget sted, og appen kobler det sammen med dine egne solcellepaneler, taket ditt og apparatene dine. I alle land spør appen først våre egne værfiler hos Bunny.net (et europeisk selskap). For å holde stedet ditt privat henter telefonen din der været for et stort område. Fra det velger telefonen selv værvarselet for ditt eget sted, en rute på ca. 10 km. Slik får ingen vite det nøyaktige stedet ditt, og værvarselet er likevel lokalt. Lykkes det ikke med værfilene våre, spør en Android-telefon Bright Sky. Appen sender da stedet ditt, avrundet til et område på ca. 10 km. Som ved enhver forespørsel på internett ser værtjenesten appen spør, IP-adressen din.\n\nPå en iPhone eller iPad spør appen bare våre egne værfiler hos Bunny.net om været, i alle land.\n\nUten kobling blir alle innstillingene dine på telefonen din. Kobler du sammen husstanden din, går dine egne kjøringer kryptert via det lille skriptet vårt hos Bunny.net; vi kan ikke lese dem. Kobler du sammen husstanden din, går også innstillingene for hjemmet ditt kryptert med (som stedet, taket, apparatene og avtalen din), slik at noen i husstanden kan ta dem over med én knapp. Vi kan ikke lese dem. I tillegg følger det med hvilket apparat du i dag har merket som «Allerede gjort». Det teller aldri som en besparelse.\n\nMed en dynamisk strømavtale henter telefonen også prisfilen for prisområdet ditt hos Bunny.net. I Australia (unntatt Western Australia og Northern Territory) er det filen for NEM-regionen din. Velger du nettselskap i Danmark, henter den også tariffilen deres. Stedet ditt sendes ikke med. Ved hver forespørsel, også på Android, ser tjenesten IP-adressen din, som ved ethvert nettsted.';
  @override
  String get privacyTekstKoppelen =>
      "Kobler du til en måler, vekselretter eller et batteri, leser telefonen din den av bare mens appen er åpen: som regel direkte på ditt eget wifi, for noen få merker via produsentens tjeneste med en nøkkel du lager der selv. Den nøkkelen går bare til den produsenten, ikke til oss. Kobler du også til husstanden din, sendes enhetens adresse (uten nøkkel) og målingene kryptert med.";
  @override
  String get privacyVerklaring => 'Hele personvernerklæringen';
  @override
  String get ossLicenties => 'Lisenser for åpen kildekode';
  @override
  String get weerdataLicentie => 'Lisens for værdata (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Varsler er slått av for SunMoment. Slå dem på i appinnstillingene.';

  @override
  String klaarRond(String tijd) =>
      'ferdig rundt kl. $tijd, når du kommer hjem';

  @override
  String get gedaan => 'Startet';
  @override
  String get widgetMeerApparaten => 'Flere apparater';
  @override
  String mijlpaal(int n) => 'Milepæl: din $n. gang på egen solstrøm.';
  @override
  String zonweek(int n) => n == 0
      ? 'Ikke på egen solstrøm ennå denne uka'
      : '$n× på egen solstrøm denne uka';
  @override
  String get huisVol =>
      'Denne husstanden er full: det er plass til 8 telefoner. Gamle telefoner som ikke ble koblet fra, teller fortsatt i 90 dager. Vil du ikke vente? Trykk på «$huisNieuweCode», og send den nye koden til de andre i husstanden.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Kan du ikke betale akkurat nå? Bruk SunMoment gratis.";
  @override
  String get gratisVragenTitel =>
      "Bruk SunMoment gratis";
  @override
  String get gratisVragenUitleg =>
      "Alle fortjener å bruke sin egen sol eller billige timer smart, også når pengene er knappe en stund. Hver kWh egen solstrøm du bruker selv, trenger du ikke hente fra strømnettet. Derfor kan du også bruke SunMoment gratis. Du får alt på denne telefonen, uten spørsmål.";
  @override
  String get gratisVragenUitleg2 =>
      "Får du bedre råd senere? Da kan du alltid kjøpe appen eller gi driks ($instellingen → $volledigTitel). Slik hjelper du også andre som ikke har råd.";
  @override
  String get gratisVragenJa =>
      "Bruk gratis";
  @override
  String get gratisGekozen =>
      "Du bruker SunMoment gratis. Fint at du er med.";
  @override
  String get gratisGekozenKort =>
      "Du bruker SunMoment gratis.";
  @override
  String get tochKopen =>
      "Kjøp likevel";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Kan du kjøpe SunMoment nå?";
  @override
  String get gratisVraagTekst =>
      "Du har brukt SunMoment gratis en stund. Kan du betale for den nå? Med ett kjøp hjelper du appen videre, og andre som ikke kan betale. Det er også helt greit å fortsette gratis; da endrer ingenting seg.";
  @override
  String get gratisDoorgaan =>
      "Fortsett gratis";
  @override
  String get nietMeerVragen =>
      "Ikke spør igjen";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Vær: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Vær: KNMI og den tyske værtjenesten (DWD)";
  @override
  String get knmiBron => "Kilde: KNMI, CC BY 4.0, bearbeidet";
  @override
  String bronBewerkt(String bron) =>
      "Kilde: $bron, bearbeidet";
  @override
  String weerKortVan(String namen) => 'Vær: $namen';
  @override
  String get dmiBron => "Kilde: DMI, CC BY 4.0, bearbeidet";
  @override
  String get ecmwfBron =>
      'Denne tjenesten bygger på data og produkter fra European Centre for Medium-Range Weather Forecasts (ECMWF). Kilde: www.ecmwf.int, lisens CC BY 4.0, bearbeidet av SunMoment. ECMWF er ikke ansvarlig for feil eller mangler i dataene, for tilgjengeligheten deres eller for skade som følge av bruken.';
  @override
  String get noaaBron => "Kilde: NOAA (HRRR), bearbeidet";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Velg merket ditt";
  @override
  String get koppelMerkNietInProef =>
      "Dette merket er ikke med i denne prøven. Appen leser det ikke av. Koble det fra her.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment har midlertidig slått av dette merket på avstand. Appen leser ikke denne enheten nå. Så snart merket er på igjen, fortsetter det av seg selv; du trenger ikke gjøre noe.";
  @override
  String get koppelNieuwereVersie =>
      "Disse tilkoblingene kommer fra en nyere versjon av appen. Oppdater appen for å endre dem.";
  @override
  String get koppelModbusWaarschuwing =>
      "Les dette før du slår på Modbus. Modbus har ikke passord. Når det er på, kan alle enheter i hjemmenettet ditt, også en gjests eller en infisert enhet, lese av vekselretteren din og på mange modeller også endre innstillinger. Velg «bare lesing» hvis enheten din har det. Ikke åpne en port til denne enheten i ruteren din. Bruker en ladeboks eller et energistyringssystem allerede Modbus, spør installatøren din først. Slå av Modbus igjen når du ikke bruker koblingen lenger: å koble fra i SunMoment gjør ikke det. I tvil? La det være av; appen virker også uten kobling.";
  @override
  String get koppelModbusZelfAan =>
      "Jeg slår det på selv";
  @override
  String get koppelModbusUit =>
      "Slå av Modbus på enheten din igjen når du ikke bruker det lenger.";
  @override
  String get koppelTesterMededeling =>
      "Du tester en prøveversjon. Dette merket er ikke testet på en ekte enhet ennå. Appen leser bare måleverdier og sender ingen innstillinger. Må du slå på noe på enheten din, les først advarselen ved det trinnet, og slå det av igjen etter testen hvis du ikke vil beholde det. Slå aldri av et passord for denne testen. Går noe galt eller er du i tvil: stopp og send oss en e-post. Det er gratis og frivillig å være med; du kan alltid stoppe.";
  @override
  String get koppelVerslagUitleg =>
      "Med «Send testrapport» sender du dette til Gala Apps: merke, modell, fastvare, port og avrundede måleverdier. Ingen IP-adresse og ikke serienummer. Vi ser også navnet og e-postadressen eller nummeret du sender fra. Vi bruker det til å forbedre koblingen og til å notere at et merke virker på en ekte enhet. Meldingen din sletter vi senest etter 12 måneder; rapporten beholder vi uten navnet og adressen din. Det er frivillig å sende; når du sender, gir du samtykke. Trekke tilbake eller slette: send oss en e-post.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Hva kaller merket ditt det?";
  @override
  String get timerMerkIntro =>
      "Fra bruksanvisninger vi har lest. Trykk på merket ditt.";
  @override
  String timerMerkNaam(String naam) =>
      "I bruksanvisningen heter det «$naam».";
  @override
  String timerMerkKies(String keuze) =>
      "Velg i appen: «$keuze».";
  @override
  String get timerMerkStapHalf =>
      "Denne maskinen stilles i trinn på en halvtime.";
  @override
  String get timerMerkStapUur =>
      "Denne maskinen stilles i trinn på en time.";
  @override
  String timerMerkMax(String uren) =>
      "Du kan stille inn opptil $uren på forhånd.";
  @override
  String timerMerkMin(String uren) =>
      "Korteste tid er $uren.";
  @override
  String get timerMerkBron =>
      "Dette kommer fra merkets bruksanvisning eller hjelpeside. En annen modell kan virke annerledes. Se da i bruksanvisningen til maskinen.";
  @override
  String get timerHulpMerkNiet =>
      "Står ikke merket ditt her? Hvert merke kaller det noe eget. Se i bruksanvisningen til maskinen.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Bare når noen er hjemme";
  @override
  String get thuisAlleenUit =>
      "Den kan gå på timeren når du er borte.";
  @override
  String get thuisAlleenAan =>
      "Da planlegger vi den bare når noen er hjemme. En dag du er borte, venter den til du kommer hjem.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: slå på rett før du går. Sol: ${approxPercent(pct)} (etter hjemkomst ${approxPercent(later)}). Bare hvis det er trygt for dette apparatet.";
  @override
  String zodraThuis(String name) =>
      "$name: slå på så snart du kommer hjem. For hver time senere er det mindre sol.";
  @override
  String get avondMaaktNietUit =>
      "Når du kommer hjem, er sola nesten borte. Da spiller det ingen rolle når du slår på noe.";
  @override
  String get eerderWegHint =>
      "Går du hjemmefra tidligere? La varselet komme tidligere.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: i dag er ingen hjemme på dagtid."
      : "$names: i morgen er ingen hjemme på dagtid.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "I morgen er noen hjemme, og det er meldt sol."
      : "${const ['På mandag', 'På tirsdag', 'På onsdag', 'På torsdag', 'På fredag', 'På lørdag', 'På søndag'][weekday - 1]} er noen hjemme, og det er meldt sol.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "Under «$tegel» står det at noen er hjemme på dagtid på ${const ['mandager', 'tirsdager', 'onsdager', 'torsdager', 'fredager', 'lørdager', 'søndager'][weekday - 1]}.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Er du hjemme i helgene? Still det inn under «$tegel». Da planlegger vi tørketrommelen også de dagene."
      : "Er du hjemme i helgene? Still det inn under «$tegel». Da planlegger vi også det som venter på at noen er hjemme, på de dagene.";
  @override
  String get weekendInstellen => "Still inn helgen";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Plug-in-batteriet ditt er fullt rundt $tijd. Det du slår på etter det, går på sol som ellers ville gått ut på nettet.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Valgt av appen: plug-in-batteriet ditt ${kw == null ? '' : 'lader og leverer opptil $kw kW og '}gir huset strøm når det trengs. Gir det alltid like mye? Da er tidspunktet etter at det er fullt, enda viktigere.";
  @override
  String get accuStekkerGrootteVraag =>
      "Hvor stort er plug-in-batteriet ditt?";
  @override
  String get accuStekkerZonderGrootte =>
      "Uten størrelsen kan ikke appen si når det er fullt. Størrelsen står i batteriets app eller bruksanvisning.";
  @override
  String get accuStekkerHint =>
      "Fyll inn størrelsen, så sier appen når det er fullt.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Regnet uten plug-in-batteriet ditt. Derfor står det ikke noe beløp her. Fyll inn størrelsen under $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Med plug-in-batteriet ditt teller dette som besparelse: det huset henter mindre fra nettet enn med kjøringen på et vanlig tidspunkt (en start mellom $van og $tot). Appen regner det ut per halvtime, med batteriet ditt.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "På solrike dager peker sola di og de billige timene som regel mot samme tid: rundt midt på dagen. Da hjelper denne planen deg også med en dynamisk strømavtale.";
  @override
  String voorproefGeld(String money) =>
      "Med din pris er det verdt ${approx(money)} i året.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Med din pris er det verdt ${approx(money)} i året fra $year.";
  @override
  String get voorproefZonderKosten =>
      "Betaler du gebyr for solgt strøm? Fyll det inn, så regner appen det med.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'På 4 av 5 dager ga solcellene dine høyst ${percent(pct)} mer eller mindre enn ventet. Det bygger på ${_dager(dagen)} du har skrevet inn.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Lader du en elbil hjemme, eller har du en varmtvannsbereder? De bruker mye strøm. Da viser appen også de billigste timene for dem.'
      : boiler
      ? 'Lader du en elbil hjemme, eller har du en varmtvannsbereder? De bruker mye strøm. Da planlegger appen dem også etter sola di.'
      : 'Lader du en elbil hjemme? Da sier appen også når lading er billigst.';
  @override
  String get grootTijdschakelaar =>
      'Du stiller inn tiden én gang. Den passer de neste ukene.';
  @override
  String kanAltijdBij(String group) =>
      'Kan alltid endres under $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Bil: du kan lade fra kl. $from til $to, med $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Dagen din lastes inn…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Dra skjermen ned for å prøve igjen.";
  @override
  String get verouderdOnlineVervolg =>
      "Du trenger ikke gjøre noe: den nye prognosen kommer av seg selv. Inntil da er planen mer usikker.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Innstillingene dine kan ikke leses";
  @override
  String get instellingenOnleesbaarTekst =>
      "Appen kan ikke lese innstillingene dine akkurat nå. Prøv igjen. Virker det ikke? Sett da opp appen på nytt. Du kan også sende oss en rapport.";
  @override
  String get opnieuwInstellen =>
      "Sett opp på nytt";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Korsika er ikke med ennå. Der gjelder andre regler for strøm du leverer tilbake til nettet, enn på det franske fastlandet.';
  @override
  String get tariefBandUitleg =>
      'Appen regner ut besparelsen din med prisen din for de billige timene over, ikke med denne prisen.';
  @override
  String get tariefBandLeeg =>
      'Fyll inn prisen din for de billige og de dyre timene over.';
  @override
  String get tariefUurUitleg =>
      'Hva du i snitt betaler per kWh, med avgifter og mva. Altså ikke bare det som kommer i tillegg til spotprisen.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Til og med $jaar hadde du fortsatt nettomåling. Det du gjorde da, teller bare med for gebyret for salg."
      : "Til og med $jaar hadde du fortsatt nettomåling. Det du gjorde da, teller ikke med i penger.";
  @override
  String get koopPuntAuto => "Lading av bilen i de billige timene";
  @override
  String get koopPuntKlein => "Når solstrømmen din er nok til lading og små apparater";
  @override
  String get proefNietGestartKort => "Prøveperioden har ikke startet";
  @override
  String get proefWachtGoedkeuring =>
      "Den gratis prøveperioden venter fortsatt på godkjenning. Er dette kontoen til et barn? Da må en forelder først si ja på sin egen enhet. Du betaler ingenting for den.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "Spotprisen er under null ${isToday ? "i dag" : "i morgen"} fra $van til $tot. Likevel er et annet tidspunkt billigere, fordi nettleien er høyere i de timene.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "Spotprisen er under null nå, til $tot. Likevel er et annet tidspunkt billigere, fordi nettleien er høyere i de timene.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "I Tyskland er spotprisen under null ${isToday ? "i dag" : "i morgen"} $uren.";
  @override
  String get deMeestalNl => "I Nederland er den som regel også det.";
  @override
  String get deMeestalBe => "I Belgia er den som regel også det.";
  @override
  String get deAdviesDynamisch =>
      "Med den dynamiske strømavtalen din er det bedre å ikke levere strøm til nettet da. Slå om nødvendig av vekselretteren i appen til vekselretteren. Bruk store apparater i de timene.";
  @override
  String get deAdviesVast =>
      "Med fastpris eller nettomåling trenger du ikke gjøre noe. Bruk bare din egen solstrøm.";
  @override
  String deGoedkoopst(String uren) =>
      "Etter den tyske prisen er de tre billigste timene $uren. De er som regel også de billigste for deg.";
  @override
  String get deBron =>
      "Basert på den tyske spotprisen, ikke din egen pris. Kilde: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Kilde: tysk spotpris, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "I Østerrike kan spotprisen da også komme under null.";
  @override
  String get deKanOokCh =>
      "I Sveits kan spotprisen da også komme under null.";
  @override
  String get deKanOokCz =>
      "I Tsjekkia kan spotprisen da også komme under null.";
  @override
  String get de51Nieuw =>
      "Nyere anlegg kan få null betaling for strøm som sendes ut på nettet i de timene. Bruk eller lagre da din egen solstrøm.";
  @override
  String get de51Mogelijk =>
      "Ble anlegget ditt satt i drift 25. februar 2025 eller senere? Da kan du få null betaling for strøm som sendes ut på nettet i de timene. Bruk eller lagre da din egen solstrøm.";
  @override
  String get deNieuwVraag =>
      "Anlegget satt i drift 25. februar 2025 eller senere";
  @override
  String get deNieuwUitleg =>
      "Da kan du få null betaling for strøm som sendes ut på nettet i timer med spotpris under null.";
  @override
  String de60Voorstel(String watt) =>
      "Forslag: 60\u00A0% av effekten, $watt. Nye anlegg uten smart måler får ofte ikke sende ut mer. Endre det hvis det er annerledes hos deg.";
  @override
  String get deVanaf2027Vraag =>
      "Anlegget satt i drift 1. januar 2027 eller senere";
  @override
  String get deVanaf2027Uitleg =>
      "Da kan du ofte sende ut høyst 50\u00A0% av effekten på nettet, i stedet for 60\u00A0%.";
  @override
  String de50Voorstel(String watt) =>
      "Forslag: 50\u00A0% av effekten, $watt. Anlegg fra 2027 får ofte ikke sende ut mer før en smart måler med styreboks er satt inn. Endre det hvis det er annerledes hos deg.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Forslag: 50\u00A0% av effekten, $watt. Anlegg fra 2027 på 20\u00A0kWp eller mer får ofte ikke sende ut mer, heller ikke med smart måler. Endre det hvis det er annerledes hos deg.";
  @override
  String get netUrenTitel =>
      "Billige nettimer (§ 14a, modul 3)";
  @override
  String get netUrenUitleg =>
      "Har du hos nettselskapet ditt en tidsvariabel nettleie for varmepumpe, ladeboks eller hjemmebatteri? Velg nettselskapet ditt. Står det ikke på listen, fyller du inn de billige timene fra prisarket deres.";
  @override
  String get netUrenOpRekening =>
      'På strømregningen står det ved «Netzbetreiber». Det kan være et annet selskap enn strømleverandøren din.';
  @override
  String get netUrenZoek =>
      'Søk på navn eller sted';
  @override
  String get netUrenOmgeving =>
      'I ditt område';
  @override
  String get netUrenAlle =>
      'Alle nettselskaper';
  @override
  String netUrenVanafDag(String datum) =>
      "Fra $datum avhenger nettleien av tidspunktet. Da planlegger appen i de billigere timene.";
  @override
  String get netUrenZelf =>
      'Appen har ikke timene til dette selskapet. Fyll dem inn selv fra prisarket.';
  @override
  String get netUrenToevoegen =>
      "Legg til timer";
  @override
  String get netUrenGeen =>
      "Ikke fylt inn";
  @override
  String get deAdviesEigenApp =>
      "Se i din egen pris-app; er prisen negativ der, er det bedre å ikke levere strøm til nettet.";
  @override
  String get gbMeterOpGmt => 'Måleren min står på GMT hele året';
  @override
  String get gbWintertijdUren =>
      "Noen målere står på vintertid (GMT) hele året. Da starter de billige timene dine en time senere på klokka om sommeren. Sjekk regningen eller spør strømleverandøren.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Batteriet ditt lader saktere enn sola di gir. Fra rundt $tijd går allerede en del av sola di ut på nettet: et godt tidspunkt for apparatene dine.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Varmtvann: for lite sol disse ukene. La varmepumpen følge sitt eget program.";
  @override
  String get warmtepompBoilerVoet =>
      "Har varmepumpen din et program som av og til gjør vannet ekstra varmt (mot legionella, en bakterie)? La det stå på.";
  @override
  String get boilerBalkonDal =>
      "Varmtvann: balkongpanelet ditt er for lite for varmtvannsberederen. La det varme opp i de billige timene dine.";
  @override
  String get boilerBalkonEenPrijs =>
      "Varmtvann: balkongpanelet ditt er for lite for varmtvannsberederen. Tidspunktet gjør ingen forskjell for regningen.";
  @override
  String get boilerBalkonNacht =>
      "Varmtvann: balkongpanelet ditt er for lite for varmtvannsberederen. La det varme opp om natten.";
  @override
  String get uurEenheid => 't';
  @override
  String get ogMeldingSchatting =>
      "Dette er et anslag: appen vet ikke hvor fullt batteriet ditt er. Sjekk hvor fullt det er, og skriv det inn i appen ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Til overs i dag: ${approxKwh(kwh)} til store apparater.'
      : 'Til overs i morgen: ${approxKwh(kwh)} til store apparater.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Kan det ikke vente? Følg da med på batteriet.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'I morgen spiller tidspunktet ingen rolle';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Batteriet ditt får nesten ingen sol i morgen.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Står det «dynamisk» i avtalen din, eller viser appen til strømleverandøren din en pris per time eller per kvarter? Velg da «$contractUur».";
  @override
  String get contractUurWel =>
      "Appen henter timeprisene for området ditt hver dag og sier når apparatene dine går billigst.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "Klokka på telefonen din er ikke riktig stilt. Sett tiden til automatisk i telefonens innstillinger, så stemmer tidene i appen.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Kveldsvarselet manglet ${_plural(n, one: 'én gang', other: '$n ganger')} de siste dagene. Ofte stopper telefonen appen for å spare batteri.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Virker når varsler er slått på ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (maskinens klokke ikke stilt om ennå? Da $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Forklaring: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Tallet gjelder det tidligere bostedet ditt og teller ikke her. Når du vet hva panelene dine har produsert her på et år, kan du fylle det inn.";
  @override
  String get wegVervangVraag =>
      "Denne reisen har du allerede planlagt. Vil du erstatte den med den nye?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Planen din kunne ikke lages akkurat nå. Det skyldes ikke internettforbindelsen. Prøv igjen.";
  @override
  String get autoNietMorgen =>
      "Bil: det blir ikke nok sol i morgen til å lade. Lad når det passer deg.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Batteriet ditt: i morgen kveld ${approxKwh(kwh)}${ochtend ? ', nok til neste morgen' : tot == null ? '' : ', nok til ${approx(tot)}'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: i morgen kveld fra batteriet ditt, fra kl. $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'I morgen gjelder den lave prisen din hele dagen. Tidspunktet spiller ingen rolle.';
  @override
  String get frSeizoenUren =>
      'I Frankrike kan de billige timene dine være forskjellige om sommeren og om vinteren. Sjekk dem på regningen når sesongen skifter (1. april og 1. november).';
  @override
  String get landVraagPerioden =>
      'Viser regningen din en annen pris per kWh for P1, P2 og P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'i dag $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Tariff med dag- og nattpris";
  @override
  String get tariefTijdvakken => "Tidsavhengig tariff";
  @override
  String get tariefNachtLaag => "Ekstra billig nattpris";
  @override
  String get tariefMiddag => "Billige timer midt på dagen";
  @override
  String get tariefNetUren => "Nettleie etter tid på døgnet";
  @override
  String get salderenNaam => "nettomåling";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Løs inn en kode';
  @override
  String get huisTeGroot =>
      'Det er for mye å dele. Husstanden din ser ikke nye kjøringer fra denne telefonen nå. Prøv igjen senere.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "Kl. $tijd oppga du nivået: omtrent $kwh\u00A0kWh. Fra da av regner appen med det.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "Kl. $tijd viste det tilkoblede batteriet ditt omtrent $kwh\u00A0kWh. Fra da av regner appen med det.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Det beste tidspunktet for apparatene dine: på egen sol eller i de billige timene."
          : zon
              ? "Det beste tidspunktet for apparatene dine: på egen sol."
              : "Det beste tidspunktet for apparatene dine: i de billige timene.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag kan en vask få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgen'} ${approxKwh(kwhNu)}. ${isToday ? 'I dag' : 'I morgen'} er det ikke noe godt solrikt tidspunkt for apparatene dine, men den dagen er det sannsynligvis det.";
  @override
  String get regelNaVensterZon =>
      "Den får ikke lenger plass i den mest solrike delen av dagen. Etterpå dekker sola fortsatt en stor del av kjøringen; hvor mye, står ovenfor.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Når skal jeg starte?";
  @override
  String get inAgendaBestand =>
      "Del som kalenderfil";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Sammenligningen er litt til fordel for din egen avtale: appen la jo disse kjøringene i de billige timene i avtalen.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Tidene gjelder klokken hjemme.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'Vilkårene eller personvernerklæringen er endret. De står under $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Del de billige timene (f.eks. for utskrift)";
  @override
  String get koelkastTitel =>
      "Billige timer de neste 7 dagene";
  @override
  String get koelkastVoet =>
      "De faste timene i strømavtalen din. Via SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Timeprisene for i dag mangler. Sjekk internettet ditt og prøv igjen.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Velg landet ditt først.";
  @override
  String get adStekkerTelt =>
      "Plug-in-solceller teller også.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "For været der du er. Ingen adresse, ingen GPS: Et sted i nærheten er nok.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Slår du på et apparat? Trykk da på «$timer» eller «$aan». Da teller det med her.';
  @override
  String get dagenWeerLanger =>
      'Dagene blir allerede lengre igjen.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Tallet gjelder de tidligere panelene dine og teller ikke nå. Når du vet hva de nåværende panelene produserer på et år, fyller du inn det.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Også tidligere kjøringer regnes ut med prisene dine i dag. Endres prisene, endres beløpet også.";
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
      'Vent med apparatene til ${isTomorrow ? 'i morgen' : weekdagLang(weekday)}: '
      'da er det mer sol, rundt $venster '
      '(${onzeker ? 'fortsatt usikkert' : 'anslag'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      'Det blir trolig ikke tydelig mer sol '
      '${isToday ? 'de neste dagene' : 'etter i morgen'}. Kan det ikke '
      'vente, er ${isToday ? 'i dag' : 'i morgen'} rundt $venster din '
      'beste sjanse (delvis egen solstrøm).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Vent til ${weekdagLang(weekday)}${onzeker ? ' (fortsatt usikkert)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Beste dag for apparatene dine: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Lagringen mislyktes. Er telefonen full? Frigjør litt plass og prøv igjen.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'fra $van til $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Takk. Prognosen blir som den er.";
  @override
  String get terugbetaaldBewaard => "Innstillingene og loggen din blir tatt vare på.";
  @override
  String allesWissenBewaar(String knop) =>
      "Dette kan ikke angres. Vil du ta vare på dataene dine? Trykk da først på «$knop».";
  @override
  String allesWissenHuizen(String namen) =>
      "De andre husene dine slettes også: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Telefonen går også ut av husstanden din. De andre i husstanden beholder sine egne data.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Vil du fortsatt få varsler? Trykk her eller åpne appen. Ellers stopper varslene av seg selv.";
  @override
  String get laatsteVoorStilLente =>
      "Etter det får du høyst ett til, når sola er tilbake på våren.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Batteriene er ${percent(a)} og ${percent(b)} fulle.";
  @override
  String get kanaalLopend =>
      "Pågående kjøringer";
  @override
  String get kanaalLopendUitleg =>
      "Når et apparat er ferdig, mens det går";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam ferdig rundt kl. $tijd";
  @override
  String get snelWanneerKort =>
      "Når?";
  @override
  String get snelWanneerLang =>
      "Vaskemaskin: når?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Innstillinger → Batteri → Appstart → SunMoment → slå av «Administrer automatisk» og slå på alle bryterne.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Innstillinger → Apper → SunMoment → Appens batteribruk → velg «Ubegrenset».',
  ];
  @override
  List<String> get hulpRealme => const [
    'Innstillinger → Batteri → Strømsparing → Batteristyring for apper → SunMoment → slå på «Tillat bakgrunnsaktivitet».',
  ];
  @override
  List<String> get hulpVivo => const [
    'Hold inne ikonet for SunMoment → Appinfo → Batteri → Batterioptimalisering → velg «Ikke optimalisert».',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Dette kan du gjøre";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Sammenlign prisen din med et tilbud med billige timer. Med dine egne tall.";
  @override
  String get eenPrijsTipsUitleg =>
      "Slik bruker du mindre strøm. Med kilde.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Bare en prøve: innstillingene dine forblir som de er.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Appen kan ikke lese denne filen. Velg en fil som SunMoment har laget (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Søndag: ukens beste vaskedag";
  @override
  String get weekKeuzeUitleg =>
      "Ett varsel søndag kveld, bare når én dag er tydelig mer solrik.";
  @override
  String get kanaalOverzicht =>
      "Oversikter";
  @override
  String get kanaalOverzichtUitleg =>
      "Søndag kveld: ukens beste vaskedag. Den 1. i måneden: forrige måned på egen solstrøm.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "I går: ventet $verwacht, faktisk $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "I går ventet appen $verwacht. Hva solcellene dine faktisk ga, vet ikke appen.";
  @override
  String get recordSindsBegin =>
      "Trolig den mest solrike dagen siden du begynte å bruke appen.";
  @override
  String recordSinds(String datum) =>
      "Trolig den mest solrike dagen siden ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Varsel ved lav pris";
  @override
  String get prijsMeldingUitleg =>
      "Høyst ett om dagen, bare på dagtid.";
  @override
  String get prijsMeldingNegatief =>
      "Spotpris under 0";
  @override
  String prijsMeldingOnder(String grens) =>
      "Din pris under $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Fyll inn din egen pris per kWh, så kan du også velge en egen grense.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Spotpris under 0: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Hva du da betaler, avhenger av avtalen din.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Lav pris: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Prisen din er da under $grens per kWh, inkludert dine egne avgifter og påslag.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Telefonen kunne ikke lagre nøkkelen til måleren din akkurat nå. Prøv igjen om litt.";
  @override
  String get nietBewaard =>
      "Telefonen din klarte ikke å lagre dette nå. Prøv igjen om litt.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Batteriet ditt får nesten ingen sol i dag.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Det virker: panelene gir $kw\u00A0kW nå.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Kontroll: stemmer reglene i appen fortsatt? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Kontroll: hvilke merker for tilkobling er midlertidig slått av? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Regler der du bor";
  @override
  String get regelsUitleg =>
      "Disse reglene gjelder for stedet ditt. Ved hver regel ser du kilden og når vi sjekket den.";
  @override
  String get regelsGeen =>
      "Appen har ingen egne regler for stedet ditt. Den regner med det du fyller inn selv.";
  @override
  String get regelsVerouderd =>
      "Noen regler for stedet ditt er ikke sjekket på lenge. De kommer tilbake etter en oppdatering av appen.";
  @override
  String get regelBesparing =>
      "Hva en kWh egen sol sparer";
  @override
  String get regelRegeling =>
      "Ordning for innmating";
  @override
  String get regelOudeRegeling =>
      "Gammel ordning for innmating";
  @override
  String get regelPiek =>
      "Nettleie etter ditt høyeste forbruk";
  @override
  String get regelSpitsuren =>
      "Timer med høy belastning på strømnettet";
  @override
  String get regelStekker =>
      "Plug-in-solceller";
  @override
  String get regelFeestdagen =>
      "Helligdager med lav pris";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Listen for i år er ikke kommet ennå. Inntil da regner appen en helligdag som en vanlig hverdag.";
  @override
  String regelTarief(String naam) =>
      "Tariff $naam";
  @override
  String regelNagekeken(String datum) =>
      "Sjekket $datum";
  @override
  String get regelStatusGeldt =>
      'Gjelder nå';
  @override
  String get regelStatusBesloten =>
      'Vedtatt, gjelder ikke ennå';
  @override
  String regelVanaf(String datum) =>
      "Gjelder fra $datum";
  @override
  String get regelKloptNiet =>
      "Stemmer ikke dette?";
  @override
  String regelFeedback(String id) =>
      "Regel $id stemmer ikke.\nHva er annerledes?\nKjenner du den offisielle kilden? Lim inn lenken her:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Målt av måleren din i de foreslåtte timene: $kwh fra din egen sol.";
  @override
  String get gemetenAlleenOpen =>
      "Bare målt mens «I dag» var åpen. Anslaget over teller alle timer.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "En uke med lite sol. Når en solrik dag kommer, ser du den her.";
  @override
  String stekkerMinderDan(int watts) =>
      "Her må settet ditt levere mindre enn $watts watt til sammen.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Telefonen kunne ikke lese nøkkelen til måleren din akkurat nå. Prøv igjen om litt: koblingen blir som den er.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Her kan ikke paneler kobles til en stikkontakt med støpsel. Bare en autorisert elektriker kan koble dem til fast.";
  @override
  String get stekkerRegelsOnbekend =>
      "Vi kjenner ikke reglene for balkongsett i landet ditt. Hvor mange watt som er tillatt, og om du selv kan koble settet til stikkontakten, varierer fra land til land. Sjekk de lokale reglene før du kobler det til.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Har Shelly-en din passord? Da kan ikke appen lese den av nå. La passordet være på.";
  @override
  String get koppelStapHuawei =>
      "Be installatøren din slå på Modbus TCP i Huawei-donglen eller vekselretteren. Appen leser bare.";
  @override
  String get koppelStapSungrow =>
      "Be installatøren din slå på Modbus TCP i Sungrow WiNet-S, eller bruk LAN-porten på vekselretteren. Skriv inn IP-adressen her.";
  @override
  String get koppelStapOpenDtu =>
      "La lesing uten passord være slått på i sikkerhetsinnstillingene i OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "Slå på lokal modus i appen AP EasyPower. Appen leser via port 8050.";
  @override
  String get koppelStapMarstek =>
      "Slå på Open API i Marstek-appen. Virker ikke det, spør Marstek-support. Skriv inn IP-adressen til batteriet her.";
  @override
  String get koppelStapHomey =>
      "Slå på det lokale API-et i innstillingene for Energy Dongle i Homey-appen. Der står også IP-adressen. Appen leser bare en måler uten kryptering, som i Nederland og Belgia.";
  @override
  String get koppelStapSparky =>
      "Det lokale API-et er på fra fastvare 95 (Flint: 105). Du kan sjekke det i Chargee-appen: Profile → My House → Local API. Appen leser bare en måler uten kryptering, som i Nederland og Belgia.";
  @override
  String get koppelStapSmartGateways =>
      "Koble gatewayen til wifi-en din slik bruksanvisningen fra Smart Gateways sier. Skriv inn gatewayens IP-adresse her; du finner den i ruteren din. Appen leser port 82.";
  @override
  String get koppelStapEcoTracker =>
      "Skriv inn IP-adressen til EcoTracker-en din her; du finner den i ruteren din. Ingen forbindelse? Sjekk i everHome-appen om Lokaler HTTP-Server er slått på.";
  @override
  String get aqKoppelStapAdres =>
      "Skriv inn enhetens IP-adresse her; du finner den i ruteren din. Appen leser bare.";
  @override
  String get aqKoppelStapGoEController =>
      "Slå på den lokale HTTP-API v2 for Controlleren i go-e-appen. Skriv inn Controllerens IP-adresse her. Appen leser bare strømnettet og solcellene.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Skriv inn IP-adressen til SmartEVSE-en din. Appen leser måleren som heter EV METER i menyen; står den på Disabled, er det ingen effekt å lese.";
  @override
  String aqKoppelMenu(String pad) =>
      "I produsentens meny: $pad. På et annet språk kan det hete noe annet.";
  @override
  String get koppelStapEvcc =>
      "Skriv inn IP-adressen til enheten som evcc kjører på; du finner den i ruteren. Appen leser hjemmebatteriet ditt, panelene dine og hva ladeboksen din lader nå fra evcc, port 7070. Den styrer ingenting. Har evcc en nettmåler, leser appen også det den måler.";
  @override
  String get koppelStapIammeter =>
      "Koble IAMMETER-en din til wifi-en din. Skriv inn IP-adressen her; du finner den i ruteren. Appen leser bare effekten, uten skyen til IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "Gi serien for strømtilkoblingen navnet Grid og den for panelene navnet Solar i IoTaWatt. Slå på «Allow negative values» for Grid, så appen ser når du leverer strøm til nettet. Har IoTaWatt-en din et passord? Da kan appen ikke lese den nå. Behold passordet.";
  @override
  String get koppelStapEchonet =>
      "Skriv inn IP-adressen til HEMS-kontrolleren, hjemmebatteriet eller vekselretteren din; du finner den i ruteren. Appen spør via ECHONET Lite hva panelene, hjemmebatteriet og måleren din gjør nå. Den styrer ingenting.";
  @override
  String get koppelStapAmsReader =>
      "Gi AMS-leseren din en fast adresse i ruteren, og skriv inn den IP-adressen her. Appen leser effekten direkte fra leseren, uten sky. Et passord på leseren kan stå på.";
  @override
  String get koppelShellyKanalen =>
      "Legg sammen alle kanaler";
  @override
  String get koppelShellyKanalenHulp =>
      "Shellyen din har flere kanaler. Måler de hele huset til sammen? Slå dette på. Måler en kanal bare solcellepanelene eller ett apparat? La det være av.";
  @override
  String get koppelTekenOm =>
      "Bytt pluss og minus";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Kjøpet er knyttet til Apple-kontoen din. Andre i husstanden med egen konto må kjøpe selv.";
  @override
  String get koopAccountGoogle =>
      "Kjøpet er knyttet til Google-kontoen din. Andre i husstanden med egen konto må kjøpe selv.";
  @override
  String get geldTerugIos =>
      "Ikke fornøyd? Du kan be Apple om å få pengene tilbake: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Prøveperioden har ikke startet · åpne SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Koble til måleren eller vekselretteren (prøve)';
  @override
  String get koppelProefUitleg =>
      'Nytt: appen leser bare av, på ditt eget wifi. En testrapport hjelper oss.';
  @override
  String get koppelStuurVerslag =>
      'Send testrapport';
  @override
  String get koppelVerslagVraag =>
      'Det virker. Vil du hjelpe oss? Send den korte testrapporten. Den inneholder ingen adresse eller serienummer.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (anslått)';
  @override
  String get heleDagUren => 'hele dagen';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Strømmen din er billigere på faste tider. Uten appen går en maskin ofte i de billige timene. Derfor står det ikke noe beløp her. Fyll inn prisene per kWh for timene dine under $instellingen → $stroomEnPrijs; da regner appen ut beløpet.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Paneler under snø";
  @override
  String get sneeuwUitleg =>
      "I dag regner ikke appen med sol. Appen hopper over denne dagen når den lærer hvor mye panelene dine gir.";
  @override
  String get sneeuwGezet =>
      "Paneler under snø: i dag regner ikke appen med sola.";
  @override
  String get buurDelen => "Fortell det til en nabo med solceller";
  @override
  String get buurTekst =>
      "SunMoment sier når vaskemaskin og oppvaskmaskin helst bør gå på din egen solstrøm.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "$kw\u00A0kW til overs nå.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Forrige uke: $n ${_plural(n, one: 'gang', other: 'ganger')} på egen sol.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Måler";
  @override
  String get koppelGroepOmvormer =>
      "Vekselretter";
  @override
  String get koppelGroepBatterij =>
      "Batteri";
  @override
  String get koppelBatterijViaOmvormer =>
      "Sitter batteriet ditt på vekselretteren (for eksempel BYD)? Koble da til vekselretteren. Den viser også batteriet.";
  @override
  String get koppelIpNakijken =>
      "Sjekk også at IP-adressen stemmer. Du finner den i ruteren eller i appen til enheten.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Svarer ikke, selv om den andre enheten din svarer. Er den slått på, eller har ruteren gitt den en annen IP-adresse?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Merk: ifølge sin egen klokke er denne målingen fra $tijd. Får enheten fortsatt data, og går klokken riktig?";
  @override
  String get koppelPoortDicht =>
      "Enheten er der, men slipper ikke appen inn. Koblingen er nok fortsatt slått av.";
  @override
  String get koppelNacht =>
      "Det er mørkt nå. Noen vekselrettere sover da og svarer ikke. Prøv igjen på dagtid.";
  @override
  String get koppelStapHomeWizardV2 =>
      "For en P1-måler med det nye API-et (v2). Trykk på Test. Trykk så på knappen på P1-måleren når appen ber om det.";
  @override
  String get koppelDrukKnop =>
      "Trykk nå kort på knappen på P1-måleren din. Appen venter.";
  @override
  String get koppelKnopTeLaat =>
      "Knappen ble ikke trykket. Trykk på Test igjen.";
  @override
  String get koppelCertFout =>
      "Denne enheten kan ikke bevise at den er en ekte HomeWizard-måler. Appen snakker ikke med den.";
  @override
  String get koppelSleutelWeg =>
      "Appen får ikke lenger lese måleren din. Trykk på Test og trykk på knappen igjen.";
  @override
  String get koppelStapKostal =>
      "Be installatøren din slå på Modbus/SunSpec (TCP) i KOSTAL-vekselretteren. Skriv inn IP-adressen her.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Mer om kjøpet";
  @override
  String get liveMinderZon =>
      "Panelene dine gir akkurat nå mindre enn ventet.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Vekselretteren din melder en feil. Se i dens egen app eller ring installatøren din.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Hva ville et hjemmebatteri gjort?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Med et batteri på $size\u00A0kWh: omtrent ${oneOrRange(low, high)}\u00A0kWh per dag fra batteriet til hjemmet ditt de neste $n dagene.";
  @override
  String get batterijCheckGeen =>
      "De neste dagene blir det for lite sol til overs til å lade et batteri.";
  @override
  String get batterijCheckUitleg =>
      "Et anslag ut fra værmeldingen og forbruket appen regner med (90\u00a0% brukbart, 89\u00a0% virkningsgrad). Ikke et kjøpsråd, og ingenting om nedbetalingstid.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Ut fra kilometer";
  @override
  String get autoKmVeld =>
      "Kilometer mellom to ladinger";
  @override
  String get autoVerbruikVeld =>
      "Bilens forbruk (kWh per 100\u00A0km, står på skjermen i bilen)";
  @override
  String get autoTweeAutos =>
      "To biler på én ladeboks? Legg sammen det de lader.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Slik ser en dag ut (eksempel)";
  @override
  String get voorbeeldLabel =>
      "Eksempel, ikke ditt hjem";
  @override
  String voorbeeldDag(String from, String to) =>
      "En solrik dag. Beste tid for apparatene dine er mellom $from og $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: slå den på kl. $at";
  @override
  String get voorbeeldUitleg =>
      "Slik ser I dag ut. Når appen er satt opp, regner den med stedet ditt, panelene og apparatene dine. Beløp ser du først med dine egne opplysninger.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Smart stikkontakt (Shelly)";
  @override
  String get stekkerUitleg =>
      "Slå på et apparat med en Shelly-kontakt i ditt eget wifi. Bare når du trykker på knappen, aldri av seg selv. Ikke for tørketrommelen. La et apparat bare gå når det er trygt. Virker bare med et apparat som selv fortsetter med det valgte programmet etter et strømbrudd. Prøv det først.";
  @override
  String stekkerAdres(String name) =>
      "Adressen til kontakten for $name";
  @override
  String get stekkerKnop =>
      "På via kontakt";
  @override
  String get stekkerFout =>
      "Kontakten svarte ikke. Slå på apparatet selv.";
  @override
  String get stekkerWachtwoord =>
      "Passord for kontakten (bare hvis du har satt et)";
  @override
  String get stekkerFoutWachtwoord =>
      "Kontakten ber om et passord, eller passordet er feil. Slå på apparatet selv.";
  @override
  String get stekkerFoutGeweigerd =>
      "Kontakten vil ikke slå seg på: den har beskyttet seg selv (for høy effekt, for varm eller en spenningsfeil). Apparatet er ikke på.";
  @override
  String stekkerTimer(int minutes) =>
      "Kontakten er på, men en timer på kontakten slår den av av seg selv om $minutes min. Varer programmet ditt lenger, slå av den timeren i Shelly-appen.";
  @override
  String get stekkerFoutHttps =>
      "Denne kontakten snakker bare sikkert (HTTPS, som nye Shelly-er). Det kan ikke appen ennå på iPhone og iPad. Slå på apparatet selv.";
  @override
  String get stekkerFoutAnder =>
      "En annen enhet enn før svarer på denne adressen. Ingenting er slått på. Er det den nye kontakten din, skriv inn adressen på nytt.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Annen SunSpec-vekselretter";
  @override
  String get koppelStapSma =>
      "Be installatøren din slå på Modbus i SMA-vekselretteren. Etter det leser appen uten passord. Skriv inn IP-adressen her.";
  @override
  String get koppelStapSolarEdge =>
      "Be installatøren din slå på Modbus TCP i SolarEdge-vekselretteren; det virker bare via nettverkskabel. Bare én enhet kan koble til om gangen. Appen prøver selv port 1502 og 502.";
  @override
  String get koppelStapSunSpec =>
      "Be installatøren slå på Modbus TCP (SunSpec). Si at appen bare leser.";
  @override
  String get koppelStapVictron =>
      "På skjermen til Victron GX: Settings → Integrations → Modbus TCP Server → på. Velg bare lesing hvis du kan velge det.";
  @override
  String get koppelStapZendure =>
      "Legg til HEMS i Zendure-appen og lukk det igjen. Da slås det lokale API-et på.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Det virker: batteriet er ${percent(pct)} fullt nå.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Batteriet er fullt rundt $tijd; slå på apparatene etter det.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Koble til måleren eller vekselretteren";
  @override
  String get koppelIntro =>
      "Har du en smart måler eller vekselretter på wifi? Da viser appen hva du faktisk produserer akkurat nå. Bare lesing, bare hjemme.";
  @override
  String get koppelZoeken =>
      "Søker etter målere som melder seg på wifi…";
  @override
  String get koppelZoekOpnieuw =>
      "Søk igjen";
  @override
  String get koppelNietsGevonden =>
      "Ingen måler melder seg på wifi. De fleste merker gjør ikke det: velg merket ditt nedenfor.";
  @override
  String get koppelKiesMerk =>
      "Eller velg merket ditt";
  @override
  String get koppelIpAdres =>
      "IP-adresse";
  @override
  String get koppelIpHulp =>
      "Du finner den i appen til ruteren eller på den lille skjermen på enheten. Den ser ut som 192.168.1.23.";
  @override
  String get koppelTest =>
      "Test";
  @override
  String get koppelBewaar =>
      "Lagre";
  @override
  String get koppelOntkoppel =>
      "Koble fra";
  @override
  String koppelLaatstGezien(String tijd) =>
      "sist sett $tijd";
  @override
  String get koppelNogNietGezien =>
      "ikke sett ennå";
  @override
  String koppelGeluktTerug(String kw) =>
      "Det virker: måleren sier at du leverer $kw\u00A0kW til nettet nå.";
  @override
  String get koppelStapHomeAssistant =>
      "Lag et langtidsgyldig tilgangstoken i Home Assistant under profilen din → Sikkerhet, og lim det inn nedenfor. Skriv inn IP-adressen til Home Assistant (port 8123). Appen leser nettet, panelene og batteriet slik energidashbordet ditt kjenner dem. Lag helst en egen bruker uten administratorrettigheter til dette.";
  @override
  String get koppelStapYouless =>
      "Skriv inn IP-adressen til YouLess-en din; du finner den i ruteren. Appen leser effekten fra selve YouLess-en, uten sky. Har den passord? Da kan ikke appen lese den, for appen logger ikke inn. La passordet stå på.";
  @override
  String get koppelStapEsphome =>
      "Skriv inn IP-adressen til SlimmeLezer-en din eller en annen ESPHome-P1-leser. Webserveren i ESPHome må være på; på SlimmeLezer er den på som standard. Appen leser bare effekten.";
  @override
  String get koppelStapPowerfox =>
      "Skriv inn IP-adressen til poweropti-en din og, nedenfor, enhets-ID-en fra etiketten. Den lokale tilkoblingen virker bare med den betalte powerfox PRO-tjenesten og fastvare v2.02.07 eller nyere.";
  @override
  String get koppelStapWattwaechter =>
      "Skriv inn IP-adressen til WattWächter-en din. Har du slått på API-sikkerhet? Lim da inn lesetokenet fra Einstellungen → API-Sicherheit nedenfor. Viser den ingen effekt, lås først opp PIN-koden på måleren.";
  @override
  String get koppelStapSmaMeter =>
      "Skriv inn IP-adressen til SMA Energy Meter eller Sunny Home Manager. Måleren sender målingene sine ut i nettverket ditt selv; ruteren må slippe gjennom multicast.";
  @override
  String get koppelStapFritz =>
      "Skriv inn IP-adressen til FRITZ!Box-en (vanligvis 192.168.178.1) og en FRITZ!Box-bruker med rettigheten Smart Home; lag helst en egen bruker til dette. Appen leser bare det FRITZ!Smart Energy 250 måler.";
  @override
  String get koppelStapTasmota =>
      "Skriv inn IP-adressen til Tasmota-enheten. For en smart stikkontakt lar du Måleverdi stå tom. For en IR-leser på måleren skriver du navnet fra skriptet ditt, for eksempel SML.Power_curr. Har den et webpassord, fyll det inn.";
  @override
  String get koppelStapGoodwe =>
      "Slå på Modbus TCP i SEMS+-appen; vekselretteren må være på nett. Går det ikke, spør installatøren din. Skriv inn IP-adressen til vekselretteren her. Appen leser bare.";
  @override
  String get koppelStapAnker =>
      "Slå på Modbus TCP i Anker-appen under innstillingene for tredjeparter (Three-Party Control). Skriv inn IP-adressen til Solarbank eller Smart Meter her. Virker med Solarbank Max, XE og 4 E5000 Pro, ikke med Solarbank 1, 2 eller 3.";
  @override
  String get koppelStapPeblar =>
      "Lag et token for det lokale API-et under de avanserte innstillingene på nettsiden til Peblar-en, og lim det inn nedenfor. Skriv inn IP-adressen til ladeboksen her. Fastvare 1.6 eller nyere.";
  @override
  String get koppelStapGoE =>
      "Slå på det lokale HTTP API v2 i go-e-appen. Skriv inn IP-adressen til ladeboksen din her. Appen leser bare om bilen lader og hvor fort.";
  @override
  String get koppelStapNrgkick =>
      "Slå på det lokale API-et i NRGkick-appen. Skriv inn IP-adressen her. Har du satt et brukernavn og passord for API-et, fyll dem inn.";
  @override
  String get koppelStapKebaP30 =>
      "Be installatøren din slå på UDP-grensesnittet med DIP-bryter DSW1.3 inne i ladeboksen. Skriv inn IP-adressen her. Ikke bruk Modbus samtidig.";
  @override
  String get koppelStapKebaP40 =>
      "Slå på Modbus TCP i KEBA eMobility-appen. Skriv inn IP-adressen til ladeboksen din her. Ikke bruk UDP-grensesnittet samtidig.";
  @override
  String get koppelStapCfos =>
      "Skriv inn IP-adressen til cFos Power Brain. Har nettsiden passord, fyll inn bruker og passord.";
  @override
  String get koppelStapWarp =>
      "Skriv inn IP-adressen til WARP-ladeboksen din. Appen leser den innebygde måleren; en WARP uten måler gir ingen effekt.";
  @override
  String get koppelStapSessy =>
      "Skriv inn IP-adressen til Sessy-en din og brukernavnet og passordet som står på donglen. Appen leser ladenivået og effekten til batteriet.";
  @override
  String get koppelStapSessyP1 =>
      "Skriv inn IP-adressen til Sessy P1-donglen og brukernavnet og passordet som står på donglen. Appen leser hva du tar fra og leverer til nettet.";
  @override
  String get koppelStapFenecon =>
      "Skriv inn IP-adressen til FEMS. Lesegrensesnittet følger med FEMS. Har du endret gjestepassordet? Fyll da inn det nye nedenfor.";
  @override
  String get koppelStapIndevolt =>
      "Slå på det lokale grensesnittet (HTTP) i Indevolt-appen. Skriv inn IP-adressen til batteriet her.";
  @override
  String get koppelStapEcoflow =>
      "Slå på Modbus TCP for EcoFlow STREAM, slik EcoFlow beskriver. Skriv inn IP-adressen til hovedenheten i systemet ditt her. Appen leser bare.";
  @override
  String get koppelStapBluetti =>
      "Slå på Modbus TCP på nettsiden til BLUETTI-en. Skriv inn IP-adressen her. Appen leser bare.";
  @override
  String get koppelStapBluettiMeter =>
      "Slå på Modbus TCP på nettsiden til BLUETTI S Meter. Skriv inn IP-adressen her. Appen leser bare.";
  @override
  String get koppelStapHomevolt =>
      "Be Tibber-support slå på det lokale grensesnittet til Homevolt-en din. Skriv deretter inn IP-adressen og passordet til nettsiden til Homevolt-en her.";
  @override
  String get koppelWaaromInstallateur =>
      "Hvorfor via installatøren?";
  @override
  String get koppelWaaromZo =>
      "Hvorfor trengs dette?";
  @override
  String get koppelWaaromSma =>
      "Modbus er slått av fra fabrikken hos SMA. Det kan bare slås på med en installatørpålogging, i samme meny som nettinnstillingene, som SMA beskytter ekstra med Grid Guard-koden. Derfor gjør installatøren din det. Etterpå leser appen uten passord.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec ligger i de avanserte innstillingene i KOSTAL-en din. De er ikke åpne for eieren: pålogging som installatør krever installatørens servicekode. Etterpå leser appen uten passord.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP er slått av fra fabrikken. Det slås på i SolarEdge Go, installatørenes app, i menyen for igangkjøring av vekselretteren. Derfor spør du installatøren din.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Greit å vite: en SolarEdge-vekselretter tillater bare én Modbus-tilkobling om gangen, og bare via nettverkskabel. Bruker et hjemmebatteri, en energistyring, evcc eller en annen app allerede tilkoblingen, kan bare én av de to koble til: appen eller det systemet. Appen sier da at den ikke når vekselretteren. Koble i så fall heller til det systemet (appen leser også evcc og Home Assistant) eller en egen måler, for eksempel P1 eller Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Port 502 for Modbus TCP er slått av fra fabrikken på WiNet-S, og Sungrow anbefaler å slå på bare det som trengs. Sungrow sier ikke om du som eier selv kan gjøre det; installatøren din kan.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP slås på i SEMS+-appen. GoodWe sier ikke om det går med en vanlig eierkonto. Får du det ikke til, kan installatøren din gjøre det. Appen leser bare.";
  @override
  String get koppelWaaromKebaP30 =>
      "DIP-bryteren sitter inne i ladeboksen. For å komme til den må dekselet av, og bak det er det nettspenning. Det er en jobb for en elektriker: ikke åpne ladeboksen selv.";
  @override
  String get koppelWaaromHomevolt =>
      "Det lokale grensesnittet på Homevolt er slått av fra fabrikken. Bare Tibber-support kan slå det på; de sjekker først om det går for batteriet ditt. Etterpå velger du selv et passord for nettsiden til Homevolt-en din.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox åpner bare det lokale grensesnittet på poweropti med den betalte PRO-tjenesten. Uten PRO kan ikke appen lese poweropti-en din, heller ikke med riktig enhets-ID.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Appen leser bare. Med et token fra en egen bruker uten administratorrettigheter får appen ikke mer tilgang enn den trenger. Vil du stoppe, slett det tokenet eller den brukeren i Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Forteller appen hva du sender ut på eller henter fra nettet akkurat nå.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Forteller appen hva panelene dine produserer akkurat nå.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Forteller appen hvor fullt batteriet ditt er.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Forteller appen om bilen lader akkurat nå.";
  @override
  String get koppelZoekMerk =>
      "Søk etter merket ditt";
  @override
  String get koppelZoekGeen =>
      "Fant ikke noe merke.";
  @override
  String get koppelZoekViaHub =>
      "Står ikke merket ditt der? Bruker du evcc eller Home Assistant, koble heller til det: de leser mange andre merker.";
  @override
  String get koppelGHomeWizardVraag =>
      "Har du en HomeWizard-måler eller Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Appen kan ikke lese HomeWizard-enheter direkte. Leser du allerede HomeWizard-en din i ditt eget Home Assistant eller evcc? Koble da til det: appen leser måleren din der.";
  @override
  String get koppelGHomeWizardAndere =>
      "Eller koble til en annen P1-leser som appen kjenner:";
  @override
  String get koppelKlaarToken =>
      "Ha klart: IP-adressen og et token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Ha klart: IP-adressen og passordet.";
  @override
  String get koppelKlaarLogin =>
      "Ha klart: IP-adressen, brukernavnet og passordet.";
  @override
  String get koppelKlaarApparaatId =>
      "Ha klart: IP-adressen og enhets-ID-en fra etiketten.";
  @override
  String get koppelVraagModbusAan =>
      "Spør installatøren din om Modbus TCP er slått på.";
  @override
  String get koppelSolarEdgeBezet =>
      "Bruker et annet system allerede Modbus-tilkoblingen? SolarEdge-en din tillater bare én om gangen, og bare via nettverkskabel.";
  @override
  String get koppelStapKostalKsem =>
      "Slå på «TCP Slave» for Modbus på nettsiden til KOSTAL Smart Energy Meter, og lagre innstillingene. Får du det ikke til, spør installatøren din. Skriv inn IP-adressen til KSEM-en her. Appen leser bare. La krypteringen (TLS) for Modbus være av; appen leser på port 502.";
  @override
  String get koppelStapNeurio =>
      "Skriv inn IP-adressen til Neurio-sensoren eller Generac PWRview; du finner den i ruteren. Appen leser sensoren i ditt eget nettverk, uten konto.";
  @override
  String get koppelStapSolakon =>
      "Solakon ONE må være på nettverket ditt, med Modbus TCP slått på. Skriv inn IP-adressen her; du finner den i ruteren. Appen ser strømnettet bare hvis en måler fra Solakon er koblet til. Appen leser bare.";
  @override
  String get koppelStapSunEnergyXt =>
      "Slå på lokal modus for batteriet i SunEnergyXT-appen. Skriv inn IP-adressen til batteriet her; du finner den i SunEnergyXT-appen. Appen lytter bare og sender ingenting til batteriet. En test kan ta opptil 11 sekunder. Så lenge lokal modus er på, kan ikke SunEnergyXT-appen styre batteriet, og endringer i strategien via skyen er blokkert. Slå av lokal modus igjen for å angre dette.";
  @override
  String get koppelLoginFout =>
      "Enheten godtar ikke passordet eller tokenet. Sjekk det, skriv det inn på nytt og trykk på Test.";
  @override
  String get koppelFritzGeblokkeerd =>
      "FRITZ!Box-en din blokkerer innlogging en stund etter feil passord. Vent noen minutter, sjekk passordet og trykk på Test.";
  @override
  String get koppelFritzStrooilicht =>
      "FRITZ!Smart Energy 250 ser strølys. Sjekk at den sitter rett og godt fast på målerens optiske port.";
  @override
  String get koppelFritzGeenWaarden =>
      "FRITZ!Smart Energy 250 får ingen verdier fra måleren din akkurat nå. Sitter den på målerens optiske port? Prøv igjen om et minutt.";
  @override
  String get koppelSolakonMeter =>
      "Solakon-måler eller strømtang tilkoblet";
  @override
  String get koppelStekkerVraag =>
      "Hva sitter bak denne kontakten? Appen bruker en kontakt bare for balkongpaneler, aldri som nettilkoblingen din.";
  @override
  String get koppelStekkerBalkon =>
      "Balkongpaneler";
  @override
  String get koppelStekkerAnders =>
      "Noe annet";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Greit å vite: så lenge lokal modus er på, kan du ikke lenger styre batteriet med SunEnergyXT-appen. Slår du av lokal modus igjen, kan du det igjen, men da kan ikke denne appen lese batteriet lenger.";
  @override
  String get koppelStapMennekes =>
      "Be installatøren din slå på Modbus TCP-serveren for energistyringssystemer i ladeboksen din. Skriv inn IP-adressen til ladeboksen her. Fungerer med AMTRON 4You 500 og 4Business 700. Appen leser bare.";
  @override
  String get koppelWaaromMennekes =>
      "Ifølge hurtigveiledningen fra MENNEKES er det bare en kvalifisert elektriker som får slå på Modbus TCP-serveren i ladeboksen. Derfor ber du installatøren din om det.";
  @override
  String get koppelStapSolarAssistant =>
      "Det lokale API-et til SolarAssistant trenger et lokalt passord: velg det under «Configuration → Configure local access». Skriv inn IP-adressen til SolarAssistant-en din her, og lim inn et token fra SolarAssistant-en nedenfor. Appen leser bare.";
  @override
  String get koppelStapSunStrong =>
      "Skriv inn IP-adressen til PVS5 eller PVS6 her; du finner den i ruteren. Skriv inn serienummeret til PVS-en nedenfor; det står i SunStrong Connect-appen eller på etiketten. Krever fastvare 2025.06 eller nyere på en PVS6, 2025.11 eller nyere på en PVS5. Appen leser bare.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong lager passordet til det lokale API-et på PVS-en din av serienummeret. Appen regner det ut selv fra serienummeret og viser det aldri. Bare det passordet blir på denne telefonen, i den sikre lagringen; serienummeret gjør ikke det.";
  @override
  String get koppelStapBosch =>
      "Virker med K 40 RF (MX400) fra Bosch, Buderus og IVT, fastvare 15.00.01 eller nyere. Skriv inn IP-adressen til gatewayen her; du finner den i ruteren. Skriv inn Login og Pass fra etiketten på gatewayen nedenfor. Trykk på knappene WLAN og Wireless på gatewayen samtidig i 1 sekund (lampene blinker blått), og trykk på Test innen 5 minutter. Appen leser bare.";
  @override
  String get koppelWaaromBosch =>
      "Bosch ber én gang om Login og Pass fra etiketten og et trykk på knappene: slik viser du at du kommer til gatewayen. Appen bruker passordet fra etiketten én gang for å få et token og lagrer det ikke. Bare tokenet blir på denne telefonen, i den sikre lagringen.";
  @override
  String get koppelKlaarSerienummer =>
      "Ha klart: IP-adressen og serienummeret til PVS-en.";
  @override
  String get koppelKlaarLabel =>
      "Ha klart: IP-adressen og Login og Pass fra etiketten på gatewayen. Du trykker også på to knapper på gatewayen.";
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
      "Trykk nå på knappene WLAN og Wireless på gatewayen samtidig i 1 sekund. Appen venter.";
  @override
  String get koppelKnoppenTeLaat =>
      "Knappene ble ikke trykket. Trykk på Test igjen.";
  @override
  String get koppelCertAnders =>
      "Denne enheten viser et annet sertifikat enn første gang. Derfor kobler ikke appen seg til den. Har du byttet enheten? Koble den fra og koble den til på nytt.";
  @override
  String get koppelGroepWarmtepomp =>
      "Varmepumpe";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Forteller appen hva varmepumpen bruker nå og hvor varm varmtvannsberederen er.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Det virker: varmepumpen din bruker nå $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Det virker: vannet i varmtvannsberederen er nå $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Via internett, med din egen nøkkel";
  @override
  String get koppelGroepCloudUitleg =>
      "For merker appen ikke kan lese på wifien din, eller når det ikke fungerer. Du lager selv en nøkkel i kontoen din hos merket.";
  @override
  String get koppelWerktViaInternet =>
      "Fungerer via internett: appen leser serveren til merket, ikke enheten på wifien din.";
  @override
  String get koppelStapFoxEss =>
      "Logg inn på Fox ESS Cloud. Lag en API-nøkkel i det personlige senteret ditt, under API-administrasjon. Velg nedenfor serveren du logger inn på, og lim inn nøkkelen. Appen leser bare, høyst én gang i minuttet.";
  @override
  String get koppelStapSenec =>
      "Logg inn på developer.senec.com med SENEC-kontoen din. Abonner på et produkt der; da får du en abonnementsnøkkel. Lim den inn nedenfor. Appen leser bare, høyst én gang i minuttet.";
  @override
  String get koppelStapVictronVrm =>
      "Fungerer ikke tilkoblingen til GX-en din på wifien, eller er du ikke hjemme? Lag da et access token i VRM og lim det inn nedenfor. Appen leser bare, høyst én gang i minuttet.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Dataene går fra serveren til $merk rett til denne telefonen, med din egen nøkkel. Det er ingen server fra oss imellom. Nøkkelen blir bare på denne telefonen, i den sikre lagringen. Vil du stoppe? Koble fra her, eller slett nøkkelen i kontoen din hos $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Ha klart: en nøkkel du lager selv i kontoen din hos $merk.";
  @override
  String get koppelCloudSleutel =>
      "Din egen nøkkel";
  @override
  String get koppelKiesInstallatie =>
      "Du har mer enn én installasjon i VRM. Velg nedenfor hvilken appen leser; den testes med en gang.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "Nøkkelen fungerer ikke (lenger). Lag en ny i kontoen din hos $merk, lim den inn her og trykk på Test.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oud blir erstattet av $nieuw. Appen leser én enhet av hver type.";
  @override
  String get koppelAdresKloptNiet =>
      "Denne adressen stemmer ikke. Den ser omtrent slik ut: 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Nøkkelen din virker, men det finnes ikke noe anlegg i kontoen din hos $merk. Lag nøkkelen i kontoen som anlegget ditt hører til.";
  @override
  String get koppelFoxServerNakijken =>
      "Valgte du serveren du logger inn på, ovenfor?";
  @override
  String get koppelViaInternetKort =>
      "via internett";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "Nøkkelen er slettet fra denne telefonen. Slett den også i kontoen din hos $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Koble fra?";
  @override
  String get koppelOntkoppelUitleg =>
      "Appen slutter å lese og sletter nøkkelen eller passordet fra denne telefonen. Du kan koble til igjen senere.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Appen slutter å lese. Du kan koble til igjen senere.";
  @override
  String get koppelToonSleutel =>
      "Vis teksten";
  @override
  String get koppelVerbergSleutel =>
      "Skjul teksten";
  @override
  String get koppelOpslaanVraag =>
      "Testen virket. Vil du lagre denne enheten før du går tilbake?";
  @override
  String koppelGekoppeld(String label) =>
      "Koblet til: $label. Appen viser nå de ekte målingene dine.";
  @override
  String get koppelTestBezig =>
      "Tester…";
  @override
  String get koppelNietOpIphone =>
      "Dette merket virker ikke på iPhone ennå. Appen leser det ikke av her.";
  @override
  String get koppelIntroCloud =>
      "Koble til måleren, vekselretteren, batteriet, ladeboksen eller varmepumpen din. Da viser appen hva du faktisk produserer og bruker akkurat nå. Appen leser bare: de fleste merker på ditt eget wifi, noen få via internett med din egen nøkkel.";
  @override
  String get koppelProefUitlegCloud =>
      "Nytt: appen leser bare av, på ditt eget wifi eller via internett med din egen nøkkel. En testrapport hjelper oss.";
  @override
  String get koppelSerienummerKort =>
      "Skriv hele serienummeret til PVS-en din, slik det står på etiketten.";
  @override
  String get koppelGekoppeldKort =>
      "koblet til";
  @override
  String koppelGeluktWatt(String w) =>
      "Det virker: måleren viser nå $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Merker funnet: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "Serveren til merket svarer ikke nå. Har du internett? Prøv igjen om noen minutter.";
  @override
  String get onlineApparaatCloud =>
      "Den tilkoblede enheten din, via serveren til merket";
  @override
  String get onlineStuurtSleutel =>
      "Sendt: din egen nøkkel for det merket. Tilbake: målingene fra enheten din.";
  @override
  String get eigenPrijsTitel =>
      "Din egen strømpris";
  @override
  String get eigenPrijsNiet =>
      "Med din egen Tibber-konto";
  @override
  String get eigenPrijsUitleg =>
      "Har du en dynamisk avtale hos Tibber? Logg da inn med din egen Tibber-konto. Appen planlegger da med din egen pris per kvarter, alt inkludert. Dette er en beta, bare i testversjoner.";
  @override
  String get eigenPrijsWaarom =>
      "Hvorfor?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Prisene går fra Tibber rett til denne telefonen. Det er ingen server fra oss imellom. Innloggingen din forblir kryptert på denne telefonen. Vil du slutte? Trykk på Koble fra her: appen sletter da innloggingen og prisene dine. Slår du på den krypterte sikkerhetskopien av enhetsnøkler, blir innloggingen din med i sikkerhetskopien, kryptert med passordfrasen din. Tillatelsen trekker du helt tilbake i Tibber-kontoen din.";
  @override
  String get eigenPrijsInloggen =>
      "Logg inn hos Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Etter innloggingen havner du på en side fra SunMoment. Kopier adressen til den siden og lim den inn her.";
  @override
  String get eigenPrijsPlakVeld =>
      "Adresse etter innloggingen";
  @override
  String get eigenPrijsKoppel =>
      "Koble til";
  @override
  String get eigenPrijsGekoppeld =>
      "Tilkoblet. Appen planlegger med din egen pris.";
  @override
  String get eigenPrijsBron =>
      "Kilde: Tibber (din egen avtale)";
  @override
  String get eigenPrijsOntkoppel =>
      "Koble fra";
  @override
  String get eigenPrijsOpnieuw =>
      "Logg inn hos Tibber igjen for å fortsette å bruke din egen pris.";
  @override
  String get eigenPrijsFout =>
      "Tilkoblingen virket ikke. Logg inn igjen og lim inn den nye adressen.";
  @override
  String get eigenPrijsKiesHuis =>
      "Hvilket hjem?";
  @override
  String get eigenPrijsGeenHuis =>
      "Det er ikke noe hjem i Tibber-kontoen din.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "Din egen pris er under null ${isToday ? "i dag" : "i morgen"} fra $van til $tot: da får du betalt for strømmen du bruker. Det som uansett må kjøre, kan kjøre da.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Din egen pris er under null nå, til $tot: du får betalt for strømmen du bruker. Det som uansett må kjøre, kan kjøre nå.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Prisene dine er kjent til $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Prisene dine for i dag er kjent. Prisene for i morgen kommer som regel i løpet av ettermiddagen.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Prisene dine for i dag og i morgen er kjent.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Det har ikke kommet priser fra Tibber ennå. Appen prøver igjen senere.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Tibber-prisen din er i $munt. Appen kan ikke håndtere den valutaen ennå, så den planlegger uten din egen pris.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Tibber-prisen din er i $munt, men appen regner her i $hier. Derfor planlegger den uten din egen pris.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Dette er ikke adressen etter innloggingen. Kopier adressen til SunMoment-siden og lim den inn her.";
  @override
  String get eigenPrijsGeweigerd =>
      "Du ga ikke Tibber tillatelse. Ingenting er koblet til.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber kan ikke nås nå. Prøv igjen om litt med samme adresse.";
  @override
  String get eigenPrijsPlakken =>
      "Lim inn";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Koble fra?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Appen sletter Tibber-innloggingen og prisene dine på denne telefonen. Etterpå planlegger den igjen uten din egen pris.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Med prisene fra $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Kilde: $bron (hjemme hos deg)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Planlegg med prisene fra $bron";
  @override
  String get thuisPrijsVoor =>
      "Appen planlegger da med disse prisene, ikke med timeprisene den henter selv.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Appen leser strømprisene dine på ditt eget wifi, rett fra $bron. De blir på denne telefonen. Appen bruker prisen slik $bron oppgir den. Er ikke avgifter og påslag med? Da er beløpene i appen også uten.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Appen ber $bron om prisene.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron gir ingen priser. Still inn strømprisen din der først.";
  @override
  String thuisPrijsVast(String bron) =>
      "I $bron er prisen lik hele dagen. For prisen spiller det da ingen rolle når du slår på noe.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron ber om et passord. Da kan ikke appen lese prisene.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron kan ikke nås nå. Appen kan bare lese prisene hjemme, på ditt eget wifi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Appen kan ikke lese svaret fra $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron oppgir prisene i $munt. Appen kan ikke planlegge med den valutaen.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron oppgir prisene i $munt, men appen regner her i $hier. Sjekk at valutaen i $bron stemmer.";
  @override
  String get thuisPrijsDagNiet =>
      "Prisene for denne dagen er ikke på denne telefonen ennå.";
  @override
  String get thuisPrijsOpen =>
      "Åpne appen hjemme, på ditt eget wifi. Da henter den dem.";
  @override
  String get onlineEigenPrijs =>
      "Din egen strømpris, hos Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Sendt: din egen Tibber-innlogging. Tilbake: dine egne priser.";
  @override
  String get onlineViaInternet =>
      "En enhet du koblet til via internett, med din egen nøkkel, står i denne listen.";
  @override
  String get koppelGroepLaadpaal =>
      "Ladeboks";
  @override
  String koppelGeluktLaden(String kw) =>
      "Det virker: ladeboksen din lader nå med $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Blir bare på denne telefonen, i den sikre lagringen.";
  @override
  String get koppelApparaatId =>
      "Enhets-ID";
  @override
  String get koppelWachtwoord =>
      "Passord";
  @override
  String get koppelWachtwoordAlsAan =>
      "Passord (bare hvis det er på)";
  @override
  String get koppelGebruiker =>
      "Brukernavn";
  @override
  String get koppelMeetwaarde =>
      "Måleverdi";
  @override
  String get koppelMeetwaardeHulp =>
      "Tom for en smart stikkontakt. For en måleravleser for eksempel SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Fyll først inn nøkkelen eller passordet.";
  @override
  String koppelGeluktAf(String kw) =>
      "Det virker: måleren sier at du tar $kw\u00A0kW fra nettet nå.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Det virker: vekselretteren sier at panelene gir $kw\u00A0kW nå.";
  @override
  String get koppelGelukt =>
      "Det virker: enheten svarer.";
  @override
  String get koppelStapHomeWizard =>
      "Slå på det lokale API-et for P1-måleren i HomeWizard-appen.";
  @override
  String get koppelStapFronius =>
      "Har du en Fronius GEN24? Åpne nettsiden til vekselretteren, gå til Kommunikasjon → Solar API og slå den på. Går ikke det, spør installatøren.";
  @override
  String get koppelApiUit =>
      "Det lokale API-et er fortsatt av.";
  @override
  String get koppelNietBereikbaar =>
      "Får ikke kontakt. Er du hjemme på wifi?";
  @override
  String get koppelToestemming =>
      "Får appen bruke hjemmenettet ditt? Slå på Lokalt nettverk under Innstillinger → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Enheten gir et svar appen ikke kjenner. Er merket du valgte riktig? Send oss da testrapporten nedenfor.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Denne enheten ber om et passord. Appen logger ikke inn, så den kan ikke lese den av nå.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Denne enheten ber om et passord eller et token. Fyll det inn nedenfor og trykk på Test igjen.';
  @override
  String get amKoppelBezet =>
      'Enheten svarer, men andre apper leser den akkurat nå. Prøv igjen om et minutt.';
  @override
  String get amKoppelMeterPin =>
      'WattWächter-en din får ennå ingen effektverdi fra måleren. Sitter den på målerens optiske port? Gir den fortsatt ingenting, lås først opp PIN-koden til måleren.';
  @override
  String get amKoppelEsphomeNamen =>
      'ESPHome-leseren din har ingen sensorer med navnene «Power Consumed» og «Power Produced». Appen leser bare de navnene, slik SlimmeLezer har dem.';
  @override
  String get amKoppelLocalNaam =>
      'Fungerer ikke navnet? Skriv da inn IP-adressen; du finner den i ruteren din.';
  @override
  String get amKoppelShellyGeenEm =>
      'Denne Shelly-en har ingen energimåler som appen leser. Appen leser en Shelly EM, 3EM, Pro 3EM, Pro EM eller EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Enheten svarer, men får ingen data fra måleren din akkurat nå. Sitter den riktig på målerens port? Prøv igjen om et minutt.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant svarer, men energidashbordet ditt kjenner ennå ikke nettet, panelene eller batteriet. Sett dem opp der og trykk på Test igjen.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Appen finner ikke den verdien i Tasmota-enheten din. Den gir: $paden. Skriv inn en av dem under Måleverdi.';
  @override
  String get koppelGeenThuisAdres =>
      "Dette er ikke en adresse på ditt eget wifi. Appen sender ingenting dit.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Hvitevarer via Home Connect (beta)";
  @override
  String get hcUitleg =>
      "For Bosch, Siemens, Neff, Gaggenau og Constructa. Appen ser når vaskemaskinen, tørketrommelen eller oppvaskmaskinen din er ferdig.";
  @override
  String get hcWaarom =>
      "Du logger inn på Home Connects egen side, i nettleseren din. Appen ser aldri passordet ditt. Nøkkelen blir på denne telefonen. Bare hvis du slår på den krypterte sikkerhetskopien av enhetsnøkler, blir den med i sikkerhetskopien, kryptert med passordfrasen din. Appen starter bare noe når du trykker.";
  @override
  String get hcKoppel =>
      "Koble til Home Connect";
  @override
  String get hcCodeUitleg =>
      "Logg inn på Home Connects side. Ber den om en kode? Skriv da denne koden:";
  @override
  String get hcOpenPagina =>
      "Åpne siden";
  @override
  String get hcKopieerCode =>
      "Kopier koden";
  @override
  String get hcWachten =>
      "Venter på at du logger inn…";
  @override
  String get hcVerlopen =>
      "Koden har gått ut. Prøv igjen.";
  @override
  String get hcGeweigerd =>
      "Du ga ikke tillatelse. Ingenting er koblet til.";
  @override
  String get hcGekoppeld =>
      "Koblet til Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect viser ingen vaskemaskin, tørketrommel eller oppvaskmaskin.";
  @override
  String get hcKiesMachine =>
      "Hvilken maskin er dette?";
  @override
  String get hcNietGekozen =>
      "Ikke valgt ennå. Trykk for å velge.";
  @override
  String get hcOntkoppelVraag =>
      "Nøkkelen til Home Connect fjernes fra denne telefonen. Maskinene dine merker ingenting. Tillatelsen du ga, gjelder hos Home Connect til du trekker den tilbake der.";
  @override
  String hcKlaarOm(String tijd) =>
      "Ferdig kl. $tijd (ifølge maskinen din)";
  @override
  String hcStartOm(String tijd) =>
      "Starter kl. $tijd (ifølge maskinen din)";
  @override
  String hcNaAdvies(String duur) =>
      "Det er $duur senere enn anbefalt.";
  @override
  String hcVoorAdvies(String duur) =>
      "Det er $duur før rådet.";
  @override
  String get hcZoalsAdvies =>
      "Det er nøyaktig rådet.";
  @override
  String get hcGeenEindtijd =>
      "Maskinen din har ingen sluttid ennå.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Still sluttiden på $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Still starttiden på $tijd";
  @override
  String get hcBevestigTitel =>
      "Stille inn maskinen?";
  @override
  String hcBevestigEind(String tijd) =>
      "Maskinen din starter det valgte programmet senere og er ferdig kl. $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Oppvaskmaskinen din starter det valgte programmet kl. $tijd.";
  @override
  String get hcInstellen =>
      "Still inn";
  @override
  String get hcNietVerbonden =>
      "Maskinen din er ikke koblet til Home Connect nå.";
  @override
  String get hcBedieningUit =>
      "Slå på fjernstyring på maskinen.";
  @override
  String get hcStartUit =>
      "Slå på fjernstart på maskinen. Den står på i omtrent 24\u00A0timer.";
  @override
  String get hcLokaalBezig =>
      "Noen bruker knappene på maskinen nå. Prøv igjen snart.";
  @override
  String get hcNietKlaar =>
      "Maskinen din er ikke klar til å starte. Slå den på og lukk døren.";
  @override
  String get hcGeenProgramma =>
      "Velg først et program på maskinen.";
  @override
  String get hcGelukt =>
      "Ferdig. Maskinen din er stilt inn.";
  @override
  String hcFout(String tekst) =>
      "Home Connect melder: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect kan ikke nås nå. Prøv igjen senere.";
  @override
  String get hcOpnieuwKoppelen =>
      "Tilkoblingen virker ikke lenger. Koble til Home Connect igjen.";
  @override
  String get hcVernieuw =>
      "Les igjen";
  @override
  String get hcStaatWacht =>
      "Maskinen din venter nå på starttidspunktet.";
  @override
  String get hcStaatDraait =>
      "Maskinen din går nå.";
  @override
  String get hcGeenStarttijd =>
      "Maskinen din melder ingen starttid ennå. Sjekk på maskinen om tiden er stilt inn.";
  @override
  String get hcNietInAccount =>
      "Denne maskinen er ikke lenger i Home Connect-kontoen din.";
  @override
  String hcVoegEerstToe(String machines) =>
      "I Home Connect: $machines. Legg dem først til blant apparatene dine i appen.";
  @override
  String get hcOpslagSlot =>
      "Den sikre lagringen på telefonen kan ikke leses nå. Lås opp telefonen og prøv igjen.";
  @override
  String get hcOntkoppelTitel =>
      "Koble fra?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: vaskemaskinen, tørketrommelen eller oppvaskmaskinen din (bare testversjon)";
  @override
  String get onlineStuurtHomeConnect =>
      "Sendt: nøkkelen din til Home Connect, og tiden når du stiller den inn.";
  @override
  String liveOver(String kw) =>
      "$kw\u00A0kW til overs nå: et godt tidspunkt å slå på noe.";
  @override
  String liveVanNet(String kw) =>
      "Du tar $kw\u00A0kW fra nettet nå.";
  @override
  String livePanelen(String kw) =>
      "Panelene gir $kw\u00A0kW nå.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Bilen din lader nå med $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Bilene dine lader nå til sammen med $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "Den ladingen kommer nå fra nettet, i en dyr time.";
  @override
  String get liveWachtAlsHetKan =>
      "Panelene dine gir akkurat nå mye mindre enn ventet. Vent hvis du kan.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Målt nå: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Batteriet er ${percent(pct)} fullt.";
  @override
  String get liveBatterijVol =>
      "Batteriet er fullt: det du slår på nå, kommer fra sola.";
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
      "Sol, ventet";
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
      "Huset er beregnet: nett pluss sol pluss batteri.";
  @override
  String get grafiekBesteUren =>
      "Beste timer";
  @override
  String get grafiekPrijzen =>
      "Strømpriser";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Høyere er dyrere. Beløp ser du når du fyller inn din egen pris per kWh.";
  @override
  String get grafiekPrijsOnderNul =>
      "Under linjen er prisen under null.";
  @override
  String get grafiekBatterij =>
      "Batteri";
  @override
  String get grafiekApparaten =>
      "Apparater";
  @override
  String get grafiekAuto =>
      "Billading";
  @override
  String get grafiekWarmtepomp =>
      "Varmepumpe";
  @override
  String get grafiekPerDag =>
      "Per dag";
  @override
  String get grafiek7Dagen =>
      "7 dager";
  @override
  String get grafiek30Dagen =>
      "30 dager";
  @override
  String get grafiekAlleenOpen =>
      "Målt mens appen var åpen.";
  @override
  String get grafiekGeenMeting =>
      "Målte grafer kommer så snart du kobler til en måler, vekselretter eller et batteri.";
  @override
  String get grafiekNogNiets =>
      "Ingenting å vise ennå.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Sol: høyest $kw kl. $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Fra nettet $vanNet, til nettet $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Batteri nå $nu, lavest $laag, høyest $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: høyest $kw, i dag $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Sol $zon, fra nettet $vanNet, til nettet $naarNet.";
  @override
  String get grafiekNu =>
      "Nå";
  @override
  String get grafiekGoedkoopsteUur =>
      "Billigste time";
  @override
  String get grafiekDeelsGemeten =>
      "Delvis målt";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct brukt selv";
  @override
  String get grafiekGemiddeldPerDag =>
      "Snitt per dag";
  @override
  String get grafiekGemiddeld =>
      "Snitt";
  @override
  String get grafiekSamenVandaag =>
      "Til sammen i dag";
  @override
  String get grafiekTotNu =>
      "Så langt";
  @override
  String get grafiekNietGemeten =>
      "Ikke målt";
  @override
  String get grafiekToonTabel =>
      "Vis som tabell";
  @override
  String get grafiekVerbergTabel =>
      "Skjul tabell";
  @override
  String get grafiekKTijd =>
      "Tid";
  @override
  String get grafiekKDag =>
      "Dag";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Målt av din $bron kl. $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Så lenge du har nettomåling, sparer ikke tidspunktet penger."
        : "Så lenge du har nettomåling, sparer du bare gebyret for salg når du bruker strømmen selv: ${approx(kosten)} per kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu Fra $vanaf er det ${approx(later)} per kWh mer verdt å bruke strømmen selv enn å levere den til nettet.";
  }
  @override
  String opDag(int weekday) => const ['på mandag', 'på tirsdag', 'på onsdag', 'på torsdag', 'på fredag', 'på lørdag', 'på søndag'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Telefonen din blokkerer varsler fra SunMoment.";
  @override
  String get betalingNogVerwerkt => "Betalingen din behandles fortsatt. Det kan ta litt tid.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Du trenger ikke å betale på nytt. Trykk senere på «$opnieuwKijken».";
  @override
  String get opnieuwKijken => "Sjekk igjen";
  @override
  String get winkelBezig => "Jobber, et øyeblikk …";
  @override
  String get terugbetaaldTekst => "Fullversjonen er slått av: butikken viser ikke lenger kjøpet ditt. Det skjer etter en refusjon, eller hvis butikken er logget inn med en annen konto.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "I dag spiller tidspunktet ingen rolle lenger.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Billig i morgen: $venster.";
  @override
  String get geenWeerbericht => "Ikke noe værvarsel";
  @override
  String get geenWeerberichtTekst => "Når det virker igjen, ser du tidspunktet ditt.";
  @override
  String get meldTochThuistijd => "Varsle likevel, etter klokka hjemme";
  @override
  String meldingenTijdThuis(String plaats) => "Varslene følger klokka i $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Fra i morgen blir det knapt med strøm på batteriet. Vask heller i dag." : "Fra i morgen blir det knapt med strøm på batteriet.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Fra i morgen: $woord til og med ${weekdagLang(weekday)}.";
  @override
  String get zonKomtNietOp => "Sola står ikke opp her i disse dagene.";
  @override
  String get gebruikGoedkopeUren => "Bruk de billige timene.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Vent til i morgen." : "Vent til ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Må det være i dag? $venster." : "Må det være i morgen? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen dager gratis, deretter en engangsbetaling hvis du vil.";
  @override
  String get kiesEerstPlaats => "Velg stedet ditt først.";
  @override
  String get kiesPlaatsUitLijst => "Trykk på stedet ditt i listen.";
  @override
  String get zonVoorbijVandaag => "Sola er ferdig for i dag.";
  @override
  String get zonnigsteUrenVoorbij => "De mest solrike timene i dag er over.";
  @override
  String nogGratis(int days) => _plural(days, one: '$days dag gratis igjen', other: '$days dager gratis igjen');
  @override
  String get weerKort => "Vær: den tyske værtjenesten (DWD)";
  @override
  String get prijsRedenMinstDuur => "Det billigste tidspunktet som passer.";
  @override
  String get jaMeldHetMe => "Ja, gi meg beskjed";
  @override
  String get eenPrijsAnders =>
      "En annen avtale? Endre her.";
  @override
  String get alElders => "Har du allerede SunMoment et annet sted?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Minst dyrt";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Har du denne tariffen: $naam? Billig: $uren.";
  @override
  String get landVraagDureUren =>
      "Koster strømmen mer på faste tider hos deg?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Mindre sol i morgen.";
  @override
  String get rekenhulpTitel => "Hva er din egen strøm verdt?";
  @override
  String get rekenhulpUitleg => "Skriv inn hva en kWh fra nettet koster og hva du får for en kWh du leverer ut. Da ser du hva en kWh fra ditt eget tak er verdt.";
  @override
  String get zelfGebruikGeenWinst => "Med din tariff sparer du ingen penger på å bruke strømmen selv. Tidspunktet spiller ingen rolle.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Her gir solstrømmen din mer når du leverer den til nettet. Derfor står apparatene dine i de billigste timene, ikke i sola.";
  @override
  String get boilerOpPrijs =>
      "Varmtvann: la det varme opp i de billigste timene, ikke i sola. Solstrømmen din gir mer når du leverer den til nettet.";
  @override
  String get zonGelijkPrijsTelt =>
      "Her gir solstrømmen din minst like mye når du leverer den til nettet. Derfor står apparatene dine i de billigste timene, ikke i sola.";
  @override
  String get boilerOpPrijsGelijk =>
      "Varmtvann: la det varme opp i de billigste timene, ikke i sola. Solstrømmen din gir minst like mye når du leverer den til nettet.";
  @override
  String get zonAllesVerkocht =>
      "All solstrømmen din blir solgt. Det du bruker hjemme, kommer fra nettet. Tidspunktet spiller ingen rolle for regningen din.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Her gir strøm du leverer til nettet, mer enn strøm fra nettet koster. Slå heller på apparatene dine når sola ikke står på panelene dine, for eksempel etter solnedgang${rond == null ? '' : ' (rundt $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Heller etter solnedgang';
  @override
  String autoMorgenZon(String kwh) =>
      "I morgen gir taket ditt bilen ca. $kwh\u00A0kWh. Lad i natt bare det du trenger i morgen tidlig.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "elsykkel", 'laptop' => "bærbar PC", 'phone' => "telefon eller powerbank", 'tools' => "verktøybatterier", 'mower' => "robotgressklipper", _ => id };
  @override
  String get kleineApparatenVraag => "Hva lader du gjerne med solstrøm?";
  @override
  String get kleineApparatenUitleg => "I dag viser da når panelene dine gir nok til det. Effekten til hver lader er et anslag.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Fra $van til $tot gir panelene dine nok til: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Balkongsett";
  @override
  String get salderenKlopt => "Det stemmer";
  @override
  String get salderenAnders => "Hos meg er det annerledes";
  @override
  String get salderenToch => "Vil du likevel kjøre på din egen sol?";
  @override
  String get salderenDagzinAan => "Vis det beste tidspunktet";
  @override
  String get huisgenootVraag => "Bor du ikke alene? Koble til dem du bor med: da ser dere begge hva som allerede går.";
  @override
  String get autoThuisVraag => "Når står bilen hjemme på dagtid?";
  @override
  String get autoAlleenWeekend => "Bare i helgen";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Lite sol i dag. Vent til $dag." : "Lite sol i morgen. Vent til $dag.";
  @override
  String batterijNietGerekend(String waar) => "Regnet uten hjemmebatteri. Har du et? Legg det inn under $waar.";
  @override
  String salderenZin(String plaats) =>
      "I $plaats har du vanligvis nettomåling: det du leverer ut, trekkes fra det du kjøper. Tidspunktet endrer da lite på regningen.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Når vil du få vite det?';
  @override
  String get wanneerOchtend => 'Om morgenen';
  @override
  String get wanneerAvond => 'Kvelden før';
  @override
  String get wanneerMoment => 'Når det er tid';
  @override
  String get wanneerAllebei => 'Om morgenen og kvelden før';
  @override
  String get wanneerMomentUitleg => 'Varselet kommer når apparatet skal slås på.';
  @override
  String get kanaalDag => 'Daglig varsel';
  @override
  String get kanaalDagUitleg => 'Det beste tidspunktet for apparatene dine';
  @override
  String get stilVraag => 'Appen var stille en stund fordi du ikke åpnet den. Var du borte?';
  @override
  String get stilTerug => 'Ja, jeg er tilbake';
  @override
  String get stilGeen => 'Helst ingen varsler';
  @override
  String get ietsAnders => 'Noe annet?';
  @override
  String get balkonsetTelt => 'Et balkongsett teller også.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Lite sol i dag. Billig: $venster.' : 'Lite sol i morgen. Billig: $venster.';
  @override
  String get proefVoorbijGrijs => 'Prøveperioden din er over. I dag går du ikke glipp av noe: det er lite sol.';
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
      'Stiller du den inn senere? Velg innstillingen som får den til å starte rundt $tijd.';
  @override
  String laatRondStarten(String tijd) => 'La den starte rundt $tijd';
  @override
  String get timerWeetNietUitleg =>
      'Vet du ikke hvilken timer maskinen har? Da sier appen når den skal starte.';
  @override
  String regelTimerAanname(String uren) =>
      'Appen regner med en timer som rekker høyst $uren fram.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Mer';
  @override
  String get grpPlaatsPanelen => 'Sted og solceller';
  @override
  String get grpMeldingenThuis => 'Varsler og hjemme';
  @override
  String get tipsTitel => 'Tips';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Her får du mer betalt for solstrømmen din enn strøm fra nettet koster. Da tjener du ingenting på å bruke den selv. Derfor viser appen ikke noe beløp.';
  @override
  String get maandBlokken =>
      'Her avhenger prisen din av hvor mye strøm du bruker per måned, ikke av klokkeslettet.';
  @override
  String get gratisTot24Kwh =>
      'I disse timene er høyst 24\u00A0kWh per dag gratis. Over det betaler du den laveste prisen fra de andre timene. Sjekk avtalen din.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Du har fortsatt nettomåling til $jaar. Fram til da betyr tidspunktet lite for regningen din. Deretter: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Du har fortsatt nettomåling til $jaar. Skriv ved «Betaling per solgt kWh» hva strømleverandøren betaler per kWh for strøm du selger. Det teller fra $jaar. Vet du det ikke? La feltet stå tomt.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} brukt";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Herav $kwh ekstra på grunn av tidspunktet";
  @override
  String waaromGebruikt(String kwh) =>
      "Denne kjøringen bruker $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Slår du den på nå, går den helt på sol."
      : pct >= 50
          ? "Slår du den på nå, går den mest på sol."
          : "Slår du den på nå, går den delvis på sol.";
  @override
  String get faqTitel =>
      "Vanlige spørsmål";
  @override
  String get faqNietErbij =>
      "Står ikke spørsmålet ditt her? Send oss en melding.";
  @override
  String get faqAlleenEngels =>
      "Svarene er foreløpig på engelsk.";
  @override
  String get aannameThuis =>
      "Appen går ut fra at noen er hjemme på dagtid.";
  @override
  String kloptNietPad(String a, String b) =>
      "Stemmer det ikke? Endre det under $a → $b.";
  @override
  String get perWeekAanname =>
      "Dette er vanlige tall; du har ikke fylt dem inn selv. Stemmer det ikke? Trykk på «$voorstelAanpassen».";
  @override
  String get perWeekUitleg =>
      "Med disse tallene velger appen ukens mest solrike dager for hvert apparat. Dagens plan endres ikke. En strek (–) betyr: ikke noe tall ennå, altså ikke noe ukeforslag for det apparatet.";
  @override
  String get tijdAanpassen =>
      "Endre tid";
  @override
  String get anderMoment =>
      "Startet på et annet tidspunkt";
  @override
  String get anderMomentUitleg =>
      "Velg tidspunktet. Appen teller sola på det tidspunktet.";
  @override
  String dagMeesteZon(String venster) =>
      "Mest sol rundt $venster.";
  @override
  String get dagPlanKomt =>
      "Planen med tider kommer dagen før, under «$morgen».";
  @override
  String get zonKaartWaarom =>
      "Uten solceller endrer ikke sola noe på regningen din. Appen vet ikke om det blir regn.";
  @override
  String get plaatsGeenPostcode =>
      "Du kan ikke søke på postnummer. Skriv navnet på stedet ditt eller et større sted i nærheten.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: på et flatt tak, skrått på et stativ. $dakPlatLiggend: panelene ligger helt flatt.";
  @override
  String widgetStart(String tijd) =>
      "start $tijd";
  @override
  String get eenHuisgenoot =>
      "noen i husstanden";
  @override
  String get terugOpDieTelefoon =>
      "Det kan bare angres på den telefonen.";
  @override
  String get zelfInvullen =>
      "Nei, jeg fyller ut selv";
  @override
  String get proefAppleVraagt =>
      "Apple ber deg deretter bekrefte et gratis kjøp. Du betaler ingenting.";
  @override
  String proefStartIosLater(int dagen) =>
      "På iPhone og iPad starter du prøveperioden selv, med knappen «${proefStartKnop(dagen)}» under $instellingen → $volledigTitel. Du blir aldri belastet automatisk.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Skriv til oss via $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Se fullversjonen";
  @override
  String get typJePlaats =>
      "Skriv inn stedet ditt";
  @override
  String get geenGpsRegel =>
      "Appen spør ikke om posisjonen din. Bare skriv inn stedet ditt.";
  @override
  String get huisgenootStart =>
      "Bruker noen i husstanden SunMoment allerede? Skann eller lim inn koden";
  @override
  String get huisgenootStartGeen =>
      "Du er tilkoblet. Innstillingene fra husstanden din er ikke her ennå. Svar på spørsmålene her.";
  @override
  String get huisgenootStartOffline =>
      "Ikke noe internett. Prøv igjen senere, eller svar på spørsmålene selv.";
  @override
  String herinnerMeOm(String tijd) =>
      "Minn meg på det kl. $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "Du får et varsel kl. $tijd.";
  @override
  String get gewoneDagLabel =>
      "Ikke noe værvarsel: dette er en vanlig dag på denne tiden av året.";
  @override
  String get verwachtingTeOud =>
      "Den siste værmeldingen din er mer enn tre dager gammel og brukes ikke lenger.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Timer på $uren · ferdig rundt kl. $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Timer på $uren · starter rundt kl. $tijd";
  @override
  String get andersMenu =>
      "Annen tid";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Ikke noe varsel i dag: det stemmer. På en dag med nok sol hører du fra appen igjen."
          : "Ikke noe varsel i dag: det stemmer. Du hører fra appen igjen den første dagen med nok sol. Ventet: $dag.";
  @override
  String get exportWeetJe =>
      "Vet du hvor mye strøm du leverte tilbake i fjor? Da regner appen mer nøyaktig.";
  @override
  String get invullen =>
      "Fyll inn";
  @override
  String get welkomKlein =>
      "Ingen konto · noen få korte spørsmål";
  @override
  String get instellingenBewaard =>
      "Innstillingene dine er lagret.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Rundt dette tidspunktet skinner det mye sol på panelene dine. Da går denne kjøringen ${bijnaAlles ? 'nesten helt' : 'for en stor del'} på din egen strøm.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Jeg savner (sett en x i klammene):\n[ ] timepriser i landet mitt\n[ ] å lade hjemmebatteriet fra nettet\n[ ] noe annet:\n";
  @override
  String get huisNogEenTelefoon =>
      "Koble til en telefon til";
  @override
  String get huisWatGedeeld =>
      "Hva blir delt?";
  @override
  String get huisTelefoonNaam =>
      "Hva heter denne telefonen?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Bare husstanden din ser dette navnet. For eksempel: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Koblet sammen med: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Gjenstår på denne telefonen";
  @override
  String get nieuweTelefoonUitleg =>
      "Noen ting blir ikke med i filen. Ordne dem her.";
  @override
  String get nieuweTelefoonHuis =>
      "Var husstanden din koblet sammen? Koble først fra den gamle telefonen, hvis det fortsatt går. Koble så denne telefonen sammen på nytt.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Koble denne telefonen";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "Fra ${datumKort(eind)} får du mindre for strømmen du leverer til nettet. Da hjelper denne appen deg mest.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'I dag' : 'I morgen'} $venster er strømmen mye dyrere enn vanlig.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'I dag' : 'I morgen'} betyr tidspunktet lite.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Mellom $van og $tot koster det deg penger å levere strøm til nettet. Bruk da mest mulig selv.";
  @override
  String get uurWilIk =>
      "Si fra at du vil ha dette";
  @override
  String get contractCheckAuto =>
      "Bilen er ikke regnet med. Den utgjør trolig den største forskjellen hos deg.";
  @override
  String get contractCheckGroot =>
      "Hjemmebatteriet og varmepumpen telles ikke med. Resultatet gjelder bare vaskemaskinen, oppvaskmaskinen og tørketrommelen.";
  @override
  String get tariefStaatOp =>
      "Står på årsoppgjøret ditt.";
  @override
  String tariefResultaat(String gap) =>
      "Å bruke strømmen selv er nå verdt ${approx(gap)} per kWh mer enn å levere den til nettet.";
  @override
  String get exportPerUur =>
      "Jeg får ny pris hver time for strømmen jeg leverer";
  @override
  String get exportPerUurUitleg =>
      "Appen regner da time for time med spotprisen. Gebyrer eller påslag fra strømleverandøren din kjenner appen ikke: beløpet er et anslag. Får du fast pris for strømmen du leverer? Da lar du dette være av.";
  @override
  String get uurTerugGeenBedrag =>
      "Du får ny pris hver time for strømmen du leverer. Appen kan bare regne ut beløpet for i dag, med dagens priser og din egen pris per kWh. Derfor ser du kWh her og ikke noe beløp.";
  @override
  String somUurTerug(String gap) =>
      "Du får ny pris hver time for strømmen du leverer. Appen sammenligner med et vanlig tidspunkt på dagen: din egen pris i snitt over dagen minus spotprisen i de solrike timene, vektet etter hvor mye sol det er da. I dag blir det $gap per kWh. Strømselskapets gebyrer for levering til nettet kjenner appen ikke.";
  @override
  String get tariefKostenHoe =>
      "Hvordan betaler du for å levere strøm?";
  @override
  String get tariefKostenPerKwh =>
      "Per kWh";
  @override
  String get tariefKostenVast =>
      "Fast beløp per måned eller trinn";
  @override
  String get tariefKostenVastUitleg =>
      "Et fast beløp regner appen ikke med per kjøring: én vask på sola endrer det ikke. Leverer du mindre, kan du likevel komme på et lavere trinn.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "Resten (${approxKwh(kwh)}) kommer fra nettet." : "Resten (${approxKwh(kwh)}): fra $from til $to.";
  @override
  String get autoOp1FaseMeer =>
      "På 1 fase kommer det mer fra taket ditt.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Bil: det er lite sol til overs ${today ? 'i dag' : 'i morgen'}. Må du lade likevel? Det er mest sol fra kl. $from til $to.";
  @override
  String get ampMinUitleg =>
      "Kan du ikke stille ladestrømmen lavere? Velg da den samme som over.";
  @override
  String get autoDeelsNet =>
      "En del kommer fra nettet.";
  @override
  String get autoZelf =>
      "Ja, ladeboksen min ordner det selv";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Varmtvann: sett varmtvannsprogrammet til varmepumpen på $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Valgt av appen: på en dag med værvarsel teller temperaturen. Fra 18\u00A0°C regner appen med ingenting, ved frost med hele effekten, og en del imellom.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Står bilen hjemme likevel? Da fra $from til $to med $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Batteriet ditt: i kveld ${approxKwh(kwh)}${ochtend ? ', nok til i morgen tidlig' : tot == null ? '' : ', nok til ${approx(tot)}'}";
  @override
  String accuVolRond(String tijd) =>
      "Batteriet ditt er fullt rundt $tijd. Etter det går sola di ut på nettet: det er det beste tidspunktet for apparatene dine.";
  @override
  String get accuVangtAlles =>
      "Batteriet ditt blir ikke fullt og tar alt. Da betyr tidspunktet lite.";
  @override
  String accuNietVol(String kwh) =>
      "Batteriet ditt blir ikke fullt: sola di legger ${approxKwh(kwh)} inn i det. Det du kjører om dagen, kommer rett fra taket ditt.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Bilen og varmtvannsberederen tar først ${approxKwh(kwh)} sol. Den går ikke inn i batteriet ditt."
          : car
              ? "Bilen tar først ${approxKwh(kwh)} sol. Den går ikke inn i batteriet ditt."
              : "Varmtvannsberederen tar først ${approxKwh(kwh)} sol. Den går ikke inn i batteriet ditt.";
  @override
  String get omvormerGrens =>
      "Vekselretteren din leverer høyst";
  @override
  String get omvormerGrensUitleg =>
      "Tomt = ingen grense. Effekten står på vekselretteren eller i appen til den.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Det er mye mer enn panelene dine til sammen ($panels). Stemmer tallet? En skrivefeil teller med i hver prognose.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Det er mye mindre enn panelene dine til sammen ($panels). Stemmer tallet? Appen regner da aldri med mer på en solrik dag.";
  @override
  String get basisVerbruik =>
      "Huset ditt bruker alltid omtrent";
  @override
  String leegIsAanname(String v) =>
      "Tomt = $v (valgt av appen).";
  @override
  String get avondVerbruik =>
      "Huset ditt bruker om kvelden omtrent";
  @override
  String get boilerVermogen =>
      "Effekten til berederen din";
  @override
  String get ogWegVerbruik =>
      "Når jeg er borte, per dag";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Mellom $van og $tot gir settet ditt ${approx(watt)} mer enn huset bruker. Godt tidspunkt for: lading eller et apparat opptil $watt.";
  @override
  String get balkonAllesZelf =>
      "Det settet ditt gir i dag, bruker huset allerede selv (kjøleskap, ruter). Du trenger ikke planlegge noe.";
  @override
  String get aannamesTitel =>
      "Hva regner appen med?";
  @override
  String get aannameEigen =>
      "Valgt av appen";
  @override
  String get aannameZelf =>
      "Fylt ut";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Huset ditt uten apparater: $thuis når noen er hjemme, $weg når ingen er hjemme og om natten.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Vekselretter: ingen grense fylt ut. Appen regner med effekten til panelene dine." : "Vekselretter: høyst $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Av strømmen fra panelene dine går ${percent(pct)} tapt i kabler, vekselretter og skitt på panelene. Det er standardverdien fra PVGIS (Europakommisjonen).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Bereder: $kw kW, $duur per dag.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Balkongsett: ingen effekt fylt ut. Appen regner med $watt. Det er grensen for balkongsett, ikke effekten til ditt eget sett."
          : "Balkongsett: høyst $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Her kan settet ditt levere høyst $watts watt til sammen.";
  @override
  String get stekkerRegelsVerschilt =>
      "Hvor mange watt som er tillatt, og om du selv kan koble det til, varierer fra land til land.";
  @override
  String get stekkerRegelsKnop =>
      "Se reglene der du bor";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Balkongsett: ingen effekt fylt ut. Appen regner med $watt${usual ? ', den vanlige størrelsen' : ''}. Hvor mange watt som er tillatt, varierer fra land til land.";
  @override
  String get aannameBron =>
      "Tall med kilde";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Hjemme på dagtid: ${overdag == null ? 'ulikt fra dag til dag' : overdag ? 'ja' : 'nei'}.${terug == null ? '' : " Hjemme igjen rundt $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Appen regner én oppvask i oppvaskmaskinen som omtrent $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "Appen regner én tørking i tørketrommelen som omtrent $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "Lenken kunne ikke åpnes. Adressen ligger nå på utklippstavlen.";
  @override
  String get controleTitel =>
      "Slik sjekker du det selv";
  @override
  String get controleOpbrengst =>
      "Dagens produksjon: sammenlign med appen til vekselretteren.";
  @override
  String get controleNet =>
      "Mindre sendt til nettet: se på måleren din.";
  @override
  String get controleBesparing =>
      "Besparelse: det er et anslag. Den kan du ikke måle.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Det du endrer her, lagres med en gang.';
  @override
  String get planVerandertVraag =>
      'Planen din endres. Fortsette?';
  @override
  String get doorgaanKnop =>
      'Fortsett';
  @override
  String gewijzigd(String wat) =>
      'Endret: $wat';
  @override
  String get ongedaanGemaakt =>
      'Angret.';
  @override
  String get paneelMinder =>
      'Ett panel færre';
  @override
  String get paneelMeer =>
      'Ett panel til';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: én gang mindre per uke';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: én gang mer per uke';
  @override
  String get anderDakVraag =>
      'Et annet tak også?';
  @override
  String get anderDakJa =>
      'Ja, et annet tak';
  @override
  String get zelfdePanelen =>
      'Nei, samme paneler';
  @override
  String get vorigeInstellingenTerug =>
      'Gjenopprett de forrige innstillingene';
  @override
  String get vorigeInstellingenUitleg =>
      'Du får tilbake innstillingene du hadde før du tok over de nye. Det kan du gjøre i 24 timer.';
  @override
  String get terugzetten =>
      'Sett tilbake';
  @override
  String get allesWissen =>
      'Slett alt og begynn på nytt';
  @override
  String get nietAllesGewist =>
      'Ikke alt kunne slettes. Prøv igjen.';
  @override
  String get allesWissenUitleg =>
      'Innstillingene og besparelsen din på denne telefonen forsvinner. Kjøpet ditt beholder du.';
  @override
  String get wissenKnop =>
      'Slett';
  @override
  String get nlVoorlichting =>
      'nederlandsk forbrukerinformasjon';
  @override
  String get woordenlijstTitel =>
      'Ordliste';
  @override
  String get paarDagenWeg =>
      'Jeg er borte noen dager…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Nettomåling',
            'Strøm du leverer, blir trukket fra strøm du tar fra nettet.'),
        ('Gebyr for salg av strøm',
            'Det strømleverandøren tar for strøm du leverer til nettet.'),
        ('Wp og kWp',
            'Watt-peak: det et solcellepanel gir i en fast test i sterk sol (1000\u00A0W/m², 25\u00A0°C). Ute er det oftest litt mindre, på en kald og klar dag noen ganger mer. 1 kWp er 1000 Wp.'),
        ('Vekselretter',
            'Boksen som gjør strømmen fra panelene brukbar i huset.'),
        ('Kapasitetstariff',
            'Du betaler også for det høyeste forbruket ditt på ett tidspunkt, ikke bare for det samlede.'),
        ('Dynamisk strømavtale',
            'Prisen på strømmen din endres hver time eller hvert kvarter, med prisen på strømmarkedet.'),
        ('Betaling for solgt strøm',
            'Det du får for hver kWh du leverer til nettet.'),
        ('Kjøring',
            'Én gang et apparat går, for eksempel én vask.'),
        ('Din egen sol',
            'Strøm fra dine egne solcellepaneler som du bruker selv med en gang.'),
        ('Spotpris',
            'Prisen på strøm på strømmarkedet, uten avgifter og uten påslaget til strømleverandøren.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Sola er tilbake';
  @override
  String get meldingenUit => 'Varsler er slått av';
  @override
  String get hulpTandwiel =>
      'Med «Innstillinger» mener vi her innstillingene på telefonen (tannhjulet), ikke innstillingene i SunMoment.';
  @override
  String get hulpLaatZien =>
      'Får du det ikke til? Vis denne skjermen til noen som hjelper deg.';
  @override
  String get hulpAndereTelefoons => 'Andre telefoner';
  @override
  String get testNietGezien => 'Så du det ikke?';
  @override
  String get watTeldeMee => 'Dette ble talt med';
  @override
  String get weggehaald => 'Fjernet';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} fra ${balkon ? 'balkongsettet ditt' : 'taket ditt'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} ekstra fra ${balkon ? 'balkongsettet ditt' : 'ditt eget tak'} på grunn av tidspunktet";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Denne kjøringen får ${approxKwh(kwh)} fra ${balkon ? 'balkongsettet ditt' : 'taket ditt'}: ${approxPercent(pct)} av det den bruker.";
  @override
  String waaromTijdstip(String kwh) =>
      "Forskjellen, ${approxKwh(kwh)}, er ekstra på grunn av tidspunktet. Det teller som besparelse.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Disse kjøringene bruker ${approxKwh(kwh)} av de ${withKwh(over)} som er til overs.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Ventet ${isToday ? 'i dag' : 'i morgen'}: ${approxKwh(kwh)} fra balkongsettet ditt";
  @override
  String get batterijNietOplost =>
      "Dette hjelper ikke batteriet ditt mot: når det er fullt, går resten ut på nettet. På en grå dag blir det ikke fullt; da teller direkte sol. Og en tung kjøring om kvelden tømmer det før natten.";
  @override
  String get batterijNetLaden =>
      "Appen regner ennå ikke med lading fra nettet.";
  @override
  String get batterijNetLadenStand =>
      "Lader det fra nettet om natten? Skriv da inn om morgenen hvor fullt det er, under «$accuStandVraag».";
  @override
  String get accuBruikbaarHulp =>
      "I appen til batteriet ditt heter dette ofte reserve. Reserve på ${percent(10)}? Velg ${percent(90)}. Er størrelsen allerede den brukbare delen? Velg ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Mer om batteriet ditt";
  @override
  String get onlineThuisnetwerk =>
      "Appen leser de tilkoblede enhetene dine i ditt eget hjemmenettverk mens appen er åpen. Det går ikke via internett. Derfor står det ikke i denne listen.";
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
      "rundt $tijd";
  @override
  String ogRendement(int pct) =>
      "Av det som går inn i batteriet ditt, kommer omtrent ${percent(pct)} ut igjen. Tallet er fra én produsent av litiumbatterier (Tesla Powerwall 3, datablad 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Av det som går inn i blybatteriet ditt, kommer omtrent ${percent(pct)} tilbake. Tallet er fra en studie for USAs energidepartement (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Valgt av appen: uten sol bruker huset $avondKw\u00A0kW om kvelden og $nachtKw\u00A0kW om natten.${warmtepompKw == null ? '' : " Varmepumpen din teller også med etter sola: omtrent $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Med hjemmebatteriet ditt teller dette som besparelse: det huset henter mindre fra nettet enn med kjøringen på et vanlig tidspunkt (en start mellom $van og $tot). Appen regner det ut per halvtime, med batteriet ditt.";
  @override
  String get geldBatterijOnbekend =>
      "Du har et hjemmebatteri, men appen vet ikke hvor stort det er. Derfor står det ikke noe beløp her. Fyll inn størrelsen under $instellingen → $grpPlaatsPanelen → $grpDak; da regner appen med batteriet ditt.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Trengs ikke";
  @override
  String timerZetVanaf(String tijd) =>
      "Still timeren fra kl. $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Du trenger ikke gjøre noe nå. Kl. $tijd får du et varsel.";
  @override
  String get landGewijzigdPrijzen =>
      "Land endret. Prisene dine er slettet.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Denne oversettelsen er ikke kontrollert ennå. Ser du en feil? Si gjerne fra.';
  @override
  String get nogNietNagekeken => 'ikke kontrollert ennå';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Med alt medregnet betaler du da i snitt $prijs per kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Med alt medregnet får du da betalt: i snitt $prijs per kWh.";
  @override
  String get autoNaApparaten =>
      "Start ladingen når de andre apparatene dine er ferdige, ikke samtidig.";
  @override
  String get uurprijsGeenBedrag =>
      "Med timepriser er en kWh verdt noe forskjellig hver time. Appen kjenner ikke de prisene for stedet ditt ennå. Derfor ser du kWh og ikke noe beløp.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Din pris under kjøringen, med alt medregnet: i snitt $prijs per kWh. På et vanlig tidspunkt ($van–$tot) den dagen: i snitt $gewoon.";
  @override
  String get tipEigenDroger =>
      "Regnet med tørketrommelen din (se $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Med solceller planlegger appen etter din egen sol: i solrike timer er din egen strøm billigst. På grå dager ser du i appen til strømleverandøren din.";
  @override
  String get uurGeenLeverancier =>
      "Se de billige timene i appen til strømleverandøren din.";
  @override
  String get uurKiesZelf =>
      "Velg de billige timene dine selv";
  @override
  String get salderenGestoptTitel =>
      "Nettomålingen er stoppet";
  @override
  String get salderenGestoptTekst =>
      "Solstrøm du bruker selv, er nå verdt mer enn strøm du selger. Fyll inn den nye betalingen og gebyret per solgt kWh, så stemmer beløpet.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Dager i prøveperioden din der appen hadde en plan for deg: $dagen. Du har ikke trykket på noen kjøring ennå. Derfor er ingen besparelse talt.";
  @override
  String get nooitVanzelf =>
      "Du trenger ikke å gjøre noe. Du blir aldri belastet automatisk.";
  @override
  String get koopGratisDal =>
      "Fortsatt gratis: dagens billige timer.";
  @override
  String koopVia(String winkel) =>
      "Du betaler én gang, via $winkel. Ingenting fornyes automatisk.";
  @override
  String get proefWinkelWeg =>
      "App Store svarer ikke akkurat nå. Derfor kan ikke prøveperioden starte ennå. Sjekk at du har internett og er logget inn i App Store.";
  @override
  String get herstelNogNiets =>
      "Fant ikke noe kjøp ennå. Prøv igjen om et minutt. Sjekk også at du er logget inn med kontoen du kjøpte med.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Hvilke apparater, og hvilken timer?";
  @override
  String get toonMijnPlan =>
      "Vis planen min";
  @override
  String get timerKlaarOverUitleg =>
      "Du velger hvor mange timer det skal gå før programmet er ferdig.";
  @override
  String get timerStartOverUitleg =>
      "Du velger hvor mange timer det skal gå før programmet begynner (utsatt start).";
  @override
  String get timerEindtijdUitleg =>
      "Du velger hvilket klokkeslett programmet skal være ferdig.";
  @override
  String get timerGeenUitleg =>
      "Du slår på maskinen selv. Appen sier når.";
  @override
  String get timerHulpKnop =>
      "Hvordan ser jeg det på maskinen min?";
  @override
  String get timerHulpTitel =>
      "Hvordan stiller jeg inn timeren?";
  @override
  List<String> get timerHulpStappen => [
        "Fyll maskinen og velg programmet.",
        "Trykk på knappen med den lille klokken til tallet stemmer med det appen sier.",
        "Trykk på start. Maskinen venter og begynner av seg selv. Trykk deretter på «$timerGezet» i appen.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Slik kjenner du det igjen: du kan ikke velge kortere tid enn programmet tar. Velger du 3 timer, er det ferdig om 3 timer.";
  @override
  String get timerHerkenStartOver =>
      "Slik kjenner du det igjen: kan du velge kortere tid enn programmet tar, for eksempel 1 time? Da har du denne timeren. Velger du 3 timer, begynner det om 3 timer.";
  @override
  String get timerHulpMerk =>
      "Hvert merke kaller det noe eget: utsatt start, sluttid, ferdig om. Usikker? Se i bruksanvisningen til maskinen.";
  @override
  String get zoLaten =>
      "La det være";
  @override
  String get geenMeldingen =>
      "Nei, ingen varsler";
  @override
  String get meldingenLaterAan =>
      "Kan alltid slås på under $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Vil du ha et varsel om dette om morgenen?";
  @override
  String get plaatsTypHint =>
      "Skriv de første bokstavene";
  @override
  String get plaatsNietGevonden =>
      "Står ikke bygda di på listen? Velg det nærmeste større stedet. Det er nøyaktig nok.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: du trenger ikke gjøre noe i kveld. Still timeren i morgen tidlig.';
  @override
  String get testMeldingKnop => 'Send et prøvevarsel';
  @override
  String testMeldingTitel(String titel) => 'Eksempel: $titel';
  @override
  String get testMeldingUitleg =>
      'Dette er en prøve: slik ser morgenvarselet ditt ut.';
  @override
  String get testMeldingGestuurd =>
      'Prøvevarsel sendt. Ser du det ikke? Se under «$hulpMelding».';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'Prøvevarselet kunne ikke sendes.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Hjemme og borte";
  @override
  String get stilleUrenTitel =>
      "Ikke planlegg mens du sover";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Fra $from til $to.";
  @override
  String get thuisKortIemand =>
      "Noen hjemme på dagtid";
  @override
  String get thuisKortWeg =>
      "Ingen hjemme på dagtid";
  @override
  String thuisKortVanaf(String tijd) =>
      "Hjemme fra $tijd";
  @override
  String get thuisKortPerDag =>
      "Ulikt per ukedag";
  @override
  String get stilleUrenAanKort =>
      "ikke mens du sover";
  @override
  String wegKort(String datum) =>
      "borte t.o.m. $datum";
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
      "I Danmark legger appen selv til nettselskapets nettleie for hver time. Ikke skriv den inn her.";
  @override
  String get allInNettariefKies =>
      "I Danmark legger appen til nettselskapets nettleie for hver time. Velg først nettselskapet ditt under $instellingen → $stroomEnPrijs. Inntil da ser du ingen beløp.";
  @override
  String get meldingOplossen =>
      "Fiks det";
  @override
  String get batterijVooraf =>
      "Telefonen din begrenser batteribruken til denne appen. Et varsel kan da komme for sent eller ikke i det hele tatt. Sett appens batteribruk til «Ubegrenset».";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Du kan også starte prøveperioden senere, når sola er tilbake.${zon ? ' Inntil da er dagens mest solrike tidspunkt fortsatt gratis.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "I prøveperioden din på $dagen dager er det ennå ikke telt noen kjøring eller tips: det var lite sol.";
  @override
  String proefNietsGeteld(int dagen) =>
      "I prøveperioden din på $dagen dager er det ennå ikke telt noen kjøring eller tips.";
  @override
  String get thuisWisselt =>
      "Varierer fra dag til dag";
  @override
  String get thuisWisseltDagen =>
      "Trykk på dagene da noen er hjemme på dagtid.";
  @override
  String get thuisWisseltMeer =>
      "Et eget klokkeslett for hver dag velger du under $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Helst ikke om natten?";
  @override
  String get nieuwTijden =>
      "Appen velger nå starttidene dine mer nøyaktig. De kan derfor være annerledes enn du er vant til.";
  @override
  String get nieuwOverdagWeg =>
      "Ingen hjemme på dagtid? Appen sier nå hva du bør gjøre før du går, og når du kommer hjem.";
  @override
  String get nieuwAutoZon =>
      "Bilen din får nå oftere en ladetid på din egen sol.";
  @override
  String get nieuwLangApparaat =>
      "En bassengpumpe eller et annet apparat som går i timevis, får nå de mest solrike timene.";
  @override
  String get nieuwTimerStap =>
      "Går timeren din i trinn på 2 eller 3 timer? Det kan du nå oppgi ved apparatene dine. Da passer rådet til timeren.";
  @override
  String get nieuwKoppelenZon =>
      "Nytt: koble til måleren, vekselretteren eller hjemmebatteriet, som regel på ditt eget wifi. Da viser appen hva panelene faktisk gir akkurat nå, og hva som er til overs.";
  @override
  String get nieuwKoppelenAccu =>
      "Nytt: koble til vekselretteren eller batteriet, som regel på ditt eget wifi. Da viser appen hvor fullt batteriet faktisk er akkurat nå, og hva panelene gir.";
  @override
  String get nieuwKoppelenMeter =>
      "Nytt: koble til den smarte måleren på ditt eget wifi. Da viser appen hva hjemmet ditt tar fra nettet akkurat nå. Bare lesing, bare hjemme.";
  @override
  String get nieuwGrafieken =>
      "Nytt under «$meerKnop»: $grafiekTitel. Der ser du hva de tilkoblede enhetene har målt, også per dag.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Nytt under «$meerKnop»: $grafiekTitel. Der ser du dagens strømpriser, og morgendagens så snart de er kjent.";
  @override
  String get nieuwHuisgenoten =>
      "Husstanden kobles nå sammen med en invitasjon som virker i 10 minutter. En telefon som allerede er koblet til, godkjenner den nye. Deretter deler dere også de tilkoblede enhetene og det de måler.";
  @override
  String get nieuwSleutels =>
      "Nytt: enhetsnøklene kan bli med i sikkerhetskopien, kryptert med en passordfrase bare du kjenner. Da trenger du ikke koble til enhetene dine på nytt på en ny telefon.";
  @override
  String get nieuwJapan =>
      "Nytt i Japan: appen kjenner nå strømprisene fra JEPX for området ditt. Endrer prisen seg hver time? Velg da «$contractUur».";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Hvor stort er hjemmebatteriet ditt?";
  @override
  String get accuWeetNiet =>
      "Vet ikke";
  @override
  String get accuZonderGrootte =>
      "Uten størrelsen anslår ikke appen kvelden. Størrelsen står i batteriets app eller bruksanvisning.";
  @override
  String get accuHint =>
      "Fyll inn størrelsen, så anslår appen kvelden.";
  @override
  String get accuBruikbaar =>
      "Brukbar del";
  @override
  String get accuRendement => "Virkningsgrad inn og ut (fra databladet)";
  @override
  String get accuVermogen =>
      "Lading og utlading, opptil";
  @override
  String accuStandaard(String v) =>
      "Vet du ikke? La det stå: appen regner da med $v.";
  @override
  String get accuStandVraag =>
      "Hvor fullt er det nå?";
  @override
  String accuStand(int pct, String tijd) =>
      "Nivå: ${percent(pct)} (kl. $tijd). Appen regner derfra.";
  @override
  String get accuUitlegTitel =>
      "Slik anslår appen batteriet ditt";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Appen regner per halvtime.\n\nBatteriet lades bare med sol som huset og de planlagte apparatene ikke bruker, og ikke raskere enn du har satt. Uten sol gir det strøm til huset: om kvelden $avondKw\u00A0kW, om natten $nachtKw\u00A0kW (valgt av appen). Av det som går inn, kommer omtrent ${percent(rt)} tilbake. Tallet er fra én produsent (Tesla Powerwall 3, datablad 2023); ditt batteri kan være annerledes. Vet ikke appen hvor fullt det er, bruker den gårsdagens anslag, ellers: tomt ved midnatt. Alt er et anslag.";
  @override
  String accuTot(String tijd) =>
      "Nok til omtrent kl. $tijd.";
  @override
  String get accuTotOchtend =>
      "Nok til morgenen.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: i kveld fra batteriet ditt, fra kl. $tijd";
  @override
  String accuAuto(String kwh) =>
      "Anslag: omtrent $kwh\u00A0kWh fra batteriet ditt. Det bilen tar, får ikke huset om natten.";
  @override
  String accuWhyStartStand(String kwh) =>
      "Ved midnatt var det omtrent $kwh\u00A0kWh i det: fra nivået du oppga.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "Ved midnatt var det omtrent $kwh\u00A0kWh i det: gårsdagens anslag.";
  @override
  String get accuWhyStartLeeg =>
      "Vi vet ikke hvor fullt det var: vi antar at det var tomt ved midnatt.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Batteriet ditt: $kwh\u00A0kWh, ${percent(pct)} brukbart, lading og utlading opptil $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "I dag lader sola det med omtrent $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Etter sola bruker huset omtrent $kwh\u00A0kWh av det (kjøleskap, lys).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: omtrent $kwh\u00A0kWh fra batteriet ditt.";
  @override
  String accuOverzicht(String kwh) =>
      "Fra batteriet til apparatene dine: omtrent $kwh\u00A0kWh egen sol (anslag).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Holdes utenfor dagens plan og varsler.';
  @override
  String get alGedaanUitleg =>
      'Telles ikke som en besparelse.';
  @override
  String get alGedaan =>
      'Allerede gjort';
  @override
  String get alGedaanNietGeteld =>
      'Allerede gjort. Telles ikke som en besparelse.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: passer ikke i dag. Du har valgt at ingenting skal planlegges mellom $van og $tot.'
          : '$naam: passer ikke i morgen. Du har valgt at ingenting skal planlegges mellom $van og $tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: i dag er ingen hjemme for å slå den på.'
          : '$naam: i morgen er ingen hjemme for å slå den på.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: passer i dag ikke inn i de billige timene på dagtid. Slå på når det passer deg."
          : "$naam: passer i morgen ikke inn i de billige timene på dagtid. Slå på når det passer deg.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: i dag ingen tid utenfor de dyre timene.'
          : '$naam: i morgen ingen tid utenfor de dyre timene.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'På 3 faser blir det for lite sol til overs i dag: det krever minst $kw.'
          : 'På 3 faser blir det for lite sol til overs i morgen: det krever minst $kw.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'På 1 fase går det fra $van til $tot, hvis ladeboksen eller bilen din kan det.';
  @override
  String widgetKlaar(String tijd) =>
      'ferdig $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop kan det gi. Hva det gir hos deg, ser du under $overzichtTitel etter noen uker.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Prøveperioden din har startet';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Appen kan nå virkelig hjelpe deg. Derfor starter den gratis prøveperioden din på $dagen dager i dag. Ville du bare prøve appen litt? Sett innstillingene ($pad) tilbake innen ${_plural(proberen, one: '$proberen dag', other: '$proberen dager')}, så teller ikke denne prøveperioden. Det kan du gjøre én gang.';
  @override
  String avondNachtStil(String van, String tot) =>
      'Du har slått på at ingenting skal planlegges mellom $van og $tot. Derfor kommer ikke dette varselet: appen planlegger da ingenting om natten.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      'Du har slått på at ingenting skal planlegges mellom $van og $tot. Dette varselet kommer bare for en billig natt utenom de timene.';
  @override
  String get stilleUrenAuto => 'Gjelder ikke bilen: den lader lydløst.';
  @override
  String get autoBoilerWarmtepompTitel => 'Bil, varmtvann og varmepumpe';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Varmepumpen din bruker selv sola i dag (${approx('$kw\u00A0kW')}). Det blir for lite igjen til apparatene dine.'
          : 'Varmepumpen din bruker selv sola i morgen (${approx('$kw\u00A0kW')}). Det blir for lite igjen til apparatene dine.')
      : 'Varmepumpen din bruker ${approx('$kw\u00A0kW')} av sola på dagtid. Tidene tar hensyn til det.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Ikke oppdatert: et annet hus er i bruk nå.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Denne koblingen hører til «$naam». Appen deler kjøringer og innstillinger bare mens det huset er i bruk.";
  @override
  String get huisAlleenZon =>
      "Bare kjøringer på sol teller. «Allerede gjort» ser resten av husstanden også, bare i dag. «Ikke i dag» er bare din. De ser også når du startet et apparat.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Overta innstillinger fra telefon $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Overta innstillinger fra telefon: $name";
  @override
  String get huisgenootVeranderd =>
      "Noen i husstanden endret noe. Overta det?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Satt annerledes på denne telefonen: $wat. Overtar du, erstattes dette også.';
  @override
  String get huisgenootBekijken =>
      "Se";
  @override
  String get pauzeSamenTitel =>
      "Pause";
  @override
  String get pauzeSamenUitleg =>
      "Ingen varsler en stund. Er du borte? Da får du heller ingen plan eller widget. Den siste kvelden kommer likevel varselet om dagen etter.";
  @override
  String get pauzeOokPlan =>
      "Heller ingen plan eller widget (jeg er borte)";
  @override
  String get huisToevoegenNog =>
      "Legg til enda et hus";
  @override
  String get jeGegevens =>
      "Ny telefon";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'Regnereglene er offentlige';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Hus";
  @override
  String get huisToevoegen =>
      "Legg til et hus til";
  @override
  String get huisToevoegenUitleg =>
      "For eksempel en hytte. Hvert hus har sitt eget sted, egne paneler, apparater og logg.";
  @override
  String get huisToevoegenKnop =>
      "Legg til";
  @override
  String get huisNaamDit =>
      "Navn på dette huset";
  @override
  String get huisNaamNieuw =>
      "Navn på det nye huset";
  @override
  String get huisNaamThuis =>
      "Hjemme";
  @override
  String get huisNaamVakantie =>
      "Hytte";
  @override
  String get huisNieuwStart =>
      "Det nye huset starter med de samme innstillingene, uten logg. Velg deretter husets sted og paneler i innstillingene ($grpPlaatsPanelen).";
  @override
  String huisWisselMislukt(String name) =>
      "Byttet gikk ikke. Du blir i $name. Prøv igjen senere.";
  @override
  String huisWisselVraag(String name) =>
      "Bytte til $name? Appen starter på nytt med innstillingene og loggen til det huset.";
  @override
  String get huisWisselen =>
      "Bytt";
  @override
  String get huisInGebruik =>
      "I bruk";
  @override
  String get huisHernoemen =>
      "Gi nytt navn";
  @override
  String get huisVerwijderen =>
      "Fjern hus";
  @override
  String huisVerwijderVraag(String name) =>
      "Fjerne $name? Innstillingene og loggen til det huset blir slettet. Det kan ikke angres.";
  @override
  String huisOpties(String naam) =>
      "Valg for $naam";
  @override
  String get huisAppBreed =>
      "Språk, varsler og kjøpet ditt gjelder alle hus. Husstanden hører til ett hus. En fil til en ny telefon inneholder alle husene.";
  @override
  String batterijAvond(String kwh) =>
      "Anslag: etter sola gir batteriet omtrent $kwh\u00A0kWh til kvelden.";
  @override
  String get batterijWhyTitel =>
      "Slik anslår vi batteriet ditt";
  @override
  String get batterijWhyRendement =>
      "Av sola som går inn, kommer omtrent 89\u00A0% ut igjen: en del tapes ved lading, en del ved utlading. Tallet er fra én produsent (Tesla Powerwall 3, datablad 2023). Batteriet ditt kan være annerledes.";
  @override
  String get batterijWhyOnzeker =>
      "Dette er et anslag: sola, det faktiske forbruket ditt og nivået i batteriet kan bli annerledes.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Bassengpumpe";
  @override
  String get ogGeneratorKnop =>
      "Aggregat";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Jeg kjører aggregatet i $duur ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Hvor lenge?";
  @override
  String get ogGeneratorKw =>
      "Hvor mange kW går inn i batteriet?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Teller den dagen som +$kwh\u00A0kWh, når batteriet er på det laveste. Det er dine egne tall.";
  @override
  String ogGenerator(String kwh) =>
      "Aggregat: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "I %";
  @override
  String get ogInVolt =>
      "I volt";
  @override
  String get ogVoltUitleg =>
      "Mål spenningen når batteriet verken har ladet eller levert strøm på 6 timer. For eksempel tidlig om morgenen, før sola står på panelene, med så mye som mulig slått av. Under belastning ser batteriet tommere ut enn det er. Tabellen er fra Trojan, for åpne blybatterier ved 25\u00A0°C. For AGM eller gel er det et anslag.";
  @override
  String get inAgenda =>
      "Legg til i kalenderen";
  @override
  String agendaTitel(String apparaat) =>
      "Slå på: $apparaat";
  @override
  String get agendaMislukt =>
      "Fant ingen kalender på denne telefonen.";
  @override
  String get csvKnop =>
      "Logg som regneark (CSV)";
  @override
  String get fooiUitleg =>
      "Driks hjelper med å betale serverne for været, strømprisene og deling med dem du bor med, og kostnadene for selve utviklingen, som GitHub. Slik forblir SunMoment uten reklame og uten konto, og gratis for den som ikke kan betale. Driks er frivillig: du får ikke noe ekstra for det.";
  @override
  String fooiKnop(String prijs) =>
      "Driks $prijs";
  @override
  String get fooiDank =>
      "Takk for driksen.";
  @override
  String get fooiMinder =>
      "Én færre";
  @override
  String get fooiMeer =>
      "Én til";
  @override
  String get fooiAantal =>
      "Antall";
  @override
  String get fooiAantalInPlay =>
      "Mer enn én? Velg antallet på betalingsskjermen i Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Din egen pris per kWh";
  @override
  String get allInUitleg =>
      "Med timepriser betaler du mer enn spotprisen. Skriv hva som kommer i tillegg per kWh, slik det står på regningen eller i avtalen: avgifter og påslaget til strømleverandøren, begge uten mva. Da ser du hva hver kjøring koster. Uten disse tallene ser du bare billig og dyrt. Tøm feltene for å slette prisen din.";
  @override
  String get allInBelasting =>
      "Avgifter per kWh (uten mva.)";
  @override
  String get allInOpslag =>
      "Påslag fra leverandøren per kWh (uten mva.)";
  @override
  String get allInBtw =>
      "Mva.";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Eksempel: ved en spotpris på $beurs per kWh betaler du $prijs per kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag med din pris";
  @override
  String get vergelijkFormule =>
      "Regn ut snittet med din egen pris";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Snitt av de $uren timene appen kjenner, der hver time teller like mye. Årsoppgjøret ditt er mer nøyaktig: der teller det når du faktisk brukte strøm.";
  @override
  String get voorproefTitel =>
      "Innmating per år";
  @override
  String get voorproefVeld =>
      "kWh matet inn i fjor (fra årsoppgjøret ditt)";
  @override
  String voorproefTekst(String kwh) =>
      "Du mater inn ${approxKwh(kwh)} i året.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Med $n× i uka på egen solstrøm leverer du ${approxKwh(kwh)} mindre til nettet i året. Det er et anslag.";
  @override
  String get voorproefStaffels =>
      "Noen leverandører tar betalt for innmating i trinn: over et visst antall kWh betaler du et høyere beløp. Din egen leverandør kan fortelle hvordan det er for deg.";
  @override
  String balkonTitel(int watt) =>
      "Hva gir $watt W på balkongen min?";
  @override
  String get balkonUitleg =>
      "Bare en prøve: innstillingene dine endres ikke. Appen regner med vanlige solcellepaneler på 430\u00A0Wp hver. Velg nedenfor hvor kraftig settet ditt er.";
  @override
  String get balkonRechtop =>
      "Loddrett (på balkongrekkverket)";
  @override
  String get balkonSchuin =>
      "Skrått (på bakken eller et flatt tak)";
  @override
  String balkonJaar(String kwh) =>
      "I et vanlig år ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "I dag, med været nå: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Så mye lager panelene. Du sparer bare på det huset bruker i det øyeblikket; resten går ofte til nettet uten betaling.";
  @override
  String get balkonNietOpgeslagen =>
      "Dette er et anslag i kWh. Ingenting er lagret. Appen regner med en balkong uten skygge. Faller det skygge på den, blir det mindre.";
  @override
  String get stroomkaartTitel =>
      "Pris per time";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Pris per time. Billig: $goedkoop. Dyrt: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Med din pris: fra ${approx(laag)} til ${approx(hoog)} per kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Hjemme per ukedag";
  @override
  String get weekroosterUitleg =>
      "For eksempel hjemme på mandag og på jobb på onsdag. Tørketrommelen og maskiner uten timer venter da til noen er hjemme.";
  @override
  String get weekroosterThuis =>
      "Hjemme";
  @override
  String get weekroosterWegWisselt =>
      "Borte, tiden varierer";
  @override
  String weekroosterWegTot(String tijd) =>
      "Borte, hjemme fra $tijd";
  @override
  String get weekroosterGelijk =>
      "Likt hver dag";
  @override
  String get huisInstellingenOvernemen =>
      "Overta innstillinger fra husstanden";
  @override
  String get huisInstellingenVraag =>
      "Overta innstillingene fra husstanden din?";
  @override
  String get huisInstellingenUitleg =>
      "Stedet, taket, apparatene, timerne, avtalen og prisene, nettselskapet og bilen blir som på den andre telefonen. Varslene, språket, «$grpThuisWeg», kjøpet og tilkoblingen forblir dine.";
  @override
  String get huisInstellingenKnop =>
      "Overta";
  @override
  String get huisInstellingenKlaar =>
      "Innstillinger overtatt";
  @override
  String get huisInstellingenFout =>
      "Det gikk ikke. Prøv igjen senere.";
  @override
  String get huisInstellingenDelen =>
      "Husstanden din får også stedet, taket, apparatene, timerne, avtalen, prisene og bilen din, kryptert, så de kan overta dem. Det skjer aldri av seg selv. De ser også navnet på denne telefonen.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Del innstillingene mine med husstanden";
  @override
  String wegVanTot(String van, String tot) =>
      "Borte fra $van til og med $tot";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Du er borte til og med $tot. Ingen plan og ingen varsler til da.${offGrid ? " Appen følger bare med på batteriet." : ""}";
  @override
  String get wegTerug =>
      "Jeg er tilbake";
  @override
  String get wegWidget =>
      "Du er borte";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Du er borte i morgen";
  @override
  String get dakPlatLiggend =>
      'Flatt liggende (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Flatt tak med øst og vest? Gjør det til to deler';
  @override
  String get warmtepompVraag =>
      'Varmepumpe til oppvarming';
  @override
  String warmtepompKw(String kw) =>
      'På dagtid om vinteren ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Et anslag. Om vinteren bruker en varmepumpe strøm også på dagtid. Den strømmen går først til varmepumpen, så det blir mindre sol igjen til apparatene dine. På mildere dager regner appen med mindre, på varme dager med ingenting. Hvor mye den bruker på dagtid, ser du kanskje i appen til varmepumpen. Ikke regn med varmtvann her. Det spør appen om ved varmtvannsberederen.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Billig i natt: $venster';
  @override
  String get avondmeldingNacht =>
      'Kveldsvarsel: billig natt';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Hva appen sender";
  @override
  String get privacyKopWeer =>
      "Vær";
  @override
  String get privacyKopHuisgenoten =>
      "Husstand";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Ingen konto. Appen sender oss ingenting vi kan lese.",
        "Bare en tilbakemelding som du selv sender, kommer fram til oss.",
        "Alle innstillingene dine blir på telefonen din, med mindre du kobler sammen husstanden din. Med en dynamisk strømavtale henter telefonen også prisfilen for prisområdet ditt hos Bunny.net.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Telefonen din spør selv om værvarselet (data fra værtjenester som den tyske DWD). Som ved enhver forespørsel på internett ser værkilden IP-adressen din.",
        "Værvarselet ditt er laget for ditt eget sted. Telefonen din henter et stort område fra våre egne værfiler hos Bunny.net og velger selv stedet ditt. Slik får ingen vite hvor du bor. Som ved enhver forespørsel på internett ser Bunny.net IP-adressen din, men ikke stedet ditt eller innstillingene dine.",
        "Bright Sky er bare en reserve: lykkes det ikke med våre egne værfiler, spør en Android-telefon Bright Sky om været. Bright Sky får da stedet ditt, avrundet til et område på ca. 10 km. Ikke på iPhone og iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Bare hvis du kobler sammen husstanden din.",
        "Da går listen din over hvilket apparat du startet når, og innstillingene for hjemmet ditt (sted, tak, apparater, avtale), kryptert via det lille skriptet vårt hos Bunny.net. I tillegg følger det med hvilket apparat du i dag har merket som «Allerede gjort». Det teller aldri som en besparelse.",
        "Vi kan ikke lese noe av dette. Noen i husstanden tar bare over innstillingene dine med én knapp, aldri automatisk.",
      ];
  @override
  String get privacyAllesLezen =>
      "Les alt";
  @override
  String get beloftesKop =>
      "Løfter du kan sjekke";
  @override
  String get belofteAccount =>
      "Ingen konto";
  @override
  String get belofteAccountCheck =>
      "Du oppretter ingen konto hos oss og logger aldri inn hos oss.";
  @override
  String get belofteTracking =>
      "Ingen sporing";
  @override
  String belofteTrackingCheck(String online) =>
      "I «$online» ser du appens siste forespørsler, og hvor de gikk.";
  @override
  String get belofteData =>
      "Dataene dine er dine";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: alle dataene dine i én fil.";
  @override
  String get belofteSom =>
      "Hver besparelse har en utregning";
  @override
  String get belofteSomCheck =>
      "Trykk på (i) ved en besparelse.";
  @override
  String get belofteOnafhankelijk =>
      "Uavhengig";
  @override
  String get belofteOnafhankelijkCheck =>
      "Ingen avtaler med strømselskaper. Ingen reklame, intet abonnement.";
  @override
  String get helpVerbeterenTitel =>
      "Hjelp til å forbedre SunMoment";
  @override
  String get helpVerbeterenKort =>
      "Send noen få tall – du ser dem først";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment har ingen sporingsprogramvare. Vil du hjelpe? Send da disse tallene. Du ser dem nedenfor, akkurat slik de havner i e-posten. Ingenting sendes automatisk: du sender e-posten selv, og du kan fjerne noe først.";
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
      "Alt er gratis for deg";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Du har ingen solcellepaneler og betaler samme pris hele dagen. Da er det ingenting å låse opp: alt i appen forblir gratis. Får du paneler, billige timer eller timepriser, kan du selv starte den gratis prøveperioden på $dagen dager her."
      : "Du har ingen solcellepaneler og betaler samme pris hele dagen. Da er det ingenting å låse opp: alt i appen forblir gratis. Får du paneler, billige timer eller timepriser, starter den gratis prøveperioden på $dagen dager da.";
  @override
  String get koopMens =>
      "Kjøpet ditt betaler for værvarslene og holder appen fri for reklame og uten SunMoment-konto.";
  @override
  String get vergelijkEenUitleg =>
      "Du betaler samme pris hele dagen. Ville en avtale med billige timer spare deg penger? Fyll inn prisene fra et tilbud du har funnet selv.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Prisen din nå: $prijs per kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Pris i de billige timene, alt inkludert";
  @override
  String get vergelijkDuur =>
      "Pris i de dyre timene, alt inkludert";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Fyll først inn din egen pris per kWh. Da kan appen sammenligne.";
  @override
  String get vergelijkEenAltijd =>
      "Med disse prisene er din egen pris alltid billigst.";
  @override
  String get vergelijkUrenAltijd =>
      "Med disse prisene er en avtale med billige timer alltid billigst. Selv prisen i de dyre timene er lavere enn din egen pris.";
  @override
  String vergelijkDrempel(int procent) =>
      "Billige timer sparer bare penger hvis du bruker mer enn ${percent(procent)} av strømmen din i de billige timene.";
  @override
  String get vergelijkUurUitleg =>
      "Du har en avtale med timepriser. Sammenlign det du i snitt betalte med én fast pris.";
  @override
  String get vergelijkGemiddeld =>
      "Betalt i snitt per kWh, alt inkludert (fra regningen din)";
  @override
  String get vergelijkVast =>
      "Fast pris å sammenligne med, alt inkludert";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Med timepriser betalte du ${approx(verschil)} mindre per kWh enn med denne faste prisen.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Denne faste prisen er ${approx(verschil)} per kWh lavere enn det du betalte med timepriser.";
  @override
  String get vergelijkGelijk =>
      "Med disse prisene koster det omtrent det samme.";
  @override
  String get vergelijkZonderPrijzen =>
      "Fyll inn begge prisene over, så sammenligner appen.";
  @override
  String get vergelijkGrens =>
      "Bare prisen per kWh teller her. Faste månedsbeløp og rabatter er ikke med; sammenlign dem selv. Appen nevner ingen strømleverandører.";
  @override
  String get prijzenVeranderdTitel =>
      "Har prisene dine endret seg?";
  @override
  String get prijzenVeranderdTekst =>
      "Priser kan endre seg, for eksempel i et nytt år eller med en ny avtale. Se på den siste regningen din. Med riktige priser stemmer beløpene i appen.";
  @override
  String get prijzenNakijken =>
      "Sjekk priser";
  @override
  String get prijzenKloppen =>
      "Stemmer fortsatt";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Regler og beløp for landet ditt sist sjekket ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Strøm og pris';
  @override
  String get zonnepanelenGeen =>
      'Solcellepaneler: ingen';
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
      'Hvor mye strøm bruker én kjøring?';
  @override
  String kwhStandaard(String v) =>
      'Vet du ikke? La det stå på $v.';
  @override
  String get drogerSoortVraag =>
      'Hva slags tørketrommel har du?';
  @override
  String get drogerCondens =>
      'Kondens- eller avtrekkstørketrommel';
  @override
  String get drogerWarmtepomp =>
      'Varmepumpetørketrommel';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'En varmepumpetørketrommel bruker mye mindre strøm. Vi regner med omtrent $kwh per kjøring. Det er et anslag: vet du det nøyaktig, kan du endre det nedenfor.';
  @override
  String get stilleUrenUitleg =>
      'Appen planlegger ingen kjøring i disse timene, heller ikke når strømmen er billigst. Fint av hensyn til naboene.';
  @override
  String get stilleUrenVan =>
      'Fra';
  @override
  String get wakkerUrenTitel =>
      'Når er du våken?';
  @override
  String get stilleUren2Titel =>
      'Også en hviletid på dagen';
  @override
  String get stilleUrenTot =>
      'Til';
  @override
  String get resetTitel =>
      'Én innstilling er tilbakestilt';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Ved oppstart kunne ikke appen lese én innstilling. Den er tilbakestilt til standard. Sjekk i Innstillinger at alt stemmer.' : 'Ved oppstart kunne ikke appen lese én innstilling under «$groep». Den er tilbakestilt til standard. Sjekk der i Innstillinger at alt stemmer.';
  // r4-c
  @override
  String get crashKaartTitel => 'Noe gikk galt';
  @override
  String get crashKaartTekst =>
      'Vil du sende en rapport? Du ser først hva den inneholder. Ingenting sendes av seg selv.';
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
  String get alGedaanTeltNiet => 'Allerede gjort, ikke på sol. Telles ikke som en besparelse.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: ikke i dag eller allerede gjort';
  @override
  String drogerMorgen(String tijd) => 'I morgen kl. $tijd passer tørketrommelen i sola.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'Om vinteren: søndag kveld ukens beste vaskedag, hvis det finnes en. Og på en solrik dag et varsel om morgenen.';
  @override
  String get meldingAvondSub =>
      'Kvelden før en solrik dag: hva du gjør klart til i morgen.';
  @override
  String meldingGemist(int n) =>
      'Morgenvarselet manglet ${_plural(n, one: 'én gang', other: '$n ganger')} de siste dagene. Ofte stopper telefonen appen for å spare batteri.';
  @override
  String get balkUitlegKnop => 'Hva betyr stolpene?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Sol og temperatur';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'I dag mest sol mellom $from og $to.'
          : 'I morgen mest sol mellom $from og $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Lite sol i dag.' : 'Lite sol i morgen.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Opptil $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'opptil $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Henger du klærne ute? Sol og varme hjelper. Appen vet ikke om det blir regn.';
  @override
  String somInJaar(int jaar, String som) => 'I $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Dataene dine i én fil';
  @override
  String get verhuisUitleg =>
      'Samle innstillingene og loggen din i én fil. Send den til deg selv, for eksempel på e-post eller til skyen din. Åpne den så her på den nye telefonen. Filen er også en kopi av dataene dine som du kan lese.\n\nFilen inneholder stedet ditt, så del den bare med deg selv. Husstandens nøkkel er ikke med: koble den nye telefonen på nytt. Kjøpet får du tilbake med «$herstelKnop» under $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Lag og del fil';
  @override
  String get verhuisOpenen =>
      'Åpne fil';
  @override
  String get verhuisVervangVraag =>
      'Flytte data hit?';
  @override
  String get verhuisOverzetten =>
      'Flytt';
  @override
  String get verhuisKlaar =>
      'Ferdig: dataene dine er nå på denne telefonen.';
  @override
  String get verhuisFoutGeenBestand =>
      'Dette er ikke en fil fra SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Filen kommer fra en nyere versjon av SunMoment. Oppdater appen først.';
  @override
  String get verhuisFoutKapot =>
      'Filen er skadet. Velg en annen fil fra SunMoment, for eksempel en eldre sikkerhetskopi, eller lag en ny fil.';
  @override
  String get verhuisGeenDeelscherm =>
      'Deling virker ikke på denne telefonen.';
  @override
  String get verhuisHuizenOntbreken =>
      "Merk: bare huset i bruk er i denne filen.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: dataene mine';
  @override
  String get verhuisNotitie =>
      'Innstillingene og loggen din fra SunMoment. Åpne SunMoment på den nye telefonen og trykk på «$alElders → $verhuisStart» på den første skjermen. Eller senere: $instellingen → $grpApp → $jeGegevens. Den inneholder stedet ditt: del den bare med deg selv.';
  @override
  String get verhuisStart =>
      'Ny telefon eller en sikkerhetskopi? Hent tilbake dataene dine';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Skygge på balkongpanelet?'
      : 'Skygge på taket?';
  @override
  String get schaduwUitleg =>
      'Står det et tre eller et hus foran sola? Velg til hvilken tid eller fra hvilken tid panelene ligger i skygge. I de timene regner appen bare med lys fra himmelen, ikke med selve sola. Skyggen flytter seg med årstidene, så dette er et anslag.';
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
      '$kwh ${_plural(kwh, one: 'kilowattime', other: 'kilowattimer')}';
  @override
  String get autoKlaarVraag =>
      'Når må bilen være full?';
  @override
  String get autoKwhVraag =>
      'Hvor mye lader du vanligvis?';
  @override
  String get autoKwhUitleg =>
      'Omtrent hvor mange kWh en vanlig lading fyller på batteriet. Mange biler og ladebokser viser dette etter ladingen. Vet du det ikke, nevner appen hele den billige perioden.';
  @override
  String get autoKwhWeetNiet =>
      'Vet ikke';
  @override
  String get autoKwhAnders =>
      "Annen mengde";
  @override
  String get autoZelfZetten =>
      'Appen starter ikke ladingen selv. Still inn tiden i appen til bilen eller på ladeboksen.';
  @override
  String get autoTijdMaaktNietUit =>
      "Bil: prisene er nesten like fra time til time. Tidspunktet gjør (nesten) ingen forskjell for regningen.";
  @override
  String get autoPrijzenNogNiet =>
      "Bil: timeprisene fram til klokkeslettet bilen skal være full, er ikke klare ennå. De kommer som regel i løpet av ettermiddagen eller kvelden.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Innstillingene og loggen på denne telefonen blir byttet ut med dem fra filen.'
      : 'Innstillingene og loggen på denne telefonen blir byttet ut med dem fra filen fra ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Husstanden din vil merke det: kjøringene fra denne telefonen blir erstattet.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Bare huset $naam blir erstattet. De andre husene dine blir som de er.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "De andre husene i filen blir ikke lagt til: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "De andre husene i filen blir lagt til: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Bil: lad fra $from til $to. Da er strømmen billigst.'
          : 'Bil: lad fra $from til $to ($kwh\u00A0kWh). Da er strømmen billigst.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Bil: strømmen er like billig hver time fram til $to. Lad når det passer deg.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Bil: lad fra $from til $to ($kwh\u00A0kWh). De billige timene alene er ikke nok til det.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Bil: det er ikke nok tid til $kwh\u00A0kWh før $to. Lad fra $from til $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Det rekker til omtrent $fits\u00A0kWh. Vil du ha mer? Sett tidspunktet bilen må være full, senere under $waar.';
  // top10-c
  @override
  String get feedbackZin =>
      'Denne setningen er feil';
  @override
  String get feedbackZinUitleg =>
      'Er det en setning i appen som er feil eller høres rar ut? Skriv den av nedenfor, og skriv hvordan den blir bedre. Språket ditt og navnene på de siste skjermene sendes med; du ser dem nedenfor.';
  @override
  String get feedbackZinSjabloon =>
      'Setningen i appen:\n\nSlik er den bedre:\n';
  @override
  String get maandDelenTip =>
      'Del som bilde';
  @override
  String get deelPlaatjeUitleg =>
      'Det er dette bildet du deler. Det står ikke noe navn eller sted på det.';
  @override
  String get deelOpPlay =>
      'SunMoment · på Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · i App Store';
  @override
  String get weerdataKortZonder =>
      'Vær: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Fra ${weekdagLang(weekday)} blir det knapt med strøm på batteriet ditt.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Fra ${weekdagLang(weekday)} blir det knapt med strøm på batteriet ditt. Vask heller på ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'En kWh koster da $at, på et vanlig tidspunkt $normal. Det er ikke billigere, så appen teller ingen besparelse her.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Vinter: lite sol';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Balkongsettet ditt får lite sol til omtrent ${maandNaam(maand)}. På en solrik dag ser du likevel det beste tidspunktet her.'
      : 'Panelene dine får lite sol til omtrent ${maandNaam(maand)}. På en solrik dag ser du likevel det beste tidspunktet her.';
  @override
  String netTip(String van, String tot) =>
      "Bra for strømnettet: bruk så lite strøm som mulig mellom $van og $tot. Lys, TV og PC er ikke noe problem.";
  @override
  String get netTipBron =>
      'Kilde: nederlandske myndigheter (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'Åpnes i nettleseren';
  @override
  String get nieuwTitel =>
      'Hva er nytt';
  @override
  String get nieuwTekst =>
      "Nå kan du koble til måleren, vekselretteren eller hjemmebatteriet ditt, som regel på ditt eget wifi. Da ser du hva som faktisk skjer akkurat nå, også i grafer under «$meerKnop».";
  @override
  String get onlineTitel =>
      'Hva gjorde appen på nett?';
  @override
  String get onlineUitleg =>
      'De siste 50 gangene appen hentet eller sendte noe over internett. Listen blir på telefonen din. Står det «Mislyktes»? Det er normalt hvis du var uten internett en stund. Appen prøver igjen senere. Bunny.net og Bright Sky er serverne der appen henter været og prisene. Ikke i denne listen: kjøp, driks og vurderinger. Det ordner telefonen din selv med Google Play eller App Store.';
  @override
  String get onlineLeeg =>
      'Ingenting ennå.';
  @override
  String get onlineWissen =>
      "Tøm listen";
  @override
  String get onlineVaakGelezen =>
      "Det appen leser på nett hvert minutt, for eksempel en enhet via internett, står her bare de siste 10 gangene.";
  @override
  String get onlineWeerBestanden =>
      'Vær (egne værfiler, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Vær (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Strømpriser (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Nettleie (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Sendt: et stort område rundt stedet ditt (omtrent på størrelse med et land). Ikke der du bor.';
  @override
  String get onlineStuurtPlaats =>
      'Sendt: stedet ditt, avrundet til omtrent 10 km, og datoen';
  @override
  String get onlineStuurtZone =>
      'Sendt: prisområdet ditt og datoen';
  @override
  String get onlineStuurtNetbedrijf =>
      'Sendt: nettselskapet ditt';
  @override
  String get onlineStuurtNiets =>
      'Sendt: ingenting om deg';
  @override
  String get onlineStuurtHuis =>
      'Sendt: en tilfeldig kode for husstanden og for denne telefonen (ikke telefonnummeret ditt) og et kontrolltall. Resten er kryptert.';
  @override
  String get onlineGelukt =>
      'Fullført';
  @override
  String get onlineNietNieuw =>
      'Fullført, ingenting nytt';
  @override
  String get onlineMislukt =>
      'Mislyktes';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Gebyr per solgt kWh';
  @override
  String get tariefKostenVraag =>
      'Hva betaler du per kWh du selger til nettet? Betaler du ingenting, la feltet stå tomt.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'Det er mer enn strømprisen din. Mener du $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Så lenge du har nettomåling, sparer hver kWh du bruker selv, gebyret for salg: rundt $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Så lenge du har nettomåling, sparer du bare litt ved å velge riktig tidspunkt. Betaler du gebyr for å selge strøm? Skriv det inn under «Strømprisen din».';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Med din pris sparer hver kWh du bruker selv, nå $now (gebyr for salg) og fra $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Med din pris: å kjøpe strøm koster $prijs per kWh, å selge gir $terug og koster $kosten. Hver kWh du bruker selv, sparer altså $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Så lenge du har nettomåling, blir det du selger, trukket fra det du kjøper. Men gebyret betaler du for alt du selger. Hver kWh du bruker selv, sparer altså $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Gebyr for salg av strøm: beløpet du selv skrev inn, fra årsoppgjøret eller prislisten.';
  @override
  String get waarom =>
      'Hvorfor?';
  @override
  String get waaromMoment =>
      'Hvorfor dette tidspunktet?';
  @override
  String waaromVan(String naam) =>
      '$naam: hvorfor dette tidspunktet?';
  @override
  String get zoRekenenWe =>
      'Slik regner vi';
  @override
  String get bronnenKop =>
      'Kilder';
  @override
  String get weerBronHint => 'Viser værkilden';
  @override
  String get alleBronnen =>
      'Alle kilder';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'På et vanlig tidspunkt (start mellom $van og $tot) er det ${approxKwh(kwh)} i snitt (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Appen sammenligner starttider med en halvtimes mellomrom og velger starten der sola dekker kjøringene best.';
  @override
  String get regelNaWas =>
      'Tørketrommelen starter først når vaskemaskinen er ferdig.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Den får ikke lenger plass i den mest solrike delen av dagen. Etterpå dekker sola fortsatt ${approxPercent(pct)}; fra ${percent(min)} planlegger appen den likevel.';
  @override
  String get regelNaElkaar =>
      'To apparater varmer aldri opp samtidig: det neste starter etter at det forrige har varmet opp.';
  @override
  String regelTimerPast(String uren) =>
      'Timeren din når høyst $uren fram; dette tidspunktet er innenfor.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Timeren din når høyst $uren fram. Derfor stiller du den fra $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Du sa at noen er hjemme på dagtid.'
      : 'Du sa at ingen er hjemme på dagtid. Da starter timeren kjøringen, og tørketrommelen går bare når noen er hjemme.';
  @override
  String regelThuiskomst(String tijd) =>
      'Du kommer hjem rundt $tijd: da er kjøringen akkurat ferdig.';
  @override
  String get regelOffGrid =>
      'Off-grid: appen planlegger bare det batteriet og vekselretteren din tåler.';
  @override
  String waaromSchatting(String tijd) =>
      'Anslag fra værvarselet fra $tijd. Jo lenger fram, jo mer usikkert.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'På det beste tidspunktet gir panelene dine bare ${approxKwh(kwh)} mer egen sol enn på et vanlig tidspunkt. Under $grens\u00A0kWh nevner appen ikke noe tidspunkt.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag kan en vask få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgen'} ${approxKwh(kwhNu)}. Appen sier bare «vent» når en senere dag gir minst $grens\u00A0kWh mer.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Med din pris: å kjøpe strøm koster $prijs per kWh, å selge gir $terug. Hver kWh du bruker selv, sparer altså $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Du har ikke lagt inn din egen pris. Appen regner med anslaget for landet ditt: en kWh du bruker selv, sparer $bereik. Vi tar den lave enden: $laag.';
  @override
  String get bronSchatting =>
      'Anslag for landet ditt: SunMoments egen undersøkelse av strømpriser og betaling for solgt strøm (oktober–november 2026).';
  @override
  String get somNietGeteld =>
      'Ikke regnet med: resten av strømforbruket ditt, og hva et hjemmebatteri gjør.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Bare kjøringer du merket med «$aan» eller «$timer», teller.';
  @override
  String somBeurten(int n, String kwh) => _plural(n, one: '$n kjøring: til sammen ${approxKwh(kwh)} ekstra egen sol.', other: '$n kjøringer: til sammen ${approxKwh(kwh)} ekstra egen sol.');
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Vanlig tidspunkt ($van–$tot): i snitt $prijs per kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Vanen din ($uren): i snitt $prijs per kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam på det planlagte tidspunktet: i snitt $prijs per kWh.';
  @override
  String get somPrijzenEigen =>
      'Priser: de du selv la inn.';
  @override
  String somPrijzenVast(String bron) =>
      'Priser: de faste prisene for disse timene ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "I dag" : "I morgen"} fra $van til $tot kan prisen bli negativ. Det er et anslag, så det er ikke sikkert. Det som uansett må kjøre, kan kjøre da.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Prisen kan være negativ nå, til $tot. Det er et anslag, så det er ikke sikkert. Det som uansett må kjøre, kan kjøre nå.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Mellom $van og $tot kan prisen bli negativ: da kan det koste deg penger å levere strøm til nettet. Bruk da mest mulig selv.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Anslått pris under kjøringen: i snitt $prijs per kWh, trolig mellom $lo og $hi. På et vanlig tidspunkt ($van–$tot) den dagen: i snitt $gewoon. Et anslag, ikke spotprisen.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Spotpris under kjøringen: i snitt $prijs per kWh. På et vanlig tidspunkt ($van–$tot) den dagen: i snitt $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Med nettselskapets nettleie, uten avgifter og strømleverandørens påslag.'
      : 'Uten avgifter, nettleie og strømleverandørens påslag.';
  @override
  String regelWakker(String van, String tot) =>
      'Det du slår på selv, og tørketrommelen, planlegger appen bare mellom $van og $tot.';
  @override
  String get regelGoedkoopst =>
      'Appen velger det billigste tidspunktet som fortsatt går.';
  @override
  String get somGoedkoopBeurt =>
      'For hver kjøring ser vi på prisforskjellen: prisen vi sammenligner med minus prisen på selve tidspunktet. Den forskjellen ganger kjøringens kWh er besparelsen din. Vi regner med dine egne priser fra da du merket den.';
  @override
  String get somTip =>
      'Per tips: kWh fra kilden × din egen pris.';
  @override
  String somMetUren(String som) =>
      'Med de billige timene dine: $som';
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
      'Sol: ${approxKwh(zon)}. Fast forbruk: ${approxKwh(vast)}. Planlagte kjøringer: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Batteri: ${approxKwh(begin)} ved starten av dagen, ${approxKwh(eind)} ved slutten.';
  @override
  String ogSomKrap(String reserve) =>
      'Knapt betyr: batteriet er ved dagens slutt under ${approxKwh(reserve)} eller går tomt. Så mye holder appen selv av som reserve.';
  @override
  String get taalLandWijzig => 'Endre';
  @override
  String get beveiligingMail =>
      'Sikkerhetsproblem? Send oss en e-post.';
  @override
  String get meldingAanzetten => 'Slå på';
  @override
  String get urenOntbreken =>
      'Velg hvilke timer som er billigere. Til da regner appen med én pris.';
  @override
  String urenVerlopen(String naam) =>
      'Appen er ikke sikker på at timene dine ($naam) fortsatt stemmer. Oppdater appen, eller legg inn de billige timene selv. Til da regner appen med én pris.';
  @override
  String get urenKiezen =>
      'Velg de billige timene dine';
  @override
  String get uurprijzenNogNiet =>
      "Timeprisene for denne dagen er ikke kommet ennå. Prisene for i morgen kommer som regel i løpet av ettermiddagen eller kvelden.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Det er ingen tilkobling, så timeprisene for denne dagen har ikke kommet.";
  @override
  String dektMetZon(int pct) => 'Sola dekker ${approxPercent(pct)}.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} sol';
  @override
  String morgenTijd(String tijd) => 'i morgen $tijd';
  @override
  String startMorgenRond(String tijd) => 'Starter i morgen rundt kl. $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Nettselskapet ditt ligger i Øst-Danmark (DK2), stedet ditt i Vest-Danmark (DK1). Appen bruker prisene til nettselskapet ditt.'
      : 'Nettselskapet ditt ligger i Vest-Danmark (DK1), stedet ditt i Øst-Danmark (DK2). Appen bruker prisene til nettselskapet ditt.';
  @override
  String get teWeinigZonKort =>
      'Solcellene gir for lite strøm til apparatene dine.';
  @override
  String get huisOnder16 =>
      'Er du under 16? Spør da først en forelder.';
  @override
  String get huisQrUitleg =>
      'Ved siden av hverandre? Skann koden med den andre telefonen: «Jeg har en kode», deretter «Skann koden».';
  @override
  String get huisQrLabel =>
      'Kode som QR-kode. Skann den med den andre telefonen';
  @override
  String get huisScan =>
      'Skann koden';
  @override
  String get huisScanUitleg =>
      'Rett kameraet mot QR-koden på den andre telefonen.';
  @override
  String get huisGeenCamera =>
      'Kameraet virker ikke her. Lim inn eller skriv koden.';
  @override
  String get kwhWatIs =>
      'Hva er kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh er en mengde strøm. Appen regner én vask som omtrent $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Jo lengre stolpen er, jo mer sol den dagen.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Solcellene dine gir for lite strøm til apparatene dine ${isToday ? 'i dag' : 'i morgen'}. Slå dem på når det passer deg.';
  @override
  String get zonVergelijk =>
      clockTexts('Sammenlignet med et vanlig tidspunkt mellom 07:00 og 22:00: bare den ekstra strømmen fra din egen sol teller som spart.');
  @override
  String get checkMeldingKlaar => 'Neste varsel er planlagt';
  @override
  String get checkMeldingGeen =>
      'Ikke noe varsel planlagt akkurat nå. Det er normalt når det ikke er et godt tidspunkt på vei, eller når det ikke er en av varseldagene dine.';
  @override
  String get checkGeplandGeenPanelen =>
      'Ikke noe morgenvarsel planlagt. Det er normalt når det ikke kommer noe billig tidspunkt mer i dag, eller når i dag ikke er en av varseldagene dine.';
  @override
  String proefStartKort(int dagen) =>
      'Prøveperioden starter når du trykker på knappen, og varer i $dagen dager.';
  @override
  String get plaatsVraag =>
      'Hvor bor du?';
  @override
  String get apparatenVraag =>
      'Hvilke apparater bruker du?';
  @override
  String get meldingGoedkoop =>
      'Varsle meg om de billige timene';
  @override
  String get ogOpHetNet =>
      'Koblet til strømnettet';
  @override
  String get koopGeeftJe =>
      'Kjøp én gang, så får du:';
  @override
  String get netbedrijfGeen =>
      'Fant ikke noe nettselskap med det navnet.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Sammenlignet med vanen din: snittprisen fra $uren den dagen.';
  @override
  String planScheeltGewoonte(String money) =>
      'Sammenlignet med vanen din sparer du ca. $money med denne planen';
  @override
  String get netbedrijfVraag =>
      'Nettselskapet ditt';
  @override
  String get netbedrijfHint =>
      'Navnet står på regningen din.';
  @override
  String get netbedrijfZoek =>
      'Søk';
  @override
  String get netbedrijfNietGeladen =>
      'Listen kunne ikke lastes. Sjekk internettforbindelsen og prøv igjen.';
  @override
  String get contractCheckTitel =>
      'Passer avtalen din for deg?';
  @override
  String get contractCheckKanNiet =>
      'Passer avtalen din for deg? Det kan appen ikke regne ut for denne avtalen ennå.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Kjøringer forrige måned: $beurten. Med de billige timene dine kostet de ${approx(eigen)}, med én pris ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Kjøringer siden $sinds: $beurten. Med de billige timene dine kostet de ${approx(eigen)}, med én pris ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Kjøringer forrige måned: $beurten av $nodig. Avtalesjekken vises fra $nodig kjøringer.';
  @override
  String get contractCheckPast =>
      'For disse apparatene passer avtalen din.';
  @override
  String get contractCheckNiet =>
      'For disse apparatene hadde én pris vært billigere.';
  @override
  String get contractCheckScope =>
      'Bare for vaskemaskinen, oppvaskmaskinen og tørketrommelen. Resten av strømmen din telles ikke med.';
  @override
  String get prijsEenVergelijk =>
      'Én pris hele dagen (for å sammenligne)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Varsel når det blir billig';
  @override
  String get nuGoedkoopUitleg =>
      'Når de billige timene begynner og du ikke har meldt ennå at maskinen din er på.';
  @override
  String get nuGoedkoopTitel =>
      'Billig nå';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Godt tidspunkt for: $apparaten. Billig til kl. $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Prøv SunMoment gratis i $dagen dager';
  @override
  String proefStartUitleg(int dagen) =>
      'Prøveperioden starter når du trykker på knappen, og varer i $dagen dager. Etter det er bare dagens mest solrike tidspunkt gratis.';
  @override
  String get proefStartDicht =>
      'Etter prøveperioden stenges dette til du kjøper:';
  @override
  String proefStartPrijs(String prijs) =>
      'Fullversjonen koster $prijs én gang. Ikke noe abonnement.';
  @override
  String proefStartKnop(int dagen) =>
      'Start $dagen dager gratis';
  @override
  String proefGestart(int dagen) =>
      'Prøveperioden din har startet: alt er åpent i $dagen dager.';
  @override
  String proefUitlegVast(int dagen) =>
      'Prøveperioden varer i $dagen dager fra dagen du startet den.';
  @override
  String get winkelWegIos =>
      'Får ikke kontakt med App Store akkurat nå. Åpne App Store, sjekk at du er logget inn, og prøv igjen.';
  @override
  String get geenAankoopIos =>
      'Fant ikke noe kjøp på denne Apple-kontoen.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Sist oppdatert av seg selv: $tijd. Åpne SunMoment av og til, så stemmer varslene dine.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'Varselet fra kl. $tijd har ikke kommet ennå.';
  @override
  String get hulpIntroIos =>
      'Slik fortsetter varslene å komme:';
  @override
  List<String> get hulpStappenIos => const [
        'Åpne SunMoment av og til. Da gjør appen klar varslene for de neste dagene.',
        'Sjekk at varslinger er slått på: Innstillinger → Varslinger → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Slå på Bakgrunnsoppdatering: Innstillinger → Generelt → Bakgrunnsoppdatering → SunMoment. Strømsparingsmodus setter det på pause.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Hold fingeren på et tomt sted på Hjem-skjermen. Legg så til SunMoment-widgeten.';
  @override
  String get vooruitTitel =>
      'Kanskje sol i dag';
  @override
  String get vooruitTekst =>
      'Værvarselet er gammelt. Åpne SunMoment, så ser du dagens plan.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'I prøveperioden din: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten kjøring', other: '$beurten kjøringer'),
        if (tips > 0) '$tips tips',
      ].join(' og ')}, ${approxKwh(kwh)} brukt${geld == null ? '' : '. Det sparte deg anslagsvis $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      '${approxStart(_plural(beurten, one: '$beurten kjøring', other: '$beurten kjøringer'))} til, så har du tjent inn $prijs.';
  @override
  String proefAlTerug(String prijs) =>
      'Det er anslagsvis allerede mer enn de $prijs SunMoment koster.';
  @override
  String get terugverdiendTitel =>
      'SunMoment har tjent seg inn (anslag)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Siden du begynte, har det spart deg ${approx(bespaard)}. SunMoment kostet $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Slik fungerer det: appen velger de mest solrike dagene, omtrent 2 eller 3 i uka, ${timer ? 'og sier hvor mange timer du stiller timeren på' : 'og sier når du skal slå på apparatet'}. Grå dag? Da sier den om det lønner seg å vente.${knop ? ' Trykk på «${timer ? timerGezet : gedaan}» når du gjør det; mer trenger du ikke huske.' : ''}'
      : 'Slik fungerer det: hver dag ser du hva du kan gjøre i dag for å spare. Trykk på knappen når du gjør det: da teller appen hva du sparer.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Billig i dag' : 'Billig i morgen'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Tidspunktet spiller ingen rolle';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Batteri i kveld ${approxPercent(pct)}' : 'Batteri i morgen kveld ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Med din strømpris spiller tidspunktet ingen rolle. Derfor sender appen ingen varsler.';
  @override
  String get ritmeElkeDag => 'Hver dag';
  @override
  String get panelenOngeveer => 'Omtrent hvor mange paneler?';
  @override
  String panelenGeschat(String panelen) =>
      'Da regner appen med $panelen. Planen er da et anslag.';
  @override
  String get meerDetails => 'Flere detaljer';
  @override
  String get meesteZon => 'mest sol';
  @override
  String get panelenVraag =>
      'Har du solcellepaneler?';
  @override
  String get contractVraag =>
      'Hvordan betaler du for strømmen?';
  @override
  String get contractEen =>
      'Samme pris hele dagen';
  @override
  String get contractVast =>
      'Billigere til faste tider';
  @override
  String get contractUur =>
      'Ny pris hver time eller hvert kvarter';
  @override
  String get contractHint =>
      'Se på regningen din. To eller flere ulike priser per kWh: billigere til faste tider. Én pris, eller samme pris to ganger: samme pris hele dagen.';
  @override
  String get contractDk =>
      clockTexts('Nesten alle nettselskaper tar mer betalt fra 17:00 til 21:00. Det tar appen hensyn til.');
  @override
  String get contractUurGeen =>
      "Appen kan ikke vise timepriser for stedet ditt. Se dem i appen til strømleverandøren din.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Appen viser foreløpig ikke lenger timepriser her: Vi har ikke lenger lov til å bruke de prisene. Se dem i appen til strømleverandøren din.";
  @override
  String get welkeUren =>
      'Hvilke timer er billigere?';
  @override
  String get eigenUren =>
      'Mine egne timer';
  @override
  String get goedkoopVan =>
      'Billig fra';
  @override
  String get goedkoopTot =>
      'til';
  @override
  String get weekendGoedkoop =>
      'Billig hele helgen';
  @override
  String get extraBlok =>
      'Enda en billig periode';
  @override
  String get weekendEigenUren =>
      'Andre billige timer i helgen';
  @override
  String get seizoenEigenUren =>
      'Andre billige timer om sommeren eller vinteren';
  @override
  String get seizoenUitleg =>
      'Velg månedene med andre timer. I de andre månedene gjelder timene ovenfor.';
  @override
  String get seizoenMaanden =>
      'Hvilke måneder?';
  @override
  String get seizoenGeenMaand =>
      'Velg minst én måned. Uten en måned gjelder disse timene aldri.';
  @override
  String get seizoenWeekendVoorrang =>
      'I helgen gjelder det du valgte for helgen, også i disse månedene.';
  @override
  String get nlVoorstel =>
      'Slik er det som regel. Noen steder er det annerledes: sjekk avtalen din.';
  @override
  String get prijzenVraag =>
      'Hva koster en kWh? Kan stå tomt.';
  @override
  String get bandLaag =>
      'Gratis eller veldig billig';
  @override
  String get bandDal =>
      'Billige timer';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "En del av programmet går i de billige timene ($tijd).";
  @override
  String get bandMidden =>
      'Vanlige timer';
  @override
  String get bandPiek =>
      'Dyre timer';
  @override
  String get prijsPerKwh =>
      'Pris per kWh';
  @override
  String get geenGoedkoopMoment =>
      'I dag passer det ikke lenger noe billig tidspunkt.';
  @override
  String get heleDagGoedkoop =>
      'I dag gjelder den lave prisen din hele dagen. Tidspunktet spiller ingen rolle.';
  @override
  String get eenPrijs =>
      'Du betaler samme pris hele dagen. Da spiller tidspunktet ingen rolle.';
  @override
  String get prijsUitnodiging =>
      'Fyll inn prisene dine, så ser du hva det sparer.';
  @override
  String get prijzenInvullen =>
      'Fyll inn priser';
  @override
  String get goedkoopTitel =>
      'Billige timer og tips';
  @override
  String get goedkoopUitleg =>
      clockTexts('Sammenlignet med snittprisen fra 07:00 til 22:00 den dagen.');
  @override
  String get tipKop =>
      'Tips';
  @override
  String get tipWas30 =>
      'Vask på 30 °C i stedet for 40 °C. Da bruker maskinen bare en tredel til halvparten av strømmen.';
  @override
  String get tipWasEco =>
      'Velg programmet eco 40-60. Det bruker i snitt 25\u00A0% mindre strøm enn bomull.';
  @override
  String get tipWasVol =>
      'Vask alltid med full trommel.';
  @override
  String get tipVaatEco =>
      'Sett oppvaskmaskinen på eco. Det sparer mer enn 25\u00A0% strøm.';
  @override
  String get tipVaatVol =>
      'Start oppvaskmaskinen først når den er helt full. Da går den sjeldnere: alltid full i stedet for trekvart full sparer nesten 20\u00A0% strøm.';
  @override
  String get tipVoorspoelen =>
      'Ikke skyll oppvasken i varmt vann først.';
  @override
  String get tipLijn =>
      'Det er sol i dag. Heng klærne ute i stedet for å bruke tørketrommelen.';
  @override
  String get tipWarmtepomp =>
      'En varmepumpetørketrommel bruker omtrent 70\u00A0% mindre strøm enn en vanlig.';
  @override
  String get doeIk =>
      'Det gjør jeg';
  @override
  String get nietVoorMij =>
      'Ikke for meg';
  @override
  String get tipGeteld =>
      'Telt med';
  @override
  String contractHintLand(String naam) =>
      'På regningen heter det: $naam.';
  @override
  String bron(String b) =>
      'Kilde: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} i de billige timene';
  @override
  String tipScheelt(String x) =>
      'Sparer ${approx(x)} hver gang.';
  @override
  String goedkoopWeek(int n) =>
      'Denne uka $n× i de billige timene';
  @override
  String tipsAantal(int n) =>
      'Tips du har fulgt: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Billig: $uren${weekend ? ', hele helgen' : ''}${zondag ? ', hele søndagen' : ''}${feestdagen ? ' og på helligdager' : ''}';
  @override
  String get huisNieuweCode =>
      'Lag en ny tilkoblingskode';
  @override
  String get huisNieuweCodeVraag =>
      'Gjør dette hvis noen har koden som ikke skal se kjøringene dine, for eksempel på en gammel telefon. Denne telefonen bruker etterpå bare den nye koden. Be de andre i husstanden skrive inn den nye koden snart: til da kan den som har den gamle koden, fortsatt se hva de deler.';
  @override
  String get huisNieuweCodeKnop =>
      'Lag ny kode';
  @override
  String get huisNieuweCodeGemaakt =>
      'Ny kode laget. Send den til de andre i husstanden.';
  @override
  String get huisVerhuisd =>
      'Noen i husstanden har laget en ny kode. Be om den nye koden og skriv den inn her nedenfor.';
  @override
  String get huisOpnieuwKoppelen =>
      'Etter gjenoppretting av en sikkerhetskopi er telefonen ikke lenger tilkoblet. Koble den til igjen.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Varsel planlagt kl. $tijd.',
        DayNote.sent => 'Varsel sendt kl. $tijd.',
        DayNote.heldBack => 'Varselet fra kl. $tijd har ikke kommet ennå: Android holder det tilbake.',
        DayNote.off => 'Ikke noe varsel: morgenvarselet er slått av.',
        DayNote.quiet => 'Ikke noe varsel: varsler er på pause.',
        DayNote.noForecast => 'Ikke noe varsel: det fantes ikke noe værvarsel ennå.',
        DayNote.trialOver => 'Ikke noe varsel: prøveperioden er over.',
        DayNote.trialNotStarted => 'Ikke noe varsel: prøveperioden har ikke startet ennå.',
        DayNote.otherZone => 'Ikke noe varsel: telefonen din var i en annen tidssone.',
        DayNote.noGoodMoment => 'Ikke noe varsel: ikke noe godt tidspunkt med sol.',
        DayNote.rhythm => 'Ikke noe varsel: ikke en av de mest solrike dagene dine.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Ikke noe varsel: samme sol som dagene før, og da fikk du allerede et varsel.',
        DayNote.notRun => 'Ikke noe varsel: appen fikk ikke sjansen til å planlegge.',
      };
  @override
  String get meldingPerDag => 'Per dag';
  @override
  String get checkAllesGoed => 'På denne telefonen er alt klart for varselet.';
  @override
  String get fixMeldingen => 'Slå på varsler';
  @override
  String get fixBatterij => 'Åpne batteriinnstilling';
  @override
  String fixUitleg(String merk) => 'Hjelp for $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} egen solstrøm';
  @override
  String planScheelt(String money) => 'Med denne planen sparer du ca. $money';
  @override
  String get overzichtTitel =>
      "Din besparelse";
  @override
  String get dezeWeek => 'Denne uka';
  @override
  String get dezeMaand => 'Denne måneden';
  @override
  String get sindsBegin => 'Siden start';
  @override
  String waardVanaf(String money, int year) =>
      'Når nettomålingen slutter ($year), er like mye egen sol verdt ${approx(money)}. Det du gjør før det, hører fortsatt inn under nettomålingen.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Anslag: hva hver kjøring omtrent bruker. Penger: den ekstra strømmen fra din egen sol, ganger hvor mye mer en kWh av den er verdt enn en solgt.'
      : 'Anslag: hva hver kjøring omtrent bruker.';
  @override
  String get overzichtSamen =>
      'Uke og måned teller med husstanden. Siden start: bare dine egne kjøringer.';
  @override
  String get voorwaarden => 'Vilkår';
  @override
  String get koopGeldTerug =>
      "Ikke fornøyd? Innen 14 dager får du pengene tilbake.";
  @override
  String get ogVraag =>
      "Ikke koblet til strømnettet (hus, hytte, båt, bobil)";
  @override
  String get ogVraagUitleg =>
      'For hytte, båt, bobil eller hus med bare paneler og batteri. Appen regner da i kWh og batteri, ikke i penger.';
  @override
  String get ogTitel =>
      'Off-grid og batteri';
  @override
  String ogKort(String kwh, int pct) =>
      'Batteri $kwh\u00A0kWh, ${percent(pct)} brukbart';
  @override
  String get ogBatterijKwh =>
      'Hvor stort er batteriet ditt?';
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
      'Bly-syre, AGM eller gel';
  @override
  String ogBruikbaar(int pct) =>
      'Du bruker høyst ${percent(pct)} av batteriet';
  @override
  String get ogBruikbaarUitleg =>
      'Bly-syre varer mye kortere hvis du lader det ut under halvparten. Det slites også hvis det lenge ikke blir helt fullt. Lad det derfor helt fullt av og til.';
  @override
  String get ogVerbruik =>
      'Forbruk per døgn uten store apparater';
  @override
  String get ogVerbruikUitleg =>
      'Kjøleskap, lys, pumpe, lading og selve vekselretteren. Ikke vaskemaskinen: den planlegger appen.';
  @override
  String get ogSchatten =>
      'Hjelp meg å anslå';
  @override
  String ogApparaat(int n) =>
      'Apparat $n';
  @override
  String get ogWatt =>
      'Watt';
  @override
  String get ogUren =>
      'Timer per døgn';
  @override
  String ogSchatting(String kwh) =>
      'Til sammen ${approxKwh(kwh)} per døgn';
  @override
  String get ogOmvormer =>
      'Hvor mange watt kan vekselretteren gi?';
  @override
  String get ogOmvormerUitleg =>
      'Det står på typeskiltet. La feltet stå tomt hvis du ikke vet.';
  @override
  String get ogWaarschuw =>
      'Varsle meg kvelden før en knapp dag';
  @override
  String get ogKaartTitel =>
      'Batteriet ditt';
  @override
  String ogNu(int pct) =>
      'Nå ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'I kveld ${approxPercent(pct)}' : 'I morgen kveld ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Til overs i dag: ${approxKwh(kwh)} til klesvasken.' : 'Til overs i morgen: ${approxKwh(kwh)} til klesvasken.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Nok i dag til det faste forbruket, lite til overs til store apparater.' : 'Nok i morgen til det faste forbruket, lite til overs til store apparater.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Knapt i dag: spar på strømmen eller planlegg aggregatet.' : 'Knapt i morgen: spar på strømmen eller planlegg aggregatet.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Fra ${weekdagLang(weekday)} blir det knapt. Vask heller tidligere.';
  @override
  String get ogGeschat =>
      'Anslag: appen vet ikke hvor fullt batteriet ditt er.';
  @override
  String get ogStandKnop =>
      'Hvor fullt er det nå?';
  @override
  String get ogStandVraag =>
      'Hvor fullt er batteriet ditt nå?';
  @override
  String get ogStandUitleg =>
      'Se på batterimonitoren eller vekselretteren.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Får ikke plass i batteriet i dag: $names.' : 'Får ikke plass i batteriet i morgen: $names.';
  @override
  String ogTeZwaar(String names) =>
      'For kraftig for vekselretteren din: $names.';
  @override
  String get ogKoudeWas =>
      "En kald vask varmer ikke opp vannet og bruker mye mindre strøm.";
  @override
  String get ogMeldingTitel =>
      'I morgen blir det knapt med strøm';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Batteriet ditt går trolig tomt i morgen rundt $tijd. Spar på strømmen eller planlegg bruk av aggregatet.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Batteriet ditt går trolig tomt i morgen. Spar på strømmen eller planlegg bruk av aggregatet.' : 'Batteriet ditt synker i morgen til ${approxPercent(pct)}. Spar på strømmen.';
  @override
  String get prijsKop => 'Dynamisk strømavtale';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Billigste tidspunkt${nacht ? ' (i natt)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Strømmen er dyr ${isToday ? 'i dag' : 'i morgen'} $venster.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "Spotprisen er under null ${isToday ? "i dag" : "i morgen"} fra $van til $tot. Da er strømmen på sitt billigste den dagen. Det som uansett må kjøre, kan kjøre da.";
  @override
  String prijsNegatiefNu(String tot) =>
      "Spotprisen er under null nå, til $tot. Strømmen er nå på sitt billigste i dag. Det som uansett må kjøre, kan kjøre nå.";
  @override
  String get prijsBron =>
      'Spotpriser (dynamisk strømavtale): Energinet (www.energidataservice.dk), CC BY 4.0. Appen rangerer dem per dag.';
  @override
  String get schattingLabel =>
      "Anslag";
  @override
  String get schattingLabelUitleg =>
      "Anslag, ikke spotprisen. Trykk for en forklaring.";
  @override
  String get schattingUitlegTitel =>
      "Slik lager vi dette anslaget";
  @override
  String get schattingKopEigen =>
      "Vår egen beregning";
  @override
  String get schattingKopHoe =>
      "Slik regner vi";
  @override
  String get schattingKopGoed =>
      "Hvor godt er anslaget?";
  @override
  String get schattingKopBronnen =>
      "Kilder";
  @override
  String get schattingKopNiet =>
      "Dette bruker vi ikke";
  @override
  String get schattingEigen =>
      "Timeprisene i appen er et anslag som SunMoment lager selv. Det er ikke den ekte spotprisen, og den ekte prisen kan være annerledes. Derfor ser du ikke noe beløp for hva en kWh koster deg når det er et anslag.";
  @override
  String get schattingMethodeNu =>
      "Strømbørsen publiserer hver dag timeprisene for i morgen. Appen har ikke de prisene for landet ditt, så vi regner dem ut selv. Vi tar utgangspunkt i spotprisene i naboland, slik Energinet publiserer dem under en åpen lisens, og justerer dem med prognoser for vind, sol og strømforbruk i Tyskland og Danmark.";
  @override
  String get schattingMethodeVooruit =>
      "For dager som ennå ikke har en pris, regner vi framover. Vi ser bare på de ekte prisene de siste dagene i det området, og på dag og klokkeslett. Værvarsler bruker vi ikke her. Jo lenger fram, jo mer usikkert.";
  @override
  String schattingFout(String cent) =>
      "I gjennomsnitt bommet anslaget med omtrent $cent cent per kWh på den ekte prisen.";
  @override
  String schattingTop3(int n) =>
      "Ser du på de 3 billigste timene i et døgn, hadde anslaget i gjennomsnitt $n av 10 av dem riktig.";
  @override
  String schattingBand(int n) =>
      "Noen ganger ser du et intervall: «trolig mellom … og …». I $n av 10 tilfeller lå den ekte prisen innenfor intervallet.";
  @override
  String get schattingNietTeMeten =>
      "Vi kan ikke måle dette for selve landet ditt, fordi vi ikke har den ekte prisen. Derfor måler vi i lignende områder der vi kjenner den ekte prisen. I landet ditt kan anslaget bomme mer.";
  @override
  String get schattingAchterafGemeten =>
      "Vi måler dette ved å sammenligne anslaget med den ekte prisen etterpå.";
  @override
  String schattingGemetenOp(String waar) =>
      "Målt på: $waar.";
  @override
  String get schattingZekerHoog =>
      "Hvor sikkert: høyt.";
  @override
  String get schattingZekerMiddel =>
      "Hvor sikkert: middels. Bruk anslaget som en retning, ikke som et løfte.";
  @override
  String get schattingZekerLaag =>
      "Hvor sikkert: lavt. Bruk anslaget bare som en grov retning.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Tallene ble oppdatert $datum.";
  @override
  String get schattingBronnenUitleg =>
      "Anslaget er vårt eget arbeid, laget av åpne data. Vi har bearbeidet disse dataene. De som laget dataene, har verken laget eller godkjent anslaget.";
  @override
  String get schattingNiet =>
      "Ingenting om deg blir med: appen henter bare filen for prisområdet ditt, og den er lik for alle der. Som ved alle forespørsler ser serveren IP-adressen din (se personvernerklæringen). Vi bruker ingen betalte data fra strømbørsen, bare åpne data med lisens eller med skriftlig tillatelse.";
  @override
  String get schattingTwijfel =>
      "Usikker? Se i appen til strømleverandøren din: der står den ekte prisen din.";
  @override
  String get schattingWebsite =>
      "Mer forklaring på nettsiden vår";
  @override
  String get schattingNietBeschikbaar =>
      "Akkurat nå finnes det ikke noe anslag for timeprisen i området ditt. Appen bruker da ingen timepriser.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "I områder som ligner på ditt, bommet anslaget i gjennomsnitt med omtrent $cent cent per kWh på den ekte spotprisen.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Hvilke timer som blir billigst, er vanskelig å si noen dager fram. Av de 3 billigste timene i et døgn hadde anslaget i gjennomsnitt bare $n av 10 riktig, omtrent like ofte som om du bare ser på uka før. Anslaget sier mest om en dag blir billig eller dyr.";
  @override
  String get schattingAchtervoegsel =>
      " (anslag)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Timeprisene i New Zealand kommer først samme dag, som regel i løpet av formiddagen.";
  @override
  String get prijsBronNz =>
      "Timepriser i New Zealand: prognose fra Electricity Authority, CC BY 4.0. Appen rangerer dem per dag.";
  @override
  String prijsBronPse(String dag) =>
      "Timepriser i Polen: RCE fra PSE S.A. (raporty.pse.pl), hentet $dag. Appen har bearbeidet dataene og rangerer dem per dag.";
  @override
  String get prijsOntarioRpp =>
      "De fleste husholdninger i Ontario betaler en fast tidstariff. Velg dette bare hvis strømprisen din følger markedet time for time.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Ventet billig${nacht ? ' (i natt)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "Den ventede engrosprisen er under null ${isToday ? "i dag" : "i morgen"} fra $van til $tot. Da er strømmen trolig på sitt billigste den dagen. Det som uansett må kjøre, kan kjøre da.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "Den ventede engrosprisen er under null nå, til $tot. Strømmen er nå trolig på sitt billigste i dag. Det som uansett må kjøre, kan kjøre nå.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Ventet engrospris under kjøringen: i snitt $prijs per kWh. På et vanlig tidspunkt ($van–$tot) den dagen: i snitt $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Ventet engrospris under 0: $venster";
  @override
  String get prijsBronIeso =>
      "Timepriser i Ontario: IESO. © Independent Electricity System Operator; se vilkårene på www.ieso.ca. Appen rangerer dem per dag.";
  @override
  String get prijsSchattingBron =>
      'Anslåtte timepriser: vårt eget anslag, ikke børsprisen. Laget av nabolandenes børspriser (Kilde: Energinet, www.energidataservice.dk) og tyske prognoser (Kilde: Bundesnetzagentur | SMARD.de), CC BY 4.0, bearbeidet. Den virkelige prisen kan avvike.';
  @override
  String get prijsBronAemo =>
      'Spotpriser (dynamisk strømavtale) i Australia. Kilde: AEMO. Appen rangerer dem per dag.';
  @override
  String tariefBedoelJe(String amount) =>
      'Det er for mye for 1 kWh. Mener du $amount?';
  @override
  String get tariefTitel =>
      'Strømprisen din';
  @override
  String get tariefPrijsKort =>
      'Strømpris per kWh';
  @override
  String get tariefPrijsVraag =>
      'Hva betaler du per kWh? Med avgifter, nettleie og mva. Det står på regningen.';
  @override
  String get tariefTerugKort =>
      'Betaling per solgt kWh';
  @override
  String get tariefTerugVraag =>
      'Hva får du per kWh du selger? Får du ingenting, skriv 0.';
  @override
  String get tariefSaldeerVraag =>
      'Jeg har nettomåling / måleren min går baklengs';
  @override
  String get tariefSaldeerUitleg =>
      'Strømmen du selger, blir trukket fra strømmen du kjøper.';
  @override
  String get tariefSaldeerTot =>
      'Til og med hvilket år?';
  @override
  String get tariefWeetNiet =>
      'Vet ikke';
  @override
  String get btwFout =>
      "Skriv inn en prosentsats fra 0 til 50, for eksempel 25 eller 12,5.";
  @override
  String get tariefFout =>
      'Skriv et beløp per kWh, med komma eller punktum.';
  @override
  String tariefSchatting(String gap) =>
      'Anslag for landet ditt: en kWh du bruker selv, er ca. $gap mer verdt enn en du selger.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Får du likevel betalt for strøm du sender ut? Fyll da inn din egen pris.';
  @override
  String get tariefUitnodiging =>
      'Fyll inn strømprisen din, så ser du hva det gir.';
  @override
  String get tariefInvullen =>
      'Fyll inn strømpris';
  @override
  String get metJouwTarief =>
      'med din pris';
  @override
  String get tariefSaldeert =>
      'Så lenge du har nettomåling, sparer du bare litt på regningen ved å velge riktig tidspunkt.';
  @override
  String get tariefGeenVerschil =>
      'Med din pris er strøm du bruker selv, ikke mer verdt enn strøm du selger. Riktig tidspunkt gir da lite.';
  @override
  String maandBespaard(String money) =>
      'Det sparte deg ${approx(money)}';
  @override
  String get tariefWissen =>
      'Tøm';
  @override
  String maandNaam(int month) => _maaneder[month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} på egen solstrøm';
  }

  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Sammen ' : ''}$runs× på egen solstrøm, på ${_dager(days)}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Ca. $kwh\u00A0kWh brukt på et godt tidspunkt (anslag)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Sammen ' : ''}$runs× på egen solstrøm denne uka, '
      'på ${_dager(days)}';
  @override
  String get kaartSluiten => 'Lukk';
  @override
  String datumKort(DateTime d) => '${d.day}. ${const [
        'jan.', 'feb.', 'mar.', 'apr.', 'mai', 'jun.', 'jul.', 'aug.',
        'sep.', 'okt.', 'nov.', 'des.'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday).toLowerCase()}. ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 dager';
  @override
  String get pauzeWeek => '1 uke';
  @override
  String get pauze2Weken => '2 uker';
  @override
  String get pauzeDatum => 'Velg en dato …';
  @override
  String pauzeTot(String datum) => 'På pause til og med $datum';
  @override
  String pauzeKort(String datum) => 'pause t.o.m. $datum';
  @override
  String pauzeVandaag(String datum) => 'Varsler på pause til og med $datum';
  @override
  String pauzeCheck(String datum) =>
      'Varslene dine er på pause til og med ${datumEind(datum)}';
  @override
  String get pauzeWeerAan => 'Slå på igjen';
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
      ? 'Så mye sol har ikke balkongsettet ditt hatt siden ${d.day}. ${maandNaam(d.month)}.'
      : 'Så mye sol har ikke taket ditt hatt siden ${d.day}. ${maandNaam(d.month)}.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Så mye sol har ikke balkongsettet ditt hatt på $maanden måneder.'
      : 'Så mye sol har ikke taket ditt hatt på $maanden måneder.';
  @override
  String get perWeekKop => 'Per uke';
  @override
  String get perWeekGeleerd => 'Så ofte slo du dem på.';
  @override
  String get kloptGisteren => 'Stemte det i går?';
  @override
  String get weetJePrecies => 'Vet du tallet nøyaktig? Skriv inn kWh';
  @override
  String get nietPerWeek => 'aldri';
  @override
  String zetTimerOp(String uren) => 'Still timeren på $uren';
  @override
  String klaarRondZin(String tijd) => 'Ferdig rundt kl. $tijd.';
  @override
  String startZelfRond(String tijd) => 'Den starter selv rundt kl. $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Still ${_plural(n, one: 'timeren', other: 'timerne')} '
      '${vanaf == null ? 'i morgen tidlig' : 'i morgen fra kl. $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Planen din for ${isToday ? 'i dag' : 'i morgen'}';
  @override
  String get kiesEerstTimer => 'Velg timeren din først';
  @override
  String voorstelLabel(String namen) => 'forslag: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Lagret. ${_dager(n)} til, så tilpasser prognosen seg panelene dine.';
  @override
  String get opbrengstLeert => 'Lagret. Prognosen tilpasser seg panelene dine.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Appen venter nå ${percent(pct)} ${lager ? 'mindre' : 'mer'}. Det har den lært av ${_dager(dagen)} du har skrevet inn.';
  // begin il
  @override
  String get ilTitel =>
      'Lær av vekselretteren din';
  @override
  String get ilUitleg =>
      'Om kvelden leser appen av hvor mye strøm panelene dine laget den dagen. Da passer prognosen stadig bedre til taket ditt. Enheten må måle alle panelene dine.';
  @override
  String get ilWacht =>
      'Ingen hel dag er målt ennå. Åpne appen to kvelder på rad, etter solnedgang og hjemme.';
  @override
  String ilControle(int n) =>
      'Målte dager: $n av 5. Etter det lærer appen av dem.';
  @override
  String ilAnders(String paneel) =>
      'Målingen ligger langt fra det appen venter. Derfor lærer ikke appen av den. Måler enheten alle panelene dine? Stemmer opplysningene dine under «$paneel»?';
  @override
  String ilLeert(int n) =>
      'Appen lærer av panelene dine. Målte dager: $n.';
  @override
  String get ilWeg =>
      'De målte dagene er borte. Det du har skrevet inn selv, blir stående.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Appen venter nå ${percent(pct)} ${lager ? 'mindre' : 'mer'}. Det har den lært av den målte produksjonen din.';
  @override
  String get ilFactorGoed =>
      'Prognosen stemmer godt med den målte produksjonen din.';
  @override
  String ilMarge(int pct) =>
      'På 4 av 5 dager ga solcellene dine høyst ${percent(pct)} mer eller mindre enn ventet.';
  @override
  String ilWaakhond(String titel) =>
      'Er «$titel» på? Da teller også det appen måler selv. Det du skriver inn selv, går foran.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Prognosen stemmer godt med det du har skrevet inn (${_dager(dagen)}).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Bruk ${isToday ? 'i dag' : 'i morgen'}: etterpå trolig '
      '${switch (n) { 2 => 'to', 3 => 'tre', _ => 'noen' }} dager med mye mindre sol.';
  @override
  String get grijsNa => ' Deretter mindre sol.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Per uke: $lijst.${geleerd ? ' Så ofte slo du dem på.' : ''}';
  @override
  String get voorstelAanpassen => 'Tilpass';
  @override
  String get hoeVaakPerWeek => 'Hvor ofte går hvert apparat i uka?';
  @override
  String get geenVoorstel => 'Ikke noe forslag';
  @override
  String heroTimerNu(String namen) => 'Still timeren nå: $namen';
  @override
  String heroAanNu(String namen) => 'Slå på nå: $namen';
  @override
  String get statusTimerNu => 'Still timer nå';
  @override
  String get statusAanNu => 'Slå på nå';
  @override
  String get timerGezet => 'Timer stilt inn';
  @override
  String timerGezetRond(String tijd) =>
      'Timer stilt inn · starter rundt kl. $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => 'Timeren på $apparaat er stilt inn';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Ventet ${isToday ? 'i dag' : 'i morgen'}: ${approxKwh(kwh)} fra taket ditt';
  @override
  String get koopGratis => 'Fortsatt gratis: dagens mest solrike tidspunkt.';
  @override
  String get koopOok => 'Kjøp én gang, så får du også:';
  @override
  List<String> get koopPunten => const [
        'Planen din med timertider',
        'Varsler',
        'I morgen og de neste dagene',
        'Widgeten',
        'Bil og varmtvann',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat startet';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Notert.'
          : '$apparaat startet. Notert.';
  @override
  String aangezetOm(String tijd) => 'Startet kl. $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat er startet';
  @override
  String get opbrengstFout => 'Skriv et tall, for eksempel 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "I går ventet appen $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Det er mer enn solcellene dine kan gi på en dag. Står det Wh? Del da på 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Tidene er etter klokka i $plaats. Varsler er satt på pause mens telefonen din er i en annen tidssone.';
  @override
  String zonweekBespaard(String money) => 'Spart siden start: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Fra $year sparer det deg ca. $money';
  @override
  String get waakhond => 'Produksjonsvakt';
  @override
  String get waakhondUnknown =>
      'Det er ikke nok data ennå. Skriv inn dagsproduksjonen din av og til, så følger appen med på om panelene dine leverer det de skal.';
  @override
  String waakhondHealthy(int pct) =>
      'Panelene dine leverer rundt ${percent(pct)} av det appen venter. Det ser bra ut.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Panelene dine leverer rundt ${percent(pct)} av det appen venter: litt mindre enn normalt. Følg med på det (skygge, skitt?).';
  @override
  String waakhondCheck(int pct) =>
      'Panelene dine har en stund bare levert rundt ${percent(pct)} av det appen venter. Sjekk anlegget ditt: se i appen til vekselretteren, og ring installatøren mens garantien gjelder.';
  @override
  String get voerOpbrengstIn => 'Skriv inn gårsdagens produksjon';
  @override
  String get opbrengstVraag =>
      'Hvor mange kWh viste appen til vekselretteren din for i går?';
  @override
  String get opbrengstVeld => 'Gårsdagens produksjon';
  @override
  String get waakhondUitlegTitel => 'Hva gjør produksjonsvakten?';
  @override
  String get waakhondUitleg =>
      'Hver dag regner appen ut hvor mye strøm panelene dine burde produsere.\n\nSkriv av og til inn det appen til vekselretteren din viser. Da sammenligner produksjonsvakten de to tallene. Bare dager med nok sol teller.\n\nNår du har skrevet inn minst 5 slike dager, sammenligner produksjonsvakten gjennomsnittet av de siste dagene du har skrevet inn (høyst 20) med det som var ventet. Du ser resultatet her på skjermen «I dag». Er det tydelig for lavt, kan noe være galt: en vekselretter som faller ut gang på gang, et defekt panel, skitt eller ny skygge.\n\nDet du skriver inn, bruker appen også til å justere prognosen. De siste dagene teller mest.\n\nSkriver du ikke inn noe, gjør produksjonsvakten ingenting.';
  @override
  String get begrepen => 'Skjønner';
  @override
  String get opslaan => 'Lagre';
  @override
  String get annuleren => 'Avbryt';
  @override
  String get opbrengstBedankt => 'Lagret. Produksjonsvakten følger med.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'I dag' : 'I morgen';
    final dayLower = isToday ? 'i dag' : 'i morgen';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day ${approxPercent(pct)} mindre på grunn av varme på balkongsettet ditt (anslag).'
          : '$day ${approxPercent(pct)} mindre på grunn av varme på taket ditt (anslag).',
      ExplanationKind.heavyClouds =>
        'Tette skyer $dayLower: panelene dine leverer bare lite.',
      ExplanationKind.mixedClouds =>
        '$day trolig skiftende skydekke: sola kommer og går.',
      ExplanationKind.evenGrey =>
        '$day trolig jevnt grått (tåke eller et tynt skylag): panelene dine gir mindre hele dagen.',
      ExplanationKind.clearCool =>
        'Klart og kjølig nok – de beste forholdene for panelene dine.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: klar himmel, men på denne tiden av året står sola for lavt for balkongsettet ditt.'
          : '$day: klar himmel, men på denne tiden av året står sola for lavt for taket ditt.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Solrikt i dag' : 'Delvis sol i dag'}: $window';
  @override
  String get tikVoorPlan => ' Trykk for å se hele planen.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Solrikt i morgen' : 'Delvis sol i morgen'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: still timeren på $uren i kveld. Da er den ferdig i morgen rundt kl. $tijd.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: still timeren på $uren i kveld. Da starter den i morgen rundt kl. $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: still inn sluttiden til kl. $tijd i kveld.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: slå på i morgen kl. $tijd.';
  @override
  String avondTeVer(String name) =>
      '$name: for langt fram for timeren din – still inn i morgen tidlig.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: for langt fram for timeren din – still inn fra kl. $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Lite sol i dag' : 'Lite sol i morgen';
  @override
  String get widgetOud => 'Åpne SunMoment for en ny plan';
  @override
  String widgetBijgewerkt(String tijd) => 'oppdatert $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'oppdatert ${weekdagLang(weekday)} kl. $tijd';
  @override
  String get widgetPinTitel => 'Sett SunMoment på startskjermen';
  @override
  String get widgetPinUitleg => 'Se dagens plan uten å åpne appen.';
  @override
  String get widgetPinKnop => 'Legg til widget';
  @override
  String get nietNu => 'Ikke nå';

  @override
  String get feedbackTitel => 'Tilbakemelding og hjelp';
  @override
  String get feedbackRij => 'Send oss en melding';
  @override
  String feedbackNaar(String email) => 'E-postadressen vår: $email';
  @override
  String get feedbackUitleg =>
      'Er det noe som er feil, eller har du en idé? Meldingen din sendes via din egen e-post- eller meldingsapp. Skriv gjerne på norsk.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Noe er feil',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Idé',
    FeedbackKind.melding => 'Varselet kommer ikke',
    FeedbackKind.anders => 'Noe annet',
  };
  @override
  String get feedbackBericht => 'Meldingen din';
  @override
  String get feedbackTechInfo => 'Send med teknisk info';
  @override
  String get feedbackTechUitleg =>
      'Hjelper med å løse problemer. Ikke noe navn eller adresse, men stedet og innstillingene dine: nedenfor ser du nøyaktig hva som sendes med. E-postappen din sender likevel e-postadressen din.';
  @override
  String get feedbackVersturen => 'Send';
  @override
  String get feedbackKopieer => 'Kopier';
  @override
  String get feedbackGekopieerd =>
      'Kopiert. Lim det inn i en e-post eller melding.';
  @override
  String get feedbackGeenApp =>
      'Det finnes ingen app å sende med. Teksten er kopiert; lim den inn i en e-post eller melding.';
  @override
  String get feedbackGeenAppVraag =>
      'Fant ingen app å sende med. Vil du kopiere teksten og selv lime den inn i en e-post eller melding?';
  @override
  String get techInfoKop => 'Teknisk info (du kan gjerne slette den)';
  @override
  String get beoordeel => 'Vurder SunMoment';
  @override
  String get checkTitel => 'Sjekk av varsler';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Varsler er slått på for SunMoment'
      : 'Varsler er slått av for SunMoment';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'Kategorien «$naam» er slått på'
      : 'Kategorien «$naam» er slått av i Android';
  @override
  String get checkBatterijOfStop =>
      "Batterisparing kan blokkere varselet. Eller tvangsstoppet du SunMoment i telefonens innstillinger? Da er de planlagte varslene borte til du åpner appen igjen.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Batteri: ubegrenset'
      : 'Batterisparing kan blokkere varselet';
  @override
  String checkGepland(bool ok) => ok
      ? 'Neste morgenvarsel er planlagt'
      : 'Ikke noe morgenvarsel planlagt. Det er normalt ved lite sol, eller når det ikke er en av de mest solrike dagene dine.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Appen har ikke oppdatert seg selv ennå. Det skjer innen et døgn.'
      : 'Sist oppdatert av seg selv: $tijd';
  @override
  String get openAppInstellingen => 'Åpne appinnstillinger';

  @override
  String weetjesTitel(Country c) => 'Greit å vite';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Slå på apparatene ett om gangen', 'Vaskemaskiner og oppvaskmaskiner bruker mest strøm mens de varmer opp. Slår du dem på ett om gangen, kan mer av det dekkes av solstrømmen din.');
  static const _weetje2 = ('Hjemmebatteri: regn på det først', 'Et batteri bruker ofte mange år på å tjene seg inn. Regn på det med ditt eget forbruk.');
  static const _weetje3 = ('Kjør tørketrommelen bare når noen er hjemme', 'Sikkerhetseksperter råder til ikke å kjøre tørketrommelen når ingen er hjemme. Sett opp en røykvarsler i rommet der den står.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'Nettomålingen slutter på én gang 1. januar 2027',
        'Den fases ikke ut gradvis. Etter det er strøm du bruker selv, mye mer verdt enn strøm du sender ut på nettet.',
      ),
      (
        'En fastprisavtale beholder som regel ikke nettomålingen',
        'Fra 2027 betaler du energiavgift og mva. på all strøm fra nettet, også med en fastprisavtale. Bare hvis avtalen din ordrett lover nettomåling, kan det være annerledes. Sjekk avtalen din.',
      ),
      (
        'Fra 2027: egen bruk er verdt ca. 0,22⁠–⁠0,30 € per kWh',
        'Å sende strøm ut på nettet gir netto nesten ingenting på de fleste fastprisavtaler: 0 til 3 cent per kWh.',
      ),
      (
        'Ikke slå av panelene dine',
        'Med en fastprisavtale lønner det seg ikke. Bare med en dynamisk avtale kan det gi mening når prisene er negative.',
      ),
      (
        'Et hjemmebatteri lønner seg som regel ikke (ennå)',
        'Det varer ofte ca. 10 år, men det kan ta 15 år eller mer før det har tjent seg inn. Det finnes ikke noe tilskudd.',
      ),
      _weetje1,
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'Strømnettet er mest belastet 16:00–21:00',
        'Regjeringen ber folk bruke mindre strøm i de timene. Lys, laptop, TV og matlaging er ikke noe problem.',
      ),
      (
        'Paneler på taket: som regel uten tillatelse',
        'Panelene må ha samme helning som taket. Noen ganger trengs likevel tillatelse, for eksempel hvis den lokale planen ikke tillater det. Kommunen din vet.',
      ),
      (
        'Meld inn solcellepanelene dine',
        'Det er lovpålagt og gjøres via energieleveren.nl. Nettselskapet trenger den informasjonen.',
      ),
      (
        'Meld også inn hjemmebatteriet',
        'Er batteriet ditt koblet til nettet og har en effekt på 0,8\u00A0kW eller mer? Registrer det da selv via energieleveren.nl.',
      ),
      (
        'Solcellepaneler på huset: 0\u00A0% mva.',
        'Også monteringen er fritatt for mva. Paneler med flere funksjoner, som PVT-paneler, solfangere eller paneler i vinduer, har derimot 21\u00A0% mva.',
      ),
      (
        'Mva. på strøm du selger: som regel ingenting å gjøre',
        'Den som selger strøm til nettet, regnes offisielt som mva-pliktig. Uten mva-nummer og med høyst 15\u00A0000 wattpeak paneler trenger du ikke gjøre noe.',
      ),
      (
        'Mai er den soligste måneden',
        'I mai skinner sola i Nederland i snitt 223 timer, mer enn i noen annen måned.',
      ),
      (
        'I desember ti ganger mindre sol enn i juni',
        'Over et helt døgn er solinnstrålingen i desember bare en tiendedel av den i juni. Panelene lager altså mye mindre strøm om vinteren.',
      ),
      (
        'Vestkysten får mest sol',
        'Det gjør også de vestlige Vadehavsøyene. Ved vind fra havet gjør det kalde sjøvannet at det dannes færre haugskyer.',
      ),
      (
        'Om sommeren er sola sterkest rundt halv to',
        'Ikke klokka tolv: i Nederland står sola høyest rundt halv to om sommeren. Da er den sterkest.',
      ),
      (
        'I 2025 hadde strømmen negativ pris i 581 timer',
        'Det gjaldt strømbørsen, omtrent 7\u00A0% av året. Årsaken: mer sol- og vindkraft enn det var behov for, på solrike og vindfulle dager om våren og sommeren.',
      ),
      (
        'Oppvaskmaskin: velg eco-programmet',
        'Det tar lengre tid, men bruker over 25\u00A0% mindre strøm enn standardprogrammet. Å alltid kjøre den full i stedet for tre kvart full sparer nesten 20\u00A0% til.',
      ),
    ],
    Country.be => const [
      (
        'Det gir lite å sende strøm ut',
        'Du får bare noen få cent per kWh du sender ut på nettet. Strøm fra nettet koster fort 25 cent eller mer. Mest sparer du ved å bruke din egen solstrøm.',
      ),
      (
        'Kapasitetstariff: unngå store topper',
        'Nettselskapet måler hver måned det kvarteret du tar mest strøm fra nettet. Du betaler etter gjennomsnittet av disse månedstoppene over 12 måneder, minst 2,5 kW. Slå på apparatene ett om gangen, ikke samtidig.',
      ),
      (
        'Billige nettimer fra kl. 11:00 til 17:00',
        'Siden 2026 har dag/natt-tariffen billige timer hver dag fra kl. 11:00 til 17:00, i tillegg til om natten. Det passer med de solrike timene.',
      ),
      (
        'Eldre anlegg: måler som går baklengs, til 2030',
        'Anlegg på inntil 10\u00A0kW fra før 2024 beholder den til utgangen av 2030, også med en digital måler. For dem gir timing lite nå. Nyere eller større anlegg har den ikke.',
      ),
      (
        'Plug-in-solceller: hold deg under 800 W',
        'Under 800\u00A0W med en digital måler trenger du ikke å melde dem. Med en gammel måler må du gi Fluvius beskjed innen 30 dager.',
      ),
      (
        'Se forbruket ditt i Mijn Fluvius',
        'Med en digital måler kan du der se per kvarter hva du tar fra nettet, og hva du sender ut.',
      ),
      (
        'Brussel: nye nettariffer i 2028 og 2030',
        'Fra 1. januar 2028 avhenger en del av nettleien av effekten hjemmet ditt har tilgjengelig, ikke av når du bruker strøm. Fra 1. januar 2030 er det tre blokker: topp 17:00\u2060–\u206022:00, dag 07:00\u2060–\u206017:00, natt 22:00\u2060–\u206007:00.',
      ),
      (
        'Eksklusiv nattariff stopper 1. januar 2028',
        'Da stopper den eksklusive nattariffen for varmtvannsbereder og akkumulerende oppvarming helt, og signalet som slår dem på. Til da slår nettet på en slik bereder: den trenger ingen timer.',
      ),
      _weetje2,
      (
        'Kjør tørketrommelen når du er hjemme',
        'Det råder brannvesenet til. Sørg for å ha en røykvarsler som virker.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'Juli er den solrikeste måneden, ikke juni',
        'I juni er dagene lengst, men i juli skinner sola mest i snitt. Det måler Belgias meteorologiske institutt (KMI) i Uccle.',
      ),
      (
        'Dynamisk avtale: én pris for hvert kvarter',
        'Med en dynamisk avtale endres strømprisen hvert kvarter. Prisene for i morgen er kjent en dag i forveien. Du trenger en digital måler.',
      ),
      (
        'Varmepumpe-bereder: varmtvann på solstrøm',
        'En varmepumpe-bereder bruker mye mindre strøm enn en vanlig elektrisk bereder. La den varme opp vannet når panelene lager strøm, rundt midt på dagen.',
      ),
      (
        'Strøm du sender ut, teller ikke for toppen din',
        'For kapasitetstariffen teller bare strømmen du tar fra nettet. Sender panelene mye strøm ut, blir toppen din ikke høyere.',
      ),
      (
        'Nettleie 2027: rundt 498\u00A0€ i året',
        'I 2027 betaler en gjennomsnittlig husstand i Flandern rundt 498\u00A0€ i nettleie for strøm, med mva. Det er 35\u00A0€ mer enn i 2026.',
      ),
      (
        'Digital måler til alle innen juli 2029',
        'Senest 1.\u00A0juli 2029 skal alle gamle målere i Flandern være byttet til en digital måler.',
      ),
      (
        'Stroomvoorspeller viser sol og vind der du bor',
        'Denne nettsiden fra den flamske regjeringen anslår hver time hvor mye strøm som kommer fra sol og vind, også per kommune. Det finnes også en prognose for i morgen.',
      ),
      (
        'Tarif Impact: tre priser om dagen',
        'Med en digital måler kan du be leverandøren om tarif Impact. Nettet koster da minst fra 01:00 til 07:00 og fra 11:00 til 17:00, og mest fra 17:00 til 22:00.',
      ),
      (
        'Også dyre timer i helgen',
        'Siden 2026 er helgen ikke lenger helt billig med dag/natt-tariffen. Også lørdag og søndag koster strøm mer fra 07:00 til 11:00 og fra 17:00 til 22:00.',
      ),
      (
        'Digital måler: gratis, til alle innen utgangen av 2029',
        'Det er gratis å bytte en gammel måler til en digital måler. Innen 31.\u00A0desember 2029 skal alle målere i Vallonia være digitale.',
      ),
      (
        'Brussel: smart måler på forespørsel, uten ekstra kostnad',
        'Alle husstander i Brussel kan be Sibelga sette opp en smart måler uten ekstra kostnad. Du betaler bare for en ny tilkobling eller en ekstra måler.',
      ),
      (
        'Brussel: hele helgen er lavpris',
        'Med en dag/natt-måler i Brussel betaler du lav pris om natten, hele helgen og på offentlige helligdager. Høy pris gjelder bare på hverdager på dagtid.',
      ),
    ],
    Country.de => const [
      (
        'Det lønner seg mest å bruke din egen strøm',
        'Nye små anlegg får ca. 7,7 cent for hver kWh som sendes ut på nettet (2026). Strøm fra nettet koster i snitt ca. 37 cent. Så hver kWh du bruker selv, er mye mer verdt.',
      ),
      (
        'Solarspitzengesetz: bruk strømmen midt på dagen',
        'Siden 25. februar 2025 kan nye anlegg uten smartmåler sende høyst 60 % av toppeffekten sin ut på nettet. Med smartmåler er det ingen betaling når spotprisene er negative.',
      ),
      (
        'Plug-in-solceller: strøm du sender ut, gir nesten ingenting',
        'Plug-in-anlegg kan ha opptil 800\u00A0W vekselretter og 2 000\u00A0W paneler. Registrer dem i Marktstammdatenregister. Strøm som går ut på nettet, blir nesten aldri betalt.',
      ),
      _weetje1,
      (
        'Hjemmebatteri: regn på det først',
        'Et batteri lønner seg ikke for alle hjem. Det avhenger av strømprisen din, betalingen for overskuddsstrøm og hvor mye strøm du bruker om kvelden.',
      ),
      (
        'Kjør tørketrommelen bare når noen er hjemme',
        'Stiftung Warentest råder til ikke å kjøre tørketrommelen uten tilsyn, for eksempel når du er ute. Sett opp en røykvarsler i rommet der den står.',
      ),
      (
        'Ladeboks eller varmepumpe: nettet kan skru ned',
        'Nettselskapet kan skru ned nye ladebokser, varmepumper og hjemmebatterier, men aldri slå dem helt av. En billigere nettleie etter tid på døgnet får du bare med et av disse apparatene. Den gjelder da for all strøm gjennom samme måler.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Ingen mva. på solcellepaneler og hjemmebatteri',
        'Du betaler ingen mva. på solcellepaneler på eller ved boligen din. Det gjelder også vekselretteren, monteringen og et hjemmebatteri.',
      ),
      (
        'Leier eller leilighet: du kan be om balkongsolceller',
        'En utleier må i prinsippet tillate balkongsolceller; et annet utseende alene er ingen grunn til å si nei, slo den føderale høyesteretten fast. I en eierseksjon må eierne også tillate det, men bestemmer hvordan.',
      ),
      (
        'Ingen inntektsskatt på solstrømmen din',
        'Det solcellepaneler opptil 30\u00A0kWp på en enebolig tjener, er fritt for inntektsskatt. Det gjelder også betalingen for strøm du sender ut på nettet.',
      ),
      (
        'Alle strømleverandører må tilby en dynamisk pris',
        'Siden 2025 må alle strømleverandører tilby en dynamisk pris. Du trenger en smart måler for det. Du kan be om en selv; et engangsbeløp på opptil 100\u00A0euro regnes som rimelig.',
      ),
      (
        'Spotprisen endres hvert kvarter',
        'Siden oktober 2025 har strømbørsen en pris for hvert kvarter. Bud for neste dag må være inne innen 12:00, så om ettermiddagen er morgendagens priser kjent.',
      ),
      (
        '573 timer med negativ strømpris',
        'I 2025 var spotprisen på strøm negativ i 573 timer, flere enn i 2024 (457 timer). Med en dynamisk pris er slike timer den billigste tiden å vaske.',
      ),
      (
        'Mye mindre sol om vinteren',
        'I juni og juli faller det i snitt over 160\u00A0kWh sollys på hver kvadratmeter, i desember under 20\u00A0kWh. Panelene dine gir altså mye mindre om vinteren.',
      ),
      (
        'Kalde, solrike dager er bra for solcellepaneler',
        'Solcellepaneler virker mer effektivt når det er kaldt. En klar, kald dag gir derfor ganske mye strøm.',
      ),
      (
        'En kort vask sparer ikke strøm',
        'Et kort program sparer tid, ikke energi. Temperaturen betyr mye mer enn lengden. Velg Eco-programmet til vanlig tøy.',
      ),
      (
        'Oppvaskmaskin: ikke skyll først',
        'En full oppvaskmaskin på Eco-programmet bruker mindre enn oppvask for hånd. Ikke skyll tallerkenene først, særlig ikke i varmt vann.',
      ),
      (
        '2025: rekordår for solstrøm',
        'I 2025 kom 16\u00A0% av all strøm laget i Tyskland fra solcellepaneler: 70,1\u00A0milliarder kWh. Det er det meste i et helt år siden tellingen startet i 2018.',
      ),
      (
        'Del solstrømmen din med andre',
        'Siden 1.\u00A0juni 2026 må nettselskapet ditt gjøre det mulig å dele strøm fra anlegget ditt med andre i sitt nettområde (energy sharing). Resten av strømmen kjøper de fortsatt fra en leverandør.',
      ),
    ],
    Country.at => const [
      (
        'Å bruke strømmen selv er som regel mer verdt',
        'Mange leverandører betaler bare ca. 2⁠–⁠6 cent for hver kWh du sender ut (2026). OeMAG betaler markedsprisen, som fastsettes på nytt hver måned. Strøm fra nettet koster mye mer.',
      ),
      (
        'Nye anlegg: nettselskapet kan begrense til 70\u00A0%',
        'For nye eller utvidede anlegg kan nettselskapet begrense det du sender ut til 70\u00A0% av panelenes effekt. Et hjem sender da bare ca. 2\u00A0% mindre ut i året. Bruk mer selv midt på solrike dager.',
      ),
      _weetje1,
      (
        'Hjemmebatteri: regn på det først',
        'Et batteri bruker ofte mange år på å tjene seg inn. Noen delstater gir tilskudd, for eksempel Burgenland. Regn på det med ditt eget forbruk.',
      ),
      _weetje3,
      (
        'Sommer: billigere nett fra 10:00 til 16:00',
        'Fra 1. april til 30. september er nettleien per kWh 20\u00A0% lavere hver dag fra 10:00 til 16:00 (2026). Tidsrommet kommer igjen i 2027. Du trenger en smart måler som måler forbruket ditt hvert kvarter.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Del solstrøm uten å starte en forening',
        'Med den nye strømloven (ElWG) kan du også dele solstrøm gjennom en peer-to-peer-avtale. Du trenger ikke lenger starte en forening. Prisen avtaler dere selv, og den kan også være gratis.',
      ),
      (
        'Energifellesskap: færre avgifter på delt strøm',
        'I et fellesskap for fornybar energi (EEG) betaler du ikke elavgift og ikke bidrag til fornybar energi for delt strøm. I den lokale eller regionale sonen er også nettleien lavere.',
      ),
      (
        'En kort topp når du slår på, teller ikke av seg selv',
        'For den nye prisen på den høyeste toppen din teller snittet for et helt kvarter. Noen minutter med høy effekt når du slår på et apparat, gjør ikke det kvarteret dyrt av seg selv.',
      ),
      (
        'Fra oktober 2027: billigere nett vinternetter',
        'Fra 1. oktober til 31. mars blir nettleien lavere hver natt fra 23:00 til 05:00, første gang i oktober 2027. Nettselskapet må kunne lese av smartmåleren din hvert kvarter.',
      ),
      (
        'Måling hvert kvarter: ofte slår du det på selv',
        'For den billigere nettleien om sommeren trenger du en smartmåler som måler hvert kvarter. Det kan du som regel slå på selv i kundeportalen.',
      ),
      (
        'En dynamisk avtale passer ikke for alle',
        'Med en dynamisk avtale endres prisen hver time eller til og med hvert kvarter, og du får vite prisene først dagen før. Bruker du mest strøm tidlig om morgenen og om kvelden, er fastpris trolig bedre, ifølge departementet.',
      ),
      (
        'Sosialtariff: 6 cent per kWh for energien',
        'Er du fritatt for ORF-avgiften (ikke som student), betaler du bare 6 cent per kWh for energien, for høyst 2 900 kWh i året. Nettleie, skatter og avgifter kommer i tillegg.',
      ),
      (
        'Varmepumpe: opptil 5 000 euro i støtte i 2027',
        'Bytter du ut olje-, gass- eller kullfyring eller elektriske varmelagringsovner med en varmepumpe, får du opptil 5 000 euro i 2027, så lenge det er penger igjen. Søk før du bestiller noe: arbeid gjort før teller ikke.',
      ),
      (
        'Sola varierer mye fra sted til sted',
        'I Neusiedl am See skinner sola i snitt rundt 2 100 timer i året, i Krimml bare rundt 1 360 timer. Hvor mye solstrøm du lager, avhenger altså mye av hvor du bor.',
      ),
      (
        'Rundt 11 GW solcellepaneler',
        'Ved utgangen av 2025 hadde Østerrike rundt 11 GW solcellepaneler. Bare i 2025 kom det til rundt 1,8 GW.',
      ),
      (
        'Flere elbiler enn bensin- og dieselbiler til sammen',
        'I oktober 2026 ble det registrert 8 434 nye elbiler i Østerrike. For andre måned på rad var det flere enn nye bensin- og dieselbiler til sammen.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Plug-in-solceller: under 800\u00A0W',
        'Under 800 watt trenger du ingen nettilknytningsavtale. Gi nettselskapet ditt beskjed to uker før du slår anlegget på.',
      ),
      (
        'Fra 2027: det høyeste kvarteret ditt teller',
        'Fra 2027 tar nettselskapet ditt også betalt etter det høyeste kvarteret ditt i måneden. Når det starter, varierer mellom nettområdene. Senest 1. juli 2028 gjelder det alle. Kjør store apparater etter hverandre: da holder toppen seg lav.',
      ),
    ],
    Country.ch => const [
      (
        'Egen bruk gir ca. 15⁠–⁠20 Rp mer per kWh enn å sende strømmen ut',
        'I 2026 koster strøm fra nettet ca. 27,7 Rp per kWh (median). Solstrøm du sender ut, gir 6⁠–⁠13 Rp, avhengig av strømleverandøren din.',
      ),
      (
        'Det lønner seg mest å bruke din egen strøm',
        'Fra 1. januar 2027 koster strøm fra nettet ca. 26,5 Rp per kWh (median). Solstrøm du sender ut, gir mye mindre, så det sparer mest å bruke den selv.',
      ),
      (
        "Mange nettselskaper: høyst 70\u00A0% ut på nettet",
        "Mange nettselskaper (for eksempel CKW og WWZ) lar nye anlegg og anlegg med ny vekselretter sende ut høyst 70\u00A0% av panelenes effekt. Siden 1. januar 2026 tillater loven at de på den måten kutter høyst 3\u00A0% av årsproduksjonen. Bruk mer selv midt på solrike dager.",
      ),
      (
        'Fra 2027 kan betalingen følge markedsprisen',
        'Fra 1. januar 2027 kan strømleverandøren din betale prisen i det øyeblikket du sender strømmen ut. Midt på solrike dager er den prisen ofte lav. Små anlegg beholder et minstebeløp som står i loven.',
      ),
      (
        'Sjekk tariffen din om natten og midt på dagen',
        'Mange strømleverandører fjerner den billige nattariffen. Noen gjør i stedet strømmen billigere midt på dagen. Se på tariffbladet ditt før du kjører maskiner om natten.',
      ),
      (
        'Plug-in-solceller: opptil 600 W',
        'Små plug-in-solcelleanlegg er tillatt opptil 600 watt. Gi nettselskapet ditt beskjed før du slår dem på.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Del solstrøm med naboer: 40\u00A0% mindre nettleie",
        "Siden 1. januar 2026 kan du danne et lokalt strømfellesskap (LEG) med naboer i samme nettområde. For solstrømmen dere deler, betaler du 40\u00A0% mindre nettleie, eller 20\u00A0% hvis strømmen må gjennom en transformator.",
      ),
      (
        "Små anlegg: minst 6 Rp per kWh",
        "Anlegg under 30 kW får etter loven minst 6 Rp per kWh for solstrøm du sender ut. Er markedsprisen lavere, betaler nettselskapet ditt mellomlegget hvert kvartal.",
      ),
      (
        "Bratte paneler gir en bonus",
        "Står panelene dine minst 75 grader på skrå, for eksempel på en fasade? Da gir Pronovo en bonus i tillegg til engangsstøtten: 400 CHF per kW hvis de er bygd inn i fasaden, 200 CHF per kW hvis de er montert på den.",
      ),
      (
        "Engangsstøtte fra 2 kW",
        "Engangsstøtten fra Pronovo gjelder bare anlegg på minst 2 kW på et fast sted. Et lite plug-in-panel får ikke støtte.",
      ),
      (
        "2027: energi og nett koster nesten like mye",
        "I 2027 betaler en vanlig husholdning ca. 11,35 Rp per kWh for selve energien og 10,94 Rp for nettet (median). Prisen i din kommune står på strompreis.elcom.admin.ch.",
      ),
      (
        "Dynamisk nettleie er nå lov",
        "Siden 2026 kan nettselskapet ditt ta en dynamisk nettleie som belønner forbruk når nettet er rolig. Er det standardtariffen, må det også tilby en tariff uten dynamisk del.",
      ),
      (
        "Vaskemaskin: ca. 10\u00A0% av strømmen din",
        "En vaskemaskin bruker i snitt ca. 10\u00A0% av strømmen i en husholdning. Velg spareprogrammet på 20\u2060–\u206030 grader: det tar lengre tid, men hurtigprogrammet bruker mye mer strøm og vann.",
      ),
      (
        "Oppvaskmaskinen slår håndoppvask",
        "En moderne oppvaskmaskin bruker halvparten så mye vann og en firedel mindre strøm enn å vaske samme oppvask for hånd. Start den først når den er full, og ikke skyll på forhånd.",
      ),
      (
        "Solstrøm dekker nesten 14\u00A0% av forbruket",
        "I 2025 laget solpaneler i Sveits 7948 GWh strøm. Det er 13,7\u00A0% av all strømmen landet brukte det året.",
      ),
      (
        "I april var solstrøm bare verdt 2,3 Rp",
        "I april 2026 var solstrøm i snitt bare verdt 2,3 Rp per kWh på markedet (uten mva.). Strøm fra nettet koster over ti ganger så mye. Egen bruk lønner seg altså ekstra om våren.",
      ),
      (
        "Se hvor mye sol taket ditt får",
        "På sonnendach.ch viser myndighetene for hvert tak hvor mye strøm og varme det kan gi. Det finnes også en versjon for fasader.",
      ),
      (
        "En bil står stille 23 timer i døgnet",
        "Ifølge EnergieSchweiz står en personbil i snitt stille 23 timer i døgnet. Det er altså ofte tid til å lade en elbil mens sola skinner.",
      ),
    ],
    Country.li => const [
      (
        'Spør hva du får for strøm du sender ut',
        'Sammenlign det du får for strøm du sender ut, med strømprisen din. Koster strøm fra nettet mer, sparer du mest ved å bruke den selv.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      (
        'Fra 2027: ditt høyeste kvarter teller',
        'Fra 1. januar 2027 betaler du hos Liechtensteinische Kraftwerke (LKW) også for kvarteret i måneden der du bruker mest strøm samtidig: 2,10 CHF per kW. Fra 17:00 til 22:00 koster hver kWh 2,10 Rp ekstra. Slå på apparatene etter hverandre.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Innmating: børsprisen for hvert kvarter',
        'Med LKWs markedsprisavregning får strøm du mater inn, børsprisen for hvert kvarter, men aldri mindre enn null. På solrike ettermiddager er prisen ofte lav: da lønner det seg mest å bruke strømmen selv.',
      ),
      (
        '303 timer med pris under null',
        'I 2025 var prisen på strømbørsen under null i 303 timer. Med så mange solcellepaneler skjer det oftere og oftere. Lavest var den 11. mai mellom 13:00 og 14:00.',
      ),
      (
        'Nettet koster mindre om sommeren',
        'I 2027 koster nettet hos LKW 6,70 Rp per kWh fra 1. april til 30. september. Fra oktober til mars er det 8,80 Rp per kWh (uten mva.).',
      ),
      (
        'LKWfree: fra 2027 en pris per kvarter',
        'Fra 2027 følger den dynamiske tariffen LKWfree børsprisen for hvert kvarter, pluss 1,40 Rp per kWh. Morgendagens priser ser du en dag i forveien.',
      ),
      (
        'Annen tariff? Bare fra 1. januar eller 1. juli',
        'Hos LKW kan du bare bytte tariff fra 1. januar eller 1. juli. Si fra to måneder før: for 1. juli altså senest i slutten av april.',
      ),
      (
        'Solcellepaneler: 650 CHF per kWp fra staten',
        'På et eksisterende tak gir staten 650 CHF per kWp, altså 6 500 CHF for 10 kWp. Kommunen legger som regel til opptil samme beløp. Spør kommunen din.',
      ),
      (
        'Støtte? Først tilsagnet, så start',
        'Start med solcellepaneler eller varmepumpe først når støtten er innvilget. Starter du før, mister du retten til støtte.',
      ),
      (
        'Varmepumpe-varmtvannsbereder: 750 CHF i støtte',
        'Til en varmtvannsbereder med varmepumpe gir staten 750 CHF. Det gis støtte til én bereder per bolig.',
      ),
      (
        'Hver tredje bygning lager solstrøm',
        'Ved utgangen av 2025 hadde Liechtenstein 3 852 solcelleanlegg med til sammen 87,1 MWp. Så omtrent en tredjedel av alle bygninger lager egen solstrøm.',
      ),
      (
        'Vask på 20 grader',
        'Klær som ikke er veldig skitne, blir godt rene på 20 grader, sier LKW. Det sparer opptil 70\u00A0% energi sammenlignet med vask på 60 grader.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Plug-in-solceller: opptil 600\u00A0W',
        'Små plug-in-solcelleanlegg er tillatt opptil 600 watt. Registrer anlegget ditt hos LKW. LKW tilpasser måleren din gratis.',
      ),
    ],
    Country.lu => const [
      (
        'Sende ut eller bruke selv?',
        'Sjekk hva du får for strøm du sender ut, og sammenlign det med strømprisen din. Koster strøm fra nettet mer, lønner det seg mest å bruke den selv.',
      ),
      _weetje1,
      _weetje2,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Fast betaling for anlegg fra 2027',
        'Begynner anlegget ditt på opptil 10 kWp å levere strøm til nettet i 2027, er den faste betalingen 0,1293 euro per kWh. Fra 10 til 30 kWp er den 0,1215 euro.',
      ),
      (
        'Klimabonus eller fast betaling',
        'Får du Klimabonus for nye solcellepaneler, gir du avkall på en fast betaling for strøm du leverer til nettet. Overskuddet kan du likevel selge til markedspris.',
      ),
      (
        'Klimabonus trukket rett fra regningen',
        'Fra 1. januar 2027 kan Klimabonus for nye solcellepaneler, med eller uten batteri, trekkes rett fra regningen. Firmaet må gi deg hele beløpet som rabatt.',
      ),
      (
        'Hjemmebatteri: opptil 2\u00A0250 euro i Klimabonus',
        'For et hjemmebatteri til solcellepanelene dine får du Klimabonus. Batteriet må være på minst 2 kWh; fra 9 kWh får du det høyeste beløpet på 2\u00A0250 euro.',
      ),
      (
        'Varmepumpe: høyere Klimabonus ut juni 2027',
        'Bestiller du en varmepumpe til en eksisterende bolig senest 30. juni 2027, er Klimabonus høyere. Regningen må da være utstedt senest 31. desember 2028.',
      ),
      (
        'Smartmåleren din måler hvert kvarter',
        'Smarty-måleren fra Creos lagrer strømforbruket ditt hvert kvarter. Måleren har en kontakt for en egen skjerm eller et smarthussystem.',
      ),
      (
        'Juli: seks ganger så mye sol som desember',
        'Ifølge MeteoLux skinner sola i snitt omtrent seks ganger så lenge i juli som i desember. Panelene dine gir altså mye mindre strøm om vinteren.',
      ),
      (
        'Sola er den største strømkilden',
        'I 2025 kom 34\u00A0% av strømmen som ble produsert i Luxembourg, fra sola. For første gang gikk sol dermed forbi vind.',
      ),
      (
        'Eldre anlegg? Gratis bytte til egenforbruk',
        'Leverer det eldre anlegget ditt all strømmen til nettet? Du kan bytte til å bruke den selv uten ekstra kostnad. Kontakt nettselskapet ditt for dette.',
      ),
      (
        'Tørketrommel: velg stryketørt',
        'Programmet stryketørt bruker mindre energi enn skaptørt. Enda bedre: heng klærne ute og sentrifuger dem godt først.',
      ),
      (
        'Strømrabatt også i 2027',
        'Regjeringen har avtalt å fortsette å betale 4 cent per kWh (inkl. mva.) av strømprisen din i 2027. Det gjelder husholdninger som bruker under 25\u00A0000 kWh i året.',
      ),
      (
        'Nettkostnader: følg med på effekten din',
        'Siden 1. januar 2025 har hver husholdning en referanseeffekt. Bruker du mer strøm samtidig, koster den ekstra delen mer per kWh. For de fleste husholdninger betyr det lite akkurat nå. Det hjelper å kjøre apparater etter hverandre.',
      ),
    ],
    Country.gb => const [
      (
        'Din egen solstrøm er mer verdt enn eksport',
        'Hver enhet (kWh) du bruker selv, sparer ca. 33p med pristaket for januar⁠–⁠mars 2027. De fleste eksporttariffer betaler mellom 3p og 15p per enhet.',
      ),
      (
        'Sjekk hva eksporttariffen din betaler',
        'Store leverandører må betale deg mer enn 0p for hver enhet du sender ut. Noen betaler bare ca. 3p; tariffer for deres egne kunder betaler ofte 12p til 15p. Den som kjøper strømmen din, trenger ikke være strømleverandøren din.',
      ),
      (
        'Gammel Feed-in Tariff? Hver enhet du bruker, teller',
        'Med en gammel Feed-in Tariff og ingen eksportmåler regnes eksporten din som regel som halvparten av det panelene dine produserer. Å bruke mer hjemme senker ikke den betalingen.',
      ),
      (
        'Plug-in-solceller er tillatt siden 27. august 2026',
        'I England, Skottland og Wales kan du bruke ett godkjent plug-in-sett på opptil 800\u00A0W per bolig. Kjøp et komplett sett. Det er ennå ikke tillatt i Nord-Irland.',
      ),
      (
        'Ingen mva. på strøm til 31. mars 2027',
        'Det er ingen mva. på strøm i hjemmet fra 1. oktober 2026 til 31. mars 2027. Solcellepaneler og batterier som en installatør setter opp, har også 0 % mva. fram til da.',
      ),
      (
        'Nord-Irland: det lønner seg mest å bruke strømmen selv',
        'Power NI tar ca. 34p per enhet inkl. mva. siden juli 2026. For eksport betaler selskapet 11,88p per enhet fra 1. oktober 2026 til 30. september 2027, utbetalt én gang i året.',
      ),
      (
        'Elbil: ladeboksen kan starte senere',
        'Nye hjemmeladere unngår som standard de travle timene på hverdager. Det kan du endre. De kan også starte opptil en halvtime senere enn innstilt. Ladingen kan altså begynne etter tiden som vises.',
      ),
      (
        'Kjør tørketrommelen bare når noen er hjemme',
        'Brannvesenet i Cornwall råder deg til aldri å la vaskemaskin eller tørketrommel gå om natten eller uten tilsyn. Brannvesenet i London råder deg til å rense filteret i tørketrommelen etter hver kjøring.',
      ),
      (
        'Tørketrommel med varmepumpe? Sjekk tilbakekallingen',
        'Brannvesenet i London ber folk slutte å bruke visse tørketromler med varmepumpe fra Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona og Montpellier. Sjekk din og få den utbedret.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: billige timer er som regel om natten',
        'Med Economy 7 får du sju billigere timer hver natt, som regel fra 00:00 til 07:00. De nøyaktige timene avhenger av strømleverandøren og måleren din. Sjekk regningen.',
      ),
      (
        'Strøm er dyrest tidlig på kvelden',
        'På engrosmarkedet er strøm som regel dyrest i kveldstoppen og billigst om natten. Ofgem nevner 16:00 til 19:00 som kveldstoppen.',
      ),
      (
        'Få betalt for å bruke mindre strøm når det er travelt',
        'Med Demand Flexibility Service fra NESO, som driver kraftsystemet, kan strømleverandøren din belønne deg for å bruke mindre strøm i travle timer. Du trenger en smart måler. Å stå over koster ingenting.',
      ),
      (
        'Hvor ren er strømmen din? Se dager frem',
        'NESO varsler for hver region i Storbritannia hvor ren strømmen er, mer enn fire dager frem, på carbonintensity.org.uk. Kjør maskinene når strømmen er renest.',
      ),
      (
        'Utsatt start: høyst én dag frem',
        'Etter loven kan utsatt start på en ny vaskemaskin, kombinert vask-tørk eller oppvaskmaskin ikke settes mer enn én dag frem. Sett den altså tidligst opp dagen før de solrike timene.',
      ),
      (
        'Plug-in-solceller i England: ikke på tre',
        'Uten byggetillatelse kan et plug-in-sett med solceller i England ikke festes på en trevegg, trebalkong, et tregjerde eller en treport, eller på trekledning. Velg et sted som ikke er av tre.',
      ),
      (
        'Ingen inntektsskatt på solstrøm du selger',
        'Du betaler ikke inntektsskatt av strøm du selger fra solcellepaneler ved hjemmet ditt. Vilkåret: du har ikke tenkt å lage mye mer strøm enn hjemmet bruker.',
      ),
      (
        'Shetland: mai er solrikere enn juni',
        'I Lerwick på Shetland skinner sola i snitt rundt 192 timer i mai, mer enn i juni (148 timer). I desember er det bare rundt 21 timer.',
      ),
      (
        'Nord-Irland: Economy 7 følger klokka',
        'Hos Power NI går de sju billige timene fra 01:00 til 08:00 i vintertid og fra 02:00 til 09:00 i sommertid. De flyttes når klokka stilles om.',
      ),
      (
        'Nord-Irland: mai er den mest solrike måneden',
        'I Nord-Irland skinner sola mest i mai og minst i desember. Juli og august har ofte mindre sol enn man tror, med mer skyer og vestavind.',
      ),
    ],
    Country.fr => const [
      (
        'Din egen solstrøm er verdt ca. 0,19 € per kWh',
        'Strøm fra nettet koster ca. 0,20 € per kWh (tarif Bleu Base siden 1. august 2026). Nye anlegg (fra 5. juni 2026) får bare 0,011 € for hver kWh som sendes ut på nettet.',
      ),
      (
        'Ingen solbonus lenger for nye anlegg',
        'Siden 5. juni 2026 får nye anlegg ikke lenger «prime à l’autoconsommation», og betalingen for overskuddsstrøm falt til 0,011 € per kWh. Eldre avtaler beholder satsen sin i 20 år.',
      ),
      (
        'De billige timene flytter til ettermiddagen',
        'Enedis flytter en del av «heures creuses» til ettermiddagen, avhengig av årstiden. Sjekk regningen din: timene dine kan ha endret seg.',
      ),
      (
        'Plug-in-solcellesett: gi Enedis beskjed først',
        'Et plug-and-play-solcellesett må meldes til Enedis med den gratis CACSI-avtalen. Strøm som settet sender ut på nettet, blir ikke betalt. Kjør derfor maskinene dine mens settet produserer.',
      ),
      (
        'Tempo: bruk solstrømmen på de røde dagene',
        'Med Tempo-ordningen koster strøm i topptimene på de 22 røde dagene mer enn 0,70 € per kWh. Kjør maskinene dine på solstrøm på en rød dag, eller vent på en blå dag.',
      ),
      (
        'Kjør tørketrommelen bare når du er hjemme',
        'En brannmann råder til ikke å kjøre tørketrommelen når du er ute eller sover. Rens lofilteret etter hver bruk. Alle hjem må ha en røykvarsler.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Solcellepaneler på taket? Først til kommunen',
        'For solcellepaneler på et tak sender du først inn en «déclaration préalable» til mairie. Når saken er komplett, har kommunen 1 måned til å svare. Uteblir svaret, betyr det som regel ja.',
      ),
      (
        '5,5\u00A0% mva. på små solcelleanlegg',
        'Paneler på opptil 9 kW på en bolig har 5,5\u00A0% mva. i stedet for 20\u00A0%. Installatøren må være sertifisert, og strømmen må brukes på stedet. Et hjemmebatteri er ikke med.',
      ),
      (
        'Opptil 3 kWp: ingen skatt på solgt strøm',
        'Penger for strøm fra et anlegg på opptil 3 kWp er fri for inntektsskatt og sosiale avgifter. Det gjelder salg av alt eller bare overskuddet, hvis anlegget ikke brukes i arbeid.',
      ),
      (
        'Tempo: morgendagens farge kl. 10:30',
        'RTE publiserer hver dag kl. 10:30 Tempo-fargen for neste dag. Da vet du i tide om vaskemaskinen bør gå i dag eller i morgen.',
      ),
      (
        '24. og 31. desember er aldri røde',
        'Siden 1. november 2026 kan 24. og 31. desember ikke lenger være røde Tempo-dager. De kan fortsatt være blå eller hvite.',
      ),
      (
        'Alltid minst 5 billige timer om natten',
        'Selv med billige timer på ettermiddagen beholder du minst 5 billige timer på rad om natten, mellom 23:00 og 07:00.',
      ),
      (
        'Varmtvannsbereder med tidsur? Still det selv',
        'En bereder som er koblet til måleren, følger de nye billige timene av seg selv. Bruker du et manuelt tidsur, husk å stille det når timene dine endres.',
      ),
      (
        'Den regulerte prisen endres i februar og august',
        'Tarif Bleu endres to ganger i året, i februar og i august. Sjekk da om det fortsatt sparer like mye å flytte forbruket.',
      ),
      (
        'Midt på dagen koster strøm noen ganger under null',
        'I 2025 var engrosprisen negativ i 513 timer, mest rundt midt på dagen fra april til august. Med fast pris ser du ikke dette på regningen.',
      ),
      (
        'Sør får nesten dobbelt så mye sol',
        'Brest og Rouen får rundt 1500 soltimer i året, Marseille rundt 2800. Jo lenger sør du bor, desto mer strøm lager panelene dine.',
      ),
      (
        'EcoWatt: værmeldingen for strøm',
        'EcoWatt fra RTE og ADEME viser hvor presset strømnettet er. Grønn: ingen varsel. Oransje: nettet er stramt. Rødt: svært stramt, og uten lavere forbruk blir det strømbrudd.',
      ),
      (
        'Hjemmebatteri: sjelden lønnsomt i Frankrike',
        'Ifølge photovoltaique.info lønner et batteri for din egen solstrøm seg sjelden i Frankrike, fordi det koster mye. Kjør heller maskinene når sola skinner.',
      ),
    ],
    Country.dk => const [
      (
        'Det er fortsatt bedre å bruke solstrømmen din enn å selge den',
        'Overskudd betales med timeprisen på strømmarkedet, om våren midt på dagen ofte bare ca. 20 øre per kWh. Å kjøpe strøm koster mye mer, fordi nettleie og mva. kommer i tillegg.',
      ),
      (
        'Unngå kl. 17⁠–⁠21 om vinteren',
        'Fra 1. oktober til 31. mars tar de fleste nettselskapene sin høyeste tariff fra kl. 17:00 til 21:00. Hos Radius er det vinteren 2026\u2060–\u206027 ca. 100 øre per kWh mot ca. 11 øre om natten.',
      ),
      (
        'Elavgiften er nesten null i 2026 og 2027',
        'Elafgift er ca. 1 øre per kWh fra 1. januar 2026 til 31. desember 2027. Før var den ca. 90 øre. Strømmen er billigere, så det sparer litt mindre å flytte forbruket til sola.',
      ),
      (
        'Plug-in-solceller: ikke i en vanlig stikkontakt',
        'I Danmark kan solcellepaneler ikke kobles til med et vanlig støpsel i en stikkontakt. Balkongpaneler er bare tillatt når en autorisert elektriker kobler dem til som et vanlig anlegg.',
      ),
      (
        'Tørketrommel: røykvarsler og rent filter',
        'Ifølge Bolius kan en røykvarsler som virker, redde liv ved brann: test den jevnlig. Rens lofilteret i tørketrommelen etter hver kjøring.',
      ),
      (
        'Nettariffen endrer seg gjennom døgnet',
        'Forbrugerrådet Tænk: med fast eller variabel strømpris endrer nettariffen seg likevel gjennom døgnet. Om vinteren er den som regel høyest fra kl. 17:00 til 21:00. Flytt det du kan til de billigste timene.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Ikke slå av fryseren i dyre timer',
        'Det danske Energistyrelsen sier: ikke slå av fryseren for å spare noen kroner. Maten holder seg dårligere, og etterpå bruker fryseren mer strøm for å bli kald igjen.',
      ),
      (
        'Et langt eco-program bruker mindre',
        'Ifølge Sparenergi bruker et kort oppvaskprogram ofte mer energi enn et langt eco-program. Velg eco og la det gå i ro mens sola skinner.',
      ),
      (
        'Utsatt start koster nesten ingenting',
        'Ifølge Sparenergi bruker en vaskemaskin som venter på starttiden bare noen få watt. Å starte senere lønner seg selv med fast kWh-pris: transport av strøm er billigere om natten.',
      ),
      (
        'Mest sol rundt Kattegat og på Bornholm',
        'I Danmark skinner sola i snitt ca. 1669 timer i året (1991–2020). Kattegat-regionen og Bornholm får mest sol, midtre Jylland minst.',
      ),
      (
        'Fem ganger så mye sol i juni som i desember',
        'Normalt skinner sola ca. 227 timer i juni og bare ca. 43 timer i desember (DMI, 1991–2020). Om vinteren lager solcellene derfor mye mindre strøm.',
      ),
      (
        'Solcellene virker også uten synlig sol',
        'Danmark er ikke landet med flest soltimer. Likevel fungerer solenergi godt der, sier Energistyrelsen: sola trenger ikke være synlig for at solcellene skal lage strøm.',
      ),
      (
        'Verdens første havvindpark',
        'Verdens første havvindpark er dansk: Vindeby utenfor Lolland, fra 1991. I dag kommer over 40\u00A0% av den danske strømmen fra vindturbiner.',
      ),
      (
        'Ca. 175\u00A0000 solcelleanlegg',
        'Per 30. september 2026 hadde Danmark 175\u00A0455 nettilknyttede solcelleanlegg, til sammen ca. 5468\u00A0MW.',
      ),
      (
        'Hver fjerde bil er en elbil',
        'Ved utgangen av oktober 2026 var det 741\u00A0200 elbiler i Danmark: 24,9\u00A0% av alle personbiler. Nesten 9 av 10 eies av husholdninger.',
      ),
      (
        'Elbil i vanlig stikkontakt: høyst 6\u00A0A',
        'En vanlig dansk stikkontakt tåler bare 6\u00A0A over lang tid, sier Sikkerhedsstyrelsen. Bedre: en ladekurs med egen jordfeilbryter, lagt av en autorisert elektriker (Bolius).',
      ),
      (
        'Fradrag for montering av solceller eller varmepumpe',
        'Arbeidslønn for solceller (også med batteri) eller varmepumpe gir håndværkerfradrag: opptil 9\u00A0200\u00A0DKK per person i 2027 (9\u00A0000\u00A0DKK i 2026). Materialer teller ikke, og ikke betal kontant.',
      ),
      (
        'Selge solstrøm: skattefritt opptil 7\u00A0000\u00A0DKK',
        'Strøm du bruker selv, er skattefri. Selger du for mer enn 7\u00A0000\u00A0DKK i året, regnes som regel 60\u00A0% av beløpet over som inntekt (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Det lønner seg ofte best å bruke din egen solstrøm',
        'Se hva du får for strøm du selger, og hva du betaler for strøm fra nettet. Koster det mer å kjøpe? Bruk da din egen strøm når sola skinner.',
      ),
      (
        'Reglene varierer fra land til land',
        'Nettomåling, betaling for overskuddsstrøm, plug-in-solceller og nettleie varierer fra land til land og noen ganger fra region til region. Spør nettselskapet eller strømleverandøren din hva som gjelder for deg.',
      ),
      (
        'Plug-in-solceller: sjekk reglene først',
        'I noen land kan du sette små paneler i en stikkontakt. I andre kan bare en elektriker koble dem til.',
      ),
      (
        'Tørketrommel: bare når du er hjemme',
        'Kjør tørketrommelen bare når du er hjemme og våken. Rens lofilteret etter hver bruk. Sørg for å ha en røykvarsler som virker.',
      ),
      (
        'Værvarselet kan være mindre nøyaktig her',
        'Her kommer værvarselet fra en værmodell, ikke fra målinger i nærheten. En sky kan komme tidligere eller senere enn modellen viser. Se også selv på himmelen.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Den sørlige halvkule: sommer rundt desember',
        'Bor du sør for ekvator? Da er det sommer rundt desember og vinter rundt juni. De mest solrike månedene ligger der rundt nyttår.',
      ),
      (
        'I januar er jorda nærmest sola',
        'Likevel er det vinter i nord. Årstidene kommer av jordas helning, ikke av avstanden til sola.',
      ),
      (
        'Solmiddag flytter seg gjennom året',
        'Øyeblikket når sola står høyest, heter solmiddag. Det flytter seg gjennom året, så det faller ikke på samme klokkeslett hver dag.',
      ),
      (
        'Solcellepaneler liker kulde',
        'Solceller virker som regel best ved lave temperaturer. En solrik, kjølig dag er altså bra for panelene dine.',
      ),
      (
        'Vask: mesteparten av energien varmer vann',
        'Omtrent 90\u00A0% av energien til en vaskemaskin går til å varme vann. En kaldere vask bruker mye mindre strøm.',
      ),
      (
        'Oppvaskmaskin: full maskin, ikke skyll først',
        'En oppvaskmaskin bruker omtrent like mye strøm og vann halvfull som full. Forskylling koster ekstra vann og energi: skrap bare av matrestene.',
      ),
      (
        'Varmepumpetørketrommel: mye mindre strøm',
        'En varmepumpetørketrommel bruker rundt 70\u00A0% mindre energi enn en vanlig tørketrommel.',
      ),
      (
        'Den første brukbare solcellen er fra 1954',
        'Forskere hos Bell Telephone i USA laget i 1954 den første solcellen som virkelig kunne brukes. Panelene dine bygger videre på den.',
      ),
      (
        'I 2025 gikk sol forbi vind',
        'I 2025 laget solceller for første gang mer strøm enn vindturbiner på verdensbasis: 2\u00A0778 TWh, 30\u00A0% mer enn i 2024.',
      ),
      (
        'Nesten overalt 3 til 5 kWh om dagen',
        '93\u00A0% av alle mennesker bor i et land der 1 kWp solceller gir 3 til 5 kWh om dagen i snitt. I solrike land varierer produksjonen ofte lite gjennom året.',
      ),
      (
        'Spania: hele helgen er lavpris',
        'Med den spanske tariffen 2.0TD er lørdag, søndag og nasjonale helligdager med fast dato lavpristid hele dagen. På hverdager er strøm dyrest fra 10:00 til 14:00 og fra 18:00 til 22:00 (Ceuta og Melilla: en time senere).',
      ),
      (
        'Ontario: svært billig strøm om natten',
        'Med tariffen Ultra-Low Overnight i Ontario (Canada) koster strøm 3,7 cent per kWh hver natt fra 23:00 til 07:00. På hverdager fra 16:00 til 21:00 koster den 37,7 cent. Priser i kanadiske cent, fastsatt av OEB fra 1. november 2026.',
      ),
      (
        'USA: ikke lenger skattefradrag for solceller',
        'I USA gjelder ikke det føderale skattefradraget på 30\u00A0% for solceller eller hjemmebatterier som er tatt i bruk etter 31. desember 2025.',
      ),
      (
        'Total solformørkelse 2. august 2027',
        'Den 2. august 2027 er sola helt dekket i opptil 6 minutter og 23 sekunder, blant annet i Marokko, Spania, Egypt og Saudi-Arabia. Panelene dine lager da en stund mye mindre strøm.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'Kommer ikke varselet?';
  @override
  String get hulpIntro =>
      'Android begrenser apper du ikke har åpnet på en stund. '
      'Slik fortsetter varslene å komme:';
  @override
  String get hulpAlleTelefoons => 'Alle telefoner';
  @override
  List<String> get hulpAlleStappen => const [
    'Åpne SunMoment av og til – da forblir appen «aktiv» for Android.',
    'Innstillinger → Apper → SunMoment → Batteri → velg «Ubegrenset», eller slå av «Sett appaktivitet på pause hvis appen ikke brukes».',
    'Sjekk at varsler er slått på: Innstillinger → Apper → SunMoment → Varsler.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Innstillinger → Batteri → Grenser for bakgrunnsbruk → fjern SunMoment fra «Apper i hvilemodus» og «Apper i dyp hvilemodus».',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Innstillinger → Apper → SunMoment → Batterisparing → «Ingen begrensninger».',
    'Slå på «Autostart» for SunMoment.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Innstillinger → Batteri → Avansert → slå av optimalisering for SunMoment.',
    'Slå på «Autostart» for SunMoment.',
  ];
  @override
  String get hulpSlot =>
      'Kommer varselet fortsatt ikke? Åpne da appen selv: du ser alltid den nyeste planen.';
  @override
  String get grpPlaats => 'Sted';
  @override
  String get grpDak => "Paneler og batteri";
  @override
  String get grpApparaten => 'Apparater';
  @override
  String get grpHulp => 'Hjelp og info';
  @override
  String get gekochtKort => 'Kjøpt';
  @override
  String get gratisHierKort => 'Gratis på denne telefonen';
  @override
  String get gratisHier =>
      'Google Play kan ikke selge denne appen på telefonen din. Derfor er alt gratis her.';
  @override
  String get geenApparatenKort => 'Ingen apparater ennå';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Av'
          : [
              if (ochtend != null) 'morgen $ochtend',
              if (avond != null) 'kveld $avond',
            ].join(' · ');
  @override
  String get nuLabel => 'nå';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'sol',
        DayVerdict.wisselend => 'delvis sol',
        DayVerdict.weinigZon => 'litt sol',
      };
  @override
  String get programmaDuurVraag =>
      'Hvor lang tid tar programmet du pleier å velge? (står i displayet)';
  @override
  String get programmaDuurEco =>
      'Et eco-program tar ofte 3 til 4\u00A0timer.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      'Ingen solrik tid igjen ${isToday ? 'i dag' : 'i morgen'} for: $names.';
  @override
  String get timerStapVraag => "Hvilke trinn går timeren din i?";
  @override
  String timerStapHint(String uur) =>
      "Først halve timer og senere hele? Velg da «$uur».";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Over $grens går timeren på denne maskinen i hele timer. Velg «$uur» for trinnene.";
  @override
  String timerMerkStapVan(String uren) =>
      "Timeren på denne maskinen går i trinn på $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Hvor langt frem den går, varierer fra modell til modell.";
  @override
  String get timerLetOpKop =>
      "Gjør maskinen noe annet?";
  @override
  String get timerLetOpStart =>
      "Teller den ikke ned? Sjekk at døren er ordentlig lukket, og at du har trykket på start.";
  @override
  String get timerLetOpMeteen =>
      "Starter den med en gang? Da er tiden du valgte, kortere enn programmet. Velg en lengre tid.";
  @override
  String get timerLetOpUit =>
      "Har du slått den av, eller gikk strømmen? Da er timeren ofte borte. Still den inn på nytt.";
  @override
  String get timerLetOpSlot =>
      "Skjer det ingenting når du trykker? Kanskje barnesikringen er på. Ofte slår du den av ved å holde inne knappen med låsen i noen sekunder.";
  @override
  String get timerLetOpWasmiddel =>
      "Må klesvasken vente lenge? Bruk heller pulver enn flytende vaskemiddel.";
  @override
  String get accuVeilig =>
      "Lad batteriet til en sykkel, sparkesykkel eller scooter bare når du er hjemme og våken. Ta ut støpselet når det er fullt.";
  @override
  String get voorbeeldAirco =>
      "Mobil aircondition";
  @override
  String get voorbeeldBroodbakmachine =>
      "Bakemaskin";
  @override
  String get voorbeeldStep =>
      "Elsparkesykkel";
  @override
  String get voorbeeldScooter =>
      "Elscooter";
  @override
  String get voorbeeldSlowcooker =>
      "Slow cooker";
  @override
  String get voorbeeldWasDroog =>
      "Vask- og tørkemaskin";
  @override
  String get timerMerkStopUit =>
      "Vil du avbryte? Slå av maskinen.";
  @override
  String get timerMerkStopNul =>
      "Vil du avbryte? Trykk på timerknappen til det ikke vises noen tid.";
  @override
  String get timerMerkStopPauze =>
      "Vil du avbryte? Trykk først på start/pause, og still så tiden til null.";
  @override
  String get timerMerkStopStart =>
      "Vil du avbryte? Hold inne startknappen i noen sekunder.";
  @override
  String get timerMerkStopTimer =>
      "Vil du avbryte? Hold inne timerknappen i noen sekunder.";
  @override
  String get timerMerkStopProgramma =>
      "Vil du avbryte? Velg et annet program.";
  @override
  String get timerMerkStopMeteen =>
      "Trykker du på timerknappen en gang til etterpå, starter programmet med en gang.";
  @override
  String get timerMerkStroomWeg =>
      "Gikk strømmen, eller var støpselet ute? Da er timeren borte. Still den inn på nytt.";
  @override
  String get timerMerkStroomKlok =>
      "Gikk strømmen? Still klokken og timeren på nytt.";
  @override
  String get timerMerkStroomBlijft =>
      "Klokken går videre selv om strømmen går.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Ikke sett et tidsur eller en annen bryter mellom stikkontakten og maskinen. Bruksanvisningen forbyr det.";
  @override
  String get timerMerkTeKort =>
      "Er tiden kortere enn programmet? Da starter den med en gang.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: passer ikke i soltimene med timertrinn på $stap. Du kan slå på selv kl. $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Du velger bare et starttidspunkt på klokken. Hent det fra appen.";
  @override
  String get timerMerkVensterUren =>
      "Du velger et starttidspunkt på klokken og deretter et antall timer. Tell timene fra start til slutt i appen.";
  @override
  String get timerMerkStopKnop =>
      "Vil du avbryte? Trykk på timerknappen en gang til.";
  @override
  String get timerMerkSlotOpen =>
      "Er ladeboksen låst? Da starter ikke ladingen. Lås den opp først.";
  @override
  String get timerMerkLaadklep =>
      "Koble til kabelen og lås bilen. Trykk så på knappen i ladeluken innen ett minutt. Først da venter bilen.";
  @override
  String get timerMerkVenster =>
      "Du velger et starttidspunkt og et sluttidspunkt på klokken. Hent dem fra appen.";
  @override
  String get timerLetOpSchakelklok =>
      "Ikke koble vaskemaskin, tørketrommel eller oppvaskmaskin til et tidsur eller en smart stikkontakt. Mange produsenter forbyr det. Bruk timeren på selve maskinen.";
  @override
  String timerMerkFout(String modellen) =>
      "Har du $modellen, laget fra august til november 2024? Da kan en feil gjøre at den starter med en gang. Produsenten reparerer det gratis.";
  @override
  String get timerMerkStap10 =>
      "Denne maskinen stilles i trinn på ti minutter.";
  @override
  String get timerMerkEenSchema =>
      "Har ladeboksen også en tidsplan? Slå på bare én av dem, ellers lader kanskje ikke bilen.";
  @override
  String get apparaatRijstkoker =>
      "Riskoker";
  @override
  String get apparaatAirco =>
      "Klimaanlegg";
  @override
  String get timerMerkAlle =>
      "Alle";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h t';
    return h == 0 ? '½ t' : '$h½ t';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? 'Prøveperiode: ${_dager(days)} igjen'
      : 'Prøveperioden din slutter snart';
  @override
  String get ongedaanMaken => 'Angre';
  @override
  String get apparatenKiezen => 'Velg apparater';
  @override
  String get kiesMinstensEen => 'Velg minst ett apparat.';
  @override
  String get apparaatWeg => 'Apparatet er fjernet.';
  @override
  String get naamNodig => 'Skriv inn et navn først';
  @override
  String get prijzenWissen => 'Slett prisene';
  @override
  String get ogBatterijPerDag => 'Batteri dag for dag';
  @override
  String get nachtMagWel => 'Om natten går fint';
  @override
  String get faqNietGevonden => 'Fant ingen spørsmål.';
  @override
  String get faqZoeken => 'Søk i spørsmålene';
  @override
  String get accuInvullen => 'Fyll inn hjemmebatteri';
  @override
  String get feedbackEerstBericht => 'Skriv meldingen din først';
  @override
  String get widgetHandmatig =>
      'Virker det ikke? Hold fingeren på startskjermen og velg Moduler → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Ikke før kl. $tijd: kveldsvarselet handler om i morgen.';
  @override
  String get huisNietBijgewerkt => 'Ikke oppdatert ennå. Prøv igjen senere.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Ingen internettilkobling. Husstanden oppdateres så snart det er tilkobling igjen.';
  @override
  String get aiSyncHalf =>
      'Det de andre i husstanden har gjort, har kommet inn. Det denne telefonen har gjort, sendes neste gang.';
  @override
  String get aiWachttijdVoorbij =>
      'Ventetiden er over. Prøv igjen nå.';
  @override
  String get aiNieuweCodeLater =>
      'De andre telefonene får vite det så snart det er tilkobling igjen.';
  @override
  String get huisNuBijwerken => 'Oppdater nå';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automatisk sikkerhetskopi';
  @override
  String get backupUitleg =>
      'Appen legger selv en kopi av dataene dine i en mappe du velger, for eksempel Dokumenter eller SD-kortet ditt. Det skjer når du åpner appen: én gang i uken, og etter en endring høyst én gang om dagen. De 2 nyeste kopiene blir liggende. Før du åpner en fil, legger appen også en kopi der. Den blir liggende til du sletter den selv. Du trenger ingen konto, og appen sender ingenting til oss. Ligger mappen bare på denne telefonen? Da er kopien borte hvis telefonen blir borte eller går i stykker. Velg derfor heller SD-kortet, eller legg filene et annet sted av og til.';
  @override
  String backupMap(String map) => 'Mappe: $map';
  @override
  String backupLaatste(String datum) => 'Siste sikkerhetskopi: $datum';
  @override
  String get backupNogGeen =>
      'Ingen sikkerhetskopi ennå.';
  @override
  String get backupNu =>
      'Ta sikkerhetskopi nå';
  @override
  String get backupAndereMap =>
      'Velg en annen mappe';
  @override
  String get backupGeenToegang =>
      'Appen kommer ikke lenger til mappen. Velg mappen på nytt.';
  @override
  String get backupMislukt =>
      'Den siste sikkerhetskopien lyktes ikke. Appen prøver igjen senere.';
  @override
  String get backupNietNodig =>
      "Det ble ikke tatt en ny sikkerhetskopi nå. Den siste ligger fortsatt i mappen din.";
  @override
  String get backupNuNiet =>
      "Det ble ikke laget noen sikkerhetskopi nå. Prøv igjen senere.";
  @override
  String get backupTerugzetten =>
      'Gjenopprette? Trykk på «$verhuisOpenen» og velg den nyeste filen i den mappen.';
  @override
  String get backupIphone =>
      'På iPhone eller iPad er dataene dine med i enhetens egen sikkerhetskopi (iCloud eller datamaskinen), hvis du har den slått på.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "I dag er noen hjemme likevel"
      : "I morgen er noen hjemme likevel";
  @override
  String nogEenWas(String van, String tot) =>
      "Har du en vask til? Start den mellom $van og $tot, så går den også mest på sol.";
  @override
  String nogTeKomen(String kwh) => "Fortsatt i vente: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Også bra: start kl. $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Bedre oversettelse? Si fra til oss';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "En kWh du bruker selv, er verdt omtrent $bedrag mer enn en kWh du sender ut på nettet.";
  @override
  String get regelWaardeSchatting =>
      "Dette er et forsiktig anslag. Vi har regnet det ut selv med kilden nedenfor.";
  @override
  String regelTotEnMet(String datum) =>
      "Gjelder til og med $datum";
  @override
  String get regelAlleenOnderzoek =>
      "Fant ingen offisiell kilde. Dette kommer fra vår egen undersøkelse.";
  @override
  String get regelSalderenUitleg =>
      "Du kan trekke strømmen du sender ut, fra strømmen du henter fra nettet.";
  @override
  String get regelIedereenSaldeert =>
      "Her har alle med solcellepaneler nettomåling.";
  @override
  String get regelPiekKwartier =>
      "En del av nettleien din avhenger av kvarteret med det høyeste forbruket ditt i måneden. Mange store apparater samtidig gjør den dyrere.";
  @override
  String get regelPiekVermogen =>
      "Bruker du mer strøm samtidig enn referanseeffekten din? Da koster den ekstra delen mer per kWh. For de fleste husholdninger betyr det lite foreløpig.";
  @override
  String regelStekkerTot(int watts) =>
      "Et sett med plug-in-solceller kan levere høyst $watts watt til sammen.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Bare for dem som fortsatt har den gamle ordningen: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Ikke lenger nettomåling";
  @override
  String get regelFeitSalderen =>
      "Nettomåling finnes ikke lenger. Du betaler energiavgift og mva. på all strøm du henter fra nettet. Strøm du sender ut, trekkes ikke lenger fra.";
  @override
  String get regelFeitMinimumTitel =>
      "Minste betaling for strøm du sender ut";
  @override
  String get regelFeitMinimum =>
      "Har du én leverandør for både kjøp og salg av strøm, og en vanlig boligtilknytning? Da får du minst halvparten av strømprisen du har avtalt (uten energiavgift og mva.), for strømmen du sender ut. Regelen gjelder i 2027, 2028 og 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Gebyr for salg av strøm";
  @override
  String get regelFeitKosten =>
      "Tar leverandøren din betalt for strøm du sender ut på nettet? Fra 2027 står dette gebyret per kWh på regningen din. I kontrakten står det hvordan leverandøren regner det ut.";
  @override
  String get regelFeitBatterijTitel =>
      "Dobbel energiavgift med hjemmebatteri";
  @override
  String get regelFeitBatterij =>
      "Har du et hjemmebatteri? Fra 2027 kan leverandøren din sørge for at du ikke betaler energiavgift to ganger på strøm du lagrer og sender ut på nettet igjen. Leverandøren har ikke plikt til å gjøre det. Spør leverandøren din.";
  @override
  String get regelFeitTijdTitel =>
      "Avtale med pris per time";
  @override
  String get regelFeitTijd =>
      "Store strømleverandører må tilby en avtale der prisen endres med tiden på døgnet hvis du har en smart måler. Spør leverandøren din om det.";
  @override
  String get regelFeitOverschotTitel =>
      "Overskudd avregnet hver måned";
  @override
  String get regelFeitOverschot =>
      "Med forenklet kompensasjon avregnes strøm du mater ut på nettet hver måned, og den er aldri verdt mer enn strømmen du tar fra nettet den måneden. Det som er igjen, går tapt.";
  @override
  String get regelFeitNegatiefTitel =>
      "Ingen betaling ved negative priser";
  @override
  String get regelFeitNegatief =>
      "Nyere solcellepaneler kan bli uten betaling for strøm som sendes ut på nettet så lenge spotprisen er under null. Bruk din egen solstrøm da, for eksempel til vaskemaskinen.";
  @override
  String get regelFeitExportgrensTitel =>
      "Høyst 60\u00A0% ut på nettet";
  @override
  String get regelFeitExportgrens =>
      "Til en smart måler er satt inn, kan solcellepaneler fra før 2027 med innmatingstariff være begrenset til å sende 60\u00A0% av effekten ut på nettet. Resten går tapt: bruk den selv midt på solrike dager, for eksempel til bilen, varmtvannsberederen eller hjemmebatteriet.";
  @override
  String get regelFeitExportHelftTitel =>
      "Solceller fra 2027: høyst 50\u00A0% ut på nettet";
  @override
  String get regelFeitExportHelft =>
      "Solcellepaneler som settes i drift i 2027 eller senere, kan være begrenset til å sende 50\u00A0% av effekten ut på nettet til en smart måler med styreboks er satt inn. Fra 20\u00A0kWp kan grensen bli stående også etterpå. Opp til 2\u00A0kWp gjelder den ikke. Bruk resten selv midt på solrike dager.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Nettleie etter tid på døgnet";
  @override
  String get regelFeitNettariefTijd =>
      "Med en varmepumpe, ladeboks eller et hjemmebatteri som nettselskapet kan styre (§ 14a), og en smart måler kan du velge en nettleie som endrer seg med tiden på døgnet. Nettselskapet ditt fastsetter timene hvert år.";
  @override
  String get regelFeitExportVastTitel =>
      "Litt mer for innmating i ni år";
  @override
  String get regelFeitExportVast =>
      "Kunder hos PG&E og SCE som søker om å koble til nye solcellepaneler før utgangen av 2027, får i ni år litt høyere kreditt for strømmen de sender ut på nettet.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problemer med strømselskapet?";
  @override
  String regelFeitHulp(String naam) =>
      "Klag først til selskapet. Ingen løsning? Da hjelper $naam deg gratis.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Støtten til hjemmebatteri blir mindre";
  @override
  String get regelFeitAccusubsidie =>
      "Statens støtte til hjemmebatteri går ned trinn for trinn. Det er dagen batteriet blir installert som teller, ikke dagen du bestiller det.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Ingen skatt på strøm du selger";
  @override
  String get regelFeitBelastingvrij =>
      "Du betaler ikke inntektsskatt av det du får for strøm du sender ut på nettet hjemmefra, opp til en grense per år.";
  @override
  String get regelFeitKortingWegTitel =>
      "Ikke lenger skattefradrag for solgt strøm";
  @override
  String get regelFeitKortingWeg =>
      "Du får ikke lenger skattefradrag for strøm du har sendt ut på nettet siden 2026. Derfor er det mer verdt enn før å bruke din egen solstrøm.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Fast pris slutter etter 10 år";
  @override
  String get regelFeitTienJaarPrijs =>
      "Du får fast pris for solstrømmen din i 10 år. Velg deretter en ny kjøper, eller bruk mer selv. Uten ny avtale får du ingenting for den.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Den gamle ordningen varer i 10 år";
  @override
  String get regelFeitTienJaarOud =>
      "Har du fortsatt den gamle ordningen, der strøm du sender ut trekkes fra forbruket ditt? Den slutter 10 år etter at solcellene ble satt i gang. Finn datoen. Etter det er det smartere å bruke solstrømmen selv.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Støtte til solceller hjemme";
  @override
  String get regelFeitSubsidiePanelen =>
      "Du kan få statsstøtte til solceller på huset. Søk på det offisielle nettstedet, PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Ingen mva. på solceller og batterier nå";
  @override
  String get regelFeitGeenBtw =>
      "Får du installert solceller eller hjemmebatteri? Da betaler du ikke mva. nå. Etterpå blir den 5\u00A0%. Kjøper du dem uten installasjon, betaler du mva.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Ekstra for strøm på travle tider";
  @override
  String get regelFeitPiekVergoeding =>
      "Nettselskaper må betale for strøm som hjem sender ut på travle tider. Spør strømselskapet ditt hvilke timer det er, og hva du får.";
  @override
  String get regelFeitUurprijsTitel =>
      "Velg priser per time";
  @override
  String get regelFeitUurprijs =>
      "Får du fortsatt én pris per måned for strøm du sender ut? Du kan be strømselskapet om priser per time. Da kan en større del av det du har til gode bli utbetalt. Du kan ikke gå tilbake til månedspris.";
  @override
  String get regelFeitAftrekTitel =>
      "Skattefradrag for solceller fra 2026";
  @override
  String get regelFeitAftrek =>
      "Fikk du installert og betalte solceller hjemme i 2026? Da kan du trekke fra en del på inntektsskatten. Ta det med i skattemeldingen for 2026, og ta vare på regningene.";
  @override
  String get regelFeitDelenTitel =>
      "Del solstrømmen";
  @override
  String get regelFeitDelen =>
      "Du kan dele solstrøm du ikke bruker, med andre adresser via nettet, for eksempel familie eller naboer. Du må melde fra om det først. Reglene står i kilden.";
  @override
  String get regelFeitVerlooptTitel =>
      "Det du har til gode, utløper";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Det du har til gode for strøm du har sendt ut, gjelder i $maanden måneder. Etter det trekkes det ikke lenger fra regningen. Bruk det i tide.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Bruk det du har til gode, i en annen bolig";
  @override
  String get regelFeitAnderHuis =>
      "Har du noe til gode for strøm du har sendt ut? Du kan også bruke det til en annen bolig i ditt navn, hos samme nettselskap eller strømselskap. Spør om det.";
  @override
  String get regelFeitPerMaandTitel =>
      "Avregnes måned for måned";
  @override
  String get regelFeitPerMaand =>
      "Strøm du sender ut, avregnes bare mot strøm du tar fra nettet i samme måned. Bruk derfor så mye som mulig selv i solrike måneder.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Registrer solcellene dine";
  @override
  String get regelFeitAanmelden =>
      "Solceller som er koblet til nettet, må registreres hos Eskom eller kommunen din. Får du strøm direkte fra Eskom? Da er det gratis nå for anlegg opp til 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "Vil du ha penger for strømmen? Skaff en avtale";
  @override
  String get regelFeitContract =>
      "Du får bare penger for strøm du sender ut, hvis du har avtale med en kjøper. Uten avtale går strømmen gratis ut på nettet.";
  @override
  String get regelFeitHelftTitel =>
      "Selg opptil halvparten";
  @override
  String get regelFeitHelft =>
      "Du kan vanligvis selge opptil halvparten av strømmen fra taket ditt til nettet. Som husholdning trenger du ikke registrere et firma for det.";
  @override
  String get regelFeitKortingOverTitel =>
      "Skattefradrag igjen fra tidligere år?";
  @override
  String get regelFeitKortingOver =>
      "Det er ikke lenger føderalt skattefradrag for solceller som er installert etter 2025. Har du noe igjen av et tidligere fradrag? Du kan ta det med til neste skattemelding.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Den gamle ordningen slutter på en fast dag";
  @override
  String get regelFeitOudeDatum =>
      "Har du fortsatt den gamle ordningen, der strøm du sender ut trekkes fra forbruket ditt? Den slutter for alle på datoen som står her. Etter det er det smartere å bruke solstrømmen selv.";
  @override
  String get regelFeitMeldNaTitel =>
      "Nye solceller? Registrer dem";
  @override
  String regelFeitMeldNa(String naam) =>
      "Registrer nye solceller: $naam. Gjør du det innen fire uker etter start, er du i tide.";
  @override
  String get regelNetbeheerderDno =>
      "hos det regionale nettselskapet ditt (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Registrer først, slå på etterpå";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Registrer solceller før de begynner å lage strøm: $naam. Ofte gjør installatøren det. Spør om det.";
  @override
  String get regelFeitNulBtwTitel =>
      "Ingen mva. på solceller hjemme";
  @override
  String get regelFeitNulBtw =>
      "Får du installert solceller på huset? Da betaler du ikke mva. på solcellene og installasjonen.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Lite anlegg? Ingen inntektsskatt";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Selger du strøm fra solceller på ditt eget hus? Med et lite anlegg betaler du ikke inntektsskatt av det. Kilden sier opp til hvilken størrelse.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Betalingen varer i 20 år";
  @override
  String get regelFeitTwintigJaar =>
      "Den lovfestede betalingen for strøm du sender ut, varer i 20 år. Finn ut når din slutter. Da kan du velge noe nytt i tide.";
  @override
  String get regelFeitUurMarktTitel =>
      "Betalingen følger prisen akkurat da";
  @override
  String get regelFeitUurMarkt =>
      "Har du ingen annen avtale med nettselskapet? Da følger betalingen for strøm du sender ut markedsprisen akkurat da. I solrike timer kan den være lav. Små anlegg beholder en minstebetaling.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Solceller skrus ned på avstand i nødstilfeller";
  @override
  String get regelFeitOpAfstand =>
      "Nye solceller må kunne skrus ned eller av på avstand. Det skjer bare i en nødsituasjon i strømnettet, som siste utvei. Noen ganger gjelder det først fra en viss størrelse.";
  @override
  String get regelFeitStopcontactTitel =>
      "Solstrøm når strømmen går";
  @override
  String get regelFeitStopcontact =>
      "Er strømmen borte? Mange solcelleanlegg har en nødmodus med egen stikkontakt. Finn ut allerede nå hvor stikkontakten er og hvordan du slår på nødmodusen.";
  @override
  String get regelFeitSteunTitel =>
      "Støtte til solceller hjemme";
  @override
  String regelFeitSteun(String naam) =>
      "Det finnes støtte til solceller på huset ditt: $naam. Se hos kilden om du kan få den. Gjør det før du bestiller noe.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Enkel visning';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Viser bare hva du skal gjøre nå, med stor tekst.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Mer kontrast';
  @override
  String get meerContrastUitleg =>
      'Mørkere tekst og tydeligere kanter, også om telefonen din ikke ber om det.';
  @override
  String get planAlleTijden =>
      'Alle tider og avkrysning';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Starttid, startknapp og hvorfor', other: '$n apparater · starttider, startknapper og hvorfor');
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
      'Appen vet ennå ikke hvordan du betaler for strømmen. Derfor gir den ennå ikke noe tidspunkt. Se på regningen: står det to ulike priser per kWh, har du billige timer.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Stemmer det? På et batteri står det ofte Ah. $ah\u00A0Ah ved $volt\u00A0V er $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'Brannvesenet i Cornwall fraråder å la vaskemaskin eller tørketrommel gå om natten. Helst ikke om natten?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Bil: lad fra $from til $to med $amps\u00A0A per fase. Langsom lading holder den høyeste toppen din i måneden lav.';
  @override
  String get ampMinVraag =>
      "Hva er den laveste ladestrømmen til bilen din?";
  @override
  String get autoTraagVerlies =>
      'Langsom lading taper litt mer strøm i bilens lader.';
  @override
  String get frTempoNoot =>
      'Tempo: appen kjenner ennå ikke dagens farge. Den regner hver dag som en blå dag. På røde dager koster de dyre timene mye mer.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Velg et svar først.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Paneler: $dak, $wp per panel'
      '${hoek == null ? '' : ', helning $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Tidene er endret.'
      '${clockChanged ? ' Klokka er stilt om én time.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Steder funnet: $n';
  @override
  String plaatsGekozen(String naam) => 'Valgt: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Flyttet innenfor samme sted?';
  @override
  String get helpGetallenFout =>
      'Appen kan ikke lese tallene akkurat nå. Prøv igjen. Virker det ikke? Send oss bare en vanlig melding.';
  @override
  String get checkGetallenFout => 'Appen kan ikke lese tallene akkurat nå. Prøv igjen.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Tidene følger klokka i $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "For strømprisene og de billige timene der du bor, og for været. Ingen adresse, ingen GPS: et sted i nærheten er nok.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Solrike dager: hver dag mellom kl. $van og $tot. Du hører fra oss hvis det endrer seg.';
  @override
  String get nieuweTelefoonBackup =>
      'Den automatiske sikkerhetskopien er slått av på denne telefonen.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen dager med alt åpent. Deretter er dagens mest solrike tidspunkt fortsatt gratis; resten betaler du for én gang, hvis du vil.";
  @override
  String get welkomAuto =>
      "Det virker også for elbilen din.";
  @override
  String get boilerKlokSeizoenDal =>
      "Varmtvann: for lite sol disse ukene. La det varme opp i de billige timene dine.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Varmtvann: for lite sol disse ukene. Tidspunktet gjør ingen forskjell for regningen.";
  @override
  String get boilerVoetDal =>
      "For lite varmtvann om vinteren? Legg til en ekstra blokk i de billige timene dine. Still ikke berederen under 60 °C.";
  @override
  String get boilerVoetEenPrijs =>
      "For lite varmtvann om vinteren? Legg til en ekstra blokk. Still ikke berederen under 60 °C.";
  @override
  String get anderBalkonVraag =>
      "En annen balkong også?";
  @override
  String get anderBalkonJa =>
      "Ja, et annet sted";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Det nye stedet ditt: $name. Henger balkongsettet ditt annerledes nå? Da sletter appen skyggen, effekten på vekselretteren din og fjorårets produksjon. Det appen har lært om balkongsettet ditt, forsvinner også. Loggen og besparelsen din blir værende."
      : "Det nye stedet ditt: $name. Et annet tak eller andre paneler? Da sletter appen skyggen, effekten på vekselretteren din og fjorårets produksjon. Det appen har lært om panelene dine, forsvinner også. Loggen og besparelsen din blir værende.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'under $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Har du en sikkerhetskopi? Da kan du legge den tilbake.';
  @override
  String get onleesbaarBackupKnop => 'Legg tilbake sikkerhetskopien';
  @override
  String allesWissenBackupMap(String map) =>
      'Sikkerhetskopiene dine i mappen «$map» blir liggende. Du kan slette dem selv.';
  @override
  String get toegankelijkheid => 'Tilgjengelighet';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam har laget en ny kode. Be $naam om den nye koden og skriv den inn her nedenfor.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Noen i husstanden har laget en ny kode. Be om den nye koden og skriv den inn.'
      : '$naam har laget en ny kode. Be $naam om den nye koden og skriv den inn.';
  @override
  String get huisNieuweCodeTitel => 'Ny tilkoblingskode';
  @override
  String get huisCodeInvullen => 'Skriv inn kode';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Ikke vis igjen';
  @override
  String get tegelLabel => 'Når starte?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Ved maskinen';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam starter rundt kl. $aan og er ferdig rundt kl. $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'For årstiden er dette en god dag.';
  @override
  String get maandZonMinder =>
      'Det var mindre sol enn vanlig for årstiden. Det var været, ikke deg.';
  @override
  String get maandZonMeer =>
      'Det var mer sol enn vanlig for årstiden.';
  @override
  String get maandZonGewoon =>
      'Det var omtrent like mye sol som vanlig for årstiden.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Tidspunktet betyr lite: start mellom $van og $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: tidspunktet betyr lite, start mellom $van og $tot";
  @override
  String get heelGoedMoment => "Svært godt tidspunkt";
  @override
  String get goedMoment => "Godt tidspunkt";
  @override
  String get prijsVastZonSchatting =>
      "Prisene for i morgen er klare. Hvor mye sol det blir, er fortsatt et anslag.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Siste sikkerhetskopi: ${datumEind(datum)} Sjekket: filen kan leses.';
  @override
  String get backupNietLeesbaar =>
      'Den nye sikkerhetskopien kunne ikke leses riktig igjen. De tidligere sikkerhetskopiene dine blir liggende. Appen prøver igjen senere.';
  @override
  String verhuisInhoud(int beurten) =>
      'Oppføringer i loggen i denne filen: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Alt appen sjekket';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Ikke noe værvarsel hentet ennå.'
      : 'Værvarsel sist hentet: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Appen går ut fra:';
  @override
  String aannameChipHoek(int hoek) =>
      'helning $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt per panel';
  @override
  String get aannameChipsKlopt =>
      'Stemmer';
  @override
  String get aannameChipsHint =>
      'Trykk for å endre det i Innstillinger.';
  @override
  String get snelVragen =>
      'Nå eller senere?';
  @override
  String get snelVragenUitleg =>
      'Hvor mye sol du får hvis du starter på et annet tidspunkt.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Starter du kl. $tijd, som planlagt? Da kommer ${approxPercent(pct)} av strømmen fra din egen sol.';
  @override
  String snelNu(int pct) =>
      'Starter du nå? Da er det ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Heller senere? Da starter du senest kl. $tijd. Det er nesten like bra.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Må det være innen $duur? Da starter du kl. $tijd. Da kommer ${approxPercent(pct)} fra din egen sol.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Nytt værvarsel: starten er nå kl. $nu (var $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Solformørkelse $venster: her dekker månen opptil omtrent ${percent(procent)} av sola. Solcellene dine gir mindre strøm da.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Spesielle timer i dag';
  @override
  String get specialTitel =>
      'Spesielle timer, bare i dag';
  @override
  String get specialUitleg =>
      'Har strømleverandøren eller nettselskapet sendt deg en melding om i dag? Skriv inn timene her. Appen planlegger rundt dem i dag. I morgen er de borte.';
  @override
  String get specialLieverNiet =>
      'Helst ikke bruke strøm da';
  @override
  String get specialJuist =>
      'Bruke strøm nettopp da (gratis eller ekstra billig)';
  @override
  String get specialVan =>
      'Fra hvilket klokkeslett?';
  @override
  String get specialTot =>
      'Til hvilket klokkeslett?';
  @override
  String get specialFout =>
      'Sluttiden må være etter starttiden.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Du ba om å ikke bruke strøm i dag fra $from til $to. Appen planlegger ingenting da.'
      : 'Du oppga at strømmen er gratis eller ekstra billig i dag fra $from til $to. Appen velger de timene når den kan.';
  @override
  String get prijsVanafKnop =>
      'Ny pris fra en dato';
  @override
  String get prijsVanafUitleg =>
      'For eksempel en ny avtale fra 1. januar. Dagen kan også være i fortiden. Fram til den dagen regner appen med prisen din nå, deretter med den nye. Det du sparte i tidligere år, telles fortsatt med den gamle prisen. Men det du sparte i det året før den dagen, telles da med den nye prisen.';
  @override
  String get prijsVanafDag =>
      'Fra';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'Fra $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'Appen holder seg $min minutter unna starten og slutten av de billige timene, hvis programmet fortsatt rekker det. Klokken i strømmåleren din kan gå litt feil. Disse $min minuttene er appens eget valg.';
  @override
  String margeRandPastNiet(int min) =>
      'Med $min minutters avstand fra starten eller slutten av de billige timene passer ikke dette programmet. Derfor ligger det nær kanten. Hold deg da nøyaktig til dette tidspunktet.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Står det et tre eller et hus foran sola? Velg til hvilken tid eller fra hvilken tid panelene ligger i skygge. I de timene regner appen bare med lys fra himmelen, ikke med selve sola. Appen husker dagen du velger dette. I andre måneder står sola et annet sted; da regner appen om tiden selv. Et tre som mister bladene, følger ikke denne regelen.";
  @override
  String get terugleverGrens =>
      "Vekselretteren din får mate inn høyst";
  @override
  String get terugleverGrensUitleg =>
      "Tomt = ingen grense. Nettselskapet eller installatøren din vet det. Appen bruker det bare til når batteriet ditt lader.";
  @override
  String accuLaadPas(String tijd) =>
      "Vent med å lade batteriet ditt til rundt $tijd i dag. Da har det fortsatt plass når sola di kommer over grensen din. Ikke alle batteriapper kan stille inn et starttidspunkt.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Vent med å lade batteriet ditt til rundt $tijd i morgen. Da har det fortsatt plass når sola di kommer over grensen din. Ikke alle batteriapper kan stille inn et starttidspunkt.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Hvis sola kommer som ventet, tar du vare på omtrent $kwh\u00A0kWh sol som ellers går tapt over grensen din for innmating på $watt\u00A0W.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment får ikke bruke kameraet ennå. Slå på kameraet i innstillingene på telefonen. Eller lim inn eller skriv koden.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "I Tyskland og Luxembourg betaler du også nettleie per kWh (Netzentgelt). Den står på regningen din. Legg den til «$allInBelasting».";
  @override
  String get allInEnerginet =>
      "Energinets nettariff og systemtariff legger appen ikke til. De står for seg på regningen din. Legg dem til «$allInBelasting».";
  @override
  String get contractNorgespris =>
      "Har du Norgespris? Velg da «$contractEen». Med Norgespris er strømprisen lik hver time.";
  @override
  String get tariefPrijzenGelijk =>
      "Prisene dine er like. Da betyr tidspunktet ingenting for regningen din. Velg heller «$contractEen».";
  @override
  String get blokGelijk =>
      'Start og slutt er det samme. Velg et annet sluttidspunkt.';
  @override
  String get alNetUrenAlEr =>
      "De timene står der allerede.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Rundet av til hele kvarter: $uren.";
  @override
  String get blokHalf =>
      'Velg både et start- og et sluttidspunkt. Ellers teller ikke denne blokken.';
  @override
  String get prijsAndereOok =>
      'Fyll inn den andre prisen også.';
  @override
  String contractLiepKop(String datum) =>
      "Avtalen din varte til $datum. Stemmer de billige timene og prisen din fortsatt?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Med timeprisene appen kjenner nå, ville du betalt ${approx(verschil)} mindre per kWh enn med denne faste prisen. En eller to dager sier lite om et helt år.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Med timeprisene appen kjenner nå, ville denne faste prisen vært ${approx(verschil)} per kWh lavere. En eller to dager sier lite om et helt år.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Stiller du den inn senere? Da ser du riktig innstilling i appen.';
  @override
  String get gisterenAlGezet => 'Stilte du inn timeren allerede i går kveld? La den stå.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Stiller du den inn senere? Velg innstillingen som gjør den ferdig rundt kl. $tijd.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: la den starte i morgen rundt kl. $tijd.';
  @override
  String get prijsVanafKosten =>
      'Endres gebyret for solgt strøm også? Endre det selv den dagen.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Tidspunktet endrer lite på regningen';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Varmepumpen din bruker selv sola. Det blir for lite igjen til apparatene dine.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "ingen";
  @override
  String stroomkaartGoedkoop(String tijden) => "Billig: $tijden";
  @override
  String get stroomkaartTikHint => "Trykk på en time for å se mer.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Fortsatt gratis: dagens billige timer og, når prisene er klare, morgendagens.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag kan en kjøring med et apparat få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgen'} ${approxKwh(kwhNu)}. Appen sier bare «vent» når en senere dag gir minst $grens\u00A0kWh mer.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag kan en kjøring med et apparat få ${approxKwh(kwhDag)} egen sol, ${isToday ? 'i dag' : 'i morgen'} ${approxKwh(kwhNu)}. ${isToday ? 'I dag' : 'I morgen'} er det ikke noe godt solrikt tidspunkt for apparatene dine, men den dagen er det sannsynligvis det.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Samme paneler? Da sletter appen skyggen og det den har lært om panelene dine. ${batterij ? 'Panelene og batteriet ditt blir værende.' : 'Panelene dine blir værende.'}";
  @override
  String get verhuisKoppelVraag =>
      "Blir de tilkoblede enhetene med?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Tilkoblet: $namen.\n\nTar du dem med, så behold koblingene. Blir de igjen? Da slutter appen å lese og sletter nøklene og passordene deres fra denne telefonen. Blir bare noen med? Behold dem nå, og koble fra resten under «$plek».";
  @override
  String get verhuisKoppelHoud => "Behold koblingene";
  @override
  String get verhuisKoppelWeg => "Slett koblingene";
  @override
  String verhuisOokGewist(String namen) => 'Slettes også: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Med «$ja» slettes også: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Velg et tall fra $van til $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Dine egne strømpriser og svarene dine om avtalen blir også slettet.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Denne timeren rekker ikke lenger enn programmet varer. Da gir appen et tidspunkt der du slår den på selv.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Har du satt opp appen på nytt? Velg da «$bestand». Der ligger dataene dine fra før.";
  @override
  String get backupTelefoonKwijt =>
      "Ligger mappen på denne telefonen? Da er kopien borte hvis telefonen blir borte eller går i stykker. Legg derfor filen et annet sted også av og til.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Appen legger først en kopi av dataene dine slik de er nå, i mappen for sikkerhetskopier. Kopien har «voor-overzetten» i navnet.";
  @override
  String get verhuisKopieMislukt =>
      "Kopien lyktes ikke. Ingenting er endret. Vil du flytte dataene likevel? Slå da av den automatiske sikkerhetskopien først.";
  @override
  String get backupVoorOverzetten =>
      "Tilbake til før du flyttet inn en fil? Velg da filen med «voor-overzetten» i navnet.";
  @override
  String get backupGemaakt => "Sikkerhetskopi tatt.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Har du en digital måler, og leverer settet ditt mindre enn $watts watt? Da trenger du ikke å melde det. I alle andre tilfeller melder du det til nettselskapet ditt.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Vi fant ingen offisiell grense her. Appen regner med sett på opptil $watts watt.";
  @override
  String get regelStekkerMelden =>
      "Meld settet ditt til nettselskapet.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Under $watts watt og med digital måler trenger du ikke melde settet. Fra $watts watt, eller med en gammel måler, melder du det til nettselskapet.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Sjekk også om de billige timene virkelig er billigere. Hos mange leverandører koster de det samme.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Nettleie over referanseeffekten din";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Du har flyttet. Kanskje har du nå et annet nettselskap.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Det handler om hvordan bilen din lader, ikke om husets tilkobling. Vet du ikke? Velg 1 fase.";
  @override
  String get ampUitleg =>
      "Det står i appen eller på typeskiltet på ladeboksen din. Lader bilen selv med mindre strøm, velg det bilen tåler.";
  @override
  String autoGemeten(String kw) =>
      "Målt av ladeboksen din: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Bruk den";
  @override
  String get autoZelfUitleg =>
      "Appen gir da ingen ladetider for bilen din.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Still da ladestrømmen på $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Appen regner først med 1 fase og $amps\u00A0A ladestrøm. Har du 3 faser eller en annen strøm? Da endrer du det under $where."
      : "Appen regner først med 1 fase og $amps\u00A0A ladestrøm. Lader du med en annen strøm? Endre det under $where.";

  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Kjøleskap: kWh per år (på energimerket)';

  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Stemmer det? På et batteri står det ofte Ah. $ah\u00A0Ah er ${withKwh(kwh12)} ved 12\u00A0V, ${withKwh(kwh24)} ved 24\u00A0V eller ${withKwh(kwh48)} ved 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Er du på farten? Velg da under $instellingen → $grpPlaatsPanelen → $grpPlaats hvor du er nå. Sjekk også at retningen på panelene dine fortsatt stemmer.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} per dag";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Fast forbruk per dag, uten store apparater: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Faller batteriet under ${percent(pct)} av den brukbare delen? Da kaller appen dagen knapp. Det er reserven din, i tilfelle værmeldingen tar feil.";
  @override
  String get aannameOgStart =>
      "Vet ikke appen hvor fullt batteriet er? Da regner den som om den brukbare delen er halvfull.";
  @override
  String aannameOgWeg(String kwh) =>
      "Er du borte? Da regner appen med ${withKwh(kwh)} per dag. Fyller du ikke inn noe, er det en firedel av det faste forbruket ditt.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Prisen i de billige timene er høyere enn i de dyre timene. Stemmer det?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Et tips teller så snart du trykker på «$doeIk».';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Du har ingen solcellepaneler, og appen kan ikke vise timeprisene dine. Så lenge det er slik, forblir alt i appen gratis.";
  @override
  String get gratisVoorJouProefAl =>
      "Du har ingen solcellepaneler og betaler samme pris hele dagen. Da er det ingenting å låse opp: alt i appen forblir gratis. Får du paneler, billige timer eller timepriser, starter ingen ny gratis prøveperiode. Den tidligere prøveperioden din gjelder fortsatt.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Denne filen er for stor. En fil fra SunMoment er mye mindre. Velg filen som den gamle telefonen laget.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Steder: GeoNames (CC BY 4.0). Apparaters strømforløp: REFIT, University of Strathclyde (CC BY 4.0). Solår per sted: PVGIS, © Den europeiske union. Appen har bearbeidet disse dataene.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Tomt = ingen grense. Nettselskapet eller installatøren din vet det. Appen legger da heller tunge apparater i timene der sola di kommer over grensen.";
  @override
  String get eigenGrens =>
      "Maksimal effekt for tilknytningen din";
  @override
  String get eigenGrensUitleg =>
      "Tomt = ingen grense. For eksempel hovedsikringen din eller effekten i avtalen din. Appen varsler når planen din til sammen kommer over grensen. Bare bilen får da et annet tidspunkt eller lavere ladestrøm; resten blir stående. I kW: 3 × 25\u00A0A er ca. 17 kW, 1 × 40\u00A0A ca. 9 kW.";
  @override
  String get eigenGrensIt =>
      "I Italia har de fleste hjem 3\u00A0kW; måleren tillater minst 10\u00A0% mer, altså rundt 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Etter hverandre, ikke samtidig: det hjelper deg å holde deg under grensen din på $kw.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Rundt $tijd trekker planen din til sammen omtrent $kw. Det er mer enn grensen din på $grens. Start ett apparat senere.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Samtidig: $lijst. Appen legger til et anslag for resten av husets forbruk.";
  @override
  String get eigenGrensDeAuto => "bilen";
  @override
  String get eigenGrensDeBoiler => "varmtvannsberederen";
  @override
  String eigenGrensAuto(String pad) =>
      "Lader bilen da? Velg lavere ladestrøm ($pad), eller lad senere.";
  @override
  String get klaarVoor =>
      "Ferdig før";
  @override
  String get klaarVoorUitleg =>
      "Må den være ferdig i tide? Da velger appen det beste tidspunktet som slutter før.";
  @override
  String get klaarVoorGeen =>
      "Ikke noe fast tidspunkt";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam ferdig før $tijd: omtrent $kwh mindre egen sol enn på det beste tidspunktet.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam ferdig før $tijd: det passer ikke med sola di i dag.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "I morgen fyller ikke sola batteriet ditt. Vil du lade det i natt i de billige timene ($van–$tot)? Da er omtrent $lo til $hi\u00A0kWh nok. Bare et anslag: appen er ikke koblet til batteriet ditt, vet ikke det virkelige nivået og styrer ingenting.";
  @override
  String get accuNetDynamisch =>
      "Med priser som endrer seg hver time gir appen ikke råd om å lade batteriet fra nettet i natt: den trenger faste billige timer.";
  @override
  String get accuNetNiet =>
      "I morgen fyller sola batteriet ditt. Lading fra nettet i natt trengs da ikke. Bare et anslag: appen er ikke koblet til batteriet ditt, vet ikke det virkelige nivået og styrer ingenting.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "I morgen fyller ikke sola batteriet ditt. Vil du lade det i natt i de billige timene ($van–$tot)? Da er omtrent $lo til $hi\u00A0kWh nok. Et anslag ut fra nivået på det tilkoblede batteriet ditt nå. Appen styrer ingenting.";
  @override
  String get accuNetNietGemeten =>
      "I morgen fyller sola batteriet ditt. Lading fra nettet i natt trengs da ikke. Et anslag ut fra nivået på det tilkoblede batteriet ditt nå. Appen styrer ingenting.";
  @override
  String get accuZonderPanelen =>
      "Uten solcellepaneler lades batteriet ditt bare fra strømnettet.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Det er omtrent $lo til $hi\u00A0% av batteriet ditt.";
  @override
  String get accuNetPiek =>
      "Lad sakte, fordelt over de timene, ikke med full effekt: da gir ladingen ingen ny månedstopp.";
  @override
  String get accuNetGrens =>
      "Lad rolig, fordelt over de timene, ikke med full effekt: da holder hjemmet ditt seg, sammen med bilen og andre apparater, lettere under din egen grense.";
  @override
  String get vergelijkMetPanelen =>
      "Med solcellepaneler handler denne utregningen bare om strømmen du tar fra nettet.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Her avregnes strømmen per tidsblokk: solstrøm du sender ut på dagen, teller som regel mindre når du bruker strøm om kvelden. Det lønner seg altså å bruke den selv på dagen.";
  @override
  String get regelPiekPerDag =>
      "En del av nettleien din avhenger av kvarteret med det høyeste forbruket ditt hver dag. Disse dagstoppene legges sammen over hele regningen. Mange store apparater samtidig gjør den dyrere.";
  @override
  String get regelPiekAfschakelen =>
      "Du har en avtalt effekt. Bruker du mer på én gang, kobler måleren ut strømmen, og du må slå den på igjen. Mange store apparater samtidig kan utløse det.";
  @override
  String get piekNotitieAfschakelen =>
      "Etter hverandre, ikke samtidig: da holder du deg under den avtalte effekten, og måleren kobler ikke ut strømmen.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Avtalen varer til";
  @override
  String get contractTotUitleg =>
      "Vil du fylle inn sluttdatoen? Da får du omtrent seks uker før ett rolig kort, så du kan se over avtalen.";
  @override
  String get nietIngevuld =>
      "Ikke fylt inn";
  @override
  String contractEindeKop(String datum) =>
      "Avtalen din varer til $datum. Et godt tidspunkt å se over i ro og mak:";
  @override
  String get contractKijkUren =>
      "om den har billige timer, og hvilke";
  @override
  String get contractKijkTerug =>
      "hva det koster eller gir å selge strøm";
  @override
  String get contractKijkSoort =>
      "en fast pris eller en pris per time";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Sammenlign salg av strøm";
  @override
  String get terugVergelijkUitleg =>
      "Hva ville salg av strøm gi deg med et annet tilbud? Fyll inn beløpene fra et tilbud du har funnet selv.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Din betaling nå: $vergoeding per solgt kWh.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Ditt gebyr nå: $kosten per solgt kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Ditt gebyr per år (fast beløp eller trinn)";
  @override
  String get terugVergelijkVergoeding =>
      "Tilbudets betaling per solgt kWh";
  @override
  String get terugVergelijkKosten =>
      "Tilbudets gebyr per solgt kWh (ingen: la feltet stå tomt)";
  @override
  String get terugVergelijkVast =>
      "Tilbudets gebyr per år, som fast beløp eller trinn (ingen: la feltet stå tomt)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Mater du inn like mye som i fjor (${withKwh(kwh)}), gir dette tilbudet deg ${approx(bedrag)} mer i året. Det er et anslag.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Mater du inn like mye som i fjor (${withKwh(kwh)}), gir din egen avtale deg ${approx(bedrag)} mer i året. Det er et anslag.";
  @override
  String get terugVergelijkNodig =>
      "Fyll inn tilbudets betaling og hvor mye du matet inn i fjor. Da sammenligner appen.";
  @override
  String get terugVergelijkEigenNodig =>
      "Fyll først inn din egen betaling. Da kan appen sammenligne.";
  @override
  String get terugVergelijkGrens =>
      "Slik regner vi: dine kWh fra i fjor ganger betalingen minus gebyret per kWh, minus gebyret per år. Andre kostnader og rabatter er ikke med.";
  @override
  String get terugVergelijkUurprijs =>
      "Du får timeprisen for det du selger. Derfor kan appen ikke sammenligne salget med en fast betaling.";
  @override
  String get slimStekkerKopieer =>
      "Kopier tider for en smart stikkontakt";
  @override
  String get slimStekkerUitleg =>
      "Vanlig tekst for kontakt- eller bilappen din. Ingenting kobles til eller sendes.";
  @override
  String slimStekkerAuto(String venster) =>
      "Lad bilen: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Kopiert. Lim det inn i kontakt- eller bilappen din.";
  @override
  String get machineNotitie =>
      "Notat ved maskinen";
  @override
  String get machineNotitieUitleg =>
      "Én linje du ser når du står ved maskinen, for eksempel: velg programmet Eco 40.";
  @override
  String get systeemTitel =>
      "Anlegget ditt";
  @override
  String get systeemUitleg =>
      "For senere: hvem som installerte det, og hvor lenge garantien varer. Alt kan stå tomt. Det blir med i sikkerhetskopien din.";
  @override
  String get systeemInstallateur =>
      "Installatør";
  @override
  String get systeemGeplaatst =>
      "Installert den";
  @override
  String get systeemGarantie =>
      "Garanti til";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Nivå: ${percent(pct)} ($moment). Appen regner derfra.";
  @override
  String get boilerOpwarmUren =>
      'Oppvarmingstid (fra kaldt)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Kilde: MeteoSwiss (ICON-CH), CC BY 4.0, bearbeidet";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Aggregat: trengs ikke ${isToday ? 'i dag' : 'i morgen'}. Sola fyller batteriet uansett.";
  @override
  String ogWeerVoor(String plaats) =>
      "Været gjelder for $plaats. Er du et annet sted? Velg stedet ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Flere enn $max? Velg $max. Under $pad legger du resten på en andre takflate.";
  @override
  String get aannamePanelenGeschat =>
      "Antall paneler er et anslag: du visste det ikke ennå da du satte opp appen.";
  @override
  String get accuStandHuisUitleg =>
      "Se i appen til batteriet eller vekselretteren din. Fyll inn prosenten som står der.";
  @override
  String get allInZonderNettarief =>
      "Nettleien fra nettselskapet ditt kommer i tillegg. Appen regner den med.";
  @override
  String frAchtUren(String duur) =>
      "I Frankrike har en måler med lavpristimer 8 slike timer per døgn. Du fylte inn $duur. Mangler det en blokk, for eksempel om ettermiddagen?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× på egen solstrøm';
  @override
  String get hetHelePlan =>
      "Hele planen";
  @override
  String get gebruiktAanname =>
      "Det er en vanlig kjøring: appen går ut fra dette forbruket.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: for appen varer et program $duur.";
  @override
  String get timerAndersKop =>
      "Passer det ikke helt?";
  @override
  String timerAndersUitleg(String geen) =>
      "Kan maskinen din bare stille inn et starttidspunkt, som start kl. 10:00? Velg da «$geen» og still inn tiden selv. Appen planlegger da bare dager når noen er hjemme. Går ikke timeren din så kort som appen sier? Slå da på maskinen i selve øyeblikket.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Plug-in-batteriet ditt blir ikke fullt: sola di legger ${approxKwh(kwh)} inn i det. Det du kjører om dagen, kommer rett fra panelene dine.";
  @override
  String kaartSluitenVan(String titel) =>
      "Lukk $titel";
  @override
  String geteldAls(String bedrag) =>
      "Regnet som $bedrag per kWh.";
  @override
  String get ogGeneratorOok =>
      "Lader du på landstrøm eller mens du kjører? Fyll da inn de timene og kW her.";
  @override
  String get ecoDuurtLanger =>
      "Det tar likevel lengre tid.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam ferdig før $tijd: det er dyrere enn det billigste tidspunktet.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam ferdig før $tijd: det passer ikke. Uten det sluttidspunktet finnes det et tidspunkt.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Ikke oppdatert: huset til denne koblingen er slettet, så appen deler ikke noe lenger. Vil du dele igjen? Trykk på «$huisOntkoppelen». Be deretter den andre i husstanden om koden, og trykk på «$huisHebCode».';
  @override
  String get uitnodigingUitleg =>
      'Send denne koden til den nye telefonen, eller la den skanne QR-koden. Den telefonen viser da et tall; trykk på det samme tallet her. Først da er den koblet til.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Gyldig til $tijd, for én telefon.';
  @override
  String get uitnodigingGeldig =>
      'Koden virker én gang, i 10 minutter.';
  @override
  String get uitnodigingMaken =>
      'Lager invitasjon…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Ingen forbindelse med koblingsserveren. Prøv igjen.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam vil koble til. Hvilket tall står på den telefonen?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'En telefon vil koble til. Hvilket tall står på den telefonen?';
  @override
  String get uitnodigingWeigerKnop =>
      'Kjenner den ikke, avvis';
  @override
  String get uitnodigingGeweigerd =>
      'Avvist. Ingenting er delt.';
  @override
  String get uitnodigingKlaar =>
      'Koblet til. Dere deler nå husstandens data.';
  @override
  String get uitnodigingMislukt =>
      'Tilkoblingen mislyktes. Ingenting er delt; lag en ny kode.';
  @override
  String get uitnodigingFoutGetal =>
      'Det tallet var feil. Ingenting er delt; lag en ny kode.';
  @override
  String get uitnodigingTeVeel =>
      'To telefoner brukte denne koden. For sikkerhets skyld er den stoppet; ingenting er delt.';
  @override
  String get uitnodigingVerlopen =>
      'Denne koden har utløpt. Ingenting er delt.';
  @override
  String get uitnodigingNieuw =>
      'Lag en ny kode';
  @override
  String get uitnodigingGetalTitel =>
      'Trykk på dette tallet på telefonen som allerede er koblet til';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Trykk på tallet $getal på telefonen som allerede er koblet til.';
  @override
  String get uitnodigingWachten =>
      'Venter på den andre telefonen…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Venter på $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Denne koden virker ikke lenger. Be om en ny.';
  @override
  String get hOntkoppeld =>
      'Koblet fra. Denne telefonen deler ikke noe lenger.';
  @override
  String get hOntkoppeldLater =>
      'Koblet fra. Serveren oppdateres så snart det er tilkobling igjen.';
  @override
  String get hTeVaakGeprobeerd =>
      'For mange forsøk på å koble til fra dette nettverket den siste timen. Prøv igjen om en time.';
  @override
  String hTeVaakOver(int m) =>
      'For mange forsøk på å koble til fra dette nettverket den siste timen. Prøv igjen om ${_plural(m, one: '1 minutt', other: '$m minutter')}.';
  @override
  String get hScanGeenCode =>
      'Denne QR-koden er ikke en tilkoblingskode. Rett kameraet mot QR-koden på den andre telefonen.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Fortsatt ikke lesbart. Legg tilbake sikkerhetskopien eller sett opp appen på nytt.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Ta også med enhetsnøklene (kryptert)";
  @override
  String get backupSleutelsUitleg =>
      "Da trenger du ikke koble til enhetene dine på nytt på en ny telefon. Nøklene blir med i filen din, kryptert, med en passordfrase bare du kjenner.";
  @override
  String get backupSleutelsKies =>
      "Velg en passordfrase";
  @override
  String get backupSleutelsWaarschuwing =>
      "Bruk minst 10 tegn. Uten denne passordfrasen kan du ikke sette nøklene tilbake. Vi kan ikke hjelpe deg med det. Skriv den ned på et trygt sted.";
  @override
  String get backupSleutelsVeld =>
      "Passordfrase";
  @override
  String get backupSleutelsNogEens =>
      "Passordfrasen en gang til";
  @override
  String get backupSleutelsTeKort =>
      "Bruk minst 10 tegn.";
  @override
  String get backupSleutelsNietGelijk =>
      "De to passordfrasene er ikke like.";
  @override
  String get backupSleutelsAan =>
      "Slå på";
  @override
  String get backupSleutelsTerugVraag =>
      "Sette enhetsnøklene tilbake?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Denne filen har enhetsnøklene dine, kryptert. Skriv inn passordfrasen for å sette dem tilbake. Hopper du over dette? Da kobler du til enhetene dine på nytt.";
  @override
  String get backupSleutelsFout =>
      "Denne passordfrasen stemmer ikke. Prøv igjen.";
  @override
  String get backupSleutelsOverslaan =>
      "Hopp over";
  @override
  String get backupSleutelsKlaar =>
      "Enhetsnøklene dine er satt tilbake.";
  @override
  String get backupSleutelsMislukt =>
      "Det gikk ikke å sette dem tilbake. Koble til enhetene dine på nytt.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Logg inn på nytt på disse koblingene: $namen.";
  @override
  String get huisCodeLabel =>
      'Tilkoblingskode. Bruk Kopier eller Del.';
  @override
  String get backupSleutelsNietMee =>
      "Enhetsnøklene dine kunne ikke bli med i filen denne gangen. Prøv igjen senere.";
  @override
  String get backupMetSleutels =>
      "Med enhetsnøklene dine, kryptert.";
  @override
  String get backupZonderSleutels =>
      "Uten enhetsnøkler. Lag en ny sikkerhetskopi.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Bruk flere ulike tegn.";
  @override
  String get backupSleutelsToon =>
      "Vis passordfrasen";
  @override
  String get backupSleutelsVerberg =>
      "Skjul passordfrasen";
  @override
  String get backupSleutelsOokHier =>
      "Ta dem med på denne telefonen også";
  @override
  String backupSleutelsDatum(String datum) =>
      "Denne filen er fra ${datumEind(datum)} Bruk passordfrasen du hadde da.";
  @override
  String get backupSleutelsInloggen =>
      "Noen koblinger kan likevel be deg logge inn på nytt.";
  @override
  String get backupSleutelsUitMelding =>
      "Nye sikkerhetskopier har ikke lenger enhetsnøkler. Eldre filer har dem fortsatt, kryptert.";
  @override
  String get backupSleutelsVoorstel =>
      "Feltene nedenfor har allerede en sterk passordfrase til deg: fem tilfeldige engelske ord. Skriv den ned eller lagre den i passordbehandleren din. Du kan også skrive din egen.";
  @override
  String get backupSleutelsAndere =>
      "En annen passordfrase";
  @override
  String get backupSleutelsGekopieerd =>
      "Passordfrasen er kopiert. Oppbevar den på et trygt sted.";
  @override
  String get backupSleutelsTeZwak =>
      "Denne passordfrasen er for lett å gjette. Gjør den lengre med ord som ikke hører sammen, eller bruk den foreslåtte.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "Listen over tilbakekalte regler gikk ut $datum. Appen bruker den fortsatt, men fikk ikke hentet en nyere.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Logg inn på nytt";
  @override
  String get verhuisSleutelsInBestand =>
      "Denne filen har enhetsnøklene dine, kryptert. Ha passordfrasen klar.";
  @override
  String get nieuweTelefoonSleutels =>
      "Sett enhetsnøklene tilbake";
  @override
  String get huisMetingenDelenAan =>
      "Del målingene mine med husstanden";
  @override
  String get uitnodigingGastMislukt =>
      "Denne telefonen kunne ikke lagre koblingen. Be om en ny kode.";
  @override
  String get uitnodigingWachtOvername =>
      "Venter på at den andre telefonen tar imot…";
  @override
  String get uitnodigingNietOvergenomen =>
      "Den andre telefonen tok ikke imot. Lag en ny kode.";
  @override
  String get uitnodigingGeenGetal =>
      "Ser du ikke noe tall på den nye telefonen? Trykk da på «$uitnodigingWeigerKnop».";
  @override
  String get uitnodigingBlijvenProberen =>
      "Ingen forbindelse. Vi fortsetter å prøve.";
  @override
  String get huisUitlegPrijs =>
      "Koble sammen telefonene i hjemmet ditt. Da ser du hva andre allerede har startet. Alt er kryptert; vi kan ikke lese det.";
  @override
  String get huisAlleenZonPrijs =>
      "Resten av husstanden ser hva du startet i dag eller i går og når, også «$alGedaan». Det du sparer, teller bare på din egen telefon. «$vandaagNiet» er bare din.";
  @override
  String get uitnodigingNieuweApp =>
      "Har du ikke SunMoment på telefonen ennå? Installer appen, trykk på «$alElders» på den første skjermen og lim inn koden.";
  @override
  String get uitnodigingEerstApp =>
      "Har den andre telefonen ikke SunMoment ennå? Installer appen der først. Koden virker bare i 10 minutter.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Totalt omtrent $totaal\u00A0kWp ($wp per panel)";
  @override
  String get iOntkoppelenMislukt =>
      "Frakoblingen virket ikke. Prøv igjen.";
  @override
  String get iOostEnWest =>
      "Øst og vest";
  @override
  String iRichtingGeschat(String richting) =>
      "Til du vet det, regner appen med den mest solrike siden: $richting.";
  @override
  String get iKwpWeetIk =>
      "Jeg vet den samlede effekten (kWp)";
  @override
  String get iKwpVeld =>
      "Samlet effekt";
  @override
  String get iKwpUitleg =>
      "Står på tilbudet eller i appen til vekselretteren. Appen regner ut antall paneler.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: hvis det må, helst kl. $tijd";
  @override
  String get lVoorDeZon =>
      "Før sola, så tørketrommelen får sola.";
  @override
  String get bwZonEnPrijs =>
      "Valgt etter både sol og strømpris.";
  @override
  String get sJaarBedragFout =>
      "Skriv et beløp per år, med komma eller punktum.";
  @override
  String get sGetalGroterDanNul =>
      "Skriv et tall over 0.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Uten sol bruker huset $avondKw\u00A0kW om kvelden (ditt eget tall) og $nachtKw\u00A0kW om natten (valgt av appen).${warmtepompKw == null ? '' : " Varmepumpen din teller også med etter sola: omtrent $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Du har selv fylt inn at ${percent(pct)} av det som går inn, kommer ut igjen. Det regner appen med.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Batteri $nu ved siste måling ($tijd), lavest $laag, høyest $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Målt mens appen var åpen, her eller på telefonen til noen i husstanden.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Startet kl. $aan · ferdig rundt kl. $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Startet kl. $aan · ferdig';
  @override
  String get akAllesKlaar =>
      'Alt er ferdig.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment er en uavhengig app fra Gala Apps. Produsentene som nevnes, har ikke laget, testet eller godkjent appen og gir ingen hjelp med den. Merkenavnene tilhører eierne sine og står her bare for å si hvilken enhet du kan lese av.";
  @override
  String get koppelAlleenEigen =>
      "Koble bare til en enhet som er din, eller som du har lov til å administrere. Tilhører den utleieren din eller noen andre, spør først. Omgå aldri et passord eller annen sikring.";
  @override
  String get koppelGevorderden =>
      "For viderekomne";
  @override
  String get koppelGevorderdenUitleg =>
      "Disse enhetene leses via Modbus eller et annet grensesnitt uten passord. Det slår du eller installatøren din på selv. Les advarselen først.";
  @override
  String get koppelOpenWaarschuwing =>
      "Les dette før du slår på dette grensesnittet. Det har ikke passord. Når det er på, kan alle enheter i hjemmenettet ditt, også en gjests eller en infisert enhet, lese av enheten din og noen ganger også styre den. Ikke åpne en port til denne enheten i ruteren din. Slå av grensesnittet igjen når du ikke bruker koblingen lenger: å koble fra i SunMoment gjør ikke det. I tvil? La det være av; appen virker også uten kobling.";
  @override
  String get koppelOpenUit =>
      "Slå av grensesnittet på enheten din igjen når du ikke bruker det lenger.";
  @override
  String get koppelNieuwLabel =>
      "Å koble til er nytt og ennå lite testet. Testen viser med en gang om det virker hos deg.";
  @override
  String get koppelNieuwUitleg =>
      "Denne koblingen er laget etter produsentens dokumentasjon, men er ennå ikke bekreftet av en testrapport fra en ekte enhet; testen nedenfor viser med en gang om den virker hos deg.";
  @override
  String get koppelGarantieAlgemeen =>
      "Appen leser bare måleverdier og sender ingen innstillinger til enheten din. Garantien er produsentens ansvar; se garantivilkårene dine hvis du er i tvil.";
  @override
  String get koppelGarantieMaker =>
      "Appen leser bare; se garantivilkårene dine hvis du er i tvil.";
  @override
  String get koppelGarantieBosch =>
      "Appen lager én gang en tilgangsnøkkel på gatewayen din og sender ellers ingen innstillinger. Å koble fra fjerner ikke nøkkelen fra gatewayen. Se garantivilkårene dine hvis du er i tvil.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL skriver at all misbruk avslutter garantien.";
  @override
  String get koppelGarantieAnker =>
      "Anker skriver at feil bruk kan påvirke garantien eller skade enheten.";
  @override
  String get koppelGarantieVictron =>
      "Victron tilbyr Modbus TCP som det er, gratis og uten garanti.";
  @override
  String get koppelGarantieFritz =>
      "AVM gir ingen garanti på dette grensesnittet og kan endre det uten varsel.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong skriver at du bruker dette grensesnittet på egen risiko, og at SunStrong ikke tar noe ansvar for det.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber skriver at de ikke garanterer stabilitet, hjelp eller kompatibilitet for egne integrasjoner som denne.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU skriver at du bruker dette grensesnittet på egen risiko, og at det kan endre seg.";
  @override
  String get vKoppelDruk =>
      "Enheten svarer, men gir ingen data akkurat nå. Kanskje den holder på å starte opp. Prøv igjen om et minutt.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "Serveren til $merk ber appen om å vente. Prøv igjen om et kvarter.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "Serveren til $merk melder om feil akkurat nå. Det kan du ikke gjøre noe med selv. Prøv igjen senere.";
  @override
  String get vKoppelKaartOnbekend =>
      "Enheten gir et svar som appen ikke kjenner. Trykk her for å teste den på nytt.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Dette er ikke hovedenheten i EcoFlow-systemet ditt. Skriv inn IP-adressen til hovedenheten.";
  @override
  String get vKoppelFritzGeenMeter =>
      "FRITZ!Box-en din svarer, men ser ingen FRITZ!Smart Energy 250 akkurat nå. Er den slått på og registrert i FRITZ!Box-en?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Enheten svarer, men har ingen fersk måling akkurat nå. Se i enhetens egen app om den fortsatt måler.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Talt med: $n av $van dager.";
  @override
  String vWaakhondHoog(int pct) =>
      "Panelene dine leverer rundt ${percent(pct)} av det appen venter. Det er påfallende mye. Stemmer antallet paneler og effekten per panel?";
  @override
  String get vWaakhondGrens =>
      "Du har oppgitt en grense for hvor mye du kan mate inn på nettet. På solrike dager kan den grensen bremse panelene. Da er lavere produksjon normalt.";
  @override
  String get vCsvLeeg =>
      "Det er ingen kjøringer i loggen din ennå. Derfor er det ingenting å dele.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Måned for måned';
  @override
  String get perMaandTelefoon =>
      'Dette er kjøringene fra denne telefonen.';
  @override
  String perMaandEerder(String sinds) =>
      'Appen vet ikke lenger hvilken måned eldre kjøringer var. De teller med i «$sinds».';
  @override
  String eersteBeurt(String maand) =>
      'Første kjøring: $maand';
  @override
  String get balkonOvernemen =>
      'Jeg har dette settet';
  @override
  String get balkonOvernemenUitleg =>
      'Da planlegger appen apparatene dine etter sola på dette settet.';
  @override
  String klokVerzetOp(String datum) =>
      '$datum stilles klokka en time. Se her igjen da: tiden kan være en annen.';
  @override
  String meldTijdTip(String tijd) =>
      'Du starter som regel apparatene rundt kl. $tijd. Varselet kan komme rett før.';
  @override
  String meldTijdZet(String tijd) =>
      'Sett varselet til kl. $tijd';
  @override
  String get nachtMeten =>
      'Regn det ut med strømmåleren';
  @override
  String get nachtMetenUitleg =>
      'Les av måleren når du legger deg og når du står opp, med tallene etter kommaet. Ikke kjør vaskemaskin eller oppvaskmaskin og ikke lad bil i de timene. Viser den to tall? Legg dem sammen.';
  @override
  String get nachtStandAvond =>
      'Målerstand ved leggetid';
  @override
  String get nachtStandOchtend =>
      'Målerstand om morgenen';
  @override
  String get nachtUren =>
      'Timer imellom';
  @override
  String nachtUitkomst(String watt) =>
      'Da bruker hjemmet ditt omtrent $watt.';
  @override
  String get nachtKanNiet =>
      'Det kan ikke stemme. Sjekk tallene og timene igjen.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Derfor starter den rundt kl. $echt og ikke på det beste tidspunktet, rundt kl. $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Stiller du timeren kl. $tijd, starter den på det beste tidspunktet.";
  @override
  String aiMorgenAan(String tijd) =>
      'Slå på i morgen kl. $tijd.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Ingen tid i dag for: $namen.' : 'Ingen tid i morgen for: $namen.'} Du har valgt at ingenting skal planlegges mellom $van og $tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: i dag fra batteriet ditt, fra kl. $tijd" : "$name: i morgen fra batteriet ditt, fra kl. $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "$kw\u00A0kW til overs nå, nok til: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Timeprisene her er en prognose fra $tijd. Det finnes ingen nyere akkurat nå, så prisene kan bli annerledes.";
  @override
  String backupLogBestand(String bestand) =>
      "Mangler du eldre oppføringer? Velg da «$bestand». Den er fra før loggen ble skadet.";
  @override
  String get logBeschadigd =>
      "En del av loggen din var skadet og kunne ikke leses. Derfor kan eldre oppføringer mangle her. Fra nå av teller appen videre som vanlig.";
  @override
  String get opbrengstTitelDag =>
      "Skriv inn produksjonen fra panelene dine";
  @override
  String get opbrengstVraagDag =>
      "Hvor mange kWh viser appen til vekselretteren din for denne dagen?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Appen ventet $verwacht den dagen. Det er en stor forskjell. Er tallet og dagen riktige? Trykk da på «$knop» én gang til.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Appen venter nå ${percent(pct)} mindre. Det kommer av svarene dine på «$vraag»."
      : "Appen venter nå ${percent(pct)} mer. Det kommer av svarene dine på «$vraag».";
  @override
  String get tipLijnLijst =>
      "Heng ut klærne på en varm dag med sol i stedet for å bruke tørketrommelen.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "I timene som er målt, ventet appen $kwh sol.";
  @override
  String csvBereik(int dagen) =>
      "Filen inneholder kjøringene dine fra de siste $dagen dagene.";
  @override
  String bespaardBekend(String bedrag) =>
      "Spart i kjøringene der prisen er kjent: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Faste timer uten strøm';
  @override
  String get stroomuitvalHint =>
      'Blir strømmen koblet ut etter en plan? Fyll inn timene.';
  @override
  String get stroomuitvalUitleg =>
      'Blir strømmen koblet ut hos deg etter en fast plan? Fyll inn de timene her. Da planlegger appen ingenting i de timene, og heller ikke i kvarteret før og etter. Endrer planen seg? Endre den her, for appen henter den ikke selv.';
  @override
  String get stroomuitvalDagen =>
      'Hvilke dager?';
  @override
  String get stroomuitvalNacht =>
      'Varer det over midnatt? Velg da dagen det begynner.';
  @override
  String get stroomuitvalGeenDag =>
      'Velg minst én dag.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: strømmen går før start. Da kan innstillingen på timeren bli borte. Still den heller inn etter kl. $tijd.';
  @override
  String uitvalZon(String uren) =>
      'Strømmen er koblet ut i soltimene ifølge planen din ($uren). Derfor planlegger appen ingenting da.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Ikke noe tidspunkt i dag for: $namen. Appen planlegger ingenting i timene dine uten strøm ($uren).'
          : 'Ikke noe tidspunkt i morgen for: $namen. Appen planlegger ingenting i timene dine uten strøm ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Ingen strøm ifølge planen din: $uren.';
}
