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

/// Dutch plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.nl, n, one: one, other: other);

final class StringsNl extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Er is alleen zon in de uren waarin de app niets plant ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      '${isToday ? 'De komende dagen' : 'Na morgen'} wordt het waarschijnlijk niet duidelijk zonniger.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Boiler: laat hem opwarmen in je goedkope uren ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Boiler: laat hem opwarmen in de goedkoopste uren ($window).";
  @override
  String get boilerZonderPanelen =>
      "Boiler: laat hem opwarmen in de goedkoopste uren.";
  @override
  String get boilerVoetZonderPanelen =>
      "Zet de boiler niet lager dan 60\u00A0°C.";
  @override
  String vMeldingVervallen(String tijd) =>
      "De start is verschoven: je melding om $tijd is vervallen.";
  @override
  String get pHerinneringMislukt =>
      "De herinnering kon niet worden gezet. Probeer het opnieuw.";
  @override
  String get pHeroAllesGeregeld =>
      "Alles geregeld voor vandaag.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Herinner me morgen om $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Je krijgt morgen om $tijd een melding.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: nog te ver weg voor je timer. Stel hem morgen in vanaf $tijd.';
  @override
  String get fSpecialAlVoorbij =>
      "Die eindtijd is vandaag al voorbij. Kies een latere tijd.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "Met $scheme is teruggeleverde stroom ongeveer evenveel waard als stroom die je zelf gebruikt. Het tijdstip telt dan vooral voor de zon, niet voor je geld. De zonnetijden blijven staan.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "Met $scheme krijg je voor teruggeleverde stroom een vaste vergoeding die hoger is dan de stroomprijs. Zelf gebruiken levert dan geen geld op, tot die regeling stopt.";
  @override
  String get terugleverenLevertNiets =>
      "Hier krijg je niets voor stroom die je teruglevert. Elke kWh die je zelf gebruikt, scheelt de volle stroomprijs.";
  @override
  String get terugleverenMinder =>
      "Hier krijg je voor stroom die je teruglevert minder dan stroom van het net kost. Zelf gebruiken loont dus.";
  @override
  String get terugkoopEigen =>
      "Hier staat de vergoeding voor teruglevering in je eigen contract met je leverancier. Vul die in bij je prijzen ($instellingen → $stroomEnPrijs), dan ziet de app wat zelf gebruiken oplevert.";
  @override
  String get regelPiekNetbedrijf =>
      "Een deel van je netkosten hangt af van hoeveel stroom je tegelijk gebruikt. Hoe dat wordt gemeten, kiest je netbeheerder. Veel grote apparaten tegelijk maken het meestal duurder.";
  @override
  String get regelPiekBlokken =>
      "Een deel van je netkosten hangt af van je afgesproken vermogen per tijdblok. Dat is het gemiddelde van je vijf hoogste kwartieren per tijdblok, gemeten van oktober tot september. Kom je erboven, dan betaal je extra voor het meerdere. Veel grote apparaten tegelijk maken het duurder. Je kunt je netbeheerder vragen je afgesproken vermogen aan te passen.";
  @override
  String get piekNotitieAlgemeen =>
      "Na elkaar, niet tegelijk: zo blijft je hoogste verbruik laag, en daarmee een deel van je netkosten.";
  const StringsNl();

  @override
  String get zonnig => 'Zonnige dag';
  @override
  String get wisselend => 'Wisselend';
  @override
  String get weinigZon => 'Weinig zon';

  @override
  String get vandaag => 'Vandaag';
  @override
  String get morgen => 'Morgen';
  @override
  String get besteMoment => 'Zon op je panelen';

  @override
  String get deelKnop => 'Deel met huisgenoot';
  @override
  String get deelOnderwerp => 'Zonplan van SunMoment';
  @override
  String get deelVoet => 'Schatting op basis van het weerbericht, via SunMoment.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${isToday ? 'Vandaag' : 'Morgen'} ${sunny ? 'zonnig' : 'wisselend zonnig'}, '
      'beste moment $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: zet hem nu aan, klaar rond $klaar.'
      : '$naam: start $start, klaar rond $klaar.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Vandaag' : 'Morgen'} geen goed moment voor grote apparaten.';
  @override
  String get geenVerwachting =>
      'Nog geen weerbericht voor deze dag. Kijk later nog eens.';
  @override
  // Neutral on purpose: in winter a sunnier day may not come for weeks.
  String get bewaarDeWas => 'Moet het toch? Dan komt de stroom vooral van het net. Kies dan liefst het eco-programma: dat vraagt minder stroom.';

  @override
  String weekdagKort(int weekday) =>
      const ['Ma', 'Di', 'Wo', 'Do', 'Vr', 'Za', 'Zo'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'maandag',
        'dinsdag',
        'woensdag',
        'donderdag',
        'vrijdag',
        'zaterdag',
        'zondag',
      ][weekday - 1];
  @override
  String get komendeDagen => 'Komende dagen';
  @override
  String get besteLabel => 'beste';
  @override
  String get weekOnzeker => 'Hoe verder weg, hoe onzekerder.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Bewaar de was tot ${isTomorrow ? 'morgen' : weekdagLang(weekday)}. '
      'Dan is er meer zon, rond $venster '
      '(${onzeker ? 'nog onzeker' : 'schatting'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      '${isToday ? 'De komende dagen' : 'Na morgen'} wordt het waarschijnlijk '
      'niet duidelijk zonniger. Moet de was toch? Dan is ${isToday ? 'vandaag' : 'morgen'} '
      'rond $venster je beste kans (deels eigen zon).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Bewaar de was tot ${weekdagLang(weekday)}${onzeker ? ' (nog onzeker)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Beste kans: $venster';
  @override
  String get kanaalWeek => 'Beste wasdag (winter)';
  @override
  String get kanaalWeekUitleg =>
      'Zondagavond de beste wasdag van de week, in het donkere halfjaar';
  @override
  String weekTitel(int weekday) =>
      'Beste wasdag: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'Rond $venster de meeste zon. Nog onzeker: kijk die ochtend in de app.';
  @override
  String get weerdata =>
      'Weerdata: Deutscher Wetterdienst (DWD), ICON-wereldmodel, licentie CC BY 4.0, door SunMoment omgezet in eigen weerbestanden (Bunny.net). Op Android soms als reserve via Bright Sky. Voor een deel van de plaatsen ook DMI (HARMONIE DINI) en ECMWF (IFS open data), licentie CC BY 4.0, en in de Verenigde Staten NOAA (HRRR). Door SunMoment omgerekend naar zonnestroom. Typisch zonnejaar per plaats: PVGIS, © Europese Unie.';
  @override
  String get opnieuw => 'Opnieuw proberen';
  @override
  String get brandveilig =>
      'Voor de veiligheid: laat apparaten liever niet draaien als je slaapt of niet thuis bent. Gebruik de timer alleen als dat voor jouw apparaat veilig is. Zorg voor een werkende rookmelder.';
  @override
  String get teZonnig => 'Te zonnig voorspeld';
  @override
  String get klopte => 'Klopte';
  @override
  String get teSomber => 'Te somber voorspeld';
  @override
  String get bedanktKalibratie => 'Dank je. De voorspelling past zich aan.';
  @override
  String get batterijNotitie =>
      'Met een thuisbatterij levert de timer minder op: je batterij vangt het overschot al op.';
  @override
  String get stekkerbatterijNotitie =>
      'Met een stekkerbatterij blijft de timer zinvol: bij het opwarmen vragen wasmachine en vaatwasser veel meer dan de batterij levert.';
  @override
  String get capaciteitNotitie =>
      'Na elkaar, niet tegelijk: zo blijft je piek voor het capaciteitstarief (Vlaanderen) laag.';
  @override
  String get piekNotitie =>
      'Na elkaar, niet tegelijk: zo blijft je hoogste piek van de maand laag.';
  @override
  String verouderdeData(String tijd) =>
      'Geen verbinding — dit is de verwachting van $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Nog geen nieuwe verwachting — dit is de verwachting van $tijd.';
  @override
  String get taalEnWeergave => 'Taal en weergave';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Eén richting kan hooguit $max\u00A0panelen hebben. Haal eerst panelen weg bij de dakvlakken.';
  @override
  String get taalMeertalig => 'Taal / Language';
  @override
  String get waarPanelen => 'Waar liggen je panelen?';
  @override
  String get panelenOpDak => 'Op het dak';
  @override
  String get panelenDakStekker => 'Dak + stekkerpanelen';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof op het dak + $plug stekker, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Dak';
  @override
  String get stekkerDeel => 'Stekkerpanelen';
  @override
  String deel(int n) => 'Deel $n';
  @override
  String get geenAutoBoiler => 'Geen auto of boiler';
  @override
  String get omvormerVraag => 'Vermogen van je omvormer';
  @override
  String get omvormerUitleg => 'Hoeveel watt mag je set leveren? Dit staat '
      'op de omvormer of in de handleiding.';
  @override
  String get grpApp => 'App';
  @override
  String panelenAantal(int n) => _plural(n, one: '$n paneel', other: '$n panelen');
  @override
  String get timerBereikHint =>
      'Kijk hoe hoog het getal kan gaan, bijvoorbeeld 24\u00A0uur.';
  @override
  String get checkGeplandUit =>
      'Geen ochtendmelding gepland: de ochtendmelding staat uit. Zet hem aan bij '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Geen ochtendmelding gepland: je telefoon staat in een andere '
      'tijdzone dan je panelen.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Laatst vanzelf bijgewerkt: $tijd. Dat is te '
      'lang geleden: Android houdt de app tegen.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: timer gezet';
  @override
  String get alleenStekker => 'Alleen stekkerpanelen';
  @override
  String get stekkerStand => 'Hoe hangen ze?';
  @override
  String get dakRechtop => 'Rechtop (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Straks: $naam om $tijd';
  @override
  String get heroAllesAan => 'Alles aangezet. De rest gaat vanzelf.';
  @override
  String get statusStraks => 'Straks';
  @override
  String get statusVoorbij => 'Voorbij';
  @override
  String boilerKlok(String from, String to) =>
      'Boiler: zet de tijdschakelaar op $from⁠–⁠$to. Die tijd past de komende weken.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Boiler: zet je tijdschakelaar nu op $from⁠–⁠$to.'
      '${clockChanged ? ' De klok is een uur verzet.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Ingesteld';
  @override
  String get boilerKlokSeizoen =>
      "Boiler: deze weken is er te weinig zon. Laat hem 's nachts opwarmen.";
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Vandaag genoeg zon.' : 'Morgen genoeg zon.';
  @override
  String boilerKlokDeels({required bool today}) =>
      '${today ? 'Vandaag' : 'Morgen'} deels zon voor de boiler: de rest komt van het net.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      '${today ? 'Vandaag' : 'Morgen'} weinig zon over voor de boiler: hij warmt op met stroom van het net.';
  @override
  String stapVan(int n, int total) => 'Stap $n van $total';
  @override
  String besparingKop(String amount) => 'Ongeveer $amount per jaar';
  @override
  String get besparingModelKort =>
      'Vanaf 2027, als je wasmachine, vaatwasser en droger op eigen '
      'zonnestroom draaien (gemiddeld huishouden).';
  @override
  String get besparingModelExtra =>
      'Met een boiler of elektrische auto kan het €\u00A040⁠–⁠370 per jaar '
      'zijn.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'Wasmachine, vaatwasser en droger kunnen samen zo\'n '
      '$kwh kWh per jaar naar de zonnige uren schuiven. '
      'Zelf gebruiken is per kWh zo\'n $gap meer waard dan terugleveren.';
  @override
  String get besparingAlgemeenExtra =>
      'Met een boiler of elektrische auto kan het veel meer zijn.';
  @override
  String get wattPerPaneelKort =>
      'Watt per paneel (staat op de offerte, zoals 430)';
  @override
  String get codeGekopieerd => 'Code gekopieerd.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "De widget hoort bij de volledige versie.";
  @override
  String get beurtenVolledig =>
      "Je beurten bijhouden hoort bij de volledige versie.";
  @override
  String get autoBoilerVolledig =>
      "Auto en boiler horen bij de volledige versie.";
  @override
  String proefEinde(String dag, String tijd) =>
      "Einde van je proef: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Daarna stoppen de meldingen.";
  @override
  String get meldingenVolledig => 'Meldingen horen bij de volledige versie.';
  @override
  String panelenNaar(bool north) => north
      ? 'De panelen kijken nu naar het noorden, zoals meestal op deze plek.'
      : 'De panelen kijken nu naar het zuiden, zoals meestal op deze plek.';
  @override
  String avondmeldingAan(String hhmm) =>
      'De avondmelding staat nu aan ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'gisteren $tijd';

  @override
  String get wasmachine => 'Wasmachine';
  @override
  String get vaatwasser => 'Vaatwasser';
  @override
  String get wasdroger => 'Wasdroger';

  @override
  String eindtijd(String tijd) => 'Zet de eindtijd op $tijd';
  @override
  String startOm(String tijd) => 'Start om $tijd';
  @override
  String get momentVoorbij =>
      'Te laat voor een hele beurt op zon.';
  @override
  String get zetNuAan => 'Zet hem nu aan';
  @override
  String get geenApparaten =>
      'Kies bij $instellingen → $grpApparaten welke apparaten je wilt plannen.';
  @override
  String get drogerNaThuiskomst =>
      'De droger plannen we alleen als er iemand thuis is. Volgens je instellingen is er overdag niemand thuis als de zon het sterkst is.';
  @override
  String get alleenAlsThuis =>
      'Deze apparaten plannen we alleen als er iemand thuis is. Volgens je instellingen is er overdag niemand thuis als de zon het sterkst is.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Nog te ver weg voor je timer. Stel hem morgen in, vanaf $tijd.'
      : 'Nog te ver weg voor je timer. Stel hem in vanaf $tijd.';
  @override
  String get timerMorgenochtend =>
      'Nog te ver weg voor je timer. Stel hem morgenochtend in.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return '$h\u00A0uur';
    return h == 0 ? '½\u00A0uur' : '$h,5\u00A0uur';
  }

  @override
  String urenKort(int h) => '$h\u00A0uur';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'Het beste moment voor je apparaten';
  @override
  String get welkomUitleg =>
      "De app zegt 's ochtends op hoeveel uur je de timer zet. Heb je zonnepanelen, dan draait je apparaat op een zonnige dag op eigen zon: stroom van je eigen panelen. Heb je goedkope uren, dan wijst de app die aan.";
  @override
  String get welkomAutoBoiler => "De app helpt ook bij je elektrische auto en je boiler.";
  @override
  String get besparingModel =>
      'Laat je wasmachine, vaatwasser en droger op eigen zonnestroom draaien, '
      'dan bespaar je vanaf 2027 naar schatting €\u00A010\u2060–\u206070 per jaar '
      '(gemiddeld huishouden). Met een boiler of elektrische auto kan het '
      '€\u00A040\u2060–\u2060370 per jaar zijn.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'Wasmachine, vaatwasser en droger kunnen samen zo\'n '
      '50\u2060–\u2060220\u00A0kWh per jaar naar de zonnige uren schuiven. '
      'Zelf gebruiken is per kWh zo\'n $gap meer waard dan terugleveren. '
      'Dat is ongeveer $perYear per jaar. Met een boiler of elektrische auto '
      'kan het veel meer zijn.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
    // r4-n (review 4, #11): "€ 0,19", as the store writes Dutch prices.
    Currency.eur => '€\u00A0$amount',
    Currency.chf => 'CHF\u00A0$amount',
    Currency.gbp => '£\u00A0$amount',
    Currency.dkk => '$amount\u00A0kr.',
  };
  @override
  String get besparingZonderBedrag =>
      'Wasmachine, vaatwasser en droger kunnen samen zo\'n '
      '50\u2060–\u2060220\u00A0kWh per jaar naar de zonnige uren schuiven. Wat '
      'dat oplevert, hangt af van het verschil tussen je stroomprijs en wat je '
      'krijgt voor teruggeleverde stroom.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'Met $scheme wordt je teruggeleverde stroom verrekend met wat je '
      'afneemt. Draaien op de zon scheelt dan weinig op je rekening, tot die '
      'regeling stopt.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Heb je nog de oude regeling ($scheme)?';
  @override
  String get oudeRegelingUitleg =>
      'Die is gesloten voor nieuwe installaties. Zet dit aan als je installatie er nog onder valt: dan rekent de app ermee.';
  @override
  String get oudeRegelingAlleenGeld =>
      'Aan: de app geeft geen geldadvies meer, want met deze regeling scheelt het tijdstip weinig op je rekening. De zonuren blijven staan.';
  @override
  String get land => 'Land';
  @override
  String get plaats => 'Plaats';
  @override
  String countryName(Country c) => switch (c) {
    Country.nl => 'Nederland',
    Country.be => 'België',
    Country.de => 'Duitsland',
    Country.at => 'Oostenrijk',
    Country.ch => 'Zwitserland',
    Country.li => 'Liechtenstein',
    Country.lu => 'Luxemburg',
    Country.gb => 'Verenigd Koninkrijk',
    Country.fr => 'Frankrijk',
    Country.dk => 'Denemarken',
    Country.world => 'Ander land',
  };

  @override
  String get stap1Titel => 'Waar liggen je panelen?';
  @override
  String get stap1Uitleg =>
      "Voor het weer en de stroomprijzen van jouw plek. Geen adres, geen GPS: een plaats in de buurt is genoeg.";
  @override
  String get weerdataKort =>
      'Weer: DWD (CC BY 4.0), door SunMoment omgerekend naar zonnestroom.';
  @override
  String get opbrengstLink =>
      "Klopt de schatting? Vul in wat je panelen gisteren leverden";
  @override
  String get ritmeVraag => 'Hoe vaak wil je een melding?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => '${approxStart('2×')} per week',
        NudgeRhythm.some => '${approxStart('3×')} per week',
        NudgeRhythm.every => 'Elke zonnige dag',
      };
  @override
  String get ritmeUitleg =>
      'De app kiest de zonnigste van de komende dagen. Eén melding geldt voor al je apparaten.';
  @override
  String get meldingSub => 'Op de zonnigste dagen.';
  @override
  String startRond(String tijd) => 'Start rond $tijd';
  @override
  String get thuiskomVraag => 'Hoe laat komt er meestal iemand thuis?';
  @override
  String get thuiskomWisselt => 'Wisselt';
  @override
  String get thuiskomAnderUur => 'Ander uur…';
  @override
  String get thuiskomUitleg =>
      'Dan is de was klaar als je thuiskomt, nog in de zon. De droger draait pas als er iemand is.';
  @override
  String proefNog(int days) =>
      _plural(days, one: 'Proefperiode: nog $days dag', other: 'Proefperiode: nog $days dagen');
  @override
  String proefEindigtOm(String tijd) =>
      "Proefperiode: eindigt vandaag om $tijd";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Proefperiode: eindigt morgen om $tijd";
  @override
  String get proefVoorbijTitel =>
      'Je proef is voorbij';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Kopen' : 'Kopen voor $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Al eerder gekocht? Herstel je aankoop.";
  @override
  String get gekocht =>
      'Gekocht. Bedankt voor je steun.';
  @override
  String get koopMislukt =>
      'Het kopen is niet gelukt. Probeer het later nog eens.';
  @override
  String get koopWacht =>
      'Je betaling wordt nog verwerkt. Dat kan even duren.';
  @override
  String get winkelWeg =>
      'De Play Store is nu niet bereikbaar. Open de Play Store, kijk of je bent ingelogd en probeer het dan opnieuw.';
  @override
  String get geenAankoop =>
      "Geen aankoop gevonden op dit Google-account. Kocht je met een ander account? Kies dat account in de Play Store en tik nog een keer.";
  @override
  String get huisTitel =>
      'Huisgenoten';
  @override
  String get huisUitleg =>
      'Koppel de telefoons in je huis. Dan telt de weekkaart de beurten op eigen zon van iedereen in huis mee, en zie je wat een huisgenoot al heeft aangezet. Alles gaat versleuteld; wij kunnen het niet lezen.';
  @override
  String get huisStart =>
      'Toon mijn code';
  @override
  String get huisCodeUitleg =>
      'Stuur deze code naar de andere telefoon. Vul hem daar in bij $instellingen → $grpApp → $huisTitel → $huisHebCode. Deel hem met niemand anders: wie de code heeft, ziet je woonplaats en instellingen en kan wijzigen wat jullie delen.';
  @override
  String get huisCodeDelen =>
      'Code delen';
  @override
  String get huisHebCode =>
      'Ik heb een code';
  @override
  String get huisCodeVeld =>
      'Code van je huisgenoot';
  @override
  String get huisCodeFout =>
      'Deze code klopt niet. Tik op „$huisScan” bij de QR-code op de andere telefoon, of kopieer de hele code en tik op „$huisPlakken”.';
  @override
  String get huisCodeEigen =>
      'Dit is de code van deze telefoon zelf. Vul de code van de andere telefoon in.';
  @override
  String get huisKoppelenMislukt =>
      'Koppelen is niet gelukt. Kijk of er internet is en probeer het opnieuw.';
  @override
  String get huisGeenCodeOpKlembord =>
      'Er staat geen huishoudcode op het klembord. Kopieer de hele code en plak opnieuw.';
  @override
  String get huisBezigBijwerken =>
      'Bezig met bijwerken…';
  @override
  String get huisPlakken =>
      'Plakken';
  @override
  String get huisKoppelen =>
      'Koppelen';
  @override
  String get huisWelGekoppeld =>
      'Gekoppeld.';
  @override
  String get huisOntkoppelen =>
      'Ontkoppelen';
  @override
  String get huisOntkoppelenVraag =>
      'Ontkoppelen? Je huisgenoten zien dan niet meer wat jij aanzet. Wat al binnen is, blijft.';
  @override
  String get huisNietGekoppeld =>
      'Niet gekoppeld';
  @override
  String get huisBerichtOnderwerp =>
      'SunMoment: koppelcode';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Nog niet gekoppeld. Deel de code met de andere telefoon.'
      : 'Gekoppeld met $others ${_plural(others, one: 'andere telefoon', other: 'andere telefoons')}';
  @override
  String huisLaatst(String when) => 'Laatst bijgewerkt: $when';
  @override
  String huisBericht(String code) =>
      'Koppel je SunMoment met de mijne: $instellingen → $grpApp → $huisTitel → $huisHebCode. Deel deze code met niemand anders.\n\n$code';
  @override
  String zonweekSamen(int runs) => 'Samen deze week $runs× op eigen zon';
  @override
  String get widgetProefVoorbij =>
      'Proef voorbij · open SunMoment';
  @override
  String get volledigTitel =>
      'SunMoment volledig';
  @override
  String get eenmalig =>
      'Eén keer betalen, geen abonnement.';
  @override
  String get geenPlaatsGevonden => 'Geen plaats gevonden. Probeer een grotere plaats in de buurt.';
  @override
  String get schattingBewolking =>
      'Hier meet onze weerbron geen zonlicht. We schatten de zon uit de bewolking. Dat is minder precies.';
  @override
  String get aantalPanelen => 'Aantal panelen';
  @override
  String get richting => 'Welke kant kijken de panelen op?';
  @override
  List<String> get compass => const [
    'N',
    'NO',
    'O',
    'ZO',
    'Z',
    'ZW',
    'W',
    'NW',
  ];
  @override
  List<String> get compassLong => const [
    'Noord',
    'Noordoost',
    'Oost',
    'Zuidoost',
    'Zuid',
    'Zuidwest',
    'West',
    'Noordwest',
  ];
  @override
  String get tweedeKant => 'Welke kant kijken de andere panelen op?';
  @override
  String get meerDakvlakken =>
      'Panelen in meer dan één richting';
  @override
  String get meerDakvlakkenUitleg =>
      'Bijvoorbeeld oost en west, of een plat en een schuin dak.';
  @override
  String dakvlak(int n) => 'Dakvlak $n';
  @override
  String get dakvlakToevoegen => 'Deel toevoegen';
  @override
  String get dakvlakWeghalen => 'Deel weghalen';
  @override
  String get weergave => 'Weergave';
  @override
  String get themaSysteem => 'Zoals je telefoon';
  @override
  String get themaLicht => 'Licht';
  @override
  String get themaDonker => 'Donker';
  @override
  String get verdelingVraag => 'Hoeveel panelen liggen op elke kant?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1\u00A0${_plural(n1, one: 'paneel', other: 'panelen')} · '
      '$kant2: $n2\u00A0${_plural(n2, one: 'paneel', other: 'panelen')}';
  @override
  String get soortDak => 'Soort dak';
  @override
  String get dakSchuin => 'Schuin (${approx('35°')})';
  @override
  String get dakPlat => 'Plat (${approx('12°')})';
  @override
  String get dakSteil => 'Steil (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Vul je het in, dan rekent de app nauwkeuriger met jouw panelen. Hoeveel kWh leverden ze vorig jaar? Dat staat in je omvormerapp.';
  @override
  String get jaarOpbrengstKort => 'Opbrengst vorig jaar (optioneel)';
  @override
  String get jaarOpbrengstFout => 'Vul het hele getal in, bijvoorbeeld 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Dat is een ongewoon getal voor deze panelen. Kijk het aantal nullen na.';
  @override
  String get batterijVraag =>
      'Heb je een batterij voor je zonnestroom?';
  @override
  String get batterijNee => 'Nee';
  @override
  String get batterijThuis => 'Thuisbatterij';
  @override
  String get batterijStekker => 'Stekkerbatterij';
  @override
  String get batterijStekkerUitleg =>
      'Heb je er allebei? Kies dan allebei.';
  @override
  String get stap3Titel => 'Welke apparaten wil je op de zon laten draaien?';
  @override
  String get timerVraag => 'Welke timer heeft je wasmachine?';
  @override
  String get timerVraagVaatwasser => 'Welke timer heeft je vaatwasser?';
  @override
  String get zelfdeTimerVaatwasser => 'Vaatwasser heeft dezelfde timer als de wasmachine';
  @override
  String get timerVraagDroger => 'Welke timer heeft je wasdroger?';
  @override
  String get zelfdeTimerDroger => 'Wasdroger heeft dezelfde timer als de wasmachine';
  @override
  String get eigenApparaatToevoegen =>
      'Eigen apparaat toevoegen';
  @override
  String get eigenApparaatAanpassen =>
      'Eigen apparaat';
  @override
  String get eigenVoorbeelden =>
      'Snel kiezen:';
  @override
  String get eigenNaam =>
      'Naam';
  @override
  String get eigenNaamHint =>
      'Bijv. broodmachine';
  @override
  String get eigenVermogen =>
      'Hoeveel watt? Kijk op het plaatje op het apparaat.';
  @override
  String get eigenDuur =>
      'Hoe lang staat hij aan?';
  @override
  String get eigenPiekDuur => 'Hoe lang duurt het zware deel?';
  @override
  String get eigenPiekVraag =>
      'Wanneer gebruikt hij de meeste stroom?';
  @override
  String get eigenPiekGelijk =>
      'De hele tijd ongeveer evenveel';
  @override
  String get eigenPiekBegin =>
      'Vooral in het begin (opwarmen)';
  @override
  String get eigenTimerVraag =>
      'Welke timer heeft hij?';
  @override
  String get eigenWegVraag =>
      'Mag hij aan als er niemand thuis is?';
  @override
  String get eigenNietVoor =>
      'Niet voor een kachel, kookplaat, frituurpan of strijkijzer: die horen niet aan te staan zonder dat er iemand bij is.';
  @override
  String get weghalen =>
      'Weghalen';
  @override
  String get wijzigingenBewaren => 'Wijzigingen opslaan?';
  @override
  String get weggooien => 'Weggooien';
  @override
  String get voorbeeldEbike =>
      'E-bike-accu';
  @override
  String get voorbeeldOntvochtiger =>
      'Ontvochtiger';
  @override
  String watt(int w) => '${w >= 1000 ? '${w ~/ 1000}.${(w % 1000).toString().padLeft(3, '0')}' : w}\u00A0W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = _plural(h, one: '$h\u00A0uur', other: '$h\u00A0uur');
    final ms = _plural(m, one: '$m\u00A0minuut', other: '$m\u00A0minuten');
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs en $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m\u00A0min';
    return m == 0 ? '$h\u00A0uur' : '$h\u00A0uur $m\u00A0min';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Klaar over … uur';
  @override
  String get timerStartOver => 'Start over … uur';
  @override
  String get timerEindtijd => clockTexts('Eindtijd (zoals: klaar om 14:00)');
  @override
  String get timerGeen => 'Geen timer';
  @override
  String get timerBereik => 'Hoeveel uur kan je timer vooruit?';
  @override
  String get thuisVraag =>
      'Is er overdag meestal iemand thuis om apparaten aan te zetten?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Ja: de app kiest voor elk apparaat het zonnigste moment van de dag. '
          'Je zet het zelf aan, of met de timer. Ook de droger kan dan overdag.'
      : 'Nee: de wasmachine en vaatwasser krijgen een timerstand, zodat ze in '
          'de zon draaien terwijl je weg bent. De droger wacht tot je thuis '
          'bent: het is veiliger erbij te zijn als hij draait. Met de '
          'avondmelding weet je de avond ervoor al hoe je de timer zet.';
  @override
  String get infoStekkerTitel => 'Wat zijn stekkerpanelen?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'Stekkerpanelen (balkonpanelen) zijn een paar panelen die je zelf in '
      'het stopcontact steekt. ${general ? 'Hoeveel watt mag, verschilt per land.' : 'Samen mogen ze hooguit $watts watt leveren.'}\n\n'
      'Kies bij „$omvormerVraag” hoeveel watt je set mag leveren. Heb je ook '
      'panelen op je dak? Dan geldt dat alleen voor de stekkerpanelen, niet '
      'voor je dak.';
  @override
  String get infoBatterijTitel => 'Thuisbatterij of stekkerbatterij?';
  @override
  String get infoBatterij =>
      'Thuisbatterij: een grote batterij (vaak 5 tot 15 kWh) die een '
      'installateur vast aansluit. Hij slaat overdag veel van je zonnestroom op.\n\n'
      'Stekkerbatterij: een kleinere batterij (vaak 1 tot 3 kWh) die je zelf '
      'in het stopcontact steekt. Hij levert meestal hooguit 800 watt aan je huis. Hoeveel watt mag, verschilt per land.\n\n'
      'Je kunt ze allebei hebben. Kies dan allebei.\n\n'
      'Wat betekent dit voor de app? Met een thuisbatterij levert de timer minder '
      'op: de batterij vangt het overschot al op. Met alleen een stekkerbatterij '
      'blijft de timer zinvol: een wasmachine vraagt bij het opwarmen zo\'n '
      '2.000 watt, veel meer dan de batterij levert.\n\n'
      'Stroomstoring? Een batterij houdt je huis alleen aan als hij met een noodstroomaansluiting is aangelegd. Vraag het je installateur.';
  @override
  String get infoThuisTitel => 'Waarom deze vraag?';
  @override
  String get infoThuis =>
      'Je antwoord verandert het plan zo:\n\n'
      '• Ja: de app kiest voor elk apparaat het zonnigste moment. Je zet het '
      'zelf aan, of met de timer.\n\n'
      '• Nee: de wasmachine en vaatwasser krijgen een timerstand, zodat ze in '
      'de zon draaien terwijl je weg bent. De droger plant de app pas als je '
      'thuis bent: het is veiliger erbij te zijn. Met de avondmelding '
      'weet je de avond ervoor al hoe je de timer zet.\n\n'
      '• Overdag gebruiken je koelkast, router en andere apparaten ook zonnestroom. '
      'Dan blijft er minder over voor de wasmachine. '
      'Als er iemand thuis is, is dat verbruik hoger: de app rekent met zo\'n 400\u00A0watt, anders 250\u00A0watt. '
      'Daarom plant de app dan iets voorzichtiger.';
  @override
  String get auto2Vraag => "Laad je thuis ook een tweede elektrische auto op?";
  @override
  String get auto2ThuisVraag => "Wanneer staat de tweede auto overdag thuis?";
  @override
  String get auto2Uitleg =>
      "De tweede auto krijgt de zon die overblijft als de eerste laadt. De goedkope uren en de melding blijven voor de eerste auto.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Tweede auto: zet de laadstroom op $amps\u00A0A, van $from tot $to. Ongeveer $kwh\u00A0kWh van je dak.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Tweede auto: staat hij wel thuis? Dan van $from tot $to op $amps\u00A0A.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Tweede auto: vandaag blijft er na de eerste auto te weinig zon over."
      : "Tweede auto: morgen blijft er na de eerste auto te weinig zon over.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Auto: zet je laadpaal of auto-app op $amps\u00A0A (laadstroom), van $from tot $to. Ongeveer $kwh\u00A0kWh van je dak.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? 'Auto en boiler' : (car ? 'Elektrische auto' : 'Boiler');
  @override
  String get autoNiet =>
      "Auto: vandaag blijft er te weinig zon over. Laad wanneer het je uitkomt.";
  @override
  String get autoVoorbij =>
      "Auto: de zon is voorbij voor vandaag. Laad wanneer het je uitkomt.";
  @override
  String get boilerVoet =>
      "Te weinig warm water in de winter? Zet er een tweede blok in de nacht bij. Zet de boiler niet lager dan 60\u00A0°C.";
  @override
  String get autoVraag =>
      "Laad je thuis een elektrische auto op?";
  @override
  String get autoGeen =>
      "Nee";
  @override
  String get auto1Fase =>
      "Ja, op 1\u00A0fase (gewoon)";
  @override
  String get auto3Fasen =>
      "Ja, krachtstroom (3\u00A0fasen)";
  @override
  String get ampVraag =>
      "Met hoeveel ampère per fase laadt je auto? Kies het laagste van auto en laadpaal.";
  @override
  String get boilerVraag =>
      "Heb je een boiler met tijdschakelaar, of een warmtepomp met een boilervat?";
  @override
  String get boilerGeen =>
      "Nee, of weet ik niet";
  @override
  String get boilerElektrisch =>
      "Elektrische boiler";
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Zonneboiler met elektrisch element';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Warmtepomp (boiler) met eigen tijdprogramma";
  @override
  String get ja => 'Ja';
  @override
  String get nee => 'Nee';
  @override
  String get meldingKnop =>
      'Stuur me een melding op zonnige dagen';
  @override
  String get zonderMelding =>
      'Toon mijn plan';
  @override
  String get verder => 'Verder';
  @override
  String get terug => 'Terug';
  @override
  String get klaar => 'Klaar';

  @override
  String get instellingen => 'Instellingen';
  @override
  String get meldingen => 'Meldingen';
  @override
  String get ochtendmelding => 'Ochtendmelding';
  @override
  String get tijdOchtendmelding => 'Tijd van de ochtendmelding';
  @override
  String get tijdAvondmelding => 'Tijd van de avondmelding';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Kies een tijd vanaf 16:00. Hij verdwijnt om middernacht; het plan staat dan in de app.');
  @override
  String get avondmelding => 'Avondmelding: plan voor morgen';
  @override
  String get privacyBronnen => 'Privacy en bronnen';
  @override
  String get privacyTekst =>
      'Je hebt geen account nodig. De app stuurt ons geen gegevens over jou die wij kunnen lezen. Wij kunnen alleen een feedbackbericht lezen dat je zelf verstuurt.\n\nVoor het weer vraagt je telefoon zelf een verwachting op (data van weerdiensten zoals de Duitse DWD). De verwachting is voor je eigen plek, en de app combineert die met je eigen panelen, dak en apparaten. In elk land vraagt de app het eerst bij onze eigen weerbestanden bij Bunny.net (een Europees bedrijf). Om je plaats geheim te houden, haalt je telefoon daar het weer op voor een groot gebied. Daaruit kiest je telefoon zelf de verwachting voor je eigen plek, een vak van ongeveer 10 km. Zo krijgt niemand je precieze plek, en is de verwachting toch plaatselijk. Lukt het niet met onze weerbestanden, dan vraagt een Android-telefoon het bij Bright Sky. De app stuurt dan je plaats, afgerond op een gebied van ongeveer 10 km. Zoals bij elk internetverzoek ziet de weerdienst die de app vraagt je IP-adres.\n\nOp een iPhone of iPad vraagt de app het weer alleen bij onze eigen weerbestanden bij Bunny.net, in elk land.\n\nZonder koppeling blijven al je instellingen op je telefoon. Koppel je huisgenoten? Dan gaat jouw lijstje van welk apparaat je wanneer aanzette versleuteld via ons kleine script bij Bunny.net. Ook de instellingen van je huis gaan dan versleuteld mee, zoals je plaats, dak, apparaten en contract. Zo kan een huisgenoot ze met één knop overnemen. Wij kunnen hier niets van lezen. Ook gaat mee bij welk apparaat je vandaag op „Al gedaan” tikte. Dat telt niet als besparing.\n\nMet een dynamisch contract haalt je telefoon ook het prijsbestand van je prijszone op bij Bunny.net. In Australië (niet in West-Australië en het Noordelijk Territorium) is het het bestand van je NEM-regio. Kies je in Denemarken je netbeheerder, dan haalt hij ook het tariefbestand daarvan op. Je plaats gaat niet mee. Bij elk verzoek, ook op Android, ziet de dienst je IP-adres, zoals bij elke website.';
  @override
  String get privacyTekstKoppelen =>
      "Koppel je een meter, omvormer of batterij, dan leest je telefoon die alleen uit terwijl de app open is: meestal rechtstreeks in je eigen wifi, bij een paar merken via de dienst van de fabrikant, met een sleutel die je daar zelf maakt. Die sleutel gaat alleen naar die fabrikant, niet naar ons. Koppel je ook huisgenoten, dan gaan het adres van het apparaat (zonder sleutel) en wat het mat versleuteld mee.";
  @override
  String get privacyVerklaring => 'Volledige privacyverklaring';
  @override
  String get ossLicenties => 'Open-source-licenties';
  @override
  String get weerdataLicentie => 'Licentie van de weerdata (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'Meldingen staan uit voor SunMoment. Zet ze aan in de app-instellingen.';

  @override
  String klaarRond(String tijd) => 'klaar rond $tijd, als je thuiskomt';

  @override
  String get gedaan => 'Aangezet';
  @override
  String get widgetMeerApparaten => 'Meer apparaten';
  @override
  String mijlpaal(int n) => 'Mijlpaal: je ${n}e keer op eigen zon.';
  @override
  String zonweek(int n) => n == 0 ? 'Deze week nog niet op eigen zon' : 'Deze week $n× op eigen zon';
  @override
  String get huisVol =>
      'Dit huishouden is vol: er kunnen 8 telefoons in. Oude telefoons die niet ontkoppeld zijn, tellen nog 90 dagen mee. Wil je niet wachten? Tik op „$huisNieuweCode” en stuur de nieuwe code naar je huisgenoten.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Kun je het nu niet betalen? Gebruik SunMoment gratis.";
  @override
  String get gratisVragenTitel =>
      "SunMoment gratis gebruiken";
  @override
  String get gratisVragenUitleg =>
      "Iedereen verdient het om slim met eigen zon of goedkope uren om te gaan, ook als het geld even krap is. Elke kWh eigen zonnestroom die je zelf gebruikt, hoef je niet uit het net te halen. Daarom kun je SunMoment ook gratis gebruiken. Je krijgt alles op deze telefoon, en je hoeft niets uit te leggen.";
  @override
  String get gratisVragenUitleg2 =>
      "Gaat het later beter? Dan kun je de app altijd nog kopen of een fooi geven ($instellingen → $volledigTitel). Zo help je ook anderen die het niet kunnen betalen.";
  @override
  String get gratisVragenJa =>
      "Gratis gebruiken";
  @override
  String get gratisGekozen =>
      "Je gebruikt SunMoment gratis. Fijn dat je meedoet.";
  @override
  String get gratisGekozenKort =>
      "Je gebruikt SunMoment gratis.";
  @override
  String get tochKopen =>
      "Toch kopen";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Kun je SunMoment nu kopen?";
  @override
  String get gratisVraagTekst =>
      "Je gebruikt SunMoment al een tijd gratis. Kun je het nu wel betalen? Met één aankoop help je de app verder, en anderen die het niet kunnen betalen. Gratis doorgaan mag ook; dan verandert er niets.";
  @override
  String get gratisDoorgaan =>
      "Gratis doorgaan";
  @override
  String get nietMeerVragen =>
      "Niet meer vragen";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Weer: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Weer: KNMI en Duitse weerdienst (DWD)";
  @override
  String get knmiBron => "Bron: KNMI, CC BY 4.0, bewerkt";
  @override
  String bronBewerkt(String bron) =>
      "Bron: $bron, bewerkt";
  @override
  String weerKortVan(String namen) => 'Weer: $namen';
  @override
  String get dmiBron => "Bron: DMI, CC BY 4.0, bewerkt";
  @override
  String get ecmwfBron =>
      'Deze dienst is gebaseerd op data en producten van het European Centre for Medium-Range Weather Forecasts (ECMWF). Bron: www.ecmwf.int, licentie CC BY 4.0, door SunMoment bewerkt. ECMWF is niet aansprakelijk voor fouten of gaten in de data, voor de beschikbaarheid ervan of voor schade door het gebruik ervan.';
  @override
  String get noaaBron => "Bron: NOAA (HRRR), bewerkt";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Kies je merk";
  @override
  String get koppelMerkNietInProef =>
      "Dit merk doet niet mee aan deze test. De app leest het niet uit. Ontkoppel het hier.";
  @override
  String get koppelMerkTijdelijkUit =>
      "SunMoment heeft dit merk op afstand tijdelijk uitgezet. De app leest dit apparaat nu niet. Zodra het merk weer aan staat, gaat het vanzelf verder; je hoeft niets te doen.";
  @override
  String get koppelNieuwereVersie =>
      "Deze koppelingen komen uit een nieuwere versie van de app. Werk de app bij om ze te wijzigen.";
  @override
  String get koppelModbusWaarschuwing =>
      "Lees dit voordat je Modbus aanzet. Modbus heeft geen wachtwoord. Staat het aan, dan kan elk apparaat in je thuisnetwerk, ook dat van een gast of een besmet apparaat, je omvormer uitlezen en bij veel modellen ook instellingen veranderen. Kies „alleen lezen” als je apparaat dat heeft. Zet in je router geen poort open naar dit apparaat. Gebruikt een laadpaal of energiemanager Modbus al, vraag dan eerst je installateur. Zet Modbus weer uit als je de koppeling niet meer gebruikt: ontkoppelen in SunMoment doet dat niet. Twijfel je? Laat het uit; de app werkt ook zonder koppeling.";
  @override
  String get koppelModbusZelfAan =>
      "Ik zet het zelf aan";
  @override
  String get koppelModbusUit =>
      "Zet Modbus weer uit op je apparaat als je het niet meer gebruikt.";
  @override
  String get koppelTesterMededeling =>
      "Je test een proefversie. Dit merk is nog niet op een echt apparaat getest. De app leest alleen meetwaarden en stuurt geen instellingen. Moet je iets aanzetten op je apparaat, lees dan eerst de waarschuwing bij die stap en zet het na de test weer uit als je het niet wilt houden. Zet nooit een wachtwoord uit voor deze test. Gaat er iets mis, of twijfel je? Stop dan en mail ons. Meedoen is gratis en vrijwillig; stoppen kan altijd.";
  @override
  String get koppelVerslagUitleg =>
      "Met „Stuur testverslag” stuur je Gala Apps: merk, model, firmware, poort en afgeronde meetwaarden. Geen IP-adres en geen serienummer. Wij zien ook de naam en het e-mailadres of nummer waarmee je het stuurt. Wij gebruiken het om koppelen te verbeteren en om vast te leggen dat een merk op een echt apparaat werkt. Je bericht wissen we uiterlijk na 12 maanden; het verslag bewaren we zonder je naam en adres. Sturen is vrijwillig; met versturen geef je toestemming. Intrekken of wissen: mail ons.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Wat zegt jouw merk?";
  @override
  String get timerMerkIntro =>
      "Uit handleidingen die we gelezen hebben. Tik op je merk.";
  @override
  String timerMerkNaam(String naam) =>
      "In de handleiding heet het „$naam”.";
  @override
  String timerMerkKies(String keuze) =>
      "Kies in de app: „$keuze”.";
  @override
  String get timerMerkStapHalf =>
      "Deze machine gaat in stappen van een half uur.";
  @override
  String get timerMerkStapUur =>
      "Deze machine gaat in stappen van een uur.";
  @override
  String timerMerkMax(String uren) =>
      "Je kunt tot $uren vooruit kiezen.";
  @override
  String timerMerkMin(String uren) =>
      "De kortste tijd is $uren.";
  @override
  String get timerMerkBron =>
      "Dit komt uit de handleiding of de hulppagina van het merk. Een ander model kan anders werken. Kijk dan in het boekje van je machine.";
  @override
  String get timerHulpMerkNiet =>
      "Staat je merk er niet bij? Elk merk noemt het anders. Kijk in het boekje van je machine.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Alleen als er iemand thuis is";
  @override
  String get thuisAlleenUit =>
      "Hij mag met de timer draaien als je weg bent.";
  @override
  String get thuisAlleenAan =>
      "Dan plannen we hem alleen als er iemand thuis is. Op een dag dat je weg bent, wacht hij tot je thuiskomt.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: zet aan vlak voor je weggaat. Zon: ${approxPercent(pct)} (na thuiskomst ${approxPercent(later)}). Doe dit alleen als het veilig is voor dit apparaat.";
  @override
  String zodraThuis(String name) =>
      "$name: zet aan zodra je thuiskomt. Elk uur later is er minder zon.";
  @override
  String get avondMaaktNietUit =>
      "Als je thuiskomt, is de zon bijna weg. Dan maakt het niet uit hoe laat je iets aanzet.";
  @override
  String get eerderWegHint =>
      "Ga je eerder de deur uit? Laat de melding dan vroeger komen.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: vandaag is er overdag niemand thuis."
      : "$names: morgen is er overdag niemand thuis.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Morgen is er wel iemand thuis en er is zon voorspeld."
      : "${const ['Maandag', 'Dinsdag', 'Woensdag', 'Donderdag', 'Vrijdag', 'Zaterdag', 'Zondag'][weekday - 1]} is er wel iemand thuis en er is zon voorspeld.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "Bij „$tegel” staat dat er op ${weekdagLang(weekday)} overdag iemand thuis is.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Ben je in het weekend wel thuis? Zet dat bij „$tegel”. Dan plannen we de droger ook op die dagen."
      : "Ben je in het weekend wel thuis? Zet dat bij „$tegel”. Dan plannen we op die dagen ook de apparaten die wachten tot er iemand thuis is.";
  @override
  String get weekendInstellen => "Weekend instellen";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "Je stekkerbatterij is rond $tijd vol. Wat je daarna aanzet, draait op zon die anders naar het net gaat.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Gekozen door de app: je stekkerbatterij ${kw == null ? '' : 'laadt en levert tot $kw\u00A0kW, en '}geeft je huis stroom als dat nodig is. Geeft hij altijd evenveel? Dan is het moment nadat hij vol is nog belangrijker.";
  @override
  String get accuStekkerGrootteVraag =>
      "Hoe groot is je stekkerbatterij?";
  @override
  String get accuStekkerZonderGrootte =>
      "Zonder de grootte zegt de app niet wanneer hij vol is. De grootte staat in de app of de handleiding van je batterij.";
  @override
  String get accuStekkerHint =>
      "Vul de grootte in, dan zegt de app wanneer hij vol is.";
  @override
  String stekkerNietGerekend(String waar) =>
      "Gerekend zonder je stekkerbatterij. Daarom staat hier geen bedrag. Vul de grootte in bij $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Met je stekkerbatterij telt als besparing: wat je huis minder van het net haalt dan met de beurt op een gewoon moment (een start tussen $van en $tot). De app rekent dat per half uur uit, met je batterij erbij.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Op zonnige dagen wijzen je zon en de goedkope uren meestal naar dezelfde middag. Dan helpt dit plan je ook met een dynamisch contract.";
  @override
  String voorproefGeld(String money) =>
      "Met jouw tarief is dat ${approx(money)} per jaar waard.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "Met jouw tarief is dat vanaf $year ${approx(money)} per jaar waard.";
  @override
  String get voorproefZonderKosten =>
      "Betaal je terugleverkosten? Vul ze in, dan telt de app ze mee.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      'Op 4 van de 5 dagen leverden je panelen hooguit ${percent(pct)} meer of minder dan verwacht. Dat zie je aan $dagen dagen die je invulde.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Laad je thuis een elektrische auto op, of heb je een boiler? Die gebruiken veel stroom. Dan noemt de app ook daarvoor de goedkoopste uren.'
      : boiler
      ? 'Laad je thuis een elektrische auto op, of heb je een boiler? Die gebruiken veel stroom. Dan plant de app die ook op je zon.'
      : 'Laad je thuis een elektrische auto op? Dan zegt de app ook wanneer laden het goedkoopst is.';
  @override
  String get grootTijdschakelaar =>
      'Je stelt de tijd één keer in. Die tijd past de komende weken.';
  @override
  String kanAltijdBij(String group) =>
      'Aanpassen kan altijd bij $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Auto: laden kan van $from tot $to, op $amps\u00A0A.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'Je dag wordt geladen…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Trek het scherm omlaag om het opnieuw te proberen.";
  @override
  String get verouderdOnlineVervolg =>
      "Je hoeft niets te doen: de nieuwe verwachting komt vanzelf. Tot die tijd is het plan minder zeker.";
  @override
  String get instellingenOnleesbaarTitel =>
      "Je instellingen zijn niet te lezen";
  @override
  String get instellingenOnleesbaarTekst =>
      "De app kan je instellingen nu niet lezen. Probeer het opnieuw. Lukt dat niet? Stel de app dan opnieuw in. Je kunt ons ook een rapport sturen.";
  @override
  String get opnieuwInstellen =>
      "Opnieuw instellen";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Corsica doet nog niet mee. Daar gelden andere regels voor stroom die je teruglevert dan op het vasteland van Frankrijk.';
  @override
  String get tariefBandUitleg =>
      'Je besparing rekent de app uit met je prijs voor de goedkope uren hierboven, niet met deze prijs.';
  @override
  String get tariefBandLeeg =>
      'Vul hierboven je prijs voor de goedkope en de dure uren in.';
  @override
  String get tariefUurUitleg =>
      'Wat je gemiddeld per kWh betaalt, met belasting en btw erbij. Dus niet alleen wat er bij de beursprijs bovenop komt.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "Tot en met $jaar saldeerde je nog. Wat je toen deed, telt alleen mee voor de terugleverkosten."
      : "Tot en met $jaar saldeerde je nog. Wat je toen deed, telt niet mee in geld.";
  @override
  String get koopPuntAuto => "Auto laden in de goedkope uren";
  @override
  String get koopPuntKlein => "Wanneer je zonnestroom genoeg is voor opladen en kleine apparaten";
  @override
  String get proefNietGestartKort => "Gratis proef nog niet gestart";
  @override
  String get proefWachtGoedkeuring =>
      "De gratis proef wacht nog op goedkeuring. Is dit het account van een kind? Dan moet een ouder eerst ja zeggen, op een eigen toestel. Je betaalt er niets voor.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Vandaag" : "Morgen"} tussen $van en $tot is de beursprijs onder nul. Toch is een ander moment goedkoper, want in die uren zijn de netkosten hoger.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "De beursprijs is nu onder nul, tot $tot. Toch is een ander moment goedkoper, want in die uren zijn de netkosten hoger.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "In Duitsland is de beursprijs ${isToday ? "vandaag" : "morgen"} $uren onder nul.";
  @override
  String get deMeestalNl => "In Nederland is dat dan meestal ook zo.";
  @override
  String get deMeestalBe => "In België is dat dan meestal ook zo.";
  @override
  String get deAdviesDynamisch =>
      "Met je dynamisch contract lever je dan liever niet terug. Zet zo nodig je omvormer uit in de app van je omvormer. Zet grote apparaten in die uren aan.";
  @override
  String get deAdviesVast =>
      "Met een vaste prijs of salderen hoef je niets te doen. Gebruik gewoon je eigen zonnestroom.";
  @override
  String deGoedkoopst(String uren) =>
      "Volgens de Duitse prijs zijn de goedkoopste drie uur $uren. Meestal zijn die bij jou ook het goedkoopst.";
  @override
  String get deBron =>
      "Op basis van de Duitse beursprijs, niet je eigen prijs. Bron: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Bron: Duitse beursprijs, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "In Oostenrijk kan de beursprijs dan ook onder nul komen.";
  @override
  String get deKanOokCh =>
      "In Zwitserland kan de beursprijs dan ook onder nul komen.";
  @override
  String get deKanOokCz =>
      "In Tsjechië kan de beursprijs dan ook onder nul komen.";
  @override
  String get de51Nieuw =>
      "Voor nieuwere installaties is er in die uren mogelijk geen vergoeding voor teruglevering. Gebruik of bewaar dan je eigen zonnestroom.";
  @override
  String get de51Mogelijk =>
      "Ging je installatie op 25 februari 2025 of later aan? Dan krijg je in die uren mogelijk geen vergoeding voor teruglevering. Gebruik of bewaar dan je eigen zonnestroom.";
  @override
  String get deNieuwVraag =>
      "Installatie in gebruik genomen op 25 februari 2025 of later";
  @override
  String get deNieuwUitleg =>
      "Dan krijg je in uren met een beursprijs onder nul mogelijk geen vergoeding voor teruglevering.";
  @override
  String de60Voorstel(String watt) =>
      "Voorstel: 60% van het vermogen, $watt. Nieuwe installaties zonder slimme meter mogen vaak niet meer terugleveren. Pas het aan als het bij jou anders is.";
  @override
  String get deVanaf2027Vraag =>
      "Installatie in gebruik genomen op 1 januari 2027 of later";
  @override
  String get deVanaf2027Uitleg =>
      "Dan mag je vaak hooguit 50% van het vermogen terugleveren, in plaats van 60%.";
  @override
  String de50Voorstel(String watt) =>
      "Voorstel: 50% van het vermogen, $watt. Installaties vanaf 2027 mogen vaak niet meer terugleveren tot er een slimme meter met stuurkastje is. Pas het aan als het bij jou anders is.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Voorstel: 50% van het vermogen, $watt. Installaties vanaf 2027 met 20\u00A0kWp of meer mogen vaak niet meer terugleveren, ook met een slimme meter. Pas het aan als het bij jou anders is.";
  @override
  String get netUrenTitel =>
      "Goedkope neturen (§ 14a, module 3)";
  @override
  String get netUrenUitleg =>
      "Heb je bij je netbeheerder een nettarief dat per tijdstip verschilt, voor je warmtepomp, laadpaal of thuisbatterij? Kies je netbeheerder. Staat die niet in de lijst? Vul dan de goedkope uren in uit het prijsblad.";
  @override
  String get netUrenOpRekening =>
      'Op je stroomrekening staat hij bij „Netzbetreiber”. Dat kan een ander bedrijf zijn dan je leverancier.';
  @override
  String get netUrenZoek =>
      'Zoek op naam of plaats';
  @override
  String get netUrenOmgeving =>
      'In jouw omgeving';
  @override
  String get netUrenAlle =>
      'Alle netbeheerders';
  @override
  String netUrenVanafDag(String datum) =>
      "Vanaf $datum hangt je nettarief af van het tijdstip. De app plant dan in de goedkopere uren.";
  @override
  String get netUrenZelf =>
      'De uren van dit bedrijf staan niet in de app. Vul ze zelf in uit het prijsblad.';
  @override
  String get netUrenToevoegen =>
      "Uren toevoegen";
  @override
  String get netUrenGeen =>
      "Niet ingevuld";
  @override
  String get deAdviesEigenApp =>
      "Kijk in je eigen prijs-app; is die negatief, lever dan liever niet terug.";
  @override
  String get gbMeterOpGmt => 'Mijn meter blijft het hele jaar op GMT';
  @override
  String get gbWintertijdUren =>
      "Sommige meters blijven het hele jaar op wintertijd (GMT). Dan beginnen je goedkope uren in de zomer een uur later op de klok. Kijk op je rekening of vraag het je leverancier.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Je batterij laadt minder snel op dan je panelen leveren. Rond $tijd gaat al een deel van je zonnestroom naar het net: een goed moment voor je apparaten.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Boiler: deze weken is er te weinig zon. Laat je warmtepomp zijn eigen programma volgen.";
  @override
  String get warmtepompBoilerVoet =>
      "Heeft je warmtepomp een programma dat het water af en toe extra heet maakt (tegen legionella, een bacterie)? Laat dat aan.";
  @override
  String get boilerBalkonDal =>
      "Boiler: je balkonpaneel is te klein voor de boiler. Laat hem opwarmen in je goedkope uren.";
  @override
  String get boilerBalkonEenPrijs =>
      "Boiler: je balkonpaneel is te klein voor de boiler. Het tijdstip maakt voor je rekening niet uit.";
  @override
  String get boilerBalkonNacht =>
      "Boiler: je balkonpaneel is te klein voor de boiler. Laat hem 's nachts opwarmen.";
  @override
  String get uurEenheid => 'uur';
  @override
  String get ogMeldingSchatting =>
      "Dit is een schatting: de app weet niet hoe vol je batterij is. Kijk hoe vol hij is en zet dat in de app ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Vandaag over: ${approxKwh(kwh)} voor grote apparaten.'
      : 'Morgen over: ${approxKwh(kwh)} voor grote apparaten.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Moet het toch? Let dan op de batterij.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Morgen maakt het tijdstip niet uit';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Je batterij krijgt morgen bijna geen zon.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "Staat er „dynamisch” in je contract, of toont de app van je leverancier een prijs per uur of per kwartier? Kies dan „$contractUur”.";
  @override
  String get contractUurWel =>
      "De app haalt elke dag de uurprijzen voor jouw plek op. Hij zegt wanneer je apparaten het goedkoopst draaien.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "De klok van je telefoon staat niet goed. Zet de tijd op automatisch bij de instellingen van je telefoon, dan kloppen de tijden in de app.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Je avondmelding kwam de afgelopen dagen $n keer niet. Vaak houdt de telefoon de app tegen om batterij te sparen.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Werkt als je meldingen aanstaan ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (klok van de machine nog niet verzet? Dan $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Uitleg: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Dit getal hoort bij je vorige woonplaats en telt hier niet mee. Weet je later wat je panelen hier in een jaar leverden? Vul dat dan in.";
  @override
  String get wegVervangVraag =>
      "Deze reis heb je al gepland. Wil je die vervangen door de nieuwe?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "Je plan maken is nu niet gelukt. Dat ligt niet aan je internet. Probeer het opnieuw.";
  @override
  String get autoNietMorgen =>
      "Auto: morgen is er te weinig zon om te laden. Laad wanneer het je uitkomt.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Je batterij: morgenavond ${approxKwh(kwh)}${ochtend ? ', genoeg tot de ochtend' : tot == null ? '' : ', genoeg tot ongeveer $tot'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: morgenavond uit je batterij, vanaf $tijd";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Morgen zijn alle uren goedkoop. Het tijdstip maakt niet uit.';
  @override
  String get frSeizoenUren =>
      'In Frankrijk kunnen je goedkope uren in de zomer en de winter verschillen. Kijk ze na op je rekening als het seizoen wisselt (1 april en 1 november).';
  @override
  String get landVraagPerioden =>
      'Staat op je rekening een andere prijs per kWh voor P1, P2 en P3?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'vandaag $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Dubbeltarief";
  @override
  String get tariefTijdvakken => "Tarief per tijdvak";
  @override
  String get tariefNachtLaag => "Extra goedkoop 's nachts";
  @override
  String get tariefMiddag => "Goedkoop rond de middag";
  @override
  String get tariefNetUren => "Nettarief per tijdstip";
  @override
  String get salderenNaam => "salderen";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Code inwisselen';
  @override
  String get huisTeGroot =>
      'Er is te veel om te delen. Je huisgenoten zien nieuwe beurten van deze telefoon nu niet. Probeer het later opnieuw.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "Om $tijd gaf je de stand: ongeveer $kwh\u00A0kWh. Vanaf dan rekent de app daarmee.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "Om $tijd gaf je gekoppelde batterij ongeveer $kwh\u00A0kWh aan. Vanaf dan rekent de app daarmee.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "Het beste moment voor je apparaten: op eigen zon of in de goedkope uren."
          : zon
              ? "Het beste moment voor je apparaten: op eigen zon."
              : "Het beste moment voor je apparaten: in de goedkope uren.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      '$dag kan een was ${approxKwh(kwhDag)} eigen zon krijgen, ${isToday ? 'vandaag' : 'morgen'} ${approxKwh(kwhNu)}. ${isToday ? 'Vandaag' : 'Morgen'} is er geen goed zonnig moment voor je apparaten, die dag naar verwachting wel.';
  @override
  String get regelNaVensterZon =>
      "Hij past niet meer in het zonnigste deel van de dag. Daarna dekt de zon nog een groot deel van de beurt; hoeveel, zie je hierboven.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Wanneer aanzetten?";
  @override
  String get inAgendaBestand =>
      "Delen als agendabestand";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Deze vergelijking valt iets gunstiger uit voor je eigen contract. De app zette deze beurten juist in de goedkope uren van dat contract.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'De tijden zijn die van de klok thuis.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'De voorwaarden of de privacyverklaring zijn veranderd. Ze staan bij $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Deel je goedkope uren (bijvoorbeeld om te printen)";
  @override
  String get koelkastTitel =>
      "Goedkope uren voor de komende 7 dagen";
  @override
  String get koelkastVoet =>
      "De vaste uren van je stroomcontract. Via SunMoment.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "De uurprijzen van vandaag zijn er niet. Controleer je internet en probeer het opnieuw.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Kies eerst je land.";
  @override
  String get adStekkerTelt =>
      "Ook stekkerpanelen tellen.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "Voor het weer van jouw plek. Geen adres, geen GPS: een plaats in de buurt is genoeg.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Zet je een apparaat aan? Tik dan op „$timer” of „$aan”. Dan telt het hier mee.';
  @override
  String get dagenWeerLanger =>
      'De dagen worden alweer langer.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Dit getal hoort bij je panelen van eerst en telt nu niet mee. Weet je wat de panelen van nu in een jaar leverden? Vul dat dan in.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "Ook eerdere beurten tellen met je prijzen van nu. Veranderen je prijzen, dan verandert dit bedrag mee.";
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
      'Wacht met je apparaten tot ${isTomorrow ? 'morgen' : weekdagLang(weekday)}. '
      'Dan is er meer zon, rond $venster '
      '(${onzeker ? 'nog onzeker' : 'schatting'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      '${isToday ? 'De komende dagen' : 'Na morgen'} wordt het waarschijnlijk '
      'niet duidelijk zonniger. Moet het toch? Dan is ${isToday ? 'vandaag' : 'morgen'} '
      'rond $venster je beste kans (deels eigen zon).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Wacht tot ${weekdagLang(weekday)}${onzeker ? ' (nog onzeker)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'Beste dag voor je apparaten: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'Opslaan lukte niet. Is je telefoon vol? Maak wat ruimte vrij en probeer het opnieuw.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => 'van $van tot $tot';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Dank je. De voorspelling blijft zoals hij is.";
  @override
  String get terugbetaaldBewaard => "Je instellingen en je logboek blijven bewaard.";
  @override
  String allesWissenBewaar(String knop) =>
      "Dit kun je niet ongedaan maken. Wil je je gegevens bewaren? Tik dan eerst op „$knop”.";
  @override
  String allesWissenHuizen(String namen) =>
      "Ook je andere huizen gaan weg: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Deze telefoon gaat ook uit je huishouden. Je huisgenoten houden hun eigen gegevens.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Wil je meldingen blijven krijgen? Tik hierop of open de app. Anders stoppen de meldingen vanzelf.";
  @override
  String get laatsteVoorStilLente =>
      "Daarna krijg je hooguit nog één melding, als de zon in het voorjaar terug is.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Je batterijen zijn ${percent(a)} en ${percent(b)} vol.";
  @override
  String get kanaalLopend =>
      "Lopende beurten";
  @override
  String get kanaalLopendUitleg =>
      "Wanneer een apparaat klaar is, zolang het draait";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam klaar rond $tijd";
  @override
  String get snelWanneerKort =>
      "Wanneer?";
  @override
  String get snelWanneerLang =>
      "Wasmachine: wanneer aan?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Instellingen → Batterij → Opstarten van apps → SunMoment → zet „Automatisch beheren” uit en zet alle schakelaars aan.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Instellingen → Apps → SunMoment → Batterijgebruik van app → kies „Onbeperkt”.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Instellingen → Batterij → Instellingen voor energiebesparing → Batterijbeheer voor apps → SunMoment → zet „Achtergrondactiviteit toestaan” aan.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Houd het icoon van SunMoment ingedrukt → App-info → Batterij → Batterijoptimalisatie → kies „Niet geoptimaliseerd”.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Wat je wel kunt doen";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Vergelijk je prijs met een aanbod met goedkope uren. Met je eigen getallen.";
  @override
  String get eenPrijsTipsUitleg =>
      "Zo gebruik je minder stroom. Met de bron erbij.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Een proef. Je instellingen blijven zoals ze zijn.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "De app kan dit bestand niet lezen. Kies een bestand dat SunMoment maakte (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Zondag: beste wasdag van de week";
  @override
  String get weekKeuzeUitleg =>
      "Eén melding op zondagavond, alleen als één dag duidelijk zonniger is.";
  @override
  String get kanaalOverzicht =>
      "Overzichten";
  @override
  String get kanaalOverzichtUitleg =>
      "Zondagavond: de beste wasdag van de week. Op de 1e van de maand: je vorige maand op eigen zon.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Gisteren: verwacht $verwacht, echt $echt.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Gisteren verwachtte de app $verwacht. Wat je panelen echt leverden, weet de app niet.";
  @override
  String get recordSindsBegin =>
      "Naar verwachting de zonnigste dag sinds je de app gebruikt.";
  @override
  String recordSinds(String datum) =>
      "Naar verwachting de zonnigste dag sinds ${datumEind(datum)}";
  @override
  String get prijsMeldingSchakelaar =>
      "Melding bij een lage prijs";
  @override
  String get prijsMeldingUitleg =>
      "Hooguit één melding per dag, alleen overdag.";
  @override
  String get prijsMeldingNegatief =>
      "Negatieve beursprijs";
  @override
  String prijsMeldingOnder(String grens) =>
      "Jouw prijs onder $grens";
  @override
  String get prijsMeldingEigenPrijs =>
      "Vul je eigen prijs per kWh in, dan kun je ook een eigen grens kiezen.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Negatieve beursprijs: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Wat jij dan betaalt, hangt af van je contract.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Lage prijs: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Jouw prijs is dan lager dan $grens per kWh, inclusief belasting en opslag.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "Je telefoon kon de sleutel voor je meter even niet bewaren. Probeer het zo nog eens.";
  @override
  String get nietBewaard =>
      "Je telefoon kon dit even niet bewaren. Probeer het zo nog eens.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Je batterij krijgt vandaag bijna geen zon.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Gelukt: je panelen leveren nu $kw\u00A0kW.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Controle: kloppen de regels in de app nog? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Controle: welke merken voor koppelen staan tijdelijk uit? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Regels waar je woont";
  @override
  String get regelsUitleg =>
      "Deze regels gelden voor jouw plek. Bij elke regel zie je de bron en wanneer we die nakeken.";
  @override
  String get regelsGeen =>
      "Voor jouw plek heeft de app geen eigen regels. Hij rekent met wat je zelf invult.";
  @override
  String get regelsVerouderd =>
      "Een paar regels voor jouw plek zijn lang niet nagekeken. Ze staan er weer na een update van de app.";
  @override
  String get regelBesparing =>
      "Wat een kWh eigen zon je bespaart";
  @override
  String get regelRegeling =>
      "Regeling voor teruglevering";
  @override
  String get regelOudeRegeling =>
      "Oude regeling voor teruglevering";
  @override
  String get regelPiek =>
      "Nettarief op je hoogste verbruik";
  @override
  String get regelSpitsuren =>
      "Drukke uren op het net";
  @override
  String get regelStekker =>
      "Stekkerpanelen";
  @override
  String get regelFeestdagen =>
      "Feestdagen met goedkope uren";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "De lijst van dit jaar is er nog niet. Tot dan telt de app een feestdag als gewone werkdag.";
  @override
  String regelTarief(String naam) =>
      "Tarief $naam";
  @override
  String regelNagekeken(String datum) =>
      "Nagekeken op $datum";
  @override
  String get regelStatusGeldt =>
      'Geldt nu';
  @override
  String get regelStatusBesloten =>
      'Besloten, geldt nog niet';
  @override
  String regelVanaf(String datum) =>
      "Geldt vanaf $datum";
  @override
  String get regelKloptNiet =>
      "Klopt dit niet?";
  @override
  String regelFeedback(String id) =>
      "Regel $id klopt niet.\nWat is er anders?\nWeet je de officiële bron? Zet de link hier:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "Gemeten door je meter, in de voorgestelde uren: $kwh van je eigen zon.";
  @override
  String get gemetenAlleenOpen =>
      "Alleen gemeten terwijl Vandaag openstond. De schatting hierboven telt alle uren.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Al een week weinig zon. Komt er een zonnige dag, dan zie je die hier.";
  @override
  String stekkerMinderDan(int watts) =>
      "Hier moet je set samen minder dan $watts watt leveren.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "Je telefoon kon de sleutel voor je meter even niet lezen. Probeer het zo nog eens: de koppeling blijft gewoon staan.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "In jouw land mag dit niet met een stekker in het stopcontact. Alleen een erkende installateur mag de panelen vast aansluiten.";
  @override
  String get stekkerRegelsOnbekend =>
      "De regels voor balkonsets in jouw land kennen we niet. Hoeveel watt mag en of je de set zelf in het stopcontact mag steken, verschilt per land. Kijk de regels daar na voordat je hem aansluit.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Staat er een wachtwoord op je Shelly? Dan kan de app hem nu niet uitlezen. Laat het wachtwoord aan.";
  @override
  String get koppelStapHuawei =>
      "Vraag je installateur om Modbus TCP aan te zetten in je Huawei-dongle of -omvormer. De app leest alleen.";
  @override
  String get koppelStapSungrow =>
      "Vraag je installateur om Modbus TCP aan te zetten in je Sungrow WiNet-S, of gebruik de LAN-poort van de omvormer. Typ hier het IP-adres.";
  @override
  String get koppelStapOpenDtu =>
      "Laat lezen zonder wachtwoord aanstaan bij de beveiliging van OpenDTU.";
  @override
  String get koppelStapApsystems =>
      "Zet de lokale modus aan in de AP EasyPower-app. De app leest via poort 8050.";
  @override
  String get koppelStapMarstek =>
      "Zet de Open API aan in de Marstek-app. Lukt dat niet, vraag het dan aan Marstek-support. Typ hier het IP-adres van je batterij.";
  @override
  String get koppelStapHomey =>
      "Zet de lokale API aan bij de instellingen van je Energy Dongle in de Homey-app. Daar staat ook het IP-adres. De app leest alleen een meter zonder versleuteling, zoals in Nederland en België.";
  @override
  String get koppelStapSparky =>
      "De lokale API staat aan vanaf firmware 95 (Flint: 105). Nakijken kan in de Chargee-app: Profile → My House → Local API. De app leest alleen een meter zonder versleuteling, zoals in Nederland en België.";
  @override
  String get koppelStapSmartGateways =>
      "Verbind de gateway met je wifi zoals de handleiding van Smart Gateways zegt. Typ hier het IP-adres van de gateway; je vindt het in je router. De app leest poort 82.";
  @override
  String get koppelStapEcoTracker =>
      "Typ hier het IP-adres van je EcoTracker; je vindt het in je router. Geen verbinding? Kijk in de everHome-app of Lokaler HTTP-Server aanstaat.";
  @override
  String get aqKoppelStapAdres =>
      "Typ hier het IP-adres van dit apparaat; je vindt het in je router. De app leest alleen.";
  @override
  String get aqKoppelStapGoEController =>
      "Zet in de go-e-app de lokale HTTP-API v2 van je Controller aan. Typ hier het IP-adres van de Controller. De app leest alleen net en panelen.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Typ het IP-adres van je SmartEVSE. De app leest de meter die in het menu EV METER heet; staat die op Disabled, dan is er geen vermogen te lezen.";
  @override
  String aqKoppelMenu(String pad) =>
      "In het menu van de maker: $pad. In een andere taal kan het iets anders heten.";
  @override
  String get koppelStapEvcc =>
      "Typ hier het IP-adres van het apparaat waarop evcc draait; je vindt het in je router. De app leest uit evcc je thuisbatterij, je panelen en wat je laadpaal nu laadt, poort 7070. Hij stuurt niets aan. Heeft evcc een netmeter, dan leest de app ook wat die meet.";
  @override
  String get koppelStapIammeter =>
      "Verbind je IAMMETER met je wifi. Typ hier het IP-adres; je vindt het in je router. De app leest alleen het vermogen, zonder de cloud van IAMMETER.";
  @override
  String get koppelStapIotawatt =>
      "Noem in IoTaWatt de reeks voor je aansluiting Grid en die voor je panelen Solar. Zet bij Grid „Allow negative values” aan, zodat de app ziet wanneer je teruglevert. Staat er een wachtwoord op je IoTaWatt? Dan kan de app hem nu niet uitlezen. Laat het wachtwoord aan.";
  @override
  String get koppelStapEchonet =>
      "Typ hier het IP-adres van je HEMS-controller, thuisbatterij of omvormer; je vindt het in je router. De app vraagt via ECHONET Lite wat je panelen, thuisbatterij en meter nu doen. Hij stuurt niets aan.";
  @override
  String get koppelStapAmsReader =>
      "Geef je AMS reader een vast adres in je router en typ dat IP-adres hier. De app leest het vermogen uit de lezer zelf, zonder cloud. Een wachtwoord op de lezer mag aan blijven.";
  @override
  String get koppelShellyKanalen =>
      "Alle kanalen optellen";
  @override
  String get koppelShellyKanalenHulp =>
      "Je Shelly heeft meer dan één kanaal. Meten die samen je hele huis? Zet dit dan aan. Meet een kanaal alleen je panelen of één apparaat? Laat dit dan uit.";
  @override
  String get koppelTekenOm =>
      "Plus en min omdraaien";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "Een aankoop hoort bij je Apple-account. Een huisgenoot met een eigen account koopt zelf.";
  @override
  String get koopAccountGoogle =>
      "Een aankoop hoort bij je Google-account. Een huisgenoot met een eigen account koopt zelf.";
  @override
  String get geldTerugIos =>
      "Niet tevreden? Je kunt je geld terugvragen bij Apple: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Proef nog niet gestart · open SunMoment';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Koppel je meter of omvormer (testfase)';
  @override
  String get koppelProefUitleg =>
      'Nieuw: de app leest alleen mee in je eigen wifi. Een testverslag helpt ons.';
  @override
  String get koppelStuurVerslag =>
      'Stuur testverslag';
  @override
  String get koppelVerslagVraag =>
      'Gelukt. Wil je ons helpen? Stuur het korte testverslag. Er staat geen adres of serienummer in.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (geschat)';
  @override
  String get heleDagUren => 'de hele dag';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Je stroom is goedkoper op vaste uren. Zonder de app draait een machine vaak in die goedkope uren. Daarom staat hier geen bedrag. Vul bij $instellingen → $stroomEnPrijs de prijzen per kWh van je uren in; dan rekent de app het bedrag uit.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Panelen onder sneeuw";
  @override
  String get sneeuwUitleg =>
      "Vandaag rekent de app niet op zon. Deze dag gebruikt de app niet om te leren hoeveel je panelen opleveren.";
  @override
  String get sneeuwGezet =>
      "Panelen onder sneeuw: vandaag rekent de app niet op de zon.";
  @override
  String get buurDelen => "Vertel het een buur met panelen";
  @override
  String get buurTekst =>
      "SunMoment zegt wanneer je wasmachine en vaatwasser het best op je eigen zonnestroom draaien.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Nu $kw\u00A0kW over.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Vorige week: $n keer op je eigen zon.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Meter";
  @override
  String get koppelGroepOmvormer =>
      "Omvormer";
  @override
  String get koppelGroepBatterij =>
      "Batterij";
  @override
  String get koppelBatterijViaOmvormer =>
      "Zit je batterij aan je omvormer vast (bijvoorbeeld BYD)? Koppel dan de omvormer. Die laat ook de batterij zien.";
  @override
  String get koppelIpNakijken =>
      "Kijk ook of het IP-adres klopt. Je vindt het in je router of in de app van het apparaat.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Antwoordt niet, terwijl je andere apparaat wel antwoordt. Staat het aan, of gaf je router het een ander IP-adres?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Let op: volgens zijn eigen klok is deze meting van $tijd. Krijgt het apparaat nog gegevens, en staat zijn klok goed?";
  @override
  String get koppelPoortDicht =>
      "Het apparaat is er, maar laat de app niet binnen. De koppeling staat waarschijnlijk nog uit.";
  @override
  String get koppelNacht =>
      "Het is nu donker. Sommige omvormers slapen dan en geven geen antwoord. Probeer het overdag nog eens.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Voor een P1-meter met de nieuwe API (v2). Tik op Test. Druk daarna op de knop van je P1-meter als de app dat vraagt.";
  @override
  String get koppelDrukKnop =>
      "Druk nu kort op de knop van je P1-meter. De app wacht even.";
  @override
  String get koppelKnopTeLaat =>
      "De app zag geen druk op de knop. Tik nog eens op Test.";
  @override
  String get koppelCertFout =>
      "Dit apparaat kan niet bewijzen dat het een echte HomeWizard-meter is. Daarom maakt de app er geen verbinding mee.";
  @override
  String get koppelSleutelWeg =>
      "De app mag je meter niet meer lezen. Tik op Test en druk weer op de knop.";
  @override
  String get koppelStapKostal =>
      "Vraag je installateur om Modbus/SunSpec (TCP) aan te zetten in je KOSTAL-omvormer. Typ hier het IP-adres.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Meer over kopen";
  @override
  String get liveMinderZon =>
      "Je panelen geven nu minder dan verwacht.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Je omvormer meldt een storing. Kijk in zijn eigen app of bel je installateur.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Wat zou een thuisbatterij doen?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Met een batterij van $size\u00A0kWh: ongeveer ${oneOrRange(low, high)}\u00A0kWh per dag uit de batterij voor je huis, op de komende $n dagen.";
  @override
  String get batterijCheckGeen =>
      "Op de komende dagen blijft er te weinig zon over om een batterij te laden.";
  @override
  String get batterijCheckUitleg =>
      "Een schatting met de weersverwachting en het verbruik waar de app mee rekent (90% bruikbaar, 89% rendement). Geen koopadvies, en niets over terugverdientijd.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Uit kilometers";
  @override
  String get autoKmVeld =>
      "Kilometers tussen twee laadbeurten";
  @override
  String get autoVerbruikVeld =>
      "Verbruik van je auto (kWh per 100\u00A0km, staat in het scherm van je auto)";
  @override
  String get autoTweeAutos =>
      "Twee auto's aan één lader? Tel wat ze samen laden bij elkaar op.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Zo ziet een dag eruit (voorbeeld)";
  @override
  String get voorbeeldLabel =>
      "Voorbeeld, niet jouw huis";
  @override
  String voorbeeldDag(String from, String to) =>
      "Een zonnige dag. Het beste moment voor je apparaten is tussen $from en $to.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: zet hem aan om $at";
  @override
  String get voorbeeldUitleg =>
      "Zo ziet Vandaag eruit. Na het instellen rekent de app met jouw plaats, panelen en apparaten. Bedragen zie je pas met je eigen gegevens.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Slimme stekker (Shelly)";
  @override
  String get stekkerUitleg =>
      "Zet een apparaat aan met een Shelly-stekker in je eigen wifi. Alleen als jij op de knop drukt, nooit vanzelf. Niet voor de droger. Laat een apparaat alleen draaien als dat veilig kan. Werkt alleen met een apparaat dat na een stroomonderbreking zelf verdergaat met het programma dat je al hebt gekozen. Probeer dat eerst.";
  @override
  String stekkerAdres(String name) =>
      "Adres van de stekker voor $name";
  @override
  String get stekkerKnop =>
      "Aan via stekker";
  @override
  String get stekkerFout =>
      "De stekker reageerde niet. Zet het apparaat zelf aan.";
  @override
  String get stekkerWachtwoord =>
      "Wachtwoord van de stekker (alleen als je er een hebt ingesteld)";
  @override
  String get stekkerFoutWachtwoord =>
      "De stekker vraagt een wachtwoord, of het wachtwoord klopt niet. Zet het apparaat zelf aan.";
  @override
  String get stekkerFoutGeweigerd =>
      "De stekker weigert aan te gaan: hij heeft zichzelf beveiligd (te veel vermogen, te warm of een spanningsfout). Het apparaat staat niet aan.";
  @override
  String stekkerTimer(int minutes) =>
      "De stekker staat aan, maar gaat over $minutes min vanzelf uit door een timer op de stekker. Duurt je programma langer, zet die timer dan uit in de app van Shelly.";
  @override
  String get stekkerFoutHttps =>
      "Deze stekker praat alleen beveiligd (HTTPS, zoals nieuwe Shelly's). Dat kan de app op iPhone en iPad nog niet. Zet het apparaat zelf aan.";
  @override
  String get stekkerFoutAnder =>
      "Op dit adres antwoordt een ander apparaat dan eerst. Er is niets aangezet. Is het je nieuwe stekker, vul het adres dan opnieuw in.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Andere SunSpec-omvormer";
  @override
  String get koppelStapSma =>
      "Vraag je installateur om Modbus aan te zetten in je SMA-omvormer. Daarna leest de app zonder wachtwoord. Typ hier het IP-adres.";
  @override
  String get koppelStapSolarEdge =>
      "Vraag je installateur om Modbus TCP aan te zetten in je SolarEdge-omvormer; dat werkt alleen via een netwerkkabel. Er kan maar één apparaat tegelijk verbinden. De app probeert zelf poort 1502 en 502.";
  @override
  String get koppelStapSunSpec =>
      "Vraag je installateur om Modbus TCP (SunSpec) aan te zetten. Zeg erbij: de app leest alleen.";
  @override
  String get koppelStapVictron =>
      "Op het scherm van je Victron GX: Settings → Integrations → Modbus TCP Server → aan. Kies alleen lezen als je dat kunt kiezen.";
  @override
  String get koppelStapZendure =>
      "Voeg in de Zendure-app HEMS toe en sluit dat weer af. Daarmee gaat de lokale API aan.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Gelukt: je batterij is nu ${percent(pct)} vol.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Je batterij is rond $tijd vol; zet je apparaten daarna aan.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Koppel je meter of omvormer";
  @override
  String get koppelIntro =>
      "Staat er een slimme meter of omvormer in je wifi? Dan laat de app zien wat je nu echt opwekt. Alleen lezen, alleen thuis.";
  @override
  String get koppelZoeken =>
      "Zoeken naar meters die zich in je wifi melden…";
  @override
  String get koppelZoekOpnieuw =>
      "Zoek opnieuw";
  @override
  String get koppelNietsGevonden =>
      "Geen meter gevonden die zich in je wifi meldt. De meeste merken doen dat niet: kies hieronder je merk.";
  @override
  String get koppelKiesMerk =>
      "Of kies je merk";
  @override
  String get koppelIpAdres =>
      "IP-adres";
  @override
  String get koppelIpHulp =>
      "Dat staat in de app van je router of op het schermpje van het apparaat. Het ziet eruit als 192.168.1.23.";
  @override
  String get koppelTest =>
      "Test";
  @override
  String get koppelBewaar =>
      "Opslaan";
  @override
  String get koppelOntkoppel =>
      "Ontkoppel";
  @override
  String koppelLaatstGezien(String tijd) =>
      "laatst gezien $tijd";
  @override
  String get koppelNogNietGezien =>
      "nog niet gezien";
  @override
  String koppelGeluktTerug(String kw) =>
      "Gelukt: je meter zegt dat je nu $kw\u00A0kW teruglevert.";
  @override
  String get koppelStapHomeAssistant =>
      "Maak in Home Assistant bij je profiel → Beveiliging een token voor lange tijd en plak het hieronder. Typ het IP-adres van je Home Assistant (poort 8123). De app leest net, panelen en batterij zoals je energiedashboard ze kent. Maak er het liefst een aparte gebruiker zonder beheerrechten voor.";
  @override
  String get koppelStapYouless =>
      "Typ het IP-adres van je YouLess; je vindt het in je router. De app leest het vermogen uit de YouLess zelf, zonder cloud. Staat er een wachtwoord op? Dan kan de app hem niet uitlezen, want de app logt niet in. Laat het wachtwoord aan.";
  @override
  String get koppelStapEsphome =>
      "Typ het IP-adres van je SlimmeLezer of andere ESPHome-P1-lezer. De webserver van ESPHome moet aan staan; bij de SlimmeLezer staat hij standaard aan. De app leest alleen het vermogen.";
  @override
  String get koppelStapPowerfox =>
      "Typ het IP-adres van je poweropti en hieronder de apparaat-ID van het label. De lokale koppeling werkt alleen met de betaalde powerfox PRO-dienst en firmware v2.02.07 of nieuwer.";
  @override
  String get koppelStapWattwaechter =>
      "Typ het IP-adres van je WattWächter. Heb je de API-beveiliging aangezet? Plak dan hieronder het leestoken uit Einstellungen → API-Sicherheit. Geeft hij geen vermogen, ontgrendel dan eerst de pincode van je meter.";
  @override
  String get koppelStapSmaMeter =>
      "Typ het IP-adres van je SMA Energy Meter of Sunny Home Manager. De meter zendt zijn metingen zelf uit in je netwerk; je router moet multicast doorlaten.";
  @override
  String get koppelStapFritz =>
      "Typ het IP-adres van je FRITZ!Box (meestal 192.168.178.1) en een FRITZ!Box-gebruiker met het recht Smart Home; maak er het liefst een aparte gebruiker voor. De app leest alleen wat je FRITZ!Smart Energy 250 meet.";
  @override
  String get koppelStapTasmota =>
      "Typ het IP-adres van je Tasmota-apparaat. Bij een stekker laat je Meetwaarde leeg. Bij een IR-lezer op je meter typ je de naam uit je script, bijvoorbeeld SML.Power_curr. Staat er een webwachtwoord op, vul dat dan in.";
  @override
  String get koppelStapGoodwe =>
      "Zet Modbus TCP aan in de SEMS+-app; je omvormer moet daarvoor online zijn. Lukt dat niet, vraag het dan aan je installateur. Typ hier het IP-adres van je omvormer. De app leest alleen.";
  @override
  String get koppelStapAnker =>
      "Zet in de Anker-app bij de instellingen voor derden (Three-Party Control) Modbus TCP aan. Typ hier het IP-adres van je Solarbank of Smart Meter. Werkt met Solarbank Max, XE en 4 E5000 Pro, niet met Solarbank 1, 2 of 3.";
  @override
  String get koppelStapPeblar =>
      "Maak op de webpagina van je Peblar bij de geavanceerde instellingen een token voor de lokale API en plak het hieronder. Typ hier het IP-adres van de laadpaal. Firmware 1.6 of nieuwer.";
  @override
  String get koppelStapGoE =>
      "Zet in de go-e-app de lokale HTTP-API v2 aan. Typ hier het IP-adres van je laadpaal. De app leest alleen of de auto laadt en hoe snel.";
  @override
  String get koppelStapNrgkick =>
      "Zet in de NRGkick-app de lokale API aan. Typ hier het IP-adres. Heb je voor de API een gebruikersnaam en wachtwoord ingesteld, vul die dan in.";
  @override
  String get koppelStapKebaP30 =>
      "Vraag je installateur om de UDP-koppeling aan te zetten met dipschakelaar DSW1.3 in de laadpaal. Typ hier het IP-adres. Gebruik niet tegelijk Modbus.";
  @override
  String get koppelStapKebaP40 =>
      "Zet in de KEBA eMobility-app Modbus TCP aan. Typ hier het IP-adres van je laadpaal. Gebruik niet tegelijk de UDP-koppeling.";
  @override
  String get koppelStapCfos =>
      "Typ het IP-adres van je cFos Power Brain. Staat er een wachtwoord op de webpagina, vul dan gebruiker en wachtwoord in.";
  @override
  String get koppelStapWarp =>
      "Typ het IP-adres van je WARP-laadpaal. De app leest de ingebouwde meter; een WARP zonder meter geeft geen vermogen.";
  @override
  String get koppelStapSessy =>
      "Typ het IP-adres van je Sessy en de gebruikersnaam en het wachtwoord die op de dongle staan. De app leest de lading en het vermogen van de batterij.";
  @override
  String get koppelStapSessyP1 =>
      "Typ het IP-adres van je Sessy P1-dongle en de gebruikersnaam en het wachtwoord die op de dongle staan. De app leest wat je van het net haalt en teruglevert.";
  @override
  String get koppelStapFenecon =>
      "Typ het IP-adres van je FEMS. De leeskoppeling hoort bij FEMS. Heb je het gastwachtwoord veranderd? Vul dan het nieuwe hieronder in.";
  @override
  String get koppelStapIndevolt =>
      "Zet in de Indevolt-app de lokale koppeling (HTTP) aan. Typ hier het IP-adres van je batterij.";
  @override
  String get koppelStapEcoflow =>
      "Zet Modbus TCP aan voor je EcoFlow STREAM, zoals EcoFlow het beschrijft. Typ hier het IP-adres van de hoofdunit van je systeem. De app leest alleen.";
  @override
  String get koppelStapBluetti =>
      "Zet Modbus TCP aan op de webpagina van je BLUETTI. Typ hier het IP-adres. De app leest alleen.";
  @override
  String get koppelStapBluettiMeter =>
      "Zet Modbus TCP aan op de webpagina van je BLUETTI S Meter. Typ hier het IP-adres. De app leest alleen.";
  @override
  String get koppelStapHomevolt =>
      "Vraag Tibber-support om de lokale koppeling van je Homevolt aan te zetten. Typ daarna hier het IP-adres en het wachtwoord van de webpagina van je Homevolt.";
  @override
  String get koppelWaaromInstallateur =>
      "Waarom via je installateur?";
  @override
  String get koppelWaaromZo =>
      "Waarom is dit nodig?";
  @override
  String get koppelWaaromSma =>
      "Modbus staat bij SMA standaard uit. Aanzetten kan alleen met een installateurslogin, in hetzelfde menu als de netinstellingen; die beveiligt SMA extra met de Grid Guard-code. Daarom doet je installateur dit. Daarna leest de app zonder wachtwoord.";
  @override
  String get koppelWaaromKostal =>
      "Modbus/SunSpec staat in de uitgebreide instellingen van je KOSTAL. Die zijn niet open voor de eigenaar: inloggen als installateur vraagt de servicecode van de installateur. Daarna leest de app zonder wachtwoord.";
  @override
  String get koppelWaaromSolarEdge =>
      "Modbus TCP staat standaard uit. Het gaat aan in SolarEdge Go, de app voor installateurs, in het menu waarmee de omvormer in bedrijf wordt gesteld. Daarom vraag je het je installateur.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Goed om te weten: een SolarEdge-omvormer laat maar één Modbus-verbinding tegelijk toe, en alleen via een netwerkkabel. Gebruikt een thuisbatterij, energiemanager, evcc of een andere app die verbinding al, dan kan maar één van de twee verbinden: de app of dat systeem. De app zegt dan dat de omvormer niet bereikbaar is. Koppel in dat geval liever dat systeem (de app leest ook evcc en Home Assistant) of een losse meter, zoals een P1-meter of Shelly.";
  @override
  String get koppelWaaromSungrow =>
      "Poort 502 voor Modbus TCP staat op de WiNet-S standaard uit, en Sungrow raadt aan alleen aan te zetten wat nodig is. Sungrow zegt niet of je dit als eigenaar zelf mag doen; je installateur kan het wel.";
  @override
  String get koppelWaaromGoodwe =>
      "Modbus TCP gaat aan in de SEMS+-app. GoodWe zegt niet of dat met een gewoon eigenaarsaccount kan. Lukt het jou niet, dan kan je installateur het. De app leest alleen.";
  @override
  String get koppelWaaromKebaP30 =>
      "De dipschakelaar zit binnen in de laadpaal. Om erbij te komen moet de behuizing open, en daarachter staat netspanning. Dat is werk voor een installateur: maak de laadpaal niet zelf open.";
  @override
  String get koppelWaaromHomevolt =>
      "De lokale koppeling van de Homevolt staat standaard uit. Alleen Tibber-support kan hem aanzetten; zij kijken eerst of het bij jouw batterij kan. Daarna stel je zelf een wachtwoord in voor de webpagina van je Homevolt.";
  @override
  String get koppelWaaromPowerfox =>
      "powerfox zet de lokale koppeling van de poweropti alleen open met de betaalde PRO-dienst. Zonder PRO kan de app je poweropti niet lezen, ook niet met de juiste apparaat-ID.";
  @override
  String get koppelWaaromHomeAssistant =>
      "De app leest alleen. Met een token van een aparte gebruiker zonder beheerrechten krijgt de app niet meer toegang dan nodig. Wil je stoppen, verwijder dan dat token of die gebruiker in Home Assistant.";
  @override
  String get koppelGroepMeterUitleg =>
      "Zo weet de app wat je nu teruglevert of van het net haalt.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Zo weet de app wat je panelen nu opwekken.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Zo weet de app hoe vol je batterij is.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Zo weet de app of je auto nu laadt.";
  @override
  String get koppelZoekMerk =>
      "Zoek je merk";
  @override
  String get koppelZoekGeen =>
      "Geen merk gevonden.";
  @override
  String get koppelZoekViaHub =>
      "Staat je merk er niet bij? Gebruik je evcc of Home Assistant, koppel die dan: ze lezen veel andere merken.";
  @override
  String get koppelGHomeWizardVraag =>
      "Heb je een HomeWizard-meter of Energy Socket?";
  @override
  String get koppelGHomeWizardUitleg =>
      "De app kan HomeWizard-apparaten niet rechtstreeks uitlezen. Lees je je HomeWizard al uit in je eigen Home Assistant of evcc? Koppel die dan: de app leest je meter daar.";
  @override
  String get koppelGHomeWizardAndere =>
      "Of koppel een andere P1-lezer die de app wel kent:";
  @override
  String get koppelKlaarToken =>
      "Houd klaar: het IP-adres en een token.";
  @override
  String get koppelKlaarWachtwoord =>
      "Houd klaar: het IP-adres en het wachtwoord.";
  @override
  String get koppelKlaarLogin =>
      "Houd klaar: het IP-adres, de gebruikersnaam en het wachtwoord.";
  @override
  String get koppelKlaarApparaatId =>
      "Houd klaar: het IP-adres en de apparaat-ID van het label.";
  @override
  String get koppelVraagModbusAan =>
      "Vraag je installateur of Modbus TCP aan staat.";
  @override
  String get koppelSolarEdgeBezet =>
      "Gebruikt een ander systeem de Modbus-verbinding al? Je SolarEdge laat er maar één tegelijk toe, en alleen via een netwerkkabel.";
  @override
  String get koppelStapKostalKsem =>
      "Zet in de webpagina van je KOSTAL Smart Energy Meter bij Modbus „TCP Slave” aan en sla de instellingen op. Lukt dat niet, vraag het dan aan je installateur. Typ hier het IP-adres van je KSEM. De app leest alleen. Laat de versleuteling (TLS) van Modbus uit; de app leest via poort 502.";
  @override
  String get koppelStapNeurio =>
      "Typ het IP-adres van je Neurio-sensor of Generac PWRview; je vindt het in je router. De app leest de sensor in je eigen netwerk, zonder account.";
  @override
  String get koppelStapSolakon =>
      "Je Solakon ONE moet in je netwerk zitten, met Modbus TCP aan. Typ hier het IP-adres; je vindt het in je router. Het net ziet de app alleen als er een meter van Solakon is aangesloten. De app leest alleen.";
  @override
  String get koppelStapSunEnergyXt =>
      "Zet in de SunEnergyXT-app de lokale modus van je batterij aan. Typ hier het IP-adres van je batterij; je vindt het in de SunEnergyXT-app. De app luistert alleen en stuurt niets naar de batterij. Een test kan tot 11 seconden duren. Zolang de lokale modus aan staat, kan de SunEnergyXT-app de batterij niet bedienen en zijn strategiewijzigingen via de cloud geblokkeerd. Zet de lokale modus weer uit om dat terug te draaien.";
  @override
  String get koppelLoginFout =>
      "Het apparaat accepteert het wachtwoord of de token niet. Kijk het na, typ het opnieuw en tik op Test.";
  @override
  String get koppelFritzGeblokkeerd =>
      "Je FRITZ!Box blokkeert inloggen een tijdje na een verkeerd wachtwoord. Wacht een paar minuten, kijk het wachtwoord na en tik op Test.";
  @override
  String get koppelFritzStrooilicht =>
      "De FRITZ!Smart Energy 250 ziet strooilicht. Kijk of hij recht en stevig op de optische poort van je meter zit.";
  @override
  String get koppelFritzGeenWaarden =>
      "De FRITZ!Smart Energy 250 krijgt nu geen waarden van je meter. Zit hij op de optische poort van de meter? Probeer het over een minuut opnieuw.";
  @override
  String get koppelSolakonMeter =>
      "Solakon-meter of stroomtang aangesloten";
  @override
  String get koppelStekkerVraag =>
      "Wat zit er achter deze stekker? De app gebruikt een stekker alleen voor balkonpanelen, nooit als je netaansluiting.";
  @override
  String get koppelStekkerBalkon =>
      "Balkonpanelen";
  @override
  String get koppelStekkerAnders =>
      "Iets anders";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Goed om te weten: zolang de lokale modus aan staat, kun je de batterij niet meer bedienen met de SunEnergyXT-app. Zet je de lokale modus weer uit, dan kan dat weer, maar dan kan deze app de batterij niet meer lezen.";
  @override
  String get koppelStapMennekes =>
      "Vraag je installateur om in je laadpaal de Modbus TCP-server voor energiemanagementsystemen aan te zetten. Typ hier het IP-adres van je laadpaal. Werkt met de AMTRON 4You 500 en 4Business 700. De app leest alleen.";
  @override
  String get koppelWaaromMennekes =>
      "Volgens de korte handleiding van MENNEKES mag alleen een elektricien de Modbus TCP-server in de laadpaal aanzetten. Daarom vraag je het aan je installateur.";
  @override
  String get koppelStapSolarAssistant =>
      "SolarAssistant heeft voor de lokale API een lokaal wachtwoord nodig: stel dat in onder „Configuration → Configure local access”. Typ hier het IP-adres van je SolarAssistant en plak hieronder een token van je SolarAssistant. De app leest alleen.";
  @override
  String get koppelStapSunStrong =>
      "Typ hier het IP-adres van je PVS5 of PVS6; je vindt het in je router. Typ hieronder het serienummer van je PVS; het staat in de SunStrong Connect-app of op het label. Nodig: firmware 2025.06 of nieuwer op een PVS6, 2025.11 of nieuwer op een PVS5. De app leest alleen.";
  @override
  String get koppelWaaromSunStrong =>
      "SunStrong maakt het wachtwoord van de lokale API van je PVS uit het serienummer. De app rekent het zelf uit het serienummer uit en laat het nooit zien. Alleen dat wachtwoord blijft op deze telefoon, in de beveiligde opslag; het serienummer niet.";
  @override
  String get koppelStapBosch =>
      "Werkt met de K 40 RF (MX400) van Bosch, Buderus en IVT, firmware 15.00.01 of nieuwer. Typ hier het IP-adres van de gateway; je vindt het in je router. Typ hieronder Login en Pass van het label op de gateway. Druk tegelijk 1 seconde op de knoppen WLAN en Wireless van de gateway (de lampjes knipperen blauw) en tik binnen 5 minuten op Test. De app leest alleen.";
  @override
  String get koppelWaaromBosch =>
      "Bosch vraagt één keer om Login en Pass van het label en een druk op de knoppen: zo laat je zien dat je bij de gateway kunt. De app gebruikt het wachtwoord van het label één keer om een token te krijgen en bewaart het niet. Alleen het token blijft op deze telefoon, in de beveiligde opslag.";
  @override
  String get koppelKlaarSerienummer =>
      "Houd klaar: het IP-adres en het serienummer van je PVS.";
  @override
  String get koppelKlaarLabel =>
      "Houd klaar: het IP-adres en Login en Pass van het label op de gateway. Je drukt ook op twee knoppen van de gateway.";
  @override
  String get koppelSerienummer =>
      "Serienummer";
  @override
  String get koppelLabelLogin =>
      "Login (label)";
  @override
  String get koppelLabelPass =>
      "Pass (label)";
  @override
  String get koppelDrukKnoppen =>
      "Druk nu tegelijk 1 seconde op de knoppen WLAN en Wireless van je gateway. De app wacht even.";
  @override
  String get koppelKnoppenTeLaat =>
      "De app zag geen druk op de knoppen. Tik nog eens op Test.";
  @override
  String get koppelCertAnders =>
      "Dit apparaat toont een ander certificaat dan de eerste keer. Daarom maakt de app er geen verbinding mee. Heb je het apparaat vervangen? Ontkoppel het en koppel het opnieuw.";
  @override
  String get koppelGroepWarmtepomp =>
      "Warmtepomp";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Zo weet de app wat je warmtepomp nu verbruikt en hoe warm je boiler is.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Gelukt: je warmtepomp verbruikt nu $kw\u00A0kW.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Gelukt: het water in je boiler is nu $graden\u00A0°C.";
  @override
  String get koppelGroepCloud =>
      "Via internet, met je eigen sleutel";
  @override
  String get koppelGroepCloudUitleg =>
      "Voor merken die de app niet in je wifi kan lezen, of als dat niet lukt. Je maakt zelf een sleutel in je account bij het merk.";
  @override
  String get koppelWerktViaInternet =>
      "Werkt via internet: de app leest de server van het merk, niet het apparaat in je wifi.";
  @override
  String get koppelStapFoxEss =>
      "Log in op Fox ESS Cloud. Maak in je persoonlijke centrum, bij API-beheer, een API-sleutel. Kies hieronder de server waarop je inlogt en plak de sleutel. De app leest alleen, hooguit één keer per minuut.";
  @override
  String get koppelStapSenec =>
      "Log op developer.senec.com in met je bestaande SENEC-account. Abonneer je daar op een product; zo krijg je een abonnementssleutel. Plak die hieronder. De app leest alleen, hooguit één keer per minuut.";
  @override
  String get koppelStapVictronVrm =>
      "Lukt de koppeling met je GX in je wifi niet, of ben je niet thuis? Maak dan in VRM een access token en plak het hieronder. De app leest alleen, hooguit één keer per minuut.";
  @override
  String koppelWaaromCloud(String merk) =>
      "De gegevens gaan van de server van $merk rechtstreeks naar deze telefoon, met je eigen sleutel. Er zit geen server van ons tussen. De sleutel blijft alleen op deze telefoon, in de beveiligde opslag. Wil je stoppen? Ontkoppel hier, of verwijder de sleutel in je account bij $merk.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Houd klaar: een sleutel die je zelf maakt in je account bij $merk.";
  @override
  String get koppelCloudSleutel =>
      "Je eigen sleutel";
  @override
  String get koppelKiesInstallatie =>
      "Je hebt meer dan één installatie in VRM. Kies hieronder welke de app leest; die wordt meteen getest.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "De sleutel werkt niet (meer). Maak een nieuwe in je account bij $merk, plak die hier en tik op Test.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "$oud wordt vervangen door $nieuw. De app leest één apparaat per soort.";
  @override
  String get koppelAdresKloptNiet =>
      "Dit adres klopt niet. Het ziet eruit als 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "Je sleutel werkt, maar in je account bij $merk staat geen systeem. Maak de sleutel in het account waaraan je installatie hangt.";
  @override
  String get koppelFoxServerNakijken =>
      "Koos je hierboven de server waarop je inlogt?";
  @override
  String get koppelViaInternetKort =>
      "via internet";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "De sleutel is van deze telefoon gewist. Verwijder hem ook in je account bij $merk.";
  @override
  String get koppelOntkoppelVraag =>
      "Ontkoppelen?";
  @override
  String get koppelOntkoppelUitleg =>
      "De app stopt met lezen en wist de sleutel of het wachtwoord van deze telefoon. Je kunt later opnieuw koppelen.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "De app stopt met lezen. Je kunt later opnieuw koppelen.";
  @override
  String get koppelToonSleutel =>
      "Tekst tonen";
  @override
  String get koppelVerbergSleutel =>
      "Tekst verbergen";
  @override
  String get koppelOpslaanVraag =>
      "De test is gelukt. Wil je dit apparaat opslaan voordat je teruggaat?";
  @override
  String koppelGekoppeld(String label) =>
      "Gekoppeld: $label. De app laat nu je echte metingen zien.";
  @override
  String get koppelTestBezig =>
      "Bezig met testen…";
  @override
  String get koppelNietOpIphone =>
      "Dit merk werkt nog niet op iPhone. De app leest het hier niet uit.";
  @override
  String get koppelIntroCloud =>
      "Koppel je meter, omvormer, batterij, laadpaal of warmtepomp. Dan laat de app zien wat je nu echt opwekt en gebruikt. De app leest alleen: de meeste merken in je eigen wifi, een paar via internet met je eigen sleutel.";
  @override
  String get koppelProefUitlegCloud =>
      "Nieuw: de app leest alleen mee, in je eigen wifi of via internet met je eigen sleutel. Een testverslag helpt ons.";
  @override
  String get koppelSerienummerKort =>
      "Typ het hele serienummer van je PVS, zoals op het label.";
  @override
  String get koppelGekoppeldKort =>
      "gekoppeld";
  @override
  String koppelGeluktWatt(String w) =>
      "Gelukt: je meter zegt nu $w\u00A0W.";
  @override
  String koppelZoekAantal(int n) =>
      "Merken gevonden: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "De server van het merk antwoordt nu niet. Heb je internet? Probeer het over een paar minuten nog eens.";
  @override
  String get onlineApparaatCloud =>
      "Je gekoppelde apparaat, via de server van het merk";
  @override
  String get onlineStuurtSleutel =>
      "Gestuurd: je eigen sleutel voor dat merk. Terug: de metingen van je apparaat.";
  @override
  String get eigenPrijsTitel =>
      "Je eigen stroomprijs";
  @override
  String get eigenPrijsNiet =>
      "Met je eigen Tibber-account";
  @override
  String get eigenPrijsUitleg =>
      "Heb je een dynamisch contract bij Tibber? Log dan in met je eigen Tibber-account. De app plant dan met jouw eigen prijs per kwartier, met alles erin. Dit is een bèta, alleen in testversies.";
  @override
  String get eigenPrijsWaarom =>
      "Waarom?";
  @override
  String get eigenPrijsWaaromTekst =>
      "De prijzen gaan van Tibber rechtstreeks naar deze telefoon. Er zit geen server van ons tussen. Je inlog blijft versleuteld op deze telefoon. Stoppen? Tik hier op Ontkoppelen: de app wist dan je inlog en je prijzen. Zet je de versleutelde back-up van koppelsleutels aan, dan gaat je inlog versleuteld met jouw wachtwoordzin mee in de back-up. Je toestemming trek je helemaal in bij je Tibber-account.";
  @override
  String get eigenPrijsInloggen =>
      "Inloggen bij Tibber";
  @override
  String get eigenPrijsPlakUitleg =>
      "Na het inloggen kom je op een pagina van SunMoment. Kopieer het adres van die pagina en plak het hier.";
  @override
  String get eigenPrijsPlakVeld =>
      "Adres na het inloggen";
  @override
  String get eigenPrijsKoppel =>
      "Koppelen";
  @override
  String get eigenPrijsGekoppeld =>
      "Gekoppeld. De app plant met je eigen prijs.";
  @override
  String get eigenPrijsBron =>
      "Bron: Tibber (je eigen contract)";
  @override
  String get eigenPrijsOntkoppel =>
      "Ontkoppelen";
  @override
  String get eigenPrijsOpnieuw =>
      "Log opnieuw in bij Tibber om je eigen prijs te blijven gebruiken.";
  @override
  String get eigenPrijsFout =>
      "Koppelen lukte niet. Log opnieuw in en plak het nieuwe adres.";
  @override
  String get eigenPrijsKiesHuis =>
      "Welk huis?";
  @override
  String get eigenPrijsGeenHuis =>
      "In je Tibber-account staat geen huis.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Vandaag" : "Morgen"} tussen $van en $tot is je eigen prijs onder nul: je krijgt dan geld toe. Moet er toch iets draaien? Doe het dan.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "Je eigen prijs is nu onder nul, tot $tot: je krijgt nu geld toe. Moet er toch iets draaien? Doe het nu.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Je prijzen zijn bekend tot $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "Je prijzen van vandaag zijn bekend. Die van morgen komen meestal in de loop van de middag.";
  @override
  String get eigenPrijsBekendMorgen =>
      "Je prijzen van vandaag en morgen zijn bekend.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "Er zijn nog geen prijzen van Tibber binnen. De app probeert het later opnieuw.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "Je Tibber-prijs is in $munt. Die munt kan de app nog niet aan, dus plant de app zonder je eigen prijs.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "Je Tibber-prijs is in $munt, maar de app rekent hier in $hier. Daarom plant de app zonder je eigen prijs.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Dit is niet het adres na het inloggen. Kopieer het adres van de pagina van SunMoment en plak het hier.";
  @override
  String get eigenPrijsGeweigerd =>
      "Je gaf Tibber geen toestemming. Er is niets gekoppeld.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "Tibber is nu niet bereikbaar. Probeer het zo opnieuw met hetzelfde adres.";
  @override
  String get eigenPrijsPlakken =>
      "Plakken";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Ontkoppelen?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "De app wist je Tibber-inlog en je prijzen op deze telefoon. Daarna plant de app weer zonder je eigen prijs.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Met de prijzen uit $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Bron: $bron (bij je thuis)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Plan met de prijzen uit $bron";
  @override
  String get thuisPrijsVoor =>
      "De app plant dan met deze prijzen, niet met de uurprijzen die hij zelf ophaalt.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "De app leest je stroomprijzen op je eigen wifi, rechtstreeks uit $bron. Ze blijven op deze telefoon. De app neemt de prijs over zoals $bron hem geeft. Zitten belasting en opslag er niet in? Dan zijn de bedragen in de app ook zonder.";
  @override
  String thuisPrijsLezen(String bron) =>
      "De app vraagt de prijzen op bij $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "$bron geeft geen prijzen. Stel daar eerst je stroomprijs in.";
  @override
  String thuisPrijsVast(String bron) =>
      "In $bron is de prijs de hele dag gelijk. Voor de prijs maakt het dan niet uit wanneer je iets aanzet.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "$bron vraagt om een wachtwoord. De app kan de prijzen dan niet lezen.";
  @override
  String thuisPrijsBereik(String bron) =>
      "$bron is nu niet bereikbaar. De app kan de prijzen alleen thuis lezen, op je eigen wifi.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "De app kan het antwoord van $bron niet lezen.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "$bron geeft de prijzen in $munt. Met die munt kan de app niet plannen.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "$bron geeft de prijzen in $munt, maar de app rekent hier in $hier. Kijk of de munt in $bron klopt.";
  @override
  String get thuisPrijsDagNiet =>
      "De prijzen van deze dag staan nog niet op deze telefoon.";
  @override
  String get thuisPrijsOpen =>
      "Open de app thuis, op je eigen wifi. Dan haalt hij ze op.";
  @override
  String get onlineEigenPrijs =>
      "Je eigen stroomprijs, bij Tibber";
  @override
  String get onlineStuurtEigenAccount =>
      "Gestuurd: je eigen Tibber-inlog. Terug: je eigen prijzen.";
  @override
  String get onlineViaInternet =>
      "Een apparaat dat je via internet koppelde, met je eigen sleutel, staat wel in deze lijst.";
  @override
  String get koppelGroepLaadpaal =>
      "Laadpaal";
  @override
  String koppelGeluktLaden(String kw) =>
      "Gelukt: je laadpaal laadt nu met $kw\u00A0kW.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Blijft alleen op deze telefoon, in de beveiligde opslag.";
  @override
  String get koppelApparaatId =>
      "Apparaat-ID";
  @override
  String get koppelWachtwoord =>
      "Wachtwoord";
  @override
  String get koppelWachtwoordAlsAan =>
      "Wachtwoord (alleen als het aan staat)";
  @override
  String get koppelGebruiker =>
      "Gebruikersnaam";
  @override
  String get koppelMeetwaarde =>
      "Meetwaarde";
  @override
  String get koppelMeetwaardeHulp =>
      "Leeg bij een stekker. Bij een meterlezer bijvoorbeeld SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Vul eerst de sleutel of het wachtwoord in.";
  @override
  String koppelGeluktAf(String kw) =>
      "Gelukt: je meter zegt dat je nu $kw\u00A0kW van het net haalt.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Gelukt: je omvormer zegt dat je panelen nu $kw\u00A0kW leveren.";
  @override
  String get koppelGelukt =>
      "Gelukt: het apparaat antwoordt.";
  @override
  String get koppelStapHomeWizard =>
      "Zet in de HomeWizard-app de lokale API aan voor je P1-meter.";
  @override
  String get koppelStapFronius =>
      "Heb je een Fronius GEN24? Open de webpagina van je omvormer, ga naar Communicatie → Solar API en zet die aan. Lukt dat niet, vraag het dan aan je installateur.";
  @override
  String get koppelApiUit =>
      "De lokale API staat nog uit.";
  @override
  String get koppelNietBereikbaar =>
      "Niet bereikbaar. Ben je thuis op je wifi?";
  @override
  String get koppelToestemming =>
      "Mag de app je thuisnetwerk gebruiken? Zet Lokaal netwerk aan bij Instellingen → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Dit apparaat geeft een antwoord dat de app niet kent. Klopt het merk dat je koos? Stuur ons dan het testverslag hieronder.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Dit apparaat vraagt om een wachtwoord. De app logt niet in en kan het nu dus niet uitlezen.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Dit apparaat vraagt om een wachtwoord of token. Vul het hieronder in en tik opnieuw op Test.';
  @override
  String get amKoppelBezet =>
      'Het apparaat antwoordt, maar andere apps lezen het nu al uit. Probeer het over een minuut opnieuw.';
  @override
  String get amKoppelMeterPin =>
      'Je WattWächter krijgt nog geen vermogensstand van je meter. Zit hij op de optische poort van de meter? Geeft hij dan nog niets, ontgrendel eerst de pincode van je meter.';
  @override
  String get amKoppelEsphomeNamen =>
      'Je ESPHome-lezer heeft geen sensoren met de namen „Power Consumed” en „Power Produced”. De app leest alleen die namen, zoals de SlimmeLezer ze heeft.';
  @override
  String get amKoppelLocalNaam =>
      'Lukt het niet met de naam? Typ dan het IP-adres; je vindt het in je router.';
  @override
  String get amKoppelShellyGeenEm =>
      'Deze Shelly heeft geen energiemeter die de app leest. De app leest een Shelly EM, 3EM, Pro 3EM, Pro EM of EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Het apparaat antwoordt, maar krijgt nu geen gegevens van je meter. Zit het goed op de poort van de meter? Probeer het over een minuut opnieuw.';
  @override
  String get amKoppelHaGeenSensoren =>
      'Home Assistant antwoordt, maar je energiedashboard kent nog geen net, panelen of batterij. Stel die daar in en tik opnieuw op Test.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Die meetwaarde vindt de app niet in je Tasmota-apparaat. Het geeft wel: $paden. Typ er een van bij Meetwaarde.';
  @override
  String get koppelGeenThuisAdres =>
      "Dit is geen adres in je eigen wifi. De app stuurt daar niets heen.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Witgoed via Home Connect (bèta)";
  @override
  String get hcUitleg =>
      "Voor Bosch, Siemens, Neff, Gaggenau en Constructa. De app ziet wanneer je wasmachine, droger of vaatwasser klaar is.";
  @override
  String get hcWaarom =>
      "Je logt in op de eigen pagina van Home Connect, in je browser. De app ziet je wachtwoord nooit. De sleutel blijft op deze telefoon. Alleen als je de versleutelde back-up van koppelsleutels aanzet, gaat hij versleuteld met jouw wachtwoordzin mee in de back-up. De app start alleen iets als jij tikt.";
  @override
  String get hcKoppel =>
      "Koppel Home Connect";
  @override
  String get hcCodeUitleg =>
      "Log in op de pagina van Home Connect. Vraagt die om een code? Typ dan deze code:";
  @override
  String get hcOpenPagina =>
      "Open de pagina";
  @override
  String get hcKopieerCode =>
      "Kopieer de code";
  @override
  String get hcWachten =>
      "Wachten tot je bent ingelogd…";
  @override
  String get hcVerlopen =>
      "De code is verlopen. Probeer het opnieuw.";
  @override
  String get hcGeweigerd =>
      "Je gaf geen toestemming. Er is niets gekoppeld.";
  @override
  String get hcGekoppeld =>
      "Gekoppeld met Home Connect.";
  @override
  String get hcGeenMachines =>
      "Home Connect toont geen wasmachine, droger of vaatwasser.";
  @override
  String get hcKiesMachine =>
      "Welke machine is dit?";
  @override
  String get hcNietGekozen =>
      "Nog niet gekozen. Tik om te kiezen.";
  @override
  String get hcOntkoppelVraag =>
      "De sleutel van Home Connect gaat van deze telefoon af. Je machines merken er niets van. De toestemming die je gaf, blijft bij Home Connect bestaan tot je die daar intrekt.";
  @override
  String hcKlaarOm(String tijd) =>
      "Klaar om $tijd (volgens je machine)";
  @override
  String hcStartOm(String tijd) =>
      "Start om $tijd (volgens je machine)";
  @override
  String hcNaAdvies(String duur) =>
      "Dat is $duur later dan we aanraden.";
  @override
  String hcVoorAdvies(String duur) =>
      "Dat is $duur voor het advies.";
  @override
  String get hcZoalsAdvies =>
      "Dat is precies het advies.";
  @override
  String get hcGeenEindtijd =>
      "Je machine heeft nog geen eindtijd.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Zet eindtijd op $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Zet starttijd op $tijd";
  @override
  String get hcBevestigTitel =>
      "Machine instellen?";
  @override
  String hcBevestigEind(String tijd) =>
      "Je machine start het gekozen programma later en is klaar om $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "Je vaatwasser start het gekozen programma om $tijd.";
  @override
  String get hcInstellen =>
      "Instellen";
  @override
  String get hcNietVerbonden =>
      "Je machine is nu niet verbonden met Home Connect.";
  @override
  String get hcBedieningUit =>
      "Zet op de machine bediening op afstand aan.";
  @override
  String get hcStartUit =>
      "Zet op de machine starten op afstand aan. Dat blijft ongeveer 24\u00A0uur aan.";
  @override
  String get hcLokaalBezig =>
      "De machine wordt nu met de knoppen bediend. Probeer het zo weer.";
  @override
  String get hcNietKlaar =>
      "Je machine staat niet klaar om te starten. Zet hem aan en sluit de deur.";
  @override
  String get hcGeenProgramma =>
      "Kies eerst een programma op de machine.";
  @override
  String get hcGelukt =>
      "Gelukt. Je machine is ingesteld.";
  @override
  String hcFout(String tekst) =>
      "Home Connect meldt: $tekst";
  @override
  String get hcNietBereikbaar =>
      "Home Connect is nu niet bereikbaar. Probeer het later opnieuw.";
  @override
  String get hcOpnieuwKoppelen =>
      "De koppeling werkt niet meer. Koppel Home Connect opnieuw.";
  @override
  String get hcVernieuw =>
      "Opnieuw lezen";
  @override
  String get hcStaatWacht =>
      "Je machine wacht nu op de starttijd.";
  @override
  String get hcStaatDraait =>
      "Je machine draait nu.";
  @override
  String get hcGeenStarttijd =>
      "Je machine meldt nog geen starttijd. Kijk op de machine of de tijd is ingesteld.";
  @override
  String get hcNietInAccount =>
      "Deze machine staat niet meer in je Home Connect-account.";
  @override
  String hcVoegEerstToe(String machines) =>
      "In Home Connect staat: $machines. Voeg die eerst toe bij je apparaten in de app.";
  @override
  String get hcOpslagSlot =>
      "De beveiligde opslag van je telefoon is nu niet te lezen. Ontgrendel je telefoon en probeer het opnieuw.";
  @override
  String get hcOntkoppelTitel =>
      "Ontkoppelen?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: je wasmachine, droger of vaatwasser (alleen testversie)";
  @override
  String get onlineStuurtHomeConnect =>
      "Gestuurd: je sleutel van Home Connect, en de tijd als jij die instelt.";
  @override
  String liveOver(String kw) =>
      "Nu $kw\u00A0kW over: een goed moment om iets aan te zetten.";
  @override
  String liveVanNet(String kw) =>
      "Nu haal je $kw\u00A0kW van het net.";
  @override
  String livePanelen(String kw) =>
      "Je panelen leveren nu $kw\u00A0kW.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Je auto laadt nu met $kw\u00A0kW.";
  @override
  String liveAutosLaden(String kw) =>
      "Je auto's laden nu samen met $kw\u00A0kW.";
  @override
  String get liveAutoDuurUur =>
      "Dat laden komt nu uit het net, in een duur uur.";
  @override
  String get liveWachtAlsHetKan =>
      "Je panelen geven nu veel minder dan verwacht. Wacht als het kan.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Nu gemeten: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Je batterij is ${percent(pct)} vol.";
  @override
  String get liveBatterijVol =>
      "Batterij vol: wat je nu aanzet, komt van de zon.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Grafieken";
  @override
  String get grafiekStroom =>
      "Stroom";
  @override
  String get grafiekGisteren =>
      "Gisteren";
  @override
  String get grafiekZon =>
      "Zon, gemeten";
  @override
  String get grafiekZonVerwacht =>
      "Zon, verwacht";
  @override
  String get grafiekVanNet =>
      "Van het net";
  @override
  String get grafiekNaarNet =>
      "Naar het net";
  @override
  String get grafiekHuis =>
      "Huis";
  @override
  String get grafiekHuisUitleg =>
      "Het huis is berekend: net plus zon plus batterij.";
  @override
  String get grafiekBesteUren =>
      "Beste uren";
  @override
  String get grafiekPrijzen =>
      "Stroomprijzen";
  @override
  String get grafiekPrijsZonderBedrag =>
      "Hoger is duurder. Bedragen zie je als je je eigen prijs per kWh invult.";
  @override
  String get grafiekPrijsOnderNul =>
      "Onder de lijn is de prijs lager dan nul.";
  @override
  String get grafiekBatterij =>
      "Batterij";
  @override
  String get grafiekApparaten =>
      "Apparaten";
  @override
  String get grafiekAuto =>
      "Auto laden";
  @override
  String get grafiekWarmtepomp =>
      "Warmtepomp";
  @override
  String get grafiekPerDag =>
      "Per dag";
  @override
  String get grafiek7Dagen =>
      "7 dagen";
  @override
  String get grafiek30Dagen =>
      "30 dagen";
  @override
  String get grafiekAlleenOpen =>
      "Gemeten terwijl de app open was.";
  @override
  String get grafiekGeenMeting =>
      "Gemeten grafieken komen er zodra je een meter, omvormer of batterij koppelt.";
  @override
  String get grafiekNogNiets =>
      "Er is nog niets om te tonen.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Zon: hoogste $kw om $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "Van het net $vanNet, naar het net $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Batterij nu $nu, laagste $laag, hoogste $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: hoogste $kw, vandaag $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Zon $zon, van het net $vanNet, naar het net $naarNet.";
  @override
  String get grafiekNu =>
      "Nu";
  @override
  String get grafiekGoedkoopsteUur =>
      "Goedkoopste uur";
  @override
  String get grafiekDeelsGemeten =>
      "Deels gemeten";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct zelf gebruikt";
  @override
  String get grafiekGemiddeldPerDag =>
      "Gemiddeld per dag";
  @override
  String get grafiekGemiddeld =>
      "Gemiddeld";
  @override
  String get grafiekSamenVandaag =>
      "Samen vandaag";
  @override
  String get grafiekTotNu =>
      "Tot nu";
  @override
  String get grafiekNietGemeten =>
      "Niet gemeten";
  @override
  String get grafiekToonTabel =>
      "Toon als tabel";
  @override
  String get grafiekVerbergTabel =>
      "Verberg tabel";
  @override
  String get grafiekKTijd =>
      "Tijd";
  @override
  String get grafiekKDag =>
      "Dag";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Gemeten door je $bron om $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Zolang je saldeert, levert het tijdstip geen geld op."
        : "Zolang je saldeert, is zelf gebruiken alleen de terugleverkosten waard: ${approx(kosten)} per kWh.";
    if (later == null || vanaf == null) return nu;
    return "$nu Vanaf $vanaf is zelf gebruiken ${approx(later)} per kWh meer waard dan terugleveren.";
  }
  @override
  String opDag(int weekday) => const ['op maandag', 'op dinsdag', 'op woensdag', 'op donderdag', 'op vrijdag', 'op zaterdag', 'op zondag'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "Je telefoon blokkeert meldingen van SunMoment.";
  @override
  String get betalingNogVerwerkt => "Je betaling wordt nog verwerkt. Dat kan even duren.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Je hoeft niet opnieuw te betalen. Tik later op „$opnieuwKijken”.";
  @override
  String get opnieuwKijken => "Opnieuw kijken";
  @override
  String get winkelBezig => "Bezig, een moment…";
  @override
  String get terugbetaaldTekst => "De volledige versie staat uit: de winkel toont je aankoop niet meer. Dat gebeurt na een terugbetaling, of als de winkel met een ander account is ingelogd.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Vandaag maakt het tijdstip niet meer uit.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Morgen goedkoop: $venster.";
  @override
  String get geenWeerbericht => "Geen weerbericht";
  @override
  String get geenWeerberichtTekst => "Lukt het straks weer, dan zie je je moment.";
  @override
  String get meldTochThuistijd => "Toch melden, op de klok van thuis";
  @override
  String meldingenTijdThuis(String plaats) => "Meldingen komen op de tijd van $plaats.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Vanaf morgen wordt je batterij krap. Doe de was liever vandaag." : "Vanaf morgen wordt je batterij krap.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Vanaf morgen: $woord tot en met ${weekdagLang(weekday)}.";
  @override
  String get zonKomtNietOp => "De zon komt hier deze dagen niet op.";
  @override
  String get gebruikGoedkopeUren => "Gebruik de goedkope uren.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Wacht tot morgen." : "Wacht tot ${weekdagLang(weekday)}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Moet het vandaag? $venster." : "Moet het morgen? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen dagen gratis, daarna één keer betalen als je wilt.";
  @override
  String get kiesEerstPlaats => "Kies eerst je plaats.";
  @override
  String get kiesPlaatsUitLijst => "Tik op jouw plaats in de lijst.";
  @override
  String get zonVoorbijVandaag => "De zon is voorbij voor vandaag.";
  @override
  String get zonnigsteUrenVoorbij => "De zonnigste uren van vandaag zijn voorbij.";
  @override
  String nogGratis(int days) => _plural(days, one: 'Nog $days dag gratis', other: 'Nog $days dagen gratis');
  @override
  String get weerKort => "Weer: Duitse weerdienst (DWD)";
  @override
  String get prijsRedenMinstDuur => "Het minst dure moment dat past.";
  @override
  String get jaMeldHetMe => "Ja, meld het me";
  @override
  String get eenPrijsAnders =>
      "Een ander contract? Pas het hier aan.";
  @override
  String get alElders => "Gebruik je SunMoment al ergens anders?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Minst duur";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Heb je dit tarief: $naam? Goedkoop: $uren.";
  @override
  String get landVraagDureUren =>
      "Kost stroom bij jou meer op vaste uren?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Morgen minder zon.";
  @override
  String get rekenhulpTitel => "Wat is je eigen stroom waard?";
  @override
  String get rekenhulpUitleg => "Vul in wat een kWh van het net kost en wat je krijgt voor een kWh die je teruglevert. Dan zie je wat een kWh van je eigen dak waard is.";
  @override
  String get zelfGebruikGeenWinst => "Bij jouw tarief levert zelf gebruiken geen geld op. Het tijdstip maakt niet uit.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Hier levert je zonnestroom meer op als je hem teruglevert. Daarom staan je apparaten in de goedkoopste uren, niet op de zon.";
  @override
  String get boilerOpPrijs =>
      "Boiler: laat hem opwarmen in de goedkoopste uren, niet op de zon. Je zonnestroom levert meer op als je hem teruglevert.";
  @override
  String get zonGelijkPrijsTelt =>
      "Hier levert je zonnestroom minstens evenveel op als je hem teruglevert. Daarom staan je apparaten in de goedkoopste uren, niet op de zon.";
  @override
  String get boilerOpPrijsGelijk =>
      "Boiler: laat hem opwarmen in de goedkoopste uren, niet op de zon. Teruggeleverd levert je zonnestroom minstens evenveel op.";
  @override
  String get zonAllesVerkocht =>
      "Al je zonnestroom wordt verkocht. Wat je thuis gebruikt, komt van het net. Het tijdstip maakt voor je rekening niet uit.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Hier levert teruggeleverde stroom meer op dan stroom van het net kost. Zet je apparaten liever aan als de zon niet op je panelen schijnt, bijvoorbeeld na zonsondergang${rond == null ? '' : ' (rond $rond)'}.";
  @override
  String get widgetNaZonsondergang => 'Liever na zonsondergang';
  @override
  String autoMorgenZon(String kwh) =>
      "Morgen geeft je dak de auto ongeveer $kwh\u00A0kWh. Laad vannacht alleen wat je morgenochtend nodig hebt.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "e-bike", 'laptop' => "laptop", 'phone' => "telefoon of powerbank", 'tools' => "accu's van gereedschap", 'mower' => "robotmaaier", _ => id };
  @override
  String get kleineApparatenVraag => "Wat laad je graag op met zonnestroom?";
  @override
  String get kleineApparatenUitleg => "Op Vandaag zie je dan wanneer je panelen daar genoeg voor geven. Wat elke lader gebruikt, is een schatting.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "Je panelen geven van $van tot $tot genoeg voor: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Balkonset";
  @override
  String get salderenKlopt => "Klopt";
  @override
  String get salderenAnders => "Bij mij is het anders";
  @override
  String get salderenToch => "Wil je toch op je eigen zon draaien?";
  @override
  String get salderenDagzinAan => "Toon het beste moment";
  @override
  String get huisgenootVraag => "Woon je niet alleen? Koppel je huisgenoot: dan zien jullie allebei wat al aanstaat.";
  @override
  String get autoThuisVraag => "Wanneer staat de auto overdag thuis?";
  @override
  String get autoAlleenWeekend => "Alleen in het weekend";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Weinig zon vandaag. Wacht tot $dag." : "Weinig zon morgen. Wacht tot $dag.";
  @override
  String batterijNietGerekend(String waar) => "Zonder thuisbatterij gerekend. Heb je er een? Vul hem in bij $waar.";
  @override
  String salderenZin(String plaats) =>
      "In $plaats saldeer je meestal: wat je teruglevert, wordt weggestreept tegen wat je afneemt. Het tijdstip maakt dan weinig uit voor je rekening.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Wanneer wil je het horen?';
  @override
  String get wanneerOchtend => "'s Ochtends";
  @override
  String get wanneerAvond => 'De avond ervoor';
  @override
  String get wanneerMoment => 'Op het moment zelf';
  @override
  String get wanneerAllebei => "'s Ochtends en de avond ervoor";
  @override
  String get wanneerMomentUitleg => 'De melding komt als het apparaat aan moet.';
  @override
  String get kanaalDag => 'Dagmelding';
  @override
  String get kanaalDagUitleg => 'Het beste moment voor je apparaten';
  @override
  String get stilVraag => 'De app was even stil, omdat je hem een tijdje niet opende. Was je weg?';
  @override
  String get stilTerug => 'Ja, ik ben terug';
  @override
  String get stilGeen => 'Liever geen meldingen';
  @override
  String get ietsAnders => 'Iets anders?';
  @override
  String get balkonsetTelt => 'Ook een balkonset telt.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Weinig zon vandaag. Goedkoop: $venster.' : 'Weinig zon morgen. Goedkoop: $venster.';
  @override
  String get proefVoorbijGrijs => 'Je proef is voorbij. Vandaag mis je niets: er is weinig zon.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Zon $window.';
  @override
  String redenWisselend(String window) => 'Wisselend zonnig: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Zet je hem later? Kies de stand waarmee hij rond $tijd start.';
  @override
  String laatRondStarten(String tijd) => 'Laat hem rond $tijd starten';
  @override
  String get timerWeetNietUitleg =>
      'Weet je niet welke timer je machine heeft? Dan zegt de app hoe laat hij moet starten.';
  @override
  String regelTimerAanname(String uren) =>
      'De app gaat uit van een timer die hooguit $uren vooruit kan.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Meer';
  @override
  String get grpPlaatsPanelen => 'Plaats en panelen';
  @override
  String get grpMeldingenThuis => 'Meldingen en thuis';
  @override
  String get tipsTitel => 'Tips';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Hier krijg je voor je zonnestroom meer dan stroom van het net kost. Zelf gebruiken levert dan geen geld op. Daarom laat de app geen bedrag zien.';
  @override
  String get maandBlokken =>
      'Hier hangt je prijs af van hoeveel stroom je per maand gebruikt, niet van het uur.';
  @override
  String get gratisTot24Kwh =>
      'In deze uren is hooguit 24\u00A0kWh per dag gratis. Daarboven betaal je het goedkoopste tarief van de andere uren. Kijk in je contract.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "Je saldeert nog tot $jaar. Tot dan levert het tijdstip weinig op je rekening op. Daarna: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "Je saldeert nog tot $jaar. Vul bij de terugleververgoeding in wat je leverancier per kWh betaalt voor stroom die je teruglevert. Dat telt vanaf $jaar. Weet je het niet? Laat het veld leeg.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} gebruikt";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Daarvan $kwh extra door het tijdstip";
  @override
  String waaromGebruikt(String kwh) =>
      "Deze beurt gebruikt $kwh.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Zet je hem nu aan, dan draait hij helemaal op zon."
      : pct >= 50
          ? "Zet je hem nu aan, dan draait hij grotendeels op zon."
          : "Zet je hem nu aan, dan draait hij deels op zon.";
  @override
  String get faqTitel =>
      "Veelgestelde vragen";
  @override
  String get faqNietErbij =>
      "Staat je vraag er niet bij? Stuur ons een bericht.";
  @override
  String get faqAlleenEngels =>
      "";
  @override
  String get aannameThuis =>
      "De app gaat ervan uit dat er overdag iemand thuis is.";
  @override
  String kloptNietPad(String a, String b) =>
      "Klopt dat niet? Pas het aan bij $a → $b.";
  @override
  String get perWeekAanname =>
      "Dit zijn gebruikelijke aantallen; je hebt ze niet zelf ingevuld. Klopt het niet? Tik op „$voorstelAanpassen”.";
  @override
  String get perWeekUitleg =>
      "Met deze aantallen kiest de app de zonnigste dagen van de week voor elk apparaat. Het plan van vandaag verandert er niet door. Een streepje (–) betekent: nog geen aantal, dus geen weekvoorstel voor dat apparaat.";
  @override
  String get tijdAanpassen =>
      "Tijd aanpassen";
  @override
  String get anderMoment =>
      "Op een ander moment aangezet";
  @override
  String get anderMomentUitleg =>
      "Kies de tijd. De app telt de zon van dat moment.";
  @override
  String dagMeesteZon(String venster) =>
      "Meeste zon rond $venster.";
  @override
  String get dagPlanKomt =>
      "Het plan met tijden komt de dag ervoor, bij „$morgen”.";
  @override
  String get zonKaartWaarom =>
      "Zonder panelen verandert de zon niets aan je rekening. Of het gaat regenen, weet de app niet.";
  @override
  String get plaatsGeenPostcode =>
      "Zoeken op postcode kan niet. Typ de naam van je plaats, of van een grotere plaats in de buurt.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: op een plat dak, schuin op een frame. $dakPlatLiggend: de panelen liggen echt vlak.";
  @override
  String widgetStart(String tijd) =>
      "start $tijd";
  @override
  String get eenHuisgenoot =>
      "een huisgenoot";
  @override
  String get terugOpDieTelefoon =>
      "Terugnemen kan alleen op die telefoon.";
  @override
  String get zelfInvullen =>
      "Nee, zelf invullen";
  @override
  String get proefAppleVraagt =>
      "Apple vraagt je daarna om een gratis aankoop te bevestigen. Je betaalt niets.";
  @override
  String proefStartIosLater(int dagen) =>
      "Op iPhone en iPad start je de proef zelf, met de knop „${proefStartKnop(dagen)}” bij $instellingen → $volledigTitel. Er wordt nooit automatisch iets afgeschreven.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Stuur ons een bericht via $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "Bekijk de volledige versie";
  @override
  String get typJePlaats =>
      "Typ je plaats";
  @override
  String get geenGpsRegel =>
      "De app vraagt niet om je locatie. Typ gewoon je plaats.";
  @override
  String get huisgenootStart =>
      "Gebruikt een huisgenoot SunMoment al? Scan of plak de code";
  @override
  String get huisgenootStartGeen =>
      "Je bent gekoppeld. De instellingen van je huisgenoot zijn er nog niet. Beantwoord de vragen dan hier zelf.";
  @override
  String get huisgenootStartOffline =>
      "Geen internet. Probeer het straks opnieuw, of beantwoord de vragen zelf.";
  @override
  String herinnerMeOm(String tijd) =>
      "Herinner me om $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "Je krijgt om $tijd een melding.";
  @override
  String get gewoneDagLabel =>
      "Geen weerbericht: dit is een gewone dag in deze tijd van het jaar.";
  @override
  String get verwachtingTeOud =>
      "Je laatste weerbericht is meer dan drie dagen oud en wordt niet meer gebruikt.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Timer op $uren · klaar rond $tijd";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Timer op $uren · start rond $tijd";
  @override
  String get andersMenu =>
      "Andere tijd";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Geen melding vandaag: dat klopt. Op een dag met genoeg zon hoor je weer van de app."
          : "Geen melding vandaag: dat klopt. Je hoort weer van de app op de eerste dag met genoeg zon. Naar verwachting: $dag.";
  @override
  String get exportWeetJe =>
      "Weet je hoeveel stroom je vorig jaar terugleverde? Dan rekent de app preciezer.";
  @override
  String get invullen =>
      "Invullen";
  @override
  String get welkomKlein =>
      "Geen account · een paar korte vragen";
  @override
  String get instellingenBewaard =>
      "Je instellingen zijn bewaard.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Rond dit tijdstip schijnt er veel zon op je panelen. Dan draait deze beurt ${bijnaAlles ? 'bijna helemaal' : 'voor een groot deel'} op je eigen zon.";
  @override
  String get approxPrefix => 'ongeveer\u00A0';
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Ik mis (zet een x tussen de haken):\n[ ] uurprijzen in mijn land\n[ ] de thuisbatterij laden uit het net\n[ ] iets anders:\n";
  @override
  String get huisNogEenTelefoon =>
      "Nog een telefoon koppelen";
  @override
  String get huisWatGedeeld =>
      "Wat wordt er gedeeld?";
  @override
  String get huisTelefoonNaam =>
      "Hoe heet deze telefoon?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Alleen je huisgenoten zien deze naam. Bijvoorbeeld: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Gekoppeld met: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Nog te doen op deze telefoon";
  @override
  String get nieuweTelefoonUitleg =>
      "Een paar dingen gaan niet mee in het bestand. Regel ze hier.";
  @override
  String get nieuweTelefoonHuis =>
      "Had je huisgenoten gekoppeld? Ontkoppel eerst je oude telefoon, als dat nog kan. Koppel daarna deze telefoon opnieuw.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Deze telefoon koppelen";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "Vanaf ${eind.day} ${maandNaam(eind.month)} krijg je minder voor stroom die je teruglevert. Dan helpt deze app je het meest.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "${isToday ? 'Vandaag' : 'Morgen'} $venster is stroom veel duurder dan anders.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Vandaag' : 'Morgen'} scheelt het tijdstip weinig.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "Tussen $van en $tot kost terugleveren je geld. Gebruik dan zoveel mogelijk zelf.";
  @override
  String get uurWilIk =>
      "Laat weten dat je dit wilt";
  @override
  String get contractCheckAuto =>
      "De auto telt niet mee. Die maakt bij jou waarschijnlijk het grootste verschil.";
  @override
  String get contractCheckGroot =>
      "De thuisbatterij en de warmtepomp tellen niet mee. De uitkomst gaat alleen over de wasmachine, vaatwasser en droger.";
  @override
  String get tariefStaatOp =>
      "Staat op je jaarafrekening.";
  @override
  String tariefResultaat(String gap) =>
      "Zelf gebruiken is nu ${approx(gap)} per kWh meer waard dan terugleveren.";
  @override
  String get exportPerUur =>
      "Ik krijg elk uur een andere prijs voor wat ik teruglever";
  @override
  String get exportPerUurUitleg =>
      "De app rekent dan per uur met de beursprijs. Kosten of toeslagen van je leverancier kent de app niet: het bedrag is een schatting. Krijg je een vaste prijs voor wat je teruglevert? Laat dit dan uit.";
  @override
  String get uurTerugGeenBedrag =>
      "Je krijgt elk uur een andere prijs voor wat je teruglevert. De app kan het bedrag alleen voor vandaag uitrekenen, met de prijzen van vandaag en je eigen prijs per kWh. Daarom zie je hier kWh en geen bedrag.";
  @override
  String somUurTerug(String gap) =>
      "Je krijgt elk uur een andere prijs voor wat je teruglevert. De app vergelijkt dat met een gewoon moment van de dag: je eigen prijs, gemiddeld over de dag, min de beursprijs in de zonnige uren. Uren met meer zon tellen daarbij zwaarder mee. Vandaag is dat $gap per kWh. Kosten van je leverancier voor terugleveren kent de app niet.";
  @override
  String get tariefKostenHoe =>
      "Hoe betaal je terugleverkosten?";
  @override
  String get tariefKostenPerKwh =>
      "Per kWh";
  @override
  String get tariefKostenVast =>
      "Vast per maand of in stappen";
  @override
  String get tariefKostenVastUitleg =>
      "Een vast bedrag telt de app niet mee per beurt: één was op de zon verandert het niet. Minder terugleveren kan je wel in een lagere staffel brengen.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "De rest (${approxKwh(kwh)}) komt van het net." : "De rest (${approxKwh(kwh)}): van $from tot $to.";
  @override
  String get autoOp1FaseMeer =>
      "Op 1 fase komt er meer van je dak.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Auto: ${today ? 'vandaag' : 'morgen'} is er weinig zon over. Moet de auto toch laden? Dan is het van $from tot $to het zonnigst.";
  @override
  String get ampMinUitleg =>
      "Kun je de laadstroom niet lager zetten? Kies dan dezelfde als hierboven.";
  @override
  String get autoDeelsNet =>
      "Een deel komt van het net.";
  @override
  String get autoZelf =>
      "Ja, mijn lader regelt het zelf";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Boiler: zet het warmwaterprogramma van je warmtepomp op $from⁠–⁠$to.";
  @override
  String get warmtepompTemperatuur =>
      "Gekozen door de app: op een dag met een weerbericht telt de temperatuur. Vanaf 18\u00A0°C rekent de app met niets, bij vorst met het hele vermogen, daartussen met een deel.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Staat de auto wel thuis? Dan van $from tot $to op $amps\u00A0A.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Je batterij: vanavond ${approxKwh(kwh)}${ochtend ? ', genoeg tot de ochtend' : tot == null ? '' : ', genoeg tot ongeveer $tot'}";
  @override
  String accuVolRond(String tijd) =>
      "Je batterij is rond $tijd vol. Daarna gaat je zon naar het net: dat is het beste moment voor je apparaten.";
  @override
  String get accuVangtAlles =>
      "Je batterij raakt niet vol en vangt alles op. Het tijdstip maakt dan weinig uit.";
  @override
  String accuNietVol(String kwh) =>
      "Je batterij raakt niet vol: je zon zet er ${approxKwh(kwh)} in. Wat je overdag draait, komt direct van je dak.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Je auto en boiler nemen eerst ${approxKwh(kwh)} zon. Die gaat niet in je batterij."
          : car
              ? "Je auto neemt eerst ${approxKwh(kwh)} zon. Die gaat niet in je batterij."
              : "Je boiler neemt eerst ${approxKwh(kwh)} zon. Die gaat niet in je batterij.";
  @override
  String get omvormerGrens =>
      "Je omvormer levert hooguit";
  @override
  String get omvormerGrensUitleg =>
      "Leeg = geen grens. Het vermogen staat op je omvormer of in de app ervan.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Dat is veel meer dan je panelen samen ($panels). Klopt het getal? Een tikfout telt mee in elke voorspelling.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Dat is veel minder dan je panelen samen ($panels). Klopt het getal? De app rekent dan op een zonnige dag nooit met meer.";
  @override
  String get basisVerbruik =>
      "Je huis gebruikt altijd ongeveer";
  @override
  String leegIsAanname(String v) =>
      "Leeg = $v (gekozen door de app).";
  @override
  String get avondVerbruik =>
      "Je huis gebruikt 's avonds ongeveer";
  @override
  String get boilerVermogen =>
      "Vermogen van je boiler";
  @override
  String get ogWegVerbruik =>
      "Als ik weg ben, per dag";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "Je set geeft tussen $van en $tot ${approx(watt)} meer dan je huis gebruikt. Goed moment voor: opladen of een apparaat tot $watt.";
  @override
  String get balkonAllesZelf =>
      "Wat je set vandaag geeft, gebruikt je huis al zelf (koelkast, router). Je hoeft er niets voor te plannen.";
  @override
  String get aannamesTitel =>
      "Waar rekent de app mee?";
  @override
  String get aannameEigen =>
      "Gekozen door de app";
  @override
  String get aannameZelf =>
      "Ingevuld in de app";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Je huis zonder apparaten: $thuis als er iemand thuis is, $weg als er niemand is en 's nachts.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Omvormer: geen grens ingevuld. De app rekent met het vermogen van je panelen." : "Omvormer: hooguit $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "Van de stroom van je panelen gaat ${percent(pct)} verloren in kabels, omvormer en vuil op de panelen. Dat is de standaardwaarde van PVGIS (Europese Commissie).";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Boiler: $kw kW, $duur per dag.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Balkonset: geen vermogen ingevuld. De app rekent met $watt. Dat is de grens voor balkonsets, niet het vermogen van je eigen set."
          : "Balkonset: hooguit $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Hier mag je set samen hooguit $watts watt leveren.";
  @override
  String get stekkerRegelsVerschilt =>
      "Hoeveel watt mag en of je hem zelf mag aansluiten, verschilt per land.";
  @override
  String get stekkerRegelsKnop =>
      "Bekijk de regels waar je woont";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Balkonset: geen vermogen ingevuld. De app rekent met $watt${usual ? ', de gebruikelijke grootte' : ''}. Hoeveel watt mag, verschilt per land.";
  @override
  String get aannameBron =>
      "Getal met bron";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Overdag thuis: ${overdag == null ? 'verschilt per dag' : overdag ? 'ja' : 'nee'}.${terug == null ? '' : " Weer thuis rond $terug."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "De app telt één beurt van de vaatwasser als ongeveer $kwh\u00A0kWh.";
  @override
  String kwhDroger(String kwh) =>
      "De app telt één beurt van de droger als ongeveer $kwh\u00A0kWh.";
  @override
  String get linkNietOpen =>
      "De link ging niet open. Het adres staat nu op je klembord.";
  @override
  String get controleTitel =>
      "Zo controleer je het zelf";
  @override
  String get controleOpbrengst =>
      "Wat je panelen leverden: vergelijk met de app van je omvormer.";
  @override
  String get controleNet =>
      "Minder teruglevering: kijk naar de stand van je meter.";
  @override
  String get controleBesparing =>
      "Besparing: dat is een schatting. Die kun je niet meten.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Wat je hier verandert, wordt meteen bewaard.';
  @override
  String get planVerandertVraag =>
      'Je plan verandert. Doorgaan?';
  @override
  String get doorgaanKnop =>
      'Doorgaan';
  @override
  String gewijzigd(String wat) =>
      'Gewijzigd: $wat';
  @override
  String get ongedaanGemaakt =>
      'Ongedaan gemaakt.';
  @override
  String get paneelMinder =>
      'Eén paneel minder';
  @override
  String get paneelMeer =>
      'Eén paneel meer';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: één keer minder per week';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: één keer meer per week';
  @override
  String get anderDakVraag =>
      'Ook een ander dak?';
  @override
  String get anderDakJa =>
      'Ja, ander dak';
  @override
  String get zelfdePanelen =>
      'Nee, zelfde panelen';
  @override
  String get vorigeInstellingenTerug =>
      'Vorige instellingen terugzetten';
  @override
  String get vorigeInstellingenUitleg =>
      'Je krijgt de instellingen terug van vóór het overnemen. Dat kan tot 24\u00A0uur daarna.';
  @override
  String get terugzetten =>
      'Terugzetten';
  @override
  String get allesWissen =>
      'Alles wissen en opnieuw beginnen';
  @override
  String get nietAllesGewist =>
      'Niet alles kon worden gewist. Probeer het opnieuw.';
  @override
  String get allesWissenUitleg =>
      'Je instellingen en je besparing op deze telefoon gaan weg. Je aankoop blijft.';
  @override
  String get wissenKnop =>
      'Wissen';
  @override
  String get nlVoorlichting =>
      'Nederlandse voorlichting';
  @override
  String get woordenlijstTitel =>
      'Woordenlijst';
  @override
  String get paarDagenWeg =>
      'Ik ben een paar dagen weg…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Salderen',
            'Stroom die je teruglevert, wordt weggestreept tegen stroom die je afneemt.'),
        ('Terugleverkosten',
            'Kosten die je leverancier rekent voor stroom die je teruglevert.'),
        ('Wp en kWp',
            'Wattpiek: wat een zonnepaneel levert in een vaste test met felle zon (1000\u00A0W/m², 25\u00A0°C). Buiten is het meestal wat minder, op een koude heldere dag soms meer. 1\u00A0kWp is 1000\u00A0Wp.'),
        ('Omvormer',
            'Het kastje dat de stroom van je panelen geschikt maakt voor je huis.'),
        ('Capaciteitstarief',
            'Je betaalt ook voor je hoogste afname van het net op één moment, niet alleen voor het totaal.'),
        ('Dynamisch contract (elk uur of kwartier een andere prijs)',
            'De prijs van je stroom verandert per uur of per kwartier, met de prijs op de stroommarkt.'),
        // P018-3 (29 Nov 2026): the app's own frequent words.
        ('Beurt', 'Eén keer dat een apparaat draait, bijvoorbeeld één was.'),
        ('Eigen zon',
            'Stroom van je eigen zonnepanelen die je meteen zelf gebruikt.'),
        ('Beursprijs',
            'De prijs van stroom op de stroommarkt, zonder belasting en zonder de kosten van je leverancier.'),
        ('Terugleververgoeding',
            'Wat je leverancier je betaalt per kWh die je teruglevert.'),
        ('Opslag',
            'Wat je leverancier per kWh bovenop de beursprijs rekent.'),
        ('Staffel',
            'Een bedrag in stappen: boven een bepaald aantal kWh betaal je een ander bedrag.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'De zon is terug';
  @override
  String get meldingenUit => 'Meldingen staan uit';
  @override
  String get hulpTandwiel =>
      'Met „Instellingen” bedoelen we hier de instellingen van je telefoon (het tandwiel), niet die van SunMoment.';
  @override
  String get hulpLaatZien =>
      'Lukt het niet? Laat dit scherm zien aan iemand die je helpt.';
  @override
  String get hulpAndereTelefoons => 'Andere telefoons';
  @override
  String get testNietGezien => 'Niet gezien?';
  @override
  String get watTeldeMee => 'Wat telde mee';
  @override
  String get weggehaald => 'Weggehaald';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} van je ${balkon ? 'balkonset' : 'dak'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} extra van je ${balkon ? 'balkonset' : 'eigen dak'} door dit tijdstip";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Deze beurt krijgt ${approxKwh(kwh)} van je ${balkon ? 'balkonset' : 'dak'}: ${approxPercent(pct)} van wat hij gebruikt.";
  @override
  String waaromTijdstip(String kwh) =>
      "Het verschil, ${approxKwh(kwh)}, is extra door het tijdstip. Dat telt als besparing.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Deze beurten gebruiken ${approxKwh(kwh)} van de ${withKwh(over)} die over is.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "${isToday ? 'Vandaag' : 'Morgen'} verwacht: ${approxKwh(kwh)} van je balkonset";
  @override
  String get batterijNietOplost =>
      "Wat je batterij niet oplost: is hij vol, dan gaat de rest naar het net. Op een grijze dag raakt hij niet vol; dan telt directe zon. En een zware beurt in de avond trekt hem leeg vóór de nacht.";
  @override
  String get batterijNetLaden =>
      "De app rekent nog niet met laden uit het net.";
  @override
  String get batterijNetLadenStand =>
      "Laadt hij 's nachts uit het net? Vul dan 's ochtends bij „$accuStandVraag” in hoe vol hij is.";
  @override
  String get accuBruikbaarHulp =>
      "In de app van je batterij heet dit vaak reserve. Reserve ${percent(10)}? Kies ${percent(90)}. Is de grootte al het bruikbare deel? Kies ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Meer over je batterij";
  @override
  String get onlineThuisnetwerk =>
      "De app leest je gekoppelde apparaten uit in je eigen thuisnetwerk, terwijl de app open is. Dat gaat niet via internet. Daarom staat het niet in deze lijst.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "batterij" : "batterij ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "leeg";
  @override
  String ogTegelLaagst(int pct) =>
      "laagst ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "rond $tijd";
  @override
  String ogRendement(int pct) =>
      "Van wat in je batterij gaat, komt ongeveer ${percent(pct)} terug. Dat getal is van één fabrikant van lithiumbatterijen (Tesla Powerwall 3, datasheet 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Van wat in je loodzuurbatterij gaat, komt ongeveer ${percent(pct)} terug. Dat getal komt uit een studie voor het Amerikaanse ministerie van Energie (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Gekozen door de app: zonder zon gebruikt je huis 's avonds $avondKw\u00A0kW en 's nachts $nachtKw\u00A0kW.${warmtepompKw == null ? '' : " Je warmtepomp telt daar ook na de zon bij: ongeveer $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Met je thuisbatterij telt als besparing: wat je huis minder van het net haalt dan met de beurt op een gewoon moment (een start tussen $van en $tot). De app rekent dat per half uur uit, met je batterij erbij.";
  @override
  String get geldBatterijOnbekend =>
      "Je hebt een thuisbatterij, maar de app weet niet hoe groot hij is. Daarom staat hier geen bedrag. Vul de grootte in bij $instellingen → $grpPlaatsPanelen → $grpDak; dan rekent de app met je batterij.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Niet nodig";
  @override
  String timerZetVanaf(String tijd) =>
      "Zet de timer vanaf $tijd.";
  @override
  String nuNietsMelding(String tijd) =>
      "Nu hoef je niets te doen. Om $tijd krijg je een melding.";
  @override
  String get landGewijzigdPrijzen =>
      "Land gewijzigd. Je prijzen zijn gewist.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Deze vertaling is nog niet nagekeken. Fout gezien? Meld het.';
  @override
  String get nogNietNagekeken => 'nog niet nagekeken';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Met alles erbij betaal je dan gemiddeld $prijs per kWh.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Met alles erbij krijg je dan geld toe: gemiddeld $prijs per kWh.";
  @override
  String get autoNaApparaten =>
      "Start het laden als je andere apparaten klaar zijn, niet tegelijk.";
  @override
  String get uurprijsGeenBedrag =>
      "Met uurprijzen is een kWh elk uur iets anders waard. De app kent die prijzen voor jouw plek nog niet. Daarom zie je kWh en geen bedrag.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "Jouw prijs tijdens de beurt, met alles erbij: gemiddeld $prijs per kWh. Op een gewoon moment ($van\u2060–\u2060$tot) die dag: gemiddeld $gewoon.";
  @override
  String get tipEigenDroger =>
      "Gerekend met jouw droger (zie $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Met panelen plant de app op je eigen zon: op zonnige uren is je eigen stroom het goedkoopst. Op grijze dagen kijk je in de app van je leverancier.";
  @override
  String get uurGeenLeverancier =>
      "Kijk voor de goedkope uren in de app van je leverancier.";
  @override
  String get uurKiesZelf =>
      "Kies zelf je goedkope uren";
  @override
  String get salderenGestoptTitel =>
      "Salderen is gestopt";
  @override
  String get salderenGestoptTekst =>
      "Stroom van je panelen die je zelf gebruikt, is nu meer waard dan stroom die je teruglevert. Vul je nieuwe terugleververgoeding en terugleverkosten in, dan klopt het bedrag.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "Dagen in je proef met een plan van de app: $dagen. Je tikte nog geen beurt aan. Daarom is er geen besparing geteld.";
  @override
  String get nooitVanzelf =>
      "Je hoeft niets te doen. Er wordt nooit automatisch iets afgeschreven.";
  @override
  String get koopGratisDal =>
      "Gratis blijft: de goedkope uren van vandaag.";
  @override
  String koopVia(String winkel) =>
      "Je betaalt één keer, via $winkel. Geen abonnement.";
  @override
  String get proefWinkelWeg =>
      "De App Store geeft nu geen antwoord. Daarom kan de proef nog niet starten. Kijk of je internet hebt en of je bent ingelogd bij de App Store.";
  @override
  String get herstelNogNiets =>
      "Nog geen aankoop gevonden. Probeer het over een minuut opnieuw. Kijk ook of je bent ingelogd met het account waarmee je kocht.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Welke apparaten, en welke timer?";
  @override
  String get toonMijnPlan =>
      "Toon mijn plan";
  @override
  String get timerKlaarOverUitleg =>
      "Je kiest over hoeveel uur het programma klaar is.";
  @override
  String get timerStartOverUitleg =>
      "Je kiest over hoeveel uur het programma begint (startuitstel).";
  @override
  String get timerEindtijdUitleg =>
      "Je kiest een kloktijd waarop het programma klaar is.";
  @override
  String get timerGeenUitleg =>
      "Je zet de machine zelf aan. De app zegt hoe laat.";
  @override
  String get timerHulpKnop =>
      "Hoe zie ik dat aan mijn machine?";
  @override
  String get timerHulpTitel =>
      "Hoe zet ik de timer?";
  @override
  List<String> get timerHulpStappen => [
        "Vul de machine en kies het programma.",
        "Druk op de knop met het klokje, tot het getal klopt met wat de app zegt.",
        "Druk op start. De machine wacht en begint vanzelf. Tik daarna in de app op „$timerGezet”.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Zo herken je het: je kunt geen tijd kiezen die korter is dan het programma. Kies je 3 uur, dan is het over 3 uur klaar.";
  @override
  String get timerHerkenStartOver =>
      "Zo herken je het: kun je een tijd kiezen die korter is dan het programma, zoals 1 uur? Dan heb je deze timer. Kies je 3 uur, dan begint het over 3 uur.";
  @override
  String get timerHulpMerk =>
      "Elk merk noemt het anders: startuitstel, eindtijd, klaar in. Twijfel je? Kijk in het boekje van je machine.";
  @override
  String get zoLaten =>
      "Zo laten";
  @override
  String get geenMeldingen =>
      "Nee, geen meldingen";
  @override
  String get meldingenLaterAan =>
      "Kan altijd bij $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Wil je hier 's ochtends een melding van?";
  @override
  String get plaatsTypHint =>
      "Typ de eerste letters";
  @override
  String get plaatsNietGevonden =>
      "Staat jouw dorp er niet bij? Kies de grotere plaats die het dichtst bij ligt. Dat is nauwkeurig genoeg.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: vanavond hoef je niets te doen. Zet de timer morgenochtend.';
  @override
  String get testMeldingKnop => 'Stuur een proefmelding';
  @override
  String testMeldingTitel(String titel) => 'Voorbeeld: $titel';
  @override
  String get testMeldingUitleg =>
      'Dit is een proef: zo ziet je ochtendmelding eruit.';
  @override
  String get testMeldingGestuurd =>
      'Proefmelding verstuurd. Zie je hem niet? Kijk bij „$hulpMelding”.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'De proefmelding kon niet worden verstuurd.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Thuis en weg";
  @override
  String get stilleUrenTitel =>
      "Niet plannen als je slaapt";
  @override
  String stilleUrenTijden(String from, String to) =>
      "Van $from tot $to.";
  @override
  String get thuisKortIemand =>
      "Overdag iemand thuis";
  @override
  String get thuisKortWeg =>
      "Overdag niemand thuis";
  @override
  String thuisKortVanaf(String tijd) =>
      "Thuis vanaf $tijd";
  @override
  String get thuisKortPerDag =>
      "Per weekdag anders";
  @override
  String get stilleUrenAanKort =>
      "niet als je slaapt";
  @override
  String wegKort(String datum) =>
      "weg t/\u2060m $datum";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · terug $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · terug $back · kosten $cost";
  @override
  String warmtepompKort(String kw) =>
      "Warmtepomp: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "In Denemarken telt de app het nettarief van je netbeheerder er per uur zelf bij. Vul het hier niet in.";
  @override
  String get allInNettariefKies =>
      "In Denemarken telt de app het nettarief van je netbeheerder er per uur bij. Kies eerst je netbeheerder bij $instellingen → $stroomEnPrijs. Tot dan zie je geen bedragen.";
  @override
  String get meldingOplossen =>
      "Oplossen";
  @override
  String get batterijVooraf =>
      "Je telefoon beperkt het batterijgebruik van deze app. Een melding kan dan te laat komen of wegblijven. Zet het batterijgebruik van de app op „Onbeperkt”.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "Je kunt de proef ook later starten, als de zon terug is.${zon ? ' Tot dan blijft het zonnigste moment van vandaag gratis.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "In je proef van $dagen dagen is nog geen beurt of tip geteld: er was weinig zon.";
  @override
  String proefNietsGeteld(int dagen) =>
      "In je proef van $dagen dagen is nog geen beurt of tip geteld.";
  @override
  String get thuisWisselt =>
      "Wisselt per dag";
  @override
  String get thuisWisseltDagen =>
      "Tik de dagen aan waarop er overdag iemand thuis is.";
  @override
  String get thuisWisseltMeer =>
      "Een eigen tijd per dag kies je bij $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Liever niet 's nachts?";
  @override
  String get nieuwTijden =>
      "De app kiest je starttijden nu nauwkeuriger. Ze kunnen daardoor anders zijn dan je gewend bent.";
  @override
  String get nieuwOverdagWeg =>
      "Overdag niemand thuis? De app zegt nu wat je het best doet voor je weggaat en wat als je thuiskomt.";
  @override
  String get nieuwAutoZon =>
      "Je auto krijgt nu vaker een laadtijd op je eigen zon.";
  @override
  String get nieuwLangApparaat =>
      "Een zwembadpomp of een ander apparaat dat uren draait, krijgt nu de zonnigste uren.";
  @override
  String get nieuwTimerStap =>
      "Gaat je timer in stappen van 2 of 3 uur? Dat kun je nu invullen bij je apparaten. Dan past het advies bij je timer.";
  @override
  String get nieuwKoppelenZon =>
      "Nieuw: koppel je meter, omvormer of thuisbatterij, meestal in je eigen wifi. Dan laat de app zien wat je panelen nu echt leveren en wat er over is.";
  @override
  String get nieuwKoppelenAccu =>
      "Nieuw: koppel je omvormer of batterij, meestal in je eigen wifi. Dan laat de app zien hoe vol je batterij nu echt is en wat je panelen leveren.";
  @override
  String get nieuwKoppelenMeter =>
      "Nieuw: koppel je slimme meter in je eigen wifi. Dan laat de app zien wat je huis nu van het net haalt. Alleen lezen, alleen thuis.";
  @override
  String get nieuwGrafieken =>
      "Nieuw onder „$meerKnop”: $grafiekTitel. Daar zie je wat je gekoppelde apparaten hebben gemeten, ook per dag.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Nieuw onder „$meerKnop”: $grafiekTitel. Daar zie je de stroomprijzen van vandaag, en die van morgen zodra ze bekend zijn.";
  @override
  String get nieuwHuisgenoten =>
      "Huisgenoten koppel je nu met een uitnodiging die 10 minuten werkt. Een telefoon die al meedoet, keurt de nieuwe goed. Daarna delen jullie ook de gekoppelde apparaten en wat ze meten.";
  @override
  String get nieuwSleutels =>
      "Nieuw: je koppelsleutels kunnen mee in je back-up, versleuteld met een wachtwoordzin die alleen jij kent. Dan hoef je je apparaten op een nieuwe telefoon niet opnieuw te koppelen.";
  @override
  String get nieuwJapan =>
      "Nieuw in Japan: de app kent nu de stroomprijzen van JEPX voor jouw gebied. Betaal je elk uur een andere prijs? Kies dan „$contractUur”.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Hoe groot is je thuisbatterij?";
  @override
  String get accuWeetNiet =>
      "Weet ik niet";
  @override
  String get accuZonderGrootte =>
      "Zonder de grootte schat de app de avond niet. De grootte staat in de app of de handleiding van je batterij.";
  @override
  String get accuHint =>
      "Vul de grootte in, dan schat de app de avond.";
  @override
  String get accuBruikbaar =>
      "Bruikbaar deel";
  @override
  String get accuRendement => "Rendement laden en ontladen (van het datablad)";
  @override
  String get accuVermogen =>
      "Laden en ontladen, tot";
  @override
  String accuStandaard(String v) =>
      "Weet je het niet? Laat het zo: de app rekent dan met $v.";
  @override
  String get accuStandVraag =>
      "Hoe vol is hij nu?";
  @override
  String accuStand(int pct, String tijd) =>
      "Stand: ${percent(pct)} (om $tijd). De app rekent vanaf daar.";
  @override
  String get accuUitlegTitel =>
      "Zo schat de app je batterij";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "De app rekent per half uur.\n\nJe batterij laadt alleen met zon die je huis en de geplande apparaten niet gebruiken, en niet sneller dan je instelt. Zonder zon geeft hij stroom aan je huis: 's avonds $avondKw\u00A0kW, 's nachts $nachtKw\u00A0kW (gekozen door de app). Van wat erin gaat, komt ongeveer ${percent(rt)} terug. Dat getal is van één fabrikant (Tesla Powerwall 3, datasheet 2023); bij jouw batterij kan het anders zijn. Weet de app niet hoe vol hij is, dan neemt hij de schatting van gisteren, of anders: leeg om middernacht. Alles is een schatting.";
  @override
  String accuTot(String tijd) =>
      "Genoeg tot ongeveer $tijd.";
  @override
  String get accuTotOchtend =>
      "Genoeg tot de ochtend.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: vanavond uit je batterij, vanaf $tijd";
  @override
  String accuAuto(String kwh) =>
      "Schatting: ongeveer $kwh\u00A0kWh uit je batterij. Wat de auto neemt, krijgt je huis 's nachts niet meer.";
  @override
  String accuWhyStartStand(String kwh) =>
      "Om middernacht zat er ongeveer $kwh\u00A0kWh in: vanaf de stand die je gaf.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "Om middernacht zat er ongeveer $kwh\u00A0kWh in: de schatting van gisteren.";
  @override
  String get accuWhyStartLeeg =>
      "We weten niet hoe vol hij was: we nemen aan dat hij om middernacht leeg was.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Je batterij: $kwh\u00A0kWh, ${percent(pct)} bruikbaar, laden en ontladen tot $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "De zon laadt hem vandaag met ongeveer $kwh\u00A0kWh.";
  @override
  String accuWhyHuis(String kwh) =>
      "Na de zon gebruikt je huis er ongeveer $kwh\u00A0kWh van (koelkast, licht).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: ongeveer $kwh\u00A0kWh uit je batterij.";
  @override
  String accuOverzicht(String kwh) =>
      "Uit je batterij voor je apparaten: ongeveer $kwh\u00A0kWh eigen zon (schatting).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Blijft vandaag uit je plan en je meldingen.';
  @override
  String get alGedaanUitleg =>
      'Niet als besparing geteld.';
  @override
  String get alGedaan =>
      'Al gedaan';
  @override
  String get alGedaanNietGeteld =>
      'Al gedaan. Niet als besparing geteld.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: past vandaag niet. Je hebt ingesteld dat de app niets plant tussen $van en $tot.'
          : '$naam: past morgen niet. Je hebt ingesteld dat de app niets plant tussen $van en $tot.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: vandaag is er niemand thuis om hem aan te zetten.'
          : '$naam: morgen is er niemand thuis om hem aan te zetten.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: past vandaag overdag niet in de goedkope uren. Zet hem aan wanneer het jou uitkomt."
          : "$naam: past morgen overdag niet in de goedkope uren. Zet hem aan wanneer het jou uitkomt.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: vandaag geen moment buiten de dure uren.'
          : '$naam: morgen geen moment buiten de dure uren.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? 'Op 3 fasen is er vandaag te weinig zon over: daarvoor is minstens $kw nodig.'
          : 'Op 3 fasen is er morgen te weinig zon over: daarvoor is minstens $kw nodig.');
  @override
  String autoOp1Fase(String van, String tot) =>
      'Op 1 fase kan het van $van tot $tot, als je lader of auto dat kan.';
  @override
  String widgetKlaar(String tijd) =>
      'klaar $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop kan het opleveren. Wat het bij jou oplevert, zie je na een paar weken bij $overzichtTitel.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Je proef is begonnen';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'De app kan je nu echt helpen. Daarom loopt vanaf vandaag je gratis proef van $dagen dagen. Wilde je de app alleen even proberen? Zet je instellingen ($pad) binnen ${_plural(proberen, one: '$proberen dag', other: '$proberen dagen')} terug, dan telt deze proef niet. Dat kan één keer.';
  @override
  String avondNachtStil(String van, String tot) =>
      '„$stilleUrenTitel” staat aan ($van\u2060–\u2060$tot). Daarom komt deze melding niet: de app plant dan niets in de nacht.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      '„$stilleUrenTitel” staat aan ($van\u2060–\u2060$tot). Deze melding komt alleen voor een goedkope nacht buiten die uren.';
  @override
  String get stilleUrenAuto => 'Geldt niet voor de auto: die laadt stil.';
  @override
  String get autoBoilerWarmtepompTitel => 'Auto, boiler en warmtepomp';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'Je warmtepomp gebruikt vandaag zelf de zon (${approx('$kw\u00A0kW')}). Er blijft te weinig over voor je apparaten.'
          : 'Je warmtepomp gebruikt morgen zelf de zon (${approx('$kw\u00A0kW')}). Er blijft te weinig over voor je apparaten.')
      : 'Je warmtepomp gebruikt overdag ${approx('$kw\u00A0kW')} van de zon. De tijden houden daar rekening mee.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Niet bijgewerkt: nu staat een ander huis aan.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Deze koppeling hoort bij „$naam”. Alleen als dat huis aanstaat, deelt de app beurten en instellingen.";
  @override
  String get huisAlleenZon =>
      "Alleen beurten op zon tellen mee. „Al gedaan” zien je huisgenoten ook, alleen vandaag. „Vandaag niet” blijft van jou. Ze zien ook hoe laat je een apparaat aanzette.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Neem instellingen over van telefoon $n";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Neem instellingen over van telefoon: $name";
  @override
  String get huisgenootVeranderd =>
      "Je huisgenoot veranderde iets. Overnemen?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Op deze telefoon anders ingesteld: $wat. Overnemen vervangt dit ook.';
  @override
  String get huisgenootBekijken =>
      "Bekijken";
  @override
  String get pauzeSamenTitel =>
      "Pauze";
  @override
  String get pauzeSamenUitleg =>
      "Even geen meldingen. Ben je weg? Dan ook geen plan en widget. Op de laatste avond komt wel de melding voor de dag erna.";
  @override
  String get pauzeOokPlan =>
      "Ook geen plan en widget (ik ben weg)";
  @override
  String get huisToevoegenNog =>
      "Nog een huis toevoegen";
  @override
  String get jeGegevens =>
      "Nieuwe telefoon";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'De rekenregels zijn openbaar';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Huizen";
  @override
  String get huisToevoegen =>
      "Een tweede huis toevoegen";
  @override
  String get huisToevoegenUitleg =>
      "Bijvoorbeeld een vakantiehuis. Elk huis heeft zijn eigen plaats, panelen, apparaten en logboek.";
  @override
  String get huisToevoegenKnop =>
      "Toevoegen";
  @override
  String get huisNaamDit =>
      "Naam van dit huis";
  @override
  String get huisNaamNieuw =>
      "Naam van het nieuwe huis";
  @override
  String get huisNaamThuis =>
      "Thuis";
  @override
  String get huisNaamVakantie =>
      "Vakantiehuis";
  @override
  String get huisNieuwStart =>
      "Het nieuwe huis begint met dezelfde instellingen, zonder logboek. Kies daarna bij de instellingen ($grpPlaatsPanelen) de plaats en de panelen van dat huis.";
  @override
  String huisWisselMislukt(String name) =>
      "Wisselen lukte niet. Je blijft in $name. Probeer het later opnieuw.";
  @override
  String huisWisselVraag(String name) =>
      "Naar $name gaan? De app start opnieuw met de instellingen en het logboek van dat huis.";
  @override
  String get huisWisselen =>
      "Wisselen";
  @override
  String get huisInGebruik =>
      "In gebruik";
  @override
  String get huisHernoemen =>
      "Naam wijzigen";
  @override
  String get huisVerwijderen =>
      "Huis verwijderen";
  @override
  String huisVerwijderVraag(String name) =>
      "$name verwijderen? De instellingen en het logboek van dat huis gaan weg. Dit kun je niet ongedaan maken.";
  @override
  String huisOpties(String naam) =>
      "Opties voor $naam";
  @override
  String get huisAppBreed =>
      "Taal, meldingen en je aankoop gelden voor alle huizen. Huisgenoten horen bij één huis. Een bestand voor een nieuwe telefoon bevat alle huizen.";
  @override
  String batterijAvond(String kwh) =>
      "Schatting: na de zon geeft je batterij ongeveer $kwh\u00A0kWh voor de avond.";
  @override
  String get batterijWhyTitel =>
      "Zo schatten we je batterij";
  @override
  String get batterijWhyRendement =>
      "Van de zon die erin gaat, komt ongeveer 89% terug: een deel gaat verloren bij het laden, een deel bij het ontladen. Dat getal is van één fabrikant (Tesla Powerwall 3, datasheet 2023). Bij jouw batterij kan het anders zijn.";
  @override
  String get batterijWhyOnzeker =>
      "Dit is een schatting: de zon, je echte verbruik en de stand van je batterij kunnen anders zijn.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Zwembadpomp";
  @override
  String get ogGeneratorKnop =>
      "Generator";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Ik laat de generator $duur draaien ($kw\u00A0kW).";
  @override
  String get ogGeneratorUren =>
      "Hoe lang?";
  @override
  String get ogGeneratorKw =>
      "Hoeveel kW gaat er in de batterij?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Telt op die dag mee als +$kwh\u00A0kWh, op het moment dat de batterij het leegst is. Het zijn jouw eigen getallen.";
  @override
  String ogGenerator(String kwh) =>
      "Generator: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "In %";
  @override
  String get ogInVolt =>
      "In volt";
  @override
  String get ogVoltUitleg =>
      "Meet de spanning als de batterij 6 uur niet heeft geladen en bijna niets heeft geleverd. Bijvoorbeeld 's ochtends vroeg, voor er zon op de panelen staat, met zo veel mogelijk uit. Onder stroom lijkt de batterij leger dan hij is. De tabel is voor natte loodbatterijen bij 25 °C (bron: Trojan). Bij AGM of gel is het een schatting.";
  @override
  String get inAgenda =>
      "Toevoegen aan agenda";
  @override
  String agendaTitel(String apparaat) =>
      "$apparaat aanzetten";
  @override
  String get agendaMislukt =>
      "Geen agenda gevonden op deze telefoon.";
  @override
  String get csvKnop =>
      "Logboek als spreadsheet (CSV)";
  @override
  String get fooiUitleg =>
      "Met een fooi help je de servers te betalen voor het weer, de stroomprijzen en het delen met huisgenoten, en de kosten van het ontwikkelen zelf, zoals GitHub. Zo blijft SunMoment zonder reclame en zonder account, en gratis te gebruiken voor wie niet kan betalen. Een fooi is vrijwillig: je krijgt er niets extra's voor.";
  @override
  String fooiKnop(String prijs) =>
      "Fooi $prijs";
  @override
  String get fooiDank =>
      "Dank je wel voor je fooi.";
  @override
  String get fooiMinder =>
      "Eentje minder";
  @override
  String get fooiMeer =>
      "Eentje meer";
  @override
  String get fooiAantal =>
      "Aantal fooien";
  @override
  String get fooiAantalInPlay =>
      "Meer dan één? Het aantal kies je in het betaalscherm van Google Play.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Je eigen prijs per kWh";
  @override
  String get allInUitleg =>
      "Bij uurprijzen betaal je meer dan de beursprijs. Vul in wat er per kWh bij komt, zoals het op je rekening of in je contract staat: de belasting en de opslag van je leverancier, allebei zonder btw. Dan zie je per beurt wat die kost, in centen. Zonder deze getallen zie je alleen goedkoop en duur. Maak de velden leeg om je prijs te wissen.";
  @override
  String get allInBelasting =>
      "Belasting per kWh (zonder btw)";
  @override
  String get allInOpslag =>
      "Opslag van je leverancier per kWh (zonder btw)";
  @override
  String get allInBtw =>
      "Btw";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Voorbeeld: bij een beursprijs van $beurs per kWh betaal je $prijs per kWh.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag met jouw prijs";
  @override
  String get vergelijkFormule =>
      "Gemiddelde uitrekenen met je eigen prijs";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Gemiddelde van $uren uur die de app kent. Elk uur telt even zwaar mee. Je jaarafrekening is preciezer: daar telt mee wanneer je echt stroom gebruikte.";
  @override
  String get voorproefTitel =>
      "Teruglevering per jaar";
  @override
  String get voorproefVeld =>
      "kWh teruggeleverd vorig jaar (van je jaarafrekening)";
  @override
  String voorproefTekst(String kwh) =>
      "Je levert ${approxKwh(kwh)} per jaar terug.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Met $n ${_plural(n, one: "beurt", other: "beurten")} per week op eigen zon lever je ${approxKwh(kwh)} per jaar minder terug. Dat is een schatting.";
  @override
  String get voorproefStaffels =>
      "Sommige leveranciers rekenen terugleverkosten in stappen (staffels): boven een bepaald aantal kWh betaal je een hoger bedrag. Hoe het bij jou zit, lees je bij je eigen leverancier.";
  @override
  String balkonTitel(int watt) =>
      "Wat geeft $watt W op mijn balkon?";
  @override
  String get balkonUitleg =>
      "Een proefje: je instellingen veranderen niet. De app rekent met gewone zonnepanelen van 430\u00A0Wp per stuk. Kies hieronder hoe sterk je set is.";
  @override
  String get balkonRechtop =>
      "Rechtop (aan het balkonhek)";
  @override
  String get balkonSchuin =>
      "Schuin (op de grond of een plat dak)";
  @override
  String balkonJaar(String kwh) =>
      "In een gewoon jaar ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Vandaag, met het weer van nu: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Dit maken de panelen. Je bespaart alleen op wat je huis op dat moment gebruikt; de rest gaat vaak zonder vergoeding naar het net.";
  @override
  String get balkonNietOpgeslagen =>
      "Dit is een schatting in kWh. Er is niets opgeslagen. De app rekent met een balkon zonder schaduw. Valt er schaduw op, dan is het minder.";
  @override
  String get stroomkaartTitel =>
      "Prijs per uur";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Prijs per uur. Goedkoop: $goedkoop. Duur: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "Met jouw prijs: van ${approx(laag)} tot ${approx(hoog)} per kWh.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Thuis per weekdag";
  @override
  String get weekroosterUitleg =>
      "Bijvoorbeeld maandag thuis en woensdag naar je werk. De droger en machines zonder timer wachten dan tot er iemand thuis is.";
  @override
  String get weekroosterThuis =>
      "Thuis";
  @override
  String get weekroosterWegWisselt =>
      "Weg, tijd wisselt";
  @override
  String weekroosterWegTot(String tijd) =>
      "Weg, thuis vanaf $tijd";
  @override
  String get weekroosterGelijk =>
      "Elke dag hetzelfde";
  @override
  String get huisInstellingenOvernemen =>
      "Neem instellingen over van huisgenoot";
  @override
  String get huisInstellingenVraag =>
      "Instellingen van je huisgenoot overnemen?";
  @override
  String get huisInstellingenUitleg =>
      "Je plaats, dak, apparaten, timers, contract en prijzen, netbeheerder en auto worden die van je huisgenoot. Je meldingen, je taal, „$grpThuisWeg”, je aankoop en de koppeling blijven van jou.";
  @override
  String get huisInstellingenKnop =>
      "Overnemen";
  @override
  String get huisInstellingenKlaar =>
      "Instellingen overgenomen";
  @override
  String get huisInstellingenFout =>
      "Dat lukte niet. Probeer het later nog eens.";
  @override
  String get huisInstellingenDelen =>
      "Je huisgenoten krijgen ook je plaats, dak, apparaten, timers, contract, prijzen en auto, versleuteld. Zo kunnen ze die overnemen. Dat gaat nooit vanzelf. Ze zien ook de naam van deze telefoon.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Mijn instellingen delen met huisgenoten";
  @override
  String wegVanTot(String van, String tot) =>
      "Weg van $van t/\u2060m $tot";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Je bent weg t/\u2060m $tot. Geen plan en geen meldingen tot dan.${offGrid ? " De app houdt alleen de batterij bij." : ""}";
  @override
  String get wegTerug =>
      "Ik ben terug";
  @override
  String get wegWidget =>
      "Je bent weg";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Morgen ben je weg";
  @override
  String get dakPlatLiggend =>
      'Plat liggend (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Plat dak met oost en west? Maak er twee delen van';
  @override
  String get warmtepompVraag =>
      'Warmtepomp voor verwarming';
  @override
  String warmtepompKw(String kw) =>
      'Overdag in de winter ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Een schatting. In de winter gebruikt een warmtepomp ook overdag stroom. Die stroom gaat eerst naar de warmtepomp. Dan blijft er minder zon over voor je apparaten. Op zachtere dagen rekent de app met minder, op warme dagen met niets. Hoeveel hij overdag gebruikt, zie je misschien in de app van je warmtepomp. Tel warm water hier niet mee. Dat vraagt de app bij de boiler.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Vannacht goedkoop: $venster';
  @override
  String get avondmeldingNacht =>
      'Avondmelding: goedkope nacht';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Wat de app verstuurt";
  @override
  String get privacyKopWeer =>
      "Weer";
  @override
  String get privacyKopHuisgenoten =>
      "Huisgenoten";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Geen account. De app stuurt ons niets wat wij kunnen lezen.",
        "Alleen een feedbackbericht dat je zelf verstuurt, komt bij ons aan.",
        "Al je instellingen blijven op je telefoon, behalve als je huisgenoten koppelt. Met een dynamisch contract haalt je telefoon ook het prijsbestand van je prijszone op bij Bunny.net.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Je telefoon vraagt zelf het weer op (data van weerdiensten zoals de Duitse DWD). Zoals bij elk internetverzoek ziet de weerbron je IP-adres.",
        "Je verwachting is gemaakt voor je eigen plek. Je telefoon haalt bij onze eigen weerbestanden bij Bunny.net het weer van een groot gebied op en kiest zelf je plek. Zo weet niemand waar je woont. Zoals bij elk internetverzoek ziet Bunny.net je IP-adres, maar niet je plek of je instellingen.",
        "Bright Sky is alleen een reserve: lukt het niet met onze eigen weerbestanden, dan vraagt een Android-telefoon het weer bij Bright Sky. Die krijgt dan je plaats, afgerond op een gebied van ongeveer 10 km. Niet op iPhone en iPad.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Alleen als je je huisgenoten koppelt.",
        "Dan gaan je lijstje (welk apparaat je wanneer aanzette) en de instellingen van je huis (plaats, dak, apparaten, contract) versleuteld via ons kleine script bij Bunny.net. Ook gaat mee bij welk apparaat je vandaag op „Al gedaan” tikte. Dat telt niet als besparing.",
        "Wij kunnen het niet lezen. Een huisgenoot neemt je instellingen alleen over als die zelf op de knop tikt, nooit vanzelf.",
      ];
  @override
  String get privacyAllesLezen =>
      "Alles lezen";
  @override
  String get beloftesKop =>
      "Beloftes die je kunt controleren";
  @override
  String get belofteAccount =>
      "Geen account";
  @override
  String get belofteAccountCheck =>
      "Je maakt bij ons geen account aan en logt nooit bij ons in.";
  @override
  String get belofteTracking =>
      "Geen volgsoftware";
  @override
  String belofteTrackingCheck(String online) =>
      "In „$online” zie je de laatste verzoeken van de app, en waarheen.";
  @override
  String get belofteData =>
      "Je gegevens zijn van jou";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: al je gegevens in één bestand.";
  @override
  String get belofteSom =>
      "Elke besparing heeft een som";
  @override
  String get belofteSomCheck =>
      "Tik op de (i) naast een besparing.";
  @override
  String get belofteOnafhankelijk =>
      "Onafhankelijk";
  @override
  String get belofteOnafhankelijkCheck =>
      "Geen afspraken met energiebedrijven. Geen reclame, geen abonnement.";
  @override
  String get helpVerbeterenTitel =>
      "Help SunMoment verbeteren";
  @override
  String get helpVerbeterenKort =>
      "Stuur een paar getallen. Je ziet ze eerst zelf.";
  @override
  String get helpVerbeterenUitleg =>
      "SunMoment heeft geen volgsoftware. Wil je helpen? Stuur dan deze getallen. Je ziet ze hieronder, precies zoals ze in de mail komen. Er gaat niets vanzelf: je verstuurt de mail zelf, en je kunt eerst iets weghalen.";
  // end r4-s

  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Alles is gratis voor jou";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Je hebt geen zonnepanelen en je betaalt de hele dag dezelfde prijs. Dan valt er niets te ontgrendelen: alles in de app blijft gratis. Komen er panelen, goedkope uren of uurprijzen bij? Dan start je hier zelf de gratis proef van $dagen dagen."
      : "Je hebt geen zonnepanelen en je betaalt de hele dag dezelfde prijs. Dan valt er niets te ontgrendelen: alles in de app blijft gratis. Komen er panelen, goedkope uren of uurprijzen bij? Dan begint de gratis proef van $dagen dagen.";
  @override
  String get koopMens =>
      "Met je aankoop betaal je het weerbericht en blijft de app zonder reclame en zonder SunMoment-account.";
  @override
  String get vergelijkEenUitleg =>
      "Je betaalt de hele dag dezelfde prijs. Zou een contract met goedkope uren je geld schelen? Vul de prijzen in van een aanbod dat je zelf hebt gevonden.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "Jouw prijs nu: $prijs per kWh.";
  @override
  String get vergelijkGoedkoop =>
      "Prijs in de goedkope uren, alles erbij";
  @override
  String get vergelijkDuur =>
      "Prijs in de dure uren, alles erbij";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Vul eerst je eigen prijs per kWh in. Dan kan de app vergelijken.";
  @override
  String get vergelijkEenAltijd =>
      "Met deze prijzen is je eigen prijs altijd goedkoper.";
  @override
  String get vergelijkUrenAltijd =>
      "Met deze prijzen is een contract met goedkope uren altijd goedkoper. Zelfs de prijs in de dure uren is lager dan je eigen prijs.";
  @override
  String vergelijkDrempel(int procent) =>
      "Goedkope uren schelen pas geld als je meer dan ${percent(procent)} van je stroom in de goedkope uren gebruikt.";
  @override
  String get vergelijkUurUitleg =>
      "Je hebt een contract met uurprijzen. Vergelijk wat je gemiddeld betaalde met één vaste prijs.";
  @override
  String get vergelijkGemiddeld =>
      "Gemiddeld betaald per kWh, alles erbij (van je rekening)";
  @override
  String get vergelijkVast =>
      "Vaste prijs om mee te vergelijken, alles erbij";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Met uurprijzen betaalde je ${approx(verschil)} per kWh minder dan deze vaste prijs.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Deze vaste prijs is ${approx(verschil)} per kWh lager dan wat je met uurprijzen betaalde.";
  @override
  String get vergelijkGelijk =>
      "Met deze prijzen is het ongeveer even duur.";
  @override
  String get vergelijkZonderPrijzen =>
      "Vul hierboven beide prijzen in, dan vergelijkt de app.";
  @override
  String get vergelijkGrens =>
      "Alleen de prijs per kWh telt hier. Vaste kosten per maand en kortingen tellen niet mee; vergelijk die zelf. De app noemt geen leveranciers.";
  @override
  String get prijzenVeranderdTitel =>
      "Zijn je prijzen veranderd?";
  @override
  String get prijzenVeranderdTekst =>
      "Prijzen kunnen veranderen, bijvoorbeeld in een nieuw jaar of met een nieuw contract. Kijk even op je laatste rekening. Met de juiste prijzen kloppen de bedragen in de app.";
  @override
  String get prijzenNakijken =>
      "Prijzen nakijken";
  @override
  String get prijzenKloppen =>
      "Klopt nog";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${datumKort(d)} ${d.year}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Regels en bedragen voor je land laatst nagekeken op ${datumEind(datumMetJaar(d))}";
  @override
  String get stroomEnPrijs =>
      'Stroom en prijs';
  @override
  String get zonnepanelenGeen =>
      'Zonnepanelen: geen';
  @override
  String get geenAuto =>
      'Geen auto';
  @override
  String autoKort(int phases, int amps) =>
      _plural(phases, one: 'Auto: $phases fase, $amps\u00A0A', other: 'Auto: $phases fasen, $amps\u00A0A');
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => "2 auto's";
  @override
  String get kwhPerBeurtVraag =>
      'Hoeveel stroom gebruikt één beurt?';
  @override
  String kwhStandaard(String v) =>
      'Weet je het niet? Laat het op $v.';
  @override
  String get drogerSoortVraag =>
      'Wat voor droger heb je?';
  @override
  String get drogerCondens =>
      'Condens- of afvoerdroger';
  @override
  String get drogerWarmtepomp =>
      'Warmtepompdroger';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'Een warmtepompdroger gebruikt veel minder stroom. We rekenen met ${approx(kwh)} per beurt. Dat is een schatting: weet je het precies, pas het hieronder aan.';
  @override
  String get stilleUrenUitleg =>
      'De app plant geen beurt in deze uren, ook niet als stroom dan het goedkoopst is. Handig als je buren hebt.';
  @override
  String get stilleUrenVan =>
      'Van';
  @override
  String get wakkerUrenTitel =>
      'Wanneer ben je wakker?';
  @override
  String get stilleUren2Titel =>
      'Ook een rustblok overdag';
  @override
  String get stilleUrenTot =>
      'Tot';
  @override
  String get resetTitel =>
      'Eén instelling teruggezet';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'De app kon bij het starten één instelling niet lezen. Die staat weer zoals in het begin. Kijk even in Instellingen of alles klopt.' : 'De app kon bij het starten één instelling niet lezen, bij „$groep”. Die staat weer zoals in het begin. Kijk daar even in Instellingen of alles klopt.';
  // r4-c
  @override
  String get crashKaartTitel => 'Er ging iets mis';
  @override
  String get crashKaartTekst =>
      'Wil je een rapport sturen? Je ziet eerst wat erin staat. Er gaat niets vanzelf weg.';
  @override
  String get crashKaartKnop => 'Rapport bekijken';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Vandaag niet';
  @override
  String get vandaagNietAlle => 'Alle: vandaag niet';
  @override
  String get alGedaanNietOpZon => 'Al gedaan (niet op zon)';
  @override
  String get alGedaanTeltNiet => 'Al gedaan, niet op zon. Niet als besparing geteld.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: vandaag niet of al gedaan';
  @override
  String drogerMorgen(String tijd) => 'Morgen om $tijd past de droger wel in de zon.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'In de winter krijg je op zondagavond de beste wasdag van de week, als die er is. En op een zonnige dag \'s ochtends een melding.';
  @override
  String get meldingAvondSub =>
      'De avond vóór een zonnige dag: wat je klaarzet voor morgen.';
  @override
  String meldingGemist(int n) =>
      'Je ochtendmelding kwam de afgelopen dagen $n keer niet. Vaak houdt de telefoon de app tegen om batterij te sparen.';
  @override
  String get balkUitlegKnop => 'Wat betekenen de balkjes?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Zon en temperatuur';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Vandaag vooral zon tussen $from en $to.'
          : 'Morgen vooral zon tussen $from en $to.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Vandaag weinig zon.' : 'Morgen weinig zon.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Het wordt tot $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'tot $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Hang je de was buiten? Zon en warmte helpen. Of het gaat regenen, weet de app niet.';
  @override
  String somInJaar(int jaar, String som) => 'In $jaar: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Je gegevens in één bestand';
  @override
  String get verhuisUitleg =>
      'Zet je instellingen en je logboek in één bestand. Stuur het naar jezelf, bijvoorbeeld per mail of naar je cloud. Open het daarna hier op je nieuwe telefoon. Het bestand is ook een kopie van je gegevens die je kunt lezen.\n\nIn het bestand staat je woonplaats. Deel het dus alleen met jezelf. Gebruik je de app samen met huisgenoten? Koppel de nieuwe telefoon dan opnieuw. Je aankoop herstel je met „$herstelKnop” bij $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Bestand maken en delen';
  @override
  String get verhuisOpenen =>
      'Bestand openen';
  @override
  String get verhuisVervangVraag =>
      'Gegevens overzetten?';
  @override
  String get verhuisOverzetten =>
      'Overzetten';
  @override
  String get verhuisKlaar =>
      'Klaar: je gegevens staan nu op deze telefoon.';
  @override
  String get verhuisFoutGeenBestand =>
      'Dit is geen bestand van SunMoment.';
  @override
  String get verhuisFoutNieuwer =>
      'Dit bestand komt van een nieuwere versie van SunMoment. Werk de app eerst bij.';
  @override
  String get verhuisFoutKapot =>
      'Dit bestand is beschadigd. Kies een ander bestand van SunMoment, zoals een oudere back-up, of maak een nieuw bestand.';
  @override
  String get verhuisGeenDeelscherm =>
      'Delen lukt niet op deze telefoon.';
  @override
  String get verhuisHuizenOntbreken =>
      "Let op: alleen het huis in gebruik staat in dit bestand.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: mijn gegevens';
  @override
  String get verhuisNotitie =>
      'Je instellingen en logboek uit SunMoment. Open SunMoment op je nieuwe telefoon en tik op het eerste scherm op „$alElders → $verhuisStart”. Of later: $instellingen → $grpApp → $jeGegevens. Er staat je woonplaats in: deel het alleen met jezelf.';
  @override
  String get verhuisStart =>
      'Nieuwe telefoon of een back-up? Zet je gegevens terug';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Schaduw op je balkonpaneel?'
      : 'Schaduw op je dak?';
  @override
  String get schaduwUitleg =>
      'Staat er een boom of een huis voor de zon? Kies tot hoe laat of vanaf hoe laat je panelen in de schaduw liggen. In die uren rekent de app alleen met licht van de lucht, niet met de zon zelf. Schaduw verschuift met de seizoenen, dus dit is een schatting.';
  @override
  String get schaduwTot =>
      'Schaduw tot ongeveer';
  @override
  String get schaduwVanaf =>
      'Schaduw vanaf ongeveer';
  @override
  String get schaduwGeen =>
      'Geen';
  @override
  String ampSpoken(int amps) => '$amps ampère';
  @override
  String kwhSpoken(int kwh) => '$kwh kilowattuur';
  @override
  String get autoKlaarVraag =>
      'Hoe laat moet de auto vol zijn?';
  @override
  String get autoKwhVraag =>
      'Hoeveel laad je meestal?';
  @override
  String get autoKwhUitleg =>
      'Ongeveer hoeveel kWh er bij een gewone laadbeurt in de accu bij komt. Veel auto\'s en laadpalen tonen dit na het laden. Weet je het niet, dan noemt de app het hele goedkope blok.';
  @override
  String get autoKwhWeetNiet =>
      'Weet ik niet';
  @override
  String get autoKwhAnders =>
      "Ander aantal";
  @override
  String get autoZelfZetten =>
      'De app start het laden niet zelf. Zet deze tijd in de app van je auto of op je laadpaal.';
  @override
  String get autoTijdMaaktNietUit =>
      'Auto: de prijzen verschillen nauwelijks per uur. Het tijdstip maakt voor je rekening (bijna) niet uit.';
  @override
  String get autoPrijzenNogNiet =>
      "Auto: de uurprijzen tot het uur dat de auto vol moet zijn, zijn er nog niet. Ze komen meestal in de loop van de middag of avond.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Je instellingen en je logboek op deze telefoon worden vervangen door die uit het bestand.'
      : 'Je instellingen en je logboek op deze telefoon worden vervangen door die uit het bestand van ${datumEind(datum)}';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'Je huisgenoten merken dit: de beurten van deze telefoon worden vervangen.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Alleen het huis $naam wordt vervangen. Je andere huizen blijven zoals ze zijn.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "De andere huizen uit het bestand komen er niet bij: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "De andere huizen uit het bestand komen erbij: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Auto: laad van $from tot $to. Dan is stroom het goedkoopst.'
          : 'Auto: laad van $from tot $to ($kwh\u00A0kWh). Dan is stroom het goedkoopst.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Auto: tot $to is stroom elk uur even goedkoop. Laad wanneer het je uitkomt.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Auto: laad van $from tot $to ($kwh\u00A0kWh). De goedkope uren alleen zijn daarvoor te kort.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Auto: tot $to is er te weinig tijd voor $kwh\u00A0kWh. Laad van $from tot $to.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Daarin past ongeveer $fits\u00A0kWh. Wil je meer? Zet bij $waar de tijd waarop de auto vol moet zijn later.';
  // top10-c
  @override
  String get feedbackZin =>
      'Deze zin klopt niet';
  @override
  String get feedbackZinUitleg =>
      'Staat er een zin in de app die niet klopt of raar leest? Schrijf hem hieronder over en zet erbij hoe het beter is. Je taal en de namen van de laatste schermen gaan mee; je ziet ze hieronder.';
  @override
  String get feedbackZinSjabloon =>
      'De zin in de app:\n\nZo is het beter:\n';
  @override
  String get maandDelenTip =>
      'Delen als plaatje';
  @override
  String get deelPlaatjeUitleg =>
      'Dit plaatje deel je. Er staat geen naam of woonplaats op.';
  @override
  String get deelOpPlay =>
      'SunMoment · op Google Play';
  @override
  String get deelInAppStore =>
      'SunMoment · in de App Store';
  @override
  String get weerdataKortZonder =>
      'Weer: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Vanaf ${weekdagLang(weekday)} wordt je batterij krap.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Vanaf ${weekdagLang(weekday)} wordt je batterij krap. Doe de was liever op ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Een kWh kost dan $at, op een gewoon moment $normal. Dat is niet goedkoper, dus de app telt hier geen besparing.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Winter: weinig zon';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Je balkonset krijgt tot ongeveer ${maandNaam(maand)} weinig zon. Op een zonnige dag zie je hier nog steeds het beste moment.'
      : 'Je panelen krijgen tot ongeveer ${maandNaam(maand)} weinig zon. Op een zonnige dag zie je hier nog steeds het beste moment.';
  @override
  String netTip(String van, String tot) =>
      "Fijn voor het net: gebruik tussen $van en $tot zo weinig stroom als het kan. Licht, tv en laptop zijn geen probleem.";
  @override
  String get netTipBron =>
      'Bron: Rijksoverheid';
  @override
  String get opentInBrowser =>
      'Opent in je browser';
  @override
  String get nieuwTitel =>
      'Wat is er nieuw';
  @override
  String get nieuwTekst =>
      "Je kunt nu je meter, omvormer of thuisbatterij koppelen, meestal in je eigen wifi. Dan zie je wat er nu echt gebeurt, ook in grafieken onder „$meerKnop”.";
  @override
  String get onlineTitel =>
      'Wat deed de app online?';
  @override
  String get onlineUitleg =>
      'De laatste 50 keer dat de app iets van internet haalde of iets verstuurde. Deze lijst blijft op je telefoon. Staat er „Niet gelukt”? Dat is normaal als je even geen internet had. De app probeert het later opnieuw. Bunny.net en Bright Sky zijn de servers waar de app het weer en de prijzen ophaalt. Niet in deze lijst: kopen, fooi en beoordelen. Die regelt je telefoon zelf met Google Play of de App Store.';
  @override
  String get onlineLeeg =>
      'Nog niets.';
  @override
  String get onlineWissen =>
      "Lijst wissen";
  @override
  String get onlineVaakGelezen =>
      "Wat de app elke minuut online leest, zoals een apparaat via internet, staat hier alleen de laatste 10 keer.";
  @override
  String get onlineWeerBestanden =>
      'Weer (eigen weerbestanden, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Weer (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Stroomprijzen (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Nettarief (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Gestuurd: een groot gebied rond je plaats (ongeveer zo groot als een land). Niet waar je woont.';
  @override
  String get onlineStuurtPlaats =>
      'Gestuurd: je plaats, afgerond op ongeveer 10 km, en de datum';
  @override
  String get onlineStuurtZone =>
      'Gestuurd: je prijszone en de datum';
  @override
  String get onlineStuurtNetbedrijf =>
      'Gestuurd: je netbeheerder';
  @override
  String get onlineStuurtNiets =>
      'Gestuurd: niets over jou';
  @override
  String get onlineStuurtHuis =>
      'Gestuurd: een willekeurige code van je huishouden en van deze telefoon (niet je telefoonnummer), en een controlegetal. De rest is versleuteld.';
  @override
  String get onlineGelukt =>
      'Gelukt';
  @override
  String get onlineNietNieuw =>
      'Gelukt, niets nieuws';
  @override
  String get onlineMislukt =>
      'Niet gelukt';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Terugleverkosten per kWh';
  @override
  String get tariefKostenVraag =>
      'Wat betaal je per kWh die je teruglevert? Betaal je niets, laat het dan leeg.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'Dat is meer dan je stroomprijs. Bedoel je $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Zolang je saldeert, scheelt elke kWh die je zelf gebruikt, je terugleverkosten: zo\'n $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Zolang je saldeert, levert de timer weinig op. Betaal je terugleverkosten? Vul ze in bij „Je stroomprijs”.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'Met jouw tarief scheelt elke kWh die je zelf gebruikt, nu $now (terugleverkosten), en vanaf $fromYear $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'Met jouw tarief: stroom kopen kost $prijs per kWh, terugleveren levert $terug op en kost $kosten. Elke kWh die je zelf gebruikt, scheelt dus $verschil.';
  @override
  String somSalderenKosten(String kosten) =>
      'Zolang je saldeert, wordt wat je teruglevert weggestreept tegen wat je afneemt. Maar terugleverkosten betaal je over alles wat je teruglevert. Elke kWh die je zelf gebruikt, scheelt dus $kosten.';
  @override
  String get bronTerugleverkosten =>
      'Terugleverkosten: het bedrag dat je zelf invulde, van je jaarafrekening of tarievenoverzicht.';
  @override
  String get waarom => 'Waarom?';
  @override
  String get waaromMoment => 'Waarom dit moment?';
  @override
  String waaromVan(String naam) => '$naam: waarom dit moment?';
  @override
  String get zoRekenenWe => 'Zo rekenen we';
  @override
  String get bronnenKop => 'Bronnen';
  @override
  String get weerBronHint => 'Toont de weerbron';
  @override
  String get alleBronnen => 'Alle bronnen';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'Op een gewoon moment (een start tussen $van en $tot) is dat gemiddeld ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'De app vergelijkt starttijden per half uur en kiest de start waarop de zon de beurten het meest dekt.';
  @override
  String get regelNaWas => 'De droger start pas als de wasmachine klaar is.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Hij past niet meer in het zonnigste deel van de dag. Daarna dekt de zon nog ${approxPercent(pct)}; vanaf ${percent(min)} plant de app hem toch.';
  @override
  String get regelNaElkaar =>
      'Twee apparaten warmen nooit tegelijk op: de volgende start na het opwarmen van de vorige.';
  @override
  String regelTimerPast(String uren) =>
      'Je timer kan hooguit $uren vooruit; dit moment valt daarbinnen.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Je timer kan hooguit $uren vooruit. Daarom zet je hem vanaf $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Je gaf aan dat er overdag iemand thuis is.'
      : 'Je gaf aan dat er overdag niemand thuis is. Dan start de timer de beurt, en de droger draait alleen als er iemand thuis is.';
  @override
  String regelThuiskomst(String tijd) =>
      'Je komt rond $tijd thuis: dan is de beurt net klaar.';
  @override
  String get regelOffGrid =>
      'Off-grid: de app plant alleen wat je batterij en omvormer aankunnen.';
  @override
  String waaromSchatting(String tijd) =>
      'Schatting uit het weerbericht van $tijd. Hoe verder vooruit, hoe onzekerder.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'Op het beste moment geven je panelen maar ${approxKwh(kwh)} meer eigen zon dan op een gewoon moment. Onder $grens\u00A0kWh noemt de app geen tijd.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      '$dag kan een was ${approxKwh(kwhDag)} eigen zon krijgen, ${isToday ? 'vandaag' : 'morgen'} ${approxKwh(kwhNu)}. De app zegt alleen „bewaar” als een latere dag minstens $grens\u00A0kWh meer geeft.';
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'Met jouw tarief: stroom kopen kost $prijs per kWh, terugleveren levert $terug op. Elke kWh die je zelf gebruikt, scheelt dus $verschil.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Je hebt geen eigen tarief ingevuld. De app rekent met de schatting voor je land: een kWh die je zelf gebruikt, scheelt $bereik. We nemen de lage kant: $laag.';
  @override
  String get bronSchatting =>
      'Schatting voor je land: eigen onderzoek van SunMoment naar stroomprijzen en terugleververgoedingen (oktober–november 2026).';
  @override
  String get somNietGeteld =>
      'Niet meegeteld: de rest van je stroomverbruik, en wat een thuisbatterij doet.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Alleen beurten die je markeerde met „$aan” of „$timer” tellen mee.';
  @override
  String somBeurten(int n, String kwh) =>
      '${_plural(n, one: '$n beurt', other: '$n beurten')}: samen ${approxKwh(kwh)} extra door het tijdstip.';
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Gewoon moment ($van\u2060–\u2060$tot): gemiddeld $prijs per kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'Je gewoonte ($uren): gemiddeld $prijs per kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam op het geplande moment: gemiddeld $prijs per kWh.';
  @override
  String get somPrijzenEigen => 'Prijzen: die je zelf invulde.';
  @override
  String somPrijzenVast(String bron) =>
      'Prijzen: de vaste prijzen bij deze uren ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Vandaag" : "Morgen"} tussen $van en $tot is er kans op een negatieve prijs. Het is een schatting, dus niet zeker. Moet er toch iets draaien? Dan is dat een goed moment.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Er is nu kans op een negatieve prijs, tot $tot. Het is een schatting, dus niet zeker. Moet er toch iets draaien? Dan is nu een goed moment.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "Tussen $van en $tot is er kans op een negatieve prijs: terugleveren kan je dan geld kosten. Gebruik dan zoveel mogelijk zelf.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Geschatte prijs tijdens de beurt: gemiddeld $prijs per kWh, waarschijnlijk tussen $lo en $hi. Op een gewoon moment ($van\u2060–\u2060$tot) die dag: gemiddeld $gewoon. Een schatting, geen beursprijs.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Beursprijs tijdens de beurt: gemiddeld $prijs per kWh. Op een gewoon moment ($van\u2060–\u2060$tot) die dag: gemiddeld $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'Met het nettarief van je netbeheerder, zonder belasting en de opslag van je leverancier.'
      : 'Zonder belasting, netkosten en de opslag van je leverancier.';
  @override
  String regelWakker(String van, String tot) =>
      'Wat je zelf aanzet en de droger, plant de app alleen tussen $van en $tot.';
  @override
  String get regelGoedkoopst =>
      'De app kiest het goedkoopste moment dat nog kan.';
  @override
  String get somGoedkoopBeurt =>
      'Per beurt kijken we naar het prijsverschil: de prijs waarmee we vergelijken, min de prijs op het moment zelf. Dat verschil keer de kWh van de beurt is je besparing. We rekenen met je eigen prijzen van het moment dat je hem markeerde.';
  @override
  String get somTip => 'Per tip: de kWh uit de bron × je eigen prijs.';
  @override
  String somMetUren(String som) => 'Met je goedkope uren: $som';
  @override
  String somMetEenPrijs(String som) => 'Met één prijs: $som';
  @override
  String somOpZon(String som) => 'Op eigen zon: $som';
  @override
  String somGoedkoopTips(String geld) => 'Goedkope uren en tips: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Zon: ${approxKwh(zon)}. Vast verbruik: ${approxKwh(vast)}. Geplande beurten: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Batterij: ${approxKwh(begin)} aan het begin van de dag, ${approxKwh(eind)} aan het eind.';
  @override
  String ogSomKrap(String reserve) =>
      'Krap betekent: de batterij is aan het eind van de dag onder ${approxKwh(reserve)}, of raakt leeg. Zo veel houdt de app zelf over als reserve.';
  @override
  String get taalLandWijzig => 'Wijzig';
  @override
  String get beveiligingMail =>
      'Beveiligingsprobleem? Mail ons.';
  @override
  String get meldingAanzetten => 'Zet aan';
  @override
  String get urenOntbreken =>
      'Kies nog welke uren goedkoper zijn. Tot dan rekent de app met één prijs.';
  @override
  String urenVerlopen(String naam) =>
      'De app weet niet zeker of je uren ($naam) nog kloppen. Werk de app bij, of vul je goedkope uren zelf in. Tot dan rekent de app met één prijs.';
  @override
  String get urenKiezen =>
      'Kies je goedkope uren';
  @override
  String get uurprijzenNogNiet =>
      "De uurprijzen voor deze dag zijn er nog niet. Die van morgen komen meestal in de loop van de middag of avond.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Er is geen verbinding, dus de uurprijzen voor deze dag zijn niet binnengekomen.";
  @override
  String dektMetZon(int pct) => 'Dekt ${approxPercent(pct)} met zon.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} zon';
  @override
  String morgenTijd(String tijd) => 'morgen $tijd';
  @override
  String startMorgenRond(String tijd) => 'Start morgen rond $tijd';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'Je netbeheerder ligt in Oost-Denemarken (DK2), je plaats in West-Denemarken (DK1). De app gebruikt de prijzen van je netbeheerder.'
      : 'Je netbeheerder ligt in West-Denemarken (DK1), je plaats in Oost-Denemarken (DK2). De app gebruikt de prijzen van je netbeheerder.';
  @override
  String get teWeinigZonKort =>
      'Je panelen leveren te weinig voor je apparaten.';
  @override
  String get huisOnder16 =>
      'Ben je jonger dan 16? Vraag het dan eerst aan een ouder.';
  @override
  String get huisQrUitleg =>
      'Naast elkaar? Scan deze code met de andere telefoon: $huisHebCode → $huisScan.';
  @override
  String get huisQrLabel =>
      'Code als QR-code. Scan hem met de andere telefoon';
  @override
  String get huisScan =>
      'Scan de code';
  @override
  String get huisScanUitleg =>
      'Richt de camera op de QR-code op de andere telefoon.';
  @override
  String get huisGeenCamera =>
      'De camera werkt hier niet. Plak of typ de code.';
  @override
  String get kwhWatIs =>
      'Wat is kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'kWh is een hoeveelheid stroom. Eén wasbeurt telt de app als ongeveer $wasKwh\u00A0kWh.';
  @override
  String get zonBalkUitleg =>
      'Hoe langer het balkje, hoe meer zon die dag.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'Je panelen leveren ${isToday ? 'vandaag' : 'morgen'} te weinig voor je apparaten. Zet ze aan wanneer het jou uitkomt.';
  @override
  String get zonVergelijk =>
      clockTexts('Vergeleken met een gewoon moment tussen 07:00 en 22:00: alleen de extra stroom van je eigen zon telt als besparing.');
  @override
  String get checkMeldingKlaar => 'De volgende melding staat klaar';
  @override
  String get checkMeldingGeen =>
      'Er staat nu geen melding klaar. Dat is normaal als er geen goed moment aankomt, of als het geen meldingsdag is in je ritme.';
  @override
  String get checkGeplandGeenPanelen =>
      'Geen ochtendmelding gepland. Dat is normaal als er vandaag geen goedkoop moment meer komt, of als vandaag geen meldingsdag is in je ritme.';
  @override
  String proefStartKort(int dagen) =>
      'De proef start als je op de knop tikt en duurt $dagen dagen.';
  @override
  String get plaatsVraag =>
      'Waar woon je?';
  @override
  String get apparatenVraag =>
      'Welke apparaten gebruik je?';
  @override
  String get meldingGoedkoop =>
      'Stuur me een melding over de goedkope uren';
  @override
  String get ogOpHetNet =>
      'Aangesloten op het net';
  @override
  String get koopGeeftJe =>
      'Als je één keer betaalt, krijg je:';
  @override
  String get netbedrijfGeen =>
      'Geen netbeheerder met deze naam.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'Vergeleken met je gewoonte: de gemiddelde prijs van $uren op die dag.';
  @override
  String planScheeltGewoonte(String money) =>
      "Vergeleken met je gewoonte scheelt dit plan je zo'n $money";
  @override
  String get netbedrijfVraag =>
      'Je netbeheerder';
  @override
  String get netbedrijfHint =>
      'De naam staat op je rekening.';
  @override
  String get netbedrijfZoek =>
      'Zoeken';
  @override
  String get netbedrijfNietGeladen =>
      'De lijst kon niet worden geladen. Controleer je internet en probeer het opnieuw.';
  @override
  String get contractCheckTitel =>
      'Past je contract bij je?';
  @override
  String get contractCheckKanNiet =>
      'Past je contract bij je? Dat kan de app voor dit contract nog niet uitrekenen.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Beurten vorige maand: $beurten. Met je contract met goedkope uren kostten ze ${approx(eigen)}, met één prijs ${approx(een)}.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Beurten sinds $sinds: $beurten. Met je goedkope uren kostten ze ${approx(eigen)}, met één prijs ${approx(een)}.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Beurten vorige maand: $beurten van $nodig. De contractcheck verschijnt vanaf $nodig beurten.';
  @override
  String get contractCheckPast =>
      'Voor deze apparaten past je contract.';
  @override
  String get contractCheckNiet =>
      'Voor deze apparaten was één prijs goedkoper geweest.';
  @override
  String get contractCheckScope =>
      'Alleen voor je wasmachine, vaatwasser en droger. De rest van je stroom telt niet mee.';
  @override
  String get prijsEenVergelijk =>
      'Eén prijs de hele dag (om te vergelijken)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Melding als het goedkoop wordt';
  @override
  String get nuGoedkoopUitleg =>
      'Als de goedkope uren beginnen en je machine nog niet aanstaat.';
  @override
  String get nuGoedkoopTitel =>
      'Nu goedkoop';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Goed moment voor: $apparaten. Goedkoop tot $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Probeer SunMoment $dagen dagen gratis';
  @override
  String proefStartUitleg(int dagen) =>
      'De proef start als je op de knop tikt en duurt $dagen dagen. Daarna blijft alleen het zonnigste moment van vandaag gratis.';
  @override
  String get proefStartDicht =>
      'Na de proef heb je hiervoor de volledige versie nodig:';
  @override
  String proefStartPrijs(String prijs) =>
      'De volledige versie kost $prijs. Je betaalt één keer, geen abonnement.';
  @override
  String proefStartKnop(int dagen) =>
      'Start $dagen dagen gratis';
  @override
  String proefGestart(int dagen) =>
      'Je proef is gestart: $dagen dagen alles open.';
  @override
  String proefUitlegVast(int dagen) =>
      'De proef duurt $dagen dagen, vanaf de dag dat je hem startte.';
  @override
  String get winkelWegIos =>
      'De App Store is nu niet bereikbaar. Open de App Store, kijk of je bent ingelogd en probeer het dan opnieuw.';
  @override
  String get geenAankoopIos =>
      'Geen aankoop gevonden op dit Apple-account.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Laatst vanzelf bijgewerkt: $tijd. Open SunMoment af en toe, dan blijven je meldingen kloppen.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'De melding van $tijd is nog niet gekomen.';
  @override
  String get hulpIntroIos =>
      'Zo zorg je dat je meldingen blijven komen:';
  @override
  List<String> get hulpStappenIos => const [
        'Open SunMoment af en toe. Dan zet de app de meldingen voor de komende dagen klaar.',
        'Controleer of meldingen aanstaan: Instellingen → Meldingen → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Zet Ververs op achtergrond aan: Instellingen → Algemeen → Ververs op achtergrond → SunMoment. De energiebesparingsmodus zet dit even stil.',
      ];
  @override
  // "beginscherm": the word Apple uses on iPhone; Android says
  // "startscherm" (widgetPinUitleg). Kept on purpose (18 November 2026).
  String get widgetPinUitlegIos =>
      'Houd een leeg plekje op je beginscherm ingedrukt. Voeg dan de widget van SunMoment toe.';
  @override
  String get vooruitTitel =>
      'Vandaag misschien zon';
  @override
  String get vooruitTekst =>
      'Het weerbericht is oud. Open SunMoment, dan zie je het plan van vandaag.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'In je proef: ${[
        if (beurten > 0) _plural(beurten, one: '$beurten beurt', other: '$beurten beurten'),
        if (tips > 0) _plural(tips, one: '$tips tip', other: '$tips tips'),
      ].join(' en ')}, ${approxKwh(kwh)} gebruikt${geld == null ? '' : '. Dat scheelde je naar schatting $geld.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Nog $approxPrefix${_plural(beurten, one: '$beurten beurt', other: '$beurten beurten')}, dan heb je de $prijs terugverdiend.';
  @override
  String proefAlTerug(String prijs) =>
      'Dat is naar schatting al meer dan de $prijs die SunMoment kost.';
  @override
  String get terugverdiendTitel =>
      'SunMoment heeft zich naar schatting terugverdiend';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Sinds je begon scheelde het je ${approx(bespaard)}. SunMoment kostte $prijs.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Zo werkt het: de app kiest de zonnigste dagen, zo\'n 2 of 3 per week, ${timer ? 'en zegt op hoeveel uur je de timer zet' : 'en zegt hoe laat je je apparaat aanzet'}. Grijze dag? Dan zegt hij of wachten loont.${knop ? ' Tik op „${timer ? timerGezet : gedaan}” als je het doet; meer hoef je niet te onthouden.' : ''}'
      : 'Zo werkt het: elke dag zie je wat je vandaag kunt doen om te besparen. Tik op de knop als je het doet: dan telt de app wat je bespaart.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Vandaag goedkoop' : 'Morgen goedkoop'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Het tijdstip maakt niet uit';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Batterij vanavond ${approxPercent(pct)}' : 'Batterij morgenavond ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'Voor jouw stroomprijs maakt het tijdstip niet uit. Daarom stuurt de app geen meldingen.';
  @override
  String get ritmeElkeDag => 'Elke dag';
  @override
  String get panelenOngeveer => 'Ongeveer hoeveel panelen?';
  @override
  String panelenGeschat(String panelen) =>
      'Dan rekent de app met $panelen. Het plan is dan een schatting.';
  @override
  String get meerDetails => 'Meer details';
  @override
  String get meesteZon => 'meeste zon';
  @override
  String get panelenVraag =>
      'Heb je zonnepanelen?';
  @override
  String get contractVraag =>
      'Hoe betaal je je stroom?';
  @override
  String get contractEen =>
      'De hele dag dezelfde prijs';
  @override
  String get contractVast =>
      'Goedkoper op vaste uren';
  @override
  String get contractUur =>
      'Elk uur of kwartier een andere prijs';
  @override
  String get contractHint =>
      "Kijk op je rekening. Twee verschillende prijzen per kWh (normaal en dal, of dag en nacht): goedkoper op vaste uren. Eén prijs, of twee keer dezelfde prijs: de hele dag dezelfde prijs.";
  @override
  String get contractDk =>
      clockTexts('Bijna elke netbeheerder rekent van 17:00 tot 21:00 meer. Daar houdt de app rekening mee.');
  @override
  String get contractUurGeen =>
      "Uurprijzen voor jouw plek kan de app niet tonen. Kijk daarvoor in de app van je leverancier.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "De app toont hier voorlopig geen uurprijzen meer: we mogen die prijzen niet meer gebruiken. Kijk daarvoor in de app van je leverancier.";
  @override
  String get welkeUren =>
      'Welke uren zijn goedkoper?';
  @override
  String get eigenUren =>
      'Mijn eigen uren';
  @override
  String get goedkoopVan =>
      'Goedkoop vanaf';
  @override
  String get goedkoopTot =>
      'tot';
  @override
  String get weekendGoedkoop =>
      'Het hele weekend goedkoop';
  @override
  String get extraBlok =>
      'Nog een goedkoop blok';
  @override
  String get weekendEigenUren =>
      'Andere goedkope uren in het weekend';
  @override
  String get seizoenEigenUren =>
      'Andere goedkope uren in de zomer of de winter';
  @override
  String get seizoenUitleg =>
      'Kies de maanden met andere uren. In de andere maanden gelden de uren hierboven.';
  @override
  String get seizoenMaanden =>
      'In welke maanden?';
  @override
  String get seizoenGeenMaand =>
      'Kies minstens één maand. Zonder maand gelden deze uren nooit.';
  @override
  String get seizoenWeekendVoorrang =>
      'In het weekend geldt wat je voor het weekend koos, ook in deze maanden.';
  @override
  String get nlVoorstel =>
      'Zo is het meestal. In sommige regio\'s is het anders: kijk op je contract.';
  @override
  String get prijzenVraag =>
      'Wat kost een kWh? Mag leeg blijven.';
  @override
  String get bandLaag =>
      'Gratis of heel goedkoop';
  @override
  String get bandDal =>
      'Goedkope uren';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "Een deel van het programma draait in de goedkope uren ($tijd).";
  @override
  String get bandMidden =>
      'Gewone uren';
  @override
  String get bandPiek =>
      'Dure uren';
  @override
  String get prijsPerKwh =>
      'Prijs per kWh';
  @override
  String get geenGoedkoopMoment =>
      'Vandaag past er geen goedkoop moment meer.';
  @override
  String get heleDagGoedkoop =>
      'Vandaag zijn alle uren goedkoop. Het tijdstip maakt niet uit.';
  @override
  String get eenPrijs =>
      'Je betaalt de hele dag dezelfde prijs. Het tijdstip maakt dan niet uit.';
  @override
  String get prijsUitnodiging =>
      'Vul je prijzen in, dan zie je wat het scheelt.';
  @override
  String get prijzenInvullen =>
      'Prijzen invullen';
  @override
  String get goedkoopTitel =>
      'Goedkope uren en tips';
  @override
  String get goedkoopUitleg =>
      clockTexts('Vergeleken met de gemiddelde prijs van 07:00 tot 22:00 op die dag.');
  @override
  String get tipKop =>
      'Tip';
  @override
  String get tipWas30 =>
      'Was op 30\u00A0°C in plaats van 40\u00A0°C. Dan gebruikt de machine maar een derde tot de helft van de stroom.';
  @override
  String get tipWasEco =>
      'Kies het programma eco 40-60. Dat gebruikt gemiddeld 25% minder stroom dan katoen.';
  @override
  String get tipWasVol =>
      'Was altijd met een volle trommel.';
  @override
  String get tipVaatEco =>
      'Zet de vaatwasser op eco. Dat bespaart meer dan 25% stroom.';
  @override
  String get tipVaatVol =>
      'Zet de vaatwasser pas aan als hij helemaal vol is. Dan draait hij minder vaak: altijd vol in plaats van driekwart vol scheelt bijna 20% stroom.';
  @override
  String get tipVoorspoelen =>
      'Spoel de vaat niet voor met warm water.';
  @override
  String get tipLijn =>
      'Vandaag is het zonnig. Hang de was buiten in plaats van in de droger.';
  @override
  String get tipWarmtepomp =>
      'Een warmtepompdroger gebruikt ongeveer 70% minder stroom dan een gewone droger.';
  @override
  String get doeIk =>
      'Doe ik';
  @override
  String get nietVoorMij =>
      'Niet voor mij';
  @override
  String get tipGeteld =>
      'Geteld';
  @override
  String contractHintLand(String naam) =>
      'Op je rekening heet het: $naam.';
  @override
  String bron(String b) =>
      'Bron: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} in de goedkope uren';
  @override
  String tipScheelt(String x) =>
      'Scheelt ${approx(x)} per keer.';
  @override
  String goedkoopWeek(int n) =>
      'Deze week $n× in de goedkope uren';
  @override
  String tipsAantal(int n) =>
      'Tips gedaan: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Goedkoop: $uren${weekend ? ', het hele weekend' : ''}${zondag ? ', de hele zondag' : ''}${feestdagen ? ' en op feestdagen' : ''}';
  @override
  String get huisNieuweCode =>
      'Nieuwe koppelcode maken';
  @override
  String get huisNieuweCodeVraag =>
      'Doe dit als iemand de code heeft die niet mag meekijken, bijvoorbeeld op een oude telefoon. Deze telefoon gebruikt daarna alleen de nieuwe code. Laat je huisgenoten de nieuwe code snel één keer invullen: tot dan kan wie de oude code heeft nog zien wat zij delen.';
  @override
  String get huisNieuweCodeKnop =>
      'Nieuwe code maken';
  @override
  String get huisNieuweCodeGemaakt =>
      'Nieuwe code gemaakt. Stuur hem naar je huisgenoten.';
  @override
  String get huisVerhuisd =>
      'Een huisgenoot heeft een nieuwe code gemaakt. Vraag om de nieuwe code en vul hem hieronder in.';
  @override
  String get huisOpnieuwKoppelen =>
      'Na het terugzetten van een back-up is deze telefoon niet meer gekoppeld. Koppel hem opnieuw.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Melding gepland om $tijd.',
        DayNote.sent => 'Melding verstuurd om $tijd.',
        DayNote.heldBack => 'De melding van $tijd is nog niet gekomen: Android houdt hem tegen.',
        DayNote.off => 'Geen melding: de ochtendmelding staat uit.',
        DayNote.quiet => 'Geen melding: even geen meldingen.',
        DayNote.noForecast => 'Geen melding: er was nog geen weerbericht.',
        DayNote.trialOver => 'Geen melding: de proef is voorbij.',
        DayNote.trialNotStarted => 'Geen melding: de proef is nog niet gestart.',
        DayNote.otherZone => 'Geen melding: je telefoon stond in een andere tijdzone.',
        DayNote.noGoodMoment => 'Geen melding: geen goed moment met zon.',
        DayNote.rhythm => 'Geen melding: geen van je zonnigste dagen.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Geen melding: evenveel zon als de dagen ervoor, en toen kreeg je al een melding.',
        DayNote.notRun => 'Geen melding: de app kreeg geen kans om te plannen.',
      };
  @override
  String get meldingPerDag => 'Per dag';
  @override
  String get checkAllesGoed => 'Op deze telefoon staat alles goed voor de melding.';
  @override
  String get fixMeldingen => 'Meldingen aanzetten';
  @override
  String get fixBatterij => 'Batterij-instelling openen';
  @override
  String fixUitleg(String merk) => 'Uitleg voor $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} stroom van je eigen panelen';
  @override
  String planScheelt(String money) => 'Dit plan scheelt je zo\'n $money';
  @override
  String get overzichtTitel =>
      "Je besparing";
  @override
  String get dezeWeek => 'Deze week';
  @override
  String get dezeMaand => 'Deze maand';
  @override
  String get sindsBegin => 'Sinds je begon';
  @override
  String waardVanaf(String money, int year) =>
      'Als je niet meer saldeert (vanaf $year), is evenveel eigen zon ${approx(money)} waard. Wat je tot dan doet, valt nog onder salderen.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Schatting: wat elke beurt ongeveer gebruikt. Geld: de extra stroom van je eigen zon, keer wat een kWh daarvan meer waard is dan terugleveren.'
      : 'Schatting: wat elke beurt ongeveer gebruikt.';
  @override
  String get overzichtSamen =>
      'Week en maand tellen je huisgenoten mee. Sinds je begon: alleen jouw beurten.';
  @override
  String get voorwaarden => 'Voorwaarden';
  @override
  String get koopGeldTerug =>
      "Niet tevreden? Binnen 14 dagen krijg je je geld terug.";
  @override
  String get ogVraag =>
      "Geen aansluiting op het stroomnet (woning, hut, boot, camper)";
  @override
  String get ogVraagUitleg =>
      'Voor een hut, boot, camper of huis met alleen panelen en een batterij. De app rekent dan in kWh en batterij, niet in geld.';
  @override
  String get ogTitel =>
      'Zonder stroomnet (off-grid)';
  @override
  String ogKort(String kwh, int pct) =>
      'Batterij $kwh\u00A0kWh, ${percent(pct)} bruikbaar';
  @override
  String get ogBatterijKwh =>
      'Hoe groot is je batterij?';
  @override
  String get ogBatterijKwhHint =>
      'Volt × Ah ÷ 1000. Bijvoorbeeld 12\u00A0V × 200\u00A0Ah = 2,4\u00A0kWh.';
  @override
  String get ogSoort =>
      'Soort batterij';
  @override
  String get ogLithium =>
      'Lithium (LiFePO4)';
  @override
  String get ogLood =>
      'Loodzuur, AGM of gel';
  @override
  String ogBruikbaar(int pct) =>
      'Je gebruikt hooguit ${percent(pct)} van de batterij';
  @override
  String get ogBruikbaarUitleg =>
      'Een loodzuurbatterij gaat veel korter mee als je hem verder dan half leeg maakt. Hij gaat ook achteruit als hij lang niet helemaal vol wordt. Laad hem dus af en toe helemaal vol.';
  @override
  String get ogVerbruik =>
      'Verbruik per dag zonder grote apparaten';
  @override
  String get ogVerbruikUitleg =>
      'Koelkast, lampen, pomp, opladen en je omvormer zelf. Niet de wasmachine: die plant de app.';
  @override
  String get ogSchatten =>
      'Help me schatten';
  @override
  String ogApparaat(int n) =>
      'Apparaat $n';
  @override
  String get ogWatt =>
      'Watt';
  @override
  String get ogUren =>
      'Uren per dag';
  @override
  String ogSchatting(String kwh) =>
      'Samen ${approxKwh(kwh)} per dag';
  @override
  String get ogOmvormer =>
      'Hoeveel watt kan je omvormer leveren?';
  @override
  String get ogOmvormerUitleg =>
      'Staat op het typeplaatje. Laat leeg als je het niet weet.';
  @override
  String get ogWaarschuw =>
      'Waarschuw me de avond voor een krappe dag';
  @override
  String get ogKaartTitel =>
      'Je batterij';
  @override
  String ogNu(int pct) =>
      'Nu ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Vanavond ${approxPercent(pct)}' : 'Morgenavond ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Vandaag over: ${approxKwh(kwh)} voor de was.' : 'Morgen over: ${approxKwh(kwh)} voor de was.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Vandaag genoeg voor je vaste verbruik, weinig over voor grote apparaten.' : 'Morgen genoeg voor je vaste verbruik, weinig over voor grote apparaten.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Vandaag tekort: doe zuinig aan of plan de generator in.' : 'Morgen tekort: doe zuinig aan of plan de generator in.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Vanaf ${weekdagLang(weekday)} wordt het krap. Doe de was liever eerder.';
  @override
  String get ogGeschat =>
      'Schatting: de app weet niet hoe vol je batterij is.';
  @override
  String get ogStandKnop =>
      'Hoe vol is hij nu?';
  @override
  String get ogStandVraag =>
      'Hoe vol is je batterij nu?';
  @override
  String get ogStandUitleg =>
      'Kijk op je batterijmonitor of omvormer.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Past vandaag niet in je batterij: $names.' : 'Past morgen niet in je batterij: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Te zwaar voor je omvormer: $names.';
  @override
  String get ogKoudeWas =>
      "Een koud wasprogramma verwarmt het water niet en vraagt veel minder stroom.";
  @override
  String get ogMeldingTitel =>
      'Morgen wordt het krap';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Je batterij raakt morgen rond $tijd waarschijnlijk leeg. Doe zuinig aan of plan de generator in.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Je batterij raakt morgen waarschijnlijk leeg. Doe zuinig aan of plan de generator in.' : 'Je batterij zakt morgen naar ${approxPercent(pct)}. Doe zuinig aan.';
  @override
  String get prijsKop => 'Dynamisch contract';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Goedkoopste moment${nacht ? ' (vannacht)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      '${isToday ? 'Vandaag' : 'Morgen'} $venster is stroom duur.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Vandaag" : "Morgen"} tussen $van en $tot is de beursprijs onder nul. Stroom is dan het goedkoopst van de dag. Moet er toch iets draaien? Doe het dan.";
  @override
  String prijsNegatiefNu(String tot) =>
      "De beursprijs is nu onder nul, tot $tot. Stroom is nu het goedkoopst van de dag. Moet er toch iets draaien? Doe het nu.";
  @override
  String get prijsBron =>
      'Uurprijzen: Energinet (www.energidataservice.dk), CC BY 4.0. De app rangschikt ze per dag.';
  @override
  String get schattingLabel =>
      "Schatting";
  @override
  String get schattingLabelUitleg =>
      "Schatting, geen beursprijs. Tik voor uitleg.";
  @override
  String get schattingUitlegTitel =>
      "Zo maken we deze schatting";
  @override
  String get schattingKopEigen =>
      "Een eigen berekening";
  @override
  String get schattingKopHoe =>
      "Hoe we rekenen";
  @override
  String get schattingKopGoed =>
      "Hoe goed is de schatting?";
  @override
  String get schattingKopBronnen =>
      "Bronnen";
  @override
  String get schattingKopNiet =>
      "Wat we niet gebruiken";
  @override
  String get schattingEigen =>
      "De prijzen per uur in de app zijn een schatting die SunMoment zelf maakt. Het is niet de echte beursprijs, en de echte prijs kan anders zijn. Daarom zie je bij een schatting geen bedrag van wat een kWh jou kost.";
  @override
  String get schattingMethodeNu =>
      "De stroombeurs maakt elke dag de prijzen per uur voor morgen bekend. Voor jouw land heeft de app die prijzen niet, dus rekenen we ze zelf uit. We beginnen bij de beursprijzen van buurlanden, zoals Energinet die met een open licentie publiceert, en passen die aan met verwachtingen voor wind, zon en stroomverbruik in Duitsland en Denemarken.";
  @override
  String get schattingMethodeVooruit =>
      "Voor dagen die nog geen prijs hebben, rekenen we vooruit. We kijken alleen naar de echte prijzen van de laatste dagen in dat gebied, en naar de dag en het uur. Weersverwachtingen gebruiken we hier niet. Hoe verder vooruit, hoe onzekerder.";
  @override
  String schattingFout(String cent) =>
      "Gemiddeld zat de schatting ongeveer $cent cent per kWh naast de echte prijs.";
  @override
  String schattingTop3(int n) =>
      "Kijk je naar de 3 goedkoopste uren van een dag, dan had de schatting er gemiddeld $n van de 10 goed.";
  @override
  String schattingBand(int n) =>
      "Soms zie je een band: „waarschijnlijk tussen … en …”. In $n van de 10 gevallen lag de echte prijs binnen die band.";
  @override
  String get schattingNietTeMeten =>
      "Voor jouw land zelf kunnen we dit niet meten, want de echte prijs hebben we niet. We meten daarom op gebieden die erop lijken en waar we de echte prijs wel kennen. In jouw land kan de schatting er verder naast zitten.";
  @override
  String get schattingAchterafGemeten =>
      "We meten dit door de schatting achteraf naast de echte prijs te leggen.";
  @override
  String schattingGemetenOp(String waar) =>
      "Gemeten op: $waar.";
  @override
  String get schattingZekerHoog =>
      "Hoe zeker: hoog.";
  @override
  String get schattingZekerMiddel =>
      "Hoe zeker: middel. Gebruik de schatting als richting, niet als belofte.";
  @override
  String get schattingZekerLaag =>
      "Hoe zeker: laag. Gebruik de schatting alleen als grove richting.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Deze cijfers zijn bijgewerkt op $datum.";
  @override
  String get schattingBronnenUitleg =>
      "De schatting is ons eigen werk, gemaakt uit open gegevens. Wij hebben die gegevens bewerkt. De makers van die gegevens hebben de schatting niet gemaakt en niet goedgekeurd.";
  @override
  String get schattingNiet =>
      "Er gaat niets over jou mee: de app vraagt alleen het bestand van je prijsgebied op, en dat is voor iedereen daar hetzelfde. Zoals bij elk verzoek ziet de server je IP-adres (zie de privacyverklaring). We gebruiken geen betaalde gegevens van de stroombeurs, alleen open gegevens met een licentie of met schriftelijke toestemming.";
  @override
  String get schattingTwijfel =>
      "Twijfel je? Kijk dan in de app van je leverancier: daar staat je echte prijs.";
  @override
  String get schattingWebsite =>
      "Meer uitleg op onze website";
  @override
  String get schattingNietBeschikbaar =>
      "Voor jouw gebied is er nu geen schatting van de uurprijs. De app gebruikt dan geen uurprijzen.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "In gebieden die op het jouwe lijken, zat de schatting gemiddeld ongeveer $cent cent per kWh naast de echte beursprijs.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Welke uren precies het goedkoopst worden, is een paar dagen vooruit moeilijk te zeggen. Van de 3 goedkoopste uren van een dag had de schatting er gemiddeld maar $n van de 10 goed, ongeveer even vaak als wanneer je gewoon naar vorige week kijkt. De schatting zegt vooral of een dag goedkoop of duur wordt.";
  @override
  String get schattingAchtervoegsel =>
      " (schatting)";
  @override
  String get uurprijzenNzOpDeDag =>
      "De uurprijzen in Nieuw-Zeeland komen pas op de dag zelf, meestal in de loop van de ochtend.";
  @override
  String get prijsBronNz =>
      "Uurprijzen in Nieuw-Zeeland: verwachting van de Electricity Authority, CC BY 4.0. De app rangschikt ze per dag.";
  @override
  String prijsBronPse(String dag) =>
      "Uurprijzen in Polen: RCE van PSE S.A. (raporty.pse.pl), opgehaald op $dag. De app heeft de gegevens bewerkt en rangschikt ze per dag.";
  @override
  String get prijsOntarioRpp =>
      "De meeste huishoudens in Ontario betalen een vast tijdvak-tarief. Kies dit alleen als je stroomprijs per uur meebeweegt met de markt.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Verwacht goedkoop${nacht ? ' (vannacht)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "${isToday ? "Vandaag" : "Morgen"} tussen $van en $tot is de verwachte groothandelsprijs onder nul. Stroom is dan waarschijnlijk het goedkoopst van de dag. Moet er toch iets draaien? Doe het dan.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "De verwachte groothandelsprijs is nu onder nul, tot $tot. Stroom is nu waarschijnlijk het goedkoopst van de dag. Moet er toch iets draaien? Doe het nu.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Verwachte groothandelsprijs tijdens de beurt: gemiddeld $prijs per kWh. Op een gewoon moment ($van\u2060–\u2060$tot) die dag: gemiddeld $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Verwachte groothandelsprijs onder nul: $venster";
  @override
  String get prijsBronIeso =>
      "Uurprijzen in Ontario: IESO. © Independent Electricity System Operator; zie de voorwaarden op www.ieso.ca. De app rangschikt ze per dag.";
  @override
  String get prijsSchattingBron =>
      'Geschatte uurprijzen: een eigen schatting van SunMoment, geen beursprijs. Gemaakt uit beursprijzen van buurlanden (Bron: Energinet, www.energidataservice.dk) en Duitse prognoses (Bron: Bundesnetzagentur | SMARD.de), CC BY 4.0, bewerkt. De echte prijs kan afwijken.';
  @override
  String get prijsBronAemo =>
      'Uurprijzen in Australië. Bron: AEMO. De app rangschikt ze per dag.';
  @override
  String tariefBedoelJe(String amount) =>
      'Dat is te veel voor 1 kWh. Bedoel je $amount?';
  @override
  String get tariefTitel =>
      'Je stroomprijs';
  @override
  String get tariefPrijsKort =>
      'Stroomprijs per kWh';
  @override
  String get tariefPrijsVraag =>
      'Wat betaal je per kWh? Met belastingen en btw erbij. Het staat op je rekening.';
  @override
  String get tariefTerugKort =>
      'Terugleververgoeding per kWh';
  @override
  String get tariefTerugVraag =>
      'Wat krijg je per kWh die je teruglevert? Krijg je niets, vul dan 0 in.';
  @override
  String get tariefSaldeerVraag =>
      'Ik saldeer / mijn teller draait terug';
  @override
  String get tariefSaldeerUitleg =>
      'Wat je teruglevert, wordt verrekend met wat je afneemt.';
  @override
  String get tariefSaldeerTot =>
      'Tot en met welk jaar?';
  @override
  String get tariefWeetNiet =>
      'Weet ik niet';
  @override
  String get btwFout =>
      "Vul een percentage van 0 tot 50 in, zoals 21 of 9,5.";
  @override
  String get tariefFout =>
      'Vul een bedrag per kWh in, met een komma of een punt.';
  @override
  String tariefSchatting(String gap) =>
      'Schatting voor je land: zelf gebruiken is per kWh zo\'n $gap meer waard dan terugleveren.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Krijg je wel een vergoeding? Vul dan je eigen tarief in.';
  @override
  String get tariefUitnodiging =>
      'Vul je stroomprijs in, dan zie je wat je bespaart.';
  @override
  String get tariefInvullen =>
      'Stroomprijs invullen';
  @override
  String get metJouwTarief =>
      'met jouw tarief';
  @override
  String get tariefSaldeert =>
      'Zolang je saldeert, levert de timer weinig op je rekening op.';
  @override
  String get tariefGeenVerschil =>
      'Met jouw tarief is zelf gebruiken niet meer waard dan terugleveren. Timen levert dan weinig op.';
  @override
  String maandBespaard(String money) =>
      'Dat scheelde je ${approx(money)}';
  @override
  String get tariefWissen =>
      'Wissen';
  @override
  String maandNaam(int month) => const [
        'januari', 'februari', 'maart', 'april', 'mei', 'juni', 'juli',
        'augustus', 'september', 'oktober', 'november', 'december'
      ][month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} op eigen zon';
  }
  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Samen ' : ''}$runs× op eigen zon, '
      'op ${_plural(days, one: '$days dag', other: '$days dagen')}';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      '${approxStart(withKwh(kwh))} gebruikt op een goed moment (schatting)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Samen deze week' : 'Deze week'} $runs× op eigen zon, '
      'op ${_plural(days, one: '$days dag', other: '$days dagen')}';
  @override
  String get kaartSluiten => 'Sluiten';
  @override
  String datumKort(DateTime d) => '${d.day} ${const [
        'jan.', 'feb.', 'mrt.', 'apr.', 'mei', 'jun.', 'jul.', 'aug.',
        'sep.', 'okt.', 'nov.', 'dec.'
      ][d.month - 1]}';
  @override
  String datumMetDag(DateTime d) =>
      '${weekdagKort(d.weekday).toLowerCase()} ${datumKort(d)}';
  @override
  String get pauze3Dagen => '3 dagen';
  @override
  String get pauzeWeek => '1 week';
  @override
  String get pauze2Weken => '2 weken';
  @override
  String get pauzeDatum => 'Kies een datum…';
  @override
  String pauzeTot(String datum) => 'Stil t/\u2060m $datum';
  @override
  String pauzeKort(String datum) => 'stil t/\u2060m $datum';
  @override
  String pauzeVandaag(String datum) => 'Meldingen stil t/\u2060m $datum';
  @override
  String pauzeCheck(String datum) => 'Je meldingen staan stil t/\u2060m ${datumEind(datum)}';
  @override
  String get pauzeWeerAan => 'Weer aan';
  @override
  String get snelMorgenKort => 'Morgen';
  @override
  String get snelMorgenLang => 'Plan van morgen';
  @override
  String get snelDelenKort => 'Delen';
  @override
  String get snelDelenLang => 'Plan delen';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? 'Zoveel zon had je balkonset sinds ${d.day} ${maandNaam(d.month)} niet meer.'
      : 'Zoveel zon had je dak sinds ${d.day} ${maandNaam(d.month)} niet meer.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? 'Zoveel zon had je balkonset al $maanden maanden niet meer.'
      : 'Zoveel zon had je dak al $maanden maanden niet meer.';
  @override
  String get perWeekKop => 'Per week';
  @override
  String get perWeekGeleerd => 'Zo vaak zette je ze aan.';
  @override
  String get kloptGisteren => 'Klopte gisteren?';
  @override
  String get weetJePrecies => 'Weet je het precies? Vul de kWh in';
  @override
  String get nietPerWeek => 'niet';
  @override
  String zetTimerOp(String uren) => 'Zet de timer op $uren';
  @override
  String klaarRondZin(String tijd) => 'Klaar rond $tijd.';
  @override
  String startZelfRond(String tijd) => 'Hij start zelf rond $tijd.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      'Zet ${_plural(n, one: 'de timer', other: 'de timers')} '
      '${vanaf == null ? 'morgenochtend' : 'morgen, vanaf $vanaf'}.';
  @override
  String planVoor({required bool isToday}) =>
      'Je plan voor ${isToday ? 'vandaag' : 'morgen'}';
  @override
  String get kiesEerstTimer => 'Kies eerst je timer';
  @override
  String voorstelLabel(String namen) => 'voorstel: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Opgeslagen. Nog $n ${_plural(n, one: 'dag', other: 'dagen')}, dan past de voorspelling zich aan je panelen aan.';
  @override
  String get opbrengstLeert =>
      'Opgeslagen. De voorspelling past zich aan je panelen aan.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'De app verwacht nu ${percent(pct)} ${lager ? 'minder' : 'meer'}. Dat leerde hij van $dagen dagen die je invulde.';
  // begin il
  @override
  String get ilTitel =>
      'Leren van je omvormer';
  @override
  String get ilUitleg =>
      "'s Avonds leest de app af hoeveel stroom je panelen die dag maakten. Zo past de voorspelling steeds beter bij je dak. Het apparaat moet al je panelen meten.";
  @override
  String get ilWacht =>
      'Nog geen hele dag gemeten. Open de app twee avonden achter elkaar, na zonsondergang en thuis.';
  @override
  String ilControle(int n) =>
      'Gemeten dagen: $n van 5. Daarna leert de app ervan.';
  @override
  String ilAnders(String paneel) =>
      'De meting wijkt ver af van wat de app verwacht. Daarom leert de app er niet van. Meet het apparaat al je panelen? Kloppen je gegevens bij „$paneel”?';
  @override
  String ilLeert(int n) =>
      'De app leert van je panelen. Gemeten dagen: $n.';
  @override
  String get ilWeg =>
      'De gemeten dagen zijn weg. Wat je zelf invulde, blijft staan.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'De app verwacht nu ${percent(pct)} ${lager ? 'minder' : 'meer'}. Dat leerde hij van je gemeten opbrengst.';
  @override
  String get ilFactorGoed =>
      'De voorspelling klopt goed met je gemeten opbrengst.';
  @override
  String ilMarge(int pct) =>
      'Op 4 van de 5 dagen leverden je panelen hooguit ${percent(pct)} meer of minder dan verwacht.';
  @override
  String ilWaakhond(String titel) =>
      'Staat „$titel” aan? Dan telt ook mee wat de app zelf meet. Wat je zelf invult, gaat voor.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'De voorspelling klopt goed met wat je invulde ($dagen dagen).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Grijp ${isToday ? 'vandaag' : 'morgen'} je kans: daarna waarschijnlijk '
      '${switch (n) { 2 => 'twee', 3 => 'drie', _ => 'een paar' }} dagen veel minder zon.';
  @override
  String get grijsNa => ' Daarna minder zon.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Per week: $lijst.${geleerd ? ' Zo vaak zette je ze aan.' : ''}';
  @override
  String get voorstelAanpassen => 'Aanpassen';
  @override
  String get hoeVaakPerWeek => 'Hoe vaak draait elk apparaat per week?';
  @override
  String get geenVoorstel => 'Geen voorstel';
  @override
  String heroTimerNu(String namen) => 'Zet nu de timer: $namen';
  @override
  String heroAanNu(String namen) => 'Zet nu aan: $namen';
  @override
  String get statusTimerNu => 'Zet nu de timer';
  @override
  String get statusAanNu => 'Zet nu aan';
  @override
  String get timerGezet => 'Timer gezet';
  @override
  String timerGezetRond(String tijd) => 'Timer gezet · start rond $tijd';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => 'De timer van $apparaat is gezet';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      '${isToday ? 'Vandaag' : 'Morgen'} verwacht: ${approxKwh(kwh)} van je dak';
  @override
  String get koopGratis => 'Gratis blijft: het zonnigste moment van vandaag.';
  @override
  String get koopOok => 'Als je één keer betaalt, krijg je ook:';
  @override
  List<String> get koopPunten => const [
        'Je plan met timertijden',
        'Meldingen',
        'Morgen en de komende dagen',
        'Het plan op je startscherm (widget)',
        'Auto en boiler',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat aangezet';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Genoteerd.'
          : '$apparaat aangezet. Genoteerd.';
  @override
  String aangezetOm(String tijd) => 'Aangezet om $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat is aangezet';
  @override
  String get opbrengstFout => 'Vul een getal in, bijvoorbeeld 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Gisteren verwachtte de app $verwacht.";
  @override
  String get opbrengstTeHoog =>
      "Dat is meer dan je panelen op een dag kunnen geven. Staat er Wh? Deel dan door 1000.";
  @override
  String andereTijdzone(String plaats) =>
      'Tijden in de tijd van $plaats. Meldingen staan stil zolang je telefoon in een andere tijdzone is.';
  @override
  String zonweekBespaard(String money) => 'Sinds je begon bespaard: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Vanaf $year scheelt dit je ongeveer $money';
  @override
  String get waakhond => 'Waakhond voor je panelen';
  @override
  String get waakhondUnknown =>
      'Nog te weinig gegevens. Vul af en toe in wat je panelen leverden. Dan let de app op of ze leveren wat ze moeten.';
  @override
  String waakhondHealthy(int pct) =>
      'Je panelen leveren ongeveer ${percent(pct)} van wat de app verwacht. Dat ziet er gezond uit.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'Je panelen leveren ongeveer ${percent(pct)} van wat de app verwacht: iets minder dan normaal. Houd het in de gaten (schaduw, vuil?).';
  @override
  String waakhondCheck(int pct) =>
      'Je panelen leveren al langere tijd ongeveer ${percent(pct)} van wat de app verwacht. Controleer je installatie: kijk in je omvormerapp. Loopt de garantie nog? Bel dan je installateur.';
  @override
  String get voerOpbrengstIn => 'Vul in wat je panelen gisteren leverden';
  @override
  String get opbrengstVraag => 'Hoeveel kWh staat er in je omvormerapp voor gisteren?';
  @override
  String get opbrengstVeld =>
      "Geleverd gisteren";
  @override
  String get waakhondUitlegTitel =>
      "Wat doet de waakhond?";
  @override
  String get waakhondUitleg =>
      "De app rekent elke dag uit hoeveel stroom je panelen zouden moeten maken.\n\nVul je af en toe in wat je omvormerapp zegt? Dan vergelijkt de waakhond die twee getallen. Alleen dagen met genoeg zon tellen mee.\n\nHeb je minstens 5 van zulke dagen ingevuld? Dan zet de waakhond het gemiddelde van de laatste dagen die je invulde (hooguit 20) naast wat er verwacht werd. De uitkomst zie je hier op het scherm Vandaag. Is het duidelijk te laag, dan kan er iets mis zijn: een omvormer die uitvalt, een kapot paneel, vuil of nieuwe schaduw.\n\nWat je invult, gebruikt de app ook om de voorspelling bij te stellen. Recente dagen tellen het zwaarst.\n\nVul je niets in, dan doet de waakhond niets.";
  @override
  String get begrepen =>
      "Begrepen";
  @override
  String get opslaan => 'Opslaan';
  @override
  String get annuleren => 'Annuleren';
  @override
  String get opbrengstBedankt => 'Opgeslagen. De waakhond kijkt mee.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final dag = isToday ? 'vandaag' : 'morgen';
    final dagHoofd = isToday ? 'Vandaag' : 'Morgen';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$dagHoofd ${approxPercent(pct)} minder door warmte op je balkonset (schatting).'
          : '$dagHoofd ${approxPercent(pct)} minder door warmte op je dak (schatting).',
      ExplanationKind.heavyClouds =>
        'Zwaar bewolkt $dag: je panelen leveren weinig.',
      ExplanationKind.mixedClouds =>
        '$dagHoofd waarschijnlijk wisselend bewolkt: de zon komt en gaat.',
      ExplanationKind.evenGrey =>
        '$dagHoofd waarschijnlijk egaal grijs (mist of een dun wolkendek): je panelen leveren de hele dag minder.',
      ExplanationKind.clearCool =>
        'Heldere dag en koel genoeg: ideaal weer voor je panelen.',
      ExplanationKind.clearLowSun => balkon
          ? '$dagHoofd: helder, maar in deze tijd van het jaar staat de zon te laag voor jouw balkonset.'
          : '$dagHoofd: helder, maar in deze tijd van het jaar staat de zon te laag voor jouw dak.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Vandaag zonnig' : 'Vandaag wisselend zonnig'}: $window';
  @override
  String get tikVoorPlan => ' Tik voor je hele plan.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Morgen zonnig' : 'Morgen wisselend zonnig'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: zet vanavond de timer op $uren. Dan is hij morgen rond $tijd klaar.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: zet vanavond de timer op $uren. Dan start hij morgen rond $tijd.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: zet vanavond de eindtijd op $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: zet hem morgen om $tijd aan.';
  @override
  String avondTeVer(String name) =>
      '$name: nog te ver weg voor je timer. Stel hem morgenochtend in.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: nog te ver weg voor je timer. Stel hem in vanaf $tijd.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Vandaag weinig zon' : 'Morgen weinig zon';
  @override
  String get widgetOud => 'Open SunMoment voor een nieuw plan';
  @override
  String widgetBijgewerkt(String tijd) => 'bijgewerkt $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'bijgewerkt ${opDag(weekday)} om $tijd';
  @override
  String get widgetPinTitel => 'Zet SunMoment op je startscherm';
  @override
  String get widgetPinUitleg =>
      'Dan zie je het plan van vandaag zonder de app te openen.';
  @override
  String get widgetPinKnop => 'Widget toevoegen';
  @override
  String get nietNu => 'Niet nu';

  @override
  String get feedbackTitel => 'Vragen en hulp';
  @override
  String get feedbackRij => 'Stuur ons een bericht';
  @override
  String feedbackNaar(String email) => 'Ons e-mailadres: $email';
  @override
  String get feedbackUitleg =>
      'Klopt er iets niet, of heb je een idee? Je bericht gaat via je eigen mail- of berichtenapp. Schrijven mag in je eigen taal.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
    FeedbackKind.fout => 'Er klopt iets niet',
    FeedbackKind.zin => feedbackZin,
    FeedbackKind.idee => 'Idee',
    FeedbackKind.melding => 'Melding komt niet',
    FeedbackKind.anders => 'Iets anders',
  };
  @override
  String get feedbackBericht => 'Je bericht';
  @override
  String get feedbackTechInfo => 'Technische info meesturen';
  @override
  String get feedbackTechUitleg =>
      'Helpt bij het oplossen. Geen naam of adres, wel je plaats en instellingen: hieronder zie je precies wat er meegaat. Je mail-app stuurt wel je e-mailadres mee.';
  @override
  String get feedbackVersturen => 'Versturen';
  @override
  String get feedbackKopieer => 'Kopiëren';
  @override
  String get feedbackGekopieerd =>
      'Gekopieerd. Plak het in een mail of bericht.';
  @override
  String get feedbackGeenApp =>
      'Geen app gevonden om te versturen. De tekst is gekopieerd; plak hem in een mail of bericht.';
  @override
  String get feedbackGeenAppVraag =>
      'Geen app gevonden om te versturen. Wil je de tekst kopiëren, om hem zelf in een mail of bericht te plakken?';
  @override
  String get techInfoKop => 'Technische info (mag je weghalen)';
  @override
  String get beoordeel => 'Beoordeel SunMoment';
  @override
  String get checkTitel => 'Meldingen nakijken';
  @override
  String checkToestemming(bool ok) => ok
      ? 'Meldingen staan aan voor SunMoment'
      : 'Meldingen staan uit voor SunMoment';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? 'De categorie „$naam” staat aan'
      : 'De categorie „$naam” staat uit in Android';
  @override
  String get checkBatterijOfStop =>
      "Batterijbesparing kan de melding tegenhouden. Of zette je SunMoment in de telefooninstellingen geforceerd stop? Dan zijn de geplande meldingen weg tot je de app weer opent.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Batterij: geen beperkingen'
      : 'Batterijbesparing kan de melding tegenhouden';
  @override
  String checkGepland(bool ok) => ok
      ? 'De volgende ochtendmelding staat klaar'
      : 'Geen ochtendmelding gepland. Dat is normaal bij weinig zon, of als het geen van je zonnigste dagen is.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'De app is nog niet vanzelf bijgewerkt. Dat gebeurt binnen een dag.'
      : 'Laatst vanzelf bijgewerkt: $tijd';
  @override
  String get openAppInstellingen => 'Open app-instellingen';

  // a25fix7 (rules-4): no year, as in the other languages ("Weetjes 2027"
  // stayed after 2027 and after the netting weetje was gone).
  @override
  String weetjesTitel(Country c) => 'Weetjes';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Thuisbatterij: reken eerst na', 'Een batterij verdient zich vaak pas na veel jaren terug. Reken het na met je eigen verbruik.');
  static const _weetje2 = ('Zet apparaten na elkaar aan', 'Wasmachine en vaatwasser trekken vooral veel stroom tijdens het opwarmen. Na elkaar past er meer in je zonnestroom.');
  static const _weetje3 = ('Laat de droger alleen draaien als er iemand thuis is', 'Veiligheidsexperts raden aan de droger niet te laten draaien als je weg bent. Hang een rookmelder in de ruimte waar hij staat.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
    Country.nl => const [
      (
        'Salderen stopt in één keer op 1\u00A0januari 2027',
        'Het wordt niet stap voor stap afgebouwd. Daarna is stroom die je zelf gebruikt veel meer waard dan stroom die je teruglevert.',
      ),
      (
        'Een vast contract houdt salderen meestal niet in stand',
        'Vanaf 2027 betaal je energiebelasting en btw over alle stroom van het net, ook met een vast contract. Alleen als je contract letterlijk salderen belooft, kan het anders zijn. Lees het na.',
      ),
      (
        'Vanaf 2027 is zelf gebruiken zo\'n € 0,22⁠–⁠0,30 per kWh waard',
        'Terugleveren levert bij de meeste vaste contracten netto bijna niets op: 0 tot 3 cent per kWh.',
      ),
      (
        'Zet je panelen niet uit',
        'Met een vast contract loont dat niet. Alleen met uurprijzen, bij negatieve prijzen, kan het zin hebben.',
      ),
      (
        'Een thuisbatterij is meestal (nog) niet rendabel',
        'Hij gaat vaak zo\'n 10 jaar mee, maar terugverdienen kan 15 jaar of langer duren. Er is geen subsidie.',
      ),
      (
        'Zet apparaten na elkaar aan, niet tegelijk',
        'Wasmachine en vaatwasser trekken vooral veel stroom tijdens het opwarmen. Na elkaar past er meer in je zonnestroom.',
      ),
      // Weetjes editor (Netherlands), research of 27 November 2026:
      // sources in weetjes_bronnen.dart.
      (
        'Het net is het drukst van 16:00 tot 21:00',
        'De overheid vraagt om in die uren minder stroom te gebruiken. Licht, laptop, tv en koken zijn dan geen probleem.',
      ),
      (
        'Panelen op je dak: meestal geen vergunning nodig',
        'De panelen moeten wel even schuin liggen als het dak. Soms is toch een vergunning nodig, bijvoorbeeld als het omgevingsplan het niet toestaat. Je gemeente weet het.',
      ),
      (
        'Meld je zonnepanelen aan',
        'Dat is wettelijk verplicht en gaat via energieleveren.nl. De netbeheerder heeft die informatie nodig.',
      ),
      (
        'Meld ook je thuisbatterij aan',
        'Zit je batterij aan het net en heeft hij een vermogen van 0,8\u00A0kW of meer? Registreer hem dan zelf via energieleveren.nl.',
      ),
      (
        'Zonnepanelen op je huis: 0% btw',
        'Ook over het plaatsen betaal je geen btw. Panelen met meer functies, zoals PVT-panelen, zonnecollectoren of panelen in ramen, hebben wel 21% btw.',
      ),
      (
        'Btw op teruglevering: meestal niets te doen',
        'Wie stroom teruglevert, is officieel btw-ondernemer. Heb je geen btw-nummer en hooguit 15.000 wattpiek aan panelen? Dan hoef je niets te doen.',
      ),
      (
        'Mei is de zonnigste maand',
        'In mei schijnt de zon in Nederland gemiddeld 223 uur, meer dan in elke andere maand.',
      ),
      (
        'In december tien keer minder zonlicht dan in juni',
        'Over een hele dag is de zonnestraling in december maar een tiende van die in juni. Je panelen maken in de winter dus veel minder stroom.',
      ),
      (
        'Aan de westkust schijnt de zon het meest',
        'Ook op de westelijke Waddeneilanden. Bij wind van zee ontstaan door het koude zeewater minder stapelwolken.',
      ),
      (
        'In de zomer is de zon rond half twee het sterkst',
        'Niet om twaalf uur: in Nederland staat de zon in de zomer rond half twee het hoogst. Dan is ze het sterkst.',
      ),
      (
        'Stroom had in 2025 581 uur een negatieve prijs',
        'Dat was op de stroombeurs, ongeveer 7% van het jaar. De oorzaak: meer zonne- en windstroom dan nodig, op zonnige en winderige dagen in lente en zomer.',
      ),
      (
        'Vaatwasser: kies het eco-programma',
        'Dat duurt langer, maar gebruikt meer dan 25% minder stroom dan het standaardprogramma. Altijd vol in plaats van driekwart vol scheelt nog eens bijna 20%.',
      ),
    ],
    Country.be => const [
      (
        'Injecteren levert weinig op',
        'Voor stroom die je op het net zet, krijg je maar enkele cent per kWh. Stroom van het net kost al snel 25\u00A0cent of meer. Zelf verbruiken bespaart dus het meest.',
      ),
      (
        'Capaciteitstarief: vermijd grote pieken',
        'Je netbeheerder meet elke maand het kwartier waarin je het meest van het net haalt. Je betaalt op het gemiddelde van die maandpieken over 12 maanden, minstens 2,5\u00A0kW. Zet apparaten na elkaar aan, niet tegelijk.',
      ),
      (
        'Goedkope nettarieven van 11 tot 17\u00A0uur',
        'Sinds 2026 heeft het dag- en nachttarief elke dag ook goedkope uren van 11:00 tot 17:00, naast de nacht. Dat past bij de zonnige uren.',
      ),
      (
        'Oudere installaties: terugdraaiende teller tot 2030',
        'Installaties tot 10\u00A0kW van vóór 2024 houden hem tot eind 2030, ook met een digitale meter. Voor hen levert de timer nu weinig op. Nieuwere of grotere installaties hebben hem niet.',
      ),
      (
        'Stekkerpanelen: blijf onder 800\u00A0W',
        'Onder 800\u00A0W met een digitale meter hoef je niets te melden. Met een oude meter meld je ze binnen 30\u00A0dagen bij Fluvius.',
      ),
      (
        'Bekijk je verbruik in Mijn Fluvius',
        'Met een digitale meter zie je daar per kwartier wat je afneemt en injecteert.',
      ),
      (
        'Brussel: nieuwe nettarieven in 2028 en 2030',
        'Vanaf 1 januari 2028 hangt een deel van het nettarief af van het vermogen dat je woning krijgt, niet van wanneer je stroom gebruikt. Vanaf 1 januari 2030 zijn er drie blokken: piek 17:00\u2060–\u206022:00, dag 07:00\u2060–\u206017:00, nacht 22:00\u2060–\u206007:00.',
      ),
      (
        'Exclusief nachttarief stopt op 1 januari 2028',
        'Dan stopt het exclusief nachttarief voor een boiler of accumulatieverwarming helemaal, en ook het signaal dat ze aanzet. Tot dan zet de netbeheerder zo\'n boiler aan: die heeft geen timer nodig.',
      ),
      _weetje1,
      (
        'Laat de droogkast draaien als je thuis bent',
        'Dat raadt de brandweer aan. Zorg voor een werkende rookmelder.',
      ),
      // Belgium editor, research of 27 November 2026.
      (
        'Juli is de zonnigste maand, niet juni',
        'In juni zijn de dagen het langst, maar in juli schijnt de zon gemiddeld het meest. Dat meet het KMI in Ukkel.',
      ),
      (
        'Dynamisch contract: een prijs per kwartier',
        'Met een dynamisch contract verandert je stroomprijs elk kwartier. De prijzen van morgen zijn al een dag vooraf bekend. Je hebt er een digitale meter voor nodig.',
      ),
      (
        'Warmtepompboiler: warm water op zonnestroom',
        'Een warmtepompboiler gebruikt veel minder stroom dan een gewone elektrische boiler. Laat hem het water opwarmen als je panelen stroom maken, rond de middag.',
      ),
      (
        'Terugleveren telt niet mee voor je piek',
        'Voor het capaciteitstarief telt alleen de stroom die je van het net haalt. Zetten je panelen veel stroom op het net, dan wordt je piek daar niet hoger van.',
      ),
      (
        'Nettarieven 2027: zo\'n €\u00A0498 per jaar',
        'Een gemiddeld gezin in Vlaanderen betaalt in 2027 zo\'n €\u00A0498 aan nettarieven voor stroom, met btw. Dat is €\u00A035 meer dan in 2026.',
      ),
      (
        'Iedereen een digitale meter tegen juli 2029',
        'Uiterlijk op 1\u00A0juli 2029 moeten in Vlaanderen alle oude meters vervangen zijn door een digitale meter.',
      ),
      (
        'De Stroomvoorspeller toont zon en wind bij jou',
        'Deze website van de Vlaamse overheid schat elk uur hoeveel stroom van zon en wind komt, ook per gemeente. Er is ook een voorspelling voor morgen.',
      ),
      (
        'Tarif Impact: drie prijzen per dag',
        'Met een digitale meter kun je bij je leverancier het tarif Impact vragen. Het net kost dan het minst van 01:00 tot 07:00 en van 11:00 tot 17:00, en het meest van 17:00 tot 22:00.',
      ),
      (
        'Ook in het weekend dure uren',
        'Sinds 2026 is het weekend bij het dag-en-nachttarief niet meer helemaal goedkoop. Ook op zaterdag en zondag kost stroom meer van 07:00 tot 11:00 en van 17:00 tot 22:00.',
      ),
      (
        'Digitale meter: gratis, voor iedereen tegen eind 2029',
        'Een oude meter vervangen door een digitale meter is gratis. Tegen 31\u00A0december 2029 moeten alle meters in Wallonië digitaal zijn.',
      ),
      (
        'Brussel: slimme meter op aanvraag, zonder extra kosten',
        'Elk Brussels gezin kan Sibelga vragen om zonder extra kosten een slimme meter te plaatsen. Alleen voor een nieuwe aansluiting of een extra meter betaal je.',
      ),
      (
        'Brussel: het hele weekend daltarief',
        'Met een dag-en-nachtmeter betaal je in Brussel het lage tarief \'s nachts, het hele weekend en op wettelijke feestdagen. Het hoge tarief geldt alleen op werkdagen overdag.',
      ),
    ],
    Country.de => const [
      (
        'Zelf verbruiken loont het meest',
        'Nieuwe kleine installaties krijgen zo\'n 7,7\u00A0cent per kWh die het net op gaat (2026). Stroom van het net kost gemiddeld zo\'n 37\u00A0cent. Elke kWh die je zelf gebruikt, is dus veel meer waard.',
      ),
      (
        'Solarspitzengesetz: gebruik stroom rond de middag',
        'Sinds 25 februari 2025 mogen nieuwe installaties zonder slimme meter hooguit 60% van hun piekvermogen terugleveren. Met een slimme meter krijg je niets bij negatieve beursprijzen.',
      ),
      (
        'Stekkerpanelen: terugleveren levert vrijwel niets op',
        'Een balkoninstallatie mag een omvormer tot 800\u00A0W en panelen tot 2.000\u00A0W hebben. Meld hem in het Marktstammdatenregister. Stroom die het net op gaat, wordt bijna nooit betaald.',
      ),
      _weetje2,
      (
        'Thuisbatterij: reken eerst na',
        'Een batterij loont niet voor elk huis. Het hangt af van je stroomprijs, je terugleververgoeding en hoeveel stroom je \'s avonds gebruikt.',
      ),
      (
        'Laat de droger alleen draaien als er iemand thuis is',
        'Stiftung Warentest raadt aan de droger niet onbeheerd te laten draaien, bijvoorbeeld als je weg bent. Hang een rookmelder in de ruimte waar hij staat.',
      ),
      (
        'Laadpaal of warmtepomp: het net mag hem dimmen',
        'De netbeheerder mag nieuwe laadpalen, warmtepompen en thuisbatterijen dimmen, maar nooit helemaal uitzetten. Een goedkoper nettarief per tijdstip krijg je alleen met een van die apparaten. Het geldt dan voor alle stroom via dezelfde meter.',
      ),
      // Weetjes editor for Germany, research of 27 November 2026.
      (
        'Geen btw op zonnepanelen en thuisbatterij',
        'Op zonnepanelen op of bij je woning betaal je geen btw. Dat geldt ook voor de omvormer, de montage en een thuisbatterij.',
      ),
      (
        'Huur of appartement: je mag om balkonpanelen vragen',
        'Een verhuurder moet een stekkerzonnepaneel in principe toestaan; alleen een andere look is geen reden voor nee, besliste het hoogste Duitse hof. In een koopappartement moeten de eigenaren het ook toestaan, maar zij beslissen mee over hoe.',
      ),
      (
        'Geen inkomstenbelasting over je zonnestroom',
        'Wat panelen tot 30\u00A0kWp op een eengezinswoning opleveren, is vrij van inkomstenbelasting. Dat geldt ook voor de vergoeding voor stroom die het net op gaat.',
      ),
      (
        'Elke leverancier moet een dynamisch tarief aanbieden',
        'Sinds 2025 moet elke stroomleverancier een dynamisch tarief aanbieden. Daarvoor heb je een slimme meter nodig. Die mag je zelf aanvragen; een eenmalig bedrag tot 100\u00A0euro geldt als redelijk.',
      ),
      (
        'De beursprijs verandert elk kwartier',
        'Sinds oktober 2025 heeft de stroombeurs een prijs per kwartier. Biedingen voor morgen moeten om 12:00 binnen zijn, dus in de middag zijn de prijzen voor morgen bekend.',
      ),
      (
        '573 uur met een negatieve stroomprijs',
        'In 2025 was de beursprijs voor stroom in 573 uur negatief, meer dan in 2024 (457 uur). Met een dynamisch tarief zijn zulke uren de goedkoopste momenten om te wassen.',
      ),
      (
        'In de winter veel minder zon',
        'In juni en juli valt er gemiddeld meer dan 160\u00A0kWh zonlicht per maand op elke vierkante meter, in december minder dan 20\u00A0kWh. Je panelen leveren in de winter dus veel minder.',
      ),
      (
        'Koude, zonnige dagen zijn goed voor panelen',
        'Zonnepanelen werken beter als het koud is. Een heldere, koude dag levert daardoor vrij veel stroom op.',
      ),
      (
        'Een kort wasprogramma bespaart geen stroom',
        'Een kort programma bespaart tijd, geen energie. De temperatuur telt veel meer dan de duur. Kies voor gewone was het Eco-programma.',
      ),
      (
        'Vaatwasser: niet eerst afspoelen',
        'Een volle vaatwasser in het Eco-programma is zuiniger dan afwassen met de hand. Spoel de vaat niet eerst af, zeker niet met warm water.',
      ),
      (
        '2025: recordjaar voor zonnestroom',
        'In 2025 kwam 16% van alle stroom die in Duitsland werd gemaakt uit zonnepanelen: 70,1\u00A0miljard kWh. Zo veel was het nog nooit in een heel jaar sinds de telling in 2018 begon.',
      ),
      (
        'Je zonnestroom delen met anderen',
        'Sinds 1\u00A0juni 2026 moet je netbeheerder het mogelijk maken om stroom van je installatie te delen met anderen in zijn netgebied (energy sharing). De rest van hun stroom kopen zij nog bij een leverancier.',
      ),
    ],
    Country.at => const [
      (
        'Zelf gebruiken is meestal meer waard',
        'Veel leveranciers betalen maar zo\'n 2\u2060–\u20606\u00A0cent per kWh die je teruglevert (2026). OeMAG betaalt de marktprijs, die elke maand opnieuw wordt vastgesteld. Stroom van het net kost veel meer.',
      ),
      (
        'Nieuwe installatie: netbeheerder mag terugleveren begrenzen',
        'Bij een nieuwe of grotere installatie mag de netbeheerder het terugleveren begrenzen tot 70% van het vermogen van je panelen. Je levert dan maar zo\'n 2% per jaar minder terug. Gebruik op zonnige middagen meer zelf.',
      ),
      _weetje2,
      (
        'Thuisbatterij: reken eerst na',
        'Een batterij verdient zich vaak pas na veel jaren terug. Sommige deelstaten geven subsidie, bijvoorbeeld Burgenland. Reken het na met je eigen verbruik.',
      ),
      _weetje3,
      (
        'Zomer: goedkoper net van 10:00 tot 16:00',
        'Van 1 april tot 30 september is het nettarief per kWh elke dag van 10:00 tot 16:00 20% lager (2026). In 2027 komt dit tijdvak terug. Je hebt een slimme meter nodig die je verbruik per kwartier meet.',
      ),
      // Austria weetjes editor, 27 November 2026 (sources in
      // weetjes_bronnen.dart).
      (
        'Zonnestroom delen zonder vereniging',
        'Met de nieuwe stroomwet (ElWG) mag je zonnestroom ook delen via een P2P-contract (peer-to-peer). Je hoeft geen vereniging meer op te richten. De prijs spreek je zelf af, ook gratis mag.',
      ),
      (
        'Energiegemeenschap: minder heffingen op gedeelde stroom',
        'In een energiegemeenschap (EEG) betaal je over gedeelde stroom geen elektriciteitsbelasting en geen bijdrage voor groene stroom. In de lokale of regionale zone is ook het nettarief lager.',
      ),
      (
        'Een korte piek bij het aanzetten telt niet vanzelf',
        'Voor de nieuwe prijs voor je hoogste piek telt het gemiddelde van een heel kwartier. Een paar minuten veel stroom bij het aanzetten van een apparaat maakt dat kwartier niet vanzelf duur.',
      ),
      (
        'Vanaf oktober 2027: \'s nachts goedkoper net in de winter',
        'Van 1 oktober tot 31 maart wordt het nettarief elke nacht van 23:00 tot 05:00 lager, voor het eerst in oktober 2027. Je netbeheerder moet je slimme meter per kwartier kunnen uitlezen.',
      ),
      (
        'Meten per kwartier: vaak zet je het zelf aan',
        'Voor het goedkopere nettarief in de zomer heb je een slimme meter nodig die per kwartier meet. Dat kun je meestal zelf aanzetten in het klantenportaal.',
      ),
      (
        'Een dynamisch contract past niet bij iedereen',
        'Bij een dynamisch contract verandert de prijs elk uur of zelfs elk kwartier. De prijzen hoor je pas de dag ervoor. Gebruik je stroom vooral vroeg in de ochtend en \'s avonds, dan is een vast tarief volgens het ministerie waarschijnlijk beter.',
      ),
      (
        'Sociaal tarief: 6 cent per kWh voor de energie',
        'Ben je vrijgesteld van de ORF-bijdrage (niet als student), dan betaal je voor de energie maar 6 cent per kWh, voor hoogstens 2.900 kWh per jaar. Nettarief, belastingen en heffingen komen erbij.',
      ),
      (
        'Warmtepomp: tot 5.000 euro subsidie in 2027',
        'Vervang je een verwarming op olie, gas, kolen of elektrische accukachels door een warmtepomp, dan krijg je in 2027 tot 5.000 euro, zolang er geld is. Vraag het aan vóór je iets bestelt: eerder werk telt niet mee.',
      ),
      (
        'Zon verschilt sterk per streek',
        'In Neusiedl am See schijnt de zon gemiddeld zo\'n 2.100 uur per jaar, in Krimml maar zo\'n 1.360 uur. Hoeveel zonnestroom je maakt, hangt dus sterk af van waar je woont.',
      ),
      (
        'Zo\'n 11 GW aan zonnepanelen',
        'Eind 2025 lag er in Oostenrijk zo\'n 11 GW aan zonnepanelen. Alleen al in 2025 kwam er zo\'n 1,8 GW bij.',
      ),
      (
        'Meer elektrische auto\'s dan benzine en diesel samen',
        'In oktober 2026 kwamen er in Oostenrijk 8.434 nieuwe elektrische auto\'s bij. Voor de tweede maand op rij waren dat er meer dan nieuwe benzine- en dieselauto\'s samen.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Stekkerpanelen: onder 800\u00A0W',
        'Onder 800\u00A0watt heb je geen netcontract nodig. Meld je panelen twee weken voordat je ze aanzet bij je netbeheerder.',
      ),
      (
        'Vanaf 2027: je hoogste kwartier gaat meetellen',
        'Vanaf 2027 rekent je netbeheerder ook op je hoogste kwartier van de maand. Wanneer dat begint, verschilt per netgebied. Uiterlijk op 1 juli 2028 geldt het voor iedereen. Zet grote apparaten na elkaar aan: dan blijft die piek laag.',
      ),
    ],
    Country.ch => const [
      (
        'Zelf gebruiken levert zo\'n 15⁠–⁠20\u00A0Rp per kWh meer op dan terugleveren',
        'Stroom van het net kost in 2026 zo\'n 27,7\u00A0Rp per kWh (mediaan). Voor teruggeleverde stroom krijg je 6\u2060–\u206013\u00A0Rp, afhankelijk van je energiebedrijf.',
      ),
      (
        'Zelf verbruiken loont het meest',
        'Stroom van het net kost vanaf 1 januari 2027 zo\'n 26,5 Rp per kWh (mediaan). Teruggeleverde stroom levert veel minder op, dus zelf gebruiken bespaart het meest.',
      ),
      (
        "Veel netbeheerders: hoogstens 70% terugleveren",
        "Veel netbeheerders (zoals CKW en WWZ) laten nieuwe installaties, en installaties met een nieuwe omvormer, hoogstens 70% van het vermogen van de panelen terugleveren. Volgens de wet mag je daardoor sinds 1 januari 2026 hoogstens 3% van je stroom per jaar verliezen. Gebruik op zonnige middagen meer zelf.",
      ),
      (
        'Vanaf 2027 kan de vergoeding de marktprijs volgen',
        'Vanaf 1 januari 2027 mag je energiebedrijf de prijs betalen van het moment dat je teruglevert. Op zonnige middagen is die vaak laag. Kleine installaties houden een wettelijk minimum.',
      ),
      (
        'Kijk naar je nacht- en middagtarief',
        'Veel energiebedrijven schaffen het goedkope nachttarief af. Sommige maken juist de middag goedkoper. Kijk naar je eigen tarief voordat je \'s nachts wast.',
      ),
      (
        'Stekkerpanelen: tot 600\u00A0W',
        'Kleine stekkerpanelen mogen tot 600\u00A0watt. Meld ze bij je netbeheerder voordat je ze aanzet.',
      ),
      _weetje2,
      _weetje1,
      _weetje3,
      // Switzerland weetjes editor, research of 27 November 2026:
      // sources in data/weetjes_bronnen.dart.
      (
        "Zonnestroom delen met buren: 40% minder netkosten",
        "Sinds 1 januari 2026 mag je met buren in hetzelfde netgebied een lokale elektriciteitsgemeenschap (LEG) vormen. Voor de gedeelde zonnestroom betaal je 40% minder nettarief, of 20% als de stroom via een transformator moet.",
      ),
      (
        "Kleine installaties: minstens 6\u00A0Rp per kWh",
        "Voor installaties onder 30 kW geldt een wettelijk minimum van 6\u00A0Rp per kWh voor teruggeleverde zonnestroom. Is de marktprijs lager, dan betaalt je netbeheerder het verschil per kwartaal bij.",
      ),
      (
        "Steile panelen krijgen een bonus",
        "Staan je panelen minstens 75 graden schuin, zoals op een gevel? Dan krijg je bij Pronovo een bonus bovenop de eenmalige subsidie: 400 CHF per kW als ze in de gevel zijn ingebouwd, 200 CHF per kW als ze ertegenaan hangen.",
      ),
      (
        "Eenmalige subsidie vanaf 2 kW",
        "De eenmalige subsidie van Pronovo krijg je alleen voor installaties van minstens 2 kW op een vaste plek. Een klein stekkerpaneel valt daar niet onder.",
      ),
      (
        "2027: stroom en net kosten bijna evenveel",
        "In 2027 betaalt een doorsnee huishouden zo'n 11,35\u00A0Rp per kWh voor de stroom zelf en 10,94\u00A0Rp voor het net (mediaan). Het tarief van jouw gemeente staat op strompreis.elcom.admin.ch.",
      ),
      (
        "Een dynamisch nettarief mag nu",
        "Sinds 2026 mag je netbeheerder een dynamisch nettarief rekenen dat gebruik op rustige momenten beloont. Is dat zijn standaardtarief, dan moet hij ook een tarief zonder dynamisch deel aanbieden.",
      ),
      (
        "Wasmachine: zo'n 10% van je stroom",
        "Een wasmachine gebruikt gemiddeld zo'n 10% van de stroom van een huishouden. Kies het spaarprogramma op 20\u2060–\u206030 graden: het duurt langer, maar het korte programma gebruikt veel meer stroom en water.",
      ),
      (
        "Vaatwasser wint van afwassen met de hand",
        "Een moderne vaatwasser gebruikt voor dezelfde vaat de helft van het water en een kwart minder stroom dan afwassen met de hand. Zet hem pas aan als hij vol is en spoel niet voor.",
      ),
      (
        "Zonnestroom dekt bijna 14% van het verbruik",
        "In 2025 maakten zonnepanelen in Zwitserland 7948 GWh stroom. Dat is 13,7% van alle stroom die het land dat jaar verbruikte.",
      ),
      (
        "In april was zonnestroom maar 2,3\u00A0Rp waard",
        "In april 2026 was zonnestroom op de markt gemiddeld maar 2,3\u00A0Rp per kWh waard (zonder btw). Stroom van het net kost ruim tien keer zoveel. Zelf gebruiken loont in de lente dus extra.",
      ),
      (
        "Zie hoeveel zon je dak vangt",
        "Op sonnendach.ch laat de overheid per dak zien hoeveel stroom en warmte het kan opleveren. Er is ook een versie voor gevels.",
      ),
      (
        "Een auto staat 23 uur per dag stil",
        "Een personenauto staat volgens EnergieSchweiz gemiddeld 23 uur per dag stil. Er is dus vaak tijd om een elektrische auto te laden als de zon schijnt.",
      ),
    ],
    Country.li => const [
      (
        'Vraag wat je krijgt voor teruggeleverde stroom',
        'Vergelijk de vergoeding voor teruggeleverde stroom met je stroomprijs. Kost stroom van het net meer, dan bespaart zelf gebruiken het meest.',
      ),
      _weetje2,
      _weetje1,
      _weetje3,
      (
        'Vanaf 2027: je hoogste kwartier telt mee',
        'Vanaf 1 januari 2027 rekent Liechtensteinische Kraftwerke (LKW) CHF\u00A02,10 per kW voor je hoogste kwartier van de maand, en 2,10\u00A0Rp per kWh extra van 17:00 tot 22:00. Zet apparaten na elkaar aan.',
      ),
      // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
      (
        'Teruglevering: de beursprijs van elk kwartier',
        'Bij de marktprijsvergoeding van LKW krijgt teruggeleverde stroom de beursprijs van elk kwartier, maar nooit minder dan nul. Op zonnige middagen is die prijs vaak laag: dan loont zelf gebruiken het meest.',
      ),
      (
        '303 uur een stroomprijs onder nul',
        'In 2025 was de prijs op de stroombeurs 303 uur lager dan nul. Door de vele zonnepanelen gebeurt dat steeds vaker. Het laagst was het op 11 mei tussen 13:00 en 14:00.',
      ),
      (
        'Het net kost in de zomer minder',
        'In 2027 kost het net bij LKW 6,70 Rp per kWh van 1 april tot 30 september. Van oktober tot maart is dat 8,80 Rp per kWh (zonder btw).',
      ),
      (
        'LKWfree: vanaf 2027 een prijs per kwartier',
        'Vanaf 2027 volgt het dynamische tarief LKWfree de beursprijs van elk kwartier, plus 1,40 Rp per kWh. De prijzen voor morgen zie je een dag vooraf.',
      ),
      (
        'Ander tarief? Alleen per 1 januari of 1 juli',
        'Je kunt bij LKW alleen per 1 januari of 1 juli van tarief wisselen. Geef het twee maanden vooraf door: voor 1 juli dus uiterlijk eind april.',
      ),
      (
        'Zonnepanelen: 650 CHF per kWp van het land',
        'Op een bestaand dak geeft het land 650 CHF per kWp, voor 10 kWp dus 6.500 CHF. De gemeente geeft er meestal nog tot hetzelfde bedrag bij. Vraag het bij je gemeente.',
      ),
      (
        'Subsidie? Eerst de toezegging, dan beginnen',
        'Begin pas met zonnepanelen of een warmtepomp als je de toezegging van de subsidie hebt. Begin je eerder, dan vervalt je recht op subsidie.',
      ),
      (
        'Warmtepompboiler: 750 CHF subsidie',
        'Voor een warmtepompboiler voor warm water geeft het land 750 CHF. Per woning krijgt één boiler subsidie.',
      ),
      (
        'Een op de drie gebouwen maakt zonnestroom',
        'Eind 2025 draaiden in Liechtenstein 3852 zonne-installaties, samen 87,1 MWp. Zo maakt ongeveer een derde van alle gebouwen zelf zonnestroom.',
      ),
      (
        'Was op 20 graden',
        'Niet erg vuile was wordt op 20 graden goed schoon, zegt LKW. Dat spaart tot 70% energie tegenover wassen op 60 graden.',
      ),
      // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
      (
        'Stekkerpanelen: tot 600\u00A0W',
        'Kleine stekkerpanelen mogen tot 600\u00A0watt. Meld ze aan bij LKW. LKW past je meter gratis aan.',
      ),
    ],
    Country.lu => const [
      (
        'Terugleveren of zelf gebruiken?',
        'Kijk wat je krijgt voor teruggeleverde stroom en vergelijk dat met je stroomprijs. Kost stroom van het net meer, dan loont zelf gebruiken het meest.',
      ),
      _weetje2,
      _weetje1,
      _weetje3,
      // Weetjes editor Luxembourg (27 November 2026): sources in
      // data/weetjes_bronnen.dart.
      (
        'Vaste vergoeding voor panelen uit 2027',
        'Begint je installatie tot 10 kWp in 2027 met terugleveren, dan is de vaste vergoeding 0,1293 euro per kWh. Van 10 tot 30 kWp is dat 0,1215 euro.',
      ),
      (
        'Klimabonus of vaste vergoeding',
        'Krijg je Klimabonus voor nieuwe zonnepanelen, dan zie je af van een vaste vergoeding voor teruggeleverde stroom. Je overschot mag je wel verkopen tegen de marktprijs.',
      ),
      (
        'Klimabonus direct van de factuur',
        'Vanaf 1 januari 2027 kan de Klimabonus voor nieuwe zonnepanelen, met of zonder batterij, direct van de factuur af. Het bedrijf moet het hele bedrag als korting aan jou doorgeven.',
      ),
      (
        'Thuisbatterij: tot 2.250 euro Klimabonus',
        'Voor een thuisbatterij bij je zonnepanelen krijg je Klimabonus. De batterij moet minstens 2 kWh zijn; vanaf 9 kWh krijg je het maximum van 2.250 euro.',
      ),
      (
        'Warmtepomp: hogere Klimabonus tot eind juni 2027',
        'Bestel je uiterlijk 30 juni 2027 een warmtepomp voor een bestaande woning, dan is de Klimabonus hoger. De factuur moet er dan uiterlijk 31 december 2028 zijn.',
      ),
      (
        'Je slimme meter meet elk kwartier',
        'De Smarty-meter van Creos slaat je stroomverbruik elk kwartier op. Op de meter zit een aansluiting voor een los scherm of een smart-home-systeem.',
      ),
      (
        'Juli: zes keer zoveel zon als december',
        'Volgens MeteoLux schijnt de zon in juli gemiddeld zo\'n zes keer zo lang als in december. Je panelen leveren in de winter dus veel minder op.',
      ),
      (
        'De zon is de grootste stroombron',
        'In 2025 kwam 34% van de stroom die in Luxemburg werd gemaakt van de zon. Voor het eerst haalde zon daarmee de wind in.',
      ),
      (
        'Oudere installatie? Gratis naar zelf gebruiken',
        'Levert je oudere installatie alle stroom aan het net? Je kunt zonder extra kosten overstappen naar zelf gebruiken. Neem daarvoor contact op met je netbeheerder.',
      ),
      (
        'Droger: kies strijkdroog',
        'Het programma strijkdroog gebruikt minder energie dan kastdroog. Nog zuiniger: hang je was buiten en centrifugeer hem eerst goed.',
      ),
      (
        'Stroomkorting ook in 2027',
        'De regering heeft afgesproken dat ze in 2027 nog 4 cent per kWh (met btw) van je stroomprijs betaalt. Dat geldt voor huishoudens die minder dan 25.000 kWh per jaar gebruiken.',
      ),
      (
        'Netkosten: let op je vermogen',
        'Sinds 1 januari 2025 heeft elk huishouden een referentievermogen. Gebruik je meer stroom tegelijk, dan kost dat extra deel meer per kWh. Voor de meeste huishoudens scheelt dat nu weinig. Apparaten na elkaar aanzetten helpt.',
      ),
    ],
    Country.gb => const [
      (
        'Zelf gebruiken is meer waard dan terugleveren',
        'Elke kWh die je zelf gebruikt, bespaart zo\'n 33p (prijsplafond januari\u2060–\u2060maart 2027). De meeste exporttarieven betalen 3p tot 15p per kWh.',
      ),
      (
        'Kijk wat je exporttarief betaalt',
        'Grote leveranciers moeten meer dan 0p per teruggeleverde kWh betalen. Sommige betalen maar zo\'n 3p, tarieven voor eigen klanten vaak 12p tot 15p. Je exportleverancier hoeft niet je stroomleverancier te zijn.',
      ),
      (
        'Oude Feed-in Tariff? Elke eigen kWh telt',
        'Met een oude Feed-in Tariff zonder exportmeter telt je export meestal als de helft van wat je panelen maken. Meer zelf gebruiken verlaagt die vergoeding niet.',
      ),
      (
        'Stekkerpanelen mogen sinds 27\u00A0augustus 2026',
        'In Engeland, Schotland en Wales mag je één goedgekeurde stekkerset tot 800\u00A0W per woning gebruiken. Koop een complete set. In Noord-Ierland mag het nog niet.',
      ),
      (
        'Geen btw op stroom tot 31\u00A0maart 2027',
        'Van 1 oktober 2026 tot 31 maart 2027 is er geen btw op stroom thuis. Zonnepanelen en batterijen die een installateur plaatst, hebben tot dan ook 0% btw.',
      ),
      (
        'Noord-Ierland: zelf gebruiken loont het meest',
        'Stroom van Power NI kost sinds juli 2026 zo\'n 34p per kWh met btw. Voor export betaalt Power NI 11,88p per kWh van 1 oktober 2026 tot 30 september 2027, één keer per jaar uitbetaald.',
      ),
      (
        'Elektrische auto: de laadpaal kan later starten',
        'Nieuwe laadpalen thuis mijden standaard de drukke uren op werkdagen. Dat kun je veranderen. Ze kunnen ook tot een half uur later starten dan ingesteld. Laden kan dus na de getoonde tijd beginnen.',
      ),
      (
        'Laat de droger alleen draaien als je thuis bent',
        'De brandweer van Cornwall raadt aan een wasmachine of droger nooit \'s nachts of zonder toezicht te laten draaien. De Londense brandweer raadt aan het pluizenfilter van de droger na elke beurt schoon te maken.',
      ),
      (
        'Warmtepompdroger? Kijk of hij wordt teruggeroepen',
        'De Londense brandweer vraagt te stoppen met bepaalde warmtepompdrogers van Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona en Montpellier. Kijk of de jouwe erbij is en laat hem aanpassen.',
      ),
      // GB weetjes editor (27 November 2026): ten sourced facts,
      // see weetjes_bronnen.dart.
      (
        'Economy 7: goedkope uren meestal \'s nachts',
        'Met Economy 7 heb je elke nacht zeven goedkopere uren, meestal van 00:00 tot 07:00. De precieze uren hangen af van je leverancier en je meter. Kijk op je rekening.',
      ),
      (
        'Stroom is vroeg in de avond het duurst',
        'Op de groothandelsmarkt is stroom meestal het duurst in de avondpiek en het goedkoopst \'s nachts. Ofgem noemt 16:00 tot 19:00 de avondpiek.',
      ),
      (
        'Geld voor minder stroom op drukke momenten',
        'Met de Demand Flexibility Service van NESO, die het stroomsysteem beheert, kan je leverancier je belonen als je op drukke momenten minder stroom gebruikt. Je hebt een slimme meter nodig. Een keer overslaan kost niets.',
      ),
      (
        'Hoe schoon is je stroom? Kijk dagen vooruit',
        'NESO voorspelt per regio in Groot-Brittannië hoe schoon de stroom is, meer dan vier dagen vooruit, op carbonintensity.org.uk. Zet je apparaten aan als de stroom het schoonst is.',
      ),
      (
        'Uitgestelde start: hooguit een dag vooruit',
        'Volgens de wet kun je de uitgestelde start van een nieuwe wasmachine, was-droogcombinatie of vaatwasser niet meer dan een dag vooruit zetten. Zet hem dus hooguit een dag voor de zonnige uren klaar.',
      ),
      (
        'Stekkerpaneel in Engeland: niet op hout',
        'Zonder bouwvergunning mag een stekkerpaneel in Engeland niet aan een houten muur, balkon, schutting of hek, of aan houten gevelbekleding. Kies een plek die niet van hout is.',
      ),
      (
        'Geen inkomstenbelasting op verkochte zonnestroom',
        'Over stroom die je verkoopt van panelen bij je huis betaal je geen inkomstenbelasting. Voorwaarde: je wilt niet veel meer stroom opwekken dan je huis gebruikt.',
      ),
      (
        'Shetland: mei is zonniger dan juni',
        'In Lerwick op Shetland schijnt de zon in mei gemiddeld zo\'n 192 uur, meer dan in juni (148 uur). In december is het maar zo\'n 21 uur.',
      ),
      (
        'Noord-Ierland: Economy 7 schuift mee met de klok',
        'Bij Power NI lopen de zeven goedkope uren van 01:00 tot 08:00 in de wintertijd en van 02:00 tot 09:00 in de zomertijd. Ze schuiven mee als de klok verzet wordt.',
      ),
      (
        'Noord-Ierland: mei is de zonnigste maand',
        'In Noord-Ierland schijnt de zon het meest in mei en het minst in december. In juli en augustus is er vaak minder zon dan je denkt, door meer wolken en westenwind.',
      ),
    ],
    Country.fr => const [
      (
        'Zelf gebruiken is zo\'n €\u00A00,19 per kWh waard',
        'Stroom van het net kost zo\'n €\u00A00,20 per kWh (tarif Bleu Base sinds 1 augustus 2026). Nieuwe installaties (vanaf 5 juni 2026) krijgen maar €\u00A00,011 per teruggeleverde kWh.',
      ),
      (
        'Geen zonnepremie meer voor nieuwe installaties',
        'Sinds 5 juni 2026 krijgen nieuwe installaties geen „prime à l\'autoconsommation” meer, en is de vergoeding gedaald naar €\u00A00,011 per kWh. Oudere contracten houden hun tarief 20 jaar.',
      ),
      (
        'Goedkope uren schuiven naar de middag',
        'Enedis verplaatst een deel van de „heures creuses” naar de middag, afhankelijk van het seizoen. Kijk op je rekening of jouw uren veranderd zijn.',
      ),
      (
        'Stekkerset: eerst melden bij Enedis',
        'Een plug-and-play-zonneset meld je bij Enedis met de gratis CACSI-overeenkomst. Stroom die de set het net op stuurt, wordt niet betaald. Laat je apparaten dus draaien als de set stroom maakt.',
      ),
      (
        'Tempo: gebruik je zonnestroom op rode dagen',
        'Met de optie Tempo kost stroom in de piekuren op de 22 rode dagen meer dan €\u00A00,70 per kWh. Laat je apparaten op een rode dag op zonnestroom draaien, of wacht op een blauwe dag.',
      ),
      (
        'Laat de droger alleen draaien als je thuis bent',
        'Een brandweerman raadt af de droger te laten draaien als je weg bent of slaapt. Maak het pluizenfilter na elke beurt schoon. In elke woning hoort een rookmelder.',
      ),
      // French weetjes editor (research of 27 November 2026).
      (
        'Zonnepanelen op je dak? Eerst naar de gemeente',
        'Voor zonnepanelen op een dak dien je eerst een „déclaration préalable” in bij de mairie. Is je dossier compleet, dan heeft de gemeente 1 maand om te antwoorden. Geen antwoord op tijd is meestal ja.',
      ),
      (
        '5,5% btw op kleine zonne-installaties',
        'Panelen tot 9 kW op een woning krijgen 5,5% btw in plaats van 20%. De installateur moet erkend zijn en je moet de stroom ter plekke gebruiken. Een thuisbatterij valt er niet onder.',
      ),
      (
        'Tot 3 kWp: geen belasting op verkochte stroom',
        'Geld voor stroom van een installatie tot 3 kWp is vrij van inkomstenbelasting en sociale heffingen. Dat geldt bij verkoop van alles of van je overschot, als de installatie niet voor je werk is.',
      ),
      (
        'Tempo: de kleur van morgen om 10:30',
        'RTE zet elke dag om 10:30 de Tempo-kleur van morgen online. Zo weet je op tijd of je de wasmachine beter vandaag of morgen laat draaien.',
      ),
      (
        '24 en 31 december zijn nooit rood',
        'Sinds 1 november 2026 kunnen 24 en 31 december geen rode Tempo-dag meer zijn. Ze kunnen nog wel blauw of wit zijn.',
      ),
      (
        'Altijd minstens 5 goedkope uren in de nacht',
        'Ook met goedkope uren in de middag houd je \'s nachts minstens 5 goedkope uren achter elkaar, tussen 23:00 en 07:00.',
      ),
      (
        'Boiler met een tijdklok? Zet hem zelf om',
        'Een boiler die aan je meter hangt, volgt de nieuwe goedkope uren vanzelf. Gebruik je een losse tijdklok, zet die dan zelf goed als je uren veranderen.',
      ),
      (
        'Het gereguleerde tarief verandert in februari en augustus',
        'Het tarif Bleu verandert twee keer per jaar, in februari en in augustus. Kijk dan of verschuiven nog net zoveel bespaart.',
      ),
      (
        'Rond de middag is stroom soms minder dan gratis',
        'In 2025 was de groothandelsprijs 513 uur negatief, vooral rond de middag van april tot augustus. Met een vaste prijs zie je dat niet op je rekening.',
      ),
      (
        'Het zuiden krijgt bijna twee keer zoveel zon',
        'Brest en Rouen krijgen zo\'n 1.500 uur zon per jaar, Marseille zo\'n 2.800. Hoe zuidelijker je woont, hoe meer stroom je panelen maken.',
      ),
      (
        'EcoWatt: het weerbericht voor stroom',
        'EcoWatt van RTE en ADEME laat zien hoe druk het net is. Groen: geen alarm. Oranje: het net is krap. Rood: heel krap, en zonder minder verbruik volgen stroomonderbrekingen.',
      ),
      (
        'Thuisbatterij: in Frankrijk zelden rendabel',
        'Volgens photovoltaique.info verdient een batterij voor je eigen zonnestroom zich in Frankrijk zelden terug, omdat hij veel kost. Laat je apparaten liever draaien als de zon schijnt.',
      ),
    ],
    Country.dk => const [
      (
        'Zelf gebruiken is meer waard dan verkopen',
        'Overschot wordt betaald tegen de uurprijs van de markt, in het voorjaar rond het middaguur vaak maar zo\'n 20\u00A0øre per kWh. Stroom kopen kost veel meer: daar komen nettarief en btw bij.',
      ),
      (
        'Vermijd 17\u2060–\u206021\u00A0uur in de winter',
        'Van 1 oktober tot 31 maart rekenen de meeste netbedrijven van 17:00 tot 21:00 hun hoogste tarief. Bij Radius is dat in de winter van 2026\u2060–\u206027 zo\'n 100\u00A0øre per kWh, tegen zo\'n 11\u00A0øre \'s nachts.',
      ),
      (
        'Elektriciteitsbelasting is bijna nul in 2026 en 2027',
        'De elafgift is van 1 januari 2026 tot 31 december 2027 zo\'n 1\u00A0øre per kWh, voorheen zo\'n 90\u00A0øre. Stroom is goedkoper, dus verschuiven naar de zon bespaart iets minder.',
      ),
      (
        'Balkonpanelen: niet in een gewoon stopcontact',
        'In Denemarken mag je zonnepanelen niet via een gewone stekker aansluiten. Balkonpanelen mogen alleen als een erkende elektricien ze aansluit zoals een gewone installatie.',
      ),
      (
        'Droger: rookmelder en een schoon filter',
        'Volgens Bolius kan een werkende rookmelder bij brand levens redden: test hem geregeld. Maak het pluizenfilter van de droger na elke beurt schoon.',
      ),
      (
        'Het nettarief verandert over de dag',
        'Volgens Forbrugerrådet Tænk verandert het nettarief over de dag, met een vaste en met een variabele prijs. In de winter is het meestal het hoogst van 17:00 tot 21:00. Zet wat kan in de goedkoopste uren.',
      ),
      // Denmark weetjes editor (27 November 2026): researched facts with official sources.
      (
        'Zet de vriezer niet uit in dure uren',
        'Het Deense energieagentschap zegt: zet de vriezer niet uit om een paar kronen te besparen. Je eten blijft minder lang goed, en daarna gebruikt de vriezer juist meer stroom om weer koud te worden.',
      ),
      (
        'Lang eco-programma is zuiniger',
        'Een kort vaatwasprogramma gebruikt vaak meer energie dan een lang eco-programma, zegt Sparenergi. Kies eco en laat het rustig draaien als de zon schijnt.',
      ),
      (
        'Uitgestelde start kost bijna niets',
        'Een wasmachine die wacht op de starttijd gebruikt maar een paar watt, zegt Sparenergi. Later starten loont zelfs met een vaste kWh-prijs: het transport van stroom is \'s nachts goedkoper.',
      ),
      (
        'Meeste zon rond het Kattegat en op Bornholm',
        'In Denemarken schijnt de zon gemiddeld zo\'n 1.669 uur per jaar (1991–2020). Rond het Kattegat en op Bornholm is de meeste zon, in het midden van Jutland de minste.',
      ),
      (
        'In juni vijf keer zoveel zon als in december',
        'Normaal schijnt de zon in juni zo\'n 227 uur en in december maar zo\'n 43 uur (DMI, 1991–2020). In de winter maken zonnepanelen dus veel minder stroom.',
      ),
      (
        'Panelen werken ook zonder zichtbare zon',
        'Denemarken is niet het land met de meeste zonuren. Toch werkt zonne-energie hier goed, zegt Energistyrelsen: de zon hoeft niet zichtbaar te zijn om stroom te maken.',
      ),
      (
        'Het eerste windpark op zee ter wereld',
        'Het eerste windpark op zee ter wereld is Deens: Vindeby, voor de kust van Lolland, uit 1991. Nu komt meer dan 40% van de Deense stroom uit windmolens.',
      ),
      (
        'Zo\'n 175.000 zonne-installaties',
        'Op 30 september 2026 waren in Denemarken 175.455 zonne-installaties op het net aangesloten, samen zo\'n 5.468\u00A0MW.',
      ),
      (
        'Een op de vier auto\'s rijdt elektrisch',
        'Eind oktober 2026 waren er in Denemarken 741.200 elektrische personenauto\'s: 24,9% van alle auto\'s. Bijna 9 op de 10 zijn van huishoudens.',
      ),
      (
        'Auto laden via een stopcontact: hooguit 6\u00A0A',
        'Een gewoon Deens stopcontact kan langere tijd maar 6\u00A0A aan, zegt Sikkerhedsstyrelsen. Beter: een laadgroep met eigen aardlekschakelaar, aangelegd door een erkend installateur (Bolius).',
      ),
      (
        'Aftrek voor het plaatsen van panelen of warmtepomp',
        'Het arbeidsloon voor zonnepanelen (ook met batterij) of een warmtepomp telt voor het håndværkerfradrag: tot 9.200\u00A0kr. per persoon in 2027 (9.000\u00A0kr. in 2026). Materiaal telt niet, en betaal niet contant.',
      ),
      (
        'Zonnestroom verkopen: tot 7.000\u00A0kr. belastingvrij',
        'Stroom die je zelf gebruikt is belastingvrij. Verkoop je voor meer dan 7.000\u00A0kr. per jaar, dan telt meestal 60% van het deel daarboven als inkomen (Skattestyrelsen).',
      ),
    ],
    Country.world => const [
      (
        'Eigen zonnestroom gebruiken loont vaak het meest',
        'Kijk wat je krijgt voor stroom die je teruglevert, en wat je betaalt voor stroom uit het net. Is kopen duurder? Gebruik dan je eigen stroom als de zon schijnt.',
      ),
      (
        'De regels verschillen per land',
        'Salderen, terugleververgoeding, stekkerpanelen en nettarieven verschillen per land en soms per regio. Vraag je netbeheerder of energieleverancier wat voor jou geldt.',
      ),
      (
        'Stekkerpanelen: check eerst de regels',
        'In sommige landen mag je kleine panelen in een stopcontact steken. In andere landen mag alleen een elektricien ze aansluiten.',
      ),
      (
        'Droger: alleen als je thuis bent',
        'Laat de droger alleen draaien als je thuis en wakker bent. Maak het pluizenfilter na elke keer schoon. Zorg voor een werkende rookmelder.',
      ),
      (
        'De voorspelling kan hier minder precies zijn',
        'Hier komt de voorspelling uit een weermodel, niet uit metingen in de buurt. Een wolk kan eerder of later komen dan het model laat zien. Kijk ook zelf naar de lucht.',
      ),
      // World weetjes of 27 November 2026 (world weetjes editor),
      // sources in weetjes_bronnen.dart.
      (
        'Zuidelijk halfrond: zomer rond december',
        'Woon je ten zuiden van de evenaar? Dan is het zomer rond december en winter rond juni. De zonnigste maanden vallen daar rond de jaarwisseling.',
      ),
      (
        'In januari is de aarde het dichtst bij de zon',
        'Toch is het dan winter in het noorden. De seizoenen komen door de schuine stand van de aarde, niet door de afstand tot de zon.',
      ),
      (
        'De zonnemiddag schuift door het jaar',
        'Het moment dat de zon het hoogst staat, heet zonnemiddag. Het verschuift door het jaar, dus het valt niet elke dag op dezelfde kloktijd.',
      ),
      (
        'Zonnepanelen houden van kou',
        'Zonnecellen werken meestal het best bij lage temperaturen. Een zonnige, koele dag is dus goed voor je panelen.',
      ),
      (
        'Wassen: de meeste energie gaat naar warm water',
        'Ongeveer 90% van de energie van een wasmachine gaat naar het verwarmen van water. Een koudere was gebruikt veel minder stroom.',
      ),
      (
        'Vaatwasser: liever vol, niet voorspoelen',
        'Een vaatwasser gebruikt half of helemaal vol ongeveer even veel stroom en water. Voorspoelen kost extra water en energie: schraap alleen de resten eraf.',
      ),
      (
        'Warmtepompdroger: veel minder stroom',
        'Een warmtepompdroger gebruikt ongeveer 70% minder energie dan een gewone droger.',
      ),
      (
        'De eerste bruikbare zonnecel is uit 1954',
        'Onderzoekers van Bell Telephone in de Verenigde Staten maakten in 1954 de eerste zonnecel die echt bruikbaar was. Jouw panelen bouwen daarop voort.',
      ),
      (
        'In 2025 haalde zon de wind in',
        'In 2025 maakten zonnepanelen wereldwijd voor het eerst meer stroom dan windmolens: 2.778 TWh, 30% meer dan in 2024.',
      ),
      (
        'Bijna overal 3 tot 5 kWh per dag',
        '93% van de mensen woont in een land waar 1 kWp aan panelen gemiddeld 3 tot 5 kWh per dag geeft. In zonnige landen verschilt de opbrengst door het jaar vaak weinig.',
      ),
      (
        'Spanje: het hele weekend is daluur',
        'Met het Spaanse tarief 2.0TD zijn zaterdag, zondag en landelijke feestdagen met een vaste datum de hele dag daluur. Op werkdagen is stroom het duurst van 10:00 tot 14:00 en van 18:00 tot 22:00 (Ceuta en Melilla: een uur later).',
      ),
      (
        'Ontario: heel goedkope stroom in de nacht',
        'Met het tarief Ultra-Low Overnight in Ontario (Canada) kost stroom elke nacht van 23:00 tot 07:00 3,7 cent per kWh. Op werkdagen van 16:00 tot 21:00 is het 37,7 cent. Prijzen in Canadese cent, vastgesteld door de OEB per 1 november 2026.',
      ),
      (
        'Verenigde Staten: geen belastingkorting meer op panelen',
        'In de Verenigde Staten geldt de federale belastingkorting van 30% niet voor zonnepanelen of thuisbatterijen die na 31 december 2025 in gebruik zijn genomen.',
      ),
      (
        'Totale zonsverduistering op 2 augustus 2027',
        'Op 2 augustus 2027 is de zon tot 6 minuten en 23 seconden helemaal bedekt, onder meer in Marokko, Spanje, Egypte en Saudi-Arabië. Je panelen maken dan even veel minder stroom.',
      ),
    ],
  };

  @override
  String get hulpMelding => 'Melding komt niet?';
  @override
  String get hulpIntro =>
      'Android beperkt apps die je een tijd niet opent. '
      'Zo zorg je dat je meldingen blijven komen:';
  @override
  String get hulpAlleTelefoons => 'Alle telefoons';
  @override
  List<String> get hulpAlleStappen => const [
    'Open SunMoment af en toe — dat houdt de app „actief” voor Android.',
    'Instellingen → Apps → SunMoment → Batterij → kies „Onbeperkt” of zet „App pauzeren bij niet-gebruik” uit.',
    'Controleer of meldingen aanstaan: Instellingen → Apps → SunMoment → Meldingen.',
  ];
  @override
  List<String> get hulpSamsung => const [
    'Instellingen → Batterij → Achtergrondlimieten → haal SunMoment uit „Apps in slaapstand” en „Apps in diepe slaapstand”.',
  ];
  @override
  List<String> get hulpXiaomi => const [
    'Instellingen → Apps → SunMoment → Batterijbesparing → „Geen beperkingen”.',
    'Zet „Autostart” aan voor SunMoment.',
  ];
  @override
  List<String> get hulpOnePlus => const [
    'Instellingen → Batterij → Geavanceerd → zet optimalisatie voor SunMoment uit.',
    'Zet „Autostart” aan voor SunMoment.',
  ];
  @override
  String get hulpSlot =>
      'Komt de melding nog steeds niet? Open dan zelf de app: je ziet altijd het nieuwste plan.';
  @override
  String get grpPlaats => 'Plaats';
  @override
  String get grpDak => "Panelen en batterij";
  @override
  String get grpApparaten => 'Apparaten';
  @override
  String get grpHulp => 'Hulp en info';
  @override
  String get gekochtKort => 'Gekocht';
  @override
  String get gratisHierKort => 'Gratis op deze telefoon';
  @override
  String get gratisHier =>
      'Google Play kan deze app op jouw telefoon niet verkopen. Daarom is alles hier gratis.';
  @override
  String get geenApparatenKort => 'Nog geen apparaten';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) => ochtend == null && avond == null
      ? 'Uit'
      : [if (ochtend != null) 'ochtend $ochtend', if (avond != null) 'avond $avond'].join(' · ');
  @override
  String get nuLabel => 'nu';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'zonnig',
        DayVerdict.wisselend => 'wisselend',
        DayVerdict.weinigZon => 'weinig zon',
      };
  @override
  String get programmaDuurVraag =>
      'Hoe lang duurt het programma dat je meestal kiest? Dat staat op het display.';
  @override
  String get programmaDuurEco =>
      'Een eco-programma duurt vaak 3 tot 4\u00A0uur.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      '${isToday ? 'Vandaag' : 'Morgen'} geen zonnig moment over voor: $names.';
  @override
  String get timerStapVraag =>
      "In welke stappen gaat je timer?";
  @override
  String timerStapHint(String uur) =>
      "Gaat hij eerst per half uur en later per heel uur? Kies dan „$uur”.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "Boven $grens gaat de timer van deze machine per heel uur. Kies bij de stappen „$uur”.";
  @override
  String timerMerkStapVan(String uren) =>
      "De timer van deze machine gaat in stappen van $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Hoe ver het kan, verschilt per model.";
  @override
  String get timerLetOpKop =>
      "Doet de machine iets anders?";
  @override
  String get timerLetOpStart =>
      "Telt hij niet af? Kijk of de deur goed dicht is en of je op start hebt gedrukt.";
  @override
  String get timerLetOpMeteen =>
      "Begint hij meteen? Dan is de gekozen tijd korter dan het programma. Kies een langere tijd.";
  @override
  String get timerLetOpUit =>
      "Heb je hem uitgezet, of viel de stroom uit? Dan is de timer vaak weg. Zet hem opnieuw.";
  @override
  String get timerLetOpSlot =>
      "Doen de knoppen niets? Dan kan het kinderslot aan staan. Vaak zet je dat uit door de knop met het slotje een paar seconden in te drukken.";
  @override
  String get timerLetOpWasmiddel =>
      "Moet de was lang wachten? Gebruik dan liever poeder dan vloeibaar wasmiddel.";
  @override
  String get accuVeilig =>
      "Laad de accu van een fiets, step of scooter alleen op als je thuis en wakker bent. Haal de stekker eruit als hij vol is.";
  @override
  String get voorbeeldAirco =>
      "Mobiele airco";
  @override
  String get voorbeeldBroodbakmachine =>
      "Broodbakmachine";
  @override
  String get voorbeeldStep =>
      "E-step";
  @override
  String get voorbeeldScooter =>
      "Elektrische scooter";
  @override
  String get voorbeeldSlowcooker =>
      "Slowcooker";
  @override
  String get voorbeeldWasDroog =>
      "Was-droogcombinatie";
  @override
  String get timerMerkStopUit =>
      "Annuleren? Zet de machine uit.";
  @override
  String get timerMerkStopNul =>
      "Annuleren? Druk op de timerknop tot er geen tijd meer staat.";
  @override
  String get timerMerkStopPauze =>
      "Annuleren? Druk eerst op start/pauze en zet de tijd dan op nul.";
  @override
  String get timerMerkStopStart =>
      "Annuleren? Houd de startknop een paar seconden ingedrukt.";
  @override
  String get timerMerkStopTimer =>
      "Annuleren? Houd de timerknop een paar seconden ingedrukt.";
  @override
  String get timerMerkStopProgramma =>
      "Annuleren? Kies een ander programma.";
  @override
  String get timerMerkStopMeteen =>
      "Druk je daarna nog eens op de timerknop, dan begint het programma meteen.";
  @override
  String get timerMerkStroomWeg =>
      "Viel de stroom uit, of ging de stekker eruit? Dan is de timer weg. Zet hem opnieuw.";
  @override
  String get timerMerkStroomKlok =>
      "Viel de stroom uit? Zet dan de klok en de timer opnieuw goed.";
  @override
  String get timerMerkStroomBlijft =>
      "De klok loopt door als de stroom uitvalt.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Zet geen tijdschakelaar of andere schakelaar tussen het stopcontact en deze machine. Dat verbiedt de handleiding.";
  @override
  String get timerMerkTeKort =>
      "Is de tijd korter dan het programma? Dan begint hij meteen.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: past niet in de zon met timerstappen van $stap. Zelf aanzetten kan wel, om $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Je kiest op de klok alleen een begintijd. Neem die uit de app over.";
  @override
  String get timerMerkVensterUren =>
      "Je kiest op de klok een begintijd en daarna een aantal uren. Tel de uren van de begintijd tot de eindtijd in de app.";
  @override
  String get timerMerkStopKnop =>
      "Annuleren? Druk nog eens op de timerknop.";
  @override
  String get timerMerkSlotOpen =>
      "Staat de laadpaal op slot? Dan begint het laden niet. Haal hem eerst van het slot.";
  @override
  String get timerMerkLaadklep =>
      "Sluit de kabel aan en doe de auto op slot. Druk dan binnen een minuut op de knop in de laadklep. Pas dan wacht de auto.";
  @override
  String get timerMerkVenster =>
      "Je kiest op de klok een begintijd en een eindtijd. Neem die uit de app over.";
  @override
  String get timerLetOpSchakelklok =>
      "Sluit een wasmachine, droger of vaatwasser niet aan op een tijdschakelaar of slimme stekker. Veel makers verbieden dat. Gebruik de timer op de machine zelf.";
  @override
  String timerMerkFout(String modellen) =>
      "Heb je de $modellen, gemaakt van augustus tot en met november 2024? Dan kan hij door een fout meteen beginnen. De maker repareert dat gratis.";
  @override
  String get timerMerkStap10 =>
      "De timer van deze machine gaat in stappen van tien minuten.";
  @override
  String get timerMerkEenSchema =>
      "Heeft je laadpaal ook een schema? Zet er dan maar één aan, anders kan het laden uitblijven.";
  @override
  String get apparaatRijstkoker =>
      "Rijstkoker";
  @override
  String get apparaatAirco =>
      "Airco";
  @override
  String get timerMerkAlle =>
      "Alles";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0uur';
    return h == 0 ? '½\u00A0uur' : '$h½\u00A0uur';
  }
  @override
  String proefBijnaOm(int days) => days >= 1
      ? _plural(days, one: 'Nog $days dag proef', other: 'Nog $days dagen proef')
      : 'Je proef is bijna voorbij';
  @override
  String get ongedaanMaken => 'Ongedaan maken';
  @override
  String get apparatenKiezen => 'Apparaten kiezen';
  @override
  String get kiesMinstensEen => 'Kies minstens één apparaat.';
  @override
  String get apparaatWeg => 'Apparaat weggehaald.';
  @override
  String get naamNodig => 'Vul eerst een naam in';
  @override
  String get prijzenWissen => 'Prijzen wissen';
  @override
  String get ogBatterijPerDag => 'Batterij per dag';
  @override
  String get nachtMagWel => 'Mag \'s nachts';
  @override
  String get faqNietGevonden => 'Geen vraag gevonden.';
  @override
  String get faqZoeken => 'Zoek in de vragen';
  @override
  String get accuInvullen => 'Thuisbatterij invullen';
  @override
  String get feedbackEerstBericht => 'Schrijf eerst je bericht';
  @override
  String get widgetHandmatig =>
      'Lukt het niet? Houd je startscherm ingedrukt en kies Widgets → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Eerder dan $tijd kan niet: de avondmelding gaat over morgen.';
  @override
  String get huisNietBijgewerkt =>
      'Nog niet bijgewerkt. Probeer het later opnieuw.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Geen verbinding met internet. Het huishouden wordt bijgewerkt zodra er weer verbinding is.';
  @override
  String get aiSyncHalf =>
      'Wat je huisgenoten deden, is binnen. Wat deze telefoon deed, gaat mee bij de volgende keer.';
  @override
  String get aiWachttijdVoorbij =>
      'De wachttijd is voorbij. Probeer het nu opnieuw.';
  @override
  String get aiNieuweCodeLater =>
      'De andere telefoons horen het zodra er weer verbinding is.';
  @override
  String get huisNuBijwerken => 'Nu bijwerken';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automatische back-up';
  @override
  String get backupUitleg =>
      'De app zet vanzelf een kopie van je gegevens in een map die je zelf kiest, bijvoorbeeld Documenten of je SD-kaart. Dat gebeurt als je de app opent: één keer per week, en na een wijziging hooguit één keer per dag. De nieuwste 2 kopieën blijven staan. Voordat je een bestand opent, zet de app er ook een kopie neer. Die blijft staan tot je hem zelf wist. Je hebt geen account nodig en de app stuurt niets naar ons. Staat de map alleen op deze telefoon? Dan ben je de kopie kwijt als je telefoon kwijt of kapot is. Kies daarom liever je SD-kaart, of zet de bestanden af en toe op een andere plek.';
  @override
  String backupMap(String map) => 'Map: $map';
  @override
  String backupLaatste(String datum) => 'Laatste back-up: $datum';
  @override
  String get backupNogGeen =>
      'Nog geen back-up gemaakt.';
  @override
  String get backupNu =>
      'Nu een back-up maken';
  @override
  String get backupAndereMap =>
      'Andere map kiezen';
  @override
  String get backupGeenToegang =>
      'De app kan niet meer bij de map. Kies de map opnieuw.';
  @override
  String get backupMislukt =>
      'De laatste back-up is niet gelukt. De app probeert het later opnieuw.';
  @override
  String get backupNietNodig =>
      "Er is nu geen nieuwe back-up gemaakt. De laatste back-up staat nog in je map.";
  @override
  String get backupNuNiet =>
      "Er is nu geen back-up gemaakt. Probeer het later opnieuw.";
  @override
  String get backupTerugzetten =>
      'Terugzetten? Tik op „$verhuisOpenen” en kies het nieuwste bestand in die map.';
  @override
  String get backupIphone =>
      'Op je iPhone of iPad zitten je gegevens in de back-up van het toestel zelf (iCloud of je computer), als je die aan hebt.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Vandaag is er wel iemand thuis"
      : "Morgen is er wel iemand thuis";
  @override
  String nogEenWas(String van, String tot) =>
      "Heb je nog een was? Start die tussen $van en $tot, dan draait hij ook grotendeels op zon.";
  @override
  String nogTeKomen(String kwh) => "Nog te komen: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Ook goed: starten om $tijd";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Betere vertaling? Laat het ons weten';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Een kWh die je zelf gebruikt, is ongeveer $bedrag meer waard dan een kWh die je teruglevert.";
  @override
  String get regelWaardeSchatting =>
      "Dit is een voorzichtige schatting. We rekenden die zelf uit met de bron hieronder.";
  @override
  String regelTotEnMet(String datum) =>
      "Geldt tot en met $datum";
  @override
  String get regelAlleenOnderzoek =>
      "Geen officiële bron gevonden. Dit komt uit ons eigen onderzoek.";
  @override
  String get regelSalderenUitleg =>
      "Dit heet salderen: je mag de stroom die je teruglevert, aftrekken van de stroom die je van het net haalt.";
  @override
  String get regelIedereenSaldeert =>
      "Hier saldeert iedereen met zonnepanelen.";
  @override
  String get regelPiekKwartier =>
      "Een deel van je netkosten hangt af van het kwartier met je hoogste verbruik van de maand. Veel grote apparaten tegelijk maken dat duurder.";
  @override
  String get regelPiekVermogen =>
      "Gebruik je meer stroom tegelijk dan je referentievermogen? Dan kost dat extra deel meer per kWh. Voor de meeste huishoudens maakt dat nu weinig uit.";
  @override
  String regelStekkerTot(int watts) =>
      "Een set stekkerpanelen mag samen hooguit $watts watt leveren.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Alleen voor wie de oude regeling nog heeft: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Geen salderen meer";
  @override
  String get regelFeitSalderen =>
      "Je kunt niet meer salderen. Je betaalt energiebelasting en btw over alle stroom die je van het net haalt. Stroom die je teruglevert, trekt daar niets meer van af.";
  @override
  String get regelFeitMinimumTitel =>
      "Minimale vergoeding voor teruglevering";
  @override
  String get regelFeitMinimum =>
      "Heb je één leverancier voor levering én teruglevering, en een gewone huisaansluiting? Dan krijg je voor stroom die je teruglevert minstens de helft van de prijs die je voor stroom afsprak (zonder energiebelasting en btw). Deze regel geldt in 2027, 2028 en 2029.";
  @override
  String get regelFeitKostenTitel =>
      "Terugleverkosten";
  @override
  String get regelFeitKosten =>
      "Vraagt je leverancier terugleverkosten? Vanaf 2027 staan die per kWh op je factuur. Hoe je leverancier ze berekent, staat in je contract.";
  @override
  String get regelFeitBatterijTitel =>
      "Twee keer energiebelasting bij een thuisbatterij";
  @override
  String get regelFeitBatterij =>
      "Heb je een thuisbatterij? Vanaf 2027 kan je leverancier voorkomen dat je twee keer energiebelasting betaalt over stroom die je opslaat en weer teruglevert. Hij hoeft dat niet te doen. Vraag het je leverancier.";
  @override
  String get regelFeitTijdTitel =>
      "Abonnement met prijzen per uur";
  @override
  String get regelFeitTijd =>
      "Grote leveranciers moeten je een abonnement aanbieden waarvan de prijs per tijd van de dag verschilt, als je een slimme meter hebt. Vraag er je leverancier om.";
  @override
  String get regelFeitOverschotTitel =>
      "Teruglevering per maand verrekend";
  @override
  String get regelFeitOverschot =>
      "Bij de vereenvoudigde verrekening wordt teruggeleverde stroom per maand verrekend en is hij nooit meer waard dan de stroom die je die maand van het net haalt. Wat overblijft, vervalt.";
  @override
  String get regelFeitNegatiefTitel =>
      "Geen vergoeding bij negatieve prijzen";
  @override
  String get regelFeitNegatief =>
      "Nieuwere zonnepanelen krijgen soms geen vergoeding voor teruglevering zolang de beursprijs onder nul is. Gebruik je eigen zonnestroom op die momenten, bijvoorbeeld voor de wasmachine.";
  @override
  String get regelFeitExportgrensTitel =>
      "Hooguit 60% terugleveren";
  @override
  String get regelFeitExportgrens =>
      "Tot er een slimme meter is, mogen zonnepanelen van vóór 2027 met een terugleververgoeding soms hooguit 60% van hun vermogen terugleveren. Wat erboven komt, gaat verloren: gebruik het op zonnige middagen zelf, bijvoorbeeld voor de auto, de boiler of de thuisbatterij.";
  @override
  String get regelFeitExportHelftTitel =>
      "Panelen vanaf 2027: hooguit 50% terugleveren";
  @override
  String get regelFeitExportHelft =>
      "Zonnepanelen die in 2027 of later starten, mogen soms hooguit 50% van hun vermogen terugleveren tot er een slimme meter met stuurkastje is. Vanaf 20\u00A0kWp kan de grens ook daarna blijven. Tot 2\u00A0kWp geldt deze grens niet. Gebruik de rest op zonnige middagen zelf.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Nettarief per tijdstip";
  @override
  String get regelFeitNettariefTijd =>
      "Met een warmtepomp, laadpaal of thuisbatterij die de netbeheerder mag regelen (§ 14a) en een slimme meter kun je een nettarief kiezen dat per tijdstip verschilt. Je netbeheerder legt de uren elk jaar vast.";
  @override
  String get regelFeitExportVastTitel =>
      "Negen jaar iets meer voor teruglevering";
  @override
  String get regelFeitExportVast =>
      "Klanten van PG&E en SCE die vóór eind 2027 nieuwe zonnepanelen aanmelden, krijgen negen jaar lang iets meer tegoed voor stroom die ze terugleveren.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Problemen met je leverancier?";
  @override
  String regelFeitHulp(String naam) =>
      "Klaag eerst bij het bedrijf zelf. Komen jullie er niet uit? Dan helpt $naam je gratis.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Subsidie op een thuisbatterij wordt steeds lager";
  @override
  String get regelFeitAccusubsidie =>
      "De subsidie van de overheid op een thuisbatterij gaat in stappen omlaag. De dag waarop de batterij wordt geplaatst telt, niet de dag waarop je hem bestelt.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Geen belasting over teruggeleverde stroom";
  @override
  String get regelFeitBelastingvrij =>
      "Je betaalt geen inkomstenbelasting over wat je krijgt voor stroom die je thuis teruglevert, tot een maximum per jaar.";
  @override
  String get regelFeitKortingWegTitel =>
      "Geen belastingkorting meer voor terugleveren";
  @override
  String get regelFeitKortingWeg =>
      "Voor stroom die je sinds 2026 teruglevert, krijg je geen belastingkorting meer. Je eigen zonnestroom zelf gebruiken is daardoor meer waard dan eerst.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "Vaste prijs stopt na 10 jaar";
  @override
  String get regelFeitTienJaarPrijs =>
      "Je krijgt 10 jaar lang een vaste prijs voor je zonnestroom. Kies daarna een nieuwe koper of gebruik meer stroom zelf. Zonder nieuw contract krijg je er niets meer voor.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "Oude regeling duurt 10 jaar";
  @override
  String get regelFeitTienJaarOud =>
      "Heb je nog de oude regeling, waarbij teruggeleverde stroom wordt afgetrokken van je verbruik? Die stopt 10 jaar na de start van je zonnepanelen. Zoek die datum op. Daarna is het slimmer om je zonnestroom zelf te gebruiken.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Subsidie voor zonnepanelen thuis";
  @override
  String get regelFeitSubsidiePanelen =>
      "Je kunt subsidie van de overheid krijgen voor zonnepanelen op je huis. Vraag die aan via de officiële website, PM Surya Ghar.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Nu geen btw op zonnepanelen en batterijen";
  @override
  String get regelFeitGeenBtw =>
      "Laat je zonnepanelen of een thuisbatterij plaatsen? Dan betaal je nu geen btw. Daarna wordt het 5%. Koop je ze los, zonder plaatsing, dan betaal je wel btw.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Extra voor terugleveren op drukke uren";
  @override
  String get regelFeitPiekVergoeding =>
      "Netbedrijven moeten een vergoeding geven voor stroom die huizen op drukke uren terugleveren. Vraag je leverancier welke uren dat zijn en wat je krijgt.";
  @override
  String get regelFeitUurprijsTitel =>
      "Kiezen voor prijzen per uur";
  @override
  String get regelFeitUurprijs =>
      "Krijg je voor teruggeleverde stroom nog een prijs per maand? Je kunt je leverancier vragen om prijzen per uur. Je kunt dan een groter deel van je tegoed laten uitbetalen. Terug naar een maandprijs kan niet meer.";
  @override
  String get regelFeitAftrekTitel =>
      "Belastingaftrek voor zonnepanelen uit 2026";
  @override
  String get regelFeitAftrek =>
      "Heb je in 2026 thuis zonnepanelen laten plaatsen en betaald? Dan kun je een deel aftrekken van je inkomstenbelasting. Zet het in je aangifte over 2026 en bewaar de rekeningen.";
  @override
  String get regelFeitDelenTitel =>
      "Zonnestroom delen";
  @override
  String get regelFeitDelen =>
      "Zonnestroom die je zelf niet gebruikt, mag je via het net delen met andere adressen, bijvoorbeeld van familie of buren. Je moet dat wel eerst aanmelden. Bij de bron lees je wat de regels zijn.";
  @override
  String get regelFeitVerlooptTitel =>
      "Je tegoed verloopt";
  @override
  String regelFeitVerloopt(int maanden) =>
      "Tegoed voor teruggeleverde stroom blijft $maanden maanden geldig. Daarna gaat het niet meer van je rekening af. Gebruik het dus op tijd.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Tegoed gebruiken voor een ander huis";
  @override
  String get regelFeitAnderHuis =>
      "Houd je tegoed over van teruggeleverde stroom? Je kunt het ook gebruiken voor een ander huis op jouw naam, bij dezelfde netbeheerder of dezelfde leverancier. Vraag ernaar.";
  @override
  String get regelFeitPerMaandTitel =>
      "Verrekend per maand";
  @override
  String get regelFeitPerMaand =>
      "Teruggeleverde stroom wordt alleen verrekend met stroom die je in dezelfde maand van het net haalt. Gebruik in zonnige maanden dus zo veel mogelijk zelf.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Meld je zonnepanelen aan";
  @override
  String get regelFeitAanmelden =>
      "Zonnepanelen die op het net zijn aangesloten, moet je aanmelden bij Eskom of je gemeente. Krijg je je stroom direct van Eskom? Dan is aanmelden nu gratis voor installaties tot 50 kVA.";
  @override
  String get regelFeitContractTitel =>
      "Geld voor je stroom? Regel een contract";
  @override
  String get regelFeitContract =>
      "Je krijgt alleen geld voor teruggeleverde stroom als je een contract hebt met een koper. Zonder contract gaat je stroom gratis het net op.";
  @override
  String get regelFeitHelftTitel =>
      "Tot de helft verkopen";
  @override
  String get regelFeitHelft =>
      "Je mag normaal gesproken tot de helft van de stroom van je dak aan het net verkopen. Als gezin hoef je daarvoor geen bedrijf in te schrijven.";
  @override
  String get regelFeitKortingOverTitel =>
      "Belastingkorting over van eerdere jaren?";
  @override
  String get regelFeitKortingOver =>
      "Voor zonnepanelen die na 2025 zijn geplaatst, is er geen landelijke belastingkorting meer. Heb je van een eerdere korting nog een deel over? Dat mag je meenemen naar je volgende aangifte.";
  @override
  String get regelFeitOudeDatumTitel =>
      "Oude regeling stopt op een vaste dag";
  @override
  String get regelFeitOudeDatum =>
      "Heb je nog de oude regeling, waarbij teruggeleverde stroom wordt afgetrokken van je verbruik? Die stopt voor iedereen op de datum die hierbij staat. Daarna is het slimmer om je zonnestroom zelf te gebruiken.";
  @override
  String get regelFeitMeldNaTitel =>
      "Nieuwe zonnepanelen? Meld ze aan";
  @override
  String regelFeitMeldNa(String naam) =>
      "Meld nieuwe zonnepanelen aan: $naam. Doe je dat binnen vier weken na de start, dan ben je op tijd.";
  @override
  String get regelNetbeheerderDno =>
      "bij je regionale netbeheerder (de DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Eerst aanmelden, dan aanzetten";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Meld zonnepanelen aan voordat ze stroom gaan maken: $naam. Vaak doet je installateur dat. Vraag ernaar.";
  @override
  String get regelFeitNulBtwTitel =>
      "Geen btw op zonnepanelen thuis";
  @override
  String get regelFeitNulBtw =>
      "Laat je zonnepanelen op je huis plaatsen? Dan betaal je geen btw over de panelen en de plaatsing.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Kleine installatie? Geen inkomstenbelasting";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Verkoop je stroom van zonnepanelen op je eigen huis? Bij een kleine installatie betaal je daar geen inkomstenbelasting over. Bij de bron lees je tot welke grootte dat geldt.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "Vergoeding loopt 20 jaar";
  @override
  String get regelFeitTwintigJaar =>
      "De wettelijke vergoeding voor teruggeleverde stroom loopt 20 jaar. Zoek op wanneer die bij jou stopt. Dan kun je op tijd iets nieuws kiezen.";
  @override
  String get regelFeitUurMarktTitel =>
      "Vergoeding volgt de prijs van het moment";
  @override
  String get regelFeitUurMarkt =>
      "Heb je geen andere afspraak met je netbeheerder? Dan volgt je vergoeding voor teruggeleverde stroom de marktprijs van dat moment. Op zonnige uren kan die laag zijn. Voor kleine installaties blijft er een minimumvergoeding.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Zonnepanelen op afstand lager bij nood";
  @override
  String get regelFeitOpAfstand =>
      "Nieuwe zonnepanelen moeten op afstand lager of uit gezet kunnen worden. Dat gebeurt alleen bij nood op het stroomnet, als laatste middel. Soms geldt dit pas vanaf een bepaalde grootte.";
  @override
  String get regelFeitStopcontactTitel =>
      "Zonnestroom als de stroom uitvalt";
  @override
  String get regelFeitStopcontact =>
      "Valt de stroom uit? Veel zonnepanelen hebben een noodstand met een eigen stopcontact. Zoek nu al op waar dat stopcontact zit en hoe je de noodstand aanzet.";
  @override
  String get regelFeitSteunTitel =>
      "Steun voor zonnepanelen thuis";
  @override
  String regelFeitSteun(String naam) =>
      "Er is steun voor zonnepanelen op je huis: $naam. Kijk bij de bron of je die kunt krijgen. Doe dat voordat je iets bestelt.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Eenvoudige weergave';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Toont alleen wat je nu moet doen, met grote letters.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Meer contrast';
  @override
  String get meerContrastUitleg =>
      'Donkerdere tekst en duidelijkere randen, ook als je telefoon daar niet om vraagt.';
  @override
  String get planAlleTijden =>
      'Alle tijden en afvinken';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Starttijd, aanzetknop en waarom', other: '$n apparaten · starttijden, aanzetknoppen en waarom');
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
      'De app weet nog niet hoe je voor stroom betaalt. Daarom geeft hij nog geen tijd. Kijk op je rekening: staan er twee verschillende prijzen per kWh op, dan heb je goedkope uren.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Klopt dat? Op een accu staat vaak Ah. $ah\u00A0Ah bij $volt\u00A0V is $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      "De brandweer van Cornwall raadt af een wasmachine of droger 's nachts te laten draaien. Liever niet 's nachts?";
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Auto: laad van $from tot $to op $amps\u00A0A per fase. Langzaam laden houdt je hoogste piek van de maand laag.';
  @override
  String get ampMinVraag =>
      "Wat is de laagste laadstroom van je auto?";
  @override
  String get autoTraagVerlies =>
      'Langzaam laden kost iets meer stroom aan verlies in de lader van de auto.';
  @override
  String get frTempoNoot =>
      'Tempo: de app kent de kleur van de dag nog niet. Hij rekent elke dag als een blauwe dag. Op rode dagen zijn je dure uren veel duurder.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Kies eerst een antwoord.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Panelen: $dak, $wp per paneel'
      '${hoek == null ? '' : ', schuine stand $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} De tijden zijn veranderd.'
      '${clockChanged ? ' De klok is een uur verzet.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Plaatsen gevonden: $n';
  @override
  String plaatsGekozen(String naam) => 'Gekozen: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Verhuisd binnen deze plaats?';
  @override
  String get helpGetallenFout =>
      'De app kan de getallen nu niet lezen. Probeer het opnieuw. Lukt het niet? Stuur ons dan gewoon een bericht.';
  @override
  String get checkGetallenFout => 'De app kan de getallen nu niet lezen. Probeer het opnieuw.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Tijden op de klok van $plaats.";
  @override
  String get plaatsUitlegZonder =>
      "Voor de stroomprijzen en goedkope uren van jouw plek, en voor het weer. Geen adres, geen GPS: een plaats in de buurt is genoeg.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Zonnige dagen: elke dag tussen $van en $tot. Je hoort het als dat verandert.';
  @override
  String get nieuweTelefoonBackup =>
      'De automatische back-up staat uit op deze telefoon.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen dagen alles open. Daarna blijft het zonnigste moment van vandaag gratis; voor de rest betaal je één keer, als je wilt.";
  @override
  String get welkomAuto =>
      "De app helpt ook bij je elektrische auto.";
  @override
  String get boilerKlokSeizoenDal =>
      "Boiler: deze weken is er te weinig zon. Laat hem opwarmen in je goedkope uren.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Boiler: deze weken is er te weinig zon. Het tijdstip maakt voor je rekening niet uit.";
  @override
  String get boilerVoetDal =>
      "Te weinig warm water in de winter? Zet er een tweede blok in je goedkope uren bij. Zet de boiler niet lager dan 60\u00A0°C.";
  @override
  String get boilerVoetEenPrijs =>
      "Te weinig warm water in de winter? Zet er een tweede blok bij. Zet de boiler niet lager dan 60\u00A0°C.";
  @override
  String get anderBalkonVraag =>
      "Ook een ander balkon?";
  @override
  String get anderBalkonJa =>
      "Ja, andere plek";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Je nieuwe plaats: $name. Hangt je balkonset nu anders? Dan wist de app de schaduw, het vermogen van je omvormer en de opbrengst van vorig jaar. Ook wat de app over je balkonset leerde, gaat weg. Je logboek en je besparing blijven."
      : "Je nieuwe plaats: $name. Ander dak of andere panelen? Dan wist de app de schaduw, het vermogen van je omvormer en de opbrengst van vorig jaar. Ook wat de app over je panelen leerde, gaat weg. Je logboek en je besparing blijven.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => 'onder $watts\u00A0W';
  @override
  String get onleesbaarBackupTekst => 'Heb je een back-up? Zet die dan terug.';
  @override
  String get onleesbaarBackupKnop => 'Zet je back-up terug';
  @override
  String allesWissenBackupMap(String map) =>
      'Je back-ups in de map „$map” blijven staan. Die kun je zelf weggooien.';
  @override
  String get toegankelijkheid => 'Toegankelijkheid';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam heeft een nieuwe code gemaakt. Vraag $naam om de nieuwe code en vul hem hieronder in.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Een huisgenoot heeft een nieuwe code gemaakt. Vraag om de nieuwe code en vul hem in.'
      : '$naam heeft een nieuwe code gemaakt. Vraag $naam om de nieuwe code en vul hem in.';
  @override
  String get huisNieuweCodeTitel => 'Nieuwe koppelcode';
  @override
  String get huisCodeInvullen => 'Code invullen';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Niet meer tonen';
  @override
  String get tegelLabel => 'Wanneer aan?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'Bij de machine';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam start rond $aan, klaar rond $klaar";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Voor deze tijd van het jaar is dit een goede dag.';
  @override
  String get maandZonMinder =>
      'Er was minder zon dan normaal voor deze tijd van het jaar. Dat lag aan het weer, niet aan jou.';
  @override
  String get maandZonMeer =>
      'Er was meer zon dan normaal voor deze tijd van het jaar.';
  @override
  String get maandZonGewoon =>
      'Er was ongeveer evenveel zon als normaal voor deze tijd van het jaar.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Het tijdstip maakt weinig uit: start tussen $van en $tot";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat: het tijdstip maakt weinig uit, start tussen $van en $tot";
  @override
  String get heelGoedMoment => "Heel goed moment";
  @override
  String get goedMoment => "Goed moment";
  @override
  String get prijsVastZonSchatting =>
      "De prijzen voor morgen staan vast. Hoeveel zon er komt, is nog een schatting.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Laatste back-up: ${datumEind(datum)} Nagekeken: het bestand is goed te lezen.';
  @override
  String get backupNietLeesbaar =>
      'De nieuwe back-up kon niet goed worden teruggelezen. Je vorige back-ups blijven staan. De app probeert het later opnieuw.';
  @override
  String verhuisInhoud(int beurten) =>
      'Beurten in het logboek van dit bestand: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Alles wat de app nakeek';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Nog geen weerbericht opgehaald.'
      : 'Weerbericht laatst opgehaald: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'De app neemt aan:';
  @override
  String aannameChipHoek(int hoek) =>
      '$hoek° schuin';
  @override
  String aannameChipWatt(String watt) =>
      '$watt per paneel';
  @override
  String get aannameChipsKlopt =>
      'Klopt';
  @override
  String get aannameChipsHint =>
      'Tik om het aan te passen in Instellingen.';
  @override
  String get snelVragen =>
      'Kan het nu, of later?';
  @override
  String get snelVragenUitleg =>
      'Hoeveel zon je krijgt als je op een ander moment start.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Start je om $tijd, zoals gepland? Dan komt ${approxPercent(pct)} van de stroom uit je eigen zon.';
  @override
  String snelNu(int pct) =>
      'Start je nu? Dan is dat ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Liever later? Start dan uiterlijk om $tijd. Dat is bijna even goed.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Moet het binnen $duur? Start dan om $tijd. Dan komt ${approxPercent(pct)} uit je eigen zon.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Nieuw weerbericht: de start is nu $nu (was $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Zonsverduistering $venster: de maan bedekt hier tot ongeveer ${percent(procent)} van de zon. Je panelen leveren dan minder.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Speciale uren vandaag';
  @override
  String get specialTitel =>
      'Speciale uren, alleen vandaag';
  @override
  String get specialUitleg =>
      'Kreeg je een bericht van je leverancier of netbeheerder over vandaag? Vul de uren hier in. De app plant er vandaag omheen. Morgen is het weer weg.';
  @override
  String get specialLieverNiet =>
      'Dan liever geen stroom gebruiken';
  @override
  String get specialJuist =>
      'Dan juist stroom gebruiken (gratis of extra goedkoop)';
  @override
  String get specialVan =>
      'Vanaf hoe laat?';
  @override
  String get specialTot =>
      'Tot hoe laat?';
  @override
  String get specialFout =>
      'De eindtijd moet na de begintijd liggen.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Je gaf aan dat je vandaag van $from tot $to liever geen stroom gebruikt. De app plant dan niets.'
      : 'Je gaf aan dat stroom vandaag van $from tot $to gratis of extra goedkoop is. De app kiest die uren als het kan.';
  @override
  String get prijsVanafKnop =>
      'Nieuwe prijs vanaf een datum';
  @override
  String get prijsVanafUitleg =>
      'Bijvoorbeeld een nieuw contract per 1 januari. De dag mag ook al voorbij zijn. Tot die dag rekent de app met je prijs van nu, daarna met de nieuwe. Wat je in eerdere jaren bespaarde, blijft met de oude prijs geteld. Maar wat je in dat jaar vóór die dag bespaarde, telt vanaf dan met de nieuwe prijs.';
  @override
  String get prijsVanafDag =>
      'Vanaf';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      'Vanaf $datum: $bedragen';
  @override
  String margeRand(int min) =>
      'De app blijft $min minuten weg van het begin en eind van de goedkope uren, als het programma dan nog past. De klok van je meter kan iets afwijken. Die $min minuten zijn een eigen keuze van de app.';
  @override
  String margeRandPastNiet(int min) =>
      'Met $min minuten afstand van het begin of eind van de goedkope uren past dit programma niet. Daarom staat het dicht bij de rand. Houd deze tijd dus precies aan.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Staat er een boom of een huis voor de zon? Kies tot hoe laat of vanaf hoe laat je panelen in de schaduw liggen. In die uren rekent de app alleen met licht van de lucht, niet met de zon zelf. De app onthoudt de dag waarop je dit kiest. In andere maanden staat de zon anders; dan rekent de app de tijd zelf om. Een boom die zijn blad verliest, volgt dit niet.";
  @override
  String get terugleverGrens =>
      "Je omvormer mag hooguit terugleveren";
  @override
  String get terugleverGrensUitleg =>
      "Leeg = geen grens. Je netbeheerder of installateur weet het. De app gebruikt dit alleen voor het laadmoment van je batterij.";
  @override
  String accuLaadPas(String tijd) =>
      "Laat je batterij vandaag pas rond $tijd laden. Dan heeft hij nog plek als je zon boven je terugleverlimiet komt. Niet elke batterij-app kan een starttijd instellen.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Laat je batterij morgen pas rond $tijd laden. Dan heeft hij nog plek als je zon boven je terugleverlimiet komt. Niet elke batterij-app kan een starttijd instellen.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Als de zon komt zoals verwacht, bewaar je zo ongeveer $kwh\u00A0kWh zon die anders boven je terugleverlimiet van $watt\u00A0W verloren gaat.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "SunMoment mag de camera nog niet gebruiken. Zet de camera aan bij de instellingen van je telefoon. Of plak of typ de code.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "In Duitsland en Luxemburg betaal je ook netkosten per kWh (Netzentgelt). Die staan op je rekening. Tel ze op bij „$allInBelasting”.";
  @override
  String get allInEnerginet =>
      "Het nettarief en het systeemtarief van Energinet telt de app er niet bij. Die staan apart op je rekening. Tel ze op bij „$allInBelasting”.";
  @override
  String get contractNorgespris =>
      "Heb je Norgespris? Kies dan „$contractEen”. Met Norgespris is de stroomprijs elk uur gelijk.";
  @override
  String get tariefPrijzenGelijk =>
      "Je prijzen zijn gelijk. Dan maakt de tijd voor je rekening niet uit. Kies dan liever „$contractEen”.";
  @override
  String get blokGelijk =>
      'Begin en eind zijn hetzelfde. Kies een andere eindtijd.';
  @override
  String get alNetUrenAlEr =>
      "Deze uren staan er al.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Afgerond op hele kwartieren: $uren.";
  @override
  String get blokHalf =>
      'Kies een begin- én een eindtijd. Anders telt dit blok niet mee.';
  @override
  String get prijsAndereOok =>
      'Vul ook de andere prijs in.';
  @override
  String contractLiepKop(String datum) =>
      "Je contract liep tot $datum. Kloppen je goedkope uren en prijs nog?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Met de uurprijzen die de app nu kent, zou je ${approx(verschil)} per kWh minder betalen dan deze vaste prijs. Een of twee dagen zeggen weinig over een heel jaar.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Met de uurprijzen die de app nu kent, zou deze vaste prijs ${approx(verschil)} per kWh lager zijn. Een of twee dagen zeggen weinig over een heel jaar.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Zet je hem later? In de app zie je dan de juiste stand.';
  @override
  String get gisterenAlGezet => 'Timer gisteravond al gezet? Laat hem dan zo staan.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Zet je hem later? Kies de stand waarmee hij rond $tijd klaar is.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: laat hem morgen rond $tijd starten.';
  @override
  String get prijsVanafKosten =>
      'Veranderen je terugleverkosten ook? Pas die op die dag zelf aan.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Het tijdstip maakt weinig uit voor je rekening';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'Je warmtepomp gebruikt de zon zelf. Er blijft te weinig over voor je apparaten.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "geen";
  @override
  String stroomkaartGoedkoop(String tijden) => "Goedkoop: $tijden";
  @override
  String get stroomkaartTikHint => "Tik op een uur voor meer.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Gratis blijft: de goedkope uren van vandaag en, zodra de prijzen er zijn, van morgen.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      '$dag kan een beurt van een apparaat ${approxKwh(kwhDag)} eigen zon krijgen, ${isToday ? 'vandaag' : 'morgen'} ${approxKwh(kwhNu)}. De app zegt alleen „wacht” als een latere dag minstens $grens\u00A0kWh meer geeft.';
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      '$dag kan een beurt van een apparaat ${approxKwh(kwhDag)} eigen zon krijgen, ${isToday ? 'vandaag' : 'morgen'} ${approxKwh(kwhNu)}. ${isToday ? 'Vandaag' : 'Morgen'} heeft geen goed zonnig moment voor je apparaten, die dag naar verwachting wel.';
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Zelfde panelen? Dan wist de app de schaduw en wat hij over je panelen leerde. Je panelen${batterij ? ' en je batterij' : ''} blijven.";
  @override
  String get verhuisKoppelVraag =>
      "Gaan je gekoppelde apparaten mee?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Gekoppeld: $namen.\n\nNeem je ze mee, houd dan de koppelingen. Blijven ze achter? Dan stopt de app met lezen en wist hun sleutels en wachtwoorden van deze telefoon. Gaat maar een deel mee? Houd ze nu, en ontkoppel de rest bij „$plek”.";
  @override
  String get verhuisKoppelHoud => "Koppelingen houden";
  @override
  String get verhuisKoppelWeg => "Koppelingen wissen";
  @override
  String verhuisOokGewist(String namen) => 'Ook gewist: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      'Bij „$ja” ook gewist: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Kies een getal van $van tot $tot\u00A0$eenheid.";
  @override
  String get verhuisPrijzenWeg =>
      "Je eigen stroomprijzen en je antwoorden over je contract gaan ook weg.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Deze timer reikt niet verder dan het programma duurt. Dan geeft de app een tijd om hem zelf aan te zetten.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Is de app opnieuw ingesteld? Kies dan „$bestand”. Daarin staan je gegevens van daarvoor.";
  @override
  String get backupTelefoonKwijt =>
      "Staat de map op deze telefoon? Dan is de kopie weg als je telefoon kwijt of kapot is. Zet het bestand dan af en toe ook ergens anders neer.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "De app zet eerst een kopie van nu in je back-upmap. Die kopie heeft „voor-overzetten” in de naam.";
  @override
  String get verhuisKopieMislukt =>
      "De kopie van nu is niet gelukt. Er is niets veranderd. Wil je toch overzetten? Zet dan eerst de automatische back-up uit.";
  @override
  String get backupVoorOverzetten =>
      "Terug naar vóór het overzetten van een bestand? Kies dan het bestand met „voor-overzetten” in de naam.";
  @override
  String get backupGemaakt => "Back-up gemaakt.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Heb je een digitale meter en levert je set minder dan $watts watt? Dan hoef je hem niet aan te melden. In alle andere gevallen meld je hem aan bij je netbeheerder.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Een officiële grens vonden we hier niet. De app rekent met sets tot $watts watt.";
  @override
  String get regelStekkerMelden =>
      "Meld je set bij je netbeheerder.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "Onder $watts watt en met een digitale meter hoef je je set niet te melden. Vanaf $watts watt, of met een oude meter, meld je hem bij je netbeheerder.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Kijk ook of je daltarief echt lager is. Bij veel leveranciers is het even duur.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Nettarief boven je referentievermogen";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Je bent verhuisd. Je netbeheerder kan nu een andere zijn.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Het gaat om hoe je auto laadt, niet om je meterkast. Weet je het niet? Kies 1 fase.";
  @override
  String get ampUitleg =>
      "Dit staat in de app of op het typeplaatje van je laadpaal. Laadt je auto zelf met minder stroom? Kies dan wat de auto aankan.";
  @override
  String autoGemeten(String kw) =>
      "Gemeten door je laadpaal: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Overnemen";
  @override
  String get autoZelfUitleg =>
      "De app geeft dan geen laadtijden voor je auto.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Zet de laadstroom dan op $amps\u00A0A.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "De app rekent eerst met 1 fase en $amps\u00A0A laadstroom. Heb je 3 fasen of een andere stroom? Pas het dan aan bij $where."
      : "De app rekent eerst met 1 fase en $amps\u00A0A laadstroom. Laad je met een andere stroom? Pas het aan bij $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Koelkast: kWh per jaar (op het energielabel)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Klopt dat? Op een accu staat vaak Ah. $ah\u00A0Ah is ${withKwh(kwh12)} bij 12\u00A0V, ${withKwh(kwh24)} bij 24\u00A0V of ${withKwh(kwh48)} bij 48\u00A0V.";
  @override
  String get ogOnderweg =>
      "Ben je onderweg? Kies dan bij $instellingen → $grpPlaatsPanelen → $grpPlaats waar je nu staat. Kijk ook of de richting van je panelen nog klopt.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} per dag";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Vast verbruik per dag, zonder grote apparaten: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Zakt je batterij onder ${percent(pct)} van het bruikbare deel? Dan noemt de app de dag krap. Dat is je reserve, voor als het weerbericht niet klopt.";
  @override
  String get aannameOgStart =>
      "Weet de app niet hoe vol je batterij is? Dan rekent de app alsof het bruikbare deel half vol is.";
  @override
  String aannameOgWeg(String kwh) =>
      "Ben je weg? Dan rekent de app met ${withKwh(kwh)} per dag. Vul je niets in, dan is dat een kwart van je vaste verbruik.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "De prijs in de goedkope uren is hoger dan in de dure uren. Klopt dat?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Een tip telt mee zodra je op „$doeIk” tikt.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Je hebt geen zonnepanelen en de app kan jouw uurprijzen niet tonen. Zolang dat zo is, blijft alles in de app gratis.";
  @override
  String get gratisVoorJouProefAl =>
      "Je hebt geen zonnepanelen en je betaalt de hele dag dezelfde prijs. Dan valt er niets te ontgrendelen: alles in de app blijft gratis. Komen er panelen, goedkope uren of uurprijzen bij? Dan begint er geen nieuwe gratis proef. Je eerdere proef blijft gelden.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Dit bestand is te groot. Een bestand van SunMoment is veel kleiner. Kies het bestand dat je oude telefoon maakte.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Plaatsen: GeoNames (CC BY 4.0). Stroomverloop van apparaten: REFIT, University of Strathclyde (CC BY 4.0). Zonnejaar per plaats: PVGIS, © Europese Unie. De app heeft deze gegevens bewerkt.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Leeg = geen grens. Je netbeheerder of installateur weet het. De app zet zware apparaten dan liever in de uren waarin je zon boven die grens komt.";
  @override
  String get eigenGrens =>
      "Maximaal vermogen van je aansluiting";
  @override
  String get eigenGrensUitleg =>
      "Leeg = geen grens. Bijvoorbeeld je hoofdzekering of het vermogen in je contract. De app waarschuwt als alles in je plan samen boven die grens komt. Alleen de auto krijgt dan een ander moment of een lagere laadstroom; de rest blijft staan. In kW: 3 × 25\u00A0A is ongeveer 17 kW, 1 × 40\u00A0A ongeveer 9 kW.";
  @override
  String get eigenGrensIt =>
      "In Italië hebben de meeste huizen 3\u00A0kW; de meter laat minstens 10% meer toe, dus ongeveer 3,3\u00A0kW.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Na elkaar, niet tegelijk: dat helpt om onder je grens van $kw te blijven.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "Rond $tijd vraagt je plan samen ongeveer $kw. Dat is meer dan je grens van $grens. Zet één apparaat later.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Tegelijk: $lijst. De app telt er een schatting bij van wat je huis verder gebruikt.";
  @override
  String get eigenGrensDeAuto => "de auto";
  @override
  String get eigenGrensDeBoiler => "de boiler";
  @override
  String eigenGrensAuto(String pad) =>
      "Laadt de auto dan? Kies een lagere laadstroom ($pad) of laad later.";
  @override
  String get klaarVoor =>
      "Klaar vóór";
  @override
  String get klaarVoorUitleg =>
      "Moet hij op tijd klaar zijn? Dan kiest de app het beste moment dat ervoor eindigt.";
  @override
  String get klaarVoorGeen =>
      "Geen vaste tijd";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam klaar vóór $tijd: ongeveer $kwh minder eigen zon dan op het beste moment.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam klaar vóór $tijd: dat past vandaag niet op je zon.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Morgen vult de zon je batterij niet. Wil je hem vannacht in de goedkope uren laden ($van–$tot)? Dan is ongeveer $lo tot $hi\u00A0kWh genoeg. Dit is een schatting. De app is niet met je batterij verbonden: hij weet niet hoe vol die is en laadt hem niet zelf.";
  @override
  String get accuNetNiet =>
      "Morgen vult de zon je batterij. Laden uit het net is vannacht dan niet nodig. Dit is een schatting. De app is niet met je batterij verbonden: hij weet niet hoe vol die is en laadt hem niet zelf.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Morgen vult de zon je batterij niet. Wil je hem vannacht in de goedkope uren laden ($van–$tot)? Dan is ongeveer $lo tot $hi\u00A0kWh genoeg. Dit is een schatting, vanaf hoe vol je gekoppelde batterij nu is. De app laadt hem niet zelf.";
  @override
  String get accuNetNietGemeten =>
      "Morgen vult de zon je batterij. Laden uit het net is vannacht dan niet nodig. Dit is een schatting, vanaf hoe vol je gekoppelde batterij nu is. De app laadt hem niet zelf.";
  @override
  String get accuZonderPanelen =>
      "Zonder panelen laadt je batterij alleen uit het net.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Dat is ongeveer $lo tot $hi% van je batterij.";
  @override
  String get accuNetDynamisch =>
      "Met prijzen die elk uur veranderen geeft de app geen advies over je batterij vannacht uit het net laden: daarvoor zijn vaste goedkope uren nodig.";
  @override
  String get accuNetPiek =>
      "Laad rustig, verspreid over die uren, niet op vol vermogen: zo geeft het laden geen nieuwe maandpiek.";
  @override
  String get accuNetGrens =>
      "Laad rustig, verspreid over die uren, niet op vol vermogen: dan blijft je huis samen met de auto en andere apparaten makkelijker onder je eigen grens.";
  @override
  String get vergelijkMetPanelen =>
      "Met panelen gaat deze som alleen over de stroom die je uit het net haalt.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Hier saldeer je per tijdvak: zonnestroom die je overdag teruglevert, telt meestal minder als je 's avonds stroom gebruikt. Overdag zelf gebruiken loont dus.";
  @override
  String get regelPiekPerDag =>
      "Een deel van je netkosten hangt af van het kwartier met je hoogste verbruik van elke dag. Die dagpieken worden over de hele rekening opgeteld. Veel grote apparaten tegelijk maken dat duurder.";
  @override
  String get regelPiekAfschakelen =>
      "Je hebt een gecontracteerd vermogen. Gebruik je meer tegelijk, dan schakelt de meter de stroom uit en moet je hem weer aanzetten. Veel grote apparaten tegelijk kunnen dat veroorzaken.";
  @override
  String get piekNotitieAfschakelen =>
      "Na elkaar, niet tegelijk: zo blijf je onder je gecontracteerd vermogen en schakelt de meter de stroom niet uit.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Contract loopt tot";
  @override
  String get contractTotUitleg =>
      "Vul je de einddatum in? Dan krijg je ongeveer zes weken vooraf één rustige kaart om je contract na te kijken.";
  @override
  String get nietIngevuld =>
      "Niet ingevuld";
  @override
  String contractEindeKop(String datum) =>
      "Je contract loopt tot $datum. Een goed moment om rustig na te kijken:";
  @override
  String get contractKijkUren =>
      "of er goedkope uren bij zitten, en welke";
  @override
  String get contractKijkTerug =>
      "wat terugleveren je kost of oplevert";
  @override
  String get contractKijkSoort =>
      "een vaste prijs of een prijs per uur";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Teruglevering vergelijken";
  @override
  String get terugVergelijkUitleg =>
      "Wat levert terugleveren op bij een ander aanbod? Vul de bedragen in van een aanbod dat je zelf hebt gevonden.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "Jouw terugleververgoeding nu: $vergoeding per kWh.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "Jouw terugleverkosten nu: $kosten per kWh.";
  @override
  String get terugVergelijkJouwVast =>
      "Jouw terugleverkosten per jaar (vast bedrag of staffel)";
  @override
  String get terugVergelijkVergoeding =>
      "Terugleververgoeding van het aanbod, per kWh";
  @override
  String get terugVergelijkKosten =>
      "Terugleverkosten van het aanbod, per kWh (geen: leeg laten)";
  @override
  String get terugVergelijkVast =>
      "Terugleverkosten van het aanbod per jaar, als vast bedrag of staffel (geen: leeg laten)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Lever je net zoveel terug als vorig jaar (${withKwh(kwh)}), dan levert dit aanbod je ${approx(bedrag)} per jaar meer op. Dat is een schatting.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Lever je net zoveel terug als vorig jaar (${withKwh(kwh)}), dan levert je eigen contract je ${approx(bedrag)} per jaar meer op. Dat is een schatting.";
  @override
  String get terugVergelijkNodig =>
      "Vul de terugleververgoeding van het aanbod en je teruglevering van vorig jaar in. Dan vergelijkt de app.";
  @override
  String get terugVergelijkEigenNodig =>
      "Vul eerst je eigen terugleververgoeding in. Dan kan de app vergelijken.";
  @override
  String get terugVergelijkGrens =>
      "Zo rekenen we: je kWh van vorig jaar keer de vergoeding min de terugleverkosten per kWh, min de terugleverkosten per jaar. Andere kosten en kortingen tellen niet mee.";
  @override
  String get terugVergelijkUurprijs =>
      "Je krijgt voor teruglevering de uurprijs. Daarmee kan de app terugleveren niet met een vaste vergoeding vergelijken.";
  @override
  String get slimStekkerKopieer =>
      "Tijden kopiëren voor slimme stekker";
  @override
  String get slimStekkerUitleg =>
      "Gewone tekst voor je stekker- of auto-app. Er wordt niets gekoppeld of verstuurd.";
  @override
  String slimStekkerAuto(String venster) =>
      "Auto laden: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Gekopieerd. Plak het in je stekker- of auto-app.";
  @override
  String get machineNotitie =>
      "Notitie bij de machine";
  @override
  String get machineNotitieUitleg =>
      "Eén regel die je ziet als je bij de machine staat, bijvoorbeeld: programma Eco 40 kiezen.";
  @override
  String get systeemTitel =>
      "Jouw systeem";
  @override
  String get systeemUitleg =>
      "Voor later: wie het plaatste en tot wanneer de garantie loopt. Alles mag leeg blijven. Het gaat mee in je back-up.";
  @override
  String get systeemInstallateur =>
      "Installateur";
  @override
  String get systeemGeplaatst =>
      "Geplaatst op";
  @override
  String get systeemGarantie =>
      "Garantie tot";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Stand: ${percent(pct)} ($moment). De app rekent vanaf daar.";
  @override
  String get boilerOpwarmUren =>
      'Opwarmtijd (van koud tot warm)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Bron: MeteoSwiss (ICON-CH), CC BY 4.0, bewerkt";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Generator: ${isToday ? 'vandaag' : 'morgen'} niet nodig. De zon maakt de batterij toch vol.";
  @override
  String ogWeerVoor(String plaats) =>
      "Het weer is voor $plaats. Ben je ergens anders? Kies de plek ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Meer dan $max? Kies $max. Bij $pad zet je de rest op een tweede dakvlak.";
  @override
  String get aannamePanelenGeschat =>
      "Het aantal panelen is een schatting: je wist het bij het instellen nog niet.";
  @override
  String get accuStandHuisUitleg =>
      "Kijk in de app van je batterij of omvormer. Vul het percentage in dat daar staat.";
  @override
  String get allInZonderNettarief =>
      "Het nettarief van je netbeheerder komt daar nog bij. De app telt het wel mee.";
  @override
  String frAchtUren(String duur) =>
      "In Frankrijk heeft een meter met daluren 8 daluren per dag. Je vulde $duur in. Mist er een blok, bijvoorbeeld 's middags?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× op eigen zon';
  @override
  String get hetHelePlan =>
      "Het hele plan";
  @override
  String get gebruiktAanname =>
      "Dat is een gewone beurt: de app gaat uit van dit verbruik.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: een programma duurt voor de app $duur.";
  @override
  String get timerAndersKop =>
      "Past het niet precies?";
  @override
  String timerAndersUitleg(String geen) =>
      "Kun je op je machine alleen een starttijd kiezen, zoals start om 10:00? Kies dan „$geen” en zet die tijd zelf. De app plant dan alleen op dagen dat er iemand thuis is. Gaat je timer niet zo kort als de app zegt? Zet de machine dan op het moment zelf aan.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "Je stekkerbatterij raakt niet vol: je zon zet er ${approxKwh(kwh)} in. Wat je overdag draait, komt direct van je panelen.";
  @override
  String kaartSluitenVan(String titel) =>
      "$titel sluiten";
  @override
  String geteldAls(String bedrag) =>
      "Geteld als $bedrag per kWh.";
  @override
  String get ogGeneratorOok =>
      "Laad je op walstroom of tijdens het rijden? Vul dan die uren en kW hier in.";
  @override
  String get ecoDuurtLanger =>
      "Het duurt wel langer.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam klaar vóór $tijd: dat is duurder dan het goedkoopste moment.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam klaar vóór $tijd: dat past niet. Zonder die eindtijd is er wel een moment.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Niet bijgewerkt: het huis van deze koppeling is verwijderd, dus de app deelt niets meer. Wil je weer delen? Tik op „$huisOntkoppelen”. Vraag daarna je huisgenoot om de code en tik op „$huisHebCode”.';
  @override
  String get uitnodigingUitleg =>
      'Stuur deze code naar de nieuwe telefoon of laat die de QR-code scannen. Die telefoon toont dan een getal; tik hier hetzelfde getal aan. Pas dan is hij gekoppeld.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Geldig tot $tijd, voor één telefoon.';
  @override
  String get uitnodigingGeldig =>
      'De code werkt één keer, 10 minuten lang.';
  @override
  String get uitnodigingMaken =>
      'Uitnodiging maken…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Geen verbinding met de koppelserver. Probeer het opnieuw.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam wil koppelen. Welk getal staat op die telefoon?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Een telefoon wil koppelen. Welk getal staat op die telefoon?';
  @override
  String get uitnodigingWeigerKnop =>
      'Ken ik niet, weigeren';
  @override
  String get uitnodigingGeweigerd =>
      'Geweigerd. Er is niets gedeeld.';
  @override
  String get uitnodigingKlaar =>
      'Gekoppeld. Jullie delen nu de gegevens van het huis.';
  @override
  String get uitnodigingMislukt =>
      'Koppelen lukte niet. Er is niets gedeeld; maak een nieuwe code.';
  @override
  String get uitnodigingFoutGetal =>
      'Dat getal klopte niet. Er is niets gedeeld; maak een nieuwe code.';
  @override
  String get uitnodigingTeVeel =>
      'Twee telefoons gebruikten deze code. Voor de zekerheid is hij gestopt; er is niets gedeeld.';
  @override
  String get uitnodigingVerlopen =>
      'Deze code is verlopen. Er is niets gedeeld.';
  @override
  String get uitnodigingNieuw =>
      'Nieuwe code maken';
  @override
  String get uitnodigingGetalTitel =>
      'Tik dit getal aan op de telefoon die al gekoppeld is';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Tik getal $getal aan op de telefoon die al gekoppeld is.';
  @override
  String get uitnodigingWachten =>
      'Wachten op de andere telefoon…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Wachten op $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Deze code werkt niet meer. Vraag om een nieuwe.';
  @override
  String get hOntkoppeld =>
      'Ontkoppeld. Deze telefoon deelt nu niets meer.';
  @override
  String get hOntkoppeldLater =>
      'Ontkoppeld. De server wordt bijgewerkt zodra er weer verbinding is.';
  @override
  String get hTeVaakGeprobeerd =>
      'Vanaf dit netwerk is het afgelopen uur te vaak gekoppeld. Probeer het over een uur opnieuw.';
  @override
  String hTeVaakOver(int m) =>
      'Vanaf dit netwerk is het afgelopen uur te vaak gekoppeld. Probeer het over ${_plural(m, one: '1 minuut', other: '$m minuten')} opnieuw.';
  @override
  String get hScanGeenCode =>
      'Deze QR-code is geen koppelcode. Richt de camera op de QR-code op de andere telefoon.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Nog steeds niet te lezen. Zet je back-up terug of stel de app opnieuw in.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Koppelsleutels ook meenemen (versleuteld)";
  @override
  String get backupSleutelsUitleg =>
      "Dan hoef je je apparaten op een nieuwe telefoon niet opnieuw te koppelen. De sleutels gaan versleuteld in je bestand, met een wachtwoordzin die alleen jij kent.";
  @override
  String get backupSleutelsKies =>
      "Kies een wachtwoordzin";
  @override
  String get backupSleutelsWaarschuwing =>
      "Gebruik minstens 10 tekens. Zonder deze wachtwoordzin kun je de sleutels niet terugzetten. Wij kunnen je daar niet bij helpen. Schrijf hem op een veilige plek op.";
  @override
  String get backupSleutelsVeld =>
      "Wachtwoordzin";
  @override
  String get backupSleutelsNogEens =>
      "Wachtwoordzin nog een keer";
  @override
  String get backupSleutelsTeKort =>
      "Gebruik minstens 10 tekens.";
  @override
  String get backupSleutelsNietGelijk =>
      "De twee wachtwoordzinnen zijn niet gelijk.";
  @override
  String get backupSleutelsAan =>
      "Aanzetten";
  @override
  String get backupSleutelsTerugVraag =>
      "Koppelsleutels terugzetten?";
  @override
  String get backupSleutelsTerugUitleg =>
      "In dit bestand staan je koppelsleutels, versleuteld. Typ je wachtwoordzin om ze terug te zetten. Sla je dit over? Dan koppel je je apparaten opnieuw.";
  @override
  String get backupSleutelsFout =>
      "Deze wachtwoordzin klopt niet. Probeer het opnieuw.";
  @override
  String get backupSleutelsOverslaan =>
      "Overslaan";
  @override
  String get backupSleutelsKlaar =>
      "Je koppelsleutels zijn teruggezet.";
  @override
  String get backupSleutelsMislukt =>
      "Terugzetten lukte niet. Koppel je apparaten opnieuw.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Meld je opnieuw aan bij deze koppelingen: $namen.";
  @override
  String get huisCodeLabel =>
      'Koppelcode. Gebruik Kopiëren of Delen.';
  @override
  String get backupSleutelsNietMee =>
      "Je koppelsleutels konden nu niet mee in het bestand. Probeer het later opnieuw.";
  @override
  String get backupMetSleutels =>
      "Met je koppelsleutels, versleuteld.";
  @override
  String get backupZonderSleutels =>
      "Zonder koppelsleutels. Maak een nieuwe back-up.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Gebruik meer verschillende tekens.";
  @override
  String get backupSleutelsToon =>
      "Wachtwoordzin tonen";
  @override
  String get backupSleutelsVerberg =>
      "Wachtwoordzin verbergen";
  @override
  String get backupSleutelsOokHier =>
      "Ook op deze telefoon meenemen";
  @override
  String backupSleutelsDatum(String datum) =>
      "Dit bestand is van ${datumEind(datum)} Gebruik de wachtwoordzin die je toen had.";
  @override
  String get backupSleutelsInloggen =>
      "Sommige koppelingen vragen daarna toch om opnieuw aan te melden.";
  @override
  String get backupSleutelsUitMelding =>
      "Nieuwe back-ups bevatten geen koppelsleutels meer. Oudere bestanden nog wel, versleuteld.";
  @override
  String get backupSleutelsVoorstel =>
      "In de velden hieronder staat al een sterke wachtwoordzin voor je klaar: vijf willekeurige Engelse woorden. Schrijf hem op of bewaar hem in je wachtwoordbeheerder. Je mag ook een eigen zin typen.";
  @override
  String get backupSleutelsAndere =>
      "Andere zin";
  @override
  String get backupSleutelsGekopieerd =>
      "Wachtwoordzin gekopieerd. Bewaar hem op een veilige plek.";
  @override
  String get backupSleutelsTeZwak =>
      "Deze zin is te makkelijk te raden. Maak hem langer met woorden die niet bij elkaar horen, of gebruik de voorgestelde zin.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "De lijst met ingetrokken regels is sinds $datum verlopen. De app gebruikt hem nog wel, maar kreeg geen nieuwere binnen.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Opnieuw aanmelden";
  @override
  String get verhuisSleutelsInBestand =>
      "In dit bestand staan je koppelsleutels, versleuteld. Houd je wachtwoordzin bij de hand.";
  @override
  String get nieuweTelefoonSleutels =>
      "Koppelsleutels terugzetten";
  @override
  String get huisMetingenDelenAan =>
      "Mijn metingen delen met huisgenoten";
  @override
  String get uitnodigingGastMislukt =>
      "Deze telefoon kon de koppeling niet bewaren. Vraag om een nieuwe code.";
  @override
  String get uitnodigingWachtOvername =>
      "Wachten tot de andere telefoon het overneemt…";
  @override
  String get uitnodigingNietOvergenomen =>
      "De andere telefoon nam het niet over. Maak een nieuwe code.";
  @override
  String get uitnodigingGeenGetal =>
      "Zie je geen getal op de nieuwe telefoon? Tik dan op „$uitnodigingWeigerKnop”.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Geen verbinding. We blijven het proberen.";
  @override
  String get huisUitlegPrijs =>
      "Koppel de telefoons in je huis. Dan zie je wat een huisgenoot al heeft aangezet. Alles gaat versleuteld; wij kunnen het niet lezen.";
  @override
  String get huisAlleenZonPrijs =>
      "Je huisgenoten zien wat je vandaag of gisteren aanzette en hoe laat, ook „$alGedaan”. Wat je bespaart, telt alleen op je eigen telefoon. „$vandaagNiet” blijft van jou.";
  @override
  String get uitnodigingNieuweApp =>
      "Staat SunMoment nog niet op je telefoon? Installeer de app, tik op het eerste scherm op „$alElders” en plak de code.";
  @override
  String get uitnodigingEerstApp =>
      "Heeft de andere telefoon SunMoment nog niet? Zet de app er eerst op. De code werkt maar 10 minuten.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Samen ongeveer $totaal\u00A0kWp ($wp per paneel)";
  @override
  String get iOntkoppelenMislukt =>
      "Ontkoppelen lukte niet. Probeer het opnieuw.";
  @override
  String get iOostEnWest =>
      "Oost en west";
  @override
  String iRichtingGeschat(String richting) =>
      "Tot je het weet, rekent de app met de zonnigste kant: $richting.";
  @override
  String get iKwpWeetIk =>
      "Ik weet mijn totale vermogen (kWp)";
  @override
  String get iKwpVeld =>
      "Totaal vermogen";
  @override
  String get iKwpUitleg =>
      "Staat op je offerte of in de app van je omvormer. De app rekent het aantal panelen uit.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat: moet het toch? Dan het best om $tijd";
  @override
  String get lVoorDeZon =>
      "Vóór de zon, zodat de droger de zon krijgt.";
  @override
  String get bwZonEnPrijs =>
      "Gekozen op de zon en de stroomprijs samen.";
  @override
  String get sJaarBedragFout =>
      "Vul een bedrag per jaar in, met een komma of een punt.";
  @override
  String get sGetalGroterDanNul =>
      "Vul een getal groter dan 0 in.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Zonder zon gebruikt je huis 's avonds $avondKw\u00A0kW (je eigen getal) en 's nachts $nachtKw\u00A0kW (gekozen door de app).${warmtepompKw == null ? '' : " Je warmtepomp telt daar ook na de zon bij: ongeveer $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Je hebt zelf ingevuld dat ${percent(pct)} terugkomt van wat erin gaat. Daarmee rekent de app.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Batterij $nu bij de laatste meting ($tijd), laagste $laag, hoogste $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Gemeten terwijl de app open was, hier of op de telefoon van een huisgenoot.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Aangezet om $aan · klaar rond $klaar';
  @override
  String akAanKlaar(String aan) =>
      'Aangezet om $aan · klaar';
  @override
  String get akAllesKlaar =>
      'Alles is klaar.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "SunMoment is een onafhankelijke app van Gala Apps. De genoemde fabrikanten hebben de app niet gemaakt, getest of goedgekeurd en geven er geen hulp bij. De merknamen zijn van hun eigenaren en staan hier alleen om te zeggen welk apparaat je kunt uitlezen.";
  @override
  String get koppelAlleenEigen =>
      "Koppel alleen een apparaat dat van jou is of dat je mag beheren. Is het van je verhuurder of van een ander, vraag het dan eerst. Omzeil nooit een wachtwoord of beveiliging.";
  @override
  String get koppelGevorderden =>
      "Voor gevorderden";
  @override
  String get koppelGevorderdenUitleg =>
      "Deze apparaten lees je via Modbus of een andere koppeling zonder wachtwoord. Die zet je zelf of je installateur aan. Lees eerst de waarschuwing.";
  @override
  String get koppelOpenWaarschuwing =>
      "Lees dit voordat je deze koppeling aanzet. Ze heeft geen wachtwoord. Staat ze aan, dan kan elk apparaat in je thuisnetwerk, ook dat van een gast of een besmet apparaat, je apparaat uitlezen en soms ook bedienen. Zet in je router geen poort open naar dit apparaat. Zet de koppeling weer uit als je haar niet meer gebruikt: ontkoppelen in SunMoment doet dat niet. Twijfel je? Laat het uit; de app werkt ook zonder koppeling.";
  @override
  String get koppelOpenUit =>
      "Zet de koppeling op je apparaat weer uit als je haar niet meer gebruikt.";
  @override
  String get koppelNieuwLabel =>
      "Koppelen is nieuw en nog weinig getest. De test laat meteen zien of het bij jou werkt.";
  @override
  String get koppelNieuwUitleg =>
      "Deze koppeling is gemaakt volgens de documentatie van de maker, maar nog niet bevestigd met een testverslag van een echt apparaat; de test hieronder laat meteen zien of het bij jou werkt.";
  @override
  String get koppelGarantieAlgemeen =>
      "De app leest alleen meetwaarden en stuurt geen instellingen naar je apparaat. Over de garantie gaat de fabrikant; kijk bij twijfel in je garantievoorwaarden.";
  @override
  String get koppelGarantieMaker =>
      "De app leest alleen; kijk bij twijfel in je garantievoorwaarden.";
  @override
  String get koppelGarantieBosch =>
      "De app maakt één keer een toegangssleutel aan op je gateway en stuurt verder geen instellingen. Ontkoppelen haalt die sleutel niet van de gateway. Kijk bij twijfel in je garantievoorwaarden.";
  @override
  String get koppelGarantieKostal =>
      "KOSTAL schrijft dat elk misbruik de garantie beëindigt.";
  @override
  String get koppelGarantieAnker =>
      "Anker schrijft dat verkeerd gebruik de garantie kan raken of het apparaat kan beschadigen.";
  @override
  String get koppelGarantieVictron =>
      "Victron geeft Modbus TCP zoals het is, gratis en zonder garantie.";
  @override
  String get koppelGarantieFritz =>
      "AVM geeft geen garantie op deze koppeling en kan haar zonder aankondiging veranderen.";
  @override
  String get koppelGarantieSunStrong =>
      "SunStrong schrijft dat je deze koppeling op eigen risico gebruikt en dat SunStrong er geen aansprakelijkheid voor neemt.";
  @override
  String get koppelGarantieHomevolt =>
      "Tibber schrijft dat het geen stabiliteit, hulp of werking belooft voor eigen koppelingen zoals deze.";
  @override
  String get koppelGarantieOpenDtu =>
      "OpenDTU schrijft dat je deze koppeling op eigen risico gebruikt en dat ze kan veranderen.";
  @override
  String get vKoppelDruk =>
      "Het apparaat antwoordt, maar geeft nu geen gegevens. Het kan zijn dat het net opstart. Probeer het over een minuut opnieuw.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "De server van $merk vraagt de app om te wachten. Probeer het over een kwartier opnieuw.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "De server van $merk geeft nu een fout. Daar kun je zelf niets aan doen. Probeer het later opnieuw.";
  @override
  String get vKoppelKaartOnbekend =>
      "Het apparaat geeft een antwoord dat de app niet kent. Tik hier om het opnieuw te testen.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Dit is niet de hoofdunit van je EcoFlow-systeem. Typ het IP-adres van de hoofdunit.";
  @override
  String get vKoppelFritzGeenMeter =>
      "Je FRITZ!Box antwoordt, maar ziet nu geen FRITZ!Smart Energy 250. Staat hij aan, en is hij aangemeld bij je FRITZ!Box?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Het apparaat antwoordt, maar heeft nu geen verse meting. Kijk in de app van het apparaat of het nog meet.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Meegeteld: $n van de $van dagen.";
  @override
  String vWaakhondHoog(int pct) =>
      "Je panelen leveren ongeveer ${percent(pct)} van wat de app verwacht. Dat is opvallend veel. Kloppen je aantal panelen en het vermogen per paneel?";
  @override
  String get vWaakhondGrens =>
      "Je vulde in dat je niet meer dan een grens mag terugleveren. Op zonnige dagen kan die grens je panelen afremmen. Dan is een lagere opbrengst normaal.";
  @override
  String get vCsvLeeg =>
      "Er staan nog geen beurten in je logboek. Er is dus nog niets te delen.";
  @override
  String maandMetJaar(int month, int year) =>
      '${maandNaam(month)} $year';
  @override
  String get perMaand =>
      'Per maand';
  @override
  String get perMaandTelefoon =>
      'Dit zijn de beurten van deze telefoon.';
  @override
  String perMaandEerder(String sinds) =>
      'Van oudere beurten weet de app de maand niet meer. Ze tellen wel mee bij „$sinds”.';
  @override
  String eersteBeurt(String maand) =>
      'Eerste beurt: $maand';
  @override
  String get balkonOvernemen =>
      'Ik heb deze set';
  @override
  String get balkonOvernemenUitleg =>
      'Dan plant de app je apparaten op de zon van deze set.';
  @override
  String klokVerzetOp(String datum) =>
      'Op $datum wordt de klok een uur verzet. Kijk dan hier nog eens: de tijd kan anders zijn.';
  @override
  String meldTijdTip(String tijd) =>
      'Je zet je apparaten meestal rond $tijd aan. De melding kan daar net voor komen.';
  @override
  String meldTijdZet(String tijd) =>
      'Zet de melding op $tijd';
  @override
  String get nachtMeten =>
      'Reken het uit met je stroommeter';
  @override
  String get nachtMetenUitleg =>
      'Lees je meter af als je gaat slapen en als je opstaat, met de cijfers achter de komma. Laat in die uren geen wasmachine, vaatwasser of auto draaien of laden. Staan er twee standen? Tel ze op.';
  @override
  String get nachtStandAvond =>
      'Stand bij het slapengaan';
  @override
  String get nachtStandOchtend =>
      'Stand bij het opstaan';
  @override
  String get nachtUren =>
      'Uren ertussen';
  @override
  String nachtUitkomst(String watt) =>
      'Je huis gebruikt dan ongeveer $watt.';
  @override
  String get nachtKanNiet =>
      'Dit kan niet kloppen. Kijk de standen en de uren nog eens na.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Daarom start hij rond $echt en niet op het beste moment, rond $best.";
  @override
  String aiStapPrecies(String tijd) =>
      "Zet je de timer om $tijd, dan start hij wel op het beste moment.";
  @override
  String aiMorgenAan(String tijd) =>
      'Zet hem morgen om $tijd aan.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Vandaag geen moment voor: $namen.' : 'Morgen geen moment voor: $namen.'} Je hebt ingesteld dat de app niets plant tussen $van en $tot.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: vandaag uit je batterij, vanaf $tijd" : "$name: morgen uit je batterij, vanaf $tijd";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Nu $kw\u00A0kW over, genoeg voor: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "De uurprijzen hier zijn een verwachting van $tijd. Een nieuwere is er nu niet, dus de prijzen kunnen anders uitvallen.";
  @override
  String backupLogBestand(String bestand) =>
      "Mis je oudere gegevens? Kies dan „$bestand”. Dat is van voordat het logboek beschadigd raakte.";
  @override
  String get logBeschadigd =>
      "Je logboek was deels beschadigd en niet meer te lezen. Daarom kunnen hier oudere gegevens ontbreken. De app telt vanaf nu gewoon verder.";
  @override
  String get opbrengstTitelDag =>
      "Vul in wat je panelen leverden";
  @override
  String get opbrengstVraagDag =>
      "Hoeveel kWh staat er in je omvormerapp voor deze dag?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "De app verwachtte die dag $verwacht. Dat is een groot verschil. Kloppen het getal en de dag? Tik dan nog een keer op „$knop”.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "De app verwacht nu ${percent(pct)} minder. Dat komt door je antwoorden op „$vraag”."
      : "De app verwacht nu ${percent(pct)} meer. Dat komt door je antwoorden op „$vraag”.";
  @override
  String get tipLijnLijst =>
      "Hang de was op een warme, zonnige dag buiten in plaats van in de droger.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "In de uren die zijn gemeten, verwachtte de app $kwh zon.";
  @override
  String csvBereik(int dagen) =>
      "In het bestand staan je beurten van de laatste $dagen dagen.";
  @override
  String bespaardBekend(String bedrag) =>
      "Bespaard in de beurten waarvan de prijs bekend is: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Vaste uren zonder stroom';
  @override
  String get stroomuitvalHint =>
      'Valt de stroom bij jou volgens een rooster uit? Vul de uren in.';
  @override
  String get stroomuitvalUitleg =>
      'Valt de stroom bij jou volgens een rooster uit? Vul die uren hier in. De app plant dan niets in die uren, en ook niet in het kwartier ervoor en erna. Verandert het rooster? Pas het hier aan, want de app haalt het niet zelf op.';
  @override
  String get stroomuitvalDagen =>
      'Op welke dagen?';
  @override
  String get stroomuitvalNacht =>
      'Loopt het door na middernacht? Kies dan de dag waarop het begint.';
  @override
  String get stroomuitvalGeenDag =>
      'Kies minstens één dag.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: vóór de start valt de stroom uit. De timer kan dan gewist zijn. Stel hem liever pas na $tijd in.';
  @override
  String uitvalZon(String uren) =>
      'In de zonnige uren valt de stroom volgens je rooster uit ($uren). Daarom plant de app dan niets.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Vandaag geen moment voor: $namen. De app plant niets in je uren zonder stroom ($uren).'
          : 'Morgen geen moment voor: $namen. De app plant niets in je uren zonder stroom ($uren).';
  @override
  String uitvalUren(String uren) =>
      'Volgens je rooster geen stroom: $uren.';
}
