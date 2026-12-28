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

/// Hungarian plural by the CLDR rules (plural.dart): [one] 1; [other] the
/// rest.
String _plural(num n, {required String one, required String other}) =>
    plural(AppLanguage.hu, n, one: one, other: other);

/// The article before a name put into a sentence: "az Enphase", "a
/// SolarEdge", and by the letter names for initials: "az SMA", "a BYD".
String _azNev(String naam) {
  final s = naam.trim();
  if (s.isEmpty) return 'a';
  final cijfers = RegExp(r'^\d{1,15}').stringMatch(s);
  if (cijfers != null) return _az(int.parse(cijfers));
  final letters = RegExp(r'^[A-ZÁÉÍÓÖŐÚÜŰ]{2,}(?![a-záéíóöőúüű])').hasMatch(s);
  final klinker = letters ? 'AEFILMNOÖRSUÜXY' : 'AÁEÉIÍOÓÖŐUÚÜŰ';
  return klinker.contains(s[0].toUpperCase()) ? 'az' : 'a';
}

/// [_azNev] at the start of a sentence.
String _azNevKop(String naam) => _azNev(naam) == 'az' ? 'Az' : 'A';

/// a25fix7 (l10n-3): the article before a number: "az" when the number
/// is spoken with a vowel first (egy, öt, ötven, ötszáz, ezer, egymillió),
/// else "a" (tíz, száz, kettő …): "az 5.", "a 10.", "az 50.".
String _az(int n) {
  n = n.abs();
  // The highest group of three digits is spoken first; 1000 is "ezer"
  // and a million "egymillió", both with a vowel.
  var g = n;
  var groups = 0;
  while (g >= 1000) {
    g ~/= 1000;
    groups++;
  }
  if (g == 1 && groups > 0) return 'az';
  if (g >= 10 && g < 20) return 'a'; // tíz, tizen…
  final first = int.parse('$g'[0]);
  if (g >= 100 && first == 1) return 'a'; // száz
  return first == 1 || first == 5 ? 'az' : 'a';
}

// Hungarian suffixes follow the sound of the word they attach to. To keep
// every text right for any name, time or amount, placeholders get only the
// suffixes that never change ("-kor", "%-kal", "%-át") or stand before a
// colon or a postposition ("körül", "múlva").

/// Weekdays with "-ra/-re" ("hétfőre": for Monday).
const _napra = [
  'hétfőre', 'keddre', 'szerdára', 'csütörtökre', 'péntekre', 'szombatra',
  'vasárnapra'
];

class StringsHu extends Strings {
  @override
  String zonAlleenStil(String van, String tot) =>
      'Nap csak azokban az órákban süt, amikor az app nem tervez semmit ($van–$tot).';
  @override
  String besteKansGeenBeter({required bool isToday}) =>
      '${isToday ? 'A következő napokban' : 'Holnap után'} valószínűleg nem lesz érezhetően naposabb.';
  @override
  String boilerZonderPanelenDal(String hours) =>
      "Bojler: hagyd az olcsó óráidban fűteni ($hours).";
  @override
  String boilerZonderPanelenVenster(String window) =>
      "Bojler: hagyd a legolcsóbb órákban fűteni ($window).";
  @override
  String get boilerZonderPanelen =>
      "Bojler: hagyd a legolcsóbb órákban fűteni.";
  @override
  String get boilerVoetZonderPanelen =>
      "Ne állítsd a bojlert 60 °C alá.";
  @override
  String vMeldingVervallen(String tijd) =>
      "Az indítás időpontja változott, ezért törlődött az értesítésed ($tijd).";
  @override
  String get pHerinneringMislukt =>
      "Az emlékeztetőt nem sikerült beállítani. Próbáld újra.";
  @override
  String get pHeroAllesGeregeld =>
      "Mára minden el van intézve.";
  @override
  String fHerinnerMeMorgen(String tijd) =>
      "Emlékeztess holnap ekkor: $tijd";
  @override
  String fHerinneringMorgen(String tijd) =>
      "Holnap ekkor kapsz értesítést: $tijd.";
  @override
  String fAvondVanafMorgen(String name, String tijd) =>
      '$name: ez még túl messze van, az időzítőd nem ér el eddig – holnap legkorábban $tijd-kor állítsd be.';
  @override
  String get fSpecialAlVoorbij =>
      "Ez a befejezési idő ma már elmúlt. Válassz egy későbbi időpontot.";
  // Research of 29 November 2026 (rule-book code).
  @override
  String besparingOudeZonderBedrag(String scheme) =>
      "A régi rendszerben ($scheme) a betáplált áram nagyjából annyit ér, mint amit magad használsz el. Az időzítés így főleg a nap miatt számít, nem a pénz miatt. A napos időpontok megmaradnak.";
  @override
  String besparingOudeVergoeding(String scheme) =>
      "A régi rendszerben ($scheme) a betáplált áramért fix díjat kapsz, amely magasabb a hálózati áram áránál. A saját felhasználás így nem hoz megtakarítást, amíg a rendszer tart.";
  @override
  String get terugleverenLevertNiets =>
      "Itt semmit sem kapsz a betáplált áramért. Minden kWh, amit magad használsz el, a teljes áramárat spórolja meg.";
  @override
  String get terugleverenMinder =>
      "Itt a betáplált áramért kevesebbet kapsz, mint amennyibe a hálózati áram kerül. A saját felhasználás tehát megéri.";
  @override
  String get terugkoopEigen =>
      "Itt a hálózatba táplált áram átvételi ára a saját szerződésedben szerepel a szolgáltatóddal. Add meg az áraidnál ($instellingen → $stroomEnPrijs), és az app megmutatja, mennyit ér a saját áram használata.";
  @override
  String get regelPiekNetbedrijf =>
      "A hálózati díjad egy része attól függ, mennyi áramot használsz egyszerre. Hogy ezt hogyan mérik, azt a hálózati elosztó dönti el. Sok nagy készülék egyszerre általában drágábbá teszi.";
  @override
  String get regelPiekBlokken =>
      "A hálózati díjad egy része az idősávonként megállapodott teljesítménytől függ. Ez az idősávonkénti öt legnagyobb negyedórád átlaga, októbertől szeptemberig mérve. Ha túlléped, a többletért külön fizetsz. Sok nagy készülék egyszerre drágábbá teszi. A hálózati elosztótól kérheted a megállapodott teljesítmény módosítását.";
  @override
  String get piekNotitieAlgemeen =>
      "Egymás után, ne egyszerre: így a legnagyobb fogyasztásod alacsony marad, és vele a hálózati díjad egy része is.";
  const StringsHu();

  @override
  String get zonnig => 'Napos nap';
  @override
  String get wisselend => 'Részben napos';
  @override
  String get weinigZon => 'Kevés napsütés';

  @override
  String get vandaag => 'Ma';
  @override
  String get morgen => 'Holnap';
  @override
  String get besteMoment => 'Nap a paneleiden';

  @override
  String get deelKnop => 'Megosztás a háztartással';
  @override
  String get deelOnderwerp => 'Napenergia-terv – SunMoment';
  @override
  String get deelVoet =>
      'Becslés az időjárás-előrejelzés alapján, a SunMoment segítségével.';
  @override
  String deelKop(
          {required bool sunny, required String window, required bool isToday}) =>
      '${isToday ? 'Ma' : 'Holnap'} ${sunny ? 'napos' : 'részben napos'} idő, '
      'a legjobb időszak: $window.';
  @override
  String deelRegel(String naam, String? start, String klaar) => start == null
      ? '$naam: kapcsold be most, $klaar körül kész.'
      : '$naam: indítás $start-kor, $klaar körül kész.';
  @override
  String geenGoedMoment({required bool isToday}) =>
      '${isToday ? 'Ma' : 'Holnap'} nincs jó időpont a nagy gépeknek.';
  @override
  String get geenVerwachting =>
      'Erre a napra még nincs előrejelzés. Nézz vissza később.';
  @override
  String get bewaarDeWas => 'Ha nem várhat: főleg hálózati áram. Ha lehet, válaszd az eco programot: kevesebb áramot fogyaszt.';

  @override
  String weekdagKort(int weekday) =>
      const ['H', 'K', 'Sze', 'Cs', 'P', 'Szo', 'V'][weekday - 1];
  @override
  String weekdagLang(int weekday) => const [
        'hétfő',
        'kedd',
        'szerda',
        'csütörtök',
        'péntek',
        'szombat',
        'vasárnap',
      ][weekday - 1];
  @override
  String get komendeDagen => 'A következő napok';
  @override
  String get besteLabel => 'legjobb';
  @override
  String get weekOnzeker => 'Minél távolabbi, annál bizonytalanabb.';
  @override
  String bewaarVoor({
    required int weekday,
    required bool isTomorrow,
    required String venster,
    required bool onzeker,
  }) =>
      'Hagyd a mosást ${isTomorrow ? 'holnapra' : _napra[weekday - 1]}: '
      'akkor több lesz a napsütés, $venster körül '
      '(${onzeker ? 'még bizonytalan' : 'becslés'}).';
  @override
  String besteKans(String venster, {required bool isToday}) =>
      '${isToday ? 'A következő napokban' : 'Holnap után'} valószínűleg nem '
      'lesz érezhetően naposabb. Ha a mosás nem várhat, '
      '${isToday ? 'ma' : 'holnap'} $venster körül van a legjobb esélyed '
      '(részben saját napenergiával).';
  @override
  String widgetBewaarVoor(int weekday, {bool onzeker = false}) =>
      'Hagyd a mosást ${_napra[weekday - 1]}${onzeker ? ' (még bizonytalan)' : ''}';
  @override
  String widgetBesteKans(String venster) => 'Legjobb esély: $venster';
  @override
  String get kanaalWeek => 'Legjobb mosónap (tél)';
  @override
  String get kanaalWeekUitleg =>
      'Vasárnap este: a hét legjobb mosónapja, az év sötétebb felében';
  @override
  String weekTitel(int weekday) =>
      'A legjobb mosónap: ${weekdagLang(weekday)}';
  @override
  String weekTekst(String venster) =>
      'A legtöbb napsütés $venster körül. Még bizonytalan: reggel nézd meg az appot.';
  @override
  String get weerdata =>
      'Időjárási adatok: Deutscher Wetterdienst (DWD), ICON globális modell, CC BY 4.0 licenc, ezekből a SunMoment saját időjárási fájlokat készít (Bunny.net). Androidon néha tartalékként a Bright Sky révén. A helyek egy részén a DMI (HARMONIE DINI) és az ECMWF (IFS open data) is, CC BY 4.0 licenc, az Egyesült Államokban pedig a NOAA (HRRR). Napenergiára a SunMoment számítja át. Tipikus napos év helyenként: PVGIS, © Európai Unió.';
  @override
  String get opnieuw => 'Újra';
  @override
  String get brandveilig =>
      'A biztonság kedvéért inkább ne járasd a gépeket, amíg alszol vagy nem vagy otthon. Az időzítőt csak akkor használd, ha az a gépednél biztonságos. Fontos, hogy legyen működő füstjelző az otthonodban.';
  @override
  String get teZonnig => 'Túl napos előrejelzés';
  @override
  String get klopte => 'Nagyjából stimmelt';
  @override
  String get teSomber => 'Túl borús előrejelzés';
  @override
  String get bedanktKalibratie => 'Köszönjük. Az előrejelzés igazodik.';
  @override
  String get batterijNotitie =>
      'Házi akkumulátorral kevésbé számít az időzítés: a többletet már az akku tárolja.';
  @override
  String get stekkerbatterijNotitie =>
      'Konnektoros akkumulátorral az időzítés még megéri: vízmelegítés közben a mosógép és a mosogatógép sokkal nagyobb teljesítményt vesz fel, mint amennyit az akku le tud adni.';
  @override
  String get capaciteitNotitie =>
      'Egymás után, ne egyszerre: így alacsony marad a teljesítménydíj-csúcsod (Flandria).';
  @override
  String get piekNotitie =>
      'Egymás után, ne egyszerre: így a havi csúcsteljesítményed alacsony marad.';
  @override
  String verouderdeData(String tijd) =>
      'Nincs kapcsolat – a legutóbbi előrejelzés: $tijd.';
  @override
  String verouderdeVerwachting(String tijd) =>
      'Még nincs új előrejelzés – a legutóbbi előrejelzés: $tijd.';
  @override
  String get taalEnWeergave => 'Nyelv és megjelenés';
  @override
  String teVeelVoorEenRichting(int max) =>
      'Egy irányban legfeljebb $max panel lehet. Előbb vegyél el paneleket a tetőrészekről.';
  @override
  String get taalMeertalig => 'Nyelv / Language';
  @override
  String get waarPanelen => 'Hol vannak a paneleid?';
  @override
  String get panelenOpDak => 'A tetőn';
  @override
  String get panelenDakStekker => 'Tető + konnektoros panelek';
  @override
  String dakStekkerKort(int roof, int plug, String richting) =>
      '$roof a tetőn + $plug konnektoros, ${richting.toLowerCase()}';
  @override
  String get dakEnkel => 'Tető';
  @override
  String get stekkerDeel => 'Konnektoros panelek';
  @override
  String deel(int n) => '$n. rész';
  @override
  String get geenAutoBoiler => 'Autó és bojler nélkül';
  @override
  String get omvormerVraag => 'Az inverter teljesítménye';
  @override
  String get omvormerUitleg => 'Hány wattot adhat le a készleted? '
      'Az inverteren vagy a kézikönyvben találod.';
  @override
  String get grpApp => 'App';
  @override
  String panelenAantal(int n) => '$n panel';
  @override
  String get timerBereikHint => 'Nézd meg, meddig megy fel a szám, pl. 24 óráig.';
  @override
  String get checkGeplandUit =>
      'Nincs reggeli értesítés ütemezve: ki van kapcsolva. Itt kapcsold be: '
      '$instellingen → $grpMeldingenThuis.';
  @override
  String get checkGeplandTijdzone =>
      'Nincs reggeli értesítés ütemezve: a telefonod más időzónában van, '
      'mint a paneleid.';
  @override
  String checkAchtergrondOud(String tijd) =>
      'Utoljára magától frissült: $tijd. Ez túl régen volt: '
      'az Android visszafogja az appot.';
  @override
  String actieTimerGezet(String apparaat) => '$apparaat: időzítő beállítva';
  @override
  String get alleenStekker => 'Csak konnektoros panelek';
  @override
  String get stekkerStand => 'Hogyan vannak felszerelve?';
  @override
  String get dakRechtop => 'Függőleges (90°)';
  @override
  String heroStraks(String naam, String tijd) => 'Később: $naam, $tijd-kor';
  @override
  String get heroAllesAan => 'Minden bekapcsolva. A többi magától megy.';
  @override
  String get statusStraks => 'Később';
  @override
  String get statusVoorbij => 'Elmúlt';
  @override
  String boilerKlok(String from, String to) =>
      'Bojler: állítsd az időkapcsolót erre: $from⁠–⁠$to. Ez az idő a következő hetekre jó.';
  @override
  String boilerKlokNu(String from, String to, {required bool clockChanged}) =>
      'Bojler: most állítsd az időkapcsolót erre: $from⁠–⁠$to.'
      '${clockChanged ? ' Az órákat egy órával átállították.' : ''}';
  @override
  String get boilerKlokIngesteld => 'Kész';
  @override
  String get boilerKlokSeizoen =>
      'Bojler: ezekben a hetekben túl kevés a napsütés. Hagyd éjjel fűteni.';
  @override
  String boilerKlokGenoeg({required bool today}) =>
      today ? 'Ma elég a napsütés.' : 'Holnap elég a napsütés.';
  @override
  String boilerKlokDeels({required bool today}) =>
      '${today ? 'Ma' : 'Holnap'} némi napsütés jut a bojlerre: a többi a hálózatból jön.';
  @override
  String boilerKlokWeinig({required bool today}) =>
      '${today ? 'Ma' : 'Holnap'} kevés napsütés marad a bojlerre: a hálózatból kap áramot.';
  @override
  String stapVan(int n, int total) => 'Lépés: $n / $total';
  @override
  String besparingKop(String amount) => 'Kb. $amount évente';
  @override
  String get besparingModelKort =>
      '2027-től, ha a mosógép, a mosogatógép és a szárítógép saját '
      'napenergiával megy (átlagos háztartás).';
  @override
  String get besparingModelExtra =>
      'Villanybojlerrel vagy elektromos autóval évi 40⁠–⁠370 € is lehet.';
  @override
  String besparingAlgemeenKort(String gap,
          {String kwh = kSchuifKwh}) =>
      'A mosógép, a mosogatógép és a szárítógép együtt évente kb. '
      '$kwh kWh-t tud a napos órákba áttenni. A saját magad által '
      'felhasznált kWh kb. $gap összeggel többet ér, mint a hálózatba '
      'betáplált.';
  @override
  String get besparingAlgemeenExtra =>
      'Villanybojlerrel vagy elektromos autóval sokkal több is lehet.';
  @override
  String get wattPerPaneelKort => 'Watt panelenként (az árajánlaton, pl. 430)';
  @override
  String get codeGekopieerd => 'Kód másolva.';
  // Group BR: the full version, said where a locked part is.
  @override
  String get widgetVolledig =>
      "A widget a teljes verzió része.";
  @override
  String get beurtenVolledig =>
      "Az indítások számlálása a teljes verzió része.";
  @override
  String get autoBoilerVolledig =>
      "Az autó és a bojler a teljes verzió része.";
  @override
  String proefEinde(String dag, String tijd) =>
      "A próbaidőszak vége: $dag, $tijd";
  @override
  String proefDaarnaStil(String einde) =>
      "$einde. Utána nem jön több értesítés.";
  @override
  String get meldingenVolledig => 'Az értesítések a teljes verzió részei.';
  @override
  String panelenNaar(bool north) => north
      ? 'A panelek most északra néznek, ahogy ezen a helyen szokás.'
      : 'A panelek most délre néznek, ahogy ezen a helyen szokás.';
  @override
  String avondmeldingAan(String hhmm) =>
      'Az esti értesítés most be van kapcsolva ($hhmm).';
  @override
  String gisterenOm(String tijd) => 'tegnap $tijd-kor';

  @override
  String get wasmachine => 'Mosógép';
  @override
  String get vaatwasser => 'Mosogatógép';
  @override
  String get wasdroger => 'Szárítógép';

  @override
  String eindtijd(String tijd) => 'Állítsd a befejezési időt erre: $tijd';
  @override
  String startOm(String tijd) => 'Indítsd $tijd-kor';
  @override
  String get momentVoorbij =>
      'Egy teljes programhoz napenergiával már késő.';
  @override
  String get zetNuAan => 'Kapcsold be most';
  @override
  String get geenApparaten =>
      'Itt választhatod ki, mely gépeket tervezzük: $instellingen → $grpApparaten.';
  @override
  String get drogerNaThuiskomst =>
      'A szárítógépet csak akkor tervezzük, ha valaki otthon van, és a beállításaid szerint a nap legnaposabb részében senki sincs otthon.';
  @override
  String get alleenAlsThuis =>
      'Ezeket a gépeket csak akkor tervezzük, ha valaki otthon van, és a beállításaid szerint a nap legnaposabb részében senki sincs otthon.';
  @override
  String timerVanaf(String tijd, {required bool morgen}) => morgen
      ? 'Ez még túl messze van, az időzítőd nem ér el eddig. Holnap állítsd be, legkorábban $tijd-kor.'
      : 'Ez még túl messze van, az időzítőd nem ér el eddig. Legkorábban $tijd-kor állítsd be.';
  @override
  String get timerMorgenochtend =>
      'Ez még túl messze van, az időzítőd nem ér el eddig. Holnap reggel állítsd be.';
  @override
  String uren(Duration d) {
    final h = d.inMinutes ~/ 60;
    final m = d.inMinutes % 60;
    if (m == 0) return '$h\u00A0óra';
    if (h == 0) return 'fél óra';
    return '$h,5\u00A0óra';
  }

  @override
  String urenKort(int h) => '$h\u00A0óra';
  @override
  String decimal(double v, {int digits = 1}) =>
      fixedDigits(v, digits).replaceAll('.', ',');

  @override
  String get welkomTitel => 'A legjobb időpont a készülékeidnek';
  @override
  String get welkomUitleg =>
      "Reggel az app megmondja, hány órára állítsd az időzítőt. Ha vannak napelemeid, a géped napos napon így a saját napenergiádról megy: a saját paneleid áramáról. Ha vannak olcsó óráid, az app azokat is megmutatja.";
  @override
  String get welkomAutoBoiler => "Ugyanez működik az elektromos autóddal és a bojlereddel is.";
  @override
  String get besparingModel =>
      'Ha a mosógép, a mosogatógép és a szárítógép saját napenergiával megy, '
      'az 2027-től egy átlagos napelemes háztartásnak becslés szerint évi '
      '10⁠–⁠70 € megtakarítást jelent. Villanybojlerrel vagy '
      'elektromos autóval évi 40⁠–⁠370 € is lehet.';
  @override
  String besparingAlgemeen(String gap, String perYear) =>
      'A mosógép, a mosogatógép és a szárítógép együtt évente kb. '
      '50⁠–⁠220 kWh-t tud a napos órákba áttenni. A saját '
      'magad által felhasznált kWh kb. $gap összeggel többet ér, mint a '
      'hálózatba betáplált. Ez évente kb. $perYear. Villanybojlerrel vagy '
      'elektromos autóval sokkal több is lehet.';
  @override
  String money(Currency cur, String amount) => switch (cur) {
        Currency.eur => '$amount €',
        Currency.chf => '$amount CHF',
        Currency.gbp => '$amount £',
        Currency.dkk => '$amount DKK',
      };

  /// Hungarian writes the currency after the amount: "30 Ft".
  @override
  String moneyIso(String iso, String amount) {
    amount = groupThousands(amount);
    for (final c in Currency.values) {
      if (c.name.toUpperCase() == iso) return money(c, amount);
    }
    return '$amount ${iso == 'HUF' ? 'Ft' : iso}';
  }

  @override
  String get besparingZonderBedrag =>
      'A mosógép, a mosogatógép és a szárítógép együtt évente kb. '
      '50⁠–⁠220 kWh-t tud a napos órákba áttenni. Hogy ez '
      'mennyit takarít meg, az az áramár és a betáplált áramért kapott '
      'összeg különbségén múlik.';
  @override
  String besparingOudeRegeling(String scheme) =>
      'A régi rendszerben ($scheme) a betáplált áramot elszámolják azzal '
      'szemben, amit a hálózatból veszel. Így a napenergiás működés kevés '
      'megtakarítást hoz a számládon, amíg a rendszer meg nem szűnik.';
  @override
  String oudeRegelingVraag(String scheme) =>
      'Még a régi rendszerben vagy ($scheme)?';
  @override
  String get oudeRegelingUitleg =>
      'Új rendszerek már nem csatlakozhatnak hozzá. Kapcsold be, ha a rendszered még ebben van: az app ezzel számol.';
  @override
  String get oudeRegelingAlleenGeld =>
      'Bekapcsolva: az app nem ad pénzügyi tanácsot, mert ezzel a rendszerrel a napszak alig változtat a számlán. A napos órák maradnak.';
  @override
  String get land => 'Ország';
  @override
  String get plaats => 'Település';
  @override
  String countryName(Country c) => switch (c) {
        Country.nl => 'Hollandia',
        Country.be => 'Belgium',
        Country.de => 'Németország',
        Country.at => 'Ausztria',
        Country.ch => 'Svájc',
        Country.li => 'Liechtenstein',
        Country.lu => 'Luxemburg',
        Country.gb => 'Egyesült Királyság',
        Country.fr => 'Franciaország',
        Country.dk => 'Dánia',
        Country.world => 'Más ország',
      };

  @override
  String get stap1Titel => 'Hol vannak a paneleid?';
  @override
  String get stap1Uitleg => "Az időjáráshoz és a lakóhelyed áramáraihoz. Nincs cím, nincs GPS: elég egy közeli település.";
  @override
  String get weerdataKort =>
      'Időjárás: DWD (CC BY 4.0), napenergiára a SunMoment számítja át.';
  @override
  String get opbrengstLink => 'Pontos a becslés? Add meg a tegnapi termelést';
  @override
  String get ritmeVraag => 'Milyen gyakran kérsz értesítést?';
  @override
  String ritme(NudgeRhythm r) => switch (r) {
        NudgeRhythm.few => 'Kb. heti 2×',
        NudgeRhythm.some => 'Kb. heti 3×',
        NudgeRhythm.every => 'Minden napos napon',
      };
  @override
  String get ritmeUitleg =>
      'Az app a következő napok közül a legnaposabbat választja. Egy értesítés az összes gépedre vonatkozik.';
  @override
  String get meldingSub => 'A legnaposabb napokon.';
  @override
  String startRond(String tijd) => 'Indulás $tijd körül';
  @override
  String get thuiskomVraag => 'Általában mikor ér haza valaki?';
  @override
  String get thuiskomWisselt => 'Változó';
  @override
  String get thuiskomAnderUur => 'Más időpont…';
  @override
  String get thuiskomUitleg =>
      'Így a mosás még napenergiával elkészül, mire hazaérsz. A szárítógép csak akkor megy, ha valaki otthon van.';
  @override
  String proefNog(int days) => 'Ingyenes próba: még $days nap';
  @override
  String proefEindigtOm(String tijd) =>
      "Ingyenes próba: ma $tijd-kor véget ér";
  @override
  String proefEindigtMorgenOm(String tijd) =>
      "Ingyenes próba: holnap $tijd-kor véget ér";
  @override
  String get proefVoorbijTitel => 'Lejárt az ingyenes próbaidőszakod';
  @override
  String koopKnop(String? price) =>
      price == null ? 'Vásárlás' : 'Vásárlás: $price';
  @override
  String get herstelKnop =>
      // R3-F (review 6, §11.13).
      "Már megvetted? Állítsd vissza a vásárlást.";
  @override
  String get gekocht => 'Megvetted. Köszönjük a támogatást.';
  @override
  String get koopMislukt => 'A vásárlás nem sikerült. Próbáld újra később.';
  @override
  String get koopWacht =>
      'A fizetés még feldolgozás alatt van. Ez eltarthat egy ideig.';
  @override
  String get winkelWeg =>
      'A Play Áruház most nem érhető el. Nyisd meg a Play Áruházat, nézd meg, hogy be vagy-e jelentkezve, aztán próbáld újra.';
  @override
  String get geenAankoop => "Ezen a Google-fiókon nem található vásárlás. Másik fiókkal vásároltál? Válaszd ki azt a fiókot a Play Áruházban, és koppints újra.";
  @override
  String get huisTitel => 'Háztartás';
  @override
  String get huisUitleg =>
      'Kapcsold össze az otthonod telefonjait. Így a heti kártya mindenki napenergiás indításait számolja, és látod, mit indított el már valaki más. Minden titkosítva van; mi nem tudjuk elolvasni.';
  @override
  String get huisStart => 'Kódom megjelenítése';
  @override
  String get huisCodeUitleg =>
      'Küldd el ezt a kódot a másik telefonra, és ott add meg így: Beállítások, majd App, majd Háztartás, majd Van kódom. Senki mással ne oszd meg: aki ismeri a kódot, látja a településedet és a beállításaidat, és módosíthatja, amit megosztotok.';
  @override
  String get huisCodeDelen => 'Kód megosztása';
  @override
  String get huisHebCode => 'Van kódom';
  @override
  String get huisCodeVeld => 'A háztartásod kódja';
  @override
  String get huisCodeFout =>
      'Ez a kód nem jó. Koppints erre: „$huisScan”, és irányítsd a kamerát a másik telefon QR-kódjára. Vagy másold ki a teljes kódot, és koppints erre: „$huisPlakken”.';
  @override
  String get huisCodeEigen =>
      'Ez ennek a telefonnak a saját kódja. Add meg a másik telefon kódját.';
  @override
  String get huisKoppelenMislukt =>
      'Az összekapcsolás nem sikerült. Ellenőrizd az internetkapcsolatot, és próbáld újra.';
  @override
  String get huisGeenCodeOpKlembord =>
      'A vágólapon nincs háztartási kód. Másold ki a teljes kódot, és illeszd be újra.';
  @override
  String get huisBezigBijwerken =>
      'Frissítés…';
  @override
  String get huisPlakken => 'Beillesztés';
  @override
  String get huisKoppelen => 'Összekapcsolás';
  @override
  String get huisWelGekoppeld => 'Összekapcsolva.';
  @override
  String get huisOntkoppelen => 'Leválasztás';
  @override
  String get huisOntkoppelenVraag =>
      'Leválasztod? A többi telefon már nem látja az indításaidat. Ami már megérkezett, megmarad.';
  @override
  String get huisNietGekoppeld => 'Nincs összekapcsolva';
  @override
  String get huisBerichtOnderwerp => 'SunMoment: összekapcsolási kód';
  @override
  String huisGekoppeld(int others) => others == 0
      ? 'Még nincs összekapcsolva. Oszd meg a kódot a másik telefonnal.'
      : 'Összekapcsolva további $others telefonnal';
  @override
  String huisLaatst(String when) => 'Utoljára frissítve: $when';
  @override
  String huisBericht(String code) =>
      'Kapcsold össze a SunMomentedet az enyémmel: Beállítások, majd App, majd Háztartás, majd Van kódom. Ezt a kódot senki mással ne oszd meg.\n\n$code';
  @override
  String zonweekSamen(int runs) =>
      'Együtt: ezen a héten $runs× saját napenergiával';
  @override
  String get widgetProefVoorbij => 'Lejárt a próbaidő · nyisd meg a SunMomentet';
  @override
  String get volledigTitel => 'SunMoment teljes verzió';
  @override
  String get eenmalig => 'Egyszer fizetsz, nincs előfizetés.';
  @override
  String get geenPlaatsGevonden =>
      'Nincs találat. Próbálj egy közeli nagyobb települést.';
  @override
  String get schattingBewolking =>
      'Időjárási forrásunknak itt nincs napsugárzás-mérése. A napsütést a felhőzetből becsüljük, ezért ez kevésbé pontos.';
  @override
  String get aantalPanelen => 'Panelek száma';
  @override
  String get richting => 'Merre néznek a panelek?';
  @override
  List<String> get compass => const [
        'É',
        'ÉK',
        'K',
        'DK',
        'D',
        'DNy',
        'Ny',
        'ÉNy',
      ];
  @override
  List<String> get compassLong => const [
        'Észak',
        'Északkelet',
        'Kelet',
        'Délkelet',
        'Dél',
        'Délnyugat',
        'Nyugat',
        'Északnyugat',
      ];
  @override
  String get tweedeKant => 'Merre néz a másik oldal?';
  @override
  String get meerDakvlakken => 'Több irányba néző panelek';
  @override
  String get meerDakvlakkenUitleg =>
      'Például kelet és nyugat, vagy egy lapos és egy ferde tető.';
  @override
  String dakvlak(int n) => '$n. tetőrész';
  @override
  String get dakvlakToevoegen => 'Rész hozzáadása';
  @override
  String get dakvlakWeghalen => 'Rész törlése';
  @override
  String get weergave => 'Megjelenés';
  @override
  String get themaSysteem => 'Mint a telefonon';
  @override
  String get themaLicht => 'Világos';
  @override
  String get themaDonker => 'Sötét';
  @override
  String get verdelingVraag => 'Hány panel van az egyes oldalakon?';
  @override
  String verdeling(String kant1, int n1, String kant2, int n2) =>
      '$kant1: $n1 panel · $kant2: $n2 panel';
  @override
  String get soortDak => 'Tető típusa';
  @override
  String get dakSchuin => 'Ferde (${approx('35°')})';
  @override
  String get dakPlat => 'Lapos (${approx('12°')})';
  @override
  String get dakSteil => 'Meredek (${approx('45°')})';
  @override
  String get jaarOpbrengst =>
      'Ha kitöltöd, az app pontosabban számol a paneleiddel. Hány kWh-t termeltek tavaly? Az inverter appjában megtalálod.';
  @override
  String get jaarOpbrengstKort => 'Tavalyi termelés (nem kötelező)';
  @override
  String get jaarOpbrengstFout => 'Egész számot adj meg, például 3500.';
  @override
  String get jaarOpbrengstVreemd =>
      'Ez a szám szokatlan ezekhez a panelekhez. Ellenőrizd a nullák számát.';
  @override
  String get batterijVraag => 'Van akkumulátorod a napenergiához?';
  @override
  String get batterijNee => 'Nincs';
  @override
  String get batterijThuis => 'Házi akkumulátor';
  @override
  String get batterijStekker => 'Konnektoros akkumulátor';
  @override
  String get batterijStekkerUitleg => 'Mindkettő van? Akkor válaszd mindkettőt.';
  @override
  String get stap3Titel => 'Mely gépek menjenek napenergiával?';
  @override
  String get timerVraag => 'Milyen időzítője van a mosógépednek?';
  @override
  String get timerVraagVaatwasser => 'Milyen időzítője van a mosogatógépednek?';
  @override
  String get zelfdeTimerVaatwasser =>
      'A mosogatógépnek ugyanolyan időzítője van, mint a mosógépnek';
  @override
  String get timerVraagDroger => 'Milyen időzítője van a szárítógépednek?';
  @override
  String get zelfdeTimerDroger =>
      'A szárítógépnek ugyanolyan időzítője van, mint a mosógépnek';
  @override
  String get eigenApparaatToevoegen => 'Saját gép hozzáadása';
  @override
  String get eigenApparaatAanpassen => 'Saját gép';
  @override
  String get eigenVoorbeelden => 'Gyors választás:';
  @override
  String get eigenNaam => 'Név';
  @override
  String get eigenNaamHint => 'Pl. kenyérsütő';
  @override
  String get eigenVermogen => 'Hány watt? Nézd meg a gép címkéjén.';
  @override
  String get eigenDuur => 'Mennyi ideig megy?';
  @override
  String get eigenPiekDuur => 'Mennyi ideig tart a legtöbbet fogyasztó rész?';
  @override
  String get eigenPiekVraag => 'Mikor fogyaszt a legtöbbet?';
  @override
  String get eigenPiekGelijk => 'Végig nagyjából ugyanannyit';
  @override
  String get eigenPiekBegin => 'Főleg az elején (felfűtés)';
  @override
  String get eigenTimerVraag => 'Milyen időzítője van?';
  @override
  String get eigenWegVraag => 'Mehet akkor is, ha senki sincs otthon?';
  @override
  String get eigenNietVoor =>
      'Nem fűtőtesthez, főzőlaphoz, olajsütőhöz vagy vasalóhoz: ezek nem mehetnek felügyelet nélkül.';
  @override
  String get weghalen => 'Törlés';
  @override
  String get wijzigingenBewaren => 'Megtartod a módosításokat?';
  @override
  String get weggooien => 'Elvetés';
  @override
  String get voorbeeldEbike => 'E-bike akkumulátor';
  @override
  String get voorbeeldOntvochtiger => 'Párátlanító';
  @override
  String watt(int w) =>
      '${w >= 1000 ? '${w ~/ 1000} ${(w % 1000).toString().padLeft(3, '0')}' : w} W';
  @override
  String duurVoluit(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    final hs = '$h\u00A0óra', ms = '$m\u00A0perc';
    if (h == 0) return ms;
    return m == 0 ? hs : '$hs $ms';
  }

  @override
  String duurKort(int minutes) {
    final h = minutes ~/ 60, m = minutes % 60;
    if (h == 0) return '$m perc';
    return m == 0 ? '$h óra' : '$h óra $m perc';
  }

  @override
  String eigenSamenvatting(int watt, int minutes) =>
      '${this.watt(watt)} · ${duurKort(minutes)}';
  @override
  String get timerKlaarOver => 'Kész … óra múlva';
  @override
  String get timerStartOver => 'Indítás … óra múlva';
  @override
  String get timerEindtijd => clockTexts('Befejezési idő (pl. 14:00-ra kész)');
  @override
  String get timerGeen => 'Nincs időzítő';
  @override
  String get timerBereik => 'Legfeljebb mennyi időre állítható az időzítőd?';
  @override
  String get thuisVraag =>
      'Általában van napközben otthon valaki, aki bekapcsolja a gépeket?';
  @override
  String thuisAntwoord(bool someoneHome) => someoneHome
      ? 'Igen: az app minden géphez a nap legnaposabb időpontját választja. '
          'Bekapcsolod magad, vagy használod az időzítőt. A szárítógép '
          'napközben is mehet.'
      : 'Nem: a mosógép és a mosogatógép időzítő-beállítást kap, így '
          'napenergiával mennek, amíg távol vagy. A szárítógép megvárja, hogy '
          'hazaérj: biztonságosabb otthon lenni, amíg megy. Az esti '
          'értesítésből már előző este tudod, hogyan állítsd be az időzítőt.';
  @override
  String get infoStekkerTitel => 'Mi az a konnektoros napelem?';
  @override
  String infoStekker(int watts, {bool general = false}) =>
      'A konnektoros (erkélyes) napelem néhány panel, amelyet te magad dugsz '
      'be a konnektorba. ${general ? 'Hogy hány watt megengedett, az országonként eltér.' : 'Együtt legfeljebb $watts wattot adhatnak le.'}\n\n'
      'Ennél: „$omvormerVraag”, válaszd ki, hány wattot adhat le a készleted. '
      'Van paneled a tetőn is? Akkor ez csak a konnektoros panelekre '
      'vonatkozik, a tetőre nem.';
  @override
  String get infoBatterijTitel => 'Házi vagy konnektoros akkumulátor?';
  @override
  String get infoBatterij =>
      'Házi akkumulátor: nagy akkumulátor (gyakran 5–15 kWh), amelyet '
      'szakember köt be. Napközben a napenergiád nagy részét tárolja.\n\n'
      'Konnektoros akkumulátor: kisebb akkumulátor (gyakran 1–3 kWh), '
      'amelyet te magad dugsz be a konnektorba. Általában legfeljebb '
      '800 wattot ad le. Hogy hány watt megengedett, az országonként eltér.\n\n'
      'Lehet mindkettő. Akkor válaszd mindkettőt.\n\n'
      'Mit jelent ez az appnak? Házi akkumulátorral kevésbé számít az '
      'időzítés: a többletet már az akku tárolja. Ha csak konnektoros '
      'akkumulátorod van, az időzítés még megéri: a mosógép vízmelegítés '
      'közben kb. 2000 wattot vesz fel, sokkal többet, mint amennyit az '
      'akku lead.\n\n'
      'Áramszünet? Az akkumulátor csak akkor látja el az otthonodat, ha tartalékáramú bekötéssel telepítették. Kérdezd meg a telepítőt.';
  @override
  String get infoThuisTitel => 'Miért ez a kérdés?';
  @override
  String get infoThuis =>
      'A válaszod így változtatja meg a tervet:\n\n'
      '• Igen: az app minden géphez a legnaposabb időpontot választja. '
      'Bekapcsolod magad, vagy használod az időzítőt.\n\n'
      '• Nem: a mosógép és a mosogatógép időzítő-beállítást kap, így '
      'napenergiával mennek, amíg távol vagy. A szárítógépet az app csak '
      'olyankorra tervezi, amikor otthon vagy: így biztonságosabb. Az esti '
      'értesítésből már előző este tudod, hogyan állítsd be az időzítőt.\n\n'
      '• Napközben a hűtőd, a routered és más készülékeid is a napelemek áramát használják. '
      'Így kevesebb marad a mosógépnek. '
      'Ha valaki otthon van, ez a fogyasztás nagyobb: az app nagyjából 400\u00A0wattal számol, egyébként 250\u00A0wattal. '
      'Ezért az app ilyenkor kicsit óvatosabban tervez.';
  @override
  String get auto2Vraag => "Otthon egy második elektromos autót is töltesz?";
  @override
  String get auto2ThuisVraag => "Mikor van otthon napközben a második autó?";
  @override
  String get auto2Uitleg =>
      "A második autó azt a napot kapja, ami az első töltése mellett megmarad. Az olcsó órák és az értesítés az első autóé maradnak.";
  @override
  String auto2Advies(String from, String to, int amps, String kwh) =>
      'Második autó: állítsd a töltőáramot $amps\u00A0A-re, $from és $to között. Kb. $kwh\u00A0kWh a tetődről.';
  @override
  String qAuto2NietThuis(String from, String to, int amps) =>
      "Második autó: mégis otthon áll? Akkor $from és $to között, $amps\u00A0A-rel.";
  @override
  String auto2Niet({required bool today}) => today
      ? "Második autó: ma az első autó után túl kevés nap marad."
      : "Második autó: holnap az első autó után túl kevés nap marad.";
  @override
  String autoAdvies(String from, String to, int amps, String kwh) =>
      'Autó: állítsd a töltőt vagy az autó appját $amps A-re (töltőáram), $from és $to között. Kb. $kwh kWh a tetődről.';
  @override
  String autoBoilerTitel({required bool car, required bool boiler}) =>
      car && boiler ? 'Autó és bojler' : (car ? 'Elektromos autó' : 'Bojler');
  @override
  String get autoNiet =>
      'Autó: ma már nem marad elég napsütés. Tölts, amikor neked jó.';
  @override
  String get autoVoorbij =>
      'Autó: a mai napsütésnek vége. Tölts, amikor neked jó.';
  @override
  String get boilerVoet =>
      "Télen kevés a meleg víz? Állíts be egy második blokkot éjszakára. Ne állítsd a bojlert 60 °C alá.";
  @override
  String get autoVraag => 'Töltesz otthon elektromos autót?';
  @override
  String get autoGeen => 'Nem';
  @override
  String get auto1Fase => "Igen, egy fázison (1\u00A0fázis)";
  @override
  String get auto3Fasen => "Igen, három fázison (3\u00A0fázis)";
  @override
  String get ampVraag =>
      "Fázisonként hány amperrel töltődik az autód? Az autó és a töltő közül a kisebbet válaszd.";
  @override
  String get boilerVraag =>
      'Van időkapcsolós bojlered, vagy melegvíz-tárolós hőszivattyúd?';
  @override
  String get boilerGeen =>
      "Nincs, vagy nem tudom";
  @override
  String get boilerElektrisch => 'Villanybojler';
  @override
  String get boilerZonne =>
      // Review: a solar water heater that an electric element tops up.
      'Napkollektoros bojler elektromos fűtőbetéttel';
  @override
  String get boilerWarmtepomp =>
      // R3-C (review 6, §8.5): a heat pump with its own hot-water program.
      "Hőszivattyú (meleg víz) saját időprogrammal";
  @override
  String get ja => 'Igen';
  @override
  String get nee => 'Nem';
  @override
  String get meldingKnop => 'Kérek értesítést napos napokon';
  @override
  String get zonderMelding => 'Mutasd a tervemet';
  @override
  String get verder => 'Tovább';
  @override
  String get terug => 'Vissza';
  @override
  String get klaar => 'Kész';

  @override
  String get instellingen => 'Beállítások';
  @override
  String get meldingen => 'Értesítések';
  @override
  String get ochtendmelding => 'Reggeli értesítés';
  @override
  String get tijdOchtendmelding => 'A reggeli értesítés ideje';
  @override
  String get tijdAvondmelding => 'Az esti értesítés ideje';
  @override
  String get tijdAvondmeldingUitleg => clockTexts('Legkorábban 16:00 lehet. Az értesítés éjfélkor eltűnik; a terv utána az appban van.');
  @override
  String get avondmelding => 'Esti értesítés: terv holnapra';
  @override
  String get privacyBronnen => 'Adatvédelem és források';
  @override
  String get privacyTekst =>
      'Nem kell fiók. Az app nem küld nekünk rólad olyan adatot, amelyet el tudnánk olvasni. Csak azt a visszajelzést tudjuk elolvasni, amelyet te magad küldesz.\n\nAz időjárás-előrejelzést maga a telefonod kéri le (meteorológiai szolgálatok, például a német DWD adatai). Az előrejelzés a saját helyedre szól, és az app összekapcsolja a saját napelemeiddel, a tetőddel és a készülékeiddel. Minden országban az app először a Bunny.net-nél (európai cég) tárolt saját időjárási fájljainkat kérdezi. Hogy a helyed titokban maradjon, a telefonod onnan egy nagy terület időjárását tölti le. Ebből a telefon maga választja ki a saját helyed előrejelzését, egy kb. 10\u00A0km-es négyzetet. Így senki nem tudja meg, hol laksz, és az előrejelzés mégis helyi. Ha az időjárási fájljaink nem válaszolnak, egy androidos telefon a Bright Skyt kérdezi. Ilyenkor az app a helyedet küldi el, kb. 10\u00A0km-es területre kerekítve. Mint minden internetes kérésnél, a megkérdezett időjárás-szolgáltatás látja az IP-címedet.\n\niPhone-on és iPaden az app csak a saját időjárási fájljainkból kéri le az időjárást a Bunny.net-nél, minden országban.\n\nÖsszekapcsolás nélkül minden beállításod a telefonodon marad. Ha összekapcsolod a háztartásodat, a saját indításaid titkosítva mennek át a Bunny.net-nél futó kis szkriptünkön; mi nem tudjuk elolvasni őket. Ha összekapcsolod a háztartásodat, titkosítva az otthonod beállításai is mennek (például a helyed, a tetőd, a készülékeid és a szerződésed), hogy egy háztartástag egy gombbal átvehesse őket. Mi nem tudjuk elolvasni őket. Az is átmegy, melyik készüléket jelölted ma „Már kész”-nek. Ez soha nem számít megtakarításnak.\n\nDinamikus szerződéssel a telefonod a Bunny.net-ről az árzónád árfájlját is letölti. Ausztráliában (Nyugat-Ausztrália és az Északi terület kivételével) ez a NEM-régiód fájlja. Ha Dániában kiválasztod a hálózati elosztódat, annak tarifafájlját is letölti. A településedet az app nem küldi el. Minden kérésnél, Androidon is, a szolgáltatás látja az IP-címedet, mint bármely weboldalnál.';
  @override
  String get privacyTekstKoppelen =>
      "Ha mérőt, invertert vagy akkumulátort csatlakoztatsz, a telefonod csak akkor olvassa ki, amikor az app nyitva van: többnyire közvetlenül a saját wifidben, néhány márkánál a gyártó szolgáltatásán keresztül, egy kulccsal, amelyet ott magad hozol létre. Ez a kulcs csak ahhoz a gyártóhoz megy, hozzánk nem. Ha a háztartásodat is összekapcsolod, az eszköz címe (kulcs nélkül) és mért értékei titkosítva mennek velük.";
  @override
  String get privacyVerklaring => 'Teljes adatvédelmi nyilatkozat';
  @override
  String get ossLicenties => 'Nyílt forráskódú licencek';
  @override
  String get weerdataLicentie => 'Időjárási adatok licence (CC BY 4.0)';
  @override
  String get meldingenGeweigerd =>
      'A SunMoment értesítései ki vannak kapcsolva. Kapcsold be őket az app beállításaiban.';

  @override
  String klaarRond(String tijd) => '$tijd körül kész, amikor hazaérsz';

  @override
  String get gedaan => 'Bekapcsolva';
  @override
  String get widgetMeerApparaten => 'További készülékek';
  @override
  String mijlpaal(int n) =>
      'Mérföldkő: ${_az(n)} $n. indításod saját napenergiával.';
  @override
  String zonweek(int n) => n == 0
      ? 'Ezen a héten még nincs indítás saját napenergiával'
      : 'Ezen a héten $n× saját napenergiával';
  @override
  String get huisVol =>
      'Ez a háztartás megtelt: 8 telefon fér bele. A le nem választott régi telefonok még 90 napig beszámítanak. Nem akarsz várni? Koppints erre: „$huisNieuweCode”, és küldd el az új kódot a többieknek.';
  // free1 (kFreeOnRequest)
  @override
  String get gratisVragenKnop =>
      "Most nem tudod kifizetni? Használd ingyen a SunMomentet.";
  @override
  String get gratisVragenTitel =>
      "A SunMoment ingyenes használata";
  @override
  String get gratisVragenUitleg =>
      "Mindenki megérdemli, hogy okosan használja a saját napenergiáját vagy az olcsó órákat, akkor is, ha épp szűkös a pénz. Minden saját napelemes kWh-t, amit magad használsz el, nem kell a hálózatból venned. Ezért a SunMomentet ingyen is használhatod. Mindent megkapsz ezen a telefonon, kérdések nélkül.";
  @override
  String get gratisVragenUitleg2 =>
      "Később jobban mennek a dolgok? Akkor bármikor megveheted vagy adhatsz borravalót ($instellingen → $volledigTitel). Így azoknak is segítesz, akik nem tudják megfizetni.";
  @override
  String get gratisVragenJa =>
      "Ingyenes használat";
  @override
  String get gratisGekozen =>
      "Ingyen használod a SunMomentet. Örülünk, hogy velünk vagy.";
  @override
  String get gratisGekozenKort =>
      "Ingyen használod a SunMomentet.";
  @override
  String get tochKopen =>
      "Mégis megveszem";
  // Owner, 19 Dec 2026 (free_ask_card.dart): once a month to whoever
  // chose free use and uses the app.
  @override
  String get gratisVraagKop =>
      "Most meg tudod venni a SunMomentet?";
  @override
  String get gratisVraagTekst =>
      "Már egy ideje ingyen használod a SunMomentet. Most ki tudod fizetni? Egy vásárlással segíted az appot, és azokat is, akik nem tudnak fizetni. Ingyen folytatni is rendben van; akkor semmi sem változik.";
  @override
  String get gratisDoorgaan =>
      "Folytatás ingyen";
  @override
  String get nietMeerVragen =>
      "Ne kérdezd többet";
  // end free1
  // KNMI (kKnmiForecastNl)
  @override
  String get weerKortKnmi => "Időjárás: KNMI";
  @override
  String get weerKortKnmiDwd =>
      "Időjárás: KNMI és Német Meteorológiai Szolgálat (DWD)";
  @override
  String get knmiBron => "Forrás: KNMI, CC BY 4.0, módosítva";
  @override
  String bronBewerkt(String bron) =>
      "Forrás: $bron, módosítva";
  @override
  String weerKortVan(String namen) => 'Időjárás: $namen';
  @override
  String get dmiBron => "Forrás: DMI, CC BY 4.0, módosítva";
  @override
  String get ecmwfBron =>
      'Ez a szolgáltatás az European Centre for Medium-Range Weather Forecasts (ECMWF) adatain és termékein alapul. Forrás: www.ecmwf.int, CC BY 4.0 licenc, a SunMoment módosította. Az ECMWF nem felel az adatok hibáiért vagy hiányaiért, az elérhetőségükért, sem a használatukból eredő károkért.';
  @override
  String get noaaBron => "Forrás: NOAA (HRRR), módosítva";
  // c5pkg8 (concurrentie p10)
  @override
  String get koppelKiesJeMerk =>
      "Válaszd ki a márkádat";
  @override
  String get koppelMerkNietInProef =>
      "Ez a márka nincs benne ebben a próbában. Az app nem olvassa ki. Itt leválaszthatod.";
  @override
  String get koppelMerkTijdelijkUit =>
      "A SunMoment távolról ideiglenesen kikapcsolta ezt a márkát. Az app most nem olvassa ezt az eszközt. Amint a márka újra be van kapcsolva, magától folytatódik; nem kell semmit tenned.";
  @override
  String get koppelNieuwereVersie =>
      "Ezek a kapcsolatok az app egy újabb verziójából származnak. Frissítsd az appot, hogy módosíthasd őket.";
  @override
  String get koppelModbusWaarschuwing =>
      "Olvasd el, mielőtt bekapcsolod a Modbust. A Modbusnak nincs jelszava. Ha be van kapcsolva, az otthoni hálózatod bármely eszköze, egy vendégé vagy egy fertőzött eszköz is, kiolvashatja az invertered, és sok modellnél a beállításait is megváltoztathatja. Válaszd a „csak olvasás” lehetőséget, ha az eszközödön van ilyen. Ne nyiss a routereden portot ehhez az eszközhöz. Ha egy töltő vagy energiamenedzser már használja a Modbust, előbb kérdezd meg a telepítődet. Kapcsold ki újra a Modbust, ha már nem használod a kapcsolatot: a leválasztás a SunMomentben ezt nem teszi meg. Bizonytalan vagy? Hagyd kikapcsolva; az app kapcsolat nélkül is működik.";
  @override
  String get koppelModbusZelfAan =>
      "Magam kapcsolom be";
  @override
  String get koppelModbusUit =>
      "Kapcsold ki újra a Modbust az eszközödön, ha már nem használod.";
  @override
  String get koppelTesterMededeling =>
      "Egy próbaverziót tesztelsz. Ezt a márkát még nem tesztelték valódi eszközön. Az app csak mért értékeket olvas, és nem küld beállításokat. Ha valamit be kell kapcsolnod az eszközödön, előbb olvasd el a figyelmeztetést annál a lépésnél, és a teszt után kapcsold ki újra, ha nem akarod megtartani. Soha ne kapcsolj ki jelszót ehhez a teszthez. Ha valami elromlik, vagy bizonytalan vagy: állj le, és írj nekünk e-mailt. A részvétel ingyenes és önkéntes; bármikor abbahagyhatod.";
  @override
  String get koppelVerslagUitleg =>
      "A „Tesztjelentés küldése” gombbal ezt küldöd a Gala Appsnak: márka, modell, firmware, port és kerekített mért értékek. Sem IP-cím, sem sorozatszám nincs benne. Látjuk azt a nevet és e-mail-címet vagy számot is, amelyről küldöd. Arra használjuk, hogy javítsuk a kapcsolódást, és rögzítsük, hogy egy márka működik valódi eszközön. Az üzenetedet legkésőbb 12 hónap után töröljük; a jelentést a neved és a címed nélkül megőrizzük. A küldés önkéntes; a küldéssel hozzájárulsz. Visszavonás vagy törlés: írj nekünk e-mailt.";
  // end c5pkg8
  // c5pkg7 (concurrentie p6)
  @override
  String get timerMerkKop =>
      "Hogy hívja ezt a márkád?";
  @override
  String get timerMerkIntro =>
      "Használati útmutatókból, amelyeket elolvastunk. Koppints a márkádra.";
  @override
  String timerMerkNaam(String naam) =>
      "Az útmutatóban így hívják: „$naam”.";
  @override
  String timerMerkKies(String keuze) =>
      "Az appban ezt válaszd: „$keuze”.";
  @override
  String get timerMerkStapHalf =>
      "Ez a gép félórás lépésekben állítható.";
  @override
  String get timerMerkStapUur =>
      "Ez a gép egyórás lépésekben állítható.";
  @override
  String timerMerkMax(String uren) =>
      "Előre legfeljebb ennyire állítható: $uren.";
  @override
  String timerMerkMin(String uren) =>
      "A legrövidebb idő $uren.";
  @override
  String get timerMerkBron =>
      "Ez a márka használati útmutatójából vagy súgóoldaláról származik. Egy másik modell másképp működhet. Ilyenkor nézd meg a gép használati útmutatóját.";
  @override
  String get timerHulpMerkNiet =>
      "Nincs itt a márkád? Minden márka másképp hívja. Nézd meg a gép használati útmutatóját.";
  // end c5pkg7
  // c5pkg6 (concurrentie p3)
  @override
  String get thuisAlleenTitel =>
      "Csak ha valaki otthon van";
  @override
  String get thuisAlleenUit =>
      "Időzítővel akkor is mehet, ha nem vagy otthon.";
  @override
  String get thuisAlleenAan =>
      "Ekkor csak akkor tervezzük be, ha valaki otthon van. Azon a napon, amikor nem vagy otthon, megvárja, amíg hazaérsz.";
  @override
  String voorVertrek(String name, int pct, int later) =>
      "$name: kapcsold be közvetlenül indulás előtt. Nap: ${approxPercent(pct)} (hazaérkezés után ${approxPercent(later)}). Csak akkor, ha ez ennél a gépnél biztonságos.";
  @override
  String zodraThuis(String name) =>
      "$name: kapcsold be, amint hazaérsz. Minden órával később kevesebb a nap.";
  @override
  String get avondMaaktNietUit =>
      "Mire hazaérsz, a nap már majdnem eltűnt. Akkor már mindegy, mikor kapcsolsz be valamit.";
  @override
  String get eerderWegHint =>
      "Korábban indulsz? Akkor kérd korábbra az értesítést.";
  @override
  String nietThuisOpDag(String names, {required bool isToday}) => isToday
      ? "$names: ma napközben senki sincs otthon."
      : "$names: holnap napközben senki sem lesz otthon.";
  @override
  String thuisMetZon(int weekday, {required bool isTomorrow}) => isTomorrow
      ? "Holnap valaki otthon lesz, és napsütés várható."
      : "${const ['Hétfőn', 'Kedden', 'Szerdán', 'Csütörtökön', 'Pénteken', 'Szombaton', 'Vasárnap'][weekday - 1]} valaki otthon lesz, és napsütés várható.";
  @override
  String weekroosterThuisOp(String tegel, int weekday) =>
      "„$tegel” szerint ${const ['hétfőnként', 'keddenként', 'szerdánként', 'csütörtökönként', 'péntekenként', 'szombatonként', 'vasárnaponként'][weekday - 1]} napközben valaki otthon van.";
  @override
  String weekendHint(String tegel, {required bool droger}) => droger
      ? "Hétvégén otthon vagy? Állítsd be itt: „$tegel”. Akkor ezeken a napokon a szárítógépet is betervezzük."
      : "Hétvégén otthon vagy? Állítsd be itt: „$tegel”. Akkor ezeken a napokon azt is betervezzük, ami arra vár, hogy valaki otthon legyen.";
  @override
  String get weekendInstellen => "Hétvége beállítása";
  // end c5pkg6
  // c5pkg5 (concurrentie p7)
  @override
  String accuStekkerVolRond(String tijd) =>
      "A konnektoros akkud $tijd körül megtelik. Amit utána bekapcsolsz, olyan napenergiával megy, ami különben a hálózatba menne.";
  @override
  String accuStekkerAanname(String? kw) =>
      "Az app választotta: a konnektoros akkud ${kw == null ? '' : 'legfeljebb $kw kW-tal töltődik és ad le, és '}áramot ad a házadnak, amikor kell. Mindig ugyanannyit ad? Akkor a megtelés utáni pillanat még fontosabb.";
  @override
  String get accuStekkerGrootteVraag =>
      "Mekkora a konnektoros akkud?";
  @override
  String get accuStekkerZonderGrootte =>
      "Méret nélkül az app nem tudja megmondani, mikor telik meg. A méretet az akku appjában vagy kézikönyvében találod.";
  @override
  String get accuStekkerHint =>
      "Add meg a méretet, és az app megmondja, mikor telik meg.";
  @override
  String stekkerNietGerekend(String waar) =>
      "A konnektoros akkud nélkül számolva. Ezért itt nincs összeg. Add meg a méretét itt: $waar.";
  @override
  String accuStekkerBesparing(String van, String tot) =>
      "Konnektoros akkuval az számít megtakarításnak, amennyivel kevesebbet vesz a házad a hálózatból, mint ha az indítás egy szokásos időpontban lenne (kezdés $van és $tot között). Az app ezt félórás szakaszokra számolja ki, az akkuddal együtt.";
  // c5pkg4 (concurrentie p5, p1)
  @override
  String get uurZonWintNl =>
      "Napos napokon a saját napenergiád és az olcsó órák többnyire ugyanarra az időre esnek: dél körülre. Ilyenkor ez a terv dinamikus szerződésnél is segít.";
  @override
  String voorproefGeld(String money) =>
      "A te tarifáddal ez évente ${approx(money)} értékű.";
  @override
  String voorproefGeldVanaf(String money, int year) =>
      "A te tarifáddal ez $year elejétől évente ${approx(money)} értékű.";
  @override
  String get voorproefZonderKosten =>
      "Fizetsz visszatáplálási költséget? Add meg, és az app beszámítja.";
  // end c5pkg4
  // c5pkg3 (concurrentie p4)
  @override
  String margeEigenDagen(int pct, int dagen) =>
      '5 napból 4 napon a paneleid legfeljebb ${percent(pct)}-kal termeltek többet vagy kevesebbet a vártnál. Ez $dagen általad megadott napból látszik.';
  // end c5pkg3
  // c5pkg2 (concurrentie p2)
  @override
  String grootVraag({required bool boiler, bool panels = true}) => boiler && !panels
      ? 'Töltesz otthon elektromos autót, vagy van bojlered? Ezek sok áramot használnak. Az app ezekhez is megmondja a legolcsóbb órákat.'
      : boiler
      ? 'Töltesz otthon elektromos autót, vagy van bojlered? Ezek sok áramot használnak. Az app ezeket is a napodhoz igazítva tervezi.'
      : 'Töltesz otthon elektromos autót? Az app azt is megmondja, mikor a legolcsóbb tölteni.';
  @override
  String get grootTijdschakelaar =>
      'Az időt egyszer állítod be. Ez a következő hetekre jó.';
  @override
  String kanAltijdBij(String group) =>
      'Bármikor módosíthatod itt: $instellingen → $group.';
  @override
  String autoOchtend(String from, String to, int amps) =>
      'Autó: $from és $to között tölthetsz, $amps\u00A0A-rel.';
  // end c5pkg2
  // u4texts (update 4, a50 #36)
  @override
  String get vandaagLaden => 'A napod betöltése…';
  // u4infra (update 4, a50 #43): the typical day's way to try again,
  // and settings that cannot be read.
  @override
  String get trekOmlaag =>
      "Húzd le a képernyőt, és próbáld újra.";
  @override
  String get verouderdOnlineVervolg =>
      "Nem kell tenned semmit: az új előrejelzés magától megérkezik. Addig a terv kevésbé biztos.";
  @override
  String get instellingenOnleesbaarTitel =>
      "A beállításaid nem olvashatók";
  @override
  String get instellingenOnleesbaarTekst =>
      "Az app most nem tudja beolvasni a beállításaidat. Próbáld újra. Nem sikerül? Akkor állítsd be újra az appot. Küldhetsz nekünk jelentést is.";
  @override
  String get opnieuwInstellen =>
      "Beállítás újra";
  // end u4infra
  // u4settings (update 4, a50 #25 #27)
  @override
  String get plaatsCorsica =>
      'Korzika még nincs benne. Ott a hálózatba visszatáplált áramra más szabályok vonatkoznak, mint Franciaország szárazföldi részén.';
  @override
  String get tariefBandUitleg =>
      'Az app a fenti olcsó órákra megadott árral számolja a megtakarításodat, nem ezzel az árral.';
  @override
  String get tariefBandLeeg =>
      'Add meg fent az olcsó és a drága órák árát.';
  @override
  String get tariefUurUitleg =>
      'Amennyit átlagosan fizetsz egy kWh-ért, adóval és áfával együtt. Tehát nem csak azt, ami a tőzsdei ár fölé jön.';
  // u4money (update 4, a50 #23 #24)
  @override
  String gesaldeerdTelt(int jaar, {required bool kosten}) => kosten
      ? "$jaar végéig még szaldós elszámolásod volt. Amit akkor tettél, az csak a visszatáplálási költségnél számít."
      : "$jaar végéig még szaldós elszámolásod volt. Amit akkor tettél, az pénzben nem számít.";
  @override
  String get koopPuntAuto => "Autótöltés az olcsó órákban";
  @override
  String get koopPuntKlein => "Mikor elég a napelemes áramod töltésre és kis készülékekre";
  @override
  String get proefNietGestartKort => "Az ingyenes próba még nem indult el";
  @override
  String get proefWachtGoedkeuring =>
      "Az ingyenes próba még jóváhagyásra vár. Ez egy gyerek fiókja? Akkor előbb egy szülőnek kell jóváhagynia a saját eszközén. Nem fizetsz érte semmit.";
  // end u4money
  // u4price (update 4, a50 #19 #28)
  @override
  String prijsNegatiefKaal(String van, String tot, {required bool isToday}) =>
      "A tőzsdei ár ${isToday ? "ma" : "holnap"} $van és $tot között nulla alatt van. Mégis egy másik időpont olcsóbb, mert ezekben az órákban magasabbak a hálózati díjak.";
  @override
  String prijsNegatiefNuKaal(String tot) =>
      "A tőzsdei ár most nulla alatt van, $tot-ig. Mégis egy másik időpont olcsóbb, mert ezekben az órákban magasabbak a hálózati díjak.";
  @override
  String deNegatief(String uren, {required bool isToday}) =>
      "Németországban a tőzsdei ár ${isToday ? "ma" : "holnap"} $uren nulla alatt van.";
  @override
  String get deMeestalNl => "Hollandiában ilyenkor többnyire szintén így van.";
  @override
  String get deMeestalBe => "Belgiumban ilyenkor többnyire szintén így van.";
  @override
  String get deAdviesDynamisch =>
      "Dinamikus szerződéssel ilyenkor jobb nem betáplálni. Ha kell, kapcsold ki az invertert az inverter appjában. Ezekben az órákban járasd a nagy készülékeket.";
  @override
  String get deAdviesVast =>
      "Fix árral vagy szaldós elszámolással nem kell semmit tenned. Egyszerűen használd a saját napenergiádat.";
  @override
  String deGoedkoopst(String uren) =>
      "A német ár szerint a három legolcsóbb óra: $uren. Többnyire nálad is ezek a legolcsóbbak.";
  @override
  String get deBron =>
      "A német tőzsdei ár alapján, nem a saját árad. Forrás: Energinet (energidataservice.dk).";
  @override
  String get deBronEigen =>
      "Forrás: német tőzsdei ár, Energinet (energidataservice.dk).";
  @override
  String get deKanOokAt =>
      "Ausztriában ilyenkor a tőzsdei ár szintén nulla alá eshet.";
  @override
  String get deKanOokCh =>
      "Svájcban ilyenkor a tőzsdei ár szintén nulla alá eshet.";
  @override
  String get deKanOokCz =>
      "Csehországban ilyenkor a tőzsdei ár szintén nulla alá eshet.";
  @override
  String get de51Nieuw =>
      "Az újabb rendszerek ezekben az órákban lehet, hogy nem kapnak díjat a hálózatba táplált áramért. Használd vagy tárold ilyenkor a saját napenergiádat.";
  @override
  String get de51Mogelijk =>
      "A rendszered 2025. február 25-én vagy később indult? Akkor ezekben az órákban lehet, hogy nem kapsz díjat a hálózatba táplált áramért. Használd vagy tárold ilyenkor a saját napenergiádat.";
  @override
  String get deNieuwVraag =>
      "A rendszer 2025. február 25-én vagy később indult";
  @override
  String get deNieuwUitleg =>
      "Akkor a nulla alatti tőzsdei árú órákban lehet, hogy nem kapsz díjat a hálózatba táplált áramért.";
  @override
  String de60Voorstel(String watt) =>
      "Javaslat: a teljesítmény 60%-a, $watt. Az okosmérő nélküli új rendszerek gyakran nem táplálhatnak be többet. Módosítsd, ha nálad másképp van.";
  @override
  String get deVanaf2027Vraag =>
      "A rendszer 2027. január 1-jén vagy később indult";
  @override
  String get deVanaf2027Uitleg =>
      "Ilyenkor gyakran legfeljebb a teljesítmény 50%-a táplálható be 60% helyett.";
  @override
  String de50Voorstel(String watt) =>
      "Javaslat: a teljesítmény 50%-a, $watt. A 2027-től induló rendszerek gyakran nem táplálhatnak be többet, amíg nincs vezérlődobozos okosmérő. Módosítsd, ha nálad másképp van.";
  @override
  String de50VoorstelGroot(String watt) =>
      "Javaslat: a teljesítmény 50%-a, $watt. A 2027-től induló, legalább 20\u00A0kWp-s rendszerek gyakran okosmérővel sem táplálhatnak be többet. Módosítsd, ha nálad másképp van.";
  @override
  String get netUrenTitel =>
      "Olcsó hálózati órák (§ 14a, 3. modul)";
  @override
  String get netUrenUitleg =>
      "Van a hálózati elosztódnál időben változó hálózati díjad a hőszivattyúra, töltőre vagy házi akkumulátorra? Válaszd ki a hálózati elosztódat. Ha nincs a listában, add meg az olcsó órákat a díjtáblázatából.";
  @override
  String get netUrenOpRekening =>
      'A villanyszámládon a „Netzbetreiber” szónál találod. Ez más cég is lehet, mint az áramszolgáltatód.';
  @override
  String get netUrenZoek =>
      'Keresés név vagy hely szerint';
  @override
  String get netUrenOmgeving =>
      'A környékeden';
  @override
  String get netUrenAlle =>
      'Az összes hálózati elosztó';
  @override
  String netUrenVanafDag(String datum) =>
      "$datum: ettől a naptól a hálózati díjad a napszaktól függ. Az app akkor az olcsóbb órákra tervez.";
  @override
  String get netUrenZelf =>
      'Ennek a cégnek az órái nincsenek az appban. Add meg őket a díjtáblázatból.';
  @override
  String get netUrenToevoegen =>
      "Órák hozzáadása";
  @override
  String get netUrenGeen =>
      "Nincs megadva";
  @override
  String get deAdviesEigenApp =>
      "Nézd meg a saját árazó appodat; ha ott negatív az ár, jobb nem betáplálni.";
  @override
  String get gbMeterOpGmt => 'A mérőm egész évben GMT szerint jár';
  @override
  String get gbWintertijdUren =>
      "Egyes mérők egész évben téli időn (GMT) maradnak. Ilyenkor nyáron az olcsó óráid az órán egy órával később kezdődnek. Nézd meg a számládon, vagy kérdezd meg a szolgáltatódat.";
  // u4plan (update 4, #16 #17 #18)
  @override
  String accuTeTraag(String tijd) =>
      "Az akkud lassabban töltődik, mint amennyit a nap ad. Kb. $tijd után a napenergiád egy része már a hálózatba megy: ez jó pillanat a gépeidnek.";
  @override
  String get warmtepompBoilerSeizoen =>
      "Meleg víz: ezekben a hetekben túl kevés a napsütés. Hagyd, hogy a hőszivattyú a saját programját kövesse.";
  @override
  String get warmtepompBoilerVoet =>
      "Van a hőszivattyúdnak olyan programja, amely néha extra forróra melegíti a vizet (a legionella baktérium ellen)? Hagyd bekapcsolva.";
  @override
  String get boilerBalkonDal =>
      "Bojler: az erkélyes napelemed túl kicsi a bojlerhez. Hagyd az olcsó óráidban fűteni.";
  @override
  String get boilerBalkonEenPrijs =>
      "Bojler: az erkélyes napelemed túl kicsi a bojlerhez. Az időpont nem változtat a számládon.";
  @override
  String get boilerBalkonNacht =>
      "Bojler: az erkélyes napelemed túl kicsi a bojlerhez. Hagyd éjjel fűteni.";
  @override
  String get uurEenheid => 'óra';
  @override
  String get ogMeldingSchatting =>
      "Ez csak becslés: az app nem tudja, mennyire van tele az akkud. Nézd meg, mennyire van tele, és írd be az appba ($vandaag → $ogStandKnop).";
  @override
  String ogOverApparaten(String kwh, {required bool isToday}) => isToday
      ? 'Ma marad: ${approxKwh(kwh)} a nagy gépekre.'
      : 'Holnap marad: ${approxKwh(kwh)} a nagy gépekre.';
  // end u4plan
  // u4msg (update 4, a50 #12)
  @override
  String get bewaarDeWasOffGrid =>
      'Ha nem várhat: figyeld az akkumulátort.';
  @override
  String get widgetTijdMaaktNietUitMorgen =>
      'Holnap mindegy, mikor';
  // u4today (update 4, a50 #7): the battery line on the Morgen tab.
  @override
  String get accuBijnaGeenZonMorgen =>
      "Az akkud holnap alig kap napfényt.";
  // u4onboard agent (update 4: the contract step, hourly prices).
  @override
  String get contractHintUur =>
      "A szerződésedben az áll, hogy „dinamikus”, vagy a szolgáltatód appja óránként vagy negyedóránként mutat árat? Akkor válaszd ezt: „$contractUur”.";
  @override
  String get contractUurWel =>
      "Az app minden nap letölti a környéked óránkénti árait, és megmondja, mikor működnek a készülékeid a legolcsóbban.";
  // end u4onboard
  // u3today agent (update 3: the phone's clock is wrong).
  @override
  String get telefoonKlokFout =>
      "A telefonod órája rosszul jár. A telefon beállításaiban állítsd az időt automatikusra, és az app időpontjai helyesek lesznek.";
  // u3msg agent (update 3: missed evening messages, the off-grid warning
  // switch while messages are off, D83 clock-change hint).
  @override
  String meldingAvondGemist(int n) =>
      'Az esti értesítés az elmúlt napokban $n alkalommal nem jött meg. A telefon gyakran leállítja az appot, hogy kímélje az akkumulátort.';
  @override
  String get ogWaarschuwAlsMeldingenAan =>
      'Akkor működik, ha az értesítések be vannak kapcsolva ($grpMeldingenThuis).';
  @override
  String tijdNaKlokwissel(String tijd, String oud) =>
      '$tijd (még nem állt át a gép órája? Akkor $oud)';
  // end u3msg
  // u2a11y agent (update 2, low of dim 89; logica-audit-100-2026-11-21.md).
  @override
  String infoOver(String onderwerp) => 'Magyarázat: $onderwerp';
  // u2settings agent (update 2, D89, low of dims 6/68; logica-audit-100-2026-11-21.md).
  @override
  String get jaarOpbrengstAnderePlek =>
      "Ez a szám a korábbi lakóhelyedhez tartozik, itt nem számít bele. Ha tudod, mennyit termeltek itt a paneleid egy év alatt, írd be.";
  @override
  String get wegVervangVraag =>
      "Ezt az utat már megtervezted. Lecseréled az újra?";
  // u2today agent (update 2, D27, D43, low dim 57; logica-audit-100-2026-11-21.md).
  @override
  String get planNietGemaakt =>
      "A tervet most nem sikerült elkészíteni. Nem az internetkapcsolattal van a gond. Próbáld újra.";
  @override
  String get autoNietMorgen =>
      "Autó: holnap nem lesz elég napsütés a töltéshez. Tölts, amikor neked jó.";
  @override
  String accuRegelMorgen(String kwh, {String? tot, bool ochtend = false}) =>
      "Az akkud: holnap este ${approxKwh(kwh)}${ochtend ? ', reggelig elég' : tot == null ? '' : ', kb. $tot-ig elég'}";
  @override
  String accuRijMorgen(String name, String tijd) =>
      "$name: holnap este az akkuból, $tijd után";
  // u2price agent (update 2, D1, D52, D53).
  @override
  String get heleDagGoedkoopMorgen =>
      'Holnap egész nap az alacsonyabb díjad érvényes. Mindegy, mikor.';
  @override
  String get frSeizoenUren =>
      'Franciaországban az olcsó óráid nyáron és télen eltérhetnek. Nézd meg őket a számládon, amikor évszakot vált a díjszabás (április 1. és november 1.).';
  @override
  String get landVraagPerioden =>
      'Más kWh-ár szerepel a számládon P1-re, P2-re és P3-ra?';
  // u2widget agent (update 2, D11).
  @override
  String vandaagTijd(String tijd) => 'ma $tijd';
  // u1taal agent (update 1, T1).
  @override
  String get tariefTweeTijden => "Kétzónás tarifa";
  @override
  String get tariefTijdvakken => "Napszakos tarifa";
  @override
  String get tariefNachtLaag => "Nagyon olcsó éjszakai tarifa";
  @override
  String get tariefMiddag => "Olcsó déli órák";
  @override
  String get tariefNetUren => "Hálózati díj napszak szerint";
  @override
  String get salderenNaam => "szaldós elszámolás";
  // u1house agent (update 1, dims 17-21, 26).
  @override
  String get codeInwisselen => 'Kód beváltása';
  @override
  String get huisTeGroot =>
      'Túl sok a megosztandó adat. A háztartásod többi tagja most nem látja ennek a telefonnak az új indításait. Próbáld újra később.';
  // u1money agent (update 1, dims 4, 5, 23, 28; logica-audit-30-2026-11-20.md).
  @override
  String accuWhyStandOm(String tijd, String kwh) =>
      "$tijd-kor megadtad a töltöttséget: kb. $kwh\u00A0kWh. Innentől az app ezzel számol.";
  // Ronde 8 (AF19).
  @override
  String accuWhyGemetenOm(String tijd, String kwh) =>
      "$tijd-kor az összekötött akkud kb. $kwh\u00A0kWh-t mutatott. Innentől az app ezzel számol.";
  // u1today agent (update 1, dims 14, 15, 25; logica-audit-30-2026-11-20.md).
  @override
  String essentieRegel({required bool zon, required bool goedkoop}) =>
      zon && goedkoop
          ? "A legjobb időpont a készülékeidnek: saját napenergiával vagy az olcsó órákban."
          : zon
              ? "A legjobb időpont a készülékeidnek: saját napenergiával."
              : "A legjobb időpont a készülékeidnek: az olcsó órákban.";
  @override
  String waaromBewaarZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag egy mosás ${approxKwh(kwhDag)} saját napenergiát kaphat, ${isToday ? 'ma' : 'holnap'} pedig ${approxKwh(kwhNu)}-t. ${isToday ? 'Ma' : 'Holnap'} nincs jó napos időpont a készülékeidnek, azon a napon viszont valószínűleg lesz.";
  @override
  String get regelNaVensterZon =>
      "Már nem fér bele a nap legnaposabb részébe. Utána a nap még a program nagy részét fedezi; hogy mennyit, az fent látható.";
  // u1surf agent (update 1, dims 16 and 29; logica-audit-30-2026-11-20.md).
  @override
  String get snelWanneerAlgemeen =>
      "Mikor kapcsoljam be?";
  @override
  String get inAgendaBestand =>
      "Megosztás naptárfájlként";
  // u1price agent (update 1, S9: the contract check favours the own contract).
  @override
  String get contractCheckGunstig =>
      'Ez az összehasonlítás kissé a saját szerződésednek kedvez: az app ezeket a programokat épp annak olcsó óráira tette.';
  // GROUP-AA agent (cycle 3, angles 261–270; invalshoeken-groep-AA-2026-11.md).
  @override
  String get deelTijdThuis => 'Az időpontok az otthoni idő szerint értendők.';
  // GROUP-Z agent (cycle 3, angles 251–260; invalshoeken-groep-Z-2026-11.md).
  @override
  String get nieuwJuridisch =>
      'A feltételek vagy az adatvédelmi nyilatkozat megváltozott. Itt találhatók: $instellingen → $grpHulp → $privacyBronnen.';
  // GROUP-W agent (cycle 3, angles 221–230; invalshoeken-groep-W-2026-11.md).
  @override
  String get koelkastKnop =>
      "Olcsó órák megosztása (pl. nyomtatáshoz)";
  @override
  String get koelkastTitel =>
      "Olcsó órák a következő 7 napra";
  @override
  String get koelkastVoet =>
      "Az áramszerződésed fix órái. A SunMoment segítségével.";
  // GROUP-T agent (cycle 3, angles 191–200; invalshoeken-groep-T-2026-11.md).
  @override
  String get uurprijzenVandaagNiet =>
      "Hiányoznak a mai órás árak. Ellenőrizd az internetet, és próbáld újra.";
  // GROUP-S agent (cycle 3, angles 181–190; invalshoeken-groep-S-2026-11.md).
  @override
  String get kiesEerstLand => "Előbb válaszd ki az országod.";
  @override
  String get adStekkerTelt =>
      "A konnektoros panelek is számítanak.";
  @override
  String get adPlaatsUitlegOffGrid =>
      "A lakóhelyed időjárásához. Nincs cím, nincs GPS: elég egy közeli település.";
  // GROUP-O agent (cycle 3, angles 141–150: playful and delightful
  // within the mission, 17 November 2026,
  // internal notes).
  @override
  String zonweekLeegUitleg(String timer, String aan) =>
      'Bekapcsolsz egy készüléket? Koppints ekkor erre: „$timer” vagy „$aan”. Így itt beszámít.';
  @override
  String get dagenWeerLanger =>
      'A nappalok már újra hosszabbodnak.';
  // GROUP-O end
  // GROUP-N agent (cycle 3, angles 131–140: robustness of meaning over
  // time, 17 November 2026, internal notes).
  @override
  String get jaarOpbrengstAnderePanelen =>
      "Ez a szám a korábbi paneleidhez tartozik, most nem számít bele. Ha tudod, mennyit termelnek a mostani paneleid egy év alatt, írd be.";
  // GROUP-N end
  // GROUP-M agent (cycle 3, angles 121–130: money and value perception,
  // 17 November 2026, internal notes).
  @override
  String get somPrijsVanNu =>
      "A korábbi indítások is a mostani áraiddal számítanak. Ha az áraid változnak, ez az összeg is változik.";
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
      'Hagyd a gépeket ${isTomorrow ? 'holnapra' : _napra[weekday - 1]}: '
      'akkor több lesz a napsütés, $venster körül '
      '(${onzeker ? 'még bizonytalan' : 'becslés'}).';
  @override
  String besteKansApparaten(String venster, {required bool isToday}) =>
      '${isToday ? 'A következő napokban' : 'Holnap után'} valószínűleg nem '
      'lesz érezhetően naposabb. Ha nem várhat, '
      '${isToday ? 'ma' : 'holnap'} $venster körül van a legjobb esélyed '
      '(részben saját napenergiával).';
  @override
  String widgetWachtVoor(int weekday, {bool onzeker = false}) =>
      'Hagyd a gépeket ${_napra[weekday - 1]}${onzeker ? ' (még bizonytalan)' : ''}';
  @override
  String weekTitelApparaten(int weekday) =>
      'A legjobb nap a készülékeidnek: ${weekdagLang(weekday)}';
  // GROUP-L end
  // GROUP-J agent (cycle 3, systems and extremes 91–100, 17 November 2026,
  // internal notes).
  @override
  String get bewarenMislukt =>
      'A mentés nem sikerült. Megtelt a telefonod? Szabadíts fel egy kis helyet, és próbáld újra.';
  // GROUP-J end
  // GROUP-H agent (cycle 3, angles 71–80: language and meaning,
  // 17 November 2026, internal notes).
  @override
  String tijdVanTot(String van, String tot) => '$van és $tot között';
  // GROUP-H end
  // GROUP-I agent (cycle 3, trust and emotion 81–90, 17 November 2026,
  // internal notes).
  @override
  String get bedanktKlopte => "Köszönjük. Az előrejelzés változatlan marad.";
  @override
  String get terugbetaaldBewaard => "A beállításaid és a naplód megmaradnak.";
  @override
  String allesWissenBewaar(String knop) =>
      "Ez nem vonható vissza. Meg szeretnéd tartani az adataidat? Akkor előbb koppints erre: „$knop”.";
  @override
  String allesWissenHuizen(String namen) =>
      "A többi házad is törlődik: $namen.";
  @override
  String get allesWissenHuishouden =>
      "Ez a telefon a háztartásodból is kilép. A többiek megtartják a saját adataikat.";
  // GROUP-F agent (cycle 3, personas 51–60, 16 November 2026,
  // internal notes).
  @override
  String get laatsteVoorStil =>
      "Szeretnél továbbra is értesítéseket kapni? Koppints erre, vagy nyisd meg az appot. Különben az értesítések maguktól leállnak.";
  @override
  String get laatsteVoorStilLente =>
      "Ezután legfeljebb még egyet kapsz, amikor tavasszal visszatér a nap.";
  // BACKLOG-DEVICES agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String liveTweeBatterijen(int a, int b) =>
      "Az akkumulátorok ${percent(a)}-on és ${percent(b)}-on állnak.";
  @override
  String get kanaalLopend =>
      "Futó programok";
  @override
  String get kanaalLopendUitleg =>
      "Mikor lesz kész egy gép, amíg működik";
  @override
  String lopendKlaarRond(String naam, String tijd) =>
      "$naam: $tijd körül kész";
  @override
  String get snelWanneerKort =>
      "Mikor?";
  @override
  String get snelWanneerLang =>
      "Mosógép: mikor?";
  // GROUP-B agent (16 November 2026).
  @override
  List<String> get hulpHuawei => const [
    'Beállítások → Akkumulátor → Alkalmazásindítás → SunMoment → kapcsold ki az „Automatikus kezelés” lehetőséget, és kapcsold be az összes kapcsolót.',
  ];
  // Battery help per maker (4 December 2026), steps from
  // dontkillmyapp.com/motorola, /realme and /vivo.
  @override
  List<String> get hulpMotorola => const [
    'Beállítások → Alkalmazások → SunMoment → Alkalmazás akkuhasználata → válaszd a „Korlátlan” lehetőséget.',
  ];
  @override
  List<String> get hulpRealme => const [
    'Beállítások → Akkumulátor → Energiatakarékossági beállítások → Alkalmazások akkumulátorkezelése → SunMoment → kapcsold be a „Háttértevékenység engedélyezése” lehetőséget.',
  ];
  @override
  List<String> get hulpVivo => const [
    'Tartsd lenyomva a SunMoment ikonját → Alkalmazásinformáció → Akkumulátor → Akkumulátor-optimalizálás → válaszd a „Nincs optimalizálva” lehetőséget.',
  ];
  // BACKLOG-UI agent (16 November 2026).
  @override
  String get eenPrijsWelTitel =>
      "Amit tehetsz";
  @override
  String get eenPrijsVergelijkUitleg =>
      "Hasonlítsd össze az árad egy olcsó órákat kínáló ajánlattal, a saját számaiddal.";
  @override
  String get eenPrijsTipsUitleg =>
      "Így használhatsz kevesebb áramot. Forrással.";
  @override
  String get eenPrijsBalkonUitleg =>
      "Csak próba: a beállításaid nem változnak.";
  // OPEN-POINTS agent (16 November 2026).
  @override
  String get verhuisFoutOnleesbaar =>
      "Az app nem tudja beolvasni ezt a fájlt. Válassz egy SunMoment által készített fájlt (sunmoment-….json).";
  // FLAGS agent (16 November 2026): behind switches that are off in 1.0.
  @override
  String get weekKeuze =>
      "Vasárnap: a hét legjobb mosónapja";
  @override
  String get weekKeuzeUitleg =>
      "Egy értesítés vasárnap este, csak ha egy nap egyértelműen naposabb.";
  @override
  String get kanaalOverzicht =>
      "Összefoglalók";
  @override
  String get kanaalOverzichtUitleg =>
      "Vasárnap este: a hét legjobb mosónapja. A hónap 1-jén: az előző hónapod saját napenergiával.";
  @override
  String gisterenVergeleken(String verwacht, String echt) =>
      "Tegnap: várható volt $verwacht, valójában $echt lett.";
  @override
  String gisterenAlleenVerwacht(String verwacht) =>
      "Tegnap az app $verwacht-t várt. Azt nem tudja, mennyit termeltek valójában a paneleid.";
  @override
  String get recordSindsBegin =>
      "Az előrejelzés szerint a legnaposabb nap, mióta az appot használod.";
  @override
  String recordSinds(String datum) =>
      "Az előrejelzés szerint a legnaposabb nap $datum óta.";
  @override
  String get prijsMeldingSchakelaar =>
      "Értesítés alacsony árnál";
  @override
  String get prijsMeldingUitleg =>
      "Naponta legfeljebb egy, csak napközben.";
  @override
  String get prijsMeldingNegatief =>
      "Negatív tőzsdei ár";
  @override
  String prijsMeldingOnder(String grens) =>
      "Az árad $grens alatt van";
  @override
  String get prijsMeldingEigenPrijs =>
      "Add meg a saját kWh-árad, és akkor saját határt is választhatsz.";
  @override
  String prijsMeldingNegTitel(String venster) =>
      "Negatív tőzsdei ár: $venster";
  @override
  String get prijsMeldingNegTekst =>
      "Hogy ilyenkor mennyit fizetsz, a szerződésedtől függ.";
  @override
  String prijsMeldingGrensTitel(String venster) =>
      "Alacsony ár: $venster";
  @override
  String prijsMeldingGrensTekst(String grens) =>
      "Az árad ilyenkor $grens/kWh alatt van, adókkal és a szolgáltatói felárral együtt.";
  // LOGICA C2R7 (logic cycle 2, round 7).
  @override
  String get koppelSleutelNietBewaard =>
      "A telefonod most nem tudta elmenteni a mérőd kulcsát. Próbáld újra egy kicsit később.";
  @override
  String get nietBewaard =>
      "A telefonod most nem tudta ezt elmenteni. Próbáld újra egy kicsit később.";
  // LOGICA C2R4 (logic cycle 2, round 4): a battery that gets almost
  // no sun (no "± 0 kWh"); a battery's own panels (not "je omvormer").
  @override
  String get accuBijnaGeenZon =>
      "Az akkud ma alig kap napfényt.";
  @override
  String koppelGeluktPanelenNu(String kw) =>
      "Kész: a paneleid most $kw\u00A0kW-ot termelnek.";
  // APP agent (masterplan batch 10, R4).
  @override
  String get onlineIngetrokkenRegels => 'Ellenőrzés: még helyesek az app szabályai? (Bunny.net)';
  @override
  String get onlineMerkenUit =>
      "Ellenőrzés: mely csatlakoztatható márkák vannak ideiglenesen kikapcsolva? (Bunny.net)";
  // MASTERPLAN (batches 5, 6, 8).
  @override
  String get regelsTitel =>
      "Szabályok ott, ahol élsz";
  @override
  String get regelsUitleg =>
      "Ezek a szabályok érvényesek a helyedre. Mindegyiknél látod a forrást és azt, mikor ellenőriztük.";
  @override
  String get regelsGeen =>
      "Az appnak nincsenek saját szabályai a helyedre. Azzal számol, amit te megadsz.";
  @override
  String get regelsVerouderd =>
      "A helyedre vonatkozó néhány szabályt régóta nem ellenőrizték. Az app frissítése után újra megjelennek.";
  @override
  String get regelBesparing =>
      "Mennyit takarít meg egy kWh saját napenergia";
  @override
  String get regelRegeling =>
      "Hálózatba táplálás szabályai";
  @override
  String get regelOudeRegeling =>
      "Régi szabályok a hálózatba tápláláshoz";
  @override
  String get regelPiek =>
      "Hálózati díj a legnagyobb teljesítményfelvételed után";
  @override
  String get regelSpitsuren =>
      "Csúcsidőszak a hálózaton";
  @override
  String get regelStekker =>
      "Konnektorba dugható napelemek";
  @override
  String get regelFeestdagen =>
      "Ünnepnapok kedvezményes tarifával";
  // R9 (round 4): a holiday list of single dates with none this year.
  @override
  String get rFeestdagenJaarOntbreekt =>
      "Az idei lista még nem jelent meg. Addig az app az ünnepnapot rendes munkanapnak számítja.";
  @override
  String regelTarief(String naam) =>
      "Tarifa: $naam";
  @override
  String regelNagekeken(String datum) =>
      "Ellenőrizve: $datum";
  @override
  String get regelStatusGeldt =>
      'Most érvényes';
  @override
  String get regelStatusBesloten =>
      'Elfogadva, még nem érvényes';
  @override
  String regelVanaf(String datum) =>
      "Érvényes ettől: $datum";
  @override
  String get regelKloptNiet =>
      "Nem stimmel?";
  @override
  String regelFeedback(String id) =>
      "Ez a szabály nem stimmel: $id.\nMi más?\nIsmered a hivatalos forrást? Ide tedd a linket:\n";
  @override
  String gemetenEigenZon(String kwh) =>
      "A mérőd mérte a javasolt órákban: $kwh a saját napenergiádból.";
  @override
  String get gemetenAlleenOpen =>
      "Csak akkor mérve, amikor a Ma képernyő nyitva volt. A fenti becslés minden órát számol.";
  // MASTERPLAN (batch 0, P2; batch 4, plug-at).
  @override
  String get grijzeWeek =>
      "Egy hete kevés a napsütés. Ha jön egy napos nap, itt látod majd.";
  @override
  String stekkerMinderDan(int watts) =>
      "Itt a készletednek összesen kevesebb mint $watts wattot szabad leadnia.";
  // MASTERPLAN (batch 3, P5): the key store could not be read now.
  @override
  String get koppelSleutelNietGelezen =>
      "A telefonod most nem tudta beolvasni a mérőd kulcsát. Próbáld újra egy kicsit később: a kapcsolat megmarad.";
  // R16-EXTRA: plug-dk.
  @override
  String get stekkerAlleenVast =>
      "Itt a paneleket nem szabad dugóval konnektorba csatlakoztatni. Csak jogosult villanyszerelő kötheti be őket fixen.";
  @override
  String get stekkerRegelsOnbekend =>
      "Nem ismerjük a balkonnapelemekre vonatkozó szabályokat az országodban. Hogy hány watt megengedett, és hogy magad bedughatod-e a konnektorba, országonként eltér. Csatlakoztatás előtt nézd meg a helyi szabályokat.";
  // RES-KOPPEL-2: brand steps and the sign switch.
  @override
  String get koppelStapShelly =>
      "Van jelszó a Shellyden? Akkor az app most nem tudja kiolvasni. Hagyd bekapcsolva a jelszót.";
  @override
  String get koppelStapHuawei =>
      "Kérd meg a telepítőt, hogy kapcsolja be a Modbus TCP-t a Huawei-donglén vagy inverteren. Az app csak olvas.";
  @override
  String get koppelStapSungrow =>
      "Kérd meg a telepítőt, hogy kapcsolja be a Modbus TCP-t a Sungrow WiNet-S-en, vagy használd az inverter LAN-portját. Írd ide az IP-címet.";
  @override
  String get koppelStapOpenDtu =>
      "Hagyd bekapcsolva a jelszó nélküli olvasást az OpenDTU biztonsági beállításaiban.";
  @override
  String get koppelStapApsystems =>
      "Kapcsold be a helyi módot az AP EasyPower appban. Az app a 8050-es porton olvas.";
  @override
  String get koppelStapMarstek =>
      "Kapcsold be az Open API-t a Marstek-appban. Ha nem megy, kérdezd a Marstek ügyfélszolgálatát. Írd ide az akkumulátor IP-címét.";
  @override
  String get koppelStapHomey =>
      "Kapcsold be a helyi API-t az Energy Dongle beállításaiban a Homey appban. Ott az IP-cím is látható. Az app csak titkosítás nélküli mérőt olvas, mint Hollandiában és Belgiumban.";
  @override
  String get koppelStapSparky =>
      "A helyi API a 95-ös firmware-től be van kapcsolva (Flint: 105). A Chargee appban ellenőrizheted: Profile → My House → Local API. Az app csak titkosítás nélküli mérőt olvas, mint Hollandiában és Belgiumban.";
  @override
  String get koppelStapSmartGateways =>
      "Csatlakoztasd az átjárót a wifidhez a Smart Gateways útmutatója szerint. Írd be ide az átjáró IP-címét; a routeredben találod. Az app a 82-es portot olvassa.";
  @override
  String get koppelStapEcoTracker =>
      "Írd be ide az EcoTrackered IP-címét; a routeredben találod. Nincs kapcsolat? Nézd meg az everHome appban, hogy be van-e kapcsolva a Lokaler HTTP-Server.";
  @override
  String get aqKoppelStapAdres =>
      "Írd ide az eszköz IP-címét; a routeredben találod. Az app csak olvas.";
  @override
  String get aqKoppelStapGoEController =>
      "A go-e appban kapcsold be a Controller helyi HTTP API v2 felületét. Írd ide a Controller IP-címét. Az app csak a hálózatot és a napelemeket olvassa.";
  @override
  String get aqKoppelStapSmartEvse =>
      "Írd be a SmartEVSE IP-címét. Az app azt a mérőt olvassa, amelynek a menüben EV METER a neve; ha az Disabled, nincs leolvasható teljesítmény.";
  @override
  String aqKoppelMenu(String pad) =>
      "A gyártó menüjében: $pad. Más nyelven más lehet a neve.";
  @override
  String get koppelStapEvcc =>
      "Írd ide annak az eszköznek az IP-címét, amelyen az evcc fut; a routeredben találod. Az app az evcc-ből olvassa a házi akkumulátorodat, a paneleidet és azt, amit a töltőd most tölt, 7070-es port. Semmit sem vezérel. Ha az evcc-nek van hálózati mérője, az app azt is olvassa, amit az mér.";
  @override
  String get koppelStapIammeter =>
      "Csatlakoztasd az IAMMETER-t a wifidhez. Írd be ide az IP-címét; a routeredben találod. Az app csak a teljesítményt olvassa, az IAMMETER felhője nélkül.";
  @override
  String get koppelStapIotawatt =>
      "Az IoTaWattban nevezd el a hálózati csatlakozásod sorozatát Gridnek, a paneleidét pedig Solarnak. Kapcsold be Gridnél az „Allow negative values” opciót, hogy az app lássa, mikor táplálsz vissza. Van jelszó az IoTaWattodon? Akkor az app egyelőre nem tudja olvasni. Hagyd meg a jelszót.";
  @override
  String get koppelStapEchonet =>
      "Írd ide a HEMS-vezérlőd, a házi akkumulátorod vagy az invertered IP-címét; a routeredben találod. Az app az ECHONET Lite-on keresztül kérdezi meg, mit csinálnak most a paneleid, a házi akkumulátorod és a mérőd. Semmit sem vezérel.";
  @override
  String get koppelStapAmsReader =>
      "Adj az AMS readerednek fix címet a routeredben, és írd be ide azt az IP-címet. Az app közvetlenül az olvasóból olvassa a teljesítményt, felhő nélkül. Az olvasón lévő jelszó maradhat bekapcsolva.";
  @override
  String get koppelShellyKanalen =>
      "Összes csatorna összeadása";
  @override
  String get koppelShellyKanalenHulp =>
      "A Shellydnek több csatornája van. Együtt az egész házat mérik? Kapcsold be ezt. Valamelyik csatorna csak a napelemeket vagy egy készüléket mér? Hagyd kikapcsolva.";
  @override
  String get koppelTekenOm =>
      "Plusz és mínusz felcserélése";
  // INTEG (review 15, 14 November 2026).
  @override
  String get koopAccountApple =>
      "A vásárlás az Apple-fiókodhoz tartozik. Akinek a háztartásban saját fiókja van, annak magának kell megvennie.";
  @override
  String get koopAccountGoogle =>
      "A vásárlás a Google-fiókodhoz tartozik. Akinek a háztartásban saját fiókja van, annak magának kell megvennie.";
  @override
  String get geldTerugIos =>
      "Nem vagy elégedett? Visszakérheted a pénzed az Apple-től: reportaproblem.apple.com.";
  @override
  String get widgetProefNietGestart =>
      'Még nem indult el a próbaidő · nyisd meg a SunMomentet';
  // KOPPEL-4 (14 November 2026).
  @override
  String get koppelTitelProef =>
      'Mérő vagy inverter csatlakoztatása (kísérleti)';
  @override
  String get koppelProefUitleg =>
      'Új: az app csak olvas, a saját wifidben. Egy tesztjelentés segít nekünk.';
  @override
  String get koppelStuurVerslag =>
      'Tesztjelentés küldése';
  @override
  String get koppelVerslagVraag =>
      'Sikerült. Segítenél nekünk? Küldd el a rövid tesztjelentést. Nincs benne sem cím, sem sorozatszám.';
  // R12B (review 12, 14 November 2026).
  @override
  String verdictGeschat(String oordeel) => '$oordeel (becslés)';
  @override
  String get heleDagUren => 'egész nap';
  // R11B (review 11, 14 November 2026).
  @override
  String get geldDalprijsOnbekend =>
      "Nálad az áram meghatározott órákban olcsóbb. Az app nélkül egy gép gyakran éppen ezekben az olcsó órákban megy. Ezért itt nincs összeg. Itt add meg az óráid kWh-nkénti árát: $instellingen → $stroomEnPrijs; akkor az app kiszámolja az összeget.";
  @override
  String zinnen(String a, String b) => '$a $b';
  @override
  String get sneeuwKeuze => "Panelek hó alatt";
  @override
  String get sneeuwUitleg =>
      "Ma az app nem számol napenergiával. Az app kihagyja ezt a napot, amikor tanulja, mennyit termelnek a paneleid.";
  @override
  String get sneeuwGezet =>
      "Panelek hó alatt: ma az app nem számol napenergiával.";
  @override
  String get buurDelen => "Mondd el egy szomszédnak, akinek van panelje";
  @override
  String get buurTekst =>
      "A SunMoment megmondja, mikor érdemes a mosógépet és a mosogatógépet a saját napelemes áramodról járatni.";
  // end R11B
  // R10B (review 10, 14 November 2026): the live line under a head that
  // waits, and last week's runs on Mondays.
  @override
  String liveOverKort(String kw) =>
      "Most $kw\u00A0kW a felesleg.";
  @override
  String vorigeWeekOpZon(int n) =>
      "Múlt héten: $n alkalommal saját napenergiával.";
  // KOPPEL-3: brand groups, HomeWizard API v2, KOSTAL, plainer errors.
  @override
  String get koppelGroepMeter =>
      "Mérő";
  @override
  String get koppelGroepOmvormer =>
      "Inverter";
  @override
  String get koppelGroepBatterij =>
      "Akkumulátor";
  @override
  String get koppelBatterijViaOmvormer =>
      "Az akkumulátorod az inverterre csatlakozik (például BYD)? Akkor az invertert csatlakoztasd: az akkumulátort is mutatja.";
  @override
  String get koppelIpNakijken =>
      "Nézd meg azt is, hogy jó-e az IP-cím. A routerben vagy az eszköz appjában találod.";
  @override
  String get tKoppelAnderAntwoordt =>
      "Nem válaszol, pedig a másik eszközöd válaszol. Be van kapcsolva, vagy a routered másik IP-címet adott neki?";
  @override
  String tKoppelMetingVan(String tijd) =>
      "Figyelem: az eszköz saját órája szerint ez a mérés $tijd-kor készült. Kap még adatot az eszköz, és jól jár az órája?";
  @override
  String get koppelPoortDicht =>
      "Az eszköz ott van, de nem engedi be az appot. A kapcsolat valószínűleg még ki van kapcsolva.";
  @override
  String get koppelNacht =>
      "Most sötét van. Egyes inverterek ilyenkor alszanak, és nem válaszolnak. Próbáld újra napközben.";
  @override
  String get koppelStapHomeWizardV2 =>
      "Új API-val (v2) működő P1-mérőhöz. Koppints a Teszt gombra. Utána nyomd meg a P1-mérő gombját, amikor az app kéri.";
  @override
  String get koppelDrukKnop =>
      "Most nyomd meg röviden a P1-mérőd gombját. Az app vár.";
  @override
  String get koppelKnopTeLaat =>
      "Nem érkezett gombnyomás. Koppints újra a Teszt gombra.";
  @override
  String get koppelCertFout =>
      "Ez az eszköz nem tudja bizonyítani, hogy valódi HomeWizard-mérő. Az app nem kommunikál vele.";
  @override
  String get koppelSleutelWeg =>
      "Az app már nem olvashatja a mérődet. Koppints a Teszt gombra, és nyomd meg újra a gombot.";
  @override
  String get koppelStapKostal =>
      "Kérd meg a telepítőt, hogy kapcsolja be a KOSTAL-invertereden a Modbus/SunSpec (TCP) funkciót. Írd ide az IP-címet.";
  // SCEN-B begin (internal notes).
  @override
  String get meerOverKopen =>
      "Bővebben a vásárlásról";
  @override
  String get liveMinderZon =>
      "A paneleid most kevesebbet adnak, mint várható volt.";
  // Afgewezen-B (18 Dec 2026): a SunSpec inverter says FAULT.
  @override
  String get liveOmvormerStoring =>
      "Az invertered hibát jelez. Nézd meg a saját appjában, vagy hívd a szerelődet.";
  // Afgewezen-A (18 Dec 2026): the battery check on "Je besparing".
  @override
  String get batterijCheckVraag =>
      "Mit adna egy házi akkumulátor?";
  @override
  String batterijCheckUitkomst(String size, String low, String high, int n) =>
      "Egy $size\u00A0kWh-s akkuval: naponta kb. ${oneOrRange(low, high)}\u00A0kWh az akkuból az otthonodnak a következő $n napon.";
  @override
  String get batterijCheckGeen =>
      "A következő napokban túl kevés nap marad meg egy akku töltéséhez.";
  @override
  String get batterijCheckUitleg =>
      "Becslés az időjárás-előrejelzésből és abból a fogyasztásból, amellyel az app számol (90% használható, 89% hatásfok). Nem vásárlási tanács, és semmit nem mond a megtérülésről.";
  // Afgewezen 1352/1364 (18 Dec 2026): kWh from kilometres; two cars.
  @override
  String get autoKmKnop =>
      "Kilométerből";
  @override
  String get autoKmVeld =>
      "Kilométer két töltés között";
  @override
  String get autoVerbruikVeld =>
      "Az autód fogyasztása (kWh/100\u00A0km, az autó kijelzőjén látod)";
  @override
  String get autoTweeAutos =>
      "Két autó egy töltőn? Add össze, amit együtt töltenek.";
  // Afgewezen 1485 (18 Dec 2026): the example day, no amounts.
  @override
  String get voorbeeldKnop =>
      "Így néz ki egy nap (példa)";
  @override
  String get voorbeeldLabel =>
      "Példa, nem a te otthonod";
  @override
  String voorbeeldDag(String from, String to) =>
      "Napos nap. A legjobb idő a készülékeidnek $from és $to között van.";
  @override
  String voorbeeldRegel(String name, String at) =>
      "$name: kapcsold be $at-kor";
  @override
  String get voorbeeldUitleg =>
      "Így néz ki a Ma képernyő. A beállítás után az app a te helyeddel, paneleiddel és készülékeiddel számol. Összegeket csak a saját adataiddal látsz.";
  // Afgewezen-C (18 Dec 2026): the smart plug, off by default.
  @override
  String get stekkerTitel =>
      "Okos konnektor (Shelly)";
  @override
  String get stekkerUitleg =>
      "Kapcsolj be egy készüléket Shelly konnektorral a saját wifiden. Csak ha megnyomod a gombot, magától soha. Szárítógéphez nem. Csak akkor működtess egy készüléket, ha az biztonságos. Csak olyan készülékkel működik, amely áramszünet után magától folytatja a már kiválasztott programot. Előbb próbáld ki.";
  @override
  String stekkerAdres(String name) =>
      "A konnektor címe: $name";
  @override
  String get stekkerKnop =>
      "Be a konnektorral";
  @override
  String get stekkerFout =>
      "A konnektor nem válaszolt. Kapcsold be magad a készüléket.";
  @override
  String get stekkerWachtwoord =>
      "A konnektor jelszava (csak ha beállítottál egyet)";
  @override
  String get stekkerFoutWachtwoord =>
      "A konnektor jelszót kér, vagy a jelszó hibás. Kapcsold be magad a készüléket.";
  @override
  String get stekkerFoutGeweigerd =>
      "A konnektor nem kapcsol be: védelembe lépett (túl nagy teljesítmény, túlmelegedés vagy feszültséghiba). A készülék nincs bekapcsolva.";
  @override
  String stekkerTimer(int minutes) =>
      "A konnektor be van kapcsolva, de a konnektor időzítője $minutes perc múlva magától kikapcsolja. Ha a programod tovább tart, kapcsold ki ezt az időzítőt a Shelly appban.";
  @override
  String get stekkerFoutHttps =>
      "Ez a konnektor csak titkosítva kommunikál (HTTPS, mint az új Shellyk). Ezt az app iPhone-on és iPaden még nem tudja. Kapcsold be magad a készüléket.";
  @override
  String get stekkerFoutAnder =>
      "Ezen a címen más eszköz válaszol, mint korábban. Semmi sem lett bekapcsolva. Ha ez az új konnektorod, add meg újra a címet.";
  // SCEN-B end
  // KOPPEL-2: brands over SunSpec/Victron/Zendure, the battery's time.
  @override
  String get koppelAndereSunSpec =>
      "Más SunSpec-inverter";
  @override
  String get koppelStapSma =>
      "Kérd meg a telepítőt, hogy kapcsolja be a Modbust az SMA-invertereden. Utána az app jelszó nélkül olvas. Írd ide az IP-címet.";
  @override
  String get koppelStapSolarEdge =>
      "Kérd meg a telepítőt, hogy kapcsolja be a Modbus TCP-t a SolarEdge inverteredben; ez csak hálózati kábellel működik. Egyszerre csak egy eszköz csatlakozhat. Az app magától kipróbálja az 1502-es és az 502-es portot.";
  @override
  String get koppelStapSunSpec =>
      "Kérd meg a telepítőt, hogy kapcsolja be a Modbus TCP-t (SunSpec). Mondd el neki, hogy az app csak olvas.";
  @override
  String get koppelStapVictron =>
      "A Victron GX képernyőjén: Settings → Integrations → Modbus TCP Server → be. Válaszd a csak olvasást, ha választhatod.";
  @override
  String get koppelStapZendure =>
      "A Zendure-appban add hozzá a HEMS-t, majd zárd be újra. Ezzel bekapcsol a helyi API.";
  @override
  String koppelGeluktBatterij(int pct) =>
      "Kész: az akkumulátor most ${percent(pct)}-on áll.";
  @override
  String liveBatterijVolOm(String tijd) =>
      "Az akkumulátor $tijd körül megtelik; utána kapcsold be a készülékeidet.";
  // KOPPEL-1
  @override
  String get koppelTitel =>
      "Mérő vagy inverter csatlakoztatása";
  @override
  String get koppelIntro =>
      "Van okosmérő vagy inverter a wifiden? Akkor az app megmutatja, mennyit termelsz most valójában. Csak olvasás, csak otthon.";
  @override
  String get koppelZoeken =>
      "Keresem a mérőket, amelyek jelentkeznek a wifin…";
  @override
  String get koppelZoekOpnieuw =>
      "Keresés újra";
  @override
  String get koppelNietsGevonden =>
      "Egy mérő sem jelentkezett a wifin. A legtöbb márka ezt nem teszi: válaszd ki lent a márkát.";
  @override
  String get koppelKiesMerk =>
      "Vagy válaszd ki a márkát";
  @override
  String get koppelIpAdres =>
      "IP-cím";
  @override
  String get koppelIpHulp =>
      "A router appjában vagy az eszköz kis kijelzőjén találod. Így néz ki: 192.168.1.23.";
  @override
  String get koppelTest =>
      "Teszt";
  @override
  String get koppelBewaar =>
      "Mentés";
  @override
  String get koppelOntkoppel =>
      "Leválasztás";
  @override
  String koppelLaatstGezien(String tijd) =>
      "utoljára látva: $tijd";
  @override
  String get koppelNogNietGezien =>
      "még nem látva";
  @override
  String koppelGeluktTerug(String kw) =>
      "Kész: a mérőd szerint most $kw\u00A0kW-ot táplálsz a hálózatba.";
  @override
  String get koppelStapHomeAssistant =>
      "A Home Assistantban a profilodnál → Biztonság hozz létre egy hosszú élettartamú hozzáférési tokent, és illeszd be lent. Írd be a Home Assistantod IP-címét (8123-as port). Az app úgy olvassa a hálózatot, a paneleket és az akkumulátort, ahogy az Energia irányítópultod ismeri őket. Legjobb, ha ehhez külön felhasználót hozol létre admin jogok nélkül.";
  @override
  String get koppelStapYouless =>
      "Írd be a YouLess IP-címét; a routeredben találod. Az app magából a YouLessből olvassa a teljesítményt, felhő nélkül. Van rajta jelszó? Akkor az app nem tudja kiolvasni, mert nem jelentkezik be. Hagyd bekapcsolva a jelszót.";
  @override
  String get koppelStapEsphome =>
      "Írd be a SlimmeLezered vagy más ESPHome-os P1-olvasód IP-címét. Az ESPHome webszerverének bekapcsolva kell lennie; a SlimmeLezeren alapból be van kapcsolva. Az app csak a teljesítményt olvassa.";
  @override
  String get koppelStapPowerfox =>
      "Írd be a poweropti IP-címét, lent pedig a címkén lévő eszközazonosítót. A helyi kapcsolat csak a fizetős powerfox PRO szolgáltatással és v2.02.07-es vagy újabb firmware-rel működik.";
  @override
  String get koppelStapWattwaechter =>
      "Írd be a WattWächter IP-címét. Bekapcsoltad az API-védelmet? Akkor illeszd be lent az olvasási tokent innen: Einstellungen → API-Sicherheit. Ha nem mutat teljesítményt, először oldd fel a mérőd PIN-kódját.";
  @override
  String get koppelStapSmaMeter =>
      "Írd be az SMA Energy Meter vagy a Sunny Home Manager IP-címét. A mérő magától küldi a méréseit a hálózatodba; a routerednek át kell engednie a multicastot.";
  @override
  String get koppelStapFritz =>
      "Írd be a FRITZ!Box IP-címét (általában 192.168.178.1) és egy Smart Home jogú FRITZ!Box-felhasználót; legjobb, ha ehhez külön felhasználót hozol létre. Az app csak azt olvassa, amit a FRITZ!Smart Energy 250 mér.";
  @override
  String get koppelStapTasmota =>
      "Írd be a Tasmota-eszközöd IP-címét. Okoskonnektornál hagyd üresen a Mért érték mezőt. Ha IR-olvasó van a mérődön, írd be a nevet a szkriptedből, például SML.Power_curr. Ha van webes jelszó, add meg.";
  @override
  String get koppelStapGoodwe =>
      "Kapcsold be a Modbus TCP-t a SEMS+ appban; ehhez az inverternek online kell lennie. Ha nem sikerül, kérd meg a telepítőt. Írd ide az invertered IP-címét. Az app csak olvas.";
  @override
  String get koppelStapAnker =>
      "Az Anker appban kapcsold be a Modbus TCP-t a harmadik feles beállításoknál (Three-Party Control). Írd ide a Solarbank vagy a Smart Meter IP-címét. Működik a Solarbank Max, XE és 4 E5000 Pro típussal, a Solarbank 1, 2 és 3 típussal nem.";
  @override
  String get koppelStapPeblar =>
      "A Peblar weboldalán a speciális beállításoknál hozz létre egy tokent a helyi API-hoz, és illeszd be lent. Írd ide a töltő IP-címét. 1.6-os vagy újabb firmware.";
  @override
  String get koppelStapGoE =>
      "A go-e appban kapcsold be a helyi HTTP API v2-t. Írd ide a töltőd IP-címét. Az app csak azt olvassa, hogy tölt-e az autó, és milyen gyorsan.";
  @override
  String get koppelStapNrgkick =>
      "Az NRGkick appban kapcsold be a helyi API-t. Írd ide az IP-címet. Ha beállítottál felhasználónevet és jelszót az API-hoz, add meg őket.";
  @override
  String get koppelStapKebaP30 =>
      "Kérd meg a telepítőt, hogy kapcsolja be az UDP-interfészt a töltőben lévő DSW1.3 DIP-kapcsolóval. Írd ide az IP-címet. Ne használd egyszerre a Modbust.";
  @override
  String get koppelStapKebaP40 =>
      "A KEBA eMobility appban kapcsold be a Modbus TCP-t. Írd ide a töltőd IP-címét. Ne használd egyszerre az UDP-interfészt.";
  @override
  String get koppelStapCfos =>
      "Írd be a cFos Power Brain IP-címét. Ha a weboldalon jelszó van, add meg a felhasználót és a jelszót.";
  @override
  String get koppelStapWarp =>
      "Írd be a WARP töltőd IP-címét. Az app a beépített mérőjét olvassa; mérő nélküli WARP nem ad teljesítményt.";
  @override
  String get koppelStapSessy =>
      "Írd be a Sessyd IP-címét, valamint a dongle-on lévő felhasználónevet és jelszót. Az app az akkumulátor töltöttségét és teljesítményét olvassa.";
  @override
  String get koppelStapSessyP1 =>
      "Írd be a Sessy P1 dongle-od IP-címét, valamint a dongle-on lévő felhasználónevet és jelszót. Az app azt olvassa, mennyit veszel a hálózatból és mennyit táplálsz vissza.";
  @override
  String get koppelStapFenecon =>
      "Írd be a FEMS IP-címét. Az olvasási interfész a FEMS része. Megváltoztattad a vendégjelszót? Akkor add meg lent az újat.";
  @override
  String get koppelStapIndevolt =>
      "Az Indevolt appban kapcsold be a helyi interfészt (HTTP). Írd ide az akkumulátorod IP-címét.";
  @override
  String get koppelStapEcoflow =>
      "Kapcsold be a Modbus TCP-t az EcoFlow STREAM rendszereden, ahogy az EcoFlow leírja. Írd ide a rendszered főegységének IP-címét. Az app csak olvas.";
  @override
  String get koppelStapBluetti =>
      "Kapcsold be a Modbus TCP-t a BLUETTI weboldalán. Írd ide az IP-címet. Az app csak olvas.";
  @override
  String get koppelStapBluettiMeter =>
      "Kapcsold be a Modbus TCP-t a BLUETTI S Meter weboldalán. Írd ide az IP-címet. Az app csak olvas.";
  @override
  String get koppelStapHomevolt =>
      "Kérd meg a Tibber ügyfélszolgálatát, hogy kapcsolja be a Homevoltod helyi interfészét. Utána írd ide a Homevoltod IP-címét és weboldalának jelszavát.";
  @override
  String get koppelWaaromInstallateur =>
      "Miért a telepítőn keresztül?";
  @override
  String get koppelWaaromZo =>
      "Miért van erre szükség?";
  @override
  String get koppelWaaromSma =>
      "Az SMA-nál a Modbus gyárilag ki van kapcsolva. Csak telepítői bejelentkezéssel kapcsolható be, ugyanabban a menüben, ahol a hálózati beállítások vannak; ezeket az SMA a Grid Guard-kóddal is védi. Ezért a telepítőd csinálja. Utána az app jelszó nélkül olvas.";
  @override
  String get koppelWaaromKostal =>
      "A Modbus/SunSpec a KOSTAL speciális beállításai között van. Ezek nem nyitottak a tulajdonos számára: a telepítőként való belépéshez a telepítő szervizkódja kell. Utána az app jelszó nélkül olvas.";
  @override
  String get koppelWaaromSolarEdge =>
      "A Modbus TCP gyárilag ki van kapcsolva. A SolarEdge Go-ban, a telepítők appjában kapcsolható be, az inverter üzembe helyezésének menüjében. Ezért a telepítődet kéred meg.";
  @override
  String get koppelSolarEdgeEenVerbinding =>
      "Jó tudni: a SolarEdge inverter egyszerre csak egy Modbus-kapcsolatot enged, és csak hálózati kábellel. Ha egy házi akkumulátor, egy energiamenedzser, az evcc vagy egy másik app már használja, a kettő közül csak az egyik tud csatlakozni: az app vagy az a rendszer. Az app ilyenkor azt írja, hogy nem éri el az invertert. Ilyenkor inkább azt a rendszert kapcsold össze (az app az evcc-t és a Home Assistantot is olvassa), vagy egy külön mérőt, például P1-et vagy Shellyt.";
  @override
  String get koppelWaaromSungrow =>
      "A Modbus TCP 502-es portja a WiNet-S-en gyárilag ki van kapcsolva, és a Sungrow azt tanácsolja, hogy csak azt kapcsold be, amire szükség van. A Sungrow nem írja, hogy a tulajdonos maga megteheti-e; a telepítőd meg tudja csinálni.";
  @override
  String get koppelWaaromGoodwe =>
      "A Modbus TCP a SEMS+ appban kapcsolható be. A GoodWe nem írja, hogy ez sima tulajdonosi fiókkal megy-e. Ha neked nem sikerül, a telepítőd meg tudja csinálni. Az app csak olvas.";
  @override
  String get koppelWaaromKebaP30 =>
      "A DIP-kapcsoló a töltő belsejében van. Ahhoz, hogy hozzáférj, a házat ki kell nyitni, és mögötte hálózati feszültség van. Ez villanyszerelői munka: ne nyisd ki magad a töltőt.";
  @override
  String get koppelWaaromHomevolt =>
      "A Homevolt helyi interfésze gyárilag ki van kapcsolva. Csak a Tibber ügyfélszolgálata kapcsolhatja be; előbb ellenőrzik, hogy az akkumulátorodnál lehetséges-e. Utána te magad állítasz be jelszót a Homevolt weboldalához.";
  @override
  String get koppelWaaromPowerfox =>
      "A powerfox csak a fizetős PRO szolgáltatással nyitja meg a poweropti helyi interfészét. PRO nélkül az app nem tudja olvasni a poweroptidat, még a helyes eszközazonosítóval sem.";
  @override
  String get koppelWaaromHomeAssistant =>
      "Az app csak olvas. Egy külön, admin jogok nélküli felhasználó tokenjével az app nem kap több hozzáférést, mint amennyi kell. Ha abba akarod hagyni, töröld azt a tokent vagy felhasználót a Home Assistantban.";
  @override
  String get koppelGroepMeterUitleg =>
      "Megmutatja az appnak, mennyit adsz most a hálózatba, vagy mennyit veszel belőle.";
  @override
  String get koppelGroepOmvormerUitleg =>
      "Megmutatja az appnak, mennyit termelnek most a paneleid.";
  @override
  String get koppelGroepBatterijUitleg =>
      "Megmutatja az appnak, mennyire tele van az akkumulátorod.";
  @override
  String get koppelGroepLaadpaalUitleg =>
      "Megmutatja az appnak, hogy most tölt-e az autód.";
  @override
  String get koppelZoekMerk =>
      "Keresd a márkádat";
  @override
  String get koppelZoekGeen =>
      "Nincs ilyen márka.";
  @override
  String get koppelZoekViaHub =>
      "Nincs itt a márkád? Ha evcc-t vagy Home Assistantot használsz, inkább azt kapcsold össze: sok más márkát olvasnak.";
  @override
  String get koppelGHomeWizardVraag =>
      "Van HomeWizard-mérőd vagy Energy Socketed?";
  @override
  String get koppelGHomeWizardUitleg =>
      "Az app nem tudja közvetlenül olvasni a HomeWizard-eszközöket. Már a saját Home Assistantodban vagy evcc-dben olvasod a HomeWizardodat? Akkor azt kapcsold össze: az app ott olvassa a mérődet.";
  @override
  String get koppelGHomeWizardAndere =>
      "Vagy kapcsolj össze egy másik P1-olvasót, amelyet az app ismer:";
  @override
  String get koppelKlaarToken =>
      "Készítsd elő: az IP-címet és egy tokent.";
  @override
  String get koppelKlaarWachtwoord =>
      "Készítsd elő: az IP-címet és a jelszót.";
  @override
  String get koppelKlaarLogin =>
      "Készítsd elő: az IP-címet, a felhasználónevet és a jelszót.";
  @override
  String get koppelKlaarApparaatId =>
      "Készítsd elő: az IP-címet és a címkén lévő eszközazonosítót.";
  @override
  String get koppelVraagModbusAan =>
      "Kérdezd meg a telepítőt, hogy be van-e kapcsolva a Modbus TCP.";
  @override
  String get koppelSolarEdgeBezet =>
      "Egy másik rendszer már használja a Modbus-kapcsolatot? A SolarEdge-ed egyszerre csak egyet enged, és csak hálózati kábellel.";
  @override
  String get koppelStapKostalKsem =>
      "A KOSTAL Smart Energy Meter weboldalán kapcsold be a Modbusnál a „TCP Slave” opciót, és mentsd a beállításokat. Ha nem sikerül, kérdezd meg a telepítődet. Írd ide a KSEM IP-címét. Az app csak olvas. A Modbus titkosítását (TLS) hagyd kikapcsolva; az app az 502-es porton olvas.";
  @override
  String get koppelStapNeurio =>
      "Írd be a Neurio érzékelőd vagy Generac PWRview eszközöd IP-címét; a routeredben találod. Az app a saját hálózatodban olvassa az érzékelőt, fiók nélkül.";
  @override
  String get koppelStapSolakon =>
      "A Solakon ONE-nak a hálózatodban kell lennie, bekapcsolt Modbus TCP-vel. Írd ide az IP-címét; a routeredben találod. Az elektromos hálózatot az app csak akkor látja, ha Solakon mérő van csatlakoztatva. Az app csak olvas.";
  @override
  String get koppelStapSunEnergyXt =>
      "A SunEnergyXT appban kapcsold be az akkumulátorod helyi módját. Írd ide az akkumulátorod IP-címét; a SunEnergyXT appban találod. Az app csak figyel, és semmit nem küld az akkumulátornak. Egy teszt akár 11 másodpercig is tarthat. Amíg a helyi mód be van kapcsolva, a SunEnergyXT app nem tudja vezérelni az akkumulátort, és a felhőn keresztüli stratégiamódosítások le vannak tiltva. Ennek visszavonásához kapcsold ki újra a helyi módot.";
  @override
  String get koppelLoginFout =>
      "Az eszköz nem fogadja el a jelszót vagy a tokent. Ellenőrizd, írd be újra, és koppints a Teszt gombra.";
  @override
  String get koppelFritzGeblokkeerd =>
      "A FRITZ!Box rossz jelszó után egy ideig letiltja a bejelentkezést. Várj néhány percet, ellenőrizd a jelszót, és koppints a Teszt gombra.";
  @override
  String get koppelFritzStrooilicht =>
      "A FRITZ!Smart Energy 250 szórt fényt lát. Ellenőrizd, hogy egyenesen és szilárdan ül-e a mérőóra optikai portján.";
  @override
  String get koppelFritzGeenWaarden =>
      "A FRITZ!Smart Energy 250 most nem kap értékeket a mérőórádtól. Rajta van a mérőóra optikai portján? Próbáld újra egy perc múlva.";
  @override
  String get koppelSolakonMeter =>
      "Solakon mérő vagy áramváltó fogó csatlakoztatva";
  @override
  String get koppelStekkerVraag =>
      "Mi van ennél a konnektornál? Az app a konnektort csak erkélyes napelemhez használja, soha nem a hálózati csatlakozásodként.";
  @override
  String get koppelStekkerBalkon =>
      "Erkélyes napelem";
  @override
  String get koppelStekkerAnders =>
      "Valami más";
  @override
  String get koppelSunEnergyXtLokaal =>
      "Jó tudni: amíg a helyi mód be van kapcsolva, a SunEnergyXT appal már nem tudod vezérelni az akkumulátort. Ha a helyi módot újra kikapcsolod, ismét tudod, de akkor ez az app már nem tudja olvasni az akkumulátort.";
  @override
  String get koppelStapMennekes =>
      "Kérd meg a telepítőt, hogy kapcsolja be a töltődön a Modbus TCP szervert energiamenedzsment-rendszerekhez. Írd ide a töltőd IP-címét. Az AMTRON 4You 500 és 4Business 700 típussal működik. Az app csak olvas.";
  @override
  String get koppelWaaromMennekes =>
      "A MENNEKES rövid útmutatója szerint a töltő Modbus TCP szerverét csak képzett villanyszerelő kapcsolhatja be. Ezért a telepítődet kéred meg rá.";
  @override
  String get koppelStapSolarAssistant =>
      "A SolarAssistant helyi API-jához helyi jelszó kell: állítsd be a „Configuration → Configure local access” menüben. Írd ide a SolarAssistant IP-címét, és illessz be lent egy tokent a SolarAssistantodból. Az app csak olvas.";
  @override
  String get koppelStapSunStrong =>
      "Írd ide a PVS5 vagy PVS6 IP-címét; a routeredben találod. Írd be lent a PVS sorozatszámát; a SunStrong Connect appban vagy a címkén találod. PVS6-on 2025.06-os vagy újabb, PVS5-ön 2025.11-es vagy újabb firmware kell. Az app csak olvas.";
  @override
  String get koppelWaaromSunStrong =>
      "A SunStrong a PVS helyi API-jának jelszavát a sorozatszámból képzi. Az app maga számolja ki a sorozatszámból, és soha nem mutatja meg. Csak ez a jelszó marad ezen a telefonon, a biztonságos tárhelyén; a sorozatszám nem.";
  @override
  String get koppelStapBosch =>
      "A Bosch, a Buderus és az IVT K 40 RF (MX400) eszközével működik, 15.00.01-es vagy újabb firmware-rel. Írd ide az átjáró IP-címét; a routeredben találod. Írd be lent az átjáró címkéjén lévő Login és Pass adatot. Nyomd meg egyszerre 1 másodpercig az átjárón a WLAN és a Wireless gombot (a fények kéken villognak), és 5 percen belül koppints a Teszt gombra. Az app csak olvas.";
  @override
  String get koppelWaaromBosch =>
      "A Bosch egyszer kéri a címkén lévő Login és Pass adatot és a gombok megnyomását: így mutatod meg, hogy hozzáférsz az átjáróhoz. Az app a címkén lévő jelszót egyszer használja egy token megszerzéséhez, és nem tárolja. Csak a token marad ezen a telefonon, a biztonságos tárhelyén.";
  @override
  String get koppelKlaarSerienummer =>
      "Készítsd elő: az IP-címet és a PVS sorozatszámát.";
  @override
  String get koppelKlaarLabel =>
      "Készítsd elő: az IP-címet, valamint az átjáró címkéjén lévő Login és Pass adatot. Két gombot is megnyomsz az átjárón.";
  @override
  String get koppelSerienummer =>
      "Sorozatszám";
  @override
  String get koppelLabelLogin =>
      "Login (címke)";
  @override
  String get koppelLabelPass =>
      "Pass (címke)";
  @override
  String get koppelDrukKnoppen =>
      "Most nyomd meg egyszerre 1 másodpercig az átjárón a WLAN és a Wireless gombot. Az app vár.";
  @override
  String get koppelKnoppenTeLaat =>
      "Nem érkezett gombnyomás. Koppints újra a Teszt gombra.";
  @override
  String get koppelCertAnders =>
      "Ez az eszköz más tanúsítványt mutat, mint először. Ezért az app nem kapcsolódik hozzá. Kicserélted az eszközt? Válaszd le, és csatlakoztasd újra.";
  @override
  String get koppelGroepWarmtepomp =>
      "Hőszivattyú";
  @override
  String get koppelGroepWarmtepompUitleg =>
      "Megmutatja az appnak, mennyit fogyaszt most a hőszivattyúd, és milyen meleg a bojlered.";
  @override
  String koppelGeluktWarmtepomp(String kw) =>
      "Kész: a hőszivattyúd most $kw\u00A0kW-ot fogyaszt.";
  @override
  String koppelGeluktBoiler(String graden) =>
      "Kész: a víz a bojleredben most $graden\u00A0°C-os.";
  @override
  String get koppelGroepCloud =>
      "Interneten át, a saját kulcsoddal";
  @override
  String get koppelGroepCloudUitleg =>
      "Olyan márkákhoz, amelyeket az app nem tud a wifiden olvasni, vagy ha az nem sikerül. A kulcsot te magad hozod létre a márkánál lévő fiókodban.";
  @override
  String get koppelWerktViaInternet =>
      "Interneten át működik: az app a márka szerverét olvassa, nem a wifiden lévő eszközt.";
  @override
  String get koppelStapFoxEss =>
      "Jelentkezz be a Fox ESS Cloudba. A személyes központodban, az API-kezelésnél hozz létre egy API-kulcsot. Lent válaszd ki a szervert, ahová bejelentkezel, és illeszd be a kulcsot. Az app csak olvas, legfeljebb percenként egyszer.";
  @override
  String get koppelStapSenec =>
      "Jelentkezz be a developer.senec.com oldalon a SENEC-fiókoddal. Ott fizess elő egy termékre; így kapsz egy előfizetési kulcsot. Illeszd be lent. Az app csak olvas, legfeljebb percenként egyszer.";
  @override
  String get koppelStapVictronVrm =>
      "Nem működik a kapcsolat a GX-eddel a wifin, vagy nem vagy otthon? Akkor hozz létre egy access tokent a VRM-ben, és illeszd be lent. Az app csak olvas, legfeljebb percenként egyszer.";
  @override
  String koppelWaaromCloud(String merk) =>
      "Az adatok ${_azNev(merk)} $merk szerveréről egyenesen erre a telefonra jönnek, a saját kulcsoddal. Nincs köztük általunk működtetett szerver. A kulcs csak ezen a telefonon marad, a biztonságos tárhelyén. Abbahagynád? Válaszd le itt, vagy töröld a kulcsot ${_azNev(merk)} $merk fiókodban.";
  @override
  String koppelKlaarCloud(String merk) =>
      "Készítsd elő: egy kulcsot, amelyet te magad hozol létre ${_azNev(merk)} $merk fiókodban.";
  @override
  String get koppelCloudSleutel =>
      "Saját kulcsod";
  @override
  String get koppelKiesInstallatie =>
      "Több rendszered is van a VRM-ben. Lent válaszd ki, melyiket olvassa az app; azonnal teszteljük.";
  @override
  String koppelCloudSleutelWeg(String merk) =>
      "A kulcs nem működik (már). Hozz létre egy újat ${_azNev(merk)} $merk fiókodban, illeszd be ide, és koppints a Teszt gombra.";
  @override
  String koppelVervangt(String oud, String nieuw) =>
      "${_azNevKop(oud)} $oud helyére ${_azNev(nieuw)} $nieuw kerül. Az app minden fajtából egy eszközt olvas.";
  @override
  String get koppelAdresKloptNiet =>
      "Ez a cím nem jó. Valahogy így néz ki: 192.168.1.23.";
  @override
  String koppelCloudLeeg(String merk) =>
      "A kulcsod működik, de ${_azNev(merk)} $merk fiókodban nincs rendszer. Abban a fiókban hozd létre a kulcsot, amelyhez a rendszered tartozik.";
  @override
  String get koppelFoxServerNakijken =>
      "Fent azt a szervert választottad, amelyre bejelentkezel?";
  @override
  String get koppelViaInternetKort =>
      "interneten át";
  @override
  String koppelCloudSleutelIntrekken(String merk) =>
      "A kulcs törlődött erről a telefonról. Töröld ${_azNev(merk)} $merk fiókodban is.";
  @override
  String get koppelOntkoppelVraag =>
      "Leválasztod?";
  @override
  String get koppelOntkoppelUitleg =>
      "Az app abbahagyja az olvasást, és törli a kulcsot vagy a jelszót erről a telefonról. Később újra csatlakoztathatod.";
  @override
  String get koppelOntkoppelUitlegZonderSleutel =>
      "Az app abbahagyja az olvasást. Később újra csatlakoztathatod.";
  @override
  String get koppelToonSleutel =>
      "Szöveg megjelenítése";
  @override
  String get koppelVerbergSleutel =>
      "Szöveg elrejtése";
  @override
  String get koppelOpslaanVraag =>
      "A teszt sikerült. Mented ezt az eszközt, mielőtt visszalépsz?";
  @override
  String koppelGekoppeld(String label) =>
      "Csatlakoztatva: $label. Az app most a valódi méréseidet mutatja.";
  @override
  String get koppelTestBezig =>
      "Teszt folyamatban…";
  @override
  String get koppelNietOpIphone =>
      "Ez a márka még nem működik iPhone-on. Az app itt nem olvassa.";
  @override
  String get koppelIntroCloud =>
      "Csatlakoztasd a mérődet, inverteredet, akkumulátorodat, autótöltődet vagy hőszivattyúdat. Akkor az app megmutatja, mennyit termelsz és fogyasztasz most valójában. Az app csak olvas: a legtöbb márkát a saját wifidben, néhányat interneten át a saját kulcsoddal.";
  @override
  String get koppelProefUitlegCloud =>
      "Új: az app csak olvas, a saját wifidben vagy interneten át a saját kulcsoddal. Egy tesztjelentés segít nekünk.";
  @override
  String get koppelSerienummerKort =>
      "Írd be a PVS-ed teljes sorozatszámát, ahogy a címkén áll.";
  @override
  String get koppelGekoppeldKort =>
      "csatlakoztatva";
  @override
  String koppelGeluktWatt(String w) =>
      "Kész: a mérőd most $w\u00A0W-ot mutat.";
  @override
  String koppelZoekAantal(int n) =>
      "Talált márkák: $n";
  @override
  String get koppelCloudNietBereikbaar =>
      "A márka szervere most nem válaszol. Van internet? Próbáld újra pár perc múlva.";
  @override
  String get onlineApparaatCloud =>
      "A csatlakoztatott eszközöd, a márka szerverén át";
  @override
  String get onlineStuurtSleutel =>
      "Elküldve: a saját kulcsod ehhez a márkához. Vissza: az eszközöd mérései.";
  @override
  String get eigenPrijsTitel =>
      "A saját áramárad";
  @override
  String get eigenPrijsNiet =>
      "A saját Tibber-fiókoddal";
  @override
  String get eigenPrijsUitleg =>
      "Dinamikus szerződésed van a Tibbernél? Akkor jelentkezz be a saját Tibber-fiókoddal. Az app ezután a saját negyedórás áraddal tervez, mindennel együtt. Ez béta, csak tesztverziókban.";
  @override
  String get eigenPrijsWaarom =>
      "Miért?";
  @override
  String get eigenPrijsWaaromTekst =>
      "Az árak a Tibbertől egyenesen erre a telefonra jönnek. Nincs közöttük saját szerverünk. A bejelentkezési adataid titkosítva maradnak ezen a telefonon. Abbahagynád? Koppints itt a Leválasztás gombra: az app ekkor törli a bejelentkezési adataidat és az áraidat. Ha bekapcsolod az összekapcsolási kulcsok titkosított mentését, a bejelentkezési adataid is a mentésbe kerülnek, a jelmondatoddal titkosítva. Az engedélyedet teljesen a Tibber-fiókodban vonhatod vissza.";
  @override
  String get eigenPrijsInloggen =>
      "Bejelentkezés a Tibberbe";
  @override
  String get eigenPrijsPlakUitleg =>
      "Bejelentkezés után a SunMoment egyik oldalára jutsz. Másold ki annak az oldalnak a címét, és illeszd be ide.";
  @override
  String get eigenPrijsPlakVeld =>
      "Cím a bejelentkezés után";
  @override
  String get eigenPrijsKoppel =>
      "Összekapcsolás";
  @override
  String get eigenPrijsGekoppeld =>
      "Összekapcsolva. Az app a saját áraddal tervez.";
  @override
  String get eigenPrijsBron =>
      "Forrás: Tibber (a saját szerződésed)";
  @override
  String get eigenPrijsOntkoppel =>
      "Leválasztás";
  @override
  String get eigenPrijsOpnieuw =>
      "Jelentkezz be újra a Tibberbe, hogy továbbra is a saját áradat használhasd.";
  @override
  String get eigenPrijsFout =>
      "Az összekapcsolás nem sikerült. Jelentkezz be újra, és illeszd be az új címet.";
  @override
  String get eigenPrijsKiesHuis =>
      "Melyik otthon?";
  @override
  String get eigenPrijsGeenHuis =>
      "A Tibber-fiókodban nincs otthon.";
  @override
  String prijsEigenNegatief(String van, String tot, {required bool isToday}) =>
      "A saját árad ${isToday ? "ma" : "holnap"} $van és $tot között nulla alatt van: ekkor pénzt kapsz a felhasznált áramért. Amit úgyis el kell indítani, azt akkor indítsd el.";
  @override
  String prijsEigenNegatiefNu(String tot) =>
      "A saját árad most nulla alatt van, $tot-ig: pénzt kapsz a felhasznált áramért. Amit úgyis el kell indítani, azt most indítsd el.";
  @override
  String eigenPrijsBekendTot(String moment) =>
      "Az áraid eddig ismertek: $moment.";
  @override
  String get eigenPrijsBekendVandaag =>
      "A mai áraid ismertek. A holnapiak általában a délután folyamán jönnek.";
  @override
  String get eigenPrijsBekendMorgen =>
      "A mai és a holnapi áraid ismertek.";
  @override
  String get eigenPrijsGeenPrijzen =>
      "A Tibbertől még nem jöttek árak. Az app később újra megpróbálja.";
  @override
  String eigenPrijsMuntNiet(String munt) =>
      "A Tibber-árad pénzneme: $munt. Ezt a pénznemet az app még nem kezeli, ezért a saját árad nélkül tervez.";
  @override
  String eigenPrijsMuntAnders(String munt, String hier) =>
      "A Tibber-árad pénzneme $munt, de az app itt ebben számol: $hier. Ezért a saját árad nélkül tervez.";
  @override
  String get eigenPrijsVerkeerdAdres =>
      "Ez nem a belépés utáni cím. Másold ki a SunMoment-oldal címét, és illeszd be ide.";
  @override
  String get eigenPrijsGeweigerd =>
      "Nem adtál engedélyt a Tibbernek. Semmi sincs összekapcsolva.";
  @override
  String get eigenPrijsNietBereikbaar =>
      "A Tibber most nem érhető el. Próbáld újra hamarosan ugyanazzal a címmel.";
  @override
  String get eigenPrijsPlakken =>
      "Beillesztés";
  @override
  String get eigenPrijsOntkoppelTitel =>
      "Leválasztod?";
  @override
  String get eigenPrijsOntkoppelVraag =>
      "Az app törli a Tibber bejelentkezési adataidat és az áraidat erről a telefonról. Utána újra a saját árad nélkül tervez.";
  @override
  String thuisPrijsNiet(String bron) =>
      "Az árak forrása: $bron";
  @override
  String thuisPrijsBron(String bron) =>
      "Forrás: $bron (nálad otthon)";
  @override
  String thuisPrijsSchakelaar(String bron) =>
      "Tervezés az $bron áraival";
  @override
  String get thuisPrijsVoor =>
      "Az app ekkor ezekkel az árakkal tervez, nem az órás árakkal, amelyeket maga tölt le.";
  @override
  String thuisPrijsUitleg(String bron) =>
      "Az app a saját wifidben olvassa ki az áramáraidat, közvetlenül innen: $bron. Ezen a telefonon maradnak. Az app úgy veszi át az árat, ahogy az $bron megadja. Nincs benne adó és felár? Akkor az appban látható összegekben sincs.";
  @override
  String thuisPrijsLezen(String bron) =>
      "Az app lekéri az árakat innen: $bron.";
  @override
  String thuisPrijsGeen(String bron) =>
      "Az $bron nem ad árakat. Először ott állítsd be az áramáradat.";
  @override
  String thuisPrijsVast(String bron) =>
      "Az $bron szerint az ár egész nap ugyanannyi. Az ár szempontjából így mindegy, mikor kapcsolsz be valamit.";
  @override
  String thuisPrijsWachtwoord(String bron) =>
      "Az $bron jelszót kér. Az app így nem tudja kiolvasni az árakat.";
  @override
  String thuisPrijsBereik(String bron) =>
      "Az $bron most nem érhető el. Az app csak otthon, a saját wifidben tudja kiolvasni az árakat.";
  @override
  String thuisPrijsOnleesbaar(String bron) =>
      "Az app nem tudja értelmezni a választ innen: $bron.";
  @override
  String thuisPrijsMuntNiet(String bron, String munt) =>
      "Az $bron árainak pénzneme $munt. Ezzel a pénznemmel az app nem tud tervezni.";
  @override
  String thuisPrijsMuntAnders(String bron, String munt, String hier) =>
      "Az $bron árainak pénzneme $munt, de az app itt ebben számol: $hier. Nézd meg, jó-e ott a pénznem.";
  @override
  String get thuisPrijsDagNiet =>
      "Ennek a napnak az árai még nincsenek ezen a telefonon.";
  @override
  String get thuisPrijsOpen =>
      "Nyisd meg az appot otthon, a saját wifidben. Akkor letölti őket.";
  @override
  String get onlineEigenPrijs =>
      "A saját áramárad, a Tibbernél";
  @override
  String get onlineStuurtEigenAccount =>
      "Elküldve: a saját Tibber bejelentkezési adataid. Vissza: a saját áraid.";
  @override
  String get onlineViaInternet =>
      "Az interneten át, saját kulccsal csatlakoztatott eszköz szerepel ebben a listában.";
  @override
  String get koppelGroepLaadpaal =>
      "Töltő";
  @override
  String koppelGeluktLaden(String kw) =>
      "Kész: a töltőd most $kw\u00A0kW-tal tölt.";
  @override
  String get koppelSleutel =>
      "Token";
  @override
  String get koppelSleutelHulp =>
      "Csak ezen a telefonon marad, a biztonságos tárhelyén.";
  @override
  String get koppelApparaatId =>
      "Eszközazonosító";
  @override
  String get koppelWachtwoord =>
      "Jelszó";
  @override
  String get koppelWachtwoordAlsAan =>
      "Jelszó (csak ha be van kapcsolva)";
  @override
  String get koppelGebruiker =>
      "Felhasználónév";
  @override
  String get koppelMeetwaarde =>
      "Mért érték";
  @override
  String get koppelMeetwaardeHulp =>
      "Okoskonnektornál üres. Mérőolvasónál például SML.Power_curr.";
  @override
  String get koppelSleutelNodig =>
      "Előbb add meg a kulcsot vagy a jelszót.";
  @override
  String koppelGeluktAf(String kw) =>
      "Kész: a mérőd szerint most $kw\u00A0kW-ot veszel a hálózatból.";
  @override
  String koppelGeluktPanelen(String kw) =>
      "Kész: az invertered szerint a paneleid most $kw\u00A0kW-ot termelnek.";
  @override
  String get koppelGelukt =>
      "Kész: az eszköz válaszol.";
  @override
  String get koppelStapHomeWizard =>
      "Kapcsold be a HomeWizard-appban a P1-mérő helyi API-ját.";
  @override
  String get koppelStapFronius =>
      "Fronius GEN24-ed van? Nyisd meg az inverter weboldalát, menj a Kommunikáció → Solar API menübe, és kapcsold be. Ha nem megy, kérdezd a telepítőt.";
  @override
  String get koppelApiUit =>
      "A helyi API még ki van kapcsolva.";
  @override
  String get koppelNietBereikbaar =>
      "Nem érhető el. Otthon vagy a wifiden?";
  @override
  String get koppelToestemming =>
      "Használhatja az app az otthoni hálózatot? Kapcsold be a Helyi hálózat lehetőséget: Beállítások → SunMoment.";
  @override
  String get koppelOnbekend =>
      "Ez az eszköz olyan választ ad, amit az app nem ismer. Jó márkát választottál? Akkor küldd el nekünk a lenti tesztjelentést.";
  @override
  String get amKoppelWachtwoordGevraagd =>
      'Ez az eszköz jelszót kér. Az app nem jelentkezik be, ezért most nem tudja kiolvasni.';
  @override
  String get amKoppelWachtwoordInvullen =>
      'Ez az eszköz jelszót vagy tokent kér. Írd be lent, és koppints újra a Teszt gombra.';
  @override
  String get amKoppelBezet =>
      'Az eszköz válaszol, de most más appok olvassák. Próbáld újra egy perc múlva.';
  @override
  String get amKoppelMeterPin =>
      'A WattWächtered még nem kap teljesítményadatot a mérőórádtól. Rajta van a mérőóra optikai portján? Ha még így sem ad semmit, előbb oldd fel a mérőórád PIN-kódját.';
  @override
  String get amKoppelEsphomeNamen =>
      'Az ESPHome-olvasódnak nincs „Power Consumed” és „Power Produced” nevű érzékelője. Az app csak ezeket a neveket olvassa, ahogy a SlimmeLezeren vannak.';
  @override
  String get amKoppelLocalNaam =>
      'Nem működik a névvel? Akkor írd be az IP-címet; a routeredben találod.';
  @override
  String get amKoppelShellyGeenEm =>
      'Ennek a Shellynek nincs olyan energiamérője, amelyet az app kiolvas. Az app ezeket olvassa ki: Shelly EM, 3EM, Pro 3EM, Pro EM és EM Gen3.';
  @override
  String get amKoppelGeenMeterData =>
      'Az eszköz válaszol, de most nem kap adatot a mérőórádtól. Jól csatlakozik a mérőóra portjára? Próbáld újra egy perc múlva.';
  @override
  String get amKoppelHaGeenSensoren =>
      'A Home Assistant válaszol, de az Energia irányítópultod még nem ismer hálózatot, paneleket vagy akkumulátort. Állítsd be őket ott, és koppints újra a Teszt gombra.';
  @override
  String amKoppelTasmotaPad(String paden) =>
      'Az app nem találja ezt az értéket a Tasmota-eszközödben. Ezeket adja: $paden. Írd be valamelyiket a Mért érték mezőbe.';
  @override
  String get koppelGeenThuisAdres =>
      "Ez nem a saját wifid címe. Az app nem küld oda semmit.";
  // WITGOED (21 Dec 2026): Home Connect (devices/home_connect.dart).
  @override
  String get hcTitel =>
      "Háztartási gépek Home Connecttel (béta)";
  @override
  String get hcUitleg =>
      "Bosch, Siemens, Neff, Gaggenau és Constructa gépekhez. Az app látja, mikor végez a mosógéped, a szárítód vagy a mosogatógéped.";
  @override
  String get hcWaarom =>
      "A Home Connect saját oldalán lépsz be, a böngésződben. Az app sosem látja a jelszavadat. A kulcs ezen a telefonon marad. Csak ha bekapcsolod az eszközkulcsok titkosított mentését, kerül a mentésbe, a jelmondatoddal titkosítva. Az app csak akkor indít valamit, ha te koppintasz.";
  @override
  String get hcKoppel =>
      "Home Connect összekapcsolása";
  @override
  String get hcCodeUitleg =>
      "Lépj be a Home Connect oldalán. Kódot kér? Akkor írd be ezt a kódot:";
  @override
  String get hcOpenPagina =>
      "Oldal megnyitása";
  @override
  String get hcKopieerCode =>
      "Kód másolása";
  @override
  String get hcWachten =>
      "Várakozás a belépésedre…";
  @override
  String get hcVerlopen =>
      "A kód lejárt. Próbáld újra.";
  @override
  String get hcGeweigerd =>
      "Nem adtál engedélyt. Semmi sincs összekapcsolva.";
  @override
  String get hcGekoppeld =>
      "Összekapcsolva a Home Connecttel.";
  @override
  String get hcGeenMachines =>
      "A Home Connect nem mutat mosógépet, szárítót vagy mosogatógépet.";
  @override
  String get hcKiesMachine =>
      "Melyik gép ez?";
  @override
  String get hcNietGekozen =>
      "Még nincs kiválasztva. Koppints a választáshoz.";
  @override
  String get hcOntkoppelVraag =>
      "A Home Connect kulcsa lekerül erről a telefonról. A gépeid ebből semmit sem vesznek észre. Az általad adott engedély a Home Connectnél érvényben marad, amíg ott vissza nem vonod.";
  @override
  String hcKlaarOm(String tijd) =>
      "Kész ekkor: $tijd (a géped szerint)";
  @override
  String hcStartOm(String tijd) =>
      "Indul ekkor: $tijd (a géped szerint)";
  @override
  String hcNaAdvies(String duur) =>
      "Ez későbbi a javasoltnál, ennyivel: $duur.";
  @override
  String hcVoorAdvies(String duur) =>
      "Ez korábbi a javasoltnál, ennyivel: $duur.";
  @override
  String get hcZoalsAdvies =>
      "Pontosan a javaslat szerint.";
  @override
  String get hcGeenEindtijd =>
      "A gépednek még nincs befejezési ideje.";
  @override
  String hcZetEindtijd(String tijd) =>
      "Befejezési idő beállítása: $tijd";
  @override
  String hcZetStarttijd(String tijd) =>
      "Indítási idő beállítása: $tijd";
  @override
  String get hcBevestigTitel =>
      "Beállítod a gépet?";
  @override
  String hcBevestigEind(String tijd) =>
      "A géped később indítja a kiválasztott programot, és ekkor lesz kész: $tijd.";
  @override
  String hcBevestigStart(String tijd) =>
      "A mosogatógéped ekkor indítja a kiválasztott programot: $tijd.";
  @override
  String get hcInstellen =>
      "Beállítás";
  @override
  String get hcNietVerbonden =>
      "A géped most nem kapcsolódik a Home Connecthez.";
  @override
  String get hcBedieningUit =>
      "Kapcsold be a gépen a távvezérlést.";
  @override
  String get hcStartUit =>
      "Kapcsold be a gépen a távoli indítást. Kb. 24\u00A0órán át marad bekapcsolva.";
  @override
  String get hcLokaalBezig =>
      "Valaki most a gombokkal kezeli a gépet. Próbáld újra kicsit később.";
  @override
  String get hcNietKlaar =>
      "A géped nem áll készen az indításra. Kapcsold be, és csukd be az ajtót.";
  @override
  String get hcGeenProgramma =>
      "Először válassz programot a gépen.";
  @override
  String get hcGelukt =>
      "Kész. A géped be van állítva.";
  @override
  String hcFout(String tekst) =>
      "A Home Connect ezt jelzi: $tekst";
  @override
  String get hcNietBereikbaar =>
      "A Home Connect most nem érhető el. Próbáld újra később.";
  @override
  String get hcOpnieuwKoppelen =>
      "Az összekapcsolás már nem működik. Kapcsold össze újra a Home Connectet.";
  @override
  String get hcVernieuw =>
      "Újraolvasás";
  @override
  String get hcStaatWacht =>
      "A géped most a kezdési időre vár.";
  @override
  String get hcStaatDraait =>
      "A géped most működik.";
  @override
  String get hcGeenStarttijd =>
      "A géped még nem jelez kezdési időt. Nézd meg a gépen, hogy be van-e állítva az idő.";
  @override
  String get hcNietInAccount =>
      "Ez a gép már nincs a Home Connect-fiókodban.";
  @override
  String hcVoegEerstToe(String machines) =>
      "A Home Connectben: $machines. Előbb add hozzá őket a készülékeidhez az appban.";
  @override
  String get hcOpslagSlot =>
      "A telefonod biztonságos tárhelye most nem olvasható. Oldd fel a telefont, és próbáld újra.";
  @override
  String get hcOntkoppelTitel =>
      "Leválasztod?";
  @override
  String get onlineHomeConnect =>
      "Home Connect: mosógéped, szárítód vagy mosogatógéped (csak tesztverzió)";
  @override
  String get onlineStuurtHomeConnect =>
      "Elküldve: a Home Connect kulcsod, és az idő, amikor beállítod.";
  @override
  String liveOver(String kw) =>
      "Most $kw\u00A0kW a felesleg: jó pillanat bekapcsolni valamit.";
  @override
  String liveVanNet(String kw) =>
      "Most $kw\u00A0kW-ot veszel a hálózatból.";
  @override
  String livePanelen(String kw) =>
      "A paneleid most $kw\u00A0kW-ot termelnek.";
  // Owner, 19 Dec 2026: the car chargers read through evcc.
  @override
  String liveAutoLaadt(String kw) =>
      "Az autód most $kw\u00A0kW-tal töltődik.";
  @override
  String liveAutosLaden(String kw) =>
      "Az autóid most együtt $kw\u00A0kW-tal töltődnek.";
  @override
  String get liveAutoDuurUur =>
      "Ez a töltés most a hálózatból jön, egy drága órában.";
  @override
  String get liveWachtAlsHetKan =>
      "A paneleid most sokkal kevesebbet adnak, mint várható volt. Várj, ha teheted.";
  @override
  String warmtepompNuGemeten(String kw) =>
      "Most mérve: $kw\u00A0kW.";
  @override
  String liveBatterij(int pct) =>
      "Az akkumulátor ${percent(pct)}-on áll.";
  @override
  String get liveBatterijVol =>
      "Az akkumulátor tele van: amit most bekapcsolsz, napenergiával megy.";
  // Grafieken (21 Dec 2026): the charts screen.
  @override
  String get grafiekTitel =>
      "Grafikonok";
  @override
  String get grafiekStroom =>
      "Áram";
  @override
  String get grafiekGisteren =>
      "Tegnap";
  @override
  String get grafiekZon =>
      "Nap, mért";
  @override
  String get grafiekZonVerwacht =>
      "Nap, várható";
  @override
  String get grafiekVanNet =>
      "A hálózatból";
  @override
  String get grafiekNaarNet =>
      "A hálózatba";
  @override
  String get grafiekHuis =>
      "Ház";
  @override
  String get grafiekHuisUitleg =>
      "A ház fogyasztása számolt érték: hálózat plusz nap plusz akkumulátor.";
  @override
  String get grafiekBesteUren =>
      "Legjobb órák";
  @override
  String get grafiekPrijzen =>
      "Áramárak";
  @override
  String get grafiekPrijsZonderBedrag =>
      "A magasabb drágább. Összegeket akkor látsz, ha megadod a saját kWh-árad.";
  @override
  String get grafiekPrijsOnderNul =>
      "A vonal alatt az ár nulla alatt van.";
  @override
  String get grafiekBatterij =>
      "Akkumulátor";
  @override
  String get grafiekApparaten =>
      "Készülékek";
  @override
  String get grafiekAuto =>
      "Autótöltés";
  @override
  String get grafiekWarmtepomp =>
      "Hőszivattyú";
  @override
  String get grafiekPerDag =>
      "Naponta";
  @override
  String get grafiek7Dagen =>
      "7 nap";
  @override
  String get grafiek30Dagen =>
      "30 nap";
  @override
  String get grafiekAlleenOpen =>
      "Mérve, amíg az app nyitva volt.";
  @override
  String get grafiekGeenMeting =>
      "A mért grafikonok akkor jelennek meg, ha összekapcsolsz egy mérőt, invertert vagy akkumulátort.";
  @override
  String get grafiekNogNiets =>
      "Még nincs mit mutatni.";
  @override
  String grafiekSemZon(String kw, String tijd) =>
      "Nap: legmagasabb $kw, $tijd.";
  @override
  String grafiekSemNet(String vanNet, String naarNet) =>
      "A hálózatból $vanNet, a hálózatba $naarNet.";
  @override
  String grafiekSemBatterij(String nu, String laag, String hoog) =>
      "Akkumulátor most $nu, legalacsonyabb $laag, legmagasabb $hoog.";
  @override
  String grafiekSemApparaat(String naam, String kw, String kwh) =>
      "$naam: legmagasabb $kw, ma $kwh.";
  @override
  String grafiekSemDagen(String zon, String vanNet, String naarNet) =>
      "Nap $zon, a hálózatból $vanNet, a hálózatba $naarNet.";
  @override
  String get grafiekNu =>
      "Most";
  @override
  String get grafiekGoedkoopsteUur =>
      "Legolcsóbb óra";
  @override
  String get grafiekDeelsGemeten =>
      "Részben mért";
  @override
  String grafiekZelfGebruikt(String pct) =>
      "$pct saját felhasználás";
  @override
  String get grafiekGemiddeldPerDag =>
      "Napi átlag";
  @override
  String get grafiekGemiddeld =>
      "Átlag";
  @override
  String get grafiekSamenVandaag =>
      "Összesen ma";
  @override
  String get grafiekTotNu =>
      "Eddig";
  @override
  String get grafiekNietGemeten =>
      "Nem mért";
  @override
  String get grafiekToonTabel =>
      "Megjelenítés táblázatként";
  @override
  String get grafiekVerbergTabel =>
      "Táblázat elrejtése";
  @override
  String get grafiekKTijd =>
      "Idő";
  @override
  String get grafiekKDag =>
      "Nap";
  @override
  String liveGemetenDoor(String bron, String tijd) =>
      "Mérte: $bron, $tijd";
  // R9B (review 9, 14 November 2026)
  @override
  String rekenhulpSaldeert(String? kosten, String? later, int? vanaf) {
    final nu = kosten == null
        ? "Amíg szaldós elszámolásod van, az időpont nem hoz pénzt."
        : "Amíg szaldós elszámolásod van, a saját felhasználás csak a betáplálási költséget éri: kWh-nként ${approx(kosten)}.";
    if (later == null || vanaf == null) return nu;
    return "$nu $vanaf. január 1-jétől a saját felhasználás kWh-nként ${approx(later)} összeggel többet ér, mint a betáplálás.";
  }
  @override
  String opDag(int weekday) => const ['hétfőn', 'kedden', 'szerdán', 'csütörtökön', 'pénteken', 'szombaton', 'vasárnap'][weekday - 1];
  @override
  String get telefoonBlokkeertMeldingen => "A telefonod letiltja a SunMoment értesítéseit.";
  @override
  String get betalingNogVerwerkt => "A fizetés még feldolgozás alatt van. Ez eltarthat egy ideig.";
  @override
  String get betalingNogVerwerktVervolg =>
      "Nem kell újra fizetned. Később koppints erre: „$opnieuwKijken”.";
  @override
  String get opnieuwKijken => "Újra megnézem";
  @override
  String get winkelBezig => "Folyamatban, egy pillanat…";
  @override
  String get terugbetaaldTekst => "A teljes verzió ki van kapcsolva: az áruház már nem mutatja a vásárlásodat. Ez visszatérítés után történik, vagy ha az áruházban egy másik fiók van bejelentkezve.";
  // R9B end
  // R8B (review 8, 14 November 2026)
  @override
  String get prijsRestVlak => "Ma már nem számít az időpont.";
  @override
  String prijsMorgenGoedkoop(String venster) => "Holnap olcsó: $venster.";
  @override
  String get geenWeerbericht => "Nincs időjárás-előrejelzés";
  @override
  String get geenWeerberichtTekst => "Ha újra elérhető, látod a legjobb időpontodat.";
  @override
  String get meldTochThuistijd => "Értesíts mégis, otthoni idő szerint";
  @override
  String meldingenTijdThuis(String plaats) => "Az értesítések $plaats ideje szerint jönnek.";
  @override
  String ogKrapMorgen({required bool washToday}) =>
      washToday ? "Holnaptól szűkös lesz az akkumulátor. Inkább ma moss." : "Holnaptól szűkös lesz az akkumulátor.";
  @override
  String actieGeregeld(String apparaat) =>
      // Review 14 #5: one word for "I did it".
      actieAangezet(apparaat);
  // R7B (review 7, gebruiksgemak, 14 November 2026)
  @override
  String gelijkeDagen(String woord, int weekday) =>
      "Holnaptól: $woord ${const ['hétfőig', 'keddig', 'szerdáig', 'csütörtökig', 'péntekig', 'szombatig', 'vasárnapig'][weekday - 1]}.";
  @override
  String get zonKomtNietOp => "A nap ezekben a napokban nem kel fel itt.";
  @override
  String get gebruikGoedkopeUren => "Használd az olcsó órákat.";
  @override
  String wachtTot(int weekday, {required bool isTomorrow}) =>
      isTomorrow ? "Várj holnapig." : "Várj ${const ['hétfőig', 'keddig', 'szerdáig', 'csütörtökig', 'péntekig', 'szombatig', 'vasárnapig'][weekday - 1]}.";
  @override
  String moetHetVandaag(String venster, {required bool isToday}) =>
      isToday ? "Ma kell? $venster." : "Holnap kell? $venster.";
  @override
  String proefEenRegel(int dagen) =>
      "$dagen nap ingyen, utána egyszeri fizetés, ha szeretnéd.";
  @override
  String get kiesEerstPlaats => "Előbb válaszd ki a településed.";
  @override
  String get kiesPlaatsUitLijst => "Koppints a településedre a listában.";
  @override
  String get zonVoorbijVandaag => "A mai napsütésnek vége.";
  @override
  String get zonnigsteUrenVoorbij => "A mai legnaposabb órák már elmúltak.";
  @override
  String nogGratis(int days) => "Még $days nap ingyen";
  @override
  String get weerKort => "Időjárás: Német Meteorológiai Szolgálat (DWD)";
  @override
  String get prijsRedenMinstDuur => "A legolcsóbb megfelelő időpont.";
  @override
  String get jaMeldHetMe => "Igen, szólj";
  @override
  String get eenPrijsAnders =>
      "Másik szerződés? Itt módosíthatod.";
  @override
  String get alElders => "Máshol már használod a SunMomentet?";
  // end R7B
  // KF (kernflow B7 least dear heading, B8 country questions, 14 November 2026)
  @override
  String get minstDuur => "Legkevésbé drága";
  @override
  String landVraagTarief(String naam, String uren) =>
      "Ez a tarifád: $naam? Olcsó: $uren.";
  @override
  String get landVraagDureUren =>
      "Nálad drágább az áram bizonyos órákban?";
  // KD (kernflow round B, last items, 14 November 2026)
  @override
  String get morgenMinderZon => "Holnap kevesebb lesz a napsütés.";
  @override
  String get rekenhulpTitel => "Mennyit ér a saját áramod?";
  @override
  String get rekenhulpUitleg => "Írd be, mennyibe kerül egy kWh a hálózatból, és mennyit kapsz egy visszatáplált kWh-ért. Így látod, mennyit ér egy kWh a saját tetődről.";
  @override
  String get zelfGebruikGeenWinst => "A tarifáddal a saját fogyasztás nem takarít meg pénzt. Az időpont nem számít.";
  @override
  String get zonVerkochtPrijsTelt =>
      "Itt a napáramod többet hoz, ha betáplálod a hálózatba. Ezért az app a készülékeidet a legolcsóbb órákra tervezi, nem a napsütéses órákra.";
  @override
  String get boilerOpPrijs =>
      "Bojler: hagyd a legolcsóbb órákban fűteni, ne a napsütéses órákban. A napáramod többet hoz, ha betáplálod a hálózatba.";
  @override
  String get zonGelijkPrijsTelt =>
      "Itt a napáramod legalább ugyanannyit hoz, ha betáplálod a hálózatba. Ezért az app a készülékeidet a legolcsóbb órákra tervezi, nem a napsütéses órákra.";
  @override
  String get boilerOpPrijsGelijk =>
      "Bojler: hagyd a legolcsóbb órákban fűteni, ne a napsütéses órákban. A napáramod legalább ugyanannyit hoz, ha betáplálod a hálózatba.";
  @override
  String get zonAllesVerkocht =>
      "Az összes napáramodat eladják. Amit otthon használsz, a hálózatból jön. Az időpont nem számít a számládon.";
  @override
  String zonNettoLiever({String? rond}) =>
      "Itt a hálózatba betáplált áram többet hoz, mint amennyibe a hálózati áram kerül. Inkább akkor kapcsold be a készülékeidet, amikor nem süt a nap a paneleidre, például napnyugta után${rond == null ? '' : ' ($rond körül)'}.";
  @override
  String get widgetNaZonsondergang => 'Inkább napnyugta után';
  @override
  String autoMorgenZon(String kwh) =>
      "Holnap a tetőd kb. $kwh\u00A0kWh-t ad az autónak. Éjjel csak annyit tölts, amennyi holnap reggel kell.";
  @override
  String kleinApparaat(String id) => switch (id) { 'ebike' => "e-bicikli", 'laptop' => "laptop", 'phone' => "telefon vagy powerbank", 'tools' => "szerszámakkuk", 'mower' => "robotfűnyíró", _ => id };
  @override
  String get kleineApparatenVraag => "Mit töltesz szívesen napárammal?";
  @override
  String get kleineApparatenUitleg => "A Ma képernyő ekkor megmutatja, mikor adnak a paneleid elég áramot hozzá. A töltők teljesítménye becslés.";
  @override
  String kleinApparaatWatt(int lo, int hi) => approx('$lo\u2060–\u2060${watt(hi)}');
  @override
  String kleineApparatenMoment(String van, String tot, List<String> namen) =>
      "$van és $tot között a panelek elég áramot adnak ehhez: ${namen.join(', ')}.";
  @override
  String get balkonsetKnop => "Erkélyes napelem";
  @override
  String get salderenKlopt => "Így van";
  @override
  String get salderenAnders => "Nálam ez másképp van";
  @override
  String get salderenToch => "Mégis a saját napenergiádról szeretnéd működtetni?";
  @override
  String get salderenDagzinAan => "Mutasd a legjobb időpontot";
  @override
  String get huisgenootVraag => "Nem egyedül laksz? Kapcsold össze a telefonodat azzal, aki veled él: így mindketten látjátok, mi megy már.";
  @override
  String get autoThuisVraag => "Mikor van otthon az autó napközben?";
  @override
  String get autoAlleenWeekend => "Csak hétvégén";
  @override
  String wachtTotDag(String dag, {required bool isToday}) =>
      isToday ? "Ma kevés a napsütés. Jobb nap: $dag." : "Holnap kevés a napsütés. Jobb nap: $dag.";
  @override
  String batterijNietGerekend(String waar) => "Házi akkumulátor nélkül számolva. Van ilyened? Add meg itt: $waar.";
  @override
  String salderenZin(String plaats) =>
      "$plaats területén általában szaldós elszámolás van: amit visszatáplálsz, levonják abból, amit vételezel. Az időpont így keveset változtat a számládon.";
  // end KD
  // KC (kernflow round B, rest, 14 November 2026)
  @override
  String get wanneerVraag => 'Mikor szeretnéd megtudni?';
  @override
  String get wanneerOchtend => 'Reggel';
  @override
  String get wanneerAvond => 'Előző este';
  @override
  String get wanneerMoment => 'Amikor itt az ideje';
  @override
  String get wanneerAllebei => 'Reggel és előző este';
  @override
  String get wanneerMomentUitleg => 'Az értesítés akkor jön, amikor be kell kapcsolni a készüléket.';
  @override
  String get kanaalDag => 'Napi értesítés';
  @override
  String get kanaalDagUitleg => 'A legjobb időpont a készülékeidnek';
  @override
  String get stilVraag => 'Az app egy kicsit elcsendesedett, mert egy ideje nem nyitottad meg. Távol voltál?';
  @override
  String get stilTerug => 'Igen, visszajöttem';
  @override
  String get stilGeen => 'Inkább ne legyen értesítés';
  @override
  String get ietsAnders => 'Valami más?';
  @override
  String get balkonsetTelt => 'Az erkélyes napelem is számít.';
  @override
  String weinigZonGoedkoop(String venster, {required bool isToday}) =>
      isToday ? 'Ma kevés a napsütés. Olcsó: $venster.' : 'Holnap kevés a napsütés. Olcsó: $venster.';
  @override
  String get proefVoorbijGrijs => 'A próbaidőszakod lejárt. Ma nem maradsz le semmiről: kevés a napsütés.';
  // end KC
  // KB (kernflow round B, 14 November 2026)
  @override
  bool get kleinNaDubbelePunt => true;
  @override
  String redenZon(String window) => 'Napsütés $window.';
  @override
  String redenWisselend(String window) => 'Részben napos: $window.';
  @override
  String meldingLaterStart(String tijd) =>
      'Később állítod be? Válaszd azt a beállítást, amellyel $tijd körül indul.';
  @override
  String laatRondStarten(String tijd) => 'Indítsd $tijd körül';
  @override
  String get timerWeetNietUitleg =>
      'Nem tudod, milyen időzítője van a gépnek? Az app megmondja, mikor induljon.';
  @override
  String regelTimerAanname(String uren) =>
      'Az app ilyen időzítővel számol: legfeljebb $uren előre.';
  // end KB
  // KA (kernflow round A, 13 November 2026): "Meer" on Today, the
  // six groups of Settings, the tips under "Meer".
  @override
  String get meerKnop => 'Több';
  @override
  String get grpPlaatsPanelen => 'Hely és panelek';
  @override
  String get grpMeldingenThuis => 'Értesítések és otthon';
  @override
  String get tipsTitel => 'Tippek';
  // RB (rule book, 13 November 2026)
  @override
  String get terugleverenLoontMeer =>
      'Itt a napáramodért többet kapsz, mint amennyibe a hálózati áram kerül. Így a saját felhasználás nem hoz pénzt. Ezért az app nem mutat összeget.';
  @override
  String get maandBlokken =>
      'Itt az árad attól függ, mennyi áramot használsz havonta, nem az időponttól.';
  @override
  String get gratisTot24Kwh =>
      'Ezekben az órákban naponta legfeljebb 24\u00A0kWh ingyenes. Felette a többi óra legolcsóbb díját fizeted. Nézd meg a szerződésedben.';
  // R5-B (user test of 13 November 2026)
  @override
  String eersteWeekSaldeert(String kop, int jaar) =>
      "$jaar-ig még szaldós elszámolásod van. Addig az időpont keveset változtat a számládon. Utána: $kop.";
  @override
  String tariefTerugSaldeert(int jaar) =>
      "$jaar-ig még szaldós elszámolásod van. A „$tariefTerugKort” mezőnél add meg, mennyit fizet a szolgáltatód kWh-nként a visszatáplált áramért. Ez $jaar elejétől számít. Nem tudod? Hagyd üresen a mezőt.";
  @override
  String gebruiktKwh(String kwh) =>
      "${approxStart(withKwh(kwh))} fogyasztás";
  @override
  String extraTijdstipKwh(String kwh) =>
      "Ebből $kwh az időpont miatti többlet";
  @override
  String waaromGebruikt(String kwh) =>
      "Ez az indítás $kwh áramot fogyaszt.";
  @override
  String nuNogZon(int pct) => pct >= 90
      ? "Ha most bekapcsolod, teljesen napenergiával megy."
      : pct >= 50
          ? "Ha most bekapcsolod, nagyrészt napenergiával megy."
          : "Ha most bekapcsolod, részben napenergiával megy.";
  @override
  String get faqTitel =>
      "Gyakori kérdések";
  @override
  String get faqNietErbij =>
      "Nincs itt a kérdésed? Küldj nekünk üzenetet.";
  @override
  String get faqAlleenEngels =>
      "Ezek a válaszok egyelőre angolul olvashatók.";
  @override
  String get aannameThuis =>
      "Az app abból indul ki, hogy napközben van otthon valaki.";
  @override
  String kloptNietPad(String a, String b) =>
      "Nem így van? Módosítsd itt: $a → $b.";
  @override
  String get perWeekAanname =>
      "Ezek szokásos számok; nem te adtad meg őket. Nem stimmel? Koppints erre: „$voorstelAanpassen”.";
  @override
  String get perWeekUitleg =>
      "Ezekkel a számokkal az app minden készülékhez kiválasztja a hét legnaposabb napjait. A mai terv ettől nem változik. A gondolatjel (–) azt jelenti: még nincs szám, ezért ahhoz a készülékhez nincs heti javaslat.";
  @override
  String get tijdAanpassen =>
      "Idő módosítása";
  @override
  String get anderMoment =>
      "Más időpontban indítva";
  @override
  String get anderMomentUitleg =>
      "Válaszd ki az időt. Az app annak a pillanatnak a napsütését számolja.";
  @override
  String dagMeesteZon(String venster) =>
      "A legtöbb napsütés $venster körül várható.";
  @override
  String get dagPlanKomt =>
      "Az időpontos terv előző nap érkezik, a „$morgen” fülön.";
  @override
  String get zonKaartWaarom =>
      "Napelem nélkül a nap nem változtat a számládon. Az app nem tudja, lesz-e eső.";
  @override
  String get plaatsGeenPostcode =>
      "Irányítószámra nem lehet keresni. Írd be a településed vagy egy közeli nagyobb település nevét.";
  @override
  String get dakPlatUitleg =>
      "$dakPlat: lapos tetőn, állványon megdöntve. $dakPlatLiggend: a panelek tényleg laposan fekszenek.";
  @override
  String widgetStart(String tijd) =>
      "indulás $tijd";
  @override
  String get eenHuisgenoot =>
      "valaki a háztartásból";
  @override
  String get terugOpDieTelefoon =>
      "Visszavonni csak azon a telefonon lehet.";
  @override
  String get zelfInvullen =>
      "Nem, magam töltöm ki";
  @override
  String get proefAppleVraagt =>
      "Az Apple ezután egy ingyenes vásárlás megerősítését kéri. Nem fizetsz semmit.";
  @override
  String proefStartIosLater(int dagen) =>
      "iPhone-on és iPaden te indítod a próbaidőszakot, a „${proefStartKnop(dagen)}” gombbal itt: $instellingen → $volledigTitel. Soha nem történik automatikus fizetés.";
  // end R5-B
  // R5-A (owner, 13 November 2026): money back within 14 days.
  @override
  String get geldTerugAndroid =>
      "Írj nekünk itt: $instellingen → $grpHulp → $feedbackTitel.";
  // R4-A (review 6, deferred from round 3: §11.12, §2.5, §13.6, §3.6, §2.13).
  @override
  String get bekijkVolledig =>
      "A teljes verzió megtekintése";
  @override
  String get typJePlaats =>
      "Írd be a településed";
  @override
  String get geenGpsRegel =>
      "Az app nem kéri a helyadataidat. Csak írd be a településed.";
  @override
  String get huisgenootStart =>
      "Valaki a háztartásból már használja a SunMomentet? Olvasd be vagy illeszd be a kódot";
  @override
  String get huisgenootStartGeen =>
      "Össze vagy kapcsolva. A háztartásod beállításai még nincsenek itt. Válaszolj itt a kérdésekre.";
  @override
  String get huisgenootStartOffline =>
      "Nincs internet. Próbáld újra később, vagy válaszolj magad a kérdésekre.";
  @override
  String herinnerMeOm(String tijd) =>
      "Emlékeztess ekkor: $tijd";
  @override
  String herinneringGezet(String tijd) =>
      "Ekkor kapsz értesítést: $tijd.";
  @override
  String get gewoneDagLabel =>
      "Nincs időjárás-előrejelzés: ez egy átlagos nap az évnek ebben a szakában.";
  @override
  String get verwachtingTeOud =>
      "A legutóbbi előrejelzésed háromnál több napos, ezért már nem használjuk.";
  // R4-A end
  // R3-D begin (review 6 round 3: Today and the first minute; §2, §3, §4, §25.4).
  @override
  String timerOpKlaar(String uren, String tijd) =>
      "Időzítő: $uren · $tijd körül kész";
  @override
  String timerOpStart(String uren, String tijd) =>
      "Időzítő: $uren · indulás $tijd körül";
  @override
  String get andersMenu =>
      "Más időpont";
  @override
  String geenMeldingKlopt(String? dag) =>
      dag == null
          ? "Ma nincs értesítés: ez így rendben van. Egy elég napos napon az app újra jelentkezik."
          : "Ma nincs értesítés: ez így rendben van. Az app az első elég napos napon újra jelentkezik. Várhatóan: $dag.";
  @override
  String get exportWeetJe =>
      "Tudod, mennyi áramot tápláltál vissza tavaly a hálózatba? Akkor az app pontosabban számol.";
  @override
  String get invullen =>
      "Kitöltés";
  @override
  String get welkomKlein =>
      "Nincs fiók · néhány rövid kérdés";
  @override
  String get instellingenBewaard =>
      "A beállításaid el vannak mentve.";
  @override
  String waaromEenvoudig({required bool bijnaAlles}) =>
      "Ilyenkor sok napfény éri a paneleidet. Így ez az indítás ${bijnaAlles ? 'szinte teljesen' : 'nagy részben'} a saját áramodról megy.";
  // R3-D end
  // R3-F begin (review 6 round 3: §11.14, §13.4, §13.5, §13.7, §22.9).
  @override
  String get feedbackIdeeSjabloon =>
      "Ez hiányzik (tegyél x-et a zárójelbe):\n[ ] óránkénti árak az országomban\n[ ] a házi akkumulátor töltése a hálózatról\n[ ] valami más:\n";
  @override
  String get huisNogEenTelefoon =>
      "Még egy telefon összekapcsolása";
  @override
  String get huisWatGedeeld =>
      "Mi van megosztva?";
  @override
  String get huisTelefoonNaam =>
      "Mi a neve ennek a telefonnak?";
  @override
  String get huisTelefoonNaamUitleg =>
      "Ezt a nevet csak a háztartásod látja. Például: Anna.";
  @override
  String huisGekoppeldMet(String namen) =>
      "Összekapcsolva: $namen";
  @override
  String get nieuweTelefoonTitel =>
      "Még hátravan ezen a telefonon";
  @override
  String get nieuweTelefoonUitleg =>
      "Néhány dolog nem kerül át a fájllal. Itt elintézheted őket.";
  @override
  String get nieuweTelefoonHuis =>
      "Össze volt kapcsolva a háztartásod? Ha még lehet, előbb válaszd le a régi telefonodat. Utána kapcsold össze újra ezt a telefont.";
  @override
  String get nieuweTelefoonHuisKnop =>
      "Telefon összekapcsolása";
  // R3-F end
  // R3-C (review 6 round 3, §7.3-7.9, §8.1-8.6, §1.11, §1.39, §1.42):
  // price advice, feed-in per hour, the car, boiler and heat pump.
  @override
  String salderingStraks(DateTime eind) =>
      "${maandNaam(eind.month)[0].toUpperCase()}${maandNaam(eind.month).substring(1)} ${eind.day}. napjától kevesebbet kapsz a hálózatba táplált áramért. Akkor segít neked a legtöbbet ez az app.";
  @override
  String prijsPiek(String venster, {required bool isToday}) =>
      "Az áram ${isToday ? 'ma' : 'holnap'} $venster sokkal drágább a szokásosnál.";
  @override
  String prijsVlak({required bool isToday}) =>
      "${isToday ? 'Ma' : 'Holnap'} alig számít az időpont.";
  @override
  String prijsNegatiefZon(String van, String tot) =>
      "$van és $tot között a betáplálás pénzbe kerül neked. Akkor használj el magad, amennyit csak tudsz.";
  @override
  String get uurWilIk =>
      "Jelezd, hogy szeretnéd";
  @override
  String get contractCheckAuto =>
      "Az autó nincs beleszámolva. Nálad valószínűleg az jelenti a legnagyobb különbséget.";
  @override
  String get contractCheckGroot =>
      "A házi akkumulátor és a hőszivattyú nem számít bele. Az eredmény csak a mosógépre, a mosogatógépre és a szárítóra vonatkozik.";
  @override
  String get tariefStaatOp =>
      "Az éves elszámolásodon találod.";
  @override
  String tariefResultaat(String gap) =>
      "A saját felhasználás most kWh-nként ${approx(gap)} összeggel többet ér, mint a betáplálás.";
  @override
  String get exportPerUur =>
      "A betáplált áramért óránként más árat kapok";
  @override
  String get exportPerUurUitleg =>
      "Az app ekkor óránként a tőzsdei árral számol. A szolgáltatód díjait és felárait az app nem ismeri: az összeg becslés. Fix árat kapsz a betáplált áramért? Akkor hagyd kikapcsolva.";
  @override
  String get uurTerugGeenBedrag =>
      "A betáplált áramért óránként más árat kapsz. Az app csak a mai napra tudja kiszámolni az összeget, a mai árakkal és a saját kWh-áraddal. Ezért itt kWh-t látsz, nem összeget.";
  @override
  String somUurTerug(String gap) =>
      "A betáplált áramért óránként más árat kapsz. Az app egy szokásos napszakkal hasonlít össze: a saját árad napi átlaga mínusz a tőzsdei ár a napos órákban, aszerint súlyozva, mennyi nap süt akkor. Ma ez $gap\u00A0kWh-nként. A szolgáltatód betáplálási díjait az app nem ismeri.";
  @override
  String get tariefKostenHoe =>
      "Hogyan fizeted a visszatáplálási költséget?";
  @override
  String get tariefKostenPerKwh =>
      "kWh-nként";
  @override
  String get tariefKostenVast =>
      "Fix összeg havonta vagy sávonként";
  @override
  String get tariefKostenVastUitleg =>
      "A fix összeget az app nem számolja bele egy-egy indításba: egy mosás napenergiával nem változtat rajta. Ha kevesebbet táplálsz be, alacsonyabb sávba kerülhetsz.";
  @override
  String autoRest(String kwh, {String? from, String? to}) =>
      from == null || to == null ? "A többi (${approxKwh(kwh)}) a hálózatból jön." : "A többi (${approxKwh(kwh)}): $from és $to között.";
  @override
  String get autoOp1FaseMeer =>
      "1 fázison több jön a tetődről.";
  @override
  String autoWeinigZon(String from, String to, {required bool today}) =>
      "Autó: ${today ? 'ma' : 'holnap'} kevés napsütés marad. Mégis töltened kell? $from és $to között van a legtöbb napsütés.";
  @override
  String get ampMinUitleg =>
      "Nem tudod csökkenteni a töltőáramot? Akkor válaszd ugyanazt, mint fent.";
  @override
  String get autoDeelsNet =>
      "Egy része a hálózatból jön.";
  @override
  String get autoZelf =>
      "Igen, a töltőm magától intézi";
  @override
  String warmtepompProgramma(String from, String to) =>
      "Meleg víz: állítsd a hőszivattyú melegvíz-programját $from⁠–⁠$to közé.";
  @override
  String get warmtepompTemperatuur =>
      "Az app választotta: olyan napon, amelyre van előrejelzés, a hőmérséklet számít. 18\u00A0°C-tól az app semmivel sem számol, fagyban a teljes teljesítménnyel, a kettő között egy részével.";
  @override
  String autoNietThuis(String from, String to, int amps) =>
      "Mégis otthon áll az autó? Akkor $from és $to között, $amps\u00A0A-rel.";
  // end R3-C
  // R3-B (review 6 round 3, §1.38, §6.5-6.8, §9.4, §9.7, §10.1-10.2, §25.7):
  // home battery, off-grid, balcony set, the assumptions screen.
  @override
  String accuRegel(String kwh, {String? tot, bool ochtend = false}) =>
      "Az akkud: ma este ${approxKwh(kwh)}${ochtend ? ', reggelig elég' : tot == null ? '' : ', kb. $tot-ig elég'}";
  @override
  String accuVolRond(String tijd) =>
      "Az akkud $tijd körül megtelik. Utána a felesleges napenergia a hálózatba megy: ez a legjobb pillanat a gépeidnek.";
  @override
  String get accuVangtAlles =>
      "Az akkud nem telik meg, és mindent felvesz. Ilyenkor az időpont keveset számít.";
  @override
  String accuNietVol(String kwh) =>
      "Az akkud nem telik meg: a napenergiád ${approxKwh(kwh)}-t tölt bele. Amit napközben indítasz, az közvetlenül a tetőről megy.";
  @override
  String accuAutoBoiler(String kwh, {bool car = true, bool boiler = true}) =>
      // update 4 (#16): only what the home has.
      car == boiler
          ? "Az autó és a bojler előbb elhasznál ${approxKwh(kwh)} napenergiát. Ez nem kerül az akkudba."
          : car
              ? "Az autó előbb elhasznál ${approxKwh(kwh)} napenergiát. Ez nem kerül az akkudba."
              : "A bojler előbb elhasznál ${approxKwh(kwh)} napenergiát. Ez nem kerül az akkudba.";
  @override
  String get omvormerGrens =>
      "Az invertered legfeljebb ennyit ad";
  @override
  String get omvormerGrensUitleg =>
      "Üres = nincs korlát. A teljesítmény az inverteren vagy az appjában áll.";
  @override
  String omvormerVeelMeer(String panels) =>
      "Ez sokkal több, mint a napelemeid együtt ($panels). Jó a szám? Egy elírás minden előrejelzésbe beleszámít.";
  @override
  String omvormerVeelMinder(String panels) =>
      "Ez sokkal kevesebb, mint a napelemeid együtt ($panels). Jó a szám? Az app napos napon sem számol ennél többel.";
  @override
  String get basisVerbruik =>
      "Az otthonod mindig kb. ennyit fogyaszt";
  @override
  String leegIsAanname(String v) =>
      "Üres = $v (az app választotta).";
  @override
  String get avondVerbruik =>
      "Az otthonod este kb. ennyit fogyaszt";
  @override
  String get boilerVermogen =>
      "A bojlered teljesítménye";
  @override
  String get ogWegVerbruik =>
      "Ha távol vagyok, naponta";
  @override
  String balkonMoment(String van, String tot, String watt) =>
      "$van és $tot között a készleted ${approx(watt)} teljesítménnyel többet ad, mint amennyit az otthonod fogyaszt. Jó pillanat: töltésre vagy egy legfeljebb $watt teljesítményű gépre.";
  @override
  String get balkonAllesZelf =>
      "Amit a készleted ma ad, azt az otthonod már maga elhasználja (hűtő, router). Nem kell hozzá semmit tervezned.";
  @override
  String get aannamesTitel =>
      "Mivel számol az app?";
  @override
  String get aannameEigen =>
      "Az app választotta";
  @override
  String get aannameZelf =>
      "Megadva";
  @override
  String aannameHuis(String thuis, String weg) =>
      "Az otthonod gépek nélkül: $thuis, ha valaki otthon van, $weg, ha senki sincs otthon, és éjjel.";
  @override
  String aannameOmvormer(String? kw) =>
      kw == null ? "Inverter: nincs megadva korlát. Az app a paneleid teljesítményével számol." : "Inverter: legfeljebb $kw kW.";
  @override
  String aannameVerlies(int pct) =>
      "A paneleid áramának ${percent(pct)}-a elvész a kábelekben, az inverterben és a paneleken lévő szennyeződés miatt. Ez a PVGIS (Európai Bizottság) alapértéke.";
  @override
  String aannameBoiler(String kw, String duur) =>
      "Bojler: $kw kW, naponta $duur.";
  @override
  String aannameStekkerset(String watt, {bool limit = false}) =>
      limit
          ? "Erkélyes napelem: nincs megadva teljesítmény. Az app $watt értékkel számol. Ez az erkélyes napelemek határa, nem a saját készleted teljesítménye."
          : "Erkélyes napelem: legfeljebb $watt.";
  // Balcony set and the rules per country (24 December 2026).
  @override
  String stekkerHooguitHier(int watts) =>
      "Itt a készleted összesen legfeljebb $watts wattot adhat le.";
  @override
  String get stekkerRegelsVerschilt =>
      "Hogy hány watt megengedett, és hogy magad csatlakoztathatod-e, országonként eltér.";
  @override
  String get stekkerRegelsKnop =>
      "Nézd meg a szabályokat ott, ahol élsz";
  @override
  String aannameStekkersetOnbekend(String watt, {bool usual = true}) =>
      "Erkélyes napelem: nincs megadva teljesítmény. Az app $watt értékkel számol${usual ? ', ez a szokásos méret' : ''}. Hogy hány watt megengedett, az országonként eltér.";
  @override
  String get aannameBron =>
      "Szám forrással";
  @override
  String aannameOverdagThuis(bool? overdag, String? terug) =>
      "Napközben otthon: ${overdag == null ? 'naponta más' : overdag ? 'igen' : 'nem'}.${terug == null ? '' : " Újra otthon $terug körül."}";
  @override
  String kwhVaatwasser(String kwh) =>
      "Az app egy mosogatógépes mosogatást kb. $kwh\u00A0kWh-nak számol.";
  @override
  String kwhDroger(String kwh) =>
      "Az app egy szárítógépes szárítást kb. $kwh\u00A0kWh-nak számol.";
  @override
  String get linkNietOpen =>
      "A link nem nyílt meg. A cím most a vágólapodon van.";
  @override
  String get controleTitel =>
      "Így ellenőrizheted magad";
  @override
  String get controleOpbrengst =>
      "Napi termelés: hasonlítsd össze az invertered appjával.";
  @override
  String get controleNet =>
      "Kevesebb betáplálás: nézd meg a mérőóra állását.";
  @override
  String get controleBesparing =>
      "Megtakarítás: ez becslés. Nem lehet megmérni.";
  // end R3-B
  // R3-E (review 6 round 3, §12.1-12.7, §14.7, §15.2, §15.4): Settings
  // changes with undo, start over, the glossary.
  @override
  String get instellingenMeteenBewaard =>
      'Amit itt megváltoztatsz, azonnal mentjük.';
  @override
  String get planVerandertVraag =>
      'A terved megváltozik. Folytatod?';
  @override
  String get doorgaanKnop =>
      'Folytatás';
  @override
  String gewijzigd(String wat) =>
      'Módosítva: $wat';
  @override
  String get ongedaanGemaakt =>
      'Visszavonva.';
  @override
  String get paneelMinder =>
      'Eggyel kevesebb panel';
  @override
  String get paneelMeer =>
      'Eggyel több panel';
  @override
  String keerMinderPerWeek(String apparaat) =>
      '$apparaat: hetente eggyel kevesebbszer';
  @override
  String keerMeerPerWeek(String apparaat) =>
      '$apparaat: hetente eggyel többször';
  @override
  String get anderDakVraag =>
      'Másik tető is?';
  @override
  String get anderDakJa =>
      'Igen, másik tető';
  @override
  String get zelfdePanelen =>
      'Nem, ugyanazok a panelek';
  @override
  String get vorigeInstellingenTerug =>
      'Korábbi beállítások visszaállítása';
  @override
  String get vorigeInstellingenUitleg =>
      'Visszakapod az átvétel előtti beállításokat. Ez 24 órán át lehetséges.';
  @override
  String get terugzetten =>
      'Visszaállítás';
  @override
  String get allesWissen =>
      'Minden törlése és újrakezdés';
  @override
  String get nietAllesGewist =>
      'Nem sikerült mindent törölni. Próbáld újra.';
  @override
  String get allesWissenUitleg =>
      'A beállításaid és a megtakarításod eltűnik erről a telefonról. A vásárlásod megmarad.';
  @override
  String get wissenKnop =>
      'Törlés';
  @override
  String get nlVoorlichting =>
      'holland fogyasztói tájékoztató';
  @override
  String get woordenlijstTitel =>
      'Szójegyzék';
  @override
  String get paarDagenWeg =>
      'Néhány napig nem vagyok itthon…';
  @override
  List<(String, String)> get woordenlijst => const [
        ('Szaldós elszámolás',
            'A betáplált áramot beszámítják a hálózatból vett áramba.'),
        ('Visszatáplálási költség',
            'Amit a szolgáltatód a betáplált áramért felszámít.'),
        ('Wp és kWp',
            'Wattpeak (csúcsteljesítmény): ennyit ad egy napelem egy szabványos vizsgálatban erős napsütésben (1000\u00A0W/m², 25\u00A0°C). A szabadban általában kicsit kevesebb, hideg, tiszta napon néha több. 1 kWp = 1000 Wp.'),
        ('Inverter',
            'A készülék, amely a panelek áramát a házban használhatóvá teszi.'),
        ('Teljesítménydíj',
            'A legnagyobb pillanatnyi teljesítményfelvételedért is fizetsz, nem csak az elfogyasztott kWh-kért.'),
        ('Dinamikus szerződés',
            'Az áram ára óránként vagy negyedóránként változik, a piaci árral együtt.'),
        ('Betáplálási díj',
            'Amit minden hálózatba betáplált kWh után kapsz.'),
        ('Indítás',
            'Egy alkalom, amikor egy gép működik, például egy mosás.'),
        ('Saját nap',
            'A saját paneleid árama, amelyet azonnal elhasználsz otthon.'),
        ('Tőzsdei ár',
            'Az áram ára a tőzsdén, adók és a szolgáltatód költségei nélkül.'),
      ];
  // R3-A (review 6 round 3, §5.1, §5.5-5.8, §5.10): notifications.
  @override
  String get zonTerugTitel => 'Visszatért a nap';
  @override
  String get meldingenUit => 'Az értesítések ki vannak kapcsolva';
  @override
  String get hulpTandwiel =>
      'A „Beállítások” itt a telefon beállításait jelenti (a fogaskerék), nem a SunMoment beállításait.';
  @override
  String get hulpLaatZien =>
      'Nem sikerül? Mutasd meg ezt a képernyőt valakinek, aki segít neked.';
  @override
  String get hulpAndereTelefoons => 'Más telefonok';
  @override
  String get testNietGezien => 'Nem láttad?';
  @override
  String get watTeldeMee => 'Mi számított bele';
  @override
  String get weggehaald => 'Törölve';
  // R6-B (review 6, §1.3, §1.13-1.16, §6.1-6.4, §9.1-9.2): home battery,
  // off-grid and balcony set.
  @override
  String dakKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} ${balkon ? 'az erkélyes napelemkészletedből' : 'a tetődről'}";
  @override
  String planExtraKwh(String kwh, {bool balkon = false}) =>
      "${approxStart(withKwh(kwh))} többlet ${balkon ? 'az erkélyes napelemkészletedből' : 'a saját tetődről'} az időpont miatt";
  @override
  String waaromDak(String kwh, int pct, {bool balkon = false}) =>
      "Ez az indítás ${approxKwh(kwh)} áramot kap ${balkon ? 'az erkélyes napelemkészletedből' : 'a tetődről'}: ez a fogyasztásának ${approxPercent(pct)}-a.";
  @override
  String waaromTijdstip(String kwh) =>
      "A különbség, ${approxKwh(kwh)}, az időpont miatti többlet. Ez számít megtakarításnak.";
  @override
  String ogPlanGebruikt(String kwh, String over) =>
      "Ezek az indítások ${approxKwh(kwh)} áramot használnak a megmaradó ${withKwh(over)}-ból.";
  @override
  String balkonVerwacht(String kwh, {required bool isToday}) =>
      "Várható ${isToday ? 'ma' : 'holnap'}: ${approxKwh(kwh)} az erkélyes napelemkészletedből";
  @override
  String get batterijNietOplost =>
      "Amit az akkud nem old meg: ha tele van, a többi a hálózatba megy. Szürke napon nem telik meg; ilyenkor a közvetlen napsütés számít. Egy nehéz esti indítás pedig még éjszaka előtt lemeríti.";
  @override
  String get batterijNetLaden =>
      "Az app még nem számol a hálózatról való töltéssel.";
  @override
  String get batterijNetLadenStand =>
      "Éjjel a hálózatról töltődik? Akkor reggel add meg itt: „$accuStandVraag”, mennyire van feltöltve.";
  @override
  String get accuBruikbaarHulp =>
      "Az akkud appjában ezt gyakran tartaléknak hívják. Ha a tartalék ${percent(10)}, válaszd ezt: ${percent(90)}. Ha a méret már a használható rész, válaszd ezt: ${percent(100)}.";
  @override
  String get meerOverBatterij =>
      "Bővebben az akkudról";
  @override
  String get onlineThuisnetwerk =>
      "Az app a saját otthoni hálózatodban olvassa ki a csatlakoztatott eszközeidet, amíg az app nyitva van. Ez nem az interneten keresztül megy. Ezért nincs benne ebben a listában.";
  @override
  String batterijKort(String? kwh) =>
      kwh == null ? "akku" : "akku ${withKwh(kwh)}";
  @override
  String get ogTegelLeeg =>
      "üres";
  @override
  String ogTegelLaagst(int pct) =>
      "legalul ${approxPercent(pct)}";
  @override
  String ogTegelRond(String tijd) =>
      "$tijd körül";
  @override
  String ogRendement(int pct) =>
      "Abból, ami az akkuba megy, körülbelül ${percent(pct)} jön vissza. Ez a szám egy lítiumakku-gyártótól származik (Tesla Powerwall 3, adatlap 2023).";
  @override
  String ogRendementLood(int pct) =>
      "Ami az ólomakkumulátorodba bemegy, annak nagyjából ${percent(pct)} jön vissza. Ez a szám az USA Energiaügyi Minisztériumának készült tanulmányból származik (PNNL, 2020).";
  @override
  String accuAannames(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Az app választotta: napsütés nélkül a házad este $avondKw\u00A0kW-ot, éjjel $nachtKw\u00A0kW-ot használ.${warmtepompKw == null ? '' : " A hőszivattyúd napnyugta után is beleszámít: körülbelül $warmtepompKw\u00A0kW."}";
  @override
  String accuBesparing(String van, String tot) =>
      "Házi akkuval az számít megtakarításnak, amennyivel kevesebbet vesz a házad a hálózatból, mint ha az indítás egy szokásos időpontban lenne (kezdés $van és $tot között). Az app ezt félórás szakaszokra számolja ki, az akkuddal együtt.";
  @override
  String get geldBatterijOnbekend =>
      "Van házi akkud, de az app nem tudja, mekkora. Ezért itt nincs összeg. Itt add meg a méretét: $instellingen → $grpPlaatsPanelen → $grpDak; akkor az app az akkuddal számol.";
  // R6-D2 (review 6, §3.3, §3.5, §1.9)
  @override
  String get nietNodig =>
      "Nem kell";
  @override
  String timerZetVanaf(String tijd) =>
      "Az időzítőt legkorábban $tijd-kor állítsd be.";
  @override
  String nuNietsMelding(String tijd) =>
      "Most nincs teendőd. $tijd-kor értesítést kapsz.";
  @override
  String get landGewijzigdPrijzen =>
      "Ország módosítva. Az áraid törlődtek.";
  // end R6-D2
  // R6-F (review 6, §15.1)
  @override
  String get vertalingNietNagekeken =>
      'Ezt a fordítást még nem ellenőrizték. Hibát látsz? Jelezd.';
  @override
  String get nogNietNagekeken => 'még nincs ellenőrizve';
  // R6-C (review 6, §1.10–1.12, §1.17, §1.22, §7.1, §7.2)
  @override
  String prijsNegatiefAllIn(String prijs) =>
      "Mindennel együtt akkor átlagosan $prijs/kWh-t fizetsz.";
  @override
  String prijsNegatiefGeldToe(String prijs) =>
      "Mindennel együtt akkor pénzt kapsz: átlagosan $prijs/kWh.";
  @override
  String get autoNaApparaten =>
      "Akkor kezdd a töltést, amikor a többi gép végzett, ne egyszerre.";
  @override
  String get uurprijsGeenBedrag =>
      "Órás árakkal egy kWh minden órában mást ér. Az app a lakóhelyedre még nem ismeri ezeket az árakat. Ezért kWh-t látsz, összeget nem.";
  @override
  String allInBeurt(String prijs, String gewoon, String van, String tot) =>
      "A te árad a program alatt, mindennel együtt: átlagosan $prijs/kWh. Egy szokásos időpontban ($van–$tot) aznap: átlagosan $gewoon.";
  @override
  String get tipEigenDroger =>
      "A te szárítógépeddel számolva (lásd: $instellingen → $grpApparaten).";
  @override
  String get uurGeenZon =>
      "Napelemmel az app a saját napenergiádra tervez: a napos órákban a saját áramod a legolcsóbb. Szürke napokon nézd meg a szolgáltatód appjában.";
  @override
  String get uurGeenLeverancier =>
      "Az olcsó órákat a szolgáltatód appjában találod.";
  @override
  String get uurKiesZelf =>
      "Olcsó órák megadása kézzel";
  @override
  String get salderenGestoptTitel =>
      "A szaldós elszámolás véget ért";
  @override
  String get salderenGestoptTekst =>
      "A saját felhasználású napenergia most többet ér, mint a betáplált áram. Add meg az új betáplálási díjat és a visszatáplálási költséget, így az összeg stimmel.";
  // end R6-C
  // R6-E (review 6, §11, §1.7): payment and trial.
  @override
  String proefGeenTik(int dagen) =>
      "A próbaidőszakod azon napjai, amikor az appnak volt terve számodra: $dagen. Még egyetlen indítást sem jelöltél meg, ezért megtakarítást sem számoltunk.";
  @override
  String get nooitVanzelf =>
      "Semmit sem kell tenned. Soha nem történik automatikus fizetés.";
  @override
  String get koopGratisDal =>
      "Ingyenes marad: a mai olcsó órák.";
  @override
  String koopVia(String winkel) =>
      "Egyszer fizetsz, itt: $winkel. Nincs automatikus megújítás.";
  @override
  String get proefWinkelWeg =>
      "Az App Store most nem válaszol. Ezért a próbaidőszak még nem indulhat el. Ellenőrizd, hogy van-e interneted, és be vagy-e jelentkezve az App Store-ba.";
  @override
  String get herstelNogNiets =>
      "Még nem található vásárlás. Próbáld újra egy perc múlva. Ellenőrizd azt is, hogy azzal a fiókkal vagy-e bejelentkezve, amellyel vásároltál.";
  // R6-D1 (review 6, §1.8, §2.1-2.4, §4.2-4.4)
  @override
  String get vraagApparatenTimer =>
      "Mely gépek, és milyen időzítő?";
  @override
  String get toonMijnPlan =>
      "Mutasd a tervem";
  @override
  String get timerKlaarOverUitleg =>
      "Azt választod ki, hány óra múlva legyen kész a program.";
  @override
  String get timerStartOverUitleg =>
      "Azt választod ki, hány óra múlva induljon a program (késleltetett indítás).";
  @override
  String get timerEindtijdUitleg =>
      "Kiválasztod, hány órára legyen kész a program.";
  @override
  String get timerGeenUitleg =>
      "A gépet te indítod el. Az app megmondja, mikor.";
  @override
  String get timerHulpKnop =>
      "Honnan látom ezt a gépemen?";
  @override
  String get timerHulpTitel =>
      "Hogyan állítom be az időzítőt?";
  @override
  List<String> get timerHulpStappen => [
        "Töltsd meg a gépet, és válaszd ki a programot.",
        "Nyomogasd az óra jelű gombot, amíg a kijelzőn ugyanaz a szám nem áll, mint amit az app mond.",
        "Nyomd meg a startot. A gép vár, és magától elindul. Utána koppints az appban erre: „$timerGezet”.",
      ];
  @override
  String get timerHerkenKlaarOver =>
      "Így ismered fel: nem választhatsz a programnál rövidebb időt. Ha 3 órát választasz, 3 óra múlva kész.";
  @override
  String get timerHerkenStartOver =>
      "Így ismered fel: választhatsz a programnál rövidebb időt, például 1 órát? Akkor ilyen időzítőd van. Ha 3 órát választasz, 3 óra múlva indul.";
  @override
  String get timerHulpMerk =>
      "Minden márka másképp hívja: késleltetett indítás, befejezési idő, kész ennyi idő múlva. Nem vagy biztos benne? Nézd meg a gép használati útmutatóját.";
  @override
  String get zoLaten =>
      "Maradjon így";
  @override
  String get geenMeldingen =>
      "Nem, ne legyen értesítés";
  @override
  String get meldingenLaterAan =>
      "Bármikor bekapcsolhatod itt: $instellingen → $grpMeldingenThuis.";
  @override
  String get meldingHerkansing =>
      "Szeretnél erről reggel értesítést?";
  @override
  String get plaatsTypHint =>
      "Írd be az első betűket";
  @override
  String get plaatsNietGevonden =>
      "Nincs a listán a falud? Válaszd a legközelebbi nagyobb települést. Ez elég pontos.";
  // R6-A (review 6, §5.1 and §5.2): the test message and the evening
  // message in whole sentences.
  @override
  String avondHoeftNiets(String name) =>
      '$name: ma este nincs teendő. Az időzítőt holnap reggel állítsd be.';
  @override
  String get testMeldingKnop => 'Próbaértesítés küldése';
  @override
  String testMeldingTitel(String titel) => 'Példa: $titel';
  @override
  String get testMeldingUitleg =>
      'Ez egy próba: így néz ki a reggeli értesítésed.';
  @override
  String get testMeldingGestuurd =>
      'Próbaértesítés elküldve. Nem látod? Nézd meg itt: „$hulpMelding”.';
  // Review-100 #62: sending the test message failed.
  @override
  String get testMeldingMislukt => 'A próbaértesítést nem sikerült elküldeni.';
  // r5-f (review 5, §7)
  @override
  String get grpThuisWeg =>
      "Otthon és távol";
  @override
  String get stilleUrenTitel =>
      "Alvás közben ne induljon semmi";
  @override
  String stilleUrenTijden(String from, String to) =>
      "$from és $to között.";
  @override
  String get thuisKortIemand =>
      "Napközben van otthon valaki";
  @override
  String get thuisKortWeg =>
      "Napközben nincs otthon senki";
  @override
  String thuisKortVanaf(String tijd) =>
      "Otthon ettől: $tijd";
  @override
  String get thuisKortPerDag =>
      "A hét napjai szerint";
  @override
  String get stilleUrenAanKort =>
      "alvás közben nem";
  @override
  String wegKort(String datum) =>
      "távol eddig: $datum";
  @override
  String tariefKortKaal(String paid, String back) =>
      "$paid · visszatáplálás $back";
  @override
  String tariefKortKaalKosten(String paid, String back, String cost) =>
      "$paid · visszatáplálás $back · költség $cost";
  @override
  String warmtepompKort(String kw) =>
      "Hőszivattyú: $kw\u00A0kW";
  // r5-e (review 5)
  @override
  String get allInNettarief =>
      "Dániában az app magától hozzáadja a hálózati elosztód hálózati díját minden órához. Ide ne írd be.";
  @override
  String get allInNettariefKies =>
      "Dániában az app hozzáadja a hálózati elosztód hálózati díját minden órához. Először válaszd ki a hálózati elosztódat itt: $instellingen → $stroomEnPrijs. Addig nem látsz összegeket.";
  @override
  String get meldingOplossen =>
      "Javítás";
  @override
  String get batterijVooraf =>
      "A telefonod korlátozza az app akkuhasználatát. Egy értesítés így késve vagy egyáltalán nem érkezhet meg. Állítsd az app akkuhasználatát „Korlátlan” értékre.";
  @override
  String proefLaterStarten({required bool zon}) =>
      "A próbaidőszakot később is elindíthatod, amikor visszatér a nap.${zon ? ' Addig a mai nap legnaposabb pillanata ingyenes marad.' : ''}";
  @override
  String proefNietsGemeten(int dagen) =>
      "A${_az(dagen).substring(1)} $dagen napos próbaidőszakodban még nem számoltunk egy indítást vagy tippet sem: kevés volt a napsütés.";
  @override
  String proefNietsGeteld(int dagen) =>
      "A${_az(dagen).substring(1)} $dagen napos próbaidőszakodban még nem számoltunk egy indítást vagy tippet sem.";
  @override
  String get thuisWisselt =>
      "Naponta változik";
  @override
  String get thuisWisseltDagen =>
      "Koppints azokra a napokra, amikor napközben van otthon valaki.";
  @override
  String get thuisWisseltMeer =>
      "Minden napra saját időpontot itt választhatsz: $instellingen → $grpMeldingenThuis → $grpThuisWeg.";
  @override
  String get hintNacht =>
      "Inkább ne éjjel?";
  @override
  String get nieuwTijden =>
      "Az app mostantól pontosabban választja ki az indítási időket. Ezért eltérhetnek attól, amit megszoktál.";
  @override
  String get nieuwOverdagWeg =>
      "Napközben nincs otthon senki? Az app most megmondja, mit érdemes tenni indulás előtt, és mit, amikor hazaérsz.";
  @override
  String get nieuwAutoZon =>
      "Az autód mostantól gyakrabban kap töltési időt a saját napenergiádból.";
  @override
  String get nieuwLangApparaat =>
      "A medencepumpa vagy más, órákig működő készülék mostantól a legnaposabb órákat kapja.";
  @override
  String get nieuwTimerStap =>
      "Az időzítőd 2 vagy 3 órás lépésekben állítható? Ezt most már megadhatod a készülékeidnél. Így a tanács illik az időzítődhöz.";
  @override
  String get nieuwKoppelenZon =>
      "Újdonság: csatlakoztasd a mérődet, az invertert vagy a házi akkumulátort, többnyire a saját wifiden. Akkor az app megmutatja, mennyit adnak most valójában a paneleid, és mennyi marad.";
  @override
  String get nieuwKoppelenAccu =>
      "Újdonság: csatlakoztasd az invertert vagy az akkumulátort, többnyire a saját wifiden. Akkor az app megmutatja, mennyire van most valójában tele az akkumulátorod, és mennyit adnak a paneleid.";
  @override
  String get nieuwKoppelenMeter =>
      "Újdonság: csatlakoztasd az okosmérődet a saját wifiden. Akkor az app megmutatja, mennyit vesz most az otthonod a hálózatból. Csak olvasás, csak otthon.";
  @override
  String get nieuwGrafieken =>
      "Új a „$meerKnop” alatt: $grafiekTitel. Ott látod, mit mértek a csatlakoztatott eszközeid, naponként is.";
  @override
  String get nieuwGrafiekenPrijzen =>
      "Új a „$meerKnop” alatt: $grafiekTitel. Ott látod a mai áramárakat, és a holnapiakat is, amint ismertek.";
  @override
  String get nieuwHuisgenoten =>
      "A háztartás telefonjai most egy meghívóval kapcsolódnak, amely 10 percig érvényes. Egy már csatlakoztatott telefon jóváhagyja az újat. Utána a csatlakoztatott eszközöket és a méréseiket is megosztjátok.";
  @override
  String get nieuwSleutels =>
      "Újdonság: az eszközkulcsok bekerülhetnek a biztonsági mentésbe, titkosítva egy jelmondattal, amit csak te ismersz. Így az új telefonon nem kell újra csatlakoztatnod az eszközeidet.";
  @override
  String get nieuwJapan =>
      "Újdonság Japánban: az app most már ismeri a JEPX áramárait a területedre. Óránként változik az árad? Akkor válaszd ezt: „$contractUur”.";
  // r5-d (review 5, the home battery)
  @override
  String get accuGrootteVraag =>
      "Mekkora a házi akkud?";
  @override
  String get accuWeetNiet =>
      "Nem tudom";
  @override
  String get accuZonderGrootte =>
      "Méret nélkül az app nem becsüli az estét. A méretet az akku appjában vagy kézikönyvében találod.";
  @override
  String get accuHint =>
      "Add meg a méretet, és az app megbecsüli az estét.";
  @override
  String get accuBruikbaar =>
      "Használható rész";
  @override
  String get accuRendement => "Töltési-kisütési hatásfok (az adatlapról)";
  @override
  String get accuVermogen =>
      "Töltés és kisütés, legfeljebb";
  @override
  String accuStandaard(String v) =>
      "Nem tudod? Hagyd így: az app ekkor $v értékkel számol.";
  @override
  String get accuStandVraag =>
      "Mennyire van most feltöltve?";
  @override
  String accuStand(int pct, String tijd) =>
      "Töltöttség: ${percent(pct)} ($tijd-kor). Az app innen számol.";
  @override
  String get accuUitlegTitel =>
      "Így becsüli az app az akkudat";
  @override
  String accuUitleg(int rt, String avondKw, String nachtKw) =>
      "Az app félórás szakaszokkal számol.\n\nAz akku csak olyan napenergiával töltődik, amit a házad és a betervezett gépek nem használnak, és nem gyorsabban, mint amit beállítottál. Napsütés nélkül áramot ad a háznak: este $avondKw\u00A0kW, éjjel $nachtKw\u00A0kW (az app választotta). Abból, ami bemegy, kb. ${percent(rt)} jön vissza. Ez egy gyártó adata (Tesla Powerwall 3, adatlap, 2023); a te akkudnál más lehet. Ha az app nem tudja, mennyire van feltöltve, a tegnapi becslést veszi, különben: éjfélkor üres. Minden becslés.";
  @override
  String accuTot(String tijd) =>
      "Kb. $tijd-ig elég.";
  @override
  String get accuTotOchtend =>
      "Reggelig elég.";
  @override
  String accuRij(String name, String tijd) =>
      "$name: ma este az akkuból, $tijd után";
  @override
  String accuAuto(String kwh) =>
      "Becslés: kb. $kwh\u00A0kWh az akkudból. Amit az autó elvisz, azt a ház éjjel már nem kapja meg.";
  @override
  String accuWhyStartStand(String kwh) =>
      "Éjfélkor kb. $kwh\u00A0kWh volt benne: az általad megadott töltöttségből.";
  @override
  String accuWhyStartGisteren(String kwh) =>
      "Éjfélkor kb. $kwh\u00A0kWh volt benne: a tegnapi becslés.";
  @override
  String get accuWhyStartLeeg =>
      "Nem tudjuk, mennyire volt feltöltve: feltesszük, hogy éjfélkor üres volt.";
  @override
  String accuWhySpec(String kwh, int pct, String kw) =>
      "Az akkud: $kwh\u00A0kWh, ${percent(pct)} használható, töltés és kisütés legfeljebb $kw\u00A0kW.";
  @override
  String accuWhyLaden(String kwh) =>
      "Ma a nap kb. $kwh\u00A0kWh-val tölti fel.";
  @override
  String accuWhyHuis(String kwh) =>
      "Napnyugta után a házad kb. $kwh\u00A0kWh-t használ belőle (hűtő, világítás).";
  @override
  String accuWhyRun(String name, String kwh) =>
      "$name: kb. $kwh\u00A0kWh az akkudból.";
  @override
  String accuOverzicht(String kwh) =>
      "Az akkudból a gépeidnek: kb. $kwh\u00A0kWh saját napenergia (becslés).";
  // r5-b (review 5)
  @override
  String get vandaagNietUitleg =>
      'Ma kimarad a tervből és az értesítésekből.';
  @override
  String get alGedaanUitleg =>
      'Nem számít megtakarításnak.';
  @override
  String get alGedaan =>
      'Már kész';
  @override
  String get alGedaanNietGeteld =>
      'Már kész. Nem számít megtakarításnak.';
  @override
  String prijsNietStil(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? '$naam: ma nem fér bele. $van és $tot között nem szeretnél semmit betervezni.'
          : '$naam: holnap nem fér bele. $van és $tot között nem szeretnél semmit betervezni.');
  @override
  String prijsNietNiemand(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: ma senki sincs otthon, aki bekapcsolná.'
          : '$naam: holnap senki sem lesz otthon, aki bekapcsolná.');
  @override
  String prijsNietWakker(String naam, String van, String tot,
      {bool isToday = true}) =>
      (isToday
          ? "$naam: ma napközben nem fér bele az olcsó órákba. Kapcsold be, amikor neked megfelel."
          : "$naam: holnap napközben nem fér bele az olcsó órákba. Kapcsold be, amikor neked megfelel.");
  @override
  String prijsNietDuur(String naam, {bool isToday = true}) =>
      (isToday
          ? '$naam: ma nincs időpont a drága órákon kívül.'
          : '$naam: holnap nem lesz időpont a drága órákon kívül.');
  @override
  String autoTeWeinig3Fasen(String kw, {bool isToday = true}) =>
      (isToday
          ? '3 fázison ma túl kevés napenergia marad: ehhez legalább $kw kell.'
          : '3 fázison holnap túl kevés napenergia marad: ehhez legalább $kw kell.');
  @override
  String autoOp1Fase(String van, String tot) =>
      '1 fázison $van és $tot között megy, ha a töltő vagy az autó tudja.';
  @override
  String widgetKlaar(String tijd) =>
      'kész $tijd';
  @override
  String eersteWeekBedrag(String kop) =>
      '$kop: ennyit hozhat. Hogy nálad mennyit hoz, néhány hét múlva itt látod: $overzichtTitel.';
  // end r5-b
  // r5-a (review 5, §2.3, §2.7, §3.6, §6.3, §2.8)
  @override
  String get proefBegonnenTitel => 'Elkezdődött a próbaidőszakod';
  @override
  String proefBegonnenTekst(int dagen, int proberen, String pad) =>
      'Az app most már tényleg tud segíteni. Ezért mától fut az ingyenes, $dagen napos próbaidőszakod. Csak ki akartad próbálni? Állítsd vissza a beállításaidat ($pad) $proberen napon belül, és ez a próbaidőszak nem számít bele. Erre csak egyszer van lehetőség.';
  @override
  String avondNachtStil(String van, String tot) =>
      'Az „$stilleUrenTitel” be van kapcsolva ($van\u2060–\u2060$tot). Ezért ez az értesítés nem jön: az app ilyenkor éjjelre nem tervez semmit.';
  @override
  String avondNachtBuitenStil(String van, String tot) =>
      'Az „$stilleUrenTitel” be van kapcsolva ($van\u2060–\u2060$tot). Ez az értesítés csak egy olcsó éjszakáról jön, ezeken az órákon kívül.';
  @override
  String get stilleUrenAuto => 'Az autóra nem vonatkozik: az csendben tölt.';
  @override
  String get autoBoilerWarmtepompTitel => 'Autó, bojler és hőszivattyú';
  @override
  String warmtepompRegel(String kw,
      {required bool alles, bool isToday = true}) => alles
      ? (isToday
          ? 'A hőszivattyúd ma maga használja el a napenergiát (${approx('$kw\u00A0kW')}). A készülékeidnek túl kevés marad.'
          : 'A hőszivattyúd holnap maga használja el a napenergiát (${approx('$kw\u00A0kW')}). A készülékeidnek túl kevés marad.')
      : 'A hőszivattyúd napközben ${approx('$kw\u00A0kW')} napenergiát használ. Az időpontok ezzel számolnak.';
  // r5-c (review 5)
  @override
  String get huisAnderHuisAan =>
      "Nincs frissítve: most egy másik ház van használatban.";
  @override
  String huisKoppelingHuis(String naam) =>
      "Ez a kapcsolat ehhez tartozik: „$naam”. Az app csak akkor osztja meg az indításokat és a beállításokat, amikor ez a ház van használatban.";
  @override
  String get huisAlleenZon =>
      "Csak a napenergiás indítások számítanak. A „Már kész” jelzést a háztartás többi tagja is látja, csak ma. A „Ma nem” csak a tiéd. Azt is látják, mikor indítottál el egy készüléket.";
  @override
  String huisInstellingenVanTelefoon(int n) =>
      "Beállítások átvétele ${_az(n)} $n. telefonról";
  @override
  String huisInstellingenVanNaam(String name) =>
      "Beállítások átvétele a telefonról: $name";
  @override
  String get huisgenootVeranderd =>
      "Valaki a háztartásból módosított valamit. Átveszed?";
  @override
  String huisgenootEigenAnders(String wat) =>
      'Ezen a telefonon másképp van beállítva: $wat. Az átvétel ezt is lecseréli.';
  @override
  String get huisgenootBekijken =>
      "Megnézem";
  @override
  String get pauzeSamenTitel =>
      "Szünet";
  @override
  String get pauzeSamenUitleg =>
      "Egy ideig nincs értesítés. Távol vagy? Akkor terv és widget sincs. Az utolsó estén viszont megjön a másnapi értesítés.";
  @override
  String get pauzeOokPlan =>
      "Terv és widget sincs (távol vagyok)";
  @override
  String get huisToevoegenNog =>
      "Még egy ház hozzáadása";
  @override
  String get jeGegevens =>
      "Új telefon";
  @override
  String titelMetHuis(String titel, String huis) => "$titel · $huis";
  // r4-pub (review 4 #57)
  @override
  String get rekenregelsOpenbaar =>
      'A számítási szabályok nyilvánosak';
  // r4-p (review 4 #54 #55)
  @override
  String get huizenTitel =>
      "Házak";
  @override
  String get huisToevoegen =>
      "Második ház hozzáadása";
  @override
  String get huisToevoegenUitleg =>
      "Például egy nyaraló. Minden háznak saját helye, panelei, készülékei és naplója van.";
  @override
  String get huisToevoegenKnop =>
      "Hozzáadás";
  @override
  String get huisNaamDit =>
      "Ennek a háznak a neve";
  @override
  String get huisNaamNieuw =>
      "Az új ház neve";
  @override
  String get huisNaamThuis =>
      "Otthon";
  @override
  String get huisNaamVakantie =>
      "Nyaraló";
  @override
  String get huisNieuwStart =>
      "Az új ház ugyanazokkal a beállításokkal indul, napló nélkül. Utána a beállításokban ($grpPlaatsPanelen) válaszd ki a ház helyét és paneleit.";
  @override
  String huisWisselMislukt(String name) =>
      "A váltás nem sikerült. Továbbra is ez a ház van használatban: $name. Próbáld újra később.";
  @override
  String huisWisselVraag(String name) =>
      "Átváltasz erre: $name? Az app újraindul annak a háznak a beállításaival és naplójával.";
  @override
  String get huisWisselen =>
      "Váltás";
  @override
  String get huisInGebruik =>
      "Használatban";
  @override
  String get huisHernoemen =>
      "Átnevezés";
  @override
  String get huisVerwijderen =>
      "Ház eltávolítása";
  @override
  String huisVerwijderVraag(String name) =>
      "Eltávolítod ezt: $name? A ház beállításai és naplója törlődnek. Ez nem vonható vissza.";
  @override
  String huisOpties(String naam) =>
      "Lehetőségek: $naam";
  @override
  String get huisAppBreed =>
      "A nyelv, az értesítések és a vásárlásod minden házra érvényes. A háztartás egy házhoz tartozik. Az új telefonra szánt fájl minden házat tartalmaz.";
  @override
  String batterijAvond(String kwh) =>
      "Becslés: naplemente után az akku kb. $kwh\u00A0kWh-t ad estére.";
  @override
  String get batterijWhyTitel =>
      "Így becsüljük az akkudat";
  @override
  String get batterijWhyRendement =>
      "Abból a napenergiából, ami bemegy, kb. 89% jön vissza: egy része töltéskor, egy része kisütéskor vész el. Ez egy gyártó adata (Tesla Powerwall 3, adatlap, 2023). A te akkud eltérhet.";
  @override
  String get batterijWhyOnzeker =>
      "Ez becslés: a napsütés, a valódi fogyasztásod és az akku töltöttsége eltérhet.";
  // r4-m5 (review 4 #45 #49 #50)
  @override
  String get voorbeeldZwembadpomp =>
      "Medencepumpa";
  @override
  String get ogGeneratorKnop =>
      "Aggregátor";
  @override
  String ogGeneratorZin(String duur, String kw) =>
      "Járatom az aggregátort: $duur ($kw kW).";
  @override
  String get ogGeneratorUren =>
      "Mennyi ideig?";
  @override
  String get ogGeneratorKw =>
      "Hány kW megy az akkumulátorba?";
  @override
  String ogGeneratorUitleg(String kwh) =>
      "Azon a napon +$kwh\u00A0kWh-ként számít, akkor, amikor az akkumulátor a legüresebb. Ezek a saját számaid.";
  @override
  String ogGenerator(String kwh) =>
      "Aggregátor: +$kwh\u00A0kWh";
  @override
  String get ogInProcent =>
      "%-ban";
  @override
  String get ogInVolt =>
      "Voltban";
  @override
  String get ogVoltUitleg =>
      "A feszültséget akkor mérd, ha az akku 6 órája nem töltődött és nem adott le áramot. Például kora reggel, mielőtt a nap a napelemekre süt, és amennyi csak lehet, ki van kapcsolva. Terhelés alatt az akku lemerültebbnek látszik, mint amilyen. A táblázat a Trojané, nyitott ólomsavas akkukra, 25\u00A0°C-on. AGM vagy zselés akkunál ez becslés.";
  @override
  String get inAgenda =>
      "Hozzáadás a naptárhoz";
  @override
  String agendaTitel(String apparaat) =>
      "Bekapcsolás: $apparaat";
  @override
  String get agendaMislukt =>
      "Ezen a telefonon nem található naptár.";
  @override
  String get csvKnop =>
      "Napló táblázatként (CSV)";
  @override
  String get fooiUitleg =>
      "A borravaló segít fizetni az időjárás, az áramárak és a háztartáson belüli megosztás szervereit, valamint magának a fejlesztésnek a költségeit, például a GitHubot. Így a SunMoment reklám és fiók nélkül marad, és ingyenes annak, aki nem tud fizetni. A borravaló önkéntes: nem jár érte semmi extra.";
  @override
  String fooiKnop(String prijs) =>
      "Borravaló $prijs";
  @override
  String get fooiDank =>
      "Köszönöm a borravalót.";
  @override
  String get fooiMinder =>
      "Eggyel kevesebb";
  @override
  String get fooiMeer =>
      "Eggyel több";
  @override
  String get fooiAantal =>
      "Darabszám";
  @override
  String get fooiAantalInPlay =>
      "Többet adnál? A darabszámot a Google Play fizetési képernyőjén választhatod ki.";
  // r4-m3 (review 4, #44 #41 #51)
  @override
  String get allInTitel =>
      "Saját kWh-árad";
  @override
  String get allInUitleg =>
      "Órás áraknál többet fizetsz a tőzsdei árnál. Írd be, mi jön hozzá kWh-nként, ahogy a számládon vagy a szerződésedben szerepel: adók és díjak, valamint a szolgáltatód felára, mindkettő áfa nélkül. Így látod, mennyibe kerül egy-egy indítás pénzben. Ezek nélkül csak az olcsót és a drágát látod. Az ár törléséhez ürítsd ki a mezőket.";
  @override
  String get allInBelasting =>
      "Adók és díjak kWh-nként (áfa nélkül)";
  @override
  String get allInOpslag =>
      "A szolgáltatód felára kWh-nként (áfa nélkül)";
  @override
  String get allInBtw =>
      "Áfa";
  @override
  String allInVoorbeeld(String beurs, String prijs) =>
      "Példa: $beurs/kWh tőzsdei árnál $prijs/kWh-t fizetsz.";
  @override
  String beurtKost(String bedrag) =>
      "$bedrag a saját áraddal";
  @override
  String get vergelijkFormule =>
      "Átlag kiszámítása a saját áraddal";
  @override
  String vergelijkFormuleUitleg(int uren) =>
      "Az app által ismert $uren óra átlaga, minden óra egyformán számít. Az éves elszámolásod pontosabb: abban az számít, mikor használtál ténylegesen áramot.";
  @override
  String get voorproefTitel =>
      "Visszatáplálás évente";
  @override
  String get voorproefVeld =>
      "Tavaly visszatáplált kWh (az éves elszámolásból)";
  @override
  String voorproefTekst(String kwh) =>
      "Évente ${approxKwh(kwh)}-t táplálsz vissza.";
  @override
  String voorproefMinder(int n, String kwh) =>
      "Heti $n× saját napenergiával évente ${approxKwh(kwh)}-val kevesebbet táplálsz be a hálózatba. Ez becslés.";
  @override
  String get voorproefStaffels =>
      "Egyes szolgáltatók sávosan számolják fel a visszatáplálási költséget: egy bizonyos kWh-mennyiség fölött magasabb összeget fizetsz. Hogy nálad hogyan van, azt a saját szolgáltatód tudja megmondani.";
  @override
  String balkonTitel(int watt) =>
      "Mennyit adna $watt W az erkélyemen?";
  @override
  String get balkonUitleg =>
      "Csak próba: a beállításaid nem változnak. Az app átlagos, egyenként 430\u00A0Wp-s napelemekkel számol. Lent válaszd ki, milyen erős a készleted.";
  @override
  String get balkonRechtop =>
      "Függőlegesen (az erkélykorláton)";
  @override
  String get balkonSchuin =>
      "Döntve (a földön vagy lapos tetőn)";
  @override
  String balkonJaar(String kwh) =>
      "Egy átlagos évben ${approxKwh(kwh)}.";
  @override
  String balkonVandaag(String kwh) =>
      "Ma, a mostani időjárással: ${approxKwh(kwh)}.";
  @override
  String get balkonZelfGebruik =>
      "Ennyit termelnek a panelek. Csak azon spórolsz, amit az otthonod abban a pillanatban használ; a többi gyakran díjazás nélkül megy a hálózatba.";
  @override
  String get balkonNietOpgeslagen =>
      "Ez becslés kWh-ban. Semmi sem lett elmentve. Az app árnyék nélküli erkéllyel számol. Ha árnyék esik rá, kevesebb lesz.";
  @override
  String get stroomkaartTitel =>
      "Árak óránként";
  @override
  String stroomkaartSem(String goedkoop, String duur) =>
      "Árak óránként. Olcsó: $goedkoop. Drága: $duur.";
  @override
  String stroomkaartBereik(String laag, String hoog) =>
      "A saját áraddal: ${approx(laag)} és ${approx(hoog)} között kWh-nként.";
  // r4-m1 (review 4, #34 #36 #42): week schedule, settings from a
  // housemate, away period.
  @override
  String get weekroosterTitel =>
      "Otthon a hét napjai szerint";
  @override
  String get weekroosterUitleg =>
      "Például hétfőn otthon, szerdán a munkahelyen. A szárítógép és az időzítő nélküli gépek ilyenkor megvárják, hogy valaki otthon legyen.";
  @override
  String get weekroosterThuis =>
      "Otthon";
  @override
  String get weekroosterWegWisselt =>
      "Távol, az idő változó";
  @override
  String weekroosterWegTot(String tijd) =>
      "Távol, otthon ekkortól: $tijd";
  @override
  String get weekroosterGelijk =>
      "Minden nap ugyanígy";
  @override
  String get huisInstellingenOvernemen =>
      "Beállítások átvétele a háztartástól";
  @override
  String get huisInstellingenVraag =>
      "Átveszed a háztartásod beállításait?";
  @override
  String get huisInstellingenUitleg =>
      "A helyed, a tetőd, a gépeid, az időzítők, a szerződés és az árak, a hálózati elosztó és az autó olyan lesz, mint a másik telefonon. Az értesítéseid, a nyelved, a „$grpThuisWeg” rész, a vásárlásod és a kapcsolat a tiéd marad.";
  @override
  String get huisInstellingenKnop =>
      "Átveszem";
  @override
  String get huisInstellingenKlaar =>
      "Beállítások átvéve";
  @override
  String get huisInstellingenFout =>
      "Ez nem sikerült. Próbáld újra később.";
  @override
  String get huisInstellingenDelen =>
      "A háztartásod is megkapja a helyedet, a tetődet, a gépeidet, az időzítőket, a szerződést, az árakat és az autót, titkosítva, hogy átvehessék őket. Ez soha nem történik meg magától. Látják ennek a telefonnak a nevét is.";
  // Finding 25 (kShareSettingsChoice, off): the switch for the above.
  @override
  String get huisInstellingenDelenAan =>
      "Beállításaim megosztása a háztartással";
  @override
  String wegVanTot(String van, String tot) =>
      "Távol: $van⁠–⁠$tot";
  @override
  String wegVandaag(String tot, {required bool offGrid}) =>
      "Távol vagy eddig: $tot. Addig nincs terv és nincs értesítés.${offGrid ? " Az app csak az akkumulátort követi." : ""}";
  @override
  String get wegTerug =>
      "Visszajöttem";
  @override
  String get wegWidget =>
      "Távol vagy";
  // r4-m2 (review 4, owner 9 Nov, #35, #43)
  @override
  String get wegWidgetMorgen =>
      "Holnap távol vagy";
  @override
  String get dakPlatLiggend =>
      'Laposan fekvő (${approx('0–5°')})';
  @override
  String get dakOostWest =>
      'Lapostető kelettel és nyugattal? Legyen belőle két rész';
  @override
  String get warmtepompVraag =>
      'Hőszivattyú fűtésre';
  @override
  String warmtepompKw(String kw) =>
      'Napközben télen ${approx('$kw\u00A0kW')}';
  @override
  String get warmtepompInfo =>
      'Ez becslés. Télen a hőszivattyú napközben is használ áramot. Ez az áram először a hőszivattyúhoz megy, így kevesebb napenergia marad a készülékeidnek. Enyhébb napokon az app kevesebbel számol, meleg napokon semmivel. Hogy napközben mennyit használ, azt talán a hőszivattyúd appja mutatja. A meleg vizet itt ne számold bele. Arról az app a bojlernél kérdez.';
  @override
  String prijsVannachtTitel(String venster) =>
      'Ma éjjel olcsóbb: $venster';
  @override
  String get avondmeldingNacht =>
      'Esti értesítés: olcsó éjszaka';
  // end r4-m2
  // r4-s (review 4, #19 #26)
  @override
  String get privacyKopVerstuurt =>
      "Mit küld az app";
  @override
  String get privacyKopWeer =>
      "Időjárás";
  @override
  String get privacyKopHuisgenoten =>
      "Háztartás";
  @override
  List<String> get privacyPuntenVerstuurt => const [
        "Nincs fiók. Az app semmi olyat nem küld nekünk, amit el tudnánk olvasni.",
        "Csak az a visszajelzés jut el hozzánk, amelyet te magad küldesz.",
        "Minden beállításod a telefonodon marad, kivéve, ha összekapcsolod a háztartásodat. Dinamikus szerződéssel a telefonod a Bunny.net-ről az árzónád árfájlját is letölti.",
      ];
  @override
  List<String> get privacyPuntenWeer => const [
        "Az időjárás-előrejelzést maga a telefonod kéri le (meteorológiai szolgálatok, például a német DWD adatai). Mint minden internetes kérésnél, az időjárás-forrás látja az IP-címedet.",
        "Az előrejelzésed a saját helyedre készül. A telefonod egy nagy területet tölt le a saját időjárási fájljainkból a Bunny.net-nél, és maga választja ki belőle a helyedet. Így senki nem tudja meg, hol laksz. Mint minden internetes kérésnél, a Bunny.net látja az IP-címedet, de a helyedet és a beállításaidat nem.",
        "A Bright Sky csak tartalék: ha a saját időjárási fájljaink nem válaszolnak, egy androidos telefon a Bright Skytól kéri le az időjárást. Ilyenkor a Bright Sky a helyedet kapja meg, kb. 10\u00A0km-es területre kerekítve. iPhone-on és iPaden nem.",
      ];
  @override
  List<String> get privacyPuntenHuisgenoten => const [
        "Csak ha összekapcsolod a háztartásodat.",
        "Akkor a listád arról, melyik készüléket mikor indítottad, és az otthonod beállításai (hely, tető, készülékek, szerződés) titkosítva mennek át a Bunny.net-nél futó kis szkriptünkön. Az is átmegy, melyik készüléket jelölted ma „Már kész”-nek. Ez soha nem számít megtakarításnak.",
        "Mi nem tudjuk elolvasni. Egy háztartásbeli csak egy gombbal veheti át a beállításaidat, soha nem magától.",
      ];
  @override
  String get privacyAllesLezen =>
      "Teljes szöveg";
  @override
  String get beloftesKop =>
      "Ígéretek, amelyeket ellenőrizhetsz";
  @override
  String get belofteAccount =>
      "Nincs fiók";
  @override
  String get belofteAccountCheck =>
      "Nálunk nem hozol létre fiókot, és sosem jelentkezel be hozzánk.";
  @override
  String get belofteTracking =>
      "Nincs követés";
  @override
  String belofteTrackingCheck(String online) =>
      "Itt látod az app legutóbbi kéréseit, és hogy hová mentek: „$online”.";
  @override
  String get belofteData =>
      "Az adataid a tieid";
  @override
  String belofteDataCheck(String waar) =>
      "$waar: minden adatod egy fájlban.";
  @override
  String get belofteSom =>
      "Minden megtakarításnak van levezetése";
  @override
  String get belofteSomCheck =>
      "Koppints a megtakarítás melletti (i)-re.";
  @override
  String get belofteOnafhankelijk =>
      "Független";
  @override
  String get belofteOnafhankelijkCheck =>
      "Nincs megállapodás energiacégekkel. Nincs reklám, nincs előfizetés.";
  @override
  String get helpVerbeterenTitel =>
      "Segíts jobbá tenni a SunMomentet";
  @override
  String get helpVerbeterenKort =>
      "Küldj el néhány számot, amelyet előbb te magad olvasol el";
  @override
  String get helpVerbeterenUitleg =>
      "A SunMomentben nincs követőszoftver. Szeretnél segíteni? Akkor küldd el ezeket a számokat. Lent pontosan úgy látod őket, ahogy a levélbe kerülnek. Semmi sem megy el magától: a levelet te küldöd el, és előtte bármit törölhetsz belőle.";
  // end r4-s

  // r4-n (review 4, #11): how this language writes an estimate and a
  // percentage (internal notes, "Getallen").
  @override
  String get approxPrefix => 'kb.\u00A0';
  @override
  String percent(Object n) => '$n%';
  // r4-b2 (review 4, #5 #12 #16 #22): quiet hours, kWh per run and
  // the dryer kind, the safe start notice, Settings "Stroom en prijs".
  // r4-b1 (review-4 #2, #27, #30, #55)
  @override
  String get gratisVoorJouTitel =>
      "Neked minden ingyenes";
  @override
  String gratisVoorJou(int dagen, {bool zelf = false}) => zelf
      ? "Nincsenek napelemeid, és egész nap ugyanazt az árat fizeted. Így nincs mit feloldanod: az appban minden ingyenes marad. Ha napelem, olcsó órák vagy órás árak kerülnek be, a $dagen napos ingyenes próbaidőszakot itt magad indíthatod el."
      : "Nincsenek napelemeid, és egész nap ugyanazt az árat fizeted. Így nincs mit feloldanod: az appban minden ingyenes marad. Ha napelem, olcsó órák vagy órás árak kerülnek be, akkor indul a $dagen napos ingyenes próbaidőszak.";
  @override
  String get koopMens =>
      "A vásárlásod fizeti az időjárás-előrejelzést, és reklám és SunMoment-fiók nélkül tartja az appot.";
  @override
  String get vergelijkEenUitleg =>
      "Egész nap ugyanazt az árat fizeted. Spórolnál egy olcsó órás szerződéssel? Írd be egy általad talált ajánlat árait.";
  @override
  String vergelijkJouwPrijs(String prijs) =>
      "A mostani árad: $prijs\u00A0kWh-nként.";
  @override
  String get vergelijkGoedkoop =>
      "Ár az olcsó órákban, mindennel együtt";
  @override
  String get vergelijkDuur =>
      "Ár a drága órákban, mindennel együtt";
  @override
  String get vergelijkEigenPrijsNodig =>
      "Először írd be a saját kWh-árad. Utána az app össze tudja hasonlítani.";
  @override
  String get vergelijkEenAltijd =>
      "Ezekkel az árakkal a saját árad mindig alacsonyabb.";
  @override
  String get vergelijkUrenAltijd =>
      "Ezekkel az árakkal az olcsó órás szerződés mindig olcsóbb. Még a drága órákban is alacsonyabb az ára, mint a saját árad.";
  @override
  String vergelijkDrempel(int procent) =>
      "Az olcsó órák csak akkor hoznak megtakarítást, ha az áramod több mint ${percent(procent)}-át az olcsó órákban használod.";
  @override
  String get vergelijkUurUitleg =>
      "Órás árú szerződésed van. Hasonlítsd össze, mennyit fizettél átlagosan, egy fix árral.";
  @override
  String get vergelijkGemiddeld =>
      "Átlagosan fizetett kWh-nként, mindennel együtt (a számládról)";
  @override
  String get vergelijkVast =>
      "Fix ár az összehasonlításhoz, mindennel együtt";
  @override
  String vergelijkUurGoedkoper(String verschil) =>
      "Órás árakkal kWh-nként kb. $verschil összeggel kevesebbet fizettél, mint ezzel a fix árral.";
  @override
  String vergelijkVastGoedkoper(String verschil) =>
      "Ez a fix ár kWh-nként kb. $verschil összeggel alacsonyabb annál, amit órás árakkal fizettél.";
  @override
  String get vergelijkGelijk =>
      "Ezekkel az árakkal nagyjából ugyanannyiba kerül.";
  @override
  String get vergelijkZonderPrijzen =>
      "Töltsd ki fent mindkét árat, és az app összehasonlítja.";
  @override
  String get vergelijkGrens =>
      "Itt csak a kWh-ár számít. A havi alapdíjak és kedvezmények nincsenek benne; ezeket hasonlítsd össze magad. Az app nem nevez meg szolgáltatókat.";
  @override
  String get prijzenVeranderdTitel =>
      "Változtak az áraid?";
  @override
  String get prijzenVeranderdTekst =>
      "Az árak változhatnak, például új évben vagy új szerződéssel. Nézd meg a legutóbbi számládat. A helyes árakkal az app összegei is helyesek.";
  @override
  String get prijzenNakijken =>
      "Árak ellenőrzése";
  @override
  String get prijzenKloppen =>
      "Még stimmel";
  // a25fix7 (l10n-2): one rule for a date with its year.
  @override
  String datumMetJaar(DateTime d) => '${d.year}. ${datumKort(d)}';
  @override
  String regelsNagekeken(DateTime d) =>
      "Az országod szabályai és összegei utoljára ellenőrizve: ${datumMetJaar(d)}";
  @override
  String get stroomEnPrijs =>
      'Áram és ár';
  @override
  String get zonnepanelenGeen =>
      'Napelem: nincs';
  @override
  String get geenAuto =>
      'Nincs autó';
  @override
  String autoKort(int phases, int amps) =>
      'Autó: $phases fázis, $amps A';
  // Ronde 8 (AF23).
  @override
  String get tweeAutos => '2 autó';
  @override
  String get kwhPerBeurtVraag =>
      'Mennyi áramot használ egy indítás?';
  @override
  String kwhStandaard(String v) =>
      'Nem tudod? Hagyd $v értéken.';
  @override
  String get drogerSoortVraag =>
      'Milyen szárítógéped van?';
  @override
  String get drogerCondens =>
      'Kondenzációs vagy légkivezetéses szárítógép';
  @override
  String get drogerWarmtepomp =>
      'Hőszivattyús szárítógép';
  @override
  String drogerWarmtepompSchatting(String kwh) =>
      'A hőszivattyús szárítógép sokkal kevesebb áramot használ. Indításonként kb. $kwh-val számolunk. Ez becslés: ha pontosan tudod, írd át lent.';
  @override
  String get stilleUrenUitleg =>
      'Az app ezekre az órákra nem tervez indítást, akkor sem, ha az áram akkor a legolcsóbb. Hasznos, ha vannak szomszédaid.';
  @override
  String get stilleUrenVan =>
      'Ettől';
  @override
  String get wakkerUrenTitel =>
      'Mikor vagy ébren?';
  @override
  String get stilleUren2Titel =>
      'Napközbeni pihenőidő is';
  @override
  String get stilleUrenTot =>
      'Eddig';
  @override
  String get resetTitel =>
      'Egy beállítás visszaállt';
  @override
  String resetTekst(String? groep) =>
      groep == null ? 'Induláskor az app nem tudott beolvasni egy beállítást. Most újra olyan, mint az elején. Nézd meg a Beállításokban, hogy minden rendben van-e.' : 'Induláskor az app nem tudott beolvasni egy beállítást itt: „$groep”. Most újra olyan, mint az elején. Nézd meg ott a Beállításokban, hogy minden rendben van-e.';
  // r4-c
  @override
  String get crashKaartTitel => 'Valami hiba történt';
  @override
  String get crashKaartTekst =>
      'Szeretnél jelentést küldeni? Előbb látod, mi van benne. Semmi sem megy el magától.';
  @override
  String get crashKaartKnop => 'Jelentés megtekintése';
  // end r4-c
  // r4-a1
  @override
  String get vandaagNiet => 'Ma nem';
  @override
  String get vandaagNietAlle => 'Mind: ma nem';
  @override
  String get alGedaanNietOpZon => 'Már kész (nem napenergiával)';
  @override
  String get alGedaanTeltNiet => 'Már kész, nem napenergiával. Nem számít megtakarításnak.';
  @override
  String runKeuzes(String naam) =>
      '$andersMenu, $naam: ma nem, vagy már kész';
  @override
  String drogerMorgen(String tijd) => 'Holnap $tijd-kor a szárítógép is belefér a napos időbe.';
  // r4-a2 (review 4, nr. 4, 6, 9, 18, 25)
  @override
  String get meldingWinterSub =>
      'Télen: vasárnap este a hét legjobb mosónapja, ha van ilyen. Napos napon pedig reggel egy értesítés.';
  @override
  String get meldingAvondSub =>
      'Napos nap előtti este: mit készíts elő holnapra.';
  @override
  String meldingGemist(int n) =>
      'A reggeli értesítés az elmúlt napokban $n alkalommal nem jött meg. A telefon gyakran leállítja az appot, hogy kímélje az akkumulátort.';
  @override
  String get balkUitlegKnop => 'Mit jelentenek a csíkok?';
  // end r4-a2
  @override
  String get zonEnTemperatuur => 'Nap és hőmérséklet';
  @override
  String zonVooral(String from, String to, {required bool isToday}) =>
      isToday
          ? 'Ma $from és $to között süt legjobban a nap.'
          : 'Holnap $from és $to között süt legjobban a nap.';
  @override
  String zonWeinig({required bool isToday}) =>
      isToday ? 'Ma kevés a napsütés.' : 'Holnap kevés a napsütés.';
  @override
  String wordtTot(int graden, {bool fahrenheit = false}) => 'Legfeljebb $graden\u00A0°${fahrenheit ? 'F' : 'C'}.';
  @override
  String tempTot(int graden, {bool fahrenheit = false}) => 'legfeljebb $graden\u00A0°${fahrenheit ? 'F' : 'C'}';
  @override
  String get wasBuiten =>
      'Kint teregetsz? A nap és a meleg segít. Az app nem tudja, lesz-e eső.';
  @override
  String somInJaar(int jaar, String som) => 'A $jaar. évben: $som';
  // top10-b: new phone, shade on the roof, car in the cheap hours
  @override
  String get verhuisKort =>
      'Az adataid egy fájlban';
  @override
  String get verhuisUitleg =>
      'Tedd a beállításaidat és a naplódat egy fájlba. Küldd el magadnak, például e-mailben vagy a felhődbe. Utána nyisd meg itt az új telefonon. A fájl az adataid olvasható másolata is.\n\nA fájlban benne van a településed, ezért csak magaddal oszd meg. A háztartásod kulcsa nincs benne: kapcsold össze újra az új telefont. A vásárlásodat a „$herstelKnop” gombbal kapod vissza itt: $instellingen → $volledigTitel.';
  @override
  String get verhuisBewaren =>
      'Fájl készítése és megosztása';
  @override
  String get verhuisOpenen =>
      'Fájl megnyitása';
  @override
  String get verhuisVervangVraag =>
      'Átviszed az adatokat?';
  @override
  String get verhuisOverzetten =>
      'Átvitel';
  @override
  String get verhuisKlaar =>
      'Kész: az adataid most ezen a telefonon vannak.';
  @override
  String get verhuisFoutGeenBestand =>
      'Ez nem SunMoment-fájl.';
  @override
  String get verhuisFoutNieuwer =>
      'Ez a fájl a SunMoment egy újabb verziójából való. Előbb frissítsd az appot.';
  @override
  String get verhuisFoutKapot =>
      'Ez a fájl sérült. Válassz egy másik SunMoment-fájlt, például egy régebbi biztonsági mentést, vagy készíts új fájlt.';
  @override
  String get verhuisGeenDeelscherm =>
      'A megosztás ezen a telefonon nem működik.';
  @override
  String get verhuisHuizenOntbreken =>
      "Figyelem: ebben a fájlban csak a használatban lévő ház van.";
  @override
  String get verhuisOnderwerp =>
      'SunMoment: az adataim';
  @override
  String get verhuisNotitie =>
      'A beállításaid és a naplód a SunMomentből. Nyisd meg a SunMomentet az új telefonon, és az első képernyőn koppints erre: „$alElders → $verhuisStart”. Vagy később: $instellingen → $grpApp → $jeGegevens. Benne van a településed: csak magaddal oszd meg.';
  @override
  String get verhuisStart =>
      'Új telefon vagy biztonsági mentés? Állítsd vissza az adataidat';
  @override
  String schaduwVraag({bool balkon = false}) => balkon
      ? 'Árnyék az erkélypanelen?'
      : 'Árnyék a tetőn?';
  @override
  String get schaduwUitleg =>
      'Áll egy fa vagy egy ház a nap előtt? Válaszd ki, hány óráig vagy hány órától vannak árnyékban a paneleid. Ezekben az órákban az app csak az égbolt fényével számol, magával a nappal nem. Az árnyék az évszakokkal változik, ezért ez becslés.';
  @override
  String get schaduwTot =>
      'Árnyék kb. eddig';
  @override
  String get schaduwVanaf =>
      'Árnyék kb. ettől';
  @override
  String get schaduwGeen =>
      'Nincs';
  @override
  String ampSpoken(int amps) => '$amps amper';
  @override
  String kwhSpoken(int kwh) => '$kwh kilowattóra';
  @override
  String get autoKlaarVraag =>
      'Hány órára legyen tele az autó?';
  @override
  String get autoKwhVraag =>
      'Mennyit töltesz általában?';
  @override
  String get autoKwhUitleg =>
      'Nagyjából hány kWh-t tölt az akkumulátorba egy szokásos töltés. Sok autó és töltő ezt a töltés után mutatja. Ha nem tudod, az app a teljes olcsó időszakot adja meg.';
  @override
  String get autoKwhWeetNiet =>
      'Nem tudom';
  @override
  String get autoKwhAnders =>
      "Más mennyiség";
  @override
  String get autoZelfZetten =>
      'Az app nem indítja el magától a töltést. Ezt az időt az autód appjában vagy a töltőn állítsd be.';
  @override
  String get autoTijdMaaktNietUit =>
      "Autó: az árak óráról órára alig különböznek. Az időpont (szinte) nem változtat a számládon.";
  @override
  String get autoPrijzenNogNiet =>
      "Autó: az órás árak addig az óráig, amikorra az autónak fel kell töltődnie, még nincsenek meg. Általában délután vagy este érkeznek.";
  @override
  String verhuisVervangUitleg(String? datum) => datum == null
      ? 'Ennek a telefonnak a beállításait és naplóját a fájlban lévők váltják fel.'
      : 'Ennek a telefonnak a beállításait és naplóját a fájlban lévők váltják fel (a fájl dátuma: $datum).';
  // Ronde 8 (AI23).
  @override
  String get verhuisHuisgenoten =>
      'A háztartásod többi tagja észreveszi: ennek a telefonnak az indításai lecserélődnek.';
  @override
  String verhuisAlleenHuis(String naam) =>
      "Csak ez a ház cserélődik: $naam. A többi házad marad, ahogy van.";
  @override
  String verhuisHuizenNietMee(String namen) =>
      "A fájl többi háza nem kerül hozzá: $namen.";
  @override
  String verhuisHuizenErbij(String namen) =>
      "A fájl többi háza is hozzákerül: $namen.";
  @override
  String autoGoedkoop(String from, String to, {String? kwh}) =>
      kwh == null
          ? 'Autó: tölts $from és $to között. Akkor a legolcsóbb az áram.'
          : 'Autó: tölts $from és $to között ($kwh\u00A0kWh). Akkor a legolcsóbb az áram.';
  @override
  String autoGoedkoopHeleTijd(String to) =>
      'Autó: $to előtt az áram minden órában egyformán olcsó. Akkor tölts, amikor neked jó.';
  @override
  String autoGoedkoopTeKort(String from, String to, String kwh) =>
      'Autó: tölts $from és $to között ($kwh\u00A0kWh). Az olcsó órák önmagukban ehhez nem elegendők.';
  @override
  String autoTeKort(String from, String to, String kwh) =>
      'Autó: $to-ig nincs elég idő $kwh\u00A0kWh-hoz. Tölts $from és $to között.';
  @override
  String autoTeKortPast(String fits, String waar) =>
      'Ennyi idő alatt körülbelül $fits\u00A0kWh fér bele. Többet szeretnél? Itt: $waar, tedd későbbre azt az időt, amikorra tele kell lennie az autónak.';
  // top10-c
  @override
  String get feedbackZin =>
      'Ez a mondat hibás';
  @override
  String get feedbackZinUitleg =>
      'Van az appban egy mondat, ami hibás vagy furcsán hangzik? Másold be lent, és írd mellé, hogyan lenne jobb. Elküldjük a nyelvedet és az utolsó képernyők nevét is; lent látod őket.';
  @override
  String get feedbackZinSjabloon =>
      'A mondat az appban:\n\nÍgy jobb lenne:\n';
  @override
  String get maandDelenTip =>
      'Megosztás képként';
  @override
  String get deelPlaatjeUitleg =>
      'Ezt a képet osztod meg. Nincs rajta sem név, sem település.';
  @override
  String get deelOpPlay =>
      'SunMoment · a Google Playen';
  @override
  String get deelInAppStore =>
      'SunMoment · az App Store-ban';
  @override
  String get weerdataKortZonder =>
      'Időjárás: DWD (CC BY 4.0).';
  @override
  String ogKrapVanaf(int weekday) =>
      'Az akkumulátorod szűkös lesz ettől a naptól: ${weekdagLang(weekday)}.';
  @override
  String ogWachtNietDag(int weekday, int dag) =>
      'Az akkumulátorod szűkös lesz ettől a naptól: ${weekdagLang(weekday)}. A legjobb nap a mosásra előtte: ${weekdagLang(dag)}.';
  @override
  String somNietGoedkoper(String at, String normal) =>
      'Egy kWh ekkor $at, egy szokásos időpontban $normal. Ez nem olcsóbb, ezért az app itt nem számol megtakarítást.';
  // end top10-c
  // top10-a
  @override
  String get winterTitel =>
      'Tél: kevés napsütés';
  @override
  String winterTekst(int maand, {bool balkon = false}) => balkon
      ? 'Az erkélyes napelemkészleted nagyjából ${const ['januárig', 'februárig', 'márciusig', 'áprilisig', 'májusig', 'júniusig', 'júliusig', 'augusztusig', 'szeptemberig', 'októberig', 'novemberig', 'decemberig'][maand - 1]} kevés napot kap. Napos napon itt továbbra is látod a legjobb időpontot.'
      : 'A paneleid nagyjából ${const ['januárig', 'februárig', 'márciusig', 'áprilisig', 'májusig', 'júniusig', 'júliusig', 'augusztusig', 'szeptemberig', 'októberig', 'novemberig', 'decemberig'][maand - 1]} kevés napot kapnak. Napos napon itt továbbra is látod a legjobb időpontot.';
  @override
  String netTip(String van, String tot) =>
      "Jó a hálózatnak: $van és $tot között használj minél kevesebb áramot. A világítás, a tévé és a laptop nem gond.";
  @override
  String get netTipBron =>
      'Forrás: holland kormány (Rijksoverheid)';
  @override
  String get opentInBrowser =>
      'A böngészőben nyílik meg';
  @override
  String get nieuwTitel =>
      'Újdonságok';
  @override
  String get nieuwTekst =>
      "Most már csatlakoztathatod a mérődet, az invertert vagy a házi akkumulátort, többnyire a saját wifiden. Így látod, mi történik most valójában, grafikonokon is a „$meerKnop” alatt.";
  @override
  String get onlineTitel =>
      'Mit csinált az app az interneten?';
  @override
  String get onlineUitleg =>
      'Az utolsó 50 alkalom, amikor az app letöltött vagy elküldött valamit az interneten. Ez a lista a telefonodon marad. „Nem sikerült” áll ott? Ez normális, ha egy ideig nem volt internet. Az app később újra megpróbálja. A Bunny.net és a Bright Sky azok a szerverek, ahonnan az app az időjárást és az árakat letölti. Nincs ebben a listában: vásárlás, borravaló és értékelés. Ezeket a telefonod maga intézi a Google Playjel vagy az App Store-ral.';
  @override
  String get onlineLeeg =>
      'Még semmi.';
  @override
  String get onlineWissen =>
      "Lista törlése";
  @override
  String get onlineVaakGelezen =>
      "Amit az app percenként olvas az interneten, például egy eszközt az interneten át, abból itt csak az utolsó 10 alkalom látszik.";
  @override
  String get onlineWeerBestanden =>
      'Időjárás (saját időjárásfájlok, Bunny.net)';
  @override
  String get onlineWeerBrightSky =>
      'Időjárás (Bright Sky)';
  @override
  String get onlinePrijzen =>
      'Áramárak (Bunny.net)';
  @override
  String get onlineNettarief =>
      'Hálózati díj (Bunny.net)';
  @override
  String get onlineHuis =>
      '$huisTitel (Bunny.net)';
  @override
  String get onlineStuurtGebied =>
      'Elküldve: egy nagy terület a településed körül (nagyjából egy ország méretű). Nem az, ahol laksz.';
  @override
  String get onlineStuurtPlaats =>
      'Elküldve: a településed, kb. 10\u00A0km-re kerekítve, és a dátum';
  @override
  String get onlineStuurtZone =>
      'Elküldve: az árzónád és a dátum';
  @override
  String get onlineStuurtNetbedrijf =>
      'Elküldve: a hálózati elosztód';
  @override
  String get onlineStuurtNiets =>
      'Elküldve: semmi rólad';
  @override
  String get onlineStuurtHuis =>
      'Elküldve: a háztartásod és ennek a készüléknek egy-egy véletlen azonosítója (nem a telefonszámod), valamint egy ellenőrző szám. A többi titkosítva.';
  @override
  String get onlineGelukt =>
      'Sikerült';
  @override
  String get onlineNietNieuw =>
      'Sikerült, nincs újdonság';
  @override
  String get onlineMislukt =>
      'Nem sikerült';
  // end top10-a
  // terugleverkosten
  @override
  String get tariefKostenKort =>
      'Visszatáplálási költség kWh-nként';
  @override
  String get tariefKostenVraag =>
      'Mennyit fizetsz minden visszatáplált kWh után? Ha semmit, hagyd üresen.';
  @override
  String tariefKostenBedoelJe(String amount) =>
      'Ez több, mint az áramárad. Erre gondoltál: $amount?';
  @override
  String tariefSaldeertKosten(String cost) =>
      'Amíg szaldós elszámolásod van, minden magad által felhasznált kWh megspórolja a visszatáplálási költséget: kb. $cost.';
  @override
  String get tariefSaldeertVraag =>
      'Amíg szaldós elszámolásod van, az időzítés keveset hoz. Fizetsz visszatáplálási költséget? Add meg „Az áramárad” résznél.';
  @override
  String besparingEigenKosten(String now, String later, int fromYear) =>
      'A te tarifáddal minden magad által felhasznált kWh most $now megtakarítás (visszatáplálási költség), $fromYear elejétől pedig $later.';
  @override
  String somEigenTariefKosten(
          String prijs, String terug, String kosten, String verschil) =>
      'A saját díjaddal: az áram vétele $prijs/kWh, a visszatáplálás $terug bevételt hoz és $kosten költséggel jár. Minden saját magad által felhasznált kWh tehát $verschil megtakarítás.';
  @override
  String somSalderenKosten(String kosten) =>
      'Amíg szaldós elszámolásod van, a visszatáplált áramot levonják a vételezettből. A visszatáplálási költséget viszont minden visszatáplált kWh után fizeted. Minden magad által felhasznált kWh tehát $kosten megtakarítás.';
  @override
  String get bronTerugleverkosten =>
      'Visszatáplálási költség: az összeg, amit te adtál meg, az éves elszámolásból vagy a díjlistából.';
  @override
  String get waarom =>
      'Miért?';
  @override
  String get waaromMoment =>
      'Miért ez az időpont?';
  @override
  String waaromVan(String naam) =>
      '$naam: miért ez az időpont?';
  @override
  String get zoRekenenWe =>
      'Így számolunk';
  @override
  String get bronnenKop =>
      'Források';
  @override
  String get weerBronHint => 'Megmutatja az időjárás forrását';
  @override
  String get alleBronnen =>
      'Minden forrás';
  @override
  String waaromGewoon(String kwh, int pct, String van, String tot) =>
      'Egy szokásos időpontban ($van és $tot közötti indítás) ez átlagosan ${approxKwh(kwh)} (${approxPercent(pct)}).';
  @override
  String get regelBesteStart =>
      'Az app félórás lépésekben veti össze a kezdési időpontokat, és azt választja, amelyiknél a nap a legtöbbet fedezi.';
  @override
  String get regelNaWas =>
      'A szárítógép csak akkor indul, amikor a mosógép végzett.';
  @override
  String regelNaVenster(int pct, int min) =>
      'Már nem fér bele a nap legnaposabb részébe. Utána a nap még ${approxPercent(pct)}-ot fedez; ${percent(min)}-tól az app akkor is betervezi.';
  @override
  String get regelNaElkaar =>
      'Két készülék sosem fűt egyszerre: a következő az előző felfűtése után indul.';
  @override
  String regelTimerPast(String uren) =>
      'Az időzítőd legfeljebb $uren előre állítható; ez az időpont belefér.';
  @override
  String regelTimerVanaf(String uren, String tijd) =>
      'Az időzítőd legfeljebb $uren előre állítható. Ezért ekkortól állítsd be: $tijd.';
  @override
  String regelThuis({required bool thuis}) => thuis
      ? 'Azt mondtad, napközben van valaki otthon.'
      : 'Azt mondtad, napközben senki sincs otthon. Ilyenkor az időzítő indítja a programot, a szárítógép pedig csak akkor megy, ha valaki otthon van.';
  @override
  String regelThuiskomst(String tijd) =>
      '$tijd körül érsz haza: akkorra a program épp kész.';
  @override
  String get regelOffGrid =>
      'Szigetüzem: az app csak azt tervezi be, amit az akkumulátorod és az invertered bír.';
  @override
  String waaromSchatting(String tijd) =>
      'Becslés az időjárás-előrejelzésből (állapot: $tijd). Minél távolabbi, annál bizonytalanabb.';
  @override
  String waaromTeWeinig(String kwh, String grens) =>
      'A legjobb időpontban a paneleid csak ${approxKwh(kwh)}-val adnak több saját napenergiát, mint egy szokásos időpontban. $grens\u00A0kWh alatt az app nem mond időpontot.';
  @override
  String waaromBewaar(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag egy mosás ${approxKwh(kwhDag)} saját napenergiát kaphat, ${isToday ? 'ma' : 'holnap'} ${approxKwh(kwhNu)}-t. Az app csak akkor mondja, hogy „hagyd a mosást”, ha egy későbbi nap legalább $grens\u00A0kWh-val többet ad.";
  @override
  String somEigenTarief(String prijs, String terug, String verschil) =>
      'A saját díjaddal: az áram vétele $prijs/kWh, a visszatáplálás $terug. Minden saját magad által felhasznált kWh tehát $verschil megtakarítás.';
  @override
  String somSchatting(String bereik, String laag) =>
      'Nem adtad meg a saját díjadat. Az app az országodra vonatkozó becsléssel számol: egy saját magad által felhasznált kWh $bereik megtakarítás. Az alsó értéket vesszük: $laag.';
  @override
  String get bronSchatting =>
      'Becslés az országodra: a SunMoment saját kutatása az áramárakról és a visszatáplálás díjáról (2026. október–november).';
  @override
  String get somNietGeteld =>
      'Nem számít bele: a többi áramfogyasztásod, és amit egy házi akkumulátor csinál.';
  @override
  String somAlleenGemarkeerd(String aan, String timer) =>
      'Csak azok az indítások számítanak, amelyeket „$aan” vagy „$timer” jelöléssel láttál el.';
  @override
  String somBeurten(int n, String kwh) => '$n indítás: összesen ${approxKwh(kwh)} plusz saját napenergia.';
  @override
  String somGewoonMoment(String van, String tot, String prijs) =>
      'Szokásos időpont ($van–$tot): átlagosan $prijs/kWh.';
  @override
  String somGewoonte(String uren, String prijs) =>
      'A szokásod ($uren): átlagosan $prijs/kWh.';
  @override
  String somOpMoment(String naam, String prijs) =>
      '$naam a tervezett időpontban: átlagosan $prijs/kWh.';
  @override
  String get somPrijzenEigen =>
      'Árak: amiket te adtál meg.';
  @override
  String somPrijzenVast(String bron) =>
      'Árak: az ezekhez az órákhoz tartozó fix árak ($bron).';
  @override
  String prijsKansNegatief(String van, String tot, {required bool isToday}) =>
      "${isToday ? "Ma" : "Holnap"} $van és $tot között negatív lehet az ár. Ez becslés, ezért nem biztos. Amit úgyis el kell indítani, azt akkor indítsd el.";
  @override
  String prijsKansNegatiefNu(String tot) =>
      "Az ár most negatív lehet, $tot-ig. Ez becslés, ezért nem biztos. Amit úgyis el kell indítani, azt most indítsd el.";
  @override
  String prijsKansNegatiefZon(String van, String tot) =>
      "$van és $tot között negatív lehet az ár: a betáplálás akkor pénzbe kerülhet neked. Akkor használj el magad, amennyit csak tudsz.";
  @override
  String schattingBeurt(String prijs, String lo, String hi, String gewoon, String van, String tot) =>
      'Becsült ár a program alatt: átlagosan $prijs/kWh, valószínűleg $lo és $hi között. Egy szokásos időpontban ($van–$tot) aznap: átlagosan $gewoon. Becslés, nem tőzsdei ár.';
  @override
  String beursBeurt(String prijs, String gewoon, String van, String tot) =>
      'Tőzsdei ár a program alatt: átlagosan $prijs/kWh. Egy szokásos időpontban ($van–$tot) aznap: átlagosan $gewoon.';
  @override
  String beursZonder({required bool net}) => net
      ? 'A hálózati elosztód díjával, adók és a szolgáltatód felára nélkül.'
      : 'Adók, hálózati díjak és a szolgáltatód felára nélkül.';
  @override
  String regelWakker(String van, String tot) =>
      'Azt, amit magad kapcsolsz be, és a szárítógépet az app csak $van és $tot között tervezi be.';
  @override
  String get regelGoedkoopst =>
      'Az app a legolcsóbb, még elérhető időpontot választja.';
  @override
  String get somGoedkoopBeurt =>
      'Minden indításnál az árkülönbséget nézzük: az összehasonlító ár mínusz az adott pillanatban érvényes ár. Ez a különbség szorozva az indítás kWh-jával a megtakarításod. A saját áraiddal számolunk, a jelölés idejéből.';
  @override
  String get somTip =>
      'Tippenként: a forrás szerinti kWh × a saját árad.';
  @override
  String somMetUren(String som) =>
      'Az olcsó óráiddal: $som';
  @override
  String somMetEenPrijs(String som) =>
      'Egy árral: $som';
  @override
  String somOpZon(String som) =>
      'Saját napenergiával: $som';
  @override
  String somGoedkoopTips(String geld) =>
      'Olcsó órák és tippek: $geld';
  @override
  String ogSom(String zon, String vast, String beurten) =>
      'Nap: ${approxKwh(zon)}. Állandó fogyasztás: ${approxKwh(vast)}. Tervezett indítások: ${approxKwh(beurten)}.';
  @override
  String ogSomBatterij(String begin, String eind) =>
      'Akkumulátor: ${approxKwh(begin)} a nap elején, ${approxKwh(eind)} a végén.';
  @override
  String ogSomKrap(String reserve) =>
      'Szűkös: az akkumulátor a nap végén ${approxKwh(reserve)} alatt van, vagy lemerül. Ennyit tart meg az app magától tartaléknak.';
  @override
  String get taalLandWijzig => 'Módosítás';
  @override
  String get beveiligingMail =>
      'Biztonsági probléma? Írj nekünk e-mailt.';
  @override
  String get meldingAanzetten => 'Bekapcsolás';
  @override
  String get urenOntbreken =>
      'Válaszd ki, mely órák olcsóbbak. Addig az app egy árral számol.';
  @override
  String urenVerlopen(String naam) =>
      'Az app nem biztos abban, hogy az óráid ($naam) még helyesek. Frissítsd az appot, vagy add meg te az olcsó óráidat. Addig az app egy árral számol.';
  @override
  String get urenKiezen =>
      'Válaszd ki az olcsó órákat';
  @override
  String get uurprijzenNogNiet =>
      "Erre a napra még nincsenek órás árak. A holnapi árak általában délután vagy este érkeznek.";
  // Group AB (round 5): the hourly prices could not be asked for.
  @override
  String get abUurprijzenGeenVerbinding =>
      "Nincs kapcsolat, ezért erre a napra nem érkeztek meg az órás árak.";
  @override
  String dektMetZon(int pct) => 'A nap ${approxPercent(pct)}-ot fedez.';
  @override
  String dektKort(int pct) => '${approxPercent(pct)} napból';
  @override
  String morgenTijd(String tijd) => 'holnap $tijd';
  @override
  String startMorgenRond(String tijd) => 'Indulás holnap $tijd körül';
  @override
  String netbedrijfAndereZone({required bool oost}) => oost
      ? 'A hálózati elosztód Kelet-Dániában van (DK2), a településed Nyugat-Dániában (DK1). Az app a hálózati elosztód árait használja.'
      : 'A hálózati elosztód Nyugat-Dániában van (DK1), a településed Kelet-Dániában (DK2). Az app a hálózati elosztód árait használja.';
  @override
  String get teWeinigZonKort =>
      'A paneleid túl kevés áramot adnak a készülékeidhez.';
  @override
  String get huisOnder16 =>
      'Még nem vagy 16 éves? Akkor előbb kérdezd meg az egyik szülődet.';
  @override
  String get huisQrUitleg =>
      'Egymás mellett vagytok? Olvasd be ezt a kódot a másik telefonnal: Van kódom, majd Kód beolvasása.';
  @override
  String get huisQrLabel =>
      'Kód QR-kódként. Olvasd be a másik telefonnal';
  @override
  String get huisScan =>
      'Kód beolvasása';
  @override
  String get huisScanUitleg =>
      'Tartsd a kamerát a másik telefon QR-kódja felé.';
  @override
  String get huisGeenCamera =>
      'A kamera itt nem működik. Illeszd be vagy írd be a kódot.';
  @override
  String get kwhWatIs =>
      'Mi a kWh?';
  @override
  String kwhUitleg(String wasKwh) =>
      'A kWh az áram mennyisége. Az app egy mosást kb. $wasKwh\u00A0kWh-nak számol.';
  @override
  String get zonBalkUitleg =>
      'Minél hosszabb a csík, annál többet süt aznap a nap.';
  @override
  String ochtendRegel(String name, String doen, String daarna) =>
      '$name: $doen.${daarna.isEmpty ? '' : ' $daarna'}';
  @override
  String teWeinigZon({required bool isToday}) =>
      'A paneleid ${isToday ? 'ma' : 'holnap'} túl kevés áramot adnak a készülékeidhez. Kapcsold be őket, amikor neked jó.';
  @override
  String get zonVergelijk =>
      clockTexts('Egy szokásos időponthoz képest 07:00 és 22:00 között: csak a saját napenergia többlete számít megtakarításnak.');
  @override
  String get checkMeldingKlaar => 'A következő értesítés ütemezve van';
  @override
  String get checkMeldingGeen =>
      'Most nincs értesítés ütemezve. Ez normális, ha nem közeleg jó időpont, vagy ha nem értesítési napod van.';
  @override
  String get checkGeplandGeenPanelen =>
      'Nincs reggeli értesítés ütemezve. Ez normális, ha ma már nem jön olcsó időszak, vagy ha ma nem értesítési napod van.';
  @override
  String proefStartKort(int dagen) =>
      'A próbaidőszak akkor indul, amikor megérinted a gombot, és $dagen napig tart.';
  @override
  String get plaatsVraag =>
      'Hol laksz?';
  @override
  String get apparatenVraag =>
      'Milyen gépeket használsz?';
  @override
  String get meldingGoedkoop =>
      'Küldj értesítést az olcsó órákról';
  @override
  String get ogOpHetNet =>
      'Hálózatra csatlakozik';
  @override
  String get koopGeeftJe =>
      'Egyszeri vásárlással ezt kapod:';
  @override
  String get netbedrijfGeen =>
      'Nincs ilyen nevű hálózati elosztó.';
  @override
  String goedkoopUitlegGewoonte(String uren) =>
      'A szokásodhoz képest: az aznapi $uren közötti átlagárhoz.';
  @override
  String planScheeltGewoonte(String money) =>
      'A szokásodhoz képest ez a terv kb. $money megtakarítást hoz';
  @override
  String get netbedrijfVraag =>
      'A hálózati elosztód';
  @override
  String get netbedrijfHint =>
      'A neve rajta van a számládon.';
  @override
  String get netbedrijfZoek =>
      'Keresés';
  @override
  String get netbedrijfNietGeladen =>
      'A listát nem sikerült betölteni. Ellenőrizd az internetkapcsolatot, és próbáld újra.';
  @override
  String get contractCheckTitel =>
      'Hozzád illik a szerződésed?';
  @override
  String get contractCheckKanNiet =>
      'Hozzád illik a szerződésed? Ennél a szerződésnél ezt az app még nem tudja kiszámolni.';
  @override
  String contractCheckTekst(int beurten, String eigen, String een) =>
      'Indítások múlt hónapban: $beurten. Az olcsó órás szerződéseddel ${approx(eigen)} volt az áruk, egy árral ${approx(een)} lett volna.';
  @override
  String contractCheckTekstSinds(int beurten, String sinds, String eigen, String een) =>
      'Indítások $sinds óta: $beurten. Az olcsó óráidban ${approx(eigen)} volt az áruk, egy árral ${approx(een)} lett volna.';
  @override
  String contractCheckNogNiet(int beurten, int nodig) =>
      'Indítások múlt hónapban: $beurten/$nodig. A szerződés-ellenőrzés $nodig indítástól jelenik meg.';
  @override
  String get contractCheckPast =>
      'Ezeknél a gépeknél illik hozzád a szerződésed.';
  @override
  String get contractCheckNiet =>
      'Ezeknél a gépeknél egyetlen árral olcsóbban jöttél volna ki.';
  @override
  String get contractCheckScope =>
      'Csak a mosógépre, a mosogatógépre és a szárítógépre. A többi áramod nem számít bele.';
  @override
  String get prijsEenVergelijk =>
      'Egész nap egy ár (összehasonlításhoz)';
  @override
  String get nuGoedkoopSchakelaar =>
      'Értesítés, amikor olcsó lesz';
  @override
  String get nuGoedkoopUitleg =>
      'Amikor kezdődnek az olcsó órák, és még nem jelezted, hogy a géped megy.';
  @override
  String get nuGoedkoopTitel =>
      'Most olcsó';
  @override
  String nuGoedkoopTekst(String apparaten, String tot) =>
      'Jó pillanat: $apparaten. Olcsó eddig: $tot.';
  @override
  String proefStartTitel(int dagen) =>
      'Próbáld ki a SunMomentet $dagen napig ingyen';
  @override
  String proefStartUitleg(int dagen) =>
      'A próbaidőszak akkor indul, amikor megérinted a gombot, és $dagen napig tart. Utána csak a mai legnaposabb időszak marad ingyenes.';
  @override
  String get proefStartDicht =>
      'A próbaidőszak után ez lezárul, amíg meg nem veszed:';
  @override
  String proefStartPrijs(String prijs) =>
      'A teljes verzió ára $prijs, egyszeri fizetéssel. Nincs előfizetés.';
  @override
  String proefStartKnop(int dagen) =>
      'Indítsd el ingyen $dagen napra';
  @override
  String proefGestart(int dagen) =>
      'Elindult a próbaidőszakod: $dagen napig minden elérhető.';
  @override
  String proefUitlegVast(int dagen) =>
      'A próbaidőszak $dagen napig tart attól a naptól, amikor elindítottad.';
  @override
  String get winkelWegIos =>
      'Az App Store most nem érhető el. Nyisd meg az App Store-t, nézd meg, hogy be vagy-e jelentkezve, aztán próbáld újra.';
  @override
  String get geenAankoopIos =>
      'Ezen az Apple-fiókon nem található vásárlás.';
  @override
  String checkAchtergrondOudIos(String tijd) =>
      'Utoljára magától frissült: $tijd. Időnként nyisd meg a SunMomentet, így az értesítések pontosak maradnak.';
  @override
  String meldingNietGekomenIos(String tijd) =>
      'Az értesítés ($tijd) még nem jött meg.';
  @override
  String get hulpIntroIos =>
      'Így továbbra is megkapod az értesítéseidet:';
  @override
  List<String> get hulpStappenIos => const [
        'Időnként nyisd meg a SunMomentet. Ilyenkor az app előkészíti a következő napok értesítéseit.',
        'Ellenőrizd, hogy be vannak-e kapcsolva az értesítések: Beállítások → Értesítések → SunMoment.',
        // u2msg (low of D10): Low Power Mode stops the background refresh.
        'Kapcsold be az Appfrissítés a háttérben funkciót: Beállítások → Általános → Appfrissítés a háttérben → SunMoment. Az alacsony fogyasztású mód szünetelteti.',
      ];
  @override
  String get widgetPinUitlegIos =>
      'Tartsd megérintve a Főképernyő egy üres részét. Utána add hozzá a SunMoment-widgetet.';
  @override
  String get vooruitTitel =>
      'Ma talán kisüt a nap';
  @override
  String get vooruitTekst =>
      'Az időjárás-előrejelzés régi. Nyisd meg a SunMomentet, és látod a mai tervet.';
  @override
  String proefResultaat(int beurten, int tips, String kwh, String? geld) =>
      'A próbaidőszakodban: ${[
        if (beurten > 0) '$beurten indítás',
        if (tips > 0) '$tips tipp',
      ].join(' és ')}, ${approxKwh(kwh)} fogyasztás${geld == null ? '' : '. Ez becslésünk szerint $geld megtakarítást jelentett.'}';
  @override
  String terugverdienNog(int beurten, String prijs) =>
      'Még ${approx(beurten)} indítás, és behozod az árát ($prijs).';
  @override
  String proefAlTerug(String prijs) =>
      'Ez becslés szerint már több, mint a SunMoment ára ($prijs).';
  @override
  String get terugverdiendTitel =>
      'A SunMoment megtérült (becslés)';
  @override
  String terugverdiendTekst(String bespaard, String prijs) =>
      'Amióta elkezdted, ${approx(bespaard)} megtakarítást hozott. A SunMoment ára $prijs volt.';
  @override
  String eersteWeek({required bool panelen, bool timer = true, bool knop = true}) => panelen
      ? 'Így működik: az app kiválasztja a legnaposabb napokat, hetente nagyjából 2–3-at, ${timer ? 'és megmondja, hány órára állítsd az időzítőt' : 'és megmondja, hány órakor kapcsold be a készüléket'}. Szürke nap? Akkor megmondja, megéri-e várni.${knop ? ' Koppints a „${timer ? timerGezet : gedaan}” gombra, amikor megteszed; többet nem kell megjegyezned.' : ''}'
      : 'Így működik: minden nap látod, mit tehetsz ma a spórolásért. Koppints a gombra, amikor megteszed: így az app számolja, mennyit spórolsz.';
  @override
  String prijsGoedkoopTitel(String venster, {required bool isToday}) =>
      '${isToday ? 'Ma olcsóbb' : 'Holnap olcsóbb'}: $venster';
  @override
  String get widgetTijdMaaktNietUit => 'Mindegy, mikor';
  @override
  String widgetBatterij(int pct, {required bool isToday}) =>
      isToday ? 'Akku ma este ${approxPercent(pct)}' : 'Akku holnap este ${approxPercent(pct)}';
  @override
  String get meldingenGeenTijd =>
      'A te áramárad mellett mindegy, mikor. Ezért az app nem küld értesítést.';
  @override
  String get ritmeElkeDag => 'Minden nap';
  @override
  String get panelenOngeveer => 'Nagyjából hány panel?';
  @override
  String panelenGeschat(String panelen) =>
      'Ekkor az app ennyivel számol: $panelen. A terv így becslés.';
  @override
  String get meerDetails => 'További részletek';
  @override
  String get meesteZon => 'a legtöbb napsütés';
  @override
  String get panelenVraag =>
      'Vannak napelemeid?';
  @override
  String get contractVraag =>
      'Hogyan fizetsz az áramért?';
  @override
  String get contractEen =>
      'Egész nap ugyanaz az ár';
  @override
  String get contractVast =>
      'Meghatározott órákban olcsóbb';
  @override
  String get contractUur =>
      'Minden órában vagy negyedórában más ár';
  @override
  String get contractHint =>
      'Nézd meg a számládat. Két vagy több különböző ár kWh-nként: meghatározott órákban olcsóbb. Egy ár, vagy kétszer ugyanaz az ár: egész nap ugyanaz az ár.';
  @override
  String get contractDk =>
      clockTexts('Szinte minden hálózati elosztó 17:00 és 21:00 között többet kér. Az app ezt figyelembe veszi.');
  @override
  String get contractUurGeen =>
      "Az app a lakóhelyedre nem tudja mutatni az órás árakat. Ezeket a szolgáltatód appjában nézd meg.";
  // 24 December 2026: hourly prices stopped (kEnerginetPrices off).
  @override
  String get contractUurGestopt =>
      "Az app itt egyelőre már nem mutat órás árakat: ezeket az árakat már nem használhatjuk. Ezeket a szolgáltatód appjában nézd meg.";
  @override
  String get welkeUren =>
      'Mely órák olcsóbbak?';
  @override
  String get eigenUren =>
      'Saját óráim';
  @override
  String get goedkoopVan =>
      'Olcsó ettől:';
  @override
  String get goedkoopTot =>
      'eddig:';
  @override
  String get weekendGoedkoop =>
      'Egész hétvégén olcsó';
  @override
  String get extraBlok =>
      'Még egy olcsó időszak';
  @override
  String get weekendEigenUren =>
      'Más olcsó órák hétvégén';
  @override
  String get seizoenEigenUren =>
      'Más olcsó órák nyáron vagy télen';
  @override
  String get seizoenUitleg =>
      'Válaszd ki a hónapokat, amelyekben mások az órák. A többi hónapban a fenti órák érvényesek.';
  @override
  String get seizoenMaanden =>
      'Melyik hónapokban?';
  @override
  String get seizoenGeenMaand =>
      'Válassz legalább egy hónapot. Hónap nélkül ezek az órák soha nem érvényesek.';
  @override
  String get seizoenWeekendVoorrang =>
      'Hétvégén az érvényes, amit a hétvégére választottál, ezekben a hónapokban is.';
  @override
  String get nlVoorstel =>
      'Általában így van. Egyes régiókban másképp: nézd meg a szerződésed.';
  @override
  String get prijzenVraag =>
      'Mennyibe kerül egy kWh? Üresen is hagyhatod.';
  @override
  String get bandLaag =>
      'Ingyenes vagy nagyon olcsó';
  @override
  String get bandDal =>
      'Olcsó órák';
  @override
  String waaromDeelsGoedkoop(String tijd) =>
      "A program egy része az olcsó órákban fut ($tijd).";
  @override
  String get bandMidden =>
      'Átlagos órák';
  @override
  String get bandPiek =>
      'Drága órák';
  @override
  String get prijsPerKwh =>
      'Ár kWh-nként';
  @override
  String get geenGoedkoopMoment =>
      'Ma már nem fér bele olcsó időpont.';
  @override
  String get heleDagGoedkoop =>
      'Ma egész nap az alacsonyabb díjad érvényes. Mindegy, mikor.';
  @override
  String get eenPrijs =>
      'Egész nap ugyanazt az árat fizeted. Ezért mindegy, mikor.';
  @override
  String get prijsUitnodiging =>
      'Add meg az áraidat, és látod, mennyit spórolsz.';
  @override
  String get prijzenInvullen =>
      'Árak megadása';
  @override
  String get goedkoopTitel =>
      'Olcsó órák és tippek';
  @override
  String get goedkoopUitleg =>
      clockTexts('Az aznapi 07:00 és 22:00 közötti átlagárhoz képest.');
  @override
  String get tipKop =>
      'Tipp';
  @override
  String get tipWas30 =>
      'Moss 30 °C-on 40 °C helyett. Így a gép csak az áram harmadát-felét használja.';
  @override
  String get tipWasEco =>
      'Válaszd az eco 40–60 programot. Átlagosan 25%-kal kevesebb áramot használ, mint a pamutprogram.';
  @override
  String get tipWasVol =>
      'Mindig teli dobbal moss.';
  @override
  String get tipVaatEco =>
      'Állítsd a mosogatógépet eco programra. Ez több mint 25% áramot takarít meg.';
  @override
  String get tipVaatVol =>
      'Csak akkor indítsd a mosogatógépet, ha teljesen tele van. Így ritkábban megy: ha mindig tele indítod, nem háromnegyedig töltve, majdnem 20% áramot takarítasz meg.';
  @override
  String get tipVoorspoelen =>
      'Ne öblítsd el előre az edényeket meleg vízzel.';
  @override
  String get tipLijn =>
      'Ma napos idő van. Teregesd ki a ruhát a szárítógép helyett.';
  @override
  String get tipWarmtepomp =>
      'A hőszivattyús szárító körülbelül 70%-kal kevesebb áramot használ, mint egy hagyományos.';
  @override
  String get doeIk =>
      'Így teszek';
  @override
  String get nietVoorMij =>
      'Nem nekem való';
  @override
  String get tipGeteld =>
      'Beszámítva';
  @override
  String contractHintLand(String naam) =>
      'A számládon ez így szerepel: $naam.';
  @override
  String bron(String b) =>
      'Forrás: $b';
  @override
  String dalKwh(String kwh) =>
      '${approxStart(withKwh(kwh))} az olcsó órákban';
  @override
  String tipScheelt(String x) =>
      'Alkalmanként ${approx(x)} megtakarítás.';
  @override
  String goedkoopWeek(int n) =>
      'Ezen a héten $n× az olcsó órákban';
  @override
  String tipsAantal(int n) =>
      'Megfogadott tippek: $n';
  @override
  String urenSamenvatting(String uren,
          {required bool weekend, required bool feestdagen, bool zondag = false}) =>
      'Olcsó: $uren${weekend ? ', egész hétvégén' : ''}${zondag ? ', egész vasárnap' : ''}${feestdagen ? ' és ünnepnapokon' : ''}';
  @override
  String get huisNieuweCode =>
      'Új összekapcsolási kód készítése';
  @override
  String get huisNieuweCodeVraag =>
      'Tedd ezt, ha olyan valakinél is megvan a kód, akinek nem kellene látnia az indításaidat, például egy régi telefonon. Ez a telefon ezután csak az új kódot használja. Kérd meg a háztartás többi tagját, hogy mielőbb adják meg az új kódot a telefonjukon: addig, akinél a régi kód van, még látja, amit ők megosztanak.';
  @override
  String get huisNieuweCodeKnop =>
      'Új kód készítése';
  @override
  String get huisNieuweCodeGemaakt =>
      'Elkészült az új kód. Küldd el a háztartás többi tagjának.';
  @override
  String get huisVerhuisd =>
      'Valaki a háztartásodból új kódot készített. Kérd el az új kódot, és add meg lent.';
  @override
  String get huisOpnieuwKoppelen =>
      'Biztonsági mentés visszaállítása után ez a telefon már nincs összekapcsolva. Kapcsold össze újra.';
  @override
  String meldingDag(DayNote n, String tijd) => switch (n) {
        DayNote.planned => 'Értesítés ütemezve: $tijd.',
        DayNote.sent => 'Értesítés elküldve: $tijd.',
        DayNote.heldBack => 'Az értesítés ($tijd) még nem jött meg: az Android visszatartja.',
        DayNote.off => 'Nincs értesítés: a reggeli értesítés ki van kapcsolva.',
        DayNote.quiet => 'Nincs értesítés: az értesítések szünetelnek.',
        DayNote.noForecast => 'Nincs értesítés: még nem volt időjárás-előrejelzés.',
        DayNote.trialOver => 'Nincs értesítés: a próbaidőszak lejárt.',
        DayNote.trialNotStarted => 'Nincs értesítés: a próbaidőszak még nem kezdődött el.',
        DayNote.otherZone => 'Nincs értesítés: a telefonod másik időzónában volt.',
        DayNote.noGoodMoment => 'Nincs értesítés: nem volt jó napos időpont.',
        DayNote.rhythm => 'Nincs értesítés: ez nem a legnaposabb napjaid egyike.',
        // u2msg (D70): the steady sun, not the rhythm.
        DayNote.steady => 'Nincs értesítés: ugyanannyi napsütés, mint az előző napokon, és azokra már kaptál értesítést.',
        DayNote.notRun => 'Nincs értesítés: az appnak nem volt alkalma tervezni.',
      };
  @override
  String get meldingPerDag => 'Naponként';
  @override
  String get checkAllesGoed => 'Ezen a telefonon minden rendben van az értesítéshez.';
  @override
  String get fixMeldingen => 'Értesítések bekapcsolása';
  @override
  String get fixBatterij => 'Akkumulátor-beállítás megnyitása';
  @override
  String fixUitleg(String merk) => 'Súgó: $merk';
  @override
  String zonKwh(String kwh) => '${approxStart(withKwh(kwh))} saját napenergia';
  @override
  String planScheelt(String money) => 'Ez a terv kb. $money megtakarítást hoz';
  @override
  String get overzichtTitel =>
      "A megtakarításod";
  @override
  String get dezeWeek => 'Ezen a héten';
  @override
  String get dezeMaand => 'Ebben a hónapban';
  @override
  String get sindsBegin => 'A kezdés óta';
  @override
  String waardVanaf(String money, int year) =>
      'Ha a szaldós elszámolás véget ér ($year), ugyanennyi saját napenergia ${approx(money)} értékű. Amit addig teszel, az még a szaldós elszámolás alá esik.';
  @override
  String overzichtUitleg({required bool geld}) => geld
      ? 'Becslés: amennyit egy-egy indítás nagyjából fogyaszt. Pénz: a saját napenergia többlete, szorozva azzal, mennyivel ér többet ennek egy kWh-ja, mint egy visszatáplált.'
      : 'Becslés: amennyit egy-egy indítás nagyjából fogyaszt.';
  @override
  String get overzichtSamen =>
      'A hét és a hónap az egész háztartást számolja. A kezdés óta: csak a saját indításaid.';
  @override
  String get voorwaarden => 'Feltételek';
  @override
  String get koopGeldTerug =>
      "Nem vagy elégedett? A vásárlástól számított 14 napon belül visszakérheted a pénzed.";
  @override
  String get ogVraag =>
      "Nincs csatlakozás az áramhálózatra (ház, kunyhó, hajó, lakóautó)";
  @override
  String get ogVraagUitleg =>
      'Kunyhóhoz, hajóhoz, lakóautóhoz vagy házhoz, ahol csak panelek és akkumulátor van. Az app ekkor kWh-ban és akkuban számol, nem pénzben.';
  @override
  String get ogTitel =>
      'Szigetüzem és akkumulátor';
  @override
  String ogKort(String kwh, int pct) =>
      'Akku $kwh\u00A0kWh, ${percent(pct)} használható';
  @override
  String get ogBatterijKwh =>
      'Mekkora az akkumulátorod?';
  @override
  String get ogBatterijKwhHint =>
      'Volt × Ah ÷ 1000. Például 12\u00A0V × 200\u00A0Ah = 2,4 kWh.';
  @override
  String get ogSoort =>
      'Akku típusa';
  @override
  String get ogLithium =>
      'Lítium (LiFePO4)';
  @override
  String get ogLood =>
      'Ólomsavas, AGM vagy zselés';
  @override
  String ogBruikbaar(int pct) =>
      'Az akku legfeljebb ${percent(pct)}-át használod';
  @override
  String get ogBruikbaarUitleg =>
      'Az ólomakku sokkal hamarabb tönkremegy, ha félnél jobban lemeríted. Akkor is kopik, ha sokáig nem töltődik fel teljesen. Ezért időnként töltsd fel teljesen.';
  @override
  String get ogVerbruik =>
      'Napi fogyasztás nagy gépek nélkül';
  @override
  String get ogVerbruikUitleg =>
      'Hűtő, lámpák, szivattyú, töltés és maga az invertered. A mosógép nem: azt az app tervezi.';
  @override
  String get ogSchatten =>
      'Segíts megbecsülni';
  @override
  String ogApparaat(int n) =>
      '$n. eszköz';
  @override
  String get ogWatt =>
      'Watt';
  @override
  String get ogUren =>
      'Óra naponta';
  @override
  String ogSchatting(String kwh) =>
      'Összesen ${approxKwh(kwh)} naponta';
  @override
  String get ogOmvormer =>
      'Hány wattot tud adni az invertered?';
  @override
  String get ogOmvormerUitleg =>
      'Az adattáblán áll. Hagyd üresen, ha nem tudod.';
  @override
  String get ogWaarschuw =>
      'Figyelmeztess előző este a szűkös nap előtt';
  @override
  String get ogKaartTitel =>
      'Az akkumulátorod';
  @override
  String ogNu(int pct) =>
      'Most ${approxPercent(pct)}';
  @override
  String ogAvond(int pct, {required bool isToday}) =>
      isToday ? 'Ma este ${approxPercent(pct)}' : 'Holnap este ${approxPercent(pct)}';
  @override
  String ogOver(String kwh, {required bool isToday}) =>
      isToday ? 'Ma marad: ${approxKwh(kwh)} a mosásra.' : 'Holnap marad: ${approxKwh(kwh)} a mosásra.';
  @override
  String ogGenoeg({required bool isToday}) =>
      isToday ? 'Ma elég az alapfogyasztásra, nagy gépekre kevés marad.' : 'Holnap elég az alapfogyasztásra, nagy gépekre kevés marad.';
  @override
  String ogTekort({required bool isToday}) =>
      isToday ? 'Ma szűkös: takarékoskodj, vagy tervezd be az aggregátort.' : 'Holnap szűkös: takarékoskodj, vagy tervezd be az aggregátort.';
  @override
  String ogGrijsVanaf(int weekday) =>
      'Szűkös lesz az áram ettől a naptól: ${weekdagLang(weekday)}. Inkább moss korábban.';
  @override
  String get ogGeschat =>
      'Becslés: az app nem tudja, mennyire van tele az akkud.';
  @override
  String get ogStandKnop =>
      'Mennyire van tele most?';
  @override
  String get ogStandVraag =>
      'Mennyire van most tele az akkud?';
  @override
  String get ogStandUitleg =>
      'Nézd meg az akkumonitoron vagy az inverteren.';
  @override
  String ogPastNiet(String names, {required bool isToday}) =>
      isToday ? 'Ma nem fér bele az akkuba: $names.' : 'Holnap nem fér bele az akkuba: $names.';
  @override
  String ogTeZwaar(String names) =>
      'Túl erős az invertered számára: $names.';
  @override
  String get ogKoudeWas =>
      "A hideg mosás nem melegíti a vizet, és sokkal kevesebb áram kell hozzá.";
  @override
  String get ogMeldingTitel =>
      'Holnap szűkös lesz az áram';
  @override
  String ogMeldingLeegOm(String tijd) =>
      'Az akkud holnap $tijd körül valószínűleg lemerül. Érdemes takarékoskodni, vagy betervezni az aggregátort.';
  @override
  String ogMeldingTekst(int pct, {required bool empty}) =>
      empty ? 'Az akkud holnap valószínűleg lemerül. Érdemes takarékoskodni, vagy betervezni az aggregátort.' : 'Az akkud holnap kb. ${percent(pct)}-ra esik. Érdemes takarékoskodni.';
  @override
  String get prijsKop => 'Dinamikus szerződés';
  @override
  String prijsGoedkoopst(String names, String venster,
          {required bool nacht}) =>
      'Legolcsóbb időpont${nacht ? ' (éjjel)' : ''}: $venster ($names)';
  @override
  String prijsDuur(String venster, {required bool isToday}) =>
      'Az áram ${isToday ? 'ma' : 'holnap'} $venster drága.';
  @override
  String prijsNegatief(String van, String tot, {required bool isToday}) =>
      "A tőzsdei ár ${isToday ? "ma" : "holnap"} $van és $tot között nulla alatt van. Az áram akkor a legolcsóbb a nap folyamán. Amit úgyis el kell indítani, azt akkor indítsd el.";
  @override
  String prijsNegatiefNu(String tot) =>
      "A tőzsdei ár most nulla alatt van, $tot-ig. Az áram most a legolcsóbb a nap folyamán. Amit úgyis el kell indítani, azt most indítsd el.";
  @override
  String get prijsBron =>
      'Tőzsdei árak (dinamikus szerződés): Energinet (www.energidataservice.dk), CC BY 4.0. Az app naponta rangsorolja őket.';
  @override
  String get schattingLabel =>
      "Becslés";
  @override
  String get schattingLabelUitleg =>
      "Becslés, nem tőzsdei ár. Koppints a magyarázatért.";
  @override
  String get schattingUitlegTitel =>
      "Így készítjük ezt a becslést";
  @override
  String get schattingKopEigen =>
      "Saját számításunk";
  @override
  String get schattingKopHoe =>
      "Így számolunk";
  @override
  String get schattingKopGoed =>
      "Mennyire jó a becslés?";
  @override
  String get schattingKopBronnen =>
      "Források";
  @override
  String get schattingKopNiet =>
      "Amit nem használunk";
  @override
  String get schattingEigen =>
      "Az appban látható órás árak a SunMoment saját becslései. Ez nem a valódi tőzsdei ár, és a valódi ár eltérhet. Ezért becslésnél nem látsz összeget arról, mennyibe kerül neked egy kWh.";
  @override
  String get schattingMethodeNu =>
      "Az áramtőzsde minden nap közzéteszi a másnapi órás árakat. Az appnak nincsenek meg ezek az árak a te országodra, ezért magunk számoljuk ki őket. A szomszédos országok tőzsdei áraiból indulunk ki, ahogyan az Energinet nyílt licenccel közzéteszi őket, és a németországi és dániai szél-, nap- és fogyasztási előrejelzésekkel igazítjuk őket.";
  @override
  String get schattingMethodeVooruit =>
      "Azokra a napokra, amelyeknek még nincs ára, előre számolunk. Csak az adott terület elmúlt napjainak valódi árait nézzük, valamint a napot és az órát. Időjárás-előrejelzést itt nem használunk. Minél távolabbi a nap, annál bizonytalanabb.";
  @override
  String schattingFout(String cent) =>
      "Átlagosan a becslés körülbelül $cent centtel tért el kWh-nként a valódi ártól.";
  @override
  String schattingTop3(int n) =>
      "Ha a nap 3 legolcsóbb óráját nézzük, a becslés átlagosan 10-ből $n esetben találta el őket.";
  @override
  String schattingBand(int n) =>
      "Néha egy sávot látsz: „valószínűleg … és … között”. 10 esetből $n esetben a valódi ár ebbe a sávba esett.";
  @override
  String get schattingNietTeMeten =>
      "A te országodra ezt nem tudjuk megmérni, mert a valódi ár nincs meg nekünk. Ezért hasonló területeken mérünk, ahol ismerjük a valódi árat. A te országodban a becslés jobban eltérhet.";
  @override
  String get schattingAchterafGemeten =>
      "Ezt úgy mérjük, hogy utólag összevetjük a becslést a valódi árral.";
  @override
  String schattingGemetenOp(String waar) =>
      "Mérés helye: $waar.";
  @override
  String get schattingZekerHoog =>
      "Megbízhatóság: magas.";
  @override
  String get schattingZekerMiddel =>
      "Megbízhatóság: közepes. Irányként használd a becslést, ne ígéretként.";
  @override
  String get schattingZekerLaag =>
      "Megbízhatóság: alacsony. Csak durva irányként használd a becslést.";
  @override
  String schattingBijgewerkt(String datum) =>
      "Ezek a számok frissítve: ${datumEind(datum)}";
  @override
  String get schattingBronnenUitleg =>
      "A becslés a saját munkánk, nyílt adatokból készült. Ezeket az adatokat feldolgoztuk. Az adatok készítői a becslést nem készítették és nem hagyták jóvá.";
  @override
  String get schattingNiet =>
      "Rólad semmi nem megy el: az app csak az árzónád fájlját tölti le, ami ott mindenkinek ugyanaz. Mint minden kérésnél, a szerver látja az IP-címedet (lásd az adatvédelmi nyilatkozatot). Nem használunk fizetős tőzsdei adatot, csak licenccel vagy írásos engedéllyel rendelkező nyílt adatot.";
  @override
  String get schattingTwijfel =>
      "Bizonytalan vagy? Nézd meg a szolgáltatód appjában: ott a valódi árad.";
  @override
  String get schattingWebsite =>
      "Bővebben a weboldalunkon";
  @override
  String get schattingNietBeschikbaar =>
      "A területedre most nincs becslés az órás árra. Az app ilyenkor nem használ órás árakat.";
  @override
  String schattingFoutVergelijkbaar(String cent) =>
      "A tiédhez hasonló területeken a becslés átlagosan körülbelül $cent centtel tért el kWh-nként a valódi tőzsdei ártól.";
  @override
  String schattingTop3Vooruit(int n) =>
      "Néhány nappal előre nehéz megmondani, pontosan melyik órák lesznek a legolcsóbbak. A nap 3 legolcsóbb órájából a becslés átlagosan csak 10-ből $n esetben talált, nagyjából olyan gyakran, mintha egyszerűen az előző hetet néznénk. A becslés főleg azt mutatja meg, hogy egy nap olcsó vagy drága lesz.";
  @override
  String get schattingAchtervoegsel =>
      " (becslés)";
  @override
  String get uurprijzenNzOpDeDag =>
      "Új-Zélandon az óránkénti árak csak aznap érkeznek, általában a délelőtt folyamán.";
  @override
  String get prijsBronNz =>
      "Óránkénti árak Új-Zélandon: az Electricity Authority előrejelzése, CC BY 4.0. Az app naponta rangsorolja őket.";
  @override
  String prijsBronPse(String dag) =>
      "Óránkénti árak Lengyelországban: RCE, PSE S.A. (raporty.pse.pl), letöltve: $dag. Az app feldolgozta az adatokat, és naponta rangsorolja őket.";
  @override
  String get prijsOntarioRpp =>
      "Az ontariói háztartások többsége fix, napszakos tarifát fizet. Csak akkor válaszd ezt, ha az áramárad óránként a piaccal együtt változik.";
  @override
  String prijsVerwachtGoedkoop(String names, String venster,
          {required bool nacht}) =>
      'Várhatóan olcsó${nacht ? ' (éjjel)' : ''}: $venster ($names)';
  @override
  String prijsNegatiefVerwacht(String van, String tot,
          {required bool isToday}) =>
      "A várható nagykereskedelmi ár ${isToday ? "ma" : "holnap"} $van és $tot között nulla alatt van. Az áram akkor valószínűleg a legolcsóbb a nap folyamán. Amit úgyis el kell indítani, azt akkor indítsd el.";
  @override
  String prijsNegatiefNuVerwacht(String tot) =>
      "A várható nagykereskedelmi ár most nulla alatt van, $tot-ig. Az áram most valószínűleg a legolcsóbb a nap folyamán. Amit úgyis el kell indítani, azt most indítsd el.";
  @override
  String beursBeurtVerwacht(
          String prijs, String gewoon, String van, String tot) =>
      'Várható nagykereskedelmi ár a program alatt: átlagosan $prijs/kWh. Egy szokásos időpontban ($van–$tot) aznap: átlagosan $gewoon.';
  @override
  String prijsMeldingNegVerwachtTitel(String venster) =>
      "Várható nagykereskedelmi ár 0 alatt: $venster";
  @override
  String get prijsBronIeso =>
      "Óránkénti árak Ontarióban: IESO. © Independent Electricity System Operator; lásd a felhasználási feltételeket a www.ieso.ca oldalon. Az app naponta rangsorolja őket.";
  @override
  String get prijsSchattingBron =>
      'Becsült órás árak: saját becslésünk, nem tőzsdei ár. A szomszédos országok tőzsdei áraiból (Forrás: Energinet, www.energidataservice.dk) és német előrejelzésekből (Forrás: Bundesnetzagentur | SMARD.de) készült, CC BY 4.0, módosítva. A valódi ár eltérhet.';
  @override
  String get prijsBronAemo =>
      'Tőzsdei árak (dinamikus szerződés) Ausztráliában. Forrás: AEMO. Az app naponta rangsorolja őket.';
  @override
  String tariefBedoelJe(String amount) =>
      'Ez túl sok 1 kWh-ért. Erre gondoltál: $amount?';
  @override
  String get tariefTitel =>
      'Az áramárad';
  @override
  String get tariefPrijsKort =>
      'Áramár kWh-nként';
  @override
  String get tariefPrijsVraag =>
      'Mennyit fizetsz egy kWh-ért? Adókkal és áfával együtt. A számládon megtalálod.';
  @override
  String get tariefTerugKort =>
      'Betáplálási díj kWh-nként';
  @override
  String get tariefTerugVraag =>
      'Mennyit kapsz minden betáplált kWh-ért? Ha semmit, írj 0-t.';
  @override
  String get tariefSaldeerVraag =>
      'Szaldós elszámolásom van / visszafelé forog a mérőm';
  @override
  String get tariefSaldeerUitleg =>
      'A betáplált áramot elszámolják azzal szemben, amit a hálózatból veszel.';
  @override
  String get tariefSaldeerTot =>
      'Melyik év végéig?';
  @override
  String get tariefWeetNiet =>
      'Nem tudom';
  @override
  String get btwFout =>
      "Adj meg egy százalékot 0 és 50 között, például 27 vagy 5,5.";
  @override
  String get tariefFout =>
      'Adj meg egy kWh-nkénti összeget, vesszővel vagy ponttal.';
  @override
  String tariefSchatting(String gap) =>
      'Becslés az országodra: a magad által felhasznált kWh kb. $gap összeggel többet ér, mint a betáplált.';
  @override
  String get balkonVergoedingEigenTarief =>
      'Mégis kapsz díjat a betáplált áramért? Akkor írd be a saját díjszabásodat.';
  @override
  String get tariefUitnodiging =>
      'Írd be az áramárat, és meglátod, mennyit hoz.';
  @override
  String get tariefInvullen =>
      'Áramár beírása';
  @override
  String get metJouwTarief =>
      'a te tarifáddal';
  @override
  String get tariefSaldeert =>
      'Amíg szaldós elszámolásod van, az időzítés kevés megtakarítást hoz a számládon.';
  @override
  String get tariefGeenVerschil =>
      'A te tarifáddal a magad által felhasznált áram nem ér többet a betápláltnál. Az időzítés így keveset hoz.';
  @override
  String maandBespaard(String money) =>
      'Ez ${approx(money)} megtakarítást hozott';
  @override
  String get tariefWissen =>
      'Törlés';
  @override
  String maandNaam(int month) => const [
        'január', 'február', 'március', 'április', 'május', 'június',
        'július', 'augusztus', 'szeptember', 'október', 'november', 'december'
      ][month - 1];
  @override
  String maandTitel(int month) {
    final m = maandNaam(month);
    return '${m[0].toUpperCase()}${m.substring(1)} saját napenergiával';
  }

  @override
  String maandBeurten(int runs, int days, {required bool samen}) =>
      '${samen ? 'Együtt: ' : ''}$runs× saját napenergiával, $days napon';
  @override
  String maandKwh(int kwh, {bool balkon = false}) =>
      'Kb. $kwh\u00A0kWh jó időpontban felhasználva (becslés)';
  @override
  String zonweekDagen(int runs, int days, {required bool samen}) =>
      '${samen ? 'Együtt ezen a héten' : 'Ezen a héten'} $runs× saját '
      'napenergiával, $days napon';
  @override
  String get kaartSluiten => 'Bezárás';
  @override
  String datumKort(DateTime d) => '${const [
        'jan.', 'febr.', 'márc.', 'ápr.', 'máj.', 'jún.', 'júl.', 'aug.',
        'szept.', 'okt.', 'nov.', 'dec.'
      ][d.month - 1]} ${d.day}.';
  @override
  String datumMetDag(DateTime d) =>
      '${datumKort(d)} (${weekdagKort(d.weekday)})';
  @override
  String get pauze3Dagen => '3 nap';
  @override
  String get pauzeWeek => '1 hét';
  @override
  String get pauze2Weken => '2 hét';
  @override
  String get pauzeDatum => 'Dátum választása…';
  @override
  String pauzeTot(String datum) => 'Szünet eddig: $datum';
  @override
  String pauzeKort(String datum) => 'szünet eddig: $datum';
  @override
  String pauzeVandaag(String datum) => 'Értesítések szüneteltetve eddig: $datum';
  @override
  String pauzeCheck(String datum) =>
      'Az értesítéseid szünetelnek, eddig: $datum';
  @override
  String get pauzeWeerAan => 'Visszakapcsolás';
  @override
  String get snelMorgenKort => 'Holnap';
  @override
  String get snelMorgenLang => 'Holnapi terv';
  @override
  String get snelDelenKort => 'Megosztás';
  @override
  String get snelDelenLang => 'Terv megosztása';
  @override
  String zonTerugSinds(DateTime d, {bool balkon = false}) => balkon
      ? '${maandNaam(d.month)[0].toUpperCase()}${maandNaam(d.month).substring(1)} '
          '${d.day}. óta nem volt ennyi napsütés az erkélyes napelemkészleteden.'
      : '${maandNaam(d.month)[0].toUpperCase()}${maandNaam(d.month).substring(1)} '
      '${d.day}. óta nem volt ennyi napsütés a tetődön.';
  @override
  String zonTerugMaanden(int maanden, {bool balkon = false}) => balkon
      ? '$maanden hónapja nem volt ennyi napsütés az erkélyes napelemkészleteden.'
      : '$maanden hónapja nem volt ennyi napsütés a tetődön.';
  @override
  String get perWeekKop => 'Hetente';
  @override
  String get perWeekGeleerd => 'Ilyen gyakran kapcsoltad be őket.';
  @override
  String get kloptGisteren => 'Bevált a tegnapi becslés?';
  @override
  String get weetJePrecies => 'Tudod a pontos számot? Add meg a kWh-t';
  @override
  String get nietPerWeek => 'soha';
  @override
  String zetTimerOp(String uren) => 'Állítsd az időzítőt erre: $uren';
  @override
  String klaarRondZin(String tijd) => '$tijd körül kész.';
  @override
  String startZelfRond(String tijd) => 'Magától elindul $tijd körül.';
  @override
  String timersMorgen(int n, {String? vanaf}) =>
      '${_plural(n, one: 'Az időzítőt', other: 'Az időzítőket')} '
      '${vanaf == null ? 'holnap reggel' : 'holnap, legkorábban $vanaf-kor'} '
      'állítsd be.';
  @override
  String planVoor({required bool isToday}) =>
      'A ${isToday ? 'mai' : 'holnapi'} terved';
  @override
  String get kiesEerstTimer => 'Előbb válaszd ki az időzítődet';
  @override
  String voorstelLabel(String namen) => 'javasolt: $namen';
  @override
  String opbrengstNogDagen(int n) =>
      'Mentve. Még $n nap, és az előrejelzés a paneleidhez igazodik.';
  @override
  String get opbrengstLeert => 'Mentve. Az előrejelzés a paneleidhez igazodik.';
  @override
  String leerFactor(int pct, int dagen, {required bool lager}) =>
      'Az app most ${percent(pct)}-kal ${lager ? 'kevesebbet' : 'többet'} vár. '
      'Ezt $dagen általad megadott napból tanulta.';
  // begin il
  @override
  String get ilTitel =>
      'Tanulás az inverteredből';
  @override
  String get ilUitleg =>
      'Este az app leolvassa, mennyi áramot termeltek aznap a paneleid. Így az előrejelzés egyre jobban illik a tetődhöz. Az eszköznek az összes paneledet mérnie kell.';
  @override
  String get ilWacht =>
      'Még nincs egyetlen teljes megmért nap sem. Nyisd meg az appot két egymás utáni este, napnyugta után és otthon.';
  @override
  String ilControle(int n) =>
      'Megmért napok: $n az 5-ből. Utána az app tanul belőlük.';
  @override
  String ilAnders(String paneel) =>
      'A mérés nagyon eltér attól, amit az app vár. Ezért az app nem tanul belőle. Az eszköz az összes paneledet méri? Jók az adataid itt: „$paneel”?';
  @override
  String ilLeert(int n) =>
      'Az app tanul a paneleidből. Megmért napok: $n.';
  @override
  String get ilWeg =>
      'A megmért napok törölve. Amit te adtál meg, megmarad.';
  @override
  String ilFactor(int pct, {required bool lager}) =>
      'Az app most ${percent(pct)}-kal ${lager ? 'kevesebbet' : 'többet'} vár. Ezt a mért termelésedből tanulta.';
  @override
  String get ilFactorGoed =>
      'Az előrejelzés egyezik a mért termeléseddel.';
  @override
  String ilMarge(int pct) =>
      '5 napból 4 napon a paneleid legfeljebb ${percent(pct)}-kal termeltek többet vagy kevesebbet a vártnál.';
  @override
  String ilWaakhond(String titel) =>
      'Be van kapcsolva ez: „$titel”? Akkor az is számít, amit az app maga mér. Amit te adsz meg, elsőbbséget kap.';
  // end il
  @override
  String leerFactorGoed(int dagen) =>
      'Az előrejelzés egyezik azzal, amit megadtál ($dagen nap).';
  @override
  String pakDag(int n, {required bool isToday}) =>
      'Használd ki a ${isToday ? 'mai' : 'holnapi'} napot: utána valószínűleg '
      '${switch (n) { 2 => 'két', 3 => 'három', _ => 'néhány' }} sokkal '
      'kevésbé napos nap jön.';
  @override
  String get grijsNa => ' Utána kevesebb napsütés.';
  @override
  String voorstelPerWeek(String lijst, {required bool geleerd}) =>
      'Hetente: $lijst.${geleerd ? ' Ilyen gyakran kapcsoltad be őket.' : ''}';
  @override
  String get voorstelAanpassen => 'Módosítás';
  @override
  String get hoeVaakPerWeek => 'Melyik gép hetente hányszor megy?';
  @override
  String get geenVoorstel => 'Nincs javaslat';
  @override
  String heroTimerNu(String namen) => 'Állítsd be most az időzítőt: $namen';
  @override
  String heroAanNu(String namen) => 'Kapcsold be most: $namen';
  @override
  String get statusTimerNu => 'Most állítsd be az időzítőt';
  @override
  String get statusAanNu => 'Kapcsold be most';
  @override
  String get timerGezet => 'Időzítő beállítva';
  @override
  String timerGezetRond(String tijd) =>
      'Időzítő beállítva · indulás $tijd körül';
  @override
  String markeerTimerGezet(String apparaat) =>
      '$timerGezet, $apparaat';
  @override
  String isTimerGezet(String apparaat) => '$apparaat: időzítő beállítva';
  @override
  String dakVerwacht(String kwh, {required bool isToday}) =>
      'Várható ${isToday ? 'ma' : 'holnap'}: ${approxKwh(kwh)} a tetődről';
  @override
  String get koopGratis => 'Ingyenes marad: a mai legnaposabb időszak.';
  @override
  String get koopOok => 'Egyszeri vásárlással ezt is megkapod:';
  @override
  List<String> get koopPunten => const [
        'A terved időzítő-beállításokkal',
        'Értesítések',
        'Holnap és a következő napok',
        'A widget',
        'Autó és bojler',
      ];
  @override
  String actieAangezet(String apparaat) => '$apparaat: bekapcsolva';
  @override
  String meldingGenoteerd(String apparaat, {bool timer = false}) =>
      timer
          ? '${actieTimerGezet(apparaat)}. Feljegyezve.'
          : '$apparaat: bekapcsolva. Feljegyezve.';
  @override
  String aangezetOm(String tijd) => 'Bekapcsolva: $tijd';
  @override
  String markeerAangezet(String apparaat) =>
      '$gedaan, $apparaat';
  @override
  String isAangezet(String apparaat) => '$apparaat: bekapcsolva';
  @override
  String get opbrengstFout => 'Számot adj meg, például 12,5.';
  @override
  String gisterenVerwachtte(String verwacht) =>
      "Tegnap az app $verwacht-t várt.";
  @override
  String get opbrengstTeHoog =>
      "Ez több, mint amennyit a paneleid egy nap alatt adni tudnak. Wh szerepel ott? Akkor oszd el 1000-rel.";
  @override
  String andereTijdzone(String plaats) =>
      'Az időpontok helyi idő szerint értendők: $plaats. Amíg a telefonod más időzónában van, az értesítések szünetelnek.';
  @override
  String zonweekBespaard(String money) => 'Megtakarítás a kezdés óta: ${approx(money)}';
  @override
  String zonweekBespaardVanaf(String money, int year) =>
      'Ez kb. $money megtakarítást hoz, $year kezdetétől';
  @override
  String get waakhond => 'Termelésfigyelő';
  @override
  String get waakhondUnknown =>
      'Még nincs elég adat. Időnként add meg a napi termelést, és az app figyeli, hogy a paneleid hozzák-e, amit kell.';
  @override
  String waakhondHealthy(int pct) =>
      'A paneleid az app által várt termelés kb. ${percent(pct)}-át hozzák. Ez rendben van.';
  @override
  String waakhondSlightlyLow(int pct) =>
      'A paneleid az app által várt termelés kb. ${percent(pct)}-át hozzák: kicsit kevesebbet a szokásosnál. Figyelj rá (árnyék, szennyeződés?).';
  @override
  String waakhondCheck(int pct) =>
      'Egy ideje a paneleid csak az app által várt termelés kb. ${percent(pct)}-át hozzák. Ellenőrizd a rendszert: nézd meg az inverter appját, és hívd a telepítőt, amíg tart a garancia.';
  @override
  String get voerOpbrengstIn => 'Tegnapi termelés megadása';
  @override
  String get opbrengstVraag =>
      'Hány kWh-t mutatott az inverter appja tegnapra?';
  @override
  String get opbrengstVeld => 'Tegnapi termelés';
  @override
  String get waakhondUitlegTitel => 'Mit csinál a figyelő?';
  @override
  String get waakhondUitleg =>
      'Az app minden nap kiszámolja, mennyi áramot kellene termelniük a paneleidnek.\n\nIdőnként add meg, mit mutat az inverter appja. A figyelő ezután összeveti a két számot. Csak az elég napos napok számítanak.\n\nHa már legalább 5 ilyen napot megadtál, a figyelő az utoljára megadott napok (legfeljebb 20) átlagát összeveti a várttal. Az eredményt itt látod, a Ma képernyőn. Ha egyértelműen túl alacsony, valami gond lehet: egy inverter, amely folyton kiesik, egy hibás panel, szennyeződés vagy új árnyék.\n\nAz app azt is felhasználja, amit megadsz, hogy pontosítsa az előrejelzést. A legutóbbi napok számítanak a legjobban.\n\nHa semmit sem adsz meg, a figyelő nem csinál semmit.';
  @override
  String get begrepen => 'Értem';
  @override
  String get opslaan => 'Mentés';
  @override
  String get annuleren => 'Mégse';
  @override
  String get opbrengstBedankt => 'Mentve. A figyelő dolgozik rajta.';

  @override
  String uitleg(ExplanationKind kind, int pct, {required bool isToday, bool balkon = false}) {
    final day = isToday ? 'Ma' : 'Holnap';
    return switch (kind) {
      ExplanationKind.heat => balkon
          ? '$day kb. ${percent(pct)}-kal kevesebb az erkélyes napelemkészleted felmelegedése miatt (becslés).'
          : '$day kb. ${percent(pct)}-kal kevesebb a tetőd felmelegedése miatt (becslés).',
      ExplanationKind.heavyClouds =>
        '$day erős felhőzet: a paneleid keveset termelnek.',
      ExplanationKind.mixedClouds =>
        '$day valószínűleg részben felhős: a nap hol kisüt, hol elbújik.',
      ExplanationKind.evenGrey =>
        '$day valószínűleg egyenletesen szürke (köd vagy vékony felhőréteg): a napelemeid egész nap kevesebbet termelnek.',
      ExplanationKind.clearCool =>
        'Derült és elég hűvös – ideális a paneleidnek.',
      ExplanationKind.clearLowSun => balkon
          ? '$day: derült ég, de ebben az évszakban túl alacsonyan jár a nap az erkélyes napelemkészletedhez.'
          : '$day: derült ég, de ebben az évszakban túl alacsonyan jár a nap a tetődhöz.',
    };
  }

  @override
  String ochtendTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Ma napos' : 'Ma részben napos'}: $window';
  @override
  String get tikVoorPlan => ' Koppints a teljes tervért.';
  @override
  String avondTitel({required bool sunny, required String window}) =>
      '${sunny ? 'Holnap napos' : 'Holnap részben napos'}: $window';
  @override
  String avondKlaarOver(String name, String uren, String tijd) =>
      '$name: állítsd az időzítőt erre: $uren, még ma este. Így holnap $tijd körül lesz kész.';
  @override
  String avondStartOver(String name, String uren, String tijd) =>
      '$name: állítsd az időzítőt erre: $uren, még ma este. Így holnap $tijd körül indul.';
  @override
  String avondEindtijd(String name, String tijd) =>
      '$name: ma este állítsd be a befejezési időt: $tijd.';
  @override
  String avondStartOm(String name, String tijd) =>
      '$name: kapcsold be holnap $tijd-kor.';
  @override
  String avondTeVer(String name) =>
      '$name: ez még túl messze van, az időzítőd nem ér el eddig – holnap reggel állítsd be.';
  @override
  String avondVanaf(String name, String tijd) =>
      '$name: ez még túl messze van, az időzítőd nem ér el eddig – legkorábban $tijd-kor állítsd be.';

  @override
  String widgetWeinigZon({required bool isToday}) =>
      isToday ? 'Ma kevés a napsütés' : 'Holnap kevés a napsütés';
  @override
  String get widgetOud => 'Nyisd meg a SunMomentet az új tervért';
  @override
  String widgetBijgewerkt(String tijd) => 'frissítve: $tijd';
  @override
  String widgetBijgewerktOp(int weekday, String tijd) =>
      'frissítve: ${opDag(weekday)} $tijd-kor';
  @override
  String get widgetPinTitel => 'Tedd a SunMomentet a kezdőképernyőre';
  @override
  String get widgetPinUitleg => 'Lásd a mai tervet az app megnyitása nélkül.';
  @override
  String get widgetPinKnop => 'Widget hozzáadása';
  @override
  String get nietNu => 'Most nem';

  @override
  String get feedbackTitel => 'Visszajelzés és súgó';
  @override
  String get feedbackRij => 'Írj nekünk üzenetet';
  @override
  String feedbackNaar(String email) => 'E-mail-címünk: $email';
  @override
  String get feedbackUitleg =>
      'Valami nem jó, vagy van egy ötleted? Az üzeneted a saját levelező- vagy üzenetküldő appodon keresztül megy. Nyugodtan írj magyarul.';
  @override
  String feedbackSoort(FeedbackKind k) => switch (k) {
        FeedbackKind.fout => 'Valami hibás',
        FeedbackKind.zin => feedbackZin,
        FeedbackKind.idee => 'Ötlet',
        FeedbackKind.melding => 'Nem jön az értesítés',
        FeedbackKind.anders => 'Egyéb',
      };
  @override
  String get feedbackBericht => 'Az üzeneted';
  @override
  String get feedbackTechInfo => 'Technikai adatok csatolása';
  @override
  String get feedbackTechUitleg =>
      'Segít a hibák javításában. Nincs benne név vagy cím, de a helyed és a beállításaid igen: lent pontosan látod, mi kerül bele. A levelezőappod viszont elküldi az e-mail-címedet.';
  @override
  String get feedbackVersturen => 'Küldés';
  @override
  String get feedbackKopieer => 'Másolás';
  @override
  String get feedbackGekopieerd =>
      'Másolva. Illeszd be egy levélbe vagy üzenetbe.';
  @override
  String get feedbackGeenApp =>
      'Nem található app a küldéshez. A szöveget kimásoltuk; illeszd be egy levélbe vagy üzenetbe.';
  @override
  String get feedbackGeenAppVraag =>
      'Nem található app a küldéshez. Kimásolod a szöveget, hogy magad illeszd be egy e-mailbe vagy üzenetbe?';
  @override
  String get techInfoKop => 'Technikai adatok (törölheted)';
  @override
  String get beoordeel => 'SunMoment értékelése';
  @override
  String get checkTitel => 'Értesítések ellenőrzése';
  @override
  String checkToestemming(bool ok) => ok
      ? 'A SunMoment értesítései be vannak kapcsolva'
      : 'A SunMoment értesítései ki vannak kapcsolva';
  @override
  String checkKanaal(bool ok, String naam) => ok
      ? '„$naam” kategória: bekapcsolva'
      : '„$naam” kategória: kikapcsolva az Androidban';
  @override
  String get checkBatterijOfStop =>
      "Az akkumulátorkímélő blokkolhatja az értesítést. Vagy a telefon beállításaiban kényszerítetten leállítottad a SunMomentet? Akkor a tervezett értesítések eltűnnek, amíg újra meg nem nyitod az appot.";
  @override
  String checkBatterij(bool ok) => ok
      ? 'Akkumulátor: korlátozás nélkül'
      : 'Az akkumulátorkímélő blokkolhatja az értesítést';
  @override
  String checkGepland(bool ok) => ok
      ? 'A következő reggeli értesítés ütemezve van'
      : 'Nincs reggeli értesítés ütemezve. Ez normális kevés napsütésnél, vagy ha nem a legnaposabb napjaid egyike.';
  @override
  String checkAchtergrond(String? tijd) => tijd == null
      ? 'Az app még nem frissült magától. Ez egy napon belül megtörténik.'
      : 'Utoljára magától frissült: $tijd';
  @override
  String get openAppInstellingen => 'Az app beállításainak megnyitása';

  @override
  String weetjesTitel(Country c) => 'Jó tudni';

  // Review 14 #14: a fact that several countries share is written once.
  static const _weetje1 = ('Kapcsold be a gépeket egymás után', 'A mosógép és a mosogatógép felfűtéskor veszi fel a legtöbb áramot. Egymás után többet tudnak a napenergiádból felhasználni.');
  static const _weetje2 = ('Házi akkumulátor: előbb számolj', 'Egy akkumulátor gyakran csak sok év alatt térül meg. Számold ki a saját fogyasztásoddal.');
  static const _weetje3 = ('A szárítógépet csak akkor járasd, ha valaki otthon van', 'Biztonsági szakértők azt tanácsolják, hogy ne járasd a szárítógépet, amikor senki sincs otthon. Tegyél füstjelzőt abba a helyiségbe, ahol áll.');

  @override
  List<(String, String)> weetjes(Country c) => switch (c) {
        Country.nl => const [
            (
              'A szaldós elszámolás egyszerre szűnik meg, 2027. január 1-jén',
              'Nem lesz fokozatos kivezetés. Onnantól a saját magad által felhasznált áram sokkal többet ér, mint a visszatáplált.',
            ),
            (
              'A fix áras szerződés általában nem tartja meg a szaldót',
              '2027-től a hálózatból vett összes áram után energiaadót és áfát fizetsz, fix áras szerződésnél is. Csak akkor lehet más, ha a szerződésed kifejezetten ígéri a szaldós elszámolást. Olvasd el.',
            ),
            (
              '2027-től: a saját felhasználás kb. 0,22⁠–⁠0,30 €-t ér kWh-nként',
              'A visszatáplálás a legtöbb fix áras szerződésnél nettó szinte semmit sem hoz: 0–3 centet kWh-nként.',
            ),
            (
              'Ne kapcsold le a paneleidet',
              'Fix áras szerződésnél nem éri meg. Csak dinamikus szerződésnél, negatív áraknál lehet értelme.',
            ),
            (
              'A házi akkumulátor általában (még) nem térül meg',
              'Gyakran kb. 10 évig bírja, de a megtérülés 15 évig vagy tovább is tarthat. Támogatás nincs.',
            ),
            _weetje1,
            // Weetjes editor (Netherlands), research of 27 November 2026:
            // sources in weetjes_bronnen.dart.
            (
              'A hálózat 16:00 és 21:00 között a legterheltebb',
              'A kormány azt kéri, hogy ezekben az órákban kevesebb áramot használj. A világítás, a laptop, a tévé és a főzés ilyenkor nem gond.',
            ),
            (
              'Panelek a tetőn: általában nem kell engedély',
              'A paneleknek ugyanolyan dőlésűnek kell lenniük, mint a tető. Néha mégis kell engedély, például ha a helyi terv nem engedi. Az önkormányzatod tudja.',
            ),
            (
              'Jelentsd be a napelemeidet',
              'Ez törvényi kötelezettség, és az energieleveren.nl oldalon megy. A hálózati elosztónak szüksége van erre az adatra.',
            ),
            (
              'A házi akkumulátort is jelentsd be',
              'Az akkumulátorod a hálózatra csatlakozik, és 0,8\u00A0kW vagy nagyobb a teljesítménye? Akkor regisztráld magad az energieleveren.nl oldalon.',
            ),
            (
              'Napelemek a házon: 0% áfa',
              'A szerelésre sincs áfa. A több funkciós paneleknek, például a PVT-paneleknek, a napkollektoroknak vagy az ablakba épített paneleknek viszont 21% az áfája.',
            ),
            (
              'Áfa a visszatáplált áramra: általában nincs teendő',
              'Aki áramot táplál vissza, hivatalosan áfaalany. Áfaszám nélkül és legfeljebb 15\u00A0000 wattcsúcs panellel nincs teendőd.',
            ),
            (
              'A május a legnaposabb hónap',
              'Májusban Hollandiában átlagosan 223 órát süt a nap, többet, mint bármely más hónapban.',
            ),
            (
              'Decemberben tízszer kevesebb a napfény, mint júniusban',
              'Egy egész napra nézve a decemberi napsugárzás csak tizede a júniusinak. Télen tehát a panelek sokkal kevesebb áramot termelnek.',
            ),
            (
              'A nyugati parton süt a legtöbbet a nap',
              'A nyugati Fríz-szigeteken is. Tengeri szélnél a hideg tengervíz miatt kevesebb gomolyfelhő képződik.',
            ),
            (
              'Nyáron fél kettő körül a legerősebb a nap',
              'Nem délben: Hollandiában nyáron fél kettő körül áll a legmagasabban a nap. Ilyenkor a legerősebb.',
            ),
            (
              '2025-ben 581 órán át negatív volt az áram ára',
              'Ez az áramtőzsdén volt, az év nagyjából 7%-a. Az ok: több nap- és szélenergia, mint amennyi kellett, napos és szeles tavaszi és nyári napokon.',
            ),
            (
              'Mosogatógép: válaszd az eco programot',
              'Tovább tart, de több mint 25%-kal kevesebb áramot használ, mint a normál program. Ha mindig tele indítod háromnegyed helyett, még majdnem 20%-ot spórolsz.',
            ),
          ],
        Country.be => const [
            (
              'A visszatáplálás keveset hoz',
              'A hálózatba táplált kWh-ért csak néhány centet kapsz. A hálózati áram könnyen 25 centbe vagy többe kerül. A saját napenergiád felhasználásával spórolsz a legtöbbet.',
            ),
            (
              'Teljesítménydíj: kerüld a nagy csúcsokat',
              'A hálózati elosztó minden hónapban megméri azt a negyedórát, amikor a legtöbb áramot veszed a hálózatból. E havi csúcsok 12 havi átlaga után fizetsz, legalább 2,5 kW után. A gépeket egymás után kapcsold be, ne egyszerre.',
            ),
            (
              'Olcsó hálózati órák 11:00 és 17:00 között',
              '2026 óta a nappali/éjszakai tarifánál minden nap 11:00 és 17:00 között is olcsó órák vannak, nem csak éjjel. Ez egybeesik a napos órákkal.',
            ),
            (
              'Régebbi rendszerek: visszafelé forgó mérő 2030-ig',
              'A legfeljebb 10\u00A0kW-os, 2024 előtti rendszerek 2030 végéig megtartják, digitális mérővel is. Nekik most az időzítés keveset hoz. Az újabb vagy nagyobb rendszereknek nincs ilyen.',
            ),
            (
              'Konnektoros panelek: maradj 800 W alatt',
              '800 W alatt, digitális mérővel nem kell bejelentkezned. Régi mérővel 30 napon belül be kell jelentened a Fluviusnak.',
            ),
            (
              'Nézd meg a fogyasztásodat a Mijn Fluviusban',
              'Digitális mérővel ott negyedórás bontásban látod, mit veszel a hálózatból és mit táplálsz be.',
            ),
            (
              'Brüsszel: új hálózati díjak 2028-ban és 2030-ban',
              '2028. január 1-jétől a hálózati díj egy része az otthonod rendelkezésére álló teljesítménytől függ, nem attól, mikor használsz áramot. 2030. január 1-jétől három sáv lesz: csúcs 17:00\u2060–\u206022:00, nappal 07:00\u2060–\u206017:00, éjjel 22:00\u2060–\u206007:00.',
            ),
            (
              'Megszűnik a kizárólagos éjszakai tarifa 2028. január 1-jén',
              'Ekkor teljesen megszűnik a bojler vagy hőtárolós fűtés kizárólagos éjszakai tarifája, és a jel is, ami bekapcsolja őket. Addig a hálózat kapcsolja az ilyen bojlert: nem kell neki időzítő.',
            ),
            _weetje2,
            (
              'A szárítógépet akkor járasd, ha otthon vagy',
              'A tűzoltók ezt tanácsolják. Legyen működő füstjelződ.',
            ),
            // Belgium editor, research of 27 November 2026.
            (
              'A legnaposabb hónap a július, nem a június',
              'Júniusban a leghosszabbak a nappalok, de júliusban süt átlagosan a legtöbbet a nap. Ezt méri a belga meteorológiai intézet (KMI) Uccle-ban.',
            ),
            (
              'Dinamikus szerződés: negyedóránként új ár',
              'Dinamikus szerződésnél az áram ára negyedóránként változik. A holnapi árakat egy nappal előre megtudod. Ehhez digitális mérő kell.',
            ),
            (
              'Hőszivattyús bojler: meleg víz napenergiából',
              'A hőszivattyús bojler sokkal kevesebb áramot használ, mint egy sima villanybojler. Hagyd, hogy akkor melegítse a vizet, amikor a napelemeid termelnek, dél körül.',
            ),
            (
              'A visszatáplálás nem számít bele a csúcsodba',
              'A teljesítménydíjnál csak a hálózatból vett áram számít. Ha a napelemeid sok áramot táplálnak vissza, attól nem nő a csúcsod.',
            ),
            (
              'Hálózati díjak 2027-ben: kb. 498\u00A0€ évente',
              '2027-ben egy átlagos flandriai háztartás kb. 498\u00A0€ hálózati díjat fizet az áramért, áfával együtt. Ez 35\u00A0€-val több, mint 2026-ban.',
            ),
            (
              'Digitális mérő mindenkinek 2029 júliusáig',
              'Legkésőbb 2029.\u00A0július 1-ig Flandriában minden régi mérőt digitálisra kell cserélni.',
            ),
            (
              'A Stroomvoorspeller megmutatja a napot és a szelet',
              'A flamand kormány honlapja óránként megbecsüli, mennyi áram jön napból és szélből, településenként is. Holnapi előrejelzés is van rajta.',
            ),
            (
              'Tarif Impact: napi három ár',
              'Digitális mérővel kérheted a szolgáltatódtól a tarif Impactot. A hálózat ekkor 01:00 és 07:00, valamint 11:00 és 17:00 között a legolcsóbb, 17:00 és 22:00 között a legdrágább.',
            ),
            (
              'Hétvégén is vannak drága órák',
              '2026 óta a hétvége a nappali/éjszakai tarifánál már nem teljesen olcsó. Szombaton és vasárnap is drágább az áram 07:00 és 11:00, valamint 17:00 és 22:00 között.',
            ),
            (
              'Digitális mérő: ingyen, mindenkinek 2029 végéig',
              'A régi mérő digitálisra cserélése ingyenes. 2029.\u00A0december 31-ig Vallónia minden mérőjének digitálisnak kell lennie.',
            ),
            (
              'Brüsszel: okosmérő kérésre, felár nélkül',
              'Minden brüsszeli háztartás kérheti a Sibelgától, hogy felár nélkül szereljen fel okosmérőt. Csak új bekötésért vagy plusz mérőért fizetsz.',
            ),
            (
              'Brüsszel: az egész hétvége olcsó időszak',
              'Nappali/éjszakai mérővel Brüsszelben éjjel, az egész hétvégén és a hivatalos ünnepnapokon az alacsony díjat fizeted. A magas díj csak munkanapokon, napközben érvényes.',
            ),
          ],
        Country.de => const [
            (
              'A saját áram felhasználása éri meg a legjobban',
              'Az új kis rendszerek a hálózatba táplált kWh-ért kb. 7,7 centet kapnak (2026). A hálózati áram átlagosan kb. 37 cent. Így minden saját magad által felhasznált kWh sokkal többet ér.',
            ),
            (
              'Napcsúcs-törvény: használd az áramot délben',
              '2025. február 25. óta az okosmérő nélküli új rendszerek csúcsteljesítményük legfeljebb 60%-át táplálhatják a hálózatba. Okosmérővel negatív tőzsdei áraknál nincs díj.',
            ),
            (
              'Erkélyes napelem: a visszatáplált áram szinte semmit sem hoz',
              'Az erkélyes rendszereknek legfeljebb 800 W-os invertere és 2000 W-nyi panelje lehet. Jelentsd be őket a Marktstammdatenregisterben. A hálózatba jutó áramot szinte soha nem fizetik ki.',
            ),
            _weetje1,
            (
              'Házi akkumulátor: előbb számolj',
              'Egy akkumulátor nem minden otthonban térül meg. Függ az áramártól, a betáplálási díjtól és attól, mennyi áramot használsz este.',
            ),
            (
              'A szárítógépet csak akkor járasd, ha valaki otthon van',
              'A Stiftung Warentest azt tanácsolja, hogy ne járasd felügyelet nélkül a szárítógépet, például amíg nem vagy otthon. Tegyél füstjelzőt abba a helyiségbe, ahol áll.',
            ),
            (
              'Töltő vagy hőszivattyú: a hálózat visszafoghatja',
              'A hálózati elosztó visszafoghatja az új autótöltők, hőszivattyúk és házi akkumulátorok teljesítményét, de soha nem kapcsolja ki őket. Napszakhoz kötött hálózati díj csak ilyen eszközzel jár, és a mérő összes áramára vonatkozik.',
            ),
            // Weetjes editor for Germany, research of 27 November 2026.
            (
              'Nincs áfa a napelemekre és az akkumulátorra',
              'A házadon vagy mellette lévő napelemekre nem fizetsz áfát. Ez vonatkozik az inverterre, a szerelésre és a házi akkumulátorra is.',
            ),
            (
              'Bérlő vagy lakástulajdonos: kérhetsz erkélyes napelemet',
              'A bérbeadónak elvben engedélyeznie kell az erkélyes napelemet; a más külső önmagában nem ok az elutasításra, döntötte el a Szövetségi Legfelsőbb Bíróság. Saját lakásnál a tulajdonostársaknak is engedniük kell, de ők döntenek a módjáról.',
            ),
            (
              'Nincs jövedelemadó a napelemes áramodra',
              'Az a bevétel, amelyet legfeljebb 30 kWp-os napelemek egy családi házon hoznak, mentes a jövedelemadó alól. Ez a hálózatba adott áram díjára is igaz.',
            ),
            (
              'Minden szolgáltatónak kell dinamikus tarifát kínálnia',
              '2025 óta minden áramszolgáltatónak kell dinamikus tarifát kínálnia. Ehhez okosmérő kell. Magad is kérheted; egy legfeljebb 100 eurós egyszeri díj észszerűnek számít.',
            ),
            (
              'A tőzsdei ár negyedóránként változik',
              '2025 októbere óta az áramtőzsde minden negyedórára külön árat ad. A másnapi ajánlatoknak 12:00-ig be kell érkezniük, így délután már ismertek a holnapi árak.',
            ),
            (
              '573 óra negatív árral',
              '2025-ben az áram tőzsdei ára 573 órán át negatív volt, több, mint 2024-ben (457 óra). Dinamikus tarifával ezek az órák a legolcsóbbak a mosáshoz.',
            ),
            (
              'Télen sokkal kevesebb napsütés',
              'Júniusban és júliusban havonta átlagosan több mint 160 kWh napfény esik minden négyzetméterre, decemberben kevesebb mint 20 kWh. Télen tehát a napelemeid sokkal kevesebbet termelnek.',
            ),
            (
              'A hideg, napos napok jók a napelemeknek',
              'A napelemek hidegben hatékonyabban működnek. Egy tiszta, hideg nap ezért elég sok áramot ad.',
            ),
            (
              'A rövid mosás nem takarít meg áramot',
              'A rövid program időt spórol, nem energiát. A hőmérséklet sokkal többet számít, mint a hossz. Normál mosáshoz válaszd az Eco programot.',
            ),
            (
              'Mosogatógép: ne öblítsd el előre',
              'A tele mosogatógép Eco programon kevesebbet fogyaszt, mint a kézi mosogatás. Ne öblítsd el előre az edényeket, főleg ne meleg vízzel.',
            ),
            (
              '2025: rekordév a napenergiában',
              '2025-ben a Németországban termelt áram 16%-a napelemekből jött: 70,1 milliárd kWh. Ez a legtöbb egy teljes évben a számlálás 2018-as kezdete óta.',
            ),
            (
              'Oszd meg a napenergiádat másokkal',
              '2026. június 1. óta a hálózati elosztónak lehetővé kell tennie, hogy a rendszered áramát megoszd másokkal a hálózati területén (energy sharing). A többi áramot továbbra is egy szolgáltatótól veszik.',
            ),
          ],
        Country.at => const [
            (
              'A saját felhasználás általában többet ér',
              'Sok szolgáltató a betáplált kWh-ért csak kb. 2⁠–⁠6 centet fizet (2026). Az OeMAG a piaci árat fizeti, amelyet minden hónapban újra megállapítanak. A hálózati áram sokkal drágább.',
            ),
            (
              'Új rendszereknél 70%-ra korlátozható a betáplálás',
              'Új vagy bővített rendszereknél a hálózati elosztó a panelek teljesítményének 70%-ára korlátozhatja a betáplálást. Egy háztartás így csak kb. 2%-kal táplál be kevesebbet évente. Napos délben használj többet magad.',
            ),
            _weetje1,
            (
              'Házi akkumulátor: előbb számolj',
              'Egy akkumulátor gyakran csak sok év alatt térül meg. Néhány tartomány támogatást ad, például Burgenland. Számold ki a saját fogyasztásoddal.',
            ),
            _weetje3,
            (
              'Nyár: olcsóbb hálózat 10:00 és 16:00 között',
              'Április 1. és szeptember 30. között a kWh-nkénti hálózati díj minden nap 10:00 és 16:00 között 20%-kal alacsonyabb (2026). Ez az idősáv 2027-ben is lesz. Okosmérő kell, amely negyedóránként méri a fogyasztásod.',
            ),
            // Austria weetjes editor, 27 November 2026 (sources in
            // weetjes_bronnen.dart).
            (
              'Napenergia megosztása egyesület nélkül',
              'Az új villamosenergia-törvény (ElWG) szerint napenergiát peer-to-peer szerződéssel is megoszthatsz. Már nem kell egyesületet alapítani. Az árat ti beszélitek meg, akár ingyenes is lehet.',
            ),
            (
              'Energiaközösség: kevesebb díj a megosztott áramra',
              'Egy megújulóenergia-közösségben (EEG) a megosztott áram után nem fizetsz villamosenergia-adót és megújuló-hozzájárulást. A helyi vagy regionális zónában a hálózati díj is alacsonyabb.',
            ),
            (
              'A bekapcsoláskor jelentkező rövid csúcs magában nem számít',
              'A legmagasabb csúcsod új áránál egy teljes negyedóra átlaga számít. Egy készülék bekapcsolásakor néhány percig tartó nagy teljesítmény önmagában nem teszi drágává azt a negyedórát.',
            ),
            (
              '2027 októberétől: olcsóbb hálózat a téli éjszakákon',
              'Október 1-jétől március 31-ig a hálózati díj minden éjjel 23:00 és 05:00 között alacsonyabb lesz, először 2027 októberében. A hálózati elosztónak negyedóránként le kell tudnia olvasni az okosmérődet.',
            ),
            (
              'Negyedórás mérés: gyakran magad kapcsolhatod be',
              'A nyári olcsóbb hálózati díjhoz olyan okosmérő kell, amely negyedóránként mér. Ezt általában magad is bekapcsolhatod az ügyfélportálon.',
            ),
            (
              'A dinamikus szerződés nem mindenkinek való',
              'Dinamikus szerződésnél az ár óránként vagy akár negyedóránként változik, és az árakat csak előző nap tudod meg. Ha főleg kora reggel és este használsz áramot, a minisztérium szerint a fix ár valószínűleg jobb.',
            ),
            (
              'Szociális tarifa: 6 cent/kWh az energiáért',
              'Ha mentesülsz az ORF-díj alól (nem diákként), az energiáért csak 6 centet fizetsz kWh-nként, évente legfeljebb 2900 kWh-ig. A hálózati díj, az adók és a járulékok ehhez jönnek.',
            ),
            (
              'Hőszivattyú: akár 5000 euró támogatás 2027-ben',
              'Ha az olaj-, gáz- vagy széntüzelést vagy az elektromos hőtárolós kályhákat hőszivattyúra cseréled, 2027-ben akár 5000 eurót kapsz, amíg van keret. Rendelés előtt pályázz: a korábbi munka nem számít.',
            ),
            (
              'A napsütés régiónként nagyon eltér',
              'Neusiedl am See-ben átlagosan évi kb. 2100 órát süt a nap, Krimmlben csak kb. 1360 órát. Hogy mennyi napáramot termelsz, nagyban függ attól, hol laksz.',
            ),
            (
              'Körülbelül 11 GW napelem',
              '2025 végén Ausztriában körülbelül 11 GW napelem volt. Csak 2025-ben körülbelül 1,8 GW jött hozzá.',
            ),
            (
              'Több villanyautó, mint benzines és dízel együtt',
              '2026 októberében 8434 új villanyautót helyeztek forgalomba Ausztriában. Már a második hónapja több volt, mint az új benzines és dízel autók együtt.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Konnektoros napelem: 800 W alatt',
              '800 watt alatt nem kell hálózati csatlakozási szerződés. Bekapcsolás előtt két héttel jelentsd be a hálózati elosztónak.',
            ),
            (
              '2027-től: számítani fog a legmagasabb negyedórád',
              '2027-től a hálózati elosztó a hónap legmagasabb negyedórája alapján is számol. Hogy mikor indul, hálózati területenként eltér. Legkésőbb 2028. július 1-jétől mindenkire érvényes. A nagy gépeket egymás után indítsd: így alacsony marad a csúcs.',
            ),
          ],
        Country.ch => const [
            (
              'A saját áram kb. 15⁠–⁠20 Rp-vel többet ér kWh-nként, mint a betáplálás',
              '2026-ban a hálózati áram kb. 27,7 Rp kWh-nként (medián). A betáplált napenergia 6⁠–⁠13 Rp-t hoz, a szolgáltatótól függően.',
            ),
            (
              'A saját áram felhasználása éri meg a legjobban',
              '2027. január 1-jétől a hálózati áram kb. 26,5 Rp kWh-nként (medián). A betáplált áramért sokkal kevesebbet kapsz, ezért a saját felhasználás spórol a legtöbbet.',
            ),
            (
              "Sok hálózati elosztó: legfeljebb 70% betáplálás",
              "Sok hálózati elosztó (pl. a CKW és a WWZ) az új rendszereknél és az új inverterrel működőknél legfeljebb a panelek teljesítményének 70%-át engedi betáplálni. 2026. január 1. óta a törvény szerint így legfeljebb az éves termelés 3%-át vághatják le. Napos délben használj többet magad.",
            ),
            (
              '2027-től a betáplálási díj követheti a piaci árat',
              '2027. január 1-jétől a szolgáltató a betáplálás pillanatában érvényes árat fizetheti. Napos délben ez az ár gyakran alacsony. A kis rendszereknél törvényes minimum marad.',
            ),
            (
              'Nézd meg az éjszakai és déli tarifádat',
              'Sok szolgáltató megszünteti az olcsó éjszakai tarifát. Néhány helyette most a delet teszi olcsóbbá. Mielőtt éjjel járatod a gépeket, nézd meg a díjszabásodat.',
            ),
            (
              'Konnektoros napelem: legfeljebb 600 W',
              'A kis konnektoros napelemes rendszerek 600 wattig engedélyezettek. Bekapcsolás előtt jelentsd be a hálózati elosztónak.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            // Switzerland weetjes editor, research of 27 November 2026:
            // sources in data/weetjes_bronnen.dart.
            (
              "Napáram megosztása a szomszédokkal: 40%-kal kisebb hálózati díj",
              "2026. január 1. óta az azonos hálózati területen élő szomszédokkal helyi villamosenergia-közösséget (LEG) alakíthatsz. A megosztott napáramért 40%-kal kisebb hálózati díjat fizetsz, vagy 20%-kal, ha az áramnak transzformátoron kell átmennie.",
            ),
            (
              "Kis rendszerek: legalább 6 Rp kWh-nként",
              "A 30 kW alatti rendszerek a betáplált napáramért törvény szerint legalább 6 Rp-t kapnak kWh-nként. Ha a piaci ár alacsonyabb, a hálózati elosztód negyedévente kifizeti a különbözetet.",
            ),
            (
              "A meredek panelek bónuszt kapnak",
              "Legalább 75 fokos szögben állnak a paneleid, például egy homlokzaton? Akkor a Pronovo az egyszeri támogatás mellé bónuszt ad: kW-onként 400 CHF-ot, ha a homlokzatba építették, és 200 CHF-ot, ha arra szerelték.",
            ),
            (
              "Egyszeri támogatás 2 kW-tól",
              "A Pronovo egyszeri támogatása csak legalább 2 kW-os, fix helyen álló rendszereknek jár. Egy kis konnektoros panel nem kapja meg.",
            ),
            (
              "2027: az energia és a hálózat majdnem ugyanannyi",
              "2027-ben egy átlagos háztartás kWh-nként kb. 11,35 Rp-t fizet magáért az energiáért és 10,94 Rp-t a hálózatért (medián). A településed díját a strompreis.elcom.admin.ch oldalon találod.",
            ),
            (
              "A dinamikus hálózati díj már megengedett",
              "2026 óta a hálózati elosztód dinamikus hálózati díjat számolhat, amely a csendes hálózati időszakban történő fogyasztást jutalmazza. Ha ez az alapdíja, díjat dinamikus rész nélkül is kínálnia kell.",
            ),
            (
              "Mosógép: az áram kb. 10%-a",
              "Egy mosógép átlagosan a háztartás áramának kb. 10%-át használja. Válaszd a takarékos programot 20\u2060–\u206030 fokon: tovább tart, de a rövid program sokkal több áramot és vizet fogyaszt.",
            ),
            (
              "A mosogatógép jobb a kézi mosogatásnál",
              "Egy modern mosogatógép ugyanannyi edényhez feleannyi vizet és negyedével kevesebb áramot használ, mint a kézi mosogatás. Csak tele állapotban indítsd, és ne öblítsd el előre az edényeket.",
            ),
            (
              "A napáram a fogyasztás közel 14%-át fedi",
              "2025-ben a svájci napelemek 7948 GWh áramot termeltek. Ez az ország abban az évben elfogyasztott összes áramának 13,7%-a.",
            ),
            (
              "Áprilisban a napáram csak 2,3 Rp-t ért",
              "2026 áprilisában a napáram a piacon átlagosan csak 2,3 Rp-t ért kWh-nként (áfa nélkül). A hálózati áram több mint tízszer annyiba kerül. Tavasszal tehát különösen megéri saját célra használni.",
            ),
            (
              "Nézd meg, mennyi napot kap a teted",
              "A sonnendach.ch oldalon a szövetségi kormány minden tetőre megmutatja, mennyi áramot és hőt adhat. Homlokzatokra is van változat.",
            ),
            (
              "Egy autó napi 23 órát áll",
              "Az EnergieSchweiz szerint egy személyautó átlagosan napi 23 órát áll. Így gyakran van idő villanyautót tölteni, amikor süt a nap.",
            ),
          ],
        Country.li => const [
            (
              'Kérdezd meg, mennyit kapsz a betáplált áramért',
              'Hasonlítsd össze a betáplált áramért kapott összeget az áramárral. Ha a hálózati áram drágább, a saját felhasználással spórolsz a legtöbbet.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            (
              '2027-től: a legmagasabb negyedórád számít',
              '2027. január 1-jétől a Liechtensteinische Kraftwerke (LKW) a hónap legnagyobb fogyasztású negyedóráját is felszámítja: kW-onként 2,10 CHF. 17:00 és 22:00 között minden kWh 2,10 Rp-vel drágább. Egymás után kapcsold be a gépeket.',
            ),
            // Liechtenstein weetjes editor, 27 November 2026 (LKW, Land Liechtenstein; sources in weetjes_bronnen.dart).
            (
              'Betáplálás: minden negyedóra tőzsdei ára',
              'Az LKW piaci árú térítésénél a betáplált áram minden negyedóra tőzsdei árát kapja, de soha nem negatív árat. Napos délutánokon ez az ár gyakran alacsony: ilyenkor a saját felhasználás éri meg a legjobban.',
            ),
            (
              '303 óra nulla alatti árral',
              '2025-ben az áramtőzsdei ár 303 órán át nulla alatt volt. A sok napelem miatt ez egyre gyakoribb. A legalacsonyabb május 11-én 13:00 és 14:00 között volt.',
            ),
            (
              'A hálózat nyáron olcsóbb',
              '2027-ben az LKW hálózata április 1. és szeptember 30. között 6,70 Rp kWh-nként. Októbertől márciusig 8,80 Rp kWh-nként (áfa nélkül).',
            ),
            (
              'LKWfree: 2027-től negyedórás ár',
              '2027-től az LKWfree dinamikus tarifa minden negyedóra tőzsdei árát követi, plusz 1,40 Rp kWh-nként. A holnapi árakat egy nappal előre látod.',
            ),
            (
              'Másik tarifa? Csak január 1-jétől vagy július 1-jétől',
              'Az LKW-nál csak január 1-jétől vagy július 1-jétől válthatsz tarifát. Két hónappal előre jelezd: július 1-jére tehát legkésőbb április végéig.',
            ),
            (
              'Napelem: az állam 650 CHF-et ad kWp-nként',
              'Meglévő tetőre az állam 650 CHF-et ad kWp-nként, 10 kWp-re tehát 6500 CHF-et. A község általában legfeljebb ugyanennyit tesz hozzá. Kérdezd meg a községedet.',
            ),
            (
              'Támogatás? Előbb a jóváhagyás, aztán kezdd',
              'A napelemet vagy a hőszivattyút csak a támogatás jóváhagyása után kezdd el. Ha korábban kezded, elveszíted a jogot a támogatásra.',
            ),
            (
              'Hőszivattyús vízmelegítő: 750 CHF támogatás',
              'Hőszivattyús vízmelegítőre az állam 750 CHF-et ad. Lakásonként egy vízmelegítő kap támogatást.',
            ),
            (
              'Minden harmadik épület napáramot termel',
              '2025 végén Liechtensteinben 3852 napelemes rendszer működött, összesen 87,1 MWp. Így nagyjából minden harmadik épület saját napáramot termel.',
            ),
            (
              'Moss 20 fokon',
              'A nem nagyon piszkos ruha 20 fokon is jól tisztul, mondja az LKW. Ez akár 70% energiát spórol a 60 fokos mosáshoz képest.',
            ),
            // Fixer 62: the plug-in rule's reporting duty (weetjes_bronnen.dart).
            (
              'Konnektoros napelem: legfeljebb 600 W',
              'A kis konnektoros napelemes rendszerek 600 wattig engedélyezettek. Jelentsd be a rendszeredet az LKW-nál. Az LKW ingyen átalakítja a mérődet.',
            ),
          ],
        Country.lu => const [
            (
              'Betáplálás vagy saját felhasználás?',
              'Nézd meg, mennyit kapsz a betáplált áramért, és hasonlítsd össze az áramárral. Ha a hálózati áram drágább, a saját felhasználás éri meg a legjobban.',
            ),
            _weetje1,
            _weetje2,
            _weetje3,
            // Weetjes editor Luxembourg (27 November 2026): sources in
            // data/weetjes_bronnen.dart.
            (
              'Fix átvételi díj a 2027-ben indulóknak',
              'Ha a legfeljebb 10 kWp-s rendszered 2027-ben kezd áramot betáplálni, a fix díj 0,1293 euró kWh-nként. 10 és 30 kWp között 0,1215 euró.',
            ),
            (
              'Klimabonus vagy fix átvételi díj',
              'Ha Klimabonus támogatást kapsz új napelemekre, lemondasz a hálózatba táplált áram fix díjáról. A többletet viszont eladhatod piaci áron.',
            ),
            (
              'Klimabonus rögtön a számlából',
              '2027. január 1-jétől az új napelemekre járó Klimabonus, akkumulátorral vagy anélkül, rögtön levonható a számlából. A cégnek a teljes összeget kedvezményként kell továbbadnia neked.',
            ),
            (
              'Házi akkumulátor: akár 2\u00A0250 euró Klimabonus',
              'A napelemekhez tartozó házi akkumulátorra Klimabonus jár. Legalább 2 kWh-snak kell lennie; 9 kWh-tól a legnagyobb összeget, 2\u00A0250 eurót kapod.',
            ),
            (
              'Hőszivattyú: magasabb Klimabonus 2027 június végéig',
              'Ha legkésőbb 2027. június 30-ig rendelsz hőszivattyút egy meglévő otthonba, magasabb a Klimabonus. A számlát ekkor legkésőbb 2028. december 31-ig ki kell állítani.',
            ),
            (
              'Okosmérőd negyedóránként mér',
              'A Creos Smarty mérője negyedóránként rögzíti az áramfogyasztásodat. A mérőn van csatlakozó külön kijelzőhöz vagy okosotthon-rendszerhez.',
            ),
            (
              'Július: hatszor annyi napsütés, mint decemberben',
              'A MeteoLux szerint júliusban átlagosan nagyjából hatszor annyi ideig süt a nap, mint decemberben. A napelemeid télen tehát jóval kevesebbet termelnek.',
            ),
            (
              'A nap a legnagyobb áramforrás',
              '2025-ben a Luxemburgban termelt áram 34%-a a napból jött. A napenergia ezzel először előzte meg a szelet.',
            ),
            (
              'Régebbi rendszer? Ingyen átállás saját használatra',
              'A régebbi rendszered minden áramot a hálózatba táplál? Többletköltség nélkül átállhatsz arra, hogy magad használd. Ehhez fordulj a hálózati elosztódhoz.',
            ),
            (
              'Szárító: válaszd a vasaláshoz száraz programot',
              'A vasaláshoz száraz program kevesebb energiát használ, mint a szekrényszáraz. Még jobb: szárítsd kint a ruhát, és előtte alaposan centrifugáld.',
            ),
            (
              'Áramár-támogatás 2027-ben is',
              'A kormány megállapodott, hogy 2027-ben is fizet 4 centet kWh-nként (áfával) az áramod árából. Ez az évi 25\u00A0000 kWh alatt fogyasztó háztartásokra vonatkozik.',
            ),
            (
              'Hálózati díj: figyelj a teljesítményre',
              '2025. január 1-je óta minden háztartásnak van referenciateljesítménye. Ha egyszerre több áramot használsz, ez a többlet kWh-nként többe kerül. A legtöbb háztartásnak ez egyelőre keveset számít. Segít, ha a gépeket egymás után indítod.',
            ),
          ],
        Country.gb => const [
            (
              'A saját napenergiád többet ér, mint a betáplálás',
              'Minden saját magad által felhasznált egység (kWh) kb. 33 pennyt spórol a 2027. január⁠–⁠márciusi árplafon mellett. A legtöbb betáplálási tarifa 3 és 15 penny között fizet egységenként.',
            ),
            (
              'Nézd meg, mennyit fizet a betáplálási tarifád',
              'A nagy szolgáltatóknak 0 pennynél többet kell fizetniük minden betáplált egységért. Néhányan csak kb. 3 pennyt fizetnek; a saját ügyfeleiknek szóló tarifák gyakran 12–15 pennyt. A betáplálásért fizető szolgáltatónak nem kell azonosnak lennie az áramszolgáltatóddal.',
            ),
            (
              'Régi Feed-in Tariff? Minden felhasznált egység számít',
              'Régi Feed-in Tariff esetén, betáplálásmérő nélkül, a betáplálásodat általában a panelek termelésének felével számolják. Ha otthon többet használsz, az nem csökkenti ezt a kifizetést.',
            ),
            (
              '2026. augusztus 27. óta szabad a konnektoros napelem',
              'Angliában, Skóciában és Walesben otthononként egy jóváhagyott, legfeljebb 800 W-os konnektoros készletet használhatsz. Komplett készletet vegyél. Észak-Írországban még nem engedélyezett.',
            ),
            (
              '2027. március 31-ig nincs áfa az áramon',
              '2026. október 1. és 2027. március 31. között a háztartási áramra nincs áfa. A szakember által felszerelt napelemekre és akkumulátorokra addig szintén 0% áfa vonatkozik.',
            ),
            (
              'Észak-Írország: a saját felhasználás éri meg a legjobban',
              'A Power NI 2026 júliusa óta kb. 34 pennyt kér egységenként, áfával. A betáplálásért 11,88 pennyt fizet egységenként 2026. október 1-jétől 2027. szeptember 30-ig, évente egyszer.',
            ),
            (
              'Villanyautó: a töltő később is indulhat',
              'Az új otthoni töltők alapból elkerülik a hétköznapi csúcsórákat. Ezt megváltoztathatod. Akár fél órával a beállított idő után is indulhatnak. A töltés tehát a mutatott idő után is kezdődhet.',
            ),
            (
              'A szárítógépet csak akkor járasd, ha valaki otthon van',
              'A cornwalli tűzoltóság azt tanácsolja, hogy a mosógépet és a szárítógépet soha ne hagyd éjjel vagy felügyelet nélkül járni. A londoni tűzoltóság azt tanácsolja, hogy minden szárítás után tisztítsd ki a szárítógép szűrőjét.',
            ),
            (
              'Hőszivattyús szárítógép? Nézd meg a visszahívást',
              'A londoni tűzoltóság kéri, hogy ne használd tovább egyes Haier, Hoover, Candy, Caple, Baumatic, Iberna, Lamona és Montpellier hőszivattyús szárítógépeket. Nézd meg a sajátodat, és javíttasd meg.',
            ),
            // GB weetjes editor (27 November 2026): ten sourced facts,
            // see weetjes_bronnen.dart.
            (
              'Economy 7: az olcsó órák általában éjjel vannak',
              'Az Economy 7 díjjal minden éjjel hét olcsóbb órád van, általában 00:00 és 07:00 között. A pontos órák a szolgáltatótól és a mérőtől függnek. Nézd meg a számládat.',
            ),
            (
              'Kora este a legdrágább az áram',
              'A nagykereskedelmi piacon az áram általában az esti csúcsban a legdrágább, éjjel a legolcsóbb. Az Ofgem 16:00 és 19:00 között jelöli az esti csúcsot.',
            ),
            (
              'Pénz, ha csúcsidőben kevesebb áramot használsz',
              'A villamosenergia-rendszert irányító NESO Demand Flexibility Service programjában a szolgáltatód megjutalmazhat, ha csúcsidőben kevesebb áramot használsz. Okosmérő kell hozzá. A kihagyás semmibe sem kerül.',
            ),
            (
              'Mennyire tiszta az áramod? Nézz napokkal előre',
              'A NESO Nagy-Britannia minden régiójára előre jelzi, mennyire tiszta az áram, több mint négy nappal előre, a carbonintensity.org.uk oldalon. Akkor indítsd a gépeket, amikor a legtisztább az áram.',
            ),
            (
              'Késleltetett indítás: legfeljebb egy nappal előre',
              'A törvény szerint új mosógép, mosó-szárítógép vagy mosogatógép késleltetett indítása legfeljebb egy nappal előre állítható be. Tehát legkorábban a napos órák előtti napon állítsd be.',
            ),
            (
              'Konnektoros napelem Angliában: ne fára',
              'Építési engedély nélkül Angliában konnektoros napelemkészletet nem szabad fa falra, erkélyre, kerítésre vagy kapura, sem fa burkolatra szerelni. Válassz olyan helyet, ami nem fából van.',
            ),
            (
              'Nincs jövedelemadó az eladott napenergiára',
              'Az otthonod napelemeiről eladott áram után nem fizetsz jövedelemadót. A feltétel: nem tervezel sokkal több áramot termelni, mint amennyit az otthonod használ.',
            ),
            (
              'Shetland: a május naposabb a júniusnál',
              'A shetlandi Lerwickben májusban átlagosan kb. 192 órát süt a nap, többet, mint júniusban (148 óra). Decemberben csak kb. 21 órát.',
            ),
            (
              'Észak-Írország: az Economy 7 együtt mozog az órával',
              'A Power NI-nál a hét olcsó óra téli időben 01:00 és 08:00, nyári időben 02:00 és 09:00 között van. Az óraátállításkor eltolódnak.',
            ),
            (
              'Észak-Írország: a május a legnaposabb hónap',
              'Észak-Írországban májusban süt a legtöbbet a nap, decemberben a legkevesebbet. Júliusban és augusztusban gyakran kevesebb a napsütés, mint gondolnád, több felhővel és nyugati széllel.',
            ),
          ],
        Country.fr => const [
            (
              'A saját napenergiád kb. 0,19 €-t ér kWh-nként',
              'A hálózati áram kb. 0,20 € kWh-nként (tarif Bleu Base, 2026. augusztus 1. óta). Az új rendszerek (2026. június 5-től) a hálózatba táplált kWh-ért csak 0,011 €-t kapnak.',
            ),
            (
              'Nincs több napenergia-bónusz az új rendszereknek',
              '2026. június 5. óta az új rendszerek már nem kapják meg a „prime à l’autoconsommation” támogatást, és a betáplálási díj 0,011 €-ra csökkent kWh-nként. A régebbi szerződések 20 évig megtartják a díjukat.',
            ),
            (
              'Az olcsó órák délutánra kerülnek',
              'Az Enedis a „heures creuses” egy részét évszaktól függően délutánra teszi. Nézd meg a számládat: lehet, hogy megváltoztak az óráid.',
            ),
            (
              'Konnektoros napelemkészlet: előbb jelentsd be az Enedisnek',
              'A plug-and-play napelemkészletet az ingyenes CACSI-megállapodással kell bejelenteni az Enedisnek. A hálózatba küldött áramot nem fizetik ki. Ezért akkor járasd a gépeket, amikor a készlet termel.',
            ),
            (
              'Tempo: a napenergiát tartogasd a piros napokra',
              'A Tempo tarifánál a 22 piros napon a csúcsidei áram több mint 0,70 € kWh-nként. Piros napon napenergiával járasd a gépeket, vagy várj egy kék napra.',
            ),
            (
              'A szárítógépet csak akkor járasd, ha otthon vagy',
              'Egy tűzoltó azt tanácsolja, hogy ne járasd a szárítógépet, amíg nem vagy otthon vagy alszol. Minden használat után tisztítsd ki a szöszszűrőt. Minden otthonba kell füstjelző.',
            ),
            // French weetjes editor (research of 27 November 2026).
            (
              'Napelem a tetőre? Előbb az önkormányzathoz',
              'A tetőre szerelt napelemekhez először „déclaration préalable” bejelentést adsz be a mairie-nél. Ha teljes az irat, az önkormányzatnak 1 hónapja van válaszolni. Ha időben nincs válasz, az általában igen.',
            ),
            (
              '5,5% áfa a kis napelemes rendszerekre',
              'A lakóépületre szerelt, legfeljebb 9 kW-os panelek áfája 5,5% a 20% helyett. A szerelőnek minősítettnek kell lennie, és az áramot helyben kell felhasználni. A házi akkumulátor nem tartozik ide.',
            ),
            (
              '3 kWp-ig: nincs adó az eladott áram után',
              'A legfeljebb 3 kWp-os rendszer áramáért kapott pénz mentes a jövedelemadó és a társadalombiztosítási járulékok alól. Ez a teljes és a többlet eladására is áll, ha a rendszer nem vállalkozást szolgál.',
            ),
            (
              'Tempo: a holnapi szín 10:30-kor',
              'Az RTE minden nap 10:30-kor közzéteszi a másnapi Tempo-színt. Így időben tudod, hogy a mosógépet ma vagy holnap érdemes elindítani.',
            ),
            (
              'December 24. és 31. sosem piros',
              '2026. november 1. óta december 24. és 31. már nem lehet piros Tempo-nap. Kék vagy fehér még lehet.',
            ),
            (
              'Éjjel mindig legalább 5 olcsó óra',
              'Akkor is, ha délután vannak olcsó órák, éjjel legalább 5 olcsó órád marad egymás után, 23:00 és 07:00 között.',
            ),
            (
              'Időzítős bojler? Állítsd át magad',
              'A mérőhöz kötött bojler magától követi az új olcsó órákat. Ha kézi időzítőt használsz, ne felejtsd el átállítani, amikor változnak az óráid.',
            ),
            (
              'A szabályozott ár februárban és augusztusban változik',
              'A tarif Bleu évente kétszer változik, februárban és augusztusban. Ilyenkor nézd meg, hogy az áthelyezés még mindig ugyanannyit spórol-e.',
            ),
            (
              'Délben az áram néha kevesebbe kerül a semminél',
              '2025-ben a nagykereskedelmi ár 513 órán át negatív volt, főleg délben áprilistól augusztusig. Fix árral ezt nem látod a számládon.',
            ),
            (
              'Délen majdnem kétszer annyi a napsütés',
              'Brestben és Rouenben évente kb. 1500 napos óra van, Marseille-ben kb. 2800. Minél délebbre laksz, annál több áramot termelnek a paneleid.',
            ),
            (
              'EcoWatt: az áram időjárás-jelentése',
              'Az RTE és az ADEME EcoWatt szolgáltatása mutatja, mennyire terhelt a hálózat. Zöld: nincs riasztás. Narancs: a hálózat feszített. Piros: nagyon feszített, és kevesebb fogyasztás nélkül kimaradások lesznek.',
            ),
            (
              'Házi akkumulátor: Franciaországban ritkán éri meg',
              'A photovoltaique.info szerint a saját napenergiához vett akkumulátor Franciaországban ritkán térül meg, mert drága. Inkább akkor működtesd a gépeidet, amikor süt a nap.',
            ),
          ],
        Country.dk => const [
            (
              'A saját napenergia felhasználása még mindig jobb, mint az eladása',
              'A többletet óránkénti piaci áron fizetik, tavasszal délben gyakran csak kb. 20 øre-t kWh-nként. Az áram vásárlása sokkal drágább, mert hozzájön a hálózati díj és az áfa.',
            ),
            (
              'Télen kerüld a 17:00⁠–⁠21:00 közötti időt',
              'Október 1. és március 31. között a legtöbb hálózati elosztó 17:00 és 21:00 között számolja fel a legmagasabb díját. A Radiusnál ez a 2026\u2060–\u206027-es télen kb. 100 øre kWh-nként, éjjel pedig kb. 11 øre.',
            ),
            (
              'Az áramadó 2026-ban és 2027-ben szinte nulla',
              'Az elafgift 2026. január 1. és 2027. december 31. között kb. 1 øre kWh-nként. Korábban kb. 90 øre volt. Az áram olcsóbb, így a fogyasztás napos órákra tolása kicsit kevesebbet spórol.',
            ),
            (
              'Erkélyes panelek: nem normál konnektorba',
              'Dániában a napelemeket nem szabad hagyományos dugón és konnektoron át csatlakoztatni. Az erkélyes panelek csak akkor engedélyezettek, ha jogosult villanyszerelő köti be őket, mint egy normál rendszert.',
            ),
            (
              'Szárítógép: füstjelző és tiszta szűrő',
              'A Bolius szerint egy működő füstjelző tűz esetén életet menthet: rendszeresen próbáld ki. Minden szárítás után tisztítsd ki a szárítógép szöszszűrőjét.',
            ),
            (
              'A hálózati díj napközben változik',
              'A Forbrugerrådet Tænk szerint a hálózati díj napközben változik, fix és változó ár mellett is. Télen általában 17:00 és 21:00 között a legmagasabb. Amit tudsz, tedd a legolcsóbb órákra.',
            ),
            // Denmark weetjes editor (27 November 2026): researched facts with official sources.
            (
              'Ne kapcsold ki a fagyasztót a drága órákban',
              'A dán energiaügynökség szerint ne kapcsold ki a fagyasztót, hogy pár koronát spórolj. Az étel rövidebb ideig marad jó, és utána a fagyasztó több áramot fogyaszt, hogy újra lehűljön.',
            ),
            (
              'A hosszú eco program kevesebbet fogyaszt',
              'A Sparenergi szerint egy rövid mosogatóprogram gyakran több energiát fogyaszt, mint egy hosszú eco program. Válaszd az eco-t, és hagyd nyugodtan futni, amíg süt a nap.',
            ),
            (
              'A késleltetett indítás szinte semmibe sem kerül',
              'A Sparenergi szerint az indulásra váró mosógép csak néhány wattot fogyaszt. A későbbi indítás fix kWh-ár mellett is megéri: az áram szállítása éjjel olcsóbb.',
            ),
            (
              'A legtöbb napsütés a Kattegat környékén és Bornholmon',
              'Dániában a nap átlagosan évi kb. 1669 órát süt (1991–2020). A legtöbb napot a Kattegat-régió és Bornholm kapja, a legkevesebbet Közép-Jütland.',
            ),
            (
              'Júniusban ötször annyi napsütés, mint decemberben',
              'A nap általában júniusban kb. 227, decemberben csak kb. 43 órát süt (DMI, 1991–2020). Télen tehát a panelek sokkal kevesebb áramot termelnek.',
            ),
            (
              'A panelek látható nap nélkül is működnek',
              'Dánia nem a legnaposabb ország. Az Energistyrelsen szerint a napenergia mégis jól működik ott: a napnak nem kell láthatónak lennie ahhoz, hogy a panelek áramot termeljenek.',
            ),
            (
              'A világ első tengeri szélerőműparkja',
              'A világ első tengeri szélerőműparkja dán: Vindeby, Lolland partjainál, 1991-ből. Ma a dán áram több mint 40%-a szélturbinákból jön.',
            ),
            (
              'Kb. 175\u00A0ezer napelemes rendszer',
              '2026. szeptember 30-án Dániában 175\u00A0455 hálózatra kapcsolt napelemes rendszer volt, összesen kb. 5468\u00A0MW.',
            ),
            (
              'Minden negyedik autó elektromos',
              '2026 október végén Dániában 741\u00A0200 elektromos személyautó volt: az összes autó 24,9%-a. Közel 10-ből 9 háztartásoké.',
            ),
            (
              'Autó konnektorról: legfeljebb 6\u00A0A',
              'Egy sima dán konnektor tartósan csak 6\u00A0A-t bír, mondja a Sikkerhedsstyrelsen. Jobb: saját áramvédő kapcsolós töltőkör, amelyet jogosult villanyszerelő épít ki (Bolius).',
            ),
            (
              'Adókedvezmény napelem vagy hőszivattyú szereléséért',
              'A napelem (akkumulátorral is) vagy hőszivattyú szerelésének munkadíja beszámít a håndværkerfradrag-ba: 2027-ben személyenként legfeljebb 9200\u00A0kr. (2026-ban 9000\u00A0kr.). Az anyag nem számít; ne fizess készpénzzel.',
            ),
            (
              'Napelemes áram eladása: 7000\u00A0kr.-ig adómentes',
              'Az áram, amit magad használsz, adómentes. Ha évente több mint 7000\u00A0kr.-ért adsz el, általában a fölötte lévő rész 60%-a számít jövedelemnek (Skattestyrelsen).',
            ),
          ],
        Country.world => const [
            (
              'A saját napenergia felhasználása gyakran éri meg a legjobban',
              'Nézd meg, mennyit kapsz a betáplált áramért, és mennyit fizetsz a hálózati áramért. Drágább a vásárlás? Akkor a saját áramodat használd, amikor süt a nap.',
            ),
            (
              'A szabályok országonként eltérnek',
              'A szaldós elszámolás, a betáplálási díj, a konnektoros panelek és a hálózati díjak országonként, néha régiónként is eltérnek. Kérdezd meg a hálózati elosztót vagy az áramszolgáltatót, mi vonatkozik rád.',
            ),
            (
              'Konnektoros panelek: előbb nézd meg a szabályokat',
              'Egyes országokban a kis paneleket bedughatod a konnektorba. Máshol csak villanyszerelő kötheti be őket.',
            ),
            (
              'Szárítógép: csak ha otthon vagy',
              'A szárítógépet csak akkor járasd, ha otthon vagy és ébren. Minden használat után tisztítsd ki a szöszszűrőt. Legyen működő füstjelződ.',
            ),
            (
              'Az előrejelzés itt kevésbé pontos lehet',
              'Itt az előrejelzés időjárási modellből származik, nem közeli mérésekből. Egy felhő korábban vagy később is jöhet, mint ahogy a modell mutatja. Nézz fel te is az égre.',
            ),
            // World weetjes of 27 November 2026 (world weetjes editor),
            // sources in weetjes_bronnen.dart.
            (
              'Déli félteke: nyár december táján',
              'Az Egyenlítőtől délre élsz? Ott a nyár december táján, a tél június táján van. A legnaposabb hónapok ott az év vége körül vannak.',
            ),
            (
              'Januárban van a Föld legközelebb a naphoz',
              'Mégis tél van ilyenkor északon. Az évszakokat a Föld tengelyferdesége okozza, nem a naptól mért távolság.',
            ),
            (
              'A valódi dél az év során vándorol',
              'Azt a pillanatot, amikor a nap a legmagasabban áll, valódi délnek hívják. Az év során eltolódik, így nem minden nap ugyanarra az órára esik.',
            ),
            (
              'A napelemek szeretik a hideget',
              'A napelemcellák általában alacsony hőmérsékleten működnek a legjobban. Egy napos, hűvös nap tehát jó a paneleidnek.',
            ),
            (
              'Mosás: az energia nagy része vizet melegít',
              'Egy mosógép energiájának kb. 90%-a a víz melegítésére megy el. Egy hidegebb mosás sokkal kevesebb áramot használ.',
            ),
            (
              'Mosogatógép: tele, előöblítés nélkül',
              'A mosogatógép félig és teljesen tele is nagyjából ugyanannyi áramot és vizet használ. Az előöblítés plusz vizet és energiát visz: csak kapard le az ételmaradékot.',
            ),
            (
              'Hőszivattyús szárító: sokkal kevesebb áram',
              'A hőszivattyús szárító kb. 70%-kal kevesebb energiát használ, mint egy hagyományos szárító.',
            ),
            (
              'Az első használható napelemcella 1954-es',
              'A Bell Telephone kutatói az USA-ban 1954-ben készítették az első igazán használható napelemcellát. A napelemeid erre épülnek.',
            ),
            (
              '2025-ben a nap megelőzte a szelet',
              '2025-ben a napelemek először termeltek több áramot a világon, mint a szélturbinák: 2778 TWh-t, 30%-kal többet, mint 2024-ben.',
            ),
            (
              'Szinte mindenhol napi 3–5 kWh',
              'Az emberek 93%-a olyan országban él, ahol 1 kWp napelem átlagosan napi 3–5 kWh-t ad. A napos országokban a termelés az év során gyakran alig változik.',
            ),
            (
              'Spanyolország: az egész hétvége völgyidő',
              'A spanyol 2.0TD tarifánál a szombat, a vasárnap és a rögzített dátumú országos ünnepnapok egész nap olcsó időszaknak számítanak. Hétköznap az áram 10:00 és 14:00, valamint 18:00 és 22:00 között a legdrágább (Ceutában és Melillában egy órával később).',
            ),
            (
              'Ontario: nagyon olcsó áram éjjel',
              'Az ontariói (Kanada) Ultra-Low Overnight tarifánál az áram minden éjjel 23:00 és 07:00 között 3,7 cent kWh-nként. Hétköznap 16:00 és 21:00 között 37,7 cent. Az árak kanadai centben, az OEB 2026. november 1-jétől állapította meg.',
            ),
            (
              'USA: nincs több adójóváírás a napelemekre',
              'Az USA-ban a 30%-os szövetségi adójóváírás nem vonatkozik azokra a napelemekre és házi akkumulátorokra, amelyeket 2025. december 31. után helyeztek üzembe.',
            ),
            (
              'Teljes napfogyatkozás 2027. augusztus 2-án',
              '2027. augusztus 2-án a nap legfeljebb 6 perc 23 másodpercre teljesen eltűnik, többek közt Marokkóban, Spanyolországban, Egyiptomban és Szaúd-Arábiában. A napelemeid ekkor egy ideig sokkal kevesebbet termelnek.',
            ),
          ],
      };

  @override
  String get hulpMelding => 'Nem jön az értesítés?';
  @override
  String get hulpIntro =>
      'Az Android korlátozza azokat az appokat, amelyeket egy ideje nem '
      'nyitottál meg. Így továbbra is megkapod az értesítéseidet:';
  @override
  String get hulpAlleTelefoons => 'Minden telefon';
  @override
  List<String> get hulpAlleStappen => const [
        'Időnként nyisd meg a SunMomentet – így az Android „aktívnak” tekinti az appot.',
        'Beállítások → Alkalmazások → SunMoment → Akkumulátor → válaszd a „Korlátlan” lehetőséget, vagy kapcsold ki az „App szüneteltetése, ha nem használja” beállítást.',
        'Ellenőrizd, hogy be vannak-e kapcsolva az értesítések: Beállítások → Alkalmazások → SunMoment → Értesítések.',
      ];
  @override
  List<String> get hulpSamsung => const [
        'Beállítások → Akkumulátor → Háttérhasználati korlátok → vedd ki a SunMomentet az „Alvó alkalmazások” és a „Mélyalvó alkalmazások” közül.',
      ];
  @override
  List<String> get hulpXiaomi => const [
        'Beállítások → Alkalmazások → SunMoment → Akkumulátorkímélő → „Nincs korlátozás”.',
        'Kapcsold be az „Automatikus indítás” funkciót a SunMomenthez.',
      ];
  @override
  List<String> get hulpOnePlus => const [
        'Beállítások → Akkumulátor → Speciális → kapcsold ki az optimalizálást a SunMomenthez.',
        'Kapcsold be az „Automatikus indítás” funkciót a SunMomenthez.',
      ];
  @override
  String get hulpSlot =>
      'Még mindig nincs értesítés? Akkor nyisd meg magad az appot: mindig a legfrissebb tervet látod.';
  @override
  String get grpPlaats => 'Helyszín';
  @override
  String get grpDak => "Panelek és akku";
  @override
  String get grpApparaten => 'Gépek';
  @override
  String get grpHulp => 'Súgó és információ';
  @override
  String get gekochtKort => 'Megvásárolva';
  @override
  String get gratisHierKort => 'Ingyenes ezen a telefonon';
  @override
  String get gratisHier =>
      'A Google Play ezen a telefonon nem tudja eladni ezt az appot, ezért itt minden ingyenes.';
  @override
  String get geenApparatenKort => 'Még nincs gép';
  @override
  String dakKort(int n, String richting) =>
      '${panelenAantal(n)}, ${richting.toLowerCase()}';
  @override
  String meldingenKort(String? ochtend, String? avond) =>
      ochtend == null && avond == null
          ? 'Ki'
          : [
              if (ochtend != null) 'reggel $ochtend',
              if (avond != null) 'este $avond'
            ].join(' · ');
  @override
  String get nuLabel => 'most';
  @override
  String dagKort(DayVerdict v) => switch (v) {
        DayVerdict.zonnig => 'napos',
        DayVerdict.wisselend => 'részben napos',
        DayVerdict.weinigZon => 'kevés napsütés',
      };
  @override
  String get programmaDuurVraag =>
      'Meddig tart a program, amelyet általában választasz? (a kijelzőn látszik)';
  @override
  String get programmaDuurEco =>
      'Az eco program gyakran 3–4\u00A0óráig tart.';
  @override
  String pastNietInZon(String names, {required bool isToday}) =>
      '${isToday ? 'Ma' : 'Holnap'} már nincs napos időszak ezekhez: $names.';
  @override
  String get timerStapVraag =>
      "Milyen lépésekben állítható az időzítőd?";
  @override
  String timerStapHint(String uur) =>
      "Először félórás, később egész órás lépésekben? Akkor ezt válaszd: „$uur”.";
  @override
  String timerMerkStapEerstHalf(String grens, String uur) =>
      "$grens felett ennek a gépnek az időzítője egész órás lépésekben állítható. Lépésnek ezt válaszd: „$uur”.";
  @override
  String timerMerkStapVan(String uren) =>
      "A gép időzítőjének lépésköze: $uren.";
  @override
  String get timerMerkMaxVerschilt =>
      "Hogy meddig állítható előre, az a típustól függ.";
  @override
  String get timerLetOpKop =>
      "Mást csinál a gép?";
  @override
  String get timerLetOpStart =>
      "Nem számol vissza? Nézd meg, hogy jól be van-e csukva az ajtó, és megnyomtad-e a startot.";
  @override
  String get timerLetOpMeteen =>
      "Azonnal elindul? Akkor a választott idő rövidebb a programnál. Válassz hosszabbat.";
  @override
  String get timerLetOpUit =>
      "Kikapcsoltad, vagy áramszünet volt? Ilyenkor az időzítés gyakran elvész. Állítsd be újra.";
  @override
  String get timerLetOpSlot =>
      "Nem reagálnak a gombok? Lehet, hogy be van kapcsolva a gyerekzár. Gyakran úgy oldható fel, hogy pár másodpercig nyomva tartod a lakatos gombot.";
  @override
  String get timerLetOpWasmiddel =>
      "Sokáig kell várnia a szennyesnek? Akkor inkább mosóport használj, ne folyékony mosószert.";
  @override
  String get accuVeilig =>
      "Kerékpár, roller vagy robogó akkuját csak akkor töltsd, ha otthon és ébren vagy. Ha tele van, húzd ki a töltőt.";
  @override
  String get voorbeeldAirco =>
      "Mobil klíma";
  @override
  String get voorbeeldBroodbakmachine =>
      "Kenyérsütő gép";
  @override
  String get voorbeeldStep =>
      "Elektromos roller";
  @override
  String get voorbeeldScooter =>
      "Elektromos robogó";
  @override
  String get voorbeeldSlowcooker =>
      "Lassúfőző";
  @override
  String get voorbeeldWasDroog =>
      "Mosó-szárítógép";
  @override
  String get timerMerkStopUit =>
      "Törölnéd? Kapcsold ki a gépet.";
  @override
  String get timerMerkStopNul =>
      "Törölnéd? Nyomd az időzítő gombját, amíg el nem tűnik az idő.";
  @override
  String get timerMerkStopPauze =>
      "Törölnéd? Nyomd meg előbb a start/szünet gombot, majd állítsd nullára az időt.";
  @override
  String get timerMerkStopStart =>
      "Törölnéd? Tartsd nyomva pár másodpercig a startgombot.";
  @override
  String get timerMerkStopTimer =>
      "Törölnéd? Tartsd nyomva pár másodpercig az időzítő gombját.";
  @override
  String get timerMerkStopProgramma =>
      "Törölnéd? Válassz másik programot.";
  @override
  String get timerMerkStopMeteen =>
      "Ha ezután még egyszer megnyomod az időzítő gombját, a program azonnal elindul.";
  @override
  String get timerMerkStroomWeg =>
      "Áramszünet volt, vagy ki volt húzva? Akkor az időzítés elveszett. Állítsd be újra.";
  @override
  String get timerMerkStroomKlok =>
      "Áramszünet volt? Állítsd be újra az órát és az időzítést.";
  @override
  String get timerMerkStroomBlijft =>
      "Az óra áramszünet alatt is jár.";
  @override
  String get timerMerkGeenSchakelaar =>
      "Ne tegyél időkapcsolót vagy más kapcsolót a konnektor és a gép közé. A használati útmutató tiltja.";
  @override
  String get timerMerkTeKort =>
      "Rövidebb az idő, mint a program? Akkor azonnal elindul.";
  @override
  String timerStapZelfAan(String naam, String stap, String tijd) =>
      "$naam: ha az időzítő lépésköze $stap, nem fér bele a napos órákba. Kézzel bekapcsolhatod ekkor: $tijd.";
  @override
  String get timerMerkVensterStart =>
      "Az órán csak egy kezdési időt választasz. Vedd át az appból.";
  @override
  String get timerMerkVensterUren =>
      "Az órán egy kezdési időt választasz, majd az órák számát. Számold meg az órákat a kezdéstől a befejezésig az appban.";
  @override
  String get timerMerkStopKnop =>
      "Törölnéd? Nyomd meg még egyszer az időzítő gombját.";
  @override
  String get timerMerkSlotOpen =>
      "Le van zárva a töltő? Akkor nem indul el a töltés. Előbb oldd fel.";
  @override
  String get timerMerkLaadklep =>
      "Csatlakoztasd a kábelt, és zárd be az autót. Utána egy percen belül nyomd meg a töltőfedél gombját. Az autó csak ezután vár.";
  @override
  String get timerMerkVenster =>
      "Az órán egy kezdési és egy befejezési időt választasz. Vedd át őket az appból.";
  @override
  String get timerLetOpSchakelklok =>
      "Ne csatlakoztasd a mosógépet, a szárítógépet vagy a mosogatógépet időkapcsolóhoz vagy okoskonnektorhoz. Sok gyártó tiltja. Használd a gép saját időzítőjét.";
  @override
  String timerMerkFout(String modellen) =>
      "$modellen típusod van, 2024 augusztusa és novembere között gyártva? Egy hiba miatt azonnal elindulhat. A gyártó ingyen megjavítja.";
  @override
  String get timerMerkStap10 =>
      "Ez a gép tízperces lépésekben állítható.";
  @override
  String get timerMerkEenSchema =>
      "A töltődnek is van ütemezése? Csak az egyiket kapcsold be, különben lehet, hogy az autó nem tölt.";
  @override
  String get apparaatRijstkoker =>
      "Rizsfőző";
  @override
  String get apparaatAirco =>
      "Klíma";
  @override
  String get timerMerkAlle =>
      "Mind";
  @override
  String halveUren(int minutes) {
    final halves = (minutes + 15) ~/ 30;
    final h = halves ~/ 2;
    if (halves.isEven) return '$h\u00A0óra';
    return h == 0 ? '½\u00A0óra' : '$h½\u00A0óra';
  }

  @override
  String proefBijnaOm(int days) => days >= 1
      ? 'Próbaidő: még $days nap'
      : 'Hamarosan lejár az ingyenes próbaidőszakod';
  @override
  String get ongedaanMaken => 'Visszavonás';
  @override
  String get apparatenKiezen => 'Gépek kiválasztása';
  @override
  String get kiesMinstensEen => 'Válassz legalább egy gépet.';
  @override
  String get apparaatWeg => 'Gép törölve.';
  @override
  String get naamNodig => 'Előbb adj meg egy nevet';
  @override
  String get prijzenWissen => 'Árak törlése';
  @override
  String get ogBatterijPerDag => 'Akkumulátor naponként';
  @override
  String get nachtMagWel => 'Éjjel is mehet';
  @override
  String get faqNietGevonden => 'Nincs találat a kérdések között.';
  @override
  String get faqZoeken => 'Keresés a kérdésekben';
  @override
  String get accuInvullen => 'Házi akkumulátor megadása';
  @override
  String get feedbackEerstBericht => 'Előbb írd meg az üzenetedet';
  @override
  String get widgetHandmatig =>
      'Nem működik? Tartsd lenyomva a kezdőképernyőt, és válaszd: Widgetek → SunMoment.';
  @override
  String avondVroegst(String tijd) =>
      'Legkorábban $tijd lehet: az esti értesítés a holnapról szól.';
  @override
  String get huisNietBijgewerkt => 'Még nincs frissítve. Próbáld újra később.';
  // Group AI (round 6): household sync status.
  @override
  String get aiSyncGeenVerbinding =>
      'Nincs internetkapcsolat. A háztartás frissül, amint újra van kapcsolat.';
  @override
  String get aiSyncHalf =>
      'Amit a háztartás többi tagja csinált, megérkezett. Amit ez a telefon csinált, legközelebb megy el.';
  @override
  String get aiWachttijdVoorbij =>
      'A várakozási idő lejárt. Próbáld újra most.';
  @override
  String get aiNieuweCodeLater =>
      'A többi telefon akkor értesül róla, amint újra van kapcsolat.';
  @override
  String get huisNuBijwerken => 'Frissítés most';
  // backup1: "Automatische back-up" (data/auto_backup.dart).
  @override
  String get backupTitel =>
      'Automatikus biztonsági mentés';
  @override
  String get backupUitleg =>
      'Az app magától másolatot készít az adataidról egy általad választott mappába, például a Dokumentumok mappába vagy az SD-kártyára. Ez akkor történik, amikor megnyitod az appot: hetente egyszer, és változás után legfeljebb naponta egyszer. A 2 legújabb másolat megmarad. Mielőtt megnyitsz egy fájlt, az app oda is tesz egy másolatot. Ez megmarad, amíg magad nem törlöd. Nem kell fiók, és az app semmit sem küld nekünk. Csak ezen a telefonon van a mappa? Akkor a másolat is elvész, ha a telefon elvész vagy elromlik. Ezért inkább az SD-kártyát válaszd, vagy időnként tedd máshová is a fájlokat.';
  @override
  String backupMap(String map) => 'Mappa: $map';
  @override
  String backupLaatste(String datum) => 'Utolsó mentés: $datum';
  @override
  String get backupNogGeen =>
      'Még nincs mentés.';
  @override
  String get backupNu =>
      'Mentés most';
  @override
  String get backupAndereMap =>
      'Másik mappa választása';
  @override
  String get backupGeenToegang =>
      'Az app már nem éri el a mappát. Válaszd ki újra a mappát.';
  @override
  String get backupMislukt =>
      'Az utolsó mentés nem sikerült. Az app később újra próbálja.';
  @override
  String get backupNietNodig =>
      "Most nem készült új biztonsági mentés. A legutóbbi még a mappádban van.";
  @override
  String get backupNuNiet =>
      "Most nem készült biztonsági mentés. Próbáld újra később.";
  @override
  String get backupTerugzetten =>
      'Visszaállítás: koppints erre: „$verhuisOpenen”, és válaszd a mappa legújabb fájlját.';
  @override
  String get backupIphone =>
      'iPhone-on vagy iPaden az adataid benne vannak a készülék saját biztonsági mentésében (iCloud vagy a számítógéped), ha be van kapcsolva.';
  // alsogood1 (V4, kAlsoGood): a second good start under the day's advice.
  @override
  String tochThuis({required bool isToday}) => isToday
      ? "Ma mégis otthon lesz valaki"
      : "Holnap mégis otthon lesz valaki";
  @override
  String nogEenWas(String van, String tot) =>
      "Van még egy adag mosnivalód? Indítsd $van és $tot között, akkor az is nagyrészt napenergiával megy.";
  @override
  String nogTeKomen(String kwh) => "Ma még várható: ${approxKwh(kwh)}.";
  @override
  String ookGoed(String tijd) => "Az is jó: indítás $tijd-kor";

  // V5 "Betere vertaling?" (succesvolle-apps-lessen-2026-11.md)
  @override
  String get betereVertalingLink => 'Jobb fordítás? Szólj nekünk';

  // V6 "Regels in jouw land" (ui/rules_screen.dart): what each rule says,
  // and the Dutch facts of app/regels/facts.json.
  @override
  String regelWaardeBesparing(String bedrag) =>
      "Egy saját magad által felhasznált kWh körülbelül $bedrag összeggel többet ér, mint egy hálózatba visszatáplált kWh.";
  @override
  String get regelWaardeSchatting =>
      "Ez óvatos becslés. Mi magunk számoltuk ki az alábbi forrás alapján.";
  @override
  String regelTotEnMet(String datum) =>
      "Érvényes eddig: $datum, ezt a napot is beleértve";
  @override
  String get regelAlleenOnderzoek =>
      "Nem találtunk hivatalos forrást. Ez a saját kutatásunkból származik.";
  @override
  String get regelSalderenUitleg =>
      "A hálózatba visszatáplált áramot levonhatod a hálózatból vett áramból.";
  @override
  String get regelIedereenSaldeert =>
      "Itt mindenkinek, akinek napeleme van, szaldós elszámolása van.";
  @override
  String get regelPiekKwartier =>
      "A hálózati díjad egy része a hónap legnagyobb fogyasztású negyedórájától függ. Sok nagy készülék egyszerre drágábbá teszi.";
  @override
  String get regelPiekVermogen =>
      "Egyszerre több áramot használsz, mint a referencia-teljesítményed? Akkor ez a többletrész kWh-nként többe kerül. A legtöbb háztartásnak ez most kevés különbséget jelent.";
  @override
  String regelStekkerTot(int watts) =>
      "Egy konnektorba dugható napelemkészlet összesen legfeljebb $watts wattot adhat le.";
  @override
  String regelOudeRegelingWaarde(String naam) =>
      "Csak azoknak, akiknek még megvan a régi rendszer: $naam.";
  @override
  String get regelFeitSalderenTitel =>
      "Nincs több szaldós elszámolás";
  @override
  String get regelFeitSalderen =>
      "Szaldós elszámolás már nincs. Energiaadót és áfát fizetsz minden áram után, amit a hálózatból veszel. A visszatáplált áram ezt már nem csökkenti.";
  @override
  String get regelFeitMinimumTitel =>
      "Legkisebb díj a visszatáplált áramért";
  @override
  String get regelFeitMinimum =>
      "Egy szolgáltatód van a vételhez és a visszatápláláshoz is, és szokásos lakossági csatlakozásod? Akkor a visszatáplált áramért legalább a megállapodott áramár felét kapod (energiaadó és áfa nélkül). Ez a szabály 2027-ben, 2028-ban és 2029-ben érvényes.";
  @override
  String get regelFeitKostenTitel =>
      "Visszatáplálási költségek";
  @override
  String get regelFeitKosten =>
      "Kér a szolgáltatód díjat a hálózatba visszatáplált áramért? 2027-től ez a díj kWh-nként szerepel a számládon. Hogy hogyan számolja, az a szerződésedben áll.";
  @override
  String get regelFeitBatterijTitel =>
      "Kétszeres energiaadó házi akkumulátornál";
  @override
  String get regelFeitBatterij =>
      "Van házi akkumulátorod? 2027-től a szolgáltatód elérheti, hogy ne fizess kétszer energiaadót azért az áramért, amelyet eltárolsz, majd visszatáplálsz a hálózatba. Ez neki nem kötelező. Kérdezd meg a szolgáltatódat.";
  @override
  String get regelFeitTijdTitel =>
      "Díjcsomag napszak szerinti árral";
  @override
  String get regelFeitTijd =>
      "A nagy szolgáltatóknak olyan díjcsomagot kell kínálniuk, amelynek ára a napszaktól függ, ha okosmérőd van. Kérdezd meg a szolgáltatódat.";
  @override
  String get regelFeitOverschotTitel =>
      "Havonta elszámolt betáplálás";
  @override
  String get regelFeitOverschot =>
      "Egyszerűsített kompenzációnál a hálózatba betáplált áramot havonta számolják el, és sosem ér többet, mint az abban a hónapban a hálózatból vett áram. Ami megmarad, elvész.";
  @override
  String get regelFeitNegatiefTitel =>
      "Nincs díj negatív áraknál";
  @override
  String get regelFeitNegatief =>
      "Az újabb napelemek nem feltétlenül kapnak díjat a hálózatba táplált áramért, amíg a tőzsdei ár nulla alatt van. Ilyenkor használd a saját napenergiádat, például a mosógéphez.";
  @override
  String get regelFeitExportgrensTitel =>
      "Legfeljebb 60% a hálózatba";
  @override
  String get regelFeitExportgrens =>
      "Amíg nincs okosmérő, a 2027 előtt indult, betáplálási díjas napelemek hálózatba táplálását a teljesítményük 60%-ára korlátozhatják. Ami fölötte van, elvész: napos délben használd el magad, például az autóra, a bojlerre vagy a házi akkumulátorra.";
  @override
  String get regelFeitExportHelftTitel =>
      "Napelemek 2027-től: legfeljebb 50% betáplálás";
  @override
  String get regelFeitExportHelft =>
      "A 2027-ben vagy később induló napelemek hálózatba táplálását a teljesítményük 50%-ára korlátozhatják, amíg nincs vezérlődobozos okosmérő. 20\u00A0kWp-től a korlát utána is megmaradhat. 2\u00A0kWp-ig ez a korlát nem érvényes. A többit napos délben használd el magad.";
  @override
  String get regelFeitNettariefTijdTitel =>
      "Napszaktól függő hálózati díj";
  @override
  String get regelFeitNettariefTijd =>
      "Hőszivattyúval, töltővel vagy házi akkumulátorral, amelyet a hálózati elosztó vezérelhet (§ 14a), és okosmérővel olyan hálózati díjat választhatsz, amely napszakonként változik. A hálózati elosztó minden évben meghatározza az órákat.";
  @override
  String get regelFeitExportVastTitel =>
      "Kilenc évig kicsit több a betáplálásért";
  @override
  String get regelFeitExportVast =>
      "A PG&E és az SCE ügyfelei, akik 2027 vége előtt kérik új napelemek csatlakoztatását, kilenc évig valamivel nagyobb jóváírást kapnak a hálózatba táplált áramért.";

  // Facts of more countries (regels/facts.json, 25 December 2026).
  @override
  String get regelFeitHulpTitel =>
      "Gond van a szolgáltatóddal?";
  @override
  String regelFeitHulp(String naam) =>
      "Először a cégnél tegyél panaszt. Nincs megoldás? $naam ingyen segít.";
  @override
  String get regelFeitAccusubsidieTitel =>
      "Csökken a házi akkumulátor támogatása";
  @override
  String get regelFeitAccusubsidie =>
      "A házi akkumulátor állami támogatása lépésekben csökken. A telepítés napja számít, nem a megrendelésé.";
  @override
  String get regelFeitBelastingvrijTitel =>
      "Nincs adó a betáplált áram után";
  @override
  String get regelFeitBelastingvrij =>
      "Nem fizetsz jövedelemadót azután, amit az otthonról betáplált áramért kapsz, egy éves határig.";
  @override
  String get regelFeitKortingWegTitel =>
      "Nincs több adókedvezmény a betáplálásért";
  @override
  String get regelFeitKortingWeg =>
      "A 2026 óta betáplált áram után már nem jár adókedvezmény. Ezért a saját napenergiádat felhasználni többet ér, mint korábban.";
  @override
  String get regelFeitTienJaarPrijsTitel =>
      "A fix ár 10 év után véget ér";
  @override
  String get regelFeitTienJaarPrijs =>
      "A napenergiádért 10 évig fix árat kapsz. Utána válassz új vevőt, vagy használj fel többet magad. Új szerződés nélkül semmit sem kapsz érte.";
  @override
  String get regelFeitTienJaarOudTitel =>
      "A régi rendszer 10 évig tart";
  @override
  String get regelFeitTienJaarOud =>
      "Még a régi rendszerben vagy, ahol a betáplált áramot levonják a fogyasztásodból? Ez a napelemeid indulása után 10 évvel véget ér. Nézd meg a dátumot. Utána jobban megéri magadnak felhasználni a napenergiát.";
  @override
  String get regelFeitSubsidiePanelenTitel =>
      "Támogatás napelemre";
  @override
  String get regelFeitSubsidiePanelen =>
      "Állami támogatást kaphatsz a házadra szerelt napelemre. A hivatalos PM Surya Ghar oldalon kérheted.";
  @override
  String get regelFeitGeenBtwTitel =>
      "Most nincs áfa a napelemen és az akkumulátoron";
  @override
  String get regelFeitGeenBtw =>
      "Napelemet vagy házi akkumulátort szereltetsz fel? Most nem fizetsz áfát. Utána 5% lesz. Ha szerelés nélkül veszed, fizetsz áfát.";
  @override
  String get regelFeitPiekVergoedingTitel =>
      "Többet kapsz a csúcsidőben betáplált áramért";
  @override
  String get regelFeitPiekVergoeding =>
      "A hálózati elosztóknak fizetniük kell a csúcsidőben betáplált áramért. Kérdezd meg a szolgáltatódat, melyek ezek az órák, és mennyit kapsz.";
  @override
  String get regelFeitUurprijsTitel =>
      "Óránkénti ár választása";
  @override
  String get regelFeitUurprijs =>
      "Még havi árat kapsz a betáplált áramért? Kérhetsz óránkénti árat a szolgáltatódtól. Ekkor a megmaradt összeg nagyobb részét fizethetik ki. A havi árra már nem lehet visszatérni.";
  @override
  String get regelFeitAftrekTitel =>
      "Adókedvezmény a 2026-os napelemre";
  @override
  String get regelFeitAftrek =>
      "2026-ban szereltettél fel és fizettél ki napelemet az otthonodban? Egy részét levonhatod a jövedelemadódból. Írd be a 2026-os bevallásodba, és őrizd meg a számlákat.";
  @override
  String get regelFeitDelenTitel =>
      "Napenergia megosztása";
  @override
  String get regelFeitDelen =>
      "A fel nem használt napenergiádat a hálózaton át megoszthatod más címekkel, például a családdal vagy a szomszédokkal. Ezt előbb be kell jelenteni. A szabályokat a forrásban találod.";
  @override
  String get regelFeitVerlooptTitel =>
      "Lejár a jóváírásod";
  @override
  String regelFeitVerloopt(int maanden) =>
      "A betáplált áramért kapott jóváírás $maanden hónapig érvényes. Utána már nem vonják le a számládból. Használd fel időben.";
  @override
  String get regelFeitAnderHuisTitel =>
      "Jóváírás egy másik otthonra";
  @override
  String get regelFeitAnderHuis =>
      "Maradt jóváírásod a betáplált áramból? Egy másik, a nevedre szóló otthonnál is felhasználhatod, ugyanannál a hálózati elosztónál vagy szolgáltatónál. Kérdezz rá.";
  @override
  String get regelFeitPerMaandTitel =>
      "Havonta számolják el";
  @override
  String get regelFeitPerMaand =>
      "A betáplált áramot csak az ugyanabban a hónapban a hálózatból vett árammal számolják össze. A napos hónapokban ezért minél többet használj fel magad.";
  @override
  String get regelFeitAanmeldenTitel =>
      "Jelentsd be a napelemeidet";
  @override
  String get regelFeitAanmelden =>
      "A hálózatra kötött napelemet be kell jelenteni az Eskomnál vagy az önkormányzatnál. Közvetlenül az Eskomtól kapod az áramot? Akkor 50 kVA-ig a bejelentés egyelőre ingyenes.";
  @override
  String get regelFeitContractTitel =>
      "Pénzt szeretnél az áramodért? Köss szerződést";
  @override
  String get regelFeitContract =>
      "A betáplált áramért csak akkor kapsz pénzt, ha szerződésed van egy vevővel. Szerződés nélkül az áramod ingyen megy a hálózatba.";
  @override
  String get regelFeitHelftTitel =>
      "Legfeljebb a felét adhatod el";
  @override
  String get regelFeitHelft =>
      "Általában a tetőd áramának legfeljebb a felét adhatod el a hálózatnak. Háztartásként ehhez nem kell vállalkozást bejegyeztetned.";
  @override
  String get regelFeitKortingOverTitel =>
      "Maradt adójóváírásod korábbról?";
  @override
  String get regelFeitKortingOver =>
      "A 2025 után felszerelt napelemre már nincs szövetségi adójóváírás. Maradt még valami a korábbi jóváírásból? Átviheted a következő bevallásodba.";
  @override
  String get regelFeitOudeDatumTitel =>
      "A régi rendszer egy adott napon véget ér";
  @override
  String get regelFeitOudeDatum =>
      "Még a régi rendszerben vagy, ahol a betáplált áramot levonják a fogyasztásodból? Ez mindenkinél az itt látható napon ér véget. Utána jobban megéri magadnak felhasználni a napenergiát.";
  @override
  String get regelFeitMeldNaTitel =>
      "Új napelem? Jelentsd be";
  @override
  String regelFeitMeldNa(String naam) =>
      "Jelentsd be az új napelemet: $naam. Ha az indulás utáni négy héten belül megteszed, időben vagy.";
  @override
  String get regelNetbeheerderDno =>
      "a regionális hálózatüzemeltetőnél (DNO)";
  @override
  String get regelFeitMeldVoorTitel =>
      "Előbb bejelentés, aztán bekapcsolás";
  @override
  String regelFeitMeldVoor(String naam) =>
      "Jelentsd be a napelemet, mielőtt áramot termelne: $naam. Ezt gyakran a szerelő cég intézi. Kérdezz rá.";
  @override
  String get regelFeitNulBtwTitel =>
      "Nincs áfa az otthoni napelemen";
  @override
  String get regelFeitNulBtw =>
      "Napelemet szereltetsz a házadra? A napelem és a szerelés után nem fizetsz áfát.";
  @override
  String get regelFeitKleinBelastingvrijTitel =>
      "Kis rendszer? Nincs jövedelemadó";
  @override
  String get regelFeitKleinBelastingvrij =>
      "Eladod a saját házadon lévő napelem áramát? Kis rendszernél ez után nem fizetsz jövedelemadót. A forrásban látod, mekkora méretig érvényes.";
  @override
  String get regelFeitTwintigJaarTitel =>
      "A térítés 20 évig jár";
  @override
  String get regelFeitTwintigJaar =>
      "A betáplált áramért járó törvényi térítés 20 évig tart. Nézd meg, nálad mikor ér véget. Így időben választhatsz valami újat.";
  @override
  String get regelFeitUurMarktTitel =>
      "A térítés az adott pillanat árát követi";
  @override
  String get regelFeitUurMarkt =>
      "Nincs más megállapodásod a hálózati elosztóval? Akkor a betáplált áramért járó térítés az adott pillanat piaci árát követi. Napos órákban ez alacsony lehet. A kis rendszereknél marad egy minimális térítés.";
  @override
  String get regelFeitOpAfstandTitel =>
      "Napelem távoli visszafogása vészhelyzetben";
  @override
  String get regelFeitOpAfstand =>
      "Az új napelemeket távolról vissza kell tudni fogni vagy ki kell tudni kapcsolni. Ez csak a hálózat vészhelyzetében történik meg, végső eszközként. Néha csak bizonyos mérettől érvényes.";
  @override
  String get regelFeitStopcontactTitel =>
      "Napenergia áramszünet idején";
  @override
  String get regelFeitStopcontact =>
      "Áramszünet van? Sok napelemes rendszernek van vészüzemmódja saját konnektorral. Már most nézd meg, hol van ez a konnektor, és hogyan kapcsolható be a vészüzemmód.";
  @override
  String get regelFeitSteunTitel =>
      "Támogatás otthoni napelemre";
  @override
  String regelFeitSteun(String naam) =>
      "Van támogatás a házadra szerelt napelemre: $naam. Nézd meg a forrásban, hogy megkaphatod-e. Tedd meg, mielőtt bármit megrendelsz.";

  // V7 simple1: "Eenvoudige weergave" (ui/today/simple_view.dart).
  @override
  String get eenvoudigeWeergave =>
      'Egyszerű nézet';
  @override
  String get eenvoudigeWeergaveUitleg =>
      'Csak azt mutatja, mit kell most tenned, nagy betűkkel.';
  // contrast1: "Meer contrast" (config.dart, kOwnHighContrast).
  @override
  String get meerContrast =>
      'Nagyobb kontraszt';
  @override
  String get meerContrastUitleg =>
      'Sötétebb szöveg és tisztább szélek, akkor is, ha a telefonod nem kéri.';
  @override
  String get planAlleTijden =>
      'Minden időpont, kipipálás';
  @override
  String planVoorproef(int n) =>
      _plural(n, one: 'Kezdési idő, indítógomb és miért', other: '$n készülék · kezdési idők, indítógombok és miért');
  // Owner's list 27 Nov, item 1: the date of the day shown on
  // Today, calm and in full ("dinsdag 24 november").
  @override
  String datumLang(DateTime d) =>
      '${maandNaam(d.month)} ${d.day}., ${weekdagLang(d.weekday)}';
  // Core batch (honderd perspectieven, 27 Nov 2026): Today without
  // a known contract, the off-grid Ah check, the night hint in the
  // UK, slow car charging with a capacity tariff, Tempo in France.
  @override
  String get contractOnbekend =>
      'Még nem adtad meg, hogyan fizetsz az áramért. Ezért az app még nem ad időpontot. Nézd meg a számládat: ha két különböző kWh-ár szerepel rajta, vannak olcsóbb óráid.';
  @override
  String ogBatterijCheck(String ah, int volt, String kwh) =>
      'Biztos? Az akkumulátoron gyakran Ah szerepel. $ah\u00A0Ah $volt\u00A0V-on $kwh\u00A0kWh.';
  @override
  String get hintNachtGb =>
      'A cornwalli tűzoltóság azt tanácsolja, hogy a mosógép és a szárítógép ne járjon éjjel. Inkább ne éjjel?';
  @override
  String autoGoedkoopTraag(String from, String to, int amps) =>
      'Autó: tölts $from és $to között, fázisonként $amps\u00A0A-rel. A lassú töltés alacsonyan tartja a havi legnagyobb csúcsodat.';
  @override
  String get ampMinVraag =>
      "Mekkora az autód legkisebb töltőárama?";
  @override
  String get autoTraagVerlies =>
      'A lassú töltés valamivel több áramot veszít az autó töltőjében.';
  @override
  String get frTempoNoot =>
      'Tempo: az app még nem ismeri a nap színét. Minden napot kék napnak számol. Piros napokon a drága órák sokkal többe kerülnek.';

  // Batch UI (honderd perspectieven, 2026-11): onboarding, place search,
  // the move dialog, the boiler, the assumptions and "Help ons verbeteren".
  @override
  String get kiesEerstJaNee => 'Előbb jelölj meg egy választ.';
  @override
  String aannamePanelen(String dak, String wp, int? hoek) =>
      'Panelek: $dak, $wp panelenként'
      '${hoek == null ? '' : ', dőlés $hoek°'}.';
  @override
  String warmtepompProgrammaNu(String from, String to,
          {required bool clockChanged}) =>
      '${warmtepompProgramma(from, to)} Az időpontok megváltoztak.'
      '${clockChanged ? ' Az órákat egy órával átállították.' : ''}';
  @override
  String plaatsenGevonden(int n) => 'Talált települések: $n';
  @override
  String plaatsGekozen(String naam) => 'Kiválasztva: $naam';
  @override
  String get verhuisdZelfdePlaats => 'Ugyanezen a településen belül költöztél?';
  @override
  String get helpGetallenFout =>
      'Az app most nem tudja beolvasni a számokat. Próbáld újra. Nem megy? Akkor küldj nekünk egy sima üzenetet.';
  @override
  String get checkGetallenFout => 'Az app most nem tudja beolvasni a számokat. Próbáld újra.';

  // Batch background (honderd perspectieven 2026-11). P028-4: the
  // widget abroad says whose clock its times are on. P001-2: the
  // place step without panels says what the place is for.
  // P038-0: the message that starts a quiet sunny streak.
  // P045-1: the backup row on "Nog te doen op deze telefoon".
  @override
  String widgetTijdThuis(String plaats) =>
      "Az időpontok $plaats ideje szerint.";
  @override
  String get plaatsUitlegZonder =>
      "A lakóhelyed áramáraihoz és olcsó óráihoz, valamint az időjáráshoz. Nincs cím, nincs GPS: elég egy közeli település.";
  @override
  String vasteZonOpener(String van, String tot) =>
      'Napos napok: minden nap $van és $tot között. Szólunk, ha ez változik.';
  @override
  String get nieuweTelefoonBackup =>
      'Az automatikus biztonsági mentés ki van kapcsolva ezen a telefonon.';


  // Batch l10n (honderd perspectieven, Nov 2026): P002-2, P007-1,
  // P007-3, P029-3.
  @override
  String proefEenRegelZon(int dagen) =>
      "$dagen napig minden elérhető. Utána a mai legnaposabb időszak ingyenes marad; a többiért egyszer fizetsz, ha szeretnéd.";
  @override
  String get welkomAuto =>
      "Ugyanez működik az elektromos autóddal is.";
  @override
  String get boilerKlokSeizoenDal =>
      "Bojler: ezekben a hetekben túl kevés a napsütés. Hagyd az olcsó óráidban fűteni.";
  @override
  String get boilerKlokSeizoenEenPrijs =>
      "Bojler: ezekben a hetekben túl kevés a napsütés. Az időpont nem változtat a számládon.";
  @override
  String get boilerVoetDal =>
      "Télen kevés a meleg víz? Állíts be egy második blokkot az olcsó óráidra. Ne állítsd a bojlert 60 °C alá.";
  @override
  String get boilerVoetEenPrijs =>
      "Télen kevés a meleg víz? Állíts be egy második blokkot. Ne állítsd a bojlert 60 °C alá.";
  @override
  String get anderBalkonVraag =>
      "Másik erkély is?";
  @override
  String get anderBalkonJa =>
      "Igen, másik hely";
  @override
  String anderDakUitleg(String name, {required bool balkon}) => balkon
      ? "Az új helyed: $name. Az erkélyes napelemed most máshogy áll? Ekkor az app törli az árnyékot, az inverter teljesítményét és a tavalyi termelést. Az is törlődik, amit az app az erkélyes napelemedről tanult. A naplód és a megtakarításod megmarad."
      : "Az új helyed: $name. Másik tető vagy más panelek? Ekkor az app törli az árnyékot, az inverter teljesítményét és a tavalyi termelést. Az is törlődik, amit az app a paneleidről tanult. A naplód és a megtakarításod megmarad.";

  // Batch data (honderd perspectieven, 2026-11): the plug-in limit chip,
  // the backup on the unreadable screen and in "Alles wissen", the
  // accessibility statement, the new pairing code of a housemate.
  @override
  String stekkerOnderWatt(int watts) => '$watts\u00A0W alatt';
  @override
  String get onleesbaarBackupTekst => 'Van biztonsági mentésed? Akkor állítsd vissza.';
  @override
  String get onleesbaarBackupKnop => 'Mentés visszaállítása';
  @override
  String allesWissenBackupMap(String map) =>
      '${_azNevKop(map)} „$map” mappában lévő mentéseid ott maradnak. Te magad törölheted őket.';
  @override
  String get toegankelijkheid => 'Akadálymentesség';
  @override
  String huisVerhuisdDoor(String naam) =>
      '$naam új kódot készített. Kérd el az új kódot, és add meg lent.';
  @override
  String huisNieuweCodeKaart(String naam) => naam.isEmpty
      ? 'Valaki a háztartásodból új kódot készített. Kérd el az új kódot, és add meg.'
      : '$naam új kódot készített. Kérd el az új kódot, és add meg.';
  @override
  String get huisNieuweCodeTitel => 'Új összekapcsolási kód';
  @override
  String get huisCodeInvullen => 'Kód megadása';

  // Native batch (honderd perspectieven, 27 Nov 2026): the widget
  // card button that hides it for good (P047-2), and the Quick
  // Settings tile label in the app language (P048-0).
  @override
  String get nietMeerTonen => 'Ne mutasd többé';
  @override
  String get tegelLabel => 'Mikor indítsam?';

  // Group "machine" (N1 kMachineScreen, N6 kStartCountdown).
  @override
  String get bijDeMachine => 'A gépnél';
  @override
  String lopendAanRond(String naam, String aan, String klaar) =>
      "$naam: $aan körül indul, $klaar körül kész";

  // Group "seizoen" (internal notes §2, E5 and N12
  // with the month part of N2): the day or month set against an
  // ordinary one of the time of year (core/season_normal.dart).
  @override
  String get seizoenGoedeDag =>
      'Ehhez az évszakhoz képest ez jó nap.';
  @override
  String get maandZonMinder =>
      'Kevesebb napsütés volt, mint ebben az évszakban szokásos. Ez az időjárás miatt volt, nem miattad.';
  @override
  String get maandZonMeer =>
      'Több napsütés volt, mint ebben az évszakban szokásos.';
  @override
  String get maandZonGewoon =>
      'Nagyjából annyi napsütés volt, mint ebben az évszakban szokásos.';

  // moment group (N3, E2, E1; internal notes §2).
  @override
  String tijdWeinigUit(String van, String tot) =>
      "Az időpont alig számít: indítás $van és $tot között";
  @override
  String tijdWeinigUitVoor(String apparaat, String van, String tot) =>
      "$apparaat – az időpont alig számít: indítás $van és $tot között";
  @override
  String get heelGoedMoment => "Nagyon jó időpont";
  @override
  String get goedMoment => "Jó időpont";
  @override
  String get prijsVastZonSchatting =>
      "A holnapi árak már biztosak. Hogy mennyi nap lesz, az még csak becslés.";

  // vertrouwen1 N5 (kBackupReadBack): the backup read back and checked.
  @override
  String backupNagekeken(String datum) =>
      'Utolsó mentés: ${datumEind(datum)} Ellenőrizve: a fájl olvasható.';
  @override
  String get backupNietLeesbaar =>
      'Az új mentést nem sikerült rendesen visszaolvasni. A korábbi mentéseid megmaradnak. Az app később újra próbálja.';
  @override
  String verhuisInhoud(int beurten) =>
      'Bejegyzések a fájl naplójában: $beurten.';

  // vertrouwen1 N4 (kNotificationChecklist): every check on one screen.
  @override
  String get checkAllesKop =>
      'Minden, amit az app ellenőrzött';
  @override
  String checkWeerbericht(String? tijd) => tijd == null
      ? 'Még nincs letöltött időjárás-előrejelzés.'
      : 'Időjárás-előrejelzés utoljára letöltve: $tijd';

  // Group "advies" (N7, N10; internal notes §2).
  @override
  String get aannameChipsKop =>
      'Az app feltételezi:';
  @override
  String aannameChipHoek(int hoek) =>
      'dőlés $hoek°';
  @override
  String aannameChipWatt(String watt) =>
      '$watt panelenként';
  @override
  String get aannameChipsKlopt =>
      'Így van';
  @override
  String get aannameChipsHint =>
      'Koppints, hogy a Beállításokban módosítsd.';
  @override
  String get snelVragen =>
      'Most vagy később?';
  @override
  String get snelVragenUitleg =>
      'Mennyi napenergiát kapsz, ha máskor indítasz.';
  @override
  String snelGepland(String tijd, int pct) =>
      'Tervezett indítás: $tijd. Akkor az áram ${approxPercent(pct)}-a a saját napenergiádból jön.';
  @override
  String snelNu(int pct) =>
      'Most indítasz? Akkor ez ${approxPercent(pct)}.';
  @override
  String snelUiterlijk(String tijd) =>
      'Inkább később? Legkésőbbi indítás: $tijd. Az majdnem ugyanolyan jó.';
  @override
  String snelBinnen(String duur, String tijd, int pct) =>
      'Legkésőbb $duur múlva indítanod kell? Legjobb indítás: $tijd. Így ${approxPercent(pct)} a saját napenergiádból jön.';

  // wijziging (N8, kAdviceShiftLine): a new forecast moved today's start.
  @override
  String adviesVerschoven(String nu, String was) =>
      'Új előrejelzés: az indítás most $nu (előtte $was)';

  // Group taal (N13, kEclipseLine): the solar eclipse on Today.
  @override
  String zonsverduisteringRegel(String venster, int procent) =>
      "Napfogyatkozás $venster: itt a Hold a Nap legfeljebb nagyjából ${percent(procent)}-át takarja el. A paneleid ekkor kevesebb áramot adnak.";

  // Group "prijs" (prijs1, 27 Nov 2026): E3 own window for today, E4
  // margin at the edge of the cheap hours, E8 new price from a date.
  @override
  String get specialMenu =>
      'Különleges órák ma';
  @override
  String get specialTitel =>
      'Különleges órák, csak ma';
  @override
  String get specialUitleg =>
      'Üzent az áramszolgáltatód vagy a hálózati elosztó a mai napról? Írd be ide az órákat. Az app ma ezek köré tervez. Holnapra eltűnnek.';
  @override
  String get specialLieverNiet =>
      'Akkor inkább ne használj áramot';
  @override
  String get specialJuist =>
      'Épp akkor használj áramot (ingyenes vagy nagyon olcsó)';
  @override
  String get specialVan =>
      'Hány órától?';
  @override
  String get specialTot =>
      'Hány óráig?';
  @override
  String get specialFout =>
      'A befejezésnek a kezdés után kell lennie.';
  @override
  String specialWaarom(bool avoid, String from, String to) => avoid
      ? 'Azt jelezted, hogy ma $from és $to között inkább nem használnál áramot. Az app ekkorra nem tervez semmit.'
      : 'Azt adtad meg, hogy ma $from és $to között ingyenes vagy nagyon olcsó az áram. Az app ezeket az órákat választja, ha lehet.';
  @override
  String get prijsVanafKnop =>
      'Új ár egy naptól';
  @override
  String get prijsVanafUitleg =>
      'Például új szerződés január 1-jétől. A nap lehet a múltban is. Addig a napig az app a mostani áraddal számol, utána az újjal. Amit a korábbi években megtakarítottál, az továbbra is a régi áron számít. Amit abban az évben, még a váltás napja előtt takarítottál meg, az is az új áron számít.';
  @override
  String get prijsVanafDag =>
      'Ettől a naptól';
  @override
  String prijsVanafRegel(String datum, String bedragen) =>
      '$datum napjától: $bedragen';
  @override
  String margeRand(int min) =>
      'Az app $min percre marad az olcsó órák elejétől és végétől, ha a program így is belefér. A mérőd órája kicsit eltérhet. Ez a $min perc az app saját választása.';
  @override
  String margeRandPastNiet(int min) =>
      'Ha $min percet hagyunk az olcsó órák elejétől vagy végétől, ez a program nem fér bele. Ezért van közel a széléhez. Tartsd tehát pontosan ezt az időpontot.';

  // schaduw (werklijst-later-2026-11 §2 and §6, MG; E14): the seasonal
  // shade's explanation, the inverter's feed-in limit and the battery's
  // charging sentence.
  @override
  String get schaduwUitlegSeizoen =>
      "Áll egy fa vagy egy ház a nap előtt? Válaszd ki, hány óráig vagy hány órától vannak árnyékban a paneleid. Ezekben az órákban az app csak az égbolt fényével számol, magával a nappal nem. Az app megjegyzi a napot, amikor ezt választod. Más hónapokban máshol áll a nap; ilyenkor az app maga számolja át az időt. Egy fa, amely elhullatja a leveleit, nem követi ezt.";
  @override
  String get terugleverGrens =>
      "Az invertered legfeljebb ennyit táplálhat vissza";
  @override
  String get terugleverGrensUitleg =>
      "Üres = nincs korlát. A hálózati elosztód vagy a telepítőd tudja. Az app csak az akkud töltési idejéhez használja.";
  @override
  String accuLaadPas(String tijd) =>
      "Ma csak $tijd körül indítsd el az akkud töltését. Így még lesz benne hely, amikor több napenergiád van, mint amennyit visszatáplálhatsz. Nem minden akkuappban lehet kezdési időt beállítani.";
  @override
  String accuLaadPasMorgen(String tijd) =>
      "Holnap csak $tijd körül indítsd el az akkud töltését. Így még lesz benne hely, amikor több napenergiád van, mint amennyit visszatáplálhatsz. Nem minden akkuappban lehet kezdési időt beállítani.";
  @override
  String accuLaadPasWinst(String kwh, String watt) =>
      "Ha a nap a vártnak megfelelően süt, így nagyjából $kwh\u00A0kWh napenergiát tartasz meg, ami különben elveszne a $watt\u00A0W-os betáplálási korlátod felett.";

  // fixer 96 (review 245): the camera permission is off on the scan
  // screen; the phone has a camera.
  @override
  String get huisCameraUit =>
      "A SunMoment még nem használhatja a kamerát. Engedélyezd a kamerát a telefon beállításaiban. Vagy illeszd be vagy írd be a kódot.";
  // fixer 18 (kritisch-270 r50, r53, r54): grid fee per kWh,
  // Energinet's tariffs, Norgespris, equal band prices.
  @override
  String get allInNetzentgelt =>
      "Németországban és Luxemburgban kWh-nként hálózati díjat is fizetsz (Netzentgelt). Ez rajta van a számládon. Add hozzá ehhez: „$allInBelasting”.";
  @override
  String get allInEnerginet =>
      "Az Energinet hálózati és rendszerdíját az app nem adja hozzá. Ezek külön szerepelnek a számládon. Add hozzá őket ehhez: „$allInBelasting”.";
  @override
  String get contractNorgespris =>
      "Van Norgespris nevű díjcsomagod? Akkor válaszd ezt: „$contractEen”. Ennél a csomagnál az áram ára minden órában ugyanaz.";
  @override
  String get tariefPrijzenGelijk =>
      "Az áraid egyformák. Akkor az időpont nem számít a számládon. Inkább válaszd ezt: „$contractEen”.";
  @override
  String get blokGelijk =>
      'A kezdet és a vég ugyanaz. Válassz másik befejezési időt.';
  @override
  String get alNetUrenAlEr =>
      "Ezek az órák már szerepelnek a listában.";
  @override
  String alNetUrenAfgerond(String uren) =>
      "Egész negyedórákra kerekítve: $uren.";
  @override
  String get blokHalf =>
      'Válassz kezdő és záró időpontot is. Különben ez a sáv nem számít.';
  @override
  String get prijsAndereOok =>
      'Add meg a másik árat is.';
  @override
  String contractLiepKop(String datum) =>
      "A szerződésed eddig tartott: ${datumEind(datum)} Még jók a kedvezményes óráid és az árad?";
  // end fixer 18
  // fixer 20 (r50): the outcome while the average is the app's own
  // estimate from today's (and tomorrow's) hourly prices, not the bill.
  @override
  String vergelijkUurGoedkoperSchatting(String verschil) =>
      "Az órás árakkal, amelyeket az app most ismer, kWh-nként kb. $verschil összeggel kevesebbet fizetnél, mint ezzel a fix árral. Egy-két nap keveset mond egy egész évről.";
  @override
  String vergelijkVastGoedkoperSchatting(String verschil) =>
      "Az órás árakkal, amelyeket az app most ismer, ez a fix ár kWh-nként kb. $verschil összeggel alacsonyabb lenne. Egy-két nap keveset mond egy egész évről.";
  // fixer 22: the later line for a timer that counts to the end, the
  // evening clock time with the timer not known, feed-in costs in the
  // new-price sheet.
  @override
  String get meldingLaterApp =>
      'Később állítod be? Az appban akkor a megfelelő beállítást látod.';
  @override
  String get gisterenAlGezet => 'Már tegnap este beállítottad az időzítőt? Hagyd úgy.';

  @override
  String meldingLaterKlaar(String tijd) =>
      'Később állítod be? Válaszd azt a beállítást, amellyel $tijd körül kész lesz.';
  @override
  String avondLaatRond(String name, String tijd) =>
      '$name: indítsd holnap $tijd körül.';
  @override
  String get prijsVanafKosten =>
      'A visszatáplálási költség is változik? Azon a napon írd át magad.';
  // Fixer 32 (finding 76): the widget after "Klopt" on netting, as
  // Today's netting sentence says it (salderenZin): little, not "not".
  @override
  String get widgetTijdWeinigUit =>
      'Az időpont keveset változtat a számládon';
  // fixer 33 (r80): the widget's line when the heat pump took the sun.
  @override
  String get widgetWarmtepompZon =>
      'A hőszivattyúd maga használja el a napenergiát. A készülékeidnek túl kevés marad.';
  // fixer 76: the price map's spoken label with no such hours.
  @override
  String get stroomkaartGeen => "nincs";
  @override
  String stroomkaartGoedkoop(String tijden) => "Olcsó: $tijden";
  @override
  String get stroomkaartTikHint => "Koppints egy órára a részletekért.";
  // Fixer 5 (review r13): with hourly prices, tomorrow's cheap hours
  // stay free too (FreeCheapLine on the Morgen tab).
  @override
  String get koopGratisDalUur =>
      "Ingyenes marad: a mai olcsó órák, és amint megvannak az árak, a holnapiak is.";
  // Fixer 7 (r11): the "why" under "wait with your appliances" for a
  // home without a washing machine or dryer.
  @override
  String waaromWacht(String dag, String kwhDag, String kwhNu, String grens,
          {required bool isToday}) =>
      "$dag egy gépi menet ${approxKwh(kwhDag)} saját napenergiát kaphat, ${isToday ? 'ma' : 'holnap'} ${approxKwh(kwhNu)}-t. Az app csak akkor mondja, hogy „hagyd a gépeket”, ha egy későbbi nap legalább $grens\u00A0kWh-val többet ad.";
  @override
  String waaromWachtZonniger(String dag, String kwhDag, String kwhNu,
          {required bool isToday}) =>
      "$dag egy gépi menet ${approxKwh(kwhDag)} saját napenergiát kaphat, ${isToday ? 'ma' : 'holnap'} ${approxKwh(kwhNu)}-t. ${isToday ? 'Ma' : 'Holnap'} nincs jó napos időpont a készülékeidnek, azon a napon valószínűleg lesz.";
  // Fixer 10 (r29): what "Nee, zelfde panelen" clears after a move.
  @override
  String zelfdePanelenUitleg({required bool batterij}) =>
      "Ugyanazok a panelek? Ekkor az app törli az árnyékot és azt, amit a paneleidről tanult. A paneleid${batterij ? ' és az akkumulátorod' : ''} megmarad.";
  @override
  String get verhuisKoppelVraag =>
      "Veled jönnek a csatlakoztatott eszközök?";
  @override
  String verhuisKoppelUitleg(String namen, String plek) =>
      "Csatlakoztatva: $namen.\n\nHa magaddal viszed őket, tartsd meg a kapcsolatokat. Ott maradnak? Akkor az app abbahagyja az olvasásukat, és törli a kulcsaikat és jelszavaikat erről a telefonról. Csak egy részüket viszed? Most tartsd meg őket, a többit pedig válaszd le itt: „$plek”.";
  @override
  String get verhuisKoppelHoud => "Kapcsolatok megtartása";
  @override
  String get verhuisKoppelWeg => "Kapcsolatok törlése";
  @override
  String verhuisOokGewist(String namen) => 'Ez is törlődik: $namen.';
  @override
  String verhuisDakOokGewist(String ja, String namen) =>
      '„$ja” esetén ez is törlődik: $namen.';
  // Fixer 11 (reviews r31, r32, r36): a detail number outside its
  // range; what "Nee, zelfde panelen" clears; what a change of
  // country clears besides the roof.
  @override
  String detailBereik(String van, String tot, String eenheid) =>
      "Adj meg egy számot $van és $tot\u00A0$eenheid között.";
  @override
  String get verhuisPrijzenWeg =>
      "A saját áramáraid és a szerződésedről adott válaszaid is törlődnek.";

  // fixer 14 (r37): the timer reach is not longer than the programme.
  @override
  String get timerReiktTeKort =>
      "Ez az időzítő nem ér tovább, mint amennyi ideig a program tart. Ilyenkor az app megad egy időpontot, amikor magad kapcsolod be.";
  // Fixer 54 (r141, r144): the kept good backup by name, and a copy
  // on the phone itself is lost with the phone.
  @override
  String backupGoedBestand(String bestand) =>
      "Újra beállítottad az appot? Akkor válaszd ezt: „$bestand”. Ebben vannak a korábbi adataid.";
  @override
  String get backupTelefoonKwijt =>
      "Ezen a telefonon van a mappa? Akkor a másolat elvész, ha a telefon elveszik vagy elromlik. Ezért néha tedd a fájlt máshová is.";
  // Fixer 55 (reviews 137, 142): the copy kept before a file is read
  // in, and "Nu een back-up maken" saying it worked.
  @override
  String get verhuisKopieEerst =>
      "Az app előbb elmenti a mostani adataid másolatát a biztonsági mentés mappájába. A másolat nevében ez áll: „voor-overzetten”.";
  @override
  String get verhuisKopieMislukt =>
      "A másolat nem sikerült. Semmi sem változott. Mégis átviszed az adatokat? Akkor előbb kapcsold ki az automatikus biztonsági mentést.";
  @override
  String get backupVoorOverzetten =>
      "Vissza egy fájl átvitele előtti állapotra? Akkor válaszd azt a fájlt, amelynek a nevében „voor-overzetten” áll.";
  @override
  String get backupGemaakt => "A biztonsági mentés elkészült.";
  // Fixer 58 (review 146): plug-be, from [watts] register, not a ban.
  @override
  String stekkerAanmeldenVanaf(int watts) =>
      "Digitális mérőd van, és a készleted kevesebb mint $watts wattot ad le? Akkor nem kell bejelentened. Minden más esetben jelentsd be a hálózati elosztónál.";
  // Fixer 59 (r147, r150, r152): plug-in rule lines without a firm
  // legal claim, the reporting duty in Belgium, and the Dutch off-peak
  // price check.
  @override
  String regelStekkerGeenGrens(int watts) =>
      "Hivatalos határt itt nem találtunk. Az app legfeljebb $watts wattos készletekkel számol.";
  @override
  String get regelStekkerMelden =>
      "Jelentsd be a készleted a hálózat üzemeltetőjénél.";
  @override
  String regelStekkerVlaanderen(int watts) =>
      "$watts watt alatt és digitális mérővel nem kell bejelentened a készletet. $watts watttól, vagy régi mérővel, jelentsd be a hálózat üzemeltetőjénél.";
  @override
  String get nlDalNietAltijdGoedkoper =>
      "Nézd meg azt is, hogy az olcsó órák tényleg olcsóbbak-e. Sok szolgáltatónál ugyanannyiba kerülnek.";
  // Fixer 62 (finding 156): the rules screen's title for a grid
  // charge on use above a reference power (Luxembourg).
  @override
  String get regelPiekReferentie =>
      "Hálózati díj a referencia-teljesítményed felett";

  // fixer 66 (review 169): why the grid company list opens by itself
  // after a move in Denmark.
  @override
  String get netbedrijfVerhuisd =>
      "Elköltöztél. Lehet, hogy most más a hálózati elosztód.";
  // Fixer 39: help under the car questions in Settings.
  @override
  String autoFaseUitleg({bool noordAmerika = false}) =>
      "Arról van szó, hogyan töltődik az autód, nem a ház bekötéséről. Nem tudod? Válaszd az 1 fázist.";
  @override
  String get ampUitleg =>
      "Ezt az appban vagy a töltőd adattábláján találod. Ha az autód kisebb árammal tölt, azt válaszd, amit az autó bír.";
  @override
  String autoGemeten(String kw) =>
      "A töltőd mérte: $kw\u00A0kW.";
  @override
  String get autoGemetenOvernemen =>
      "Átveszem";
  @override
  String get autoZelfUitleg =>
      "Az app ekkor nem ad töltési időket az autódhoz.";
  // Fixer 40 (r105, r101): the 1-phase current; the car's assumed phases and amps.
  @override
  String autoOp1FaseStroom(int amps) =>
      "Ekkor állítsd a töltőáramot $amps\u00A0A-re.";
  @override
  String autoAanname(int amps, String where, {bool phases = true}) => phases
      ? "Az app egyelőre 1 fázissal és $amps\u00A0A töltőárammal számol. 3 fázisod vagy más áramod van? Akkor módosítsd itt: $where."
      : "Az app egyelőre 1 fázissal és $amps\u00A0A töltőárammal számol. Más árammal töltesz? Módosítsd itt: $where.";
  // fixer 42 (review r110/r116): the fridge's energy label gives kWh
  // per year, not Wh per day; the estimate dialog asks for that.
  @override
  String get ogKoelkastJaar =>
      'Hűtő: kWh évente (az energiacímkén)';
  // Fixer 43 (off-grid review r110-r117): the Ah check at all three
  // voltages, the travelling hint, the daily use in the setup and the
  // off-grid lines of "Waar rekent de app mee?".
  @override
  String ogBatterijCheckAlle(
      String ah, String kwh12, String kwh24, String kwh48) =>
      "Biztos? Az akkumulátoron gyakran Ah szerepel. $ah\u00A0Ah 12\u00A0V-on ${withKwh(kwh12)}, 24\u00A0V-on ${withKwh(kwh24)}, 48\u00A0V-on ${withKwh(kwh48)}.";
  @override
  String get ogOnderweg =>
      "Úton vagy? Akkor a $instellingen → $grpPlaatsPanelen → $grpPlaats részben válaszd ki, hol vagy most. Nézd meg azt is, hogy a paneleid iránya még jó-e.";
  @override
  String ogPerDag(String kwh) =>
      "${withKwh(kwh)} naponta";
  @override
  String aannameOgVerbruik(String kwh) =>
      "Állandó fogyasztás naponta, nagy gépek nélkül: ${withKwh(kwh)}.";
  @override
  String aannameOgReserve(int pct) =>
      "Ha az akkud a használható rész ${percent(pct)} alá esik, az app azt jelzi, hogy aznap szűkös az áram. Ez a tartalékod arra az esetre, ha az időjárás-előrejelzés téved.";
  @override
  String get aannameOgStart =>
      "Nem tudja az app, mennyire tele van az akkud? Akkor úgy számol, mintha a használható rész félig tele lenne.";
  @override
  String aannameOgWeg(String kwh) =>
      "Távol vagy? Akkor az app naponta ${withKwh(kwh)} fogyasztással számol. Ha nem írsz be semmit, ez az állandó fogyasztásod negyede.";
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  @override
  String get vergelijkGoedkoopHoger =>
      "Az olcsó órákban magasabb az ár, mint a drága órákban. Ez így helyes?";
  // end fixer 45
  // fixer 45 (r123): cheap-hours price above the dear-hours price.
  // end fixer 45
  // Fixer 47 (review 122): a tip counts once „Doe ik” is tapped.
  @override
  String somTipDoeIk(String doeIk) =>
      'Egy tipp akkor számít, amikor a „$doeIk” gombra koppintasz.';

  // fixer 50 (r131): no new trial is promised once one has started.
  @override
  String get gratisVoorJouUurGeen =>
      "Nincsenek napelemeid, és az app nem tudja mutatni az órás áraidat. Amíg ez így van, az appban minden ingyenes marad.";
  @override
  String get gratisVoorJouProefAl =>
      "Nincsenek napelemeid, és egész nap ugyanazt az árat fizeted. Így nincs mit feloldanod: az appban minden ingyenes marad. Ha napelem, olcsó órák vagy órás árak kerülnek be, nem indul új ingyenes próbaidőszak. A korábbi próbaidőszakod marad érvényben.";

  // Cluster delta (29 Nov 2026): A-11 H4, a picked file larger than the
  // limit says so.
  @override
  String get verhuisFoutTeGroot =>
      "Ez a fájl túl nagy. Egy SunMoment-fájl sokkal kisebb. Válaszd a régi telefonon készített fájlt.";
  // Cluster theta (29 Nov 2026): A-44 T2, the sources of the places,
  // the appliance curves and the solar year in the own language.
  @override
  String get bronnenData =>
      'Települések: GeoNames (CC BY 4.0). Készülékek áramfelvételének lefutása: REFIT, University of Strathclyde (CC BY 4.0). Napév településenként: PVGIS, © Európai Unió. Az app feldolgozta ezeket az adatokat.';
  // Cluster gamma (29 Nov 2026): planner and battery (A-12, A-14, A-15,
  // A-17, A-20).
  @override
  String get terugleverGrensUitlegPlan =>
      "Üres = nincs korlát. A hálózati elosztód vagy a telepítőd tudja. Az app ilyenkor a nagy fogyasztókat inkább azokra az órákra teszi, amikor a paneleid ennél többet adnának a hálózatba.";
  @override
  String get eigenGrens =>
      "A csatlakozásod legnagyobb teljesítménye";
  @override
  String get eigenGrensUitleg =>
      "Üres = nincs korlát. Például a főbiztosítékod vagy a szerződésedben lévő teljesítmény. Az app figyelmeztet, ha a terved összesen a korlát fölé ér. Ilyenkor csak az autó kap más időpontot vagy kisebb töltőáramot, a többi marad. kW-ban: 3 × 25\u00A0A kb. 17 kW, 1 × 40\u00A0A kb. 9 kW.";
  @override
  String get eigenGrensIt =>
      "Olaszországban a legtöbb otthon 3\u00A0kW-os; a mérő legalább 10%-kal többet enged, kb. 3,3\u00A0kW-ot.";
  @override
  String eigenGrensNotitie(String kw) =>
      "Egymás után, nem egyszerre: így könnyebb a $kw határod alatt maradni.";
  @override
  String eigenGrensBoven(String tijd, String kw, String grens) =>
      "$tijd körül a terved összesen kb. $kw teljesítményt vesz fel. Ez több, mint a $grens korlátod. Egy készüléket indíts később.";
  @override
  String eigenGrensTegelijk(String lijst) =>
      "Egyszerre: $lijst. Az app hozzáadja a ház többi fogyasztásának becslését is.";
  @override
  String get eigenGrensDeAuto => "az autó";
  @override
  String get eigenGrensDeBoiler => "a bojler";
  @override
  String eigenGrensAuto(String pad) =>
      "Akkor tölt az autó? Válassz kisebb töltőáramot ($pad), vagy tölts később.";
  @override
  String get klaarVoor =>
      "Legkésőbb ekkor kész";
  @override
  String get klaarVoorUitleg =>
      "Időben kész kell lennie? Akkor az app azt a legjobb időpontot választja, amely előtte véget ér.";
  @override
  String get klaarVoorGeen =>
      "Nincs megadott idő";
  @override
  String klaarVoorKost(String naam, String tijd, String kwh) =>
      "$naam legkésőbb $tijd-kor kész: kb. $kwh kevesebb saját napenergia, mint a legjobb időpontban.";
  @override
  String klaarVoorPastNiet(String naam, String tijd) =>
      "$naam legkésőbb $tijd-kor kész: ma ehhez nincs elég napsütés.";
  @override
  String accuNetLaden(String van, String tot, String lo, String hi) =>
      "Holnap a nap nem tölti fel az akkudat. Szeretnéd ma éjjel az olcsó órákban tölteni ($van–$tot)? Akkor kb. $lo–$hi\u00A0kWh elég. Csak becslés: az app nincs összekötve az akkuddal, nem ismeri a valódi töltöttséget, és semmit sem vezérel.";
  @override
  String get accuNetDynamisch =>
      "Óránként változó árak mellett az app nem ad tanácsot az akku éjszakai hálózati töltéséről: ehhez rögzített olcsó órák kellenek.";
  @override
  String get accuNetNiet =>
      "Holnap a nap feltölti az akkudat. Ma éjjel nem kell a hálózatról tölteni. Csak becslés: az app nincs összekötve az akkuddal, nem ismeri a valódi töltöttséget, és semmit sem vezérel.";
  @override
  String accuNetLadenGemeten(String van, String tot, String lo, String hi) =>
      "Holnap a nap nem tölti fel az akkudat. Szeretnéd ma éjjel az olcsó órákban tölteni ($van–$tot)? Akkor kb. $lo–$hi\u00A0kWh elég. Becslés az összekötött akkud mostani töltöttsége alapján. Az app semmit sem vezérel.";
  @override
  String get accuNetNietGemeten =>
      "Holnap a nap feltölti az akkudat. Ma éjjel nem kell a hálózatról tölteni. Becslés az összekötött akkud mostani töltöttsége alapján. Az app semmit sem vezérel.";
  @override
  String get accuZonderPanelen =>
      "Napelemek nélkül az akkumulátorod csak a hálózatról töltődik.";
  @override
  String accuNetPct(String lo, String hi) =>
      "Ez nagyjából az akkumulátorod $lo–$hi%-a.";
  @override
  String get accuNetPiek =>
      "Lassan tölts, ezekre az órákra elosztva, ne teljes teljesítménnyel: így a töltés nem okoz új havi csúcsot.";
  @override
  String get accuNetGrens =>
      "Lassan tölts, ezekre az órákra elosztva, ne teljes teljesítménnyel: így az otthonod az autóval és más készülékekkel együtt könnyebben a saját határod alatt marad.";
  @override
  String get vergelijkMetPanelen =>
      "Napelemekkel ez a számítás csak a hálózatból vett áramra vonatkozik.";
  // Cluster kappa (29 Nov 2026): rule-book follow-ups (Kerala per time
  // block, Southern Nevada daily peaks).
  @override
  String get salderenPerTijdvak =>
      "Itt idősávonként számolják el az áramot: a nappal betáplált napenergia általában kevesebbet ér, ha este használsz áramot. A nappali saját felhasználás tehát megéri.";
  @override
  String get regelPiekPerDag =>
      "A hálózati díjad egy része minden nap legnagyobb fogyasztású negyedórájától függ. Ezeket a napi csúcsokat a teljes számlán összeadják. Sok nagy készülék egyszerre drágábbá teszi.";
  @override
  String get regelPiekAfschakelen =>
      "Van egy szerződött teljesítményed. Ha egyszerre többet használsz, a mérő lekapcsolja az áramot, és vissza kell kapcsolnod. Sok nagy készülék egyszerre lekapcsolhatja.";
  @override
  String get piekNotitieAfschakelen =>
      "Egymás után, nem egyszerre: így a szerződött teljesítmény alatt maradsz, és a mérő nem kapcsolja le az áramot.";

  // Cluster epsilon (29 Nov 2026): Today and Settings features
  // (A-25: E19, V15, N16, E20).
  @override
  String get contractTot =>
      "Szerződés lejárata";
  @override
  String get contractTotUitleg =>
      "Beírod a lejárat napját? Akkor nagyjából hat héttel előtte kapsz egyetlen nyugodt kártyát, hogy átnézd a szerződésed.";
  @override
  String get nietIngevuld =>
      "Nincs kitöltve";
  @override
  String contractEindeKop(String datum) =>
      "A szerződésed eddig tart: ${datumEind(datum)} Jó alkalom, hogy nyugodtan átnézd:";
  @override
  String get contractKijkUren =>
      "vannak-e benne olcsóbb órák, és melyek";
  @override
  String get contractKijkTerug =>
      "mennyibe kerül vagy mennyit hoz a betáplált áram";
  @override
  String get contractKijkSoort =>
      "fix ár vagy óránkénti ár";
  // Round C2 (B1, 7 Dec 2026): the export part of the contract check.
  @override
  String get contractKijkTerugOpen =>
      "Betáplálás összehasonlítása";
  @override
  String get terugVergelijkUitleg =>
      "Mennyit hozna a betáplálás egy másik ajánlattal? Írd be egy általad talált ajánlat összegeit.";
  @override
  String terugVergelijkJouw(String vergoeding) =>
      "A betáplálási díjad most: $vergoeding\u00A0kWh-nként.";
  @override
  String terugVergelijkJouwKosten(String kosten) =>
      "A visszatáplálási költséged most: $kosten\u00A0kWh-nként.";
  @override
  String get terugVergelijkJouwVast =>
      "A visszatáplálási költséged évente (fix összeg vagy sáv)";
  @override
  String get terugVergelijkVergoeding =>
      "Az ajánlat betáplálási díja kWh-nként";
  @override
  String get terugVergelijkKosten =>
      "Az ajánlat visszatáplálási költsége kWh-nként (ha nincs, hagyd üresen)";
  @override
  String get terugVergelijkVast =>
      "Az ajánlat visszatáplálási költsége évente, fix összeg vagy sáv (ha nincs, hagyd üresen)";
  @override
  String terugVergelijkAnder(String kwh, String bedrag) =>
      "Ha annyit táplálsz be, mint tavaly (${withKwh(kwh)}), ez az ajánlat évente ${approx(bedrag)} összeggel többet hoz. Ez becslés.";
  @override
  String terugVergelijkEigen(String kwh, String bedrag) =>
      "Ha annyit táplálsz be, mint tavaly (${withKwh(kwh)}), a saját szerződésed évente ${approx(bedrag)} összeggel többet hoz. Ez becslés.";
  @override
  String get terugVergelijkNodig =>
      "Írd be az ajánlat betáplálási díját és a tavaly betáplált kWh-t. Utána az app összehasonlítja.";
  @override
  String get terugVergelijkEigenNodig =>
      "Először írd be a saját betáplálási díjadat. Utána az app össze tudja hasonlítani.";
  @override
  String get terugVergelijkGrens =>
      "Így számolunk: a tavalyi kWh szorozva a betáplálási díj és a kWh-nkénti költség különbségével, mínusz az éves költség. Más költségek és kedvezmények nincsenek benne.";
  @override
  String get terugVergelijkUurprijs =>
      "A betáplált áramért órás árat kapsz. Ezért az app nem tudja összevetni a betáplálást egy fix díjjal.";
  @override
  String get slimStekkerKopieer =>
      "Időpontok másolása okoskonnektorhoz";
  @override
  String get slimStekkerUitleg =>
      "Egyszerű szöveg a konnektor vagy az autó appjához. Semmi nem kapcsolódik és semmi nem megy el.";
  @override
  String slimStekkerAuto(String venster) =>
      "Autótöltés: $venster";
  @override
  String get slimStekkerGekopieerd =>
      "Másolva. Illeszd be a konnektor vagy az autó appjába.";
  @override
  String get machineNotitie =>
      "Megjegyzés a gépnél";
  @override
  String get machineNotitieUitleg =>
      "Egy sor, amit a gépnél látsz, például: az Eco 40 programot kell választani.";
  @override
  String get systeemTitel =>
      "A rendszered";
  @override
  String get systeemUitleg =>
      "Későbbre: ki szerelte fel, és meddig tart a garancia. Minden maradhat üresen. Bekerül a biztonsági mentésedbe.";
  @override
  String get systeemInstallateur =>
      "Telepítő";
  @override
  String get systeemGeplaatst =>
      "Felszerelve";
  @override
  String get systeemGarantie =>
      "Garancia eddig";

  // Cluster l10n-instellingen (29 Nov 2026): A-38/A-39 l10n and ui/settings.
  @override
  String accuStandOp(int pct, String moment) =>
      "Töltöttség: ${percent(pct)} ($moment). Az app innen számol.";
  @override
  String get boilerOpwarmUren =>
      'Felfűtési idő (hidegről)';

  // Cluster A-33 MeteoSwiss (30 Nov 2026): weer/icon_ch.py, kMeteoSwissWeather.
  @override
  String get meteoSwissBron =>
      "Forrás: MeteoSwiss (ICON-CH), CC BY 4.0, módosítva";
  // Open findings (30 Nov 2026): honderd perspectieven, verwerking-stap4.
  @override
  String ogGeneratorNietNodig({required bool isToday}) =>
      "Aggregátor: ${isToday ? 'ma' : 'holnap'} nem kell. A nap így is feltölti az akkut.";
  @override
  String ogWeerVoor(String plaats) =>
      "Az időjárás erre a helyre szól: $plaats. Máshol vagy? Válaszd ki a helyet ($instellingen → $grpPlaatsPanelen → $grpPlaats).";
  @override
  String panelenMeerDan(int max, String pad) =>
      "Több mint $max? Válassz $max darabot. A többit második tetőfelületként adod meg itt: $pad.";
  @override
  String get aannamePanelenGeschat =>
      "A panelek száma becslés: a beállításkor még nem tudtad.";
  @override
  String get accuStandHuisUitleg =>
      "Nézd meg az akkumulátor vagy az inverter appjában. Írd be az ott látható százalékot.";
  @override
  String get allInZonderNettarief =>
      "Ehhez jön még a hálózati elosztód rendszerhasználati díja. Az app ezt is beszámítja.";
  @override
  String frAchtUren(String duur) =>
      "Franciaországban egy kedvezményes órás mérőnek napi 8 olcsó órája van. Te ennyit adtál meg: $duur. Hiányzik egy sáv, például délután?";
  @override
  String totaalBeurten(int runs) =>
      '$runs× saját napenergiával';
  @override
  String get hetHelePlan =>
      "A teljes terv";
  @override
  String get gebruiktAanname =>
      "Ez egy szokásos futás: az app ezzel a fogyasztással számol.";
  @override
  String aannameProgramma(String naam, String duur) =>
      "$naam: az app szerint egy program $duur.";
  @override
  String get timerAndersKop =>
      "Nem egészen illik?";
  @override
  String timerAndersUitleg(String geen) =>
      "A géped csak indulási időpontot tud, például indítás 10:00-kor? Akkor válaszd ezt: „$geen”, és állítsd be magad az időt. Az app ekkor csak olyan napokra tervez, amikor valaki otthon van. Nem lehet olyan rövidre állítani az időzítőt, mint amit az app mond? Akkor kapcsold be a gépet abban a pillanatban.";
  @override
  String accuStekkerNietVol(String kwh) =>
      "A konnektoros akkud nem telik meg: a napenergiád ${approxKwh(kwh)}-t tölt bele. Amit napközben indítasz, az közvetlenül a panelekről megy.";
  @override
  String kaartSluitenVan(String titel) =>
      "Bezárás: $titel";
  @override
  String geteldAls(String bedrag) =>
      "Így számolva: $bedrag\u00A0kWh-nként.";
  @override
  String get ogGeneratorOok =>
      "Parti áramról vagy menet közben töltesz? Akkor ezeket az órákat és kW-ot írd be ide.";
  @override
  String get ecoDuurtLanger =>
      "Viszont tovább tart.";

  // Cluster tester readyBy (30 Nov 2026): A-15 (kReadyBy) on the price.
  @override
  String klaarVoorPrijsDuurder(String naam, String tijd) =>
      "$naam legkésőbb $tijd-kor kész: ez drágább, mint a legolcsóbb időpontban.";
  @override
  String klaarVoorPrijsPastNiet(String naam, String tijd) =>
      "$naam legkésőbb $tijd-kor kész: ez nem fér bele. E befejezési idő nélkül lenne időpont.";

  // Tester kHouses, round 2 (30 Nov 2026): a link of a removed house.
  @override
  String get huisKoppelingHuisWeg =>
      'Nincs frissítve: ennek az összekapcsolásnak a háza törölve lett, ezért az app már semmit sem oszt meg. Ha újra megosztanál, koppints erre: „$huisOntkoppelen”. Utána kérd el a kódot a háztartásod másik tagjától, és koppints erre: „$huisHebCode”.';
  @override
  String get uitnodigingUitleg =>
      'Küldd el ezt a kódot az új telefonra, vagy olvastasd be vele a QR-kódot. Az a telefon ezután egy számot mutat; koppints itt ugyanarra a számra. Csak ekkor lesz összekapcsolva.';
  @override
  String uitnodigingGeldigTot(String tijd) =>
      'Érvényes eddig: $tijd, egy telefonhoz.';
  @override
  String get uitnodigingGeldig =>
      'A kód egyszer működik, 10 percig.';
  @override
  String get uitnodigingMaken =>
      'Meghívó készítése…';
  @override
  String get uitnodigingGeenVerbinding =>
      'Nincs kapcsolat az összekapcsoló szerverrel. Próbáld újra.';
  @override
  String uitnodigingVerzoek(String naam) =>
      '$naam szeretne kapcsolódni. Milyen szám látható azon a telefonon?';
  @override
  String get uitnodigingVerzoekZonderNaam =>
      'Egy telefon szeretne kapcsolódni. Milyen szám látható azon a telefonon?';
  @override
  String get uitnodigingWeigerKnop =>
      'Nem ismerem, elutasítom';
  @override
  String get uitnodigingGeweigerd =>
      'Elutasítva. Semmi sem lett megosztva.';
  @override
  String get uitnodigingKlaar =>
      'Összekapcsolva. Mostantól megosztjátok a háztartás adatait.';
  @override
  String get uitnodigingMislukt =>
      'Az összekapcsolás nem sikerült. Semmi sem lett megosztva; készíts új kódot.';
  @override
  String get uitnodigingFoutGetal =>
      'A szám nem volt jó. Semmi sem lett megosztva; készíts új kódot.';
  @override
  String get uitnodigingTeVeel =>
      'Két telefon használta ezt a kódot. A biztonság kedvéért leállt; semmi sem lett megosztva.';
  @override
  String get uitnodigingVerlopen =>
      'Ez a kód lejárt. Semmi sem lett megosztva.';
  @override
  String get uitnodigingNieuw =>
      'Új kód készítése';
  @override
  String get uitnodigingGetalTitel =>
      'Koppints erre a számra a már összekapcsolt telefonon';
  @override
  String uitnodigingGetalUitleg(String getal) =>
      'Koppints ${_azNev(getal)} $getal számra a már összekapcsolt telefonon.';
  @override
  String get uitnodigingWachten =>
      'Várakozás a másik telefonra…';
  @override
  String uitnodigingWachtenOp(String naam) =>
      'Várakozás: $naam…';
  @override
  String get uitnodigingAfgelopen =>
      'Ez a kód már nem működik. Kérj újat.';
  @override
  String get hOntkoppeld =>
      'Leválasztva. Ez a telefon már semmit sem oszt meg.';
  @override
  String get hOntkoppeldLater =>
      'Leválasztva. A szerver frissül, amint újra van kapcsolat.';
  @override
  String get hTeVaakGeprobeerd =>
      'Az elmúlt órában túl sok összekapcsolási kísérlet volt erről a hálózatról. Próbáld újra egy óra múlva.';
  @override
  String hTeVaakOver(int m) =>
      'Az elmúlt órában túl sok összekapcsolási kísérlet volt erről a hálózatról. Próbáld újra $m perc múlva.';
  @override
  String get hScanGeenCode =>
      'Ez a QR-kód nem összekapcsolási kód. Tartsd a kamerát a másik telefon QR-kódja felé.';
  @override
  String get hNogSteedsOnleesbaar =>
      'Még mindig nem olvasható. Állítsd vissza a mentést, vagy állítsd be újra az appot.';
  // Back-up koppelsleutels (kBackupSecrets).
  @override
  String get backupSleutelsTitel =>
      "Az eszközkulcsok is jöjjenek (titkosítva)";
  @override
  String get backupSleutelsUitleg =>
      "Így az új telefonon nem kell újra csatlakoztatnod az eszközeidet. A kulcsok titkosítva kerülnek a fájlodba, egy jelmondattal, amit csak te ismersz.";
  @override
  String get backupSleutelsKies =>
      "Válassz jelmondatot";
  @override
  String get backupSleutelsWaarschuwing =>
      "Legalább 10 karaktert használj. E jelmondat nélkül nem tudod visszaállítani a kulcsokat. Ebben nem tudunk segíteni. Írd fel egy biztonságos helyre.";
  @override
  String get backupSleutelsVeld =>
      "Jelmondat";
  @override
  String get backupSleutelsNogEens =>
      "Jelmondat még egyszer";
  @override
  String get backupSleutelsTeKort =>
      "Legalább 10 karaktert használj.";
  @override
  String get backupSleutelsNietGelijk =>
      "A két jelmondat nem egyezik.";
  @override
  String get backupSleutelsAan =>
      "Bekapcsolás";
  @override
  String get backupSleutelsTerugVraag =>
      "Visszaállítod az eszközkulcsokat?";
  @override
  String get backupSleutelsTerugUitleg =>
      "Ebben a fájlban vannak az eszközkulcsaid, titkosítva. Írd be a jelmondatodat a visszaállításhoz. Kihagyod? Akkor újra csatlakoztatod az eszközeidet.";
  @override
  String get backupSleutelsFout =>
      "Ez a jelmondat nem jó. Próbáld újra.";
  @override
  String get backupSleutelsOverslaan =>
      "Kihagyás";
  @override
  String get backupSleutelsKlaar =>
      "Az eszközkulcsaid vissza vannak állítva.";
  @override
  String get backupSleutelsMislukt =>
      "A visszaállítás nem sikerült. Csatlakoztasd újra az eszközeidet.";
  @override
  String backupSleutelsOpnieuw(String namen) =>
      "Jelentkezz be újra ezekhez a kapcsolatokhoz: $namen.";
  @override
  String get huisCodeLabel =>
      'Összekapcsolási kód. Használd a Másolás vagy a Megosztás gombot.';
  @override
  String get backupSleutelsNietMee =>
      "Az eszközkulcsaid most nem kerülhettek bele a fájlba. Próbáld újra később.";
  @override
  String get backupMetSleutels =>
      "Az eszközkulcsaiddal, titkosítva.";
  @override
  String get backupZonderSleutels =>
      "Eszközkulcsok nélkül. Készíts új mentést.";
  @override
  String get backupSleutelsTeEenvoudig =>
      "Használj több különböző karaktert.";
  @override
  String get backupSleutelsToon =>
      "Jelmondat megjelenítése";
  @override
  String get backupSleutelsVerberg =>
      "Jelmondat elrejtése";
  @override
  String get backupSleutelsOokHier =>
      "Ezen a telefonon is jöjjenek";
  @override
  String backupSleutelsDatum(String datum) =>
      "A fájl dátuma: ${datumEind(datum)} Az akkori jelmondatodat használd.";
  @override
  String get backupSleutelsInloggen =>
      "Néhány kapcsolat ezután is kérheti, hogy jelentkezz be újra.";
  @override
  String get backupSleutelsUitMelding =>
      "Az új mentések már nem tartalmaznak eszközkulcsokat. A régebbi fájlok igen, titkosítva.";
  @override
  String get backupSleutelsVoorstel =>
      "Az alábbi mezőkben már ott egy erős jelmondat neked: öt véletlenszerű angol szó. Írd fel, vagy tárold a jelszókezelődben. Saját jelmondatot is beírhatsz.";
  @override
  String get backupSleutelsAndere =>
      "Másik jelmondat";
  @override
  String get backupSleutelsGekopieerd =>
      "Jelmondat kimásolva. Tárold biztonságos helyen.";
  @override
  String get backupSleutelsTeZwak =>
      "Ezt a jelmondatot túl könnyű kitalálni. Tedd hosszabbá egymáshoz nem illő szavakkal, vagy használd a javasoltat.";
  @override
  String onlineRegelsVerlopen(String datum) =>
      "A visszavont szabályok listája lejárt: $datum. Az app továbbra is használja, de újabbat nem tudott letölteni.";
  @override
  String get backupSleutelsOpnieuwTitel =>
      "Jelentkezz be újra";
  @override
  String get verhuisSleutelsInBestand =>
      "Ebben a fájlban vannak az eszközkulcsaid, titkosítva. Tartsd kéznél a jelmondatodat.";
  @override
  String get nieuweTelefoonSleutels =>
      "Eszközkulcsok visszaállítása";
  @override
  String get huisMetingenDelenAan =>
      "Méréseim megosztása a háztartással";
  @override
  String get uitnodigingGastMislukt =>
      "Ez a telefon nem tudta menteni az összekapcsolást. Kérj új kódot.";
  @override
  String get uitnodigingWachtOvername =>
      "Várakozás, hogy a másik telefon átvegye…";
  @override
  String get uitnodigingNietOvergenomen =>
      "A másik telefon nem vette át. Készíts új kódot.";
  @override
  String get uitnodigingGeenGetal =>
      "Nem látsz számot az új telefonon? Akkor koppints erre: „$uitnodigingWeigerKnop”.";
  @override
  String get uitnodigingBlijvenProberen =>
      "Nincs kapcsolat. Tovább próbálkozunk.";
  @override
  String get huisUitlegPrijs =>
      "Kapcsold össze az otthonod telefonjait. Így látod, mit indított el már valaki más. Minden titkosítva van; mi nem tudjuk elolvasni.";
  @override
  String get huisAlleenZonPrijs =>
      "A háztartás többi tagja látja, mit indítottál el ma vagy tegnap és mikor, a „$alGedaan” jelzést is. A megtakarításod csak a saját telefonodon számít. A „$vandaagNiet” csak a tiéd.";
  @override
  String get uitnodigingNieuweApp =>
      "Még nincs SunMoment a telefonodon? Telepítsd az appot, koppints az első képernyőn erre: „$alElders”, és illeszd be a kódot.";
  @override
  String get uitnodigingEerstApp =>
      "A másik telefonon még nincs SunMoment? Előbb telepítsd ott az appot. A kód csak 10 percig működik.";
  @override
  String iKwpSamen(String totaal, String wp) =>
      "Összesen kb. $totaal\u00A0kWp (panelenként $wp)";
  @override
  String get iOntkoppelenMislukt =>
      "A leválasztás nem sikerült. Próbáld újra.";
  @override
  String get iOostEnWest =>
      "Kelet és nyugat";
  @override
  String iRichtingGeschat(String richting) =>
      "Amíg nem tudod, az app a legnaposabb oldallal számol: $richting.";
  @override
  String get iKwpWeetIk =>
      "Tudom a teljes teljesítményt (kWp)";
  @override
  String get iKwpVeld =>
      "Teljes teljesítmény";
  @override
  String get iKwpUitleg =>
      "Az árajánlaton vagy az inverter appjában találod. Az app kiszámolja a panelek számát.";
  @override
  String get iKwpEenheid => 'kWp';
  @override
  String lGrijsBeste(String apparaat, String tijd) =>
      "$apparaat – ha muszáj, legjobb $tijd-kor";
  @override
  String get lVoorDeZon =>
      "A napos órák előtt, hogy a napsütés a szárítógépnek maradjon.";
  @override
  String get bwZonEnPrijs =>
      "A napsütés és az áramár alapján választva.";
  @override
  String get sJaarBedragFout =>
      "Adj meg egy évi összeget, vesszővel vagy ponttal.";
  @override
  String get sGetalGroterDanNul =>
      "Adj meg 0-nál nagyobb számot.";
  // Group Z (round 5): the evening use the user filled in, not the app's.
  @override
  String zAccuAannamesEigen(String avondKw, String nachtKw, String? warmtepompKw) =>
      "Napsütés nélkül a házad este $avondKw\u00A0kW-ot (a saját számod), éjjel $nachtKw\u00A0kW-ot (az app választotta) használ.${warmtepompKw == null ? '' : " A hőszivattyúd napnyugta után is beleszámít: körülbelül $warmtepompKw\u00A0kW."}";
  // Group Z (round 5): the home battery's own round trip.
  @override
  String zAccuRendementEigen(int pct) =>
      "Te adtad meg, hogy abból, ami bemegy, ${percent(pct)} jön vissza. Ezzel számol az app.";
  // Group AJ (round 7): the charts screen.
  @override
  String ajGrafiekSemBatterijOm(String tijd, String nu, String laag, String hoog) =>
      "Akkumulátor $nu az utolsó mérésnél ($tijd), legalacsonyabb $laag, legmagasabb $hoog.";
  // Group AJ (round 7): the charts screen.
  @override
  String get ajGrafiekAlleenOpenHuisgenoot =>
      "Mérve, amíg az app nyitva volt, itt vagy valamelyik háztartásbeli telefonján.";
  @override
  String akAanKlaarRond(String aan, String klaar) =>
      'Bekapcsolva: $aan · $klaar körül kész';
  @override
  String akAanKlaar(String aan) =>
      'Bekapcsolva: $aan · kész';
  @override
  String get akAllesKlaar =>
      'Minden kész.';
  // K9 (koppelen openbaar, step 5 of the advice).
  @override
  String get koppelOnafhankelijk =>
      "A SunMoment a Gala Apps független appja. A felsorolt gyártók nem készítették, nem tesztelték és nem hagyták jóvá az appot, és nem nyújtanak hozzá segítséget. A márkanevek a tulajdonosaiké, és csak azért szerepelnek itt, hogy megmondják, melyik eszközt olvashatod ki.";
  @override
  String get koppelAlleenEigen =>
      "Csak olyan eszközt csatlakoztass, amely a tiéd, vagy amelyet kezelhetsz. Ha a főbérlőé vagy valaki másé, előbb kérdezz. Soha ne kerülj meg jelszót vagy más védelmet.";
  @override
  String get koppelGevorderden =>
      "Haladóknak";
  @override
  String get koppelGevorderdenUitleg =>
      "Ezeket az eszközöket Modbuson vagy más, jelszó nélküli felületen olvassa ki az app. Ezt te vagy a telepítőd kapcsolja be. Előbb olvasd el a figyelmeztetést.";
  @override
  String get koppelOpenWaarschuwing =>
      "Olvasd el, mielőtt bekapcsolod ezt a felületet. Nincs jelszava. Amíg be van kapcsolva, az otthoni hálózatod bármely eszköze, egy vendégé vagy egy fertőzött eszköz is, kiolvashatja az eszközödet, és néha vezérelheti is. Ne nyiss a routereden portot ehhez az eszközhöz. Kapcsold ki újra a felületet, ha már nem használod a kapcsolatot: a leválasztás a SunMomentben ezt nem teszi meg. Bizonytalan vagy? Hagyd kikapcsolva; az app kapcsolat nélkül is működik.";
  @override
  String get koppelOpenUit =>
      "Kapcsold ki újra a felületet az eszközödön, ha már nem használod.";
  @override
  String get koppelNieuwLabel =>
      "A csatlakoztatás új, és még kevéssé tesztelt. A teszt azonnal megmutatja, működik-e nálad.";
  @override
  String get koppelNieuwUitleg =>
      "Ez a kapcsolat a gyártó dokumentációja alapján készült, de valódi eszközről szóló tesztjelentés még nem erősítette meg; az alábbi teszt azonnal megmutatja, működik-e nálad.";
  @override
  String get koppelGarantieAlgemeen =>
      "Az app csak mérési adatokat olvas, és nem küld beállítást az eszközödre. A garancia a gyártó ügye; kétség esetén nézd meg a garanciális feltételeidet.";
  @override
  String get koppelGarantieMaker =>
      "Az app csak olvas; kétség esetén nézd meg a garanciális feltételeidet.";
  @override
  String get koppelGarantieBosch =>
      "Az app egyszer létrehoz egy hozzáférési kulcsot az átjáródon, és más beállítást nem küld. A leválasztás nem törli ezt a kulcsot az átjáróról. Kétség esetén nézd meg a garanciális feltételeidet.";
  @override
  String get koppelGarantieKostal =>
      "A KOSTAL azt írja, hogy minden helytelen használat megszünteti a garanciát.";
  @override
  String get koppelGarantieAnker =>
      "Az Anker azt írja, hogy a helytelen használat érintheti a garanciát, vagy károsíthatja az eszközt.";
  @override
  String get koppelGarantieVictron =>
      "A Victron a Modbus TCP-t úgy adja, ahogy van, ingyen és garancia nélkül.";
  @override
  String get koppelGarantieFritz =>
      "Az AVM nem vállal garanciát erre a felületre, és előzetes értesítés nélkül megváltoztathatja.";
  @override
  String get koppelGarantieSunStrong =>
      "A SunStrong azt írja, hogy ezt a felületet saját felelősségedre használod, és a SunStrong nem vállal érte felelősséget.";
  @override
  String get koppelGarantieHomevolt =>
      "A Tibber azt írja, hogy az ilyen saját integrációkhoz nem garantál stabilitást, segítséget és kompatibilitást.";
  @override
  String get koppelGarantieOpenDtu =>
      "Az OpenDTU azt írja, hogy ezt a felületet saját felelősségedre használod, és hogy változhat.";
  @override
  String get vKoppelDruk =>
      "Az eszköz válaszol, de most nem ad adatokat. Lehet, hogy éppen indul. Próbáld újra egy perc múlva.";
  @override
  String vKoppelCloudDruk(String merk) =>
      "${_azNevKop(merk)} $merk szervere azt kéri, hogy az app várjon. Próbáld újra negyedóra múlva.";
  @override
  String vKoppelCloudStoring(String merk) =>
      "${_azNevKop(merk)} $merk szervere most hibát jelez. Ezzel te nem tudsz mit tenni. Próbáld újra később.";
  @override
  String get vKoppelKaartOnbekend =>
      "Az eszköz olyan választ ad, amelyet az app nem ismer. Koppints ide, hogy újra teszteld.";
  @override
  String get vKoppelEcoflowHoofd =>
      "Ez nem az EcoFlow rendszered főegysége. Írd be a főegység IP-címét.";
  @override
  String get vKoppelFritzGeenMeter =>
      "A FRITZ!Boxod válaszol, de most nem lát FRITZ!Smart Energy 250 eszközt. Be van kapcsolva, és regisztrálva van a FRITZ!Boxodon?";
  @override
  String get vKoppelGeenVerseMeting =>
      "Az eszköz válaszol, de most nincs friss mérése. Nézd meg az eszköz saját appjában, hogy mér-e még.";
  @override
  String vWaakhondTeller(int n, int van) =>
      "Beszámított napok: $n a szükséges $van napból.";
  @override
  String vWaakhondHoog(int pct) =>
      "A paneleid az app által várt termelés kb. ${percent(pct)}-át hozzák. Ez feltűnően sok. Jó a panelek száma és az egy panelre megadott teljesítmény?";
  @override
  String get vWaakhondGrens =>
      "Megadtál egy határt arra, mennyit táplálhatsz vissza a hálózatba. Napos napokon ez a határ visszafoghatja a paneleidet. Ilyenkor a kisebb termelés normális.";
  @override
  String get vCsvLeeg =>
      "A naplódban még nincsenek indítások, ezért még nincs mit megosztani.";
  @override
  String maandMetJaar(int month, int year) =>
      '$year. ${maandNaam(month)}';
  @override
  String get perMaand =>
      'Hónapról hónapra';
  @override
  String get perMaandTelefoon =>
      'Ezek ennek a telefonnak az indításai.';
  @override
  String perMaandEerder(String sinds) =>
      'A régebbi indítások hónapját az app már nem tudja. Itt azért beleszámítanak: „$sinds”.';
  @override
  String eersteBeurt(String maand) =>
      'Első indítás: $maand';
  @override
  String get balkonOvernemen =>
      'Nekem van ilyen készletem';
  @override
  String get balkonOvernemenUitleg =>
      'Ekkor az app ennek a készletnek a napenergiájához igazítja a gépeidet.';
  @override
  String klokVerzetOp(String datum) =>
      '$datum: egy órával átállítják az órát. Akkor nézd meg itt újra: az idő más lehet.';
  @override
  String meldTijdTip(String tijd) =>
      'A gépeidet többnyire $tijd körül indítod. Az értesítés jöhet közvetlenül előtte.';
  @override
  String meldTijdZet(String tijd) =>
      'Értesítés beállítása: $tijd';
  @override
  String get nachtMeten =>
      'Számold ki a villanyórával';
  @override
  String get nachtMetenUitleg =>
      'Olvasd le az órát lefekvéskor és felkeléskor, a tizedesekkel együtt. Ezekben az órákban ne menjen mosógép vagy mosogatógép, és ne tölts autót. Két állást látsz? Add össze őket.';
  @override
  String get nachtStandAvond =>
      'Állás lefekvéskor';
  @override
  String get nachtStandOchtend =>
      'Állás felkeléskor';
  @override
  String get nachtUren =>
      'Eltelt órák';
  @override
  String nachtUitkomst(String watt) =>
      'Az otthonod ilyenkor kb. $watt fogyasztású.';
  @override
  String get nachtKanNiet =>
      'Ez nem lehet jó. Nézd meg újra az állásokat és az órákat.';
  @override
  String aiStapGevolg(String echt, String best) =>
      "Ezért $echt körül indul, és nem a legjobb időpontban, $best körül.";
  @override
  String aiStapPrecies(String tijd) =>
      "Ha az időzítőt ekkor állítod be: $tijd, a legjobb időpontban indul.";
  @override
  String aiMorgenAan(String tijd) =>
      'Kapcsold be holnap $tijd-kor.';
  @override
  String aiStilSamen(String namen, String van, String tot,
          {required bool isToday}) =>
      '${isToday ? 'Ma nincs megfelelő időpont ezekhez: $namen.' : 'Holnap nincs megfelelő időpont ezekhez: $namen.'} $van és $tot között nem szeretnél semmit betervezni.';
  @override
  String aiAccuRijDag(String name, String tijd, {required bool isToday}) =>
      isToday ? "$name: ma az akkuból, $tijd után" : "$name: holnap az akkuból, $tijd után";
  @override
  String liveOverGenoeg(String kw, String namen) =>
      "Most $kw\u00A0kW a felesleg, elég ehhez: $namen.";
  @override
  String prijsVerwachtingOud(String tijd) =>
      "Az itt látható órás árak előrejelzések (utolsó frissítés: $tijd). Most nincs újabb, ezért az árak eltérhetnek.";
  @override
  String backupLogBestand(String bestand) =>
      "Hiányoznak régebbi bejegyzések? Akkor válaszd ezt: „$bestand”. Ez még a napló sérülése előtt készült.";
  @override
  String get logBeschadigd =>
      "A naplód egy része megsérült, és nem lehetett elolvasni. Ezért itt hiányozhatnak régebbi bejegyzések. Az app mostantól a szokásos módon számol tovább.";
  @override
  String get opbrengstTitelDag =>
      "Add meg a paneleid termelését";
  @override
  String get opbrengstVraagDag =>
      "Hány kWh-t mutat az inverter appja erre a napra?";
  @override
  String opbrengstKlopt(String verwacht, String knop) =>
      "Az app aznapra ezt várta: $verwacht. Ez nagy eltérés. Jó a szám és a nap? Akkor koppints még egyszer erre: „$knop”.";
  @override
  String antwoordFactor(int pct, String vraag, {required bool lager}) => lager
      ? "Az app most ${percent(pct)}-kal kevesebbet vár. Ez a válaszaidból jön erre: „$vraag”."
      : "Az app most ${percent(pct)}-kal többet vár. Ez a válaszaidból jön erre: „$vraag”.";
  @override
  String get tipLijnLijst =>
      "Meleg, napos napon a szabadban teregess a szárítógép helyett.";
  @override
  String grafiekVerwachtGemeten(String kwh) =>
      "A mért órákban az app ennyi napot várt: $kwh.";
  @override
  String csvBereik(int dagen) =>
      "A fájlban az elmúlt $dagen nap indításai vannak.";
  @override
  String bespaardBekend(String bedrag) =>
      "Megtakarítás azoknál az indításoknál, amelyeknek ismert az ára: $bedrag.";
  // The hours without power on a schedule.
  @override
  String get stroomuitvalTitel =>
      'Rendszeres áramszünet órái';
  @override
  String get stroomuitvalHint =>
      'Menetrend szerint kapcsolják le az áramot? Add meg az órákat.';
  @override
  String get stroomuitvalUitleg =>
      'Nálad menetrend szerint kapcsolják le az áramot? Add meg itt ezeket az órákat. Az app ezekre az órákra nem tervez semmit, és az előttük és utánuk lévő negyedórára sem. Változik a menetrend? Módosítsd itt, mert az app nem kéri le magától.';
  @override
  String get stroomuitvalDagen =>
      'Mely napokon?';
  @override
  String get stroomuitvalNacht =>
      'Éjfél után is tart? Akkor azt a napot válaszd, amelyen kezdődik.';
  @override
  String get stroomuitvalGeenDag =>
      'Válassz legalább egy napot.';
  @override
  String uitvalTimer(String namen, String tijd) =>
      '$namen: az indulás előtt elmegy az áram. Ilyenkor elveszhet az időzítő beállítása. Inkább csak $tijd után állítsd be.';
  @override
  String uitvalZon(String uren) =>
      'A menetrended szerint a napos órákban nincs áram ($uren). Ezért az app akkorra nem tervez semmit.';
  @override
  String uitvalPastNiet(String namen, String uren, {required bool isToday}) =>
      isToday
          ? 'Ma nincs megfelelő időpont: $namen. Az app nem tervez semmit az áram nélküli óráidra ($uren).'
          : 'Holnap nincs megfelelő időpont: $namen. Az app nem tervez semmit az áram nélküli óráidra ($uren).';
  @override
  String uitvalUren(String uren) =>
      'A menetrended szerint nincs áram: $uren.';
}
